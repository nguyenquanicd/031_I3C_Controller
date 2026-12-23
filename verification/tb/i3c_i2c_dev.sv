// I2C target model with 256 bytes of memory (UM10204): static address or, with ten = 1, the 10-bit address adr10, acknowledge, register pointer, stretching
`timescale 1ns/1ps
module i3c_i2c_dev #(parameter logic [6:0] ADR = 7'h50) (
  input wire scl, input wire sda, output logic sda_low, output logic scl_low
);
  logic [7:0] mem[256]; logic [7:0] ptr = 0, sh = 0; int n = 0; int st = 0; // 0 idle 1 address 2 write 3 read 4 ignore
  logic rnw = 0, first = 0, mack = 0; int stretch_ns = 0; int nack_at = -1; int n_wr = 0; logic en = 1;
  logic ten = 0, sel10 = 0; logic [9:0] adr10 = 0;   // state 5: second address byte
  initial begin sda_low = 0; scl_low = 0; foreach (mem[i]) mem[i] = 8'(i ^ 8'h5A); end
  always @(negedge sda) if (scl && en) begin st = 1; n = 0; end
  always @(posedge sda) if (scl) begin st = 0; sel10 = 0; sda_low <= #300 0; end
  always @(posedge scl) if (st != 0) begin
    if (n < 8) begin if (st != 3) sh = {sh[6:0], sda}; end else mack = ~sda;
    n++;
  end
  always @(negedge scl) if (st != 0 && st != 4) begin
    if (n == 8) begin
      case (st)
        1: begin rnw = sh[0]; if (ten ? (sh[7:1] == {5'h1E, adr10[9:8]} && (!sh[0] || sel10)) : (sh[7:1] == ADR)) begin sda_low <= #200 1; first = 1; end else begin st = 4; end end
        5: begin sel10 = (sh == adr10[7:0]); if (sel10) begin sda_low <= #200 1; first = 1; end else st = 4; end
        2: begin if (nack_at == n_wr) sda_low <= #200 0; else sda_low <= #200 1;
             if (first) ptr = sh; else begin mem[ptr] = sh; ptr++; end first = 0; n_wr++; end
        default: sda_low <= #200 0;
      endcase
      if (stretch_ns > 0 && st != 4) begin scl_low = 1; scl_low <= #(stretch_ns) 0; end
    end else if (n == 9) begin
      n = 0;
      if (st == 1) st = rnw ? 3 : (ten ? 5 : 2); else if (st == 5) st = 2; else if (st == 3 && !mack) st = 4;
      if (st == 3) begin sh = mem[ptr]; ptr++; sda_low <= #200 ~sh[7]; end else sda_low <= #200 0;
    end else if (st == 3 && n > 0) sda_low <= #200 ~sh[7-n];
  end
endmodule
