// Test ID, priority: T03, high. Purpose: in-band interrupts: accepted with payload, refused, and colliding with a command.
// Specification trace: REQ-FUNC-002, TEST-002, WF-009, WF-010, WF-021; sequences 11.2.2, 11.2.8; CFG-FULL.
// Sequence: assignment -> IBI on a free bus -> refused IBI with disable -> enable -> IBI queued together with a write.
// Oracle: bus tokens, IBI queue content in A, request result in B, interrupt pins.
// Checks: request frame, IBI status and data, result codes 1 and 3, event disable, lost command repeated once, target data.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; pure I3C bus, address assigned by pair_up. Reset before the first access.
// Defect: interrupt without its mandatory byte (fault 3 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 3 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t03_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t03_ibi;
  logic ok; logic [31:0] v; tname = "T03"; pair_up();
  wr(0, A_PIO_SIG_EN, 32'h4); wr(1, A_T_IRQ_EN, 32'h8); wr(1, A_T_REQ_DAT, 32'h0000_BBAA);
  wr(1, A_T_REQ, {8'h5C, 5'h0, 3'd2, 6'h0, 2'd0, 8'h01});
  poll(0, A_PIO_STS, 32'h4, 32'h4, 100, ok); chk("IBI queue has an entry", ok); chk("o_int_hci is high", int_hci[0]);
  rd(0, A_IBI_PORT, v); eq("IBI status: accepted, address, 3 bytes", ibi_id(v), {16'h0, R0, 8'd3});
  rd(0, A_IBI_PORT, v); eq("IBI payload", v & 32'hFFFFFF, 32'hBBAA5C);
  #1us; tk("IBI frame", '{S, hd(R0,0), rw(8'h5C,1), rw(8'hAA,1), rw(8'hBB,0), P});
  #1us; chk("o_int_tgt is high", int_tgt[1]); rd(1, A_T_REQ_STS, v); eq("request result accepted", v & 32'h71, 32'h10);
  wr(1, A_T_IRQ_RAW, 32'h8); #200; chk("o_int_tgt falls after the clear", !int_tgt[1]);
  // refused: the controller sends the disable command
  wr(0, A_DAT, dat(DA0, 7'h2A, 3'b011, 0)); wr(0, A_IBI_NTF, 32'h8);
  wr(1, A_T_REQ, {8'h77, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01});
  poll(1, A_T_REQ_STS, 32'h71, 32'h30, 100, ok); chk("result refused and disabled", ok);
  poll(1, A_T_STS, 32'h8, 32'h0, 50, ok); chk("interrupt permission is off", ok); #3us;
  rd(0, A_IBI_PORT, v); eq("refused request is reported", v[31] & (v[15:8] == R0), 1);
  tk("refused frame with direct DISEC", '{S, hd(R0,1), S, hd(8'hFC,0), dw(8'h81), S, hd(W0,0), dw(8'h01), P});
  // collision of a request with the header of a command
  wr(0, A_DAT, dat(DA0, 7'h2A, 3'b001, 0));
  cmd(0, c_imm(3, 1, 8'h00, 0, 0, 1, 1), 32'h1); resp(0, "ENEC response", 3, 0, -1); #2us; mon.q.delete();
  put_tx(0, 0, '{8'h10, 8'h20, 8'h30});
  wr(0, A_CMD_PORT, c_reg(4, 0, 0, 0, 0, 0, 1));
  fork begin wr(1, A_T_REQ, {8'h42, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); end begin wr(0, A_CMD_PORT, 32'h0003_0000); end join
  resp(0, "write done once after the collision", 4, 0, 3);
  tmsg("target message", 1, 0, 0, 0, 3); get_rx("target data", 1, 1, '{8'h10, 8'h20, 8'h30});
  poll(1, A_T_REQ_STS, 32'h71, 32'h10, 100, ok); chk("colliding request served", ok);
  poll(0, A_PIO_STS, 32'h4, 32'h4, 50, ok); rd(0, A_IBI_PORT, v); eq("IBI status of the collision", ibi_id(v), {16'h0, R0, 8'd1}); rd(0, A_IBI_PORT, v); eq("mandatory byte", v[7:0], 8'h42);
  rd(0, A_RESP_PORT, v); eq("no second response", v, 0);
  // the request waits for the START of the second command, a broadcast: the target wins the header, the command is sent again (6.4)
  #3us; mon.q.delete(); put_tx(0, 0, '{8'hE4});
  cmd(0, c_reg(5, 0, 0, 0, 0, 0, 1), 32'h0001_0000); cmd(0, c_imm(6, 1, 8'h00, 0, 0, 1, 1), 32'h1); wait (mon.q.size() >= 1);
  wr(1, A_T_REQ, {8'h43, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); resp(0, "first write", 5, 0, 1); resp(0, "command after the lost header", 6, 0, -1); #1us;
  tk("request inside the frame of the command", '{S, hd(W0,0), dw(8'hE4), P, S, hd(R0,0), rw(8'h43,0), S, hd(8'hFC,0), dw(8'h00), dw(8'h01), P});
  tmsg("first entry", 1, 0, 0, 0, 1); rd(1, A_T_RX_PORT, v); eq("first data", v[7:0], 8'hE4);
  rd(0, A_IBI_PORT, v); eq("IBI status of the second collision", ibi_id(v), {16'h0, R0, 8'd1}); rd(0, A_IBI_PORT, v); eq("second mandatory byte", v[7:0], 8'h43);
endtask
