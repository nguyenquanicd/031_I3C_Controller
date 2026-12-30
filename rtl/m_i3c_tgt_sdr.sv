/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : SDR and I2C frame engine of the target. SCL is the only clock of a frame: SDA is
 *                sampled on the SCL rising edge, state and SDA change on the falling edge.
 *                Both edges are needed, because the release of an acknowledge and of the end of
 *                data bit follows the rising edge (P16). No process uses both edges.
 *                The bus event detector uses both edges of SDA as clocks of separate flops.
 *                DP-005: the next byte is loaded one bit early. DP-006: the address is compared
 *                half a period before the acknowledge. DEC-005: SCL is never held low.
 *                CDC-005: every change of o_event_toggle is one event for the core clock domain.
 *                CDC-006: i_cfg_* are quasi-static while the target is on.
 *                CDC-007: START, STOP and exit toggles are sampled by the next SCL falling edge.
 *                CDC-008: SCL and the count base are sampled by SDA edges. CDC-009: start request.
 *                Tags of o_rx_byte[11:8]: 0 data, 1 message start {0, vt, type}, 2 command byte,
 *                3 message end {read, 0, 0, loaded, early, underflow, parity, checksum}, 5 result
 *                of a request, 6 last data byte and message end, 7 the same with a framing error.
 */
`timescale 1ns/1ps

module m_i3c_tgt_sdr #(
  // Parameter Description: 1 builds the target role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: number of group addresses of each virtual target.
  // Parameter values: 0 to 4; default is 2.
  // Parameter unit: addresses
  parameter logic [31:0] PARA_GRP_NUM = 32'd2,
  // Parameter Description: number of virtual targets.
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: targets
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: 1 lets the target follow HDR-DDR when software enables it.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 lets the target follow HDR-BT when software enables it.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  // Parameter Description: 1 builds the controller role request.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  localparam logic [31:0] LPARA_VT_MAX    = 32'd4,
  localparam logic [31:0] LPARA_GRP_MAX   = 32'd16,
  localparam logic [31:0] LPARA_GRP_USED  = PARA_GRP_NUM * PARA_VTGT_NUM,
  localparam logic [31:0] LPARA_VT2       = 32'd2,
  localparam logic [31:0] LPARA_VT3       = 32'd3,
  localparam logic [31:0] LPARA_BCAST     = 32'h7E,
  localparam logic [31:0] LPARA_HJ_HDR    = 32'h04,
  localparam logic [31:0] LPARA_CNT_LOAD  = 32'd4,
  localparam logic [31:0] LPARA_CNT_ADDR  = 32'd6,
  localparam logic [31:0] LPARA_CNT_LAST  = 32'd7,
  localparam logic [31:0] LPARA_CNT_NINTH = 32'd8,
  localparam logic [31:0] LPARA_FALL_MAX  = 32'd8,
  localparam logic [31:0] LPARA_FALL_RSTR = 32'd2,
  localparam logic [31:0] LPARA_FALL_EXIT = 32'd3,
  localparam logic [31:0] LPARA_FALL_RST  = 32'd7,
  localparam logic [31:0] LPARA_ENTHDR    = 32'd4,
  localparam logic [31:0] LPARA_CODE_DDR  = 32'd0,
  localparam logic [31:0] LPARA_CODE_BT   = 32'd3
) (
  // Pin clocks, reset and data
  input  wire              i_clk_scl,
  input  wire              i_clk_sda,
  input  wire              i_rst_n_scl,
  input  wire              i_sda_pin,

  // Bytes to and from the crossing FIFOs of u_tgt_cdc. Push is used by the next SCL rising edge,
  // pop and load by the next SCL falling edge.
  output logic             o_rx_push,
  output logic [11:0]      o_rx_byte,
  output logic             o_tx_pop,
  output logic             o_tx_load,
  input  wire  [8:0]       i_tx_byte,
  input  wire              i_tx_empty,
  input  wire  [1:0]       i_tx_vt,

  // Events and state for the core
  output logic [11:0]      o_event_toggle,
  output logic [1:0]       o_tgt_hdr_mode,
  output logic             o_tgt_busy,

  // Requests of the core: enable, start request, and the request for the next header
  input  wire              i_tgt_en,
  input  wire              i_tgt_clr,
  input  wire              i_start_toggle,
  input  wire              i_req_pend,
  input  wire  [1:0]       i_req_type,
  input  wire  [1:0]       i_req_vt,
  input  wire              i_req_mdb_en,
  input  wire  [7:0]       i_req_mdb,
  input  wire  [2:0]       i_req_plen,
  input  wire  [31:0]      i_req_data,

  // Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop
  output logic [1:0]       o_tgt_sda,
  output logic [1:0]       o_tgt_sda_oe,
  output logic             o_tgt_oe_wait,
  output logic [1:0]       o_tgt_one_n,
  output logic             o_tgt_flt_dis,
  output logic             o_start_set,
  output logic             o_start_clr,

  // Command code engine
  output logic             o_ccc_valid,
  output logic [7:0]       o_ccc_byte,
  output logic             o_ccc_start,
  output logic [2:0]       o_ccc_hdr,
  output logic [3:0]       o_ccc_dyn_hit,
  output logic [3:0]       o_ccc_sa_hit,
  output logic [15:0]      o_ccc_grp_hit,
  output logic             o_ccc_rstart,
  output logic             o_ccc_fresh,
  output logic             o_ccc_stop,
  output logic             o_ccc_hdr_on,
  output logic             o_ccc_tx_pop,
  output logic             o_ccc_tx_end,
  output logic             o_ccc_err,
  output logic             o_ccc_rst_patt,
  output logic             o_daa_step,
  input  wire  [8:0]       i_ccc_tx_byte,
  input  wire              i_ccc_ack,
  input  wire              i_ccc_code_st,
  input  wire              i_ccc_dir_st,
  input  wire              i_ccc_sw,
  input  wire  [7:0]       i_ccc_code,
  input  wire              i_daa_on,
  input  wire              i_daa_low,
  input  wire  [5:0]       i_ccc_event,
  input  wire  [3:0][7:0]  i_dyn_addr,
  input  wire  [15:0][7:0] i_grp_addr,

  // HDR engine
  output logic             o_hdr_active,
  output logic             o_hdr_mode_sel,
  output logic [8:0]       o_hdr_tx_byte,
  output logic             o_hdr_tx_empty,
  output logic             o_hdr_sda_in,
  output logic             o_hdr_restart,
  output logic             o_hdr_match,
  output logic             o_hdr_rd_ok,
  input  wire  [6:0]       i_hdr_addr,
  input  wire              i_hdr_rnw,
  input  wire  [1:0]       i_hdr_sda_pair,
  input  wire  [1:0]       i_hdr_oe,
  input  wire              i_hdr_rx_push,
  input  wire  [10:0]      i_hdr_rx_byte,
  input  wire              i_hdr_tx_pop,
  input  wire              i_hdr_crc_err,

  // Settings
  input  wire  [3:0]       i_cfg_ent_on,
  input  wire  [3:0]       i_cfg_sa_vld,
  input  wire  [3:0][6:0]  i_cfg_sa,
  input  wire              i_cfg_nack_priv,
  input  wire              i_cfg_i2c_en,
  input  wire              i_cfg_ddr_en,
  input  wire              i_cfg_bt_en,
  input  wire              i_cfg_flt_keep,

  // Error injection, level: 1 inverts the received parity bit in front of its check
  input  wire              i_inj_par
);

  // The module is built only with the target role
  if (PARA_EN_TGT != 32'd0) begin : gen_tgt
    // States of the frame engine
    typedef enum logic [2:0] {
      ENUM_ST_TSDR_WAIT  = 3'd0,
      ENUM_ST_TSDR_ADDR  = 3'd1,
      ENUM_ST_TSDR_ACK   = 3'd2,
      ENUM_ST_TSDR_WR    = 3'd3,
      ENUM_ST_TSDR_RD    = 3'd4,
      ENUM_ST_TSDR_HDR   = 3'd5
    } fsm_tsdr_type_def;

    // Tags of the receive crossing
    typedef enum logic [3:0] {
      ENUM_TAG_DATA = 4'd0,
      ENUM_TAG_OPEN = 4'd1,
      ENUM_TAG_CMD  = 4'd2,
      ENUM_TAG_END  = 4'd3,
      ENUM_TAG_REQ  = 4'd5,
      ENUM_TAG_LAST = 4'd6,
      ENUM_TAG_LERR = 4'd7
    } rx_tag_type_def;

    // Message types of i3c_t_msg.type
    typedef enum logic [3:0] {
      ENUM_MSG_PRIV_WR = 4'd0,
      ENUM_MSG_PRIV_RD = 4'd1,
      ENUM_MSG_GRP_WR  = 4'd2,
      ENUM_MSG_CCC     = 4'd3,
      ENUM_MSG_DDR_WR  = 4'd4,
      ENUM_MSG_DDR_RD  = 4'd5,
      ENUM_MSG_BT_WR   = 4'd6,
      ENUM_MSG_BT_RD   = 4'd7,
      ENUM_MSG_I2C_WR  = 4'd8,
      ENUM_MSG_I2C_RD  = 4'd9
    } msg_kind_type_def;

    // Results of a request
    typedef enum logic [7:0] {
      ENUM_RES_NONE   = 8'd0,
      ENUM_RES_DONE   = 8'd1,
      ENUM_RES_NACK   = 8'd2,
      ENUM_RES_ACKED  = 8'd3,
      ENUM_RES_LOST   = 8'd6
    } req_res_type_def;

    // Request types
    typedef enum logic [1:0] {
      ENUM_REQ_IBI  = 2'd0,
      ENUM_REQ_ROLE = 2'd1,
      ENUM_REQ_HJ   = 2'd2
    } req_kind_type_def;

    // HDR mode of the bus
    typedef enum logic [1:0] {
      ENUM_MODE_SDR   = 2'd0,
      ENUM_MODE_DDR   = 2'd1,
      ENUM_MODE_BT    = 2'd2,
      ENUM_MODE_OTHER = 2'd3
    } hdr_mode_type_def;

    // Bus event detector, SDA clock
    logic        w_watch;
    logic [3:0]  w_low_falls;
    logic        reg_start_tgl;
    logic        reg_start_new;
    logic        reg_stop_tgl;
    logic        reg_exit_tgl;
    logic        reg_rst_tgl;
    logic        reg_rst_sr;
    logic [3:0]  reg_fall_cnt;

    // Bus event detector, SCL clock
    logic [3:0]  reg_fall_base;
    logic        reg_patt_rst;
    logic        reg_patt_sr;
    logic        reg_patt_rstr;
    logic        reg_start_cap;
    logic        reg_stop_cap;
    logic        reg_exit_cap;
    logic        reg_rst_cap;
    logic        reg_virgin;
    logic        w_start_seen;
    logic        w_stop_seen;
    logic        w_exit_seen;
    logic        w_rst_seen;
    logic        w_start_go;
    logic        w_stop_go;
    logic        w_fresh;
    logic        w_run;
    logic        w_run_sdr;

    // Frame engine
    fsm_tsdr_type_def reg_fsm_tsdr_current_state;
    fsm_tsdr_type_def w_fsm_tsdr_nxt_state;
    fsm_tsdr_type_def w_step_state;
    logic        w_in_addr;
    logic        w_in_ack;
    logic        w_in_wr;
    logic        w_in_rd;
    logic        w_in_hdr;
    logic [3:0]  reg_cnt;
    logic [3:0]  w_cnt_nxt;
    logic        w_cnt_addr;
    logic        reg_cnt_last;
    logic        reg_cnt_ninth;
    logic        w_hdr_end;
    logic        w_bit_last;
    logic        w_byte_last;
    logic        w_ack_rd;
    logic [7:0]  reg_sh;
    logic        reg_par_err;
    logic        reg_nak;
    logic        w_par_now;

    // Address match
    logic [6:0]  w_cmp_addr;
    logic [3:0]  w_hit_dyn;
    logic [3:0]  w_hit_sa;
    logic [3:0]  w_hit_sa_on;
    logic [15:0] w_hit_grp;
    logic [3:0]  w_hit_grp_vt;
    logic [6:0]  w_near_bits;
    logic        w_near;
    logic [3:0]  reg_hit_dyn;
    logic [3:0]  reg_hit_sa;
    logic [15:0] reg_hit_grp;
    logic        reg_hit_7e;
    logic        reg_near;
    logic        w_any_da;
    logic [3:0]  w_hit_own;
    logic [1:0]  w_vt;
    logic        w_new_own;
    logic        w_new_sta;
    logic        reg_own;
    logic        reg_sta;
    logic        reg_grp;
    logic [1:0]  reg_hit_vt;
    logic        reg_vt_ok;
    logic        w_vt_same;

    // Header decision
    logic        w_rnw;
    logic        w_grp;
    logic        w_priv_on;
    logic        reg_priv_rd;
    logic        reg_priv_wr;
    logic        reg_bcast_ok;
    logic        reg_te0_rd;
    logic        reg_te0_wr;
    logic        w_priv_ok;
    logic        w_bcast_wr;
    logic        w_req_won;
    logic        w_accept;
    logic        w_te0;
    logic        w_te1;
    logic        w_enthdr;
    logic        w_to_hdr;

    // Header registers
    logic        reg_rnw;
    logic [1:0]  reg_vt;
    logic        reg_is_grp;
    logic        reg_is_ccc;
    logic        reg_is_priv;
    logic        reg_is_i2c;
    logic        reg_is_daa;
    logic        reg_is_req;
    logic        reg_busy;
    logic        reg_sw_open;
    hdr_mode_type_def w_mode;
    hdr_mode_type_def reg_mode;
    logic        reg_flt_dis;
    logic        reg_cmd_err_tgl;
    logic        reg_rstr_tgl;
    logic        reg_hdr_restart;

    // Request
    logic        w_req_join;
    logic        reg_req_run;
    logic        reg_req_lost;
    logic        reg_req_acked;
    logic        w_req_lost;
    logic [7:0]  w_req_byte;
    req_kind_type_def w_req_type;
    logic        w_req_nxt;
    logic        w_req_pay;
    logic [2:0]  reg_req_idx;
    logic [8:0]  w_req_data;
    logic        w_req_ld;

    // Transmit byte
    logic        w_ld_first;
    logic        w_ld_nxt;
    logic        w_nxt_byte;
    logic        w_src_req;
    logic        w_src_ccc;
    logic        w_more;
    logic [8:0]  w_ld_byte;
    logic [7:0]  reg_tx;
    logic        reg_tx_last;
    logic        reg_end_last;
    logic        reg_end_unf;
    logic        w_tx_end;

    // Output select
    logic        w_pair_on;
    logic        w_oe_now;
    logic        w_val_now;
    logic        w_data_oe;
    logic        w_data_val;
    logic        w_fall_req;
    logic        w_fall_val;
    logic        w_fall_oe;
    logic        w_ans_now;
    logic        w_hdr_now;
    logic        w_frm_req;
    logic        w_frm_val;
    logic        w_val_fall_nxt;
    logic        w_rise_oe;
    logic        w_rise_val;
    logic        reg_oe_fall;
    logic        reg_oe_rise;
    logic        reg_val_fall;
    logic        reg_val_rise;
    logic        reg_oe_wait;
    logic        reg_one_fall;
    logic        reg_one_rise;
    logic        reg_start_clr;

    // HDR receive path
    logic        w_hdr_on;
    logic        w_hdr_run;
    logic        w_hdr_head;
    logic        reg_hdr_first;
    logic        reg_hdr_rnw;
    msg_kind_type_def w_hdr_type;
    msg_kind_type_def w_msg_type;
    rx_tag_type_def w_rx_tag;
    logic [7:0]  w_rx_data;
    req_res_type_def w_req_res;
    logic        w_sdr_pop;
    logic        w_unused;

    // --------------------------------------------------------------------------------------------
    // Bus event detector
    // --------------------------------------------------------------------------------------------

    // START and STOP count only outside HDR modes, or after the exit pattern. The number of SDA
    // falls
    // in one SCL low phase is the counter minus its value at the SCL falling edge.
    assign w_watch     = i_tgt_en & (~w_in_hdr | w_exit_seen);
    assign w_low_falls = reg_fall_cnt - reg_fall_base;

    // SDA falling edge: START, counter of the falls, exit pattern on the fourth fall, and the
    // repeated START that follows a target reset pattern. A toggle takes the inverse of the
    // captured
    // copy, so two events without an SCL edge between them stay visible.
    always_ff @(negedge i_clk_sda, negedge i_rst_n_scl) begin : p_ff_sda_fall
      if (!i_rst_n_scl) begin
        reg_start_tgl <= 1'b0;
        reg_start_new <= 1'b0;
        reg_exit_tgl  <= 1'b0;
        reg_rst_sr    <= 1'b0;
        reg_fall_cnt  <= 4'd0;
      end else begin
        reg_start_tgl <= (i_clk_scl & w_watch) ? ~reg_start_cap : reg_start_tgl;
        reg_start_new <= i_clk_scl ? w_stop_seen : reg_start_new;
        reg_exit_tgl  <= (~i_clk_scl & i_tgt_en & (w_low_falls == LPARA_FALL_EXIT[3:0]))
                         ? ~reg_exit_cap : reg_exit_tgl;
        reg_rst_sr    <= i_clk_scl & reg_patt_rst;
        reg_fall_cnt  <= reg_fall_cnt + {3'd0, w_low_falls != LPARA_FALL_MAX[3:0]};
      end
    end

    // SDA rising edge: STOP, and the STOP that completes a target reset pattern
    always_ff @(posedge i_clk_sda, negedge i_rst_n_scl) begin : p_ff_sda_rise
      if (!i_rst_n_scl) begin
        reg_stop_tgl <= 1'b0;
        reg_rst_tgl  <= 1'b0;
      end else begin
        reg_stop_tgl <= (i_clk_scl & w_watch) ? ~reg_stop_cap : reg_stop_tgl;
        reg_rst_tgl  <= (i_clk_scl & i_tgt_en & reg_rst_sr & (reg_patt_rst | reg_patt_sr))
                        ? ~reg_rst_cap : reg_rst_tgl;
      end
    end

    // SCL rising edge: the patterns that this edge completes.
    // Seven falls are the 14 changes of the target reset pattern, two falls are an HDR restart.
    // Both
    // end with SDA high. In the reset pattern SCL stays high from the repeated START to the
    // STOP (WF-016); one SCL pulse with SDA low between them is accepted too.
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_patt
      if (!i_rst_n_scl) begin
        reg_patt_rst  <= 1'b0;
        reg_patt_sr   <= 1'b0;
        reg_patt_rstr <= 1'b0;
      end else begin
        reg_patt_rst  <= i_tgt_en & i_sda_pin & (w_low_falls == LPARA_FALL_RST[3:0]);
        reg_patt_sr   <= i_tgt_en & ~i_sda_pin & reg_patt_rst & reg_rst_sr & (w_low_falls == 4'd0);
        reg_patt_rstr <= i_tgt_en & i_sda_pin & (w_low_falls == LPARA_FALL_RSTR[3:0]);
      end
    end

    // Captured copies: an event is seen by the first SCL falling edge after it
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_capture
      if (!i_rst_n_scl) begin
        reg_start_cap <= 1'b0;
        reg_stop_cap  <= 1'b0;
        reg_exit_cap  <= 1'b0;
        reg_rst_cap   <= 1'b0;
        reg_virgin    <= 1'b1;
        reg_fall_base <= 4'd0;
      end else begin
        reg_start_cap <= reg_start_tgl;
        reg_stop_cap  <= reg_stop_tgl;
        reg_exit_cap  <= reg_exit_tgl;
        reg_rst_cap   <= reg_rst_tgl;
        reg_virgin    <= ~i_tgt_en | (reg_virgin & ~w_start_seen);
        reg_fall_base <= reg_fall_cnt;
      end
    end

    // Events. A repeated START that a STOP follows before SCL falls, as in the target reset
    // pattern,
    // is no START for the frame engine. A START after a STOP, or the first one after the enable,
    // may
    // carry a request.
    assign w_start_seen = (reg_start_tgl ^ reg_start_cap) & (~w_stop_seen | reg_start_new);
    assign w_stop_seen  = reg_stop_tgl ^ reg_stop_cap;
    assign w_exit_seen  = reg_exit_tgl ^ reg_exit_cap;
    assign w_rst_seen   = reg_rst_tgl ^ reg_rst_cap;
    assign w_start_go   = i_tgt_en & w_start_seen & (~w_in_hdr | w_exit_seen);
    assign w_stop_go    = w_stop_seen & (~w_in_hdr | w_exit_seen);
    assign w_fresh      = w_start_go & (w_stop_seen | reg_virgin);
    assign w_run        = i_tgt_en & ~w_start_go & ~w_stop_go;

    // The same outside HDR modes, for the steps of an SDR frame
    assign w_run_sdr    = i_tgt_en & ~w_start_seen & ~w_stop_seen;

    // --------------------------------------------------------------------------------------------
    // Frame engine
    // --------------------------------------------------------------------------------------------

    // State flags
    assign w_in_addr  = (reg_fsm_tsdr_current_state == ENUM_ST_TSDR_ADDR);
    assign w_in_ack   = (reg_fsm_tsdr_current_state == ENUM_ST_TSDR_ACK);
    assign w_in_wr   = (reg_fsm_tsdr_current_state == ENUM_ST_TSDR_WR);
    assign w_in_rd   = (reg_fsm_tsdr_current_state == ENUM_ST_TSDR_RD);
    assign w_in_hdr   = (reg_fsm_tsdr_current_state == ENUM_ST_TSDR_HDR);

    // Bit position: the number of SCL falling edges since the field started
    assign w_cnt_addr  = (reg_cnt == LPARA_CNT_ADDR[3:0]);
    assign w_bit_last  = w_in_addr & reg_cnt_last;
    assign w_byte_last = reg_cnt_ninth & (w_in_wr | (w_in_rd & ~reg_is_daa));

    // The target sends data after the acknowledge bit
    assign w_ack_rd = reg_is_req ? (reg_req_acked & w_req_pay) : reg_rnw;

    // Next state without the global control. A request that was refused, or that has no payload,
    // ends
    // in the acknowledge state.
    always_comb begin : p_com_step
      w_step_state = reg_fsm_tsdr_current_state;
      case (reg_fsm_tsdr_current_state)
        ENUM_ST_TSDR_WAIT: begin
          w_step_state = ENUM_ST_TSDR_WAIT;
        end
        ENUM_ST_TSDR_ADDR: begin
          if (w_bit_last)
            w_step_state = (w_accept | w_req_won) ? ENUM_ST_TSDR_ACK
                                                  : (w_te0 ? ENUM_ST_TSDR_HDR : ENUM_ST_TSDR_WAIT);
        end
        ENUM_ST_TSDR_ACK: begin
          w_step_state = w_ack_rd ? ENUM_ST_TSDR_RD : (reg_is_req ? ENUM_ST_TSDR_WAIT : ENUM_ST_TSDR_WR);
        end
        ENUM_ST_TSDR_WR: begin
          if (w_byte_last)
            w_step_state = w_to_hdr ? ENUM_ST_TSDR_HDR
                                    : (w_par_now ? ENUM_ST_TSDR_WAIT : ENUM_ST_TSDR_WR);
        end
        ENUM_ST_TSDR_RD: begin
          if (w_byte_last & w_tx_end)
            w_step_state = ENUM_ST_TSDR_WAIT;
        end
        ENUM_ST_TSDR_HDR: begin
          if (w_exit_seen)
            w_step_state = ENUM_ST_TSDR_WAIT;
        end
        default: begin
          w_step_state = ENUM_ST_TSDR_WAIT;
        end
      endcase
    end

    // Global control: START has priority over STOP, and both over the steps of the frame
    assign w_fsm_tsdr_nxt_state = w_start_go ? ENUM_ST_TSDR_ADDR
                                             : (w_run ? w_step_state : ENUM_ST_TSDR_WAIT);

    // State register
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_state
      if (!i_rst_n_scl)
        reg_fsm_tsdr_current_state <= ENUM_ST_TSDR_WAIT;
      else
        reg_fsm_tsdr_current_state <= w_fsm_tsdr_nxt_state;
    end

    // Bit counter: 0 to 7 in an address, 0 to 8 in a byte
    assign w_hdr_end = w_start_go | w_bit_last | w_in_ack | reg_cnt_ninth;

    // Counter without its end
    assign w_cnt_nxt = reg_cnt + {3'd0, w_in_addr | w_in_wr | w_in_rd};

    // Counter register, and the flags of its eighth and ninth position
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_cnt
      if (!i_rst_n_scl) begin
        reg_cnt     <= 4'd0;
        reg_cnt_last  <= 1'b0;
        reg_cnt_ninth <= 1'b0;
      end else begin
        reg_cnt     <= w_hdr_end ? 4'd0 : w_cnt_nxt;
        reg_cnt_last  <= ~w_hdr_end & (w_cnt_nxt == LPARA_CNT_LAST[3:0]);
        reg_cnt_ninth <= ~w_hdr_end & (w_cnt_nxt == LPARA_CNT_NINTH[3:0]);
      end
    end

    // SCL rising edge: received bits, wrong parity of the ninth bit, acknowledge of the controller
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_shift
      if (!i_rst_n_scl) begin
        reg_sh        <= 8'd0;
        reg_par_err   <= 1'b0;
        reg_nak       <= 1'b0;
        reg_req_lost  <= 1'b0;
        reg_req_acked <= 1'b0;
      end else begin
        reg_sh        <= reg_cnt_ninth ? reg_sh : {reg_sh[6:0], i_sda_pin};
        reg_par_err   <= reg_cnt_ninth & ((i_sda_pin ^ i_inj_par) == (^reg_sh));
        reg_nak       <= i_sda_pin;
        reg_req_lost  <= reg_req_run & w_req_lost;
        reg_req_acked <= w_in_ack & ~i_sda_pin;
      end
    end

    // The ninth bit of an I2C byte is an acknowledge, so it has no parity
    assign w_par_now = reg_par_err & ~reg_is_i2c;

    // --------------------------------------------------------------------------------------------
    // Address match
    // --------------------------------------------------------------------------------------------

    // One set of comparators: SDR header or HDR header
    assign w_cmp_addr = w_in_hdr ? i_hdr_addr : reg_sh[6:0];

    for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_vt
      // Dynamic address, and static address while no dynamic address exists
      assign w_hit_dyn[v] = i_dyn_addr[v][7] & i_cfg_ent_on[v] & (i_dyn_addr[v][6:0] == w_cmp_addr);
      assign w_hit_sa[v]  = ~i_dyn_addr[v][7] & i_cfg_ent_on[v] & i_cfg_sa_vld[v]
                            & (i_cfg_sa[v] == w_cmp_addr);

      if ((v < PARA_VTGT_NUM) && (PARA_GRP_NUM != 32'd0)) begin : gen_grp_vt
        // The target is a member of the addressed group
        assign w_hit_grp_vt[v] = |w_hit_grp[(v*PARA_GRP_NUM) +: PARA_GRP_NUM];
      end else begin : gen_no_grp_vt
        // No group address in this target
        assign w_hit_grp_vt[v] = 1'b0;
      end
    end

    for (genvar e = 0; e < LPARA_GRP_MAX; e++) begin : gen_grp
      if (e < LPARA_GRP_USED) begin : gen_used
        // Group address comparator
        assign w_hit_grp[e] = i_grp_addr[e][7] & (i_grp_addr[e][6:0] == w_cmp_addr);
      end else begin : gen_unused
        logic w_unused_grp;

        // Entry that is not built
        assign w_hit_grp[e] = 1'b0;
        assign w_unused_grp = &{1'b0, i_grp_addr[e]};
      end
    end

    // One wrong bit in 7'h7E
    assign w_near_bits = w_cmp_addr ^ LPARA_BCAST[6:0];
    assign w_near      = (|w_near_bits) & ~(|(w_near_bits & (w_near_bits - 7'd1)));

    // Match flags, taken with the seventh address bit (DP-006). In HDR modes they follow the
    // address
    // that u_tgt_hdr gives one SCL period before the end of its header
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_match
      if (!i_rst_n_scl) begin
        reg_hit_dyn    <= 4'd0;
        reg_hit_sa     <= 4'd0;
        reg_hit_grp    <= 16'd0;
        reg_own        <= 1'b0;
        reg_sta        <= 1'b0;
        reg_grp        <= 1'b0;
        reg_hit_vt     <= 2'd0;
        reg_hit_7e     <= 1'b0;
        reg_near       <= 1'b0;
      end else if (w_in_hdr | (w_in_addr & w_cnt_addr)) begin
        reg_hit_dyn    <= w_hit_dyn;
        reg_hit_sa     <= w_hit_sa_on;
        reg_hit_grp    <= w_hit_grp;
        reg_own        <= w_new_own;
        reg_sta        <= w_new_sta & ~w_new_own;
        reg_grp        <= (|w_hit_grp) & ~w_new_own & ~w_new_sta;
        reg_hit_vt     <= w_vt;
        reg_hit_7e     <= ~(|w_near_bits);
        reg_near       <= w_near;
      end
    end

    // The match belongs to a dynamic address, or to a static address on an I2C bus
    assign w_new_own = |w_hit_dyn;
    assign w_new_sta = (|w_hit_sa) & i_cfg_i2c_en & ~w_in_hdr;

    // Function: number of the lowest set bit.
    // Inputs: one flag of each virtual target; no flag gives 0.
    function automatic logic [1:0] f_first(input logic [3:0] hit);
      casez (hit)
        4'b???1: return 2'd0;
        4'b??10: return 2'd1;
        4'b?100: return LPARA_VT2[1:0];
        4'b1000: return LPARA_VT3[1:0];
        default: return 2'd0;
      endcase
    endfunction

    // A dynamic address exists
    assign w_any_da = |{i_dyn_addr[3][7], i_dyn_addr[2][7], i_dyn_addr[1][7], i_dyn_addr[0][7]};

    // Static addresses do not count in HDR modes
    assign w_hit_sa_on = w_hit_sa & {LPARA_VT_MAX{~w_in_hdr}};

    // Own address of a target, dynamic or static
    assign w_hit_own = w_hit_dyn | w_hit_sa_on;

    // Virtual target of the match: own address first, then the lowest member of the group. Both
    // numbers are ready before the own address selects one of them (depth)
    assign w_vt = (|w_hit_own) ? f_first(w_hit_own) : f_first(w_hit_grp_vt);

    // --------------------------------------------------------------------------------------------
    // Header decision, valid between the eighth rising edge and the next falling edge
    // --------------------------------------------------------------------------------------------

    // Private transfers: a read needs a byte of an armed message for this target
    assign w_rnw      = reg_sh[0];
    assign w_grp      = reg_grp & ~w_rnw;
    assign w_priv_ok  = w_rnw ? (reg_priv_rd & ~i_tx_empty) : reg_priv_wr;

    // Answers for both directions. The match is known with the seventh address bit, so they are
    // taken
    // with the rising edge of the last bit, which selects one of them
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_answer
      if (!i_rst_n_scl) begin
        reg_vt_ok    <= 1'b0;
        reg_priv_rd  <= 1'b0;
        reg_priv_wr  <= 1'b0;
        reg_bcast_ok <= 1'b0;
        reg_te0_rd   <= 1'b0;
        reg_te0_wr   <= 1'b0;
      end else begin
        reg_vt_ok    <= w_vt_same;
        reg_priv_rd  <= w_priv_on & (reg_own | reg_sta) & w_vt_same;
        reg_priv_wr  <= w_priv_on & (reg_own | reg_sta | reg_grp);
        reg_bcast_ok <= reg_hit_7e & ~i_daa_on;
        reg_te0_rd   <= w_any_da & ~i_daa_on & reg_hit_7e;
        reg_te0_wr   <= w_any_da & ~i_daa_on & reg_near;
      end
    end

    // The armed message is for the addressed target. Its target number is stable at least one SCL
    // period before the transmit FIFO shows a byte, so this compare is registered too
    assign w_vt_same  = (i_tx_vt == reg_hit_vt);

    // Private transfers are possible
    assign w_priv_on  = ~i_cfg_nack_priv & ~i_ccc_dir_st & ~i_daa_on & ~reg_hit_7e;

    // The write header to 7'h7E is always acknowledged, except inside the assignment procedure
    assign w_bcast_wr = reg_bcast_ok & ~w_rnw;
    assign w_req_won  = reg_req_run & ~reg_req_lost;
    assign w_accept   = ~w_req_won & (w_bcast_wr | i_ccc_ack | w_priv_ok);

    // TE0: near miss of 7'h7E, or 7'h7E with read outside the assignment procedure. TE1: wrong
    // parity
    // of a command code. The target then ignores the bus until the exit pattern.
    assign w_te0    = w_rnw ? reg_te0_rd : reg_te0_wr;

    // Command code with wrong parity, or a code that enters an HDR mode
    assign w_te1    = w_in_wr & reg_is_ccc & i_ccc_code_st & w_par_now;
    assign w_enthdr = w_in_wr & reg_is_ccc & i_ccc_code_st & ~w_par_now
                      & (reg_sh[7:3] == LPARA_ENTHDR[4:0]);

    // Both leave the SDR frame
    assign w_to_hdr = w_te1 | w_enthdr;

    // HDR mode of the bus. A mode that is not enabled is only watched for its exit.
    always_comb begin : p_com_mode
      w_mode = ENUM_MODE_OTHER;
      case ({w_enthdr, reg_sh[2:0]})
        {1'b1, LPARA_CODE_DDR[2:0]}: begin
          if (i_cfg_ddr_en & (PARA_EN_HDR_DDR != 32'd0))
            w_mode = ENUM_MODE_DDR;
        end
        {1'b1, LPARA_CODE_BT[2:0]}: begin
          if (i_cfg_bt_en & (PARA_EN_HDR_BT != 32'd0))
            w_mode = ENUM_MODE_BT;
        end
        default: begin
          w_mode = ENUM_MODE_OTHER;
        end
      endcase
    end

    // Properties of the accepted header
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_header
      if (!i_rst_n_scl) begin
        reg_rnw     <= 1'b0;
        reg_is_grp  <= 1'b0;
        reg_is_ccc  <= 1'b0;
        reg_is_priv <= 1'b0;
        reg_is_i2c  <= 1'b0;
        reg_is_daa  <= 1'b0;
        reg_is_req  <= 1'b0;
      end else if (w_bit_last) begin
        reg_rnw     <= w_rnw;
        reg_is_grp  <= w_grp;
        reg_is_ccc  <= ~w_req_won & (w_bcast_wr | (i_ccc_ack & ~reg_hit_7e));
        reg_is_priv <= ~w_req_won & w_priv_ok;
        reg_is_i2c  <= ~w_req_won & w_priv_ok & reg_sta;
        reg_is_daa  <= ~w_req_won & i_ccc_ack & reg_hit_7e;
        reg_is_req  <= w_req_won;
      end
    end

    // Virtual target of the accepted header, SDR or HDR
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_vt
      if (!i_rst_n_scl)
        reg_vt <= 2'd0;
      else if (w_bit_last | w_in_hdr)
        reg_vt <= reg_hit_vt;
    end

    // Slow state: busy, HDR mode, and the toggles of a command parity error and of an HDR restart
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_slow
      if (!i_rst_n_scl) begin
        reg_busy        <= 1'b0;
        reg_mode        <= ENUM_MODE_SDR;
        reg_cmd_err_tgl <= 1'b0;
        reg_rstr_tgl    <= 1'b0;
        reg_hdr_restart <= 1'b0;
        reg_sw_open     <= 1'b0;
      end else begin
        reg_busy        <= w_run & (reg_busy | (w_bit_last & (w_req_won | (w_accept & ~w_bcast_wr))));
        reg_mode        <= (w_fsm_tsdr_nxt_state != ENUM_ST_TSDR_HDR) ? ENUM_MODE_SDR
                                                                      : (w_in_hdr ? reg_mode : w_mode);
        reg_cmd_err_tgl <= reg_cmd_err_tgl ^ (w_run_sdr & w_byte_last & w_in_wr & reg_is_ccc & w_par_now
                                              & ~i_ccc_sw);
        reg_rstr_tgl    <= reg_rstr_tgl ^ (w_in_hdr & reg_patt_rstr & ~w_exit_seen);
        reg_hdr_restart <= w_in_hdr & reg_patt_rstr & ~w_exit_seen;
        reg_sw_open     <= i_ccc_sw & (reg_sw_open | (reg_cnt == 4'd1));
      end
    end

    // Filter bypass, set by the rising edge of the acknowledge bit of the first 7'h7E header. The
    // bus may run at full speed directly after this bit, and a falling edge would pass the filter
    // 50 ns late. SCL is high on both sides of the filter and SDA is held low, so the switch makes
    // no pulse (REQ-IF-008)
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_flt
      if (!i_rst_n_scl)
        reg_flt_dis <= 1'b0;
      else
        reg_flt_dis <= i_tgt_en & ~i_tgt_clr & ~i_cfg_flt_keep
                     & (reg_flt_dis | (w_in_ack & reg_is_ccc & reg_hit_7e));
    end

    // --------------------------------------------------------------------------------------------
    // Requests: in-band interrupt, role request, Hot-Join
    // --------------------------------------------------------------------------------------------

    // Header of the request, and the bit that the next falling edge sends
    assign w_req_type = req_kind_type_def'(i_req_type);
    assign w_req_join = w_fresh & i_req_pend;
    assign w_req_byte = (w_req_type == ENUM_REQ_HJ)
                        ? LPARA_HJ_HDR[7:0]
                        : {i_dyn_addr[i_req_vt][6:0],
                           ~((w_req_type == ENUM_REQ_ROLE) & (PARA_EN_HANDOFF != 32'd0))};

    // Next bit on the line
    assign w_req_nxt  = w_req_byte[LPARA_CNT_ADDR[2:0] - reg_cnt[2:0]];

    // Lost: a 1 was sent and SDA is 0 at the rising edge
    assign w_req_lost = reg_req_lost | (w_in_addr & w_req_byte[~reg_cnt[2:0]] & ~i_sda_pin);

    // Payload: the mandatory byte, then the extra bytes
    assign w_req_pay = (w_req_type == ENUM_REQ_IBI) & i_req_mdb_en;

    // Byte of the payload with its last mark
    always_comb begin : p_com_req_data
      w_req_data = {reg_req_idx == i_req_plen, i_req_mdb};
      case (reg_req_idx)
        3'd0:    w_req_data[7:0] = i_req_mdb;
        3'd1:    w_req_data[7:0] = i_req_data[7:0];
        3'b010:  w_req_data[7:0] = i_req_data[15:8];
        3'b011:  w_req_data[7:0] = i_req_data[23:16];
        default: w_req_data = {1'b1, i_req_data[31:24]};
      endcase
    end

    // Load of a payload byte
    assign w_req_ld = w_run_sdr & (w_bit_last ? w_req_won : (w_nxt_byte & reg_is_req));

    // Request registers
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_req
      if (!i_rst_n_scl) begin
        reg_req_run <= 1'b0;
        reg_req_idx <= 3'd0;
      end else begin
        reg_req_run <= w_req_join | (w_run & reg_req_run & ~w_bit_last);
        reg_req_idx <= w_start_go ? 3'd0 : (reg_req_idx + {2'd0, w_req_ld});
      end
    end

    // --------------------------------------------------------------------------------------------
    // Transmit byte
    // --------------------------------------------------------------------------------------------

    // Source of the byte: request, command reply, or the crossing FIFO
    assign w_src_req = w_bit_last ? w_req_won : reg_is_req;
    assign w_src_ccc = w_bit_last ? i_ccc_ack : reg_is_ccc;
    assign w_ld_byte = w_src_req ? w_req_data : (w_src_ccc ? i_ccc_tx_byte : i_tx_byte);

    // Moment of the next byte in a read, if the byte before was not the last one
    assign w_nxt_byte = w_in_rd & ~reg_is_daa & reg_cnt_last & ~reg_tx_last;

    // Load with the eighth address bit, then with the eighth bit of every byte (DP-005)
    assign w_more     = ~reg_tx_last & (reg_is_req | reg_is_ccc | ~i_tx_empty);

    // Loads
    assign w_ld_first = w_run_sdr & w_bit_last & (w_req_won | (w_accept & w_rnw & ~reg_hit_7e));
    assign w_ld_nxt   = w_run_sdr & w_in_rd & ~reg_is_daa & reg_cnt_last & w_more;
    assign w_tx_end   = reg_end_last | reg_end_unf | (reg_is_i2c & reg_nak);

    // Shift register, and the reason of the end of the read
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_tx
      if (!i_rst_n_scl) begin
        reg_tx       <= 8'd0;
        reg_tx_last  <= 1'b0;
        reg_end_last <= 1'b0;
        reg_end_unf  <= 1'b0;
      end else begin
        reg_tx       <= (w_ld_first | w_ld_nxt) ? w_ld_byte[7:0] : {reg_tx[6:0], 1'b1};
        reg_tx_last  <= (w_ld_first | w_ld_nxt) ? w_ld_byte[8] : reg_tx_last;
        reg_end_last <= w_in_rd & (reg_cnt_last ? reg_tx_last : reg_end_last);
        reg_end_unf  <= w_in_rd & (reg_cnt_last ? (~reg_tx_last & ~w_more) : reg_end_unf);
      end
    end

    // --------------------------------------------------------------------------------------------
    // Output select
    // --------------------------------------------------------------------------------------------

    // Data bit after a falling edge: open drain in I2C and in the assignment procedure
    assign w_data_oe  = reg_is_daa ? i_daa_low : (~reg_is_i2c | ~reg_tx[7]);
    assign w_data_val = ~reg_is_daa & ~reg_is_i2c & reg_tx[7];

    // The falling edge that starts the acknowledge of the address
    assign w_ans_now = w_run & w_in_addr & reg_cnt_last;

    // Wanted SDA after the next falling edge. The value is 0 whenever the target does not drive.
    // The
    // acknowledge and the bit of an HDR mode are added at the flops, because they come late (depth)
    always_comb begin : p_com_fall
      w_frm_req  = 1'b0;
      w_frm_val = 1'b0;
      casez ({w_run, reg_fsm_tsdr_current_state})
        {1'b0, 3'b???}: begin
          w_frm_req = w_req_join & ~w_req_byte[7];
        end
        {1'b1, ENUM_ST_TSDR_ADDR}: begin
          w_frm_req = ~reg_cnt_last & w_req_won & ~w_req_nxt;
        end
        {1'b1, ENUM_ST_TSDR_ACK}: begin
          w_frm_req  = w_ack_rd & w_data_oe;
          w_frm_val = w_ack_rd & w_data_val;
        end
        {1'b1, ENUM_ST_TSDR_WR}: begin
          // Acknowledge of a byte on an I2C bus
          w_frm_req = reg_is_i2c & reg_cnt_last;
        end
        {1'b1, ENUM_ST_TSDR_RD}: begin
          // The ninth bit is the end-of-data bit, or the acknowledge of an I2C controller
          w_frm_req  = (reg_cnt_last & ~reg_is_daa) ? ~reg_is_i2c : (w_data_oe & ~(w_byte_last & w_tx_end));
          w_frm_val = (reg_cnt_last & ~reg_is_daa) ? (~reg_is_i2c & w_more)
                                                  : (w_data_val & ~(w_byte_last & w_tx_end));
        end
        default: begin
          w_frm_req = 1'b0;
        end
      endcase
    end

    // HDR modes: the enable of u_tgt_hdr is 0 when o_hdr_active is 0
    assign w_hdr_now  = w_run & w_in_hdr;
    assign w_fall_req = w_hdr_now ? i_hdr_oe[1] : w_frm_req;
    assign w_fall_val = w_hdr_now ? (w_hdr_run & i_hdr_sda_pair[1]) : w_frm_val;

    // Falling edge flops. While the start request holds SDA low, the enable flop does not move: a 0
    // needs no change, and the first 1 ends the request with its own toggle (PAD-04, CDC-009).
    assign w_pair_on = i_start_toggle ^ reg_start_clr;

    // Enable after the falling edge, with the acknowledge
    assign w_fall_oe = w_ans_now ? w_accept : w_fall_req;

    // Level and enable on the pad now
    assign w_oe_now  = reg_oe_fall ^ reg_oe_rise;
    assign w_val_now = reg_val_fall ^ reg_val_rise;

    // Next value flop. The edge that clears the enable keeps the value (REQ-IF-004). Each source
    // has
    // its own result, and the kind of the falling edge selects one of them at the end (depth)
    always_comb begin : p_com_val_fall
      w_val_fall_nxt = reg_val_fall;
      case ({w_hdr_now, w_ans_now})
        2'b10:   w_val_fall_nxt = (w_oe_now & ~i_hdr_oe[1]) ? reg_val_fall
                                : ((w_hdr_run & i_hdr_sda_pair[1]) ^ reg_val_rise);
        2'b01:   w_val_fall_nxt = (w_oe_now & ~w_accept) ? reg_val_fall : reg_val_rise;
        default: w_val_fall_nxt = (w_oe_now & ~w_frm_req) ? reg_val_fall : (w_frm_val ^ reg_val_rise);
      endcase
    end

    // Value, enable and the toggle that ends the start request
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_out_fall
      if (!i_rst_n_scl) begin
        reg_oe_fall   <= 1'b0;
        reg_val_fall  <= 1'b0;
        reg_start_clr <= 1'b0;
        reg_one_fall  <= 1'b1;
      end else begin
        reg_oe_fall   <= w_pair_on ? reg_oe_fall : (w_fall_oe ^ reg_oe_rise);
        reg_val_fall  <= w_val_fall_nxt;
        reg_start_clr <= (w_pair_on & ~w_fall_oe) ? i_start_toggle : reg_start_clr;
        // The XOR of the pair is 0 when a transmission starts with a 1: the enable has no value
        // change to wait for
        reg_one_fall  <= ~(w_fall_val & ~w_oe_now) ^ reg_one_rise;
      end
    end

    // Wanted SDA after the next rising edge. Released: acknowledge of an I3C write, end-of-data
    // bit.
    // Taken over: the low level of the controller that accepted an interrupt with a payload.
    // A value that was kept for the end of an enable returns to 0 while the target does not drive.
    always_comb begin : p_com_rise
      w_rise_oe  = w_oe_now;
      w_rise_val = w_val_now & w_oe_now;
      case (reg_fsm_tsdr_current_state)
        ENUM_ST_TSDR_ACK: begin
          w_rise_oe = reg_is_req ? (w_req_pay & ~i_sda_pin)
                                 : (w_oe_now & (reg_rnw | reg_is_i2c));
        end
        ENUM_ST_TSDR_RD: begin
          w_rise_oe = w_oe_now & (reg_is_daa | ~reg_cnt_ninth);
        end
        ENUM_ST_TSDR_HDR: begin
          w_rise_oe  = w_hdr_run & i_hdr_oe[0];
          w_rise_val = (w_oe_now & ~(w_hdr_run & i_hdr_oe[0])) ? w_val_now : (w_hdr_run & i_hdr_sda_pair[0]);
        end
        default: begin
          w_rise_oe = w_oe_now;
        end
      endcase
    end

    // Rising edge flops. The value stays 1 when the enable ends after an end-of-data bit of 1. The
    // wait flag then holds the next enable in the pad stage until the pad value is right (REQ-
    // IF-004).
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_out_rise
      if (!i_rst_n_scl) begin
        reg_oe_rise  <= 1'b0;
        reg_val_rise <= 1'b0;
        reg_oe_wait  <= 1'b0;
        reg_one_rise <= 1'b0;
      end else begin
        reg_oe_rise  <= w_rise_oe ^ reg_oe_fall;
        reg_val_rise <= w_rise_val ^ reg_val_fall;
        reg_oe_wait  <= w_oe_now & ~w_rise_oe & w_val_now;
        // The release of SDA ends the first bit mark. The wait gate is then closed before the next
        // falling edge, also when only one half period was driven (HDR-BT control byte)
        reg_one_rise <= (w_oe_now & ~w_rise_oe) ? ~reg_one_fall : reg_one_rise;
      end
    end

    // Pad request
    assign o_tgt_sda     = {reg_val_fall, reg_val_rise};
    assign o_tgt_sda_oe  = {reg_oe_fall, reg_oe_rise};
    assign o_tgt_oe_wait = reg_oe_wait;
    assign o_tgt_one_n   = {reg_one_fall, reg_one_rise};
    assign o_tgt_flt_dis = reg_flt_dis;
    assign o_start_set   = i_start_toggle;
    assign o_start_clr   = reg_start_clr;

    // --------------------------------------------------------------------------------------------
    // Command code engine
    // --------------------------------------------------------------------------------------------

    // Bytes, headers and bus events
    assign o_ccc_valid    = w_run_sdr & w_in_wr & reg_is_ccc & w_byte_last & ~w_par_now;
    assign o_ccc_byte     = reg_sh;
    assign o_ccc_start    = w_run_sdr & w_bit_last & ~w_req_won;
    assign o_ccc_hdr      = {w_rnw, reg_own, reg_hit_7e};
    assign o_ccc_dyn_hit  = reg_hit_dyn;
    assign o_ccc_sa_hit   = reg_hit_sa;
    assign o_ccc_grp_hit  = reg_hit_grp;
    assign o_ccc_rstart   = w_start_go;
    assign o_ccc_fresh    = w_fresh;
    assign o_ccc_stop     = w_stop_go;
    assign o_ccc_hdr_on   = w_in_hdr & ~w_exit_seen;
    assign o_ccc_tx_pop   = w_run_sdr & ((w_bit_last & ~w_req_won & i_ccc_ack & w_rnw & ~reg_hit_7e)
                                         | (w_nxt_byte & reg_is_ccc & ~reg_is_req));

    // End of the reply, errors, reset pattern and steps of the assignment
    assign o_ccc_tx_end   = w_run_sdr & w_in_rd & reg_is_ccc & w_byte_last & reg_end_last;
    assign o_ccc_err      = w_run_sdr & w_in_wr & w_byte_last & w_par_now;
    assign o_ccc_rst_patt = w_rst_seen;
    assign o_daa_step     = w_run_sdr & reg_is_daa & (w_in_ack | w_in_rd);

    // --------------------------------------------------------------------------------------------
    // HDR engine
    // --------------------------------------------------------------------------------------------

    // The engine runs until the exit pattern is seen. An entry that it made at the last SCL falling
    // edge before the pattern is written by the SCL rising edge that ends the pattern, so the push
    // uses the mode without the exit.
    // The mode register is 0 outside the HDR state, so exactly one of its bits is 1 in DDR and BT.
    assign w_hdr_on = ^reg_mode;

    // Mode, restart, pin, and the answers about the received address
    assign w_hdr_run      = w_hdr_on & ~w_exit_seen;
    assign o_hdr_active   = w_hdr_run;
    assign o_hdr_mode_sel = reg_mode[1];
    assign o_hdr_restart  = reg_hdr_restart;
    assign o_hdr_sda_in   = i_sda_pin;
    assign o_hdr_tx_byte  = i_tx_byte;
    assign o_hdr_tx_empty = i_tx_empty;
    assign o_hdr_match    = ~i_cfg_nack_priv & (reg_own | (reg_grp & ~reg_hdr_rnw));
    assign o_hdr_rd_ok    = reg_own & reg_vt_ok;

    // Direction of the header that the match flags belong to
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_hdr_rnw
      if (!i_rst_n_scl)
        reg_hdr_rnw <= 1'b0;
      else
        reg_hdr_rnw <= i_hdr_rnw;
    end

    // The first header byte of a message becomes the message start
    assign w_hdr_head = i_hdr_rx_push & (i_hdr_rx_byte[9:8] == 2'b01) & reg_hdr_first;

    // Waiting for that byte
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_hdr_first
      if (!i_rst_n_scl)
        reg_hdr_first <= 1'b1;
      else
        reg_hdr_first <= ~w_in_hdr | reg_hdr_restart
                         | (i_hdr_rx_push ? i_hdr_rx_byte[9] : reg_hdr_first);
    end

    // --------------------------------------------------------------------------------------------
    // Receive crossing
    // --------------------------------------------------------------------------------------------

    // Message type: SDR and I2C from the header, HDR from its mode and direction. Bit 0 of the
    // first
    // HDR header byte is the direction.
    always_comb begin : p_com_type
      w_msg_type = ENUM_MSG_PRIV_WR;
      casez ({i_ccc_sw, reg_is_i2c, reg_is_grp, reg_rnw})
        4'b1???: w_msg_type = ENUM_MSG_CCC;
        4'b01?0: w_msg_type = ENUM_MSG_I2C_WR;
        4'b01?1: w_msg_type = ENUM_MSG_I2C_RD;
        4'b001?: w_msg_type = ENUM_MSG_GRP_WR;
        4'b0001: w_msg_type = ENUM_MSG_PRIV_RD;
        default: w_msg_type = ENUM_MSG_PRIV_WR;
      endcase
    end

    // Type of an HDR message
    always_comb begin : p_com_hdr_type
      w_hdr_type = ENUM_MSG_DDR_WR;
      case ({reg_mode == ENUM_MODE_BT, i_hdr_rx_byte[0]})
        2'b01:   w_hdr_type = ENUM_MSG_DDR_RD;
        2'b10:   w_hdr_type = ENUM_MSG_BT_WR;
        2'b11:   w_hdr_type = ENUM_MSG_BT_RD;
        default: w_hdr_type = ENUM_MSG_DDR_WR;
      endcase
    end

    // Result of a request at the acknowledge bit, or at the end of the payload
    assign w_req_res = w_in_addr ? ENUM_RES_LOST
                                 : (w_in_rd ? ENUM_RES_DONE
                                              : (i_sda_pin ? ENUM_RES_NACK
                                                           : (w_req_pay ? ENUM_RES_ACKED : ENUM_RES_DONE)));

    // Entry that the next rising edge writes
    always_comb begin : p_com_push
      o_rx_push = 1'b0;
      w_rx_tag  = ENUM_TAG_DATA;
      w_rx_data = reg_sh;
      case (reg_fsm_tsdr_current_state)
        ENUM_ST_TSDR_ADDR: begin
          // The request lost the header, at the latest in its last bit
          o_rx_push = reg_cnt_last & reg_req_run & (reg_req_lost | (w_req_byte[0] & ~i_sda_pin));
          w_rx_tag  = ENUM_TAG_REQ;
          w_rx_data = w_req_res;
        end
        ENUM_ST_TSDR_ACK: begin
          // Start of a private message, or the answer to a request
          o_rx_push = reg_is_req | reg_is_priv;
          w_rx_tag  = reg_is_req ? ENUM_TAG_REQ : ENUM_TAG_OPEN;
          w_rx_data = reg_is_req ? w_req_res : {2'b00, reg_vt, w_msg_type};
        end
        ENUM_ST_TSDR_WR: begin
          // Ninth bit: the byte, or the end of the message after wrong parity (TE2). A command with
          // data for software opens its message with the first two bits of its first data byte.
          o_rx_push = reg_cnt_ninth ? (reg_is_priv | i_ccc_sw)
                                  : (i_ccc_sw & ~reg_sw_open & (reg_cnt[3:1] == 3'd0));
          w_rx_tag  = reg_cnt_ninth ? ((((i_sda_pin ^ i_inj_par) == (^reg_sh)) & ~reg_is_i2c) ? ENUM_TAG_END : ENUM_TAG_DATA)
                                  : (reg_cnt[0] ? ENUM_TAG_CMD : ENUM_TAG_OPEN);
          w_rx_data = reg_cnt_ninth ? ((((i_sda_pin ^ i_inj_par) == (^reg_sh)) & ~reg_is_i2c) ? 8'b0000_0010 : reg_sh)
                                  : (reg_cnt[0] ? i_ccc_code : {4'd0, w_msg_type});
        end
        ENUM_ST_TSDR_RD: begin
          // Ninth bit: end of the payload of a request or of a read. An I2C controller ends the
          // read with its acknowledge bit; the byte that is already loaded is then not sent.
          o_rx_push = w_byte_last & ((reg_is_req & reg_end_last)
                                     | (reg_is_priv & (reg_end_last | reg_end_unf | (reg_is_i2c & i_sda_pin))));
          w_rx_tag  = reg_is_req ? ENUM_TAG_REQ : ENUM_TAG_END;
          w_rx_data = reg_is_req ? w_req_res
                                 : {3'b100, ~(reg_end_last | reg_end_unf),
                                    reg_is_i2c & i_sda_pin & ~reg_end_last,
                                    (reg_end_unf & ~(reg_is_i2c & i_sda_pin))
                                    | (reg_is_i2c & reg_end_last & ~i_sda_pin), 2'b00};
        end
        ENUM_ST_TSDR_HDR: begin
          // Marks of u_tgt_hdr: 0 data, 1 header, 2 end
          o_rx_push = w_hdr_on & i_hdr_rx_push;
          case (i_hdr_rx_byte[9:8])
            2'b01:   w_rx_tag = w_hdr_head ? ENUM_TAG_OPEN : ENUM_TAG_CMD;
            2'b10:   w_rx_tag = ENUM_TAG_END;
            2'b11:   w_rx_tag = i_hdr_rx_byte[10] ? ENUM_TAG_LERR : ENUM_TAG_LAST;
            default: w_rx_tag = ENUM_TAG_DATA;
          endcase
          w_rx_data = w_hdr_head ? {2'b00, reg_vt, w_hdr_type} : i_hdr_rx_byte[7:0];
        end
        default: begin
          o_rx_push = 1'b0;
        end
      endcase
    end

    // Entry with its tag
    assign o_rx_byte = {w_rx_tag, w_rx_data};

    // Transmit crossing. The read pointer jumps to the start point in every header and at every HDR
    // restart, so bytes that a message left over are skipped (CDC-004).
    assign w_sdr_pop = w_run_sdr & ~i_tx_empty
                       & ((w_bit_last & ~w_req_won & ~i_ccc_ack & w_rnw & reg_priv_rd)
                          | (w_nxt_byte & ~reg_is_req & ~reg_is_ccc));

    // Pop of the SDR frame or of u_tgt_hdr
    assign o_tx_pop  = w_sdr_pop | (w_hdr_run & i_hdr_tx_pop);
    assign o_tx_load = (w_in_addr & (reg_cnt == LPARA_CNT_LOAD[3:0])) | reg_hdr_restart;

    // State and events for the core
    assign o_tgt_hdr_mode = reg_mode;
    assign o_tgt_busy     = reg_busy;
    assign o_event_toggle = {reg_rstr_tgl, i_ccc_event, reg_cmd_err_tgl, reg_exit_tgl, reg_rst_tgl,
                             reg_stop_tgl, reg_start_tgl};

    // The checksum result also arrives with the end mark of the message
    assign w_unused = &{1'b0, i_hdr_crc_err};
  end else begin : gen_no_tgt
    // Without the target role the outputs keep the idle value
    assign o_rx_push      = 1'b0;
    assign o_rx_byte      = 12'h0;
    assign o_tx_pop       = 1'b0;
    assign o_tx_load      = 1'b0;
    assign o_event_toggle = 12'h0;
    assign o_tgt_hdr_mode = 2'h0;
    assign o_tgt_busy     = 1'b0;
    assign o_tgt_sda      = 2'h0;
    assign o_tgt_sda_oe   = 2'h0;
    assign o_tgt_oe_wait  = 1'b0;
    assign o_tgt_one_n    = 2'b10;
    assign o_tgt_flt_dis  = 1'b0;
    assign o_start_set    = 1'b0;
    assign o_start_clr    = 1'b0;
    assign o_ccc_valid    = 1'b0;
    assign o_ccc_byte     = 8'h0;
    assign o_ccc_start    = 1'b0;
    assign o_ccc_hdr      = 3'h0;
    assign o_ccc_dyn_hit  = 4'h0;
    assign o_ccc_sa_hit   = 4'h0;
    assign o_ccc_grp_hit  = 16'h0;
    assign o_ccc_rstart   = 1'b0;
    assign o_ccc_fresh    = 1'b0;
    assign o_ccc_stop     = 1'b0;
    assign o_ccc_hdr_on   = 1'b0;
    assign o_ccc_tx_pop   = 1'b0;
    assign o_ccc_tx_end   = 1'b0;
    assign o_ccc_err      = 1'b0;
    assign o_ccc_rst_patt = 1'b0;
    assign o_daa_step     = 1'b0;
    assign o_hdr_active   = 1'b0;
    assign o_hdr_mode_sel = 1'b0;
    assign o_hdr_tx_byte  = 9'h0;
    assign o_hdr_tx_empty = 1'b0;
    assign o_hdr_sda_in   = 1'b0;
    assign o_hdr_restart  = 1'b0;
    assign o_hdr_match    = 1'b0;
    assign o_hdr_rd_ok    = 1'b0;
  end

endmodule
