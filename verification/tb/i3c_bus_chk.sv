// Checker of the two wires and of the pad controls. I3C set: 24 assertions, limits of specification 6.5.3, 6.5.4 and 13.
`timescale 1ns/1ps
`include "i3c_chk.svh"
module i3c_bus_chk #(parameter string PRE = "I3C", parameter int N = 25) (
  input logic clk, en, i3c, mixed, scl, sda, input logic [1:0] scl_o, scl_oe, scl_pu, scl_hk, sda_o, sda_oe, sda_pu, sda_hk, flt, input logic [1:0][1:0] drv, input logic hdr, ho);   // ho: a role handoff runs (6.5.6)
  int hit[N], bad[N]; initial foreach (hit[i]) begin hit[i] = 0; bad[i] = 0; end
  realtime t_sr = 0, t_sf = 0, t_sf_l = 0, t_d = 0, t_start = 0, t_stop = 0; int bits = 99, frames = 0; logic od = 0, busy = 0, hdr_l = 0, patt = 0; int lowchg = 0;
  wire on = en & i3c;
  logic [1:0] l_o = 0, l_oe = 0, l_co = 0, l_coe = 0; logic [1:0][1:0] l_drv = 0; logic on_l = 0, l_sda = 1;
  always @(posedge scl) if (on) begin
    `CK(1, "SCL low time at least 32 ns", t_sf > t_start || bits != 99, $realtime - t_sf >= 32.0)
    `CK(2, "SCL low time at least 200 ns in an open-drain header", od && bits >= 1 && bits < 8, $realtime - t_sf >= 200.0)
    `CK(3, "SDA set up at least 3 ns before SCL rises", busy && t_d > t_sf, $realtime - t_d >= 3.0)
    t_sr = $realtime; bits++; if (bits >= 9) od = 0; lowchg = 0;
  end
  always @(negedge scl) if (on) begin
    `CK(4, "SCL high time at least 32 ns", t_sr > 0 && busy, $realtime - t_sr >= 32.0)
    `CK(5, "SCL period at least 77.5 ns", busy && t_sf > t_start && t_sf > 0 && !hdr, $realtime - t_sf >= 77.5)
    `CK(6, "START hold time at least 38.4 ns", busy && bits == 0 && t_start > t_sr, $realtime - t_start >= 38.4)
    `CK(7, "SCL high time at most 45 ns on a mixed bus", mixed && frames > 1 && busy && !od && bits > 1 && bits != 9 && !hdr, $realtime - t_sr <= 45.0)
    t_sf = $realtime;
  end
  always @(sda) if (on) begin
    if (scl && !hdr && !sda) begin
      `CK(8, "repeated START set up at least 19.2 ns", busy, $realtime - t_sr >= 19.2)
      `CK(9, "bus free at least 38.4 ns before START", !busy && t_stop > 0, $realtime - t_stop >= 38.4)
      `CK(10, "a target asks for START only 1 us after STOP", !busy && t_stop > 0 && |(sda_oe & ~scl_oe), $realtime - t_stop >= 1000.0)
      od = !busy; busy = 1; bits = 0; t_start = $realtime;
    end else if (scl && !hdr && sda) begin
      `CK(11, "STOP set up at least 19.2 ns", busy, $realtime - t_sr >= 19.2)
      busy = 0; bits = 99; t_stop = $realtime; frames++;
    end else if (!scl) begin
      lowchg++;
      `CK(12, "pattern levels at least 40 ns", lowchg > 3, $realtime - t_d >= 40.0)
    end
    if (scl && hdr && sda && hdr_l) begin end
    t_d = $realtime;
  end
  always @(posedge clk) begin
    hdr_l <= hdr; on_l <= on; l_sda <= sda; l_o <= sda_o; l_oe <= sda_oe; l_co <= scl_o; l_coe <= scl_oe; l_drv <= drv;
    if (on && on_l) begin
      `CK(13, "pad enables are known", 1'b1, !$isunknown({scl_oe, sda_oe, sda_pu, sda_hk}))
      `CK(14, "SCL has a driver, or the keeper in a handoff (REQ-IF-005, 6.5.6)", 1'b1, |scl_oe || (ho && |scl_hk))
      `CK(15, "no pull-up on SCL (REQ-IF-005)", 1'b1, scl_pu == 0)
      `CK(16, "two SCL drivers have one level", &scl_oe, scl_o[0] == scl_o[1])
      `CK(17, "a device without SCL gives no pull-up (INV-003)", |sda_pu && !ho, (sda_pu & ~scl_oe) == 0)
      `CK(18, "a device without SCL gives no keeper (INV-003)", |sda_hk && !ho, (sda_hk & ~scl_oe) == 0)
      `CK(19, "I3C drive strength (6.5.1)", |sda_oe, (!sda_oe[0] || drv[0] == 2) && (!sda_oe[1] || drv[1] == 2))
      `CK(20, "drive select stable in a frame (INV-006)", busy, drv == l_drv)
      `CK(21, "old SDA value equals the line when it changes with the enable (REQ-IF-004)", |(sda_oe & ~l_oe), ((sda_o ^ l_o) & sda_oe & ~l_oe & (l_o ^ {2{l_sda}})) == 0)
      `CK(22, "SDA value stable when the enable falls (REQ-IF-004)", |(l_oe & ~sda_oe), ((sda_o ^ l_o) & l_oe & ~sda_oe) == 0)
      `CK(23, "SCL value stable at an enable change", |(scl_oe ^ l_coe), ((scl_o ^ l_co) & (scl_oe ^ l_coe)) == 0)
    end
  end
  // Order of value and enable at each pad. A build without cell delays sees both at one time and cannot judge the order.
  for (genvar g = 0; g < 2; g++) begin : ord
    realtime t_on = 0, t_val = 0;
    always @(posedge sda_oe[g]) if (en) begin t_on = $realtime; hit[24]++; end
    always @(negedge sda_oe[g]) if (en && $realtime > t_val && $realtime - t_val < 1.2) begin
      bad[24]++; if (bad[24] < 4) $display("  ASSERT %m %s24 SDA value changed %0.2f ns before the enable fell (REQ-IF-004) @%0t", PRE, $realtime - t_val, $realtime); end
    always @(sda_o[g]) begin
      if (en && sda_oe[g] && $realtime > t_on && $realtime - t_on < 1.2) begin
        bad[24]++; if (bad[24] < 4) $display("  ASSERT %m %s24 SDA value changed %0.2f ns after the enable rose (REQ-IF-004) @%0t", PRE, $realtime - t_on, $realtime); end
      t_val = $realtime;
    end
  end
endmodule
