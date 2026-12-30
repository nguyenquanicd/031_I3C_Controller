// Test ID, priority: T43, high. Purpose: identity, addresses, limits, groups and answers of the design as target with random values, two virtual targets.
// Specification trace: REQ-FUNC-004, REQ-FUNC-008, REQ-FUNC-011, TEST-004, TEST-012, DEC-025, DEC-026; CFG-FULL. Expected behaviour: I3C Basic v1.2 sections 4.3.4 to 4.3.9 by rc.
// Bug hypotheses: a wrong bit of one identity, answers of the other virtual target, limit bits lost between the clocks, a group stored or cleared in the wrong place, an old address that still answers.
// Sequence: rounds of disable, new identity, ENTDAA -> direct reads of both targets -> length limits by the bus -> speed answers -> four groups, one more than fits, clear of one target -> SETNEWDA -> private data -> RSTDAA.
// Oracle: rc reads everything back over the bus; the registers are compared with the same values.
// The order of the two virtual targets in ENTDAA is a choice of the design: number 0 joins first. The specification of the bus sees them as one device, so the order is not judged.
// Checks: identities, addresses, limits, answers, group entries and data, silence of old addresses, no violation.
// Config: design B is target, the model rc is the controller. Reset before the first access.
// Defect: the top bit of a read limit from the bus is lost (fault 43 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 43 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: full dump with +WAVE.
task automatic getx(input logic [7:0] code, input logic [6:0] a, input logic hd, input logic [7:0] db, input bq_t e, input string id);
  bq_t r; logic nk; rc.ccc_rd(code, hd, db, a, 16, r, nk); chk(id, !nk && qeq(r, e), {nk ? "NACK " : "", qs(r), " / ", qs(e)});
endtask
task t43_ref_identity;
  logic ok, nk, en; logic [31:0] v, sp, rs; logic [6:0] x[2], g[4], da[$], used[$]; logic [63:0] id[2], ig[$]; logic ak[$]; logic [15:0] wl, rl; logic [7:0] il, b[]; bq_t q, r, z; int n, f; string rn; tname = "T43"; z = {};
  ref_ctrl(32'h1, 1); rc.slow_first = 1; ref_wake();
  for (int i = 0; i < 12; i++) begin
    rn = $sformatf("round %0d", i); rc.rstdaa(nk); #1us; wr(1, A_T_CTRL, 32'h3_0000); #3us; do rd(1, A_T_MSG, v); while (v[31]); rc.priv_write(7'h55, '{8'h1}, 1, nk);   // traffic while the target is off: T45 checks the quiet bus
    foreach (id[j]) id[j] = {$urandom, $urandom}; if (i % 4 == 3) id[1] = id[0] ^ (64'h1 << $urandom_range(0, 63)); if (id[0] == id[1]) continue;
    for (int j = 0; j < 2; j++) begin wr(1, A_T_PIDH + 16'(4*j), {16'h0, id[j][63:48]}); wr(1, A_T_PIDL + 16'(4*j), id[j][47:16]); wr(1, A_T_CHAR + 16'(4*j), {16'h0, id[j][15:0]}); end
    sp = $urandom & 32'hFFFF_FF77; sp[2:0] = 3'($urandom_range(0, 4)); sp[6:4] = 3'($urandom_range(0, 4)); wr(1, A_T_SPEED, sp); rs = $urandom & 32'h00FF_FF00; wr(1, A_T_RST, rs); wl = 16'($urandom_range(8, 65535)); rl = 16'($urandom_range(16, 65535)); wr(1, A_T_MAX, {rl, wl});
    wr(1, A_T_CTRL, 32'h1); #3us; rc.slow_first = 1; ref_wake();
    getx_limits(rn, wl, rl, sp[31:24], 7'h0);
    used = {}; for (int j = 0; j < 2; j++) begin x[j] = legal_da(used); used.push_back(x[j]); end for (int j = 0; j < 4; j++) begin g[j] = legal_da(used); used.push_back(g[j]); end
    da = '{x[0], x[1]}; rc.entdaa(da, n, ig, ak); #1us; f = ig.size() > 0 && ig[0] == id[1]; chk({rn, " two targets with their identities"}, n == 2 && ig.size() >= 2 && ig[0] == id[f] && ig[1] == id[1-f], $sformatf("%0d %h %h / %h %h", n, ig.size() > 0 ? ig[0] : 0, ig.size() > 1 ? ig[1] : 0, id[f], id[1-f]));
    if (f == 1) begin x[0] = da[1]; x[1] = da[0]; end   // x[j] is now the address of virtual target j
    for (int j = 0; j < 2; j++) begin
      rd(1, A_T_ADDR + 16'(4*j), v); eq({rn, " address register"}, v[23:16], {1'b1, x[j]});
      q = {}; for (int l = 0; l < 6; l++) q.push_back(id[j][63-8*l -: 8]); getx(8'h8D, x[j], 0, 0, q, {rn, " GETPID"}); getx(8'h8E, x[j], 0, 0, '{id[j][15:8]}, {rn, " GETBCR"}); getx(8'h8F, x[j], 0, 0, '{id[j][7:0]}, {rn, " GETDCR"});
      getx_limits(rn, wl, rl, sp[31:24], x[j]);
      getx(8'h9A, x[j], 1, 8'h81, '{rs[15:8]}, {rn, " peripheral reset time"}); getx(8'h9A, x[j], 1, 8'h82, '{rs[23:16]}, {rn, " chip reset time"});
      rc.ccc_rd(8'h94, 0, 0, x[j], 8, r, nk); chk({rn, " GETMXDS"}, !nk && (r.size() == 2 || r.size() == 5) && r[0][2:0] == sp[2:0] && r[1][2:0] == sp[6:4] && (r.size() == 2 || {r[3], r[2]} == sp[23:8]), {nk ? "NACK " : "", qs(r), $sformatf(" speed %h", sp)});
    end
    // limits by the bus: direct, then broadcast
    wl = 16'($urandom_range(8, 65535)); rl = 16'($urandom_range(16, 65535)); il = 8'($urandom); rc.ccc_wr(8'h89, 0, 0, x[i & 1], '{wl[15:8], wl[7:0]}, nk); rc.ccc_wr(8'h8A, 0, 0, x[i & 1], '{rl[15:8], rl[7:0], il}, nk); #1us; rd(1, A_T_MAX, v); eq({rn, " limits by direct codes"}, v, {rl, wl}); getx_limits(rn, wl, rl, il, x[0]);
    wl = ~wl | 16'h8; rl = ~rl | 16'h10; rc.ccc_bc(8'h09, '{wl[15:8], wl[7:0]}, nk); rc.ccc_bc(8'h0A, '{rl[15:8], rl[7:0], ~il}, nk); #1us; rd(1, A_T_MAX, v); eq({rn, " limits by broadcast codes"}, v, {rl, wl}); getx_limits(rn, wl, rl, ~il, x[1]);
    // groups: two for each virtual target, then one more
    for (int j = 0; j < 4; j++) begin rc.ccc_wr(8'h9B, 0, 0, x[j/2], '{{g[j], 1'b0}}, nk); chk({rn, " SETGRPA"}, !nk); end #1us; grp_regs({rn, " after SETGRPA"}, g, 4'hF);
    used.push_back(7'h09); rc.ccc_wr(8'h9B, 0, 0, x[0], '{{legal_da(used), 1'b0}}, nk); #1us; grp_regs({rn, " after one group too many"}, g, 4'hF);
    for (int j = 0; j < 4; j++) begin q = {}; repeat ($urandom_range(1, 6)) q.push_back(8'($urandom)); q2b(q, b); rc.priv_write(g[j], q, 1, nk); chk({rn, " group write"}, !nk); #1us; tmsg({rn, " group entry"}, 1, 2, 0, j/2, q.size()); get_rx({rn, " group data"}, 1, 1, b); end
    rc.ccc_wr(8'h9C, 0, 0, x[i & 1], z, nk); chk({rn, " RSTGRPA of one target"}, !nk); #1us; grp_regs({rn, " after RSTGRPA of one target"}, g, (i & 1) ? 4'h3 : 4'hC);
    for (int j = 0; j < 4; j++) begin rc.priv_write(g[j], '{8'(j)}, 1, nk); chk({rn, " only the other groups answer"}, nk == ((j/2) == (i & 1)), $sformatf("group %0d nack %b", j, nk)); if (!nk) begin #1us; tmsg({rn, " entry"}, 1, 2, 0, j/2, 1); get_rx({rn, " data"}, 1, 1, '{8'(j)}); end end
    // new address: the old one must be silent
    used.push_back(x[0]); used.push_back(x[1]); g[0] = legal_da(used); rc.setnewda(x[1], g[0], nk); chk({rn, " SETNEWDA"}, !nk); #1us; rd(1, A_T_ADDR + 4, v); eq({rn, " new address"}, v[23:16], {1'b1, g[0]}); rc.priv_write(x[1], '{8'h1}, 1, nk); chk({rn, " old address is silent"}, nk);
    for (int j = 0; j < 2; j++) begin q = {}; repeat ($urandom_range(1, 9)) q.push_back(8'($urandom)); q2b(q, b); put_tx(1, 1, b); wr(1, A_T_TX_MSG, {15'h0, 1'(j), 16'(q.size())}); #1us; rc.priv_read(j == 0 ? x[0] : g[0], 64, 1, r, nk, en); chk({rn, " read"}, !nk && en && qeq(q, r), qs(r)); #1us; tmsg({rn, " read entry"}, 1, 1, 0, j, q.size()); end
    ref_ok({rn, " REF"});
  end
  // software limits of a new enable replace those of the bus
  wr(1, A_T_CTRL, 32'h0); #3us; rc.priv_write(7'h55, '{8'h1}, 1, nk);
  wr(1, A_T_MAX, 32'h0123_0456); #2us; rd(1, A_T_MAX, v); eq("limits written by software after the bus", v, 32'h0123_0456); wr(1, A_T_CTRL, 32'h1); #3us; rc.slow_first = 1; ref_wake(); da = '{x[0], x[1]}; rc.entdaa(da, n, ig, ak); #1us; getx(8'h8B, x[0], 0, 0, '{8'h04, 8'h56}, "GETMWL gives the value of the register"); rc.ccc_rd(8'h8C, 0, 0, x[0], 16, r, nk); chk("GETMRL gives the value of the register", !nk && r.size() >= 2 && r[0] == 8'h01 && r[1] == 8'h23, qs(r)); ref_ok();
endtask
task automatic getx_limits(input string rn, input logic [15:0] wl, input logic [15:0] rl, input logic [7:0] il, input logic [6:0] a);
  if (a == 0) return;
  getx(8'h8B, a, 0, 0, '{wl[15:8], wl[7:0]}, {rn, " GETMWL"}); lim_r(rn, rl, il, a);
endtask
task automatic lim_r(input string rn, input logic [15:0] rl, input logic [7:0] il, input logic [6:0] a);
  bq_t r; logic nk; rc.ccc_rd(8'h8C, 0, 0, a, 16, r, nk); chk({rn, " GETMRL"}, !nk && (r.size() == 2 || r.size() == 3) && {r[0], r[1]} == rl && (r.size() == 2 || r[2] == il), {nk ? "NACK " : "", qs(r), $sformatf(" / %h %h", rl, il)});
endtask
task automatic grp_regs(input string id, input logic [6:0] g[4], input logic [3:0] m);
  logic [31:0] v; int n; string s; n = 0; s = ""; for (int j = 0; j < 4; j++) begin rd(1, A_T_GRP + 16'(4*j), v); if (v[7] != m[j] || (m[j] && v[6:0] != g[j])) begin n++; s = {s, $sformatf(" [%0d] %h/%b %h", j, v, m[j], g[j])}; end end chk({id, ": group registers"}, n == 0, s);
endtask
