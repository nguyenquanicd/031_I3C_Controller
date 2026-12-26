// i3c_ref_tgt : independent I3C target bus functional model (simulation only).
// Written only from MIPI I3C Basic v1.2 (section numbers below refer to it); it shares nothing with any RTL.
// The model reacts to the bus by itself; a bench configures and inspects it through the public variables.
// See i3c_ref_tgt_notes.md for the interface, the readings of unclear clauses and what is not modelled.
`timescale 1ns/1ps

module i3c_ref_tgt #(parameter string NAME = "T0") (
  input  wire  scl, input wire sda,                 // resolved bus lines
  output logic scl_o, output logic scl_oe,          // never driven: no HDR-BT target clocking
  output logic sda_o, output logic sda_oe,          // oe=1: drive o, oe=0: released
  output logic scl_pu, output logic sda_pu          // a target has no pull-ups
);
  // ---------------------------------------------------------------------------------------------- public: common
  logic  en = 0;
  int    n_err = 0;
  string err_q[$];
  bit    verbose = 0;

  // record kinds (rx_kind) and status bits (rx_stat)
  localparam int K_SDR_W = 0, K_SDR_R = 1, K_DDR_W = 2, K_DDR_R = 3, K_BT_W = 4, K_BT_R = 5, K_CCC_B = 6,
                 K_CCC_W = 7, K_CCC_R = 8, K_REQ = 9, K_TRST = 10, K_EXIT = 11, K_ERR = 12, K_DAA = 13;
  localparam int S_NACK = 1, S_ABORT = 2, S_PAR = 4, S_CRC = 8, S_FRAME = 16, S_TERM = 32, S_I2C = 64, S_TIMEOUT = 128;
  int          rx_kind[$], rx_len[$], rx_stat[$];
  logic [63:0] rx_code[$];
  logic [7:0]  rx_data[$];

  // ---------------------------------------------------------------------------------------------- public: identity
  logic [6:0]  sa = 7'h00;  logic sa_vld = 0;       // static address
  logic [47:0] pid = 48'h0; logic [7:0] bcr = 8'h26, dcr = 8'h00;  // BCR: advanced caps, IBI with payload
  logic [6:0]  da = 0;      logic da_vld = 0;       // dynamic address
  logic [6:0]  grp[4];      logic [3:0] grp_vld = 0;
  logic [15:0] mwl = 16'd256, mrl = 16'd256; logic [7:0] ibi_max = 8'd0;   // ibi_max 0: no limit
  logic [7:0]  mxds[6] = '{8'h08, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00};      // maxWr, maxRd, turnaround LSB first, CRHDLY
  int          mxds_len = 2;                        // 2 or 5 bytes
  logic [7:0]  caps[4] = '{8'h09, 8'hF2, 8'h38, 8'h00};                    // GETCAP1..4
  logic [7:0]  stat_vendor = 0; logic [3:0] stat_pend = 0; logic proto_err = 0;   // GETSTATUS fields
  logic [1:0]  act_state = 0;
  logic        ibi_en = 1, crr_en = 1, hj_en = 1;   // ENEC / DISEC
  logic [7:0]  endx_pend = 8'h70, endx_cfg = 8'h70; // ENDXFER 0xF7 byte: received / confirmed with 0xAA
  logic [7:0]  setbuscon[$], deftgts[$];
  int          enttm = 0;                           // last ENTTM mode byte
  int          rstact = -1;                         // pending RSTACT action, -1 none
  logic [7:0]  rst_time[4] = '{8'h00, 8'h00, 8'h00, 8'h00};                // answers to RSTACT 0x81..0x84
  int          n_trst = 0, last_trst = -1;          // reset patterns seen, last action
  logic        role_taken = 0;                      // GETACCCR accepted and STOP seen: this device owns the bus

  // ---------------------------------------------------------------------------------------------- public: knobs
  logic [7:0] tx_data[$];                           // bytes for private, DDR and BT reads
  int   tx_end_after = 0;                           // end a read after this many bytes, 0: when tx_data is empty
  logic nack_empty = 1;                             // NACK a read when tx_data is empty (else return one 0x00)
  int   nack_n = 0;                                 // NACK the next n accesses to an own address
  real  tsco = 8.0;                                 // clock in to data out
  logic bad_crc_next = 0, bad_par_next = 0;         // corrupt the next DDR/BT CRC, next DDR read word parity
  logic daa_wrong_ack = 0;                          // passive NACK of the next assigned address
  logic silent = 0;                                 // never drive, only watch
  logic acccr_ok = 1;                               // accept GETACCCR
  logic hj_dev = 0;                                 // hot-join device: joins DAA only after its own request
  logic ddr_sup = 1, bt_sup = 1;                    // supported HDR modes
  int   wr_term_after = 0;                          // DDR words / BT blocks accepted before asking for the end, 0: never
  int   bt_delay_n = 0;                             // delay bytes before every BT read block
  logic rst_keep_da = 1;                            // peripheral reset keeps the dynamic address
  logic te0_time_rec = 1;                           // optional 60 us recovery from TE0 / TE1
  logic mixed_bus = 0;                              // also check the SCL high maximum

  // ---------------------------------------------------------------------------------------------- public: checks
  logic chk_od = 1, chk_pp = 1, chk_first = 1, chk_cond = 1, chk_su = 1, chk_hd = 1, chk_proto = 1, chk_par = 1,
        chk_addr = 1, chk_ccc = 1, chk_pat = 1, chk_hdr = 1;
  real t_low_od = 200.0;                            // Table 49 tLOW_OD min
  real t_high_first = 200.0;                        // Table 49 SCL high of the first broadcast address
  real t_low = 32.0, t_high = 32.0, t_per = 77.5;   // Table 50 tDIG_L, tDIG_H, 1 / fSCL max
  real t_high_mixed = 45.0;                         // Table 50 tDIG_H_MIXED max
  real t_su = 3.0, t_hd = 3.0;                      // Table 50 tSU_PP, tHD_PP with ideal edges
  real t_cas = 38.4, t_cbp = 19.2, t_casr = 38.4, t_cbsr = 19.2, t_free = 38.4;   // Tables 49 / 50
  real t_aval = 1000.0, t_idle = 200000.0;          // Table 49 bus available, bus idle
  real t_rd_giveup = 150000.0, t_te0 = 60000.0;     // 4.3.2 stalled read, 4.3.8.1 TE0 recovery
  localparam real EPS = 0.02;

  // ---------------------------------------------------------------------------------------------- internal state
  typedef enum {M_SDR, M_ERR, M_IGN, M_DDR, M_BT} mode_t;
  typedef enum {P_IDLE, P_HDR, P_WAIT, P_CODE, P_DATA, P_READ, P_DAA} st_t;
  typedef enum {D_CMD, D_WR, D_RD, D_CRCW, D_CRCR, D_WAIT} dst_t;
  typedef enum {B_HDR, B_TC, B_DAT, B_CRC, B_WAIT} bst_t;
  mode_t mode = M_SDR; st_t st = P_IDLE, nxt = P_WAIT; dst_t dst = D_WAIT; bst_t bst = B_WAIT;

  logic sda_q = 1;                                  // SDA 2 ps late: a change together with an SCL edge counts as after it
  real  t_rise = -1e6, t_fall = -1e6, t_sda = -1e6, t_stop = -1e6, t_start = -1e6, t_hi = 0;
  logic busy = 0, is_sr = 0, first_hdr = 1, cond_new = 0, idle_seen = 0;
  int   n = 0;                                      // SCL rises in the current 9-bit unit
  logic [8:0] sh = 0;
  logic my_ack = 0, drv_on = 0, drv_b = 0;          // what this target drives now
  // open segment
  logic sg_open = 0; int sg_kind = 0, sg_stat = 0; logic [63:0] sg_code = 0; logic [7:0] sg_d[$];
  // CCC
  logic ccc_on = 0, ccc_dir = 0, ccc_pre = 0, has_db = 0, daa_on = 0, acccr_done = 0; logic [7:0] ccc = 0, db = 0; int pre_n = 0;
  // read engine
  logic rd_tx = 0, rd_t = 0; logic [7:0] rd_q[$], rd_byte = 0; int rd_cnt = 0;
  // requests: 1 IBI, 2 controller role, 3 hot-join
  int   rq_kind = 0, rq_lost = 0; logic rq_act = 0, rq_acked = 0, arb = 0, was_arb = 0, own_pull = 0, hj_sent = 0;
  logic [7:0] rq_byte = 0, rq_pay[$]; event rq_done;
  // patterns seen while SCL is low, counted from the first SDA fall
  int   nt = 0, arm = 0; real t_nt = 0, iv_min = 1e9; logic need_stop = 0, trst_esc = 0;
  // HDR
  int   k = 0, bi = 0, nw = 0; logic first_w = 0, crc_seen = 0, ab = 0, termd = 0, p1 = 0, more = 0, dly_ok = 0, last = 0, acc = 0;
  logic [19:0] w = 0; logic [4:0] c5 = 0; logic [9:0] crcw = 0; logic c5bad = 0;
  logic [7:0] hb[6], cb[6], by = 0, tc = 0, blk[$]; logic [31:0] c32 = 0; int blen = 0, dly = 0; logic is32 = 0, rdir = 0;

  initial begin
    verbose = $test$plusargs("REFLOG");
    scl_o = 0; scl_oe = 0; sda_o = 0; sda_oe = 0; scl_pu = 0; sda_pu = 0;
  end

  // ---------------------------------------------------------------------------------------------- helpers
  task automatic viol(string msg);
    n_err++; err_q.push_back(msg); $display("REF-TGT VIOLATION @%0t %s: %s", $realtime, NAME, msg);
  endtask
  task automatic log(string msg); if (verbose) $display("REFLOG @%0t %s %s", $realtime, NAME, msg); endtask
  task automatic chkmin(input logic on, input real got, input real lim, input string what);
    if (on && got < lim - EPS) viol($sformatf("%s %0.2f ns, minimum %0.2f ns", what, got, lim));
  endtask
  task automatic drv(input logic b);                // drive b after tSCO
    if (en && !silent) begin drv_on = 1; drv_b = b; sda_o <= #(tsco) b; sda_oe <= #(tsco) 1'b1; end
  endtask
  task automatic rel();                             // release after tSCO
    if (drv_on || sda_oe) begin drv_on = 0; sda_oe <= #(tsco) 1'b0; end
  endtask
  task automatic rec(input int kind, input logic [63:0] code, input int stat, input logic [7:0] d[$]);
    rx_kind.push_back(kind); rx_code.push_back(code); rx_stat.push_back(stat); rx_len.push_back(d.size());
    foreach (d[i]) rx_data.push_back(d[i]);
    log($sformatf("record kind %0d code %h stat %0h len %0d", kind, code, stat, d.size()));
  endtask
  task automatic err(input int num);                // 0..6 TE0..TE6, 16..18 DDR and 32..34 BT framing / parity / CRC
    logic [7:0] e[$]; rec(K_ERR, 64'(num), 0, e);
  endtask
  task rx_clear(); rx_kind = {}; rx_code = {}; rx_len = {}; rx_stat = {}; rx_data = {}; endtask
  task power_on();                                  // state after a power cycle or a whole target reset
    da_vld = 0; grp_vld = 0; ibi_en = 1; crr_en = 1; hj_en = 1; act_state = 0; proto_err = 0; mwl = 256; mrl = 256;
    ibi_max = 0; endx_pend = 8'h70; endx_cfg = 8'h70; rstact = -1; trst_esc = 0; enttm = 0; role_taken = 0; hj_sent = 0;
    mode = M_SDR; st = (busy ? P_WAIT : P_IDLE); sg_open = 0; ccc_on = 0; daa_on = 0; arb = 0; arm = 0; first_hdr = !hj_dev;
    drv_on = 0; sda_oe <= 0;
  endtask

  function automatic logic grp_hit(input logic [6:0] a);
    grp_hit = 0; for (int i = 0; i < 4; i++) if (grp_vld[i] && grp[i] == a) grp_hit = 1;
  endfunction
  function automatic logic one_bit_7e(input logic [6:0] a);   // addresses one bit away from the broadcast address
    return a inside {7'h3E, 7'h5E, 7'h6E, 7'h76, 7'h7A, 7'h7C, 7'h7F};
  endfunction
  // CRC-5 of 6.2.3.6: x^5 + x^2 + 1, start 1F, payload bits MSB first
  function automatic logic [4:0] crc5(input logic [4:0] c, input logic [15:0] d);
    for (int i = 15; i >= 0; i--) c = {c[3:0], 1'b0} ^ ((c[4] ^ d[i]) ? 5'h05 : 5'h00);
    return c;
  endfunction
  // CRC-16 (8005) and CRC-32 (04C11DB7) of 6.4.3.3.3: start all ones, bits LSB first, no final inversion
  function automatic logic [31:0] crcbt(input logic [31:0] c, input logic [7:0] d, input logic use32);
    c ^= 32'(d);
    repeat (8) c = (c >> 1) ^ (c[0] ? (use32 ? 32'hEDB88320 : 32'h0000A001) : 32'h0);
    return c;
  endfunction
  function automatic logic [1:0] par2(input logic [15:0] d);  // DDR PA1 = odd bits, PA0 = even bits ^ 1 (6.2.3.2)
    return {^(d & 16'hAAAA), ~^(d & 16'h5555)};
  endfunction
  function automatic logic tx_more(input int sent);
    return tx_data.size() > 0 && (tx_end_after == 0 || sent < tx_end_after);
  endfunction

  // ---------------------------------------------------------------------------------------------- CCC actions (4.3.7)
  task automatic need_len(input int lo, input int hi);
    if (chk_ccc && (sg_d.size() < lo || (hi >= 0 && sg_d.size() > hi)))
      viol($sformatf("CCC %h framing: %0d data bytes, expected %0d..%0d", ccc, sg_d.size(), lo, hi));
  endtask
  task automatic set_addr_chk(input logic [7:0] b, input string what);
    if (chk_addr && (b[0] || b[7:1] < 8 || b[7:1] == 7'h7E || one_bit_7e(b[7:1])))
      viol($sformatf("%s assigns illegal address byte %h", what, b));
  endtask
  task automatic apply_ccc();                       // executed at the Sr or STOP that ends the segment
    logic [7:0] b0, b1; logic [6:0] ga; int slot;
    b0 = sg_d.size() > 0 ? sg_d[0] : 8'h00; b1 = sg_d.size() > 1 ? sg_d[1] : 8'h00; ga = sg_code[38:32];
    case (ccc)
      8'h00, 8'h80: begin need_len(1, 1); if (b0[0]) ibi_en = 1; if (b0[1]) crr_en = 1; if (b0[3]) hj_en = 1; end
      8'h01, 8'h81: begin need_len(1, 1); if (b0[0]) ibi_en = 0; if (b0[1]) crr_en = 0; if (b0[3]) hj_en = 0; end
      8'h02, 8'h03, 8'h04, 8'h05, 8'h82, 8'h83, 8'h84, 8'h85: begin need_len(0, 0); act_state = 2'(ccc[2:0] - 3'd2); end
      8'h06: begin need_len(0, 0); da_vld = 0; grp_vld = 0; end
      8'h08: begin deftgts = sg_d;
               if (chk_ccc && sg_d.size() != 5 + 4 * int'(b0) && (b0 == 0 || sg_d.size() != 1 + 4 * int'(b0)))
                 viol($sformatf("DEFTGTS count %0d does not fit %0d bytes", b0, sg_d.size())); end
      8'h09, 8'h89: begin need_len(2, 2); if (sg_d.size() >= 2) mwl = {b0, b1}; end
      8'h0A, 8'h8A: begin need_len(2, 3); if (sg_d.size() >= 2) mrl = {b0, b1}; if (sg_d.size() >= 3) ibi_max = sg_d[2]; end
      8'h0B: begin need_len(1, 1); enttm = b0; end
      8'h0C: begin need_len(1, -1); setbuscon = sg_d; end
      8'h12, 8'h92: begin
        if (has_db && db == 8'hF7) begin need_len(1, 1); if (sg_d.size() >= 1) endx_pend = b0; end
        if (has_db && db == 8'hAA && (ccc == 8'h12 || b0 == 8'hAA)) endx_cfg = endx_pend; end
      8'h29: begin need_len(0, 0); if (sa_vld && !da_vld) begin da = sa; da_vld = 1; end end
      8'h2A, 8'h9A: begin need_len(0, 0); if (!has_db) begin if (chk_ccc) viol("RSTACT without defining byte"); end
                          else if (db <= 4) begin rstact = int'(db); trst_esc = 0; end end
      8'h2C: grp_vld = 0;
      8'h9C: if (ga == da) grp_vld = 0; else for (int i = 0; i < 4; i++) if (grp[i] == ga) grp_vld[i] = 0;
      8'h87, 8'h88: begin need_len(1, 1); if (sg_d.size() >= 1) begin
                 if (ga != 7'h01) set_addr_chk(b0, ccc == 8'h87 ? "SETDASA" : "SETNEWDA"); da = b0[7:1]; da_vld = 1; end end
      8'h9B: begin need_len(1, 1); if (sg_d.size() >= 1 && !grp_hit(b0[7:1])) begin
                 set_addr_chk(b0, "SETGRPA"); slot = -1;
                 for (int i = 0; i < 4; i++) if (!grp_vld[i] && slot < 0) slot = i;
                 if (slot >= 0) begin grp[slot] = b0[7:1]; grp_vld[slot] = 1; end end end
      default: ;
    endcase
  endtask
  // Data of a direct read CCC; 0 = not supported, NACK
  function automatic logic get_ok();
    logic cc; logic nodb; logic [7:0] lsb;
    lsb = {act_state, proto_err, 1'b0, stat_pend};       // GETSTATUS low byte, format 1
    rd_q = {}; cc = bcr[7:6] == 2'b01; nodb = !has_db || db == 0;
    case (ccc)
      8'h8B: rd_q = {mwl[15:8], mwl[7:0]};
      8'h8C: begin rd_q = {mrl[15:8], mrl[7:0]}; if (bcr[2]) rd_q.push_back(ibi_max); end
      8'h8D: rd_q = {pid[47:40], pid[39:32], pid[31:24], pid[23:16], pid[15:8], pid[7:0]};
      8'h8E: rd_q = {bcr};
      8'h8F: rd_q = {dcr};
      8'h90: if (nodb) rd_q = {stat_vendor, lsb};
             else if (db == 8'h91 && cc) rd_q = {8'h00, 8'h00};
      8'h91: if (cc && acccr_ok) rd_q = {{da, ~^da}};
      8'h94: if (nodb) for (int i = 0; i < mxds_len; i++) rd_q.push_back(mxds[i]);
             else if (db == 8'h91 && cc) rd_q = {mxds[5]};
      8'h95: if (nodb) begin for (int i = 0; i < 4; i++) rd_q.push_back(caps[i]); end
             else if (db == 8'h5A) rd_q = {8'hA5, 8'h5A, 8'hA5, 8'h5A};
             else if (db == 8'h91 && cc) rd_q = {8'h00, 8'h00};
      8'h92: if (has_db && db == 8'hF7) rd_q = {endx_pend}; else if (has_db && db == 8'hAA) rd_q = {endx_cfg};
      8'h9A: if (has_db && db >= 8'h81 && db <= 8'h84) rd_q = {rst_time[2'(db - 8'h81)]};
      default: ;
    endcase
    return rd_q.size() > 0;
  endfunction
  function automatic logic set_ok(input logic to_grp);
    case (ccc)
      8'h80, 8'h81, 8'h82, 8'h83, 8'h84, 8'h85, 8'h89, 8'h8A: return 1;
      8'h92: return has_db && db inside {8'hF7, 8'hAA};
      8'h9A: return has_db && db <= 4 && !to_grp;
      8'h9B: return !to_grp && grp_vld != 4'hF;
      8'h88: return !to_grp;
      8'h9C: return 1;
      default: return 0;
    endcase
  endfunction
  function automatic logic is_get(input logic [7:0] c);
    return c inside {[8'h8B:8'h91], 8'h94, 8'h95, 8'h99};
  endfunction
  function automatic logic is_set(input logic [7:0] c);
    return c inside {[8'h80:8'h8A], 8'h93, 8'h96, 8'h98, 8'h9B, 8'h9C};
  endfunction

  // ---------------------------------------------------------------------------------------------- segments
  task automatic seg(input int kind, input logic [63:0] code, input int stat);
    sg_open = 1; sg_kind = kind; sg_code = code; sg_stat = stat; sg_d = {};
  endtask
  task automatic seg_close();
    if (sg_open) begin
      sg_open = 0;
      if (sg_kind == K_DDR_W && sg_d.size() > 0 && !crc_seen && (sg_stat & ~S_TERM) == 0 && !(termd && endx_cfg[7:6] != 2'b01)) begin
        sg_stat |= S_FRAME; if (chk_hdr) viol("DDR write ended without CRC word"); err(16); end
      if (sg_kind == K_BT_W && nw > 0 && !crc_seen && sg_stat == 0) begin
        sg_stat |= S_FRAME; if (chk_hdr) viol("BT write ended without CRC block"); err(32); end
      if (sg_kind == K_REQ) begin rec(sg_kind, sg_code, sg_stat, sg_d); if (rq_act) begin rq_act = 0; ->rq_done; end end
      else begin
        if ((sg_kind == K_CCC_B || sg_kind == K_CCC_W) && (sg_stat & (S_NACK | S_PAR)) == 0) apply_ccc();
        rec(sg_kind, sg_code, sg_stat, sg_d);
      end
    end
  endtask

  // ---------------------------------------------------------------------------------------------- SDR: START, STOP
  task automatic on_start();
    if (mode != M_SDR) return;
    is_sr = busy; cond_new = 1;
    // Legal places: idle, the first SCL high of a unit, or the T-bit / NACK high of the ninth clock
    if (chk_proto && busy && !(n <= 1 || (n == 9 && (st == P_READ || st == P_HDR || st == P_WAIT))) && arm == 0 && st != P_WAIT)
      viol($sformatf("START inside a byte after %0d clocks", n));
    if (chk_proto && need_stop && arm == 0) viol("HDR exit pattern not followed by STOP");
    if (busy) chkmin(chk_cond, $realtime - t_rise, t_cbsr, "tCBSr SCL rise to repeated START");
    else      chkmin(chk_cond, $realtime - t_stop, t_free, "bus free time STOP to START");
    if (st == P_READ && sg_open && (n < 9 || rd_t)) sg_stat |= S_ABORT;
    seg_close();
    log(is_sr ? "Sr" : "S");
    if (ccc_pre && !is_sr) ccc_on = 0;
    acccr_done = 0;                                 // 4.3.7.3.16: only a STOP right after GETACCCR passes the role
    busy = 1; st = P_HDR; n = 0; sh = 0; my_ack = 0; t_start = $realtime;
    was_arb = 0; arb = !is_sr && rq_ready(); own_pull = own_pull && arb;
    if (arm == 1) arm = 2; else arm = 0;
    if (!own_pull) rel();
  endtask
  task automatic on_stop();
    int act; logic [7:0] e[$];
    if (mode != M_SDR) return;
    if (chk_proto && busy && !(n <= 1 || (n == 9 && st == P_READ)) && st != P_WAIT && arm == 0)
      viol($sformatf("STOP inside a byte after %0d clocks", n));
    chkmin(chk_cond && busy, $realtime - t_rise, t_cbp, "tCBP SCL rise to STOP");
    if (st == P_READ && sg_open && (n < 9 || rd_t)) sg_stat |= S_ABORT;
    seg_close();
    log("P");
    if (acccr_done) begin role_taken = 1; log("controller role taken"); end
    acccr_done = 0; busy = 0; st = P_IDLE; n = 0; ccc_on = 0; daa_on = 0; ccc_dir = 0; need_stop = 0; arb = 0; t_stop = $realtime;
    rel();
    if (arm == 2) begin                             // 4.3.10.2.4: target reset pattern complete
      act = rstact >= 0 ? rstact : (trst_esc ? 2 : 1); trst_esc = rstact < 0; n_trst++; last_trst = act;
      rec(K_TRST, 64'(act), 0, e);
      if (act == 2) begin power_on(); first_hdr = 0; end else if (act == 1) begin rstact = -1; proto_err = 0; if (!rst_keep_da) begin da_vld = 0; grp_vld = 0; end end
      rstact = -1;
    end
    arm = 0;
  endtask
  function automatic logic rq_ready();
    if (!rq_act || !en || silent || role_taken) return 0;
    case (rq_kind)
      1: return da_vld && ibi_en && bcr[1];
      2: return da_vld && crr_en && bcr[7:6] == 2'b01;
      default: return !da_vld && hj_en && !hj_sent && idle_seen;
    endcase
  endfunction

  // Header complete (eight bits): decide the ninth bit
  task automatic decide();
    logic [6:0] a; logic r, own, g, i2c; int m;
    a = sh[7:1]; r = sh[0]; nxt = P_WAIT; my_ack = 0; first_hdr = 0; m = 0;
    if (was_arb && !arb) rq_lost++;
    if (arb) begin rel(); return; end               // this target owns the header, the controller answers
    g = grp_hit(a); own = da_vld && (a == da); i2c = !da_vld && sa_vld && a == sa;
    if (chk_addr && a < 8 && !(a == 7'h02 && !r && !is_sr) && !(a == 7'h01 && ccc_dir && ccc == 8'h87))
      viol($sformatf("reserved address %h in a header", a));
    if (chk_addr && one_bit_7e(a)) viol($sformatf("reserved address %h (one bit from 7E) in a header", a));
    if (role_taken || silent || !en) begin rel(); return; end
    if (daa_on) begin                               // 4.3.4.2
      if (a == 7'h7E && r) begin if (!da_vld && !(hj_dev && !hj_sent)) begin my_ack = 1; nxt = P_DAA; end end
      else begin if (chk_ccc) viol($sformatf("header %h in ENTDAA instead of 7E/R", sh[7:0])); if (!da_vld) err(4); end
    end else if (a == 7'h7E && !r) begin ccc_on = 0; ccc_dir = 0; my_ack = 1; nxt = P_CODE; end
    else if (da_vld && (a == 7'h7E || (!r && one_bit_7e(a)))) begin
      err(0); proto_err = 1; mode = M_ERR; rel(); return; end                     // TE0
    else if (ccc_on && ccc_dir && is_sr) begin      // direct CCC segment, 4.3.7.2
      if (chk_ccc && ccc_pre && pre_n > 1) viol($sformatf("direct CCC %h with %0d bytes before Sr", ccc, pre_n));
      ccc_pre = 0;
      if (ccc == 8'h87 && !da_vld && !r && ((sa_vld && a == sa) || a == 7'h01)) m = 1;
      else if ((own || (g && !r)) && ccc != 8'h87) begin
        m = 2;
        if (r ? is_set(ccc) : is_get(ccc)) err(5);  // TE5: wrong direction
        else if (r ? get_ok() : set_ok(g)) m = 1;
      end else if (own) m = 2;
      if (m == 1 && nack_n > 0) begin nack_n--; m = 2; end
      if (m != 0) seg(r ? K_CCC_R : K_CCC_W, {24'h0, r, a, 15'h0, has_db, db, ccc}, m == 2 ? S_NACK : 0);
      if (m == 1) begin my_ack = 1; nxt = r ? P_READ : P_DATA; rd_tx = 0; rd_cnt = 0; end
    end else if (own || i2c || (g && !r)) begin     // private transfer
      m = (nack_n > 0) || (r && nack_empty && tx_data.size() == 0) ? 2 : 1;
      if (nack_n > 0) nack_n--;
      seg(r ? K_SDR_R : K_SDR_W, {24'h0, r, a, 32'h0}, (m == 2 ? S_NACK : 0) | (i2c ? S_I2C : 0));
      if (m == 1) begin my_ack = 1; nxt = r ? P_READ : P_DATA; rd_tx = 1; rd_cnt = 0; end
    end
    if (my_ack) drv(0); else rel();
  endtask

  task automatic code_byte();                       // CCC code received with its T-bit
    logic [7:0] c; c = sh[8:1];
    if (^sh != 1) begin                             // TE1
      if (chk_par) viol($sformatf("CCC code %h with wrong parity", c)); err(1); proto_err = 1; if (da_vld) mode = M_ERR; else st = P_WAIT; return; end
    ccc_on = 1; ccc = c; ccc_dir = c[7]; ccc_pre = c[7]; has_db = 0; db = 0; pre_n = 0; daa_on = (c == 8'h07);
    if (!ccc_dir) seg(K_CCC_B, 64'(c), 0);
    log($sformatf("CCC %h", c));
  endtask
  task automatic data_byte();                       // write data byte with its ninth bit
    logic [7:0] d; d = sh[8:1];
    if ((sg_stat & S_I2C) != 0) begin sg_d.push_back(d); return; end
    if (^sh != 1) begin                             // TE2
      if (chk_par) viol($sformatf("write data %h with wrong parity", d)); err(2); proto_err = 1; sg_stat |= S_PAR; st = P_WAIT; return; end
    if (ccc_on && ccc_pre) begin if (pre_n == 0) begin db = d; has_db = 1; end pre_n++; end
    else if (sg_kind == K_CCC_B && ccc inside {8'h12, 8'h28, 8'h2A} && !has_db) begin db = d; has_db = 1; sg_code[16:8] = {1'b1, d}; end
    else sg_d.push_back(d);
  endtask

  // ---------------------------------------------------------------------------------------------- SDR: clock edges
  wire [63:0] id = {pid, bcr, dcr};
  task automatic sdr_rise(input logic b);
    logic od; logic [7:0] e[$];
    if (busy && st != P_IDLE) begin
      od = (st == P_HDR && (!is_sr || n == 8)) || (st == P_DAA && (n < 64 || n == 72));
      if (od && !(b && $realtime - t_sda >= t_su)) chkmin(chk_od, $realtime - t_fall, t_low_od, "tLOW_OD SCL low in open drain");
    end
    n++; sh = {sh[7:0], b};
    case (st)
      P_HDR: begin
        if (arb && n <= 8 && rq_byte[8 - n] && !b) begin arb = 0; was_arb = 1; end        // arbitration lost
        if (n == 9 && arb) begin                    // answer to our request
          rq_acked = !b; log($sformatf("request %h %s", rq_byte, b ? "NACK" : "ACK"));
          seg(K_REQ, 64'(rq_byte), b ? S_NACK : 0); nxt = P_WAIT; arb = 0; own_pull = 0;
          if (!b && rq_kind == 3) hj_sent = 1;
          if (!b && rq_kind == 1 && bcr[2] && rq_pay.size() > 0) begin
            drv(0); nxt = P_READ; rd_tx = 0; rd_cnt = 0; rd_q = rq_pay;                   // take over the ACK low
          end else seg_close();
        end else if (n == 9 && my_ack && (nxt inside {P_CODE, P_DATA})) rel();            // 4.3.2: write hand-off
      end
      P_CODE: if (n == 9) code_byte();
      P_DATA: if (n == 9) begin data_byte(); if (drv_on) rel(); end
      P_READ: begin
        if (n <= 8 && drv_on && b != drv_b) begin err(6); sg_stat |= S_FRAME; rel(); st = P_WAIT; end    // TE6
        if (n == 9) begin
          if ((sg_stat & S_I2C) != 0) rd_t = !b && tx_data.size() > 0;   // I2C: the controller acknowledges
          else begin rel(); if (!rd_t) read_done(); end
        end
      end
      P_DAA: begin
        if (n <= 64 && id[64 - n] && !b) begin rel(); st = P_WAIT; log("DAA arbitration lost"); end
        if (n == 73) begin
          rel(); if (my_ack) begin da = sh[8:2]; da_vld = 1; e.push_back({1'b0, da}); rec(K_DAA, 64'(da), 0, e); end end
      end
      default: ;
    endcase
  endtask
  task automatic read_done();                       // last byte of a read left completely
    if (sg_kind == K_CCC_R && ccc == 8'h90) begin proto_err = 0; trst_esc = 0; end
    if (sg_kind == K_CCC_R && ccc == 8'h91) acccr_done = 1;
  endtask
  task automatic sdr_fall();
    if (n == 9 && st != P_DAA) begin                // unit boundary
      n = 0;
      case (st)
        P_HDR:  st = nxt;
        P_CODE: begin
          if (ccc[7:3] == 5'b00100) begin           // ENTHDR0..7
            seg_close(); ccc_on = 0; k = 0; bi = 0;
            mode = (ccc == 8'h20 && ddr_sup) ? M_DDR : (ccc == 8'h23 && bt_sup) ? M_BT : M_IGN;
            dst = D_CMD; bst = B_HDR; st = P_WAIT; return;
          end
          st = P_DATA;
        end
        P_READ: if (!rd_t || (!sda_q && (sg_stat & S_I2C) == 0)) begin if (rd_t) sg_stat |= S_ABORT; st = P_WAIT; rel(); if (sg_kind == K_REQ) seg_close(); end
        default: ;
      endcase
    end
    case (st)
      P_HDR: if (n < 8) begin if (arb && !rq_byte[7 - n]) drv(0); else rel(); own_pull = 0; end else if (n == 8) decide();
      P_DATA: if (n == 8 && (sg_stat & S_I2C) != 0 && sg_open) drv(0);
      P_READ:
        if (n < 8) begin
          if (n == 0) begin
            if (rd_tx) rd_byte = tx_data.size() > 0 ? tx_data.pop_front() : 8'h00;
            else       rd_byte = rd_q.pop_front();
            rd_cnt++;
          end
          if ((sg_stat & S_I2C) != 0 && rd_byte[7 - n]) rel(); else drv(rd_byte[7 - n]);
        end else begin
          sg_d.push_back(rd_byte);
          if ((sg_stat & S_I2C) != 0) rel();
          else begin
            if (rd_tx)                  rd_t = tx_more(rd_cnt) && rd_cnt < int'(mrl);
            else if (sg_kind == K_REQ)  rd_t = rd_q.size() > 0 && (ibi_max == 0 || rd_cnt < int'(ibi_max));
            else                        rd_t = rd_q.size() > 0;
            drv(rd_t);
          end
        end
      P_DAA:
        if (n < 64) begin if (id[63 - n]) rel(); else drv(0); end
        else if (n == 64) begin rel(); my_ack = 0; end
        else if (n == 72) begin
          my_ack = sh[0] == ~^sh[7:1];              // TE3 when the parity is wrong
          if (!my_ack) begin err(3); if (chk_par) viol("ENTDAA address with wrong parity"); end
          else set_addr_chk({sh[7:1], 1'b0}, "ENTDAA");
          if (daa_wrong_ack) begin my_ack = 0; daa_wrong_ack = 0; end
          if (my_ack) drv(0);
        end else if (n == 73) begin n = 0; st = P_WAIT; end
      default: ;
    endcase
  endtask

  // ---------------------------------------------------------------------------------------------- HDR-DDR (6.2)
  task automatic hdr_err(input int num, input int stat, input string msg, input logic on);
    err(num); sg_stat |= stat; proto_err = 1; rel(); dst = D_WAIT; bst = B_WAIT; if (on) viol(msg);
  endtask
  task automatic ddr_load();                        // next read word into w[17:0] = payload, parity
    logic [15:0] d;
    d[15:8] = tx_data.size() > 0 ? tx_data.pop_front() : 8'h00; d[7:0] = tx_data.size() > 0 ? tx_data.pop_front() : 8'h00;
    rd_cnt += 2; c5 = crc5(c5, d); w = {2'b11, d, par2(d) ^ {1'b0, bad_par_next}}; bad_par_next = 0;
    sg_d.push_back(d[15:8]); sg_d.push_back(d[7:0]);
  endtask
  task automatic ddr_edge(input logic rise, input logic b);
    logic [15:0] d; logic [6:0] a; logic r, hit;
    if (dst != D_WAIT && rise != !k[0]) begin hdr_err(16, S_FRAME, "DDR edge order lost", chk_hdr); return; end
    if ((dst == D_RD || dst == D_CRCR) && drv_on && b != drv_b) begin
      hdr_err(16, S_FRAME, "DDR read data on SDA differs from the target output", 0); return; end
    case (dst)
      D_CMD: begin
        w = {w[18:0], b};
        if (k == 19) begin
          d = w[17:2]; r = d[15]; a = d[7:1]; hit = da_vld && (a == da || (grp_hit(a) && !r)) && !silent && !role_taken;
          if (w[19:18] != 2'b01) begin hdr_err(16, 0, $sformatf("DDR command preamble %b", w[19:18]), chk_hdr); return; end
          if (w[1:0] != par2(d)) begin hdr_err(17, 0, $sformatf("DDR command %h with wrong parity", d), chk_par); return; end
          if (chk_hdr && !w[0]) viol("DDR command parity adjust bit does not make PA0 one");
          if (a == 7'h7E) begin mode = M_IGN; return; end                                 // CCC in DDR is not supported
          dst = D_WAIT; k = -1;
          if (hit) begin
            c5 = crc5(5'h1F, d); nw = 0; rd_cnt = 0; first_w = 1; crc_seen = 0; ab = 0; termd = 0;
            if (nack_n > 0 || (r && nack_empty && tx_data.size() == 0)) begin
              if (nack_n > 0) nack_n--;
              seg(r ? K_DDR_R : K_DDR_W, {24'h0, r, a, 24'h0, d[15:8]}, S_NACK);
            end else begin seg(r ? K_DDR_R : K_DDR_W, {24'h0, r, a, 24'h0, d[15:8]}, 0); dst = r ? D_RD : D_WR; end
          end
        end
      end
      D_WR: begin
        w = {w[18:0], b};
        if (k == 0) begin
          p1 = b;
          if (first_w) begin if (!b) begin hdr_err(16, S_FRAME, "DDR SDA not parked high for the target ACK", chk_hdr); return; end drv(0); end
          else if (b && wr_term_after > 0 && nw >= wr_term_after && !endx_cfg[5]) begin drv(0); termd = 1; end
        end else if (k == 1) begin
          rel();
          if (first_w) first_w = 0;
          else if (p1 && !b) begin                  // ended by a target
            termd = 1; sg_stat |= S_TERM; dst = endx_cfg[7:6] == 2'b01 ? D_CRCW : D_WAIT; end
          else if (!p1 && b) dst = D_CRCW;
          else if (!p1) begin hdr_err(16, S_FRAME, "DDR data preamble 00", chk_hdr); return; end
        end else if (k == 19) begin
          d = w[17:2]; k = -1; nw++;
          if (w[1:0] != par2(d)) begin hdr_err(17, S_PAR, $sformatf("DDR data %h with wrong parity", d), chk_par); return; end
          c5 = crc5(c5, d); sg_d.push_back(d[15:8]); sg_d.push_back(d[7:0]);
        end
      end
      D_CRCW: begin
        w = {w[18:0], b};
        if (k == 10) begin
          crc_seen = 1; dst = D_WAIT;
          if (w[8:5] != 4'hC) begin hdr_err(16, S_FRAME, $sformatf("DDR CRC token %h", w[8:5]), chk_hdr); return; end
          if (w[4:0] != c5) begin hdr_err(18, S_CRC, $sformatf("DDR CRC %h, expected %h", w[4:0], c5), chk_hdr); return; end
        end
      end
      D_RD: begin                                   // after edge k the bit for edge k+1 is driven
        if (k == 0) begin
          if (first_w) begin if (!b) begin hdr_err(16, S_FRAME, "DDR SDA not parked high for the target ACK", chk_hdr); return; end drv(0); more = 1; end
          else if (more) rel(); else drv(1);
        end else if (k == 1) begin
          if (first_w || (more && b)) begin first_w = 0; ddr_load(); drv(w[17]); end
          else begin
            crcw = {4'hC, c5 ^ {4'h0, bad_crc_next}, 1'b1}; bad_crc_next = 0; ab = more; dst = D_CRCR;
            if (ab) begin sg_stat |= S_ABORT; rel(); if (endx_cfg[7:6] != 2'b01) dst = D_WAIT; end else drv(crcw[9]);
          end
        end else if (k == 19) begin k = -1; more = tx_more(rd_cnt); drv(more); end
        else drv(w[18 - k]);
      end
      D_CRCR:                                       // 6.2.3.4.5.2: after an abort the controller sends the token's 110
        if (k == 11) begin rel(); dst = D_WAIT; end
        else if (!ab || k >= 4) drv(crcw[10 - k]);
      default: ;
    endcase
    k++;
  endtask

  // ---------------------------------------------------------------------------------------------- HDR-BT, one lane (6.4)
  function automatic logic [7:0] tcbyte(input logic [7:0] x);  // parity adjustment, bits 2 and 7:4
    x[3] = 1'b1 ^ x[2] ^ (^x[7:4]); return x;
  endfunction
  task automatic bt_block();                        // plan the next read block and park SDA high for it
    int rem; rem = tx_data.size();
    if (tx_end_after > 0 && tx_end_after - rd_cnt < rem) rem = tx_end_after - rd_cnt;
    last = rem <= 32; blen = last ? rem : 32; if (blen < 1) blen = 1; bst = B_TC; drv(1);
  endtask
  task automatic bt_edge(input logic rise, input logic b);
    logic [15:0] px; logic ok;
    if (bst != B_WAIT && rise != !k[0]) begin hdr_err(32, S_FRAME, "BT edge order lost", chk_hdr); return; end
    if (rdir && bst != B_WAIT && bst != B_HDR && drv_on && b != drv_b) begin
      hdr_err(32, S_FRAME, "BT read data on SDA differs from the target output", 0); return; end
    by[k] = b;
    case (bst)
      B_HDR:
        if (bi < 6) begin if (k == 7) begin hb[bi] = by; if (bi == 5) bt_hdr(); end end
        else begin
          if (k == 0 && acc) begin if (b) drv(0); else begin hdr_err(32, S_FRAME, "BT header transition not parked high", chk_hdr); return; end end
          if (k == 1) rel();
          if (k == 2) dly_ok = !b;
          if (k == 7) begin
            if (chk_hdr && acc && (!by[7] || by[4:3] != 0)) viol($sformatf("BT header transition byte %h", by));
            c32 = is32 ? 32'hFFFFFFFF : 32'h0000FFFF; nw = 0; rd_cnt = 0; crc_seen = 0; termd = 0; dly = bt_delay_n;
            bst = !acc ? B_WAIT : B_TC; bi = -1; if (acc && rdir) bt_block(); end
        end
      B_TC:
        if (!rdir) begin                            // write: the controller sends, the target may pull bit 1 low
          if (k == 0) begin
            if (!b) begin hdr_err(32, S_FRAME, "BT data block does not start with Park1", chk_hdr); return; end
            if (wr_term_after > 0 && nw >= wr_term_after) drv(0); end
          if (k == 1) begin rel(); termd = !b; if (termd) sg_stat |= S_TERM; end
          if (k == 7) begin
            c32 = crcbt(c32, by, is32); last = by[2]; blen = last ? 2 * (int'(by[7:4]) + 1) : 32; bi = -1; bst = termd ? B_CRC : B_DAT; nw++;
            if (^by[7:2] != 1 || (termd && last) || (!last && by[7:4] != 0)) begin
              hdr_err(33, S_PAR, $sformatf("BT Transition_Control %h", by), chk_par); return; end end
        end else begin
          if (k == 0) rel();
          if (k == 1) begin
            termd = !b;
            if (termd) begin sg_stat |= S_ABORT; tc = tcbyte(8'h01); end
            else if (dly > 0 && dly_ok) tc = tcbyte(8'h13);
            else tc = tcbyte({last ? 4'((blen - 1) / 2) : 4'h0, 1'b0, last, 2'b11});
          end
          if (k >= 1 && k < 7) drv(tc[k + 1]);
          if (k == 7) begin
            bi = -1;
            if (!termd && tc[4:0] == 5'h13 && !tc[2] && dly > 0 && dly_ok) begin dly--; drv(1); end
            else begin
              c32 = crcbt(c32, by, is32); dly = bt_delay_n; blk = {};
              if (termd) bt_crc();
              else begin
                for (int i = 0; i < 32; i++) blk.push_back(i < blen && tx_data.size() > 0 ? tx_data.pop_front() : 8'h00);
                if (blen[0]) blen++;
                bst = B_DAT; nw++; drv(blk[0][0]); end
            end
          end
        end
      B_DAT: begin
        if (k == 7 && bi < blen) begin c32 = crcbt(c32, by, is32); sg_d.push_back(by); rd_cnt++; end
        if (rdir && k < 7) drv(blk[bi][k + 1]);
        if (rdir && k == 7 && bi < 31) drv(blk[bi + 1][0]);
        if (k == 7 && bi == 31) begin bi = -1; if (!last) begin if (rdir) bt_block(); else bst = B_TC; end else if (rdir) bt_crc(); else bst = B_CRC; end
      end
      B_CRC:
        if (!rdir) begin
          if (bi < 5 && k == 7) cb[bi] = by;
          if (bi == 0 && k == 7 && (by[2:0] != 0 || by[4] || by[7] || ^by[7:2] != 1 || by[5] != is32 || by[6] != termd)) begin
            hdr_err(32, S_FRAME, $sformatf("BT CRC block control byte %h", by), chk_hdr); return; end
          if (bi == 5 && k == 0) begin
            crc_seen = 1; ok = {cb[4], cb[3], cb[2], cb[1]} == c32;
            if (ok) drv(0); else begin hdr_err(34, S_CRC, $sformatf("BT CRC %h%h%h%h, expected %h", cb[4], cb[3], cb[2], cb[1], c32), chk_hdr); return; end end
          if (bi == 5 && k == 1) begin rel(); bst = B_WAIT; end
        end else begin
          if (bi == 5 && k == 0) rel();
          else if (bi == 5 && k == 1) begin if (b) sg_stat |= S_CRC; rel(); bst = B_WAIT; end      // not verified by the controller
          else if (k < 7) drv(cb[bi][k + 1]); else if (bi < 5) drv(cb[bi + 1][0]);
        end
      default: ;
    endcase
    if (k == 7) begin k = 0; bi++; end else k++;
  endtask
  task automatic bt_hdr();                          // six header bytes received
    logic [7:0] x; logic hit; int m;
    x = 8'h00; for (int i = 0; i < 6; i++) x ^= (i == 5) ? (hb[5] & 8'h3F) : hb[i];
    acc = 0; rdir = hb[0][0]; is32 = hb[5][1];
    if (hb[5][6] != (1'b1 ^ x[0] ^ x[2] ^ x[4] ^ x[6]) || hb[5][7] != (x[1] ^ x[3] ^ x[5] ^ x[7])) begin
      hdr_err(33, 0, "BT header with wrong parity", chk_par); return; end
    if (hb[0][7:1] == 7'h7E) begin mode = M_IGN; return; end                              // CCC in BT is not supported
    if (chk_hdr && (hb[5][0] != rdir || !hb[5][4] || hb[5][5] || (hb[5][2] && !rdir))) viol($sformatf("BT header control byte %h", hb[5]));
    hit = da_vld && (hb[0][7:1] == da || (grp_hit(hb[0][7:1]) && !rdir)) && !silent && !role_taken;
    if (hit) begin
      m = nack_n > 0 || (rdir && nack_empty && tx_data.size() == 0) || hb[5][2] || (is32 && !caps[2][5]);
      if (nack_n > 0) nack_n--;
      seg(rdir ? K_BT_R : K_BT_W, {24'h0, rdir, hb[0][7:1], hb[4], hb[3], hb[2], hb[1]}, m != 0 ? S_NACK : 0); acc = m == 0;
    end
  endtask
  task automatic bt_crc();                          // queue the CRC block of a read
    cb[0] = tcbyte({1'b0, termd, is32, 5'h00}); {cb[4], cb[3], cb[2], cb[1]} = c32 ^ {31'h0, bad_crc_next}; cb[5] = 8'h01;
    bad_crc_next = 0; crc_seen = 1; bst = B_CRC; bi = -1; drv(cb[0][0]);
  endtask

  // ---------------------------------------------------------------------------------------------- line events
  always @(sda) sda_q <= #0.002 sda;
  always @(sda_q) if (en) begin
    if (scl === 1'b1) begin
      if ($realtime > t_rise + EPS || !busy) begin if (sda_q === 1'b0) on_start(); else on_stop(); end
      if (mode inside {M_DDR, M_BT}) chkmin(chk_hd, $realtime - t_rise, t_hd, "tHD after SCL rise in HDR");
    end else begin
      if ($realtime - t_fall < t_hd - EPS) chkmin(chk_hd, $realtime - t_fall, t_hd, "tHD SDA hold after SCL fall");
      if (nt > 0 || !sda_q) begin                   // pattern counter
        if (nt > 0 && $realtime - t_nt < iv_min) iv_min = $realtime - t_nt;
        nt++; t_nt = $realtime;
      end
      if (nt == 7) exit_seen();
    end
    t_sda = $realtime; t_hi = $realtime;
  end
  task automatic exit_seen();                       // fourth SDA fall with SCL low (4.3.10.2.1)
    logic [7:0] e[$];
    if (mode != M_SDR) begin seg_close(); rec(K_EXIT, 64'(mode), 0, e); end
    mode = M_SDR; st = P_WAIT; busy = 1; ccc_on = 0; daa_on = 0; arb = 0; need_stop = 1; rel();
  endtask

  always @(posedge scl) if (en) begin
    if (busy) chkmin(chk_pp, $realtime - t_fall, t_low, "tDIG_L SCL low");
    if (busy && mode != M_ERR && mode != M_IGN) chkmin(chk_su, $realtime - t_sda, t_su, "tSU SDA setup to SCL rise");
    t_rise = $realtime; t_hi = $realtime;
    if (nt >= 3) begin
      if (chk_pat && !(nt inside {4, 7, 14})) viol($sformatf("%0d SDA edges with SCL low fit no HDR or reset pattern", nt));
      if (chk_pat && nt == 4 && mode == M_SDR) viol("HDR restart pattern outside HDR");
      chkmin(chk_pat, iv_min, t_high, "SDA interval in a pattern");
      if (nt == 4) chkmin(chk_pat, $realtime - t_nt, t_high, "last SDA edge of a restart pattern to SCL rise");
      if (nt == 14) begin arm = 1; need_stop = 0; end
    end
    if (nt == 4 && mode inside {M_DDR, M_BT}) begin // HDR restart (4.3.10.2.2): the next SCL fall starts a new element
      seg_close(); log("HDR restart"); dst = D_WAIT; bst = B_WAIT; k = -2; end
    else if (mode == M_SDR) sdr_rise(sda_q);
    else if (mode == M_DDR) ddr_edge(1, sda_q);
    else if (mode == M_BT)  bt_edge(1, sda_q);
  end
  always @(negedge scl) if (en) begin
    real hi; hi = $realtime - t_rise;
    if (busy || cond_new) begin
      if (cond_new) chkmin(chk_cond, $realtime - t_start, is_sr ? t_casr : t_cas, is_sr ? "tCASr repeated START to SCL fall" : "tCAS START to SCL fall");
      else begin
        chkmin(chk_pp, hi, t_high, "tDIG_H SCL high");
        chkmin(chk_pp, $realtime - t_fall, t_per, "SCL period");
        if (mode == M_SDR && st == P_HDR && first_hdr && !is_sr && n >= 1) chkmin(chk_first, hi, t_high_first, "SCL high in the first broadcast address");
        if (mixed_bus && chk_pp && hi > t_high_mixed + EPS && mode == M_SDR && !(st == P_HDR)) viol($sformatf("tDIG_H_MIXED %0.2f ns, maximum %0.2f ns", hi, t_high_mixed));
      end
      if (mode inside {M_DDR, M_BT}) chkmin(chk_su, $realtime - t_sda, t_su, "tSU SDA setup to SCL fall in HDR");
    end
    if (cond_new && !is_sr) rstact = -1;            // a new frame cancels RSTACT (4.3.10.2.4)
    cond_new = 0; t_fall = $realtime; t_hi = $realtime; nt = 0; iv_min = 1e9; if (arm != 0) arm = 0;
    if (mode inside {M_DDR, M_BT} && k == -2) begin k = 0; bi = 0; dst = D_CMD; bst = B_HDR; end
    else if (mode == M_SDR) sdr_fall();
    else if (mode == M_DDR) ddr_edge(0, sda_q);
    else if (mode == M_BT)  bt_edge(0, sda_q);
  end
  always @(en) if (en) begin busy = !(scl === 1'b1 && sda === 1'b1); st = busy ? P_WAIT : P_IDLE; mode = M_SDR; t_hi = $realtime; idle_seen = 0; n = 0; nt = 0; end
               else begin sda_oe <= 0; drv_on = 0; arb = 0; sg_open = 0; if (rq_act) begin rq_act = 0; ->rq_done; end end

  // Slow supervision: bus idle, TE0 / TE1 recovery by time, stalled read, request blocked by a low SCL
  always #1000 if (en) begin
    if (scl === 1'b1 && sda_q === 1'b1) begin
      if ($realtime - t_hi >= t_idle) idle_seen = 1;
      if (mode == M_ERR && te0_time_rec && $realtime - t_hi >= t_te0) begin mode = M_SDR; st = P_IDLE; busy = 0; n = 0; log("TE0/TE1 recovery by time"); end
    end
    if (drv_on && st == P_READ && mode == M_SDR && $realtime - (t_rise > t_fall ? t_rise : t_fall) >= t_rd_giveup) begin
      rel(); sg_stat |= S_TIMEOUT; st = P_WAIT; seg_close(); end
    if (arb && scl === 1'b0 && $realtime - t_fall > 10000.0) begin arb = 0; rel(); end
  end

  // ---------------------------------------------------------------------------------------------- requests (4.3.6)
  // A pending request joins the next START, or creates one after bus available (hot-join: bus idle).
  initial forever begin
    #50;
    if (rq_ready() && mode == M_SDR && st == P_IDLE && !busy && scl === 1'b1 && sda_q === 1'b1 && !own_pull
        && $realtime - t_hi >= (rq_kind == 3 ? t_idle : t_aval)) begin
      own_pull = 1; sda_o <= 0; sda_oe <= 1; drv_on = 1; drv_b = 0; log("pulls SDA low to request"); end
  end
  task automatic request(input int kind, input logic [7:0] b, output logic acked, input real timeout_ns);
    real t_end; t_end = $realtime + timeout_ns; acked = 0;
    while (rq_act && $realtime < t_end) #100;
    if (rq_act || !en) return;
    rq_kind = kind; rq_byte = b; rq_acked = 0; rq_act = 1;
    while (rq_act && $realtime < t_end) #50;
    acked = rq_acked;
    if (rq_act && !rq_acked) begin                  // withdrawn
      logic [7:0] e[$]; rq_act = 0; arb = 0; if (own_pull) begin own_pull = 0; rel(); end rec(K_REQ, 64'(b), S_TIMEOUT, e); end
  endtask
  task automatic req_ibi(input logic [7:0] d[$], output logic acked, input real timeout_ns);
    while (rq_act) #100;
    rq_pay = d; request(1, {da, 1'b1}, acked, timeout_ns);
  endtask
  task automatic req_crr(output logic acked, input real timeout_ns); request(2, {da, 1'b0}, acked, timeout_ns); endtask
  task automatic req_hj(output logic acked, input real timeout_ns);  request(3, 8'h04, acked, timeout_ns); endtask
endmodule
