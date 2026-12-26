// Test ID, priority: T30, high. Purpose: requests of the design as target to an independent controller model, with a second target model on the bus.
// Specification trace: REQ-FUNC-004, TEST-004, TEST-011, WF-006, WF-021; CFG-FULL. Expected behaviour: I3C Basic v1.2 section 4.3.6, by rc and rt0.
// Sequence: Hot-Join -> assignment of the design and of rt0 -> IBI with payload -> refusal -> request during a header of the controller -> arbitration between the design and rt0 in both orders.
// Oracle: header and payload seen by rc against the request registers of the design.
// Checks: request time, header, payload, result codes, repeated request after a lost arbitration, no violation, no contention.
// Config: design B is target, the model rc is the controller; Hot-Join enabled in B, rt0 is a second target. Reset before the first access.
// Defect: lost arbitration is not noticed (fault 30 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 30 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t30_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t30_ref_tgt_req;
  logic ok, nk, g, a0; logic [31:0] v; logic [7:0] h; bq_t r, z; logic [6:0] da[$]; int n; logic [63:0] id[$]; logic a[$]; tname = "T30"; z = {}; ref_ctrl(32'h11);
  // the filter of the design is still on: the header of the request has Fast-mode Plus times (4.3.2.1.1)
  rc.t_cas = 260; rc.t_low_od = 500; rc.t_high_od = 260; rc.t_low = 300; rc.t_su_sto = 260; rc.serve(1, 8, 600000.0, g, h, r); rc.t_cas = 40; rc.t_low_od = 200; rc.t_high_od = 40; rc.t_low = 40; rc.t_su_sto = 40; chk("Hot-Join request", g && h == 8'h04 && r.size() == 0, $sformatf("%b %h", g, h)); #2us; rd(1, A_T_IRQ_RAW, v); chk("Hot-Join event", v[4]);
  ref_wake(); rt0.pid = 48'h0011_2233_4455; rt0.bcr = 8'h26; rt0.power_on(); rt0.chk_first = 0; rt0.en = 1;   // it joins after the slow header
  #5us; da = '{7'h30, DA0}; rc.entdaa(da, n, id, a); chk("two devices assigned", n == 2 && id[0] == 64'h0011_2233_4455_2600 && id[1] == 64'h04B2_1234_5678_2611, $sformatf("%0d", n)); rc.bcr2[7'h30] = 1; #1us; chk("the lower identity is first", rt0.da == 7'h30); rd(1, A_T_ADDR, v); eq("address of the design", v[23:16], {1'b1, DA0}); wr(1, A_T_IRQ_RAW, 32'h3FFF);
  wr(1, A_T_REQ_DAT, 32'h0000_BBAA); wr(1, A_T_REQ, {8'h5C, 5'h0, 3'd2, 6'h0, 2'd0, 8'h01}); rc.serve(1, 8, 100000.0, g, h, r); chk("IBI with payload", g && h == R0 && qeq(r, '{8'h5C, 8'hAA, 8'hBB}), $sformatf("%b %h %s", g, h, qs(r))); #1us; rd(1, A_T_REQ_STS, v); eq("result accepted", v & 32'h71, 32'h10);
  wr(1, A_T_REQ, {8'h77, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); rc.serve(0, 8, 100000.0, g, h, r); chk("refused IBI", g && h == R0); #3us; rd(1, A_T_REQ_STS, v); $display("  request status after the refusal %h", v); chk("result refused", v[6:4] == 2, $sformatf("%h", v));
  // the request meets a header of the controller
  rc.arb_lost = 0; wr(1, A_T_REQ, {8'h42, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); rc.priv_write(DA0, '{8'h10, 8'h20}, 1, nk); chk("write done", !nk); #1us; tmsg("write entry", 1, 0, 0, 0, 2); get_rx("write data", 1, 1, '{8'h10, 8'h20});
  if (rc.arb_lost) chk("request won the header", rc.arb_hdr == R0 && qeq(rc.ibi_d, '{8'h42}), $sformatf("%h %s", rc.arb_hdr, qs(rc.ibi_d))); else begin rc.serve(1, 8, 100000.0, g, h, r); chk("request after the write", g && h == R0 && qeq(r, '{8'h42}), $sformatf("%b %h", g, h)); end #1us; rd(1, A_T_REQ_STS, v); eq("result accepted, second", v & 32'h71, 32'h10);
  // arbitration: rt0 with a lower, then with a higher address
  for (int k = 0; k < 2; k++) begin logic [6:0] ra; ra = k == 0 ? 7'h30 : 7'h3A; if (k == 1) begin rc.setnewda(7'h30, 7'h3A, nk); #2us; chk("rt0 moved", rt0.da == 7'h3A); rc.bcr2[7'h3A] = 1; end
    // both requests are pending before the bus is available again (1 us after the STOP), so both take part in the same header
    rc.ccc_bc(8'h00, '{8'h01}, nk); rt0.rq_lost = 0; fork rt0.req_ibi('{8'hC1, 8'hC2}, a0, 300000.0); wr(1, A_T_REQ, {8'h43, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01});
      begin rc.serve(1, 8, 100000.0, g, h, r); chk("first of two requests", g && (k == 0 ? h == {ra, 1'b1} && qeq(r, '{8'hC1, 8'hC2}) : h == R0 && qeq(r, '{8'h43})), $sformatf("%h %s", h, qs(r))); rc.serve(1, 8, 100000.0, g, h, r); chk("second of two requests", g && (k == 1 ? h == {ra, 1'b1} && qeq(r, '{8'hC1, 8'hC2}) : h == R0 && qeq(r, '{8'h43})), $sformatf("%h %s", h, qs(r))); end join
    chk("model request acknowledged", a0); #1us; rd(1, A_T_REQ_STS, v); eq("request of the design accepted", v & 32'h71, 32'h10); end
  // disabled by DISEC
  rc.ccc_wr(8'h81, 0, 0, DA0, '{8'h01}, nk); #1us; wr(1, A_T_REQ, {8'h44, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); rc.serve(1, 8, 20000.0, g, h, r); chk("no request while disabled", !g, $sformatf("%h", h)); ref_ok();
endtask
