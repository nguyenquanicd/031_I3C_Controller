// Test ID, priority: T24, high. Purpose: IBI payload segments of i3c_que_thr.ibi_seg, and the effect of i3c_hc_ctrl.i2c_dev.
// Specification trace: REQ-FUNC-002, REQ-FUNC-003, OP-007, TEST-002; section 11.2.8; i3c_que_thr, i3c_hc_ctrl.
// Sequence: 26, 24 and 8 byte payloads with segments of 3, 3 and 1 words -> 100 bytes with a segment longer than the queue -> two queued IBIs -> queue reset in the middle of an IBI -> stall time-out with a full queue that is read at once -> I2C command without and with i2c_dev.
// Oracle: a target made by the bench sends the payload; software reads status and data from the queue port; the I2C device memory and the bus monitor show the effect of i2c_dev.
// Checks: number and length of the segments, last flag only in the last one, all bytes, threshold counts status words, no loss and no lock when the queue fills, only the bytes after a queue reset are counted, no byte twice after a time-out, refusal 0xA without traffic, I2C write with i2c_dev = 1.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; the bench adds a target of its own for long payloads. Reset before the first access.
// Defect: one status word for each data word (fault 24 of scripts/negative.py); I2C transfer accepted without i2c_dev (fault 124 of scripts/negative.py); queue reset keeps the count of the open segment (fault 224 of scripts/negative.py); lost byte judged when the bit ends (fault 324 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 24 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t24_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t24_ibi_segment;
  logic ok; logic [31:0] v; int l[$]; tname = "T24"; pair_up();
  wr(0, A_QUE_THR, 32'h0203_0101); fork ext_ibi(26, 8'h40); begin #21us; rd(0, A_PIO_STS, v); chk("one segment is below the threshold of 2", !v[2], $sformatf("%h", v)); poll(0, A_PIO_STS, 32'h4, 32'h4, 100, ok); chk("two segments reach the threshold", ok); end join
  #2us; l = '{12, 12, 2}; segs("26 bytes, 3 words", l, 8'h40);
  ext_ibi(24, 8'h80); #2us; l = '{12, 12}; segs("24 bytes, 3 words", l, 8'h80);
  wr(0, A_QUE_THR, 32'h0101_0101); ext_ibi(8, 8'h11); #2us; l = '{4, 4}; segs("8 bytes, 1 word", l, 8'h11);
  wr(0, A_QUE_THR, 32'h0110_0101); ext_ibi(5, 8'h21); #3us; ext_ibi(9, 8'h31); #2us; l = '{5}; segs("first of two", l, 8'h21); l = '{9}; segs("second of two", l, 8'h31);
  // the segment is longer than the queue of 16 words: the queue closes it, SCL waits, nothing is lost
  wr(0, A_QUE_THR, 32'h013F_0101); fork ext_ibi(100, 8'h00); begin #75us; ibi_drain("100 bytes, 63 words", 100, 8'h00); end join
  #2us; rd(0, A_IBI_PORT, v); eq("queue is empty", v, 0); rd(0, A_RESP_PORT, v); eq("no response for an IBI", v, 0);
  // reset of the queue in the middle of a segment: the status word counts only the bytes after the reset
  fork ext_ibi(48, 8'h00); begin #18us; wr(0, A_HC_RST, 32'h20); end join
  #2us; ibi_after_rst(48);
  // The queue stays full until the stall limit ends the IBI; software reads it before the last bit ends
  wr(0, A_QUE_THR, 32'h0101_0101);
  fork begin : e ext_ibi(100, 8'h00); end begin @(posedge d[0].dut.u_ctrl_cmd.gen_ctrl.reg_force); ibi_after_to(); end
    // the target leaves the bus when it sees the repeated START, as the protocol asks
    begin @(posedge d[0].dut.u_ctrl_cmd.gen_ctrl.reg_force); forever begin @(negedge sda); if (scl) begin disable e; tb_sda_low = 0; tb_sda_high = 0; break; end end end join
  #5us; wr(0, A_HC_RST, 32'h20); #1us; mon.q.delete();
  // I2C command on a bus that is declared as pure I3C: refused, then accepted with i2c_dev
  wr(0, A_DAT+16, dat(0, 7'h50, 0, 1)); mon.q.delete(); put_tx(0, 0, '{8'h60, 8'h7C}); cmd(0, c_reg(1, 0, 0, 2, 0, 0, 1), 32'h0002_0000); resp(0, "I2C command without i2c_dev refused", 1, 10, 0); chk("no traffic", mon.q.size() == 0); resume(0); wr(0, A_HC_RST, 32'h8);
  lines_on = 0; wr(0, A_HC_CTRL, 0); poll(0, A_HC_CTRL, 32'h8000_0000, 0, 50, ok); wr(0, A_HC_CTRL, 32'h8000_0080); poll(0, A_HC_STATE, 4, 4, 100, ok); lines_on = 1; chk("bus on again", ok); rd(0, A_HC_CTRL, v); chk("i2c_dev reads 1", v[7]); #5us;
  put_tx(0, 0, '{8'h60, 8'h7C}); cmd(0, c_reg(2, 0, 0, 2, 0, 0, 1), 32'h0002_0000); resp(0, "I2C command with i2c_dev", 2, 0, 2); eq("I2C device memory", dev.mem[8'h60], 8'h7C);
endtask
// Target of the bench at address DA1: asks for START, wins the header, sends n bytes from value f upward
task ext_ibi(input int n, input logic [7:0] f);
  logic [7:0] b; #2us; tb_sda_low = 1; @(negedge scl);
  for (int i = 7; i >= 0; i--) begin #6 tb_sda_low = ~R1[i]; @(negedge scl); end
  #6 tb_sda_low = 0; @(posedge scl); #4; chk("IBI acknowledged", !sda); tb_sda_low = 1; @(negedge scl);
  for (int k = 0; k < n; k++) begin
    b = 8'(f + k); for (int i = 7; i >= 0; i--) begin #6 tb_sda_low = ~b[i]; tb_sda_high = b[i]; @(negedge scl); end
    #6 tb_sda_low = (k == n-1); tb_sda_high = (k != n-1); @(posedge scl); #4 tb_sda_low = 0; tb_sda_high = 0; if (k != n-1) @(negedge scl);
  end
endtask
// Reads one IBI and compares every segment length, the flags and the data
task segs(input string id, input int l[$], input logic [7:0] f);
  logic [31:0] v; int bad, k; bad = 0; k = 0;
  foreach (l[i]) begin rd(0, A_IBI_PORT, v); eq($sformatf("%s: status %0d", id, i), v, {7'h0, i == l.size()-1, 8'h0, R1, 8'(l[i])});
    for (int j = 0; j < l[i]; j++) begin if (j % 4 == 0) rd(0, A_IBI_PORT, v); if (v[8*(j%4) +: 8] != 8'(f + k)) bad++; k++; end end
  chk({id, ": data"}, bad == 0, $sformatf("%0d wrong", bad));
endtask
// One segment remains after a queue reset: consecutive bytes up to the last one, and nothing else in the queue
task ibi_after_rst(input int n);
  logic [31:0] v; int len, bad; logic [7:0] f; bad = 0; f = 0;
  rd(0, A_IBI_PORT, v); len = v[7:0]; chk("queue reset: status word with last flag", v[24] && v[15:8] == R1, $sformatf("%h", v)); chk("queue reset: only the later bytes are counted", len > 0 && len < n, $sformatf("%0d", len));
  for (int j = 0; j < len; j++) begin if (j % 4 == 0) rd(0, A_IBI_PORT, v); if (j == 0) f = v[7:0]; if (v[8*(j%4) +: 8] != 8'(f + j)) bad++; end
  chk("queue reset: the data ends with the last byte", bad == 0 && f + len == n, $sformatf("first %0d, length %0d, %0d wrong", f, len, bad)); rd(0, A_IBI_PORT, v); eq("queue reset: queue is empty", v, 0);
endtask
// Reads from the time-out on: the bytes count up from 0, the last status word ends the message and no byte comes twice
task ibi_after_to();
  logic [31:0] v; int bad, k, w; logic last; bad = 0; k = 0; w = 0; last = 0;
  while (!last && w < 200) begin rd(0, A_IBI_PORT, v); w++; if (v[15:8] == R1) begin last = v[24];
    for (int j = 0, c = v[7:0]; j < c; j++) begin if (j % 4 == 0) rd(0, A_IBI_PORT, v); if (v[8*(j%4) +: 8] != 8'(k)) bad++; k++; end end end
  chk("time-out: last flag", last); chk("time-out: no stored byte is lost or repeated", bad == 0 && k > 0 && k % 4 == 0, $sformatf("%0d bytes, %0d wrong", k, bad));
endtask
// Reads until n bytes have come, whatever the segments are
task ibi_drain(input string id, input int n, input logic [7:0] f);
  logic [31:0] v; int bad, k, w, s; logic last; bad = 0; k = 0; w = 0; s = 0; last = 0;
  while (!last && w < 4000) begin rd(0, A_IBI_PORT, v); w++; if (v[15:8] == R1) begin s++; last = v[24]; if (v[7:0] == 0 && !last) bad++;
    for (int j = 0, c = v[7:0]; j < c; j++) begin if (j % 4 == 0) rd(0, A_IBI_PORT, v); if (v[8*(j%4) +: 8] != 8'(f + k)) bad++; k++; end end end
  chk({id, ": all bytes"}, k == n && bad == 0, $sformatf("%0d bytes, %0d wrong", k, bad)); chk({id, ": last flag"}, last); chk({id, ": closed by the full queue"}, s > 1, $sformatf("%0d segments", s));
endtask
