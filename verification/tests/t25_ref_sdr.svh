// Test ID, priority: T25, high. Purpose: the design as controller of two independent target models: assignment, private transfers, common commands.
// Specification trace: REQ-FUNC-001, REQ-FUNC-008, TEST-001; CFG-FULL. Expected behaviour of the bus: I3C Basic v1.2, by the models rt0 and rt1.
// Sequence: ENTDAA with arbitration -> writes and reads of 1 to 100 bytes at 8 and 12 ns target delay -> early ends -> refusal and retry -> CCCs -> groups -> RSTDAA -> new assignment.
// Oracle: the records and the state of the models are compared with the software side of the design; the models check timing and framing.
// Checks: identities, order of assignment, data both ways, lengths, limits, identity reads, status, address change, no violation, no contention.
// Config: design A is controller, the models rt0 and rt1 are the targets, design B is off; no address assigned before the test. Reset before the first access.
// Defect: inverted address in ENTDAA (fault 25 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 25 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t25_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t25_ref_sdr;
  logic ok; logic [31:0] v; logic [7:0] b[]; bq_t q, z; int len[7] = '{1, 2, 3, 4, 17, 64, 100}; tname = "T25"; z = {}; ref_targets(); ref_assign();
  rd(0, A_DCT_PIDH, v); eq("identity of rt1, high part", v, RPID1[47:16]); rd(0, A_DCT_PIDL, v); eq("identity of rt1, low part", v[15:0], RPID1[15:0]); rd(0, A_DCT_CHAR, v); eq("characteristics of rt1", v[15:0], 16'h2622);
  rd(0, A_DCT_PIDH+16'h10, v); eq("identity of rt0, high part", v, RPID0[47:16]); rd(0, A_DCT_CHAR+16'h10, v); eq("characteristics of rt0", v[15:0], 16'h6611); rt_clear();
  for (int i = 0; i < 14; i++) begin
    int n; n = len[i % 7]; rt0.tsco = i < 7 ? 8.0 : 12.0; rt1.tsco = rt0.tsco; b = new[n]; q = {}; foreach (b[k]) begin b[k] = 8'($urandom); q.push_back(b[k]); end
    put_tx(0, 0, b); cmd(0, c_reg(1, 0, 0, i & 1, 0, 0, 1), {16'(n), 16'h0}); resp(0, $sformatf("write of %0d", n), 1, 0, n); #1us;
    rrec("model received the write", (i & 1) ? 0 : 1, 0, k_priv((i & 1) ? DB1 : DB0, 0), 0, q);
    foreach (b[k]) b[k] = ~b[k]; q = {}; foreach (b[k]) q.push_back(b[k]); if (i & 1) rt0.tx_data = q; else rt1.tx_data = q;
    cmd(0, c_reg(2, 0, 0, i & 1, 0, 1, 1), {16'(n), 16'h0}); resp(0, $sformatf("read of %0d", n), 2, 0, n); get_rx("read data", 0, 0, b); #1us;
    ok = (i & 1) ? (rt0.rx_len.size() == 1 && rt0.rx_len[0] == n) : (rt1.rx_len.size() == 1 && rt1.rx_len[0] == n); chk("model sent all bytes", ok); rt_clear();
  end
  rt_none("no other traffic at the targets"); ref_ok("REF after private transfers");
  rt1.tx_data = '{8'h11, 8'h22, 8'h33}; cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0008_0000); resp(0, "read ended by the target", 3, 0, 3); get_rx("short data", 0, 0, '{8'h11, 8'h22, 8'h33}); #1us; rt_clear();
  rt1.tx_data = '{8'hA1, 8'hA2, 8'hA3, 8'hA4, 8'hA5}; cmd(0, c_reg(4, 0, 0, 0, 0, 1, 1), 32'h0002_0000); resp(0, "read ended by the controller", 4, 0, 2); get_rx("two bytes", 0, 0, '{8'hA1, 8'hA2}); #1us;
  chk("model saw the end by the controller", rt1.rx_stat.size() == 1 && rt1.rx_stat[0] == 2, $sformatf("%0d", rt1.rx_stat.size() > 0 ? rt1.rx_stat[0] : -1)); rt1.tx_data = {}; rt_clear();
  rt1.nack_n = 1; wr(0, A_DAT, dat(DB0, 0, 3'b001, 0) | 32'h2000_0000); put_tx(0, 0, '{8'h5C}); cmd(0, c_reg(5, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, "write after one refusal", 5, 0, 1); #1us; rrec("refused try", 1, 0, k_priv(DB0, 0), 1, z); rrec("second try", 1, 0, k_priv(DB0, 0), 0, '{8'h5C}); rt_clear();
  // identity and status reads
  cmd(0, c_reg(6, 1, 8'h8D, 1, 0, 1, 1), 32'h0006_0000); resp(0, "GETPID", 6, 0, 6); get_rx("GETPID data", 0, 0, '{8'h05, 8'hA6, 8'h11, 8'h22, 8'h33, 8'h44});
  cmd(0, c_reg(7, 1, 8'h8E, 0, 0, 1, 1), 32'h0001_0000); resp(0, "GETBCR", 7, 0, 1); get_rx("GETBCR data", 0, 0, '{8'h26}); cmd(0, c_reg(8, 1, 8'h8F, 1, 0, 1, 1), 32'h0001_0000); resp(0, "GETDCR", 8, 0, 1); get_rx("GETDCR data", 0, 0, '{8'h11});
  rt0.stat_vendor = 8'h9E; rt0.stat_pend = 4'h6; cmd(0, c_reg(9, 1, 8'h90, 1, 0, 1, 1), 32'h0002_0000); resp(0, "GETSTATUS", 9, 0, 2); get_rx("GETSTATUS data", 0, 0, '{8'h9E, 8'h06});
  cmd(0, c_reg(10, 1, 8'h94, 1, 0, 1, 1), 32'h0002_0000); resp(0, "GETMXDS", 10, 0, 2); get_rx("GETMXDS data", 0, 0, '{8'h08, 8'h00}); cmd(0, c_reg(11, 1, 8'h95, 1, 0, 1, 1), 32'h0004_0000); resp(0, "GETCAPS", 11, 0, 4); get_rx("GETCAPS data", 0, 0, '{8'h09, 8'hF2, 8'h38, 8'h00});
  ref_ok("REF after direct reads");
  // settings
  cmd(0, c_imm(1, 1, 8'h09, 0, 0, 2, 1), 32'h0000_4001); resp(0, "SETMWL broadcast", 1, 0, -1); #1us; chk("write limit in both models", rt0.mwl == 16'h0140 && rt1.mwl == 16'h0140, $sformatf("%h %h", rt0.mwl, rt1.mwl));
  cmd(0, c_imm(2, 1, 8'h8A, 1, 0, 3, 1), 32'h0010_0001); resp(0, "SETMRL direct", 2, 0, -1); #1us; chk("read limit in rt0 only", rt0.mrl == 16'h0100 && rt0.ibi_max == 8'h10 && rt1.ibi_max == 0, $sformatf("%h %h %h", rt0.mrl, rt0.ibi_max, rt1.ibi_max));
  cmd(0, c_reg(3, 1, 8'h8B, 1, 0, 1, 1), 32'h0002_0000); resp(0, "GETMWL", 3, 0, 2); get_rx("GETMWL data", 0, 0, '{8'h01, 8'h40});
  cmd(0, c_imm(4, 1, 8'h01, 0, 0, 1, 1), 32'h0000_000B); resp(0, "DISEC broadcast", 4, 0, -1); #1us; chk("events off in both models", {rt0.ibi_en, rt0.crr_en, rt0.hj_en, rt1.ibi_en, rt1.crr_en, rt1.hj_en} == 0);
  cmd(0, c_imm(5, 1, 8'h80, 0, 0, 1, 1), 32'h0000_0001); resp(0, "ENEC direct", 5, 0, -1); #1us; chk("interrupts on in rt1 only", rt1.ibi_en && !rt0.ibi_en); cmd(0, c_imm(6, 1, 8'h03, 0, 0, 0, 1), 0); resp(0, "ENTAS1 broadcast", 6, 0, -1); #1us; chk("activity state", rt0.act_state == 1 && rt1.act_state == 1);
  // groups
  cmd(0, c_imm(7, 1, 8'h9B, 0, 0, 1, 0), {24'h0, 7'h61, 1'b0}); cmd(0, c_imm(8, 1, 8'h9B, 1, 0, 1, 1), {24'h0, 7'h61, 1'b0}); resp(0, "SETGRPA rt1", 7, 0, -1); resp(0, "SETGRPA rt0", 8, 0, -1); #1us; chk("group in both models", rt0.grp_vld[0] && rt0.grp[0] == 7'h61 && rt1.grp_vld[0] && rt1.grp[0] == 7'h61); rt_clear();
  wr(0, A_DAT+16, dat(7'h61, 0, 0, 0)); put_tx(0, 0, '{8'hD7, 8'h2B}); cmd(0, c_reg(9, 0, 0, 2, 0, 0, 1), 32'h0002_0000); resp(0, "group write", 9, 0, 2); #1us; rrec("group data in rt0", 0, 0, k_priv(7'h61, 0), 0, '{8'hD7, 8'h2B}); rrec("group data in rt1", 1, 0, k_priv(7'h61, 0), 0, '{8'hD7, 8'h2B});
  cmd(0, c_imm(10, 1, 8'h2C, 0, 0, 0, 1), 0); resp(0, "RSTGRPA", 10, 0, -1); #1us; chk("groups gone", rt0.grp_vld == 0 && rt1.grp_vld == 0);
  // address change, reset, assignment by the static address, rejected address
  cmd(0, c_imm(11, 1, 8'h88, 0, 0, 1, 1), {24'h0, 7'h45, 1'b0}); resp(0, "SETNEWDA", 11, 0, -1); #1us; chk("new address in rt1", rt1.da_vld && rt1.da == 7'h45, $sformatf("%h", rt1.da));
  cmd(0, c_imm(12, 1, 8'h06, 0, 0, 0, 1), 0); resp(0, "RSTDAA", 12, 0, -1); #1us; chk("no address left", !rt0.da_vld && !rt1.da_vld);
  rt0.sa = 7'h2A; rt0.sa_vld = 1; wr(0, A_DAT+8, dat(DB1, 7'h2A, 3'b001, 0)); cmd(0, c_daa(13, 8'h87, 1, 1, 1), 0); resp(0, "SETDASA", 13, 0, -1); #1us; chk("rt0 has its address by SETDASA", rt0.da_vld && rt0.da == DB1, $sformatf("%b %h", rt0.da_vld, rt0.da));
  rt1.daa_wrong_ack = 1; cmd(0, c_daa(14, 8'h07, 0, 1, 1), 0); resp(0, "ENTDAA with one refused address", 14, 0, -1); #1us; chk("rt1 has its address after the refusal", rt1.da_vld && rt1.da == DB0, $sformatf("%b %h", rt1.da_vld, rt1.da));
  put_tx(0, 0, '{8'h77}); rt_clear(); cmd(0, c_reg(15, 0, 0, 1, 0, 0, 1), 32'h0001_0000); resp(0, "write at the end", 15, 0, 1); #1us; rrec("data at the end", 0, 0, k_priv(DB1, 0), 0, '{8'h77}); ref_ok();
endtask
