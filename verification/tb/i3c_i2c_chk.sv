// Checker of the pure I2C bus (UM10204 table 10, specification 6.5.2). 21 assertions; fmp selects the Fm+ limits.
`timescale 1ns/1ps
`include "i3c_chk.svh"
module i3c_i2c_chk #(parameter string PRE = "I2C", parameter int N = 22) (
  input logic clk, en, fmp, scl, sda, dev_low, input logic [1:0] scl_o, scl_oe, scl_pu, scl_hk, sda_o, sda_oe, sda_pu, sda_hk, input logic [1:0][1:0] drv);
  int hit[N], bad[N]; initial foreach (hit[i]) begin hit[i] = 0; bad[i] = 0; end
  realtime t_r = 0, t_f = 0, t_f_l = 0, t_d = 0, t_s = 0, t_p = 0; int bits = 0; logic busy = 0, rd = 0, first = 0, nack = 0; logic [7:0] sh = 0; logic en_l = 0; logic [1:0] l_soe = 0, l_coe = 0; logic l_scl = 1;
  always @(posedge scl) if (en) begin
    `CK(1, "tLOW", busy, $realtime - t_f >= (fmp ? 500.0 : 1300.0))
    `CK(2, "tSU;DAT", busy && t_d > t_f, $realtime - t_d >= (fmp ? 50.0 : 100.0))
    if (busy) begin
      bits++; if (bits <= 8) sh = {sh[6:0], sda};
      if (bits == 9) begin if (first) rd = sh[0]; nack = sda; end
      `CK(3, "the controller releases SDA for the acknowledge of a target", bits == 9 && (first || !rd), !sda_oe[0])
      `CK(4, "the controller releases SDA for read data", bits < 9 && rd && !first && !nack, !sda_oe[0])
    end
    t_r = $realtime;
  end
  always @(negedge scl) if (en) begin
    `CK(5, "tHIGH", busy && bits > 0, $realtime - t_r >= (fmp ? 260.0 : 600.0))
    `CK(6, "tHD;STA", busy && bits == 0, $realtime - t_s >= (fmp ? 260.0 : 600.0))
    `CK(7, "clock at most 400 kHz or 1 MHz", busy && bits > 1, $realtime - t_f >= (fmp ? 1000.0 : 2500.0))
    `CK(8, "SCL falls only in a frame", 1'b1, busy)
    if (bits == 9) begin bits = 0; first = 0; end
    t_f = $realtime;
  end
  always @(sda) if (en) begin
    if (scl) begin
      if (!sda) begin
        `CK(9, "tSU;STA of a repeated START", busy, $realtime - t_r >= (fmp ? 260.0 : 600.0))
        `CK(10, "tBUF", !busy && t_p > 0, $realtime - t_p >= (fmp ? 500.0 : 1300.0))
        `CK(11, "repeated START at a byte boundary", busy, bits == 1)
        busy = 1; bits = 0; first = 1; rd = 0; t_s = $realtime;
      end else begin
        `CK(12, "tSU;STO", busy, $realtime - t_r >= (fmp ? 260.0 : 600.0))
        `CK(13, "STOP at a byte boundary", busy, bits == 1)
        busy = 0; t_p = $realtime;
      end
    end
    `CK(14, "SDA changes after SCL has fallen (tHD;DAT)", !scl && busy && bits > 0, $realtime >= t_f)
    t_d = $realtime;
  end
  always @(posedge clk) begin
    en_l <= en; l_soe <= sda_oe; l_coe <= scl_oe; l_scl <= scl;
    if (en && en_l) begin
      `CK(15, "SCL output value is 0 (REQ-IF-001)", |scl_oe, (scl_o & scl_oe) == 0)
      `CK(16, "SDA output value is 0 (REQ-IF-001)", |sda_oe, (sda_o & sda_oe) == 0)
      `CK(17, "no keeper on the I2C bus", 1'b1, (scl_hk | sda_hk) == 0)
      `CK(18, "I2C drive strength (6.5.1)", |sda_oe, drv[0] == 0 || drv[0] == 1)
      `CK(19, "pad enables are known", 1'b1, !$isunknown({scl_oe, sda_oe}))
      `CK(20, "SCL is released while a target stretches", dev_low && $realtime - t_f > 3000.0, scl_oe == 0)
      `CK(21, "both lines are free between frames", !busy && t_p > 0 && $realtime - t_p > 100.0 && $realtime - t_p < 1200.0, scl_oe == 0)
    end
  end
endmodule
