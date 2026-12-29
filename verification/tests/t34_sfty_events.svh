// Test ID, priority: T34, high. Purpose: queue overflow and read of an empty queue are recorded in every build and change nothing else.
// Specification trace: REQ-SAFE-001, REQ-SAFE-012, TEST-023; ERR-002, section 11.3; CFG-FULL, CFG-ASILB, CFG-ASILD.
// Sequence: capability -> each queue filled past its depth -> read of each empty queue -> alarm enable of the overflow -> normal traffic.
// Oracle: status word expected after each access, alarm pair, depth of the queues in the workbook; hm checks each read as well.
// Checks: capability value, no bit before the depth is reached, bit 8 after one word more, bit 10 after a read of an empty port, no alarm, alarm for the overflow only when enabled, transfer afterwards.
// Config: A is controller, B is target; with ASIL = 0 the code inputs have random values in every test. Reset before the first access.
// Defect: the overflow event is not recorded (fault 34 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 34 --seeds 1; build by scripts/build.sh with +define+ASIL=0, 1 or 2. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t34_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t34_sfty_events;
  logic ok; logic [31:0] v; tname = "T34"; reset_all();
  rd(0, A_SFTY_CAP, v); eq("capability", v, ASIL == 2 ? 32'hFF02 : ASIL == 1 ? 32'hEF01 : 32'h0); sf_sts("no event after reset", 0, 0, 11'h7FF);
  ovf_one("command queue", 0, A_CMD_PORT, 32); ovf_one("transmit queue", 0, A_DATA_PORT, 64); ovf_one("target transmit queue", 0, A_T_TX_PORT, 64);
  unf_one("response port", A_RESP_PORT); unf_one("receive port", A_DATA_PORT); unf_one("IBI port", A_IBI_PORT); unf_one("target receive port", A_T_RX_PORT); unf_one("target message port", A_T_MSG);
  // The overflow drives the alarm only when bit 8 is enabled; the read of an empty queue never does
  if (ASIL != 0) begin
    wr(0, A_SFTY_EN, 32'h1FF & 32'(SF_ALL) | 32'h100); sf_allow(0, 1); rd(0, A_RESP_PORT, v); #200; sf_al("read of an empty queue, no alarm with all enables", 0, 0); wr(0, A_SFTY_STS, 32'h400);
    wr(0, A_DATA_PORT, 0); #200; sf_al("overflow with its enable", 0, 1); chk("lines keep their state: no release for bit 8", !d[0].rel); sf_clr("overflow", 0); sf_allow(0);
  end
  // The bus fills the message queue of the target (depth 8): the ninth message is lost and reported
  pair_up(); sf_sts("target before the messages", 1, 0, 11'h7FF);
  for (int i = 0; i < 9; i++) begin
    // The host model sees only software writes, so it is told here that a message will be lost
    if (i == 8) d[1].hm.k0[5][8] = 0;
    put_tx(0, 0, '{8'(i)}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, $sformatf("message %0d", i), 1, 0, 1); #1us; sf_sts($sformatf("target status after message %0d", i), 1, i == 8 ? 11'h100 : 11'h0, 11'h7FF);
  end
  sf_al("lost message: no alarm without its enable", 1, 0); for (int i = 0; i < 8; i++) tmsg($sformatf("kept message %0d", i), 1, 0, 0, 0, 1);
  rd(1, A_T_MSG, v); eq("the ninth message is not in the queue", v[31], 0); #200; sf_sts("lost message and read of the empty queue", 1, 11'h500, 11'h7FF); wr(1, A_SFTY_STS, 32'h500); #200; sf_sts("cleared", 1, 0, 11'h7FF);
  pair_up(); put_tx(0, 0, '{8'h3C, 8'hC3, 8'h96}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0003_0000); resp(0, "write afterwards", 1, 0, 3); tmsg("entry", 1, 0, 0, 0, 3); get_rx("data", 1, 1, '{8'h3C, 8'hC3, 8'h96});
endtask
task automatic ovf_one(input string id, input int n, input logic [15:0] a, input int depth);
  for (int i = 0; i < depth; i++) wr(n, a, 32'h4000_0007); #200; sf_sts({id, " full: no event yet"}, n, 0, 11'h7FF); wr(n, a, 32'h4000_0007); if (a == A_CMD_PORT) wr(n, a, 32'h0); #200;
  sf_sts({id, ": one word more"}, n, 11'h100, 11'h7FF); sf_al({id, ": no alarm"}, n, 0); wr(n, A_SFTY_STS, 32'h100); #200; sf_sts({id, ": cleared"}, n, 0, 11'h7FF);
endtask
task automatic unf_one(input string id, input logic [15:0] a);
  logic [31:0] v; rd(0, a, v); eq({id, " empty: reads 0"}, v, 0); #200; sf_sts({id, ": event"}, 0, 11'h400, 11'h7FF); sf_al({id, ": no alarm"}, 0, 0); wr(0, A_SFTY_STS, 32'h400); #200; sf_sts({id, ": cleared"}, 0, 0, 11'h7FF);
endtask
