// Integration testbench of m_i3c_top: device A and device B on one bus, one I2C target model, one bus monitor.
// Independent I3C models on the same bus: rc (controller), rt0 and rt1 (targets). They drive nothing while their en is 0.
// Run: sim.exe +TEST=<number> [+SEED=<n> +verilator+seed+<n>] [+MON]; all expected values come from the specification.
// Build options: +define+ASIL=<0|1|2> sets PARA_ASIL_TARGET of both devices, +define+MEM=1 the RAM storage of the queues.
`timescale 1ns/1ps
`ifndef ASIL
`define ASIL 0
`endif
`ifndef MEM
`define MEM 0
`endif
module tb_i3c_top;
  localparam int ASIL = `ASIL;
`include "i3c_regs.svh"
`include "i3c_host_map.svh"
  real t_core = 1.667, t_apb = 5.0, t_corb = 1.667;
  logic clk_a = 0, clk_b = 0, pclk = 0, rst_n = 0, clkb_on = 1;
  always #(t_core/2) clk_a = ~clk_a;
  always #(t_corb/2) if (clkb_on) clk_b = ~clk_b;
  always #(t_apb/2)  pclk  = ~pclk;

  // Lines
  logic scl, sda, scl_k = 1, sda_k = 1, ext_pu = 0;
  logic [1:0] p_scl, p_scl_oe, p_scl_pu, p_scl_hk, p_sda, p_sda_oe, p_sda_pu, p_sda_hk, flt;
  logic [1:0] l_scl, l_scl_oe, l_sda, l_sda_oe, in_scl, in_sda, int_hci, int_tgt, rst_per, rst_chip;
  logic [1:0][1:0] drv;
  logic dv_sda_low, dv_scl_low, tb_sda_low = 0, tb_scl_low = 0, tb_flip = 0, tb_sda_high = 0;   // tb_sda_high: push-pull high of the bench target (T24)
  int   n_fight = 0, n_float = 0; logic lines_on = 0;
  function automatic logic line(input logic [1:0] oe, input logic [1:0] v, input logic low, input logic pu, input logic k);
    if (low || (oe[0] && !v[0]) || (oe[1] && !v[1])) return 1'b0;
    if (|oe || pu) return 1'b1;
    return k;   // keeper or nothing: the level stays
  endfunction
  // Independent I3C models: enabled low, enabled high and pull-up of each line
  logic rc_scl_o, rc_scl_oe, rc_sda_o, rc_sda_oe, rc_scl_pu, rc_sda_pu; logic [1:0] rt_scl_o, rt_scl_oe, rt_sda_o, rt_sda_oe, rt_scl_pu, rt_sda_pu;
  logic nx_sda_o, nx_sda_oe, ca_scl_o, ca_scl_oe, ca_sda_o, ca_sda_oe, ca_sda_pu;   // target (T40) and controller (T41) of other vendors
  wire m_scl_low  = (rc_scl_oe & ~rc_scl_o) | (|(rt_scl_oe & ~rt_scl_o)) | (ca_scl_oe & ~ca_scl_o), m_sda_low  = (rc_sda_oe & ~rc_sda_o) | (|(rt_sda_oe & ~rt_sda_o)) | (nx_sda_oe & ~nx_sda_o) | (ca_sda_oe & ~ca_sda_o);
  wire m_scl_high = (rc_scl_oe & rc_scl_o)  | (|(rt_scl_oe & rt_scl_o)) | (ca_scl_oe & ca_scl_o),  m_sda_high = (rc_sda_oe & rc_sda_o)  | (|(rt_sda_oe & rt_sda_o)) | (nx_sda_oe & nx_sda_o) | (ca_sda_oe & ca_sda_o);
  wire m_scl_pu = rc_scl_pu | (|rt_scl_pu), m_sda_pu = rc_sda_pu | (|rt_sda_pu) | ca_sda_pu;
  // Resistor pull-up: 50 ns to 0.3 VDD on 50 pF (specification PAD-07); a falling enable acts at once
  logic scl_up, sda_up; int u_scl = 0, u_sda = 0; localparam int PU_NS = 50; logic ns1 = 0; always #0.5 ns1 = ~ns1;
  wire scl_z = ~((l_scl_oe[0] & ~l_scl[0]) | (l_scl_oe[1] & ~l_scl[1]) | dv_scl_low | tb_scl_low | m_scl_low) & ((|p_scl_pu) | ext_pu | m_scl_pu);
  wire sda_z = ~((l_sda_oe[0] & ~l_sda[0]) | (l_sda_oe[1] & ~l_sda[1]) | dv_sda_low | tb_sda_low | m_sda_low) & ((|p_sda_pu) | ext_pu | m_sda_pu);
  always @(posedge ns1) begin
    u_scl <= scl_z ? (u_scl < PU_NS ? u_scl + 1 : u_scl) : 0; u_sda <= sda_z ? (u_sda < PU_NS ? u_sda + 1 : u_sda) : 0;
  end
  assign scl_up = scl_z && u_scl == PU_NS; assign sda_up = sda_z && u_sda == PU_NS;
  logic stk_scl = 0, stk_sda = 0;   // line stuck at 1 (T37)
  assign scl = stk_scl | line(l_scl_oe, l_scl, dv_scl_low | tb_scl_low | m_scl_low, scl_up | m_scl_high, scl_k);
  assign sda = stk_sda | line(l_sda_oe, l_sda, dv_sda_low | tb_sda_low | m_sda_low, sda_up | tb_sda_high | m_sda_high, sda_k) ^ tb_flip;   // tb_flip: one disturbed bit (T19)
  always @(scl) scl_k <= scl;
  always @(sda) sda_k <= sda;
  // Contention: two enabled drivers with different levels; float: no driver, no pull-up, no keeper
  function automatic logic fight(input logic [1:0] oe, input logic [1:0] v, input logic low, input logic high);
    return (&oe && (v[0] != v[1])) || (low && (high || (oe[0] && v[0]) || (oe[1] && v[1]))) || (high && ((oe[0] && !v[0]) || (oe[1] && !v[1])));
  endfunction
  int c_fight = 0, c_float = 0;
  always @(posedge clk_a) if (lines_on && rst_n) begin
    if (fight(l_scl_oe,l_scl,dv_scl_low|tb_scl_low|m_scl_low,m_scl_high) || fight(l_sda_oe,l_sda,dv_sda_low|tb_sda_low|m_sda_low,m_sda_high)) begin
      c_fight <= c_fight + 1; if (c_fight == 0) begin n_fight++; if (n_fight < 6) $display("  CONTENTION @%0t scl %b/%b sda %b/%b", $realtime, l_scl_oe,l_scl,l_sda_oe,l_sda); end
    end else c_fight <= 0;
    if ((!(|l_scl_oe) && !(|p_scl_pu) && !(|p_scl_hk) && !ext_pu && !dv_scl_low && !tb_scl_low && !m_scl_low && !m_scl_high && !m_scl_pu) ||
        (!(|l_sda_oe) && !(|p_sda_pu) && !(|p_sda_hk) && !ext_pu && !dv_sda_low && !tb_sda_low && !tb_sda_high && !m_sda_low && !m_sda_high && !m_sda_pu)) begin
      c_float <= c_float + 1; if (c_float == 2) begin n_float++; if (n_float < 6) $display("  FLOAT @%0t", $realtime); end
    end else c_float <= 0;
  end

  // Devices
  logic [1:0] dma_tx_req, dma_rx_req, dma_ttx_req, dma_trx_req; logic [1:0] dma_tx_ack = 0, dma_rx_ack = 0, dma_ttx_ack = 0, dma_trx_ack = 0;
  for (genvar g = 0; g < 2; g++) begin : d
    logic psel, penable, pwrite, pready, pslverr; logic [15:0] paddr; logic [31:0] pwdata, prdata; logic [3:0] pstrb; logic [2:0] pprot;
    i3c_apb_bfm apb (.clk(pclk), .*);
    logic [6:0] adr_code, dat_code, rd_code; logic [1:0] alarm; logic dif_lck, dif_tlk, rel;
    // Independent host side of the safety interface: codes, alarm, error events. The three taps below are the compared values of the lockstep and the release of the lines.
    i3c_sfty_chk #(.ASIL(ASIL)) sf (.pclk, .clk(g == 0 ? clk_a : clk_b), .rst_n, .psel, .penable, .pready, .pwrite, .pslverr, .paddr, .pwdata, .prdata, .pstrb, .pprot, .adr_code, .dat_code, .rd_code, .alarm,
      .evt(dut.u_sfty_mon.o_we_sts), .dif_lck, .dif_tlk, .oe({p_scl_oe[g], p_sda_oe[g]}), .rel);
    if (ASIL != 0) begin assign dif_lck = dut.u_sfty_dcls.gen_dcls.reg_run[3] & (|dut.u_sfty_dcls.gen_dcls.w_dif_lck); end else begin assign dif_lck = 0; end
    if (ASIL == 2) begin assign dif_tlk = dut.u_sfty_dcls.gen_dcls.reg_run[3] & (|dut.u_sfty_dcls.gen_dcls.gen_tgt.w_dif_tlk); end else begin assign dif_tlk = 0; end
    logic [2:0] rel_q = 0; always @(posedge clk_a) rel_q <= {rel_q[1:0], dut.u_sfty_mon.o_sfty_release & rst_n}; assign rel = &rel_q & dut.u_sfty_mon.o_sfty_release & rst_n;
    m_i3c_top #(.PARA_ASIL_TARGET(ASIL), .PARA_MEM_TYPE(`MEM)) dut (
      .i_apb_addr_code(adr_code), .i_apb_wdata_code(dat_code), .o_apb_rdata_code(rd_code), .o_sfty_alarm(alarm),
      .i_clk_core(g == 0 ? clk_a : clk_b), .i_rst_n_core(rst_n), .i_clk_apb(pclk), .i_rst_n_apb(rst_n),
      .i_apb_psel(psel), .i_apb_penable(penable), .i_apb_pwrite(pwrite), .i_apb_paddr(paddr), .i_apb_pwdata(pwdata), .i_apb_pstrb(pstrb), .i_apb_pprot(pprot),
      .o_apb_pready(pready), .o_apb_prdata(prdata), .o_apb_pslverr(pslverr), .o_int_hci(int_hci[g]), .o_int_tgt(int_tgt[g]),
      .o_dma_tx_req(dma_tx_req[g]), .i_dma_tx_ack(dma_tx_ack[g]), .o_dma_rx_req(dma_rx_req[g]), .i_dma_rx_ack(dma_rx_ack[g]),
      .o_dma_tgt_tx_req(dma_ttx_req[g]), .i_dma_tgt_tx_ack(dma_ttx_ack[g]), .o_dma_tgt_rx_req(dma_trx_req[g]), .i_dma_tgt_rx_ack(dma_trx_ack[g]),
      .o_ctrl_rst_per_req(rst_per[g]), .o_ctrl_rst_chip_req(rst_chip[g]),
      .i_pad_scl(in_scl[g]), .o_pad_scl(p_scl[g]), .o_pad_scl_oe(p_scl_oe[g]), .o_pad_scl_pu_en(p_scl_pu[g]), .o_pad_scl_hk_en(p_scl_hk[g]),
      .i_pad_sda(in_sda[g]), .o_pad_sda(p_sda[g]), .o_pad_sda_oe(p_sda_oe[g]), .o_pad_sda_pu_en(p_sda_pu[g]), .o_pad_sda_hk_en(p_sda_hk[g]),
      .o_pad_drv_sel(drv[g]), .o_pad_flt_dis(flt[g]), .i_dft_scan_mode(1'b0), .i_dft_scan_en(1'b0), .i_dft_scan_clk(1'b0), .i_dft_scan_rst_n(1'b1));
    i3c_pad_model pscl (.i_out(p_scl[g]), .i_oe(p_scl_oe[g]), .i_line(scl), .i_flt_dis(flt[g]), .o_out(l_scl[g]), .o_oe(l_scl_oe[g]), .o_in(in_scl[g]));
    i3c_pad_model psda (.i_out(p_sda[g]), .i_oe(p_sda_oe[g]), .i_line(sda), .i_flt_dis(flt[g]), .o_out(l_sda[g]), .o_oe(l_sda_oe[g]), .o_in(in_sda[g]));
    i3c_apb_chk #(.PRE("APB")) ca (.clk(pclk), .rst_n, .core_on(g == 0 || clkb_on), .psel, .penable, .pwrite, .pready, .pslverr, .paddr, .pwdata, .prdata, .pstrb, .pprot);
    i3c_x_chk cx (.pclk, .clk(clk_a), .clk_core(g == 0 ? clk_a : clk_b), .rd_en(dut.u_csr.w_rd_en | dut.u_csr.w_wr_en), .ra(16'(dut.u_csr.reg_addr)), .rst_n, .done(psel & penable & pready), .wr(pwrite), .a(paddr), .rdata(prdata),
      .clk_tgt(dut.u_pad.o_clk_scl), .gate_wait(dut.u_pad.gen_tgt.u_dont_touch_oe_wait.A), .gate_one_n(dut.u_pad.gen_tgt.u_dont_touch_oe_wait.C),
      .req({dma_trx_req[g], dma_ttx_req[g], dma_rx_req[g], dma_tx_req[g]}), .ack({dma_trx_ack[g], dma_ttx_ack[g], dma_rx_ack[g], dma_tx_ack[g]}),
      .int_hci(int_hci[g]), .int_tgt(int_tgt[g]), .oe({p_scl_oe[g], p_sda_oe[g]}), .busy(1'b0), .sda, .scl);
    // Independent model of the host side: registers, interrupts, DMA requests, queue levels
    i3c_ref_host #(.ASIL(ASIL)) hm (.allow(sf.allow), .pclk, .clk(g == 0 ? clk_a : clk_b), .rst_n, .sel(psel), .done(psel & penable & pready), .wr(pwrite), .err(pslverr), .a(paddr), .wd(pwdata), .rd(prdata), .strb(pstrb),
      .req({dma_trx_req[g], dma_ttx_req[g], dma_rx_req[g], dma_tx_req[g]}), .ack({dma_trx_ack[g], dma_ttx_ack[g], dma_rx_ack[g], dma_tx_ack[g]}), .int_hci(int_hci[g]), .int_tgt(int_tgt[g]), .scl, .sda);
    i3c_fcov fc (.pclk, .rst_n, .done(psel & penable & pready), .wr(pwrite), .a(paddr), .wd(pwdata), .rd(prdata));
  end
  // Bus checkers: ext_pu marks a pure I2C bus, mixed_bus an I3C bus with I2C devices; chk_off stops them where a test breaks the protocol
  logic mixed_bus = 0, fmp = 0, chk_off = 0, ho = 0;
  i3c_bus_chk #(.PRE("I3C")) cb (.clk(clk_a), .en(lines_on & rst_n & ~chk_off), .i3c(~ext_pu), .mixed(mixed_bus), .scl, .sda, .scl_o(p_scl), .scl_oe(p_scl_oe), .scl_pu(p_scl_pu), .scl_hk(p_scl_hk),
    .sda_o(p_sda), .sda_oe(p_sda_oe), .sda_pu(p_sda_pu), .sda_hk(p_sda_hk), .flt, .drv, .hdr(mon.hdr), .ho(ho));
  i3c_i2c_chk #(.PRE("I2C")) ci (.clk(clk_a), .en(lines_on & rst_n & ~chk_off & ext_pu), .fmp, .scl, .sda, .dev_low(dv_scl_low), .scl_o(p_scl), .scl_oe(p_scl_oe), .scl_pu(p_scl_pu), .scl_hk(p_scl_hk),
    .sda_o(p_sda), .sda_oe(p_sda_oe), .sda_pu(p_sda_pu), .sda_hk(p_sda_hk), .drv);
  // The I2C device has no 50 ns filter, so fast HDR data can look like its address: it sees an idle bus while an independent I3C model is on
`ifdef I3C_NXP
  i3c_ext_nxp nx (.scl, .sda, .sda_o(nx_sda_o), .sda_oe(nx_sda_oe)); wire nx_en = nx.en;
`else
  assign nx_sda_o = 1; assign nx_sda_oe = 0; wire nx_en = 0;
`endif
`ifdef I3C_CA
  i3c_ext_ca ca (.scl, .sda, .scl_o(ca_scl_o), .scl_oe(ca_scl_oe), .sda_o(ca_sda_o), .sda_oe(ca_sda_oe), .sda_pu(ca_sda_pu)); wire ca_en = ca.en;
`else
  assign {ca_scl_o, ca_sda_o} = 2'b11; assign {ca_scl_oe, ca_sda_oe, ca_sda_pu} = 3'b000; wire ca_en = 0;
`endif
  wire dev_off = rc.en | rt0.en | rt1.en | nx_en | ca_en;
  i3c_i2c_dev dev (.scl(scl | dev_off), .sda(sda | dev_off), .sda_low(dv_sda_low), .scl_low(dv_scl_low));
  i3c_bus_mon mon (.scl, .sda, .en(lines_on));
  i3c_ref_ctrl rc (.scl, .sda, .scl_o(rc_scl_o), .scl_oe(rc_scl_oe), .sda_o(rc_sda_o), .sda_oe(rc_sda_oe), .scl_pu(rc_scl_pu), .sda_pu(rc_sda_pu));
  i3c_ref_tgt #(.NAME("T0")) rt0 (.scl, .sda, .scl_o(rt_scl_o[0]), .scl_oe(rt_scl_oe[0]), .sda_o(rt_sda_o[0]), .sda_oe(rt_sda_oe[0]), .scl_pu(rt_scl_pu[0]), .sda_pu(rt_sda_pu[0]));
  i3c_ref_tgt #(.NAME("T1")) rt1 (.scl, .sda, .scl_o(rt_scl_o[1]), .scl_oe(rt_scl_oe[1]), .sda_o(rt_sda_o[1]), .sda_oe(rt_sda_oe[1]), .scl_pu(rt_scl_pu[1]), .sda_pu(rt_sda_pu[1]));

  // Optional line trace: +LINES prints every change of the bus and of the pad controls
`ifdef I3C_WAVE
  i3c_wave wv ();
`endif
  int mut = 0; initial void'($value$plusargs("MUT=%d", mut));   // fault select of scripts/negative.py; no effect on the delivered RTL
  logic lines_dbg; initial lines_dbg = $test$plusargs("LINES");
  always @(scl or sda or l_scl_oe or l_sda_oe or p_sda_pu or flt) if (lines_dbg)
    $display("  L %0t scl %b sda %b | scl oe/v %b/%b sda oe/v %b/%b pu %b hk %b flt %b in %b/%b", $realtime, scl, sda, l_scl_oe, l_scl, l_sda_oe, l_sda, p_sda_pu, p_sda_hk, flt, in_scl, in_sda);

  // Checks and access tasks
  int n_ok = 0, n_bad = 0; string tname = "none"; int seed = 1;
  task automatic chk(input string id, input logic c, input string msg = "");
    if (c) n_ok++; else n_bad++;
    $display("%s %s %s @%0t %s", c ? "PASS" : "FAIL", tname, id, $realtime, msg);
  endtask
  task automatic eq(input string id, input logic [31:0] got, input logic [31:0] exp); chk(id, got === exp, $sformatf("got %h expected %h", got, exp)); endtask
  task automatic wr(input int n, input logic [15:0] a, input logic [31:0] v); if (n == 0) d[0].apb.wr(a, v); else d[1].apb.wr(a, v); endtask
  task automatic rd(input int n, input logic [15:0] a, output logic [31:0] v); if (n == 0) d[0].apb.rd(a, v); else d[1].apb.rd(a, v); endtask
  // Poll until (value & mask) == exp, bounded in microseconds
  task automatic poll(input int n, input logic [15:0] a, input logic [31:0] m, input logic [31:0] e, input int us, output logic ok);
    logic [31:0] v; realtime t0; t0 = $realtime; ok = 0;
    while (!ok && ($realtime - t0) < us * 1000.0) begin rd(n, a, v); ok = ((v & m) == e); if (!ok) #50; end
    if (!ok) $display("  TIMEOUT dev %0d addr %h last %h", n, a, v);
  endtask
  // HCI command builders (TCRI field positions of specification 11)
  function automatic logic [31:0] c_reg(input int tid, input logic cp, input logic [7:0] ccc, input int idx, input int mode, input logic rnw, input logic toc);
    return {toc, 1'b1, rnw, 3'(mode), 5'b0, 5'(idx), cp, ccc, 4'(tid), 3'd0}; endfunction
  function automatic logic [31:0] c_imm(input int tid, input logic cp, input logic [7:0] ccc, input int idx, input int mode, input int dtt, input logic toc);
    return {toc, 1'b1, 1'b0, 3'(mode), 3'(dtt), 2'b0, 5'(idx), cp, ccc, 4'(tid), 3'd1}; endfunction
  function automatic logic [31:0] c_daa(input int tid, input logic [7:0] ccc, input int idx, input int cnt, input logic toc);
    return {toc, 1'b1, 4'(cnt), 5'b0, 5'(idx), 1'b0, ccc, 4'(tid), 3'd2}; endfunction
  task automatic cmd(input int n, input logic [31:0] d0, input logic [31:0] d1); wr(n, A_CMD_PORT, d0); wr(n, A_CMD_PORT, d1); endtask
  task automatic resp(input int n, input string id, input int tid, input int err, input int len, input int us = 500);
    logic ok; logic [31:0] r;
    poll(n, A_PIO_STS, 32'h10, 32'h10, us, ok); rd(n, A_RESP_PORT, r);
    chk(id, ok && (r[27:24] == 4'(tid)) && (r[31:28] == 4'(err)) && (len < 0 || r[15:0] == 16'(len)), $sformatf("resp %h exp err %0h tid %0h len %0d", r, err, tid, len));
  endtask
  // Compare the bus with the expected tokens; prefix = 1 compares only the start of the traffic
  task tk(input string id, input int exp[$], input logic prefix = 0);
    logic same; string s; s = "";
    same = prefix ? (mon.q.size() >= exp.size()) : (mon.q.size() == exp.size());
    foreach (exp[i]) if (same && mon.q[i] != exp[i]) same = 0;
    if (!same) foreach (mon.q[i]) s = {s, (mon.q[i] >= 'h1000) ? (mon.q[i] >= 'h2000 ? " P" : " S") : $sformatf(" %02h.%0d", mon.q[i] >> 1, mon.q[i] & 1)};
    chk(id, same, same ? "" : {"bus:", s}); mon.q.delete();
  endtask
  localparam int S = 'h1000, P = 'h2000;
  function automatic int hd(input logic [7:0] b, input logic nack); return int'({b, nack}); endfunction
  function automatic int dw(input logic [7:0] b); return int'({b, ~^b}); endfunction   // write data with odd parity
  function automatic int rw(input logic [7:0] b, input logic more); return int'({b, more}); endfunction
  function automatic logic [31:0] dat(input logic [6:0] da, input logic [6:0] sa, input logic [2:0] rej_pl, input logic i2c);
    return {i2c, 7'h0, ~^da, da, 1'b0, rej_pl, 5'h0, sa}; endfunction

  task reset_all; lines_on = 0; rst_n = 1; #1; rst_n = 0; #100; rst_n = 1; #200; mon.q.delete(); sfty_init(); endtask
  // Every mechanism that is built in raises the alarm in all tests, except those of sf_off; the bench then expects no alarm at all
  localparam logic [8:0] SF_ALL = ASIL == 2 ? 9'h0FF : ASIL == 1 ? 9'h0EF : 9'h0; logic [8:0] sf_off = 0;
  task sfty_init; if (ASIL != 0) begin wr(0, A_SFTY_EN, 32'(SF_ALL & ~sf_off)); wr(1, A_SFTY_EN, 32'(SF_ALL & ~sf_off)); end endtask
  task automatic sf_allow(input logic [10:0] m, input logic al = 0); d[0].sf.permit(m, al); d[1].sf.permit(m, al); endtask
  // Sections 11.2.1 and 11.2.4: controller on an I3C bus
  task ctrl_on(input int n, input int bus_type = 1, input logic [6:0] own = 7'h08);
    logic ok;
    wr(n, A_CONFIG, {26'h0, 2'(bus_type), 4'h2}); wr(n, A_PIO_STS_EN, 32'h23F); wr(n, A_HCI_STS_EN, 32'h3C00);
    wr(n, A_HC_ADDR, {1'b1, 8'h0, own, 16'h0}); wr(n, A_HC_CTRL, 32'h8000_0000); wr(n, A_PIO_CTRL, 32'h3);
    poll(n, A_HC_STATE, 32'h4, 32'h4, 100, ok); lines_on = 1; chk("INIT controller owns the bus", ok);
  endtask
  task tgt_id(input int n, input logic [6:0] sa0, input logic [31:0] ctrl, input logic both = 0);
    wr(n, A_CONFIG, 32'h12); if (n == 1 && t_corb > 1.7) wr(1, A_TM_TICK, int'(1000.0 / t_corb));   // step IN04: 1 us tick for another core clock
    wr(n, A_T_ADDR, {23'h0, 1'b1, 1'b1, sa0}); wr(n, A_T_CHAR, 32'h0000_2611); wr(n, A_T_PIDH, 32'h0000_04B2); wr(n, A_T_PIDL, 32'h1234_5678);
    if (both) begin wr(n, A_T_ADDR+4, {23'h0, 1'b1, 1'b1, 7'(sa0+1)}); wr(n, A_T_CHAR+4, 32'h0000_2622); wr(n, A_T_PIDH+4, 32'h0000_04B2); wr(n, A_T_PIDL+4, 32'h1235_5678); end
    wr(n, A_T_CTRL, ctrl);
  endtask
`include "i3c_sfty_inj.svh"
`include "tests.svh"
  // Hits and failures of every assertion: one line per assertion for regress.py, one check for this run
  int a_bad = 0;
  task a_line(input string p, input int id, input int h, input int b); $display("ASSERTION %s%0d hits %0d fails %0d", p, id, h, b); a_bad += b; endtask
  task chk_report;
    for (int i = 1; i < 23; i++) a_line("APB", i, d[0].ca.hit[i] + d[1].ca.hit[i], d[0].ca.bad[i] + d[1].ca.bad[i]);
    for (int i = 1; i < 25; i++) a_line("I3C", i, cb.hit[i], cb.bad[i]);
    for (int i = 1; i < 22; i++) a_line("I2C", i, ci.hit[i], ci.bad[i]);
    for (int i = 1; i < 9; i++)  a_line("X", i, d[0].cx.hit[i] + d[1].cx.hit[i], d[0].cx.bad[i] + d[1].cx.bad[i]);
    for (int i = 1; i < 9; i++)  if (!(i == 5 && ASIL != 0) && !(ASIL == 0 && i inside {1, 6, 7, 8}) && !(i == 7 && ASIL == 1)) a_line("S", i, d[0].sf.hit[i] + d[1].sf.hit[i], d[0].sf.bad[i] + d[1].sf.bad[i]);
    for (int i = 1; i < 18; i++) a_line("H", i, d[0].hm.hit[i] + d[1].hm.hit[i], d[0].hm.bad[i] + d[1].hm.bad[i]);
    d[0].fc.report(); d[1].fc.report(); chk("ASSERTIONS no failure", a_bad == 0, $sformatf("%0d", a_bad));
  endtask
  initial begin
    int t; $display("SIM-BUILD: PARA_ASIL_TARGET=%0d PARA_MEM_TYPE=%0d", ASIL, `MEM);
    if (!$value$plusargs("TEST=%d", t)) t = 1;
    if (!$value$plusargs("SEED=%d", seed)) seed = 1;
    void'($urandom(seed));   // this sets only the generator of the simulator thread; the values of the tests need +verilator+seed+<n>, see scripts/regress.py
    if ($test$plusargs("VCD")) begin $dumpfile("wave.vcd"); $dumpvars(0, tb_i3c_top); end
    if ($test$plusargs("WAVE")) begin $dumpfile("wave.vcd"); $dumpvars(0, tb_i3c_top); end
`ifdef VLSIT_SYNTHESIS
    $display("SIM-BRANCH: synthesis");
`else
    $display("SIM-BRANCH: metastable seed=%0d", seed);
`endif
    run_test(t);
    chk("PAD no contention (REQ-IF-003)", n_fight == 0, $sformatf("%0d", n_fight));
    chk("PAD no floating line (REQ-IF-005)", n_float == 0, $sformatf("%0d", n_float));
    chk_report();
    $display("RESULT %s test=%0d checks ok=%0d bad=%0d", n_bad == 0 ? "PASS" : "FAIL", t, n_ok, n_bad);
    $finish;
  end
  initial begin #6ms; $display("FAIL %s watchdog: an expected event did not come", tname); $display("RESULT FAIL test watchdog"); $finish; end
endmodule
