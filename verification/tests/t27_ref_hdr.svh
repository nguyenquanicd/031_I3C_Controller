// Test ID, priority: T27, high. Purpose: HDR-DDR, HDR-BT and the target reset pattern of the design against independent target models.
// Specification trace: REQ-FUNC-004, REQ-FUNC-006, REQ-FUNC-007, TEST-007, TEST-008, TEST-022, WF-013, WF-014, WF-016; CFG-FULL. Expected behaviour: I3C Basic v1.2 sections 6.2, 6.4, 4.3.10.
// Sequence: assignment -> DDR writes and reads of 2 to 64 bytes -> refusal, early end, wrong parity, wrong checksum -> BT writes and reads of 1 to 100 bytes with both checksums, delay bytes, wrong checksum -> reset pattern with RSTACT -> SDR.
// Oracle: records of the models, which compute CRC-5, CRC-16, CRC-32 and all framing on their own, against the software side.
// Checks: command, data, checksum both ways, error codes, exit pattern, reset action, no violation, no contention.
// Config: design A is controller, the models rt0 and rt1 are the targets, design B is off; both models support HDR-DDR and HDR-BT. Reset before the first access.
// Defect: SCL pulse between the repeated START and the STOP of the reset pattern (BUG-026) (fault 27 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 27 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t27_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t27_ref_hdr;
  logic ok; logic [31:0] v; logic [7:0] b[]; bq_t q, z; int n; int dl[5] = '{2, 4, 8, 34, 64}, bl[8] = '{2, 4, 30, 32, 34, 64, 66, 100}; tname = "T27"; z = {}; ref_targets(); ref_assign(); rt_clear();
  for (int i = 0; i < 10; i++) begin
    n = dl[i % 5]; rt1.tsco = i < 5 ? 8.0 : 12.0; b = new[n]; q = {}; foreach (b[k]) begin b[k] = 8'($urandom); q.push_back(b[k]); end
    put_tx(0, 0, b); cmd(0, c_reg(1, 1, 8'h15 + 8'(i), 0, 6, 0, 1), {16'(n), 16'h0}); resp(0, $sformatf("DDR write of %0d", n), 1, 0, n); #1us; rrec("ENTHDR0", 1, 6, 64'h20, 0, z); rrec("DDR write in the model", 1, 2, {24'h0, 1'b0, DB0, 24'h0, 8'h15 + 8'(i)}, 0, q); rrec("exit pattern", 1, 11, 3, 0, z);
    foreach (b[k]) b[k] = ~b[k]; rt1.tx_data = {}; foreach (b[k]) rt1.tx_data.push_back(b[k]); rt_clear();
    cmd(0, c_reg(2, 1, 8'h95 + 8'(i), 0, 6, 1, 1), {16'(n), 16'h0}); resp(0, $sformatf("DDR read of %0d", n), 2, 0, n); get_rx("DDR read data", 0, 0, b); #1us; chk("DDR read command", rt1.rx_code.size() > 1 && rt1.rx_code[1][7:0] == 8'h95 + 8'(i) && rt1.rx_stat[1] == 0, rt1.rx_code.size() > 1 ? $sformatf("%h stat %h", rt1.rx_code[1], rt1.rx_stat[1]) : "none"); rt_clear();
  end
  ref_ok("REF after DDR"); rt1.tsco = 8.0;
  rt1.tx_data = '{8'h01, 8'h02, 8'h03, 8'h04}; cmd(0, c_reg(3, 1, 8'h20, 0, 6, 1, 1), 32'h0010_0000); resp(0, "DDR read ended by the model", 3, 0, 4); get_rx("short DDR data", 0, 0, '{8'h01, 8'h02, 8'h03, 8'h04}); #1us; rt_clear();
  rt1.tx_data = {}; repeat (40) rt1.tx_data.push_back(8'h6D); cmd(0, c_reg(4, 1, 8'h21, 0, 6, 1, 1), 32'h0004_0000); resp(0, "DDR read ended by the controller", 4, 0, 4); get_rx("first DDR data", 0, 0, '{8'h6D, 8'h6D, 8'h6D, 8'h6D}); #1us; chk("model saw the end by the controller", rt1.rx_stat.size() > 1 && rt1.rx_stat[1][1], $sformatf("%h", rt1.rx_stat.size() > 1 ? rt1.rx_stat[1] : 0)); rt1.tx_data = {}; rt_clear(); ref_ok("REF after early ends");
  rt1.nack_n = 1; cmd(0, c_reg(5, 1, 8'h22, 0, 6, 1, 1), 32'h0002_0000); resp(0, "DDR read refused", 5, 5, 0); resume(0); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); #1us; rt1.nack_n = 0; rt_clear();
  rt1.tx_data = '{8'h31, 8'h32, 8'h33, 8'h34}; rt1.bad_crc_next = 1; cmd(0, c_reg(6, 1, 8'h23, 0, 6, 1, 1), 32'h0004_0000); resp(0, "DDR read, wrong checksum of the model", 6, 1, -1); resume(0); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); #2us; rt1.tx_data = {}; rt_clear();
  rt1.tx_data = '{8'h31, 8'h32, 8'h33, 8'h34}; rt1.bad_par_next = 1; cmd(0, c_reg(7, 1, 8'h24, 0, 6, 1, 1), 32'h0004_0000); resp(0, "DDR read, wrong parity of the model", 7, 2, -1); resume(0); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); #2us; rt1.tx_data = {}; rt_clear(); ref_ok("REF after DDR errors");
  // HDR-BT
  for (int i = 0; i < 16; i++) begin
    n = bl[i % 8]; b = new[n]; q = {}; foreach (b[k]) begin b[k] = 8'($urandom); q.push_back(b[k]); end rt1.bt_delay_n = (i % 3); wr(0, A_BT_CMD, 32'h0302_0100 + i); wr(0, A_IRQ_RAW, 32'h1F);
    put_tx(0, 0, b); ref_bt(4'h1, n, 0, i >= 8); rd(0, A_BT_STS, v); eq($sformatf("BT write of %0d", n), v, {4'h1, 4'h0, 24'(n)}); #1us; rrec("ENTHDR3", 1, 6, 64'h23, 0, z); rrec("BT write in the model", 1, 4, {24'h0, 1'b0, DB0, 32'h0302_0100 + i}, 0, q); rrec("exit pattern", 1, 11, 4, 0, z);
    foreach (b[k]) b[k] = b[k] ^ 8'h5A; rt1.tx_data = {}; foreach (b[k]) rt1.tx_data.push_back(b[k]);
    ref_bt(4'h2, n, 1, i >= 8); rd(0, A_BT_STS, v); eq($sformatf("BT read of %0d", n), v, {4'h2, 4'h0, 24'(n)}); get_rx("BT read data", 0, 0, b); #1us; chk("BT read verified by the design", rt1.rx_stat.size() > 1 && rt1.rx_stat[1] == 0, $sformatf("%h", rt1.rx_stat.size() > 1 ? rt1.rx_stat[1] : -1)); rt_clear();
  end
  rt1.bt_delay_n = 0; ref_ok("REF after BT");
  rt1.tx_data = '{8'h1, 8'h2, 8'h3, 8'h4}; rt1.bad_crc_next = 1; ref_bt(4'h3, 4, 1, 0); rd(0, A_BT_STS, v); eq("BT read, wrong checksum of the model", v[27:24], 1); wr(0, A_IRQ_RAW, 32'h1F); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); #2us; rt1.tx_data = {}; rt_clear();
  rt1.nack_n = 1; put_tx(0, 0, '{8'h1, 8'h2}); ref_bt(4'h4, 2, 0, 0); rd(0, A_BT_STS, v); chk("BT write refused", v[27:24] != 0, $sformatf("%h", v)); wr(0, A_IRQ_RAW, 32'h1F); wr(0, A_HC_RST, 32'h18); poll(0, A_HC_RST, 32'h18, 0, 20, ok); #2us; rt1.nack_n = 0; rt_clear();
  // reset pattern
  cmd(0, c_imm(8, 1, 8'h2A, 0, 0, 1, 0), 32'h0000_0001); cmd(0, {24'h800004, 8'h17}, 0); resp(0, "RSTACT peripheral", 8, 0, -1); resp(0, "reset pattern", 2, 0, -1); #2us; chk("both models reset their peripheral", rt0.n_trst == 1 && rt0.last_trst == 1 && rt1.n_trst == 1 && rt1.last_trst == 1, $sformatf("%0d %0d %0d %0d", rt0.n_trst, rt0.last_trst, rt1.n_trst, rt1.last_trst));
  cmd(0, c_imm(9, 1, 8'h2A, 0, 0, 1, 0), 32'h0000_0000); cmd(0, {24'h800004, 8'h27}, 0); resp(0, "RSTACT no reset", 9, 0, -1); resp(0, "reset pattern 2", 4, 0, -1); #2us; chk("no reset in both models", rt0.n_trst == 2 && rt0.last_trst == 0 && rt1.last_trst == 0); rt_clear();
  put_tx(0, 0, '{8'h99}); cmd(0, c_reg(10, 0, 0, 0, 0, 0, 1), 32'h0001_0000); resp(0, "SDR write at the end", 10, 0, 1); #1us; rrec("SDR data at the end", 1, 0, k_priv(DB0, 0), 0, '{8'h99}); ref_ok();
endtask
task ref_bt(input logic [3:0] tid, input int len, input logic rnw, input logic crc32);
  logic ok; logic [31:0] c; c = {tid, 5'h0, DB0, 11'h0, crc32, rnw, 3'h0}; wr(0, A_IRQ_RAW, 32'h1F); wr(0, A_BT_LEN, len); wr(0, A_BT_CTRL, c); wr(0, A_BT_CTRL, c | 32'h1); for (int i = 0; i < 4000; i++) begin rd(0, A_IRQ_RAW, c); if (|c[1:0]) break; end chk("BT transfer ends", |c[1:0]);
endtask
