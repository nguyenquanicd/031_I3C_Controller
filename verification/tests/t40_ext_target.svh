// Test ID, priority: T40, high. Purpose: the design as controller of a target of another vendor (NXP), so that a shared misreading of the standard can be seen.
// Specification trace: REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-008. Build: NXP_DIR and +define+I3C_NXP; not part of the default build.
// Sequence: ENTDAA -> writes and reads of the 16 registers -> direct reads of identity, limits and status -> event commands -> interrupt -> RSTDAA -> SETDASA.
// Oracle: the registers and the address of the NXP target, and its identity parameters.
// Checks: data both ways, lengths, address, codes, no contention.
// Config: design A is controller, the NXP core is the target, design B is off. Reset before the first access.
// Defect: even parity in place of odd parity of write data (result in logs/negative.md).
// Replay: sim.exe +TEST=40 +SEED=1. Any failed check, assertion or time-out makes the run fail.
// Waveform: full dump with +WAVE; no file in waveforms_sim, because the build needs the vendor core.
task t40_ext_target;
  logic ok, a; logic [31:0] v; logic [7:0] b[], e[]; int n, x; int dly[7] = '{0, 200, 500, 1000, 1500, 3000, 10000}; tname = "T40";
  reset_all(); nx.power_on(); wr(0, A_DAT, dat(DB0, 7'h2A, 3'b001, 0)); ctrl_on(0, 1); wr(0, A_QUE_THR, 32'h0110_0101); #5us;
  cmd(0, c_daa(1, 8'h07, 0, 1, 1), 0); resp(0, "ENTDAA of the NXP target", 1, 0, -1); #1us; chk("NXP target has the address", nx.da == {DB0, 1'b1}, $sformatf("%h", nx.da));
  rd(0, A_DCT_PH, v); eq("identity, high part", v, nx.PID[47:16]); rd(0, A_DCT_PL, v); eq("identity, low part", v[15:0], nx.PID[15:0]); rd(0, A_DCT_CH, v); eq("BCR and DCR", v[15:0], {8'h06, nx.DCR});
  for (int i = 0; i < 12; i++) begin
    x = $urandom_range(0, 15); n = $urandom_range(1, 16 - x); b = new[n + 1]; b[0] = 8'(x); for (int k = 1; k <= n; k++) b[k] = 8'($urandom);
    put_tx(0, 0, b); cmd(0, c_reg(2, 0, 0, 0, i % 5, 0, 1), {16'(n + 1), 16'h0}); resp(0, $sformatf("write of %0d at %0d", n, x), 2, 0, n + 1); #1us;
    ok = 1; for (int k = 0; k < n; k++) if (nx.wo[x + k] != b[k + 1]) ok = 0; chk("NXP registers hold the data", ok, $sformatf("%h", nx.wo));
    for (int k = 0; k < 16; k++) nx.ro[k] = 8'($urandom); put_tx(0, 0, '{8'(x)}); e = new[n]; foreach (e[k]) e[k] = nx.ro[x + k];
    cmd(0, c_reg(3, 0, 0, 0, i % 5, 0, 0), 32'h0001_0000); cmd(0, c_reg(4, 0, 0, 0, i % 5, 1, 1), {16'(n), 16'h0}); resp(0, "index", 3, 0, 1); resp(0, $sformatf("read of %0d at %0d", n, x), 4, 0, n); get_rx("read data", 0, 0, e); #1us;
  end
  // read ended by the target after register 15
  put_tx(0, 0, '{8'd12}); e = '{nx.ro[12], nx.ro[13], nx.ro[14], nx.ro[15]}; cmd(0, c_reg(3, 0, 0, 0, 0, 0, 0), 32'h0001_0000); cmd(0, c_reg(4, 0, 0, 0, 0, 1, 1), 32'h0008_0000); resp(0, "index", 3, 0, 1); resp(0, "read ended by the target", 4, 0, 4); get_rx("last four registers", 0, 0, e);
  cmd(0, c_reg(6, 1, 8'h8D, 0, 0, 1, 1), 32'h0006_0000); resp(0, "GETPID", 6, 0, 6); get_rx("GETPID data", 0, 0, '{nx.PID[47:40], nx.PID[39:32], nx.PID[31:24], nx.PID[23:16], nx.PID[15:8], nx.PID[7:0]});
  cmd(0, c_reg(7, 1, 8'h8F, 0, 0, 1, 1), 32'h0001_0000); resp(0, "GETDCR", 7, 0, 1); get_rx("GETDCR data", 0, 0, '{nx.DCR});
  cmd(0, c_reg(8, 1, 8'h8E, 0, 0, 1, 1), 32'h0001_0000); resp(0, "GETBCR", 8, 0, 1); get_rx("GETBCR data", 0, 0, '{8'h06});
  cmd(0, c_reg(9, 1, 8'h90, 0, 0, 1, 1), 32'h0002_0000); resp(0, "GETSTATUS", 9, 0, 2); get_rx("GETSTATUS data", 0, 0, '{8'h00, 8'h00});
  // this wrapper of NXP has no register for the write limit: SETMWL is acknowledged and GETMWL returns 0
  cmd(0, c_imm(1, 1, 8'h89, 0, 0, 2, 1), 32'h0000_4001); resp(0, "SETMWL direct", 1, 0, -1); cmd(0, c_reg(3, 1, 8'h8B, 0, 0, 1, 1), 32'h0002_0000); resp(0, "GETMWL", 3, 0, 2); get_rx("GETMWL data", 0, 0, '{8'h00, 8'h00});
  // interrupt requested at different times around the STOP of a frame
  foreach (dly[i]) begin
    cmd(0, c_reg(7, 1, 8'h8F, 0, 0, 1, 1), 32'h0001_0000); resp(0, "GETDCR before the interrupt", 7, 0, 1); get_rx("GETDCR data", 0, 0, '{nx.DCR}); #(dly[i] * 1ns);
    nx.req_ibi(8'(8'h30 + i), a, 60); chk($sformatf("interrupt %0d ns after the response", dly[i]), a); #2us; if (a) ibi_get("NXP interrupt", {DB0, 1'b1}, '{8'(8'h30 + i)});
  end
  // interrupt on, off and on again
  nx.req_ibi(8'h5C, a, 100); chk("NXP interrupt acknowledged", a); #2us; ibi_get("NXP interrupt", {DB0, 1'b1}, '{8'h5C});
  cmd(0, c_imm(4, 1, 8'h01, 0, 0, 1, 1), 32'h0000_0001); resp(0, "DISEC broadcast", 4, 0, -1); #1us; nx.req_ibi(8'h11, a, 20); chk("no interrupt after DISEC", !a);
  cmd(0, c_imm(5, 1, 8'h80, 0, 0, 1, 1), 32'h0000_0001); resp(0, "ENEC direct", 5, 0, -1); #1us; nx.req_ibi(8'hA7, a, 100); chk("interrupt after ENEC", a); #2us; ibi_get("second NXP interrupt", {DB0, 1'b1}, '{8'hA7});
  cmd(0, c_imm(6, 1, 8'h04, 0, 0, 0, 1), 0); resp(0, "ENTAS2 broadcast", 6, 0, -1); #1us; chk("activity state 2", nx.act == 2);
  cmd(0, c_imm(7, 1, 8'h06, 0, 0, 0, 1), 0); resp(0, "RSTDAA", 7, 0, -1); #1us; chk("address removed", !nx.da[0], $sformatf("%h", nx.da));
  cmd(0, c_daa(8, 8'h87, 0, 1, 1), 0); resp(0, "SETDASA", 8, 0, -1); #1us; chk("address by SETDASA", nx.da == {DB0, 1'b1}, $sformatf("%h", nx.da));
  put_tx(0, 0, '{8'd3, 8'hC3}); cmd(0, c_reg(9, 0, 0, 0, 0, 0, 1), 32'h0002_0000); resp(0, "write after SETDASA", 9, 0, 2); #1us; chk("data after SETDASA", nx.wo[3] == 8'hC3);
endtask
