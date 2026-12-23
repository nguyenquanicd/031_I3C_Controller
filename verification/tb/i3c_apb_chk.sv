// APB4 checker of one device (IHI 0024, and sections 11.4 and 12 of the specification). 22 counted assertions.
`timescale 1ns/1ps
`include "i3c_chk.svh"
module i3c_apb_chk #(parameter string PRE = "APB", parameter int N = 23) (
  input logic clk, rst_n, core_on, psel, penable, pwrite, pready, pslverr, input logic [15:0] paddr, input logic [31:0] pwdata, prdata, input logic [3:0] pstrb, input logic [2:0] pprot);
  int hit[N], bad[N]; initial foreach (hit[i]) begin hit[i] = 0; bad[i] = 0; end
  logic l_sel = 0, l_en = 0, l_rdy = 0, l_wr = 0; logic [15:0] l_a = 0; logic [31:0] l_d = 0; logic [3:0] l_s = 0; logic [2:0] l_p = 0; int wt = 0;
  wire setup = psel & ~penable, acc = psel & penable, done = acc & pready, l_setup = l_sel & ~l_en, l_wait = l_sel & l_en & ~l_rdy, l_done = l_sel & l_en & l_rdy;
  wire full = (pstrb == 4'hF), algn = (paddr[1:0] == 2'b00);
  always @(posedge clk) begin
    l_sel <= psel & rst_n; l_en <= penable; l_rdy <= pready; l_wr <= pwrite; l_a <= paddr; l_d <= pwdata; l_s <= pstrb; l_p <= pprot; wt <= (acc && !pready) ? wt + 1 : 0;
    if (rst_n) begin
      `CK(1,  "PSEL is known",                      1'b1, !$isunknown(psel))
      `CK(2,  "PENABLE is known while selected",    psel, !$isunknown(penable))
      `CK(3,  "no PENABLE without PSEL",            penable, psel)
      `CK(4,  "a transfer starts with a setup cycle", psel & ~l_sel, ~penable)
      `CK(5,  "the access cycle follows the setup cycle", l_setup, acc)
      `CK(6,  "PADDR stable from setup to access",  l_setup, paddr == l_a)
      `CK(7,  "PWRITE stable from setup to access", l_setup, pwrite == l_wr)
      `CK(8,  "PWDATA stable for a write",          (l_setup | l_wait) & l_wr, pwdata == l_d)
      `CK(9,  "PSTRB stable",                       l_setup | l_wait, pstrb == l_s)
      `CK(10, "PPROT stable",                       l_setup | l_wait, pprot == l_p)
      `CK(11, "PSEL held while PREADY is 0",        l_wait, psel)
      `CK(12, "PENABLE held while PREADY is 0",     l_wait, penable)
      `CK(13, "PADDR and PWRITE held while PREADY is 0", l_wait, paddr == l_a && pwrite == l_wr)
      `CK(14, "PREADY is known in the access cycle", acc, !$isunknown(pready))
      `CK(15, "PSLVERR is known at the end",        done, !$isunknown(pslverr))
      `CK(16, "PRDATA is known at the end of a read", done & ~pwrite, !$isunknown(prdata))
      `CK(17, "PENABLE falls after the transfer",   l_done, ~penable)
      `CK(18, "PSTRB is 0 for a read",              psel & ~pwrite, pstrb == 4'h0)
      `CK(19, "the transfer ends within 64 cycles", acc & core_on, wt < 64)
      `CK(20, "error for an address that is not word aligned", done & ~algn, pslverr)
      `CK(21, "error for a write without all strobes", done & pwrite & ~full, pslverr)
      `CK(22, "no error for a legal access",        done & algn & (full | ~pwrite), ~pslverr)
    end
  end
endmodule
