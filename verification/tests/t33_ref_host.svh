// Test ID, priority: T33, high. Purpose: registers, interrupt outputs, DMA requests and queue levels against the independent host-side model hm.
// Specification trace: REQ-IF-011, REQ-RESET-001, REQ-FUNC-004, TEST-010, TEST-014, TEST-016; CFG-FULL. Expected behaviour: sections 6.2, 6.3, 6.4, 11.2.2, 11.2.3, 11.3, 11.4 and the CSR workbook, by hm.
// Sequence: read of the whole map -> random writes, forced and injected events with random enables -> queue levels at all legal thresholds without a bus -> receive queues filled over the bus -> both target addresses with their own identity, messages and requests.
// Oracle: hm predicts every answer and pin from the APB traffic alone; the bus peers are rt0 and rc; the test compares the counters of hm.
// Checks: reset map, random access, interrupt causes one by one, DMA requests of four queues, levels, identity and messages of target address 1.
// Config: first design A without a bus, then A with rt0 as target, then B with two target addresses and rc as controller; the host-side model hm listens at both APB ports. Reset before the first access.
// Defect: an HCI status bit does not reach the interrupt output (fault 33 of scripts/negative.py); every target address answers GETPID with the identity of address 0 (fault 133 of scripts/negative.py); a DMA request falls with the queue level, before its acknowledge (fault 233 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 33 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t33_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t33_ref_host;
  logic ok, nk, g; logic [31:0] v, m; logic [15:0] a; logic [7:0] b[], h; bq_t q, r, z; int n, cnt; map_t mp; tname = "T33"; z = {}; reset_all();
  // 1. whole map after reset, on both devices
  for (int i = 0; i < 'h1A00; i += 4) begin rd(0, 16'(i), v); if (i < 'h100 || i >= 'h1000) rd(1, 16'(i), v); end hm_ok("map after reset");
  // 2. random writes and reads of all registers that start nothing
  for (int k = 0; k < 1500; k++) begin
    a = hr_addr(); v = $urandom; if ($urandom_range(0, 15) == 0) a[1:0] = 2'($urandom_range(1, 3));
    if ($urandom_range(0, 19) == 0) d[0].apb.w_strb = 4'($urandom_range(0, 14));
    if ($urandom_range(0, 2) != 0) d[0].apb.wr(a, v); else d[0].apb.rd(a, v); d[0].apb.w_strb = 4'hF; if ($urandom_range(0, 2) == 0) #60;
  end hm_ok("random access");
  // 3. every interrupt cause alone: force or inject, enable, read, clear
  reset_all(); wr(0, A_HCI_STS_EN, 32'h3C00); wr(0, A_PIO_STS_EN, 32'h23F); wr(0, A_SC_INT_EN, 0);
  for (int i = 0; i < 5; i++)  one_cause(A_IRQ_INJ, A_IRQ_EN, A_IRQ_RAW, 1 << i, 0, 1);
  for (int i = 10; i < 14; i++) one_cause(A_HCI_FRC, A_HCI_SIG_EN, A_HCI_STS, 1 << i, 0, 0);
  one_cause(A_PIO_FRC, A_PIO_SIG_EN, A_PIO_STS, 32'h200, 0, 0); one_cause(A_PIO_FRC, A_PIO_SIG_EN, A_PIO_STS, 32'h20, 0, 0);
  for (int i = 0; i < 20; i++) if (i < 4 || (i > 9 && i != 15)) one_cause(A_SC_FRC, A_SC_INT_EN, A_SC_INT, 1 << i, 0, 0);
  for (int i = 2; i < 14; i++) one_cause(A_T_IRQ_INJ, A_T_IRQ_EN, A_T_IRQ_RAW, 1 << i, 1, 1); hm_ok("interrupt causes");
  // 4. transmit side of the queues without a bus, all legal thresholds
  for (int c = 0; c < 6; c++) begin
    reset_all(); wr(0, A_BUF_THR, 32'h0101_0100 | c); wr(0, A_T_THR, 32'h100 | c); wr(0, A_PIO_STS_EN, 32'h23F); wr(0, A_PIO_SIG_EN, 32'h1); wr(0, A_T_IRQ_EN, 32'h2); wr(0, A_DMA_CTRL, 32'h1); wr(0, A_T_CTRL, 32'h100);
    for (int i = 0; i < 66; i++) begin
      wr(0, A_DATA_PORT, $urandom); wr(0, A_T_TX_PORT, $urandom); #60; rd(0, A_DBG_BUF, v); rd(0, A_T_LVL, v); rd(0, A_PIO_STS, v);
      if (i % 9 == 4 || i > 61) begin ack(0, 0); ack(0, 2); wr(0, A_T_IRQ_RAW, 32'h2); #60; rd(0, A_T_IRQ_RAW, v); end
    end
    chk($sformatf("requests are 0 with full queues, code %0d", c), !dma_tx_req[0] && !dma_ttx_req[0]);
    wr(0, A_HC_RST, 32'h8); poll(0, A_HC_RST, 32'h3F, 0, 20, ok); chk("transmit queue reset ends", ok); wr(0, A_T_CTRL, 32'h1_0100); poll(0, A_T_CTRL, 32'h3_0000, 0, 20, ok); chk("target queue reset ends", ok); #200; rd(0, A_DBG_BUF, v); rd(0, A_T_LVL, v);
    chk("requests are 1 with empty queues", dma_tx_req[0] && dma_ttx_req[0]);
  end
  reset_all(); wr(0, A_QUE_THR, 32'h0101_0104); wr(0, A_PIO_STS_EN, 32'h23F); wr(0, A_PIO_SIG_EN, 32'h8);
  hm_ok("levels of the transmit side");
  // 5. receive queue of the controller: rt0 sends n bytes, hm is told only the number that rt0 sent
  rt1.hj_dev = 0; ref_targets(); rt1.en = 0; cmd(0, c_daa(15, 8'h07, 1, 1, 1), 0); resp(0, "assignment", 15, 0, -1); #3us;
  for (int c = 0; c < 6; c++) begin
    wr(0, A_BUF_THR, 32'h0101_0001 | (c << 8)); n = c == 5 ? 256 : 4 * $urandom_range(2 << c, 63); q = {}; repeat (n) q.push_back(8'($urandom)); q2b(q, b); rt0.tx_data = q;
    wr(0, A_DMA_CTRL, 32'h2); wr(0, A_PIO_SIG_EN, 32'h2); cmd(0, c_reg(2, 0, 0, 1, 0, 1, 1), {16'(n), 16'h0}); resp(0, "read", 2, 0, n, 1500); #3us;
    d[0].hm.exp_rx(rt0.rx_len.size() > 0 ? rt0.rx_len[$] / 4 : -1); #100; chk("receive request is up", dma_rx_req[0]); rd(0, A_DBG_BUF, v); ack(0, 1); ok = 1;
    for (int i = 0; i < n / 4; i++) begin rd(0, A_DATA_PORT, v); if (v != {b[4*i+3], b[4*i+2], b[4*i+1], b[4*i]}) ok = 0; #60; if (i % 5 == 1) begin rd(0, A_DBG_BUF, v); rd(0, A_PIO_STS, v); if (dma_rx_req[0]) ack(0, 1); end end
    if (dma_rx_req[0]) ack(0, 1); #100; chk("receive data", ok); chk("no request with an empty queue", !dma_rx_req[0]); wr(0, A_DMA_CTRL, 0); rt_clear();
  end ref_ok("REF after the reads"); hm_ok("receive queue of the controller"); rt0.en = 0; rt1.en = 0;
  // 6. receive queue of the target and the two target addresses, rc is the controller
  ref_ctrl(32'h201, 1); ref_wake(); ref_ctrl_daa(1); rc.t_low = 40; cnt = 0;
  for (int c = 0; c < 6; c++) begin
    wr(1, A_T_THR, 32'h1 | (c << 8)); wr(1, A_T_IRQ_RAW, 32'h3FFF); wr(1, A_T_IRQ_EN, 32'h1); n = c == 5 ? 256 : 4 * $urandom_range(2 << c, 63); q = {}; repeat (n) q.push_back(8'($urandom)); q2b(q, b);
    rc.priv_write((c & 1) ? DA1 : DA0, q, 1, nk); chk("write acknowledged", !nk); #3us; d[1].hm.exp_trx(n / 4); #100; chk("target receive request is up", dma_trx_req[1]); rd(1, A_T_LVL, v); ack(1, 3); tmsg("entry with the target number", 1, 0, 0, c & 1, n); ok = 1;
    for (int i = 0; i < n / 4; i++) begin rd(1, A_T_RX_PORT, v); if (v != {b[4*i+3], b[4*i+2], b[4*i+1], b[4*i]}) ok = 0; #60; if (i % 5 == 1) begin rd(1, A_T_LVL, v); wr(1, A_T_IRQ_RAW, 32'h1); #60; rd(1, A_T_IRQ_STS, v); if (dma_trx_req[1]) ack(1, 3); end end
    if (dma_trx_req[1]) ack(1, 3); #100; chk("target data", ok); chk("no target request with an empty queue", !dma_trx_req[1]);
  end hm_ok("receive queue of the target");
  // identity, limits and requests of target address 1 (address 0 is covered by T28 and T30)
  get1(8'h8D, '{8'h04, 8'hB2, 8'h12, 8'h35, 8'h56, 8'h78}, "GETPID of address 1"); get1(8'h8E, '{8'h26}, "GETBCR of address 1"); get1(8'h8F, '{8'h22}, "GETDCR of address 1");
  for (int k = 0; k < 4; k++) begin
    n = $urandom_range(1, 40); q = {}; repeat (n) q.push_back(8'($urandom)); q2b(q, b); put_tx(1, 1, b); wr(1, A_T_TX_MSG, {15'h0, 1'(k), 16'(n)}); #1us;
    rc.nack_sr_retry = 0; rc.priv_read((k & 1) ? DA0 : DA1, 64, 1, r, nk, g); chk("the message is not given to the other address", nk, qs(r)); rc.nack_sr_retry = 1;
    rc.priv_read((k & 1) ? DA1 : DA0, 64, 1, r, nk, g); chk("message of its own address", !nk && g && qeq(r, q), qs(r)); #1us; tmsg("read entry", 1, 1, 0, k & 1, n);
  end
  for (int k = 0; k < 4; k++) begin
    v = $urandom; wr(1, A_T_REQ_DAT, v); wr(1, A_T_REQ, {8'(8'h90 + k), 5'h0, 3'd3, 6'h0, 2'(k & 1), 8'h01}); rc.serve(1, 8, 100000.0, g, h, r);
    chk($sformatf("interrupt of target address %0d", k & 1), g && h == ((k & 1) ? R1 : R0) && qeq(r, '{8'(8'h90 + k), v[7:0], v[15:8], v[23:16]}), $sformatf("%b %h %s", g, h, qs(r))); #1us; rd(1, A_T_REQ_STS, v); eq("request accepted", v & 32'h71, 32'h10);
  end
  rc.setnewda(DA1, 7'h46, nk); chk("SETNEWDA to address 1", !nk); #1us; rd(1, A_T_ADDR+4, v); eq("new address of target 1", v[23:16], {1'b1, 7'h46}); rd(1, A_T_ADDR, v); eq("address of target 0 is kept", v[23:16], {1'b1, DA0});
  rc.nack_sr_retry = 0; rc.priv_write(DA1, '{8'h1}, 1, nk); chk("the old address is refused", nk); rc.nack_sr_retry = 1; rc.priv_write(7'h46, '{8'h2, 8'h3}, 1, nk); chk("the new address is acknowledged", !nk); #1us; tmsg("entry after the change", 1, 0, 0, 1, 2); get_rx("data after the change", 1, 1, '{8'h2, 8'h3});
  for (int i = 0; i < 'h1A00; i += 4) if (i != int'(A_T_MSG)) rd(1, 16'(i), v); ref_ok(); hm_ok("end");
endtask
task automatic get1(input logic [7:0] code, input bq_t e, input string id); bq_t r; logic nk; rc.ccc_rd(code, 0, 8'h0, DA1, 16, r, nk); chk(id, !nk && qeq(r, e), {nk ? "NACK " : "", qs(r)}); endtask
task hm_ok(input string id); int n, h; n = 0; h = 0; foreach (d[0].hm.bad[i]) begin n += d[0].hm.bad[i] + d[1].hm.bad[i]; h += d[0].hm.hit[i] + d[1].hm.hit[i]; end chk({"HOST model agrees: ", id}, n == 0 && h > 0, $sformatf("%0d of %0d comparisons differ", n, h)); endtask
// Address of a register whose write starts no transfer and no reset
function automatic logic [15:0] hr_addr();
  logic [15:0] x;
  do begin x = $urandom_range(0, 3) == 0 ? 16'($urandom_range(0, 40) * 4) : 16'(16'h1000 + $urandom_range(0, 'h27F) * 4); end
  while (x inside {A_CONFIG, A_BT_CTRL, A_HC_CTRL, A_HC_RST, A_CMD_PORT, A_PIO_CTRL, A_PIO_FRC, A_T_CTRL, A_T_RST, A_T_REQ, A_T_TX_MSG, A_SC_CTRL, A_HC_ADDR});
  return x;
endfunction
// One interrupt cause: pin low, event, status, enable, pin high, clear, pin low. inj: the raw bit is set by a rising edge of the injection bit
task one_cause(input logic [15:0] frc, input logic [15:0] en, input logic [15:0] raw, input logic [31:0] m, input logic tgt, input logic inj);
  logic [31:0] v; logic p0, p1, p2, p3; #100; p0 = tgt ? int_tgt[0] : int_hci[0]; wr(0, en, m); #100; p1 = tgt ? int_tgt[0] : int_hci[0]; wr(0, frc, m); #100; p2 = tgt ? int_tgt[0] : int_hci[0]; rd(0, raw, v);
  if (inj) begin rd(0, tgt ? A_T_IRQ_STS : A_IRQ_STS, v); wr(0, frc, 0); end wr(0, raw, m); #100; p3 = tgt ? int_tgt[0] : int_hci[0]; rd(0, raw, v); wr(0, en, 0);
  chk($sformatf("cause %h of register %h", m, raw), {p0, p1, p2, p3} == 4'b0010, $sformatf("%b", {p0, p1, p2, p3}));
endtask
