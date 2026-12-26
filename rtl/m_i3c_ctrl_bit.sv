/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Bit engine of the I3C controller: makes the SCL waveform, START, STOP, the SDA
 *                change points and the patterns, handles stretching and arbitration on an I2C bus,
 *                and owns the controller role.
 *                Bit operations (i_bit_op): 0 START, 1 bit, 2 STOP, 3 pattern, 4 open a frame
 *                without a START (bus recovery).
 *                Modes (i_bit_mode): 0 open drain, 1 push-pull, 2 receive. A START or STOP in
 *                receive mode releases a high SDA to the pull-up (bus recovery).
 *                Data (i_bit_data): bit 0 is the value; in open drain bit 1 takes SDA over when
 *                a 0 is sampled; in receive bit 0 takes over a 0 and bit 1 turns a sampled 1 into
 *                a repeated START; 10 is a recovery pulse: pull-up on, a 0 is taken over and a 1
 *                becomes a START in the same SCL high phase.
 *                For a pattern: 0 HDR restart, 1 HDR exit, 2 target reset.
 *                Timing (i_bit_timing): 0 open drain, 1 to 5 SDR0 to SDR4, 6 Fm, 7 Fm+, 8 Sm.
 *                DP-001: 1 us tick and long counters. DP-002: registered end flag of a phase.
 *                DEC-018: a phase counter counts up, because the low time belongs to an operation
 *                that is requested only after SCL has fallen. A time below 3 cycles acts as 3.
 */
`timescale 1ns/1ps

module m_i3c_ctrl_bit #(
  // Parameter Description: 1 builds the controller role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_CTRL = 32'd1,
  // Parameter Description: 1 builds the states of the controller role handoff.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  localparam logic [31:0] LPARA_BUS_I2C     = 32'd0,
  localparam logic [31:0] LPARA_TM_OD       = 32'd0,
  localparam logic [31:0] LPARA_TM_SDR0      = 32'd1,
  localparam logic [31:0] LPARA_TM_SDR1      = 32'd2,
  localparam logic [31:0] LPARA_TM_SDR2      = 32'd3,
  localparam logic [31:0] LPARA_TM_SDR3      = 32'd4,
  localparam logic [31:0] LPARA_TM_SDR4      = 32'd5,
  localparam logic [31:0] LPARA_TM_FM        = 32'd6,
  localparam logic [31:0] LPARA_TM_FMP       = 32'd7,
  localparam logic [31:0] LPARA_TM_SM        = 32'd8,
  localparam logic [31:0] LPARA_CNT_LONG    = 32'd1,
  localparam logic [31:0] LPARA_CNT_START   = 32'd2,
  localparam logic [31:0] LPARA_PATT_EXIT   = 32'd1,
  localparam logic [31:0] LPARA_PATT_RST    = 32'd2,
  localparam logic [31:0] LPARA_EDGE_RSTRT  = 32'd4,
  localparam logic [31:0] LPARA_EDGE_EXIT   = 32'd7,
  localparam logic [31:0] LPARA_EDGE_RST    = 32'd14,
  localparam logic [31:0] LPARA_DRV_I3C     = 32'd2
) (
  // Clock and reset
  input  wire         i_clk_core,
  input  wire         i_rst_n_core,
  input  wire         i_soft_rst,

  // Bit requests of the command engine
  input  wire         i_bit_valid,
  input  wire  [2:0]  i_bit_op,
  input  wire  [1:0]  i_bit_data,
  input  wire  [1:0]  i_bit_mode,
  input  wire  [3:0]  i_bit_timing,
  output logic        o_bit_ready,
  output logic        o_bit_done,
  output logic        o_bit_rdata,
  output logic        o_bit_arb_lost,
  output logic [3:0]  o_bus_state,

  // Role: bit 0 = accept the role at the next STOP, bit 1 = give the role at the next STOP
  input  wire  [1:0]  i_role_op,
  output logic [2:0]  o_role_state,
  output logic        o_role_ce3,

  // Bit pairs of the HDR engine
  input  wire         i_pair_valid,
  input  wire         i_pair_patt,
  input  wire  [1:0]  i_pair_data,
  input  wire  [1:0]  i_pair_oe,
  input  wire         i_pair_pu,
  output logic        o_pair_ready,
  output logic        o_pair_done,
  output logic [1:0]  o_pair_rdata,

  // Pad request, vectors are {SDA, SCL}
  output logic        o_ctrl_scl,
  output logic        o_ctrl_scl_oe,
  output logic        o_ctrl_sda,
  output logic        o_ctrl_sda_oe,
  output logic [1:0]  o_ctrl_pu_en,
  output logic [1:0]  o_ctrl_hk_en,
  output logic [1:0]  o_drv_sel,
  output logic        o_role_sel,

  // Synchronized lines
  input  wire         i_scl_sync,
  input  wire         i_sda_sync,

  // Settings: role, bus and pad
  input  wire         i_cfg_bus_en,
  input  wire  [1:0]  i_cfg_sc_en,
  input  wire  [1:0]  i_cfg_bus_type,
  input  wire  [1:0]  i_cfg_slow_hdr,
  input  wire         i_cfg_fmp_drv,
  input  wire         i_cfg_idle_pu_off,

  // Settings: phase times in core cycles
  input  wire  [11:0] i_cfg_od_high,
  input  wire  [11:0] i_cfg_od_low,
  input  wire  [11:0] i_cfg_pp_high,
  input  wire  [11:0] i_cfg_pp_low,
  input  wire  [11:0] i_cfg_sdr1_low,
  input  wire  [11:0] i_cfg_sdr2_low,
  input  wire  [11:0] i_cfg_sdr3_low,
  input  wire  [11:0] i_cfg_sdr4_low,
  input  wire  [11:0] i_cfg_fm_high,
  input  wire  [11:0] i_cfg_fm_low,
  input  wire  [11:0] i_cfg_fmp_high,
  input  wire  [11:0] i_cfg_fmp_low,
  input  wire  [11:0] i_cfg_sm_high,
  input  wire  [11:0] i_cfg_sm_low,
  input  wire  [7:0]  i_cfg_cbp,
  input  wire  [7:0]  i_cfg_cas,
  input  wire  [11:0] i_cfg_i2c_hold,
  input  wire  [7:0]  i_cfg_smp_dly,
  input  wire  [7:0]  i_cfg_pp_hold,

  // Settings: long times
  input  wire  [15:0] i_cfg_free,
  input  wire  [9:0]  i_cfg_tick,
  input  wire  [15:0] i_cfg_str_limit,
  input  wire  [15:0] i_cfg_lock,
  input  wire  [15:0] i_cfg_ovl,
  input  wire  [15:0] i_cfg_test_wait,

  // 1 us tick for the stall timer of the command engine
  output logic        o_tick
);

  // The module is built only with the controller role
  if (PARA_EN_CTRL != 32'd0) begin : gen_ctrl
    // Encodings
    typedef enum logic [2:0] {
      ENUM_ST_BIT_IDLE  = 3'd0,
      ENUM_ST_BIT_START = 3'd1,
      ENUM_ST_BIT_LOW   = 3'd2,
      ENUM_ST_BIT_HIGH  = 3'd3,
      ENUM_ST_BIT_PATT  = 3'd4,
      ENUM_ST_BIT_STOP  = 3'd5,
      ENUM_ST_BIT_FREE  = 3'd6
    } fsm_bit_type_def;

    typedef enum logic [2:0] {
      ENUM_ST_ROLE_OFF    = 3'd0,
      ENUM_ST_ROLE_STBY   = 3'd1,
      ENUM_ST_ROLE_LOCK   = 3'd2,
      ENUM_ST_ROLE_ACTIVE = 3'd3,
      ENUM_ST_ROLE_OVLP   = 3'd4,
      ENUM_ST_ROLE_WATCH  = 3'd5,
      ENUM_ST_ROLE_TEST   = 3'd6
    } fsm_role_type_def;

    typedef enum logic [2:0] {
      ENUM_OP_START = 3'd0,
      ENUM_OP_BIT   = 3'd1,
      ENUM_OP_STOP  = 3'd2,
      ENUM_OP_PATT  = 3'd3,
      ENUM_OP_OPEN  = 3'd4,
      ENUM_OP_PAIR  = 3'd5
    } op_type_def;

    typedef enum logic [1:0] {
      ENUM_MODE_OD = 2'd0,
      ENUM_MODE_PP = 2'd1,
      ENUM_MODE_RX = 2'd2
    } mode_type_def;

    // State registers
    fsm_bit_type_def  reg_fsm_bit_current_state;
    fsm_bit_type_def  w_fsm_bit_nxt_state;
    fsm_role_type_def reg_fsm_role_current_state;
    fsm_role_type_def w_fsm_role_nxt_state;

    // Bus type and line sampler
    logic        w_i2c;
    logic        w_i2c_time;
    logic        reg_scl_dly;
    logic        reg_sda_dly;
    logic        w_start_seen;
    logic        w_stop_seen;
    logic        reg_scl_was_high;
    logic        w_scl_cut;
    logic        reg_sda_high;
    logic        w_sda_smp;
    logic        reg_other_busy;
    logic        w_arb_lost;
    logic        w_take_over;

    // Operation registers
    op_type_def  reg_op;
    op_type_def  w_op_in;
    logic [1:0]  reg_data;
    mode_type_def reg_mode;
    logic [1:0]  reg_oe;
    logic [3:0]  reg_timing;
    logic [3:0]  w_timing_in;
    logic        reg_op_vld;
    logic [1:0]  reg_op_age;
    logic        w_op_end;
    logic        w_take;
    logic        w_take_cmd;
    logic        w_take_pair;
    logic        w_rdy_cmd;
    logic        w_rdy_low;
    logic        w_rdy_idle;
    logic        w_rdy_patt;
    logic        reg_patt_high;
    logic        reg_patt_rst;
    logic        reg_rdy_sr;

    // Slow header
    logic        reg_slow_first;
    logic        reg_slow_now;
    logic        w_slow_start;
    logic        w_slow_end;

    // Phase timer
    logic [11:0] w_low_sel;
    logic [11:0] w_high_sel;
    logic [11:0] reg_low_time;
    logic [11:0] reg_high_time;
    logic [11:0] w_phase_time;
    logic [11:0] reg_phase_tgt;
    logic [11:0] w_hold_time;
    logic [11:0] reg_cnt;
    logic        w_cnt_rst;
    logic        w_cnt_run;
    logic        reg_tmr_flag;
    logic        w_tmr_zero;
    logic        reg_hold_flag;
    logic        w_hold_ok;
    logic        reg_late;
    logic        w_sda_upd;
    logic        reg_upd_done;
    logic        reg_half_done;
    logic        w_half_upd;
    logic        w_high_end;
    logic        w_phase_new;
    logic        w_abort;

    // Pattern
    logic [3:0]  w_edge_num;
    logic [3:0]  reg_edge;
    logic        w_edge_last;
    logic        w_edge_step;

    // Sample and results
    logic        w_smp_first;
    logic        w_smp_second;
    logic        w_smp_start;
    logic        reg_smp_pend;
    logic        reg_smp_idx;
    logic [7:0]  reg_smp_cnt;
    logic        w_smp_now;
    logic [1:0]  reg_rdata;
    logic        reg_bit_done;
    logic        reg_pair_done;
    logic        w_done_other;
    logic        reg_arb_lost;
    logic        reg_src_pair;
    logic        reg_pair_pu;

    // Long timers
    logic [9:0]  reg_pre;
    logic        w_pre_end;
    logic        reg_tick;
    logic [15:0] reg_long_cnt;
    logic        reg_long_flag;
    logic        w_long_rst;
    logic        w_long_inc;
    logic [15:0] w_long_time;
    logic        w_str_wait;
    logic        w_str_to;
    logic        reg_str_to;
    logic [15:0] reg_role_cnt;
    logic        reg_role_flag;
    logic        w_role_new;
    logic        w_role_inc;
    logic [15:0] w_role_time;

    // Role and outputs
    logic        w_stby_on;
    logic        w_stby_start;
    logic        w_role_en;
    logic        w_role_run;
    logic        w_role_ctrl;
    logic        w_role_stop;
    logic [3:0]  reg_sel_dly;
    logic        w_sel_ok;
    logic        reg_accept;
    logic        reg_taken;
    logic        reg_give;
    logic        w_frame_busy;
    logic        reg_tgt_low;
    logic        w_bus_free;
    logic        w_lines_high;
    logic        w_tgt_req;
    logic        reg_scl;
    logic        reg_sda;
    logic        reg_sda_oe;
    logic        reg_rel_1;
    logic        reg_rel_0;
    logic        w_rel_now;
    logic        w_high_pu;
    logic        reg_sda_pu;
    logic        w_sda_nxt;
    logic        w_sda_oe_nxt;
    logic        w_sda_pu_nxt;
    logic        w_upd_val;
    logic        w_upd_oe;
    logic        w_upd_pu;
    logic        reg_ce3;
    logic        reg_out_scl;
    logic        reg_out_scl_oe;
    logic        reg_out_sda;
    logic        reg_out_sda_oe;
    logic [1:0]  reg_out_pu;
    logic [1:0]  reg_out_hk;
    logic [1:0]  reg_drv_sel;
    logic        reg_role_sel;

    // A pure I2C bus uses open drain only
    assign w_i2c = (i_cfg_bus_type == LPARA_BUS_I2C[1:0]);

    // --------------------------------------------------------------------------------------------
    // Line sampler
    // --------------------------------------------------------------------------------------------
    // Last levels for the edge detection
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_line
      if (!i_rst_n_core) begin
        reg_scl_dly <= 1'b1;
        reg_sda_dly <= 1'b1;
      end else begin
        reg_scl_dly <= i_scl_sync;
        reg_sda_dly <= i_sda_sync;
      end
    end

    // START and STOP on the lines
    assign w_start_seen = i_scl_sync & reg_scl_dly & reg_sda_dly & ~i_sda_sync;
    assign w_stop_seen  = i_scl_sync & reg_scl_dly & ~reg_sda_dly & i_sda_sync;

    // SCL was seen high in this high phase, and SDA at that time
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_high
      if (!i_rst_n_core) begin
        reg_scl_was_high <= 1'b0;
        reg_sda_high     <= 1'b1;
      end else begin
        reg_scl_was_high <= (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH)
                          & (reg_scl_was_high | i_scl_sync);
        reg_sda_high     <= i_scl_sync ? i_sda_sync : reg_sda_high;
      end
    end

    // On an I2C bus another controller may end the high time early (SCL synchronization)
    assign w_scl_cut = w_i2c & reg_scl_was_high & ~i_scl_sync;

    // Sample source: on an I2C bus the last SDA level that was seen with SCL high
    assign w_sda_smp = w_i2c ? reg_sda_high : i_sda_sync;

    // Arbitration is lost when a sent 1 is sampled as 0 on an I2C bus; an ack bit is not compared
    assign w_arb_lost = w_i2c & w_phase_new
                      & (reg_op == ENUM_OP_BIT) & (reg_mode == ENUM_MODE_OD) & (reg_data == 2'b01)
                      & ~w_sda_smp;

    // Takeover of a sampled 0 while SCL is high, so that the target can release SDA (PAD-07). An
    // acknowledge of the controller itself (data 2'b10) is no takeover: it ends when SCL falls
    assign w_take_over = ~w_i2c & (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH)
                       & (reg_op == ENUM_OP_BIT) & reg_scl_was_high & ~i_sda_sync
                       & (((reg_mode == ENUM_MODE_OD) & (&reg_data))
                        | ((reg_mode == ENUM_MODE_RX) & (|reg_data)));

    // Another I2C controller owns the bus from its START, or a lost arbitration, to its STOP
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_other
      if (!i_rst_n_core)
        reg_other_busy <= 1'b0;
      else
        reg_other_busy <= w_role_run & w_i2c & ~w_stop_seen
                        & (reg_other_busy | w_arb_lost
                         | (w_start_seen & ((reg_fsm_bit_current_state == ENUM_ST_BIT_IDLE)
                                          | (reg_fsm_bit_current_state == ENUM_ST_BIT_FREE))));
    end

    // --------------------------------------------------------------------------------------------
    // Requests: one operation is kept until its phase has ended
    // --------------------------------------------------------------------------------------------
    // The bus is free: lines high for the free time and no other controller
    assign w_lines_high = i_scl_sync & i_sda_sync;
    assign w_bus_free   = w_role_run & reg_long_flag & i_scl_sync & ~reg_other_busy
                        & (i_sda_sync | ~w_i2c);

    // In a frame a request is taken while SCL is low, after the last sample is complete
    assign w_rdy_low = (reg_fsm_bit_current_state == ENUM_ST_BIT_LOW) & ~reg_op_vld & ~reg_smp_pend;

    // After a pattern the next request is taken while SCL is high
    assign w_rdy_patt = (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH) & reg_patt_high & ~reg_op_vld;

    // After a target reset pattern the STOP is taken in the repeated START, because SCL stays high
    // until the STOP (WF-016). Only the command engine sends this STOP, so the ready of the HDR
    // engine does not need this flag (depth)
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rdy_sr
      if (!i_rst_n_core)
        reg_rdy_sr <= 1'b0;
      else
        reg_rdy_sr <= (reg_fsm_bit_current_state == ENUM_ST_BIT_START) & reg_patt_rst & ~reg_op_vld
                    & w_role_run & ~i_soft_rst;
    end

    // On a free bus only a START or the open operation is taken
    always_comb begin : p_com_rdy_idle
      w_rdy_idle = 1'b0;
      case (reg_fsm_bit_current_state)
        ENUM_ST_BIT_IDLE: w_rdy_idle = ((i_bit_op == ENUM_OP_START) & w_bus_free)
                                     | ((i_bit_op == ENUM_OP_OPEN) & w_role_run & reg_long_flag);
        ENUM_ST_BIT_FREE: w_rdy_idle = (i_bit_op == ENUM_OP_OPEN) & w_role_run & reg_long_flag;
        default:          w_rdy_idle = 1'b0;
      endcase
    end

    // The command engine and the HDR engine never ask at the same time
    assign w_rdy_cmd   = w_rdy_low | w_rdy_patt | w_rdy_idle | (reg_rdy_sr & ~reg_op_vld);
    assign w_take_cmd  = i_bit_valid & w_rdy_cmd;
    assign w_take_pair = i_pair_valid & ~i_bit_valid & (w_rdy_low | w_rdy_patt);
    assign w_take      = w_take_cmd | w_take_pair;

    // Operation code of the taken request
    always_comb begin : p_com_op_in
      w_op_in = ENUM_OP_BIT;
      case ({w_take_pair, i_pair_patt})
        2'b10:   w_op_in = ENUM_OP_PAIR;
        2'b11:   w_op_in = ENUM_OP_PATT;
        default: w_op_in = op_type_def'(i_bit_op);
      endcase
    end

    // An open drain bit of a slow header uses Fm or Fm+ times (REQ-FUNC-010)
    assign w_timing_in = (reg_slow_now | w_slow_start) & (i_bit_timing == LPARA_TM_OD[3:0])
                       ? (i_cfg_slow_hdr[0] ? LPARA_TM_FM[3:0] : LPARA_TM_FMP[3:0]) : i_bit_timing;

    // Operation registers
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_op
      if (!i_rst_n_core) begin
        reg_op       <= ENUM_OP_START;
        reg_data     <= 2'b00;
        reg_mode     <= ENUM_MODE_OD;
        reg_oe       <= 2'b00;
        reg_timing   <= LPARA_TM_FM[3:0];
        reg_src_pair <= 1'b0;
        reg_pair_pu  <= 1'b0;
      end else if (w_take) begin
        reg_op       <= w_op_in;
        reg_data     <= w_take_pair ? i_pair_data : i_bit_data;
        reg_mode     <= mode_type_def'(i_bit_mode);
        reg_oe       <= i_pair_oe;
        reg_timing   <= w_timing_in;
        reg_src_pair <= w_take_pair;
        reg_pair_pu  <= i_pair_pu;
      end
    end

    // An operation ends with its last phase; the open operation needs no phase
    always_comb begin : p_com_op_end
      w_op_end = 1'b0;
      case (reg_fsm_bit_current_state)
        // The repeated START after a target reset pattern ends without a change of the state
        ENUM_ST_BIT_START: w_op_end = reg_patt_rst ? ((reg_op == ENUM_OP_START) & w_tmr_zero)
                                                   : (w_fsm_bit_nxt_state != ENUM_ST_BIT_START);
        ENUM_ST_BIT_PATT:  w_op_end = (w_fsm_bit_nxt_state != ENUM_ST_BIT_PATT);
        ENUM_ST_BIT_STOP:  w_op_end = (w_fsm_bit_nxt_state != ENUM_ST_BIT_STOP);
        ENUM_ST_BIT_HIGH:  w_op_end = ~reg_patt_high & (reg_fsm_bit_current_state
                                    != w_fsm_bit_nxt_state)
                                    & (w_fsm_bit_nxt_state != ENUM_ST_BIT_START)
                                    & (w_fsm_bit_nxt_state != ENUM_ST_BIT_STOP);
        default:           w_op_end = 1'b0;
      endcase
    end

    // Valid flag, and its age: the selected times are stable three cycles after the request is
    // taken
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_op_vld
      if (!i_rst_n_core) begin
        reg_op_vld <= 1'b0;
        reg_op_age <= 2'b00;
      end else begin
        reg_op_vld <= (reg_op_vld | (w_take & (w_op_in != ENUM_OP_OPEN))) & ~w_op_end & w_role_run
                    & ~i_soft_rst;
        reg_op_age <= w_take ? 2'b00 : {reg_op_age[0], 1'b1};
      end
    end

    // High phase after a pattern: it lasts until the next request
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_patt_high
      if (!i_rst_n_core)
        reg_patt_high <= 1'b0;
      else
        reg_patt_high <= (reg_patt_high | (reg_fsm_bit_current_state == ENUM_ST_BIT_PATT))
                       & (w_fsm_bit_nxt_state == ENUM_ST_BIT_HIGH);
    end

    // Target reset pattern: from the pattern to the end of the repeated START that follows it
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_patt_rst
      if (!i_rst_n_core) begin
        reg_patt_rst <= 1'b0;
      end else begin
        case (reg_fsm_bit_current_state)
          ENUM_ST_BIT_PATT:                    reg_patt_rst <= (reg_data == LPARA_PATT_RST[1:0]);
          ENUM_ST_BIT_HIGH, ENUM_ST_BIT_START: reg_patt_rst <= reg_patt_rst;
          default:                             reg_patt_rst <= 1'b0;
        endcase
      end
    end

    // The slow header starts with a START on a free bus and ends at the next START, STOP or
    // push-pull bit
    assign w_slow_start = w_take_cmd & (i_bit_op == ENUM_OP_START) & w_rdy_idle & ~w_i2c
                        & (reg_slow_first | i_cfg_slow_hdr[1]);
    // End of the slow header
    assign w_slow_end   = w_take & ~w_rdy_idle
                        & ((i_bit_op != ENUM_OP_BIT) | (i_bit_mode == ENUM_MODE_PP) | w_take_pair);

    // Slow header flags; the first header after each enable of the role is slow
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_slow
      if (!i_rst_n_core) begin
        reg_slow_first <= 1'b1;
        reg_slow_now   <= 1'b0;
      end else begin
        reg_slow_first <= (reg_slow_first & ~w_slow_start) | ~w_role_run;
        reg_slow_now   <= (reg_slow_now | w_slow_start) & ~w_slow_end & w_role_run;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Phase timer
    // --------------------------------------------------------------------------------------------
    // Low and high time of the selected speed
    always_comb begin : p_com_time
      w_low_sel  = i_cfg_od_low;
      w_high_sel = i_cfg_od_high;
      case (reg_timing)
        LPARA_TM_SDR0[3:0]: begin
          w_low_sel  = i_cfg_pp_low;
          w_high_sel = i_cfg_pp_high;
        end
        LPARA_TM_SDR1[3:0]: begin
          w_low_sel  = i_cfg_sdr1_low;
          w_high_sel = i_cfg_pp_high;
        end
        LPARA_TM_SDR2[3:0]: begin
          w_low_sel  = i_cfg_sdr2_low;
          w_high_sel = i_cfg_pp_high;
        end
        LPARA_TM_SDR3[3:0]: begin
          w_low_sel  = i_cfg_sdr3_low;
          w_high_sel = i_cfg_pp_high;
        end
        LPARA_TM_SDR4[3:0]: begin
          w_low_sel  = i_cfg_sdr4_low;
          w_high_sel = i_cfg_pp_high;
        end
        LPARA_TM_FM[3:0]: begin
          w_low_sel  = i_cfg_fm_low;
          w_high_sel = i_cfg_fm_high;
        end
        LPARA_TM_FMP[3:0]: begin
          w_low_sel  = i_cfg_fmp_low;
          w_high_sel = i_cfg_fmp_high;
        end
        LPARA_TM_SM[3:0]: begin
          w_low_sel  = i_cfg_sm_low;
          w_high_sel = i_cfg_sm_high;
        end
        default: begin
          w_low_sel  = i_cfg_od_low;
          w_high_sel = i_cfg_od_high;
        end
      endcase
    end

    // I2C times are used on an I2C bus, for an I2C message on a mixed bus and for a slow header
    assign w_i2c_time = w_i2c | (reg_timing >= LPARA_TM_FM[3:0]);

    // Time of the running phase. START, STOP and pattern levels use their own times at I3C speeds;
    // at I2C speeds the high time covers hold and setup, and the low time the repeated START setup
    always_comb begin : p_com_phase
      w_phase_time = reg_high_time;
      case (reg_fsm_bit_current_state)
        ENUM_ST_BIT_START: w_phase_time = w_i2c_time ? reg_high_time : {4'h0, i_cfg_cas};
        ENUM_ST_BIT_LOW:   w_phase_time = reg_low_time;
        ENUM_ST_BIT_PATT:  w_phase_time = {4'h0, i_cfg_cas};
        ENUM_ST_BIT_STOP:  w_phase_time = w_i2c_time ? reg_high_time : {4'h0, i_cfg_cbp};
        ENUM_ST_BIT_HIGH: begin
          case ({w_i2c_time, reg_op})
            {1'b0, ENUM_OP_START}: w_phase_time = {4'h0, i_cfg_cas};
            {1'b0, ENUM_OP_STOP}:  w_phase_time = {4'h0, i_cfg_cbp};
            {1'b1, ENUM_OP_START}: w_phase_time = reg_low_time;
            default:               w_phase_time = reg_high_time;
          endcase
        end
        default:           w_phase_time = reg_high_time;
      endcase
    end

    // Registered times, three stages in all: speed, phase, end flag
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_time
      if (!i_rst_n_core) begin
        reg_low_time  <= 12'h0;
        reg_high_time <= 12'h0;
        reg_phase_tgt <= 12'h0;
      end else begin
        reg_low_time  <= w_low_sel;
        reg_high_time <= w_high_sel;
        reg_phase_tgt <= w_phase_time;
      end
    end

    // Hold time of SDA after an SCL edge
    assign w_hold_time = w_i2c_time ? i_cfg_i2c_hold : {4'h0, i_cfg_pp_hold};

    // A new phase, each pattern level and a late SDA change restart the counter.
    // On an I2C bus the high time runs only while SCL is seen high.
    assign w_cnt_rst = (w_fsm_bit_nxt_state != reg_fsm_bit_current_state) | w_edge_step
                     | (w_sda_upd & reg_late);
    // Counter enable
    assign w_cnt_run = ~w_i2c | (reg_fsm_bit_current_state != ENUM_ST_BIT_HIGH) | i_scl_sync;

    // The counter starts at 2 to cover the register of the end flag. The flag stays 0 in the first
    // cycle of a phase and until the times of a new operation have passed their registers.
    // A START counts one cycle more, because in the pad stage an enable is one clock slower than a
    // value: SDA falls by its enable and SCL falls by its value.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cnt
      if (!i_rst_n_core) begin
        reg_cnt       <= LPARA_CNT_START[11:0];
        reg_tmr_flag  <= 1'b0;
        reg_hold_flag <= 1'b0;
      end else if (w_cnt_rst) begin
        reg_cnt       <= (w_fsm_bit_nxt_state == ENUM_ST_BIT_START) ? LPARA_CNT_LONG[11:0]
                                                                    : LPARA_CNT_START[11:0];
        reg_tmr_flag  <= 1'b0;
        reg_hold_flag <= 1'b0;
      end else begin
        reg_cnt       <= w_cnt_run ? (reg_cnt + 12'h1) : reg_cnt;
        reg_tmr_flag  <= reg_op_age[1] & (reg_tmr_flag | ((reg_cnt >= reg_phase_tgt)
                                                          & (reg_cnt > LPARA_CNT_START[11:0])));
        reg_hold_flag <= reg_hold_flag | (reg_cnt > w_hold_time);
      end
    end

    // End of the phase time and end of the SDA hold time
    assign w_tmr_zero = reg_tmr_flag;
    assign w_hold_ok  = reg_hold_flag;

    // SDA changes once in the low phase: after the hold time, when an operation is waiting
    assign w_sda_upd = (reg_fsm_bit_current_state == ENUM_ST_BIT_LOW) & w_hold_ok & reg_op_vld
                     & ~reg_upd_done;

    // The second bit of a pair changes after the hold time of the rising edge. When only the first
    // bit is driven, SDA is released at once, because the target takes the line over on this edge.
    // When only the second bit is driven, the sample of the first bit is awaited.
    assign w_half_upd = (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH) & (reg_op == ENUM_OP_PAIR)
                      & ((reg_oe == 2'b10) | (w_hold_ok & ((reg_oe != 2'b01) | ~reg_smp_pend)))
                      & ~reg_half_done & ~reg_patt_high;

    // Progress flags of the SDA changes
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_upd
      if (!i_rst_n_core) begin
        reg_rel_1     <= 1'b0;
        reg_rel_0     <= 1'b0;
        reg_late      <= 1'b0;
        reg_upd_done  <= 1'b0;
        reg_half_done <= 1'b0;
      end else begin
        reg_rel_1     <= reg_sda_oe & (reg_op == ENUM_OP_BIT) & (reg_mode == ENUM_MODE_PP)
                       & (reg_data == 2'b11);
        reg_rel_0     <= reg_sda_oe & (reg_op == ENUM_OP_BIT) & (reg_mode == ENUM_MODE_OD)
                       & (reg_data == 2'b10);
        reg_late      <= w_take ? (w_hold_ok & w_rdy_low) : reg_late;
        reg_upd_done  <= (reg_upd_done | w_sda_upd)
                       & (w_fsm_bit_nxt_state == ENUM_ST_BIT_LOW);
        reg_half_done <= (reg_half_done | w_half_upd)
                       & (w_fsm_bit_nxt_state == ENUM_ST_BIT_HIGH);
      end
    end

    // The high phase ends; after a pattern it waits for the next operation
    assign w_high_end  = (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH) & (w_tmr_zero | w_scl_cut)
                       & (reg_op_vld | ~reg_patt_high);
    // The high phase of a normal bit ends
    assign w_phase_new = w_high_end & ~reg_patt_high;

    // Early end of a read: the high level becomes a repeated START, but not when another device has
    // already pulled SCL low
    assign w_abort = (reg_mode == ENUM_MODE_RX) & reg_data[1] & w_sda_smp & ~reg_patt_high
                   & ~w_scl_cut;

    // --------------------------------------------------------------------------------------------
    // Pattern: SDA starts at 1 and toggles while SCL is low
    // --------------------------------------------------------------------------------------------
    always_comb begin : p_com_edge_num
      w_edge_num = LPARA_EDGE_RSTRT[3:0];
      case (reg_data)
        LPARA_PATT_EXIT[1:0]: w_edge_num = LPARA_EDGE_EXIT[3:0];
        LPARA_PATT_RST[1:0]:  w_edge_num = LPARA_EDGE_RST[3:0];
        default:              w_edge_num = LPARA_EDGE_RSTRT[3:0];
      endcase
    end

    // One edge at the end of each level time
    assign w_edge_last = (reg_edge == w_edge_num);
    assign w_edge_step = (reg_fsm_bit_current_state == ENUM_ST_BIT_PATT) & w_tmr_zero & ~w_edge_last;

    // Edge counter
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_edge
      if (!i_rst_n_core)
        reg_edge <= 4'h0;
      else
        reg_edge <= (reg_fsm_bit_current_state == ENUM_ST_BIT_PATT) ? (reg_edge + {3'h0, w_edge_step})
                                                                    : 4'h0;
    end

    // --------------------------------------------------------------------------------------------
    // Bit state machine
    // --------------------------------------------------------------------------------------------
    // State register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_fsm_bit
      if (!i_rst_n_core)
        reg_fsm_bit_current_state <= ENUM_ST_BIT_IDLE;
      else if (i_soft_rst | ~w_role_run)
        reg_fsm_bit_current_state <= ENUM_ST_BIT_IDLE;
      else
        reg_fsm_bit_current_state <= w_fsm_bit_nxt_state;
    end

    // Next state
    always_comb begin : p_com_fsm_bit
      w_fsm_bit_nxt_state = reg_fsm_bit_current_state;
      case (reg_fsm_bit_current_state)
        ENUM_ST_BIT_IDLE: begin
          case ({w_take, w_op_in == ENUM_OP_OPEN})
            2'b10:   w_fsm_bit_nxt_state = ENUM_ST_BIT_START;
            2'b11:   w_fsm_bit_nxt_state = ENUM_ST_BIT_LOW;
            default: w_fsm_bit_nxt_state = ENUM_ST_BIT_IDLE;
          endcase
        end
        ENUM_ST_BIT_START: begin
          // After a target reset pattern SCL stays high: the START waits for the STOP
          case ({reg_patt_rst, reg_op})
            {1'b1, ENUM_OP_START}: w_fsm_bit_nxt_state = ENUM_ST_BIT_START;
            {1'b1, ENUM_OP_STOP}:  w_fsm_bit_nxt_state = ENUM_ST_BIT_STOP;
            default:               w_fsm_bit_nxt_state = w_tmr_zero ? ENUM_ST_BIT_LOW
                                                                    : ENUM_ST_BIT_START;
          endcase
        end
        ENUM_ST_BIT_LOW: begin
          case ({reg_upd_done, reg_op == ENUM_OP_PATT})
            2'b11:   w_fsm_bit_nxt_state = ENUM_ST_BIT_PATT;
            2'b10:   w_fsm_bit_nxt_state = w_tmr_zero ? ENUM_ST_BIT_HIGH : ENUM_ST_BIT_LOW;
            default: w_fsm_bit_nxt_state = ENUM_ST_BIT_LOW;
          endcase
        end
        ENUM_ST_BIT_PATT: begin
          if (w_edge_last & w_tmr_zero)
            w_fsm_bit_nxt_state = ENUM_ST_BIT_HIGH;
        end
        ENUM_ST_BIT_HIGH: begin
          case ({w_arb_lost | w_str_to, w_high_end})
            2'b10, 2'b11: w_fsm_bit_nxt_state = ENUM_ST_BIT_FREE;
            2'b01: begin
              case (reg_op)
                ENUM_OP_START: w_fsm_bit_nxt_state = ENUM_ST_BIT_START;
                ENUM_OP_STOP:  w_fsm_bit_nxt_state = ENUM_ST_BIT_STOP;
                ENUM_OP_BIT:   w_fsm_bit_nxt_state = w_abort ? ENUM_ST_BIT_START : ENUM_ST_BIT_LOW;
                default:       w_fsm_bit_nxt_state = ENUM_ST_BIT_LOW;
              endcase
            end
            default:      w_fsm_bit_nxt_state = ENUM_ST_BIT_HIGH;
          endcase
        end
        ENUM_ST_BIT_STOP: begin
          if (w_tmr_zero)
            w_fsm_bit_nxt_state = ENUM_ST_BIT_FREE;
        end
        ENUM_ST_BIT_FREE: begin
          case ({w_take, reg_long_flag & w_lines_high})
            2'b01:        w_fsm_bit_nxt_state = ENUM_ST_BIT_IDLE;
            2'b10, 2'b11: w_fsm_bit_nxt_state = ENUM_ST_BIT_LOW;
            default:      w_fsm_bit_nxt_state = ENUM_ST_BIT_FREE;
          endcase
        end
        default: w_fsm_bit_nxt_state = ENUM_ST_BIT_IDLE;
      endcase
    end

    // --------------------------------------------------------------------------------------------
    // Sample: taken at the end of a phase, moved by the programmed delay
    // --------------------------------------------------------------------------------------------
    // The first half of a pair is sampled after the low phase, all others after the high phase
    assign w_smp_first  = (reg_fsm_bit_current_state == ENUM_ST_BIT_LOW) & (reg_op == ENUM_OP_PAIR)
                        & (w_fsm_bit_nxt_state == ENUM_ST_BIT_HIGH);
    // Sample request and the cycle of the sample
    assign w_smp_second = w_phase_new & ((reg_op == ENUM_OP_BIT) | (reg_op == ENUM_OP_PAIR));
    assign w_smp_start  = w_smp_first | w_smp_second;
    assign w_smp_now    = reg_smp_pend & (reg_smp_cnt == 8'h0);

    // Delay counter and sampled values; an early read end is sampled without delay, because this
    // engine pulls SDA low right after it
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_smp
      if (!i_rst_n_core) begin
        reg_smp_pend <= 1'b0;
        reg_smp_idx  <= 1'b0;
        reg_smp_cnt  <= 8'h0;
        reg_rdata    <= 2'b11;
      end else begin
        reg_smp_pend <= (w_smp_start | (reg_smp_pend & ~w_smp_now)) & w_role_run;
        reg_smp_idx  <= w_smp_start ? w_smp_first : reg_smp_idx;
        reg_smp_cnt  <= w_smp_start ? (w_abort ? 8'h0 : i_cfg_smp_dly)
                                    : (reg_smp_cnt - {7'h0, reg_smp_cnt != 8'h0});
        reg_rdata[1] <= (w_smp_now & reg_smp_idx) ? w_sda_smp : reg_rdata[1];
        reg_rdata[0] <= (w_smp_now & ~reg_smp_idx) ? w_sda_smp : reg_rdata[0];
      end
    end

    // START, STOP, pattern and open operations end without a sample
    assign w_done_other = (w_op_end & ((reg_op == ENUM_OP_START) | (reg_op == ENUM_OP_STOP)
                                     | (reg_op == ENUM_OP_PATT)))
                        | (w_take_cmd & (w_op_in == ENUM_OP_OPEN));

    // Result pulses, one cycle
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_done
      if (!i_rst_n_core) begin
        reg_bit_done  <= 1'b0;
        reg_pair_done <= 1'b0;
        reg_arb_lost  <= 1'b0;
        reg_str_to    <= 1'b0;
      end else begin
        reg_bit_done  <= (w_done_other & (~reg_src_pair | w_take_cmd))
                       | (w_smp_now & ~reg_smp_idx & ~reg_src_pair);
        reg_pair_done <= (w_done_other & reg_src_pair & ~w_take_cmd)
                       | (w_smp_now & ~reg_smp_idx & reg_src_pair);
        reg_arb_lost  <= w_arb_lost;
        reg_str_to    <= w_str_to;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Long timers (DP-001)
    // --------------------------------------------------------------------------------------------
    // Prescaler: one tick each microsecond
    assign w_pre_end = (reg_pre <= 10'h1);

    // Free-running tick
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tick
      if (!i_rst_n_core) begin
        reg_pre  <= 10'h0;
        reg_tick <= 1'b0;
      end else begin
        reg_pre  <= w_pre_end ? i_cfg_tick : (reg_pre - 10'h1);
        reg_tick <= w_pre_end;
      end
    end

    // The bus timer counts the free time on a free bus and the stretch time in a high phase
    assign w_str_wait = w_i2c & (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH) & ~i_scl_sync
                      & ~reg_scl_was_high;
    // Stretch time-out; a limit of 0 turns it off
    assign w_str_to   = w_str_wait & reg_long_flag & (i_cfg_str_limit != 16'h0);

    // Restart, step and end value of the bus timer
    always_comb begin : p_com_long
      w_long_rst  = 1'b1;
      w_long_inc  = 1'b1;
      w_long_time = w_i2c ? {4'h0, reg_low_time} : i_cfg_free;
      case (reg_fsm_bit_current_state)
        ENUM_ST_BIT_IDLE: w_long_rst = ~w_role_run | w_stop_seen;
        ENUM_ST_BIT_FREE: w_long_rst = ~w_role_run | (w_i2c & w_stop_seen);
        ENUM_ST_BIT_HIGH: begin
          w_long_rst  = ~w_str_wait | w_str_to;
          w_long_inc  = reg_tick;
          w_long_time = i_cfg_str_limit;
        end
        default: w_long_rst = 1'b1;
      endcase
    end

    // Bus timer: the end flag is set after the full time, never before
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_long
      if (!i_rst_n_core) begin
        reg_long_cnt  <= 16'h0;
        reg_long_flag <= 1'b0;
      end else if (w_long_rst) begin
        reg_long_cnt  <= 16'h0;
        reg_long_flag <= 1'b0;
      end else begin
        reg_long_cnt  <= w_long_inc ? (reg_long_cnt + 16'h1) : reg_long_cnt;
        reg_long_flag <= reg_long_flag | (reg_long_cnt > w_long_time);
      end
    end

    // The role timer runs in the states of the handoff
    always_comb begin : p_com_role_time
      w_role_time = i_cfg_lock;
      w_role_inc  = 1'b1;
      case (reg_fsm_role_current_state)
        ENUM_ST_ROLE_OVLP: w_role_time = i_cfg_ovl;
        ENUM_ST_ROLE_WATCH, ENUM_ST_ROLE_TEST: begin
          w_role_time = i_cfg_test_wait;
          w_role_inc  = reg_tick;
        end
        default: w_role_time = i_cfg_lock;
      endcase
    end

    // Role timer, restarted with each new state
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_role_tmr
      if (!i_rst_n_core) begin
        reg_role_cnt  <= 16'h0;
        reg_role_flag <= 1'b0;
      end else if (w_role_new) begin
        reg_role_cnt  <= 16'h0;
        reg_role_flag <= 1'b0;
      end else begin
        reg_role_cnt  <= w_role_inc ? (reg_role_cnt + 16'h1) : reg_role_cnt;
        reg_role_flag <= reg_role_flag | (reg_role_cnt > w_role_time);
      end
    end

    // --------------------------------------------------------------------------------------------
    // Controller role
    // --------------------------------------------------------------------------------------------
    // The states that own the lines need the bus enable; the standby states also run for the target
    assign w_frame_busy = (reg_fsm_bit_current_state != ENUM_ST_BIT_IDLE)
                        & (reg_fsm_bit_current_state != ENUM_ST_BIT_FREE);
    // The bit engine runs only in the active role
    assign w_role_run   = (reg_fsm_role_current_state == ENUM_ST_ROLE_ACTIVE);
    assign w_role_ctrl  = (reg_fsm_role_current_state != ENUM_ST_ROLE_OFF)
                        & (reg_fsm_role_current_state != ENUM_ST_ROLE_STBY);
    // The standby role exists only in a build with the role handoff
    assign w_stby_on    = PARA_EN_HANDOFF[0] & (|i_cfg_sc_en);
    assign w_stby_start = PARA_EN_HANDOFF[0] & i_cfg_sc_en[1];

    // Role enable, and its end between two frames. A role taken over from another controller stays
    // without the bus enable until software has set that bit once.
    assign w_role_en    = i_cfg_bus_en | (w_stby_on & (~w_role_ctrl | reg_taken));
    assign w_role_stop  = ~w_role_en & ~w_frame_busy;
    assign w_role_new   = (w_fsm_role_nxt_state != reg_fsm_role_current_state);

    // A role change waits for the STOP that follows its command
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_role_op
      if (!i_rst_n_core) begin
        reg_accept <= 1'b0;
        reg_give   <= 1'b0;
      end else begin
        reg_accept <= (reg_accept | i_role_op[0]) & (reg_fsm_role_current_state == ENUM_ST_ROLE_STBY)
                    & PARA_EN_HANDOFF[0];
        reg_give   <= (reg_give | i_role_op[1]) & w_role_run & PARA_EN_HANDOFF[0];
      end
    end

    // The role came from a handoff and software has not set the bus enable yet
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_taken
      if (!i_rst_n_core)
        reg_taken <= 1'b0;
      else
        reg_taken <= (reg_taken | (reg_fsm_role_current_state == ENUM_ST_ROLE_STBY)) & ~i_cfg_bus_en
                   & PARA_EN_HANDOFF[0];
    end

    // State register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_fsm_role
      if (!i_rst_n_core)
        reg_fsm_role_current_state <= ENUM_ST_ROLE_OFF;
      else
        reg_fsm_role_current_state <= w_fsm_role_nxt_state;
    end

    // Next state; the disable has priority over every other transition
    always_comb begin : p_com_fsm_role
      w_fsm_role_nxt_state = reg_fsm_role_current_state;
      case (reg_fsm_role_current_state)
        ENUM_ST_ROLE_OFF: begin
          case ({w_stby_start, i_cfg_bus_en})
            2'b10, 2'b11: w_fsm_role_nxt_state = ENUM_ST_ROLE_STBY;
            2'b01:        w_fsm_role_nxt_state = ENUM_ST_ROLE_ACTIVE;
            default:      w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        ENUM_ST_ROLE_STBY: begin
          case ({w_role_stop, reg_accept & w_stop_seen})
            2'b01:   w_fsm_role_nxt_state = ENUM_ST_ROLE_LOCK;
            2'b00:   w_fsm_role_nxt_state = ENUM_ST_ROLE_STBY;
            default: w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        ENUM_ST_ROLE_LOCK: begin
          case ({w_role_stop, reg_role_flag})
            2'b01:   w_fsm_role_nxt_state = ENUM_ST_ROLE_ACTIVE;
            2'b00:   w_fsm_role_nxt_state = ENUM_ST_ROLE_LOCK;
            default: w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        ENUM_ST_ROLE_ACTIVE: begin
          case ({w_role_stop, reg_give & (reg_fsm_bit_current_state == ENUM_ST_BIT_FREE)})
            2'b01:   w_fsm_role_nxt_state = ENUM_ST_ROLE_OVLP;
            2'b00:   w_fsm_role_nxt_state = ENUM_ST_ROLE_ACTIVE;
            default: w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        ENUM_ST_ROLE_OVLP: begin
          case ({w_role_stop, reg_role_flag})
            2'b01:   w_fsm_role_nxt_state = ENUM_ST_ROLE_WATCH;
            2'b00:   w_fsm_role_nxt_state = ENUM_ST_ROLE_OVLP;
            default: w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        ENUM_ST_ROLE_WATCH: begin
          case ({w_role_stop, w_start_seen, reg_role_flag & w_lines_high})
            3'b010, 3'b011: w_fsm_role_nxt_state = ENUM_ST_ROLE_STBY;
            3'b001:         w_fsm_role_nxt_state = ENUM_ST_ROLE_TEST;
            3'b000:         w_fsm_role_nxt_state = ENUM_ST_ROLE_WATCH;
            default:        w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        ENUM_ST_ROLE_TEST: begin
          case ({w_role_stop, ~i_scl_sync, reg_role_flag})
            3'b010, 3'b011: w_fsm_role_nxt_state = ENUM_ST_ROLE_STBY;
            3'b001:         w_fsm_role_nxt_state = ENUM_ST_ROLE_ACTIVE;
            3'b000:         w_fsm_role_nxt_state = ENUM_ST_ROLE_TEST;
            default:        w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
          endcase
        end
        default: w_fsm_role_nxt_state = ENUM_ST_ROLE_OFF;
      endcase
    end

    // The silent new controller is reported when the role comes back
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ce3
      if (!i_rst_n_core)
        reg_ce3 <= 1'b0;
      else
        reg_ce3 <= (reg_fsm_role_current_state == ENUM_ST_ROLE_TEST)
                 & (w_fsm_role_nxt_state == ENUM_ST_ROLE_ACTIVE);
    end

    // --------------------------------------------------------------------------------------------
    // Output former
    // --------------------------------------------------------------------------------------------
    // The low phase begins after the last push-pull bit of a header, or after an acknowledge that
    // the controller has driven
    assign w_rel_now = (reg_rel_1 | reg_rel_0) & (w_fsm_bit_nxt_state == ENUM_ST_BIT_LOW)
                     & (reg_fsm_bit_current_state == ENUM_ST_BIT_HIGH);

    // SDA request of the bit engine: value and enable for the next cycle
    always_comb begin : p_com_sda
      w_sda_nxt    = reg_sda;
      w_sda_oe_nxt = reg_sda_oe;
      case (w_fsm_bit_nxt_state)
        ENUM_ST_BIT_IDLE: begin
          w_sda_nxt    = 1'b1;
          w_sda_oe_nxt = 1'b0;
        end
        ENUM_ST_BIT_START: begin
          w_sda_nxt    = 1'b0;
          w_sda_oe_nxt = 1'b1;
        end
        ENUM_ST_BIT_STOP: begin
          w_sda_nxt    = 1'b1;
          w_sda_oe_nxt = ~w_i2c & (reg_mode != ENUM_MODE_RX);
        end
        ENUM_ST_BIT_FREE: begin
          w_sda_nxt    = 1'b1;
          w_sda_oe_nxt = 1'b0;
        end
        default: begin
          case ({w_sda_upd, w_half_upd, w_take_over, w_edge_step})
            4'b1000: begin
              w_sda_nxt    = w_upd_val;
              w_sda_oe_nxt = w_upd_oe;
            end
            4'b0100: begin
              w_sda_nxt    = reg_data[0];
              w_sda_oe_nxt = reg_oe[0] & (reg_oe[1] | reg_rdata[1]);
            end
            4'b0010: begin
              w_sda_nxt    = 1'b0;
              w_sda_oe_nxt = 1'b1;
            end
            4'b0001: begin
              w_sda_nxt    = ~reg_sda;
              w_sda_oe_nxt = ~w_i2c | reg_sda;
            end
            default: begin
              // The target drives the next bit after a push-pull 1 of the header and after an
              // acknowledge of the controller. The driver leaves with the SCL falling edge and the
              // pull-up or the keeper holds the level, so it never meets the target (REQ-IF-003)
              w_sda_nxt    = reg_sda;
              w_sda_oe_nxt = reg_sda_oe & ~w_rel_now;
            end
          endcase
        end
      endcase
    end

    // Pull-up request for the next cycle. It is written with the current state, so the late take of
    // a
    // request is a select at the end and not an input of the next state decoder (depth)
    always_comb begin : p_com_sda_pu
      w_sda_pu_nxt = reg_sda_pu;
      case (reg_fsm_bit_current_state)
        ENUM_ST_BIT_IDLE: w_sda_pu_nxt = w_take ? reg_sda_pu : ~i_cfg_idle_pu_off;
        ENUM_ST_BIT_FREE: w_sda_pu_nxt = w_take ? reg_sda_pu
                                                : (~(reg_long_flag & w_lines_high) | ~i_cfg_idle_pu_off);
        ENUM_ST_BIT_STOP: w_sda_pu_nxt = 1'b1;
        ENUM_ST_BIT_LOW:  w_sda_pu_nxt = w_sda_upd ? w_upd_pu : reg_sda_pu;
        ENUM_ST_BIT_HIGH: begin
          case ({w_arb_lost | w_str_to, w_high_end})
            2'b10, 2'b11: w_sda_pu_nxt = 1'b1;
            2'b01: begin
              case (reg_op)
                ENUM_OP_START: w_sda_pu_nxt = reg_sda_pu;
                ENUM_OP_STOP:  w_sda_pu_nxt = 1'b1;
                ENUM_OP_BIT:   w_sda_pu_nxt = w_abort ? reg_sda_pu : w_high_pu;
                default:       w_sda_pu_nxt = w_high_pu;
              endcase
            end
            default:      w_sda_pu_nxt = ~w_take_over & reg_sda_pu;
          endcase
        end
        default: w_sda_pu_nxt = reg_sda_pu;
      endcase
    end

    // Pull-up in the low phase after a high phase
    // After an acknowledge of the controller the pull-up is off, so SDA does not rise before the
    // target drives it
    assign w_high_pu = ~w_take_over & ~reg_rel_0 & (reg_sda_pu | reg_rel_1);

    // SDA for the waiting operation in the low phase
    always_comb begin : p_com_upd
      w_upd_val = 1'b1;
      w_upd_oe  = ~w_i2c & ((reg_op != ENUM_OP_START) | (reg_mode != ENUM_MODE_RX));
      w_upd_pu  = (reg_op == ENUM_OP_START) & (reg_mode == ENUM_MODE_RX);
      case (reg_op)
        ENUM_OP_STOP: begin
          w_upd_val = 1'b0;
          w_upd_oe  = 1'b1;
          w_upd_pu  = 1'b1;
        end
        ENUM_OP_PAIR: begin
          w_upd_val = reg_data[1];
          w_upd_oe  = reg_oe[1];
          w_upd_pu  = reg_pair_pu;
        end
        ENUM_OP_BIT: begin
          w_upd_val = reg_data[0] | (reg_mode == ENUM_MODE_RX);
          w_upd_pu  = (reg_mode == ENUM_MODE_OD)
                    | ((reg_mode == ENUM_MODE_RX) & (reg_data == 2'b10));
          case (reg_mode)
            ENUM_MODE_OD: w_upd_oe = ~reg_data[0];
            ENUM_MODE_PP: w_upd_oe = ~w_i2c | ~reg_data[0];
            default:      w_upd_oe = 1'b0;
          endcase
        end
        default: w_upd_val = 1'b1;
      endcase
    end

    // Request flops of the bit engine
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_req
      if (!i_rst_n_core) begin
        reg_scl    <= 1'b1;
        reg_sda    <= 1'b1;
        reg_sda_oe <= 1'b0;
        reg_sda_pu <= 1'b0;
      end else begin
        reg_scl    <= (w_fsm_bit_nxt_state != ENUM_ST_BIT_LOW)
                    & (w_fsm_bit_nxt_state != ENUM_ST_BIT_PATT);
        reg_sda    <= w_sda_nxt;
        reg_sda_oe <= w_sda_oe_nxt;
        reg_sda_pu <= w_sda_pu_nxt;
      end
    end

    // The role select has been 1 long enough for the pad multiplexer
    assign w_sel_ok = reg_sel_dly[3];

    // Line request of the role: only the active role passes the bit engine to the pads. The enables
    // wait until the pad multiplexer has switched, because it moves only while they are 0 (PAD-06).
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_out
      if (!i_rst_n_core) begin
        reg_out_scl    <= 1'b1;
        reg_out_scl_oe <= 1'b0;
        reg_out_sda    <= 1'b1;
        reg_out_sda_oe <= 1'b0;
        reg_out_pu     <= 2'b00;
        reg_out_hk     <= 2'b00;
      end else begin
        reg_out_scl <= reg_scl | ~w_role_run;
        reg_out_sda <= w_role_run ? reg_sda : (reg_fsm_role_current_state != ENUM_ST_ROLE_TEST);
        reg_out_hk  <= {w_role_ctrl, w_role_ctrl};
        case (reg_fsm_role_current_state)
          ENUM_ST_ROLE_ACTIVE: begin
            reg_out_scl_oe <= w_sel_ok & (~w_i2c | ~reg_scl);
            reg_out_sda_oe <= w_sel_ok & reg_sda_oe;
            reg_out_pu     <= {reg_sda_pu, 1'b0};
          end
          ENUM_ST_ROLE_LOCK, ENUM_ST_ROLE_OVLP: begin
            reg_out_scl_oe <= w_sel_ok & ~w_i2c;
            reg_out_sda_oe <= 1'b0;
            reg_out_pu     <= 2'b10;
          end
          ENUM_ST_ROLE_TEST: begin
            reg_out_scl_oe <= 1'b0;
            reg_out_sda_oe <= 1'b1;
            reg_out_pu     <= 2'b00;
          end
          default: begin
            reg_out_scl_oe <= 1'b0;
            reg_out_sda_oe <= 1'b0;
            reg_out_pu     <= 2'b00;
          end
        endcase
      end
    end

    // The pad multiplexer leaves the controller side only after the pad enables are 0 (PAD-06)
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_sel
      if (!i_rst_n_core) begin
        reg_sel_dly  <= 4'h0;
        reg_role_sel <= 1'b0;
        reg_drv_sel  <= 2'b00;
      end else begin
        reg_sel_dly  <= {reg_sel_dly[2:0], w_role_ctrl};
        reg_role_sel <= w_role_ctrl | (|reg_sel_dly);
        reg_drv_sel  <= w_i2c ? {1'b0, i_cfg_fmp_drv} : LPARA_DRV_I3C[1:0];
      end
    end

    // A target pulls SDA low on a free I3C bus; two equal samples are needed
    assign w_tgt_req = ~w_i2c & w_bus_free & (reg_fsm_bit_current_state == ENUM_ST_BIT_IDLE)
                     & ~i_sda_sync & ~reg_sda_dly;

    // Registered target request
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tgt_req
      if (!i_rst_n_core)
        reg_tgt_low <= 1'b0;
      else
        reg_tgt_low <= w_tgt_req;
    end

    // Results for the command engine; bus state is stretch time-out, target request, START, free
    assign o_bit_ready    = w_rdy_cmd;
    assign o_bit_done     = reg_bit_done;
    assign o_bit_rdata    = reg_rdata[0];
    assign o_bit_arb_lost = reg_arb_lost;
    assign o_bus_state    = {reg_str_to, reg_tgt_low, w_start_seen,
                             w_bus_free & (reg_fsm_bit_current_state == ENUM_ST_BIT_IDLE)};
    // Role results and the tick
    assign o_role_state   = reg_fsm_role_current_state;
    assign o_role_ce3     = reg_ce3;
    assign o_tick         = reg_tick;

    // Results for the HDR engine
    assign o_pair_ready = (w_rdy_low | w_rdy_patt) & ~i_bit_valid;
    assign o_pair_done  = reg_pair_done;
    assign o_pair_rdata = reg_rdata;

    // Pad request
    assign o_ctrl_scl    = reg_out_scl;
    assign o_ctrl_scl_oe = reg_out_scl_oe;
    assign o_ctrl_sda    = reg_out_sda;
    assign o_ctrl_sda_oe = reg_out_sda_oe;
    assign o_ctrl_pu_en  = reg_out_pu;
    assign o_ctrl_hk_en  = reg_out_hk;
    assign o_drv_sel     = reg_drv_sel;
    assign o_role_sel    = reg_role_sel;
  end else begin : gen_no_ctrl
    // Without the controller role the outputs are 0
    assign o_bit_ready    = 1'b0;
    assign o_bit_done     = 1'b0;
    assign o_bit_rdata    = 1'b0;
    assign o_bit_arb_lost = 1'b0;
    assign o_bus_state    = 4'h0;
    assign o_role_state   = 3'h0;
    assign o_role_ce3     = 1'b0;
    assign o_pair_ready   = 1'b0;
    assign o_pair_done    = 1'b0;
    assign o_pair_rdata   = 2'h0;
    assign o_ctrl_scl     = 1'b0;
    assign o_ctrl_scl_oe  = 1'b0;
    assign o_ctrl_sda     = 1'b0;
    assign o_ctrl_sda_oe  = 1'b0;
    assign o_ctrl_pu_en   = 2'h0;
    assign o_ctrl_hk_en   = 2'h0;
    assign o_drv_sel      = 2'h0;
    assign o_role_sel     = 1'b0;
    assign o_tick         = 1'b0;
  end

endmodule
