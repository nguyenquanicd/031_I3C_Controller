/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Storage of one queue (M03): a flop array read through two 16-to-1 selection
 *                stages, or the library SRAM macro wrapper (DEC-013). One write port, one read
 *                port. The read word is valid one cycle after the enable and then holds.
 */
`timescale 1ns/1ps

module m_i3c_mem #(
  // Parameter Description: number of words.
  // Parameter values: 4 to 256, power of two; default is 16.
  // Parameter unit: word
  parameter logic [31:0] PARA_DEPTH = 32'd16,
  // Parameter Description: width of one word.
  // Parameter values: 8 to 72, with the code of the safety builds; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_WIDTH = 32'd32,
  // Parameter Description: storage type, 0 = flop array, 1 = SRAM macro.
  // Parameter values: 0 or 1; default is 0.
  // Parameter unit: none
  parameter logic [31:0] PARA_MEM_TYPE = 32'd0,
  localparam logic [31:0] LPARA_AW  = $clog2(PARA_DEPTH),
  localparam logic [31:0] LPARA_GRP = (PARA_DEPTH > 32'd16) ? (PARA_DEPTH / 32'd16) : 32'd1,
  localparam logic [31:0] LPARA_LEN = PARA_DEPTH / LPARA_GRP,
  localparam logic [31:0] LPARA_LW  = $clog2(LPARA_LEN)
) (
  // Clock
  input  wire                   i_clk_core,

  // Write port
  input  wire                   i_wr_en,
  input  wire  [LPARA_AW-1:0]   i_wr_addr,
  input  wire  [PARA_WIDTH-1:0] i_wr_data,

  // Read port
  input  wire                   i_rd_en,
  input  wire  [LPARA_AW-1:0]   i_rd_addr,
  output logic [PARA_WIDTH-1:0] o_rd_data
);

  if (PARA_MEM_TYPE == 32'd1) begin : gen_macro
    // SRAM macro: the wrapper has active-low enables and holds its read word
    m_vlsit_sfifo_ram_macro #(
      .PARA_SFIFO_DEPTH  (PARA_DEPTH),
      .PARA_SFIFO_DATA_W (PARA_WIDTH)
    ) u_vlsit_sfifo_ram_macro (
      .i_clk_wr  (i_clk_core),
      .i_wr_en_n (~i_wr_en),
      .i_wr_addr (i_wr_addr),
      .i_wr_data (i_wr_data),
      .i_clk_rd  (i_clk_core),
      .i_rd_en_n (~i_rd_en),
      .i_rd_addr (i_rd_addr),
      .o_rd_data (o_rd_data)
    );
  end else begin : gen_flop
    // The read path selects a word inside every 16-word group, then the group (DP-008)
    logic [PARA_DEPTH-1:0][PARA_WIDTH-1:0] reg_mem;
    logic [PARA_WIDTH-1:0]                 reg_rd_data;
    logic [LPARA_GRP-1:0][PARA_WIDTH-1:0]  w_grp_word;
    logic [PARA_WIDTH-1:0]                 w_rd_word;

    // Storage array: no reset, because the queue never reads a word that was not written
    always_ff @(posedge i_clk_core) begin : p_ff_mem
      if (i_wr_en)
        reg_mem[i_wr_addr] <= i_wr_data;
    end

    // First stage: one word of every group
    for (genvar g = 0; g < LPARA_GRP; g++) begin : gen_grp
      logic [LPARA_LEN-1:0][PARA_WIDTH-1:0] w_words;

      // Words of this group and the selected one
      assign w_words       = reg_mem[(g * LPARA_LEN) +: LPARA_LEN];
      assign w_grp_word[g] = w_words[i_rd_addr[LPARA_LW-1:0]];
    end

    // Second stage: the group
    if (LPARA_GRP > 32'd1) begin : gen_sel
      // Upper address bits select the group
      assign w_rd_word = w_grp_word[i_rd_addr[LPARA_AW-1:LPARA_LW]];
    end else begin : gen_one
      // One group only
      assign w_rd_word = w_grp_word[0];
    end

    // Read register: holds its word until the next read
    always_ff @(posedge i_clk_core) begin : p_ff_rd
      if (i_rd_en)
        reg_rd_data <= w_rd_word;
    end

    // Port output
    assign o_rd_data = reg_rd_data;
  end

endmodule
