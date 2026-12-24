`include "common.svh"
`include "t01_daa_sdr.svh"
`include "t02_ccc.svh"
`include "t03_ibi.svh"
`include "t04_hotjoin.svh"
`include "t05_i2c.svh"
`include "t06_ddr.svh"
`include "t07_bt.svh"
`include "t08_addr.svh"
`include "t09_handoff.svh"
`include "t10_errors.svh"
`include "t11_patterns.svh"
`include "t12_dma_irq.svh"
`include "t13_mixed.svh"
`include "t14_random.svh"
`include "t15_clocks.svh"
`include "t16_silent.svh"
`include "t17_target_ext.svh"
`include "t18_limits.svh"
`include "t19_hdr_errors.svh"
`include "t20_i2c_10bit.svh"
`include "t21_long.svh"
`include "t22_pad_order.svh"
`include "t23_ddr_end.svh"
`include "t24_ibi_segment.svh"
localparam int N_TESTS = 24;
task run_test(input int t);
  case (t)
    1: t01_daa_sdr();
    2: t02_ccc();
    3: t03_ibi();
    4: t04_hotjoin();
    5: t05_i2c();
    6: t06_ddr();
    7: t07_bt();
    8: t08_addr();
    9: t09_handoff();
    10: t10_errors();
    11: t11_patterns();
    12: t12_dma_irq();
    13: t13_mixed();
    14: t14_random();
    15: t15_clocks();
    16: t16_silent();
    17: t17_target_ext();
    18: t18_limits();
    19: t19_hdr_errors();
    20: t20_i2c_10bit();
    21: t21_long();
    22: t22_pad_order();
    23: t23_ddr_end();
    24: t24_ibi_segment();
    default: chk("unknown test number", 1'b0);
  endcase
endtask
