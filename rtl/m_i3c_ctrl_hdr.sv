/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : HDR engine of the I3C controller. Frames HDR-DDR words and HDR-BT blocks, sends
 *                or checks parity and checksum, and moves the byte stream (section 7 of M06).
 *                A frame is a list of elements (word, control byte, pattern). One element is
 *                shifted as pairs of bits, one pair for each SCL period, first bit in SCL low.
 *                DP-004: the checksum takes one byte for each cycle.
 *                DEC-001: HDR-BT fields come from dedicated registers through ctrl_cmd.
 *                DEC-004: SCL is always driven by the controller.
 *                Deviation from the table of section 7: an accepted message without data that
 *                keeps the HDR mode goes to RSTRT, and HEAD waits for the next message there.
 */
`timescale 1ns/1ps

module m_i3c_ctrl_hdr #(
  // Parameter Description: 1 builds the controller role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_CTRL = 32'd1,
  // Parameter Description: 1 builds HDR-DDR framing and CRC-5.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 builds HDR-BT framing, CRC-16 and CRC-32.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  localparam logic [31:0] LPARA_BUILD      = (PARA_EN_HDR_DDR | PARA_EN_HDR_BT) & PARA_EN_CTRL,
  localparam logic [31:0] LPARA_CRC5_INIT  = 32'h0000001F,
  localparam logic [31:0] LPARA_CRC16_INIT = 32'h0000FFFF,
  localparam logic [31:0] LPARA_CRC32_INIT = 32'hFFFFFFFF,
  localparam logic [31:0] LPARA_CRC5_POLY  = 32'h00000005,
  localparam logic [31:0] LPARA_CRC16_POLY = 32'h0000A001,
  localparam logic [31:0] LPARA_CRC32_POLY = 32'hEDB88320,
  localparam logic [31:0] LPARA_ADDR_BC    = 32'h0000007E,
  localparam logic [31:0] LPARA_ODD_BITS   = 32'hAAAAAAAA,
  localparam logic [31:0] LPARA_EVEN_BITS  = 32'h55555555,
  localparam logic [31:0] LPARA_IDX_2      = 32'd2,
  localparam logic [31:0] LPARA_IDX_3      = 32'd3,
  localparam logic [31:0] LPARA_IDX_4      = 32'd4,
  localparam logic [31:0] LPARA_BLOCK      = 32'd32,
  localparam logic [31:0] LPARA_LAST_BYTE  = 32'd31,
  localparam logic [31:0] LPARA_LAST_HEAD  = 32'd5,
  localparam logic [31:0] LPARA_LAST_CRC   = 32'd3,
  localparam logic [31:0] LPARA_DRN_DDR    = 32'd19,
  localparam logic [31:0] LPARA_DRN_BT     = 32'd140,
  localparam logic [31:0] LPARA_BITS_BYTE  = 32'd8,
  localparam logic [31:0] LPARA_PAIR_CMD   = 32'd10,
  localparam logic [31:0] LPARA_PAIR_PAY   = 32'd9,
  localparam logic [31:0] LPARA_PAIR_BYTE  = 32'd4,
  localparam logic [31:0] LPARA_PAIR_REST  = 32'd3,
  localparam logic [31:0] LPARA_PAIR_TOK   = 32'd2,
  localparam logic [31:0] LPARA_PAIR_ONE   = 32'd1,
  localparam logic [31:0] LPARA_ERR_CRC    = 32'd1,
  localparam logic [31:0] LPARA_ERR_PAR    = 32'd2,
  localparam logic [31:0] LPARA_ERR_FRM    = 32'd3,
  localparam logic [31:0] LPARA_ERR_NACK   = 32'd5,
  localparam logic [31:0] LPARA_ERR_SHORT  = 32'd7,
  localparam logic [31:0] LPARA_ERR_ABORT  = 32'd8
) (
  // Clock and reset
  input  wire         i_clk_core,
  input  wire         i_rst_n_core,
  input  wire         i_soft_rst,

  // Transfer control of the command engine; the fields are stable during a transfer
  input  wire         i_hdr_start,
  input  wire         i_hdr_leave,
  input  wire         i_hdr_mode,
  input  wire  [39:0] i_hdr_cmd,
  input  wire  [15:0] i_hdr_len,
  input  wire         i_hdr_keep,
  input  wire         i_hdr_crc32,
  input  wire         i_hdr_dly_off,
  input  wire         i_hdr_old_frm,
  input  wire  [2:0]  i_hdr_end_cfg,
  input  wire         i_hdr_abort,
  input  wire         i_hdr_blk_ok,

  // Byte stream
  input  wire         i_hdr_tx_valid,
  input  wire  [7:0]  i_hdr_tx_data,
  output logic        o_hdr_tx_ready,
  output logic        o_hdr_rx_valid,
  output logic [7:0]  o_hdr_rx_data,
  input  wire         i_hdr_rx_ready,
  output logic        o_hdr_stall,

  // Result
  output logic        o_hdr_done,
  output logic [3:0]  o_hdr_err,
  output logic        o_hdr_kept,
  output logic [15:0] o_hdr_cnt,

  // Bit pairs of the bit engine
  output logic        o_pair_valid,
  output logic        o_pair_patt,
  output logic [1:0]  o_pair_data,
  output logic [1:0]  o_pair_oe,
  output logic        o_pair_pu,
  input  wire         i_pair_ready,
  input  wire         i_pair_done,
  input  wire  [1:0]  i_pair_rdata,

  // Error injection, level: 1 inverts one received check bit in front of its check
  input  wire         i_inj_hdr
);

  // The module is built only with the controller role and an HDR mode
  if (LPARA_BUILD != 32'd0) begin : gen_hdr
    // Encodings
    typedef enum logic [2:0] {
      ENUM_ST_CHDR_IDLE  = 3'd0,
      ENUM_ST_CHDR_HEAD  = 3'd1,
      ENUM_ST_CHDR_TURN  = 3'd2,
      ENUM_ST_CHDR_DATA  = 3'd3,
      ENUM_ST_CHDR_CRC   = 3'd4,
      ENUM_ST_CHDR_RSTRT = 3'd5,
      ENUM_ST_CHDR_EXIT  = 3'd6
    } fsm_chdr_type_def;

    // Frame elements: header, accept, DDR preamble, payload, BT control byte in two parts, drain,
    // DDR token, DDR checksum, BT checksum control, BT checksum byte, BT verify byte in two parts
    typedef enum logic [3:0] {
      ENUM_EL_HEAD = 4'd0,
      ENUM_EL_TURN = 4'd1,
      ENUM_EL_PRE  = 4'd2,
      ENUM_EL_PAY  = 4'd3,
      ENUM_EL_CTLA = 4'd4,
      ENUM_EL_CTLB = 4'd5,
      ENUM_EL_DRN  = 4'd6,
      ENUM_EL_TOK  = 4'd7,
      ENUM_EL_CR5  = 4'd8,
      ENUM_EL_CBC  = 4'd9,
      ENUM_EL_CBY  = 4'd10,
      ENUM_EL_VFA  = 4'd11,
      ENUM_EL_VFB  = 4'd12,
      ENUM_EL_PAT  = 4'd13
    } el_type_def;

    // State registers
    fsm_chdr_type_def reg_fsm_chdr_current_state;
    fsm_chdr_type_def w_fsm_chdr_nxt_state;

    // Transfer fields
    logic        w_bt;
    logic        w_rnw;
    logic        w_bc_addr;
    logic        w_begin;
    logic        w_wait_en;
    logic        w_head_leave;
    logic        reg_run;
    logic        reg_ccc;
    logic [1:0]  reg_hdr_par;
    logic [7:0]  w_bt_ctl;
    logic [7:0]  w_bt_head;
    logic [15:0] w_ddr_head;

    // Element control
    el_type_def  reg_el;
    el_type_def  w_el_nxt;
    el_type_def  w_el_data;
    el_type_def  w_el_crc;
    logic        reg_pend;
    logic        w_load;
    logic        w_el_rdy;
    logic        reg_el_rdy;
    logic        w_change;
    logic        w_crc_leave;
    logic [5:0]  reg_idx;
    logic        w_idx_step;
    logic        w_idx_last;
    logic        reg_skip;
    logic        w_skip;
    logic        w_no_data;
    logic        w_dry;
    logic        w_stop;
    logic        w_stop_skip;
    logic        reg_stop;
    logic        reg_stop_skip;
    logic        w_abort;

    // Pair shifter
    logic [19:0] reg_sh;
    logic [19:0] w_val;
    logic [3:0]  reg_num;
    logic [3:0]  w_num;
    logic        reg_drv;
    logic        w_drv;
    logic [1:0]  reg_oe;
    logic [1:0]  w_oe_first;
    logic        reg_pu;
    logic        w_pu;
    logic        reg_patt;
    logic        reg_pair_vld;
    logic [19:0] reg_rx;
    logic        reg_word_end;
    logic        reg_word_done;
    logic        w_pair_last;

    // Results of a received element
    logic        w_accept;
    logic        w_has_data;
    logic        w_keep_hdr;
    logic        w_err_any;
    logic [15:0] w_rx_word;
    logic [7:0]  w_rx_byte;
    logic        w_rx_par_ok;
    logic        w_ctl_par_ok;
    logic        w_ctl_dly;
    logic        w_ctl_last;
    logic        reg_term;
    logic        reg_end_req;
    logic        w_end_req;
    logic        reg_last;
    logic [5:0]  reg_blk_num;
    logic [5:0]  w_rx_blk_num;
    logic        w_in_blk;
    logic        reg_in_blk;
    logic        reg_early;

    // Event decode of finished elements
    logic        reg_done_head;
    logic        reg_done_turn;
    logic        reg_done_pre;
    logic        reg_done_pay;
    logic        reg_done_ctla;
    logic        reg_done_ctlb;
    logic        reg_done_pat;
    logic        reg_par_ok;
    logic        reg_ctl_ok;
    logic        reg_crc_ok;
    logic        w_pre_crc;
    logic        w_pre_end;
    logic        w_pre_bad;
    logic        w_drain;
    logic        w_to_crc;

    // Byte stream
    logic [15:0] reg_rem;
    logic        reg_len_zero;
    logic        reg_rem_zero;
    logic        reg_rem_last;
    logic [3:0]  w_rem_code;
    logic [15:0] reg_tx_buf;
    logic [1:0]  reg_tx_num;
    logic        w_tx_push;
    logic        w_tx_take;
    logic        w_tx_more;
    logic [15:0] w_tx_word;
    logic [15:0] reg_out;
    logic [1:0]  reg_out_num;
    logic        w_out_load;
    logic        w_out_step;
    logic        w_byte_move;
    logic [15:0] reg_cnt;

    // Checksum
    logic [15:0] w_crc_tx_word;
    logic [15:0] reg_crc_buf;
    logic [1:0]  reg_crc_num;
    logic [31:0] reg_crc;
    logic [31:0] w_crc_nxt;
    logic [31:0] w_crc_init;
    logic [4:0]  w_crc5_nxt;
    logic [31:0] w_crc16_nxt;
    logic [31:0] w_crc32_nxt;
    logic        w_crc_tx;
    logic        w_crc_rx;
    logic [7:0]  w_crc_byte;
    logic [7:0]  w_ctl_tx;
    logic [7:0]  w_cbc_tx;
    logic        w_cbc_ok;

    // Error flags
    logic        reg_err_abt;
    logic        reg_err_crc;
    logic        reg_err_par;
    logic        reg_err_frm;
    logic        reg_err_nack;
    logic        w_set_crc;
    logic        w_set_par;
    logic        w_set_frm;
    logic [3:0]  w_err_code;
    logic [3:0]  reg_err;
    logic        reg_done;
    logic        reg_kept;
    logic [7:0]  reg_drn_cnt;
    logic        w_drn_end;

    // Reverses the bit order of one byte, because HDR-BT sends the least significant bit first
    function automatic logic [7:0] f_rev(input logic [7:0] i_byte);
      f_rev = {i_byte[0], i_byte[1], i_byte[2], i_byte[3],
               i_byte[4], i_byte[5], i_byte[6], i_byte[7]};
    endfunction

    // CRC-5 over one byte, first bit is the highest
    function automatic logic [4:0] f_crc5(input logic [4:0] i_crc, input logic [7:0] i_byte);
      f_crc5 = i_crc;
      for (int unsigned v_bit = 0; v_bit < LPARA_BITS_BYTE; v_bit++)
        f_crc5 = {f_crc5[3:0], 1'b0}
               ^ ((f_crc5[4] ^ i_byte[3'h7 - v_bit[2:0]]) ? LPARA_CRC5_POLY[4:0] : 5'h0);
    endfunction

    // CRC-16 or CRC-32 over one byte, first bit is the lowest; shifts right with the reflected
    // polynomial
    function automatic logic [31:0] f_crcbt(input logic [31:0] i_crc, input logic [7:0] i_byte,
                                            input logic [31:0] i_poly);
      f_crcbt = i_crc;
      for (int unsigned v_bit = 0; v_bit < LPARA_BITS_BYTE; v_bit++)
        f_crcbt = {1'b0, f_crcbt[31:1]}
                ^ ((f_crcbt[0] ^ i_byte[v_bit[2:0]]) ? i_poly : 32'h0);
    endfunction

    // --------------------------------------------------------------------------------------------
    // Transfer fields
    // --------------------------------------------------------------------------------------------
    // Mode; a build with one mode ignores the select
    assign w_bt      = PARA_EN_HDR_BT[0] & (i_hdr_mode | ~PARA_EN_HDR_DDR[0]);
    assign w_rnw     = i_hdr_cmd[0];
    assign w_bc_addr = (i_hdr_cmd[7:1] == LPARA_ADDR_BC[6:0]);

    // A start is taken in idle, or in the wait after a kept message
    assign w_begin = i_hdr_start & ~reg_run & ((reg_fsm_chdr_current_state == ENUM_ST_CHDR_IDLE)
                                             | (reg_fsm_chdr_current_state == ENUM_ST_CHDR_HEAD));

    // The abort acts while data is moved
    assign w_abort = i_hdr_abort & (reg_fsm_chdr_current_state == ENUM_ST_CHDR_DATA);

    // Message flag, from the start to the end of the last pattern
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_run
      if (!i_rst_n_core)
        reg_run <= 1'b0;
      else
        reg_run <= (reg_run | w_begin) & ~reg_done_pat & ~i_soft_rst;
    end

    // A direct command code keeps its framing over the following messages until the next broadcast
    // address or the exit pattern
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ccc
      if (!i_rst_n_core)
        reg_ccc <= 1'b0;
      else if (reg_done_pat)
        reg_ccc <= (reg_fsm_chdr_current_state == ENUM_ST_CHDR_RSTRT) & w_bt
                 & (w_bc_addr ? i_hdr_cmd[15] : reg_ccc);
      else
        reg_ccc <= reg_ccc & ~i_soft_rst;
    end

    // HDR-DDR command word: bit 0 makes the second parity bit 1
    assign w_ddr_head = {w_rnw, i_hdr_cmd[14:8], i_hdr_cmd[7:1],
                         ^{i_hdr_cmd[14], i_hdr_cmd[12], i_hdr_cmd[10], i_hdr_cmd[8],
                           i_hdr_cmd[6], i_hdr_cmd[4], i_hdr_cmd[2]}};

    // HDR-BT control byte of the header, with the parity of the whole header
    assign w_bt_ctl = {reg_hdr_par, 1'b0, ~i_hdr_old_frm, reg_ccc & ~w_bc_addr, 1'b0,
                       i_hdr_crc32, w_rnw};

    // Header parity: bit 1 over the odd bits, bit 0 over the even bits and 1
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_hdr_par
      if (!i_rst_n_core)
        reg_hdr_par <= 2'b00;
      else
        reg_hdr_par <= {^(i_hdr_cmd[31:0] & LPARA_ODD_BITS)
                        ^ ^(i_hdr_cmd[39:32] & LPARA_ODD_BITS[7:0]) ^ i_hdr_crc32 ^ (reg_ccc & ~w_bc_addr),
                        ^(i_hdr_cmd[31:0] & LPARA_EVEN_BITS)
                        ^ ^(i_hdr_cmd[39:32] & LPARA_EVEN_BITS[7:0]) ^ w_rnw ^ ~i_hdr_old_frm ^ 1'b1};
    end

    // Header byte of the running index
    always_comb begin : p_com_bt_head
      w_bt_head = w_bt_ctl;
      case (reg_idx[2:0])
        3'd0:                 w_bt_head = i_hdr_cmd[7:0];
        3'd1:                 w_bt_head = i_hdr_cmd[15:8];
        LPARA_IDX_2[2:0]: w_bt_head = i_hdr_cmd[23:16];
        LPARA_IDX_3[2:0]: w_bt_head = i_hdr_cmd[31:24];
        LPARA_IDX_4[2:0]: w_bt_head = i_hdr_cmd[39:32];
        default:              w_bt_head = w_bt_ctl;
      endcase
    end

    // --------------------------------------------------------------------------------------------
    // Pair shifter
    // --------------------------------------------------------------------------------------------
    // The element ends with its last pair
    assign w_pair_last = i_pair_done & (reg_num == LPARA_PAIR_ONE[3:0]);

    // Shift registers in both directions, one pair at a time
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_shift
      if (!i_rst_n_core) begin
        reg_sh   <= 20'h0;
        reg_num  <= 4'h0;
        reg_drv  <= 1'b0;
        reg_oe   <= 2'b00;
        reg_pu   <= 1'b0;
        reg_patt <= 1'b0;
      end else if (w_load) begin
        reg_sh   <= w_val;
        reg_num  <= w_num;
        reg_drv  <= w_drv;
        reg_oe   <= w_oe_first;
        reg_pu   <= w_pu;
        reg_patt <= (reg_el == ENUM_EL_PAT);
      end else if (i_pair_done) begin
        reg_sh   <= {reg_sh[17:0], 2'b00};
        reg_num  <= reg_num - 4'h1;
        reg_oe   <= {reg_drv, reg_drv};
        reg_pu   <= 1'b0;
      end
    end

    // Pair request, received bits and the end pulse; the checks of the received bits are registered
    // between the end of the last pair and the end pulse
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_pair
      if (!i_rst_n_core) begin
        reg_pair_vld  <= 1'b0;
        reg_rx        <= 20'h0;
        reg_word_end  <= 1'b0;
        reg_word_done <= 1'b0;
      end else begin
        reg_pair_vld  <= ((reg_pair_vld & ~i_pair_ready) | w_load | (i_pair_done & ~w_pair_last))
                       & ~i_soft_rst;
        reg_rx        <= i_pair_done ? {reg_rx[17:0], i_pair_rdata} : reg_rx;
        reg_word_end  <= w_pair_last & ~i_soft_rst;
        reg_word_done <= reg_word_end & ~i_soft_rst;
      end
    end

    // Received word (first bit is the highest) and byte (first bit is the lowest)
    assign w_rx_word = reg_rx[17:2];
    assign w_rx_byte = f_rev(reg_rx[7:0]);

    // Parity of a data word, and odd parity over bits 7 to 2 of a control byte
    assign w_rx_par_ok  = (reg_rx[1] == ^(w_rx_word & LPARA_ODD_BITS[15:0]))
                        & ((reg_rx[0] ^ i_inj_hdr) == ~^(w_rx_word & LPARA_EVEN_BITS[15:0]));
    // Control byte fields
    assign w_ctl_par_ok = ^{w_rx_byte[7:2], i_inj_hdr};
    assign w_ctl_last   = w_rx_byte[2];
    assign w_ctl_dly    = ~w_rx_byte[2] & w_rx_byte[4];
    assign w_rx_blk_num = w_ctl_last ? ({1'b0, w_rx_byte[7:4], 1'b0} + 6'h2) : LPARA_BLOCK[5:0];

    // --------------------------------------------------------------------------------------------
    // Element decode
    // --------------------------------------------------------------------------------------------
    // Finished elements, one pulse each, and the checks of the received bits
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_done_el
      if (!i_rst_n_core) begin
        reg_done_head <= 1'b0;
        reg_done_turn <= 1'b0;
        reg_done_pre  <= 1'b0;
        reg_done_pay  <= 1'b0;
        reg_done_ctla <= 1'b0;
        reg_done_ctlb <= 1'b0;
        reg_done_pat  <= 1'b0;
        reg_par_ok    <= 1'b0;
        reg_ctl_ok    <= 1'b0;
        reg_crc_ok    <= 1'b0;
      end else begin
        reg_done_head <= reg_word_end & (reg_el == ENUM_EL_HEAD) & ~i_soft_rst;
        reg_done_turn <= reg_word_end & (reg_el == ENUM_EL_TURN) & ~i_soft_rst;
        reg_done_pre  <= reg_word_end & (reg_el == ENUM_EL_PRE) & ~i_soft_rst;
        reg_done_pay  <= reg_word_end & (reg_el == ENUM_EL_PAY) & ~i_soft_rst;
        reg_done_ctla <= reg_word_end & (reg_el == ENUM_EL_CTLA) & ~i_soft_rst;
        reg_done_ctlb <= reg_word_end & (reg_el == ENUM_EL_CTLB) & ~i_soft_rst;
        reg_done_pat  <= reg_word_end & (reg_el == ENUM_EL_PAT) & ~i_soft_rst;
        reg_par_ok    <= w_rx_par_ok;
        reg_ctl_ok    <= w_ctl_par_ok;
        reg_crc_ok    <= (reg_el == ENUM_EL_CR5) ? ((reg_rx[5:1] ^ {4'h0, i_inj_hdr}) == reg_crc[4:0])
                                                 : ((w_rx_byte ^ {7'h0, i_inj_hdr}) == w_crc_byte);
      end
    end

    // Answer of the target: second bit of the pair, or of the Transition byte
    assign w_accept   = w_bt ? ~reg_rx[6] : ~reg_rx[0];
    assign w_has_data = ~reg_len_zero | (w_bt & i_hdr_old_frm);

    // Preamble of a DDR word: 01 = checksum word, 10 = ended early, the rest is wrong framing
    assign w_pre_crc = reg_done_pre & w_rnw & (reg_rx[1:0] == 2'b01);
    assign w_pre_end = reg_done_pre & (reg_rx[1:0] == 2'b10)
                     & (w_rnw ? reg_end_req : i_hdr_end_cfg[1]);
    // Any other preamble than 11 of a running read is wrong
    assign w_pre_bad = reg_done_pre & w_rnw & ~w_pre_crc & ~w_pre_end
                     & ((reg_rx[1:0] != 2'b11) | reg_end_req);

    // Wrong framing or parity in a read: clock until the target has released SDA
    assign w_set_par = (reg_done_pay & w_rnw & ~w_bt & ~reg_par_ok)
                     | (reg_done_ctlb & w_rnw & ~reg_ctl_ok);
    // Framing errors that lose the position, and those of the checksum word
    assign w_set_frm = w_pre_bad | (reg_done_ctla & w_rnw & ~reg_rx[1])
                     | (reg_word_done & w_rnw & (reg_el == ENUM_EL_TOK) & (reg_rx[3:0] != 4'hC))
                     | (reg_word_done & w_rnw & (reg_el == ENUM_EL_CBC) & ~w_cbc_ok);
    // Drain request, only from the data state
    assign w_drain   = w_set_par | w_pre_bad | (reg_done_ctla & w_rnw & ~reg_rx[1]);

    // Data that is asked to end: length reached or abort
    assign w_end_req = w_rnw & (reg_rem_zero | w_abort);

    // Stop while an element waits. An abort lets a block or word go on while its bytes come, and
    // stops at the next boundary; an old header without data goes to its checksum at once
    assign w_no_data   = (reg_fsm_chdr_current_state == ENUM_ST_CHDR_DATA) & reg_pend;
    // No byte comes for the element that waits
    assign w_dry       = ~w_el_rdy & ~(i_hdr_tx_valid & (~w_bt | i_hdr_blk_ok | (reg_idx != 6'h0)));
    // Stop without and with a checksum
    assign w_stop_skip = w_no_data & w_abort & ~w_rnw & ((reg_el == ENUM_EL_CTLA)
                                                       | ((reg_el == ENUM_EL_PAY) & w_dry));
    // Any stop
    assign w_stop      = w_stop_skip | (w_no_data & ((reg_el == ENUM_EL_CTLA) & reg_len_zero))
                       | (w_no_data & w_abort & ~w_rnw & (reg_el == ENUM_EL_PRE));

    // Stop request, one cycle; it never comes together with the load of the element
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_stop
      if (!i_rst_n_core) begin
        reg_stop      <= 1'b0;
        reg_stop_skip <= 1'b0;
      end else begin
        reg_stop      <= w_stop & ~reg_stop & ~reg_el_rdy;
        reg_stop_skip <= w_stop_skip & ~reg_stop & ~reg_el_rdy;
      end
    end

    // Leave the frame without a checksum: the bits already sent announce data that will not come
    assign w_skip = reg_stop_skip | (w_pre_end & i_hdr_end_cfg[2]);

    // Data is complete, or ends early
    always_comb begin : p_com_to_crc
      w_to_crc = reg_stop;
      case (reg_el)
        ENUM_EL_PRE:  w_to_crc = reg_stop | w_pre_crc | w_pre_end | w_pre_bad;
        ENUM_EL_PAY:  w_to_crc = reg_stop
                               | (reg_done_pay & (w_bt ? (w_idx_last & reg_last)
                                                     : ((~w_rnw & reg_rem_zero) | w_set_par)));
        ENUM_EL_CTLA: w_to_crc = reg_stop | (reg_done_ctla & w_rnw & ~reg_rx[1]);
        ENUM_EL_CTLB: w_to_crc = reg_done_ctlb & (reg_term | w_set_par);
        default:      w_to_crc = 1'b0;
      endcase
    end

    // The checksum state ends with its last element
    always_comb begin : p_com_crc_leave
      w_crc_leave = reg_skip;
      case (reg_el)
        ENUM_EL_DRN: w_crc_leave = w_drn_end | reg_skip;
        ENUM_EL_CR5: w_crc_leave = reg_word_done | reg_skip;
        ENUM_EL_VFB: w_crc_leave = reg_word_done | reg_skip;
        default:     w_crc_leave = reg_skip;
      endcase
    end

    // Next element. It follows the next state, but it is written with the current state, so the
    // late
    // end conditions only select between two elements that are ready (depth)
    always_comb begin : p_com_el
      w_el_nxt = ENUM_EL_HEAD;
      case (reg_fsm_chdr_current_state)
        ENUM_ST_CHDR_HEAD: begin
          case ({reg_done_head & w_idx_last, i_hdr_leave & ~reg_run})
            2'b10, 2'b11: w_el_nxt = ENUM_EL_TURN;
            2'b01:        w_el_nxt = ENUM_EL_PAT;
            default:      w_el_nxt = ENUM_EL_HEAD;
          endcase
        end
        ENUM_ST_CHDR_TURN: begin
          casez ({reg_done_turn, w_accept & w_has_data})
            2'b0?:   w_el_nxt = ENUM_EL_TURN;
            2'b11:   w_el_nxt = w_el_data;
            default: w_el_nxt = ENUM_EL_PAT;
          endcase
        end
        ENUM_ST_CHDR_DATA:  w_el_nxt = w_to_crc ? w_el_crc : w_el_data;
        ENUM_ST_CHDR_CRC:   w_el_nxt = w_crc_leave ? ENUM_EL_PAT : w_el_crc;
        ENUM_ST_CHDR_RSTRT: w_el_nxt = reg_done_pat ? ENUM_EL_HEAD : ENUM_EL_PAT;
        ENUM_ST_CHDR_EXIT:  w_el_nxt = reg_done_pat ? ENUM_EL_HEAD : ENUM_EL_PAT;
        default:            w_el_nxt = ENUM_EL_HEAD;
      endcase
    end

    // Next element of the data state
    always_comb begin : p_com_el_data
      w_el_data = reg_el;
      case (reg_el)
        ENUM_EL_TURN: w_el_data = w_bt ? ENUM_EL_CTLA : ENUM_EL_PAY;
        ENUM_EL_PRE:  w_el_data = reg_done_pre ? ENUM_EL_PAY : ENUM_EL_PRE;
        ENUM_EL_CTLA: w_el_data = reg_done_ctla ? ENUM_EL_CTLB : ENUM_EL_CTLA;
        ENUM_EL_CTLB: begin
          case ({reg_done_ctlb, w_rnw & w_ctl_dly})
            2'b10:   w_el_data = ENUM_EL_PAY;
            2'b11:   w_el_data = ENUM_EL_CTLA;
            default: w_el_data = ENUM_EL_CTLB;
          endcase
        end
        ENUM_EL_PAY: begin
          case ({reg_done_pay, w_bt, w_idx_last})
            3'b100, 3'b101: w_el_data = ENUM_EL_PRE;
            3'b111:         w_el_data = ENUM_EL_CTLA;
            default:        w_el_data = ENUM_EL_PAY;
          endcase
        end
        default: w_el_data = reg_el;
      endcase
    end

    // Next element of the checksum state
    always_comb begin : p_com_el_crc
      w_el_crc = w_drain ? ENUM_EL_DRN : (w_bt ? ENUM_EL_CBC : ENUM_EL_TOK);
      case (reg_el)
        ENUM_EL_DRN: w_el_crc = ENUM_EL_DRN;
        ENUM_EL_TOK: w_el_crc = reg_word_done ? ENUM_EL_CR5 : ENUM_EL_TOK;
        ENUM_EL_CR5: w_el_crc = ENUM_EL_CR5;
        ENUM_EL_CBC: w_el_crc = reg_word_done ? ENUM_EL_CBY : ENUM_EL_CBC;
        ENUM_EL_CBY: w_el_crc = (reg_word_done & w_idx_last) ? ENUM_EL_VFA : ENUM_EL_CBY;
        ENUM_EL_VFA: w_el_crc = reg_word_done ? ENUM_EL_VFB : ENUM_EL_VFA;
        ENUM_EL_VFB: w_el_crc = ENUM_EL_VFB;
        default:     w_el_crc = w_drain ? ENUM_EL_DRN : (w_bt ? ENUM_EL_CBC : ENUM_EL_TOK);
      endcase
    end

    // An element waits for its load after a start, after each finished element and after a change
    // of state without one. Both signals are written per state, so the next state is not in their
    // path (depth): w_change is the condition to leave the state; w_wait_en is 0 when the next
    // state
    // is IDLE, or HEAD without a run. The end of a pattern is left to the use below.
    always_comb begin : p_com_wait
      w_change  = 1'b1;
      w_wait_en = 1'b1;
      case (reg_fsm_chdr_current_state)
        ENUM_ST_CHDR_IDLE: begin
          w_change  = i_hdr_start;
          w_wait_en = i_hdr_start & (reg_run | w_begin);
        end
        ENUM_ST_CHDR_HEAD: begin
          w_change  = w_head_leave;
          w_wait_en = w_head_leave | reg_run | w_begin;
        end
        ENUM_ST_CHDR_TURN:  w_change = reg_done_turn;
        ENUM_ST_CHDR_DATA:  w_change = w_to_crc;
        ENUM_ST_CHDR_CRC:   w_change = w_crc_leave;
        ENUM_ST_CHDR_RSTRT: w_change = reg_done_pat;
        ENUM_ST_CHDR_EXIT:  w_change = reg_done_pat;
        default: begin
          w_change  = 1'b1;
          w_wait_en = 1'b0;
        end
      endcase
    end

    // The header ends, or the bus leaves HDR before a run
    assign w_head_leave = (reg_done_head & w_idx_last) | (i_hdr_leave & ~reg_run);

    // Element register and its wait flag
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_el
      if (!i_rst_n_core) begin
        reg_el   <= ENUM_EL_HEAD;
        reg_pend <= 1'b0;
        reg_skip <= 1'b0;
      end else begin
        reg_el   <= w_el_nxt;
        reg_pend <= ((reg_pend & ~w_load) | w_begin | w_change
                     | (reg_word_done & ~reg_done_pat & ~w_drn_end)) & ~i_soft_rst
                  & w_wait_en & ~reg_done_pat;
        reg_skip <= w_skip & w_to_crc;
      end
    end

    // Byte index: header bytes, block bytes, checksum bytes
    assign w_idx_step = reg_word_done & ((reg_el == ENUM_EL_HEAD) | (reg_el == ENUM_EL_PAY)
                                       | (reg_el == ENUM_EL_CBY));

    // Last index of the running element
    always_comb begin : p_com_idx_last
      w_idx_last = ~w_bt;
      case (reg_el)
        ENUM_EL_HEAD: w_idx_last = ~w_bt | (reg_idx == LPARA_LAST_HEAD[5:0]);
        ENUM_EL_PAY:  w_idx_last = (reg_idx == LPARA_LAST_BYTE[5:0]);
        ENUM_EL_CBY:  w_idx_last = (reg_idx == LPARA_LAST_CRC[5:0]);
        default:      w_idx_last = 1'b0;
      endcase
    end

    // Index register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_idx
      if (!i_rst_n_core)
        reg_idx <= 6'h0;
      else if (w_begin | i_soft_rst | (w_idx_step & w_idx_last))
        reg_idx <= 6'h0;
      else
        reg_idx <= reg_idx + {5'h0, w_idx_step & w_bt};
    end

    // --------------------------------------------------------------------------------------------
    // State machine
    // --------------------------------------------------------------------------------------------
    // The pattern after the checksum: restart only after a message without an error
    assign w_keep_hdr = i_hdr_keep & ~w_err_any & ~i_hdr_abort;

    // State register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_fsm_chdr
      if (!i_rst_n_core)
        reg_fsm_chdr_current_state <= ENUM_ST_CHDR_IDLE;
      else if (i_soft_rst)
        reg_fsm_chdr_current_state <= ENUM_ST_CHDR_IDLE;
      else
        reg_fsm_chdr_current_state <= w_fsm_chdr_nxt_state;
    end

    // Next state
    always_comb begin : p_com_fsm_chdr
      w_fsm_chdr_nxt_state = reg_fsm_chdr_current_state;
      case (reg_fsm_chdr_current_state)
        ENUM_ST_CHDR_IDLE: begin
          if (i_hdr_start)
            w_fsm_chdr_nxt_state = ENUM_ST_CHDR_HEAD;
        end
        ENUM_ST_CHDR_HEAD: begin
          case ({reg_done_head & w_idx_last, i_hdr_leave & ~reg_run})
            2'b10, 2'b11: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_TURN;
            2'b01:        w_fsm_chdr_nxt_state = ENUM_ST_CHDR_EXIT;
            default:      w_fsm_chdr_nxt_state = ENUM_ST_CHDR_HEAD;
          endcase
        end
        ENUM_ST_CHDR_TURN: begin
          casez ({reg_done_turn, w_accept, w_has_data, w_keep_hdr})
            4'b0???: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_TURN;
            4'b111?: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_DATA;
            4'b1101: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_RSTRT;
            default: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_EXIT;
          endcase
        end
        ENUM_ST_CHDR_DATA: begin
          if (w_to_crc)
            w_fsm_chdr_nxt_state = ENUM_ST_CHDR_CRC;
        end
        ENUM_ST_CHDR_CRC: begin
          case ({w_crc_leave, w_keep_hdr & ~w_set_crc})
            2'b10:   w_fsm_chdr_nxt_state = ENUM_ST_CHDR_EXIT;
            2'b11:   w_fsm_chdr_nxt_state = ENUM_ST_CHDR_RSTRT;
            default: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_CRC;
          endcase
        end
        ENUM_ST_CHDR_RSTRT: begin
          if (reg_done_pat)
            w_fsm_chdr_nxt_state = ENUM_ST_CHDR_HEAD;
        end
        ENUM_ST_CHDR_EXIT: begin
          if (reg_done_pat)
            w_fsm_chdr_nxt_state = ENUM_ST_CHDR_IDLE;
        end
        default: w_fsm_chdr_nxt_state = ENUM_ST_CHDR_IDLE;
      endcase
    end

    // --------------------------------------------------------------------------------------------
    // Element load: value, number of pairs and drive
    // --------------------------------------------------------------------------------------------
    // The control byte of a block as sent on the line: a terminated block has no last mark
    always_comb begin : p_com_ctl_tx
      w_ctl_tx = 8'h0B;
      case ({reg_term, reg_rem_last})
        2'b01:   w_ctl_tx = {w_rem_code, ^w_rem_code, 3'b111};
        2'b00:   w_ctl_tx = 8'h0B;
        default: w_ctl_tx = 8'h09;
      endcase
    end

    // Control byte of the checksum block
    assign w_cbc_tx = {1'b0, reg_early, i_hdr_crc32, 1'b0, 1'b1 ^ reg_early ^ i_hdr_crc32, 3'b000};
    assign w_cbc_ok = (w_rx_byte == w_cbc_tx);

    // Bytes for a DDR word: the first byte is sent first
    assign w_tx_word = {reg_tx_buf[7:0], reg_tx_buf[15:8]};

    // Value, first bit on the bus at the top
    always_comb begin : p_com_val
      w_val = 20'h0;
      case (reg_el)
        ENUM_EL_HEAD: w_val = w_bt ? {f_rev(w_bt_head), 12'h0}
                                   : {2'b01, w_ddr_head, ^(w_ddr_head & LPARA_ODD_BITS[15:0]), 1'b1};
        ENUM_EL_TURN: w_val = w_bt ? {2'b10, w_rnw & i_hdr_dly_off, 5'b00111, 12'h0}
                                   : {2'b10, 18'h0};
        ENUM_EL_PRE:  w_val = {1'b1, ~w_rnw, 18'h0};
        ENUM_EL_PAY:  w_val = w_bt ? {reg_in_blk ? f_rev(reg_tx_buf[7:0]) : 8'h0, 12'h0}
                                   : {w_tx_word, ^(w_tx_word & LPARA_ODD_BITS[15:0]),
                                      ~^(w_tx_word & LPARA_EVEN_BITS[15:0]), 2'b00};
        ENUM_EL_CTLA: w_val = {2'b10, 18'h0};
        ENUM_EL_CTLB: w_val = {w_ctl_tx[2], w_ctl_tx[3], w_ctl_tx[4], w_ctl_tx[5], w_ctl_tx[6],
                               w_ctl_tx[7], 14'h0};
        ENUM_EL_TOK:  w_val = (w_rnw | reg_early) ? {4'hC, 16'h0} : {2'b01, 4'hC, 14'h0};
        ENUM_EL_CR5:  w_val = {reg_crc[4:0], 1'b1, 14'h0};
        ENUM_EL_CBC:  w_val = {f_rev(w_cbc_tx), 12'h0};
        ENUM_EL_CBY:  w_val = {f_rev(w_crc_byte), 12'h0};
        ENUM_EL_VFA:  w_val = {2'b10, 18'h0};
        ENUM_EL_PAT:  w_val = {1'b0, reg_fsm_chdr_current_state == ENUM_ST_CHDR_EXIT, 18'h0};
        default:      w_val = 20'h0;
      endcase
    end

    // Number of pairs
    always_comb begin : p_com_num
      w_num = LPARA_PAIR_ONE[3:0];
      case (reg_el)
        ENUM_EL_HEAD:               w_num = w_bt ? LPARA_PAIR_BYTE[3:0] : LPARA_PAIR_CMD[3:0];
        ENUM_EL_TURN:               w_num = w_bt ? LPARA_PAIR_BYTE[3:0] : LPARA_PAIR_ONE[3:0];
        ENUM_EL_PAY:                w_num = w_bt ? LPARA_PAIR_BYTE[3:0] : LPARA_PAIR_PAY[3:0];
        ENUM_EL_CBC, ENUM_EL_CBY:   w_num = LPARA_PAIR_BYTE[3:0];
        ENUM_EL_CTLB, ENUM_EL_CR5,
        ENUM_EL_VFB:                w_num = LPARA_PAIR_REST[3:0];
        ENUM_EL_TOK:                w_num = (w_rnw | reg_early) ? LPARA_PAIR_TOK[3:0]
                                                                : LPARA_PAIR_REST[3:0];
        default:                    w_num = LPARA_PAIR_ONE[3:0];
      endcase
    end

    // Drive: enable of the first pair and of the other pairs. 10 = park high, then release for the
    // answer; 01 = take SDA low in the second half; 00 = receive
    always_comb begin : p_com_drv
      w_drv      = ~w_rnw;
      w_oe_first = {~w_rnw, ~w_rnw};
      case (reg_el)
        ENUM_EL_HEAD, ENUM_EL_VFB, ENUM_EL_PAT: begin
          w_drv      = 1'b1;
          w_oe_first = 2'b11;
        end
        ENUM_EL_TURN: begin
          w_drv      = 1'b1;
          w_oe_first = {w_bt, ~w_bt & ~w_rnw & ~i_hdr_end_cfg[0]};
        end
        ENUM_EL_PRE:  w_oe_first = w_rnw ? {1'b0, w_end_req} : {1'b1, ~i_hdr_end_cfg[1]};
        ENUM_EL_CTLA: w_oe_first = w_rnw ? {1'b0, w_end_req} : 2'b10;
        ENUM_EL_VFA:  w_oe_first = w_rnw ? {1'b0, ~reg_err_crc & ~reg_err_frm} : 2'b10;
        ENUM_EL_DRN: begin
          w_drv      = 1'b0;
          w_oe_first = 2'b00;
        end
        ENUM_EL_TOK: begin
          w_drv      = ~w_rnw | reg_early;
          w_oe_first = {~w_rnw | reg_early, ~w_rnw | reg_early};
        end
        default: w_oe_first = {~w_rnw, ~w_rnw};
      endcase
    end

    // The pull-up holds SDA high in the elements in which the other side may answer with a 0
    assign w_pu = (reg_el == ENUM_EL_TURN) | (reg_el == ENUM_EL_PRE) | (reg_el == ENUM_EL_CTLA)
                | (reg_el == ENUM_EL_VFA);

    // An element is loaded when its bytes are there, or the received bytes have been taken. SCL is
    // held low only before a preamble, after the accept bit and before the first byte of a block
    always_comb begin : p_com_rdy
      w_el_rdy = (reg_out_num == 2'b00) & (reg_crc_num == 2'b00);
      case ({w_rnw, reg_el})
        {1'b0, ENUM_EL_PRE}: w_el_rdy = reg_tx_num[1];
        {1'b0, ENUM_EL_PAY}: w_el_rdy = w_bt ? (~w_in_blk | ((reg_tx_num != 2'b00)
                                                & (i_hdr_blk_ok | (reg_idx != 6'h0)))) : reg_tx_num[1];
        {1'b1, ENUM_EL_PAY}: w_el_rdy = (reg_out_num == 2'b00) & (~w_bt | i_hdr_blk_ok | i_hdr_abort
                                                                 | (reg_idx != 6'h0));
        default: w_el_rdy = (reg_out_num == 2'b00) & (reg_crc_num == 2'b00);
      endcase
    end

    // The conditions are registered, so an element is loaded two cycles after it starts to wait
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rdy
      if (!i_rst_n_core) begin
        reg_el_rdy <= 1'b0;
        reg_in_blk <= 1'b0;
      end else begin
        reg_el_rdy <= reg_pend & w_el_rdy & ~reg_el_rdy & ~w_stop & ~reg_stop & ~reg_skip;
        reg_in_blk <= w_in_blk;
      end
    end

    // Load strobe
    assign w_load      = reg_pend & reg_el_rdy;
    assign o_hdr_stall = reg_pend & ~w_el_rdy & (reg_fsm_chdr_current_state == ENUM_ST_CHDR_DATA);

    // Frame status: who ended the data, and the size of the block
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_frame
      if (!i_rst_n_core) begin
        reg_term    <= 1'b0;
        reg_end_req <= 1'b0;
        reg_early   <= 1'b0;
        reg_last    <= 1'b0;
        reg_blk_num <= 6'h0;
      end else begin
        reg_term    <= reg_done_ctla ? ~reg_rx[0] : (reg_term & ~w_begin);
        reg_end_req <= w_load ? w_end_req : reg_end_req;
        reg_early   <= (reg_early | w_pre_end | (reg_done_ctlb & reg_term)) & ~w_begin;
        case ({reg_done_ctlb & w_rnw, w_load & (reg_el == ENUM_EL_CTLB)})
          2'b10: begin
            reg_last    <= w_ctl_last;
            reg_blk_num <= w_rx_blk_num;
          end
          2'b01: begin
            reg_last    <= reg_rem_last;
            reg_blk_num <= reg_rem_last ? reg_rem[5:0] : LPARA_BLOCK[5:0];
          end
          default: reg_last <= reg_last;
        endcase
      end
    end

    // Valid byte of a block; the rest of a short last block is padding
    assign w_in_blk = (reg_idx < reg_blk_num);

    // --------------------------------------------------------------------------------------------
    // Byte stream
    // --------------------------------------------------------------------------------------------
    // Compare flags of the length and of the bytes left, one cycle later: each use is at least two
    // cycles after the change, because the checksum of the moved byte is computed first
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_cmp
      if (!i_rst_n_core) begin
        reg_len_zero <= 1'b0;
        reg_rem_zero <= 1'b0;
        reg_rem_last <= 1'b0;
      end else begin
        reg_len_zero <= (i_hdr_len == 16'h0);
        reg_rem_zero <= (reg_rem == 16'h0);
        reg_rem_last <= (reg_rem <= LPARA_BLOCK[15:0]);
      end
    end

    // Pairs of bytes left minus 1, for the last block
    assign w_rem_code = reg_rem[4:1] - 4'h1;

    // A byte or word moves on the bus: sent ones at the load, received ones at the end
    assign w_byte_move = w_rnw ? (reg_done_pay & (w_bt ? (reg_in_blk & ~reg_rem_zero) : reg_par_ok))
                               : (w_load & (reg_el == ENUM_EL_PAY) & (~w_bt | reg_in_blk));

    // Bytes left and bytes moved. HDR-DDR moves two bytes at a time, so only the upper bits count
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rem
      if (!i_rst_n_core) begin
        reg_rem <= 16'h0;
        reg_cnt <= 16'h0;
      end else begin
        case ({w_begin, w_byte_move})
          2'b10, 2'b11: begin
            reg_rem <= i_hdr_len;
            reg_cnt <= 16'h0;
          end
          2'b01: begin
            reg_rem <= {reg_rem[15:1] - {14'h0, ~w_bt | ~reg_rem[0]}, reg_rem[0] ^ w_bt};
            reg_cnt <= {reg_cnt[15:1] + {14'h0, ~w_bt | reg_cnt[0]}, reg_cnt[0] ^ w_bt};
          end
          default:      reg_rem <= reg_rem;
        endcase
      end
    end

    // Transmit buffer of two bytes; no byte beyond the length is taken
    assign w_tx_more      = (reg_rem[15:2] != 14'h0) | (reg_rem[1:0] > reg_tx_num);
    assign o_hdr_tx_ready = reg_run & ~w_rnw & ~reg_tx_num[1] & w_tx_more
                          & (~i_hdr_abort | (reg_el == ENUM_EL_PAY))
                          & ((reg_fsm_chdr_current_state == ENUM_ST_CHDR_DATA)
                           | (reg_fsm_chdr_current_state == ENUM_ST_CHDR_TURN));
    // Buffer events
    assign w_tx_push      = o_hdr_tx_ready & i_hdr_tx_valid;
    assign w_tx_take      = w_byte_move & ~w_rnw;

    // Buffer registers, the oldest byte is in the low half
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_tx
      if (!i_rst_n_core) begin
        reg_tx_buf <= 16'h0;
        reg_tx_num <= 2'b00;
      end else if (w_begin | i_soft_rst) begin
        reg_tx_buf <= 16'h0;
        reg_tx_num <= 2'b00;
      end else begin
        case ({w_tx_take, w_tx_push})
          2'b10: begin
            reg_tx_buf <= {8'h0, reg_tx_buf[15:8]};
            reg_tx_num <= w_bt ? (reg_tx_num - 2'h1) : 2'b00;
          end
          2'b01: begin
            reg_tx_buf <= reg_tx_num[0] ? {i_hdr_tx_data, reg_tx_buf[7:0]} : {8'h0, i_hdr_tx_data};
            reg_tx_num <= reg_tx_num + 2'h1;
          end
          2'b11:   reg_tx_buf <= {8'h0, i_hdr_tx_data};
          default: reg_tx_buf <= reg_tx_buf;
        endcase
      end
    end

    // Receive buffer of two bytes; an abort drops the bytes, so it never waits for the queue
    assign w_out_load = w_byte_move & w_rnw;
    assign w_out_step = o_hdr_rx_valid & i_hdr_rx_ready;

    // Buffer registers, the oldest byte is in the low half
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_out
      if (!i_rst_n_core) begin
        reg_out     <= 16'h0;
        reg_out_num <= 2'b00;
      end else if (w_abort | i_soft_rst) begin
        reg_out     <= 16'h0;
        reg_out_num <= 2'b00;
      end else begin
        case ({w_out_load, w_out_step})
          2'b10, 2'b11: begin
            reg_out     <= w_bt ? {8'h0, w_rx_byte} : {w_rx_word[7:0], w_rx_word[15:8]};
            reg_out_num <= {~w_bt, w_bt};
          end
          2'b01: begin
            reg_out     <= {8'h0, reg_out[15:8]};
            reg_out_num <= reg_out_num - 2'h1;
          end
          default: reg_out <= reg_out;
        endcase
      end
    end

    // --------------------------------------------------------------------------------------------
    // Checksum unit
    // --------------------------------------------------------------------------------------------
    // Sent bytes enter with the load, received bytes at the end of the element. A delay byte of the
    // target and padding are not covered
    assign w_crc_tx = w_load & (((reg_el == ENUM_EL_HEAD) & ~w_bt)
                              | (~w_rnw & ((reg_el == ENUM_EL_CTLB)
                                         | ((reg_el == ENUM_EL_PAY) & (~w_bt | reg_in_blk)))));
    // Received elements
    assign w_crc_rx = w_rnw & ((reg_done_ctlb & ~w_ctl_dly) | (reg_done_pay & (~w_bt | reg_in_blk)));

    // Byte buffer, the high byte is used first
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_crc_buf
      if (!i_rst_n_core) begin
        reg_crc_buf <= 16'h0;
        reg_crc_num <= 2'b00;
      end else begin
        case ({w_crc_rx, w_crc_tx})
          2'b10, 2'b11: begin
            reg_crc_buf <= w_bt ? {w_rx_byte, 8'h0} : w_rx_word;
            reg_crc_num <= {~w_bt, w_bt};
          end
          2'b01: begin
            reg_crc_buf <= w_crc_tx_word;
            reg_crc_num <= {~w_bt, w_bt};
          end
          default: begin
            reg_crc_buf <= {reg_crc_buf[7:0], 8'h0};
            reg_crc_num <= (reg_crc_num == 2'b00) ? 2'b00 : (reg_crc_num - 2'h1);
          end
        endcase
      end
    end

    // Sent bytes for the checksum
    always_comb begin : p_com_crc_tx
      w_crc_tx_word = w_ddr_head;
      case ({w_bt, reg_el == ENUM_EL_HEAD, reg_el == ENUM_EL_CTLB})
        3'b000:         w_crc_tx_word = w_tx_word;
        3'b101:         w_crc_tx_word = {w_ctl_tx, 8'h0};
        3'b100, 3'b110: w_crc_tx_word = {reg_tx_buf[7:0], 8'h0};
        default:        w_crc_tx_word = w_ddr_head;
      endcase
    end

    // Next value of each checksum; each polynomial is a constant, so the logic is a small XOR tree
    assign w_crc5_nxt  = f_crc5(reg_crc[4:0], reg_crc_buf[15:8]);
    assign w_crc16_nxt = f_crcbt(reg_crc, reg_crc_buf[15:8], LPARA_CRC16_POLY);
    assign w_crc32_nxt = f_crcbt(reg_crc, reg_crc_buf[15:8], LPARA_CRC32_POLY);

    // Start value and next value
    assign w_crc_init = w_bt ? (i_hdr_crc32 ? LPARA_CRC32_INIT : LPARA_CRC16_INIT) : LPARA_CRC5_INIT;
    assign w_crc_nxt  = w_bt ? (i_hdr_crc32 ? w_crc32_nxt : w_crc16_nxt) : {27'h0, w_crc5_nxt};

    // Checksum register
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_crc
      if (!i_rst_n_core)
        reg_crc <= 32'h0;
      else if (w_begin)
        reg_crc <= w_crc_init;
      else
        reg_crc <= (reg_crc_num != 2'b00) ? w_crc_nxt : reg_crc;
    end

    // Checksum byte of the running index
    always_comb begin : p_com_crc_byte
      w_crc_byte = reg_crc[7:0];
      case (reg_idx[1:0])
        2'd1:    w_crc_byte = reg_crc[15:8];
        LPARA_IDX_2[1:0]: w_crc_byte = reg_crc[23:16];
        LPARA_IDX_3[1:0]: w_crc_byte = reg_crc[31:24];
        default: w_crc_byte = reg_crc[7:0];
      endcase
    end

    // Checksum result: compared in a read, answered by the target in an HDR-BT write
    always_comb begin : p_com_set_crc
      w_set_crc = 1'b0;
      case (reg_el)
        ENUM_EL_CR5, ENUM_EL_CBY: w_set_crc = reg_word_done & w_rnw & ~reg_crc_ok;
        ENUM_EL_VFA:              w_set_crc = reg_word_done & ~w_rnw & reg_rx[0];
        default:                  w_set_crc = 1'b0;
      endcase
    end

    // --------------------------------------------------------------------------------------------
    // Errors and result
    // --------------------------------------------------------------------------------------------
    // The drain ends after enough SCL periods with SDA high; an abort ends it at once
    assign w_drn_end = reg_word_done & (reg_el == ENUM_EL_DRN)
                     & (i_hdr_abort | ((&reg_rx[1:0])
                        & (reg_drn_cnt == (w_bt ? LPARA_DRN_BT[7:0] : LPARA_DRN_DDR[7:0]))));

    // Count of SCL periods with SDA high
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_drn
      if (!i_rst_n_core)
        reg_drn_cnt <= 8'h1;
      else if (w_begin | (reg_word_done & ~(&reg_rx[1:0])) | w_drain)
        reg_drn_cnt <= 8'h1;
      else
        reg_drn_cnt <= reg_drn_cnt + {7'h0, reg_word_done & (reg_el == ENUM_EL_DRN)};
    end

    // Error flags of this message
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_err
      if (!i_rst_n_core) begin
        reg_err_abt  <= 1'b0;
        reg_err_crc  <= 1'b0;
        reg_err_par  <= 1'b0;
        reg_err_frm  <= 1'b0;
        reg_err_nack <= 1'b0;
      end else begin
        reg_err_abt  <= (reg_err_abt | w_abort) & ~w_begin;
        reg_err_crc  <= (reg_err_crc | w_set_crc) & ~w_begin;
        reg_err_par  <= (reg_err_par | w_set_par) & ~w_begin;
        reg_err_frm  <= (reg_err_frm | w_set_frm) & ~w_begin;
        reg_err_nack <= (reg_err_nack | (reg_done_turn & ~w_accept)) & ~w_begin;
      end
    end

    // Any error, also bytes that were not moved
    assign w_err_any = reg_err_abt | reg_err_crc | reg_err_par | reg_err_frm | reg_err_nack
                     | (~reg_rem_zero & (reg_fsm_chdr_current_state != ENUM_ST_CHDR_TURN));

    // Error code: abort, checksum, parity, framing, refused, ended early
    always_comb begin : p_com_err
      w_err_code = 4'h0;
      casez ({reg_err_abt, reg_err_crc, reg_err_par, reg_err_frm, reg_err_nack, ~reg_rem_zero})
        6'b1?????: w_err_code = LPARA_ERR_ABORT[3:0];
        6'b01????: w_err_code = LPARA_ERR_CRC[3:0];
        6'b001???: w_err_code = LPARA_ERR_PAR[3:0];
        6'b0001??: w_err_code = LPARA_ERR_FRM[3:0];
        6'b00001?: w_err_code = LPARA_ERR_NACK[3:0];
        6'b000001: w_err_code = LPARA_ERR_SHORT[3:0];
        default:   w_err_code = 4'h0;
      endcase
    end

    // Result registers
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_done
      if (!i_rst_n_core) begin
        reg_done <= 1'b0;
        reg_kept <= 1'b0;
        reg_err  <= 4'h0;
      end else begin
        reg_done <= reg_done_pat & ~i_soft_rst;
        reg_kept <= reg_done_pat ? (reg_fsm_chdr_current_state == ENUM_ST_CHDR_RSTRT) : reg_kept;
        reg_err  <= reg_done_pat ? w_err_code : reg_err;
      end
    end

    // Results
    assign o_hdr_done = reg_done;
    assign o_hdr_err  = reg_err;
    assign o_hdr_kept = reg_kept;
    assign o_hdr_cnt  = reg_cnt;

    // Byte stream outputs
    assign o_hdr_rx_valid = (reg_out_num != 2'b00);
    assign o_hdr_rx_data  = reg_out[7:0];

    // Pair outputs
    assign o_pair_valid = reg_pair_vld;
    assign o_pair_patt  = reg_patt;
    assign o_pair_data  = reg_patt ? {1'b0, reg_sh[18]} : reg_sh[19:18];
    assign o_pair_oe    = reg_oe;
    assign o_pair_pu    = reg_pu;
  end else begin : gen_no_hdr
    // Without HDR in the controller the outputs are 0
    assign o_hdr_tx_ready = 1'b0;
    assign o_hdr_rx_valid = 1'b0;
    assign o_hdr_rx_data  = 8'h0;
    assign o_hdr_stall    = 1'b0;
    assign o_hdr_done     = 1'b0;
    assign o_hdr_err      = 4'h0;
    assign o_hdr_kept     = 1'b0;
    assign o_hdr_cnt      = 16'h0;
    assign o_pair_valid   = 1'b0;
    assign o_pair_patt    = 1'b0;
    assign o_pair_data    = 2'h0;
    assign o_pair_oe      = 2'h0;
    assign o_pair_pu      = 1'b0;
  end

endmodule
