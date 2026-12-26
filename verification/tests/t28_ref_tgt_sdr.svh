// Test ID, priority: T28, high. Purpose: the design as target of an independent controller model: assignment, private transfers, common commands, errors.
// Specification trace: REQ-FUNC-004, REQ-FUNC-008, REQ-FUNC-011, TEST-004, TEST-009, TEST-012; CFG-FULL. Expected behaviour: I3C Basic v1.2 sections 4.3.2 to 4.3.8, by rc.
// Sequence: ENTDAA with one wrong parity -> writes and reads of 1 to 100 bytes with and without 7E header -> early ends -> direct and broadcast CCCs -> unknown codes -> groups -> parity errors -> abort inside a byte.
// Oracle: rc measures the output delay and framing of the design; data and answers are compared with the registers.
// The model offers a refused address once more, so two addresses need three rounds.
// Checks: identities, data, message entries, CCC answers, refusals, errors of type 1, recovery, no violation, no contention.
// Config: design B is target, the model rc is the controller; two target addresses. Reset before the first access.
// Defect: parity of the assigned address is not checked (fault 28 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 28 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t28_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t28_ref_tgt_sdr;
  logic ok, nk, en; logic [31:0] v; logic [7:0] b[]; bq_t q, r, z; int n; int len[7] = '{1, 2, 3, 4, 17, 64, 100}; tname = "T28"; z = {};
  ref_ctrl(32'h1, 1); ref_wake(); rc.inj_daa_par = 1; ref_ctrl_daa_retry(); rc.inj_daa_par = 0; ref_ok("REF after the assignment");
  for (int i = 0; i < 14; i++) begin
    n = len[i % 7]; q = {}; repeat (n) q.push_back(8'($urandom)); q2b(q, b); rc.priv_write((i & 1) ? DA1 : DA0, q, i >= 7, nk); chk($sformatf("write of %0d acknowledged", n), !nk); #1us; tmsg("write entry", 1, 0, 0, i & 1, n); get_rx("write data", 1, 1, b);
    q = {}; repeat (n) q.push_back(8'($urandom)); q2b(q, b); put_tx(1, 1, b); wr(1, A_T_TX_MSG, {15'h0, 1'(i), 16'(n)}); #1us; rc.priv_read((i & 1) ? DA1 : DA0, 200, i >= 7, r, nk, en); chk($sformatf("read of %0d", n), !nk && en && qeq(q, r), qs(r)); #1us; tmsg("read entry", 1, 1, 0, i & 1, n);
  end
  ref_ok("REF after private transfers");
  put_tx(1, 1, '{8'h61, 8'h62, 8'h63, 8'h64}); wr(1, A_T_TX_MSG, 4); #1us; rc.priv_read(DA0, 2, 1, r, nk, en); chk("read ended by the controller", !nk && !en && qeq(r, '{8'h61, 8'h62}), qs(r)); #1us; tmsg("early end entry", 1, 1, 5, 0, 2); wr(1, A_T_CTRL, 32'h3_0001); #3us;
  rc.nack_sr_retry = 0; rc.priv_read(DA0, 4, 1, r, nk, en); chk("read without data refused", nk); rc.priv_write(7'h55, '{8'h1}, 1, nk); chk("foreign address refused", nk); rc.nack_sr_retry = 1; do rd(1, A_T_MSG, v); while (v[31]); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  // direct reads
  get(8'h8D, 0, 0, '{8'h04, 8'hB2, 8'h12, 8'h34, 8'h56, 8'h78}, "GETPID"); get(8'h8E, 0, 0, '{8'h26}, "GETBCR"); get(8'h8F, 0, 0, '{8'h11}, "GETDCR"); wr(1, A_T_GSTS, 32'h0000_5A05); #1us; get(8'h90, 0, 0, '{8'h5A, 8'h05}, "GETSTATUS");
  rc.ccc_bc(8'h09, '{8'h01, 8'h23}, nk); #1us; rd(1, A_T_MAX, v); eq("SETMWL broadcast", v[15:0], 16'h0123); get(8'h8B, 0, 0, '{8'h01, 8'h23}, "GETMWL"); rc.ccc_wr(8'h8A, 0, 0, DA0, '{8'h00, 8'h80, 8'h10}, nk); chk("SETMRL direct", !nk); #1us; get(8'h8C, 0, 0, '{8'h00, 8'h80, 8'h10}, "GETMRL");
  rc.ccc_rd(8'h95, 0, 0, DA0, 8, r, nk); chk("GETCAPS gives 2 to 4 bytes", !nk && r.size() >= 2 && r.size() <= 4, qs(r)); $display("  GETCAPS %s", qs(r)); rc.ccc_rd(8'h94, 0, 0, DA0, 8, r, nk); $display("  GETMXDS nack %b %s", nk, qs(r)); chk("GETMXDS answer has a legal length", nk || r.size() == 2 || r.size() == 5, qs(r));
  rc.ccc_rd(8'h95, 1, 8'h5A, DA0, 8, r, nk); chk("GETCAPS test pattern", !nk && qeq(r, '{8'hA5, 8'h5A, 8'hA5, 8'h5A}), {nk ? "NACK " : "", qs(r)});
  rc.ccc_bc(8'h01, '{8'h0B}, nk); #1us; rd(1, A_T_STS, v); eq("DISEC", v[5:3], 0); rc.ccc_wr(8'h80, 0, 0, DA0, '{8'h01}, nk); chk("ENEC acknowledged", !nk); #1us; rd(1, A_T_STS, v); eq("ENEC", v[5:3], 1);
  rc.ccc_wr(8'hE5, 0, 0, DA0, '{8'h01}, nk); chk("unknown vendor code refused", nk); rc.ccc_rd(8'hE6, 0, 0, DA0, 4, r, nk); chk("unknown direct read refused", nk); rc.ccc_bc(8'h6F, '{8'h01, 8'h02}, nk); chk("unknown broadcast accepted as a header", !nk); get(8'h8E, 0, 0, '{8'h26}, "GETBCR after unknown codes"); ref_ok("REF after CCCs");
  do rd(1, A_T_MSG, v); while (v[31]); wr(1, A_T_CTRL, 32'h3_0001); #3us;
  // groups, new address
  rc.ccc_wr(8'h9B, 0, 0, DA0, '{8'hC2}, nk); chk("SETGRPA acknowledged", !nk); #1us; rc.priv_write(7'h61, '{8'h5E, 8'h5F}, 1, nk); chk("group write acknowledged", !nk); #1us; tmsg("group entry", 1, 2, 0, 0, 2); get_rx("group data", 1, 1, '{8'h5E, 8'h5F}); rc.ccc_bc(8'h2C, z, nk); #1us; rc.priv_write(7'h61, '{8'h5E}, 1, nk); chk("group gone", nk);
  rc.setnewda(DA0, 7'h45, nk); chk("SETNEWDA", !nk); #1us; rc.priv_write(7'h45, '{8'h91}, 1, nk); chk("write to the new address", !nk); #1us; tmsg("entry", 1, 0, 0, 0, 1); get_rx("data", 1, 1, '{8'h91}); rc.setnewda(7'h45, DA0, nk); #1us;
  // errors: wrong parity in data, then normal use; STOP inside a byte
  rc.inj_par_byte = 1; rc.priv_write(DA0, '{8'h10, 8'h20, 8'h30}, 1, nk); rc.inj_par_byte = -1; #1us; rd(1, A_T_MSG, v); chk("parity error entry", v[31] && v[30:28] == 1 && v[27:24] == 0, $sformatf("%h", v)); rc.ccc_rd(8'h90, 0, 0, DA0, 2, r, nk); chk("GETSTATUS shows the protocol error", !nk && r.size() == 2 && r[1][5], qs(r)); rc.ccc_rd(8'h90, 0, 0, DA0, 2, r, nk); chk("GETSTATUS clears it", !nk && r.size() == 2 && !r[1][5], qs(r));
  wr(1, A_T_CTRL, 32'h3_0001); #3us; do rd(1, A_T_MSG, v); while (v[31]); rc.inj_abort_byte = 1; rc.priv_write(DA0, '{8'h71, 8'h72, 8'h73}, 1, nk); rc.inj_abort_byte = -1; #1us; rd(1, A_T_MSG, v); chk("write cut inside a byte keeps the whole byte", v[31] && v[15:0] == 1, $sformatf("%h", v)); wr(1, A_T_CTRL, 32'h3_0001); #3us; do rd(1, A_T_MSG, v); while (v[31]);
  rc.priv_write(DA0, '{8'h81, 8'h82}, 1, nk); chk("normal write afterwards", !nk); #1us; tmsg("entry afterwards", 1, 0, 0, 0, 2); get_rx("data afterwards", 1, 1, '{8'h81, 8'h82});
  rc.rstdaa(nk); #1us; rd(1, A_T_ADDR, v); eq("RSTDAA", v[23], 0); rc.setdasa(7'h2A, DA0, nk); chk("SETDASA", !nk); #1us; rd(1, A_T_ADDR, v); eq("address by SETDASA", v[23:16], {1'b1, DA0}); $display("  largest output delay %0.2f ns", rc.tsco_max_seen); ref_ok();
endtask
task ref_ctrl_daa_retry;
  logic [6:0] da[$]; int n; logic [63:0] id[$]; logic a[$]; logic [31:0] v; da = '{DA0, DA1}; rc.entdaa(da, n, id, a);
  chk("wrong parity is refused, then both assigned", a.size() == 3 && !a[0] && a[1] && a[2], $sformatf("%0d rounds, %0d addresses", a.size(), n)); if (id.size() == 3) chk("identities", id[1] == 64'h04B2_1234_5678_2611 && id[2] == 64'h04B2_1235_5678_2622, $sformatf("%h %h", id[1], id[2])); #1us;
  rd(1, A_T_ADDR, v); eq("address of target 0", v[23:16], {1'b1, DA0}); rd(1, A_T_ADDR+4, v); eq("address of target 1", v[23:16], {1'b1, DA1});
endtask
task automatic get(input logic [7:0] code, input logic hd, input logic [7:0] db, input bq_t e, input string id);
  bq_t r; logic nk; rc.ccc_rd(code, hd, db, DA0, 16, r, nk); chk({id, " answer"}, !nk && qeq(r, e), {nk ? "NACK " : "", qs(r)});
endtask
