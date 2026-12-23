// Shared sequences of the testcases (specification 11.2)
localparam logic [6:0] DA0 = 7'h31, DA1 = 7'h32;
localparam logic [7:0] W0 = {DA0, 1'b0}, R0 = {DA0, 1'b1}, W1 = {DA1, 1'b0}, R1 = {DA1, 1'b1};
// A is the controller, B a target with one or two addresses that ENTDAA assigns
task pair_up(input logic [31:0] tctrl = 32'h1, input logic both = 0, input logic ibi_pl = 1, input int bus = 1);
  logic [31:0] v;
  reset_all(); tgt_id(1, 7'h2A, tctrl, both);
  wr(0, A_DAT, dat(DA0, 7'h2A, {2'b00, ibi_pl}, 0)); wr(0, A_DAT+8, dat(DA1, 7'h2B, {2'b00, ibi_pl}, 0));
  ctrl_on(0, bus); #5us;
  cmd(0, c_daa(15, 8'h07, 0, both ? 2 : 1, 1), 0); resp(0, "SETUP address assignment", 15, 0, -1);
  rd(1, A_T_ADDR, v); eq("SETUP target 0 address", v[23:16], {1'b1, DA0}); mon.q.delete();
  wr(1, A_T_IRQ_RAW, 32'h3FFF); wr(0, A_IRQ_RAW, 32'h1F);
endtask
task automatic put_tx(input int n, input logic tgt, input logic [7:0] b[]);
  for (int i = 0; i < b.size(); i += 4) wr(n, tgt ? A_T_TX_PORT : A_DATA_PORT,
    {i+3 < b.size() ? b[i+3] : 8'h0, i+2 < b.size() ? b[i+2] : 8'h0, i+1 < b.size() ? b[i+1] : 8'h0, b[i]});
endtask
task automatic get_rx(input string id, input int n, input logic tgt, input logic [7:0] b[]);
  logic [31:0] v; int bad; bad = 0;
  for (int i = 0; i < b.size(); i++) begin
    if (i % 4 == 0) rd(n, tgt ? A_T_RX_PORT : A_DATA_PORT, v);
    if (v[8*(i%4) +: 8] != b[i]) begin if (bad < 3) $display("  byte %0d got %h expected %h", i, v[8*(i%4) +: 8], b[i]); bad++; end
  end
  chk(id, bad == 0, $sformatf("%0d of %0d bytes wrong", bad, b.size()));
endtask
task automatic tmsg(input string id, input int n, input int typ, input int err, input int vt, input int len);
  logic ok; logic [31:0] v; int c; c = 0; v = 0;
  while (!v[31] && c < 400) begin rd(n, A_T_MSG, v); c++; end
  eq(id, v, {1'b1, 3'(err), 4'(typ), 1'b0, 3'(vt), 4'h0, 16'(len)});
endtask
task resume(input int n); logic [31:0] v; rd(n, A_HC_CTRL, v); chk("HALT after the error (resume reads 1)", v[30]); wr(n, A_HC_CTRL, 32'hC000_0000); rd(n, A_HC_CTRL, v); chk("RESUME clears the halt state", !v[30]); endtask
function automatic logic [31:0] ibi_id(input logic [31:0] s); return {s[31:30], 14'h0, s[15:0]}; endfunction
