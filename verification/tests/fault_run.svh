// Workload of the fault injection campaign (TEST-026, TEST-027), started by scripts/fault_campaign.py with +TEST=90 +FID=<n> +FTIME=<ns>.
// Traffic of both roles: assignment, private transfers, command codes, interrupt, HDR-DDR, HDR-BT. The run ends early after the first alarm.
// Result line: FAULT <id> alarm <0/1> evt <bits> dt <ns> ind <0/1, 2 = wrong code of a read data word, seen by the host> bad <failed checks> crc <hash of all outputs of both devices>
int fid = 0; logic flt_on = 0; realtime t_flt = 0; logic f_ind = 0; logic [31:0] f_crc = 32'hFFFFFFFF; logic f_base = 0;
`include "fault_list.svh"
initial begin real ft; void'($value$plusargs("FID=%d", fid)); if (!$value$plusargs("FTIME=%f", ft)) ft = 0; if (fid != 0) begin #(ft); @(posedge clk_a); #0.3; t_flt = $realtime; flt_on = 1; if (flt_seu(fid)) begin @(posedge clk_a); #0.3 flt_on = 0; end end end
function automatic logic [31:0] f_mix(input logic [31:0] c, input logic [31:0] d); return {c[26:0], c[31:27]} ^ d ^ (c * 32'h9E3779B1); endfunction
wire logic [31:0] f_out = {p_scl & p_scl_oe, p_scl_oe, p_sda & p_sda_oe, p_sda_oe, p_scl_pu, p_sda_pu, p_scl_hk, p_sda_hk, int_hci, int_tgt, rst_per, rst_chip, dma_tx_req, dma_rx_req, dma_ttx_req, dma_trx_req};
always @(posedge clk_a) if (rst_n) f_crc = f_mix(f_crc, f_out);
for (genvar g = 0; g < 2; g++) begin : fi
  always @(posedge pclk) if (rst_n && d[g].psel && d[g].penable && d[g].pready) begin
    if (d[g].pslverr) f_ind = 1; if (!d[g].pwrite) begin f_crc = f_mix(f_crc, d[g].prdata);
      if ((d[g].paddr == A_RESP_PORT && d[g].prdata[31:28] != 0) || (d[g].paddr == A_T_MSG && d[g].prdata[31] && d[g].prdata[30:28] != 0) || (d[g].paddr == A_BT_STS && d[g].prdata[27:24] != 0)) f_ind = 1; end end
end
task f_report; logic [10:0] e; realtime t; e = (d[0].sf.seen | d[1].sf.seen) & 11'h2FF; t = 1.0e9; for (int i = 0; i < 8; i++) begin if (d[0].sf.n_evt[i] != 0 && d[0].sf.t_evt[i] < t) t = d[0].sf.t_evt[i]; if (d[1].sf.n_evt[i] != 0 && d[1].sf.t_evt[i] < t) t = d[1].sf.t_evt[i]; end
  $display("FAULT %0d alarm %0d evt %b dt %0.0f ind %0d bad %0d crc %h end %0.0f", fid, d[0].sf.n_al + d[1].sf.n_al != 0, e, t < 1.0e9 ? t - t_flt : -1.0, d[0].sf.bad[1] + d[1].sf.bad[1] != 0 ? 2 : int'(f_ind), n_bad, f_crc, $realtime); $finish; endtask
always @(posedge clk_a) if (fid != 0 && (d[0].sf.n_al != 0 || d[1].sf.n_al != 0)) begin #2us; f_report(); end
initial if (fid != 0 || $test$plusargs("FID")) begin #400us; f_report(); end
// Bounded read of a response: no long wait for a transfer that a fault has stopped
task f_resp(input int tid, input int len); logic ok; logic [31:0] v; poll(0, A_PIO_STS, 32'h10, 32'h10, 30, ok); rd(0, A_RESP_PORT, v); chk("F response", ok && v[31:28] == 0 && v[27:24] == 4'(tid) && (len < 0 || v[15:0] == 16'(len)), $sformatf("%h", v)); endtask
task t90_fault_run;
  logic ok; logic [31:0] v; logic [7:0] b[]; tname = "T90"; sf_allow(11'h2FF, 1); d[0].sf.df_ok = 1; d[1].sf.df_ok = 1; chk_off = 1; reset_all(); tgt_id(1, 7'h2A, 32'hD); for (int n = 0; n < 2; n++) begin wr(n, A_SFTY_CTRL, 32'h0400); end wr(0, A_DAT, dat(DA0, 7'h2A, 3'b001, 0)); ctrl_on(0); #2us;
  cmd(0, c_daa(15, 8'h87, 0, 1, 1), 0); f_resp(15, -1); rd(1, A_T_ADDR, v); eq("F address", v[23:16], {1'b1, DA0}); wr(1, A_T_IRQ_EN, 32'h3FFF); wr(0, A_PIO_SIG_EN, 32'h10);
  for (int r = 0; r < 2; r++) begin
    b = r == 0 ? '{8'h5A, 8'hC3, 8'h0F, 8'h96, 8'h11, 8'hEE, 8'h72} : '{8'hA5, 8'h3C, 8'hF0, 8'h69, 8'h00, 8'hFF}; put_tx(0, 0, b); cmd(0, c_reg(1 + r, 0, 0, 0, 0, 0, 1), {16'(b.size()), 16'h0}); f_resp(1 + r, b.size()); tmsg("F entry", 1, 0, 0, 0, b.size()); get_rx("F data", 1, 1, b);
    put_tx(1, 1, b); wr(1, A_T_TX_MSG, b.size()); #500; cmd(0, c_reg(3 + r, 0, 0, 0, 0, 1, 1), {16'(b.size()), 16'h0}); f_resp(3 + r, b.size()); get_rx("F read data", 0, 0, b); tmsg("F read entry", 1, 1, 0, 0, b.size());
    if (r == 0) begin wr(1, A_T_REQ, {8'h5C, 5'h0, 3'd0, 6'h0, 2'd0, 8'h01}); poll(0, A_PIO_STS, 32'h4, 32'h4, 20, ok); rd(0, A_IBI_PORT, v); eq("F interrupt", ibi_id(v), {16'h0, R0, 8'd1}); rd(0, A_IBI_PORT, v); eq("F mandatory byte", v[7:0], 8'h5C); #1us;
      b = '{8'h13, 8'h57, 8'h9B, 8'hDF}; put_tx(0, 0, b); cmd(0, c_reg(5, 1, 8'h18, 0, 6, 0, 1), 32'h0004_0000); f_resp(5, 4); tmsg("F DDR entry", 1, 4, 0, 0, 4); get_rx("F DDR data", 1, 1, b);
      put_tx(1, 1, b); wr(1, A_T_TX_MSG, 4); #500; cmd(0, c_reg(6, 1, 8'h19, 0, 6, 1, 1), 32'h0004_0000); f_resp(6, 4); get_rx("F DDR read", 0, 0, b); tmsg("F DDR read entry", 1, 5, 0, 0, 4); end
    else begin cmd(0, c_imm(7, 1, 8'h09, 0, 0, 2, 1), 32'h0000_8000); f_resp(7, -1); cmd(0, c_reg(8, 1, 8'h8D, 0, 0, 1, 1), 32'h0006_0000); f_resp(8, 6); get_rx("F identity", 0, 0, '{8'h04, 8'hB2, 8'h12, 8'h34, 8'h56, 8'h78});
      put_tx(0, 0, '{8'h21, 8'h43, 8'h65, 8'h87}); wr(0, A_BT_LEN, 4); wr(0, A_BT_CTRL, {4'h5, 5'h0, DA0, 16'h0}); wr(0, A_BT_CTRL, {4'h5, 5'h0, DA0, 16'h1}); poll(0, A_IRQ_RAW, 32'h3, 32'h1, 30, ok); rd(0, A_BT_STS, v); chk("F BT done", ok, $sformatf("%h", v)); tmsg("F BT entry", 1, 6, 0, 0, 4); get_rx("F BT data", 1, 1, '{8'h21, 8'h43, 8'h65, 8'h87}); end
  end
  // address assignment with ENTDAA after RSTDAA: last, because it takes the longest time
  cmd(0, c_imm(9, 1, 8'h06, 0, 0, 0, 1), 0); f_resp(9, -1); #1us; cmd(0, c_daa(10, 8'h07, 0, 1, 1), 0); poll(0, A_PIO_STS, 32'h10, 32'h10, 90, ok); f_resp(10, -1); rd(1, A_T_ADDR, v); eq("F address of ENTDAA", v[23:16], {1'b1, DA0});
  if ($test$plusargs("TAIL")) begin // one more write and read, for a fault whose effect starts in the last assignment
    b = '{8'h3C, 8'hC5}; put_tx(0, 0, b); cmd(0, c_reg(11, 0, 0, 0, 0, 0, 1), {16'(b.size()), 16'h0}); f_resp(11, b.size()); tmsg("F tail entry", 1, 0, 0, 0, b.size()); get_rx("F tail data", 1, 1, b); end
  // settings read back at the end, and the final state of the target
  rd(0, A_TM_OD, v); eq("F setting", v, 32'h0018_0078); rd(1, A_T_STS, v); rd(1, A_T_IRQ_RAW, v); rd(0, A_HC_STATE, v); #1us; f_report();
endtask
