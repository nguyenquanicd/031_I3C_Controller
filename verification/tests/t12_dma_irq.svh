// Test ID, priority: T12, high. Purpose: register map, error response, DMA requests of the four queues, interrupt pins.
// Specification trace: REQ-IF-011, REQ-RESET-001, REQ-FUNC-009, TEST-010, TEST-014, TEST-016, WF-015; sequences 11.2.2, 11.2.3.
// Sequence: reset values -> unaligned access -> DMA write of 64 bytes in A served in B by DMA -> DMA read back -> version setting -> forced interrupts.
// Oracle: DMA model in the test with random acknowledge delay; data compared; reset values of section 11.
// Checks: reset values, PSLVERR, request level and fall, data of both directions, effective version, interrupt pins and clear.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; DMA enables of the target queues set in B. Reset before the first access.
// Defect: threshold twice too high (fault 12 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 12 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t12_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t12_dma_irq;
  logic ok; logic [31:0] v; logic [31:0] m[16], q[16]; int i, j; tname = "T12"; reset_all();
  rd(0, A_VERSION, v); eq("version", v, 32'h0001_0001); rd(0, A_CAP, v); eq("capability", v, 32'h0002_27E2); rd(0, A_HCI_VER, v); eq("HCI version", v, 32'h120); rd(0, A_QUE_SIZE, v); eq("queue sizes", v, 32'h0505_1010); rd(0, A_TM_OD, v); eq("open-drain times", v, 32'h0018_0078); rd(0, A_T_LVL, v); eq("target levels", v, 32'h0000_4000);
  d[0].apb.rd(16'h3FF0, v); chk("aligned address without a register: OKAY, reads 0", !d[0].apb.r_err && v == 0); d[0].apb.rd(16'h0002, v); chk("PSLVERR for an address that is not word aligned", d[0].apb.r_err); d[0].apb.w_strb = 4'h3; d[0].apb.wr(A_TM_OD, 32'hFFFF_FFFF); d[0].apb.w_strb = 4'hF; chk("PSLVERR for a write without all strobes", d[0].apb.r_err); rd(0, A_TM_OD, v); eq("no change by the refused write", v, 32'h0018_0078); d[0].apb.rd(A_VERSION, v); chk("no PSLVERR for a mapped address", !d[0].apb.r_err); chk("lines released after reset", !(|p_scl_oe) && !(|p_sda_oe) && !(|p_sda_pu) && !(|flt));
  wr(0, A_CONFIG, 32'h10); rd(0, A_CONFIG, v); eq("effective version 1.0", v[9:8], 0); wr(0, A_CONFIG, 32'h11); rd(0, A_CONFIG, v); eq("effective version 1.1.1", v[9:8], 1);
  pair_up(32'h301); wr(0, A_CONFIG, 32'h11); rd(0, A_CONFIG, v); eq("version held while enabled", v[9:8], 2); wr(0, A_CONFIG, 32'h12); wr(0, A_BUF_THR, 32'h0101_0101); wr(1, A_T_THR, 32'h101); foreach (m[k]) m[k] = 32'h0101_0101 * k ^ 32'h8421_C3A5 ^ (seed * 32'h11);
  chk("target transmit request is up", dma_ttx_req[1]); wr(0, A_DMA_CTRL, 32'h3); #100; chk("transmit request is up", dma_tx_req[0]); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0040_0000);
  fork
    for (i = 0; i < 16; i += 4) begin wait (dma_tx_req[0]); for (int k = 0; k < 4; k++) wr(0, A_DATA_PORT, m[i+k]); ack(0, 0); end
    for (j = 0; j < 16; j += 4) begin wait (dma_trx_req[1]); for (int k = 0; k < 4; k++) rd(1, A_T_RX_PORT, q[j+k]); ack(1, 3); end
  join
  ok = 1; foreach (m[k]) if (m[k] != q[k]) ok = 0; chk("64 bytes through both DMA channels", ok); resp(0, "DMA write response", 1, 0, 64); tmsg("DMA message", 1, 0, 0, 0, 64);
  wr(1, A_T_TX_MSG, 64);
  fork
    for (i = 0; i < 16; i += 4) begin wait (dma_ttx_req[1]); for (int k = 0; k < 4; k++) wr(1, A_T_TX_PORT, ~m[i+k]); ack(1, 2); if (i == 4) cmd(0, c_reg(2, 0, 0, 0, 0, 1, 1), 32'h0040_0000); end
    for (j = 0; j < 16; j += 4) begin wait (dma_rx_req[0]); for (int k = 0; k < 4; k++) rd(0, A_DATA_PORT, q[j+k]); ack(0, 1); end
  join
  ok = 1; foreach (m[k]) if (~m[k] != q[k]) ok = 0; chk("64 bytes back through both DMA channels", ok); resp(0, "DMA read response", 2, 0, 64);
  wr(0, A_IRQ_EN, 32'h1F); wr(0, A_HCI_SIG_EN, 0); wr(0, A_PIO_SIG_EN, 0); #100; chk("pin low before", !int_hci[0]); wr(0, A_IRQ_INJ, 32'h8); #100; chk("injected event raises the pin", int_hci[0]); wr(0, A_IRQ_INJ, 0); wr(0, A_IRQ_RAW, 32'h1F); #100; chk("pin falls after the clear", !int_hci[0]);
endtask
// Acknowledge after the burst; the request falls within one clock of the acknowledge
task ack(input int n, input int ch);
  repeat ($urandom_range(0, 9)) @(posedge clk_a); @(posedge clk_a); #0.1;
  case (ch) 0: dma_tx_ack[n] = 1; 1: dma_rx_ack[n] = 1; 2: dma_ttx_ack[n] = 1; default: dma_trx_ack[n] = 1; endcase
  @(posedge clk_a); #0.1; dma_tx_ack[n] = 0; dma_rx_ack[n] = 0; dma_ttx_ack[n] = 0; dma_trx_ack[n] = 0;
  case (ch) 0: ok_ack(!dma_tx_req[n]); 1: ok_ack(!dma_rx_req[n]); 2: ok_ack(!dma_ttx_req[n]); default: ok_ack(!dma_trx_req[n]); endcase
  repeat (4) @(posedge clk_a);
endtask
task ok_ack(input logic c); if (!c) chk("DMA request falls after the acknowledge", 1'b0); endtask
