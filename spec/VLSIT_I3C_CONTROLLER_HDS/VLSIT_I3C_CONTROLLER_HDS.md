---
document_type: asic_ip_design_specification
document_id: "VLSIT-I3C-CONTROLLER-HDS"
title: "I3C Controller Design Specification"
ip_name: "I3C Controller"
version: "0.6"
status: "Draft"
language: "SystemVerilog IEEE 1800-2017"
rtl_rules: "VLSIT_RTL_Design_Rule.md"
csr_spec: "VLSIT_I3C_CONTROLLER_CSR.xlsx"
---

# I3C Controller Design Specification

> **Purpose:** Normative design contract for architecture, RTL, verification, DFT, and physical integration of this IP.
>
> **Status of this draft (0.6, 2026-12-28):** all sections, the register workbook and the 16 module specifications are written for review. The first RTL is in `rtl/`; its simulation results and known gaps are in `verification/dv_spec.md` and its defects in `verification/bug_report.md`. The safety mechanisms of section 18 are new in 0.6 and are not verified yet. Timing and area are estimates: no target library was used. Section 20 lists the open items and the decisions made while the RTL was written.
>
> Requirement terms: **shall** = mandatory and testable; **should** = recommended; **may** = optional.

## Document map

1. [Purpose, scope, and product context](#1-purpose-scope-and-product-context)
2. [Normative references and precedence](#2-normative-references-and-precedence)
3. [Requirements and traceability](#3-requirements-and-traceability)
4. [Features and configurations](#4-features-and-configurations)
5. [Architecture](#5-architecture)
6. [External interfaces and ports](#6-external-interfaces-and-ports)
7. [Clock, reset, and power](#7-clock-reset-and-power)
8. [Parameters and elaboration configurations](#8-parameters-and-elaboration-configurations)
9. [Data representation and arithmetic](#9-data-representation-and-arithmetic)
10. [Detailed functional behavior](#10-detailed-functional-behavior)
11. [Register and programming model (CSR from workbook)](#11-register-and-programming-model)
12. [Error handling and recovery](#12-error-handling-and-recovery)
13. [Performance, power, and area](#13-performance-power-and-area)
14. [RTL implementation contract](#14-rtl-implementation-contract)
15. [Verification specification](#15-verification-specification)
16. [DFT and testability](#16-dft-and-testability)
17. [Physical design and timing integration](#17-physical-design-and-timing-integration)
18. [Security, safety, and reliability](#18-security-safety-and-reliability)
19. [Requirement-to-verification traceability](#19-requirement-to-verification-traceability)
20. [Assumptions, dependencies, and decisions](#20-assumptions-dependencies-and-decisions)
21. [Glossary](#21-glossary)
22. [References used to shape this template](#22-references-used-to-shape-this-template)

## 1. Purpose, scope, and product context

### 1.1 Purpose and scope

This IP connects a system-on-chip (SoC) to a two-wire bus and works as an I3C Basic controller, an I3C Basic target, or an I2C controller. One set of pads serves the I2C open-drain electrical mode and the I3C push-pull mode. Large features are removed at build time by parameters, and the highest supported I3C Basic version is selected by a parameter and can be lowered at run time.

**Included:** I3C Basic v1.0, v1.1.1 and v1.2 single data rate (SDR) controller and target; common command codes (CCC); dynamic address assignment (DAA); in-band interrupt (IBI); Hot-Join; target reset; controller role handoff; HDR-DDR; HDR-BT on one data lane; group addresses; virtual targets; I2C Standard-mode, Fast-mode and Fast-mode Plus controller with 7-bit and 10-bit addresses, clock stretching and multi-controller arbitration; I2C target on a static address; MIPI HCI v1.2 register model in PIO mode; APB4 host port; pad control for SCL and SDA; safety mechanisms for ASIL B or ASIL D, selected by a parameter.

**Excluded:** HDR-TSP and HDR-TSL (not part of I3C Basic); Multi-Lane; HDR-BT reads clocked by the target; HCI DMA mode (the host port is an APB4 completer, so the IP cannot read system memory); I2C High-speed and Ultra Fast-mode; the pad cells, the analog 50 ns spike filter, the pull-up devices and the SRAM macros, which the integrator supplies.

### 1.2 Deployment assumptions

| Item | Specification |
|---|---|
| Target SoC / product class | Sensor hub, board management controller (BMC) with DDR5 modules, automotive or industrial SoC (user answer 2026-12-23) |
| Technology / library assumptions | Technology independent. The limit is the logic depth of section 13.1 |
| Operating modes and workload | Controller, target, or secondary controller that changes role; SCL from 10 kHz to 12.9 MHz |
| Security / privilege context | APB protection is checked at the register block when enabled |
| External dependencies | Pads that meet section 6.5, analog spike filter, optional SRAM macros, optional external DMA controller |

### 1.3 Feature summary

| Feature ID | Feature | Required / optional | Configuration condition | Requirements |
|---|---|---|---|---|
| FEAT-001 | I3C SDR controller with CCC, DAA and IBI reception | Optional | `PARA_EN_CTRL` = 1 | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-010, REQ-FUNC-011 |
| FEAT-002 | I2C controller, Sm / Fm / Fm+, stretching, multi-controller | Optional | `PARA_EN_CTRL` = 1 | REQ-FUNC-003 |
| FEAT-003 | I3C target with IBI, Hot-Join, target reset and I2C static address | Optional | `PARA_EN_TGT` = 1 | REQ-FUNC-004 |
| FEAT-004 | Controller role handoff | Optional | `PARA_EN_HANDOFF` = 1 | REQ-FUNC-005 |
| FEAT-005 | HDR-DDR | Optional | `PARA_EN_HDR_DDR` = 1 | REQ-FUNC-006 |
| FEAT-006 | HDR-BT on one lane | Optional | `PARA_EN_HDR_BT` = 1 | REQ-FUNC-007 |
| FEAT-007 | Group addresses and virtual targets | Optional | `PARA_GRP_NUM` > 0, `PARA_VTGT_NUM` > 1 | REQ-FUNC-008 |
| FEAT-008 | Version selection | Required | Always present | REQ-FUNC-009 |
| FEAT-009 | One pad control scheme for I2C and I3C | Required | Always present | REQ-IF-001 to REQ-IF-010 |
| FEAT-010 | HCI PIO queues with DMA request and acknowledge | Required | Always present | REQ-IF-011 |
| FEAT-011 | Safety mechanisms with error injection and a two-rail alarm | Optional | `PARA_ASIL_TARGET` = 1 or 2 | REQ-SAFE-001 to REQ-SAFE-012 |

### 1.4 Real-world applications of the features

The numbers marked ASM-001 are proposed by the author and wait for confirmation in section 20.

| Feature ID | Real-world application (named system, example product) | What the application needs from the feature | Typical values | Consequence if missing or wrong | Requirements | Source |
|---|---|---|---|---|---|---|
| FEAT-001 | Smartphone sensor hub that reads a six-axis motion sensor such as the ST LSM6DSO | Short bursts that let the hub return to sleep | 12 bytes every 1 ms at 12.5 MHz | Longer bus activity drains the battery | REQ-FUNC-001, REQ-FUNC-002 | ASM-001 |
| FEAT-002 | BMC of a rack server that reads PMBus power supplies shared with a second BMC | Arbitration without data loss, and clock stretching | 400 kHz, 2 controllers, 400 pF | A lost arbitration corrupts a power supply command | REQ-FUNC-003 | ASM-001 |
| FEAT-003 | Companion microcontroller in a smart watch that reports events to the application processor | Interrupt without an extra wire, and late power-up | IBI with 1 to 4 data bytes | The host must poll, or the late device is never found | REQ-FUNC-004 | ASM-001 |
| FEAT-004 | Smartphone in which the sensor hub takes the bus while the application processor sleeps | Safe change of the device that drives SCL | Takeover within 100 us | Both devices drive SCL, or none does and the bus hangs | REQ-FUNC-005 | REF-003 section 6.5.3.2; ASM-001 |
| FEAT-005 | Industrial vibration monitor that streams a high-rate accelerometer to a gateway SoC | More payload in the same SCL frequency | About 20 Mbit/s payload at 12.5 MHz | Samples are dropped when the sensor FIFO overflows | REQ-FUNC-006 | ASM-001 |
| FEAT-006 | Server BMC that loads firmware into a board controller over the management bus | Long blocks protected by a cyclic redundancy check | 32-byte data blocks, 64 KB image | Slow update, or an undetected corrupt image | REQ-FUNC-007 | ASM-001 |
| FEAT-007 | Server memory channel with DDR5 module hubs that receive one common setting | One write that reaches several devices | 8 devices, 1 group | Settings change at different times in each module | REQ-FUNC-008 | ASM-001 |
| FEAT-008 | Automotive body controller SoC that keeps one software image over several sensor generations | Behaviour that matches the oldest device on the bus | tSCO class of 12 ns or 20 ns | An older sensor rejects a newer command | REQ-FUNC-009 | ASM-001 |
| FEAT-009 | Mixed sensor board of a robot vacuum with I3C motion and legacy I2C light sensors | The same two pins work in both electrical modes | 100 kHz open drain to 12.5 MHz push-pull | Two drivers fight on SDA, or a legacy part sees false clocks | REQ-IF-001 to REQ-IF-010 | REF-003 table 47; ASM-001 |
| FEAT-010 | BMC running Linux with an external DMA controller | Few interrupts during long transfers | 64-word queues, threshold 32 words | CPU load rises and the queue underruns | REQ-IF-011 | user answer 2026-12-23 |
| FEAT-011 | Automotive domain controller that reads radar or battery sensors over I3C | A hardware fault of the interface is reported before the SoC uses wrong data | Detection within half of the assumed FTTI of 10 ms | Wrong sensor data or a blocked bus stays unseen | REQ-SAFE-001 to REQ-SAFE-012 | Safety analysis in `safety/`; assumed goals |

## 2. Normative references and precedence

### 2.1 Normative references

| Ref ID | Document and revision | Applicable clauses | Authority / notes |
|---|---|---|---|
| REF-001 | MIPI I3C Basic v1.0 | SDR, CCC, electrical | Used when version v1.0 is selected |
| REF-002 | MIPI I3C Basic v1.1.1 | 5.1, 5.2.2, 5.2.4 | Used when version v1.1.1 is selected |
| REF-003 | MIPI I3C Basic v1.2, 16-Dec-2024 | 4.3, 5, 6.1, 6.2, 6.4, 6.5 | Default protocol authority |
| REF-004 | NXP UM10204 Rev 7.0, I2C-bus specification | 3, tables 10 and 11 | I2C behaviour and timing |
| REF-005 | MIPI I3C HCI v1.2, 15-Feb-2023 | 6.5, 6.8, 6.17, 7, 8 | Controller register model |
| REF-006 | MIPI I3C TCRI v1.0, 24-May-2022 | 6, 7.1 | Command and response descriptors, format 1 |
| REF-007 | Arm AMBA APB, IHI 0024D | APB4 | Host port |
| REF-008 | VLSIT RTL Design Rules v2, VLSIT_RTL_Design_Rule.md | All applicable rules | Mandatory coding and naming rule (selected by the user) |
| REF-009 | IEEE 1800-2017 SystemVerilog | Synthesizable subset | Subject to REF-008 |
| REF-010 | VLSIT_I3C_CONTROLLER_CSR.xlsx | All sheets | Sole authority for registers |

The MIPI and NXP documents are not redistributed with this IP. This specification paraphrases them and cites the clause and the page of the PDF file.

### 2.2 Source-of-truth and conflict handling

1. The I3C Basic version selected by section 8 defines I3C behaviour. REF-004 defines I2C behaviour on a pure I2C bus.
2. Where REF-003 restricts I2C on an I3C bus (table 47), REF-003 wins.
3. REF-008 is the coding rule. A requirement that conflicts with it is changed here, not waived in the RTL.
4. REF-010 is the only place that defines registers.
5. Open conflicts are recorded in section 20.

### 2.3 Compliance declaration

| Standard | Revision / profile | Role implemented | Options | Deviations |
|---|---|---|---|---|
| MIPI I3C Basic | v1.0, v1.1.1, v1.2 | Controller, target, secondary controller | HDR-DDR, HDR-BT, group address, virtual target, Hot-Join | HDR-BT uses one lane, and SCL is always driven by the controller |
| NXP I2C | UM10204 Rev 7.0, Sm / Fm / Fm+ | Controller; target on a static address | 10-bit address, stretching, arbitration (controller) | The target does not stretch SCL |
| MIPI I3C HCI | v1.2 | Host controller, PIO mode | HDR-DDR, standby controller | No DMA mode; HDR-BT uses VLSIT registers because HCI has no command for it |
| AMBA APB | APB4 | Completer | PSTRB, PPROT, PSLVERR | None |

## 3. Requirements and traceability

Simulation is written as SIM, formal proof as FORMAL, static timing analysis as STA, and inspection as INSP.

| ID | Requirement using shall/should/may | Source | Applies to | Verification method |
|---|---|---|---|---|
| REQ-FUNC-001 | The controller shall run private SDR reads and writes, broadcast CCCs and direct CCCs from HCI command descriptors. | REF-005 section 8.4 | FEAT-001 | SIM with a protocol checker |
| REQ-FUNC-002 | The controller shall accept or reject an IBI, a Hot-Join request and a controller role request in every arbitrable header. | REF-003 section 4.3.6 | FEAT-001 | SIM |
| REQ-FUNC-003 | The controller shall run I2C transfers at up to 100 kHz, 400 kHz and 1 MHz with 7-bit and 10-bit addresses, honour SCL stretching, and stop driving within the same bit when it loses arbitration. | REF-004 section 3 | FEAT-002 | SIM |
| REQ-FUNC-004 | The target shall receive and send SDR data with SCL as its only clock during a transfer. | user answer 2026-12-23 | FEAT-003 | SIM with the core clock at its limits |
| REQ-FUNC-005 | During a handoff, the old controller shall keep SCL driven high until the new controller has had time to drive it high too. | REF-003 section 6.5.3.2, PDF p364 | FEAT-004 | SIM with two instances |
| REQ-FUNC-006 | The IP shall send and receive HDR-DDR words with parity and CRC-5 check. | REF-003 section 6.2; HSR-01, section 18.9 | FEAT-005 | SIM |
| REQ-FUNC-007 | The IP shall run HDR-BT transfers started through dedicated VLSIT command registers. | user answer 2026-12-23 | FEAT-006 | SIM |
| REQ-FUNC-008 | The target shall answer each enabled virtual target address and each assigned group address. | REF-003 section 4.3.4.4 | FEAT-007 | SIM |
| REQ-FUNC-009 | The effective version shall be the lower of `PARA_MAX_VER` and the software setting, and it shall change only while the IP is disabled. | user answer 2026-12-23 | All | SIM, FORMAL |
| REQ-FUNC-010 | The controller shall send the first 7'h7E header after the bus enable with I2C Fm or Fm+ timing. | REF-003 section 4.3.2.1.1, PDF p58; tHIGH_INIT, PDF p190 | FEAT-001 | SIM with a target model that has a 50 ns filter |
| REQ-FUNC-011 | The controller shall hold SCL low only in the acknowledge, write parity, read end-of-data and first assigned-address bits, and shall end the transfer when the programmed limit is reached. | REF-003 section 6.10, PDF p429-430; HSR-02, section 18.9 | FEAT-001 | SIM |
| REQ-IF-001 | On a pure I2C bus, the IP shall hold `o_pad_scl` and `o_pad_sda` at 0 and shall signal with the output enables only. | REF-004 section 3; user answer 2026-12-23 | FEAT-009 | FORMAL |
| REQ-IF-002 | Every pad control shall come from a flop, or from flops combined in library cells in which every cell sees at most one input change at a time, in one direction, after a clock edge. | user answer 2026-12-23 | FEAT-009 | FORMAL, INSP |
| REQ-IF-003 | The IP shall not drive SDA high while another device is allowed to drive SDA. | REF-003 sections 4.3.2.2.1, 4.3.2.3 | FEAT-009 | SIM contention monitor, FORMAL |
| REQ-IF-004 | An output value shall be stable before its output enable is set, and shall not change until after its output enable is cleared. | Derived from REQ-IF-003 | FEAT-009 | FORMAL |
| REQ-IF-005 | SCL shall be open drain only in pure I2C mode; as active I3C controller the IP shall drive SCL push-pull. | REF-003 table 46 note 6, PDF p187 | FEAT-009 | FORMAL |
| REQ-IF-006 | The IP shall select for each line one of three pull-up states: none, High-Keeper, or open-drain pull-up. | REF-003 section 4.3.3.1, PDF p73 | FEAT-009 | SIM |
| REQ-IF-007 | After reset both lines shall be released, with no pull-up, and the spike filter enabled. | user answer 2026-12-23 | FEAT-009 | SIM |
| REQ-IF-008 | The target shall switch the spike filter off in the SCL high time of the acknowledge bit of the first 7'h7E header, so that it follows a bus that runs at full speed directly after this bit. | REF-003 section 4.3.2.1.1, PDF p58 | FEAT-003 | SIM |
| REQ-IF-009 | The drive select shall change only while the bus is free and both output enables are 0. | Derived from REQ-IF-002 | FEAT-009 | FORMAL |
| REQ-IF-010 | Target read data shall reach the SDA pad within 12 ns after SCL falls, so that the IP meets all three versions. | REF-001 tSCO; REF-003 table 50 | FEAT-003 | STA |
| REQ-IF-011 | The IP shall raise a DMA request when a queue passes its threshold and shall hold it until it is acknowledged. | user answer 2026-12-23 | FEAT-010 | SIM |
| REQ-CLK-001 | The APB clock and the core clock shall be asynchronous, each up to 600 MHz. | user answer 2026-12-23 | All | CDC analysis, STA |
| REQ-CLK-002 | No register-to-register path shall contain more than 15 logic gates. In CLK-CORE 16 gates are accepted (DEC-037). | user answers 2026-12-23 and 2026-12-26 | All | STA |
| REQ-RESET-001 | Reset shall release both pads without a clock. | Derived from REQ-IF-007 | All | SIM with stopped clocks |
| REQ-PARAM-001 | An illegal parameter combination shall stop elaboration. | REF-008 | All | Elaboration test |
| REQ-RTL-001 | The RTL shall not contain latches. | user rule 2026-12-23 | All | Lint, synthesis log |
| REQ-SAFE-001 | With `PARA_ASIL_TARGET` = 0 the IP shall behave as without the safety mechanisms, shall ignore the APB code inputs and shall hold the alarm at its idle value. | user approval 2026-12-27 | FEAT-011 | SIM, regression |
| REQ-SAFE-002 | The IP shall check a code of the address, control and write data of every APB transfer and shall supply a code of the read data (SM-03). | user approval 2026-12-27; HSR-03, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-003 | The IP shall hold all settings twice and shall report a lasting difference (SM-04B). | user approval 2026-12-27; HSR-05, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-004 | Every queue word shall carry a code over data and word index that corrects one and detects two wrong bits, for flop and RAM storage (SM-05). | user approval 2026-12-27; HSR-06, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-005 | The host, queue control and controller engines shall run in delayed lockstep; with `PARA_ASIL_TARGET` = 2 also the core side of the target (SM-06, SM-07). | user approval 2026-12-27; HSR-07, HSR-08, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-006 | The lockstep copy shall use one clock domain only. Synchronizers shall stay outside and all compared signals shall belong to this domain. | user rule 2026-12-25 | FEAT-011 | INSP, CDC analysis |
| REQ-SAFE-007 | An independent decoder shall compare the bus traffic of the target with the bytes that the target core moves; with `PARA_ASIL_TARGET` = 2 also command codes, settings, HDR and requests (SM-08A, SM-08B). | user approval 2026-12-27; HSR-09, HSR-10, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-008 | The IP shall compare the level of both lines with the driven level and shall release the lines after an error (SM-09). | user approval 2026-12-27; HSR-11, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-009 | A watchdog shall detect a transfer, request or handoff without progress. Software shall not be able to turn a mechanism off after the lock (SM-10). | user approval 2026-12-27; HSR-12, section 18.9 | FEAT-011 | SIM |
| REQ-SAFE-010 | Every enabled error shall set the two-rail alarm and shall stop new commands (SM-11). | user approval 2026-12-27; HSR-13, section 18.9 | FEAT-011 | SIM, fault injection |
| REQ-SAFE-011 | Software shall be able to test every mechanism, and the parity and CRC checkers, with an injected error on a free bus (REC-10). | user approval 2026-12-27; HSR-14, section 18.9 | FEAT-011 | SIM |
| REQ-SAFE-012 | A write to a full queue and a read of an empty queue shall set a status bit in every build. | user approval 2026-12-27 | All | SIM |

## 4. Features and configurations

| Configuration ID | Enabled features | Disabled features | Interfaces / widths | Intended use | Verification target |
|---|---|---|---|---|---|
| CFG-FULL | All features of 1.3 | None | APB4 32-bit, 1 bus | Secondary controller in an SoC; default | Full regression |
| CFG-CTRL | FEAT-001, FEAT-002, FEAT-005, FEAT-008 to FEAT-010 | Target, handoff, HDR-BT, groups | Same ports | Sensor hub | Controller regression |
| CFG-TGT | FEAT-003, FEAT-008 to FEAT-010 | Controller, handoff, HDR, groups, one virtual target | Same ports | Sensor or companion chip | Target regression |
| CFG-I2C | FEAT-002, FEAT-008 to FEAT-010 used in I2C mode | Target, handoff, HDR | Same ports | I2C replacement | I2C regression |
| CFG-ASILB | As CFG-FULL, and FEAT-011 with the ASIL B set | None | Same ports | Automotive use up to ASIL B | Full regression, safety tests |
| CFG-ASILD | As CFG-FULL, and FEAT-011 with the ASIL D set | None | Same ports | Automotive use up to ASIL D | Full regression, safety tests |

A feature disabled by a parameter is absent from the netlist. Its ports remain, its outputs are tied to the idle value of section 6.2, its registers read as 0, and its capability bits read as 0. A feature that is present can also be disabled by software while the IP is idle.

| Illegal combination | Reason | Response |
|---|---|---|
| `PARA_EN_CTRL` = 0 and `PARA_EN_TGT` = 0 | No bus role is left | Elaboration error |
| `PARA_EN_HANDOFF` = 1 without both roles | A role change needs both engines | Elaboration error |
| `PARA_EN_HDR_DDR` or `PARA_EN_HDR_BT` = 1 with `PARA_MAX_VER` = 0 | I3C Basic v1.0 has no HDR data mode | Elaboration error |
| `PARA_GRP_NUM` > 0 with `PARA_MAX_VER` = 0 | Group addresses start at v1.1.1 | Elaboration error |
| A queue depth that is not a power of two | Pointers wrap by their width | Elaboration error |
| `PARA_ASIL_TARGET` above 2 | Only three sets of mechanisms exist | Elaboration error |

What each effective version changes:

| Item | v1.0 | v1.1.1 | v1.2 |
|---|---|---|---|
| HDR-DDR, HDR-BT data | Not used; the target still detects entry and exit | Allowed | Allowed |
| Group address, target reset, virtual target | Off | Allowed | Allowed |
| CCC 0x95 | Not supported | GETCAPS | GETCAPS |
| Direct RSTDAA (0x86) | Allowed | Controller does not send it | Controller does not send it |
| tSCO limit used for the BCR limit bit | 12 ns | 12 ns | 20 ns |
| First 7'h7E header with slow timing | Sent slow too (safe) | Required | Required |

## 5. Architecture

### 5.1 Overview and block responsibilities

Software reaches the IP through APB4. The generated register block moves each access into the core clock domain, so all queues and command logic use one clock. The controller engine makes SCL from the core clock. The target engine uses the SCL pin as its clock, so it can receive with a slow or busy core clock. Both engines feed one pad stage that owns SCL and SDA.

| Block | Responsibility | Inputs / outputs | Clock/reset domain | State or storage |
|---|---|---|---|---|
| Register block | APB4 access, software settings, APB to core crossing | APB4; register fields | CLK-APB, CLK-CORE | Registers |
| Host logic | HCI queue ports, thresholds, device tables, HDR-BT command registers, interrupts, DMA requests | Register events; queue ports | CLK-CORE | Device address and characteristics tables |
| Queues | Command, response, transmit, receive and IBI storage, separate for controller and target | Push and pop | CLK-CORE | Flop array or SRAM |
| Command engine | Decodes descriptors, builds SDR and CCC frames, runs DAA, handles IBI and handoff, writes responses | Queues; bit engine requests | CLK-CORE | State machine, byte counters |
| Bit engine | SCL generation, START and STOP, one bit or one bit pair at a time, I2C stretching and arbitration, bus timers | Bit requests; pad requests | CLK-CORE | State machine, timers |
| Controller HDR | HDR-DDR and HDR-BT framing, parity and CRC | Byte stream; bit engine | CLK-CORE | CRC registers |
| Bus event detector (function block of the target SDR engine) | START, STOP, HDR exit, HDR restart and target reset patterns | SCL and SDA pins | CLK-SDA, CLK-SCL | Toggle flops, 4-bit counter |
| Target SDR engine | Address match, SDR bytes, acknowledge, end-of-data bit, I2C static address | Pins; byte crossing | CLK-SCL | State machine, shift register |
| Target CCC | CCC decode, DAA participant, dynamic and group addresses | Target bytes | CLK-SCL | Address registers |
| Target HDR | HDR-DDR and HDR-BT on the target side | Pins; byte crossing | CLK-SCL both edges | CRC registers |
| Target core side | IBI, Hot-Join and role requests, bus idle timers, byte order towards the queues | Queues; target engines | CLK-CORE | State machine, timers |
| Target crossing | Byte FIFOs between the SCL domain and the target core side, and all synchronizers of this path | Target engines; target core side | CLK-CORE, CLK-SCL | Crossing FIFOs |
| Pad stage | Role selection, output merge, pull-up, drive and filter controls | Engine requests; pad pins | CLK-CORE, CLK-SCL | Output flops |
| Safety monitor | APB code check, replay of accesses for the register copy, pad monitor, watchdog, alarm, error injection (section 18.2) | APB4; pads; errors of all mechanisms | CLK-APB, CLK-CORE | Safety state, timers |
| Lockstep copy | Second register block, host, controller engines and, for ASIL D, target core side, with the comparators (section 18.2) | Delayed inputs of the main logic; outputs to compare | CLK-CORE | As the main logic |
| Target bus checker | Second decoder of the bus and compare with the target core side (section 18.2) | Pins; taps of the target core side | CLK-CORE | State machine, compare queues |

Main decisions and their cost:

- **SCL-clocked target.** The read path from SCL to SDA contains no synchronizer, which makes the 12 ns limit reachable. The cost is two pin clocks and more crossings.
- **All queues in the core domain.** Only the byte crossing to the target engine needs an asynchronous FIFO. It is a module of its own, so the target core side has one clock and can run in lockstep.
- **One pad stage.** Every rule against contention is checked in one module.
- **Safety logic beside the function.** The mechanisms watch the function and do not sit in its data paths, except for the queue code. With `PARA_ASIL_TARGET` = 0 they are not built.

### 5.2 Block diagram

![I3C controller and target top-level block diagram](figures/i3c_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "i3c_block_diagram.drawio",
  "table_suffix": "",
  "layout": {
    "gap_h": 170,
    "gap_v": 170,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "TOP",
      "(m_i3c_top)"
    ],
    "block_label": [
      "TOP",
      "(m_i3c_top)"
    ],
    "block_row": [
      "TOP (m_i3c_top)",
      "I3C Basic and I2C controller and target.",
      "Section 14.2"
    ]
  },
  "frame_row": [
    "TOP (m_i3c_top) frame",
    "IP top. It connects the blocks and checks the parameters. Synchronizers, asynchronous FIFOs and library cells are instances inside the drawn blocks.",
    "Section 14.2"
  ],
  "frame_interfaces": [
    "APB",
    "CRAPB",
    "INT",
    "DMA",
    "SCL",
    "SDA",
    "SCAN",
    "RSTRQ",
    "CRCOR"
  ],
  "blocks": [
    {
      "key": "tie",
      "label": [
        "u_tie",
        "(m_vlsit_tie)"
      ],
      "width": 180,
      "row": 0,
      "col": 0,
      "row_name": "u_tie (m_vlsit_tie)",
      "function": "Tie cells that give the constant version number to the register block.",
      "source": "Section 14.2"
    },
    {
      "key": "csr",
      "label": [
        "u_csr",
        "(m_vlsit_csr_i3c)"
      ],
      "width": 220,
      "row": 1,
      "col": 0,
      "row_name": "u_csr (m_vlsit_csr_i3c)",
      "function": "Generated register block. It accepts APB accesses, moves them from the bus clock to the core clock and holds the software settings.",
      "source": "Section 14.2"
    },
    {
      "key": "host",
      "label": [
        "u_host",
        "(m_i3c_host)"
      ],
      "width": 160,
      "row": 1,
      "col": 1,
      "row_name": "u_host (m_i3c_host)",
      "function": "Host logic. It turns register accesses into queue operations, holds the eight queues and the device tables, compares fill levels with thresholds, and drives the interrupts and DMA requests.",
      "source": "Section 14.2"
    },
    {
      "key": "ctrl_hdr",
      "label": [
        "u_ctrl_hdr",
        "(m_i3c_ctrl_hdr)"
      ],
      "width": 220,
      "row": 0,
      "col": 4,
      "row_name": "u_ctrl_hdr (m_i3c_ctrl_hdr)",
      "function": "Controller HDR framing. It builds and checks HDR-DDR and HDR-BT words, parity and cyclic redundancy codes. It is absent when both HDR parameters are 0.",
      "source": "Section 14.2"
    },
    {
      "key": "ctrl_cmd",
      "label": [
        "u_ctrl_cmd",
        "(m_i3c_ctrl_cmd)"
      ],
      "width": 220,
      "row": 1,
      "col": 2,
      "row_name": "u_ctrl_cmd (m_i3c_ctrl_cmd)",
      "function": "Command engine. It decodes command descriptors, builds SDR, CCC, address assignment and I2C frames, serves requests from targets, and writes responses.",
      "source": "Section 14.2"
    },
    {
      "key": "ctrl_bit",
      "label": [
        "u_ctrl_bit",
        "(m_i3c_ctrl_bit)"
      ],
      "width": 220,
      "row": 1,
      "col": 5,
      "row_name": "u_ctrl_bit (m_i3c_ctrl_bit)",
      "function": "Bit engine. It makes SCL from the core clock, forms START, STOP and data bits with the programmed timing, follows I2C clock stretching and arbitration, and measures bus idle times.",
      "source": "Section 14.2"
    },
    {
      "key": "pad",
      "label": [
        "u_pad",
        "(m_i3c_pad)"
      ],
      "width": 140,
      "row": 1,
      "col": 6,
      "row_name": "u_pad (m_i3c_pad)",
      "function": "Pad stage. It selects the engine that owns the bus, joins the output flops without glitches, and controls the pull-up, keeper, drive and filter of the pads.",
      "source": "Section 14.2"
    },
    {
      "key": "tgt_core",
      "label": [
        "u_tgt_core",
        "(m_i3c_tgt_core)"
      ],
      "width": 220,
      "row": 2,
      "col": 2,
      "row_name": "u_tgt_core (m_i3c_tgt_core)",
      "function": "Core clock side of the target. It moves bytes between the queues and the crossing, raises interrupt, Hot-Join and role requests, and measures bus available and idle times.",
      "source": "Section 14.2"
    },
    {
      "key": "tgt_cdc",
      "label": [
        "u_tgt_cdc",
        "(m_i3c_tgt_cdc)"
      ],
      "width": 200,
      "row": 2,
      "col": 3,
      "row_name": "u_tgt_cdc (m_i3c_tgt_cdc)",
      "function": "Crossing between the target engines on SCL and the target core side. It holds the byte FIFO on the receive side and all synchronizers of this path.",
      "source": "Section 14.2"
    },
    {
      "key": "tgt_sdr",
      "label": [
        "u_tgt_sdr",
        "(m_i3c_tgt_sdr)"
      ],
      "width": 200,
      "row": 2,
      "col": 4,
      "row_name": "u_tgt_sdr (m_i3c_tgt_sdr)",
      "function": "Target SDR engine clocked by SCL. It detects bus events, matches addresses, receives and sends bytes, and selects the source of the target output data.",
      "source": "Section 14.2"
    },
    {
      "key": "tgt_ccc",
      "label": [
        "u_tgt_ccc",
        "(m_i3c_tgt_ccc)"
      ],
      "width": 200,
      "row": 3,
      "col": 4,
      "row_name": "u_tgt_ccc (m_i3c_tgt_ccc)",
      "function": "Target command code handler. It decodes common command codes, takes part in dynamic address assignment and holds the assigned addresses.",
      "source": "Section 14.2"
    },
    {
      "key": "tgt_hdr",
      "label": [
        "u_tgt_hdr",
        "(m_i3c_tgt_hdr)"
      ],
      "width": 200,
      "row": 3,
      "col": 5,
      "row_name": "u_tgt_hdr (m_i3c_tgt_hdr)",
      "function": "Target HDR engine. It receives and sends HDR-DDR and HDR-BT words on both SCL edges. It is absent when both HDR parameters are 0.",
      "source": "Section 14.2"
    }
  ],
  "connectors": [
    {
      "id": "VER",
      "src": "tie",
      "src_side": "B",
      "dst": "csr",
      "dst_side": "T"
    },
    {
      "id": "REG",
      "src": "csr",
      "src_side": "R",
      "dst": "host",
      "dst_side": "L"
    },
    {
      "id": "CMDQ",
      "src": "host",
      "src_side": "R",
      "dst": "ctrl_cmd",
      "dst_side": "L"
    },
    {
      "id": "TGTQ",
      "src": "host",
      "src_side": "B",
      "dst": "tgt_core",
      "dst_side": "L"
    },
    {
      "id": "BITRQ",
      "src": "ctrl_cmd",
      "src_side": "R",
      "dst": "ctrl_bit",
      "dst_side": "L"
    },
    {
      "id": "CHDR",
      "src": "ctrl_cmd",
      "src_side": "T",
      "dst": "ctrl_hdr",
      "dst_side": "L"
    },
    {
      "id": "HBIT",
      "src": "ctrl_hdr",
      "src_side": "R",
      "dst": "ctrl_bit",
      "dst_side": "T"
    },
    {
      "id": "CPAD",
      "src": "ctrl_bit",
      "src_side": "R",
      "dst": "pad",
      "dst_side": "L"
    },
    {
      "id": "ROLE",
      "src": "tgt_core",
      "src_side": "T",
      "dst": "ctrl_cmd",
      "dst_side": "B"
    },
    {
      "id": "TSCL",
      "src": "tgt_sdr",
      "src_side": "L",
      "dst": "tgt_cdc",
      "dst_side": "R"
    },
    {
      "id": "TBYTE",
      "src": "tgt_cdc",
      "src_side": "L",
      "dst": "tgt_core",
      "dst_side": "R"
    },
    {
      "id": "TPAD",
      "src": "tgt_sdr",
      "src_side": "R",
      "dst": "pad",
      "dst_side": "B"
    },
    {
      "id": "TCCC",
      "src": "tgt_sdr",
      "src_side": "B",
      "dst": "tgt_ccc",
      "dst_side": "T"
    },
    {
      "id": "THDR",
      "src": "tgt_sdr",
      "src_side": "R",
      "dst": "tgt_hdr",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "APB",
      "block": "csr",
      "side": "L",
      "dir": "in",
      "pos": -10,
      "text": [
        "APB",
        "APB4"
      ]
    },
    {
      "id": "CRAPB",
      "block": "csr",
      "side": "L",
      "dir": "in",
      "pos": 10,
      "text": [
        "CRAPB",
        "i_clk_apb, i_rst_n_apb"
      ]
    },
    {
      "id": "INT",
      "block": "host",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "INT",
        "interrupts"
      ]
    },
    {
      "id": "DMA",
      "block": "host",
      "side": "T",
      "dir": "out",
      "pos": 60,
      "text": [
        "DMA",
        "request / ack"
      ]
    },
    {
      "id": "SCL",
      "block": "pad",
      "side": "R",
      "dir": "out",
      "pos": -15,
      "text": [
        "SCL",
        "pad ring"
      ]
    },
    {
      "id": "SDA",
      "block": "pad",
      "side": "R",
      "dir": "out",
      "pos": 15,
      "text": [
        "SDA",
        "pad ring"
      ]
    },
    {
      "id": "SCAN",
      "block": "pad",
      "side": "B",
      "dir": "in",
      "pos": 40,
      "text": [
        "SCAN",
        "i_dft_scan_*"
      ]
    },
    {
      "id": "RSTRQ",
      "block": "tgt_core",
      "side": "L",
      "dir": "out",
      "pos": 20,
      "text": [
        "RSTRQ",
        "reset requests"
      ]
    },
    {
      "id": "CRCOR",
      "block": "host",
      "side": "T",
      "dir": "in",
      "pos": -60,
      "text": [
        "CRCOR",
        "i_clk_core, i_rst_n_core"
      ]
    }
  ],
  "nets": [
    {
      "entry": "CRCOR",
      "sinks": [
        {
          "id": "CK0",
          "block": "csr",
          "side": "B",
          "pos": 0
        },
        {
          "id": "CK1",
          "block": "ctrl_cmd",
          "side": "T",
          "pos": -60
        },
        {
          "id": "CK2",
          "block": "ctrl_hdr",
          "side": "T",
          "pos": 0
        },
        {
          "id": "CK3",
          "block": "ctrl_bit",
          "side": "T",
          "pos": 60
        },
        {
          "id": "CK4",
          "block": "pad",
          "side": "B",
          "pos": 0
        },
        {
          "id": "CK5",
          "block": "tgt_core",
          "side": "B",
          "pos": 0
        }
      ]
    }
  ],
  "interfaces": [
    {
      "id": "VER",
      "name": "Version number",
      "category": "custom",
      "active": "u_tie -> u_csr",
      "signals": "u_tie -> u_csr: w_ver_major, w_ver_minor"
    },
    {
      "id": "REG",
      "name": "Register fields and queue port events",
      "category": "custom",
      "active": "u_csr -> u_host",
      "signals": "u_csr -> u_host: w_reg_wr_en, w_reg_wr_addr, w_reg_rd_en, w_reg_rd_addr, w_reg_wdata, w_cfg_host; u_host -> u_csr: w_sts_host, w_queue_rdata"
    },
    {
      "id": "CMDQ",
      "name": "Command, response and data queue access",
      "category": "custom",
      "active": "u_host -> u_ctrl_cmd",
      "signals": "u_host -> u_ctrl_cmd: w_cmd_valid, w_cmd_data, w_tx_valid, w_tx_data, w_rx_ready, w_dev_entry, w_bt_start, w_bt_cmd; u_ctrl_cmd -> u_host: w_cmd_ready, w_tx_ready, w_rx_valid, w_rx_data, w_resp_valid, w_resp_data, w_ibi_valid, w_ibi_data, w_dev_idx, w_dev_addr, w_bt_result"
    },
    {
      "id": "TGTQ",
      "name": "Target queues and settings",
      "category": "custom",
      "active": "u_host -> u_tgt_core",
      "signals": "u_host -> u_tgt_core: w_tgt_tx_valid, w_tgt_tx_data, w_tgt_rx_ready, w_tgt_req, w_tgt_config; u_tgt_core -> u_host: w_tgt_tx_ready, w_tgt_rx_valid, w_tgt_rx_data, w_tgt_event"
    },
    {
      "id": "BITRQ",
      "name": "Bit and bus condition requests",
      "category": "custom",
      "active": "u_ctrl_cmd -> u_ctrl_bit",
      "signals": "u_ctrl_cmd -> u_ctrl_bit: w_bit_valid, w_bit_op, w_bit_data, w_bit_mode, w_bit_timing, w_role_op; u_ctrl_bit -> u_ctrl_cmd: w_bit_ready, w_bit_done, w_bit_rdata, w_bit_arb_lost, w_bus_state, w_role_state"
    },
    {
      "id": "CHDR",
      "name": "HDR byte stream",
      "category": "custom",
      "active": "u_ctrl_cmd -> u_ctrl_hdr",
      "signals": "u_ctrl_cmd -> u_ctrl_hdr: w_hdr_start, w_hdr_mode, w_hdr_cmd, w_hdr_len, w_hdr_tx_valid, w_hdr_tx_data, w_hdr_rx_ready; u_ctrl_hdr -> u_ctrl_cmd: w_hdr_tx_ready, w_hdr_rx_valid, w_hdr_rx_data, w_hdr_done, w_hdr_err"
    },
    {
      "id": "HBIT",
      "name": "HDR bit pairs",
      "category": "custom",
      "active": "u_ctrl_hdr -> u_ctrl_bit",
      "signals": "u_ctrl_hdr -> u_ctrl_bit: w_pair_valid, w_pair_data, w_pair_oe; u_ctrl_bit -> u_ctrl_hdr: w_pair_ready, w_pair_rdata"
    },
    {
      "id": "CPAD",
      "name": "Controller pad request",
      "category": "custom",
      "active": "u_ctrl_bit -> u_pad",
      "signals": "u_ctrl_bit -> u_pad: w_ctrl_scl, w_ctrl_scl_oe, w_ctrl_sda, w_ctrl_sda_oe, w_ctrl_pu_en, w_ctrl_hk_en, w_drv_sel, w_role_sel; u_pad -> u_ctrl_bit: w_scl_sync, w_sda_sync"
    },
    {
      "id": "ROLE",
      "name": "Controller role change",
      "category": "custom",
      "active": "u_tgt_core -> u_ctrl_cmd",
      "signals": "u_tgt_core -> u_ctrl_cmd: w_role_take_req; u_ctrl_cmd -> u_tgt_core: w_role_give_req, w_role_active"
    },
    {
      "id": "TSCL",
      "name": "Target bytes and bus events",
      "category": "custom",
      "active": "u_tgt_sdr -> u_tgt_cdc",
      "signals": "u_tgt_sdr -> u_tgt_cdc: received byte with status, transmit pop, event toggles; u_tgt_cdc -> u_tgt_sdr: transmit byte, empty flag, live status"
    },
    {
      "id": "TBYTE",
      "name": "Received entries and synchronized events",
      "category": "custom",
      "active": "u_tgt_cdc -> u_tgt_core",
      "signals": "u_tgt_cdc -> u_tgt_core: received entry, write pointer, event pulses, transmit read pointer; u_tgt_core -> u_tgt_cdc: read pointer, transmit bytes, live status"
    },
    {
      "id": "TPAD",
      "name": "Target pad request and pins",
      "category": "custom",
      "active": "u_tgt_sdr -> u_pad",
      "signals": "u_tgt_sdr -> u_pad: w_tgt_sda, w_tgt_sda_oe, w_tgt_flt_dis, w_start_set, w_start_clr; u_pad -> u_tgt_sdr: w_clk_scl, w_clk_sda, w_rst_n_scl, w_sda_pin"
    },
    {
      "id": "TCCC",
      "name": "Command code bytes",
      "category": "custom",
      "active": "u_tgt_sdr -> u_tgt_ccc",
      "signals": "u_tgt_sdr -> u_tgt_ccc: w_ccc_valid, w_ccc_byte, w_ccc_start, w_ccc_hdr; u_tgt_ccc -> u_tgt_sdr: w_ccc_tx_byte, w_ccc_ack, w_dyn_addr, w_grp_addr, w_ccc_state"
    },
    {
      "id": "THDR",
      "name": "Target HDR mode and data",
      "category": "custom",
      "active": "u_tgt_sdr -> u_tgt_hdr",
      "signals": "u_tgt_sdr -> u_tgt_hdr: w_hdr_active, w_hdr_mode_sel, w_hdr_tx_byte, w_hdr_sda_in, w_hdr_restart; u_tgt_hdr -> u_tgt_sdr: w_hdr_sda_pair, w_hdr_oe, w_hdr_rx_push, w_hdr_rx_byte, w_hdr_tx_pop, w_hdr_crc_err"
    },
    {
      "id": "APB",
      "name": "APB4 host port",
      "category": "standard protocol (APB4)",
      "active": "SoC -> IP",
      "signals": "SoC -> IP: i_apb_psel, i_apb_penable, i_apb_pwrite, i_apb_paddr, i_apb_pwdata, i_apb_pstrb, i_apb_pprot; IP -> SoC: o_apb_pready, o_apb_prdata, o_apb_pslverr"
    },
    {
      "id": "CRAPB",
      "name": "APB clock and reset",
      "category": "custom",
      "active": "SoC -> IP",
      "signals": "i_clk_apb, i_rst_n_apb (active low)"
    },
    {
      "id": "INT",
      "name": "Interrupts",
      "category": "custom",
      "active": "IP -> SoC",
      "signals": "o_int_hci, o_int_tgt"
    },
    {
      "id": "DMA",
      "name": "DMA handshake",
      "category": "custom",
      "active": "IP -> DMA controller",
      "signals": "IP -> DMA: o_dma_tx_req, o_dma_rx_req, o_dma_tgt_tx_req, o_dma_tgt_rx_req; DMA -> IP: i_dma_tx_ack, i_dma_rx_ack, i_dma_tgt_tx_ack, i_dma_tgt_rx_ack"
    },
    {
      "id": "SCL",
      "name": "SCL pad signals",
      "category": "standard protocol (I3C, I2C)",
      "active": "IP -> pad ring",
      "signals": "IP -> pad: o_pad_scl, o_pad_scl_oe, o_pad_scl_pu_en, o_pad_scl_hk_en, o_pad_drv_sel, o_pad_flt_dis; pad -> IP: i_pad_scl"
    },
    {
      "id": "SDA",
      "name": "SDA pad signals",
      "category": "standard protocol (I3C, I2C)",
      "active": "IP -> pad ring",
      "signals": "IP -> pad: o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_hk_en; pad -> IP: i_pad_sda. The drive and filter controls listed with SCL serve both pads."
    },
    {
      "id": "SCAN",
      "name": "Scan control",
      "category": "custom",
      "active": "Test controller -> IP",
      "signals": "i_dft_scan_mode, i_dft_scan_en, i_dft_scan_clk, i_dft_scan_rst_n"
    },
    {
      "id": "RSTRQ",
      "name": "Target reset requests",
      "category": "custom",
      "active": "IP -> SoC reset controller",
      "signals": "o_ctrl_rst_per_req, o_ctrl_rst_chip_req"
    },
    {
      "id": "CRCOR",
      "name": "Core clock and reset",
      "category": "custom",
      "active": "SoC -> IP",
      "signals": "i_clk_core, i_rst_n_core (active low)"
    }
  ],
  "legend_note": "The enclosing frame is the top module; blocks inside are its instances. The target SDR, CCC and HDR engines use the SCL pin as clock and receive no core clock.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 5-1. I3C controller and target top-level block diagram. Source: `figures/i3c_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

### 5.3 Transaction and dataflow

**Controller write or read:** software fills the transmit queue if needed and writes two command words. The command engine starts when the transmit or receive start threshold is met. It requests START, header, data and STOP or repeated START from the bit engine. It then writes one response word and can raise an interrupt.

**HDR-BT transfer:** software writes the dedicated command registers. The command is accepted only when the HCI command queue is empty and the bus engine is idle, because both paths share the transmit and receive queues. Otherwise the start is refused and the status register reports it. While HDR-BT runs, HCI commands wait in their queue.

**Target write:** the SDR engine matches the address, acknowledges in the SCL domain, checks parity, and pushes each byte into the asynchronous FIFO on the SCL edge of the ninth bit. No later SCL edge is needed to deliver the last byte.

**Target read:** the target core side fills the crossing before software declares data ready. If no byte is ready when the address is received, the target does not acknowledge. It never stretches SCL.

### 5.4 Invariants

| ID | Invariant |
|---|---|
| INV-001 | At most one of the controller engine and the target engine can drive a pad. |
| INV-002 | On a pure I2C bus both output values are 0. |
| INV-003 | SCL is never enabled by the target engine. |
| INV-004 | `o_pad_sda` = 1 with `o_pad_sda_oe` = 1 occurs only in a push-pull phase owned by this IP. |
| INV-005 | An output value never changes in the same clock edge as its enable. |
| INV-006 | The drive select is constant from START to STOP. |
| INV-007 | A queue is never written when full and never read when empty. |
| INV-008 | The lockstep copy runs exactly 2 core cycles behind the main logic. |
| INV-009 | Without an injected error and without a fault, no safety mechanism reports an error. |

## 6. External interfaces and ports

### 6.1 Interface inventory

| Interface ID | Type and revision | Role | Direction at IP boundary | Clock domain | Required / optional | Configurations |
|---|---|---|---|---|---|---|
| IF-001 | APB4 (REF-007) | Completer | Requests in, responses out | CLK-APB | Required | All |
| IF-002 | I3C Basic and I2C pads (REF-003, REF-004) | Controller, target | Both | CLK-CORE, CLK-SCL | Required | All |
| IF-003 | Interrupts | Source | Out | CLK-CORE | Required | All |
| IF-004 | DMA request and acknowledge | Source | Both | CLK-CORE | Optional use | All |
| IF-005 | Reset requests from the I3C target reset | Source | Out | CLK-CORE | Optional | `PARA_EN_TGT` = 1 |
| IF-006 | Scan | Sink | In | Scan clock | Required | All |
| IF-007 | APB code (section 18.3) | Checker and source | Both | CLK-APB | Required | `PARA_ASIL_TARGET` > 0; else unused |
| IF-008 | Safety alarm | Source | Out | CLK-CORE | Required | `PARA_ASIL_TARGET` > 0; else idle |

### 6.2 Complete port list

| Port | Direction | Width | Meaning | Clock domain | Signal type | Reset / idle value | Timing / sampling | Configurations |
|---|---|---:|---|---|---|---|---|---|
| i_clk_core | Input | 1 | Core clock | CLK-CORE | clock | Running | Rising edge | All |
| i_rst_n_core | Input | 1 | Core reset, active low | CLK-CORE | reset | 0 in reset | Asynchronous assertion, release synchronous to i_clk_core | All |
| i_clk_apb | Input | 1 | APB clock | CLK-APB | clock | Running | Rising edge | All |
| i_rst_n_apb | Input | 1 | APB reset, active low | CLK-APB | reset | 0 in reset | Asynchronous assertion, release synchronous to i_clk_apb | All |
| i_apb_psel | Input | 1 | APB select | CLK-APB | level | 0 | APB4 protocol | All |
| i_apb_penable | Input | 1 | APB enable phase | CLK-APB | level | 0 | APB4 protocol | All |
| i_apb_pwrite | Input | 1 | 1 = write | CLK-APB | level | 0 | APB4 protocol | All |
| i_apb_paddr | Input | 16 | Byte address | CLK-APB | data, valid with PSEL | 0 | APB4 protocol | All |
| i_apb_pwdata | Input | 32 | Write data | CLK-APB | data, valid with PSEL | 0 | APB4 protocol | All |
| i_apb_pstrb | Input | 4 | Write strobes | CLK-APB | data, valid with PSEL | 0 | APB4 protocol | All |
| i_apb_pprot | Input | 3 | Protection type | CLK-APB | data, valid with PSEL | 0 | APB4 protocol | All |
| o_apb_pready | Output | 1 | Transfer complete | CLK-APB | level | Generator value | APB4 protocol | All |
| o_apb_prdata | Output | 32 | Read data | CLK-APB | data, valid with PREADY | 0 | APB4 protocol | All |
| o_apb_pslverr | Output | 1 | Transfer error | CLK-APB | data, valid with PREADY | 0 | APB4 protocol | All |
| i_apb_addr_code | Input | 7 | Code of address and control, section 18.3 | CLK-APB | data, valid with PSEL | Any value | Stable from the setup phase to PREADY | `PARA_ASIL_TARGET` > 0; else ignored |
| i_apb_wdata_code | Input | 7 | Code of the write data, section 18.3 | CLK-APB | data, valid with PSEL and PWRITE | Any value | Stable from the setup phase to PREADY | `PARA_ASIL_TARGET` > 0; else ignored |
| o_apb_rdata_code | Output | 7 | Code of the read data, section 18.3 | CLK-APB | data, valid with PREADY of a read | 0 | Made from the register copy, not from `o_apb_prdata` | `PARA_ASIL_TARGET` > 0; else 0 |
| o_int_hci | Output | 1 | Controller interrupt, active high | CLK-CORE | level | 0 | Held until the cause is cleared | `PARA_EN_CTRL`; else 0 |
| o_int_tgt | Output | 1 | Target interrupt, active high | CLK-CORE | level | 0 | Held until the cause is cleared | `PARA_EN_TGT`; else 0 |
| o_dma_tx_req | Output | 1 | DMA request of the controller transmit queue | CLK-CORE | level | 0 | Held until the acknowledge is sampled | `PARA_EN_CTRL`; else 0 |
| i_dma_tx_ack | Input | 1 | DMA acknowledge of the controller transmit queue | CLK-CORE | pulse, 1 cycle | 0 | Synchronous to i_clk_core | `PARA_EN_CTRL`; else 0 |
| o_dma_rx_req | Output | 1 | DMA request of the controller receive queue | CLK-CORE | level | 0 | Held until the acknowledge is sampled | `PARA_EN_CTRL`; else 0 |
| i_dma_rx_ack | Input | 1 | DMA acknowledge of the controller receive queue | CLK-CORE | pulse, 1 cycle | 0 | Synchronous to i_clk_core | `PARA_EN_CTRL`; else 0 |
| o_dma_tgt_tx_req | Output | 1 | DMA request of the target transmit queue | CLK-CORE | level | 0 | Held until the acknowledge is sampled | `PARA_EN_TGT`; else 0 |
| i_dma_tgt_tx_ack | Input | 1 | DMA acknowledge of the target transmit queue | CLK-CORE | pulse, 1 cycle | 0 | Synchronous to i_clk_core | `PARA_EN_TGT`; else 0 |
| o_dma_tgt_rx_req | Output | 1 | DMA request of the target receive queue | CLK-CORE | level | 0 | Held until the acknowledge is sampled | `PARA_EN_TGT`; else 0 |
| i_dma_tgt_rx_ack | Input | 1 | DMA acknowledge of the target receive queue | CLK-CORE | pulse, 1 cycle | 0 | Synchronous to i_clk_core | `PARA_EN_TGT`; else 0 |
| o_ctrl_rst_per_req | Output | 1 | Target reset: reset of the I3C peripheral requested by the bus | CLK-CORE | level | 0 | Held until software clears it | `PARA_EN_TGT`; else 0 |
| o_ctrl_rst_chip_req | Output | 1 | Target reset: whole-chip reset requested by the bus | CLK-CORE | level | 0 | Held until reset | `PARA_EN_TGT`; else 0 |
| o_sfty_alarm | Output | 2 | Two-rail alarm: 2'b01 no error, 2'b10 error. Equal rails are an error too | CLK-CORE | level | 2'b01 | Held until software clears the cause or reset | `PARA_ASIL_TARGET` > 0; else 2'b01 |
| i_pad_scl | Input | 1 | SCL from the pad receiver, after the analog filter. Clock of CLK-SCL | Asynchronous | level, both edges used as clock in the target | 1 (bus idle) | No setup or hold to i_clk_core | All |
| o_pad_scl | Output | 1 | SCL output value | CLK-CORE | level | 0 | Section 6.5 | All |
| o_pad_scl_oe | Output | 1 | SCL output driver enable | CLK-CORE | level | 0 | Section 6.5 | All |
| o_pad_scl_pu_en | Output | 1 | SCL open-drain class pull-up enable | CLK-CORE | level | 0 | Section 6.5 | All |
| o_pad_scl_hk_en | Output | 1 | SCL High-Keeper enable | CLK-CORE | level | 0 | Section 6.5 | All |
| i_pad_sda | Input | 1 | SDA from the pad receiver, after the analog filter. Clock of CLK-SDA | Asynchronous | level, both edges used as clock in the target | 1 (bus idle) | No setup or hold to i_clk_core | All |
| o_pad_sda | Output | 1 | SDA output value | CLK-CORE or CLK-SCL | level | 0 | Section 6.5 | All |
| o_pad_sda_oe | Output | 1 | SDA output driver enable | CLK-CORE or CLK-SCL | level | 0 | Section 6.5 | All |
| o_pad_sda_pu_en | Output | 1 | SDA open-drain class pull-up enable | CLK-CORE | level | 0 | Section 6.5 | All |
| o_pad_sda_hk_en | Output | 1 | SDA High-Keeper enable | CLK-CORE | level | 0 | Section 6.5 | All |
| o_pad_drv_sel | Output | 2 | Drive strength and slew select for both pads | CLK-CORE | static while the bus is busy | 0x0 | Section 6.5 | All |
| o_pad_flt_dis | Output | 1 | 1 = bypass the 50 ns spike filter of both pads | CLK-CORE or CLK-SCL | level | 0 | Rises in the SCL high time of the first acknowledged 7'h7E header, or while the bus is disabled (DEC-036). A device that was the controller of an I3C bus keeps the bypass after a handoff (DEC-020) | All |
| i_dft_scan_mode | Input | 1 | 1 = all flops use the scan clock | Asynchronous | static | 0 | Constant in functional mode | All |
| i_dft_scan_en | Input | 1 | Scan shift enable | Scan clock | level | 0 | Constant 0 in functional mode | All |
| i_dft_scan_clk | Input | 1 | Scan clock that replaces the SCL and SDA pin clocks | Scan clock | level, used as clock in scan mode | 0 | Used only when i_dft_scan_mode = 1 | All |
| i_dft_scan_rst_n | Input | 1 | Scan reset, active low | Asynchronous | level, used as reset in scan mode | 1 | Used only when i_dft_scan_mode = 1 | All |

### 6.3 Protocol behavior

| Case | Legal behavior | Illegal / unsupported case | IP response | Requirement IDs |
|---|---|---|---|---|
| APB register access | Aligned 32-bit access | Partial strobe or misaligned address | Behaviour of the register generator, section 11.4 | REQ-CLK-001 |
| APB transfer with a wrong code | Code as in section 18.3 | Wrong code of address, control or write data | The transfer completes as usual; status bit and alarm. Software repeats the write | REQ-SAFE-002 |
| I2C bit on a pure I2C bus | SCL and SDA open drain | A device holds SCL low for longer than the stretch limit | Transfer ends with an error response, both lines released | REQ-FUNC-003 |
| I2C arbitration | Compare SDA with the sent bit while SCL is high | SDA is 0 when 1 was sent | Release SDA in the same bit, report arbitration loss | REQ-FUNC-003 |
| I3C header after START | Open drain, any target may pull SDA low | A target wins the header | Serve the request first, then repeat the command | REQ-FUNC-002 |
| I3C private transfer to a target that stretches SCL | Not allowed on an I3C bus | SCL stays low | SCL is driven push-pull, so the IP does not wait | REQ-IF-005 |
| Target addressed with no data ready | Not acknowledge | None | The controller repeats later | REQ-FUNC-004 |

### 6.4 Interrupts and events

| Signal/event | Polarity | Assert condition | Clear/deassert condition | Mask/priority | Crossing | Reset state |
|---|---|---|---|---|---|---|
| `o_int_hci` | High | An enabled HCI status bit is 1 | All enabled causes cleared | One enable per cause | None; the receiver synchronizes it | 0 |
| `o_int_tgt` | High | An enabled target status bit is 1 | All enabled causes cleared | One enable per cause | None; the receiver synchronizes it | 0 |
| `o_dma_*_req` | High | Queue passes the DMA threshold | One cycle after the acknowledge | None | None | 0 |

### 6.5 Pad control for I2C and I3C

This section is the contract between the IP and the pad cells. In the tables, oe is the output enable, out is the output value, PU is the open-drain pull-up enable and HK is the High-Keeper enable. PU and HK give the three pull-up states of REF-003 section 4.3.3.1.

| PU | HK | State of the line pull-up |
|---:|---:|---|
| 0 | 0 | None |
| 0 | 1 | High-Keeper |
| 1 | 0 or 1 | Open-drain class pull-up |

#### 6.5.1 Drive select

| `o_pad_drv_sel` | Used for | Required pad behaviour |
|---|---|---|
| 0x0 | Pure I2C bus, Sm or Fm | Sink 3 mA at 0.4 V and 6 mA at 0.6 V; fall time controlled as in REF-004 table 10 |
| 0x1 | Pure I2C bus, Fm+ | Sink 20 mA at 0.4 V; fall time at most 120 ns |
| 0x2 | Any bus with an I3C device | Push-pull into 50 pF; VOL and VOH limits of REF-003 table 46; open-drain fall time at most 12 ns |
| 0x3 | Reserved | The IP never drives this value |

The value follows the bus type, not the single message. I2C messages on an I3C bus therefore keep the I3C drive. This avoids a change of drive inside a frame (INV-006).

#### 6.5.2 Pure I2C bus

| Phase | SCL out / oe | SDA out / oe | PU | HK | Note |
|---|---|---|---|---|---|
| Idle, or the line is sent as 1 | 0 / 0 | 0 / 0 | Software setting | 0 | The bus resistor pulls the line high |
| The line is sent as 0 | 0 / 1 | 0 / 1 | Software setting | 0 | Pull-down only |
| Stretching by a target | 0 / 0 | Held | Software setting | 0 | The high-time counter starts only when SCL is seen high |
| Another controller pulls SCL low | 0 / 1 | Held | Software setting | 0 | The high time ends early, and the low time restarts (SCL synchronization) |
| Arbitration lost | 0 / 0 | 0 / 0 | Software setting | 0 | Both lines are released |

#### 6.5.3 I3C bus, this IP is the active controller

SCL has out / oe = value / 1 in every phase of this table and never uses a pull-up (REQ-IF-005).

| Phase | SDA out / oe | PU | HK | What changes, and when |
|---|---|---|---|---|
| Bus free, available or idle | any / 0 | 1 | 1 | The value has no effect while the enable is 0; it is loaded one core cycle before the enable. A target may pull SDA low to ask for a START. PU can be turned off by software to save power |
| START | 0 / 1 | 1 | 1 | SDA falls first; SCL falls at least 38.4 ns later |
| Header bit after START, value 0 | 0 / 1 | 1 | 1 | Open drain, SCL low for at least 200 ns |
| Header bit after START, value 1 | 1 / 0 | 1 | 1 | SDA is sampled after SCL rises. A 0 means a target won |
| First header after the bus enable | As the two rows above | 1 | 1 | Same drive, but SCL uses Fm or Fm+ times (REQ-FUNC-010) |
| Header bit after repeated START | value / 1 | 0 | 1 | Push-pull |
| Acknowledge from the target | 1 / 0 | 1 | 1 | Open drain |
| Takeover after acknowledge, write | 0 / 1 | 0 | 1 | Starts after SCL rises and a 0 is sampled. Overlaps the low level of the target |
| Write data and parity bit | value / 1 | 0 | 1 | Push-pull, changes only after SCL falls |
| Read data from the target | x / 0 | 0 | 1 | The target drives |
| End-of-data bit = 0 | 0 / 1 after SCL rises | 0 | 1 | The controller takes over the low level |
| End-of-data bit = 1, continue | x / 0 | 0 | 1 | The keeper holds SDA high during SCL high |
| End-of-data bit = 1, abort | 0 / 1 while SCL is high | 0 | 1 | Forms a repeated START. SCL high is extended first |
| Acknowledge of an IBI by this IP | 0 / 1 | 1 | 1 | Held until SCL falls. The falling edge that ends the bit releases SDA and switches the pull-up off, without the hold time, because the target drives the next bit from the same edge (REQ-IF-003) |
| Mandatory data byte of the IBI | x / 0 | 0 | 1 | The target drives push-pull |
| STOP | 0 / 1, then 1 / 1, then 1 / 0 | 1 | 1 | SDA rises while SCL is high, then only the pull-up holds it |

#### 6.5.4 I3C bus, this IP is a target

SCL has oe = 0, PU = 0 and HK = 0 (INV-003). SDA has PU = 0 and HK = 0, because the active controller supplies the pull-ups.

| Phase | SDA out / oe | Launch edge |
|---|---|---|
| Not addressed, or the controller drives | x / 0 | None |
| Start request for IBI, Hot-Join or role request | 0 / 1 | CLK-CORE, after the bus available or idle time |
| Arbitrated address bit 0 / bit 1 | 0 / 1 or x / 0 | SCL falling |
| Acknowledge | 0 / 1 | SCL falling; released on SCL rising (REF-003 PDF p66) |
| First data bit after an IBI acknowledge | 0 / 1 after SCL rises, then data | SCL rising to overlap, SCL falling for data |
| Read data | value / 1 | SCL falling; both edges in HDR |
| End-of-data bit | value / 1 | SCL falling; released on SCL rising (REF-003 PDF p70). The value stays 1 after the release |
| First 0 after an end-of-data bit of 1 | 1 to 0, then 0 / 1 | SCL falling for both; the enable waits for the value (PAD-10) |
| I2C static address mode | 0 / 1 or 0 / 0 | SCL falling, open drain only |

#### 6.5.5 Rules that prevent contention and glitches

| Rule | Rule text | Reason |
|---|---|---|
| PAD-01 | In the core domain, out changes at least one clock before oe rises and at least one clock after oe falls. | The driver never turns on with an old value (REQ-IF-004). |
| PAD-02 | In the SCL domain, a value of 1 at the end of a transmission stays until after the enable has fallen and returns to 0 at the next edge at which the target does not drive. oe rises on an SCL falling edge. If the value changes from 1 to 0 on that same edge, PAD-10 holds the enable back. | The value is settled before the enable (REQ-IF-004). |
| PAD-10 | After an end-of-data bit of 1 the target may have to drive a 0 from the next SCL falling edge on. The enable then passes a gate that opens only when the value at the pad multiplexer output is 0. A mark turns the gate off when the transmission starts with a 1. The mark is a pair of flops, one per SCL edge, joined by one XOR cell. It ends when SDA is released on an SCL rising edge, so the gate is closed before the next SCL falling edge, also when the 1 was driven for only one half period (HDR-BT). | The value and the enable never change at the pad in the wrong order at a falling edge, whatever the cell delays are. At a rising edge the wait flag falls while the value may rise. The flag must reach the gate first: its path has no cell, the path of the value has four, and EXC-008 checks it (DEC-028). |
| PAD-03 | A signal that must change on both SCL edges uses two flops, one per edge, joined by one library XOR cell. | Only one input changes per edge, so the output has no glitch (REQ-IF-002). |
| PAD-04 | The start request of a target is a pair of toggles. The core sets it, and the first SCL falling edge clears it, joined by one XOR cell. | The request ends exactly when the SCL domain takes over, without waiting for a synchronizer. |
| PAD-05 | When a phase changes from open drain to push-pull, oe rises before PU falls. In the other direction PU rises before oe falls. | The line is never floating. |
| PAD-06 | The role multiplexer is a library cell whose select changes only while both engines have oe = 0. | No role change can create a pulse. |
| PAD-07 | Takeover after an acknowledge completes within 30 ns after the target releases SDA. | With the example 2833 ohm pull-up and 50 pF (REF-003 PDF p187) SDA needs about 50 ns to rise to 0.3 VDD, so it stays a valid 0. |
| PAD-08 | SDA push-pull data changes at least tCF + 3 ns after SCL falls (REF-003 table 50). | Hold time at every receiver. |
| PAD-09 | On a mixed bus the SCL high time is programmed so that a receiver sees 32 ns to 45 ns. | Legacy I2C devices with a 50 ns filter do not see the I3C clock. |

PAD-07 estimate: the line follows $V(t)=V_{DD}(1-e^{-t/RC})$ with $RC = 2833 \times 50\,\mathrm{pF} \approx 142\,\mathrm{ns}$, so $t(0.3V_{DD}) \approx 0.357 \times 142 \approx 50\,\mathrm{ns}$.

#### 6.5.6 Role handoff on the pads

| Step | Old controller | New controller |
|---|---|---|
| 1. STOP is formed | SCL 1 / oe 1; SDA driven high, then only PU | SCL and SDA released |
| 2. New controller sees SDA high | No change | Drives SCL 1 / oe 1 and enables SDA PU; both drive SCL to the same level |
| 3. Overlap time ends (at least 200 ns) | Releases SCL and turns off PU. HK stays on, so SCL does not float if the new controller is silent | Holds SCL high |
| 4. Lock time ends (at least 1 us) | Watches for a START; then turns off HK and becomes a target | May pull SDA low |

If no START follows within the handoff time (100 us or longer), the old controller tests the bus (REF-003 section 4.3.8.2.4). It first pulls only SDA low and leaves SCL to the keeper, because a slow new controller may still answer by driving SCL low. Only when SCL stays high for a second test time does it drive SCL again.

#### 6.5.7 Spike filter

The filter is on after reset. On a pure I2C bus it stays on. As an I3C controller the IP bypasses it before the first START, while the bus is disabled. The first header of the controller uses Fm or Fm+ timing, because a target with its filter on does not see a 40 ns SCL pulse (REQ-FUNC-010). As a target the IP bypasses its filter in the acknowledge bit of the first 7'h7E header (DEC-036). The bypass flop uses the filtered SCL rising edge of this bit. At that time the unfiltered SCL has been high for about 50 ns, and it stays high because this header uses Fm or Fm+ times. SDA is low on both sides of the filter, because the target holds the acknowledge. The filter outputs therefore do not move at the switch. The falling edge that ends the bit reaches the target without the filter delay, so the bus may use 40 ns pulses directly after it. The falling edge before the acknowledge still passes the filter. The output delay of this first acknowledge therefore includes the filter delay of 50 ns: about 54 ns from the SCL edge at the pin to SDA. The limit of 12 ns holds from the bits after this acknowledge on (DEC-039).

A target that was switched off starts again with its filter on. The filter comes on in the moment of the switch-on, when both lines have been high for the bus available time, so the switch makes no pulse. The first header after the switch-on therefore needs Fm or Fm+ timing again (DEC-052).

#### 6.5.8 Requirements on the pad cell

| ID | Requirement on the integrator |
|---|---|
| PADREQ-01 | The pad provides the separate controls of section 6.2. A control that the pad lacks is left open and recorded in the integration notes. |
| PADREQ-02 | If the pad has no internal pull-up or keeper, the integrator adds external parts. An external keeper alone cannot replace the switched open-drain pull-up. |
| PADREQ-03 | The receiver has hysteresis of at least 0.1 VDD, because SCL and SDA are used as clocks. |
| PADREQ-04 | The pad stays high impedance without core power if the bus stays powered. |
| PADREQ-05 | The pad output delay from oe or out to 50 pF is at most 5.0 ns with `o_pad_drv_sel` = 0x2 (budget of DP-005). |
| PADREQ-06 | The filter bypass switch does not create a pulse when both of its inputs have the same level. |

## 7. Clock, reset, and power

### 7.1 Clock domains

| Domain | Clock port | Edge | Frequency range | Source | Relationship to other clocks | Gating policy |
|---|---|---|---|---|---|---|
| CLK-CORE | `i_clk_core` | Rising | 200 to 600 MHz for 12.5 MHz I3C; 50 to 600 MHz for I2C only (ASM-002) | SoC | Asynchronous to all | Clock enables; must run for the controller, IBI, Hot-Join and timers |
| CLK-APB | `i_clk_apb` | Rising | Up to 600 MHz | SoC | Asynchronous to all | SoC decision |
| CLK-SCL | `i_pad_scl` | Both | 10 kHz to 12.9 MHz; stops between frames | Bus | Asynchronous to all | Data gating when the target is disabled |
| CLK-SDA | `i_pad_sda` | Both | Irregular edges, at most 12.9 MHz | Bus | Asynchronous to CLK-CORE; ordered with CLK-SCL by the protocol | Used only by the bus event detector |

At 600 MHz, 48 core cycles give an SCL period of 80 ns, which is exactly 12.5 MHz.

### 7.2 CDC and RDC

| Crossing ID | From → to | Signals | Structure | Reset handling | Constraints / verification |
|---|---|---|---|---|---|
| CDC-001 | CLK-APB → CLK-CORE and back | Register access | Request and acknowledge of the generated register block | Both resets asserted together | CDC analysis |
| CDC-002 | Pins → CLK-CORE | SCL, SDA | Two-flop synchronizer per pin, then edge detect | Preset to 1 | Sample point includes the 2 to 3 cycle delay |
| CDC-003 | CLK-SCL → CLK-CORE | Received bytes with status | Asynchronous FIFO in m_i3c_tgt_cdc, Gray-coded pointers, written on the SCL edge of the ninth bit | Pointers reset together | Works after SCL stops |
| CDC-004 | CLK-CORE → CLK-SCL | Transmit bytes | Asynchronous FIFO, storage in m_i3c_tgt_core, read in the SCL domain by m_i3c_tgt_cdc | Pointers reset together | The write pointer needs two SCL edges; the address header gives nine |
| CDC-005 | CLK-SCL, CLK-SDA → CLK-CORE | START, STOP, exit, reset pattern, CCC events | Toggle flop, two-flop synchronizer, edge detect | Toggle and synchronizer reset together | Events are at least 3 core cycles apart; checked at 200 MHz |
| CDC-006 | CLK-CORE → CLK-SCL | Target settings: static address, characteristics, enables | Quasi-static; change only when the target is disabled | Reset values disable the target | Assertion that values are stable while enabled |
| CDC-007 | CLK-SDA → CLK-SCL | START and STOP toggles | Direct sampling on the next SCL falling edge | Same reset | Protocol gives at least 19.2 ns from START to SCL falling |
| CDC-008 | CLK-SCL → CLK-SDA | SCL level and SCL toggle | Direct sampling at the SDA edge | Same reset | SDA moves at least 3 ns after an SCL edge, so the SCL level and the copies reach the detector within 3 ns (EXC-005); clock skew inside the detector below 1 ns |
| CDC-009 | CLK-CORE and CLK-SCL → SDA pad | Start request toggle pair | One library XOR cell | Both toggles reset to 0 | PAD-04 |
| CDC-010 | Pins and pad controls → CLK-CORE | SCL, SDA, target SDA enable for the checker; SCL, SDA and the four pad controls for the pad monitor | One library synchronizer for each bit, separate from those of CDC-002 | Reset to the idle level | The bits are never used as one bus. The checks tolerate the skew: see M15 and M16 |
| CDC-011 | CLK-APB → CLK-CORE | Request toggle of the access replay with address, control and write data; error of the APB code | Toggle or 4-phase level with library synchronizers. The data is stable while the request is open | Both resets asserted together | The data is used only after the request has passed two flops |
| CDC-012 | CLK-CORE → CLK-APB | Code of the read data | Data held in CLK-CORE, taken after a toggle has passed two flops | As CDC-011 | The code arrives at least one APB cycle before PREADY |

**Bus event detection without latches.** On each SDA falling edge, a flop toggles if SCL is high: this is START or repeated START. On each SDA rising edge, another flop toggles if SCL is high: this is STOP. For the HDR exit and target reset patterns, SDA edges are counted while SCL stays low. The SCL domain toggles a flop on each SCL rising edge. The SDA domain compares it with its last copy, and a difference restarts the count at 1. The counter thus needs no reset driven by a data pin and no latch. In HDR modes, START detection is ignored, because data may change while SCL is high.

### 7.3 Reset domains and sequencing

| Reset ID | Port | Polarity / assertion | Sync or async | Scope | Deassertion | Reset value |
|---|---|---|---|---|---|---|
| RST-CORE | `i_rst_n_core` | Active low | Asynchronous assertion, synchronous release | CLK-CORE, CLK-SCL and CLK-SDA flops | Synchronized to `i_clk_core` | Pads released, target disabled |
| RST-APB | `i_rst_n_apb` | Active low | Asynchronous assertion, synchronous release | APB side of the register block | Synchronized to `i_clk_apb` | Generator value |
| RST-SOFT | Software reset field | Active high pulse | Synchronous | Controller queues and state machines | Self clearing | As RST-CORE, except settings listed in section 11 |
| RST-COPY | Internal, from `i_rst_n_core` | Active low | Asynchronous assertion, synchronous release | Lockstep copy | 2 `i_clk_core` cycles after RST-CORE | As RST-CORE |

The SCL and SDA domains cannot synchronize the release of reset, because their clocks are stopped on an idle bus. Every flop in these domains therefore keeps its reset value while the target enable is 0. Software sets the enable at least 4 core cycles after reset release, so a pin edge near the release does not change any state. After enabling, the target ignores the bus until it has seen a STOP or the bus idle time.

Assertion of RST-CORE clears both output enables without a clock (REQ-RESET-001). A reset during a transfer can leave another device in the middle of a byte; the controller then uses the recovery sequence of section 12.

### 7.4 Power intent (if applicable)

The IP has one power domain and no retention, so it needs no isolation or power-state control and no UPF file is delivered. PADREQ-04 covers an unpowered IP on a powered bus. The core clock can be stopped while the target only receives, but IBI, Hot-Join and interrupts need it.

## 8. Parameters and elaboration configurations

The integrator can set 19 parameters at build time: 9 select the version and the features, 1 selects the safety mechanisms, and 9 set the sizes and the storage type.

**Version and feature parameters (9)**

| Parameter | Purpose | Default | Legal values / range | Unit | Dependencies / invalid combinations | Effect |
|---|---|---|---|---|---|---|
| PARA_MAX_VER | Highest I3C Basic version | 2 | 0 = v1.0, 1 = v1.1.1, 2 = v1.2 | none | 0 needs HDR and groups off | Selects the CCC set and limits |
| PARA_EN_CTRL | Controller role | 1 | 0, 1 | none | At least one role | Command, bit and HDR engines |
| PARA_EN_TGT | Target role | 1 | 0, 1 | none | At least one role | Target engines and detector |
| PARA_EN_HANDOFF | Controller role handoff | 1 | 0, 1 | none | Needs both roles | Handoff states |
| PARA_EN_HOT_JOIN | Hot-Join request as target | 1 | 0, 1 | none | Used only with the target role | Idle timer and request |
| PARA_EN_HDR_DDR | HDR-DDR in every enabled role | 1 | 0, 1 | none | `PARA_MAX_VER` at least 1 | Framing and CRC-5 |
| PARA_EN_HDR_BT | HDR-BT in every enabled role | 1 | 0, 1 | none | `PARA_MAX_VER` at least 1 | Framing, CRC-16 and CRC-32 |
| PARA_GRP_NUM | Group addresses per target | 2 | 0 to 4 | address | 0 when `PARA_MAX_VER` = 0 | Address comparators |
| PARA_VTGT_NUM | Target addresses (virtual targets) | 2 | 1 to 4 | address | None | Address and identity registers |

**Safety parameter (1)**

| Parameter | Purpose | Default | Legal values / range | Unit | Dependencies / invalid combinations | Effect |
|---|---|---|---|---|---|---|
| PARA_ASIL_TARGET | Set of safety mechanisms | 0 | 0 = none, 1 = set for ASIL B, 2 = set for ASIL D | none | None | Builds the mechanisms of section 18.2. Value 1 or 2 adds about one more copy of the register block, host and controller logic |

**Size and storage parameters (9)**

| Parameter | Purpose | Default | Legal values / range | Unit | Dependencies / invalid combinations | Effect |
|---|---|---|---|---|---|---|
| PARA_DEV_NUM | Entries of the device tables | 16 | 4, 8, 16, 32 | entry | None | Table size |
| PARA_CMD_DEPTH | Command queue entries | 16 | 4 to 128, power of two | entry | None | Queue size |
| PARA_RESP_DEPTH | Response queue entries | 16 | 4 to 128, power of two | entry | None | Queue size |
| PARA_IBI_DEPTH | IBI queue words | 16 | 4 to 128, power of two | 32-bit word | None | Queue size |
| PARA_TX_DEPTH | Controller transmit words | 64 | 8 to 256, power of two | 32-bit word | None | Queue size |
| PARA_RX_DEPTH | Controller receive words | 64 | 8 to 256, power of two | 32-bit word | None | Queue size |
| PARA_TGT_TX_DEPTH | Target transmit words | 64 | 8 to 256, power of two | 32-bit word | None | Queue size |
| PARA_TGT_RX_DEPTH | Target receive words | 64 | 8 to 256, power of two | 32-bit word | None | Queue size |
| PARA_MEM_TYPE | Storage of the four data queues (`PARA_TX_DEPTH`, `PARA_RX_DEPTH`, `PARA_TGT_TX_DEPTH`, `PARA_TGT_RX_DEPTH`) | 0 | 0 = flop array, 1 = SRAM macro | none | 1 needs a macro wrapper | Read latency is the same in both cases |

All parameters are `parameter logic [31:0]` with the three comment lines of REF-008. The ports do not depend on parameters. The defaults of the queues and the device table come from the user answer of 2026-12-23; the other defaults enable every feature.

**No parameter for I2C.** The controller role always contains the I2C functions, and the target role always contains the I2C static address. Software selects the items below at run time.

| Run-time selection | Register or command field | Limit set by a parameter |
|---|---|---|
| I2C or I3C bus | `i3c_config.bus_type` | None |
| I3C Basic version | `i3c_config.ver_sel` | Not above `PARA_MAX_VER` |
| Speed of a transfer | Mode field of the command | HDR modes need `PARA_EN_HDR_DDR` or `PARA_EN_HDR_BT` |
| Bus timing | `i3c_tm_*` registers | None |
| Target functions | `i3c_t_ctrl.i2c_en`, `i3c_t_ctrl.hj_en`, `i3c_t_ctrl.ddr_en`, `i3c_t_ctrl.bt_en` | The parameter of the same function |

**Reference configurations.** The verification plan of section 15 uses these six sets.

| Configuration | Parameter overrides | Features/interfaces | Expected hierarchy | Elaboration/lint/synthesis target |
|---|---|---|---|---|
| CFG-FULL | None | All | All modules of 14.2 | All |
| CFG-CTRL | `PARA_EN_TGT` = 0, `PARA_EN_HANDOFF` = 0, `PARA_EN_HDR_BT` = 0, `PARA_GRP_NUM` = 0 | Controller | No target modules | All |
| CFG-TGT | `PARA_EN_CTRL` = 0, `PARA_EN_HANDOFF` = 0, `PARA_EN_HDR_DDR` = 0, `PARA_EN_HDR_BT` = 0, `PARA_GRP_NUM` = 0, `PARA_VTGT_NUM` = 1 | Target | No controller modules | All |
| CFG-I2C | As CFG-CTRL, `PARA_EN_HDR_DDR` = 0 | Controller in I2C mode | No target or HDR modules | All |
| CFG-ASILB | `PARA_ASIL_TARGET` = 1 | All, FEAT-011 | All modules of 14.2; no lockstep of m_i3c_tgt_core | All |
| CFG-ASILD | `PARA_ASIL_TARGET` = 2 | All, FEAT-011 | All modules of 14.2 | All |

An illegal value stops elaboration with an error message (REQ-PARAM-001). The checks are elaboration system tasks outside the `VLSIT_SYNTHESIS` branch: simulation and lint run them, a synthesis run that defines `VLSIT_SYNTHESIS` does not. Lint the chosen parameter set before synthesis.

## 9. Data representation and arithmetic

All hardware values are unsigned 4-state logic vectors. Bit 0 is the least significant bit. No quantity in this IP is signed, and no operation divides.

**Order on the bus.** SDR, I2C and HDR-DDR send the most significant bit first. HDR-BT sends the least significant bit first (REF-003 section 6.4.3.3.3, PDF p328). In all queues the first byte on the bus is in bits [7:0] of a word, the next one in [15:8], and so on. A last word that is not full has its unused high bytes at 0 on receive; they are ignored on transmit.

| Quantity | Width | Encoding / range | Extension / truncation | Overflow / invalid behavior |
|---|---:|---|---|---|
| Data length of a transfer | 16 | 0 to 65535 bytes | None | HDR-DDR and HDR-BT need an even length; an odd length ends with error 0xA in the controller. In the target, software has to load an even `i3c_t_tx_msg.len` for a read in an HDR mode; the target does not check the length, and an odd one gives a wrong checksum |
| Remaining byte counter | 16 | Loaded with the length, counts down | None | Stops at 0 |
| SCL phase time | 12 | 1 to 4095 core cycles | The counter loads the value minus 1 | 0 acts as 1 |
| Long timer | 16 | Ticks of 1 us from `i3c_tm_tick` | None | 0 turns a limit off; the error is at most 1 us, always on the long side |
| Queue fill level | Queue address width + 1 | 0 to the queue depth | Zero-extended to the register field | A push when full or a pop when empty is blocked (INV-007) |
| Queue pointer | Queue address width | 0 to depth - 1 | The depth is a power of two, so the increment drops the carry and returns to 0 | None |
| Crossing FIFO pointer | Library value | Gray code | As in the library cell | None |
| SDR write parity | 1 | $T = \overline{D_7 \oplus D_6 \oplus \dots \oplus D_0}$ | None | A wrong value sets a parity error |
| Assigned address parity | 1 | Inverted XOR of the 7 address bits | None | The target does not acknowledge |
| HDR-DDR word | 20 | Preamble 2, payload 16, parity 2 | None | A wrong parity ends the message |
| HDR-DDR checksum | 5 | $x^5 + x^2 + 1$, start value 0x1F | None | Error 0x1 |
| HDR-BT checksum | 16 or 32 | $x^{16} + x^{15} + x^2 + 1$, or the CRC-32 polynomial 0x04C11DB7; start value all ones | None | Error 0x1 |
| HDR-BT control byte parity | 1 | Odd parity over bits [7:2] | None | Error 0x2 |
| Response error code | 4 | REF-005 section 8.5, 0x0 = no error | None | Codes 0xB to 0xF are not produced |

The HDR-DDR and HDR-BT checksums cover the bytes that were really sent, also when a transfer ends early. Padding bytes of a short last HDR-BT block are not covered.

Reserved encodings of register fields act as stated in the workbook. A reserved bit received in a common command code is ignored.


## 10. Detailed functional behavior

### 10.1 Modes and state transitions

<!-- FSM-DIAGRAM:cmd -->
![FSM state diagram: Command engine](figures/i3c_fsm_cmd.svg)

```json
{
  "page_name": "FSM_CMD",
  "out_name": "i3c_fsm_cmd.drawio",
  "function": "Command engine",
  "initial": "ENUM_ST_CMD_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_CMD_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_LOAD",
      "conditional_exit": false,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_WAIT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_RUN",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_SERVE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_RESP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_HALT",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_CMD_IDLE",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_WAIT",
      "dst": "ENUM_ST_CMD_WAIT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_RUN",
      "dst": "ENUM_ST_CMD_RUN",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_SERVE",
      "dst": "ENUM_ST_CMD_SERVE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_RESP",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_HALT",
      "dst": "ENUM_ST_CMD_HALT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_IDLE",
      "dst": "ENUM_ST_CMD_LOAD",
      "label": "command ready",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_IDLE",
      "dst": "ENUM_ST_CMD_SERVE",
      "label": "target request",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_LOAD",
      "dst": "ENUM_ST_CMD_WAIT",
      "label": "legal command",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_LOAD",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "not supported",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_WAIT",
      "dst": "ENUM_ST_CMD_RUN",
      "label": "data ready",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_WAIT",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "abort",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_RUN",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "transfer ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_RUN",
      "dst": "ENUM_ST_CMD_SERVE",
      "label": "header lost",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_SERVE",
      "dst": "ENUM_ST_CMD_WAIT",
      "label": "repeat command",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_SERVE",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "request served",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_RESP",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "no error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_RESP",
      "dst": "ENUM_ST_CMD_HALT",
      "label": "error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_HALT",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "resume",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "command ready",
      "expression": "w_cmd_run && !w_cmd_empty && w_role_active && !w_tgt_req"
    },
    {
      "label": "target request",
      "expression": "w_tgt_req && w_role_active"
    },
    {
      "label": "legal command",
      "expression": "w_cmd_legal"
    },
    {
      "label": "not supported",
      "expression": "!w_cmd_legal"
    },
    {
      "label": "data ready",
      "expression": "w_start_level_ok && !w_abort"
    },
    {
      "label": "abort",
      "expression": "w_abort"
    },
    {
      "label": "transfer ended",
      "expression": "w_seq_done && !w_hdr_lost"
    },
    {
      "label": "header lost",
      "expression": "w_seq_done && w_hdr_lost"
    },
    {
      "label": "repeat command",
      "expression": "w_srv_done && reg_cmd_hold"
    },
    {
      "label": "request served",
      "expression": "w_srv_done && !reg_cmd_hold"
    },
    {
      "label": "no error",
      "expression": "!w_resp_full && reg_resp_err == 4'h0"
    },
    {
      "label": "error",
      "expression": "!w_resp_full && reg_resp_err != 4'h0"
    },
    {
      "label": "resume",
      "expression": "w_resume"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_CMD_IDLE": [
        300,
        630
      ],
      "ENUM_ST_CMD_LOAD": [
        760,
        630
      ],
      "ENUM_ST_CMD_WAIT": [
        1220,
        630
      ],
      "ENUM_ST_CMD_RUN": [
        1864,
        300
      ],
      "ENUM_ST_CMD_SERVE": [
        852,
        300
      ],
      "ENUM_ST_CMD_RESP": [
        1266,
        993
      ],
      "ENUM_ST_CMD_HALT": [
        300,
        960
      ]
    }
  }
}
```

*Figure 10-1. FSM state diagram: Command engine. Source: `figures/i3c_fsm_cmd.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:cmd -->

<!-- FSM-DIAGRAM:seq -->
![FSM state diagram: Transfer sequencer](figures/i3c_fsm_seq.svg)

```json
{
  "page_name": "FSM_SEQ",
  "out_name": "i3c_fsm_seq.drawio",
  "function": "Transfer sequencer",
  "initial": "ENUM_ST_SEQ_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_SEQ_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_START",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_ADDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_ACK",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_DATA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_NINTH",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_DAA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_HDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_STOP",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_SEQ_IDLE",
      "dst": "ENUM_ST_SEQ_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_START",
      "dst": "ENUM_ST_SEQ_START",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_ADDR",
      "dst": "ENUM_ST_SEQ_ADDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_ACK",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_DATA",
      "dst": "ENUM_ST_SEQ_DATA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_NINTH",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_DAA",
      "dst": "ENUM_ST_SEQ_DAA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_HDR",
      "dst": "ENUM_ST_SEQ_HDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_STOP",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_IDLE",
      "dst": "ENUM_ST_SEQ_START",
      "label": "run",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_START",
      "dst": "ENUM_ST_SEQ_ADDR",
      "label": "START sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ADDR",
      "dst": "ENUM_ST_SEQ_ACK",
      "label": "address sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ADDR",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "arbitration lost",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_DATA",
      "label": "data phase",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_DAA",
      "label": "assign address",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_START",
      "label": "next header",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "refused or empty",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_DATA",
      "dst": "ENUM_ST_SEQ_NINTH",
      "label": "byte moved",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_DATA",
      "label": "more bytes",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_START",
      "label": "repeated START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_HDR",
      "label": "enter HDR",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "last byte",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_DAA",
      "dst": "ENUM_ST_SEQ_START",
      "label": "device done",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_HDR",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "HDR exit sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_STOP",
      "dst": "ENUM_ST_SEQ_IDLE",
      "label": "bus free",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "run",
      "expression": "w_seq_start"
    },
    {
      "label": "START sent",
      "expression": "w_bit_done"
    },
    {
      "label": "address sent",
      "expression": "w_byte_done && !w_arb_lost"
    },
    {
      "label": "arbitration lost",
      "expression": "w_arb_lost"
    },
    {
      "label": "data phase",
      "expression": "w_bit_done && w_ack && w_has_data"
    },
    {
      "label": "assign address",
      "expression": "w_bit_done && w_ack && w_is_daa"
    },
    {
      "label": "next header",
      "expression": "w_bit_done && w_ack && w_next_hdr"
    },
    {
      "label": "refused or empty",
      "expression": "w_bit_done && (!w_ack || w_no_data)"
    },
    {
      "label": "byte moved",
      "expression": "w_byte_done"
    },
    {
      "label": "more bytes",
      "expression": "w_bit_done && !w_last_byte"
    },
    {
      "label": "repeated START",
      "expression": "w_bit_done && w_last_byte && w_next_hdr"
    },
    {
      "label": "enter HDR",
      "expression": "w_bit_done && w_last_byte && w_is_enthdr"
    },
    {
      "label": "last byte",
      "expression": "w_bit_done && w_last_byte && !w_next_hdr && !w_is_enthdr, or stall limit"
    },
    {
      "label": "device done",
      "expression": "w_daa_done"
    },
    {
      "label": "HDR exit sent",
      "expression": "w_hdr_done"
    },
    {
      "label": "bus free",
      "expression": "w_bus_free"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_SEQ_IDLE": [
        300,
        1125
      ],
      "ENUM_ST_SEQ_START": [
        760,
        300
      ],
      "ENUM_ST_SEQ_NINTH": [
        2554,
        300
      ],
      "ENUM_ST_SEQ_DAA": [
        1358,
        498
      ],
      "ENUM_ST_SEQ_ADDR": [
        714,
        762
      ],
      "ENUM_ST_SEQ_ACK": [
        1174,
        762
      ],
      "ENUM_ST_SEQ_DATA": [
        1864,
        646
      ],
      "ENUM_ST_SEQ_STOP": [
        2094,
        1323
      ],
      "ENUM_ST_SEQ_HDR": [
        2692,
        993
      ]
    }
  }
}
```

*Figure 10-2. FSM state diagram: Transfer sequencer. Source: `figures/i3c_fsm_seq.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:seq -->

<!-- FSM-DIAGRAM:bit -->
![FSM state diagram: Bit engine](figures/i3c_fsm_bit.svg)

```json
{
  "page_name": "FSM_BIT",
  "out_name": "i3c_fsm_bit.drawio",
  "function": "Bit engine",
  "initial": "ENUM_ST_BIT_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_BIT_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_START",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_LOW",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_HIGH",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_PATT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_STOP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_FREE",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_BIT_IDLE",
      "dst": "ENUM_ST_BIT_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_START",
      "dst": "ENUM_ST_BIT_START",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_LOW",
      "dst": "ENUM_ST_BIT_LOW",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_HIGH",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_PATT",
      "dst": "ENUM_ST_BIT_PATT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_STOP",
      "dst": "ENUM_ST_BIT_STOP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_FREE",
      "dst": "ENUM_ST_BIT_FREE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_IDLE",
      "dst": "ENUM_ST_BIT_START",
      "label": "START request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_START",
      "dst": "ENUM_ST_BIT_LOW",
      "label": "hold time over",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_START",
      "dst": "ENUM_ST_BIT_STOP",
      "label": "STOP after reset pattern",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_LOW",
      "dst": "ENUM_ST_BIT_HIGH",
      "label": "low time over",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_LOW",
      "dst": "ENUM_ST_BIT_PATT",
      "label": "pattern request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_PATT",
      "dst": "ENUM_ST_BIT_HIGH",
      "label": "pattern sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_LOW",
      "label": "next bit",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_START",
      "label": "repeated START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_STOP",
      "label": "STOP request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_FREE",
      "label": "arbitration lost",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_STOP",
      "dst": "ENUM_ST_BIT_FREE",
      "label": "STOP sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_FREE",
      "dst": "ENUM_ST_BIT_IDLE",
      "label": "free time over",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "START request",
      "expression": "w_req_start && w_bus_free"
    },
    {
      "label": "hold time over",
      "expression": "w_tmr_zero && !reg_patt_rst"
    },
    {
      "label": "STOP after reset pattern",
      "expression": "reg_patt_rst && w_req_stop"
    },
    {
      "label": "low time over",
      "expression": "w_tmr_zero && !w_stall && !w_req_patt"
    },
    {
      "label": "pattern request",
      "expression": "w_req_patt"
    },
    {
      "label": "pattern sent",
      "expression": "w_edge_last && w_tmr_zero"
    },
    {
      "label": "next bit",
      "expression": "w_tmr_zero && w_req_bit"
    },
    {
      "label": "repeated START",
      "expression": "w_tmr_zero && w_req_start"
    },
    {
      "label": "STOP request",
      "expression": "w_tmr_zero && w_req_stop"
    },
    {
      "label": "arbitration lost",
      "expression": "w_arb_lost"
    },
    {
      "label": "STOP sent",
      "expression": "w_tmr_zero"
    },
    {
      "label": "free time over",
      "expression": "w_tmr_zero && w_scl_high && w_sda_high"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_BIT_IDLE": [
        300,
        300
      ],
      "ENUM_ST_BIT_START": [
        760,
        300
      ],
      "ENUM_ST_BIT_LOW": [
        1312,
        300
      ],
      "ENUM_ST_BIT_HIGH": [
        1082,
        960
      ],
      "ENUM_ST_BIT_PATT": [
        1680,
        760
      ],
      "ENUM_ST_BIT_FREE": [
        300,
        960
      ],
      "ENUM_ST_BIT_STOP": [
        560,
        600
      ]
    }
  }
}
```

*Figure 10-3. FSM state diagram: Bit engine. Source: `figures/i3c_fsm_bit.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:bit -->

<!-- FSM-DIAGRAM:role -->
![FSM state diagram: Controller role](figures/i3c_fsm_role.svg)

```json
{
  "page_name": "FSM_ROLE",
  "out_name": "i3c_fsm_role.drawio",
  "function": "Controller role",
  "initial": "ENUM_ST_ROLE_OFF",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_ROLE_OFF",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_STBY",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_LOCK",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_ACTIVE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_OVLP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_WATCH",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_TEST",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_ROLE_OFF",
      "dst": "ENUM_ST_ROLE_OFF",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_STBY",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_LOCK",
      "dst": "ENUM_ST_ROLE_LOCK",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_ACTIVE",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_OVLP",
      "dst": "ENUM_ST_ROLE_OVLP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_WATCH",
      "dst": "ENUM_ST_ROLE_WATCH",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_TEST",
      "dst": "ENUM_ST_ROLE_TEST",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_OFF",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "start as active",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_OFF",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "start as standby",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_ACTIVE",
      "dst": "ENUM_ST_ROLE_OVLP",
      "label": "role given",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_OVLP",
      "dst": "ENUM_ST_ROLE_WATCH",
      "label": "overlap over",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_WATCH",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "START seen",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_WATCH",
      "dst": "ENUM_ST_ROLE_TEST",
      "label": "no START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_TEST",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "SCL low seen",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_TEST",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "new one silent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_STBY",
      "dst": "ENUM_ST_ROLE_LOCK",
      "label": "role accepted",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_LOCK",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "lock time over",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "start as active",
      "expression": "w_role_en && !w_start_stby"
    },
    {
      "label": "start as standby",
      "expression": "w_role_en && w_start_stby"
    },
    {
      "label": "role given",
      "expression": "w_handoff_ack && w_stop_sent"
    },
    {
      "label": "overlap over",
      "expression": "w_tmr_zero"
    },
    {
      "label": "START seen",
      "expression": "w_start_seen"
    },
    {
      "label": "no START",
      "expression": "w_tmr_zero && w_bus_free"
    },
    {
      "label": "SCL low seen",
      "expression": "w_scl_low"
    },
    {
      "label": "new one silent",
      "expression": "w_tmr_zero"
    },
    {
      "label": "role accepted",
      "expression": "w_accept_ok && w_stop_seen"
    },
    {
      "label": "lock time over",
      "expression": "w_tmr_zero"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_ROLE_OFF": [
        760,
        300
      ],
      "ENUM_ST_ROLE_STBY": [
        300,
        630
      ],
      "ENUM_ST_ROLE_LOCK": [
        760,
        630
      ],
      "ENUM_ST_ROLE_ACTIVE": [
        1220,
        630
      ],
      "ENUM_ST_ROLE_TEST": [
        760,
        960
      ],
      "ENUM_ST_ROLE_WATCH": [
        760,
        1290
      ],
      "ENUM_ST_ROLE_OVLP": [
        1220,
        1290
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_ROLE_OFF",
      "expression": "!w_role_en && !w_frame_busy",
      "note": "Software disable takes effect only between frames."
    }
  ]
}
```

*Figure 10-4. FSM state diagram: Controller role. Source: `figures/i3c_fsm_role.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:role -->

<!-- FSM-DIAGRAM:chdr -->
![FSM state diagram: Controller HDR engine](figures/i3c_fsm_chdr.svg)

```json
{
  "page_name": "FSM_CHDR",
  "out_name": "i3c_fsm_chdr.drawio",
  "function": "Controller HDR engine",
  "initial": "ENUM_ST_CHDR_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_CHDR_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_HEAD",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_TURN",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_DATA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_CRC",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_RSTRT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_EXIT",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_CHDR_IDLE",
      "dst": "ENUM_ST_CHDR_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_HEAD",
      "dst": "ENUM_ST_CHDR_HEAD",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_TURN",
      "dst": "ENUM_ST_CHDR_TURN",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_DATA",
      "dst": "ENUM_ST_CHDR_DATA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_CRC",
      "dst": "ENUM_ST_CHDR_CRC",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_RSTRT",
      "dst": "ENUM_ST_CHDR_RSTRT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_EXIT",
      "dst": "ENUM_ST_CHDR_EXIT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_IDLE",
      "dst": "ENUM_ST_CHDR_HEAD",
      "label": "HDR entered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_HEAD",
      "dst": "ENUM_ST_CHDR_TURN",
      "label": "header sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_TURN",
      "dst": "ENUM_ST_CHDR_DATA",
      "label": "accepted",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_TURN",
      "dst": "ENUM_ST_CHDR_EXIT",
      "label": "refused or empty",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_DATA",
      "dst": "ENUM_ST_CHDR_CRC",
      "label": "data ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_CRC",
      "dst": "ENUM_ST_CHDR_RSTRT",
      "label": "next transfer",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_CRC",
      "dst": "ENUM_ST_CHDR_EXIT",
      "label": "last transfer",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_RSTRT",
      "dst": "ENUM_ST_CHDR_HEAD",
      "label": "restart sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_EXIT",
      "dst": "ENUM_ST_CHDR_IDLE",
      "label": "exit sent",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "HDR entered",
      "expression": "w_hdr_start"
    },
    {
      "label": "header sent",
      "expression": "w_word_done"
    },
    {
      "label": "accepted",
      "expression": "w_bit_done && w_accept && w_has_data"
    },
    {
      "label": "refused or empty",
      "expression": "w_bit_done && (!w_accept || !w_has_data)"
    },
    {
      "label": "data ended",
      "expression": "w_word_done && (w_last_word || w_early_end || w_abort)"
    },
    {
      "label": "next transfer",
      "expression": "w_word_done && w_keep_hdr && !w_abort"
    },
    {
      "label": "last transfer",
      "expression": "w_word_done && (!w_keep_hdr || w_abort)"
    },
    {
      "label": "restart sent",
      "expression": "w_patt_done"
    },
    {
      "label": "exit sent",
      "expression": "w_patt_done"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_CHDR_IDLE": [
        300,
        630
      ],
      "ENUM_ST_CHDR_HEAD": [
        760,
        300
      ],
      "ENUM_ST_CHDR_TURN": [
        760,
        630
      ],
      "ENUM_ST_CHDR_DATA": [
        1220,
        630
      ],
      "ENUM_ST_CHDR_CRC": [
        1680,
        630
      ],
      "ENUM_ST_CHDR_RSTRT": [
        1404,
        300
      ],
      "ENUM_ST_CHDR_EXIT": [
        1128,
        960
      ]
    }
  }
}
```

*Figure 10-5. FSM state diagram: Controller HDR engine. Source: `figures/i3c_fsm_chdr.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:chdr -->

<!-- FSM-DIAGRAM:tsdr -->
![FSM state diagram: Target SDR engine](figures/i3c_fsm_tsdr.svg)

```json
{
  "page_name": "FSM_TSDR",
  "out_name": "i3c_fsm_tsdr.drawio",
  "function": "Target SDR engine",
  "initial": "ENUM_ST_TSDR_WAIT",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_TSDR_WAIT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_ADDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_ACK",
      "conditional_exit": false,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_WRITE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_READ",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_HDR",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_TSDR_WAIT",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_ADDR",
      "dst": "ENUM_ST_TSDR_ADDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_WRITE",
      "dst": "ENUM_ST_TSDR_WRITE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_READ",
      "dst": "ENUM_ST_TSDR_READ",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_HDR",
      "dst": "ENUM_ST_TSDR_HDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_WAIT",
      "dst": "ENUM_ST_TSDR_ADDR",
      "label": "START",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_ADDR",
      "dst": "ENUM_ST_TSDR_ACK",
      "label": "address match",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_ADDR",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "no match",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_ACK",
      "dst": "ENUM_ST_TSDR_WRITE",
      "label": "write",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_ACK",
      "dst": "ENUM_ST_TSDR_READ",
      "label": "read",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_WRITE",
      "dst": "ENUM_ST_TSDR_HDR",
      "label": "HDR entered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_WRITE",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "parity error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_READ",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "read ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_HDR",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "exit pattern",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "START",
      "expression": "w_start_seen"
    },
    {
      "label": "address match",
      "expression": "w_bit_last && w_addr_match && w_can_answer"
    },
    {
      "label": "no match",
      "expression": "w_bit_last && !(w_addr_match && w_can_answer)"
    },
    {
      "label": "write",
      "expression": "!reg_rnw"
    },
    {
      "label": "read",
      "expression": "reg_rnw"
    },
    {
      "label": "HDR entered",
      "expression": "w_byte_last && w_is_enthdr"
    },
    {
      "label": "parity error",
      "expression": "w_byte_last && w_par_err"
    },
    {
      "label": "read ended",
      "expression": "w_byte_last && (w_last_byte || w_ctrl_abort)"
    },
    {
      "label": "exit pattern",
      "expression": "w_exit_seen"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_TSDR_WAIT": [
        300,
        696
      ],
      "ENUM_ST_TSDR_ADDR": [
        622,
        300
      ],
      "ENUM_ST_TSDR_ACK": [
        1220,
        300
      ],
      "ENUM_ST_TSDR_READ": [
        944,
        696
      ],
      "ENUM_ST_TSDR_WRITE": [
        1358,
        1026
      ],
      "ENUM_ST_TSDR_HDR": [
        622,
        1158
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TSDR_ADDR",
      "expression": "w_start_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR",
      "note": "A START has priority over every other exit."
    },
    {
      "id": "G2",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TSDR_WAIT",
      "expression": "w_stop_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR",
      "note": "STOP and START are both seen on the next SCL falling edge; START wins."
    }
  ]
}
```

*Figure 10-6. FSM state diagram: Target SDR engine. Source: `figures/i3c_fsm_tsdr.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:tsdr -->

<!-- FSM-DIAGRAM:tccc -->
![FSM state diagram: Target CCC engine](figures/i3c_fsm_tccc.svg)

```json
{
  "page_name": "FSM_TCCC",
  "out_name": "i3c_fsm_tccc.drawio",
  "function": "Target CCC engine",
  "initial": "ENUM_ST_TCCC_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_TCCC_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_CODE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DEFB",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DATA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DIR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_REPLY",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DAA",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_TCCC_IDLE",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_CODE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DEFB",
      "dst": "ENUM_ST_TCCC_DEFB",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DATA",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DIR",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_REPLY",
      "dst": "ENUM_ST_TCCC_REPLY",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DAA",
      "dst": "ENUM_ST_TCCC_DAA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_IDLE",
      "dst": "ENUM_ST_TCCC_CODE",
      "label": "broadcast write",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DEFB",
      "label": "defining byte",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "broadcast data",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "direct code",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DAA",
      "label": "ENTDAA",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "no data",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DEFB",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "broadcast",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_DEFB",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "direct",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_DIR",
      "dst": "ENUM_ST_TCCC_REPLY",
      "label": "own read",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DIR",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "own write",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_REPLY",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "reply sent",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DATA",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "data ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_DAA",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "address taken",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "broadcast write",
      "expression": "w_hdr_7e && !reg_rnw"
    },
    {
      "label": "defining byte",
      "expression": "w_byte_last && w_need_defb"
    },
    {
      "label": "broadcast data",
      "expression": "w_byte_last && w_is_bcast && w_has_param && !w_need_defb"
    },
    {
      "label": "direct code",
      "expression": "w_byte_last && w_is_direct && !w_need_defb"
    },
    {
      "label": "ENTDAA",
      "expression": "w_byte_last && w_is_entdaa && !w_da_valid"
    },
    {
      "label": "no data",
      "expression": "w_byte_last && w_no_param"
    },
    {
      "label": "broadcast",
      "expression": "w_byte_last && w_is_bcast"
    },
    {
      "label": "direct",
      "expression": "w_byte_last && w_is_direct"
    },
    {
      "label": "own read",
      "expression": "w_own_addr && reg_rnw"
    },
    {
      "label": "own write",
      "expression": "w_own_addr && !reg_rnw"
    },
    {
      "label": "reply sent",
      "expression": "w_byte_last && w_last_byte"
    },
    {
      "label": "data ended",
      "expression": "w_frame_new"
    },
    {
      "label": "address taken",
      "expression": "w_byte_last && w_da_par_ok"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_TCCC_IDLE": [
        300,
        630
      ],
      "ENUM_ST_TCCC_CODE": [
        806,
        630
      ],
      "ENUM_ST_TCCC_DAA": [
        576,
        300
      ],
      "ENUM_ST_TCCC_DEFB": [
        1220,
        745
      ],
      "ENUM_ST_TCCC_DATA": [
        990,
        1125
      ],
      "ENUM_ST_TCCC_DIR": [
        1726,
        630
      ],
      "ENUM_ST_TCCC_REPLY": [
        1726,
        300
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TCCC_IDLE",
      "expression": "(w_stop_seen || w_hdr_7e_end) && !w_hdr_mode_on",
      "note": "A STOP, or a 7'h7E header after a direct command, ends the command."
    }
  ]
}
```

*Figure 10-7. FSM state diagram: Target CCC engine. Source: `figures/i3c_fsm_tccc.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:tccc -->

<!-- FSM-DIAGRAM:thdr -->
![FSM state diagram: Target HDR engine](figures/i3c_fsm_thdr.svg)

```json
{
  "page_name": "FSM_THDR",
  "out_name": "i3c_fsm_thdr.drawio",
  "function": "Target HDR engine",
  "initial": "ENUM_ST_THDR_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_THDR_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_HEAD",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_TURN",
      "conditional_exit": false,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_WRITE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_READ",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_CRC",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_SKIP",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_THDR_IDLE",
      "dst": "ENUM_ST_THDR_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_HEAD",
      "dst": "ENUM_ST_THDR_HEAD",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_WRITE",
      "dst": "ENUM_ST_THDR_WRITE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_READ",
      "dst": "ENUM_ST_THDR_READ",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_CRC",
      "dst": "ENUM_ST_THDR_CRC",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_SKIP",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_IDLE",
      "dst": "ENUM_ST_THDR_HEAD",
      "label": "HDR entered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_HEAD",
      "dst": "ENUM_ST_THDR_TURN",
      "label": "own header",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_HEAD",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "other or error",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_TURN",
      "dst": "ENUM_ST_THDR_WRITE",
      "label": "write",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_TURN",
      "dst": "ENUM_ST_THDR_READ",
      "label": "read",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_WRITE",
      "dst": "ENUM_ST_THDR_CRC",
      "label": "checksum next",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_WRITE",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "parity error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_READ",
      "dst": "ENUM_ST_THDR_CRC",
      "label": "last word",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_CRC",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "checksum done",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_SKIP",
      "dst": "ENUM_ST_THDR_HEAD",
      "label": "restart pattern",
      "route_type": "curved"
    }
  ],
  "condition_aliases": [
    {
      "label": "HDR entered",
      "expression": "w_hdr_mode_on"
    },
    {
      "label": "own header",
      "expression": "w_word_last && w_addr_match && !w_par_err && w_can_answer"
    },
    {
      "label": "other or error",
      "expression": "w_word_last && !(w_addr_match && !w_par_err && w_can_answer)"
    },
    {
      "label": "write",
      "expression": "!reg_rnw"
    },
    {
      "label": "read",
      "expression": "reg_rnw"
    },
    {
      "label": "checksum next",
      "expression": "w_word_last && w_crc_next"
    },
    {
      "label": "parity error",
      "expression": "w_word_last && w_par_err"
    },
    {
      "label": "last word",
      "expression": "w_word_last && (w_last_word || w_ctrl_abort)"
    },
    {
      "label": "checksum done",
      "expression": "w_word_last"
    },
    {
      "label": "restart pattern",
      "expression": "w_restart_seen"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_THDR_IDLE": [
        300,
        300
      ],
      "ENUM_ST_THDR_HEAD": [
        760,
        300
      ],
      "ENUM_ST_THDR_TURN": [
        1266,
        300
      ],
      "ENUM_ST_THDR_WRITE": [
        1266,
        630
      ],
      "ENUM_ST_THDR_READ": [
        1772,
        630
      ],
      "ENUM_ST_THDR_CRC": [
        1312,
        960
      ],
      "ENUM_ST_THDR_SKIP": [
        714,
        795
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_THDR_IDLE",
      "expression": "w_exit_seen",
      "note": "The exit pattern ends every state."
    }
  ]
}
```

*Figure 10-8. FSM state diagram: Target HDR engine. Source: `figures/i3c_fsm_thdr.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:thdr -->

<!-- FSM-DIAGRAM:req -->
![FSM state diagram: Target request logic](figures/i3c_fsm_req.svg)

```json
{
  "page_name": "FSM_REQ",
  "out_name": "i3c_fsm_req.drawio",
  "function": "Target request logic",
  "initial": "ENUM_ST_REQ_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_REQ_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_COND",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_PULL",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_SENT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_DONE",
      "conditional_exit": false,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_REQ_IDLE",
      "dst": "ENUM_ST_REQ_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_COND",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_PULL",
      "dst": "ENUM_ST_REQ_PULL",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_SENT",
      "dst": "ENUM_ST_REQ_SENT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_IDLE",
      "dst": "ENUM_ST_REQ_COND",
      "label": "request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_PULL",
      "label": "bus condition",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_SENT",
      "label": "header started",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_DONE",
      "label": "cancel or disabled",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_PULL",
      "dst": "ENUM_ST_REQ_SENT",
      "label": "SCL falling",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_SENT",
      "dst": "ENUM_ST_REQ_COND",
      "label": "arbitration lost",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_SENT",
      "dst": "ENUM_ST_REQ_DONE",
      "label": "answered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_DONE",
      "dst": "ENUM_ST_REQ_IDLE",
      "label": "stored",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "request",
      "expression": "w_req_start && w_req_allowed"
    },
    {
      "label": "bus condition",
      "expression": "w_cond_ok && w_scl_high && w_sda_high"
    },
    {
      "label": "header started",
      "expression": "w_start_seen"
    },
    {
      "label": "cancel or disabled",
      "expression": "w_req_cancel || !w_req_allowed"
    },
    {
      "label": "SCL falling",
      "expression": "w_scl_fall_seen"
    },
    {
      "label": "arbitration lost",
      "expression": "w_req_lost"
    },
    {
      "label": "answered",
      "expression": "w_req_ack || w_req_nack"
    },
    {
      "label": "stored",
      "expression": "1'b1"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_REQ_IDLE": [
        300,
        300
      ],
      "ENUM_ST_REQ_COND": [
        806,
        300
      ],
      "ENUM_ST_REQ_PULL": [
        1312,
        300
      ],
      "ENUM_ST_REQ_SENT": [
        1312,
        696
      ],
      "ENUM_ST_REQ_DONE": [
        530,
        696
      ]
    }
  }
}
```

*Figure 10-9. FSM state diagram: Target request logic. Source: `figures/i3c_fsm_req.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*
<!-- /FSM-DIAGRAM:req -->

The IP has nine state machines. Six run in CLK-CORE and three in CLK-SCL, which has edges only while the active controller toggles SCL. A state machine exists only when its role or feature is enabled by a parameter.

Rules for all of them:

- The state register is reset asynchronously by the reset of its domain and holds its state when no transition applies.
- An encoding that is not listed goes to the first state of the table at the next clock edge.
- Registered outputs change one clock after the state unless the table states otherwise.
- Conditions named "timer zero" use the registered zero flag of DP-001 and DP-002.


#### FSM Command engine

Purpose, owning block, clock and reset: Takes one HCI command, runs it on the bus and writes the response. Block m_i3c_ctrl_cmd, clock CLK-CORE, reset `i_rst_n_core`.

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_CMD_IDLE | Reset, response done or resume | Waits for a command or a target request | Holds while no exit is true | None |
| ENUM_ST_CMD_LOAD | Command in the queue | Reads the two command words and the device table entry | One clock | Pops the command queue |
| ENUM_ST_CMD_WAIT | Command is legal | Waits until the data queues reach the start levels | Holds while no exit is true | None |
| ENUM_ST_CMD_RUN | Start levels reached | The transfer engine runs the command | Holds while no exit is true | `w_seq_start`, then queue traffic |
| ENUM_ST_CMD_SERVE | A target won the header or pulled SDA low | Serves the IBI, Hot-Join or role request | Holds while no exit is true | Pushes the IBI queue |
| ENUM_ST_CMD_RESP | Transfer ended | Writes one response word when the queue has space | Holds while no exit is true | Pushes the response queue |
| ENUM_ST_CMD_HALT | The response has an error | Stops the command queue until software resumes | Holds while no exit is true | `i3c_hc_ctrl.resume` reads 1 |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_CMD_IDLE | ENUM_ST_CMD_LOAD | command ready | `w_cmd_run && !w_cmd_empty && w_role_active && !w_tgt_req`. Priority 2. |
| ENUM_ST_CMD_IDLE | ENUM_ST_CMD_SERVE | target request | `w_tgt_req && w_role_active`. Priority 1. |
| ENUM_ST_CMD_LOAD | ENUM_ST_CMD_WAIT | legal command | `w_cmd_legal` |
| ENUM_ST_CMD_LOAD | ENUM_ST_CMD_RESP | not supported | `!w_cmd_legal` |
| ENUM_ST_CMD_WAIT | ENUM_ST_CMD_RUN | data ready | `w_start_level_ok && !w_abort` |
| ENUM_ST_CMD_WAIT | ENUM_ST_CMD_RESP | abort | `w_abort`. Wins over data ready. |
| ENUM_ST_CMD_RUN | ENUM_ST_CMD_RESP | transfer ended | `w_seq_done && !w_hdr_lost` |
| ENUM_ST_CMD_RUN | ENUM_ST_CMD_SERVE | header lost | `w_seq_done && w_hdr_lost` |
| ENUM_ST_CMD_SERVE | ENUM_ST_CMD_WAIT | repeat command | `w_srv_done && reg_cmd_hold` |
| ENUM_ST_CMD_SERVE | ENUM_ST_CMD_IDLE | request served | `w_srv_done && !reg_cmd_hold` |
| ENUM_ST_CMD_RESP | ENUM_ST_CMD_IDLE | no error | `!w_resp_full && reg_resp_err == 4'h0` |
| ENUM_ST_CMD_RESP | ENUM_ST_CMD_HALT | error | `!w_resp_full && reg_resp_err != 4'h0` |
| ENUM_ST_CMD_HALT | ENUM_ST_CMD_IDLE | resume | `w_resume` |

Configuration: `PARA_EN_CTRL` = 1.

#### FSM Transfer sequencer

Purpose, owning block, clock and reset: Splits one transfer into START, bytes, ninth bits and STOP for the bit engine. Block m_i3c_ctrl_cmd, clock CLK-CORE, reset `i_rst_n_core`.

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_SEQ_IDLE | Reset or bus free | Waits for the command engine | Holds while no exit is true | None |
| ENUM_ST_SEQ_START | Transfer begins or repeated START needed | Requests START or repeated START | Holds while no exit is true | `w_bit_req` = START |
| ENUM_ST_SEQ_ADDR | START sent | Sends the address and the direction bit | Holds while no exit is true | `w_bit_req` = bit |
| ENUM_ST_SEQ_ACK | Eight address bits sent | Samples the acknowledge and takes SDA over for a write | Holds while no exit is true | Pull-up on |
| ENUM_ST_SEQ_DATA | More bytes to move | Moves eight data bits | Holds while no exit is true | Queue pop or push |
| ENUM_ST_SEQ_NINTH | Eight data bits moved | Moves the parity, end-of-data or I2C acknowledge bit; stalls SCL when a queue is not ready | Holds while no exit is true | Stall timer runs |
| ENUM_ST_SEQ_DAA | ENTDAA read header acknowledged | Reads 64 arbitrated bits, then sends the new address | Holds while no exit is true | Writes the result table |
| ENUM_ST_SEQ_HDR | HDR enter code sent | Waits for the HDR engine | Holds while no exit is true | `w_hdr_start` |
| ENUM_ST_SEQ_STOP | Transfer ends | Requests STOP | Holds while no exit is true | `w_bit_req` = STOP |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_SEQ_IDLE | ENUM_ST_SEQ_START | run | `w_seq_start` |
| ENUM_ST_SEQ_START | ENUM_ST_SEQ_ADDR | START sent | `w_bit_done` |
| ENUM_ST_SEQ_ADDR | ENUM_ST_SEQ_ACK | address sent | `w_byte_done && !w_arb_lost` |
| ENUM_ST_SEQ_ADDR | ENUM_ST_SEQ_STOP | arbitration lost | `w_arb_lost`. On an I2C bus no STOP is sent, the lines are released. |
| ENUM_ST_SEQ_ACK | ENUM_ST_SEQ_DATA | data phase | `w_bit_done && w_ack && w_has_data` |
| ENUM_ST_SEQ_ACK | ENUM_ST_SEQ_DAA | assign address | `w_bit_done && w_ack && w_is_daa` |
| ENUM_ST_SEQ_ACK | ENUM_ST_SEQ_START | next header | `w_bit_done && w_ack && w_next_hdr` |
| ENUM_ST_SEQ_ACK | ENUM_ST_SEQ_STOP | refused or empty | `w_bit_done && (!w_ack \|\| w_no_data)` |
| ENUM_ST_SEQ_DATA | ENUM_ST_SEQ_NINTH | byte moved | `w_byte_done` |
| ENUM_ST_SEQ_NINTH | ENUM_ST_SEQ_DATA | more bytes | `w_bit_done && !w_last_byte` |
| ENUM_ST_SEQ_NINTH | ENUM_ST_SEQ_START | repeated START | `w_bit_done && w_last_byte && w_next_hdr` |
| ENUM_ST_SEQ_NINTH | ENUM_ST_SEQ_HDR | enter HDR | `w_bit_done && w_last_byte && w_is_enthdr` |
| ENUM_ST_SEQ_NINTH | ENUM_ST_SEQ_STOP | last byte | `w_bit_done && w_last_byte && !w_next_hdr && !w_is_enthdr, or stall limit` |
| ENUM_ST_SEQ_DAA | ENUM_ST_SEQ_START | device done | `w_daa_done`. The next header finds the end of the procedure. |
| ENUM_ST_SEQ_HDR | ENUM_ST_SEQ_STOP | HDR exit sent | `w_hdr_done` |
| ENUM_ST_SEQ_STOP | ENUM_ST_SEQ_IDLE | bus free | `w_bus_free` |

Configuration: `PARA_EN_CTRL` = 1. The DAA and HDR states are used only on an I3C bus.

#### FSM Bit engine

Purpose, owning block, clock and reset: Makes the SCL waveform and the SDA change points from the timing registers. Block m_i3c_ctrl_bit, clock CLK-CORE, reset `i_rst_n_core`.

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_BIT_IDLE | Reset or bus free time ended | SCL high or released; waits for a START request | Holds while no exit is true | None |
| ENUM_ST_BIT_START | START or repeated START requested | SDA falls while SCL is high; counts the hold time. After a target reset pattern it waits for the STOP request with SCL high | Holds while no exit is true | SDA low |
| ENUM_ST_BIT_LOW | SCL falls | Changes SDA after the hold time; counts the low time; waits for a stretch or stall to end | Holds while no exit is true | SCL low |
| ENUM_ST_BIT_HIGH | SCL rises | Counts the high time; samples SDA | Holds while no exit is true | SCL high, sample pulse |
| ENUM_ST_BIT_PATT | Pattern requested | Toggles SDA with SCL low for restart, exit or target reset | Holds while no exit is true | Edge counter |
| ENUM_ST_BIT_STOP | STOP requested | SDA rises while SCL is high | Holds while no exit is true | SDA high, then released |
| ENUM_ST_BIT_FREE | STOP sent or arbitration lost | Counts the bus free time | Holds while no exit is true | Both lines released, pull-up on |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_BIT_IDLE | ENUM_ST_BIT_START | START request | `w_req_start && w_bus_free` |
| ENUM_ST_BIT_START | ENUM_ST_BIT_LOW | hold time over | `w_tmr_zero && !reg_patt_rst` |
| ENUM_ST_BIT_START | ENUM_ST_BIT_STOP | STOP after reset pattern | `reg_patt_rst && w_req_stop`. The hold time has passed, because the START ends before the STOP is taken |
| ENUM_ST_BIT_LOW | ENUM_ST_BIT_HIGH | low time over | `w_tmr_zero && !w_stall && !w_req_patt` |
| ENUM_ST_BIT_LOW | ENUM_ST_BIT_PATT | pattern request | `w_req_patt` |
| ENUM_ST_BIT_PATT | ENUM_ST_BIT_HIGH | pattern sent | `w_edge_last && w_tmr_zero` |
| ENUM_ST_BIT_HIGH | ENUM_ST_BIT_LOW | next bit | `w_tmr_zero && w_req_bit` |
| ENUM_ST_BIT_HIGH | ENUM_ST_BIT_START | repeated START | `w_tmr_zero && w_req_start` |
| ENUM_ST_BIT_HIGH | ENUM_ST_BIT_STOP | STOP request | `w_tmr_zero && w_req_stop` |
| ENUM_ST_BIT_HIGH | ENUM_ST_BIT_FREE | arbitration lost | `w_arb_lost`. Wins over every other exit. |
| ENUM_ST_BIT_STOP | ENUM_ST_BIT_FREE | STOP sent | `w_tmr_zero` |
| ENUM_ST_BIT_FREE | ENUM_ST_BIT_IDLE | free time over | `w_tmr_zero && w_scl_high && w_sda_high` |

Configuration: `PARA_EN_CTRL` = 1.

#### FSM Controller role

Purpose, owning block, clock and reset: Decides whether this IP drives SCL. It owns the select of the pad role multiplexer. Block m_i3c_ctrl_bit, clock CLK-CORE, reset `i_rst_n_core`.

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_ROLE_OFF | Reset or both roles disabled | No role on the bus | Holds while no exit is true | Both lines released |
| ENUM_ST_ROLE_STBY | Start as standby, or handoff complete | Target role; the controller engine is held in idle | Holds while no exit is true | Role select = target |
| ENUM_ST_ROLE_LOCK | Role accepted | Drives SCL high and waits before the first START | Holds while no exit is true | SCL high, SDA pull-up on |
| ENUM_ST_ROLE_ACTIVE | Start as active, or lock time over | Controller role | Holds while no exit is true | `i3c_hc_state.own` = 1 |
| ENUM_ST_ROLE_OVLP | Role given and STOP sent | Keeps SCL high while the new controller takes it | Holds while no exit is true | SCL high |
| ENUM_ST_ROLE_WATCH | Overlap over | Waits for a START of the new controller | Holds while no exit is true | SCL released, High-Keeper on |
| ENUM_ST_ROLE_TEST | No START in the test time | Pulls SDA low and lets SCL stay on the keeper, so that a slow new controller can still answer | Holds while no exit is true | SDA low, SCL released |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_ROLE_OFF | ENUM_ST_ROLE_ACTIVE | start as active | `w_role_en && !w_start_stby` |
| ENUM_ST_ROLE_OFF | ENUM_ST_ROLE_STBY | start as standby | `w_role_en && w_start_stby` |
| ENUM_ST_ROLE_ACTIVE | ENUM_ST_ROLE_OVLP | role given | `w_handoff_ack && w_stop_sent` |
| ENUM_ST_ROLE_OVLP | ENUM_ST_ROLE_WATCH | overlap over | `w_tmr_zero` |
| ENUM_ST_ROLE_WATCH | ENUM_ST_ROLE_STBY | START seen | `w_start_seen`. Wins over the time-out. |
| ENUM_ST_ROLE_WATCH | ENUM_ST_ROLE_TEST | no START | `w_tmr_zero && w_bus_free` |
| ENUM_ST_ROLE_TEST | ENUM_ST_ROLE_STBY | SCL low seen | `w_scl_low`. The new controller is alive. It wins over the time-out. |
| ENUM_ST_ROLE_TEST | ENUM_ST_ROLE_ACTIVE | new one silent | `w_tmr_zero`. Error type CE3. The IP then drives SCL. |
| ENUM_ST_ROLE_STBY | ENUM_ST_ROLE_LOCK | role accepted | `w_accept_ok && w_stop_seen` |
| ENUM_ST_ROLE_LOCK | ENUM_ST_ROLE_ACTIVE | lock time over | `w_tmr_zero` |
| Any state | ENUM_ST_ROLE_OFF | global control G1 | `!w_role_en && !w_frame_busy`. Software disable takes effect only between frames. |

The global control has priority over the other rows.
Configuration: Always present. Without `PARA_EN_HANDOFF` only OFF, STBY and ACTIVE are used.

#### FSM Controller HDR engine

Purpose, owning block, clock and reset: Frames HDR-DDR words and HDR-BT blocks and checks parity and checksum. Block m_i3c_ctrl_hdr, clock CLK-CORE, reset `i_rst_n_core`.

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_CHDR_IDLE | Reset or exit sent | Waits for the HDR start | Holds while no exit is true | None |
| ENUM_ST_CHDR_HEAD | HDR mode entered or restarted | Sends the HDR-DDR command word or the HDR-BT header | Holds while no exit is true | Checksum preset |
| ENUM_ST_CHDR_TURN | Header sent | Releases SDA and samples the answer of the target | Holds while no exit is true | None |
| ENUM_ST_CHDR_DATA | Target accepted | Moves words or blocks | Holds while no exit is true | Queue pop or push, checksum update |
| ENUM_ST_CHDR_CRC | Last data or early end | Sends or checks the checksum | Holds while no exit is true | Error flags |
| ENUM_ST_CHDR_RSTRT | One more transfer | Sends the HDR restart pattern | Holds while no exit is true | Pattern request |
| ENUM_ST_CHDR_EXIT | No more transfer or refused | Sends the HDR exit pattern | Holds while no exit is true | Pattern request |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_CHDR_IDLE | ENUM_ST_CHDR_HEAD | HDR entered | `w_hdr_start` |
| ENUM_ST_CHDR_HEAD | ENUM_ST_CHDR_TURN | header sent | `w_word_done` |
| ENUM_ST_CHDR_TURN | ENUM_ST_CHDR_DATA | accepted | `w_bit_done && w_accept && w_has_data` |
| ENUM_ST_CHDR_TURN | ENUM_ST_CHDR_EXIT | refused or empty | `w_bit_done && (!w_accept \|\| !w_has_data)` |
| ENUM_ST_CHDR_DATA | ENUM_ST_CHDR_CRC | data ended | `w_word_done && (w_last_word \|\| w_early_end \|\| w_abort)` |
| ENUM_ST_CHDR_CRC | ENUM_ST_CHDR_RSTRT | next transfer | `w_word_done && w_keep_hdr && !w_abort` |
| ENUM_ST_CHDR_CRC | ENUM_ST_CHDR_EXIT | last transfer | `w_word_done && (!w_keep_hdr \|\| w_abort)` |
| ENUM_ST_CHDR_RSTRT | ENUM_ST_CHDR_HEAD | restart sent | `w_patt_done` |
| ENUM_ST_CHDR_EXIT | ENUM_ST_CHDR_IDLE | exit sent | `w_patt_done` |

Configuration: `PARA_EN_CTRL` = 1 and one HDR parameter = 1.

#### FSM Target SDR engine

Purpose, owning block, clock and reset: Follows SDR frames with SCL as the only clock. Block m_i3c_tgt_sdr, clock CLK-SCL, falling edge, reset the SCL-domain reset derived from `i_rst_n_core` (section 7.3).

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_TSDR_WAIT | Reset, refused, frame ended or not addressed | Ignores bits until a START | Holds while no exit is true | SDA released |
| ENUM_ST_TSDR_ADDR | START or repeated START | Shifts in the address and takes part in arbitration | Holds while no exit is true | Match flags |
| ENUM_ST_TSDR_ACK | Eight bits received and address matches | Drives the acknowledge for one bit | One clock | SDA low |
| ENUM_ST_TSDR_WRITE | Write acknowledged | Shifts in data and checks parity | Holds while no exit is true | Pushes a byte at each ninth bit |
| ENUM_ST_TSDR_READ | Read acknowledged | Shifts out data and the end-of-data bit | Holds while no exit is true | Pops a byte, SDA push-pull |
| ENUM_ST_TSDR_HDR | HDR enter code received | Leaves the bus to the HDR engine | Holds while no exit is true | Exit detector on |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_TSDR_WAIT | ENUM_ST_TSDR_ADDR | START | `w_start_seen` |
| ENUM_ST_TSDR_ADDR | ENUM_ST_TSDR_ACK | address match | `w_bit_last && w_addr_match && w_can_answer` |
| ENUM_ST_TSDR_ADDR | ENUM_ST_TSDR_WAIT | no match | `w_bit_last && !(w_addr_match && w_can_answer)` |
| ENUM_ST_TSDR_ACK | ENUM_ST_TSDR_WRITE | write | `!reg_rnw` |
| ENUM_ST_TSDR_ACK | ENUM_ST_TSDR_READ | read | `reg_rnw` |
| ENUM_ST_TSDR_WRITE | ENUM_ST_TSDR_HDR | HDR entered | `w_byte_last && w_is_enthdr` |
| ENUM_ST_TSDR_WRITE | ENUM_ST_TSDR_WAIT | parity error | `w_byte_last && w_par_err` |
| ENUM_ST_TSDR_READ | ENUM_ST_TSDR_WAIT | read ended | `w_byte_last && (w_last_byte \|\| w_ctrl_abort)` |
| ENUM_ST_TSDR_HDR | ENUM_ST_TSDR_WAIT | exit pattern | `w_exit_seen` |
| Any state | ENUM_ST_TSDR_ADDR | global control G1 | `w_start_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR`. A START has priority over every other exit. |
| Any state | ENUM_ST_TSDR_WAIT | global control G2 | `w_stop_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR`. STOP and START are both seen on the next SCL falling edge; START wins. |

The global control has priority over the other rows.
The state register uses the SCL falling edge. While SCL stands still the state is kept, so a STOP is seen by the core through CDC-005 and not through this state.
Configuration: `PARA_EN_TGT` = 1. The HDR state is always present, because every target must wait for the exit pattern (REF-003 table 4).

#### FSM Target CCC engine

Purpose, owning block, clock and reset: Decodes common command codes, answers direct reads and takes a dynamic address. Block m_i3c_tgt_ccc, clock CLK-SCL, falling edge, reset the SCL-domain reset derived from `i_rst_n_core` (section 7.3).

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_TCCC_IDLE | Reset or end of the command | Waits for a write to 7'h7E | Holds while no exit is true | None |
| ENUM_ST_TCCC_CODE | 7'h7E write acknowledged | Receives the command code | Holds while no exit is true | Code register |
| ENUM_ST_TCCC_DEFB | Code needs a defining byte | Receives the defining byte | Holds while no exit is true | Defining byte register |
| ENUM_ST_TCCC_DATA | Broadcast data or direct write | Receives the parameters | Holds while no exit is true | Updates limits, enables, groups |
| ENUM_ST_TCCC_DIR | Direct code received or reply ended | Waits for the header of the next target | Holds while no exit is true | None |
| ENUM_ST_TCCC_REPLY | Own address with read | Sends the answer | Holds while no exit is true | Bytes to the SDR engine |
| ENUM_ST_TCCC_DAA | ENTDAA received | Sends the 48-bit ID and characteristics with arbitration; takes the address | Holds while no exit is true | Address register |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_TCCC_IDLE | ENUM_ST_TCCC_CODE | broadcast write | `w_hdr_7e && !reg_rnw` |
| ENUM_ST_TCCC_CODE | ENUM_ST_TCCC_DEFB | defining byte | `w_byte_last && w_need_defb` |
| ENUM_ST_TCCC_CODE | ENUM_ST_TCCC_DATA | broadcast data | `w_byte_last && w_is_bcast && w_has_param && !w_need_defb` |
| ENUM_ST_TCCC_CODE | ENUM_ST_TCCC_DIR | direct code | `w_byte_last && w_is_direct && !w_need_defb` |
| ENUM_ST_TCCC_CODE | ENUM_ST_TCCC_DAA | ENTDAA | `w_byte_last && w_is_entdaa && !w_da_valid` |
| ENUM_ST_TCCC_CODE | ENUM_ST_TCCC_IDLE | no data | `w_byte_last && w_no_param`. Also ENTDAA when an address is already valid. The action is done on this edge. |
| ENUM_ST_TCCC_DEFB | ENUM_ST_TCCC_DATA | broadcast | `w_byte_last && w_is_bcast` |
| ENUM_ST_TCCC_DEFB | ENUM_ST_TCCC_DIR | direct | `w_byte_last && w_is_direct` |
| ENUM_ST_TCCC_DIR | ENUM_ST_TCCC_REPLY | own read | `w_own_addr && reg_rnw` |
| ENUM_ST_TCCC_DIR | ENUM_ST_TCCC_DATA | own write | `w_own_addr && !reg_rnw` |
| ENUM_ST_TCCC_REPLY | ENUM_ST_TCCC_DIR | reply sent | `w_byte_last && w_last_byte` |
| ENUM_ST_TCCC_DATA | ENUM_ST_TCCC_IDLE | data ended | `w_frame_new`. A repeated START ended the data. |
| ENUM_ST_TCCC_DAA | ENUM_ST_TCCC_IDLE | address taken | `w_byte_last && w_da_par_ok` |
| Any state | ENUM_ST_TCCC_IDLE | global control G1 | `(w_stop_seen \|\| w_hdr_7e_end) && !w_hdr_mode_on`. A STOP, or a 7'h7E header after a direct command, ends the command. |

The global control has priority over the other rows.
Configuration: `PARA_EN_TGT` = 1.

#### FSM Target HDR engine

Purpose, owning block, clock and reset: Receives and sends HDR-DDR words and HDR-BT blocks. Block m_i3c_tgt_hdr, clock CLK-SCL. The state register uses the falling edge; data flops use both edges, reset the SCL-domain reset derived from `i_rst_n_core` (section 7.3).

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_THDR_IDLE | Reset or exit pattern | Waits for an HDR mode that is enabled | Holds while no exit is true | None |
| ENUM_ST_THDR_HEAD | HDR mode entered or restart pattern | Receives the command word or header | Holds while no exit is true | Checksum preset |
| ENUM_ST_THDR_TURN | Header is for this target | Drives the accept bit | One clock | SDA low |
| ENUM_ST_THDR_WRITE | Write accepted | Receives words or blocks | Holds while no exit is true | Pushes bytes |
| ENUM_ST_THDR_READ | Read accepted | Sends words or blocks | Holds while no exit is true | Pops bytes |
| ENUM_ST_THDR_CRC | Data ended | Checks or sends the checksum | Holds while no exit is true | Error event |
| ENUM_ST_THDR_SKIP | Not for this target, error or done | Ignores the bus until a pattern | Holds while no exit is true | SDA released |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_THDR_IDLE | ENUM_ST_THDR_HEAD | HDR entered | `w_hdr_mode_on` |
| ENUM_ST_THDR_HEAD | ENUM_ST_THDR_TURN | own header | `w_word_last && w_addr_match && !w_par_err && w_can_answer` |
| ENUM_ST_THDR_HEAD | ENUM_ST_THDR_SKIP | other or error | `w_word_last && !(w_addr_match && !w_par_err && w_can_answer)` |
| ENUM_ST_THDR_TURN | ENUM_ST_THDR_WRITE | write | `!reg_rnw` |
| ENUM_ST_THDR_TURN | ENUM_ST_THDR_READ | read | `reg_rnw` |
| ENUM_ST_THDR_WRITE | ENUM_ST_THDR_CRC | checksum next | `w_word_last && w_crc_next` |
| ENUM_ST_THDR_WRITE | ENUM_ST_THDR_SKIP | parity error | `w_word_last && w_par_err`. Wins over checksum next. |
| ENUM_ST_THDR_READ | ENUM_ST_THDR_CRC | last word | `w_word_last && (w_last_word \|\| w_ctrl_abort)` |
| ENUM_ST_THDR_CRC | ENUM_ST_THDR_SKIP | checksum done | `w_word_last` |
| ENUM_ST_THDR_SKIP | ENUM_ST_THDR_HEAD | restart pattern | `w_restart_seen` |
| Any state | ENUM_ST_THDR_IDLE | global control G1 | `w_exit_seen`. The exit pattern ends every state. |

The global control has priority over the other rows.
Configuration: `PARA_EN_TGT` = 1 and one HDR parameter = 1.

#### FSM Target request logic

Purpose, owning block, clock and reset: Sends an in-band interrupt, Hot-Join or controller role request. Block m_i3c_tgt_core, clock CLK-CORE, reset `i_rst_n_core`.

| Mode/state | Entry condition | State function | Hold behavior | Outputs / side effects |
|---|---|---|---|---|
| ENUM_ST_REQ_IDLE | Reset or result stored | Waits for software or for the Hot-Join condition | Holds while no exit is true | None |
| ENUM_ST_REQ_COND | Request started or arbitration lost | Waits for the bus condition or for a header of the controller | Holds while no exit is true | Timer runs |
| ENUM_ST_REQ_PULL | Bus available or idle | Holds SDA low until the controller drives SCL low | Holds while no exit is true | Start request toggle set |
| ENUM_ST_REQ_SENT | Header runs | Waits for the result of the SCL domain | Holds while no exit is true | None |
| ENUM_ST_REQ_DONE | Answer received or cancelled | Stores the result | One clock | Result field, `req` or `hj` event |

| Source state | Destination state | Abstract transition event | Exact condition / priority |
|---|---|---|---|
| ENUM_ST_REQ_IDLE | ENUM_ST_REQ_COND | request | `w_req_start && w_req_allowed` |
| ENUM_ST_REQ_COND | ENUM_ST_REQ_PULL | bus condition | `w_cond_ok && w_scl_high && w_sda_high` |
| ENUM_ST_REQ_COND | ENUM_ST_REQ_SENT | header started | `w_start_seen`. Wins over the bus condition. |
| ENUM_ST_REQ_COND | ENUM_ST_REQ_DONE | cancel or disabled | `w_req_cancel \|\| !w_req_allowed` |
| ENUM_ST_REQ_PULL | ENUM_ST_REQ_SENT | SCL falling | `w_scl_fall_seen` |
| ENUM_ST_REQ_SENT | ENUM_ST_REQ_COND | arbitration lost | `w_req_lost` |
| ENUM_ST_REQ_SENT | ENUM_ST_REQ_DONE | answered | `w_req_ack \|\| w_req_nack`. The acknowledge event comes at the end of the payload. |
| ENUM_ST_REQ_DONE | ENUM_ST_REQ_IDLE | stored | `1'b1` |

Configuration: `PARA_EN_TGT` = 1. The Hot-Join condition needs `PARA_EN_HOT_JOIN` = 1.

### 10.2 Operations

The acceptance point of a command is the pop from its queue. Commands run in queue order. Each one gives one response, except when a queue reset removes it.

| Operation ID | Inputs / preconditions | Processing semantics | Result / completion | Latency / ordering |
|---|---|---|---|---|
| OP-001 | **Bus enable or disable.** Settings written, `i3c_hc_ctrl.bus_en` changes | Selects drive, filter and pull-ups in the order of PAD-01, then waits for the bus free time. A disable waits for the end of the frame | `bus_en` reads the real state | Enable: bus free time. Disable: end of the running frame |
| OP-002 | **I2C transfer.** Command with an I2C device entry | START, address, data with acknowledge after each byte. Waits when SCL is stretched | Response with moved length; error 0x5 or 0x9 when refused | One command at a time, in queue order |
| OP-003 | **I3C SDR write.** Transfer command, start level reached | Header 7'h7E when selected, address, data with parity | Response; the data was not checked by the target | Command to START: at most 20 core cycles on a free bus |
| OP-004 | **I3C SDR read.** Transfer command, receive space free | Header, address, data with end-of-data bit; ends the read when the length is reached | Data in the receive queue, then the response; error 0x7 for a short read if not allowed | Data is pushed before the response |
| OP-005 | **Common command code.** Transfer command with a code, or an IP internal need | Broadcast or direct format of REF-003 section 4.3.7 | Response, and data for a GET code | As OP-003 and OP-004 |
| OP-006 | **Dynamic address assignment.** Address assignment command, free entries in the device table | ENTDAA; stores ID and characteristics and sends the next address. A refused address is tried once more | Result table and response with the number of devices left | SCL may stall before the first address bit |
| OP-007 | **Serve an in-band interrupt or role request.** A target pulls SDA low or wins a header | Compares the address with the device table, acknowledges or refuses, reads the payload, and sends DISEC after a refusal if selected | IBI queue: for each segment of at most `i3c_que_thr.ibi_seg` words one status word, then its data words. Only the last status word has the last flag. The words of a segment become visible together | Before the next command; the lost command is repeated |
| OP-008 | **Serve a Hot-Join.** Address 7'h02 wins a header | Acknowledges or refuses as `i3c_hc_ctrl` selects | IBI queue entry; software starts OP-006 | As OP-007 |
| OP-009 | **HDR-DDR transfer.** Command with the HDR-DDR mode | ENTHDR0, command word, data words, checksum, exit pattern | Response; error 0x1 or 0x2 | As OP-003 |
| OP-010 | **HDR-BT transfer.** `i3c_bt_ctrl.start`, command queue empty | ENTHDR3, header, blocks, checksum, exit pattern | `bt_done` or `bt_err` event and `i3c_bt_sts` | Refused with 0x9 when the queue is not empty |
| OP-011 | **Target write reception.** Own address and write, enabled | Acknowledge, parity check, push of each byte | Message entry `i3c_t_msg` | The last byte crosses to the core clock without a later SCL edge. A last word with fewer than four bytes, and the message entry, reach the queues when the message closes (repeated START, STOP or HDR exit), not at the last byte: only the end of the message tells the target that no byte follows. An HDR-DDR write that ends with a framing error or early keeps both bytes of its last good word |
| OP-012 | **Target read answer.** Own address and read, message armed | Acknowledge, data, end mark after the last byte | Message entry | Not acknowledged when no message is armed |
| OP-013 | **Target request.** `i3c_t_req.start`, or the Hot-Join condition | Waits for the bus condition, pulls SDA low, sends the address, then the payload | `i3c_t_req_sts.result` and an event | After the bus available time (1 us) or idle time (200 us) |
| OP-014 | **Role handoff.** Internal command 7 in the active device; standby device ready | GETACCCR, STOP, SCL overlap, lock time | `ho_*` and `acc_ok` events; `i3c_hc_state.own` | Overlap at least 200 ns; test after at least 100 us, then a second wait of the same length |
| OP-015 | **Reset and exit patterns.** HDR end, error recovery or internal command | SDA edges while SCL is low | Target: `o_ctrl_rst_per_req` or `o_ctrl_rst_chip_req` | Each SDA level at least 40 ns |
| OP-016 | **Bus recovery.** Internal command 5 | Runs the procedure that the command selects (REF-005 section 8.4.2.5). For a stuck SDA: SCL pulses until SDA is 1, then START and STOP. The START is made in the same SCL high phase that reads the 1, and it comes after the pulses of every procedure (DEC-033). Other procedures add the HDR exit pattern or force a STOP | Response; error 0x8 when SDA stays 0 | At most 19 pulses |
| OP-017 | **Queue service with DMA.** DMA enable and threshold | Request, burst over APB, acknowledge | Queue filled or drained | Request falls one cycle after the acknowledge |
| OP-018 | **SCL stall for a queue.** Transmit queue empty or receive queue full inside a transfer | SCL stays low in the ninth bit until the queue is ready or `i3c_tm_stall.limit` ends | Transfer continues, or error 0x6 | An I3C bus allows only the points of REQ-FUNC-011; on an I2C bus any low phase may be held |

### 10.3 Cycle-level behavior

**Waveform plan (rule R-024).** The user confirmed these 22 figures on 2026-12-23 (DEC-006). The cells of a figure show the order of events. The times are in the table after the figures.

| Waveform ID | Function / operation | Scenario (success / error / corner) | Signals shown | Figure | Confirmed by user |
|---|---|---|---|---|---|
| WF-001 | OP-001 enable | success | Core reset and enable, all pad controls | [WF-001](figures/i3c_wf_reset_pad.svg) | 2026-12-23; corrected 2026-12-24 after simulation, change confirmed 2026-12-25 |
| WF-002 | OP-002 I2C write | corner: stretching | SCL, SDA, pad enables, timers | [WF-002](figures/i3c_wf_i2c_stretch.svg) | 2026-12-23 |
| WF-003 | OP-002 I2C transfer | error: arbitration lost | SCL, SDA, pad enables, state, interrupt | [WF-003](figures/i3c_wf_i2c_arb_loss.svg) | 2026-12-23 |
| WF-004 | OP-003, OP-011 first header | corner: spike filter | SCL, filtered SCL, enables, filter control | [WF-004](figures/i3c_wf_first_header.svg) | 2026-12-23; filter switch moved 2026-12-26 (DEC-036) |
| WF-005 | OP-003, OP-011 SDR write | success | SCL, SDA, driver, pad controls of both sides | [WF-005](figures/i3c_wf_sdr_write.svg) | 2026-12-23 |
| WF-006 | OP-004, OP-012 SDR read | success | SCL, SDA, driver, pad controls of both sides | [WF-006](figures/i3c_wf_sdr_read.svg) | 2026-12-23 |
| WF-007 | OP-004 SDR read | corner: ended early | SCL, SDA, pad controls, state | [WF-007](figures/i3c_wf_read_abort.svg) | 2026-12-23 |
| WF-008 | OP-005, OP-006 ENTDAA | success and normal end by refusal | Frame, driver, states, address event | [WF-008](figures/i3c_wf_entdaa.svg) | 2026-12-23 |
| WF-009 | OP-007, OP-013 in-band interrupt | success | SCL, SDA, pad controls, request state | [WF-009](figures/i3c_wf_ibi_mdb.svg) | 2026-12-23 |
| WF-010 | OP-007, OP-013, OP-005 refused interrupt | error: refused | Frame, states, result | [WF-010](figures/i3c_wf_ibi_nack.svg) | 2026-12-23 |
| WF-011 | OP-008, OP-013 Hot-Join | success | Frame, request state, events | [WF-011](figures/i3c_wf_hot_join.svg) | 2026-12-23 |
| WF-012 | OP-014 role handoff | success | SCL, SDA, pad controls of both devices | [WF-012](figures/i3c_wf_role_handoff.svg) | 2026-12-23 |
| WF-013 | OP-009 HDR-DDR read | error: checksum | Words, state, error, interrupt | [WF-013](figures/i3c_wf_ddr_read_crc.svg) | 2026-12-23 |
| WF-014 | OP-010 HDR-BT write | success | Command fields, frame, state | [WF-014](figures/i3c_wf_bt_write.svg) | 2026-12-23 |
| WF-015 | OP-017 APB and DMA | success, and error: PSLVERR | APB, DMA and queue signals | [WF-015](figures/i3c_wf_apb_dma.svg) | 2026-12-23 |
| WF-016 | OP-015 patterns | success | SCL, SDA, edge count, reset request | [WF-016](figures/i3c_wf_patterns.svg) | 2026-12-23; corrected 2026-12-24 after simulation, change confirmed 2026-12-25; SCL corrected 2026-12-26 (BUG-026) |
| WF-017 | OP-016 recovery | error recovery | SCL, SDA, pulses, response | [WF-017](figures/i3c_wf_bus_recovery.svg) | 2026-12-23 |
| WF-018 | OP-018 transmit queue empty | corner, and error 0x6 | SCL, SDA, queue level, stall timer | [WF-018](figures/i3c_wf_tx_underrun.svg) | 2026-12-23 |
| WF-019 | OP-018 receive queue full | corner: backpressure | SCL, SDA, queue signals, stall timer | [WF-019](figures/i3c_wf_rx_full.svg) | 2026-12-23 |
| WF-020 | OP-014 silent new controller | error: CE3 | SCL, SDA, pad controls, event | [WF-020](figures/i3c_wf_handoff_ce3.svg) | 2026-12-23 |
| WF-021 | OP-003, OP-007 header lost to a target | corner: collision | Frame, states, queue pushes | [WF-021](figures/i3c_wf_ibi_collision.svg) | 2026-12-23 |
| WF-022 | OP-003 on a mixed bus | corner: 40 ns high time | SCL before and after the 50 ns filter | [WF-022](figures/i3c_wf_mixed_bus.svg) | 2026-12-23 |

![WF-001: reset, then I3C bus enable](figures/i3c_wf_reset_pad.svg)

```wavedrom
{
 "signal": [
  [
   "Core",
   {
    "name": "i_clk_core",
    "wave": "p..........|.."
   },
   {
    "name": "i_rst_n_core",
    "wave": "0.1........|.."
   },
   {
    "name": "i3c_config.bus_type",
    "wave": "=...=......|..",
    "data": [
     "0x0",
     "0x1"
    ]
   },
   {
    "name": "i3c_hc_ctrl.bus_en",
    "wave": "0.....1....|.."
   },
   {
    "name": "bus free time over",
    "wave": "0..........|1."
   }
  ],
  [
   "Pads",
   {
    "name": "o_pad_drv_sel",
    "wave": "=....=.....|..",
    "data": [
     "0x0",
     "0x2"
    ]
   },
   {
    "name": "o_pad_flt_dis",
    "wave": "0......1...|.."
   },
   {
    "name": "o_pad_scl",
    "wave": "0.......1..|.."
   },
   {
    "name": "o_pad_scl_oe",
    "wave": "0........1.|.."
   },
   {
    "name": "o_pad_sda",
    "wave": "0..........|.."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "0..........|.."
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "0......1...|.."
   },
   {
    "name": "o_pad_sda_hk_en",
    "wave": "0......1...|.."
   }
  ]
 ],
 "head": {
  "text": "WF-001: reset, then I3C bus enable"
 },
 "foot": {
  "text": "Cells show order, not time. Settings are written before bus_en. o_pad_sda stays 0 while o_pad_sda_oe is 0."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-10. WF-001: reset, then I3C bus enable. Source: `figures/i3c_wf_reset_pad.json`.*

`o_pad_sda` keeps 0 after the enable, because `o_pad_sda_oe` is 0. It is loaded at least one core cycle before `o_pad_sda_oe` rises (PAD-01).

![WF-002: I2C write byte, the target stretches SCL after the acknowledge](figures/i3c_wf_i2c_stretch.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "===...=|=..=...=.=.",
    "data": [
     "idle",
     "START",
     "A6 = 1",
     "...",
     "ACK",
     "stretch",
     "D7 = 1",
     "D6"
    ]
   },
   {
    "name": "SCL",
    "wave": "1.0.1.0|.1.0...1.0."
   },
   {
    "name": "SDA",
    "wave": "10.1...|0...1......"
   }
  ],
  [
   "Pads of this IP",
   {
    "name": "o_pad_scl",
    "wave": "0......|..........."
   },
   {
    "name": "o_pad_scl_oe",
    "wave": "0.1.0.1|.0.1.0...1."
   },
   {
    "name": "o_pad_sda",
    "wave": "0......|..........."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "01.0...|..........."
   }
  ],
  [
   "Core",
   {
    "name": "high timer runs",
    "wave": "0...1.0|.1.0...1.0."
   },
   {
    "name": "stretch timer runs",
    "wave": "0......|.....1.0..."
   }
  ]
 ],
 "head": {
  "text": "WF-002: I2C write byte, the target stretches SCL after the acknowledge"
 },
 "foot": {
  "text": "Cells show order, not time. Both output values stay 0; only the enables move."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-11. WF-002: I2C write byte, the target stretches SCL after the acknowledge. Source: `figures/i3c_wf_i2c_stretch.json`.*

![WF-003: I2C arbitration loss in address bit A5](figures/i3c_wf_i2c_arb_loss.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "==...=...=......",
    "data": [
     "START",
     "A6 = 1 both",
     "A5: 1 lost to 0",
     "other controller"
    ]
   },
   {
    "name": "SCL",
    "wave": "10.1.0.1..0..1.0"
   },
   {
    "name": "SDA",
    "wave": "01...0.........."
   }
  ],
  [
   "Pads of this IP",
   {
    "name": "o_pad_scl_oe",
    "wave": "01.0.1.0........"
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "10.............."
   }
  ],
  [
   "Core",
   {
    "name": "bit engine state",
    "wave": "==.=.=.=.=......",
    "data": [
     "START",
     "LOW",
     "HIGH",
     "LOW",
     "HIGH",
     "FREE"
    ]
   },
   {
    "name": "arbitration lost",
    "wave": "0.......10......"
   },
   {
    "name": "i3c_irq_raw.arb_los",
    "wave": "0........1......"
   },
   {
    "name": "o_int_hci",
    "wave": "0.........1....."
   }
  ]
 ],
 "head": {
  "text": "WF-003: I2C arbitration loss in address bit A5"
 },
 "foot": {
  "text": "Cells show order, not time. The other controller sends 0 in A5. This IP releases both lines in the same bit."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-12. WF-003: I2C arbitration loss in address bit A5. Source: `figures/i3c_wf_i2c_arb_loss.json`.*

![WF-004: first 7'h7E header with slow SCL, then the target filter goes off](figures/i3c_wf_first_header.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "==.=...=|=...=...=..",
    "data": [
     "free",
     "START",
     "A6 = 1",
     "...",
     "RnW = 0",
     "ACK",
     "next bit"
    ]
   },
   {
    "name": "SCL",
    "wave": "1..0.1.0|..1.0.1.0.."
   },
   {
    "name": "SDA",
    "wave": "10.1....|0.........."
   }
  ],
  [
   "Controller",
   {
    "name": "o_pad_sda_oe",
    "wave": "01.0....|1...0..1..."
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "1.......|..........."
   },
   {
    "name": "SCL timing",
    "wave": "=.......|.........=.",
    "data": [
     "Fm+",
     "I3C"
    ]
   }
  ],
  [
   "Target",
   {
    "name": "filtered SCL",
    "wave": "1...0.1.|0..1.0.10.."
   },
   {
    "name": "o_pad_sda_oe (tgt)",
    "wave": "0.......|.....1.0..."
   },
   {
    "name": "o_pad_flt_dis (tgt)",
    "wave": "0.......|.......1..."
   }
  ]
 ],
 "head": {
  "text": "WF-004: first 7'h7E header with slow SCL, then the target filter goes off"
 },
 "foot": {
  "text": "Cells show order, not time. SCL uses Fm or Fm+ times in this header only (REQ-FUNC-010, REQ-IF-008)."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-13. WF-004: first 7'h7E header with slow SCL, then the target filter goes off. Source: `figures/i3c_wf_first_header.json`.*

![WF-005: SDR write: open-drain header, push-pull data](figures/i3c_wf_sdr_write.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "==..=|=...=..=|=.=....",
    "data": [
     "START",
     "A6 = 1 (OD)",
     "...",
     "ACK (OD)",
     "D7 = 1",
     "...",
     "T parity",
     "STOP"
    ]
   },
   {
    "name": "SCL",
    "wave": "10.10|..1.0.10|.10.1.."
   },
   {
    "name": "SDA",
    "wave": "01...|0....1..|...0.1."
   },
   {
    "name": "SDA driver",
    "wave": "==...|=.==....|......=",
    "data": [
     "ctrl",
     "pull-up",
     "target",
     "both 0",
     "ctrl",
     "pull-up"
    ]
   }
  ],
  [
   "SDA pad of this IP",
   {
    "name": "o_pad_sda",
    "wave": "0....|.....1..|...0.1."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "10...|..1.....|......0"
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "1....|...0....|....1.."
   }
  ],
  [
   "Target",
   {
    "name": "o_pad_sda_oe (tgt)",
    "wave": "0....|1..0....|......."
   }
  ]
 ],
 "head": {
  "text": "WF-005: SDR write: open-drain header, push-pull data"
 },
 "foot": {
  "text": "Cells show order, not time. oe rises before the pull-up goes off (PAD-05)."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-14. WF-005: SDR write: open-drain header, push-pull data. Source: `figures/i3c_wf_sdr_write.json`.*

![WF-006: SDR read: the target drives data and ends with T = 0](figures/i3c_wf_sdr_read.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=..=.=|=.=.=|=..=....",
    "data": [
     "ACK (OD)",
     "D7 = 1",
     "...",
     "T = 1",
     "D7 = 0",
     "...",
     "T = 0",
     "STOP"
    ]
   },
   {
    "name": "SCL",
    "wave": "0.1010|.1010|.1.0.1.."
   },
   {
    "name": "SDA",
    "wave": "0..1..|..0..|......1."
   },
   {
    "name": "SDA driver",
    "wave": "=.....|.==..|.==....=",
    "data": [
     "target",
     "keeper",
     "target",
     "both 0",
     "ctrl",
     "pull-up"
    ]
   }
  ],
  [
   "SDA pad of this IP",
   {
    "name": "o_pad_sda",
    "wave": "0.....|.....|......1."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "0.....|.....|.1.....0"
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "1.0...|.....|.....1.."
   }
  ],
  [
   "Target",
   {
    "name": "o_pad_sda_oe (tgt)",
    "wave": "1.....|.01..|..0....."
   }
  ]
 ],
 "head": {
  "text": "WF-006: SDR read: the target drives data and ends with T = 0"
 },
 "foot": {
  "text": "Cells show order, not time. After T = 0 the controller takes over the low level and forms STOP."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-15. WF-006: SDR read: the target drives data and ends with T = 0. Source: `figures/i3c_wf_sdr_read.json`.*

![WF-007: the controller ends a read early in the T bit](figures/i3c_wf_read_abort.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=.=...=.=.....",
    "data": [
     "D0 = 1",
     "T = 1",
     "repeated START",
     "STOP"
    ]
   },
   {
    "name": "SCL",
    "wave": "010.1...0.1..."
   },
   {
    "name": "SDA",
    "wave": "1.....0....1.."
   },
   {
    "name": "SDA driver",
    "wave": "=...=.=.....=.",
    "data": [
     "target",
     "keeper",
     "ctrl",
     "pull-up"
    ]
   }
  ],
  [
   "SDA pad of this IP",
   {
    "name": "o_pad_sda",
    "wave": "0..........1.."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "0.....1.....0."
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "0.........1..."
   }
  ],
  [
   "Target",
   {
    "name": "o_pad_sda_oe (tgt)",
    "wave": "1...0........."
   }
  ],
  [
   "Core",
   {
    "name": "bit engine state",
    "wave": "===.=.=.=.===.",
    "data": [
     "LOW",
     "HIGH",
     "LOW",
     "HIGH",
     "START",
     "LOW",
     "HIGH",
     "STOP",
     "FREE"
    ]
   }
  ]
 ],
 "head": {
  "text": "WF-007: the controller ends a read early in the T bit"
 },
 "foot": {
  "text": "Cells show order, not time. The target sends T = 1 (more data). The controller pulls SDA low while SCL is high: repeated START, then STOP."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-16. WF-007: the controller ends a read early in the T bit. Source: `figures/i3c_wf_read_abort.json`.*

![WF-008: ENTDAA, one target takes an address, then no target is left](figures/i3c_wf_entdaa.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "frame",
    "wave": "=========...=.=====",
    "data": [
     "S",
     "7E W",
     "ACK",
     "0x07",
     "T",
     "Sr",
     "7E R",
     "ACK",
     "PID, BCR, DCR (64 bits)",
     "address, PAR",
     "ACK",
     "Sr",
     "7E R",
     "NACK",
     "P"
    ]
   },
   {
    "name": "SDA driver",
    "wave": "=.==...=....=.==.==",
    "data": [
     "ctrl",
     "target",
     "ctrl",
     "target",
     "ctrl",
     "target",
     "ctrl",
     "pull-up",
     "ctrl"
    ]
   },
   {
    "name": "SDA mode",
    "wave": "=..=...=.......=.=.",
    "data": [
     "OD",
     "PP",
     "OD",
     "PP",
     "OD"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "sequencer state",
    "wave": "=========......====",
    "data": [
     "START",
     "ADDR",
     "ACK",
     "DATA",
     "NINTH",
     "START",
     "ADDR",
     "ACK",
     "DAA",
     "START",
     "ADDR",
     "ACK",
     "STOP"
    ]
   },
   {
    "name": "result table write",
    "wave": "0.............10..."
   }
  ],
  [
   "Target",
   {
    "name": "i3c_t_addr.da_vld",
    "wave": "0..............1..."
   },
   {
    "name": "i3c_t_irq_raw.addr",
    "wave": "0..............1..."
   }
  ]
 ],
 "head": {
  "text": "WF-008: ENTDAA, one target takes an address, then no target is left"
 },
 "foot": {
  "text": "Each cell is one byte or one bus event. The second header is refused, which ends the procedure."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-17. WF-008: ENTDAA, one target takes an address, then no target is left. Source: `figures/i3c_wf_entdaa.json`.*

![WF-009: in-band interrupt with a mandatory byte](figures/i3c_wf_ibi_mdb.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "==.=.=|=.=...=.=|=..=.",
    "data": [
     "available",
     "START request",
     "A6 = 0",
     "...",
     "RnW = 1",
     "ACK",
     "MDB7 = 0",
     "...",
     "T = 0",
     "STOP"
    ]
   },
   {
    "name": "SCL",
    "wave": "1..010|.10.1.010|.1.01"
   },
   {
    "name": "SDA",
    "wave": "10....|1.0......|....."
   },
   {
    "name": "SDA driver",
    "wave": "==....|=.=..==..|.==..",
    "data": [
     "pull-up",
     "target",
     "pull-up",
     "ctrl",
     "both 0",
     "target",
     "both 0",
     "ctrl"
    ]
   }
  ],
  [
   "Controller",
   {
    "name": "SCL driven low",
    "wave": "0..101|.01.0.101|.0.10"
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "0.....|..1...0..|.1..."
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "1.....|......0..|....1"
   }
  ],
  [
   "Target",
   {
    "name": "o_pad_sda_oe (tgt)",
    "wave": "01....|0....1...|..0.."
   },
   {
    "name": "request state",
    "wave": "==.=..|.........|...==",
    "data": [
     "COND",
     "PULL",
     "SENT",
     "DONE",
     "IDLE"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "IBI queue push",
    "wave": "0.....|.........|...10"
   }
  ]
 ],
 "head": {
  "text": "WF-009: in-band interrupt with a mandatory byte"
 },
 "foot": {
  "text": "Cells show order, not time. The target asks for START, wins the header, and the controller acknowledges."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-18. WF-009: in-band interrupt with a mandatory byte. Source: `figures/i3c_wf_ibi_mdb.json`.*

![WF-010: in-band interrupt refused, then disabled with DISEC](figures/i3c_wf_ibi_nack.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "frame",
    "wave": "==.=====.==.==.=.",
    "data": [
     "S",
     "IBI address, R",
     "NACK",
     "Sr",
     "7E W",
     "ACK",
     "DISEC 0x81, T",
     "Sr",
     "address, W",
     "ACK",
     "0x01, T",
     "P"
    ]
   },
   {
    "name": "SDA driver",
    "wave": "=..==.==....==...",
    "data": [
     "target",
     "pull-up",
     "ctrl",
     "target",
     "ctrl",
     "target",
     "ctrl"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "command engine state",
    "wave": "=...............=",
    "data": [
     "SERVE",
     "IDLE"
    ]
   },
   {
    "name": "IBI queue push",
    "wave": "0...10..........."
   }
  ],
  [
   "Target",
   {
    "name": "request state",
    "wave": "==..==...........",
    "data": [
     "PULL",
     "SENT",
     "DONE",
     "IDLE"
    ]
   },
   {
    "name": "i3c_t_req_sts.result",
    "wave": "=....=.........=.",
    "data": [
     "0x0",
     "0x2",
     "0x3"
    ]
   },
   {
    "name": "i3c_t_sts.ibi_on",
    "wave": "1..............0."
   }
  ]
 ],
 "head": {
  "text": "WF-010: in-band interrupt refused, then disabled with DISEC"
 },
 "foot": {
  "text": "Each cell is one byte or one bus event. The device table entry has ibi_rej = 1."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-19. WF-010: in-band interrupt refused, then disabled with DISEC. Source: `figures/i3c_wf_ibi_nack.json`.*

![WF-011: Hot-Join request, then address assignment](figures/i3c_wf_hot_join.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "frame",
    "wave": "=.|.==.===|==..==",
    "data": [
     "bus idle",
     "S",
     "7'h02, W",
     "ACK",
     "P",
     "free",
     "S",
     "ENTDAA (WF-008)",
     "P",
     "free"
    ]
   },
   {
    "name": "SDA driver",
    "wave": "=.|.=..=.=|==..==",
    "data": [
     "pull-up",
     "target",
     "ctrl",
     "pull-up",
     "ctrl",
     "shared",
     "ctrl",
     "pull-up"
    ]
   }
  ],
  [
   "Target",
   {
    "name": "i3c_t_ctrl.en",
    "wave": "01|.......|......"
   },
   {
    "name": "request state",
    "wave": "==|.==..==|......",
    "data": [
     "IDLE",
     "COND",
     "PULL",
     "SENT",
     "DONE",
     "IDLE"
    ]
   },
   {
    "name": "i3c_t_irq_raw.hj",
    "wave": "0.|.....1.|......"
   },
   {
    "name": "i3c_t_addr.da_vld",
    "wave": "0.|.......|....1."
   }
  ],
  [
   "Core",
   {
    "name": "IBI queue push",
    "wave": "0.|.....10|......"
   }
  ]
 ],
 "head": {
  "text": "WF-011: Hot-Join request, then address assignment"
 },
 "foot": {
  "text": "Each cell is one bus event or a time. The gap is the bus idle time of i3c_tm_idle."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-20. WF-011: Hot-Join request, then address assignment. Source: `figures/i3c_wf_hot_join.json`.*

![WF-012: controller role handoff after GETACCCR](figures/i3c_wf_role_handoff.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=..=..=.|.=.=.=.",
    "data": [
     "STOP",
     "overlap",
     "lock time",
     "bus free",
     "START",
     "header"
    ]
   },
   {
    "name": "SCL",
    "wave": "01......|.....0."
   },
   {
    "name": "SDA",
    "wave": "0.1.....|...0..."
   }
  ],
  [
   "Old controller",
   {
    "name": "role state (old)",
    "wave": "=..=..=.|.....=.",
    "data": [
     "ACTIVE",
     "OVLP",
     "WATCH",
     "STBY"
    ]
   },
   {
    "name": "o_pad_scl_oe (old)",
    "wave": "1.....0.|......."
   },
   {
    "name": "o_pad_scl_hk_en (old)",
    "wave": "1.......|.....0."
   },
   {
    "name": "o_pad_sda_pu_en (old)",
    "wave": "1.....0.|......."
   }
  ],
  [
   "New controller",
   {
    "name": "role state (new)",
    "wave": "=...=...|.=.....",
    "data": [
     "STBY",
     "LOCK",
     "ACTIVE"
    ]
   },
   {
    "name": "o_pad_scl_oe (new)",
    "wave": "0...1...|......."
   },
   {
    "name": "o_pad_sda_pu_en (new)",
    "wave": "0...1...|......."
   },
   {
    "name": "o_pad_sda_oe (new)",
    "wave": "0.......|...1..."
   }
  ]
 ],
 "head": {
  "text": "WF-012: controller role handoff after GETACCCR"
 },
 "foot": {
  "text": "SCL is driven high by at least one device until the new controller sends START (REQ-FUNC-005)."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-21. WF-012: controller role handoff after GETACCCR. Source: `figures/i3c_wf_role_handoff.json`.*

![WF-013: HDR-DDR read, the CRC check fails](figures/i3c_wf_ddr_read_crc.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "HDR word",
    "wave": "==..====..===.===.=.=.",
    "data": [
     "PRE 01",
     "command: read, address",
     "parity",
     "PRE 1",
     "0: ACK",
     "data word 0",
     "parity",
     "PRE 11",
     "data word 1",
     "parity",
     "PRE 01",
     "0xC, CRC-5",
     "exit pattern",
     "P"
    ]
   },
   {
    "name": "SDA driver",
    "wave": "=.....=....==.....=...",
    "data": [
     "ctrl",
     "target",
     "shared",
     "target",
     "ctrl"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "HDR engine state",
    "wave": "=....=.=........=.=.=.",
    "data": [
     "HEAD",
     "TURN",
     "DATA",
     "CRC",
     "EXIT",
     "IDLE"
    ]
   },
   {
    "name": "receive queue push",
    "wave": "0..........10..10....."
   },
   {
    "name": "CRC error",
    "wave": "0.................1..."
   },
   {
    "name": "response error",
    "wave": "=...................=.",
    "data": [
     "none",
     "0x1"
    ]
   },
   {
    "name": "o_int_hci",
    "wave": "0....................1"
   }
  ]
 ],
 "head": {
  "text": "WF-013: HDR-DDR read, the CRC check fails"
 },
 "foot": {
  "text": "Each cell is one part of a 20-bit word. Data moves on both SCL edges."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-22. WF-013: HDR-DDR read, the CRC check fails. Source: `figures/i3c_wf_ddr_read_crc.json`.*

![WF-014: HDR-BT write of one block of 32 bytes](figures/i3c_wf_bt_write.svg)

```wavedrom
{
 "signal": [
  [
   "Command",
   {
    "name": "i3c_bt_ctrl.start",
    "wave": "010...................."
   },
   {
    "name": "i3c_bt_sts.busy",
    "wave": "0.1...................0"
   },
   {
    "name": "i3c_irq_raw.bt_done",
    "wave": "0.....................1"
   },
   {
    "name": "i3c_bt_sts.err",
    "wave": "=......................",
    "data": [
     "0x0"
    ]
   }
  ],
  [
   "Bus",
   {
    "name": "frame",
    "wave": "=.=.=.=..=.==..=..==.==",
    "data": [
     "free",
     "S, 7E W, ACK",
     "ENTHDR3, T",
     "header: 6 bytes",
     "Transition",
     "control",
     "data 0 to 31",
     "CRC block: 5 bytes",
     "Verify",
     "exit pattern",
     "P",
     "free"
    ]
   },
   {
    "name": "SDA driver",
    "wave": "=.=.=....=.=......==..=",
    "data": [
     "pull-up",
     "shared",
     "ctrl",
     "shared",
     "ctrl",
     "shared",
     "ctrl",
     "pull-up"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "HDR engine state",
    "wave": "=.....=..=.=...=...=.=.",
    "data": [
     "IDLE",
     "HEAD",
     "TURN",
     "DATA",
     "CRC",
     "EXIT",
     "IDLE"
    ]
   }
  ]
 ],
 "head": {
  "text": "WF-014: HDR-BT write of one block of 32 bytes"
 },
 "foot": {
  "text": "Each cell is one or more bytes. The accept bits are in the Transition and Verify bytes."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-23. WF-014: HDR-BT write of one block of 32 bytes. Source: `figures/i3c_wf_bt_write.json`.*

![WF-015: transmit queue write over APB with a DMA request, then a refused access](figures/i3c_wf_apb_dma.svg)

```wavedrom
{
 "signal": [
  [
   "DMA, CLK-CORE",
   {
    "name": "i_clk_core",
    "wave": "p........|....|..."
   },
   {
    "name": "o_dma_tx_req",
    "wave": "01.......|.0..|..."
   },
   {
    "name": "i_dma_tx_ack",
    "wave": "0........|10..|..."
   },
   {
    "name": "transmit queue push",
    "wave": "0.....10.|....|..."
   }
  ],
  [
   "APB, CLK-APB",
   {
    "name": "i_clk_apb",
    "wave": "p........|....|..."
   },
   {
    "name": "i_apb_psel",
    "wave": "0.1.....0|..1.|.0."
   },
   {
    "name": "i_apb_penable",
    "wave": "0..1....0|...1|.0."
   },
   {
    "name": "i_apb_pwrite",
    "wave": "0.1.....0|..1.|.0."
   },
   {
    "name": "i_apb_paddr",
    "wave": "x.=.....x|..=.|.x.",
    "data": [
     "data port",
     "0x0042"
    ]
   },
   {
    "name": "o_apb_pready",
    "wave": "0......10|....|10."
   },
   {
    "name": "o_apb_pslverr",
    "wave": "0........|....|10."
   }
  ]
 ],
 "head": {
  "text": "WF-015: transmit queue write over APB with a DMA request, then a refused access"
 },
 "foot": {
  "text": "The two clocks are asynchronous. The write to an address that is not word aligned gets PSLVERR and changes nothing."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-24. WF-015: transmit queue write over APB with a DMA request, then a refused access. Source: `figures/i3c_wf_apb_dma.json`.*

![WF-016: HDR exit pattern and target reset pattern](figures/i3c_wf_patterns.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "pattern",
    "wave": "=.......=.|==.=..............=...=.",
    "data": [
     "HDR exit pattern",
     "STOP",
     "S",
     "RSTACT",
     "target reset pattern",
     "Sr",
     "STOP"
    ]
   },
   {
    "name": "SCL",
    "wave": "0.......1.|.x.0..............1....."
   },
   {
    "name": "SDA",
    "wave": "10101010.1|0x.101010101010101.0..1."
   }
  ],
  [
   "Target",
   {
    "name": "SDA edges",
    "wave": "========.=|....==============......",
    "data": [
     "0",
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "0",
     "1",
     "2",
     "3",
     "4",
     "5",
     "6",
     "7",
     "8",
     "9",
     "10",
     "11",
     "12",
     "13",
     "14"
    ]
   },
   {
    "name": "exit seen",
    "wave": "0......1..|.0........1............."
   },
   {
    "name": "reset pattern seen",
    "wave": "0.........|......................1."
   },
   {
    "name": "o_ctrl_rst_per_req",
    "wave": "0.........|.......................1"
   }
  ]
 ],
 "head": {
  "text": "WF-016: HDR exit pattern and target reset pattern"
 },
 "foot": {
  "text": "SCL stays low during both patterns, and high from the end of the reset pattern to the STOP. The exit pattern has 4 SDA falling edges, the reset pattern 14 SDA edges. An event stays until SCL falls."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-25. WF-016: HDR exit pattern and target reset pattern. Source: `figures/i3c_wf_patterns.json`.*

The first edges of the target reset pattern are also an exit pattern, so the exit event is set at the fourth falling edge of SDA. It has no effect outside an HDR mode. Both events stay until the next falling edge of SCL. The reset pattern is seen at the STOP, after the repeated START. SCL stays high from the end of the pattern to the STOP: a clock pulse between the repeated START and the STOP would make another target ignore the pattern. As a target the IP also accepts one such pulse.

![WF-017: recovery when a target holds SDA low](figures/i3c_wf_bus_recovery.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=.=....|...==..=.",
    "data": [
     "SDA stuck",
     "pulses",
     "START",
     "STOP",
     "free"
    ]
   },
   {
    "name": "SCL",
    "wave": "1.01010|101.01..."
   },
   {
    "name": "SDA",
    "wave": "0......|.1.0..1.."
   }
  ],
  [
   "Pads of this IP",
   {
    "name": "o_pad_sda_oe",
    "wave": "0......|...1..0.."
   }
  ],
  [
   "Core",
   {
    "name": "command engine state",
    "wave": "=......|.......==",
    "data": [
     "RUN",
     "RESP",
     "IDLE"
    ]
   },
   {
    "name": "pulses sent",
    "wave": "=..=.=.|=.=......",
    "data": [
     "0",
     "1",
     "2",
     "7",
     "8"
    ]
   },
   {
    "name": "response push",
    "wave": "0......|.......10"
   }
  ]
 ],
 "head": {
  "text": "WF-017: recovery when a target holds SDA low"
 },
 "foot": {
  "text": "Cells show order, not time. Internal command 5. The IP sends SCL pulses until SDA is 1, then START and STOP."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-26. WF-017: recovery when a target holds SDA low. Source: `figures/i3c_wf_bus_recovery.json`.*

As built: when SDA was read as 0, the IP also drives 0 at the end of the SCL high phase. This holds the level until SCL falls, so the released line cannot look like a STOP.

![WF-018: the transmit queue is empty in the middle of a write](figures/i3c_wf_tx_underrun.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=.=.....=.|=.|..=..=",
    "data": [
     "D0",
     "T, stalled",
     "D7",
     "T, stalled",
     "STOP",
     "free"
    ]
   },
   {
    "name": "SCL",
    "wave": "010....101|0.|.101.."
   },
   {
    "name": "SDA",
    "wave": "1.0.....1.|0.|....1."
   }
  ],
  [
   "Core",
   {
    "name": "transmit words",
    "wave": "=.....=.=.|..|......",
    "data": [
     "0",
     "1",
     "0"
    ]
   },
   {
    "name": "sequencer state",
    "wave": "=.=.....=.|=.|..=..=",
    "data": [
     "DATA",
     "NINTH",
     "DATA",
     "NINTH",
     "STOP",
     "IDLE"
    ]
   },
   {
    "name": "stall timer runs",
    "wave": "0.1...0...|1.|0....."
   },
   {
    "name": "transmit queue push",
    "wave": "0....10...|..|......"
   },
   {
    "name": "response error",
    "wave": "=.........|..|.....=",
    "data": [
     "none",
     "0x6"
    ]
   }
  ]
 ],
 "head": {
  "text": "WF-018: the transmit queue is empty in the middle of a write"
 },
 "foot": {
  "text": "Cells show order, not time. SCL is held low in the parity bit. New data ends the stall; at the limit the transfer ends with an error."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-27. WF-018: the transmit queue is empty in the middle of a write. Source: `figures/i3c_wf_tx_underrun.json`.*

![WF-019: the receive queue is full during a read](figures/i3c_wf_rx_full.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=.=.......=.=.",
    "data": [
     "D0",
     "T = 1, SCL stalled",
     "D7",
     "D6"
    ]
   },
   {
    "name": "SCL",
    "wave": "010......10101"
   },
   {
    "name": "SDA",
    "wave": "1.........0.1."
   },
   {
    "name": "SDA driver",
    "wave": "=........==...",
    "data": [
     "target",
     "keeper",
     "target"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "receive queue full",
    "wave": "1......0.1...."
   },
   {
    "name": "sequencer state",
    "wave": "=.=.......=...",
    "data": [
     "DATA",
     "NINTH",
     "DATA"
    ]
   },
   {
    "name": "stall timer runs",
    "wave": "0.1....0......"
   },
   {
    "name": "receive queue pop",
    "wave": "0.....10......"
   },
   {
    "name": "receive queue push",
    "wave": "0.......10...."
   }
  ]
 ],
 "head": {
  "text": "WF-019: the receive queue is full during a read"
 },
 "foot": {
  "text": "Cells show order, not time. SCL is held low in the T bit until software reads one word. No data is lost."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-28. WF-019: the receive queue is full during a read. Source: `figures/i3c_wf_rx_full.json`.*

![WF-020: the new controller stays silent, the old one takes the role back](figures/i3c_wf_handoff_ce3.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=..=.=.|..=|.=.=.",
    "data": [
     "STOP",
     "overlap",
     "no START seen",
     "test",
     "take back",
     "7'h7E, W"
    ]
   },
   {
    "name": "SCL",
    "wave": "1......|...|...0."
   },
   {
    "name": "SDA",
    "wave": "01.....|..0|....."
   }
  ],
  [
   "Old controller",
   {
    "name": "role state",
    "wave": "=..=.=.|..=|.=...",
    "data": [
     "ACTIVE",
     "OVLP",
     "WATCH",
     "TEST",
     "ACTIVE"
    ]
   },
   {
    "name": "o_pad_scl_oe",
    "wave": "1....0.|...|.1..."
   },
   {
    "name": "o_pad_scl_hk_en",
    "wave": "1......|...|....."
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "1....0.|...|.1..."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "1.0....|..1|....."
   },
   {
    "name": "i3c_sc_int.ho_ce3",
    "wave": "0......|...|..1.."
   }
  ]
 ],
 "head": {
  "text": "WF-020: the new controller stays silent, the old one takes the role back"
 },
 "foot": {
  "text": "The High-Keeper of the old controller holds SCL. It pulls SDA low first and drives SCL only after a second wait (error type CE3)."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-29. WF-020: the new controller stays silent, the old one takes the role back. Source: `figures/i3c_wf_handoff_ce3.json`.*

![WF-021: a target wins the header of a queued command](figures/i3c_wf_ibi_collision.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "frame",
    "wave": "===..==.=.====..==.",
    "data": [
     "free",
     "S",
     "7E sent, 0x2A wins",
     "ACK",
     "MDB, T",
     "Sr",
     "7E W",
     "ACK",
     "Sr",
     "command data",
     "P",
     "free"
    ]
   },
   {
    "name": "SDA driver",
    "wave": "===..==.=..===..==.",
    "data": [
     "pull-up",
     "ctrl",
     "both",
     "ctrl",
     "target",
     "ctrl",
     "target",
     "ctrl",
     "shared",
     "ctrl",
     "pull-up"
    ]
   }
  ],
  [
   "Core",
   {
    "name": "command engine state",
    "wave": "==....=..==......==",
    "data": [
     "WAIT",
     "RUN",
     "SERVE",
     "WAIT",
     "RUN",
     "RESP",
     "IDLE"
    ]
   },
   {
    "name": "header lost",
    "wave": "0....10............"
   },
   {
    "name": "IBI queue push",
    "wave": "0.......10........."
   },
   {
    "name": "response push",
    "wave": "0................10"
   }
  ],
  [
   "Target",
   {
    "name": "request state",
    "wave": "==......==.........",
    "data": [
     "COND",
     "SENT",
     "DONE",
     "IDLE"
    ]
   }
  ]
 ],
 "head": {
  "text": "WF-021: a target wins the header of a queued command"
 },
 "foot": {
  "text": "Each cell is one byte or one bus event. The command starts again after the request is served."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-30. WF-021: a target wins the header of a queued command. Source: `figures/i3c_wf_ibi_collision.json`.*

![WF-022: mixed bus: a short SCL high time hides the clock from I2C devices](figures/i3c_wf_mixed_bus.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "phase",
    "wave": "=.=..=|=.=...=....=.",
    "data": [
     "START",
     "header bit",
     "...",
     "bit = 0",
     "bit = 1",
     "STOP",
     "free"
    ]
   },
   {
    "name": "SCL",
    "wave": "1.0.10|.101010.1...."
   },
   {
    "name": "SDA",
    "wave": "0.1...|0.1...0...1.."
   }
  ],
  [
   "SCL phase",
   {
    "name": "SCL time",
    "wave": "=.=.==|.======.=....",
    "data": [
     "long",
     "200 ns",
     "40 ns",
     "low",
     "40 ns",
     "low",
     "40 ns",
     "low",
     "40 ns",
     "low",
     "long"
    ]
   }
  ],
  [
   "I3C target",
   {
    "name": "SCL, filter off",
    "wave": "1.0.10|.101010.1...."
   }
  ],
  [
   "I2C device",
   {
    "name": "SCL after its filter",
    "wave": "1..0..|.........1..."
   }
  ]
 ],
 "head": {
  "text": "WF-022: mixed bus: a short SCL high time hides the clock from I2C devices"
 },
 "foot": {
  "text": "The I2C device has a 50 ns filter. It sees START and STOP but no clock pulse in between."
 },
 "config": {
  "hscale": 1
 }
}
```

*Figure 10-31. WF-022: mixed bus: a short SCL high time hides the clock from I2C devices. Source: `figures/i3c_wf_mixed_bus.json`.*

The next table gives the times with the reset values of the timing registers at 600 MHz. One cycle is 1.667 ns. Inputs are sampled on the rising edge of `i_clk_core` unless the row names SCL.

| Cycle / event | Input condition | State/action | Output condition |
|---|---|---|---|
| Pin to core | SCL or SDA changes at the pin | Two synchronizer flops and one edge flop | The edge is seen after 2 to 3 cycles |
| START | START request on a free bus | SDA low for `i3c_tm_start.cas` = 24 cycles (40.0 ns) | SCL falls; at least 38.4 ns is needed |
| Open-drain bit | Header or acknowledge | Low 120 cycles (200 ns), high 24 cycles (40.0 ns) | About 4.2 MHz |
| Push-pull bit | Data | Low 24 cycles, high 24 cycles | 12.5 MHz |
| SDA change by the controller | SCL output falls | Waits `i3c_tm_data.pp_hold` = 8 cycles (13.3 ns) | SDA changes while SCL is low |
| Data sampled by the controller | SCL output rises | Sampled at the end of the high time, moved by `i3c_tm_data.smp_dly` | The bit is valid 1 cycle later |
| Write acknowledge takeover | SDA sampled 0 after SCL rises | oe set at the third to fifth cycle after the rise at the pin | Controller drives 0 within 30 ns (PAD-07) |
| Target data | SCL falls at the pin | Output flop in the SCL domain | SDA at the pad within 12 ns (DP-005) |
| STOP | SCL high | SDA low for `i3c_tm_start.cbp` = 13 cycles (21.7 ns), then high (DEC-038) | SDA rises |
| Bus free | STOP sent | Counts `i3c_tm_free.free` = 300 cycles (500 ns) | A new START is allowed |
| Bus available | Both lines high | Target counts `i3c_tm_free.aval` = 600 cycles (1 us) | SDA is pulled low for a request |
| Bus idle | Both lines high | Target counts `i3c_tm_idle` = 200 ticks | Hot-Join request |
| Clock stall | Queue not ready in an allowed bit | SCL low for at most `i3c_tm_stall.limit` = 100 ticks | Transfer goes on, or error 0x6 |
| Handoff | STOP sent after GETACCCR | Overlap 120 cycles (200 ns), lock 600 cycles (1 us), test 100 ticks | Role changes, or CE3 |
| Interrupt | Event in CLK-CORE | Raw bit 1 cycle later, output 1 cycle after that | `o_int_hci` or `o_int_tgt` = 1 |

The high time of 40.0 ns is inside the 32 ns to 45 ns window of PAD-09 only if the difference between the rise and fall delay of the pad and the line stays below 5 ns. The integrator checks it.

### 10.4 Arbitration, buffering, and throughput

**Order of service in the controller.** A request of a target has priority over the next command. HCI commands and HDR-BT starts never compete, because a start is refused while the command queue is not empty. A target that asks without a pause could hold back the commands. Software stops it with the reject bits of the device table, after which the IP sends DISEC.

**Bus arbitration.** On an I3C bus the lowest address wins the header after a START. The IP repeats its command after a loss, without a new entry in the command queue. On an I2C bus the IP reports the loss, stops the queue and leaves the repeat to software.

**Queues.** A push and a pop in the same cycle are both accepted when the queue is neither full nor empty; the level does not change. A push into an empty queue can be read 3 cycles later. A push while full and a pop while empty are blocked, also when the other side is active in the same cycle.

**Backpressure.**

| Queue | Full or empty case | Reaction |
|---|---|---|
| Command | Full | An APB write is dropped without an error; software reads the free space first |
| Response | Full | The command engine waits in its response state and starts no new command |
| IBI | Too little space at the request | The request is refused |
| IBI | Full of data words during a payload | The open segment is closed with its status word, so software can read it; the next words wait. SCL stalls if the queue stays full |
| Transmit | Full at an APB write | The word is dropped without an error; the DMA threshold prevents this |
| Transmit | Empty in a transfer | SCL stall, then error 0x6 |
| Receive | Full in a transfer | SCL stall, then error 0x6 |
| Target transmit | Empty in a read | I3C: the target ends the read with T = 0. I2C: there is no T bit, so the target releases SDA and the controller reads 0xFF until it ends the read. Both report an underflow |
| Target receive | Full in a write | Bytes are dropped and an overflow is reported, because a target cannot delay the controller |

**Outstanding work.** One command is on the bus. The IP holds one more command in the load state, so the time between two commands is the bus free time and not the software latency.

**Throughput.** SDR moves one byte in 9 bits: at 12.5 MHz at most 11.1 Mbit/s. HDR-DDR moves 16 payload bits in 10 SCL periods: 20.0 Mbit/s. HDR-BT on one line moves 256 payload bits in 264 half periods within a block: 24.2 Mbit/s. Headers, checksum and STOP reduce these values. The fastest stream is about 3.0 Mbyte/s, or one 32-bit word in about 1.3 us. A threshold of 32 words therefore gives the DMA controller about 42 us to serve a request.

### 10.5 Memories and storage

Depths are the default parameter values.

| Storage ID | Kind | Depth x width | Ports | Read latency | Write mask | Reset/init | ECC/parity | Implementation |
|---|---|---|---|---|---|---|---|---|
| MEM-001 | Command queue | 16 x 64 | 1 write, 1 read | 1 cycle, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | Flop array |
| MEM-002 | Response queue | 16 x 32 | 1 write, 1 read | 1 cycle, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | Flop array |
| MEM-003 | IBI queue | 16 x 32 | 1 write, 1 read | 1 cycle, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | Flop array |
| MEM-004 | Transmit queue | 64 x 32 | 1 write, 1 read | 2 cycles, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | `PARA_MEM_TYPE`: flop array or macro |
| MEM-005 | Receive queue | 64 x 32 | 1 write, 1 read | 2 cycles, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | `PARA_MEM_TYPE` |
| MEM-006 | Target transmit queue | 64 x 32 | 1 write, 1 read | 2 cycles, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | `PARA_MEM_TYPE` |
| MEM-007 | Target receive queue | 64 x 32 | 1 write, 1 read | 2 cycles, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | `PARA_MEM_TYPE` |
| MEM-008 | Target message queue | 8 x 32 | 1 write, 1 read | 1 cycle, prefetched | None | Pointers only | SM-05 with `PARA_ASIL_TARGET` > 0 | Flop array |
| MEM-009 | Crossing FIFOs of CDC-003 and CDC-004 | 4 entries each | 1 write, 1 read, two clocks | Write: storing clock. Read: first word visible without a read command | None | Pointers only | None | Flops in m_i3c_tgt_cdc (receive) and m_i3c_tgt_core (transmit) (DEC-012, DEC-044) |
| MEM-010 | Device table and result table | 16 entries | Register block | 0 | None | Workbook values | None | Flops |

- **Collision:** the queue logic never reads and writes the same address in one cycle, because a word is read only after its write has completed. The macro needs no defined read-during-write result.
- **Validity:** the fill level decides which words are valid. Old content after reset is never read.
- **Invalid address:** not possible, because every depth is a power of two.
- **Code:** with `PARA_ASIL_TARGET` > 0 each stored word of MEM-001 to MEM-008 is wider by 8 bits (64-bit word) or 7 bits (32-bit word). The macro wrapper then stores 39 bits. Section 18.4 defines the code.
- **Macro:** m_i3c_mem is the only place where a macro is used. The wrapper needs one write port, one read port, one clock and a read latency of 1 cycle; the queue adds one output register.
- **Word order:** a queue reset clears the pointers and the prefetched word in one cycle and does not erase the array.
- **Reset of the IBI queue during an IBI:** `i3c_hc_rst.ibi` also drops the words that wait for the queue and the counts of the open segment. The next status word counts only the bytes stored after the reset, so status and data words stay aligned.

## 11. Register and programming model

### 11.1 CSR specification source

The workbook REF-010 is the only place that defines registers, fields, offsets, access types and reset values. This section names registers and fields but does not repeat those data.

| Item | Specification |
|---|---|
| CSR workbook file | [VLSIT_I3C_CONTROLLER_CSR.xlsx](VLSIT_I3C_CONTROLLER_CSR.xlsx), beside this file |
| Sheet used for this IP | `ASYNC_CSR`. The sheet `CSR` still holds the sample rows of the template and is not used |
| Workbook revision / date | 1.1 / 2026-12-27 |
| CSR generator | APB-CSR-Generator v3.7 or later (`https://github.com/nguyenquanicd/APB-CSR-Generator`), register event sideband on |
| CSR module name | `m_vlsit_csr_i3c` |
| Register prefix | `i3c` |
| IP version | 1.1 |
| Asynchronous | 1 |
| APB clock and register clock | CLK-APB drives `i_clk_apb`; CLK-CORE drives `i_clk_reg` |
| Source of `i_protect_en` and `i_slverr_en` | Constant tie-off: `i_protect_en` = 0, `i_slverr_en` = 1 (ASM-006) |

The registers form four groups:

| Group | Name pattern | Content |
|---|---|---|
| VLSIT common | `i3c_version`, `i3c_cap`, `i3c_config`, `i3c_pad_*`, `i3c_tm_*`, `i3c_bt_*`, `i3c_irq_*`, `i3c_dma_ctrl`, `i3c_sfty_*` | Build data, bus type, pads, timing, HDR-BT command, VLSIT events, safety settings and status |
| HCI | `i3c_hci_*`, `i3c_hc_*`, queue ports, `i3c_dat`, `i3c_dct_*` | Standard host controller interface in PIO mode |
| Target | `i3c_t_*` | Target role, also usable without the controller role |
| Extended capabilities | `i3c_id_*`, `i3c_mode_*`, `i3c_dbg_*`, `i3c_sc_*` | HCI capability list with the standby controller |

The HCI names are longer than the name limits of REF-008, so the workbook uses short names. The bit positions are those of REF-005, so an HCI driver works by offset.

| HCI name (REF-005) | Workbook register |
|---|---|
| HCI_VERSION | `i3c_hci_ver` |
| HC_CONTROL | `i3c_hc_ctrl` |
| CONTROLLER_DEVICE_ADDR | `i3c_hc_addr` |
| HC_CAPABILITIES | `i3c_hc_cap` |
| RESET_CONTROL | `i3c_hc_rst` |
| PRESENT_STATE | `i3c_hc_state` |
| INTR_STATUS | `i3c_hci_sts` |
| INTR_STATUS_ENABLE | `i3c_hci_sts_en` |
| INTR_SIGNAL_ENABLE | `i3c_hci_sig_en` |
| INTR_FORCE | `i3c_hci_frc` |
| DAT_SECTION_OFFSET | `i3c_dat_ofs` |
| DCT_SECTION_OFFSET | `i3c_dct_ofs` |
| RING_HEADERS_SECTION_OFFSET | `i3c_ring_ofs` |
| PIO_SECTION_OFFSET | `i3c_pio_ofs` |
| EXT_CAPS_SECTION_OFFSET | `i3c_ext_ofs` |
| INT_CTRL_CMDS_EN | `i3c_ctl_cmds` |
| IBI_NOTIFY_CTRL | `i3c_ibi_ntf` |
| COMMAND_QUEUE_PORT | `i3c_cmd_port` |
| RESPONSE_QUEUE_PORT | `i3c_resp_port` |
| XFER_DATA_PORT | `i3c_data_port` |
| IBI_PORT | `i3c_ibi_port` |
| QUEUE_THLD_CTRL | `i3c_que_thr` |
| DATA_BUFFER_THLD_CTRL | `i3c_buf_thr` |
| QUEUE_SIZE | `i3c_que_size` |
| ALT_QUEUE_SIZE | `i3c_alt_size` |
| PIO_INTR_STATUS | `i3c_pio_sts` |
| PIO_INTR_STATUS_ENABLE | `i3c_pio_sts_en` |
| PIO_INTR_SIGNAL_ENABLE | `i3c_pio_sig_en` |
| PIO_INTR_FORCE | `i3c_pio_frc` |
| PIO_CONTROL | `i3c_pio_ctrl` |
| Device Address Table, DWORD 0 | `i3c_dat` |
| Device Characteristic Table, DWORD 0 to 3 | `i3c_dct_ph`, `i3c_dct_pl`, `i3c_dct_ch`, `i3c_dct_da` |
| Hardware Identification, header to COMP_TYPE | `i3c_id_ext`, `i3c_id_vendor`, `i3c_id_ver`, `i3c_id_type` |
| Controller Config, header and register | `i3c_mode_ext`, `i3c_mode_cap` |
| Debug Specific, header | `i3c_dbg_ext` |
| QUEUE_STATUS_LEVEL | `i3c_dbg_que` |
| DATA_BUFFER_STATUS_LEVEL | `i3c_dbg_buf` |
| PRESENT_STATE_DEBUG | `i3c_dbg_state` |
| MX_ERROR_COUNTERS | `i3c_dbg_err` |
| Standby Controller Mode, header | `i3c_sc_ext` |
| STBY_CR_CONTROL | `i3c_sc_ctrl` |
| STBY_CR_DEVICE_ADDR | `i3c_sc_addr` |
| STBY_CR_CAPABILITIES | `i3c_sc_cap` |
| STBY_CR_STATUS | `i3c_sc_sts` |
| STBY_CR_DEVICE_CHAR | `i3c_sc_char` |
| STBY_CR_DEVICE_PID_LO | `i3c_sc_pid` |
| STBY_CR_INTR_STATUS | `i3c_sc_int` |
| STBY_CR_INTR_SIGNAL_ENABLE | `i3c_sc_int_en` |
| STBY_CR_INTR_FORCE | `i3c_sc_frc` |
| STBY_CR_CCC_CONFIG_GETCAPS | `i3c_sc_gcap` |
| STBY_CR_CCC_CONFIG_RSTACT_PARAMS | `i3c_sc_rsta` |
| End of the capability list | `i3c_end_ext` |

Workbook differences from REF-005:

- The registers for IBI data abort, scheduled commands, device context and the second word of the device address table are not built. Their addresses read 0, which REF-005 defines as not supported.
- Fields that REF-005 locks while the standby role is on stay writable, but a write has no effect until the next enable (DEC-009).
- The deep-sleep bit of the standby control register can be cleared by software, because the generator has no set-only type (DEC-009).

### 11.2 Software sequences

The IP has the register bus as its only software interface. Every table uses the register and field names of the workbook. M is mandatory for the shown path. O is optional, with its condition.

#### 11.2.1 Initialization

**Scope and prerequisites:** All configurations. The SoC supplies both clocks and resets.

**Limitations:** The core clock runs at 200 MHz or more for I3C at 12.5 MHz (ASM-002). `i3c_config`, `i3c_pad_ctrl` and the timing registers change only while the bus and the target are disabled. A build without a role reads 0 in `i3c_cap` for that role and skips its steps. IN06 to IN08 are mandatory on the controller path and IN09 on the target path.

<!-- FLOW-DIAGRAM:init_flow -->
![Initialization flow of m_i3c_top](figures/i3c_programming_flow.svg)

```json
{
  "title": "Initialization flow of m_i3c_top",
  "out_name": "i3c_programming_flow.drawio",
  "nodes": [
    {
      "id": "BEGIN",
      "kind": "start",
      "text": "Start"
    },
    {
      "id": "IN01",
      "kind": "step",
      "option": "M",
      "text": "Start clocks, release resets"
    },
    {
      "id": "IN02",
      "kind": "step",
      "option": "M",
      "text": "Identify the build"
    },
    {
      "id": "IN03",
      "kind": "step",
      "option": "M",
      "text": "Set version and bus type"
    },
    {
      "id": "IN04",
      "kind": "step",
      "option": "M",
      "text": "Set pads and timing"
    },
    {
      "id": "IN05",
      "kind": "decision",
      "option": "O",
      "text": "Is the controller role used?"
    },
    {
      "id": "IN06",
      "kind": "step",
      "option": "M",
      "text": "Fill the device table"
    },
    {
      "id": "IN07",
      "kind": "step",
      "option": "M",
      "text": "Set queues and interrupts"
    },
    {
      "id": "IN08",
      "kind": "step",
      "option": "M",
      "text": "Enable the bus"
    },
    {
      "id": "IN09",
      "kind": "step",
      "option": "M",
      "text": "Set identity, enable the target"
    },
    {
      "id": "IN10",
      "kind": "step",
      "option": "M",
      "text": "Check that the role is ready"
    },
    {
      "id": "FINISH",
      "kind": "end",
      "text": "Ready"
    }
  ],
  "edges": [
    {
      "src": "BEGIN",
      "dst": "IN01"
    },
    {
      "src": "IN01",
      "dst": "IN02"
    },
    {
      "src": "IN02",
      "dst": "IN03"
    },
    {
      "src": "IN03",
      "dst": "IN04"
    },
    {
      "src": "IN04",
      "dst": "IN05"
    },
    {
      "src": "IN05",
      "dst": "IN06",
      "label": "yes"
    },
    {
      "src": "IN05",
      "dst": "IN09",
      "label": "no"
    },
    {
      "src": "IN06",
      "dst": "IN07"
    },
    {
      "src": "IN07",
      "dst": "IN08"
    },
    {
      "src": "IN08",
      "dst": "IN10"
    },
    {
      "src": "IN09",
      "dst": "IN10"
    },
    {
      "src": "IN10",
      "dst": "FINISH"
    }
  ]
}
```

*Figure 11-1. Initialization flow of m_i3c_top. Source: `figures/i3c_programming_flow.drawio` (draw.io, VLSIT library, generated by `vlsit_flow_diagram.py`).*
<!-- /FLOW-DIAGRAM:init_flow -->

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| IN01 | Start clocks, release resets | M | Clock and reset pins | N/A: SoC controls | Both reset inputs are released with both clocks running. Both lines are released. |
| IN02 | Identify the build | M | APB4 read | Read `i3c_version.ver_major`, `i3c_version.ver_minor`, `i3c_cap` | Selects the driver path and the features that may be used. |
| IN03 | Set version and bus type | M | APB4 write | `i3c_config.ver_sel`, `i3c_config.bus_type` | Selects the protocol version, the pad drive and the filter rule. Read back `i3c_config.ver_eff`. |
| IN04 | Set pads and timing | M | APB4 write | `i3c_pad_ctrl`, `i3c_tm_tick.tick`, `i3c_tm_od`, `i3c_tm_pp`, other `i3c_tm_*` registers | Reset values are for a 600 MHz core clock. Every other frequency needs new values. |
| IN05 | Is the controller role used? | O | Driver decision | N/A: decision in software | Yes when this IP drives SCL after start-up. No for a target; go to IN09. |
| IN06 | Fill the device table | M | APB4 write | `i3c_dat.sa`, `i3c_dat.da`, `i3c_dat.i2c`, `i3c_dat.ibi_pl`, `i3c_dat.ibi_rej` | One entry for each known device. An entry with address 0 is not used. |
| IN07 | Set queues and interrupts | M | APB4 write | `i3c_que_thr`, `i3c_buf_thr`, `i3c_hci_sts_en`, `i3c_hci_sig_en`, `i3c_pio_sts_en`, `i3c_pio_sig_en` | Sets when software is called. |
| IN08 | Enable the bus | M | APB4 write | `i3c_hc_addr.addr`, `i3c_hc_addr.valid` = 1, `i3c_hc_ctrl.bus_en` = 1, `i3c_pio_ctrl.run` = 1 | The controller waits for the bus free time and then takes commands. Go to IN10. |
| IN09 | Set identity, enable the target | M | APB4 write | `i3c_t_addr`, `i3c_t_char`, `i3c_t_pidh`, `i3c_t_pidl`, `i3c_t_max`, then `i3c_t_ctrl.en` = 1 | The identity must be complete before the enable, because the bus can read it at once. |
| IN10 | Check that the role is ready | M | APB4 read, repeated | Controller: `i3c_hc_state.own` = 1. Target: `i3c_t_sts.act` = 1 | The IP follows the bus and accepts work. |

#### 11.2.2 Interrupt service

**Scope and prerequisites:** All configurations. The two outputs `o_int_hci` and `o_int_tgt` have separate handlers.

**Limitations:** Bits that show a queue level cannot be cleared by a write; they clear when the queue is served. In HCI registers a condition is recorded only when its status enable is 1, as REF-005 requires. In the VLSIT sets a condition is always recorded.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| IR01 | Enable the causes | M | APB4 write | `i3c_hci_sts_en`, `i3c_hci_sig_en`, `i3c_pio_sts_en`, `i3c_pio_sig_en`, `i3c_irq_en`; target: `i3c_t_irq_en` | Done once at initialization. |
| IR02 | Wait for the interrupt | M | Pin `o_int_hci` or `o_int_tgt` | N/A: the pin is a level | The level stays high until every enabled cause is cleared. |
| IR03 | Read the controller causes | O, for `o_int_hci` | APB4 read | `i3c_pio_sts`, `i3c_hci_sts`, `i3c_irq_sts`, `i3c_sc_int` | The four registers together show all causes. Skip `i3c_sc_int` without role handoff. |
| IR04 | Read the target causes | O, for `o_int_tgt` | APB4 read | `i3c_t_irq_sts` | One register shows all causes. |
| IR05 | Clear event causes | M | APB4 write | Write 1 to the bits read in `i3c_pio_sts`, `i3c_hci_sts`, `i3c_irq_raw`, `i3c_sc_int` or `i3c_t_irq_raw` | Clear before serving, so that an event during service raises the interrupt again. |
| IR06 | Serve the queues | M | APB4 read | `i3c_resp_port.data`, `i3c_ibi_port.data`, `i3c_data_port.data`; target: `i3c_t_msg`, `i3c_t_rx_port.data` | Reading below the threshold clears the level bits. |
| IR07 | Clear target level causes | O, after a target queue was served | APB4 write | `i3c_t_irq_raw.rxthr` = 1, `i3c_t_irq_raw.txthr` = 1 | These bits are set again while the condition is true, so they are cleared after the service. |

#### 11.2.3 Direct Memory Access (DMA) service

**Scope and prerequisites:** All configurations, when the SoC has a DMA controller with request and acknowledge pins. Channel settings belong to that controller and are not defined here.

**Limitations:** The IP is not a bus master (DEC-002): the DMA controller reads and writes the data ports over APB. One request stands for one burst of the threshold level. The words left at the end of a received message do not reach the threshold and raise no request; software reads them.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| DM01 | Set the burst size | M | APB4 write | `i3c_buf_thr.tx`, `i3c_buf_thr.rx`; target: `i3c_t_thr.tx`, `i3c_t_thr.rx` | The level equals the burst length of the DMA channel. |
| DM02 | Set up the DMA channel | M | DMA controller registers | N/A: register of another IP | Fixed port address, 32-bit words, burst length as in DM01. |
| DM03 | Enable the requests | M | APB4 write | `i3c_dma_ctrl.tx_en`, `i3c_dma_ctrl.rx_en`; target: `i3c_t_ctrl.tx_dma`, `i3c_t_ctrl.rx_dma` | The request rises when the queue passes the level. |
| DM04 | Move one burst | M | Pins `o_dma_*_req`, `i_dma_*_ack`; APB4 by the DMA controller | `i3c_data_port.data`; target: `i3c_t_tx_port.data`, `i3c_t_rx_port.data` | The acknowledge comes after the last APB access of the burst has completed. Then the level is correct and the request can rise again. |
| DM05 | Read the last words | O, when the length is not a multiple of the burst | APB4 read | `i3c_dbg_buf.rx`, `i3c_data_port.data`; target: `i3c_t_lvl.rx`, `i3c_t_rx_port.data` | Software first clears the DMA enable of that queue. |
| DM06 | Check the result | M | APB4 read | `i3c_resp_port.data`; target: `i3c_t_msg.err` | A DMA end does not show that the bus transfer was good. |

#### 11.2.4 Mode 1: I3C controller, address assignment and SDR transfers

**Scope and prerequisites:** `PARA_EN_CTRL` = 1, `i3c_config.bus_type` is not 0x0, initialization complete.

**Limitations:** Command descriptors follow REF-005 section 8.4 and REF-006 section 7.1. Only format 1 descriptors are accepted; the combo descriptor is not supported. Up to `PARA_DEV_NUM` devices. After an error the queue halts until it is resumed.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| MA01 | Choose dynamic addresses | M | APB4 write | `i3c_dat.da` of each free entry, `i3c_dct_ofs.tbl_idx` = 0x0 | One free address for each device that can answer. |
| MA02 | Reset old addresses | O, after a warm start | APB4 write | `i3c_cmd_port.data`: broadcast RSTDAA command | Removes addresses from an earlier session. |
| MA03 | Start the assignment | M | APB4 write | `i3c_cmd_port.data`: address assignment command, two writes | Runs ENTDAA for the number of devices in the command. |
| MA04 | Read the result | M | APB4 read | `i3c_resp_port.data`, `i3c_dct_ofs.tbl_idx`, `i3c_dct_ph`, `i3c_dct_pl`, `i3c_dct_ch`, `i3c_dct_da` | A refused address after the last device is the normal end when fewer devices were found. |
| MA05 | Set the device options | M | APB4 write | `i3c_dat.ibi_pl`, `i3c_dat.ibi_rej`, `i3c_dat.crr_rej` | Taken from the characteristics of the device, before its interrupts are enabled. |
| MA06 | Write transmit data | O, for a write | APB4 write | `i3c_data_port.data` | At least the start level, or the whole message when it is shorter. |
| MA07 | Queue the transfer | M | APB4 write | `i3c_cmd_port.data`: transfer command, two writes | The transfer starts when the bus is free. |
| MA08 | Read received data | O, for a read | APB4 read | `i3c_data_port.data` | During and after the transfer. |
| MA09 | Read the response | M | APB4 read | `i3c_resp_port.data` | Error code and moved length. On an error use section 11.2.10. |
| MA10 | Leave the mode | O, before a change of settings | APB4 write and read | `i3c_hc_ctrl.bus_en` = 0, then poll until it reads 0 | The running transfer ends first. |

#### 11.2.5 Mode 2: I2C controller

**Scope and prerequisites:** `PARA_EN_CTRL` = 1. The table shows a pure I2C bus. For an I2C device on an I3C bus, keep the I3C setting and start at MB02 with `i3c_hc_ctrl.i2c_dev` = 1. If `i3c_config.bus_type` declares a pure I3C bus (0x1), an I2C transfer is refused with error 0xA while `i2c_dev` is 0 (DEC-030).

**Limitations:** Command modes 0, 1 and 2 to 4 select Fm, Fm+ and Sm timing. On an I3C bus, I2C devices must not stretch SCL (REF-003 table 47). A 10-bit address is sent as a first address byte in the static address field and a second byte as data.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| MB01 | Select the bus | M | APB4 write | `i3c_config.bus_type` = 0x0, `i3c_pad_ctrl.fmp_drv`, `i3c_pad_ctrl.i2c_scl_pu`, `i3c_pad_ctrl.i2c_sda_pu`, `i3c_tm_fm`, `i3c_tm_fmp`, `i3c_tm_sm`, `i3c_tm_str.limit` | While the bus is disabled. |
| MB02 | Describe the device | M | APB4 write | `i3c_dat.i2c` = 1, `i3c_dat.sa` | No address assignment is needed. |
| MB03 | Enable the bus | M | APB4 write | `i3c_hc_ctrl.bus_en` = 1, `i3c_pio_ctrl.run` = 1 | The filter stays on and both lines are open drain. |
| MB04 | Write transmit data | O, for a write | APB4 write | `i3c_data_port.data` | Register address and data bytes of the device. |
| MB05 | Queue the transfer | M | APB4 write | `i3c_cmd_port.data`: transfer command, two writes | For a read after a register address, queue a write without STOP and then a read. |
| MB06 | Read data and response | M | APB4 read | `i3c_data_port.data`, `i3c_resp_port.data` | A refused address or data byte is reported in the error code. |
| MB07 | Handle a lost arbitration | O, with more than one controller | APB4 read and write | Read `i3c_irq_sts.arb_los`; write `i3c_irq_raw.arb_los` = 1, `i3c_hc_ctrl.resume` = 1, then queue the command again | The IP has already released both lines. |
| MB08 | Leave the mode | O | APB4 write and read | `i3c_hc_ctrl.bus_en` = 0, then poll until it reads 0 | Then the bus type may change. |

#### 11.2.6 Mode 3: HDR transfers as controller

**Scope and prerequisites:** `PARA_EN_HDR_DDR` or `PARA_EN_HDR_BT` = 1, effective version 1.1.1 or later, addresses assigned. The target reports the HDR mode in its capabilities.

**Limitations:** HDR-DDR uses the HCI command queue. HDR-BT uses dedicated registers (DEC-001) and shares the transmit and receive queues, so the command queue must be empty and stopped first. HDR-BT uses one data line, and the controller always drives SCL (DEC-004).

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| MC01 | Check the target | M | APB4 write and read | `i3c_cmd_port.data`: GETCAPS command; `i3c_data_port.data` | Tells the HDR modes and the CRC-32 support of the target. |
| MC02 | Queue an HDR-DDR transfer | O, for HDR-DDR | APB4 write | `i3c_cmd_port.data`: transfer command with the HDR-DDR mode | The IP sends the enter command, the words, the checksum and the exit pattern. Then use the response as in mode 1. |
| MC03 | Stop the command queue | O, for HDR-BT | APB4 write and read | `i3c_pio_ctrl.run` = 0; `i3c_dbg_que.cmd_free` equals the queue size; `i3c_dbg_state.xfer` = 0x0 | Keeps data of two transfers apart in the shared queues. |
| MC04 | Set the HDR-BT transfer | O, for HDR-BT | APB4 write | `i3c_bt_cmd`, `i3c_bt_len.len`, `i3c_bt_ctrl` with `start` = 0; `i3c_data_port.data` for a write | Header bytes, length, direction and checksum type. |
| MC05 | Start the HDR-BT transfer | O, for HDR-BT | APB4 write | `i3c_bt_ctrl.start` = 1 | The IP enters the mode, sends the header and moves the blocks. |
| MC06 | Check the HDR-BT result | O, for HDR-BT | APB4 read | `i3c_irq_sts.bt_done`, `i3c_irq_sts.bt_err`, `i3c_bt_sts.err`, `i3c_bt_sts.len`; `i3c_data_port.data` for a read | Data is valid only when the error field is 0x0. |
| MC07 | Run the command queue again | O, for HDR-BT | APB4 write | `i3c_irq_raw.bt_done` = 1, `i3c_irq_raw.bt_err` = 1, `i3c_pio_ctrl.run` = 1 | Normal commands continue. |

#### 11.2.7 Mode 4: target transfers

**Scope and prerequisites:** `PARA_EN_TGT` = 1, target enabled by the initialization.

**Limitations:** The target cannot delay the controller. Data that is not ready in time refuses the address, ends an I3C read, or returns 0xFF in an I2C read (DEC-005). One read message is armed at a time. Received bytes beyond the free queue space are lost and reported.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| MD01 | Wait for an address | M | APB4 read or `o_int_tgt` | `i3c_t_irq_sts.addr`, `i3c_t_addr.da_vld`, `i3c_t_addr.da` | The controller assigns the address. Not needed for I2C operation with `i3c_t_ctrl.i2c_en` = 1. |
| MD02 | Write read data | O, when the controller reads | APB4 write | `i3c_t_tx_port.data` | At least the first words, before the message is armed. |
| MD03 | Arm the read message | O, when the controller reads | APB4 write | `i3c_t_tx_msg.vt`, `i3c_t_tx_msg.len`, one write | From now on the target acknowledges a read. The last byte carries the end mark. |
| MD04 | Get the message entry | M | APB4 read or `o_int_tgt` | `i3c_t_irq_sts.msg`, `i3c_t_msg.valid`, `i3c_t_msg.type`, `i3c_t_msg.vt`, `i3c_t_msg.len`, `i3c_t_msg.err` | One entry for each finished message, in bus order. |
| MD05 | Read received data | O, for a write message | APB4 read | `i3c_t_rx_port.data`; for HDR also `i3c_t_cmd`, which holds the command bytes of the entry read last from `i3c_t_msg` (DEC-021) | Length divided by four, rounded up, gives the number of words. |
| MD06 | Follow setting changes | O, on a setting change | APB4 read | `i3c_t_irq_sts.ccc`, `i3c_t_irq_sts.group`, `i3c_t_max`, `i3c_t_sts`, `i3c_t_grp` | The IP has already answered the controller; software updates its copy. |
| MD07 | Leave the mode | O | APB4 read and write | Poll `i3c_t_sts.busy` = 0, then `i3c_t_ctrl.en` = 0 | The target ignores the bus. It must join again to be used: addresses, groups, limits, event enables and activity state of the bus are cleared, also when the bus is quiet while the target is off (DEC-052). |

#### 11.2.8 Mode 5: target requests

**Scope and prerequisites:** `PARA_EN_TGT` = 1. An in-band interrupt needs a dynamic address. A Hot-Join needs `PARA_EN_HOT_JOIN` = 1 and no address.

**Limitations:** A request is sent only when the controller allows it. The core clock must run. The payload is at most the mandatory byte and four more bytes. One request is pending at a time.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| ME01 | Join a running bus | O, without an address | APB4 write | `i3c_t_ctrl.hj_en` = 1 before `i3c_t_ctrl.en` = 1 | The IP sends the Hot-Join request after the bus idle time and repeats it after a refusal. |
| ME02 | Wait for the address | O, after a Hot-Join | APB4 read or `o_int_tgt` | `i3c_t_irq_sts.hj`, `i3c_t_irq_sts.addr` | The controller assigns the address after its acknowledge. |
| ME03 | Check the permission | M | APB4 read | `i3c_t_sts.ibi_on` = 1, `i3c_t_req_sts.pend` = 0 | The controller can disable requests at any time. |
| ME04 | Prepare the payload | O, when the characteristics announce data | APB4 write | `i3c_t_req_dat.data`, `i3c_t_gsts.pend` | Extra bytes and the pending interrupt number. |
| ME05 | Send the request | M | APB4 write | `i3c_t_req.mdb`, `i3c_t_req.plen`, `i3c_t_req.vt`, `i3c_t_req.type` = 0, `i3c_t_req.start` = 1 | The IP pulls SDA low when the bus is available, or takes part in the next header. |
| ME06 | Check the result | M | APB4 read or `o_int_tgt` | `i3c_t_irq_sts.req`, `i3c_t_req_sts.result` | A refused request may be sent again by software. |

#### 11.2.9 Mode 6: controller role handoff

**Scope and prerequisites:** `PARA_EN_HANDOFF` = 1, both devices have an address, effective version is the same in both devices.

**Limitations:** The register sequence follows REF-005 section 6.17. In this IP the standby settings are taken when `i3c_sc_ctrl.en` changes from 0x0 (DEC-009). A role request that is refused is not repeated by hardware.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| MF01 | Prepare the standby role | M | APB4 write | `i3c_sc_addr`, `i3c_sc_char`, `i3c_sc_pid`, `i3c_sc_gcap`, `i3c_sc_int_en`, then `i3c_sc_ctrl.en` | Done in both devices before the first handoff. |
| MF02 | Ask for the role | O, in the standby device | APB4 write | `i3c_sc_ctrl.crr_send` = 1 | The active controller sees the request in its in-band interrupt queue. |
| MF03 | Announce the devices | M, in the active device | APB4 write | `i3c_data_port.data`, `i3c_cmd_port.data`: DEFTGTS command | The new controller learns all addresses. |
| MF04 | Read the device list | M, in the standby device | APB4 read and write | `i3c_t_msg`, `i3c_t_rx_port.data`, then `i3c_sc_ctrl.dly_nak` = 1, `i3c_sc_ctrl.rx_nak` = 1, `i3c_sc_ctrl.acr_op` = 1 | The device refuses the role until these bits are clear. |
| MF05 | Give the role | M, in the active device | APB4 write | `i3c_sc_ctrl.acr_op` = 0, `i3c_cmd_port.data`: internal command 7 | The IP sends GETACCCR and overlaps SCL as in section 6.5.6. |
| MF06 | Check the old controller | M | APB4 read | `i3c_sc_int.ho_prim`, `i3c_sc_int.ho_rem`, `i3c_sc_int.ho_err`, `i3c_sc_int.ho_ce3` | `ho_ce3` means that the new controller was silent and this device has the role again. |
| MF07 | Check the new controller | M | APB4 read | `i3c_sc_int.acc_ok`, `i3c_hc_state.own` = 1 | Commands may be queued now. The IP keeps the role with `i3c_hc_ctrl.bus_en` = 0; from the first write of 1 the bit controls the role as usual (DEC-019). |

#### 11.2.10 Error recovery

**Scope and prerequisites:** All configurations. Entry when a response, a message entry or an interrupt reports an error.

**Limitations:** Recovery of a stuck SDA needs SCL to be free. If another device holds SCL low, only a reset of that device helps.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| ER01 | Read the error | M | APB4 read | `i3c_resp_port.data`; HDR-BT: `i3c_bt_sts.err`; target: `i3c_t_msg.err` | The error code selects the action. |
| ER02 | Drop unused data | O, when data is left | APB4 write | `i3c_hc_rst.tx` = 1, `i3c_hc_rst.rx` = 1, then poll until both read 0; target: `i3c_t_ctrl.tx_rst`, `i3c_t_ctrl.rx_rst` | Data of the failed transfer does not mix with the next one. |
| ER03 | Check the lines | M | APB4 read | `i3c_pad_sts.scl_in`, `i3c_pad_sts.sda_in` | Both are 1 on a free bus. |
| ER04 | Recover the bus | O, when SDA stays low | APB4 write | `i3c_hc_rst.cmd` = 1, then `i3c_cmd_port.data`: internal command 5 | The IP sends clock pulses until SDA is 1, then a START in the same SCL high phase and a STOP. |
| ER05 | Resume | O, for the controller | APB4 write | `i3c_hc_ctrl.resume` = 1 | The next command in the queue starts. |
| ER06 | Restart the controller | O, when the error stays | APB4 write | `i3c_hc_ctrl.abort` = 1, `i3c_hc_rst.soft` = 1, poll until it reads 0, then the initialization from IN06 | Timing, pad and device table settings are kept. |

#### 11.2.11 Safety start-up and test

**Scope and prerequisites:** `PARA_ASIL_TARGET` = 1 or 2; `i3c_sfty_cap.target` shows the value. Run it at every power-up after step IN04 of the initialization and before a role is enabled, unless a row says otherwise.

**Limitations:** A test error is accepted only with the key, on a free bus, with no transfer running and no command waiting. One test error is armed at a time. The alarm output becomes active during the test, so the SoC expects it. After the test of the lockstep (`sel` = 4 or 5) no reset is needed, because the error is added at the comparator.

| No. | Step | Option (M/O) | Interface | CSR | Description |
|---|---|---|---|---|---|
| SF01 | Read the mechanisms | M | APB4 read | `i3c_sfty_cap.mech`, `i3c_sfty_cap.target` | Bit positions are those of `i3c_sfty_en`. Test only what is present. |
| SF02 | Set the watchdog limit | M | APB4 write | `i3c_sfty_ctrl.wdg` | Unit 1024 core cycles. The reset value gives 1.33 ms at 600 MHz. The limit is above the longest legal pause, for example clock stretching. |
| SF03 | Enable the mechanisms | M | APB4 write | `i3c_sfty_en.mech` | Set all bits that `i3c_sfty_cap.mech` shows, and bit 8 when a queue overflow has to raise the alarm. The target bus checker (bit 5) follows the bus with the core clock: write 0 to bit 5 before the core clock stops while a target is on an active bus. After the lock this is not possible, so the core clock then has to keep running. |
| SF04 | Arm a test error | M | APB4 write | `i3c_sfty_inj`: `key` = 0x5A, `sel`, `grp`, `two`, `arm` = 1 | One write. `sel` names the mechanism: 1 APB code, 2 register copy, 3 queue code, 4 lockstep, 5 target lockstep, 6 bus checker, 7 pad monitor, 8 watchdog. |
| SF05 | Cause the event that uses it | O, for `sel` = 3, 6, 9, 10 and 11 | APB4 write, bus | Queue port, or a transfer | The queue code needs one queue word. The bus checker and the parity and CRC checkers need one transfer. |
| SF06 | Check the use | M | APB4 read, repeated with a time limit | `i3c_sfty_inj_sts.done` = 1, `i3c_sfty_inj_sts.refused` = 0 | `refused` = 1: wrong key or bus not free. Repeat SF04. |
| SF07 | Check the reaction | M | APB4 read and alarm input of the SoC | `i3c_sfty_sts`, for `sel` = 9 to 11 `i3c_t_msg.err` or the response error | The bit of the mechanism is 1 and `o_sfty_alarm` = 2'b10. No reaction is a fault of the mechanism. |
| SF08 | Clear the status | M | APB4 write | Write 1 to the bits read in `i3c_sfty_sts` | The alarm returns to 2'b01. Repeat from SF04 for the next mechanism. |
| SF09 | Lock | M | APB4 write | `i3c_sfty_ctrl.lock` = 1 | The lock, the watchdog limit and the enables stay until reset. Continue with IN05. |

**Reaction to an alarm in operation.** Read `i3c_sfty_sts` and `i3c_sfty_cnt.cor`. New commands are stopped while an enabled bit is set. For bits 0, 2 and 8: clear the bit, then use section 11.2.10. For bits 1, 3 to 7 the IP has also released both lines. Bits 1, 3 and 4 can stay set after a transient fault, because the two copies have different states; then reset the IP through `i_rst_n_core` and `i_rst_n_apb`.

### 11.3 CSR connection to the design

| Workbook register.field | Direction at the CSR | Design signal | Clock domain of the signal | Behavior notes |
|---|---|---|---|---|
| `i3c_version` | status in | Constant from m_vlsit_tie | Static | Both version fields are driven by library tie cells through `m_vlsit_tie` |
| `i3c_cap`, `i3c_t_cap`, `i3c_que_size`, `i3c_alt_size`, `i3c_hc_cap`, `i3c_sc_cap`, `i3c_*_ofs`, `i3c_*_ext` | status in | Constants from the parameters of section 8 | Static | A missing role reads as 0. `i3c_ext_ofs` skips the target block when `PARA_EN_TGT` = 0 |
| `i3c_config`, `i3c_pad_ctrl`, `i3c_tm_*` | control out | Settings of m_i3c_ctrl_bit, m_i3c_tgt_core and m_i3c_pad | CLK-CORE | Quasi-static. `i3c_config.ver_eff` takes a new value only while both roles are off (REQ-FUNC-009) |
| `i3c_pad_sts`, `i3c_dbg_state` | status in | Pad controls, synchronized lines, engine state | CLK-CORE | For debug and recovery |
| `i3c_hc_ctrl.bus_en` | hardware load | Enable of m_i3c_ctrl_cmd | CLK-CORE | After a software write of 0 the IP loads 1 until the running transfer has ended, then it loads 0 |
| `i3c_hc_ctrl.resume` | hardware load | Halt flag of m_i3c_ctrl_cmd | CLK-CORE | Set on an error response. The change from 1 to 0 is the resume request |
| `i3c_hc_addr`, `i3c_t_max`, `i3c_dct_ofs.tbl_idx` | hardware load | Address, length limits, table index | CLK-CORE | A load that is lost against a software write is repeated in the next cycle, so the last bus value is not lost |
| `i3c_hc_rst`, `i3c_t_ctrl.rx_rst`, `i3c_t_ctrl.tx_rst` | hardware load | Queue and engine resets | CLK-CORE | Hardware loads 0 when the reset is complete |
| `i3c_cmd_port`, `i3c_t_tx_port` | control out | Push of the command and target transmit queue | CLK-CORE | `o_reg_wr_en` with the port address pushes the field value one cycle later. The value is stable until the next write. The clear inputs are tied to 0 |
| `i3c_data_port` | hardware load | Push of the transmit queue, pop of the receive queue | CLK-CORE | The field always reloads the first receive word. After a write event the IP takes the written value and then loads the receive word again |
| `i3c_resp_port`, `i3c_ibi_port`, `i3c_t_rx_port`, `i3c_t_msg` | status in | First word of each queue | CLK-CORE | `o_reg_rd_en` with the port address removes the word. An empty queue gives 0 |
| `i3c_dat` | control out | Device table to m_i3c_ctrl_cmd | CLK-CORE | Bank of `PARA_DEV_NUM` entries; the top sets the bank parameter of the generated module |
| `i3c_dct_ph`, `i3c_dct_pl`, `i3c_dct_ch`, `i3c_dct_da` | status in | Result table in m_i3c_host | CLK-CORE | Banks of `PARA_DEV_NUM` entries. Hardware writes them during address assignment |
| `i3c_hci_sts`, `i3c_pio_sts` (events), `i3c_sc_int` | hardware load | Event pulses, gated by the status enable | CLK-CORE | The load value is the old value OR the new event, because a load replaces the whole field |
| `i3c_pio_sts` (levels) | status in | Queue thresholds, gated by the status enable | CLK-CORE | Clears when the queue is served |
| `i3c_irq_*`, `i3c_t_irq_*` | hardware load and control out | Event pulses, enables, injection | CLK-CORE | `sts` is raw AND enable. `o_int_hci` is the OR of the HCI, standby and `i3c_irq_sts` causes; `o_int_tgt` is the OR of `i3c_t_irq_sts`. Both are registered |
| `i3c_bt_ctrl`, `i3c_bt_cmd`, `i3c_bt_len`, `i3c_bt_sts` | control out, status in | Command interface of m_i3c_ctrl_hdr | CLK-CORE | `start` and `abort` are cleared by hardware when they are taken |
| `i3c_t_addr`, `i3c_t_char`, `i3c_t_pidh`, `i3c_t_pidl`, `i3c_t_speed` | control out, status in | Identity of the target engines | CLK-CORE to CLK-SCL | Quasi-static, CDC-006. Banks of `PARA_VTGT_NUM` entries. The assigned address comes back through CDC-005 |
| `i3c_t_grp` | status in | Group addresses of m_i3c_tgt_ccc | CLK-SCL to CLK-CORE | Copied to CLK-CORE by the IP after the event toggle. The bank has `PARA_GRP_NUM` x `PARA_VTGT_NUM` entries, at least 1; unused entries read 0 |
| `i3c_t_gsts` | control out | Status answer | CLK-CORE to CLK-SCL | May change at any time. It is sent through the crossing FIFO of CDC-004 as an update word, so a byte is never torn |
| `i3c_t_req`, `i3c_t_req_dat`, `i3c_t_req_sts` | control out, status in | Request logic of m_i3c_tgt_core | CLK-CORE | `start` and `cancel` are cleared by hardware |
| `i3c_t_rst.per_req` | hardware load | `o_ctrl_rst_per_req` | CLK-CORE | Set by the target reset pattern, cleared by software |
| `i3c_sc_*` settings | control out | Identity and options of the standby role | CLK-CORE to CLK-SCL | Sampled when `i3c_sc_ctrl.en` changes from 0x0 (DEC-009). While it is not 0x0 they replace the entry 0 identity of the target block |
| `i3c_sfty_cap`, `i3c_sfty_inj_sts`, `i3c_sfty_cnt` | status in | Constants and state of m_i3c_sfty_mon | CLK-CORE | Read as 0 with `PARA_ASIL_TARGET` = 0, except `i3c_sfty_cnt` |
| `i3c_sfty_ctrl`, `i3c_sfty_en` | hardware load | Settings of m_i3c_sfty_mon | CLK-CORE | After the lock hardware loads the held value in every cycle, so a software write has no effect |
| `i3c_sfty_sts` | hardware load | Errors and events | CLK-CORE | Set by hardware, cleared by software writing 1. A new error in the cycle of the clear wins. Bits 8 and 10 work in every build |
| `i3c_sfty_inj` | control out, hardware load | Test error | CLK-CORE | `arm` is cleared by hardware when the request has been judged |

In one cycle a software write to an `rwi` field wins over a hardware load; the IP repeats the load. The generated register block itself gives the hardware load priority, so the IP holds the load back in the cycle of a write event to that register (DEC-016). A hardware load to a `w1c` field wins over a software clear, so a new event is kept. The fields of one register that are not named here follow the rule of their group.

### 11.4 APB access behavior of the CSR

| Case | Behavior |
|---|---|
| Normal read or write | The access crosses to CLK-CORE and back, so the number of wait states depends on the clock ratio. Software waits for PREADY |
| Core clock stopped | The access does not complete. The SoC keeps `i_clk_core` running while it uses the registers |
| Write with PSTRB not all ones | PSLVERR, no change |
| Address not word aligned | PSLVERR, no change |
| Aligned address that is not a register | OKAY; a read returns 0 and a write is ignored |
| Non-secure access (PPROT[1] = 1) | Accepted, because `i_protect_en` = 0 |
| Read of a `wo` field | Returns 0 |
| Reserved bits | Read as 0; a write is ignored |
| Reset | Registers take the reset value of the workbook. Assertion is asynchronous; release is synchronous to each clock |

## 12. Error handling and recovery

| Error ID | Detection condition | Observable response/status | Interrupt | Clear/recovery | Reset behavior |
|---|---|---|---|---|---|
| ERR-001 | APB write without all strobes, or an address that is not word aligned | PSLVERR = 1; no register changes | None | Software repeats a correct access | None |
| ERR-002 | Write to a full queue port or read of an empty one | The word is dropped, or 0 is returned; `i3c_sfty_sts.ovf` or `i3c_sfty_sts.unf` is set in every build | None; alarm for `ovf` when it is enabled | Software reads the fill level first | Queues empty |
| ERR-003 | I3C address or I2C address not acknowledged | Response error 0x5 | `i3c_pio_sts.xfr_err` | STOP is sent; the queue halts until `i3c_hc_ctrl.resume`. The retry count of the device table is used first | Halt cleared |
| ERR-004 | I2C data byte not acknowledged | Response error 0x9 | `xfr_err` | As ERR-003 | Halt cleared |
| ERR-005 | Broadcast header 7'h7E not acknowledged (CE2) | Response error 0x4; count in `i3c_dbg_err.ce2` | `xfr_err` | The IP sends the HDR exit pattern and STOP | Counter 0 |
| ERR-006 | Unexpected format in a common command (CE0), or SDA read back differs from the driven value (CE1) | Response error 0x3 | `xfr_err` | The IP releases SDA and sends STOP; software retries | Halt cleared |
| ERR-007 | Queue empty or full for longer than `i3c_tm_stall.limit` | Response error 0x6 | `xfr_err` | The transfer ends with STOP; software resets the data queue | Halt cleared |
| ERR-008 | Target ends a read early and the command does not allow it | Response error 0x7, moved length | `xfr_err` | Software decides on a retry | Halt cleared |
| ERR-009 | HDR checksum wrong / HDR parity wrong | Response error 0x1 / 0x2, or `i3c_bt_sts.err` | `xfr_err` or `i3c_irq_raw.bt_err` | Exit pattern and STOP; the data in the queue is not valid | Status 0 |
| ERR-010 | Command not supported, or not in the effective version | Response error 0xA; nothing is sent | `xfr_err`, `i3c_irq_raw.ver_err` | Software corrects the command | Halt cleared |
| ERR-011 | I2C arbitration lost | Response error 0x9 | `xfr_err`, `i3c_irq_raw.arb_los` | Both lines released in the same bit; software queues the command again | Lines released |
| ERR-012 | SCL held low by another device for longer than `i3c_tm_str.limit` | Response error 0x8 | `xfr_err`, `i3c_irq_raw.str_to` | Both lines released; no STOP is possible while SCL is low | Lines released |
| ERR-013 | Software abort | Response error 0x8 | `i3c_pio_sts.xfr_abt` | The transfer ends at the next legal point with STOP | Abort cleared |
| ERR-014 | New controller is silent after a handoff (CE3) | `i3c_hc_state.own` = 1 again | `i3c_sc_int.ho_ce3` | Test of section 6.5.6; the IP is active again | Role from settings |
| ERR-015 | HDR-BT start while the command queue is not empty | `i3c_bt_sts.err` = 0x9; nothing is sent | `bt_err` | Software stops the queue first (section 11.2.6) | Status 0 |
| ERR-016 | SDA stays low on a free bus | `i3c_pad_sts.sda_in` = 0 | None | Bus recovery, internal command 5 | None |
| ERR-017 | Target: near miss of 7'h7E (TE0), or parity error in a command code (TE1) | The target ignores the bus until the HDR exit pattern | `i3c_t_irq_raw.par` for TE1 | Exit pattern from the controller | Detector off |
| ERR-018 | Target: parity error in a data byte (TE2) | `i3c_t_msg.err` = 0x1; the rest of the message is dropped | `i3c_t_irq_raw.par` | Next START, repeated START or STOP | Status 0 |
| ERR-019 | Target: errors in address assignment (TE3, TE4), or an illegal command format (TE5) | Not acknowledged; no change of the address | None | Next header or STOP | No address |
| ERR-020 | Target: HDR checksum error | `i3c_t_msg.err` = 0x2 | `i3c_t_irq_raw.crc` | Next HDR restart or exit pattern | Status 0 |
| ERR-021 | Target: receive queue full / transmit data missing | `i3c_t_msg.err` = 0x3 / 0x4 | `i3c_t_irq_raw.ovf` / `unf` | Bytes are dropped / an I3C read ends early, an I2C read returns 0xFF | Queues empty |
| ERR-022 | Target request refused or cancelled | `i3c_t_req_sts.result` = 0x2, 0x3 or 0x5 | `i3c_t_irq_raw.req` | Software sends the request again when it is allowed | Status 0 |
| ERR-023 | Wrong APB code (SM-03) | `i3c_sfty_sts.apb`; the transfer completes | Alarm | Software repeats the write or read, then clears the bit | Status 0 |
| ERR-024 | Difference between the settings copies, or access seen by one copy only (SM-04B) | `i3c_sfty_sts.csr` | Alarm; stop; lines released | Clear; if the bit returns, reset the IP | Copies equal |
| ERR-025 | One wrong bit in a queue word (SM-05) | The word is corrected; `i3c_sfty_sts.cor`, `i3c_sfty_cnt.cor` | None | Clear; software watches the count | Count 0 |
| ERR-026 | Two wrong bits or a wrong index in a queue word (SM-05) | `i3c_sfty_sts.ecc` | Alarm; stop | Reset the queue, repeat the transfer | Queues empty |
| ERR-027 | Difference in the lockstep (SM-06, SM-07) | `i3c_sfty_sts.lck` or `i3c_sfty_sts.tlk` | Alarm; stop; lines released | Clear; if the bit returns, reset the IP | Copies equal |
| ERR-028 | Target traffic does not match the bus (SM-08A, SM-08B) | `i3c_sfty_sts.chk` | Alarm; stop; lines released | Drop the last message, clear | Checker waits for a STOP |
| ERR-029 | Line level differs from the driven level, or drive outside the role (SM-09) | `i3c_sfty_sts.pad` | Alarm; stop; lines released | Clear; test the lines through `i3c_pad_sts` | Lines released |
| ERR-030 | No progress of a transfer, request or handoff (SM-10) | `i3c_sfty_sts.wdg` | Alarm; stop; lines released | Clear, then section 11.2.10 | Timers 0 |

- **Controller:** the first error of a transfer decides the error code. Later errors of the same transfer are ignored. If two errors are found in the same cycle, the order of precedence is abort, stretch time-out, arbitration loss, checksum, parity, then all others.
- **Retry:** hardware repeats only a refused address, as often as the device table allows, and a command whose header was lost to a target. Everything else is repeated by software.
- **Drain:** after an error the IP does not empty the data queues. Software resets them before it resumes, as in section 11.2.10.
- **Target:** an error never stops the target. It waits for the next event that the protocol defines as a restart point.
- **Not checked:** with `PARA_ASIL_TARGET` = 0 the queues have no parity and no error correction code (section 18). TE6 and the dead bus recovery are optional in REF-003 and are not built.
- **Fatal conditions:** none without the safety mechanisms. A lasting difference of the lockstep needs a hardware reset (section 11.2.11). Every state machine returns to its idle state through STOP, time-out, software reset or hardware reset.

## 13. Performance, power, and area

No cell library has been chosen, so area and power have no hard limits yet. The numbers marked "estimate" were counted from the storage and state of this specification. Nothing has been synthesized.

| Metric ID | Metric | Target / limit | Conditions | Measurement method | Hard / goal |
|---|---|---|---|---|---|
| PPA-001 | Maximum frequency | 600 MHz for CLK-CORE and CLK-APB; 12.9 MHz for the pin clocks | All configurations, slow corner of the chosen library | STA with the constraints of section 17.1 | Hard |
| PPA-002 | Area | Estimate for CFG-FULL: about 10500 storage flops in the queues, 4000 in the registers and 1500 in the engines | Flop arrays (`PARA_MEM_TYPE` = 0), default sizes | Cell area after synthesis | Goal: at most 20 percent above the flop estimate |
| PPA-003 | Dynamic power | Data flops of idle queues and engines do not toggle; one clock enable per storage word | Bus idle, core clock running | Gate-level activity | Goal |
| PERF-001 | Payload rate, I3C SDR | At most 11.1 Mbit/s at 12.5 MHz | Long write, queue never empty | Simulation | Hard |
| PERF-002 | Payload rate, HDR-DDR / HDR-BT | At most 20.0 / 24.2 Mbit/s at 12.5 MHz | Long transfer | Simulation | Hard |
| PERF-003 | Command to START | At most 20 core cycles | Bus free, command queue empty before | Simulation | Hard |
| PERF-004 | Target read data after SCL falls | At most 12 ns at the pad | Pads as in section 6.5.8 | STA | Hard |

### 13.1 Frequency and combinational logic depth targets

The user set the limit as a number of gates: fewer than 16 between two flops. The usable time assumes 0.30 ns for clock-to-Q, setup and uncertainty (ASM-003). At 600 MHz this leaves about 1.37 ns, or about 91 ps for each of 15 gates and about 86 ps for each of 16 gates.

| Target ID | Clock domain | Target frequency (period) | Hard / goal | Usable logic time per stage | Maximum combinational depth per register-to-register stage | Input and output logic budget | Technology basis | Source |
|---|---|---|---|---|---|---|---|---|
| FREQ-001 | CLK-CORE | 600 MHz (1.667 ns) | Hard | 1.37 ns | 15 gates; 16 accepted (DEC-037) | Outputs registered; at most 2 gates to a pad control | Technology independent, gate count | user answer 2026-12-23 |
| FREQ-002 | CLK-APB | 600 MHz (1.667 ns) | Hard | 1.37 ns | 15 gates | 50 percent of the period outside the IP | Technology independent, gate count | user answer 2026-12-23 |
| FREQ-003 | CLK-SCL | 12.9 MHz, both edges, 24 ns shortest half period | Hard | 12 ns from SCL falling to SDA, including pads | 15 gates | Read data path of DP-005 | Technology independent, gate count | REF-003 table 50; user answer 2026-12-23 |
| FREQ-004 | CLK-SDA | 12.9 MHz, 24 ns shortest interval | Hard | 24 ns | 15 gates | None | Technology independent, gate count | REF-003 table 50; ASM-004 |

### 13.2 Deep combinational paths and architecture decisions

The depths in the table are estimates in 2-input gate levels, made from the structure before the RTL.

**Measured on the RTL (2026-12-24).** The complete top was mapped with yosys and ABC to 2-input gates and 2-to-1 multiplexers, with four optimization recipes. This is a gate count, not a timing result; no cell library was used.

| Configuration | Result |
|---|---|
| Default parameters | Two recipes bring every path of all clock domains to 15 gates or fewer (17140 register inputs). The other two leave paths at 16 gates. |
| Largest parameters (32 devices, 4 virtual targets, queues of 64 to 256 words) | One recipe brings every path of all clock domains to 15 gates or fewer (55576 register inputs). The other three leave paths at 16 or 17 gates. |

The table is the measurement of 2026-12-24, before the top became structural (DEC-034). The RTL of 2026-12-25 is proven equivalent to that RTL at both parameter sets, so these gate networks are valid for it as well. A new run on that RTL (2026-12-25) starts from another cell order and gives slightly different results: the best recipe leaves 2 of 17140 register inputs at 16 gates at the default parameters and 40 of 55576 at the largest. With the best of the four recipes for each register input, the default build has 15 gates at most, and the largest has two inputs at 16 (one bit of the sent-byte counter in m_i3c_tgt_core and the SDA enable request in m_i3c_ctrl_bit). The limit is met without margin; synthesis with the target library decides.

**After the fixes of BUG-025 to BUG-027 (2026-12-26).** The default parameters were measured again with the same four recipes. The best recipe leaves 2 register inputs at 16 gates and brings all others to 15 or fewer; two recipes have a maximum of 16 on more inputs, and one has a maximum of 17. One register, the read pointer of the command queue, stays at 16 gates with every recipe. This path ran at 15 to 16 gates before the fixes too. The largest parameters were not measured again. The user accepted 16 gates in CLK-CORE on 2026-12-26 (DEC-037), so the best recipe meets the limit.

**With the safety mechanisms (2026-12-28).** The default queue sizes were measured with the same four recipes. With `PARA_ASIL_TARGET` = 0 one recipe brings every register input to 15 gates or fewer. With `PARA_ASIL_TARGET` = 2 (29089 register inputs), the best of the four recipes for each register input leaves 108 inputs at 16 gates and 10 at 17. One of the 10 was in m_i3c_sfty_mon and has a further register stage since then; this change was not measured again. The other 9 are in m_i3c_ctrl_bit, m_i3c_ctrl_cmd and m_i3c_tgt_core and in the copies of m_i3c_ctrl_bit. The mapping of these paths differs from the run with value 0, so synthesis with the target library has to show whether they meet 600 MHz. `PARA_ASIL_TARGET` = 1 was not measured.

There is no margin at 15 gates, so synthesis with the target library has to confirm FREQ-001 to FREQ-004.

| Path ID | Block / function | Start register -> end register | Estimated depth (method) | Target | Decision | Latency or interface impact | Requirement |
|---|---|---|---|---|---|---|---|
| DP-001 | Bit engine, long bus timers up to 50 ms | Timer -> state | More than 25 for a 25-bit count and compare | FREQ-001 | Split: a 10-bit prescaler makes a 1 us tick, a 16-bit counter counts ticks, and the zero flag is registered | Timer error up to 1 us, always on the long side | REQ-CLK-002 |
| DP-002 | Bit engine, SCL phase counter | Counter -> SCL request | About 9 (12-bit down counter, registered zero flag) | FREQ-001 | Meets target | Flag is computed one cycle early | REQ-CLK-002 |
| DP-003 | Host logic, match of an incoming address against 32 table entries | Table -> match index | About 18 (7-bit compare, 32-input priority) | FREQ-001 | Split: registered compare, then registered priority encode | 2 cycles, hidden inside the ninth SCL bit | REQ-CLK-002 |
| DP-004 | HDR-BT, CRC-32 over 8 bits per cycle | CRC -> CRC | About 8 (XOR tree) | FREQ-001 | Meets target; one byte arrives per 320 ns | None | REQ-CLK-002 |
| DP-005 | Target read data, SCL falling to SDA pad | SCL pad -> SDA pad | 3 gates after the flop | FREQ-003 | Data is loaded into the output flop one bit early. Budget: input pad 2.0 ns, clock tree 1.5 ns, flop and merge 1.0 ns, output pad 5.0 ns, margin 2.5 ns, total 12.0 ns (ASM-005) | Byte must be ready one bit early | REQ-IF-010 |
| DP-006 | Target address match for up to 21 addresses (static, 4 dynamic, 4 x 4 group) | Shift register -> acknowledge | About 10 (7-bit compare, OR tree) | FREQ-003 | Meets target within the half period before the acknowledge | None | REQ-FUNC-008 |
| DP-007 | Queues, pointer compare and threshold | Pointer -> request | About 10 (9-bit subtract) | FREQ-001 | Fill level is a registered up/down counter; the compare is registered | Threshold flags are 1 cycle late | REQ-CLK-002 |
| DP-008 | Data queue in a flop array, 256 words | Read pointer -> data | About 16 (256-to-1 multiplexer) | FREQ-001 | Split: 16-to-1 stage, register, 16-to-1 stage; one prefetched word at the output | 2 cycles, hidden by the prefetch | REQ-CLK-002 |
| DP-009 | Register block, read multiplexer over 197 words (297 at the largest parameters), and write address decoder | Stored address -> read data, write enables | About 14 (default) to 16 (largest): address decode 5, AND-OR tree 9 to 11 | FREQ-001 | Measured: 15 gates in the best recipe, 16 in others, at the largest parameters. The path has two core periods, because the request passes two synchronizer flops after the address is stable (DEC-032, assertion X7) | None | REQ-CLK-002 |

## 14. RTL implementation contract

### 14.1 Required coding baseline

REF-008 is the mandatory coding rule. No exception to it is planned. The points below are the ones that matter most for this IP.

- One module per `.sv` file, with the same name. The hierarchy is that of section 14.2.
- Ports are `input wire` and `output logic`. Names follow the prefixes `i_`, `o_`, `w_`, `reg_`, `PARA_`, `LPARA_` and `ENUM_ST_`.
- State uses `always_ff` with one clock for each process. Next-state logic is in a separate `always_comb` with a default for every output.
- **No latches** (REQ-RTL-001). A value that must be held uses a flop with an enable, or a library synchronizer.
- XOR, multiplexer and wait gate cells on pad controls, and clock multiplexers, are library cells (`VLSIT_CELL_XOR2`, `VLSIT_CELL_AND2`, `VLSIT_CELL_NAND3`, `VLSIT_CELL_BUF`, `VLSIT_CELL_MUX2`, `VLSIT_CELL_CKMUX2`), instantiated only in m_i3c_pad. They are never written as RTL expressions, so that synthesis cannot restructure them.
- Synchronizers are the library module `m_vlsit_afifo_cell_sync`. The two crossing FIFOs are written in m_i3c_tgt_core and use that synchronizer for their Gray pointers (DEC-012). A value that crosses a clock domain comes directly from a flop.
- Flops on the falling edge of SCL are allowed only in m_i3c_tgt_sdr, m_i3c_tgt_ccc, m_i3c_tgt_hdr and m_i3c_pad. No process uses both edges; a double-rate output uses two flops and one XOR cell (PAD-03).
- Assertions and test code stay outside the RTL files.
- Lint findings are fixed in the RTL. A waiver is not accepted as a fix; if a finding cannot be removed, the reason is reported.

### 14.2 RTL hierarchy

The hierarchy has 17 modules written for this IP, one generated register block and four library modules (DEC-007, DEC-040). m_i3c_top is a structural top: it has ports, parameters, nets and named instances only (DEC-034, REF-008 HIE-02). The parameter checks are in m_i3c_host. The interrupt outputs are in m_i3c_host, and the scan clock multiplexers are in m_i3c_pad. The last column links the module specifications.

| Module | Responsibility | Parent / instance | Clock/reset domains | Interface | Source | Module specification |
|---|---|---|---|---|---|---|
| m_i3c_top | IP top, structural: connections only (DEC-034) | None | All | Section 6.2 | top | N/A: this file |
| m_vlsit_csr_i3c | Registers and APB to core crossing | m_i3c_top/u_csr | CLK-APB, CLK-CORE | APB4, fields | generated | N/A: CSR workbook |
| m_i3c_host | HCI queue ports, thresholds, device tables, HDR-BT command, DMA; separate because it serves both roles | m_i3c_top/u_host | CLK-CORE | Fields, queues | new | [M01](modules/M01_m_i3c_host.md) |
| m_i3c_fifo | Synchronous queue with fill level and prefetch; separate because it is used 8 times | m_i3c_host/u_fifo_* | CLK-CORE | Push and pop | new | [M02](modules/M02_m_i3c_fifo.md) |
| m_i3c_mem | Flop array or SRAM macro; separate as technology boundary | m_i3c_fifo/u_mem | CLK-CORE | One write, one read port | new | [M03](modules/M03_m_i3c_mem.md) |
| m_i3c_ctrl_cmd | Command engine; separate because of its state machine and size | m_i3c_top/u_ctrl_cmd | CLK-CORE | Queues, bit requests | new | [M04](modules/M04_m_i3c_ctrl_cmd.md) |
| m_i3c_ctrl_bit | Bit engine and bus timers; separate because it is the timing-critical state machine | m_i3c_top/u_ctrl_bit | CLK-CORE | Bit requests, pad requests | new | [M05](modules/M05_m_i3c_ctrl_bit.md) |
| m_i3c_ctrl_hdr | Controller HDR framing and CRC; separate because it is optional | m_i3c_top/u_ctrl_hdr | CLK-CORE | Byte stream | new | [M06](modules/M06_m_i3c_ctrl_hdr.md) |
| m_i3c_tgt_sdr | Target SDR engine and, as a function block, the bus event detector; separate because it runs without the core clock | m_i3c_top/u_tgt_sdr | CLK-SCL, CLK-SDA | Pins, bytes, event toggles | new | [M07](modules/M07_m_i3c_tgt_sdr.md) |
| m_i3c_tgt_ccc | Target CCC and DAA; separate because of its size | m_i3c_top/u_tgt_ccc | CLK-SCL | Bytes, addresses | new | [M08](modules/M08_m_i3c_tgt_ccc.md) |
| m_i3c_tgt_hdr | Target HDR; separate because it is optional | m_i3c_top/u_tgt_hdr | CLK-SCL | Pins, bytes | new | [M09](modules/M09_m_i3c_tgt_hdr.md) |
| m_i3c_tgt_core | Target requests, timers and queue side of the target; one clock, so that it can run in lockstep | m_i3c_top/u_tgt_core | CLK-CORE | Queues, toggles | new | [M10](modules/M10_m_i3c_tgt_core.md) |
| m_i3c_pad | Pad stage; separate because all contention rules are proved here | m_i3c_top/u_pad | CLK-CORE, CLK-SCL | Pad pins | new | [M11](modules/M11_m_i3c_pad.md) |
| m_i3c_tgt_cdc | Crossing between the target engines and the target core side; separate because every synchronizer has to be outside the lockstep (DEC-044) | m_i3c_top/u_tgt_cdc | CLK-CORE, CLK-SCL | Bytes, toggles | new | [M12](modules/M12_m_i3c_tgt_cdc.md) |
| m_i3c_sfty_ecc | Code generator and checker; separate because it is used by the queues and the APB code | m_i3c_fifo, m_i3c_sfty_mon | None, combinational | Word and code | new | [M13](modules/M13_m_i3c_sfty_ecc.md) |
| m_i3c_sfty_dcls | Lockstep copy with comparators; separate because it is a redundant element with one clock | m_i3c_top/u_sfty_dcls | CLK-CORE | Delayed inputs, compared outputs | structural | [M14](modules/M14_m_i3c_sfty_dcls.md) |
| m_i3c_sfty_tgt | Target bus checker; separate because it is independent of the target engines | m_i3c_top/u_sfty_tgt | CLK-CORE | Pins, taps | new | [M15](modules/M15_m_i3c_sfty_tgt.md) |
| m_i3c_sfty_mon | Safety monitor and alarm; separate because it holds all other synchronizers of the safety logic | m_i3c_top/u_sfty_mon | CLK-APB, CLK-CORE | APB4, pads, errors | new | [M16](modules/M16_m_i3c_sfty_mon.md) |
| m_vlsit_afifo_cell_sync | Two-flop synchronizer of one bit | Several | Destination clock | Bit | reused | N/A: library, DEP-002 |
| m_vlsit_sfifo_ram_macro | SRAM macro wrapper, only with `PARA_MEM_TYPE` = 1 | m_i3c_mem | CLK-CORE | One write, one read port | reused | N/A: library, DEP-002 |
| m_vlsit_tie | Tie cells of the version register | m_i3c_top | None | Constant | reused | N/A: library, DEP-002 |
| VLSIT_CELL_XOR2, VLSIT_CELL_AND2, VLSIT_CELL_NAND3, VLSIT_CELL_BUF, VLSIT_CELL_MUX2, VLSIT_CELL_CKMUX2 | Library XOR, gate, buffer, multiplexer and clock multiplexer cells | m_i3c_pad | None | Cell pins | reused | N/A: library, DEP-002 |

### 14.3 Synthesis assumptions

| Item | Value / source |
|---|---|
| Top / source file list | m_i3c_top; one file for each module of section 14.2, the generated register block and the library modules |
| Frontend version and options | SystemVerilog 2017, no vendor extension; the tool is chosen by the integrator |
| Parameters/configuration | The six configurations of section 4.2, and the largest legal value of every size parameter |
| Libraries/corners | Not chosen. The depth limit of section 13.1 replaces a library until then |
| Memory flow | `PARA_MEM_TYPE` = 0 needs none; 1 needs a macro in m_i3c_mem |
| Lint rule configuration | Rule checker of REF-008 and a lint tool with all width, latch, clock and unused-signal rules on |
| Cells that must be kept | VLSIT_CELL_XOR2, VLSIT_CELL_AND2, VLSIT_CELL_NAND3, VLSIT_CELL_BUF, VLSIT_CELL_MUX2, VLSIT_CELL_CKMUX2, m_vlsit_afifo_cell_sync, m_vlsit_tie, and both flops of each XOR pair. With `PARA_ASIL_TARGET` > 0 the synthesis must not merge equal registers across u_sfty_dcls, u_sfty_mon and the main logic |

## 15. Verification specification

This section is the plan. The testbench that exists, its results and the plan items that it does not cover are described in `verification/dv_spec.md`.

### 15.1 Scope and strategy

| Level | Content |
|---|---|
| Block simulation | m_i3c_fifo, m_i3c_pad and the HDR engines alone |
| IP simulation | m_i3c_top with an APB driver, a DMA model, an I2C and I3C bus model with real rise times, and a second IP as the other side |
| Protocol compliance | A checker written from REF-003 and REF-004, independent of the RTL. The MIPI conformance test suite is not available to this project |
| Formal | Pad rules, queues and version selection |
| Static checks | Lint, CDC, RDC, rule checker of REF-008 |
| Synthesis checks | Latch report, logic depth, longest path |
| Emulation, silicon | Integrator |

The bus model resolves drive strength: push-pull, pull-up, keeper and no driver are four levels, so a floating line and contention are both visible. Every random test prints its seed and can be repeated with it. The configurations are those of section 4.2.

### 15.2 Requirement-based test plan

| Test ID | Requirements | Scenario / stimulus | Expected result | Test type | Configuration |
|---|---|---|---|---|---|
| TEST-001 | REQ-FUNC-001 | Private writes and reads of 1, 2, 8, 255 and 4096 bytes; broadcast and direct commands with and without defining byte | Bus traffic matches the reference model; one response for each command | Directed, random | CFG-FULL, CFG-CTRL |
| TEST-002 | REQ-FUNC-002 | IBI, Hot-Join and role request on a free bus and in the header of a command; accept and refuse | Correct queue entry; the lost command is repeated once | Directed, random | CFG-FULL |
| TEST-003 | REQ-FUNC-003 | I2C at 100 kHz, 400 kHz, 1 MHz; 7-bit and 10-bit address; stretching; second controller | Timing inside REF-004 table 10; no data loss; both lines released at a loss | Directed, random | CFG-I2C, CFG-FULL |
| TEST-004 | REQ-FUNC-004 | Target write and read with the core clock at 200 MHz, 600 MHz and stopped during a frame; I2C read past the last ready byte | Every byte is received; the last byte arrives without another SCL edge; the I2C read returns 0xFF and reports an underflow | Directed, random | CFG-TGT, CFG-FULL |
| TEST-005 | REQ-FUNC-005 | Handoff in both directions between two IPs with random clock ratio | SCL never floats and never has two different drivers | Directed | CFG-FULL |
| TEST-006 | REQ-FUNC-005 | The new controller is silent, or answers only after SDA goes low | CE3 and role back, or no takeover | Directed | CFG-FULL |
| TEST-007 | REQ-FUNC-006 | HDR-DDR in both roles; errors in parity and checksum; early end; restart pattern | Data correct; error codes 0x1 and 0x2 | Directed, random | CFG-FULL, CFG-CTRL |
| TEST-008 | REQ-FUNC-007 | HDR-BT with 0, 2, 32, 34 and 1024 bytes, both checksums; start refused with a full command queue | Data correct; error 0x9 for the refused start | Directed, random | CFG-FULL |
| TEST-009 | REQ-FUNC-008 | All virtual target and group addresses; group write to two targets | Only enabled addresses answer | Directed | CFG-FULL |
| TEST-010 | REQ-FUNC-009 | Every pair of `PARA_MAX_VER` and `ver_sel`; change while enabled | Effective version is the lower one and does not change while enabled | Directed, formal | All |
| TEST-011 | REQ-FUNC-010, REQ-IF-008 | Target model and IP target with a 50 ns filter; first header at Fm and Fm+ | The first header is acknowledged; the filter goes off in the high time of its acknowledge; a frame that runs at full speed directly after this bit is followed | Directed | CFG-FULL |
| TEST-012 | REQ-FUNC-011 | Queue kept empty or full for less and for more than the limit, in every ninth bit and in address assignment | SCL stalls only at the four points; error 0x6 after the limit | Directed, random | CFG-CTRL |
| TEST-013 | REQ-IF-001 to REQ-IF-006, REQ-IF-009 | All traffic of the other tests with a contention and float monitor on both lines | No contention, no floating line, no pulse at an enable | Checker in every test | All |
| TEST-014 | REQ-IF-007, REQ-RESET-001 | Reset at random times with running and with stopped clocks | Both enables fall without a clock; reset values as in section 6.2 | Directed | All |
| TEST-015 | REQ-IF-010 | Target read at 12.5 MHz with back-annotated or modelled pad delay | SDA valid within 12 ns | STA, gate simulation | CFG-TGT, CFG-FULL |
| TEST-016 | REQ-IF-011 | DMA model with random acknowledge delay on the four queues | No underflow or overflow; request falls one cycle after the acknowledge | Random | All |
| TEST-017 | REQ-CLK-001 | Random ratio of the APB and core clocks from 1:12 to 12:1 | Every access completes once | Random, CDC analysis | All |
| TEST-018 | REQ-CLK-002 | Longest path of each clock domain | At most 15 gates; at most 16 in CLK-CORE (DEC-037) | Synthesis and STA | All |
| TEST-019 | REQ-PARAM-001 | Every illegal combination of section 8 | Elaboration stops with a message | Elaboration | Illegal sets |
| TEST-020 | REQ-RTL-001 | Complete RTL | No latch in lint and in the synthesis log | Lint, synthesis | All |
| TEST-021 | REQ-FUNC-001, REQ-FUNC-003 | Stuck SDA, stretch time-out, abort, soft reset and resume | The bus is free again and the next command works | Directed | CFG-CTRL, CFG-I2C |
| TEST-022 | REQ-FUNC-004 | HDR exit and target reset patterns with 13, 14 and 15 edges; near misses of 7'h7E | Only the exact patterns act | Directed | CFG-TGT |
| TEST-023 | REQ-SAFE-001, REQ-SAFE-012 | Regression with `PARA_ASIL_TARGET` = 0 and any value on the code inputs; push at full, read of empty | Same results as version 1.0; alarm stays 2'b01; status bits 8 and 10 set | Directed, random | CFG-FULL |
| TEST-024 | REQ-SAFE-002, REQ-SAFE-003 | Correct and wrong APB codes on reads, writes and unmapped addresses; clock ratios 1:3 to 3:1; one register copy forced | No error with correct codes; one status bit and alarm for each error | Directed, random | CFG-ASILB, CFG-ASILD |
| TEST-025 | REQ-SAFE-004 | One and two wrong bits and a wrong index in each queue, with flop and RAM storage | Correction and count, or error and stop | Directed, random | CFG-ASILB, CFG-ASILD |
| TEST-026 | REQ-SAFE-005, REQ-SAFE-006 | Fault injection campaign in the main logic and in the copy | Every fault that changes a compared output is reported | Fault injection | CFG-ASILB, CFG-ASILD |
| TEST-027 | REQ-SAFE-007 | Full regression with the checker on, 200 MHz to 600 MHz (ASM-002); faults in the target engines and in the core side | No false error; detection rate measured | Random, fault injection | CFG-ASILB, CFG-ASILD |
| TEST-028 | REQ-SAFE-008, REQ-SAFE-009 | Lines stuck at each level, drive by the wrong role; stopped transfer, request and handoff; write after the lock | Error within the stated time, lines released; settings unchanged after the lock | Directed | CFG-ASILB, CFG-ASILD |
| TEST-029 | REQ-SAFE-010, REQ-SAFE-011 | Section 11.2.11 for every `sel` and `grp`; wrong key; busy bus | Reaction of the step table; refused requests change nothing | Directed | CFG-ASILB, CFG-ASILD |
| TEST-030 | REQ-FUNC-004, REQ-FUNC-008 | Addresses, group, limits and events set by the bus; target off and on again, on a quiet bus and with traffic to others | The filter is on, old addresses and groups are silent, the registers show the same, the target joins again (DEC-052) | Directed | CFG-FULL, CFG-TGT |

### 15.3 Assertions and coverage

Assertions are off while the reset of their domain is active. Payload flops without reset are checked only when their valid flag is 1. An unknown value on an output enable, a state register or a valid flag is an error.

| Property / coverage ID | Intent | Requirements | Checker / source set | Acceptance criterion |
|---|---|---|---|---|
| SVA-001 | INV-001: one engine drives a pad | REQ-IF-003 | Formal set on m_i3c_pad | Proven |
| SVA-002 | INV-002: output values are 0 on an I2C bus | REQ-IF-001 | Formal set on m_i3c_pad | Proven |
| SVA-003 | INV-005: value and enable never change on the same edge | REQ-IF-002, REQ-IF-004 | Formal set on m_i3c_pad | Proven |
| SVA-004 | SCL is open drain only on an I2C bus; the target never enables SCL | REQ-IF-005 | Formal set on m_i3c_pad | Proven |
| SVA-005 | INV-006: drive select is stable from START to STOP | REQ-IF-009 | Formal set on m_i3c_pad | Proven |
| SVA-006 | INV-007: no push when full, no pop when empty | REQ-FUNC-001 | Formal set on m_i3c_fifo | Proven |
| SVA-007 | Every state register holds a listed state | REQ-RTL-001 | Bound to each state machine | Proven or no failure in the regression |
| SVA-008 | SCL is not stalled outside the allowed bits | REQ-FUNC-011 | Bound to m_i3c_ctrl_bit | No failure |
| SVA-009 | The effective version is stable while a role is enabled | REQ-FUNC-009 | Bound to m_i3c_top | Proven |
| SVA-010 | INV-009: `o_sfty_alarm` = 2'b01 while no error is injected | REQ-SAFE-001, REQ-SAFE-010 | Bound to m_i3c_top | No failure in the regression |
| SVA-011 | The copy equals the main logic delayed by 2 cycles | REQ-SAFE-005 | Bound to m_i3c_sfty_dcls | No failure in the regression |
| COV-001 | Every transition of the tables in section 10.1 | REQ-FUNC-001 to REQ-FUNC-011 | Verification | 100 percent, or a written reason |
| COV-002 | Transfer type x speed x bus type x end reason | REQ-FUNC-001, REQ-FUNC-003, REQ-FUNC-006, REQ-FUNC-007 | Verification | All legal crosses hit |
| COV-003 | Every error of section 12, and every safety mechanism with its injected error | All functional requirements | Verification | Each one hit at least once |
| COV-004 | Queue levels 0, 1, threshold - 1, threshold, full - 1 and full with a push and a pop in the same cycle | REQ-IF-011 | Verification | All hit |
| COV-005 | Line and toggle coverage of all modules of section 14.2 with Source new or top | All | Verification | Measured first; the target is set after the baseline (DEC-015) |

### 15.4 Formal, CDC, and RDC

| Analysis | Scope | Assumptions / constraints | Evaluation method |
|---|---|---|---|
| Formal | SVA-001 to SVA-007 and SVA-009 | Legal settings; SCL and SDA are free inputs | Unbounded proof, or a bound with a written reason |
| CDC | CDC-001 to CDC-009 | Settings of CDC-006 stable while enabled; the order of SCL and SDA edges of CDC-007 and CDC-008 | Each crossing is matched to its structure; no waiver without a reason |
| RDC | RST-CORE, RST-APB and the software reset | RST-CORE and RST-APB are asserted together | Reset release of the SCL domain is safe because the target enable is 0 |

## 16. DFT and testability

| Topic | Requirement / decision |
|---|---|
| Scan architecture and scan eligibility | Full scan. All flops are eligible, including those on SCL and SDA |
| Scan/test clocks, controls, reset behavior | With `i_dft_scan_mode` = 1 the SCL and SDA clocks come from `i_dft_scan_clk`, and the internal resets come from `i_dft_scan_rst_n`. The core and APB clocks stay on their own pins |
| Test-mode entry/exit and safe state | The mode changes only while the IP is in reset. In scan mode both output enables are forced to 0 by the last gate before the pad port |
| MBIST, memory repair, LBIST | None with flop arrays. With macros, the wrapper in m_i3c_mem carries the test ports of the SoC flow |
| Test access, wrappers, test points | None required |
| Clock-gating test enable | The IP contains no clock gate. If synthesis inserts gates, `i_dft_scan_en` drives their test pin |
| ATPG constraints and exclusions | `i_dft_scan_mode` = 1. Falling-edge flops form their own chains or stand at the start of a chain |
| DFT insertion architecture and generated test artifacts | Chosen by the SoC flow; the IP is delivered without scan chains |

The scan mode has priority over all functional controls. Reset has priority over the scan mode. The integrator ties the four scan ports to 0, 0, 0 and 1 when scan is not used.

## 17. Physical design and timing integration

### 17.1 Timing constraints and budgets

The IP owner delivers one SDC file, `vlsit_i3c.sdc`, with the constraints of this section. The file is `sdc/vlsit_i3c.sdc`. It covers the functional mode. The integrator supplies clock latency, uncertainty, transitions, loads, the pad delays and the scan mode constraints. The file has a default setup uncertainty of 0.10 ns for CLK-CORE and CLK-APB, to be replaced.

#### 17.1.1 Clock and analysis scenarios

| Clock ID | Port / source object | Primary/generated and master | Period, waveform, phase / ratio | Latency / uncertainty / transition | Clock group / mode | Constraint source |
|---|---|---|---|---|---|---|
| CLK-CORE | `i_clk_core` | Primary | 1.667 ns, 50 percent | SoC; 0.30 ns total margin in ASM-003 | Asynchronous to all, functional | `vlsit_i3c.sdc` |
| CLK-APB | `i_clk_apb` | Primary | 1.667 ns, 50 percent | SoC | Asynchronous to all, functional | `vlsit_i3c.sdc` |
| CLK-SCL | `i_pad_scl` | Primary | 77.5 ns, high time 24 ns | Tree at most 1.5 ns (DP-005) | Asynchronous to CLK-CORE, functional | `vlsit_i3c.sdc` |
| CLK-SDA | `i_pad_sda` | Primary | 77.5 ns, high time 24 ns | Tree matched to CLK-SCL inside the detector, difference below 1 ns | Ordered with CLK-SCL, see EXC-005 | `vlsit_i3c.sdc` |
| CLK-SCAN | `i_dft_scan_clk` | Primary | SoC value | SoC | Exclusive with CLK-SCL and CLK-SDA | SoC |

Setup is checked in the slow corner, hold in all corners. In functional mode `i_dft_scan_mode` = 0 is set as a case; in scan mode it is 1.

#### 17.1.2 Interface timing budgets

| Interface / port group | Direction | Reference clock | External min / max delay | Input transition / output load | IP timing budget | Mode / condition | Constraint source |
|---|---|---|---|---|---|---|---|
| APB4 with the two code inputs | Input | CLK-APB | 0 / 50 percent of the period | SoC | 50 percent of the period | Functional | `vlsit_i3c.sdc` |
| APB4 with the read data code | Output | CLK-APB | 0 / 50 percent of the period | SoC | 50 percent of the period | Functional | `vlsit_i3c.sdc` |
| DMA acknowledge | Input | CLK-CORE | 0 / 50 percent of the period | SoC | 50 percent of the period | Functional | `vlsit_i3c.sdc` |
| DMA request, interrupts, reset requests, safety alarm | Output | CLK-CORE | 0 / 50 percent of the period | SoC | Directly from a flop | Functional | `vlsit_i3c.sdc` |
| `i_pad_scl`, `i_pad_sda` to synchronizers | Input | None | Asynchronous | Pad | EXC-002 | Functional | `vlsit_i3c.sdc` |
| `i_pad_sda` to SCL flops | Input | CLK-SCL | Setup 3 ns, hold 3 ns or more at the pin | Pad | At most 2 ns difference of the two input paths | Functional | REF-003 table 50 |
| `o_pad_sda`, `o_pad_sda_oe` | Output | CLK-SCL falling | Pad output 5.0 ns | 50 pF at the pad | 5.0 ns from the SCL pad output to the port, plus 2.0 ns input pad (DP-005) | Target read | REQ-IF-010 |
| `o_pad_*` | Output | CLK-CORE | Difference between SCL and SDA paths at most 1 ns; the SDC file keeps each path between 0 and 1.0 ns | 50 pF at the pad | At most 2 gates after the flop | Controller | `vlsit_i3c.sdc` |

Maximum transition, capacitance and fanout come from the library. The enable and the value of one pad are placed next to each other.

#### 17.1.3 Timing exception inventory

| Exception ID | Type / SDC command | From | Through | To | Value and setup/hold/min/max meaning | Mode / condition | Technical rationale |
|---|---|---|---|---|---|---|---|
| EXC-001 | `set_max_delay` with `set_false_path -hold` | Request, acknowledge and data flops of m_vlsit_csr_i3c | None | First flop or enabled flop in the other domain | One period of the receiving clock. The stored register address, a flop of CLK-APB, has two CLK-CORE periods (DEC-032) | Functional | CDC-001: data is stable before the request arrives |
| EXC-002 | `set_false_path` | `i_pad_scl`, `i_pad_sda` | None | First flop of the pin synchronizers | No check | Functional | CDC-002: the synchronizer resolves the level |
| EXC-003 | `set_max_delay` with `set_false_path -hold` | Gray pointers of the crossing FIFOs, receive memory, and request of the live status in m_i3c_tgt_cdc and m_i3c_tgt_core | None | Synchronizer and read flops | One CLK-CORE period. The transmit memory is in EXC-009 | Functional | CDC-003 and CDC-004: pointer bits must arrive within one source period |
| EXC-004 | `set_false_path` | Event toggles in the SCL and SDA domains | None | First flop of the synchronizers in CLK-CORE | No check | Functional | CDC-005 |
| EXC-005 | `set_max_delay` and `set_min_delay` | All paths between CLK-SDA and CLK-SCL | None | Flops of the other pin clock | Clock paths included, minimum 0 ns. CLK-SDA to CLK-SCL: maximum 10 ns for the event toggles, 3 ns for the counter of the SDA falls. CLK-SCL to CLK-SDA: maximum 3 ns (DEC-035) | Functional | CDC-007: 19.2 ns from START to SCL falling. CDC-008: SDA data moves only 3 ns before or after an SCL edge, and the counter sees data edges too |
| EXC-006 | `set_false_path` | Settings of CDC-006 | None | SCL domain flops | No check | Target enabled only after the last change | Values are stable while used |
| EXC-008 | `set_data_check` | Value at input B of `u_dont_touch_oe_wait` | None | Wait flag at input A of the same cell | After an SCL rising edge the latest arrival of the wait flag is before the earliest arrival of the value | Target read, all corners | PAD-10: both change at one rising edge in HDR-DDR and HDR-BT reads. XOR cell, value multiplexer and two buffers give the margin |
| EXC-007 | `set_false_path` | `i_rst_n_core` through the reset synchronizer | None | Reset pins of the SCL and SDA domains | No recovery and removal check | Target enable = 0 | Section 7.3: the state is held at release |
| EXC-009 | `set_max_delay` with `set_false_path -hold` | Values of m_i3c_tgt_core and m_i3c_tgt_cdc that change while the target is on: enable, clear of the SCL side, preset address, request, live status, transmit memory with its start point, length and target; request fields of the registers | None | CLK-SCL and CLK-SDA flops | 4.0 ns | Functional | They change at a safe moment of the bus or with a handshake and are sampled without a synchronizer. The next SCL falling edge is at least 19.2 ns after the SDA edge; the synchronizer uses up to 15 ns of it at 200 MHz (ASM-002) |
| EXC-010 | `set_max_delay` with `set_false_path -hold` | Addresses and settings of m_i3c_tgt_ccc | None | CLK-CORE flops of m_i3c_tgt_core | One CLK-CORE period | Functional | CDC-005: the core loads them after their event toggle has passed two flops |
| EXC-011 | `set_max_delay`; `set_false_path` | Start request toggle; controller value and role select | None; `u_dont_touch_sns_mid` | `o_pad_sda_oe` | 5.0 ns; no check | Functional | PAD-04 and PAD-06: the role changes only while both enables are 0 |
| EXC-012 | `set_false_path` | `i_pad_scl`, `i_pad_sda` and the pad control outputs | None | First flop of the synchronizers in m_i3c_sfty_mon and m_i3c_sfty_tgt | No check | Functional, `PARA_ASIL_TARGET` > 0 | CDC-010: the synchronizer resolves the level |
| EXC-013 | `set_max_delay` with `set_false_path -hold` | Access data and read code of m_i3c_sfty_mon | None | Enabled flops in the other domain | One period of the receiving clock | Functional, `PARA_ASIL_TARGET` > 0 | CDC-011 and CDC-012: the data is stable before the toggle has passed two flops |

CLK-CORE and CLK-APB are not put into `set_clock_groups -asynchronous`, because in most tools this command would override the `set_max_delay` of EXC-001 and EXC-003. Any other path between two clocks is an error and must be reported. The only register paths into CLK-CORE with two periods are those from the stored register address to the read data and to the write enables (DEC-032). The address flops belong to CLK-APB, so EXC-001 gives this limit and no multicycle path is needed. The clock waveforms have the shortest high time; the shortest low time has its own limit of 24 ns from the falling to the rising edge of CLK-SCL and of CLK-SDA.

### 17.2 Physical assumptions

| Topic | Requirement / assumption |
|---|---|
| Hard/memory macros and views | None by default; up to four 2-port macros with `PARA_MEM_TYPE` = 1 |
| Floorplan, placement region, pin placement | Requirement: m_i3c_pad, m_i3c_tgt_sdr and m_i3c_tgt_hdr are placed next to the two pads |
| Utilization/congestion target | Integrator |
| Power intent, clock/reset trees | One power domain. The SCL tree is kept short; its delay is part of the 12 ns budget |
| High-fanout controls, physical-only cells | Queue write enables; no special cells |
| ECO/spare cells | Integrator |
| Extraction and timing-analysis corners | Integrator |
| Delivery form: RTL/netlist/hardened layout | Soft RTL |

## 18. Security, safety, and reliability

| Topic | Requirement / rationale | Verification method / expected behavior |
|---|---|---|
| Security boundary and threat assumptions | Required. The two-wire bus is not trusted: any device on it can send any bit pattern. No pattern may lock the IP or write outside the queues | TEST-021, TEST-022, random bus noise |
| Access control / privilege | Required. The IP accepts every APB access, because its non-secure check is off (ASM-006). The SoC interconnect restricts the address range | Review of the integration |
| Secure clearing / zeroization | Limited. A queue reset clears pointers and not the stored words. The words cannot be read through the registers afterwards; scan can still read them | TEST-021 |
| Information leakage / side channels | Data on the bus is not encrypted, as in the bus standards. Debug registers show states and levels but no data | Review |
| ECC/parity and fault detection | With `PARA_ASIL_TARGET` = 0 only SDR parity and HDR checksums, which protect the bus. With 1 or 2 the mechanisms of section 18.2 | TEST-007, TEST-008, TEST-023 to TEST-029 |
| Safety goal / integrity level | Assumed target: ASIL D with `PARA_ASIL_TARGET` = 2 and ASIL B with 1. The IP is a safety element out of context. The assumed goals, failure rates and results are in `safety/asil_d` and `safety/asil_b`; section 18.9 summarizes the first. The failure rates are placeholders, so no level is claimed | Safety analysis, fault injection |
| Diagnostics, fail-safe state, recovery | Required. Reset releases both lines. Time-outs end every wait for another device, unless software sets the limit to 0 | TEST-012, TEST-014, TEST-021 |

### 18.1 Safety concept

This section applies to `PARA_ASIL_TARGET` = 1 (set for ASIL B) and 2 (set for ASIL D). The goals, the failure mode analysis and the assumed failure rates are in the safety specifications `safety/asil_b/vlsit_i3c_safety_spec.md` and `safety/asil_d/vlsit_i3c_safety_spec.md`. This section defines the hardware.

- The IP detects an error, sets a status bit and the alarm, and stops new commands. Errors of the logic that drives the bus also release both lines. The SoC decides about the item.
- A mechanism does not change the function while there is no error. The only exception is the queue code, which corrects one wrong bit.
- The lockstep copy has one clock domain. Every synchronizer and every flop of the SCL domain is outside (DEC-042, DEC-044).

### 18.2 Mechanisms

| Mechanism | Value 1 | Value 2 | Module | Principle | Status bit | Reaction |
|---|---|---|---|---|---|---|
| SM-03 APB code | Yes | Yes | m_i3c_sfty_mon | Code of address, control and write data is checked in the setup phase. The read code comes from the register copy | 0 `apb` | Alarm, stop |
| SM-04B Register copy | Yes | Yes | m_i3c_sfty_dcls, m_i3c_sfty_mon | Second register block that receives the same accesses from an own capture. All settings are compared in 16 groups; a difference of 32 cycles is an error. An access seen by one block only is an error | 1 `csr` | Alarm, stop, release |
| SM-05 Queue code | Yes | Yes | m_i3c_fifo, m_i3c_sfty_ecc | SECDED code over word and index, made before the write and checked at the queue output | 2 `ecc`, 9 `cor` | Alarm, stop; a corrected bit is only counted |
| SM-06 Lockstep of host and controller | Yes | Yes | m_i3c_sfty_dcls | Copy of m_i3c_host, m_i3c_ctrl_cmd, m_i3c_ctrl_bit, m_i3c_ctrl_hdr and of the output flops of the controller in m_i3c_pad, 2 cycles behind. All outputs to other blocks and these pad flops are compared in every cycle (DEC-051) | 3 `lck` | Alarm, stop, release |
| SM-07 Lockstep of the target core side | No | Yes | m_i3c_sfty_dcls | The same for m_i3c_tgt_core | 4 `tlk` | Alarm, stop, release |
| SM-08A Bus checker, private traffic | Yes | Yes | m_i3c_sfty_tgt | Second decoder with own samples of the pins; compares address, direction, data, acknowledge and SDA enable | 5 `chk` | Alarm, stop, release |
| SM-08B Bus checker, full | No | Yes | m_i3c_sfty_tgt | As SM-08A, and command codes, addresses and settings, replies, HDR data and requests | 5 `chk` | Alarm, stop, release |
| SM-09 Pad monitor | Yes | Yes | m_i3c_sfty_mon | Section 18.5 | 6 `pad` | Alarm, stop, release |
| SM-10 Progress watchdog | Yes | Yes | m_i3c_sfty_mon | Section 18.5 | 7 `wdg` | Alarm, stop, release |
| SM-11 Alarm collector | Yes | Yes | m_i3c_sfty_mon | Status, enables, two-rail alarm, stop and release | All | None |

Bits 8 `ovf` (push at full) and 10 `unf` (read of empty) are set in every build. Bit 8 can raise the alarm; bits 9 and 10 cannot. SM-01 (parity and checksum on the bus) and SM-02 (stall and stretch time-out) are functions of every build. SM-04A of the safety analysis is not built (DEC-041).

![Safety blocks around the main logic](figures/i3c_safety_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "i3c_safety_block_diagram.drawio",
  "table_suffix": "SAFETY",
  "layout": {
    "gap_h": 170,
    "gap_v": 300,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "TOP",
      "(m_i3c_top)"
    ],
    "block_label": [
      "TOP",
      "(m_i3c_top)"
    ],
    "block_row": [
      "TOP (m_i3c_top)",
      "I3C Basic and I2C controller and target.",
      "Section 14.2"
    ]
  },
  "frame_row": [
    "TOP (m_i3c_top) frame",
    "IP top, safety view. The main logic is drawn as groups of instances.",
    "Section 14.2"
  ],
  "frame_interfaces": [
    "CODE",
    "ALARM",
    "PINS"
  ],
  "blocks": [
    {
      "key": "main",
      "label": [
        "Main logic",
        "(registers, host, engines)"
      ],
      "width": 240,
      "row": 0,
      "col": 1,
      "row_name": "Main logic (registers, host, engines)",
      "function": "u_csr, u_host, u_ctrl_cmd, u_ctrl_bit, u_ctrl_hdr and u_tgt_core. Its behaviour is described in section 10.",
      "source": "Section 18.2"
    },
    {
      "key": "eng",
      "label": [
        "Target engines",
        "(SCL domain, u_tgt_cdc)"
      ],
      "width": 240,
      "row": 0,
      "col": 2,
      "row_name": "Target engines (SCL domain, u_tgt_cdc)",
      "function": "Crossing and engines in the SCL domain. They exist once and are watched by u_sfty_tgt.",
      "source": "Section 18.2"
    },
    {
      "key": "pad",
      "label": [
        "u_pad",
        "(m_i3c_pad)"
      ],
      "width": 140,
      "row": 0,
      "col": 3,
      "row_name": "u_pad (m_i3c_pad)",
      "function": "Pad stage. It clears both output enables when the release input is 1.",
      "source": "Section 18.2"
    },
    {
      "key": "mon",
      "label": [
        "u_sfty_mon",
        "(m_i3c_sfty_mon)"
      ],
      "width": 200,
      "row": 1,
      "col": 0,
      "row_name": "u_sfty_mon (m_i3c_sfty_mon)",
      "function": "APB code check, access replay, pad monitor, watchdog, alarm collector and test errors.",
      "source": "Section 18.2"
    },
    {
      "key": "dcls",
      "label": [
        "u_sfty_dcls",
        "(m_i3c_sfty_dcls)"
      ],
      "width": 200,
      "row": 1,
      "col": 1,
      "row_name": "u_sfty_dcls (m_i3c_sfty_dcls)",
      "function": "Second copy of the main logic, 2 cycles behind, with comparators. With value 1 it has no copy of u_tgt_core.",
      "source": "Section 18.2"
    },
    {
      "key": "chk",
      "label": [
        "u_sfty_tgt",
        "(m_i3c_sfty_tgt)"
      ],
      "width": 200,
      "row": 1,
      "col": 2,
      "row_name": "u_sfty_tgt (m_i3c_sfty_tgt)",
      "function": "Second decoder of the bus. It compares the traffic with the bytes that u_tgt_core moves.",
      "source": "Section 18.2"
    }
  ],
  "connectors": [
    {
      "id": "CMP",
      "src": "main",
      "src_side": "B",
      "dst": "dcls",
      "dst_side": "T"
    },
    {
      "id": "TGT",
      "src": "main",
      "src_side": "R",
      "dst": "eng",
      "dst_side": "L"
    },
    {
      "id": "TPD",
      "src": "eng",
      "src_side": "R",
      "dst": "pad",
      "dst_side": "L"
    },
    {
      "id": "ERR",
      "src": "dcls",
      "src_side": "L",
      "dst": "mon",
      "dst_side": "R"
    },
    {
      "id": "STOP",
      "src": "mon",
      "src_side": "T",
      "dst": "main",
      "dst_side": "L"
    },
    {
      "id": "CHK",
      "src": "chk",
      "src_side": "B",
      "dst": "mon",
      "dst_side": "B"
    },
    {
      "id": "DEC",
      "src": "pad",
      "src_side": "B",
      "dst": "chk",
      "dst_side": "R"
    }
  ],
  "externals": [
    {
      "id": "CODE",
      "block": "mon",
      "side": "L",
      "dir": "in",
      "pos": -15,
      "text": [
        "CODE",
        "APB4 with codes"
      ]
    },
    {
      "id": "ALARM",
      "block": "mon",
      "side": "L",
      "dir": "out",
      "pos": 15,
      "text": [
        "ALARM",
        "o_sfty_alarm[1:0]"
      ]
    },
    {
      "id": "PINS",
      "block": "pad",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "PINS",
        "SCL, SDA"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "CMP",
      "name": "Inputs for the copy and outputs to compare",
      "category": "custom",
      "active": "Main logic -> u_sfty_dcls",
      "signals": "Main logic -> u_sfty_dcls: all outputs to other blocks, all settings, all inputs from logic that exists once"
    },
    {
      "id": "TGT",
      "name": "Target bytes and events",
      "category": "custom",
      "active": "Main logic and target engines",
      "signals": "As in Figure 5-1"
    },
    {
      "id": "TPD",
      "name": "Target pad request and pins",
      "category": "custom",
      "active": "Target engines -> u_pad",
      "signals": "As in Figure 5-1"
    },
    {
      "id": "ERR",
      "name": "Errors of the copy and access replay",
      "category": "custom",
      "active": "u_sfty_dcls -> u_sfty_mon",
      "signals": "u_sfty_dcls -> u_sfty_mon: errors csr, lck and tlk, access events and read data of the register copy; u_sfty_mon -> u_sfty_dcls: replayed access, reset of the copy, test errors"
    },
    {
      "id": "STOP",
      "name": "Stop and test errors",
      "category": "custom",
      "active": "u_sfty_mon -> main logic",
      "signals": "u_sfty_mon -> u_ctrl_cmd: o_sfty_stop; u_sfty_mon -> u_pad: o_sfty_release; test errors to the queues, u_ctrl_hdr, u_tgt_sdr and u_tgt_hdr"
    },
    {
      "id": "CHK",
      "name": "Error of the bus checker",
      "category": "custom",
      "active": "u_sfty_tgt -> u_sfty_mon",
      "signals": "u_sfty_tgt -> u_sfty_mon: error, test error used; u_sfty_mon -> u_sfty_tgt: test error"
    },
    {
      "id": "DEC",
      "name": "Lines for the bus checker",
      "category": "custom",
      "active": "u_pad -> u_sfty_tgt",
      "signals": "SCL and SDA from the pins, SDA enable of the target. The taps of u_tgt_core also go to u_sfty_tgt. u_sfty_mon reads the same pins and the four pad controls"
    },
    {
      "id": "CODE",
      "name": "APB4 with codes",
      "category": "standard protocol (APB4) with extension",
      "active": "SoC -> IP",
      "signals": "SoC -> IP: APB4 request, i_apb_addr_code, i_apb_wdata_code; IP -> SoC: o_apb_rdata_code"
    },
    {
      "id": "ALARM",
      "name": "Two-rail alarm",
      "category": "custom",
      "active": "IP -> SoC",
      "signals": "o_sfty_alarm[1:0]"
    },
    {
      "id": "PINS",
      "name": "Pads",
      "category": "standard protocol (I3C, I2C)",
      "active": "IP -> pad ring",
      "signals": "Section 6.5"
    }
  ],
  "legend_note": "Safety blocks are not built with PARA_ASIL_TARGET = 0. Clocks and resets are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 18-1. Safety blocks around the main logic. Source: `figures/i3c_safety_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

The lockstep has these rules:

- The copy uses the same RTL modules as the main logic. Its reset ends 2 cycles later.
- Signals from logic that exists once (synchronized pins, target engines, crossing, queue memories) pass 2 delay flops in front of the copy.
- Values of the SCL domain are sampled only in the cycle of their event, when they are stable.
- Outputs of the main logic pass 2 delay flops in front of the comparator. The results are combined in 16 groups and registered.
- A transient fault can leave the two copies in different states. The error then returns after every clear, until a hardware reset (DEC-049).

### 18.3 APB code

Both code inputs and the code output use the same construction: 7 check bits, each the parity of selected data bits, some of them inverted. The code detects every error of one or two bits and finds an odd number of wrong bits. The IP does not correct APB data.

| Code | Data word, highest bit first |
|---|---|
| `i_apb_addr_code` | 24 bits: `i_apb_pprot[2:0]`, `i_apb_pstrb[3:0]`, `i_apb_pwrite`, `i_apb_paddr[15:0]` |
| `i_apb_wdata_code` | 32 bits: `i_apb_pwdata` |
| `o_apb_rdata_code` | 32 bits: `o_apb_prdata` |

Check bit n is the exclusive OR of all data bits selected by the mask, and of the inversion:

| Check bit | Mask for 24 bits | Mask for 32 bits | Inversion |
|---|---|---|---|
| 0 | 0xA53295 | 0x8CA53295 | 0 |
| 1 | 0x294CA5 | 0x53294CA5 | 1 |
| 2 | 0xCA5329 | 0x64CA5329 | 0 |
| 3 | 0x5294AA | 0x995294AA | 1 |
| 4 | 0x2CA54A | 0xA62CA54A | 0 |
| 5 | 0x932952 | 0x49932952 | 1 |
| 6 | 0x54CA54 | 0x3254CA54 | 0 |

Because of the inversion, a bus that is stuck at 0 or at 1 has a wrong code.

**Example.** Write of 0x0000030D to address 0x0094 with all strobes and protection 0: address word 0x1F0094, `i_apb_addr_code` = 0x23, `i_apb_wdata_code` = 0x03. A read of data 0x00000000 returns `o_apb_rdata_code` = 0x2A.

- The address code is checked in the setup phase of every transfer, the write data code in the setup phase of a write.
- A transfer with a wrong code is still executed. The status bit tells software to repeat it. The register copy receives the same values, so SM-04B does not report this case.
- The read data code is valid with PREADY of a read that ends without PSLVERR. After a transfer with PSLVERR it is not defined.

### 18.4 Queue code

| Queue word | Data bits | Index bits | Check bits | Stored width |
|---|---:|---|---:|---:|
| Command | 64 | Up to 8 | 8 | 72 |
| All others | 32 | Up to 9 | 7 | 39 |

The index is the write address of the word with the carry bit of the pointer, so an old word of the last round has a wrong code too. The index is not stored. At the output the queue uses its own read address, so a word from a wrong place has a wrong code. The columns of the index bits have an even number of ones, so a wrong index is never taken for one wrong data bit or code bit. Only pairs of places whose columns add up to 0 stay unseen: none up to 6 index bits with the carry, 1 of 127 index differences for a data queue of 64 words and 7 of 511 for 256 words. The masks are constants of m_i3c_sfty_ecc (M13).

### 18.5 Pad monitor and watchdog

**Pad monitor.** Six library synchronizers read SCL, SDA and the four pad controls back.

| Check | Condition | Error |
|---|---|---|
| Drive | Controller role: enable or value of a pad differs from the request of the bit engine. Target role: SCL is driven | The difference lasts 4 core cycles |
| Line | The line does not reach the driven level within the time of one driven phase. Phases shorter than 8 core cycles are not judged | 2 such phases of the same level while the line is never seen at this level between them, or one phase of 4095 core cycles |

Each line has one mark for each level. A driven phase that ends without this level on the line sets the mark; the mark is cleared when the line is seen at this level, whoever drives it. A line that is stuck never shows the other level, so the second phase reports it. Contention with a device that releases the line again, as in a bus recovery, is not reported. The delay between request and pad is 5 cycles. During a change of the role the drive is not judged. On an I2C bus the expected value is 0. One lost bit in an I2C arbitration is not an error, because the IP then releases the line.

**Shorter errors of the pad stage.** The pad monitor does not see a wrong drive of less than 4 core cycles. The lockstep (SM-06) finds a wrong value in an output flop of the controller stage of m_i3c_pad, also when it lasts one cycle (DEC-051). It detects the error and does not save the message: the target may have lost it, so software repeats the transfer. Two parts have no such check: the multiplexers and gates between these flops and the pins, and the SDA drive of the target role, whose flops use SCL. There only an error of 4 cycles or more is found.

**Watchdog.** One time base of 1024 core cycles serves five timers. Each one runs while its condition is true and there is no progress. It reports an error when it passes `i3c_sfty_ctrl.wdg`.

| Timer | Runs while | Progress |
|---|---|---|
| Transfer | The controller is busy | One bit or one bit pair is done |
| SCL low | The IP takes part in the bus and SCL is low | SCL is high |
| SDA low | The IP takes part in the bus, SCL is high and SDA is low | One of the lines changes |
| Target request | A request of the target waits on a free bus | The bus starts, or the request ends |
| Handoff | The bit engine is in a state of the role change | The state changes |

At 600 MHz the limit can be set from 1.7 us to 7.0 ms; the reset value is 1.33 ms. AOU-09 limits the setting. With 0 the watchdog reports an error at the next time base.

### 18.6 Settings, alarm and error injection

- **Lock.** Before the lock the enables and the limit follow the registers. After `i3c_sfty_ctrl.lock` = 1 they keep their values until reset. They are stored twice; a difference sets status bit 1.
- **Alarm.** Each rail of `o_sfty_alarm` has its own set of enables. 2'b01 means no error, 2'b10 means error. 2'b00 and 2'b11 are errors too (DEC-046).
- **Stop.** The command engine takes no new command while an enabled status bit is 1. With release, both output enables are 0.
- **Injection.** Each mechanism has a test error that is added in front of its detector. `grp` selects the queue (0 to 7), the comparator group (0 to 15) or the kind of check in the bus checker (one bit for each kind). `two` = 1 gives two wrong bits instead of one in the queue code. A request with another key, or while the bus is not free, sets `refused` and changes nothing. `sel` = 0 with the key cancels a waiting test error.

| `grp` for the queue code | Queue |
|---|---|
| 0 | Command |
| 1 | Response |
| 2 | IBI |
| 3 | Transmit |
| 4 | Receive |
| 5 | Target transmit |
| 6 | Target receive |
| 7 | Target message |

### 18.7 Assumptions of use

The integrator has to fulfil these conditions. They were confirmed by the user on 2026-12-27.

| ID | Topic | Condition |
|---|---|---|
| AOU-01 | Goals | The integrator confirms SG-01 to SG-04, their ASIL, safe states and FTTI against the hazard analysis of the item. The IP detects and reports within the first half of the FTTI; the SoC reacts in the second half. |
| AOU-02 | Failure budget | The IP may use 10 % of the item target: 10 FIT for ASIL B and 1 FIT for ASIL D. All base failure rates are placeholders until the foundry supplies data. |
| AOU-03 | End-to-end protection | Software or the sensor protects SDR read data and I2C data on the bus by a CRC and a counter, because the bus standards define no check code for them. No credit is taken for it in the FMEDA. |
| AOU-04 | APB code | The SoC generates the code of APB address, control and write data, checks the code of the read data, and supervises PREADY with a time-out. |
| AOU-05 | Environment | The SoC monitors supply and temperature, and locks scan mode during operation. |
| AOU-06 | Clock monitor | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-07 | Reset monitor | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-08 | Self-test | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. |
| AOU-09 | Start-up test | Software runs the error injection of every mechanism at every power-up, sets the lock, and keeps the stretch limit between 1 and 4000 us. |
| AOU-10 | Alarm | The SoC evaluates both rails of the alarm output and reaches the safe state of the item within the second half of the FTTI. |

### 18.8 Limits

- The failure rates in the safety analysis are placeholders. The coverage values are taken from literature classes until the fault injection campaign (TEST-026, TEST-027) has measured them.
- The IP cannot see a stopped core clock. AOU-06 covers it.
- The data of an SDR read or of an I2C transfer has no check code on the bus. AOU-03 covers it.
- With value 1, most of the target role has no mechanism. A product that uses the target role should take value 2, which adds SM-07 and SM-08B. The table lists what value 1 leaves open.

| Part | Wrong value that value 1 does not report | Seen in the fault injection campaign |
|---|---|---|
| Identity in ENTDAA (m_i3c_tgt_ccc) | PID, BCR or DCR that the target sends. The controller stores a wrong identity | Faults 693 and 705 |
| Dynamic and group addresses, settings and other replies (m_i3c_tgt_ccc) | An address or setting that differs from the command, or a wrong reply. SM-08A takes the own address from the same logic, so it follows the error | - |
| Message made by m_i3c_tgt_core | Words, length and status. SM-08A compares the bytes at the crossing, in front of this logic. In the fault the length was 8 bytes too small: 6 became 0xFFFE. With 16 bytes it would show 8, which looks correct | Fault 762 |
| Timers and requests of m_i3c_tgt_core | Wrong time. A blocked request is still found by SM-10 | - |

- A product that uses the target role with value 1 all the same shall take these two measures in the system:
  1. After ENTDAA the controller reads PID, BCR and DCR with GETPID, GETBCR and GETDCR and compares them with the device table and with the expected devices. These replies do not use the selection logic of the assignment. An error of the settings themselves appears in both and is found only by the comparison with the expected devices.
  2. The payload carries its own length, counter and CRC, and software on both sides checks them (AOU-03).

<!-- VLSIT_SAFETY_START model=../../safety/asil_d/safety.json sha256=8cd3fd90972e29bc99ef03704f000dd25828a749d4c1d3c6c79edc46b785a367 -->
### 18.9 Functional safety analysis

Generated by `vlsit_safety_link.py` from the safety model; change the model, not this subsection. Target **ASIL D**, selected configuration **CFG-D ASIL D set**, evidence level **ESTIMATE**.

The values are estimates from assumed sizes, failure rates or coverages. They support the choice of the architecture and are not evidence for a sign-off.

| Configuration | SPFM permanent | SPFM transient | LFM | PMHF (FIT) | Area | Result | Failed gates |
|---|---|---|---|---|---|---|---|
| CFG-NONE No mechanism | 20.83 % | 12.27 % | 100.00 % | 9.1019 | 0.00 % | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF |
| CFG-RTL Mechanisms off | 22.81 % | 13.18 % | 99.13 % | 9.0029 | 0.00 % | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF |
| CFG-BL B set without lockstep | 89.58 % | 89.15 % | 96.60 % | 1.0771 | 45.79 % | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF |
| CFG-B ASIL B set | 97.88 % | 96.80 % | 95.84 % | 0.3525 | 108.77 % | FAIL (estimate) | SPFM permanent, SPFM transient |
| CFG-D ASIL D set (selected) | 99.63 % | 99.44 % | 95.86 % | 0.0916 | 116.45 % | PASS (estimate) | none |

SPFM is the single-point fault metric, LFM the latent fault metric, PMHF the probabilistic metric for random hardware failures.

| Safety goal | Text | Safe state | FTTI (ms) |
|---|---|---|---|
| SG-01 | The IP shall not deliver wrong data to software or send wrong data on the bus without an indication. | alarm active, data marked invalid | 10 |
| SG-02 | The IP shall not make an unintended transfer or use a wrong address, command, direction or length without an indication. | alarm active, no new command, bus released | 10 |
| SG-03 | The IP shall not block the bus or drive SCL or SDA when it is not allowed to, also during a handoff, without an indication. | SCL and SDA released, alarm active | 50 |
| SG-04 | The IP shall not lose or delay a transfer, in-band interrupt or interrupt without an indication. | alarm active | 10 |

| Mechanism | Name | Protects | Hardware | Alarm | Error injection by software | Hardware safety requirement | HDS requirement |
|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | u_ctrl_hdr, u_tgt_hdr, u_tgt_sdr | no block of its own | i3c_t_irq_raw parity and CRC bits, response error code | i3c_sfty_inj.sel = 9, 0xA, 0xB (implemented) | HSR-01, HSR-14 | REQ-FUNC-006, REQ-SAFE-011 |
| SM-02 | Bus time-outs | u_ctrl_bit, u_ctrl_cmd | no block of its own | i3c_irq_raw.str_to, response error 0x6 or 0x8 | i3c_tm_stall.limit (implemented) | HSR-02, HSR-14 | REQ-FUNC-011, REQ-SAFE-011 |
| SM-03 | APB code | u_csr | u_sfty_mon code units | i3c_sfty_sts.apb, o_sfty_alarm | i3c_sfty_inj.sel = 1 (implemented) | HSR-03, HSR-14 | REQ-SAFE-002, REQ-SAFE-011 |
| SM-04B | Register copy | u_csr | u_csr_copy | i3c_sfty_sts.csr, o_sfty_alarm | i3c_sfty_inj.sel = 2 (implemented) | HSR-05, HSR-14 | REQ-SAFE-003, REQ-SAFE-011 |
| SM-05 | Queue ECC with word index | fifo_cmd control, fifo_ibi control, fifo_resp control, fifo_rx control, fifo_tgt_msg control, fifo_tgt_rx control, fifo_tgt_tx control, fifo_tx control, u_i3c_mem (cmd), u_i3c_mem (ibi), u_i3c_mem (resp), u_i3c_mem (rx), u_i3c_mem (tgt_msg), u_i3c_mem (tgt_rx), u_i3c_mem (tgt_tx), u_i3c_mem (tx) | queue encoders, decoders | i3c_sfty_sts.ecc, i3c_sfty_cnt.cor | i3c_sfty_inj.sel = 3, two, grp (implemented) | HSR-06, HSR-14 | REQ-SAFE-004, REQ-SAFE-011 |
| SM-06 | Lockstep of the controller logic | fifo_cmd control, fifo_ibi control, fifo_resp control, fifo_rx control, fifo_tgt_msg control, fifo_tgt_rx control, fifo_tgt_tx control, fifo_tx control, u_ctrl_bit, u_ctrl_cmd, u_ctrl_hdr, u_host own logic | u_sfty_dcls | i3c_sfty_sts.lck, o_sfty_alarm | i3c_sfty_inj.sel = 4, grp (implemented) | HSR-07, HSR-14 | REQ-SAFE-005, REQ-SAFE-011 |
| SM-07 | Lockstep of the target core | u_tgt_core | u_tgt_core_copy | i3c_sfty_sts.tlk, o_sfty_alarm | i3c_sfty_inj.sel = 5, grp (implemented) | HSR-08, HSR-14 | REQ-SAFE-005, REQ-SAFE-011 |
| SM-08B | Target bus checker, full | u_pad, u_tgt_ccc, u_tgt_cdc, u_tgt_hdr, u_tgt_sdr | u_sfty_tgt | i3c_sfty_sts.chk, o_sfty_alarm | i3c_sfty_inj.sel = 6, grp (implemented) | HSR-10, HSR-14 | REQ-SAFE-007, REQ-SAFE-011 |
| SM-09 | Pad monitor | u_ctrl_bit, u_pad, u_tgt_hdr, u_tgt_sdr | no block of its own | i3c_sfty_sts.pad, o_sfty_alarm | i3c_sfty_inj.sel = 7 (implemented) | HSR-11, HSR-14 | REQ-SAFE-008, REQ-SAFE-011 |
| SM-10 | Progress watchdog | fifo_cmd control, fifo_ibi control, fifo_resp control, fifo_rx control, fifo_tgt_msg control, fifo_tgt_rx control, fifo_tgt_tx control, fifo_tx control, u_csr, u_ctrl_bit, u_ctrl_cmd, u_ctrl_hdr, u_pad, u_tgt_ccc, u_tgt_cdc, u_tgt_core, u_tgt_sdr | no block of its own | i3c_sfty_sts.wdg, o_sfty_alarm | i3c_sfty_inj.sel = 8 (implemented) | HSR-12, HSR-14 | REQ-SAFE-009, REQ-SAFE-011 |
| SM-11 | Alarm collector and safe state | latent faults only | u_sfty_mon | o_sfty_alarm[1:0] | each value of i3c_sfty_inj.sel in turn (implemented) | HSR-13, HSR-14 | REQ-SAFE-010, REQ-SAFE-011 |
| SM-12 | SoC clock monitor | u_csr, u_host own logic | no block of its own | SoC clock alarm | by the integrator (AOU-06) | - | assumption of use AOU-06 |
| SM-13 | SoC reset monitor | u_csr, u_host own logic | no block of its own | SoC reset alarm | by the integrator (AOU-07) | - | assumption of use AOU-07 |
| SM-14 | SoC LBIST and MBIST | latent faults only | no block of its own | SoC self-test result | by the integrator (AOU-08) | - | assumption of use AOU-08 |

**Implemented at integration, outside this IP, and credited in the result above:** SM-12 SoC clock monitor (AOU-06), SM-13 SoC reset monitor (AOU-07), SM-14 SoC LBIST and MBIST (AOU-08). The credit is valid only when the integrator fulfils the named assumption of use. Without it the IP alone has the result FAIL, score 83.9.

| Hardware safety requirement | Text | HDS requirement |
|---|---|---|
| HSR-01 | The engines shall check parity and CRC of the bus as the protocol defines. | REQ-FUNC-006 |
| HSR-02 | The stall and stretch timers shall end a blocked transfer. | REQ-FUNC-011 |
| HSR-03 | APB address, control and data shall be covered by an error detecting code in both directions. | REQ-SAFE-002 |
| HSR-05 | A second register block shall be compared with the first one. | REQ-SAFE-003 |
| HSR-06 | Each queue word and its index shall be covered by a SECDED code, for flop and RAM storage. | REQ-SAFE-004 |
| HSR-07 | u_host, the queue control and the three controller engines shall run in lockstep on the core clock. | REQ-SAFE-005 |
| HSR-08 | ASIL D: the core-clock part of the target core shall run in lockstep. | REQ-SAFE-005 |
| HSR-10 | ASIL D: the checker shall also cover command codes, HDR modes, requests and acknowledge bits. | REQ-SAFE-007 |
| HSR-11 | The pad monitor shall compare driven and seen levels with own synchronizers and release the lines. | REQ-SAFE-008 |
| HSR-12 | The watchdog shall not be switched off after the lock, and its limit shall not exceed 4 ms. | REQ-SAFE-009 |
| HSR-13 | The alarm output shall use two rails of opposite value. | REQ-SAFE-010 |
| HSR-14 | Each listed mechanism shall have an error injection in front of its detector, with key, one-shot control and armed status; SM-02 uses its limit register. | REQ-SAFE-011 |

Assumptions of use for the integrator:

| ID | Assumption |
|---|---|
| AOU-01 | The integrator confirms SG-01 to SG-04, their ASIL, safe states and FTTI against the hazard analysis of the item. The IP detects and reports within the first half of the FTTI; the SoC reacts in the second half. |
| AOU-02 | The IP may use 10 % of the item target: 10 FIT for ASIL B and 1 FIT for ASIL D. All base failure rates are placeholders until the foundry supplies data. |
| AOU-03 | Software or the sensor protects SDR read data and I2C data on the bus by a CRC and a counter, because the bus standards define no check code for them. No credit is taken for it in the FMEDA. |
| AOU-04 | The SoC generates the code of APB address, control and write data, checks the code of the read data, and supervises PREADY with a time-out. |
| AOU-05 | The SoC monitors supply and temperature, and locks scan mode during operation. |
| AOU-06 | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-07 | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-08 | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. |
| AOU-09 | Software runs the error injection of every mechanism at every power-up, sets the lock, and keeps the stretch limit between 1 and 4000 us. |
| AOU-10 | The SoC evaluates both rails of the alarm output and reaches the safe state of the item within the second half of the FTTI. |

Details: [Safety model](../../safety/asil_d/safety.json), [Safety specification](../../safety/asil_d/vlsit_i3c_safety_spec.md), [FMEDA workbook](../../safety/asil_d/vlsit_i3c_fmeda.xlsx), [Protection diagrams](../../safety/asil_d/vlsit_i3c_safety.drawio).
<!-- VLSIT_SAFETY_END -->

## 19. Requirement-to-verification traceability

All entries are planned. Results are added when the RTL exists.

| Requirement ID | RTL module/location | Test/property | Verification method / analysis | Configuration |
|---|---|---|---|---|
| REQ-FUNC-001 | m_i3c_ctrl_cmd, m_i3c_host | TEST-001, TEST-021, SVA-006, COV-001, COV-002 | Directed, random | CFG-CTRL, CFG-FULL, CFG-I2C |
| REQ-FUNC-002 | m_i3c_ctrl_cmd | TEST-002, COV-001 | Directed, random | CFG-FULL |
| REQ-FUNC-003 | m_i3c_ctrl_bit, m_i3c_ctrl_cmd | TEST-003, TEST-021, COV-001, COV-002 | Directed, random | CFG-CTRL, CFG-FULL, CFG-I2C |
| REQ-FUNC-004 | m_i3c_tgt_sdr, m_i3c_tgt_core | TEST-004, TEST-022, TEST-030, COV-001 | Directed, random | CFG-FULL, CFG-TGT |
| REQ-FUNC-005 | m_i3c_ctrl_bit, m_i3c_pad | TEST-005, TEST-006, COV-001 | Directed | CFG-FULL |
| REQ-FUNC-006 | m_i3c_ctrl_hdr, m_i3c_tgt_hdr | TEST-007, COV-001, COV-002 | Directed, random | CFG-CTRL, CFG-FULL |
| REQ-FUNC-007 | m_i3c_host, m_i3c_ctrl_hdr, m_i3c_tgt_hdr | TEST-008, COV-001, COV-002 | Directed, random | CFG-FULL |
| REQ-FUNC-008 | m_i3c_tgt_ccc, m_i3c_tgt_sdr | TEST-009, COV-001 | Directed | CFG-FULL |
| REQ-FUNC-009 | m_i3c_host | TEST-010, SVA-009, COV-001 | Directed, formal | All |
| REQ-FUNC-010 | m_i3c_ctrl_bit | TEST-011, COV-001 | Directed | CFG-FULL |
| REQ-FUNC-011 | m_i3c_ctrl_cmd, m_i3c_ctrl_bit | TEST-012, SVA-008, COV-001 | Directed, random | CFG-CTRL |
| REQ-IF-001 | m_i3c_pad | TEST-013, SVA-002 | Checker in every test | All |
| REQ-IF-002 | m_i3c_pad | TEST-013, SVA-003 | Checker in every test | All |
| REQ-IF-003 | m_i3c_pad, m_i3c_ctrl_bit | TEST-013, SVA-001 | Checker in every test | All |
| REQ-IF-004 | m_i3c_pad | TEST-013, SVA-003 | Checker in every test | All |
| REQ-IF-005 | m_i3c_pad, m_i3c_ctrl_bit | TEST-013, SVA-004 | Checker in every test | All |
| REQ-IF-006 | m_i3c_ctrl_bit, m_i3c_pad | TEST-013 | Checker in every test | All |
| REQ-IF-007 | m_i3c_pad | TEST-014 | Directed | All |
| REQ-IF-008 | m_i3c_tgt_sdr, m_i3c_pad | TEST-011 | Directed | CFG-FULL |
| REQ-IF-009 | m_i3c_pad | TEST-013, SVA-005 | Checker in every test | All |
| REQ-IF-010 | m_i3c_tgt_sdr, m_i3c_pad | TEST-015 | STA, gate simulation | CFG-FULL, CFG-TGT |
| REQ-IF-011 | m_i3c_host | TEST-016, COV-004 | Random | All |
| REQ-CLK-001 | m_vlsit_csr_i3c | TEST-017 | Random, CDC analysis | All |
| REQ-CLK-002 | All modules | TEST-018 | Synthesis and STA | All |
| REQ-RESET-001 | m_i3c_pad | TEST-014 | Directed | All |
| REQ-PARAM-001 | m_i3c_top | TEST-019 | Elaboration | Illegal sets |
| REQ-RTL-001 | All modules | TEST-020, SVA-007 | Lint, synthesis | All |
| REQ-SAFE-001 | All modules | TEST-023, SVA-010 | Regression | CFG-FULL |
| REQ-SAFE-002 | m_i3c_sfty_mon, m_i3c_sfty_ecc | TEST-024 | Directed, random | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-003 | m_i3c_sfty_dcls, m_i3c_sfty_mon | TEST-024 | Directed, random | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-004 | m_i3c_fifo, m_i3c_sfty_ecc | TEST-025 | Directed, random | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-005 | m_i3c_sfty_dcls | TEST-026, SVA-011 | Fault injection | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-006 | m_i3c_sfty_dcls, m_i3c_tgt_cdc | TEST-026 | Inspection, CDC analysis | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-007 | m_i3c_sfty_tgt | TEST-027 | Random, fault injection | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-008 | m_i3c_sfty_mon, m_i3c_pad | TEST-028 | Directed | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-009 | m_i3c_sfty_mon | TEST-028 | Directed | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-010 | m_i3c_sfty_mon, m_i3c_ctrl_cmd | TEST-029, SVA-010 | Directed | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-011 | m_i3c_sfty_mon, m_i3c_tgt_sdr, m_i3c_tgt_hdr, m_i3c_ctrl_hdr | TEST-029 | Directed | CFG-ASILB, CFG-ASILD |
| REQ-SAFE-012 | m_i3c_host, m_i3c_sfty_mon | TEST-023 | Directed | All |

## 20. Assumptions, dependencies, and decisions

| ID | Type | Assumption / dependency / unresolved decision | Technical impact / version / configuration | Resolution / status |
|---|---|---|---|---|
| ASM-001 | Assumption | The systems and numbers of section 1.4 are proposed by the author. | They set the queue sizes and the test workloads | Open: user to confirm |
| ASM-002 | Assumption | The core clock is at least 200 MHz for 12.5 MHz I3C. At 200 MHz the 2 to 3 cycles of the synchronizer take up to 15 ns, which still fits the SCL high time. | Slower clocks need a slower SCL | Confirmed by the user 2026-12-28 |
| ASM-003 | Assumption | 0.30 ns covers clock-to-Q, setup and uncertainty at 600 MHz. | Time per gate in 13.1 | Open: replace when a library is chosen |
| ASM-004 | Assumption | SDA edges that matter are at least 24 ns apart. | Depth budget of CLK-SDA | Open: check with the pattern timing of REF-003 |
| ASM-005 | Assumption | Split of the 12 ns read budget in DP-005. | Pad selection | Open: replace with pad data |
| ASM-006 | Assumption | Error responses are always on and the non-secure check is always off, so the IP has no ports for them. | APB behaviour of section 11.4 | Confirmed by the user 2026-12-23 |
| DEP-001 | Dependency | Pads meet section 6.5.8. | I2C and I3C electrical compliance | Integrator |
| DEP-002 | Dependency | Library modules for synchronizer, asynchronous FIFO, tie, XOR, gates, buffer and multiplexers. | `000_Common` of the same repository: m_vlsit_afifo_cell_sync, m_vlsit_tie, m_vlsit_sfifo_ram_macro, VLSIT_CELL_XOR2, VLSIT_CELL_AND2, VLSIT_CELL_NAND3, VLSIT_CELL_BUF, VLSIT_CELL_MUX2, VLSIT_CELL_CKMUX2 | Closed 2026-12-23: names in DEC-013 |
| DEP-003 | Dependency | CSR workbook with short names for the HCI registers and the name table of section 11.1. | HCI drivers work by offset | Closed 2026-12-23: workbook 1.0 written |
| DEP-004 | Dependency | Read path of the generated register block may exceed 15 gates with 32 devices (DP-009). | Needs a read pipeline option in APB-CSR-Generator, or `PARA_DEV_NUM` at most 16 at 600 MHz | Closed 2026-12-24 by DEC-032: the path has two core periods, so it meets the limit without a read pipeline |
| DEC-001 | Decision | HDR-BT uses dedicated VLSIT command registers. | HCI drivers are not affected | Decided by the user 2026-12-23 |
| DEC-002 | Decision | HCI PIO mode only, with DMA request and acknowledge. | No system memory access | Follows from the APB4 choice 2026-12-23 |
| DEC-003 | Decision | The target registers form a separate block at 0x1800 inside the HCI range, with a vendor capability header (ID 0xC0 to 0xCF). | Found by HCI software and also usable without the controller role | Decided by the user 2026-12-23 |
| DEC-004 | Decision | HDR-BT reads clocked by the target are not supported. REF-003 makes them optional (PDF p313, p346). | SCL has one driver at all times except handoff | Decided by the user 2026-12-23 |
| DEC-005 | Decision | The IP does not stretch SCL as an I2C target. | A read is not acknowledged when no byte is ready. When data runs out inside an I2C read, SDA is released, so the I2C controller reads 0xFF, and the IP reports an underflow | Decided by the user 2026-12-23 |
| DEC-007 | Decision | 12 modules: the bus event detector is a function block of m_i3c_tgt_sdr, and the pad stage stays a separate module. | Hierarchy of section 14.2; 11 module specifications | Decided by the user 2026-12-23 |
| DEC-008 | Decision | HCI registers keep the HCI interrupt model (status enable, signal enable, force). The VLSIT events use the raw, enable, injection and status set in two groups, one for the controller and one for the target. | Two interrupt models in one IP; the two drivers share no enable register | Decided by the user 2026-12-23 |
| DEC-009 | Decision | Standby settings are sampled when the standby role is enabled, in place of a write lock. The deep-sleep bit is not set-only. | Small difference from REF-005 section 7.7.11; the generator cannot express these access types | Decided by the user 2026-12-23 |
| DEC-010 | Decision | Combo commands, automatic IBI read commands, IBI timestamps, scheduled commands and IBI credits of HCI are not supported. | All are optional; the capability bits read 0 | Decided by the user 2026-12-23 |
| DEC-006 | Decision | Waveform plan: 22 figures, WF-001 to WF-022. | Section 10.3 | Decided by the user 2026-12-23 |
| DEC-011 | Decision | The module specifications add 25 waveforms, MWF-01 to MWF-03 in each file. | They cover module functions that WF-001 to WF-022 do not show | Decided by the user 2026-12-23 |
| DEC-012 | Decision | The two crossing FIFOs are written in m_i3c_tgt_core, because SCL stops at any time and the library FIFO needs clock edges after the last write. Rules: (1) the Gray write pointer changes on the SCL edge that stores the byte; (2) a new core pointer is visible after two SCL edges, with no output stage; (3) left-over bytes are discarded by moving the read start point, with no handshake that needs SCL. | 4 entries each way; receive 12 bits, transmit 9 bits | Decided by the user 2026-12-23 |
| DEC-013 | Decision | Library modules come from `000_Common`: synchronizer m_vlsit_afifo_cell_sync, tie m_vlsit_tie, macro wrapper m_vlsit_sfifo_ram_macro, pad cells VLSIT_CELL_XOR2, VLSIT_CELL_AND2, VLSIT_CELL_NAND3, VLSIT_CELL_BUF, VLSIT_CELL_MUX2, VLSIT_CELL_CKMUX2 (AND2, NAND3 and BUF were added with DEC-028). | Replaces the placeholder names of draft 0.4 | Author choice 2026-12-23, follows from the only library of the repository |
| DEC-014 | Decision | The DCT register banks are named i3c_dct_ph, i3c_dct_pl and i3c_dct_ch. | The longer names gave generated names above 30 characters (rule NAM-07). Offsets and fields are unchanged | Author choice 2026-12-23 |
| DEC-015 | Decision | Code coverage of the RTL testbench: line and toggle, plus functional coverage. | Section 15.3 | Decided by the user 2026-12-23 |
| DEC-016 | Decision | The register workbook turns the register event ports on (they were specified in section 11.1 but missing in the workbook). Generator v3.7 gives a hardware load of an `rwi` field priority over a software write, so the IP blocks the load in the cycle of a write event to that register; the behavior of section 11.3 does not change. | Sections 11.1, 11.3 | Implementation choice made during the RTL work, 2026-12-23 |
| DEC-017 | Decision | A forced queue level bit of `i3c_pio_intr_frc` stays set until software writes 0. Forced event bits clear themselves. | Section 11, interrupt test | Implementation choice made during the RTL work, 2026-12-23 |
| DEC-018 | Decision | The phase counter of the bit engine counts up, because the low time of a bit belongs to an operation that is known only after the counter has started. | M05 section 7.1 | Implementation choice made during the RTL work, 2026-12-23 |
| DEC-019 | Decision | A device that takes the role by handoff keeps it with `bus_en` = 0 until software writes `bus_en` = 1 once. | Section 11.2.9; the sequence never set the bit in the standby device | Author choice, confirmed by the user 2026-12-24 |
| DEC-020 | Decision | After a handoff the old controller of an I3C bus keeps its spike filter bypassed. | Section 6.2; the filter would remove SCL pulses of 40 ns before the next 7'h7E header | Author choice, confirmed by the user 2026-12-24 |
| DEC-021 | Decision | `i3c_t_cmd` holds the command bytes of the message entry read last. It reads 0 after a read of the empty queue. | Section 11.2.7, MD04 and MD05 | Author choice, confirmed by the user 2026-12-24 |
| DEC-022 | Decision | Write events of the queue ports pass one more register stage in the host block. | One core cycle more from the APB write to the queue; needed for REQ-CLK-002 | Author choice, confirmed by the user 2026-12-24 |
| DEC-023 | Decision | Command engine: a write response gives the number of bytes moved; a private read of length 0 is refused (0xA); every command gives one response whatever its `roc` bit; the only end-transfer type is 1; an abort does not cut the service of a target request; one IBI status word is written for each segment (DEC-029); a byte that finds the queue full until the time-out is lost and not counted. This is decided when its ninth bit is prepared, so space that appears later does not change it. | M04; behaviour of cases that the HCI leaves to the host | Author choice, confirmed by the user 2026-12-24 |
| DEC-024 | Decision | HDR engine: a frame with an error ends with the exit pattern also when the next command keeps the mode; error priority is abort, checksum, parity, framing, refused, ended early; HDR-DDR commands with an odd length and reads of length 0 are refused; an HDR-BT write waits for its first data before the START. | M06 and M09 | Author choice, confirmed by the user 2026-12-24 |
| DEC-025 | Decision | Target requests: a request that is not allowed gives result 3 at once; a Hot-Join device takes part in ENTDAA only after its request; words left in the transmit queue need `tx_rst`; the limits MRL and MWL are reported to software and not enforced by hardware. | M07, M08 and M10 | Author choice, confirmed by the user 2026-12-24 |
| DEC-026 | Decision | Target commands: only DEFTGTS, SETBUSCON and DEFGRPA give their data to software; virtual targets share the limits and the event enables; group addresses accept direct writes only of ENEC, DISEC, ENTASx, SETMWL, SETMRL, ENDXFER and RSTGRPA. | M08 | Author choice, confirmed by the user 2026-12-24 |
| DEC-027 | Decision | Depth of the target: the HDR engine gives address and direction to the SDR engine one SCL period before the last header pair, so the match is registered; the status bytes of direct CCCs are sampled up to one SCL period earlier; the flush conditions of the transmit FIFO are registered. The timing on the bus does not change. | M07, M08, M09, M10 | Author choice, confirmed by the user 2026-12-24 |
| DEC-028 | Decision | The target enable waits for the value at the pad (PAD-10). REQ-IF-004 has no exception. The mark of a first bit of 1 ends with the release of SDA; assertion X8 checks that the gate is closed before the SCL falling edge at which it is used. Two buffers in the value input of the gate and EXC-008 keep the wait flag ahead of the value at an SCL rising edge. | Two gates more in the enable path; they delay the enable only when the first bit is a 0 after an end-of-data bit of 1; no change on the bus | Author choice under the user instruction of 2026-12-24, confirmed by the user 2026-12-25 |
| DEC-029 | Decision | `i3c_que_thr.ibi_seg` sets the segment size of an IBI payload in words. 0 acts as 1, values above 63 act as 63. A segment also ends when the queue has no space for data, so a segment size above the queue depth cannot lock the queue. The threshold `ibi_sts` counts status words. One long segment can fill the queue with one status word, so software uses `ibi_sts` = 1 unless `ibi_sts` segments of `ibi_seg` + 1 words fit in the queue; otherwise no interrupt comes and SCL waits until the stall limit. | The reset value 1 gives one status word for each data word, as before | Author choice under the user instruction of 2026-12-24, confirmed by the user 2026-12-25 |
| DEC-030 | Decision | `i3c_hc_ctrl.i2c_dev` = 0 on a bus declared as pure I3C refuses I2C transfers with error 0xA and without bus traffic. It has no effect on the other bus types. | Software error is reported and not sent to a bus without I2C devices | Author choice under the user instruction of 2026-12-24, confirmed by the user 2026-12-25 |
| DEC-031 | Decision | An HDR-DDR write that ends with a framing error or early keeps the second byte of its last good word. The byte and the end of the message share one entry of the crossing. | The parity of that word was already good. Length and data are complete | Author choice under the user instruction of 2026-12-24, confirmed by the user 2026-12-25 |
| DEC-032 | Decision | The read multiplexer and the write address decoder of the generated register block have two core periods from the stored address (DP-009, EXC-001). | The request passes two synchronizer flops after the address is stable; assertion X7 checks it | Author choice under the user instruction of 2026-12-24, confirmed by the user 2026-12-25 |
| DEC-033 | Decision | The recovery pulse that reads SDA = 1 becomes a START in the same SCL high phase. The START and the STOP of a recovery release a high SDA to the pull-up. Only the HDR exit pattern, which comes after a START, drives SDA high. If another device pulls SCL low first, no START is made from that pulse. | A target in the middle of a byte could send a 0 in the next bit. SCL therefore does not fall again before the START, and the IP never drives a 1 against that target (REQ-IF-003) | Author choice under the user instruction of 2026-12-24, confirmed by the user 2026-12-25 |
| DEC-034 | Decision | m_i3c_top holds instances only. Combined signals moved to the module that owns the function: abort in m_i3c_ctrl_cmd; standby enable in m_i3c_ctrl_bit, m_i3c_host and m_i3c_tgt_core; standby events, HDR enables of the target and the parameter checks in m_i3c_host; identity vectors of the virtual targets in m_i3c_tgt_core. Each role and HDR module is always instantiated and builds its logic or its idle outputs from `PARA_EN_CTRL` or `PARA_EN_TGT`. | Rule HIE-02 of REF-008; the behavior of the IP does not change | Decided by the user 2026-12-25 |
| DEC-035 | Decision | EXC-005 has three limits instead of 10 ns for all paths: 10 ns for the event toggles, 3 ns for the counter of the SDA falls, and 3 ns from CLK-SCL to CLK-SDA. EXC-009 to EXC-011 are added for crossings that had no exception. | With 10 ns a late SCL level or counter could give a false START or a wrong pattern count, because SDA data moves 3 ns from the SCL edge | Author choice under the user instruction of 2026-12-25 to write the SDC file, confirmed by the user 2026-12-25 |
| DEC-036 | Decision | The target switches its spike filter off with the SCL rising edge of the acknowledge bit of the first 7'h7E header, not with the falling edge that ends it. | A falling edge passes the filter 50 ns late. A controller that uses 40 ns pulses directly after this bit was not followed (BUG-027). REF-003 section 4.3.2.1.1 gives no time for the switch | Decided by the user 2026-12-26 |
| DEC-037 | Decision | Paths of 16 gates are accepted in CLK-CORE. The design goal stays 15 gates. | Usable time for each gate falls from about 91 ps to about 86 ps at 600 MHz. The paths to the read pointer of the command queue are not restructured. Synthesis with the target library has to confirm them | Decided by the user 2026-12-26 |
| DEC-038 | Decision | The reset value of `i3c_tm_start.cbp` is 13 cycles (21.7 ns) instead of 12 (20.0 ns). | The margin to the minimum of 19.2 ns grows from 0.8 ns to 2.5 ns. The SDC permits a skew of 1.0 ns between SCL and SDA, which 12 cycles did not cover (BUG-028). Each STOP takes 1.7 ns longer | Decided by the user 2026-12-26 |
| DEC-039 | Decision | The output delay of the first acknowledge includes the delay of the spike filter. | REF-003 does not say if the output delay limit holds while the filter is on. This header uses open-drain times, so the set-up time is kept (DIS-001 in `verification/model_register.json`) | Decided by the user 2026-12-26 |
| DEC-040 | Decision | The safety mechanisms are selected by `PARA_ASIL_TARGET` (0, 1, 2) and are built in five new modules. | Section 18; value 0 keeps the function of version 1.0 | Approved by the user 2026-12-27 (plan version 1) |
| DEC-041 | Decision | The register copy SM-04B is used for ASIL B too, in place of the signature SM-04A. | The lockstep copy needs the settings in any case, so a signature would save nothing | Approved by the user 2026-12-27 (plan version 1) |
| DEC-042 | Decision | The lockstep copy runs 2 cycles behind. Synchronizers, target engines and queue memories exist once; their outputs reach the copy through 2 delay flops. | One clock domain inside the copy | Approved by the user 2026-12-27 (plan version 1) |
| DEC-043 | Decision | A difference of the settings counts as an error after 32 core cycles. | The two copies take a software write at different times | Author choice, confirmed by the user 2026-12-28 |
| DEC-044 | Decision | m_i3c_tgt_core is split. m_i3c_tgt_cdc takes all flops of the SCL domain and all synchronizers. | The function and the cycle behaviour stay the same | Approved by the user 2026-12-27 (plan version 1) |
| DEC-045 | Decision | The code ports and the alarm port exist in every build. | One port list for all parameter values | Approved by the user 2026-12-27 (plan version 1) |
| DEC-046 | Decision | The alarm has two rails with separate enable registers. The SoC has to treat equal rails as an alarm. | A stuck rail or a lost enable bit is visible | Author choice, confirmed by the user 2026-12-28 |
| DEC-047 | Decision | A push at full and a read of empty set `i3c_sfty_sts.ovf` and `i3c_sfty_sts.unf` in every build. | Closes the missing status of ERR-002 | Approved by the user 2026-12-27 (plan version 1) |
| DEC-048 | Decision | `i3c_tm_str` keeps its reset value and can still be set to 0. The watchdog SM-10 limits the time in a safety build. | No change for existing software | Approved by the user 2026-12-27 (plan version 1) |
| DEC-049 | Decision | A transient fault that leaves the two copies in different states is cleared by a hardware reset, not by a resynchronization. | Section 11.2.11 | Author choice, confirmed by the user 2026-12-28 |
| DEC-050 | Decision | The bus checker gives no result where the bus alone does not allow a certain answer. | Prevents false alarms; M15 lists the cases | Author choice, confirmed by the user 2026-12-28 |
| DEC-051 | Decision | The output flops of the controller in m_i3c_pad have a second copy in m_i3c_sfty_dcls, driven by the second copy of the engines, 2 cycles behind. The copy uses the pad settings of the first register block, delayed by 2 cycles. | Fault 604 of the fault injection campaign: a wrong SDA value of one cycle ended a message without an alarm. A second set of flops inside m_i3c_pad was rejected, because synthesis may merge equal flops | Solution A1, approved by the user 2026-12-29 |
| DEC-052 | Decision | The clear of the SCL side after a switch-off of the target stays until the first SCL clock after the switch-on, and the filter of the pads is on from the switch-on to this clock. | The flops of the SCL side need an SCL edge to clear. On a quiet bus the old state survived (BUG-036) | Fix approved by the user 2026-12-30 |
| AOU-01 to AOU-10 | Assumption of use | Conditions for the integrator, listed in section 18.7. | `PARA_ASIL_TARGET` > 0 | Confirmed by the user 2026-12-27 |
| ASM-007 | Assumption | REQ-IF-004 had one exception after an end-of-data bit of 1. | None | Closed 2026-12-24 by DEC-028: no exception |
| ASM-008 | Assumption | `i3c_hc_ctrl.i2c_dev` and `i3c_que_thr.ibi_seg` had no effect. | None | Closed 2026-12-24 by DEC-029 and DEC-030 |

## 21. Glossary

| Term / acronym | Definition |
|---|---|
| ACK / NACK | Acknowledge / not acknowledge: SDA low or high in the ninth bit |
| AOU | Assumption of use: a condition that the integrator has to fulfil |
| APB | Advanced Peripheral Bus of Arm AMBA |
| ASIL | Automotive safety integrity level, A to D |
| BCR / DCR | Bus and device characteristics registers of an I3C device |
| CCC | Common command code: a command that every I3C device understands |
| CDC / RDC | Clock domain crossing / reset domain crossing |
| CE0 to CE3 | Error types of an I3C controller |
| CRC | Cyclic redundancy check |
| CSR | Control and status register |
| DAA | Dynamic address assignment |
| DAT / DCT | Device address table / device characteristics table of HCI |
| DCLS | Dual-core lockstep: two copies of a logic, one delayed, with a comparator |
| DISEC | Command that disables events such as interrupts of a target |
| DMA | Direct memory access |
| ECC | Error correcting code |
| ENTDAA | Command that starts dynamic address assignment |
| Fm / Fm+ / Sm | I2C Fast-mode, Fast-mode Plus and Standard-mode |
| FMEDA | Failure modes, effects and diagnostic analysis |
| FSM | Finite-state machine |
| FTTI | Fault tolerant time interval |
| GETACCCR | Command that gives the controller role to another device |
| HCI | Host controller interface: the MIPI register model of a controller |
| HDR-BT | High data rate bulk transport mode |
| HDR-DDR | High data rate mode with data on both SCL edges |
| High-Keeper | Weak pull-up that keeps a line high but can be overdriven by every device |
| Hot-Join | Request of a device that joins a running bus |
| IBI | In-band interrupt |
| MDB | Mandatory data byte: first byte after an in-band interrupt |
| OD / PP | Open drain / push-pull |
| PID | 48-bit provisioned identifier of an I3C device |
| PIO | Programmed input and output: data moves through register ports |
| SDC / STA | Synopsys design constraints / static timing analysis |
| SDR | Single data rate mode |
| SECDED | Single error correction, double error detection |
| SM | Safety mechanism |
| Sr | Repeated START |
| T bit | Ninth bit of an I3C byte: parity for a write, end of data for a read |
| TE0 to TE6 | Error types of an I3C target |
| Virtual target | One of several logical targets behind the same pads |

## 22. References used to shape this template

These sources shaped the layout of the document. They are not requirements; section 2.1 lists the normative documents.

1. Arm, *Introducing the Arm architecture*: separates architecture, technical reference and integration documents.
2. Arm, *CoreLink SIE-200 System IP for Embedded Technical Reference Manual*, DDI 0571: example of a functional description with ports and timing.
3. Synopsys, *DesignWare IP directory* and *Using DW_ahb_dmac in an AXI Subsystem*: examples of configuration and integration chapters.
4. Synopsys, *What Is Static Timing Analysis?*: meaning of false and multicycle paths.
