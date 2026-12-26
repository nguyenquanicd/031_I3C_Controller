// Test ID, priority: T16, medium. Purpose: the new controller stays silent; the old one takes the role back.
// Specification trace: REQ-FUNC-005, TEST-006, WF-020; section 6.5.6; CFG-FULL.
// Sequence: handoff prepared -> B loses its core clock before it can take the role -> A tests the bus -> A is active again and works.
// Oracle: role state and event of A, SDA test pulse on the line, a following transfer.
// Checks: handoff response, SDA low test with SCL high, ho_ce3 event, role back, SCL never floating, transfer afterwards.
// Config: A is active controller, B is standby controller and target; the core clock of B stops. Reset before the first access.
// Defect: silent new controller is not reported (fault 16 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 16 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t16_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t16_silent;
  logic ok; logic [31:0] v; tname = "T16"; ho = 1; reset_all(); wr(0, A_CONFIG, 32'h12); wr(1, A_CONFIG, 32'h12); wr(0, A_DAT, dat(DA0, 0, 0, 0));
  for (int n = 0; n < 2; n++) begin wr(n, A_SC_CHAR, 32'h06C0_0964); wr(n, A_SC_PID, 32'h2222_0000 + n); end
  wr(0, A_SC_CTRL, 32'h4000_F00C); wr(1, A_SC_CTRL, 32'h8000_F00C); ctrl_on(0); #5us; cmd(0, c_daa(1, 8'h07, 0, 1, 1), 0); resp(0, "assignment", 1, 0, -1);
  wr(0, A_SC_CTRL, 32'h4000_F008); mon.q.delete(); cmd(0, {24'h800007, 8'h17}, 0); wait (mon.q.size() >= 5); clkb_on = 0;
  resp(0, "handoff response", 2, 0, -1); poll(0, A_SC_INT, 32'h8, 32'h8, 1000, ok); chk("role returned event", ok); poll(0, A_HC_STATE, 4, 4, 100, ok); chk("A is active again", ok); wr(0, A_DAT+16, dat(7'h55, 0, 0, 0)); #20us; mon.q.delete();
  clkb_on = 1; #10us; cmd(0, c_imm(3, 1, 8'h06, 0, 0, 0, 1), 0); resp(0, "broadcast after the return", 3, 0, -1); tk("broadcast frame", '{S, hd(8'hFC,0), dw(8'h06), P});
endtask
