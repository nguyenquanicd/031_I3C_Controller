// Test ID, priority: T39, high. Purpose: no false error of the target bus checker over the whole range of the core clock.
// Specification trace: REQ-SAFE-007, REQ-CLK-001, TEST-027; CFG-FULL, CFG-ASILB, CFG-ASILD.
// Sequence: for the core clocks 200, 240, 300, 400, 500 and 600 MHz of the target (200 MHz is the lowest clock for 12.5 MHz I3C, ASM-002): assignment, private writes and reads, command codes, interrupt, HDR-DDR write and read, HDR-BT write.
// Oracle: responses, message entries and data of the traffic; the event monitor of i3c_sfty_chk allows no error event.
// Checks: transfers at every clock, no event of any mechanism, alarm idle.
// Config: A is controller at 600 MHz, B is target with HDR-DDR and HDR-BT; all built-in mechanisms raise the alarm. Reset for every clock.
// Defect: the bus checker compares with a wrong parity (fault 39 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 39 --seeds 1; build by scripts/build.sh with +define+ASIL=0, 1 or 2. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t39_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t39_tgt_clocks;
  logic ok; logic [31:0] v; logic [7:0] b[]; int n; real p[6]; string id; tname = "T39"; p = '{5.0, 4.167, 3.333, 2.5, 2.0, 1.667};
  foreach (p[k]) begin
    t_corb = p[k]; #50; id = $sformatf("%0.0f MHz", 1000.0 / p[k]); pair_up(32'hD); wr(1, A_TM_TICK, int'(1000.0 / p[k]));
    for (int i = 0; i < 4; i++) begin
      n = $urandom_range(1, 24); b = new[n]; foreach (b[j]) b[j] = 8'($urandom); put_tx(0, 0, b); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), {16'(n), 16'h0}); resp(0, {id, ": write"}, 1, 0, n); tmsg({id, ": write entry"}, 1, 0, 0, 0, n); get_rx({id, ": write data"}, 1, 1, b);
      n = $urandom_range(1, 24); b = new[n]; foreach (b[j]) b[j] = 8'($urandom); put_tx(1, 1, b); wr(1, A_T_TX_MSG, n); #2us; cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), {16'(n), 16'h0}); resp(0, {id, ": read"}, 2, 0, n); get_rx({id, ": read data"}, 0, 0, b); tmsg({id, ": read entry"}, 1, 1, 0, 0, n);
    end
    cmd(0, c_imm(3, 1, 8'h09, 0, 0, 2, 1), 32'h0000_8000); resp(0, {id, ": SETMWL"}, 3, 0, -1); cmd(0, c_reg(4, 1, 8'h8D, 0, 0, 1, 1), 32'h0006_0000); resp(0, {id, ": GETPID"}, 4, 0, 6); get_rx({id, ": identity"}, 0, 0, '{8'h04, 8'hB2, 8'h12, 8'h34, 8'h56, 8'h78});
    wr(1, A_T_REQ, {8'h5C, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); poll(0, A_PIO_STS, 32'h4, 32'h4, 100, ok); rd(0, A_IBI_PORT, v); eq({id, ": interrupt"}, ibi_id(v), {16'h0, R0, 8'd1}); rd(0, A_IBI_PORT, v); eq({id, ": mandatory byte"}, v[7:0], 8'h5C); #3us;
    b = '{8'h13, 8'h57, 8'h9B, 8'hDF}; put_tx(0, 0, b); cmd(0, c_reg(5, 1, 8'h18, 0, 6, 0, 1), 32'h0004_0000); resp(0, {id, ": DDR write"}, 5, 0, 4); tmsg({id, ": DDR entry"}, 1, 4, 0, 0, 4); get_rx({id, ": DDR data"}, 1, 1, b);
    put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #2us; cmd(0, c_reg(6, 1, 8'h19, 0, 6, 1, 1), 32'h0004_0000); resp(0, {id, ": DDR read"}, 6, 0, 4); get_rx({id, ": DDR read data"}, 0, 0, b); tmsg({id, ": DDR read entry"}, 1, 5, 0, 0, 4);
    put_tx(0, 0, b); wr(0, A_IRQ_RAW, 32'h1F); bt(4'h5, 4, 0); tmsg({id, ": BT entry"}, 1, 6, 0, 0, 4); get_rx({id, ": BT data"}, 1, 1, b); #3us; sf_sts({id, ": no event in A"}, 0, 0); sf_sts({id, ": no event in B"}, 1, 0);
  end
endtask
