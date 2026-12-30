// Test ID, priority: T42, high. Purpose: the device tables of the controller with random identities, rows and addresses, against a copy kept by the test.
// Specification trace: REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-008, sequences MA01 to MA05; CFG-FULL. Expected behaviour: I3C Basic v1.2 section 4.3.4 by rt0 and rt1, table rules of HDS 11.
// Bug hypotheses: wrong row or swapped bits of an identity, a neighbour row overwritten, table index not taken from its register, retry count of another row, static address of another row.
// Sequence: 16 rows with random words -> rounds of RSTDAA, new identities, ENTDAA or SETDASA at a random row, all rows read back, transfers with refusals and retries, identity reads, interrupts with random answer.
// Oracle: the model targets hold the identity and address; the copy of both tables changes only in the rows of the round.
// Checks: address of each model, order of assignment, all 16 rows of both tables, next index, data, number of tries, answer to interrupts, no violation.
// Config: design A is controller, rt0 and rt1 are targets. Reset before the first access.
// Defect: rows 8 to 15 of the result table are written to rows 0 to 7 (fault 42 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 42 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: full dump with +WAVE.
logic [31:0] sh_dat[16], sh_ph[16]; logic [15:0] sh_pl[16], sh_ch[16]; logic [7:0] sh_da[16];
// A dynamic address that is legal (7'h7E and its one-bit neighbours are reserved) and that is in no list
function automatic logic [6:0] legal_da(input logic [6:0] used[$]);
  logic [6:0] x; logic hit;
  do begin x = 7'($urandom_range(9, 'h77)); hit = $countones(x ^ 7'h7E) <= 1; foreach (used[i]) hit |= used[i] == x; end while (hit);
  return x;
endfunction
task automatic tab_chk(input string id);
  logic [31:0] v; int n[5]; string s; n = '{default: 0}; s = "";
  for (int i = 0; i < 16; i++) begin
    rd(0, A_DAT + 16'(8*i), v); if (v != sh_dat[i]) begin n[0]++; s = $sformatf("DAT %0d %h/%h", i, v, sh_dat[i]); end
    rd(0, A_DCT_PH + 16'(16*i), v); if (v != sh_ph[i]) begin n[1]++; s = $sformatf("PH %0d %h/%h", i, v, sh_ph[i]); end
    rd(0, A_DCT_PL + 16'(16*i), v); if (v != {16'h0, sh_pl[i]}) begin n[2]++; s = $sformatf("PL %0d %h/%h", i, v, sh_pl[i]); end
    rd(0, A_DCT_CH + 16'(16*i), v); if (v != {16'h0, sh_ch[i]}) begin n[3]++; s = $sformatf("CH %0d %h/%h", i, v, sh_ch[i]); end
    rd(0, A_DCT_DA + 16'(16*i), v); if (v != {24'h0, sh_da[i]}) begin n[4]++; s = $sformatf("DA %0d %h/%h", i, v, sh_da[i]); end
  end
  chk({id, ": all rows of both tables"}, n.sum() == 0, $sformatf("%0d %0d %0d %0d %0d wrong, last %s", n[0], n[1], n[2], n[3], n[4], s));
endtask
task tab_dat(input int r, input logic [31:0] v); wr(0, A_DAT + 16'(8*r), v); sh_dat[r] = v & 32'hE0FF_707F; endtask
task t42_ref_tables;
  logic ok, ack; logic [31:0] v; logic [6:0] x[2], s[2], used[$]; logic [63:0] id[2]; logic [7:0] b[], c[]; bq_t q, z; int r, t, f, k, n, m, re, left; string rn; tname = "T42"; z = {};
  ref_targets(); wr(0, A_QUE_THR, 32'h0110_0101); wr(0, A_IBI_NTF, 32'h8);
  sh_ph = '{default: 0}; sh_pl = '{default: 0}; sh_ch = '{default: 0}; sh_da = '{default: 0};
  for (int i = 0; i < 16; i++) begin used.push_back(legal_da(used)); tab_dat(i, (32'($urandom) & 32'hE080_707F) | {9'h0, used[i], 16'h0}); end
  tab_chk("after the first fill");
  for (int i = 0; i < 20; i++) begin
    rn = $sformatf("round %0d", i); r = i < 2 ? 14*i : $urandom_range(0, 14); t = i < 2 ? 14 - 14*i : $urandom_range(0, 14);
    cmd(0, c_imm(1, 1, 8'h06, 0, 0, 0, 1), 0); resp(0, {rn, " RSTDAA"}, 1, 0, -1); #1us;
    foreach (id[j]) id[j] = {$urandom, $urandom}; id[0][15] = 0; id[1][15] = 0;
    if (i % 4 == 3) id[1] = id[0] ^ (64'h1 << $urandom_range(0, 14));   // identities that differ in one late bit
    id[0][9] = 1; id[1][9] = 1;   // both targets can send interrupts
    {rt0.pid, rt0.bcr, rt0.dcr} = id[0]; {rt1.pid, rt1.bcr, rt1.dcr} = id[1]; if (id[0] == id[1]) continue;
    used = {}; foreach (sh_dat[j]) if (j != r && j != r + 1) used.push_back(sh_dat[j][22:16]); x[0] = legal_da(used); used.push_back(x[0]); x[1] = legal_da(used); used.push_back(x[1]); s[0] = legal_da(used); used.push_back(s[0]); s[1] = legal_da(used);
    // the device with the lower identity gets the first row in ENTDAA; SETDASA goes by the static address
    f = (i % 3 == 2) ? 0 : (id[0] < id[1] ? 0 : 1);
    for (int j = 0; j < 2; j++) begin re = $urandom_range(0, 3); tab_dat(r + j, dat(x[j], s[j], 3'b000, 0) | (32'(re) << 29)); end
    wr(0, A_DCT_OFS, 32'(t) << 19); rt0.sa = s[0]; rt1.sa = s[1]; rt0.sa_vld = i % 3 == 2; rt1.sa_vld = i % 3 == 2;
    if (i % 3 == 2) begin cmd(0, c_daa(2, 8'h87, r, 2, 1), 0); resp(0, {rn, " SETDASA of two rows"}, 2, 0, -1); end
    else begin
      cmd(0, c_daa(2, 8'h07, r, 2, 1), 0); resp(0, {rn, " ENTDAA"}, 2, 0, -1);
      for (int j = 0; j < 2; j++) begin {sh_ph[t+j], sh_pl[t+j], sh_ch[t+j]} = id[j ^ f]; sh_da[t+j] = {~^x[j], x[j]}; end
    end
    #1us; chk({rn, " address of rt0"}, rt0.da_vld && rt0.da == x[f], $sformatf("%b %h/%h", rt0.da_vld, rt0.da, x[f])); chk({rn, " address of rt1"}, rt1.da_vld && rt1.da == x[1-f], $sformatf("%b %h/%h", rt1.da_vld, rt1.da, x[1-f]));
    rd(0, A_DCT_OFS, v); eq({rn, " next index"}, 32'(v[23:19]), i % 3 == 2 ? t : t + 2); tab_chk(rn); rt_clear();
    // j: row, m: model behind this row. Refusals against the retry count of the row
    for (int j = 0; j < 2; j++) begin
      m = j ^ f; re = int'(sh_dat[r+j][30:29]); k = $urandom_range(0, 4); n = $urandom_range(1, 9); b = new[n]; q = {}; foreach (b[l]) begin b[l] = 8'($urandom); q.push_back(b[l]); end
      if (m == 0) rt0.nack_n = k; else rt1.nack_n = k;
      put_tx(0, 0, b); cmd(0, c_reg(3 + j, 0, 0, r + j, 0, 0, 1), {16'(n), 16'h0}); resp(0, $sformatf("%s write, %0d refusals, %0d retries", rn, k, re), 3 + j, k > re ? 5 : 0, k > re ? 0 : n); #1us;
      left = m == 0 ? rt0.nack_n : rt1.nack_n; eq({rn, " refusals left in the model"}, left, k > re ? k - re - 1 : 0); rt0.nack_n = 0; rt1.nack_n = 0;
      repeat (k > re ? re + 1 : k) rrec({rn, " refused try"}, m, 0, k_priv(x[j], 0), 1, z);
      if (k > re) begin resume(0); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); end else rrec({rn, " data"}, m, 0, k_priv(x[j], 0), 0, q);
      rt_none({rn, " nothing at the other target"});
      cmd(0, c_reg(5, 1, 8'h8D, r + j, 0, 1, 1), 32'h0006_0000); resp(0, {rn, " GETPID"}, 5, 0, 6); c = new[6]; for (int l = 0; l < 6; l++) c[l] = id[m][63-8*l -: 8]; get_rx({rn, " GETPID data"}, 0, 0, c);
      cmd(0, c_reg(6, 1, 8'h8E, r + j, 0, 1, 1), 32'h0001_0000); resp(0, {rn, " GETBCR"}, 6, 0, 1); get_rx({rn, " GETBCR data"}, 0, 0, '{id[m][15:8]}); cmd(0, c_reg(7, 1, 8'h8F, r + j, 0, 1, 1), 32'h0001_0000); resp(0, {rn, " GETDCR"}, 7, 0, 1); get_rx({rn, " GETDCR data"}, 0, 0, '{id[m][7:0]}); #1us; rt_clear();
    end
    // interrupt of one target with a random answer; payload as its characteristics tell
    if (i % 2 == 0) begin
      k = $urandom_range(0, 1); m = $urandom_range(0, 1); q = {}; if (id[m][10]) repeat ($urandom_range(1, 6)) q.push_back(8'($urandom)); tab_dat(r + (m ^ f), (sh_dat[r + (m ^ f)] & ~32'h0000_7000) | (32'(k) << 13) | (32'(id[m][10]) << 12));
      if (m == 0) rt0.req_ibi(q, ack, 100000.0); else rt1.req_ibi(q, ack, 100000.0);
      chk({rn, " answer to the interrupt"}, ack == (k == 0), $sformatf("ack %b, reject %0d", ack, k)); #10us;
      if (k == 0) ibi_get({rn, " interrupt"}, {x[m ^ f], 1'b1}, q); else begin rd(0, A_IBI_PORT, v); chk({rn, " refusal reported"}, v[31] && v[15:8] == {x[m ^ f], 1'b1}, $sformatf("%h", v)); chk({rn, " only this target is disabled"}, m == 0 ? (!rt0.ibi_en && rt1.ibi_en) : (rt0.ibi_en && !rt1.ibi_en)); rt0.ibi_en = 1; rt1.ibi_en = 1; end
      rt_clear();
    end
    wr(0, A_PIO_STS, 32'hFFFF_FFFF); wr(0, A_IRQ_RAW, 32'h1F); ref_ok({rn, " REF"});
  end
  tab_chk("at the end");
endtask
