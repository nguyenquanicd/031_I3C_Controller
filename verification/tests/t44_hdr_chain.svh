// Test ID, priority: T44, high. Purpose: several HDR messages in one HDR frame, divided by the HDR restart pattern, in both roles.
// Specification trace: REQ-FUNC-006, REQ-FUNC-007, TEST-007, TEST-008, DEC-023, DEC-024; CFG-FULL. Expected behaviour: I3C Basic v1.2 sections 4.3.10.2 and 6, by rt0, rt1 and rc.
// Bug hypotheses: checksum or bit counter not started again after a restart, exit in place of restart, a response or data word of the neighbour message, no exit before SDR, a lost command after an error, a hang while HDR waits for a late command.
// Sequence: chains of 2 to 5 HDR-DDR messages to two targets (commands ready, commands late, SDR at the end, refusal in the middle) -> HDR-BT chains with the keep bit -> the same kinds with the model as controller and two virtual targets.
// Oracle: the models record each message with its command byte, checksum result and pattern; data is random and compared at both ends.
// Checks: one ENTHDR and one exit for each chain, order, address, command, data, length and result of each message, no violation.
// Config: part 1 design A with rt0 and rt1; part 2 design B with rc. Reset before each part.
// Defect: the controller sends the exit pattern in place of the restart pattern (fault 44 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 44 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: full dump with +WAVE.
task t44_hdr_chain;
  logic ok, nk, cr, en; logic [31:0] v; logic [7:0] b[], cm[4]; bq_t q[5], a[5], r, z; logic [15:0] w[$], xw[$]; logic rw[5]; logic [6:0] cb[5], d; int n, k, tg[5], ln[5], st, bad; logic used[2]; string rn; tname = "T44"; z = {};
  ref_targets(); ref_assign(); #1us; rt_clear();
  for (int i = 0; i < 20; i++) begin
    rn = $sformatf("chain %0d", i); n = $urandom_range(2, 5); used = '{0, 0}; rt0.tx_data = {}; rt1.tx_data = {}; bad = (i % 4 == 3) ? $urandom_range(0, n - 2) : -1;
    for (int j = 0; j < n; j++) begin
      tg[j] = $urandom_range(0, 1); rw[j] = $urandom_range(0, 1) && !used[tg[j]]; ln[j] = 2 * $urandom_range(1, 9); cb[j] = 7'($urandom); q[j] = {}; repeat (ln[j]) q[j].push_back(8'($urandom)); if (j == bad) rw[j] = 0;
      if (rw[j]) begin used[tg[j]] = 1; if (tg[j] == 0) rt0.tx_data = q[j]; else rt1.tx_data = q[j]; end
    end
    // a target may refuse an HDR-DDR write only after ENDXFER has turned this on; chains 0 to 2 use the default without an answer
    if (i == 3) begin cmd(0, c_imm(4, 1, 8'h12, 0, 0, 2, 1), 32'h0000_60F7); resp(0, "ENDXFER setup", 4, 0, -1); cmd(0, c_imm(5, 1, 8'h12, 0, 0, 2, 1), 32'h0000_AAAA); resp(0, "ENDXFER confirm", 5, 0, -1); #2us; rt_clear(); end
    // HCI sub-command 0x6, type 1: the controller uses the same setting up to the next STOP
    if (bad >= 0) begin cmd(0, {8'h80, 8'h60, 4'h1, 4'h6, 1'b0, 4'd8, 3'd7}, 32'h0); resp(0, {rn, " end-transfer setting"}, 8, 0, -1); end
    if (bad == 0) begin if (tg[0] == 0) rt0.nack_n = 1; else rt1.nack_n = 1; end
    for (int j = 0; j < n; j++) begin
      if (!rw[j]) begin q2b(q[j], b); put_tx(0, 0, b); end
      cmd(0, c_reg(j + 1, 1, {rw[j], cb[j]}, tg[j] ^ 1, 6, rw[j], (j == n - 1) && (i % 4 != 2)), {16'(ln[j]), 16'h0});
      if (i % 4 == 1 || bad >= 0) begin
        resp(0, $sformatf("%s message %0d", rn, j), j + 1, j == bad ? 5 : 0, j == bad ? 0 : ln[j]); if (rw[j]) begin q2b(q[j], b); get_rx({rn, " read data"}, 0, 0, b); end
        if (j == bad) begin resume(0); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); end
        if (j + 1 == bad) begin if (tg[bad] == 0) rt0.nack_n = 1; else rt1.nack_n = 1; end
        if (i % 4 == 1) #($urandom_range(0, 20) * 1us);
      end
    end
    if (i % 4 == 2) begin put_tx(0, 0, '{8'(i), 8'h3C, 8'hC3}); cmd(0, c_reg(9, 0, 0, 0, 0, 0, 1), 32'h0003_0000); end
    if (i % 4 != 1 && bad < 0) for (int j = 0; j < n; j++) begin resp(0, $sformatf("%s message %0d", rn, j), j + 1, 0, ln[j]); if (rw[j]) begin q2b(q[j], b); get_rx({rn, " read data"}, 0, 0, b); end end
    if (i % 4 == 2) resp(0, {rn, " SDR at the end"}, 9, 0, 3);
    #2us; rt0.nack_n = 0; rt1.nack_n = 0;
    // each model: ENTHDR0, its own messages in order, one exit; after a refusal a new HDR frame
    for (int m = 0; m < 2; m++) begin
      d = m == 0 ? DB1 : DB0; rrec({rn, " ENTHDR0"}, m, 6, 64'h20, 0, z);
      for (int j = 0; j < n; j++) begin
        if (tg[j] == m) rrec($sformatf("%s message %0d in model %0d", rn, j, m), m, rw[j] ? 3 : 2, {24'h0, rw[j], d, 24'h0, rw[j], cb[j]}, j == bad ? 1 : 0, j == bad ? z : q[j]);
        if (j == bad) begin rrec({rn, " exit after the refusal"}, m, 11, 3, 0, z); rrec({rn, " ENTHDR0 again"}, m, 6, 64'h20, 0, z); end
      end
      rrec({rn, " exit"}, m, 11, 3, 0, z);
    end
    if (i % 4 == 2) rrec({rn, " SDR data"}, 1, 0, k_priv(DB0, 0), 0, '{8'(i), 8'h3C, 8'hC3});
    rt_none({rn, " nothing else on the bus"}); ref_ok({rn, " REF"});
  end
  // HDR-BT: the keep bit of the register interface
  for (int i = 0; i < 8; i++) begin
    rn = $sformatf("BT chain %0d", i); n = $urandom_range(2, 4);
    for (int j = 0; j < n; j++) begin
      rw[j] = $urandom_range(0, 1); ln[j] = 2 * $urandom_range(1, 40); v = {$urandom}; v[7] = 0; q[j] = {}; repeat (ln[j]) q[j].push_back(8'($urandom)); q2b(q[j], b); if (rw[j]) rt1.tx_data = q[j]; else put_tx(0, 0, b);
      wr(0, A_BT_CMD, v); ref_btk(4'(j + 1), ln[j], rw[j], 1'(i), j != n - 1); a[j] = {}; for (int l = 0; l < 4; l++) a[j].push_back(v[8*l +: 8]);
      rd(0, A_BT_STS, v); eq($sformatf("%s message %0d", rn, j), v, {4'(j + 1), 4'h0, 24'(ln[j])}); if (rw[j]) get_rx({rn, " read data"}, 0, 0, b);
      if (i & 2) #($urandom_range(0, 20) * 1us);
    end
    #2us; rrec({rn, " ENTHDR3"}, 1, 6, 64'h23, 0, z);
    for (int j = 0; j < n; j++) begin ok = rt1.rx_kind.size() > 0 && rt1.rx_kind[0] == (rw[j] ? 5 : 4) && rt1.rx_stat[0] == 0 && rt1.rx_code[0][38:32] == DB0 && rt1.rx_code[0][31:8] == {a[j][3], a[j][2], a[j][1]}; chk($sformatf("%s header of message %0d", rn, j), ok, rt1.rx_kind.size() > 0 ? $sformatf("kind %0d stat %0h code %h", rt1.rx_kind[0], rt1.rx_stat[0], rt1.rx_code[0]) : "none"); if (rt1.rx_kind.size() > 0) rrec({rn, " data"}, 1, rw[j] ? 5 : 4, rt1.rx_code[0], 0, q[j]); end
    rrec({rn, " exit"}, 1, 11, 4, 0, z); rt_clear(); ref_ok({rn, " REF"});
  end
  // the design as target
  ref_ctrl(32'hD, 1); rc.slow_first = 1; ref_wake(); ref_ctrl_daa(1);
  for (int i = 0; i < 16; i++) begin
    rn = $sformatf("target chain %0d", i); n = $urandom_range(2, 5); k = $urandom_range(0, n - 1);   // message k is the read
    ln[k] = 2 * $urandom_range(1, 12); q[k] = {}; repeat (ln[k]) q[k].push_back(8'($urandom)); tg[k] = $urandom_range(0, 1); q2b(q[k], b); put_tx(1, 1, b); wr(1, A_T_TX_MSG, {15'h0, 1'(tg[k]), 16'(ln[k])}); #1us;
    rc.hdr_enter((i & 1) ? 3 : 0, nk); chk({rn, " ENTHDR"}, !nk);
    for (int j = 0; j < n; j++) begin
      if (j != 0) rc.hdr_restart(); rw[j] = j == k; cb[j] = 7'($urandom); v = {$urandom}; v[7:0] = {1'b0, cb[j]}; cm = '{v[7:0], v[15:8], v[23:16], v[31:24]}; a[j] = {}; foreach (cm[l]) a[j].push_back(cm[l]);
      if (j != k) begin ln[j] = 2 * $urandom_range(1, 12); tg[j] = $urandom_range(0, 1); q[j] = {}; repeat (ln[j]) q[j].push_back(8'($urandom)); end
      w = {}; for (int l = 0; l < ln[j]; l += 2) w.push_back({q[j][l], q[j][l+1]}); d = tg[j] == 0 ? DA0 : DA1;
      if (!(i & 1)) begin
        if (rw[j]) begin rc.ddr_rd_msg(d, cb[j], 64, xw, nk, cr, en); r = {}; foreach (xw[l]) begin r.push_back(xw[l][15:8]); r.push_back(xw[l][7:0]); end chk($sformatf("%s read message %0d", rn, j), !nk && cr && en && qeq(r, q[j]), $sformatf("nack %b crc %b end %b %s / %s", nk, cr, en, qs(r), qs(q[j]))); end
        else begin rc.ddr_wr_msg(d, cb[j], w, nk); chk($sformatf("%s write message %0d", rn, j), !nk); end
      end else begin
        if (rw[j]) begin rc.bt_rd_msg(d, cm, 200, 1'(i >> 1), r, st); chk($sformatf("%s read message %0d", rn, j), st == 0 && qeq(r, q[j]), $sformatf("status %0d %s / %s", st, qs(r), qs(q[j]))); end
        else begin rc.bt_wr_msg(d, cm, q[j], 1'(i >> 1), 0, st); chk($sformatf("%s write message %0d", rn, j), st == 0, $sformatf("status %0d", st)); end
      end
    end
    rc.hdr_exit(); #1us;
    for (int j = 0; j < n; j++) begin
      tmsg($sformatf("%s entry %0d", rn, j), 1, ((i & 1) ? 6 : 4) + rw[j], 0, tg[j], ln[j]); rd(1, A_T_CMD, v); if (i & 1) eq({rn, " header bytes"}, v[31:8], {a[j][3], a[j][2], a[j][1]}); else chk({rn, " command"}, v[6:0] == cb[j] || v[14:8] == cb[j], $sformatf("%h / %h", v, cb[j]));
      if (!rw[j]) begin q2b(q[j], b); get_rx({rn, " data"}, 1, 1, b); end
    end
    rd(1, A_T_MSG, v); chk({rn, " no more entries"}, !v[31], $sformatf("%h", v)); wr(1, A_T_IRQ_RAW, 32'h3FFF); ref_ok({rn, " REF"});
  end
endtask
// One HDR-BT transfer with the keep bit
task ref_btk(input logic [3:0] tid, input int len, input logic rnw, input logic crc32, input logic keep);
  logic [31:0] c; c = {tid, 5'h0, DB0, 11'h0, crc32, rnw, keep, 2'h0}; wr(0, A_IRQ_RAW, 32'h1F); wr(0, A_BT_LEN, len); wr(0, A_BT_CTRL, c); wr(0, A_BT_CTRL, c | 32'h1); for (int i = 0; i < 4000; i++) begin rd(0, A_IRQ_RAW, c); if (|c[1:0]) break; end chk("BT transfer of a chain ends", |c[1:0]);
endtask
