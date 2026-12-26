// i3c_ref_ctrl : independent I3C controller bus functional model (simulation only).
// Written only from the MIPI I3C Basic specification v1.2; "sec" below means a section of that document.
// All tasks use ideal edges. The model samples SDA at the moment it toggles SCL.
`timescale 1ns/1ps
module i3c_ref_ctrl (
  input  wire  scl, input wire sda,                 // resolved bus lines
  output logic scl_o, output logic scl_oe, output logic sda_o, output logic sda_oe,
  output logic scl_pu, output logic sda_pu          // open-drain class pull-ups
);
  // ------------------------------------------------------------------ public state
  logic  en = 0;                 // 0: nothing is driven
  logic  active = 1;             // 1: this model holds the controller role
  int    n_err = 0;              // violations of the peer
  string err_q[$];
  logic  verbose;
  logic  bcr2 [0:127] = '{default: 1'b0};  // BCR[2] per dynamic address: the IBI carries a mandatory byte
  logic  arb_lost = 0;           // a target won an address header of this model (cleared by the test)
  logic [7:0] arb_hdr = 0;       // that header
  logic [7:0] ibi_d[$];          // payload of the last IBI taken after lost arbitration
  logic  last_nack7e = 0;        // last broadcast header was not acknowledged
  logic  in_hdr = 0;             // bus is in an HDR mode
  logic  ddr_early = 0;          // last DDR write was ended by the target
  int    ddr_sent = 0;           // data words sent by the last DDR write
  int    bt_sent = 0;            // data bytes sent by the last BT write
  int    bt_delays = 0;          // delay bytes seen in the last BT read
  logic  bt_crc_ok = 0;
  real   tsco_max_seen = 0;      // largest SCL edge to SDA change measured at the model pins

  // ------------------------------------------------------------------ timing in ns
  // Push-pull, Table 50 (fSCL 12.5 MHz, low and high at least 32)
  real t_low = 40, t_high = 40;
  real t_hd = 4;                 // SDA change after an SCL edge (minimum 3)
  real t_ddr = 40;               // half period in HDR
  real t_dig = 40;               // step of the HDR and reset patterns (at least tDIG_H 32)
  real t_sr_su = 40, t_sr_hd = 40;   // before / after repeated START
  // Open drain, Table 49
  real t_low_od = 200, t_high_od = 40;
  real t_low_first = 500, t_high_first = 260;  // first broadcast header, FM+ like, high at least 200
  real t_cas = 40, t_su_sto = 40, t_buf = 50;  // START hold (min 38.4), STOP set-up, bus free
  real t_aval = 1000;            // bus available
  real t_handoff = 210;          // overlap when the role is passed (at least tDIG_OD_L 200), sec 6.5.3.2
  // Legacy I2C at 400 kHz, Table 48
  real t_i2c_low = 1300, t_i2c_high = 700, t_i2c_su = 700, t_i2c_buf = 1300;
  // Peer limits
  real t_sco_lim = 20;           // target clock to data
  real t_path = 5;               // pads and wires both ways
  real t_flt = 0;                // 50 ns during the slow first header: the spike filter of a target may still be on (sec 4.3.2.1.1)
  real t_safe = 30;              // the peer has surely released or driven SDA this long after an edge
  real t_abort = 40;             // SCL high time before the controller pulls SDA to end a read

  // ------------------------------------------------------------------ behaviour knobs
  logic slow_first = 1;          // next 7E/W header uses the slow timing; cleared once it is acknowledged
  logic pp_hdr_opt = 0;          // push-pull after an uncontested A6 = 1, sec 4.3.2.2.2
  logic ibi_ack = 1;             // answer to a request that wins one of our headers
  int   ibi_max = 32;            // bytes taken from such an IBI
  logic nack_sr_retry = 1;       // address NACKed directly after START: once more after Sr, sec 4.3.2.2.3
  logic get_retry = 1;           // single retry of a direct GET, sec 4.3.7.2.3
  logic ce2_exit = 1;            // 7E/W NACKed: HDR exit pattern and STOP, sec 4.3.8.2.3
  logic ddr_wr_ack = 0;          // ENDXFER: target may NACK a DDR write
  logic ddr_wr_end = 0;          // ENDXFER: target may end a DDR write
  logic ddr_no_crc = 0;          // ENDXFER: no CRC word after an early end
  logic bt_delay_ok = 1;         // target may send delay bytes
  logic bt_cont = 0;             // header control bit 3 (segment of a direct CCC)
  logic bt_v12 = 1;              // header control bit 4 (v1.2 framing)
  logic [1:0] bt_t65 = 2'b00;    // optional bits 6:5 of the header transition byte
  logic bt_short_last = 0;       // 1: a short last block has no padding on the wire
  // ------------------------------------------------------------------ error injection
  int   inj_par_byte = -1;       // SDR: index of the payload byte sent with wrong parity
  int   inj_abort_byte = -1;     // SDR: STOP inside this payload byte ...
  int   inj_abort_bit = 4;       // ... after this many bits
  int   inj_daa_par = 0;         // number of DAA addresses to send with wrong parity
  logic inj_ddr_cmdpre = 0;      // DDR command preamble 11
  int   inj_ddr_pre = -1;        // DDR data word (1..) sent with preamble 00 (use with ddr_wr_end = 0)
  int   inj_ddr_abort = -1;      // DDR write: leave the first data word after this many bits
  logic inj_bt_hpar = 0;         // BT header with wrong parity
  logic inj_bt_tcpar = 0;        // BT transition-control byte with wrong parity
  logic inj_bt_noverify = 0;     // BT read: do not confirm a good CRC
  int   inj_rst_edges = 14;      // SDA transitions of the target reset pattern

  // ------------------------------------------------------------------ drivers
  logic scl_r = 1, sda_r = 1, sda_e = 0, pu_r = 1;
  assign scl_o  = scl_r;
  assign scl_oe = en & active;               // SCL is push-pull and only ours, sec 4.3.2
  assign sda_o  = sda_r;
  assign sda_oe = en & active & sda_e;
  assign sda_pu = en & active & pu_r;
  assign scl_pu = 1'b0;

  logic busy = 0;                // inside a frame, SCL low
  logic sr_done = 0;             // the read abort already made the repeated START
  logic i2c = 0;                 // legacy timing
  logic aborted = 0;
  logic tsco_on = 0, stab_on = 0;
  real  od_low = 200, od_high = 40, t_edge = 0, t_free = 0, t_sda_fall = 0;

  initial verbose = $test$plusargs("REFLOG") != 0;
  always @(posedge en) begin t_free = $realtime; scl_r = 1; sda_e = 0; pu_r = 1; busy = 0; in_hdr = 0; sr_done = 0; end
  always @(negedge sda) t_sda_fall = $realtime;

  task automatic viol(input string msg);
    n_err++;
    err_q.push_back(msg);
    $display("REF-CTRL VIOLATION @%0t %s", $time, msg);
  endtask
  task automatic lg(input string msg);
    if (verbose) $display("REF-CTRL @%0t %s", $time, msg);
  endtask
  task automatic sda_drv(input logic v); sda_r = v; sda_e = 1; pu_r = 0; endtask
  task automatic sda_rel(input logic pu); sda_e = 0; pu_r = pu; endtask
  task automatic sda_od(input logic v); if (v) sda_rel(1); else sda_drv(0); endtask
  task automatic scl_set(input logic v); scl_r = v; t_edge = $realtime; endtask
  task automatic chk(input logic v, input string where);   // line must follow our drive (CE1, sec 4.3.8.2.2)
    if (sda !== v) viol($sformatf("SDA is %b while the controller drives %b (%s)", sda, v, where));
  endtask
  function automatic logic lvl(); return (sda === 1'b0) ? 1'b0 : 1'b1; endfunction
  task automatic smp(output logic s);
    if (sda !== 1'b0 && sda !== 1'b1) viol("SDA has no valid level at a sampling point");
    s = lvl();
  endtask

  // ------------------------------------------------------------------ passive checks
  always @(sda) if (en && active && !sda_e) begin
    automatic real dt = $realtime - t_edge;
    if (stab_on && scl_r) viol("target changes SDA while SCL is high");
    else if (tsco_on && !(pu_r && sda !== 1'b0)) begin      // a rise by the pull-up is not a target delay
      if (t_flt == 0 && dt > tsco_max_seen) tsco_max_seen = dt;
      if (dt > t_sco_lim + t_path + t_flt) viol($sformatf("target output delay %0.1f ns", dt));
    end
  end
  always @(scl) if (scl_oe && scl !== scl_r && $realtime - t_edge > 5.0) viol("another device changes SCL");
  always @(scl_r) begin #6; if (scl_oe && $realtime - t_edge > 5.0 && scl !== scl_r) viol("SCL does not follow the controller"); end

  // ------------------------------------------------------------------ CRC and parity
  function automatic logic [4:0] crc5_bit(input logic [4:0] c, input logic d);   // X5+X2+1, sec 6.2.3.6
    automatic logic f = d ^ c[4];
    return {c[3:2], c[1] ^ f, c[0], f};
  endfunction
  function automatic logic [4:0] crc5_w(input logic [4:0] c, input logic [15:0] w);
    crc5_w = c;
    for (int i = 15; i >= 0; i--) crc5_w = crc5_bit(crc5_w, w[i]);
  endfunction
  function automatic logic [15:0] crc16_b(input logic [15:0] c, input logic [7:0] b); // LSB first, sec 6.4.3.3.3
    crc16_b = c;
    for (int i = 0; i < 8; i++) crc16_b = (crc16_b >> 1) ^ ((crc16_b[0] ^ b[i]) ? 16'hA001 : 16'h0);
  endfunction
  function automatic logic [31:0] crc32_b(input logic [31:0] c, input logic [7:0] b);
    crc32_b = c;
    for (int i = 0; i < 8; i++) crc32_b = (crc32_b >> 1) ^ ((crc32_b[0] ^ b[i]) ? 32'hEDB88320 : 32'h0);
  endfunction
  function automatic logic [1:0] ddr_par(input logic [15:0] w);                  // {PA1, PA0}, Table 80
    return {^(w & 16'hAAAA), ~^(w & 16'h5555)};
  endfunction

  // ================================================================== SDR bits
  // Every bit task starts just after an SCL falling edge and ends at the next one.
  task automatic bit_pp(input logic v);
    #(t_hd); sda_drv(v); #(t_low - t_hd); chk(v, "SDR push-pull bit");
    scl_set(1); #(t_high); scl_set(0);
  endtask
  task automatic bit_od(input logic v, output logic s);
    #(t_hd); sda_od(v); #(od_low - t_hd); smp(s);
    if (!v && s) viol("SDA is high while the controller drives 0");
    scl_set(1); #(od_high); scl_set(0);
  endtask
  task automatic bit_rd(output logic s);            // push-pull data of the target
    tsco_on = 1; #(t_low); smp(s);
    scl_set(1); stab_on = 1; #(t_high); stab_on = 0; tsco_on = 0; scl_set(0);
  endtask
  // Acknowledge by the target. take=1: the controller overlaps the low and keeps SDA (sec 4.3.2.3.1);
  // take=0: the target goes on driving.
  task automatic ack_bit(input logic take, output logic nack);
    #(t_hd); sda_rel(1); tsco_on = !i2c; #(od_low - t_hd); smp(nack); tsco_on = 0;
    scl_set(1); #1;
    if (!nack && !i2c) begin if (take) sda_drv(0); else sda_rel(0); end
    #(od_high - 1.0);
    if (!nack && !take && sda !== 1'b0) viol("ACK released before the falling edge although target data follow");
    scl_set(0);
  endtask
  // Acknowledge by the controller for a target request. more=1: target data follow (sec 4.3.2.3.2).
  task automatic b_ctrl_ack(input logic ack, input logic more);
    #(t_hd); sda_od(!ack); #(od_low - t_hd);
    if (lvl() !== !ack) viol("SDA does not show the ACK/NACK of the controller");
    scl_set(1);
    if (ack && more) begin #(t_safe); sda_rel(0); #(od_high > t_safe ? od_high - t_safe : 1.0); end
    else #(od_high);
    scl_set(0);
  endtask

  // ================================================================== conditions
  task automatic idle(input real ns); #(ns); endtask

  task automatic b_bus_start();
    automatic real w = (i2c ? t_i2c_buf : t_buf) - ($realtime - t_free);
    if (!active) $display("REF-CTRL USAGE @%0t bus_start without the controller role", $time);
    if (w > 0) #(w);
    od_low = i2c ? t_i2c_low : t_low_od; od_high = i2c ? t_i2c_high : t_high_od;
    lg("START");
    sda_drv(0); #(i2c ? t_i2c_su : slow_first ? t_high_first : t_cas); scl_set(0);
    busy = 1; sr_done = 0; aborted = 0;
  endtask
  task automatic b_bus_rstart();
    if (sr_done) begin sr_done = 0; return; end
    lg("Sr");
    #(t_hd); if (i2c) sda_rel(1); else sda_drv(1);
    #((i2c ? od_low : t_low) - t_hd);
    chk(1, "before repeated START");
    scl_set(1); #(i2c ? t_i2c_su : t_sr_su); sda_drv(0); #(i2c ? t_i2c_su : t_sr_hd); scl_set(0);
  endtask
  task automatic stop_tail();                       // SCL high, SDA driven low by us
    if (i2c) begin sda_rel(1); #100; end else begin sda_drv(1); t_free = $realtime; #20; end
    chk(1, "STOP");
    sda_rel(1); if (i2c) t_free = $realtime;
    busy = 0; sr_done = 0; in_hdr = 0;
    lg("STOP");
  endtask
  task automatic b_bus_stop();
    if (!busy) return;
    #(t_hd); sda_drv(0); #((i2c ? od_low : t_low) - t_hd);
    scl_set(1); #(i2c ? t_i2c_su : t_su_sto); stop_tail();
  endtask

  // ================================================================== SDR bytes
  // Header after START: open drain and arbitrated. lost=1: returns after the 8 bits, ACK is then ours.
  task automatic b_hdr_od(input logic [7:0] b, output logic nack, output logic lost, output logic [7:0] got);
    automatic logic s, slow = slow_first && b == 8'hFC && !i2c;
    lost = 0; nack = 1; got = 0;
    if (slow) begin od_low = t_low_first; od_high = t_high_first; t_flt = 50; end
    for (int i = 7; i >= 0; i--) begin
      if (pp_hdr_opt && !slow && !i2c && i < 7 && got[7] && !lost) begin bit_pp(b[i]); s = b[i]; end
      else bit_od(lost | b[i], s);
      got[i] = s;
      if (!lost && b[i] && !s) lost = 1;            // sec 4.3.2.2.1
    end
    if (!lost) begin
      ack_bit(!b[0], nack);
      if (slow && !nack) slow_first = 0;
    end
    if (slow) begin od_low = t_low_od; od_high = t_high_od; t_flt = 0; end
    lg($sformatf("header %02h/%s %s", got[7:1], got[0] ? "R" : "W", lost ? "arbitration lost" : nack ? "NACK" : "ACK"));
  endtask
  task automatic b_hdr_pp(input logic [7:0] b, output logic nack);
    for (int i = 7; i >= 0; i--) bit_pp(b[i]);
    ack_bit(!b[0], nack);
    lg($sformatf("header %02h/%s %s", b[7:1], b[0] ? "R" : "W", nack ? "NACK" : "ACK"));
  endtask
  task automatic b_wr_bits(input logic [7:0] d, input int n);    // the n most significant bits only
    for (int i = 0; i < n; i++) bit_pp(d[7-i]);
  endtask
  task automatic b_wr_byte(input logic [7:0] d, input logic bad = 0);
    wr_bits(d, 8); bit_pp(~^d ^ bad);               // odd parity, sec 4.3.2.3.3
    lg($sformatf("write %02h%s", d, bad ? " (bad parity)" : ""));
  endtask
  // more = T bit. stop_it with T=1: SDA is pulled low while SCL is high, which is a repeated START (sec 4.3.2.3.4).
  task automatic b_rd_byte(output logic [7:0] d, output logic more, input logic stop_it = 0);
    for (int i = 7; i >= 0; i--) begin bit_rd(d[i]); if (i == 7) sda_rel(0); end
    tsco_on = 1; #(t_low); smp(more); tsco_on = 0;
    scl_set(1);
    if (!more) begin #1; sda_drv(0); #(t_high - 1.0); end
    else begin
      sda_rel(1);
      if (stop_it) begin
        #(t_abort); if (sda !== 1'b1) viol("SDA not left high after T=1");
        sda_drv(0); #(t_sr_hd); sr_done = 1;
      end else begin
        #(t_high); if (sda !== 1'b1) viol("SDA not left high after T=1");
      end
    end
    scl_set(0);
    lg($sformatf("read %02h T=%b%s", d, more, more && stop_it ? " aborted" : ""));
  endtask
  // payload with the injection knobs
  task automatic b_wr_payload(input logic [7:0] d[$]);
    foreach (d[i]) begin
      if (i == inj_abort_byte) begin wr_bits(d[i], inj_abort_bit); aborted = 1; return; end
      wr_byte(d[i], i == inj_par_byte);
    end
  endtask
  task automatic b_rd_payload(input int max, output logic [7:0] d[$], output logic ended);
    automatic logic [7:0] b; automatic logic more = 1;
    d = {}; ended = 0;
    for (int k = 0; more && (k < max || k == 0); k++) begin rd_byte(b, more, k >= max - 1); d.push_back(b); end
    ended = !more;
  endtask

  // ================================================================== target requests
  // Request header already on the bus, SCL low: answer it. Ends with STOP when acknowledged.
  task automatic b_answer_req(input logic [7:0] h, input logic ack, input int max, output logic [7:0] d[$]);
    automatic logic ended, pay = h[0] && bcr2[h[7:1]];
    d = {};
    lg($sformatf("request %02h/%s %s", h[7:1], h[0] ? "R" : "W", ack ? "ACK" : "NACK"));
    if (h[0] && (h[7:1] == 7'h02 || h[7:1] >= 7'h7C)) viol($sformatf("request with the illegal header %02h", h));
    ctrl_ack(ack, pay);
    if (ack && pay) rd_payload(max, d, ended);
    if (ack) bus_stop();
  endtask
  task automatic b_serve(input logic ack, input int max, input real timeout_ns,
                       output logic got_any, output logic [7:0] hdr, output logic [7:0] d[$]);
    automatic real t0 = $realtime; automatic logic s;
    got_any = 0; hdr = 8'hFF; d = {};
    while (sda !== 1'b0 && $realtime - t0 < timeout_ns) #5;
    if (sda !== 1'b0) return;
    if (t_sda_fall - t_free < t_aval) viol("target pulls SDA before the bus available condition");
    lg("START requested by a target");
    got_any = 1; od_low = t_low_od; od_high = t_high_od;
    sda_drv(0); #(t_cas); scl_set(0); busy = 1; aborted = 0;             // sec 4.3.2.2
    for (int i = 7; i >= 0; i--) begin bit_od(1, s); hdr[i] = s; end
    if (hdr == 8'hFF) begin viol("START request without an address"); ctrl_ack(0, 0); end
    else answer_req(hdr, ack, max, d);
    bus_stop();
  endtask

  // Open a frame. mode 0: 7E/W only; 1: 7E/W, Sr, b; 2: b directly after START.
  // A request that wins is answered with ibi_ack: ACK -> served, then a new frame; NACK -> we go on after Sr.
  task automatic b_frame_open(input int mode, input logic [7:0] b, output logic nack);
    automatic logic lost = 1; automatic logic [7:0] got, h = mode == 2 ? b : 8'hFC;
    nack = 1;
    for (int k = 0; lost && k < 8; k++) begin
      bus_start(); hdr_od(h, nack, lost, got);
      if (lost) begin
        arb_lost = 1; arb_hdr = got;
        answer_req(got, ibi_ack, ibi_max, ibi_d);
        if (!ibi_ack) begin bus_rstart(); hdr_pp(h, nack); lost = 0; end
      end else if (mode == 2 && nack && nack_sr_retry) begin bus_rstart(); hdr_pp(h, nack); end
    end
    if (lost) begin viol("target requests never end"); return; end
    if (mode != 2) begin
      last_nack7e = nack;
      if (nack) begin if (ce2_exit) hdr_exit(); else bus_stop(); return; end
      if (mode == 1) begin bus_rstart(); hdr_pp(b, nack); end
    end
  endtask

  // ================================================================== SDR transfers
  task automatic priv_write(input logic [6:0] a, input logic [7:0] d[$], input logic via7e, output logic nack);
    frame_open(via7e ? 1 : 2, {a, 1'b0}, nack);
    if (!nack) wr_payload(d);
    bus_stop();
  endtask
  task automatic priv_read(input logic [6:0] a, input int max, input logic via7e,
                           output logic [7:0] d[$], output logic nack, output logic ended);
    d = {}; ended = 0;
    frame_open(via7e ? 1 : 2, {a, 1'b1}, nack);
    if (!nack) rd_payload(max, d, ended);
    bus_stop();
  endtask
  task automatic ccc_bc(input logic [7:0] code, input logic [7:0] d[$], output logic nack);
    frame_open(0, 0, nack);
    if (!nack) begin wr_byte(code); wr_payload(d); end
    bus_stop();
  endtask
  task automatic ccc_wr(input logic [7:0] code, input logic has_def, input logic [7:0] def, input logic [6:0] a,
                        input logic [7:0] d[$], output logic nack);
    frame_open(0, 0, nack);
    if (!nack) begin
      wr_byte(code); if (has_def) wr_byte(def);
      bus_rstart(); hdr_pp({a, 1'b0}, nack);
      if (!nack) wr_payload(d);
    end
    bus_stop();
  endtask
  task automatic ccc_rd_open(input logic [7:0] code, input logic has_def, input logic [7:0] def,
                             input logic [6:0] a, input logic retry, output logic nack);
    frame_open(0, 0, nack);
    if (nack) return;
    wr_byte(code); if (has_def) wr_byte(def);
    bus_rstart(); hdr_pp({a, 1'b1}, nack);
    if (nack && retry) begin bus_rstart(); hdr_pp({a, 1'b1}, nack); end
  endtask
  task automatic ccc_rd(input logic [7:0] code, input logic has_def, input logic [7:0] def, input logic [6:0] a,
                        input int max, output logic [7:0] d[$], output logic nack);
    automatic logic ended;
    d = {};
    ccc_rd_open(code, has_def, def, a, get_retry, nack);
    if (!nack) rd_payload(max, d, ended);
    bus_stop();
  endtask

  // Dynamic address assignment, sec 4.3.4.2. One round per entry of da; ends early when nobody answers 7E/R.
  task automatic b_entdaa(input logic [6:0] da[$], output int n, output logic [63:0] id[$], output logic acked[$]);
    automatic logic nack, s; automatic logic [63:0] v; automatic logic [7:0] ab; automatic int fails = 0, k = 0;
    n = 0; id = {}; acked = {};
    frame_open(0, 0, nack);
    if (nack) return;
    wr_byte(8'h07);
    while (k < da.size() && fails < 2) begin
      bus_rstart(); hdr_pp(8'hFD, nack);
      if (nack) break;
      for (int i = 63; i >= 0; i--) begin tsco_on = 1; bit_od(1, s); tsco_on = 0; v[i] = s; end
      ab = {da[k], ~^da[k]};
      if (inj_daa_par > 0) begin ab[0] = !ab[0]; inj_daa_par--; end
      for (int i = 7; i >= 0; i--) begin
        bit_od(ab[i], s); if (s !== ab[i]) viol("target drives SDA in the assigned address");
      end
      ack_bit(1, nack);
      if (!nack) #(t_safe);                         // SDA goes high only after the target has released it (sec 4.3.4.2)
      id.push_back(v); acked.push_back(!nack);
      lg($sformatf("DAA id %016h address %02h %s", v, da[k], nack ? "NACK" : "ACK"));
      if (nack) fails++; else begin fails = 0; n++; k++; end   // a NACKed address is offered once more
    end
    bus_stop();
  endtask
  task automatic rstdaa(output logic nack);  automatic logic [7:0] q[$]; ccc_bc(8'h06, q, nack); endtask
  task automatic setaasa(output logic nack); automatic logic [7:0] q[$]; ccc_bc(8'h29, q, nack); endtask
  task automatic setdasa(input logic [6:0] sa, input logic [6:0] da, output logic nack);
    automatic logic [7:0] q[$]; q.push_back({da, 1'b0}); ccc_wr(8'h87, 0, 0, sa, q, nack);
  endtask
  task automatic setnewda(input logic [6:0] a, input logic [6:0] da, output logic nack);
    automatic logic [7:0] q[$]; q.push_back({da, 1'b0}); ccc_wr(8'h88, 0, 0, a, q, nack);
  endtask

  // ================================================================== HDR common
  task automatic hdr_enter(input int mode, output logic nack);   // sec 6.1.4.1
    frame_open(0, 0, nack);
    if (!nack) begin wr_byte(8'h20 + 8'(mode)); in_hdr = 1; end
  endtask
  // SCL low, SDA high for at least tDIG_H
  task automatic pat_setup();
    if (scl_r) begin #(t_dig); scl_set(0); end
    #(t_hd); sda_drv(1); #(t_dig); chk(1, "before an HDR or reset pattern");
  endtask
  task automatic b_hdr_restart();                                  // sec 6.1.2
    pat_setup();
    repeat (2) begin sda_drv(0); #(t_dig); sda_drv(1); #(t_dig); end
    scl_set(1); #(t_dig); scl_set(0);
    lg("HDR restart");
  endtask
  task automatic b_hdr_exit();                                     // sec 4.3.10.2, with the STOP
    pat_setup();
    repeat (3) begin sda_drv(0); #(t_dig); sda_drv(1); #(t_dig); end
    sda_drv(0); #(t_dig); scl_set(1); #(t_dig);
    lg("HDR exit");
    stop_tail();
  endtask
  // One HDR half clock: SDA changes dly after the previous edge, the next edge samples it.
  task automatic h_tx(input logic v, input real dly);
    #(dly); sda_drv(v); #(t_ddr - dly); chk(v, "HDR bit"); scl_set(!scl_r);
  endtask
  task automatic h_rx(output logic s);
    tsco_on = 1; #(t_ddr); smp(s); tsco_on = 0; scl_set(!scl_r);
  endtask
  // Bit that the sender leaves to the receiver (SCL is high): 0 when the receiver drives it.
  // Afterwards the sender overlaps a low so that the target can release it.
  task automatic h_listen(output logic s);
    #(t_hd); sda_rel(1); tsco_on = 1; #(t_ddr - t_hd); smp(s); tsco_on = 0; scl_set(!scl_r);
    if (!s) sda_drv(0);
  endtask
  // Same bit when we are the receiver. pull=1: end the transfer; SCL high is stretched (sec 6.2.3.4.5.1).
  task automatic h_answer(input logic pull, output logic s);
    sda_rel(1);
    if (pull) begin
      #(t_abort); if (sda !== 1'b1) viol("target did not leave SDA high for the receiver bit");
      sda_drv(0);
    end
    #(t_ddr); smp(s); scl_set(!scl_r);
    if (!pull && !s) viol("target drives the bit that belongs to the receiver");
  endtask

  // ================================================================== HDR-DDR, sec 6.2
  task automatic ddr_word(input logic [15:0] w, input logic bad_par, input real first);
    automatic logic [1:0] p = ddr_par(w) ^ {1'b0, bad_par};
    for (int i = 15; i >= 0; i--) h_tx(w[i], i == 15 ? first : t_hd);
    h_tx(p[1], t_hd); h_tx(p[0], t_hd);
  endtask
  task automatic ddr_cmd(input logic [6:0] a, input logic rnw, input logic [6:0] cmd7, output logic [4:0] crc);
    automatic logic [15:0] w = {rnw, cmd7, a, 1'b0};
    w[0] = ^(w & 16'h5554);                          // makes PA0 = 1, Table 82
    h_tx(inj_ddr_cmdpre, t_hd); h_tx(1, t_hd);
    ddr_word(w, 0, t_hd);
    crc = crc5_w(5'h1F, w);
    lg($sformatf("DDR command %04h", w));
  endtask
  task automatic ddr_crc_tx(input logic [4:0] c);    // token C, CRC, set-up bit
    automatic logic [9:0] v = {4'hC, c, 1'b1};
    for (int i = 9; i >= 0; i--) h_tx(v[i], t_hd);
  endtask
  // One write message; the bus is in DDR mode and SCL is low. Ends with SCL low; follow with hdr_restart/hdr_exit.
  task automatic b_ddr_wr_msg(input logic [6:0] a, input logic [6:0] cmd7, input logic [15:0] w[$],
                            output logic nack, input logic bad_crc = 0, input logic bad_par = 0);
    automatic logic [4:0] crc; automatic logic s;
    ddr_early = 0; ddr_sent = 0; nack = 0;
    ddr_cmd(a, 0, cmd7, crc);
    foreach (w[i]) begin
      h_tx(!(i > 0 && i == inj_ddr_pre), t_hd);
      if (i == 0) begin
        if (ddr_wr_ack) begin h_listen(s); if (s) begin nack = 1; lg("DDR write NACK"); return; end end
        else h_tx(0, t_hd);                          // ACK not configured: we drive the whole preamble
      end else if (ddr_wr_end) begin
        h_listen(s);
        if (!s) begin
          ddr_early = 1; lg("DDR write ended by the target");
          #(t_safe); sda_drv(1); #1;
          if (!ddr_no_crc) ddr_crc_tx(crc ^ {4'h0, bad_crc});
          return;
        end
      end else h_tx(i != inj_ddr_pre, t_hd);
      if (i == 0 && inj_ddr_abort >= 0) begin
        for (int k = 0; k < inj_ddr_abort; k++) h_tx(w[0][15-k], k == 0 ? t_safe : t_hd);
        return;
      end
      ddr_word(w[i], bad_par && i == 0, t_safe);
      crc = crc5_w(crc, w[i]); ddr_sent++;
    end
    h_tx(0, t_hd); h_tx(1, t_hd);
    ddr_crc_tx(crc ^ {4'h0, bad_crc});
  endtask
  // sec 6.2.3.5: clock until 38 half clocks were seen with SDA high
  task automatic ddr_recover();
    automatic int hi = 0; automatic logic s;
    sda_rel(1);
    for (int k = 0; k < 400 && (hi < 38 || scl_r); k++) begin
      #(t_ddr); s = lvl(); scl_set(!scl_r); hi = s ? hi + 1 : 0;
    end
    if (hi < 38) viol("target does not release SDA after a DDR error");
  endtask
  task automatic b_ddr_rd_msg(input logic [6:0] a, input logic [6:0] cmd7, input int max, output logic [15:0] w[$],
                            output logic nack, output logic crc_ok, output logic ended);
    automatic logic [4:0] crc, rc; automatic logic s, p1; automatic logic [17:0] v; automatic logic [3:0] tok;
    w = {}; crc_ok = 0; ended = 0;
    ddr_cmd(a, 1, cmd7, crc);
    #(t_hd); sda_rel(1); #(t_ddr - t_hd); smp(p1); scl_set(1);
    if (!p1) viol("first DDR read preamble bit is low");
    tsco_on = 1; #(t_ddr); smp(nack); tsco_on = 0; scl_set(0);
    if (nack) begin lg("DDR read NACK"); return; end
    sda_rel(0);
    forever begin
      for (int i = 17; i >= 0; i--) begin h_rx(v[i]); if (i == 17) sda_rel(0); end
      w.push_back(v[17:2]); crc = crc5_w(crc, v[17:2]);
      if (v[1:0] !== ddr_par(v[17:2])) viol($sformatf("DDR read word %04h with wrong parity", v[17:2]));
      h_rx(p1);
      if (p1 && w.size() < max) begin
        h_answer(0, s); if (!s) begin ddr_recover(); return; end
      end else break;
    end
    if (p1) begin                                     // end by the controller
      h_answer(1, s); #(t_hd); sda_drv(1);
      lg("DDR read ended by the controller");
      if (ddr_no_crc) begin crc_ok = 1; #(t_dig); return; end
      #(t_ddr - t_hd); chk(1, "DDR CRC token"); scl_set(1);
      h_tx(1, t_hd); h_tx(0, t_hd);                   // token bits 1,1,0 from us
      #(t_ddr); smp(s); scl_set(0); sda_rel(0);       // 4th token bit: both low, then the target alone
    end else begin
      ended = 1;
      h_rx(s); if (!s) begin viol("DDR preamble 00 in a read"); ddr_recover(); return; end
      for (int i = 3; i >= 0; i--) h_rx(tok[i]);
      if (tok !== 4'hC) begin viol($sformatf("DDR CRC token %h", tok)); ddr_recover(); return; end
    end
    for (int i = 4; i >= 0; i--) h_rx(rc[i]);
    sda_rel(1);                                       // CRC_CLK6 is high now, Figure 108
    h_rx(s); if (!s) viol("DDR CRC word without the high set-up bit");
    sda_drv(1);
    crc_ok = rc === crc;
    if (!crc_ok) viol($sformatf("DDR read CRC %02h, expected %02h", rc, crc));
  endtask
  task automatic ddr_write(input logic [6:0] a, input logic [6:0] cmd7, input logic [15:0] w[$],
                           output logic nack, input logic bad_crc = 0, input logic bad_par = 0);
    hdr_enter(0, nack);
    if (!nack) begin ddr_wr_msg(a, cmd7, w, nack, bad_crc, bad_par); hdr_exit(); end
  endtask
  task automatic ddr_read(input logic [6:0] a, input logic [6:0] cmd7, input int max, output logic [15:0] w[$],
                          output logic nack, output logic crc_ok, output logic ended);
    w = {}; crc_ok = 0; ended = 0;
    hdr_enter(0, nack);
    if (!nack) begin ddr_rd_msg(a, cmd7, max, w, nack, crc_ok, ended); hdr_exit(); end
  endtask

  // ================================================================== HDR-BT single lane, sec 6.4
  // status: 0 good, 1 header NACK, 2 ended by the receiver and CRC good, 3 CRC not confirmed / wrong,
  //         4 ended by the receiver and CRC not confirmed / wrong, 5 framing error, 6 HDR mode not entered
  logic [15:0] c16; logic [31:0] c32;
  task automatic bt_crc(input logic [7:0] b); c16 = crc16_b(c16, b); c32 = crc32_b(c32, b); endtask
  task automatic b_bt_tx(input logic [7:0] b); for (int i = 0; i < 8; i++) h_tx(b[i], t_hd); endtask
  task automatic b_bt_rx(output logic [7:0] b); for (int i = 0; i < 8; i++) h_rx(b[i]); endtask
  // transition byte sent by us; s = level of the high-Z bit. b0/b1 are the rest of the byte for s = 0/1.
  task automatic bt_trans(input logic [7:0] b0, input logic [7:0] b1, output logic s);
    h_tx(1, t_hd); h_listen(s);
    for (int i = 2; i < 8; i++) h_tx(s ? b1[i] : b0[i], i == 2 ? t_safe : t_hd);
  endtask
  task automatic bt_header(input logic [6:0] a, input logic rnw, input logic [7:0] cmd[4], input logic crc32,
                           output logic nack);
    automatic logic [47:0] h; automatic logic [7:0] t;
    h = {3'b000, bt_v12, bt_cont, 1'b0, crc32, rnw, cmd[3], cmd[2], cmd[1], cmd[0], a, rnw};
    h[47] = ^(h & 48'h2AAA_AAAA_AAAA);
    h[46] = ~^(h & 48'h1555_5555_5555) ^ inj_bt_hpar;
    for (int i = 0; i < 6; i++) bt_tx(h[8*i +: 8]);
    t = {1'b1, bt_t65, 2'b00, rnw & !bt_delay_ok, 2'b01};
    bt_trans(t, t, nack);
    c16 = '1; c32 = '1;
    lg($sformatf("BT header %012h %s", h, nack ? "NACK" : "ACK"));
  endtask
  task automatic b_bt_wr_msg(input logic [6:0] a, input logic [7:0] cmd[4], input logic [7:0] d[$],
                           input logic crc32, input logic bad_crc, output int status);
    automatic logic nack, s; automatic logic [7:0] tl, c; automatic int pos = 0, len = d.size() + d.size() % 2, n;
    automatic logic last, term = 0; automatic logic [31:0] v;
    bt_sent = 0;
    bt_header(a, 0, cmd, crc32, nack);
    if (nack) begin status = 1; return; end
    if (len == 0) begin status = 0; return; end       // no data: no data and no CRC block
    while (pos < len && !term) begin
      n = len - pos; last = n <= 32; if (!last) n = 32;
      tl = last ? {4'(n/2 - 1), 1'b0, 3'b111} : 8'h03;
      tl[3] = ~^{tl[2], tl[7:4]} ^ inj_bt_tcpar;
      bt_trans(8'h09, tl, s);                         // ended by the receiver: bits 7:2 as "not last"
      term = !s;
      bt_crc(term ? 8'h09 : tl);
      if (term) break;
      for (int i = 0; i < (last && bt_short_last ? n : 32); i++) begin
        c = (pos + i < d.size()) ? d[pos + i] : 8'h00;
        bt_tx(c); if (i < n) bt_crc(c);
      end
      pos += n; bt_sent = pos;
    end
    c = {1'b0, term, crc32, 2'b00, 3'b000}; c[3] = ~^{c[2], c[7:4]};
    bt_tx(c);
    v = (crc32 ? c32 : {16'h0, c16}) ^ {31'h0, bad_crc};
    for (int i = 0; i < 4; i++) bt_tx(v[8*i +: 8]);
    bt_trans(8'h00, 8'h00, s);
    status = s ? (term ? 4 : 3) : (term ? 2 : 0);
    bt_crc_ok = !s;
    lg($sformatf("BT write end, status %0d", status));
  endtask
  task automatic b_bt_rd_msg(input logic [6:0] a, input logic [7:0] cmd[4], input int max, input logic crc32,
                           output logic [7:0] d[$], output int status);
    automatic logic nack, s, last = 0, term = 0; automatic logic [7:0] b; automatic int n, dly = 0;
    automatic logic [31:0] v, e; automatic logic frame = 0;
    d = {}; bt_delays = 0; bt_crc_ok = 0;
    bt_header(a, 1, cmd, crc32, nack);
    if (nack) begin status = 1; return; end
    #(t_hd); sda_rel(1); #(t_ddr - t_hd); smp(b[0]); scl_set(1);
    while (!last && !term) begin                      // SCL high, b[0] just sampled
      if (!b[0]) begin viol("BT transition-control byte does not start with 1"); status = 5; return; end
      h_answer(d.size() >= max, b[1]);
      term = d.size() >= max;
      if (!term && !b[1]) frame = 1;
      tsco_on = !term;
      #(t_safe); sda_rel(0); #(t_ddr - t_safe); smp(b[2]); scl_set(!scl_r); tsco_on = 0;
      for (int i = 3; i < 8; i++) h_rx(b[i]);
      if (!(^b[7:2])) viol($sformatf("BT transition-control byte %02h with wrong parity", b));
      last = b[2] && !term; n = last ? 2*(b[7:4] + 1) : 32;
      if (term && b[2]) viol("BT last flag set although the controller ended the read");
      if (!last && b[7:5] != 0) viol("BT reserved bits set in a transition-control byte");
      if (!b[2] && b[4]) begin                        // delay byte, not part of the CRC, sec 6.4.3.3.4
        bt_delays++; dly++;
        if (!bt_delay_ok) viol("BT delay byte although not permitted");
        if (dly > 1024) begin viol("more than 1024 BT delay bytes"); status = 5; return; end
      end else begin
        dly = 0; bt_crc(b);
        if (!term) for (int i = 0; i < (last && bt_short_last ? n : 32); i++) begin
          bt_rx(b); if (i < n) begin bt_crc(b); d.push_back(b); end
        end
      end
      h_rx(b[0]);
    end
    for (int i = 1; i < 8; i++) h_rx(b[i]);           // CRC block control byte
    if (b[2:0] != 0 || !(^b[7:2]) || b[4] || b[7] || b[5] != crc32 || b[6] != term) begin
      viol($sformatf("BT CRC block control byte %02h", b)); frame = 1; end
    for (int i = 0; i < 4; i++) bt_rx(v[8*i +: 8]);
    e = crc32 ? c32 : {16'h0, c16};
    bt_crc_ok = v === e;
    if (!bt_crc_ok) viol($sformatf("BT read CRC %08h, expected %08h", v, e));
    h_rx(s); if (!s) viol("BT verify byte does not start with 1");
    sda_rel(1); #(t_safe);
    if (sda !== 1'b1) viol("target does not release SDA in the BT verify byte");
    if (bt_crc_ok && !inj_bt_noverify) sda_drv(0);
    #(t_ddr - t_safe); scl_set(0);
    for (int i = 2; i < 8; i++) h_tx(0, t_hd);
    status = frame ? 5 : bt_crc_ok ? (term ? 2 : 0) : (term ? 4 : 3);
    lg($sformatf("BT read end, %0d bytes, status %0d", d.size(), status));
  endtask
  task automatic bt_write(input logic [6:0] a, input logic [7:0] cmd[4], input logic [7:0] d[$],
                          input logic crc32, input logic bad_crc, output int status);
    automatic logic nack;
    status = 6; hdr_enter(3, nack);
    if (!nack) begin bt_wr_msg(a, cmd, d, crc32, bad_crc, status); hdr_exit(); end
  endtask
  task automatic bt_read(input logic [6:0] a, input logic [7:0] cmd[4], input int max, input logic crc32,
                         output logic [7:0] d[$], output int status);
    automatic logic nack;
    d = {}; status = 6; hdr_enter(3, nack);
    if (!nack) begin bt_rd_msg(a, cmd, max, crc32, d, status); hdr_exit(); end
  endtask

  // ================================================================== target reset, sec 4.3.9.3
  task automatic b_rst_pattern();                       // inside a frame (SCL low) or from idle
    if (!busy) begin
      scl_set(0); #(t_low_od); busy = 1;              // look for a request that came at the same time
      if (sda !== 1'b1) begin viol("SDA low at the start of the reset pattern: cancelled"); bus_stop(); return; end
    end
    pat_setup();
    for (int i = 0; i < inj_rst_edges; i++) begin sda_drv(i[0]); #(t_dig); end
    if (!sda_r) begin sda_drv(1); #(t_dig); end       // only for an injected odd count
    scl_set(1); #(t_dig); sda_drv(0); #(t_dig); stop_tail();
    lg("target reset pattern");
  endtask
  task automatic target_reset(input int rstact_code);
    automatic logic nack = 0;
    if (rstact_code >= 0) begin
      frame_open(0, 0, nack);
      if (!nack) begin wr_byte(8'h2A); wr_byte(8'(rstact_code)); end  // broadcast RSTACT, same frame as the pattern
    end
    if (!nack) rst_pattern();
  endtask
  task automatic target_reset_direct(input int rstact_code, input logic [6:0] a, output logic nack);
    frame_open(0, 0, nack);
    if (!nack) begin
      wr_byte(8'h9A); wr_byte(8'(rstact_code)); bus_rstart(); hdr_pp({a, 1'b0}, nack);
      rst_pattern();
    end
  endtask

  // ================================================================== controller role, sec 6.5.3.2
  task automatic give_role(input logic [6:0] a, output logic nack, output logic [7:0] resp);
    automatic logic more = 0, n2;
    resp = 0;
    ccc_rd_open(8'h91, 0, 0, a, 0, nack);
    if (last_nack7e) return;
    if (!nack) begin
      rd_byte(resp, more, 1);
      if (more) viol("GETACCCR returns more than one byte");
      if (resp !== {a, ~^a}) viol($sformatf("GETACCCR returns %02h, expected %02h", resp, {a, ~^a}));
    end
    if (nack || more || resp !== {a, ~^a}) begin      // cancel: Sr, 7E/W, STOP
      bus_rstart(); hdr_pp(8'hFC, n2); bus_stop();
    end else begin
      bus_stop(); #(t_handoff);
      active = 0; lg("role given, bus released");
    end
  endtask
  // After give_role: did the new controller make a START in time (CE3)?
  task automatic watch_new_ctrl(input real timeout_ns, output logic ok);
    automatic real t0 = $realtime;
    while (!(sda === 1'b0 && scl === 1'b0) && $realtime - t0 < timeout_ns) #5;
    ok = sda === 1'b0 && scl === 1'b0;
  endtask
  // Take the bus after the peer has passed the role: call it at (or before) the STOP that ends its GETACCCR.
  task automatic become_active(output logic ok);
    automatic real t0 = $realtime;
    ok = 0;
    while (!(scl === 1'b1 && sda === 1'b1) && $realtime - t0 < 20000.0) #1;
    if (scl === 1'b1 && sda === 1'b1) begin
      #10;
      scl_r = 1; t_edge = $realtime; sda_rel(1); busy = 0; in_hdr = 0; active = 1; ok = 1;
      lg("role taken");
      #(t_aval); t_free = $realtime - t_buf;          // no START earlier, tNEWCRLock
    end
  endtask

  // ================================================================== legacy I2C, UM10204, 400 kHz
  task automatic i2c_tx(input logic [7:0] b, output logic nack);
    automatic logic s;
    for (int i = 7; i >= 0; i--) bit_od(b[i], s);
    ack_bit(1, nack);
  endtask
  task automatic i2c_rx(input logic ack, output logic [7:0] b);
    automatic logic s;
    for (int i = 7; i >= 0; i--) begin bit_od(1, s); b[i] = s; end
    bit_od(!ack, s);
  endtask
  // n_ack: number of acknowledged data bytes
  task automatic i2c_write(input logic [6:0] a, input logic [7:0] d[$], output logic nack, output int n_ack);
    automatic logic lost, dn; automatic logic [7:0] got;
    i2c = 1; n_ack = 0;
    bus_start(); hdr_od({a, 1'b0}, nack, lost, got);
    if (lost) begin arb_lost = 1; arb_hdr = got; ctrl_ack(0, 0); nack = 1; end
    if (!nack) foreach (d[i]) begin i2c_tx(d[i], dn); if (dn) break; n_ack++; end
    bus_stop(); i2c = 0;
  endtask
  task automatic i2c_read(input logic [6:0] a, input int n, output logic [7:0] d[$], output logic nack);
    automatic logic lost; automatic logic [7:0] got;
    i2c = 1; d = {};
    bus_start(); hdr_od({a, 1'b1}, nack, lost, got);
    if (lost) begin arb_lost = 1; arb_hdr = got; ctrl_ack(0, 0); nack = 1; end
    if (!nack) for (int i = 0; i < n; i++) begin i2c_rx(i != n - 1, got); d.push_back(got); end
    bus_stop(); i2c = 0;
  endtask
  // ================================================================== one process per heavy task
  // A tool that inlines tasks would copy the whole call tree at every call. The public tasks below hand their
  // arguments to one process each, which runs the body b_<name>. Do not call model tasks from two threads at once.
  logic q_ctrl_ack = 0, k_ctrl_ack = 0; logic ctrl_ack_ack; logic ctrl_ack_more;
  always @(q_ctrl_ack) begin b_ctrl_ack(ctrl_ack_ack, ctrl_ack_more); k_ctrl_ack = q_ctrl_ack; end
  task automatic ctrl_ack(input logic ack, input logic more);
    ctrl_ack_ack = ack; ctrl_ack_more = more; q_ctrl_ack = !q_ctrl_ack; wait (k_ctrl_ack == q_ctrl_ack);
  endtask
  logic q_bus_start = 0, k_bus_start = 0;
  always @(q_bus_start) begin b_bus_start(); k_bus_start = q_bus_start; end
  task automatic bus_start();
    q_bus_start = !q_bus_start; wait (k_bus_start == q_bus_start);
  endtask
  logic q_bus_rstart = 0, k_bus_rstart = 0;
  always @(q_bus_rstart) begin b_bus_rstart(); k_bus_rstart = q_bus_rstart; end
  task automatic bus_rstart();
    q_bus_rstart = !q_bus_rstart; wait (k_bus_rstart == q_bus_rstart);
  endtask
  logic q_bus_stop = 0, k_bus_stop = 0;
  always @(q_bus_stop) begin b_bus_stop(); k_bus_stop = q_bus_stop; end
  task automatic bus_stop();
    q_bus_stop = !q_bus_stop; wait (k_bus_stop == q_bus_stop);
  endtask
  logic q_hdr_od = 0, k_hdr_od = 0; logic [7:0] hdr_od_b; logic hdr_od_nack; logic hdr_od_lost; logic [7:0] hdr_od_got;
  always @(q_hdr_od) begin b_hdr_od(hdr_od_b, hdr_od_nack, hdr_od_lost, hdr_od_got); k_hdr_od = q_hdr_od; end
  task automatic hdr_od(input logic [7:0] b, output logic nack, output logic lost, output logic [7:0] got);
    hdr_od_b = b; q_hdr_od = !q_hdr_od; wait (k_hdr_od == q_hdr_od); nack = hdr_od_nack; lost = hdr_od_lost; got = hdr_od_got;
  endtask
  logic q_hdr_pp = 0, k_hdr_pp = 0; logic [7:0] hdr_pp_b; logic hdr_pp_nack;
  always @(q_hdr_pp) begin b_hdr_pp(hdr_pp_b, hdr_pp_nack); k_hdr_pp = q_hdr_pp; end
  task automatic hdr_pp(input logic [7:0] b, output logic nack);
    hdr_pp_b = b; q_hdr_pp = !q_hdr_pp; wait (k_hdr_pp == q_hdr_pp); nack = hdr_pp_nack;
  endtask
  logic q_wr_bits = 0, k_wr_bits = 0; logic [7:0] wr_bits_d; int wr_bits_n;
  always @(q_wr_bits) begin b_wr_bits(wr_bits_d, wr_bits_n); k_wr_bits = q_wr_bits; end
  task automatic wr_bits(input logic [7:0] d, input int n);
    wr_bits_d = d; wr_bits_n = n; q_wr_bits = !q_wr_bits; wait (k_wr_bits == q_wr_bits);
  endtask
  logic q_wr_byte = 0, k_wr_byte = 0; logic [7:0] wr_byte_d; logic wr_byte_bad;
  always @(q_wr_byte) begin b_wr_byte(wr_byte_d, wr_byte_bad); k_wr_byte = q_wr_byte; end
  task automatic wr_byte(input logic [7:0] d, input logic bad = 0);
    wr_byte_d = d; wr_byte_bad = bad; q_wr_byte = !q_wr_byte; wait (k_wr_byte == q_wr_byte);
  endtask
  logic q_rd_byte = 0, k_rd_byte = 0; logic [7:0] rd_byte_d; logic rd_byte_more; logic rd_byte_stop_it;
  always @(q_rd_byte) begin b_rd_byte(rd_byte_d, rd_byte_more, rd_byte_stop_it); k_rd_byte = q_rd_byte; end
  task automatic rd_byte(output logic [7:0] d, output logic more, input logic stop_it = 0);
    rd_byte_stop_it = stop_it; q_rd_byte = !q_rd_byte; wait (k_rd_byte == q_rd_byte); d = rd_byte_d; more = rd_byte_more;
  endtask
  logic q_wr_payload = 0, k_wr_payload = 0; logic [7:0] wr_payload_d[$];
  always @(q_wr_payload) begin b_wr_payload(wr_payload_d); k_wr_payload = q_wr_payload; end
  task automatic wr_payload(input logic [7:0] d[$]);
    wr_payload_d = d; q_wr_payload = !q_wr_payload; wait (k_wr_payload == q_wr_payload);
  endtask
  logic q_rd_payload = 0, k_rd_payload = 0; int rd_payload_max; logic [7:0] rd_payload_d[$]; logic rd_payload_ended;
  always @(q_rd_payload) begin b_rd_payload(rd_payload_max, rd_payload_d, rd_payload_ended); k_rd_payload = q_rd_payload; end
  task automatic rd_payload(input int max, output logic [7:0] d[$], output logic ended);
    rd_payload_max = max; q_rd_payload = !q_rd_payload; wait (k_rd_payload == q_rd_payload); d = rd_payload_d; ended = rd_payload_ended;
  endtask
  logic q_answer_req = 0, k_answer_req = 0; logic [7:0] answer_req_h; logic answer_req_ack; int answer_req_max; logic [7:0] answer_req_d[$];
  always @(q_answer_req) begin b_answer_req(answer_req_h, answer_req_ack, answer_req_max, answer_req_d); k_answer_req = q_answer_req; end
  task automatic answer_req(input logic [7:0] h, input logic ack, input int max, output logic [7:0] d[$]);
    answer_req_h = h; answer_req_ack = ack; answer_req_max = max; q_answer_req = !q_answer_req; wait (k_answer_req == q_answer_req); d = answer_req_d;
  endtask
  logic q_serve = 0, k_serve = 0; logic serve_ack; int serve_max; real serve_timeout_ns; logic serve_got_any; logic [7:0] serve_hdr; logic [7:0] serve_d[$];
  always @(q_serve) begin b_serve(serve_ack, serve_max, serve_timeout_ns, serve_got_any, serve_hdr, serve_d); k_serve = q_serve; end
  task automatic serve(input logic ack, input int max, input real timeout_ns, output logic got_any, output logic [7:0] hdr, output logic [7:0] d[$]);
    serve_ack = ack; serve_max = max; serve_timeout_ns = timeout_ns; q_serve = !q_serve; wait (k_serve == q_serve); got_any = serve_got_any; hdr = serve_hdr; d = serve_d;
  endtask
  logic q_frame_open = 0, k_frame_open = 0; int frame_open_mode; logic [7:0] frame_open_b; logic frame_open_nack;
  always @(q_frame_open) begin b_frame_open(frame_open_mode, frame_open_b, frame_open_nack); k_frame_open = q_frame_open; end
  task automatic frame_open(input int mode, input logic [7:0] b, output logic nack);
    frame_open_mode = mode; frame_open_b = b; q_frame_open = !q_frame_open; wait (k_frame_open == q_frame_open); nack = frame_open_nack;
  endtask
  logic q_entdaa = 0, k_entdaa = 0; logic [6:0] entdaa_da[$]; int entdaa_n; logic [63:0] entdaa_id[$]; logic entdaa_acked[$];
  always @(q_entdaa) begin b_entdaa(entdaa_da, entdaa_n, entdaa_id, entdaa_acked); k_entdaa = q_entdaa; end
  task automatic entdaa(input logic [6:0] da[$], output int n, output logic [63:0] id[$], output logic acked[$]);
    entdaa_da = da; q_entdaa = !q_entdaa; wait (k_entdaa == q_entdaa); n = entdaa_n; id = entdaa_id; acked = entdaa_acked;
  endtask
  logic q_hdr_restart = 0, k_hdr_restart = 0;
  always @(q_hdr_restart) begin b_hdr_restart(); k_hdr_restart = q_hdr_restart; end
  task automatic hdr_restart();
    q_hdr_restart = !q_hdr_restart; wait (k_hdr_restart == q_hdr_restart);
  endtask
  logic q_hdr_exit = 0, k_hdr_exit = 0;
  always @(q_hdr_exit) begin b_hdr_exit(); k_hdr_exit = q_hdr_exit; end
  task automatic hdr_exit();
    q_hdr_exit = !q_hdr_exit; wait (k_hdr_exit == q_hdr_exit);
  endtask
  logic q_ddr_wr_msg = 0, k_ddr_wr_msg = 0; logic [6:0] ddr_wr_msg_a; logic [6:0] ddr_wr_msg_cmd7; logic [15:0] ddr_wr_msg_w[$]; logic ddr_wr_msg_nack; logic ddr_wr_msg_bad_crc; logic ddr_wr_msg_bad_par;
  always @(q_ddr_wr_msg) begin b_ddr_wr_msg(ddr_wr_msg_a, ddr_wr_msg_cmd7, ddr_wr_msg_w, ddr_wr_msg_nack, ddr_wr_msg_bad_crc, ddr_wr_msg_bad_par); k_ddr_wr_msg = q_ddr_wr_msg; end
  task automatic ddr_wr_msg(input logic [6:0] a, input logic [6:0] cmd7, input logic [15:0] w[$], output logic nack, input logic bad_crc = 0, input logic bad_par = 0);
    ddr_wr_msg_a = a; ddr_wr_msg_cmd7 = cmd7; ddr_wr_msg_w = w; ddr_wr_msg_bad_crc = bad_crc; ddr_wr_msg_bad_par = bad_par; q_ddr_wr_msg = !q_ddr_wr_msg; wait (k_ddr_wr_msg == q_ddr_wr_msg); nack = ddr_wr_msg_nack;
  endtask
  logic q_ddr_rd_msg = 0, k_ddr_rd_msg = 0; logic [6:0] ddr_rd_msg_a; logic [6:0] ddr_rd_msg_cmd7; int ddr_rd_msg_max; logic [15:0] ddr_rd_msg_w[$]; logic ddr_rd_msg_nack; logic ddr_rd_msg_crc_ok; logic ddr_rd_msg_ended;
  always @(q_ddr_rd_msg) begin b_ddr_rd_msg(ddr_rd_msg_a, ddr_rd_msg_cmd7, ddr_rd_msg_max, ddr_rd_msg_w, ddr_rd_msg_nack, ddr_rd_msg_crc_ok, ddr_rd_msg_ended); k_ddr_rd_msg = q_ddr_rd_msg; end
  task automatic ddr_rd_msg(input logic [6:0] a, input logic [6:0] cmd7, input int max, output logic [15:0] w[$], output logic nack, output logic crc_ok, output logic ended);
    ddr_rd_msg_a = a; ddr_rd_msg_cmd7 = cmd7; ddr_rd_msg_max = max; q_ddr_rd_msg = !q_ddr_rd_msg; wait (k_ddr_rd_msg == q_ddr_rd_msg); w = ddr_rd_msg_w; nack = ddr_rd_msg_nack; crc_ok = ddr_rd_msg_crc_ok; ended = ddr_rd_msg_ended;
  endtask
  logic q_bt_tx = 0, k_bt_tx = 0; logic [7:0] bt_tx_b;
  always @(q_bt_tx) begin b_bt_tx(bt_tx_b); k_bt_tx = q_bt_tx; end
  task automatic bt_tx(input logic [7:0] b);
    bt_tx_b = b; q_bt_tx = !q_bt_tx; wait (k_bt_tx == q_bt_tx);
  endtask
  logic q_bt_rx = 0, k_bt_rx = 0; logic [7:0] bt_rx_b;
  always @(q_bt_rx) begin b_bt_rx(bt_rx_b); k_bt_rx = q_bt_rx; end
  task automatic bt_rx(output logic [7:0] b);
    q_bt_rx = !q_bt_rx; wait (k_bt_rx == q_bt_rx); b = bt_rx_b;
  endtask
  logic q_bt_wr_msg = 0, k_bt_wr_msg = 0; logic [6:0] bt_wr_msg_a; logic [7:0] bt_wr_msg_cmd[4]; logic [7:0] bt_wr_msg_d[$]; logic bt_wr_msg_crc32; logic bt_wr_msg_bad_crc; int bt_wr_msg_status;
  always @(q_bt_wr_msg) begin b_bt_wr_msg(bt_wr_msg_a, bt_wr_msg_cmd, bt_wr_msg_d, bt_wr_msg_crc32, bt_wr_msg_bad_crc, bt_wr_msg_status); k_bt_wr_msg = q_bt_wr_msg; end
  task automatic bt_wr_msg(input logic [6:0] a, input logic [7:0] cmd[4], input logic [7:0] d[$], input logic crc32, input logic bad_crc, output int status);
    bt_wr_msg_a = a; bt_wr_msg_cmd = cmd; bt_wr_msg_d = d; bt_wr_msg_crc32 = crc32; bt_wr_msg_bad_crc = bad_crc; q_bt_wr_msg = !q_bt_wr_msg; wait (k_bt_wr_msg == q_bt_wr_msg); status = bt_wr_msg_status;
  endtask
  logic q_bt_rd_msg = 0, k_bt_rd_msg = 0; logic [6:0] bt_rd_msg_a; logic [7:0] bt_rd_msg_cmd[4]; int bt_rd_msg_max; logic bt_rd_msg_crc32; logic [7:0] bt_rd_msg_d[$]; int bt_rd_msg_status;
  always @(q_bt_rd_msg) begin b_bt_rd_msg(bt_rd_msg_a, bt_rd_msg_cmd, bt_rd_msg_max, bt_rd_msg_crc32, bt_rd_msg_d, bt_rd_msg_status); k_bt_rd_msg = q_bt_rd_msg; end
  task automatic bt_rd_msg(input logic [6:0] a, input logic [7:0] cmd[4], input int max, input logic crc32, output logic [7:0] d[$], output int status);
    bt_rd_msg_a = a; bt_rd_msg_cmd = cmd; bt_rd_msg_max = max; bt_rd_msg_crc32 = crc32; q_bt_rd_msg = !q_bt_rd_msg; wait (k_bt_rd_msg == q_bt_rd_msg); d = bt_rd_msg_d; status = bt_rd_msg_status;
  endtask
  logic q_rst_pattern = 0, k_rst_pattern = 0;
  always @(q_rst_pattern) begin b_rst_pattern(); k_rst_pattern = q_rst_pattern; end
  task automatic rst_pattern();
    q_rst_pattern = !q_rst_pattern; wait (k_rst_pattern == q_rst_pattern);
  endtask
endmodule
