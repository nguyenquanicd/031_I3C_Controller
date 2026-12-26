// Test ID, priority: T23, high. Purpose: an HDR-DDR write that ends with a framing error, or early without a checksum, keeps every good byte.
// Specification trace: REQ-FUNC-006, OP-009, OP-011, TEST-008; ERR-020; ENDXFER setting of section 11.2.
// Sequence: framing error after 4, 6 and 2 good bytes -> ENDXFER turns the early-end checksum off -> early end after 4 and 2 bytes -> clean transfers.
// Oracle: the bench inverts one or two preamble bits of the write; the target entry and its data are compared with the bytes sent before them.
// Checks: entry length and error number, last byte of the last good word, no byte after the end, correct transfers after every case.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-DDR and HDR-BT enabled in B. Reset before the first access.
// Defect: second byte of the last good DDR word dropped (fault 23 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 23 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t23_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t23_ddr_end;
  logic [7:0] b[]; tname = "T23"; pair_up(32'hD); b = '{8'hA1, 8'hB2, 8'hC3, 8'hD4, 8'hE5, 8'hF6};
  // DDR word = 20 bits; the preamble of word n starts at bit 20 n. 00 is no valid preamble.
  ddr_cut("framing error after 4 bytes", 1, b[0:3], 61, 1, 4, 1); ddr_cut("framing error after 6 bytes", 2, b, 81, 1, 6, 1); ddr_cut("framing error after 2 bytes", 3, b, 40, 2, 2, 1);
  // ENDXFER: setup without a checksum at an early end, then the confirmation
  cmd(0, c_imm(4, 1, 8'h12, 0, 0, 2, 1), 32'h0000_C0F7); resp(0, "ENDXFER setup", 4, 0, -1); cmd(0, c_imm(5, 1, 8'h12, 0, 0, 2, 1), 32'h0000_AAAA); resp(0, "ENDXFER confirm", 5, 0, -1);
  ddr_cut("early end after 4 bytes", 6, b[0:3], 60, 2, 4, 0); ddr_cut("early end after 2 bytes", 7, b, 41, 1, 2, 0);
endtask
// One write with k inverted bits from bit n; the entry has len good bytes and error err
task ddr_cut(input string id, input int tid, input logic [7:0] b[], input int n, input int k, input int len, input int err);
  put_tx(0, 0, b); fork flip_bits(n, k); join_none cmd(0, c_reg(tid, 1, 8'h30, 0, 6, 0, 1), {16'(b.size()), 16'h0}); resp(0, {id, ": response"}, tid, 0, b.size());
  tmsg({id, ": entry"}, 1, 4, err, 0, len); get_rx({id, ": data"}, 1, 1, b[0:len-1]); clean(tid);
endtask
// Inverts SDA for k bits from bit n after the entry into HDR
task flip_bits(input int n, input int k); @(posedge mon.hdr); repeat (n + 1) @(scl); chk_off = 1; #6 tb_flip = 1; repeat (k) @(scl); #8 tb_flip = 0; endtask
