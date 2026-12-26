// Test ID, priority: T26, high. Purpose: requests of independent target models to the design as controller: interrupts, arbitration, role request, Hot-Join.
// Specification trace: REQ-FUNC-002, REQ-FUNC-005, TEST-002, WF-009 to WF-011; CFG-FULL. Expected behaviour: I3C Basic v1.2 section 4.3.6, by rt0 and rt1.
// Sequence: IBI on a free bus -> two requests at once -> request during the header of a command -> refusal with disable -> role request -> Hot-Join and assignment.
// Oracle: result seen by the model against the IBI queue of the design.
// Checks: acknowledge, payload, order by address, nothing lost, disabled events, Hot-Join status, address, no violation, no contention.
// Config: design A is controller, the models rt0 and rt1 are the targets, design B is off; no address assigned before the test. Reset before the first access.
// Defect: acknowledge of a request released only after the hold time (BUG-025) (fault 26 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 26 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t26_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t26_ref_req;
  logic ok, a0, a1; logic [31:0] v; bq_t z; tname = "T26"; z = {}; rt1.hj_dev = 1; rt1.hj_en = 0; ref_targets(); rt1.hj_en = 0; wr(0, A_QUE_THR, 32'h0110_0101);
  cmd(0, c_daa(1, 8'h07, 1, 1, 1), 0); resp(0, "assignment of rt0", 1, 0, -1); #1us; chk("rt0 has the address", rt0.da_vld && rt0.da == DB1); chk("a Hot-Join device waits", !rt1.da_vld);
  rt0.req_ibi('{8'h5C, 8'hAA, 8'hBB}, a0, 100000.0); chk("IBI acknowledged", a0); #2us; ibi_get("IBI", {DB1, 1'b1}, '{8'h5C, 8'hAA, 8'hBB});
  // Hot-Join: 200 us of idle bus
  rt1.hj_en = 1; rt1.req_hj(a1, 500000.0); chk("Hot-Join acknowledged", a1); #2us; ibi_get("Hot-Join", 8'h04, z);
  cmd(0, c_daa(2, 8'h07, 0, 1, 1), 0); resp(0, "assignment of rt1", 2, 0, -1); #1us; chk("rt1 has the address", rt1.da_vld && rt1.da == DB0, $sformatf("%b %h", rt1.da_vld, rt1.da)); ref_ok("REF after the Hot-Join");
  // two requests at once: the lower address wins, the other follows
  fork rt0.req_ibi('{8'h01, 8'h02}, a0, 200000.0); rt1.req_ibi('{8'h81}, a1, 200000.0); join
  chk("both acknowledged", a0 && a1); chk("the higher address lost the arbitration", rt0.rq_lost == 1 && rt1.rq_lost == 0, $sformatf("%0d %0d", rt0.rq_lost, rt1.rq_lost)); #2us; ibi_get("first request", {DB0, 1'b1}, '{8'h81}); ibi_get("second request", {DB1, 1'b1}, '{8'h01, 8'h02});
  // a request in the header of a command
  rt_clear(); put_tx(0, 0, '{8'hE1, 8'hE2}); wr(0, A_CMD_PORT, c_reg(3, 0, 0, 1, 0, 0, 1));
  fork rt1.req_ibi('{8'h42, 8'h43}, a1, 200000.0); begin #900; wr(0, A_CMD_PORT, 32'h0002_0000); end join
  chk("request acknowledged", a1); resp(0, "command done once", 3, 0, 2); #2us; rrec("data of the command", 0, 0, k_priv(DB1, 0), 0, '{8'hE1, 8'hE2}); ibi_get("request at the command", {DB0, 1'b1}, '{8'h42, 8'h43});
  // long payload
  rt0.req_ibi('{8'h10, 8'h11, 8'h12, 8'h13, 8'h14, 8'h15, 8'h16, 8'h17, 8'h18}, a0, 100000.0); chk("long IBI acknowledged", a0); #2us; ibi_get("long IBI", {DB1, 1'b1}, '{8'h10, 8'h11, 8'h12, 8'h13, 8'h14, 8'h15, 8'h16, 8'h17, 8'h18});
  // refusal followed by the disable command
  wr(0, A_DAT+8, dat(DB1, 0, 3'b011, 0)); wr(0, A_IBI_NTF, 32'h8); rt0.req_ibi('{8'h33}, a0, 100000.0); chk("IBI refused", !a0); #10us; chk("interrupts of rt0 disabled", !rt0.ibi_en && rt1.ibi_en); rd(0, A_IBI_PORT, v); chk("refusal reported", v[31] && v[15:8] == {DB1, 1'b1}, $sformatf("%h", v));
  // role request
  wr(0, A_DAT+8, dat(DB1, 0, 3'b001, 0)); rt0.req_crr(a0, 100000.0); chk("role request acknowledged", a0); #2us; ibi_get("role request", {DB1, 1'b0}, z); ref_ok();
endtask
// One entry of the IBI queue: accepted status word, then the payload
task automatic ibi_get(input string id, input logic [7:0] h, input bq_t b);
  logic ok; logic [31:0] v; int bad; bad = 0; poll(0, A_PIO_STS, 32'h4, 32'h4, 50, ok); rd(0, A_IBI_PORT, v); eq({id, " status"}, ibi_id(v), {16'h0, h, 8'(b.size())});
  foreach (b[i]) begin if (i % 4 == 0) rd(0, A_IBI_PORT, v); if (v[8*(i%4) +: 8] != b[i]) bad++; end chk({id, " payload"}, ok && bad == 0, $sformatf("%0d bytes wrong", bad));
endtask
