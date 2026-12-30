// Build modes: SFTY_ONLY keeps T34 to T39 with T19 (tasks bt and ent), FAULTS keeps only the workload of scripts/fault_campaign.py
`include "common.svh"
`ifndef FAULTS
`ifndef SFTY_ONLY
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
`endif
`include "t19_hdr_errors.svh"
`ifndef SFTY_ONLY
`include "t20_i2c_10bit.svh"
`include "t21_long.svh"
`include "t22_pad_order.svh"
`include "t23_ddr_end.svh"
`include "t24_ibi_segment.svh"
`endif
`include "ref_common.svh"
`ifndef SFTY_ONLY
`include "t25_ref_sdr.svh"
`include "t26_ref_req.svh"
`include "t27_ref_hdr.svh"
`include "t28_ref_tgt_sdr.svh"
`include "t29_ref_tgt_hdr.svh"
`include "t30_ref_tgt_req.svh"
`include "t31_ref_handoff.svh"
`include "t32_ref_filter.svh"
`include "t33_ref_host.svh"
`endif
`ifdef I3C_NXP
`include "t40_ext_target.svh"
`endif
`ifdef I3C_CA
`include "t41_ext_ctrl.svh"
`endif
`include "sfty_common.svh"
`include "t34_sfty_events.svh"
`include "t35_apb_code.svh"
`include "t36_queue_code.svh"
`include "t37_pad_wdg.svh"
`include "t38_inject.svh"
`include "t39_tgt_clocks.svh"
`ifndef SFTY_ONLY
`include "t42_ref_tables.svh"
`include "t43_ref_identity.svh"
`include "t44_hdr_chain.svh"
`include "t45_tgt_off_on.svh"
`endif
`else
`include "fault_run.svh"
`endif
localparam int N_TESTS = 39;
task run_test(input int t);
  case (t)
`ifndef FAULTS
`ifdef I3C_NXP
    40: t40_ext_target();
`endif
`ifdef I3C_CA
    41: t41_ext_ctrl();
`endif
`ifndef SFTY_ONLY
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
`endif
    19: t19_hdr_errors();
`ifndef SFTY_ONLY
    20: t20_i2c_10bit();
    21: t21_long();
    22: t22_pad_order();
    23: t23_ddr_end();
    24: t24_ibi_segment();
    25: t25_ref_sdr();
    26: t26_ref_req();
    27: t27_ref_hdr();
    28: t28_ref_tgt_sdr();
    29: t29_ref_tgt_hdr();
    30: t30_ref_tgt_req();
    31: t31_ref_handoff();
    32: t32_ref_filter();
    33: t33_ref_host();
`endif
    34: t34_sfty_events();
    35: t35_apb_code();
    36: t36_queue_code();
    37: t37_pad_wdg();
    38: t38_inject();
    39: t39_tgt_clocks();
`ifndef SFTY_ONLY
    42: t42_ref_tables();
    43: t43_ref_identity();
    44: t44_hdr_chain();
    45: t45_tgt_off_on();
`endif
`else
    90: t90_fault_run();
`endif
    default: chk("unknown test number", 1'b0);
  endcase
endtask
