// APB4 requester (IHI 0024): setup phase, access phase, wait for PREADY
`timescale 1ns/1ps
module i3c_apb_bfm (
  input  wire         clk,
  output logic        psel,
  output logic        penable,
  output logic        pwrite,
  output logic [15:0] paddr,
  output logic [31:0] pwdata,
  output logic [3:0]  pstrb,
  output logic [2:0]  pprot,
  input  wire         pready,
  input  wire [31:0]  prdata,
  input  wire         pslverr
);
  logic r_err;
  logic r_lock = 1'b0; logic [3:0] w_strb = 4'hF;   // strobes of the next write
  initial begin psel=0; penable=0; pwrite=0; paddr=0; pwdata=0; pstrb=0; pprot=0; r_err=0; end
  task automatic xfer(input logic we, input logic [15:0] a, input logic [31:0] d, output logic [31:0] q);
    int n;
    while (r_lock) @(posedge clk);
    r_lock = 1'b1;
    @(posedge clk); #0.1;
    psel=1; penable=0; pwrite=we; paddr=a; pwdata=d; pstrb= we ? w_strb : 4'h0;
    @(posedge clk); #0.1; penable=1; n=0;
    do begin @(posedge clk); n++; end while (!pready && n < 2000);
    if (n >= 2000) begin $display("ERROR @%0t: APB hang addr %h", $realtime, a); $fatal(1); end
    q = prdata; r_err = pslverr; #0.1; psel=0; penable=0;
    r_lock = 1'b0;
  endtask
  task automatic wr(input logic [15:0] a, input logic [31:0] d); logic [31:0] q; xfer(1'b1,a,d,q); endtask
  task automatic rd(input logic [15:0] a, output logic [31:0] q); xfer(1'b0,a,32'h0,q); endtask
endmodule
