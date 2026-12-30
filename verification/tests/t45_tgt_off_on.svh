// Test ID, priority: T45, high. Purpose: nothing that the bus has set in the target survives a disable and enable by software.
// Specification trace: sequence MD07 ("must join again to be used"), IN09, REQ-FUNC-004, REQ-FUNC-008, CDC-006; CFG-FULL. Expected behaviour: HDS 11.2, by the model rc.
// Bug hypothesis: the clear of the SCL side needs an SCL edge, so on a quiet bus the old addresses, groups, limits, event enables and activity state stay.
// Sequence: assignment, groups, limits, DISEC and ENTAS by the bus -> disable, quiet bus or bus with other traffic -> new limits by software -> enable -> all answers and registers.
// Oracle: the state after the first enable; rc sees over the bus which addresses answer.
// Checks: spike filter on before the first header, old dynamic and group addresses silent, registers show no address and all events on, limits of the software, a new ENTDAA finds both targets.
// Config: design B is target, the model rc is the controller. Reset before each case.
// Defect: this test found BUG-036; the old behaviour is planted as faults 45 and 145 of scripts/negative.py.
// Replay: python scripts/regress.py <build folder> <result folder> --tests 45 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: full dump with +WAVE.
task t45_tgt_off_on; tname = "T45"; off_on("bus with traffic", 1); off_on("quiet bus", 0); endtask
task automatic off_on(input string id, input logic traffic);
  logic nk; logic [31:0] v; logic [6:0] da[$]; logic [63:0] ig[$]; logic ak[$]; int n; bq_t r, z; z = {}; ref_ctrl(32'h1, 1); rc.slow_first = 1; ref_wake(); ref_ctrl_daa(1);
  rc.ccc_wr(8'h9B, 0, 0, DA0, '{8'hC2}, nk); chk({id, ": SETGRPA"}, !nk); rc.ccc_bc(8'h09, '{8'h12, 8'h34}, nk); rc.ccc_bc(8'h0A, '{8'h56, 8'h78, 8'h9A}, nk); rc.ccc_bc(8'h01, '{8'h0B}, nk); rc.ccc_bc(8'h03, z, nk); #1us;
  rd(1, A_T_GRP, v); eq({id, ": group before"}, v, 32'hE1); rd(1, A_T_MAX, v); eq({id, ": limits before"}, v, 32'h5678_1234); rd(1, A_T_STS, v); eq({id, ": events before"}, v[5:3], 0);
  wr(1, A_T_CTRL, 32'h0); #5us; if (traffic) rc.priv_write(7'h55, '{8'h1}, 1, nk);
  wr(1, A_T_MAX, 32'h0200_0100); #5us; wr(1, A_T_CTRL, 32'h1); #5us;
  rd(1, A_T_ADDR, v); eq({id, ": no address of target 0"}, v[23], 0); rd(1, A_T_ADDR + 4, v); eq({id, ": no address of target 1"}, v[23], 0); rd(1, A_T_GRP, v); eq({id, ": no group"}, v[7], 0); rd(1, A_T_STS, v); eq({id, ": events on"}, v[5:3], 7);
  $display("INFO T45 %s: filter bypass of the design before the first header %b", id, flt[1]); chk({id, ": spike filter on before the first header"}, !flt[1]);
  rc.slow_first = 1; ref_wake(); rc.priv_write(DA0, '{8'h1}, 1, nk); chk({id, ": old address of target 0 is silent"}, nk); rc.priv_write(DA1, '{8'h2}, 1, nk); chk({id, ": old address of target 1 is silent"}, nk); rc.priv_write(7'h61, '{8'h3}, 1, nk); chk({id, ": old group is silent"}, nk);
  do rd(1, A_T_MSG, v); while (v[31]);
  da = '{7'h41, 7'h42}; rc.entdaa(da, n, ig, ak); #1us; chk({id, ": both targets join again"}, n == 2, $sformatf("%0d joined", n)); rd(1, A_T_ADDR, v); eq({id, ": new address"}, v[23:16], 8'hC1); if (v[23]) begin
    getx(8'h8B, v[22:16], 0, 0, '{8'h01, 8'h00}, {id, ": GETMWL gives the limit of the software"}); rc.ccc_rd(8'h8C, 0, 0, v[22:16], 16, r, nk); chk({id, ": GETMRL gives the limit of the software"}, !nk && r.size() >= 2 && r[0] == 8'h02 && r[1] == 8'h00, qs(r)); end
  ref_ok({id, ": REF"});
endtask
