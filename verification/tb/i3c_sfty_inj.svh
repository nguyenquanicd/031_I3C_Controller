// Faults that the bench puts into the design: stored queue words, register copy, pads, progress of the engines. Used by T36 to T38.
// Queue numbers as in specification section 18.6: 0 command, 1 response, 2 IBI, 3 transmit, 4 receive (device A), 5 target transmit, 6 target receive, 7 target message (device B).
localparam int MSG_D = 8;    // words of the target message queue
int fq = 0, fk = 0, fk2 = 0; logic fcp = 0, fgo = 0; logic [71:0] fm = 0; logic [8:0] wp[8]; logic f_copy = 0, f_scl_b = 0, f_nobit = 0, f_role = 0, f_req = 0;
if (ASIL != 0) begin : inj
`define QU_C(N) d[0].dut.u_host.gen_ctrl_que.u_i3c_fifo_``N
`define QU_T(N) d[1].dut.u_host.gen_tgt_que.u_i3c_fifo_``N
  assign wp[0] = 9'(`QU_C(cmd).reg_wr_ptr);    assign wp[1] = 9'(`QU_C(resp).reg_wr_ptr);   assign wp[2] = 9'(`QU_C(ibi).reg_wr_ptr);  assign wp[3] = 9'(`QU_C(tx).reg_wr_ptr);
  assign wp[4] = 9'(`QU_C(rx).reg_wr_ptr);     assign wp[5] = 9'(`QU_T(tgt_tx).reg_wr_ptr); assign wp[6] = 9'(`QU_T(tgt_rx).reg_wr_ptr); assign wp[7] = 9'(`QU_T(tgt_msg).reg_wr_ptr);
`define QFLT(ID, PATH, D) ID: PATH[fk % D] = fcp ? PATH[fk2 % D] : (PATH[fk % D] ^ fm);
`define QR gen_ecc.gen_first.u_i3c_mem.gen_flop.reg_mem   // the target message queue is always built from flops
  if (`MEM == 1) begin : m
`define QM gen_ecc.gen_first.u_i3c_mem.gen_macro.u_vlsit_sfifo_ram_macro.u_dont_touch_sram.reg_mem
    always @(posedge fgo) case (fq)
      `QFLT(0, `QU_C(cmd).`QM, 16) `QFLT(1, `QU_C(resp).`QM, 16) `QFLT(2, `QU_C(ibi).`QM, 16) `QFLT(3, `QU_C(tx).`QM, 64)
      `QFLT(4, `QU_C(rx).`QM, 64)  `QFLT(5, `QU_T(tgt_tx).`QM, 64) `QFLT(6, `QU_T(tgt_rx).`QM, 64) `QFLT(7, `QU_T(tgt_msg).`QR, MSG_D)
      default: ; endcase
  end else begin : f
    always @(posedge fgo) case (fq)
      `QFLT(0, `QU_C(cmd).`QR, 16) `QFLT(1, `QU_C(resp).`QR, 16) `QFLT(2, `QU_C(ibi).`QR, 16) `QFLT(3, `QU_C(tx).`QR, 64)
      `QFLT(4, `QU_C(rx).`QR, 64)  `QFLT(5, `QU_T(tgt_tx).`QR, 64) `QFLT(6, `QU_T(tgt_rx).`QR, 64) `QFLT(7, `QU_T(tgt_msg).`QR, MSG_D)
      default: ; endcase
  end
  always @(f_copy)  if (f_copy)  force d[0].dut.u_sfty_dcls.gen_dcls.u_csr_copy.reg_i3c_tm_od_low[3] = ~d[0].dut.u_csr.reg_i3c_tm_od_low[3]; else release d[0].dut.u_sfty_dcls.gen_dcls.u_csr_copy.reg_i3c_tm_od_low[3];
  always @(f_scl_b) if (f_scl_b) force d[1].dut.u_pad.w_scl_oe = 1'b1; else release d[1].dut.u_pad.w_scl_oe;
  always @(f_nobit) if (f_nobit) begin force d[0].dut.w_bit_done = 1'b0; force d[0].dut.w_pair_done = 1'b0; end else begin release d[0].dut.w_bit_done; release d[0].dut.w_pair_done; end
  always @(f_role)  if (f_role)  force d[0].dut.w_role_state = 3'd4; else release d[0].dut.w_role_state;
  always @(f_req)   if (f_req)   force d[1].dut.w_req_pend = 1'b1; else release d[1].dut.w_req_pend;
end
