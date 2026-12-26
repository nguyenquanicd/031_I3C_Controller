// Test ID, priority: T13, high. Purpose: mixed bus with an I2C device and an I3C target.
// Specification trace: REQ-FUNC-003, REQ-FUNC-010, PAD-09, TEST-003, TEST-011, WF-004, WF-022; bus_type 0x2.
// Sequence: assignment on the mixed bus -> I3C write -> I2C write -> I2C read -> I3C read -> static address by SETDASA.
// Oracle: memory of the I2C device, target data, SCL high time, filter control pins.
// Checks: high time below 45 ns in I3C frames, I2C data, filter switched off after the first header, both devices served.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; mixed bus (bus_type 0x2) with the I2C device model. Reset before the first access.
// Defect: spike filter never switched off (fault 13 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 13 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t13_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t13_mixed;
  logic ok; logic [31:0] v; realtime t1, hi; tname = "T13"; mixed_bus = 1; pair_up(32'h1, 0, 1, 2); chk("target filter is off after the first header", flt[1]);
  wr(0, A_DAT+16, dat(0, 7'h50, 0, 1)); put_tx(0, 0, '{8'h3C, 8'h3D}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0002_0000);
  repeat (12) @(posedge scl); t1 = $realtime; @(negedge scl); hi = $realtime - t1; resp(0, "I3C write", 1, 0, 2); chk("SCL high time 32 to 45 ns", hi >= 32.0 && hi <= 45.0, $sformatf("%0.1f", hi)); tmsg("I3C message", 1, 0, 0, 0, 2); get_rx("I3C data", 1, 1, '{8'h3C, 8'h3D});
  // a second frame at full speed: the high time rule applies to every bit
  put_tx(0, 0, '{8'h4B, 8'hB4, 8'h55}); cmd(0, c_reg(8, 0, 0, 0, 0, 0, 1), 32'h0003_0000); resp(0, "second I3C write", 8, 0, 3); tmsg("second I3C message", 1, 0, 0, 0, 3); get_rx("second I3C data", 1, 1, '{8'h4B, 8'hB4, 8'h55});
  mon.q.delete(); mixed_bus = 0; // the I2C frames use Fm times
  put_tx(0, 0, '{8'h60, 8'h9A, 8'h9B}); cmd(0, c_reg(2, 0, 0, 2, 0, 0, 1), 32'h0003_0000); resp(0, "I2C write on the mixed bus", 2, 0, 3); eq("I2C device memory", {dev.mem[8'h60], dev.mem[8'h61]}, 16'h9A9B); rd(1, A_T_LVL, v); eq("target ignores the I2C message", v[19:16], 0);
  put_tx(0, 0, '{8'h60}); cmd(0, c_reg(3, 0, 0, 2, 0, 0, 0), 32'h0001_0000); cmd(0, c_reg(4, 0, 0, 2, 0, 1, 1), 32'h0002_0000); resp(0, "I2C pointer", 3, 0, 1); resp(0, "I2C read", 4, 0, 2); get_rx("I2C read data", 0, 0, '{8'h9A, 8'h9B});
  put_tx(1, 1, '{8'h8D, 8'h8E}); wr(1, A_T_TX_MSG, 2); #1us; cmd(0, c_reg(5, 0, 0, 0, 0, 1, 1), 32'h0002_0000); resp(0, "I3C read after I2C", 5, 0, 2); get_rx("I3C read data", 0, 0, '{8'h8D, 8'h8E});
  cmd(0, c_imm(6, 1, 8'h06, 0, 0, 0, 1), 0); resp(0, "RSTDAA", 6, 0, -1); #1us; mon.q.delete(); cmd(0, c_daa(7, 8'h87, 0, 1, 1), 0); resp(0, "SETDASA response", 7, 0, -1); tk("SETDASA frame", '{S, hd(8'hFC,0), dw(8'h87), S, hd({7'h2A,1'b0},0), dw({DA0,1'b0}), P}); rd(1, A_T_ADDR, v); eq("address from the static address", v[23:16], {1'b1, DA0});
endtask
