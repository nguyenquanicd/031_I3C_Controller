// Independent model of the host side of one device: APB4 register rules, interrupt outputs, DMA requests and queue levels.
// It only listens. It predicts from the APB traffic, the acknowledges and the resets, compares with the answers and pins of the
// design and counts the comparisons (H1 to H17). Written from the specification only: section 6.2 (ports), 6.3 and 11.4 (APB
// behaviour), 6.4 (interrupts, requests), 11.2.2, 11.2.3, 11.3, and the field table of the CSR workbook (i3c_host_map.svh).
// Every state is known 1, known 0 or unknown. The model does not follow the I3C bus: bus traffic makes an event bit or a level
// unknown, and it is compared again when a read, a reset, a clear on a quiet bus or exp_rx/exp_trx of a test makes it known.
`timescale 1ns/1ps
`include "i3c_chk.svh"
module i3c_ref_host #(parameter string PRE = "H", parameter int N = 18, parameter int QD = 64, parameter int CD = 16, parameter int ST = 16, parameter int ASIL = 0) (
  input logic [10:0] allow,   // safety events that the running test causes on purpose
  input logic pclk, clk, rst_n, sel, done, wr, err, input logic [15:0] a, input logic [31:0] wd, rd, input logic [3:0] strb,
  input logic [3:0] req, ack, input logic int_hci, int_tgt, scl, sda);   // req, ack: 0 transmit, 1 receive, 2 target transmit, 3 target receive
`include "i3c_regs.svh"
`include "i3c_host_map.svh"
  int hit[N], bad[N]; initial foreach (hit[i]) begin hit[i] = 0; bad[i] = 0; end
  localparam logic [31:0] EV_HCI = 32'h3C00, EV_PIO = 32'h220, EV_SC = 32'hF_7C0F, EV_T = 32'h3FFF, EV_IRQ = 32'h1F, EV_SF = 32'h7FF;
  // Safety: value of the capability register (section 11.3); lck: the settings are locked
  localparam logic [31:0] SF_CAP = ASIL == 2 ? 32'hFF02 : ASIL == 1 ? 32'hEF01 : 32'h0; logic lck = 0;
  logic [31:0] sh[2048];                                  // written value of every register
  logic [31:0] k1[6], k0[6];                              // event bits known 1, known 0: irq_raw, hci_sts, pio_sts, sc_int, t_irq_raw, sfty_sts
  int lv[5]; logic lk[5];                                 // words in transmit, receive, target transmit, target receive queue; entries in the command queue
  logic [3:0] h1 = 0, h0 = 0, p_req = 0;                  // request known 1, known 0
  logic cmd_any = 0, msg_any = 0; int st = 0; realtime t_act = 0; logic [5:0] p_rst = 0; logic [1:0] p_trst = 0; logic [4:0] pio_x = 0;
  wire logic quiet = scl & sda;
  function automatic logic [31:0] s(input logic [15:0] x); return sh[x[12:2]]; endfunction
  function automatic int thr(input logic [2:0] c); return 2 << c; endfunction
  function automatic logic is_quiet(); return quiet && ($realtime - t_act > 2000.0); endfunction

  task rst_all;
    for (int i = 0; i < 2048; i++) begin automatic map_t m = host_map(16'(i * 4)); sh[i] = m.rst; end
    foreach (k1[i]) begin k1[i] = 0; k0[i] = '1; end
    foreach (lv[i]) begin lv[i] = 0; lk[i] = 1; end lck = 0;
    h1 = 0; h0 = '1; cmd_any = 0; msg_any = 0; p_rst = 0; p_trst = 0; pio_x = 0; t_act = $realtime; st = 0;
  endtask
  initial rst_all();
  always @(negedge rst_n) rst_all();

  // Something may happen from here on: no event bit is known 0 any more
  task act; foreach (k0[i]) if (i != 5) k0[i] = 0; t_act = $realtime; endtask
  always @(scl or sda) if (rst_n) begin act(); lk[1] = 0; lk[3] = 0; if (cmd_any) lk[0] = 0; if (msg_any) lk[2] = 0; end
  task set(input int g, input logic [31:0] m); k1[g] |= m; k0[g] &= ~m; endtask
  task clr(input int g, input logic [31:0] m); k1[g] &= ~m; if ((is_quiet() && g != 3) || g == 5) k0[g] |= m; endtask
  // Levels that a test knows from its own stimulus
  task exp_rx(input int n);  lv[1] = n; lk[1] = 1; st = 0; endtask
  task exp_trx(input int n); lv[3] = n; lk[3] = 1; st = 0; endtask

  // Threshold conditions as {known, value}. Two flags and no x: the simulator has two states. A level above the queue
  // depth and a command threshold of 0 are not legal settings (workbook), so they are not judged.
  function automatic logic [1:0] ge(input logic k, input int v, input int l, input int lo, input int hi); return (k && l >= lo && l <= hi) ? {1'b1, v >= l} : 2'b00; endfunction
  function automatic logic [1:0] cond(input int c);
    case (c)
      0: return ge(lk[0], QD - lv[0], thr(3'(s(A_BUF_THR) >> 0)), 1, QD);
      1: return ge(lk[1], lv[1], thr(3'(s(A_BUF_THR) >> 8)), 1, QD);
      2: return ge(lk[2], QD - lv[2], thr(3'(s(A_T_THR) >> 0)), 1, QD);
      3: return ge(lk[3], lv[3], thr(3'(s(A_T_THR) >> 8)), 1, QD);
      default: return ge(lk[4], CD - lv[4], int'(8'(s(A_QUE_THR))), 1, 255);
    endcase
  endfunction
  function automatic logic [3:0] dma_en(); return {s(A_T_CTRL)[9:8], s(A_DMA_CTRL)[1:0]}; endfunction
  function automatic logic [1:0] pio_lvl(input int b);    // {known, value} of level bit b of pio_sts
    if (!s(A_PIO_STS_EN)[b]) return pio_x[b] ? 2'b00 : 2'b10;
    if (pio_x[b] || b == 2 || b == 4) return 2'b00;
    return cond(b == 3 ? 4 : b);
  endfunction
  // A write access that clears the enable of request i: the core applies it before the APB side sees its end
  function automatic logic dma_off(input int i); return sel && wr && ((i < 2 && a == A_DMA_CTRL && !wd[i]) || (i > 1 && a == A_T_CTRL && !wd[6 + i])); endfunction
  // Target threshold bits are set again while the condition holds; a request is held until its acknowledge
  task follow;
    logic [1:0] c;
    for (int i = 0; i < 2; i++) begin c = cond(i == 0 ? 3 : 2); if (c == 2'b11) set(4, 32'h1 << i); else if (!c[1]) k0[4][i] = 0; end
    for (int i = 0; i < 4; i++) begin
      c = cond(i);
      if (!dma_en()[i]) begin if (!h0[i]) h1[i] = 0; end
      else if (c == 2'b11) begin h1[i] = 1; h0[i] = 0; end
      else if (!c[1]) h0[i] = 0;
    end
  endtask

  // ------------------------------------------------------------------ APB side
  map_t mp; logic e_err; logic [31:0] exp_rw;
  always @(posedge pclk) if (rst_n && done) begin
    mp = host_map(a); e_err = (a[1:0] != 0) || (wr && strb != 4'hF);
    `CK(1, "PSLVERR only for an address that is not aligned or a write without all strobes", 1'b1, err == e_err)
    if (!e_err && wr) wr_reg();
    if (!e_err && !wr) rd_reg();
    st = 0; follow();
  end
  task wr_reg;
    logic [31:0] o; o = s(a); if (mp.hit) sh[a[12:2]] = wd & mp.rw;
    // Safety settings: written values until the lock, then unchanged until a reset
    if (a == A_SFTY_CTRL) begin sh[a[12:2]] = lck ? o : (wd & 32'h000F_FF01); lck = lck | (wd[0] && ASIL != 0); end
    if (a == A_SFTY_EN) sh[a[12:2]] = lck ? o : (wd & 32'h1FF);
    if (a inside {A_CMD_PORT, A_DATA_PORT, A_T_TX_PORT, A_T_TX_MSG}) k0[5] &= ~32'h100;
    case (a)
      A_IRQ_INJ:   set(0, wd & ~o & EV_IRQ);
      A_T_IRQ_INJ: set(4, wd & ~o & EV_T);
      A_HCI_FRC:   begin k0[1] &= ~(wd & EV_HCI); set(1, wd & EV_HCI & s(A_HCI_STS_EN)); end
      A_PIO_FRC:   begin k0[2] &= ~(wd & EV_PIO); set(2, wd & EV_PIO & s(A_PIO_STS_EN)); pio_x |= wd[4:0]; end
      A_SC_FRC:    set(3, wd & EV_SC);
      A_IRQ_RAW:   clr(0, wd & EV_IRQ);
      A_SFTY_STS:  clr(5, wd & EV_SF);
      A_HCI_STS:   clr(1, wd & EV_HCI);
      A_PIO_STS:   clr(2, wd & EV_PIO);
      A_SC_INT:    clr(3, wd & EV_SC);
      A_T_IRQ_RAW: clr(4, wd & EV_T);
      A_DATA_PORT: if (!s(A_PIO_CTRL)[0]) lk[0] = 0; else if (lv[0] < QD) lv[0]++;
      A_T_TX_PORT: if (lv[2] < QD) lv[2]++;
      A_CMD_PORT:  begin cmd_any = 1; act(); lk[4] = 0; lk[0] = 0; lk[1] = 0; end
      A_T_TX_MSG:  begin msg_any = 1; act(); lk[2] = 0; end
      A_HC_RST:    begin act(); p_rst |= wd[5:0]; if (wd[0] | wd[3]) lk[0] = 0; if (wd[0] | wd[4]) lk[1] = 0; if (wd[0] | wd[1]) lk[4] = 0; end
      A_T_CTRL:    begin act(); p_trst |= wd[17:16]; if (wd[16]) lk[2] = 0; if (wd[17]) lk[3] = 0; end
      A_BT_CTRL:   begin act(); cmd_any = 1; lk[0] = 0; lk[1] = 0; end
      A_HC_CTRL, A_PIO_CTRL, A_CONFIG, A_T_REQ, A_SC_CTRL, A_T_RST: begin act(); if (cmd_any) begin lk[0] = 0; lk[4] = 0; end end
      default: ;
    endcase
  endtask
  task ev_read(input int g, input logic [31:0] m);
    if ((k1[g] & m) != 0) begin `CK(6, "an event bit stays 1 until software clears it", 1'b1, (rd & k1[g] & m) == (k1[g] & m)) end
    if ((k0[g] & m) != 0) begin `CK(7, "no event bit without an event", 1'b1, (rd & k0[g] & m) == 0) end
    set(g, rd & m);
  endtask
  task sts_read(input int g, input logic [31:0] en, input logic [31:0] m);
    `CK(8, "status is the raw bit AND the enable", 1'b1, (rd & ~en & m) == 0 && (rd & k1[g] & en & m) == (k1[g] & en & m) && (rd & k0[g] & m) == 0)
    set(g, rd & m);
  endtask
  task level(input int q, input int v, input int max); if (lk[q]) begin `CK(16, "queue level", 1'b1, v == lv[q]) end else if (is_quiet() && v < max) begin lv[q] = v; lk[q] = 1; end endtask
  task rd_reg;
    if (!mp.hit) begin `CK(5, "an address without a register reads 0", 1'b1, rd == 0) end
    else begin
      if (mp.rw != 0)   begin `CK(2, "a writable field reads its written value", 1'b1, (rd & mp.rw) == (s(a) & mp.rw)) end
      if (mp.zero != 0) begin `CK(3, "reserved and write-only fields read 0", 1'b1, (rd & mp.zero) == 0) end
      if (mp.cst != 0 && a != A_SFTY_CAP) begin `CK(4, "constant field", 1'b1, (rd & mp.cst) == (mp.rst & mp.cst)) end
    end
    if (a inside {A_RESP_PORT, A_DATA_PORT, A_IBI_PORT, A_T_RX_PORT, A_T_MSG}) k0[5] &= ~32'h400;
    case (a)
      A_SFTY_CAP:  begin `CK(4, "constant field", 1'b1, rd == SF_CAP) end
      A_SFTY_CTRL, A_SFTY_EN: begin `CK(2, "a writable field reads its written value", 1'b1, rd == s(a)) end
      A_SFTY_STS:  begin k0[5] &= ~32'(allow & 11'h2FF); ev_read(5, EV_SF); end
      A_IRQ_RAW:   ev_read(0, EV_IRQ);
      A_HCI_STS:   ev_read(1, EV_HCI);
      A_PIO_STS:   begin ev_read(2, EV_PIO); for (int b = 0; b < 5; b++) if (pio_lvl(b)[1]) begin `CK(17, "level bit of the queue status", 1'b1, rd[b] == pio_lvl(b)[0]) end end
      A_SC_INT:    ev_read(3, EV_SC);
      A_T_IRQ_RAW: ev_read(4, EV_T);
      A_IRQ_STS:   sts_read(0, s(A_IRQ_EN), EV_IRQ);
      A_T_IRQ_STS: sts_read(4, s(A_T_IRQ_EN), EV_T);
      A_DBG_BUF:   begin level(0, QD - int'(rd[7:0]), QD); level(1, int'(rd[15:8]), 255); end
      A_T_LVL:     begin level(2, QD - int'(rd[15:8]), QD); level(3, int'(rd[7:0]), 255); end
      A_DBG_QUE:   if (lk[4]) begin `CK(16, "queue level", 1'b1, int'(rd[7:0]) == CD - lv[4]) end
      A_DATA_PORT: if (!s(A_PIO_CTRL)[0]) lk[1] = 0; else if (lv[1] > 0) lv[1]--;
      A_T_RX_PORT: if (lv[3] > 0) lv[3]--;
      A_HC_RST:    begin
        if ((p_rst[0] | p_rst[3]) && !(rd[0] | rd[3])) begin lv[0] = 0; lk[0] = 1; end
        if ((p_rst[0] | p_rst[4]) && !(rd[0] | rd[4])) begin lv[1] = 0; lk[1] = 1; end
        if ((p_rst[0] | p_rst[1]) && !(rd[0] | rd[1])) begin lv[4] = 0; lk[4] = 1; end
        p_rst &= rd[5:0]; end
      A_T_CTRL:    begin if (p_trst[0] && !rd[16]) begin lv[2] = 0; lk[2] = 1; end if (p_trst[1] && !rd[17]) begin lv[3] = 0; lk[3] = 1; end p_trst &= rd[17:16]; end
      default: ;
    endcase
  endtask

  // ------------------------------------------------------------------ Pins, not during an access (sel) and ST core cycles after it: the core applies
  // a write before the APB side sees its end, and the specification gives no time for this order
  logic [31:0] c1, cx, t1, tx; logic [1:0] pl;
  always_comb begin
    c1 = (k1[0] & s(A_IRQ_EN)) | (k1[1] & s(A_HCI_SIG_EN)) | (k1[2] & s(A_PIO_SIG_EN) & EV_PIO) | (k1[3] & s(A_SC_INT_EN));
    cx = (~k0[0] & s(A_IRQ_EN)) | (~k0[1] & s(A_HCI_SIG_EN)) | (~k0[2] & s(A_PIO_SIG_EN) & EV_PIO) | (~k0[3] & s(A_SC_INT_EN));
    for (int b = 0; b < 5; b++) begin pl = pio_lvl(b); if (s(A_PIO_SIG_EN)[b]) begin c1[31] |= (pl == 2'b11); cx[31] |= (pl != 2'b10); end end
    t1 = k1[4] & s(A_T_IRQ_EN); tx = ~k0[4] & s(A_T_IRQ_EN);
  end
  always @(posedge clk) if (!rst_n) begin p_req = 0; st = 0; end else begin
    if (sel) st = 0; else if (st < ST) st++;
    for (int i = 0; i < 4; i++) begin
      if (p_req[i] && dma_en()[i] && !dma_off(i)) begin `CK(15, "a request is held until its acknowledge", 1'b1, req[i]) end
      if (ack[i] && req[i]) begin h1[i] = 0; h0[i] = 1; st = 0; end
      else if (req[i] && dma_en()[i] && !h0[i]) h1[i] = 1;
      p_req[i] = req[i] & ~ack[i];
    end
    follow();
    if (st == ST) begin
      if (c1 != 0) begin `CK(9, "o_int_hci is 1 while an enabled cause is 1", 1'b1, int_hci) end
      if (cx == 0) begin `CK(10, "o_int_hci is 0 without an enabled cause", 1'b1, !int_hci) end
      if (t1 != 0) begin `CK(11, "o_int_tgt is 1 while an enabled cause is 1", 1'b1, int_tgt) end
      if (tx == 0) begin `CK(12, "o_int_tgt is 0 without an enabled cause", 1'b1, !int_tgt) end
      if (h1 != 0) begin `CK(13, "a DMA request rises when its queue passes the threshold", 1'b1, (req & h1) == h1) end
      if (h0 != 0) begin `CK(14, "no DMA request below the threshold or without its enable", 1'b1, (req & h0) == 0) end
    end
  end
endmodule
