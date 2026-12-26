// Test ID, priority: T07, high. Purpose: HDR-BT transfers through the VLSIT registers, both checksums.
// Specification trace: REQ-FUNC-007, TEST-008, OP-010, WF-014; sequence 11.2.6 MC03 to MC07; CFG-FULL.
// Sequence: assignment -> queue stop -> BT write 34 bytes CRC-16 -> BT read 40 bytes CRC-32 -> zero length -> start with a full queue.
// Oracle: data compared between both sides, status and event registers against section 11.
// Checks: done event, status word, message type 6 and 7, header bytes, data, refused start with error 0x9.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-BT enabled in B. Reset before the first access.
// Defect: last HDR-BT block one byte short (fault 7 of scripts/negative.py); first-bit mark survives the release of SDA (fault 107 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 7 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t07_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t07_bt;
  logic ok; logic [31:0] v; logic [7:0] b[]; tname = "T07"; pair_up(32'h9);
  wr(0, A_PIO_CTRL, 32'h1); b = new[34]; foreach (b[i]) b[i] = 8'(i*7+3); put_tx(0, 0, b);
  wr(0, A_BT_CMD, 32'h0302_0155); wr(0, A_BT_LEN, 34); wr(0, A_BT_CTRL, {4'h5, 5'h0, DA0, 16'h0}); wr(0, A_BT_CTRL, {4'h5, 5'h0, DA0, 16'h1});
  poll(0, A_IRQ_RAW, 32'h3, 32'h1, 200, ok); chk("BT write done event", ok); rd(0, A_BT_STS, v); eq("BT write status", v, 32'h5000_0022);
  tk("ENTHDR3 frame", '{S, hd(8'hFC,0), dw(8'h23), P}); tmsg("BT write message", 1, 6, 0, 0, 34); rd(1, A_T_CMD, v); eq("BT header bytes", v, 32'h0302_0155); get_rx("BT write data", 1, 1, b);
  wr(0, A_IRQ_RAW, 32'h1F); b = new[40]; foreach (b[i]) b[i] = 8'(200-i*3); put_tx(1, 1, b); wr(1, A_T_TX_MSG, 40); #1us;
  wr(0, A_BT_LEN, 40); wr(0, A_BT_CTRL, {4'h6, 5'h0, DA0, 16'h18}); wr(0, A_BT_CTRL, {4'h6, 5'h0, DA0, 16'h19});
  poll(0, A_IRQ_RAW, 32'h3, 32'h1, 200, ok); chk("BT read done event", ok); rd(0, A_BT_STS, v); eq("BT read status", v, 32'h6000_0028); get_rx("BT read data, CRC-32", 0, 0, b); tmsg("BT read message", 1, 7, 0, 0, 40);
  wr(0, A_IRQ_RAW, 32'h1F); wr(0, A_BT_LEN, 0); wr(0, A_BT_CTRL, {4'h7, 5'h0, DA0, 16'h0}); wr(0, A_BT_CTRL, {4'h7, 5'h0, DA0, 16'h1});
  poll(0, A_IRQ_RAW, 32'h3, 32'h1, 200, ok); chk("BT write without data", ok); tmsg("message without data", 1, 6, 0, 0, 0);
  wr(0, A_IRQ_RAW, 32'h1F); cmd(0, c_reg(9, 0, 0, 0, 0, 0, 1), 0); wr(0, A_BT_CTRL, {4'h8, 5'h0, DA0, 16'h1}); #1us;
  rd(0, A_BT_STS, v); eq("start refused while a command waits", v[31:24], 8'h89); rd(0, A_IRQ_RAW, v); chk("BT error event", v[1]);
  wr(0, A_PIO_CTRL, 32'h3); resp(0, "queued command runs afterwards", 9, 0, 0);
endtask
