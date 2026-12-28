/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Synchronous queue (M02) with a registered fill level and a prefetched output
 *                word. A word pushed into an empty queue is visible after 3 cycles. The level
 *                counts every stored word, so the two output words never exceed the depth.
 *                Option for the safety builds: each word is stored with a code over the word and
 *                its index, and is checked and corrected when it leaves the memory (SM-05). The
 *                second copy of the lockstep has no memory and uses the word of the first copy.
 */
`timescale 1ns/1ps

module m_i3c_fifo #(
  // Parameter Description: number of words of the queue.
  // Parameter values: 4 to 256, power of two; default is 16.
  // Parameter unit: word
  parameter logic [31:0] PARA_DEPTH = 32'd16,
  // Parameter Description: width of one word.
  // Parameter values: 8 to 64; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_WIDTH = 32'd32,
  // Parameter Description: storage type passed to the memory, 0 = flops, 1 = SRAM macro.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_MEM_TYPE = 32'd0,
  // Parameter Description: 1 hides the data words of a group until its head word is written.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_GROUP = 32'd0,
  // Parameter Description: 1 stores a code with each word and checks it at the read.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_ECC = 32'd0,
  // Parameter Description: 1 builds the second copy of the lockstep, without a memory.
  // Parameter values: 0 or 1, 1 only with PARA_ECC at 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_COPY = 32'd0,
  localparam logic [31:0] LPARA_AW     = $clog2(PARA_DEPTH),
  localparam logic [31:0] LPARA_LAST   = PARA_DEPTH - 32'd1,
  localparam logic [31:0] LPARA_PREV   = PARA_DEPTH - 32'd2,
  localparam logic [31:0] LPARA_ECC_DW = PARA_WIDTH + LPARA_AW + 32'd1,
  localparam logic [31:0] LPARA_CODE_W = (LPARA_ECC_DW > 32'd57) ? 32'd8 : 32'd7,
  localparam logic [31:0] LPARA_MEM_W  = (PARA_ECC != 32'd0) ? (PARA_WIDTH + LPARA_CODE_W) : PARA_WIDTH
) (
  // Clock and reset
  input  wire                   i_clk_core,
  input  wire                   i_rst_n_core,

  // Push port
  input  wire                   i_push,
  input  wire  [PARA_WIDTH-1:0] i_push_data,
  input  wire                   i_push_head,
  output logic                  o_full,
  output logic                  o_dat_full,

  // Pop port
  input  wire                   i_pop,
  output logic                  o_valid,
  output logic [PARA_WIDTH-1:0] o_pop_data,

  // Fill level and clear
  output logic [LPARA_AW:0]     o_level,
  input  wire                   i_clr,

  // Lockstep and code: word of the first copy, memory control {write, read, write address, read
  // address, code}, word as it leaves the memory, mark of a used word, inverted bits, and the
  // events {uncorrectable, corrected}
  input  wire  [71:0]           i_mem_word,
  output logic [25:0]           o_mem_ctl,
  output logic [71:0]           o_mem_word,
  output logic                  o_mem_use,
  input  wire  [1:0]            i_ecc_flip,
  output logic [1:0]            o_ecc_event
);

  logic [LPARA_AW:0]     reg_wr_ptr;
  logic [LPARA_AW:0]     reg_rd_ptr;
  logic [LPARA_AW:0]     reg_level;
  logic                  reg_full;
  logic                  reg_rd_busy;
  logic [1:0]            reg_vld;
  logic [PARA_WIDTH-1:0] reg_word0;
  logic [PARA_WIDTH-1:0] reg_word1;
  logic                  w_push_ok;
  logic                  w_dat_block;
  logic [LPARA_AW:0]     w_wr_ptr_nxt;
  logic [LPARA_AW:0]     w_wr_idx;
  logic [LPARA_MEM_W-1:0] w_wr_word;
  logic                  w_pop_ok;
  logic                  w_rd_en;
  logic                  w_mem_has;
  logic                  w_room;
  logic [LPARA_AW:0]     w_level_pop;
  logic [LPARA_AW:0]     w_level_keep;
  logic                  w_full_keep;
  logic [LPARA_AW:0]     w_rd_ptr_pop;
  logic [LPARA_AW:0]     w_rd_ptr_keep;
  logic [1:0]            w_vld_nxt;
  logic                  w_ld1;
  logic [PARA_WIDTH-1:0] w_rd_data;
  logic [PARA_WIDTH-1:0] w_word_pop;
  logic [PARA_WIDTH-1:0] w_word_keep;

  // Write control: a push at full is dropped, also when a pop comes in the same cycle
  assign w_push_ok = i_push & ~reg_full & ~w_dat_block & ~i_clr;
  assign w_pop_ok  = i_pop & reg_vld[0] & ~i_clr;

  // Prefetch: read ahead while the memory holds a word and an output word will be free
  assign w_mem_has = (reg_wr_ptr != reg_rd_ptr);
  assign w_room    = ~(reg_vld[1] | (reg_vld[0] & reg_rd_busy));
  assign w_rd_en   = w_mem_has & (w_room | w_pop_ok);

  // Pointers: the carry bit tells a full memory from an empty one
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_ptr
    if (!i_rst_n_core) begin
      reg_wr_ptr <= '0;
      reg_rd_ptr <= '0;
    end else if (i_clr) begin
      reg_wr_ptr <= '0;
      reg_rd_ptr <= '0;
    end else begin
      reg_wr_ptr <= w_wr_ptr_nxt;
      reg_rd_ptr <= w_pop_ok ? w_rd_ptr_pop : w_rd_ptr_keep;
    end
  end

  if (PARA_GROUP != 32'd0) begin : gen_group
    // Grouped writes: the slot at the write pointer stays free for the head word. Data words go
    // behind it and become visible when the head word is written, because only then the write
    // pointer moves.
    logic [LPARA_AW:0] reg_dat_ptr;
    logic [LPARA_AW:0] reg_hidden;
    logic [LPARA_AW:0] reg_vis;
    logic              reg_dat_full;
    logic              w_dat_full_nxt;

    // One slot must stay free for the head word: data stops one word before the queue is full
    always_comb begin : p_com_dat_full
      w_dat_full_nxt = reg_dat_full;
      case ({w_push_ok, w_pop_ok})
        2'b10:   w_dat_full_nxt = reg_dat_full | (reg_level == LPARA_PREV[LPARA_AW:0]);
        2'b01:   w_dat_full_nxt = reg_full;
        default: w_dat_full_nxt = reg_dat_full;
      endcase
    end

    // Data pointer, number of hidden words, visible level and the full flag for data
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_group
      if (!i_rst_n_core) begin
        reg_dat_ptr  <= {{LPARA_AW{1'b0}}, 1'b1};
        reg_hidden   <= '0;
        reg_vis      <= '0;
        reg_dat_full <= 1'b0;
      end else if (i_clr) begin
        reg_dat_ptr  <= {{LPARA_AW{1'b0}}, 1'b1};
        reg_hidden   <= '0;
        reg_vis      <= '0;
        reg_dat_full <= 1'b0;
      end else begin
        reg_dat_ptr  <= w_push_ok ? (reg_dat_ptr + 1'b1) : reg_dat_ptr;
        reg_hidden   <= w_push_ok ? (i_push_head ? '0 : (reg_hidden + 1'b1)) : reg_hidden;
        reg_vis      <= reg_level - reg_hidden;
        reg_dat_full <= w_dat_full_nxt;
      end
    end

    // Write slot, next write pointer, and the outputs of the group logic
    assign w_dat_block  = ~i_push_head & reg_dat_full;
    assign w_wr_idx     = i_push_head ? reg_wr_ptr : reg_dat_ptr;
    assign w_wr_ptr_nxt = (w_push_ok & i_push_head) ? reg_dat_ptr : reg_wr_ptr;
    assign o_dat_full   = reg_dat_full;
    assign o_level      = reg_vis;
  end else begin : gen_plain
    // Every word is visible at once
    assign w_dat_block  = 1'b0;
    assign w_wr_idx     = reg_wr_ptr;
    assign w_wr_ptr_nxt = w_push_ok ? (reg_wr_ptr + 1'b1) : reg_wr_ptr;
    assign o_dat_full   = reg_full;
    assign o_level      = reg_level;

    logic w_unused_head;

    // The head mark has no meaning here
    assign w_unused_head = &{1'b0, i_push_head};
  end

  // Level counter: up at a push, down at a pop, unchanged when both happen (DP-007). Both results
  // are ready before the late pop selects one of them (depth). A push never meets a full queue.
  assign w_level_pop  = w_push_ok ? reg_level : (reg_level - 1'b1);
  assign w_level_keep = w_push_ok ? (reg_level + 1'b1) : reg_level;
  assign w_full_keep  = w_push_ok ? (reg_level == LPARA_LAST[LPARA_AW:0]) : reg_full;

  // Read pointer and running read with and without a pop, for the same reason
  assign w_rd_ptr_pop  = w_mem_has ? (reg_rd_ptr + 1'b1) : reg_rd_ptr;
  assign w_rd_ptr_keep = (w_mem_has & w_room) ? (reg_rd_ptr + 1'b1) : reg_rd_ptr;

  // Level and full flag are registered
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_level
    if (!i_rst_n_core) begin
      reg_level <= '0;
      reg_full  <= 1'b0;
    end else if (i_clr) begin
      reg_level <= '0;
      reg_full  <= 1'b0;
    end else begin
      reg_level <= w_pop_ok ? w_level_pop : w_level_keep;
      reg_full  <= ~w_pop_ok & w_full_keep;
    end
  end

  // Output words: word 0 is the first word, word 1 is the reserve of a running read
  always_comb begin : p_com_out
    w_vld_nxt = reg_vld;
    w_ld1     = 1'b0;
    case ({reg_rd_busy, w_pop_ok})
      2'b10: begin
        w_vld_nxt = {reg_vld[0], 1'b1};
        w_ld1     = reg_vld[0];
      end
      2'b01: begin
        w_vld_nxt = {1'b0, reg_vld[1]};
      end
      2'b11: begin
        w_vld_nxt = {reg_vld[1], 1'b1};
        w_ld1     = reg_vld[1];
      end
      default: w_vld_nxt = reg_vld;
    endcase
  end

  // Valid flags and the flag of a running read
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_vld
    if (!i_rst_n_core) begin
      reg_vld     <= 2'b00;
      reg_rd_busy <= 1'b0;
    end else if (i_clr) begin
      reg_vld     <= 2'b00;
      reg_rd_busy <= 1'b0;
    end else begin
      reg_vld     <= w_vld_nxt;
      reg_rd_busy <= w_rd_en;
    end
  end

  // Next first word with and without a pop; the pop arrives late and only selects (depth)
  assign w_word_pop  = (reg_rd_busy & ~reg_vld[1]) ? w_rd_data : reg_word1;
  assign w_word_keep = (reg_rd_busy & ~reg_vld[0]) ? w_rd_data : reg_word0;

  // Output data: loaded from the memory, or moved up from the reserve at a pop
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_word
    if (!i_rst_n_core) begin
      reg_word0 <= '0;
      reg_word1 <= '0;
    end else begin
      reg_word0 <= w_pop_ok ? w_word_pop : w_word_keep;
      reg_word1 <= w_ld1 ? w_rd_data : reg_word1;
    end
  end

  // ---------------------------------------------------------------------------------------------
  // Storage of the words, with or without the code
  // ---------------------------------------------------------------------------------------------
  if (PARA_ECC != 32'd0) begin : gen_ecc
    logic [LPARA_CODE_W-1:0] w_wr_code;
    logic [LPARA_CODE_W-1:0] w_enc_syn;
    logic [PARA_WIDTH-1:0]   w_enc_word;
    logic                    w_enc_cor;
    logic                    w_enc_unc;
    logic [LPARA_CODE_W-1:0] w_dec_code;
    logic [LPARA_CODE_W-1:0] w_dec_syn;
    logic [LPARA_MEM_W-1:0]  w_mem_word;
    logic [LPARA_AW:0]       reg_rd_idx;
    logic [LPARA_CODE_W-1:0] reg_syn;
    logic                    w_unused_ecc;

    // Code of the pushed word and its index. The index holds the carry bit of the pointer, so a
    // word that was not written in this round is found too.
    m_i3c_sfty_ecc #(
      .PARA_DATA_W (LPARA_ECC_DW),
      .PARA_WORD_W (PARA_WIDTH),
      .PARA_CODE_W (LPARA_CODE_W)
    ) u_i3c_sfty_ecc_enc (
      .i_data ({w_wr_idx, i_push_data}),
      .i_code ({LPARA_CODE_W{1'b0}}),
      .o_code (w_wr_code),
      .o_syn  (w_enc_syn),
      .o_word (w_enc_word),
      .i_syn  ({LPARA_CODE_W{1'b0}}),
      .o_cor  (w_enc_cor),
      .o_unc  (w_enc_unc)
    );

    // Stored word
    assign w_wr_word = {w_wr_code, i_push_data};

    // Index of the word that leaves the memory
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_rd_idx
      if (!i_rst_n_core)
        reg_rd_idx <= '0;
      else
        reg_rd_idx <= w_rd_en ? reg_rd_ptr : reg_rd_idx;
    end

    if (PARA_COPY != 32'd0) begin : gen_copy
      // Second copy: the word comes from the memory of the first copy, with its inverted bits
      assign w_mem_word   = i_mem_word[LPARA_MEM_W-1:0];
      assign w_unused_ecc = &{1'b0, i_mem_word, i_ecc_flip, w_wr_word, w_enc_syn,
                              w_enc_word, w_enc_cor, w_enc_unc, w_dec_code};
    end else begin : gen_first
      logic [LPARA_MEM_W-1:0] w_mem_raw;

      m_i3c_mem #(
        .PARA_DEPTH    (PARA_DEPTH),
        .PARA_WIDTH    (LPARA_MEM_W),
        .PARA_MEM_TYPE (PARA_MEM_TYPE)
      ) u_i3c_mem (
        .i_clk_core (i_clk_core),
        .i_wr_en    (w_push_ok),
        .i_wr_addr  (w_wr_idx[LPARA_AW-1:0]),
        .i_wr_data  (w_wr_word),
        .i_rd_en    (w_rd_en),
        .i_rd_addr  (reg_rd_ptr[LPARA_AW-1:0]),
        .o_rd_data  (w_mem_raw)
      );

      // Test error: one or two inverted bits in front of the check
      assign w_mem_word   = {w_mem_raw[LPARA_MEM_W-1:2], w_mem_raw[1:0] ^ i_ecc_flip};
      assign w_unused_ecc = &{1'b0, i_mem_word, w_enc_syn, w_enc_word, w_enc_cor, w_enc_unc, w_dec_code};
    end

    // Check and correction in front of the output words
    m_i3c_sfty_ecc #(
      .PARA_DATA_W (LPARA_ECC_DW),
      .PARA_WORD_W (PARA_WIDTH),
      .PARA_CODE_W (LPARA_CODE_W)
    ) u_i3c_sfty_ecc_dec (
      .i_data ({reg_rd_idx, w_mem_word[PARA_WIDTH-1:0]}),
      .i_code (w_mem_word[LPARA_MEM_W-1:PARA_WIDTH]),
      .o_code (w_dec_code),
      .o_syn  (w_dec_syn),
      .o_word (w_rd_data),
      .i_syn  (reg_syn),
      .o_cor  (o_ecc_event[0]),
      .o_unc  (o_ecc_event[1])
    );

    // The syndrome counts only for a word that is used
    always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_syn
      if (!i_rst_n_core)
        reg_syn <= '0;
      else
        reg_syn <= w_dec_syn & {LPARA_CODE_W{reg_rd_busy}};
    end

    // Memory control for the compare; the code stands for the written word
    always_comb begin : p_com_mem_ctl
      o_mem_ctl                      = 26'h0;
      o_mem_ctl[25]                  = w_push_ok;
      o_mem_ctl[24]                  = w_rd_en;
      o_mem_ctl[16 +: LPARA_AW]      = w_wr_idx[LPARA_AW-1:0];
      o_mem_ctl[8 +: LPARA_AW]       = reg_rd_ptr[LPARA_AW-1:0];
      o_mem_ctl[0 +: LPARA_CODE_W]   = w_wr_code;
      o_mem_word                     = 72'h0;
      o_mem_word[0 +: LPARA_MEM_W]   = w_mem_word;
    end

    // A word of the memory is used in this cycle
    assign o_mem_use = reg_rd_busy;
  end else begin : gen_no_ecc
    logic w_unused_ecc;

    // Word without a code
    assign w_wr_word = i_push_data;

    m_i3c_mem #(
      .PARA_DEPTH    (PARA_DEPTH),
      .PARA_WIDTH    (LPARA_MEM_W),
      .PARA_MEM_TYPE (PARA_MEM_TYPE)
    ) u_i3c_mem (
      .i_clk_core (i_clk_core),
      .i_wr_en    (w_push_ok),
      .i_wr_addr  (w_wr_idx[LPARA_AW-1:0]),
      .i_wr_data  (w_wr_word),
      .i_rd_en    (w_rd_en),
      .i_rd_addr  (reg_rd_ptr[LPARA_AW-1:0]),
      .o_rd_data  (w_rd_data)
    );

    // The safety ports are not used
    assign o_mem_ctl    = 26'h0;
    assign o_mem_word   = 72'h0;
    assign o_mem_use    = 1'b0;
    assign o_ecc_event  = 2'b00;
    assign w_unused_ecc = &{1'b0, i_mem_word, i_ecc_flip, w_wr_idx[LPARA_AW]};
  end

  // Port outputs
  assign o_full     = reg_full;
  assign o_valid    = reg_vld[0];
  assign o_pop_data = reg_word0;

endmodule
