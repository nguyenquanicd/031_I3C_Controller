// Host side of the safety interface of one device: makes the APB codes, checks the read data code, watches the alarm pair and the error events.
// The codes come from the formulas of specification section 18.3 and use nothing of the design (independent of m_i3c_sfty_ecc).
// With ASIL = 0 the code inputs get random values: they must have no effect (REQ-SAFE-012).
`timescale 1ns/1ps
`include "i3c_chk.svh"
module i3c_sfty_chk #(parameter string PRE = "S", parameter int N = 11, parameter int ASIL = 0) (
  input logic pclk, clk, rst_n, psel, penable, pready, pwrite, pslverr, input logic [15:0] paddr, input logic [31:0] pwdata, prdata, input logic [3:0] pstrb, input logic [2:0] pprot,
  output logic [6:0] adr_code, dat_code, input logic [6:0] rd_code, input logic [1:0] alarm, input logic [10:0] evt, input logic dif_lck, dif_tlk, input logic [1:0] oe, input logic rel);
  int hit[N], bad[N]; initial foreach (hit[i]) begin hit[i] = 0; bad[i] = 0; end
  localparam logic [6:0] INV = 7'b0101010;
  localparam logic [23:0] M24[7] = '{24'hA53295, 24'h294CA5, 24'hCA5329, 24'h5294AA, 24'h2CA54A, 24'h932952, 24'h54CA54};
  localparam logic [31:0] M32[7] = '{32'h8CA53295, 32'h53294CA5, 32'h64CA5329, 32'h995294AA, 32'hA62CA54A, 32'h49932952, 32'h3254CA54};
  function automatic logic [6:0] code24(input logic [23:0] w); logic [6:0] c; for (int i = 0; i < 7; i++) c[i] = ^(w & M24[i]) ^ INV[i]; return c; endfunction
  function automatic logic [6:0] code32(input logic [31:0] w); logic [6:0] c; for (int i = 0; i < 7; i++) c[i] = ^(w & M32[i]) ^ INV[i]; return c; endfunction
  // Wrong bits for the next transfers, set by a test: the code belongs to the word without these bits, or has wrong bits itself
  logic [23:0] x_adr = 0; logic [31:0] x_dat = 0; logic [6:0] x_adr_c = 0, x_dat_c = 0;
  logic [13:0] rnd = 0; always @(posedge pclk) if (ASIL == 0) rnd <= 14'($urandom);
  assign adr_code = ASIL == 0 ? rnd[6:0]  : code24({pprot, pstrb, pwrite, paddr} ^ x_adr) ^ x_adr_c;
  assign dat_code = ASIL == 0 ? rnd[13:7] : code32(pwdata ^ x_dat) ^ x_dat_c;
  // allow: events that the running test causes on purpose; al_ok: an alarm is expected or possible; df_ok: the test makes the copies different
  logic [10:0] allow = 11'b101_0000_0000; logic al_ok = 0, df_ok = 0; logic [10:0] seen = 0; int n_evt[11]; realtime t_evt[11], t_al = 0; int n_al = 0; logic l_al = 0;
  initial foreach (n_evt[i]) begin n_evt[i] = 0; t_evt[i] = 0; end
  // Checks start with the first reset. old: an alarm that was allowed is still on; it may stay until it is cleared, a new one may not come
  logic arm = 0, old = 0; always @(negedge rst_n) begin arm = 1; old = 0; end
  task permit(input logic [10:0] m, input logic al); allow = m | 11'h500; old = !al && alarm != 2'b01; al_ok = al; endtask
  task clear; seen = 0; foreach (n_evt[i]) n_evt[i] = 0; n_al = 0; endtask
  always @(posedge pclk) if (rst_n && ASIL != 0 && psel && penable && pready && !pwrite && !pslverr) begin `CK(1, "code of the read data", 1'b1, rd_code == code32(prdata)) end
  always @(posedge clk) if (rst_n && arm) begin
    if (alarm == 2'b01) old = 0;
    for (int i = 0; i < 11; i++) if (evt[i]) begin seen[i] = 1; if (n_evt[i] == 0) t_evt[i] = $realtime; n_evt[i]++; end
    if (alarm[1] && !l_al) begin n_al++; t_al = $realtime; end l_al = alarm[1];
    `CK(2, "the alarm rails have opposite values", 1'b1, alarm[1] != alarm[0])
    `CK(3, "no alarm without an injected error (SVA-010)", !al_ok && !old, alarm == 2'b01)
    if ((evt & ~allow) != 0 && bad[4] < 3) $display("  EVENT %m %b allowed %b @%0t", evt, allow, $realtime);
    `CK(4, "no error event without its cause", 1'b1, (evt & ~allow) == 0)
    if (ASIL == 0) begin `CK(5, "outputs of a build without mechanisms: alarm idle, code 0", 1'b1, alarm == 2'b01 && rd_code == 0) end
    if (ASIL != 0) begin `CK(6, "the copy equals the main logic delayed by 2 cycles (SVA-011)", !df_ok, !dif_lck) end
    if (ASIL == 2) begin `CK(7, "the target copy equals the target core delayed by 2 cycles (SVA-011)", !df_ok, !dif_tlk) end
    if (rel) begin `CK(8, "both lines are released in the safe state", 1'b1, oe == 0) end
  end
endmodule
