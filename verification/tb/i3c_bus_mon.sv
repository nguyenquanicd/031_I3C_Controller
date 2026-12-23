// Independent SDR bus monitor: decodes START, STOP and 9-bit words from the lines only.
// Token: 1xxx = START, 2xxx = STOP, otherwise {byte, ninth bit}. HDR frames are skipped until the exit pattern.
`timescale 1ns/1ps
module i3c_bus_mon (input wire scl, input wire sda, input wire en);
  int          q[$];
  int          n_bits = 0;
  int          n_exit = 0;
  logic [8:0]  sh = 9'h0;
  logic        run = 1'b0;
  logic        first = 1'b0;   // first word after a START
  logic        hdr = 1'b0;
  logic        ccc = 1'b0;     // the next word is a common command code
  logic        verbose;
  initial verbose = $test$plusargs("MON");
  localparam int TK_START = 'h1000, TK_STOP = 'h2000;
  task put(input int t); q.push_back(t);
    if (verbose) case (t) TK_START: $display("  %0t S", $realtime); TK_STOP: $display("  %0t P", $realtime);
      default: $display("  %0t %02h.%0d", $realtime, t >> 1, t & 1); endcase
  endtask
  always @(negedge sda) if (en && scl && !hdr) begin put(TK_START); run=1; n_bits=0; first=1; ccc=0; end
  always @(posedge sda) if (en && scl) begin
    if (!hdr || n_exit >= 4) begin put(TK_STOP); run=0; n_bits=0; hdr=0; end
  end
  // the HDR exit pattern: four SDA falling edges while SCL stays low
  always @(negedge sda) if (!scl) n_exit++;
  always @(posedge scl) begin
    if (n_exit < 4) n_exit = 0;
    if (en && run && !hdr) begin
      sh = {sh[7:0], sda}; n_bits++;
      if (n_bits == 9) begin
        n_bits = 0; put(int'(sh));
        if (ccc && sh[8:4] == 5'b0010_0) hdr = 1;
        ccc = first && (sh == {8'hFC, 1'b0}); first = 0;
      end
    end
  end
  always @(negedge scl) n_exit = 0;
endmodule
