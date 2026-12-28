/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Safety monitor (M16). APB code check and access replay for the register copy
 *                (SM-03, SM-04B), pad monitor (SM-09), progress watchdog (SM-10), alarm collector
 *                with safe state (SM-11), test errors, lock of the safety settings, and reset of
 *                the second copy. With PARA_ASIL_TARGET at 0 only the queue events are recorded.
 *                All synchronizers of the safety mechanisms are here,
 *                except those of m_i3c_sfty_tgt.
 */
`timescale 1ns/1ps

module m_i3c_sfty_mon #(
  // Parameter Description: safety target, 0 = none, 1 = set for ASIL B, 2 = set for ASIL D.
  // Parameter values: 0 to 2; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ASIL_TARGET = 32'd0,
  // Parameter Description: target role is built in.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  localparam logic [31:0] LPARA_CODE_W    = 32'd7,
  localparam logic [31:0] LPARA_ACC_W     = 32'd24,
  localparam logic [31:0] LPARA_DATA_W    = 32'd32,
  localparam logic [31:0] LPARA_KEY       = 32'h5A,
  localparam logic [31:0] LPARA_PIN_NUM   = 32'd6,
  localparam logic [31:0] LPARA_LINE_NUM  = 32'd2,
  localparam logic [31:0] LPARA_WDG_NUM   = 32'd5,
  localparam logic [31:0] LPARA_DLY       = 32'd5,
  localparam logic [31:0] LPARA_PH_MIN    = 32'd8,
  localparam logic [31:0] LPARA_BUS_I2C   = 32'd0,
  localparam logic [31:0] LPARA_SEL_END   = 32'd12,
  localparam logic [31:0] LPARA_ROLE_LOCK = 32'd2,
  localparam logic [31:0] LPARA_MECH_TGT  = (PARA_EN_TGT != 32'd0) ? 32'h20 : 32'h0,
  localparam logic [31:0] LPARA_MECH_TLK  = ((PARA_EN_TGT != 32'd0) && (PARA_ASIL_TARGET == 32'd2)) ? 32'h10 : 32'h0,
  localparam logic [31:0] LPARA_MECH      = 32'hCF | LPARA_MECH_TGT | LPARA_MECH_TLK
) (
  // Clocks and resets, and the reset of the second copy
  input  wire         i_clk_core,
  input  wire         i_rst_n_core,
  input  wire         i_clk_apb,
  input  wire         i_rst_n_apb,
  output logic        o_rst_n_copy,

  // APB4 port with the codes of address and control, write data and read data
  input  wire         i_apb_psel,
  input  wire         i_apb_penable,
  input  wire         i_apb_pwrite,
  input  wire  [15:0] i_apb_paddr,
  input  wire  [31:0] i_apb_pwdata,
  input  wire  [3:0]  i_apb_pstrb,
  input  wire  [2:0]  i_apb_pprot,
  input  wire         i_apb_pslverr,
  input  wire  [6:0]  i_apb_addr_code,
  input  wire  [6:0]  i_apb_wdata_code,
  output logic [6:0]  o_apb_rdata_code,

  // Access events of the first register block, and the replayed access of the copy
  input  wire         i_reg_wr_en,
  input  wire         i_reg_rd_en,
  output logic        o_rep_sel,
  output logic        o_rep_wr,
  output logic [15:0] o_rep_addr,
  output logic [31:0] o_rep_wdata,
  output logic [3:0]  o_rep_strb,
  output logic [2:0]  o_rep_prot,
  input  wire         i_rep_wr_en,
  input  wire         i_rep_rd_en,
  input  wire  [31:0] i_rep_rdata,

  // Safety registers
  input  wire         i_cfg_lock,
  input  wire  [11:0] i_cfg_wdg,
  input  wire  [8:0]  i_cfg_en,
  output logic        o_we_lock,
  output logic [11:0] o_ld_wdg,
  output logic [8:0]  o_ld_en,
  input  wire  [10:0] i_cfg_sts,
  output logic [10:0] o_we_sts,
  input  wire  [7:0]  i_cfg_inj_key,
  input  wire         i_cfg_inj_arm,
  input  wire         i_cfg_inj_two,
  input  wire  [3:0]  i_cfg_inj_grp,
  input  wire  [3:0]  i_cfg_inj_sel,
  output logic        o_clr_inj,
  output logic [2:0]  o_sts_inj,
  output logic [7:0]  o_sts_cnt,
  output logic [9:0]  o_sts_cap,

  // Errors of the other mechanisms, and events of the queues
  input  wire         i_err_csr,
  input  wire         i_err_lck,
  input  wire         i_err_tlk,
  input  wire         i_err_chk,
  input  wire  [1:0]  i_ecc_event,
  input  wire  [1:0]  i_que_event,

  // Test errors: level while armed, and the reports of their use
  output logic        o_inj_csr,
  output logic [8:0]  o_inj_ecc,
  output logic        o_inj_lck,
  output logic        o_inj_tlk,
  output logic        o_inj_chk,
  output logic [3:0]  o_inj_grp,
  output logic        o_inj_tgt_par,
  output logic        o_inj_tgt_hdr,
  output logic        o_inj_ctrl_hdr,
  input  wire         i_inj_ecc_use,
  input  wire         i_inj_chk_done,
  input  wire  [1:0]  i_tgt_bus_err,
  input  wire         i_ctrl_hdr_done,
  input  wire  [3:0]  i_ctrl_hdr_err,

  // Pads as they are at the pins, and the request of the controller
  input  wire         i_pad_scl,
  input  wire         i_pad_sda,
  input  wire         i_pad_scl_val,
  input  wire         i_pad_scl_oe,
  input  wire         i_pad_sda_val,
  input  wire         i_pad_sda_oe,
  input  wire         i_role_ctrl,
  input  wire         i_ctrl_scl,
  input  wire         i_ctrl_scl_oe,
  input  wire         i_ctrl_sda,
  input  wire         i_ctrl_sda_oe,
  input  wire  [1:0]  i_cfg_bus_type,

  // Progress of the transfers, requests and handoffs
  input  wire         i_ctrl_busy,
  input  wire         i_cmd_valid,
  input  wire         i_bit_done,
  input  wire         i_pair_done,
  input  wire  [2:0]  i_role_state,
  input  wire         i_tgt_en,
  input  wire         i_req_pend,

  // Safe state and alarm
  output logic        o_sfty_stop,
  output logic        o_sfty_release,
  output logic [1:0]  o_sfty_alarm,

  // Scan
  input  wire         i_dft_scan_mode,
  input  wire         i_dft_scan_rst_n
);

  // Events of the queues are recorded in every build: a corrected or lost word, an empty read
  logic [10:0] w_evt_all;

  // Status bits are set by hardware; the load wins over a clear in the same cycle
  assign o_we_sts = w_evt_all;

  if (PARA_ASIL_TARGET != 32'd0) begin : gen_sfty
    // Selected test error
    typedef enum logic [3:0] {
      ENUM_SEL_NONE  = 4'd0,
      ENUM_SEL_APB   = 4'd1,
      ENUM_SEL_CSR   = 4'd2,
      ENUM_SEL_ECC   = 4'd3,
      ENUM_SEL_LCK   = 4'd4,
      ENUM_SEL_TLK   = 4'd5,
      ENUM_SEL_CHK   = 4'd6,
      ENUM_SEL_PAD   = 4'd7,
      ENUM_SEL_WDG   = 4'd8,
      ENUM_SEL_TPAR  = 4'd9,
      ENUM_SEL_THDR  = 4'd10,
      ENUM_SEL_CHDR  = 4'd11
    } inj_sel_type_def;

    // Reset of the copy
    logic [1:0]              reg_rst_dly;

    // APB side
    logic                    w_apb_setup;
    logic                    reg_apb_first;
    logic [15:0]             reg_acc_addr;
    logic                    reg_acc_wr;
    logic [31:0]             reg_acc_wdata;
    logic [3:0]              reg_acc_strb;
    logic [2:0]              reg_acc_prot;
    logic                    reg_acc_tgl;
    logic [LPARA_CODE_W-1:0] w_adr_code;
    logic [LPARA_CODE_W-1:0] w_adr_syn;
    logic [LPARA_ACC_W-1:0]  w_adr_word;
    logic                    w_adr_cor;
    logic                    w_adr_unc;
    logic [LPARA_CODE_W-1:0] w_dat_code;
    logic [LPARA_CODE_W-1:0] w_dat_syn;
    logic [LPARA_DATA_W-1:0] w_dat_word;
    logic                    w_dat_cor;
    logic                    w_dat_unc;
    logic [LPARA_CODE_W-1:0] reg_adr_syn;
    logic [LPARA_CODE_W-1:0] reg_dat_syn;
    logic                    reg_apb_err;
    logic                    w_apb_err_ack;
    logic                    w_apb_inj;
    logic [LPARA_CODE_W-1:0] w_rd_code;
    logic [LPARA_CODE_W-1:0] w_rd_syn;
    logic [LPARA_DATA_W-1:0] w_rd_word;
    logic                    w_rd_cor;
    logic                    w_rd_unc;
    logic                    w_rd_tgl_apb;
    logic                    reg_rd_tgl_apb;
    logic [LPARA_CODE_W-1:0] reg_rd_code;

    // Core side of the access check
    logic                    w_acc_tgl_core;
    logic                    reg_acc_tgl_core;
    logic                    w_own;
    logic [2:0]              reg_own_dly;
    logic                    w_evt_main;
    logic                    reg_evt_seen;
    logic [9:0]              reg_evt_age;
    logic                    w_decide;
    logic                    w_late;
    logic [1:0]              reg_late_dly;
    logic                    reg_rd_tgl;
    logic [4:0]              reg_acc_bad;
    logic                    reg_err_acc;
    logic                    reg_rep_sel;
    logic                    reg_rep_wr;
    logic [15:0]             reg_rep_addr;
    logic [31:0]             reg_rep_wdata;
    logic [3:0]              reg_rep_strb;
    logic [2:0]              reg_rep_prot;
    logic                    w_apb_err_core;
    logic                    reg_apb_err_core;

    // Pads and lines
    logic [LPARA_PIN_NUM-1:0]          w_pin_src;
    logic [LPARA_PIN_NUM-1:0]          w_pin;
    logic                              w_i2c;
    logic [LPARA_DLY-1:0][3:0]         reg_exp_dly;
    logic [3:0]                        w_exp;
    logic [LPARA_DLY-1:0]              reg_role_dly;
    logic                              w_role_old;
    logic                              w_role_new;
    logic [1:0]                        w_drv_bad;
    logic [1:0][1:0]                   reg_drv_cnt;
    logic [1:0]                        w_drv_err;
    logic [1:0]                        w_line_seen;
    logic [1:0]                        w_line_oe;
    logic [1:0]                        w_line_val;
    logic [1:0]                        w_line_err;
    logic                              reg_err_pad;
    logic                              w_scl;
    logic                              w_sda;

    // Watchdog
    logic [9:0]                        reg_pre;
    logic                              reg_tick;
    logic [2:0]                        reg_role_last;
    logic                              w_role_move;
    logic                              w_on;
    logic [LPARA_WDG_NUM-1:0]          reg_wdg_run;
    logic [LPARA_WDG_NUM-1:0][11:0]    reg_wdg_cnt;
    logic [LPARA_WDG_NUM-1:0]          reg_wdg_hit;

    // Safety settings, kept twice
    logic                    reg_lock_a;
    logic                    reg_lock_b;
    logic [8:0]              reg_en_a;
    logic [8:0]              reg_en_b;
    logic [11:0]             reg_wdg_a;
    logic [11:0]             reg_wdg_b;
    logic                    reg_err_set;

    // Test errors
    logic                    w_bus_free;
    logic                    w_inj_ok;
    logic                    w_inj_known;
    logic                    reg_armed;
    logic                    reg_done;
    logic                    reg_refused;
    inj_sel_type_def         reg_sel;
    logic [3:0]              reg_grp;
    logic                    reg_two;
    logic                    w_used;
    logic                    reg_inj_apb;
    logic                    reg_inj_csr;
    logic                    reg_inj_lck;
    logic                    reg_inj_tlk;
    logic                    reg_inj_chk;
    logic                    reg_inj_tpar;
    logic                    reg_inj_thdr;
    logic                    reg_inj_chdr;
    logic [8:0]              reg_inj_ecc;

    // Alarm
    logic [10:0]             w_evt;
    logic [10:0]             reg_evt;
    logic [8:0]              w_act_a;
    logic [8:0]              w_act_b;
    logic [7:0]              reg_cnt;
    logic                    reg_cor_last;
    logic [1:0]              reg_sfty_alarm;
    logic                    reg_sfty_stop;
    logic                    reg_sfty_release;
    logic                    w_unused_ecc;

    // --------------------------------------------------------------------------------------------
    // Reset of the second copy: it ends two core cycles after the reset of the first copy
    // --------------------------------------------------------------------------------------------
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rst_dly
      if (!i_rst_n_core)
        reg_rst_dly <= 2'b00;
      else
        reg_rst_dly <= {reg_rst_dly[0], 1'b1};
    end

    VLSIT_CELL_CKMUX2 u_dont_touch_rst_copy (
      .I0 (reg_rst_dly[1]),
      .I1 (i_dft_scan_rst_n),
      .S  (i_dft_scan_mode),
      .Z  (o_rst_n_copy)
    );

    // --------------------------------------------------------------------------------------------
    // APB side: own capture of the access, code check, code of the read data
    // --------------------------------------------------------------------------------------------
    assign w_apb_setup = i_apb_psel & ~i_apb_penable;

    // Capture in the SETUP phase, like the register block does. The values stay constant until
    // the next access, so the core side can take them with the access event.
    always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_acc
      if (!i_rst_n_apb) begin
        reg_acc_addr  <= 16'h0;
        reg_acc_wr <= 1'b0;
        reg_acc_wdata <= 32'h0;
        reg_acc_strb  <= 4'h0;
        reg_acc_prot  <= 3'h0;
      end else if (w_apb_setup) begin
        reg_acc_addr  <= i_apb_paddr;
        reg_acc_wr <= i_apb_pwrite;
        reg_acc_wdata <= i_apb_pwdata;
        reg_acc_strb  <= i_apb_pstrb;
        reg_acc_prot  <= i_apb_pprot;
      end
    end

    // Own request: an access that the first ACCESS cycle does not refuse with an error
    always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_acc_tgl
      if (!i_rst_n_apb) begin
        reg_apb_first <= 1'b0;
        reg_acc_tgl   <= 1'b0;
      end else begin
        reg_apb_first <= w_apb_setup;
        reg_acc_tgl   <= reg_acc_tgl ^ (reg_apb_first & ~i_apb_pslverr);
      end
    end

    m_i3c_sfty_ecc #(
      .PARA_DATA_W (LPARA_ACC_W),
      .PARA_WORD_W (LPARA_ACC_W),
      .PARA_CODE_W (LPARA_CODE_W)
    ) u_i3c_sfty_ecc_addr (
      .i_data ({i_apb_pprot, i_apb_pstrb, i_apb_pwrite, i_apb_paddr}),
      .i_code (i_apb_addr_code),
      .o_code (w_adr_code),
      .o_syn  (w_adr_syn),
      .o_word (w_adr_word),
      .i_syn  (reg_adr_syn),
      .o_cor  (w_adr_cor),
      .o_unc  (w_adr_unc)
    );

    m_i3c_sfty_ecc #(
      .PARA_DATA_W (LPARA_DATA_W),
      .PARA_WORD_W (LPARA_DATA_W),
      .PARA_CODE_W (LPARA_CODE_W)
    ) u_i3c_sfty_ecc_wdata (
      .i_data (i_apb_pwdata),
      .i_code (i_apb_wdata_code),
      .o_code (w_dat_code),
      .o_syn  (w_dat_syn),
      .o_word (w_dat_word),
      .i_syn  (reg_dat_syn),
      .o_cor  (w_dat_cor),
      .o_unc  (w_dat_unc)
    );

    // Syndromes of the SETUP phase. The test error inverts one code bit in front of the check.
    always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_syn
      if (!i_rst_n_apb) begin
        reg_adr_syn <= '0;
        reg_dat_syn <= '0;
      end else begin
        reg_adr_syn <= {LPARA_CODE_W{w_apb_setup}} & {w_adr_syn[LPARA_CODE_W-1:1], w_adr_syn[0] ^ w_apb_inj};
        reg_dat_syn <= {LPARA_CODE_W{w_apb_setup & i_apb_pwrite}} & w_dat_syn;
      end
    end

    // Every wrong code is an error here, there is no correction. The flag stays until the core
    // side has seen it.
    always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_apb_err
      if (!i_rst_n_apb)
        reg_apb_err <= 1'b0;
      else
        reg_apb_err <= w_adr_cor | w_adr_unc | w_dat_cor | w_dat_unc | (reg_apb_err & ~w_apb_err_ack);
    end

    // Code of the read data, made from the read data of the register copy
    m_i3c_sfty_ecc #(
      .PARA_DATA_W (LPARA_DATA_W),
      .PARA_WORD_W (LPARA_DATA_W),
      .PARA_CODE_W (LPARA_CODE_W)
    ) u_i3c_sfty_ecc_rdata (
      .i_data (i_rep_rdata),
      .i_code ({LPARA_CODE_W{1'b0}}),
      .o_code (w_rd_code),
      .o_syn  (w_rd_syn),
      .o_word (w_rd_word),
      .i_syn  ({LPARA_CODE_W{1'b0}}),
      .o_cor  (w_rd_cor),
      .o_unc  (w_rd_unc)
    );

    // The code is taken when the copy has reported its read. The read data of the copy is constant
    // from that moment. It arrives at least one APB cycle before PREADY (CDC-012).
    always_ff @(posedge i_clk_apb, negedge i_rst_n_apb) begin : p_ff_rd_code
      if (!i_rst_n_apb) begin
        reg_rd_tgl_apb <= 1'b0;
        reg_rd_code    <= '0;
      end else begin
        reg_rd_tgl_apb <= w_rd_tgl_apb;
        reg_rd_code    <= w_apb_setup ? '0 : ((w_rd_tgl_apb ^ reg_rd_tgl_apb) ? w_rd_code : reg_rd_code);
      end
    end

    // Port output
    assign o_apb_rdata_code = reg_rd_code;

    // --------------------------------------------------------------------------------------------
    // Synchronizers between the APB clock and the core clock
    // --------------------------------------------------------------------------------------------
    m_vlsit_afifo_cell_sync u_sync_acc (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (reg_acc_tgl),
      .o_q         (w_acc_tgl_core)
    );

    m_vlsit_afifo_cell_sync u_sync_apb_err (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (reg_apb_err),
      .o_q         (w_apb_err_core)
    );

    m_vlsit_afifo_cell_sync u_sync_err_ack (
      .i_clk_dst   (i_clk_apb),
      .i_rst_n_dst (i_rst_n_apb),
      .i_d         (reg_apb_err_core),
      .o_q         (w_apb_err_ack)
    );

    m_vlsit_afifo_cell_sync u_sync_rd (
      .i_clk_dst   (i_clk_apb),
      .i_rst_n_dst (i_rst_n_apb),
      .i_d         (reg_rd_tgl),
      .o_q         (w_rd_tgl_apb)
    );

    m_vlsit_afifo_cell_sync u_sync_inj (
      .i_clk_dst   (i_clk_apb),
      .i_rst_n_dst (i_rst_n_apb),
      .i_d         (reg_inj_apb),
      .o_q         (w_apb_inj)
    );

    // --------------------------------------------------------------------------------------------
    // Access replay. The event of the first register block starts the access of the copy, which
    // then acts exactly two cycles later. The own request must belong to each event.
    // --------------------------------------------------------------------------------------------
    assign w_own      = w_acc_tgl_core ^ reg_acc_tgl_core;
    assign w_evt_main = i_reg_wr_en | i_reg_rd_en;
    assign w_decide   = reg_own_dly[2];

    // A write to an address without a writable register has no event. The copy gets it as well and
    // must not report an event either.
    assign w_late     = w_decide & ~reg_evt_seen & ~w_evt_main;

    // Own request, and the event that waits for it
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_own
      if (!i_rst_n_core) begin
        reg_acc_tgl_core <= 1'b0;
        reg_own_dly      <= 3'b000;
        reg_evt_seen     <= 1'b0;
        reg_evt_age      <= 10'h0;
        reg_late_dly     <= 2'b00;
      end else begin
        reg_acc_tgl_core <= w_acc_tgl_core;
        reg_own_dly      <= {reg_own_dly[1:0], w_own};
        reg_evt_seen     <= (reg_evt_seen | w_evt_main) & ~w_decide;
        reg_evt_age      <= reg_evt_seen ? (reg_evt_age + 10'h1) : 10'h0;
        reg_late_dly     <= {reg_late_dly[0], w_late};
      end
    end

    // Replayed access: one SETUP cycle
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rep
      if (!i_rst_n_core) begin
        reg_rep_sel   <= 1'b0;
        reg_rep_wr <= 1'b0;
        reg_rep_addr  <= 16'h0;
        reg_rep_wdata <= 32'h0;
        reg_rep_strb  <= 4'h0;
        reg_rep_prot  <= 3'h0;
      end else begin
        reg_rep_sel <= w_evt_main | w_late;
        if (w_evt_main | w_late) begin
          reg_rep_wr <= reg_acc_wr;
          reg_rep_addr  <= reg_acc_addr;
          reg_rep_wdata <= reg_acc_wdata;
          reg_rep_strb  <= reg_acc_strb;
          reg_rep_prot  <= reg_acc_prot;
        end
      end
    end

    // Port outputs of the replayed access
    assign o_rep_sel   = reg_rep_sel;
    assign o_rep_wr    = reg_rep_wr;
    assign o_rep_addr  = reg_rep_addr;
    assign o_rep_wdata = reg_rep_wdata;
    assign o_rep_strb  = reg_rep_strb;
    assign o_rep_prot  = reg_rep_prot;

    // Errors of the access: wrong direction, a second event for one request, an event without a
    // request, a lost read, and a mapped write that the first register block has not done.
    // Each cause has its own flop, because the events come late in the cycle
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err_acc
      if (!i_rst_n_core) begin
        reg_acc_bad <= 5'h0;
        reg_err_acc <= 1'b0;
      end else begin
        reg_acc_bad <= {w_evt_main & (i_reg_wr_en ^ reg_acc_wr),
                        w_evt_main & reg_evt_seen,
                        &reg_evt_age,
                        w_late & ~reg_acc_wr,
                        reg_late_dly[1] & (i_rep_wr_en | i_rep_rd_en)};
        reg_err_acc <= |reg_acc_bad;
      end
    end

    // The read data of the copy is valid one cycle after its read event
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rd_tgl
      if (!i_rst_n_core)
        reg_rd_tgl <= 1'b0;
      else
        reg_rd_tgl <= reg_rd_tgl ^ i_rep_rd_en;
    end

    // Error of the APB code: one event for each error, the level goes back as acknowledge
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_apb_err_core
      if (!i_rst_n_core)
        reg_apb_err_core <= 1'b0;
      else
        reg_apb_err_core <= w_apb_err_core;
    end

    // --------------------------------------------------------------------------------------------
    // Pad monitor: own synchronizers for the pins and for the signals at the pads
    // --------------------------------------------------------------------------------------------
    assign w_pin_src = {i_pad_sda_oe, i_pad_sda_val, i_pad_scl_oe, i_pad_scl_val, i_pad_sda, i_pad_scl};

    for (genvar p = 0; p < LPARA_PIN_NUM; p++) begin : gen_pin_sync
      if (p < LPARA_LINE_NUM) begin : gen_line
        // The two lines are preset to the idle level
        m_vlsit_afifo_cell_sync #(
          .PARA_AFIFO_CELL_RST_VAL (32'd1)
        ) u_sync_pin (
          .i_clk_dst   (i_clk_core),
          .i_rst_n_dst (i_rst_n_core),
          .i_d         (w_pin_src[p]),
          .o_q         (w_pin[p])
        );
      end else begin : gen_drv
        m_vlsit_afifo_cell_sync u_sync_pin (
          .i_clk_dst   (i_clk_core),
          .i_rst_n_dst (i_rst_n_core),
          .i_d         (w_pin_src[p]),
          .o_q         (w_pin[p])
        );
      end
    end

    // Levels of the lines
    assign w_scl = w_pin[0];
    assign w_sda = w_pin[1];

    // Request of the controller {sda_oe, sda, scl_oe, scl}. On an I2C bus the driven value is
    // always 0. The delay is that of the pad stage and of the synchronizer.
    assign w_i2c      = (i_cfg_bus_type == LPARA_BUS_I2C[1:0]);
    assign w_exp      = reg_exp_dly[LPARA_DLY-1];
    assign w_role_old = &reg_role_dly;
    assign w_role_new = ~(|reg_role_dly);

    // Delay line of the request and of the role
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_exp
      if (!i_rst_n_core) begin
        reg_exp_dly  <= '0;
        reg_role_dly <= '0;
      end else begin
        reg_exp_dly  <= {reg_exp_dly[LPARA_DLY-2:0],
                         {i_ctrl_sda_oe, i_ctrl_sda & ~w_i2c, i_ctrl_scl_oe, i_ctrl_scl & ~w_i2c}};
        reg_role_dly <= {reg_role_dly[LPARA_DLY-2:0], i_role_ctrl};
      end
    end

    // Wrong drive at the pad: in the controller role against the request, in the target role SCL
    // must not be driven. The test error inverts the expected enable of SCL.
    assign w_drv_bad[0] = (w_role_old & (w_pin[3] & w_exp[1] & (w_pin[2] ^ w_exp[0])))
                          | (w_role_old & (w_pin[3] ^ w_exp[1] ^ (reg_armed & (reg_sel == ENUM_SEL_PAD))))
                          | (w_role_new & (w_pin[3] ^ (reg_armed & (reg_sel == ENUM_SEL_PAD))));

    // The same for SDA, only in the controller role
    assign w_drv_bad[1] = w_role_old & ((w_pin[5] ^ w_exp[3]) | (w_pin[5] & w_exp[3] & (w_pin[4] ^ w_exp[2])));

    // Seen level against the driven level, for both lines
    assign w_line_seen = {w_sda, w_scl};
    assign w_line_oe   = {w_pin[5], w_pin[3]};
    assign w_line_val  = {w_pin[4], w_pin[2]};

    for (genvar l = 0; l < LPARA_LINE_NUM; l++) begin : gen_line_chk
      logic        reg_oe_last;
      logic        reg_val_last;
      logic        reg_ok;
      logic [11:0] reg_age;
      logic [1:0]  reg_miss;
      logic        w_change;
      logic        w_long;
      logic        w_miss;

      // A wrong drive counts when it lasts four cycles, more than the skew of the synchronizers
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_drv
        if (!i_rst_n_core)
          reg_drv_cnt[l] <= 2'b00;
        else
          reg_drv_cnt[l] <= (w_drv_bad[l] & ~reg_sfty_release)
                            ? (reg_drv_cnt[l] + {1'b0, ~(&reg_drv_cnt[l])}) : 2'b00;
      end

      // Error of the drive
      assign w_drv_err[l] = (&reg_drv_cnt[l]) & w_drv_bad[l];

      // One phase is the time with one driven level. The line must reach this level within the
      // phase. A phase that is shorter than the way through the pad proves nothing.
      assign w_change = (w_line_oe[l] ^ reg_oe_last) | (w_line_val[l] ^ reg_val_last);
      assign w_long   = |reg_age[11:$clog2(LPARA_PH_MIN)];
      assign w_miss   = reg_oe_last & ~reg_ok & ((w_change & w_long) | (&reg_age));

      // Phase: driven level, age, and the mark that the line has followed
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_phase
        if (!i_rst_n_core) begin
          reg_oe_last  <= 1'b0;
          reg_val_last <= 1'b0;
          reg_ok       <= 1'b0;
          reg_age      <= 12'h0;
        end else begin
          reg_oe_last  <= w_line_oe[l] & ~reg_sfty_release;
          reg_val_last <= w_line_val[l];
          reg_ok       <= ~w_change & (reg_ok | (w_line_seen[l] == reg_val_last));
          reg_age      <= w_change ? 12'h0 : (reg_age + {11'h0, ~(&reg_age)});
        end
      end

      // Four phases one after the other without the driven level, or one very long phase
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_miss
        if (!i_rst_n_core) begin
          reg_miss <= 2'b00;
        end else begin
          casez ({w_miss, w_change & w_long & reg_oe_last & reg_ok})
            2'b1?:   reg_miss <= reg_miss + {1'b0, ~(&reg_miss)};
            2'b01:   reg_miss <= 2'b00;
            default: reg_miss <= reg_miss;
          endcase
        end
      end

      // Error of the line
      assign w_line_err[l] = w_miss & ((&reg_miss) | (&reg_age));
    end

    // Error of the pad monitor
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err_pad
      if (!i_rst_n_core)
        reg_err_pad <= 1'b0;
      else
        reg_err_pad <= (|w_drv_err) | (|w_line_err);
    end

    // --------------------------------------------------------------------------------------------
    // Progress watchdog: 0 transfer of the controller, 1 SCL held low, 2 SDA held low while SCL is
    // high, 3 request of the target on a free bus, 4 handoff of the controller role
    // --------------------------------------------------------------------------------------------
    assign w_role_move = (reg_role_last != i_role_state);
    assign w_on        = i_tgt_en | (i_role_state != 3'd0);

    // Time base of 1024 core cycles
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_pre
      if (!i_rst_n_core) begin
        reg_pre       <= 10'h0;
        reg_tick      <= 1'b0;
        reg_role_last <= 3'd0;
      end else begin
        reg_pre       <= reg_pre + 10'h1;
        reg_tick      <= &reg_pre;
        reg_role_last <= i_role_state;
      end
    end

    // A timer runs while its operation is active and makes no progress. The test error starts the
    // timer of the transfer and holds its progress back.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_wdg_run
      if (!i_rst_n_core)
        reg_wdg_run <= '0;
      else
        reg_wdg_run <= {(i_role_state[2] | (i_role_state == LPARA_ROLE_LOCK[2:0])) & ~w_role_move,
                        i_req_pend & w_scl & w_sda,
                        w_on & w_scl & ~w_sda,
                        w_on & ~w_scl,
                        (i_ctrl_busy & ~i_bit_done & ~i_pair_done)
                        | (reg_armed & (reg_sel == ENUM_SEL_WDG))};
    end

    for (genvar t = 0; t < LPARA_WDG_NUM; t++) begin : gen_wdg
      // Timer: it stops at its end value and gives one hit
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_wdg
        if (!i_rst_n_core) begin
          reg_wdg_cnt[t] <= 12'h0;
          reg_wdg_hit[t] <= 1'b0;
        end else begin
          reg_wdg_cnt[t] <= reg_wdg_run[t] ? (reg_wdg_cnt[t] + {11'h0, reg_tick & ~(&reg_wdg_cnt[t])}) : 12'h0;
          reg_wdg_hit[t] <= reg_wdg_run[t] & reg_tick & (reg_wdg_cnt[t] >= reg_wdg_a);
        end
      end
    end

    // --------------------------------------------------------------------------------------------
    // Safety settings: two copies that follow the registers until the lock is set. The registers
    // are loaded with the locked values, so a later write has no lasting effect.
    // --------------------------------------------------------------------------------------------
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_lock
      if (!i_rst_n_core) begin
        reg_lock_a  <= 1'b0;
        reg_lock_b  <= 1'b0;
        reg_en_a    <= 9'h0;
        reg_en_b    <= 9'h0;
        reg_wdg_a   <= 12'hFFF;
        reg_wdg_b   <= 12'hFFF;
        reg_err_set <= 1'b0;
      end else begin
        reg_lock_a  <= reg_lock_a | i_cfg_lock;
        reg_lock_b  <= reg_lock_b | i_cfg_lock;
        reg_en_a    <= reg_lock_a ? reg_en_a : i_cfg_en;
        reg_en_b    <= reg_lock_b ? reg_en_b : i_cfg_en;
        reg_wdg_a   <= reg_lock_a ? reg_wdg_a : i_cfg_wdg;
        reg_wdg_b   <= reg_lock_b ? reg_wdg_b : i_cfg_wdg;
        reg_err_set <= (reg_lock_a ^ reg_lock_b) | (reg_en_a != reg_en_b) | (reg_wdg_a != reg_wdg_b);
      end
    end

    // Loads of the safety registers
    assign o_we_lock = reg_lock_a | reg_lock_b;
    assign o_ld_wdg  = reg_wdg_a;
    assign o_ld_en   = reg_en_a | reg_en_b;

    // --------------------------------------------------------------------------------------------
    // Test errors: one request with the key arms one error, which ends with its use
    // --------------------------------------------------------------------------------------------
    assign w_bus_free = ~i_ctrl_busy & ~i_cmd_valid & w_scl & w_sda;
    assign w_inj_ok   = (i_cfg_inj_key == LPARA_KEY[7:0]) & (w_bus_free | (i_cfg_inj_sel == 4'd0));
    assign w_inj_known = (i_cfg_inj_sel != ENUM_SEL_NONE) & (i_cfg_inj_sel < LPARA_SEL_END[3:0]);
    assign o_clr_inj  = i_cfg_inj_arm | (|i_cfg_inj_key);

    // End of the selected test error
    always_comb begin : p_com_used
      w_used = 1'b0;
      case (reg_sel)
        ENUM_SEL_APB:  w_used = reg_evt[0];
        ENUM_SEL_CSR:  w_used = i_err_csr;
        ENUM_SEL_ECC:  w_used = i_inj_ecc_use;
        ENUM_SEL_LCK:  w_used = i_err_lck;
        ENUM_SEL_TLK:  w_used = i_err_tlk;
        ENUM_SEL_CHK:  w_used = i_inj_chk_done;
        ENUM_SEL_PAD:  w_used = reg_err_pad;
        ENUM_SEL_WDG:  w_used = |reg_wdg_hit;
        ENUM_SEL_TPAR: w_used = i_tgt_bus_err[0];
        ENUM_SEL_THDR: w_used = |i_tgt_bus_err;
        ENUM_SEL_CHDR: w_used = i_ctrl_hdr_done & (|i_ctrl_hdr_err);
        default:       w_used = 1'b0;
      endcase
    end

    // Request, state and result of the test error
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_inj
      if (!i_rst_n_core) begin
        reg_armed   <= 1'b0;
        reg_done    <= 1'b0;
        reg_refused <= 1'b0;
        reg_sel     <= ENUM_SEL_NONE;
        reg_grp     <= 4'h0;
        reg_two     <= 1'b0;
      end else if (i_cfg_inj_arm) begin
        reg_armed   <= w_inj_ok & w_inj_known;
        reg_done    <= 1'b0;
        reg_refused <= ~w_inj_ok;
        reg_sel     <= w_inj_ok ? inj_sel_type_def'(i_cfg_inj_sel) : ENUM_SEL_NONE;
        reg_grp     <= i_cfg_inj_grp;
        reg_two     <= i_cfg_inj_two;
      end else begin
        reg_armed   <= reg_armed & ~w_used;
        reg_done    <= reg_done | (reg_armed & w_used);
        reg_refused <= reg_refused;
        reg_sel     <= reg_sel;
        reg_grp     <= reg_grp;
        reg_two     <= reg_two;
      end
    end

    // Registered levels for the detectors
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_inj_out
      if (!i_rst_n_core) begin
        reg_inj_apb  <= 1'b0;
        reg_inj_csr  <= 1'b0;
        reg_inj_lck  <= 1'b0;
        reg_inj_tlk  <= 1'b0;
        reg_inj_chk  <= 1'b0;
        reg_inj_tpar <= 1'b0;
        reg_inj_thdr <= 1'b0;
        reg_inj_chdr <= 1'b0;
        reg_inj_ecc  <= 9'h0;
      end else begin
        reg_inj_apb  <= reg_armed & (reg_sel == ENUM_SEL_APB);
        reg_inj_csr  <= reg_armed & (reg_sel == ENUM_SEL_CSR);
        reg_inj_lck  <= reg_armed & (reg_sel == ENUM_SEL_LCK);
        reg_inj_tlk  <= reg_armed & (reg_sel == ENUM_SEL_TLK);
        reg_inj_chk  <= reg_armed & (reg_sel == ENUM_SEL_CHK);
        reg_inj_tpar <= reg_armed & (reg_sel == ENUM_SEL_TPAR);
        reg_inj_thdr <= reg_armed & (reg_sel == ENUM_SEL_THDR);
        reg_inj_chdr <= reg_armed & (reg_sel == ENUM_SEL_CHDR);
        reg_inj_ecc  <= (reg_armed & (reg_sel == ENUM_SEL_ECC) & ~reg_grp[3])
                        ? {reg_two, 8'h1 << reg_grp[2:0]} : 9'h0;
      end
    end

    // Port outputs of the test errors
    assign o_inj_csr      = reg_inj_csr;
    assign o_inj_ecc      = reg_inj_ecc;
    assign o_inj_lck      = reg_inj_lck;
    assign o_inj_tlk      = reg_inj_tlk;
    assign o_inj_chk      = reg_inj_chk;
    assign o_inj_grp      = reg_grp;
    assign o_inj_tgt_par  = reg_inj_tpar;
    assign o_inj_tgt_hdr  = reg_inj_thdr;
    assign o_inj_ctrl_hdr = reg_inj_chdr;
    assign o_sts_inj      = {reg_refused, reg_done, reg_armed};

    // --------------------------------------------------------------------------------------------
    // Alarm collector. An event is held one cycle here and then in the status register. Each rail
    // has its own set of enables. When one enable bit is lost, the rails get equal values at the
    // next alarm, which the SoC must take as an alarm too.
    // --------------------------------------------------------------------------------------------
    assign w_evt[0]  = w_apb_err_core & ~reg_apb_err_core;
    assign w_evt[1]  = i_err_csr | reg_err_acc | reg_err_set;
    assign w_evt[2]  = i_ecc_event[1];
    assign w_evt[3]  = i_err_lck;
    assign w_evt[4]  = i_err_tlk;
    assign w_evt[5]  = i_err_chk;
    assign w_evt[6]  = reg_err_pad;
    assign w_evt[7]  = |reg_wdg_hit;
    assign w_evt[8]  = i_que_event[0];
    assign w_evt[9]  = i_ecc_event[0];
    assign w_evt[10] = i_que_event[1];

    // Events go to the status register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_evt
      if (!i_rst_n_core)
        reg_evt <= 11'h0;
      else
        reg_evt <= w_evt;
    end

    // Active and enabled errors of each rail
    assign w_evt_all = reg_evt;
    assign w_act_a   = (reg_evt[8:0] | i_cfg_sts[8:0]) & reg_en_a;
    assign w_act_b   = (reg_evt[8:0] | i_cfg_sts[8:0]) & reg_en_b;

    // Alarm on two rails of opposite value, stop of new commands, release of the lines. An error
    // of the queues or of the APB code leaves the bus logic itself intact, so it only stops.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_alarm
      if (!i_rst_n_core) begin
        reg_sfty_alarm   <= 2'b01;
        reg_sfty_stop    <= 1'b0;
        reg_sfty_release <= 1'b0;
      end else begin
        reg_sfty_alarm   <= {|w_act_a, ~(|w_act_b)};
        reg_sfty_stop    <= (|w_act_a) | (|w_act_b);
        reg_sfty_release <= (|w_act_a[7:3]) | w_act_a[1] | (|w_act_b[7:3]) | w_act_b[1];
      end
    end

    // Port outputs of the reaction
    assign o_sfty_alarm   = reg_sfty_alarm;
    assign o_sfty_stop    = reg_sfty_stop;
    assign o_sfty_release = reg_sfty_release;

    // Number of corrected words, cleared together with its status bit
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cnt
      if (!i_rst_n_core) begin
        reg_cnt      <= 8'h0;
        reg_cor_last <= 1'b0;
      end else begin
        reg_cnt      <= (reg_cor_last & ~i_cfg_sts[9]) ? 8'h0
                                                       : (reg_cnt + {7'h0, i_ecc_event[0] & ~(&reg_cnt)});
        reg_cor_last <= i_cfg_sts[9];
      end
    end

    // Status outputs
    assign o_sts_cnt = reg_cnt;
    assign o_sts_cap = {LPARA_MECH[7:0], PARA_ASIL_TARGET[1:0]};

    // Codes and words that are not used: the check needs only the syndrome, the encoder the code
    assign w_unused_ecc = &{1'b0, w_adr_code, w_adr_word, w_dat_code, w_dat_word, w_rd_syn, w_rd_word,
                            w_rd_cor, w_rd_unc, i_cfg_sts[10]};
  end else begin : gen_no_sfty
    logic [1:0] reg_evt;
    logic       w_unused_in;

    // Only the events of the queues are recorded
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_evt
      if (!i_rst_n_core)
        reg_evt <= 2'b00;
      else
        reg_evt <= i_que_event;
    end

    // No mechanism is built in: idle values
    assign w_evt_all        = {reg_evt[1], 1'b0, reg_evt[0], 8'h0};
    assign o_rst_n_copy     = i_rst_n_core;
    assign o_apb_rdata_code = 7'h0;
    assign o_rep_sel        = 1'b0;
    assign o_rep_wr      = 1'b0;
    assign o_rep_addr       = 16'h0;
    assign o_rep_wdata      = 32'h0;
    assign o_rep_strb       = 4'h0;
    assign o_rep_prot       = 3'h0;
    assign o_we_lock        = 1'b0;
    assign o_ld_wdg         = 12'h0;
    assign o_ld_en          = 9'h0;
    assign o_clr_inj        = i_cfg_inj_arm | (|i_cfg_inj_key);
    assign o_sts_inj        = 3'b000;
    assign o_sts_cnt        = 8'h0;
    assign o_sts_cap        = 10'h0;
    assign o_inj_csr        = 1'b0;
    assign o_inj_ecc        = 9'h0;
    assign o_inj_lck        = 1'b0;
    assign o_inj_tlk        = 1'b0;
    assign o_inj_chk        = 1'b0;
    assign o_inj_grp        = 4'h0;
    assign o_inj_tgt_par    = 1'b0;
    assign o_inj_tgt_hdr    = 1'b0;
    assign o_inj_ctrl_hdr   = 1'b0;
    assign o_sfty_stop      = 1'b0;
    assign o_sfty_release   = 1'b0;
    assign o_sfty_alarm     = 2'b01;

    // Inputs without a function in this build
    assign w_unused_in = &{1'b0, i_clk_apb, i_rst_n_apb, i_apb_psel, i_apb_penable, i_apb_pwrite,
                           i_apb_paddr, i_apb_pwdata, i_apb_pstrb, i_apb_pprot, i_apb_pslverr,
                           i_apb_addr_code, i_apb_wdata_code, i_reg_wr_en, i_reg_rd_en, i_rep_wr_en,
                           i_rep_rd_en, i_rep_rdata, i_cfg_lock, i_cfg_wdg, i_cfg_en, i_cfg_sts,
                           i_cfg_inj_two, i_cfg_inj_grp, i_cfg_inj_sel, i_err_csr, i_err_lck, i_err_tlk,
                           i_err_chk, i_ecc_event, i_inj_ecc_use, i_inj_chk_done, i_tgt_bus_err,
                           i_ctrl_hdr_done, i_ctrl_hdr_err, i_pad_scl, i_pad_sda, i_pad_scl_val, i_pad_scl_oe,
                           i_pad_sda_val, i_pad_sda_oe, i_role_ctrl, i_ctrl_scl, i_ctrl_scl_oe,
                           i_ctrl_sda, i_ctrl_sda_oe, i_cfg_bus_type, i_ctrl_busy, i_cmd_valid,
                           i_bit_done, i_pair_done, i_role_state, i_tgt_en, i_req_pend,
                           i_dft_scan_mode, i_dft_scan_rst_n};
  end

endmodule
