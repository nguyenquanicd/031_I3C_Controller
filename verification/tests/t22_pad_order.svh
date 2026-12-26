// Test ID, priority: T22, high. Purpose: SDA value is settled at the pad before the target enable rises, in every kind of target transmission.
// Specification trace: REQ-IF-002, REQ-IF-004, PAD-02, PAD-04; section 6.5.4 end-of-data bit; TEST-010.
// Sequence: SDR read with first bits 0 and 1 after an end-of-data bit of 1 -> read cut by the controller -> next read -> IBI with payload -> GETPID -> HDR-DDR read -> HDR-BT read.
// Oracle: assertion I3C24 measures value against enable at the pad; runs with one slow cell at a time (build with CELLS_DIR, +SLOW_CELL) make a wrong order visible.
// Checks: all read data, end-of-data tokens, IBI payload, GETPID data, both HDR reads, and more than 20 enable events seen by the assertion.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-DDR and HDR-BT enabled in B; the build with tb/cells_dly makes one cell slow. Reset before the first access.
// Defect: enable does not wait for a value that is still 1 (fault 22 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 22 --seeds 1 --args "+SLOW_CELL=u_dont_touch_val"; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t22_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t22_pad_order;
  logic ok; logic [31:0] v; logic [7:0] b[]; int h0; tname = "T22"; pair_up(32'hD); h0 = cb.hit[24];
  b = '{8'h00, 8'h7F, 8'h80, 8'h01, 8'hFF, 8'h55, 8'hAA, 8'h00}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 8); #1us; mon.q.delete();
  cmd(0, c_reg(1, 0, 0, 0, 0, 1, 1), 32'h0008_0000); resp(0, "SDR read", 1, 0, 8); get_rx("first bits 0 and 1 after end-of-data 1", 0, 0, b);
  tk("read frame", '{S, hd(R0,0), rw(8'h00,1), rw(8'h7F,1), rw(8'h80,1), rw(8'h01,1), rw(8'hFF,1), rw(8'h55,1), rw(8'hAA,1), rw(8'h00,0), P}); tmsg("read entry", 1, 1, 0, 0, 8);
  b = '{8'h3C, 8'h5A, 8'h01, 8'h02}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #1us; cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), 32'h0002_0000); resp(0, "read cut by the controller", 2, 0, 2); get_rx("two bytes", 0, 0, b[0:1]); tmsg("early end entry", 1, 1, 5, 0, 2);
  wr(1, A_T_CTRL, 32'h3_000D); #2us; b = '{8'h12, 8'h34, 8'h56}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 3); #1us; cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0003_0000); resp(0, "read after the cut", 3, 0, 3); get_rx("data after the cut", 0, 0, b); tmsg("entry after the cut", 1, 1, 0, 0, 3);
  wr(1, A_T_REQ_DAT, 32'h0000_7F01); wr(1, A_T_REQ, {8'h15, 5'h0, 3'd2, 6'h0, 2'd0, 8'h01}); poll(0, A_PIO_STS, 32'h4, 32'h4, 100, ok); rd(0, A_IBI_PORT, v); eq("IBI status", ibi_id(v), {16'h0, R0, 8'd3}); rd(0, A_IBI_PORT, v); eq("IBI payload with first bits 0", v & 32'hFFFFFF, 32'h7F0115);
  cmd(0, c_reg(4, 1, 8'h8D, 0, 0, 1, 1), 32'h0006_0000); resp(0, "GETPID", 4, 0, 6); get_rx("GETPID data", 0, 0, '{8'h04, 8'hB2, 8'h12, 8'h34, 8'h56, 8'h78});
  b = '{8'h00, 8'hFF, 8'h7E, 8'h81}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #1us; cmd(0, c_reg(5, 1, 8'h21, 0, 6, 1, 1), 32'h0004_0000); resp(0, "HDR-DDR read", 5, 0, 4); get_rx("HDR-DDR data", 0, 0, b); tmsg("HDR-DDR entry", 1, 5, 0, 0, 4);
  b = '{8'h0F, 8'hF0, 8'h33, 8'hCC}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #1us; bt(4'h6, 4, 1); get_rx("HDR-BT data", 0, 0, b); tmsg("HDR-BT entry", 1, 7, 0, 0, 4);
  chk("enable events were judged", cb.hit[24] - h0 > 20, $sformatf("%0d", cb.hit[24] - h0));
endtask
