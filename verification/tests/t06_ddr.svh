// Test ID, priority: T06, high. Purpose: HDR-DDR write and read between two IPs.
// Specification trace: REQ-FUNC-006, TEST-007, OP-009; sequence 11.2.6; CFG-FULL.
// Sequence: assignment -> DDR write 8 bytes -> DDR read 8 bytes -> read ended early by the target -> SDR write afterwards.
// Oracle: data written by software on one side is compared on the other side; HDR entry code on the bus.
// Checks: ENTHDR0 frame, message type 4 and 5, command byte, data, error codes, return to SDR.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-DDR enabled in B. Reset before the first access.
// Defect: wrong start value of CRC-5 (fault 6 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 6 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t06_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t06_ddr;
  logic ok; logic [31:0] v; logic [7:0] b[]; tname = "T06"; pair_up(32'h5);
  b = '{8'h01, 8'h23, 8'h45, 8'h67, 8'h89, 8'hAB, 8'hCD, 8'hEF}; put_tx(0, 0, b);
  cmd(0, c_reg(1, 1, 8'h15, 0, 6, 0, 1), 32'h0008_0000); resp(0, "DDR write response", 1, 0, 8);
  tk("ENTHDR0 frame", '{S, hd(8'hFC,0), dw(8'h20), P}); tmsg("DDR write message", 1, 4, 0, 0, 8); get_rx("DDR write data", 1, 1, b);
  rd(1, A_T_CMD, v); chk("DDR command code", (v & 32'h7F) == 32'h15 || ((v >> 8) & 32'h7F) == 32'h15, $sformatf("%h", v));
  b = '{8'hFE, 8'hDC, 8'hBA, 8'h98, 8'h76, 8'h54, 8'h32, 8'h10}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 32'h8); #1us;
  cmd(0, c_reg(2, 1, 8'h16, 0, 6, 1, 1), 32'h0008_0000); resp(0, "DDR read response", 2, 0, 8); get_rx("DDR read data", 0, 0, b); tmsg("DDR read message", 1, 5, 0, 0, 8);
  b = '{8'hA0, 8'hA1, 8'hA2, 8'hA3}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 32'h4); #1us;
  cmd(0, c_reg(3, 1, 8'h17, 0, 6, 1, 1), 32'h0010_0000); resp(0, "DDR read ended early by the target", 3, 0, 4); get_rx("short read data", 0, 0, b); tmsg("short read message", 1, 5, 0, 0, 4);
  rd(1, A_T_STS, v); eq("target is back in SDR", v[7:6], 0); mon.q.delete();
  put_tx(0, 0, '{8'h99}); cmd(0, c_reg(4, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, "SDR write after HDR", 4, 0, 1); tk("SDR frame after HDR", '{S, hd(W0,0), dw(8'h99), P}); tmsg("SDR message", 1, 0, 0, 0, 1);
endtask
