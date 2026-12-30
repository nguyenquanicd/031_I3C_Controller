// Test ID, priority: T41, high. Purpose: the design as target of a controller of another vendor (CHIPS Alliance), so that a shared misreading of the standard can be seen.
// Specification trace: REQ-FUNC-004, REQ-FUNC-008, REQ-FUNC-011. Build: CA_F and +define+I3C_CA; not part of the default build.
// Sequence: ENTDAA -> identity -> writes and reads of 1 to 64 bytes -> DISEC and ENEC -> interrupt with payload.
// Oracle: the queues of the foreign controller and the registers of the design.
// Checks: identity, address, data both ways, lengths, codes, no contention.
// Config: the CHIPS Alliance core is the controller, design B is the target, design A is off. Reset before the first access.
// Defect: interrupt without its mandatory byte (result in logs/negative.md).
// Replay: sim.exe +TEST=41 +SEED=1. Any failed check, assertion or time-out makes the run fail.
// Waveform: full dump with +WAVE; no file in waveforms_sim, because the build needs the vendor core.
task ca_resp(input string id, input int tid, input int len);
  logic [31:0] v; ca.resp(v, 400); chk(id, v != '1 && v[31:28] == 0 && v[27:24] == 4'(tid) && (len < 0 || v[15:0] == 16'(len)), $sformatf("response %h", v));
endtask
int f_len = 0, f_max = 0, f_high = 0;
task t41_ext_ctrl;
  logic ok; logic [31:0] v, w; logic [7:0] b[]; int n; int len[8] = '{1, 2, 3, 4, 5, 8, 17, 64}; tname = "T41"; f_len = 0; f_max = 0; f_high = 0;
  // The foreign core leaves push-pull about 6 of its clocks (18 ns) after the SCL fall, when the target already acknowledges.
  // This overlap is accepted only with SCL low and below 20 ns; the length is measured here.
  fork begin : fm forever begin @(posedge clk_a); if (c_fight > 0) begin f_len++; if (scl) f_high++; if (f_len > f_max) f_max = f_len; end else f_len = 0; end end join_none
  reset_all(); chk_off = 1; tgt_id(1, 7'h2A, 32'h1, 0); ca.power_on(); lines_on = 1; ca.hwr(12'h400, dat(DA0, 7'h2A, 3'b001, 0)); ca.hwr(12'h404, 0); #250us;
  ca.cmd(c_daa(1, 8'h07, 0, 1, 1), 0); ca_resp("ENTDAA", 1, -1); #1us; rd(1, A_T_ADDR, v); eq("dynamic address of the design", v[23:16], {1'b1, DA0});
  ca.hrd(12'h800, v); ca.hrd(12'h804, w); 
  // The core keeps the first two received bytes in the second word (flow_active.sv:1378)
  eq("identity, first two bytes", w[15:0], 16'h04B2); eq("identity, last four bytes", v, 32'h1234_5678); ca.hrd(12'h808, v); $display("  BCR/DCR %h", v); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  foreach (len[i]) begin
    n = len[i]; b = new[n]; foreach (b[k]) b[k] = 8'($urandom);
    for (int k = 0; k < n; k += 4) begin w = 0; for (int j = 0; j < 4 && k + j < n; j++) w[8*j +: 8] = b[k+j]; ca.hwr(12'h088, w); end
    ca.cmd(c_reg(2, 0, 0, 0, 0, 0, 1), {16'(n), 16'h0}); ca_resp($sformatf("write of %0d", n), 2, -1); #2us; tmsg("write entry", 1, 0, 0, 0, n); get_rx("write data", 1, 1, b);
    foreach (b[k]) b[k] = 8'($urandom); put_tx(1, 1, b); wr(1, A_T_TX_MSG, 32'(n)); #2us;
    ca.cmd(c_reg(3, 0, 0, 0, 0, 1, 1), {16'(n), 16'h0}); ca_resp($sformatf("read of %0d", n), 3, n); ok = 1;
    for (int k = 0; k < n; k++) begin if (k % 4 == 0) ca.hrd(12'h088, w); if (w[8*(k%4) +: 8] != b[k]) ok = 0; end chk("read data", ok); #1us; tmsg("read entry", 1, 1, 0, 0, n);
  end
  ca.cmd(c_imm(4, 1, 8'h01, 0, 0, 1, 1), 32'h0000_000B); ca_resp("DISEC broadcast", 4, -1); #1us; rd(1, A_T_STS, v); eq("events off", v[5:3], 0);
  ca.cmd(c_imm(5, 1, 8'h00, 0, 0, 1, 1), 32'h0000_0001); ca_resp("ENEC broadcast", 5, -1); #1us; rd(1, A_T_STS, v); eq("interrupts on", v[5:3], 1);
  wr(1, A_T_REQ_DAT, 32'h0000_BBAA); wr(1, A_T_REQ, {8'h5C, 5'h0, 3'd2, 6'h0, 2'd0, 8'h01}); poll(1, A_T_REQ_STS, 32'h71, 32'h10, 200, ok); chk("interrupt accepted", ok); #5us;
  ca.hrd(12'h08C, v); ca.hrd(12'h08C, w); $display("  IBI status %h data %h", v, w); eq("interrupt address", v[15:8], {DA0, 1'b1}); eq("interrupt payload", w[23:0], 24'hBB_AA5C);
  chk("no bus error of the host interface", ca.n_axi_err == 0, $sformatf("%0d", ca.n_axi_err)); disable fm;
  $display("  hand-over overlaps %0d, longest %0d samples", n_fight, f_max);
  chk("overlap only with SCL low and below 20 ns", f_high == 0 && f_max * 1.667 < 20.0, $sformatf("%0d high, longest %0d samples", f_high, f_max));
  if (f_high == 0 && f_max * 1.667 < 20.0) n_fight = 0;
  lines_on = 0; ca.en = 0;
endtask
