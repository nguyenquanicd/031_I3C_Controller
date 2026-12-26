// Test ID, priority: T29, high. Purpose: HDR-DDR, HDR-BT, reset pattern of an independent controller model against the design as target.
// Specification trace: REQ-FUNC-004, REQ-FUNC-006, REQ-FUNC-007, TEST-007, TEST-008, TEST-022; CFG-FULL. Expected behaviour: I3C Basic v1.2 sections 6.2, 6.4, 4.3.10.
// Sequence: assignment -> DDR writes and reads -> early end, wrong parity, wrong checksum, two messages with a restart -> BT with both checksums and errors -> HDR mode that the design does not have -> reset pattern with and without RSTACT, near miss.
// Oracle: rc computes and checks every checksum and all framing; data and entries are compared with the registers of the design.
// Checks: data, entry codes, error numbers, recovery at the exit pattern, reset events, no violation, no contention.
// Config: design B is target, the model rc is the controller; HDR-DDR and HDR-BT enabled in B. Reset before the first access.
// Defect: CRC-32 selection of the header ignored (fault 29 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 29 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t29_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t29_ref_tgt_hdr;
  logic ok, nk, en, cr; logic [31:0] v; logic [7:0] b[], cm[4]; logic [15:0] w[$], x[$]; bq_t q, r, z; int n, st; int dl[5] = '{1, 2, 3, 16, 32}, bl[7] = '{2, 4, 30, 32, 34, 64, 100}; tname = "T29"; z = {}; ref_ctrl(32'hD); ref_wake(); ref_ctrl_daa();
  for (int i = 0; i < 10; i++) begin
    n = dl[i % 5]; w = {}; b = new[2*n]; for (int k = 0; k < n; k++) begin w.push_back(16'($urandom)); b[2*k] = w[k][15:8]; b[2*k+1] = w[k][7:0]; end
    rc.ddr_write(DA0, 7'h15 + 7'(i), w, nk, 0, 0); chk($sformatf("DDR write of %0d words", n), !nk); #1us; tmsg("DDR write entry", 1, 4, 0, 0, 2*n); rd(1, A_T_CMD, v); chk("DDR command", v[6:0] == 7'h15 + 7'(i) || v[14:8] == 7'h15 + 7'(i), $sformatf("%h", v)); get_rx("DDR write data", 1, 1, b);
    foreach (b[k]) b[k] = ~b[k]; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 2*n); #1us; rc.ddr_read(DA0, 7'h25, 64, x, nk, cr, en); ok = x.size() == n; foreach (x[k]) if (ok && x[k] != ~w[k]) ok = 0; chk($sformatf("DDR read of %0d words", n), !nk && cr && en && ok, $sformatf("nack %b crc %b ended %b words %0d", nk, cr, en, x.size())); #1us; tmsg("DDR read entry", 1, 5, 0, 0, 2*n);
  end
  ref_ok("REF after DDR");
  b = new[16]; foreach (b[k]) b[k] = 8'(k + 8'h30); put_tx(1, 1, b); wr(1, A_T_TX_MSG, 16); #1us; rc.ddr_read(DA0, 7'h26, 2, x, nk, cr, en); chk("DDR read ended by the controller", !nk && !en && x.size() == 2, $sformatf("words %0d ended %b", x.size(), en)); #1us; rd(1, A_T_MSG, v); chk("early end entry", v[31] && v[27:24] == 5 && v[30:28] == 5, $sformatf("%h", v)); wr(1, A_T_CTRL, 32'h3_000D); #3us; do rd(1, A_T_MSG, v); while (v[31]);
  rc.nack_sr_retry = 0; rc.ddr_read(DA0, 7'h27, 2, x, nk, cr, en); chk("DDR read without data refused", nk); rc.nack_sr_retry = 1; do rd(1, A_T_MSG, v); while (v[31]);
  w = '{16'h1234, 16'h5678}; rc.ddr_write(DA0, 7'h31, w, nk, 1, 0); #1us; ent("DDR wrong checksum", 4, 2); ref_flush(32'hD); rc.ddr_write(DA0, 7'h32, w, nk, 0, 1); #1us; ent("DDR wrong parity", 4, 1); ref_flush(32'hD); rc.ddr_write(7'h55, 7'h33, w, nk, 0, 0); #1us; rd(1, A_T_MSG, v); chk("DDR write to a foreign address makes no entry", !v[31], $sformatf("%h", v));
  // two messages in one HDR frame
  rc.hdr_enter(0, nk); rc.ddr_wr_msg(DA0, 7'h34, w, nk); chk("first DDR message", !nk); rc.hdr_restart(); w = '{16'h9ABC}; rc.ddr_wr_msg(DA0, 7'h35, w, nk); chk("message after the HDR restart", !nk); rc.hdr_exit(); #1us; tmsg("entry 1", 1, 4, 0, 0, 4); tmsg("entry 2", 1, 4, 0, 0, 2); get_rx("data 1", 1, 1, '{8'h12, 8'h34, 8'h56, 8'h78}); get_rx("data 2", 1, 1, '{8'h9A, 8'hBC}); ref_ok("REF after the restart");
  ref_flush(32'hD);
  // HDR-BT
  for (int i = 0; i < 14; i++) begin
    n = bl[i % 7]; q = {}; repeat (n) q.push_back(8'($urandom)); q2b(q, b); cm = '{8'h55, 8'(i), 8'h02, 8'h03};
    rc.bt_write(DA0, cm, q, i >= 7, 0, st); chk($sformatf("BT write of %0d", n), st == 0, $sformatf("status %0d", st)); #1us; tmsg("BT write entry", 1, 6, 0, 0, n); rd(1, A_T_CMD, v); eq("BT command", v, {8'h03, 8'h02, 8'(i), 8'h55}); get_rx("BT write data", 1, 1, b);
    foreach (b[k]) begin b[k] = ~b[k]; q[k] = b[k]; end put_tx(1, 1, b); wr(1, A_T_TX_MSG, n); #1us; rc.bt_read(DA0, cm, 200, i >= 7, r, st); chk($sformatf("BT read of %0d", n), st == 0 && qeq(q, r), $sformatf("status %0d %s", st, qs(r))); #1us; tmsg("BT read entry", 1, 7, 0, 0, n);
  end
  ref_ok("REF after BT");
  rc.bt_write(DA0, cm, '{8'h1, 8'h2}, 0, 1, st); chk("BT wrong checksum not confirmed", st == 3, $sformatf("%0d", st)); #1us; ent("BT wrong checksum entry", 6, 2); ref_flush(32'hD); rc.inj_bt_hpar = 1; rc.bt_write(DA0, cm, '{8'h1, 8'h2}, 0, 0, st); rc.inj_bt_hpar = 0; chk("BT header with wrong parity refused", st == 1, $sformatf("%0d", st)); ref_flush(32'hD); rc.bt_write(DA0, cm, '{8'h3, 8'h4}, 1, 0, st); chk("BT write afterwards", st == 0); #1us; tmsg("entry", 1, 6, 0, 0, 2); get_rx("data", 1, 1, '{8'h3, 8'h4});
  // a mode the design does not have: it waits for the exit pattern
  rc.hdr_enter(1, nk); repeat (24) rc.bt_tx(8'h31); rc.hdr_exit(); #1us; rc.priv_write(DA0, '{8'h66}, 1, nk); chk("SDR after an unknown HDR mode", !nk); #1us; tmsg("entry", 1, 0, 0, 0, 1); get_rx("data", 1, 1, '{8'h66}); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  // reset pattern
  rc.target_reset(1); #2us; rd(1, A_T_IRQ_RAW, v); eq("peripheral reset event", v[9:8], 1); wr(1, A_T_RST, 32'h8000_0000); wr(1, A_T_IRQ_RAW, 32'h3FFF); rc.target_reset(0); #2us; rd(1, A_T_IRQ_RAW, v); eq("RSTACT 0: no reset", v[9:8], 0); rc.target_reset(2); #2us; rd(1, A_T_IRQ_RAW, v); eq("whole target reset event", v[9:8], 2); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  rc.inj_rst_edges = 12; rc.target_reset(-1); rc.inj_rst_edges = 14; #2us; rd(1, A_T_IRQ_RAW, v); eq("12 edges: no reset", v[9:8], 0); rc.target_reset(-1); #2us; rd(1, A_T_IRQ_RAW, v); chk("14 edges: reset", |v[9:8], $sformatf("%h", v)); ref_ok();
endtask
task ref_flush(input logic [31:0] c); logic [31:0] v; wr(1, A_T_CTRL, 32'h3_0000 | c); #3us; do rd(1, A_T_MSG, v); while (v[31]); wr(1, A_T_IRQ_RAW, 32'h3FFF); endtask
