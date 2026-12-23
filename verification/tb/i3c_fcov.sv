// Functional coverage points sampled from the register interface of one device. Each line "FCOV <point> <count>" is merged by regress.py.
`timescale 1ns/1ps
module i3c_fcov (input logic pclk, rst_n, done, wr, input logic [15:0] a, input logic [31:0] wd, rd);
`include "i3c_regs.svh"
  int c[string]; logic odd = 0; logic [31:0] w0 = 0;
  function automatic void hit(input string s); if (c.exists(s)) c[s]++; else c[s] = 1; endfunction
  function automatic string rw(input logic r); if (r) return "read"; return "write"; endfunction
  function automatic string kp(input logic s); if (s) return "stop"; return "keep"; endfunction
  function automatic string len_bin(input logic [15:0] n); if (n == 0) return "0"; if (n <= 4) return "1_4"; if (n <= 16) return "5_16"; if (n <= 64) return "17_64"; if (n <= 256) return "65_256"; return "over_256"; endfunction
  always @(posedge pclk) if (!rst_n) odd <= 0; else if (done) begin
    if (wr && a == A_CMD_PORT) begin
      odd <= ~odd; if (!odd) w0 <= wd;
      else begin
        hit($sformatf("cmd_attr_%0d", w0[2:0]));
        case (w0[2:0])
          3'd0: begin
            hit($sformatf("reg_mode%0d_%s_%s", w0[28:26], rw(w0[29]), kp(w0[31]))); hit({"reg_len_", len_bin(wd[31:16])});
            if (w0[15] && w0[28:26] != 6) hit($sformatf("ccc_%02h_%s", w0[14:7], rw(w0[29]))); end
          3'd1: begin hit($sformatf("imm_bytes_%0d", w0[25:23])); if (w0[15]) hit($sformatf("ccc_%02h_imm", w0[14:7])); end
          3'd2: hit($sformatf("assign_%02h_count%0d", w0[14:7], w0[29:26]));
          3'd7: hit($sformatf("internal_%0d", w0[11:8]));
          default: hit("cmd_reserved");
        endcase
      end
    end
    if (!wr && a == A_RESP_PORT && rd != 0) hit($sformatf("resp_err_%0h", rd[31:28]));
    if (!wr && a == A_T_MSG && rd[31]) begin hit($sformatf("msg_type%0d_vt%0d", rd[27:24], rd[22:20])); hit($sformatf("msg_err_%0d", rd[30:28])); end
    if (wr && a == A_T_REQ && wd[0]) hit($sformatf("req_type%0d_len%0d", wd[5:4], wd[18:16]));
    if (!wr && a == A_T_REQ_STS && !rd[0]) hit($sformatf("req_result_%0d", rd[6:4]));
    if (wr && a == A_BT_CTRL && wd[0]) hit($sformatf("bt_%s_%s", rw(wd[3]), wd[4] ? "opt1" : "opt0"));
    if (!wr && a == A_BT_STS && rd[31:24] != 0) hit($sformatf("bt_err_%0h", rd[27:24]));
    if (!wr && a == A_HC_STATE) hit($sformatf("role_own_%0d", rd[2]));
  end
  task report; foreach (c[s]) $display("FCOV %s %0d", s, c[s]); endtask
endmodule
