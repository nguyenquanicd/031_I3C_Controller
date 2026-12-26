// Test ID, priority: T32, high. Purpose: the design as target follows a controller that uses the shortest legal clock directly after the acknowledge of the first header.
// Specification trace: REQ-IF-008, REQ-FUNC-010; CFG-FULL. Expected behaviour: I3C Basic v1.2 section 4.3.2.1.1: only the first header needs Fast-mode Plus times, the filter goes off after its acknowledge.
// Sequence: slow first header, then a broadcast code, repeated START and ENTDAA at 12.5 MHz in the same frame -> write -> second bus start after a reset of the design with a longer low time.
// Oracle: rc sends the frame; its records and the registers of the design show whether the bits were followed.
// Checks: header acknowledged, filter bypassed, address assigned, write acknowledged, entry and data, no violation.
// Config: design B is target, the model rc is the controller; the spike filters of the pads are on, no frame before the test. Reset before the first access.
// Defect: filter bypassed one bit after the first acknowledge (BUG-027) (fault 32 of scripts/negative.py).
// Replay: python scripts/regress.py <build folder> <result folder> --tests 32 --seeds 1; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.
// Waveform: waveforms_sim/tests/t32_bus.vcd (lines, enables, engine states); full dump with +WAVE.
task t32_ref_filter;
  logic nk; logic [6:0] da[$]; int n; logic [63:0] id[$]; logic a[$]; logic [31:0] v; tname = "T32"; da = '{DA0};
  ref_ctrl(32'h1); chk("filter on after reset", !flt[1]); rc.entdaa(da, n, id, a); chk("first header acknowledged", !rc.last_nack7e); chk("ENTDAA in the first frame", n == 1, $sformatf("%0d", n)); #1us; chk("filter bypassed", flt[1]); rd(1, A_T_ADDR, v); eq("address after the first frame", v[23:16], {1'b1, DA0});
  rc.priv_write(DA0, '{8'h3D, 8'hC4}, 1, nk); chk("write acknowledged", !nk); #1us; tmsg("write entry", 1, 0, 0, 0, 2); get_rx("write data", 1, 1, '{8'h3D, 8'hC4});
  ref_ctrl(32'h1); rc.slow_first = 1; ref_wake(); chk("filter bypassed after a slow frame", flt[1]); rc.entdaa(da, n, id, a); chk("ENTDAA after a slow frame", n == 1, $sformatf("%0d", n)); ref_ok();
endtask
