/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Second copy of the core clock logic, and its compare (M14; SM-04B, SM-06,
 *                SM-07). It holds the register block, the host logic, the three modules of the
 *                controller role, the output flops of the controller in m_i3c_pad (DEC-051) and,
 *                with PARA_ASIL_TARGET 2, the target core. It runs two
 *                core cycles behind the first copy. Signals from logic without a copy pass two
 *                delay flops. There is one clock here and no synchronizer (DEC-040).
 *                The settings are compared directly: a difference that lasts 32 cycles is an error.
 *                All other outputs are compared in each cycle. Values of the target engines are
 *                taken over with the event that also makes the first copy take them.
 */
`timescale 1ns/1ps

module m_i3c_sfty_dcls #(
  // Parameter Description: safety mechanisms, 0 = none, 1 = set for ASIL B, 2 = set for ASIL D.
  // Parameter values: 0 to 2; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ASIL_TARGET = 32'd0,
  // Parameter Description: number of entries of the device tables.
  // Parameter values: 4, 8, 16 or 32; default is 16.
  // Parameter unit: entry
  parameter logic [31:0] PARA_DEV_NUM = 32'd16,
  // Parameter Description: number of target addresses (virtual targets).
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: address
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: highest I3C Basic version of the build.
  // Parameter values: 0 = v1.0, 1 = v1.1.1, 2 = v1.2; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_MAX_VER = 32'd2,
  // Parameter Description: 1 builds the controller role.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_CTRL = 32'd1,
  // Parameter Description: 1 builds the target role.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: 1 builds the controller role handoff; needs both roles.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  // Parameter Description: 1 builds the Hot-Join request of the target.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HOT_JOIN = 32'd1,
  // Parameter Description: 1 builds HDR-DDR in every enabled role.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 builds HDR-BT in every enabled role.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  // Parameter Description: number of group addresses of each target.
  // Parameter values: 0 to 4; default is 2.
  // Parameter unit: address
  parameter logic [31:0] PARA_GRP_NUM = 32'd2,
  // Parameter Description: depth of the command queue.
  // Parameter values: 4 to 128, power of two; default is 16.
  // Parameter unit: entry
  parameter logic [31:0] PARA_CMD_DEPTH = 32'd16,
  // Parameter Description: depth of the response queue.
  // Parameter values: 4 to 128, power of two; default is 16.
  // Parameter unit: entry
  parameter logic [31:0] PARA_RESP_DEPTH = 32'd16,
  // Parameter Description: depth of the in-band interrupt queue.
  // Parameter values: 4 to 128, power of two; default is 16.
  // Parameter unit: 32-bit word
  parameter logic [31:0] PARA_IBI_DEPTH = 32'd16,
  // Parameter Description: depth of the controller transmit queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: 32-bit word
  parameter logic [31:0] PARA_TX_DEPTH = 32'd64,
  // Parameter Description: depth of the controller receive queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: 32-bit word
  parameter logic [31:0] PARA_RX_DEPTH = 32'd64,
  // Parameter Description: depth of the target transmit queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: 32-bit word
  parameter logic [31:0] PARA_TGT_TX_DEPTH = 32'd64,
  // Parameter Description: depth of the target receive queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: 32-bit word
  parameter logic [31:0] PARA_TGT_RX_DEPTH = 32'd64,
  // Parameter Description: storage type of the data queues, 0 = flops, 1 = SRAM macro.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_MEM_TYPE = 32'd0,
  localparam logic [31:0] LPARA_VER_W     = 32'd32,
  localparam logic [31:0] LPARA_VERSION   = 32'h0001_0001,
  localparam logic [31:0] LPARA_GRP_ALL   = PARA_GRP_NUM * PARA_VTGT_NUM,
  localparam logic [31:0] LPARA_GRP_CNT   = (LPARA_GRP_ALL == 32'd0) ? 32'd1 : LPARA_GRP_ALL,
  localparam logic [31:0] LPARA_CAP_VTGT  = (PARA_EN_TGT != 32'd0) ? PARA_VTGT_NUM : 32'd0,
  localparam logic [31:0] LPARA_CAP_GRP   = (PARA_EN_TGT != 32'd0) ? PARA_GRP_NUM : 32'd0,
  localparam logic [31:0] LPARA_CAP_HJ    = PARA_EN_HOT_JOIN & PARA_EN_TGT,
  localparam logic [31:0] LPARA_HCI_VER   = (PARA_EN_CTRL != 32'd0) ? 32'h120 : 32'h0,
  localparam logic [31:0] LPARA_CAP_CDDR  = PARA_EN_HDR_DDR & PARA_EN_CTRL,
  localparam logic [31:0] LPARA_TBL_SIZE  = (PARA_EN_CTRL != 32'd0) ? PARA_DEV_NUM : 32'd0,
  localparam logic [31:0] LPARA_OFS_DAT   = 32'h400,
  localparam logic [31:0] LPARA_OFS_DCT   = 32'h500,
  localparam logic [31:0] LPARA_OFS_PIO   = 32'h100,
  localparam logic [31:0] LPARA_OFS_EXT   = (PARA_EN_TGT != 32'd0) ? 32'h800 : 32'h900,
  localparam logic [31:0] LPARA_CTL_CMDS  = (PARA_EN_HANDOFF != 32'd0) ? 32'h58 : ((PARA_EN_CTRL != 32'd0) ? 32'h18 : 32'h0),
  localparam logic [31:0] LPARA_SIZE_TX   = (PARA_EN_CTRL != 32'd0) ? ($clog2(PARA_TX_DEPTH) - 32'd1) : 32'd0,
  localparam logic [31:0] LPARA_SIZE_RX   = (PARA_EN_CTRL != 32'd0) ? ($clog2(PARA_RX_DEPTH) - 32'd1) : 32'd0,
  localparam logic [31:0] LPARA_SIZE_IBI  = (PARA_EN_CTRL != 32'd0) ? PARA_IBI_DEPTH : 32'd0,
  localparam logic [31:0] LPARA_SIZE_CMD  = (PARA_EN_CTRL != 32'd0) ? PARA_CMD_DEPTH : 32'd0,
  localparam logic [31:0] LPARA_ALT_EN    = ((PARA_EN_CTRL != 32'd0) && (PARA_RESP_DEPTH != PARA_CMD_DEPTH)) ? 32'd1 : 32'd0,
  localparam logic [31:0] LPARA_ALT_SIZE  = (LPARA_ALT_EN != 32'd0) ? PARA_RESP_DEPTH : 32'd0,
  localparam logic [31:0] LPARA_LEN_T_EXT = (PARA_EN_TGT != 32'd0) ? 32'h40 : 32'h0,
  localparam logic [31:0] LPARA_ID_T_EXT  = (PARA_EN_TGT != 32'd0) ? 32'hC0 : 32'h0,
  localparam logic [31:0] LPARA_SIZE_MSG  = (PARA_EN_TGT != 32'd0) ? 32'd8 : 32'd0,
  localparam logic [31:0] LPARA_SIZE_TTX  = (PARA_EN_TGT != 32'd0) ? ($clog2(PARA_TGT_TX_DEPTH) - 32'd1) : 32'd0,
  localparam logic [31:0] LPARA_SIZE_TRX  = (PARA_EN_TGT != 32'd0) ? ($clog2(PARA_TGT_RX_DEPTH) - 32'd1) : 32'd0,
  localparam logic [31:0] LPARA_LEN_ID    = 32'd4,
  localparam logic [31:0] LPARA_ID_ID     = 32'h1,
  localparam logic [31:0] LPARA_IP_TYPE   = 32'h1F,
  localparam logic [31:0] LPARA_LEN_MODE  = 32'd2,
  localparam logic [31:0] LPARA_ID_MODE   = 32'h2,
  localparam logic [31:0] LPARA_CAP_MODE  = (PARA_EN_TGT * 32'd2) + PARA_EN_CTRL,
  localparam logic [31:0] LPARA_LEN_DBG   = 32'd5,
  localparam logic [31:0] LPARA_ID_DBG    = 32'hC,
  localparam logic [31:0] LPARA_LEN_SC    = (PARA_EN_HANDOFF != 32'd0) ? 32'hE : 32'h1,
  localparam logic [31:0] LPARA_ID_SC     = (PARA_EN_HANDOFF != 32'd0) ? 32'h12 : 32'h0,
  localparam logic [31:0] LPARA_BCR_FIX   = (PARA_EN_HANDOFF != 32'd0) ? 32'h3 : 32'h0,
  localparam logic [31:0] LPARA_LEN_END   = 32'd1,
  localparam logic [31:0] LPARA_FULL      = 32'd2,
  localparam logic [31:0] LPARA_GRP_NUM   = 32'd16,
  localparam logic [31:0] LPARA_CFG_W     = 32'd1070 + (32'd21 * PARA_DEV_NUM) + (32'd73 * PARA_VTGT_NUM),
  localparam logic [31:0] LPARA_CFG_GW    = (LPARA_CFG_W + LPARA_GRP_NUM - 32'd1) / LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_CFG_VW    = LPARA_CFG_GW * LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_ENT_W     = 32'd322,
  localparam logic [31:0] LPARA_ENT_GW    = (LPARA_ENT_W + LPARA_GRP_NUM - 32'd1) / LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_ENT_VW    = LPARA_ENT_GW * LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_LCK_W     = 32'd296,
  localparam logic [31:0] LPARA_LCK_GW    = (LPARA_LCK_W + LPARA_GRP_NUM - 32'd1) / LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_LCK_VW    = LPARA_LCK_GW * LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_TLK_W     = 32'd519,
  localparam logic [31:0] LPARA_TLK_GW    = (LPARA_TLK_W + LPARA_GRP_NUM - 32'd1) / LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_TLK_VW    = LPARA_TLK_GW * LPARA_GRP_NUM,
  localparam logic [31:0] LPARA_EXT_W     = 32'd427,
  localparam logic [31:0] LPARA_TSY_W     = 32'd24,
  localparam logic [31:0] LPARA_CAP_W     = 32'd203,
  localparam logic [31:0] LPARA_WORD_W    = 32'd576,
  localparam logic [31:0] LPARA_BUS_I2C   = 32'd0,
  localparam logic [31:0] LPARA_HOLD_W    = 32'd5
) (
  // Clock, reset of the first copy, reset of the second copy (it ends two cycles later)
  input  wire                     i_clk_core,
  input  wire                     i_rst_n_core,
  input  wire                     i_rst_n_copy,

  // Replayed register access, one SETUP cycle, and its result
  input  wire                     i_rep_sel,
  input  wire                     i_rep_wr,
  input  wire  [15:0]             i_rep_addr,
  input  wire  [31:0]             i_rep_wdata,
  input  wire  [3:0]              i_rep_strb,
  input  wire  [2:0]              i_rep_prot,
  output logic                    o_rep_wr_en,
  output logic                    o_rep_rd_en,
  output logic [31:0]             o_rep_rdata,

  // Settings of the first register block, effective identity of the target
  input  wire  [LPARA_CFG_W-1:0]  i_cfg,
  input  wire  [LPARA_ENT_W-1:0]  i_ent,

  // Words that leave the queue memories of the first copy
  input  wire  [LPARA_WORD_W-1:0] i_mem_word,

  // Entry of the receive crossing of the target
  input  wire  [11:0]             i_rx_entry,

  // Signals of the core domain that come from logic without a copy, or from the target core
  input  wire                     i_dma_rx_ack,
  input  wire                     i_dma_tgt_rx_ack,
  input  wire                     i_dma_tgt_tx_ack,
  input  wire                     i_dma_tx_ack,
  input  wire  [1:0]              i_pad_drv_sel,
  input  wire                     i_clr_sfty_inj,
  input  wire                     i_csr_act,
  input  wire  [1:0]              i_csr_act_sts,
  input  wire                     i_csr_busy,
  input  wire                     i_csr_crr_on,
  input  wire  [3:0][6:0]         i_csr_da,
  input  wire  [3:0]              i_csr_da_vld,
  input  wire                     i_csr_dly_nak_we,
  input  wire  [15:0][6:0]        i_csr_grp,
  input  wire  [15:0]             i_csr_grp_vld,
  input  wire  [7:0]              i_csr_hc_addr,
  input  wire                     i_csr_hc_addr_we,
  input  wire  [1:0]              i_csr_hdr_mode,
  input  wire                     i_csr_hj_on,
  input  wire                     i_csr_ibi_on,
  input  wire                     i_csr_max_we,
  input  wire  [15:0]             i_csr_mrl,
  input  wire  [15:0]             i_csr_mwl,
  input  wire                     i_csr_per_req_we,
  input  wire                     i_csr_req_pend,
  input  wire  [2:0]              i_csr_req_result,
  input  wire  [3:0]              i_csr_rst_act,
  input  wire                     i_csr_rx_nak_we,
  input  wire  [7:0]              i_csr_sc_action,
  input  wire  [2:0]              i_csr_sc_crr,
  input  wire                     i_csr_sc_hj_done,
  input  wire                     i_inj_ctrl_hdr,
  input  wire  [8:0]              i_ld_sfty_en,
  input  wire  [11:0]             i_ld_sfty_wdg,
  input  wire                     i_role_take_req,
  input  wire                     i_sc_da_vld,
  input  wire  [5:0]              i_sc_event_tgt,
  input  wire                     i_scl_sync,
  input  wire                     i_sda_sync,
  input  wire                     i_sfty_stop,
  input  wire                     i_sts_flt_dis,
  input  wire                     i_sts_scl_oe,
  input  wire                     i_sts_sda_oe,
  input  wire  [9:0]              i_sts_sfty_cap,
  input  wire  [7:0]              i_sts_sfty_cnt,
  input  wire  [2:0]              i_sts_sfty_inj,
  input  wire  [11:0]             i_tgt_event,
  input  wire  [63:0]             i_tgt_msg,
  input  wire  [31:0]             i_tgt_rx_data,
  input  wire                     i_tgt_rx_valid,
  input  wire                     i_tgt_tx_ready,
  input  wire                     i_we_sfty_lock,
  input  wire  [10:0]             i_we_sfty_sts,

  // Settings of the pad stage: bus type, filter kept, keeper off, I2C pull-up of SDA and SCL
  input  wire  [5:0]              i_pad_cfg,

  // Outputs of the first copy that leave the copied logic
  input  wire  [1:0]              i_ver_eff,
  input  wire                     i_tgt_ddr_en,
  input  wire                     i_tgt_bt_en,
  input  wire                     i_cmd_valid,
  input  wire                     i_tgt_tx_valid,
  input  wire  [31:0]             i_tgt_tx_data,
  input  wire                     i_tgt_rx_ready,
  input  wire                     i_tgt_arm,
  input  wire                     i_dma_tx_req,
  input  wire                     i_dma_rx_req,
  input  wire                     i_dma_tgt_tx_req,
  input  wire                     i_dma_tgt_rx_req,
  input  wire                     i_int_hci,
  input  wire                     i_int_tgt,
  input  wire  [1:0]              i_ecc_event,
  input  wire  [1:0]              i_que_event,
  input  wire                     i_ctrl_busy,
  input  wire                     i_role_give_req,
  input  wire                     i_role_active,
  input  wire                     i_bit_done,
  input  wire  [2:0]              i_role_state,
  input  wire                     i_pair_done,
  input  wire                     i_ctrl_scl,
  input  wire                     i_ctrl_scl_oe,
  input  wire                     i_ctrl_sda,
  input  wire                     i_ctrl_sda_oe,
  input  wire  [1:0]              i_ctrl_pu_en,
  input  wire  [1:0]              i_ctrl_hk_en,
  input  wire  [1:0]              i_drv_sel,
  input  wire                     i_role_sel,
  input  wire                     i_hdr_done,
  input  wire  [3:0]              i_hdr_err,
  input  wire  [7:0][25:0]        i_mem_ctl,

  // Pad stage: synchronized enable of the target, then the output flops of the controller
  input  wire  [14:0]             i_pad_tap,

  // Other outputs of the target core
  input  wire  [1:0]              i_rx_rptr,
  input  wire  [3:0][8:0]         i_tx_mem,
  input  wire  [2:0]              i_tx_base,
  input  wire  [2:0]              i_tx_wgray,
  input  wire  [1:0]              i_tx_vt,
  input  wire  [15:0]             i_tx_len,
  input  wire                     i_tgt_en,
  input  wire                     i_tgt_clr,
  input  wire                     i_start_toggle,
  input  wire                     i_req_pend,
  input  wire  [1:0]              i_req_type,
  input  wire  [1:0]              i_req_vt,
  input  wire                     i_req_mdb_en,
  input  wire  [7:0]              i_req_mdb,
  input  wire  [2:0]              i_req_plen,
  input  wire  [31:0]             i_req_data,
  input  wire                     i_daa_ok,
  input  wire                     i_da_pre_toggle,
  input  wire  [6:0]              i_da_pre_addr,
  input  wire  [16:0]             i_live,
  input  wire                     i_live_req,
  input  wire                     i_ctrl_rst_per_req,
  input  wire                     i_ctrl_rst_chip_req,
  input  wire                     i_tap_rx_pop,
  input  wire                     i_tap_tx_wr,
  input  wire  [8:0]              i_tap_tx_byte,
  input  wire                     i_tap_tx_flush,
  input  wire  [11:0]             i_tap_evt,

  // Synchronized signals of the target core
  input  wire  [2:0]              i_rx_wsync,
  input  wire  [2:0]              i_tx_rsync,
  input  wire  [11:0]             i_evt_sync,
  input  wire  [1:0]              i_mode_sync,
  input  wire                     i_busy_sync,
  input  wire  [1:0]              i_val_sync,
  input  wire                     i_live_ack_sync,

  // Values of the target engines, stable while their event is reported
  input  wire  [3:0][7:0]         i_dyn_addr,
  input  wire  [15:0][7:0]        i_grp_addr,
  input  wire                     i_ccc_ibi_on,
  input  wire                     i_ccc_crr_on,
  input  wire                     i_ccc_hj_on,
  input  wire  [1:0]              i_ccc_act_sts,
  input  wire  [3:0]              i_ccc_rst_act,
  input  wire                     i_ccc_escal,
  input  wire  [15:0]             i_ccc_mrl,
  input  wire  [15:0]             i_ccc_mwl,
  input  wire                     i_ccc_acc_nak,

  // Test errors: inverted compare input in the selected group
  input  wire                     i_inj_csr,
  input  wire                     i_inj_lck,
  input  wire                     i_inj_tlk,
  input  wire  [3:0]              i_inj_grp,

  // Errors: settings, controller side, target core
  output logic                    o_err_csr,
  output logic                    o_err_lck,
  output logic                    o_err_tlk
);

  if (PARA_ASIL_TARGET != 32'd0) begin : gen_dcls
    // Delayed signals of the logic without a copy
    logic                                w_d_dma_rx_ack;
    logic                                w_d_dma_tgt_rx_ack;
    logic                                w_d_dma_tgt_tx_ack;
    logic                                w_d_dma_tx_ack;
    logic [1:0]                          w_d_pad_drv_sel;
    logic                                w_d_clr_sfty_inj;
    logic                                w_d_csr_act;
    logic [1:0]                          w_d_csr_act_sts;
    logic                                w_d_csr_busy;
    logic                                w_d_csr_crr_on;
    logic [3:0][6:0]                     w_d_csr_da;
    logic [3:0]                          w_d_csr_da_vld;
    logic                                w_d_csr_dly_nak_we;
    logic [15:0][6:0]                    w_d_csr_grp;
    logic [15:0]                         w_d_csr_grp_vld;
    logic [7:0]                          w_d_csr_hc_addr;
    logic                                w_d_csr_hc_addr_we;
    logic [1:0]                          w_d_csr_hdr_mode;
    logic                                w_d_csr_hj_on;
    logic                                w_d_csr_ibi_on;
    logic                                w_d_csr_max_we;
    logic [15:0]                         w_d_csr_mrl;
    logic [15:0]                         w_d_csr_mwl;
    logic                                w_d_csr_per_req_we;
    logic                                w_d_csr_req_pend;
    logic [2:0]                          w_d_csr_req_result;
    logic [3:0]                          w_d_csr_rst_act;
    logic                                w_d_csr_rx_nak_we;
    logic [7:0]                          w_d_csr_sc_action;
    logic [2:0]                          w_d_csr_sc_crr;
    logic                                w_d_csr_sc_hj_done;
    logic                                w_d_inj_ctrl_hdr;
    logic [8:0]                          w_d_ld_sfty_en;
    logic [11:0]                         w_d_ld_sfty_wdg;
    logic                                w_d_role_take_req;
    logic                                w_d_sc_da_vld;
    logic [5:0]                          w_d_sc_event_tgt;
    logic                                w_d_scl_sync;
    logic                                w_d_sda_sync;
    logic                                w_d_sfty_stop;
    logic                                w_d_sts_flt_dis;
    logic                                w_d_sts_scl_oe;
    logic                                w_d_sts_sda_oe;
    logic [9:0]                          w_d_sts_sfty_cap;
    logic [7:0]                          w_d_sts_sfty_cnt;
    logic [2:0]                          w_d_sts_sfty_inj;
    logic [11:0]                         w_d_tgt_event;
    logic [63:0]                         w_d_tgt_msg;
    logic [31:0]                         w_d_tgt_rx_data;
    logic                                w_d_tgt_rx_valid;
    logic                                w_d_tgt_tx_ready;
    logic                                w_d_we_sfty_lock;
    logic [10:0]                         w_d_we_sfty_sts;

    // Signals of the second copy
    logic                                w_c_apb_pready;
    logic                                w_c_apb_pslverr;
    logic [31:0]                         w_c_apb_prdata;
    logic                                w_c_reg_rd_en;
    logic [15:0]                         w_c_reg_rd_addr;
    logic                                w_c_reg_wr_en;
    logic [15:0]                         w_c_reg_wr_addr;
    logic [1:0]                          w_c_config_slow_hdr;
    logic [1:0]                          w_c_config_bus_type;
    logic [1:0]                          w_c_config_ver_sel;
    logic                                w_c_pad_ctrl_fmp_drv;
    logic                                w_c_pad_ctrl_flt_keep;
    logic                                w_c_pad_ctrl_hk_off;
    logic                                w_c_pad_ctrl_idle_pu_off;
    logic                                w_c_pad_ctrl_i2c_sda_pu;
    logic                                w_c_pad_ctrl_i2c_scl_pu;
    logic                                w_c_dma_ctrl_rx_en;
    logic                                w_c_dma_ctrl_tx_en;
    logic                                w_c_irq_raw_ver_err;
    logic                                w_c_irq_raw_str_to;
    logic                                w_c_irq_raw_arb_los;
    logic                                w_c_irq_raw_bt_err;
    logic                                w_c_irq_raw_bt_done;
    logic                                w_c_irq_en_ver_err;
    logic                                w_c_irq_en_str_to;
    logic                                w_c_irq_en_arb_los;
    logic                                w_c_irq_en_bt_err;
    logic                                w_c_irq_en_bt_done;
    logic                                w_c_irq_inj_ver_err;
    logic                                w_c_irq_inj_str_to;
    logic                                w_c_irq_inj_arb_los;
    logic                                w_c_irq_inj_bt_err;
    logic                                w_c_irq_inj_bt_done;
    logic [11:0]                         w_c_tm_od_high;
    logic [11:0]                         w_c_tm_od_low;
    logic [11:0]                         w_c_tm_pp_high;
    logic [11:0]                         w_c_tm_pp_low;
    logic [11:0]                         w_c_tm_sdr12_sdr2_low;
    logic [11:0]                         w_c_tm_sdr12_sdr1_low;
    logic [11:0]                         w_c_tm_sdr34_sdr4_low;
    logic [11:0]                         w_c_tm_sdr34_sdr3_low;
    logic [11:0]                         w_c_tm_fm_high;
    logic [11:0]                         w_c_tm_fm_low;
    logic [11:0]                         w_c_tm_fmp_high;
    logic [11:0]                         w_c_tm_fmp_low;
    logic [11:0]                         w_c_tm_sm_high;
    logic [11:0]                         w_c_tm_sm_low;
    logic [7:0]                          w_c_tm_start_cbp;
    logic [7:0]                          w_c_tm_start_cas;
    logic [11:0]                         w_c_tm_data_i2c_hold;
    logic [7:0]                          w_c_tm_data_smp_dly;
    logic [7:0]                          w_c_tm_data_pp_hold;
    logic [15:0]                         w_c_tm_free_aval;
    logic [15:0]                         w_c_tm_free_free;
    logic [15:0]                         w_c_tm_idle_idle;
    logic [15:0]                         w_c_tm_str_limit;
    logic [15:0]                         w_c_tm_hand_lock;
    logic [15:0]                         w_c_tm_hand_ovl;
    logic [15:0]                         w_c_tm_test_wait;
    logic [9:0]                          w_c_tm_tick_tick;
    logic [13:0]                         w_c_tm_stall_limit;
    logic [3:0]                          w_c_bt_ctrl_tid;
    logic [6:0]                          w_c_bt_ctrl_addr;
    logic [2:0]                          w_c_bt_ctrl_rate;
    logic                                w_c_bt_ctrl_old_frm;
    logic                                w_c_bt_ctrl_dly_off;
    logic                                w_c_bt_ctrl_crc32;
    logic                                w_c_bt_ctrl_rnw;
    logic                                w_c_bt_ctrl_keep;
    logic                                w_c_bt_ctrl_abort;
    logic                                w_c_bt_ctrl_start;
    logic [7:0]                          w_c_bt_cmd_byte3;
    logic [7:0]                          w_c_bt_cmd_byte2;
    logic [7:0]                          w_c_bt_cmd_byte1;
    logic [7:0]                          w_c_bt_cmd_byte0;
    logic [15:0]                         w_c_bt_len_len;
    logic [11:0]                         w_c_sfty_ctrl_wdg;
    logic                                w_c_sfty_ctrl_lock;
    logic [8:0]                          w_c_sfty_en_mech;
    logic                                w_c_sfty_sts_unf;
    logic                                w_c_sfty_sts_cor;
    logic                                w_c_sfty_sts_ovf;
    logic                                w_c_sfty_sts_wdg;
    logic                                w_c_sfty_sts_pad;
    logic                                w_c_sfty_sts_chk;
    logic                                w_c_sfty_sts_tlk;
    logic                                w_c_sfty_sts_lck;
    logic                                w_c_sfty_sts_ecc;
    logic                                w_c_sfty_sts_csr;
    logic                                w_c_sfty_sts_apb;
    logic [7:0]                          w_c_sfty_inj_key;
    logic                                w_c_sfty_inj_arm;
    logic                                w_c_sfty_inj_two;
    logic [3:0]                          w_c_sfty_inj_grp;
    logic [3:0]                          w_c_sfty_inj_sel;
    logic                                w_c_hc_ctrl_bus_en;
    logic                                w_c_hc_ctrl_resume;
    logic                                w_c_hc_ctrl_abort;
    logic                                w_c_hc_ctrl_halt_to;
    logic                                w_c_hc_ctrl_hj_nack;
    logic                                w_c_hc_ctrl_i2c_dev;
    logic                                w_c_hc_ctrl_iba_inc;
    logic                                w_c_hc_addr_valid;
    logic [6:0]                          w_c_hc_addr_addr;
    logic                                w_c_hc_rst_ibi;
    logic                                w_c_hc_rst_rx;
    logic                                w_c_hc_rst_tx;
    logic                                w_c_hc_rst_resp;
    logic                                w_c_hc_rst_cmd;
    logic                                w_c_hc_rst_soft;
    logic                                w_c_hci_sts_seq_to;
    logic                                w_c_hci_sts_seq_stl;
    logic                                w_c_hci_sts_seq_can;
    logic                                w_c_hci_sts_int_err;
    logic                                w_c_hci_sts_en_seq_to;
    logic                                w_c_hci_sts_en_seq_stl;
    logic                                w_c_hci_sts_en_seq_can;
    logic                                w_c_hci_sts_en_int_err;
    logic                                w_c_hci_sig_en_seq_to;
    logic                                w_c_hci_sig_en_seq_stl;
    logic                                w_c_hci_sig_en_seq_can;
    logic                                w_c_hci_sig_en_int_err;
    logic                                w_c_hci_frc_seq_to;
    logic                                w_c_hci_frc_seq_stl;
    logic                                w_c_hci_frc_seq_can;
    logic                                w_c_hci_frc_int_err;
    logic [4:0]                          w_c_dct_ofs_tbl_idx;
    logic                                w_c_ibi_ntf_ibi_rej;
    logic                                w_c_ibi_ntf_crr_rej;
    logic                                w_c_ibi_ntf_hj_rej;
    logic [31:0]                         w_c_cmd_port_data;
    logic [31:0]                         w_c_data_port_data;
    logic [7:0]                          w_c_que_thr_ibi_sts;
    logic [7:0]                          w_c_que_thr_ibi_seg;
    logic [7:0]                          w_c_que_thr_resp;
    logic [7:0]                          w_c_que_thr_cmd;
    logic [2:0]                          w_c_buf_thr_rx_start;
    logic [2:0]                          w_c_buf_thr_tx_start;
    logic [2:0]                          w_c_buf_thr_rx;
    logic [2:0]                          w_c_buf_thr_tx;
    logic                                w_c_pio_sts_xfr_err;
    logic                                w_c_pio_sts_xfr_abt;
    logic                                w_c_pio_sts_en_xfr_err;
    logic                                w_c_pio_sts_en_xfr_abt;
    logic                                w_c_pio_sts_en_resp;
    logic                                w_c_pio_sts_en_cmd;
    logic                                w_c_pio_sts_en_ibi;
    logic                                w_c_pio_sts_en_rx;
    logic                                w_c_pio_sts_en_tx;
    logic                                w_c_pio_sig_en_xfr_err;
    logic                                w_c_pio_sig_en_xfr_abt;
    logic                                w_c_pio_sig_en_resp;
    logic                                w_c_pio_sig_en_cmd;
    logic                                w_c_pio_sig_en_ibi;
    logic                                w_c_pio_sig_en_rx;
    logic                                w_c_pio_sig_en_tx;
    logic                                w_c_pio_frc_xfr_err;
    logic                                w_c_pio_frc_xfr_abt;
    logic                                w_c_pio_frc_resp;
    logic                                w_c_pio_frc_cmd;
    logic                                w_c_pio_frc_ibi;
    logic                                w_c_pio_frc_rx;
    logic                                w_c_pio_frc_tx;
    logic                                w_c_pio_ctrl_abort;
    logic                                w_c_pio_ctrl_run;
    logic                                w_c_pio_ctrl_en;
    logic [PARA_DEV_NUM-1:0]             w_c_dat_i2c;
    logic [PARA_DEV_NUM-1:0][1:0]        w_c_dat_retry;
    logic [PARA_DEV_NUM-1:0]             w_c_dat_da_par;
    logic [PARA_DEV_NUM-1:0][6:0]        w_c_dat_da;
    logic [PARA_DEV_NUM-1:0]             w_c_dat_crr_rej;
    logic [PARA_DEV_NUM-1:0]             w_c_dat_ibi_rej;
    logic [PARA_DEV_NUM-1:0]             w_c_dat_ibi_pl;
    logic [PARA_DEV_NUM-1:0][6:0]        w_c_dat_sa;
    logic                                w_c_t_ctrl_rx_rst;
    logic                                w_c_t_ctrl_tx_rst;
    logic                                w_c_t_ctrl_rx_dma;
    logic                                w_c_t_ctrl_tx_dma;
    logic                                w_c_t_ctrl_nack_all;
    logic                                w_c_t_ctrl_sts_max;
    logic                                w_c_t_ctrl_hj_en;
    logic                                w_c_t_ctrl_bt_en;
    logic                                w_c_t_ctrl_ddr_en;
    logic                                w_c_t_ctrl_i2c_en;
    logic                                w_c_t_ctrl_en;
    logic [15:0]                         w_c_t_max_mrl;
    logic [15:0]                         w_c_t_max_mwl;
    logic [7:0]                          w_c_t_speed_ibi_len;
    logic [15:0]                         w_c_t_speed_turn;
    logic [2:0]                          w_c_t_speed_rd_max;
    logic [2:0]                          w_c_t_speed_wr_max;
    logic [7:0]                          w_c_t_gsts_vendor;
    logic [1:0]                          w_c_t_gsts_act_mode;
    logic [3:0]                          w_c_t_gsts_pend;
    logic                                w_c_t_rst_per_req;
    logic [7:0]                          w_c_t_rst_chip_time;
    logic [7:0]                          w_c_t_rst_per_time;
    logic [PARA_VTGT_NUM-1:0]            w_c_t_addr_vt_en;
    logic [PARA_VTGT_NUM-1:0]            w_c_t_addr_sa_vld;
    logic [PARA_VTGT_NUM-1:0][6:0]       w_c_t_addr_sa;
    logic [PARA_VTGT_NUM-1:0][7:0]       w_c_t_char_bcr;
    logic [PARA_VTGT_NUM-1:0][7:0]       w_c_t_char_dcr;
    logic [PARA_VTGT_NUM-1:0][15:0]      w_c_t_pidh_pid;
    logic [PARA_VTGT_NUM-1:0][31:0]      w_c_t_pidl_pid;
    logic [7:0]                          w_c_t_req_mdb;
    logic [2:0]                          w_c_t_req_plen;
    logic [1:0]                          w_c_t_req_vt;
    logic                                w_c_t_req_type;
    logic                                w_c_t_req_cancel;
    logic                                w_c_t_req_start;
    logic [31:0]                         w_c_t_req_dat_data;
    logic [1:0]                          w_c_t_tx_msg_vt;
    logic [15:0]                         w_c_t_tx_msg_len;
    logic [31:0]                         w_c_t_tx_port_data;
    logic [2:0]                          w_c_t_thr_rx;
    logic [2:0]                          w_c_t_thr_tx;
    logic                                w_c_t_irq_raw_crc;
    logic                                w_c_t_irq_raw_par;
    logic                                w_c_t_irq_raw_unf;
    logic                                w_c_t_irq_raw_ovf;
    logic                                w_c_t_irq_raw_crst;
    logic                                w_c_t_irq_raw_prst;
    logic                                w_c_t_irq_raw_ccc;
    logic                                w_c_t_irq_raw_group;
    logic                                w_c_t_irq_raw_addr;
    logic                                w_c_t_irq_raw_hj;
    logic                                w_c_t_irq_raw_req;
    logic                                w_c_t_irq_raw_msg;
    logic                                w_c_t_irq_raw_txthr;
    logic                                w_c_t_irq_raw_rxthr;
    logic                                w_c_t_irq_en_crc;
    logic                                w_c_t_irq_en_par;
    logic                                w_c_t_irq_en_unf;
    logic                                w_c_t_irq_en_ovf;
    logic                                w_c_t_irq_en_crst;
    logic                                w_c_t_irq_en_prst;
    logic                                w_c_t_irq_en_ccc;
    logic                                w_c_t_irq_en_group;
    logic                                w_c_t_irq_en_addr;
    logic                                w_c_t_irq_en_hj;
    logic                                w_c_t_irq_en_req;
    logic                                w_c_t_irq_en_msg;
    logic                                w_c_t_irq_en_txthr;
    logic                                w_c_t_irq_en_rxthr;
    logic                                w_c_t_irq_inj_crc;
    logic                                w_c_t_irq_inj_par;
    logic                                w_c_t_irq_inj_unf;
    logic                                w_c_t_irq_inj_ovf;
    logic                                w_c_t_irq_inj_crst;
    logic                                w_c_t_irq_inj_prst;
    logic                                w_c_t_irq_inj_ccc;
    logic                                w_c_t_irq_inj_group;
    logic                                w_c_t_irq_inj_addr;
    logic                                w_c_t_irq_inj_hj;
    logic                                w_c_t_irq_inj_req;
    logic                                w_c_t_irq_inj_msg;
    logic                                w_c_t_irq_inj_txthr;
    logic                                w_c_t_irq_inj_rxthr;
    logic [1:0]                          w_c_sc_ctrl_en;
    logic                                w_c_sc_ctrl_rst_chip;
    logic                                w_c_sc_ctrl_daa_ent;
    logic                                w_c_sc_ctrl_daa_dasa;
    logic                                w_c_sc_ctrl_daa_aasa;
    logic                                w_c_sc_ctrl_xact_en;
    logic                                w_c_sc_ctrl_crr_send;
    logic                                w_c_sc_ctrl_slept;
    logic                                w_c_sc_ctrl_prime;
    logic                                w_c_sc_ctrl_acr_op;
    logic                                w_c_sc_ctrl_dly_nak;
    logic                                w_c_sc_ctrl_rx_nak;
    logic                                w_c_sc_addr_sa_vld;
    logic [6:0]                          w_c_sc_addr_sa;
    logic [4:0]                          w_c_sc_char_bcr_var;
    logic [7:0]                          w_c_sc_char_dcr;
    logic [14:0]                         w_c_sc_char_pid_hi;
    logic [31:0]                         w_c_sc_pid_pid;
    logic                                w_c_sc_int_da_err;
    logic                                w_c_sc_int_ccc_nak;
    logic                                w_c_sc_int_ccc_mod;
    logic                                w_c_sc_int_rst_act;
    logic                                w_c_sc_int_acc_err;
    logic                                w_c_sc_int_acc_ok;
    logic                                w_c_sc_int_acc_nak;
    logic                                w_c_sc_int_da_chg;
    logic                                w_c_sc_int_crr;
    logic                                w_c_sc_int_ho_ce3;
    logic                                w_c_sc_int_ho_err;
    logic                                w_c_sc_int_ho_prim;
    logic                                w_c_sc_int_ho_rem;
    logic                                w_c_sc_int_en_da_err;
    logic                                w_c_sc_int_en_ccc_nak;
    logic                                w_c_sc_int_en_ccc_mod;
    logic                                w_c_sc_int_en_rst_act;
    logic                                w_c_sc_int_en_acc_err;
    logic                                w_c_sc_int_en_acc_ok;
    logic                                w_c_sc_int_en_acc_nak;
    logic                                w_c_sc_int_en_da_chg;
    logic                                w_c_sc_int_en_crr;
    logic                                w_c_sc_int_en_ho_ce3;
    logic                                w_c_sc_int_en_ho_err;
    logic                                w_c_sc_int_en_ho_prim;
    logic                                w_c_sc_int_en_ho_rem;
    logic                                w_c_sc_frc_da_err;
    logic                                w_c_sc_frc_ccc_nak;
    logic                                w_c_sc_frc_ccc_mod;
    logic                                w_c_sc_frc_rst_act;
    logic                                w_c_sc_frc_acc_err;
    logic                                w_c_sc_frc_acc_ok;
    logic                                w_c_sc_frc_acc_nak;
    logic                                w_c_sc_frc_da_chg;
    logic                                w_c_sc_frc_crr;
    logic                                w_c_sc_frc_ho_ce3;
    logic                                w_c_sc_frc_ho_err;
    logic                                w_c_sc_frc_ho_prim;
    logic                                w_c_sc_frc_ho_rem;
    logic [3:0]                          w_c_sc_gcap_byte2;
    logic [2:0]                          w_c_sc_gcap_byte1;
    logic                                w_c_sc_rsta_clr_da;
    logic [7:0]                          w_c_sc_rsta_chip_time;
    logic [7:0]                          w_c_sc_rsta_per_time;
    logic                                w_c_we_data_port;
    logic [31:0]                         w_c_ld_data_port;
    logic [31:0]                         w_c_sts_resp_port;
    logic [31:0]                         w_c_sts_ibi_port;
    logic [31:0]                         w_c_sts_tgt_rx_port;
    logic [31:0]                         w_c_sts_tgt_msg;
    logic [31:0]                         w_c_sts_tgt_cmd;
    logic                                w_c_we_bus_en;
    logic                                w_c_ld_bus_en;
    logic [5:0]                          w_c_we_hc_rst;
    logic                                w_c_we_tgt_rx_rst;
    logic                                w_c_we_tgt_tx_rst;
    logic [4:0]                          w_c_we_irq_raw;
    logic [4:0]                          w_c_sts_irq;
    logic [3:0]                          w_c_we_hci_sts;
    logic [1:0]                          w_c_we_pio_sts;
    logic [4:0]                          w_c_sts_pio_lvl;
    logic [12:0]                         w_c_we_sc_int;
    logic [13:0]                         w_c_we_tgt_irq_raw;
    logic [13:0]                         w_c_sts_tgt_irq;
    logic [28:0]                         w_c_sts_dbg_que;
    logic [15:0]                         w_c_sts_dbg_buf;
    logic [19:0]                         w_c_sts_tgt_lvl;
    logic [1:0]                          w_c_ver_eff;
    logic                                w_c_tgt_ddr_en;
    logic                                w_c_tgt_bt_en;
    logic [PARA_DEV_NUM-1:0][31:0]       w_c_sts_dct_ph;
    logic [PARA_DEV_NUM-1:0][15:0]       w_c_sts_dct_pl;
    logic [PARA_DEV_NUM-1:0][7:0]        w_c_sts_dct_bcr;
    logic [PARA_DEV_NUM-1:0][7:0]        w_c_sts_dct_dcr;
    logic [PARA_DEV_NUM-1:0][7:0]        w_c_sts_dct_da;
    logic                                w_c_we_tbl_idx;
    logic [4:0]                          w_c_ld_tbl_idx;
    logic                                w_c_clr_bt_start;
    logic                                w_c_clr_bt_abort;
    logic [24:0]                         w_c_sts_bt;
    logic                                w_c_cmd_valid;
    logic [63:0]                         w_c_cmd_data;
    logic                                w_c_tx_valid;
    logic [31:0]                         w_c_tx_data;
    logic [8:0]                          w_c_tx_level;
    logic [8:0]                          w_c_tx_start_lvl;
    logic                                w_c_rx_ready;
    logic [8:0]                          w_c_rx_free;
    logic [8:0]                          w_c_rx_start_lvl;
    logic                                w_c_resp_full;
    logic                                w_c_ibi_full;
    logic                                w_c_ibi_dat_full;
    logic                                w_c_bus_en;
    logic                                w_c_soft_rst;
    logic [37:0]                         w_c_dev_entry;
    logic                                w_c_we_tgt_max;
    logic [31:0]                         w_c_ld_tgt_max;
    logic                                w_c_we_hc_addr;
    logic [7:0]                          w_c_ld_hc_addr;
    logic                                w_c_we_acr_op;
    logic                                w_c_bt_start;
    logic [63:0]                         w_c_bt_cmd;
    logic                                w_c_tgt_tx_valid;
    logic [31:0]                         w_c_tgt_tx_data;
    logic                                w_c_tgt_rx_ready;
    logic                                w_c_tgt_arm;
    logic                                w_c_dma_tx_req;
    logic                                w_c_dma_rx_req;
    logic                                w_c_dma_tgt_tx_req;
    logic                                w_c_dma_tgt_rx_req;
    logic                                w_c_int_hci;
    logic                                w_c_int_tgt;
    logic [7:0][25:0]                    w_c_mem_ctl;
    logic [7:0][71:0]                    w_c_mem_word;
    logic                                w_c_inj_ecc_use;
    logic [1:0]                          w_c_ecc_event;
    logic [1:0]                          w_c_que_event;
    logic                                w_c_cmd_ready;
    logic                                w_c_dev_search;
    logic [4:0]                          w_c_dev_idx;
    logic [6:0]                          w_c_dev_addr;
    logic                                w_c_daa_valid;
    logic [71:0]                         w_c_daa_data;
    logic                                w_c_tx_ready;
    logic                                w_c_rx_valid;
    logic [31:0]                         w_c_rx_data;
    logic                                w_c_resp_valid;
    logic [31:0]                         w_c_resp_data;
    logic                                w_c_ibi_valid;
    logic [32:0]                         w_c_ibi_data;
    logic [20:0]                         w_c_bt_result;
    logic                                w_c_ctrl_busy;
    logic [7:0]                          w_c_cmd_event;
    logic [12:0]                         w_c_sc_event_ctrl;
    logic                                w_c_bit_valid;
    logic [2:0]                          w_c_bit_op;
    logic [1:0]                          w_c_bit_data;
    logic [1:0]                          w_c_bit_mode;
    logic [3:0]                          w_c_bit_timing;
    logic [1:0]                          w_c_role_op;
    logic                                w_c_hdr_start;
    logic                                w_c_hdr_leave;
    logic                                w_c_hdr_mode;
    logic [39:0]                         w_c_hdr_cmd;
    logic [15:0]                         w_c_hdr_len;
    logic                                w_c_hdr_keep;
    logic                                w_c_hdr_crc32;
    logic                                w_c_hdr_dly_off;
    logic                                w_c_hdr_old_frm;
    logic [2:0]                          w_c_hdr_end_cfg;
    logic                                w_c_hdr_abort;
    logic                                w_c_hdr_blk_ok;
    logic                                w_c_hdr_tx_valid;
    logic [7:0]                          w_c_hdr_tx_data;
    logic                                w_c_hdr_rx_ready;
    logic                                w_c_role_give_req;
    logic                                w_c_role_active;
    logic                                w_c_we_halted;
    logic [3:0]                          w_c_sts_tid;
    logic [5:0]                          w_c_sts_state;
    logic [5:0]                          w_c_sts_xfer;
    logic [7:0]                          w_c_sts_ce2;
    logic                                w_c_bit_ready;
    logic                                w_c_bit_done;
    logic                                w_c_bit_rdata;
    logic                                w_c_bit_arb_lost;
    logic [3:0]                          w_c_bus_state;
    logic [2:0]                          w_c_role_state;
    logic                                w_c_role_ce3;
    logic                                w_c_pair_ready;
    logic                                w_c_pair_done;
    logic [1:0]                          w_c_pair_rdata;
    logic                                w_c_ctrl_scl;
    logic                                w_c_ctrl_scl_oe;
    logic                                w_c_ctrl_sda;
    logic                                w_c_ctrl_sda_oe;
    logic [1:0]                          w_c_ctrl_pu_en;
    logic [1:0]                          w_c_ctrl_hk_en;
    logic [1:0]                          w_c_drv_sel;
    logic                                w_c_role_sel;
    logic                                w_c_tick;
    logic                                w_c_hdr_tx_ready;
    logic                                w_c_hdr_rx_valid;
    logic [7:0]                          w_c_hdr_rx_data;
    logic                                w_c_hdr_stall;
    logic                                w_c_hdr_done;
    logic [3:0]                          w_c_hdr_err;
    logic                                w_c_hdr_kept;
    logic [15:0]                         w_c_hdr_cnt;
    logic                                w_c_pair_valid;
    logic                                w_c_pair_patt;
    logic [1:0]                          w_c_pair_data;
    logic [1:0]                          w_c_pair_oe;
    logic                                w_c_pair_pu;

    // Delay lines, compare values and results
    logic [31:0]                          w_c_version;
    logic [1:0][LPARA_EXT_W-1:0]          reg_ext;
    logic [1:0][LPARA_WORD_W-1:0]         reg_mem_word;
    logic [1:0][LPARA_LCK_W-1:0]          reg_lck;
    logic [LPARA_LCK_W-1:0]               w_c_lck;
    logic [LPARA_CFG_W-1:0]               w_c_cfg;
    logic [LPARA_LCK_VW-1:0]              w_dif_lck;
    logic [LPARA_CFG_VW-1:0]              w_dif_cfg;
    logic [LPARA_GRP_NUM-1:0]             w_inj_sel;
    logic [LPARA_GRP_NUM-1:0]             reg_dif_lck;
    logic [LPARA_GRP_NUM-1:0]             reg_dif_cfg;
    logic [LPARA_GRP_NUM-1:0]             reg_hold_end;
    logic [3:0]                           reg_run;
    logic                                 reg_err_csr;
    logic                                 reg_err_lck;
    logic                                 w_unused_copy;

    // Second copy of the controller stage of m_i3c_pad; vectors are {SDA, SCL}
    logic [1:0]                           w_d_bus_type;
    logic                                 w_d_flt_keep;
    logic                                 w_d_hk_off;
    logic [1:0]                           w_d_i2c_pu;
    logic                                 w_d_tgt_oe;
    logic [1:0]                           w_p_req_val;
    logic [1:0]                           w_p_req_oe;
    logic                                 w_p_role_free;
    logic [1:0]                           reg_p_val;
    logic [1:0]                           reg_p_oe_dly;
    logic [1:0]                           reg_p_oe;
    logic [1:0]                           reg_p_pu_dly1;
    logic [1:0]                           reg_p_pu_dly2;
    logic [1:0]                           reg_p_pu;
    logic [1:0]                           reg_p_hk;
    logic [1:0]                           reg_p_drv_sel;
    logic                                 reg_p_role_sel;
    logic                                 reg_p_scl_last;
    logic                                 reg_p_sda_last;
    logic                                 reg_p_bus_free;
    logic                                 reg_p_i2c;
    logic                                 reg_p_flt_dis;
    logic                                 reg_p_was_ctrl;

    // Two cycles of delay for the inputs and for the outputs of the first copy
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_dly
      if (!i_rst_n_core) begin
        reg_ext      <= '0;
        reg_mem_word <= '0;
        reg_lck      <= '0;
      end else begin
        reg_ext      <= {reg_ext[0], {
          i_dma_rx_ack, i_dma_tgt_rx_ack, i_dma_tgt_tx_ack, i_dma_tx_ack, i_pad_drv_sel, i_clr_sfty_inj,
          i_csr_act, i_csr_act_sts, i_csr_busy, i_csr_crr_on, i_csr_da, i_csr_da_vld, i_csr_dly_nak_we,
          i_csr_grp, i_csr_grp_vld, i_csr_hc_addr, i_csr_hc_addr_we, i_csr_hdr_mode, i_csr_hj_on,
          i_csr_ibi_on, i_csr_max_we, i_csr_mrl, i_csr_mwl, i_csr_per_req_we, i_csr_req_pend,
          i_csr_req_result, i_csr_rst_act, i_csr_rx_nak_we, i_csr_sc_action, i_csr_sc_crr,
          i_csr_sc_hj_done, i_inj_ctrl_hdr, i_ld_sfty_en, i_ld_sfty_wdg, i_role_take_req, i_sc_da_vld,
          i_sc_event_tgt, i_scl_sync, i_sda_sync, i_sfty_stop, i_sts_flt_dis, i_sts_scl_oe, i_sts_sda_oe,
          i_sts_sfty_cap, i_sts_sfty_cnt, i_sts_sfty_inj, i_tgt_event, i_tgt_msg, i_tgt_rx_data,
          i_tgt_rx_valid, i_tgt_tx_ready, i_we_sfty_lock, i_we_sfty_sts, i_pad_cfg, i_pad_tap[14]}};
        reg_mem_word <= {reg_mem_word[0], i_mem_word};
        reg_lck      <= {reg_lck[0], {
          i_ver_eff, i_tgt_ddr_en, i_tgt_bt_en, i_cmd_valid, i_tgt_tx_valid, i_tgt_tx_data, i_tgt_rx_ready,
          i_tgt_arm, i_dma_tx_req, i_dma_rx_req, i_dma_tgt_tx_req, i_dma_tgt_rx_req, i_int_hci, i_int_tgt,
          i_ecc_event, i_que_event, i_ctrl_busy, i_role_give_req, i_role_active, i_bit_done, i_role_state,
          i_pair_done, i_ctrl_scl, i_ctrl_scl_oe, i_ctrl_sda, i_ctrl_sda_oe, i_ctrl_pu_en, i_ctrl_hk_en,
          i_drv_sel, i_role_sel, i_hdr_done, i_hdr_err, i_mem_ctl, i_pad_tap[13:0]}};
      end
    end

    // Inputs of the second copy
    assign {
      w_d_dma_rx_ack, w_d_dma_tgt_rx_ack, w_d_dma_tgt_tx_ack, w_d_dma_tx_ack, w_d_pad_drv_sel,
      w_d_clr_sfty_inj, w_d_csr_act, w_d_csr_act_sts, w_d_csr_busy, w_d_csr_crr_on, w_d_csr_da,
      w_d_csr_da_vld, w_d_csr_dly_nak_we, w_d_csr_grp, w_d_csr_grp_vld, w_d_csr_hc_addr,
      w_d_csr_hc_addr_we, w_d_csr_hdr_mode, w_d_csr_hj_on, w_d_csr_ibi_on, w_d_csr_max_we, w_d_csr_mrl,
      w_d_csr_mwl, w_d_csr_per_req_we, w_d_csr_req_pend, w_d_csr_req_result, w_d_csr_rst_act,
      w_d_csr_rx_nak_we, w_d_csr_sc_action, w_d_csr_sc_crr, w_d_csr_sc_hj_done, w_d_inj_ctrl_hdr,
      w_d_ld_sfty_en, w_d_ld_sfty_wdg, w_d_role_take_req, w_d_sc_da_vld, w_d_sc_event_tgt, w_d_scl_sync,
      w_d_sda_sync, w_d_sfty_stop, w_d_sts_flt_dis, w_d_sts_scl_oe, w_d_sts_sda_oe, w_d_sts_sfty_cap,
      w_d_sts_sfty_cnt, w_d_sts_sfty_inj, w_d_tgt_event, w_d_tgt_msg, w_d_tgt_rx_data, w_d_tgt_rx_valid,
      w_d_tgt_tx_ready, w_d_we_sfty_lock, w_d_we_sfty_sts, w_d_bus_type, w_d_flt_keep, w_d_hk_off,
      w_d_i2c_pu, w_d_tgt_oe} = reg_ext[1];

    // Version number of the second copy, driven by its own tie cells
    m_vlsit_tie #(
      .PARA_TIE_WIDTH (LPARA_VER_W),
      .PARA_TIE_VALUE (LPARA_VERSION)
    ) u_tie_version_copy (
      .o_tie (w_c_version)
    );

    // Register block in the synchronous mode: it does the replayed access
    m_vlsit_csr_i3c #(
      .PARA_ASYNCHRONOUS     (32'd0),
      .PARA_I3C_DAT_COUNT    (PARA_DEV_NUM),
      .PARA_I3C_DCT_PH_COUNT (PARA_DEV_NUM),
      .PARA_I3C_DCT_PL_COUNT (PARA_DEV_NUM),
      .PARA_I3C_DCT_CH_COUNT (PARA_DEV_NUM),
      .PARA_I3C_DCT_DA_COUNT (PARA_DEV_NUM),
      .PARA_I3C_T_ADDR_COUNT (PARA_VTGT_NUM),
      .PARA_I3C_T_CHAR_COUNT (PARA_VTGT_NUM),
      .PARA_I3C_T_PIDH_COUNT (PARA_VTGT_NUM),
      .PARA_I3C_T_PIDL_COUNT (PARA_VTGT_NUM),
      .PARA_I3C_T_GRP_COUNT  (LPARA_GRP_CNT)
    ) u_csr_copy (
      .i_clk_apb                      (i_clk_core),
      .i_rst_n_apb                    (i_rst_n_copy),
      .i_clk_reg                      (i_clk_core),
      .i_rst_n_reg                    (i_rst_n_copy),
      .i_apb_psel                     (i_rep_sel),
      .i_apb_penable                  (1'b0),
      .i_apb_pwrite                   (i_rep_wr),
      .i_apb_paddr                    (i_rep_addr),
      .i_apb_pwdata                   (i_rep_wdata),
      .i_apb_pstrb                    (i_rep_strb),
      .i_apb_pprot                    (i_rep_prot),
      .o_apb_pready                   (w_c_apb_pready),
      .o_apb_pslverr                  (w_c_apb_pslverr),
      .o_apb_prdata                   (w_c_apb_prdata),
      .i_protect_en                   (1'b0),
      .i_slverr_en                    (1'b1),
      .o_reg_rd_en                    (w_c_reg_rd_en),
      .o_reg_rd_addr                  (w_c_reg_rd_addr),
      .o_reg_wr_en                    (w_c_reg_wr_en),
      .o_reg_wr_addr                  (w_c_reg_wr_addr),
      .i_i3c_version_ver_major        (w_c_version[31:16]),
      .i_i3c_version_ver_minor        (w_c_version[15:0]),
      .i_i3c_cap_vtgt_num             (LPARA_CAP_VTGT[2:0]),
      .i_i3c_cap_grp_num              (LPARA_CAP_GRP[2:0]),
      .i_i3c_cap_mem_type             (PARA_MEM_TYPE[0]),
      .i_i3c_cap_hdr_bt               (PARA_EN_HDR_BT[0]),
      .i_i3c_cap_hdr_ddr              (PARA_EN_HDR_DDR[0]),
      .i_i3c_cap_hot_join             (LPARA_CAP_HJ[0]),
      .i_i3c_cap_handoff              (PARA_EN_HANDOFF[0]),
      .i_i3c_cap_tgt                  (PARA_EN_TGT[0]),
      .i_i3c_cap_ctrl                 (PARA_EN_CTRL[0]),
      .i_i3c_cap_max_ver              (PARA_MAX_VER[1:0]),
      .o_i3c_config_slow_hdr          (w_c_config_slow_hdr),
      .i_i3c_config_ver_eff           (w_c_ver_eff),
      .o_i3c_config_bus_type          (w_c_config_bus_type),
      .o_i3c_config_ver_sel           (w_c_config_ver_sel),
      .o_i3c_pad_ctrl_fmp_drv         (w_c_pad_ctrl_fmp_drv),
      .o_i3c_pad_ctrl_flt_keep        (w_c_pad_ctrl_flt_keep),
      .o_i3c_pad_ctrl_hk_off          (w_c_pad_ctrl_hk_off),
      .o_i3c_pad_ctrl_idle_pu_off     (w_c_pad_ctrl_idle_pu_off),
      .o_i3c_pad_ctrl_i2c_sda_pu      (w_c_pad_ctrl_i2c_sda_pu),
      .o_i3c_pad_ctrl_i2c_scl_pu      (w_c_pad_ctrl_i2c_scl_pu),
      .i_i3c_pad_sts_flt_dis          (w_d_sts_flt_dis),
      .i_i3c_pad_sts_drv_sel          (w_d_pad_drv_sel),
      .i_i3c_pad_sts_sda_oe           (w_d_sts_sda_oe),
      .i_i3c_pad_sts_scl_oe           (w_d_sts_scl_oe),
      .i_i3c_pad_sts_sda_in           (w_d_sda_sync),
      .i_i3c_pad_sts_scl_in           (w_d_scl_sync),
      .o_i3c_dma_ctrl_rx_en           (w_c_dma_ctrl_rx_en),
      .o_i3c_dma_ctrl_tx_en           (w_c_dma_ctrl_tx_en),
      .o_i3c_irq_raw_ver_err          (w_c_irq_raw_ver_err),
      .i_hw_wdata_i3c_irq_raw_ver_err (1'b1),
      .i_hw_we_i3c_irq_raw_ver_err    (w_c_we_irq_raw[4]),
      .o_i3c_irq_raw_str_to           (w_c_irq_raw_str_to),
      .i_hw_wdata_i3c_irq_raw_str_to  (1'b1),
      .i_hw_we_i3c_irq_raw_str_to     (w_c_we_irq_raw[3]),
      .o_i3c_irq_raw_arb_los          (w_c_irq_raw_arb_los),
      .i_hw_wdata_i3c_irq_raw_arb_los (1'b1),
      .i_hw_we_i3c_irq_raw_arb_los    (w_c_we_irq_raw[2]),
      .o_i3c_irq_raw_bt_err           (w_c_irq_raw_bt_err),
      .i_hw_wdata_i3c_irq_raw_bt_err  (1'b1),
      .i_hw_we_i3c_irq_raw_bt_err     (w_c_we_irq_raw[1]),
      .o_i3c_irq_raw_bt_done          (w_c_irq_raw_bt_done),
      .i_hw_wdata_i3c_irq_raw_bt_done (1'b1),
      .i_hw_we_i3c_irq_raw_bt_done    (w_c_we_irq_raw[0]),
      .o_i3c_irq_en_ver_err           (w_c_irq_en_ver_err),
      .o_i3c_irq_en_str_to            (w_c_irq_en_str_to),
      .o_i3c_irq_en_arb_los           (w_c_irq_en_arb_los),
      .o_i3c_irq_en_bt_err            (w_c_irq_en_bt_err),
      .o_i3c_irq_en_bt_done           (w_c_irq_en_bt_done),
      .o_i3c_irq_inj_ver_err          (w_c_irq_inj_ver_err),
      .o_i3c_irq_inj_str_to           (w_c_irq_inj_str_to),
      .o_i3c_irq_inj_arb_los          (w_c_irq_inj_arb_los),
      .o_i3c_irq_inj_bt_err           (w_c_irq_inj_bt_err),
      .o_i3c_irq_inj_bt_done          (w_c_irq_inj_bt_done),
      .i_i3c_irq_sts_ver_err          (w_c_sts_irq[4]),
      .i_i3c_irq_sts_str_to           (w_c_sts_irq[3]),
      .i_i3c_irq_sts_arb_los          (w_c_sts_irq[2]),
      .i_i3c_irq_sts_bt_err           (w_c_sts_irq[1]),
      .i_i3c_irq_sts_bt_done          (w_c_sts_irq[0]),
      .o_i3c_tm_od_high               (w_c_tm_od_high),
      .o_i3c_tm_od_low                (w_c_tm_od_low),
      .o_i3c_tm_pp_high               (w_c_tm_pp_high),
      .o_i3c_tm_pp_low                (w_c_tm_pp_low),
      .o_i3c_tm_sdr12_sdr2_low        (w_c_tm_sdr12_sdr2_low),
      .o_i3c_tm_sdr12_sdr1_low        (w_c_tm_sdr12_sdr1_low),
      .o_i3c_tm_sdr34_sdr4_low        (w_c_tm_sdr34_sdr4_low),
      .o_i3c_tm_sdr34_sdr3_low        (w_c_tm_sdr34_sdr3_low),
      .o_i3c_tm_fm_high               (w_c_tm_fm_high),
      .o_i3c_tm_fm_low                (w_c_tm_fm_low),
      .o_i3c_tm_fmp_high              (w_c_tm_fmp_high),
      .o_i3c_tm_fmp_low               (w_c_tm_fmp_low),
      .o_i3c_tm_sm_high               (w_c_tm_sm_high),
      .o_i3c_tm_sm_low                (w_c_tm_sm_low),
      .o_i3c_tm_start_cbp             (w_c_tm_start_cbp),
      .o_i3c_tm_start_cas             (w_c_tm_start_cas),
      .o_i3c_tm_data_i2c_hold         (w_c_tm_data_i2c_hold),
      .o_i3c_tm_data_smp_dly          (w_c_tm_data_smp_dly),
      .o_i3c_tm_data_pp_hold          (w_c_tm_data_pp_hold),
      .o_i3c_tm_free_aval             (w_c_tm_free_aval),
      .o_i3c_tm_free_free             (w_c_tm_free_free),
      .o_i3c_tm_idle_idle             (w_c_tm_idle_idle),
      .o_i3c_tm_str_limit             (w_c_tm_str_limit),
      .o_i3c_tm_hand_lock             (w_c_tm_hand_lock),
      .o_i3c_tm_hand_ovl              (w_c_tm_hand_ovl),
      .o_i3c_tm_test_wait             (w_c_tm_test_wait),
      .o_i3c_tm_tick_tick             (w_c_tm_tick_tick),
      .o_i3c_tm_stall_limit           (w_c_tm_stall_limit),
      .o_i3c_bt_ctrl_tid              (w_c_bt_ctrl_tid),
      .o_i3c_bt_ctrl_addr             (w_c_bt_ctrl_addr),
      .o_i3c_bt_ctrl_rate             (w_c_bt_ctrl_rate),
      .o_i3c_bt_ctrl_old_frm          (w_c_bt_ctrl_old_frm),
      .o_i3c_bt_ctrl_dly_off          (w_c_bt_ctrl_dly_off),
      .o_i3c_bt_ctrl_crc32            (w_c_bt_ctrl_crc32),
      .o_i3c_bt_ctrl_rnw              (w_c_bt_ctrl_rnw),
      .o_i3c_bt_ctrl_keep             (w_c_bt_ctrl_keep),
      .o_i3c_bt_ctrl_abort            (w_c_bt_ctrl_abort),
      .i_hw_clr_i3c_bt_ctrl_abort     (w_c_clr_bt_abort),
      .o_i3c_bt_ctrl_start            (w_c_bt_ctrl_start),
      .i_hw_clr_i3c_bt_ctrl_start     (w_c_clr_bt_start),
      .o_i3c_bt_cmd_byte3             (w_c_bt_cmd_byte3),
      .o_i3c_bt_cmd_byte2             (w_c_bt_cmd_byte2),
      .o_i3c_bt_cmd_byte1             (w_c_bt_cmd_byte1),
      .o_i3c_bt_cmd_byte0             (w_c_bt_cmd_byte0),
      .o_i3c_bt_len_len               (w_c_bt_len_len),
      .i_i3c_bt_sts_tid               (w_c_sts_bt[24:21]),
      .i_i3c_bt_sts_err               (w_c_sts_bt[20:17]),
      .i_i3c_bt_sts_busy              (w_c_sts_bt[16]),
      .i_i3c_bt_sts_len               (w_c_sts_bt[15:0]),
      .i_i3c_sfty_cap_mech            (w_d_sts_sfty_cap[9:2]),
      .i_i3c_sfty_cap_target          (w_d_sts_sfty_cap[1:0]),
      .o_i3c_sfty_ctrl_wdg            (w_c_sfty_ctrl_wdg),
      .i_hw_wdata_i3c_sfty_ctrl_wdg   (w_d_ld_sfty_wdg),
      .i_hw_we_i3c_sfty_ctrl_wdg      (w_d_we_sfty_lock),
      .o_i3c_sfty_ctrl_lock           (w_c_sfty_ctrl_lock),
      .i_hw_wdata_i3c_sfty_ctrl_lock  (1'b1),
      .i_hw_we_i3c_sfty_ctrl_lock     (w_d_we_sfty_lock),
      .o_i3c_sfty_en_mech             (w_c_sfty_en_mech),
      .i_hw_wdata_i3c_sfty_en_mech    (w_d_ld_sfty_en),
      .i_hw_we_i3c_sfty_en_mech       (w_d_we_sfty_lock),
      .o_i3c_sfty_sts_unf             (w_c_sfty_sts_unf),
      .i_hw_wdata_i3c_sfty_sts_unf    (1'b1),
      .i_hw_we_i3c_sfty_sts_unf       (w_d_we_sfty_sts[10]),
      .o_i3c_sfty_sts_cor             (w_c_sfty_sts_cor),
      .i_hw_wdata_i3c_sfty_sts_cor    (1'b1),
      .i_hw_we_i3c_sfty_sts_cor       (w_d_we_sfty_sts[9]),
      .o_i3c_sfty_sts_ovf             (w_c_sfty_sts_ovf),
      .i_hw_wdata_i3c_sfty_sts_ovf    (1'b1),
      .i_hw_we_i3c_sfty_sts_ovf       (w_d_we_sfty_sts[8]),
      .o_i3c_sfty_sts_wdg             (w_c_sfty_sts_wdg),
      .i_hw_wdata_i3c_sfty_sts_wdg    (1'b1),
      .i_hw_we_i3c_sfty_sts_wdg       (w_d_we_sfty_sts[7]),
      .o_i3c_sfty_sts_pad             (w_c_sfty_sts_pad),
      .i_hw_wdata_i3c_sfty_sts_pad    (1'b1),
      .i_hw_we_i3c_sfty_sts_pad       (w_d_we_sfty_sts[6]),
      .o_i3c_sfty_sts_chk             (w_c_sfty_sts_chk),
      .i_hw_wdata_i3c_sfty_sts_chk    (1'b1),
      .i_hw_we_i3c_sfty_sts_chk       (w_d_we_sfty_sts[5]),
      .o_i3c_sfty_sts_tlk             (w_c_sfty_sts_tlk),
      .i_hw_wdata_i3c_sfty_sts_tlk    (1'b1),
      .i_hw_we_i3c_sfty_sts_tlk       (w_d_we_sfty_sts[4]),
      .o_i3c_sfty_sts_lck             (w_c_sfty_sts_lck),
      .i_hw_wdata_i3c_sfty_sts_lck    (1'b1),
      .i_hw_we_i3c_sfty_sts_lck       (w_d_we_sfty_sts[3]),
      .o_i3c_sfty_sts_ecc             (w_c_sfty_sts_ecc),
      .i_hw_wdata_i3c_sfty_sts_ecc    (1'b1),
      .i_hw_we_i3c_sfty_sts_ecc       (w_d_we_sfty_sts[2]),
      .o_i3c_sfty_sts_csr             (w_c_sfty_sts_csr),
      .i_hw_wdata_i3c_sfty_sts_csr    (1'b1),
      .i_hw_we_i3c_sfty_sts_csr       (w_d_we_sfty_sts[1]),
      .o_i3c_sfty_sts_apb             (w_c_sfty_sts_apb),
      .i_hw_wdata_i3c_sfty_sts_apb    (1'b1),
      .i_hw_we_i3c_sfty_sts_apb       (w_d_we_sfty_sts[0]),
      .o_i3c_sfty_inj_key             (w_c_sfty_inj_key),
      .i_hw_clr_i3c_sfty_inj_key      (w_d_clr_sfty_inj),
      .o_i3c_sfty_inj_arm             (w_c_sfty_inj_arm),
      .i_hw_clr_i3c_sfty_inj_arm      (w_d_clr_sfty_inj),
      .o_i3c_sfty_inj_two             (w_c_sfty_inj_two),
      .o_i3c_sfty_inj_grp             (w_c_sfty_inj_grp),
      .o_i3c_sfty_inj_sel             (w_c_sfty_inj_sel),
      .i_i3c_sfty_inj_sts_refused     (w_d_sts_sfty_inj[2]),
      .i_i3c_sfty_inj_sts_done        (w_d_sts_sfty_inj[1]),
      .i_i3c_sfty_inj_sts_armed       (w_d_sts_sfty_inj[0]),
      .i_i3c_sfty_cnt_cor             (w_d_sts_sfty_cnt),
      .i_i3c_hci_ver_ver              (LPARA_HCI_VER),
      .o_i3c_hc_ctrl_bus_en           (w_c_hc_ctrl_bus_en),
      .i_hw_wdata_i3c_hc_ctrl_bus_en  (w_c_ld_bus_en),
      .i_hw_we_i3c_hc_ctrl_bus_en     (w_c_we_bus_en),
      .o_i3c_hc_ctrl_resume           (w_c_hc_ctrl_resume),
      .i_hw_wdata_i3c_hc_ctrl_resume  (1'b1),
      .i_hw_we_i3c_hc_ctrl_resume     (w_c_we_halted),
      .o_i3c_hc_ctrl_abort            (w_c_hc_ctrl_abort),
      .o_i3c_hc_ctrl_halt_to          (w_c_hc_ctrl_halt_to),
      .o_i3c_hc_ctrl_hj_nack          (w_c_hc_ctrl_hj_nack),
      .o_i3c_hc_ctrl_i2c_dev          (w_c_hc_ctrl_i2c_dev),
      .i_i3c_hc_ctrl_mode_sel         (PARA_EN_CTRL[0]),
      .i_i3c_hc_ctrl_big_end          (1'b0),
      .o_i3c_hc_ctrl_iba_inc          (w_c_hc_ctrl_iba_inc),
      .o_i3c_hc_addr_valid            (w_c_hc_addr_valid),
      .i_hw_wdata_i3c_hc_addr_valid   (w_c_ld_hc_addr[7]),
      .i_hw_we_i3c_hc_addr_valid      (w_c_we_hc_addr),
      .o_i3c_hc_addr_addr             (w_c_hc_addr_addr),
      .i_hw_wdata_i3c_hc_addr_addr    (w_c_ld_hc_addr[6:0]),
      .i_hw_we_i3c_hc_addr_addr       (w_c_we_hc_addr),
      .i_i3c_hc_cap_ccc_def           (PARA_EN_CTRL[0]),
      .i_i3c_hc_cap_hdr_ddr           (LPARA_CAP_CDDR[0]),
      .i_i3c_hc_cap_standby           (PARA_EN_HANDOFF[0]),
      .o_i3c_hc_rst_ibi               (w_c_hc_rst_ibi),
      .i_hw_wdata_i3c_hc_rst_ibi      (1'b0),
      .i_hw_we_i3c_hc_rst_ibi         (w_c_we_hc_rst[5]),
      .o_i3c_hc_rst_rx                (w_c_hc_rst_rx),
      .i_hw_wdata_i3c_hc_rst_rx       (1'b0),
      .i_hw_we_i3c_hc_rst_rx          (w_c_we_hc_rst[4]),
      .o_i3c_hc_rst_tx                (w_c_hc_rst_tx),
      .i_hw_wdata_i3c_hc_rst_tx       (1'b0),
      .i_hw_we_i3c_hc_rst_tx          (w_c_we_hc_rst[3]),
      .o_i3c_hc_rst_resp              (w_c_hc_rst_resp),
      .i_hw_wdata_i3c_hc_rst_resp     (1'b0),
      .i_hw_we_i3c_hc_rst_resp        (w_c_we_hc_rst[2]),
      .o_i3c_hc_rst_cmd               (w_c_hc_rst_cmd),
      .i_hw_wdata_i3c_hc_rst_cmd      (1'b0),
      .i_hw_we_i3c_hc_rst_cmd         (w_c_we_hc_rst[1]),
      .o_i3c_hc_rst_soft              (w_c_hc_rst_soft),
      .i_hw_wdata_i3c_hc_rst_soft     (1'b0),
      .i_hw_we_i3c_hc_rst_soft        (w_c_we_hc_rst[0]),
      .i_i3c_hc_state_own             (w_c_role_active),
      .o_i3c_hci_sts_seq_to           (w_c_hci_sts_seq_to),
      .i_hw_wdata_i3c_hci_sts_seq_to  (1'b1),
      .i_hw_we_i3c_hci_sts_seq_to     (w_c_we_hci_sts[3]),
      .o_i3c_hci_sts_seq_stl          (w_c_hci_sts_seq_stl),
      .i_hw_wdata_i3c_hci_sts_seq_stl (1'b1),
      .i_hw_we_i3c_hci_sts_seq_stl    (w_c_we_hci_sts[2]),
      .o_i3c_hci_sts_seq_can          (w_c_hci_sts_seq_can),
      .i_hw_wdata_i3c_hci_sts_seq_can (1'b1),
      .i_hw_we_i3c_hci_sts_seq_can    (w_c_we_hci_sts[1]),
      .o_i3c_hci_sts_int_err          (w_c_hci_sts_int_err),
      .i_hw_wdata_i3c_hci_sts_int_err (1'b1),
      .i_hw_we_i3c_hci_sts_int_err    (w_c_we_hci_sts[0]),
      .o_i3c_hci_sts_en_seq_to        (w_c_hci_sts_en_seq_to),
      .o_i3c_hci_sts_en_seq_stl       (w_c_hci_sts_en_seq_stl),
      .o_i3c_hci_sts_en_seq_can       (w_c_hci_sts_en_seq_can),
      .o_i3c_hci_sts_en_int_err       (w_c_hci_sts_en_int_err),
      .o_i3c_hci_sig_en_seq_to        (w_c_hci_sig_en_seq_to),
      .o_i3c_hci_sig_en_seq_stl       (w_c_hci_sig_en_seq_stl),
      .o_i3c_hci_sig_en_seq_can       (w_c_hci_sig_en_seq_can),
      .o_i3c_hci_sig_en_int_err       (w_c_hci_sig_en_int_err),
      .o_i3c_hci_frc_seq_to           (w_c_hci_frc_seq_to),
      .i_hw_clr_i3c_hci_frc_seq_to    (w_c_hci_frc_seq_to),
      .o_i3c_hci_frc_seq_stl          (w_c_hci_frc_seq_stl),
      .i_hw_clr_i3c_hci_frc_seq_stl   (w_c_hci_frc_seq_stl),
      .o_i3c_hci_frc_seq_can          (w_c_hci_frc_seq_can),
      .i_hw_clr_i3c_hci_frc_seq_can   (w_c_hci_frc_seq_can),
      .o_i3c_hci_frc_int_err          (w_c_hci_frc_int_err),
      .i_hw_clr_i3c_hci_frc_int_err   (w_c_hci_frc_int_err),
      .i_i3c_dat_ofs_ent_size         (4'h0),
      .i_i3c_dat_ofs_size             (LPARA_TBL_SIZE[6:0]),
      .i_i3c_dat_ofs_ofs              (LPARA_OFS_DAT[11:0]),
      .i_i3c_dct_ofs_ent_size         (4'h0),
      .o_i3c_dct_ofs_tbl_idx          (w_c_dct_ofs_tbl_idx),
      .i_hw_wdata_i3c_dct_ofs_tbl_idx (w_c_ld_tbl_idx),
      .i_hw_we_i3c_dct_ofs_tbl_idx    (w_c_we_tbl_idx),
      .i_i3c_dct_ofs_size             (LPARA_TBL_SIZE[6:0]),
      .i_i3c_dct_ofs_ofs              (LPARA_OFS_DCT[11:0]),
      .i_i3c_ring_ofs_ofs             (16'h0),
      .i_i3c_pio_ofs_ofs              (LPARA_OFS_PIO[15:0]),
      .i_i3c_ext_ofs_ofs              (LPARA_OFS_EXT[15:0]),
      .i_i3c_ctl_cmds_mipi            (LPARA_CTL_CMDS[14:0]),
      .i_i3c_ctl_cmds_icc             (PARA_EN_CTRL[0]),
      .o_i3c_ibi_ntf_ibi_rej          (w_c_ibi_ntf_ibi_rej),
      .o_i3c_ibi_ntf_crr_rej          (w_c_ibi_ntf_crr_rej),
      .o_i3c_ibi_ntf_hj_rej           (w_c_ibi_ntf_hj_rej),
      .o_i3c_cmd_port_data            (w_c_cmd_port_data),
      .i_hw_clr_i3c_cmd_port_data     (1'b0),
      .i_i3c_resp_port_data           (w_c_sts_resp_port),
      .o_i3c_data_port_data           (w_c_data_port_data),
      .i_hw_wdata_i3c_data_port_data  (w_c_ld_data_port),
      .i_hw_we_i3c_data_port_data     (w_c_we_data_port),
      .i_i3c_ibi_port_data            (w_c_sts_ibi_port),
      .o_i3c_que_thr_ibi_sts          (w_c_que_thr_ibi_sts),
      .o_i3c_que_thr_ibi_seg          (w_c_que_thr_ibi_seg),
      .o_i3c_que_thr_resp             (w_c_que_thr_resp),
      .o_i3c_que_thr_cmd              (w_c_que_thr_cmd),
      .o_i3c_buf_thr_rx_start         (w_c_buf_thr_rx_start),
      .o_i3c_buf_thr_tx_start         (w_c_buf_thr_tx_start),
      .o_i3c_buf_thr_rx               (w_c_buf_thr_rx),
      .o_i3c_buf_thr_tx               (w_c_buf_thr_tx),
      .i_i3c_que_size_tx              (LPARA_SIZE_TX[7:0]),
      .i_i3c_que_size_rx              (LPARA_SIZE_RX[7:0]),
      .i_i3c_que_size_ibi             (LPARA_SIZE_IBI[7:0]),
      .i_i3c_que_size_cmd_resp        (LPARA_SIZE_CMD[7:0]),
      .i_i3c_alt_size_resp_en         (LPARA_ALT_EN[0]),
      .i_i3c_alt_size_resp            (LPARA_ALT_SIZE[7:0]),
      .o_i3c_pio_sts_xfr_err          (w_c_pio_sts_xfr_err),
      .i_hw_wdata_i3c_pio_sts_xfr_err (1'b1),
      .i_hw_we_i3c_pio_sts_xfr_err    (w_c_we_pio_sts[1]),
      .o_i3c_pio_sts_xfr_abt          (w_c_pio_sts_xfr_abt),
      .i_hw_wdata_i3c_pio_sts_xfr_abt (1'b1),
      .i_hw_we_i3c_pio_sts_xfr_abt    (w_c_we_pio_sts[0]),
      .i_i3c_pio_sts_resp             (w_c_sts_pio_lvl[4]),
      .i_i3c_pio_sts_cmd              (w_c_sts_pio_lvl[3]),
      .i_i3c_pio_sts_ibi              (w_c_sts_pio_lvl[2]),
      .i_i3c_pio_sts_rx               (w_c_sts_pio_lvl[1]),
      .i_i3c_pio_sts_tx               (w_c_sts_pio_lvl[0]),
      .o_i3c_pio_sts_en_xfr_err       (w_c_pio_sts_en_xfr_err),
      .o_i3c_pio_sts_en_xfr_abt       (w_c_pio_sts_en_xfr_abt),
      .o_i3c_pio_sts_en_resp          (w_c_pio_sts_en_resp),
      .o_i3c_pio_sts_en_cmd           (w_c_pio_sts_en_cmd),
      .o_i3c_pio_sts_en_ibi           (w_c_pio_sts_en_ibi),
      .o_i3c_pio_sts_en_rx            (w_c_pio_sts_en_rx),
      .o_i3c_pio_sts_en_tx            (w_c_pio_sts_en_tx),
      .o_i3c_pio_sig_en_xfr_err       (w_c_pio_sig_en_xfr_err),
      .o_i3c_pio_sig_en_xfr_abt       (w_c_pio_sig_en_xfr_abt),
      .o_i3c_pio_sig_en_resp          (w_c_pio_sig_en_resp),
      .o_i3c_pio_sig_en_cmd           (w_c_pio_sig_en_cmd),
      .o_i3c_pio_sig_en_ibi           (w_c_pio_sig_en_ibi),
      .o_i3c_pio_sig_en_rx            (w_c_pio_sig_en_rx),
      .o_i3c_pio_sig_en_tx            (w_c_pio_sig_en_tx),
      .o_i3c_pio_frc_xfr_err          (w_c_pio_frc_xfr_err),
      .i_hw_clr_i3c_pio_frc_xfr_err   (w_c_pio_frc_xfr_err),
      .o_i3c_pio_frc_xfr_abt          (w_c_pio_frc_xfr_abt),
      .i_hw_clr_i3c_pio_frc_xfr_abt   (w_c_pio_frc_xfr_abt),
      .o_i3c_pio_frc_resp             (w_c_pio_frc_resp),
      .i_hw_clr_i3c_pio_frc_resp      (1'b0),
      .o_i3c_pio_frc_cmd              (w_c_pio_frc_cmd),
      .i_hw_clr_i3c_pio_frc_cmd       (1'b0),
      .o_i3c_pio_frc_ibi              (w_c_pio_frc_ibi),
      .i_hw_clr_i3c_pio_frc_ibi       (1'b0),
      .o_i3c_pio_frc_rx               (w_c_pio_frc_rx),
      .i_hw_clr_i3c_pio_frc_rx        (1'b0),
      .o_i3c_pio_frc_tx               (w_c_pio_frc_tx),
      .i_hw_clr_i3c_pio_frc_tx        (1'b0),
      .o_i3c_pio_ctrl_abort           (w_c_pio_ctrl_abort),
      .o_i3c_pio_ctrl_run             (w_c_pio_ctrl_run),
      .o_i3c_pio_ctrl_en              (w_c_pio_ctrl_en),
      .o_i3c_dat_i2c                  (w_c_dat_i2c),
      .o_i3c_dat_retry                (w_c_dat_retry),
      .o_i3c_dat_da_par               (w_c_dat_da_par),
      .o_i3c_dat_da                   (w_c_dat_da),
      .o_i3c_dat_crr_rej              (w_c_dat_crr_rej),
      .o_i3c_dat_ibi_rej              (w_c_dat_ibi_rej),
      .o_i3c_dat_ibi_pl               (w_c_dat_ibi_pl),
      .o_i3c_dat_sa                   (w_c_dat_sa),
      .i_i3c_dct_ph_pid               (w_c_sts_dct_ph),
      .i_i3c_dct_pl_pid               (w_c_sts_dct_pl),
      .i_i3c_dct_ch_bcr               (w_c_sts_dct_bcr),
      .i_i3c_dct_ch_dcr               (w_c_sts_dct_dcr),
      .i_i3c_dct_da_da                (w_c_sts_dct_da),
      .i_i3c_t_ext_len                (LPARA_LEN_T_EXT[15:0]),
      .i_i3c_t_ext_id                 (LPARA_ID_T_EXT[7:0]),
      .i_i3c_t_cap_sts_size           (LPARA_SIZE_MSG[7:0]),
      .i_i3c_t_cap_tx_size            (LPARA_SIZE_TTX[7:0]),
      .i_i3c_t_cap_rx_size            (LPARA_SIZE_TRX[7:0]),
      .o_i3c_t_ctrl_rx_rst            (w_c_t_ctrl_rx_rst),
      .i_hw_wdata_i3c_t_ctrl_rx_rst   (1'b0),
      .i_hw_we_i3c_t_ctrl_rx_rst      (w_c_we_tgt_rx_rst),
      .o_i3c_t_ctrl_tx_rst            (w_c_t_ctrl_tx_rst),
      .i_hw_wdata_i3c_t_ctrl_tx_rst   (1'b0),
      .i_hw_we_i3c_t_ctrl_tx_rst      (w_c_we_tgt_tx_rst),
      .o_i3c_t_ctrl_rx_dma            (w_c_t_ctrl_rx_dma),
      .o_i3c_t_ctrl_tx_dma            (w_c_t_ctrl_tx_dma),
      .o_i3c_t_ctrl_nack_all          (w_c_t_ctrl_nack_all),
      .o_i3c_t_ctrl_sts_max           (w_c_t_ctrl_sts_max),
      .o_i3c_t_ctrl_hj_en             (w_c_t_ctrl_hj_en),
      .o_i3c_t_ctrl_bt_en             (w_c_t_ctrl_bt_en),
      .o_i3c_t_ctrl_ddr_en            (w_c_t_ctrl_ddr_en),
      .o_i3c_t_ctrl_i2c_en            (w_c_t_ctrl_i2c_en),
      .o_i3c_t_ctrl_en                (w_c_t_ctrl_en),
      .i_i3c_t_sts_rst_act            (w_d_csr_rst_act),
      .i_i3c_t_sts_act_sts            (w_d_csr_act_sts),
      .i_i3c_t_sts_hdr_mode           (w_d_csr_hdr_mode),
      .i_i3c_t_sts_hj_on              (w_d_csr_hj_on),
      .i_i3c_t_sts_crr_on             (w_d_csr_crr_on),
      .i_i3c_t_sts_ibi_on             (w_d_csr_ibi_on),
      .i_i3c_t_sts_act                (w_d_csr_act),
      .i_i3c_t_sts_busy               (w_d_csr_busy),
      .o_i3c_t_max_mrl                (w_c_t_max_mrl),
      .i_hw_wdata_i3c_t_max_mrl       (w_c_ld_tgt_max[31:16]),
      .i_hw_we_i3c_t_max_mrl          (w_c_we_tgt_max),
      .o_i3c_t_max_mwl                (w_c_t_max_mwl),
      .i_hw_wdata_i3c_t_max_mwl       (w_c_ld_tgt_max[15:0]),
      .i_hw_we_i3c_t_max_mwl          (w_c_we_tgt_max),
      .o_i3c_t_speed_ibi_len          (w_c_t_speed_ibi_len),
      .o_i3c_t_speed_turn             (w_c_t_speed_turn),
      .o_i3c_t_speed_rd_max           (w_c_t_speed_rd_max),
      .o_i3c_t_speed_wr_max           (w_c_t_speed_wr_max),
      .o_i3c_t_gsts_vendor            (w_c_t_gsts_vendor),
      .o_i3c_t_gsts_act_mode          (w_c_t_gsts_act_mode),
      .o_i3c_t_gsts_pend              (w_c_t_gsts_pend),
      .o_i3c_t_rst_per_req            (w_c_t_rst_per_req),
      .i_hw_wdata_i3c_t_rst_per_req   (1'b1),
      .i_hw_we_i3c_t_rst_per_req      (w_d_csr_per_req_we),
      .o_i3c_t_rst_chip_time          (w_c_t_rst_chip_time),
      .o_i3c_t_rst_per_time           (w_c_t_rst_per_time),
      .i_i3c_t_addr_da_vld            (w_d_csr_da_vld[PARA_VTGT_NUM-1:0]),
      .i_i3c_t_addr_da                (w_d_csr_da[PARA_VTGT_NUM-1:0]),
      .o_i3c_t_addr_vt_en             (w_c_t_addr_vt_en),
      .o_i3c_t_addr_sa_vld            (w_c_t_addr_sa_vld),
      .o_i3c_t_addr_sa                (w_c_t_addr_sa),
      .o_i3c_t_char_bcr               (w_c_t_char_bcr),
      .o_i3c_t_char_dcr               (w_c_t_char_dcr),
      .o_i3c_t_pidh_pid               (w_c_t_pidh_pid),
      .o_i3c_t_pidl_pid               (w_c_t_pidl_pid),
      .o_i3c_t_req_mdb                (w_c_t_req_mdb),
      .o_i3c_t_req_plen               (w_c_t_req_plen),
      .o_i3c_t_req_vt                 (w_c_t_req_vt),
      .o_i3c_t_req_type               (w_c_t_req_type),
      .o_i3c_t_req_cancel             (w_c_t_req_cancel),
      .i_hw_clr_i3c_t_req_cancel      (w_c_t_req_cancel),
      .o_i3c_t_req_start              (w_c_t_req_start),
      .i_hw_clr_i3c_t_req_start       (w_c_t_req_start),
      .o_i3c_t_req_dat_data           (w_c_t_req_dat_data),
      .i_i3c_t_req_sts_result         (w_d_csr_req_result),
      .i_i3c_t_req_sts_pend           (w_d_csr_req_pend),
      .o_i3c_t_tx_msg_vt              (w_c_t_tx_msg_vt),
      .i_hw_clr_i3c_t_tx_msg_vt       (1'b0),
      .o_i3c_t_tx_msg_len             (w_c_t_tx_msg_len),
      .i_hw_clr_i3c_t_tx_msg_len      (1'b0),
      .o_i3c_t_tx_port_data           (w_c_t_tx_port_data),
      .i_hw_clr_i3c_t_tx_port_data    (1'b0),
      .i_i3c_t_rx_port_data           (w_c_sts_tgt_rx_port),
      .i_i3c_t_msg_valid              (w_c_sts_tgt_msg[31]),
      .i_i3c_t_msg_err                (w_c_sts_tgt_msg[30:28]),
      .i_i3c_t_msg_type               (w_c_sts_tgt_msg[27:24]),
      .i_i3c_t_msg_vt                 (w_c_sts_tgt_msg[22:20]),
      .i_i3c_t_msg_len                (w_c_sts_tgt_msg[15:0]),
      .i_i3c_t_cmd_byte3              (w_c_sts_tgt_cmd[31:24]),
      .i_i3c_t_cmd_byte2              (w_c_sts_tgt_cmd[23:16]),
      .i_i3c_t_cmd_byte1              (w_c_sts_tgt_cmd[15:8]),
      .i_i3c_t_cmd_byte0              (w_c_sts_tgt_cmd[7:0]),
      .o_i3c_t_thr_rx                 (w_c_t_thr_rx),
      .o_i3c_t_thr_tx                 (w_c_t_thr_tx),
      .i_i3c_t_lvl_msg                (w_c_sts_tgt_lvl[19:16]),
      .i_i3c_t_lvl_tx_free            (w_c_sts_tgt_lvl[15:8]),
      .i_i3c_t_lvl_rx                 (w_c_sts_tgt_lvl[7:0]),
      .o_i3c_t_irq_raw_crc            (w_c_t_irq_raw_crc),
      .i_hw_wdata_i3c_t_irq_raw_crc   (1'b1),
      .i_hw_we_i3c_t_irq_raw_crc      (w_c_we_tgt_irq_raw[13]),
      .o_i3c_t_irq_raw_par            (w_c_t_irq_raw_par),
      .i_hw_wdata_i3c_t_irq_raw_par   (1'b1),
      .i_hw_we_i3c_t_irq_raw_par      (w_c_we_tgt_irq_raw[12]),
      .o_i3c_t_irq_raw_unf            (w_c_t_irq_raw_unf),
      .i_hw_wdata_i3c_t_irq_raw_unf   (1'b1),
      .i_hw_we_i3c_t_irq_raw_unf      (w_c_we_tgt_irq_raw[11]),
      .o_i3c_t_irq_raw_ovf            (w_c_t_irq_raw_ovf),
      .i_hw_wdata_i3c_t_irq_raw_ovf   (1'b1),
      .i_hw_we_i3c_t_irq_raw_ovf      (w_c_we_tgt_irq_raw[10]),
      .o_i3c_t_irq_raw_crst           (w_c_t_irq_raw_crst),
      .i_hw_wdata_i3c_t_irq_raw_crst  (1'b1),
      .i_hw_we_i3c_t_irq_raw_crst     (w_c_we_tgt_irq_raw[9]),
      .o_i3c_t_irq_raw_prst           (w_c_t_irq_raw_prst),
      .i_hw_wdata_i3c_t_irq_raw_prst  (1'b1),
      .i_hw_we_i3c_t_irq_raw_prst     (w_c_we_tgt_irq_raw[8]),
      .o_i3c_t_irq_raw_ccc            (w_c_t_irq_raw_ccc),
      .i_hw_wdata_i3c_t_irq_raw_ccc   (1'b1),
      .i_hw_we_i3c_t_irq_raw_ccc      (w_c_we_tgt_irq_raw[7]),
      .o_i3c_t_irq_raw_group          (w_c_t_irq_raw_group),
      .i_hw_wdata_i3c_t_irq_raw_group (1'b1),
      .i_hw_we_i3c_t_irq_raw_group    (w_c_we_tgt_irq_raw[6]),
      .o_i3c_t_irq_raw_addr           (w_c_t_irq_raw_addr),
      .i_hw_wdata_i3c_t_irq_raw_addr  (1'b1),
      .i_hw_we_i3c_t_irq_raw_addr     (w_c_we_tgt_irq_raw[5]),
      .o_i3c_t_irq_raw_hj             (w_c_t_irq_raw_hj),
      .i_hw_wdata_i3c_t_irq_raw_hj    (1'b1),
      .i_hw_we_i3c_t_irq_raw_hj       (w_c_we_tgt_irq_raw[4]),
      .o_i3c_t_irq_raw_req            (w_c_t_irq_raw_req),
      .i_hw_wdata_i3c_t_irq_raw_req   (1'b1),
      .i_hw_we_i3c_t_irq_raw_req      (w_c_we_tgt_irq_raw[3]),
      .o_i3c_t_irq_raw_msg            (w_c_t_irq_raw_msg),
      .i_hw_wdata_i3c_t_irq_raw_msg   (1'b1),
      .i_hw_we_i3c_t_irq_raw_msg      (w_c_we_tgt_irq_raw[2]),
      .o_i3c_t_irq_raw_txthr          (w_c_t_irq_raw_txthr),
      .i_hw_wdata_i3c_t_irq_raw_txthr (1'b1),
      .i_hw_we_i3c_t_irq_raw_txthr    (w_c_we_tgt_irq_raw[1]),
      .o_i3c_t_irq_raw_rxthr          (w_c_t_irq_raw_rxthr),
      .i_hw_wdata_i3c_t_irq_raw_rxthr (1'b1),
      .i_hw_we_i3c_t_irq_raw_rxthr    (w_c_we_tgt_irq_raw[0]),
      .o_i3c_t_irq_en_crc             (w_c_t_irq_en_crc),
      .o_i3c_t_irq_en_par             (w_c_t_irq_en_par),
      .o_i3c_t_irq_en_unf             (w_c_t_irq_en_unf),
      .o_i3c_t_irq_en_ovf             (w_c_t_irq_en_ovf),
      .o_i3c_t_irq_en_crst            (w_c_t_irq_en_crst),
      .o_i3c_t_irq_en_prst            (w_c_t_irq_en_prst),
      .o_i3c_t_irq_en_ccc             (w_c_t_irq_en_ccc),
      .o_i3c_t_irq_en_group           (w_c_t_irq_en_group),
      .o_i3c_t_irq_en_addr            (w_c_t_irq_en_addr),
      .o_i3c_t_irq_en_hj              (w_c_t_irq_en_hj),
      .o_i3c_t_irq_en_req             (w_c_t_irq_en_req),
      .o_i3c_t_irq_en_msg             (w_c_t_irq_en_msg),
      .o_i3c_t_irq_en_txthr           (w_c_t_irq_en_txthr),
      .o_i3c_t_irq_en_rxthr           (w_c_t_irq_en_rxthr),
      .o_i3c_t_irq_inj_crc            (w_c_t_irq_inj_crc),
      .o_i3c_t_irq_inj_par            (w_c_t_irq_inj_par),
      .o_i3c_t_irq_inj_unf            (w_c_t_irq_inj_unf),
      .o_i3c_t_irq_inj_ovf            (w_c_t_irq_inj_ovf),
      .o_i3c_t_irq_inj_crst           (w_c_t_irq_inj_crst),
      .o_i3c_t_irq_inj_prst           (w_c_t_irq_inj_prst),
      .o_i3c_t_irq_inj_ccc            (w_c_t_irq_inj_ccc),
      .o_i3c_t_irq_inj_group          (w_c_t_irq_inj_group),
      .o_i3c_t_irq_inj_addr           (w_c_t_irq_inj_addr),
      .o_i3c_t_irq_inj_hj             (w_c_t_irq_inj_hj),
      .o_i3c_t_irq_inj_req            (w_c_t_irq_inj_req),
      .o_i3c_t_irq_inj_msg            (w_c_t_irq_inj_msg),
      .o_i3c_t_irq_inj_txthr          (w_c_t_irq_inj_txthr),
      .o_i3c_t_irq_inj_rxthr          (w_c_t_irq_inj_rxthr),
      .i_i3c_t_irq_sts_crc            (w_c_sts_tgt_irq[13]),
      .i_i3c_t_irq_sts_par            (w_c_sts_tgt_irq[12]),
      .i_i3c_t_irq_sts_unf            (w_c_sts_tgt_irq[11]),
      .i_i3c_t_irq_sts_ovf            (w_c_sts_tgt_irq[10]),
      .i_i3c_t_irq_sts_crst           (w_c_sts_tgt_irq[9]),
      .i_i3c_t_irq_sts_prst           (w_c_sts_tgt_irq[8]),
      .i_i3c_t_irq_sts_ccc            (w_c_sts_tgt_irq[7]),
      .i_i3c_t_irq_sts_group          (w_c_sts_tgt_irq[6]),
      .i_i3c_t_irq_sts_addr           (w_c_sts_tgt_irq[5]),
      .i_i3c_t_irq_sts_hj             (w_c_sts_tgt_irq[4]),
      .i_i3c_t_irq_sts_req            (w_c_sts_tgt_irq[3]),
      .i_i3c_t_irq_sts_msg            (w_c_sts_tgt_irq[2]),
      .i_i3c_t_irq_sts_txthr          (w_c_sts_tgt_irq[1]),
      .i_i3c_t_irq_sts_rxthr          (w_c_sts_tgt_irq[0]),
      .i_i3c_t_grp_valid              (w_d_csr_grp_vld[LPARA_GRP_CNT-1:0]),
      .i_i3c_t_grp_addr               (w_d_csr_grp[LPARA_GRP_CNT-1:0]),
      .i_i3c_id_ext_len               (LPARA_LEN_ID[15:0]),
      .i_i3c_id_ext_id                (LPARA_ID_ID[7:0]),
      .i_i3c_id_vendor_vendor         (32'h0),
      .i_i3c_id_ver_ver               (LPARA_VERSION),
      .i_i3c_id_type_type             (LPARA_IP_TYPE),
      .i_i3c_mode_ext_len             (LPARA_LEN_MODE[15:0]),
      .i_i3c_mode_ext_id              (LPARA_ID_MODE[7:0]),
      .i_i3c_mode_cap_mode            (LPARA_CAP_MODE[1:0]),
      .i_i3c_dbg_ext_len              (LPARA_LEN_DBG[15:0]),
      .i_i3c_dbg_ext_id               (LPARA_ID_DBG[7:0]),
      .i_i3c_dbg_que_ibi_cnt          (w_c_sts_dbg_que[28:24]),
      .i_i3c_dbg_que_ibi              (w_c_sts_dbg_que[23:16]),
      .i_i3c_dbg_que_resp             (w_c_sts_dbg_que[15:8]),
      .i_i3c_dbg_que_cmd_free         (w_c_sts_dbg_que[7:0]),
      .i_i3c_dbg_buf_rx               (w_c_sts_dbg_buf[15:8]),
      .i_i3c_dbg_buf_tx_free          (w_c_sts_dbg_buf[7:0]),
      .i_i3c_dbg_state_tid            (w_c_sts_tid),
      .i_i3c_dbg_state_state          (w_c_sts_state),
      .i_i3c_dbg_state_xfer           (w_c_sts_xfer),
      .i_i3c_dbg_state_sda            (w_d_sda_sync),
      .i_i3c_dbg_state_scl            (w_d_scl_sync),
      .i_i3c_dbg_err_ce2              (w_c_sts_ce2),
      .i_i3c_sc_ext_len               (LPARA_LEN_SC[15:0]),
      .i_i3c_sc_ext_id                (LPARA_ID_SC[7:0]),
      .o_i3c_sc_ctrl_en               (w_c_sc_ctrl_en),
      .o_i3c_sc_ctrl_rst_chip         (w_c_sc_ctrl_rst_chip),
      .o_i3c_sc_ctrl_daa_ent          (w_c_sc_ctrl_daa_ent),
      .o_i3c_sc_ctrl_daa_dasa         (w_c_sc_ctrl_daa_dasa),
      .o_i3c_sc_ctrl_daa_aasa         (w_c_sc_ctrl_daa_aasa),
      .o_i3c_sc_ctrl_xact_en          (w_c_sc_ctrl_xact_en),
      .o_i3c_sc_ctrl_crr_send         (w_c_sc_ctrl_crr_send),
      .i_hw_clr_i3c_sc_ctrl_crr_send  (w_c_sc_ctrl_crr_send),
      .o_i3c_sc_ctrl_slept            (w_c_sc_ctrl_slept),
      .i_hw_wdata_i3c_sc_ctrl_slept   (1'b0),
      .i_hw_we_i3c_sc_ctrl_slept      (1'b0),
      .o_i3c_sc_ctrl_prime            (w_c_sc_ctrl_prime),
      .o_i3c_sc_ctrl_acr_op           (w_c_sc_ctrl_acr_op),
      .i_hw_wdata_i3c_sc_ctrl_acr_op  (1'b1),
      .i_hw_we_i3c_sc_ctrl_acr_op     (w_c_we_acr_op),
      .o_i3c_sc_ctrl_dly_nak          (w_c_sc_ctrl_dly_nak),
      .i_hw_wdata_i3c_sc_ctrl_dly_nak (1'b1),
      .i_hw_we_i3c_sc_ctrl_dly_nak    (w_d_csr_dly_nak_we),
      .o_i3c_sc_ctrl_rx_nak           (w_c_sc_ctrl_rx_nak),
      .i_hw_wdata_i3c_sc_ctrl_rx_nak  (1'b1),
      .i_hw_we_i3c_sc_ctrl_rx_nak     (w_d_csr_rx_nak_we),
      .i_i3c_sc_addr_da_vld           (w_d_sc_da_vld),
      .i_i3c_sc_addr_da               (w_d_csr_da[0]),
      .o_i3c_sc_addr_sa_vld           (w_c_sc_addr_sa_vld),
      .o_i3c_sc_addr_sa               (w_c_sc_addr_sa),
      .i_i3c_sc_cap_ent               (PARA_EN_HANDOFF[0]),
      .i_i3c_sc_cap_dasa              (PARA_EN_HANDOFF[0]),
      .i_i3c_sc_cap_aasa              (PARA_EN_HANDOFF[0]),
      .i_i3c_sc_cap_xact              (PARA_EN_HANDOFF[0]),
      .i_i3c_sc_cap_crr               (PARA_EN_HANDOFF[0]),
      .i_i3c_sc_sts_hj_done           (w_d_csr_sc_hj_done),
      .i_i3c_sc_sts_crr               (w_d_csr_sc_crr),
      .i_i3c_sc_sts_own               (w_c_role_active),
      .i_i3c_sc_char_bcr_fix          (LPARA_BCR_FIX[2:0]),
      .o_i3c_sc_char_bcr_var          (w_c_sc_char_bcr_var),
      .o_i3c_sc_char_dcr              (w_c_sc_char_dcr),
      .o_i3c_sc_char_pid_hi           (w_c_sc_char_pid_hi),
      .o_i3c_sc_pid_pid               (w_c_sc_pid_pid),
      .o_i3c_sc_int_da_err            (w_c_sc_int_da_err),
      .i_hw_wdata_i3c_sc_int_da_err   (1'b1),
      .i_hw_we_i3c_sc_int_da_err      (w_c_we_sc_int[12]),
      .o_i3c_sc_int_ccc_nak           (w_c_sc_int_ccc_nak),
      .i_hw_wdata_i3c_sc_int_ccc_nak  (1'b1),
      .i_hw_we_i3c_sc_int_ccc_nak     (w_c_we_sc_int[11]),
      .o_i3c_sc_int_ccc_mod           (w_c_sc_int_ccc_mod),
      .i_hw_wdata_i3c_sc_int_ccc_mod  (1'b1),
      .i_hw_we_i3c_sc_int_ccc_mod     (w_c_we_sc_int[10]),
      .o_i3c_sc_int_rst_act           (w_c_sc_int_rst_act),
      .i_hw_wdata_i3c_sc_int_rst_act  (1'b1),
      .i_hw_we_i3c_sc_int_rst_act     (w_c_we_sc_int[9]),
      .o_i3c_sc_int_acc_err           (w_c_sc_int_acc_err),
      .i_hw_wdata_i3c_sc_int_acc_err  (1'b1),
      .i_hw_we_i3c_sc_int_acc_err     (w_c_we_sc_int[8]),
      .o_i3c_sc_int_acc_ok            (w_c_sc_int_acc_ok),
      .i_hw_wdata_i3c_sc_int_acc_ok   (1'b1),
      .i_hw_we_i3c_sc_int_acc_ok      (w_c_we_sc_int[7]),
      .o_i3c_sc_int_acc_nak           (w_c_sc_int_acc_nak),
      .i_hw_wdata_i3c_sc_int_acc_nak  (1'b1),
      .i_hw_we_i3c_sc_int_acc_nak     (w_c_we_sc_int[6]),
      .o_i3c_sc_int_da_chg            (w_c_sc_int_da_chg),
      .i_hw_wdata_i3c_sc_int_da_chg   (1'b1),
      .i_hw_we_i3c_sc_int_da_chg      (w_c_we_sc_int[5]),
      .o_i3c_sc_int_crr               (w_c_sc_int_crr),
      .i_hw_wdata_i3c_sc_int_crr      (1'b1),
      .i_hw_we_i3c_sc_int_crr         (w_c_we_sc_int[4]),
      .o_i3c_sc_int_ho_ce3            (w_c_sc_int_ho_ce3),
      .i_hw_wdata_i3c_sc_int_ho_ce3   (1'b1),
      .i_hw_we_i3c_sc_int_ho_ce3      (w_c_we_sc_int[3]),
      .o_i3c_sc_int_ho_err            (w_c_sc_int_ho_err),
      .i_hw_wdata_i3c_sc_int_ho_err   (1'b1),
      .i_hw_we_i3c_sc_int_ho_err      (w_c_we_sc_int[2]),
      .o_i3c_sc_int_ho_prim           (w_c_sc_int_ho_prim),
      .i_hw_wdata_i3c_sc_int_ho_prim  (1'b1),
      .i_hw_we_i3c_sc_int_ho_prim     (w_c_we_sc_int[1]),
      .o_i3c_sc_int_ho_rem            (w_c_sc_int_ho_rem),
      .i_hw_wdata_i3c_sc_int_ho_rem   (1'b1),
      .i_hw_we_i3c_sc_int_ho_rem      (w_c_we_sc_int[0]),
      .o_i3c_sc_int_en_da_err         (w_c_sc_int_en_da_err),
      .o_i3c_sc_int_en_ccc_nak        (w_c_sc_int_en_ccc_nak),
      .o_i3c_sc_int_en_ccc_mod        (w_c_sc_int_en_ccc_mod),
      .o_i3c_sc_int_en_rst_act        (w_c_sc_int_en_rst_act),
      .o_i3c_sc_int_en_acc_err        (w_c_sc_int_en_acc_err),
      .o_i3c_sc_int_en_acc_ok         (w_c_sc_int_en_acc_ok),
      .o_i3c_sc_int_en_acc_nak        (w_c_sc_int_en_acc_nak),
      .o_i3c_sc_int_en_da_chg         (w_c_sc_int_en_da_chg),
      .o_i3c_sc_int_en_crr            (w_c_sc_int_en_crr),
      .o_i3c_sc_int_en_ho_ce3         (w_c_sc_int_en_ho_ce3),
      .o_i3c_sc_int_en_ho_err         (w_c_sc_int_en_ho_err),
      .o_i3c_sc_int_en_ho_prim        (w_c_sc_int_en_ho_prim),
      .o_i3c_sc_int_en_ho_rem         (w_c_sc_int_en_ho_rem),
      .o_i3c_sc_frc_da_err            (w_c_sc_frc_da_err),
      .i_hw_clr_i3c_sc_frc_da_err     (w_c_sc_frc_da_err),
      .o_i3c_sc_frc_ccc_nak           (w_c_sc_frc_ccc_nak),
      .i_hw_clr_i3c_sc_frc_ccc_nak    (w_c_sc_frc_ccc_nak),
      .o_i3c_sc_frc_ccc_mod           (w_c_sc_frc_ccc_mod),
      .i_hw_clr_i3c_sc_frc_ccc_mod    (w_c_sc_frc_ccc_mod),
      .o_i3c_sc_frc_rst_act           (w_c_sc_frc_rst_act),
      .i_hw_clr_i3c_sc_frc_rst_act    (w_c_sc_frc_rst_act),
      .o_i3c_sc_frc_acc_err           (w_c_sc_frc_acc_err),
      .i_hw_clr_i3c_sc_frc_acc_err    (w_c_sc_frc_acc_err),
      .o_i3c_sc_frc_acc_ok            (w_c_sc_frc_acc_ok),
      .i_hw_clr_i3c_sc_frc_acc_ok     (w_c_sc_frc_acc_ok),
      .o_i3c_sc_frc_acc_nak           (w_c_sc_frc_acc_nak),
      .i_hw_clr_i3c_sc_frc_acc_nak    (w_c_sc_frc_acc_nak),
      .o_i3c_sc_frc_da_chg            (w_c_sc_frc_da_chg),
      .i_hw_clr_i3c_sc_frc_da_chg     (w_c_sc_frc_da_chg),
      .o_i3c_sc_frc_crr               (w_c_sc_frc_crr),
      .i_hw_clr_i3c_sc_frc_crr        (w_c_sc_frc_crr),
      .o_i3c_sc_frc_ho_ce3            (w_c_sc_frc_ho_ce3),
      .i_hw_clr_i3c_sc_frc_ho_ce3     (w_c_sc_frc_ho_ce3),
      .o_i3c_sc_frc_ho_err            (w_c_sc_frc_ho_err),
      .i_hw_clr_i3c_sc_frc_ho_err     (w_c_sc_frc_ho_err),
      .o_i3c_sc_frc_ho_prim           (w_c_sc_frc_ho_prim),
      .i_hw_clr_i3c_sc_frc_ho_prim    (w_c_sc_frc_ho_prim),
      .o_i3c_sc_frc_ho_rem            (w_c_sc_frc_ho_rem),
      .i_hw_clr_i3c_sc_frc_ho_rem     (w_c_sc_frc_ho_rem),
      .o_i3c_sc_gcap_byte2            (w_c_sc_gcap_byte2),
      .o_i3c_sc_gcap_byte1            (w_c_sc_gcap_byte1),
      .o_i3c_sc_rsta_clr_da           (w_c_sc_rsta_clr_da),
      .o_i3c_sc_rsta_chip_time        (w_c_sc_rsta_chip_time),
      .o_i3c_sc_rsta_per_time         (w_c_sc_rsta_per_time),
      .i_i3c_sc_rsta_action           (w_d_csr_sc_action),
      .i_i3c_end_ext_len              (LPARA_LEN_END[15:0]),
      .i_i3c_end_ext_id               (8'h0)
    );

    // Host logic; the queue memories exist only in the first copy
    m_i3c_host #(
      .PARA_MAX_VER      (PARA_MAX_VER),
      .PARA_EN_CTRL      (PARA_EN_CTRL),
      .PARA_EN_TGT       (PARA_EN_TGT),
      .PARA_EN_HANDOFF   (PARA_EN_HANDOFF),
      .PARA_EN_HOT_JOIN  (PARA_EN_HOT_JOIN),
      .PARA_EN_HDR_DDR   (PARA_EN_HDR_DDR),
      .PARA_EN_HDR_BT    (PARA_EN_HDR_BT),
      .PARA_GRP_NUM      (PARA_GRP_NUM),
      .PARA_VTGT_NUM     (PARA_VTGT_NUM),
      .PARA_DEV_NUM      (PARA_DEV_NUM),
      .PARA_CMD_DEPTH    (PARA_CMD_DEPTH),
      .PARA_RESP_DEPTH   (PARA_RESP_DEPTH),
      .PARA_IBI_DEPTH    (PARA_IBI_DEPTH),
      .PARA_TX_DEPTH     (PARA_TX_DEPTH),
      .PARA_RX_DEPTH     (PARA_RX_DEPTH),
      .PARA_TGT_TX_DEPTH (PARA_TGT_TX_DEPTH),
      .PARA_TGT_RX_DEPTH (PARA_TGT_RX_DEPTH),
      .PARA_MEM_TYPE     (PARA_MEM_TYPE),
      .PARA_ECC          (32'd1),
      .PARA_COPY         (32'd1)
    ) u_host_copy (
      .i_clk_core        (i_clk_core),
      .i_rst_n_core      (i_rst_n_copy),
      .i_reg_wr_en       (w_c_reg_wr_en),
      .i_reg_wr_addr     (w_c_reg_wr_addr),
      .i_reg_rd_en       (w_c_reg_rd_en),
      .i_reg_rd_addr     (w_c_reg_rd_addr),
      .i_cfg_cmd_port    (w_c_cmd_port_data),
      .i_cfg_data_port   (w_c_data_port_data),
      .o_we_data_port    (w_c_we_data_port),
      .o_ld_data_port    (w_c_ld_data_port),
      .i_cfg_tgt_tx_port (w_c_t_tx_port_data),
      .o_sts_resp_port   (w_c_sts_resp_port),
      .o_sts_ibi_port    (w_c_sts_ibi_port),
      .o_sts_tgt_rx_port (w_c_sts_tgt_rx_port),
      .o_sts_tgt_msg     (w_c_sts_tgt_msg),
      .o_sts_tgt_cmd     (w_c_sts_tgt_cmd),
      .i_cfg_pio_en      (w_c_pio_ctrl_en),
      .i_cfg_bus_en      (w_c_hc_ctrl_bus_en),
      .o_we_bus_en       (w_c_we_bus_en),
      .o_ld_bus_en       (w_c_ld_bus_en),
      .i_cfg_tgt_en      (w_c_t_ctrl_en),
      .i_cfg_sc_en       (w_c_sc_ctrl_en),
      .i_cfg_hc_rst      ({
        w_c_hc_rst_ibi, w_c_hc_rst_rx, w_c_hc_rst_tx, w_c_hc_rst_resp, w_c_hc_rst_cmd, w_c_hc_rst_soft}),
      .o_we_hc_rst       (w_c_we_hc_rst),
      .i_cfg_tgt_rx_rst  (w_c_t_ctrl_rx_rst),
      .i_cfg_tgt_tx_rst  (w_c_t_ctrl_tx_rst),
      .o_we_tgt_rx_rst   (w_c_we_tgt_rx_rst),
      .o_we_tgt_tx_rst   (w_c_we_tgt_tx_rst),
      .i_cfg_que_thr     ({w_c_que_thr_ibi_sts, w_c_que_thr_resp, w_c_que_thr_cmd}),
      .i_cfg_buf_thr     ({w_c_buf_thr_rx_start, w_c_buf_thr_tx_start, w_c_buf_thr_rx, w_c_buf_thr_tx}),
      .i_cfg_tgt_thr     ({w_c_t_thr_rx, w_c_t_thr_tx}),
      .i_cfg_dma_en      ({w_c_t_ctrl_rx_dma, w_c_t_ctrl_tx_dma, w_c_dma_ctrl_rx_en, w_c_dma_ctrl_tx_en}),
      .i_cfg_irq_raw     ({
        w_c_irq_raw_ver_err, w_c_irq_raw_str_to, w_c_irq_raw_arb_los, w_c_irq_raw_bt_err,
        w_c_irq_raw_bt_done}),
      .i_cfg_irq_en      ({
        w_c_irq_en_ver_err, w_c_irq_en_str_to, w_c_irq_en_arb_los, w_c_irq_en_bt_err, w_c_irq_en_bt_done}),
      .i_cfg_irq_inj     ({
        w_c_irq_inj_ver_err, w_c_irq_inj_str_to, w_c_irq_inj_arb_los, w_c_irq_inj_bt_err,
        w_c_irq_inj_bt_done}),
      .o_we_irq_raw      (w_c_we_irq_raw),
      .o_sts_irq         (w_c_sts_irq),
      .i_cfg_hci_sts     ({w_c_hci_sts_seq_to, w_c_hci_sts_seq_stl, w_c_hci_sts_seq_can, w_c_hci_sts_int_err}),
      .i_cfg_hci_sts_en  ({
        w_c_hci_sts_en_seq_to, w_c_hci_sts_en_seq_stl, w_c_hci_sts_en_seq_can, w_c_hci_sts_en_int_err}),
      .i_cfg_hci_sig_en  ({
        w_c_hci_sig_en_seq_to, w_c_hci_sig_en_seq_stl, w_c_hci_sig_en_seq_can, w_c_hci_sig_en_int_err}),
      .i_cfg_hci_frc     ({w_c_hci_frc_seq_to, w_c_hci_frc_seq_stl, w_c_hci_frc_seq_can, w_c_hci_frc_int_err}),
      .o_we_hci_sts      (w_c_we_hci_sts),
      .i_cfg_pio_sts     ({w_c_pio_sts_xfr_err, w_c_pio_sts_xfr_abt}),
      .i_cfg_pio_sts_en  ({
        w_c_pio_sts_en_xfr_err, w_c_pio_sts_en_xfr_abt, w_c_pio_sts_en_resp, w_c_pio_sts_en_cmd,
        w_c_pio_sts_en_ibi, w_c_pio_sts_en_rx, w_c_pio_sts_en_tx}),
      .i_cfg_pio_sig_en  ({
        w_c_pio_sig_en_xfr_err, w_c_pio_sig_en_xfr_abt, w_c_pio_sig_en_resp, w_c_pio_sig_en_cmd,
        w_c_pio_sig_en_ibi, w_c_pio_sig_en_rx, w_c_pio_sig_en_tx}),
      .i_cfg_pio_frc     ({
        w_c_pio_frc_xfr_err, w_c_pio_frc_xfr_abt, w_c_pio_frc_resp, w_c_pio_frc_cmd, w_c_pio_frc_ibi,
        w_c_pio_frc_rx, w_c_pio_frc_tx}),
      .o_we_pio_sts      (w_c_we_pio_sts),
      .o_sts_pio_lvl     (w_c_sts_pio_lvl),
      .i_cfg_sc_int      ({
        w_c_sc_int_da_err, w_c_sc_int_ccc_nak, w_c_sc_int_ccc_mod, w_c_sc_int_rst_act, w_c_sc_int_acc_err,
        w_c_sc_int_acc_ok, w_c_sc_int_acc_nak, w_c_sc_int_da_chg, w_c_sc_int_crr, w_c_sc_int_ho_ce3,
        w_c_sc_int_ho_err, w_c_sc_int_ho_prim, w_c_sc_int_ho_rem}),
      .i_cfg_sc_int_en   ({
        w_c_sc_int_en_da_err, w_c_sc_int_en_ccc_nak, w_c_sc_int_en_ccc_mod, w_c_sc_int_en_rst_act,
        w_c_sc_int_en_acc_err, w_c_sc_int_en_acc_ok, w_c_sc_int_en_acc_nak, w_c_sc_int_en_da_chg,
        w_c_sc_int_en_crr, w_c_sc_int_en_ho_ce3, w_c_sc_int_en_ho_err, w_c_sc_int_en_ho_prim,
        w_c_sc_int_en_ho_rem}),
      .i_cfg_sc_frc      ({
        w_c_sc_frc_da_err, w_c_sc_frc_ccc_nak, w_c_sc_frc_ccc_mod, w_c_sc_frc_rst_act, w_c_sc_frc_acc_err,
        w_c_sc_frc_acc_ok, w_c_sc_frc_acc_nak, w_c_sc_frc_da_chg, w_c_sc_frc_crr, w_c_sc_frc_ho_ce3,
        w_c_sc_frc_ho_err, w_c_sc_frc_ho_prim, w_c_sc_frc_ho_rem}),
      .o_we_sc_int       (w_c_we_sc_int),
      .i_cfg_tgt_irq_raw ({
        w_c_t_irq_raw_crc, w_c_t_irq_raw_par, w_c_t_irq_raw_unf, w_c_t_irq_raw_ovf, w_c_t_irq_raw_crst,
        w_c_t_irq_raw_prst, w_c_t_irq_raw_ccc, w_c_t_irq_raw_group, w_c_t_irq_raw_addr, w_c_t_irq_raw_hj,
        w_c_t_irq_raw_req, w_c_t_irq_raw_msg, w_c_t_irq_raw_txthr, w_c_t_irq_raw_rxthr}),
      .i_cfg_tgt_irq_en  ({
        w_c_t_irq_en_crc, w_c_t_irq_en_par, w_c_t_irq_en_unf, w_c_t_irq_en_ovf, w_c_t_irq_en_crst,
        w_c_t_irq_en_prst, w_c_t_irq_en_ccc, w_c_t_irq_en_group, w_c_t_irq_en_addr, w_c_t_irq_en_hj,
        w_c_t_irq_en_req, w_c_t_irq_en_msg, w_c_t_irq_en_txthr, w_c_t_irq_en_rxthr}),
      .i_cfg_tgt_irq_inj ({
        w_c_t_irq_inj_crc, w_c_t_irq_inj_par, w_c_t_irq_inj_unf, w_c_t_irq_inj_ovf, w_c_t_irq_inj_crst,
        w_c_t_irq_inj_prst, w_c_t_irq_inj_ccc, w_c_t_irq_inj_group, w_c_t_irq_inj_addr, w_c_t_irq_inj_hj,
        w_c_t_irq_inj_req, w_c_t_irq_inj_msg, w_c_t_irq_inj_txthr, w_c_t_irq_inj_rxthr}),
      .o_we_tgt_irq_raw  (w_c_we_tgt_irq_raw),
      .o_sts_tgt_irq     (w_c_sts_tgt_irq),
      .o_sts_dbg_que     (w_c_sts_dbg_que),
      .o_sts_dbg_buf     (w_c_sts_dbg_buf),
      .o_sts_tgt_lvl     (w_c_sts_tgt_lvl),
      .i_cfg_ver_sel     (w_c_config_ver_sel),
      .o_ver_eff         (w_c_ver_eff),
      .i_cfg_tgt_ddr_en  (w_c_t_ctrl_ddr_en),
      .i_cfg_tgt_bt_en   (w_c_t_ctrl_bt_en),
      .o_tgt_ddr_en      (w_c_tgt_ddr_en),
      .o_tgt_bt_en       (w_c_tgt_bt_en),
      .i_cfg_dat_i2c     (w_c_dat_i2c),
      .i_cfg_dat_retry   (w_c_dat_retry),
      .i_cfg_dat_da_par  (w_c_dat_da_par),
      .i_cfg_dat_da      (w_c_dat_da),
      .i_cfg_dat_crr_rej (w_c_dat_crr_rej),
      .i_cfg_dat_ibi_rej (w_c_dat_ibi_rej),
      .i_cfg_dat_ibi_pl  (w_c_dat_ibi_pl),
      .i_cfg_dat_sa      (w_c_dat_sa),
      .o_sts_dct_ph      (w_c_sts_dct_ph),
      .o_sts_dct_pl      (w_c_sts_dct_pl),
      .o_sts_dct_bcr     (w_c_sts_dct_bcr),
      .o_sts_dct_dcr     (w_c_sts_dct_dcr),
      .o_sts_dct_da      (w_c_sts_dct_da),
      .i_cfg_tbl_idx     (w_c_dct_ofs_tbl_idx),
      .o_we_tbl_idx      (w_c_we_tbl_idx),
      .o_ld_tbl_idx      (w_c_ld_tbl_idx),
      .i_cfg_bt_tid      (w_c_bt_ctrl_tid),
      .i_cfg_bt_addr     (w_c_bt_ctrl_addr),
      .i_cfg_bt_rate     (w_c_bt_ctrl_rate),
      .i_cfg_bt_opt      ({
        w_c_bt_ctrl_old_frm, w_c_bt_ctrl_dly_off, w_c_bt_ctrl_crc32, w_c_bt_ctrl_rnw, w_c_bt_ctrl_keep}),
      .i_cfg_bt_bytes    ({w_c_bt_cmd_byte3, w_c_bt_cmd_byte2, w_c_bt_cmd_byte1, w_c_bt_cmd_byte0}),
      .i_cfg_bt_len      (w_c_bt_len_len),
      .i_cfg_bt_start    (w_c_bt_ctrl_start),
      .i_cfg_bt_abort    (w_c_bt_ctrl_abort),
      .o_clr_bt_start    (w_c_clr_bt_start),
      .o_clr_bt_abort    (w_c_clr_bt_abort),
      .o_sts_bt          (w_c_sts_bt),
      .o_cmd_valid       (w_c_cmd_valid),
      .o_cmd_data        (w_c_cmd_data),
      .i_cmd_ready       (w_c_cmd_ready),
      .o_tx_valid        (w_c_tx_valid),
      .o_tx_data         (w_c_tx_data),
      .i_tx_ready        (w_c_tx_ready),
      .o_tx_level        (w_c_tx_level),
      .o_tx_start_lvl    (w_c_tx_start_lvl),
      .i_rx_valid        (w_c_rx_valid),
      .i_rx_data         (w_c_rx_data),
      .o_rx_ready        (w_c_rx_ready),
      .o_rx_free         (w_c_rx_free),
      .o_rx_start_lvl    (w_c_rx_start_lvl),
      .i_resp_valid      (w_c_resp_valid),
      .i_resp_data       (w_c_resp_data),
      .o_resp_full       (w_c_resp_full),
      .i_ibi_valid       (w_c_ibi_valid),
      .i_ibi_data        (w_c_ibi_data),
      .o_ibi_full        (w_c_ibi_full),
      .o_ibi_dat_full    (w_c_ibi_dat_full),
      .o_bus_en          (w_c_bus_en),
      .o_soft_rst        (w_c_soft_rst),
      .i_ctrl_busy       (w_c_ctrl_busy),
      .i_dev_search      (w_c_dev_search),
      .i_dev_idx         (w_c_dev_idx),
      .i_dev_addr        (w_c_dev_addr),
      .o_dev_entry       (w_c_dev_entry),
      .i_daa_valid       (w_c_daa_valid),
      .i_daa_data        (w_c_daa_data),
      .i_cmd_event       (w_c_cmd_event),
      .i_sc_event_ctrl   (w_c_sc_event_ctrl),
      .i_sc_event_tgt    (w_d_sc_event_tgt),
      .i_tgt_max_we      (w_d_csr_max_we),
      .i_tgt_max         ({w_d_csr_mrl, w_d_csr_mwl}),
      .i_own_addr_we     (w_d_csr_hc_addr_we),
      .i_own_addr        (w_d_csr_hc_addr),
      .o_we_tgt_max      (w_c_we_tgt_max),
      .o_ld_tgt_max      (w_c_ld_tgt_max),
      .o_we_hc_addr      (w_c_we_hc_addr),
      .o_ld_hc_addr      (w_c_ld_hc_addr),
      .o_we_acr_op       (w_c_we_acr_op),
      .o_bt_start        (w_c_bt_start),
      .o_bt_cmd          (w_c_bt_cmd),
      .i_bt_result       (w_c_bt_result),
      .o_tgt_tx_valid    (w_c_tgt_tx_valid),
      .o_tgt_tx_data     (w_c_tgt_tx_data),
      .i_tgt_tx_ready    (w_d_tgt_tx_ready),
      .i_tgt_rx_valid    (w_d_tgt_rx_valid),
      .i_tgt_rx_data     (w_d_tgt_rx_data),
      .o_tgt_rx_ready    (w_c_tgt_rx_ready),
      .o_tgt_arm         (w_c_tgt_arm),
      .i_tgt_event       (w_d_tgt_event),
      .i_tgt_msg         (w_d_tgt_msg),
      .o_dma_tx_req      (w_c_dma_tx_req),
      .i_dma_tx_ack      (w_d_dma_tx_ack),
      .o_dma_rx_req      (w_c_dma_rx_req),
      .i_dma_rx_ack      (w_d_dma_rx_ack),
      .o_dma_tgt_tx_req  (w_c_dma_tgt_tx_req),
      .i_dma_tgt_tx_ack  (w_d_dma_tgt_tx_ack),
      .o_dma_tgt_rx_req  (w_c_dma_tgt_rx_req),
      .i_dma_tgt_rx_ack  (w_d_dma_tgt_rx_ack),
      .o_int_hci         (w_c_int_hci),
      .o_int_tgt         (w_c_int_tgt),
      .i_mem_word        (reg_mem_word[1]),
      .o_mem_ctl         (w_c_mem_ctl),
      .o_mem_word        (w_c_mem_word),
      .i_inj_ecc         (9'h0),
      .o_inj_ecc_use     (w_c_inj_ecc_use),
      .o_ecc_event       (w_c_ecc_event),
      .o_que_event       (w_c_que_event)
    );

    // Controller role
    m_i3c_ctrl_cmd #(
      .PARA_EN_CTRL    (PARA_EN_CTRL),
      .PARA_EN_HANDOFF (PARA_EN_HANDOFF),
      .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
      .PARA_EN_HDR_BT  (PARA_EN_HDR_BT),
      .PARA_DEV_NUM    (PARA_DEV_NUM)
    ) u_ctrl_cmd_copy (
      .i_clk_core        (i_clk_core),
      .i_rst_n_core      (i_rst_n_copy),
      .i_soft_rst        (w_c_soft_rst),
      .i_cmd_valid       (w_c_cmd_valid),
      .i_cmd_data        (w_c_cmd_data),
      .o_cmd_ready       (w_c_cmd_ready),
      .o_dev_search      (w_c_dev_search),
      .o_dev_idx         (w_c_dev_idx),
      .o_dev_addr        (w_c_dev_addr),
      .i_dev_entry       (w_c_dev_entry),
      .o_daa_valid       (w_c_daa_valid),
      .o_daa_data        (w_c_daa_data),
      .i_tx_valid        (w_c_tx_valid),
      .i_tx_data         (w_c_tx_data),
      .o_tx_ready        (w_c_tx_ready),
      .i_tx_level        (w_c_tx_level),
      .i_tx_start_lvl    (w_c_tx_start_lvl),
      .o_rx_valid        (w_c_rx_valid),
      .o_rx_data         (w_c_rx_data),
      .i_rx_ready        (w_c_rx_ready),
      .i_rx_free         (w_c_rx_free),
      .i_rx_start_lvl    (w_c_rx_start_lvl),
      .o_resp_valid      (w_c_resp_valid),
      .o_resp_data       (w_c_resp_data),
      .i_resp_full       (w_c_resp_full),
      .o_ibi_valid       (w_c_ibi_valid),
      .o_ibi_data        (w_c_ibi_data),
      .i_ibi_full        (w_c_ibi_full),
      .i_ibi_dat_full    (w_c_ibi_dat_full),
      .i_ibi_clr         (w_c_hc_rst_ibi),
      .i_bt_start        (w_c_bt_start),
      .i_bt_cmd          (w_c_bt_cmd),
      .i_sfty_stop       (w_d_sfty_stop),
      .o_bt_result       (w_c_bt_result),
      .i_bus_en          (w_c_bus_en),
      .i_ver_eff         (w_c_ver_eff),
      .o_ctrl_busy       (w_c_ctrl_busy),
      .o_cmd_event       (w_c_cmd_event),
      .o_sc_event        (w_c_sc_event_ctrl),
      .o_bit_valid       (w_c_bit_valid),
      .o_bit_op          (w_c_bit_op),
      .o_bit_data        (w_c_bit_data),
      .o_bit_mode        (w_c_bit_mode),
      .o_bit_timing      (w_c_bit_timing),
      .i_bit_ready       (w_c_bit_ready),
      .i_bit_done        (w_c_bit_done),
      .i_bit_rdata       (w_c_bit_rdata),
      .i_bit_arb_lost    (w_c_bit_arb_lost),
      .i_bus_state       (w_c_bus_state),
      .o_role_op         (w_c_role_op),
      .i_role_state      (w_c_role_state),
      .i_role_ce3        (w_c_role_ce3),
      .i_tick            (w_c_tick),
      .o_hdr_start       (w_c_hdr_start),
      .o_hdr_leave       (w_c_hdr_leave),
      .o_hdr_mode        (w_c_hdr_mode),
      .o_hdr_cmd         (w_c_hdr_cmd),
      .o_hdr_len         (w_c_hdr_len),
      .o_hdr_keep        (w_c_hdr_keep),
      .o_hdr_crc32       (w_c_hdr_crc32),
      .o_hdr_dly_off     (w_c_hdr_dly_off),
      .o_hdr_old_frm     (w_c_hdr_old_frm),
      .o_hdr_end_cfg     (w_c_hdr_end_cfg),
      .o_hdr_abort       (w_c_hdr_abort),
      .o_hdr_blk_ok      (w_c_hdr_blk_ok),
      .o_hdr_tx_valid    (w_c_hdr_tx_valid),
      .o_hdr_tx_data     (w_c_hdr_tx_data),
      .i_hdr_tx_ready    (w_c_hdr_tx_ready),
      .i_hdr_rx_valid    (w_c_hdr_rx_valid),
      .i_hdr_rx_data     (w_c_hdr_rx_data),
      .o_hdr_rx_ready    (w_c_hdr_rx_ready),
      .i_hdr_stall       (w_c_hdr_stall),
      .i_hdr_done        (w_c_hdr_done),
      .i_hdr_err         (w_c_hdr_err),
      .i_hdr_kept        (w_c_hdr_kept),
      .i_hdr_cnt         (w_c_hdr_cnt),
      .i_role_take_req   (w_d_role_take_req),
      .o_role_give_req   (w_c_role_give_req),
      .o_role_active     (w_c_role_active),
      .i_cfg_run         (w_c_pio_ctrl_run),
      .i_cfg_hc_abort    (w_c_hc_ctrl_abort),
      .i_cfg_pio_abort   (w_c_pio_ctrl_abort),
      .i_cfg_halt_to     (w_c_hc_ctrl_halt_to),
      .i_cfg_hj_nack     (w_c_hc_ctrl_hj_nack),
      .i_cfg_iba_inc     (w_c_hc_ctrl_iba_inc),
      .i_cfg_halted      (w_c_hc_ctrl_resume),
      .o_we_halted       (w_c_we_halted),
      .i_cfg_ntf         ({w_c_ibi_ntf_ibi_rej, w_c_ibi_ntf_crr_rej, w_c_ibi_ntf_hj_rej}),
      .i_cfg_bus_type    (w_c_config_bus_type),
      .i_cfg_i2c_dev     (w_c_hc_ctrl_i2c_dev),
      .i_cfg_ibi_seg     (w_c_que_thr_ibi_seg),
      .i_cfg_stall_limit (w_c_tm_stall_limit),
      .i_cfg_acr_op      (w_c_sc_ctrl_acr_op),
      .i_cfg_prime       (w_c_sc_ctrl_prime),
      .o_sts_tid         (w_c_sts_tid),
      .o_sts_state       (w_c_sts_state),
      .o_sts_xfer        (w_c_sts_xfer),
      .o_sts_ce2         (w_c_sts_ce2)
    );

    m_i3c_ctrl_bit #(
      .PARA_EN_CTRL    (PARA_EN_CTRL),
      .PARA_EN_HANDOFF (PARA_EN_HANDOFF)
    ) u_ctrl_bit_copy (
      .i_clk_core        (i_clk_core),
      .i_rst_n_core      (i_rst_n_copy),
      .i_soft_rst        (w_c_soft_rst),
      .i_bit_valid       (w_c_bit_valid),
      .i_bit_op          (w_c_bit_op),
      .i_bit_data        (w_c_bit_data),
      .i_bit_mode        (w_c_bit_mode),
      .i_bit_timing      (w_c_bit_timing),
      .o_bit_ready       (w_c_bit_ready),
      .o_bit_done        (w_c_bit_done),
      .o_bit_rdata       (w_c_bit_rdata),
      .o_bit_arb_lost    (w_c_bit_arb_lost),
      .o_bus_state       (w_c_bus_state),
      .i_role_op         (w_c_role_op),
      .o_role_state      (w_c_role_state),
      .o_role_ce3        (w_c_role_ce3),
      .i_pair_valid      (w_c_pair_valid),
      .i_pair_patt       (w_c_pair_patt),
      .i_pair_data       (w_c_pair_data),
      .i_pair_oe         (w_c_pair_oe),
      .i_pair_pu         (w_c_pair_pu),
      .o_pair_ready      (w_c_pair_ready),
      .o_pair_done       (w_c_pair_done),
      .o_pair_rdata      (w_c_pair_rdata),
      .o_ctrl_scl        (w_c_ctrl_scl),
      .o_ctrl_scl_oe     (w_c_ctrl_scl_oe),
      .o_ctrl_sda        (w_c_ctrl_sda),
      .o_ctrl_sda_oe     (w_c_ctrl_sda_oe),
      .o_ctrl_pu_en      (w_c_ctrl_pu_en),
      .o_ctrl_hk_en      (w_c_ctrl_hk_en),
      .o_drv_sel         (w_c_drv_sel),
      .o_role_sel        (w_c_role_sel),
      .i_scl_sync        (w_d_scl_sync),
      .i_sda_sync        (w_d_sda_sync),
      .i_cfg_bus_en      (w_c_bus_en),
      .i_cfg_sc_en       (w_c_sc_ctrl_en),
      .i_cfg_bus_type    (w_c_config_bus_type),
      .i_cfg_slow_hdr    (w_c_config_slow_hdr),
      .i_cfg_fmp_drv     (w_c_pad_ctrl_fmp_drv),
      .i_cfg_idle_pu_off (w_c_pad_ctrl_idle_pu_off),
      .i_cfg_od_high     (w_c_tm_od_high),
      .i_cfg_od_low      (w_c_tm_od_low),
      .i_cfg_pp_high     (w_c_tm_pp_high),
      .i_cfg_pp_low      (w_c_tm_pp_low),
      .i_cfg_sdr1_low    (w_c_tm_sdr12_sdr1_low),
      .i_cfg_sdr2_low    (w_c_tm_sdr12_sdr2_low),
      .i_cfg_sdr3_low    (w_c_tm_sdr34_sdr3_low),
      .i_cfg_sdr4_low    (w_c_tm_sdr34_sdr4_low),
      .i_cfg_fm_high     (w_c_tm_fm_high),
      .i_cfg_fm_low      (w_c_tm_fm_low),
      .i_cfg_fmp_high    (w_c_tm_fmp_high),
      .i_cfg_fmp_low     (w_c_tm_fmp_low),
      .i_cfg_sm_high     (w_c_tm_sm_high),
      .i_cfg_sm_low      (w_c_tm_sm_low),
      .i_cfg_cbp         (w_c_tm_start_cbp),
      .i_cfg_cas         (w_c_tm_start_cas),
      .i_cfg_i2c_hold    (w_c_tm_data_i2c_hold),
      .i_cfg_smp_dly     (w_c_tm_data_smp_dly),
      .i_cfg_pp_hold     (w_c_tm_data_pp_hold),
      .i_cfg_free        (w_c_tm_free_free),
      .i_cfg_tick        (w_c_tm_tick_tick),
      .i_cfg_str_limit   (w_c_tm_str_limit),
      .i_cfg_lock        (w_c_tm_hand_lock),
      .i_cfg_ovl         (w_c_tm_hand_ovl),
      .i_cfg_test_wait   (w_c_tm_test_wait),
      .o_tick            (w_c_tick)
    );

    m_i3c_ctrl_hdr #(
      .PARA_EN_CTRL    (PARA_EN_CTRL),
      .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
      .PARA_EN_HDR_BT  (PARA_EN_HDR_BT)
    ) u_ctrl_hdr_copy (
      .i_clk_core     (i_clk_core),
      .i_rst_n_core   (i_rst_n_copy),
      .i_soft_rst     (w_c_soft_rst),
      .i_hdr_start    (w_c_hdr_start),
      .i_hdr_leave    (w_c_hdr_leave),
      .i_hdr_mode     (w_c_hdr_mode),
      .i_hdr_cmd      (w_c_hdr_cmd),
      .i_hdr_len      (w_c_hdr_len),
      .i_hdr_keep     (w_c_hdr_keep),
      .i_hdr_crc32    (w_c_hdr_crc32),
      .i_hdr_dly_off  (w_c_hdr_dly_off),
      .i_hdr_old_frm  (w_c_hdr_old_frm),
      .i_hdr_end_cfg  (w_c_hdr_end_cfg),
      .i_hdr_abort    (w_c_hdr_abort),
      .i_hdr_blk_ok   (w_c_hdr_blk_ok),
      .i_hdr_tx_valid (w_c_hdr_tx_valid),
      .i_hdr_tx_data  (w_c_hdr_tx_data),
      .o_hdr_tx_ready (w_c_hdr_tx_ready),
      .o_hdr_rx_valid (w_c_hdr_rx_valid),
      .o_hdr_rx_data  (w_c_hdr_rx_data),
      .i_hdr_rx_ready (w_c_hdr_rx_ready),
      .o_hdr_stall    (w_c_hdr_stall),
      .o_hdr_done     (w_c_hdr_done),
      .o_hdr_err      (w_c_hdr_err),
      .o_hdr_kept     (w_c_hdr_kept),
      .o_hdr_cnt      (w_c_hdr_cnt),
      .o_pair_valid   (w_c_pair_valid),
      .o_pair_patt    (w_c_pair_patt),
      .o_pair_data    (w_c_pair_data),
      .o_pair_oe      (w_c_pair_oe),
      .o_pair_pu      (w_c_pair_pu),
      .i_pair_ready   (w_c_pair_ready),
      .i_pair_done    (w_c_pair_done),
      .i_pair_rdata   (w_c_pair_rdata),
      .i_inj_hdr      (w_d_inj_ctrl_hdr)
    );

    // --------------------------------------------------------------------------------------------
    // Second copy of the controller stage of m_i3c_pad (DEC-051). It gets the requests of the
    // second bit engine. Its settings are those of the first copy, two cycles later, because a
    // setting of the second register block may arrive in another cycle.
    // --------------------------------------------------------------------------------------------
    if (PARA_EN_CTRL != 32'd0) begin : gen_pad_ctrl
      // An I2C bus keeps both values at 0, only the enables move
      assign w_p_req_val = {w_c_ctrl_sda & ~reg_p_i2c, w_c_ctrl_scl & ~reg_p_i2c};
      assign w_p_req_oe  = {w_c_ctrl_sda_oe, w_c_ctrl_scl_oe};
    end else begin : gen_no_pad_ctrl
      // No controller role: nothing is requested
      assign w_p_req_val = 2'b00;
      assign w_p_req_oe  = 2'b00;
    end

    // Value flops
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_p_val
      if (!i_rst_n_core) begin
        reg_p_val <= 2'b00;
      end else begin
        reg_p_val[0] <= (w_p_req_oe[0] & (reg_p_oe_dly[0] == reg_p_oe[0])) ? w_p_req_val[0] : reg_p_val[0];
        reg_p_val[1] <= (w_p_req_oe[1] & (reg_p_oe_dly[1] == reg_p_oe[1])) ? w_p_req_val[1] : reg_p_val[1];
      end
    end

    // Enable, pull-up and keeper flops
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_p_oe
      if (!i_rst_n_core) begin
        reg_p_oe_dly  <= 2'b00;
        reg_p_oe      <= 2'b00;
        reg_p_pu_dly1 <= 2'b00;
        reg_p_pu_dly2 <= 2'b00;
        reg_p_pu      <= 2'b00;
        reg_p_hk      <= 2'b00;
      end else begin
        reg_p_oe_dly  <= w_p_req_oe;
        reg_p_oe      <= reg_p_oe_dly;
        reg_p_pu_dly1 <= w_c_ctrl_pu_en;
        reg_p_pu_dly2 <= reg_p_pu_dly1;
        reg_p_pu      <= reg_p_i2c ? w_d_i2c_pu : (w_c_ctrl_pu_en | reg_p_pu_dly1 | reg_p_pu_dly2);
        reg_p_hk      <= w_c_ctrl_hk_en & {~reg_p_i2c & ~w_d_hk_off, ~reg_p_i2c & ~w_d_hk_off};
      end
    end

    // Role select
    assign w_p_role_free = ~(|{w_p_req_oe, reg_p_oe_dly, reg_p_oe, w_d_tgt_oe});

    // The select waits until both engines have released the lines
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_p_role
      if (!i_rst_n_core)
        reg_p_role_sel <= 1'b0;
      else
        reg_p_role_sel <= w_p_role_free ? w_c_role_sel : reg_p_role_sel;
    end

    // Bus state: a START makes the bus busy and a STOP frees it
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_p_line
      if (!i_rst_n_core) begin
        reg_p_scl_last <= 1'b1;
        reg_p_sda_last <= 1'b1;
        reg_p_bus_free <= 1'b1;
      end else begin
        reg_p_scl_last <= w_d_scl_sync;
        reg_p_sda_last <= w_d_sda_sync;
        reg_p_bus_free <= (reg_p_scl_last & w_d_scl_sync & (reg_p_sda_last ^ w_d_sda_sync))
                          ? w_d_sda_sync : reg_p_bus_free;
      end
    end

    // Electrical settings, loaded while the bus is free
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_p_static
      if (!i_rst_n_core) begin
        reg_p_i2c     <= 1'b1;
        reg_p_drv_sel <= 2'd0;
        reg_p_flt_dis <= 1'b0;
      end else if (reg_p_bus_free) begin
        reg_p_i2c     <= (w_d_bus_type == LPARA_BUS_I2C[1:0]);
        reg_p_drv_sel <= w_c_drv_sel;
        reg_p_flt_dis <= (w_d_bus_type != LPARA_BUS_I2C[1:0]) & ~w_d_flt_keep;
      end
    end

    // Mark of a device that was controller of an I3C bus
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_p_was_ctrl
      if (!i_rst_n_core)
        reg_p_was_ctrl <= 1'b0;
      else
        reg_p_was_ctrl <= (reg_p_was_ctrl | reg_p_role_sel) & reg_p_flt_dis;
    end

    // Result of the replayed access
    assign o_rep_wr_en = w_c_reg_wr_en;
    assign o_rep_rd_en = w_c_reg_rd_en;
    assign o_rep_rdata = w_c_apb_prdata;

    // --------------------------------------------------------------------------------------------
    // Compare in 16 groups
    // --------------------------------------------------------------------------------------------
    // The compare starts when both copies have left the reset
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_run
      if (!i_rst_n_core)
        reg_run <= 4'h0;
      else
        reg_run <= {reg_run[2:0], 1'b1};
    end

    // Values of the second copy in the order of the first copy
    assign w_c_lck = {
      w_c_ver_eff, w_c_tgt_ddr_en, w_c_tgt_bt_en, w_c_cmd_valid, w_c_tgt_tx_valid, w_c_tgt_tx_data,
      w_c_tgt_rx_ready, w_c_tgt_arm, w_c_dma_tx_req, w_c_dma_rx_req, w_c_dma_tgt_tx_req,
      w_c_dma_tgt_rx_req, w_c_int_hci, w_c_int_tgt, w_c_ecc_event, w_c_que_event, w_c_ctrl_busy,
      w_c_role_give_req, w_c_role_active, w_c_bit_done, w_c_role_state, w_c_pair_done, w_c_ctrl_scl,
      w_c_ctrl_scl_oe, w_c_ctrl_sda, w_c_ctrl_sda_oe, w_c_ctrl_pu_en, w_c_ctrl_hk_en, w_c_drv_sel,
      w_c_role_sel, w_c_hdr_done, w_c_hdr_err, w_c_mem_ctl, reg_p_val, reg_p_oe, reg_p_pu, reg_p_hk,
      reg_p_drv_sel, reg_p_role_sel, reg_p_i2c, reg_p_flt_dis, reg_p_was_ctrl};

    // Settings of the second copy
    assign w_c_cfg = {
      w_c_config_slow_hdr, w_c_config_bus_type, w_c_config_ver_sel, w_c_pad_ctrl_fmp_drv,
      w_c_pad_ctrl_flt_keep, w_c_pad_ctrl_hk_off, w_c_pad_ctrl_idle_pu_off, w_c_pad_ctrl_i2c_sda_pu,
      w_c_pad_ctrl_i2c_scl_pu, w_c_dma_ctrl_rx_en, w_c_dma_ctrl_tx_en, w_c_irq_raw_ver_err,
      w_c_irq_raw_str_to, w_c_irq_raw_arb_los, w_c_irq_raw_bt_err, w_c_irq_raw_bt_done, w_c_irq_en_ver_err,
      w_c_irq_en_str_to, w_c_irq_en_arb_los, w_c_irq_en_bt_err, w_c_irq_en_bt_done, w_c_irq_inj_ver_err,
      w_c_irq_inj_str_to, w_c_irq_inj_arb_los, w_c_irq_inj_bt_err, w_c_irq_inj_bt_done, w_c_tm_od_high,
      w_c_tm_od_low, w_c_tm_pp_high, w_c_tm_pp_low, w_c_tm_sdr12_sdr2_low, w_c_tm_sdr12_sdr1_low,
      w_c_tm_sdr34_sdr4_low, w_c_tm_sdr34_sdr3_low, w_c_tm_fm_high, w_c_tm_fm_low, w_c_tm_fmp_high,
      w_c_tm_fmp_low, w_c_tm_sm_high, w_c_tm_sm_low, w_c_tm_start_cbp, w_c_tm_start_cas,
      w_c_tm_data_i2c_hold, w_c_tm_data_smp_dly, w_c_tm_data_pp_hold, w_c_tm_free_aval, w_c_tm_free_free,
      w_c_tm_idle_idle, w_c_tm_str_limit, w_c_tm_hand_lock, w_c_tm_hand_ovl, w_c_tm_test_wait,
      w_c_tm_tick_tick, w_c_tm_stall_limit, w_c_bt_ctrl_tid, w_c_bt_ctrl_addr, w_c_bt_ctrl_rate,
      w_c_bt_ctrl_old_frm, w_c_bt_ctrl_dly_off, w_c_bt_ctrl_crc32, w_c_bt_ctrl_rnw, w_c_bt_ctrl_keep,
      w_c_bt_ctrl_abort, w_c_bt_ctrl_start, w_c_bt_cmd_byte3, w_c_bt_cmd_byte2, w_c_bt_cmd_byte1,
      w_c_bt_cmd_byte0, w_c_bt_len_len, w_c_sfty_ctrl_wdg, w_c_sfty_ctrl_lock, w_c_sfty_en_mech,
      w_c_sfty_sts_unf, w_c_sfty_sts_cor, w_c_sfty_sts_ovf, w_c_sfty_sts_wdg, w_c_sfty_sts_pad,
      w_c_sfty_sts_chk, w_c_sfty_sts_tlk, w_c_sfty_sts_lck, w_c_sfty_sts_ecc, w_c_sfty_sts_csr,
      w_c_sfty_sts_apb, w_c_sfty_inj_key, w_c_sfty_inj_arm, w_c_sfty_inj_two, w_c_sfty_inj_grp,
      w_c_sfty_inj_sel, w_c_hc_ctrl_bus_en, w_c_hc_ctrl_resume, w_c_hc_ctrl_abort, w_c_hc_ctrl_halt_to,
      w_c_hc_ctrl_hj_nack, w_c_hc_ctrl_i2c_dev, w_c_hc_ctrl_iba_inc, w_c_hc_addr_valid, w_c_hc_addr_addr,
      w_c_hc_rst_ibi, w_c_hc_rst_rx, w_c_hc_rst_tx, w_c_hc_rst_resp, w_c_hc_rst_cmd, w_c_hc_rst_soft,
      w_c_hci_sts_seq_to, w_c_hci_sts_seq_stl, w_c_hci_sts_seq_can, w_c_hci_sts_int_err,
      w_c_hci_sts_en_seq_to, w_c_hci_sts_en_seq_stl, w_c_hci_sts_en_seq_can, w_c_hci_sts_en_int_err,
      w_c_hci_sig_en_seq_to, w_c_hci_sig_en_seq_stl, w_c_hci_sig_en_seq_can, w_c_hci_sig_en_int_err,
      w_c_hci_frc_seq_to, w_c_hci_frc_seq_stl, w_c_hci_frc_seq_can, w_c_hci_frc_int_err,
      w_c_dct_ofs_tbl_idx, w_c_ibi_ntf_ibi_rej, w_c_ibi_ntf_crr_rej, w_c_ibi_ntf_hj_rej, w_c_cmd_port_data,
      w_c_data_port_data, w_c_que_thr_ibi_sts, w_c_que_thr_ibi_seg, w_c_que_thr_resp, w_c_que_thr_cmd,
      w_c_buf_thr_rx_start, w_c_buf_thr_tx_start, w_c_buf_thr_rx, w_c_buf_thr_tx, w_c_pio_sts_xfr_err,
      w_c_pio_sts_xfr_abt, w_c_pio_sts_en_xfr_err, w_c_pio_sts_en_xfr_abt, w_c_pio_sts_en_resp,
      w_c_pio_sts_en_cmd, w_c_pio_sts_en_ibi, w_c_pio_sts_en_rx, w_c_pio_sts_en_tx, w_c_pio_sig_en_xfr_err,
      w_c_pio_sig_en_xfr_abt, w_c_pio_sig_en_resp, w_c_pio_sig_en_cmd, w_c_pio_sig_en_ibi,
      w_c_pio_sig_en_rx, w_c_pio_sig_en_tx, w_c_pio_frc_xfr_err, w_c_pio_frc_xfr_abt, w_c_pio_frc_resp,
      w_c_pio_frc_cmd, w_c_pio_frc_ibi, w_c_pio_frc_rx, w_c_pio_frc_tx, w_c_pio_ctrl_abort,
      w_c_pio_ctrl_run, w_c_pio_ctrl_en, w_c_dat_i2c, w_c_dat_retry, w_c_dat_da_par, w_c_dat_da,
      w_c_dat_crr_rej, w_c_dat_ibi_rej, w_c_dat_ibi_pl, w_c_dat_sa, w_c_t_ctrl_rx_rst, w_c_t_ctrl_tx_rst,
      w_c_t_ctrl_rx_dma, w_c_t_ctrl_tx_dma, w_c_t_ctrl_nack_all, w_c_t_ctrl_sts_max, w_c_t_ctrl_hj_en,
      w_c_t_ctrl_bt_en, w_c_t_ctrl_ddr_en, w_c_t_ctrl_i2c_en, w_c_t_ctrl_en, w_c_t_max_mrl, w_c_t_max_mwl,
      w_c_t_speed_ibi_len, w_c_t_speed_turn, w_c_t_speed_rd_max, w_c_t_speed_wr_max, w_c_t_gsts_vendor,
      w_c_t_gsts_act_mode, w_c_t_gsts_pend, w_c_t_rst_per_req, w_c_t_rst_chip_time, w_c_t_rst_per_time,
      w_c_t_addr_vt_en, w_c_t_addr_sa_vld, w_c_t_addr_sa, w_c_t_char_bcr, w_c_t_char_dcr, w_c_t_pidh_pid,
      w_c_t_pidl_pid, w_c_t_req_mdb, w_c_t_req_plen, w_c_t_req_vt, w_c_t_req_type, w_c_t_req_cancel,
      w_c_t_req_start, w_c_t_req_dat_data, w_c_t_tx_msg_vt, w_c_t_tx_msg_len, w_c_t_tx_port_data,
      w_c_t_thr_rx, w_c_t_thr_tx, w_c_t_irq_raw_crc, w_c_t_irq_raw_par, w_c_t_irq_raw_unf,
      w_c_t_irq_raw_ovf, w_c_t_irq_raw_crst, w_c_t_irq_raw_prst, w_c_t_irq_raw_ccc, w_c_t_irq_raw_group,
      w_c_t_irq_raw_addr, w_c_t_irq_raw_hj, w_c_t_irq_raw_req, w_c_t_irq_raw_msg, w_c_t_irq_raw_txthr,
      w_c_t_irq_raw_rxthr, w_c_t_irq_en_crc, w_c_t_irq_en_par, w_c_t_irq_en_unf, w_c_t_irq_en_ovf,
      w_c_t_irq_en_crst, w_c_t_irq_en_prst, w_c_t_irq_en_ccc, w_c_t_irq_en_group, w_c_t_irq_en_addr,
      w_c_t_irq_en_hj, w_c_t_irq_en_req, w_c_t_irq_en_msg, w_c_t_irq_en_txthr, w_c_t_irq_en_rxthr,
      w_c_t_irq_inj_crc, w_c_t_irq_inj_par, w_c_t_irq_inj_unf, w_c_t_irq_inj_ovf, w_c_t_irq_inj_crst,
      w_c_t_irq_inj_prst, w_c_t_irq_inj_ccc, w_c_t_irq_inj_group, w_c_t_irq_inj_addr, w_c_t_irq_inj_hj,
      w_c_t_irq_inj_req, w_c_t_irq_inj_msg, w_c_t_irq_inj_txthr, w_c_t_irq_inj_rxthr, w_c_sc_ctrl_en,
      w_c_sc_ctrl_rst_chip, w_c_sc_ctrl_daa_ent, w_c_sc_ctrl_daa_dasa, w_c_sc_ctrl_daa_aasa,
      w_c_sc_ctrl_xact_en, w_c_sc_ctrl_crr_send, w_c_sc_ctrl_slept, w_c_sc_ctrl_prime, w_c_sc_ctrl_acr_op,
      w_c_sc_ctrl_dly_nak, w_c_sc_ctrl_rx_nak, w_c_sc_addr_sa_vld, w_c_sc_addr_sa, w_c_sc_char_bcr_var,
      w_c_sc_char_dcr, w_c_sc_char_pid_hi, w_c_sc_pid_pid, w_c_sc_int_da_err, w_c_sc_int_ccc_nak,
      w_c_sc_int_ccc_mod, w_c_sc_int_rst_act, w_c_sc_int_acc_err, w_c_sc_int_acc_ok, w_c_sc_int_acc_nak,
      w_c_sc_int_da_chg, w_c_sc_int_crr, w_c_sc_int_ho_ce3, w_c_sc_int_ho_err, w_c_sc_int_ho_prim,
      w_c_sc_int_ho_rem, w_c_sc_int_en_da_err, w_c_sc_int_en_ccc_nak, w_c_sc_int_en_ccc_mod,
      w_c_sc_int_en_rst_act, w_c_sc_int_en_acc_err, w_c_sc_int_en_acc_ok, w_c_sc_int_en_acc_nak,
      w_c_sc_int_en_da_chg, w_c_sc_int_en_crr, w_c_sc_int_en_ho_ce3, w_c_sc_int_en_ho_err,
      w_c_sc_int_en_ho_prim, w_c_sc_int_en_ho_rem, w_c_sc_frc_da_err, w_c_sc_frc_ccc_nak,
      w_c_sc_frc_ccc_mod, w_c_sc_frc_rst_act, w_c_sc_frc_acc_err, w_c_sc_frc_acc_ok, w_c_sc_frc_acc_nak,
      w_c_sc_frc_da_chg, w_c_sc_frc_crr, w_c_sc_frc_ho_ce3, w_c_sc_frc_ho_err, w_c_sc_frc_ho_prim,
      w_c_sc_frc_ho_rem, w_c_sc_gcap_byte2, w_c_sc_gcap_byte1, w_c_sc_rsta_clr_da, w_c_sc_rsta_chip_time,
      w_c_sc_rsta_per_time};

    // Differences; the unused end of the last group is 0
    assign w_dif_lck = LPARA_LCK_VW'(reg_lck[1] ^ w_c_lck);
    assign w_dif_cfg = LPARA_CFG_VW'(i_cfg ^ w_c_cfg);

    for (genvar g = 0; g < LPARA_GRP_NUM; g++) begin : gen_grp
      logic [LPARA_HOLD_W-1:0] reg_hold;

      // Group of the test error
      assign w_inj_sel[g] = (i_inj_grp == g[3:0]);

      // One result for each group. A difference of the settings counts when it lasts 32 cycles,
      // because the second copy gets each new value two cycles later.
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_grp
        if (!i_rst_n_core) begin
          reg_dif_lck[g]  <= 1'b0;
          reg_dif_cfg[g]  <= 1'b0;
          reg_hold        <= '0;
          reg_hold_end[g] <= 1'b0;
        end else begin
          reg_dif_lck[g]  <= reg_run[3] & (|{w_dif_lck[g*LPARA_LCK_GW +: LPARA_LCK_GW], i_inj_lck & w_inj_sel[g]});
          reg_dif_cfg[g]  <= reg_run[3] & (|{w_dif_cfg[g*LPARA_CFG_GW +: LPARA_CFG_GW], i_inj_csr & w_inj_sel[g]});
          reg_hold        <= reg_dif_cfg[g] ? (reg_hold + {{(LPARA_HOLD_W-1){1'b0}}, ~(&reg_hold)}) : '0;
          reg_hold_end[g] <= reg_dif_cfg[g] & (&reg_hold);
        end
      end
    end

    // Errors
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err
      if (!i_rst_n_core) begin
        reg_err_csr <= 1'b0;
        reg_err_lck <= 1'b0;
      end else begin
        reg_err_csr <= |reg_hold_end;
        reg_err_lck <= |reg_dif_lck;
      end
    end

    // Port outputs
    assign o_err_csr = reg_err_csr;
    assign o_err_lck = reg_err_lck;

    // Outputs of the second copy that nothing uses
    assign w_unused_copy = &{1'b0,
      w_c_apb_pready, w_c_apb_pslverr, w_c_mem_word, w_c_inj_ecc_use, w_c_sts_tgt_msg, w_d_csr_da,
      w_d_csr_da_vld, w_d_csr_grp, w_d_csr_grp_vld};

    if (PARA_ASIL_TARGET == LPARA_FULL) begin : gen_tgt
      // Signals of the second target core
      logic [2:0]                          w_d_rx_wsync;
      logic [2:0]                          w_d_tx_rsync;
      logic [11:0]                         w_d_evt_sync;
      logic [1:0]                          w_d_mode_sync;
      logic                                w_d_busy_sync;
      logic [1:0]                          w_d_val_sync;
      logic                                w_d_live_ack_sync;
      logic [3:0][7:0]                     w_s_dyn_addr;
      logic [15:0][7:0]                    w_s_grp_addr;
      logic                                w_s_ccc_ibi_on;
      logic                                w_s_ccc_crr_on;
      logic                                w_s_ccc_hj_on;
      logic [1:0]                          w_s_ccc_act_sts;
      logic [3:0]                          w_s_ccc_rst_act;
      logic                                w_s_ccc_escal;
      logic [15:0]                         w_s_ccc_mrl;
      logic [15:0]                         w_s_ccc_mwl;
      logic                                w_s_ccc_acc_nak;
      logic [11:0]                         w_s_rx_entry;

      // Outputs of the second target core
      logic                                w_c_tgt_tx_ready;
      logic                                w_c_tgt_rx_valid;
      logic [31:0]                         w_c_tgt_rx_data;
      logic [11:0]                         w_c_tgt_event;
      logic [63:0]                         w_c_tgt_msg;
      logic                                w_c_role_take_req;
      logic [1:0]                          w_c_rx_rptr;
      logic [3:0][8:0]                     w_c_tx_mem;
      logic [2:0]                          w_c_tx_base;
      logic [2:0]                          w_c_tx_wgray;
      logic [1:0]                          w_c_tx_vt;
      logic [15:0]                         w_c_tx_len;
      logic                                w_c_tgt_en;
      logic                                w_c_tgt_clr;
      logic                                w_c_start_toggle;
      logic                                w_c_req_pend;
      logic [1:0]                          w_c_req_type;
      logic [1:0]                          w_c_req_vt;
      logic                                w_c_req_mdb_en;
      logic [7:0]                          w_c_req_mdb;
      logic [2:0]                          w_c_req_plen;
      logic [31:0]                         w_c_req_data;
      logic                                w_c_daa_ok;
      logic                                w_c_da_pre_toggle;
      logic [6:0]                          w_c_da_pre_addr;
      logic [16:0]                         w_c_live;
      logic                                w_c_live_req;
      logic [3:0]                          w_c_ent_on;
      logic [3:0]                          w_c_ent_sa_vld;
      logic [3:0][6:0]                     w_c_ent_sa;
      logic [3:0][47:0]                    w_c_ent_pid;
      logic [3:0][7:0]                     w_c_ent_bcr;
      logic [3:0][7:0]                     w_c_ent_dcr;
      logic [7:0]                          w_c_ent_per_time;
      logic [7:0]                          w_c_ent_chip_time;
      logic [2:0]                          w_c_ent_gcap1;
      logic [3:0]                          w_c_ent_gcap2;
      logic                                w_c_ent_sc_on;
      logic                                w_c_ent_daa_ent;
      logic                                w_c_ent_daa_dasa;
      logic                                w_c_ent_daa_aasa;
      logic                                w_c_ent_rst_chip;
      logic                                w_c_ent_clr_da;
      logic                                w_c_ent_nack_priv;
      logic [3:0]                          w_c_csr_da_vld;
      logic                                w_c_sc_da_vld;
      logic [3:0][6:0]                     w_c_csr_da;
      logic [15:0]                         w_c_csr_grp_vld;
      logic [15:0][6:0]                    w_c_csr_grp;
      logic [3:0]                          w_c_csr_rst_act;
      logic [1:0]                          w_c_csr_act_sts;
      logic [1:0]                          w_c_csr_hdr_mode;
      logic                                w_c_csr_hj_on;
      logic                                w_c_csr_crr_on;
      logic                                w_c_csr_ibi_on;
      logic                                w_c_csr_act;
      logic                                w_c_csr_busy;
      logic [2:0]                          w_c_csr_req_result;
      logic                                w_c_csr_req_pend;
      logic                                w_c_csr_max_we;
      logic [15:0]                         w_c_csr_mrl;
      logic [15:0]                         w_c_csr_mwl;
      logic                                w_c_csr_per_req_we;
      logic                                w_c_csr_sc_hj_done;
      logic [2:0]                          w_c_csr_sc_crr;
      logic [7:0]                          w_c_csr_sc_action;
      logic                                w_c_csr_dly_nak_we;
      logic                                w_c_csr_rx_nak_we;
      logic                                w_c_csr_hc_addr_we;
      logic [7:0]                          w_c_csr_hc_addr;
      logic [5:0]                          w_c_sc_event_tgt;
      logic                                w_c_ctrl_rst_per_req;
      logic                                w_c_ctrl_rst_chip_req;
      logic                                w_c_tap_rx_pop;
      logic [11:0]                         w_c_tap_rx_entry;
      logic                                w_c_tap_tx_wr;
      logic [8:0]                          w_c_tap_tx_byte;
      logic                                w_c_tap_tx_flush;
      logic [11:0]                         w_c_tap_evt;

      // Delay lines, taken values and compare
      logic [1:0][LPARA_TSY_W-1:0]          reg_tsy;
      logic [1:0][LPARA_CAP_W-1:0]          reg_cap;
      logic [1:0][11:0]                     reg_entry;
      logic [2:0]                           reg_rptr;
      logic                                 w_avail;
      logic [1:0][LPARA_TLK_W-1:0]          reg_tlk;
      logic [LPARA_TLK_W-1:0]               w_c_tlk;
      logic [LPARA_ENT_W-1:0]               w_c_ent;
      logic [LPARA_TLK_VW-1:0]              w_dif_tlk;
      logic [LPARA_ENT_VW-1:0]              w_dif_ent;
      logic [LPARA_GRP_NUM-1:0]             reg_dif_tlk;
      logic [LPARA_GRP_NUM-1:0]             reg_dif_ent;
      logic [LPARA_GRP_NUM-1:0]             reg_ent_end;
      logic                                 reg_err_tlk;
      logic                                 w_unused_tgt;

      // Entries that wait in the receive crossing, from the entries that the first copy has taken
      assign w_avail = ((reg_rptr ^ {1'b0, reg_rptr[2:1]}) != i_rx_wsync);

      // Two cycles of delay. Values of the pin clock are taken only when they are stable: the entry
      // while the crossing holds one, the results of the engines with their event.
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tgt_dly
        if (!i_rst_n_core) begin
          reg_tsy   <= '0;
          reg_cap   <= '0;
          reg_entry <= '0;
          reg_rptr  <= 3'd0;
          reg_tlk   <= '0;
        end else begin
          reg_rptr     <= reg_rptr + {2'b00, i_tap_rx_pop};
          reg_entry[0] <= w_avail ? i_rx_entry : reg_entry[0];
          reg_entry[1] <= reg_entry[0];
          reg_cap[1]   <= reg_cap[0];
          if (|i_tap_evt)
            reg_cap[0] <= {
              i_dyn_addr, i_grp_addr, i_ccc_ibi_on, i_ccc_crr_on, i_ccc_hj_on, i_ccc_act_sts,
              i_ccc_rst_act, i_ccc_escal, i_ccc_mrl, i_ccc_mwl, i_ccc_acc_nak};
          reg_tsy      <= {reg_tsy[0], {
            i_rx_wsync, i_tx_rsync, i_evt_sync, i_mode_sync, i_busy_sync, i_val_sync, i_live_ack_sync}};
          reg_tlk      <= {reg_tlk[0], {
            i_tgt_tx_ready, i_tgt_rx_valid, i_tgt_rx_data, i_tgt_event, i_tgt_msg, i_role_take_req,
            i_rx_rptr, i_tx_mem, i_tx_base, i_tx_wgray, i_tx_vt, i_tx_len, i_tgt_en, i_tgt_clr,
            i_start_toggle, i_req_pend, i_req_type, i_req_vt, i_req_mdb_en, i_req_mdb, i_req_plen,
            i_req_data, i_daa_ok, i_da_pre_toggle, i_da_pre_addr, i_live, i_live_req, i_csr_da_vld,
            i_sc_da_vld, i_csr_da, i_csr_grp_vld, i_csr_grp, i_csr_rst_act, i_csr_act_sts, i_csr_hdr_mode,
            i_csr_hj_on, i_csr_crr_on, i_csr_ibi_on, i_csr_act, i_csr_busy, i_csr_req_result,
            i_csr_req_pend, i_csr_max_we, i_csr_mrl, i_csr_mwl, i_csr_per_req_we, i_csr_sc_hj_done,
            i_csr_sc_crr, i_csr_sc_action, i_csr_dly_nak_we, i_csr_rx_nak_we, i_csr_hc_addr_we,
            i_csr_hc_addr, i_sc_event_tgt, i_ctrl_rst_per_req, i_ctrl_rst_chip_req, i_tap_rx_pop,
            i_tap_tx_wr, i_tap_tx_byte, i_tap_tx_flush, i_tap_evt}};
        end
      end

      // Inputs of the second target core
      assign w_s_rx_entry = reg_entry[1];

      // Synchronized inputs
      assign {
        w_d_rx_wsync, w_d_tx_rsync, w_d_evt_sync, w_d_mode_sync, w_d_busy_sync, w_d_val_sync,
        w_d_live_ack_sync} = reg_tsy[1];

      // Taken values of the target engines
      assign {
        w_s_dyn_addr, w_s_grp_addr, w_s_ccc_ibi_on, w_s_ccc_crr_on, w_s_ccc_hj_on, w_s_ccc_act_sts,
        w_s_ccc_rst_act, w_s_ccc_escal, w_s_ccc_mrl, w_s_ccc_mwl, w_s_ccc_acc_nak} = reg_cap[1];

      // Target core
      m_i3c_tgt_core #(
        .PARA_EN_TGT      (PARA_EN_TGT),
        .PARA_EN_HOT_JOIN (PARA_EN_HOT_JOIN),
        .PARA_EN_HANDOFF  (PARA_EN_HANDOFF),
        .PARA_VTGT_NUM    (PARA_VTGT_NUM),
        .PARA_GRP_NUM     (PARA_GRP_NUM)
      ) u_tgt_core_copy (
        .i_clk_core          (i_clk_core),
        .i_rst_n_core        (i_rst_n_copy),
        .i_tgt_tx_valid      (w_c_tgt_tx_valid),
        .i_tgt_tx_data       (w_c_tgt_tx_data),
        .o_tgt_tx_ready      (w_c_tgt_tx_ready),
        .o_tgt_rx_valid      (w_c_tgt_rx_valid),
        .o_tgt_rx_data       (w_c_tgt_rx_data),
        .i_tgt_rx_ready      (w_c_tgt_rx_ready),
        .i_tgt_arm           (w_c_tgt_arm),
        .o_tgt_event         (w_c_tgt_event),
        .o_tgt_msg           (w_c_tgt_msg),
        .o_role_take_req     (w_c_role_take_req),
        .i_role_give_req     (w_c_role_give_req),
        .i_role_active       (w_c_role_active),
        .o_rx_rptr           (w_c_rx_rptr),
        .i_rx_entry          (w_s_rx_entry),
        .i_rx_wsync          (w_d_rx_wsync),
        .o_tx_mem            (w_c_tx_mem),
        .o_tx_base           (w_c_tx_base),
        .o_tx_wgray          (w_c_tx_wgray),
        .i_tx_rsync          (w_d_tx_rsync),
        .o_tx_vt             (w_c_tx_vt),
        .o_tx_len            (w_c_tx_len),
        .i_evt_sync          (w_d_evt_sync),
        .i_mode_sync         (w_d_mode_sync),
        .i_busy_sync         (w_d_busy_sync),
        .i_val_sync          (w_d_val_sync),
        .i_dyn_addr          (w_s_dyn_addr),
        .i_grp_addr          (w_s_grp_addr),
        .i_ccc_ibi_on        (w_s_ccc_ibi_on),
        .i_ccc_crr_on        (w_s_ccc_crr_on),
        .i_ccc_hj_on         (w_s_ccc_hj_on),
        .i_ccc_act_sts       (w_s_ccc_act_sts),
        .i_ccc_rst_act       (w_s_ccc_rst_act),
        .i_ccc_escal         (w_s_ccc_escal),
        .i_ccc_mrl           (w_s_ccc_mrl),
        .i_ccc_mwl           (w_s_ccc_mwl),
        .i_ccc_acc_nak       (w_s_ccc_acc_nak),
        .o_tgt_en            (w_c_tgt_en),
        .o_tgt_clr           (w_c_tgt_clr),
        .o_start_toggle      (w_c_start_toggle),
        .o_req_pend          (w_c_req_pend),
        .o_req_type          (w_c_req_type),
        .o_req_vt            (w_c_req_vt),
        .o_req_mdb_en        (w_c_req_mdb_en),
        .o_req_mdb           (w_c_req_mdb),
        .o_req_plen          (w_c_req_plen),
        .o_req_data          (w_c_req_data),
        .o_daa_ok            (w_c_daa_ok),
        .o_da_pre_toggle     (w_c_da_pre_toggle),
        .o_da_pre_addr       (w_c_da_pre_addr),
        .o_live              (w_c_live),
        .o_live_req          (w_c_live_req),
        .i_live_ack_sync     (w_d_live_ack_sync),
        .o_ent_on            (w_c_ent_on),
        .o_ent_sa_vld        (w_c_ent_sa_vld),
        .o_ent_sa            (w_c_ent_sa),
        .o_ent_pid           (w_c_ent_pid),
        .o_ent_bcr           (w_c_ent_bcr),
        .o_ent_dcr           (w_c_ent_dcr),
        .o_ent_per_time      (w_c_ent_per_time),
        .o_ent_chip_time     (w_c_ent_chip_time),
        .o_ent_gcap1         (w_c_ent_gcap1),
        .o_ent_gcap2         (w_c_ent_gcap2),
        .o_ent_sc_on         (w_c_ent_sc_on),
        .o_ent_daa_ent       (w_c_ent_daa_ent),
        .o_ent_daa_dasa      (w_c_ent_daa_dasa),
        .o_ent_daa_aasa      (w_c_ent_daa_aasa),
        .o_ent_rst_chip      (w_c_ent_rst_chip),
        .o_ent_clr_da        (w_c_ent_clr_da),
        .o_ent_nack_priv     (w_c_ent_nack_priv),
        .i_scl_sync          (w_d_scl_sync),
        .i_sda_sync          (w_d_sda_sync),
        .i_cfg_en            (w_c_t_ctrl_en),
        .i_cfg_hj_en         (w_c_t_ctrl_hj_en),
        .i_cfg_nack_all      (w_c_t_ctrl_nack_all),
        .i_cfg_sts_max       (w_c_t_ctrl_sts_max),
        .i_cfg_tx_rst        (w_c_t_ctrl_tx_rst),
        .i_cfg_rx_rst        (w_c_t_ctrl_rx_rst),
        .i_cfg_vendor        (w_c_t_gsts_vendor),
        .i_cfg_act_mode      (w_c_t_gsts_act_mode),
        .i_cfg_pend          (w_c_t_gsts_pend),
        .i_cfg_per_req       (w_c_t_rst_per_req),
        .i_cfg_per_time      (w_c_t_rst_per_time),
        .i_cfg_chip_time     (w_c_t_rst_chip_time),
        .i_cfg_vt_en         (w_c_t_addr_vt_en),
        .i_cfg_sa_vld        (w_c_t_addr_sa_vld),
        .i_cfg_sa            (w_c_t_addr_sa),
        .i_cfg_bcr           (w_c_t_char_bcr),
        .i_cfg_dcr           (w_c_t_char_dcr),
        .i_cfg_pidh          (w_c_t_pidh_pid),
        .i_cfg_pidl          (w_c_t_pidl_pid),
        .i_cfg_req_start     (w_c_t_req_start),
        .i_cfg_req_cancel    (w_c_t_req_cancel),
        .i_cfg_req_type      (w_c_t_req_type),
        .i_cfg_req_vt        (w_c_t_req_vt),
        .i_cfg_req_plen      (w_c_t_req_plen),
        .i_cfg_req_mdb       (w_c_t_req_mdb),
        .i_cfg_req_dat       (w_c_t_req_dat_data),
        .i_cfg_msg_vt        (w_c_t_tx_msg_vt),
        .i_cfg_msg_len       (w_c_t_tx_msg_len),
        .i_cfg_aval          (w_c_tm_free_aval),
        .i_cfg_idle          (w_c_tm_idle_idle),
        .i_cfg_tick          (w_c_tm_tick_tick),
        .i_cfg_sc_en         (w_c_sc_ctrl_en),
        .i_cfg_sc_rst_chip   (w_c_sc_ctrl_rst_chip),
        .i_cfg_sc_daa_ent    (w_c_sc_ctrl_daa_ent),
        .i_cfg_sc_daa_dasa   (w_c_sc_ctrl_daa_dasa),
        .i_cfg_sc_daa_aasa   (w_c_sc_ctrl_daa_aasa),
        .i_cfg_sc_xact_en    (w_c_sc_ctrl_xact_en),
        .i_cfg_sc_crr_send   (w_c_sc_ctrl_crr_send),
        .i_cfg_sc_slept      (w_c_sc_ctrl_slept),
        .i_cfg_sc_acr_op     (w_c_sc_ctrl_acr_op),
        .i_cfg_sc_dly_nak    (w_c_sc_ctrl_dly_nak),
        .i_cfg_sc_rx_nak     (w_c_sc_ctrl_rx_nak),
        .i_cfg_sc_sa_vld     (w_c_sc_addr_sa_vld),
        .i_cfg_sc_sa         (w_c_sc_addr_sa),
        .i_cfg_sc_bcr_var    (w_c_sc_char_bcr_var),
        .i_cfg_sc_dcr        (w_c_sc_char_dcr),
        .i_cfg_sc_pid_hi     (w_c_sc_char_pid_hi),
        .i_cfg_sc_pid        (w_c_sc_pid_pid),
        .i_cfg_sc_gcap1      (w_c_sc_gcap_byte1),
        .i_cfg_sc_gcap2      (w_c_sc_gcap_byte2),
        .i_cfg_sc_clr_da     (w_c_sc_rsta_clr_da),
        .i_cfg_sc_per_time   (w_c_sc_rsta_per_time),
        .i_cfg_sc_chip_time  (w_c_sc_rsta_chip_time),
        .i_cfg_hc_addr       ({w_c_hc_addr_valid, w_c_hc_addr_addr}),
        .o_csr_da_vld        (w_c_csr_da_vld),
        .o_sc_da_vld         (w_c_sc_da_vld),
        .o_csr_da            (w_c_csr_da),
        .o_csr_grp_vld       (w_c_csr_grp_vld),
        .o_csr_grp           (w_c_csr_grp),
        .o_csr_rst_act       (w_c_csr_rst_act),
        .o_csr_act_sts       (w_c_csr_act_sts),
        .o_csr_hdr_mode      (w_c_csr_hdr_mode),
        .o_csr_hj_on         (w_c_csr_hj_on),
        .o_csr_crr_on        (w_c_csr_crr_on),
        .o_csr_ibi_on        (w_c_csr_ibi_on),
        .o_csr_act           (w_c_csr_act),
        .o_csr_busy          (w_c_csr_busy),
        .o_csr_req_result    (w_c_csr_req_result),
        .o_csr_req_pend      (w_c_csr_req_pend),
        .o_csr_max_we        (w_c_csr_max_we),
        .o_csr_mrl           (w_c_csr_mrl),
        .o_csr_mwl           (w_c_csr_mwl),
        .o_csr_per_req_we    (w_c_csr_per_req_we),
        .o_csr_sc_hj_done    (w_c_csr_sc_hj_done),
        .o_csr_sc_crr        (w_c_csr_sc_crr),
        .o_csr_sc_action     (w_c_csr_sc_action),
        .o_csr_dly_nak_we    (w_c_csr_dly_nak_we),
        .o_csr_rx_nak_we     (w_c_csr_rx_nak_we),
        .o_csr_hc_addr_we    (w_c_csr_hc_addr_we),
        .o_csr_hc_addr       (w_c_csr_hc_addr),
        .o_sc_event          (w_c_sc_event_tgt),
        .o_ctrl_rst_per_req  (w_c_ctrl_rst_per_req),
        .o_ctrl_rst_chip_req (w_c_ctrl_rst_chip_req),
        .o_tap_rx_pop        (w_c_tap_rx_pop),
        .o_tap_rx_entry      (w_c_tap_rx_entry),
        .o_tap_tx_wr         (w_c_tap_tx_wr),
        .o_tap_tx_byte       (w_c_tap_tx_byte),
        .o_tap_tx_flush      (w_c_tap_tx_flush),
        .o_tap_evt           (w_c_tap_evt)
      );

      // Values of the second target core in the order of the first one
      assign w_c_tlk = {
        w_c_tgt_tx_ready, w_c_tgt_rx_valid, w_c_tgt_rx_data, w_c_tgt_event, w_c_tgt_msg, w_c_role_take_req,
        w_c_rx_rptr, w_c_tx_mem, w_c_tx_base, w_c_tx_wgray, w_c_tx_vt, w_c_tx_len, w_c_tgt_en, w_c_tgt_clr,
        w_c_start_toggle, w_c_req_pend, w_c_req_type, w_c_req_vt, w_c_req_mdb_en, w_c_req_mdb,
        w_c_req_plen, w_c_req_data, w_c_daa_ok, w_c_da_pre_toggle, w_c_da_pre_addr, w_c_live, w_c_live_req,
        w_c_csr_da_vld, w_c_sc_da_vld, w_c_csr_da, w_c_csr_grp_vld, w_c_csr_grp, w_c_csr_rst_act,
        w_c_csr_act_sts, w_c_csr_hdr_mode, w_c_csr_hj_on, w_c_csr_crr_on, w_c_csr_ibi_on, w_c_csr_act,
        w_c_csr_busy, w_c_csr_req_result, w_c_csr_req_pend, w_c_csr_max_we, w_c_csr_mrl, w_c_csr_mwl,
        w_c_csr_per_req_we, w_c_csr_sc_hj_done, w_c_csr_sc_crr, w_c_csr_sc_action, w_c_csr_dly_nak_we,
        w_c_csr_rx_nak_we, w_c_csr_hc_addr_we, w_c_csr_hc_addr, w_c_sc_event_tgt, w_c_ctrl_rst_per_req,
        w_c_ctrl_rst_chip_req, w_c_tap_rx_pop, w_c_tap_tx_wr, w_c_tap_tx_byte, w_c_tap_tx_flush,
        w_c_tap_evt};

      // Identity of the second target core
      assign w_c_ent = {
        w_c_ent_on, w_c_ent_sa_vld, w_c_ent_sa, w_c_ent_pid, w_c_ent_bcr, w_c_ent_dcr, w_c_ent_per_time,
        w_c_ent_chip_time, w_c_ent_gcap1, w_c_ent_gcap2, w_c_ent_sc_on, w_c_ent_daa_ent, w_c_ent_daa_dasa,
        w_c_ent_daa_aasa, w_c_ent_rst_chip, w_c_ent_clr_da, w_c_ent_nack_priv};

      // Differences; the unused end of the last group is 0
      assign w_dif_tlk = LPARA_TLK_VW'(reg_tlk[1] ^ w_c_tlk);
      assign w_dif_ent = LPARA_ENT_VW'(i_ent ^ w_c_ent);

      for (genvar g = 0; g < LPARA_GRP_NUM; g++) begin : gen_grp
        logic [LPARA_HOLD_W-1:0] reg_hold;

        // The identity follows the settings, so its differences count after 32 cycles too
        always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_grp
          if (!i_rst_n_core) begin
            reg_dif_tlk[g] <= 1'b0;
            reg_dif_ent[g] <= 1'b0;
            reg_hold       <= '0;
            reg_ent_end[g] <= 1'b0;
          end else begin
            reg_dif_tlk[g] <= reg_run[3] & (|{w_dif_tlk[g*LPARA_TLK_GW +: LPARA_TLK_GW], i_inj_tlk & w_inj_sel[g]});
            reg_dif_ent[g] <= reg_run[3] & (|w_dif_ent[g*LPARA_ENT_GW +: LPARA_ENT_GW]);
            reg_hold       <= reg_dif_ent[g] ? (reg_hold + {{(LPARA_HOLD_W-1){1'b0}}, ~(&reg_hold)}) : '0;
            reg_ent_end[g] <= reg_dif_ent[g] & (&reg_hold);
          end
        end
      end

      // Error of the target core
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err_tlk
        if (!i_rst_n_core)
          reg_err_tlk <= 1'b0;
        else
          reg_err_tlk <= (|reg_dif_tlk) | (|reg_ent_end);
      end

      // Port output
      assign o_err_tlk = reg_err_tlk;

      // The entry is an input that the target core only repeats
      assign w_unused_tgt = &{1'b0, w_c_tap_rx_entry};
    end else begin : gen_no_tgt
      logic w_unused_tgt;

      // No second target core
      assign o_err_tlk    = 1'b0;
      assign w_unused_tgt = &{1'b0, i_inj_tlk, i_ent, i_rx_entry,
        i_rx_rptr, i_tx_mem, i_tx_base, i_tx_wgray, i_tx_vt, i_tx_len, i_tgt_en, i_tgt_clr, i_start_toggle,
        i_req_pend, i_req_type, i_req_vt, i_req_mdb_en, i_req_mdb, i_req_plen, i_req_data, i_daa_ok,
        i_da_pre_toggle, i_da_pre_addr, i_live, i_live_req, i_ctrl_rst_per_req, i_ctrl_rst_chip_req,
        i_tap_rx_pop, i_tap_tx_wr, i_tap_tx_byte, i_tap_tx_flush, i_tap_evt, i_rx_wsync, i_tx_rsync,
        i_evt_sync, i_mode_sync, i_busy_sync, i_val_sync, i_live_ack_sync, i_dyn_addr, i_grp_addr,
        i_ccc_ibi_on, i_ccc_crr_on, i_ccc_hj_on, i_ccc_act_sts, i_ccc_rst_act, i_ccc_escal, i_ccc_mrl,
        i_ccc_mwl, i_ccc_acc_nak};
    end
  end else begin : gen_no_dcls
    logic w_unused_in;

    // No second copy
    assign o_rep_wr_en = 1'b0;
    assign o_rep_rd_en = 1'b0;
    assign o_rep_rdata = 32'h0;
    assign o_err_csr   = 1'b0;
    assign o_err_lck   = 1'b0;
    assign o_err_tlk   = 1'b0;

    // Inputs without a function in this build
    assign w_unused_in = &{1'b0,
      i_clk_core, i_rst_n_core, i_rst_n_copy, i_rep_sel, i_rep_wr, i_rep_addr, i_rep_wdata, i_rep_strb,
      i_rep_prot, i_cfg, i_ent, i_mem_word, i_rx_entry, i_inj_csr, i_inj_lck, i_inj_tlk, i_inj_grp,
      i_dma_rx_ack, i_dma_tgt_rx_ack, i_dma_tgt_tx_ack, i_dma_tx_ack, i_pad_drv_sel, i_clr_sfty_inj,
      i_csr_act, i_csr_act_sts, i_csr_busy, i_csr_crr_on, i_csr_da, i_csr_da_vld, i_csr_dly_nak_we,
      i_csr_grp, i_csr_grp_vld, i_csr_hc_addr, i_csr_hc_addr_we, i_csr_hdr_mode, i_csr_hj_on, i_csr_ibi_on,
      i_csr_max_we, i_csr_mrl, i_csr_mwl, i_csr_per_req_we, i_csr_req_pend, i_csr_req_result,
      i_csr_rst_act, i_csr_rx_nak_we, i_csr_sc_action, i_csr_sc_crr, i_csr_sc_hj_done, i_inj_ctrl_hdr,
      i_ld_sfty_en, i_ld_sfty_wdg, i_role_take_req, i_sc_da_vld, i_sc_event_tgt, i_scl_sync, i_sda_sync,
      i_sfty_stop, i_sts_flt_dis, i_sts_scl_oe, i_sts_sda_oe, i_sts_sfty_cap, i_sts_sfty_cnt,
      i_sts_sfty_inj, i_tgt_event, i_tgt_msg, i_tgt_rx_data, i_tgt_rx_valid, i_tgt_tx_ready,
      i_we_sfty_lock, i_we_sfty_sts, i_pad_cfg, i_pad_tap, i_ver_eff, i_tgt_ddr_en, i_tgt_bt_en,
      i_cmd_valid, i_tgt_tx_valid,
      i_tgt_tx_data, i_tgt_rx_ready, i_tgt_arm, i_dma_tx_req, i_dma_rx_req, i_dma_tgt_tx_req,
      i_dma_tgt_rx_req, i_int_hci, i_int_tgt, i_ecc_event, i_que_event, i_ctrl_busy, i_role_give_req,
      i_role_active, i_bit_done, i_role_state, i_pair_done, i_ctrl_scl, i_ctrl_scl_oe, i_ctrl_sda,
      i_ctrl_sda_oe, i_ctrl_pu_en, i_ctrl_hk_en, i_drv_sel, i_role_sel, i_hdr_done, i_hdr_err, i_mem_ctl,
      i_rx_rptr, i_tx_mem, i_tx_base, i_tx_wgray, i_tx_vt, i_tx_len, i_tgt_en, i_tgt_clr, i_start_toggle,
      i_req_pend, i_req_type, i_req_vt, i_req_mdb_en, i_req_mdb, i_req_plen, i_req_data, i_daa_ok,
      i_da_pre_toggle, i_da_pre_addr, i_live, i_live_req, i_ctrl_rst_per_req, i_ctrl_rst_chip_req,
      i_tap_rx_pop, i_tap_tx_wr, i_tap_tx_byte, i_tap_tx_flush, i_tap_evt, i_rx_wsync, i_tx_rsync,
      i_evt_sync, i_mode_sync, i_busy_sync, i_val_sync, i_live_ack_sync, i_dyn_addr, i_grp_addr,
      i_ccc_ibi_on, i_ccc_crr_on, i_ccc_hj_on, i_ccc_act_sts, i_ccc_rst_act, i_ccc_escal, i_ccc_mrl,
      i_ccc_mwl, i_ccc_acc_nak};
  end

endmodule
