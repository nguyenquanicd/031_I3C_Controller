// Target of another vendor: the free I3C target of NXP (github.com/NXP/i3c-slave-design, commit e82a728, BSD 3-clause text) with 16 byte registers.
// Only this wrapper belongs to the repository. The source of NXP is not part of it: scripts/build.sh takes its folder from NXP_DIR.
// Configuration: SDR, dynamic address by ENTDAA or SETDASA, interrupt with one data byte, basic, limit and version 1.1 command codes.
// First byte of a write: register index; the index counts up. A read starts at the last index and ends after register 15.
module i3c_ext_nxp #(parameter logic [47:0] PID = 48'h0236_0001_2345, parameter logic [7:0] DCR = 8'h5A, parameter logic [6:0] SA = 7'h2A) (
  input logic scl, sda, output logic sda_o, sda_oe);
  logic en = 0, rst_n = 0, clk = 0, ibi_req = 0; logic [7:0] ibi_byte = 0; logic [15:0][7:0] ro = '0, wo; logic [7:0] da; logic [27:24] ev; logic [29:28] act;
  logic done, nacked, q, qe; int n_ibi_ack = 0, n_ibi_nack = 0;
  always #5 clk = ~clk;
  always @(posedge clk) begin n_ibi_ack += int'(done); n_ibi_nack += int'(nacked); end
  // Clock to data time of a real part: 8 ns
  always @(q or qe) begin sda_o <= #8 q; sda_oe <= #8 qe & en; end
  // The flops on SCL have no clock during reset: they need the falling edge of the reset
  task power_on(); en = 0; rst_n = 1; #20; rst_n = 0; ibi_req = 0; #100; rst_n = 1; #50; en = 1; #50; endtask
  // +NXPMON: lines and event state of the target, for the analysis of a failure
  logic mon; initial mon = $test$plusargs("NXPMON");
  always @(scl or sda or qe or q or ibi_req or u_nxp.int_in_STOP or u_nxp.event_pending or u_nxp.force_sda)
    if (mon) $display("NXPMON %0t scl %b sda %b q %b oe %b req %b stop %b pend %b force %b", $time, scl, sda, q, qe, ibi_req, u_nxp.int_in_STOP, u_nxp.event_pending, u_nxp.force_sda);
  // One interrupt request: held until the controller answers
  task req_ibi(input logic [7:0] b, output logic ack, input int us);
    int a, k; a = n_ibi_ack; k = n_ibi_nack; ibi_byte = b; @(posedge clk); ibi_req <= 1;
    for (int i = 0; i < us * 100 && n_ibi_ack == a && n_ibi_nack == k; i++) @(posedge clk);
    ibi_req <= 0; ack = n_ibi_ack != a; @(posedge clk);
  endtask
  i3c_auton_wrap_full #(.REG_RULES(16'd0), .MAX_REG(15), .REG_WRITABLE(16'hFFFF), .REG_READABLE(16'hFFFF), .REG_RUN(16'hFFFE), .REG_MASK({128{1'b1}}), .REG_BLEND(16'h0),
    .REG_REMAP({128{1'b1}}), .REG_RESET(128'h0), .ENA_ID48B(3'd1), .ID_48B(PID), .ID_DCR(DCR), .ENA_SADDR(2'd1), .SADDR_P(SA), .ENA_IBI_MR_HJ(6'b000011),
    .ENA_TIMEC(6'b0), .CLK_SLOW_BITS(7), .CLK_SLOW_MATCH(7'd99), .ENA_CCC_HANDLING(6'b100011), .MAX_RDLEN(16), .MAX_WRLEN(17)) u_nxp (
    .RSTn(rst_n), .CLK(clk), .CLK_SLOW(clk), .slow_gate(), .CLK_SLOW_TC(clk), .tc_slow_gate(), .pin_SCL_in(scl), .pin_SDA_in(sda), .pin_SDA_out(q), .pin_SDA_oena(qe), .pin_SDA_oena_rise(),
    .i2c_spike_ok(), .osync_started(), .o_read(), .osync_done(), .osync_any_touch(), .oraw_reg_touch(), .iraw_touch_OK(16'h0), .wo_regs(wo), .ro_regs(ro),
    .i_ibi_event(1'b0), .i_ibi_req(ibi_req), .i_hj_req(1'b0), .o_ibi_done(done), .o_ibi_nacked(nacked), .i_ibi_byte(ibi_byte), .cf_SlvEna(en), .cf_SlvSA(8'h0), .cf_IdInst(4'h0), .cf_IdRand(1'b0),
    .cf_Partno(32'h0), .cf_IdBcr(8'h0), .cf_IdDcr(8'h0), .cf_IdVid(15'h0), .cf_SlvNack(1'b0), .cf_BAMatch(8'h0), .raw_ActState(act), .raw_EvState(ev), .raw_Request(), .raw_DynAddr(da), .raw_timec_sync(),
    .raw_slvr_reset(), .iraw_rst_slvr_reset(1'b0), .sraw_ActMode(2'b00), .sraw_PendInt(4'h0), .sraw_StatusRes(8'h0), .raw_tb_reg_err(), .raw_fb_reg_err(), .mr_clk_SCL(), .mr_clk_SCL_n(), .mr_idx(),
    .mr_next_idx(), .mr_dir(), .mr_trans_w_done(), .mr_trans_r_done(), .mr_trans_ddrcmd(), .mr_trans_ccc_done(), .mr_wdata(), .mr_rdata(8'h0), .mr_rdata_none(1'b1), .mr_rdata_end(1'b1), .mr_bus_new(), .mr_bus_done(),
    .scan_single_clock(1'b0), .scan_clk(1'b0), .scan_no_rst(1'b0), .scan_no_gates(1'b0));
endmodule
