// Test ID, priority: T19, high. Purpose: one wrong bit on the line in HDR-DDR and HDR-BT frames, in both directions.
// Specification trace: REQ-FUNC-006, REQ-FUNC-007, OP-009, OP-010, WF-013; ERR-009, ERR-020.
// Sequence: DDR read with a wrong data bit -> wrong checksum bit -> DDR write with the same two errors -> BT write and read with a wrong data bit -> clean transfers.
// Oracle: the bench inverts SDA for exactly one bit period, counted in SCL edges after the mode entry; both receivers must report it.
// Checks: response 0x2 and 0x1, HALT and resume, target entries err 1 and err 2, BT status 0x1, exit and STOP, correct transfers after every error.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-DDR and HDR-BT enabled in B. Reset before the first access.
// Defect: checksum error of a read is ignored (fault 19 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 19 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t19_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t19_hdr_errors;
  logic ok; logic [31:0] v; logic [7:0] b[]; tname = "T19"; sf_off = 9'h020; sf_allow(11'h020); pair_up(32'hD); b = '{8'h13, 8'h57, 8'h9B, 8'hDF};
  // DDR word = 20 bits: command 0 to 19, data 20 to 59, checksum word: preamble 60, token 62, CRC-5 66
  put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #1us; fork flip_bit(30); join_none cmd(0, c_reg(1, 1, 8'h21, 0, 6, 1, 1), 32'h0004_0000); resp(0, "DDR read, wrong data bit", 1, 2, -1); resume(0); clean(1);
  put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #1us; wr(0, A_PIO_STS, 32'h200); wr(0, A_PIO_SIG_EN, 32'h200); #100; chk("pin is low before", !int_hci[0]); fork flip_bit(68); join_none cmd(0, c_reg(2, 1, 8'h22, 0, 6, 1, 1), 32'h0004_0000); poll(0, A_PIO_STS, 32'h200, 32'h200, 100, ok); chk("error raises o_int_hci", int_hci[0]); wr(0, A_PIO_SIG_EN, 0); resp(0, "DDR read, wrong checksum bit", 2, 1, -1); chk("STOP after the error", scl && sda); resume(0); clean(2);
  put_tx(0, 0, b); fork flip_bit(30); join_none cmd(0, c_reg(3, 1, 8'h23, 0, 6, 0, 1), 32'h0004_0000); resp(0, "DDR write, target cannot answer", 3, 0, 4); ent("target sees the parity error", 4, 1); clean(3);
  put_tx(0, 0, b); fork flip_bit(68); join_none cmd(0, c_reg(4, 1, 8'h24, 0, 6, 0, 1), 32'h0004_0000); resp(0, "DDR write, wrong checksum bit", 4, 0, 4); ent("target sees the checksum error", 4, 2); clean(4);
  // BT: header 48 bits, Transition 8, control 8, then data from bit 64
  put_tx(0, 0, b); wr(0, A_IRQ_RAW, 32'h1F); fork flip_bit(70); join_none bt(4'h5, 4, 0); ent("BT target sees the checksum error", 6, 2); rd(0, A_BT_STS, v); eq("BT write is not verified", v[27:24], 1); clean(5);
  put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #1us; wr(0, A_IRQ_RAW, 32'h1F); fork flip_bit(70); join_none bt(4'h6, 4, 1); rd(0, A_BT_STS, v); eq("BT read, checksum error", v[27:24], 1); rd(0, A_IRQ_RAW, v); chk("BT error event", v[1], $sformatf("%h", v)); clean(6);
endtask
// Inverts SDA between two SCL edges, so that only bit n after the entry into HDR is wrong
task flip_bit(input int n); @(posedge mon.hdr); repeat (n + 1) @(scl); chk_off = 1; #6 tb_flip = 1; @(scl); #8 tb_flip = 0; endtask
// One HDR-BT transfer: tag, length, direction; waits for done or error
task bt(input logic [3:0] tid, input int len, input logic rnw);
  logic ok; logic [31:0] c; c = {tid, 5'h0, DA0, 12'h0, rnw, 3'h0}; wr(0, A_BT_LEN, len); wr(0, A_BT_CTRL, c); wr(0, A_BT_CTRL, c | 32'h1); poll(0, A_BT_STS, 32'h1_0000, 32'h1_0000, 5, ok); poll(0, A_BT_STS, 32'h1_0000, 0, 300, ok); chk("BT transfer ends", ok);
endtask
// Target entry with an error: type and error number; the length counts only the good bytes
task ent(input string id, input int typ, input int err);
  logic [31:0] v; int c; c = 0; v = 0; while (!v[31] && c < 400) begin rd(1, A_T_MSG, v); c++; end eq(id, v[31:24], {1'b1, 3'(err), 4'(typ)});
endtask
// After an error both queues are emptied; a write and a DDR read must work
task clean(input int k);
  logic ok; logic [31:0] v; logic [7:0] b[]; #3us; chk_off = 0; wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); wr(1, A_T_CTRL, 32'h3_000D); #2us; do rd(1, A_T_MSG, v); while (v[31]);
  b = '{8'(k), 8'(8'h40 + k), 8'hE7}; put_tx(0, 0, b); cmd(0, c_reg(8, 0, 0, 0, 0, 0, 1), 32'h0003_0000); resp(0, "clean write", 8, 0, 3); tmsg("clean entry", 1, 0, 0, 0, 3); get_rx("clean data", 1, 1, b);
  b = '{8'(~k), 8'h5A}; put_tx(1, 1, b); wr(1, A_T_TX_MSG, 2); #1us; cmd(0, c_reg(9, 1, 8'h29, 0, 6, 1, 1), 32'h0002_0000); resp(0, "clean DDR read", 9, 0, 2); get_rx("clean DDR data", 0, 0, b); tmsg("clean DDR entry", 1, 5, 0, 0, 2);
endtask
