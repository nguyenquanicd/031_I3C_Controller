// Probes of the waveform evidence (scripts/waves.py). Dumped with +WAVE; +WCLK adds the clocks. No effect on the tests.
// Prefix a_ = device A (controller side), b_ = device B (target side); no prefix = bus.
// Compiled with -DI3C_WAVE; tb/i3c_wave.vlt limits the trace to this module.
`timescale 1ns/1ps
module i3c_wave;
`define AC tb_i3c_top.d[0].dut.u_ctrl_cmd
`define AB tb_i3c_top.d[0].dut.u_ctrl_bit
`define AH tb_i3c_top.d[0].dut.u_ctrl_hdr
`define BT tb_i3c_top.d[1].dut
  logic wclk = 0;
  initial wclk = $test$plusargs("WCLK");
  wire scl = tb_i3c_top.scl, sda = tb_i3c_top.sda;
  wire a_clk = tb_i3c_top.clk_a & wclk, a_pclk = tb_i3c_top.pclk & wclk;
  wire a_rst_n = tb_i3c_top.rst_n; wire [1:0] a_bus_type = tb_i3c_top.d[0].dut.w_config_bus_type; wire a_bus_en = tb_i3c_top.d[0].dut.w_hc_ctrl_bus_en; wire [3:0] a_bus_state = `AB.o_bus_state;
  wire [1:0] a_drv = tb_i3c_top.drv[0]; wire a_flt = tb_i3c_top.flt[0], b_flt = tb_i3c_top.flt[1];
  wire a_scl = tb_i3c_top.p_scl[0], a_scl_oe = tb_i3c_top.p_scl_oe[0], a_scl_pu = tb_i3c_top.p_scl_pu[0], a_scl_hk = tb_i3c_top.p_scl_hk[0], a_sda = tb_i3c_top.p_sda[0], a_sda_oe = tb_i3c_top.p_sda_oe[0], a_sda_pu = tb_i3c_top.p_sda_pu[0], a_sda_hk = tb_i3c_top.p_sda_hk[0];
  wire b_scl = tb_i3c_top.p_scl[1], b_scl_oe = tb_i3c_top.p_scl_oe[1], b_scl_pu = tb_i3c_top.p_scl_pu[1], b_scl_hk = tb_i3c_top.p_scl_hk[1], b_sda = tb_i3c_top.p_sda[1], b_sda_oe = tb_i3c_top.p_sda_oe[1], b_sda_pu = tb_i3c_top.p_sda_pu[1], b_sda_hk = tb_i3c_top.p_sda_hk[1];
  wire b_scl_in = tb_i3c_top.in_scl[1]; wire dev_low = tb_i3c_top.dv_sda_low | tb_i3c_top.tb_sda_low, dev_scl_low = tb_i3c_top.dv_scl_low | tb_i3c_top.tb_scl_low;
  wire [2:0] a_bit_st = `AB.gen_ctrl.reg_fsm_bit_current_state, a_role = `AB.gen_ctrl.reg_fsm_role_current_state, b_role = tb_i3c_top.d[1].dut.u_ctrl_bit.gen_ctrl.reg_fsm_role_current_state;
  wire a_hi_run = (`AB.gen_ctrl.reg_fsm_bit_current_state == 3) & tb_i3c_top.scl, a_str_run = `AB.gen_ctrl.w_str_wait, a_arb = `AB.o_bit_arb_lost; wire [3:0] a_timing = `AB.gen_ctrl.reg_timing;
  wire [2:0] a_cmd_st = `AC.gen_ctrl.reg_fsm_cmd_current_state; wire [3:0] a_seq_st = `AC.gen_ctrl.reg_fsm_seq_current_state;
  wire a_stall = `AC.gen_ctrl.w_stall_run, a_hdr_lost = `AC.gen_ctrl.w_hdr_lost, a_daa_wr = `AC.o_daa_valid, a_ibi_push = `AC.o_ibi_valid, a_resp_push = `AC.o_resp_valid, a_rx_push = `AC.o_rx_valid;
  wire [3:0] a_resp_err = `AC.o_resp_data[31:28];
  wire [3:0] a_hel = `AH.gen_hdr.reg_el; wire [2:0] a_hst = `AH.gen_hdr.reg_fsm_chdr_current_state; wire a_hcrc = `AH.gen_hdr.reg_err_crc;
  wire [8:0] a_txlvl = tb_i3c_top.d[0].dut.u_host.o_tx_level; wire a_tx_push = tb_i3c_top.d[0].dut.u_host.reg_wr_data, a_rx_full = tb_i3c_top.d[0].dut.u_host.w_rx_full, a_rx_pop = tb_i3c_top.d[0].dut.u_host.reg_rd_data;
  wire a_arb_los = tb_i3c_top.d[0].dut.w_irq_raw_arb_los, a_bt_start = tb_i3c_top.d[0].dut.w_bt_ctrl_start, a_bt_done = tb_i3c_top.d[0].dut.w_irq_raw_bt_done, a_bt_busy = tb_i3c_top.d[0].dut.u_host.reg_bt_busy, a_ce3 = tb_i3c_top.d[0].dut.w_sc_int_ho_ce3; wire [3:0] a_bt_err = tb_i3c_top.d[0].dut.u_host.reg_bt_err;
  wire a_int = tb_i3c_top.int_hci[0], a_dtx_req = tb_i3c_top.dma_tx_req[0], a_dtx_ack = tb_i3c_top.dma_tx_ack[0];
  wire a_psel = tb_i3c_top.d[0].psel, a_pen = tb_i3c_top.d[0].penable, a_pwr = tb_i3c_top.d[0].pwrite, a_prdy = tb_i3c_top.d[0].pready, a_perr = tb_i3c_top.d[0].pslverr; wire [15:0] a_paddr = tb_i3c_top.d[0].paddr;
  wire [2:0] b_req_st = `BT.u_tgt_core.gen_tgt.reg_fsm_req_current_state; wire [2:0] b_req_res = `BT.u_tgt_core.o_csr_req_result;
  wire b_en = tb_i3c_top.d[1].dut.w_t_ctrl_en, b_hj = tb_i3c_top.d[1].dut.w_t_irq_raw_hj, b_addr = tb_i3c_top.d[1].dut.w_t_irq_raw_addr, b_ibi_on = `BT.u_tgt_core.o_csr_ibi_on, b_da = `BT.u_tgt_core.o_csr_da_vld[0];
  wire b_exit = `BT.u_tgt_sdr.gen_tgt.w_exit_seen, b_rst = tb_i3c_top.rst_per[1], b_patt = `BT.u_tgt_sdr.o_ccc_rst_patt; wire e_lines = tb_i3c_top.lines_on;
`ifdef I3C_WAVE_SFTY
  // Probes of the safety mechanisms (T34 to T39, scripts/sftywaves.py); needs +define+ASIL=1 or 2
  wire [1:0] a_alarm = tb_i3c_top.d[0].alarm; wire [10:0] a_evt = tb_i3c_top.d[0].dut.u_sfty_mon.o_we_sts, a_sts = tb_i3c_top.d[0].dut.u_sfty_mon.i_cfg_sts; wire [8:0] a_sen = tb_i3c_top.d[0].dut.u_sfty_mon.i_cfg_en; wire a_stop = tb_i3c_top.d[0].dut.u_sfty_mon.o_sfty_stop, a_release = tb_i3c_top.d[0].dut.u_sfty_mon.o_sfty_release;
  wire a_dif_lck = tb_i3c_top.d[0].dif_lck, a_dif_tlk = tb_i3c_top.d[0].dif_tlk; wire [2:0] a_inj = tb_i3c_top.d[0].dut.u_sfty_mon.o_sts_inj; wire [3:0] a_inj_sel = tb_i3c_top.d[0].dut.u_sfty_mon.i_cfg_inj_sel, a_inj_grp = tb_i3c_top.d[0].dut.u_sfty_mon.i_cfg_inj_grp; wire [7:0] a_cor_cnt = tb_i3c_top.d[0].dut.u_sfty_mon.o_sts_cnt;
  wire [11:0] a_wdg0 = tb_i3c_top.d[0].dut.u_sfty_mon.gen_sfty.reg_wdg_cnt[0], a_wdg1 = tb_i3c_top.d[0].dut.u_sfty_mon.gen_sfty.reg_wdg_cnt[1]; wire [4:0] a_wdg_run = tb_i3c_top.d[0].dut.u_sfty_mon.gen_sfty.reg_wdg_run; wire a_err_pad = tb_i3c_top.d[0].dut.u_sfty_mon.gen_sfty.reg_err_pad;
  wire [1:0] b_alarm = tb_i3c_top.d[1].alarm; wire [10:0] b_evt = tb_i3c_top.d[1].dut.u_sfty_mon.o_we_sts, b_sts = tb_i3c_top.d[1].dut.u_sfty_mon.i_cfg_sts; wire [8:0] b_sen = tb_i3c_top.d[1].dut.u_sfty_mon.i_cfg_en; wire b_stop = tb_i3c_top.d[1].dut.u_sfty_mon.o_sfty_stop, b_release = tb_i3c_top.d[1].dut.u_sfty_mon.o_sfty_release;
  wire b_dif_lck = tb_i3c_top.d[1].dif_lck, b_dif_tlk = tb_i3c_top.d[1].dif_tlk; wire [2:0] b_inj = tb_i3c_top.d[1].dut.u_sfty_mon.o_sts_inj; wire [3:0] b_inj_sel = tb_i3c_top.d[1].dut.u_sfty_mon.i_cfg_inj_sel, b_inj_grp = tb_i3c_top.d[1].dut.u_sfty_mon.i_cfg_inj_grp; wire [7:0] b_cor_cnt = tb_i3c_top.d[1].dut.u_sfty_mon.o_sts_cnt;
  wire [11:0] b_wdg0 = tb_i3c_top.d[1].dut.u_sfty_mon.gen_sfty.reg_wdg_cnt[0], b_wdg1 = tb_i3c_top.d[1].dut.u_sfty_mon.gen_sfty.reg_wdg_cnt[1]; wire [4:0] b_wdg_run = tb_i3c_top.d[1].dut.u_sfty_mon.gen_sfty.reg_wdg_run; wire b_err_pad = tb_i3c_top.d[1].dut.u_sfty_mon.gen_sfty.reg_err_pad;
  wire [6:0] a_adr_code = tb_i3c_top.d[0].adr_code, a_dat_code = tb_i3c_top.d[0].dat_code; wire a_x_adr = |tb_i3c_top.d[0].sf.x_adr, a_x_dat = |tb_i3c_top.d[0].sf.x_dat;
  wire t_scl_low = tb_i3c_top.tb_scl_low, t_sda_low = tb_i3c_top.tb_sda_low, t_scl_high = tb_i3c_top.stk_scl, t_sda_high = tb_i3c_top.stk_sda, t_copy = tb_i3c_top.f_copy, t_que = tb_i3c_top.fgo; wire [3:0] t_que_sel = 4'(tb_i3c_top.fq);
`endif
endmodule
