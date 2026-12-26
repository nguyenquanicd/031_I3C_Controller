// Test ID, priority: T18, high. Purpose: queue limits of the target and refused commands, also by the selected version.
// Specification trace: REQ-FUNC-009, REQ-FUNC-011, REQ-PARAM-001, TEST-012, TEST-013; ERR-021; OP-003, OP-004; version setting of 11.2.1.
// Sequence: write longer than the target queue -> read with missing data -> read shorter than the message -> illegal commands -> version 1.0.
// Oracle: message result codes, response codes, and the bus monitor (a refused command makes no traffic).
// Checks: overflow err 3 with the first 256 bytes kept, underflow err 4, early end err 5, refusal 0xA without traffic, normal use afterwards.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; pure I3C bus, address assigned by pair_up. Reset before the first access.
// Defect: version 1.0 setting does not refuse new commands (fault 18 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 18 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t18_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t18_limits;
  logic ok; logic [31:0] v; logic [7:0] b[]; tname = "T18"; pair_up();
  b = new[272]; foreach (b[i]) b[i] = 8'(i + 5);
  put_tx(0, 0, b[0:239]); fork cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0110_0000); begin #60us; put_tx(0, 0, b[240:271]); end join
  resp(0, "272 byte write", 1, 0, 272); ok = 0; for (int i = 0; i < 100 && !ok; i++) begin rd(1, A_T_MSG, v); ok = v[31]; end
  chk("overflow reported (err 3)", ok && v[30:28] == 3'd3, $sformatf("entry %h", v)); rd(1, A_T_IRQ_RAW, v); chk("overflow event", v[10], $sformatf("%h", v)); get_rx("first 256 bytes kept", 1, 1, b[0:255]); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  wr(1, A_T_CTRL, 32'h2_0001); #2us; do rd(1, A_T_MSG, v); while (v[31]);
  put_tx(1, 1, '{8'h21, 8'h22, 8'h23, 8'h24}); wr(1, A_T_TX_MSG, 8); #1us; cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), 32'h0008_0000); resp(0, "read with missing data", 2, 0, 4); get_rx("available bytes", 0, 0, '{8'h21, 8'h22, 8'h23, 8'h24}); tmsg("underflow entry", 1, 1, 4, 0, 4); rd(1, A_T_IRQ_RAW, v); chk("underflow event", v[11], $sformatf("%h", v));
  wr(1, A_T_CTRL, 32'h3_0001); #2us; put_tx(1, 1, '{8'h31, 8'h32, 8'h33, 8'h34, 8'h35, 8'h36}); wr(1, A_T_TX_MSG, 6); #1us; cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0002_0000); resp(0, "read ended by the controller", 3, 0, 2); get_rx("two bytes", 0, 0, '{8'h31, 8'h32}); tmsg("early end entry", 1, 1, 5, 0, 2);
  wr(1, A_T_CTRL, 32'h3_0001); #2us; mon.q.delete();
  cmd(0, c_reg(4, 0, 0, 5, 0, 0, 1), 32'h0001_0000); resp(0, "entry without an address refused", 4, 10, 0); resume(0);
  cmd(0, c_daa(5, 8'h07, 15, 3, 1), 0); resp(0, "table range exceeded refused", 5, 10, -1); resume(0);
  cmd(0, c_reg(6, 0, 0, 0, 7, 0, 1), 32'h0001_0000); resp(0, "reserved mode refused", 6, 10, 0); resume(0);
  cmd(0, {24'h80000F, 8'h07}, 0); resp(0, "unknown internal command refused", 0, 10, -1); resume(0); chk("refused commands make no bus traffic", mon.q.size() == 0, $sformatf("%0d", mon.q.size()));
  // version 1.0 has no HDR-DDR in this IP; the version changes only while the bus is off
  wr(0, A_HC_RST, 32'h8); lines_on = 0; wr(0, A_HC_CTRL, 0); poll(0, A_HC_CTRL, 32'h8000_0000, 0, 50, ok); lines_on = 0; wr(0, A_CONFIG, 32'h10); rd(0, A_CONFIG, v); eq("effective version", v[9:8], 0);
  wr(0, A_HC_CTRL, 32'h8000_0000); poll(0, A_HC_STATE, 4, 4, 100, ok); lines_on = 1; mon.q.delete(); #5us; cmd(0, c_reg(7, 1, 8'h11, 0, 6, 0, 1), 32'h0002_0000); resp(0, "HDR-DDR refused in version 1.0", 7, 10, 0); resume(0);
  put_tx(0, 0, '{8'h44}); cmd(0, c_reg(8, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, "SDR write in version 1.0", 8, 0, 1); tk("frame", '{S, hd(W0,0), dw(8'h44), P}); tmsg("entry", 1, 0, 0, 0, 1);
endtask
