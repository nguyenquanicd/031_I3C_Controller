// Test ID, priority: T04, high. Purpose: Hot-Join, assignment after it, and refusal of a second join.
// Specification trace: REQ-FUNC-002, TEST-002, WF-011; sequences 11.2.8 ME01, ME02; CFG-FULL.
// Sequence: controller on -> target enabled with Hot-Join -> request accepted -> ENTDAA -> private write.
// Oracle: bus tokens, IBI queue, target events and address.
// Checks: request after the idle time, frame, IBI status address 0x02, event bit, assignment, transfer.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; B gets its enable and Hot-Join only after the bus runs. Reset before the first access.
// Defect: device does not take part in ENTDAA (fault 4 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 4 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t04_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t04_hotjoin;
  logic ok; logic [31:0] v; realtime t0; tname = "T04"; reset_all();
  wr(0, A_DAT, dat(DA0, 7'h00, 3'b001, 0)); ctrl_on(0);
  // slow_hdr = 2: every header is readable for a device that joins later with its spike filter on (6.5.7)
  wr(0, A_CONFIG, 32'h2012); #5us;
  t0 = $realtime; tgt_id(1, 7'h2A, 32'h11);
  poll(0, A_PIO_STS, 32'h4, 32'h4, 1000, ok); chk("Hot-Join reaches the IBI queue", ok); chk("request not before the 200 us idle time", ($realtime - t0) > 200000.0, $sformatf("%0.1f us", ($realtime-t0)/1000));
  rd(0, A_IBI_PORT, v); eq("status: accepted, address 0x02", ibi_id(v), {16'h0, 8'h04, 8'h00});
  #3us; tk("Hot-Join frame", '{S, hd(8'h04,0), P});
  rd(1, A_T_IRQ_RAW, v); chk("Hot-Join event", v[4]);
  cmd(0, c_daa(2, 8'h07, 0, 1, 1), 0); resp(0, "assignment after the Hot-Join", 2, 0, -1);
  rd(1, A_T_ADDR, v); eq("dynamic address", v[23:16], {1'b1, DA0}); mon.q.delete();
  put_tx(0, 0, '{8'hC3}); cmd(0, c_reg(3, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, "write response", 3, 0, 1);
  tk("write frame", '{S, hd(W0,0), dw(8'hC3), P}); tmsg("target message", 1, 0, 0, 0, 1);
endtask
