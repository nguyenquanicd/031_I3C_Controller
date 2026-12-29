// Test ID, priority: T37, high. Purpose: pad monitor, progress watchdog and lock of the safety settings.
// Specification trace: REQ-SAFE-008, REQ-SAFE-009, REQ-SAFE-010, TEST-028; sections 18.5 and 18.6, ERR-029, ERR-030; CFG-ASILB, CFG-ASILD.
// Sequence: each line stuck at 0 and at 1 during traffic -> SCL driven in the target role -> five timers of the watchdog, one after the other -> lock and later writes.
// Oracle: times of section 18.5 (4 core cycles for the drive, 4 phases or 4095 cycles for a line, limit times 1024 cycles for a timer), status word, pad enables.
// Checks: event within the stated time and not before the limit, alarm, both lines released, no event of a legal pause, settings unchanged after the lock, lock ended by the reset.
// Config: A is controller, B is target; the bench holds the lines or stops the progress of an engine. With ASIL = 0 nothing is built in and only the settings are read. Reset before every case.
// Defect: the pad monitor does not look at SDA (fault 37 of scripts/negative.py); the lock does not hold the enables (fault 137 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 37 --seeds 1; build by scripts/build.sh with +define+ASIL=0, 1 or 2. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t37_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t37_pad_wdg;
  logic ok; logic [31:0] v; realtime t; real lim; tname = "T37"; reset_all();
  if (ASIL != 0) begin
    for (int i = 0; i < 4; i++) begin
      sf_allow(0); pair_up(); lines_on = 0; chk_off = 1; sf_allow(11'h0E0, 1); sf_clear(); put_tx(0, 0, '{8'h55, 8'hAA, 8'h33, 8'hCC, 8'h0F, 8'hF0, 8'h5A, 8'hA5}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0008_0000); @(negedge sda); #400;
      case (i) 0: tb_scl_low = 1; 1: tb_sda_low = 1; 2: stk_scl = 1; default: stk_sda = 1; endcase
      sf_wait(0, 6, 9000.0, ok, t); chk($sformatf("%s stuck at %0d is found", i[0] ? "SDA" : "SCL", i / 2), ok, $sformatf("%0.0f ns", t)); #20; chk("both lines released", !p_scl_oe[0] && !p_sda_oe[0]); sf_al("alarm of the pad monitor", 0, 1);
      rd(0, A_SFTY_STS, v); chk("status bit of the pad monitor", v[6]); tb_scl_low = 0; tb_sda_low = 0; stk_scl = 0; stk_sda = 0; #1us;
    end
    // Drive by the wrong role: B is a target and must not drive SCL
    sf_allow(0); pair_up(); lines_on = 0; chk_off = 1; sf_allow(11'h0E0, 1); sf_clear(); f_scl_b = 1; sf_wait(1, 6, 100.0, ok, t); chk("SCL driven in the target role is found", ok && t < 14 * 1.667, $sformatf("%0.1f ns", t)); #10; chk("B releases SCL", !p_scl_oe[1]); f_scl_b = 0; #100; sf_clr("drive of the wrong role", 1);
    // Watchdog with the limit 4: event after 4 to 6 time bases of 1024 cycles
    lim = 1024 * 1.667;
    for (int i = 0; i < 5; i++) begin
      sf_allow(0); if (i == 1 || i == 2) begin ext_pu = 1; reset_all(); wr(0, A_CONFIG, 32'h2); wr(0, A_PIO_STS_EN, 32'h23F); wr(0, A_HC_CTRL, 32'h8000_0000); poll(0, A_HC_STATE, 4, 4, 100, ok); #2us; end else pair_up();
      lines_on = 0; chk_off = 1; wr(0, A_SFTY_CTRL, 32'h400); wr(1, A_SFTY_CTRL, 32'h400); wr(0, A_SFTY_EN, 32'h80); wr(1, A_SFTY_EN, 32'h80); sf_allow(11'h0FE, 1); d[0].sf.df_ok = 1; d[1].sf.df_ok = 1;
      if (i == 0) begin put_tx(0, 0, '{8'h1, 8'h2}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0002_0000); @(negedge sda); end sf_clear();
      case (i) 0: f_nobit = 1; 1: tb_scl_low = 1; 2: tb_sda_low = 1; 3: f_req = 1; default: f_role = 1; endcase
      sf_wait(i == 3 ? 1 : 0, 7, 8 * lim, ok, t); chk($sformatf("watchdog timer %0d ends in time", i), ok && t > 3.9 * lim && t < 6.1 * lim, $sformatf("%0.0f ns, time base %0.0f ns", t, lim)); #20; sf_al("alarm of the watchdog", i == 3 ? 1 : 0, 1); chk("lines released", i == 3 ? !p_sda_oe[1] : (!p_scl_oe[0] && !p_sda_oe[0]));
      f_nobit = 0; tb_scl_low = 0; tb_sda_low = 0; f_req = 0; f_role = 0; #100; ext_pu = 0; d[0].sf.df_ok = 0; d[1].sf.df_ok = 0;
    end
    // A pause shorter than the limit is legal
    sf_allow(0); ext_pu = 1; reset_all(); wr(0, A_CONFIG, 32'h2); wr(0, A_SFTY_CTRL, 32'h400); wr(0, A_HC_CTRL, 32'h8000_0000); poll(0, A_HC_STATE, 4, 4, 100, ok); #2us; tb_scl_low = 1; #(2.9 * lim); tb_scl_low = 0; #2us; sf_sts("no event for a pause below the limit", 0, 0); ext_pu = 0;
    // BUG-030: the stretch time-out is off (limit 0) and SCL is held low inside a transfer; only the watchdog can end it
    sf_allow(0); pair_up(); lines_on = 0; chk_off = 1; rd(0, A_TM_STR, v); chk("reset value of the stretch limit is not 0", v != 0, $sformatf("%h", v)); wr(0, A_TM_STR, 0); rd(0, A_TM_STR, v); eq("stretch time-out off", v, 0);
    wr(0, A_SFTY_CTRL, 32'h400); wr(1, A_SFTY_CTRL, 32'h400); wr(0, A_SFTY_EN, 32'h80); wr(1, A_SFTY_EN, 32'h80); sf_allow(11'h0FE, 1); d[0].sf.df_ok = 1; d[1].sf.df_ok = 1;
    put_tx(0, 0, '{8'h1, 8'h2}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0002_0000); @(negedge sda); sf_clear(); tb_scl_low = 1; sf_wait(0, 7, 8 * lim, ok, t); chk("SCL held low in a transfer is found with the stretch time-out off", ok && t > 3.9 * lim && t < 6.1 * lim, $sformatf("%0.0f ns", t));
    #20; sf_al("alarm for the held SCL", 0, 1); chk("lines released with SCL held low", !p_scl_oe[0] && !p_sda_oe[0]); tb_scl_low = 0; #100; d[0].sf.df_ok = 0; d[1].sf.df_ok = 0;
  end
  // Lock: the settings keep their values until the next reset
  sf_allow(0); reset_all(); chk_off = 0; wr(0, A_SFTY_CTRL, 32'h0001_2300); rd(0, A_SFTY_CTRL, v); eq("limit before the lock", v, 32'h0001_2300); wr(0, A_SFTY_EN, 32'h055); rd(0, A_SFTY_EN, v); eq("enables before the lock", v, 32'h055);
  if (ASIL != 0) begin
    wr(0, A_SFTY_CTRL, 32'h0001_2301); wr(0, A_SFTY_CTRL, 32'h000A_BC00); #100; rd(0, A_SFTY_CTRL, v); eq("limit and lock after a write", v, 32'h0001_2301); wr(0, A_SFTY_EN, 32'h1AA); #100; rd(0, A_SFTY_EN, v); eq("enables after a write", v, 32'h055);
    sf_allow(11'h001, 1); d[0].sf.x_adr = 1; rd(0, A_VERSION, v); #0.2 d[0].sf.x_adr = 0; #100; sf_al("the alarm still works after the lock", 0, 1); sf_clr("after the lock", 0); sf_allow(0); reset_all(); wr(0, A_SFTY_CTRL, 32'h0004_5600); #100; rd(0, A_SFTY_CTRL, v); eq("a reset ends the lock", v, 32'h0004_5600);
  end hm_ok("safety settings");
endtask
