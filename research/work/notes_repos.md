# Implementation notes: open RTL repositories (R01-R06)

Scope: top modules, FSMs, interface and register files, README and in-repo documents only. Every clone HEAD matched its pinned commit (checked 2026-12-23). Locators use the short form `Rxx@<commit7>:<path>:<line>`. Feature evidence is in `evidence_repos.csv`. No code is copied here.

Status counts (present / absent / ambiguous / not-reported / n/a-role):

| Repo | present | absent | ambiguous | not-reported | n/a-role |
|---|---|---|---|---|---|
| R01 | 22 | 7 | 1 | 2 | 0 |
| R02 | 25 | 4 | 0 | 3 | 0 |
| R03 | 13 | 0 | 4 | 11 | 4 |
| R04 | 18 | 2 | 2 | 4 | 6 |
| R05 | 12 | 0 | 5 | 9 | 6 |
| R06 | 7 | 3 | 4 | 14 | 4 |

---

## R01 chipsalliance/i3c-core @ 9268761 (Apache-2.0, SystemVerilog)

- **Role:** I3C controller (Active Controller) and target (called "Standby Controller" mode) in one core. Built-time parameters `ControllerEn` and `TargetEn` select the roles (`src/ctrl/controller.sv:522,635`). Developed by Antmicro for Caliptra. It claims I3C Basic 1.1.1, HCI 1.2 and TCRI 1.0 (README).
- **Top and hierarchy:** `i3c_wrapper` (bus-adapter wrapper, `src/i3c_wrapper.sv:4`) → `i3c` (`src/i3c.sv`) → `hci` (CSR, queues, `dxt` DAT/DCT, `tti`), `controller` → `controller_active` (`flow_active`, `i3c_controller_fsm`, `i2c_controller_fsm`, `bus_*` helpers) and `controller_standby` (`controller_standby_i3c` with `i3c_target_fsm`, `ccc`, `ccc_entdaa`; `controller_standby_i2c` with `i2c_target_fsm`), `i3c_phy`, `recovery_handler` (OCP recovery), `interrupt`.
- **FSM style:** SystemVerilog `typedef enum` with binary encoding, a registered state and a combinational next-state block (Moore style with some combinational outputs).
  - `flow_active` (`src/ctrl/flow_active.sv:168`) has 19 states: Idle, WaitForCmd, FetchAddr, I2C/I3C Write Immediate/Regular, I3CRead, I2CRead, StallWrite/Read, DirectCCC, BroadcastCCC, DynamicAddrAssignment, WriteResp, InternalControlCommand, I3CBcastHeader, IBI and Error.
  - `i3c_controller_fsm` (`:65`) has the states Idle, Start, Address, BusTX, BusRX, BusReadContinuous, ReStart, IBI and Stop.
  - `i3c_target_fsm` (`:180`) covers Idle, RxFByte(Arb), CheckFByte, TxAckFByte, RxSByte, CheckSByte, RxPWriteData/Tbit, TxPReadData/TbitCont/TbitEnd, WaitRestart, DoCCC, DoneCCC, DoHotJoin (unreachable), DoRstAction, InHDRMode and the IBI states IbiDriveAddr through IbiTbitEnd.
- **Datapath and buffers:** HCI PIO queues hold 32-bit words. The CMD, RX, TX, RESP and IBI FIFOs are 64 entries each, with an 8-entry IBI buffer. DAT and DCT have 32 entries each. The TTI TX/RX descriptor and data FIFOs are 64 entries each (`src/i3c_defines.svh:8-29`). Width converters handle 8↔N bits. Queue thresholds are programmable (`hci/queues.sv:31-50`).
- **Host bus:** AHB-Lite (`hci/ahb_if.sv`) or AXI4 with optional AXI ID filtering (`i3c_wrapper.sv:15-23`). Registers are generated from SystemRDL (`src/rdl/*.rdl`). The HCI register map includes PIO, DAT, DCT, extended capabilities, TTI, the standby-controller block and the secure firmware recovery block.
- **Clock and reset:** one system clock `clk_i`, with SCL and SDA oversampled through 2-flop synchronisers (`src/phy/i3c_phy.sv:29-48`, can be removed with `DISABLE_INPUT_FF`). No SCL-clocked logic. P01 (p.2-3) notes that this design needs a high system clock (P01 cites 500 MHz in the docs of that time). I did not re-check that figure in the current docs.
- **PHY and pads:** the core exports `sda_o` / `scl_o`, `sel_od_pp_o` and `sda_oe_o` (target) and leaves the pad drivers to the integrator. `phy/buf_pp.sv` and `phy/bufs.sv` are behavioural pull-up/pull-down models. No high-keeper control was found.
- **Testbench and coverage:** cocotb/Verilator block tests, a UVM suite, Avery VIP tests and selected Avery compliance tests (`doc/cts-list.md`). Code coverage is published on GitHub Pages (README). The README also lists VCS, Verilator, Spyglass lint and RDC, and MeridianRDC. I did not open the `verification/` tree, so coverage numbers were not checked.
- **FPGA or silicon evidence:** target for Caliptra. I found no synthesis or resource figures in the files I reviewed.
- **Licence:** Apache-2.0. It depends on Caliptra RTL primitives (`caliptra_prim_flop_2sync`).
- **Defects and gaps:**
  - Hot-Join is not implemented (`src/ctrl/i3c_target_fsm.sv:220-221`).
  - GETMXDS and GETACCCR are tied to 0 (`controller_standby_i3c.sv:286-287`).
  - There are no HDR data modes, no group addressing and no DMA (PIO only, `configuration.sv:156`).
  - Known limitations (`doc/source/known_limitations.md`): SETDASA/SETAASA are accepted even when a dynamic address is already set; MRL/MWL are not enforced; CCC register updates raise no interrupt; PIOControl is unverified and may hang AXI; an inferred latch exists on `resp_desc`.
  - The README claim "operational in both Active and Secondary Controller Mode" is not backed by role-handoff logic.
- **Reuse verdict:** the strongest open reference for HCI/TTI register architecture, DAT/DCT, queue thresholds, target CCC coverage, virtual target and OCP recovery. Usable as a controller-plus-target baseline under Apache-2.0. Before reuse it would need Hot-Join, HDR-DDR and role handoff, and someone should check the Caliptra primitive dependencies and the oversampling clock requirement.

## R02 lowRISC/opentitan hw/ip/i3c @ 9f9fa30 (Apache-2.0, SystemVerilog)

- **Role:** Primary Controller and Target in one block. Software enables one role at a time. It targets HCI 1.2, TCRI 1.0 and I3C Basic 1.2 (README "Compatibility").
- **Top and hierarchy:**
  - `i3c_part_primary` (`rtl/i3c_part_primary.sv:14`) holds `i3c_reg_top` (TL-UL), the TL-UL windows and `i3c_core`. `i3c_core` contains `i3c_controller` (`i3c_controller_fsm`, `i3c_controller_trx`, `i3c_controller_ibi`, `i3c_controller_ccc`, `i3c_ctrl_req_gen`, `i3c_dat`/`i3c_dct`/`i3c_dxt`), `i3c_target` (`i3c_target_fsm`, `i3c_target_trx`, `i3c_target_ccc`, `i3c_targ_async_events`, `i3c_targ_start_req`, `i3c_target_rst`), `i3c_queues`/`i3c_buffer` (shared SRAM), `i3c_patt_detector`, `i3c_sync_data` and `i3c_phy`.
  - `i3c_part_secondary` (`rtl/i3c_part_secondary.sv`) holds `i3c_reset_detector` and is meant for a separate power domain.
- **FSM style:**
  - The controller command FSM uses an enum `i3c_ctrl_fsm_state_e` (`rtl/i3c_controller_pkg.sv:60-99`) with about 35 states. They include Inactive, Idle, CmdBegin, DATCapt, StartSDR, StopSDR, RepStSDR, CmdArb, WaitArb, WaitAckb, SendAckb, EnterDDR, ExitHDR, ReStHDR, CmdWord, TxData, TxCRC, RxData, RxCRC, CRR, HotJoin, IBICheck, IBIRxData, CCC, TargRst, DirectDrv, CmdDecErr and ErrFatal.
  - The controller transceiver `i3c_controller_trx.sv:113` uses a 7-bit output-encoded state. SCL and SCL_PP_En are driven directly from state bits to avoid glitches (line 108). This is a Moore machine with outputs encoded in the state.
  - The target transceiver `i3c_target_trx.sv:399` covers SDR, arbitration and HDR-DDR Tx/Rx states. The target FSM `i3c_target_fsm.sv:558` has the states Inactive, Idle, PrivXfer, IBI, CCC, CCC_Tx, CCC_Sr and CCC_P.
- **Datapath and buffers:** a single-port 2-4 KiB SRAM is split by software into logical controller and target queues (README, `doc/theory_of_operation.md:39`). A one-word prefetch hides contention. DAT and DCT have 32 entries by default, with a DAT cache. There are 2 virtual targets by default (maximum 4) and 8 group addresses.
- **Host bus:** TileLink-UL (`i3c_part_primary.sv:61`). Interrupts are `intr_hci_o` and `intr_targ_o`.
- **Clock and reset:**
  - The controller runs synchronously on the IP clock, 50 MHz nominal, with an optional half-cycle SCL-high extension through a negedge flop.
  - The target transceiver is clocked by SCL and inverted SCL through clock buffers (`i3c_clock_buf_en`, `i3c_clock_inv_en`). The CDC to the IP clock uses the toggle handshake in `i3c_sync_data` (`doc/theory_of_operation.md:48-63`).
  - The reset detector runs from SCL and SDA with an AON clock for its outputs.
  - Supported IP clock range is 50 MHz to 1.5 GHz (doc).
- **PHY and pads:** separate `scl_pp_en`, `sda_pp_en`, `sda_od_en` and `scl/sda_pu_en` controls (`rtl/i3c_phy.sv:14-40`), a high-keeper enable register `SCL_HK_EN` (`data/i3c.hjson:1341`) and two output-driver styles (`rtl/io_sep`, `rtl/io_vod`). Per `implementation_status.md`, `ctrl_scl_pu_en_o` is always deasserted and the VOD glitch check is pending.
- **Testbench and coverage:** `data/i3c_testplan.hjson` maps testpoints (ctrl_smoke, tgt_smoke, ctrl_daa, tgt_virtual_targets, tgt_group_addressing and so on) to CTS v1.2. There is a pre-DV directed testbench (`pre_dv/tb`, 53 config scripts) and a UVM environment skeleton (`dv/`) with lint waivers. Coverage figures are not reported.
- **FPGA or silicon evidence:** intended for Earl Grey integration. No synthesis or area figures were found. `doc/design_parameters.md` says area has not been optimised when a role is excluded.
- **Licence:** Apache-2.0.
- **Defects and gaps:** `doc/implementation_status.md` lists them openly.
  - Controller ENTDAA is incomplete. Target ENTDAA is not implemented (TODO at `i3c_target_ccc.sv:516`).
  - Controller error reporting is partial (CE0/CE1 detection and halt-on-error).
  - RSTACT GET and most actions are incomplete. GETACCCR is acknowledged although role handoff is unsupported.
  - The target does not act on HDR Restart, and TE0 recovery is a TODO.
  - There is no DMA, no secondary controller, no HDR-BT or HDR-Ternary and no timing control.
- **Reuse verdict:** the most feature-rich open design: HDR-DDR on both sides, group addressing, virtual targets, an SCL-clocked low-power target with deep-sleep wake, keeper and PP/OD controls. It is a good architecture reference for low-clock operation (50 MHz). It is not drop-in reusable yet, because many features are partial and it depends on OpenTitan primitives (`prim_*`, TL-UL).

## R03 analogdevicesinc/hdl library/i3c_controller @ 2dd9c5a (dual GPL-2.0 or ADI-BSD, Verilog)

- **Role:** controller only, implementing a subset of I3C Basic. P01 describes this RTL.
- **Top and hierarchy:** `i3c_controller_host_interface` contains `i3c_controller_regmap` (AXI-Lite with `up_axi`, `util_axis_fifo` for CMD/CMDR/SDO/SDI/IBI), `i3c_controller_cmd_parser`, `i3c_controller_pack`/`unpack` and `i3c_controller_write_ibi`. `i3c_controller_core` contains `i3c_controller_framing`, `i3c_controller_word`, `i3c_controller_bit_mod` and `i3c_controller_patterns`. Vivado and Quartus packaging TCL files are included.
- **FSM style:** binary `localparam` encodings in Verilog-2001.
  - The framing FSM (`i3c_controller_core/i3c_controller_framing.v:127-132`) has the states SM_SETUP, SM_VALIDATE, SM_TRANSFER, SM_SETUP_SDO, SM_CLEANUP and SM_ARBITRATION.
  - The cmd_parser FSM (`cmd_parser.v:85-88`) includes SM_RECEIVE, SM_XFER_WAIT, SM_XFER_WAIT_READY and SM_CCC_WAIT.
  - The patterns FSM has SM_IDLE and SM_RUN with phase counters.
  - A word-command layer (`i3c_controller_word.vh:43-60`) encodes the I3C flowchart steps (BCAST_7E_W0, MSG_SR, TARGET_ADDR_OD/PP, CCC_OD/PP, DAA_DEV_CHAR, DYN_ADDR, IBI_MDB, I2C_TX/RX, TRP). The bit-level command set (`bit_mod.vh`) has OD and PP variants of write, read, ACK, start and stop.
- **Datapath and buffers:** 32-bit host FIFOs. The address widths CMD=4, CMDR=4, SDO=5, SDI=5 and IBI=4 give depths of 16/16/32/32/16 (`host_interface.v:39-43`). `MAX_DEVS` is 16. An offload BRAM holds 16 commands and SDO words and is replayed on `offload_trigger`. Its SDI stream feeds a DMA.
- **Host bus:** AXI4-Lite with a level IRQ.
- **Clock and reset:** `s_axi_aclk` for registers. The core clock is optionally asynchronous (`ASYNC_CLK`), with async `util_axis_fifo` CDC (`regmap.v:572-700`). The core is designed for 100 MHz or 50 MHz (`CLK_MOD`, P01 p.8).
- **PHY and pads:** a single tri-state control `t` with `sdo`/`sdi` and SCL as a push-pull output. The pad is an FPGA IOBUF/ALTIOBUF. A passive external pull-up is used (P01 p.8). There is no keeper. SCL high time is fixed at 40 ns at 100 MHz. Open-drain runs at a fixed 1.56 MHz (`bit_mod.v:36-41`).
- **Testbench and coverage:** none in this repository. P01 p.11 reports five SystemVerilog testbenches in the separate `analogdevicesinc/testbenches` repository. No coverage figures.
- **FPGA or silicon evidence:** hardware-tested on Cora Z7s (Zynq-7000) and DE10-Nano (Cyclone V) with an I3C test device and a Linux driver. Resource figures for I3C plus DMA on the Cora Z7s (P01 p.12 Table 4): 1714 LUT, 677 FF, 1.5 BRAM tiles, 0 MMCM.
- **Licence:** the per-file header offers a choice of GPL-2.0 or ADI-BSD. The ADI-BSD option is meant to allow closed bitstreams "as long as it attaches to an ADI device". The `.sdc` and TCL files carry ADIBSD with a patent disclaimer. Legal review is needed before reuse outside ADI parts.
- **Defects and gaps:**
  - IBI accepts the MDB only.
  - No Hot-Join, HDR data, target role or HCI.
  - CE1 and CE3 are not implemented (`cmd_parser.v:76`).
  - DAA needs software in the loop for each device (DAA_PENDING interrupt).
  - Stall times beyond the DAA first bit are not handled (P01 p.13).
  - FIFOs have no programmable thresholds.
  - Speed is selectable only in four grades.
- **Reuse verdict:** a compact FPGA-proven SDR controller with a clean command and receipt stream, a hardware-offload trigger and an upstream Linux driver. Good as a minimal controller reference. Not a full-feature base, and the licence restricts it.

## R04 NXP/i3c-slave-design @ e82a728 (BSD-3-Clause with NXP notes, Verilog)

- **Role:** target only (the free version of the NXP/Silvaco I3C slave, tag 1.1.11.a.0.1, December 2019, I3C Basic v1.0 plus SETAASA and SlaveReset). The RTL is in `unzipped/src` and is also shipped as a zip.
- **Top and hierarchy:** `i3c_apb_wrapper` (APB MMR, `i3c_apb_wrapper.v:146`) → `i3c_regs` + `i3c_full_wrapper` (CDC, FIFOs `i3c_internal_fifo`, `i3c_dma_control`) → `i3c_slave_wrapper` → `i3c_sdr_slave_engine`, `i3c_ccc_slave`, `i3c_daa_slave`, `i3c_exit_detector`. There is an optional `i3c_reset_detector` and an alternative autonomous form (`i3c_auton_wrapper` / `i3c_auton_wrap_full` + `i3c_autonomous_reg`, with a parameter checker `auton_display/check_auton_params.v`).
- **FSM style:** the SDR engine uses 4-bit binary `localparam` states (`i3c_sdr_slave_engine.v:454-466`): ST_WAIT_SrP, ST_WRITE, ST_A7_A0_RnW, ST_IBI_BYTE, ST_IBI9TH, ST_MACK, ST_ACK_NACK, ST_READ, ST_EV_A7_A0_RnW, ST_R9TH, ST_W9TH and ST_DAA. The engine is clocked on SCL edges. The CCC handler uses one-hot style channel codes (`CHAN_*`) selected by a casez on the first CCC byte (`i3c_ccc_slave.v:364-394`).
- **Datapath and buffers:** byte-wide to-bus and from-bus paths. Optional FIFOs have power-of-two depths (`ENA_TOBUS_FIFO`, `ENA_FROMBUS_FIFO`, `i3c_full_wrapper.v:125-126`) with TX/RX trigger levels (`i3c_regs.v:215-216`). There is an IBI byte or IBI FIFO and a DMA request/ack or trigger interface (`i3c_dma_control.v:119`).
- **Host bus:** APB, or the autonomous register interface for state-machine ASICs. The IRQ and wake-up outputs are `wakeup`, `raw_wakeup_irq` and `raw_wakeup_dma` (`i3c_apb_wrapper.v:171-174`).
- **Clock and reset:**
  - Three domains: SCL (engine), PCLK (APB and regs) and CLK_SLOW (bus-available and Hot-Join timing, `CLK_SLOW_*` parameters).
  - CDC uses the `sync_support.v` cells (SYNC_ASet_Seq2, SYNC_AClr_Seq2, SYNC_S2B and others) and is documented in the integration guide section 4.1.
  - `CLOCK_SOURCE.v` must be replaced by clock-safe cells for silicon, and the scan mux disables clock inversion.
- **PHY and pads:** `pin_SDA_out`, `pin_SDA_oena` and `pin_SDA_oena_rise` (for external-register pads, `PIN_MODEL`). Open-drain is used for ACK and arbitration, push-pull for read data. `i2c_spike_ok` lets the pad's spike filter run until I3C mode (`i3c_sdr_slave_engine.v:877`). There is no keeper.
- **Testbench and coverage:** none. The release notes say no verification vector set is included. Compile-time "assertions" catch parameters that are not allowed in the free version (`i3c_full_wrapper.v:1287-1297`).
- **FPGA or silicon evidence:** README says "for use in FPGAs and Silicon parts". No resource figures. R05 is an FPGA reuse (Arty A7).
- **Licence:** BSD-3-Clause with NXP notes (`README1ST.pdf`):
  - No third-party patent licence.
  - "Binary" includes FPGA, simulation and silicon.
  - Modified files distributed outside the company must carry a note that they were modified and that the originals come from NXP.
  - NXP does not take changes back.
  - Advanced features (HDR-DDR, ternary, time control, master, extended I2C) are only in the Silvaco commercial version.
- **Defects and gaps:**
  - HDR-DDR, ternary, time control, VGPIO, 10-bit SA and auto-DAA mapping are cut from the free version (`FREE_VERSION_CUT`).
  - There is a TODO about the DMA test in the free check.
  - Master Request can be raised as an event, but the free version cannot take the controller role.
  - No group addressing.
- **Reuse verdict:** a mature, silicon-oriented target with good CDC documentation and a permissive licence (with notice obligations). It is the best open target engine for SDR, CCC, DAA, IBI and HJ. It lacks HDR and has no bundled verification.

## R05 MIPI-Alliance/i3c_debug_target @ 12f2802 (BSD-3-Clause, Verilog + VHDL)

- **Role:** target only, as a demonstrator of MIPI Debug over I3C. It uses a Simplified Address-Mapped (SAM) network adapter that bridges I3C private transfers to AXI memory or a RISC-V debug transport.
- **Derivation from R04:** `hdl/i3ctarget/` holds the R04 lower layer only. `i3c_sdr_slave_engine.v`, `i3c_ccc_slave.v`, `i3c_daa_slave.v`, `i3c_exit_detector.v`, `i3c_params.v` and `CLOCK_SOURCE.v` are identical to R04 after line-ending normalisation (verified by diff). `i3c_slave_wrapper.v` differs in three places:
  1. default `ID_48B` = 48'h955555555509 (line 101);
  2. `priv_sz` is forced to 0 (line 125);
  3. two new outputs `oDoneBuff` and `oDoneRdy` expose the received-byte buffer.
  
  It does not include R04's APB wrapper, registers, FIFOs, DMA or reset detector. The NXP BSD terms are restated in `readme.md`.
- **What it adds:**
  - VHDL wrapper `i3c_target_vhdl.vhd` (only ID, BCR and DCR are generics; IBI, HJ, static address and mapping stay at their defaults of 0);
  - `hdl/na_link/` (Lauterbach, BSD-3): `i3c_target_access`, `na_link_sam_fifo`, `sam_axi` (SAM → AXI4 master);
  - two FPGA tops, `fpga_top_mem` (AXI RAM) and `fpga_top_riscv` (a Chipyard 1.13 Rocket tiny core with an AXI DTM);
  - VHDL testbenches `sim/tb_top_mem.vhd` and `tb_top_riscv.vhd` with a simulated controller package, a QuestaSim makefile, Vivado project scripts for Digilent Arty A7, and Lauterbach TRACE32 scripts.
- **FSM style:** same as R04 for the target. The na_link uses VHDL record-based FSMs (not detailed).
- **Clock and reset:** the SCL-domain engine is inherited. The SAM adapter uses a synchronous FIFO (`gen_sync_fifo`) in the system clock domain. The R04 CDC wrapper is not used, so the CDC between the engine's raw outputs and the system clock is only what the VHDL wrapper adds. I did not inspect it deeply.
- **PHY and pads:** NXP pin model. External pull-ups are required on Arty A7 (readme).
- **Testbench and FPGA evidence:** directed VHDL simulation and an FPGA bitstream flow with Lauterbach hardware debugger scripts (practical bring-up evidence). No resource figures.
- **Licence:** BSD-3 (MIPI Alliance 2025, `LICENSE`) for the repository, BSD-3 (Lauterbach) for na_link, and the R04 BSD with NXP notes for `i3ctarget/`. The modified `i3c_slave_wrapper.v` should carry the NXP "modified" note. Its header text is unchanged apart from whitespace and does not appear to add the note. Worth checking against the README1ST condition.
- **Reuse verdict:** useful as an FPGA integration example and a Debug-over-I3C reference. For the I3C feature set itself it adds nothing beyond R04 and has fewer features enabled.

## R06 mbits-mirafra/I3C_Controller_Design_IP @ dbaf49b (Apache-2.0, Verilog)

- **Role:** single-master controller (subset): SDR private read/write, ENTDAA, basic CCC, basic IBI and Hot-Join (README).
- **Top and hierarchy:** `i3c_top` (`rtl/i3c_top.v`) contains `i3c_reg_interface`, `i3c_cmd_ctrl`, `i3c_Tx_FIFO`, `i3c_Rx_FIFO`, `i3c_sdr_fsm`, `i3c_daa_fsm`, `i3c_device_table`, `i3c_bit_engine`, `i3c_scl_gen`, `i3c_ibi_detector`, `i3c_ibi_fsm` and `i3c_ibi_regs`. The HDR modules `i3c_hdr_fsm` and `i3c_hdr_ddr_engine` are instantiated (`:603`, `:633`) but excluded from scope.
- **FSM style:** binary `localparam`s, with separate state and next-state blocks.
  - SDR FSM (`i3c_sdr_fsm.v:65-77`): IDLE, SEND_ADDR, WAIT_ADDR, SEND_WR, WAIT_WR, RESTART, SEND_ADDR_R, WAIT_ADDR_R, SEND_RD, WAIT_RD, STOP, ERROR.
  - DAA FSM (`i3c_daa_fsm.v:51`): IDLE, SEND_7E_W, SEND_ENTDAA, REP_START, SEND_7E_R, ARB_BITS, ASSIGN, LOOP, STOP.
  - IBI FSM (`i3c_ibi_fsm.v:41-49`): IDLE, ACK_IBI, READ_ADDR, CHECK, CHECK_WAIT, READ_DATA, DONE, HOTJOIN.
  - Bit engine: IDLE, START, SHIFT, ACK, WAIT, STOP, PID_SHIFT.
  - SCL generator: Gray-like IDLE, RUN, STOP.
- **Datapath and buffers:** 8-bit TX and RX FIFOs of depth 16 (`i3c_Tx_FIFO.v:45`). Device table of 128 × 71 bits {PID, BCR, DCR, DA} (`i3c_device_table.v:25-41`).
- **Host bus:** custom parallel register port (`wr_en`, `rd_en`, `addrs[6:0]`, 32-bit write/read data, `i3c_top.v:33-41`). No standard bus and no interrupt output; status is polled.
- **Clock and reset:** single `clk` with asynchronous active-low `rst_n`. SCL and SDA are synchronised internally. No clock stretching.
- **PHY and pads:** `scl_i` and `sda_i` are `inout` ports with internal tri-state assignments (`i3c_top.v:282-286`). That is fine for FPGA but not suited to ASIC pad integration. The bit engine switches OD and PP through `sda_oe`.
- **Testbench and coverage:** no testbench in the repository. The project PDF claims release testing ("Verified" columns) but marks push-pull as "Failed / doesn't comply with MIPI spec". It cites bug fixes from email history. No coverage.
- **FPGA or silicon evidence:** none documented.
- **Licence:** Apache-2.0. `doc/` also redistributes `mipi_I3C-Basic_specification_v1-0.pdf`. Check its redistribution terms before mirroring the repository.
- **Defects and gaps:**
  - SCL frequency input tied to 12.5 MHz (`i3c_top.v:549`).
  - Read T-bit not checked (project doc).
  - Only the address-NACK error is handled; no retry or recovery.
  - The README and doc refer to `src/`, `i3c_controller_spec_v2.md` and `register_file.md`, which are not in the repository.
  - The register spec has field-width inconsistencies (README).
  - HDR code is instantiated but unverified.
  - Only a CCC subset (RSTDAA, ENTDAA, GETPID, GETBCR, GETDCR).
- **Reuse verdict:** an educational or student-grade controller. Not suitable as a base. At most a readable FSM decomposition example.

---

## Repository comparison

| Repo@commit | Licence | HDL | Role | Architecture | Interfaces | Testbench | FPGA / silicon evidence | Gaps | Reuse verdict |
|---|---|---|---|---|---|---|---|---|---|
| R01 chipsalliance/i3c-core@9268761 | Apache-2.0 | SystemVerilog | Controller + target (static role, no handoff) | HCI/TTI queues, DAT/DCT, oversampled single-clock FSMs, OCP recovery | AHB-Lite or AXI4; SDA/SCL + OD/PP select | cocotb, UVM, Avery VIP + selected CTS; coverage on GitHub Pages | Caliptra target; no figures in repo files reviewed | No HJ, no HDR data, no group, no GETMXDS, no DMA; several known limitations | Best HCI/TTI + recovery reference; reusable with work |
| R02 lowRISC/opentitan i3c@9f9fa30 | Apache-2.0 | SystemVerilog | Controller (primary) + target, one at a time | HCI PIO in shared SRAM, SCL-clocked target, toggle CDC, separate AON reset-detector partition | TL-UL; PP/OD/PU enables + keeper | Testplan to CTS 1.2, pre-DV TB, UVM skeleton | Earl Grey integration; no figures | Partial ENTDAA, errors, RSTACT; no DMA, BT/Ternary, timing control, secondary controller | Richest feature set (HDR-DDR, groups, VT, deep sleep); partial and OT-dependent |
| R03 ADI hdl i3c_controller@2dd9c5a | GPL-2.0 or ADI-BSD | Verilog | Controller | Command/receipt streams, word + bit modulation layers, offload trigger | AXI4-Lite, IRQ, AXIS to DMA; single tri-state | External repo (5 SV TBs per P01) | Cora Z7s / DE10-Nano hardware; 1714 LUT / 677 FF with DMA | MDB-only IBI, no HJ/HDR/HCI, fixed OD rate, CE1/CE3 missing | Compact FPGA-proven SDR controller; licence limits |
| R04 NXP i3c-slave-design@e82a728 | BSD-3 + NXP notes | Verilog | Target | SCL-clocked SDR engine, CCC/DAA blocks, 3-domain CDC, APB or autonomous registers | APB, DMA req/ack, IRQ, wake-up; SDA out/oena/oena_rise | None (release notes) | Stated for FPGA and silicon; no figures | Free cut: no HDR, time control, VGPIO, master | Best open target engine; add verification |
| R05 MIPI i3c_debug_target@12f2802 | BSD-3 (MIPI + Lauterbach) + NXP BSD | Verilog + VHDL | Target (Debug over I3C) | R04 lower layer + VHDL wrapper + SAM network adapter to AXI | Raw engine nets; AXI4 master | VHDL TBs (QuestaSim) | Arty A7 bitstream flow; Lauterbach scripts | Most target features disabled; no regs, FIFO, CDC wrapper from R04 | Integration and debug demo; not a feature base |
| R06 mbits-mirafra I3C_Controller_Design_IP@dbaf49b | Apache-2.0 | Verilog | Controller (subset) | Register-driven FSMs (SDR, DAA, IBI), device table | Custom parallel port; inout SCL/SDA | None in repo | None | Fixed SCL, PP flagged failed, few CCCs, no recovery, missing docs | Educational only |
