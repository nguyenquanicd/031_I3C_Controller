# MIPI I3C controller and target IP — feature, architecture and implementation study

| Item | Value |
|---|---|
| Target | 031_I3C_Controller: MIPI I3C (Improved Inter-Integrated Circuit) bus IP with Controller and Target roles |
| Research profile | `full` (products, papers and RTL repositories) |
| Source mode | `search` (the skill searched for every source; no user documents) |
| Status | **INCOMPLETE: papers = 1/10** (datasheet families 10/10, RTL repositories 6/5) |
| Search dates | 2026-12-22 (candidates, batch 1), 2026-12-23 (extraction, patents) |
| Standards (context, user-supplied) | MIPI I3C Basic v1.0 (S01), v1.1.1 (S02), v1.2 (S03); not counted toward any threshold |
| Report version | v2, 2026-12-23 (supersedes v1: adds the I3C Basic specification mapping) |

## 1. Executive summary

**Question.** Which functions, features and architectures does an I3C bus IP need in both the Controller role (the device that drives the clock and manages the bus) and the Target role (a device addressed by the controller), how common is each feature in commercial products, peer-reviewed papers and open RTL (register-transfer level) designs, and what should the VLSIT IP include?

**Status.** `INCOMPLETE`. Ten distinct product families and six licensed RTL repositories meet the thresholds of the `full` profile. Only one open-access, peer-reviewed paper (P01) qualifies; the peer-reviewed I3C literature found (ten papers at IEEE, MIPRO and Springer) is behind paywalls that block automated access, and the user chose to proceed without them. The paper column of every table therefore rests on one paper and carries no weight in the ranking.

**Top findings** (rates are occurrences in this researched corpus, never market share):

1. A common core is present in every product family studied: dynamic address assignment with ENTDAA (Enter Dynamic Address Assignment) (10/10), Common Command Codes (CCC) (10/10) and In-Band Interrupt (IBI) (10/10). Open-drain/push-pull phase switching, SDR (Single Data Rate) transfers in both roles, interrupt/error reporting, error recovery, a standard on-chip bus interface and SETDASA/SETAASA static-to-dynamic addressing follow at 100% of the families able to show them [Section 5].
2. Controller role request and handoff (Secondary Controller) is offered by 7 of 9 product families but by **none** of the five counted open RTL designs — the largest gap between commercial and open designs [Section 5, rank 18].
3. High Data Rate (HDR) modes are rare: HDR-DDR (Double Data Rate) in 3/10 families and 1/5 repositories; HDR-TSP/TSL (Ternary Symbol) and HDR-BT (Bulk Transport) in 0/10 and 0/5. Most products are SDR-only and many state it explicitly [D01 p.2377, D09 p.6, D10 p.528].
4. Two software models compete for the controller: a descriptor-based command/response queue model (6/6 assessable families; R01, R02, R03) and a register/FIFO packet model (D07, D08). Only the two open designs R01 and R02 implement the standard MIPI I3C Host Controller Interface (HCI) register map; no product family in the corpus claims HCI compliance, though D05 calls its mode "equivalent to HCI" [D05 p.930].
5. Measured FPGA (field-programmable gate array) cost from the Lattice IP guides: a default SDR controller uses about 468 registers and 1032 four-input lookup tables (LUT4); IBI and Hot-Join add about 13-18%; the secondary-controller option almost triples the logic; HDR-DDR adds about 20-37% on top [D07 p.79-80, D08 p.82].

6. The three MIPI I3C Basic specifications (S01-S03) confirm the scope: HDR-DDR and HDR-BT are optional from v1.1.1, HDR-TSP/TSL are excluded from every Basic version, only Timing Control Async Mode 0 is in Basic, and target reset (RSTACT), the HDR exit detector, GETCAPS and Hot-Join acceptance by the primary controller are mandatory [section 5.3].

**Recommendation in short** (Section 11): build an SDR controller plus target IP on the I3C Basic v1.1.1/v1.2 feature set with ENTDAA, SETDASA/SETAASA, the required CCC set, IBI with payload, Hot-Join, target reset, the HDR exit pattern, an HCI-style queue interface with device tables and DMA (Direct Memory Access) requests; keep secondary-controller handoff and HDR-DDR as build-time options; leave HDR-TSP/TSL out (not in I3C Basic).

**Confidence.** High for the core features (many independent explicit sources agree); medium for options; low for the paper column (one paper) and for HDR-BT, virtual targets and recovery (few sources).

## 2. Scope and method

- **Profile:** `full`, chosen by the user on 2026-12-22 because the study precedes the specification and needs both product practice and reusable RTL references (R-027).
- **Block decomposition:** not needed; the target is one IP block. User-confirmed scope: Controller + Target, covering bus protocol, addressing and management, events, HDR modes and SoC (system-on-chip) integration ([vlsit_research_protocol.md](vlsit_research_protocol.md) section 2).
- **Source mode:** `search` (option "search for everything"). Documents supplied by the user: 0. Documents found by search and retained: 10 datasheets, 1 paper; 6 RTL repositories recorded at pinned commits.
- **Search date and catalogs:** 2026-12-22, vendor sites and web search for product documents; IEEE Xplore, MDPI, Springer, Elsevier, Google Scholar, OpenAlex and Semantic Scholar for papers; GitHub (skill script and GitHub search) for RTL. Exact queries, criteria and batch decisions are in [vlsit_research_protocol.md](vlsit_research_protocol.md) sections 3-5 and [vlsit_batch1_candidates.md](vlsit_batch1_candidates.md).
- **Inclusion / exclusion:** manufacturer or design-house reference manuals, product guides or datasheets openly downloadable; full-text peer-reviewed papers substantively about I3C; licensed HDL repositories at a pinned commit. Product briefs, application notes, theses, slides, patents and software-only drivers are context only.
- **Languages and dates:** English; 2016 to 2026-12-22.
- **Deduplication:** one family key per vendor product family (D02 STM32U3 dropped: same ST I3C block as D01); papers by DOI (digital object identifier); repositories by normalized URL, with R05 counted together with R04 because five of its seven target files are identical to R04 ([work/notes_repos.md](work/notes_repos.md) R05).
- **Evidence coding:** 32 normalized features ([vlsit_feature_taxonomy.md](vlsit_feature_taxonomy.md)), one row per feature and source with status `present`, `absent`, `not-reported`, `ambiguous` or `n/a-role` and a page or code locator ([work/evidence_ds_a.csv](work/evidence_ds_a.csv), [work/evidence_ds_b.csv](work/evidence_ds_b.csv), [work/evidence_repos.csv](work/evidence_repos.csv), [work/evidence_papers.csv](work/evidence_papers.csv)). Rates are computed by [work/vlsit_feature_rates.py](work/vlsit_feature_rates.py) into [work/feature_rates.csv](work/feature_rates.csv).
- **Standards:** the user supplied three MIPI I3C Basic specifications on 2026-12-23. They define what is required, optional or excluded; they are not products or papers, so they appear in section 5.3 and do not enter any rate ([work/evidence_standards.csv](work/evidence_standards.csv), [work/notes_standards.md](work/notes_standards.md)).
- **Product denominator rule (R-011, stated choice):** a family counts in N when it documents the feature as present or absent. For the seven sources that document the whole I3C block at register level (D01, D04, D05, D07, D08, D09, D11), silence is read as "not offered" and also counts in N. Sensor datasheets (D03, D12) and D10, whose register map lives in an external package, are not complete: their silence is left out of N. The strict variant (present + absent only) is kept in `feature_rates.csv` (`prod_N_strict`); it changes no feature from "common" to "rare" or back, but it raises several rates (for example F13 target reset 4/4 strict versus 4/7).

## 3. Evidence inventory and quality

All counted sources are in [vlsit_source_manifest.csv](vlsit_source_manifest.csv) with URL, SHA-256 (Secure Hash Algorithm, 256-bit) digest and access basis; local copies are in `vlsit_sources/` (ignored by Git, not redistributed).

### 3.1 Product documents (10 families, threshold 10: met)

| ID | Document (publisher, revision) | Family | Role in the document | I3C version claimed | Quality note |
|---|---|---|---|---|---|
| D01 | RM0481 STM32H5 reference manual (ST, Rev 6) | MCU (microcontroller) | Controller, secondary controller, target | v1.1 | Register-level, high |
| D03 | LSM6DSO IMU (inertial measurement unit) datasheet (ST, Rev 3) | Sensor | Target | v1.0 | Interface only, medium |
| D04 | ESP32-P4 TRM (technical reference manual) Ch.50 (Espressif, v1.0) | Application processor | Controller only (a separate target block exists in the memory map but has no chapter, p.916) | not stated | Register-level, high |
| D05 | RA4E2 hardware manual Ch.27 (Renesas, Rev 1.50) | MCU | Controller, secondary controller, target | v1.0 / Basic v1.0 | Register-level, high |
| D07 | I3C Controller IP user guide FPGA-IPUG-02228 (Lattice, Rev 1.7) | FPGA soft IP | Controller, secondary controller | v1.1.1 | Register-level with resource tables, high |
| D08 | I3C Target IP user guide FPGA-IPUG-02227 (Lattice, Rev 1.7) | FPGA soft IP | Target | v1.1.1 | Register-level with resource tables, high |
| D09 | AXI I3C PG439 (AMD, v1.0) | FPGA soft IP | Controller, target, target with secondary controller | v1.1.1 | Register-level, high |
| D10 | Agilex 5 HPS (hard processor system) TRM section 5.8 (Altera, 25.3.1) | SoC-FPGA hard IP | Controller, secondary controller/target | v1.0 cited | Functional only; register map external; internal contradictions (p.528 vs p.534, p.559) |
| D11 | J7200 TRM section 12.1.4 (TI, Rev D) | Automotive SoC (Cadence-derived IP, p.5169) | Controller, secondary controller, target | not stated | Register-level, high; several contradictions (p.5136 vs p.5172) |
| D12 | BMI323 IMU datasheet (Bosch Sensortec, v1.7) | Sensor | Target | v1.0 | Interface only, medium |

Excluded: D02 (same ST block as D01), D06 Renesas 2-page IP brief (marketing level), D13 NXP P3T1755 (publisher blocked scripted download; not bypassed), D14 NXP MCX A (content not verified); Synopsys DesignWare, NXP i.MX RT1180/i.MX 93/MCX N and Microchip documents need a login or were blocked ([vlsit_batch1_candidates.md](vlsit_batch1_candidates.md) section A).

Diversity: 4 MCU/processor families with hard I3C, 1 SoC-FPGA hard IP, 3 FPGA soft IPs and 2 sensor targets. The Synopsys DesignWare I3C is represented only indirectly (D10 register naming, D01 notice of Synopsys portions outside the I3C chapter, p.3050) and the Cadence IP only through D11; this is a selection limit.

### 3.2 Papers (1 paper, threshold 10: **not met**)

| ID | Paper | Venue | Access | Use |
|---|---|---|---|---|
| P01 | J. A. Gastmaier Marques, S. Arpadi, M. Luppe, "Open-Source FPGA Implementation of an I3C Controller" | *Chips* (MDPI) 4(1):6, 2025, DOI 10.3390/chips4010006 | CC BY 4.0 | Counted; describes R03 |

Shortfall: 9 papers. Not counted: four open papers with doubtful peer review (IJESAT 2025 and 2026, JoCAAA 2025, IJRASET 2022), one ACM SenSys 2025 paper where I3C is only background, and ten closed peer-reviewed papers (ICECA 2019, ICCCNT 2023, CONIT 2023, MIPRO 2021 and 2022, ICCCAS 2024, ICOEI 2026, AIDML 2026, ICCPCT 2026, Springer LNNS 2025). IEEE Xplore returned HTTP 420 to the in-app browser on 2026-12-22 and was not bypassed (R-016). The user can supply these later; the report would then be revised as `_v2`.

### 3.3 RTL repositories (6 recorded, 5 distinct cores, threshold 5: met)

| ID | Repository@commit | Licence (SPDX) | Counted as |
|---|---|---|---|
| R01 | chipsalliance/i3c-core@9268761 | Apache-2.0 | own core |
| R02 | lowRISC/opentitan hw/ip/i3c@9f9fa30 | Apache-2.0 | own core |
| R03 | analogdevicesinc/hdl library/i3c_controller@2dd9c5a | GPL-2.0-only OR ADI-BSD | own core (RTL of P01) |
| R04 | NXP/i3c-slave-design@e82a728 | BSD-3-Clause with NXP notes | own core |
| R05 | MIPI-Alliance/i3c_debug_target@12f2802 | BSD-3-Clause | same target core as R04; left out of the rates |
| R06 | mbits-mirafra/I3C_Controller_Design_IP@dbaf49b | Apache-2.0 | own core (educational quality) |

Nine further repositories were read as context only (no licence, mirror or copy, netlist only) ([vlsit_batch1_candidates.md](vlsit_batch1_candidates.md) section C).

### 3.4 Standards (user-supplied, context only)

| ID | Document | Version, date | Pages | Provenance note |
|---|---|---|---|---|
| S01 | MIPI Specification for I3C Basic | v1.0, 19 Jul 2018 (adopted 8 Oct 2018) | 172 | Pages marked "Confidential"; file re-saved 2019-08-11; source of the copy not verifiable |
| S02 | MIPI Specification for I3C Basic | v1.1.1, 9 Jun 2021 (adopted 23 Jul 2021) | 436 | Public Release Edition |
| S03 | MIPI Specification for I3C Basic | v1.2, 16 Dec 2024 (adopted 17 Apr 2025) | 480 | Public Release Edition; file name suggests a document-sharing mirror and the file was modified after creation; re-download from mipi.org before citing it as normative |

The MIPI disclaimer forbids reproduction or redistribution without written permission, so the files stay outside the repository and are not registered in the source manifest; this report paraphrases them and cites section, table and PDF page only. S03 has editorial errors in its release history and optional-feature tables ([work/notes_standards.md](work/notes_standards.md) section 1).

## 3a. Implementation references

| Repository@commit | Licence | HDL | Block/function covered | Architecture (FSM style, datapath, parameters) | Interfaces | Testbench/coverage | FPGA/silicon evidence | Defects or gaps found | Reuse verdict |
|---|---|---|---|---|---|---|---|---|---|
| R01 chipsalliance/i3c-core@9268761 | Apache-2.0 | SystemVerilog | Controller and target (role fixed at build time) | Binary enum FSMs: `flow_active` 19 states (`src/ctrl/flow_active.sv:168`), bus FSM (`i3c_controller_fsm.sv:65`), target FSM (`i3c_target_fsm.sv:180`); HCI PIO (programmed I/O) queues of 64 entries, DAT/DCT 32 entries (`src/i3c_defines.svh:8-29`); single clock with 2-flop oversampling of SCL/SDA (`src/phy/i3c_phy.sv:29-48`) | AHB-Lite or AXI4 (`src/i3c_wrapper.sv:15-23`); SystemRDL registers; `sda_o/scl_o`, `sel_od_pp_o` | cocotb, UVM (Universal Verification Methodology), Avery VIP (verification IP) and selected compliance tests (README, `doc/cts-list.md`); coverage figures not checked | Caliptra target; no resource figures in reviewed files | Hot-Join unreachable (`i3c_target_fsm.sv:220`); GETMXDS/GETACCCR tied to 0; no HDR data, group addressing or DMA; known limitations list | Best HCI/TTI and recovery reference; reusable after adding Hot-Join, HDR-DDR and handoff |
| R02 lowRISC/opentitan i3c@9f9fa30 | Apache-2.0 | SystemVerilog | Primary controller and target (one at a time) | Controller FSM ~35 states (`rtl/i3c_controller_pkg.sv:60-99`); output-encoded transceiver FSM driving SCL from state bits (`i3c_controller_trx.sv:108-113`); SCL-clocked target with toggle CDC (clock-domain crossing); queues in a shared 2-4 KiB SRAM; separate always-on reset detector partition | TL-UL (TileLink Uncached Lightweight); separate PP/OD/pull-up enables and keeper register (`rtl/i3c_phy.sv:14-40`, `data/i3c.hjson:1341`) | Testplan mapped to CTS (compliance test suite) v1.2, pre-DV directed bench, UVM skeleton | Earl Grey integration intended; no figures | Partial ENTDAA, error reporting, RSTACT (`doc/implementation_status.md`); no DMA, HDR-BT/ternary, timing control or handoff | Richest feature set (HDR-DDR, groups, virtual targets, deep-sleep wake); partial and OpenTitan-dependent |
| R03 ADI hdl i3c_controller@2dd9c5a | GPL-2.0 or ADI-BSD | Verilog | Controller | Binary FSMs: framing (`i3c_controller_framing.v:127-132`), command parser (`cmd_parser.v:85-88`); word and bit-modulation layers; command/receipt FIFOs 16/16/32/32/16 deep (`host_interface.v:39-43`); optional async core clock; offload engine | AXI4-Lite, level IRQ, stream to DMA; single tri-state control | None in repo; 5 SystemVerilog benches in a separate repo [P01 p.10-11] | Cora Z7s and DE10-Nano hardware; 1714 LUT, 677 FF with DMA [P01 p.12] | MDB-only IBI; no Hot-Join, HDR, target or HCI; CE1/CE3 missing (`cmd_parser.v:76`); fixed OD rate 1.56 MHz | Compact FPGA-proven SDR controller; licence restricts ASIC reuse |
| R04 NXP i3c-slave-design@e82a728 | BSD-3 + NXP notes | Verilog | Target | SCL-clocked SDR engine with 4-bit binary states (`i3c_sdr_slave_engine.v:454-466`); CCC, DAA and HDR-exit blocks; three clock domains with documented CDC cells | APB or autonomous registers; DMA request/ack; wake-up outputs (`i3c_apb_wrapper.v:171-174`) | None (release notes) | Stated for FPGA and silicon; R05 runs it on Arty A7 | Free version cuts HDR-DDR, ternary, time control, controller role | Best open target engine; needs a verification environment |
| R05 MIPI i3c_debug_target@12f2802 | BSD-3 | Verilog + VHDL | Target (Debug over I3C) | R04 lower layer + VHDL wrapper + SAM network adapter to AXI | AXI4 master | VHDL testbenches | Arty A7 bitstream flow | Most target features disabled | Debug-over-I3C demo; not a feature base |
| R06 mbits-mirafra@dbaf49b | Apache-2.0 | Verilog | Controller subset | Binary FSMs for SDR, DAA, IBI (`i3c_sdr_fsm.v:65-77`, `i3c_daa_fsm.v:51`, `i3c_ibi_fsm.v:41-49`); 16-deep FIFOs; 128-entry device table | Custom parallel port; `inout` SCL/SDA | None in repo | None | SCL tied to 12.5 MHz (`i3c_top.v:549`); push-pull marked failed in project PDF | Educational only |

Details and further locators: [work/notes_repos.md](work/notes_repos.md).

## 4. Feature/function taxonomy

| Feature ID | Normalized feature | Source terminology | Function/user outcome | Evidence status | Confidence |
|---|---|---|---|---|---|
| F01 | SDR controller transfers | private message, SDR message, master transfer | Read and write targets at up to 12.5 MHz | documented 7/7 families | high |
| F02 | SDR target transfers | slave/target SDR mode | Device answers SDR private transfers | documented 9/9 | high |
| F03 | Legacy I²C target support on a mixed bus | legacy I2C message, mixed bus | Keep existing I²C sensors on the I3C bus | documented 6/7, one explicit absence (D11) | high |
| F04 | I²C-mode target (static address) | static address, I2C mode | Target usable by an I²C host before DAA | documented 6/9 | medium |
| F05 | Open-drain / push-pull phase switching | OD/PP, SDAPULLEN, sel_od_pp | Arbitration in open-drain, data in push-pull | documented 8/8 | high |
| F06 | Programmable SCL timing | timing registers, STDBR, OD/PP counts | Fit bus load and mixed-bus timing | documented 7/7 | high |
| F07 | ENTDAA dynamic address assignment | ENTDAA, address assignment command | Automatic address allocation by provisioned ID | documented 10/10 | high |
| F08 | SETDASA / SETAASA | static-to-dynamic address | Fast address setup for known devices | documented 9/9 | high |
| F09 | Common Command Codes | CCC table, broadcast/direct CCC | Bus management and device discovery | documented 10/10 | high |
| F10 | In-Band Interrupt | IBI, SIR (slave interrupt request) | Interrupt without a separate wire | documented 10/10 | high |
| F11 | Hot-Join | HJ, hot-join request | Devices powered later can join | documented 5/7, D10 explicit absence | medium |
| F12 | Controller role request / handoff | secondary master/controller, mastership request, CRR | Multi-controller systems | documented 7/9 | medium |
| F13 | Target reset action | RSTACT, target reset pattern | Recover a stuck target from the bus | documented 4/7 | medium |
| F14 | Group addressing | SETGRPA, grouped addressing | Multicast writes | documented 1/6 | low |
| F15 | Timing control / max data speed | SETXTIME, GETXTIME, GETMXDS | Time-stamped sampling, speed limits | documented 8/9 | medium |
| F16 | HDR-DDR mode | HDR-DDR, ENTHDR0 | About twice the SDR throughput | documented 3/10 | high |
| F17 | HDR-TSP / HDR-TSL | ternary, HDR-TS | Higher throughput with ternary symbols | 0/9, mostly explicit absences | high |
| F18 | HDR-BT mode | bulk transport | Bulk data in v1.1+ | 0/10, explicit absences | high |
| F19 | HDR exit / restart pattern | HDR exit detector, EXITPTRN | Targets stay in sync when others use HDR | documented 6/7 | high |
| F20 | Command / response queue model | command queue, response queue, descriptors | Software queues transfers; hardware sequences them | documented 6/6 | high |
| F21 | MIPI HCI register interface | HCI, PIO, HC_CONTROL | Standard driver (for example Linux `mipi-i3c-hci`) | 0/5 families, 2/4 repositories | medium |
| F22 | Target Transaction Interface | TTI, target response FIFO | Queue-based target software model | documented 3/8 | low |
| F23 | Device address / characteristics tables | DAT, DCT, DEVR, DATBAS | Hardware knows each attached device | documented 6/7 | high |
| F24 | TX/RX data FIFOs with thresholds | FIFO threshold, QUEUE_THLD | Fewer interrupts, DMA burst control | documented 6/6 | medium |
| F25 | DMA request interface | DMA request, GDMA, DMAC/DTC | CPU-free data movement | documented 4/8, D11 explicit absence | medium |
| F26 | Interrupt and error reporting | CE0-CE3, TE0-TE6, error status | Diagnose bus errors | documented 9/9 | high |
| F27 | Error recovery | abort/resume, HALT_EN, S0-S6 recovery | Return to a working bus without reset | documented 9/9 | high |
| F28 | Input spike / glitch filter | 50 ns spike filter, digital noise filter | Mixed-bus robustness | documented 3/9 | medium |
| F29 | Low-power / wake-up support | wake-up, clock request, autonomous mode | Wake the SoC on bus activity | documented 2/5 | low |
| F30 | Multiple / virtual target addresses | virtual target, multiple targets | One block, several logical devices | documented 1/6 | low |
| F31 | Standard bus host interface | APB, AHB-Lite, AXI4-Lite, LMMI | SoC integration | documented 8/8 | high |
| F32 | Device / firmware recovery protocol | OCP recovery | Platform security and recovery | 0/7 families, 1/5 repositories | low |

## 5. Feature ranking by corpus occurrence (R-032)

### 5.1 How to read and score the table

| Column | Meaning | How it is scored | Allowed values |
|---|---|---|---|
| Rank | Position of the feature in the ranking | Rows sorted by Ranking % from high to low; equal percentages keep the higher usefulness first | 1, 2, 3 ... without gaps |
| Feature/function | Normalized feature name from the taxonomy (section 4) | Synonyms in the sources are merged under one name; the name is explained in table 14.2 | text |
| Products n/N (%) | How many studied product families document the feature | n = families whose document explicitly documents it; N = families whose documents can show it (explicit presence or absence, plus silence in a complete register-level source; section 2) (R-011); p = round(100 x n / N) | `n/N (p%)` or `n/a` |
| IP/RTL repos n/N (%) | How many studied RTL repositories implement the feature | n = repositories whose code implements it (cited file and line); N = repositories whose core has the role of the feature (R05 counted with R04) | `n/N (p%)` or `n/a` |
| Papers n/N (%) | How much research attention the feature receives | n = eligible papers that describe the feature as implemented; N = eligible papers whose design has the role (only P01 qualifies) | `n/N (p%)` or `n/a` |
| Ranking % | The value used to sort the rows | p of the product population (`full` profile); an estimate from this corpus, not a market share | 0-100 |
| Usefulness (1-5) | Value of the feature for the user of the IP or SoC | Level from the usefulness scale below, judged from the application needs and the sources | integer 1-5 |
| Why useful | The reason for the usefulness level | One sentence naming the application need or the consequence of leaving the feature out | text, cited when possible |
| Area/resource (1-5) | Cost of adding the feature to the IP | Level from the area/resource scale below, relative to a base SDR IP without the feature | integer 1-5 |
| Area basis | Where the area level comes from | `measured` (cited synthesis or datasheet figure), `documented` (the source states the cost) or `estimated` (engineering estimate, with the structure named) | text |
| Confidence | How far the row can be trusted | `high`: several independent explicit sources agree; `medium`: few sources or some inference; `low`: one source, conflict or mostly inference | high, medium, low |

Cell rules:

- A rate cell is `n/N (p%)` with `p` = round(100 x n / N), or `n/a` when that population was not studied for the feature (no source has the role); `N` counts only the sources able to show the feature (R-011).
- Ranking % equals `p` of the product population; rows are sorted by ranking % from high to low and ranks run 1, 2, 3 ...
- Usefulness and area/resource are integers from 1 to 5 on the scales below, each with its reason.

**Usefulness scale** (value for the user of the IP or SoC):

| Level | Meaning |
|---:|---|
| 5 | Essential: the IP cannot serve its main applications without it |
| 4 | High: expected by most users; its absence needs a workaround in software or another block |
| 3 | Medium: valuable in a clear subset of applications |
| 2 | Low: convenience, or needed only by a niche application |
| 1 | Marginal: rarely used, or superseded by another feature |

**Area/resource scale** (cost of designing the feature into the IP, relative to the base IP without it):

| Level | Meaning | Typical content |
|---:|---|---|
| 1 | Very small, below about 1% | a few flip-flops, a control bit, a comparator |
| 2 | Small, about 1-5% | counters, a small FSM, a few configuration registers |
| 3 | Moderate, about 5-15% | a small FIFO or buffer, a CRC or checksum unit, an extra datapath |
| 4 | Large, about 15-40% | memories, wide datapaths, multipliers, a second protocol engine |
| 5 | Very large, above about 40% | large memories, cryptographic or DSP engines, a PHY or analog block |

### 5.2 Feature ranking table

| Rank | Feature/function | Products n/N (%) | IP/RTL repos n/N (%) | Papers n/N (%) | Ranking % | Usefulness (1-5) | Why useful | Area/resource (1-5) | Area basis | Confidence |
|---:|---|---:|---:|---:|---:|---:|---|---:|---|---|
| 1 | ENTDAA dynamic address assignment | 10/10 (100%) | 5/5 (100%) | 1/1 (100%) | 100 | 5 | An I3C bus cannot address its targets without dynamic addresses [P01 p.5] | 2 | estimated: DAA FSM, 64-bit ID/BCR/DCR shift register and arbitration compare (R06 `i3c_daa_fsm.v`, R04 `i3c_daa_slave`) | high |
| 2 | Common Command Codes | 10/10 (100%) | 5/5 (100%) | 1/1 (100%) | 100 | 5 | Enable/disable events, discovery and reset all use CCCs [D01 p.2405] | 2 | estimated: CCC encoder/decoder and GET response registers (R04 `i3c_ccc_slave`) | high |
| 3 | In-Band Interrupt | 10/10 (100%) | 5/5 (100%) | 1/1 (100%) | 100 | 5 | Replaces the interrupt wires of sensors; a main reason to adopt I3C [D03 p.22, D12 p.200] | 3 | measured: IBI and Hot-Join together add 13% registers and 18% LUT4 on the Lattice controller [D07 p.79] | high |
| 4 | Open-drain / push-pull phase switching | 8/8 (100%) | 5/5 (100%) | 1/1 (100%) | 100 | 5 | Arbitration needs open-drain and 12.5 MHz needs push-pull [P01 p.4] | 1 | estimated: one output-enable mux and phase bit per line (R02 `i3c_phy.sv`) | high |
| 5 | SDR target transfers | 9/9 (100%) | 3/3 (100%) | n/a | 100 | 5 | The target role is required by the user-confirmed scope and by every sensor | 4 | measured: the Lattice target IP is 767 registers / 1817 LUT4 against 468 / 1032 for the controller [D08 p.82, D07 p.79] | high |
| 6 | Interrupt and error reporting | 9/9 (100%) | 4/5 (80%) | 1/1 (100%) | 100 | 5 | Software must see CE/TE errors and NACKs to recover [D01 p.2461] | 2 | estimated: status, enable and force registers plus error decoders | high |
| 7 | Standard bus host interface | 8/8 (100%) | 4/5 (80%) | 1/1 (100%) | 100 | 5 | The IP must sit on the SoC bus (APB, AHB, AXI) | 2 | estimated: bus slave adapter and address decode | high |
| 8 | SDR controller transfers | 7/7 (100%) | 4/4 (100%) | 1/1 (100%) | 100 | 5 | The controller role is the main function of the IP | 4 | measured: default Lattice controller 468 registers / 1032 LUT4 / 2 EBR [D07 p.79] | high |
| 9 | SETDASA / SETAASA | 9/9 (100%) | 3/5 (60%) | 0/1 (0%) | 100 | 4 | Fast, deterministic addressing of known devices such as DDR5 SPD hubs [D10 p.534-537] | 1 | estimated: CCC decode and static-address register | high |
| 10 | Error recovery | 9/9 (100%) | 3/5 (60%) | 0/1 (0%) | 100 | 4 | Without abort/resume the bus needs a full reset after an error [D09 p.34] | 2 | estimated: abort/resume control and timeout counters | high |
| 11 | Programmable SCL timing | 7/7 (100%) | 2/4 (50%) | 0/1 (0%) | 100 | 4 | Bus load and mixed-bus timing differ per board; R06 and R03 fixed timing is a reported weakness [P01 p.11] | 2 | estimated: period counters and timing registers | high |
| 12 | Command / response queue model | 6/6 (100%) | 3/4 (75%) | 1/1 (100%) | 100 | 4 | Lets software queue transfers and get per-transfer results; used by Linux I3C drivers [P01 p.10-11] | 3 | estimated: command, response and IBI queues of 4-64 words | high |
| 13 | TX/RX data FIFOs with thresholds | 6/6 (100%) | 3/5 (60%) | 0/1 (0%) | 100 | 4 | Thresholds cut interrupt load and set DMA bursts [D10 p.593] | 3 | estimated: two FIFOs of 8 B to 1 KiB plus threshold compare | medium |
| 14 | Timing control / max data speed | 8/9 (89%) | 2/5 (40%) | 0/1 (0%) | 89 | 2 | GETMXDS reports read limits [D12 p.57]; of timing control only Async Mode 0 is in I3C Basic v1.1.1+, synchronous mode is excluded [S03 section 6.6] | 2 | estimated: GETMXDS/GETXTIME registers and a time-stamp counter | medium |
| 15 | Legacy I²C target support on a mixed bus | 6/7 (86%) | 3/4 (75%) | 1/1 (100%) | 86 | 5 | Most systems still have I²C devices; D11 lacks it and lists it as a limitation [D11 p.5136] | 2 | estimated: I²C FSM path and Fm/Fm+ timing set | high |
| 16 | HDR exit / restart pattern | 6/7 (86%) | 4/5 (80%) | 0/1 (0%) | 86 | 5 | Every I3C Basic target must detect the HDR exit pattern, even with no HDR mode [S03 section 4.3.10, S01 Table 15 note 3] | 1 | estimated: SDA-toggle counter while SCL low (R04 `i3c_exit_detector`) | high |
| 17 | Device address / characteristics tables | 6/7 (86%) | 4/4 (100%) | 0/1 (0%) | 86 | 4 | Hardware IBI acceptance and per-device addressing need a table [D04 p.3076] | 3 | estimated: 8-32 entry table of address, PID, BCR, DCR (R01 32 entries) | high |
| 18 | Controller role request / handoff | 7/9 (78%) | 0/5 (0%) | 0/1 (0%) | 78 | 3 | Needed only in multi-controller systems; no open design implements it | 5 | measured: secondary-controller option takes the Lattice controller from 468 to 1360 registers and 1032 to 3312 LUT4, including an embedded target [D07 p.79] | medium |
| 19 | Hot-Join | 5/7 (71%) | 3/5 (60%) | 0/1 (0%) | 71 | 5 | The primary controller must accept Hot-Join in every Basic version; optional for targets [S03 section 4.3.5] | 2 | measured with IBI: see rank 3 [D07 p.79]; alone estimated as a small extension of the IBI path | medium |
| 20 | I²C-mode target (static address) | 6/9 (67%) | 2/3 (67%) | n/a | 67 | 4 | Targets must be usable by I²C hosts and before DAA [D12 p.195] | 2 | estimated: I²C address match and spike-filter enable path | medium |
| 21 | Target reset action | 4/7 (57%) | 4/5 (80%) | 0/1 (0%) | 57 | 5 | RSTACT and the target reset pattern are required from I3C Basic v1.1.1 [S03 section 4.3.9]; recovers a hung target without a wire | 2 | estimated: reset-pattern detector and RSTACT CCC state (R02 always-on detector) | medium |
| 22 | DMA request interface | 4/8 (50%) | 2/5 (40%) | 1/1 (100%) | 50 | 4 | CPU-free data movement for sensor streams [D04 p.3080, P01 p.8] | 2 | estimated: request/acknowledge handshake per FIFO | medium |
| 23 | Low-power / wake-up support | 2/5 (40%) | 2/5 (40%) | 0/1 (0%) | 40 | 3 | Sensor-hub SoCs sleep and wake on IBI or address match [D05 p.952] | 2 | estimated: clock-request logic and SCL-clocked address match (R04) | low |
| 24 | Target Transaction Interface | 3/8 (38%) | 2/3 (67%) | n/a | 38 | 3 | A queue model for the target reduces firmware timing pressure [D09 p.35] | 3 | estimated: TX/RX descriptor queues for the target (R01 `tti.sv`) | low |
| 25 | Input spike / glitch filter | 3/9 (33%) | 0/5 (0%) | 0/1 (0%) | 33 | 3 | A target may filter 50 ns spikes only while in I²C mode and must disable the filter after the first 7'h7E header [S03 section 4.3.2.1.1, D01 p.2384]; D10 leaves it to an external filter [D10 p.554] | 1 | estimated: digital filter of a few flip-flops, or analog in the pad | medium |
| 26 | HDR-DDR mode | 3/10 (30%) | 1/5 (20%) | 0/1 (0%) | 30 | 3 | About twice SDR throughput for sensor bursts; optional in I3C Basic v1.1.1+ [S03 section 6.2]; most products omit it | 4 | measured: +20% registers and +37% LUT4 on the Lattice target [D08 p.82]; +22% / +34% on the controller over the secondary configuration [D07 p.79] | high |
| 27 | Group addressing | 1/6 (17%) | 1/5 (20%) | 0/1 (0%) | 17 | 2 | Multicast writes are convenient but rarely needed | 1 | estimated: group-address register and compare (R02 eight groups) | low |
| 28 | Multiple / virtual target addresses | 1/6 (17%) | 3/3 (100%) | n/a | 17 | 2 | One chip can present several logical devices; D08 calls it four targets but not "virtual target" [D08 p.12, p.26] | 3 | estimated: per-address registers and FIFOs (D08 per-target FIFOs) | low |
| 29 | HDR-BT mode | 0/10 (0%) | 0/5 (0%) | 0/1 (0%) | 0 | 2 | Bulk transport targets data-centre use; optional in I3C Basic v1.1.1+ [S03 section 6.4] but no studied source offers it | 4 | estimated: block framing, CRC and wide buffers | high |
| 30 | MIPI HCI register interface | 0/5 (0%) | 2/4 (50%) | 0/1 (0%) | 0 | 4 | A standard map lets an existing open driver work without changes (general knowledge: Linux `mipi-i3c-hci`) | 3 | estimated: HCI capability, PIO and DAT/DCT register blocks (R01 SystemRDL map) | medium |
| 31 | Device / firmware recovery protocol | 0/7 (0%) | 1/5 (20%) | 0/1 (0%) | 0 | 2 | Platform-security recovery (OCP) over I3C is a data-centre niche (R01 `recovery_handler`) | 3 | estimated: recovery command handler and buffers | low |
| 32 | HDR-TSP / HDR-TSL | 0/9 (0%) | 0/5 (0%) | 0/1 (0%) | 0 | 1 | Excluded from every I3C Basic version [S03 section 6.3, S01 Preface 4.1] and absent from the whole corpus | 4 | estimated: ternary symbol encoder/decoder and phase-differential receiver | high |

Notes under the table:

- **Excluded from N (not reported or ambiguous in a source that cannot show it):** counts per feature are in `feature_rates.csv` column `prod_excluded`; the largest are F21 (5), F29 (5), F14 and F30 (4 each). D04 target role (F02) is ambiguous because the target block has no chapter.
- **Ambiguous product evidence kept out of n:** D05 Hot-Join (flow chart only, p.1124), D05 HDR ternary generator (block diagram only, p.929), D05 and D10 "HCI-like" naming without a compliance claim, D09 group address field without SETGRPA behaviour (p.15), D11 SETDASA and GETMXDS (procedure given while declared unsupported, p.5136, p.5156).
- **Contradictions inside sources** (D10 Hot-Join and HDR text, D11 mixed-bus encodings) were coded from the explicit "not supported" lists, not from leftover text (section 12).
- **Sampling limits:** ten families, chosen by open availability; the Synopsys and Cadence IP lines appear only through D10 and D11; NXP, Microchip and Infineon families were not accessible. Rates describe this corpus only (R-010).
- **Repository column:** the code of five distinct cores, R05 counted with R04; R06 is educational quality and inflates no feature on its own.
- **Paper column:** one paper; a 100% or 0% there carries no statistical meaning.

### 5.3 Status in the MIPI I3C Basic specifications

Status values: `required` (mandatory for the role, role split in the note), `optional`, `not-in-basic` (full I3C only), `not-defined` (an implementation matter, or the feature did not exist yet in that version). Locators are for v1.2 (S03); all rows with locators per version are in [work/evidence_standards.csv](work/evidence_standards.csv).

| Feature ID | Feature/function name | Basic v1.0 (S01) | Basic v1.1.1 (S02) | Basic v1.2 (S03) | v1.2 locator | Note |
|---|---|---|---|---|---|---|
| F01 | SDR controller transfers | required | required | required | §4 Required Elements PDF p45; §4.3.2 PDF p55; Table 4 PDF p49 | SDR is Required Element block; restructured into Required Elements + Optional Features |
| F02 | SDR target transfers | required | required | required | §4.3.2.1 PDF p56; Table 4 PDF p49 | Required |
| F03 | Legacy I²C target support on a mixed bus | required | required | required | §4.3.2.4 PDF p71; Table 47 PDF p188; Table 48 PDF p189 | Basic supports legacy I2C Fm/Fm+ (PDF p188); Table 6 PDF p51 legacy device categories |
| F04 | I²C-mode target (static address) | optional | optional | optional | Table 4 PDF p49; Table 5 PDF p50; §4.3.2.1.1 PDF p58 | Optional/desirable; controller shall emit first 7'h7E header with Fm/Fm+ timing so filtered I2C-mode targets see it |
| F05 | Open-drain / push-pull phase switching | required | required | required | §4.3.3.1 PDF p73; Table 46 note 7 PDF p186 | Unchanged requirement: bus shall have High-Keepers |
| F06 | Programmable SCL timing | required | required | required | Table 49 PDF p190; Table 50 PDF p192; Table 48 PDF p189 | Same core numbers; tSCO max raised 12 -> 20 ns; programmability not defined |
| F07 | ENTDAA dynamic address assignment | required | required | required | Table 16 ENTDAA C9 PDF p104; §4.3.4 PDF p76; Table 4 PDF p49; Annex A PDF p441 | Primary Controller must assign Dynamic Addresses; ENTDAA changed from Required to Conditional for targets (required if no static address or Hot-Join capable) |
| F08 | SETDASA / SETAASA | optional | optional | optional | Table 16 PDF p105-107; §4.3.7.3.10 PDF p122 | Optional |
| F09 | Common Command Codes | required | required | required | §4.3.7 PDF p96; Table 16 PDF p104-110 | Same classification as v1.1.1 except ENTDAA now C9 and ENDXFER conditional on HDR-DDR support |
| F10 | In-Band Interrupt | required | required | required | §4.3.6 PDF p89; §5.5 MDB PDF p229; Table 4 PDF p49 | Target now must respect MRL for IBI payload and end it with T=0 (Annex A) |
| F11 | Hot-Join | required | required | required | §4.3.5 PDF p84; §4.3.5.2 PDF p88; Table 4 PDF p49 | Primary Controller required; target optional; passive Hot-Join clarified |
| F12 | Controller role request / handoff | optional | optional | optional | §6.5 F004 Secondary Controller PDF p359; §4.3.6.3 PDF p94; §6.5.3.2 PDF p364 | Moved to Optional Features (included in Basic: Yes) |
| F13 | Target reset action | not-defined | required | required | §4.3.9 Target Reset PDF p174; §4.3.9.3 PDF p176; Table 45 PDF p178; §4.3.7.3.23 RSTACT PDF p150 | RSTACT R; RSTACT direct-read default 0x80 = no action configured (new in v1.2) |
| F14 | Group addressing | not-defined | optional | optional | §4.3.4.4 PDF p82; §4.3.7.3.24-26 PDF p155-158 | Optional; reset of DA now also clears group addresses |
| F15 | Timing control / max data speed | optional | optional | optional | Preface 4.1 PDF p16; §6.6 F005 Timing Control PDF p371; Table 97 PDF p378; §6.6.3.2.1 PDF p379; §4.3.7.3.18 GETMXDS PDF p136 | Only Async Mode 0; sync and async 1-3 excluded |
| F16 | HDR-DDR mode | not-in-basic | optional | optional | §6.2 F001 HDR-DDR PDF p257; Table 16 ENTHDR0 C3 PDF p105 | Included in Basic: Yes |
| F17 | HDR-TSP / HDR-TSL | not-in-basic | not-in-basic | not-in-basic | Preface 4.1 PDF p16; §6.3 F002 PDF p311; Table 16 PDF p105 | Included in Basic: No |
| F18 | HDR-BT mode | not-defined | optional | optional | §6.4 F003 HDR-BT PDF p313; Table 16 ENTHDR3 C3 PDF p105 | Included in Basic: Yes |
| F19 | HDR exit / restart pattern | required | required | required | §4.3.10 HDR Pattern Tolerance PDF p181; §4.3.10.2.1 PDF p183; Table 16 note 3 PDF p110; Table 4 note 2 PDF p49 | All targets need Exit Pattern detector; controllers generate it |
| F20 | Command / response queue model | not-defined | not-defined | not-defined | §2.1 Scope and Purpose PDF p20 | Not defined |
| F21 | MIPI HCI register interface | not-defined | not-defined | not-defined | §2.1 Scope and Purpose PDF p20 | Not defined |
| F22 | Target Transaction Interface | not-defined | not-defined | not-defined | §2.1 Scope and Purpose PDF p20 | Not defined |
| F23 | Device address / characteristics tables | required | required | required | Table 4 PDF p49 | Required for controller roles; format not defined |
| F24 | TX/RX data FIFOs with thresholds | not-defined | not-defined | not-defined | §2.1 Scope and Purpose PDF p20 | Not defined |
| F25 | DMA request interface | not-defined | not-defined | not-defined | §2.1 Scope and Purpose PDF p20 | Not defined |
| F26 | Interrupt and error reporting | required | required | required | §4.3.8 PDF p164; Table 43 PDF p164; Table 44 PDF p169; Annex D PDF p453 | TE6/DBR/CE1 optional |
| F27 | Error recovery | required | required | required | §4.3.8.2.6-7 PDF p172-173; §4.3.9 PDF p174 | Same as v1.1.1 |
| F28 | Input spike / glitch filter | optional | optional | optional | Table 5 PDF p50; Table 6 PDF p51; §4.3.2.1.1 PDF p58; Figure 90 PDF p207 | Target may have filter for I2C use but shall disable it after first I3C header; new rule for I2C-mode targets (Annex A) |
| F29 | Low-power / wake-up support | optional | optional | optional | §4.3.3.3 PDF p75; §4.3.9 PDF p174 | Same as v1.1.1 |
| F30 | Multiple / virtual target addresses | not-defined | optional | optional | §4.3.2.1.2 PDF p59; §5.4.5 VTCAPS PDF p226 | Optional |
| F31 | Standard bus host interface | not-defined | not-defined | not-defined | §2.1 Scope and Purpose PDF p20 | Not defined |
| F32 | Device / firmware recovery protocol | not-defined | not-defined | not-defined | §5.5 MDB PDF p230; Table 57 SETBUSCON context PDF p213; [MCTP01] PDF p31 | Only hooks for DMTF MCTP; no recovery protocol |

Consequences for the ranking: the standards change no rate, but they raise the usefulness of the HDR exit pattern (rank 16), Hot-Join (rank 19) and target reset (rank 21), which are mandatory in I3C Basic, and narrow timing control (rank 14) to Async Mode 0. Group addressing, virtual targets, HDR-DDR and HDR-BT are optional Basic features; HDR-TSP/TSL are outside Basic in every version.

## 6. System architecture and microarchitecture

### 6.1 Block structure found in the sources

The documented products and open designs share one structure (diagram: [vlsit_i3c_architecture.drawio](vlsit_i3c_architecture.drawio)):

1. **Host register interface** on APB, AHB-Lite, AXI4-Lite, TL-UL or a vendor bus [D01 p.2381, D04 p.3071, D07 p.13, D09 p.8, D10 p.529, R01 `i3c_wrapper.sv:15-23`, R02 `i3c_part_primary.sv:61`].
2. **Queues and buffers:** command, response, IBI status/data, TX and RX data. Depths vary widely: 2-word control FIFOs and 8-byte data FIFOs in D01 (p.2380); 4-entry command and response queues in D05 (p.965); 16/32/64 in D09 (p.50); 64-1024 bytes in D07/D08 (p.41, p.28); 64 entries in R01 (`i3c_defines.svh:8-29`); a shared 2-4 KiB SRAM in R02.
3. **Device tables** (DAT/DCT) for the controller: 4 targets in D01 (p.2375), 8 in D05 (p.997), 12 in D04 (p.3078), 11 in D11 (p.5151), 32 in R01 and R02, 128 in D09's IBI acceptance table (p.27).
4. **Protocol engines:** a controller transaction FSM, a target FSM, an I²C FSM and CCC/DAA handlers [D05 Fig 27.1 p.929; D04 Fig 50.4-1 p.3071; R01 hierarchy].
5. **Bit-level layer and PHY control:** SCL generation, push-pull/open-drain selection, pull-up and keeper enables, spike filters [D01 p.2452, D11 p.5138, R02 `i3c_phy.sv:14-40`].
6. **Pattern detectors:** HDR exit and target reset patterns, sometimes in an always-on domain [D01 p.2375, R02 `i3c_part_secondary.sv`, R04 `i3c_exit_detector`].

### 6.2 Clocking: three documented styles

| Style | Sources | Consequence |
|---|---|---|
| Kernel-clock controller and target, oversampling SCL/SDA | D01 (kernel clock ≥ 2 x fSCL as controller, > 41.7-52 MHz as target, p.2383), D09 (AXI clock ≥ 14 x SCL, p.47), R01 (single clock, 2-flop sampling; P01 p.2-3 reports a high clock requirement) | Simple CDC; target timing (tCASr, tHIGH 24 ns class) forces a high clock |
| SCL-clocked target engine with CDC to the system clock | D08 (core on `scl_io`, p.15), R02 target (toggle handshake), R04 (three domains with documented CDC cells) | Target works at any system clock and in deep sleep; needs clock-safe cells and scan handling (R04 `CLOCK_SOURCE.v`) |
| Register-generated SCL from a moderate core clock | R03 (100 or 50 MHz, four fixed speed grades, P01 p.8), D07 (SCL ≤ core/2, p.14), D11 (SCL base period of 4 clocks, max 10.375 MHz, p.5144) | Fewer timing options; achievable SCL steps depend on the clock |

### 6.3 Controller transaction sequence (documented)

Software loads timing and device tables, enables the block, then pushes command descriptors; the engine emits START, the 7'h7E broadcast header in open-drain (where arbitration with IBI or Hot-Join can happen), the CCC or target address, switches to push-pull for data with T-bit parity, and returns a response descriptor with error status [D04 p.3073-3076, D10 p.540-546, R01 `flow_active.sv:168`]. ENTDAA repeats an open-drain arbitration of the 48-bit provisioned ID, BCR and DCR for each device and assigns the next address from the table [D04 p.3081, D10 p.535]. On IBI the controller checks the DAT acceptance bits, ACKs or NACKs, reads the mandatory data byte and payload into the IBI queue and may disable further IBIs with DISEC [D04 p.3084, D11 p.5152]. A state-machine figure was not drawn: the sources give state names but not complete transition conditions (deliverable `fsm_figure` not produced).

### 6.4 Target sequence (documented)

A target starts in I²C mode at a static address with its spike filter on, enters I3C mode after DAA, SETDASA or SETAASA (or at the first 7'h7E in D12, p.195), answers GET CCCs from registers, raises IBI with a mandatory data byte when enabled by ENEC, and leaves HDR traffic by watching for the exit pattern [D01 p.2384, p.2405-2408; D08 p.17-24; R04 `i3c_sdr_slave_engine.v:454-466`].

## 7. Integration and physical interface requirements

| Feature/interface | Local block | External peer | Protocol/logical contract | Pad/physical-layer-interface/electrical evidence | Clock/reset/power | Package/board/process | Open integration questions |
|---|---|---|---|---|---|---|---|
| SCL line | Controller SCL generator; target SCL input | All targets and legacy I²C devices | SCL push-pull from controller in I3C; open-drain behaviour for I²C | Push-pull output [D01 p.2378]; D11 emulated open-drain buffers [D11 p.5138] | fSCL ≤ 12.5 MHz [D01 p.2374; D12 p.195 needs ≤ 30 pF and VDDIO ≥ 1.62 V] | Board pull-up [D10 p.594: 1 kΩ for ≤ 50 pF recommended] | Pad cell with push-pull and open-drain modes in the VLSIT library: unknown |
| SDA line | Bit layer / PHY control | Targets, secondary controllers | Open-drain for arbitration and ACK; push-pull for data; T-bit | Separate PP/OD enables [R02 `i3c_phy.sv`]; SDAPULLEN [D11 p.5138]; high-keeper option [D01 p.2452; D11 Fig 12-173 p.5137] | Target in SCL domain if SCL-clocked | External pull-up mandatory [D09 p.39; D05 p.949] | High-keeper: in pad or external? Strong/weak pull-up switch: on-chip or board? |
| Electrical limits from the standard | SCL/SDA | All devices | Same in all Basic versions | fSCL ≤ 12.5 MHz (12.9 MHz bursts); open-drain tLOW ≥ 200 ns, tHIGH ≤ 41 ns; push-pull tLOW/tHIGH ≥ 24 ns; target tSCO max 12 ns before v1.2, 20 ns in v1.2; the bus must have high-keepers, which the controller may provide [S03 Tables 49-50 p.190-192, section 4.3.3.1 p.73] | tIDLE 200 µs, tAVAL 1 µs | Legacy Fm 0.4 MHz / Fm+ 1 MHz; 20 mA Fm+ driver not used by I3C targets | Keeper in pad or in IP: to decide |
| Spike filter | Input path | Legacy I²C | 50 ns spike rejection in I²C mode only | Analog filter switched off in I3C [D01 p.2384]; external filter needed in D10 [p.554] | — | — | Digital filter in IP or analog in pad: to decide |
| Voltage levels | Pad | Sensors | Same VDDIO on the bus | Sensors 1.08-3.63 V [D12 p.2], 1.62-3.6 V [D03 p.11]; SoC voltages not in the I3C chapters (unknown) | — | — | I/O voltage of the target VLSIT SoC: unknown |
| Interrupts | Interrupt block | CPU interrupt controller | Level interrupt; one line [D09, D04] or error/event split [D01] or fatal/non-fatal [D11 p.5140] | — | — | — | Safety-oriented split (D11) needed? |
| DMA | FIFO/queue block | SoC DMA controller | Request/acknowledge per FIFO [D01 p.2382: rx, tx, control, status] | — | DMA clock domain in D10 (p.529) | — | Which VLSIT DMA handshake? |
| Wake-up | Target, pattern detector | Power manager | Wake on IBI/address/reset pattern [R02 secondary partition; R04 wake-up outputs] | — | Always-on domain for the detector (R02) | — | Always-on domain available in target SoCs? |

## 8. Configuration, registers and software usability

- **Initialization** in every register-level source follows the same order: timing registers, thresholds, interrupt enables, own dynamic address and device table, then enable [D01 p.2389, D04 p.3087-3089, D05 p.1124, D09 p.52, D10 p.565-568, D11 p.5156].
- **Command interfaces:** descriptor queues (D01 control words p.2445, D04 64-bit descriptors p.3073, D05 p.1020, D09 command words p.32, D10 p.540, D11 two-word commands p.5153) versus FIFO packets (D07 p.16-17). The HCI map of R01/R02 is the only standard choice; the Linux kernel already carries drivers for HCI and for vendor maps such as the ADI controller [P01 p.10-11].
- **CCC sequencing in software or hardware:** D09 builds direct CCCs from two commands and loads ENTDAA addresses per device in software (p.41-44); D11 builds HDR-DDR words and CRC5 in firmware (p.5158-5160); R03 needs software per DAA device. Hardware sequencing reduces driver complexity.
- **Target answers:** GET CCC responses come from registers (BCR, DCR, PID, MRL/MWL, GETCAPS, GETMXDS) [D01 p.2405-2408; D09 p.30-31]. D09's target does not write its own dynamic address after DAA; software must copy it (p.55-56) — a usability trap to avoid.
- **Error handling:** detailed CE0-CE3 and TE0-TE6 codes [D01 p.2461], abort/resume [D09 p.34, D05 p.930], halt on error [D11 p.5156], automatic DISEC after IBI NACK [D04 p.3084].
- **Diagnostics:** bus-condition and last ACK/NACK address registers [D07 p.48], version ID [D04 p.3097, D11 p.5169], interrupt force registers for test [D08 p.49-55, D10 p.533].
- **Discoverability:** parameters readable from registers (D11 CONF_STATUS0/1 p.5167-5168; HCI capability registers in R01).

## 9. Licensing, patent and dependency review

Technical research only; not legal advice and not a freedom-to-operate opinion. Lookup date 2026-12-23. Full record: [work/notes_rights.md](work/notes_rights.md).

- **Document copyright:** all retained datasheets are vendor copyright, kept locally for internal research and not redistributed. Several state that no IP licence is granted [D01 p.3776, D04 p.3764, D05 p.2].
- **Standard access:** MIPI I3C Basic (v1.0, v1.1.1, v1.2) is public for non-members under a copyright-only download licence restricted to the downloader's organization; implementers accept a reciprocal royalty-free RAND-Z (reasonable and non-discriminatory, zero royalty) commitment for essential claims (Annex E) (mipi.org terms page, 2026-12-23). The full MIPI I3C specification is members-only. The user-supplied specifications confirm: HDR-DDR and HDR-BT are optional in I3C Basic v1.1.1/v1.2 and absent from v1.0; HDR-TSP/TSL are excluded from every Basic version; the RAND-Z commitment is in Annex E (v1.0, v1.1.1) and Annex G (v1.2), with reciprocity required of implementers; the disclaimer forbids redistribution without MIPI permission [S01 p.4, p.15; S02 p.2, p.19; S03 p.2, p.15, p.471]. MIPI I3C HCI v1.2 is public; TCRI/TTI access is unresolved. JEDEC JESD403-1 (DDR5 sideband) terms were not verified.
- **Implementation licences:** Apache-2.0 for R01, R02, R06 (notice retention, modification marking, contributor patent grant limited to their own contributions); BSD-3-Clause with NXP notes for R04 (no third-party patent licence, "modified" notice required); BSD-3 for R05; GPL-2.0 or ADI-BSD for R03 (copyleft, or closed use only when attached to an ADI device) — unsuitable for a proprietary ASIC without legal review. Lattice, AMD and the hard IP blocks are commercial and not reusable.
- **Patent evidence (US only, Google Patents, 2026-12-23):** 13 records. Identified evidence: US11144486B2 (Dell, IBI starvation by address remapping), US11030133B2 (Qualcomm, aggregated IBI), US10678723B2 (Qualcomm, urgent IBI), US11023408B2 (Qualcomm, SDR write flow control). Possible relevance: US11144490B2 (expired, fee related), US11321269B2 (NXP, chained DAA), US11847079B2 (ST, daisy-chain addressing), US11544132B2 (Sony, target error handling), US11531608B2 (Qualcomm, HDR-TSP/TSL error window), US10579581B2 (expired, multilane), US20180062887A1 (abandoned, ternary transcoding), US12613753B2 (Microsoft, controller deadlock with Hot-Join), US12353349B2 (Mellanox, I²C-to-I3C transition). No record found for controller handoff or I3C hubs. Claims were read for 4 of 13 records; EP, CN and WO families and Intel/Synopsys/Cadence assignee searches were not done.
- **Dependencies:** R01 depends on Caliptra primitives; R02 on OpenTitan primitives and TL-UL; R05 bundles Chipyard sources without a stated licence; R06 redistributes the MIPI I3C Basic v1.0 PDF, which the MIPI terms do not appear to allow outside the downloader's organization.

## 10. Opportunities for new or improved features

| Proposal | Unmet need and evidence | User/software benefit | Architecture and integration change | Power, performance and area (PPA), security and compatibility risks | Licensing uncertainty | Validation experiment | Confidence |
|---|---|---|---|---|---|---|---|
| P-1 Open controller with secondary-controller handoff | 7/9 product families offer handoff, 0/5 open cores implement it (rank 18) | Multi-controller sensor hubs and BMC (baseboard management controller) systems with an open IP | Add CRR/GETACCCR/DEFTGTS handling and role switch between controller and target engines | Measured cost is large (about 3x logic on D07 p.79, including an embedded target); risk of bus contention bugs | No patent found for handoff; US12613753B2 touches controller deadlock | Two instances on one bus in simulation; CTS handoff tests; FPGA test with D07 or D09 as the other controller | medium |
| P-2 SCL-clocked target with always-on reset/HDR-exit detector | Oversampled targets need a fast clock (D01 > 41.7 MHz p.2383; R01 per P01 p.2-3); SCL-clocked targets work in deep sleep (R02, R04, D08) | Low-power sensor-hub and wake-on-bus SoCs | Target engine on SCL with toggle CDC; detector in an always-on domain | Clock-on-data-line DFT (design for test) and scan handling needed (R04 `CLOCK_SOURCE.v`); CDC sign-off effort | Apache-2.0 R02 and BSD R04 references; none located | CDC and RDC review; gate-level simulation at 12.5 MHz with the system clock stopped | medium |
| P-3 Hardware CCC and DAA sequencing behind an HCI-compatible queue | D09 and R03 need software per CCC/DAA device (D09 p.41-44, R03 DAA_PENDING); no product claims HCI | One driver (Linux `mipi-i3c-hci`) and less CPU time | HCI PIO queues with hardware ENTDAA over the DAT; vendor extensions in capability registers | Moderate area (queues, rank 12); HCI register map is large | HCI v1.2 public; IPR terms of HCI/TCRI not stated | Run the Linux HCI driver against an RTL model; measure DAA time for 8 targets | medium |
| P-4 Configurable IBI payload and starvation-safe arbitration | R03 accepts only the MDB (P01 p.7); D01 limits payload to 4 bytes (p.2375); lower-address targets win arbitration, so higher-address targets can starve (US11144486B2) | Fair interrupt service for many sensors | Payload length per DAT entry; optional address re-assignment policy in software | Small area; patents identified on IBI starvation and aggregation — avoid patented methods | Identified patent evidence (Dell, Qualcomm) | Simulation with 8 targets raising IBIs; measure worst-case latency per address | low |

Novelty is a hypothesis pending broader prior-art and legal review.

## 11. Trade-offs and recommendation

| Option | Content | Benefit | Cost and risk | Evidence |
|---|---|---|---|---|
| A. SDR Basic controller + target (recommended baseline) | Ranks 1-17, 19-25 (all core features, Hot-Join, target reset, HDR exit, HCI-style queues, DAT/DCT, DMA, wake-up), SCL-clocked target option | Matches what 70-100% of the studied product families document; inside I3C Basic | Two protocol engines (area level 4 each); moderate verification effort | Section 5 ranks; D01, D05, D09 |
| B. A + HDR-DDR and secondary-controller handoff as build options | Adds ranks 18 and 26 | Covers the D07/D11 class and multi-controller systems | About +20-37% logic for HDR-DDR and about 3x for handoff [D07 p.79, D08 p.82]; no open reference for handoff | D07, D08, D11, R02 (HDR-DDR) |
| C. Minimal SDR controller only (R03 class) | Ranks 1-4, 6-8, 11-12, 15 | Smallest (about 1.7 k LUT with DMA, P01 p.12) and fastest to deliver | Misses the target role required by the scope, Hot-Join and recovery | R03, P01 |

Standards check: Option A covers every element that I3C Basic v1.1.1/v1.2 makes mandatory (SDR, ENTDAA or static addressing, the required CCC set with GETCAPS and RSTACT, IBI, Hot-Join acceptance by the primary controller, HDR exit and target reset detection, CE/TE error handling); the target spec version should be Basic v1.1.1 with the v1.2 changes (tSCO 20 ns, Fm-timed first header) tracked [section 5.3].

Recommendation: **Option A now, with the build-time options of B kept open in the specification.** HDR-TSP/TSL, HDR-BT and recovery protocols stay out of scope (0% of products; HDR-TSP/TSL outside I3C Basic). Decision criteria for B: a named application that needs HDR throughput or two controllers.

## 12. Risks, gaps and next research steps

1. **Paper shortfall (9 papers):** obtain the ten closed IEEE/MIPRO/Springer papers through the user's access and revise this report as `_v2`.
2. **Missing vendor lines:** Synopsys DesignWare and Cadence databooks need a login; NXP (i.MX RT1180, MCX N, P3T1755), Microchip and Infineon documents were blocked or login-only.
3. **Source contradictions:** D10 Hot-Join and HDR text versus its "not supported" list (p.528 vs p.534, p.559); D11 mixed-bus and SETDASA text versus p.5136; D01 12.5 MHz versus 12.9 MHz (p.2374 vs p.2383); D08 virtual target "not supported" versus four target addresses (p.12 vs p.26); D08 resource table not monotonic (p.82).
4. **Garbled tables:** D01 Table 595 and 597, D03 Table 15, D07 Table A.1, D08 Table 2.2, D12 Table 49 were read from scrambled text; per-CCC markings should be checked in the PDF view.
5. **Patents:** EP/CN/WO families, Intel/Synopsys/Cadence assignees and claim text for 9 records not reviewed.
6. **Standards:** HDR and timing-control scope are now confirmed from S01-S03. Still open: obtain a clean v1.2 copy from mipi.org (S03 provenance), check TCRI/TTI access and JEDEC JESD403-1 terms.
7. **Pads:** the VLSIT pad library must provide push-pull/open-drain switching, a weak high-keeper or pull-up control and a 50 ns filter, or the IP must document what the board provides.
8. **Area:** no ASIC gate counts exist in the corpus; all area levels are FPGA-measured or estimated.

## 13. Deliverables

| Deliverable ID | Kind | Status | Version | File | Reason when not produced |
|---|---|---|---|---|---|
| report | report | final | 2 | vlsit_research_report_v2.md |  |
| evidence_standards | data | final | 1 | work/evidence_standards.csv |  |
| notes_standards | data | final | 1 | work/notes_standards.md |  |
| candidates | data | final | 1 | vlsit_batch1_candidates.md |  |
| taxonomy | data | final | 1 | vlsit_feature_taxonomy.md |  |
| evidence_ds_a | data | final | 1 | work/evidence_ds_a.csv |  |
| evidence_ds_b | data | final | 1 | work/evidence_ds_b.csv |  |
| evidence_repos | data | final | 1 | work/evidence_repos.csv |  |
| evidence_papers | data | final | 1 | work/evidence_papers.csv |  |
| rates_script | other | final | 1 | work/vlsit_feature_rates.py |  |
| feature_rates | data | final | 1 | work/feature_rates.csv |  |
| notes_ds_a | data | final | 1 | work/notes_ds_a.md |  |
| notes_ds_b | data | final | 1 | work/notes_ds_b.md |  |
| notes_repos | data | final | 1 | work/notes_repos.md |  |
| notes_papers | data | final | 1 | work/notes_papers.md |  |
| notes_rights | data | final | 1 | work/notes_rights.md |  |
| block_diagram | diagram | final | 1 | vlsit_i3c_architecture.drawio |  |
| fsm_figure | figure | not-produced | 1 |  | sources name states but do not document complete transition conditions |
| waveform_figure | figure | not-produced | 1 |  | I3C timing figures are in the MIPI specification and vendor documents, which cannot be redistributed; no independent timing evidence |

Version 1 of the report (`vlsit_research_report.md`) is kept as superseded. Bundle files (not versioned deliverables): `vlsit_source_manifest.csv`, `vlsit_research_profile.json`, `vlsit_deliverables.csv`, `vlsit_research_protocol.md`, local sources in `vlsit_sources/` (not committed). The authoritative list is printed by `deliverables` and recorded in [vlsit_deliverables.csv](vlsit_deliverables.csv).

## 14. Abbreviations and feature glossary (R-033)

### 14.1 Abbreviations

| Abbreviation | Full term | Meaning in this report |
|---|---|---|
| ACK, NACK | Acknowledge, Not acknowledge | Bit by which a receiver accepts or rejects a byte or address |
| AMBA | Advanced Microcontroller Bus Architecture (Arm) | Bus family of APB, AHB and AXI |
| ACM | Association for Computing Machinery | Publisher of the SenSys paper |
| AIDML, CONIT, ICCCAS, ICCCNT, ICCPCT, ICECA, ICOEI | IEEE conference acronyms | Venues of closed I3C papers (section 3.2) |
| IJESAT, IJRASET | Journal acronyms | Venues of open papers with doubtful peer review |
| LNNS | Lecture Notes in Networks and Systems (Springer) | Venue of a closed paper |
| MDPI | Multidisciplinary Digital Publishing Institute | Publisher of P01 |
| MIPRO | MIPRO convention (Croatia) | Venue of two closed papers |
| HTTP | Hypertext Transfer Protocol | Web status codes such as 420 |
| OR | SPDX licence-expression operator | Choice between two licences in R03 |
| README | Repository read-me file | Top-level documentation of a repository |
| START, STOP | Bus start and stop conditions | Frame boundaries on SCL/SDA |
| MX | Max (in GETMXDS) | Maximum data speed |
| BMI323, LSM6DSO, P3T1755, RA4E2, STM32H5, STM32U3, RT1180, MCX, DRA821 | Product names | Device families of the product sources (section 3.1) |
| DS12140, PG439, RM0481, SPRUIU1D | Document numbers | Vendor document identifiers (section 15) |
| DATBAS, DEVR, EXITPTRN, SDAPULLEN, STDBR | Vendor register or bit names | Register identifiers cited from D01, D05 and D11 |
| ADI | Analog Devices, Inc. | Publisher of R03 and co-author of P01 |
| AHB | Advanced High-performance Bus (Arm AMBA) | On-chip bus used as a host interface |
| AMD | Advanced Micro Devices | Publisher of D09 |
| AON | Always-on | Power domain that stays powered in sleep |
| APB | Advanced Peripheral Bus (Arm AMBA) | Low-speed on-chip register bus |
| API | Application programming interface | Software interface of a driver |
| ASIC | Application-specific integrated circuit | Custom chip; the VLSIT target technology |
| AXI, AXI4 | Advanced eXtensible Interface, version 4 | High-performance on-chip bus; AXI4-Lite is its register subset |
| BCR | Bus Characteristics Register | Target register describing its role, IBI and HDR capability |
| BMC | Baseboard management controller | Server management processor that often uses I3C |
| BRAM | Block RAM | FPGA embedded memory |
| BSD | Berkeley Software Distribution licence | Permissive open-source licence family |
| BT | Bulk Transport | HDR-BT mode of I3C v1.1+ |
| CC, BY | Creative Commons, Attribution (CC BY) | Open-access licence of P01 |
| CCC | Common Command Code | I3C bus management command |
| CDC | Clock-domain crossing | Signal transfer between unrelated clocks |
| CE | Controller error (CE0-CE3) | Error classes detected by the controller |
| CN | China (patent office) | Patent jurisdiction not searched |
| CPU | Central processing unit | Processor that runs the driver |
| CRC, CRC5 | Cyclic redundancy check, five-bit CRC | Error-detecting code, CRC5 in HDR-DDR |
| CRR | Controller role request | Request by a secondary controller to take the bus |
| CSR | Control and status register | Software-visible register |
| CTS | Compliance test suite | MIPI conformance tests |
| DA | Dynamic address | Address a target receives from the controller |
| ENDXFER, ENTHDR3, SETBUSCON, VTCAPS | Named Common Command Codes and fields of I3C Basic v1.1.1+ | End HDR transfer, enter HDR-BT, set bus context, virtual-target capability |
| MCTP, MCTP01 | Management Component Transport Protocol (DMTF) | Platform messaging protocol for which I3C Basic only reserves hooks |
| DAA | Dynamic address assignment | Procedure that gives targets their I3C addresses |
| DAT | Device address table | Controller table of target addresses and per-device settings |
| DCR | Device Characteristics Register | Target register giving its device type |
| DCT | Device characteristics table | Controller table of PID, BCR and DCR read during DAA |
| DDR, DDR5 | Double data rate, fifth-generation DDR memory | HDR-DDR mode; DDR5 also names the memory generation |
| DFT | Design for test | Scan and test structures |
| DMA | Direct memory access | Data movement without the CPU |
| DMAC | DMA controller | Block that serves DMA requests |
| DMTF | Distributed Management Task Force | Standards body for platform management protocols |
| DOI | Digital object identifier | Persistent identifier of a paper |
| DSP | Digital signal processing | Arithmetic blocks in FPGAs |
| DTC | Data transfer controller (Renesas) | Renesas DMA-like engine in D05 |
| DV | Design verification | Verification activity and environment |
| EBR | Embedded block RAM (Lattice) | FPGA memory used by D07/D08 |
| ENEC, DISEC | Enable Events Command, Disable Events Command | CCCs that allow or block IBI and Hot-Join |
| ENTDAA | Enter Dynamic Address Assignment | CCC that starts DAA |
| ENTHDR, ENTHDR0 | Enter HDR mode (ENTHDR0 enters HDR-DDR) | CCC family that enters an HDR mode |
| EP | European patent | Patent jurisdiction not searched |
| FF | Flip-flop | Register bit |
| FIFO | First-in, first-out buffer | Queue that releases data in arrival order |
| FPGA | Field-programmable gate array | Programmable logic device |
| FSM | Finite-state machine | Sequential control logic |
| GET, SET, GETPID, GETBCR, GETDCR, GETSTATUS, GETMXDS, GETXTIME, GETCAPS, GETACCCR, GETACCMST, GETMWL, GETMRL, SETMWL, SETMRL, SETXTIME, SETNEWDA, SETGRPA, RSTGRPA, DEFTGTS, DEFSLVS, RSTDAA, RSTACT, SETDASA, SETAASA | Named Common Command Codes (GET reads, SET writes) | Read or write target information; listed in section 6 and table 14.2 |
| GDMA | General DMA (Espressif) | DMA engine of D04 |
| GPL, GNU | GNU General Public License, GNU's Not Unix project | Copyleft licence option of R03 |
| HCI | Host Controller Interface (MIPI I3C HCI) | Standard controller register and queue map |
| HDL | Hardware description language | Verilog, SystemVerilog or VHDL |
| HDR | High data rate | I3C modes faster than SDR |
| HJ | Hot-Join | See table 14.2 |
| HPS | Hard processor system | Processor subsystem of the Agilex 5 SoC-FPGA (D10) |
| IBI | In-band interrupt | Interrupt sent over SDA |
| ID | Identifier | Identity value such as PID or TID |
| IEEE | Institute of Electrical and Electronics Engineers | Publisher of most closed I3C papers |
| IMU | Inertial measurement unit | Sensor class of D03 and D12 |
| IP | Intellectual property block | Reusable hardware design |
| IPR | Intellectual property rights | Licensing and patent terms of a standard |
| IRQ | Interrupt request | Interrupt output |
| I3C | Improved Inter-Integrated Circuit | MIPI two-wire bus studied here |
| I2C | Inter-Integrated Circuit (written I²C in prose) | Legacy two-wire bus |
| JEDEC | JEDEC Solid State Technology Association | Memory standards body that uses I3C Basic for DDR5 sideband |
| KiB | Kibibyte | 1024 bytes |
| LMMI | Lattice Memory Mapped Interface | Lattice native register bus in D07/D08 |
| LUT, LUT4 | Lookup table, four-input lookup table | FPGA logic cell |
| MCU | Microcontroller unit | Single-chip computer |
| MDB | Mandatory data byte | First byte of an IBI payload |
| MIPI | MIPI Alliance | Standards body for I3C |
| MMCM | Mixed-mode clock manager | AMD FPGA clock block |
| MRL, MWL | Maximum read length, maximum write length | Target limits set by SETMRL/SETMWL |
| NXP | NXP Semiconductors | Publisher of R04 |
| OCP | Open Compute Project | Source of the firmware recovery protocol in R01 |
| OD, PP | Open-drain, push-pull | Two SDA drive modes |
| PDF | Portable Document Format | Document file format |
| PEC | Packet error code | CRC-8 check used in D09 |
| PHY | Physical-layer interface | Pad drivers and bit-level electrical control |
| PID | Provisioned ID | 48-bit identity used in ENTDAA |
| PIO | Programmed input/output | HCI mode where software moves data through registers |
| PPA | Power, performance and area | Main hardware cost figures |
| RAM | Random-access memory | On-chip memory |
| RAND-Z | Reasonable and non-discriminatory, zero royalty | Patent commitment of MIPI I3C Basic |
| RDC | Reset-domain crossing | Signal transfer between reset domains |
| RTL | Register-transfer level | Synthesizable HDL description |
| SAM | Simplified address-mapped (network adapter) | Debug-over-I3C adapter in R05 |
| SCL, SDA | Serial clock, serial data | The two I3C bus lines |
| SDR | Single data rate | Base I3C transfer mode |
| SIR | Slave interrupt request | Older name for IBI |
| SoC | System-on-chip | Chip that integrates processors and IP |
| SPD | Serial presence detect | DDR5 module identity device on I3C |
| SPDX | Software Package Data Exchange | Standard licence identifiers |
| SRAM | Static RAM | On-chip memory of R02 queues |
| ST | STMicroelectronics | Publisher of D01 and D03 |
| SV | SystemVerilog | HDL of R01 and R02 |
| TCRI | Transfer Command and Response Interface | MIPI specification that holds HCI command formats |
| TE | Target error (TE0-TE6) | Error classes detected by a target |
| TI | Texas Instruments | Publisher of D11 |
| TID | Transaction ID | Tag that links a command to its response |
| TL-UL | TileLink Uncached Lightweight | On-chip bus of OpenTitan (R02) |
| TRM | Technical reference manual | Vendor register-level manual |
| TSL, TSP | Ternary symbol legacy, ternary symbol pure | HDR-TS modes of full I3C |
| TTI | Target Transaction Interface | Queue interface for the target role |
| TX, RX | Transmit, receive | Data direction |
| UG | User guide | Vendor document type of D07/D08 |
| URL | Uniform resource locator | Web address |
| US | United States (patent office) | Jurisdiction searched |
| UVM | Universal Verification Methodology | SystemVerilog verification framework |
| VDDIO | I/O supply voltage | Pad supply of sensors |
| VHDL, VHSIC | VHSIC Hardware Description Language, Very High Speed Integrated Circuit | HDL used in R05 |
| VIP | Verification IP | Reusable protocol checker and driver |
| VLSIT, VLSI | VLSI Technology, very-large-scale integration | Owner of this IP collection |
| WO | World Intellectual Property Organization publication | Patent family not searched |

### 14.2 Feature/function glossary

| Feature/function | Definition | How it works | Why a user needs it | Related features |
|---|---|---|---|---|
| ENTDAA dynamic address assignment | Procedure that gives each I3C target a dynamic address | Controller sends ENTDAA; targets arbitrate their 48-bit PID, BCR and DCR in open-drain; the winner receives the next address | Lets many identical sensors share a bus without straps | SETDASA / SETAASA, Device address / characteristics tables, Common Command Codes |
| Common Command Codes | Standard bus commands sent after the 7'h7E header | Broadcast CCCs go to all targets; direct CCCs are followed by a target address; targets answer GET CCCs from registers | Discovery, event control, reset and limits | ENTDAA dynamic address assignment, In-Band Interrupt, Target reset action |
| In-Band Interrupt | Interrupt raised by a target over SDA | Target drives its address during the header arbitration; controller ACKs and reads the mandatory data byte and payload | Removes interrupt wires; core reason to use I3C | Hot-Join, Device address / characteristics tables, DMA request interface |
| Open-drain / push-pull phase switching | Change of SDA drive mode within a frame | Open-drain for header, arbitration and ACK; push-pull for data at up to 12.5 MHz; optional keeper | Combines arbitration with high speed | Programmable SCL timing, Input spike / glitch filter |
| SDR target transfers | Target role for single data rate private transfers | Target engine decodes its dynamic address, receives write data, sends read data and ends with the T-bit | Required for any I3C device side | I²C-mode target (static address), Multiple / virtual target addresses, Target Transaction Interface |
| Interrupt and error reporting | Interrupt sources and error codes for software | Status, enable and force registers; CE0-CE3 and TE0-TE6 decoders; NACK and overflow flags | Software can see and recover from faults | Error recovery |
| Standard bus host interface | Register access over a standard on-chip bus | APB, AHB-Lite, AXI4-Lite or TL-UL slave adapter in front of the CSR block | Drop-in SoC integration | Command / response queue model, MIPI HCI register interface |
| SDR controller transfers | Controller role for single data rate private transfers | Controller sends START, header, address, data with T-bit and STOP or repeated START | Main function of a controller IP | Legacy I²C target support on a mixed bus, Command / response queue model |
| SETDASA / SETAASA | Dynamic address set from a known static address | Direct SETDASA to one static address or broadcast SETAASA to all; target copies static to dynamic address | Fast deterministic setup, used for DDR5 modules | ENTDAA dynamic address assignment |
| Error recovery | Documented way back to a working bus | Abort, resume after halt, HDR exit, timeouts and GETSTATUS checks | Avoids a full reset after a bus error | Interrupt and error reporting, HDR exit / restart pattern |
| Programmable SCL timing | Software-set clock high/low and bus timings | Separate open-drain and push-pull period counters plus bus-free and bus-available timers | Adapts to bus load and mixed buses | Open-drain / push-pull phase switching, Legacy I²C target support on a mixed bus |
| Command / response queue model | Descriptor-based software interface | Software writes command descriptors; hardware runs them and writes response descriptors with transaction IDs and errors | Less CPU time and simpler drivers | MIPI HCI register interface, TX/RX data FIFOs with thresholds |
| TX/RX data FIFOs with thresholds | Data buffers with programmable fill levels | FIFO status compared with a threshold raises an interrupt or DMA request | Fewer interrupts and efficient DMA bursts | DMA request interface, Command / response queue model |
| Timing control / max data speed | Time-stamping and speed-limit reporting | SETXTIME/GETXTIME synchronous or asynchronous timing control; GETMXDS reports read turnaround and speed | Sensor fusion needs sample times; controllers must respect slow reads | Common Command Codes |
| Legacy I²C target support on a mixed bus | Controller addressing of I²C devices on the I3C bus | I²C frames with Fm/Fm+ timing on the same lines; I²C devices ignore I3C traffic through their spike filters | Keeps existing devices usable | Programmable SCL timing, Input spike / glitch filter |
| HDR exit / restart pattern | Special SDA toggles that end an HDR transfer | Controller drives SDA transitions while SCL is low; targets count them | SDR-only devices stay synchronized while others use HDR | HDR-DDR mode, Target reset action |
| Device address / characteristics tables | Controller memory of attached devices | DAT holds addresses and IBI/handoff acceptance; DCT holds PID, BCR, DCR from DAA | Hardware IBI filtering and per-device commands | ENTDAA dynamic address assignment, In-Band Interrupt |
| Controller role request / handoff | Transfer of the Active Controller role | Secondary controller requests the bus (CRR, IBI-like); active controller hands over with GETACCCR and DEFTGTS | Systems with two controllers, for example a host and a BMC | SDR target transfers, Hot-Join |
| Hot-Join | Late joining of a target | Target sends 7'h02 during arbitration; controller ACKs and runs DAA | Supports power gating and hot-plug | In-Band Interrupt, ENTDAA dynamic address assignment |
| I²C-mode target (static address) | Target behaviour before it has a dynamic address | Target answers I²C frames at a static address with the spike filter on | Works with I²C-only hosts and allows SETDASA | SDR target transfers, Input spike / glitch filter |
| Target reset action | Bus-driven reset of a target | RSTACT CCC selects the action; the target reset pattern triggers it | Recovers a hung target without a wire | HDR exit / restart pattern, Error recovery |
| DMA request interface | Hardware handshake to a DMA controller | Requests per FIFO or queue when thresholds are reached | Moves sensor data without the CPU | TX/RX data FIFOs with thresholds |
| Low-power / wake-up support | Operation and wake-up in sleep states | Clock requests, SCL-clocked address match, always-on pattern detectors | Lets the SoC sleep while the bus works | SDR target transfers, Target reset action |
| Target Transaction Interface | Queue interface for the target role | TX/RX descriptor queues and response FIFOs similar to HCI | Firmware need not answer each byte in time | SDR target transfers, Command / response queue model |
| Input spike / glitch filter | Rejection of short pulses on SCL/SDA | Digital or analog filter of about 50 ns, disabled in I3C mode | Required for I²C compatibility of a target | Legacy I²C target support on a mixed bus, I²C-mode target (static address) |
| HDR-DDR mode | High data rate with data on both SCL edges | ENTHDR0, 16-bit words with parity, CRC5, exit pattern | About twice SDR throughput | HDR exit / restart pattern |
| Group addressing | Shared address for several targets | SETGRPA assigns a group address; writes reach all members | Multicast configuration | Common Command Codes |
| Multiple / virtual target addresses | Several logical targets in one block | Separate PID/DCR/address per logical target with its own FIFOs | One chip presents several functions | SDR target transfers |
| HDR-BT mode | Bulk transport HDR mode | Block-framed transfers with headers and CRC, v1.1+ | High-volume data, for example data-centre use | HDR-DDR mode |
| MIPI HCI register interface | Standard controller register map | Capability, PIO queue, DAT/DCT and interrupt registers defined by MIPI HCI | One generic driver for all compliant controllers | Command / response queue model, Device address / characteristics tables |
| Device / firmware recovery protocol | Platform recovery commands over I3C | Target-side handler for OCP recovery commands and image buffers | Secure recovery of server components | SDR target transfers |
| HDR-TSP / HDR-TSL | Ternary-symbol HDR modes | Data coded on SCL and SDA transitions as ternary symbols | Higher throughput in full I3C only | HDR-DDR mode, HDR exit / restart pattern |

## 15. References

Product documents (manifest IDs in [vlsit_source_manifest.csv](vlsit_source_manifest.csv); page numbers are PDF page indices):

- [D01] STMicroelectronics, RM0481 Reference manual STM32H523/533/543/553/562/563/573, Rev 6, 2026. https://www.st.com/resource/en/reference_manual/rm0481-stm32h52333xx-stm32h56263xx-and-stm32h573xx-armbased-32bit-mcus-stmicroelectronics.pdf
- [D03] STMicroelectronics, LSM6DSO datasheet DS12140, Rev 3, 2024. https://www.st.com/resource/en/datasheet/lsm6dso.pdf
- [D04] Espressif Systems, ESP32-P4 Technical Reference Manual, v1.0, 2026. https://documentation.espressif.com/esp32-p4_technical_reference_manual_en.pdf
- [D05] Renesas Electronics, RA4E2 Group User's Manual: Hardware R01UH0996EJ0150, Rev 1.50. https://www.renesas.com/en/document/mah/ra4e2-group-users-manual-hardware
- [D07] Lattice Semiconductor, I3C Controller IP User Guide FPGA-IPUG-02228, Rev 1.7, 2026. https://www.latticesemi.com/view_document?document_id=53844
- [D08] Lattice Semiconductor, I3C Target IP User Guide FPGA-IPUG-02227, Rev 1.7, 2026. https://www.latticesemi.com/view_document?document_id=53843
- [D09] AMD, AXI I3C Bus Interface v1.0 Product Guide PG439, 2025. https://docs.amd.com/r/en-US/pg439-axi-i3c
- [D10] Altera, Hard Processor System Technical Reference Manual: Agilex 5 SoCs 814346, 25.3.1, 2026. https://docs.altera.com (attachment URL in the manifest)
- [D11] Texas Instruments, J7200 DRA821 Processor TRM SPRUIU1D, Rev D, 2024. https://www.ti.com/lit/pdf/spruiu1
- [D12] Bosch Sensortec, BMI323 datasheet BST-BMI323-DS000-13, v1.7, 2026. https://www.bosch-sensortec.com/media/boschsensortec/downloads/datasheets/bst-bmi323-ds000.pdf

Paper:

- [P01] J. A. Gastmaier Marques, S. Arpadi, M. Luppe, "Open-Source FPGA Implementation of an I3C Controller", *Chips* 4(1):6, 2025, DOI 10.3390/chips4010006, CC BY 4.0. https://www.mdpi.com/2674-0729/4/1/6

RTL repositories (pinned commits in the manifest):

- [R01] https://github.com/chipsalliance/i3c-core @ 92687619c517218daeb9b2a297b17201875c6ac7
- [R02] https://github.com/lowRISC/opentitan (hw/ip/i3c) @ 9f9fa302dc2b663548b1b2a931aaf09c093c4cec
- [R03] https://github.com/analogdevicesinc/hdl (library/i3c_controller) @ 2dd9c5a3ff1b345802d7127418b066b104b82931
- [R04] https://github.com/NXP/i3c-slave-design @ e82a728f93f9a7d82d2948c7d84f217dec4d4343
- [R05] https://github.com/MIPI-Alliance/i3c_debug_target @ 12f2802c6d465d4a01ad7d069ef027e970db71aa
- [R06] https://github.com/mbits-mirafra/I3C_Controller_Design_IP @ dbaf49b250a2694e4b8276705d31c53bed925acb

Standards (user-supplied, local copies not redistributed):

- [S01] MIPI Alliance, Specification for I3C Basic, v1.0, 19 Jul 2018.
- [S02] MIPI Alliance, Specification for I3C Basic, v1.1.1, 9 Jun 2021, Public Release Edition.
- [S03] MIPI Alliance, Specification for I3C Basic, v1.2, 16 Dec 2024, Public Release Edition (copy of unverified provenance).

Standards and rights (lookup 2026-12-23): https://www.mipi.org/specifications/i3c-sensor-specification ; https://www.mipi.org/terms-conditions-i3c-basic ; https://www.mipi.org/specifications/i3c-hci ; patents as listed in section 9 with URLs in [work/notes_rights.md](work/notes_rights.md).
