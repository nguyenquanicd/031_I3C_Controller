// Test ID, priority: T35, high. Purpose: every wrong APB code is found, correct codes never are; the register copy sees one-sided changes.
// Specification trace: REQ-SAFE-002, REQ-SAFE-003, TEST-024; section 18.3, ERR-023, ERR-024; CFG-ASILB, CFG-ASILD.
// Sequence: for three clock ratios random accesses with correct codes -> each address, control, data and code bit wrong -> two wrong bits -> one bit of the register copy forced.
// Oracle: codes of the independent module i3c_sfty_chk (formulas of section 18.3); status word and alarm expected for each access.
// Checks: no event with correct codes at mapped and unmapped addresses, one status bit and the alarm for each wrong code, transfer still done, read data code of every read (assertion S1), status and released lines for the copy.
// Config: device A without bus traffic, core to APB clock 3:1, 1:1 and 1:3. With ASIL = 0 the codes are random and nothing may happen. Reset before the first access.
// Defect: the write data code is not checked (fault 35 of scripts/negative.py); a difference of the register copy is ignored (fault 135 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 35 --seeds 1; build by scripts/build.sh with +define+ASIL=0, 1 or 2. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t35_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t35_apb_code;
  logic [31:0] v; logic ok; realtime t; int b1, b2; tname = "T35";
  for (int r = 0; r < 3; r++) begin
    t_core = r == 2 ? 5.0 : 1.667; t_corb = t_core; t_apb = r == 0 ? 5.0 : 1.667; #20; sf_allow(0); reset_all();
    for (int i = 0; i < 250; i++) begin
      automatic logic [15:0] a = $urandom_range(0, 3) == 0 ? 16'($urandom) & 16'hFFFC : hr_addr();
      if (a[15:12] == 0 || a >= 16'h1A00 || a >= 16'h1200) begin if ($urandom_range(0, 1) == 1 && a >= 16'h1200 && a < 16'h1280) wr(0, a, $urandom); else rd(0, a, v); end end
    sf_sts($sformatf("random accesses with correct codes, ratio %0d", r), 0, 0); hm_ok("accesses with correct codes");
    wr(0, A_SFTY_STS, 32'h500); #(12 * t_core); sf_sts($sformatf("queue events of the random accesses are cleared, ratio %0d", r), 0, 0, 11'h7FF);
    if (ASIL != 0) begin
      sf_allow(11'h001, 1);
      for (int i = 0; i < 31; i++) code_one($sformatf("address word or code, bit %0d", i), i < 24 ? 24'h1 << i : 0, 0, i < 24 ? 0 : 7'h1 << (i - 24), 0, i[0]);
      for (int i = 0; i < 39; i++) code_one($sformatf("write data or code, bit %0d", i), 0, i < 32 ? 32'h1 << i : 0, 0, i < 32 ? 0 : 7'h1 << (i - 32), 1);
      for (int i = 0; i < 20; i++) begin b1 = $urandom_range(0, 23); do b2 = $urandom_range(0, 23); while (b2 == b1); code_one($sformatf("address word, bits %0d and %0d", b1, b2), (24'h1 << b1) | (24'h1 << b2), 0, 0, 0, i[0]); end
      for (int i = 0; i < 20; i++) begin b1 = $urandom_range(0, 31); do b2 = $urandom_range(0, 31); while (b2 == b1); code_one($sformatf("write data, bits %0d and %0d", b1, b2), 0, (32'h1 << b1) | (32'h1 << b2), 0, 0, 1); end
      sf_allow(0); sf_sts("nothing left", 0, 0);
    end
  end
  if (ASIL != 0) begin
    t_core = 1.667; t_apb = 5.0; #20; reset_all(); wr(0, A_TM_OD, 32'h0018_0078); #200; sf_allow(11'h002, 1); f_copy = 1; sf_wait(0, 1, 2000.0, ok, t); chk("difference of one bit in the register copy is found", ok, $sformatf("%0.0f ns", t)); #50;
    sf_al("alarm for the register copy", 0, 1); chk("lines are released", !p_scl_oe[0] && !p_sda_oe[0]); sf_sts("only the bit of the register copy", 0, 11'h002); f_copy = 0; #20; wr(0, A_TM_OD, 32'h0018_0078); #300; sf_clr("copies equal again", 0); sf_allow(0);
  end
endtask
// One write or read with a wrong code: the transfer is done, one status bit, alarm, clear
task automatic code_one(input string id, input logic [23:0] xa, input logic [31:0] xd, input logic [6:0] ca, input logic [6:0] cd, input logic we);
  logic [31:0] v, w; logic [1:0] al; logic [31:0] s; w = {4'h0, 12'($urandom), 4'h0, 12'($urandom)};
  wr(0, A_TM_OD, ~w & 32'h0FFF_0FFF); d[0].sf.x_adr = xa; d[0].sf.x_dat = xd; d[0].sf.x_adr_c = ca; d[0].sf.x_dat_c = cd; if (we) wr(0, A_TM_OD, w); else rd(0, A_TM_OD, v); #0.2 d[0].sf.x_adr = 0; d[0].sf.x_dat = 0; d[0].sf.x_adr_c = 0; d[0].sf.x_dat_c = 0;
  #(12 * t_core); al = d[0].alarm; rd(0, A_SFTY_STS, s); rd(0, A_TM_OD, v); wr(0, A_SFTY_STS, 32'h7FF); #(12 * t_core);
  if (!(al == 2'b10 && s == 32'h1 && v == (we ? w : (~w & 32'h0FFF_0FFF)) && d[0].alarm == 2'b01)) chk(id, 1'b0, $sformatf("alarm %b status %h data %h/%h alarm after the clear %b", al, s, v, w, d[0].alarm)); else n_ok++;
endtask
