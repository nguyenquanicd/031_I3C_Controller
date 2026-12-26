// Test ID, priority: T10, high. Purpose: error reports and recovery of the controller.
// Specification trace: REQ-FUNC-011, TEST-012, TEST-021, WF-018, WF-019; sequence 11.2.10; CFG-FULL.
// Sequence: refused address with retry -> empty transmit queue -> full receive queue -> short read -> abort -> soft reset -> bus recovery with a stuck target and with a target in the middle of a byte.
// Oracle: response codes of section 12, bus tokens, SCL stall time measured on the line.
// Checks: 0x5 after 3 tries, stall then 0x6, back pressure without loss, 0x0 or 0x7 length, abort 0x8, recovery pulses, START in the high phase that reads the 1, no contention, clean restart.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; pure I3C bus, address assigned by pair_up. Reset before the first access.
// Defect: software abort has no effect on the frame (fault 10 of scripts/negative.py); recovery pulse does not make a START (fault 110 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 10 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t10_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t10_errors;
  logic ok; logic [31:0] v; logic [7:0] b[]; realtime t0; int n, f0; tname = "T10"; pair_up();
  wr(0, A_DAT+16, dat(7'h55, 0, 0, 0) | 32'h4000_0000); put_tx(0, 0, '{8'h1}); cmd(0, c_reg(1, 0, 0, 2, 0, 0, 1), 32'h0001_0000); resp(0, "absent device", 1, 5, 0);
  tk("two retries", '{S, hd(8'hAA,1), S, hd(8'hAA,1), S, hd(8'hAA,1), P}); rd(0, A_PIO_STS, v); chk("transfer error status", v[9]); wr(0, A_PIO_STS, 32'h200); wr(0, A_HC_RST, 8); resume(0);
  wr(0, A_BUF_THR, 32'h0000_0101);
  // transmit queue empty for less, then for more than the limit of 100 us
  put_tx(0, 0, '{8'hA0, 8'hA1, 8'hA2, 8'hA3, 8'hA4, 8'hA5, 8'hA6, 8'hA7}); cmd(0, c_reg(2, 0, 0, 0, 0, 0, 1), 32'h000A_0000); #40us; chk("SCL waits low", !scl); put_tx(0, 0, '{8'hA8, 8'hA9}); resp(0, "late data is accepted", 2, 0, 10); tmsg("complete message", 1, 0, 0, 0, 10);
  wr(1, A_T_CTRL, 32'h2_0001); put_tx(0, 0, '{8'hC0, 8'hC1, 8'hC2, 8'hC3, 8'hC4, 8'hC5, 8'hC6, 8'hC7}); cmd(0, c_reg(3, 0, 0, 0, 0, 0, 1), 32'h0010_0000); t0 = $realtime; resp(0, "underflow after the limit", 3, 6, 8, 400); chk("limit is 100 us", ($realtime - t0) > 100000.0 && ($realtime - t0) < 125000.0, $sformatf("%0.1f us", ($realtime-t0)/1000)); resume(0); tmsg("target got the bytes", 1, 0, 0, 0, 8);
  // receive queue full: 288 bytes into a queue of 256
  wr(1, A_T_CTRL, 32'h3_0001); #1us; b = new[288]; foreach (b[i]) b[i] = 8'(i ^ (i >> 3)); wr(1, A_T_TX_MSG, 288);
  cmd(0, c_reg(4, 0, 0, 0, 0, 1, 1), 32'h0120_0000);
  for (int i = 0; i < 288; i += 4) begin poll(1, A_T_LVL, 32'h0, 32'h0, 1, ok); n = 0; do begin rd(1, A_T_LVL, v); n++; end while (v[15:8] < 4 && n < 2000); if (n >= 2000) begin chk("target transmit space", 0); break; end wr(1, A_T_TX_PORT, {b[i+3], b[i+2], b[i+1], b[i]}); end
  #250us; chk("SCL stalls while the queue is full", !scl); get_rx("first 256 bytes without loss", 0, 0, b[0:255]); #60us; get_rx("last 32 bytes without loss", 0, 0, b[256:287]); resp(0, "long read response", 4, 0, 288); tmsg("long read entry", 1, 1, 0, 0, 288);
  put_tx(1, 1, '{8'h61, 8'h62}); wr(1, A_T_TX_MSG, 2); #1us; cmd(0, c_reg(5, 0, 0, 0, 0, 1, 1) | 32'h0100_0000, 32'h0008_0000); resp(0, "short read is an error when asked", 5, 7, 2); resume(0); rd(0, A_DATA_PORT, v); eq("short data", v & 32'hFFFF, 32'h6261); tmsg("short entry", 1, 1, 0, 0, 2);
  b = new[200]; foreach (b[i]) b[i] = 8'(i); put_tx(0, 0, b); cmd(0, c_reg(6, 0, 0, 0, 0, 0, 1), 32'h00C8_0000); #20us; wr(0, A_HC_CTRL, 32'hA000_0000); resp(0, "abort response", 6, 8, -1); rd(0, A_PIO_STS, v); chk("abort status", v[5]); wr(0, A_HC_CTRL, 32'h8000_0000);
  #5us; chk("bus is free after the abort", scl && sda); wr(0, A_HC_RST, 32'h1); poll(0, A_HC_RST, 1, 0, 50, ok); chk("soft reset ends", ok); wr(0, A_HC_CTRL, 32'hC000_0000);
  // a device holds SDA low: recovery pulses release it
  #5us; f0 = n_fight; chk_off = 1; tb_sda_low = 1; #2us; n = 0; // the stuck device breaks the protocol and STOP is push-pull (6.5.3): contention is not judged here
  fork begin : r forever begin @(posedge scl); n++; if (n == 5) #20 tb_sda_low = 0; end end join_none
  cmd(0, {24'h800005, 8'h77}, 0); resp(0, "recovery response", 14, 0, -1); disable r; tb_sda_low = 0; n_fight = f0; #1us; chk_off = 0; chk("recovery sent clock pulses", n >= 5 && n <= 10, $sformatf("%0d", n));
  // a target that is still in the middle of a byte: bits 0001 0010, one for each SCL falling edge, until it sees a START
  // The falling SDA looks like a START request: the controller serves one frame first. Its push-pull STOP meets the stuck device (6.5.3) and is not judged.
  #5us; f0 = n_fight; chk_off = 1; tb_sda_low = 1; #4us; n_fight = f0; n = 0;
  fork begin : q logic [7:0] bt; bt = 8'b0001_0010; forever begin @(negedge scl); #20 tb_sda_low = ~bt[7]; bt = {bt[6:0], 1'b0}; n++; end end
       begin : s forever begin @(negedge sda); if (scl) begin #1 disable q; tb_sda_low = 0; break; end end end join_none
  cmd(0, {24'h800005, 8'h7F}, 0); resp(0, "recovery in the middle of a byte", 15, 0, -1); disable q; disable s; tb_sda_low = 0; #1us; chk_off = 0;
  chk("START in the high phase that reads the 1", n == 4, $sformatf("%0d bits", n)); chk("no contention with the target", n_fight == f0, $sformatf("%0d", n_fight - f0));
  wr(1, A_T_CTRL, 32'h2_0001); #5us; mon.q.delete(); put_tx(0, 0, '{8'hEE}); cmd(0, c_reg(8, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, "next command works", 8, 0, 1); tk("next frame", '{S, hd(W0,0), dw(8'hEE), P});
endtask
