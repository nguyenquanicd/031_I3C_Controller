// Test ID, priority: T02, high. Purpose: broadcast and direct common command codes through both IPs.
// Specification trace: REQ-FUNC-001, REQ-FUNC-004, TEST-001; sequence 11.2.4; CFG-FULL.
// Sequence: assignment -> SETMWL broadcast -> SETMRL direct -> GETPID, GETBCR, GETSTATUS, GETMRL -> DISEC, ENEC -> SETNEWDA -> RSTDAA.
// Oracle: bus tokens against the CCC framing, register effect in the target, received data in the controller.
// Checks: frame of the broadcast, register t_max, direct read frame, PID, BCR, status, event bits, address change and reset.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; pure I3C bus, address assigned by pair_up. Reset before the first access.
// Defect: SETMWL accepted but not stored (fault 2 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 2 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t02_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t02_ccc;
  logic ok; logic [31:0] v; tname = "T02"; pair_up();
  cmd(0, c_imm(1, 1, 8'h09, 0, 0, 2, 1), 32'h0000_8000); resp(0, "SETMWL response", 1, 0, -1);
  tk("SETMWL broadcast frame", '{S, hd(8'hFC,0), dw(8'h09), dw(8'h00), dw(8'h80), P}); #1us;
  rd(1, A_T_MAX, v); eq("target write limit", v[15:0], 16'h0080);
  cmd(0, c_imm(2, 1, 8'h8A, 0, 0, 3, 1), 32'h0004_4000); resp(0, "SETMRL response", 2, 0, -1);
  tk("SETMRL direct frame", '{S, hd(8'hFC,0), dw(8'h8A), S, hd(W0,0), dw(8'h00), dw(8'h40), dw(8'h04), P}); #1us;
  rd(1, A_T_MAX, v); eq("target read limit", v[31:16], 16'h0040);
  cmd(0, c_reg(3, 1, 8'h8D, 0, 0, 1, 1), 32'h0006_0000); resp(0, "GETPID response", 3, 0, 6);
  tk("GETPID direct frame", '{S, hd(8'hFC,0), dw(8'h8D), S, hd(R0,0), rw(8'h04,1), rw(8'hB2,1), rw(8'h12,1), rw(8'h34,1), rw(8'h56,1), rw(8'h78,0), P});
  get_rx("GETPID data", 0, 0, '{8'h04, 8'hB2, 8'h12, 8'h34, 8'h56, 8'h78});
  cmd(0, c_reg(4, 1, 8'h8E, 0, 0, 1, 1), 32'h0001_0000); resp(0, "GETBCR response", 4, 0, 1); get_rx("GETBCR data", 0, 0, '{8'h26});
  wr(1, A_T_GSTS, 32'h0000_5A05); #1us;
  cmd(0, c_reg(5, 1, 8'h90, 0, 0, 1, 1), 32'h0002_0000); resp(0, "GETSTATUS response", 5, 0, 2); rd(0, A_DATA_PORT, v);
  eq("GETSTATUS vendor byte and pending interrupt", {v[7:0], v[11:8]}, 12'h5A5);
  cmd(0, c_reg(6, 1, 8'h8C, 0, 0, 1, 1), 32'h0003_0000); resp(0, "GETMRL response", 6, 0, 3); get_rx("GETMRL data", 0, 0, '{8'h00, 8'h40, 8'h04});
  cmd(0, c_imm(7, 1, 8'h01, 0, 0, 1, 1), 32'h0000_000B); resp(0, "DISEC response", 7, 0, -1); #1us;
  rd(1, A_T_STS, v); eq("events off after DISEC", v[5:3], 3'b000);
  cmd(0, c_imm(8, 1, 8'h80, 0, 0, 1, 1), 32'h0000_0001); resp(0, "ENEC direct response", 8, 0, -1); #1us;
  rd(1, A_T_STS, v); eq("interrupts on after ENEC", v[5:3], 3'b001);
  mon.q.delete(); cmd(0, c_imm(9, 1, 8'h88, 0, 0, 1, 1), {24'h0, 7'h45, 1'b0}); resp(0, "SETNEWDA response", 9, 0, -1); #1us;
  rd(1, A_T_ADDR, v); eq("new dynamic address", v[23:16], 8'hC5);
  cmd(0, c_imm(10, 1, 8'h06, 0, 0, 0, 1), 0); resp(0, "RSTDAA response", 10, 0, -1); #1us;
  rd(1, A_T_ADDR, v); eq("no address after RSTDAA", v[23], 0);
endtask
