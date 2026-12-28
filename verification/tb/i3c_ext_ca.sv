// Controller of another vendor: I3C core of CHIPS Alliance (github.com/chipsalliance/i3c-core, commit 9268761, Apache-2.0) as active controller.
// Only this wrapper belongs to the repository. The source of the core and of the Caliptra files it needs is not part of it: scripts/build.sh takes a file list from CA_F.
// Registers are written and read by AXI single transfers. Timing registers are in clocks of 3 ns.
module i3c_ext_ca (input logic scl, sda, output logic scl_o, scl_oe, sda_o, sda_oe, sda_pu);
  logic clk = 0, rst_n = 0, en = 0, qc, qd, coe, doe, pp; int n_axi_err = 0; always #1.5 clk = ~clk;
  logic [11:0] ara = 0, awa = 0; logic arv = 0, awv = 0, wv = 0, arr, awr, wrr, rv, bv; logic [31:0] rdat, wd = 0; logic [1:0] rrsp, brsp; logic [31:0] ids[4] = '{default: 0};
  // Clock to output of a pad: 5 ns. Open drain: only the low level is driven and the pull-up is on.
  always @(qc or en) begin scl_o <= #5 qc; scl_oe <= #5 en; end
  always @(qd or pp or en) begin sda_o <= #5 qd; sda_oe <= #5 en & (pp | ~qd); sda_pu <= #5 en & ~pp; end
  task hwr(input logic [11:0] a, input logic [31:0] d);
    @(posedge clk); awa <= a; wd <= d; awv <= 1; wv <= 1;
    fork begin do @(posedge clk); while (!awr); awv <= 0; end begin do @(posedge clk); while (!wrr); wv <= 0; end join
    while (!bv) @(posedge clk); if (brsp != 0) n_axi_err++; @(posedge clk);
  endtask
  task hrd(input logic [11:0] a, output logic [31:0] d);
    @(posedge clk); ara <= a; arv <= 1; do @(posedge clk); while (!arr); arv <= 0; while (!rv) @(posedge clk); d = rdat; if (rrsp != 0) n_axi_err++; @(posedge clk);
  endtask
  // T_DS_OD (0x378) must be longer than the way through the pads and the input synchronizers of the core:
  // with 3 clocks it compares SDA before it sees its own SCL fall and takes this for a lost arbitration.
  task power_on();
    int t[25] = '{2, 2, 3, 40, 3, 14, 14, 70, 240, 14, 70, 440, 14, 200, 14, 14, 200, 14, 200, 10, 14, 440, 340, 66700, 0};
    en = 0; rst_n = 1; #20; rst_n = 0; #100; rst_n = 1; #100; foreach (t[i]) if (i < 24) hwr(12'h32C + 12'(4 * i), t[i]);
    hwr(12'h094, 32'h0); hwr(12'h0A4, 32'h3F);   // the status bits of 0x0A0 follow only when they are enabled here
    hwr(12'h184, 32'h4000_0000); hwr(12'h0B0, 32'h3); hwr(12'h004, 32'h8000_0001); en = 1; #20;
  endtask
  task cmd(input logic [31:0] d0, input logic [31:0] d1); hwr(12'h080, d0); hwr(12'h080, d1); endtask
  // Response word; all ones when none comes
  task resp(output logic [31:0] v, input int us);
    logic [31:0] s; v = '1; for (int i = 0; i < us * 5; i++) begin hrd(12'h0A0, s); if (s[4]) begin hrd(12'h084, v); return; end #200; end
  endtask
  i3c_wrapper #(.ControllerEn(1'b1), .TargetEn(1'b0)) u_ca (.clk_i(clk), .rst_ni(rst_n),
    .araddr_i(ara), .arburst_i(2'b01), .arsize_i(3'd2), .arlen_i(8'd0), .aruser_i(32'd0), .arid_i(8'd0), .arlock_i(1'b0), .arvalid_i(arv), .arready_o(arr),
    .rdata_o(rdat), .rresp_o(rrsp), .rid_o(), .ruser_o(), .rlast_o(), .rvalid_o(rv), .rready_i(1'b1),
    .awaddr_i(awa), .awburst_i(2'b01), .awsize_i(3'd2), .awlen_i(8'd0), .awuser_i(32'd0), .awid_i(8'd0), .awlock_i(1'b0), .awvalid_i(awv), .awready_o(awr),
    .wdata_i(wd), .wstrb_i(4'hF), .wuser_i(32'd0), .wlast_i(1'b1), .wvalid_i(wv), .wready_o(wrr), .bresp_o(brsp), .bid_o(), .buser_o(), .bvalid_o(bv), .bready_i(1'b1),
    .disable_id_filtering_i(1'b1), .priv_ids_i(ids), .scl_i(scl), .sda_i(sda), .scl_o(qc), .sda_o(qd), .scl_oe(coe), .sda_oe(doe), .sel_od_pp_o(pp),
    .recovery_payload_available_o(), .recovery_image_activated_o(), .peripheral_reset_o(), .peripheral_reset_done_i(1'b1), .escalated_reset_o(), .irq_o());
endmodule
