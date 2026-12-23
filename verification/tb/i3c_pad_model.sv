// Pad pair model: output delay and the 50 ns spike filter of the receiver (specification 6.5.7, 6.5.8)
`timescale 1ns/1ps
module i3c_pad_model (
  input  wire  i_out,
  input  wire  i_oe,
  input  wire  i_line,
  input  wire  i_flt_dis,
  output logic o_out,
  output logic o_oe,
  output logic o_in
);
  parameter real PARA_TOUT = 3.0;
  logic       ns = 1'b0;
  logic       r_flt = 1'b1;
  logic [5:0] r_cnt = 6'd0;
  logic       w_dly;
  always #0.5 ns = ~ns;
  always @(i_out) o_out <= #(PARA_TOUT) i_out;
  always @(i_oe)  o_oe  <= #(PARA_TOUT) i_oe;
  initial begin o_out = 1'b1; o_oe = 1'b0; w_dly = 1'b1; #1.0 o_out = i_out; o_oe = i_oe; end
  always @(i_line) w_dly <= #1.0 i_line;
  // 50 consecutive samples of 1 ns with the new level change the filter output
  always @(posedge ns) begin
    if (w_dly == r_flt) r_cnt <= 6'd0;
    else if (r_cnt == 6'd49) begin r_flt <= w_dly; r_cnt <= 6'd0; end
    else r_cnt <= r_cnt + 6'd1;
  end
  assign o_in = i_flt_dis ? w_dly : r_flt;
endmodule
