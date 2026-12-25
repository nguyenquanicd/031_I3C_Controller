/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Core clock side of the target: receive and transmit crossing, message entries,
 *                events, target requests, bus timers, target reset and the identity of the target.
 *                The SCL side of both crossing FIFOs is in this module too (DEC-012, option A).
 *                CDC-003: receive FIFO, 4 entries, written on the SCL rising edge, Gray pointers.
 *                CDC-004: transmit FIFO, 4 entries, read on the SCL falling edge. Bytes that a
 *                message left over are skipped: the read pointer jumps to a start point that the
 *                core sets when the message is closed.
 *                CDC-005: event toggles, two flops and an edge detect. DP-001, DP-002: long times
 *                use a prescaler and registered zero flags. The live status for GETSTATUS crosses
 *                with a request and acknowledge toggle, so no byte is torn.
 *                DEC-009: the standby settings are sampled when i_cfg_sc_en leaves 0 and replace
 *                entry 0 of the identity until it is 0 again.
 */
`timescale 1ns/1ps

module m_i3c_tgt_core #(
  // Parameter Description: 1 builds the target role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: 1 builds the Hot-Join request.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HOT_JOIN = 32'd1,
  // Parameter Description: 1 builds the standby role settings, the role request and the role take.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  // Parameter Description: number of virtual targets.
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: targets
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: number of group addresses of each virtual target.
  // Parameter values: 0 to 4; default is 2.
  // Parameter unit: addresses
  parameter logic [31:0] PARA_GRP_NUM = 32'd2,
  localparam logic [31:0] LPARA_VT_MAX    = 32'd4,
  localparam logic [31:0] LPARA_GRP_MAX   = 32'd16,
  localparam logic [31:0] LPARA_GRP_USED  = PARA_GRP_NUM * PARA_VTGT_NUM,
  localparam logic [31:0] LPARA_BYTE      = 32'd8,
  localparam logic [31:0] LPARA_EVT_NUM   = 32'd12,
  localparam logic [31:0] LPARA_EV_START  = 32'd0,
  localparam logic [31:0] LPARA_EV_STOP   = 32'd1,
  localparam logic [31:0] LPARA_EV_RST    = 32'd2,
  localparam logic [31:0] LPARA_EV_EXIT   = 32'd3,
  localparam logic [31:0] LPARA_EV_PAR    = 32'd4,
  localparam logic [31:0] LPARA_EV_ADDR   = 32'd5,
  localparam logic [31:0] LPARA_EV_GRP    = 32'd6,
  localparam logic [31:0] LPARA_EV_SET    = 32'd7,
  localparam logic [31:0] LPARA_EV_MAX    = 32'd8,
  localparam logic [31:0] LPARA_EV_NAK    = 32'd9,
  localparam logic [31:0] LPARA_EV_ROLE   = 32'd10,
  localparam logic [31:0] LPARA_EV_RSTR   = 32'd11,
  localparam logic [31:0] LPARA_RST_NONE  = 32'd15,
  localparam logic [31:0] LPARA_RST_PER   = 32'd1,
  localparam logic [31:0] LPARA_RST_CHIP  = 32'd2,
  localparam logic [31:0] LPARA_MSG_CCC   = 32'd3,
  localparam logic [31:0] LPARA_DEFTGTS   = 32'h08,
  localparam logic [31:0] LPARA_DEFGRPA   = 32'h2B,
  localparam logic [31:0] LPARA_BCR_ROLE  = 32'd3,
  localparam logic [31:0] LPARA_SC_JOIN   = 32'd3
) (
  // Clocks and resets
  input  wire                            i_clk_core,
  input  wire                            i_rst_n_core,
  input  wire                            i_clk_scl,
  input  wire                            i_rst_n_scl,

  // Target queues of u_host
  input  wire                            i_tgt_tx_valid,
  input  wire  [31:0]                    i_tgt_tx_data,
  output logic                           o_tgt_tx_ready,
  output logic                           o_tgt_rx_valid,
  output logic [31:0]                    o_tgt_rx_data,
  input  wire                            i_tgt_rx_ready,
  input  wire                            i_tgt_arm,
  output logic [11:0]                    o_tgt_event,
  output logic [63:0]                    o_tgt_msg,

  // Controller role
  output logic                           o_role_take_req,
  input  wire                            i_role_give_req,
  input  wire                            i_role_active,

  // Received bytes, written by the SCL rising edge
  input  wire                            i_rx_push,
  input  wire  [11:0]                    i_rx_byte,

  // Bytes to send, taken by the SCL falling edge
  input  wire                            i_tx_pop,
  input  wire                            i_tx_load,
  output logic [8:0]                     o_tx_byte,
  output logic                           o_tx_empty,
  output logic [1:0]                     o_tx_vt,
  output logic [15:0]                    o_tx_len,

  // Events and state of the SCL side
  input  wire  [11:0]                    i_event_toggle,
  input  wire  [1:0]                     i_tgt_hdr_mode,
  input  wire                            i_tgt_busy,
  input  wire  [1:0]                     i_tgt_sda,
  input  wire  [3:0][7:0]                i_dyn_addr,
  input  wire  [15:0][7:0]               i_grp_addr,
  input  wire                            i_ccc_ibi_on,
  input  wire                            i_ccc_crr_on,
  input  wire                            i_ccc_hj_on,
  input  wire  [1:0]                     i_ccc_act_sts,
  input  wire  [3:0]                     i_ccc_rst_act,
  input  wire                            i_ccc_escal,
  input  wire  [15:0]                    i_ccc_mrl,
  input  wire  [15:0]                    i_ccc_mwl,
  input  wire                            i_ccc_acc_nak,

  // Control of the SCL side
  output logic                           o_tgt_en,
  output logic                           o_tgt_clr,
  output logic                           o_start_toggle,
  output logic                           o_req_pend,
  output logic [1:0]                     o_req_type,
  output logic [1:0]                     o_req_vt,
  output logic                           o_req_mdb_en,
  output logic [7:0]                     o_req_mdb,
  output logic [2:0]                     o_req_plen,
  output logic [31:0]                    o_req_data,
  output logic                           o_daa_ok,
  output logic                           o_da_pre_toggle,
  output logic [6:0]                     o_da_pre_addr,

  // Live status, registered in the SCL domain
  output logic [7:0]                     o_sts_vendor,
  output logic [1:0]                     o_sts_act_mode,
  output logic [3:0]                     o_sts_pend,
  output logic                           o_sts_slept,
  output logic                           o_sts_dly_nak,
  output logic                           o_sts_acc_ok,

  // Effective identity and options for the SCL side
  output logic [3:0]                     o_ent_on,
  output logic [3:0]                     o_ent_sa_vld,
  output logic [3:0][6:0]                o_ent_sa,
  output logic [3:0][47:0]               o_ent_pid,
  output logic [3:0][7:0]                o_ent_bcr,
  output logic [3:0][7:0]                o_ent_dcr,
  output logic [7:0]                     o_ent_per_time,
  output logic [7:0]                     o_ent_chip_time,
  output logic [2:0]                     o_ent_gcap1,
  output logic [3:0]                     o_ent_gcap2,
  output logic                           o_ent_sc_on,
  output logic                           o_ent_daa_ent,
  output logic                           o_ent_daa_dasa,
  output logic                           o_ent_daa_aasa,
  output logic                           o_ent_rst_chip,
  output logic                           o_ent_clr_da,
  output logic                           o_ent_nack_priv,

  // Synchronized lines
  input  wire                            i_scl_sync,
  input  wire                            i_sda_sync,

  // Settings: target control and status bytes
  input  wire                            i_cfg_en,
  input  wire                            i_cfg_hj_en,
  input  wire                            i_cfg_nack_all,
  input  wire                            i_cfg_sts_max,
  input  wire                            i_cfg_tx_rst,
  input  wire                            i_cfg_rx_rst,
  input  wire  [7:0]                     i_cfg_vendor,
  input  wire  [1:0]                     i_cfg_act_mode,
  input  wire  [3:0]                     i_cfg_pend,
  input  wire                            i_cfg_per_req,
  input  wire  [7:0]                     i_cfg_per_time,
  input  wire  [7:0]                     i_cfg_chip_time,

  // Settings: identity of each virtual target, unused entries are 0
  input  wire  [PARA_VTGT_NUM-1:0]       i_cfg_vt_en,
  input  wire  [PARA_VTGT_NUM-1:0]       i_cfg_sa_vld,
  input  wire  [PARA_VTGT_NUM-1:0][6:0]  i_cfg_sa,
  input  wire  [PARA_VTGT_NUM-1:0][7:0]  i_cfg_bcr,
  input  wire  [PARA_VTGT_NUM-1:0][7:0]  i_cfg_dcr,
  input  wire  [PARA_VTGT_NUM-1:0][15:0] i_cfg_pidh,
  input  wire  [PARA_VTGT_NUM-1:0][31:0] i_cfg_pidl,

  // Settings: request and transmit message
  input  wire                            i_cfg_req_start,
  input  wire                            i_cfg_req_cancel,
  input  wire                            i_cfg_req_type,
  input  wire  [1:0]                     i_cfg_req_vt,
  input  wire  [2:0]                     i_cfg_req_plen,
  input  wire  [7:0]                     i_cfg_req_mdb,
  input  wire  [31:0]                    i_cfg_req_dat,
  input  wire  [1:0]                     i_cfg_msg_vt,
  input  wire  [15:0]                    i_cfg_msg_len,

  // Settings: bus times
  input  wire  [15:0]                    i_cfg_aval,
  input  wire  [15:0]                    i_cfg_idle,
  input  wire  [9:0]                     i_cfg_tick,

  // Settings: standby role
  input  wire  [1:0]                     i_cfg_sc_en,
  input  wire                            i_cfg_sc_rst_chip,
  input  wire                            i_cfg_sc_daa_ent,
  input  wire                            i_cfg_sc_daa_dasa,
  input  wire                            i_cfg_sc_daa_aasa,
  input  wire                            i_cfg_sc_xact_en,
  input  wire                            i_cfg_sc_crr_send,
  input  wire                            i_cfg_sc_slept,
  input  wire                            i_cfg_sc_acr_op,
  input  wire                            i_cfg_sc_dly_nak,
  input  wire                            i_cfg_sc_rx_nak,
  input  wire                            i_cfg_sc_sa_vld,
  input  wire  [6:0]                     i_cfg_sc_sa,
  input  wire  [4:0]                     i_cfg_sc_bcr_var,
  input  wire  [7:0]                     i_cfg_sc_dcr,
  input  wire  [14:0]                    i_cfg_sc_pid_hi,
  input  wire  [31:0]                    i_cfg_sc_pid,
  input  wire  [2:0]                     i_cfg_sc_gcap1,
  input  wire  [3:0]                     i_cfg_sc_gcap2,
  input  wire                            i_cfg_sc_clr_da,
  input  wire  [7:0]                     i_cfg_sc_per_time,
  input  wire  [7:0]                     i_cfg_sc_chip_time,
  input  wire  [7:0]                     i_cfg_hc_addr,

  // Results for the registers
  output logic [3:0]                     o_csr_da_vld,
  output logic                           o_sc_da_vld,
  output logic [3:0][6:0]                o_csr_da,
  output logic [15:0]                    o_csr_grp_vld,
  output logic [15:0][6:0]               o_csr_grp,
  output logic [3:0]                     o_csr_rst_act,
  output logic [1:0]                     o_csr_act_sts,
  output logic [1:0]                     o_csr_hdr_mode,
  output logic                           o_csr_hj_on,
  output logic                           o_csr_crr_on,
  output logic                           o_csr_ibi_on,
  output logic                           o_csr_act,
  output logic                           o_csr_busy,
  output logic [2:0]                     o_csr_req_result,
  output logic                           o_csr_req_pend,
  output logic                           o_csr_max_we,
  output logic [15:0]                    o_csr_mrl,
  output logic [15:0]                    o_csr_mwl,
  output logic                           o_csr_per_req_we,
  output logic                           o_csr_sc_hj_done,
  output logic [2:0]                     o_csr_sc_crr,
  output logic [7:0]                     o_csr_sc_action,
  output logic                           o_csr_dly_nak_we,
  output logic                           o_csr_rx_nak_we,
  output logic                           o_csr_hc_addr_we,
  output logic [7:0]                     o_csr_hc_addr,

  // Standby events: 0 refused command, 1 setting, 2 reset, 3 role refused, 4 address, 5 request
  output logic [5:0]                     o_sc_event,

  // Target reset requests
  output logic                           o_ctrl_rst_per_req,
  output logic                           o_ctrl_rst_chip_req
);

  // The module is built only with the target role
  if (PARA_EN_TGT != 32'd0) begin : gen_tgt
    // States of the request logic
    typedef enum logic [2:0] {
      ENUM_ST_REQ_IDLE = 3'd0,
      ENUM_ST_REQ_COND = 3'd1,
      ENUM_ST_REQ_PULL = 3'd2,
      ENUM_ST_REQ_SENT = 3'd3,
      ENUM_ST_REQ_DONE = 3'd4
    } fsm_req_type_def;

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

    // Request types
    typedef enum logic [1:0] {
      ENUM_REQ_IBI  = 2'd0,
      ENUM_REQ_ROLE = 2'd1,
      ENUM_REQ_HJ   = 2'd2
    } req_kind_type_def;

    // Results of a request: 1 to 5 are the values of i3c_t_req_sts.result. In the crossing 3 means
    // acknowledged with the payload still running, and 6 means that the header was lost.
    typedef enum logic [2:0] {
      ENUM_RES_NONE  = 3'd0,
      ENUM_RES_DONE  = 3'd1,
      ENUM_RES_NACK  = 3'd2,
      ENUM_RES_OFF   = 3'd3,
      ENUM_RES_SHORT = 3'd4,
      ENUM_RES_CANC  = 3'd5,
      ENUM_RES_LOST  = 3'd6
    } req_res_type_def;

    // Results of a message, i3c_t_msg.err
    typedef enum logic [2:0] {
      ENUM_ERR_NONE  = 3'd0,
      ENUM_ERR_PAR   = 3'd1,
      ENUM_ERR_CRC   = 3'd2,
      ENUM_ERR_OVF   = 3'd3,
      ENUM_ERR_UNF   = 3'd4,
      ENUM_ERR_EARLY = 3'd5
    } msg_err_type_def;

    // Result of the role request for i3c_sc_sts.crr
    typedef enum logic [2:0] {
      ENUM_CRR_NONE = 3'd0,
      ENUM_CRR_WAIT = 3'd1,
      ENUM_CRR_NACK = 3'd2,
      ENUM_CRR_OFF  = 3'd3,
      ENUM_CRR_ACK  = 3'd4
    } crr_res_type_def;

    // Receive crossing
    logic [3:0][11:0] reg_rx_mem;
    logic [2:0]       reg_rx_wptr;
    logic [2:0]       w_rx_wptr_nxt;
    logic [2:0]       reg_rx_wgray;
    logic [2:0]       w_rx_wsync;
    logic [2:0]       reg_rx_rptr;
    logic             w_rx_avail;
    logic [11:0]      w_rx_entry;
    rx_tag_type_def   w_rx_tag;
    logic             w_rx_pop;
    logic             w_rx_block;

    // Word packer
    logic             w_pop_open;
    logic             w_pop_data;
    logic             w_pop_cmd;
    logic             w_pop_end;
    logic             w_rx_last;
    logic [4:0]       w_end_flags;
    logic             w_pop_req;
    logic [31:0]      reg_word;
    logic [1:0]       reg_idx;
    logic             reg_rx_valid;
    logic [13:0]      reg_word_cnt;
    logic [13:0]      w_word_nxt;
    logic [1:0]       reg_part;
    logic             w_word_ok;
    logic             w_word_bad;

    // Message builder
    logic             reg_open;
    logic [3:0]       reg_type;
    logic [1:0]       reg_vt;
    logic [31:0]      reg_cmd;
    logic [1:0]       reg_cmd_idx;
    logic [4:0]       reg_flags;
    logic             reg_end_seen;
    logic             reg_ovf;
    logic             w_is_rd;
    logic             w_is_hdr;
    logic             w_close_go;
    logic [3:0]       reg_close;
    logic             w_frame_evt;
    logic [2:0]       reg_frame_dly;
    logic             reg_frame;
    logic             w_frame_now;
    logic             w_no_end_wr;
    logic [15:0]      reg_len;
    msg_err_type_def  w_err;
    msg_err_type_def  reg_err;

    // Events
    logic [11:0]      w_evt_sync;
    logic [11:0]      reg_evt_last;
    logic [11:0]      w_evt;
    logic [11:0]      reg_tgt_event;
    logic [63:0]      reg_tgt_msg;

    // Transmit crossing
    logic [3:0][8:0]  reg_tx_mem;
    logic [2:0]       reg_tx_wptr;
    logic [2:0]       w_tx_wptr_nxt;
    logic [2:0]       reg_tx_wgray;
    logic [2:0]       w_tx_wsync;
    logic [2:0]       reg_tx_rptr;
    logic [2:0]       w_tx_rptr_nxt;
    logic [2:0]       reg_tx_rgray;
    logic [2:0]       w_tx_rsync;
    logic [2:0]       w_tx_rbin;
    logic [2:0]       w_tx_rcore;
    logic [2:0]       reg_tx_base;
    logic             reg_tx_jump;
    logic [2:0]       w_tx_occ;
    logic             w_tx_full;

    // Word unpacker
    logic             reg_arm_pend;
    logic             reg_arm;
    logic             w_arm_go;
    logic [1:0]       reg_pend_vt;
    logic [15:0]      reg_pend_len;
    logic [1:0]       reg_tx_vt;
    logic [15:0]      reg_tx_len;
    logic [15:0]      reg_left;
    logic             w_left_one;
    logic             reg_left_none;
    logic [31:0]      reg_tx_word;
    logic [1:0]       reg_tx_idx;
    logic             reg_tx_word_vld;
    logic             w_tx_wr;
    logic             reg_flush_pend;
    logic             w_flush_safe;
    logic             reg_flush_safe;
    logic             reg_is_rd;
    logic             w_flush;
    logic [15:0]      reg_total;
    logic [2:0]       reg_occ;
    logic [15:0]      reg_sent;
    logic [3:0]       w_sent_low;
    logic [12:0]      w_total_dec;

    // Bus timers
    logic             w_high;
    logic             reg_scl_last;
    logic             reg_sda_last;
    logic             reg_line_busy;
    logic [15:0]      reg_aval_cnt;
    logic             reg_aval_ok;
    logic [9:0]       reg_tick_cnt;
    logic             reg_tick;
    logic [15:0]      reg_idle_cnt;
    logic             reg_idle_ok;
    logic             w_safe;
    logic             w_scl_fall;
    logic [1:0]       w_val_sync;

    // Switch-on
    logic             w_sc_on;
    logic             w_cfg_on;
    logic             w_want_en;
    logic             reg_tgt_en;
    logic             reg_tgt_clr;
    logic             w_en_go;
    logic             reg_gave;
    logic             reg_act_dly;
    logic             w_gave;
    logic             w_unused_give;
    logic             w_preset;
    logic             reg_pre_toggle;
    logic [6:0]       reg_pre_addr;

    // Request logic
    fsm_req_type_def  reg_fsm_req_current_state;
    fsm_req_type_def  w_fsm_req_nxt_state;
    logic             w_in_idle;
    logic             w_in_sent;
    logic             reg_ask_sw;
    logic             reg_ask_sc;
    logic             reg_cancel;
    logic             w_ask_hj;
    req_kind_type_def w_cand_type;
    logic [1:0]       w_cand_vt;
    req_kind_type_def reg_req_type;
    req_kind_type_def w_chk_type;
    logic [1:0]       reg_req_vt;
    logic [1:0]       w_chk_vt;
    logic             reg_req_sc;
    logic             w_req_start;
    logic             w_req_allowed;
    logic             w_req_take;
    logic             w_req_deny;
    logic             w_req_off;
    logic             w_cond_ok;
    logic             w_pull;
    logic             w_drop;
    logic             reg_req_pend;
    logic             reg_acked;
    logic             reg_skip;
    logic             w_sent_end;
    req_res_type_def  w_res_code;
    logic             w_res_lost;
    logic             w_res_final;
    req_res_type_def  reg_result;
    crr_res_type_def  w_crr_res;
    crr_res_type_def  reg_crr_res;
    logic             reg_watch;
    logic             w_done_now;
    logic             w_event_sw;
    logic             w_event_hj;
    logic             reg_start_toggle;
    logic             reg_hj_ok;
    logic             reg_hj_done;

    // Captured state of the SCL side
    logic [3:0]       w_vt_en;
    logic [3:0]       w_vt_sa_vld;
    logic [3:0][6:0]  w_vt_sa;
    logic [3:0][7:0]  w_vt_bcr;
    logic [3:0][7:0]  w_vt_dcr;
    logic [3:0][15:0] w_vt_pidh;
    logic [3:0][31:0] w_vt_pidl;
    logic [3:0]       w_da_vld;
    logic             reg_ibi_on;
    logic             reg_crr_on;
    logic             reg_hj_on;
    logic [1:0]       reg_act_sts;
    logic [3:0]       reg_rst_act;
    logic             w_act_end;
    logic [7:0]       reg_action;
    logic [15:0]      reg_mrl;
    logic [15:0]      reg_mwl;
    logic             reg_max_we;
    logic [1:0]       w_mode_sync;
    logic             reg_left_hdr;
    logic [1:0]       w_mode_now;
    logic             w_busy_sync;

    // Target reset and role
    logic             w_rst_per;
    logic             w_rst_chip;
    logic             reg_per_we;
    logic             reg_per_req;
    logic             reg_chip_req;
    logic             reg_role_take;
    logic             w_acc_ok;
    logic [5:0]       reg_sc_event;
    logic             w_dev_list;
    logic             reg_dly_nak_we;
    logic             reg_rx_nak_we;

    // Live status
    logic [16:0]      w_live;
    logic [16:0]      reg_live;
    logic             reg_live_req;
    logic             w_live_req_scl;
    logic             reg_live_ack;
    logic             w_live_ack_sync;
    logic [16:0]      reg_live_scl;

    // --------------------------------------------------------------------------------------------
    // Receive crossing, CDC-003
    // --------------------------------------------------------------------------------------------

    // Write side, SCL rising edge. The core reads faster than SCL writes, so it never fills up.
    assign w_rx_wptr_nxt = reg_rx_wptr + {2'b00, i_rx_push};

    // Memory and write pointer
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_rx_wr
      if (!i_rst_n_scl) begin
        reg_rx_mem   <= 48'd0;
        reg_rx_wptr  <= 3'd0;
        reg_rx_wgray <= 3'd0;
      end else if (i_rx_push) begin
        reg_rx_mem[reg_rx_wptr[1:0]] <= i_rx_byte;
        reg_rx_wptr                  <= w_rx_wptr_nxt;
        reg_rx_wgray                 <= w_rx_wptr_nxt ^ {1'b0, w_rx_wptr_nxt[2:1]};
      end
    end

    for (genvar b = 0; b < 32'd3; b++) begin : gen_ptr_sync
      // Write pointer of the receive FIFO to the core
      m_vlsit_afifo_cell_sync u_sync_rx_wr (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (reg_rx_wgray[b]),
        .o_q         (w_rx_wsync[b])
      );

      // Write pointer of the transmit FIFO to the SCL domain
      m_vlsit_afifo_cell_sync u_sync_tx_wr (
        .i_clk_dst   (i_clk_scl),
        .i_rst_n_dst (i_rst_n_scl),
        .i_d         (reg_tx_wgray[b]),
        .o_q         (w_tx_wsync[b])
      );

      // Read pointer of the transmit FIFO to the core
      m_vlsit_afifo_cell_sync u_sync_tx_rd (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (reg_tx_rgray[b]),
        .o_q         (w_tx_rsync[b])
      );
    end

    // Read side: one entry per cycle. A completed word, a message that is being closed, and a new
    // message while the last one is still open hold the entry back.
    assign w_rx_avail = ((reg_rx_rptr ^ {1'b0, reg_rx_rptr[2:1]}) != w_rx_wsync);
    assign w_rx_entry = reg_rx_mem[reg_rx_rptr[1:0]];
    assign w_rx_tag   = rx_tag_type_def'(w_rx_entry[11:8]);
    assign w_rx_block = reg_rx_valid | (|reg_close) | ((w_rx_tag == ENUM_TAG_OPEN) & reg_open);
    assign w_rx_pop   = w_rx_avail & ~w_rx_block;

    // Read pointer
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rx_rptr
      if (!i_rst_n_core)
        reg_rx_rptr <= 3'd0;
      else
        reg_rx_rptr <= reg_rx_rptr + {2'b00, w_rx_pop};
    end

    // Kind of the entry. The last byte of a cut HDR-DDR write carries the end of its message.
    assign w_rx_last  = (w_rx_tag == ENUM_TAG_LAST) | (w_rx_tag == ENUM_TAG_LERR);
    assign w_pop_open = w_rx_pop & (w_rx_tag == ENUM_TAG_OPEN);
    assign w_pop_data = w_rx_pop & ((w_rx_tag == ENUM_TAG_DATA) | w_rx_last) & reg_open & ~reg_ovf;
    assign w_pop_cmd  = w_rx_pop & (w_rx_tag == ENUM_TAG_CMD);
    assign w_pop_end  = w_rx_pop & ((w_rx_tag == ENUM_TAG_END) | w_rx_last) & reg_open;
    assign w_pop_req  = w_rx_pop & (w_rx_tag == ENUM_TAG_REQ);

    // --------------------------------------------------------------------------------------------
    // Word packer
    // --------------------------------------------------------------------------------------------

    // A word that meets a full queue is lost, and the rest of the message is dropped
    assign w_word_ok  = reg_rx_valid & i_tgt_rx_ready;
    assign w_word_bad = reg_rx_valid & ~i_tgt_rx_ready;

    // The next count is ready before the ready signal of the queue selects it (depth)
    assign w_word_nxt = reg_word_cnt + 14'd1;

    // Word, byte index, number of stored words, and the bytes of the last, partly used word
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_word
      if (!i_rst_n_core) begin
        reg_word     <= 32'd0;
        reg_idx      <= 2'd0;
        reg_rx_valid <= 1'b0;
        reg_word_cnt <= 14'd0;
        reg_part     <= 2'd0;
        reg_ovf      <= 1'b0;
      end else if (i_cfg_rx_rst | w_pop_open) begin
        reg_word     <= 32'd0;
        reg_idx      <= 2'd0;
        reg_rx_valid <= 1'b0;
        reg_word_cnt <= 14'd0;
        reg_part     <= 2'd0;
        reg_ovf      <= 1'b0;
      end else begin
        reg_rx_valid <= (w_pop_data & (&reg_idx)) | (reg_close[0] & (|reg_idx) & ~reg_ovf);
        reg_idx      <= reg_rx_valid ? 2'd0 : (reg_idx + {1'b0, w_pop_data});
        reg_word_cnt <= (w_word_ok & ~reg_close[1]) ? w_word_nxt : reg_word_cnt;
        reg_part     <= (w_word_ok & reg_close[1]) ? reg_idx : reg_part;
        reg_ovf      <= reg_ovf | w_word_bad;
        if (reg_rx_valid)
          reg_word <= 32'd0;
        else if (w_pop_data)
          reg_word[{reg_idx, 3'b000} +: LPARA_BYTE] <= w_rx_entry[7:0];
      end
    end

    // Word for the host
    assign o_tgt_rx_valid = reg_rx_valid;
    assign o_tgt_rx_data  = reg_word;

    // --------------------------------------------------------------------------------------------
    // Events, CDC-005
    // --------------------------------------------------------------------------------------------

    for (genvar b = 0; b < LPARA_EVT_NUM; b++) begin : gen_evt_sync
      // One synchronizer for each toggle
      m_vlsit_afifo_cell_sync u_sync_evt (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (i_event_toggle[b]),
        .o_q         (w_evt_sync[b])
      );
    end

    // Last value for the edge detect
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_evt
      if (!i_rst_n_core)
        reg_evt_last <= 12'd0;
      else
        reg_evt_last <= w_evt_sync;
    end

    // One pulse for each change
    assign w_evt = w_evt_sync ^ reg_evt_last;

    // --------------------------------------------------------------------------------------------
    // Message builder
    // --------------------------------------------------------------------------------------------

    // An event that ends a frame waits a few cycles, so that the last FIFO pointer change, which
    // left
    // the SCL domain at the same time or earlier, has arrived. It acts when the FIFO is empty. The
    // exit pattern is not used: the SCL rising edge at its end still writes the end of the message,
    // and a START or STOP always follows.
    assign w_frame_evt = w_evt[LPARA_EV_START[3:0]] | w_evt[LPARA_EV_STOP[3:0]]
                         | w_evt[LPARA_EV_RSTR[3:0]];

    // The end of the frame acts now
    assign w_frame_now = reg_frame & ~w_rx_avail & ~reg_rx_valid & ~(|reg_close);

    // Reasons to close: end mark, end of the frame, or the start of the next message
    assign w_close_go = reg_open & ~(|reg_close) & ~reg_rx_valid
                        & (w_pop_end | w_frame_now | (w_rx_avail & (w_rx_tag == ENUM_TAG_OPEN)));

    // Type classes: odd types are reads, except the command with data; 4 to 7 are HDR
    assign w_is_rd  = reg_type[0] & (reg_type != LPARA_MSG_CCC[3:0]);
    assign w_is_hdr = reg_type[2];

    // Status flags of an end entry; a last byte has only the framing error
    assign w_end_flags = w_rx_last ? {3'b000, w_rx_tag == ENUM_TAG_LERR, 1'b0} : w_rx_entry[4:0];

    // Message registers. Closing takes four cycles: last word, its result, length, entry.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_msg
      if (!i_rst_n_core) begin
        reg_frame_dly <= 3'd0;
        reg_frame     <= 1'b0;
        reg_open      <= 1'b0;
        reg_type      <= 4'd0;
        reg_vt        <= 2'd0;
        reg_cmd       <= 32'd0;
        reg_cmd_idx   <= 2'd0;
        reg_flags     <= 5'd0;
        reg_end_seen  <= 1'b0;
        reg_close     <= 4'd0;
      end else begin
        reg_frame_dly <= {reg_frame_dly[1:0], w_frame_evt};
        reg_frame     <= reg_frame_dly[2] | (reg_frame & ~w_frame_now);
        reg_open      <= (reg_open | w_pop_open) & ~reg_close[3] & ~i_cfg_rx_rst;
        reg_type      <= w_pop_open ? w_rx_entry[3:0] : reg_type;
        reg_vt        <= w_pop_open ? w_rx_entry[5:4] : reg_vt;
        reg_cmd_idx   <= w_pop_open ? 2'd0 : (reg_cmd_idx + {1'b0, w_pop_cmd});
        reg_flags     <= w_pop_open ? 5'd0 : (w_pop_end ? w_end_flags : reg_flags);
        reg_end_seen  <= ~w_pop_open & (reg_end_seen | w_pop_end);
        reg_close     <= {reg_close[2:0], w_close_go};
        if (w_pop_open)
          reg_cmd <= 32'd0;
        else if (w_pop_cmd)
          reg_cmd[{reg_cmd_idx, 3'b000} +: LPARA_BYTE] <= w_rx_entry[7:0];
      end
    end

    // An HDR write with data that a pattern cut short has no checked end
    assign w_no_end_wr = w_is_hdr & ~w_is_rd & ~reg_end_seen & ((|reg_word_cnt) | (|reg_part) | reg_ovf);

    // Result of the message
    always_comb begin : p_com_err
      w_err = ENUM_ERR_NONE;
      casez ({reg_flags[1], reg_flags[0] | w_no_end_wr, reg_ovf, reg_flags[2],
              reg_flags[3] | (w_is_rd & ~reg_end_seen)})
        5'b1????: w_err = ENUM_ERR_PAR;
        5'b01???: w_err = ENUM_ERR_CRC;
        5'b001??: w_err = ENUM_ERR_OVF;
        5'b0001?: w_err = ENUM_ERR_UNF;
        5'b00001: w_err = ENUM_ERR_EARLY;
        default:  w_err = ENUM_ERR_NONE;
      endcase
    end

    // Length and result. A read that ended early in SDR or I2C has loaded one byte that was not
    // sent.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_len
      if (!i_rst_n_core) begin
        reg_len <= 16'd0;
        reg_err <= ENUM_ERR_NONE;
      end else if (reg_close[2]) begin
        reg_len <= w_is_rd ? (reg_sent - {15'd0, reg_flags[4] | (~reg_end_seen & ~w_is_hdr)})
                           : {reg_word_cnt, reg_part};
        reg_err <= w_err;
      end
    end

    // Event pulses in the order of i3c_t_irq_raw bits 13 to 2, and the message entry
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_event
      if (!i_rst_n_core) begin
        reg_tgt_event <= 12'd0;
        reg_tgt_msg   <= 64'd0;
      end else begin
        reg_tgt_event <= {reg_close[3] & (reg_err == ENUM_ERR_CRC),
                          (reg_close[3] & (reg_err == ENUM_ERR_PAR)) | w_evt[LPARA_EV_PAR[3:0]],
                          reg_close[3] & (reg_err == ENUM_ERR_UNF),
                          w_word_bad, w_rst_chip, w_rst_per,
                          w_evt[LPARA_EV_SET[3:0]] | w_evt[LPARA_EV_MAX[3:0]],
                          w_evt[LPARA_EV_GRP[3:0]], w_evt[LPARA_EV_ADDR[3:0]],
                          w_event_hj, w_event_sw, reg_close[3] & reg_open & ~i_cfg_rx_rst};
        reg_tgt_msg   <= reg_close[3] ? {reg_cmd, 1'b1, reg_err, reg_type, 2'b00, reg_vt, 4'd0, reg_len}
                                      : reg_tgt_msg;
      end
    end

    // Host outputs
    assign o_tgt_event = reg_tgt_event;
    assign o_tgt_msg   = reg_tgt_msg;

    // --------------------------------------------------------------------------------------------
    // Transmit crossing, CDC-004, and word unpacker
    // --------------------------------------------------------------------------------------------

    // Read pointer of the SCL domain in binary. After a jump of the start point the old pointer
    // does
    // not count, until the SCL domain has loaded the start point.
    assign w_tx_rbin  = {w_tx_rsync[2], ^w_tx_rsync[2:1], ^w_tx_rsync};
    assign w_tx_rcore = reg_tx_jump ? reg_tx_base : w_tx_rbin;
    assign w_tx_occ   = reg_tx_wptr - w_tx_rcore;
    assign w_tx_full  = w_tx_occ[2];

    // Left-over bytes are dropped when a read is closed, or on a transmit reset. The start point is
    // sampled in the fifth address bit, so a reset waits for a moment outside a header.
    assign w_flush_safe = ~reg_tgt_en | (~(reg_open & w_is_rd) & (w_mode_now == 2'd0)
                                         & (~reg_line_busy | w_evt[LPARA_EV_START[3:0]]));

    // Registered flush conditions (depth). The kind of the message is stable long before its last
    // close cycle, and the fifth address bit comes many cycles after the safe moment has ended.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_flush
      if (!i_rst_n_core) begin
        reg_flush_safe <= 1'b0;
        reg_is_rd      <= 1'b0;
      end else begin
        reg_flush_safe <= w_flush_safe;
        reg_is_rd      <= w_is_rd;
      end
    end

    // Drop the bytes and move the start point
    assign w_flush      = (reg_close[3] & reg_is_rd) | (reg_flush_pend & reg_flush_safe);

    // Unpacker decisions
    assign w_arm_go       = reg_arm_pend & ~reg_arm & ~reg_flush_pend & ~i_cfg_tx_rst & ~w_flush;
    assign w_left_one     = (reg_left == 16'd1);
    assign w_tx_wr        = reg_tx_word_vld & ~w_tx_full & ~w_flush & ~(|reg_close);
    assign o_tgt_tx_ready = reg_arm & ~reg_tx_word_vld & ~reg_left_none & ~w_flush & i_tgt_tx_valid;
    assign w_tx_wptr_nxt  = reg_tx_wptr + {2'b00, w_tx_wr};

    // Armed message: a new one waits until the last one is closed
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_arm
      if (!i_rst_n_core) begin
        reg_arm_pend   <= 1'b0;
        reg_arm        <= 1'b0;
        reg_pend_vt    <= 2'd0;
        reg_pend_len   <= 16'd0;
        reg_tx_vt      <= 2'd0;
        reg_tx_len     <= 16'd0;
        reg_flush_pend <= 1'b0;
      end else begin
        reg_arm_pend   <= i_tgt_arm | (reg_arm_pend & ~w_arm_go & ~i_cfg_tx_rst);
        reg_arm        <= w_arm_go | (reg_arm & ~w_flush);
        reg_pend_vt    <= i_tgt_arm ? i_cfg_msg_vt : reg_pend_vt;
        reg_pend_len   <= i_tgt_arm ? i_cfg_msg_len : reg_pend_len;
        reg_tx_vt      <= w_arm_go ? reg_pend_vt : reg_tx_vt;
        reg_tx_len     <= w_arm_go ? reg_pend_len : reg_tx_len;
        reg_flush_pend <= i_cfg_tx_rst | (reg_flush_pend & ~w_flush);
      end
    end

    // Bytes that left the FIFO: total minus occupancy. Bit 3 of the low part is the borrow, which
    // selects the upper part minus one, so no borrow passes through 16 bits (depth)
    assign w_sent_low  = {1'b0, reg_total[2:0]} - {1'b0, reg_occ};
    assign w_total_dec = reg_total[15:3] - 13'd1;

    // Word, byte index, number of bytes that are left, its zero flag; the bytes that entered the
    // FIFO
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_unpack
      if (!i_rst_n_core) begin
        reg_tx_word     <= 32'd0;
        reg_tx_word_vld <= 1'b0;
        reg_tx_idx      <= 2'd0;
        reg_left        <= 16'd0;
        reg_left_none   <= 1'b1;
        reg_total       <= 16'd0;
        reg_occ         <= 3'd0;
        reg_sent        <= 16'd0;
      end else begin
        reg_tx_word     <= o_tgt_tx_ready ? i_tgt_tx_data
                                          : (w_tx_wr ? {8'd0, reg_tx_word[31:8]} : reg_tx_word);
        reg_tx_word_vld <= o_tgt_tx_ready
                           | (reg_tx_word_vld & ~w_flush & ~(w_tx_wr & ((&reg_tx_idx) | w_left_one)));
        reg_tx_idx      <= o_tgt_tx_ready ? 2'd0 : (reg_tx_idx + {1'b0, w_tx_wr});
        reg_left        <= w_arm_go ? reg_pend_len : (reg_left - {15'd0, w_tx_wr});
        reg_left_none   <= w_arm_go ? ~(|reg_pend_len) : (w_tx_wr ? w_left_one : reg_left_none);
        reg_total       <= w_arm_go ? 16'd0 : (reg_total + {15'd0, w_tx_wr});
        reg_occ         <= w_tx_occ;
        reg_sent        <= {w_sent_low[3] ? w_total_dec : reg_total[15:3], w_sent_low[2:0]};
      end
    end

    // FIFO memory, write pointer and start point
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tx_wr
      if (!i_rst_n_core) begin
        reg_tx_mem   <= 36'd0;
        reg_tx_wptr  <= 3'd0;
        reg_tx_wgray <= 3'd0;
        reg_tx_base  <= 3'd0;
        reg_tx_jump  <= 1'b0;
      end else begin
        reg_tx_wptr  <= w_tx_wptr_nxt;
        reg_tx_wgray <= w_tx_wptr_nxt ^ {1'b0, w_tx_wptr_nxt[2:1]};
        reg_tx_base  <= w_flush ? reg_tx_wptr : reg_tx_base;
        reg_tx_jump  <= w_flush | (reg_tx_jump & (w_tx_rbin != reg_tx_base));
        if (w_tx_wr)
          reg_tx_mem[reg_tx_wptr[1:0]] <= {w_left_one, reg_tx_word[7:0]};
      end
    end

    // Read side, SCL falling edge
    assign w_tx_rptr_nxt = i_tx_load ? reg_tx_base : (reg_tx_rptr + {2'b00, i_tx_pop});

    // Read pointer
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_tx_rd
      if (!i_rst_n_scl) begin
        reg_tx_rptr  <= 3'd0;
        reg_tx_rgray <= 3'd0;
      end else begin
        reg_tx_rptr  <= w_tx_rptr_nxt;
        reg_tx_rgray <= w_tx_rptr_nxt ^ {1'b0, w_tx_rptr_nxt[2:1]};
      end
    end

    // Head of the FIFO; target and length are stable while the FIFO holds a byte
    assign o_tx_byte  = reg_tx_mem[reg_tx_rptr[1:0]];
    assign o_tx_empty = (reg_tx_rgray == w_tx_wsync);
    assign o_tx_vt    = reg_tx_vt;
    assign o_tx_len   = reg_tx_len;

    // --------------------------------------------------------------------------------------------
    // Bus timers and switch-on
    // --------------------------------------------------------------------------------------------

    // Line state. A level that the SCL side samples right after a START may change only while SCL
    // is
    // low or SDA is high: the falling edge that samples it is then far enough away.
    assign w_high     = i_scl_sync & i_sda_sync;
    assign w_safe     = ~i_scl_sync | i_sda_sync;
    assign w_scl_fall = reg_scl_last & ~i_scl_sync;

    // Busy from START to STOP, or until the idle time. Reset value 1: the state is unknown. Before
    // the target follows the bus, the available time is enough.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_line
      if (!i_rst_n_core) begin
        reg_scl_last  <= 1'b1;
        reg_sda_last  <= 1'b1;
        reg_line_busy <= 1'b1;
      end else begin
        reg_scl_last  <= i_scl_sync;
        reg_sda_last  <= i_sda_sync;
        reg_line_busy <= (reg_line_busy & ~(reg_scl_last & i_scl_sync & ~reg_sda_last & i_sda_sync)
                          & ~reg_idle_ok & (reg_tgt_en | ~reg_aval_ok))
                         | (reg_scl_last & i_scl_sync & reg_sda_last & ~i_sda_sync);
      end
    end

    // Bus available time in core cycles, bus idle time in ticks of 1 us, both restart on activity
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_timer
      if (!i_rst_n_core) begin
        reg_aval_cnt <= 16'd0;
        reg_aval_ok  <= 1'b0;
        reg_tick_cnt <= 10'd0;
        reg_tick     <= 1'b0;
        reg_idle_cnt <= 16'd0;
        reg_idle_ok  <= 1'b0;
      end else if (!w_high) begin
        reg_aval_cnt <= i_cfg_aval;
        reg_aval_ok  <= 1'b0;
        reg_tick_cnt <= i_cfg_tick;
        reg_tick     <= 1'b0;
        reg_idle_cnt <= i_cfg_idle;
        reg_idle_ok  <= 1'b0;
      end else begin
        reg_aval_cnt <= w_cfg_on ? (reg_aval_cnt - {15'd0, |reg_aval_cnt}) : i_cfg_aval;
        reg_aval_ok  <= ~(|reg_aval_cnt) & w_cfg_on;
        reg_tick_cnt <= (reg_tick_cnt <= 10'd1) ? i_cfg_tick : (reg_tick_cnt - 10'd1);
        reg_tick     <= (reg_tick_cnt <= 10'd1);
        reg_idle_cnt <= w_cfg_on ? (reg_idle_cnt - {15'd0, reg_tick & (|reg_idle_cnt)}) : i_cfg_idle;
        reg_idle_ok  <= ~(|reg_idle_cnt) & w_cfg_on;
      end
    end

    // The target follows the bus from a quiet moment on, and leaves it at a quiet moment. While
    // this
    // IP is the active controller the target does not listen, but keeps its addresses.
    assign w_sc_on     = (|i_cfg_sc_en) & (PARA_EN_HANDOFF != 32'd0);
    assign w_cfg_on    = i_cfg_en | w_sc_on;
    assign o_sc_da_vld = w_sc_on & w_da_vld[0];
    assign w_want_en   = w_cfg_on & ~i_role_active;

    // Switch-on moment
    assign w_en_go = ~reg_tgt_en & w_want_en & w_high & reg_aval_ok & ~reg_line_busy & ~reg_tgt_clr;

    // Enable and switch-off
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_en
      if (!i_rst_n_core) begin
        reg_tgt_en  <= 1'b0;
        reg_tgt_clr <= 1'b1;
      end else begin
        reg_tgt_en  <= reg_tgt_en ? (w_want_en | ~w_high | reg_line_busy) : w_en_go;
        reg_tgt_clr <= ~w_cfg_on & (reg_tgt_clr | ~reg_tgt_en);
      end
    end

    // Address preset: after this IP left the active controller role, entry 0 starts with the
    // address
    // of i3c_hc_addr. The address and its toggle change only in the switch-on cycle. That cycle
    // comes before the START of the new controller, so before the pulse that reports the handoff.
    assign w_gave   = reg_gave | (w_sc_on & reg_act_dly & ~i_role_active);
    assign w_preset = w_en_go & w_gave & i_cfg_hc_addr[7] & (PARA_EN_HANDOFF != 32'd0);

    // Preset registers
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_preset
      if (!i_rst_n_core) begin
        reg_act_dly    <= 1'b0;
        reg_gave       <= 1'b0;
        reg_pre_toggle <= 1'b0;
        reg_pre_addr   <= 7'd0;
      end else begin
        reg_act_dly    <= i_role_active;
        reg_gave       <= w_gave & w_sc_on & ~i_role_active & ~w_en_go;
        reg_pre_toggle <= reg_pre_toggle ^ w_preset;
        reg_pre_addr   <= w_preset ? i_cfg_hc_addr[6:0] : reg_pre_addr;
      end
    end

    // The completed handoff needs no action here, because the address is already in use
    assign w_unused_give = &{1'b0, i_role_give_req};

    // Preset for u_tgt_ccc
    assign o_da_pre_toggle = reg_pre_toggle;
    assign o_da_pre_addr   = reg_pre_addr;

    // Enable and switch-off of the SCL side
    assign o_tgt_en  = reg_tgt_en;
    assign o_tgt_clr = reg_tgt_clr;

    // --------------------------------------------------------------------------------------------
    // Request logic
    // --------------------------------------------------------------------------------------------

    // Candidates: software, the standby role request, and the Hot-Join condition
    assign w_in_idle   = (reg_fsm_req_current_state == ENUM_ST_REQ_IDLE);
    assign w_in_sent   = (reg_fsm_req_current_state == ENUM_ST_REQ_SENT);
    assign w_ask_hj    = (PARA_EN_HOT_JOIN != 32'd0)
                         & (i_cfg_hj_en | (w_sc_on & (i_cfg_sc_en == LPARA_SC_JOIN[1:0])))
                         & reg_hj_on & ~(|w_da_vld) & reg_tgt_en & ~reg_hj_ok & reg_idle_ok;

    // Any candidate starts a request
    assign w_req_start = (reg_ask_sw | reg_ask_sc | w_ask_hj) & ~reg_req_pend;

    // Type and target of the chosen candidate
    assign w_cand_type = reg_ask_sw ? (i_cfg_req_type ? ENUM_REQ_ROLE : ENUM_REQ_IBI)
                                    : (reg_ask_sc ? ENUM_REQ_ROLE : ENUM_REQ_HJ);

    // Virtual target of the candidate
    assign w_cand_vt   = (reg_ask_sw & ~i_cfg_req_type) ? i_cfg_req_vt : 2'd0;

    // Permission of the candidate in the idle state, of the running request in the other states
    assign w_chk_type = w_in_idle ? w_cand_type : reg_req_type;
    assign w_chk_vt   = w_in_idle ? w_cand_vt : reg_req_vt;

    // Permission by type
    always_comb begin : p_com_allowed
      w_req_allowed = 1'b0;
      case (w_chk_type)
        ENUM_REQ_IBI:  w_req_allowed = reg_ibi_on & w_da_vld[w_chk_vt] & reg_tgt_en;
        ENUM_REQ_ROLE: w_req_allowed = reg_crr_on & w_da_vld[0] & reg_tgt_en & (PARA_EN_HANDOFF != 32'd0);
        ENUM_REQ_HJ:   w_req_allowed = reg_hj_on & ~(|w_da_vld) & reg_tgt_en;
        default:       w_req_allowed = 1'b0;
      endcase
    end

    // The controller has taken the permission of the last request away
    always_comb begin : p_com_off
      w_req_off = 1'b0;
      case (reg_req_type)
        ENUM_REQ_IBI:  w_req_off = ~reg_ibi_on;
        ENUM_REQ_ROLE: w_req_off = ~reg_crr_on;
        ENUM_REQ_HJ:   w_req_off = ~reg_hj_on;
        default:       w_req_off = 1'b0;
      endcase
    end

    // A request that is not allowed gets its result at once
    assign w_req_take = w_in_idle & w_req_start & w_req_allowed;
    assign w_req_deny = w_in_idle & w_req_start & ~w_req_allowed;

    // Bus condition: available time after a STOP, or idle time for Hot-Join. The SDA value of the
    // SCL
    // side must be 0, because the start request only switches the driver on.
    assign w_cond_ok = ((reg_req_type == ENUM_REQ_HJ) ? reg_idle_ok : reg_aval_ok) & ~reg_line_busy
                       & reg_req_pend & (w_val_sync[1] == w_val_sync[0]);

    // Pull SDA low, or give the request up
    assign w_pull    = (reg_fsm_req_current_state == ENUM_ST_REQ_COND) & w_cond_ok & w_high
                       & ~w_evt[LPARA_EV_START[3:0]] & ~w_drop;

    // Cancelled, or the permission is gone
    assign w_drop    = w_safe & (reg_cancel | ~w_req_allowed) & ~w_evt[LPARA_EV_START[3:0]];

    // Result from the SCL side. The end of the frame without a result means that the header was not
    // used, or that the controller ended the payload early.
    assign w_res_code  = req_res_type_def'(w_rx_entry[2:0]);
    assign w_res_lost  = w_pop_req & (w_res_code == ENUM_RES_LOST);
    assign w_res_final = w_pop_req & ((w_res_code == ENUM_RES_DONE) | (w_res_code == ENUM_RES_NACK));
    assign w_sent_end  = w_in_sent & w_frame_now & ~reg_skip;

    // Next state
    always_comb begin : p_com_req_state
      w_fsm_req_nxt_state = reg_fsm_req_current_state;
      case (reg_fsm_req_current_state)
        ENUM_ST_REQ_IDLE: begin
          if (w_req_take)
            w_fsm_req_nxt_state = ENUM_ST_REQ_COND;
        end
        ENUM_ST_REQ_COND: begin
          casez ({w_evt[LPARA_EV_START[3:0]] & reg_req_pend, w_drop, w_pull})
            3'b1??:  w_fsm_req_nxt_state = ENUM_ST_REQ_SENT;
            3'b01?:  w_fsm_req_nxt_state = ENUM_ST_REQ_DONE;
            3'b001:  w_fsm_req_nxt_state = ENUM_ST_REQ_PULL;
            default: w_fsm_req_nxt_state = ENUM_ST_REQ_COND;
          endcase
        end
        ENUM_ST_REQ_PULL: begin
          if (w_scl_fall)
            w_fsm_req_nxt_state = ENUM_ST_REQ_SENT;
        end
        ENUM_ST_REQ_SENT: begin
          casez ({w_res_final | (w_sent_end & reg_acked), w_res_lost | w_sent_end})
            2'b1?:   w_fsm_req_nxt_state = ENUM_ST_REQ_DONE;
            2'b01:   w_fsm_req_nxt_state = ENUM_ST_REQ_COND;
            default: w_fsm_req_nxt_state = ENUM_ST_REQ_SENT;
          endcase
        end
        ENUM_ST_REQ_DONE: begin
          w_fsm_req_nxt_state = ENUM_ST_REQ_IDLE;
        end
        default: begin
          w_fsm_req_nxt_state = ENUM_ST_REQ_IDLE;
        end
      endcase
    end

    // State register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_req_state
      if (!i_rst_n_core)
        reg_fsm_req_current_state <= ENUM_ST_REQ_IDLE;
      else
        reg_fsm_req_current_state <= w_fsm_req_nxt_state;
    end

    // Request registers
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_req
      if (!i_rst_n_core) begin
        reg_ask_sw       <= 1'b0;
        reg_ask_sc       <= 1'b0;
        reg_cancel       <= 1'b0;
        reg_req_type     <= ENUM_REQ_IBI;
        reg_req_vt       <= 2'd0;
        reg_req_sc       <= 1'b0;
        reg_req_pend     <= 1'b0;
        reg_acked        <= 1'b0;
        reg_skip         <= 1'b0;
        reg_start_toggle <= 1'b0;
      end else begin
        reg_ask_sw       <= i_cfg_req_start | (reg_ask_sw & ~(w_in_idle & w_req_start));
        reg_ask_sc       <= (i_cfg_sc_crr_send & w_sc_on)
                            | (reg_ask_sc & ~(w_in_idle & w_req_start & ~reg_ask_sw));
        reg_cancel       <= ~w_in_idle & (reg_cancel | i_cfg_req_cancel);
        reg_req_type     <= w_req_take ? w_cand_type : reg_req_type;
        reg_req_vt       <= w_req_take ? w_cand_vt : reg_req_vt;
        reg_req_sc       <= (w_req_take | w_req_deny) ? (reg_ask_sc & ~reg_ask_sw) : reg_req_sc;
        reg_req_pend     <= w_safe ? (~w_in_idle & (reg_fsm_req_current_state != ENUM_ST_REQ_DONE))
                                   : reg_req_pend;
        reg_acked        <= w_in_sent & (reg_acked | (w_pop_req & (w_res_code == ENUM_RES_OFF)));
        reg_skip         <= (reg_fsm_req_current_state == ENUM_ST_REQ_COND) | (reg_skip & ~w_frame_now);
        reg_start_toggle <= reg_start_toggle ^ w_pull;
      end
    end

    // Result of the finished request. A refusal turns into "refused and disabled" when the
    // controller
    // takes the permission away before the next STOP.
    assign w_done_now = reg_fsm_req_current_state == ENUM_ST_REQ_DONE;

    // Result registers
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_result
      if (!i_rst_n_core) begin
        reg_result  <= ENUM_RES_NONE;
        reg_watch   <= 1'b0;
        reg_crr_res <= ENUM_CRR_NONE;
        reg_hj_ok   <= 1'b0;
        reg_hj_done <= 1'b0;
      end else begin
        casez ({w_req_deny, w_req_take, w_in_sent & w_res_final, w_sent_end & reg_acked,
                (reg_fsm_req_current_state == ENUM_ST_REQ_COND) & w_drop, reg_watch & w_req_off})
          6'b1?????: reg_result <= ENUM_RES_OFF;
          6'b01????: reg_result <= ENUM_RES_NONE;
          6'b001???: reg_result <= w_res_code;
          6'b0001??: reg_result <= ENUM_RES_SHORT;
          6'b00001?: reg_result <= reg_cancel ? ENUM_RES_CANC : ENUM_RES_OFF;
          6'b000001: reg_result <= ENUM_RES_OFF;
          default:   reg_result <= reg_result;
        endcase
        reg_watch   <= (w_in_sent & w_res_final & (w_res_code == ENUM_RES_NACK))
                       | (reg_watch & ~w_req_take & ~w_evt[LPARA_EV_STOP[3:0]]);
        reg_crr_res <= (reg_req_sc | (w_req_take & reg_ask_sc & ~reg_ask_sw)) ? w_crr_res : reg_crr_res;
        reg_hj_ok   <= ~reg_tgt_clr & (reg_hj_ok | (w_done_now & (reg_req_type == ENUM_REQ_HJ)
                                                    & (reg_result == ENUM_RES_DONE)));
        reg_hj_done <= ~reg_tgt_clr & (reg_hj_done | (w_done_now & (reg_req_type == ENUM_REQ_HJ)));
      end
    end

    // Result of the standby role request
    always_comb begin : p_com_crr
      w_crr_res = ENUM_CRR_WAIT;
      casez ({w_in_idle & ~w_req_take, reg_result})
        {1'b1, ENUM_RES_DONE}: w_crr_res = ENUM_CRR_ACK;
        {1'b1, ENUM_RES_NACK}: w_crr_res = ENUM_CRR_NACK;
        {1'b1, ENUM_RES_OFF}:  w_crr_res = ENUM_CRR_OFF;
        {1'b1, ENUM_RES_NONE}: w_crr_res = reg_crr_res;
        default:               w_crr_res = ENUM_CRR_WAIT;
      endcase
    end

    // Request events
    assign w_event_hj = w_done_now & (reg_req_type == ENUM_REQ_HJ);
    assign w_event_sw = (w_done_now & (reg_req_type != ENUM_REQ_HJ)) | w_req_deny;

    // Request for the SCL side: payload fields come from the registers, which software keeps stable
    assign o_start_toggle = reg_start_toggle;
    assign o_req_pend     = reg_req_pend;
    assign o_req_type     = reg_req_type;
    assign o_req_vt       = reg_req_vt;
    assign o_req_mdb_en   = o_ent_bcr[reg_req_vt][2];
    assign o_req_mdb      = i_cfg_req_mdb;
    assign o_req_plen     = i_cfg_req_plen;
    assign o_req_data     = i_cfg_req_dat;

    // A device that joins with Hot-Join takes part in the assignment only after its request
    assign o_daa_ok = ~i_cfg_hj_en | reg_hj_done | (PARA_EN_HOT_JOIN == 32'd0);

    // --------------------------------------------------------------------------------------------
    // State of the SCL side for the registers
    // --------------------------------------------------------------------------------------------

    // Levels that change slowly
    for (genvar b = 0; b < 32'd2; b++) begin : gen_lvl_sync
      // HDR mode of the bus
      m_vlsit_afifo_cell_sync u_sync_mode (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (i_tgt_hdr_mode[b]),
        .o_q         (w_mode_sync[b])
      );

      // SDA value flops of the SCL side
      m_vlsit_afifo_cell_sync u_sync_val (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (i_tgt_sda[b]),
        .o_q         (w_val_sync[b])
      );
    end

    // The SCL side leaves the HDR mode with the first SCL falling edge after the exit pattern, the
    // next frame. The exit event reports SDR at once, and holds until the SCL side has followed.
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_left_hdr
      if (!i_rst_n_core)
        reg_left_hdr <= 1'b0;
      else
        reg_left_hdr <= w_evt[LPARA_EV_EXIT[3:0]] | (reg_left_hdr & (|w_mode_sync));
    end

    // Mode of the bus as the core knows it
    assign w_mode_now = reg_left_hdr ? 2'd0 : w_mode_sync;

    // Target is addressed
    m_vlsit_afifo_cell_sync u_sync_busy (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (i_tgt_busy),
      .o_q         (w_busy_sync)
    );

    // The reset action ends with the first START after a STOP, or with the switch-off
    assign w_act_end = reg_tgt_clr | (reg_scl_last & i_scl_sync & reg_sda_last & ~i_sda_sync
                                      & ~reg_line_busy);

    // Settings of the controller, captured after their event
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_settings
      if (!i_rst_n_core) begin
        reg_ibi_on  <= 1'b1;
        reg_crr_on  <= 1'b1;
        reg_hj_on   <= 1'b1;
        reg_act_sts <= 2'd0;
        reg_rst_act <= LPARA_RST_NONE[3:0];
        reg_action  <= 8'd0;
        reg_mrl     <= 16'd0;
        reg_mwl     <= 16'd0;
        reg_max_we  <= 1'b0;
      end else begin
        reg_ibi_on  <= reg_tgt_clr | (w_evt[LPARA_EV_SET[3:0]] ? i_ccc_ibi_on : reg_ibi_on);
        reg_crr_on  <= reg_tgt_clr | (w_evt[LPARA_EV_SET[3:0]] ? i_ccc_crr_on : reg_crr_on);
        reg_hj_on   <= reg_tgt_clr | (w_evt[LPARA_EV_SET[3:0]] ? i_ccc_hj_on : reg_hj_on);
        reg_act_sts <= w_evt[LPARA_EV_SET[3:0]] ? i_ccc_act_sts : (reg_tgt_clr ? 2'd0 : reg_act_sts);
        reg_rst_act <= w_evt[LPARA_EV_SET[3:0]] ? i_ccc_rst_act
                                                : (w_act_end ? LPARA_RST_NONE[3:0] : reg_rst_act);
        reg_action  <= (w_evt[LPARA_EV_SET[3:0]] & (i_ccc_rst_act != LPARA_RST_NONE[3:0]))
                       ? {4'd0, i_ccc_rst_act} : reg_action;
        reg_mrl     <= w_evt[LPARA_EV_MAX[3:0]] ? i_ccc_mrl : reg_mrl;
        reg_mwl     <= w_evt[LPARA_EV_MAX[3:0]] ? i_ccc_mwl : reg_mwl;
        reg_max_we  <= w_evt[LPARA_EV_MAX[3:0]];
      end
    end

    for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_da
      if (v < PARA_VTGT_NUM) begin : gen_used
        logic [7:0] reg_da;
        logic       w_da_load;

        // Entry 0 can start with a preset address
        assign w_da_load = w_preset & (v == 32'd0);

        if (v == 32'd0) begin : gen_hc_addr
          logic reg_hc_we;

          // New address of entry 0 while the standby role is on, for i3c_hc_addr
          always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_hc_addr
            if (!i_rst_n_core)
              reg_hc_we <= 1'b0;
            else
              reg_hc_we <= w_sc_on & w_evt[LPARA_EV_ADDR[3:0]] & (i_dyn_addr[v] != reg_da);
          end

          // Pulse and value
          assign o_csr_hc_addr_we = reg_hc_we;
          assign o_csr_hc_addr    = reg_da;
        end

        // Dynamic address after its event
        always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_da
          if (!i_rst_n_core)
            reg_da <= 8'd0;
          else
            reg_da <= w_evt[LPARA_EV_ADDR[3:0]] ? i_dyn_addr[v]
                                                   : (w_da_load ? i_cfg_hc_addr
                                                                : (reg_tgt_clr ? 8'd0 : reg_da));
        end

        // Result for the registers and the request logic
        assign w_da_vld[v]     = reg_da[7];
        assign o_csr_da_vld[v] = reg_da[7];
        assign o_csr_da[v]     = reg_da[6:0];
      end else begin : gen_unused
        logic w_unused_da;

        // Entry that is not built
        assign w_da_vld[v]     = 1'b0;
        assign o_csr_da_vld[v] = 1'b0;
        assign o_csr_da[v]     = 7'd0;
        assign w_unused_da     = &{1'b0, i_dyn_addr[v]};
      end
    end

    for (genvar e = 0; e < LPARA_GRP_MAX; e++) begin : gen_grp
      if (e < LPARA_GRP_USED) begin : gen_used
        logic [7:0] reg_grp;

        // Group address after its event; a removed dynamic address also removes the groups
        always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_grp
          if (!i_rst_n_core)
            reg_grp <= 8'd0;
          else
            reg_grp <= (w_evt[LPARA_EV_GRP[3:0]] | w_evt[LPARA_EV_ADDR[3:0]])
                       ? i_grp_addr[e] : (reg_tgt_clr ? 8'd0 : reg_grp);
        end

        // Result for the registers
        assign o_csr_grp_vld[e] = reg_grp[7];
        assign o_csr_grp[e]     = reg_grp[6:0];
      end else begin : gen_unused
        logic w_unused_grp;

        // Entry that is not built
        assign o_csr_grp_vld[e] = 1'b0;
        assign o_csr_grp[e]     = 7'd0;
        assign w_unused_grp     = &{1'b0, i_grp_addr[e]};
      end
    end

    // Status for the registers
    assign o_csr_rst_act    = reg_rst_act;
    assign o_csr_act_sts    = reg_act_sts;
    assign o_csr_hdr_mode   = w_mode_now;
    assign o_csr_hj_on      = reg_hj_on;
    assign o_csr_crr_on     = reg_crr_on;
    assign o_csr_ibi_on     = reg_ibi_on;
    assign o_csr_act        = reg_tgt_en;
    assign o_csr_busy       = w_busy_sync & reg_line_busy;
    assign o_csr_req_result = reg_result;
    assign o_csr_req_pend   = ~w_in_idle | reg_ask_sw | reg_req_pend;
    assign o_csr_max_we     = reg_max_we;
    assign o_csr_mrl        = reg_mrl;
    assign o_csr_mwl        = reg_mwl;
    assign o_csr_per_req_we = reg_per_we;
    assign o_csr_sc_hj_done = reg_hj_done;
    assign o_csr_sc_crr     = reg_crr_res;
    assign o_csr_sc_action  = reg_action;

    // --------------------------------------------------------------------------------------------
    // Target reset and controller role
    // --------------------------------------------------------------------------------------------

    // Action of the reset pattern. Without an armed action the first pattern resets the peripheral,
    // and the next one the whole chip.
    assign w_rst_per  = w_evt[LPARA_EV_RST[3:0]]
                        & ((i_ccc_rst_act == LPARA_RST_PER[3:0])
                           | ((i_ccc_rst_act == LPARA_RST_NONE[3:0]) & ~i_ccc_escal));

    // Reset of the whole chip
    assign w_rst_chip = w_evt[LPARA_EV_RST[3:0]]
                        & ((i_ccc_rst_act == LPARA_RST_CHIP[3:0])
                           | ((i_ccc_rst_act == LPARA_RST_NONE[3:0]) & i_ccc_escal));

    // Role: the pulse comes with the acknowledged handoff command; u_ctrl_bit waits for its STOP
    assign w_acc_ok = w_sc_on & i_cfg_sc_acr_op & ~i_cfg_sc_dly_nak & ~i_cfg_sc_rx_nak & ~i_role_active;

    // Device lists hold the handoff back, and so does every message that put data into the queue
    assign w_dev_list = (reg_type == LPARA_MSG_CCC[3:0])
                        & ((reg_cmd[7:0] == LPARA_DEFTGTS[7:0]) | (reg_cmd[7:0] == LPARA_DEFGRPA[7:0]));

    // Load pulses of i3c_sc_ctrl.dly_nak and rx_nak
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_nak
      if (!i_rst_n_core) begin
        reg_dly_nak_we <= 1'b0;
        reg_rx_nak_we  <= 1'b0;
      end else begin
        reg_dly_nak_we <= w_sc_on & reg_open & reg_close[3] & w_dev_list & (reg_err != ENUM_ERR_PAR);
        reg_rx_nak_we  <= w_sc_on & reg_open & reg_close[3] & ~w_is_rd & (|reg_len)
                          & (w_dev_list | (reg_type != LPARA_MSG_CCC[3:0]));
      end
    end

    // Reset outputs, role pulses and standby events
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rst_role
      if (!i_rst_n_core) begin
        reg_per_we    <= 1'b0;
        reg_per_req   <= 1'b0;
        reg_chip_req  <= 1'b0;
        reg_role_take <= 1'b0;
        reg_sc_event  <= 6'd0;
      end else begin
        reg_per_we    <= w_rst_per;
        reg_per_req   <= i_cfg_per_req;
        reg_chip_req  <= reg_chip_req | w_rst_chip;
        reg_role_take <= w_sc_on & w_evt[LPARA_EV_ROLE[3:0]];
        reg_sc_event  <= ~w_sc_on ? 6'd0
                                  : {w_event_sw & reg_req_sc, w_evt[LPARA_EV_ADDR[3:0]],
                                         w_evt[LPARA_EV_NAK[3:0]] & i_ccc_acc_nak,
                                         w_rst_per | w_rst_chip, w_evt[LPARA_EV_SET[3:0]],
                                         w_evt[LPARA_EV_NAK[3:0]] & ~i_ccc_acc_nak};
      end
    end

    // Outputs
    assign o_ctrl_rst_per_req  = reg_per_req;
    assign o_ctrl_rst_chip_req = reg_chip_req;
    assign o_role_take_req     = reg_role_take;
    assign o_sc_event          = reg_sc_event;
    assign o_csr_dly_nak_we    = reg_dly_nak_we;
    assign o_csr_rx_nak_we     = reg_rx_nak_we;

    // --------------------------------------------------------------------------------------------
    // Live status for the SCL domain
    // --------------------------------------------------------------------------------------------

    // Request toggle to the SCL domain
    m_vlsit_afifo_cell_sync u_sync_live_req (
      .i_clk_dst   (i_clk_scl),
      .i_rst_n_dst (i_rst_n_scl),
      .i_d         (reg_live_req),
      .o_q         (w_live_req_scl)
    );

    // Acknowledge toggle to the core
    m_vlsit_afifo_cell_sync u_sync_live_ack (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (reg_live_ack),
      .o_q         (w_live_ack_sync)
    );

    // The held copy changes only after the SCL domain has taken the last one
    assign w_live = {i_cfg_vendor, i_cfg_act_mode, i_cfg_pend, i_cfg_sc_slept, i_cfg_sc_dly_nak, w_acc_ok};

    // Held copy and its request
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_live
      if (!i_rst_n_core) begin
        reg_live     <= 17'd0;
        reg_live_req <= 1'b0;
      end else if ((w_live != reg_live) & (reg_live_req == w_live_ack_sync)) begin
        reg_live     <= w_live;
        reg_live_req <= ~reg_live_req;
      end
    end

    // SCL side of the status
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_live_scl
      if (!i_rst_n_scl) begin
        reg_live_scl <= 17'd0;
        reg_live_ack <= 1'b0;
      end else begin
        reg_live_scl <= (w_live_req_scl ^ reg_live_ack) ? reg_live : reg_live_scl;
        reg_live_ack <= w_live_req_scl;
      end
    end

    // Fields for u_tgt_ccc
    assign {o_sts_vendor, o_sts_act_mode, o_sts_pend, o_sts_slept, o_sts_dly_nak, o_sts_acc_ok} = reg_live_scl;

    // --------------------------------------------------------------------------------------------
    // Identity
    // --------------------------------------------------------------------------------------------

    // Identity of the virtual targets in fixed vectors, missing entries are 0
    always_comb begin : p_com_vt
      w_vt_en     = 4'h0;
      w_vt_sa_vld = 4'h0;
      w_vt_sa     = 28'h0;
      w_vt_bcr    = 32'h0;
      w_vt_dcr    = 32'h0;
      w_vt_pidh   = 64'h0;
      w_vt_pidl   = 128'h0;
      w_vt_en[PARA_VTGT_NUM-1:0]     = i_cfg_vt_en;
      w_vt_sa_vld[PARA_VTGT_NUM-1:0] = i_cfg_sa_vld;
      w_vt_sa[PARA_VTGT_NUM-1:0]     = i_cfg_sa;
      w_vt_bcr[PARA_VTGT_NUM-1:0]    = i_cfg_bcr;
      w_vt_dcr[PARA_VTGT_NUM-1:0]    = i_cfg_dcr;
      w_vt_pidh[PARA_VTGT_NUM-1:0]   = i_cfg_pidh;
      w_vt_pidl[PARA_VTGT_NUM-1:0]   = i_cfg_pidl;
    end

    for (genvar v = 1; v < LPARA_VT_MAX; v++) begin : gen_ent
      // Entries 1 to 3 come from the registers; the speed limit bit is common
      assign o_ent_on[v]     = w_vt_en[v];
      assign o_ent_sa_vld[v] = w_vt_sa_vld[v];
      assign o_ent_sa[v]     = w_vt_sa[v];
      assign o_ent_pid[v]    = {w_vt_pidh[v], w_vt_pidl[v]};
      assign o_ent_bcr[v]    = {w_vt_bcr[v][7:1], w_vt_bcr[v][0] | i_cfg_sts_max};
      assign o_ent_dcr[v]    = w_vt_dcr[v];
    end

    if (PARA_EN_HANDOFF != 32'd0) begin : gen_standby
      logic        reg_sc_on;
      logic        reg_rst_chip;
      logic [2:0]  reg_daa;
      logic        reg_xact;
      logic        reg_sa_vld;
      logic [6:0]  reg_sa;
      logic [4:0]  reg_bcr_var;
      logic [7:0]  reg_dcr;
      logic [46:0] reg_pid;
      logic [6:0]  reg_gcap;
      logic        reg_clr_da;
      logic [15:0] reg_time;

      // Standby settings, sampled when the standby role is switched on
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_standby
        if (!i_rst_n_core) begin
          reg_sc_on    <= 1'b0;
          reg_rst_chip <= 1'b0;
          reg_daa      <= 3'd0;
          reg_xact     <= 1'b0;
          reg_sa_vld   <= 1'b0;
          reg_sa       <= 7'd0;
          reg_bcr_var  <= 5'd0;
          reg_dcr      <= 8'd0;
          reg_pid      <= 47'd0;
          reg_gcap     <= 7'd0;
          reg_clr_da   <= 1'b0;
          reg_time     <= 16'd0;
        end else begin
          reg_sc_on <= w_sc_on;
          if (w_sc_on & ~reg_sc_on) begin
            reg_rst_chip <= i_cfg_sc_rst_chip;
            reg_daa      <= {i_cfg_sc_daa_ent, i_cfg_sc_daa_dasa, i_cfg_sc_daa_aasa};
            reg_xact     <= i_cfg_sc_xact_en;
            reg_sa_vld   <= i_cfg_sc_sa_vld;
            reg_sa       <= i_cfg_sc_sa;
            reg_bcr_var  <= i_cfg_sc_bcr_var;
            reg_dcr      <= i_cfg_sc_dcr;
            reg_pid      <= {i_cfg_sc_pid_hi, i_cfg_sc_pid};
            reg_gcap     <= {i_cfg_sc_gcap1, i_cfg_sc_gcap2};
            reg_clr_da   <= i_cfg_sc_clr_da;
            reg_time     <= {i_cfg_sc_per_time, i_cfg_sc_chip_time};
          end
        end
      end

      // Entry 0: standby identity while the standby role is on. Its ID type bit is 0 (fixed value).
      assign o_ent_on[0]     = reg_sc_on | w_vt_en[0];
      assign o_ent_sa_vld[0] = reg_sc_on ? reg_sa_vld : w_vt_sa_vld[0];
      assign o_ent_sa[0]     = reg_sc_on ? reg_sa : w_vt_sa[0];
      assign o_ent_pid[0]    = reg_sc_on ? {reg_pid[46:32], 1'b0, reg_pid[31:0]}
                                         : {w_vt_pidh[0], w_vt_pidl[0]};

      // Characteristics
      assign o_ent_bcr[0]    = reg_sc_on ? {LPARA_BCR_ROLE[2:0], reg_bcr_var}
                                         : {w_vt_bcr[0][7:1], w_vt_bcr[0][0] | i_cfg_sts_max};

      // Device type
      assign o_ent_dcr[0]    = reg_sc_on ? reg_dcr : w_vt_dcr[0];

      // Options that belong to the whole target
      assign {o_ent_per_time, o_ent_chip_time} = reg_sc_on ? reg_time : {i_cfg_per_time, i_cfg_chip_time};
      assign {o_ent_gcap1, o_ent_gcap2}        = reg_gcap;
      assign {o_ent_daa_ent, o_ent_daa_dasa, o_ent_daa_aasa} = reg_sc_on ? reg_daa : 3'b111;
      assign o_ent_sc_on     = reg_sc_on;
      assign o_ent_rst_chip  = reg_rst_chip | ~reg_sc_on;
      assign o_ent_clr_da    = reg_clr_da | ~reg_sc_on;
      assign o_ent_nack_priv = i_cfg_nack_all | (reg_sc_on & ~reg_xact);
    end else begin : gen_no_standby
      logic w_unused_sc;

      // Entry 0 from the registers, all assignment methods on
      assign o_ent_on[0]     = w_vt_en[0];
      assign o_ent_sa_vld[0] = w_vt_sa_vld[0];
      assign o_ent_sa[0]     = w_vt_sa[0];
      assign o_ent_pid[0]    = {w_vt_pidh[0], w_vt_pidl[0]};
      assign o_ent_bcr[0]    = {w_vt_bcr[0][7:1], w_vt_bcr[0][0] | i_cfg_sts_max};
      assign o_ent_dcr[0]    = w_vt_dcr[0];

      // Options of a target without a standby role
      assign o_ent_per_time  = i_cfg_per_time;
      assign o_ent_chip_time = i_cfg_chip_time;
      assign o_ent_gcap1     = 3'd0;
      assign o_ent_gcap2     = 4'd0;
      assign o_ent_sc_on     = 1'b0;
      assign o_ent_daa_ent   = 1'b1;
      assign o_ent_daa_dasa  = 1'b1;
      assign o_ent_daa_aasa  = 1'b1;
      assign o_ent_rst_chip  = 1'b1;
      assign o_ent_clr_da    = 1'b1;
      assign o_ent_nack_priv = i_cfg_nack_all;

      // Standby settings that are not used
      assign w_unused_sc = &{1'b0, i_cfg_sc_rst_chip, i_cfg_sc_daa_ent, i_cfg_sc_daa_dasa,
                             i_cfg_sc_daa_aasa, i_cfg_sc_xact_en, i_cfg_sc_sa_vld, i_cfg_sc_sa,
                             i_cfg_sc_bcr_var, i_cfg_sc_dcr, i_cfg_sc_pid_hi, i_cfg_sc_pid,
                             i_cfg_sc_gcap1, i_cfg_sc_gcap2, i_cfg_sc_clr_da, i_cfg_sc_per_time,
                             i_cfg_sc_chip_time};
    end
  end else begin : gen_no_tgt
    // Without the target role the outputs keep the idle value
    assign o_tgt_tx_ready      = 1'b0;
    assign o_tgt_rx_valid      = 1'b0;
    assign o_tgt_rx_data       = 32'h0;
    assign o_tgt_event         = 12'h0;
    assign o_tgt_msg           = 64'h0;
    assign o_role_take_req     = 1'b0;
    assign o_tx_byte           = 9'h0;
    assign o_tx_empty          = 1'b0;
    assign o_tx_vt             = 2'h0;
    assign o_tx_len            = 16'h0;
    assign o_tgt_en            = 1'b0;
    assign o_tgt_clr           = 1'b0;
    assign o_start_toggle      = 1'b0;
    assign o_req_pend          = 1'b0;
    assign o_req_type          = 2'h0;
    assign o_req_vt            = 2'h0;
    assign o_req_mdb_en        = 1'b0;
    assign o_req_mdb           = 8'h0;
    assign o_req_plen          = 3'h0;
    assign o_req_data          = 32'h0;
    assign o_daa_ok            = 1'b0;
    assign o_da_pre_toggle     = 1'b0;
    assign o_da_pre_addr       = 7'h0;
    assign o_sts_vendor        = 8'h0;
    assign o_sts_act_mode      = 2'h0;
    assign o_sts_pend          = 4'h0;
    assign o_sts_slept         = 1'b0;
    assign o_sts_dly_nak       = 1'b0;
    assign o_sts_acc_ok        = 1'b0;
    assign o_ent_on            = 4'h0;
    assign o_ent_sa_vld        = 4'h0;
    assign o_ent_sa            = 28'h0;
    assign o_ent_pid           = 192'h0;
    assign o_ent_bcr           = 32'h0;
    assign o_ent_dcr           = 32'h0;
    assign o_ent_per_time      = 8'h0;
    assign o_ent_chip_time     = 8'h0;
    assign o_ent_gcap1         = 3'h0;
    assign o_ent_gcap2         = 4'h0;
    assign o_ent_sc_on         = 1'b0;
    assign o_ent_daa_ent       = 1'b0;
    assign o_ent_daa_dasa      = 1'b0;
    assign o_ent_daa_aasa      = 1'b0;
    assign o_ent_rst_chip      = 1'b0;
    assign o_ent_clr_da        = 1'b0;
    assign o_ent_nack_priv     = 1'b0;
    assign o_csr_da_vld        = 4'h0;
    assign o_sc_da_vld         = 1'b0;
    assign o_csr_da            = 28'h0;
    assign o_csr_grp_vld       = 16'h0;
    assign o_csr_grp           = 112'h0;
    assign o_csr_rst_act       = 4'h0;
    assign o_csr_act_sts       = 2'h0;
    assign o_csr_hdr_mode      = 2'h0;
    assign o_csr_hj_on         = 1'b0;
    assign o_csr_crr_on        = 1'b0;
    assign o_csr_ibi_on        = 1'b0;
    assign o_csr_act           = 1'b0;
    assign o_csr_busy          = 1'b0;
    assign o_csr_req_result    = 3'h0;
    assign o_csr_req_pend      = 1'b0;
    assign o_csr_max_we        = 1'b0;
    assign o_csr_mrl           = 16'h0;
    assign o_csr_mwl           = 16'h0;
    assign o_csr_per_req_we    = 1'b0;
    assign o_csr_sc_hj_done    = 1'b0;
    assign o_csr_sc_crr        = 3'h0;
    assign o_csr_sc_action     = 8'h0;
    assign o_csr_dly_nak_we    = 1'b0;
    assign o_csr_rx_nak_we     = 1'b0;
    assign o_csr_hc_addr_we    = 1'b0;
    assign o_csr_hc_addr       = 8'h0;
    assign o_sc_event          = 6'h0;
    assign o_ctrl_rst_per_req  = 1'b0;
    assign o_ctrl_rst_chip_req = 1'b0;
  end

endmodule
