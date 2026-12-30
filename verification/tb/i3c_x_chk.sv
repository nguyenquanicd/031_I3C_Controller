// Relations between the register interface, the bus, the DMA requests and the interrupts of one device (8 assertions).
`timescale 1ns/1ps
`include "i3c_chk.svh"
module i3c_x_chk #(parameter string PRE = "X", parameter int N = 9) (
  input logic pclk, clk, clk_core, rd_en, rst_n, done, wr, input logic [15:0] ra, a, input logic [31:0] rdata, input logic clk_tgt, gate_wait, gate_one_n, input logic [3:0] req, ack, input logic int_hci, int_tgt, input logic [1:0] oe, input logic busy, sda, scl);
`include "i3c_regs.svh"
  int hit[N], bad[N]; initial foreach (hit[i]) begin hit[i] = 0; bad[i] = 0; end
  int n_cmd = 0, n_rsp = 0; logic [3:0] l_ack = 0, l_req = 0; logic en = 0; int off = 0;
  always @(posedge pclk) if (!rst_n) begin n_cmd = 0; n_rsp = 0; end else if (done) begin
    if (wr && a == A_CMD_PORT) n_cmd++;
    if (!wr && a == A_RESP_PORT && rdata != 0) begin n_rsp++; `CK(1, "a response never comes without its command", 1'b1, 2*n_rsp <= n_cmd) end
    if (!wr && a == A_PIO_STS && rdata[4]) begin `CK(2, "response status only with an open command", 1'b1, 2*n_rsp < n_cmd) end
  end
  // Read path of the register block: the address is a bundled value of the request that crosses the clocks. The capture
  // comes two full core periods later or more, so the read multiplexer has two periods (specification EXC-001, DP-009).
  realtime t_ra = 0, t_ck = 0, per = 0;
  always @(ra) t_ra = $realtime;
  always @(posedge clk_core) begin
    per = $realtime - t_ck; t_ck = $realtime;
    if (rst_n) begin `CK(7, "register address stable for two core periods before its use", rd_en, $realtime - t_ra >= 2 * per - 0.002) end
  end
  // The wait gate of the target enable is closed before the SCL falling edge at which it is used, so that its inputs
  // cannot open and close it on that edge (PAD-10). The values are those before the edge.
  always @(negedge clk_tgt) if (rst_n) begin `CK(8, "wait gate closed before the SCL falling edge", gate_wait, gate_one_n) end
  logic l_rst = 0;
  always @(posedge clk) begin
    l_ack <= ack; l_req <= req;
    // The reset is asynchronous: it counts from the second edge, so that the delay of a cell is over
    l_rst <= !rst_n;
    `CK(3, "pads are released in reset", !rst_n && l_rst, oe == 0)
    `CK(4, "interrupts and requests are 0 in reset", !rst_n, {int_hci, int_tgt, req} == 0)
    if (rst_n) begin
      `CK(5, "a DMA request falls after its acknowledge", |(ack & ~l_ack & l_req), 1'b1)
      `CK(6, "an acknowledged DMA request is 0 in the next cycle", |l_ack, (req & l_ack) == 0)
    end
  end
endmodule
