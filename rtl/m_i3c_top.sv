/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Top of the I3C controller and target. Structural top (HIE-02): ports, parameters,
 *                nets and instances only. Each role and HDR module builds itself from its enable
 *                parameter; m_i3c_host checks the build parameters (REQ-PARAM-001). The capability
 *                constants come from the parameters. ASM-006: APB protection off, error response
 *                on.
 *                DEC-017: a force bit of a queue level keeps its value until software clears it;
 *                the force bit of an event is cleared after one cycle.
 *                DEC-040: PARA_ASIL_TARGET adds the safety mechanisms. The error code ports and the
 *                alarm port exist in every build.
 */
`timescale 1ns/1ps

module m_i3c_top #(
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
  // Parameter Description: number of target addresses (virtual targets).
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: address
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: number of entries of the device tables.
  // Parameter values: 4, 8, 16 or 32; default is 16.
  // Parameter unit: entry
  parameter logic [31:0] PARA_DEV_NUM = 32'd16,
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
  // Parameter Description: safety mechanisms, 0 = none, 1 = set for ASIL B, 2 = set for ASIL D.
  // Parameter values: 0 to 2; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ASIL_TARGET = 32'd0,
  localparam logic [31:0] LPARA_VERSION   = 32'h0001_0001,
  localparam logic [31:0] LPARA_ECC       = (PARA_ASIL_TARGET != 32'd0) ? 32'd1 : 32'd0,
  localparam logic [31:0] LPARA_CHK       = (PARA_ASIL_TARGET != 32'd0) ? PARA_EN_TGT : 32'd0,
  localparam logic [31:0] LPARA_FULL      = (PARA_ASIL_TARGET == 32'd2) ? 32'd1 : 32'd0,
  localparam logic [31:0] LPARA_VER_W     = 32'd32,
  localparam logic [31:0] LPARA_CDC_ON    = 32'd1,
  localparam logic [31:0] LPARA_GRP_ALL   = PARA_GRP_NUM * PARA_VTGT_NUM,
  localparam logic [31:0] LPARA_GRP_CNT   = (LPARA_GRP_ALL == 32'd0) ? 32'd1 : LPARA_GRP_ALL,
  localparam logic [31:0] LPARA_CAP_VTGT  = (PARA_EN_TGT != 32'd0) ? PARA_VTGT_NUM : 32'd0,
  localparam logic [31:0] LPARA_CAP_GRP   = (PARA_EN_TGT != 32'd0) ? PARA_GRP_NUM : 32'd0,
  localparam logic [31:0] LPARA_CAP_HJ    = PARA_EN_HOT_JOIN & PARA_EN_TGT,
  localparam logic [31:0] LPARA_CAP_CDDR  = PARA_EN_HDR_DDR & PARA_EN_CTRL,
  localparam logic [31:0] LPARA_CAP_MODE  = (PARA_EN_TGT * 32'd2) + PARA_EN_CTRL,
  localparam logic [31:0] LPARA_HCI_VER   = (PARA_EN_CTRL != 32'd0) ? 32'h120 : 32'h0,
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
  localparam logic [31:0] LPARA_SIZE_MSG  = (PARA_EN_TGT != 32'd0) ? 32'd8 : 32'd0,
  localparam logic [31:0] LPARA_SIZE_TTX  = (PARA_EN_TGT != 32'd0) ? ($clog2(PARA_TGT_TX_DEPTH) - 32'd1) : 32'd0,
  localparam logic [31:0] LPARA_SIZE_TRX  = (PARA_EN_TGT != 32'd0) ? ($clog2(PARA_TGT_RX_DEPTH) - 32'd1) : 32'd0,
  localparam logic [31:0] LPARA_LEN_T_EXT = (PARA_EN_TGT != 32'd0) ? 32'h40 : 32'h0,
  localparam logic [31:0] LPARA_ID_T_EXT  = (PARA_EN_TGT != 32'd0) ? 32'hC0 : 32'h0,
  localparam logic [31:0] LPARA_LEN_ID    = 32'd4,
  localparam logic [31:0] LPARA_ID_ID     = 32'h1,
  localparam logic [31:0] LPARA_LEN_MODE  = 32'd2,
  localparam logic [31:0] LPARA_ID_MODE   = 32'h2,
  localparam logic [31:0] LPARA_LEN_DBG   = 32'd5,
  localparam logic [31:0] LPARA_ID_DBG    = 32'hC,
  localparam logic [31:0] LPARA_LEN_SC    = (PARA_EN_HANDOFF != 32'd0) ? 32'hE : 32'h1,
  localparam logic [31:0] LPARA_ID_SC     = (PARA_EN_HANDOFF != 32'd0) ? 32'h12 : 32'h0,
  localparam logic [31:0] LPARA_LEN_END   = 32'd1,
  localparam logic [31:0] LPARA_IP_TYPE   = 32'h1F,
  localparam logic [31:0] LPARA_BCR_FIX   = (PARA_EN_HANDOFF != 32'd0) ? 32'h3 : 32'h0
) (
  // Clocks and resets
  input  wire         i_clk_core,
  input  wire         i_rst_n_core,
  input  wire         i_clk_apb,
  input  wire         i_rst_n_apb,

  // APB4 port
  input  wire         i_apb_psel,
  input  wire         i_apb_penable,
  input  wire         i_apb_pwrite,
  input  wire  [15:0] i_apb_paddr,
  input  wire  [31:0] i_apb_pwdata,
  input  wire  [3:0]  i_apb_pstrb,
  input  wire  [2:0]  i_apb_pprot,
  output logic        o_apb_pready,
  output logic [31:0] o_apb_prdata,
  output logic        o_apb_pslverr,

  // Codes of the APB signals: address with control, write data, read data
  input  wire  [6:0]  i_apb_addr_code,
  input  wire  [6:0]  i_apb_wdata_code,
  output logic [6:0]  o_apb_rdata_code,

  // Safety alarm on two rails: 2'b01 no alarm, 2'b10 alarm, equal rails are an alarm too
  output logic [1:0]  o_sfty_alarm,

  // Interrupts
  output logic        o_int_hci,
  output logic        o_int_tgt,

  // DMA requests and acknowledges
  output logic        o_dma_tx_req,
  input  wire         i_dma_tx_ack,
  output logic        o_dma_rx_req,
  input  wire         i_dma_rx_ack,
  output logic        o_dma_tgt_tx_req,
  input  wire         i_dma_tgt_tx_ack,
  output logic        o_dma_tgt_rx_req,
  input  wire         i_dma_tgt_rx_ack,

  // Reset requests of the target reset pattern
  output logic        o_ctrl_rst_per_req,
  output logic        o_ctrl_rst_chip_req,

  // SCL pad
  input  wire         i_pad_scl,
  output logic        o_pad_scl,
  output logic        o_pad_scl_oe,
  output logic        o_pad_scl_pu_en,
  output logic        o_pad_scl_hk_en,

  // SDA pad
  input  wire         i_pad_sda,
  output logic        o_pad_sda,
  output logic        o_pad_sda_oe,
  output logic        o_pad_sda_pu_en,
  output logic        o_pad_sda_hk_en,

  // Controls of both pads
  output logic [1:0]  o_pad_drv_sel,
  output logic        o_pad_flt_dis,

  // Scan
  input  wire         i_dft_scan_mode,
  input  wire         i_dft_scan_en,
  input  wire         i_dft_scan_clk,
  input  wire         i_dft_scan_rst_n
);

  // Internal signal declarations
  // Fields of the register block
  logic                                  w_reg_rd_en;
  logic [15:0]                           w_reg_rd_addr;
  logic                                  w_reg_wr_en;
  logic [15:0]                           w_reg_wr_addr;
  logic [1:0]                            w_config_slow_hdr;
  logic [1:0]                            w_config_bus_type;
  logic [1:0]                            w_config_ver_sel;
  logic                                  w_pad_ctrl_fmp_drv;
  logic                                  w_pad_ctrl_flt_keep;
  logic                                  w_pad_ctrl_hk_off;
  logic                                  w_pad_ctrl_idle_pu_off;
  logic                                  w_pad_ctrl_i2c_sda_pu;
  logic                                  w_pad_ctrl_i2c_scl_pu;
  logic                                  w_dma_ctrl_rx_en;
  logic                                  w_dma_ctrl_tx_en;
  logic                                  w_irq_raw_ver_err;
  logic                                  w_irq_raw_str_to;
  logic                                  w_irq_raw_arb_los;
  logic                                  w_irq_raw_bt_err;
  logic                                  w_irq_raw_bt_done;
  logic                                  w_irq_en_ver_err;
  logic                                  w_irq_en_str_to;
  logic                                  w_irq_en_arb_los;
  logic                                  w_irq_en_bt_err;
  logic                                  w_irq_en_bt_done;
  logic                                  w_irq_inj_ver_err;
  logic                                  w_irq_inj_str_to;
  logic                                  w_irq_inj_arb_los;
  logic                                  w_irq_inj_bt_err;
  logic                                  w_irq_inj_bt_done;
  logic [11:0]                           w_tm_od_high;
  logic [11:0]                           w_tm_od_low;
  logic [11:0]                           w_tm_pp_high;
  logic [11:0]                           w_tm_pp_low;
  logic [11:0]                           w_tm_sdr12_sdr2_low;
  logic [11:0]                           w_tm_sdr12_sdr1_low;
  logic [11:0]                           w_tm_sdr34_sdr4_low;
  logic [11:0]                           w_tm_sdr34_sdr3_low;
  logic [11:0]                           w_tm_fm_high;
  logic [11:0]                           w_tm_fm_low;
  logic [11:0]                           w_tm_fmp_high;
  logic [11:0]                           w_tm_fmp_low;
  logic [11:0]                           w_tm_sm_high;
  logic [11:0]                           w_tm_sm_low;
  logic [7:0]                            w_tm_start_cbp;
  logic [7:0]                            w_tm_start_cas;
  logic [11:0]                           w_tm_data_i2c_hold;
  logic [7:0]                            w_tm_data_smp_dly;
  logic [7:0]                            w_tm_data_pp_hold;
  logic [15:0]                           w_tm_free_aval;
  logic [15:0]                           w_tm_free_free;
  logic [15:0]                           w_tm_idle_idle;
  logic [15:0]                           w_tm_str_limit;
  logic [15:0]                           w_tm_hand_lock;
  logic [15:0]                           w_tm_hand_ovl;
  logic [15:0]                           w_tm_test_wait;
  logic [9:0]                            w_tm_tick_tick;
  logic [13:0]                           w_tm_stall_limit;
  logic [3:0]                            w_bt_ctrl_tid;
  logic [6:0]                            w_bt_ctrl_addr;
  logic [2:0]                            w_bt_ctrl_rate;
  logic                                  w_bt_ctrl_old_frm;
  logic                                  w_bt_ctrl_dly_off;
  logic                                  w_bt_ctrl_crc32;
  logic                                  w_bt_ctrl_rnw;
  logic                                  w_bt_ctrl_keep;
  logic                                  w_bt_ctrl_abort;
  logic                                  w_bt_ctrl_start;
  logic [7:0]                            w_bt_cmd_byte3;
  logic [7:0]                            w_bt_cmd_byte2;
  logic [7:0]                            w_bt_cmd_byte1;
  logic [7:0]                            w_bt_cmd_byte0;
  logic [15:0]                           w_bt_len_len;
  logic                                  w_hc_ctrl_bus_en;
  logic                                  w_hc_ctrl_resume;
  logic                                  w_hc_ctrl_abort;
  logic                                  w_hc_ctrl_halt_to;
  logic                                  w_hc_ctrl_hj_nack;
  logic                                  w_hc_ctrl_i2c_dev;
  logic                                  w_hc_ctrl_iba_inc;
  logic                                  w_hc_addr_valid;
  logic [6:0]                            w_hc_addr_addr;
  logic                                  w_hc_rst_ibi;
  logic                                  w_hc_rst_rx;
  logic                                  w_hc_rst_tx;
  logic                                  w_hc_rst_resp;
  logic                                  w_hc_rst_cmd;
  logic                                  w_hc_rst_soft;
  logic                                  w_hci_sts_seq_to;
  logic                                  w_hci_sts_seq_stl;
  logic                                  w_hci_sts_seq_can;
  logic                                  w_hci_sts_int_err;
  logic                                  w_hci_sts_en_seq_to;
  logic                                  w_hci_sts_en_seq_stl;
  logic                                  w_hci_sts_en_seq_can;
  logic                                  w_hci_sts_en_int_err;
  logic                                  w_hci_sig_en_seq_to;
  logic                                  w_hci_sig_en_seq_stl;
  logic                                  w_hci_sig_en_seq_can;
  logic                                  w_hci_sig_en_int_err;
  logic                                  w_hci_frc_seq_to;
  logic                                  w_hci_frc_seq_stl;
  logic                                  w_hci_frc_seq_can;
  logic                                  w_hci_frc_int_err;
  logic [4:0]                            w_dct_ofs_tbl_idx;
  logic                                  w_ibi_ntf_ibi_rej;
  logic                                  w_ibi_ntf_crr_rej;
  logic                                  w_ibi_ntf_hj_rej;
  logic [31:0]                           w_cmd_port_data;
  logic [31:0]                           w_data_port_data;
  logic [7:0]                            w_que_thr_ibi_sts;
  logic [7:0]                            w_que_thr_ibi_seg;
  logic [7:0]                            w_que_thr_resp;
  logic [7:0]                            w_que_thr_cmd;
  logic [2:0]                            w_buf_thr_rx_start;
  logic [2:0]                            w_buf_thr_tx_start;
  logic [2:0]                            w_buf_thr_rx;
  logic [2:0]                            w_buf_thr_tx;
  logic                                  w_pio_sts_xfr_err;
  logic                                  w_pio_sts_xfr_abt;
  logic                                  w_pio_sts_en_xfr_err;
  logic                                  w_pio_sts_en_xfr_abt;
  logic                                  w_pio_sts_en_resp;
  logic                                  w_pio_sts_en_cmd;
  logic                                  w_pio_sts_en_ibi;
  logic                                  w_pio_sts_en_rx;
  logic                                  w_pio_sts_en_tx;
  logic                                  w_pio_sig_en_xfr_err;
  logic                                  w_pio_sig_en_xfr_abt;
  logic                                  w_pio_sig_en_resp;
  logic                                  w_pio_sig_en_cmd;
  logic                                  w_pio_sig_en_ibi;
  logic                                  w_pio_sig_en_rx;
  logic                                  w_pio_sig_en_tx;
  logic                                  w_pio_frc_xfr_err;
  logic                                  w_pio_frc_xfr_abt;
  logic                                  w_pio_frc_resp;
  logic                                  w_pio_frc_cmd;
  logic                                  w_pio_frc_ibi;
  logic                                  w_pio_frc_rx;
  logic                                  w_pio_frc_tx;
  logic                                  w_pio_ctrl_abort;
  logic                                  w_pio_ctrl_run;
  logic                                  w_pio_ctrl_en;
  logic [PARA_DEV_NUM-1:0]               w_dat_i2c;
  logic [PARA_DEV_NUM-1:0][1:0]          w_dat_retry;
  logic [PARA_DEV_NUM-1:0]               w_dat_da_par;
  logic [PARA_DEV_NUM-1:0][6:0]          w_dat_da;
  logic [PARA_DEV_NUM-1:0]               w_dat_crr_rej;
  logic [PARA_DEV_NUM-1:0]               w_dat_ibi_rej;
  logic [PARA_DEV_NUM-1:0]               w_dat_ibi_pl;
  logic [PARA_DEV_NUM-1:0][6:0]          w_dat_sa;
  logic                                  w_t_ctrl_rx_rst;
  logic                                  w_t_ctrl_tx_rst;
  logic                                  w_t_ctrl_rx_dma;
  logic                                  w_t_ctrl_tx_dma;
  logic                                  w_t_ctrl_nack_all;
  logic                                  w_t_ctrl_sts_max;
  logic                                  w_t_ctrl_hj_en;
  logic                                  w_t_ctrl_bt_en;
  logic                                  w_t_ctrl_ddr_en;
  logic                                  w_t_ctrl_i2c_en;
  logic                                  w_t_ctrl_en;
  logic [15:0]                           w_t_max_mrl;
  logic [15:0]                           w_t_max_mwl;
  logic [7:0]                            w_t_speed_ibi_len;
  logic [15:0]                           w_t_speed_turn;
  logic [2:0]                            w_t_speed_rd_max;
  logic [2:0]                            w_t_speed_wr_max;
  logic [7:0]                            w_t_gsts_vendor;
  logic [1:0]                            w_t_gsts_act_mode;
  logic [3:0]                            w_t_gsts_pend;
  logic                                  w_t_rst_per_req;
  logic [7:0]                            w_t_rst_chip_time;
  logic [7:0]                            w_t_rst_per_time;
  logic [PARA_VTGT_NUM-1:0]              w_t_addr_vt_en;
  logic [PARA_VTGT_NUM-1:0]              w_t_addr_sa_vld;
  logic [PARA_VTGT_NUM-1:0][6:0]         w_t_addr_sa;
  logic [PARA_VTGT_NUM-1:0][7:0]         w_t_char_bcr;
  logic [PARA_VTGT_NUM-1:0][7:0]         w_t_char_dcr;
  logic [PARA_VTGT_NUM-1:0][15:0]        w_t_pidh_pid;
  logic [PARA_VTGT_NUM-1:0][31:0]        w_t_pidl_pid;
  logic [7:0]                            w_t_req_mdb;
  logic [2:0]                            w_t_req_plen;
  logic [1:0]                            w_t_req_vt;
  logic                                  w_t_req_type;
  logic                                  w_t_req_cancel;
  logic                                  w_t_req_start;
  logic [31:0]                           w_t_req_dat_data;
  logic [1:0]                            w_t_tx_msg_vt;
  logic [15:0]                           w_t_tx_msg_len;
  logic [31:0]                           w_t_tx_port_data;
  logic [2:0]                            w_t_thr_rx;
  logic [2:0]                            w_t_thr_tx;
  logic                                  w_t_irq_raw_crc;
  logic                                  w_t_irq_raw_par;
  logic                                  w_t_irq_raw_unf;
  logic                                  w_t_irq_raw_ovf;
  logic                                  w_t_irq_raw_crst;
  logic                                  w_t_irq_raw_prst;
  logic                                  w_t_irq_raw_ccc;
  logic                                  w_t_irq_raw_group;
  logic                                  w_t_irq_raw_addr;
  logic                                  w_t_irq_raw_hj;
  logic                                  w_t_irq_raw_req;
  logic                                  w_t_irq_raw_msg;
  logic                                  w_t_irq_raw_txthr;
  logic                                  w_t_irq_raw_rxthr;
  logic                                  w_t_irq_en_crc;
  logic                                  w_t_irq_en_par;
  logic                                  w_t_irq_en_unf;
  logic                                  w_t_irq_en_ovf;
  logic                                  w_t_irq_en_crst;
  logic                                  w_t_irq_en_prst;
  logic                                  w_t_irq_en_ccc;
  logic                                  w_t_irq_en_group;
  logic                                  w_t_irq_en_addr;
  logic                                  w_t_irq_en_hj;
  logic                                  w_t_irq_en_req;
  logic                                  w_t_irq_en_msg;
  logic                                  w_t_irq_en_txthr;
  logic                                  w_t_irq_en_rxthr;
  logic                                  w_t_irq_inj_crc;
  logic                                  w_t_irq_inj_par;
  logic                                  w_t_irq_inj_unf;
  logic                                  w_t_irq_inj_ovf;
  logic                                  w_t_irq_inj_crst;
  logic                                  w_t_irq_inj_prst;
  logic                                  w_t_irq_inj_ccc;
  logic                                  w_t_irq_inj_group;
  logic                                  w_t_irq_inj_addr;
  logic                                  w_t_irq_inj_hj;
  logic                                  w_t_irq_inj_req;
  logic                                  w_t_irq_inj_msg;
  logic                                  w_t_irq_inj_txthr;
  logic                                  w_t_irq_inj_rxthr;
  logic [1:0]                            w_sc_ctrl_en;
  logic                                  w_sc_ctrl_rst_chip;
  logic                                  w_sc_ctrl_daa_ent;
  logic                                  w_sc_ctrl_daa_dasa;
  logic                                  w_sc_ctrl_daa_aasa;
  logic                                  w_sc_ctrl_xact_en;
  logic                                  w_sc_ctrl_crr_send;
  logic                                  w_sc_ctrl_slept;
  logic                                  w_sc_ctrl_prime;
  logic                                  w_sc_ctrl_acr_op;
  logic                                  w_sc_ctrl_dly_nak;
  logic                                  w_sc_ctrl_rx_nak;
  logic                                  w_sc_addr_sa_vld;
  logic [6:0]                            w_sc_addr_sa;
  logic [4:0]                            w_sc_char_bcr_var;
  logic [7:0]                            w_sc_char_dcr;
  logic [14:0]                           w_sc_char_pid_hi;
  logic [31:0]                           w_sc_pid_pid;
  logic                                  w_sc_int_da_err;
  logic                                  w_sc_int_ccc_nak;
  logic                                  w_sc_int_ccc_mod;
  logic                                  w_sc_int_rst_act;
  logic                                  w_sc_int_acc_err;
  logic                                  w_sc_int_acc_ok;
  logic                                  w_sc_int_acc_nak;
  logic                                  w_sc_int_da_chg;
  logic                                  w_sc_int_crr;
  logic                                  w_sc_int_ho_ce3;
  logic                                  w_sc_int_ho_err;
  logic                                  w_sc_int_ho_prim;
  logic                                  w_sc_int_ho_rem;
  logic                                  w_sc_int_en_da_err;
  logic                                  w_sc_int_en_ccc_nak;
  logic                                  w_sc_int_en_ccc_mod;
  logic                                  w_sc_int_en_rst_act;
  logic                                  w_sc_int_en_acc_err;
  logic                                  w_sc_int_en_acc_ok;
  logic                                  w_sc_int_en_acc_nak;
  logic                                  w_sc_int_en_da_chg;
  logic                                  w_sc_int_en_crr;
  logic                                  w_sc_int_en_ho_ce3;
  logic                                  w_sc_int_en_ho_err;
  logic                                  w_sc_int_en_ho_prim;
  logic                                  w_sc_int_en_ho_rem;
  logic                                  w_sc_frc_da_err;
  logic                                  w_sc_frc_ccc_nak;
  logic                                  w_sc_frc_ccc_mod;
  logic                                  w_sc_frc_rst_act;
  logic                                  w_sc_frc_acc_err;
  logic                                  w_sc_frc_acc_ok;
  logic                                  w_sc_frc_acc_nak;
  logic                                  w_sc_frc_da_chg;
  logic                                  w_sc_frc_crr;
  logic                                  w_sc_frc_ho_ce3;
  logic                                  w_sc_frc_ho_err;
  logic                                  w_sc_frc_ho_prim;
  logic                                  w_sc_frc_ho_rem;
  logic [3:0]                            w_sc_gcap_byte2;
  logic [2:0]                            w_sc_gcap_byte1;
  logic                                  w_sc_rsta_clr_da;
  logic [7:0]                            w_sc_rsta_chip_time;
  logic [7:0]                            w_sc_rsta_per_time;
  // Queues, tables and device block
  logic                                  w_we_data_port;
  logic [31:0]                           w_ld_data_port;
  logic [31:0]                           w_sts_resp_port;
  logic [31:0]                           w_sts_ibi_port;
  logic [31:0]                           w_sts_tgt_rx_port;
  logic [31:0]                           w_sts_tgt_msg;
  logic [31:0]                           w_sts_tgt_cmd;
  logic                                  w_we_bus_en;
  logic                                  w_ld_bus_en;
  logic [5:0]                            w_we_hc_rst;
  logic                                  w_we_tgt_rx_rst;
  logic                                  w_we_tgt_tx_rst;
  logic [4:0]                            w_we_irq_raw;
  logic [4:0]                            w_sts_irq;
  logic [3:0]                            w_we_hci_sts;
  logic [1:0]                            w_we_pio_sts;
  logic [4:0]                            w_sts_pio_lvl;
  logic [12:0]                           w_we_sc_int;
  logic [13:0]                           w_we_tgt_irq_raw;
  logic [13:0]                           w_sts_tgt_irq;
  logic [28:0]                           w_sts_dbg_que;
  logic [15:0]                           w_sts_dbg_buf;
  logic [19:0]                           w_sts_tgt_lvl;
  logic [1:0]                            w_ver_eff;
  logic [PARA_DEV_NUM-1:0][31:0]         w_sts_dct_ph;
  logic [PARA_DEV_NUM-1:0][15:0]         w_sts_dct_pl;
  logic [PARA_DEV_NUM-1:0][7:0]          w_sts_dct_bcr;
  logic [PARA_DEV_NUM-1:0][7:0]          w_sts_dct_dcr;
  logic [PARA_DEV_NUM-1:0][7:0]          w_sts_dct_da;
  logic                                  w_we_tbl_idx;
  logic [4:0]                            w_ld_tbl_idx;
  logic                                  w_clr_bt_start;
  logic                                  w_clr_bt_abort;
  logic [24:0]                           w_sts_bt;
  logic                                  w_cmd_valid;
  logic [63:0]                           w_cmd_data;
  logic                                  w_tx_valid;
  logic [31:0]                           w_tx_data;
  logic [8:0]                            w_tx_level;
  logic [8:0]                            w_tx_start_lvl;
  logic                                  w_rx_ready;
  logic [8:0]                            w_rx_free;
  logic [8:0]                            w_rx_start_lvl;
  logic                                  w_resp_full;
  logic                                  w_ibi_full;
  logic                                  w_ibi_dat_full;
  logic                                  w_bus_en;
  logic                                  w_soft_rst;
  logic [37:0]                           w_dev_entry;
  logic                                  w_we_tgt_max;
  logic [31:0]                           w_ld_tgt_max;
  logic                                  w_we_hc_addr;
  logic [7:0]                            w_ld_hc_addr;
  logic                                  w_we_acr_op;
  logic                                  w_bt_start;
  logic [63:0]                           w_bt_cmd;
  logic                                  w_tgt_tx_valid;
  logic [31:0]                           w_tgt_tx_data;
  logic                                  w_tgt_rx_ready;
  logic                                  w_tgt_arm;
  // Command engine
  logic                                  w_cmd_ready;
  logic                                  w_dev_search;
  logic [4:0]                            w_dev_idx;
  logic [6:0]                            w_dev_addr;
  logic                                  w_daa_valid;
  logic [71:0]                           w_daa_data;
  logic                                  w_tx_ready;
  logic                                  w_rx_valid;
  logic [31:0]                           w_rx_data;
  logic                                  w_resp_valid;
  logic [31:0]                           w_resp_data;
  logic                                  w_ibi_valid;
  logic [32:0]                           w_ibi_data;
  logic [20:0]                           w_bt_result;
  logic                                  w_ctrl_busy;
  logic [7:0]                            w_cmd_event;
  logic [12:0]                           w_sc_event_ctrl;
  logic                                  w_bit_valid;
  logic [2:0]                            w_bit_op;
  logic [1:0]                            w_bit_data;
  logic [1:0]                            w_bit_mode;
  logic [3:0]                            w_bit_timing;
  logic [1:0]                            w_role_op;
  logic                                  w_hdr_start;
  logic                                  w_hdr_leave;
  logic                                  w_hdr_mode;
  logic [39:0]                           w_hdr_cmd;
  logic [15:0]                           w_hdr_len;
  logic                                  w_hdr_keep;
  logic                                  w_hdr_crc32;
  logic                                  w_hdr_dly_off;
  logic                                  w_hdr_old_frm;
  logic [2:0]                            w_hdr_end_cfg;
  logic                                  w_hdr_abort;
  logic                                  w_hdr_blk_ok;
  logic                                  w_hdr_tx_valid;
  logic [7:0]                            w_hdr_tx_data;
  logic                                  w_hdr_rx_ready;
  logic                                  w_role_give_req;
  logic                                  w_role_active;
  logic                                  w_we_halted;
  logic [3:0]                            w_sts_tid;
  logic [5:0]                            w_sts_state;
  logic [5:0]                            w_sts_xfer;
  logic [7:0]                            w_sts_ce2;
  // Bit engine
  logic                                  w_bit_ready;
  logic                                  w_bit_done;
  logic                                  w_bit_rdata;
  logic                                  w_bit_arb_lost;
  logic [3:0]                            w_bus_state;
  logic [2:0]                            w_role_state;
  logic                                  w_role_ce3;
  logic                                  w_pair_ready;
  logic                                  w_pair_done;
  logic [1:0]                            w_pair_rdata;
  logic                                  w_ctrl_scl;
  logic                                  w_ctrl_scl_oe;
  logic                                  w_ctrl_sda;
  logic                                  w_ctrl_sda_oe;
  logic [1:0]                            w_ctrl_pu_en;
  logic [1:0]                            w_ctrl_hk_en;
  logic [1:0]                            w_drv_sel;
  logic                                  w_role_sel;
  logic                                  w_tick;
  // Controller HDR engine
  logic                                  w_hdr_tx_ready;
  logic                                  w_hdr_rx_valid;
  logic [7:0]                            w_hdr_rx_data;
  logic                                  w_hdr_stall;
  logic                                  w_hdr_done;
  logic [3:0]                            w_hdr_err;
  logic                                  w_hdr_kept;
  logic [15:0]                           w_hdr_cnt;
  logic                                  w_pair_valid;
  logic                                  w_pair_patt;
  logic [1:0]                            w_pair_data;
  logic [1:0]                            w_pair_oe;
  logic                                  w_pair_pu;
  // Target SDR engine
  logic                                  w_rx_push;
  logic [11:0]                           w_rx_byte;
  logic                                  w_tx_pop;
  logic                                  w_tx_load;
  logic [11:0]                           w_event_toggle;
  logic [1:0]                            w_tgt_hdr_mode;
  logic                                  w_tgt_busy;
  logic [1:0]                            w_tgt_sda;
  logic [1:0]                            w_tgt_sda_oe;
  logic                                  w_tgt_oe_wait;
  logic [1:0]                            w_tgt_one_n;
  logic                                  w_tgt_flt_dis;
  logic                                  w_start_set;
  logic                                  w_start_clr;
  logic                                  w_ccc_valid;
  logic [7:0]                            w_ccc_byte;
  logic                                  w_ccc_start;
  logic [2:0]                            w_ccc_hdr;
  logic [3:0]                            w_ccc_dyn_hit;
  logic [3:0]                            w_ccc_sa_hit;
  logic [15:0]                           w_ccc_grp_hit;
  logic                                  w_ccc_rstart;
  logic                                  w_ccc_fresh;
  logic                                  w_ccc_stop;
  logic                                  w_ccc_hdr_on;
  logic                                  w_ccc_tx_pop;
  logic                                  w_ccc_tx_end;
  logic                                  w_ccc_err;
  logic                                  w_ccc_rst_patt;
  logic                                  w_daa_step;
  logic                                  w_hdr_active;
  logic                                  w_hdr_mode_sel;
  logic [8:0]                            w_hdr_tx_byte;
  logic                                  w_hdr_tx_empty;
  logic                                  w_hdr_sda_in;
  logic                                  w_hdr_restart;
  logic                                  w_hdr_match;
  logic                                  w_hdr_rd_ok;
  // Target command code engine
  logic [8:0]                            w_ccc_tx_byte;
  logic                                  w_ccc_ack;
  logic                                  w_ccc_code_st;
  logic                                  w_ccc_dir_st;
  logic                                  w_ccc_sw;
  logic [7:0]                            w_ccc_code;
  logic                                  w_daa_on;
  logic                                  w_daa_low;
  logic [5:0]                            w_ccc_event;
  logic [3:0][7:0]                       w_dyn_addr;
  logic [15:0][7:0]                      w_grp_addr;
  logic                                  w_ccc_ibi_on;
  logic                                  w_ccc_crr_on;
  logic                                  w_ccc_hj_on;
  logic [1:0]                            w_ccc_act_sts;
  logic [3:0]                            w_ccc_rst_act;
  logic                                  w_ccc_escal;
  logic [15:0]                           w_ccc_mrl;
  logic [15:0]                           w_ccc_mwl;
  logic                                  w_ccc_acc_nak;
  logic                                  w_ccc_end_crc;
  // Target HDR engine
  logic [6:0]                            w_hdr_addr;
  logic                                  w_hdr_rnw;
  logic                                  w_hdr_tx_pop;
  logic                                  w_hdr_rx_push;
  logic [10:0]                           w_hdr_rx_byte;
  logic                                  w_hdr_crc_err;
  logic [1:0]                            w_hdr_sda_pair;
  logic [1:0]                            w_hdr_oe;
  // Target core side
  logic                                  w_tgt_tx_ready;
  logic                                  w_tgt_rx_valid;
  logic [31:0]                           w_tgt_rx_data;
  logic [11:0]                           w_tgt_event;
  logic [63:0]                           w_tgt_msg;
  logic                                  w_role_take_req;
  logic [8:0]                            w_tx_byte;
  logic                                  w_tx_empty;
  logic [1:0]                            w_tx_vt;
  logic [15:0]                           w_tx_len;
  logic                                  w_tgt_en;
  logic                                  w_tgt_clr;
  logic                                  w_start_toggle;
  logic                                  w_req_pend;
  logic [1:0]                            w_req_type;
  logic [1:0]                            w_req_vt;
  logic                                  w_req_mdb_en;
  logic [7:0]                            w_req_mdb;
  logic [2:0]                            w_req_plen;
  logic [31:0]                           w_req_data;
  logic                                  w_daa_ok;
  logic                                  w_da_pre_toggle;
  logic [6:0]                            w_da_pre_addr;
  logic [7:0]                            w_sts_vendor;
  logic [1:0]                            w_sts_act_mode;
  logic [3:0]                            w_sts_pend;
  logic                                  w_sts_slept;
  logic                                  w_sts_dly_nak;
  logic                                  w_sts_acc_ok;
  logic [3:0]                            w_ent_on;
  logic [3:0]                            w_ent_sa_vld;
  logic [3:0][6:0]                       w_ent_sa;
  logic [3:0][47:0]                      w_ent_pid;
  logic [3:0][7:0]                       w_ent_bcr;
  logic [3:0][7:0]                       w_ent_dcr;
  logic [7:0]                            w_ent_per_time;
  logic [7:0]                            w_ent_chip_time;
  logic [2:0]                            w_ent_gcap1;
  logic [3:0]                            w_ent_gcap2;
  logic                                  w_ent_sc_on;
  logic                                  w_ent_daa_ent;
  logic                                  w_ent_daa_dasa;
  logic                                  w_ent_daa_aasa;
  logic                                  w_ent_rst_chip;
  logic                                  w_ent_clr_da;
  logic                                  w_ent_nack_priv;
  logic [3:0]                            w_csr_da_vld;
  logic [3:0][6:0]                       w_csr_da;
  logic [15:0]                           w_csr_grp_vld;
  logic [15:0][6:0]                      w_csr_grp;
  logic [3:0]                            w_csr_rst_act;
  logic [1:0]                            w_csr_act_sts;
  logic [1:0]                            w_csr_hdr_mode;
  logic                                  w_csr_hj_on;
  logic                                  w_csr_crr_on;
  logic                                  w_csr_ibi_on;
  logic                                  w_csr_act;
  logic                                  w_csr_busy;
  logic [2:0]                            w_csr_req_result;
  logic                                  w_csr_req_pend;
  logic                                  w_csr_max_we;
  logic [15:0]                           w_csr_mrl;
  logic [15:0]                           w_csr_mwl;
  logic                                  w_csr_per_req_we;
  logic                                  w_csr_sc_hj_done;
  logic [2:0]                            w_csr_sc_crr;
  logic [7:0]                            w_csr_sc_action;
  logic                                  w_csr_dly_nak_we;
  logic                                  w_csr_rx_nak_we;
  logic                                  w_csr_hc_addr_we;
  logic [7:0]                            w_csr_hc_addr;
  logic [5:0]                            w_sc_event_tgt;
  // Pad stage
  logic                                  w_scl_sync;
  logic                                  w_sda_sync;
  logic                                  w_clk_scl;
  logic                                  w_clk_sda;
  logic                                  w_rst_n_scl;
  logic                                  w_sda_pin;
  logic                                  w_sts_flt_dis;
  logic                                  w_sts_sda_oe;
  logic                                  w_sts_scl_oe;
  // Crossing module of the target: read side of the receive FIFO, write side of the transmit FIFO
  logic [1:0]                         w_rx_rptr;
  logic [11:0]                        w_rx_entry;
  logic [2:0]                         w_rx_wsync;
  logic [3:0][8:0]                    w_tx_mem;
  logic [2:0]                         w_tx_base;
  logic [2:0]                         w_tx_wgray;
  logic [2:0]                         w_tx_rsync;

  // Synchronized events and levels, live status
  logic [11:0]                        w_evt_sync;
  logic [1:0]                         w_mode_sync;
  logic                               w_busy_sync;
  logic [1:0]                         w_val_sync;
  logic [16:0]                        w_live;
  logic                               w_live_req;
  logic                               w_live_ack_sync;

  // Taps of the target core for the target checker
  logic                               w_tap_rx_pop;
  logic [11:0]                        w_tap_rx_entry;
  logic                               w_tap_tx_wr;
  logic [8:0]                         w_tap_tx_byte;
  logic                               w_tap_tx_flush;
  logic [11:0]                        w_tap_evt;

  // Error injection: levels of the core domain, and the target ones in the SCL domain
  logic                               w_inj_tgt_par;
  logic                               w_inj_tgt_hdr;
  logic                               w_inj_ctrl_hdr;
  logic                               w_inj_par_scl;
  logic                               w_inj_hdr_scl;
  // Fields of the safety registers
  logic [11:0]                        w_sfty_ctrl_wdg;
  logic                               w_sfty_ctrl_lock;
  logic [8:0]                         w_sfty_en_mech;
  logic                               w_sfty_sts_unf;
  logic                               w_sfty_sts_cor;
  logic                               w_sfty_sts_ovf;
  logic                               w_sfty_sts_wdg;
  logic                               w_sfty_sts_pad;
  logic                               w_sfty_sts_chk;
  logic                               w_sfty_sts_tlk;
  logic                               w_sfty_sts_lck;
  logic                               w_sfty_sts_ecc;
  logic                               w_sfty_sts_csr;
  logic                               w_sfty_sts_apb;
  logic [7:0]                         w_sfty_inj_key;
  logic                               w_sfty_inj_arm;
  logic                               w_sfty_inj_two;
  logic [3:0]                         w_sfty_inj_grp;
  logic [3:0]                         w_sfty_inj_sel;
  // Safety monitor: loads and status of the registers
  logic                               w_we_sfty_lock;
  logic [11:0]                        w_ld_sfty_wdg;
  logic [8:0]                         w_ld_sfty_en;
  logic [10:0]                        w_we_sfty_sts;
  logic                               w_clr_sfty_inj;
  logic [2:0]                         w_sts_sfty_inj;
  logic [7:0]                         w_sts_sfty_cnt;
  logic [9:0]                         w_sts_sfty_cap;
  // Safety monitor: access of the register copy and its reset
  logic                               w_rst_n_copy;
  logic                               w_rep_sel;
  logic                               w_rep_wr;
  logic [15:0]                        w_rep_addr;
  logic [31:0]                        w_rep_wdata;
  logic [3:0]                         w_rep_strb;
  logic [2:0]                         w_rep_prot;
  logic                               w_rep_wr_en;
  logic                               w_rep_rd_en;
  logic [31:0]                        w_rep_rdata;
  // Errors, test errors and reaction
  logic                               w_err_csr;
  logic                               w_err_lck;
  logic                               w_err_tlk;
  logic                               w_err_chk;
  logic [1:0]                         w_ecc_event;
  logic [1:0]                         w_que_event;
  logic                               w_inj_csr;
  logic [8:0]                         w_inj_ecc;
  logic                               w_inj_ecc_use;
  logic                               w_inj_lck;
  logic                               w_inj_tlk;
  logic                               w_inj_chk;
  logic                               w_inj_chk_done;
  logic [3:0]                         w_inj_grp;
  logic                               w_sfty_stop;
  logic                               w_sfty_release;
  logic                               w_sts_role;
  logic [7:0]                         w_tap_drv;
  logic [6:0]                         w_tap_set;
  // Queue memories: controls for the compare, words for the second copy
  logic [7:0][25:0]                   w_mem_ctl;
  logic [7:0][71:0]                   w_mem_word;
  // Combined signals
  logic [31:0]                           w_version;
  logic                                  w_tgt_ddr_en;
  logic                                  w_tgt_bt_en;
  logic                                  w_sc_da_vld;

  // Version number, driven by tie cells
  m_vlsit_tie #(
    .PARA_TIE_WIDTH (LPARA_VER_W),
    .PARA_TIE_VALUE (LPARA_VERSION)
  ) u_tie_version (
    .o_tie (w_version)
  );

  // ---------------------------------------------------------------------------------------------
  // Registers and queues
  // ---------------------------------------------------------------------------------------------
  // Register block with the crossing from the APB clock
  m_vlsit_csr_i3c #(
    .PARA_ASYNCHRONOUS     (LPARA_CDC_ON),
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
  ) u_csr (
    .i_clk_apb                      (i_clk_apb),
    .i_rst_n_apb                    (i_rst_n_apb),
    .i_clk_reg                      (i_clk_core),
    .i_rst_n_reg                    (i_rst_n_core),
    .i_apb_psel                     (i_apb_psel),
    .i_apb_penable                  (i_apb_penable),
    .i_apb_pwrite                   (i_apb_pwrite),
    .i_apb_paddr                    (i_apb_paddr),
    .i_apb_pwdata                   (i_apb_pwdata),
    .i_apb_pstrb                    (i_apb_pstrb),
    .i_apb_pprot                    (i_apb_pprot),
    .o_apb_pready                   (o_apb_pready),
    .o_apb_pslverr                  (o_apb_pslverr),
    .o_apb_prdata                   (o_apb_prdata),
    .i_protect_en                   (1'b0),
    .i_slverr_en                    (1'b1),
    .o_reg_rd_en                    (w_reg_rd_en),
    .o_reg_rd_addr                  (w_reg_rd_addr),
    .o_reg_wr_en                    (w_reg_wr_en),
    .o_reg_wr_addr                  (w_reg_wr_addr),
    .i_i3c_version_ver_major        (w_version[31:16]),
    .i_i3c_version_ver_minor        (w_version[15:0]),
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
    .o_i3c_config_slow_hdr          (w_config_slow_hdr),
    .i_i3c_config_ver_eff           (w_ver_eff),
    .o_i3c_config_bus_type          (w_config_bus_type),
    .o_i3c_config_ver_sel           (w_config_ver_sel),
    .o_i3c_pad_ctrl_fmp_drv         (w_pad_ctrl_fmp_drv),
    .o_i3c_pad_ctrl_flt_keep        (w_pad_ctrl_flt_keep),
    .o_i3c_pad_ctrl_hk_off          (w_pad_ctrl_hk_off),
    .o_i3c_pad_ctrl_idle_pu_off     (w_pad_ctrl_idle_pu_off),
    .o_i3c_pad_ctrl_i2c_sda_pu      (w_pad_ctrl_i2c_sda_pu),
    .o_i3c_pad_ctrl_i2c_scl_pu      (w_pad_ctrl_i2c_scl_pu),
    .i_i3c_pad_sts_flt_dis          (w_sts_flt_dis),
    .i_i3c_pad_sts_drv_sel          (o_pad_drv_sel),
    .i_i3c_pad_sts_sda_oe           (w_sts_sda_oe),
    .i_i3c_pad_sts_scl_oe           (w_sts_scl_oe),
    .i_i3c_pad_sts_sda_in           (w_sda_sync),
    .i_i3c_pad_sts_scl_in           (w_scl_sync),
    .o_i3c_dma_ctrl_rx_en           (w_dma_ctrl_rx_en),
    .o_i3c_dma_ctrl_tx_en           (w_dma_ctrl_tx_en),
    .o_i3c_irq_raw_ver_err          (w_irq_raw_ver_err),
    .i_hw_wdata_i3c_irq_raw_ver_err (1'b1),
    .i_hw_we_i3c_irq_raw_ver_err    (w_we_irq_raw[4]),
    .o_i3c_irq_raw_str_to           (w_irq_raw_str_to),
    .i_hw_wdata_i3c_irq_raw_str_to  (1'b1),
    .i_hw_we_i3c_irq_raw_str_to     (w_we_irq_raw[3]),
    .o_i3c_irq_raw_arb_los          (w_irq_raw_arb_los),
    .i_hw_wdata_i3c_irq_raw_arb_los (1'b1),
    .i_hw_we_i3c_irq_raw_arb_los    (w_we_irq_raw[2]),
    .o_i3c_irq_raw_bt_err           (w_irq_raw_bt_err),
    .i_hw_wdata_i3c_irq_raw_bt_err  (1'b1),
    .i_hw_we_i3c_irq_raw_bt_err     (w_we_irq_raw[1]),
    .o_i3c_irq_raw_bt_done          (w_irq_raw_bt_done),
    .i_hw_wdata_i3c_irq_raw_bt_done (1'b1),
    .i_hw_we_i3c_irq_raw_bt_done    (w_we_irq_raw[0]),
    .o_i3c_irq_en_ver_err           (w_irq_en_ver_err),
    .o_i3c_irq_en_str_to            (w_irq_en_str_to),
    .o_i3c_irq_en_arb_los           (w_irq_en_arb_los),
    .o_i3c_irq_en_bt_err            (w_irq_en_bt_err),
    .o_i3c_irq_en_bt_done           (w_irq_en_bt_done),
    .o_i3c_irq_inj_ver_err          (w_irq_inj_ver_err),
    .o_i3c_irq_inj_str_to           (w_irq_inj_str_to),
    .o_i3c_irq_inj_arb_los          (w_irq_inj_arb_los),
    .o_i3c_irq_inj_bt_err           (w_irq_inj_bt_err),
    .o_i3c_irq_inj_bt_done          (w_irq_inj_bt_done),
    .i_i3c_irq_sts_ver_err          (w_sts_irq[4]),
    .i_i3c_irq_sts_str_to           (w_sts_irq[3]),
    .i_i3c_irq_sts_arb_los          (w_sts_irq[2]),
    .i_i3c_irq_sts_bt_err           (w_sts_irq[1]),
    .i_i3c_irq_sts_bt_done          (w_sts_irq[0]),
    .o_i3c_tm_od_high               (w_tm_od_high),
    .o_i3c_tm_od_low                (w_tm_od_low),
    .o_i3c_tm_pp_high               (w_tm_pp_high),
    .o_i3c_tm_pp_low                (w_tm_pp_low),
    .o_i3c_tm_sdr12_sdr2_low        (w_tm_sdr12_sdr2_low),
    .o_i3c_tm_sdr12_sdr1_low        (w_tm_sdr12_sdr1_low),
    .o_i3c_tm_sdr34_sdr4_low        (w_tm_sdr34_sdr4_low),
    .o_i3c_tm_sdr34_sdr3_low        (w_tm_sdr34_sdr3_low),
    .o_i3c_tm_fm_high               (w_tm_fm_high),
    .o_i3c_tm_fm_low                (w_tm_fm_low),
    .o_i3c_tm_fmp_high              (w_tm_fmp_high),
    .o_i3c_tm_fmp_low               (w_tm_fmp_low),
    .o_i3c_tm_sm_high               (w_tm_sm_high),
    .o_i3c_tm_sm_low                (w_tm_sm_low),
    .o_i3c_tm_start_cbp             (w_tm_start_cbp),
    .o_i3c_tm_start_cas             (w_tm_start_cas),
    .o_i3c_tm_data_i2c_hold         (w_tm_data_i2c_hold),
    .o_i3c_tm_data_smp_dly          (w_tm_data_smp_dly),
    .o_i3c_tm_data_pp_hold          (w_tm_data_pp_hold),
    .o_i3c_tm_free_aval             (w_tm_free_aval),
    .o_i3c_tm_free_free             (w_tm_free_free),
    .o_i3c_tm_idle_idle             (w_tm_idle_idle),
    .o_i3c_tm_str_limit             (w_tm_str_limit),
    .o_i3c_tm_hand_lock             (w_tm_hand_lock),
    .o_i3c_tm_hand_ovl              (w_tm_hand_ovl),
    .o_i3c_tm_test_wait             (w_tm_test_wait),
    .o_i3c_tm_tick_tick             (w_tm_tick_tick),
    .o_i3c_tm_stall_limit           (w_tm_stall_limit),
    .o_i3c_bt_ctrl_tid              (w_bt_ctrl_tid),
    .o_i3c_bt_ctrl_addr             (w_bt_ctrl_addr),
    .o_i3c_bt_ctrl_rate             (w_bt_ctrl_rate),
    .o_i3c_bt_ctrl_old_frm          (w_bt_ctrl_old_frm),
    .o_i3c_bt_ctrl_dly_off          (w_bt_ctrl_dly_off),
    .o_i3c_bt_ctrl_crc32            (w_bt_ctrl_crc32),
    .o_i3c_bt_ctrl_rnw              (w_bt_ctrl_rnw),
    .o_i3c_bt_ctrl_keep             (w_bt_ctrl_keep),
    .o_i3c_bt_ctrl_abort            (w_bt_ctrl_abort),
    .i_hw_clr_i3c_bt_ctrl_abort     (w_clr_bt_abort),
    .o_i3c_bt_ctrl_start            (w_bt_ctrl_start),
    .i_hw_clr_i3c_bt_ctrl_start     (w_clr_bt_start),
    .o_i3c_bt_cmd_byte3             (w_bt_cmd_byte3),
    .o_i3c_bt_cmd_byte2             (w_bt_cmd_byte2),
    .o_i3c_bt_cmd_byte1             (w_bt_cmd_byte1),
    .o_i3c_bt_cmd_byte0             (w_bt_cmd_byte0),
    .o_i3c_bt_len_len               (w_bt_len_len),
    .i_i3c_bt_sts_tid               (w_sts_bt[24:21]),
    .i_i3c_bt_sts_err               (w_sts_bt[20:17]),
    .i_i3c_bt_sts_busy              (w_sts_bt[16]),
    .i_i3c_bt_sts_len               (w_sts_bt[15:0]),
    .i_i3c_sfty_cap_mech            (w_sts_sfty_cap[9:2]),
    .i_i3c_sfty_cap_target          (w_sts_sfty_cap[1:0]),
    .o_i3c_sfty_ctrl_wdg            (w_sfty_ctrl_wdg),
    .i_hw_wdata_i3c_sfty_ctrl_wdg   (w_ld_sfty_wdg),
    .i_hw_we_i3c_sfty_ctrl_wdg      (w_we_sfty_lock),
    .o_i3c_sfty_ctrl_lock           (w_sfty_ctrl_lock),
    .i_hw_wdata_i3c_sfty_ctrl_lock  (1'b1),
    .i_hw_we_i3c_sfty_ctrl_lock     (w_we_sfty_lock),
    .o_i3c_sfty_en_mech             (w_sfty_en_mech),
    .i_hw_wdata_i3c_sfty_en_mech    (w_ld_sfty_en),
    .i_hw_we_i3c_sfty_en_mech       (w_we_sfty_lock),
    .o_i3c_sfty_sts_unf             (w_sfty_sts_unf),
    .i_hw_wdata_i3c_sfty_sts_unf    (1'b1),
    .i_hw_we_i3c_sfty_sts_unf       (w_we_sfty_sts[10]),
    .o_i3c_sfty_sts_cor             (w_sfty_sts_cor),
    .i_hw_wdata_i3c_sfty_sts_cor    (1'b1),
    .i_hw_we_i3c_sfty_sts_cor       (w_we_sfty_sts[9]),
    .o_i3c_sfty_sts_ovf             (w_sfty_sts_ovf),
    .i_hw_wdata_i3c_sfty_sts_ovf    (1'b1),
    .i_hw_we_i3c_sfty_sts_ovf       (w_we_sfty_sts[8]),
    .o_i3c_sfty_sts_wdg             (w_sfty_sts_wdg),
    .i_hw_wdata_i3c_sfty_sts_wdg    (1'b1),
    .i_hw_we_i3c_sfty_sts_wdg       (w_we_sfty_sts[7]),
    .o_i3c_sfty_sts_pad             (w_sfty_sts_pad),
    .i_hw_wdata_i3c_sfty_sts_pad    (1'b1),
    .i_hw_we_i3c_sfty_sts_pad       (w_we_sfty_sts[6]),
    .o_i3c_sfty_sts_chk             (w_sfty_sts_chk),
    .i_hw_wdata_i3c_sfty_sts_chk    (1'b1),
    .i_hw_we_i3c_sfty_sts_chk       (w_we_sfty_sts[5]),
    .o_i3c_sfty_sts_tlk             (w_sfty_sts_tlk),
    .i_hw_wdata_i3c_sfty_sts_tlk    (1'b1),
    .i_hw_we_i3c_sfty_sts_tlk       (w_we_sfty_sts[4]),
    .o_i3c_sfty_sts_lck             (w_sfty_sts_lck),
    .i_hw_wdata_i3c_sfty_sts_lck    (1'b1),
    .i_hw_we_i3c_sfty_sts_lck       (w_we_sfty_sts[3]),
    .o_i3c_sfty_sts_ecc             (w_sfty_sts_ecc),
    .i_hw_wdata_i3c_sfty_sts_ecc    (1'b1),
    .i_hw_we_i3c_sfty_sts_ecc       (w_we_sfty_sts[2]),
    .o_i3c_sfty_sts_csr             (w_sfty_sts_csr),
    .i_hw_wdata_i3c_sfty_sts_csr    (1'b1),
    .i_hw_we_i3c_sfty_sts_csr       (w_we_sfty_sts[1]),
    .o_i3c_sfty_sts_apb             (w_sfty_sts_apb),
    .i_hw_wdata_i3c_sfty_sts_apb    (1'b1),
    .i_hw_we_i3c_sfty_sts_apb       (w_we_sfty_sts[0]),
    .o_i3c_sfty_inj_key             (w_sfty_inj_key),
    .i_hw_clr_i3c_sfty_inj_key      (w_clr_sfty_inj),
    .o_i3c_sfty_inj_arm             (w_sfty_inj_arm),
    .i_hw_clr_i3c_sfty_inj_arm      (w_clr_sfty_inj),
    .o_i3c_sfty_inj_two             (w_sfty_inj_two),
    .o_i3c_sfty_inj_grp             (w_sfty_inj_grp),
    .o_i3c_sfty_inj_sel             (w_sfty_inj_sel),
    .i_i3c_sfty_inj_sts_refused     (w_sts_sfty_inj[2]),
    .i_i3c_sfty_inj_sts_done        (w_sts_sfty_inj[1]),
    .i_i3c_sfty_inj_sts_armed       (w_sts_sfty_inj[0]),
    .i_i3c_sfty_cnt_cor             (w_sts_sfty_cnt),
    .i_i3c_hci_ver_ver              (LPARA_HCI_VER),
    .o_i3c_hc_ctrl_bus_en           (w_hc_ctrl_bus_en),
    .i_hw_wdata_i3c_hc_ctrl_bus_en  (w_ld_bus_en),
    .i_hw_we_i3c_hc_ctrl_bus_en     (w_we_bus_en),
    .o_i3c_hc_ctrl_resume           (w_hc_ctrl_resume),
    .i_hw_wdata_i3c_hc_ctrl_resume  (1'b1),
    .i_hw_we_i3c_hc_ctrl_resume     (w_we_halted),
    .o_i3c_hc_ctrl_abort            (w_hc_ctrl_abort),
    .o_i3c_hc_ctrl_halt_to          (w_hc_ctrl_halt_to),
    .o_i3c_hc_ctrl_hj_nack          (w_hc_ctrl_hj_nack),
    .o_i3c_hc_ctrl_i2c_dev          (w_hc_ctrl_i2c_dev),
    .i_i3c_hc_ctrl_mode_sel         (PARA_EN_CTRL[0]),
    .i_i3c_hc_ctrl_big_end          (1'b0),
    .o_i3c_hc_ctrl_iba_inc          (w_hc_ctrl_iba_inc),
    .o_i3c_hc_addr_valid            (w_hc_addr_valid),
    .i_hw_wdata_i3c_hc_addr_valid   (w_ld_hc_addr[7]),
    .i_hw_we_i3c_hc_addr_valid      (w_we_hc_addr),
    .o_i3c_hc_addr_addr             (w_hc_addr_addr),
    .i_hw_wdata_i3c_hc_addr_addr    (w_ld_hc_addr[6:0]),
    .i_hw_we_i3c_hc_addr_addr       (w_we_hc_addr),
    .i_i3c_hc_cap_ccc_def           (PARA_EN_CTRL[0]),
    .i_i3c_hc_cap_hdr_ddr           (LPARA_CAP_CDDR[0]),
    .i_i3c_hc_cap_standby           (PARA_EN_HANDOFF[0]),
    .o_i3c_hc_rst_ibi               (w_hc_rst_ibi),
    .i_hw_wdata_i3c_hc_rst_ibi      (1'b0),
    .i_hw_we_i3c_hc_rst_ibi         (w_we_hc_rst[5]),
    .o_i3c_hc_rst_rx                (w_hc_rst_rx),
    .i_hw_wdata_i3c_hc_rst_rx       (1'b0),
    .i_hw_we_i3c_hc_rst_rx          (w_we_hc_rst[4]),
    .o_i3c_hc_rst_tx                (w_hc_rst_tx),
    .i_hw_wdata_i3c_hc_rst_tx       (1'b0),
    .i_hw_we_i3c_hc_rst_tx          (w_we_hc_rst[3]),
    .o_i3c_hc_rst_resp              (w_hc_rst_resp),
    .i_hw_wdata_i3c_hc_rst_resp     (1'b0),
    .i_hw_we_i3c_hc_rst_resp        (w_we_hc_rst[2]),
    .o_i3c_hc_rst_cmd               (w_hc_rst_cmd),
    .i_hw_wdata_i3c_hc_rst_cmd      (1'b0),
    .i_hw_we_i3c_hc_rst_cmd         (w_we_hc_rst[1]),
    .o_i3c_hc_rst_soft              (w_hc_rst_soft),
    .i_hw_wdata_i3c_hc_rst_soft     (1'b0),
    .i_hw_we_i3c_hc_rst_soft        (w_we_hc_rst[0]),
    .i_i3c_hc_state_own             (w_role_active),
    .o_i3c_hci_sts_seq_to           (w_hci_sts_seq_to),
    .i_hw_wdata_i3c_hci_sts_seq_to  (1'b1),
    .i_hw_we_i3c_hci_sts_seq_to     (w_we_hci_sts[3]),
    .o_i3c_hci_sts_seq_stl          (w_hci_sts_seq_stl),
    .i_hw_wdata_i3c_hci_sts_seq_stl (1'b1),
    .i_hw_we_i3c_hci_sts_seq_stl    (w_we_hci_sts[2]),
    .o_i3c_hci_sts_seq_can          (w_hci_sts_seq_can),
    .i_hw_wdata_i3c_hci_sts_seq_can (1'b1),
    .i_hw_we_i3c_hci_sts_seq_can    (w_we_hci_sts[1]),
    .o_i3c_hci_sts_int_err          (w_hci_sts_int_err),
    .i_hw_wdata_i3c_hci_sts_int_err (1'b1),
    .i_hw_we_i3c_hci_sts_int_err    (w_we_hci_sts[0]),
    .o_i3c_hci_sts_en_seq_to        (w_hci_sts_en_seq_to),
    .o_i3c_hci_sts_en_seq_stl       (w_hci_sts_en_seq_stl),
    .o_i3c_hci_sts_en_seq_can       (w_hci_sts_en_seq_can),
    .o_i3c_hci_sts_en_int_err       (w_hci_sts_en_int_err),
    .o_i3c_hci_sig_en_seq_to        (w_hci_sig_en_seq_to),
    .o_i3c_hci_sig_en_seq_stl       (w_hci_sig_en_seq_stl),
    .o_i3c_hci_sig_en_seq_can       (w_hci_sig_en_seq_can),
    .o_i3c_hci_sig_en_int_err       (w_hci_sig_en_int_err),
    .o_i3c_hci_frc_seq_to           (w_hci_frc_seq_to),
    .i_hw_clr_i3c_hci_frc_seq_to    (w_hci_frc_seq_to),
    .o_i3c_hci_frc_seq_stl          (w_hci_frc_seq_stl),
    .i_hw_clr_i3c_hci_frc_seq_stl   (w_hci_frc_seq_stl),
    .o_i3c_hci_frc_seq_can          (w_hci_frc_seq_can),
    .i_hw_clr_i3c_hci_frc_seq_can   (w_hci_frc_seq_can),
    .o_i3c_hci_frc_int_err          (w_hci_frc_int_err),
    .i_hw_clr_i3c_hci_frc_int_err   (w_hci_frc_int_err),
    .i_i3c_dat_ofs_ent_size         (4'h0),
    .i_i3c_dat_ofs_size             (LPARA_TBL_SIZE[6:0]),
    .i_i3c_dat_ofs_ofs              (LPARA_OFS_DAT[11:0]),
    .i_i3c_dct_ofs_ent_size         (4'h0),
    .o_i3c_dct_ofs_tbl_idx          (w_dct_ofs_tbl_idx),
    .i_hw_wdata_i3c_dct_ofs_tbl_idx (w_ld_tbl_idx),
    .i_hw_we_i3c_dct_ofs_tbl_idx    (w_we_tbl_idx),
    .i_i3c_dct_ofs_size             (LPARA_TBL_SIZE[6:0]),
    .i_i3c_dct_ofs_ofs              (LPARA_OFS_DCT[11:0]),
    .i_i3c_ring_ofs_ofs             (16'h0),
    .i_i3c_pio_ofs_ofs              (LPARA_OFS_PIO[15:0]),
    .i_i3c_ext_ofs_ofs              (LPARA_OFS_EXT[15:0]),
    .i_i3c_ctl_cmds_mipi            (LPARA_CTL_CMDS[14:0]),
    .i_i3c_ctl_cmds_icc             (PARA_EN_CTRL[0]),
    .o_i3c_ibi_ntf_ibi_rej          (w_ibi_ntf_ibi_rej),
    .o_i3c_ibi_ntf_crr_rej          (w_ibi_ntf_crr_rej),
    .o_i3c_ibi_ntf_hj_rej           (w_ibi_ntf_hj_rej),
    .o_i3c_cmd_port_data            (w_cmd_port_data),
    .i_hw_clr_i3c_cmd_port_data     (1'b0),
    .i_i3c_resp_port_data           (w_sts_resp_port),
    .o_i3c_data_port_data           (w_data_port_data),
    .i_hw_wdata_i3c_data_port_data  (w_ld_data_port),
    .i_hw_we_i3c_data_port_data     (w_we_data_port),
    .i_i3c_ibi_port_data            (w_sts_ibi_port),
    .o_i3c_que_thr_ibi_sts          (w_que_thr_ibi_sts),
    .o_i3c_que_thr_ibi_seg          (w_que_thr_ibi_seg),
    .o_i3c_que_thr_resp             (w_que_thr_resp),
    .o_i3c_que_thr_cmd              (w_que_thr_cmd),
    .o_i3c_buf_thr_rx_start         (w_buf_thr_rx_start),
    .o_i3c_buf_thr_tx_start         (w_buf_thr_tx_start),
    .o_i3c_buf_thr_rx               (w_buf_thr_rx),
    .o_i3c_buf_thr_tx               (w_buf_thr_tx),
    .i_i3c_que_size_tx              (LPARA_SIZE_TX[7:0]),
    .i_i3c_que_size_rx              (LPARA_SIZE_RX[7:0]),
    .i_i3c_que_size_ibi             (LPARA_SIZE_IBI[7:0]),
    .i_i3c_que_size_cmd_resp        (LPARA_SIZE_CMD[7:0]),
    .i_i3c_alt_size_resp_en         (LPARA_ALT_EN[0]),
    .i_i3c_alt_size_resp            (LPARA_ALT_SIZE[7:0]),
    .o_i3c_pio_sts_xfr_err          (w_pio_sts_xfr_err),
    .i_hw_wdata_i3c_pio_sts_xfr_err (1'b1),
    .i_hw_we_i3c_pio_sts_xfr_err    (w_we_pio_sts[1]),
    .o_i3c_pio_sts_xfr_abt          (w_pio_sts_xfr_abt),
    .i_hw_wdata_i3c_pio_sts_xfr_abt (1'b1),
    .i_hw_we_i3c_pio_sts_xfr_abt    (w_we_pio_sts[0]),
    .i_i3c_pio_sts_resp             (w_sts_pio_lvl[4]),
    .i_i3c_pio_sts_cmd              (w_sts_pio_lvl[3]),
    .i_i3c_pio_sts_ibi              (w_sts_pio_lvl[2]),
    .i_i3c_pio_sts_rx               (w_sts_pio_lvl[1]),
    .i_i3c_pio_sts_tx               (w_sts_pio_lvl[0]),
    .o_i3c_pio_sts_en_xfr_err       (w_pio_sts_en_xfr_err),
    .o_i3c_pio_sts_en_xfr_abt       (w_pio_sts_en_xfr_abt),
    .o_i3c_pio_sts_en_resp          (w_pio_sts_en_resp),
    .o_i3c_pio_sts_en_cmd           (w_pio_sts_en_cmd),
    .o_i3c_pio_sts_en_ibi           (w_pio_sts_en_ibi),
    .o_i3c_pio_sts_en_rx            (w_pio_sts_en_rx),
    .o_i3c_pio_sts_en_tx            (w_pio_sts_en_tx),
    .o_i3c_pio_sig_en_xfr_err       (w_pio_sig_en_xfr_err),
    .o_i3c_pio_sig_en_xfr_abt       (w_pio_sig_en_xfr_abt),
    .o_i3c_pio_sig_en_resp          (w_pio_sig_en_resp),
    .o_i3c_pio_sig_en_cmd           (w_pio_sig_en_cmd),
    .o_i3c_pio_sig_en_ibi           (w_pio_sig_en_ibi),
    .o_i3c_pio_sig_en_rx            (w_pio_sig_en_rx),
    .o_i3c_pio_sig_en_tx            (w_pio_sig_en_tx),
    .o_i3c_pio_frc_xfr_err          (w_pio_frc_xfr_err),
    .i_hw_clr_i3c_pio_frc_xfr_err   (w_pio_frc_xfr_err),
    .o_i3c_pio_frc_xfr_abt          (w_pio_frc_xfr_abt),
    .i_hw_clr_i3c_pio_frc_xfr_abt   (w_pio_frc_xfr_abt),
    .o_i3c_pio_frc_resp             (w_pio_frc_resp),
    .i_hw_clr_i3c_pio_frc_resp      (1'b0),
    .o_i3c_pio_frc_cmd              (w_pio_frc_cmd),
    .i_hw_clr_i3c_pio_frc_cmd       (1'b0),
    .o_i3c_pio_frc_ibi              (w_pio_frc_ibi),
    .i_hw_clr_i3c_pio_frc_ibi       (1'b0),
    .o_i3c_pio_frc_rx               (w_pio_frc_rx),
    .i_hw_clr_i3c_pio_frc_rx        (1'b0),
    .o_i3c_pio_frc_tx               (w_pio_frc_tx),
    .i_hw_clr_i3c_pio_frc_tx        (1'b0),
    .o_i3c_pio_ctrl_abort           (w_pio_ctrl_abort),
    .o_i3c_pio_ctrl_run             (w_pio_ctrl_run),
    .o_i3c_pio_ctrl_en              (w_pio_ctrl_en),
    .o_i3c_dat_i2c                  (w_dat_i2c),
    .o_i3c_dat_retry                (w_dat_retry),
    .o_i3c_dat_da_par               (w_dat_da_par),
    .o_i3c_dat_da                   (w_dat_da),
    .o_i3c_dat_crr_rej              (w_dat_crr_rej),
    .o_i3c_dat_ibi_rej              (w_dat_ibi_rej),
    .o_i3c_dat_ibi_pl               (w_dat_ibi_pl),
    .o_i3c_dat_sa                   (w_dat_sa),
    .i_i3c_dct_ph_pid               (w_sts_dct_ph),
    .i_i3c_dct_pl_pid               (w_sts_dct_pl),
    .i_i3c_dct_ch_bcr               (w_sts_dct_bcr),
    .i_i3c_dct_ch_dcr               (w_sts_dct_dcr),
    .i_i3c_dct_da_da                (w_sts_dct_da),
    .i_i3c_t_ext_len                (LPARA_LEN_T_EXT[15:0]),
    .i_i3c_t_ext_id                 (LPARA_ID_T_EXT[7:0]),
    .i_i3c_t_cap_sts_size           (LPARA_SIZE_MSG[7:0]),
    .i_i3c_t_cap_tx_size            (LPARA_SIZE_TTX[7:0]),
    .i_i3c_t_cap_rx_size            (LPARA_SIZE_TRX[7:0]),
    .o_i3c_t_ctrl_rx_rst            (w_t_ctrl_rx_rst),
    .i_hw_wdata_i3c_t_ctrl_rx_rst   (1'b0),
    .i_hw_we_i3c_t_ctrl_rx_rst      (w_we_tgt_rx_rst),
    .o_i3c_t_ctrl_tx_rst            (w_t_ctrl_tx_rst),
    .i_hw_wdata_i3c_t_ctrl_tx_rst   (1'b0),
    .i_hw_we_i3c_t_ctrl_tx_rst      (w_we_tgt_tx_rst),
    .o_i3c_t_ctrl_rx_dma            (w_t_ctrl_rx_dma),
    .o_i3c_t_ctrl_tx_dma            (w_t_ctrl_tx_dma),
    .o_i3c_t_ctrl_nack_all          (w_t_ctrl_nack_all),
    .o_i3c_t_ctrl_sts_max           (w_t_ctrl_sts_max),
    .o_i3c_t_ctrl_hj_en             (w_t_ctrl_hj_en),
    .o_i3c_t_ctrl_bt_en             (w_t_ctrl_bt_en),
    .o_i3c_t_ctrl_ddr_en            (w_t_ctrl_ddr_en),
    .o_i3c_t_ctrl_i2c_en            (w_t_ctrl_i2c_en),
    .o_i3c_t_ctrl_en                (w_t_ctrl_en),
    .i_i3c_t_sts_rst_act            (w_csr_rst_act),
    .i_i3c_t_sts_act_sts            (w_csr_act_sts),
    .i_i3c_t_sts_hdr_mode           (w_csr_hdr_mode),
    .i_i3c_t_sts_hj_on              (w_csr_hj_on),
    .i_i3c_t_sts_crr_on             (w_csr_crr_on),
    .i_i3c_t_sts_ibi_on             (w_csr_ibi_on),
    .i_i3c_t_sts_act                (w_csr_act),
    .i_i3c_t_sts_busy               (w_csr_busy),
    .o_i3c_t_max_mrl                (w_t_max_mrl),
    .i_hw_wdata_i3c_t_max_mrl       (w_ld_tgt_max[31:16]),
    .i_hw_we_i3c_t_max_mrl          (w_we_tgt_max),
    .o_i3c_t_max_mwl                (w_t_max_mwl),
    .i_hw_wdata_i3c_t_max_mwl       (w_ld_tgt_max[15:0]),
    .i_hw_we_i3c_t_max_mwl          (w_we_tgt_max),
    .o_i3c_t_speed_ibi_len          (w_t_speed_ibi_len),
    .o_i3c_t_speed_turn             (w_t_speed_turn),
    .o_i3c_t_speed_rd_max           (w_t_speed_rd_max),
    .o_i3c_t_speed_wr_max           (w_t_speed_wr_max),
    .o_i3c_t_gsts_vendor            (w_t_gsts_vendor),
    .o_i3c_t_gsts_act_mode          (w_t_gsts_act_mode),
    .o_i3c_t_gsts_pend              (w_t_gsts_pend),
    .o_i3c_t_rst_per_req            (w_t_rst_per_req),
    .i_hw_wdata_i3c_t_rst_per_req   (1'b1),
    .i_hw_we_i3c_t_rst_per_req      (w_csr_per_req_we),
    .o_i3c_t_rst_chip_time          (w_t_rst_chip_time),
    .o_i3c_t_rst_per_time           (w_t_rst_per_time),
    .i_i3c_t_addr_da_vld            (w_csr_da_vld[PARA_VTGT_NUM-1:0]),
    .i_i3c_t_addr_da                (w_csr_da[PARA_VTGT_NUM-1:0]),
    .o_i3c_t_addr_vt_en             (w_t_addr_vt_en),
    .o_i3c_t_addr_sa_vld            (w_t_addr_sa_vld),
    .o_i3c_t_addr_sa                (w_t_addr_sa),
    .o_i3c_t_char_bcr               (w_t_char_bcr),
    .o_i3c_t_char_dcr               (w_t_char_dcr),
    .o_i3c_t_pidh_pid               (w_t_pidh_pid),
    .o_i3c_t_pidl_pid               (w_t_pidl_pid),
    .o_i3c_t_req_mdb                (w_t_req_mdb),
    .o_i3c_t_req_plen               (w_t_req_plen),
    .o_i3c_t_req_vt                 (w_t_req_vt),
    .o_i3c_t_req_type               (w_t_req_type),
    .o_i3c_t_req_cancel             (w_t_req_cancel),
    .i_hw_clr_i3c_t_req_cancel      (w_t_req_cancel),
    .o_i3c_t_req_start              (w_t_req_start),
    .i_hw_clr_i3c_t_req_start       (w_t_req_start),
    .o_i3c_t_req_dat_data           (w_t_req_dat_data),
    .i_i3c_t_req_sts_result         (w_csr_req_result),
    .i_i3c_t_req_sts_pend           (w_csr_req_pend),
    .o_i3c_t_tx_msg_vt              (w_t_tx_msg_vt),
    .i_hw_clr_i3c_t_tx_msg_vt       (1'b0),
    .o_i3c_t_tx_msg_len             (w_t_tx_msg_len),
    .i_hw_clr_i3c_t_tx_msg_len      (1'b0),
    .o_i3c_t_tx_port_data           (w_t_tx_port_data),
    .i_hw_clr_i3c_t_tx_port_data    (1'b0),
    .i_i3c_t_rx_port_data           (w_sts_tgt_rx_port),
    .i_i3c_t_msg_valid              (w_sts_tgt_msg[31]),
    .i_i3c_t_msg_err                (w_sts_tgt_msg[30:28]),
    .i_i3c_t_msg_type               (w_sts_tgt_msg[27:24]),
    .i_i3c_t_msg_vt                 (w_sts_tgt_msg[22:20]),
    .i_i3c_t_msg_len                (w_sts_tgt_msg[15:0]),
    .i_i3c_t_cmd_byte3              (w_sts_tgt_cmd[31:24]),
    .i_i3c_t_cmd_byte2              (w_sts_tgt_cmd[23:16]),
    .i_i3c_t_cmd_byte1              (w_sts_tgt_cmd[15:8]),
    .i_i3c_t_cmd_byte0              (w_sts_tgt_cmd[7:0]),
    .o_i3c_t_thr_rx                 (w_t_thr_rx),
    .o_i3c_t_thr_tx                 (w_t_thr_tx),
    .i_i3c_t_lvl_msg                (w_sts_tgt_lvl[19:16]),
    .i_i3c_t_lvl_tx_free            (w_sts_tgt_lvl[15:8]),
    .i_i3c_t_lvl_rx                 (w_sts_tgt_lvl[7:0]),
    .o_i3c_t_irq_raw_crc            (w_t_irq_raw_crc),
    .i_hw_wdata_i3c_t_irq_raw_crc   (1'b1),
    .i_hw_we_i3c_t_irq_raw_crc      (w_we_tgt_irq_raw[13]),
    .o_i3c_t_irq_raw_par            (w_t_irq_raw_par),
    .i_hw_wdata_i3c_t_irq_raw_par   (1'b1),
    .i_hw_we_i3c_t_irq_raw_par      (w_we_tgt_irq_raw[12]),
    .o_i3c_t_irq_raw_unf            (w_t_irq_raw_unf),
    .i_hw_wdata_i3c_t_irq_raw_unf   (1'b1),
    .i_hw_we_i3c_t_irq_raw_unf      (w_we_tgt_irq_raw[11]),
    .o_i3c_t_irq_raw_ovf            (w_t_irq_raw_ovf),
    .i_hw_wdata_i3c_t_irq_raw_ovf   (1'b1),
    .i_hw_we_i3c_t_irq_raw_ovf      (w_we_tgt_irq_raw[10]),
    .o_i3c_t_irq_raw_crst           (w_t_irq_raw_crst),
    .i_hw_wdata_i3c_t_irq_raw_crst  (1'b1),
    .i_hw_we_i3c_t_irq_raw_crst     (w_we_tgt_irq_raw[9]),
    .o_i3c_t_irq_raw_prst           (w_t_irq_raw_prst),
    .i_hw_wdata_i3c_t_irq_raw_prst  (1'b1),
    .i_hw_we_i3c_t_irq_raw_prst     (w_we_tgt_irq_raw[8]),
    .o_i3c_t_irq_raw_ccc            (w_t_irq_raw_ccc),
    .i_hw_wdata_i3c_t_irq_raw_ccc   (1'b1),
    .i_hw_we_i3c_t_irq_raw_ccc      (w_we_tgt_irq_raw[7]),
    .o_i3c_t_irq_raw_group          (w_t_irq_raw_group),
    .i_hw_wdata_i3c_t_irq_raw_group (1'b1),
    .i_hw_we_i3c_t_irq_raw_group    (w_we_tgt_irq_raw[6]),
    .o_i3c_t_irq_raw_addr           (w_t_irq_raw_addr),
    .i_hw_wdata_i3c_t_irq_raw_addr  (1'b1),
    .i_hw_we_i3c_t_irq_raw_addr     (w_we_tgt_irq_raw[5]),
    .o_i3c_t_irq_raw_hj             (w_t_irq_raw_hj),
    .i_hw_wdata_i3c_t_irq_raw_hj    (1'b1),
    .i_hw_we_i3c_t_irq_raw_hj       (w_we_tgt_irq_raw[4]),
    .o_i3c_t_irq_raw_req            (w_t_irq_raw_req),
    .i_hw_wdata_i3c_t_irq_raw_req   (1'b1),
    .i_hw_we_i3c_t_irq_raw_req      (w_we_tgt_irq_raw[3]),
    .o_i3c_t_irq_raw_msg            (w_t_irq_raw_msg),
    .i_hw_wdata_i3c_t_irq_raw_msg   (1'b1),
    .i_hw_we_i3c_t_irq_raw_msg      (w_we_tgt_irq_raw[2]),
    .o_i3c_t_irq_raw_txthr          (w_t_irq_raw_txthr),
    .i_hw_wdata_i3c_t_irq_raw_txthr (1'b1),
    .i_hw_we_i3c_t_irq_raw_txthr    (w_we_tgt_irq_raw[1]),
    .o_i3c_t_irq_raw_rxthr          (w_t_irq_raw_rxthr),
    .i_hw_wdata_i3c_t_irq_raw_rxthr (1'b1),
    .i_hw_we_i3c_t_irq_raw_rxthr    (w_we_tgt_irq_raw[0]),
    .o_i3c_t_irq_en_crc             (w_t_irq_en_crc),
    .o_i3c_t_irq_en_par             (w_t_irq_en_par),
    .o_i3c_t_irq_en_unf             (w_t_irq_en_unf),
    .o_i3c_t_irq_en_ovf             (w_t_irq_en_ovf),
    .o_i3c_t_irq_en_crst            (w_t_irq_en_crst),
    .o_i3c_t_irq_en_prst            (w_t_irq_en_prst),
    .o_i3c_t_irq_en_ccc             (w_t_irq_en_ccc),
    .o_i3c_t_irq_en_group           (w_t_irq_en_group),
    .o_i3c_t_irq_en_addr            (w_t_irq_en_addr),
    .o_i3c_t_irq_en_hj              (w_t_irq_en_hj),
    .o_i3c_t_irq_en_req             (w_t_irq_en_req),
    .o_i3c_t_irq_en_msg             (w_t_irq_en_msg),
    .o_i3c_t_irq_en_txthr           (w_t_irq_en_txthr),
    .o_i3c_t_irq_en_rxthr           (w_t_irq_en_rxthr),
    .o_i3c_t_irq_inj_crc            (w_t_irq_inj_crc),
    .o_i3c_t_irq_inj_par            (w_t_irq_inj_par),
    .o_i3c_t_irq_inj_unf            (w_t_irq_inj_unf),
    .o_i3c_t_irq_inj_ovf            (w_t_irq_inj_ovf),
    .o_i3c_t_irq_inj_crst           (w_t_irq_inj_crst),
    .o_i3c_t_irq_inj_prst           (w_t_irq_inj_prst),
    .o_i3c_t_irq_inj_ccc            (w_t_irq_inj_ccc),
    .o_i3c_t_irq_inj_group          (w_t_irq_inj_group),
    .o_i3c_t_irq_inj_addr           (w_t_irq_inj_addr),
    .o_i3c_t_irq_inj_hj             (w_t_irq_inj_hj),
    .o_i3c_t_irq_inj_req            (w_t_irq_inj_req),
    .o_i3c_t_irq_inj_msg            (w_t_irq_inj_msg),
    .o_i3c_t_irq_inj_txthr          (w_t_irq_inj_txthr),
    .o_i3c_t_irq_inj_rxthr          (w_t_irq_inj_rxthr),
    .i_i3c_t_irq_sts_crc            (w_sts_tgt_irq[13]),
    .i_i3c_t_irq_sts_par            (w_sts_tgt_irq[12]),
    .i_i3c_t_irq_sts_unf            (w_sts_tgt_irq[11]),
    .i_i3c_t_irq_sts_ovf            (w_sts_tgt_irq[10]),
    .i_i3c_t_irq_sts_crst           (w_sts_tgt_irq[9]),
    .i_i3c_t_irq_sts_prst           (w_sts_tgt_irq[8]),
    .i_i3c_t_irq_sts_ccc            (w_sts_tgt_irq[7]),
    .i_i3c_t_irq_sts_group          (w_sts_tgt_irq[6]),
    .i_i3c_t_irq_sts_addr           (w_sts_tgt_irq[5]),
    .i_i3c_t_irq_sts_hj             (w_sts_tgt_irq[4]),
    .i_i3c_t_irq_sts_req            (w_sts_tgt_irq[3]),
    .i_i3c_t_irq_sts_msg            (w_sts_tgt_irq[2]),
    .i_i3c_t_irq_sts_txthr          (w_sts_tgt_irq[1]),
    .i_i3c_t_irq_sts_rxthr          (w_sts_tgt_irq[0]),
    .i_i3c_t_grp_valid              (w_csr_grp_vld[LPARA_GRP_CNT-1:0]),
    .i_i3c_t_grp_addr               (w_csr_grp[LPARA_GRP_CNT-1:0]),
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
    .i_i3c_dbg_que_ibi_cnt          (w_sts_dbg_que[28:24]),
    .i_i3c_dbg_que_ibi              (w_sts_dbg_que[23:16]),
    .i_i3c_dbg_que_resp             (w_sts_dbg_que[15:8]),
    .i_i3c_dbg_que_cmd_free         (w_sts_dbg_que[7:0]),
    .i_i3c_dbg_buf_rx               (w_sts_dbg_buf[15:8]),
    .i_i3c_dbg_buf_tx_free          (w_sts_dbg_buf[7:0]),
    .i_i3c_dbg_state_tid            (w_sts_tid),
    .i_i3c_dbg_state_state          (w_sts_state),
    .i_i3c_dbg_state_xfer           (w_sts_xfer),
    .i_i3c_dbg_state_sda            (w_sda_sync),
    .i_i3c_dbg_state_scl            (w_scl_sync),
    .i_i3c_dbg_err_ce2              (w_sts_ce2),
    .i_i3c_sc_ext_len               (LPARA_LEN_SC[15:0]),
    .i_i3c_sc_ext_id                (LPARA_ID_SC[7:0]),
    .o_i3c_sc_ctrl_en               (w_sc_ctrl_en),
    .o_i3c_sc_ctrl_rst_chip         (w_sc_ctrl_rst_chip),
    .o_i3c_sc_ctrl_daa_ent          (w_sc_ctrl_daa_ent),
    .o_i3c_sc_ctrl_daa_dasa         (w_sc_ctrl_daa_dasa),
    .o_i3c_sc_ctrl_daa_aasa         (w_sc_ctrl_daa_aasa),
    .o_i3c_sc_ctrl_xact_en          (w_sc_ctrl_xact_en),
    .o_i3c_sc_ctrl_crr_send         (w_sc_ctrl_crr_send),
    .i_hw_clr_i3c_sc_ctrl_crr_send  (w_sc_ctrl_crr_send),
    .o_i3c_sc_ctrl_slept            (w_sc_ctrl_slept),
    .i_hw_wdata_i3c_sc_ctrl_slept   (1'b0),
    .i_hw_we_i3c_sc_ctrl_slept      (1'b0),
    .o_i3c_sc_ctrl_prime            (w_sc_ctrl_prime),
    .o_i3c_sc_ctrl_acr_op           (w_sc_ctrl_acr_op),
    .i_hw_wdata_i3c_sc_ctrl_acr_op  (1'b1),
    .i_hw_we_i3c_sc_ctrl_acr_op     (w_we_acr_op),
    .o_i3c_sc_ctrl_dly_nak          (w_sc_ctrl_dly_nak),
    .i_hw_wdata_i3c_sc_ctrl_dly_nak (1'b1),
    .i_hw_we_i3c_sc_ctrl_dly_nak    (w_csr_dly_nak_we),
    .o_i3c_sc_ctrl_rx_nak           (w_sc_ctrl_rx_nak),
    .i_hw_wdata_i3c_sc_ctrl_rx_nak  (1'b1),
    .i_hw_we_i3c_sc_ctrl_rx_nak     (w_csr_rx_nak_we),
    .i_i3c_sc_addr_da_vld           (w_sc_da_vld),
    .i_i3c_sc_addr_da               (w_csr_da[0]),
    .o_i3c_sc_addr_sa_vld           (w_sc_addr_sa_vld),
    .o_i3c_sc_addr_sa               (w_sc_addr_sa),
    .i_i3c_sc_cap_ent               (PARA_EN_HANDOFF[0]),
    .i_i3c_sc_cap_dasa              (PARA_EN_HANDOFF[0]),
    .i_i3c_sc_cap_aasa              (PARA_EN_HANDOFF[0]),
    .i_i3c_sc_cap_xact              (PARA_EN_HANDOFF[0]),
    .i_i3c_sc_cap_crr               (PARA_EN_HANDOFF[0]),
    .i_i3c_sc_sts_hj_done           (w_csr_sc_hj_done),
    .i_i3c_sc_sts_crr               (w_csr_sc_crr),
    .i_i3c_sc_sts_own               (w_role_active),
    .i_i3c_sc_char_bcr_fix          (LPARA_BCR_FIX[2:0]),
    .o_i3c_sc_char_bcr_var          (w_sc_char_bcr_var),
    .o_i3c_sc_char_dcr              (w_sc_char_dcr),
    .o_i3c_sc_char_pid_hi           (w_sc_char_pid_hi),
    .o_i3c_sc_pid_pid               (w_sc_pid_pid),
    .o_i3c_sc_int_da_err            (w_sc_int_da_err),
    .i_hw_wdata_i3c_sc_int_da_err   (1'b1),
    .i_hw_we_i3c_sc_int_da_err      (w_we_sc_int[12]),
    .o_i3c_sc_int_ccc_nak           (w_sc_int_ccc_nak),
    .i_hw_wdata_i3c_sc_int_ccc_nak  (1'b1),
    .i_hw_we_i3c_sc_int_ccc_nak     (w_we_sc_int[11]),
    .o_i3c_sc_int_ccc_mod           (w_sc_int_ccc_mod),
    .i_hw_wdata_i3c_sc_int_ccc_mod  (1'b1),
    .i_hw_we_i3c_sc_int_ccc_mod     (w_we_sc_int[10]),
    .o_i3c_sc_int_rst_act           (w_sc_int_rst_act),
    .i_hw_wdata_i3c_sc_int_rst_act  (1'b1),
    .i_hw_we_i3c_sc_int_rst_act     (w_we_sc_int[9]),
    .o_i3c_sc_int_acc_err           (w_sc_int_acc_err),
    .i_hw_wdata_i3c_sc_int_acc_err  (1'b1),
    .i_hw_we_i3c_sc_int_acc_err     (w_we_sc_int[8]),
    .o_i3c_sc_int_acc_ok            (w_sc_int_acc_ok),
    .i_hw_wdata_i3c_sc_int_acc_ok   (1'b1),
    .i_hw_we_i3c_sc_int_acc_ok      (w_we_sc_int[7]),
    .o_i3c_sc_int_acc_nak           (w_sc_int_acc_nak),
    .i_hw_wdata_i3c_sc_int_acc_nak  (1'b1),
    .i_hw_we_i3c_sc_int_acc_nak     (w_we_sc_int[6]),
    .o_i3c_sc_int_da_chg            (w_sc_int_da_chg),
    .i_hw_wdata_i3c_sc_int_da_chg   (1'b1),
    .i_hw_we_i3c_sc_int_da_chg      (w_we_sc_int[5]),
    .o_i3c_sc_int_crr               (w_sc_int_crr),
    .i_hw_wdata_i3c_sc_int_crr      (1'b1),
    .i_hw_we_i3c_sc_int_crr         (w_we_sc_int[4]),
    .o_i3c_sc_int_ho_ce3            (w_sc_int_ho_ce3),
    .i_hw_wdata_i3c_sc_int_ho_ce3   (1'b1),
    .i_hw_we_i3c_sc_int_ho_ce3      (w_we_sc_int[3]),
    .o_i3c_sc_int_ho_err            (w_sc_int_ho_err),
    .i_hw_wdata_i3c_sc_int_ho_err   (1'b1),
    .i_hw_we_i3c_sc_int_ho_err      (w_we_sc_int[2]),
    .o_i3c_sc_int_ho_prim           (w_sc_int_ho_prim),
    .i_hw_wdata_i3c_sc_int_ho_prim  (1'b1),
    .i_hw_we_i3c_sc_int_ho_prim     (w_we_sc_int[1]),
    .o_i3c_sc_int_ho_rem            (w_sc_int_ho_rem),
    .i_hw_wdata_i3c_sc_int_ho_rem   (1'b1),
    .i_hw_we_i3c_sc_int_ho_rem      (w_we_sc_int[0]),
    .o_i3c_sc_int_en_da_err         (w_sc_int_en_da_err),
    .o_i3c_sc_int_en_ccc_nak        (w_sc_int_en_ccc_nak),
    .o_i3c_sc_int_en_ccc_mod        (w_sc_int_en_ccc_mod),
    .o_i3c_sc_int_en_rst_act        (w_sc_int_en_rst_act),
    .o_i3c_sc_int_en_acc_err        (w_sc_int_en_acc_err),
    .o_i3c_sc_int_en_acc_ok         (w_sc_int_en_acc_ok),
    .o_i3c_sc_int_en_acc_nak        (w_sc_int_en_acc_nak),
    .o_i3c_sc_int_en_da_chg         (w_sc_int_en_da_chg),
    .o_i3c_sc_int_en_crr            (w_sc_int_en_crr),
    .o_i3c_sc_int_en_ho_ce3         (w_sc_int_en_ho_ce3),
    .o_i3c_sc_int_en_ho_err         (w_sc_int_en_ho_err),
    .o_i3c_sc_int_en_ho_prim        (w_sc_int_en_ho_prim),
    .o_i3c_sc_int_en_ho_rem         (w_sc_int_en_ho_rem),
    .o_i3c_sc_frc_da_err            (w_sc_frc_da_err),
    .i_hw_clr_i3c_sc_frc_da_err     (w_sc_frc_da_err),
    .o_i3c_sc_frc_ccc_nak           (w_sc_frc_ccc_nak),
    .i_hw_clr_i3c_sc_frc_ccc_nak    (w_sc_frc_ccc_nak),
    .o_i3c_sc_frc_ccc_mod           (w_sc_frc_ccc_mod),
    .i_hw_clr_i3c_sc_frc_ccc_mod    (w_sc_frc_ccc_mod),
    .o_i3c_sc_frc_rst_act           (w_sc_frc_rst_act),
    .i_hw_clr_i3c_sc_frc_rst_act    (w_sc_frc_rst_act),
    .o_i3c_sc_frc_acc_err           (w_sc_frc_acc_err),
    .i_hw_clr_i3c_sc_frc_acc_err    (w_sc_frc_acc_err),
    .o_i3c_sc_frc_acc_ok            (w_sc_frc_acc_ok),
    .i_hw_clr_i3c_sc_frc_acc_ok     (w_sc_frc_acc_ok),
    .o_i3c_sc_frc_acc_nak           (w_sc_frc_acc_nak),
    .i_hw_clr_i3c_sc_frc_acc_nak    (w_sc_frc_acc_nak),
    .o_i3c_sc_frc_da_chg            (w_sc_frc_da_chg),
    .i_hw_clr_i3c_sc_frc_da_chg     (w_sc_frc_da_chg),
    .o_i3c_sc_frc_crr               (w_sc_frc_crr),
    .i_hw_clr_i3c_sc_frc_crr        (w_sc_frc_crr),
    .o_i3c_sc_frc_ho_ce3            (w_sc_frc_ho_ce3),
    .i_hw_clr_i3c_sc_frc_ho_ce3     (w_sc_frc_ho_ce3),
    .o_i3c_sc_frc_ho_err            (w_sc_frc_ho_err),
    .i_hw_clr_i3c_sc_frc_ho_err     (w_sc_frc_ho_err),
    .o_i3c_sc_frc_ho_prim           (w_sc_frc_ho_prim),
    .i_hw_clr_i3c_sc_frc_ho_prim    (w_sc_frc_ho_prim),
    .o_i3c_sc_frc_ho_rem            (w_sc_frc_ho_rem),
    .i_hw_clr_i3c_sc_frc_ho_rem     (w_sc_frc_ho_rem),
    .o_i3c_sc_gcap_byte2            (w_sc_gcap_byte2),
    .o_i3c_sc_gcap_byte1            (w_sc_gcap_byte1),
    .o_i3c_sc_rsta_clr_da           (w_sc_rsta_clr_da),
    .o_i3c_sc_rsta_chip_time        (w_sc_rsta_chip_time),
    .o_i3c_sc_rsta_per_time         (w_sc_rsta_per_time),
    .i_i3c_sc_rsta_action           (w_csr_sc_action),
    .i_i3c_end_ext_len              (LPARA_LEN_END[15:0]),
    .i_i3c_end_ext_id               (8'h0)
  );

  // Queues, tables, interrupts and DMA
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
    .PARA_ECC          (LPARA_ECC)
  ) u_host (
    .i_clk_core        (i_clk_core),
    .i_rst_n_core      (i_rst_n_core),
    .i_reg_wr_en       (w_reg_wr_en),
    .i_reg_wr_addr     (w_reg_wr_addr),
    .i_reg_rd_en       (w_reg_rd_en),
    .i_reg_rd_addr     (w_reg_rd_addr),
    .i_cfg_cmd_port    (w_cmd_port_data),
    .i_cfg_data_port   (w_data_port_data),
    .o_we_data_port    (w_we_data_port),
    .o_ld_data_port    (w_ld_data_port),
    .i_cfg_tgt_tx_port (w_t_tx_port_data),
    .o_sts_resp_port   (w_sts_resp_port),
    .o_sts_ibi_port    (w_sts_ibi_port),
    .o_sts_tgt_rx_port (w_sts_tgt_rx_port),
    .o_sts_tgt_msg     (w_sts_tgt_msg),
    .o_sts_tgt_cmd     (w_sts_tgt_cmd),
    .i_cfg_pio_en      (w_pio_ctrl_en),
    .i_cfg_bus_en      (w_hc_ctrl_bus_en),
    .o_we_bus_en       (w_we_bus_en),
    .o_ld_bus_en       (w_ld_bus_en),
    .i_cfg_tgt_en      (w_t_ctrl_en),
    .i_cfg_sc_en       (w_sc_ctrl_en),
    .i_cfg_hc_rst      ({w_hc_rst_ibi, w_hc_rst_rx, w_hc_rst_tx, w_hc_rst_resp, w_hc_rst_cmd, w_hc_rst_soft}),
    .o_we_hc_rst       (w_we_hc_rst),
    .i_cfg_tgt_rx_rst  (w_t_ctrl_rx_rst),
    .i_cfg_tgt_tx_rst  (w_t_ctrl_tx_rst),
    .o_we_tgt_rx_rst   (w_we_tgt_rx_rst),
    .o_we_tgt_tx_rst   (w_we_tgt_tx_rst),
    .i_cfg_que_thr     ({w_que_thr_ibi_sts, w_que_thr_resp, w_que_thr_cmd}),
    .i_cfg_buf_thr     ({w_buf_thr_rx_start, w_buf_thr_tx_start, w_buf_thr_rx, w_buf_thr_tx}),
    .i_cfg_tgt_thr     ({w_t_thr_rx, w_t_thr_tx}),
    .i_cfg_dma_en      ({w_t_ctrl_rx_dma, w_t_ctrl_tx_dma, w_dma_ctrl_rx_en, w_dma_ctrl_tx_en}),
    .i_cfg_irq_raw     ({w_irq_raw_ver_err, w_irq_raw_str_to, w_irq_raw_arb_los, w_irq_raw_bt_err, w_irq_raw_bt_done}),
    .i_cfg_irq_en      ({w_irq_en_ver_err, w_irq_en_str_to, w_irq_en_arb_los, w_irq_en_bt_err, w_irq_en_bt_done}),
    .i_cfg_irq_inj     ({w_irq_inj_ver_err, w_irq_inj_str_to, w_irq_inj_arb_los, w_irq_inj_bt_err, w_irq_inj_bt_done}),
    .o_we_irq_raw      (w_we_irq_raw),
    .o_sts_irq         (w_sts_irq),
    .i_cfg_hci_sts     ({w_hci_sts_seq_to, w_hci_sts_seq_stl, w_hci_sts_seq_can, w_hci_sts_int_err}),
    .i_cfg_hci_sts_en  ({w_hci_sts_en_seq_to, w_hci_sts_en_seq_stl, w_hci_sts_en_seq_can, w_hci_sts_en_int_err}),
    .i_cfg_hci_sig_en  ({w_hci_sig_en_seq_to, w_hci_sig_en_seq_stl, w_hci_sig_en_seq_can, w_hci_sig_en_int_err}),
    .i_cfg_hci_frc     ({w_hci_frc_seq_to, w_hci_frc_seq_stl, w_hci_frc_seq_can, w_hci_frc_int_err}),
    .o_we_hci_sts      (w_we_hci_sts),
    .i_cfg_pio_sts     ({w_pio_sts_xfr_err, w_pio_sts_xfr_abt}),
    .i_cfg_pio_sts_en  ({w_pio_sts_en_xfr_err, w_pio_sts_en_xfr_abt, w_pio_sts_en_resp, w_pio_sts_en_cmd, w_pio_sts_en_ibi, w_pio_sts_en_rx, w_pio_sts_en_tx}),
    .i_cfg_pio_sig_en  ({w_pio_sig_en_xfr_err, w_pio_sig_en_xfr_abt, w_pio_sig_en_resp, w_pio_sig_en_cmd, w_pio_sig_en_ibi, w_pio_sig_en_rx, w_pio_sig_en_tx}),
    .i_cfg_pio_frc     ({w_pio_frc_xfr_err, w_pio_frc_xfr_abt, w_pio_frc_resp, w_pio_frc_cmd, w_pio_frc_ibi, w_pio_frc_rx, w_pio_frc_tx}),
    .o_we_pio_sts      (w_we_pio_sts),
    .o_sts_pio_lvl     (w_sts_pio_lvl),
    .i_cfg_sc_int      ({w_sc_int_da_err, w_sc_int_ccc_nak, w_sc_int_ccc_mod, w_sc_int_rst_act, w_sc_int_acc_err, w_sc_int_acc_ok, w_sc_int_acc_nak, w_sc_int_da_chg, w_sc_int_crr, w_sc_int_ho_ce3, w_sc_int_ho_err, w_sc_int_ho_prim, w_sc_int_ho_rem}),
    .i_cfg_sc_int_en   ({w_sc_int_en_da_err, w_sc_int_en_ccc_nak, w_sc_int_en_ccc_mod, w_sc_int_en_rst_act, w_sc_int_en_acc_err, w_sc_int_en_acc_ok, w_sc_int_en_acc_nak, w_sc_int_en_da_chg, w_sc_int_en_crr, w_sc_int_en_ho_ce3, w_sc_int_en_ho_err, w_sc_int_en_ho_prim, w_sc_int_en_ho_rem}),
    .i_cfg_sc_frc      ({w_sc_frc_da_err, w_sc_frc_ccc_nak, w_sc_frc_ccc_mod, w_sc_frc_rst_act, w_sc_frc_acc_err, w_sc_frc_acc_ok, w_sc_frc_acc_nak, w_sc_frc_da_chg, w_sc_frc_crr, w_sc_frc_ho_ce3, w_sc_frc_ho_err, w_sc_frc_ho_prim, w_sc_frc_ho_rem}),
    .o_we_sc_int       (w_we_sc_int),
    .i_cfg_tgt_irq_raw ({w_t_irq_raw_crc, w_t_irq_raw_par, w_t_irq_raw_unf, w_t_irq_raw_ovf, w_t_irq_raw_crst, w_t_irq_raw_prst, w_t_irq_raw_ccc, w_t_irq_raw_group, w_t_irq_raw_addr, w_t_irq_raw_hj, w_t_irq_raw_req, w_t_irq_raw_msg, w_t_irq_raw_txthr, w_t_irq_raw_rxthr}),
    .i_cfg_tgt_irq_en  ({w_t_irq_en_crc, w_t_irq_en_par, w_t_irq_en_unf, w_t_irq_en_ovf, w_t_irq_en_crst, w_t_irq_en_prst, w_t_irq_en_ccc, w_t_irq_en_group, w_t_irq_en_addr, w_t_irq_en_hj, w_t_irq_en_req, w_t_irq_en_msg, w_t_irq_en_txthr, w_t_irq_en_rxthr}),
    .i_cfg_tgt_irq_inj ({w_t_irq_inj_crc, w_t_irq_inj_par, w_t_irq_inj_unf, w_t_irq_inj_ovf, w_t_irq_inj_crst, w_t_irq_inj_prst, w_t_irq_inj_ccc, w_t_irq_inj_group, w_t_irq_inj_addr, w_t_irq_inj_hj, w_t_irq_inj_req, w_t_irq_inj_msg, w_t_irq_inj_txthr, w_t_irq_inj_rxthr}),
    .o_we_tgt_irq_raw  (w_we_tgt_irq_raw),
    .o_sts_tgt_irq     (w_sts_tgt_irq),
    .o_sts_dbg_que     (w_sts_dbg_que),
    .o_sts_dbg_buf     (w_sts_dbg_buf),
    .o_sts_tgt_lvl     (w_sts_tgt_lvl),
    .i_cfg_ver_sel     (w_config_ver_sel),
    .o_ver_eff         (w_ver_eff),
    .i_cfg_tgt_ddr_en  (w_t_ctrl_ddr_en),
    .i_cfg_tgt_bt_en   (w_t_ctrl_bt_en),
    .o_tgt_ddr_en      (w_tgt_ddr_en),
    .o_tgt_bt_en       (w_tgt_bt_en),
    .i_cfg_dat_i2c     (w_dat_i2c),
    .i_cfg_dat_retry   (w_dat_retry),
    .i_cfg_dat_da_par  (w_dat_da_par),
    .i_cfg_dat_da      (w_dat_da),
    .i_cfg_dat_crr_rej (w_dat_crr_rej),
    .i_cfg_dat_ibi_rej (w_dat_ibi_rej),
    .i_cfg_dat_ibi_pl  (w_dat_ibi_pl),
    .i_cfg_dat_sa      (w_dat_sa),
    .o_sts_dct_ph      (w_sts_dct_ph),
    .o_sts_dct_pl      (w_sts_dct_pl),
    .o_sts_dct_bcr     (w_sts_dct_bcr),
    .o_sts_dct_dcr     (w_sts_dct_dcr),
    .o_sts_dct_da      (w_sts_dct_da),
    .i_cfg_tbl_idx     (w_dct_ofs_tbl_idx),
    .o_we_tbl_idx      (w_we_tbl_idx),
    .o_ld_tbl_idx      (w_ld_tbl_idx),
    .i_cfg_bt_tid      (w_bt_ctrl_tid),
    .i_cfg_bt_addr     (w_bt_ctrl_addr),
    .i_cfg_bt_rate     (w_bt_ctrl_rate),
    .i_cfg_bt_opt      ({w_bt_ctrl_old_frm, w_bt_ctrl_dly_off, w_bt_ctrl_crc32, w_bt_ctrl_rnw, w_bt_ctrl_keep}),
    .i_cfg_bt_bytes    ({w_bt_cmd_byte3, w_bt_cmd_byte2, w_bt_cmd_byte1, w_bt_cmd_byte0}),
    .i_cfg_bt_len      (w_bt_len_len),
    .i_cfg_bt_start    (w_bt_ctrl_start),
    .i_cfg_bt_abort    (w_bt_ctrl_abort),
    .o_clr_bt_start    (w_clr_bt_start),
    .o_clr_bt_abort    (w_clr_bt_abort),
    .o_sts_bt          (w_sts_bt),
    .o_cmd_valid       (w_cmd_valid),
    .o_cmd_data        (w_cmd_data),
    .i_cmd_ready       (w_cmd_ready),
    .o_tx_valid        (w_tx_valid),
    .o_tx_data         (w_tx_data),
    .i_tx_ready        (w_tx_ready),
    .o_tx_level        (w_tx_level),
    .o_tx_start_lvl    (w_tx_start_lvl),
    .i_rx_valid        (w_rx_valid),
    .i_rx_data         (w_rx_data),
    .o_rx_ready        (w_rx_ready),
    .o_rx_free         (w_rx_free),
    .o_rx_start_lvl    (w_rx_start_lvl),
    .i_resp_valid      (w_resp_valid),
    .i_resp_data       (w_resp_data),
    .o_resp_full       (w_resp_full),
    .i_ibi_valid       (w_ibi_valid),
    .i_ibi_data        (w_ibi_data),
    .o_ibi_full        (w_ibi_full),
    .o_ibi_dat_full    (w_ibi_dat_full),
    .o_bus_en          (w_bus_en),
    .o_soft_rst        (w_soft_rst),
    .i_ctrl_busy       (w_ctrl_busy),
    .i_dev_search      (w_dev_search),
    .i_dev_idx         (w_dev_idx),
    .i_dev_addr        (w_dev_addr),
    .o_dev_entry       (w_dev_entry),
    .i_daa_valid       (w_daa_valid),
    .i_daa_data        (w_daa_data),
    .i_cmd_event       (w_cmd_event),
    .i_sc_event_ctrl   (w_sc_event_ctrl),
    .i_sc_event_tgt    (w_sc_event_tgt),
    .i_tgt_max_we      (w_csr_max_we),
    .i_tgt_max         ({w_csr_mrl, w_csr_mwl}),
    .i_own_addr_we     (w_csr_hc_addr_we),
    .i_own_addr        (w_csr_hc_addr),
    .o_we_tgt_max      (w_we_tgt_max),
    .o_ld_tgt_max      (w_ld_tgt_max),
    .o_we_hc_addr      (w_we_hc_addr),
    .o_ld_hc_addr      (w_ld_hc_addr),
    .o_we_acr_op       (w_we_acr_op),
    .o_bt_start        (w_bt_start),
    .o_bt_cmd          (w_bt_cmd),
    .i_bt_result       (w_bt_result),
    .o_tgt_tx_valid    (w_tgt_tx_valid),
    .o_tgt_tx_data     (w_tgt_tx_data),
    .i_tgt_tx_ready    (w_tgt_tx_ready),
    .i_tgt_rx_valid    (w_tgt_rx_valid),
    .i_tgt_rx_data     (w_tgt_rx_data),
    .o_tgt_rx_ready    (w_tgt_rx_ready),
    .o_tgt_arm         (w_tgt_arm),
    .i_tgt_event       (w_tgt_event),
    .i_tgt_msg         (w_tgt_msg),
    .o_dma_tx_req      (o_dma_tx_req),
    .i_dma_tx_ack      (i_dma_tx_ack),
    .o_dma_rx_req      (o_dma_rx_req),
    .i_dma_rx_ack      (i_dma_rx_ack),
    .o_dma_tgt_tx_req  (o_dma_tgt_tx_req),
    .i_dma_tgt_tx_ack  (i_dma_tgt_tx_ack),
    .o_dma_tgt_rx_req  (o_dma_tgt_rx_req),
    .i_dma_tgt_rx_ack  (i_dma_tgt_rx_ack),
    .o_int_hci         (o_int_hci),
    .o_int_tgt         (o_int_tgt),
    .i_mem_word        (576'h0),
    .o_mem_ctl         (w_mem_ctl),
    .o_mem_word        (w_mem_word),
    .i_inj_ecc         (w_inj_ecc),
    .o_inj_ecc_use     (w_inj_ecc_use),
    .o_ecc_event       (w_ecc_event),
    .o_que_event       (w_que_event)
  );

  // ---------------------------------------------------------------------------------------------
  // Controller role
  // ---------------------------------------------------------------------------------------------
  // Command engine
  m_i3c_ctrl_cmd #(
    .PARA_EN_CTRL    (PARA_EN_CTRL),
    .PARA_EN_HANDOFF (PARA_EN_HANDOFF),
    .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT  (PARA_EN_HDR_BT),
    .PARA_DEV_NUM    (PARA_DEV_NUM)
  ) u_ctrl_cmd (
    .i_clk_core        (i_clk_core),
    .i_rst_n_core      (i_rst_n_core),
    .i_soft_rst        (w_soft_rst),
    .i_cmd_valid       (w_cmd_valid),
    .i_cmd_data        (w_cmd_data),
    .o_cmd_ready       (w_cmd_ready),
    .o_dev_search      (w_dev_search),
    .o_dev_idx         (w_dev_idx),
    .o_dev_addr        (w_dev_addr),
    .i_dev_entry       (w_dev_entry),
    .o_daa_valid       (w_daa_valid),
    .o_daa_data        (w_daa_data),
    .i_tx_valid        (w_tx_valid),
    .i_tx_data         (w_tx_data),
    .o_tx_ready        (w_tx_ready),
    .i_tx_level        (w_tx_level),
    .i_tx_start_lvl    (w_tx_start_lvl),
    .o_rx_valid        (w_rx_valid),
    .o_rx_data         (w_rx_data),
    .i_rx_ready        (w_rx_ready),
    .i_rx_free         (w_rx_free),
    .i_rx_start_lvl    (w_rx_start_lvl),
    .o_resp_valid      (w_resp_valid),
    .o_resp_data       (w_resp_data),
    .i_resp_full       (w_resp_full),
    .o_ibi_valid       (w_ibi_valid),
    .o_ibi_data        (w_ibi_data),
    .i_ibi_full        (w_ibi_full),
    .i_ibi_dat_full    (w_ibi_dat_full),
    .i_ibi_clr         (w_hc_rst_ibi),
    .i_bt_start        (w_bt_start),
    .i_bt_cmd          (w_bt_cmd),
    .i_sfty_stop       (w_sfty_stop),
    .o_bt_result       (w_bt_result),
    .i_bus_en          (w_bus_en),
    .i_ver_eff         (w_ver_eff),
    .o_ctrl_busy       (w_ctrl_busy),
    .o_cmd_event       (w_cmd_event),
    .o_sc_event        (w_sc_event_ctrl),
    .o_bit_valid       (w_bit_valid),
    .o_bit_op          (w_bit_op),
    .o_bit_data        (w_bit_data),
    .o_bit_mode        (w_bit_mode),
    .o_bit_timing      (w_bit_timing),
    .i_bit_ready       (w_bit_ready),
    .i_bit_done        (w_bit_done),
    .i_bit_rdata       (w_bit_rdata),
    .i_bit_arb_lost    (w_bit_arb_lost),
    .i_bus_state       (w_bus_state),
    .o_role_op         (w_role_op),
    .i_role_state      (w_role_state),
    .i_role_ce3        (w_role_ce3),
    .i_tick            (w_tick),
    .o_hdr_start       (w_hdr_start),
    .o_hdr_leave       (w_hdr_leave),
    .o_hdr_mode        (w_hdr_mode),
    .o_hdr_cmd         (w_hdr_cmd),
    .o_hdr_len         (w_hdr_len),
    .o_hdr_keep        (w_hdr_keep),
    .o_hdr_crc32       (w_hdr_crc32),
    .o_hdr_dly_off     (w_hdr_dly_off),
    .o_hdr_old_frm     (w_hdr_old_frm),
    .o_hdr_end_cfg     (w_hdr_end_cfg),
    .o_hdr_abort       (w_hdr_abort),
    .o_hdr_blk_ok      (w_hdr_blk_ok),
    .o_hdr_tx_valid    (w_hdr_tx_valid),
    .o_hdr_tx_data     (w_hdr_tx_data),
    .i_hdr_tx_ready    (w_hdr_tx_ready),
    .i_hdr_rx_valid    (w_hdr_rx_valid),
    .i_hdr_rx_data     (w_hdr_rx_data),
    .o_hdr_rx_ready    (w_hdr_rx_ready),
    .i_hdr_stall       (w_hdr_stall),
    .i_hdr_done        (w_hdr_done),
    .i_hdr_err         (w_hdr_err),
    .i_hdr_kept        (w_hdr_kept),
    .i_hdr_cnt         (w_hdr_cnt),
    .i_role_take_req   (w_role_take_req),
    .o_role_give_req   (w_role_give_req),
    .o_role_active     (w_role_active),
    .i_cfg_run         (w_pio_ctrl_run),
    .i_cfg_hc_abort    (w_hc_ctrl_abort),
    .i_cfg_pio_abort   (w_pio_ctrl_abort),
    .i_cfg_halt_to     (w_hc_ctrl_halt_to),
    .i_cfg_hj_nack     (w_hc_ctrl_hj_nack),
    .i_cfg_iba_inc     (w_hc_ctrl_iba_inc),
    .i_cfg_halted      (w_hc_ctrl_resume),
    .o_we_halted       (w_we_halted),
    .i_cfg_ntf         ({w_ibi_ntf_ibi_rej, w_ibi_ntf_crr_rej, w_ibi_ntf_hj_rej}),
    .i_cfg_bus_type    (w_config_bus_type),
    .i_cfg_i2c_dev     (w_hc_ctrl_i2c_dev),
    .i_cfg_ibi_seg     (w_que_thr_ibi_seg),
    .i_cfg_stall_limit (w_tm_stall_limit),
    .i_cfg_acr_op      (w_sc_ctrl_acr_op),
    .i_cfg_prime       (w_sc_ctrl_prime),
    .o_sts_tid         (w_sts_tid),
    .o_sts_state       (w_sts_state),
    .o_sts_xfer        (w_sts_xfer),
    .o_sts_ce2         (w_sts_ce2)
  );

  // Bit engine
  m_i3c_ctrl_bit #(
    .PARA_EN_CTRL    (PARA_EN_CTRL),
    .PARA_EN_HANDOFF (PARA_EN_HANDOFF)
  ) u_ctrl_bit (
    .i_clk_core        (i_clk_core),
    .i_rst_n_core      (i_rst_n_core),
    .i_soft_rst        (w_soft_rst),
    .i_bit_valid       (w_bit_valid),
    .i_bit_op          (w_bit_op),
    .i_bit_data        (w_bit_data),
    .i_bit_mode        (w_bit_mode),
    .i_bit_timing      (w_bit_timing),
    .o_bit_ready       (w_bit_ready),
    .o_bit_done        (w_bit_done),
    .o_bit_rdata       (w_bit_rdata),
    .o_bit_arb_lost    (w_bit_arb_lost),
    .o_bus_state       (w_bus_state),
    .i_role_op         (w_role_op),
    .o_role_state      (w_role_state),
    .o_role_ce3        (w_role_ce3),
    .i_pair_valid      (w_pair_valid),
    .i_pair_patt       (w_pair_patt),
    .i_pair_data       (w_pair_data),
    .i_pair_oe         (w_pair_oe),
    .i_pair_pu         (w_pair_pu),
    .o_pair_ready      (w_pair_ready),
    .o_pair_done       (w_pair_done),
    .o_pair_rdata      (w_pair_rdata),
    .o_ctrl_scl        (w_ctrl_scl),
    .o_ctrl_scl_oe     (w_ctrl_scl_oe),
    .o_ctrl_sda        (w_ctrl_sda),
    .o_ctrl_sda_oe     (w_ctrl_sda_oe),
    .o_ctrl_pu_en      (w_ctrl_pu_en),
    .o_ctrl_hk_en      (w_ctrl_hk_en),
    .o_drv_sel         (w_drv_sel),
    .o_role_sel        (w_role_sel),
    .i_scl_sync        (w_scl_sync),
    .i_sda_sync        (w_sda_sync),
    .i_cfg_bus_en      (w_bus_en),
    .i_cfg_sc_en       (w_sc_ctrl_en),
    .i_cfg_bus_type    (w_config_bus_type),
    .i_cfg_slow_hdr    (w_config_slow_hdr),
    .i_cfg_fmp_drv     (w_pad_ctrl_fmp_drv),
    .i_cfg_idle_pu_off (w_pad_ctrl_idle_pu_off),
    .i_cfg_od_high     (w_tm_od_high),
    .i_cfg_od_low      (w_tm_od_low),
    .i_cfg_pp_high     (w_tm_pp_high),
    .i_cfg_pp_low      (w_tm_pp_low),
    .i_cfg_sdr1_low    (w_tm_sdr12_sdr1_low),
    .i_cfg_sdr2_low    (w_tm_sdr12_sdr2_low),
    .i_cfg_sdr3_low    (w_tm_sdr34_sdr3_low),
    .i_cfg_sdr4_low    (w_tm_sdr34_sdr4_low),
    .i_cfg_fm_high     (w_tm_fm_high),
    .i_cfg_fm_low      (w_tm_fm_low),
    .i_cfg_fmp_high    (w_tm_fmp_high),
    .i_cfg_fmp_low     (w_tm_fmp_low),
    .i_cfg_sm_high     (w_tm_sm_high),
    .i_cfg_sm_low      (w_tm_sm_low),
    .i_cfg_cbp         (w_tm_start_cbp),
    .i_cfg_cas         (w_tm_start_cas),
    .i_cfg_i2c_hold    (w_tm_data_i2c_hold),
    .i_cfg_smp_dly     (w_tm_data_smp_dly),
    .i_cfg_pp_hold     (w_tm_data_pp_hold),
    .i_cfg_free        (w_tm_free_free),
    .i_cfg_tick        (w_tm_tick_tick),
    .i_cfg_str_limit   (w_tm_str_limit),
    .i_cfg_lock        (w_tm_hand_lock),
    .i_cfg_ovl         (w_tm_hand_ovl),
    .i_cfg_test_wait   (w_tm_test_wait),
    .o_tick            (w_tick)
  );

  // Controller HDR engine
  m_i3c_ctrl_hdr #(
    .PARA_EN_CTRL    (PARA_EN_CTRL),
    .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT  (PARA_EN_HDR_BT)
  ) u_ctrl_hdr (
    .i_clk_core     (i_clk_core),
    .i_rst_n_core   (i_rst_n_core),
    .i_soft_rst     (w_soft_rst),
    .i_hdr_start    (w_hdr_start),
    .i_hdr_leave    (w_hdr_leave),
    .i_hdr_mode     (w_hdr_mode),
    .i_hdr_cmd      (w_hdr_cmd),
    .i_hdr_len      (w_hdr_len),
    .i_hdr_keep     (w_hdr_keep),
    .i_hdr_crc32    (w_hdr_crc32),
    .i_hdr_dly_off  (w_hdr_dly_off),
    .i_hdr_old_frm  (w_hdr_old_frm),
    .i_hdr_end_cfg  (w_hdr_end_cfg),
    .i_hdr_abort    (w_hdr_abort),
    .i_hdr_blk_ok   (w_hdr_blk_ok),
    .i_hdr_tx_valid (w_hdr_tx_valid),
    .i_hdr_tx_data  (w_hdr_tx_data),
    .o_hdr_tx_ready (w_hdr_tx_ready),
    .o_hdr_rx_valid (w_hdr_rx_valid),
    .o_hdr_rx_data  (w_hdr_rx_data),
    .i_hdr_rx_ready (w_hdr_rx_ready),
    .o_hdr_stall    (w_hdr_stall),
    .o_hdr_done     (w_hdr_done),
    .o_hdr_err      (w_hdr_err),
    .o_hdr_kept     (w_hdr_kept),
    .o_hdr_cnt      (w_hdr_cnt),
    .o_pair_valid   (w_pair_valid),
    .o_pair_patt    (w_pair_patt),
    .o_pair_data    (w_pair_data),
    .o_pair_oe      (w_pair_oe),
    .o_pair_pu      (w_pair_pu),
    .i_pair_ready   (w_pair_ready),
    .i_pair_done    (w_pair_done),
    .i_pair_rdata   (w_pair_rdata),
    .i_inj_hdr      (w_inj_ctrl_hdr)
  );

  // ---------------------------------------------------------------------------------------------
  // Target role
  // ---------------------------------------------------------------------------------------------
  // SDR engine on the pin clocks
  m_i3c_tgt_sdr #(
    .PARA_EN_TGT     (PARA_EN_TGT),
    .PARA_GRP_NUM    (PARA_GRP_NUM),
    .PARA_VTGT_NUM   (PARA_VTGT_NUM),
    .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT  (PARA_EN_HDR_BT),
    .PARA_EN_HANDOFF (PARA_EN_HANDOFF)
  ) u_tgt_sdr (
    .i_clk_scl       (w_clk_scl),
    .i_clk_sda       (w_clk_sda),
    .i_rst_n_scl     (w_rst_n_scl),
    .i_sda_pin       (w_sda_pin),
    .o_rx_push       (w_rx_push),
    .o_rx_byte       (w_rx_byte),
    .o_tx_pop        (w_tx_pop),
    .o_tx_load       (w_tx_load),
    .i_tx_byte       (w_tx_byte),
    .i_tx_empty      (w_tx_empty),
    .i_tx_vt         (w_tx_vt),
    .o_event_toggle  (w_event_toggle),
    .o_tgt_hdr_mode  (w_tgt_hdr_mode),
    .o_tgt_busy      (w_tgt_busy),
    .i_tgt_en        (w_tgt_en),
    .i_tgt_clr       (w_tgt_clr),
    .i_start_toggle  (w_start_toggle),
    .i_req_pend      (w_req_pend),
    .i_req_type      (w_req_type),
    .i_req_vt        (w_req_vt),
    .i_req_mdb_en    (w_req_mdb_en),
    .i_req_mdb       (w_req_mdb),
    .i_req_plen      (w_req_plen),
    .i_req_data      (w_req_data),
    .o_tgt_sda       (w_tgt_sda),
    .o_tgt_sda_oe    (w_tgt_sda_oe),
    .o_tgt_oe_wait   (w_tgt_oe_wait),
    .o_tgt_one_n     (w_tgt_one_n),
    .o_tgt_flt_dis   (w_tgt_flt_dis),
    .o_start_set     (w_start_set),
    .o_start_clr     (w_start_clr),
    .o_ccc_valid     (w_ccc_valid),
    .o_ccc_byte      (w_ccc_byte),
    .o_ccc_start     (w_ccc_start),
    .o_ccc_hdr       (w_ccc_hdr),
    .o_ccc_dyn_hit   (w_ccc_dyn_hit),
    .o_ccc_sa_hit    (w_ccc_sa_hit),
    .o_ccc_grp_hit   (w_ccc_grp_hit),
    .o_ccc_rstart    (w_ccc_rstart),
    .o_ccc_fresh     (w_ccc_fresh),
    .o_ccc_stop      (w_ccc_stop),
    .o_ccc_hdr_on    (w_ccc_hdr_on),
    .o_ccc_tx_pop    (w_ccc_tx_pop),
    .o_ccc_tx_end    (w_ccc_tx_end),
    .o_ccc_err       (w_ccc_err),
    .o_ccc_rst_patt  (w_ccc_rst_patt),
    .o_daa_step      (w_daa_step),
    .i_ccc_tx_byte   (w_ccc_tx_byte),
    .i_ccc_ack       (w_ccc_ack),
    .i_ccc_code_st   (w_ccc_code_st),
    .i_ccc_dir_st    (w_ccc_dir_st),
    .i_ccc_sw        (w_ccc_sw),
    .i_ccc_code      (w_ccc_code),
    .i_daa_on        (w_daa_on),
    .i_daa_low       (w_daa_low),
    .i_ccc_event     (w_ccc_event),
    .i_dyn_addr      (w_dyn_addr),
    .i_grp_addr      (w_grp_addr),
    .o_hdr_active    (w_hdr_active),
    .o_hdr_mode_sel  (w_hdr_mode_sel),
    .o_hdr_tx_byte   (w_hdr_tx_byte),
    .o_hdr_tx_empty  (w_hdr_tx_empty),
    .o_hdr_sda_in    (w_hdr_sda_in),
    .o_hdr_restart   (w_hdr_restart),
    .o_hdr_match     (w_hdr_match),
    .o_hdr_rd_ok     (w_hdr_rd_ok),
    .i_hdr_addr      (w_hdr_addr),
    .i_hdr_rnw       (w_hdr_rnw),
    .i_hdr_sda_pair  (w_hdr_sda_pair),
    .i_hdr_oe        (w_hdr_oe),
    .i_hdr_rx_push   (w_hdr_rx_push),
    .i_hdr_rx_byte   (w_hdr_rx_byte),
    .i_hdr_tx_pop    (w_hdr_tx_pop),
    .i_hdr_crc_err   (w_hdr_crc_err),
    .i_cfg_ent_on    (w_ent_on),
    .i_cfg_sa_vld    (w_ent_sa_vld),
    .i_cfg_sa        (w_ent_sa),
    .i_cfg_nack_priv (w_ent_nack_priv),
    .i_cfg_i2c_en    (w_t_ctrl_i2c_en),
    .i_cfg_ddr_en    (w_tgt_ddr_en),
    .i_cfg_bt_en     (w_tgt_bt_en),
    .i_cfg_flt_keep  (w_pad_ctrl_flt_keep),
    .i_inj_par       (w_inj_par_scl)
  );

  // Command codes and address assignment
  m_i3c_tgt_ccc #(
    .PARA_EN_TGT     (PARA_EN_TGT),
    .PARA_MAX_VER    (PARA_MAX_VER),
    .PARA_GRP_NUM    (PARA_GRP_NUM),
    .PARA_VTGT_NUM   (PARA_VTGT_NUM),
    .PARA_EN_HANDOFF (PARA_EN_HANDOFF),
    .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT  (PARA_EN_HDR_BT)
  ) u_tgt_ccc (
    .i_clk_scl       (w_clk_scl),
    .i_rst_n_scl     (w_rst_n_scl),
    .i_tgt_clr       (w_tgt_clr),
    .i_ccc_valid     (w_ccc_valid),
    .i_ccc_byte      (w_ccc_byte),
    .i_ccc_start     (w_ccc_start),
    .i_ccc_hdr       (w_ccc_hdr),
    .i_ccc_dyn_hit   (w_ccc_dyn_hit),
    .i_ccc_sa_hit    (w_ccc_sa_hit),
    .i_ccc_grp_hit   (w_ccc_grp_hit),
    .i_ccc_rstart    (w_ccc_rstart),
    .i_ccc_fresh     (w_ccc_fresh),
    .i_ccc_stop      (w_ccc_stop),
    .i_ccc_hdr_on    (w_ccc_hdr_on),
    .i_ccc_tx_pop    (w_ccc_tx_pop),
    .i_ccc_tx_end    (w_ccc_tx_end),
    .i_ccc_err       (w_ccc_err),
    .i_ccc_rst_patt  (w_ccc_rst_patt),
    .i_daa_step      (w_daa_step),
    .i_sda_pin       (w_sda_pin),
    .o_ccc_tx_byte   (w_ccc_tx_byte),
    .o_ccc_ack       (w_ccc_ack),
    .o_ccc_code_st   (w_ccc_code_st),
    .o_ccc_dir_st    (w_ccc_dir_st),
    .o_ccc_sw        (w_ccc_sw),
    .o_ccc_code      (w_ccc_code),
    .o_daa_on        (w_daa_on),
    .o_daa_low       (w_daa_low),
    .o_ccc_event     (w_ccc_event),
    .o_dyn_addr      (w_dyn_addr),
    .o_grp_addr      (w_grp_addr),
    .o_ccc_ibi_on    (w_ccc_ibi_on),
    .o_ccc_crr_on    (w_ccc_crr_on),
    .o_ccc_hj_on     (w_ccc_hj_on),
    .o_ccc_act_sts   (w_ccc_act_sts),
    .o_ccc_rst_act   (w_ccc_rst_act),
    .o_ccc_escal     (w_ccc_escal),
    .o_ccc_mrl       (w_ccc_mrl),
    .o_ccc_mwl       (w_ccc_mwl),
    .o_ccc_acc_nak   (w_ccc_acc_nak),
    .o_ccc_end_crc   (w_ccc_end_crc),
    .i_cfg_ent_on    (w_ent_on),
    .i_cfg_sa_vld    (w_ent_sa_vld),
    .i_cfg_sa        (w_ent_sa),
    .i_cfg_pid       (w_ent_pid),
    .i_cfg_bcr       (w_ent_bcr),
    .i_cfg_dcr       (w_ent_dcr),
    .i_cfg_per_time  (w_ent_per_time),
    .i_cfg_chip_time (w_ent_chip_time),
    .i_cfg_gcap1     (w_ent_gcap1),
    .i_cfg_gcap2     (w_ent_gcap2),
    .i_cfg_sc_on     (w_ent_sc_on),
    .i_cfg_daa_ent   (w_ent_daa_ent),
    .i_cfg_daa_dasa  (w_ent_daa_dasa),
    .i_cfg_daa_aasa  (w_ent_daa_aasa),
    .i_cfg_rst_chip  (w_ent_rst_chip),
    .i_cfg_clr_da    (w_ent_clr_da),
    .i_daa_ok        (w_daa_ok),
    .i_da_pre_toggle (w_da_pre_toggle),
    .i_da_pre_addr   (w_da_pre_addr),
    .i_cfg_mrl       (w_t_max_mrl),
    .i_cfg_mwl       (w_t_max_mwl),
    .i_cfg_ibi_len   (w_t_speed_ibi_len),
    .i_cfg_turn      (w_t_speed_turn),
    .i_cfg_rd_max    (w_t_speed_rd_max),
    .i_cfg_wr_max    (w_t_speed_wr_max),
    .i_cfg_ddr_en    (w_tgt_ddr_en),
    .i_cfg_bt_en     (w_tgt_bt_en),
    .i_cfg_ver_eff   (w_ver_eff),
    .i_sts_vendor    (w_sts_vendor),
    .i_sts_act_mode  (w_sts_act_mode),
    .i_sts_pend      (w_sts_pend),
    .i_sts_slept     (w_sts_slept),
    .i_sts_dly_nak   (w_sts_dly_nak),
    .i_sts_acc_ok    (w_sts_acc_ok)
  );

  // Core clock side
  m_i3c_tgt_core #(
    .PARA_EN_TGT      (PARA_EN_TGT),
    .PARA_EN_HOT_JOIN (PARA_EN_HOT_JOIN),
    .PARA_EN_HANDOFF  (PARA_EN_HANDOFF),
    .PARA_VTGT_NUM    (PARA_VTGT_NUM),
    .PARA_GRP_NUM     (PARA_GRP_NUM)
  ) u_tgt_core (
    .i_clk_core          (i_clk_core),
    .i_rst_n_core        (i_rst_n_core),
    .i_tgt_tx_valid      (w_tgt_tx_valid),
    .i_tgt_tx_data       (w_tgt_tx_data),
    .o_tgt_tx_ready      (w_tgt_tx_ready),
    .o_tgt_rx_valid      (w_tgt_rx_valid),
    .o_tgt_rx_data       (w_tgt_rx_data),
    .i_tgt_rx_ready      (w_tgt_rx_ready),
    .i_tgt_arm           (w_tgt_arm),
    .o_tgt_event         (w_tgt_event),
    .o_tgt_msg           (w_tgt_msg),
    .o_role_take_req     (w_role_take_req),
    .i_role_give_req     (w_role_give_req),
    .i_role_active       (w_role_active),
    .o_rx_rptr           (w_rx_rptr),
    .i_rx_entry          (w_rx_entry),
    .i_rx_wsync          (w_rx_wsync),
    .o_tx_mem            (w_tx_mem),
    .o_tx_base           (w_tx_base),
    .o_tx_wgray          (w_tx_wgray),
    .i_tx_rsync          (w_tx_rsync),
    .o_tx_vt             (w_tx_vt),
    .o_tx_len            (w_tx_len),
    .i_evt_sync          (w_evt_sync),
    .i_mode_sync         (w_mode_sync),
    .i_busy_sync         (w_busy_sync),
    .i_val_sync          (w_val_sync),
    .i_dyn_addr          (w_dyn_addr),
    .i_grp_addr          (w_grp_addr),
    .i_ccc_ibi_on        (w_ccc_ibi_on),
    .i_ccc_crr_on        (w_ccc_crr_on),
    .i_ccc_hj_on         (w_ccc_hj_on),
    .i_ccc_act_sts       (w_ccc_act_sts),
    .i_ccc_rst_act       (w_ccc_rst_act),
    .i_ccc_escal         (w_ccc_escal),
    .i_ccc_mrl           (w_ccc_mrl),
    .i_ccc_mwl           (w_ccc_mwl),
    .i_ccc_acc_nak       (w_ccc_acc_nak),
    .o_tgt_en            (w_tgt_en),
    .o_tgt_clr           (w_tgt_clr),
    .o_start_toggle      (w_start_toggle),
    .o_req_pend          (w_req_pend),
    .o_req_type          (w_req_type),
    .o_req_vt            (w_req_vt),
    .o_req_mdb_en        (w_req_mdb_en),
    .o_req_mdb           (w_req_mdb),
    .o_req_plen          (w_req_plen),
    .o_req_data          (w_req_data),
    .o_daa_ok            (w_daa_ok),
    .o_da_pre_toggle     (w_da_pre_toggle),
    .o_da_pre_addr       (w_da_pre_addr),
    .o_live              (w_live),
    .o_live_req          (w_live_req),
    .i_live_ack_sync     (w_live_ack_sync),
    .o_ent_on            (w_ent_on),
    .o_ent_sa_vld        (w_ent_sa_vld),
    .o_ent_sa            (w_ent_sa),
    .o_ent_pid           (w_ent_pid),
    .o_ent_bcr           (w_ent_bcr),
    .o_ent_dcr           (w_ent_dcr),
    .o_ent_per_time      (w_ent_per_time),
    .o_ent_chip_time     (w_ent_chip_time),
    .o_ent_gcap1         (w_ent_gcap1),
    .o_ent_gcap2         (w_ent_gcap2),
    .o_ent_sc_on         (w_ent_sc_on),
    .o_ent_daa_ent       (w_ent_daa_ent),
    .o_ent_daa_dasa      (w_ent_daa_dasa),
    .o_ent_daa_aasa      (w_ent_daa_aasa),
    .o_ent_rst_chip      (w_ent_rst_chip),
    .o_ent_clr_da        (w_ent_clr_da),
    .o_ent_nack_priv     (w_ent_nack_priv),
    .i_scl_sync          (w_scl_sync),
    .i_sda_sync          (w_sda_sync),
    .i_cfg_en            (w_t_ctrl_en),
    .i_cfg_hj_en         (w_t_ctrl_hj_en),
    .i_cfg_nack_all      (w_t_ctrl_nack_all),
    .i_cfg_sts_max       (w_t_ctrl_sts_max),
    .i_cfg_tx_rst        (w_t_ctrl_tx_rst),
    .i_cfg_rx_rst        (w_t_ctrl_rx_rst),
    .i_cfg_vendor        (w_t_gsts_vendor),
    .i_cfg_act_mode      (w_t_gsts_act_mode),
    .i_cfg_pend          (w_t_gsts_pend),
    .i_cfg_per_req       (w_t_rst_per_req),
    .i_cfg_per_time      (w_t_rst_per_time),
    .i_cfg_chip_time     (w_t_rst_chip_time),
    .i_cfg_vt_en         (w_t_addr_vt_en),
    .i_cfg_sa_vld        (w_t_addr_sa_vld),
    .i_cfg_sa            (w_t_addr_sa),
    .i_cfg_bcr           (w_t_char_bcr),
    .i_cfg_dcr           (w_t_char_dcr),
    .i_cfg_pidh          (w_t_pidh_pid),
    .i_cfg_pidl          (w_t_pidl_pid),
    .i_cfg_req_start     (w_t_req_start),
    .i_cfg_req_cancel    (w_t_req_cancel),
    .i_cfg_req_type      (w_t_req_type),
    .i_cfg_req_vt        (w_t_req_vt),
    .i_cfg_req_plen      (w_t_req_plen),
    .i_cfg_req_mdb       (w_t_req_mdb),
    .i_cfg_req_dat       (w_t_req_dat_data),
    .i_cfg_msg_vt        (w_t_tx_msg_vt),
    .i_cfg_msg_len       (w_t_tx_msg_len),
    .i_cfg_aval          (w_tm_free_aval),
    .i_cfg_idle          (w_tm_idle_idle),
    .i_cfg_tick          (w_tm_tick_tick),
    .i_cfg_sc_en         (w_sc_ctrl_en),
    .i_cfg_sc_rst_chip   (w_sc_ctrl_rst_chip),
    .i_cfg_sc_daa_ent    (w_sc_ctrl_daa_ent),
    .i_cfg_sc_daa_dasa   (w_sc_ctrl_daa_dasa),
    .i_cfg_sc_daa_aasa   (w_sc_ctrl_daa_aasa),
    .i_cfg_sc_xact_en    (w_sc_ctrl_xact_en),
    .i_cfg_sc_crr_send   (w_sc_ctrl_crr_send),
    .i_cfg_sc_slept      (w_sc_ctrl_slept),
    .i_cfg_sc_acr_op     (w_sc_ctrl_acr_op),
    .i_cfg_sc_dly_nak    (w_sc_ctrl_dly_nak),
    .i_cfg_sc_rx_nak     (w_sc_ctrl_rx_nak),
    .i_cfg_sc_sa_vld     (w_sc_addr_sa_vld),
    .i_cfg_sc_sa         (w_sc_addr_sa),
    .i_cfg_sc_bcr_var    (w_sc_char_bcr_var),
    .i_cfg_sc_dcr        (w_sc_char_dcr),
    .i_cfg_sc_pid_hi     (w_sc_char_pid_hi),
    .i_cfg_sc_pid        (w_sc_pid_pid),
    .i_cfg_sc_gcap1      (w_sc_gcap_byte1),
    .i_cfg_sc_gcap2      (w_sc_gcap_byte2),
    .i_cfg_sc_clr_da     (w_sc_rsta_clr_da),
    .i_cfg_sc_per_time   (w_sc_rsta_per_time),
    .i_cfg_sc_chip_time  (w_sc_rsta_chip_time),
    .i_cfg_hc_addr       ({w_hc_addr_valid, w_hc_addr_addr}),
    .o_csr_da_vld        (w_csr_da_vld),
    .o_sc_da_vld         (w_sc_da_vld),
    .o_csr_da            (w_csr_da),
    .o_csr_grp_vld       (w_csr_grp_vld),
    .o_csr_grp           (w_csr_grp),
    .o_csr_rst_act       (w_csr_rst_act),
    .o_csr_act_sts       (w_csr_act_sts),
    .o_csr_hdr_mode      (w_csr_hdr_mode),
    .o_csr_hj_on         (w_csr_hj_on),
    .o_csr_crr_on        (w_csr_crr_on),
    .o_csr_ibi_on        (w_csr_ibi_on),
    .o_csr_act           (w_csr_act),
    .o_csr_busy          (w_csr_busy),
    .o_csr_req_result    (w_csr_req_result),
    .o_csr_req_pend      (w_csr_req_pend),
    .o_csr_max_we        (w_csr_max_we),
    .o_csr_mrl           (w_csr_mrl),
    .o_csr_mwl           (w_csr_mwl),
    .o_csr_per_req_we    (w_csr_per_req_we),
    .o_csr_sc_hj_done    (w_csr_sc_hj_done),
    .o_csr_sc_crr        (w_csr_sc_crr),
    .o_csr_sc_action     (w_csr_sc_action),
    .o_csr_dly_nak_we    (w_csr_dly_nak_we),
    .o_csr_rx_nak_we     (w_csr_rx_nak_we),
    .o_csr_hc_addr_we    (w_csr_hc_addr_we),
    .o_csr_hc_addr       (w_csr_hc_addr),
    .o_sc_event          (w_sc_event_tgt),
    .o_ctrl_rst_per_req  (o_ctrl_rst_per_req),
    .o_ctrl_rst_chip_req (o_ctrl_rst_chip_req),
    .o_tap_rx_pop        (w_tap_rx_pop),
    .o_tap_rx_entry      (w_tap_rx_entry),
    .o_tap_tx_wr         (w_tap_tx_wr),
    .o_tap_tx_byte       (w_tap_tx_byte),
    .o_tap_tx_flush      (w_tap_tx_flush),
    .o_tap_evt           (w_tap_evt)
  );

  // Crossings between the pin clock and the core clock
  m_i3c_tgt_cdc #(
    .PARA_EN_TGT (PARA_EN_TGT)
  ) u_tgt_cdc (
    .i_clk_core      (i_clk_core),
    .i_rst_n_core    (i_rst_n_core),
    .i_clk_scl       (w_clk_scl),
    .i_rst_n_scl     (w_rst_n_scl),
    .i_rx_push       (w_rx_push),
    .i_rx_byte       (w_rx_byte),
    .i_rx_rptr       (w_rx_rptr),
    .o_rx_entry      (w_rx_entry),
    .o_rx_wsync      (w_rx_wsync),
    .i_tx_pop        (w_tx_pop),
    .i_tx_load       (w_tx_load),
    .o_tx_byte       (w_tx_byte),
    .o_tx_empty      (w_tx_empty),
    .i_tx_mem        (w_tx_mem),
    .i_tx_base       (w_tx_base),
    .i_tx_wgray      (w_tx_wgray),
    .o_tx_rsync      (w_tx_rsync),
    .i_event_toggle  (w_event_toggle),
    .i_tgt_hdr_mode  (w_tgt_hdr_mode),
    .i_tgt_busy      (w_tgt_busy),
    .i_tgt_sda       (w_tgt_sda),
    .o_evt_sync      (w_evt_sync),
    .o_mode_sync     (w_mode_sync),
    .o_busy_sync     (w_busy_sync),
    .o_val_sync      (w_val_sync),
    .i_live          (w_live),
    .i_live_req      (w_live_req),
    .o_live_ack_sync (w_live_ack_sync),
    .o_sts_vendor    (w_sts_vendor),
    .o_sts_act_mode  (w_sts_act_mode),
    .o_sts_pend      (w_sts_pend),
    .o_sts_slept     (w_sts_slept),
    .o_sts_dly_nak   (w_sts_dly_nak),
    .o_sts_acc_ok    (w_sts_acc_ok),
    .i_inj_par       (w_inj_tgt_par),
    .i_inj_hdr       (w_inj_tgt_hdr),
    .o_inj_par_scl   (w_inj_par_scl),
    .o_inj_hdr_scl   (w_inj_hdr_scl)
  );

  // Target HDR engine
  m_i3c_tgt_hdr #(
    .PARA_EN_TGT     (PARA_EN_TGT),
    .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT  (PARA_EN_HDR_BT)
  ) u_tgt_hdr (
    .i_clk_scl      (w_clk_scl),
    .i_rst_n_scl    (w_rst_n_scl),
    .i_hdr_active   (w_hdr_active),
    .i_hdr_mode_sel (w_hdr_mode_sel),
    .i_hdr_restart  (w_hdr_restart),
    .i_hdr_sda_in   (w_hdr_sda_in),
    .o_hdr_addr     (w_hdr_addr),
    .o_hdr_rnw      (w_hdr_rnw),
    .i_hdr_match    (w_hdr_match),
    .i_hdr_rd_ok    (w_hdr_rd_ok),
    .i_hdr_tx_byte  (w_hdr_tx_byte),
    .i_hdr_tx_empty (w_hdr_tx_empty),
    .i_hdr_tx_len   (w_tx_len),
    .o_hdr_tx_pop   (w_hdr_tx_pop),
    .o_hdr_rx_push  (w_hdr_rx_push),
    .o_hdr_rx_byte  (w_hdr_rx_byte),
    .o_hdr_crc_err  (w_hdr_crc_err),
    .o_hdr_sda_pair (w_hdr_sda_pair),
    .o_hdr_oe       (w_hdr_oe),
    .i_cfg_ddr_en   (w_tgt_ddr_en),
    .i_cfg_bt_en    (w_tgt_bt_en),
    .i_cfg_end_crc  (w_ccc_end_crc),
    .i_inj_hdr      (w_inj_hdr_scl)
  );

  // ---------------------------------------------------------------------------------------------
  // Pads
  // ---------------------------------------------------------------------------------------------
  // Pad stage
  m_i3c_pad #(
    .PARA_EN_CTRL (PARA_EN_CTRL),
    .PARA_EN_TGT  (PARA_EN_TGT)
  ) u_pad (
    .i_clk_core       (i_clk_core),
    .i_rst_n_core     (i_rst_n_core),
    .i_ctrl_scl       (w_ctrl_scl),
    .i_ctrl_scl_oe    (w_ctrl_scl_oe),
    .i_ctrl_sda       (w_ctrl_sda),
    .i_ctrl_sda_oe    (w_ctrl_sda_oe),
    .i_ctrl_pu_en     (w_ctrl_pu_en),
    .i_ctrl_hk_en     (w_ctrl_hk_en),
    .i_drv_sel        (w_drv_sel),
    .i_role_sel       (w_role_sel),
    .o_scl_sync       (w_scl_sync),
    .o_sda_sync       (w_sda_sync),
    .i_tgt_sda        (w_tgt_sda),
    .i_tgt_sda_oe     (w_tgt_sda_oe),
    .i_tgt_oe_wait    (w_tgt_oe_wait),
    .i_tgt_one_n      (w_tgt_one_n),
    .i_tgt_flt_dis    (w_tgt_flt_dis),
    .i_tgt_en         (w_tgt_en),
    .i_tgt_clr        (w_tgt_clr),
    .i_start_set      (w_start_set),
    .i_start_clr      (w_start_clr),
    .o_clk_scl        (w_clk_scl),
    .o_clk_sda        (w_clk_sda),
    .o_rst_n_scl      (w_rst_n_scl),
    .o_sda_pin        (w_sda_pin),
    .i_cfg_bus_type   (w_config_bus_type),
    .i_cfg_flt_keep   (w_pad_ctrl_flt_keep),
    .i_cfg_hk_off     (w_pad_ctrl_hk_off),
    .i_cfg_i2c_scl_pu (w_pad_ctrl_i2c_scl_pu),
    .i_cfg_i2c_sda_pu (w_pad_ctrl_i2c_sda_pu),
    .o_sts_flt_dis    (w_sts_flt_dis),
    .o_sts_sda_oe     (w_sts_sda_oe),
    .o_sts_scl_oe     (w_sts_scl_oe),
    .i_pad_scl        (i_pad_scl),
    .i_pad_sda        (i_pad_sda),
    .o_pad_scl        (o_pad_scl),
    .o_pad_scl_oe     (o_pad_scl_oe),
    .o_pad_sda        (o_pad_sda),
    .o_pad_sda_oe     (o_pad_sda_oe),
    .o_pad_scl_pu_en  (o_pad_scl_pu_en),
    .o_pad_scl_hk_en  (o_pad_scl_hk_en),
    .o_pad_sda_pu_en  (o_pad_sda_pu_en),
    .o_pad_sda_hk_en  (o_pad_sda_hk_en),
    .o_pad_drv_sel    (o_pad_drv_sel),
    .o_pad_flt_dis    (o_pad_flt_dis),
    .o_sts_role       (w_sts_role),
    .i_sfty_release   (w_sfty_release),
    .o_tap_drv        (w_tap_drv),
    .o_tap_set        (w_tap_set),
    .i_dft_scan_mode  (i_dft_scan_mode),
    .i_dft_scan_en    (i_dft_scan_en),
    .i_dft_scan_clk   (i_dft_scan_clk),
    .i_dft_scan_rst_n (i_dft_scan_rst_n)
  );

  // ---------------------------------------------------------------------------------------------
  // Safety mechanisms
  // ---------------------------------------------------------------------------------------------
  // APB code, access replay, pad monitor, watchdog, alarm and test errors
  m_i3c_sfty_mon #(
    .PARA_ASIL_TARGET (PARA_ASIL_TARGET),
    .PARA_EN_TGT      (PARA_EN_TGT)
  ) u_sfty_mon (
    .i_clk_core       (i_clk_core),
    .i_rst_n_core     (i_rst_n_core),
    .i_clk_apb        (i_clk_apb),
    .i_rst_n_apb      (i_rst_n_apb),
    .o_rst_n_copy     (w_rst_n_copy),
    .i_apb_psel       (i_apb_psel),
    .i_apb_penable    (i_apb_penable),
    .i_apb_pwrite     (i_apb_pwrite),
    .i_apb_paddr      (i_apb_paddr),
    .i_apb_pwdata     (i_apb_pwdata),
    .i_apb_pstrb      (i_apb_pstrb),
    .i_apb_pprot      (i_apb_pprot),
    .i_apb_pslverr    (o_apb_pslverr),
    .i_apb_addr_code  (i_apb_addr_code),
    .i_apb_wdata_code (i_apb_wdata_code),
    .o_apb_rdata_code (o_apb_rdata_code),
    .i_reg_wr_en      (w_reg_wr_en),
    .i_reg_rd_en      (w_reg_rd_en),
    .o_rep_sel        (w_rep_sel),
    .o_rep_wr      (w_rep_wr),
    .o_rep_addr       (w_rep_addr),
    .o_rep_wdata      (w_rep_wdata),
    .o_rep_strb       (w_rep_strb),
    .o_rep_prot       (w_rep_prot),
    .i_rep_wr_en      (w_rep_wr_en),
    .i_rep_rd_en      (w_rep_rd_en),
    .i_rep_rdata      (w_rep_rdata),
    .i_cfg_lock       (w_sfty_ctrl_lock),
    .i_cfg_wdg        (w_sfty_ctrl_wdg),
    .i_cfg_en         (w_sfty_en_mech),
    .o_we_lock        (w_we_sfty_lock),
    .o_ld_wdg         (w_ld_sfty_wdg),
    .o_ld_en          (w_ld_sfty_en),
    .i_cfg_sts        ({w_sfty_sts_unf, w_sfty_sts_cor, w_sfty_sts_ovf, w_sfty_sts_wdg, w_sfty_sts_pad, w_sfty_sts_chk, w_sfty_sts_tlk, w_sfty_sts_lck, w_sfty_sts_ecc, w_sfty_sts_csr, w_sfty_sts_apb}),
    .o_we_sts         (w_we_sfty_sts),
    .i_cfg_inj_key    (w_sfty_inj_key),
    .i_cfg_inj_arm    (w_sfty_inj_arm),
    .i_cfg_inj_two    (w_sfty_inj_two),
    .i_cfg_inj_grp    (w_sfty_inj_grp),
    .i_cfg_inj_sel    (w_sfty_inj_sel),
    .o_clr_inj        (w_clr_sfty_inj),
    .o_sts_inj        (w_sts_sfty_inj),
    .o_sts_cnt        (w_sts_sfty_cnt),
    .o_sts_cap        (w_sts_sfty_cap),
    .i_err_csr        (w_err_csr),
    .i_err_lck        (w_err_lck),
    .i_err_tlk        (w_err_tlk),
    .i_err_chk        (w_err_chk),
    .i_ecc_event      (w_ecc_event),
    .i_que_event      (w_que_event),
    .o_inj_csr        (w_inj_csr),
    .o_inj_ecc        (w_inj_ecc),
    .o_inj_lck        (w_inj_lck),
    .o_inj_tlk        (w_inj_tlk),
    .o_inj_chk        (w_inj_chk),
    .o_inj_grp        (w_inj_grp),
    .o_inj_tgt_par    (w_inj_tgt_par),
    .o_inj_tgt_hdr    (w_inj_tgt_hdr),
    .o_inj_ctrl_hdr   (w_inj_ctrl_hdr),
    .i_inj_ecc_use    (w_inj_ecc_use),
    .i_inj_chk_done   (w_inj_chk_done),
    .i_tgt_bus_err    (w_tgt_event[11:10]),
    .i_ctrl_hdr_done  (w_hdr_done),
    .i_ctrl_hdr_err   (w_hdr_err),
    .i_pad_scl        (i_pad_scl),
    .i_pad_sda        (i_pad_sda),
    .i_pad_scl_val    (o_pad_scl),
    .i_pad_scl_oe     (o_pad_scl_oe),
    .i_pad_sda_val    (o_pad_sda),
    .i_pad_sda_oe     (o_pad_sda_oe),
    .i_role_ctrl      (w_sts_role),
    .i_ctrl_scl       (w_ctrl_scl),
    .i_ctrl_scl_oe    (w_ctrl_scl_oe),
    .i_ctrl_sda       (w_ctrl_sda),
    .i_ctrl_sda_oe    (w_ctrl_sda_oe),
    .i_cfg_bus_type   (w_config_bus_type),
    .i_ctrl_busy      (w_ctrl_busy),
    .i_cmd_valid      (w_cmd_valid),
    .i_bit_done       (w_bit_done),
    .i_pair_done      (w_pair_done),
    .i_role_state     (w_role_state),
    .i_tgt_en         (w_tgt_en),
    .i_req_pend       (w_req_pend),
    .o_sfty_stop      (w_sfty_stop),
    .o_sfty_release   (w_sfty_release),
    .o_sfty_alarm     (o_sfty_alarm),
    .i_dft_scan_mode  (i_dft_scan_mode),
    .i_dft_scan_rst_n (i_dft_scan_rst_n)
  );

  // Second copy of the logic of the core clock
  m_i3c_sfty_dcls #(
    .PARA_ASIL_TARGET  (PARA_ASIL_TARGET),
    .PARA_DEV_NUM      (PARA_DEV_NUM),
    .PARA_VTGT_NUM     (PARA_VTGT_NUM),
    .PARA_MAX_VER      (PARA_MAX_VER),
    .PARA_EN_CTRL      (PARA_EN_CTRL),
    .PARA_EN_TGT       (PARA_EN_TGT),
    .PARA_EN_HANDOFF   (PARA_EN_HANDOFF),
    .PARA_EN_HOT_JOIN  (PARA_EN_HOT_JOIN),
    .PARA_EN_HDR_DDR   (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT    (PARA_EN_HDR_BT),
    .PARA_GRP_NUM      (PARA_GRP_NUM),
    .PARA_CMD_DEPTH    (PARA_CMD_DEPTH),
    .PARA_RESP_DEPTH   (PARA_RESP_DEPTH),
    .PARA_IBI_DEPTH    (PARA_IBI_DEPTH),
    .PARA_TX_DEPTH     (PARA_TX_DEPTH),
    .PARA_RX_DEPTH     (PARA_RX_DEPTH),
    .PARA_TGT_TX_DEPTH (PARA_TGT_TX_DEPTH),
    .PARA_TGT_RX_DEPTH (PARA_TGT_RX_DEPTH),
    .PARA_MEM_TYPE     (PARA_MEM_TYPE)
  ) u_sfty_dcls (
    .i_clk_core          (i_clk_core),
    .i_rst_n_core        (i_rst_n_core),
    .i_rst_n_copy        (w_rst_n_copy),
    .i_rep_sel           (w_rep_sel),
    .i_rep_wr            (w_rep_wr),
    .i_rep_addr          (w_rep_addr),
    .i_rep_wdata         (w_rep_wdata),
    .i_rep_strb          (w_rep_strb),
    .i_rep_prot          (w_rep_prot),
    .o_rep_wr_en         (w_rep_wr_en),
    .o_rep_rd_en         (w_rep_rd_en),
    .o_rep_rdata         (w_rep_rdata),
    .i_cfg               ({
      w_config_slow_hdr, w_config_bus_type, w_config_ver_sel, w_pad_ctrl_fmp_drv, w_pad_ctrl_flt_keep,
      w_pad_ctrl_hk_off, w_pad_ctrl_idle_pu_off, w_pad_ctrl_i2c_sda_pu, w_pad_ctrl_i2c_scl_pu,
      w_dma_ctrl_rx_en, w_dma_ctrl_tx_en, w_irq_raw_ver_err, w_irq_raw_str_to, w_irq_raw_arb_los,
      w_irq_raw_bt_err, w_irq_raw_bt_done, w_irq_en_ver_err, w_irq_en_str_to, w_irq_en_arb_los,
      w_irq_en_bt_err, w_irq_en_bt_done, w_irq_inj_ver_err, w_irq_inj_str_to, w_irq_inj_arb_los,
      w_irq_inj_bt_err, w_irq_inj_bt_done, w_tm_od_high, w_tm_od_low, w_tm_pp_high, w_tm_pp_low,
      w_tm_sdr12_sdr2_low, w_tm_sdr12_sdr1_low, w_tm_sdr34_sdr4_low, w_tm_sdr34_sdr3_low, w_tm_fm_high,
      w_tm_fm_low, w_tm_fmp_high, w_tm_fmp_low, w_tm_sm_high, w_tm_sm_low, w_tm_start_cbp, w_tm_start_cas,
      w_tm_data_i2c_hold, w_tm_data_smp_dly, w_tm_data_pp_hold, w_tm_free_aval, w_tm_free_free,
      w_tm_idle_idle, w_tm_str_limit, w_tm_hand_lock, w_tm_hand_ovl, w_tm_test_wait, w_tm_tick_tick,
      w_tm_stall_limit, w_bt_ctrl_tid, w_bt_ctrl_addr, w_bt_ctrl_rate, w_bt_ctrl_old_frm,
      w_bt_ctrl_dly_off, w_bt_ctrl_crc32, w_bt_ctrl_rnw, w_bt_ctrl_keep, w_bt_ctrl_abort, w_bt_ctrl_start,
      w_bt_cmd_byte3, w_bt_cmd_byte2, w_bt_cmd_byte1, w_bt_cmd_byte0, w_bt_len_len, w_sfty_ctrl_wdg,
      w_sfty_ctrl_lock, w_sfty_en_mech, w_sfty_sts_unf, w_sfty_sts_cor, w_sfty_sts_ovf, w_sfty_sts_wdg,
      w_sfty_sts_pad, w_sfty_sts_chk, w_sfty_sts_tlk, w_sfty_sts_lck, w_sfty_sts_ecc, w_sfty_sts_csr,
      w_sfty_sts_apb, w_sfty_inj_key, w_sfty_inj_arm, w_sfty_inj_two, w_sfty_inj_grp, w_sfty_inj_sel,
      w_hc_ctrl_bus_en, w_hc_ctrl_resume, w_hc_ctrl_abort, w_hc_ctrl_halt_to, w_hc_ctrl_hj_nack,
      w_hc_ctrl_i2c_dev, w_hc_ctrl_iba_inc, w_hc_addr_valid, w_hc_addr_addr, w_hc_rst_ibi, w_hc_rst_rx,
      w_hc_rst_tx, w_hc_rst_resp, w_hc_rst_cmd, w_hc_rst_soft, w_hci_sts_seq_to, w_hci_sts_seq_stl,
      w_hci_sts_seq_can, w_hci_sts_int_err, w_hci_sts_en_seq_to, w_hci_sts_en_seq_stl,
      w_hci_sts_en_seq_can, w_hci_sts_en_int_err, w_hci_sig_en_seq_to, w_hci_sig_en_seq_stl,
      w_hci_sig_en_seq_can, w_hci_sig_en_int_err, w_hci_frc_seq_to, w_hci_frc_seq_stl, w_hci_frc_seq_can,
      w_hci_frc_int_err, w_dct_ofs_tbl_idx, w_ibi_ntf_ibi_rej, w_ibi_ntf_crr_rej, w_ibi_ntf_hj_rej,
      w_cmd_port_data, w_data_port_data, w_que_thr_ibi_sts, w_que_thr_ibi_seg, w_que_thr_resp,
      w_que_thr_cmd, w_buf_thr_rx_start, w_buf_thr_tx_start, w_buf_thr_rx, w_buf_thr_tx, w_pio_sts_xfr_err,
      w_pio_sts_xfr_abt, w_pio_sts_en_xfr_err, w_pio_sts_en_xfr_abt, w_pio_sts_en_resp, w_pio_sts_en_cmd,
      w_pio_sts_en_ibi, w_pio_sts_en_rx, w_pio_sts_en_tx, w_pio_sig_en_xfr_err, w_pio_sig_en_xfr_abt,
      w_pio_sig_en_resp, w_pio_sig_en_cmd, w_pio_sig_en_ibi, w_pio_sig_en_rx, w_pio_sig_en_tx,
      w_pio_frc_xfr_err, w_pio_frc_xfr_abt, w_pio_frc_resp, w_pio_frc_cmd, w_pio_frc_ibi, w_pio_frc_rx,
      w_pio_frc_tx, w_pio_ctrl_abort, w_pio_ctrl_run, w_pio_ctrl_en, w_dat_i2c, w_dat_retry, w_dat_da_par,
      w_dat_da, w_dat_crr_rej, w_dat_ibi_rej, w_dat_ibi_pl, w_dat_sa, w_t_ctrl_rx_rst, w_t_ctrl_tx_rst,
      w_t_ctrl_rx_dma, w_t_ctrl_tx_dma, w_t_ctrl_nack_all, w_t_ctrl_sts_max, w_t_ctrl_hj_en,
      w_t_ctrl_bt_en, w_t_ctrl_ddr_en, w_t_ctrl_i2c_en, w_t_ctrl_en, w_t_max_mrl, w_t_max_mwl,
      w_t_speed_ibi_len, w_t_speed_turn, w_t_speed_rd_max, w_t_speed_wr_max, w_t_gsts_vendor,
      w_t_gsts_act_mode, w_t_gsts_pend, w_t_rst_per_req, w_t_rst_chip_time, w_t_rst_per_time,
      w_t_addr_vt_en, w_t_addr_sa_vld, w_t_addr_sa, w_t_char_bcr, w_t_char_dcr, w_t_pidh_pid, w_t_pidl_pid,
      w_t_req_mdb, w_t_req_plen, w_t_req_vt, w_t_req_type, w_t_req_cancel, w_t_req_start, w_t_req_dat_data,
      w_t_tx_msg_vt, w_t_tx_msg_len, w_t_tx_port_data, w_t_thr_rx, w_t_thr_tx, w_t_irq_raw_crc,
      w_t_irq_raw_par, w_t_irq_raw_unf, w_t_irq_raw_ovf, w_t_irq_raw_crst, w_t_irq_raw_prst,
      w_t_irq_raw_ccc, w_t_irq_raw_group, w_t_irq_raw_addr, w_t_irq_raw_hj, w_t_irq_raw_req,
      w_t_irq_raw_msg, w_t_irq_raw_txthr, w_t_irq_raw_rxthr, w_t_irq_en_crc, w_t_irq_en_par,
      w_t_irq_en_unf, w_t_irq_en_ovf, w_t_irq_en_crst, w_t_irq_en_prst, w_t_irq_en_ccc, w_t_irq_en_group,
      w_t_irq_en_addr, w_t_irq_en_hj, w_t_irq_en_req, w_t_irq_en_msg, w_t_irq_en_txthr, w_t_irq_en_rxthr,
      w_t_irq_inj_crc, w_t_irq_inj_par, w_t_irq_inj_unf, w_t_irq_inj_ovf, w_t_irq_inj_crst,
      w_t_irq_inj_prst, w_t_irq_inj_ccc, w_t_irq_inj_group, w_t_irq_inj_addr, w_t_irq_inj_hj,
      w_t_irq_inj_req, w_t_irq_inj_msg, w_t_irq_inj_txthr, w_t_irq_inj_rxthr, w_sc_ctrl_en,
      w_sc_ctrl_rst_chip, w_sc_ctrl_daa_ent, w_sc_ctrl_daa_dasa, w_sc_ctrl_daa_aasa, w_sc_ctrl_xact_en,
      w_sc_ctrl_crr_send, w_sc_ctrl_slept, w_sc_ctrl_prime, w_sc_ctrl_acr_op, w_sc_ctrl_dly_nak,
      w_sc_ctrl_rx_nak, w_sc_addr_sa_vld, w_sc_addr_sa, w_sc_char_bcr_var, w_sc_char_dcr, w_sc_char_pid_hi,
      w_sc_pid_pid, w_sc_int_da_err, w_sc_int_ccc_nak, w_sc_int_ccc_mod, w_sc_int_rst_act,
      w_sc_int_acc_err, w_sc_int_acc_ok, w_sc_int_acc_nak, w_sc_int_da_chg, w_sc_int_crr, w_sc_int_ho_ce3,
      w_sc_int_ho_err, w_sc_int_ho_prim, w_sc_int_ho_rem, w_sc_int_en_da_err, w_sc_int_en_ccc_nak,
      w_sc_int_en_ccc_mod, w_sc_int_en_rst_act, w_sc_int_en_acc_err, w_sc_int_en_acc_ok,
      w_sc_int_en_acc_nak, w_sc_int_en_da_chg, w_sc_int_en_crr, w_sc_int_en_ho_ce3, w_sc_int_en_ho_err,
      w_sc_int_en_ho_prim, w_sc_int_en_ho_rem, w_sc_frc_da_err, w_sc_frc_ccc_nak, w_sc_frc_ccc_mod,
      w_sc_frc_rst_act, w_sc_frc_acc_err, w_sc_frc_acc_ok, w_sc_frc_acc_nak, w_sc_frc_da_chg, w_sc_frc_crr,
      w_sc_frc_ho_ce3, w_sc_frc_ho_err, w_sc_frc_ho_prim, w_sc_frc_ho_rem, w_sc_gcap_byte2,
      w_sc_gcap_byte1, w_sc_rsta_clr_da, w_sc_rsta_chip_time, w_sc_rsta_per_time}),
    .i_ent               ({
      w_ent_on, w_ent_sa_vld, w_ent_sa, w_ent_pid, w_ent_bcr, w_ent_dcr, w_ent_per_time, w_ent_chip_time,
      w_ent_gcap1, w_ent_gcap2, w_ent_sc_on, w_ent_daa_ent, w_ent_daa_dasa, w_ent_daa_aasa, w_ent_rst_chip,
      w_ent_clr_da, w_ent_nack_priv}),
    .i_mem_word          (w_mem_word),
    .i_rx_entry          (w_rx_entry),
    .i_dma_rx_ack        (i_dma_rx_ack),
    .i_dma_tgt_rx_ack    (i_dma_tgt_rx_ack),
    .i_dma_tgt_tx_ack    (i_dma_tgt_tx_ack),
    .i_dma_tx_ack        (i_dma_tx_ack),
    .i_pad_drv_sel       (o_pad_drv_sel),
    .i_clr_sfty_inj      (w_clr_sfty_inj),
    .i_csr_act           (w_csr_act),
    .i_csr_act_sts       (w_csr_act_sts),
    .i_csr_busy          (w_csr_busy),
    .i_csr_crr_on        (w_csr_crr_on),
    .i_csr_da            (w_csr_da),
    .i_csr_da_vld        (w_csr_da_vld),
    .i_csr_dly_nak_we    (w_csr_dly_nak_we),
    .i_csr_grp           (w_csr_grp),
    .i_csr_grp_vld       (w_csr_grp_vld),
    .i_csr_hc_addr       (w_csr_hc_addr),
    .i_csr_hc_addr_we    (w_csr_hc_addr_we),
    .i_csr_hdr_mode      (w_csr_hdr_mode),
    .i_csr_hj_on         (w_csr_hj_on),
    .i_csr_ibi_on        (w_csr_ibi_on),
    .i_csr_max_we        (w_csr_max_we),
    .i_csr_mrl           (w_csr_mrl),
    .i_csr_mwl           (w_csr_mwl),
    .i_csr_per_req_we    (w_csr_per_req_we),
    .i_csr_req_pend      (w_csr_req_pend),
    .i_csr_req_result    (w_csr_req_result),
    .i_csr_rst_act       (w_csr_rst_act),
    .i_csr_rx_nak_we     (w_csr_rx_nak_we),
    .i_csr_sc_action     (w_csr_sc_action),
    .i_csr_sc_crr        (w_csr_sc_crr),
    .i_csr_sc_hj_done    (w_csr_sc_hj_done),
    .i_inj_ctrl_hdr      (w_inj_ctrl_hdr),
    .i_ld_sfty_en        (w_ld_sfty_en),
    .i_ld_sfty_wdg       (w_ld_sfty_wdg),
    .i_role_take_req     (w_role_take_req),
    .i_sc_da_vld         (w_sc_da_vld),
    .i_sc_event_tgt      (w_sc_event_tgt),
    .i_scl_sync          (w_scl_sync),
    .i_sda_sync          (w_sda_sync),
    .i_sfty_stop         (w_sfty_stop),
    .i_sts_flt_dis       (w_sts_flt_dis),
    .i_sts_scl_oe        (w_sts_scl_oe),
    .i_sts_sda_oe        (w_sts_sda_oe),
    .i_sts_sfty_cap      (w_sts_sfty_cap),
    .i_sts_sfty_cnt      (w_sts_sfty_cnt),
    .i_sts_sfty_inj      (w_sts_sfty_inj),
    .i_tgt_event         (w_tgt_event),
    .i_tgt_msg           (w_tgt_msg),
    .i_tgt_rx_data       (w_tgt_rx_data),
    .i_tgt_rx_valid      (w_tgt_rx_valid),
    .i_tgt_tx_ready      (w_tgt_tx_ready),
    .i_we_sfty_lock      (w_we_sfty_lock),
    .i_we_sfty_sts       (w_we_sfty_sts),
    .i_pad_cfg           ({w_config_bus_type, w_pad_ctrl_flt_keep, w_pad_ctrl_hk_off,
                           w_pad_ctrl_i2c_sda_pu, w_pad_ctrl_i2c_scl_pu}),
    .i_ver_eff           (w_ver_eff),
    .i_tgt_ddr_en        (w_tgt_ddr_en),
    .i_tgt_bt_en         (w_tgt_bt_en),
    .i_cmd_valid         (w_cmd_valid),
    .i_tgt_tx_valid      (w_tgt_tx_valid),
    .i_tgt_tx_data       (w_tgt_tx_data),
    .i_tgt_rx_ready      (w_tgt_rx_ready),
    .i_tgt_arm           (w_tgt_arm),
    .i_dma_tx_req        (o_dma_tx_req),
    .i_dma_rx_req        (o_dma_rx_req),
    .i_dma_tgt_tx_req    (o_dma_tgt_tx_req),
    .i_dma_tgt_rx_req    (o_dma_tgt_rx_req),
    .i_int_hci           (o_int_hci),
    .i_int_tgt           (o_int_tgt),
    .i_ecc_event         (w_ecc_event),
    .i_que_event         (w_que_event),
    .i_ctrl_busy         (w_ctrl_busy),
    .i_role_give_req     (w_role_give_req),
    .i_role_active       (w_role_active),
    .i_bit_done          (w_bit_done),
    .i_role_state        (w_role_state),
    .i_pair_done         (w_pair_done),
    .i_ctrl_scl          (w_ctrl_scl),
    .i_ctrl_scl_oe       (w_ctrl_scl_oe),
    .i_ctrl_sda          (w_ctrl_sda),
    .i_ctrl_sda_oe       (w_ctrl_sda_oe),
    .i_ctrl_pu_en        (w_ctrl_pu_en),
    .i_ctrl_hk_en        (w_ctrl_hk_en),
    .i_drv_sel           (w_drv_sel),
    .i_role_sel          (w_role_sel),
    .i_hdr_done          (w_hdr_done),
    .i_hdr_err           (w_hdr_err),
    .i_mem_ctl           (w_mem_ctl),
    .i_pad_tap           ({w_tap_set[6], w_tap_drv, w_tap_set[5:0]}),
    .i_rx_rptr           (w_rx_rptr),
    .i_tx_mem            (w_tx_mem),
    .i_tx_base           (w_tx_base),
    .i_tx_wgray          (w_tx_wgray),
    .i_tx_vt             (w_tx_vt),
    .i_tx_len            (w_tx_len),
    .i_tgt_en            (w_tgt_en),
    .i_tgt_clr           (w_tgt_clr),
    .i_start_toggle      (w_start_toggle),
    .i_req_pend          (w_req_pend),
    .i_req_type          (w_req_type),
    .i_req_vt            (w_req_vt),
    .i_req_mdb_en        (w_req_mdb_en),
    .i_req_mdb           (w_req_mdb),
    .i_req_plen          (w_req_plen),
    .i_req_data          (w_req_data),
    .i_daa_ok            (w_daa_ok),
    .i_da_pre_toggle     (w_da_pre_toggle),
    .i_da_pre_addr       (w_da_pre_addr),
    .i_live              (w_live),
    .i_live_req          (w_live_req),
    .i_ctrl_rst_per_req  (o_ctrl_rst_per_req),
    .i_ctrl_rst_chip_req (o_ctrl_rst_chip_req),
    .i_tap_rx_pop        (w_tap_rx_pop),
    .i_tap_tx_wr         (w_tap_tx_wr),
    .i_tap_tx_byte       (w_tap_tx_byte),
    .i_tap_tx_flush      (w_tap_tx_flush),
    .i_tap_evt           (w_tap_evt),
    .i_rx_wsync          (w_rx_wsync),
    .i_tx_rsync          (w_tx_rsync),
    .i_evt_sync          (w_evt_sync),
    .i_mode_sync         (w_mode_sync),
    .i_busy_sync         (w_busy_sync),
    .i_val_sync          (w_val_sync),
    .i_live_ack_sync     (w_live_ack_sync),
    .i_dyn_addr          (w_dyn_addr),
    .i_grp_addr          (w_grp_addr),
    .i_ccc_ibi_on        (w_ccc_ibi_on),
    .i_ccc_crr_on        (w_ccc_crr_on),
    .i_ccc_hj_on         (w_ccc_hj_on),
    .i_ccc_act_sts       (w_ccc_act_sts),
    .i_ccc_rst_act       (w_ccc_rst_act),
    .i_ccc_escal         (w_ccc_escal),
    .i_ccc_mrl           (w_ccc_mrl),
    .i_ccc_mwl           (w_ccc_mwl),
    .i_ccc_acc_nak       (w_ccc_acc_nak),
    .i_inj_csr           (w_inj_csr),
    .i_inj_lck           (w_inj_lck),
    .i_inj_tlk           (w_inj_tlk),
    .i_inj_grp           (w_inj_grp),
    .o_err_csr           (w_err_csr),
    .o_err_lck           (w_err_lck),
    .o_err_tlk           (w_err_tlk)
  );

  // Second decoder of the bus for the target role
  m_i3c_sfty_tgt #(
    .PARA_EN_TGT     (LPARA_CHK),
    .PARA_FULL       (LPARA_FULL),
    .PARA_EN_HANDOFF (PARA_EN_HANDOFF),
    .PARA_EN_HDR_DDR (PARA_EN_HDR_DDR),
    .PARA_EN_HDR_BT  (PARA_EN_HDR_BT),
    .PARA_VTGT_NUM   (PARA_VTGT_NUM),
    .PARA_GRP_NUM    (PARA_GRP_NUM)
  ) u_sfty_tgt (
    .i_clk_core      (i_clk_core),
    .i_rst_n_core    (i_rst_n_core),
    .i_pad_scl       (i_pad_scl),
    .i_pad_sda       (i_pad_sda),
    .i_tgt_sda_oe    (o_pad_sda_oe),
    .i_role_sel      (w_sts_role),
    .i_tgt_en        (w_tgt_en),
    .i_tap_rx_pop    (w_tap_rx_pop),
    .i_tap_rx_entry  (w_tap_rx_entry),
    .i_tap_tx_wr     (w_tap_tx_wr),
    .i_tap_tx_byte   (w_tap_tx_byte),
    .i_tap_tx_flush  (w_tap_tx_flush),
    .i_tap_evt       (w_tap_evt),
    .i_tx_vt         (w_tx_vt),
    .i_tx_len        (w_tx_len),
    .i_ent_on        (w_ent_on),
    .i_ent_sa_vld    (w_ent_sa_vld),
    .i_ent_sa        (w_ent_sa),
    .i_ent_pid       (w_ent_pid),
    .i_ent_bcr       (w_ent_bcr),
    .i_ent_dcr       (w_ent_dcr),
    .i_ent_nack_priv (w_ent_nack_priv),
    .i_ent_daa_ent   (w_ent_daa_ent),
    .i_ent_daa_dasa  (w_ent_daa_dasa),
    .i_ent_daa_aasa  (w_ent_daa_aasa),
    .i_cfg_i2c_en    (w_t_ctrl_i2c_en),
    .i_cfg_ddr_en    (w_tgt_ddr_en),
    .i_cfg_bt_en     (w_tgt_bt_en),
    .i_cfg_ver_eff   (w_ver_eff),
    .i_da_vld        (w_csr_da_vld),
    .i_da            (w_csr_da),
    .i_grp_vld       (w_csr_grp_vld),
    .i_grp           (w_csr_grp),
    .i_ibi_on        (w_csr_ibi_on),
    .i_crr_on        (w_csr_crr_on),
    .i_hj_on         (w_csr_hj_on),
    .i_mrl           (w_csr_mrl),
    .i_mwl           (w_csr_mwl),
    .i_req_pend      (w_req_pend),
    .i_req_type      (w_req_type),
    .i_req_vt        (w_req_vt),
    .i_req_mdb_en    (w_req_mdb_en),
    .i_req_mdb       (w_req_mdb),
    .i_req_plen      (w_req_plen),
    .i_req_data      (w_req_data),
    .i_inj           (w_inj_chk),
    .i_inj_grp       (w_inj_grp),
    .o_inj_done      (w_inj_chk_done),
    .o_err           (w_err_chk)
  );

endmodule
