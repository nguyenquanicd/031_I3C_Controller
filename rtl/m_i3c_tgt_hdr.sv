/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : HDR engine of the I3C target. Receives and sends HDR-DDR words and HDR-BT blocks
 *                in the SCL domain (section 7 of M09). SDA is sampled by one flop on the rising
 *                edge; all other flops use the falling edge and see both bits of a pair there
 *                (use of both edges, P16; no process uses both).
 *                The element that runs on the bus (word, control byte) is counted in pairs.
 *                Outputs *_pair and *_oe are the wanted line levels: bit 1 is taken by the
 *                falling-edge flop of m_i3c_tgt_sdr, bit 0 by its rising-edge flop.
 *                Depth (section 13.1): decisions of an element are registered before its last pair;
 *                the last pair, the mode, a restart and the FIFO state are late selects.
 *                The checksum runs one SCL period behind the line.
 *                DEC-004: SCL is never driven; a header that asks for it is refused.
 *                DEC-005: missing data in a block is sent as 0 and the checksum is inverted.
 */
`timescale 1ns/1ps

module m_i3c_tgt_hdr #(
  // Parameter Description: 1 builds the target role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: 1 builds HDR-DDR framing and CRC-5.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 builds HDR-BT framing, CRC-16 and CRC-32.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  localparam logic [31:0] LPARA_BUILD      = (PARA_EN_HDR_DDR | PARA_EN_HDR_BT) & PARA_EN_TGT,
  localparam logic [31:0] LPARA_CRC5_INIT  = 32'h0000001F,
  localparam logic [31:0] LPARA_CRC16_INIT = 32'h0000FFFF,
  localparam logic [31:0] LPARA_CRC32_INIT = 32'hFFFFFFFF,
  localparam logic [31:0] LPARA_CRC5_POLY  = 32'h00000005,
  localparam logic [31:0] LPARA_CRC16_POLY = 32'h0000A001,
  localparam logic [31:0] LPARA_CRC32_POLY = 32'hEDB88320,
  localparam logic [31:0] LPARA_ODD_BITS   = 32'hAAAAAAAA,
  localparam logic [31:0] LPARA_EVEN_BITS  = 32'h55555555,
  localparam logic [31:0] LPARA_IDX_2      = 32'd2,
  localparam logic [31:0] LPARA_IDX_3      = 32'd3,
  localparam logic [31:0] LPARA_BYTE_W     = 32'd8,
  localparam logic [31:0] LPARA_SH_W       = 32'd18,
  localparam logic [31:0] LPARA_BLOCK      = 32'd32,
  localparam logic [31:0] LPARA_LAST_BYTE  = 32'd31,
  localparam logic [31:0] LPARA_LAST_HEAD  = 32'd5,
  localparam logic [31:0] LPARA_LAST_CRC   = 32'd3,
  localparam logic [31:0] LPARA_MAX_DELAY  = 32'd1023,
  localparam logic [31:0] LPARA_PAIR_CMD   = 32'd10,
  localparam logic [31:0] LPARA_PAIR_PAY   = 32'd9,
  localparam logic [31:0] LPARA_PAIR_BYTE  = 32'd4,
  localparam logic [31:0] LPARA_PAIR_REST  = 32'd3,
  localparam logic [31:0] LPARA_PAIR_TOK   = 32'd2,
  localparam logic [31:0] LPARA_PAIR_ONE   = 32'd1,
  localparam logic [31:0] LPARA_EL_HEAD    = 32'd0,
  localparam logic [31:0] LPARA_EL_TURN    = 32'd1,
  localparam logic [31:0] LPARA_EL_PRE     = 32'd2,
  localparam logic [31:0] LPARA_EL_PAY     = 32'd3,
  localparam logic [31:0] LPARA_EL_CTLA    = 32'd4,
  localparam logic [31:0] LPARA_EL_CTLB    = 32'd5,
  localparam logic [31:0] LPARA_EL_TOK     = 32'd6,
  localparam logic [31:0] LPARA_EL_CR5     = 32'd7,
  localparam logic [31:0] LPARA_EL_CBC     = 32'd8,
  localparam logic [31:0] LPARA_EL_CBY     = 32'd9,
  localparam logic [31:0] LPARA_EL_VFY     = 32'd10,
  localparam logic [31:0] LPARA_EL_NUM     = 32'd11,
  localparam logic [31:0] LPARA_MARK_END   = 32'd2,
  localparam logic [31:0] LPARA_MARK_LAST  = 32'd3
) (
  // Clock and reset
  input  wire         i_clk_scl,
  input  wire         i_rst_n_scl,

  // Mode of the bus and SDA pin
  input  wire         i_hdr_active,
  input  wire         i_hdr_mode_sel,
  input  wire         i_hdr_restart,
  input  wire         i_hdr_sda_in,

  // Address compare in the SDR engine. The address is given one SCL period before the last header
  // pair; the SDR engine answers from flops in the period of that pair
  output logic [6:0]  o_hdr_addr,
  output logic        o_hdr_rnw,
  input  wire         i_hdr_match,
  input  wire         i_hdr_rd_ok,

  // Bytes to send
  input  wire  [8:0]  i_hdr_tx_byte,
  input  wire         i_hdr_tx_empty,
  input  wire  [15:0] i_hdr_tx_len,
  output logic        o_hdr_tx_pop,

  // Received bytes and marks
  output logic        o_hdr_rx_push,
  output logic [10:0] o_hdr_rx_byte,
  output logic        o_hdr_crc_err,

  // SDA request
  output logic [1:0]  o_hdr_sda_pair,
  output logic [1:0]  o_hdr_oe,

  // Settings, quasi-static
  input  wire         i_cfg_ddr_en,
  input  wire         i_cfg_bt_en,
  input  wire         i_cfg_end_crc,

  // Error injection, level: 1 inverts one received check bit in front of its check
  input  wire         i_inj_hdr
);

  // The module is built only with the target role and an HDR mode
  if (LPARA_BUILD != 32'd0) begin : gen_hdr
    // Encodings
    typedef enum logic [2:0] {
      ENUM_ST_THDR_IDLE  = 3'd0,
      ENUM_ST_THDR_HEAD  = 3'd1,
      ENUM_ST_THDR_TURN  = 3'd2,
      ENUM_ST_THDR_WR    = 3'd3,
      ENUM_ST_THDR_RD    = 3'd4,
      ENUM_ST_THDR_CRC   = 3'd5,
      ENUM_ST_THDR_SKIP  = 3'd6
    } fsm_thdr_type_def;

    // State registers
    fsm_thdr_type_def reg_fsm_thdr_current_state;
    fsm_thdr_type_def w_fsm_thdr_nxt_state;

    // Mode and element that runs in this SCL period. Elements (one flop for each): header, accept,
    // DDR preamble, payload, BT control byte in two parts, DDR token, DDR checksum, BT checksum
    // control, BT checksum byte, BT verify byte
    logic        w_bt;
    logic        w_mode_on;
    logic        w_first;
    logic        w_go;
    logic        w_run;
    logic        w_end;
    logic        w_st_idle;
    logic        w_st_wr;
    logic        w_st_rd;
    logic [LPARA_EL_NUM-1:0] reg_el;
    logic [LPARA_EL_NUM-1:0] w_el_nxt;
    logic        w_to_crc;
    logic [3:0]  reg_num;
    logic [3:0]  w_num_nxt;
    logic        reg_end;
    logic        w_one_pair;
    logic        reg_start;
    logic [5:0]  reg_idx;
    logic        reg_idx_last;
    logic        w_idx_last;

    // Received bits
    logic        reg_rise;
    logic [1:0]  w_pair;
    logic [15:0] reg_rx;
    logic [17:0] w_rx;
    logic [7:0]  w_rx_byte;
    logic [1:0]  reg_par;
    logic [1:0]  w_par;
    logic        w_par_word;
    logic        w_par_ctl;

    // Header
    logic        reg_pre_ok;
    logic        w_hd_rnw;
    logic        w_head_end;
    logic        w_head_ok;
    logic        w_accept;
    logic        reg_rnw;
    logic        reg_crc32;
    logic        reg_old_frm;
    logic        reg_dly_off;
    logic        w_can_answer;
    logic        reg_len_ok;

    // Block and end of the data
    logic        reg_fresh;
    logic        reg_term;
    logic        reg_last;
    logic        reg_dly;
    logic [9:0]  reg_dly_cnt;
    logic        reg_dly_max;
    logic        w_dly;
    logic [5:0]  reg_blk_num;
    logic        reg_in_blk;
    logic        reg_nxt_in_blk;
    logic        w_zero_crc;
    logic        w_early_stop;
    logic        w_rd_stop;
    logic        w_bad;
    logic        w_wr_crc;
    logic        w_rd_crc;
    logic [15:0] reg_rem;
    logic [15:0] w_rem_dec;
    logic        reg_rem_last;
    logic [3:0]  reg_rem_code;

    // Transmit bytes
    logic        reg_rd_run;
    logic        w_fetch;
    logic        w_take;
    logic [15:0] reg_buf;
    logic [1:0]  reg_buf_num;
    logic [23:0] w_buf;
    logic [1:0]  w_buf_num;
    logic        reg_mark;
    logic        w_mark;
    logic        w_none;
    logic        w_word_av;
    logic        w_pay_load;
    logic        w_bt_step;
    logic        w_pay_step;
    logic        w_blk_byte;
    logic [7:0]  w_byte0;
    logic [7:0]  w_byte1;
    logic        w_unf_mid;
    logic        w_unf_end;
    logic        reg_mid_set;
    logic        reg_end_set;
    logic        reg_unf;
    logic        reg_inv;

    // Output former
    logic [17:0] reg_sh;
    logic [17:0] w_sh_nxt;
    logic [17:0] w_val;
    logic [17:0] w_val_pay;
    logic [17:0] w_shift;
    logic        w_par_ins;
    logic [2:0]  reg_oe;
    logic [3:0]  w_oe_nxt;
    logic [3:0]  w_oe_load;
    logic [3:0]  w_oe_shift;
    logic        w_drive;

    // Checksum
    logic [31:0] reg_crc;
    logic [31:0] w_crc_nxt;
    logic [31:0] w_crc_out;
    logic [31:0] w_poly;
    logic [1:0]  reg_crc_pair;
    logic        reg_crc_en;
    logic        w_crc_en;
    logic        w_crc_ctl;
    logic [1:0]  w_crc_pair;
    logic [1:0]  w_crc_sel;
    logic [7:0]  w_crc_byte;
    logic [7:0]  reg_crc_byte;
    logic [5:0]  w_ctl_tx;
    logic [7:0]  w_cbc;
    logic        reg_err_crc;
    logic        reg_err_par;
    logic        reg_early;
    logic        w_set_crc;
    logic        w_set_par;
    logic        w_end_ctrl;

    // Queue of bytes to the crossing
    logic [39:0] reg_q;
    logic [2:0]  reg_q_num;
    logic        reg_q_head;
    logic        reg_q_end;
    logic        w_push_data;
    logic        w_push_end;
    logic [7:0]  w_sts;
    logic        reg_err_level;

    // Reverses the bit order of one byte, because HDR-BT sends the least significant bit first
    function automatic logic [7:0] f_rev(input logic [7:0] i_byte);
      f_rev = {i_byte[0], i_byte[1], i_byte[2], i_byte[3],
               i_byte[4], i_byte[5], i_byte[6], i_byte[7]};
    endfunction

    // One bit of CRC-5, highest bit first
    function automatic logic [4:0] f_crc5(input logic [4:0] i_crc, input logic i_bit);
      f_crc5 = {i_crc[3:0], 1'b0} ^ ((i_crc[4] ^ i_bit) ? LPARA_CRC5_POLY[4:0] : 5'h0);
    endfunction

    // One bit of CRC-16 or CRC-32, lowest bit first, with the reflected polynomial
    function automatic logic [31:0] f_crcbt(input logic [31:0] i_crc, input logic i_bit,
                                            input logic [31:0] i_poly);
      f_crcbt = {1'b0, i_crc[31:1]} ^ ((i_crc[0] ^ i_bit) ? i_poly : 32'h0);
    endfunction

    // --------------------------------------------------------------------------------------------
    // Mode and running element
    // --------------------------------------------------------------------------------------------
    // Mode; a build with one mode ignores the select
    assign w_bt      = PARA_EN_HDR_BT[0] & (i_hdr_mode_sel | ~PARA_EN_HDR_DDR[0]);
    assign w_mode_on = i_hdr_active & (w_bt ? i_cfg_bt_en : i_cfg_ddr_en);

    // State flags
    assign w_st_idle = (reg_fsm_thdr_current_state == ENUM_ST_THDR_IDLE);
    assign w_st_wr   = (reg_fsm_thdr_current_state == ENUM_ST_THDR_WR);
    assign w_st_rd   = (reg_fsm_thdr_current_state == ENUM_ST_THDR_RD);

    // The first header pair is on the bus in the SCL period in which the mode or a restart shows
    // up.
    // No element ends in that period, so it only selects the start values at the end of each path.
    assign w_first = w_mode_on & (i_hdr_restart | w_st_idle);
    assign w_go    = w_mode_on & ~i_hdr_restart;
    assign w_run   = ~w_st_idle & (reg_fsm_thdr_current_state != ENUM_ST_THDR_SKIP);

    // Last pair of the element
    assign w_end = w_run & reg_end;

    // Last byte of the element group: header, block, checksum. Each byte lasts four pairs, so the
    // registered compare is ready before the last pair
    assign w_idx_last = (reg_el[LPARA_EL_HEAD] & (~w_bt | (reg_idx == LPARA_LAST_HEAD[5:0])))
                      | (reg_el[LPARA_EL_PAY] & (reg_idx == LPARA_LAST_BYTE[5:0]))
                      | (reg_el[LPARA_EL_CBY] & (reg_idx == LPARA_LAST_CRC[5:0]));

    // Element that follows the running one. After a data element a checksum may follow
    always_comb begin : p_com_el
      w_el_nxt = '0;
      w_el_nxt[LPARA_EL_HEAD] = reg_el[LPARA_EL_HEAD] & ~reg_idx_last;
      w_el_nxt[LPARA_EL_TURN] = reg_el[LPARA_EL_HEAD] & reg_idx_last;
      w_el_nxt[LPARA_EL_PRE]  = reg_el[LPARA_EL_PAY] & ~w_bt & ~w_to_crc;
      w_el_nxt[LPARA_EL_PAY]  = (reg_el[LPARA_EL_TURN] & ~w_bt) | (reg_el[LPARA_EL_PRE] & ~w_to_crc)
                              | (reg_el[LPARA_EL_PAY] & w_bt & ~reg_idx_last)
                              | (reg_el[LPARA_EL_CTLB] & ~reg_term & ~reg_dly);
      w_el_nxt[LPARA_EL_CTLA] = (reg_el[LPARA_EL_TURN] & w_bt)
                              | (reg_el[LPARA_EL_PAY] & w_bt & reg_idx_last & ~reg_last)
                              | (reg_el[LPARA_EL_CTLB] & ~reg_term & reg_dly);
      w_el_nxt[LPARA_EL_CTLB] = reg_el[LPARA_EL_CTLA] & ~w_zero_crc;
      w_el_nxt[LPARA_EL_TOK]  = (reg_el[LPARA_EL_PRE] | (reg_el[LPARA_EL_PAY] & ~w_bt)) & w_to_crc;
      w_el_nxt[LPARA_EL_CR5]  = reg_el[LPARA_EL_TOK];
      w_el_nxt[LPARA_EL_CBC]  = (reg_el[LPARA_EL_CTLA] & w_zero_crc) | (reg_el[LPARA_EL_CTLB] & reg_term)
                              | (reg_el[LPARA_EL_PAY] & w_bt & reg_idx_last & reg_last);
      w_el_nxt[LPARA_EL_CBY]  = reg_el[LPARA_EL_CBC] | (reg_el[LPARA_EL_CBY] & ~reg_idx_last);
      w_el_nxt[LPARA_EL_VFY]  = reg_el[LPARA_EL_CBY] & reg_idx_last;
    end

    // Pairs of the next element. The first pair of a checksum block was taken as a control byte
    // when an old header has no data, and the DDR token has no preamble after an early end
    always_comb begin : p_com_num
      w_num_nxt = LPARA_PAIR_BYTE[3:0];
      casez ({w_one_pair, w_el_nxt[LPARA_EL_PAY] & ~w_bt,
              w_el_nxt[LPARA_EL_CTLB] | w_el_nxt[LPARA_EL_CR5] | (reg_el[LPARA_EL_CTLA] & w_zero_crc)
              | (w_el_nxt[LPARA_EL_TOK] & reg_el[LPARA_EL_PAY]), w_el_nxt[LPARA_EL_TOK]})
        4'b1???: w_num_nxt = LPARA_PAIR_ONE[3:0];
        4'b01??: w_num_nxt = LPARA_PAIR_PAY[3:0];
        4'b001?: w_num_nxt = LPARA_PAIR_REST[3:0];
        4'b0001: w_num_nxt = LPARA_PAIR_TOK[3:0];
        default: w_num_nxt = LPARA_PAIR_BYTE[3:0];
      endcase
    end

    // Next elements of one pair
    assign w_one_pair = (w_el_nxt[LPARA_EL_TURN] & ~w_bt) | w_el_nxt[LPARA_EL_PRE]
                      | w_el_nxt[LPARA_EL_CTLA];

    // Element registers; reg_end is 1 in the last pair of the element
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_el
      if (!i_rst_n_scl) begin
        reg_el    <= LPARA_EL_NUM'(1);
        reg_num   <= 4'h0;
        reg_end   <= 1'b0;
        reg_start <= 1'b0;
      end else begin
        reg_start <= w_go & w_end;
        case ({w_first, w_end})
          2'b10, 2'b11: begin
            reg_el  <= LPARA_EL_NUM'(1);
            reg_num <= (w_bt ? LPARA_PAIR_BYTE[3:0] : LPARA_PAIR_CMD[3:0]) - 4'h1;
            reg_end <= 1'b0;
          end
          2'b01: begin
            reg_el  <= w_el_nxt;
            reg_num <= w_num_nxt;
            reg_end <= w_one_pair;
          end
          default: begin
            reg_el  <= reg_el;
            reg_num <= reg_num - {3'h0, w_run};
            reg_end <= (reg_num == LPARA_PAIR_TOK[3:0]);
          end
        endcase
      end
    end

    // Byte index; only the byte groups of HDR-BT count
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_idx
      if (!i_rst_n_scl) begin
        reg_idx      <= 6'h0;
        reg_idx_last <= 1'b0;
      end else begin
        reg_idx_last <= w_idx_last;
        case ({w_first, w_end & reg_idx_last,
               w_end & w_bt & (reg_el[LPARA_EL_HEAD] | reg_el[LPARA_EL_PAY] | reg_el[LPARA_EL_CBY])})
          3'b000:  reg_idx <= reg_idx;
          3'b001:  reg_idx <= reg_idx + 6'h1;
          default: reg_idx <= 6'h0;
        endcase
      end
    end

    // --------------------------------------------------------------------------------------------
    // Pair sampler
    // --------------------------------------------------------------------------------------------
    // First bit of a pair
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_rise
      if (!i_rst_n_scl)
        reg_rise <= 1'b1;
      else
        reg_rise <= i_hdr_sda_in;
    end

    // Pair and word at the falling edge
    assign w_pair    = {reg_rise, i_hdr_sda_in};
    assign w_rx      = {reg_rx, w_pair};
    assign w_rx_byte = f_rev(w_rx[7:0]);

    // Running parity of the first and of the second bits; the header bytes count as one word
    assign w_par      = reg_par ^ w_pair;

    // Parity of a data word and of a control byte. The injected error is only here and in the
    // checksum compare, because a header with an error is refused without a report
    assign w_par_word = ((w_par ^ {1'b0, i_inj_hdr}) == 2'b01);
    assign w_par_ctl  = ^{w_par, i_inj_hdr};

    // Shift register and parity registers; the DDR preamble of the header is not covered
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_rx
      if (!i_rst_n_scl) begin
        reg_rx     <= 16'h0;
        reg_par    <= 2'b00;
        reg_pre_ok <= 1'b0;
      end else begin
        reg_rx     <= w_mode_on ? w_rx[15:0] : reg_rx;
        case ({w_first, w_end & ~(reg_el[LPARA_EL_HEAD] & ~reg_idx_last)})
          2'b00:   reg_par <= w_par;
          2'b01:   reg_par <= 2'b00;
          default: reg_par <= w_bt ? w_pair : 2'b00;
        endcase
        reg_pre_ok <= w_first ? (w_pair == 2'b01) : reg_pre_ok;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Header check
    // --------------------------------------------------------------------------------------------
    // Address and direction, complete in the period before the last header pair. For HDR-DDR the
    // last address bit is the rising-edge sample of that period
    assign o_hdr_addr = w_bt ? reg_q[7:1] : {reg_rx[5:0], reg_rise};
    assign o_hdr_rnw  = w_bt ? reg_q[0] : reg_rx[13];

    // Direction in the period of the last header pair
    assign w_hd_rnw   = w_bt ? reg_q[0] : reg_rx[15];

    // DDR: preamble and parity. BT: parity, direction in both places, no SCL by the target
    assign w_head_end = w_end & reg_el[LPARA_EL_HEAD] & reg_idx_last;
    assign w_head_ok  = w_bt ? ((w_par == 2'b10) & (w_rx_byte[0] == w_hd_rnw)
                                & ~w_rx_byte[2] & ~w_rx_byte[5])
                             : (reg_pre_ok & (w_par == 2'b01));

    // The end of the mode and a restart are handled where the decision is used: the SDR engine
    // stops
    // the pop at the end of the mode, and the start point is loaded again at a restart.
    // A read needs an armed message with a byte at the crossing. The length is stable long before a
    // byte is there, so its compare is registered
    assign w_can_answer = ~w_hd_rnw | (i_hdr_rd_ok & ~i_hdr_tx_empty & reg_len_ok);
    assign w_accept     = w_head_end & w_head_ok & i_hdr_match & w_can_answer;

    // Fields of the accepted header
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_head
      if (!i_rst_n_scl) begin
        reg_rnw     <= 1'b0;
        reg_crc32   <= 1'b0;
        reg_old_frm <= 1'b0;
        reg_dly_off <= 1'b0;
        reg_len_ok  <= 1'b0;
      end else begin
        reg_len_ok  <= (i_hdr_tx_len != 16'h0);
        reg_rnw     <= w_head_end ? w_hd_rnw : reg_rnw;
        reg_crc32   <= w_head_end ? (w_bt & w_rx_byte[1]) : reg_crc32;
        reg_old_frm <= w_head_end ? (w_bt & ~w_rx_byte[4]) : reg_old_frm;
        reg_dly_off <= (w_end & reg_el[LPARA_EL_TURN]) ? w_rx_byte[2] : reg_dly_off;
      end
    end

    // --------------------------------------------------------------------------------------------
    // Data end and errors
    // --------------------------------------------------------------------------------------------
    // An old header without data is followed by the checksum block at once
    assign w_zero_crc = ~reg_rnw & reg_fresh & reg_old_frm & (w_pair == 2'b00);

    // A DDR preamble of 10 ends the data early; a checksum follows only when it is agreed
    assign w_early_stop = reg_el[LPARA_EL_PRE] & (w_pair == 2'b10) & ~i_cfg_end_crc;
    assign w_rd_stop    = reg_el[LPARA_EL_PRE] & ~w_pair[0] & ~i_cfg_end_crc;

    // Wrong framing or parity while data is received
    assign w_bad = (reg_el[LPARA_EL_PRE] & (w_pair == 2'b00))
                 | (reg_el[LPARA_EL_PAY] & ~w_bt & ~w_par_word)
                 | (reg_el[LPARA_EL_CTLA] & ~w_pair[1] & ~w_zero_crc)
                 | (reg_el[LPARA_EL_CTLB] & ~w_par_ctl);

    // The checksum is next in a write
    assign w_wr_crc = (reg_el[LPARA_EL_PRE] & ((w_pair == 2'b01) | ((w_pair == 2'b10) & i_cfg_end_crc)))
                    | (reg_el[LPARA_EL_PAY] & w_bt & reg_idx_last & reg_last)
                    | (reg_el[LPARA_EL_CTLA] & w_zero_crc)
                    | (reg_el[LPARA_EL_CTLB] & reg_term);

    // The checksum is next in a read
    assign w_rd_crc = (reg_el[LPARA_EL_PRE] & ~w_pair[0] & i_cfg_end_crc)
                    | (reg_el[LPARA_EL_PAY] & (w_bt ? (reg_idx_last & reg_last) : ~w_word_av))
                    | (reg_el[LPARA_EL_CTLB] & reg_term);

    // The checksum is next
    assign w_to_crc = reg_rnw ? w_rd_crc : w_wr_crc;

    // --------------------------------------------------------------------------------------------
    // State machine
    // --------------------------------------------------------------------------------------------
    // State register
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_fsm_thdr
      if (!i_rst_n_scl)
        reg_fsm_thdr_current_state <= ENUM_ST_THDR_IDLE;
      else if (!w_mode_on)
        reg_fsm_thdr_current_state <= ENUM_ST_THDR_IDLE;
      else if (w_first)
        reg_fsm_thdr_current_state <= ENUM_ST_THDR_HEAD;
      else
        reg_fsm_thdr_current_state <= w_fsm_thdr_nxt_state;
    end

    // Next state; the end of the mode and a restart are handled at the state register
    always_comb begin : p_com_fsm_thdr
      w_fsm_thdr_nxt_state = reg_fsm_thdr_current_state;
      case (reg_fsm_thdr_current_state)
        ENUM_ST_THDR_HEAD: begin
          if (w_head_end)
            w_fsm_thdr_nxt_state = w_accept ? ENUM_ST_THDR_TURN : ENUM_ST_THDR_SKIP;
        end
        ENUM_ST_THDR_TURN: begin
          if (w_end)
            w_fsm_thdr_nxt_state = reg_rnw ? ENUM_ST_THDR_RD : ENUM_ST_THDR_WR;
        end
        ENUM_ST_THDR_WR: begin
          casez ({w_end, w_bad | w_early_stop, w_wr_crc})
            3'b11?:  w_fsm_thdr_nxt_state = ENUM_ST_THDR_SKIP;
            3'b101:  w_fsm_thdr_nxt_state = ENUM_ST_THDR_CRC;
            default: w_fsm_thdr_nxt_state = ENUM_ST_THDR_WR;
          endcase
        end
        ENUM_ST_THDR_RD: begin
          case ({w_end & w_rd_stop, w_end & w_rd_crc})
            2'b10, 2'b11: w_fsm_thdr_nxt_state = ENUM_ST_THDR_SKIP;
            2'b01:        w_fsm_thdr_nxt_state = ENUM_ST_THDR_CRC;
            default:      w_fsm_thdr_nxt_state = ENUM_ST_THDR_RD;
          endcase
        end
        ENUM_ST_THDR_CRC: begin
          if (w_end & (reg_el[LPARA_EL_CR5] | reg_el[LPARA_EL_VFY]))
            w_fsm_thdr_nxt_state = ENUM_ST_THDR_SKIP;
        end
        default: w_fsm_thdr_nxt_state = reg_fsm_thdr_current_state;
      endcase
    end

    // --------------------------------------------------------------------------------------------
    // Block registers
    // --------------------------------------------------------------------------------------------
    // A block is delayed while no byte is ready, if the controller allows it
    assign w_dly = w_pair[0] & w_none & ~reg_dly_off & ~reg_dly_max;

    // Compares of the counters. Each is used at least two periods after its counter has changed.
    // The code of the last block is its number of byte pairs minus 1
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_cmp
      if (!i_rst_n_scl) begin
        reg_dly_max    <= 1'b0;
        reg_rem_last   <= 1'b0;
        reg_rem_code   <= 4'h0;
        reg_nxt_in_blk <= 1'b0;
      end else begin
        reg_dly_max    <= (reg_dly_cnt == LPARA_MAX_DELAY[9:0]);
        reg_rem_last   <= (reg_rem <= LPARA_BLOCK[15:0]);
        reg_rem_code   <= reg_rem[4:1] - 4'h1;
        reg_nxt_in_blk <= ((reg_idx + 6'h1) < reg_blk_num);
      end
    end

    // Block fields: sent ones are fixed after the first pair of the control byte, received ones
    // after its last pair
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_blk
      if (!i_rst_n_scl) begin
        reg_fresh   <= 1'b0;
        reg_term    <= 1'b0;
        reg_last    <= 1'b0;
        reg_dly     <= 1'b0;
        reg_dly_cnt <= 10'h0;
        reg_blk_num <= 6'h0;
      end else begin
        case ({w_end & reg_el[LPARA_EL_CTLA], w_end & reg_el[LPARA_EL_CTLB],
               w_end & reg_el[LPARA_EL_TURN]})
          3'b100: begin
            reg_fresh   <= 1'b0;
            reg_term    <= ~w_pair[0] & ~w_zero_crc;
            reg_last    <= reg_rem_last;
            reg_dly     <= reg_rnw & w_dly;
            reg_dly_cnt <= w_dly ? (reg_dly_cnt + 10'h1) : 10'h0;
            reg_blk_num <= reg_rem_last ? reg_rem[5:0] : LPARA_BLOCK[5:0];
          end
          3'b010: begin
            reg_last    <= reg_rnw ? reg_last : w_rx_byte[2];
            reg_blk_num <= reg_rnw ? reg_blk_num
                         : (w_rx_byte[2] ? ({1'b0, w_rx_byte[7:4], 1'b0} + 6'h2)
                                         : LPARA_BLOCK[5:0]);
          end
          3'b001: begin
            reg_fresh   <= 1'b1;
            reg_term    <= 1'b0;
            reg_dly     <= 1'b0;
            reg_dly_cnt <= 10'h0;
          end
          default: reg_fresh <= reg_fresh;
        endcase
      end
    end

    // Valid byte of a block; the rest of a short last block is padding. A block has at least one
    // byte pair, so its first byte is always valid
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_in_blk
      if (!i_rst_n_scl)
        reg_in_blk <= 1'b0;
      else
        reg_in_blk <= w_end ? (reg_nxt_in_blk | ~reg_el[LPARA_EL_PAY]) : reg_in_blk;
    end

    // Bytes left after one more byte
    assign w_rem_dec = reg_rem - 16'h1;

    // Bytes left to send, used by HDR-BT
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_rem
      if (!i_rst_n_scl)
        reg_rem <= 16'h0;
      else if (w_accept)
        reg_rem <= i_hdr_tx_len;
      else
        reg_rem <= (w_bt_step & w_blk_byte) ? w_rem_dec : reg_rem;
    end

    // --------------------------------------------------------------------------------------------
    // Transmit bytes
    // --------------------------------------------------------------------------------------------
    // Accepted read, from its turnaround to the end of its data; the flag of the states TURN and RD
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_rd_run
      if (!i_rst_n_scl)
        reg_rd_run <= 1'b0;
      else
        reg_rd_run <= w_go & (w_head_end ? (w_accept & w_hd_rnw)
                                         : (reg_rd_run & ~(w_end & (w_rd_stop | w_rd_crc))));
    end

    // Next payload is loaded at this edge: HDR-BT byte
    assign w_bt_step  = reg_rd_run & w_end & w_bt & ((reg_el[LPARA_EL_PAY] & ~reg_idx_last)
                                                   | (reg_el[LPARA_EL_CTLB] & ~reg_term & ~reg_dly));

    // Any payload
    assign w_pay_load = w_bt_step | (reg_rd_run & w_end & ~w_bt & (reg_el[LPARA_EL_TURN]
                                                      | (reg_el[LPARA_EL_PRE] & w_pair[0])));

    // The next HDR-BT byte is a valid byte of the block
    assign w_blk_byte = reg_nxt_in_blk | reg_el[LPARA_EL_CTLB];

    // A block byte leaves the buffer at this edge
    assign w_pay_step = reg_end & w_bt & reg_el[LPARA_EL_PAY] & ~reg_idx_last;

    // Bytes are taken early into a two-byte buffer, up to the last mark: while there is room, or
    // while a byte leaves
    assign w_fetch      = reg_rd_run & ~reg_mark & (~reg_buf_num[1] | w_pay_step);
    assign w_take       = w_fetch & ~i_hdr_tx_empty;
    assign o_hdr_tx_pop = w_take | (w_accept & w_hd_rnw);

    // Buffer with the byte of this edge behind the stored ones. It is empty before a header is
    // accepted
    always_comb begin : p_com_buf
      w_buf = {i_hdr_tx_byte[7:0], reg_buf};
      case (reg_buf_num)
        2'b00:   w_buf = {16'h0, i_hdr_tx_byte[7:0]};
        2'b01:   w_buf = {8'h0, i_hdr_tx_byte[7:0], reg_buf[7:0]};
        default: w_buf = {i_hdr_tx_byte[7:0], reg_buf};
      endcase
    end

    // Bytes there, and the last byte of the message is among them
    assign w_buf_num = reg_buf_num + {1'b0, o_hdr_tx_pop};
    assign w_mark    = reg_mark | (o_hdr_tx_pop & i_hdr_tx_byte[8]);

    // No byte, or no complete word, at this edge; the byte that comes with an accepted header is
    // not
    // used at that edge
    assign w_none    = (reg_buf_num == 2'b00) & ~w_take;
    assign w_word_av = reg_buf_num[1] | (reg_buf_num[0] & (w_take | reg_mark))
                     | (~reg_buf_num[0] & w_take & i_hdr_tx_byte[8]);

    // Bytes of the next payload; a missing one is sent as 0
    assign w_byte0 = (reg_buf_num != 2'b00) ? reg_buf[7:0] : (i_hdr_tx_byte[7:0] & {LPARA_BYTE_W{w_take}});
    assign w_byte1 = reg_buf_num[1] ? reg_buf[15:8]
                                    : (i_hdr_tx_byte[7:0] & {LPARA_BYTE_W{reg_buf_num[0] & w_take}});

    // Buffer registers: a word takes everything, a block byte takes one
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_buf
      if (!i_rst_n_scl) begin
        reg_buf     <= 16'h0;
        reg_buf_num <= 2'b00;
        reg_mark    <= 1'b0;
      end else begin
        reg_mark <= w_mark & ~w_first;
        reg_buf  <= (w_bt_step & w_blk_byte) ? w_buf[23:8] : w_buf[15:0];
        casez ({w_first | reg_el[LPARA_EL_HEAD], w_pay_load & ~w_bt, w_bt_step & w_blk_byte & ~w_none})
          3'b1??:  reg_buf_num <= {1'b0, ~w_first & o_hdr_tx_pop};
          3'b01?:  reg_buf_num <= 2'b00;
          3'b001:  reg_buf_num <= w_buf_num - 2'h1;
          default: reg_buf_num <= w_buf_num;
        endcase
      end
    end

    // Underflow: inside a word or block the checksum is made wrong; between words the read ends
    assign w_unf_mid = (w_bt_step & w_blk_byte & w_none) | (w_pay_load & ~w_bt & ~w_word_av);
    assign w_unf_end = reg_rd_run & w_end & ~w_bt & reg_el[LPARA_EL_PAY] & ~w_word_av & ~w_mark;

    // --------------------------------------------------------------------------------------------
    // Output former
    // --------------------------------------------------------------------------------------------
    // Bits 7 to 2 of the control byte of a block that is sent; a terminated block has no last mark
    always_comb begin : p_com_ctl_tx
      w_ctl_tx = 6'h02;
      casez ({~w_pair[0], w_dly, reg_rem_last})
        3'b1??:  w_ctl_tx = 6'h02;
        3'b01?:  w_ctl_tx = 6'h04;
        3'b001:  w_ctl_tx = {reg_rem_code, ^reg_rem_code, 1'b1};
        default: w_ctl_tx = 6'h02;
      endcase
    end

    // Control byte of the checksum block, sent or expected
    assign w_cbc = {1'b0, reg_term, reg_crc32, 1'b0, 1'b1 ^ reg_term ^ reg_crc32, 3'b000};

    // Checksum to send; a wrong one tells the controller about missing data
    assign w_crc_out = reg_inv ? ~reg_crc : reg_crc;

    // Byte select: the first checksum byte follows the control byte
    assign w_crc_sel = reg_idx[1:0] + {1'b0, reg_rnw & reg_el[LPARA_EL_CBY]};

    // Checksum byte that is sent next, or that is expected now. The checksum and the index are
    // stable
    // from the second pair of the element before, so the byte is registered
    always_comb begin : p_com_crc_byte
      w_crc_byte = w_crc_out[7:0];
      case (w_crc_sel)
        2'd1:             w_crc_byte = w_crc_out[15:8];
        LPARA_IDX_2[1:0]: w_crc_byte = reg_crc32 ? w_crc_out[23:16] : 8'h0;
        LPARA_IDX_3[1:0]: w_crc_byte = reg_crc32 ? w_crc_out[31:24] : 8'h0;
        default:          w_crc_byte = w_crc_out[7:0];
      endcase
    end

    // Registered checksum byte
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_crc_byte
      if (!i_rst_n_scl)
        reg_crc_byte <= 8'h0;
      else
        reg_crc_byte <= w_crc_byte;
    end

    // Payload; the parity of a DDR word is added one period later
    assign w_val_pay = w_bt ? {f_rev(w_byte0) & {LPARA_BYTE_W{w_blk_byte}}, 10'h0} : {w_byte0, w_byte1, 2'b00};

    // Value of the next element, first bit on the bus at the top. 0 where only an answer is given.
    // The last bit of the HDR-BT turnaround prepares the 1 that starts the first control byte of a
    // read, so that the value is stable before the enable (REQ-IF-004).
    assign w_val = ({7'h0, w_hd_rnw, 10'h0} & {LPARA_SH_W{reg_el[LPARA_EL_HEAD] & reg_idx_last}})
                 | (w_val_pay & {LPARA_SH_W{w_el_nxt[LPARA_EL_PAY]}})
                 | ({w_el_nxt[LPARA_EL_PRE] | w_el_nxt[LPARA_EL_CTLA], 17'h0})
                 | ({f_rev({2'b00, w_ctl_tx}), 10'h0} & {LPARA_SH_W{w_el_nxt[LPARA_EL_CTLB]}})
                 | ({4'hC, 14'h0} & {LPARA_SH_W{w_el_nxt[LPARA_EL_TOK] & reg_el[LPARA_EL_PRE]}})
                 | ({2'b01, 4'hC, 12'h0} & {LPARA_SH_W{w_el_nxt[LPARA_EL_TOK] & reg_el[LPARA_EL_PAY]}})
                 | ({w_crc_out[4:0], 1'b1, 12'h0} & {LPARA_SH_W{reg_el[LPARA_EL_TOK]}})
                 | ({f_rev(w_cbc), 10'h0} & {LPARA_SH_W{w_el_nxt[LPARA_EL_CBC]}})
                 | ({f_rev(reg_crc_byte), 10'h0} & {LPARA_SH_W{w_el_nxt[LPARA_EL_CBY]}})
                 | ({reg_rnw, 17'h0} & {LPARA_SH_W{w_el_nxt[LPARA_EL_VFY]}});

    // Enable of the first two pairs of the next element; the other pairs repeat the last one.
    // 10 = park high, then release; 01 = pull low while SCL is high. After an early end the target
    // takes SDA over in the high half of the second pair
    always_comb begin : p_com_oe
      w_oe_load = {reg_rnw, reg_rnw, reg_rnw, reg_rnw};
      casez ({reg_el[LPARA_EL_HEAD], w_el_nxt[LPARA_EL_PRE] | w_el_nxt[LPARA_EL_CTLA],
              w_el_nxt[LPARA_EL_VFY], reg_el[LPARA_EL_PRE] & ~w_pair[0]})
        4'b1???: w_oe_load = {1'b0, w_accept, 2'b00};
        4'b01??: w_oe_load = {reg_rnw, 3'b000};
        4'b001?: w_oe_load = {reg_rnw, ~reg_rnw & ~reg_err_crc & ~reg_err_par & ~w_set_crc, 2'b00};
        4'b0001: w_oe_load = {3'b000, reg_rnw & i_cfg_end_crc};
        default: w_oe_load = {reg_rnw, reg_rnw, reg_rnw, reg_rnw};
      endcase
    end

    // Next pair: the shifted one, or the first one of the next element. Nothing is driven outside
    // an accepted message
    assign w_drive = w_go & w_run
                   & ~(w_end & (reg_el[LPARA_EL_CR5] | reg_el[LPARA_EL_VFY]
                                | (w_st_wr & (w_bad | w_early_stop))));

    // Parity of a DDR word, inserted in the first period of the payload
    assign w_par_ins = reg_start & reg_el[LPARA_EL_PAY] & ~w_bt;
    assign w_shift   = {reg_sh[15:2],
                        w_par_ins ? {^(reg_sh[17:2] & LPARA_ODD_BITS[15:0]),
                                     ~^(reg_sh[17:2] & LPARA_EVEN_BITS[15:0])} : reg_sh[1:0], 2'b00};

    // Value and enable of the next pair
    assign w_sh_nxt   = w_end ? w_val : w_shift;
    assign w_oe_shift = {reg_oe[1:0], reg_oe[0], reg_oe[0]};
    assign w_oe_nxt   = w_drive ? (w_end ? w_oe_load : w_oe_shift) : 4'h0;

    // Output shift registers
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_sh
      if (!i_rst_n_scl) begin
        reg_sh <= 18'h0;
        reg_oe <= 3'h0;
      end else begin
        reg_sh <= w_sh_nxt;
        reg_oe <= w_oe_nxt[2:0];
      end
    end

    // Wanted line levels: after the next falling edge, and after the next rising edge
    assign o_hdr_sda_pair = {w_sh_nxt[17], reg_sh[16]};
    assign o_hdr_oe       = {w_oe_nxt[3], reg_oe[2] & i_hdr_active};

    // --------------------------------------------------------------------------------------------
    // Checksum unit
    // --------------------------------------------------------------------------------------------
    assign w_poly = reg_crc32 ? LPARA_CRC32_POLY : LPARA_CRC16_POLY;

    // Covered pairs: DDR without preamble and parity, BT without padding and delay bytes
    assign w_crc_en = w_run & ((reg_el[LPARA_EL_HEAD] & ~w_bt & ~reg_end)
                               | (reg_el[LPARA_EL_PAY] & (w_bt ? reg_in_blk : ~reg_end))
                               | (reg_el[LPARA_EL_CTLB] & ~reg_dly));

    // The checksum runs one period behind the line; every use is at least two periods after the
    // last
    // covered pair. Sent bits come from the shift register, received ones from the line
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_crc_pair
      if (!i_rst_n_scl) begin
        reg_crc_pair <= 2'b00;
        reg_crc_en   <= 1'b0;
      end else begin
        reg_crc_pair <= w_st_rd ? reg_sh[17:16] : w_pair;
        reg_crc_en   <= w_crc_en & ~w_first;
      end
    end

    // The first pair of a control byte is added when it is clear that the block is not delayed
    assign w_crc_ctl  = reg_start & reg_el[LPARA_EL_CTLB] & ~reg_dly;
    assign w_crc_pair = w_crc_ctl ? {1'b1, ~reg_term} : reg_crc_pair;

    // Next checksum over one pair
    assign w_crc_nxt = w_bt ? f_crcbt(f_crcbt(reg_crc, w_crc_pair[1], w_poly), w_crc_pair[0], w_poly)
                            : {27'h0, f_crc5(f_crc5(reg_crc[4:0], w_crc_pair[1]), w_crc_pair[0])};

    // Checksum register; HDR-BT knows the size only at the end of the header
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_crc
      if (!i_rst_n_scl) begin
        reg_crc <= 32'h0;
      end else begin
        case ({w_first, w_bt & w_head_end, reg_crc_en | w_crc_ctl})
          3'b100, 3'b101: reg_crc <= LPARA_CRC5_INIT;
          3'b010, 3'b011: reg_crc <= w_rx_byte[1] ? LPARA_CRC32_INIT : LPARA_CRC16_INIT;
          3'b001:         reg_crc <= w_crc_nxt;
          default:        reg_crc <= reg_crc;
        endcase
      end
    end

    // Checksum result: compared in a write, answered by the controller in an HDR-BT read
    assign w_set_crc = w_end & w_go
                     & ((reg_el[LPARA_EL_CR5] & ~reg_rnw & ((w_rx[5:1] ^ {4'h0, i_inj_hdr}) != reg_crc[4:0]))
                      | (reg_el[LPARA_EL_CBY] & ~reg_rnw & ((w_rx_byte ^ {7'h0, i_inj_hdr}) != reg_crc_byte))
                      | (reg_el[LPARA_EL_VFY] & reg_rnw & w_rx[6]));

    // Wrong parity or framing of received data
    assign w_set_par = w_end & w_go & ~reg_rnw
                     & ((w_st_wr & w_bad)
                      | (reg_el[LPARA_EL_TOK] & (w_rx[3:0] != 4'hC))
                      | (reg_el[LPARA_EL_CBC] & (w_rx_byte[7:2] != w_cbc[7:2])));

    // Status of the message; the error level holds until the next header. An underflow is
    // registered
    // first; its flags are used three or more SCL periods later
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_err
      if (!i_rst_n_scl) begin
        reg_err_crc   <= 1'b0;
        reg_err_par   <= 1'b0;
        reg_early     <= 1'b0;
        reg_mid_set   <= 1'b0;
        reg_end_set   <= 1'b0;
        reg_unf       <= 1'b0;
        reg_inv       <= 1'b0;
        reg_err_level <= 1'b0;
      end else begin
        reg_err_crc   <= (reg_err_crc | w_set_crc) & ~w_first;
        reg_err_par   <= (reg_err_par | w_set_par) & ~w_first;
        reg_early     <= (reg_early | (reg_rnw & w_end_ctrl)) & ~w_first;
        reg_mid_set   <= w_unf_mid & ~w_first;
        reg_end_set   <= w_unf_end & ~w_first;
        reg_unf       <= (reg_unf | reg_mid_set | reg_end_set) & ~w_first;
        reg_inv       <= (reg_inv | reg_mid_set) & ~w_first;
        reg_err_level <= (reg_err_level | w_set_crc | w_set_par) & ~w_first;
      end
    end

    // The controller ended a read
    assign w_end_ctrl = reg_rd_run & w_end & w_go & ~w_pair[0]
                      & (reg_el[LPARA_EL_PRE] | reg_el[LPARA_EL_CTLA]);

    // --------------------------------------------------------------------------------------------
    // Bytes to the crossing
    // --------------------------------------------------------------------------------------------
    // Data of a good word or a valid block byte
    assign w_push_data = w_go & w_end & w_st_wr & reg_el[LPARA_EL_PAY] & (w_bt ? reg_in_blk : w_par_word);

    // One end entry for each accepted message; after an HDR-BT write it follows the checksum
    assign w_push_end = w_go & w_end & ((w_st_wr & (w_bad | w_early_stop)) | (w_st_rd & w_rd_stop)
                                        | reg_el[LPARA_EL_CR5] | reg_el[LPARA_EL_VFY]);

    // Status byte of the end entry; the flags change with the edge that makes the entry
    assign w_sts = {reg_rnw, 3'b000, reg_early, reg_unf, reg_err_par, reg_err_crc};

    // Bytes of the queue. They are loaded before it is known if they count, because the queue is
    // empty at the end of a header word and of a payload; the number of bytes decides
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_q
      if (!i_rst_n_scl) begin
        reg_q <= 40'h0;
      end else begin
        casez ({w_end & reg_el[LPARA_EL_HEAD], w_end & w_st_wr & reg_el[LPARA_EL_PAY], w_bt, reg_idx_last})
          4'b1?0?: reg_q <= {24'h0, reg_rx[15:8], reg_rx[7:1], reg_rx[15]};
          4'b1?10: reg_q <= {w_rx_byte, reg_q[39:8]};
          4'b1?11: reg_q <= reg_q;
          4'b010?: reg_q <= {24'h0, w_rx[9:2], w_rx[17:10]};
          4'b011?: reg_q <= {32'h0, w_rx_byte};
          default: reg_q <= (reg_q_num != 3'h0) ? {8'h0, reg_q[39:8]} : reg_q;
        endcase
      end
    end

    // Number of bytes that count, and their mark: header or data. One byte is sent for each SCL
    // period. The end entry has its own flag and takes the status byte from the flags
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_q_num
      if (!i_rst_n_scl) begin
        reg_q_num  <= 3'h0;
        reg_q_head <= 1'b0;
        reg_q_end  <= 1'b0;
      end else begin
        reg_q_end <= w_push_end;
        case ({w_go & w_accept, w_push_data})
          2'b10:   reg_q_num <= w_bt ? LPARA_LAST_HEAD[2:0] : LPARA_IDX_2[2:0];
          2'b01:   reg_q_num <= w_bt ? 3'h1 : LPARA_IDX_2[2:0];
          default: reg_q_num <= reg_q_num - {2'b00, reg_q_num != 3'h0};
        endcase
        reg_q_head <= w_end ? (reg_el[LPARA_EL_HEAD] | (reg_q_head & ~reg_el[LPARA_EL_PAY])) : reg_q_head;
      end
    end

    // A wrong or early end at a DDR preamble finds the second byte of the word before still here.
    // Only one SCL rising edge may follow, so that byte and the end of the message share one entry.
    // No other status flag can be set then: bit 10 tells a framing error from an early end.
    always_comb begin : p_com_entry
      o_hdr_rx_byte = {2'b00, reg_q_head, reg_q[7:0]};
      case ({reg_q_end, reg_q_num != 3'h0})
        2'b10:   o_hdr_rx_byte = {1'b0, LPARA_MARK_END[1:0], w_sts};
        2'b11:   o_hdr_rx_byte = {reg_err_par, LPARA_MARK_LAST[1:0], reg_q[7:0]};
        default: o_hdr_rx_byte = {2'b00, reg_q_head, reg_q[7:0]};
      endcase
    end

    // Entry strobe and the error level
    assign o_hdr_rx_push = (reg_q_num != 3'h0) | reg_q_end;
    assign o_hdr_crc_err = reg_err_level;
  end else begin : gen_no_hdr
    // Without HDR in the target the outputs are 0
    assign o_hdr_addr     = 7'h0;
    assign o_hdr_rnw      = 1'b0;
    assign o_hdr_tx_pop   = 1'b0;
    assign o_hdr_rx_push  = 1'b0;
    assign o_hdr_rx_byte  = 11'h0;
    assign o_hdr_crc_err  = 1'b0;
    assign o_hdr_sda_pair = 2'h0;
    assign o_hdr_oe       = 2'h0;
  end

endmodule
