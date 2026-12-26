// Test ID, priority: T31, high. Purpose: controller role from the design to an independent device and back.
// Specification trace: REQ-FUNC-005, TEST-005, WF-012; sequence 11.2.9; CFG-FULL. Expected behaviour: I3C Basic v1.2 section 6.5.3.2, by rt0 (target side) and rc (controller side).
// Sequence: A assigns rt0 -> role request of rt0 -> GETACCCR -> rc drives the bus -> write to A as target -> role request of A -> rc gives the role -> A writes to rt0.
// Oracle: rt0 checks the frame, rc checks that the bus is really released; the contention counter sees every overlap with different levels.
// Checks: acknowledge, role state of A, address answer, transfers by both owners, no contention, no floating line.
// Config: design A starts as controller and becomes target; rt0 is the new device and rc drives the bus in its name; B is off. Reset before the first access.
// Defect: wrong parity in the GETACCCR answer (fault 31 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 31 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t31_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t31_ref_handoff;
  logic ok, a0, nk; logic [31:0] v; logic [7:0] rs; bq_t z; int c; tname = "T31"; z = {}; ho = 1; reset_all();
  wr(0, A_CONFIG, 32'h12); wr(0, A_DAT, dat(DB0, 7'h00, 3'b000, 0)); wr(0, A_SC_CHAR, 32'h06C0_0964); wr(0, A_SC_PID, 32'h1111_0000); wr(0, A_SC_GCAP, 0); wr(0, A_SC_CTRL, 32'h4000_F00C);
  rt0.pid = RPID0; rt0.bcr = 8'h66; rt0.power_on(); rt0.en = 1; ctrl_on(0); #5us; cmd(0, c_daa(1, 8'h07, 0, 1, 1), 0); resp(0, "assignment of rt0", 1, 0, -1); #1us;
  rt0.req_crr(a0, 100000.0); chk("role request acknowledged", a0); #2us; ibi_get("role request", {DB0, 1'b0}, z);
  wr(0, A_SC_CTRL, 32'h4000_F008); chk_off = 1; cmd(0, {24'h800007, 8'h27}, 0);
  fork begin : w for (int i = 0; i < 2000 && !rt0.role_taken; i++) #100; chk("rt0 has the role", rt0.role_taken); rc.en = 1; rc.active = 0; rc.become_active(ok); chk("rc has the bus", ok); end join
  resp(0, "handoff response", 4, 0, -1); #5us; rd(0, A_HC_STATE, v); eq("A gave the role away", v[2], 0); rt0.role_taken = 0; rt0.crr_en = 1; wr(0, A_SC_CTRL, 32'h4000_F00F); wr(0, A_T_CTRL, 32'h1);
  rc.priv_write(7'h08, '{8'hE1, 8'hE2}, 1, nk); chk("A acknowledges as target", !nk); #1us; tmsg("entry in A", 0, 0, 0, 0, 2); get_rx("data in A", 0, 1, '{8'hE1, 8'hE2}); rc.priv_write(DB0, '{8'h3C}, 1, nk); chk("rt0 answers rc", !nk);
  // back to A: request by A, then GETACCCR by rc
  begin logic g; logic [7:0] h; bq_t r; wr(0, A_SC_CTRL, 32'h4000_F02F);   // the received data set rx_nak: cleared after the read, as MF04 asks
    rc.serve(1, 4, 100000.0, g, h, r); chk("role request of A", g && h == 8'h10, $sformatf("%b %h", g, h)); end
  #2us; rc.give_role(7'h08, nk, rs); chk("GETACCCR answer of A", !nk && rs == {7'h08, ~^7'h08}, $sformatf("%b %h", nk, rs)); poll(0, A_HC_STATE, 4, 4, 100, ok); chk("A is active again", ok);
  #20us; rt_clear(); mon.q.delete(); put_tx(0, 0, '{8'h5A, 8'h5B}); cmd(0, c_reg(5, 0, 0, 0, 0, 0, 1), 32'h0002_0000); resp(0, "write of A after the return", 5, 0, 2); #1us; rrec("data in rt0", 0, 0, k_priv(DB0, 0), 0, '{8'h5A, 8'h5B}); ref_ok();
endtask
