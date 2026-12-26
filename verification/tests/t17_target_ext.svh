// Test ID, priority: T17, high. Purpose: target under an independent open-drain controller made by the bench; parity error; I2C use.
// Specification trace: REQ-FUNC-003, REQ-FUNC-004, TEST-004, TEST-012, WF-006; section 6.5.4 I2C static address mode; ERR-020.
// Sequence: I2C write and read at the static address -> foreign address -> SETDASA -> private write with good and bad parity -> read.
// Oracle: the bench drives and samples both wires; acknowledge bits, data and message entries are compared.
// Checks: acknowledge, message types 8 and 9, data, no answer to a foreign address, address by SETDASA, parity error entry with err 1.
// Config: B is target with a static address, the bench drives SCL and SDA, A is off. Reset before the first access.
// Defect: static address never answered in I2C use (fault 17 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 17 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t17_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t17_target_ext;
  logic a; logic [7:0] q; logic [31:0] v; tname = "T17"; ext_pu = 1; chk_off = 1; reset_all(); tgt_id(1, 7'h2A, 32'h3); #250us; lines_on = 1;
  oc_start(); oc_byte(8'h54, a); chk("static address acknowledged", !a); oc_byte(8'hA7, a); chk("byte 0 acknowledged", !a); oc_byte(8'h3E, a); chk("byte 1 acknowledged", !a); oc_stop(); #2us;
  tmsg("I2C write entry", 1, 8, 0, 0, 2); get_rx("I2C write data", 1, 1, '{8'hA7, 8'h3E});
  put_tx(1, 1, '{8'h96, 8'h0F}); wr(1, A_T_TX_MSG, 2); #2us;
  oc_start(); oc_byte(8'h55, a); chk("read address acknowledged", !a); oc_read(q, 0); eq("I2C read byte 0", q, 8'h96); oc_read(q, 1); eq("I2C read byte 1", q, 8'h0F); oc_stop(); #2us; tmsg("I2C read entry", 1, 9, 0, 0, 2);
  oc_start(); oc_byte(8'h58, a); chk("foreign address not acknowledged", a); oc_stop(); #2us; rd(1, A_T_LVL, v); eq("no entry for a foreign address", v[19:16], 0);
  // SETDASA by the bench: broadcast header, code, static address, dynamic address 0x31
  oc_start(); oc_byte(8'hFC, a); chk("broadcast header acknowledged", !a); oc_par(8'h87, 0); oc_start(); oc_byte(8'h54, a); chk("SETDASA address acknowledged", !a); oc_par({DA0, 1'b0}, 0); oc_stop(); #3us;
  rd(1, A_T_ADDR, v); eq("dynamic address", v[23:16], {1'b1, DA0});
  oc_start(); oc_byte(W0, a); chk("dynamic address acknowledged", !a); oc_par(8'h12, 0); oc_par(8'h34, 0); oc_stop(); #2us; tmsg("private write entry", 1, 0, 0, 0, 2); get_rx("private write data", 1, 1, '{8'h12, 8'h34});
  oc_start(); oc_byte(W0, a); oc_par(8'h56, 0); oc_par(8'h78, 1); oc_par(8'h9A, 0); oc_stop(); #2us; rd(1, A_T_MSG, v); eq("entry with parity error", v[31:20], {1'b1, 3'd1, 4'd0, 4'd0}); rd(1, A_T_IRQ_RAW, v);
  wr(1, A_T_CTRL, 32'h2_0003); #2us; oc_start(); oc_byte(8'h54, a); chk("static address is no longer used", a); oc_stop();
  oc_start(); oc_byte(W0, a); chk("next frame is accepted after the error", !a); oc_par(8'hC1, 0); oc_stop(); #2us; tmsg("entry after the error", 1, 0, 0, 0, 1); ext_pu = 0; lines_on = 0;
endtask
// Open-drain controller of the bench: 2.5 us per bit; SDA changes in the middle of SCL low
task oc_start; tb_sda_low = 0; #600; tb_scl_low = 0; #800; tb_sda_low = 1; #700; tb_scl_low = 1; #600; endtask
task oc_stop;  tb_sda_low = 1; #700; tb_scl_low = 0; #800; tb_sda_low = 0; #1500; endtask
task oc_bit(input logic d, output logic s); tb_sda_low = ~d; #700; tb_scl_low = 0; #700; s = sda; #100; tb_scl_low = 1; #600; endtask
task oc_byte(input logic [7:0] b, output logic nack); logic s; for (int i = 7; i >= 0; i--) oc_bit(b[i], s); oc_ack(nack); endtask
// Acknowledge: SDA is sampled at the SCL rise, then the controller holds an acknowledge low (PAD-07, 6.5.4)
task oc_ack(output logic nack); tb_sda_low = 0; #700; tb_scl_low = 0; wait (scl); #1; nack = sda; if (!nack) tb_sda_low = 1; #800; tb_scl_low = 1; #600; endtask
task oc_par(input logic [7:0] b, input logic wrong); logic s; for (int i = 7; i >= 0; i--) oc_bit(b[i], s); oc_bit((~^b) ^ wrong, s); endtask
task oc_read(output logic [7:0] b, input logic nack); logic s; for (int i = 7; i >= 0; i--) begin oc_bit(1'b1, s); b[i] = s; end oc_bit(nack, s); endtask
