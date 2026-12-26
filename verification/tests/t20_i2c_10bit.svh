// Test ID, priority: T20, high. Purpose: I2C Standard-mode timing and 10-bit addresses.
// Specification trace: REQ-FUNC-003, REQ-IF-001, TEST-003; sequence 11.2.5 MB01 to MB06; UM10204 section 3.1.11 and table 10.
// Sequence: device with 10-bit address 0x2A5 -> Sm write -> Sm write without STOP and read -> other 10-bit address -> Fm write -> 7-bit device again.
// Oracle: memory of the independent device model, bus tokens, SCL low, high and period measured on the line.
// Checks: Sm low, high and period limits, two-byte address frames, stored and read data, refusal of a foreign second address byte, normal use afterwards.
// Config: A is controller with bus_type 0x0 (I2C), the I2C device model answers a 10-bit address, B is off. Reset before the first access.
// Defect: Standard-mode uses the SCL low time of Fast-mode (fault 20 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 20 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t20_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t20_i2c_10bit;
  logic ok; realtime f1, r1, f2; tname = "T20"; ext_pu = 1; reset_all(); dev.ten = 1; dev.adr10 = 10'h2A5;
  wr(0, A_CONFIG, 32'h2); wr(0, A_PIO_STS_EN, 32'h23F); wr(0, A_DAT, dat(0, 7'h7A, 0, 1)); wr(0, A_DAT+8, dat(0, 7'h50, 0, 1));
  wr(0, A_HC_CTRL, 32'h8000_0000); wr(0, A_PIO_CTRL, 32'h3); poll(0, A_HC_STATE, 4, 4, 100, ok); lines_on = 1; chk("INIT controller role", ok); #10us;
  put_tx(0, 0, '{8'hA5, 8'h40, 8'hC3, 8'h3C}); cmd(0, c_reg(1, 0, 0, 0, 2, 0, 1), 32'h0004_0000);
  repeat (3) @(negedge scl); f1 = $realtime; @(posedge scl); r1 = $realtime; @(negedge scl); f2 = $realtime;
  chk("Sm low time at least 4.7 us", r1 - f1 >= 4700.0, $sformatf("%0.0f ns", r1 - f1)); chk("Sm high time at least 4.0 us", f2 - r1 >= 4000.0, $sformatf("%0.0f ns", f2 - r1));
  chk("Sm period 10 to 11 us", f2 - f1 >= 10000.0 && f2 - f1 < 11000.0, $sformatf("%0.0f ns", f2 - f1));
  resp(0, "Sm write response", 1, 0, 4, 1000); tk("10-bit write frame", '{S, hd(8'hF4,0), hd(8'hA5,0), hd(8'h40,0), hd(8'hC3,0), hd(8'h3C,0), P}); eq("device memory", {dev.mem[64], dev.mem[65]}, 16'hC33C);
  put_tx(0, 0, '{8'hA5, 8'h41}); cmd(0, c_reg(2, 0, 0, 0, 2, 0, 0), 32'h0002_0000); cmd(0, c_reg(3, 0, 0, 0, 2, 1, 1), 32'h0002_0000);
  resp(0, "address part", 2, 0, 2, 1000); resp(0, "10-bit read", 3, 0, 2, 1000); get_rx("read data", 0, 0, '{8'h3C, 8'h18});
  tk("10-bit read frame", '{S, hd(8'hF4,0), hd(8'hA5,0), hd(8'h41,0), S, hd(8'hF5,0), hd(8'h3C,0), hd(8'h18,1), P});
  put_tx(0, 0, '{8'hA6, 8'h42}); cmd(0, c_reg(4, 0, 0, 0, 0, 0, 1), 32'h0002_0000); resp(0, "foreign second address byte refused", 4, 9, -1); tk("refused frame", '{S, hd(8'hF4,0), hd(8'hA6,1), P});
  wr(0, A_HC_RST, 32'h8); poll(0, A_HC_RST, 32'h8, 0, 10, ok); resume(0);
  put_tx(0, 0, '{8'hA5, 8'h43, 8'h99}); cmd(0, c_reg(5, 0, 0, 0, 0, 0, 1), 32'h0003_0000); resp(0, "10-bit write in Fm", 5, 0, 3); eq("Fm data", dev.mem[67], 8'h99);
  #5us; dev.ten = 0; put_tx(0, 0, '{8'h44, 8'h66}); cmd(0, c_reg(6, 0, 0, 1, 2, 0, 1), 32'h0002_0000); resp(0, "7-bit device in Sm", 6, 0, 2, 1000); eq("7-bit data", dev.mem[68], 8'h66); ext_pu = 0; lines_on = 0;
endtask
