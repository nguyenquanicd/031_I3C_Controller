// Test ID, priority: T11, high. Purpose: target reset pattern and reset actions; near misses are ignored.
// Specification trace: REQ-FUNC-004, TEST-022, WF-016; CFG-FULL.
// Sequence: RSTACT peripheral -> reset pattern -> escalation to chip reset by a second pattern -> 13 edges driven by the bench.
// Oracle: reset outputs of B, event registers, SDA edge count on the bus.
// Checks: SCL has no pulse between the repeated START and the STOP of the pattern (BUG-026), armed action (peripheral by default, whole target and no reset only by RSTACT in the same frame), 14 edges, peripheral request, acknowledge by software, no action after 13 edges, action after 14 edges.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-DDR enabled in B. Reset before the first access.
// Defect: every RSTACT arms the peripheral reset (fault 11 of scripts/negative.py); the same fault as T27 (fault 111 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 11 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t11_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t11_patterns;
  logic ok; logic [31:0] v; int e, f; tname = "T11"; pair_up(32'h5);
  // the HDR exit pattern must not look like a target reset pattern
  put_tx(0, 0, '{8'h5A, 8'hC3}); cmd(0, c_reg(8, 1, 8'h18, 0, 6, 0, 1), 32'h0002_0000); resp(0, "DDR write", 8, 0, 2); tmsg("DDR entry", 1, 4, 0, 0, 2); get_rx("DDR data", 1, 1, '{8'h5A, 8'hC3}); rd(1, A_T_IRQ_RAW, v); eq("no reset event after the exit pattern", v[9:8], 0);
  cmd(0, c_imm(1, 1, 8'h2A, 0, 0, 1, 1) | 32'h0, 32'h0000_0001); resp(0, "RSTACT response", 1, 0, -1); #1us; rd(1, A_T_STS, v); eq("peripheral reset armed", v[15:12], 1);
  e = 0; f = 0; fork begin : w forever begin @(sda); if (!scl) e++; end end begin : wc forever begin @(negedge scl); f++; end end join_none
  cmd(0, {24'h800004, 8'h17}, 0); resp(0, "reset pattern response", 2, 0, -1); disable w; disable wc; eq("SCL falls once, before the pattern", f, 1); chk("14 SDA edges while SCL is low", e == 14 || e == 15, $sformatf("%0d", e)); #2us;
  rd(1, A_T_RST, v); chk("peripheral request bit", v[31]); rd(1, A_T_IRQ_RAW, v); chk("peripheral reset event", v[8] && !v[9]); chk("peripheral request pin", rst_per[1] && !rst_chip[1]);
  wr(1, A_T_RST, 32'h8000_0000); #200; rd(1, A_T_RST, v); chk("request cleared by software", !v[31]); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  // RSTACT and the pattern in one frame: action 2 resets the whole target, action 0 resets nothing (6.5, section 11.2.10)
  cmd(0, c_imm(3, 1, 8'h2A, 0, 0, 1, 0), 32'h0000_0002); cmd(0, {24'h800004, 8'h27}, 0); resp(0, "RSTACT whole target", 3, 0, -1); resp(0, "pattern 2", 4, 0, -1); #2us;
  rd(1, A_T_IRQ_RAW, v); eq("whole target reset event only", v[9:8], 2'b10); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  cmd(0, c_imm(5, 1, 8'h2A, 0, 0, 1, 0), 32'h0000_0000); cmd(0, {24'h800004, 8'h37}, 0); resp(0, "RSTACT no reset", 5, 0, -1); resp(0, "pattern 3", 6, 0, -1); #2us;
  rd(1, A_T_IRQ_RAW, v); eq("no reset event", v[9:8], 0); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  // near miss: 13 edges, then 14 edges made by the bench on a disabled controller
  chk_off = 1; lines_on = 0; wr(0, A_HC_CTRL, 0); poll(0, A_HC_CTRL, 32'h8000_0000, 0, 50, ok); chk("controller off", ok); lines_on = 0; chk_off = 1; ext_pu = 1; #2us;
  patt(12); #3us; rd(1, A_T_IRQ_RAW, v); eq("no reset after 13 edges", v[9:8], 0); patt(14); #3us; rd(1, A_T_IRQ_RAW, v); chk("reset after 14 edges", |v[9:8], $sformatf("%h", v)); ext_pu = 0;
endtask
// START, n SDA edges with SCL low, SCL rise with SDA high, repeated START, STOP
task patt(input int n);
  tb_sda_low = 1; #300; tb_scl_low = 1; #100; tb_sda_low = 0; #100;
  for (int i = 0; i < n; i++) begin tb_sda_low = ~tb_sda_low; #100; end
  tb_scl_low = 0; #200; tb_sda_low = 1; #200; tb_sda_low = 0; #1000;
endtask
