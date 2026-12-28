// Test ID, priority: T38, high. Purpose: the start-up test of section 11.2.11 for every mechanism and every signal group.
// Specification trace: REQ-SAFE-010, REQ-SAFE-011, TEST-029; sequence SF01 to SF09; CFG-ASILB, CFG-ASILD.
// Sequence: refused requests (wrong key, busy bus) -> sel 1 to 8 with all groups -> sel 9 to 11 with traffic -> cancelled request -> lock and normal traffic.
// Oracle: step table of section 11.2.11: done, refused, status bit of the mechanism, alarm, message or response error; the traffic is compared.
// Checks: for each request the state register, the one expected status bit, the alarm and the return to idle; a refused request changes nothing.
// Config: A is controller, B is target with HDR-DDR; watchdog limit 1 for the start-up test. With ASIL = 0 a request has no effect. Reset before the first access.
// Defect: a request is accepted with any key (fault 38 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 38 --seeds 1; build by scripts/build.sh with +define+ASIL=0, 1 or 2. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t38_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t38_inject;
  logic ok; logic [31:0] v; logic [7:0] b[]; tname = "T38"; pair_up(32'h5); for (int n = 0; n < 2; n++) wr(n, A_SFTY_CTRL, 32'h100);
  if (ASIL == 0) begin for (int s = 0; s < 12; s++) begin wr(0, A_SFTY_INJ, {8'h5A, 8'h1, 12'h0, 4'(s)}); #500; rd(0, A_SFTY_INJ_STS, v); eq("a request has no effect without mechanisms", v, 0); end sf_sts("no event", 0, 0, 11'h7FF); end
  else begin
    // Refused: wrong key; bus not free
    for (int s = 1; s < 12; s++) begin wr(0, A_SFTY_INJ, {8'h5B ^ 8'(s << 4), 8'h1, 12'h0, 4'(s)}); #300; rd(0, A_SFTY_INJ_STS, v); eq($sformatf("sel %0d with a wrong key is refused", s), v, 32'h4); end sf_sts("no event of a refused request", 0, 0);
    b = new[40]; foreach (b[i]) b[i] = 8'($urandom); put_tx(0, 0, b); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0028_0000); #3us; wr(0, A_SFTY_INJ, 32'h5A01_0004); wr(1, A_SFTY_INJ, 32'h5A01_0006); #300; rd(0, A_SFTY_INJ_STS, v); eq("refused by the controller while the bus is busy", v, 32'h4);
    resp(0, "transfer is not disturbed", 1, 0, 40); tmsg("entry", 1, 0, 0, 0, 40); get_rx("data", 1, 1, b); sf_sts("no event in A", 0, 0); wr(1, A_SFTY_INJ, 32'h5A01_0000); #300;
    // Mechanisms that need no traffic
    chk_off = 1;   // an alarm releases the lines
    if (!$test$plusargs("SHORT")) for (int n = 0; n < 2; n++) begin   // +SHORT: only for the search of a failure
      for (int k = 0; k < 2; k++) wr(k, A_SFTY_CTRL, 32'h100);   // a reset inside inj_ecc sets the limit back
      for (int s = 1; s < 9; s++) if (s != 3 && s != 6 && !(s == 5 && ASIL == 1)) for (int g = 0; g < ((s inside {2, 4, 5}) ? 16 : 1); g++) inj_one(n, s, g);
      for (int g = 0; g < 16; g++) if (!(n == 0 && g > 4) && !(n == 1 && g < 5) && g < 8) for (int t = 0; t < 2; t++) inj_ecc(n, g, t);
      wr(n, A_SFTY_INJ, 32'h5A01_0000); #300; rd(n, A_SFTY_INJ_STS, v); eq("cancel: nothing waits", v & 32'h1, 0);
    end
    // Target bus checker: one bit of grp for each kind of check
    sf_allow(0); pair_up(32'h5); for (int n = 0; n < 2; n++) wr(n, A_SFTY_CTRL, 32'h100);
    for (int g = 0; g < (ASIL == 2 ? 4 : 3); g++) begin
      sf_allow(11'h020, 1); chk_off = 1; wr(1, A_SFTY_INJ, 32'h5A01_0006 | (32'h100 << g)); #300; rd(1, A_SFTY_INJ_STS, v); eq($sformatf("checker kind %0d waits", g), v, 32'h1);
      if (g == 1) begin put_tx(1, 1, '{8'h11, 8'h22}); wr(1, A_T_TX_MSG, 2); #1us; cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), 32'h0002_0000); end else begin put_tx(0, 0, '{8'h77, 8'h88}); cmd(0, c_reg(2, 0, 0, 0, 0, 0, 1), 32'h0002_0000); end
      if (g == 3) begin #10us; cmd(0, c_imm(3, 1, 8'h09, 0, 0, 2, 1), 32'h0000_4000); end #30us; rd(1, A_SFTY_INJ_STS, v); eq($sformatf("checker kind %0d is used", g), v, 32'h2); sf_sts("status bit of the target checker", 1, 11'h020); sf_al("alarm of the target checker", 1, 1);
      sf_allow(0); pair_up(32'h5); for (int n = 0; n < 2; n++) wr(n, A_SFTY_CTRL, 32'h100); chk_off = 0;
    end
    // Parity and CRC checks of the bus: SDR write, HDR write, HDR read
    if ($test$plusargs("NOCHK")) wr(1, A_SFTY_EN, 32'(SF_ALL & ~9'h020));   // +NOCHK: bus checker off, only for the search of a failure
    chk_off = 1; wr(1, A_SFTY_INJ, 32'h5A01_0009); #300; put_tx(0, 0, '{8'h12, 8'h34}); cmd(0, c_reg(4, 0, 0, 0, 0, 0, 1), 32'h0002_0000); #30us; ent("SDR parity error of the target", 0, 1); rd(1, A_SFTY_INJ_STS, v); eq("sel 9 is used", v, 32'h2);
    pair_up(32'h5); chk_off = 1; wr(1, A_SFTY_INJ, 32'h5A01_000A); #300; put_tx(0, 0, '{8'h12, 8'h34}); cmd(0, c_reg(4, 1, 8'h23, 0, 6, 0, 1), 32'h0002_0000); #30us; rd(1, A_T_MSG, v); chk("HDR error of the target", v[31] && v[30:28] inside {3'd1, 3'd2}, $sformatf("%h", v)); rd(1, A_SFTY_INJ_STS, v); eq("sel 10 is used", v, 32'h2);
    pair_up(32'h5); chk_off = 1; put_tx(1, 1, '{8'h45, 8'h67}); wr(1, A_T_TX_MSG, 2); #1us; wr(0, A_SFTY_INJ, 32'h5A01_000B); #300; cmd(0, c_reg(5, 1, 8'h24, 0, 6, 1, 1), 32'h0002_0000); poll(0, A_PIO_STS, 32'h10, 32'h10, 100, ok); rd(0, A_RESP_PORT, v); chk("HDR error of the controller", ok && v[31:28] inside {4'h1, 4'h2}, $sformatf("%h", v)); rd(0, A_SFTY_INJ_STS, v); eq("sel 11 is used", v, 32'h2);
    // Cancelled request, lock, normal traffic with all mechanisms on
    pair_up(32'h5); chk_off = 0; wr(1, A_SFTY_INJ, 32'h5A01_0009); #300; rd(1, A_SFTY_INJ_STS, v); eq("request waits", v, 32'h1); wr(1, A_SFTY_INJ, 32'h5A01_0000); #300; rd(1, A_SFTY_INJ_STS, v); eq("request is cancelled", v, 0); for (int n = 0; n < 2; n++) wr(n, A_SFTY_CTRL, 32'h3_0D01);
    put_tx(0, 0, '{8'h9A, 8'hBC}); cmd(0, c_reg(6, 0, 0, 0, 0, 0, 1), 32'h0002_0000); resp(0, "normal write after the start-up test", 6, 0, 2); tmsg("normal entry", 1, 0, 0, 0, 2); get_rx("normal data", 1, 1, '{8'h9A, 8'hBC}); sf_sts("no event in A", 0, 0); sf_sts("no event in B", 1, 0);
  end
endtask
// Steps SF04 to SF08 for a mechanism that needs no traffic
task automatic inj_one(input int n, input int s, input int g);
  logic ok; logic [31:0] v; logic [1:0] al; string id; id = $sformatf("dev %0d sel %0d grp %0d", n, s, g); sf_clear(); sf_allow(11'h1 << (s - 1), 1); wr(n, A_SFTY_INJ, {8'h5A, 8'h1, 4'h0, 4'(g), 4'h0, 4'(s)}); if (s == 1) rd(n, A_VERSION, v);
  poll(n, A_SFTY_INJ_STS, 32'h2, 32'h2, 20, ok); rd(n, A_SFTY_INJ_STS, v); eq({id, ": done, not refused"}, v, 32'h2); al = n == 0 ? d[0].alarm : d[1].alarm; chk({id, ": alarm"}, al == 2'b10, $sformatf("%b", al)); sf_sts({id, ": one status bit"}, n, 11'h1 << (s - 1)); #300; sf_clr(id, n); sf_allow(0);
endtask
// Queue code: the queue is used once, by the traffic that fills it
task automatic inj_ecc(input int n, input int g, input int two);
  logic ok; logic [31:0] v; string id; id = $sformatf("queue code grp %0d two %0d", g, two); sf_allow(0); pair_up(32'h5); chk_off = 1; sf_allow(two == 0 ? 11'h200 : 11'h204, two != 0); sf_clear(); wr(n, A_SFTY_INJ, {8'h5A, 8'h1, 3'h0, 1'(two), 4'(g), 4'h0, 4'h3}); #300;
  case (g)
    0, 1: cmd(0, c_imm(1, 1, 8'h00, 0, 0, 1, 1), 32'h1);
    2:    wr(1, A_T_REQ, {8'h5C, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01});
    3, 6, 7: begin put_tx(0, 0, '{8'h21, 8'h43}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0002_0000); end
    default: begin put_tx(1, 1, '{8'h65, 8'h87}); wr(1, A_T_TX_MSG, 2); #1us; cmd(0, c_reg(1, 0, 0, 0, 0, 1, 1), 32'h0002_0000); end
  endcase
  #20us; rd(n, A_SFTY_INJ_STS, v); eq({id, ": done, not refused"}, v, 32'h2); sf_sts({id, ": status"}, n, two == 0 ? 11'h200 : 11'h004); sf_al({id, ": alarm only for two bits"}, n, two != 0); chk_off = 0;
endtask
