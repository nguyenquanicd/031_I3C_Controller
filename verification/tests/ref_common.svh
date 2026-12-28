// Shared sequences of the tests with the independent I3C models (rc, rt0, rt1)
localparam logic [6:0] DB0 = 7'h31, DB1 = 7'h32;   // dynamic addresses of the model targets
localparam logic [47:0] RPID0 = 48'h05A6_1122_3344, RPID1 = 48'h05A6_0122_3344;   // rt1 has the lower identity: it wins the first assignment
typedef logic [7:0] bq_t[$];
// Takes the oldest record of model target n and compares it: kind, code, status, data
task automatic rrec(input string id, input int n, input int kind, input logic [63:0] code, input int stat, input bq_t b);
  int k, l, s; logic [63:0] c; logic [7:0] q[$]; logic same; string t; k = -1; l = 0; s = 0; c = 0;
  if (n == 0) begin if (rt0.rx_kind.size() > 0) begin k = rt0.rx_kind.pop_front(); c = rt0.rx_code.pop_front(); s = rt0.rx_stat.pop_front(); l = rt0.rx_len.pop_front(); repeat (l) q.push_back(rt0.rx_data.pop_front()); end end
  else        begin if (rt1.rx_kind.size() > 0) begin k = rt1.rx_kind.pop_front(); c = rt1.rx_code.pop_front(); s = rt1.rx_stat.pop_front(); l = rt1.rx_len.pop_front(); repeat (l) q.push_back(rt1.rx_data.pop_front()); end end
  same = k == kind && c == code && s == stat && q.size() == b.size(); foreach (b[i]) if (same && q[i] != b[i]) same = 0;
  t = $sformatf("kind %0d/%0d code %h/%h stat %0h/%0h len %0d/%0d", k, kind, c, code, s, stat, q.size(), b.size());
  if (!same) foreach (q[i]) if (i < 12) t = {t, $sformatf(" %h", q[i])};
  chk(id, same, same ? "" : t);
endtask
task rt_clear; rt0.rx_clear(); rt1.rx_clear(); endtask
task rt_none(input string id); chk(id, rt0.rx_kind.size() == 0 && rt1.rx_kind.size() == 0, $sformatf("%0d %0d records left", rt0.rx_kind.size(), rt1.rx_kind.size())); rt_clear(); endtask
// No rule broken by the design, seen by the models
task ref_ok(input string id = "REF no protocol or timing violation by the design"); chk(id, rc.n_err + rt0.n_err + rt1.n_err == 0, $sformatf("controller model %0d, target models %0d %0d", rc.n_err, rt0.n_err, rt1.n_err)); endtask
// Record codes of the target model
function automatic logic [63:0] k_priv(input logic [6:0] a, input logic rnw); return {24'h0, rnw, a, 32'h0}; endfunction
function automatic logic [63:0] k_ccc(input logic [6:0] a, input logic rnw, input logic [7:0] c); return {24'h0, rnw, a, 24'h0, c}; endfunction
// Device A of the design is the controller, device B stays off, rt0 and rt1 are the targets
task ref_targets(input int bus = 1);
  logic [31:0] v; reset_all();
  rt0.pid = RPID0; rt0.bcr = 8'h66; rt0.dcr = 8'h11; rt1.pid = RPID1; rt1.bcr = 8'h26; rt1.dcr = 8'h22; rt0.power_on(); rt1.power_on(); rt0.en = 1; rt1.en = 1;
  wr(0, A_DAT, dat(DB0, 7'h00, 3'b001, 0)); wr(0, A_DAT+8, dat(DB1, 7'h00, 3'b001, 0)); ctrl_on(0, bus); #5us;
endtask
// Assignment by ENTDAA: rt1 answers first and gets DB0
task ref_assign;
  logic [31:0] v; bq_t z; z = {};
  cmd(0, c_daa(15, 8'h07, 0, 2, 1), 0); resp(0, "ENTDAA of two model targets", 15, 0, -1); #1us;
  chk("rt1 (lower identity) has the first address", rt1.da_vld && rt1.da == DB0, $sformatf("%b %h", rt1.da_vld, rt1.da)); chk("rt0 has the second address", rt0.da_vld && rt0.da == DB1, $sformatf("%b %h", rt0.da_vld, rt0.da));
endtask
// The model rc is the controller, device B of the design is the target, device A stays off. The bus assertions expect a controller of the design: they are off here.
task ref_ctrl(input logic [31:0] tctrl = 32'h1, input logic both = 0);
  reset_all(); chk_off = 1; tgt_id(1, 7'h2A, tctrl, both); rc.en = 1; lines_on = 1; rc.bcr2[DA0] = 1; rc.bcr2[DA1] = 1; #20us;
endtask
// First frame of a bus: a header with Fast-mode Plus times also in the clock after the acknowledge, so the spike filter of the design is off for the tests
// that do not check the filter. T32 checks the shortest legal clock after the acknowledge.
task ref_wake;
  logic nk, lo; logic [7:0] g; rc.t_low = 300; rc.bus_start(); rc.hdr_od(8'hFC, nk, lo, g); rc.bus_stop(); rc.t_low = 40; chk("first header acknowledged", !nk && !lo); #2us;
endtask
// Assignment by the model: identity as set by tgt_id
task ref_ctrl_daa(input logic both = 0);
  logic [6:0] da[$]; int n; logic [63:0] id[$]; logic a[$]; logic [31:0] v; da = '{DA0}; if (both) da.push_back(DA1);
  rc.entdaa(da, n, id, a); chk("ENTDAA assigned all addresses", n == (both ? 2 : 1), $sformatf("%0d", n)); #1us;
  if (n > 0) chk("identity of the design", id[0] == 64'h04B2_1234_5678_2611, $sformatf("%h", id[0])); if (both && n > 1) chk("identity of virtual target 1", id[1] == 64'h04B2_1235_5678_2622, $sformatf("%h", id[1]));
  rd(1, A_T_ADDR, v); eq("dynamic address in the register", v[23:16], {1'b1, DA0}); wr(1, A_T_IRQ_RAW, 32'h3FFF);
endtask
task automatic q2b(input bq_t q, output logic [7:0] b[]); b = new[q.size()]; foreach (q[i]) b[i] = q[i]; endtask
function automatic logic qeq(input bq_t a, input bq_t b); if (a.size() != b.size()) return 0; foreach (a[i]) if (a[i] != b[i]) return 0; return 1; endfunction
function automatic string qs(input bq_t a); string s; s = $sformatf("%0d bytes:", a.size()); foreach (a[i]) if (i < 12) s = {s, $sformatf(" %h", a[i])}; return s; endfunction
// Address of a register whose write starts no transfer and no reset
function automatic logic [15:0] hr_addr();
  logic [15:0] x;
  do begin x = $urandom_range(0, 3) == 0 ? 16'($urandom_range(0, 40) * 4) : 16'(16'h1000 + $urandom_range(0, 'h27F) * 4); end
  while (x inside {A_CONFIG, A_BT_CTRL, A_HC_CTRL, A_HC_RST, A_CMD_PORT, A_PIO_CTRL, A_PIO_FRC, A_T_CTRL, A_T_RST, A_T_REQ, A_T_TX_MSG, A_SC_CTRL, A_HC_ADDR, A_SFTY_INJ});
  return x;
endfunction
task hm_ok(input string id); int n, h; n = 0; h = 0; foreach (d[0].hm.bad[i]) begin n += d[0].hm.bad[i] + d[1].hm.bad[i]; h += d[0].hm.hit[i] + d[1].hm.hit[i]; end chk({"HOST model agrees: ", id}, n == 0 && h > 0, $sformatf("%0d of %0d comparisons differ", n, h)); endtask
// One entry of the IBI queue: accepted status word, then the payload
task automatic ibi_get(input string id, input logic [7:0] h, input bq_t b);
  logic ok; logic [31:0] v; int bad; bad = 0; poll(0, A_PIO_STS, 32'h4, 32'h4, 50, ok); rd(0, A_IBI_PORT, v); eq({id, " status"}, ibi_id(v), {16'h0, h, 8'(b.size())});
  foreach (b[i]) begin if (i % 4 == 0) rd(0, A_IBI_PORT, v); if (v[8*(i%4) +: 8] != b[i]) bad++; end chk({id, " payload"}, ok && bad == 0, $sformatf("%0d bytes wrong", bad));
endtask
