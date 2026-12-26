// Test ID, priority: T08, high. Purpose: virtual targets and group addresses.
// Specification trace: REQ-FUNC-008, TEST-009; CFG-FULL (2 targets, 2 groups each).
// Sequence: ENTDAA of two targets -> write to each -> SETGRPA on both -> group write -> RSTGRPA -> refused group write -> read of target 1.
// Oracle: message entries and data of the target, acknowledge bits on the bus.
// Checks: both addresses, target number of the entry, group registers, one entry with type 2, refusal after the reset, read data.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; two target addresses in B. Reset before the first access.
// Defect: group address never matches (fault 8 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 8 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t08_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t08_addr;
  logic ok; logic [31:0] v; localparam logic [6:0] G = 7'h61; tname = "T08"; pair_up(32'h1, 1);
  rd(1, A_T_ADDR+4, v); eq("target 1 address", v[23:16], {1'b1, DA1}); rd(0, A_DCT_CHAR+16'h10, v); eq("second DCT entry", v & 32'hFFFF, 32'h2622);
  put_tx(0, 0, '{8'hB1, 8'hB2}); cmd(0, c_reg(1, 0, 0, 1, 0, 0, 1), 32'h0002_0000); resp(0, "write to target 1", 1, 0, 2); tk("frame to target 1", '{S, hd(W1,0), dw(8'hB1), dw(8'hB2), P});
  tmsg("entry of target 1", 1, 0, 0, 1, 2); get_rx("data of target 1", 1, 1, '{8'hB1, 8'hB2});
  cmd(0, c_imm(2, 1, 8'h9B, 0, 0, 1, 0), {24'h0, G, 1'b0}); cmd(0, c_imm(3, 1, 8'h9B, 1, 0, 1, 1), {24'h0, G, 1'b0}); resp(0, "SETGRPA target 0", 2, 0, -1); resp(0, "SETGRPA target 1", 3, 0, -1); #1us;
  rd(1, A_T_GRP, v); eq("group address of target 0", v, {24'h0, 1'b1, G}); rd(1, A_T_GRP+8, v); eq("group address of target 1", v, {24'h0, 1'b1, G});
  mon.q.delete(); wr(0, A_DAT+16, dat(G, 0, 0, 0)); put_tx(0, 0, '{8'h5E}); cmd(0, c_reg(4, 0, 0, 2, 0, 0, 1), 32'h0001_0000); resp(0, "group write", 4, 0, 1);
  tk("group frame", '{S, hd({G,1'b0},0), dw(8'h5E), P}); tmsg("one group entry, first member", 1, 2, 0, 0, 1); get_rx("group data", 1, 1, '{8'h5E}); rd(1, A_T_LVL, v); eq("no second copy", v[19:16], 0);
  put_tx(1, 1, '{8'h71, 8'h72, 8'h73}); wr(1, A_T_TX_MSG, 32'h0001_0003); #1us; cmd(0, c_reg(5, 0, 0, 1, 0, 1, 1), 32'h0003_0000); resp(0, "read of target 1", 5, 0, 3); get_rx("read data", 0, 0, '{8'h71, 8'h72, 8'h73}); tmsg("read entry", 1, 1, 0, 1, 3);
  cmd(0, c_imm(6, 1, 8'h2C, 0, 0, 0, 1), 0); resp(0, "RSTGRPA broadcast", 6, 0, -1); #1us; rd(1, A_T_GRP, v); eq("group removed", v[7], 0);
  put_tx(0, 0, '{8'h5F}); mon.q.delete(); cmd(0, c_reg(7, 0, 0, 2, 0, 0, 1), 32'h0001_0000); resp(0, "group write refused", 7, 5, 0); tk("refused frame", '{S, hd({G,1'b0},1), P});
endtask
