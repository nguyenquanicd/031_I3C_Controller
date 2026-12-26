// Test ID, priority: T14, high. Purpose: random private traffic with random clock ratios.
// Specification trace: REQ-FUNC-001, REQ-CLK-001, TEST-001, TEST-017; CFG-FULL; seed by +SEED.
// Sequence: random APB and target core clock -> 24 random writes and reads of 1 to 60 bytes at random data rates, with and without STOP.
// Oracle: scoreboard of the written data; response and message entry of every transfer.
// Checks: per transfer the response, the entry and the data; a last check that no entry is left.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; two target addresses, random clock periods from the seed. Reset before the first access.
// Defect: last, partly filled word of a read is not stored (fault 14 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 14 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t14_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t14_random;
  typedef struct {logic rnw, vt; logic [7:0] b[];} item_t;
  item_t sb[$], it; logic stop;
  logic ok, rnw, vt; logic [31:0] v; logic [7:0] b[]; int len, rate; tname = "T14"; void'($urandom(seed));
  t_apb = 1.7 + ($urandom_range(0, 180) / 10.0); t_corb = 1.667 + ($urandom_range(0, 33) / 10.0); $display("  APB period %0.1f ns, target core period %0.2f ns", t_apb, t_corb);
  // the time constants of B follow its own clock (11.2.1 IN04); only the 1 us tick matters for a target
  pair_up(32'h1, 1);
  for (int i = 0; i < 24; i++) begin
    rnw = 1'($urandom); vt = 1'($urandom); len = $urandom_range(1, 60); rate = $urandom_range(0, 4); b = new[len]; foreach (b[k]) b[k] = 8'($urandom);
    if (rnw) begin put_tx(1, 1, b); wr(1, A_T_TX_MSG, {15'h0, vt, 16'(len)}); #1us; end else put_tx(0, 0, b);
    stop = i == 23 || sb.size() == 3 || 1'($urandom);
    cmd(0, c_reg(i & 15, 0, 0, vt, rate, rnw, stop), {16'(len), 16'h0});
    resp(0, $sformatf("transfer %0d %s len %0d rate %0d", i, rnw ? "read" : "write", len, rate), i & 15, 0, len);
    if (rnw) get_rx("read data", 0, 0, b);
    it.rnw = rnw; it.vt = vt; it.b = b; sb.push_back(it);
    // the target sees the end of a message with the next repeated START or STOP: all entries are complete after a STOP
    if (stop) begin #1us; while (sb.size() > 0) begin it = sb.pop_front(); tmsg("entry", 1, it.rnw, 0, it.vt, it.b.size()); if (!it.rnw) get_rx("write data", 1, 1, it.b); end end
  end
  #5us; rd(1, A_T_LVL, v); eq("no entry and no data left", v & 32'hF_00FF, 0); chk("bus is free", scl && sda);
endtask
