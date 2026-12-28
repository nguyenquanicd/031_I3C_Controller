/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Host block of the I3C controller: eight queues with their register ports,
 *                thresholds and DMA requests, interrupt logic, device tables, HDR-BT command
 *                registers and the effective protocol version.
 *                DEC-001: HDR-BT uses dedicated registers. DEC-002: no bus master.
 *                DEC-016: a register write event holds back every hardware load of an rwi field for
 *                one cycle; the load is repeated, so a software write is never lost.
 *                DEC-017: a forced queue level bit stays set until software writes 0 to it.
 */
`timescale 1ns/1ps

module m_i3c_host #(
  // Parameter Description: highest protocol version of the build.
  // Parameter values: 0 = v1.0, 1 = v1.1.1, 2 = v1.2; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_MAX_VER = 32'd2,
  // Parameter Description: controller role present.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_CTRL = 32'd1,
  // Parameter Description: target role present.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: controller role handoff present.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  // Parameter Description: Hot-Join request present; used by the parameter check only.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HOT_JOIN = 32'd1,
  // Parameter Description: HDR-DDR mode present.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: HDR-BT mode present.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  // Parameter Description: group addresses of each target; used by the parameter check only.
  // Parameter values: 0 to 4; default is 2.
  // Parameter unit: address
  parameter logic [31:0] PARA_GRP_NUM = 32'd2,
  // Parameter Description: number of virtual targets; used by the parameter check only.
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: address
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: number of device table entries.
  // Parameter values: 4, 8, 16 or 32; default is 16.
  // Parameter unit: entry
  parameter logic [31:0] PARA_DEV_NUM = 32'd16,
  // Parameter Description: depth of the command queue.
  // Parameter values: 4 to 128, power of two; default is 16.
  // Parameter unit: command
  parameter logic [31:0] PARA_CMD_DEPTH = 32'd16,
  // Parameter Description: depth of the response queue.
  // Parameter values: 4 to 128, power of two; default is 16.
  // Parameter unit: word
  parameter logic [31:0] PARA_RESP_DEPTH = 32'd16,
  // Parameter Description: depth of the in-band interrupt queue.
  // Parameter values: 4 to 128, power of two; default is 16.
  // Parameter unit: word
  parameter logic [31:0] PARA_IBI_DEPTH = 32'd16,
  // Parameter Description: depth of the controller transmit queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: word
  parameter logic [31:0] PARA_TX_DEPTH = 32'd64,
  // Parameter Description: depth of the controller receive queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: word
  parameter logic [31:0] PARA_RX_DEPTH = 32'd64,
  // Parameter Description: depth of the target transmit queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: word
  parameter logic [31:0] PARA_TGT_TX_DEPTH = 32'd64,
  // Parameter Description: depth of the target receive queue.
  // Parameter values: 8 to 256, power of two; default is 64.
  // Parameter unit: word
  parameter logic [31:0] PARA_TGT_RX_DEPTH = 32'd64,
  // Parameter Description: storage type of the queues, 0 = flops, 1 = SRAM macro.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_MEM_TYPE = 32'd0,
  // Parameter Description: 1 stores a code with each queue word and checks it at the read.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ECC = 32'd0,
  // Parameter Description: 1 builds the second copy of the lockstep, without queue memories.
  // Parameter values: 0 or 1, 1 only with PARA_ECC at 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_COPY = 32'd0,
  localparam logic [31:0] LPARA_W_WORD       = 32'd32,
  localparam logic [31:0] LPARA_W_IBI        = 32'd33,
  localparam logic [31:0] LPARA_W_CMD        = 32'd64,
  localparam logic [31:0] LPARA_MSG_DEPTH    = 32'd8,
  localparam logic [31:0] LPARA_THR_RST      = 32'd4,
  localparam logic [31:0] LPARA_QUE_NUM      = 32'd8,
  localparam logic [31:0] LPARA_DEV_MAX      = 32'd32,
  localparam logic [31:0] LPARA_CMD_AW       = $clog2(PARA_CMD_DEPTH),
  localparam logic [31:0] LPARA_RESP_AW      = $clog2(PARA_RESP_DEPTH),
  localparam logic [31:0] LPARA_IBI_AW       = $clog2(PARA_IBI_DEPTH),
  localparam logic [31:0] LPARA_IBI_GROUP    = 32'd1,
  localparam logic [31:0] LPARA_TX_AW        = $clog2(PARA_TX_DEPTH),
  localparam logic [31:0] LPARA_RX_AW        = $clog2(PARA_RX_DEPTH),
  localparam logic [31:0] LPARA_TTX_AW       = $clog2(PARA_TGT_TX_DEPTH),
  localparam logic [31:0] LPARA_TRX_AW       = $clog2(PARA_TGT_RX_DEPTH),
  localparam logic [31:0] LPARA_OFS_HC_CTRL  = 32'h1004,
  localparam logic [31:0] LPARA_OFS_CMD      = 32'h1100,
  localparam logic [31:0] LPARA_OFS_RESP     = 32'h1104,
  localparam logic [31:0] LPARA_OFS_DATA     = 32'h1108,
  localparam logic [31:0] LPARA_OFS_IBI      = 32'h110C,
  localparam logic [31:0] LPARA_OFS_TX_MSG   = 32'h1870,
  localparam logic [31:0] LPARA_OFS_TGT_TX   = 32'h1874,
  localparam logic [31:0] LPARA_OFS_TGT_RX   = 32'h1878,
  localparam logic [31:0] LPARA_OFS_TGT_MSG  = 32'h187C,
  localparam logic [31:0] LPARA_ERR_REFUSED  = 32'h9,
  localparam logic [31:0] LPARA_ERR_NO_SUPP  = 32'hA
) (
  // Clock and reset
  input  wire                           i_clk_core,
  input  wire                           i_rst_n_core,

  // Register events of the register block
  input  wire                           i_reg_wr_en,
  input  wire  [15:0]                   i_reg_wr_addr,
  input  wire                           i_reg_rd_en,
  input  wire  [15:0]                   i_reg_rd_addr,

  // Queue port registers
  input  wire  [31:0]                   i_cfg_cmd_port,
  input  wire  [31:0]                   i_cfg_data_port,
  output logic                          o_we_data_port,
  output logic [31:0]                   o_ld_data_port,
  input  wire  [31:0]                   i_cfg_tgt_tx_port,
  output logic [31:0]                   o_sts_resp_port,
  output logic [31:0]                   o_sts_ibi_port,
  output logic [31:0]                   o_sts_tgt_rx_port,
  output logic [31:0]                   o_sts_tgt_msg,
  output logic [31:0]                   o_sts_tgt_cmd,

  // Enables, queue resets and their hardware loads
  input  wire                           i_cfg_pio_en,
  input  wire                           i_cfg_bus_en,
  output logic                          o_we_bus_en,
  output logic                          o_ld_bus_en,
  input  wire                           i_cfg_tgt_en,
  input  wire  [1:0]                    i_cfg_sc_en,
  input  wire  [5:0]                    i_cfg_hc_rst,
  output logic [5:0]                    o_we_hc_rst,
  input  wire                           i_cfg_tgt_rx_rst,
  input  wire                           i_cfg_tgt_tx_rst,
  output logic                          o_we_tgt_rx_rst,
  output logic                          o_we_tgt_tx_rst,

  // Thresholds and DMA enables
  input  wire  [23:0]                   i_cfg_que_thr,
  input  wire  [11:0]                   i_cfg_buf_thr,
  input  wire  [5:0]                    i_cfg_tgt_thr,
  input  wire  [3:0]                    i_cfg_dma_en,

  // Interrupt registers of the controller side
  input  wire  [4:0]                    i_cfg_irq_raw,
  input  wire  [4:0]                    i_cfg_irq_en,
  input  wire  [4:0]                    i_cfg_irq_inj,
  output logic [4:0]                    o_we_irq_raw,
  output logic [4:0]                    o_sts_irq,
  input  wire  [3:0]                    i_cfg_hci_sts,
  input  wire  [3:0]                    i_cfg_hci_sts_en,
  input  wire  [3:0]                    i_cfg_hci_sig_en,
  input  wire  [3:0]                    i_cfg_hci_frc,
  output logic [3:0]                    o_we_hci_sts,
  input  wire  [1:0]                    i_cfg_pio_sts,
  input  wire  [6:0]                    i_cfg_pio_sts_en,
  input  wire  [6:0]                    i_cfg_pio_sig_en,
  input  wire  [6:0]                    i_cfg_pio_frc,
  output logic [1:0]                    o_we_pio_sts,
  output logic [4:0]                    o_sts_pio_lvl,
  input  wire  [12:0]                   i_cfg_sc_int,
  input  wire  [12:0]                   i_cfg_sc_int_en,
  input  wire  [12:0]                   i_cfg_sc_frc,
  output logic [12:0]                   o_we_sc_int,

  // Interrupt registers of the target side
  input  wire  [13:0]                   i_cfg_tgt_irq_raw,
  input  wire  [13:0]                   i_cfg_tgt_irq_en,
  input  wire  [13:0]                   i_cfg_tgt_irq_inj,
  output logic [13:0]                   o_we_tgt_irq_raw,
  output logic [13:0]                   o_sts_tgt_irq,

  // Fill levels for software
  output logic [28:0]                   o_sts_dbg_que,
  output logic [15:0]                   o_sts_dbg_buf,
  output logic [19:0]                   o_sts_tgt_lvl,

  // Protocol version
  input  wire  [1:0]                    i_cfg_ver_sel,
  output logic [1:0]                    o_ver_eff,
  input  wire                           i_cfg_tgt_ddr_en,
  input  wire                           i_cfg_tgt_bt_en,
  output logic                          o_tgt_ddr_en,
  output logic                          o_tgt_bt_en,

  // Device address table and device characteristics table
  input  wire  [PARA_DEV_NUM-1:0]       i_cfg_dat_i2c,
  input  wire  [PARA_DEV_NUM-1:0][1:0]  i_cfg_dat_retry,
  input  wire  [PARA_DEV_NUM-1:0]       i_cfg_dat_da_par,
  input  wire  [PARA_DEV_NUM-1:0][6:0]  i_cfg_dat_da,
  input  wire  [PARA_DEV_NUM-1:0]       i_cfg_dat_crr_rej,
  input  wire  [PARA_DEV_NUM-1:0]       i_cfg_dat_ibi_rej,
  input  wire  [PARA_DEV_NUM-1:0]       i_cfg_dat_ibi_pl,
  input  wire  [PARA_DEV_NUM-1:0][6:0]  i_cfg_dat_sa,
  output logic [PARA_DEV_NUM-1:0][31:0] o_sts_dct_ph,
  output logic [PARA_DEV_NUM-1:0][15:0] o_sts_dct_pl,
  output logic [PARA_DEV_NUM-1:0][7:0]  o_sts_dct_bcr,
  output logic [PARA_DEV_NUM-1:0][7:0]  o_sts_dct_dcr,
  output logic [PARA_DEV_NUM-1:0][7:0]  o_sts_dct_da,
  input  wire  [4:0]                    i_cfg_tbl_idx,
  output logic                          o_we_tbl_idx,
  output logic [4:0]                    o_ld_tbl_idx,

  // HDR-BT registers
  input  wire  [3:0]                    i_cfg_bt_tid,
  input  wire  [6:0]                    i_cfg_bt_addr,
  input  wire  [2:0]                    i_cfg_bt_rate,
  input  wire  [4:0]                    i_cfg_bt_opt,
  input  wire  [31:0]                   i_cfg_bt_bytes,
  input  wire  [15:0]                   i_cfg_bt_len,
  input  wire                           i_cfg_bt_start,
  input  wire                           i_cfg_bt_abort,
  output logic                          o_clr_bt_start,
  output logic                          o_clr_bt_abort,
  output logic [24:0]                   o_sts_bt,

  // Command engine: queues
  output logic                          o_cmd_valid,
  output logic [63:0]                   o_cmd_data,
  input  wire                           i_cmd_ready,
  output logic                          o_tx_valid,
  output logic [31:0]                   o_tx_data,
  input  wire                           i_tx_ready,
  output logic [8:0]                    o_tx_level,
  output logic [8:0]                    o_tx_start_lvl,
  input  wire                           i_rx_valid,
  input  wire  [31:0]                   i_rx_data,
  output logic                          o_rx_ready,
  output logic [8:0]                    o_rx_free,
  output logic [8:0]                    o_rx_start_lvl,
  input  wire                           i_resp_valid,
  input  wire  [31:0]                   i_resp_data,
  output logic                          o_resp_full,
  input  wire                           i_ibi_valid,
  input  wire  [32:0]                   i_ibi_data,
  output logic                          o_ibi_full,
  output logic                          o_ibi_dat_full,

  // Command engine: control, device entry, address assignment result and events
  output logic                          o_bus_en,
  output logic                          o_soft_rst,
  input  wire                           i_ctrl_busy,
  input  wire                           i_dev_search,
  input  wire  [4:0]                    i_dev_idx,
  input  wire  [6:0]                    i_dev_addr,
  output logic [37:0]                   o_dev_entry,
  input  wire                           i_daa_valid,
  input  wire  [71:0]                   i_daa_data,
  input  wire  [7:0]                    i_cmd_event,
  input  wire  [12:0]                   i_sc_event_ctrl,
  input  wire  [5:0]                    i_sc_event_tgt,

  // Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address}
  input  wire                           i_tgt_max_we,
  input  wire  [31:0]                   i_tgt_max,
  input  wire                           i_own_addr_we,
  input  wire  [7:0]                    i_own_addr,
  output logic                          o_we_tgt_max,
  output logic [31:0]                   o_ld_tgt_max,
  output logic                          o_we_hc_addr,
  output logic [7:0]                    o_ld_hc_addr,
  output logic                          o_we_acr_op,

  // Command engine: HDR-BT transfer
  output logic                          o_bt_start,
  output logic [63:0]                   o_bt_cmd,
  input  wire  [20:0]                   i_bt_result,

  // Target core
  output logic                          o_tgt_tx_valid,
  output logic [31:0]                   o_tgt_tx_data,
  input  wire                           i_tgt_tx_ready,
  input  wire                           i_tgt_rx_valid,
  input  wire  [31:0]                   i_tgt_rx_data,
  output logic                          o_tgt_rx_ready,
  output logic                          o_tgt_arm,
  input  wire  [11:0]                   i_tgt_event,
  input  wire  [63:0]                   i_tgt_msg,

  // DMA handshake
  output logic                          o_dma_tx_req,
  input  wire                           i_dma_tx_ack,
  output logic                          o_dma_rx_req,
  input  wire                           i_dma_rx_ack,
  output logic                          o_dma_tgt_tx_req,
  input  wire                           i_dma_tgt_tx_ack,
  output logic                          o_dma_tgt_rx_req,
  input  wire                           i_dma_tgt_rx_ack,

  // Interrupts
  output logic                          o_int_hci,
  output logic                          o_int_tgt,

  // Safety: words of the queue memories of the first copy, memory controls and memory words of the
  // queues 0 cmd, 1 resp, 2 ibi, 3 tx, 4 rx, 5 tgt_tx, 6 tgt_rx, 7 tgt_msg
  input  wire  [7:0][71:0]              i_mem_word,
  output logic [7:0][25:0]              o_mem_ctl,
  output logic [7:0][71:0]              o_mem_word,

  // Safety: test error {two bits, queue}, its use, and the events {uncorrectable word, corrected
  // word} and {read of an empty queue, word lost at a full queue}
  input  wire  [8:0]                    i_inj_ecc,
  output logic                          o_inj_ecc_use,
  output logic [1:0]                    o_ecc_event,
  output logic [1:0]                    o_que_event
);

  // ---------------------------------------------------------------------------------------------
  // Parameter checks: an illegal value stops the elaboration (REQ-PARAM-001)
  // ---------------------------------------------------------------------------------------------
  // The check runs in simulation; the synthesis flow does not compile it (SCP-03)
`ifndef VLSIT_SYNTHESIS
  if (PARA_MAX_VER > 32'd2) begin : gen_err_ver
    $error("PARA_MAX_VER must be 0, 1 or 2");
  end

  if ((PARA_EN_CTRL > 32'd1)
   || (PARA_EN_TGT > 32'd1)
   || (PARA_EN_HANDOFF > 32'd1)) begin : gen_err_en
    $error("PARA_EN_CTRL, PARA_EN_TGT and PARA_EN_HANDOFF must be 0 or 1");
  end

  if ((PARA_EN_HOT_JOIN > 32'd1)
   || (PARA_EN_HDR_DDR > 32'd1)
   || (PARA_EN_HDR_BT > 32'd1)) begin : gen_err_opt
    $error("PARA_EN_HOT_JOIN, PARA_EN_HDR_DDR and PARA_EN_HDR_BT must be 0 or 1");
  end

  if ((PARA_EN_CTRL == 32'd0) && (PARA_EN_TGT == 32'd0)) begin : gen_err_role
    $error("At least one of PARA_EN_CTRL and PARA_EN_TGT must be 1");
  end

  if ((PARA_EN_HANDOFF != 32'd0)
   && ((PARA_EN_CTRL == 32'd0) || (PARA_EN_TGT == 32'd0))) begin : gen_err_hand
    $error("PARA_EN_HANDOFF needs PARA_EN_CTRL = 1 and PARA_EN_TGT = 1");
  end

  if ((PARA_MAX_VER == 32'd0)
   && ((PARA_EN_HDR_DDR != 32'd0) || (PARA_EN_HDR_BT != 32'd0) || (PARA_GRP_NUM != 32'd0))) begin : gen_err_v10
    $error("PARA_MAX_VER = 0 needs PARA_EN_HDR_DDR, PARA_EN_HDR_BT and PARA_GRP_NUM = 0");
  end

  if ((PARA_GRP_NUM > 32'd4)
   || (PARA_VTGT_NUM < 32'd1)
   || (PARA_VTGT_NUM > 32'd4)) begin : gen_err_addr
    $error("PARA_GRP_NUM must be 0 to 4 and PARA_VTGT_NUM must be 1 to 4");
  end

  if ((PARA_DEV_NUM < 32'd4)
   || (PARA_DEV_NUM > 32'd32)
   || ((PARA_DEV_NUM & (PARA_DEV_NUM - 32'd1)) != 32'd0)) begin : gen_err_dev
    $error("PARA_DEV_NUM must be 4, 8, 16 or 32");
  end

  if ((PARA_CMD_DEPTH < 32'd4)
   || (PARA_CMD_DEPTH > 32'd128)
   || ((PARA_CMD_DEPTH & (PARA_CMD_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_cmd
    $error("PARA_CMD_DEPTH must be a power of two from 4 to 128");
  end

  if ((PARA_RESP_DEPTH < 32'd4)
   || (PARA_RESP_DEPTH > 32'd128)
   || ((PARA_RESP_DEPTH & (PARA_RESP_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_resp
    $error("PARA_RESP_DEPTH must be a power of two from 4 to 128");
  end

  if ((PARA_IBI_DEPTH < 32'd4)
   || (PARA_IBI_DEPTH > 32'd128)
   || ((PARA_IBI_DEPTH & (PARA_IBI_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_ibi
    $error("PARA_IBI_DEPTH must be a power of two from 4 to 128");
  end

  if ((PARA_TX_DEPTH < 32'd8)
   || (PARA_TX_DEPTH > 32'd256)
   || ((PARA_TX_DEPTH & (PARA_TX_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_tx
    $error("PARA_TX_DEPTH must be a power of two from 8 to 256");
  end

  if ((PARA_RX_DEPTH < 32'd8)
   || (PARA_RX_DEPTH > 32'd256)
   || ((PARA_RX_DEPTH & (PARA_RX_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_rx
    $error("PARA_RX_DEPTH must be a power of two from 8 to 256");
  end

  if ((PARA_TGT_TX_DEPTH < 32'd8)
   || (PARA_TGT_TX_DEPTH > 32'd256)
   || ((PARA_TGT_TX_DEPTH & (PARA_TGT_TX_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_tgt_tx
    $error("PARA_TGT_TX_DEPTH must be a power of two from 8 to 256");
  end

  if ((PARA_TGT_RX_DEPTH < 32'd8)
   || (PARA_TGT_RX_DEPTH > 32'd256)
   || ((PARA_TGT_RX_DEPTH & (PARA_TGT_RX_DEPTH - 32'd1)) != 32'd0)) begin : gen_err_tgt_rx
    $error("PARA_TGT_RX_DEPTH must be a power of two from 8 to 256");
  end

  if (PARA_MEM_TYPE > 32'd1) begin : gen_err_mem
    $error("PARA_MEM_TYPE must be 0 or 1");
  end
`endif

  // Port decoder
  logic        w_ld_ok;
  logic        w_acr_evt;
  logic        reg_max_pend;
  logic        reg_addr_pend;
  logic        reg_acr_pend;
  logic        reg_wr_evt;
  logic [15:0] reg_wr_addr;
  logic        reg_wr_cmd;
  logic        reg_wr_data;
  logic        reg_wr_tgt_tx;
  logic        reg_wr_tx_msg;
  logic        reg_wr_hc_ctrl;
  logic        reg_rd_resp;
  logic        reg_rd_data;
  logic        reg_rd_ibi;
  logic        reg_rd_tgt_rx;
  logic        reg_rd_tgt_msg;
  logic        reg_cmd_half;
  logic [31:0] reg_cmd_word0;
  logic        w_cmd_push;
  logic        reg_bus_req;
  logic        w_bus_en_val;

  // Queue signals
  logic        w_clr_cmd;
  logic        w_clr_resp;
  logic        w_clr_tx;
  logic        w_clr_rx;
  logic        w_clr_ibi;
  logic        w_cmd_empty;
  logic        w_rx_full;
  logic        w_rx_vld;
  logic [31:0] w_rx_word;
  logic        w_resp_vld;
  logic [31:0] w_resp_word;
  logic        w_ibi_vld;
  logic [32:0] w_ibi_word;
  logic        w_trx_full;
  logic        w_trx_vld;
  logic [31:0] w_trx_word;
  logic        w_msg_vld;
  logic [63:0] w_msg_word;
  logic [31:0] w_msg_cmd;
  logic [8:0]  w_lvl_cmd;
  logic [8:0]  w_lvl_resp;
  logic [8:0]  w_lvl_ibi;
  logic [8:0]  w_lvl_tx;
  logic [8:0]  w_lvl_rx;
  logic [8:0]  w_lvl_ttx;
  logic [8:0]  w_lvl_trx;
  logic [3:0]  w_lvl_msg;
  logic [8:0]  reg_free_cmd;
  logic [8:0]  reg_free_tx;
  logic [8:0]  reg_free_rx;
  logic [8:0]  reg_free_ttx;
  logic [7:0]  reg_ibi_cnt;
  logic [7:0]  w_ibi_cnt_nxt;
  logic        w_ibi_up;
  logic        w_ibi_down;

  // Safety
  logic [7:0]      w_mem_use;
  logic [7:0][1:0] w_ecc_flip;
  logic [7:0][1:0] w_ecc_event;
  logic [3:0]      w_que_ovf;
  logic [4:0]      w_que_unf;
  logic [1:0]      reg_que_event;

  // Thresholds and DMA
  logic [8:0]  reg_thr_tx;
  logic [8:0]  reg_thr_rx;
  logic [8:0]  reg_thr_ttx;
  logic [8:0]  reg_thr_trx;
  logic [8:0]  reg_start_tx;
  logic [8:0]  reg_start_rx;
  logic [4:0]  reg_flag_ctrl;
  logic [1:0]  reg_flag_tgt;
  logic [3:0]  w_dma_flag;
  logic [3:0]  w_dma_ack;
  logic [3:0]  reg_dma_req;

  // Interrupts
  logic [4:0]  reg_inj_dly;
  logic [13:0] reg_tgt_inj_dly;
  logic [4:0]  w_irq_event;
  logic [12:0] w_sc_event;
  logic [1:0]  w_pio_event;
  logic [13:0] w_tgt_irq_event;
  logic        reg_int_hci;
  logic        reg_int_tgt;

  // Device tables
  logic [31:0]                   w_match;
  logic [31:0]                   reg_match;
  logic [31:0][31:0]             w_entry;
  logic [63:1][37:0]             w_tree;
  logic [37:0]                   reg_dev_entry;
  logic [PARA_DEV_NUM-1:0][71:0] reg_dct;
  logic                          reg_idx_pend;
  logic [4:0]                    reg_idx_nxt;

  // HDR-BT and version
  logic        w_bt_ok;
  logic        w_bt_ver_ok;
  logic        reg_bt_start;
  logic        reg_bt_busy;
  logic [3:0]  reg_bt_tid;
  logic [3:0]  reg_bt_err;
  logic [15:0] reg_bt_len;
  logic        reg_bt_ok;
  logic        reg_bt_bad;
  logic        reg_bt_ver;
  logic        w_role_off;
  logic [1:0]  w_ver_min;
  logic [1:0]  reg_ver_eff;

  // Function: turns a level code n into the level 2 to the power n+1, limited to the queue depth,
  // so that a code above the depth cannot stop a transfer for ever.
  function automatic logic [8:0] f_level (input logic [2:0] code, input logic [8:0] depth);
    logic [8:0] level;
    level   = 9'h1 << ({1'b0, code} + 4'h1);
    f_level = (level > depth) ? depth : level;
  endfunction

  // Function: limits a level of nine bits to the eight bits of a register field.
  function automatic logic [7:0] f_sat (input logic [8:0] level);
    f_sat = level[8] ? 8'hFF : level[7:0];
  endfunction

  // ---------------------------------------------------------------------------------------------
  // Port decoder: register events become push pulses two cycles and pop pulses one cycle later
  // ---------------------------------------------------------------------------------------------
  // A write event holds back all hardware loads until its pulse has used the value (DEC-016)
  assign w_ld_ok = ~i_reg_wr_en & ~reg_wr_evt;

  // Write event and address, registered: the address decoder of the register block is a deep path
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_wr_addr
    if (!i_rst_n_core) begin
      reg_wr_evt  <= 1'b0;
      reg_wr_addr <= 16'h0;
    end else begin
      reg_wr_evt  <= i_reg_wr_en;
      reg_wr_addr <= i_reg_wr_addr;
    end
  end

  // Registered write events: the field value is valid in the same cycle as the pulse
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_wr_evt
    if (!i_rst_n_core) begin
      reg_wr_cmd     <= 1'b0;
      reg_wr_data    <= 1'b0;
      reg_wr_tgt_tx  <= 1'b0;
      reg_wr_tx_msg  <= 1'b0;
      reg_wr_hc_ctrl <= 1'b0;
    end else begin
      reg_wr_cmd     <= reg_wr_evt & i_cfg_pio_en & (reg_wr_addr == LPARA_OFS_CMD[15:0]);
      reg_wr_data    <= reg_wr_evt & i_cfg_pio_en & (reg_wr_addr == LPARA_OFS_DATA[15:0]);
      reg_wr_tgt_tx  <= reg_wr_evt & (reg_wr_addr == LPARA_OFS_TGT_TX[15:0]);
      reg_wr_tx_msg  <= reg_wr_evt & (reg_wr_addr == LPARA_OFS_TX_MSG[15:0]);
      reg_wr_hc_ctrl <= reg_wr_evt & (reg_wr_addr == LPARA_OFS_HC_CTRL[15:0]);
    end
  end

  // Registered read events: the register block has taken the read value before the word is removed
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rd_evt
    if (!i_rst_n_core) begin
      reg_rd_resp    <= 1'b0;
      reg_rd_data    <= 1'b0;
      reg_rd_ibi     <= 1'b0;
      reg_rd_tgt_rx  <= 1'b0;
      reg_rd_tgt_msg <= 1'b0;
    end else begin
      reg_rd_resp    <= i_reg_rd_en & i_cfg_pio_en & (i_reg_rd_addr == LPARA_OFS_RESP[15:0]);
      reg_rd_data    <= i_reg_rd_en & i_cfg_pio_en & (i_reg_rd_addr == LPARA_OFS_DATA[15:0]);
      reg_rd_ibi     <= i_reg_rd_en & i_cfg_pio_en & (i_reg_rd_addr == LPARA_OFS_IBI[15:0]);
      reg_rd_tgt_rx  <= i_reg_rd_en & (i_reg_rd_addr == LPARA_OFS_TGT_RX[15:0]);
      reg_rd_tgt_msg <= i_reg_rd_en & (i_reg_rd_addr == LPARA_OFS_TGT_MSG[15:0]);
    end
  end

  // Command words: the first word is kept, the second one pushes the pair
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cmd_half
    if (!i_rst_n_core) begin
      reg_cmd_half  <= 1'b0;
      reg_cmd_word0 <= 32'h0;
    end else begin
      reg_cmd_half  <= (reg_cmd_half ^ reg_wr_cmd) & ~w_clr_cmd;
      reg_cmd_word0 <= (reg_wr_cmd & ~reg_cmd_half) ? i_cfg_cmd_port : reg_cmd_word0;
    end
  end

  // The second word completes a command
  assign w_cmd_push = reg_wr_cmd & reg_cmd_half;

  // The data port always shows the first receive word, 0 when the queue is empty
  assign o_we_data_port = w_ld_ok;
  assign o_ld_data_port = w_rx_vld ? w_rx_word : 32'h0;

  // Read-only ports: an empty queue reads 0
  assign o_sts_resp_port   = w_resp_vld ? w_resp_word : 32'h0;
  assign o_sts_ibi_port    = w_ibi_vld ? w_ibi_word[31:0] : 32'h0;
  assign o_sts_tgt_rx_port = w_trx_vld ? w_trx_word : 32'h0;
  assign o_sts_tgt_msg     = w_msg_vld ? w_msg_word[31:0] : 32'h0;
  assign o_sts_tgt_cmd     = w_msg_cmd;

  // The write of the message length arms the target read message
  assign o_tgt_arm = reg_wr_tx_msg;

  // Requested bus enable: follows each software write
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_bus_req
    if (!i_rst_n_core)
      reg_bus_req <= 1'b0;
    else
      reg_bus_req <= reg_wr_hc_ctrl ? i_cfg_bus_en : reg_bus_req;
  end

  // The enable field reads 1 until a running transfer has ended
  assign w_bus_en_val = reg_bus_req | i_ctrl_busy;
  assign o_ld_bus_en  = w_bus_en_val;
  assign o_we_bus_en  = w_ld_ok & ~reg_wr_hc_ctrl & (i_cfg_bus_en ^ w_bus_en_val);
  assign o_bus_en     = reg_bus_req;

  // Queue resets: a set bit clears its queue and is loaded with 0; bit 0 resets everything
  assign w_clr_cmd       = i_cfg_hc_rst[1] | i_cfg_hc_rst[0];
  assign w_clr_resp      = i_cfg_hc_rst[2] | i_cfg_hc_rst[0];
  assign w_clr_tx        = i_cfg_hc_rst[3] | i_cfg_hc_rst[0];
  assign w_clr_rx        = i_cfg_hc_rst[4] | i_cfg_hc_rst[0];
  assign w_clr_ibi       = i_cfg_hc_rst[5] | i_cfg_hc_rst[0];
  assign o_soft_rst      = i_cfg_hc_rst[0];
  assign o_we_hc_rst     = w_ld_ok ? i_cfg_hc_rst : 6'h0;
  assign o_we_tgt_rx_rst = i_cfg_tgt_rx_rst & w_ld_ok;
  assign o_we_tgt_tx_rst = i_cfg_tgt_tx_rst & w_ld_ok;

  // ---------------------------------------------------------------------------------------------
  // Queues of the controller role
  // ---------------------------------------------------------------------------------------------
  generate
    if (PARA_EN_CTRL == 32'd1) begin : gen_ctrl_que
      logic [LPARA_CMD_AW:0]  w_raw_cmd;
      logic [LPARA_RESP_AW:0] w_raw_resp;
      logic [LPARA_IBI_AW:0]  w_raw_ibi;
      logic [LPARA_TX_AW:0]   w_raw_tx;
      logic [LPARA_RX_AW:0]   w_raw_rx;
      logic                   w_cmd_full;
      logic                   w_tx_full;
      logic [3:0]             w_unused_dat;

      // Command queue, one entry holds both words
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_CMD_DEPTH),
        .PARA_WIDTH    (LPARA_W_CMD),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_cmd (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (w_cmd_push),
        .i_push_data  ({i_cfg_cmd_port, reg_cmd_word0}),
        .i_push_head  (1'b1),
        .o_full       (w_cmd_full),
        .o_dat_full   (w_unused_dat[0]),
        .i_pop        (i_cmd_ready),
        .o_valid      (o_cmd_valid),
        .o_pop_data   (o_cmd_data),
        .o_level      (w_raw_cmd),
        .i_clr        (w_clr_cmd),
        .i_mem_word   (i_mem_word[0]),
        .o_mem_ctl    (o_mem_ctl[0]),
        .o_mem_word   (o_mem_word[0]),
        .o_mem_use    (w_mem_use[0]),
        .i_ecc_flip   (w_ecc_flip[0]),
        .o_ecc_event  (w_ecc_event[0])
      );

      // Response queue
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_RESP_DEPTH),
        .PARA_WIDTH    (LPARA_W_WORD),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_resp (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (i_resp_valid),
        .i_push_data  (i_resp_data),
        .i_push_head  (1'b1),
        .o_full       (o_resp_full),
        .o_dat_full   (w_unused_dat[1]),
        .i_pop        (reg_rd_resp),
        .o_valid      (w_resp_vld),
        .o_pop_data   (w_resp_word),
        .o_level      (w_raw_resp),
        .i_clr        (w_clr_resp),
        .i_mem_word   (i_mem_word[1]),
        .o_mem_ctl    (o_mem_ctl[1]),
        .o_mem_word   (o_mem_word[1]),
        .o_mem_use    (w_mem_use[1]),
        .i_ecc_flip   (w_ecc_flip[1]),
        .o_ecc_event  (w_ecc_event[1])
      );

      // In-band interrupt queue. Bit 32 marks a status word, which is the head of its data words: a
      // segment is visible when its status word has been written.
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_IBI_DEPTH),
        .PARA_WIDTH    (LPARA_W_IBI),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY),
        .PARA_GROUP    (LPARA_IBI_GROUP)
      ) u_i3c_fifo_ibi (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (i_ibi_valid),
        .i_push_data  (i_ibi_data),
        .i_push_head  (i_ibi_data[32]),
        .o_full       (o_ibi_full),
        .o_dat_full   (o_ibi_dat_full),
        .i_pop        (reg_rd_ibi),
        .o_valid      (w_ibi_vld),
        .o_pop_data   (w_ibi_word),
        .o_level      (w_raw_ibi),
        .i_clr        (w_clr_ibi),
        .i_mem_word   (i_mem_word[2]),
        .o_mem_ctl    (o_mem_ctl[2]),
        .o_mem_word   (o_mem_word[2]),
        .o_mem_use    (w_mem_use[2]),
        .i_ecc_flip   (w_ecc_flip[2]),
        .o_ecc_event  (w_ecc_event[2])
      );

      // Transmit queue
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_TX_DEPTH),
        .PARA_WIDTH    (LPARA_W_WORD),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_tx (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (reg_wr_data),
        .i_push_data  (i_cfg_data_port),
        .i_push_head  (1'b1),
        .o_full       (w_tx_full),
        .o_dat_full   (w_unused_dat[2]),
        .i_pop        (i_tx_ready),
        .o_valid      (o_tx_valid),
        .o_pop_data   (o_tx_data),
        .o_level      (w_raw_tx),
        .i_clr        (w_clr_tx),
        .i_mem_word   (i_mem_word[3]),
        .o_mem_ctl    (o_mem_ctl[3]),
        .o_mem_word   (o_mem_word[3]),
        .o_mem_use    (w_mem_use[3]),
        .i_ecc_flip   (w_ecc_flip[3]),
        .o_ecc_event  (w_ecc_event[3])
      );

      // Receive queue
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_RX_DEPTH),
        .PARA_WIDTH    (LPARA_W_WORD),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_rx (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (i_rx_valid),
        .i_push_data  (i_rx_data),
        .i_push_head  (1'b1),
        .o_full       (w_rx_full),
        .o_dat_full   (w_unused_dat[3]),
        .i_pop        (reg_rd_data),
        .o_valid      (w_rx_vld),
        .o_pop_data   (w_rx_word),
        .o_level      (w_raw_rx),
        .i_clr        (w_clr_rx),
        .i_mem_word   (i_mem_word[4]),
        .o_mem_ctl    (o_mem_ctl[4]),
        .o_mem_word   (o_mem_word[4]),
        .o_mem_use    (w_mem_use[4]),
        .i_ecc_flip   (w_ecc_flip[4]),
        .o_ecc_event  (w_ecc_event[4])
      );

      // Levels are brought to one common width
      always_comb begin : p_com_level
        w_lvl_cmd                   = 9'h0;
        w_lvl_resp                  = 9'h0;
        w_lvl_ibi                   = 9'h0;
        w_lvl_tx                    = 9'h0;
        w_lvl_rx                    = 9'h0;
        w_lvl_cmd[LPARA_CMD_AW:0]   = w_raw_cmd;
        w_lvl_resp[LPARA_RESP_AW:0] = w_raw_resp;
        w_lvl_ibi[LPARA_IBI_AW:0]   = w_raw_ibi;
        w_lvl_tx[LPARA_TX_AW:0]     = w_raw_tx;
        w_lvl_rx[LPARA_RX_AW:0]     = w_raw_rx;
      end

      // Words that the queue drops at a full queue, and reads of an empty queue
      assign w_que_ovf[1:0] = {reg_wr_data & w_tx_full & ~w_clr_tx, w_cmd_push & w_cmd_full & ~w_clr_cmd};
      assign w_que_unf[2:0] = {reg_rd_data & ~w_rx_vld, reg_rd_ibi & ~w_ibi_vld, reg_rd_resp & ~w_resp_vld};
    end else begin : gen_no_ctrl_que
      // Without the controller role all queue outputs are 0
      assign o_cmd_valid = 1'b0;
      assign o_cmd_data  = 64'h0;
      assign o_tx_valid  = 1'b0;
      assign o_tx_data   = 32'h0;
      assign o_resp_full = 1'b0;
      assign o_ibi_full  = 1'b0;
      assign o_ibi_dat_full = 1'b0;
      assign w_rx_full   = 1'b1;
      assign w_rx_vld    = 1'b0;
      assign w_rx_word   = 32'h0;
      assign w_resp_vld  = 1'b0;
      assign w_resp_word = 32'h0;
      assign w_ibi_vld   = 1'b0;
      assign w_ibi_word  = 33'h0;
      assign w_lvl_cmd   = 9'h0;
      assign w_lvl_resp  = 9'h0;
      assign w_lvl_ibi   = 9'h0;
      assign w_lvl_tx    = 9'h0;
      assign w_lvl_rx    = 9'h0;
      assign w_que_ovf[1:0]   = 2'b00;
      assign w_que_unf[2:0]   = 3'b000;
      assign w_mem_use[4:0]   = 5'h0;
      assign w_ecc_event[4:0] = 10'h0;
      assign o_mem_ctl[4:0]   = 130'h0;
      assign o_mem_word[4:0]  = 360'h0;
    end
  endgenerate

  // The receive queue takes a word while it is not full
  assign o_rx_ready = ~w_rx_full;

  // ---------------------------------------------------------------------------------------------
  // Queues of the target role
  // ---------------------------------------------------------------------------------------------
  generate
    if (PARA_EN_TGT == 32'd1) begin : gen_tgt_que
      logic [LPARA_TTX_AW:0] w_raw_ttx;
      logic [LPARA_TRX_AW:0] w_raw_trx;
      logic                  w_ttx_full;
      logic                  w_msg_full;
      logic [2:0]            w_unused_dat;

      // Target transmit queue
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_TGT_TX_DEPTH),
        .PARA_WIDTH    (LPARA_W_WORD),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_tgt_tx (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (reg_wr_tgt_tx),
        .i_push_data  (i_cfg_tgt_tx_port),
        .i_push_head  (1'b1),
        .o_full       (w_ttx_full),
        .o_dat_full   (w_unused_dat[0]),
        .i_pop        (i_tgt_tx_ready),
        .o_valid      (o_tgt_tx_valid),
        .o_pop_data   (o_tgt_tx_data),
        .o_level      (w_raw_ttx),
        .i_clr        (i_cfg_tgt_tx_rst),
        .i_mem_word   (i_mem_word[5]),
        .o_mem_ctl    (o_mem_ctl[5]),
        .o_mem_word   (o_mem_word[5]),
        .o_mem_use    (w_mem_use[5]),
        .i_ecc_flip   (w_ecc_flip[5]),
        .o_ecc_event  (w_ecc_event[5])
      );

      // Target receive queue
      m_i3c_fifo #(
        .PARA_DEPTH    (PARA_TGT_RX_DEPTH),
        .PARA_WIDTH    (LPARA_W_WORD),
        .PARA_MEM_TYPE (PARA_MEM_TYPE),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_tgt_rx (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (i_tgt_rx_valid),
        .i_push_data  (i_tgt_rx_data),
        .i_push_head  (1'b1),
        .o_full       (w_trx_full),
        .o_dat_full   (w_unused_dat[1]),
        .i_pop        (reg_rd_tgt_rx),
        .o_valid      (w_trx_vld),
        .o_pop_data   (w_trx_word),
        .o_level      (w_raw_trx),
        .i_clr        (i_cfg_tgt_rx_rst),
        .i_mem_word   (i_mem_word[6]),
        .o_mem_ctl    (o_mem_ctl[6]),
        .o_mem_word   (o_mem_word[6]),
        .o_mem_use    (w_mem_use[6]),
        .i_ecc_flip   (w_ecc_flip[6]),
        .o_ecc_event  (w_ecc_event[6])
      );

      // Message queue: status entry and command bytes, always built from flops
      m_i3c_fifo #(
        .PARA_DEPTH    (LPARA_MSG_DEPTH),
        .PARA_WIDTH    (LPARA_W_CMD),
        .PARA_MEM_TYPE (32'd0),
        .PARA_ECC      (PARA_ECC),
        .PARA_COPY     (PARA_COPY)
      ) u_i3c_fifo_tgt_msg (
        .i_clk_core   (i_clk_core),
        .i_rst_n_core (i_rst_n_core),
        .i_push       (i_tgt_event[0]),
        .i_push_data  (i_tgt_msg),
        .i_push_head  (1'b1),
        .o_full       (w_msg_full),
        .o_dat_full   (w_unused_dat[2]),
        .i_pop        (reg_rd_tgt_msg),
        .o_valid      (w_msg_vld),
        .o_pop_data   (w_msg_word),
        .o_level      (w_lvl_msg),
        .i_clr        (i_cfg_tgt_rx_rst),
        .i_mem_word   (i_mem_word[7]),
        .o_mem_ctl    (o_mem_ctl[7]),
        .o_mem_word   (o_mem_word[7]),
        .o_mem_use    (w_mem_use[7]),
        .i_ecc_flip   (w_ecc_flip[7]),
        .o_ecc_event  (w_ecc_event[7])
      );

      // Command bytes of the entry that software read last
      logic [31:0] reg_msg_cmd;

      // The read of an entry removes it from the queue; its command bytes stay readable until
      // the next read
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_msg_cmd
        if (!i_rst_n_core)
          reg_msg_cmd <= 32'h0;
        else if (reg_rd_tgt_msg)
          reg_msg_cmd <= w_msg_vld ? w_msg_word[63:32] : 32'h0;
      end

      // Command bytes for the read-only port
      assign w_msg_cmd = reg_msg_cmd;

      // Levels are brought to one common width
      always_comb begin : p_com_level
        w_lvl_ttx                  = 9'h0;
        w_lvl_trx                  = 9'h0;
        w_lvl_ttx[LPARA_TTX_AW:0]  = w_raw_ttx;
        w_lvl_trx[LPARA_TRX_AW:0]  = w_raw_trx;
      end

      // Words that a full queue drops
      assign w_que_ovf[3:2] = {i_tgt_event[0] & w_msg_full & ~i_cfg_tgt_rx_rst,
                               reg_wr_tgt_tx & w_ttx_full & ~i_cfg_tgt_tx_rst};

      // Reads of an empty queue
      assign w_que_unf[4:3] = {reg_rd_tgt_msg & ~w_msg_vld, reg_rd_tgt_rx & ~w_trx_vld};
    end else begin : gen_no_tgt_que
      // Without the target role all queue outputs are 0
      assign o_tgt_tx_valid = 1'b0;
      assign o_tgt_tx_data  = 32'h0;
      assign w_trx_full     = 1'b1;
      assign w_trx_vld      = 1'b0;
      assign w_trx_word     = 32'h0;
      assign w_msg_vld      = 1'b0;
      assign w_msg_word     = 64'h0;
      assign w_msg_cmd      = 32'h0;
      assign w_lvl_ttx      = 9'h0;
      assign w_lvl_trx      = 9'h0;
      assign w_lvl_msg      = 4'h0;

      // Safety outputs of the queues that do not exist
      assign w_que_ovf[3:2]   = 2'b00;
      assign w_que_unf[4:3]   = 2'b00;
      assign w_mem_use[7:5]   = 3'h0;
      assign w_ecc_event[7:5] = 6'h0;
      assign o_mem_ctl[7:5]   = 78'h0;
      assign o_mem_word[7:5]  = 216'h0;
    end
  endgenerate

  // The target receive queue takes a word while it is not full
  assign o_tgt_rx_ready = ~w_trx_full;

  // ---------------------------------------------------------------------------------------------
  // Events of the queues, and the test error of the queue code
  // ---------------------------------------------------------------------------------------------
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_que_event
    if (!i_rst_n_core)
      reg_que_event <= 2'b00;
    else
      reg_que_event <= {|w_que_unf, |w_que_ovf};
  end

  // Port output
  assign o_que_event = reg_que_event;

  if (PARA_ECC != 32'd0) begin : gen_ecc
    logic       reg_inj_used;
    logic       w_unc_any;
    logic       w_cor_any;
    logic [1:0] reg_ecc_event;

    // One word gets the test error: the flag blocks it until the request has ended
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_inj_used
      if (!i_rst_n_core)
        reg_inj_used <= 1'b0;
      else
        reg_inj_used <= (|i_inj_ecc[7:0]) & (reg_inj_used | (|(w_mem_use & i_inj_ecc[7:0])));
    end

    // Inverted bits of each queue
    for (genvar q = 0; q < LPARA_QUE_NUM; q++) begin : gen_flip
      // One bit, or two bits for an error that cannot be corrected
      assign w_ecc_flip[q] = {i_inj_ecc[8] & i_inj_ecc[q] & ~reg_inj_used, i_inj_ecc[q] & ~reg_inj_used};
    end

    // Events of all queues
    always_comb begin : p_com_ecc_any
      w_cor_any = 1'b0;
      w_unc_any = 1'b0;
      for (int q = 0; q < LPARA_QUE_NUM; q++) begin
        w_cor_any = w_cor_any | w_ecc_event[q][0];
        w_unc_any = w_unc_any | w_ecc_event[q][1];
      end
    end

    // Registered events
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ecc_event
      if (!i_rst_n_core)
        reg_ecc_event <= 2'b00;
      else
        reg_ecc_event <= {w_unc_any, w_cor_any};
    end

    // Port outputs: events, and the mark that the test error was used
    assign o_ecc_event   = reg_ecc_event;
    assign o_inj_ecc_use = reg_inj_used;
  end else begin : gen_no_ecc
    logic w_unused_ecc;

    // No code in this build
    assign w_ecc_flip    = 16'h0;
    assign o_ecc_event   = 2'b00;
    assign o_inj_ecc_use = 1'b0;
    assign w_unused_ecc  = &{1'b0, i_inj_ecc, w_mem_use, w_ecc_event};
  end

  // Queue states used by other parts
  assign w_cmd_empty = (w_lvl_cmd == 9'h0) & ~reg_cmd_half;

  // Free space, one cycle after the level
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_free
    if (!i_rst_n_core) begin
      reg_free_cmd <= 9'h0;
      reg_free_tx  <= 9'h0;
      reg_free_rx  <= 9'h0;
      reg_free_ttx <= 9'h0;
    end else begin
      reg_free_cmd <= PARA_CMD_DEPTH[8:0] - w_lvl_cmd;
      reg_free_tx  <= PARA_TX_DEPTH[8:0] - w_lvl_tx;
      reg_free_rx  <= PARA_RX_DEPTH[8:0] - w_lvl_rx;
      reg_free_ttx <= PARA_TGT_TX_DEPTH[8:0] - w_lvl_ttx;
    end
  end

  // Number of status words in the in-band interrupt queue
  assign w_ibi_up   = i_ibi_valid & i_ibi_data[32] & ~o_ibi_full;
  assign w_ibi_down = reg_rd_ibi & w_ibi_vld & w_ibi_word[32];

  // Next value of the status word counter
  always_comb begin : p_com_ibi_cnt
    w_ibi_cnt_nxt = reg_ibi_cnt;
    case ({w_ibi_up, w_ibi_down})
      2'b10:   w_ibi_cnt_nxt = reg_ibi_cnt + 8'h1;
      2'b01:   w_ibi_cnt_nxt = reg_ibi_cnt - 8'h1;
      default: w_ibi_cnt_nxt = reg_ibi_cnt;
    endcase
  end

  // Status word counter
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ibi_cnt
    if (!i_rst_n_core)
      reg_ibi_cnt <= 8'h0;
    else
      reg_ibi_cnt <= w_clr_ibi ? 8'h0 : w_ibi_cnt_nxt;
  end

  // Levels for software: {ibi_cnt, ibi, resp, cmd_free}, {rx, tx_free}, {msg, tx_free, rx}
  assign o_sts_dbg_que = {(|reg_ibi_cnt[7:5]) ? 5'h1F : reg_ibi_cnt[4:0], f_sat(w_lvl_ibi),
                          f_sat(w_lvl_resp), f_sat(reg_free_cmd)};
  // Data queues of the controller, then the target queues
  assign o_sts_dbg_buf = {f_sat(w_lvl_rx), f_sat(reg_free_tx)};
  assign o_sts_tgt_lvl = {w_lvl_msg, f_sat(reg_free_ttx), f_sat(w_lvl_trx)};

  // Levels for the command engine
  assign o_tx_level     = w_lvl_tx;
  assign o_rx_free      = reg_free_rx;
  assign o_tx_start_lvl = reg_start_tx;
  assign o_rx_start_lvl = reg_start_rx;

  // ---------------------------------------------------------------------------------------------
  // Threshold and DMA
  // ---------------------------------------------------------------------------------------------
  // Decoded thresholds: the settings are quasi-static, so one more cycle does not matter
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_thr
    if (!i_rst_n_core) begin
      reg_thr_tx   <= LPARA_THR_RST[8:0];
      reg_thr_rx   <= LPARA_THR_RST[8:0];
      reg_start_tx <= LPARA_THR_RST[8:0];
      reg_start_rx <= LPARA_THR_RST[8:0];
      reg_thr_ttx  <= LPARA_THR_RST[8:0];
      reg_thr_trx  <= LPARA_THR_RST[8:0];
    end else begin
      reg_thr_tx   <= f_level(i_cfg_buf_thr[2:0], PARA_TX_DEPTH[8:0]);
      reg_thr_rx   <= f_level(i_cfg_buf_thr[5:3], PARA_RX_DEPTH[8:0]);
      reg_start_tx <= f_level(i_cfg_buf_thr[8:6], PARA_TX_DEPTH[8:0]);
      reg_start_rx <= f_level(i_cfg_buf_thr[11:9], PARA_RX_DEPTH[8:0]);
      reg_thr_ttx  <= f_level(i_cfg_tgt_thr[2:0], PARA_TGT_TX_DEPTH[8:0]);
      reg_thr_trx  <= f_level(i_cfg_tgt_thr[5:3], PARA_TGT_RX_DEPTH[8:0]);
    end
  end

  // Level flags in the order of the status register: resp, cmd, ibi, rx, tx.
  // A response or request threshold of 0 acts as 1, so that an empty queue raises nothing.
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_flag
    if (!i_rst_n_core) begin
      reg_flag_ctrl <= 5'h0;
      reg_flag_tgt  <= 2'h0;
    end else begin
      reg_flag_ctrl[4] <= (w_lvl_resp != 9'h0) & (w_lvl_resp >= {1'b0, i_cfg_que_thr[15:8]});
      reg_flag_ctrl[3] <= (reg_free_cmd >= {1'b0, i_cfg_que_thr[7:0]});
      reg_flag_ctrl[2] <= (reg_ibi_cnt != 8'h0) & (reg_ibi_cnt >= i_cfg_que_thr[23:16]);
      reg_flag_ctrl[1] <= (w_lvl_rx >= reg_thr_rx);
      reg_flag_ctrl[0] <= (reg_free_tx >= reg_thr_tx);
      reg_flag_tgt[1]  <= (reg_free_ttx >= reg_thr_ttx);
      reg_flag_tgt[0]  <= (w_lvl_trx >= reg_thr_trx);
    end
  end

  // The four DMA channels in the order target receive, target transmit, receive, transmit
  assign w_dma_flag = {reg_flag_tgt[0], reg_flag_tgt[1], reg_flag_ctrl[1], reg_flag_ctrl[0]};
  assign w_dma_ack  = {i_dma_tgt_rx_ack, i_dma_tgt_tx_ack, i_dma_rx_ack, i_dma_tx_ack};

  // A request is set by its flag and held until the acknowledge
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_dma
    if (!i_rst_n_core)
      reg_dma_req <= 4'h0;
    else
      reg_dma_req <= (reg_dma_req | w_dma_flag) & i_cfg_dma_en & ~w_dma_ack;
  end

  // DMA request outputs, 0 without the role
  assign o_dma_tx_req     = reg_dma_req[0] & PARA_EN_CTRL[0];
  assign o_dma_rx_req     = reg_dma_req[1] & PARA_EN_CTRL[0];
  assign o_dma_tgt_tx_req = reg_dma_req[2] & PARA_EN_TGT[0];
  assign o_dma_tgt_rx_req = reg_dma_req[3] & PARA_EN_TGT[0];

  // ---------------------------------------------------------------------------------------------
  // Interrupt logic: the event bits are in the register block, a hardware load of 1 sets them
  // ---------------------------------------------------------------------------------------------
  // Delayed injection bits, only a change from 0 to 1 is an event
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_inj
    if (!i_rst_n_core) begin
      reg_inj_dly     <= 5'h0;
      reg_tgt_inj_dly <= 14'h0;
    end else begin
      reg_inj_dly     <= i_cfg_irq_inj;
      reg_tgt_inj_dly <= i_cfg_tgt_irq_inj;
    end
  end

  // Events: version error, stretch time-out, arbitration lost, HDR-BT error, HDR-BT done
  assign w_irq_event  = {i_cmd_event[2] | reg_bt_ver, i_cmd_event[1:0], reg_bt_bad, reg_bt_ok};
  assign o_we_irq_raw = w_irq_event | (i_cfg_irq_inj & ~reg_inj_dly);
  assign o_sts_irq    = i_cfg_irq_raw & i_cfg_irq_en;

  // HCI events are recorded only with their status enable
  assign o_we_hci_sts = (i_cmd_event[7:4] | i_cfg_hci_frc) & i_cfg_hci_sts_en;

  // Queue interface events: a response with an error, and an abort
  assign w_pio_event   = {i_resp_valid & (|i_resp_data[31:28]), i_cmd_event[3]};
  assign o_we_pio_sts  = (w_pio_event | i_cfg_pio_frc[6:5]) & i_cfg_pio_sts_en[6:5];
  assign o_sts_pio_lvl = (reg_flag_ctrl | i_cfg_pio_frc[4:0]) & i_cfg_pio_sts_en[4:0];

  // Standby events: the controller engine and the target core drive different bits
  assign w_sc_event = i_sc_event_ctrl
                    | {1'b0, i_sc_event_tgt[0], i_sc_event_tgt[1], i_sc_event_tgt[2], 2'b00,
                       i_sc_event_tgt[3], i_sc_event_tgt[4], i_sc_event_tgt[5], 4'b0000};

  // Standby controller events are always recorded
  assign o_we_sc_int = w_sc_event | i_cfg_sc_frc;

  // Target events: the two threshold bits are set again while their level is reached
  assign w_tgt_irq_event  = {i_tgt_event, reg_flag_tgt[1], reg_flag_tgt[0]};
  assign o_we_tgt_irq_raw = w_tgt_irq_event | (i_cfg_tgt_irq_inj & ~reg_tgt_inj_dly);
  assign o_sts_tgt_irq    = i_cfg_tgt_irq_raw & i_cfg_tgt_irq_en;

  // Interrupt outputs are registered
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_int
    if (!i_rst_n_core) begin
      reg_int_hci <= 1'b0;
      reg_int_tgt <= 1'b0;
    end else begin
      reg_int_hci <= (|(i_cfg_hci_sts & i_cfg_hci_sig_en)) | (|(i_cfg_irq_raw & i_cfg_irq_en))
                   | (|({i_cfg_pio_sts, o_sts_pio_lvl} & i_cfg_pio_sig_en))
                   | (|(i_cfg_sc_int & i_cfg_sc_int_en));
      reg_int_tgt <= |(i_cfg_tgt_irq_raw & i_cfg_tgt_irq_en);
    end
  end

  // Interrupt outputs, 0 without the role
  assign o_int_hci = reg_int_hci & PARA_EN_CTRL[0];
  assign o_int_tgt = reg_int_tgt & PARA_EN_TGT[0];

  // ---------------------------------------------------------------------------------------------
  // Device tables: stage 1 compares, stage 2 selects the first match (DP-003)
  // ---------------------------------------------------------------------------------------------
  // Entries in the bit order of the device address table; entries that are not built are 0
  generate
    for (genvar gen_dev = 0; gen_dev < LPARA_DEV_MAX; gen_dev++) begin : gen_dat
      if (gen_dev < PARA_DEV_NUM) begin : gen_used
        // An index selects one entry, a search compares the dynamic address of I3C devices
        assign w_entry[gen_dev] = {i_cfg_dat_i2c[gen_dev], i_cfg_dat_retry[gen_dev], 5'h0,
                                   i_cfg_dat_da_par[gen_dev], i_cfg_dat_da[gen_dev], 1'b0,
                                   i_cfg_dat_crr_rej[gen_dev], i_cfg_dat_ibi_rej[gen_dev],
                                   i_cfg_dat_ibi_pl[gen_dev], 5'h0, i_cfg_dat_sa[gen_dev]};
        // Match flag of this entry
        assign w_match[gen_dev] = i_dev_search
                                ? ((i_cfg_dat_da[gen_dev] == i_dev_addr) & ~i_cfg_dat_i2c[gen_dev]
                                   & (i_dev_addr != 7'h0))
                                : (i_dev_idx == gen_dev[4:0]);
      end else begin : gen_empty
        // This entry does not exist
        assign w_entry[gen_dev] = 32'h0;
        assign w_match[gen_dev] = 1'b0;
      end
    end
  endgenerate

  // Leaves of the selection tree: found flag, index and entry; all 0 without a match
  generate
    for (genvar gen_leaf = 0; gen_leaf < LPARA_DEV_MAX; gen_leaf++) begin : gen_leaves
      // Leaf of one entry
      assign w_tree[LPARA_DEV_MAX + gen_leaf] = reg_match[gen_leaf]
                                              ? {1'b1, gen_leaf[4:0], w_entry[gen_leaf]} : 38'h0;
    end
  endgenerate

  // Selection tree of 5 levels: the lower half wins at each node, so only the lowest match counts
  // when software gave one address to two entries. Node n has the children 2n and 2n + 1.
  generate
    for (genvar gen_node = 1; gen_node < LPARA_DEV_MAX; gen_node++) begin : gen_nodes
      // The lower child wins
      assign w_tree[gen_node] = w_tree[2 * gen_node][37] ? w_tree[2 * gen_node]
                                                         : w_tree[(2 * gen_node) + 1];
    end
  endgenerate

  // The two registered stages
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_entry
    if (!i_rst_n_core) begin
      reg_match     <= 32'h0;
      reg_dev_entry <= 38'h0;
    end else begin
      reg_match     <= w_match;
      reg_dev_entry <= w_tree[1];
    end
  end

  // Device entry output: found flag, index, entry
  assign o_dev_entry = reg_dev_entry;

  // Characteristics table: one entry is written for each device that got an address
  generate
    for (genvar gen_dct = 0; gen_dct < PARA_DEV_NUM; gen_dct++) begin : gen_dct_entry
      logic w_dct_we;

      // Write select of this entry
      assign w_dct_we = i_daa_valid & (i_cfg_tbl_idx == gen_dct[4:0]);

      // Entry flops, cleared by the soft reset
      always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_dct
        if (!i_rst_n_core)
          reg_dct[gen_dct] <= 72'h0;
        else
          reg_dct[gen_dct] <= i_cfg_hc_rst[0] ? 72'h0 : (w_dct_we ? i_daa_data : reg_dct[gen_dct]);
      end

      // Field outputs: ID, characteristics and assigned address
      assign o_sts_dct_ph[gen_dct]  = reg_dct[gen_dct][71:40];
      assign o_sts_dct_pl[gen_dct]  = reg_dct[gen_dct][39:24];
      assign o_sts_dct_bcr[gen_dct] = reg_dct[gen_dct][23:16];
      assign o_sts_dct_dcr[gen_dct] = reg_dct[gen_dct][15:8];
      assign o_sts_dct_da[gen_dct]  = reg_dct[gen_dct][7:0];
    end
  endgenerate

  // Table index: the next value waits until the register block can take it
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tbl_idx
    if (!i_rst_n_core) begin
      reg_idx_pend <= 1'b0;
      reg_idx_nxt  <= 5'h0;
    end else begin
      reg_idx_pend <= i_daa_valid | (reg_idx_pend & ~w_ld_ok);
      reg_idx_nxt  <= i_daa_valid ? (i_cfg_tbl_idx + 5'h1) : reg_idx_nxt;
    end
  end

  // Hardware load of the table index
  assign o_we_tbl_idx = reg_idx_pend & w_ld_ok;
  assign o_ld_tbl_idx = reg_idx_nxt;

  // ---------------------------------------------------------------------------------------------
  // Loads of the bus side into software registers: the event is kept until the register block can
  // take it, so a value of the bus is never lost against a software write (DEC-016)
  // ---------------------------------------------------------------------------------------------
  // After the role was taken, taken back or given with the automatic accept, the state bit is 1
  assign w_acr_evt = w_sc_event[7] | w_sc_event[3] | w_sc_event[1];

  // Waiting loads: length limits, own dynamic address, role state
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ld_pend
    if (!i_rst_n_core) begin
      reg_max_pend  <= 1'b0;
      reg_addr_pend <= 1'b0;
      reg_acr_pend  <= 1'b0;
    end else begin
      reg_max_pend  <= i_tgt_max_we | (reg_max_pend & ~w_ld_ok);
      reg_addr_pend <= i_own_addr_we | (reg_addr_pend & ~w_ld_ok);
      reg_acr_pend  <= w_acr_evt | (reg_acr_pend & ~w_ld_ok);
    end
  end

  // Hardware loads; the values are stable after their event
  assign o_we_tgt_max = reg_max_pend & w_ld_ok;
  assign o_ld_tgt_max = i_tgt_max;
  assign o_we_hc_addr = reg_addr_pend & w_ld_ok;
  assign o_ld_hc_addr = i_own_addr;
  assign o_we_acr_op  = reg_acr_pend & w_ld_ok;

  // ---------------------------------------------------------------------------------------------
  // HDR-BT command
  // ---------------------------------------------------------------------------------------------
  // A start needs the mode, an empty command queue and no running transfer
  assign w_bt_ver_ok = PARA_EN_HDR_BT[0] & PARA_EN_CTRL[0] & (reg_ver_eff != 2'd0);
  assign w_bt_ok     = i_cfg_bt_start & ~reg_bt_busy & w_cmd_empty & w_bt_ver_ok;

  // Start pulse, busy flag and the event pulses
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_bt_ctrl
    if (!i_rst_n_core) begin
      reg_bt_start <= 1'b0;
      reg_bt_busy  <= 1'b0;
      reg_bt_ok    <= 1'b0;
      reg_bt_bad   <= 1'b0;
      reg_bt_ver   <= 1'b0;
    end else begin
      reg_bt_start <= w_bt_ok;
      reg_bt_busy  <= (reg_bt_busy | w_bt_ok) & ~i_bt_result[20] & ~i_cfg_hc_rst[0];
      reg_bt_ok    <= i_bt_result[20] & (i_bt_result[19:16] == 4'h0);
      reg_bt_bad   <= (i_bt_result[20] & (i_bt_result[19:16] != 4'h0))
                    | (i_cfg_bt_start & ~reg_bt_busy & ~w_bt_ok);
      reg_bt_ver   <= i_cfg_bt_start & ~reg_bt_busy & ~w_bt_ver_ok;
    end
  end

  // Result of the last transfer; a refused start reports its reason with length 0
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_bt_sts
    if (!i_rst_n_core) begin
      reg_bt_tid <= 4'h0;
      reg_bt_err <= 4'h0;
      reg_bt_len <= 16'h0;
    end else begin
      case ({i_bt_result[20], i_cfg_bt_start & ~reg_bt_busy & ~w_bt_ok})
        2'b10, 2'b11: begin
          reg_bt_tid <= i_cfg_bt_tid;
          reg_bt_err <= i_bt_result[19:16];
          reg_bt_len <= i_bt_result[15:0];
        end
        2'b01: begin
          reg_bt_tid <= i_cfg_bt_tid;
          reg_bt_err <= w_bt_ver_ok ? LPARA_ERR_REFUSED[3:0] : LPARA_ERR_NO_SUPP[3:0];
          reg_bt_len <= 16'h0;
        end
        default: begin
          reg_bt_tid <= reg_bt_tid;
          reg_bt_err <= reg_bt_err;
          reg_bt_len <= reg_bt_len;
        end
      endcase
    end
  end

  // The start bit is taken at once, the abort bit stays until the transfer has ended
  assign o_clr_bt_start = i_cfg_bt_start;
  assign o_clr_bt_abort = i_cfg_bt_abort & ~reg_bt_busy;

  // Command for the engine: abort, length, bytes 3 to 0, address, rate, options
  // (options: old framing, delay off, CRC-32, read, keep)
  assign o_bt_start = reg_bt_start;
  assign o_bt_cmd   = {i_cfg_bt_abort, i_cfg_bt_len, i_cfg_bt_bytes, i_cfg_bt_addr, i_cfg_bt_rate,
                       i_cfg_bt_opt};
  // Status register: transaction number, error, busy, length
  assign o_sts_bt   = {reg_bt_tid, reg_bt_err, reg_bt_busy, reg_bt_len};

  // ---------------------------------------------------------------------------------------------
  // Effective version: the smaller one of the build and the setting, taken while both roles are off
  // ---------------------------------------------------------------------------------------------
  assign w_role_off = ~(reg_bus_req | i_ctrl_busy | i_cfg_tgt_en | (PARA_EN_HANDOFF[0] & (|i_cfg_sc_en)));
  assign w_ver_min  = (i_cfg_ver_sel < PARA_MAX_VER[1:0]) ? i_cfg_ver_sel : PARA_MAX_VER[1:0];

  // Version register
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ver
    if (!i_rst_n_core)
      reg_ver_eff <= PARA_MAX_VER[1:0];
    else
      reg_ver_eff <= w_role_off ? w_ver_min : reg_ver_eff;
  end

  // Version output
  assign o_ver_eff = reg_ver_eff;

  // HDR modes of the target need version 1.1.1 or later
  assign o_tgt_ddr_en = i_cfg_tgt_ddr_en & PARA_EN_HDR_DDR[0] & (|reg_ver_eff);
  assign o_tgt_bt_en  = i_cfg_tgt_bt_en & PARA_EN_HDR_BT[0] & (|reg_ver_eff);

endmodule
