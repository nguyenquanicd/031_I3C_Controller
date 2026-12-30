###############################################################################
# File        : vlsit_i3c.sdc
# Project     : VLSIT open IP core, 031_I3C_Controller
# Design      : m_i3c_top
# Description : Timing constraints of the functional mode. The IDs (CLK-, CDC-, EXC-, PAD-, DP-)
#               are those of VLSIT_I3C_CONTROLLER_HDS.md, sections 7 and 17.
# Units       : ns
#
# How to use
#   1. Set the variables of section 0 before this file is read, or keep the defaults.
#   2. The integrator adds clock latency, clock transition, input transition, loads and scan mode.
#   3. Cell names follow "<register>_reg[<bit>]" with "/" between instances. A "?" stands for the
#      "." of a generate block, so names changed to "_" match as well.
#   4. No clock groups are set: they would hide the limits on the crossings. A path between two
#      clocks that no exception of this file covers is an error. Report it, do not waive it.
#   5. In a reduced build some patterns find no object. Set the role variables of section 0; a
#      warning on a single pattern of a list is then harmless.
#   6. Keep the cells u_dont_touch_* (dont_touch or size_only). Sections 8 and 9 name their pins.
###############################################################################

# ---------------------------------------------------------------------------------------------
# 0. Settings
# ---------------------------------------------------------------------------------------------
# Periods of the core clock and of the APB clock (FREQ-001, FREQ-002)
if {![info exists I3C_T_CORE]} { set I3C_T_CORE 1.667 }
if {![info exists I3C_T_APB]}  { set I3C_T_APB  1.667 }

# Setup uncertainty of both clocks before the clock trees exist (part of ASM-003)
if {![info exists I3C_UNC]}    { set I3C_UNC    0.10 }

# Target role of the build: the value of PARA_EN_TGT
if {![info exists I3C_EN_TGT]} { set I3C_EN_TGT 1 }

# Safety mechanisms of the build: the value of PARA_ASIL_TARGET
if {![info exists I3C_ASIL]}   { set I3C_ASIL   0 }

# Limits on a data path alone leave the clock latency out. Set this variable to {} for a tool
# without the option, and then add the latency difference to the limits.
if {![info exists I3C_DP]}     { set I3C_DP     {-ignore_clock_latency} }

# Bus timing at the pins (REF-003 table 50): period, shortest half period, data setup and hold
set I3C_T_SCL    77.5
set I3C_T_HALF   24.0
set I3C_T_SU     3.0
set I3C_T_HD     3.0

# Core to SCL limit. The shortest time from an SDA edge to the SCL falling edge that uses the value
# is 19.2 ns. The synchronizer uses up to 3 core cycles of it, 15.0 ns at 200 MHz (ASM-002).
set I3C_T_C2S    4.0

# SCL to target output at the port (DP-005), START or STOP to SCL (CDC-007)
set I3C_T_TGT_O  5.0
set I3C_T_EVT    10.0

# Controller outputs: every path is between 0 and this value, so SCL and SDA differ by less
set I3C_T_PAD    1.0

# Margin of the wait flag before the value at the wait gate (EXC-008)
set I3C_T_WAIT   0.10

# ---------------------------------------------------------------------------------------------
# 1. Clocks
# ---------------------------------------------------------------------------------------------
create_clock -name CLK_CORE -period $I3C_T_CORE [get_ports i_clk_core]
create_clock -name CLK_APB  -period $I3C_T_APB  [get_ports i_clk_apb]
create_clock -name CLK_SCL  -period $I3C_T_SCL -waveform [list 0.0 $I3C_T_HALF] [get_ports i_pad_scl]
create_clock -name CLK_SDA  -period $I3C_T_SCL -waveform [list 0.0 $I3C_T_HALF] [get_ports i_pad_sda]

set_clock_uncertainty -setup $I3C_UNC [get_clocks {CLK_CORE CLK_APB}]

# ---------------------------------------------------------------------------------------------
# 2. Mode: functional. The scan pins have no functional timing.
# ---------------------------------------------------------------------------------------------
set_case_analysis 0 [get_ports i_dft_scan_mode]
set_false_path -from [get_ports {i_dft_scan_en i_dft_scan_clk i_dft_scan_rst_n}]

# ---------------------------------------------------------------------------------------------
# 3. SoC interfaces: half of the period on each side
# ---------------------------------------------------------------------------------------------
set I3C_IO_APB  [expr {0.5 * $I3C_T_APB}]
set I3C_IO_CORE [expr {0.5 * $I3C_T_CORE}]

# APB4
set I3C_APB_IN  [get_ports {i_apb_psel i_apb_penable i_apb_pwrite i_apb_paddr* i_apb_pwdata*
                            i_apb_pstrb* i_apb_pprot* i_apb_addr_code* i_apb_wdata_code*}]
set I3C_APB_OUT [get_ports {o_apb_pready o_apb_prdata* o_apb_pslverr o_apb_rdata_code*}]
set_input_delay  -clock CLK_APB -max $I3C_IO_APB $I3C_APB_IN
set_input_delay  -clock CLK_APB -min 0.0         $I3C_APB_IN
set_output_delay -clock CLK_APB -max $I3C_IO_APB $I3C_APB_OUT
set_output_delay -clock CLK_APB -min 0.0         $I3C_APB_OUT

# DMA, interrupts and reset requests
set I3C_CORE_IN  [get_ports {i_dma_tx_ack i_dma_rx_ack i_dma_tgt_tx_ack i_dma_tgt_rx_ack}]
set I3C_CORE_OUT [get_ports {o_int_hci o_int_tgt o_dma_tx_req o_dma_rx_req o_dma_tgt_tx_req
                             o_dma_tgt_rx_req o_ctrl_rst_per_req o_ctrl_rst_chip_req
                             o_sfty_alarm*}]
set_input_delay  -clock CLK_CORE -max $I3C_IO_CORE $I3C_CORE_IN
set_input_delay  -clock CLK_CORE -min 0.0          $I3C_CORE_IN
set_output_delay -clock CLK_CORE -max $I3C_IO_CORE $I3C_CORE_OUT
set_output_delay -clock CLK_CORE -min 0.0          $I3C_CORE_OUT

# Resets: the SoC releases each of them in step with its clock (section 7.3)
set_input_delay -clock CLK_CORE -max $I3C_IO_CORE [get_ports i_rst_n_core]
set_input_delay -clock CLK_CORE -min 0.0          [get_ports i_rst_n_core]
set_input_delay -clock CLK_APB  -max $I3C_IO_APB  [get_ports i_rst_n_apb]
set_input_delay -clock CLK_APB  -min 0.0          [get_ports i_rst_n_apb]

# ---------------------------------------------------------------------------------------------
# 4. Pins to the core clock (EXC-002): two-flop synchronizers, no check
# ---------------------------------------------------------------------------------------------
set_false_path -to [get_pins {u_pad/u_sync_scl/*u_dont_touch_sync2ff/D
                              u_pad/u_sync_sda/*u_dont_touch_sync2ff/D}]

# ---------------------------------------------------------------------------------------------
# 5. Register access between CLK_APB and CLK_CORE (EXC-001, CDC-001)
# ---------------------------------------------------------------------------------------------
# The stored address has two core periods to the read data and to the write enables (DEC-032)
set I3C_CSR_ADDR [get_cells {u_csr/reg_addr_reg*}]
set_max_delay {*}$I3C_DP [expr {2.0 * $I3C_T_CORE}] -from $I3C_CSR_ADDR -to [get_clocks CLK_CORE]
set_false_path -hold -from $I3C_CSR_ADDR -to [get_clocks CLK_CORE]

# Write data, strobes and requests: one core period
set I3C_CSR_A2C [get_cells {u_csr/reg_wdata_reg* u_csr/reg_wstrb_reg*
                            u_csr/g_async_csr?reg_rd_req_reg u_csr/g_async_csr?reg_wr_req_reg}]
set_max_delay {*}$I3C_DP $I3C_T_CORE -from $I3C_CSR_A2C -to [get_clocks CLK_CORE]
set_false_path -hold -from $I3C_CSR_A2C -to [get_clocks CLK_CORE]

# Read data and acknowledges: one APB period
set I3C_CSR_C2A [get_cells {u_csr/reg_rdata_reg* u_csr/g_async_csr?reg_rd_req_reg_dly_reg
                            u_csr/g_async_csr?reg_wr_req_reg_dly_reg}]
set_max_delay {*}$I3C_DP $I3C_T_APB -from $I3C_CSR_C2A -to [get_clocks CLK_APB]
set_false_path -hold -from $I3C_CSR_C2A -to [get_clocks CLK_APB]

# ---------------------------------------------------------------------------------------------
# 6. Reset of the pin domains (EXC-007): their state is held while the target is disabled
# ---------------------------------------------------------------------------------------------
set_false_path -from [get_ports i_rst_n_core] -to [get_clocks {CLK_SCL CLK_SDA}]

# ---------------------------------------------------------------------------------------------
# 7. Controller outputs
# ---------------------------------------------------------------------------------------------
# SCL and SDA of the controller: at most two gates after the flop, less than 1 ns apart
set I3C_PAD_LINE [get_ports {o_pad_scl o_pad_scl_oe o_pad_sda o_pad_sda_oe}]
set_max_delay {*}$I3C_DP $I3C_T_PAD -from [get_clocks CLK_CORE] -to $I3C_PAD_LINE
set_min_delay {*}$I3C_DP 0.0        -from [get_clocks CLK_CORE] -to $I3C_PAD_LINE

# Pull-up, keeper, drive and filter controls: their order is made with core cycles (PAD-05)
set I3C_PAD_CTL [get_ports {o_pad_scl_pu_en o_pad_scl_hk_en o_pad_sda_pu_en o_pad_sda_hk_en
                            o_pad_drv_sel* o_pad_flt_dis}]
set_max_delay {*}$I3C_DP $I3C_T_CORE -from [get_clocks CLK_CORE] -to $I3C_PAD_CTL
set_min_delay {*}$I3C_DP 0.0         -from [get_clocks CLK_CORE] -to $I3C_PAD_CTL

if {$I3C_EN_TGT} {

  # -------------------------------------------------------------------------------------------
  # 8. Pin clocks: the target engine
  # -------------------------------------------------------------------------------------------
  # The high time of the clocks is the shortest half period. The low time can be as short, but
  # not in the same bit, so it gets its own limit (FREQ-003, FREQ-004).
  set_max_delay $I3C_T_HALF -fall_from [get_clocks CLK_SCL] -rise_to [get_clocks CLK_SCL]
  set_max_delay $I3C_T_HALF -fall_from [get_clocks CLK_SDA] -rise_to [get_clocks CLK_SDA]

  # SDA as data of CLK_SCL: stable 3 ns before and after each SCL edge that samples it. SDR data
  # moves after a falling edge, HDR data after both edges.
  set I3C_SDA_MAX [expr {$I3C_T_HALF - $I3C_T_SU}]
  set_input_delay -clock CLK_SCL -max $I3C_SDA_MAX [get_ports i_pad_sda]
  set_input_delay -clock CLK_SCL -min $I3C_T_HD    [get_ports i_pad_sda]
  set_input_delay -clock CLK_SCL -clock_fall -add_delay -max $I3C_SDA_MAX [get_ports i_pad_sda]
  set_input_delay -clock CLK_SCL -clock_fall -add_delay -min $I3C_T_HD    [get_ports i_pad_sda]

  # The input delay above is the check of this pin as data. The same pin seen as the clock
  # CLK_SDA that arrives at a data input is no path.
  set_false_path -from [get_clocks CLK_SDA] -through [get_pins u_pad/o_sda_pin] \
                 -to [get_clocks CLK_SCL]

  # EXC-005, CLK_SCL to CLK_SDA: SCL level and captured copies. SDA moves 3 ns after an SCL edge at
  # the earliest, and the detector must know the new SCL level then (CDC-008). The clock paths
  # count, so the two trees have to match.
  set_max_delay $I3C_T_HD -from [get_clocks CLK_SCL] -to [get_clocks CLK_SDA]
  set_min_delay 0.0       -from [get_clocks CLK_SCL] -to [get_clocks CLK_SDA]

  # EXC-005, CLK_SDA to CLK_SCL: START, STOP, exit and reset toggles, used by the next SCL falling
  # edge, which is at least 19.2 ns away (CDC-007)
  set_max_delay $I3C_T_EVT -from [get_clocks CLK_SDA] -to [get_clocks CLK_SCL]
  set_min_delay 0.0        -from [get_clocks CLK_SDA] -to [get_clocks CLK_SCL]

  # EXC-005, counter of the SDA falls: it also counts data edges, and data may move only 3 ns
  # before the SCL edge that reads the counter
  set_max_delay $I3C_T_SU -from [get_cells {u_tgt_sdr/gen_tgt?reg_fall_cnt_reg*}] \
                          -to [get_clocks CLK_SCL]

  # -------------------------------------------------------------------------------------------
  # 9. Target output (DP-005) and order at the wait gate (EXC-008)
  # -------------------------------------------------------------------------------------------
  # From the SCL port to the output ports, clock tree included
  set_max_delay $I3C_T_TGT_O -from [get_clocks CLK_SCL] \
                             -to [get_ports {o_pad_sda o_pad_sda_oe o_pad_flt_dis}]
  set_min_delay 0.0          -from [get_clocks CLK_SCL] \
                             -to [get_ports {o_pad_sda o_pad_sda_oe o_pad_flt_dis}]

  # EXC-011, start request of the target from the core (PAD-04): it has no partner on SCL
  set_max_delay {*}$I3C_DP $I3C_T_TGT_O -from [get_cells {u_tgt_core/gen_tgt?reg_start_toggle_reg}] \
                                        -to [get_ports o_pad_sda_oe]

  # EXC-011, value of the controller through the wait gate of the target: the role multiplexers
  # select one engine, and the role changes only while both enables are 0 (PAD-06)
  set_false_path -from [get_clocks CLK_CORE] -through [get_pins u_pad/gen_tgt?u_dont_touch_sns_mid/I] \
                 -to [get_ports o_pad_sda_oe]

  # EXC-008: at an SCL rising edge the wait flag (pin A) settles before the value (pin B) moves.
  # Check it in every corner with on-chip variation.
  set_data_check -from [get_pins u_pad/gen_tgt?u_dont_touch_oe_wait/B] \
                 -to   [get_pins u_pad/gen_tgt?u_dont_touch_oe_wait/A] \
                 -clock [get_clocks CLK_SCL] -setup $I3C_T_WAIT

  # -------------------------------------------------------------------------------------------
  # 10. Pin domains to the core clock
  # -------------------------------------------------------------------------------------------
  # EXC-004: single toggles and levels into two-flop synchronizers, no check
  set_false_path -to [get_pins {u_tgt_cdc/*u_sync_evt/*u_dont_touch_sync2ff/D
                                u_tgt_cdc/*u_sync_mode/*u_dont_touch_sync2ff/D
                                u_tgt_cdc/*u_sync_val/*u_dont_touch_sync2ff/D
                                u_tgt_cdc/*u_sync_busy/*u_dont_touch_sync2ff/D
                                u_tgt_cdc/*u_sync_live_ack/*u_dont_touch_sync2ff/D
                                u_pad/*u_sync_oe/*u_dont_touch_sync2ff/D
                                u_pad/*u_sync_flt/*u_dont_touch_sync2ff/D}]

  # EXC-003: Gray pointers and memory of the crossing FIFOs, one core period (CDC-003, CDC-004)
  set I3C_PTR_S2C [get_pins {u_tgt_cdc/*u_sync_rx_wr/*u_dont_touch_sync2ff/D
                             u_tgt_cdc/*u_sync_tx_rd/*u_dont_touch_sync2ff/D}]
  set_max_delay {*}$I3C_DP $I3C_T_CORE -from [get_clocks CLK_SCL] -to $I3C_PTR_S2C
  set_false_path -hold -from [get_clocks CLK_SCL] -to $I3C_PTR_S2C

  set I3C_MEM_RX [get_cells {u_tgt_cdc/gen_tgt?reg_rx_mem_reg*}]
  set_max_delay {*}$I3C_DP $I3C_T_CORE -from $I3C_MEM_RX -to [get_clocks CLK_CORE]
  set_false_path -hold -from $I3C_MEM_RX -to [get_clocks CLK_CORE]

  # EXC-010: settings and addresses received with CCCs. The core loads them after their event
  # toggle has passed two flops, so they have to arrive within one core period.
  set I3C_CCC_S2C [get_cells {u_tgt_ccc/gen_tgt?gen_da*reg_addr_reg*
                              u_tgt_ccc/gen_tgt?gen_da*reg_vld_reg*
                              u_tgt_ccc/gen_tgt?gen_da*reg_pre_ack_reg*
                              u_tgt_ccc/gen_tgt?gen_grp_vt*reg_addr_reg*
                              u_tgt_ccc/gen_tgt?gen_grp_vt*reg_vld_reg*
                              u_tgt_ccc/gen_tgt?reg_acc_nak_reg* u_tgt_ccc/gen_tgt?reg_act_sts_reg*
                              u_tgt_ccc/gen_tgt?reg_crr_on_reg*  u_tgt_ccc/gen_tgt?reg_escal_reg*
                              u_tgt_ccc/gen_tgt?reg_hj_on_reg*   u_tgt_ccc/gen_tgt?reg_ibi_on_reg*
                              u_tgt_ccc/gen_tgt?reg_mrl_reg*     u_tgt_ccc/gen_tgt?reg_mrl_vld_reg*
                              u_tgt_ccc/gen_tgt?reg_mwl_reg*     u_tgt_ccc/gen_tgt?reg_mwl_vld_reg*
                              u_tgt_ccc/gen_tgt?reg_rst_act_reg*}]
  set_max_delay {*}$I3C_DP $I3C_T_CORE -from $I3C_CCC_S2C -to [get_clocks CLK_CORE]
  set_false_path -hold -from $I3C_CCC_S2C -to [get_clocks CLK_CORE]

  # -------------------------------------------------------------------------------------------
  # 11. Core clock to the pin domains
  # -------------------------------------------------------------------------------------------
  # EXC-006: settings that change only while the target is disabled (CDC-006), no check
  set_false_path -from [get_cells {u_csr/reg_i3c_pad_ctrl_flt_keep_reg*
                                   u_csr/reg_i3c_t_addr_*_reg* u_csr/reg_i3c_t_char_*_reg*
                                   u_csr/reg_i3c_t_ctrl_*_reg* u_csr/reg_i3c_t_max_*_reg*
                                   u_csr/reg_i3c_t_pidh_*_reg* u_csr/reg_i3c_t_pidl_*_reg*
                                   u_csr/reg_i3c_t_rst_*_reg*  u_csr/reg_i3c_t_speed_*_reg*
                                   u_host/reg_ver_eff_reg*}] \
                 -to [get_clocks CLK_SCL]

  # EXC-003: write pointer of the transmit FIFO, and the request of the live status
  set I3C_PTR_C2S [get_pins {u_tgt_cdc/*u_sync_tx_wr/*u_dont_touch_sync2ff/D
                             u_tgt_cdc/*u_sync_live_req/*u_dont_touch_sync2ff/D}]
  set_max_delay {*}$I3C_DP $I3C_T_CORE -from [get_clocks CLK_CORE] -to $I3C_PTR_C2S
  set_false_path -hold -from [get_clocks CLK_CORE] -to $I3C_PTR_C2S

  # EXC-009: values that the core changes while the target is on, at a safe moment of the bus or
  # with a handshake. The SCL side samples them without a synchronizer, so they need a limit.
  set I3C_LIVE_C2S [get_cells {u_tgt_core/gen_tgt?reg_tgt_en_reg*  u_tgt_core/gen_tgt?reg_scl_clr_reg*
                               u_tgt_core/gen_tgt?reg_pre_addr_reg*
                               u_tgt_core/gen_tgt?reg_pre_toggle_reg*
                               u_tgt_core/gen_tgt?reg_start_toggle_reg*
                               u_tgt_core/gen_tgt?reg_hj_done_reg*
                               u_tgt_core/gen_tgt?reg_req_pend_reg* u_tgt_core/gen_tgt?reg_req_type_reg*
                               u_tgt_core/gen_tgt?reg_req_vt_reg*  u_tgt_core/gen_tgt?reg_live_reg*
                               u_tgt_core/gen_tgt?reg_tx_base_reg* u_tgt_core/gen_tgt?reg_tx_len_reg*
                               u_tgt_core/gen_tgt?reg_tx_vt_reg*   u_tgt_core/gen_tgt?reg_tx_mem_reg*
                               u_tgt_core/gen_tgt?gen_standby?reg_*
                               u_csr/reg_i3c_t_req_*_reg*}]
  set_max_delay {*}$I3C_DP $I3C_T_C2S -from $I3C_LIVE_C2S -to [get_clocks {CLK_SCL CLK_SDA}]
  set_false_path -hold -from $I3C_LIVE_C2S -to [get_clocks {CLK_SCL CLK_SDA}]
}

if {$I3C_ASIL > 0} {

  # -------------------------------------------------------------------------------------------
  # 12. Safety monitor (EXC-012, EXC-013)
  # -------------------------------------------------------------------------------------------
  # EXC-012: lines and pad controls into the own synchronizers of the monitor (CDC-010), and single
  # toggles and levels between CLK_APB and CLK_CORE (CDC-011, CDC-012), no check
  set_false_path -to [get_pins {u_sfty_mon/*u_sync_pin/*u_dont_touch_sync2ff/D
                                u_sfty_mon/*u_sync_acc/*u_dont_touch_sync2ff/D
                                u_sfty_mon/*u_sync_apb_err/*u_dont_touch_sync2ff/D
                                u_sfty_mon/*u_sync_err_ack/*u_dont_touch_sync2ff/D
                                u_sfty_mon/*u_sync_rd/*u_dont_touch_sync2ff/D
                                u_sfty_mon/*u_sync_inj/*u_dont_touch_sync2ff/D}]

  # EXC-013: captured access, stable before its toggle has passed two flops: one core period
  set I3C_ACC_A2C [get_cells {u_sfty_mon/gen_sfty?reg_acc_addr_reg* u_sfty_mon/gen_sfty?reg_acc_wr_reg*
                            u_sfty_mon/gen_sfty?reg_acc_wdata_reg* u_sfty_mon/gen_sfty?reg_acc_strb_reg*
                            u_sfty_mon/gen_sfty?reg_acc_prot_reg*}]
  set_max_delay {*}$I3C_DP $I3C_T_CORE -from $I3C_ACC_A2C -to [get_clocks CLK_CORE]
  set_false_path -hold -from $I3C_ACC_A2C -to [get_clocks CLK_CORE]

  # EXC-013: read data of the register copy to the code flops: one APB period
  set I3C_RCODE [get_cells {u_sfty_mon/gen_sfty?reg_rd_code_reg*}]
  set_max_delay {*}$I3C_DP $I3C_T_APB -from [get_clocks CLK_CORE] -to $I3C_RCODE
  set_false_path -hold -from [get_clocks CLK_CORE] -to $I3C_RCODE
}

if {$I3C_ASIL > 0 && $I3C_EN_TGT} {

  # -------------------------------------------------------------------------------------------
  # 13. Safety logic of the target
  # -------------------------------------------------------------------------------------------
  # EXC-012: lines and output enable into the own synchronizers of the bus checker (CDC-010),
  # and the test errors of the target engines (CDC-002)
  set_false_path -to [get_pins {u_sfty_tgt/*u_sync_scl/*u_dont_touch_sync2ff/D
                                u_sfty_tgt/*u_sync_sda/*u_dont_touch_sync2ff/D
                                u_sfty_tgt/*u_sync_oe/*u_dont_touch_sync2ff/D
                                u_tgt_cdc/*u_sync_inj_par/*u_dont_touch_sync2ff/D
                                u_tgt_cdc/*u_sync_inj_hdr/*u_dont_touch_sync2ff/D}]
}

###############################################################################
# End of vlsit_i3c.sdc
###############################################################################
