/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Independent bus checker of the target, SM-08A and SM-08B. It samples SCL, SDA
 *                and the pad enable with the core clock, decodes the frames again and compares
 *                the result with the entries that m_i3c_tgt_core takes from the receive crossing,
 *                with the bytes it writes into the transmit crossing and with its settings.
 *                PARA_FULL = 0: private and group messages, acknowledge, pad enable.
 *                PARA_FULL = 1: also command codes, settings, replies, HDR and requests.
 *                CDC-010: the three pins pass one synchronizer each, never used as one bus.
 *                An expected entry and the entry of the core meet in two small queues, so their
 *                order counts and not the cycle. A side that waits too long is a lost or an
 *                extra byte.
 *                Where the bus does not give a certain answer the checker is silent: state LOST
 *                waits for the next STOP of the core, and unsure HDR bits are masked.
 */
`timescale 1ns/1ps

module m_i3c_sfty_tgt #(
  // Parameter Description: 1 builds the checker of the target role, 0 gives constant outputs.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: 0 builds SM-08A only, 1 builds SM-08A and SM-08B.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_FULL = 32'd1,
  // Parameter Description: Highest protocol version, limits i_cfg_ver_eff as in m_i3c_tgt_ccc.
  // Parameter values: 0 to 2; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_MAX_VER = 32'd2,
  // Parameter Description: 1 when the target can ask for the controller role.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  // Parameter Description: 1 when the target has HDR-DDR.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 when the target has HDR-BT.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  // Parameter Description: Number of virtual targets.
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: targets
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: Number of group addresses of each virtual target.
  // Parameter values: 0 to 4; default is 2.
  // Parameter unit: addresses
  parameter logic [31:0] PARA_GRP_NUM = 32'd2,
  localparam logic [31:0] LPARA_VT_MAX   = 32'd4,
  localparam logic [31:0] LPARA_GRP_MAX  = 32'd16,
  localparam logic [31:0] LPARA_GRP_USED = PARA_GRP_NUM * PARA_VTGT_NUM,
  localparam logic [31:0] LPARA_VT2      = 32'd2,
  localparam logic [31:0] LPARA_VT3      = 32'd3,
  localparam logic [31:0] LPARA_BCAST    = 32'h7E,
  localparam logic [31:0] LPARA_HJ_HDR   = 32'h04,
  localparam logic [31:0] LPARA_ENTHDR   = 32'h04,
  localparam logic [31:0] LPARA_CODE_DDR = 32'd0,
  localparam logic [31:0] LPARA_CODE_BT  = 32'd3,
  localparam logic [31:0] LPARA_SETTLE   = 32'd15,
  localparam logic [31:0] LPARA_PEND_AGE = 32'd8,
  localparam logic [31:0] LPARA_BIT_LAST = 32'd7,
  localparam logic [31:0] LPARA_BIT_T    = 32'd8,
  localparam logic [31:0] LPARA_IDX_MAX  = 32'd7,
  localparam logic [31:0] LPARA_FALL_X   = 32'd3,
  localparam logic [31:0] LPARA_FALL_R   = 32'd2,
  localparam logic [31:0] LPARA_WAIT     = 32'd63,
  localparam logic [31:0] LPARA_SET_W    = 32'd45,
  localparam logic [31:0] LPARA_EV_STOP  = 32'd1,
  localparam logic [31:0] LPARA_EV_RST   = 32'd2,
  localparam logic [31:0] LPARA_EV_EXIT  = 32'd3,
  localparam logic [31:0] LPARA_EV_PAR   = 32'd4,
  localparam logic [31:0] LPARA_PAIR_1   = 32'd0,
  localparam logic [31:0] LPARA_PAIR_4   = 32'd3,
  localparam logic [31:0] LPARA_PAIR_9   = 32'd8,
  localparam logic [31:0] LPARA_PAIR_24  = 32'd23,
  localparam logic [31:0] LPARA_BLOCK    = 32'd32,
  localparam logic [31:0] LPARA_BYTE_LAST = 32'd31,
  localparam logic [31:0] LPARA_HEAD_BT  = 32'd4,
  localparam logic [31:0] LPARA_FLUSH    = 32'd31,
  localparam logic [31:0] LPARA_MATCH    = 32'd15,
  localparam logic [31:0] LPARA_DAA_ACK  = 32'd72,
  localparam logic [31:0] LPARA_DAA_MAX  = 32'd73,
  localparam logic [31:0] LPARA_TYPE_SW  = 32'd3,
  localparam logic [31:0] LPARA_RES_DONE = 32'd1,
  localparam logic [31:0] LPARA_RES_NACK = 32'd2,
  localparam logic [31:0] LPARA_RES_ACKED = 32'd3,
  localparam logic [31:0] LPARA_RES_LOST = 32'd6,
  localparam logic [31:0] LPARA_EXP_W    = 32'd21,
  localparam logic [31:0] LPARA_END_PAR  = 32'h02,
  localparam logic [31:0] LPARA_IDX_2    = 32'd2,
  localparam logic [31:0] LPARA_IDX_3    = 32'd3,
  localparam logic [31:0] LPARA_IDX_4    = 32'd4,
  localparam logic [31:0] LPARA_IDX_5    = 32'd5
) (
  // Clock and reset
  input  wire              i_clk_core,
  input  wire              i_rst_n_core,

  // Pins and pad enable of the target, asynchronous
  input  wire              i_pad_scl,
  input  wire              i_pad_sda,
  input  wire              i_tgt_sda_oe,

  // State of the role: 1 when the controller role drives the pads; the target follows the bus
  input  wire              i_role_sel,
  input  wire              i_tgt_en,

  // Taps of m_i3c_tgt_core: entry of the receive crossing, byte {last, data} of the transmit
  // crossing, drop of all unsent bytes, event pulses
  input  wire              i_tap_rx_pop,
  input  wire  [11:0]      i_tap_rx_entry,
  input  wire              i_tap_tx_wr,
  input  wire  [8:0]       i_tap_tx_byte,
  input  wire              i_tap_tx_flush,
  input  wire  [11:0]      i_tap_evt,
  input  wire  [1:0]       i_tx_vt,
  input  wire  [15:0]      i_tx_len,

  // Identity and settings that rule the answers, quasi-static while the target is on
  input  wire  [3:0]       i_ent_on,
  input  wire  [3:0]       i_ent_sa_vld,
  input  wire  [3:0][6:0]  i_ent_sa,
  input  wire  [3:0][47:0] i_ent_pid,
  input  wire  [3:0][7:0]  i_ent_bcr,
  input  wire  [3:0][7:0]  i_ent_dcr,
  input  wire              i_ent_nack_priv,
  input  wire              i_ent_daa_ent,
  input  wire              i_ent_daa_dasa,
  input  wire              i_ent_daa_aasa,
  input  wire              i_cfg_i2c_en,
  input  wire              i_cfg_ddr_en,
  input  wire              i_cfg_bt_en,
  input  wire  [1:0]       i_cfg_ver_eff,

  // Results of command codes as the core holds them
  input  wire  [3:0]       i_da_vld,
  input  wire  [3:0][6:0]  i_da,
  input  wire  [15:0]      i_grp_vld,
  input  wire  [15:0][6:0] i_grp,
  input  wire              i_ibi_on,
  input  wire              i_crr_on,
  input  wire              i_hj_on,
  input  wire  [15:0]      i_mrl,
  input  wire  [15:0]      i_mwl,

  // Request of the core
  input  wire              i_req_pend,
  input  wire  [1:0]       i_req_type,
  input  wire  [1:0]       i_req_vt,
  input  wire              i_req_mdb_en,
  input  wire  [7:0]       i_req_mdb,
  input  wire  [2:0]       i_req_plen,
  input  wire  [31:0]      i_req_data,

  // Error injection: level, group {settings, ACK, sent byte, received byte}, pulse when used
  input  wire              i_inj,
  input  wire  [3:0]       i_inj_grp,
  output logic             o_inj_done,

  // Alarm pulse
  output logic             o_err
);

  if (PARA_EN_TGT != 32'd0) begin : gen_tgt

    // --------------------------------------------------------------------------------------------
    // Types
    // --------------------------------------------------------------------------------------------

    // Frame decoder
    typedef enum logic [2:0] {
      ENUM_ST_TCHK_IDLE = 3'd0,
      ENUM_ST_TCHK_ADDR = 3'd1,
      ENUM_ST_TCHK_ACK  = 3'd2,
      ENUM_ST_TCHK_WR   = 3'd3,
      ENUM_ST_TCHK_RD   = 3'd4,
      ENUM_ST_TCHK_SKIP = 3'd5,
      ENUM_ST_TCHK_HDR  = 3'd6,
      ENUM_ST_TCHK_LOST = 3'd7
    } fsm_tchk_type_def;

    // Tag of an entry
    typedef enum logic [3:0] {
      ENUM_TAG_DATA = 4'd0,
      ENUM_TAG_OPEN = 4'd1,
      ENUM_TAG_CMD  = 4'd2,
      ENUM_TAG_END  = 4'd3,
      ENUM_TAG_REQ  = 4'd5,
      ENUM_TAG_LAST = 4'd6,
      ENUM_TAG_LERR = 4'd7
    } rx_tag_type_def;

    // Owner of the bytes after an acknowledge
    typedef enum logic [2:0] {
      ENUM_KIND_PRIV = 3'd0,
      ENUM_KIND_CCC  = 3'd1,
      ENUM_KIND_DIR  = 3'd2,
      ENUM_KIND_DAA  = 3'd3,
      ENUM_KIND_REQ  = 3'd4
    } seg_kind_type_def;

    // HDR mode of the bus as this target sees it
    typedef enum logic [1:0] {
      ENUM_MODE_NONE = 2'd0,
      ENUM_MODE_DDR  = 2'd1,
      ENUM_MODE_BT   = 2'd2
    } hdr_mode_type_def;

    // Kind of a request
    typedef enum logic [1:0] {
      ENUM_REQ_IBI  = 2'd0,
      ENUM_REQ_ROLE = 2'd1,
      ENUM_REQ_HJ   = 2'd2
    } req_kind_type_def;

    // --------------------------------------------------------------------------------------------
    // Signals
    // --------------------------------------------------------------------------------------------

    // Line sampler
    logic                  w_scl_sync;
    logic                  w_sda_sync;
    logic                  w_oe_sync;
    logic [1:0]            reg_scl;
    logic [2:0]            reg_sda;
    logic [2:0]            reg_oe;
    logic                  reg_rise;
    logic                  reg_fall;
    logic                  reg_start;
    logic                  reg_stop;
    logic                  w_bus;
    logic                  w_tgt_val;
    logic                  w_drv;
    logic                  w_sda_fall;
    logic [2:0]            reg_fall_cnt;
    logic                  reg_fall_amb;
    logic                  w_exit;
    logic                  w_restart;
    logic                  w_restart_amb;

    // Settings watch
    logic [1:0]            w_ver;
    logic                  reg_v11;
    logic [LPARA_SET_W-1:0] w_set_now;
    logic [LPARA_SET_W-1:0] reg_set_now;
    logic                  reg_set_chg;
    logic [3:0]            reg_settle;
    logic                  w_settled;

    // Frame decoder
    fsm_tchk_type_def      reg_fsm_tchk_current_state;
    fsm_tchk_type_def      w_fsm_tchk_nxt_state;
    fsm_tchk_type_def      w_step_state;
    fsm_tchk_type_def      w_ack_state;
    fsm_tchk_type_def      w_wr_state;
    logic                  w_st_idle;
    logic                  w_st_addr;
    logic                  w_st_ack;
    logic                  w_st_wr;
    logic                  w_st_rd;
    logic                  w_st_hdr;
    logic                  w_st_lost;
    logic                  w_framed;
    logic                  w_start;
    logic                  w_stop;
    logic                  w_lost;
    logic                  reg_armed;
    logic                  w_unarm;
    logic                  reg_fresh;
    logic [3:0]            reg_cnt;
    logic                  w_bit_last;
    logic                  w_bit_t;
    logic [2:0]            reg_idx;
    logic                  w_idx_first;
    logic [7:0]            reg_sh;
    logic                  reg_sh_par;
    logic                  w_par_ok;
    logic                  w_byte_wr;
    logic                  w_byte_rd;
    logic                  reg_byte_full;
    seg_kind_type_def      reg_kind;
    seg_kind_type_def      w_kind_nxt;
    logic                  reg_i2c;
    logic                  w_ack_raw;
    logic                  w_ack_rise;
    logic                  reg_ack_ev;
    logic                  reg_ack_drv;
    logic                  reg_ack_err;
    logic                  reg_ack_low;
    fsm_tchk_type_def      reg_ack_state;
    seg_kind_type_def      reg_ack_kind;

    // Address compare
    logic [6:0]            reg_cmp_addr;
    logic                  w_hit_en;
    logic [3:0]            reg_hit_dyn;
    logic [3:0]            reg_hit_sa;
    logic [15:0]           w_hit_grp;
    logic [3:0]            w_hit_grp_vt;
    logic                  reg_any_da;
    logic [6:0]            w_near_bits;
    logic                  reg_is_7e;
    logic                  reg_near;
    logic                  reg_own;
    logic                  reg_sta;
    logic                  reg_grp;
    logic                  reg_dir_hit;
    logic                  reg_allow;
    logic [3:0]            w_vt_hits;
    logic [1:0]            reg_vt;
    logic                  reg_vt_one;
    logic                  reg_vt_ok;
    logic                  w_rnw;

    // Decisions for the acknowledge
    logic                  reg_h_req;
    logic                  reg_h_uns;
    logic                  reg_h_bcast;
    logic                  reg_h_dir;
    logic                  reg_h_wr;
    logic                  reg_h_rd;
    logic                  reg_h_daa;
    logic                  reg_h_te0;
    logic                  w_ack_err;
    logic                  w_ack_priv;
    logic                  w_rd_none;
    logic [7:0]            w_open_data;

    // Command codes, as far as the frame depends on them
    logic [7:0]            reg_code;
    logic                  reg_code_got;
    logic                  reg_defb_got;
    logic                  reg_daa_on;
    logic                  reg_dir_st;
    logic                  w_code_byte;
    logic                  w_enthdr;
    logic                  reg_ccc_par;
    logic                  w_par_hid;
    hdr_mode_type_def      w_mode_nxt;
    hdr_mode_type_def      reg_mode;
    logic [3:0]            reg_exit_evt;
    logic                  w_exit_late;

    // Request of this target
    req_kind_type_def      w_req_type;
    logic                  reg_pend_last;
    logic [3:0]            reg_pend_age;
    logic                  w_pend_sure;
    logic [7:0]            reg_rq_byte;
    logic                  reg_rq_bit;
    logic                  reg_rq_pay;
    logic                  reg_rq_join;
    logic                  reg_rq_uns;
    logic                  reg_rq_lost;
    logic                  w_rq_lost;

    // Pad enable check
    logic                  w_drv_err;
    logic [2:0]            reg_idle_drv;
    logic                  w_idle_err;

    // Expected entries, entries of the core, compare
    logic                  w_a_exp_vld;
    logic [7:0]            w_a_exp_skip;
    rx_tag_type_def        w_a_exp_tag;
    logic [7:0]            w_a_exp_data;
    logic                  w_b_exp_vld;
    logic [LPARA_EXP_W-1:0] w_b_exp;
    logic                  reg_exp_we;
    logic [LPARA_EXP_W-1:0] reg_exp_in;
    logic [3:0][LPARA_EXP_W-1:0] reg_exp_mem;
    logic [2:0]            reg_exp_wptr;
    logic [2:0]            reg_exp_rptr;
    logic                  w_exp_av;
    logic                  w_exp_full;
    logic [LPARA_EXP_W-1:0] w_exp_head;
    logic [3:0]            w_tap_type;
    logic [3:0]            reg_tap_type;
    logic                  w_tap_keep;
    logic                  reg_tap_we;
    logic [11:0]           reg_tap_in;
    logic [3:0][11:0]      reg_tap_mem;
    logic [2:0]            reg_tap_wptr;
    logic [2:0]            reg_tap_rptr;
    logic                  w_tap_av;
    logic                  w_tap_full;
    logic [11:0]           w_tap_head;
    logic                  w_pair;
    logic                  w_drop;
    logic                  w_i2c_unf;
    logic                  w_q_clr;
    logic                  w_wait_tick;
    logic [5:0]            reg_wait;
    logic                  w_wait_end;
    logic                  w_old_hdr;
    logic                  reg_wait_err;
    logic                  reg_cmp_vld;
    logic [LPARA_EXP_W-1:0] reg_cmp_exp;
    logic [11:0]           reg_cmp_tap;
    logic                  w_cmp_hdr;
    logic [7:0]            w_cmp_skip;
    rx_tag_type_def        w_cmp_exp_tag;
    logic [7:0]            w_cmp_data;
    rx_tag_type_def        w_cmp_tag;
    logic                  w_cmp_tag_ok;
    logic                  w_cmp_data_ok;
    logic                  w_cmp_own;
    logic                  reg_cmp_err;
    logic                  reg_cmp_own;

    // Copy of the bytes to send
    logic [7:0][8:0]       reg_txq_mem;
    logic [3:0]            reg_txq_wptr;
    logic [3:0]            reg_txq_rptr;
    logic [8:0]            reg_txq_head;
    logic                  reg_txq_av;
    logic                  w_txq_full;
    logic                  reg_txq_uns;
    logic                  reg_txc_go;
    logic                  reg_txc_hdr;
    logic                  reg_txc_bt;
    logic [7:0]            reg_txc_byte;
    logic                  w_txq_set;
    logic                  w_txq_miss;
    logic                  w_txc_vld;
    logic                  w_txc_same;
    logic                  w_txc_zero;
    logic                  w_txc_pop;
    logic                  w_txc_err;
    logic                  reg_txc_err;
    logic                  reg_tx_last;
    logic                  w_t_err;
    logic                  w_msg_rd;

    // Signals of SM-08B
    logic                  w_b_txc_vld;
    logic [7:0]            w_txc_byte;
    logic                  w_b_txc_hdr;
    logic                  w_b_txc_bt;
    logic                  w_b_rd_open;
    logic                  w_b_ack_know;
    logic                  w_b_ack_val;
    logic [6:0]            w_b_addr;
    logic                  w_b_rnw;
    logic                  w_b_quiet;
    logic                  w_b_flush;
    logic                  w_b_txq_uns;
    logic                  w_b_err;
    logic                  w_b_inj_use;

    // Injection and alarm
    logic                  reg_inj_used;
    logic [3:0]            w_inj;
    logic                  w_inj_use;
    logic                  reg_step_err;
    logic                  w_err;
    logic                  reg_inj_done;
    logic                  reg_alarm;

    // Lowest entry of a hit vector
    function automatic logic [1:0] f_first(input logic [3:0] hit);
      casez (hit)
        4'b???1: return 2'd0;
        4'b??10: return 2'd1;
        4'b?100: return LPARA_VT2[1:0];
        4'b1000: return LPARA_VT3[1:0];
        default: return 2'd0;
      endcase
    endfunction

    // --------------------------------------------------------------------------------------------
    // Line sampler, CDC-010
    // --------------------------------------------------------------------------------------------

    // Own synchronizers; an idle bus is high
    m_vlsit_afifo_cell_sync #(
      .PARA_AFIFO_CELL_RST_VAL (32'd1)
    ) u_sync_scl (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (i_pad_scl),
      .o_q         (w_scl_sync)
    );

    m_vlsit_afifo_cell_sync #(
      .PARA_AFIFO_CELL_RST_VAL (32'd1)
    ) u_sync_sda (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (i_pad_sda),
      .o_q         (w_sda_sync)
    );

    m_vlsit_afifo_cell_sync u_sync_oe (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (i_tgt_sda_oe),
      .o_q         (w_oe_sync)
    );

    // History and bus events. In the cycle of reg_rise and reg_fall, reg_sda[0] is the sample of
    // the edge cycle and reg_sda[2] the sample two cycles before. START and STOP need SCL high in
    // the sample before, at and after the change of SDA, so one cycle of skew makes no false event.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_sample
      if (!i_rst_n_core) begin
        reg_scl   <= 2'b11;
        reg_sda   <= 3'b111;
        reg_oe    <= 3'b000;
        reg_rise  <= 1'b0;
        reg_fall  <= 1'b0;
        reg_start <= 1'b0;
        reg_stop  <= 1'b0;
      end else begin
        reg_scl   <= {reg_scl[0], w_scl_sync};
        reg_sda   <= {reg_sda[1:0], w_sda_sync};
        reg_oe    <= {reg_oe[1:0], w_oe_sync};
        reg_rise  <= w_scl_sync & ~reg_scl[0];
        reg_fall  <= ~w_scl_sync & reg_scl[0];
        reg_start <= w_scl_sync & (&reg_scl) & reg_sda[1] & ~reg_sda[0];
        reg_stop  <= w_scl_sync & (&reg_scl) & ~reg_sda[1] & reg_sda[0];
      end
    end

    // Bus level at the edge; level and enable of this target before the edge
    assign w_bus     = reg_sda[0];
    assign w_tgt_val = reg_sda[2];
    assign w_drv     = reg_oe[2];

    // Falls of SDA while SCL is low. A fall in the sample of the SCL fall can be on either side.
    assign w_sda_fall = reg_sda[1] & ~reg_sda[0];

    // SDA falls since the last SCL fall. A fall close to an SCL edge makes the count ambiguous.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_falls
      if (!i_rst_n_core) begin
        reg_fall_cnt <= 3'd0;
        reg_fall_amb <= 1'b0;
      end else begin
        reg_fall_amb <= reg_fall ? w_sda_fall : reg_fall_amb;
        case ({reg_fall, w_sda_fall & ~(|reg_scl) & ~(&reg_fall_cnt)})
          2'b01:   reg_fall_cnt <= reg_fall_cnt + 3'd1;
          2'b00:   reg_fall_cnt <= reg_fall_cnt;
          default: reg_fall_cnt <= 3'd0;
        endcase
      end
    end

    // Exit: fourth fall. Restart: exactly two falls, then SCL rises with SDA high.
    assign w_exit        = w_st_hdr & w_sda_fall & ~(|reg_scl) & (reg_fall_cnt == LPARA_FALL_X[2:0]);
    assign w_restart     = w_st_hdr & reg_rise & w_bus & ~reg_fall_amb
                           & (reg_fall_cnt == LPARA_FALL_R[2:0]);
    // A fall close to an SCL edge: restart or not is unsure
    assign w_restart_amb = w_st_hdr & reg_rise & w_bus & reg_fall_amb
                           & ((reg_fall_cnt == LPARA_FALL_R[2:0]) | (reg_fall_cnt == 3'd1));

    // --------------------------------------------------------------------------------------------
    // Settings watch
    // --------------------------------------------------------------------------------------------

    assign w_ver     = (i_cfg_ver_eff > PARA_MAX_VER[1:0]) ? PARA_MAX_VER[1:0] : i_cfg_ver_eff;
    assign w_set_now = {i_ent_on, i_ent_sa_vld, i_ent_sa, i_ent_nack_priv, i_ent_daa_ent,
                        i_ent_daa_dasa, i_ent_daa_aasa, i_cfg_i2c_en, i_cfg_ddr_en, i_cfg_bt_en,
                        i_cfg_ver_eff};
    // The settings are quiet for long enough
    assign w_settled = (reg_settle == LPARA_SETTLE[3:0]);

    // A change of a setting gives no certain answer in the running frame. After the switch-on the
    // checker needs some quiet cycles to know that it saw the first START of the engine.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_settle
      if (!i_rst_n_core) begin
        reg_v11     <= 1'b0;
        reg_set_now <= '0;
        reg_set_chg <= 1'b0;
        reg_settle  <= 4'd0;
      end else begin
        reg_v11     <= |w_ver;
        reg_set_now <= w_set_now;
        reg_set_chg <= (w_set_now != reg_set_now);
        case ({~i_tgt_en | reg_set_chg, w_settled})
          2'b00:   reg_settle <= reg_settle + 4'd1;
          2'b01:   reg_settle <= reg_settle;
          default: reg_settle <= 4'd0;
        endcase
      end
    end

    // --------------------------------------------------------------------------------------------
    // Frame decoder
    // --------------------------------------------------------------------------------------------

    // Decoded state
    assign w_st_idle = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_IDLE);
    assign w_st_addr = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_ADDR);
    assign w_st_ack  = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_ACK);
    assign w_st_wr   = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_WR);
    assign w_st_rd   = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_RD);
    assign w_st_hdr  = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_HDR);
    assign w_st_lost = (reg_fsm_tchk_current_state == ENUM_ST_TCHK_LOST);

    // START and STOP count only outside HDR, where SDA also moves while SCL is high
    assign w_framed = ~w_st_hdr & ~w_st_lost;
    assign w_start  = w_framed & reg_start;
    assign w_stop   = w_framed & reg_stop;

    // Bit position
    assign w_bit_last  = reg_rise & (reg_cnt == LPARA_BIT_LAST[3:0]);
    assign w_bit_t     = reg_rise & (reg_cnt == LPARA_BIT_T[3:0]);
    assign w_ack_raw   = w_st_ack & reg_rise;
    assign w_ack_rise  = w_st_ack & reg_ack_ev;
    assign w_byte_wr   = w_st_wr & w_bit_t;
    assign w_byte_rd   = w_st_rd & w_bit_t & (reg_kind != ENUM_KIND_DAA);
    assign w_idx_first = (reg_idx == 3'd0);

    // Next state after the acknowledge
    always_comb begin : p_com_ack_state
      w_ack_state = ENUM_ST_TCHK_SKIP;
      w_kind_nxt  = ENUM_KIND_PRIV;
      casez ({reg_h_req, reg_h_uns, w_drv, reg_h_bcast, reg_h_dir, reg_h_wr, reg_h_rd, reg_h_daa})
        8'b1???_????: begin
          w_ack_state = (~w_bus & reg_rq_pay) ? ENUM_ST_TCHK_RD : ENUM_ST_TCHK_SKIP;
          w_kind_nxt  = ENUM_KIND_REQ;
        end
        8'b01??_????: begin
          w_ack_state = ENUM_ST_TCHK_SKIP;
        end
        8'b0011_????: begin
          w_ack_state = ENUM_ST_TCHK_WR;
          w_kind_nxt  = ENUM_KIND_CCC;
        end
        8'b0010_1???: begin
          w_ack_state = w_rnw ? ENUM_ST_TCHK_RD : ENUM_ST_TCHK_WR;
          w_kind_nxt  = ENUM_KIND_DIR;
        end
        8'b0010_01??: begin
          w_ack_state = ENUM_ST_TCHK_WR;
        end
        8'b0010_001?: begin
          w_ack_state = ENUM_ST_TCHK_RD;
        end
        8'b0010_0001: begin
          w_ack_state = ENUM_ST_TCHK_RD;
          w_kind_nxt  = ENUM_KIND_DAA;
        end
        default: begin
          w_ack_state = reg_h_te0 ? ENUM_ST_TCHK_HDR : ENUM_ST_TCHK_SKIP;
        end
      endcase
    end

    // The acknowledge is decoded in the cycle of the SCL rise and used one cycle later, for the
    // logic depth
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ack
      if (!i_rst_n_core) begin
        reg_ack_ev    <= 1'b0;
        reg_ack_drv   <= 1'b0;
        reg_ack_err   <= 1'b0;
        reg_ack_low   <= 1'b0;
        reg_ack_state <= ENUM_ST_TCHK_SKIP;
        reg_ack_kind  <= ENUM_KIND_PRIV;
      end else begin
        reg_ack_ev    <= w_ack_raw;
        reg_ack_drv   <= w_drv;
        reg_ack_err   <= w_ack_err;
        reg_ack_low   <= w_st_ack & (reg_ack_low | ~reg_scl[0]);
        reg_ack_state <= w_ack_state;
        reg_ack_kind  <= w_kind_nxt;
      end
    end

    // Next state after a received byte: a command code with wrong parity makes the target wait for
    // the exit pattern
    always_comb begin : p_com_wr_state
      w_wr_state = ENUM_ST_TCHK_WR;
      casez ({w_code_byte, w_par_ok, w_enthdr, reg_i2c})
        4'b10??: w_wr_state = ENUM_ST_TCHK_HDR;
        4'b111?: w_wr_state = ENUM_ST_TCHK_HDR;
        4'b00?0: w_wr_state = ENUM_ST_TCHK_SKIP;
        default: w_wr_state = ENUM_ST_TCHK_WR;
      endcase
    end

    // Step inside a frame
    always_comb begin : p_com_step
      w_step_state = reg_fsm_tchk_current_state;
      case (reg_fsm_tchk_current_state)
        ENUM_ST_TCHK_ADDR: begin
          if (w_bit_last)
            w_step_state = ENUM_ST_TCHK_ACK;
        end
        ENUM_ST_TCHK_ACK: begin
          if (w_ack_rise)
            w_step_state = reg_ack_state;
        end
        ENUM_ST_TCHK_WR: begin
          if (w_bit_t)
            w_step_state = w_wr_state;
        end
        ENUM_ST_TCHK_RD: begin
          if (w_rd_none | w_i2c_unf)
            w_step_state = ENUM_ST_TCHK_SKIP;
        end
        ENUM_ST_TCHK_HDR: begin
          if (w_exit)
            w_step_state = ENUM_ST_TCHK_SKIP;
        end
        ENUM_ST_TCHK_LOST: begin
          if (i_tap_evt[LPARA_EV_STOP[3:0]])
            w_step_state = ENUM_ST_TCHK_IDLE;
        end
        default: begin
          w_step_state = reg_fsm_tchk_current_state;
        end
      endcase
    end

    // Role change, an alarm and an unknown state of the engine come first, then the switch-off,
    // STOP and START
    always_comb begin : p_com_nxt
      w_fsm_tchk_nxt_state = w_step_state;
      casez ({i_role_sel, ~i_tgt_en, w_lost, w_stop, w_start})
        5'b1????: w_fsm_tchk_nxt_state = ENUM_ST_TCHK_LOST;
        5'b01???: w_fsm_tchk_nxt_state = ENUM_ST_TCHK_IDLE;
        5'b001??: w_fsm_tchk_nxt_state = ENUM_ST_TCHK_LOST;
        5'b0001?: w_fsm_tchk_nxt_state = ENUM_ST_TCHK_IDLE;
        5'b00001: w_fsm_tchk_nxt_state = ENUM_ST_TCHK_ADDR;
        default:  w_fsm_tchk_nxt_state = w_step_state;
      endcase
    end

    // Current state
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_state
      if (!i_rst_n_core)
        reg_fsm_tchk_current_state <= ENUM_ST_TCHK_IDLE;
      else
        reg_fsm_tchk_current_state <= w_fsm_tchk_nxt_state;
    end

    // Reasons to lose the frame: START too early after the switch-on, changed setting, an error
    // that the engine reported itself, an exit that only the engine saw, any alarm of this checker
    assign w_lost = (w_st_idle & reg_start & ~w_settled) | (reg_set_chg & ~w_st_idle) | w_par_hid
                    | reg_cmp_own | w_exit_late | w_err;

    // Checks are armed by a START and end when the frame is not certain any more
    assign w_unarm = i_role_sel | ~i_tgt_en | w_lost | w_st_lost | (w_ack_rise & reg_h_uns);

    // Armed: the START of the frame was seen. Fresh: no header yet after the START.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_armed
      if (!i_rst_n_core) begin
        reg_armed <= 1'b0;
        reg_fresh <= 1'b0;
      end else begin
        reg_armed <= ~w_unarm & (reg_armed | w_start);
        reg_fresh <= w_start ? w_st_idle : reg_fresh;
      end
    end

    // Bit and byte counters
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cnt
      if (!i_rst_n_core) begin
        reg_cnt <= 4'd0;
        reg_idx <= 3'd0;
      end else begin
        casez ({w_start | w_ack_rise | w_bit_t | (w_st_addr & w_bit_last), reg_rise})
          2'b1?:   reg_cnt <= 4'd0;
          2'b01:   reg_cnt <= reg_cnt + 4'd1;
          default: reg_cnt <= reg_cnt;
        endcase
        case ({w_start | w_ack_rise, w_bit_t & (reg_idx != LPARA_IDX_MAX[2:0])})
          2'b01:   reg_idx <= reg_idx + 3'd1;
          2'b00:   reg_idx <= reg_idx;
          default: reg_idx <= 3'd0;
        endcase
      end
    end

    // Shift register. Bits that this target drives are taken before the edge.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_shift
      if (!i_rst_n_core) begin
        reg_sh        <= 8'd0;
        reg_sh_par    <= 1'b0;
        reg_byte_full <= 1'b0;
      end else begin
        reg_sh        <= (reg_rise & ~w_bit_t & ~w_st_ack)
                         ? {reg_sh[6:0], (w_st_rd & (reg_kind != ENUM_KIND_DAA)) ? w_tgt_val : w_bus}
                         : reg_sh;
        reg_sh_par    <= ^reg_sh;
        reg_byte_full <= w_st_rd & w_bit_last;
      end
    end

    // Ninth bit of a received byte is odd parity
    assign w_par_ok = w_bus ^ reg_sh_par;

    // Owner of the bytes
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_kind
      if (!i_rst_n_core) begin
        reg_kind <= ENUM_KIND_PRIV;
        reg_i2c  <= 1'b0;
      end else if (w_ack_rise) begin
        reg_kind <= reg_ack_kind;
        reg_i2c  <= reg_sta & (reg_ack_kind == ENUM_KIND_PRIV);
      end
    end

    // --------------------------------------------------------------------------------------------
    // Address compare
    // --------------------------------------------------------------------------------------------

    // The hits freeze when SCL falls after the last header bit, because a command code can change
    // the addresses at that edge
    assign w_hit_en    = ~w_st_ack | (reg_scl[0] & ~reg_ack_low);
    assign w_near_bits = reg_cmp_addr ^ LPARA_BCAST[6:0];
    assign w_rnw       = w_st_hdr ? w_b_rnw : reg_sh[0];

    for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_vt
      // Dynamic address, or static address of a virtual target without one
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_hit_vt
        if (!i_rst_n_core) begin
          reg_hit_dyn[v] <= 1'b0;
          reg_hit_sa[v]  <= 1'b0;
        end else if (w_hit_en) begin
          reg_hit_dyn[v] <= i_da_vld[v] & i_ent_on[v] & (i_da[v] == reg_cmp_addr);
          reg_hit_sa[v]  <= ~i_da_vld[v] & i_ent_on[v] & i_ent_sa_vld[v] & ~w_st_hdr
                            & (i_ent_sa[v] == reg_cmp_addr);
        end
      end

      // Any group address of a virtual target
      if ((v < PARA_VTGT_NUM) && (PARA_GRP_NUM != 32'd0)) begin : gen_grp_vt
        // Any group address of this virtual target
        assign w_hit_grp_vt[v] = |w_hit_grp[(v*PARA_GRP_NUM) +: PARA_GRP_NUM];
      end else begin : gen_no_grp_vt
        // No group address here
        assign w_hit_grp_vt[v] = 1'b0;
      end
    end

    for (genvar e = 0; e < LPARA_GRP_MAX; e++) begin : gen_grp
      if (e < LPARA_GRP_USED) begin : gen_used
        logic reg_hit;
        // Group address of the header byte
        assign w_hit_grp[e] = reg_hit;
        // Group address
        always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_hit_grp
          if (!i_rst_n_core)
            reg_hit <= 1'b0;
          else if (w_hit_en)
            reg_hit <= i_grp_vld[e] & (i_grp[e] == reg_cmp_addr);
        end
      end else begin : gen_unused
        logic w_unused_grp;
        // Entry that does not exist
        assign w_hit_grp[e] = 1'b0;
        assign w_unused_grp   = &{1'b0, i_grp_vld[e], i_grp[e], w_hit_grp[e]};
      end
    end

    // Compared address, broadcast address and its one-bit neighbors
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_addr
      if (!i_rst_n_core) begin
        reg_cmp_addr <= 7'd0;
        reg_is_7e    <= 1'b0;
        reg_near     <= 1'b0;
        reg_any_da   <= 1'b0;
      end else if (w_hit_en) begin
        reg_cmp_addr <= w_st_hdr ? w_b_addr : reg_sh[7:1];
        reg_is_7e    <= ~(|w_near_bits);
        reg_near     <= (|w_near_bits) & ~(|(w_near_bits & (w_near_bits - 7'd1)));
        reg_any_da   <= |i_da_vld;
      end
    end

    // Class of the address: dynamic, static for I2C, group. The virtual target is compared only
    // when one of them is hit.
    assign w_vt_hits = (|(reg_hit_dyn | reg_hit_sa)) ? (reg_hit_dyn | reg_hit_sa) : w_hit_grp_vt;

    // Class and virtual target of the header byte
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_class
      if (!i_rst_n_core) begin
        reg_own     <= 1'b0;
        reg_sta     <= 1'b0;
        reg_grp     <= 1'b0;
        reg_dir_hit <= 1'b0;
        reg_allow   <= 1'b0;
        reg_vt      <= 2'd0;
        reg_vt_one  <= 1'b0;
      end else begin
        reg_own     <= |reg_hit_dyn;
        reg_sta     <= (|reg_hit_sa) & i_cfg_i2c_en & ~(|reg_hit_dyn);
        reg_grp     <= (|w_hit_grp_vt) & ~(|reg_hit_dyn) & ~((|reg_hit_sa) & i_cfg_i2c_en);
        reg_dir_hit <= (|reg_hit_dyn) | (|reg_hit_sa) | (|w_hit_grp_vt);
        reg_allow   <= ~i_ent_nack_priv & ~reg_dir_st & ~reg_daa_on & ~reg_is_7e;
        reg_vt      <= f_first(w_vt_hits);
        reg_vt_one  <= ~(|(w_vt_hits & (w_vt_hits - 4'd1)));
      end
    end

    // Virtual target of the message to send
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_vt_ok
      if (!i_rst_n_core)
        reg_vt_ok <= 1'b0;
      else
        reg_vt_ok <= (reg_vt == i_tx_vt) | ~reg_vt_one;
    end

    // Allowed reasons for an acknowledge
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_reason
      if (!i_rst_n_core) begin
        reg_h_req   <= 1'b0;
        reg_h_uns   <= 1'b0;
        reg_h_bcast <= 1'b0;
        reg_h_dir   <= 1'b0;
        reg_h_wr    <= 1'b0;
        reg_h_rd    <= 1'b0;
        reg_h_daa   <= 1'b0;
        reg_h_te0   <= 1'b0;
      end else begin
        reg_h_req   <= reg_rq_join & ~reg_rq_lost;
        reg_h_uns   <= reg_rq_uns & ~reg_rq_lost;
        reg_h_bcast <= reg_is_7e & ~w_rnw & ~reg_daa_on;
        reg_h_dir   <= reg_dir_st & reg_dir_hit & ~reg_is_7e;
        reg_h_wr    <= reg_allow & (reg_own | reg_sta | reg_grp) & ~w_rnw;
        reg_h_rd    <= reg_allow & (reg_own | reg_sta) & w_rnw;
        reg_h_daa   <= reg_is_7e & w_rnw & reg_daa_on;
        reg_h_te0   <= reg_any_da & ~reg_daa_on & ((reg_is_7e & w_rnw) | (reg_near & ~w_rnw));
      end
    end

    // Acknowledge of this target: must be there for the broadcast address and a private write, must
    // have a reason in all other headers. A read needs a byte for the addressed virtual target.
    assign w_txq_miss = ~reg_txq_av & ~reg_txq_uns;

    // Acknowledge that the header byte needs, by its reason. Unsure cases give no alarm.
    always_comb begin : p_com_ack_err
      w_ack_err = 1'b0;
      casez ({reg_h_req | reg_h_uns, reg_h_bcast, reg_h_dir, reg_h_wr, reg_h_rd, reg_h_daa})
        6'b1?????: w_ack_err = 1'b0;
        6'b01????: w_ack_err = ~w_drv;
        6'b001???: w_ack_err = w_b_ack_know & (w_drv != (w_b_ack_val ^ w_inj[LPARA_IDX_2[1:0]]));
        6'b0001??: w_ack_err = (w_drv == w_inj[LPARA_IDX_2[1:0]]);
        6'b00001?: w_ack_err = w_drv & (~reg_vt_ok | w_txq_miss);
        6'b000001: w_ack_err = 1'b0;
        default:   w_ack_err = w_drv;
      endcase
    end

    // Message start of a private or group message: {0, virtual target, type}
    assign w_ack_priv  = w_ack_rise & (reg_ack_kind == ENUM_KIND_PRIV) & (reg_h_wr | reg_h_rd)
                         & ((reg_ack_state == ENUM_ST_TCHK_WR) | (reg_ack_state == ENUM_ST_TCHK_RD));
    // Data field of the start entry
    assign w_open_data = {2'b00, reg_vt, reg_sta, 1'b0, reg_grp, w_rnw};

    // --------------------------------------------------------------------------------------------
    // Command codes, as far as the frame depends on them
    // --------------------------------------------------------------------------------------------

    assign w_code_byte = w_st_wr & (reg_kind == ENUM_KIND_CCC) & w_idx_first;
    assign w_enthdr    = (reg_sh[7:3] == LPARA_ENTHDR[4:0]);

    // Code and state of the command
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ccc
      if (!i_rst_n_core) begin
        reg_code     <= 8'd0;
        reg_code_got <= 1'b0;
        reg_defb_got <= 1'b0;
        reg_daa_on   <= 1'b0;
        reg_dir_st   <= 1'b0;
      end else begin
        // 0x92 and 0x9A take a defining byte before the direct part, from version 1.1
        reg_dir_st <= reg_code_got & reg_code[7]
                      & (reg_defb_got | ~reg_v11 | ((reg_code != 8'h92) & (reg_code != 8'h9A)));
        casez ({w_st_idle | w_st_lost, w_ack_rise & reg_h_bcast & reg_ack_drv,
                w_byte_wr & w_code_byte & w_par_ok,
                w_byte_wr & (reg_kind == ENUM_KIND_CCC) & (reg_idx == 3'd1) & w_par_ok})
          4'b1???: begin
            reg_code_got <= 1'b0;
            reg_defb_got <= 1'b0;
            reg_daa_on   <= 1'b0;
          end
          4'b01??: begin
            reg_code_got <= 1'b0;
            reg_defb_got <= 1'b0;
          end
          4'b001?: begin
            reg_code     <= reg_sh;
            reg_code_got <= 1'b1;
            reg_daa_on   <= (reg_sh == 8'h07);
          end
          4'b0001: begin
            reg_defb_got <= 1'b1;
          end
          default: begin
            reg_code_got <= reg_code_got;
          end
        endcase
      end
    end

    // HDR mode; 0 covers modes that this target only waits out
    always_comb begin : p_com_mode
      w_mode_nxt = ENUM_MODE_NONE;
      case ({w_code_byte & w_par_ok & w_enthdr, reg_sh[2:0]})
        {1'b1, LPARA_CODE_DDR[2:0]}: begin
          if (i_cfg_ddr_en & (PARA_EN_HDR_DDR != 32'd0))
            w_mode_nxt = ENUM_MODE_DDR;
        end
        {1'b1, LPARA_CODE_BT[2:0]}: begin
          if (i_cfg_bt_en & (PARA_EN_HDR_BT != 32'd0))
            w_mode_nxt = ENUM_MODE_BT;
        end
        default: begin
          w_mode_nxt = ENUM_MODE_NONE;
        end
      endcase
    end

    // Mode, parity error of a command code seen here, delayed exit event of the core
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_mode
      if (!i_rst_n_core) begin
        reg_mode     <= ENUM_MODE_NONE;
        reg_ccc_par  <= 1'b0;
        reg_exit_evt <= 4'd0;
      end else begin
        reg_mode     <= w_st_hdr ? reg_mode : w_mode_nxt;
        reg_ccc_par  <= ~w_start & (reg_ccc_par | (w_byte_wr & (reg_kind != ENUM_KIND_PRIV) & ~w_par_ok));
        reg_exit_evt <= {reg_exit_evt[2:0], i_tap_evt[LPARA_EV_EXIT[3:0]] & w_st_hdr};
      end
    end

    // The engine reported a parity error that this decoder did not see; the engine left HDR alone
    assign w_par_hid   = reg_armed & i_tap_evt[LPARA_EV_PAR[3:0]] & ~reg_ccc_par;
    assign w_exit_late = w_st_hdr & reg_exit_evt[3];

    // --------------------------------------------------------------------------------------------
    // Request of this target
    // --------------------------------------------------------------------------------------------

    assign w_req_type  = req_kind_type_def'(i_req_type);
    assign w_pend_sure = (reg_pend_age == LPARA_PEND_AGE[3:0]);

    // Header of the request, and the time since the request came or went
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_req
      if (!i_rst_n_core) begin
        reg_pend_last <= 1'b0;
        reg_pend_age  <= 4'd0;
        reg_rq_byte   <= 8'd0;
        reg_rq_bit    <= 1'b0;
        reg_rq_pay    <= 1'b0;
      end else begin
        reg_pend_last <= i_req_pend;
        reg_rq_byte   <= (w_req_type == ENUM_REQ_HJ)
                         ? LPARA_HJ_HDR[7:0]
                         : {i_da[i_req_vt], ~((w_req_type == ENUM_REQ_ROLE) & (PARA_EN_HANDOFF != 32'd0))};
        reg_rq_bit    <= reg_rq_byte[~reg_cnt[2:0]];
        reg_rq_pay    <= (w_req_type == ENUM_REQ_IBI) & i_req_mdb_en;
        case ({i_req_pend != reg_pend_last, w_pend_sure})
          2'b00:   reg_pend_age <= reg_pend_age + 4'd1;
          2'b01:   reg_pend_age <= reg_pend_age;
          default: reg_pend_age <= 4'd0;
        endcase
      end
    end

    // The engine takes part in the arbitration when the request is there at the first SCL fall
    assign w_rq_lost = reg_rq_lost | (reg_rq_bit & ~w_bus);

    // Request of this target in the header: takes part, unsure, or lost to a lower address
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_arb
      if (!i_rst_n_core) begin
        reg_rq_join <= 1'b0;
        reg_rq_uns  <= 1'b0;
        reg_rq_lost <= 1'b0;
      end else begin
        case ({w_start, w_st_addr & reg_fall & (reg_cnt == 4'd0)})
          2'b00: begin
            reg_rq_join <= reg_rq_join;
            reg_rq_uns  <= reg_rq_uns;
          end
          2'b01: begin
            reg_rq_join <= reg_fresh & w_pend_sure & i_req_pend;
            reg_rq_uns  <= reg_fresh & ~w_pend_sure;
          end
          default: begin
            reg_rq_join <= 1'b0;
            reg_rq_uns  <= 1'b0;
          end
        endcase
        reg_rq_lost <= ~w_start & ((w_st_addr & reg_rise) ? w_rq_lost : reg_rq_lost);
      end
    end

    // --------------------------------------------------------------------------------------------
    // Pad enable: no drive in a part of the frame that belongs to others
    // --------------------------------------------------------------------------------------------

    always_comb begin : p_com_drv
      w_drv_err = 1'b0;
      case (reg_fsm_tchk_current_state)
        ENUM_ST_TCHK_IDLE: w_drv_err = w_start & w_settled & reg_oe[0] & w_pend_sure & ~i_req_pend;
        ENUM_ST_TCHK_ADDR: w_drv_err = reg_rise & w_drv & ~reg_rq_join & ~reg_rq_uns;
        ENUM_ST_TCHK_WR:   w_drv_err = reg_rise & (w_drv != (reg_i2c & w_bit_t));
        ENUM_ST_TCHK_SKIP: w_drv_err = reg_rise & w_drv;
        ENUM_ST_TCHK_HDR:  w_drv_err = reg_rise & w_drv & (reg_mode == ENUM_MODE_NONE);
        default:           w_drv_err = 1'b0;
      endcase
    end

    // Drive that stays on an idle bus
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_idle_drv
      if (!i_rst_n_core)
        reg_idle_drv <= 3'd0;
      else
        reg_idle_drv <= (w_st_idle & w_settled & reg_oe[0] & w_pend_sure & ~i_req_pend)
                        ? (reg_idle_drv + 3'd1) : 3'd0;
    end

    // The pad is driven for a long time while the bus is idle
    assign w_idle_err = &reg_idle_drv;

    // --------------------------------------------------------------------------------------------
    // Expected entries
    // --------------------------------------------------------------------------------------------

    // End of the private read: the end bit is low, or the I2C controller did not acknowledge, or
    // the last byte is sent
    assign w_msg_rd  = w_byte_rd & (reg_kind == ENUM_KIND_PRIV);
    assign w_rd_none = w_byte_rd & (reg_i2c ? (w_bus | reg_tx_last) : ~w_tgt_val);

    // Private and group messages. An entry is {HDR, bits that are not compared, tag, byte}.
    always_comb begin : p_com_a_exp
      w_a_exp_vld  = 1'b0;
      w_a_exp_skip = 8'h00;
      w_a_exp_tag  = ENUM_TAG_DATA;
      w_a_exp_data = reg_sh;
      casez ({w_ack_priv, w_byte_wr & (reg_kind == ENUM_KIND_PRIV), w_msg_rd & w_rd_none})
        3'b1??: begin
          w_a_exp_vld  = 1'b1;
          w_a_exp_skip = {2'b00, ~reg_vt_one, ~reg_vt_one, 4'h0};
          w_a_exp_tag  = ENUM_TAG_OPEN;
          w_a_exp_data = w_open_data;
        end
        3'b01?: begin
          w_a_exp_vld  = 1'b1;
          w_a_exp_tag  = (w_par_ok | reg_i2c) ? ENUM_TAG_DATA : ENUM_TAG_END;
          w_a_exp_data = (w_par_ok | reg_i2c) ? reg_sh : LPARA_END_PAR[7:0];
        end
        3'b001: begin
          // I2C: whether the next byte was loaded is not visible on the bus
          w_a_exp_vld  = 1'b1;
          w_a_exp_skip = {3'b000, reg_i2c, reg_i2c, reg_i2c | reg_txq_uns, 2'b00};
          w_a_exp_tag  = ENUM_TAG_END;
          w_a_exp_data = {5'b10000, ~reg_tx_last, 2'b00};
        end
        default: begin
          w_a_exp_vld = 1'b0;
        end
      endcase
    end

    // Queue of expected entries
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_exp
      if (!i_rst_n_core) begin
        reg_exp_we   <= 1'b0;
        reg_exp_in   <= '0;
        reg_exp_mem  <= '0;
        reg_exp_wptr <= 3'd0;
        reg_exp_rptr <= 3'd0;
      end else begin
        reg_exp_we   <= (w_a_exp_vld | w_b_exp_vld) & reg_armed;
        reg_exp_in   <= w_a_exp_vld ? {1'b0, w_a_exp_skip, w_a_exp_tag, w_a_exp_data} : w_b_exp;
        reg_exp_wptr <= w_q_clr ? 3'd0 : (reg_exp_wptr + {2'b00, reg_exp_we});
        reg_exp_rptr <= w_q_clr ? 3'd0 : (reg_exp_rptr + {2'b00, w_pair});
        if (reg_exp_we)
          reg_exp_mem[reg_exp_wptr[1:0]] <= reg_exp_in;
      end
    end

    // Fill level of the expected entries
    assign w_exp_av   = (reg_exp_wptr != reg_exp_rptr);
    assign w_exp_full = (reg_exp_wptr == {~reg_exp_rptr[2], reg_exp_rptr[1:0]});
    assign w_exp_head = reg_exp_mem[reg_exp_rptr[1:0]];

    // --------------------------------------------------------------------------------------------
    // Entries of the core
    // --------------------------------------------------------------------------------------------

    // Type of the message that an entry belongs to
    assign w_tap_type = (i_tap_rx_entry[11:8] == ENUM_TAG_OPEN) ? i_tap_rx_entry[3:0] : reg_tap_type;

    // SM-08A looks only at private, group and I2C messages: types 0, 1, 2, 8, 9
    if (PARA_FULL != 32'd0) begin : gen_keep_all
      // All entries but the result of a request that was unsure
      assign w_tap_keep = ~((i_tap_rx_entry[11:8] == ENUM_TAG_REQ) & reg_rq_uns);
    end else begin : gen_keep_priv
      // Entries of private and group messages only
      assign w_tap_keep = (i_tap_rx_entry[11:8] != ENUM_TAG_REQ) & ~w_tap_type[2] & ~(&w_tap_type[1:0]);
    end

    // Queue of the entries
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tap
      if (!i_rst_n_core) begin
        reg_tap_type <= 4'd0;
        reg_tap_we   <= 1'b0;
        reg_tap_in   <= 12'd0;
        reg_tap_mem  <= '0;
        reg_tap_wptr <= 3'd0;
        reg_tap_rptr <= 3'd0;
      end else begin
        reg_tap_type <= i_tap_rx_pop ? w_tap_type : reg_tap_type;
        reg_tap_we   <= i_tap_rx_pop & w_tap_keep & reg_armed;
        reg_tap_in   <= i_tap_rx_entry;
        reg_tap_wptr <= w_q_clr ? 3'd0 : (reg_tap_wptr + {2'b00, reg_tap_we});
        reg_tap_rptr <= w_q_clr ? 3'd0 : (reg_tap_rptr + {2'b00, w_pair | w_drop});
        if (reg_tap_we)
          reg_tap_mem[reg_tap_wptr[1:0]] <= reg_tap_in;
      end
    end

    // Fill level of the entries of the core
    assign w_tap_av   = (reg_tap_wptr != reg_tap_rptr);
    assign w_tap_full = (reg_tap_wptr == {~reg_tap_rptr[2], reg_tap_rptr[1:0]});
    assign w_tap_head = reg_tap_mem[reg_tap_rptr[1:0]];

    // --------------------------------------------------------------------------------------------
    // Compare
    // --------------------------------------------------------------------------------------------

    // Both sides are there. An entry of an HDR message that the checker lost is dropped. In an I2C
    // read the end after an acknowledged byte tells that no further byte was ready.
    assign w_pair    = w_exp_av & w_tap_av;
    assign w_i2c_unf = w_st_rd & reg_i2c & ~reg_tx_last & ~w_exp_av & w_tap_av & ~reg_exp_we
                       & (w_tap_head[11:8] == ENUM_TAG_END) & w_tap_head[2];
    // Entries of the core without an expected one, in these two cases
    assign w_drop    = ~w_exp_av & w_tap_av & (w_b_quiet | w_i2c_unf);

    // Time limit for one side: cycles, or SCL periods in HDR, where the engine needs further edges.
    // An HDR message that the controller cut can leave entries that never come.
    assign w_wait_tick = w_st_hdr ? reg_rise : 1'b1;
    assign w_wait_end  = (reg_wait == LPARA_WAIT[5:0]) & (w_exp_av ^ w_tap_av);
    assign w_old_hdr   = w_exp_av & w_exp_head[LPARA_EXP_W-1] & ~w_st_hdr;
    assign w_q_clr     = ~reg_armed | w_b_flush | w_wait_end;

    // Wait counter of the side that came first
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_wait
      if (!i_rst_n_core) begin
        reg_wait     <= 6'd0;
        reg_wait_err <= 1'b0;
      end else begin
        reg_wait     <= ((w_exp_av ^ w_tap_av) & ~w_q_clr & ~w_drop)
                        ? (reg_wait + {5'd0, w_wait_tick}) : 6'd0;
        reg_wait_err <= reg_armed & ((w_wait_end & ~w_old_hdr) | (w_exp_full & reg_exp_we)
                                     | (w_tap_full & reg_tap_we));
      end
    end

    // First stage: take the pair
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cmp
      if (!i_rst_n_core) begin
        reg_cmp_vld <= 1'b0;
        reg_cmp_exp <= '0;
        reg_cmp_tap <= 12'd0;
      end else begin
        reg_cmp_vld <= w_pair & ~w_q_clr;
        reg_cmp_exp <= w_exp_head;
        reg_cmp_tap <= w_tap_head;
      end
    end

    // Second stage. In HDR the last data byte can carry the end of the message.
    assign w_cmp_tag     = rx_tag_type_def'(reg_cmp_tap[11:8]);
    assign w_cmp_hdr     = reg_cmp_exp[LPARA_EXP_W-1];
    assign w_cmp_skip    = reg_cmp_exp[19:12];
    assign w_cmp_exp_tag = rx_tag_type_def'(reg_cmp_exp[11:8]);
    assign w_cmp_data    = reg_cmp_exp[7:0];
    assign w_cmp_tag_ok  = (w_cmp_tag == w_cmp_exp_tag)
                           | (w_cmp_hdr & (w_cmp_exp_tag == ENUM_TAG_DATA)
                              & (w_cmp_tag == ENUM_TAG_LAST));
    // Data compare, without the masked bits
    assign w_cmp_data_ok = ~(|((reg_cmp_tap[7:0] ^ w_cmp_data) & ~w_cmp_skip))
                           & ~(w_inj[0] & (w_cmp_exp_tag == ENUM_TAG_DATA));

    // A parity or checksum error that the engine reported itself and this decoder did not see
    assign w_cmp_own = (w_cmp_tag == ENUM_TAG_LERR)
                       | ((w_cmp_tag == ENUM_TAG_END) & (|reg_cmp_tap[1:0])
                          & (w_cmp_exp_tag != ENUM_TAG_END));

    // Result of the compare
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cmp_err
      if (!i_rst_n_core) begin
        reg_cmp_err <= 1'b0;
        reg_cmp_own <= 1'b0;
      end else begin
        reg_cmp_err <= reg_cmp_vld & reg_armed & ~w_cmp_own & (~w_cmp_tag_ok | ~w_cmp_data_ok);
        reg_cmp_own <= reg_cmp_vld & reg_armed & w_cmp_own;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Bytes to send
    // --------------------------------------------------------------------------------------------

    assign w_txq_full = (reg_txq_wptr == {~reg_txq_rptr[3], reg_txq_rptr[2:0]});

    // The checker missed a part of a read, or the copy is too small
    assign w_txq_set  = i_role_sel | (~i_tgt_en & ~w_st_idle) | (w_lost & (w_st_ack | w_st_rd | w_st_hdr))
                        | w_b_txq_uns | (i_tap_tx_wr & w_txq_full);

    // Copy of the transmit crossing. The core drops the rest of the crossing after each read, so an
    // unsure copy counts again after the next drop.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_txq
      if (!i_rst_n_core) begin
        reg_txq_mem  <= '0;
        reg_txq_wptr <= 4'd0;
        reg_txq_rptr <= 4'd0;
        reg_txq_head <= 9'd0;
        reg_txq_av   <= 1'b0;
        reg_txq_uns  <= 1'b0;
      end else begin
        reg_txq_wptr <= reg_txq_wptr + {3'b000, i_tap_tx_wr};
        reg_txq_rptr <= i_tap_tx_flush ? reg_txq_wptr : (reg_txq_rptr + {3'b000, w_txc_pop});
        reg_txq_head <= reg_txq_mem[reg_txq_rptr[2:0]];
        reg_txq_av   <= (reg_txq_wptr != reg_txq_rptr);
        reg_txq_uns  <= w_txq_set | (reg_txq_uns & ~i_tap_tx_flush);
        if (i_tap_tx_wr)
          reg_txq_mem[reg_txq_wptr[2:0]] <= i_tap_tx_byte;
      end
    end

    // One check for each byte that this target sent. HDR: bytes after the last one are 0, and in
    // HDR-BT a byte that was not ready is sent as 0 (DEC-005).
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_txc_in
      if (!i_rst_n_core) begin
        reg_txc_go   <= 1'b0;
        reg_txc_hdr  <= 1'b0;
        reg_txc_bt   <= 1'b0;
        reg_txc_byte <= 8'd0;
      end else begin
        reg_txc_go   <= w_b_txc_vld | (reg_byte_full & (reg_kind == ENUM_KIND_PRIV));
        reg_txc_hdr  <= w_b_txc_hdr;
        reg_txc_bt   <= w_b_txc_bt;
        reg_txc_byte <= w_txc_byte;
      end
    end

    // Check of the registered byte
    assign w_txc_vld  = reg_armed & ~reg_txq_uns & reg_txc_go;
    // Byte on the bus against the oldest byte of the crossing copy
    assign w_txc_same = (reg_txc_byte == (reg_txq_head[7:0] ^ {7'd0, w_inj[1]}));
    assign w_txc_zero = ~(|reg_txc_byte);

    // A sent byte takes one byte of the copy. After the last byte only zero padding is allowed.
    always_comb begin : p_com_txc
      w_txc_pop = 1'b0;
      w_txc_err = 1'b0;
      casez ({w_txc_vld, reg_txc_hdr & reg_tx_last, reg_txq_av, w_txc_same})
        4'b0???: w_txc_err = 1'b0;
        4'b11??: w_txc_err = ~w_txc_zero;
        4'b1011: w_txc_pop = 1'b1;
        default: w_txc_err = ~(reg_txc_bt & w_txc_zero);
      endcase
    end

    // Flag of the last byte and result of the byte check
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_txc
      if (!i_rst_n_core) begin
        reg_tx_last <= 1'b0;
        reg_txc_err <= 1'b0;
      end else begin
        reg_tx_last <= ~(w_ack_rise | w_b_rd_open) & (w_txc_pop ? reg_txq_head[8] : reg_tx_last);
        reg_txc_err <= w_txc_err;
      end
    end

    // End bit of an I3C read: low after the last byte
    assign w_t_err = w_msg_rd & ~reg_i2c & ~reg_txq_uns & w_tgt_val & reg_tx_last;

    // --------------------------------------------------------------------------------------------
    // Injection and alarm
    // --------------------------------------------------------------------------------------------

    assign w_inj     = (i_inj & ~reg_inj_used) ? i_inj_grp : 4'd0;
    assign w_inj_use = reg_armed
                       & ((w_inj[0] & reg_cmp_vld & (w_cmp_exp_tag == ENUM_TAG_DATA))
                          | (w_inj[1] & w_txc_vld & reg_txq_av & ~(reg_txc_hdr & reg_tx_last))
                          | (w_inj[LPARA_IDX_2[1:0]] & w_ack_raw & ~reg_h_req & ~reg_h_uns & ~reg_h_bcast
                             & (reg_h_dir ? w_b_ack_know : reg_h_wr))
                          | w_b_inj_use);

    // One use for each request
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_inj
      if (!i_rst_n_core) begin
        reg_inj_used <= 1'b0;
        reg_inj_done <= 1'b0;
      end else begin
        reg_inj_used <= i_inj & (reg_inj_used | w_inj_use);
        reg_inj_done <= w_inj_use;
      end
    end

    // Collected alarm; the pulse ends when the checker leaves the frame
    assign w_err = reg_step_err | reg_cmp_err | reg_wait_err | reg_txc_err | w_b_err;

    // Collect the errors: one cycle per detected fault
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err
      if (!i_rst_n_core) begin
        reg_step_err <= 1'b0;
        reg_alarm    <= 1'b0;
      end else begin
        reg_step_err <= (reg_armed & ((w_ack_rise & reg_ack_err) | w_drv_err | w_t_err)) | w_idle_err
                        | (w_st_idle & w_drv_err);
        reg_alarm    <= w_err & i_tgt_en & ~i_role_sel & ~w_st_lost;
      end
    end

    // Outputs
    assign o_inj_done = reg_inj_done;
    assign o_err      = reg_alarm;

    // --------------------------------------------------------------------------------------------
    // SM-08B: command codes, settings, replies, requests, HDR
    // --------------------------------------------------------------------------------------------

    if (PARA_FULL != 32'd0) begin : gen_full

      // HDR decoder
      typedef enum logic [2:0] {
        ENUM_ST_HCHK_SKIP = 3'd0,
        ENUM_ST_HCHK_PRE  = 3'd1,
        ENUM_ST_HCHK_HEAD = 3'd2,
        ENUM_ST_HCHK_TURN = 3'd3,
        ENUM_ST_HCHK_PAY  = 3'd4,
        ENUM_ST_HCHK_CTL  = 3'd5
      } fsm_hchk_type_def;

      // Command codes that change a setting or have a certain answer
      typedef enum logic [7:0] {
        ENUM_CCC_B_ENEC    = 8'h00,
        ENUM_CCC_B_DISEC   = 8'h01,
        ENUM_CCC_B_RSTDAA  = 8'h06,
        ENUM_CCC_B_DEFTGTS = 8'h08,
        ENUM_CCC_B_SETMWL  = 8'h09,
        ENUM_CCC_B_SETMRL  = 8'h0A,
        ENUM_CCC_B_SETBUS  = 8'h0C,
        ENUM_CCC_B_SETAASA = 8'h29,
        ENUM_CCC_B_DEFGRPA = 8'h2B,
        ENUM_CCC_B_RSTGRPA = 8'h2C,
        ENUM_CCC_D_ENEC    = 8'h80,
        ENUM_CCC_D_DISEC   = 8'h81,
        ENUM_CCC_D_ENTAS0  = 8'h82,
        ENUM_CCC_D_ENTAS1  = 8'h83,
        ENUM_CCC_D_ENTAS2  = 8'h84,
        ENUM_CCC_D_ENTAS3  = 8'h85,
        ENUM_CCC_D_RSTDAA  = 8'h86,
        ENUM_CCC_D_SETDASA = 8'h87,
        ENUM_CCC_D_SETNEW  = 8'h88,
        ENUM_CCC_D_SETMWL  = 8'h89,
        ENUM_CCC_D_SETMRL  = 8'h8A,
        ENUM_CCC_D_GETMWL  = 8'h8B,
        ENUM_CCC_D_GETMRL  = 8'h8C,
        ENUM_CCC_D_GETPID  = 8'h8D,
        ENUM_CCC_D_GETBCR  = 8'h8E,
        ENUM_CCC_D_GETDCR  = 8'h8F,
        ENUM_CCC_D_GETACCR = 8'h91,
        ENUM_CCC_D_SETGRPA = 8'h9B,
        ENUM_CCC_D_RSTGRPA = 8'h9C
      } ccc_code_type_def;

      // Command class and acknowledge
      ccc_code_type_def reg_code_q;
      logic             w_unused_code;
      logic             reg_k_set;
      logic             reg_k_newda;
      logic             reg_k_dasa;
      logic             reg_k_get;
      logic             reg_k_sw;
      logic             reg_ack_know;
      logic             reg_ack_val;

      // Settings model
      logic [2:0]       w_data_idx;
      logic             w_data_vld;
      logic             w_code_vld;
      logic             w_dir_nxt;
      logic             reg_act_rstda;
      logic             reg_act_aasa;
      logic             reg_act_rstgrp;
      logic             reg_act_event;
      logic             reg_act_mwl;
      logic             reg_act_mrl;
      logic             reg_act_newda;
      logic             reg_act_setgrp;
      logic             w_act_any;
      logic [7:0]       reg_hi;
      logic [1:0]       reg_seg_vt;
      logic             reg_rst_seen;
      logic             w_adopt;
      logic [3:0]       w_own_vld;
      logic [3:0]       w_mis_da;
      logic [15:0]      w_mis_grp;
      logic [2:0]       reg_en;
      logic [15:0]      reg_mwl;
      logic [15:0]      reg_mrl;
      logic             reg_mwl_know;
      logic             reg_mrl_know;
      logic             reg_mis_da;
      logic             reg_mis_grp;
      logic             reg_mis_en;
      logic             reg_mis_max;
      logic             w_mismatch;
      logic [3:0]       reg_mis_cnt;
      logic             reg_inj_set;
      logic             w_set_err;

      // Address assignment
      logic [3:0]       w_need;
      logic             reg_need;
      logic [1:0]       reg_daa_vt;
      logic             w_in_daa;
      logic [6:0]       reg_daa_cnt;
      logic [7:0]       reg_daa_byte;
      logic             reg_daa_bit;
      logic             reg_daa_lost;
      logic [7:0]       reg_daa_sh;
      logic             reg_daa_ok;
      logic             w_daa_exp;
      logic             w_daa_take;
      logic             w_daa_err;

      // Replies and request payload
      logic [47:0]      reg_rp_pid;
      logic [7:0]       reg_rp_byte;
      logic             reg_rp_last;
      logic             reg_rp_data_on;
      logic             reg_rp_end_on;
      logic             reg_rp_chk;
      logic             w_rp_err;
      logic             w_rq_err;

      // Expected entries of the SDR part
      logic             w_s_exp_vld;
      rx_tag_type_def   w_s_exp_tag;
      logic [7:0]       w_s_exp_data;
      logic             w_sw_byte;

      // HDR decoder
      fsm_hchk_type_def reg_fsm_hchk_current_state;
      fsm_hchk_type_def w_fsm_hchk_nxt_state;
      fsm_hchk_type_def w_done_state;
      logic             w_h_on;
      logic             w_bt;
      logic             w_hs_pre;
      logic             w_hs_head;
      logic             w_hs_turn;
      logic             w_hs_pay;
      logic             w_hs_ctl;
      logic             w_hs_skip;
      logic             reg_h_wait;
      logic             w_h_init;
      logic             w_h_fall;
      logic             reg_h_first;
      logic [4:0]       reg_pair;
      logic [4:0]       reg_pair_lim;
      logic             reg_h_done;
      logic             reg_h_byte;
      logic             w_tgt_rise;
      logic             w_tgt_fall;
      logic             reg_r_val;
      logic             reg_r_uns;
      logic             w_f_val;
      logic             w_f_uns;
      logic [17:0]      reg_h_val;
      logic [17:0]      reg_h_uns_v;
      logic [1:0]       reg_h_par;
      logic [1:0]       reg_h_one;
      logic [1:0]       reg_h_two;
      logic             w_h_clean;
      logic             w_h_sure;
      logic             w_par_word;
      logic             w_par_ctl;
      logic [7:0]       w_h_byte;
      logic [7:0]       w_h_mask;
      logic             w_h_lost;
      logic             w_done_lost;
      logic             w_done_err;
      logic             w_done_end;
      logic             reg_h_nodrv;
      logic             reg_h_ign;
      logic             reg_h_ign_new;
      logic             reg_h_rnw;
      logic             reg_early;
      logic             w_turn;
      logic             w_turn_ok;
      logic             w_turn_err;
      logic [5:0]       reg_blk;
      logic [4:0]       w_blk_words;
      logic             reg_blk_last;
      logic [4:0]       reg_blk_idx;
      logic             reg_in_blk;
      logic             reg_nodrv_set;
      logic             reg_turn_ok;
      logic             reg_h_lost;
      logic             reg_h_uns_tx;
      logic             reg_b_vld;
      logic [20:0]      reg_b_exp;
      logic             reg_dir_go;
      logic             reg_ack_bus;
      logic [39:0]      reg_q;
      logic [15:0]      reg_q_skip;
      logic [2:0]       reg_q_num;
      logic             reg_q_cmd;
      logic             reg_q_end;
      logic             w_wr_load;
      logic             w_h_exp_vld;
      logic [7:0]       w_h_exp_skip;
      rx_tag_type_def   w_h_exp_tag;
      logic [7:0]       w_h_exp_data;
      logic [2:0]       reg_second;
      logic [7:0]       reg_second_byte;
      logic             reg_unf_must;
      logic             reg_unf_may;
      logic             w_h_drv_err;
      logic [4:0]       reg_flush;
      logic             reg_len_ok;
      logic             reg_b_err;

      // Bits of a byte that is sent with the lowest bit first
      function automatic logic [7:0] f_rev(input logic [7:0] bits);
        f_rev = {bits[0], bits[1], bits[2], bits[3], bits[4], bits[5], bits[6], bits[7]};
      endfunction

      // ------------------------------------------------------------------------------------------
      // Command classes and their acknowledge
      // ------------------------------------------------------------------------------------------

      assign w_unused_code = &{1'b0, reg_code_q};

      // Classes whose answer depends on the address and on nothing else
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_class_code
        if (!i_rst_n_core) begin
          reg_code_q  <= ENUM_CCC_B_ENEC;
          reg_k_set   <= 1'b0;
          reg_k_newda <= 1'b0;
          reg_k_dasa  <= 1'b0;
          reg_k_get   <= 1'b0;
          reg_k_sw    <= 1'b0;
        end else begin
          reg_code_q  <= ccc_code_type_def'(reg_code);
          reg_k_set   <= (reg_code_q == ENUM_CCC_D_ENEC) | (reg_code_q == ENUM_CCC_D_DISEC)
                         | (reg_code_q == ENUM_CCC_D_ENTAS0) | (reg_code_q == ENUM_CCC_D_ENTAS1)
                         | (reg_code_q == ENUM_CCC_D_ENTAS2) | (reg_code_q == ENUM_CCC_D_ENTAS3)
                         | (reg_code_q == ENUM_CCC_D_SETMWL) | (reg_code_q == ENUM_CCC_D_SETMRL);
          reg_k_newda <= (reg_code_q == ENUM_CCC_D_SETNEW);
          reg_k_dasa  <= (reg_code_q == ENUM_CCC_D_SETDASA);
          reg_k_get   <= (reg_code_q == ENUM_CCC_D_GETMWL) | (reg_code_q == ENUM_CCC_D_GETMRL)
                         | (reg_code_q == ENUM_CCC_D_GETPID) | (reg_code_q == ENUM_CCC_D_GETBCR)
                         | (reg_code_q == ENUM_CCC_D_GETDCR);
          reg_k_sw    <= (reg_code_q == ENUM_CCC_B_DEFTGTS)
                         | (reg_v11 & ((reg_code_q == ENUM_CCC_B_SETBUS)
                                       | (reg_code_q == ENUM_CCC_B_DEFGRPA)));
        end
      end

      // Certain answer to a header of the direct part
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ack_know
        if (!i_rst_n_core) begin
          reg_ack_know <= 1'b0;
          reg_ack_val  <= 1'b0;
        end else begin
          reg_ack_know <= reg_k_set | reg_k_newda | reg_k_dasa | reg_k_get;
          reg_ack_val  <= (reg_k_set & ~w_rnw & (reg_own | (|w_hit_grp_vt)))
                          | (reg_k_newda & ~w_rnw & reg_own)
                          | (reg_k_dasa & ~w_rnw & ~reg_own & (|reg_hit_sa) & i_ent_daa_dasa)
                          | (reg_k_get & w_rnw & reg_own);
        end
      end

      // Acknowledge of a command code segment to the common check
      assign w_b_ack_know = reg_ack_know;
      assign w_b_ack_val  = reg_ack_val;

      // ------------------------------------------------------------------------------------------
      // Settings model
      // ------------------------------------------------------------------------------------------

      // Byte with good parity and its position after the code
      assign w_code_vld = w_byte_wr & w_code_byte & w_par_ok;
      assign w_data_vld = w_byte_wr & w_par_ok & reg_code_got
                          & ((reg_kind == ENUM_KIND_DIR)
                             | ((reg_kind == ENUM_KIND_CCC) & ~w_idx_first & ~reg_code[7]));
      // Index of the data byte after the code, and a direct segment for this target
      assign w_data_idx = reg_idx - {2'b00, reg_kind == ENUM_KIND_CCC};
      assign w_dir_nxt  = w_ack_rise & reg_armed & reg_h_dir & reg_ack_drv & ~w_rnw & ~reg_h_req & ~reg_h_uns;

      // The byte is known at the ninth SCL rise, the engine acts at the fall after it
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_act
        if (!i_rst_n_core) begin
          reg_dir_go     <= 1'b0;
          reg_act_rstda  <= 1'b0;
          reg_act_aasa   <= 1'b0;
          reg_act_rstgrp <= 1'b0;
          reg_act_event  <= 1'b0;
          reg_act_mwl    <= 1'b0;
          reg_act_mrl    <= 1'b0;
          reg_act_newda  <= 1'b0;
          reg_act_setgrp <= 1'b0;
          reg_hi         <= 8'd0;
          reg_seg_vt     <= 2'd0;
        end else begin
          reg_dir_go     <= w_dir_nxt;
          reg_act_rstda  <= (w_code_vld & (reg_sh == ENUM_CCC_B_RSTDAA)) | (reg_act_rstda & ~reg_fall);
          reg_act_aasa   <= (w_code_vld & (reg_sh == ENUM_CCC_B_SETAASA) & i_ent_daa_aasa)
                            | (reg_act_aasa & ~reg_fall);
          reg_act_rstgrp <= (w_code_vld & (reg_sh == ENUM_CCC_B_RSTGRPA) & reg_v11)
                            | (reg_act_rstgrp & ~reg_fall);
          reg_act_event  <= (w_data_vld & (w_data_idx == 3'd0) & (reg_code[6:1] == 6'd0))
                            | (reg_act_event & ~reg_fall);
          reg_act_mwl    <= (w_data_vld & (w_data_idx == 3'd1)
                             & (reg_code[6:0] == ENUM_CCC_B_SETMWL[6:0])) | (reg_act_mwl & ~reg_fall);
          reg_act_mrl    <= (w_data_vld & (w_data_idx == 3'd1)
                             & (reg_code[6:0] == ENUM_CCC_B_SETMRL[6:0])) | (reg_act_mrl & ~reg_fall);
          reg_act_newda  <= (w_data_vld & (w_data_idx == 3'd0) & (reg_k_newda | reg_k_dasa))
                            | (reg_act_newda & ~reg_fall);
          reg_act_setgrp <= (w_data_vld & (w_data_idx == 3'd0) & (reg_code_q == ENUM_CCC_D_SETGRPA))
                            | (reg_act_setgrp & ~reg_fall);
          reg_hi         <= (w_data_vld & (w_data_idx == 3'd0)) ? reg_sh : reg_hi;
          reg_seg_vt     <= w_ack_rise ? reg_vt : reg_seg_vt;
        end
      end

      // A setting changes at this SCL fall
      assign w_act_any = reg_fall & reg_armed
                         & (reg_act_rstda | reg_act_aasa | reg_act_rstgrp | reg_act_event | reg_act_mwl
                            | reg_act_mrl | reg_act_newda | reg_act_setgrp);

      // Take over the settings of the core while the checker does not follow the bus, and after a
      // target reset pattern until the next header, because its effect depends on a register
      assign w_adopt = ~reg_armed | reg_rst_seen;

      // Target reset pattern seen since the last header
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rst_seen
        if (!i_rst_n_core)
          reg_rst_seen <= 1'b0;
        else
          reg_rst_seen <= i_tap_evt[LPARA_EV_RST[3:0]] | (reg_rst_seen & ~w_ack_rise);
      end

      for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_da
        if (v < PARA_VTGT_NUM) begin : gen_used
          logic       reg_vld;
          logic [6:0] reg_addr;
          logic       w_set_new;
          logic       w_set_sa;
          logic       w_set_daa;
          logic       w_clr;

          // Commands that set or clear the address of this virtual target
          assign w_set_new = reg_act_newda & (reg_seg_vt == v[1:0]);
          assign w_set_sa  = reg_act_aasa & i_ent_on[v] & i_ent_sa_vld[v] & ~reg_vld;
          assign w_set_daa = w_daa_take & (reg_daa_vt == v[1:0]);
          assign w_clr     = (reg_fall & reg_act_rstda)
                             | (reg_dir_go & (reg_code_q == ENUM_CCC_D_RSTDAA) & reg_hit_dyn[v]);

          // Dynamic address
          always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_da
            if (!i_rst_n_core) begin
              reg_vld  <= 1'b0;
              reg_addr <= 7'd0;
            end else begin
              casez ({w_adopt, w_clr, w_set_daa, reg_fall & w_set_new, reg_fall & w_set_sa})
                5'b1????: begin
                  reg_vld  <= i_da_vld[v];
                  reg_addr <= i_da[v];
                end
                5'b01???: begin
                  reg_vld  <= 1'b0;
                end
                5'b001??: begin
                  reg_vld  <= 1'b1;
                  reg_addr <= reg_daa_sh[7:1];
                end
                5'b0001?: begin
                  reg_vld  <= 1'b1;
                  reg_addr <= reg_sh[7:1];
                end
                5'b00001: begin
                  reg_vld  <= 1'b1;
                  reg_addr <= i_ent_sa[v];
                end
                default: begin
                  reg_vld  <= reg_vld;
                end
              endcase
            end
          end

          // Compare with the address that the core holds
          assign w_own_vld[v] = reg_vld;
          assign w_mis_da[v]  = (w_own_vld[v] != i_da_vld[v]) | (w_own_vld[v] & (reg_addr != i_da[v]));
          assign w_need[v]    = i_ent_on[v] & ~i_da_vld[v] & i_ent_daa_ent;
        end else begin : gen_unused
          // Virtual target that does not exist: no address and no difference
          assign w_own_vld[v] = 1'b0;
          assign w_mis_da[v]  = w_own_vld[v];
          assign w_need[v]    = 1'b0;
        end
      end

      for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_grp_model
        if ((v < PARA_VTGT_NUM) && (PARA_GRP_NUM != 32'd0)) begin : gen_used
          logic [PARA_GRP_NUM-1:0] w_vld;
          logic [PARA_GRP_NUM-1:0] w_same;
          logic [PARA_GRP_NUM-1:0] w_free;

          // Lowest free entry
          assign w_free = ~w_vld & (w_vld + PARA_GRP_NUM'(1));

          for (genvar k = 0; k < PARA_GRP_NUM; k++) begin : gen_entry
            logic       reg_vld;
            logic [6:0] reg_addr;
            logic       w_set;
            logic       w_clr;

            // Commands that set or clear this group address
            assign w_vld[k]  = reg_vld;
            assign w_same[k] = reg_vld & (reg_addr == reg_sh[7:1]);
            assign w_set     = reg_fall & reg_act_setgrp & (reg_seg_vt == v[1:0]) & w_free[k] & ~(|w_same);
            assign w_clr     = (reg_fall & (reg_act_rstgrp | (reg_act_rstda & (|w_own_vld))))
                               | (reg_dir_go & (reg_code_q == ENUM_CCC_D_RSTGRPA)
                                  & (w_hit_grp[(v*PARA_GRP_NUM)+k] | reg_hit_dyn[v]));

            // Group address
            always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_grp
              if (!i_rst_n_core) begin
                reg_vld  <= 1'b0;
                reg_addr <= 7'd0;
              end else begin
                casez ({w_adopt, w_clr, w_set})
                  3'b1??: begin
                    reg_vld  <= i_grp_vld[(v*PARA_GRP_NUM)+k];
                    reg_addr <= i_grp[(v*PARA_GRP_NUM)+k];
                  end
                  3'b01?: begin
                    reg_vld  <= 1'b0;
                  end
                  3'b001: begin
                    reg_vld  <= 1'b1;
                    reg_addr <= reg_sh[7:1];
                  end
                  default: begin
                    reg_vld  <= reg_vld;
                  end
                endcase
              end
            end

            // Compare with the group address that the core holds
            assign w_mis_grp[(v*PARA_GRP_NUM)+k] = (reg_vld != i_grp_vld[(v*PARA_GRP_NUM)+k])
                                                   | (reg_vld & (reg_addr != i_grp[(v*PARA_GRP_NUM)+k]));
          end
        end
      end
      for (genvar e = LPARA_GRP_USED; e < LPARA_GRP_MAX; e++) begin : gen_grp_none
        // Group address that does not exist
        assign w_mis_grp[e] = 1'b0;
      end

      // Event enables {hot-join, role, interrupt} and limits. A limit counts after the controller
      // has set it, because the start value comes from software.
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_limits
        if (!i_rst_n_core) begin
          reg_en       <= 3'b111;
          reg_mwl      <= 16'd0;
          reg_mrl      <= 16'd0;
          reg_mwl_know <= 1'b0;
          reg_mrl_know <= 1'b0;
        end else begin
          case ({w_adopt, reg_fall & reg_act_event})
            2'b00:   reg_en <= reg_en;
            2'b01:   reg_en <= reg_code[0] ? (reg_en & ~{reg_sh[3], reg_sh[1:0]})
                                           : (reg_en | {reg_sh[3], reg_sh[1:0]});
            default: reg_en <= {i_hj_on, i_crr_on, i_ibi_on};
          endcase
          reg_mwl_know <= reg_armed & (reg_mwl_know | (reg_fall & reg_act_mwl));
          reg_mrl_know <= reg_armed & (reg_mrl_know | (reg_fall & reg_act_mrl));
          case ({reg_fall & reg_act_mwl, reg_mwl_know})
            2'b00:   reg_mwl <= i_mwl;
            2'b01:   reg_mwl <= reg_mwl;
            default: reg_mwl <= {reg_hi, reg_sh};
          endcase
          case ({reg_fall & reg_act_mrl, reg_mrl_know})
            2'b00:   reg_mrl <= i_mrl;
            2'b01:   reg_mrl <= reg_mrl;
            default: reg_mrl <= {reg_hi, reg_sh};
          endcase
        end
      end

      // The core holds a new setting some cycles after the fall; only a difference that stays is an
      // error. A direct reset of addresses acts one bit before the acknowledge is seen here.
      assign w_mismatch = reg_mis_da | reg_mis_grp | reg_mis_en | reg_mis_max | reg_inj_set;
      assign w_set_err  = w_mismatch & (reg_mis_cnt == LPARA_MATCH[3:0]);

      // Mismatch per kind of setting
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_match
        if (!i_rst_n_core) begin
          reg_mis_da  <= 1'b0;
          reg_mis_grp <= 1'b0;
          reg_mis_en  <= 1'b0;
          reg_mis_max <= 1'b0;
          reg_mis_cnt <= 4'd0;
          reg_inj_set <= 1'b0;
        end else begin
          reg_mis_da  <= |w_mis_da;
          reg_mis_grp <= |w_mis_grp;
          reg_mis_en  <= (reg_en != {i_hj_on, i_crr_on, i_ibi_on});
          reg_mis_max <= (reg_mwl_know & (reg_mwl != i_mwl)) | (reg_mrl_know & (reg_mrl != i_mrl));
          reg_mis_cnt <= (w_mismatch & ~w_adopt & ~w_st_ack) ? (reg_mis_cnt + 4'd1) : 4'd0;
          reg_inj_set <= reg_armed & (reg_inj_set | (w_inj[LPARA_IDX_3[1:0]] & w_act_any));
        end
      end

      // Fault injection of the settings check
      assign w_b_inj_use = w_inj[LPARA_IDX_3[1:0]] & w_act_any;

      // ------------------------------------------------------------------------------------------
      // Address assignment: identity sent with arbitration, assigned address, acknowledge
      // ------------------------------------------------------------------------------------------

      assign w_in_daa = w_st_rd & (reg_kind == ENUM_KIND_DAA);

      // Identity bit in two steps: byte of the virtual target, then the bit
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_daa_id
        if (!i_rst_n_core) begin
          reg_need     <= 1'b0;
          reg_daa_vt   <= 2'd0;
          reg_daa_byte <= 8'd0;
          reg_daa_bit  <= 1'b0;
        end else begin
          reg_need    <= w_st_rd ? reg_need : (|w_need);
          reg_daa_vt  <= w_st_rd ? reg_daa_vt : f_first(w_need);
          reg_daa_bit <= reg_daa_byte[~reg_daa_cnt[2:0]];
          case (reg_daa_cnt[5:3])
            3'd0:             reg_daa_byte <= reg_rp_pid[47:40];
            3'd1:             reg_daa_byte <= reg_rp_pid[39:32];
            LPARA_IDX_2[2:0]: reg_daa_byte <= reg_rp_pid[31:24];
            LPARA_IDX_3[2:0]: reg_daa_byte <= reg_rp_pid[23:16];
            LPARA_IDX_4[2:0]: reg_daa_byte <= reg_rp_pid[15:8];
            LPARA_IDX_5[2:0]: reg_daa_byte <= reg_rp_pid[7:0];
            3'b110:           reg_daa_byte <= i_ent_bcr[reg_daa_vt];
            default:          reg_daa_byte <= i_ent_dcr[reg_daa_vt];
          endcase
        end
      end

      // Position, lost arbitration, assigned address with odd parity
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_daa
        if (!i_rst_n_core) begin
          reg_daa_cnt  <= 7'd0;
          reg_daa_lost <= 1'b0;
          reg_daa_sh   <= 8'd0;
          reg_daa_ok   <= 1'b0;
        end else begin
          reg_daa_cnt  <= w_in_daa ? (reg_daa_cnt + {6'd0, reg_rise & (reg_daa_cnt != LPARA_DAA_MAX[6:0])})
                                   : 7'd0;
          reg_daa_lost <= w_in_daa & (reg_daa_lost | (reg_rise & ~reg_daa_cnt[6] & reg_daa_bit & ~w_bus));
          reg_daa_sh   <= (reg_rise & (reg_daa_cnt != LPARA_DAA_ACK[6:0])) ? {reg_daa_sh[6:0], w_bus}
                                                                           : reg_daa_sh;
          reg_daa_ok   <= (^reg_daa_sh) & ~reg_daa_lost;
        end
      end

      // Expected level of the pad enable
      always_comb begin : p_com_daa
        w_daa_exp = 1'b0;
        casez (reg_daa_cnt)
          7'b0??????: w_daa_exp = ~reg_daa_bit & ~reg_daa_lost;
          default:    w_daa_exp = (reg_daa_cnt == LPARA_DAA_ACK[6:0]) & reg_daa_ok;
        endcase
      end

      // End of the assignment: new address taken. Pad check of the identity bits.
      assign w_daa_take = w_in_daa & reg_fall & (reg_daa_cnt == LPARA_DAA_ACK[6:0]) & reg_daa_ok;
      assign w_daa_err  = (w_in_daa & reg_rise & (w_drv != w_daa_exp))
                          | (w_ack_rise & (reg_ack_kind == ENUM_KIND_DAA) & ~reg_need);

      // ------------------------------------------------------------------------------------------
      // Replies and request payload
      // ------------------------------------------------------------------------------------------

      // Expected byte, last byte, and whether they are known
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_reply
        if (!i_rst_n_core) begin
          reg_rp_pid     <= 48'd0;
          reg_rp_byte    <= 8'd0;
          reg_rp_last    <= 1'b0;
          reg_rp_data_on <= 1'b0;
          reg_rp_end_on  <= 1'b0;
          reg_rp_chk     <= 1'b0;
        end else begin
          reg_rp_chk     <= reg_byte_full & ((reg_kind == ENUM_KIND_REQ) | (reg_kind == ENUM_KIND_DIR));
          reg_rp_pid     <= i_ent_pid[w_in_daa ? reg_daa_vt : reg_seg_vt];
          reg_rp_data_on <= 1'b1;
          reg_rp_end_on  <= 1'b1;
          casez ({reg_kind == ENUM_KIND_REQ, reg_code_q})
            {1'b1, 8'h??}: begin
              reg_rp_last <= (reg_idx == i_req_plen) | (reg_idx[2]);
              case (reg_idx)
                3'd0:             reg_rp_byte <= i_req_mdb;
                3'd1:             reg_rp_byte <= i_req_data[7:0];
                LPARA_IDX_2[2:0]: reg_rp_byte <= i_req_data[15:8];
                LPARA_IDX_3[2:0]: reg_rp_byte <= i_req_data[23:16];
                default:          reg_rp_byte <= i_req_data[31:24];
              endcase
            end
            {1'b0, ENUM_CCC_D_GETBCR}: begin
              reg_rp_byte <= i_ent_bcr[reg_seg_vt];
              reg_rp_last <= 1'b1;
            end
            {1'b0, ENUM_CCC_D_GETDCR}: begin
              reg_rp_byte <= i_ent_dcr[reg_seg_vt];
              reg_rp_last <= 1'b1;
            end
            {1'b0, ENUM_CCC_D_GETACCR}: begin
              reg_rp_byte <= {i_da[reg_seg_vt], ~(^i_da[reg_seg_vt])};
              reg_rp_last <= 1'b1;
            end
            {1'b0, ENUM_CCC_D_GETPID}: begin
              reg_rp_last <= (reg_idx == LPARA_IDX_5[2:0]);
              case (reg_idx)
                3'd0:             reg_rp_byte <= reg_rp_pid[47:40];
                3'd1:             reg_rp_byte <= reg_rp_pid[39:32];
                LPARA_IDX_2[2:0]: reg_rp_byte <= reg_rp_pid[31:24];
                LPARA_IDX_3[2:0]: reg_rp_byte <= reg_rp_pid[23:16];
                LPARA_IDX_4[2:0]: reg_rp_byte <= reg_rp_pid[15:8];
                default:          reg_rp_byte <= reg_rp_pid[7:0];
              endcase
            end
            {1'b0, ENUM_CCC_D_GETMWL}: begin
              reg_rp_byte    <= w_idx_first ? reg_mwl[15:8] : reg_mwl[7:0];
              reg_rp_last    <= ~w_idx_first;
              reg_rp_data_on <= reg_mwl_know;
            end
            {1'b0, ENUM_CCC_D_GETMRL}: begin
              // The third byte, the payload limit, is not on a port
              reg_rp_byte    <= w_idx_first ? reg_mrl[15:8] : reg_mrl[7:0];
              reg_rp_last    <= i_ent_bcr[reg_seg_vt][2] ? reg_idx[1] : ~w_idx_first;
              reg_rp_data_on <= reg_mrl_know & ~reg_idx[1];
            end
            default: begin
              reg_rp_last    <= 1'b0;
              reg_rp_data_on <= 1'b0;
              reg_rp_end_on  <= 1'b0;
            end
          endcase
        end
      end

      // Wrong reply byte, or wrong end bit after it
      assign w_rp_err = (reg_rp_chk & reg_rp_data_on & (reg_sh != reg_rp_byte))
                        | (w_byte_rd & (reg_kind != ENUM_KIND_PRIV) & reg_rp_end_on
                           & (w_tgt_val == reg_rp_last));

      // Header of a request: this target pulls SDA low for each 0 until it loses
      assign w_rq_err = w_st_addr & reg_rise & reg_rq_join & (w_drv != (~reg_rq_bit & ~reg_rq_lost));

      // ------------------------------------------------------------------------------------------
      // Expected entries outside HDR
      // ------------------------------------------------------------------------------------------

      // Results of a request; a broadcast command whose data goes to software opens its message
      // with the first two bits after the code
      assign w_sw_byte = w_st_wr & reg_rise & (reg_kind == ENUM_KIND_CCC) & ~w_idx_first & reg_k_sw;

      // Level of the bus at the acknowledge, for the cycle in which it is used
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ack_bus
        if (!i_rst_n_core)
          reg_ack_bus <= 1'b0;
        else
          reg_ack_bus <= w_bus;
      end

      // Expected entry of an SDR frame: result of a request, payload end, software command
      always_comb begin : p_com_s_exp
        w_s_exp_vld = 1'b0;
        w_s_exp_tag  = ENUM_TAG_REQ;
        w_s_exp_data = LPARA_RES_DONE[7:0];
        casez ({w_st_addr & w_bit_last & reg_rq_join & w_rq_lost, w_ack_rise & reg_h_req,
                w_byte_rd & (reg_kind == ENUM_KIND_REQ) & ~w_tgt_val, w_sw_byte})
          4'b1???: begin
            w_s_exp_vld  = 1'b1;
            w_s_exp_data = LPARA_RES_LOST[7:0];
          end
          4'b01??: begin
            w_s_exp_vld  = 1'b1;
            w_s_exp_data = reg_ack_bus ? LPARA_RES_NACK[7:0]
                                 : (reg_rq_pay ? LPARA_RES_ACKED[7:0] : LPARA_RES_DONE[7:0]);
          end
          4'b001?: begin
            w_s_exp_vld  = 1'b1;
          end
          4'b0001: begin
            case (reg_cnt)
              4'd0: begin
                w_s_exp_vld  = (reg_idx == 3'd1);
                w_s_exp_tag  = ENUM_TAG_OPEN;
                w_s_exp_data = LPARA_TYPE_SW[7:0];
              end
              4'd1: begin
                w_s_exp_vld  = (reg_idx == 3'd1);
                w_s_exp_tag  = ENUM_TAG_CMD;
                w_s_exp_data = reg_code;
              end
              LPARA_BIT_T[3:0]: begin
                w_s_exp_vld  = 1'b1;
                w_s_exp_tag  = w_par_ok ? ENUM_TAG_DATA : ENUM_TAG_END;
                w_s_exp_data = w_par_ok ? reg_sh : LPARA_END_PAR[7:0];
              end
              default: begin
                w_s_exp_vld  = 1'b0;
              end
            endcase
          end
          default: begin
            w_s_exp_vld = 1'b0;
          end
        endcase
      end

      // ------------------------------------------------------------------------------------------
      // HDR: bit sampler
      // ------------------------------------------------------------------------------------------

      // Decoded state
      assign w_hs_pre  = (reg_fsm_hchk_current_state == ENUM_ST_HCHK_PRE);
      assign w_hs_head = (reg_fsm_hchk_current_state == ENUM_ST_HCHK_HEAD);
      assign w_hs_turn = (reg_fsm_hchk_current_state == ENUM_ST_HCHK_TURN);
      assign w_hs_pay  = (reg_fsm_hchk_current_state == ENUM_ST_HCHK_PAY);
      assign w_hs_ctl  = (reg_fsm_hchk_current_state == ENUM_ST_HCHK_CTL);
      assign w_hs_skip = (reg_fsm_hchk_current_state == ENUM_ST_HCHK_SKIP);

      // The first pair starts after the first SCL fall in the mode, or after the fall of a restart
      assign w_h_on   = w_st_hdr & (reg_mode != ENUM_MODE_NONE);
      assign w_bt     = (reg_mode == ENUM_MODE_BT);
      assign w_h_init = w_h_on & reg_fall & reg_h_wait;
      assign w_h_fall = w_h_on & reg_fall & ~reg_h_wait & ~w_hs_skip;

      // Bits that this target drives are taken two cycles before the edge. The controller keeps its
      // bits stable only for a short time around the edge: the sample before the edge is the value,
      // and it is sure when the sample after the edge is the same.
      assign w_tgt_rise = reg_h_rnw & (w_hs_pay | w_hs_ctl | (w_hs_pre & ~reg_h_first));
      assign w_tgt_fall = reg_h_rnw & (w_hs_pay | (w_hs_ctl & (reg_pair != 5'd0)));
      assign w_f_val    = w_tgt_fall ? w_tgt_val : reg_sda[1];
      assign w_f_uns    = ~w_tgt_fall & (reg_sda[1] ^ reg_sda[0]);

      // Pairs, parity of the rise bits and of the fall bits, one or more unsure bits in each class
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_bits
        if (!i_rst_n_core) begin
          reg_r_val   <= 1'b0;
          reg_r_uns   <= 1'b0;
          reg_h_val   <= 18'd0;
          reg_h_uns_v <= 18'd0;
          reg_h_par   <= 2'b00;
          reg_h_one   <= 2'b00;
          reg_h_two   <= 2'b00;
        end else begin
          reg_r_val <= reg_rise ? (w_tgt_rise ? w_tgt_val : reg_sda[1]) : reg_r_val;
          reg_r_uns <= reg_rise ? (~w_tgt_rise & (reg_sda[1] ^ reg_sda[0])) : reg_r_uns;
          if (w_h_fall) begin
            reg_h_val   <= {reg_h_val[15:0], reg_r_val, w_f_val};
            reg_h_uns_v <= {reg_h_uns_v[15:0], reg_r_uns, w_f_uns};
            reg_h_par   <= ((reg_pair != 5'd0) ? reg_h_par : 2'b00) ^ {reg_r_val, w_f_val};
            reg_h_one   <= ((reg_pair != 5'd0) ? reg_h_one : 2'b00) | {reg_r_uns, w_f_uns};
            reg_h_two   <= (reg_pair != 5'd0) ? (reg_h_two | (reg_h_one & {reg_r_uns, w_f_uns})) : 2'b00;
          end
        end
      end

      // Position in the element
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_pair
        if (!i_rst_n_core) begin
          reg_h_wait   <= 1'b1;
          reg_h_first  <= 1'b1;
          reg_pair     <= 5'd0;
          reg_pair_lim <= 5'd0;
          reg_h_done   <= 1'b0;
          reg_h_byte   <= 1'b0;
        end else begin
          reg_h_wait  <= ~w_h_on | w_restart | (reg_h_wait & ~reg_fall);
          reg_h_first <= w_h_init | (reg_h_first & ~reg_h_done);
          reg_h_done  <= w_h_fall & (reg_pair == reg_pair_lim);
          reg_h_byte  <= w_h_fall & (reg_pair[1:0] == LPARA_PAIR_4[1:0]);
          case ({w_h_init | reg_h_done, w_h_fall})
            2'b00:   reg_pair <= reg_pair;
            2'b01:   reg_pair <= reg_pair + 5'd1;
            default: reg_pair <= 5'd0;
          endcase
          case ({w_bt, reg_fsm_hchk_current_state})
            {1'b0, ENUM_ST_HCHK_HEAD}: reg_pair_lim <= LPARA_PAIR_9[4:0];
            {1'b0, ENUM_ST_HCHK_PAY}:  reg_pair_lim <= LPARA_PAIR_9[4:0];
            {1'b1, ENUM_ST_HCHK_HEAD}: reg_pair_lim <= LPARA_PAIR_24[4:0];
            {1'b1, ENUM_ST_HCHK_TURN}: reg_pair_lim <= LPARA_PAIR_4[4:0];
            {1'b1, ENUM_ST_HCHK_PAY}:  reg_pair_lim <= LPARA_PAIR_4[4:0];
            {1'b1, ENUM_ST_HCHK_CTL}:  reg_pair_lim <= LPARA_PAIR_4[4:0];
            default:                   reg_pair_lim <= LPARA_PAIR_1[4:0];
          endcase
        end
      end

      // With one unsure bit at most in each parity class, a good parity proves the value
      assign w_h_clean  = ~(|reg_h_two);
      assign w_h_sure   = ~(|reg_h_one);
      assign w_par_word = (reg_h_par == 2'b01);
      assign w_par_ctl  = ^{reg_h_par, reg_h_val[7:6]};
      assign w_h_byte   = f_rev(reg_h_val[7:0]);
      assign w_h_mask   = f_rev(reg_h_uns_v[7:0]);

      // ------------------------------------------------------------------------------------------
      // HDR: elements
      // ------------------------------------------------------------------------------------------

      // Decision at the end of an element. "lost" keeps silent until the next restart or exit.
      always_comb begin : p_com_done
        w_done_state = reg_fsm_hchk_current_state;
        w_done_lost  = 1'b0;
        w_done_err   = 1'b0;
        w_done_end   = 1'b0;
        case (reg_fsm_hchk_current_state)
          ENUM_ST_HCHK_PRE: begin
            casez ({reg_h_first, reg_h_rnw, reg_h_uns_v[1:0], reg_h_val[1:0]})
              6'b1?_00_01: w_done_state = ENUM_ST_HCHK_HEAD;
              6'b1?_00_1?: w_done_state = ENUM_ST_HCHK_SKIP;
              6'b1?_00_00: w_done_state = ENUM_ST_HCHK_SKIP;
              6'b00_00_11: w_done_state = ENUM_ST_HCHK_PAY;
              6'b00_00_01: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_end   = 1'b1;
              end
              6'b01_0?_0?: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_end   = 1'b1;
              end
              6'b01_00_1?: begin
                w_done_state = reg_h_val[0] ? ENUM_ST_HCHK_PAY : ENUM_ST_HCHK_SKIP;
                w_done_err   = reg_tx_last & ~reg_txq_uns;
                w_done_end   = ~reg_h_val[0];
              end
              default: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_lost  = 1'b1;
              end
            endcase
          end
          ENUM_ST_HCHK_HEAD: begin
            casez ({w_h_clean, w_h_sure, w_bt ? (reg_h_par == 2'b10) : w_par_word})
              3'b1?1: begin
                w_done_state = (w_bt & ((reg_h_val[7] != reg_q[0]) | reg_h_val[5] | reg_h_val[2]))
                               ? ENUM_ST_HCHK_SKIP : ENUM_ST_HCHK_TURN;
              end
              3'b110: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
              end
              default: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_lost  = 1'b1;
              end
            endcase
          end
          ENUM_ST_HCHK_TURN: begin
            w_done_state = w_bt ? ENUM_ST_HCHK_CTL : ENUM_ST_HCHK_PAY;
          end
          ENUM_ST_HCHK_PAY: begin
            casez ({w_bt, w_par_word, reg_h_rnw})
              3'b01?: w_done_state = ENUM_ST_HCHK_PRE;
              3'b001: w_done_err   = 1'b1;
              3'b000: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_lost  = 1'b1;
              end
              default: begin
                w_done_state = (reg_blk_idx != LPARA_BYTE_LAST[4:0]) ? ENUM_ST_HCHK_PAY
                               : (reg_blk_last ? ENUM_ST_HCHK_SKIP : ENUM_ST_HCHK_CTL);
                w_done_end   = (reg_blk_idx == LPARA_BYTE_LAST[4:0]) & reg_blk_last;
              end
            endcase
          end
          ENUM_ST_HCHK_CTL: begin
            casez ({reg_h_rnw, reg_h_uns_v[7:6], reg_h_val[7:6], w_h_clean & ~(&reg_h_one), w_par_ctl})
              7'b0_00_11_11: w_done_state = ENUM_ST_HCHK_PAY;
              7'b1_00_0?_??: w_done_err   = 1'b1;
              7'b1_00_10_??: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_end   = 1'b1;
              end
              7'b1_00_11_?1: begin
                w_done_state = (reg_h_val[3] & ~reg_h_val[5]) ? ENUM_ST_HCHK_CTL : ENUM_ST_HCHK_PAY;
              end
              7'b1_00_11_?0: w_done_err   = 1'b1;
              default: begin
                w_done_state = ENUM_ST_HCHK_SKIP;
                w_done_lost  = 1'b1;
              end
            endcase
          end
          default: begin
            w_done_state = ENUM_ST_HCHK_SKIP;
          end
        endcase
      end

      // Acknowledge in the first pair after the header. A missing one is left out, because the
      // engine refuses a header for reasons that are not on a port.
      assign w_turn     = w_h_fall & w_hs_turn & (reg_pair == 5'd0);
      assign w_turn_ok  = w_drv & (reg_h_wr | reg_h_rd);
      assign w_turn_err = w_drv & (reg_h_rnw ? (~reg_h_rd | ~reg_vt_ok | w_txq_miss | ~reg_len_ok)
                                             : ~reg_h_wr);

      // Next state
      always_comb begin : p_com_hchk
        w_fsm_hchk_nxt_state = reg_fsm_hchk_current_state;
        casez ({~w_h_on | w_restart_amb, w_h_init, w_turn & ~w_turn_ok, reg_h_done})
          4'b1???: w_fsm_hchk_nxt_state = ENUM_ST_HCHK_SKIP;
          4'b01??: w_fsm_hchk_nxt_state = w_bt ? ENUM_ST_HCHK_HEAD : ENUM_ST_HCHK_PRE;
          4'b001?: w_fsm_hchk_nxt_state = ENUM_ST_HCHK_SKIP;
          4'b0001: w_fsm_hchk_nxt_state = w_done_state;
          default: w_fsm_hchk_nxt_state = reg_fsm_hchk_current_state;
        endcase
      end

      // Current state
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_hchk
        if (!i_rst_n_core)
          reg_fsm_hchk_current_state <= ENUM_ST_HCHK_SKIP;
        else
          reg_fsm_hchk_current_state <= w_fsm_hchk_nxt_state;
      end

      // The checker cannot follow this HDR message any more
      assign w_h_lost = w_restart_amb | (reg_h_done & w_done_lost);

      // Message flags. "nodrv": the message is for another target. "ign": entries of a message that
      // the checker lost are dropped. "ign_new": the message after the restart is already lost, so
      // the end of the message before the restart must not clear "ign".
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_flags
        if (!i_rst_n_core) begin
          reg_h_nodrv   <= 1'b0;
          reg_nodrv_set <= 1'b0;
          reg_turn_ok   <= 1'b0;
          reg_h_lost    <= 1'b0;
          reg_h_uns_tx  <= 1'b0;
          reg_h_ign   <= 1'b0;
          reg_h_ign_new <= 1'b0;
          reg_h_rnw   <= 1'b0;
          reg_early   <= 1'b0;
          reg_len_ok  <= 1'b0;
          reg_flush   <= 5'd0;
        end else begin
          reg_len_ok  <= |i_tx_len;
          reg_h_nodrv <= ~w_h_init & (reg_h_nodrv | (w_turn & ~w_drv)
                                      | (reg_nodrv_set & w_hs_skip & ~reg_h_lost));
          reg_nodrv_set <= ~w_h_init & reg_h_done & (w_hs_head | (w_hs_pre & reg_h_first));
          reg_turn_ok   <= w_turn & w_turn_ok;
          reg_h_lost    <= w_h_lost;
          reg_h_uns_tx  <= w_h_lost & (reg_h_rnw | w_hs_pre | w_hs_head | w_restart_amb);
          reg_h_ign   <= reg_h_lost | w_exit
                         | (reg_h_ign & ~w_start & (~w_b_flush | reg_h_ign_new));
          reg_h_ign_new <= (|reg_flush) & (reg_h_ign_new | reg_h_lost);
          case ({w_h_init, reg_h_done & w_hs_head})
            2'b00:   reg_h_rnw <= reg_h_rnw;
            2'b01:   reg_h_rnw <= w_bt ? reg_q[0] : reg_h_val[17];
            default: reg_h_rnw <= 1'b0;
          endcase
          reg_early   <= ~w_h_init & (reg_early | (reg_h_done & reg_h_rnw & w_done_end
                                                   & ((w_hs_pre & reg_h_val[1]) | w_hs_ctl)));
          reg_flush   <= w_restart ? LPARA_FLUSH[4:0] : (reg_flush - {4'd0, |reg_flush});
        end
      end

      // Entries of the message before a restart have arrived when this counter ends
      assign w_b_flush = (reg_flush == 5'd1);
      // Entries that were decoded before the loss are compared first; then the rest is dropped
      assign w_b_quiet = reg_h_ign & (reg_q_num == 3'd0) & ~reg_q_end & ~reg_b_vld & ~reg_exp_we;

      // The bytes of a lost message are not taken from the copy
      assign w_b_txq_uns = reg_h_uns_tx;

      // Block of HDR-BT: number of data bytes, last block, byte index
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_blk
        if (!i_rst_n_core) begin
          reg_blk      <= 6'd0;
          reg_blk_last <= 1'b0;
          reg_blk_idx  <= 5'd0;
        end else begin
          reg_blk      <= (reg_h_done & w_hs_ctl)
                          ? (reg_h_val[5] ? {w_blk_words, 1'b0} : LPARA_BLOCK[5:0]) : reg_blk;
          reg_blk_last <= (reg_h_done & w_hs_ctl) ? reg_h_val[5] : reg_blk_last;
          case ({w_hs_pay, reg_h_done})
            2'b11:   reg_blk_idx <= reg_blk_idx + 5'd1;
            2'b10:   reg_blk_idx <= reg_blk_idx;
            default: reg_blk_idx <= 5'd0;
          endcase
        end
      end

      // Words of a short block: the length field counts from one
      assign w_blk_words = {1'b0, w_h_byte[7:4]} + 5'd1;

      // The byte still belongs to the current block
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_in_blk
        if (!i_rst_n_core)
          reg_in_blk <= 1'b0;
        else
          reg_in_blk <= ({1'b0, reg_blk_idx} < reg_blk);
      end

      // ------------------------------------------------------------------------------------------
      // HDR: expected entries and sent bytes
      // ------------------------------------------------------------------------------------------

      // Address byte {address, direction} in the lowest byte, then the command bytes; later the
      // received data. The engine gives one entry in each SCL period, so does this queue.
      assign w_wr_load = reg_h_done & w_hs_pay & ~reg_h_rnw & (w_bt ? reg_in_blk : w_par_word);
      assign w_b_addr  = reg_q[7:1];
      assign w_b_rnw   = reg_q[0];

      // Up to five bytes of one HDR element leave this queue one per cycle
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_queue
        if (!i_rst_n_core) begin
          reg_q      <= 40'd0;
          reg_q_skip <= 16'd0;
          reg_q_cmd  <= 1'b0;
          reg_q_end  <= 1'b0;
        end else begin
          casez ({reg_h_byte & w_hs_head & w_bt & ~reg_h_done,
                  reg_h_done & w_hs_head & ~w_bt, reg_turn_ok, w_wr_load,
                  reg_rise & (reg_q_num != 3'd0)})
            5'b1????: begin
              reg_q      <= {w_h_byte, reg_q[39:8]};
            end
            5'b01???: begin
              reg_q      <= {24'd0, reg_h_val[17:10], reg_h_val[9:3], reg_h_val[17]};
            end
            5'b001??: begin
              reg_q      <= {8'd0, reg_q[39:8]};
              reg_q_skip <= 16'd0;
              reg_q_cmd  <= 1'b1;
            end
            5'b0001?: begin
              reg_q      <= w_bt ? {32'd0, w_h_byte} : {24'd0, reg_h_val[9:2], reg_h_val[17:10]};
              reg_q_skip <= w_h_clean ? 16'd0
                                      : (w_bt ? {8'd0, w_h_mask}
                                              : {reg_h_uns_v[9:2], reg_h_uns_v[17:10]});
              reg_q_cmd  <= 1'b0;
            end
            5'b00001: begin
              reg_q      <= {8'd0, reg_q[39:8]};
              reg_q_skip <= {8'd0, reg_q_skip[15:8]};
            end
            default: begin
              reg_q      <= reg_q;
            end
          endcase
          reg_q_end <= w_h_on & ~w_h_init
                       & ((reg_h_done & w_done_end) | (reg_q_end & ~(reg_rise & (reg_q_num == 3'd0))));
        end
      end

      // Number of bytes in the entry queue; none are left when a message starts or HDR ends
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_qnum
        if (!i_rst_n_core) begin
          reg_q_num <= 3'd0;
        end else begin
          casez ({~w_h_on | w_h_init,
                  (reg_h_byte & w_hs_head & w_bt & ~reg_h_done) | (reg_h_done & w_hs_head & ~w_bt),
                  reg_turn_ok, w_wr_load, reg_rise & (reg_q_num != 3'd0)})
            5'b1????: begin
              reg_q_num <= 3'd0;
            end
            5'b01???: begin
              reg_q_num <= reg_q_num;
            end
            5'b001??: begin
              reg_q_num <= w_bt ? LPARA_HEAD_BT[2:0] : 3'd1;
            end
            5'b0001?: begin
              reg_q_num <= w_bt ? 3'd1 : LPARA_IDX_2[2:0];
            end
            5'b00001: begin
              reg_q_num <= reg_q_num - 3'd1;
            end
            default: begin
              reg_q_num <= reg_q_num;
            end
          endcase
        end
      end

      // Start of the message, queue, end {read, 0, 0, 0, early, underflow, parity, checksum}. The
      // engine judges parity and checksum alone.
      always_comb begin : p_com_h_exp
        w_h_exp_vld = 1'b0;
        w_h_exp_skip = reg_q_skip[7:0];
        w_h_exp_tag  = reg_q_cmd ? ENUM_TAG_CMD : ENUM_TAG_DATA;
        w_h_exp_data = reg_q[7:0];
        casez ({reg_turn_ok, w_h_on & reg_rise & (reg_q_num != 3'd0), w_h_on & reg_rise & reg_q_end})
          3'b1??: begin
            w_h_exp_vld = 1'b1;
            w_h_exp_skip = {2'b00, ~reg_vt_one, ~reg_vt_one, 4'h0};
            w_h_exp_tag  = ENUM_TAG_OPEN;
            w_h_exp_data = {2'b00, reg_vt, 2'b01, w_bt, reg_h_rnw};
          end
          3'b01?: begin
            w_h_exp_vld = 1'b1;
          end
          3'b001: begin
            w_h_exp_vld  = 1'b1;
            w_h_exp_tag  = ENUM_TAG_END;
            w_h_exp_data = {reg_h_rnw, 3'b000, reg_early,
                            reg_h_rnw & (w_bt ? reg_unf_must : (~reg_tx_last & ~reg_early)), 2'b00};
            w_h_exp_skip = {5'b00000, reg_h_rnw & (reg_txq_uns | (w_bt & reg_unf_may & ~reg_unf_must)), 2'b11};
          end
          default: begin
            w_h_exp_vld = 1'b0;
          end
        endcase
      end

      // Expected entry to the common queue, SDR or HDR
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_b_exp
        if (!i_rst_n_core) begin
          reg_b_vld <= 1'b0;
          reg_b_exp <= 21'd0;
        end else begin
          reg_b_vld <= w_s_exp_vld | w_h_exp_vld;
          reg_b_exp <= w_h_exp_vld ? {1'b1, w_h_exp_skip, w_h_exp_tag, w_h_exp_data}
                                   : {9'd0, w_s_exp_tag, w_s_exp_data};
        end
      end

      // Outputs to the common part
      assign w_b_exp_vld = reg_b_vld;
      assign w_b_exp     = reg_b_exp;

      // Second byte of an HDR-DDR word some cycles after the first; missing bytes of HDR-BT
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_h_sent
        if (!i_rst_n_core) begin
          reg_second      <= 3'd0;
          reg_second_byte <= 8'd0;
          reg_unf_must    <= 1'b0;
          reg_unf_may     <= 1'b0;
        end else begin
          reg_second      <= {reg_second[1:0], reg_h_done & w_hs_pay & reg_h_rnw & ~w_bt};
          reg_second_byte <= reg_h_done ? reg_h_val[9:2] : reg_second_byte;
          reg_unf_must    <= ~w_h_init & (reg_unf_must | (w_txc_vld & reg_txc_bt & ~reg_tx_last & w_txc_zero
                                                          & ~w_txc_pop));
          reg_unf_may     <= ~w_h_init & (reg_unf_may | (w_txc_pop & reg_txc_bt & w_txc_zero));
        end
      end

      // Byte for the common check
      assign w_b_txc_vld = (reg_h_done & w_hs_pay & reg_h_rnw) | reg_second[LPARA_IDX_2[1:0]];
      assign w_b_txc_hdr = w_h_on;
      assign w_b_txc_bt  = w_h_on & w_bt;
      assign w_b_rd_open = w_turn;

      // Sent byte: HDR-BT byte, second or first byte of an HDR-DDR word, or SDR byte
      always_comb begin : p_com_txc_byte
        w_txc_byte = reg_sh;
        casez ({w_h_on, w_bt, reg_second[LPARA_IDX_2[1:0]]})
          3'b11?:  w_txc_byte = w_h_byte;
          3'b101:  w_txc_byte = reg_second_byte;
          3'b100:  w_txc_byte = reg_h_val[17:10];
          default: w_txc_byte = reg_sh;
        endcase
      end

      // No drive in a header, in received data and in a message for another target
      assign w_h_drv_err = w_h_on & reg_rise & ~reg_h_wait & w_drv
                           & ((w_hs_pre & reg_h_first) | w_hs_head | (w_hs_skip & reg_h_nodrv)
                              | (~reg_h_rnw & (w_hs_pay | w_hs_ctl | w_hs_pre)));

      // Errors of this part
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_b_err
        if (!i_rst_n_core)
          reg_b_err <= 1'b0;
        else
          reg_b_err <= reg_armed & (w_set_err | w_daa_err | w_rp_err | w_rq_err | w_h_drv_err
                                    | (w_turn & w_turn_err) | (reg_h_done & w_done_err));
      end

      // Error flag to the common part
      assign w_b_err = reg_b_err;

    end else begin : gen_lite

      // SM-08A alone
      logic w_unused_lite;

      // SM-08B is not built: neutral values to the common part
      assign w_b_exp_vld   = 1'b0;
      assign w_b_exp       = '0;
      assign w_b_txc_vld   = 1'b0;
      assign w_txc_byte    = reg_sh;
      assign w_b_txc_hdr   = 1'b0;
      assign w_b_txc_bt    = 1'b0;
      assign w_b_rd_open   = 1'b0;
      assign w_b_ack_know  = 1'b0;
      assign w_b_ack_val   = 1'b0;
      assign w_b_addr      = 7'd0;
      assign w_b_rnw       = 1'b0;
      assign w_b_quiet     = 1'b0;
      assign w_b_flush     = 1'b0;
      assign w_b_txq_uns   = 1'b0;
      assign w_b_err       = 1'b0;
      assign w_b_inj_use   = 1'b0;
      assign w_unused_lite = &{1'b0, w_restart, w_restart_amb, i_tx_len, i_ent_pid, i_ent_bcr, i_ent_dcr,
                               i_ibi_on, i_crr_on, i_hj_on, i_mrl, i_mwl, i_req_mdb, i_req_plen,
                               i_req_data};

    end

  end else begin : gen_no_tgt

    // Without the target role there is nothing to check
    logic w_unused;

    // Constant outputs
    assign o_inj_done = 1'b0;
    assign o_err      = 1'b0;
    assign w_unused   = &{1'b0, i_clk_core, i_rst_n_core, i_pad_scl, i_pad_sda, i_tgt_sda_oe, i_role_sel,
                          i_tgt_en, i_tap_rx_pop, i_tap_rx_entry, i_tap_tx_wr, i_tap_tx_byte,
                          i_tap_tx_flush, i_tap_evt, i_tx_vt, i_tx_len, i_ent_on, i_ent_sa_vld, i_ent_sa,
                          i_ent_pid, i_ent_bcr, i_ent_dcr, i_ent_nack_priv, i_ent_daa_ent,
                          i_ent_daa_dasa, i_ent_daa_aasa, i_cfg_i2c_en, i_cfg_ddr_en, i_cfg_bt_en,
                          i_cfg_ver_eff, i_da_vld, i_da, i_grp_vld, i_grp, i_ibi_on, i_crr_on, i_hj_on,
                          i_mrl, i_mwl, i_req_pend, i_req_type, i_req_vt, i_req_mdb_en, i_req_mdb,
                          i_req_plen, i_req_data, i_inj, i_inj_grp};

  end

endmodule
