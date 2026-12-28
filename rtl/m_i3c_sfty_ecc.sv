/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Error correcting code of the safety mechanisms (M13): single error correction,
 *                double error detection. Every data column has an odd number of ones, so the
 *                syndrome of two errors is never a column. A fixed inversion makes a word that is
 *                all 0 or all 1 with its code invalid. Combinational; the syndrome goes through a
 *                flop of the user before the two result flags are made (depth).
 */
`timescale 1ns/1ps

module m_i3c_sfty_ecc #(
  // Parameter Description: number of data bits, the word in the low bits and an index above it.
  // Parameter values: 8 to 57 with 7 code bits, 8 to 72 with 8 code bits; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_DATA_W = 32'd32,
  // Parameter Description: number of low data bits that can be corrected. A wrong bit above them
  // is an uncorrectable error, because the index comes from the reader.
  // Parameter values: 1 to PARA_DATA_W; default is 32.
  // Parameter unit: bit
  parameter logic [31:0] PARA_WORD_W = 32'd32,
  // Parameter Description: number of code bits.
  // Parameter values: 7 or 8; default is 7.
  // Parameter unit: bit
  parameter logic [31:0] PARA_CODE_W = 32'd7,
  localparam logic [31:0] LPARA_W7  = 32'd7,
  localparam logic [31:0] LPARA_INV = 32'h2A
) (
  // Data with its index, and the code that came with it
  input  wire  [PARA_DATA_W-1:0] i_data,
  input  wire  [PARA_CODE_W-1:0] i_code,

  // Code of the data, syndrome and corrected word
  output logic [PARA_CODE_W-1:0] o_code,
  output logic [PARA_CODE_W-1:0] o_syn,
  output logic [PARA_WORD_W-1:0] o_word,

  // Flags of a syndrome that the user has registered
  input  wire  [PARA_CODE_W-1:0] i_syn,
  output logic                   o_cor,
  output logic                   o_unc
);

  logic [PARA_CODE_W-1:0][PARA_DATA_W-1:0] w_row;
  logic [PARA_WORD_W-1:0][PARA_CODE_W-1:0] w_col;
  logic [PARA_WORD_W-1:0]                  w_hit_word;
  logic [PARA_CODE_W-1:0]                  w_hit_code;
  logic [PARA_CODE_W-1:0]                  w_one;

  // Data bits that belong to each code bit, highest code bit first
  if (PARA_CODE_W == LPARA_W7) begin : gen_w7
    logic [6:0][56:0] w_row7;

    // 7 code bits for up to 57 data bits
    assign w_row7 = {
      57'h1DDDBB53254CA54,
      57'h1EBB77349932952,
      57'h1B77B6AA62CA54A,
      57'h17CF6EC995294AA,
      57'h1D7AED964CA5329,
      57'h17B5DDA53294CA5,
      57'h1AEEDBC8CA53295
    };

    if (PARA_DATA_W > PARA_WORD_W) begin : gen_idx
      logic [6:0][8:0] w_idx7;

      // Index columns, highest code bit first
      assign w_idx7 = {9'h1E0, 9'h030, 9'h118, 9'h18C, 9'h0C6, 9'h043, 9'h1C1};

      for (genvar c = 0; c < PARA_CODE_W; c++) begin : gen_row
        // Columns of the word, and columns with an even weight for the index: no sum of index
        // columns equals the column of a word bit or of a code bit
        assign w_row[c] = {w_idx7[c][PARA_DATA_W-PARA_WORD_W-1:0], w_row7[c][PARA_WORD_W-1:0]};
      end
    end else begin : gen_no_idx
      for (genvar c = 0; c < PARA_CODE_W; c++) begin : gen_row
        // Columns of the word only: this instance has no index bits
        assign w_row[c] = w_row7[c][PARA_DATA_W-1:0];
      end
    end
  end else begin : gen_w8
    logic [7:0][71:0] w_row8;

    // 8 code bits for up to 72 data bits
    assign w_row8 = {
      72'hD6DA949525152494A4,
      72'hDAD6532492A292A494,
      72'hB5B62A4A5454945292,
      72'hB6B5A4928A8A499252,
      72'h6DAD5151295252494A,
      72'hAD6D8A2546292A4A49,
      72'h5B6B2528D145492529,
      72'h6B5B48CA28A8A52925
    };

    if (PARA_DATA_W > PARA_WORD_W) begin : gen_idx
      logic [7:0][8:0] w_idx8;

      // Index columns, highest code bit first
      assign w_idx8 = {9'h1C0, 9'h060, 9'h030, 9'h018, 9'h10C, 9'h186, 9'h083, 9'h181};

      for (genvar c = 0; c < PARA_CODE_W; c++) begin : gen_row
        // Columns of the word, and columns with an even weight for the index: no sum of index
        // columns equals the column of a word bit or of a code bit
        assign w_row[c] = {w_idx8[c][PARA_DATA_W-PARA_WORD_W-1:0], w_row8[c][PARA_WORD_W-1:0]};
      end
    end else begin : gen_no_idx
      for (genvar c = 0; c < PARA_CODE_W; c++) begin : gen_row
        // Columns of the word only: this instance has no index bits
        assign w_row[c] = w_row8[c][PARA_DATA_W-1:0];
      end
    end
  end

  for (genvar c = 0; c < PARA_CODE_W; c++) begin : gen_code
    // Code bit: parity of the selected data bits, with the fixed inversion
    assign o_code[c] = (^(i_data & w_row[c])) ^ LPARA_INV[c];

    for (genvar d = 0; d < PARA_WORD_W; d++) begin : gen_col
      // Column of each bit of the word
      assign w_col[d][c] = w_row[c][d];
    end
  end

  // Syndrome: 0 without an error
  assign o_syn = o_code ^ i_code;

  // Correction: the data bit whose column equals the syndrome is inverted
  for (genvar w = 0; w < PARA_WORD_W; w++) begin : gen_word
    // Corrected bit, and the bit that the registered syndrome names
    assign o_word[w]     = i_data[w] ^ (o_syn == w_col[w]);
    assign w_hit_word[w] = (i_syn == w_col[w]);
  end

  // A single wrong code bit has a syndrome with one bit and needs no correction of the word
  assign w_one = {{(PARA_CODE_W-1){1'b0}}, 1'b1};
  for (genvar k = 0; k < PARA_CODE_W; k++) begin : gen_hit
    // The registered syndrome names this code bit
    assign w_hit_code[k] = (i_syn == (w_one << k));
  end

  // Flags: corrected, or an error that no single word or code bit explains
  assign o_cor = (|w_hit_word) | (|w_hit_code);
  assign o_unc = (|i_syn) & ~o_cor;

endmodule
