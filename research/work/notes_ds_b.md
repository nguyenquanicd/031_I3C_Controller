# Datasheet notes, batch B (D08-D12)

Companion to `evidence_ds_b.csv`. Page locators are PDF page indices (`p.N`), not printed page numbers, unless noted. Text is paraphrased; identifiers (register and signal names) are quoted as they appear in the source.

Extraction: pdftotext (layout) on the full D08, D09 and D12 files, D10 p.500-620 (I3C section 5.8 is p.526-595) and D11 p.5120-5320 (section 12.1.4 starts at p.5135; the register chapter continues past p.5240 with DEV_ID/SIR_MAP registers, which were only scanned by heading). Some tables come out column-scrambled: D08 Table 2.2 (p.19) and D12 Table 49 (p.201). For those tables, each mapping of a CCC to its row was checked against the surrounding text.

---

## D08 - Lattice I3C Target IP User Guide (FPGA-IPUG-02227, IP v3.8.0, Sept 2026)

**Spec and roles.** The guide claims compatibility with MIPI I3C v1.1.1 (p.12, s1.4) and refers to MIPI I3C Basic v1.1.1 Errata 01 (p.22). The IP is target-only. When paired with the separate Lattice I3C Controller IP it gives Secondary Controller capability (p.24, s2.12).

### 1. Block architecture
- The block diagram (p.14, Fig 2.1) shows three bus front ends: an APB-to-LMMI bridge, an AHB-Lite-to-LMMI bridge, or native LMMI. These feed the CSR block, per-target Tx/Rx FIFOs (Target 0..n) and the I3C Target Core. Outputs are `int_o` and `tgt_rst_o`.
- Clock domains (p.15, Fig 2.2; s2.2.1). The system clock `clk_i` runs at 0.8-50 MHz (default 25) and clocks the FIFOs, register access, timing control and the secondary-controller logic. The core runs on `scl_io` (up to 12.5 MHz). CDC blocks sit between the domains. `sda_io` also clocks the START-detect and target-reset-pattern registers (p.78, s7.4).
- Reset is a single asynchronous active-low `rst_n_i`. Software must wait 20 `clk_i` cycles after deassertion (p.16, s2.3).
- FIFOs have power-of-two depths from 64 to 1024 and can be built in EBR, LUT or HARD_IP (p.28, Table 3.1). An optional "Direct FIFO Interface" gives a valid/ready byte stream per logical target (p.32-33).
- One instance can hold up to 4 logical targets, each with its own PID, DCR and static address (p.26, s2.14; p.29). In ENTDAA, Target 0 has the highest priority.
- Max SCL is 12.5 MHz push-pull (p.12). HDR-DDR is optional ("Bus Type = HDR-capable", p.28-30).
- No FSM description is published. The programming flow chart is on p.27 (Fig 2.18).

### 2. Register / software model
- Registers are 8 bits wide. The address space is 1 KiB with byte offsets or 4 KiB with DWORD offsets. In a multi-target build, address bits [9:8] (byte) or [11:10] (DWORD) select the target (p.34-36, Table 5.2).
- Data path: there is no command/response queue. Software writes the Tx FIFO before a private read or IBI and reads the Rx FIFO after a write. Interrupt mode or polling can be used (p.14, p.17).
- IBI payload and private-read data share the Tx FIFO. Interleaving them can send wrong data (p.23, s2.10.4, a documented limitation).
- Interrupts are in groups Status/Enable/Set 1-6 (p.49-55). Each group has a "Set" register, a write-only test trigger. Error sources include `da_par_err`, `tbit_err`, `hdr_ddr_frm_err/par_err/crc_err/mon_err`, `read_aborted` and `ibi_payld_terminated`.
- Soft resets (p.47, s5.31): `ip_main_rst` (whole IP including DA), `ip_core_rst` (core state and FIFOs, keeps DA and CCC settings), `ip_csr_rst`, `tx_fifo_rst` and `rx_fifo_rst`.
- `txfifo_empty_rd_nak` (p.47) chooses the response to a read when the Tx FIFO is empty: return 0xFF data or NACK the address.
- The secondary-controller register window sits at offset 0x80+ (byte) or 0x200+ (DWORD) through the controller IP (p.55-66). It holds DEFTGTS count and FIFO pointers, `get_acccr_auto_resp`, GETCAPS/GETSTATUS 0x91 fields and `set_device_role`.
- DMA: none is documented.
- Init sequence: Fig 2.18 (p.27). A driver API is documented separately in FPGA-TN-02338 (p.11).

### 3. Pad / electrical
- With the internal I/O primitive, `scl_io`/`sda_io` are bidirectional and the pad PULLMODE must be set to I3C (p.78, s7.4).
- Without it, `ext_scl_i`, `ext_sda_i/o/oe` and the pull-up resistor controls come out as ports (p.28, p.31). The guide notes that some FPGA I/Os may not support I3C.
- The example design recommends adding pull-up resistors if needed (p.74).
- Data is push-pull. I2C read data is driven open-drain (p.18).
- Voltage, high-keeper and I/O standard values: unknown (not documented).

### 4. Area / resources (Appendix A, p.82-83; Synplify Pro, Radiant 2023.2/2024.2)

| Device | Default config: Fmax (MHz) / regs / LUT4 / EBR | HDR-capable config: Fmax (MHz) / regs / LUT4 / EBR |
|---|---|---|
| LFCPNX-100 | 100.03 / 766 / 1829 / 2 | 119.80 / 924 / 2489 / 2 |
| LIFCL-40 | 133.7 / 767 / 1817 / 2 | 133.4 / 924 / 2489 / 2 |
| LAV-AT-E70 | 249.5 / 793 / 1861 / 2 | 162.9 / 939 / 2492 / 2 |
| LN2-CT-20 | 200.00 / 937 / 1997 / 2 | 192.35 / 1101 / 2669 / 2 |

No DSPs are used in any configuration.

### 5. Licence / patents
- The IP is provided at no additional cost with Lattice Radiant (p.13, s1.5).
- Copyright 2026 Lattice. The notice says Lattice trademarks and patents are listed at latticesemi.com/legal (p.2). No I3C-specific patent statement.
- The disclaimer bans life- and safety-critical use (p.2).

### 6. Limitations / contradictions
- Not supported (p.12): HDR-TSL, HDR-TSP, HDR-BT, virtual target, synchronous timing and async time stamping other than mode 0, group addressing, monitoring-device early termination, D2D tunnelling and multi-lane.
- "Virtual target" is listed as not supported and BCR[4] is fixed to 0 (p.36). Yet the IP exposes up to 4 target addresses (p.26). The evidence CSV records F30 as present with this caveat.
- Table A.1 (p.82, LFCPNX) is not monotonic. Turning IBI and Hot-Join off raises registers and LUTs (789 / 1927) above the default (766 / 1829). LIFCL-40 shows the expected drop (697 / 1470).
- Only one Pending Read Notification can be outstanding at a time (p.23).
- RSTACT and DEFTGTS are not supported inside HDR-DDR (p.25, Table 2.5).
- The CCC support table (p.19) extracts with scrambled columns. Its exact per-CCC R/O/C markings need checking against the PDF view.

---

## D09 - AMD AXI I3C Bus Interface v1.0 Product Guide (PG439, v1.0, 2024-2025)

**Spec and roles.** The guide claims MIPI I3C v1.1.1 compatibility (p.4, p.9). There are three build-time roles (p.4; p.50 Table 68 DEVICE_ROLE): SDR-only Primary Controller (0), SDR-only Target (1) and SDR-only Target with Secondary Controller (2).

### 1. Block architecture
- Block diagram (p.8, Fig 1): an AXI4-Lite register block, a FIFO module, and a Controller/Target/SC control FSM with clocking and I/O control.
- The FIFO module has four FIFOs (p.8-9): Command, Write data, Read data and Response, all reached through AXI register addresses.
- Depths are set by parameter (p.50, Table 68): CMD/RESP 16/32/64 and WR/RD 16/32/64/128. The write FIFO has a programmable-full threshold (GUI only).
- Clocking: there is a single clock, `s_axi_aclk` at 100-300 MHz. SCL is derived from it and must satisfy AXI_CLK >= 14 x SCL. SCL ranges from 10 kHz to 12.5 MHz (p.47, p.51).
- Transfers are up to 4095 bytes per command (p.32). There is a read/write timeout parameter (100-50000 us, p.50).
- The target uses fixed minimum timings (p.37, Table 49): tSU_STA 19.2 ns, tHD_STA 38.4 ns, tAVAIL 1 us, tIDLE 200 us.
- No FSM detail is published.

### 2. Register / software model
- The register map is vendor-specific, with 37 registers from 0x00 to 0x90 (p.12-13, Table 4). It is not HCI.
- Command word fields (p.32, Table 42): CMD_TYPE (I2C or SDR), TOC, PEC_EN, DEV_ADDR_RW, a 12-bit byte count and a 4-bit TID.
- Response word fields (p.34, Tables 45-46): TID, R/W, RESP_CODE and NUM_BYTES. On any error the controller parks in STOP until software sets RESUME (p.34).
- CCC sequencing is done by software. A direct CCC takes two back-to-back commands. In ENTDAA software loads the address and parity for each device (p.41-44, p.53).
- Target-side responses (p.35-36, Tables 47-48) carry an auto-incremented CMDID. Special ID 0xF marks IBI, Hot-Join and SC events. Response codes cover T-bit error, ENTDAA parity, illegal CCC, timeout and PEC.
- Interrupts: a single `interrupt` pin. AXI_I3C_INTR_STS_EVT has rising-edge and falling-edge mask registers (p.17-21).
- IBI acceptance table: internal SPRAM with up to 128 entries of target address + BCR (p.27).
- PEC uses CRC-8 per JEDEC and works in both roles (p.41, p.54, p.60).
- Init sequence (p.52, p.55): hold s_axi_aresetn for 1 ms, apply full soft reset, wait 10 idle clocks, program timing registers, then set EN.
- DMA: none is documented.

### 3. Pad / electrical
- The design expects external 3-state buffers acting as open-collector drivers, plus mandatory external pull-ups (p.6, p.9, p.39).
- AMD FPGA I/Os cannot switch pull-ups dynamically between open-drain and push-pull. The `sda_pullup_en`/`scl_pullup_en` outputs are meant to drive an external switch (p.11, Table 3 note).
- The I/O standard section is "not applicable" (p.51).
- Voltage and high-keeper: unknown.

### 4. Area / resources
- No figures in the document. It points to the external "Performance and Resource Use" web page (p.5, p.9).

### 5. Licence / patents
- Distributed under the AMD Core License Agreement. A purchased licence is needed for full use. Vivado enforces licence checks at synthesis, implementation and write_bitstream (p.7).
- Copyright 2024-2025 AMD (p.77). No patent statement.

### 6. Limitations / contradictions
- Unsupported (p.6, p.9): all HDR modes and multiple SDA lanes.
- Target limitations (p.37):
  - fixed 100 us read timeout;
  - TE5 handled by NACK;
  - stall on CCC parity error until an HDR exit;
  - 60 us TE0/TE1 timeout;
  - the dynamic address is not written automatically: software must copy it into AXI_I3C_ADDRESS after ENTDAA, SETDASA or SETAASA (p.55-56).
- Mixed I2C+I3C traffic needs the controller disabled and the timing registers reloaded between the I2C and I3C phases (p.52).
- MWL and MRL are limited to 12 bits (p.28).
- GETMXDS supports only formats 1 and 3. GETCAPS supports only formats 1 and 2 with defining byte 0x91 (p.30-31).
- Group addressing is unclear. AXI_I3C_ADDRESS has a GROUP_ADDRESS field (p.15) and DEFGRPA appears in the handoff list (p.61), but no SETGRPA behaviour is documented.
- Typos: AXI_I3C_IBI_TARGET_ADDR and AXI_I3C_TARGET_ADDR_BCR are both shown at offset 0x60 (p.27). The Hot-Join step on p.54 names the wrong register for HJ_STS.
- The example design does not support the Secondary Controller configuration (p.65).

---

## D10 - Altera Agilex 5 HPS Technical Reference Manual (814346), section 5.8 I3C Controller (p.526-595)

**Spec and roles.** No MIPI version is claimed in the I3C section. S0-S5 handling refers to "version 1.0 of the MIPI I3C specification" (p.590). There are two hard instances (p.527): I3C0 is master-only and I3C1 is a secondary master that can act as master or slave. Only single-master systems are supported (p.533). The I3C section does not name Synopsys DesignWare. That attribution rests on the register naming, not on a statement in the text.

### 1. Block architecture
- Block diagram (p.529, Fig 185) modules:
  - APB interface and register block (32-bit registers);
  - interrupt controller (single pin);
  - DMA handshake;
  - async queue block with Tx/Rx queues;
  - RAM access control with SPRAM, plus data packing and unpacking;
  - master transaction FSM;
  - slave transaction FSM.
- Clocks: `pclk`, `core_clk` and `dma_clk`. Resets: `presetn`, `core_rst` and `dma_rst` (p.529). The queues cross between the slave-interface (APB) clock and `core_clk`.
- Data rate up to 12.5 Mbps. Up to 65536 bytes per command and up to 8 slaves (p.527).
- Queue and FIFO depths: not stated in the PDF. The register map is only in the external HTML/ZIP (p.594).
- Timing parameter tables (p.553-555): OD/PP/FM/FM+ counts, bus free/available/idle, SDA hold, and extended-termination low counts.

### 2. Register / software model
- Command queue (COMMAND_QUEUE_PORT) structures (p.540-545):
  - transfer command (PEC, TOC, RnW, SDAP, ROC, DBP, SPEED, DEV_INDX, CP, CMD, TID);
  - transfer argument;
  - short data argument;
  - address-assignment command (DEV_COUNT, DEV_INDX).
- Response queue (RESPONSE_QUEUE_PORT, p.545-546): ERR_STS, TID, CCCT, DL.
- IBI queue: IBI_QUEUE_STATUS and IBI_QUEUE_DATA, with chunked IBI data (IBI_DATA_THLD) (p.566, p.571-572).
- DAT and DCT exist when IC_HAS_DAT=1 (p.548). SIR and MR reject are per DAT entry on the master-only instance, or a 32-bit vector indexed by mod32 of the address on the secondary-master instance (p.537-539).
- Interrupt registers: INTR_STATUS, INTR_STATUS_EN, INTR_SIGNAL_EN and INTR_FORCE (p.533).
- Slave descriptors (p.564): TX command and RX/TX response. DEFSLVS is reported with TID 4'b1111.
- Init order (p.565-568): thresholds (QUEUE_THLD_CTRL, DATA_BUFFER_THLD_CTRL), interrupt enables, DEVICE_ADDR (the master self-assigns its DA), timing registers, then enable.
- DMA: SDMA handshake for TX/RX data only, not for commands or responses. Thresholds must equal the DMAC burst size, aligned to 4 bytes because APB3 has no byte enables (p.532-533, p.593-594).
- HCI hints: names such as HC_CONTROL (p.539) and a flow-chart label "HCI Master IBI_Queue_Status Register" (p.572). No compliance with the MIPI HCI spec is claimed.

### 3. Pad / electrical
- `i3c<#>_sda_pullup_en` drives an OD pull-up or current source in master mode. In FPGA routing, `*_oe` switches the pad between OD(0) and PP(1) (p.530-531, Tables 242-243).
- Board guidance (p.594): 4.7-20 kOhm weak pull-ups are shown. Altera recommends 1 kOhm pull-ups for bus loads up to 50 pF and IBIS verification.
- FPGA I/O needs the GPIO IP with "Enable dynamic pull-up" and the HVIO buffer configured with no clock. Example GPIO instance code is given (p.595).
- No spike filter is included. The external filter must be added by the integrator; the controller only gives an enable control (p.554, p.558).
- Electrical timing is deferred to the Agilex 5 device data sheet (p.555).
- Voltage and high-keeper: unknown.

### 4. Area / resources
- Not applicable (hard IP). No gate count.

### 5. Licence / patents
- Altera TRM. No I3C-specific licence or patent text in the extracted section.

### 6. Limitations / contradictions
- Not supported (p.528): dynamic reconfiguration, Hot-Join, HDR/DDR, I2C 10-bit addressing, clock stretching, high-speed mode.
- HDR contradictions:
  - the slave CCC list still includes ENTHDR0-2 and GETHDRCAP (p.559);
  - error codes cover CRC, frame and overflow "only for HDR" (p.546);
  - push-pull notes mention HDR-DDR/TS (p.555);
  - slave-disable text describes HDR-mode behaviour (p.592).
  These look like leftovers from generic IP documentation.
- Hot-Join contradiction: Hot-Join is listed unsupported (p.528), yet DAA is said to assign a device that joins an already configured bus (p.534) and tAVAIL is described "to generate Hot-Join" (p.554).
- Device count contradiction: "up to 8 slaves" (p.527, p.594), while ENTDAA count is limited by the DAT/DCT configuration (p.535).
- Slave S6 error is not supported (p.590). In I2C mode the slave cannot end an underflowing read (p.561).
- The JEDEC sideband features are a notable extra:
  - broadcast CCCs can be sent at I2C FM speed (DEVCTRL, SETHID) (p.557);
  - bus reset can be a timed SCL-low reset or an HDR-exit pattern (p.557-558).

---

## D11 - TI J7200 DRA821 TRM (SPRUIU1D, Dec 2024), section 12.1.4 I3C (p.5135-5240+)

**Spec and roles.** No MIPI version is claimed. I3C_CTRL.I3C_11_SUPP switches tCASr between the v1.0 and v1.1 interpretations (p.5171). The IP is Cadence: I3C_REV_ID shows VID 0xCAD and PID 0x13C, described as a "CDNS IP portfolio" identifier (p.5169). There are two instances, MCU_I3C0 and I3C0 (p.5135). Modes are master, multi-master, secondary master and slave (p.5136).

### 1. Block architecture
- Block diagram (p.5143, Fig 12-177): MMR/APB, an ECC aggregator, a wrapper, and clock/reset/power management. Pads are SCL, SDA and SDAPULLEN.
- Clocks are PCLK (configuration) and SCLK (system). MCU_SYSCLK0/6 (p.5139) and MAIN_SYSCLK0/4 (p.5141).
- The SCL base period must be 4 system-clock cycles (p.5144). Achievable SCL: 8.33 MHz at 100 MHz, 10.375 MHz at 166 MHz, 10 MHz at 200 MHz (Table 12-332). The maximum is 10.375 MHz, pure bus only (p.5136).
- Memories (p.5135-5136; depths are encoded in CONF_STATUS0/1, p.5167-5168):
  - CMD0/CMD1 FIFOs;
  - TX, RX and IBI_DATA FIFOs;
  - command response queue;
  - IBI response queue;
  - one immediate-command slot;
  - slave DDR TX/RX FIFOs.
- Retaining registers DEV_ID0..11: 12 sections, with DEV_ID0 for the master itself. CONF_STATUS0.DEVS_NUM is 0xB (p.5147, p.5167). The SIR map holds 11 devices (p.5151).
- Interrupt outputs: I3C_INT, NONFATAL_INT, FATAL_INT, and PCLK/SCLK ECC uncorrected (p.5140, p.5142). This is a safety-oriented integration (ESM routing).

### 2. Register / software model
- A command is two 32-bit words. The payload goes into TX FIFO, then CMD1, then CMD0. Writing CMD0 starts execution unless MCS_EN is set (p.5153, p.5171).
- Response: I3C_CMDR returns ERROR, XFER_BYTES and CMD_ID (p.5187).
- Vendor XMIT modes (00/01/10/11) build register sub-address frames, with an optional 16-bit sub-address (p.5153). BCH/RSBC give a short directed CCC (p.5149-5150).
- HDR-DDR is mostly assembled by software. Firmware builds the 20-bit command, data and CRC words in the TX FIFO and checks the read CRC5 itself (p.5158-5160).
- Interrupt registers: IER/IDR/IMR/ICR/ISR sets for master and slave (p.5145).
- Hot-Join response: HJ_ACK, then either automatic DAA or broadcast DISEC (HJ_DISEC) (p.5152).
- DMA: explicitly not supported (p.5136).
- Power-on sequence (p.5156):
  1. retaining registers;
  2. prescalers;
  3. BUS_MODE, AHDR_OPT, HALT_EN;
  4. DEV_EN.
- Not HCI.

### 3. Pad / electrical
- SCL and SDA are emulated open-drain output buffers. SDAPULLEN enables an open-drain-class pull-up during the OD phase (p.5138, Table 12-324).
- The typical connection shows a high-keeper pull-up and an active strong pull-up (p.5137, Fig 12-173).
- OD low period must be at least 160 ns, set via OD_LOW (p.5145).
- I/O timing and buffer type are deferred to the device data sheet (p.5135, p.5138).
- Voltage: unknown in this section.

### 4. Area / resources
- Not applicable (hard IP).

### 5. Licence / patents
- TI TRM, Copyright 2020-2024 TI (page footers). No patent statement in the section.

### 6. Limitations / contradictions
- Not supported (p.5136):
  - HDR-TSL/TSP;
  - mixed bus;
  - Hot-Join generation as secondary master;
  - IBI generation as slave;
  - DMA;
  - time stamping;
  - GPIO interface;
  - static addressing;
  - SETXTIME/GETXTIME, SETBRGTGT, GETMXDS.
- Contradictions:
  - BUS_MODE still encodes mixed fast and mixed slow modes (p.5172), and the I2C prescaler remains (p.5173).
  - A full SETDASA static-device procedure is given (p.5156) even though static addressing is "not supported for this device" (p.5146).
  - GETMXDS_DC appears in the CCC table (p.5151), and that table's GETSTATUS/GETACCMST/GETMXDS descriptions are shifted by one row.
  - HJ_INIT exists (p.5172) although HJ generation is unsupported.
  - The text says "three I3C controllers" (p.5143) but only two instances are listed.
  - The asymmetric push-pull section refers to an old command name, "GETMSCL" (p.5144).
- The immediate command is limited to CCCs with at most 4 bytes of payload, so GETPID and DEFSLVS cannot use it (p.5153).
- ENTTM test-mode detection exists in the slave (p.5197), and so does vendor test mode (p.5200).

---

## D12 - Bosch Sensortec BMI323 IMU datasheet (BST-BMI323-DS000-13, 2026), target-only sensor

**Spec and roles.** The device is an I3C target (slave) compatible with MIPI I3C v1.0 (23 Dec 2016) and the v1.0 FAQ (8 Dec 2017) (p.197). It shares pins with SPI and I2C. The default interface at power-up is I2C. It switches to I3C on the first 7'h7E and stays in I3C until soft reset or power-down (p.195, Table 40).

### 1. Block architecture (interface only)
- SDR up to 12.5 MHz (p.2, p.197). SCX is SCL and SDX is SDA. Register words are 16 bits. An I3C read returns 2 dummy bytes first (p.14, p.197).
- Fixed identity: PID = MIPI ID 0x0770, Bosch ID, instance bit 12 strapped by the SDO pin; DCR 0xEF; BCR 0x06 (SDR only, IBI with MDB). 7'h7D is additionally reserved (p.198).
- Timing control (p.57-58, s5.15):
  - asynchronous mode 0 via SETXTIME 0xDF/0xFF;
  - synchronous mode via SETXTIME 0x3F/0x9F/0x8F with ODR 6.25-800 Hz;
  - I3C_TC_SYNC_TPH/TU/ODR registers.
- Master clock stall: the bus is released after 100 us only if a sensor is enabled. Otherwise the I2C watchdog (1.25 or 40 ms) resets the interface (p.202, p.117).

### 2. Register / software model (host side)
- IBI is disabled at power-up and enabled by ENEC ENINT. Software must send DISEC before RSTDAA (p.200).
- The MDB packs FIFO, DRDY and feature IRQ flags (Table 48). IBI routing is chosen per interrupt with INT_STATUS_IBI (p.50).
- Supported CCCs (p.201, Table 49; table rendering misaligned):
  - ENEC/DISEC, ENTAS0, RSTDAA, ENTDAA, SETDASA, SETNEWDA;
  - GETPID/BCR/DCR/STATUS;
  - SETXTIME/GETXTIME.
- Unsupported CCCs: GETACCMST, GETMXDS, GETHDRCAP, ENTHDRx (ENTHDR0 is only recognised), and the direct SETMWL/SETMRL/GETMWL/GETMRL.
- Errors (p.65): ERR_REG.i3c_error0 flags SDR parity or read-abort. ERR_REG.i3c_error3 flags S0/S1 and auto-recovers after 60 us.
- DMA and queues: not applicable.

### 3. Pad / electrical
- VDDIO 1.08-3.63 V. VIL 0.3 VDDIO and VIH 0.7 VDDIO for SPI, I2C and I3C (p.2, p.8).
- External pull-ups go to VDDIO (p.197).
- IO_PAD_STRENGTH.if_drv sets a 3-bit drive strength. if_i2c_boost raises SDX drive in I2C (p.116).
- I3C clock limit: 12.5 MHz with at most 30 pF load and VDDIO >= 1.62 V. Below that the limit is 2-8 MHz (p.195, Table 41).
- The I2C legacy timing table, including tSPIKE 0-50 ns, is reprinted from MIPI with permission (p.202).
- OD/PP switching and high-keeper behaviour: unknown.

### 4. Area / resources
- Not applicable.

### 5. Licence / patents
- Copyright Bosch Sensortec GmbH 2026, all rights reserved, "also ... in the event of applications for industrial property rights" (page footer).
- The MIPI timing table is reprinted with MIPI's permission, and redistribution is restricted (p.202).

### 6. Limitations / contradictions
- I2C mode is left when 7'h7E is first seen, not when a dynamic address is assigned. This differs from the usual I3C target behaviour (p.195).
- S0/S1 recovery uses a 60 us timeout described as "as if" an HDR exit had been seen, rather than an explicit exit-pattern detector (p.65).
- The 100 us stall release depends on whether a sensor is enabled (p.202).
- Table 49 (p.201) prints misaligned. The pairing of the Supported column with each CCC was taken from the code rows and checked against p.15-16 (ENTDAA/SETDASA) and p.200 (RSTDAA).
