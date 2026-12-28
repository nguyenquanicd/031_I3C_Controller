// Test ID, priority: T36, high. Purpose: wrong bits and words from a wrong place in each of the eight queues.
// Specification trace: REQ-SAFE-004, TEST-025; section 18.4, ERR-025, ERR-026; CFG-ASILB, CFG-ASILD.
// Sequence: for each queue one wrong stored bit -> traffic -> two wrong bits -> traffic -> a word of another place -> traffic.
// Oracle: data and responses of the traffic, status word, count of corrected words; the bench changes the stored word in the memory.
// Checks: one bit: data right, count 1, no alarm; two bits and wrong place: uncorrectable event, alarm, no new command.
// Config: A is controller (queues 0 to 4), B is target (queues 5 to 7); build once with flops (MEM = 0) and once with the RAM model (MEM = 1). With ASIL = 0 the test ends after the setup. Reset before every case.
// Defect: the index is not part of the queue code (fault 36 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 36 --seeds 1; build by scripts/build.sh with +define+ASIL=0, 1 or 2. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t36_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t36_queue_code;
  tname = "T36"; pair_up(); if (ASIL != 0) for (int q = 0; q < 8; q++) for (int m = 0; m < 4; m++) ecc_one(q, m);
endtask
// m: 0 one wrong data bit, 1 one wrong code bit, 2 two wrong bits, 3 word of the place before
task ecc_one(input int q, input int m);
  logic [31:0] v; logic [7:0] b[]; logic ok, same; string id; int n, w, e, b1, b2; logic [31:0] r; localparam string QN[8] = '{"command", "response", "IBI", "transmit", "receive", "target transmit", "target receive", "target message"};
  localparam string MN[4] = '{"one data bit", "one code bit", "two bits", "wrong place"}; id = $sformatf("%s queue, %s", QN[q], MN[m]); n = q > 4 ? 1 : 0; w = q == 0 ? 64 : 32; sf_allow(m < 2 ? 11'h200 : 11'h204, m >= 2); pair_up(); same = 1; sf_clear(); rd(n, A_SFTY_STS, v); wr(n, A_SFTY_STS, 32'h7FF);
  b = new[32]; foreach (b[i]) b[i] = 8'($urandom); b1 = $urandom_range(0, w - 1); do b2 = $urandom_range(0, w + 6); while (b2 == b1); fm = m == 1 ? 72'h1 << (w + $urandom_range(0, 6)) : m == 2 ? (72'h1 << b1) | (72'h1 << b2) : 72'h1 << b1; fcp = m == 3; fq = q; fk = int'(wp[q]) + 3; fk2 = fk - 1;
  if (q == 0) wr(0, A_PIO_CTRL, 32'h1);
  case (q)
    0, 1: begin for (int i = 0; i < 5; i++) cmd(0, c_imm(i + 1, 1, 8'h00, 0, 0, 1, 1), 32'h1); if (q == 1) begin #40us; end else #1us; end
    2:    for (int i = 0; i < 3; i++) begin wr(1, A_T_REQ_DAT, 32'h0000_BBAA); wr(1, A_T_REQ, {8'(8'h50 + i), 5'h0, 3'd2, 6'h0, 2'd0, 8'h01}); poll(1, A_T_REQ_STS, 32'h71, 32'h10, 100, ok); if (!ok) same = 0; #2us; end
    3:    put_tx(0, 0, b);
    4:    begin put_tx(1, 1, b); wr(1, A_T_TX_MSG, 32); #1us; cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), 32'h0020_0000); resp(0, {id, ": read"}, 2, 0, 32); #1us; end
    5:    begin put_tx(1, 1, b); #1us; end
    6:    begin put_tx(0, 0, b); cmd(0, c_reg(2, 0, 0, 0, 0, 0, 1), 32'h0020_0000); resp(0, {id, ": write"}, 2, 0, 32); #1us; end
    7:    for (int i = 0; i < 5; i++) begin put_tx(0, 0, '{8'(i)}); cmd(0, c_reg(i + 1, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, {id, ": write"}, i + 1, 0, 1); #1us; end
    default: ;
  endcase
  fgo = 1; #1 fgo = 0; #20;
  // use of the queue; the comparison of the content counts only for one wrong bit
  case (q)
    0:  begin wr(0, A_PIO_CTRL, 32'h3); if (m < 2) for (int i = 0; i < 5; i++) resp(0, {id, ": response"}, i + 1, 0, -1); else #60us; end
    1:  for (int i = 0; i < 5; i++) begin rd(0, A_RESP_PORT, r); if (r[31:24] != 8'(i + 1)) same = 0; #100; end
    2:  for (int i = 0; i < 6; i++) begin rd(0, A_IBI_PORT, r); if (i[0] ? (r[23:0] != {16'hBBAA, 8'(8'h50 + i / 2)}) : (ibi_id(r) != {16'h0, R0, 8'd3})) same = 0; #100; end
    3:  begin cmd(0, c_reg(3, 0, 0, 0, 0, 0, 1), 32'h0020_0000); if (m < 2) begin resp(0, {id, ": write"}, 3, 0, 32); tmsg({id, ": entry"}, 1, 0, 0, 0, 32); get_rx({id, ": data"}, 1, 1, b); end else #60us; end
    4:  if (m < 2) get_rx({id, ": data"}, 0, 0, b); else repeat (8) begin rd(0, A_DATA_PORT, v); #100; end
    5:  begin wr(1, A_T_TX_MSG, 32); #1us; cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0020_0000); if (m < 2) begin resp(0, {id, ": read"}, 3, 0, 32); get_rx({id, ": data"}, 0, 0, b); end else #60us; end
    6:  if (m < 2) get_rx({id, ": data"}, 1, 1, b); else repeat (8) begin rd(1, A_T_RX_PORT, v); #100; end
    7:  for (int i = 0; i < 5; i++) begin rd(1, A_T_MSG, r); if (r != 32'h8000_0001) same = 0; #100; end
    default: ;
  endcase
  #200; rd(n, A_SFTY_STS, v); rd(n, A_SFTY_CNT, r);
  if (m < 2) begin eq({id, ": corrected, no error"}, v & 32'h2FF, 32'h200); eq({id, ": count of corrected words"}, r, 1); chk({id, ": content"}, same); sf_al({id, ": no alarm"}, n, 0); wr(n, A_SFTY_STS, 32'h7FF); #200; rd(n, A_SFTY_CNT, r); eq({id, ": count after the clear"}, r, 0); end
  else begin
    chk({id, ": uncorrectable event"}, v[2] && (v & 32'h0FB) == 0, $sformatf("%h", v)); sf_al({id, ": alarm"}, n, 1);
    if (n == 0) begin wr(0, A_HC_RST, 32'h3F); #2us; mon.q.delete(); wr(0, A_PIO_CTRL, 32'h3); cmd(0, c_imm(9, 1, 8'h00, 0, 0, 1, 1), 32'h1); #5us; chk({id, ": no new command while the alarm is on"}, mon.q.size() == 0, $sformatf("%0d tokens", mon.q.size())); end
  end
endtask
