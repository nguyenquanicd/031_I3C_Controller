// Test ID, priority: T05, high. Purpose: I2C controller on an open-drain bus with an independent I2C device model.
// Specification trace: REQ-FUNC-003, REQ-IF-001, REQ-IF-005, TEST-003, WF-002, WF-003; sequence 11.2.5; UM10204 table 10.
// Sequence: Fm write -> write without STOP and read -> clock stretching -> Fm+ write -> refused address -> refused data -> lost arbitration.
// Oracle: memory of the device model, bus tokens, SCL period, output values of the pads.
// Checks: stored data, read data, stretched transfer, period of Fm, output values always 0, error codes 0x5 and 0x9, arbitration event.
// Config: A is controller with bus_type 0x0 (I2C), the I2C device model at address 0x50 answers, B is off. Reset before the first access.
// Defect: SCL high time counted while SCL is stretched (fault 5 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 5 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t05_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t05_i2c;
  logic ok; logic [31:0] v; realtime t1, t2; int hi; tname = "T05"; ext_pu = 1; reset_all();
  wr(0, A_CONFIG, 32'h2); wr(0, A_PIO_STS_EN, 32'h23F); wr(0, A_DAT, dat(0, 7'h50, 0, 1)); wr(0, A_DAT+8, dat(0, 7'h51, 0, 1));
  wr(0, A_HC_CTRL, 32'h8000_0000); wr(0, A_PIO_CTRL, 32'h3); poll(0, A_HC_STATE, 4, 4, 100, ok); lines_on = 1; chk("INIT controller role", ok); #10us;
  hi = 0; fork begin : w forever begin @(posedge clk_a); if ((p_scl_oe[0] && p_scl[0]) || (p_sda_oe[0] && p_sda[0])) hi++; end end join_none
  put_tx(0, 0, '{8'h10, 8'hA5, 8'h5A, 8'hFF, 8'h00});
  cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0005_0000); repeat (3) @(negedge scl); t1 = $realtime; repeat (4) @(negedge scl); t2 = $realtime;
  chk("Fm period between 2.5 and 2.8 us", (t2-t1)/4 >= 2500.0 && (t2-t1)/4 < 2800.0, $sformatf("%0.0f ns", (t2-t1)/4));
  resp(0, "Fm write response", 1, 0, 5); tk("Fm write frame", '{S, hd(8'hA0,0), hd(8'h10,0), hd(8'hA5,0), hd(8'h5A,0), hd(8'hFF,0), hd(8'h00,0), P});
  eq("device memory", {dev.mem[16], dev.mem[17], dev.mem[18], dev.mem[19]}, 32'hA55A_FF00);
  put_tx(0, 0, '{8'h11}); cmd(0, c_reg(2, 0, 0, 0, 0, 0, 0), 32'h0001_0000); cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0002_0000);
  resp(0, "pointer write response", 2, 0, 1); resp(0, "read response", 3, 0, 2); get_rx("read data", 0, 0, '{8'h5A, 8'hFF});
  tk("combined frame", '{S, hd(8'hA0,0), hd(8'h11,0), S, hd(8'hA1,0), hd(8'h5A,0), hd(8'hFF,1), P});
  dev.stretch_ns = 5000; put_tx(0, 0, '{8'h20, 8'h77}); cmd(0, c_reg(4, 0, 0, 0, 0, 0, 1), 32'h0002_0000); resp(0, "stretched write", 4, 0, 2); eq("stretched data", dev.mem[32], 8'h77); dev.stretch_ns = 0; #5us; fmp = 1;
  put_tx(0, 0, '{8'h21, 8'h78}); cmd(0, c_reg(5, 0, 0, 0, 1, 0, 1), 32'h0002_0000); repeat (3) @(negedge scl); t1 = $realtime; @(negedge scl); t2 = $realtime;
  chk("Fm+ period 1.0 to 1.2 us", (t2-t1) >= 1000.0 && (t2-t1) < 1200.0, $sformatf("%0.0f ns", t2-t1)); resp(0, "Fm+ write", 5, 0, 2); eq("Fm+ data", dev.mem[33], 8'h78);
  #5us; fmp = 0; mon.q.delete(); put_tx(0, 0, '{8'h01}); cmd(0, c_reg(6, 0, 0, 1, 0, 0, 1), 32'h0001_0000); resp(0, "refused address", 6, 5, 0); tk("refused address frame", '{S, hd(8'hA2,1), P});
  wr(0, A_HC_RST, 32'h8); poll(0, A_HC_RST, 32'h8, 0, 10, ok); chk("transmit queue reset ends", ok); resume(0);
  dev.n_wr = 0; dev.nack_at = 1; put_tx(0, 0, '{8'h30, 8'h31, 8'h32}); cmd(0, c_reg(7, 0, 0, 0, 0, 0, 1), 32'h0003_0000); resp(0, "refused data byte", 7, 9, -1); dev.nack_at = -1;
  wr(0, A_HC_RST, 32'h8); poll(0, A_HC_RST, 32'h8, 0, 10, ok); resume(0); #10us;
  // another controller wins in the address: SDA is low while the IP releases it
  wr(0, A_IRQ_EN, 32'h4); put_tx(0, 0, '{8'h40}); cmd(0, c_reg(8, 0, 0, 0, 0, 0, 1), 32'h0001_0000); @(negedge scl); tb_sda_low = 1; chk_off = 1; #8us;
  chk("both lines released after the loss", !p_scl_oe[0] && !p_sda_oe[0]); resp(0, "lost arbitration", 8, 9, -1);
  rd(0, A_IRQ_RAW, v); chk("arbitration event", v[2]); chk("arbitration interrupt", int_hci[0]); tb_sda_low = 0; #1us;
  disable w; chk("pads never drive 1 (REQ-IF-001)", hi == 0, $sformatf("%0d clocks", hi)); ext_pu = 0; lines_on = 0;
endtask
