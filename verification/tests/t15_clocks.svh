// Test ID, priority: T15, high. Purpose: target with a slow core clock and with the core clock stopped during a frame.
// Specification trace: REQ-FUNC-004, REQ-CLK-001, REQ-RESET-001, TEST-004, TEST-014; CFG-FULL.
// Sequence: 200 MHz target core -> write and read -> clock stopped during a 3 byte write -> clock on -> reset with running and stopped clock.
// Oracle: received data and entries after the clock is back; pad enables at reset without a clock.
// Checks: transfers at 200 MHz, acknowledge without a clock, no lost byte, entry after restart, enables fall at reset.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; core clock of B at 200 MHz, then stopped. Reset before the first access.
// Defect: full crossing FIFO looks empty (fault 15 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 15 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t15_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t15_clocks;
  logic ok; logic [31:0] v; tname = "T15"; t_corb = 5.0; pair_up(); wr(1, A_TM_TICK, 200);
  put_tx(0, 0, '{8'h71, 8'h72, 8'h73, 8'h74, 8'h75}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0005_0000); resp(0, "write at 200 MHz", 1, 0, 5); tmsg("entry at 200 MHz", 1, 0, 0, 0, 5); get_rx("data at 200 MHz", 1, 1, '{8'h71, 8'h72, 8'h73, 8'h74, 8'h75});
  put_tx(1, 1, '{8'h91, 8'h92, 8'h93, 8'h94, 8'h95, 8'h96}); wr(1, A_T_TX_MSG, 6); #1us; cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), 32'h0006_0000); resp(0, "read at 200 MHz", 2, 0, 6); get_rx("read data at 200 MHz", 0, 0, '{8'h91, 8'h92, 8'h93, 8'h94, 8'h95, 8'h96}); tmsg("read entry", 1, 1, 0, 0, 6); mon.q.delete();
  put_tx(0, 0, '{8'hD1, 8'hD2, 8'hD3}); if (ASIL != 0) wr(1, A_SFTY_EN, 32'(SF_ALL & ~9'h020)); sf_allow(11'h020); clkb_on = 0; #100; cmd(0, c_reg(3, 0, 0, 0, 0, 0, 1), 32'h0003_0000); resp(0, "write while the target clock stands", 3, 0, 3); tk("acknowledged frame", '{S, hd(W0,0), dw(8'hD1), dw(8'hD2), dw(8'hD3), P}); #5us; clkb_on = 1; #1us;
  tmsg("entry after the clock is back", 1, 0, 0, 0, 3); get_rx("data after the clock is back", 1, 1, '{8'hD1, 8'hD2, 8'hD3});
  sf_allow(0); wr(1, A_SFTY_STS, 32'h20);
  // reset in a frame with the clocks stopped: both enables fall without a clock edge
  put_tx(0, 0, '{8'h00, 8'h00, 8'h00, 8'h00}); cmd(0, c_reg(4, 0, 0, 0, 0, 0, 1), 32'h0004_0000); wait (p_scl_oe[0] && p_sda_oe[0] && !scl); #100; force clk_a = 1'b0; #20; rst_n = 0; #1; chk("pad enables fall without a clock", !p_scl_oe[0] && !p_sda_oe[0]); chk("pull-ups are off in reset", !(|p_sda_pu) && !(|p_scl_pu)); chk("filters are on in reset", !(|flt)); release clk_a; lines_on = 0; #100;
endtask
