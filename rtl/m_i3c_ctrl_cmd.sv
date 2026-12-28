/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Command engine of the I3C controller: takes command descriptors, splits them into
 *                bus operations, serves target requests, moves the data and writes the responses.
 *                Two state machines: the command engine (cmd) runs one command or one target
 *                request at a time, the transfer sequencer (seq) runs its frame on the bus.
 *                A frame without STOP stays open: SCL is low until the next command or until the
 *                stall limit, which closes it with a STOP.
 *                DP-004 and DP-008: decoded fields, table flags and levels are registered.
 */
`timescale 1ns/1ps

module m_i3c_ctrl_cmd #(
  // Parameter Description: 1 builds the controller role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_CTRL = 32'd1,
  // Parameter Description: 1 builds the controller role handoff.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  // Parameter Description: 1 builds HDR-DDR transfers.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 builds HDR-BT transfers.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  // Parameter Description: number of device table entries.
  // Parameter values: 4, 8, 16 or 32; default is 16.
  // Parameter unit: entry
  parameter logic [31:0] PARA_DEV_NUM = 32'd16,
  localparam logic [31:0] LPARA_BUS_I2C    = 32'd0,
  localparam logic [31:0] LPARA_BUS_I3C    = 32'd1,
  localparam logic [31:0] LPARA_SEG_MAX    = 32'd63,
  localparam logic [31:0] LPARA_ATTR_REG   = 32'd0,
  localparam logic [31:0] LPARA_ATTR_IMM   = 32'd1,
  localparam logic [31:0] LPARA_ATTR_ASG   = 32'd2,
  localparam logic [31:0] LPARA_ATTR_INT   = 32'd7,
  localparam logic [31:0] LPARA_MODE_DDR   = 32'd6,
  localparam logic [31:0] LPARA_MODE_LAST  = 32'd4,
  localparam logic [31:0] LPARA_DTT_DEFB   = 32'd5,
  localparam logic [31:0] LPARA_SUB_RST    = 32'd4,
  localparam logic [31:0] LPARA_SUB_REC    = 32'd5,
  localparam logic [31:0] LPARA_SUB_ENDX   = 32'd6,
  localparam logic [31:0] LPARA_SUB_HAND   = 32'd7,
  localparam logic [31:0] LPARA_CCC_DISB   = 32'h01,
  localparam logic [31:0] LPARA_CCC_DAA    = 32'h07,
  localparam logic [31:0] LPARA_CCC_DDR    = 32'h20,
  localparam logic [31:0] LPARA_CCC_BT     = 32'h23,
  localparam logic [31:0] LPARA_CCC_DISD   = 32'h81,
  localparam logic [31:0] LPARA_CCC_DASA   = 32'h87,
  localparam logic [31:0] LPARA_CCC_HAND   = 32'h91,
  localparam logic [31:0] LPARA_HDR_BC_W   = 32'hFC,
  localparam logic [31:0] LPARA_HDR_BC_R   = 32'hFD,
  localparam logic [31:0] LPARA_HDR_HJ     = 32'h04,
  localparam logic [31:0] LPARA_TM_OD      = 32'd0,
  localparam logic [31:0] LPARA_TM_SDR0    = 32'd1,
  localparam logic [31:0] LPARA_TM_FM      = 32'd6,
  localparam logic [31:0] LPARA_TM_FMP     = 32'd7,
  localparam logic [31:0] LPARA_TM_SM      = 32'd8,
  localparam logic [31:0] LPARA_PATT_EXIT  = 32'd1,
  localparam logic [31:0] LPARA_PATT_RST   = 32'd2,
  localparam logic [31:0] LPARA_PULSE_LAST = 32'd18,
  localparam logic [31:0] LPARA_BIT_LAST   = 32'd7,
  localparam logic [31:0] LPARA_DAA_ADDR   = 32'd64,
  localparam logic [31:0] LPARA_DAA_ACK    = 32'd72,
  localparam logic [31:0] LPARA_BLK_WORDS  = 32'd8,
  localparam logic [31:0] LPARA_ERR_FRAME  = 32'h3,
  localparam logic [31:0] LPARA_ERR_HDR    = 32'h4,
  localparam logic [31:0] LPARA_ERR_NACK   = 32'h5,
  localparam logic [31:0] LPARA_ERR_OVL    = 32'h6,
  localparam logic [31:0] LPARA_ERR_SHORT  = 32'h7,
  localparam logic [31:0] LPARA_ERR_ABORT  = 32'h8,
  localparam logic [31:0] LPARA_ERR_BUS    = 32'h9,
  localparam logic [31:0] LPARA_ERR_NO_SUP = 32'hA,
  localparam logic [31:0] LPARA_ROLE_STBY  = 32'd1,
  localparam logic [31:0] LPARA_ROLE_LOCK  = 32'd2,
  localparam logic [31:0] LPARA_ROLE_ACT   = 32'd3
) (
  // Clock and reset
  input  wire         i_clk_core,
  input  wire         i_rst_n_core,
  input  wire         i_soft_rst,

  // Command queue, device table and address assignment result
  input  wire         i_cmd_valid,
  input  wire  [63:0] i_cmd_data,
  output logic        o_cmd_ready,
  output logic        o_dev_search,
  output logic [4:0]  o_dev_idx,
  output logic [6:0]  o_dev_addr,
  input  wire  [37:0] i_dev_entry,
  output logic        o_daa_valid,
  output logic [71:0] o_daa_data,

  // Data queues
  input  wire         i_tx_valid,
  input  wire  [31:0] i_tx_data,
  output logic        o_tx_ready,
  input  wire  [8:0]  i_tx_level,
  input  wire  [8:0]  i_tx_start_lvl,
  output logic        o_rx_valid,
  output logic [31:0] o_rx_data,
  input  wire         i_rx_ready,
  input  wire  [8:0]  i_rx_free,
  input  wire  [8:0]  i_rx_start_lvl,

  // Response queue and in-band interrupt queue (bit 32 marks a status word)
  output logic        o_resp_valid,
  output logic [31:0] o_resp_data,
  input  wire         i_resp_full,
  output logic        o_ibi_valid,
  output logic [32:0] o_ibi_data,
  input  wire         i_ibi_full,
  input  wire         i_ibi_dat_full,
  input  wire         i_ibi_clr,

  // HDR-BT start: abort, length, bytes 3 to 0, address, rate, options; result: done, error, length
  input  wire         i_bt_start,
  input  wire  [63:0] i_bt_cmd,
  input  wire         i_sfty_stop,
  output logic [20:0] o_bt_result,

  // Control, busy flag and events
  input  wire         i_bus_en,
  input  wire  [1:0]  i_ver_eff,
  output logic        o_ctrl_busy,
  output logic [7:0]  o_cmd_event,
  output logic [12:0] o_sc_event,

  // Bit engine
  output logic        o_bit_valid,
  output logic [2:0]  o_bit_op,
  output logic [1:0]  o_bit_data,
  output logic [1:0]  o_bit_mode,
  output logic [3:0]  o_bit_timing,
  input  wire         i_bit_ready,
  input  wire         i_bit_done,
  input  wire         i_bit_rdata,
  input  wire         i_bit_arb_lost,
  input  wire  [3:0]  i_bus_state,
  output logic [1:0]  o_role_op,
  input  wire  [2:0]  i_role_state,
  input  wire         i_role_ce3,
  input  wire         i_tick,

  // HDR engine
  output logic        o_hdr_start,
  output logic        o_hdr_leave,
  output logic        o_hdr_mode,
  output logic [39:0] o_hdr_cmd,
  output logic [15:0] o_hdr_len,
  output logic        o_hdr_keep,
  output logic        o_hdr_crc32,
  output logic        o_hdr_dly_off,
  output logic        o_hdr_old_frm,
  output logic [2:0]  o_hdr_end_cfg,
  output logic        o_hdr_abort,
  output logic        o_hdr_blk_ok,
  output logic        o_hdr_tx_valid,
  output logic [7:0]  o_hdr_tx_data,
  input  wire         i_hdr_tx_ready,
  input  wire         i_hdr_rx_valid,
  input  wire  [7:0]  i_hdr_rx_data,
  output logic        o_hdr_rx_ready,
  input  wire         i_hdr_stall,
  input  wire         i_hdr_done,
  input  wire  [3:0]  i_hdr_err,
  input  wire         i_hdr_kept,
  input  wire  [15:0] i_hdr_cnt,

  // Role change
  input  wire         i_role_take_req,
  output logic        o_role_give_req,
  output logic        o_role_active,

  // Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join}
  input  wire         i_cfg_run,
  input  wire         i_cfg_hc_abort,
  input  wire         i_cfg_pio_abort,
  input  wire         i_cfg_halt_to,
  input  wire         i_cfg_hj_nack,
  input  wire         i_cfg_iba_inc,
  input  wire         i_cfg_halted,
  output logic        o_we_halted,
  input  wire  [2:0]  i_cfg_ntf,
  input  wire  [1:0]  i_cfg_bus_type,
  input  wire         i_cfg_i2c_dev,
  input  wire  [7:0]  i_cfg_ibi_seg,
  input  wire  [13:0] i_cfg_stall_limit,
  input  wire         i_cfg_acr_op,
  input  wire         i_cfg_prime,

  // Debug status
  output logic [3:0]  o_sts_tid,
  output logic [5:0]  o_sts_state,
  output logic [5:0]  o_sts_xfer,
  output logic [7:0]  o_sts_ce2
);

  // The module is built only with the controller role
  if (PARA_EN_CTRL != 32'd0) begin : gen_ctrl
    // States
    typedef enum logic [2:0] {
      ENUM_ST_CMD_IDLE  = 3'd0,
      ENUM_ST_CMD_LOAD  = 3'd1,
      ENUM_ST_CMD_WAIT  = 3'd2,
      ENUM_ST_CMD_RUN   = 3'd3,
      ENUM_ST_CMD_SERVE = 3'd4,
      ENUM_ST_CMD_RESP  = 3'd5,
      ENUM_ST_CMD_HALT  = 3'd6
    } fsm_cmd_type_def;

    typedef enum logic [3:0] {
      ENUM_ST_SEQ_IDLE  = 4'd0,
      ENUM_ST_SEQ_START = 4'd1,
      ENUM_ST_SEQ_ADDR  = 4'd2,
      ENUM_ST_SEQ_ACK   = 4'd3,
      ENUM_ST_SEQ_DATA  = 4'd4,
      ENUM_ST_SEQ_NINTH = 4'd5,
      ENUM_ST_SEQ_DAA   = 4'd6,
      ENUM_ST_SEQ_HDR   = 4'd7,
      ENUM_ST_SEQ_STOP  = 4'd8
    } fsm_seq_type_def;

    // Frame programs: what the sequencer sends
    typedef enum logic [3:0] {
      ENUM_PG_PRIV = 4'd0,
      ENUM_PG_BCCC = 4'd1,
      ENUM_PG_DCCC = 4'd2,
      ENUM_PG_DAA  = 4'd3,
      ENUM_PG_DASA = 4'd4,
      ENUM_PG_HDR  = 4'd5,
      ENUM_PG_HAND = 4'd6,
      ENUM_PG_PATT = 4'd7,
      ENUM_PG_REC  = 4'd8,
      ENUM_PG_NONE = 4'd9,
      ENUM_PG_SRV  = 4'd10,
      ENUM_PG_DISB = 4'd11,
      ENUM_PG_DISD = 4'd12
    } prog_type_def;

    // Header kinds: broadcast write, device, broadcast read, released (target request)
    typedef enum logic [1:0] {
      ENUM_KD_BC  = 2'd0,
      ENUM_KD_DEV = 2'd1,
      ENUM_KD_DAA = 2'd2,
      ENUM_KD_REL = 2'd3
    } kind_type_def;

    // Byte phases after a header
    typedef enum logic [1:0] {
      ENUM_PH_CODE = 2'd0,
      ENUM_PH_DEFB = 2'd1,
      ENUM_PH_DATA = 2'd2
    } phase_type_def;

    // Steps in the START state
    typedef enum logic [1:0] {
      ENUM_SB_START = 2'd0,
      ENUM_SB_OPEN  = 2'd1,
      ENUM_SB_PULSE = 2'd2,
      ENUM_SB_PATT  = 2'd3
    } step_type_def;

    // Operations and modes of the bit engine
    typedef enum logic [2:0] {
      ENUM_OP_START = 3'd0,
      ENUM_OP_BIT   = 3'd1,
      ENUM_OP_STOP  = 3'd2,
      ENUM_OP_PATT  = 3'd3,
      ENUM_OP_OPEN  = 3'd4
    } op_type_def;

    typedef enum logic [1:0] {
      ENUM_MODE_OD = 2'd0,
      ENUM_MODE_PP = 2'd1,
      ENUM_MODE_RX = 2'd2
    } mode_type_def;

    // State registers
    fsm_cmd_type_def reg_fsm_cmd_current_state;
    fsm_cmd_type_def w_fsm_cmd_nxt_state;
    fsm_seq_type_def reg_fsm_seq_current_state;
    fsm_seq_type_def w_fsm_seq_nxt_state;

    // Command and decoder
    logic         reg_bt_pend;
    logic         reg_bt;
    logic [63:0]  reg_cmd;
    logic         w_load;
    logic         w_load_bt;
    logic [2:0]   w_attr;
    logic [2:0]   w_mode;
    logic [2:0]   w_dtt;
    logic         w_is_reg;
    logic         w_is_imm;
    logic         w_is_ccc;
    logic         w_is_ddr;
    logic         w_is_i2c;
    logic         w_bus_i2c;
    logic         w_mode_ok;
    logic         w_imm_def;
    logic         w_da_ok;
    logic         w_sa_ok;
    logic         w_rd_ok;
    logic         w_rnw_in;
    logic         w_def_in;
    logic [15:0]  w_len_in;
    logic [3:0]   w_rate_in;
    logic [5:0]   w_idx_end;
    logic         w_idx_ok;
    prog_type_def w_xfr_prog;
    logic         w_xfr_ok;
    logic         w_xfr_legal;
    prog_type_def w_int_prog;
    logic         w_int_legal;
    prog_type_def w_dec_prog;
    logic         w_dec_legal;
    logic         w_ver_bad;
    prog_type_def reg_cprog;
    logic         reg_legal;
    logic         reg_idx_ok;
    logic         reg_ver_bad;
    logic         reg_rnw;
    logic         reg_has_def;
    logic         reg_i2c;
    logic         reg_toc;
    logic         reg_sre;
    logic         reg_imm;
    logic [15:0]  reg_len;
    logic [3:0]   reg_rate;
    logic         reg_rec_pulse;
    logic         reg_rec_exit;
    logic [2:0]   reg_end_cfg;

    // Device table access
    logic [4:0]   reg_idx;
    logic         reg_search;
    logic [6:0]   reg_saddr;
    logic [2:0]   reg_age;
    logic         w_age_clr;
    logic         w_ent_ok;

    // Start levels and block level of HDR-BT
    logic [8:0]   reg_words;
    logic         reg_lvl_ok;
    logic [8:0]   w_start_lvl;
    logic [8:0]   reg_need;
    logic         reg_blk_ok;
    logic [14:0]  w_left_words;

    // Engine control
    logic         w_cfg_abort;
    logic         w_abort;
    logic         w_kill;
    logic         w_act;
    logic         w_tgt_req;
    logic         w_seq_idle;
    logic         w_quiet;
    logic         w_may_load;
    logic         w_cmd_run;
    logic         w_go_cmd;
    logic         w_go_srv;
    logic         w_close;
    logic         w_open_wait;
    logic         reg_open_wait;
    logic         w_hdr_lost;
    logic         w_resp_ok;
    logic         reg_hold;
    logic         reg_halt_seen;
    logic         w_wrong_hdr;

    // Sequencer
    prog_type_def  reg_prog;
    kind_type_def  reg_kind;
    phase_type_def reg_phs;
    step_type_def  reg_step;
    prog_type_def  w_nxt_prog;
    kind_type_def  w_nxt_kind;
    phase_type_def w_nxt_phs;
    step_type_def  w_nxt_step;
    logic          reg_new;
    logic [6:0]    reg_bcnt;
    logic          reg_od;
    logic          reg_open;
    logic          reg_hdr_open;
    logic          reg_ccc_open;
    logic          reg_first;
    logic          reg_lost;
    logic          reg_exit;
    logic          reg_rel;
    logic          reg_leave;
    logic          w_pg_srv;
    logic          reg_pg_srv;
    logic          w_word_pg;
    logic          reg_word_pg;
    logic          w_one_pg;
    logic          reg_one_pg;
    logic          w_i2c_ph;
    logic          w_byte_end;
    logic          w_lost_now;
    logic          w_lost_any;
    logic          w_mis;
    logic          w_i2c_nack;
    logic          w_fail;
    logic          w_ended;
    logic          w_short;
    logic          w_retry_ok;
    logic          w_stop_pol;
    logic          w_daa_more;
    logic          w_need_bc;
    logic          w_rec_done;
    logic          w_rec_fail;
    fsm_seq_type_def w_end_st;
    fsm_seq_type_def w_start_nxt;
    fsm_seq_type_def w_ack_nxt;
    fsm_seq_type_def w_code_nxt;
    fsm_seq_type_def w_nin_nxt;
    fsm_seq_type_def w_daa_nxt;

    // Retry, device count, forced end
    logic [1:0]   reg_retry;
    logic [3:0]   reg_count;
    logic         reg_daa_try;
    logic         reg_force;
    logic         reg_by_to;
    logic         reg_last_l;
    logic         reg_forced_l;

    // Bit requests
    logic         reg_bit_vld;
    logic         reg_act;
    logic         w_done;
    logic         w_want;
    logic         w_issue;
    logic         w_stall;
    logic         w_cancel;
    logic         w_take;
    op_type_def   w_op;
    logic [1:0]   w_data;
    mode_type_def w_bmode;
    logic [3:0]   w_timing;
    op_type_def   reg_op;
    logic [1:0]   reg_data;
    mode_type_def reg_mode;
    logic [3:0]   reg_timing;

    // Bytes and words
    logic [7:0]   reg_sft;
    logic [7:0]   reg_rxs;
    logic [7:0]   w_code;
    logic [7:0]   w_dat_byte;
    logic [7:0]   w_tx_byte;
    logic [7:0]   w_hdr_byte;
    logic [7:0]   w_word_byte;
    logic         reg_par;
    logic [31:0]  reg_word;
    logic         reg_wvld;
    logic [1:0]   reg_wcnt;
    logic [15:0]  reg_left;
    logic         reg_none_left;
    logic         reg_len0;
    logic [15:0]  reg_moved;
    logic [15:0]  w_moved_nxt;
    logic         w_tx_need;
    logic         w_tx_pop;
    logic         w_tx_eat;
    logic         w_eat;
    logic [15:0]  w_left_dec;
    logic         w_rx_put;
    logic [7:0]   w_rx_in;
    logic         w_rx_flush;
    logic         w_word_done;
    logic [31:0]  w_rx_word;
    logic         reg_rx_pend;
    logic [63:0]  reg_pid;
    logic         reg_daa_vld;
    logic [71:0]  reg_daa_data;

    // Request server
    logic         w_is_hj;
    logic         w_is_ibi;
    logic         w_is_crr;
    logic         reg_acc;
    logic         reg_pay;
    logic         reg_dis;
    logic         reg_dis_bc;
    logic [7:0]   reg_dis_evt;
    logic         reg_rpt;
    logic         w_srv_ans;
    logic         w_srv_chunk;
    logic         reg_ibi_sts;
    logic         reg_ibi_dat;
    logic [31:0]  reg_ibi_word;

    // Stall timer
    logic         w_stall_run;
    logic [13:0]  reg_tmr;
    logic         reg_to;

    // Results
    logic [3:0]   reg_err;
    logic         w_err_set;
    logic [3:0]   w_err_code;
    logic         w_hand_ok;
    logic         w_ce2;
    logic         reg_resp_vld;
    logic [31:0]  reg_resp_data;
    logic [15:0]  w_resp_len;
    logic         reg_bt_done;
    logic [7:0]   reg_cmd_evt;
    logic         reg_we_halt;
    logic         reg_give;
    logic         reg_take;
    logic [2:0]   reg_role_dly;
    logic         w_given;
    logic [7:0]   reg_ce2;
    logic         reg_hdr_start;
    logic         reg_hdr_leave;
    logic [5:0]   w_dbg_state;
    logic [5:0]   w_dbg_xfer;

    // Further control signals
    logic         w_ibi_busy;
    logic         w_any_open;
    logic         w_same_hdr;
    logic         w_wait_ok;
    logic         w_wait_end;
    logic         w_cmd_nxt;
    logic         w_to_clr;
    logic         w_hold_byte;
    logic         w_resp_end;
    logic         reg_skip;
    logic [2:0]   reg_wait_age;
    logic         reg_hmode;
    logic         w_in_start;
    logic         w_in_addr;
    logic         w_in_ack;
    logic         w_in_data;
    logic         w_in_nin;
    logic         w_in_daa;
    logic         w_in_hdr;
    logic         w_in_stop;
    logic         w_pg_req;
    logic         reg_pg_req;
    logic         w_rx;
    logic         w_hdr_rd;
    logic         w_str_to;
    logic         w_break;
    fsm_seq_type_def w_aft_st;
    fsm_seq_type_def w_rec_nxt;
    step_type_def w_aft_step;
    step_type_def w_rec_step;
    step_type_def w_start_step;
    step_type_def w_first_step;
    logic         w_has_data;
    logic         w_none_left;
    logic         w_nin_done;
    logic         w_dat_end;
    logic         w_def_nxt;
    logic         w_daa_full;
    logic         w_stop_end;
    logic         w_enter;
    logic         w_prep;
    logic         w_od_end;
    logic         reg_daa_ext;
    logic [3:0]   w_tm_hdr;
    logic [3:0]   w_tm_pp;
    logic         w_last_now;
    logic         w_sft_run;
    logic         w_sft_load;
    logic         w_rx_free;
    logic [31:0]  w_word_nxt;
    logic         w_wcnt_clr;
    logic         w_cnt_up;
    logic         w_rej;
    logic         w_known;
    logic         w_decide;
    logic         reg_info;
    logic         w_srv_note;
    logic         w_srv_late;
    logic         w_srv_tail;
    logic         reg_ibi_tail;
    logic         reg_ibi_busy;
    logic         reg_ibi_fin;
    logic         reg_ibi_frc;
    logic [2:0]   reg_ibi_add;
    logic [5:0]   reg_seg_max;
    logic [5:0]   reg_seg_cnt;
    logic [7:0]   reg_seg_len;
    logic         reg_i2c_ok;
    logic         w_ibi_put;
    logic         w_ibi_cap;
    logic         w_ibi_drop;
    logic         reg_byte_lost;
    logic         reg_daa_ack;
    logic         reg_hand_pg;
    logic         w_ibi_new;
    logic         w_seg_full;
    logic         w_seg_end;
    logic         w_seg_cut;
    logic         w_ibi_sts_nxt;
    logic         w_ibi_dat_nxt;
    logic         w_ibi_tail_nxt;
    logic [7:0]   w_seg_len_nxt;
    logic [31:0]  w_ibi_word;
    logic [7:0]   reg_rxs_adr;
    logic         w_frc_end;
    logic         w_nack_dev;
    logic         w_hdr_bad;
    logic         w_hdr_sok;
    logic         w_refuse;
    logic         w_hand_end;
    logic         reg_given;
    logic         reg_ho_err;
    logic         reg_ho_pre;
    logic         reg_evt_pre;
    logic         reg_ho_ce3;
    logic         reg_acc_ok;
    logic [5:0]   reg_sts_state;
    logic [5:0]   reg_sts_xfer;
    logic         w_srch_end;
    logic         w_unused_in;

    // --------------------------------------------------------------------------------------------
    // Descriptor decoder
    // --------------------------------------------------------------------------------------------
    // The idle engine may take a command: no request of a target comes first, and no open frame has
    // to be closed. Same terms as w_tgt_req and w_close, but without w_quiet twice (depth).
    assign w_may_load = (reg_fsm_cmd_current_state == ENUM_ST_CMD_IDLE) & w_quiet
                      & ~(i_bus_state[2] & w_act & i_bus_en & ~w_any_open & ~reg_skip)
                      & ~(w_any_open & (reg_force | (~i_cfg_run & ~reg_bt)));

    // A command is taken from the queue, or an HDR-BT start that waits
    assign w_load_bt = w_may_load & reg_bt_pend & ~i_sfty_stop;
    // Normal command
    assign w_load    = w_may_load & (~reg_bt_pend & w_cmd_run & w_act & i_cmd_valid);

    // Command words; an HDR-BT command stays in its registers, only its start is kept here
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cmd
      if (!i_rst_n_core) begin
        reg_cmd     <= 64'h0;
        reg_bt      <= 1'b0;
        reg_bt_pend <= 1'b0;
      end else begin
        reg_cmd     <= w_load ? i_cmd_data : reg_cmd;
        reg_bt      <= (w_load | w_load_bt) ? w_load_bt : reg_bt;
        reg_bt_pend <= (i_bt_start | (reg_bt_pend & ~w_load_bt)) & ~i_soft_rst;
      end
    end

    // Fields of the first word
    assign w_attr    = reg_cmd[2:0];
    assign w_mode    = reg_cmd[28:26];
    assign w_dtt     = reg_cmd[25:23];
    assign w_is_reg  = (w_attr == LPARA_ATTR_REG[2:0]);
    assign w_is_imm  = (w_attr == LPARA_ATTR_IMM[2:0]);
    assign w_mode_ok = (w_mode <= LPARA_MODE_LAST[2:0]);
    assign w_bus_i2c = (i_cfg_bus_type == LPARA_BUS_I2C[1:0]);

    // Kind of the transfer; the device type counts only when a device is addressed
    assign w_is_ccc = reg_cmd[15] & w_mode_ok;
    assign w_is_i2c = i_dev_entry[31] & ~w_is_ccc;
    assign w_is_ddr = reg_cmd[15] & (w_mode == LPARA_MODE_DDR[2:0]) & ~w_is_i2c;

    // Direction, defining byte and length of both transfer descriptors
    assign w_imm_def = (w_dtt >= LPARA_DTT_DEFB[2:0]);
    assign w_rnw_in  = reg_cmd[29] & w_is_reg;
    assign w_def_in  = w_is_ccc & (w_is_imm ? w_imm_def : reg_cmd[25]);
    assign w_len_in  = w_is_imm ? {13'h0, w_imm_def ? (w_dtt - LPARA_DTT_DEFB[2:0]) : w_dtt}
                                : reg_cmd[63:48];

    // Checks of the device entry and the length
    assign w_da_ok = i_dev_entry[37] & (i_dev_entry[22:16] != 7'h0);
    assign w_sa_ok = i_dev_entry[37] & (i_dev_entry[6:0] != 7'h0);
    assign w_rd_ok = ~w_rnw_in | (reg_cmd[63:48] != 16'h0);

    // Last table index of an address assignment
    assign w_idx_end = {1'b0, reg_cmd[20:16]} + {2'b00, reg_cmd[29:26]};
    assign w_idx_ok  = (w_idx_end <= PARA_DEV_NUM[5:0]) & (reg_cmd[29:26] != 4'h0);

    // Settings of the bus. A bus declared as pure I3C has no I2C device, so an I2C transfer is
    // refused unless i2c_dev reports one. A segment has 1 to 63 words, so its length fits in the
    // status word.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_setup
      if (!i_rst_n_core) begin
        reg_i2c_ok  <= 1'b0;
        reg_seg_max <= 6'd1;
      end else begin
        reg_i2c_ok  <= i_cfg_i2c_dev | (i_cfg_bus_type != LPARA_BUS_I3C[1:0]);
        reg_seg_max <= (|i_cfg_ibi_seg[7:6]) ? LPARA_SEG_MAX[5:0] : i_cfg_ibi_seg[5:0];
      end
    end

    // Transfer descriptors: program and legality
    always_comb begin : p_com_xfr
      w_xfr_prog  = ENUM_PG_PRIV;
      w_xfr_ok    = 1'b0;
      casez ({w_is_ccc, reg_cmd[14], w_is_ddr, w_is_i2c})
        4'b10??: begin
          w_xfr_prog  = ENUM_PG_BCCC;
          w_xfr_ok    = ~w_bus_i2c & ~reg_cmd[29];
        end
        4'b11??: begin
          w_xfr_prog  = ENUM_PG_DCCC;
          w_xfr_ok    = ~w_bus_i2c & w_da_ok & w_rd_ok & ~i_dev_entry[31];
        end
        4'b0?1?: begin
          w_xfr_prog  = ENUM_PG_HDR;
          w_xfr_ok    = ~w_bus_i2c & w_da_ok & w_rd_ok & ~w_len_in[0] & PARA_EN_HDR_DDR[0];
        end
        4'b0?01: w_xfr_ok    = reg_i2c_ok & w_sa_ok & w_rd_ok & w_mode_ok & ~reg_cmd[15];
        default: w_xfr_ok    = ~w_bus_i2c & w_da_ok & w_rd_ok & w_mode_ok & ~reg_cmd[15];
      endcase
    end

    // Immediate data is only for writes; a defining byte needs a common command code
    assign w_xfr_legal = w_xfr_ok & ~(w_is_imm & (reg_cmd[29] | (w_imm_def & ~w_is_ccc)));

    // Internal control commands: reset pattern, recovery, end-transfer settings, role handoff
    always_comb begin : p_com_int
      w_int_prog  = ENUM_PG_NONE;
      w_int_legal = 1'b0;
      case (reg_cmd[11:8])
        LPARA_SUB_RST[3:0]: begin
          w_int_prog  = ENUM_PG_PATT;
          w_int_legal = ~w_bus_i2c & (reg_cmd[13:12] == 2'b00);
        end
        LPARA_SUB_REC[3:0]: begin
          w_int_prog = ENUM_PG_REC;
          case (reg_cmd[15:12])
            4'h0, 4'h4:             w_int_legal = 1'b1;
            4'h1, 4'h2, 4'h5, 4'h7: w_int_legal = ~w_bus_i2c;
            default:                w_int_legal = 1'b0;
          endcase
        end
        LPARA_SUB_ENDX[3:0]: w_int_legal = (reg_cmd[15:12] == 4'h1) & PARA_EN_HDR_DDR[0];
        LPARA_SUB_HAND[3:0]: begin
          w_int_prog  = ENUM_PG_HAND;
          w_int_legal = PARA_EN_HANDOFF[0] & ~w_bus_i2c & w_da_ok & ~i_cfg_acr_op;
        end
        default: w_int_legal = 1'b0;
      endcase
    end

    // All descriptors
    always_comb begin : p_com_dec
      w_dec_prog  = ENUM_PG_NONE;
      w_dec_legal = 1'b0;
      casez ({reg_bt, w_attr})
        4'b1???: begin
          w_dec_prog  = ENUM_PG_HDR;
          w_dec_legal = ~w_bus_i2c & ~i_bt_cmd[47] & w_act & PARA_EN_HDR_BT[0];
        end
        {1'b0, LPARA_ATTR_REG[2:0]}, {1'b0, LPARA_ATTR_IMM[2:0]}: begin
          w_dec_prog  = w_xfr_prog;
          w_dec_legal = w_xfr_legal & ~w_ver_bad;
        end
        {1'b0, LPARA_ATTR_ASG[2:0]}: begin
          w_dec_prog  = reg_cmd[14] ? ENUM_PG_DASA : ENUM_PG_DAA;
          w_dec_legal = ~w_bus_i2c & reg_idx_ok & w_da_ok
                      & ((reg_cmd[14:7] == LPARA_CCC_DAA[7:0])
                       | ((reg_cmd[14:7] == LPARA_CCC_DASA[7:0]) & w_sa_ok));
        end
        {1'b0, LPARA_ATTR_INT[2:0]}: begin
          w_dec_prog  = w_int_prog;
          w_dec_legal = w_int_legal & ~w_ver_bad;
        end
        default: w_dec_legal = 1'b0;
      endcase
    end

    // Version 1.0 has no HDR-DDR of this set, no defining byte and no end-transfer settings
    assign w_ver_bad = (i_ver_eff == 2'd0) & ~reg_bt
                     & (((w_is_reg | w_is_imm) & (w_is_ddr | w_def_in))
                      | ((w_attr == LPARA_ATTR_INT[2:0]) & (reg_cmd[11:8] == LPARA_SUB_ENDX[3:0])));

    // Speed: SDR0 to SDR4, or the three I2C speeds; HDR-DDR runs at SDR0
    always_comb begin : p_com_rate
      w_rate_in = LPARA_TM_SDR0[3:0];
      casez ({reg_bt, w_is_reg | w_is_imm, w_is_i2c, w_is_ddr})
        4'b1???: w_rate_in = {1'b0, i_bt_cmd[7:5]} + LPARA_TM_SDR0[3:0];
        4'b0100: w_rate_in = {1'b0, w_mode} + LPARA_TM_SDR0[3:0];
        4'b011?: begin
          case (w_mode)
            3'd0:    w_rate_in = LPARA_TM_FM[3:0];
            3'd1:    w_rate_in = LPARA_TM_FMP[3:0];
            default: w_rate_in = LPARA_TM_SM[3:0];
          endcase
        end
        default: w_rate_in = w_bus_i2c ? LPARA_TM_FM[3:0] : LPARA_TM_SDR0[3:0];
      endcase
    end

    // Decoded fields: captured while the command is loaded and stable after that
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_dec
      if (!i_rst_n_core) begin
        reg_cprog     <= ENUM_PG_NONE;
        reg_legal     <= 1'b0;
        reg_idx_ok    <= 1'b0;
        reg_ver_bad   <= 1'b0;
        reg_rnw       <= 1'b0;
        reg_has_def   <= 1'b0;
        reg_i2c       <= 1'b0;
        reg_toc       <= 1'b1;
        reg_sre       <= 1'b0;
        reg_imm       <= 1'b0;
        reg_len       <= 16'h0;
        reg_rate      <= LPARA_TM_SDR0[3:0];
        reg_rec_pulse <= 1'b0;
        reg_rec_exit  <= 1'b0;
      end else if (reg_fsm_cmd_current_state == ENUM_ST_CMD_LOAD) begin
        reg_cprog     <= w_dec_prog;
        reg_legal     <= w_dec_legal;
        reg_idx_ok    <= w_idx_ok;
        reg_ver_bad   <= w_ver_bad;
        reg_rnw       <= reg_bt ? i_bt_cmd[1] : w_rnw_in;
        reg_has_def   <= w_def_in & ~reg_bt;
        reg_i2c       <= w_is_i2c & ~reg_bt & (w_is_reg | w_is_imm);
        reg_toc       <= reg_bt ? ~i_bt_cmd[0] : (reg_cmd[31] | ~(w_is_reg | w_is_imm));
        reg_sre       <= reg_cmd[24] & w_is_reg & ~w_is_i2c;
        reg_imm       <= w_is_imm & ~reg_bt;
        reg_len       <= reg_bt ? i_bt_cmd[62:47] : w_len_in;
        reg_rate      <= w_rate_in;
        reg_rec_pulse <= (reg_cmd[15:12] != 4'h4) & (reg_cmd[15:12] != 4'h5);
        reg_rec_exit  <= (reg_cmd[15:12] == 4'h2) | (reg_cmd[15:12] == 4'h5)
                       | (reg_cmd[15:12] == 4'h7);
      end
    end

    // End-transfer settings for HDR-DDR, valid until the next STOP
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_endx
      if (!i_rst_n_core)
        reg_end_cfg <= 3'b000;
      else if ((reg_fsm_cmd_current_state == ENUM_ST_CMD_RESP) & (reg_cprog == ENUM_PG_NONE)
               & reg_legal)
        reg_end_cfg <= {&reg_cmd[23:22], ~reg_cmd[21], ~reg_cmd[20]};
      else
        reg_end_cfg <= reg_end_cfg & {3{~(w_done & (reg_op == ENUM_OP_STOP))}};
    end

    // --------------------------------------------------------------------------------------------
    // Device table access: the entry is valid two cycles after a new index or address
    // --------------------------------------------------------------------------------------------
    assign w_age_clr = w_load | w_load_bt | w_srv_ans | w_daa_more
                     | (reg_search & w_srch_end);
    // The address search ends with the service of the target
    assign w_srch_end = ~w_pg_srv | w_seq_idle;
    // Entry valid flag
    assign w_ent_ok  = reg_age[1];

    // Index, search address and age
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_dev
      if (!i_rst_n_core) begin
        reg_idx    <= 5'h0;
        reg_search <= 1'b0;
        reg_saddr  <= 7'h0;
        reg_age    <= 3'h0;
      end else begin
        reg_idx    <= w_load ? i_cmd_data[20:16] : (reg_idx + {4'h0, w_daa_more});
        reg_search <= w_srv_ans | (reg_search & ~w_srch_end);
        reg_saddr  <= w_srv_ans ? reg_rxs[6:0] : reg_saddr;
        reg_age    <= w_age_clr ? 3'h0 : {reg_age[1:0], 1'b1};
      end
    end

    // Table port
    assign o_dev_search = reg_search;
    assign o_dev_idx    = reg_idx;
    assign o_dev_addr   = reg_saddr;

    // --------------------------------------------------------------------------------------------
    // Start levels: the smaller one of the message length and the programmed level
    // --------------------------------------------------------------------------------------------
    assign w_start_lvl  = reg_rnw ? i_rx_start_lvl : i_tx_start_lvl;
    assign w_left_words = {1'b0, reg_left[15:2]} + {14'h0, |reg_left[1:0]};

    // Registered compares
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_lvl
      if (!i_rst_n_core) begin
        reg_words  <= 9'h0;
        reg_lvl_ok <= 1'b0;
        reg_need   <= 9'h0;
        reg_blk_ok <= 1'b0;
      end else begin
        reg_words  <= ((|reg_len[15:10]) | (reg_len[9:0] > {w_start_lvl[7:0], 2'b00}))
                    ? w_start_lvl : ({1'b0, reg_len[9:2]} + {8'h0, |reg_len[1:0]});
        reg_lvl_ok <= reg_rnw ? (i_rx_free >= reg_words)
                              : ((i_tx_level >= reg_words) | reg_imm);
        reg_need   <= (w_left_words > {6'h0, LPARA_BLK_WORDS[8:0]}) ? LPARA_BLK_WORDS[8:0]
                                                                    : w_left_words[8:0];
        reg_blk_ok <= reg_rnw ? ((i_rx_free >= reg_need) & ~reg_rx_pend)
                              : ((i_tx_level + {8'h0, reg_wvld}) >= reg_need);
      end
    end

    // --------------------------------------------------------------------------------------------
    // Command engine
    // --------------------------------------------------------------------------------------------
    // Settings that let commands run, and the reasons to end a transfer early
    assign w_act     = (i_role_state == LPARA_ROLE_ACT[2:0]);
    // Both abort bits of the host interface end the running transfer
    assign w_cfg_abort = i_cfg_hc_abort | i_cfg_pio_abort;

    // Conditions that end a transfer or let a command start
    assign w_abort   = w_cfg_abort | (reg_bt & i_bt_cmd[63]);
    assign w_kill    = ~i_bus_en | ~w_act;
    assign w_cmd_run = i_cfg_run & i_bus_en & ~w_cfg_abort & ~i_sfty_stop;

    // Nothing of the last frame is left
    assign w_seq_idle = (reg_fsm_seq_current_state == ENUM_ST_SEQ_IDLE);
    assign w_ibi_busy = reg_ibi_busy;
    assign w_quiet    = w_seq_idle & ~reg_rx_pend & ~w_ibi_busy;
    assign w_any_open = reg_open | reg_hdr_open;

    // A refused request may not keep a command from running: the command goes first once
    assign w_tgt_req = i_bus_state[2] & w_act & i_bus_en & w_quiet & ~w_any_open & ~reg_skip;

    // The open frame does not fit the next command: other HDR mode, or a recovery
    assign w_same_hdr  = reg_hdr_open & (reg_cprog == ENUM_PG_HDR) & (reg_hmode == reg_bt);
    assign w_wrong_hdr = (reg_hdr_open & ~w_same_hdr) | (reg_open & (reg_cprog == ENUM_PG_REC));

    // Start of a frame for the command, and for a request on an idle bus
    assign w_wait_ok = (reg_fsm_cmd_current_state == ENUM_ST_CMD_WAIT) & reg_wait_age[2] & w_quiet
                     & ~reg_force & (reg_cprog != ENUM_PG_NONE);
    // Command start
    assign w_go_cmd  = w_wait_ok & ~w_tgt_req & ~w_wrong_hdr & reg_lvl_ok;
    // Request start
    assign w_go_srv  = w_tgt_req & ((reg_fsm_cmd_current_state == ENUM_ST_CMD_IDLE) | w_wait_ok);

    // An open frame is closed when no command may follow, after an error, and before a command
    // that does not fit
    always_comb begin : p_com_close
      w_close = 1'b0;
      case (reg_fsm_cmd_current_state)
        ENUM_ST_CMD_IDLE: w_close = w_quiet & w_any_open & (reg_force | (~i_cfg_run & ~reg_bt));
        ENUM_ST_CMD_WAIT: w_close = w_wait_ok & w_wrong_hdr;
        ENUM_ST_CMD_RESP: w_close = w_quiet & w_any_open & (reg_err != 4'h0);
        default:          w_close = 1'b0;
      endcase
    end

    // An open frame waits for its next command or data
    assign w_open_wait = w_any_open & w_seq_idle;

    // The response may be written: all data moved and no frame left after an error
    assign w_resp_ok = w_quiet & ~w_rx_flush & ~w_close & ~(w_any_open & (reg_err != 4'h0))
                     & (reg_bt | ~i_resp_full);

    // State register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_fsm_cmd
      if (!i_rst_n_core)
        reg_fsm_cmd_current_state <= ENUM_ST_CMD_IDLE;
      else if (i_soft_rst)
        reg_fsm_cmd_current_state <= ENUM_ST_CMD_IDLE;
      else
        reg_fsm_cmd_current_state <= w_fsm_cmd_nxt_state;
    end

    // Next state
    always_comb begin : p_com_fsm_cmd
      w_fsm_cmd_nxt_state = reg_fsm_cmd_current_state;
      case (reg_fsm_cmd_current_state)
        ENUM_ST_CMD_IDLE: begin
          casez ({w_go_srv, w_load | w_load_bt, w_close & reg_by_to & i_cfg_halt_to})
            3'b1??:  w_fsm_cmd_nxt_state = ENUM_ST_CMD_SERVE;
            3'b01?:  w_fsm_cmd_nxt_state = ENUM_ST_CMD_LOAD;
            3'b001:  w_fsm_cmd_nxt_state = ENUM_ST_CMD_HALT;
            default: w_fsm_cmd_nxt_state = ENUM_ST_CMD_IDLE;
          endcase
        end
        ENUM_ST_CMD_LOAD: begin
          if (reg_age[2])
            w_fsm_cmd_nxt_state = reg_legal ? ENUM_ST_CMD_WAIT : ENUM_ST_CMD_RESP;
        end
        ENUM_ST_CMD_WAIT: begin
          casez ({w_wait_end, w_go_srv, w_go_cmd})
            3'b1??:  w_fsm_cmd_nxt_state = ENUM_ST_CMD_RESP;
            3'b01?:  w_fsm_cmd_nxt_state = ENUM_ST_CMD_SERVE;
            3'b001:  w_fsm_cmd_nxt_state = ENUM_ST_CMD_RUN;
            default: w_fsm_cmd_nxt_state = ENUM_ST_CMD_WAIT;
          endcase
        end
        ENUM_ST_CMD_RUN: begin
          case ({w_hdr_lost, w_seq_idle})
            2'b10, 2'b11: w_fsm_cmd_nxt_state = ENUM_ST_CMD_SERVE;
            2'b01:        w_fsm_cmd_nxt_state = ENUM_ST_CMD_RESP;
            default:      w_fsm_cmd_nxt_state = ENUM_ST_CMD_RUN;
          endcase
        end
        ENUM_ST_CMD_SERVE: begin
          if (w_quiet)
            w_fsm_cmd_nxt_state = reg_hold ? ENUM_ST_CMD_WAIT : ENUM_ST_CMD_IDLE;
        end
        ENUM_ST_CMD_RESP: begin
          case ({w_resp_ok, (reg_err != 4'h0) & ~reg_bt})
            2'b10:   w_fsm_cmd_nxt_state = ENUM_ST_CMD_IDLE;
            2'b11:   w_fsm_cmd_nxt_state = ENUM_ST_CMD_HALT;
            default: w_fsm_cmd_nxt_state = ENUM_ST_CMD_RESP;
          endcase
        end
        ENUM_ST_CMD_HALT: begin
          if (reg_halt_seen & ~i_cfg_halted)
            w_fsm_cmd_nxt_state = ENUM_ST_CMD_IDLE;
        end
        default: w_fsm_cmd_nxt_state = ENUM_ST_CMD_IDLE;
      endcase
    end

    // The wait ends without a frame: abort, time-out, or a command that needs no frame
    assign w_wait_end = (reg_fsm_cmd_current_state == ENUM_ST_CMD_WAIT) & w_seq_idle
                      & (reg_force | (reg_cprog == ENUM_PG_NONE));

    // A command waits behind a refused request
    always_comb begin : p_com_cmd_nxt
      w_cmd_nxt = 1'b1;
      case (reg_fsm_cmd_current_state)
        ENUM_ST_CMD_IDLE: w_cmd_nxt = (w_cmd_run & i_cmd_valid) | reg_bt_pend;
        ENUM_ST_CMD_WAIT: w_cmd_nxt = reg_lvl_ok | ~reg_wait_age[2];
        default:          w_cmd_nxt = 1'b1;
      endcase
    end

    // Flags of the command engine
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cmd_flags
      if (!i_rst_n_core) begin
        reg_hold      <= 1'b0;
        reg_skip      <= 1'b0;
        reg_wait_age  <= 3'h0;
        reg_halt_seen <= 1'b0;
        reg_open_wait <= 1'b0;
      end else begin
        reg_hold      <= (reg_hold | w_hdr_lost | (w_go_srv & w_wait_ok))
                       & (reg_fsm_cmd_current_state != ENUM_ST_CMD_IDLE) & ~w_go_cmd;
        reg_skip      <= (reg_skip | ((reg_fsm_cmd_current_state == ENUM_ST_CMD_SERVE) & w_quiet
                                      & ~reg_acc)) & w_cmd_nxt & ~w_go_cmd & ~i_soft_rst;
        reg_wait_age  <= (reg_fsm_cmd_current_state == ENUM_ST_CMD_WAIT) ? {reg_wait_age[1:0], 1'b1}
                                                                         : 3'h0;
        reg_halt_seen <= (reg_halt_seen | i_cfg_halted)
                       & (reg_fsm_cmd_current_state == ENUM_ST_CMD_HALT);
        reg_open_wait <= w_open_wait & ~i_cmd_valid
                       & (reg_fsm_cmd_current_state == ENUM_ST_CMD_IDLE);
      end
    end

    // The command leaves the queue when it is loaded
    assign o_cmd_ready = w_load;
    // Busy flag for the host interface
    assign o_ctrl_busy = ((reg_fsm_cmd_current_state != ENUM_ST_CMD_IDLE)
                          & (reg_fsm_cmd_current_state != ENUM_ST_CMD_HALT))
                       | ~w_seq_idle | w_any_open | reg_bt_pend;

    // --------------------------------------------------------------------------------------------
    // Forced end: abort, bus off, or the stall limit
    // --------------------------------------------------------------------------------------------
    // SCL is held low by this module, by the HDR engine, or by a frame that waits
    assign w_stall_run = w_open_wait | w_hold_byte
                       | (i_hdr_stall & (reg_fsm_seq_current_state == ENUM_ST_SEQ_HDR));
    // The time-out flag is valid until the next command or frame
    assign w_to_clr    = w_load | w_load_bt | w_go_cmd | w_go_srv | i_soft_rst
                       | (~w_any_open & w_seq_idle);

    // Stall timer in microseconds
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_stall
      if (!i_rst_n_core) begin
        reg_tmr <= 14'h0;
        reg_to  <= 1'b0;
      end else begin
        reg_tmr <= (w_stall_run & ~w_go_cmd) ? (reg_tmr + {13'h0, i_tick & ~reg_to}) : 14'h0;
        reg_to  <= (reg_to | (w_stall_run & (reg_tmr >= i_cfg_stall_limit))) & ~w_to_clr;
      end
    end

    // Registered request to end the transfer; an abort does not cut the service of a target
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_force
      if (!i_rst_n_core) begin
        reg_force <= 1'b0;
        reg_by_to <= 1'b0;
      end else begin
        reg_force <= (reg_to & ~w_to_clr) | w_kill | (w_abort & (w_seq_idle | ~w_pg_srv));
        reg_by_to <= reg_to & ~w_to_clr & ~w_kill & ~w_abort;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Transfer sequencer: decoded state
    // --------------------------------------------------------------------------------------------
    assign w_in_start = (reg_fsm_seq_current_state == ENUM_ST_SEQ_START);
    assign w_in_addr  = (reg_fsm_seq_current_state == ENUM_ST_SEQ_ADDR);
    assign w_in_ack   = (reg_fsm_seq_current_state == ENUM_ST_SEQ_ACK);
    assign w_in_data  = (reg_fsm_seq_current_state == ENUM_ST_SEQ_DATA);
    assign w_in_nin   = (reg_fsm_seq_current_state == ENUM_ST_SEQ_NINTH);
    assign w_in_daa   = (reg_fsm_seq_current_state == ENUM_ST_SEQ_DAA);
    assign w_in_hdr   = (reg_fsm_seq_current_state == ENUM_ST_SEQ_HDR);
    assign w_in_stop  = (reg_fsm_seq_current_state == ENUM_ST_SEQ_STOP);

    // Program groups: service of a target, data from the queues, one data byte
    assign w_pg_req  = reg_pg_req;
    assign w_pg_srv  = reg_pg_srv;
    assign w_word_pg = reg_word_pg;
    // One data byte that does not come from a queue
    assign w_one_pg  = reg_one_pg;

    // The addressed device is an I2C device
    assign w_i2c_ph  = reg_i2c & ~w_pg_srv & (reg_kind == ENUM_KD_DEV);
    // Direction of the data phase
    assign w_rx      = (reg_phs == ENUM_PH_DATA)
                     & (w_pg_req | reg_hand_pg | (w_word_pg & reg_rnw));
    // Direction of the header
    assign w_hdr_rd  = (reg_kind == ENUM_KD_DAA) | ((reg_kind == ENUM_KD_DEV)
                     & (reg_hand_pg | (w_word_pg & reg_rnw)));

    // Ends of an operation, a byte and a bit with a wrong read-back
    assign w_done     = i_bit_done & reg_act;
    assign w_byte_end = w_done & (w_in_addr | w_in_data) & (reg_bcnt[2:0] == LPARA_BIT_LAST[2:0]);
    assign w_mis      = w_done & (reg_op == ENUM_OP_BIT) & (reg_mode == ENUM_MODE_PP)
                      & (i_bit_rdata != reg_data[0]);

    // A target won the header: a released bit was read as 0
    assign w_lost_now = w_done & w_in_addr & reg_od & ~w_bus_i2c & reg_data[0] & ~i_bit_rdata;
    assign w_lost_any = reg_rel | w_lost_now;
    assign w_srv_ans  = w_byte_end & w_in_addr & w_lost_any & ~w_mis;
    assign w_hdr_lost = w_srv_ans & ~w_pg_req;

    // The frame ends outside of a normal STOP
    assign w_str_to = i_bus_state[3] & reg_act;
    // START that was not taken yet and is not wanted any more
    assign w_cancel = reg_bit_vld & ~i_bit_ready & w_in_start & ~reg_open & reg_force;
    // All three
    assign w_break  = (i_bit_arb_lost & reg_act) | w_str_to | w_cancel;

    // --------------------------------------------------------------------------------------------
    // Transfer sequencer: next step after each event
    // --------------------------------------------------------------------------------------------
    // End of a frame: STOP, or an open frame for the next command
    assign w_stop_pol = w_pg_srv ? ~(reg_hold & reg_lvl_ok & ~reg_force & (reg_err == 4'h0))
                                 : (reg_toc | (reg_err != 4'h0));
    // State after the end
    assign w_end_st   = w_stop_pol ? ENUM_ST_SEQ_STOP : ENUM_ST_SEQ_IDLE;

    // Recovery: what follows the clock pulses. The last pulse has already made the START: SCL must
    // not fall again while SDA is only released, because the target may send a 0 next (REQ-IF-003)
    assign w_aft_st   = reg_rec_exit ? ENUM_ST_SEQ_START : ENUM_ST_SEQ_STOP;
    assign w_aft_step = reg_rec_exit ? ENUM_SB_PATT : ENUM_SB_START;
    // Pulses end when SDA is high, or after the last pulse
    assign w_rec_done = w_done & w_in_start & (reg_step == ENUM_SB_PULSE) & i_bit_rdata;
    assign w_rec_fail = w_done & w_in_start & (reg_step == ENUM_SB_PULSE) & ~i_bit_rdata
                      & (reg_bcnt == LPARA_PULSE_LAST[6:0]);

    // Steps of a recovery
    always_comb begin : p_com_rec
      w_rec_nxt  = ENUM_ST_SEQ_STOP;
      w_rec_step = reg_step;
      case (reg_step)
        ENUM_SB_OPEN: begin
          w_rec_nxt  = reg_rec_pulse ? ENUM_ST_SEQ_START : w_aft_st;
          w_rec_step = reg_rec_pulse ? ENUM_SB_PULSE : w_aft_step;
        end
        ENUM_SB_PULSE: begin
          case ({w_rec_done, w_rec_fail})
            2'b10, 2'b11: begin
              w_rec_nxt  = w_aft_st;
              w_rec_step = w_aft_step;
            end
            2'b01:   w_rec_nxt = ENUM_ST_SEQ_STOP;
            default: w_rec_nxt = ENUM_ST_SEQ_START;
          endcase
        end
        default: w_rec_nxt = ENUM_ST_SEQ_STOP;
      endcase
    end

    // After a START, pattern, pulse or open operation
    always_comb begin : p_com_start_nxt
      w_start_nxt  = ENUM_ST_SEQ_ADDR;
      w_start_step = reg_step;
      casez ({reg_exit, reg_prog == ENUM_PG_PATT, reg_prog == ENUM_PG_REC})
        3'b1??: w_start_nxt = ENUM_ST_SEQ_STOP;
        3'b01?: begin
          w_start_nxt  = ((reg_step == ENUM_SB_PATT) | (reg_phs == ENUM_PH_CODE))
                       ? ENUM_ST_SEQ_START : ENUM_ST_SEQ_STOP;
          w_start_step = (reg_step == ENUM_SB_PATT) ? ENUM_SB_START : ENUM_SB_PATT;
        end
        3'b001: begin
          w_start_nxt  = w_rec_nxt;
          w_start_step = w_rec_step;
        end
        default: w_start_nxt = ENUM_ST_SEQ_ADDR;
      endcase
    end

    // Retry count of the device entry
    assign w_retry_ok = ~w_pg_srv & (reg_retry < i_dev_entry[30:29]) & ~reg_force;
    // Something follows the header of the device
    assign w_has_data = w_one_pg | ~w_none_left;
    // No byte is left; a single-byte program has only one
    assign w_none_left = reg_none_left;

    // After an acknowledge bit
    always_comb begin : p_com_ack_nxt
      w_ack_nxt = w_end_st;
      casez ({w_pg_req, i_bit_rdata, reg_kind})
        {1'b1, 1'b?, 2'b??}: begin
          case ({reg_acc & reg_pay, reg_dis})
            2'b10, 2'b11: w_ack_nxt = ENUM_ST_SEQ_DATA;
            2'b01:        w_ack_nxt = ENUM_ST_SEQ_START;
            default:      w_ack_nxt = w_end_st;
          endcase
        end
        {1'b0, 1'b1, ENUM_KD_BC}:  w_ack_nxt = ENUM_ST_SEQ_START;
        {1'b0, 1'b1, ENUM_KD_DAA}: w_ack_nxt = w_end_st;
        {1'b0, 1'b1, ENUM_KD_DEV}: w_ack_nxt = w_retry_ok ? ENUM_ST_SEQ_START
                                            : (w_pg_srv ? w_end_st : ENUM_ST_SEQ_STOP);
        {1'b0, 1'b0, ENUM_KD_BC}: begin
          case ({reg_force, reg_prog == ENUM_PG_PRIV})
            2'b01:   w_ack_nxt = ENUM_ST_SEQ_START;
            2'b00:   w_ack_nxt = ENUM_ST_SEQ_DATA;
            default: w_ack_nxt = ENUM_ST_SEQ_STOP;
          endcase
        end
        {1'b0, 1'b0, ENUM_KD_DAA}: w_ack_nxt = ENUM_ST_SEQ_DAA;
        {1'b0, 1'b0, ENUM_KD_DEV}: begin
          case ({reg_force & ~w_hdr_rd, w_has_data})
            2'b01:   w_ack_nxt = ENUM_ST_SEQ_DATA;
            2'b00:   w_ack_nxt = w_end_st;
            default: w_ack_nxt = ENUM_ST_SEQ_STOP;
          endcase
        end
        default: w_ack_nxt = ENUM_ST_SEQ_STOP;
      endcase
    end

    // After the command code and the defining byte
    always_comb begin : p_com_code_nxt
      w_code_nxt = ENUM_ST_SEQ_START;
      case (reg_prog)
        ENUM_PG_BCCC: w_code_nxt = w_none_left ? w_end_st : ENUM_ST_SEQ_DATA;
        ENUM_PG_DISB: w_code_nxt = ENUM_ST_SEQ_DATA;
        ENUM_PG_HDR:  w_code_nxt = ENUM_ST_SEQ_HDR;
        default:      w_code_nxt = ENUM_ST_SEQ_START;
      endcase
    end

    // Results of a ninth bit
    assign w_nin_done = w_done & w_in_nin;
    assign w_i2c_nack = w_nin_done & w_i2c_ph & ~w_rx & i_bit_rdata;
    assign w_ended    = w_rx & ~w_i2c_ph & ~i_bit_rdata;
    assign w_fail     = w_mis | w_i2c_nack | reg_forced_l;
    assign w_dat_end  = w_nin_done & (reg_phs == ENUM_PH_DATA) & (w_ended | reg_last_l);
    assign w_short    = w_dat_end & w_word_pg & w_ended & ~w_none_left & reg_sre;
    assign w_def_nxt = (reg_phs == ENUM_PH_CODE) & reg_has_def & w_word_pg
                      & (reg_prog != ENUM_PG_HDR);

    // One more device got its address
    assign w_daa_more = (w_nin_done & (reg_prog == ENUM_PG_DASA) & (reg_phs == ENUM_PH_DATA) & ~w_fail)
                      | (w_done & w_in_daa & reg_daa_ack & ~i_bit_rdata);

    // After a ninth bit
    always_comb begin : p_com_nin_nxt
      w_nin_nxt = ENUM_ST_SEQ_DATA;
      casez ({w_fail, w_def_nxt, reg_phs == ENUM_PH_DATA, w_ended | reg_last_l})
        4'b1???: w_nin_nxt = ENUM_ST_SEQ_STOP;
        4'b01??: w_nin_nxt = ENUM_ST_SEQ_DATA;
        4'b000?: w_nin_nxt = w_code_nxt;
        4'b0011: w_nin_nxt = ((reg_prog == ENUM_PG_DASA) & (reg_count != 4'h1)) ? ENUM_ST_SEQ_START
                                                                               : w_end_st;
        default: w_nin_nxt = ENUM_ST_SEQ_DATA;
      endcase
    end

    // During the address assignment: 64 bits, address and parity, acknowledge. With no address left
    // the frame ends after the 64 bits, when no target drives SDA.
    assign w_daa_full = w_in_daa & (reg_bcnt == LPARA_DAA_ADDR[6:0] - 7'h1) & (reg_count == 4'h0);

    // After each bit of the address assignment
    always_comb begin : p_com_daa_nxt
      w_daa_nxt = ENUM_ST_SEQ_DAA;
      casez ({w_daa_full, reg_daa_ack, i_bit_rdata ? reg_daa_try : reg_force})
        3'b1??:  w_daa_nxt = ENUM_ST_SEQ_STOP;
        3'b011:  w_daa_nxt = ENUM_ST_SEQ_STOP;
        3'b010:  w_daa_nxt = ENUM_ST_SEQ_START;
        default: w_daa_nxt = ENUM_ST_SEQ_DAA;
      endcase
    end

    // STOP has been sent, or the frame was already lost
    assign w_stop_end = w_in_stop & (w_done | (reg_lost & ~reg_act));

    // State register; a lost frame goes to the STOP state from every state
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_fsm_seq
      if (!i_rst_n_core)
        reg_fsm_seq_current_state <= ENUM_ST_SEQ_IDLE;
      else if (i_soft_rst)
        reg_fsm_seq_current_state <= ENUM_ST_SEQ_IDLE;
      else
        reg_fsm_seq_current_state <= w_break ? ENUM_ST_SEQ_STOP : w_fsm_seq_nxt_state;
    end

    // Next state
    always_comb begin : p_com_fsm_seq
      w_fsm_seq_nxt_state = reg_fsm_seq_current_state;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_IDLE: begin
          case ({w_go_cmd | w_go_srv, w_close})
            2'b10, 2'b11: w_fsm_seq_nxt_state = (w_go_cmd & w_same_hdr) ? ENUM_ST_SEQ_HDR
                                                                       : ENUM_ST_SEQ_START;
            2'b01:        w_fsm_seq_nxt_state = reg_hdr_open ? ENUM_ST_SEQ_HDR : ENUM_ST_SEQ_STOP;
            default:      w_fsm_seq_nxt_state = ENUM_ST_SEQ_IDLE;
          endcase
        end
        ENUM_ST_SEQ_START: begin
          if (w_done)
            w_fsm_seq_nxt_state = w_start_nxt;
        end
        ENUM_ST_SEQ_ADDR, ENUM_ST_SEQ_DATA: begin
          case ({w_mis, w_byte_end})
            2'b10, 2'b11: w_fsm_seq_nxt_state = ENUM_ST_SEQ_STOP;
            2'b01:        w_fsm_seq_nxt_state = w_in_addr ? ENUM_ST_SEQ_ACK : ENUM_ST_SEQ_NINTH;
            default:      w_fsm_seq_nxt_state = reg_fsm_seq_current_state;
          endcase
        end
        ENUM_ST_SEQ_ACK: begin
          if (w_done)
            w_fsm_seq_nxt_state = w_ack_nxt;
        end
        ENUM_ST_SEQ_NINTH: begin
          if (w_done)
            w_fsm_seq_nxt_state = w_nin_nxt;
        end
        ENUM_ST_SEQ_DAA: begin
          if (w_done)
            w_fsm_seq_nxt_state = w_daa_nxt;
        end
        ENUM_ST_SEQ_HDR: begin
          if (i_hdr_done)
            w_fsm_seq_nxt_state = i_hdr_kept ? ENUM_ST_SEQ_IDLE : ENUM_ST_SEQ_STOP;
        end
        ENUM_ST_SEQ_STOP: begin
          if (w_stop_end)
            w_fsm_seq_nxt_state = ENUM_ST_SEQ_IDLE;
        end
        default: w_fsm_seq_nxt_state = ENUM_ST_SEQ_IDLE;
      endcase
    end

    // The broadcast header comes first when it is requested, and after a direct command code
    assign w_need_bc = ~w_bus_i2c & (reg_ccc_open | (i_cfg_iba_inc & ~reg_open & ~reg_i2c));

    // First step of a command
    always_comb begin : p_com_first_step
      w_first_step = ENUM_SB_START;
      case (reg_cprog)
        ENUM_PG_PATT: w_first_step = reg_open ? ENUM_SB_PATT : ENUM_SB_START;
        ENUM_PG_REC:  w_first_step = ENUM_SB_OPEN;
        default:      w_first_step = ENUM_SB_START;
      endcase
    end

    // Program, header kind, byte phase and step of the next state
    always_comb begin : p_com_attr
      w_nxt_prog = reg_prog;
      w_nxt_kind = reg_kind;
      w_nxt_phs  = reg_phs;
      w_nxt_step = reg_step;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_IDLE: begin
          w_nxt_phs = ENUM_PH_CODE;
          case ({w_go_srv, w_go_cmd})
            2'b10, 2'b11: begin
              w_nxt_prog = ENUM_PG_SRV;
              w_nxt_kind = ENUM_KD_REL;
              w_nxt_step = ENUM_SB_START;
            end
            2'b01: begin
              w_nxt_prog = reg_cprog;
              w_nxt_kind = ((reg_cprog == ENUM_PG_PRIV) & ~w_need_bc) ? ENUM_KD_DEV : ENUM_KD_BC;
              w_nxt_step = w_first_step;
            end
            default: w_nxt_prog = reg_prog;
          endcase
        end
        ENUM_ST_SEQ_START: begin
          w_nxt_step = w_done ? w_start_step : reg_step;
          w_nxt_phs  = (w_done & (reg_prog == ENUM_PG_PATT) & (reg_step == ENUM_SB_PATT))
                     ? ENUM_PH_DATA : reg_phs;
        end
        ENUM_ST_SEQ_ADDR: w_nxt_prog = w_srv_ans ? ENUM_PG_SRV : reg_prog;
        ENUM_ST_SEQ_ACK: begin
          case ({w_done, w_pg_req})
            2'b11: begin
              w_nxt_phs  = reg_dis ? ENUM_PH_CODE : ENUM_PH_DATA;
              w_nxt_kind = ENUM_KD_BC;
              w_nxt_step = ENUM_SB_START;
              w_nxt_prog = reg_dis ? (reg_dis_bc ? ENUM_PG_DISB : ENUM_PG_DISD) : ENUM_PG_SRV;
            end
            2'b10: begin
              w_nxt_phs  = (reg_kind == ENUM_KD_DEV) ? ENUM_PH_DATA : ENUM_PH_CODE;
              w_nxt_kind = (reg_prog == ENUM_PG_PRIV) ? ENUM_KD_DEV : reg_kind;
              w_nxt_step = w_ce2 ? ENUM_SB_PATT : ENUM_SB_START;
            end
            default: w_nxt_phs = reg_phs;
          endcase
        end
        ENUM_ST_SEQ_NINTH: begin
          case ({w_done, w_def_nxt})
            2'b11: w_nxt_phs = ENUM_PH_DEFB;
            2'b10: begin
              w_nxt_phs  = ENUM_PH_DATA;
              w_nxt_kind = (reg_prog == ENUM_PG_DAA) ? ENUM_KD_DAA : ENUM_KD_DEV;
              w_nxt_step = ENUM_SB_START;
            end
            default: w_nxt_phs = reg_phs;
          endcase
        end
        ENUM_ST_SEQ_DAA: w_nxt_step = ENUM_SB_START;
        default:         w_nxt_phs = reg_phs;
      endcase
    end

    // A new state or a new step begins: the next state or the next step differs from the present
    // one.
    // It is written with the exit condition of each state, so no path passes the next state decoder
    // and a compare after it (depth)
    always_comb begin : p_com_enter
      w_enter = 1'b1;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_IDLE:                    w_enter = w_go_cmd | w_go_srv | w_close;
        ENUM_ST_SEQ_START:                   w_enter = w_done & ((w_start_nxt != ENUM_ST_SEQ_START)
                                                               | (w_start_step != reg_step));
        ENUM_ST_SEQ_ADDR, ENUM_ST_SEQ_DATA:  w_enter = w_mis | w_byte_end;
        ENUM_ST_SEQ_ACK, ENUM_ST_SEQ_NINTH:  w_enter = w_done;
        ENUM_ST_SEQ_DAA:                     w_enter = (w_done & (w_daa_nxt != ENUM_ST_SEQ_DAA))
                                                     | (reg_step != ENUM_SB_START);
        ENUM_ST_SEQ_HDR:                     w_enter = i_hdr_done;
        ENUM_ST_SEQ_STOP:                    w_enter = w_stop_end;
        default:                             w_enter = 1'b1;
      endcase
    end

    // The first cycles of a state prepare its operation
    always_comb begin : p_com_prep
      w_prep = 1'b1;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_ADDR, ENUM_ST_SEQ_ACK, ENUM_ST_SEQ_DAA: w_prep = w_ent_ok;
        ENUM_ST_SEQ_NINTH: w_prep = ~w_rx | w_rx_free | reg_force;
        default:           w_prep = 1'b1;
      endcase
    end

    // Attributes, bit counter and the flag of a new state
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_attr
      if (!i_rst_n_core) begin
        reg_prog <= ENUM_PG_NONE;
        reg_pg_req  <= 1'b0;
        reg_pg_srv  <= 1'b0;
        reg_word_pg <= 1'b0;
        reg_one_pg  <= 1'b0;
        reg_hand_pg <= 1'b0;
        reg_kind <= ENUM_KD_BC;
        reg_phs  <= ENUM_PH_CODE;
        reg_step <= ENUM_SB_START;
        reg_new  <= 1'b0;
        reg_bcnt <= 7'h0;
        reg_daa_ack <= 1'b0;
      end else begin
        reg_prog <= w_nxt_prog;
        reg_pg_req  <= (w_nxt_prog == ENUM_PG_SRV);
        reg_pg_srv  <= (w_nxt_prog == ENUM_PG_SRV)
                       | (w_nxt_prog == ENUM_PG_DISB)
                       | (w_nxt_prog == ENUM_PG_DISD);
        reg_hand_pg <= (w_nxt_prog == ENUM_PG_HAND);
        reg_word_pg <= (w_nxt_prog == ENUM_PG_PRIV)
                       | (w_nxt_prog == ENUM_PG_BCCC)
                       | (w_nxt_prog == ENUM_PG_DCCC)
                       | (w_nxt_prog == ENUM_PG_HDR);
        reg_one_pg  <= (w_nxt_prog == ENUM_PG_DASA)
                       | (w_nxt_prog == ENUM_PG_HAND)
                       | (w_nxt_prog == ENUM_PG_DISB)
                       | (w_nxt_prog == ENUM_PG_DISD);
        reg_kind <= w_nxt_kind;
        reg_phs  <= w_nxt_phs;
        reg_step <= w_nxt_step;
        reg_new  <= w_enter | (reg_new & ~w_prep);
        reg_bcnt <= w_enter ? 7'h0 : (w_done ? (reg_bcnt + 7'h1) : reg_bcnt);
        reg_daa_ack <= ~w_enter & (w_done ? (reg_bcnt == (LPARA_DAA_ACK[6:0] - 7'h1)) : reg_daa_ack);
      end
    end

    // Flags of the frame. An arbitrable header follows a START on a free bus only.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_frame
      if (!i_rst_n_core) begin
        reg_open     <= 1'b0;
        reg_hdr_open <= 1'b0;
        reg_hmode    <= 1'b0;
        reg_ccc_open <= 1'b0;
        reg_od       <= 1'b0;
        reg_rel      <= 1'b0;
        reg_first    <= 1'b0;
        reg_lost     <= 1'b0;
        reg_exit     <= 1'b0;
        reg_leave    <= 1'b0;
      end else begin
        reg_open     <= (reg_open | (w_done & w_in_start)) & ~w_stop_end & ~w_break & ~i_soft_rst;
        reg_hdr_open <= (i_hdr_done ? i_hdr_kept : reg_hdr_open) & ~i_soft_rst;
        reg_hmode    <= w_go_cmd ? reg_bt : reg_hmode;
        reg_ccc_open <= (w_nin_done & (reg_phs == ENUM_PH_CODE)) ? (w_code_nxt == ENUM_ST_SEQ_START)
                                                                 : (reg_ccc_open & ~w_stop_end);
        reg_od       <= (w_go_cmd | w_go_srv) ? ~reg_open : (reg_od & ~w_od_end);
        reg_rel      <= (w_go_cmd | w_go_srv) ? w_go_srv : (w_lost_any & ~w_od_end);
        reg_first    <= (w_done & w_in_ack) ? reg_od : (reg_first & ~w_done);
        reg_lost     <= (reg_lost | w_break) & ~w_seq_idle;
        reg_exit     <= (reg_exit | w_ce2) & ~w_seq_idle;
        reg_leave    <= w_seq_idle ? w_close : reg_leave;
      end
    end

    // The arbitrable header ends with its acknowledge
    assign w_od_end = w_done & w_in_ack;

    // A broadcast header without acknowledge
    assign w_ce2 = w_done & w_in_ack & ~w_pg_req & i_bit_rdata & (reg_kind == ENUM_KD_BC);

    // Address retries, devices left to assign, and the second try of a refused address
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_count
      if (!i_rst_n_core) begin
        reg_retry   <= 2'b00;
        reg_count   <= 4'h0;
        reg_daa_try <= 1'b0;
        reg_daa_ext <= 1'b0;
      end else begin
        reg_retry   <= (w_done & w_in_ack & (reg_kind == ENUM_KD_DEV) & i_bit_rdata)
                     ? (reg_retry + 2'b01) : ((w_seq_idle | w_daa_more) ? 2'b00 : reg_retry);
        reg_count   <= w_load ? i_cmd_data[29:26] : (reg_count - {3'h0, w_daa_more});
        reg_daa_try <= (reg_daa_try | (w_done & w_in_daa & reg_daa_ack))
                     & ~w_daa_more & ~w_seq_idle;
        reg_daa_ext <= (reg_daa_ext | (w_done & w_daa_full)) & ~w_load;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Bit requests
    // --------------------------------------------------------------------------------------------
    // SCL stays low in the ninth bit while the next byte or the space for a byte is missing
    assign w_tx_need   = w_word_pg & ~reg_rnw & ~w_none_left & ~reg_wvld;
    assign w_stall     = w_tx_need & (w_in_ack | w_in_nin) & ~reg_force;
    assign w_hold_byte = ~reg_act & ~reg_bit_vld & (w_stall | (w_in_nin & reg_new & ~w_prep));

    // One operation at a time
    assign w_want  = ~reg_new & ~reg_bit_vld & ~reg_act & ~w_seq_idle & ~w_in_hdr
                   & ~(w_in_stop & reg_lost);
    // Issue and acceptance
    assign w_issue = w_want & ~w_stall & ~w_break;
    assign w_take  = reg_bit_vld & i_bit_ready;

    // Speed of START, STOP, header and acknowledge, and of push-pull bits
    assign w_tm_hdr = (w_bus_i2c | w_i2c_ph) ? reg_rate : LPARA_TM_OD[3:0];
    assign w_tm_pp  = (w_pg_srv | (reg_i2c & ~w_i2c_ph)) ? LPARA_TM_SDR0[3:0] : reg_rate;

    // Next operation
    always_comb begin : p_com_req
      w_op     = ENUM_OP_BIT;
      w_data   = 2'b01;
      // START and STOP of a recovery release a high SDA to the pull-up (receive mode, Fm times)
      w_bmode  = (reg_prog == ENUM_PG_REC) ? ENUM_MODE_RX : ENUM_MODE_OD;
      w_timing = (reg_prog == ENUM_PG_REC) ? LPARA_TM_FM[3:0] : w_tm_hdr;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_START: begin
          case (reg_step)
            ENUM_SB_OPEN: begin
              w_op     = ENUM_OP_OPEN;
              w_timing = LPARA_TM_FM[3:0];
            end
            ENUM_SB_PULSE: begin
              w_data   = 2'b10;
              w_bmode  = ENUM_MODE_RX;
              w_timing = LPARA_TM_FM[3:0];
            end
            ENUM_SB_PATT: begin
              w_op     = ENUM_OP_PATT;
              w_data   = ((reg_prog == ENUM_PG_PATT) & ~reg_exit) ? LPARA_PATT_RST[1:0]
                                                                  : LPARA_PATT_EXIT[1:0];
              w_timing = LPARA_TM_SDR0[3:0];
            end
            default: w_op = ENUM_OP_START;
          endcase
        end
        ENUM_ST_SEQ_ADDR: begin
          // Bit 1 tells the bit engine that the acknowledge follows this push-pull bit
          w_data   = {(reg_bcnt[2:0] == LPARA_BIT_LAST[2:0]) & ~reg_od & ~w_i2c_ph, reg_sft[7] | reg_rel};
          w_bmode  = (reg_od | w_i2c_ph) ? ENUM_MODE_OD : ENUM_MODE_PP;
          w_timing = (reg_od | w_i2c_ph) ? w_tm_hdr : w_tm_pp;
        end
        ENUM_ST_SEQ_ACK: begin
          case ({w_pg_req, w_hdr_rd & ~w_bus_i2c})
            // Bit 1 tells the bit engine to release SDA with the SCL falling edge that ends the bit
            2'b10, 2'b11: w_data = {1'b1, ~reg_acc};
            2'b01:        w_data = 2'b01;
            default:      w_data = 2'b11;
          endcase
        end
        ENUM_ST_SEQ_DATA: begin
          w_timing = (reg_first | w_i2c_ph) ? w_tm_hdr : w_tm_pp;
          case ({w_rx, w_i2c_ph})
            2'b11: begin
              w_data  = {1'b0, ~w_bus_i2c};
              w_bmode = w_bus_i2c ? ENUM_MODE_RX : ENUM_MODE_OD;
            end
            2'b10: begin
              w_data  = 2'b00;
              w_bmode = ENUM_MODE_RX;
            end
            2'b01:   w_data = {1'b0, reg_sft[7]};
            default: begin
              w_data  = {1'b0, reg_sft[7]};
              w_bmode = ENUM_MODE_PP;
            end
          endcase
        end
        ENUM_ST_SEQ_NINTH: begin
          w_timing = w_i2c_ph ? w_tm_hdr : w_tm_pp;
          case ({w_rx, w_i2c_ph})
            2'b11: w_data = {w_last_now, w_last_now};
            2'b10: begin
              w_data  = {w_last_now, 1'b1};
              w_bmode = ENUM_MODE_RX;
            end
            2'b01:   w_data = 2'b11;
            default: begin
              w_data  = {1'b0, reg_par};
              w_bmode = ENUM_MODE_PP;
            end
          endcase
        end
        ENUM_ST_SEQ_DAA: begin
          case (reg_bcnt[6:3])
            LPARA_DAA_ADDR[6:3]: w_data = {1'b0, reg_sft[7]};
            LPARA_DAA_ACK[6:3]:  w_data = 2'b11;
            default:             w_data = 2'b01;
          endcase
        end
        ENUM_ST_SEQ_HDR:  w_timing = w_tm_pp;
        ENUM_ST_SEQ_STOP: w_op = ENUM_OP_STOP;
        default:          w_op = ENUM_OP_BIT;
      endcase
    end

    // Last byte: no byte left, a program with one byte, or a forced end
    always_comb begin : p_com_last
      w_last_now = reg_force;
      case ({w_pg_req, w_one_pg})
        2'b00:   w_last_now = reg_force | w_none_left;
        2'b01:   w_last_now = 1'b1;
        default: w_last_now = reg_force;
      endcase
    end

    // Request registers. The speed is also held here for the HDR engine.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_req
      if (!i_rst_n_core) begin
        reg_bit_vld  <= 1'b0;
        reg_act      <= 1'b0;
        reg_op       <= ENUM_OP_START;
        reg_data     <= 2'b00;
        reg_mode     <= ENUM_MODE_OD;
        reg_timing   <= LPARA_TM_OD[3:0];
        reg_last_l   <= 1'b0;
        reg_forced_l <= 1'b0;
      end else begin
        reg_bit_vld  <= (w_issue | (reg_bit_vld & ~w_take)) & ~w_cancel & ~i_soft_rst;
        reg_act      <= (w_take | (reg_act & ~i_bit_done)) & ~w_str_to & ~i_soft_rst;
        reg_op       <= w_issue ? w_op : reg_op;
        reg_data     <= w_issue ? w_data : reg_data;
        reg_mode     <= w_issue ? w_bmode : reg_mode;
        reg_timing   <= (w_issue | w_in_hdr) ? w_timing : reg_timing;
        reg_last_l   <= w_issue ? w_last_now : reg_last_l;
        reg_forced_l <= w_issue ? reg_force : reg_forced_l;
      end
    end

    // Bit engine port
    assign o_bit_valid  = reg_bit_vld;
    assign o_bit_op     = reg_op;
    assign o_bit_data   = reg_data;
    assign o_bit_mode   = reg_mode;
    assign o_bit_timing = reg_timing;

    // --------------------------------------------------------------------------------------------
    // Bytes and words
    // --------------------------------------------------------------------------------------------
    // Command code of each program
    always_comb begin : p_com_code
      w_code = reg_cmd[14:7];
      case (reg_prog)
        ENUM_PG_HDR:  w_code = reg_bt ? LPARA_CCC_BT[7:0] : LPARA_CCC_DDR[7:0];
        ENUM_PG_HAND: w_code = LPARA_CCC_HAND[7:0];
        ENUM_PG_DISB: w_code = LPARA_CCC_DISB[7:0];
        ENUM_PG_DISD: w_code = LPARA_CCC_DISD[7:0];
        default:      w_code = reg_cmd[14:7];
      endcase
    end

    // Header byte: broadcast, all ones for a request, or the device address with the direction
    always_comb begin : p_com_hdr_byte
      w_hdr_byte = LPARA_HDR_BC_W[7:0];
      case (reg_kind)
        ENUM_KD_DAA: w_hdr_byte = LPARA_HDR_BC_R[7:0];
        ENUM_KD_REL: w_hdr_byte = 8'hFF;
        ENUM_KD_DEV: begin
          casez ({w_pg_srv, w_i2c_ph | (reg_prog == ENUM_PG_DASA)})
            2'b1?:   w_hdr_byte = {reg_saddr, 1'b0};
            2'b01:   w_hdr_byte = {i_dev_entry[6:0], w_hdr_rd};
            default: w_hdr_byte = {i_dev_entry[22:16], w_hdr_rd};
          endcase
        end
        default:     w_hdr_byte = LPARA_HDR_BC_W[7:0];
      endcase
    end

    // Byte of the word that is next
    always_comb begin : p_com_word_byte
      w_word_byte = reg_word[7:0];
      case (reg_wcnt)
        2'b01:   w_word_byte = reg_word[15:8];
        2'b10:   w_word_byte = reg_word[23:16];
        2'b11:   w_word_byte = reg_word[31:24];
        default: w_word_byte = reg_word[7:0];
      endcase
    end

    // Data byte: new address, event byte of a disable, or queue data
    always_comb begin : p_com_dat_byte
      w_dat_byte = w_word_byte;
      casez ({w_pg_srv, reg_prog == ENUM_PG_DASA})
        2'b1?:   w_dat_byte = reg_dis_evt;
        2'b01:   w_dat_byte = {i_dev_entry[22:16], 1'b0};
        default: w_dat_byte = w_word_byte;
      endcase
    end

    // Byte to send
    always_comb begin : p_com_tx_byte
      w_tx_byte = w_dat_byte;
      case ({w_in_addr, w_in_daa, reg_phs == ENUM_PH_CODE, reg_phs == ENUM_PH_DEFB})
        4'b1000, 4'b1001, 4'b1010: w_tx_byte = w_hdr_byte;
        4'b0100, 4'b0101, 4'b0110: w_tx_byte = {i_dev_entry[22:16], i_dev_entry[23]};
        4'b0010:                   w_tx_byte = w_code;
        4'b0001:                   w_tx_byte = reg_cmd[39:32];
        default:                   w_tx_byte = w_dat_byte;
      endcase
    end

    // Shift registers and parity; the address byte of an assignment waits for its 64 bits
    assign w_sft_run = w_done & (~w_in_daa | (reg_bcnt[6:3] == LPARA_DAA_ADDR[6:3]));

    // Send byte, received byte and odd parity
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_shift
      if (!i_rst_n_core) begin
        reg_sft <= 8'h0;
        reg_rxs <= 8'h0;
        reg_par <= 1'b0;
        reg_pid <= 64'h0;
      end else begin
        reg_sft <= w_sft_load ? w_tx_byte : (w_sft_run ? {reg_sft[6:0], 1'b1} : reg_sft);
        reg_rxs <= (w_done & (w_in_addr | w_in_data)) ? {reg_rxs[6:0], i_bit_rdata} : reg_rxs;
        reg_par <= w_sft_load ? ~(^w_tx_byte) : reg_par;
        reg_pid <= (w_done & w_in_daa & ~reg_bcnt[6]) ? {reg_pid[62:0], i_bit_rdata} : reg_pid;
      end
    end

    // Load of the send byte, in the first cycle in which its source is valid
    assign w_sft_load = reg_new & w_prep & (w_in_addr | w_in_data | w_in_daa);

    // A byte leaves the word, or a transmit word is taken from the queue
    assign w_tx_eat = (w_sft_load & w_in_data & (reg_phs == ENUM_PH_DATA) & w_word_pg & ~reg_rnw)
                    | (o_hdr_tx_valid & i_hdr_tx_ready);
    // Queue read
    assign w_tx_pop = i_tx_valid & w_tx_need & (w_in_ack | w_in_data | w_in_nin | w_in_hdr)
                    & (w_in_hdr | ~w_break);

    // A received byte goes into the word when the last word has left
    assign w_rx_free = ~reg_rx_pend & ~w_ibi_busy;
    assign w_rx_put  = (w_in_nin & reg_new & w_rx & w_rx_free & ~reg_hand_pg)
                     | (o_hdr_rx_ready & i_hdr_rx_valid);
    // Source of the byte, and all bytes that count
    assign w_rx_in   = w_in_hdr ? i_hdr_rx_data : reg_rxs;
    assign w_eat     = w_tx_eat | (w_rx_put & ~w_pg_req);

    // The word is full, or the rest of the last word is written before the response
    assign w_word_done = w_rx_put & (&reg_wcnt) & ~w_pg_req;
    assign w_rx_flush  = (reg_fsm_cmd_current_state == ENUM_ST_CMD_RESP) & reg_rnw
                       & (reg_wcnt != 2'd0) & ~reg_rx_pend;

    // Word with the new byte; a new word starts with zeros
    always_comb begin : p_com_rx_word
      w_rx_word = reg_word;
      case (reg_wcnt)
        2'b01:   w_rx_word = {16'h0, w_rx_in, reg_word[7:0]};
        2'b10:   w_rx_word = {8'h0, w_rx_in, reg_word[15:0]};
        2'b11:   w_rx_word = {w_rx_in, reg_word[23:0]};
        default: w_rx_word = {24'h0, w_rx_in};
      endcase
    end

    // Source of the word register
    always_comb begin : p_com_word
      w_word_nxt = reg_word;
      casez ({w_go_cmd, w_tx_pop, w_rx_put})
        3'b1??:  w_word_nxt = reg_has_def ? {8'h0, reg_cmd[63:40]} : reg_cmd[63:32];
        3'b01?:  w_word_nxt = i_tx_data;
        3'b001:  w_word_nxt = w_rx_word;
        default: w_word_nxt = reg_word;
      endcase
    end

    // The byte position restarts with each command and each part of a target message
    assign w_wcnt_clr = w_load | w_load_bt | w_go_cmd | w_go_srv | w_srv_ans | w_srv_chunk
                      | w_rx_flush;

    // The decremented length is ready before the late byte condition selects it (depth)
    assign w_left_dec = reg_left - 16'h1;

    // Word, byte position and byte counters. The end of the length is a flag of its own, so the
    // byte
    // counter is not in the path of the next state; the length is stable long before the start.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_word
      if (!i_rst_n_core) begin
        reg_word    <= 32'h0;
        reg_wvld    <= 1'b0;
        reg_wcnt    <= 2'd0;
        reg_left      <= 16'h0;
        reg_none_left <= 1'b1;
        reg_len0      <= 1'b1;
        reg_rx_pend <= 1'b0;
      end else begin
        reg_word    <= w_word_nxt;
        reg_wvld    <= w_go_cmd ? reg_imm : (w_tx_pop | (reg_wvld & ~(w_tx_eat & (&reg_wcnt))));
        reg_wcnt    <= w_wcnt_clr ? 2'd0 : (reg_wcnt + {1'b0, w_tx_eat | w_rx_put});
        reg_left      <= w_go_cmd ? reg_len : (w_eat ? w_left_dec : reg_left);
        reg_none_left <= w_go_cmd ? reg_len0 : (w_eat ? (reg_left == 16'h1) : reg_none_left);
        reg_len0      <= (reg_len == 16'h0);
        reg_rx_pend <= (w_word_done | w_rx_flush | (reg_rx_pend & ~i_rx_ready)) & ~i_soft_rst;
      end
    end

    // Bytes that were moved on the bus
    assign w_cnt_up = (w_rx_put & ~w_pg_req & w_in_nin)
                    | (w_nin_done & ~w_rx & w_word_pg & (reg_phs == ENUM_PH_DATA) & ~w_mis
                       & ~w_i2c_nack);

    // The incremented length is ready before the late count condition selects it (depth)
    assign w_moved_nxt = w_cnt_up ? (reg_moved + 16'h1) : reg_moved;

    // Moved length; the HDR engine counts its own bytes
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_moved
      if (!i_rst_n_core)
        reg_moved <= 16'h0;
      else if (w_load | w_load_bt)
        reg_moved <= 16'h0;
      else
        reg_moved <= (i_hdr_done & ~reg_leave) ? i_hdr_cnt : w_moved_nxt;
    end

    // Data queue ports
    assign o_tx_ready = w_tx_pop;
    assign o_rx_valid = reg_rx_pend;
    assign o_rx_data  = reg_word;

    // Result of an address assignment
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_daa
      if (!i_rst_n_core) begin
        reg_daa_vld  <= 1'b0;
        reg_daa_data <= 72'h0;
      end else begin
        reg_daa_vld  <= w_daa_more & w_in_daa;
        reg_daa_data <= w_daa_more ? {reg_pid, i_dev_entry[23:16]} : reg_daa_data;
      end
    end

    // Result port
    assign o_daa_valid = reg_daa_vld;
    assign o_daa_data  = reg_daa_data;

    // --------------------------------------------------------------------------------------------
    // Request server
    // --------------------------------------------------------------------------------------------
    // Kind of the request: Hot-Join address, or a known address with its direction bit
    assign w_is_hj  = (reg_rxs == LPARA_HDR_HJ[7:0]);
    assign w_is_ibi = i_dev_entry[37] & reg_rxs[0];
    assign w_is_crr = i_dev_entry[37] & ~reg_rxs[0] & ~w_is_hj & PARA_EN_HANDOFF[0];
    // Refused by a setting
    assign w_rej    = (w_is_hj & i_cfg_hj_nack) | (w_is_ibi & i_dev_entry[13])
                    | (w_is_crr & i_dev_entry[14]);
    // Known request
    assign w_known  = w_is_hj | w_is_ibi | w_is_crr;
    // The decision is made once, before the acknowledge bit
    assign w_decide = w_in_ack & reg_new & w_prep & w_pg_req;

    // Decision
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_srv
      if (!i_rst_n_core) begin
        reg_acc     <= 1'b0;
        reg_pay     <= 1'b0;
        reg_dis     <= 1'b0;
        reg_dis_bc  <= 1'b0;
        reg_dis_evt <= 8'h0;
        reg_rpt     <= 1'b0;
        reg_info    <= 1'b0;
      end else if (w_decide) begin
        reg_acc     <= w_known & ~w_rej & ~i_ibi_full;
        reg_pay     <= w_is_ibi & i_dev_entry[12];
        reg_dis     <= w_rej;
        reg_dis_bc  <= w_is_hj;
        reg_dis_evt <= {4'h0, w_is_hj, 1'b0, w_is_crr, w_is_ibi};
        reg_rpt     <= w_rej & (|(i_cfg_ntf & {w_is_ibi, w_is_crr, w_is_hj}));
        reg_info    <= w_is_ibi;
      end
    end

    // Status after the acknowledge: every request without payload, and reported refusals
    assign w_srv_note  = w_done & w_in_ack & w_pg_req & (reg_acc ? ~reg_pay : reg_rpt);
    // Data word after the last byte of a word, or after the last byte of the message
    assign w_srv_chunk = w_nin_done & w_pg_req & (w_ended | reg_forced_l | (reg_wcnt == 2'd0));
    // A byte without space at a forced end: the status waits until the words before it have left
    assign w_srv_late  = w_srv_chunk & reg_byte_lost;
    assign w_ibi_cap   = w_srv_chunk & ~reg_byte_lost;

    // The last received byte was not stored. This is known when its ninth bit is prepared; the
    // queue may get space before that bit ends
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_byte_lost
      if (!i_rst_n_core)
        reg_byte_lost <= 1'b0;
      else
        reg_byte_lost <= (w_in_nin & reg_new & w_prep) ? ~w_rx_free : reg_byte_lost;
    end
    // End status after them
    assign w_srv_tail  = reg_ibi_tail & ~reg_ibi_sts & ~reg_ibi_dat;

    // The data words of a segment go to the queue first. Its status word follows, because the
    // length is known only then; the queue puts it in front of them. A segment ends with the
    // message or with its last allowed word. A queue without space also ends it, so that software
    // can read what is there.
    assign w_ibi_put     = reg_ibi_dat & ~reg_ibi_sts & ~i_ibi_dat_full;
    assign w_seg_full    = (({1'b0, reg_seg_cnt} + 7'd1) >= {1'b0, reg_seg_max});
    assign w_seg_end     = w_ibi_put & (reg_ibi_fin | w_seg_full);
    assign w_seg_cut     = reg_ibi_dat & ~reg_ibi_sts & i_ibi_dat_full & (reg_seg_cnt != 6'd0);
    assign w_seg_len_nxt = reg_seg_len + (w_ibi_put ? {5'h0, reg_ibi_add} : 8'h0);

    // A new status word: request without payload, late end, end of a segment, queue without space
    assign w_ibi_new = w_srv_note | w_srv_tail | w_seg_end | w_seg_cut;

    // Status word: refused, error, last part, address with direction, length
    assign w_ibi_word = {~reg_acc, w_srv_tail | (w_seg_end & reg_ibi_frc), 5'h0,
                         reg_info & ~w_seg_cut & ~(w_seg_end & ~reg_ibi_fin), 8'h0, reg_rxs_adr,
                         w_seg_len_nxt};

    // A reset of the queue also drops the words that wait here and the counts of the open segment.
    // The next status word then counts only the bytes that follow it in the queue
    assign w_ibi_drop = i_soft_rst | i_ibi_clr;

    // Next state of the waiting words
    assign w_ibi_sts_nxt  = (w_ibi_new | (reg_ibi_sts & i_ibi_full)) & ~w_ibi_drop;
    assign w_ibi_dat_nxt  = (w_ibi_cap | (reg_ibi_dat & ~w_ibi_put)) & ~w_ibi_drop;
    assign w_ibi_tail_nxt = (w_srv_late | (reg_ibi_tail & ~w_srv_tail)) & ~w_ibi_drop;

    // Words that wait for the queue, and one flag for all of them (depth)
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ibi
      if (!i_rst_n_core) begin
        reg_ibi_sts  <= 1'b0;
        reg_ibi_dat  <= 1'b0;
        reg_ibi_tail <= 1'b0;
        reg_ibi_busy <= 1'b0;
        reg_ibi_word <= 32'h0;
        reg_rxs_adr  <= 8'h0;
      end else begin
        reg_ibi_sts  <= w_ibi_sts_nxt;
        reg_ibi_dat  <= w_ibi_dat_nxt;
        reg_ibi_tail <= w_ibi_tail_nxt;
        reg_ibi_busy <= w_ibi_sts_nxt | w_ibi_dat_nxt | w_ibi_tail_nxt;
        reg_ibi_word <= w_ibi_new ? w_ibi_word : reg_ibi_word;
        reg_rxs_adr  <= w_decide ? reg_rxs : reg_rxs_adr;
      end
    end

    // Bytes of the waiting data word with its end marks, and the open segment: words and bytes
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_seg
      if (!i_rst_n_core) begin
        reg_ibi_fin <= 1'b0;
        reg_ibi_frc <= 1'b0;
        reg_ibi_add <= 3'd0;
        reg_seg_cnt <= 6'd0;
        reg_seg_len <= 8'h0;
      end else begin
        reg_ibi_fin <= w_ibi_cap ? (w_ended | reg_forced_l) : reg_ibi_fin;
        reg_ibi_frc <= w_ibi_cap ? reg_forced_l : reg_ibi_frc;
        reg_ibi_add <= w_ibi_cap ? {reg_wcnt == 2'd0, reg_wcnt} : reg_ibi_add;
        reg_seg_cnt <= (w_ibi_new | w_ibi_drop) ? 6'd0 : (reg_seg_cnt + {5'd0, w_ibi_put});
        reg_seg_len <= (w_ibi_new | w_ibi_drop) ? 8'h0 : w_seg_len_nxt;
      end
    end

    // Queue port; bit 32 marks a status word
    assign o_ibi_valid = reg_ibi_sts ? ~i_ibi_full : (reg_ibi_dat & ~i_ibi_dat_full);
    assign o_ibi_data  = reg_ibi_sts ? {1'b1, reg_ibi_word} : {1'b0, reg_word};

    // --------------------------------------------------------------------------------------------
    // HDR engine
    // --------------------------------------------------------------------------------------------
    // Start of a message, or the request to leave the HDR mode
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_hdr
      if (!i_rst_n_core) begin
        reg_hdr_start <= 1'b0;
        reg_hdr_leave <= 1'b0;
      end else begin
        reg_hdr_start <= w_in_hdr & reg_new & ~reg_leave;
        reg_hdr_leave <= w_in_hdr & reg_new & reg_leave;
      end
    end

    // Message fields, stable during the transfer
    assign o_hdr_start    = reg_hdr_start;
    assign o_hdr_leave    = reg_hdr_leave;
    assign o_hdr_mode     = reg_hmode;
    assign o_hdr_cmd      = reg_bt ? {i_bt_cmd[46:15], i_bt_cmd[14:8], reg_rnw}
                                   : {24'h0, 1'b0, reg_cmd[13:7], i_dev_entry[22:16], reg_rnw};
    // Length, options and flow control
    assign o_hdr_len      = reg_len;
    assign o_hdr_keep     = ~reg_toc;
    assign o_hdr_crc32    = i_bt_cmd[2];
    assign o_hdr_dly_off  = i_bt_cmd[3];
    assign o_hdr_old_frm  = i_bt_cmd[4];
    assign o_hdr_end_cfg  = reg_end_cfg;
    assign o_hdr_abort    = w_in_hdr & reg_force & ~reg_leave;
    assign o_hdr_blk_ok   = reg_blk_ok;
    assign o_hdr_tx_valid = w_in_hdr & reg_wvld & ~reg_rnw & ~w_none_left;
    assign o_hdr_tx_data  = w_word_byte;
    assign o_hdr_rx_ready = w_in_hdr & ~reg_rx_pend & reg_rnw;

    // --------------------------------------------------------------------------------------------
    // Response builder
    // --------------------------------------------------------------------------------------------
    // Forced end at a legal point
    always_comb begin : p_com_forced
      w_frc_end = 1'b0;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_IDLE:  w_frc_end = w_wait_end & reg_force;
        ENUM_ST_SEQ_ACK:   w_frc_end = w_done & reg_force & ~w_hdr_rd;
        ENUM_ST_SEQ_NINTH: w_frc_end = w_done & reg_forced_l;
        ENUM_ST_SEQ_DAA:   w_frc_end = w_done & reg_daa_ack & reg_force;
        ENUM_ST_SEQ_HDR:   w_frc_end = i_hdr_done & reg_force & ~reg_leave
                                     & (i_hdr_err == LPARA_ERR_ABORT[3:0]);
        default:           w_frc_end = 1'b0;
      endcase
    end

    // Address without acknowledge after the last retry, or a new address refused twice
    assign w_nack_dev = (w_done & w_in_ack & (reg_kind == ENUM_KD_DEV) & i_bit_rdata & ~w_retry_ok)
                      | (w_done & w_in_daa & reg_daa_ack & i_bit_rdata
                         & reg_daa_try);
    // Error of the HDR engine. A short HDR-DDR read is an error only when the command asks for it
    // (OP-004); an HDR-BT read has no such option and always reports it.
    assign w_hdr_sok  = (i_hdr_err == LPARA_ERR_SHORT[3:0]) & ~reg_bt & ~reg_sre;
    assign w_hdr_bad  = i_hdr_done & ~reg_leave & (i_hdr_err != 4'h0) & ~w_hdr_sok;
    // Refused command
    assign w_refuse   = (reg_fsm_cmd_current_state == ENUM_ST_CMD_LOAD) & reg_age[2] & ~reg_legal;

    // The handoff is confirmed by the address of the new controller with odd parity
    assign w_hand_end = w_dat_end & reg_hand_pg & ~w_fail;
    assign w_hand_ok  = w_hand_end & (reg_rxs[7:1] == i_dev_entry[22:16]) & (^reg_rxs);

    // Error code of this event, most important first
    always_comb begin : p_com_err
      w_err_code = LPARA_ERR_ABORT[3:0];
      casez ({w_refuse, w_frc_end, w_str_to | w_cancel | w_rec_fail,
              (i_bit_arb_lost & reg_act) | w_i2c_nack, w_hdr_bad,
              w_mis | (w_hand_end & ~w_hand_ok), w_ce2, w_nack_dev, w_short})
        9'b1????????: w_err_code = (reg_bt & ~w_act) ? LPARA_ERR_BUS[3:0] : LPARA_ERR_NO_SUP[3:0];
        9'b01???????: w_err_code = reg_by_to ? LPARA_ERR_OVL[3:0] : LPARA_ERR_ABORT[3:0];
        9'b001??????: w_err_code = LPARA_ERR_ABORT[3:0];
        9'b0001?????: w_err_code = LPARA_ERR_BUS[3:0];
        9'b00001????: w_err_code = i_hdr_err;
        9'b000001???: w_err_code = LPARA_ERR_FRAME[3:0];
        9'b0000001??: w_err_code = LPARA_ERR_HDR[3:0];
        9'b00000001?: w_err_code = LPARA_ERR_NACK[3:0];
        9'b000000001: w_err_code = LPARA_ERR_SHORT[3:0];
        default:      w_err_code = 4'h0;
      endcase
    end

    // The first error is kept; the service of a target does not change the command result
    assign w_err_set = (reg_err == 4'h0) & (w_seq_idle | ~w_pg_srv);

    // Error register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err
      if (!i_rst_n_core)
        reg_err <= 4'h0;
      else if (w_load | w_load_bt)
        reg_err <= 4'h0;
      else
        reg_err <= w_err_set ? w_err_code : reg_err;
    end

    // Length: devices without address for an assignment, moved bytes for all others
    always_comb begin : p_com_resp_len
      w_resp_len = reg_moved;
      case (reg_cprog)
        ENUM_PG_DAA:  w_resp_len = {15'h0, reg_daa_ext};
        ENUM_PG_DASA: w_resp_len = {12'h0, reg_count};
        default:      w_resp_len = reg_moved;
      endcase
    end

    // Response or HDR-BT result, one pulse
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_resp
      if (!i_rst_n_core) begin
        reg_resp_vld  <= 1'b0;
        reg_bt_done   <= 1'b0;
        reg_resp_data <= 32'h0;
        reg_we_halt   <= 1'b0;
      end else begin
        reg_resp_vld  <= w_resp_end & ~reg_bt;
        reg_bt_done   <= w_resp_end & reg_bt;
        reg_resp_data <= w_resp_end ? {reg_err, reg_cmd[6:3], 8'h0, w_resp_len} : reg_resp_data;
        reg_we_halt   <= (w_fsm_cmd_nxt_state == ENUM_ST_CMD_HALT)
                       & (reg_fsm_cmd_current_state != ENUM_ST_CMD_HALT) & ~i_soft_rst;
      end
    end

    // The response leaves
    assign w_resp_end = (reg_fsm_cmd_current_state == ENUM_ST_CMD_RESP) & w_resp_ok;

    // Response ports
    assign o_resp_valid = reg_resp_vld;
    assign o_resp_data  = reg_resp_data;
    assign o_bt_result  = {reg_bt_done, reg_resp_data[31:28], reg_resp_data[15:0]};
    assign o_we_halted  = reg_we_halt;

    // Event pulses: sequence time-out, stall and cancel, abort, version, stretch, arbitration. The
    // event of a new error is taken from the error register one cycle later.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_evt
      if (!i_rst_n_core) begin
        reg_cmd_evt <= 8'h0;
        reg_evt_pre <= 1'b0;
        reg_ce2     <= 8'h0;
      end else begin
        reg_cmd_evt <= {w_close & reg_by_to,
                        w_open_wait & ~i_cmd_valid & ~reg_open_wait
                        & (reg_fsm_cmd_current_state == ENUM_ST_CMD_IDLE),
                        w_close & (reg_fsm_cmd_current_state == ENUM_ST_CMD_RESP)
                        | (reg_evt_pre & (reg_err != 4'h0)),
                        1'b0,
                        w_err_set & w_frc_end & ~reg_by_to,
                        w_refuse & reg_ver_bad,
                        w_str_to,
                        i_bit_arb_lost};
        reg_evt_pre <= w_err_set & ~reg_toc & ~w_refuse;
        reg_ce2     <= reg_ce2 + {7'h0, w_ce2 & ~(&reg_ce2)};
      end
    end

    // Event port
    assign o_cmd_event = reg_cmd_evt;

    // --------------------------------------------------------------------------------------------
    // Role change
    // --------------------------------------------------------------------------------------------
    // The role has been given when the watch phase ends in standby
    assign w_given = (i_role_state == LPARA_ROLE_STBY[2:0]) & (reg_role_dly > LPARA_ROLE_ACT[2:0]);

    // Role requests to the bit engine and results
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_role
      if (!i_rst_n_core) begin
        reg_role_dly <= 3'h0;
        reg_give     <= 1'b0;
        reg_take     <= 1'b0;
        reg_given    <= 1'b0;
        reg_ho_err   <= 1'b0;
        reg_ho_pre   <= 1'b0;
        reg_ho_ce3   <= 1'b0;
        reg_acc_ok   <= 1'b0;
      end else begin
        reg_role_dly <= i_role_state;
        reg_give     <= w_hand_ok & PARA_EN_HANDOFF[0];
        reg_take     <= i_role_take_req & PARA_EN_HANDOFF[0];
        reg_given    <= w_given;
        reg_ho_err   <= reg_ho_pre & (reg_err != 4'h0);
        reg_ho_pre   <= w_err_set & reg_hand_pg & ~w_seq_idle;
        reg_ho_ce3   <= i_role_ce3;
        reg_acc_ok   <= w_act & (reg_role_dly == LPARA_ROLE_LOCK[2:0]);
      end
    end

    // Role ports and events; the other event bits belong to the target core
    assign o_role_op       = {reg_give, reg_take};
    assign o_role_give_req = reg_given;
    assign o_role_active   = w_act;
    assign o_sc_event      = {5'h0, reg_acc_ok, 3'h0, reg_ho_ce3, reg_ho_err, reg_given & i_cfg_prime,
                              reg_given & ~i_cfg_prime};

    // --------------------------------------------------------------------------------------------
    // Debug status
    // --------------------------------------------------------------------------------------------
    // State number
    always_comb begin : p_com_dbg_state
      w_dbg_state = 6'h00;
      case (reg_fsm_seq_current_state)
        ENUM_ST_SEQ_IDLE:  w_dbg_state = (reg_fsm_cmd_current_state == ENUM_ST_CMD_HALT) ? 6'h13
                                                                                        : 6'h00;
        ENUM_ST_SEQ_START: w_dbg_state = reg_open ? 6'h02 : 6'h01;
        ENUM_ST_SEQ_ADDR, ENUM_ST_SEQ_ACK: begin
          case (reg_kind)
            ENUM_KD_BC:  w_dbg_state = 6'h05;
            ENUM_KD_DAA: w_dbg_state = 6'h06;
            ENUM_KD_REL: w_dbg_state = 6'h0F;
            default:     w_dbg_state = 6'h08;
          endcase
        end
        ENUM_ST_SEQ_DATA, ENUM_ST_SEQ_NINTH: begin
          case ({w_hold_byte, reg_phs == ENUM_PH_DATA, w_rx})
            3'b010:  w_dbg_state = 6'h0D;
            3'b011:  w_dbg_state = 6'h0E;
            3'b000:  w_dbg_state = 6'h0B;
            default: w_dbg_state = 6'h12;
          endcase
        end
        ENUM_ST_SEQ_DAA:   w_dbg_state = 6'h07;
        ENUM_ST_SEQ_HDR:   w_dbg_state = 6'h0C;
        ENUM_ST_SEQ_STOP:  w_dbg_state = 6'h03;
        default:           w_dbg_state = 6'h00;
      endcase
    end

    // Transfer type
    always_comb begin : p_com_dbg_xfer
      w_dbg_xfer = 6'h00;
      casez ({w_seq_idle, w_pg_srv, reg_prog})
        {1'b1, 5'b?????}: w_dbg_xfer = (reg_fsm_cmd_current_state == ENUM_ST_CMD_HALT) ? 6'h0F
                                                                                      : 6'h00;
        {1'b0, 1'b1, 4'b????}:       w_dbg_xfer = 6'h0E;
        {1'b0, 1'b0, ENUM_PG_BCCC}:  w_dbg_xfer = 6'h01;
        {1'b0, 1'b0, ENUM_PG_DCCC}:  w_dbg_xfer = {5'h01, reg_rnw};
        {1'b0, 1'b0, ENUM_PG_HAND}:  w_dbg_xfer = 6'h03;
        {1'b0, 1'b0, ENUM_PG_DAA}:   w_dbg_xfer = 6'h04;
        {1'b0, 1'b0, ENUM_PG_DASA}:  w_dbg_xfer = 6'h05;
        {1'b0, 1'b0, ENUM_PG_PRIV}:  w_dbg_xfer = reg_i2c ? {5'h04, reg_rnw} : {5'h03, reg_rnw};
        {1'b0, 1'b0, ENUM_PG_HDR}:   w_dbg_xfer = {5'h06, reg_rnw};
        default:                     w_dbg_xfer = 6'h00;
      endcase
    end

    // Bits of the shared vectors that this module does not need: entry index, reserved table bits,
    // bus free and START seen
    assign w_unused_in = &{1'b0, i_dev_entry[36:32], i_dev_entry[28:24], i_dev_entry[15],
                           i_dev_entry[11:7], i_bus_state[1:0]};

    // Debug registers
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_dbg
      if (!i_rst_n_core) begin
        reg_sts_state <= 6'h0;
        reg_sts_xfer  <= 6'h0;
      end else begin
        reg_sts_state <= w_dbg_state;
        reg_sts_xfer  <= w_dbg_xfer;
      end
    end

    // Transaction identifier and error counter
    assign o_sts_tid   = reg_cmd[6:3];
    assign o_sts_state = reg_sts_state;
    assign o_sts_xfer  = reg_sts_xfer;
    assign o_sts_ce2   = reg_ce2;
  end else begin : gen_no_ctrl
    // Without the controller role the outputs are 0
    assign o_cmd_ready     = 1'b0;
    assign o_dev_search    = 1'b0;
    assign o_dev_idx       = 5'h0;
    assign o_dev_addr      = 7'h0;
    assign o_daa_valid     = 1'b0;
    assign o_daa_data      = 72'h0;
    assign o_tx_ready      = 1'b0;
    assign o_rx_valid      = 1'b0;
    assign o_rx_data       = 32'h0;
    assign o_resp_valid    = 1'b0;
    assign o_resp_data     = 32'h0;
    assign o_ibi_valid     = 1'b0;
    assign o_ibi_data      = 33'h0;
    assign o_bt_result     = 21'h0;
    assign o_ctrl_busy     = 1'b0;
    assign o_cmd_event     = 8'h0;
    assign o_sc_event      = 13'h0;
    assign o_bit_valid     = 1'b0;
    assign o_bit_op        = 3'h0;
    assign o_bit_data      = 2'h0;
    assign o_bit_mode      = 2'h0;
    assign o_bit_timing    = 4'h0;
    assign o_role_op       = 2'h0;
    assign o_hdr_start     = 1'b0;
    assign o_hdr_leave     = 1'b0;
    assign o_hdr_mode      = 1'b0;
    assign o_hdr_cmd       = 40'h0;
    assign o_hdr_len       = 16'h0;
    assign o_hdr_keep      = 1'b0;
    assign o_hdr_crc32     = 1'b0;
    assign o_hdr_dly_off   = 1'b0;
    assign o_hdr_old_frm   = 1'b0;
    assign o_hdr_end_cfg   = 3'h0;
    assign o_hdr_abort     = 1'b0;
    assign o_hdr_blk_ok    = 1'b0;
    assign o_hdr_tx_valid  = 1'b0;
    assign o_hdr_tx_data   = 8'h0;
    assign o_hdr_rx_ready  = 1'b0;
    assign o_role_give_req = 1'b0;
    assign o_role_active   = 1'b0;
    assign o_we_halted     = 1'b0;
    assign o_sts_tid       = 4'h0;
    assign o_sts_state     = 6'h0;
    assign o_sts_xfer      = 6'h0;
    assign o_sts_ce2       = 8'h0;
  end

endmodule
