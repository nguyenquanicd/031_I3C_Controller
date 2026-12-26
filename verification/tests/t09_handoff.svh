// Test ID, priority: T09, high. Purpose: controller role handoff to the second IP and back.
// Specification trace: REQ-FUNC-005, TEST-005, WF-012; sequence 11.2.9 MF01 to MF07; CFG-FULL.
// Sequence: A active, B standby -> assignment -> role request of B -> DEFTGTS -> refusal while dly_nak -> give the role -> B writes to A -> role back.
// Oracle: role state of both devices, SCL drivers of both pads, bus tokens.
// Checks: role request in the IBI queue, device list, refused handoff, one owner at every time, transfer by the new controller, return.
// Config: A is active controller, B is standby controller and target. Reset before the first access.
// Defect: new controller drops the role without bus_en (fault 9 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 9 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t09_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t09_handoff;
  logic ok; logic [31:0] v; int both, none; tname = "T09"; ho = 1; reset_all();
  // both devices are controller capable: BCR bits 7:6 = 01
  wr(0, A_CONFIG, 32'h12); wr(1, A_CONFIG, 32'h12); wr(1, A_PIO_STS_EN, 32'h23F); wr(0, A_DAT, dat(DA0, 7'h00, 3'b000, 0)); wr(1, A_DAT, dat(7'h08, 7'h00, 3'b000, 0));
  for (int n = 0; n < 2; n++) begin wr(n, A_SC_CHAR, 32'h06C0_0964 + (n << 16)); wr(n, A_SC_PID, 32'h1111_0000 + n); wr(n, A_SC_GCAP, 0); end
  wr(0, A_SC_CTRL, 32'h4000_F00C); wr(1, A_SC_CTRL, 32'h8000_F00C); ctrl_on(0); #5us;
  cmd(0, c_daa(1, 8'h07, 0, 1, 1), 0); resp(0, "assignment of the standby controller", 1, 0, -1); rd(1, A_SC_ADDR, v); eq("standby address", v[31:16], {1'b1, 8'h0, DA0});
  wr(1, A_SC_CTRL, 32'h8000_F02C); poll(0, A_PIO_STS, 4, 4, 100, ok); rd(0, A_IBI_PORT, v); eq("role request in the queue", ibi_id(v), {16'h0, W0, 8'h00}); poll(1, A_SC_STS, 32'hE0, 32'h80, 50, ok); chk("role request acknowledged", ok);
  put_tx(0, 0, '{8'h01, 8'h10, 8'h66, 8'h66, 8'h10}); #1us; rd(0, A_HC_STATE, v); eq("A is the owner", v[2], 1);
  wr(0, A_HC_RST, 32'h8); poll(0, A_HC_RST, 8, 0, 10, ok);
  // DEFTGTS: count, controller address, characteristics, then the device
  put_tx(0, 0, '{8'h02, 8'h10, 8'hC0, 8'h66, 8'h00, W0, 8'hC1, 8'h66, 8'h00}); cmd(0, c_reg(2, 1, 8'h08, 0, 0, 0, 1), 32'h0009_0000); resp(0, "DEFTGTS response", 2, 0, 9);
  tmsg("device list for software", 1, 3, 0, 0, 9); get_rx("device list data", 1, 1, '{8'h02, 8'h10, 8'hC0, 8'h66, 8'h00, W0, 8'hC1, 8'h66, 8'h00}); rd(1, A_SC_CTRL, v); eq("dly_nak and rx_nak set", v[1:0], 2'b11);
  wr(0, A_SC_CTRL, 32'h4000_F008); cmd(0, {24'h800007, 8'h1F} | 32'h0, 0); resp(0, "role refused while the list is not read", 3, 5, -1, 500); rd(1, A_HC_STATE, v); eq("B is not the owner", v[2], 0); resume(0);
  wr(1, A_SC_CTRL, 32'h8000_F00F); rd(1, A_SC_CTRL, v); eq("refusal bits cleared", v[2:0], 3'b100); wr(1, A_HC_ADDR, 0);
  both = 0; none = 0; fork begin : w forever begin @(posedge clk_a); if (&p_scl_oe && (p_scl[0] != p_scl[1])) both++; if (!(|p_scl_oe) && !(|p_scl_hk)) none++; end end join_none
  mon.q.delete(); cmd(0, {24'h800007, 8'h27}, 0); resp(0, "handoff response", 4, 0, -1); tk("GETACCCR frame", '{S, hd(8'hFC,0), dw(8'h91), S, hd(R0,0), rw({DA0, ~^DA0},0), P}, 1);
  poll(1, A_HC_STATE, 4, 4, 100, ok); chk("B is the active controller", ok); poll(0, A_HC_STATE, 4, 0, 200, ok); chk("A gave the role away", ok);
  rd(1, A_SC_INT, v); chk("accept event", v[13]); wr(1, A_HC_CTRL, 32'h8000_0000); wr(1, A_PIO_CTRL, 32'h3); #10us; mon.q.delete();
  wr(0, A_T_CTRL, 32'h1); put_tx(1, 0, '{8'hE1, 8'hE2}); cmd(1, c_reg(5, 0, 0, 0, 0, 0, 1), 32'h0002_0000); resp(1, "write of the new controller", 5, 0, 2); tk("frame of the new controller", '{S, hd(8'h10,0), dw(8'hE1), dw(8'hE2), P});
  tmsg("A receives as target", 0, 0, 0, 0, 2); get_rx("data in A", 0, 1, '{8'hE1, 8'hE2}); rd(0, A_SC_INT, v); chk("A reports the handoff", |v[1:0], $sformatf("%h", v));
  wr(0, A_SC_CTRL, 32'h4000_F00F); wr(1, A_SC_CTRL, 32'h8000_F008); cmd(1, {24'h800007, 8'h37}, 0); resp(1, "handoff back", 6, 0, -1); poll(0, A_HC_STATE, 4, 4, 200, ok); chk("A is active again", ok); poll(1, A_HC_STATE, 4, 0, 200, ok); chk("B is standby again", ok);
  disable w; chk("SCL never has two levels", both == 0, $sformatf("%0d", both)); chk("SCL never floats", none == 0, $sformatf("%0d", none));
endtask
