// Test ID, priority: T21, high. Purpose: long transfers that pass through the queues many times, in SDR and HDR-BT.
// Specification trace: REQ-FUNC-001, REQ-FUNC-004, REQ-FUNC-007, TEST-001, TEST-008; sequences 11.2.3, 11.2.6, 11.2.7; CFG-FULL.
// Sequence: SDR write of 255 bytes -> SDR write of 4096 bytes -> SDR read of 1024 bytes -> HDR-BT write and read of 1024 bytes; software feeds and drains during the transfer.
// Oracle: every byte is compared with a formula; response, message entry and status give the length.
// Checks: response, message entry and data of each transfer, no overflow or underflow event, queues empty at the end.
// Config: A is controller, B is target, both m_i3c_top with the default parameters; HDR-BT enabled in B. Reset before the first access.
// Defect: length counter with 12 bits (fault 21 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 21 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t21_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t21_long;
  logic ok; logic [31:0] v; int e; tname = "T21"; pair_up(32'h9);
  fork feed(0, 0, 255, 3); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h00FF_0000); begin drain(1, 1, 255, 3, e); chk("255 byte write data", e == 0, $sformatf("%0d words wrong", e)); end join
  resp(0, "255 byte write", 1, 0, 255); tmsg("255 byte entry", 1, 0, 0, 0, 255);
  fork feed(0, 0, 4096, 5); cmd(0, c_reg(2, 0, 0, 0, 0, 0, 1), 32'h1000_0000); begin drain(1, 1, 4096, 5, e); chk("4096 byte write data", e == 0, $sformatf("%0d words wrong", e)); end join
  resp(0, "4096 byte write", 2, 0, 4096); tmsg("4096 byte entry", 1, 0, 0, 0, 4096);
  fork feed(1, 1, 1024, 7); begin #3us; wr(1, A_T_TX_MSG, 1024); #1us; cmd(0, c_reg(3, 0, 0, 0, 0, 1, 1), 32'h0400_0000); end begin drain(0, 0, 1024, 7, e); chk("1024 byte read data", e == 0, $sformatf("%0d words wrong", e)); end join
  resp(0, "1024 byte read", 3, 0, 1024); tmsg("1024 byte read entry", 1, 1, 0, 0, 1024);
  wr(0, A_PIO_CTRL, 32'h1); wr(0, A_IRQ_RAW, 32'h1F); wr(0, A_BT_CMD, 32'h0302_0155); wr(0, A_BT_LEN, 1024);
  fork feed(0, 0, 1024, 9); begin #3us; wr(0, A_BT_CTRL, {4'h5, 5'h0, DA0, 16'h0}); wr(0, A_BT_CTRL, {4'h5, 5'h0, DA0, 16'h1}); end begin drain(1, 1, 1024, 9, e); chk("HDR-BT write data", e == 0, $sformatf("%0d words wrong", e)); end join
  poll(0, A_IRQ_RAW, 32'h3, 32'h1, 300, ok); chk("HDR-BT write ends", ok); rd(0, A_BT_STS, v); eq("HDR-BT write status", v, 32'h5000_0400); tmsg("HDR-BT write entry", 1, 6, 0, 0, 1024);
  wr(0, A_IRQ_RAW, 32'h1F);
  fork feed(1, 1, 1024, 11); begin #3us; wr(1, A_T_TX_MSG, 1024); #1us; wr(0, A_BT_CTRL, {4'h6, 5'h0, DA0, 16'h18}); wr(0, A_BT_CTRL, {4'h6, 5'h0, DA0, 16'h19}); end begin drain(0, 0, 1024, 11, e); chk("HDR-BT read data", e == 0, $sformatf("%0d words wrong", e)); end join
  poll(0, A_IRQ_RAW, 32'h3, 32'h1, 300, ok); chk("HDR-BT read ends", ok); rd(0, A_BT_STS, v); eq("HDR-BT read status", v, 32'h6000_0400); tmsg("HDR-BT read entry", 1, 7, 0, 0, 1024);
  rd(1, A_T_IRQ_RAW, v); eq("no overflow and no underflow", v[11:10], 0); #2us; rd(1, A_T_LVL, v); eq("target queues empty", v & 32'hF_FFFF, 32'h4000);
endtask
function automatic logic [31:0] lword(input int i, input int k); return {8'(4*i+3), 8'(4*i+2), 8'(4*i+1), 8'(4*i)} * 32'd1 ^ {4{8'(i*k + (i >> 6))}}; endfunction
// Software side of a long transfer: write while there is space, read while there is data
task automatic feed(input int n, input logic tgt, input int len, input int k);
  logic [31:0] v; int i; i = 0;
  while (4*i < len) begin rd(n, tgt ? A_T_LVL : A_DBG_BUF, v); if ((tgt ? v[15:8] : v[7:0]) != 0) begin wr(n, tgt ? A_T_TX_PORT : A_DATA_PORT, lword(i, k)); i++; end else #200; end
endtask
task automatic drain(input int n, input logic tgt, input int len, input int k, output int e);
  logic [31:0] v, m; int i, w; i = 0; e = 0; w = 0;
  while (4*i < len && w < 5000) begin
    rd(n, tgt ? A_T_LVL : A_DBG_BUF, v);
    if ((tgt ? v[7:0] : v[15:8]) != 0) begin rd(n, tgt ? A_T_RX_PORT : A_DATA_PORT, v); m = (len - 4*i >= 4) ? 32'hFFFF_FFFF : (32'h1 << (8*(len - 4*i))) - 1; if ((v ^ lword(i, k)) & m) e++; i++; w = 0; end
    else begin #200; w++; end
  end
  if (4*i < len) e += 1000;
endtask
