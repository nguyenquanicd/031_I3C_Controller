# Datasheet evidence notes, batch A (D01, D03, D04, D05, D07)

Scope: architecture, software model, pad/electrical, area, rights and limitations for the five sources coded in `evidence_ds_a.csv`. Locators use the PDF page index `p.N`. For RM0481 (D01) the printed page number is one less than the PDF index; for the others the two are equal. Text is paraphrased. "unknown" means the source does not document it.

## D01: ST RM0481 Rev 6, STM32H5 I3C (Ch.54 and Ch.55)

Identity and claims
- Ch.54 (p.2374-2494) covers STM32H543/553. Ch.55 (p.2495-2606) is the same peripheral for STM32H523/533/562/563/573, with autonomous Stop-mode DMA added (p.2496).
- Claims MIPI I3C v1.1 for an SDR-only peripheral. Roles: primary controller, secondary controller, and target that can start with an I2C static address (p.2374, Table 595 p.2377).
- Maximum SCL is 12.5 MHz (p.2374). The clock section uses FSCL max 12.9 MHz in its constraints (p.2383). The two figures do not match.

1. Block architecture
- Sub-blocks (Fig 722, p.2381): APB interface; TX, RX, C and S FIFOs; DMA requests; register file; event and interrupt generation; separate controller and target FSMs; clock and timing management; data/control serialization; bus I/O control.
- FIFOs (Table 597, p.2380): C-FIFO and S-FIFO each hold 2 32-bit control or status words and are used by the controller only. TX-FIFO and RX-FIFO each hold 8 bytes and are used by both roles. The table layout is garbled; the 2-word depth is read from the layout text.
- One instance per device (p.2380). There are no hardware trigger inputs on this product (p.2380).
- Clock domains (p.2382-2383): APB clock (i3c_pclk) for registers, DMA and interrupts; kernel clock I3CCLK (i3c_ker_clk) for protocol, FSMs and timing; plus the SCL domain. Each domain has a clock-request output.
- Kernel clock as controller: at least 2x fSCL. As target: more than 41.7 MHz for tHIGH, 52 MHz for tCASr, and 2.5x fSCL (32.3 MHz). APB clock: at least 5 MHz in general; 400 kHz is enough for I3C or Fm+ (p.2383).
- States: Disabled, Idle and Active (p.2384). Disabling partly resets the SCL and kernel domains and keeps the APB configuration (p.2385).

2. Register and software model
- Controller frames are lists of 32-bit control words in I3C_CR: MEND, MTYPE (private, header, CCC, legacy I2C, SCL stop), 7-bit address, RnW and DCNT (16-bit byte count, up to 64 KB-1). The words are pushed to the C-FIFO by software or DMA (p.2445-2446). Per-message status goes to the S-FIFO or I3C_SR.
- As target the block works in register mode. IBI, controller-role and hot-join requests are written to I3C_CR, and the C-FIFO is disabled (p.2445).
- The target's GET CCC answers come from registers: I3C_BCR, DCR, MAXRLR, MAXWLR, GETCAPR, CRCAPR, GETMXDSR and EPIDR (Table 604, p.2405-2408).
- Per-target controller table: I3C_DEVR1..4 with DA, IBIACK, IBIDEN, CRACK and SUSP (pending read) (p.2475). At most four targets can be managed for IBI and controller-role requests (p.2375).
- DMA has four request lines: rx, tx, tc (C-FIFO) and rs (S-FIFO) (p.2382).
- Interrupts: separate error and event lines. I3C_EVR holds per-event flags, I3C_IER the enables and I3C_CEVR the clears. I3C_SER holds the error detail: PERR with CODERR (controller CE0-CE3, target TE0-TE6), DERR, ANACK, DNACK, COVR, DOVR and STALL (p.2461).
- Controller init (p.2389): set CRINIT and HKSDAEN in I3C_CFGR; program TIMINGR0/1/2; set own DA in DEVR0; program DEVR1..4; set DMA enables, thresholds, TMODE, SMODE, HJACK, EXITPTRN, RSTPTRN and NOARBH in CFGR; set IER; then EN=1. A frame starts on the TSFSET trigger or on the first I3C_CR write (p.2390).
- Clock stalling as controller: one programmable value up to about 100 us, with separate enables for 7 bus phases (p.2379). IBI payload is up to 4 bytes, with pending-read MDB (p.2375, p.2378).

3. Pad and electrical
- Pins I3C_SCL and I3C_SDA are configured as alternate-function GPIO with no internal pull (p.2380). The pad type and voltage are not in the chapter (unknown here).
- An optional 20 mA Fm+ drive and an optional 50 ns analog spike filter exist for a target on an I2C bus. Both are switched off automatically when the first I3C header is seen (p.2384, p.2479).
- The controller has an SDA high-keeper option. When enabled, the weak pull-up drives the T bit instead of the open-drain class pull-up (p.2452).
- SCL runs in push-pull from the controller. SDA mixes push-pull and open-drain phases (p.2378).

4. Area: none documented.

5. Rights
- Closing ST notice: no IP licence is granted by the document (p.3776).
- "Portions copyright Synopsys" notices appear at p.3050 and p.3317, outside the I3C chapters. There is no patent statement specific to I3C.

6. Limitations and contradictions
- The 12.5 MHz feature claim versus FSCL max 12.9 MHz in the clock constraints (p.2374 vs p.2383).
- Ch.55 says the peripheral cannot wake the device from any Stop mode, yet in the next paragraph says that I3C and/or DMA can wake the device after autonomous transfers (p.2500).
- Table 595 rows for IBI, secondary controller, hot-join, target reset and timing control are misaligned in the extracted text. The coding assumes IBI, secondary controller, hot-join and target reset are supported in both roles and synchronous timing control on the controller only.
- Grouped addressing is controller-only. The target does not decode SETGRPA (Table 595, Table 604 p.2408).

## D03: ST LSM6DSO DS12140 Rev 3 (sensor, I3C target)

Identity and claims
- An SDR-only MIPI I3C slave interface, stated as compliant with I3C release 1.0 (p.22). Target role only.
- Uses the old terms master and slave.

1. Block architecture
- The digital interface is shared by SPI, I2C and I3C (p.22-24). Only interface behaviour is documented, with no internal I3C block structure.
- An INT1 strap at power-up selects the mode. Left floating (internal pull-down), I2C and I3C are both active. Tied to VDDIO, only I3C is active (p.24).
- The I2C antispike filters are not compatible with I3C timing. The I2C slave is disabled once a dynamic address is assigned. If I2C is also active, DAA must use Fm+ timing (p.24, notes to Fig 13 and Fig 14).
- The maximum I3C SCL rate is not stated (unknown). I2C slave timing is documented for Standard and Fast mode only (p.13).

2. Register and software model
- CCC set (Table 15, p.23): ENTDAA, SETDASA (static 0x6A or 0x6B by SDO pin), ENEC/DISEC, ENTAS0-3, SETXTIME/GETXTIME, RSTDAA, SETMWL/SETMRL, SETNEWDA, GETMWL/GETMRL, GETPID, GETBCR, GETDCR, GETSTATUS and GETMXDS, with default values.
- IBI sources are chosen per bit in INT1_CTRL/INT2_CTRL (FIFO threshold, FIFO overrun, FIFO full, data-ready and so on) (p.47).
- The bus-available time used for IBI is set by I3C_BUS_AVB (62h) to 50 us, 2 us, 1 ms or 25 ms (p.81).
- I3C can be turned off with CTRL9_XL I3C_disable (p.59). I2C is turned off with CTRL4_C I2C_disable (p.52).
- Error detection and recovery S0-S6 is listed with no host-visible reporting (p.22).

3. Pad and electrical
- VDDIO is 1.62-3.6 V. VIH is 0.7 VDDIO, VIL 0.3 VDDIO, VOH VDDIO-0.2 V and VOL 0.2 V, with a 4 mA maximum DC drive (Table 3, p.11).
- SCL/SDA are inputs without pull-up by default (pin table, p.38). Open-drain/push-pull drive and the high-keeper are not documented (unknown).

4. Area: not applicable (discrete device).

5. Rights: ST notice saying no IP licence is granted, (c) 2024 STMicroelectronics (p.162). No patent statement.

6. Limitations
- v1.0 device. No hot-join, RSTACT or HDR; HDR is explicitly excluded by "SDR only" (p.22).
- Table 15 is garbled in extraction, so codes and defaults are interleaved. The command names are reliable.

## D04: Espressif ESP32-P4 TRM v1.0, Ch.50 I3C Controller (p.3069-3129)

Identity and claims
- No MIPI I3C specification version is claimed anywhere in Ch.50 (unknown).
- Documented role: main master only, SDR-only (p.3070).
- The memory map lists a separate "I3C Slave Controller" block (p.916), and the GPIO matrix has i3c_slv_* signals (p.996). The TRM has no functional chapter for that slave block. The manifest describes Ch.50 as "master and slave", but the chapter covers the master only.

1. Block architecture (Fig 50.4-1, p.3071-3072)
- Sub-blocks: APB slave interface; async bridge; register block; command buffer; DAT and DCT buffers; response buffer; IBI data and IBI status buffers; TX and RX data buffers; data mux; framer/deframer; TX and RX control; a master transaction-control FSM; DMA interface to AHB GDMA.
- Clock domains: i3c_mst_pclk (APB) and the core clock i3c_mst_clk. The core clock comes from XTAL 40 MHz, REF 120 MHz or REF 160 MHz, and SCL is divided from it (p.3072).
- Buffer sizes:
  - TX and RX data: 32x32-bit each, so 128 bytes (p.3079).
  - DAT and DCT share a 60x32-bit RAM: 12 DAT entries and 48 DCT words, so 12 devices (p.3078).
  - Command buffer: 16 entries, inferred from the reset value 0x10 of CMD_BUF_EMPTY_CNT (p.3115).
  - IBI and response buffer depths are not stated.
- Throughput: 10-12.3 Mbps SDR at CMOS levels (p.3070). The maximum SCL frequency is not stated explicitly (unknown).
- Supports SDR0-SDR4, with lower SDR rates set by EXT_LOW_PERIOD1-4 (p.3086).

2. Register and software model
- Descriptor queues (p.3073-3076):
  - 64-bit command descriptors in three types: Address Assignment, Regular, and Immediate (up to 4 data bytes). Fields: TID (0-15), ROC, TOC, DEV_INDX, CP/CMD, MODE, DL.
  - Response descriptors with ERR_STS (codes 3, 4, 5, 6 and 9), TID and DL.
  - IBI status descriptors with ACK/NACK status, IBI_ID and DL.
- IBI: SIR only. Each target gets a 32-bit reject vector bit and a payload vector bit, indexed by a mod-32 hash of its dynamic address. The block can send an automatic DISEC after a NACK and can restart the interrupted command (p.3084).
- Init order (p.3087-3089): device control (BA_INCLUDE, AUTO_DIS_IBI, DMA enables, bit/byte order), then all timing registers, then buffer thresholds, then interrupt enables, then the DAT. Each transfer starts with a TRANS_START pulse.
- DMA moves data only, through the AHB GDMA linked lists, word-aligned (p.3080).
- One interrupt line, I3C_MST_INTR, with 15 sources including threshold and timeout-based buffer events (Table 50.6-1, p.3086-3087).
- Per-buffer soft resets in RESET_CTRL_REG (p.3105). A version ID register is present (p.3097).

3. Pad and electrical
- The block has OD/PP drive and scl/sda pull-up enable outputs (p.3071). Pins are routed through the GPIO matrix (p.996).
- Pad voltage, pull-up strength, high-keeper and I/O standard are not documented in Ch.50 (unknown).

4. Area: none.

5. Rights: Disclaimer and copyright notice saying no IP licence is granted, (c) 2026 Espressif (p.3764). No patent statement.

6. Limitations
- Legacy I2C has no clock stretching, multi-master, 10-bit or HS-mode (p.3070). No hot-join, secondary master, HDR or RSTACT.
- The ENTDAA DAT/DCT capacity caps the bus at 12 targets (p.3081).
- The IBI mod-32 address mapping restricts which dynamic addresses can be used (p.3084).
- Table 50.6-1 trigger descriptions are shifted one row in extraction.

## D05: Renesas RA4E2 User's Manual Hardware R01UH0996EJ0150 Rev.1.50, Ch.27 I3C (p.926-1146)

Identity and claims
- Described as a subset of MIPI I3C plus NXP I2C (p.926). Notes cite MIPI I3C Specification v1.0 and I3C Basic v1.0 (p.1000, p.1099).
- Roles: main master, secondary master and slave. One channel (p.926-927).
- Uses the v1.0 CCC names DEFSLVS and GETACCMST.

1. Block architecture (Fig 27.1, p.929)
- Sub-blocks: SFR file on APB; bit-rate control; timing control; main FSM; I3C master FSM; I3C slave FSM; I2C FSM; TX and RX control with a "ternary gen"; digital noise filters on SCLI and SDAI; TX and RX system FIFO control; status control; event output to ICU and ELC.
- Buffers: command data, TX and RX data, response status, receive status and IBI status. Each has a normal path and a high-priority path for the master.
- Queue sizes (p.965): normal command 4, normal response status 4, IBI data buffer 8, receive status 2, high-priority command 2, high-priority response 2. Threshold fields reach 16 DWORDs. The TX/RX data buffer depth is not stated as a number in the pages read.
- Clocks: PCLKA for registers and TCLK (I3CCLK) for the core (p.926). The internal reference clock is divided down from TCLK (p.943).
- SDR fSCL is 0.01-12.5 MHz (Table 44.33, p.1800). I2C modes are Fm, Fm+ and Hs (Tables 44.28-44.31, p.1795-1798).

2. Register and software model
- PRTS.PRTMD selects I3C FIFO buffer transfer (called HCI-equivalent) or I2C single-buffer transfer (p.930).
- BCTL holds BUSE, ABT (abort) and RSM (resume from Halt after any error) (p.930-931).
- Command descriptors (p.1020-1033) include an Address Assignment command and an Immediate transfer. A NOT_SUPPORTED error code exists.
- Device Address Table: DATBAS0..7 with per-device IBI and mastership-request reject bits (p.997). A Device Characteristic Table, DVCT, exists (p.938). Slave address slots are SDATBAS0..2 (p.999).
- DMAC/DTC can serve TX/RX data, commands, IBI status and receive status (p.979).
- Interrupt and status registers come in groups (status, enable, interrupt-enable, force): BST/BSTE/BIE/BSTFC (p.969-976) and the NT* queue status registers. Event link outputs exist (p.928).
- Init flowchart (p.1124): REFCKCTL/STDBR, then thresholds, then status and interrupt enables, then BCTL (HJACKCTL, BMDS, INCBA), then IBINCTL, then BFRECDT/BAVLCDT.
- Master-side vendor or reserved GET CCCs are not supported. Only SET CCCs via Immediate transfer are supported (p.1099-1100).

3. Pad and electrical
- External pull-up is required (SCOC note, p.949). An optional Fm+ slope-control circuit is available (p.940).
- Open-drain timing (Table 44.32, p.1799): tLOW_OD at least 200 ns, tHIGH up to 41 ns, tCAS per activity state, tAVAL 1 us, tIDLE 1 ms.
- Push-pull timing (Table 44.33, p.1800) at VCC 3.0-3.6 V. Cb is up to 400 pF for I2C (p.1795).
- Input spike removal depends on the digital filter stages (p.1795). The high-keeper is not documented (unknown).

4. Area: none.

5. Rights
- Renesas notice: no licence under patents or copyrights is granted, and Renesas disclaims liability for patent infringement (p.2).
- Content ownership and trademark notice (p.8); (c) 2026 Renesas (p.2).

6. Limitations and contradictions
- Hot-join: BCTL.HJACKCTL appears in the init flowchart (p.1124) but is not defined in the BCTL register (p.930), so it is coded ambiguous.
- "Ternary gen" appears in the block diagram (p.929), and CRC/frame errors and an "HDR Command Code" field exist (p.927, p.1029). However, only SDR mode is listed, and HDR modes are coded not-reported or ambiguous.
- No RSTACT or group CCCs (v1.0 set).
- Some wake-up control bits are noted as I2C-mode only (p.952).

## D07: Lattice I3C Controller IP User Guide FPGA-IPUG-02228-1.7 (IP v3.7.2), 90 pages

Identity and claims
- Claims MIPI I3C v1.1.1 compatibility (p.11). Roles: primary controller, or secondary controller with an embedded target (attribute) (p.14, p.41).
- The target registers live in a separate Target IP UG (FPGA-IPUG-02227) and are mapped at offset +0x80 (p.48).

1. Block architecture
- Functional diagram (Fig 2.1/2.2, p.13-14): register interface (LMMI, APB or AHB-Lite), CSR, TX FIFO, RX FIFO, I3C controller function, and an optional I3C target function.
- FIFO: depth 64-1024 (power of 2), built from EBR, LUT or hard IP (Table 3.1, p.41). An optional direct FIFO interface uses valid/ready signalling (p.47).
- Clocks (p.14-15):
  - clk_i is 0.8-50 MHz.
  - Core clock scl_src_i is clk_i/2 when clk_i is above 25 MHz, otherwise equal to clk_i. Alternatively an external src_clk_scl_i of 0.02-25 MHz is used.
  - SCL is at most half the core clock. The default is 12.5 MHz.
  - A clock-domain crossing sits between the CSR and core domains (Fig 2.3/2.4).
- Reset: rst_n_i is asynchronous. Wait 20 clk_i cycles after release (p.15).
- Open-drain SCL is formed by stretching the push-pull pulse by od_timer (0-15). It must be at least 200 ns; the default is 240 ns (p.42, p.51).
- Optional HDR-DDR engine (p.27-28, p.52).

2. Register and software model
- 1 KiB address space with 8-bit registers (Table 5.2, p.48-49): clock dividers, config, OD timer, pull-up disable, HDR-DDR config, soft reset, tx_start, secondary-controller status/role/timeout, DAA ACK counter, IBI read count/response/address, three interrupt status/set/enable banks, debug (bus condition, last NAK/ACK address), TX FIFO at 0x30 and RX FIFO at 0x40.
- Command model (p.16-17): software writes "user packets" (Control, Address, Length, Payload) into the TX FIFO and then starts with tx_start. Read data returns in the RX FIFO. No response queue.
- ENTDAA is a CCC packet listing the dynamic addresses to assign. PID/BCR/DCR can optionally be stored in the RX FIFO (p.21, p.50).
- IBI and hot-join (p.38): SCL is held at ACK until software writes ibi_resp, or the controller auto-NAKs while the TX FIFO is busy. The interrupted transfer is retried.
- One level interrupt, int_o (p.47). No DMA.

3. Pad and electrical
- With the internal I/O primitive: bidirectional scl_io/sda_io. Otherwise the external I/O exposes o/oe/i plus strong and weak pull-up enables per line (p.46).
- Pull-ups are under register control (p.51-52). Some FPGA I/Os may not support I3C, and a custom I/O is then required (p.42).
- I/O standard and voltage are not documented (unknown).

4. Area and resources (Appendix A, p.79-80; Synplify Pro, Radiant 2023.2 or 2024.2; Fmax measured with a 25 MHz target)

| Device | Default | +IBI/HJ | +Secondary | +HDR-DDR |
|---|---|---|---|---|
| LIFCL-40 (p.79) | 468 regs / 1032 LUT4 / 2 EBR, 69.6 MHz | 529 / 1220, 73.2 MHz | 1360 / 3312, 67.4 MHz | 1657 / 4430, 70.1 MHz |
| LAV-AT-E70 (p.80) | 462 / 1017, 133 MHz | 523 / 1205, 138.7 MHz | 1382 / 3256, 60.05 MHz | 1656 / 4565, 48.0 MHz |
| LN2-CT-20 (p.80) | 478 / 1154, 201.2 MHz | 531 / 1213, 211.3 MHz | 1397 / 3365, 181.9 MHz | 1673 / 4371, 160.4 MHz |

- LFCPNX-100 (Table A.1, p.79) gives about the same numbers, but its rows are garbled in extraction.
- No DSPs are used, and the EBR count is 2 in every configuration.

5. Rights
- The IP comes at no extra cost with Lattice Radiant (p.11).
- A footer on every page says (c) 2026 Lattice Semiconductor and that trademarks, patents and disclaimers are listed at latticesemi.com/legal.
- No open-source licence. No I3C-specific patent statement.

6. Limitations and contradictions
- Not supported (p.11): HDR-TSL, HDR-TSP, HDR-BT, synchronous timing and asynchronous time-stamping other than mode 0, monitoring-device early termination, D2D tunnelling and multi-lane.
- Table 2.12 still lists SETXTIME/GETXTIME as supported CCCs (p.24). This is consistent only as generic framing.
- Hardware validation readiness is "Final" on the Nexus families but "Preliminary" on CertusPro-NX, MachXO5-NX, Avant and Nexus 2 (Table 1.2, p.10-11).
- AHB-Lite allows only single-byte, burst type 0 access (p.46).
- Legacy I2C coexistence comes "with some limitations", not enumerated (p.11).
- After an HDR-DDR framing error or NAK without the wait bit, the IP core must be reset and the FIFOs cleaned (p.17).
