// Test ID, priority: T01, high. Purpose: address assignment, then private write and read between two IPs.
// Specification trace: REQ-FUNC-001, REQ-FUNC-004, REQ-IF-001; sequences 11.2.1, 11.2.4, 11.2.7; CFG-FULL.
// Sequence: init both -> ENTDAA for one device -> read DCT and target address -> write 6 bytes -> read 5 bytes.
// Oracle: bus monitor tokens against the frame format, data against the values written by software.
// Checks: DAA response, DCT identity, target address, write tokens, write data and message entry, read tokens and data.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; pure I3C bus, no address assigned before the test. Reset before the first access.
// Defect: even parity in place of odd parity of write data (fault 1 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 1 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t01_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t01_daa_sdr;
  logic ok; logic [31:0] v;
  tname = "T01"; reset_all();
  tgt_id(1, 7'h2A, 32'h1);
  wr(0, A_DAT, dat(7'h31, 7'h00, 3'b000, 1'b0));
  ctrl_on(0); #5us;
  cmd(0, c_daa(1, 8'h07, 0, 1, 1'b1), 32'h0);
  resp(0, "DAA response without error", 1, 0, -1);
  tk("DAA frame start", '{S, hd(8'hFC,0), dw(8'h07), S, hd(8'hFD,0)}, 1);
  rd(0, A_DCT_PIDH, v); eq("DCT identity high", v, 32'h04B2_1234);
  rd(0, A_DCT_PIDL, v); eq("DCT identity low", v, 32'h0000_5678);
  rd(0, A_DCT_CHAR, v); eq("DCT BCR DCR", v & 32'hFFFF, 32'h2611);
  rd(0, A_DCT_DA, v); eq("DCT address", v & 32'h7F, 32'h31);
  rd(1, A_T_ADDR, v); eq("target dynamic address", v[23:16], 8'hB1);
  wr(0, A_DATA_PORT, 32'h4433_2211); wr(0, A_DATA_PORT, 32'h0000_6655);
  cmd(0, c_reg(2, 0, 0, 0, 0, 0, 1), 32'h0006_0000);
  resp(0, "write response", 2, 0, 6);
  tk("write frame", '{S, hd(8'h62,0), dw(8'h11), dw(8'h22), dw(8'h33), dw(8'h44), dw(8'h55), dw(8'h66), P});
  poll(1, A_T_LVL, 32'hF_0000, 32'h1_0000, 20, ok); rd(1, A_T_MSG, v); eq("target message entry", v, 32'h8000_0006);
  rd(1, A_T_RX_PORT, v); eq("target data word 0", v, 32'h4433_2211);
  rd(1, A_T_RX_PORT, v); eq("target data word 1", v & 32'hFFFF, 32'h6655);
  wr(1, A_T_TX_PORT, 32'hD4C3_B2A1); wr(1, A_T_TX_PORT, 32'h0000_00E5); wr(1, A_T_TX_MSG, 32'h5); #1us;
  cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0005_0000);
  resp(0, "read response", 3, 0, 5);
  tk("read frame", '{S, hd(8'h63,0), rw(8'hA1,1), rw(8'hB2,1), rw(8'hC3,1), rw(8'hD4,1), rw(8'hE5,0), P});
  rd(0, A_DATA_PORT, v); eq("read data word 0", v, 32'hD4C3_B2A1);
  rd(0, A_DATA_PORT, v); eq("read data word 1", v & 32'hFF, 32'hE5);
endtask
