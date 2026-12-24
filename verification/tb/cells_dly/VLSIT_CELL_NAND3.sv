// Simulation copy of VLSIT_CELL_NAND3 with an output delay of 0.1 ns, or 1.0 ns in the instance that +SLOW_CELL=<name> selects.
// Used only by the pad order build (build.sh with CELLS_DIR): it makes the order of value and enable visible (REQ-IF-004).
`timescale 1ns/1ps
module VLSIT_CELL_NAND3 (input wire A, B, C, output logic ZN);
  // Declared here, not in the block: a block with declarations gets a name of its own in %m
  real d; string s, m; int n;
  initial begin
    d = 0.1; m = $sformatf("%m");
    if ($value$plusargs("SLOW_CELL=%s", s)) begin n = m.len() - s.len(); if (n > 0 && m.substr(n, m.len()-1) == s && m.getc(n-1) == 8'h2E) begin d = 1.0; $display("  SLOW %s", m); end end
  end
  wire z = ~(A & B & C);
  initial ZN = z;
  always @(z) ZN <= #(d) z;
endmodule
