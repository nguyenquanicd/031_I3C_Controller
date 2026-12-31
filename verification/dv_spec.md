# I3C Controller - Design Verification Specification

| Item | Value |
|---|---|
| Document | dv_spec.md |
| IP | I3C controller and target, top `m_i3c_top`, folder 031_I3C_Controller |
| Version | 0.7 |
| Issue | as-built |
| Date | 2027-01-01 |
| Status | Version 0.7 adds T42 to T45, corrects the statements about seeds (2027-01-01) and is not reviewed yet. Version 0.6 is approved by Nguyen Quan on 2026-12-28 with T34 to T39, before all results of these tests were in the document. Version 0.6 adds the safety mechanisms: T34 to T39, `i3c_sfty_chk`, the fault injection campaign and the configurations of `PARA_ASIL_TARGET`. |
| Author | AI agent, Claude Opus 5.6 |
| Companion documents | vplan.csv, model_register.json, coverage_report.md, bug_report.md, review_ledger.md, waveforms_sim/waveform_compare.md, logs/ |
| Diagram source | figures/dv_env.drawio, figures/dv_tb.drawio |

**How to read this document.** Every result was read from a file in `logs/`; sections 9 and 10 give the date of each run, from 2026-12-26 to 2026-12-30. Paths are relative to the folder `verification`. Where no file shows a fact, the text says "not measured" or "not implemented". Sections 2 to 8 describe the method, sections 9 to 11 the inventory and the results, section 12 the gaps. The tests were written from the specification, not from the RTL.

---

## 1. Introduction

### 1.1 Purpose

This document lets a verification engineer review the environment, the tests, the results and the gaps without reading the code first.

### 1.2 Scope

In scope:

- The RTL of `../rtl/filelist.f` with top `m_i3c_top` and default parameters (CFG-FULL).
- The bench, its checkers, the independent I3C models and 33 integrated testcases.
- Results of 2026-12-26.

Out of scope:

- Formal verification: not planned by the user for this phase; see G4.
- Gate level simulation and timing analysis: no target library exists; see G5.
- Simulation of reduced configurations: only elaborated and linted; see G3.

### 1.3 References

| Key | Document |
|---|---|
| HDS | `../spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md`, sections 6, 10, 11, 12, 15 |
| I3C | MIPI I3C Basic v1.0, v1.1.1 and v1.2 (REF-001 to REF-003 of the HDS) |
| I2C | NXP UM10204 (REF-004) |
| APB | Arm IHI 0024 (APB4) |

### 1.4 Abbreviations

| Term | Meaning |
|---|---|
| DUT | Design under test: one instance of `m_i3c_top` |
| BFM | Bus functional model |
| CCC | Common command code |
| IBI | In-band interrupt |
| CDC | Clock domain crossing |

### 1.5 DUT boundary (R-298)

| Item | Value | Source |
|---|---|---|
| Top module and parameters | `m_i3c_top`, default values | `../rtl/m_i3c_top.sv` |
| Inside the DUT | All 12 modules, the generated register block and the shared library cells | `../rtl/filelist.f` |
| Modelled by the environment | Pads, spike filters, pull-ups, keepers, APB manager, DMA acknowledge, I2C device, open-drain controller, independent I3C controller and two independent I3C targets | `tb/` |
| Clocks and resets at the boundary | `i_clk_core` 600 MHz, `i_clk_apb` 200 MHz (T14: random ratio, T15: 200 MHz core of device B); both resets active low, released together 200 ns before the first access | `tb/tb_i3c_top.sv` |

### 1.6 Superseded documents (R-297)

| Earlier document | What it held | Replaced by section |
|---|---|---|
| None | - | - |

---

## 2. Verification strategy

### 2.1 Goals

1. Every frame of the DUT follows the bus format and timing, judged by checkers that read only the lines and the pad pins.
2. Data written by software on one side arrives unchanged on the other side, in every transfer mode.
3. Each defined error gives its defined report, and the next transfer works.
4. No line has two opposite drivers, and no line floats.
5. No information is lost in the clock domain crossings with random synchronizer delay.

### 2.2 Levels

| Level | Scope | Location | Simulator or tool | Oracle |
|---|---|---|---|---|
| Qualification | Tests against one fault each | `scripts/negative.py` | Verilator | The test must fail |
| System | Two complete IPs on one bus | `tb/`, `tests/` T01 to T24 | Verilator | Tests, monitor, assertions, i3c_ref_host |
| System, independent peer | One IP, as controller or as target, with the independent I3C models | `tb/i3c_ref_*.sv`, `tests/` T25 to T32 | Verilator | Models written from I3C Basic, tests, monitor, assertions |
| System, host side | The register, interrupt, DMA and queue side of each IP | `tb/i3c_ref_host.sv`, in every test; T33 | Verilator | Model written from the HDS and the CSR workbook |
| Static | Lint, rules, parameter sets, logic depth | `../rtl` | Verilator, yosys | Tool rules |

### 2.3 Principles

- **Independent oracles.** The monitor, the I2C device and the bus checkers were written from the standards and the HDS. They share no code with the RTL.
- **Independent I3C peer.** The I3C models were written only from I3C Basic v1.2 and UM10204, by two agents that had neither the RTL nor the HDS nor the bench. Each agent wrote one side of the bus.
- **Independent host-side model.** `i3c_ref_host` predicts read data, interrupts, DMA requests and queue levels from the APB traffic. It reads no signal inside the DUT.
- **The tools judge, not the author.** Section 8.4 gives the pass rule.
- **Fail before, pass after.** Each testcase was run against one deliberate fault.
- **Evidence is kept.** Merged logs, coverage and waveforms are in `logs/` and `waveforms_sim/`.
- **Time and resource budget.** At most 15 minutes for one simulation; the bench stops after 6 ms of simulated time.

### 2.4 Method allocation

| Feature group (specification) | Unit level | Block / system level | Reference model | Monitor or assertion checks | Status of the method |
|---|---|---|---|---|---|
| SDR and CCC | - | T01, T02, T14, T18, T25, T28, T32 | Scoreboard in T14; i3c_ref_ctrl, i3c_ref_tgt | Monitor, I3C1 to I3C24 | Measured |
| Requests and Hot-Join | - | T03, T04, T24, T26, T30 | i3c_ref_ctrl, i3c_ref_tgt | Monitor | Measured |
| I2C | - | T05, T13, T17, T20, T24 | I2C device | I2C1 to I2C21 | Measured |
| Order of value and enable at the pad | - | T22 with one slow cell | - | I3C24, X8 | Measured, `logs/pad_order.log` |
| HDR-DDR and HDR-BT | - | T06, T07, T19, T23, T27, T29 | i3c_ref_ctrl, i3c_ref_tgt with their own CRC-5, CRC-16 and CRC-32 | Framing, parity and checksum in the models | Measured |
| Groups, virtual targets | - | T08, T28, T33 | i3c_ref_ctrl, i3c_ref_host | Monitor | Measured |
| Role handoff | - | T09, T16, T31 | i3c_ref_ctrl, i3c_ref_tgt | I3C14 to I3C18 | Measured |
| Errors, recovery, patterns | - | T10, T11, T18, T19, T27, T29 | i3c_ref_ctrl, i3c_ref_tgt | Monitor | Measured |
| Registers, DMA, interrupts | - | T12, T33 | i3c_ref_host in every test | H1 to H17, APB1 to APB22, X1 to X7 | Measured |
| Clocks and reset | - | T14, T15 | - | X3, X4 | Measured |

### 2.5 Goals that drive the environment

| Goal | Value | Source |
|---|---|---|
| DUT interfaces and protocols | I3C, I2C, APB4, DMA request pairs | HDS section 6 |
| Reference model | Bus level: i3c_ref_ctrl and i3c_ref_tgt; register side: i3c_ref_host and expected values in the tests | User, 2026-12-25; rule R-320 |
| Vertical reuse | Checkers and monitor are passive and can be bound in a SoC bench | - |
| Horizontal reuse | APB BFM, APB checker and I2C device do not depend on this IP | - |
| Configurations to cover | CFG-FULL, CFG-ASILB and CFG-ASILD in simulation; all sets by elaboration | HDS section 8 |
| Expected number of testcases | 39 | Section 9 |
| Tools and licenses available | Verilator, yosys, g++ (all open source) | - |
| Schedule and team skill | Not given | - |

### 2.6 Traceability (R-305)

The plan is `vplan.csv`: one row for each requirement with its scenario, stimulus, checks, coverage points, assertions, tests and combined functions. The list of the requirements, `requirements.txt`, is read from the HDS. The script reads the results from the logs, writes status and evidence back into the plan and writes the table below; it returns an error when the table does not agree with the logs:

```powershell
python scripts/trace.py
python scripts/trace.py --check
```

<!-- TRACE BEGIN -->

| Requirement | Testcases | Checks (check calls, assertion IDs) | Coverage points | Latest result |
|---|---|---|---|---|
| REQ-FUNC-001 | T01, T02, T14, T21, T25, T42 | tk, resp, get_rx, ref_ok; X1, X2 | reg_len_, ccc_ | pass, 29 of 29 runs |
| REQ-FUNC-002 | T03, T04, T24, T26, T42 | tk, ibi_id, segs, ibi_drain, ibi_after_rst, ref_ok | req_result_ | pass, 25 of 25 runs |
| REQ-FUNC-003 | T05, T13, T20, T24 | device memory, resp, refusal 0xA; I2C1-I2C21 | reg_mode | pass, 16 of 16 runs |
| REQ-FUNC-004 | T01, T02, T11, T15, T17, T21, T27 to T30, T32, T33, T43, T45 | tmsg, get_rx, ref_ok | msg_type | pass, 66 of 66 runs |
| REQ-FUNC-005 | T09, T16, T26, T31 | role state, SCL drivers, ref_ok; I3C14, I3C16, I3C17, I3C18 | role_own_ | pass, 16 of 16 runs |
| REQ-FUNC-006 | T06, T19, T23, T27, T29, T44 | tmsg, get_rx, resp, ref_ok | resp_err_1, resp_err_2, msg_type4, msg_type5 | pass, 29 of 29 runs |
| REQ-FUNC-007 | T07, T19, T21, T27, T29, T44 | status word, get_rx, ref_ok | bt_ | pass, 29 of 29 runs |
| REQ-FUNC-008 | T08, T28, T33, T42, T43, T45 | tmsg, group registers, ref_ok | msg_type2, msg_type0_vt1, msg_type1_vt1 | pass, 39 of 39 runs |
| REQ-FUNC-009 | T12, T18 | config register, resp | resp_err_a | pass, 8 of 8 runs |
| REQ-FUNC-010 | T04, T13, T25, T32 | rc frame records, filter pin; I3C2 | - | pass, 16 of 16 runs |
| REQ-FUNC-011 | T10, T18, T28, T43 | stall time, resp | resp_err_6 | pass, 21 of 21 runs |
| REQ-IF-001 | T05 | pad values; I2C15, I2C16 | - | pass, 4 of 4 runs |
| REQ-IF-002 | T22 | inspection of the RTL; I3C21, I3C22, I3C23, I3C24, X8 | - | pass, 4 of 4 runs |
| REQ-IF-003 | All | PAD no contention; I3C3, I3C4 | - | pass, 132 of 132 runs |
| REQ-IF-004 | All | I3C21, I3C22, I3C23, I3C24, X8 | - | pass, 132 of 132 runs |
| REQ-IF-005 | All | I3C14, I3C15 | - | pass, 132 of 132 runs |
| REQ-IF-006 | All | PAD no float; I3C14, I3C15, I3C17, I3C18, I2C17 | - | pass, 132 of 132 runs |
| REQ-IF-007 | T12, T15 | X3 | - | pass, 8 of 8 runs |
| REQ-IF-008 | T04, T13, T32 | filter pin, ref_ok | - | pass, 12 of 12 runs |
| REQ-IF-009 | All | I3C20 | - | pass, 132 of 132 runs |
| REQ-IF-010 | none (static timing) | static timing analysis | - | not run: timing data are needed |
| REQ-IF-011 | T12, T33 | hm_ok; X5, X6, H9-H17 | - | pass, 8 of 8 runs |
| REQ-CLK-001 | T14, T15 | sb in T14; X1, X2, APB1-APB22 | - | pass, 8 of 8 runs |
| REQ-CLK-002 | none (logic depth report) | logic depth tool; X7 | - | accepted, DEC-037 of the design specification |
| REQ-RESET-001 | T12, T15, T33 | register values after reset, hm_ok; X3, X4 | - | pass, 12 of 12 runs |
| REQ-PARAM-001 | none (parameter elaboration) | elaboration result | - | pass, 18 of 18 sets, logs/static_checks.log |
| REQ-RTL-001 | none (lint and rule check) | lint, rule check | - | pass, logs/static_checks.log |
| REQ-SAFE-001 | T34 | sf, hm_ok; S5 | - | pass, 3 of 3 runs |
| REQ-SAFE-002 | T35, T38 | status bit 0, alarm, read data code; S1, S3, S4 | - | pass, 6 of 6 runs |
| REQ-SAFE-003 | T35, T38 | status bit 1, alarm; S3, S4 | - | pass, 6 of 6 runs |
| REQ-SAFE-004 | T36, T38 | data, count, status bits 2 and 9; S3, S4 | - | pass, 6 of 6 runs |
| REQ-SAFE-005 | T37, T38 | status bits 3 and 4, alarm; S6, S7 | - | pass, 6 of 6 runs |
| REQ-SAFE-006 | none (clock domain inspection) | inspection | - | not recorded for this version |
| REQ-SAFE-007 | T37 to T39 | status bit 5, responses, entries; S3, S4 | - | pass, 9 of 9 runs |
| REQ-SAFE-008 | T37, T38 | status bit 6, time to the event, pads released; S8 | - | pass, 6 of 6 runs |
| REQ-SAFE-009 | T37, T38 | status bit 7, time to the event, register values; S3, S4 | - | pass, 6 of 6 runs |
| REQ-SAFE-010 | T35 to T38 | alarm, command count, pads released; S2, S8 | - | pass, 12 of 12 runs |
| REQ-SAFE-011 | T38 | refused, armed, done, one status bit, alarm; S3, S4 | - | pass, 3 of 3 runs |
| REQ-SAFE-012 | T34 | status bits 8 and 10; S4 | - | pass, 3 of 3 runs |

Missing edges found by the script:

- REQ-FUNC-010: no functional coverage point, reached by I3C2
- REQ-IF-001: no functional coverage point, reached by I2C15, I2C16
- REQ-IF-002: no functional coverage point, reached by I3C21, I3C22, I3C23, I3C24, X8
- REQ-IF-003: no functional coverage point, reached by I3C3, I3C4
- REQ-IF-004: no functional coverage point, reached by I3C21, I3C22, I3C23, I3C24, X8
- REQ-IF-005: no functional coverage point, reached by I3C14, I3C15
- REQ-IF-006: no functional coverage point, reached by I3C14, I3C15, I3C17, I3C18, I2C17
- REQ-IF-007: no functional coverage point, reached by X3
- REQ-IF-008: no functional coverage point, reached by filter pin, ref_ok
- REQ-IF-009: no functional coverage point, reached by I3C20
- REQ-IF-010: no simulation test; not run: timing data are needed
- REQ-IF-011: no functional coverage point, reached by X5, X6, H9-H17
- REQ-CLK-001: no functional coverage point, reached by X1, X2, APB1-APB22
- REQ-CLK-002: no simulation test; accepted, DEC-037 of the design specification
- REQ-RESET-001: no functional coverage point, reached by X3, X4
- REQ-PARAM-001: no simulation test; pass, 18 of 18 sets, logs/static_checks.log
- REQ-RTL-001: no simulation test; pass, logs/static_checks.log
- REQ-SAFE-001: no functional coverage point, reached by S5
- REQ-SAFE-002: no functional coverage point, reached by S1, S3, S4
- REQ-SAFE-003: no functional coverage point, reached by S3, S4
- REQ-SAFE-004: no functional coverage point, reached by S3, S4
- REQ-SAFE-005: no functional coverage point, reached by S6, S7
- REQ-SAFE-006: no simulation test; not recorded for this version
- REQ-SAFE-007: no functional coverage point, reached by S3, S4
- REQ-SAFE-008: no functional coverage point, reached by S8
- REQ-SAFE-009: no functional coverage point, reached by S3, S4
- REQ-SAFE-010: no functional coverage point, reached by S2, S8
- REQ-SAFE-011: no functional coverage point, reached by S3, S4
- REQ-SAFE-012: no functional coverage point, reached by S4

<!-- TRACE END -->

REQ-IF-002 and REQ-IF-004: in the regression the value and the enable change at the same time, so the runs above show the function only. The order at the pad is judged in the 18 runs of T22 with one slow cell, `logs/pad_order.log`: I3C24 and X8 pass in all 18.

Decisions of 2026-12-24 (HDS section 20) and their checks:

| Decision | Behaviour | Testcases | Checks |
|---|---|---|---|
| DEC-028, PAD-10 | Target enable waits for the value at the pad | T22 with one slow cell | I3C24, X8 |
| DEC-029 | Segments of an IBI payload; reset of the IBI queue inside an IBI | T24 | segs, ibi_drain, ibi_after_rst |
| DEC-030 | I2C transfer refused without i2c_dev on a pure I3C bus | T24 | resp 0xA, no traffic, device memory |
| DEC-031, OP-011 | Last good word of an HDR-DDR write is complete | T23 | tmsg, get_rx |
| DEC-032 | Register read and write paths with two core periods | All | X7 |
| DEC-033 | Recovery makes the START in the high phase that reads SDA = 1 | T10 | number of bits before the START, no contention |
| DEC-034 | Structural top: no function of its own | All | Whole-top equivalence with the RTL before the change, and the complete regression |
| DEC-023 | A byte lost at the stall time-out is not counted | T24 | ibi_after_to |

Requirements without a test in this bench: REQ-IF-010 (needs timing data), REQ-CLK-002, REQ-PARAM-001 and REQ-RTL-001 (static checks). REQ-IF-002 also needs the inspection of the RTL.

Each row of `vplan.csv` names in the column `combines` the functions that work at the same time in its tests, and in `interaction` why the combination matters (R-246).

---

## 3. Environment options and the user's choice (R-249)

### 3.1 Option summaries

#### Option A: UVM environment

```text
test -> virtual sequence -> APB agent, I3C agent, I2C agent -> DUT; scoreboard, register model
```

- Methodology: agents with constrained random sequences and a register model.
- Reused: nothing available in this repository.
- New testcase: a virtual sequence and a test class.

#### Option B: Module BFM environment with two IPs

```text
test task -> APB BFM -> IP A <-> line model <-> IP B; monitor, checkers, I2C device
```

- Extension of 2026-12-25: an independent I3C controller model and two independent I3C target models on the same lines. A test chooses the peer: the second IP or a model.

- Methodology: SystemVerilog modules and tasks. The second IP is the peer of the first; independent bench drivers cover the target alone (T17) and the I2C side.
- Reused: APB BFM and checkers can be reused.
- New testcase: one task of 10 to 30 lines.

### 3.2 Comparison

| Criterion | Option A | Option B |
|---|---|---|
| Reuse across tests (environment unchanged per test) | High | High |
| Vertical reuse (block to SoC, passive monitors) | High | Checkers and monitor only |
| Horizontal reuse (other IPs, projects) | High | Medium |
| Effort to write one new testcase | About 60 lines | 10 to 30 lines |
| Effort to build the environment | High | Low |
| Simulation speed | Lower | Higher |
| Constrained-random and coverage support | Full | Seeded random, counters |
| Reference model integration | Scoreboard class | Tasks |
| Debug and waveform visibility | Good | Good |
| Tools and licenses needed | Simulator with UVM | Open source |
| Team learning curve | Steep | Flat |
| Main risk | Long build of three agents | An error in both roles of the IP can cancel out |
| Fit for this DUT | Good later | Good now |

### 3.3 Recommendation

Option B, because it runs with the installed open-source tools and gives both roles of the IP real traffic early. Its main risk, an equal mistake in both roles, is covered by the independent I3C models of T25 to T32.

### 3.4 User's choice

| Decision | Value |
|---|---|
| Chosen option | B, extended by independent I3C models that are connected to the design in the same bench |
| User's reason or own idea (verbatim) | "Tôi cần sửa "Môi trường kiểm chứng:", bạn phải dùng I3C độc lập do bạn tự viết theo I3C behavior để kiểm tra design, verifier phải có 1 I3C model độc lập nối với Design, có thể nối thêm vào môi trường hiện tại". In English: the design must be checked with an independent I3C model, written by the author from the I3C behavior and connected to the design; it may be added to the present environment. The user also chose the coverage metrics "line, toggle, functional" |
| Date and person | 2026-12-25, user |

---

## 4. Environment architecture

### 4.1 Block diagrams (R-292, R-296)

![Figure 1 - Environment](figures/dv_env.svg)

*Figure 1 - Environment: the two DUT instances (device A and device B have the same structure and are drawn once), the APB manager, the pad and line models, the I2C device, the independent I3C models, the host-side model, the monitor and the checkers. Legend: a box is a module or, with the second line "(function)", code inside `tb_i3c_top`; an arrow points from the driver to the receiver or from the observed side to the observer. Active: Tests, apb, pscl, psda, Line model, dev, and rc, rt0, rt1 when enabled. Passive: mon, ca, cx, hm, cb, ci, fc. The signals of each connection are listed in 4.6.*

![Figure 2 - Testbench structure](figures/dv_tb.svg)

*Figure 2 - Testbench structure: hierarchy below `tb_i3c_top`. Legend as in Figure 1. `d[0]` and `d[1]` hold the DUT with its BFM, pads and checkers. The test layer enters by the include of `tests/tests.svh`. `wv` reads signals inside the DUT and takes part in no verdict.*

A test starts from reset, writes the settings of sections 11.2.1 to 11.2.8 of the HDS in both IPs and then runs its sequence. The core clocks of the two IPs come from two generators, so that a test can give them different periods or stop one.

### 4.2 Layers

| Layer | Contents | Changes when a new test is added? |
|---|---|---|
| Test | One file in `tests/` | Yes |
| Scenario library | `tests/common.svh` | Only for a new shared sequence |
| Environment | `tb/` | No |
| Interface and DUT wrapper | Generate block `d` in `tb/tb_i3c_top.sv` | No |

### 4.3 File map

| File | Lines | Role |
|---|---|---|
| tb/tb_i3c_top.sv | 219 | Top of the bench: clocks, line model, two DUT instances, check and register tasks, verdict |
| tb/i3c_apb_bfm.sv | 33 | APB4 manager |
| tb/i3c_pad_model.sv | 29 | Pad delay and spike filter |
| tb/i3c_i2c_dev.sv | 32 | I2C memory device |
| tb/i3c_ref_ctrl.sv | 898 | Independent I3C controller model |
| tb/i3c_ref_tgt.sv | 749 | Independent I3C target model |
| tb/i3c_ref_host.sv | 187 | Independent model of the host side: registers, interrupts, DMA requests, queue levels |
| tb/i3c_bus_mon.sv | 38 | Bus monitor |
| tb/i3c_apb_chk.sv | 37 | APB4 assertions |
| tb/i3c_x_chk.sv | 34 | Assertions across interfaces |
| tb/i3c_sfty_chk.sv | 41 | Host side of the safety interface: APB codes, alarm and event checks |
| tb/i3c_sfty_inj.svh | 29 | Paths of the queue memories, for wrong stored bits and words from a wrong place |
| tb/i3c_bus_chk.sv | 67 | I3C bus assertions |
| tb/i3c_i2c_chk.sv | 55 | I2C bus assertions |
| tb/cells_dly/VLSIT_CELL_AND2.sv | 14 | Library cell with a delay, for the pad order build |
| tb/cells_dly/VLSIT_CELL_MUX2.sv | 14 | Same |
| tb/cells_dly/VLSIT_CELL_NAND3.sv | 14 | Same |
| tb/cells_dly/VLSIT_CELL_XOR2.sv | 14 | Same |
| tb/i3c_chk.svh | 3 | Macro of a counted assertion |
| tb/i3c_fcov.sv | 35 | Functional coverage |
| tb/i3c_wave.sv | 32 | Probes of the waveform evidence |
| tb/i3c_wave.vlt | 5 | Limits the trace to the probes |
| tb/i3c_regs.svh | 124 | Register addresses, generated from the CSR workbook |
| tb/i3c_host_map.svh | 130 | Field map of the registers, generated from the CSR workbook |
| tests/common.svh | 32 | Shared sequences |
| tests/ref_common.svh | 60 | Shared sequences and record checks of the tests with the models |
| tests/sfty_common.svh | 11 | Shared tasks of the safety tests |
| tests/fault_run.svh | 37 | Workload of the fault injection campaign |
| tests/tests.svh | 106 | List and selection of the tests |
| scripts/build.sh | 20 | Build of the simulator |
| scripts/regress.py | 47 | Regression, merge of counters, merged logs |
| scripts/negative.py | 122 | Fault runs |
| scripts/fault_campaign.py | 155 | Fault injection campaign: list, runs, classes and report |
| scripts/waves.py | 308 | Waveforms of the specification figures |
| scripts/testwave.py | 49 | One bus waveform for each testcase |
| scripts/coverage.py | 39 | Line and toggle coverage |
| scripts/ledger.py | 25 | Review ledger |
| scripts/gen_regs.py | 10 | Writes tb/i3c_regs.svh |
| scripts/gen_host_map.py | 36 | Writes tb/i3c_host_map.svh |
| scripts/param_sets.py | 27 | Legal and illegal parameter sets |
| scripts/covreport.py | 61 | Coverage report and groups of uncovered points |
| scripts/headers.py | 53 | Writes and checks the fields Config, Defect, Replay and Waveform of the test headers |
| scripts/trace.py | 55 | Traceability from vplan.csv and the logs |

### 4.4 Configuration

| Field, macro or define | Type and range | Default | Where it is set | Effect |
|---|---|---|---|---|
| VLSIT_SYNTHESIS | define | off | build command | Library cells in place of the random synchronizer model |
| I3C_WAVE | define | off | build command | Adds the probes |
| RTL_DIR | path | `../rtl` | environment | RTL folder of the build |
| ASIL | 0, 1, 2 | 0 | define | `PARA_ASIL_TARGET` of both IPs |
| MEM | 0, 1 | 0 | define | `PARA_MEM_TYPE`: 0 flops, 1 RAM model |
| SFTY_ONLY | define | off | build command | Only T19 and T34 to T39, for a short build |
| FAULTS | define | off | build command | Only the workload of the campaign, with the fault list of the work folder |
| FID, FTIME | integer, ns | 0 | plusarg | Fault number and its time in a FAULTS build |
| TEST | 1 to 39 | 1 | plusarg | Testcase |
| SEED | integer | 1 | plusarg | Number of the seed in the log. `scripts/regress.py` also gives `+verilator+seed+<n>` (all random values), `+AFIFO_MSYNC_SEED` and `+RSTSYNC_MSYNC_SEED` (synchronizer delays); without them SEED alone changes nothing |
| MUT | 0, 1 to 33, 107, 110 to 111, 124, 133, 224, 233, 324 | 0 | plusarg | Fault number in a fault build; the last two digits are the test, the first digit counts its further faults |
| CELLS_DIR | path | none | environment | Folder with library cells that replace those of the shared library; `tb/cells_dly` adds a delay of 0.1 ns to each cell |
| SLOW_CELL | instance name | none | plusarg | This cell gets a delay of 1.0 ns; needs the build with `tb/cells_dly` |
| REFLOG | flag | off | plusarg | Prints the traffic seen by the I3C models |
| VCD, WAVE, WCLK, LINES, MON | flag | off | plusarg | Dumps and traces |

### 4.5 Directory layout

```text
verification/
  tb/  tests/  scripts/  figures/  logs/  waveforms_sim/
  dv_spec.md  vplan.csv  requirements.txt  model_register.json
  coverage_report.md  coverage_uncovered.csv  bug_report.md  review_ledger.md
```

### 4.6 Interfaces and signals (R-298)

| Interface | Signals (name[width]) | Direction (from the DUT) | Clock | Reset | Protocol and revision | Driven by | Observed by |
|---|---|---|---|---|---|---|---|
| APB | i_apb_psel, i_apb_penable, i_apb_pwrite, i_apb_paddr[15:0], i_apb_pwdata[31:0], i_apb_pstrb[3:0], i_apb_pprot[2:0] | in | i_clk_apb | i_rst_n_apb | APB4 | i3c_apb_bfm | i3c_apb_chk, i3c_x_chk, i3c_ref_host, i3c_fcov |
| APB response | o_apb_pready, o_apb_prdata[31:0], o_apb_pslverr | out | i_clk_apb | i_rst_n_apb | APB4 | DUT | i3c_apb_chk, i3c_ref_host, tests |
| DMA | o_dma_tx_req, o_dma_rx_req, o_dma_tgt_tx_req, o_dma_tgt_rx_req; i_dma_tx_ack, i_dma_rx_ack, i_dma_tgt_tx_ack, i_dma_tgt_rx_ack | out; in | i_clk_core | i_rst_n_core | HDS section 6.3 | DUT; T12, T33 | i3c_x_chk, i3c_ref_host |
| Interrupt and reset request | o_int_hci, o_int_tgt, o_ctrl_rst_per_req, o_ctrl_rst_chip_req | out | i_clk_core | i_rst_n_core | HDS section 6.3 | DUT | tests, i3c_x_chk, i3c_ref_host (the two interrupts) |
| Pads | o_pad_scl, o_pad_scl_oe, o_pad_scl_pu_en, o_pad_scl_hk_en, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_hk_en, o_pad_drv_sel[1:0], o_pad_flt_dis | out | i_clk_core, SCL | i_rst_n_core | HDS section 6.5 | DUT | i3c_bus_chk, i3c_i2c_chk |
| Lines | i_pad_scl, i_pad_sda | in | SCL is the clock itself | no reset: the lines are inputs | I3C Basic, UM10204 | i3c_pad_model | i3c_bus_mon, checkers |
| Scan | i_dft_scan_mode, i_dft_scan_en, i_dft_scan_clk, i_dft_scan_rst_n | in | static | static | constant 0, 0, 0, 1 | tb_i3c_top | not observed |

### 4.7 Build flow (R-299)

The build reads only this repository and the shared library in `000_Common`. Verilator finds the modules by library search folders; the RTL also has its own `../rtl/filelist.f` for lint.

| Configuration | Filelist(s) | Simulator | Command (from a clean checkout) | Output folder |
|---|---|---|---|---|
| Metastability model | search folders in `scripts/build.sh` | Verilator 5.055 | `bash scripts/build.sh build_ms` | build_ms |
| Synthesis branch | same | Verilator 5.055 | `bash scripts/build.sh build_syn -DVLSIT_SYNTHESIS` | build_syn |
| Waveforms | same, and `tb/i3c_wave.vlt` | Verilator 5.055 | `bash scripts/build.sh build_wv --trace -DVLSIT_SYNTHESIS -DI3C_WAVE $PWD/tb/i3c_wave.vlt` | build_wv |
| Pad order | same, with the cells of `tb/cells_dly` | Verilator 5.055 | `CELLS_DIR=tb/cells_dly bash scripts/build.sh build_dly` | build_dly |
| Code coverage | same | Verilator 5.055 | `bash scripts/build.sh build_cov --coverage-line --coverage-toggle` | build_cov |

Prerequisites: OSS CAD Suite (variable OSS_CAD) and g++ with C++20 (variable GXX_BIN), Python 3.11.

---

## 5. Component description

### 5.1 tb_i3c_top: bench top and line model

`tb/tb_i3c_top.sv`

**Purpose.** Connects two IPs to one bus and gives the verdict.

**Ports or interface.** None (top module). Plusargs in 4.4.

**Behaviour.** Resolves SCL and SDA from the pad drive of both IPs, the I2C device and the bench. A pull-up needs 50 ns to raise a line of 50 pF. A keeper holds the last level. `n_fight` counts opposite drivers, `n_float` lines without driver, pull-up and keeper. Core clocks run at 600 MHz (1.667 ns) and the APB clock at 200 MHz unless a test changes them.

**API (tasks, functions, knobs).** See 7.3.

**Internal diagram.** Figure 1, blocks from `dut` to `Line model`.

The I2C device has no spike filter, so fast HDR data can look like its address. It therefore sees an idle bus while an independent I3C model is enabled.

**Limitations.** No line resistance, reflection or analog level. Contention shorter than one core clock is not counted.

### 5.2 i3c_apb_bfm: APB4 manager

`tb/i3c_apb_bfm.sv`

**Purpose.** Gives software access to the registers.

**Ports or interface.** APB4 signals of one IP, clock `pclk`.

**Behaviour.** One transfer at a time: setup cycle, access cycle, wait for PREADY. A hang ends the run.

**API (tasks, functions, knobs).** `wr(a, d)`, `rd(a, q)`; `w_strb` sets the strobes; `r_err` keeps PSLVERR.

**Internal diagram.** Not needed: one process per function.

**Limitations.** No idle insertion and no back-to-back transfers without an idle cycle.

### 5.3 i3c_pad_model: pad and spike filter

`tb/i3c_pad_model.sv`

**Purpose.** Models the output delay and the 50 ns filter of one line.

**Ports or interface.** `i_out`, `i_oe`, `i_line`, `i_flt_dis` in; `o_out`, `o_oe`, `o_in` out.

**Behaviour.** Output delay 3 ns, input delay 1 ns. With the filter on, a new level needs 50 samples of 1 ns.

**API (tasks, functions, knobs).** Parameter `PARA_TOUT`.

**Internal diagram.** Not needed: one process per function.

**Limitations.** One delay only, no slow or fast corner.

### 5.4 i3c_i2c_dev: I2C memory device

`tb/i3c_i2c_dev.sv`

**Purpose.** Independent I2C target written from UM10204.

**Ports or interface.** `scl`, `sda` in; `sda_low`, `scl_low` out.

**Behaviour.** 256 bytes of memory with a register pointer.

**API (tasks, functions, knobs).** `stretch_ns`, `nack_at`, `n_wr`, `mem`; `ten` and `adr10` select a 10-bit address.

**Internal diagram.** Not needed: one process per function.

**Limitations.** One device; no general call.

### 5.5 i3c_bus_mon: bus monitor

`tb/i3c_bus_mon.sv`

**Purpose.** Turns the lines into tokens: START, STOP, byte with ninth bit.

**Ports or interface.** `scl`, `sda`, `en` in; queue `q` and flag `hdr` read by name.

**Behaviour.** Reads the lines only. From an HDR entry code to the exit pattern it decodes nothing.

**API (tasks, functions, knobs).** `q`, `hdr`, plusarg MON.

**Internal diagram.** Not needed: one process per function.

**Limitations.** No decoding of HDR words: HDR data is checked by comparing both IPs, and by the disturbed bits of T19.

### 5.6 i3c_apb_chk and i3c_x_chk: register side assertions

`tb/i3c_apb_chk.sv, tb/i3c_x_chk.sv`

**Purpose.** 22 APB4 assertions and 8 assertions that relate APB, queues, DMA, interrupts and pads. X7: the stored address of the register block is stable for two core periods before the capture. X8: the wait gate of the target enable is closed before the SCL falling edge at which it is used.

**Ports or interface.** Observed APB, DMA, interrupt and pad enable signals. X7 and X8 read signals inside the DUT by their hierarchical names.

**Behaviour.** Counted assertions (macro `CK`): a hit when the condition holds, a failure when the expression is false.

**API (tasks, functions, knobs).** Counters `hit`, `bad`.

**Internal diagram.** Not needed: one process per function.

**Limitations.** No check of DMA burst size. X7 and X8 must follow a rename in the RTL.

### 5.7 i3c_bus_chk and i3c_i2c_chk: bus assertions

`tb/i3c_bus_chk.sv, tb/i3c_i2c_chk.sv`

**Purpose.** 24 assertions of I3C timing and pad rules, 21 of I2C. I3C24 measures the order of SDA value and enable at the pad.

**Ports or interface.** Lines and pad controls of both IPs; mode flags `ext_pu`, `mixed_bus`, `fmp`, `ho`, `chk_off`.

**Behaviour.** Timing is measured on the lines with 1 ns resolution. `ext_pu` selects the I2C rules.

**API (tasks, functions, knobs).** Counters `hit`, `bad`.

**Internal diagram.** Not needed: one process per function.

**Limitations.** Timing inside HDR frames is limited to the common SCL and pattern rules. I3C24 can judge the order only in the build with cell delays; without delays value and enable change at the same time.

### 5.8 i3c_fcov: functional coverage

`tb/i3c_fcov.sv`

**Purpose.** Counts command types, lengths, CCCs, response codes, message types and roles.

**Ports or interface.** Accepted APB accesses.

**Behaviour.** Decodes the accesses to the ports and prints `FCOV name count` at the end.

**API (tasks, functions, knobs).** `report()`.

**Internal diagram.** Not needed: one process per function.

**Limitations.** Sampled at the register side: cross coverage with bus conditions is not collected.

### 5.9 i3c_wave: waveform probes

`tb/i3c_wave.sv`

**Purpose.** Names the signals of the specification figures for the evidence dump.

**Ports or interface.** Hierarchical reads of the DUT.

**Behaviour.** Compiled only with I3C_WAVE.

**API (tasks, functions, knobs).** Plusargs WAVE, WCLK.

**Internal diagram.** Not needed: one process per function.

**Limitations.** Reads internal names; must follow a rename in the RTL. No verdict uses it.

### 5.10 i3c_ref_ctrl: independent I3C controller

`tb/i3c_ref_ctrl.sv`, instance `rc`

**Purpose.** Peer of the design in the target role. It replaces the second IP, so an error that is equal in both roles of the design is visible.

**Ports or interface.** `scl`, `sda` in; `scl_o`, `scl_oe`, `scl_pu`, `sda_o`, `sda_oe`, `sda_pu` out.

**Behaviour.** Makes every frame itself: address assignment, private transfers, common commands, service of requests, HDR-DDR, HDR-BT, exit and reset patterns, role handoff, Fast-mode I2C. It judges the design at the lines: output delay, release times, parity, preambles, CRC-5, CRC-16, CRC-32 and the end of every read. A violation adds to `n_err` and prints `REF-CTRL VIOLATION`.

**API (tasks, functions, knobs).** `entdaa`, `priv_write`, `priv_read`, `ccc_bc`, `ccc_wr`, `ccc_rd`, `serve`, `ddr_write`, `ddr_read`, `bt_write`, `bt_read`, `target_reset`, `give_role`, `become_active`; times such as `t_low`, `t_high_od`, `t_low_first`; injections `inj_*` and the `bad*` arguments. The header of the file describes them. Call the tasks from one thread only.

**Internal diagram.** Not needed: one server process for the tasks.

**Limitations.** No SCL drive by the target in HDR-BT, no Multi-Lane, no ternary modes. ENDXFER is not sent by itself.

### 5.11 i3c_ref_tgt: independent I3C target

`tb/i3c_ref_tgt.sv`, instances `rt0` and `rt1`

**Purpose.** Peers of the design in the controller role.

**Ports or interface.** As 5.10.

**Behaviour.** Answers the bus by itself while `en` is 1: ENTDAA, private transfers, common commands, HDR-DDR, HDR-BT, patterns, requests with arbitration, GETACCCR. It records every event (`rx_kind`, `rx_code`, `rx_stat`, `rx_data`) and judges the timing and framing of the design. A violation adds to `n_err` and prints `REF-TGT VIOLATION`.

**API (tasks, functions, knobs).** `power_on`, `rx_clear`, `req_ibi`, `req_crr`, `req_hj`; identity `pid`, `bcr`, `dcr`; read data `tx_data`; knobs `tsco`, `nack_n`, `bad_crc_next`, `bad_par_next`, `bt_delay_n`, `acccr_ok`, `hj_dev`; enables `chk_*` of the check groups.

**Internal diagram.** Not needed: one bus process and one request process.

**Limitations.** No timing control, no SCL stretching. Where the standard leaves room, the model takes one reading; section 8.7 names the effect.

### 5.12 i3c_ref_host: independent host-side model

`tb/i3c_ref_host.sv`, instance `d[n].hm`; field map `tb/i3c_host_map.svh`

**Purpose.** Predicts what software and the DMA see: read data, PSLVERR, event and status bits, `o_int_hci`, `o_int_tgt`, the four DMA requests and the queue levels.

**Ports or interface.** Inputs only: the APB signals, the DMA requests and acknowledges, the two interrupt outputs, SCL, SDA and the reset.

**Behaviour.** Listens in every test. It keeps each event bit as known 1, known 0 or unknown, and each queue level as known or unknown. 17 comparisons, H1 to H17, count hits and failures as the assertions do. The pins are compared at each core clock, except during an APB access and the 16 core cycles after it.

**API (tasks, functions, knobs).** `exp_rx(n)`, `exp_trx(n)`: a test tells the level that its own stimulus must give.

**Internal diagram.** Not needed: one process for the APB and one for the pins.

**Limitations.** It does not follow the I3C bus; bus traffic makes levels and event bits unknown until a read, a reset or the test makes them known. Not judged: a DMA enable that is cleared while its request is pending (the HDS gives no rule), level bits forced by `i3c_pio_frc`, and pins that are wrong for less than 16 core cycles after an access. The field map comes from the same CSR workbook as the generated register block, so an error of the workbook is not found.

### 5.13 i3c_sfty_chk: host side of the safety interface

`tb/i3c_sfty_chk.sv`, instance `d[n].sf`

**Purpose.** Makes the two APB code inputs, checks the code of the read data and watches the alarm pair and the 11 error events in every test.

**Ports or interface.** Inputs: the APB signals, the read data code, the alarm pair, the event word, the two lockstep difference flags and the pad enables. Outputs: the two code inputs of the IP.

**Behaviour.** The codes come from the formulas of specification section 18.3, not from the design. With `ASIL` = 0 the code inputs have random values, because the IP must ignore them. Eight assertions S1 to S8: code of the read data, opposite alarm rails, no alarm without an injected error, no event without its cause, idle outputs of a build without mechanisms, copy equal to the main logic, target copy equal to the target core, both lines released in the safe state. The checks start with the first reset.

**API (tasks, functions, knobs).** `permit(events, alarm)`: events that the test causes on purpose. `clear()`: event counters to 0. `x_adr`, `x_dat`, `x_adr_c`, `x_dat_c`: wrong bits for the next transfers. `df_ok`: the test makes the copies different.

**Internal diagram.** Not needed: one process for each clock.

**Limitations.** The event word and the difference flags are read inside the design, so their connection to the status register is judged by T34 to T38 and not here.

---

## 6. Methodology and reuse design

### 6.1 Methodology

- Stimulus layering: register access, command and queue tasks, sequence of a testcase.
- Mix: 32 directed tests, 1 random test (T14); T25 to T29 and T33 use random data; random synchronizer delay in every test of the metastability branch.
- Reference model coupling: the I3C models are peers on the lines, not a parallel prediction. The task `ref_ok` at the end of T25 to T32 fails the test on any violation they report. The host-side model predicts in parallel and its failures count as assertion failures.
- Formal share: none.
- Clocks and resets: independent periods, stopped clock in T15 and T16, reset inside a frame in T15.
- End of test: the test task returns; a watchdog ends the run after 6 ms.
- Error injection: the bench holds a line (`tb_sda_low`, `tb_scl_low`) or inverts SDA (`tb_flip`). T15 forces the bench clock. No test forces a DUT signal.

### 6.2 Reuse design (R-287)

| Mechanism | How it is used here |
|---|---|
| Parameterized interfaces and agents | Address parameter of the I2C device, delay parameter of the pad |
| Configuration object or macros (no hard-coded values in tests) | Register addresses generated from the workbook |
| Scenario API or sequence library | `tests/common.svh` |
| Overrides, callbacks or injectors for variants and error injection | `flip_bit`, line hold, device knobs |
| Passive mode for vertical reuse | Checkers and monitor have inputs only |
| Generators for repetitive files (R-276) | `scripts/gen_regs.py`, `scripts/gen_host_map.py`, `scripts/headers.py`, `scripts/trace.py` |

Reuse targets: a new testcase changes only the test layer, with 30 lines or fewer.

| Test | Environment change needed | Reason | Moved into |
|---|---|---|---|
| T19, T23 | Signal `tb_flip` | A wrong bit on the line | tb_i3c_top |
| T22 | Library cells with a delay, assertion I3C24 | The order of value and enable is not visible without delays | tb/cells_dly, i3c_bus_chk |
| T24 | Signal `tb_sda_high` | A bench target that drives SDA high | tb_i3c_top |
| T25 to T32 | Instances `rc`, `rt0`, `rt1` in the line model | Independent I3C peer | tb_i3c_top |
| T33 | Instance `hm` beside each DUT | Independent host side | i3c_ref_host |

### 6.3 Coverage strategy (R-303)

| Metric | Kind | Target | Measured by | Merged over |
|---|---|---|---|---|
| Line | code | 98 % (user, 2026-12-28) | Verilator `--coverage-line` | all tests, seed 1 |
| Toggle | code | 98 % (user, 2026-12-28) | Verilator `--coverage-toggle` | all tests, seed 1 |
| Functional points | functional | 100 percent of the points in `scripts/regress.py` | i3c_fcov | all tests and seeds |
| Assertion hits | assertion cover | every assertion hit | counters in the log | all tests and seeds |

- Merge: `scripts/regress.py` sums the counters; `scripts/coverage.py` merges the code coverage files.
- Exclusions: only points that a proof shows to be unreachable. `coverage_exclusions.csv` holds one row for each, `scripts/cov_exclude.py` makes the proofs, and `coverage_report.md` gives the numbers before and after. The engineer approved the list in advance on 2026-12-28. No waiver.
- Fast closure: not used.

### 6.4 Regression and branches (R-304)

| Tier | Tests | Seeds per test | Time budget | When it runs |
|---|---|---|---|---|
| Smoke | T01, T05, T06, T07 | 1 | 2 minutes | every change |
| Full | T01 to T39, T42 to T45 | 3 | not measured on a free computer | before a delivery |

| Branch | Applies? | Command | Seeds | Defects it can expose |
|---|---|---|---|---|
| RTL | yes, it is the two branches below | see below | - | functional defects |
| Synthesis (library cells, VLSIT_SYNTHESIS) | yes | `python scripts/regress.py build_syn out_syn --seeds 1` | 1 | difference between the cell and model branches |
| Netlist (synthesized or gate level) | no - no target library | - | - | - |
| Metastability (randomized synchronizer delay) | yes | `python scripts/regress.py build_ms out_ms --seeds 1,2,3` | 3 | crossings that fail when a synchronizer resolves late |
| X-propagation | no - Verilator has two states | - | - | - |

### 6.5 Fault injection campaign (TEST-026, TEST-027)

`scripts/fault_campaign.py` measures the diagnostic coverage with the workload `tests/fault_run.svh`: address assignment, private transfers, command codes, an interrupt, HDR-DDR and HDR-BT, with software that reads each status.

| Item | Rule |
|---|---|
| Fault list | Random bits of the registers and of the nets between instances, taken from the elaborated netlist, a fixed number for each element of the safety analysis |
| Fault models | One inverted register bit for one clock edge (transient), stuck at 0, stuck at 1 (permanent) |
| Time | Random inside the workload |
| Detected | An error event of a safety mechanism, or a read data word whose code is wrong at the host (SM-03: the code is made from the copy) |
| Indicated | No event, but software sees an error response, an error entry or an error interrupt |
| Dangerous | No event and no indication, and the outputs or the data differ from the run without a fault |
| No effect | All outputs and all data equal the run without a fault |
| Coverage | (detected + indicated) / (detected + indicated + dangerous), with the 95 % Wilson interval |

Results of 2026-12-30 with the RTL of `../rtl_ip_report.md` section 10 (`logs/fault_campaign.md`):

| Campaign | Faults | Detected | Indicated | Dangerous | No effect | Coverage, 95 % interval |
|---|---|---|---|---|---|---|
| ASIL B | 420 | 110 | 3 | 3 | 304 | 97.4 %, 93 to 99 % |
| ASIL D | 435 | 150 | 2 | 0 | 283 | 100.0 %, 98 to 100 % |
| Pad output flops, ASIL B | 142 | 91 | 0 | 0 | 51 | 100.0 %, 96 to 100 % |

The run without a fault gives no alarm in each campaign. The three dangerous faults at ASIL B are 693, 705 (`m_i3c_tgt_ccc`) and 762 (`m_i3c_tgt_core`); the ASIL B set has no mechanism for them, see HDS section 18.8. In `m_i3c_tgt_ccc` few faults have an effect with this workload: 2 of 15 at ASIL B and none of 15 at ASIL D.

Limits: the faults are in the RTL and not in gates; the library cells and the memories are not in the list (T36 changes the stored words); a fault without effect in this workload can have an effect in another one, so it is not counted as safe.

---

## 7. How to write a test

### 7.1 File template

One file `tests/tNN_name.svh` with one task of the same name; the number is added in `tests/tests.svh`.

```systemverilog
// Test ID, priority: T34, high. Purpose: behaviour and why it matters.
// Specification trace: requirement, scenario and sequence IDs; configuration.
// Sequence: software sequence -> next step.
// Oracle: how the result is judged, standard clause and HDS section.
// Checks: one item for each check call.
// Config: written by scripts/headers.py
// Defect: written by scripts/headers.py from the fault table
// Replay: written by scripts/headers.py
// Waveform: written by scripts/headers.py
task t34_example;
  tname = "T34"; pair_up();
  put_tx(0, 0, '{8'h11}); cmd(0, c_reg(1, 0, 0, 0, 0, 0, 1), 32'h0001_0000);
  resp(0, "write response", 1, 0, 1); tmsg("target entry", 1, 0, 0, 0, 1);
endtask
```

The author writes the first five lines, the entry of the test in `CFG` of `scripts/headers.py` and its fault in `scripts/negative.py`; the script writes the other lines. `python scripts/headers.py --check` returns an error when a header is missing or does not agree with the fault table.

### 7.2 Build-time configuration

| Macro, define or plusarg | Where | Effect |
|---|---|---|
| VLSIT_SYNTHESIS, I3C_WAVE | build command | Section 4.4 |
| TEST, SEED, MUT | run command | Section 4.4 |

### 7.3 Environment API

| Call | Purpose |
|---|---|
| chk(id, condition, text), eq(id, got, expected) | Counts a check and prints PASS or FAIL |
| wr, rd, poll | Register access; poll has a time limit |
| pair_up(settings) | A is controller, B is a target with an address |
| cmd, c_reg, c_imm, c_daa | Command entries of the HCI queue |
| resp(device, id, tag, error, length) | Checks one response entry |
| tk(id, tokens) | Compares the bus with the expected frame |
| put_tx, get_rx, tmsg | Queue data and message entry of the target |
| flip_bit(n) | Inverts SDA in bit n after an HDR entry |

### 7.4 Rules for a test

1. Every expected value is checked by `chk`, `eq`, `resp`, `tk`, `tmsg` or `get_rx`.
2. Expected values come from the specification or a standard, never from a waveform of the DUT.
3. A deliberate violation sets `chk_off` only while it lasts.
4. No test writes or forces a signal inside the DUT.
5. A wait has a time limit; the watchdog is only the last resort.
6. A new test gets one fault in `scripts/negative.py` that it must detect.

### 7.5 Worked example

`tests/t06_ddr.svh` combines the assignment, an HDR write, an HDR read, an early end and an SDR write in 9 lines.

### 7.6 Running a test

```powershell
python scripts/regress.py build_ms out_one --tests 6 --seeds 1
```

```powershell
python scripts/regress.py build_ms out_all --tests 1-33 --seeds 1,2,3 --logs logs
```

```powershell
$env:CELLS_DIR = 'tb/cells_dly'; bash scripts/build.sh build_dly; Remove-Item Env:CELLS_DIR
python scripts/regress.py build_dly out_dly --tests 22 --seeds 1 --args "+SLOW_CELL=u_dont_touch_val"
```

The second pair of commands checks the order of value and enable with one slow cell. Repeat the run for each `u_dont_touch_*` cell of the target path in `../rtl/m_i3c_pad.sv`. A run with one test returns an error code, because it does not reach every assertion; the line of the test and the count of I3C24 give the result.

The runner prints one line for each run, then the assertion and functional totals, and returns 0 only when everything passed.

### 7.7 Review checklist for a new or changed test

| # | Question |
|---|---|
| 1 | Does the header state purpose, trace, sequence, oracle, checks, configuration, defect, replay and waveform (`scripts/headers.py --check`)? |
| 2 | Does every checkpoint have a check call with the expected value? |
| 3 | Are the expected values traceable to the standard or the specification? |
| 4 | Does the test fail with its fault of `scripts/negative.py`? |
| 5 | Is `chk_off` limited to the deliberate part? |
| 6 | Does the log show all checkers with zero failures? |
| 7 | Is the run inside the time budget? |

### 7.8 Testcase structure, randomization and self-checking (R-300)

- Structure: reset, settings of both IPs, sequence, end checks for contention and float, assertion report, RESULT line.
- Reusable sequences and tasks: `tests/common.svh`.
- Randomization and seeds: the random values of all tests come from `$urandom`, which the simulator argument `+verilator+seed+<n>` sets; the synchronizer models have their own arguments. `scripts/regress.py` sets all of them from `--seeds`; the log prints `seed=n`.
- Replay a seed: `python scripts/regress.py build_ms out_replay --tests 14 --seeds 3`.
- Self-checking: every expected value is compared during the run.

---

## 8. How correctness is ensured

### 8.1 Oracles

| Oracle | Source of the expected behaviour | What it reads | What it detects | What it cannot detect |
|---|---|---|---|---|
| Test checks | HDS sections 6, 11, 12 | Registers, pins | Wrong data, status, event | What no test asks for |
| Bus monitor | I3C Basic SDR framing | Lines | Wrong frame, byte, parity, acknowledge | Content of HDR frames |
| Assertions | HDS section 6.5, I3C Basic timing, UM10204 table 10, APB4 | Lines, pads, APB, DMA | Timing, contention, pad order | Analog effects |
| Independent I3C models | I3C Basic v1.2 | Lines | Wrong framing, timing, parity, checksum, answer, arbitration and release of SDA, also a mistake that is equal in both roles of the design | A wrong reading of the standard that the model and the design share |
| Host-side model | HDS sections 6.2 to 6.4, 11.2 to 11.4, CSR workbook | APB, DMA and interrupt pins | Wrong read data, lost or false event, interrupt, DMA request or level | An error of the CSR workbook; states that the model holds as unknown |
| Peer IP | Same RTL in the other role | Bus | Wrong transfer | An equal mistake in both roles; covered by T25 to T32 |
| I2C device, bench controller | UM10204 | Lines | Wrong I2C traffic | Multi-controller traffic beyond a lost address bit |

### 8.2 Qualification of the oracles

| Oracle part | Qualification (without the DUT where possible) | Result and date |
|---|---|---|
| Testcases | One deliberate RTL fault for each test, further ones for T07, T10, T11, T24 and T33; the build uses the cells with a delay. The faults of T11b, T26, T27 and T32 bring BUG-025 to BUG-027 back | 41 of 41 faults detected, `logs/negative.md`, 2026-12-26 |
| Assertions | Hit count over the regression | Assertions: 92, never fired: none, failed: none |
| I3C models | Self tests against small stubs, without the DUT: `i3c_ref_ctrl` 198 checks, `i3c_ref_tgt` 521 checks, forced violations included. CRC-32 agrees with the example of the standard; CRC-5 and CRC-16 agree with public vectors | 0 failed, 2026-12-26, with the present files of the models, `logs/model_selftest.log`. The stubs are in the work folder of the session |
| Host-side model | No self test without the DUT; three RTL faults that it or T33 must detect | Faults T33, T33b and T33c of `logs/negative.md`, 2026-12-26 |
| Assertions, single faults | Known-bad stimulus for each assertion | not run |

### 8.3 Allowance rule

`chk_off` disables the bus assertions while the bench breaks the protocol (T05, T10, T11, T17, T19, T23), or while a model is the controller, because these assertions read the pads of the design as the controller (T28 to T32). Contention during the recovery of a stuck line in T10 is not counted, because the stuck device breaks the protocol. A second recovery with a target in the middle of a byte is judged (BUG-021). Both are visible in the test files.

### 8.4 Pass rule

A run passes when the log has `RESULT PASS`, which needs zero failed checks, zero contention, zero floating lines and zero assertion failures (`tb/tb_i3c_top.sv`). A regression passes when every run passes and every assertion was hit at least once (`scripts/regress.py`, exit code 0).

### 8.5 Evidence and reproducibility

`logs/` holds one merged log for each branch and seed, the summaries, the fault table and the code coverage. `waveforms_sim/` holds the 22 windows of the waveform plan and, in `tests/`, one bus waveform for each testcase. Limit: tool versions are given here, not in each log.

### 8.6 Fail-before / pass-after for bug fixes

`bug_report.md` names for each defect the test that failed first. The faults of `scripts/negative.py` show for every test that it can fail.

### 8.7 Residual risk of the method

- The I3C models and the design have an AI author from the same vendor and use the same standard. A clause that both read in the same wrong way would pass. Only a commercial model or another device can close this.
- The text source of the standard lost some table columns. The models use inferred values for the repeated START times and for the code of RSTACT.
- The specification and the bench have the same author.
- The two changes of the controller model of 2026-12-26 were made before the engineer decided on them. The engineer confirmed both afterwards on the same day: DIS-001 and DIS-002 in section 8.10.
- Real pad timing, corners and board effects are not modelled.

### 8.8 Assertions and checkers (R-301)

| Checker (file) | Protocol or interface | Bind target | Parameters | Assertion IDs | Requirements | Reset and disable | Hit count method |
|---|---|---|---|---|---|---|---|
| tb/i3c_apb_chk.sv | APB4 | instance `d[n].ca` on the APB ports | PRE | APB1 to APB22 | REQ-CLK-001 | inactive in reset | counter for each assertion, printed at the end |
| tb/i3c_x_chk.sv | APB, queues, DMA, interrupts, pads | instance `d[n].cx` | none | X1 to X8 | REQ-IF-002, REQ-IF-004, REQ-IF-007, REQ-IF-011, REQ-RESET-001, REQ-CLK-002 | X3 and X4 only in reset; X7 and X8 only out of reset | same |
| tb/i3c_ref_host.sv | Registers, interrupts, DMA requests, queue levels | instance `d[n].hm` | PRE | H1 to H17 | REQ-IF-011, REQ-RESET-001, REQ-FUNC-004, REQ-FUNC-008 | cleared by reset; a state that is not known is not compared | same |
| tb/i3c_bus_chk.sv | I3C bus and pads | instance `cb` | PRE | I3C1 to I3C24 | REQ-IF-003 to REQ-IF-009, REQ-FUNC-005 | `en` with `chk_off` | same |
| tb/i3c_i2c_chk.sv | I2C bus and pads | instance `ci` | PRE | I2C1 to I2C21 | REQ-FUNC-003, REQ-IF-001 | `en` with `chk_off` | same |
| tb/i3c_sfty_chk.sv | Safety interface: APB codes, alarm pair, events, copies | instance `d[n].sf` | PRE, ASIL | S1 to S8 | REQ-SAFE-001 to REQ-SAFE-005, REQ-SAFE-007 to REQ-SAFE-012 | from the first reset; S6 and S7 off with `df_ok`; events of `permit` are not judged | same |

Unexercised checkers: an assertion with zero hits over the regression makes `scripts/regress.py` return an error.

### 8.9 Scoreboard and reference model (R-302)

| Scoreboard or model | Transactions compared | Expected side (source) | Actual side (sample point) | Matching rule | End-of-test check | Error count read by the pass rule |
|---|---|---|---|---|---|---|
| `sb` in T14 | Private writes and reads | Random data of the test | Receive queues and message entries | in order | no entry and no data left | n_bad |
| Records of i3c_ref_tgt in T25 to T27, T31 | Every frame of the design as controller | Data and codes of the test | `rx_kind`, `rx_code`, `rx_stat`, `rx_data` | in order | `ref_ok`: no violation | n_bad |
| i3c_ref_host in every test | Register accesses, events, requests, levels | HDS and CSR workbook, by the model | APB end of access, pins at the core clock | by address and time | `hm_ok` in T33; assertion totals in every test | n_bad |
| Memory of i3c_i2c_dev | I2C writes and reads | Test data | Device memory, receive queue | by address | every written byte is read back in the test | n_bad |

### 8.10 Independent models (R-320 to R-322)

`model_register.json` holds the models, their sources, their qualification and every difference between a model and the RTL. The checker of the verification skill reads it and compares the files of the models with the RTL for shared code.

| Interface or function | Peer of the DUT | Verification model (file) | Derived from | Compared, sample point | Shares code with a design |
|---|---|---|---|---|---|
| LNK-01: I3C bus, the design is the target: SDR, commands, requests, HDR-DDR, HDR-BT, patterns | rc | i3c_ref_ctrl (`tb/i3c_ref_ctrl.sv`) | I3C Basic v1.2 sections 4.3, 6.2, 6.4, 6.5.3.2 and tables 48 to 50 | Every bit, acknowledge, parity, checksum, output delay and release time; data against the registers of the design; bus lines scl and sda, at the edges made by the model | no, `model_register.json` |
| LNK-02: I3C bus, the design is the controller: SDR, commands, assignment, requests, HDR-DDR, HDR-BT, patterns | rt0 and rt1 | i3c_ref_tgt (`tb/i3c_ref_tgt.sv`) | I3C Basic v1.2 sections 4.3, 6.2, 6.4, 6.5.3.2 and tables 48 to 50 | Every bit, framing, set-up and hold time, parity, checksum; records of the model against the commands of the test; bus lines scl and sda, at each edge | no, `model_register.json` |
| LNK-03: Role handoff in both directions | rt0 and rc | i3c_ref_ctrl, i3c_ref_tgt (`tb/i3c_ref_ctrl.sv`, `tb/i3c_ref_tgt.sv`) | I3C Basic v1.2 sections 4.3, 6.2, 6.4, 6.5.3.2 and tables 48 to 50; I3C Basic v1.2 sections 4.3, 6.2, 6.4, 6.5.3.2 and tables 48 to 50 | Order of release and drive of SCL and SDA, frames of the new owner; bus lines scl and sda | no, `model_register.json` |
| LNK-04: I2C bus, the design is the controller | dev | i3c_i2c_dev (`tb/i3c_i2c_dev.sv`) | NXP UM10204 rev 7.0 sections 3.1.4 to 3.1.11 and table 10 | Address, data in the device memory, acknowledge, stretching; bus lines scl and sda | no, `model_register.json` |
| LNK-05: APB4 registers, interrupt outputs, DMA requests, queue levels | none, the model listens beside the APB manager of the bench | i3c_ref_host (`tb/i3c_ref_host.sv`) | HDS sections 6.2, 6.3, 6.4, 11.2.2, 11.2.3, 11.3, 11.4; CSR workbook, sheet ASYNC_CSR | 17 comparisons H1 to H17: read data, PSLVERR, event bits, o_int_hci, o_int_tgt, four DMA requests, levels; APB: end of each access; pins: each core clock, outside an access and 16 cycles after it | no, `model_register.json` |

T01 to T24 connect two instances of the design to each other. They test the traffic between two IPs; the proof against a common error of both roles is T25 to T33.

Differences between model and RTL: 2, both decided and closed. The model was changed for both on 2026-12-26 before the decision, and the engineer confirmed the changes afterwards; the logs of the runs before the change are in `logs/model_differences.log`. Full analysis and options are in the register.

| ID | First difference | Specification | Verdict of the author | Recommendation | Decision of the engineer |
|---|---|---|---|---|---|
| DIS-001 | T28, also T29 and T30, seed 1: 27142 ns, SDA at the first acknowledge of the bus, 54.3 ns after the falling edge of SCL, logs/model_differences.log | I3C Basic v1.2 section 4.3.2.1.1: a target may keep its 50 ns filter on until the first header 7E/W is acknowledged, and this header therefore has slow times. Table 50 gives the output delay and names no exception for this header. | undecided | fix model, and the sentence of clarify spec in the HDS | fix model, 2026-12-26 |
| DIS-002 | T28, seed 1: SDA after the acknowledge of an assigned address in ENTDAA; the bench counted one overlap of two drivers with different levels, logs/model_differences.log | I3C Basic v1.2 section 4.3.4.2: the controller goes on after the acknowledge only when the target has released SDA. PAD-07 of the HDS allows 30 ns for this step. | model wrong | fix model | fix model, 2026-12-26 |

### 8.11 External device models (R-323 to R-325)

The design connects to I3C and I2C parts of other manufacturers. The HDS names a class of parts and only one example, so the parts to model are not chosen. The user accepted the self-written models of section 8.10 as the peers of the design on 2026-12-28 and asked for a search of models from other vendors. The search of 2026-12-28 covered public web pages and GitHub. `scripts/ext_models.sh <new folder>` fetches the two connected cores at the commits of the table into a folder outside this repository and writes the file list of T41; the license file of each core is in its folder. `regress.py` ends with exit code 1 for T40 and T41 alone, because two tests do not reach all coverage points:

| Source | Role and content | License | State |
|---|---|---|---|
| [NXP i3c-slave-design](https://github.com/NXP/i3c-slave-design), commit e82a728 | Target, Verilog RTL, I3C Basic 1.0; the free edition has no HDR data mode and no controller | BSD 3-clause text, no patent license | Connected as target in T40 (`tb/i3c_ext_nxp.sv`, `NXP_DIR`). T40 passes: 135 checks, `PARA_ASIL_TARGET` 0, seeds 1 to 3. Covers SDR transfers, address assignment, basic command codes and interrupts of our controller; the free edition has no HDR and no controller |
| [CHIPS Alliance i3c-core](https://github.com/chipsalliance/i3c-core), commit 9268761 | Controller and target, SystemVerilog RTL, I3C Basic 1.1.1; tested by its owner with Verilator | Apache-2.0 | Connected as controller in T41 (`tb/i3c_ext_ca.sv`, `CA_F`), with files of Caliptra RTL at commit 6ec0e25. T41 passes: 64 checks, `PARA_ASIL_TARGET` 0, seeds 1 to 3. Covers address assignment, private writes and reads of 1 to 64 bytes, DISEC, ENEC and an interrupt with payload of our target. The core leaves push-pull after the SCL fall, so one short overlap with the acknowledge of the target is accepted (SCL low, below 20 ns; measured 5 samples of 1.67 ns) |
| [Antmicro cocotbext-i3c](https://github.com/antmicro/cocotbext-i3c), commit 60747c9 | Simulation model in Python; needs cocotb, which this bench does not use | Apache-2.0 | Second choice |
| [MAXVY controller netlist](https://github.com/samy-maxvy/MAXVY_MIPI_I3C_Basic_Master_Controller_IP) | Controller, gate-level netlist | MIT | Second choice; cells and simulator not checked |
| [Synopsys verification IP](https://www.synopsys.com/verification/verification-ip/mipi/mipi-13c.html) | Controller and target, HDR modes, I3C 1.1 and 1.1.1 | Commercial | Needs a contract |
| [Renesas SPD5118](https://www.renesas.com/en/products/spd5118) | I3C memory-module hub | - | The product page names no simulation model |

No model of a real I3C part was found for free download. The search does not prove that none exists.

| External device (part number) | Model used (file or location) | Origin | Version, license, redistribution | Configuration, timing checks | Reason when not the official model |
|---|---|---|---|---|---|
| DEV-01: I3C target; part not chosen, the HDS gives ST LSM6DSO as an example | `tb/i3c_ref_tgt.sv` | self-written | this repository | limits of I3C Basic v1.2, checks on | Not searched, item 6 of section 13 |
| DEV-02: I3C controller of a host chip; part not chosen | `tb/i3c_ref_ctrl.sv` | self-written | this repository | limits of I3C Basic v1.2, checks on | Not searched, item 6 of section 13 |
| DEV-03: I2C target; part not chosen | `tb/i3c_i2c_dev.sv` | self-written | this repository | fixed delays; the I2C times are judged by the checkers of the bench | Not searched, item 6 of section 13 |

---

## 9. Test inventory

The results in the last column come from runs of 2026-12-26 to 2026-12-30. Where they name seeds 2 and 3, these runs repeat the values of seed 1. `logs/regression_seeds.txt` (2027-01-01) has the results with three real seeds.

| Test (build options) | Scenario IDs | Purpose | Checks listed in the header | Requirements | Environment parts | Disturbance or injection | Waveform | Result and date |
|---|---|---|---|---|---|---|---|---|
| T01 (`tests/t01_daa_sdr.svh`) | - | address assignment, then private write and read between two IPs | DAA response, DCT identity, target address, write tokens, write data and message entry, read tokens and data | REQ-FUNC-001, REQ-FUNC-004, REQ-IF-001 | two DUTs, all checkers | none | waveforms_sim/tests/t01_bus.vcd | seed 1 PASS (20 checks), seed 2 PASS (20 checks), seed 3 PASS (20 checks), 2026-12-26 |
| T02 (`tests/t02_ccc.svh`) | TEST-001 | broadcast and direct common command codes through both IPs | frame of the broadcast, register t_max, direct read frame, PID, BCR, status, event bits, address change and reset | REQ-FUNC-001, REQ-FUNC-004 | two DUTs, all checkers | none | waveforms_sim/tests/t02_bus.vcd | seed 1 PASS (29 checks), seed 2 PASS (29 checks), seed 3 PASS (29 checks), 2026-12-26 |
| T03 (`tests/t03_ibi.svh`) | TEST-002, WF-009, WF-010, WF-021 | in-band interrupts: accepted with payload, refused, and colliding with a command | request frame, IBI status and data, result codes 1 and 3, event disable, lost command repeated once, target data | REQ-FUNC-002 | two DUTs, all checkers | none | waveforms_sim/tests/t03_bus.vcd | seed 1 PASS (33 checks), seed 2 PASS (33 checks), seed 3 PASS (33 checks), 2026-12-26 |
| T04 (`tests/t04_hotjoin.svh`) | TEST-002, WF-011 | Hot-Join, assignment after it, and refusal of a second join | request after the idle time, frame, IBI status address 0x02, event bit, assignment, transfer | REQ-FUNC-002 | two DUTs, all checkers | none | waveforms_sim/tests/t04_bus.vcd | seed 1 PASS (14 checks), seed 2 PASS (14 checks), seed 3 PASS (14 checks), 2026-12-26 |
| T05 (`tests/t05_i2c.svh`) | TEST-003, WF-002, WF-003 | I2C controller on an open-drain bus with an independent I2C device model | stored data, read data, stretched transfer, period of Fm, output values always 0, error codes 0x5 and 0x9, arbitration event | REQ-FUNC-003, REQ-IF-001, REQ-IF-005 | two DUTs, all checkers | bench drives the lines | waveforms_sim/tests/t05_bus.vcd | seed 1 PASS (30 checks), seed 2 PASS (30 checks), seed 3 PASS (30 checks), 2026-12-26 |
| T06 (`tests/t06_ddr.svh`) | TEST-007, OP-009 | HDR-DDR write and read between two IPs | ENTHDR0 frame, message type 4 and 5, command byte, data, error codes, return to SDR | REQ-FUNC-006 | two DUTs, all checkers | none | waveforms_sim/tests/t06_bus.vcd | seed 1 PASS (21 checks), seed 2 PASS (21 checks), seed 3 PASS (21 checks), 2026-12-26 |
| T07 (`tests/t07_bt.svh`) | TEST-008, OP-010, WF-014 | HDR-BT transfers through the VLSIT registers, both checksums | done event, status word, message type 6 and 7, header bytes, data, refused start with error 0x9 | REQ-FUNC-007 | two DUTs, all checkers | none | waveforms_sim/tests/t07_bus.vcd | seed 1 PASS (21 checks), seed 2 PASS (21 checks), seed 3 PASS (21 checks), 2026-12-26 |
| T08 (`tests/t08_addr.svh`) | TEST-009 | virtual targets and group addresses | both addresses, target number of the entry, group registers, one entry with type 2, refusal after the reset, read data | REQ-FUNC-008 | two DUTs, all checkers | none | waveforms_sim/tests/t08_bus.vcd | seed 1 PASS (28 checks), seed 2 PASS (28 checks), seed 3 PASS (28 checks), 2026-12-26 |
| T09 (`tests/t09_handoff.svh`) | TEST-005, WF-012 | controller role handoff to the second IP and back | role request in the IBI queue, device list, refused handoff, one owner at every time, transfer by the new controller, return | REQ-FUNC-005 | two DUTs, all checkers | none | waveforms_sim/tests/t09_bus.vcd | seed 1 PASS (33 checks), seed 2 PASS (33 checks), seed 3 PASS (33 checks), 2026-12-26 |
| T10 (`tests/t10_errors.svh`) | TEST-012, TEST-021, WF-018, WF-019 | error reports and recovery of the controller | 0x5 after 3 tries, stall then 0x6, back pressure without loss, 0x0 or 0x7 length, abort 0x8, recovery pulses, START in the high phase that reads the 1, no contention, clean restart | REQ-FUNC-011 | two DUTs, all checkers | bench drives the lines | waveforms_sim/tests/t10_bus.vcd | seed 1 PASS (40 checks), seed 2 PASS (40 checks), seed 3 PASS (40 checks), 2026-12-26 |
| T11 (`tests/t11_patterns.svh`) | TEST-022, WF-016 | target reset pattern and reset actions; near misses are ignored | no SCL pulse between the repeated START and the STOP of the pattern, armed action (peripheral by default, whole target and no reset only by RSTACT in the same frame), 14 edges, peripheral request, acknowledge by software, no action after 13 edges, action after 14 edges | REQ-FUNC-004 | two DUTs, all checkers | bench drives the lines | waveforms_sim/tests/t11_bus.vcd | seed 1 PASS (28 checks), seed 2 PASS (28 checks), seed 3 PASS (28 checks), 2026-12-26 |
| T12 (`tests/t12_dma_irq.svh`) | TEST-010, TEST-014, TEST-016, WF-015 | register map, error response, DMA requests of the four queues, interrupt pins | reset values, PSLVERR, request level and fall, data of both directions, effective version, interrupt pins and clear | REQ-IF-011, REQ-RESET-001, REQ-FUNC-009 | two DUTs, all checkers | none | waveforms_sim/tests/t12_bus.vcd | seed 1 PASS (31 checks), seed 2 PASS (31 checks), seed 3 PASS (31 checks), 2026-12-26 |
| T13 (`tests/t13_mixed.svh`) | TEST-003, TEST-011, WF-004, WF-022 | mixed bus with an I2C device and an I3C target | high time below 45 ns in I3C frames, I2C data, filter switched off after the first header, both devices served | REQ-FUNC-003, REQ-FUNC-010 | two DUTs, all checkers | none | waveforms_sim/tests/t13_bus.vcd | seed 1 PASS (26 checks), seed 2 PASS (26 checks), seed 3 PASS (26 checks), 2026-12-26 |
| T14 (`tests/t14_random.svh`) | TEST-001, TEST-017 | random private traffic with random clock ratios | per transfer the response, the entry and the data; a last check that no entry is left | REQ-FUNC-001, REQ-CLK-001 | two DUTs, all checkers | none | waveforms_sim/tests/t14_bus.vcd | seed 1 PASS (80 checks), seed 2 PASS (80 checks), seed 3 PASS (80 checks), 2026-12-26 |
| T15 (`tests/t15_clocks.svh`) | TEST-004, TEST-014 | target with a slow core clock and with the core clock stopped during a frame | transfers at 200 MHz, acknowledge without a clock, no lost byte, entry after restart, enables fall at reset | REQ-FUNC-004, REQ-CLK-001, REQ-RESET-001 | two DUTs, all checkers | core clock stopped | waveforms_sim/tests/t15_bus.vcd | seed 1 PASS (19 checks), seed 2 PASS (19 checks), seed 3 PASS (19 checks), 2026-12-26 |
| T16 (`tests/t16_silent.svh`) | TEST-006, WF-020 | the new controller stays silent; the old one takes the role back | handoff response, SDA low test with SCL high, ho_ce3 event, role back, SCL never floating, transfer afterwards | REQ-FUNC-005 | two DUTs, all checkers | core clock stopped | waveforms_sim/tests/t16_bus.vcd | seed 1 PASS (10 checks), seed 2 PASS (10 checks), seed 3 PASS (10 checks), 2026-12-26 |
| T17 (`tests/t17_target_ext.svh`) | TEST-004, TEST-012, WF-006 | target under an independent open-drain controller made by the bench; parity error; I2C use | acknowledge, message types 8 and 9, data, no answer to a foreign address, address by SETDASA, parity error entry with err 1 | REQ-FUNC-003, REQ-FUNC-004 | two DUTs, all checkers | bench drives the lines | waveforms_sim/tests/t17_bus.vcd | seed 1 PASS (24 checks), seed 2 PASS (24 checks), seed 3 PASS (24 checks), 2026-12-26 |
| T18 (`tests/t18_limits.svh`) | TEST-012, TEST-013, OP-003, OP-004 | queue limits of the target and refused commands, also by the selected version | overflow err 3 with the first 256 bytes kept, underflow err 4, early end err 5, refusal 0xA without traffic, normal use afterwards | REQ-FUNC-009, REQ-FUNC-011, REQ-PARAM-001 | two DUTs, all checkers | none | waveforms_sim/tests/t18_bus.vcd | seed 1 PASS (37 checks), seed 2 PASS (37 checks), seed 3 PASS (37 checks), 2026-12-26 |
| T19 (`tests/t19_hdr_errors.svh`) | OP-009, OP-010, WF-013 | one wrong bit on the line in HDR-DDR and HDR-BT frames, in both directions | response 0x2 and 0x1, HALT and resume, target entries err 1 and err 2, BT status 0x1, exit and STOP, correct transfers after every error | REQ-FUNC-006, REQ-FUNC-007 | two DUTs, all checkers | SDA inverted for one or two bits | waveforms_sim/tests/t19_bus.vcd | seed 1 PASS (61 checks), seed 2 PASS (61 checks), seed 3 PASS (61 checks), 2026-12-26 |
| T20 (`tests/t20_i2c_10bit.svh`) | TEST-003 | I2C Standard-mode timing and 10-bit addresses | Sm low, high and period limits, two-byte address frames, stored and read data, refusal of a foreign second address byte, normal use afterwards | REQ-FUNC-003, REQ-IF-001 | two DUTs, all checkers | none | waveforms_sim/tests/t20_bus.vcd | seed 1 PASS (22 checks), seed 2 PASS (22 checks), seed 3 PASS (22 checks), 2026-12-26 |
| T21 (`tests/t21_long.svh`) | TEST-001, TEST-008 | long transfers that pass through the queues many times, in SDR and HDR-BT | response, message entry and data of each transfer, no overflow or underflow event, queues empty at the end | REQ-FUNC-001, REQ-FUNC-004, REQ-FUNC-007 | two DUTs, all checkers | none | waveforms_sim/tests/t21_bus.vcd | seed 1 PASS (25 checks), seed 2 PASS (25 checks), seed 3 PASS (25 checks), 2026-12-26 |
| T22 (`tests/t22_pad_order.svh`) | TEST-010 | SDA value is settled at the pad before the target enable rises, in every kind of target transmission | all read data, end-of-data tokens, IBI payload, GETPID data, both HDR reads, and more than 20 enable events seen by the assertion | REQ-IF-002, REQ-IF-004 | two DUTs, all checkers | one slow library cell (pad order build) | waveforms_sim/tests/t22_bus.vcd | seed 1 PASS (27 checks), seed 2 PASS (27 checks), seed 3 PASS (27 checks), 2026-12-26 |
| T23 (`tests/t23_ddr_end.svh`) | OP-009, OP-011, TEST-008 | an HDR-DDR write that ends with a framing error, or early without a checksum, keeps every good byte | entry length and error number, last byte of the last good word, no byte after the end, correct transfers after every case | REQ-FUNC-006 | two DUTs, all checkers | SDA inverted for one or two bits | waveforms_sim/tests/t23_bus.vcd | seed 1 PASS (53 checks), seed 2 PASS (53 checks), seed 3 PASS (53 checks), 2026-12-26 |
| T24 (`tests/t24_ibi_segment.svh`) | OP-007, TEST-002 | IBI payload segments of i3c_que_thr.ibi_seg, and the effect of i3c_hc_ctrl.i2c_dev | number and length of the segments, last flag only in the last one, all bytes, threshold counts status words, no loss and no lock when the queue fills, only the bytes after a queue reset are counted, no byte twice after a time-out, refusal 0xA without traffic, I2C write with i2c_dev = 1 | REQ-FUNC-002, REQ-FUNC-003 | two DUTs, all checkers | bench drives the lines | waveforms_sim/tests/t24_bus.vcd | seed 1 PASS (49 checks), seed 2 PASS (49 checks), seed 3 PASS (49 checks), 2026-12-26 |
| T25 (`tests/t25_ref_sdr.svh`) | TEST-001 | the design as controller of two independent target models: assignment, private transfers, common commands | identities, order of assignment, data both ways, lengths, limits, identity reads, status, address change, no violation, no contention | REQ-FUNC-001, REQ-FUNC-008 | one DUT as controller, rt0 and rt1, all checkers | none | waveforms_sim/tests/t25_bus.vcd | seed 1 PASS (136 checks), seed 2 PASS (136 checks), seed 3 PASS (136 checks), 2026-12-26 |
| T26 (`tests/t26_ref_req.svh`) | TEST-002, WF-009 to WF-011 | requests of independent target models to the design as controller: interrupts, arbitration, role request, Hot-Join | acknowledge, payload, order by address, nothing lost, disabled events, Hot-Join status, address, no violation, no contention | REQ-FUNC-002, REQ-FUNC-005 | one DUT as controller, rt0 and rt1, all checkers | none | waveforms_sim/tests/t26_bus.vcd | seed 1 PASS (37 checks), seed 2 PASS (37 checks), seed 3 PASS (37 checks), 2026-12-26 |
| T27 (`tests/t27_ref_hdr.svh`) | TEST-007, TEST-008, TEST-022, WF-013, WF-014, WF-016 | HDR-DDR, HDR-BT and the target reset pattern of the design against independent target models | command, data, checksum both ways, error codes, exit pattern, reset action, no violation, no contention | REQ-FUNC-004, REQ-FUNC-006, REQ-FUNC-007 | one DUT as controller, rt0 and rt1, all checkers | wrong parity and checksum by the model | waveforms_sim/tests/t27_bus.vcd | seed 1 PASS (252 checks), seed 2 PASS (252 checks), seed 3 PASS (252 checks), 2026-12-26 |
| T28 (`tests/t28_ref_tgt_sdr.svh`) | TEST-004, TEST-009, TEST-012 | the design as target of an independent controller model: assignment, private transfers, common commands, errors | identities, data, message entries, CCC answers, refusals, errors of type 1, recovery, no violation, no contention | REQ-FUNC-004, REQ-FUNC-008, REQ-FUNC-011 | one DUT as target, rc, all checkers | wrong parity, STOP inside a byte | waveforms_sim/tests/t28_bus.vcd | seed 1 PASS (123 checks), seed 2 PASS (123 checks), seed 3 PASS (123 checks), 2026-12-26 |
| T29 (`tests/t29_ref_tgt_hdr.svh`) | TEST-007, TEST-008, TEST-022 | HDR-DDR, HDR-BT, reset pattern of an independent controller model against the design as target | data, entry codes, error numbers, recovery at the exit pattern, reset events, no violation, no contention | REQ-FUNC-004, REQ-FUNC-006, REQ-FUNC-007 | one DUT as target, rc, all checkers | wrong parity, checksum and preamble by the model | waveforms_sim/tests/t29_bus.vcd | seed 1 PASS (181 checks), seed 2 PASS (181 checks), seed 3 PASS (181 checks), 2026-12-26 |
| T30 (`tests/t30_ref_tgt_req.svh`) | TEST-004, TEST-011, WF-006, WF-021 | requests of the design as target to an independent controller model, with a second target model on the bus | request time, header, payload, result codes, repeated request after a lost arbitration, no violation, no contention | REQ-FUNC-004 | one DUT as target, rc and rt0, all checkers | none | waveforms_sim/tests/t30_bus.vcd | seed 1 PASS (29 checks), seed 2 PASS (29 checks), seed 3 PASS (29 checks), 2026-12-26 |
| T31 (`tests/t31_ref_handoff.svh`) | TEST-005, WF-012 | controller role from the design to an independent device and back | acknowledge, role state of A, address answer, transfers by both owners, no contention, no floating line | REQ-FUNC-005 | one DUT as controller, then target, rt0 and rc, all checkers | none | waveforms_sim/tests/t31_bus.vcd | seed 1 PASS (22 checks), seed 2 PASS (22 checks), seed 3 PASS (22 checks), 2026-12-26 |
| T32 (`tests/t32_ref_filter.svh`) | - | the design as target follows a controller that uses the shortest legal clock directly after the acknowledge of the first header | header acknowledged, filter bypassed, address assigned, write acknowledged, entry and data, no violation | REQ-IF-008, REQ-FUNC-010 | one DUT as target, rc, all checkers | none | waveforms_sim/tests/t32_bus.vcd | seed 1 PASS (15 checks), seed 2 PASS (15 checks), seed 3 PASS (15 checks), 2026-12-26 |
| T33 (`tests/t33_ref_host.svh`) | TEST-010, TEST-014, TEST-016 | registers, interrupts, DMA requests and queue levels against the independent host-side model, and two target addresses with their own identity | reset map, random access, interrupt causes one by one, requests of four queues, levels, identity, messages and requests of target address 1 | REQ-IF-011, REQ-RESET-001, REQ-FUNC-004, REQ-FUNC-008 | both DUTs, rt0, rc, hm, all checkers | forced and injected events | waveforms_sim/tests/t33_bus.vcd | seed 1 PASS (163 checks), seed 2 PASS (163 checks), seed 3 PASS (163 checks), 2026-12-26 |
| T34 (`tests/t34_sfty_events.svh`) | TEST-023 | queue overflow and read of an empty queue recorded in every build | capability, no event before the depth, status bits 8 and 10, alarm only when enabled, traffic afterwards | REQ-SAFE-001, REQ-SAFE-012 | two DUTs, sf, hm, all checkers | writes to full queues, reads of empty queues | waveforms_sim/tests/t34_bus.vcd | pass, seeds 1, 2 and 3: 77, 82 and 82 checks at `PARA_ASIL_TARGET` 0, 1 and 2. The test is directed: the seed does not change its sequence. The figures are in `waveforms_sim/sfty_waves.md` |
| T35 (`tests/t35_apb_code.svh`) | TEST-024 | every wrong APB code found, correct codes never reported, one-sided change of the register copy | status bit and alarm for each wrong bit, no event for correct codes, read data code, transfer done | REQ-SAFE-002, REQ-SAFE-003 | two DUTs, sf, hm, all checkers | wrong code, address, control and data bits; one forced copy bit | waveforms_sim/tests/t35_bus.vcd | pass, seeds 1, 2 and 3: 9, 348 and 348 checks at `PARA_ASIL_TARGET` 0, 1 and 2, 2026-12-30. The figures are in `waveforms_sim/sfty_waves.md` |
| T36 (`tests/t36_queue_code.svh`) | TEST-025 | wrong bits and words from a wrong place in each of the eight queues | data right and count 1 for one bit; event, alarm and no new command for two bits and a wrong place | REQ-SAFE-004 | two DUTs, sf, hm, all checkers | changed words in the queue memories | waveforms_sim/tests/t36_bus.vcd | pass, seeds 1, 2 and 3: 6, 276 and 276 checks at `PARA_ASIL_TARGET` 0, 1 and 2, 2026-12-30. The figures are in `waveforms_sim/sfty_waves.md` |
| T37 (`tests/t37_pad_wdg.svh`) | TEST-028 | pad monitor, progress watchdog and lock | event inside the stated time and not before the limit, alarm, both lines released, settings unchanged after the lock | REQ-SAFE-008, REQ-SAFE-009, REQ-SAFE-010 | two DUTs, sf, hm, all checkers | lines held at 0 and 1, SCL driven in the target role, engines stopped | waveforms_sim/tests/t37_bus.vcd | pass, seeds 1, 2 and 3: 6, 80 and 80 checks at `PARA_ASIL_TARGET` 0, 1 and 2. The test is directed: the seed does not change its sequence. The figures are in `waveforms_sim/sfty_waves.md` |
| T38 (`tests/t38_inject.svh`) | TEST-029 | start-up test of HDS section 11.2.11 for every mechanism and signal group | refused, armed and done state, the one expected status bit, alarm, message or response error, normal traffic afterwards | REQ-SAFE-010, REQ-SAFE-011 | two DUTs, sf, hm, all checkers | test errors of `i3c_sfty_inj` | waveforms_sim/tests/t38_bus.vcd | pass, seeds 1, 2 and 3: 19, 517 and 684 checks at `PARA_ASIL_TARGET` 0, 1 and 2, 2026-12-30. The figures are in `waveforms_sim/sfty_waves.md` |
| T39 (`tests/t39_tgt_clocks.svh`) | TEST-027 | no false error of the target bus checker from 200 MHz to 600 MHz | responses, entries and data at six clocks, no event, alarm idle | REQ-SAFE-007, REQ-CLK-001 | two DUTs, sf, hm, all checkers | core clock of the target | waveforms_sim/tests/t39_bus.vcd | pass, seeds 1, 2 and 3: 261, 261 and 261 checks at `PARA_ASIL_TARGET` 0, 1 and 2, 2026-12-30. The figures are in `waveforms_sim/sfty_waves.md` |
| T42 (`tests/t42_ref_tables.svh`) | TEST-001, TEST-002 | random identities, rows and addresses in the two device tables of the controller | address and order of each model, all 16 rows of both tables after each round, next index, tries, answers to interrupts, data, no violation | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-008 | one DUT as controller, rt0, rt1, all checkers | none | waveforms_sim/tests/t42_bus.vcd | pass, seeds 1, 2 and 3 at `PARA_ASIL_TARGET` 0, 1 and 2: 646 checks each, 2026-12-30 |
| T43 (`tests/t43_ref_identity.svh`) | TEST-004, TEST-009, TEST-012 | random identity, addresses, limits and groups of two virtual targets | identities, limits, answers, group entries and data over the bus and in the registers, old addresses silent, no violation | REQ-FUNC-004, REQ-FUNC-008, REQ-FUNC-011 | one DUT as target, rc, all checkers | none | waveforms_sim/tests/t43_bus.vcd | pass, seeds 1, 2 and 3 at `PARA_ASIL_TARGET` 0, 1 and 2: 753 checks each, 2026-12-30 |
| T44 (`tests/t44_hdr_chain.svh`) | TEST-007, TEST-008 | chains of 2 to 5 HDR messages divided by the restart pattern, in both roles, with late commands and a refused write | one entry and one exit for each chain, order, address, command, data, length and result of each message, no violation | REQ-FUNC-006, REQ-FUNC-007 | one DUT as controller with rt0 and rt1, then one DUT as target with rc, all checkers | refused HDR-DDR write | waveforms_sim/tests/t44_bus.vcd | pass, seeds 1, 2 and 3 at `PARA_ASIL_TARGET` 0, 1 and 2: 759 checks each, 2026-12-30 |
| T45 (`tests/t45_tgt_off_on.svh`) | TEST-030 | nothing that the bus has set in the target survives a disable and enable | spike filter on, old addresses and group silent, registers cleared, limits of the software, both targets join again | REQ-FUNC-004, REQ-FUNC-008 | one DUT as target, rc, all checkers | none | waveforms_sim/tests/t45_bus.vcd | pass, seeds 1, 2 and 3 at `PARA_ASIL_TARGET` 0, 1 and 2: 49 checks each, 2026-12-30. It fails on the RTL before the fix of BUG-036 |

---

## 10. Results

### 10.1 Summary

| Campaign | Date | Tests or rows | Pass | Fail | Not evidenced |
|---|---|---|---|---|---|
| Three real seeds: T01 to T39 and T42 to T45, `PARA_ASIL_TARGET` 0, 1 and 2 (`logs/regression_seeds.txt`) | 2027-01-01 | 387 runs | 387 | 0 | 0 |
| Three real seeds: vendor cores, T40 and T41 (`logs/regression_seeds.txt`) | 2027-01-01 | 6 runs | 6 | 0 | 0 |
| Fault runs of T33 and T35 with the corrected tests (`logs/negative.md`) | 2027-01-01 | 5 faults | 5 | 0 | 0 |
| Metastability branch, 3 seeds, `PARA_ASIL_TARGET` = 2 (`logs/regression_summary.txt`) | 2026-12-30 | 117 runs | 117 | 0 | 0 |
| Synthesis branch (`logs/regression_synthesis.txt`) | 2026-12-26 | 33 runs | 33 | 0 | 0 |
| Fault runs (`logs/negative.md`) | 2026-12-26 | 41 faults | 41 | 0 | 0 |
| Safety builds, T01 to T39, seeds 1 to 3, `PARA_ASIL_TARGET` 0, 1 and 2 (`logs/regression_safety.txt`) | 2026-12-30 | 351 runs | 351 | 0 | 0 |
| Vendor cores, T40 and T41, seeds 1 to 3 (`logs/regression_safety.txt`) | 2026-12-30 | 6 runs | 6 | 0 | 0 |
| Fault runs of T34 to T41 (`logs/negative.md`) | 2026-12-30 | 10 faults | 10 | 0 | 0 |
| RTL with the fix of BUG-036: T42 to T45 with seeds 1 to 3, T01 to T39 with seed 1, `PARA_ASIL_TARGET` 0, 1 and 2 (`logs/regression_bug036.txt`) | 2026-12-30 | 153 runs | 153 | 0 | 0 |
| Vendor cores fetched by `scripts/ext_models.sh`, T40 and T41, seeds 1 to 3, RTL with the fix of BUG-036 (`logs/regression_bug036.txt`) | 2026-12-31 | 6 runs | 6 | 0 | 0 |
| Fault runs of T42 to T45 (`logs/negative.md`) | 2026-12-30 | 5 faults | 5 | 0 | 0 |
| Pad order, T22 with no or one slow cell, final RTL (`logs/pad_order.log`) | 2026-12-26 | 18 runs | 18 | 0 | 0 |
| Self tests of the I3C models (`logs/model_selftest.log`) | 2026-12-26 | 2 models | 2 | 0 | 0 |

**Correction of 2027-01-01.** The campaigns of 2026-12-30 and 2026-12-31 in this table were started without the simulator argument that sets the random values. Their runs with seeds 2 and 3 therefore repeat seed 1 and are no independent evidence. `scripts/regress.py` and `scripts/negative.py` now set the values. The first runs with real seeds failed in T33 and T35 with seeds 2 and 3; both were defects of the test: check H15 did not allow for a write that switches the request off, and T35 did not clear the events of its own random accesses. No new defect of the RTL was found by the seeds.

The pad order runs use the final RTL and every `u_dont_touch_*` cell of `../rtl/m_i3c_pad.sv`. The order of value and enable (I3C24, X8) is correct in all 18 runs. Three of the cells have no delay model, so their runs equal the run without a slow cell; the log shows `slow instances 0` for them. Before the fix of BUG-028 the run with the slow cell `u_dont_touch_role_sval` failed I3C11 (STOP set up below 19.2 ns), 17 of 18 runs passed (`logs/pad_order_before_bug028.log:18`); with the reset value 13 of `cbp` all runs pass. The runs of version 0.4 of this document on an older RTL are replaced.

### 10.2 Failing tests

| Test | First failure line (`run.log:line`) | Checker | Triage status |
|---|---|---|---|
| none | - | - | - |

Before the RTL fix of 2026-12-26, T26, T27 and T32 failed with every seed and in both branches: BUG-025, BUG-026 and BUG-027.

---

## 11. Coverage and assertion status

| Kind | Status | Evidence |
|---|---|---|
| Code coverage | line 89.5 % (4134/4617), after exclusions 98.1 % (4134/4215); toggle 58.5 % (76655/130970), after exclusions 69.9 % (75848/108502); 39 of 39 tests passed, seed 1, `PARA_ASIL_TARGET` = 2, the two IPs of the bench merged, toggle counts both directions | logs/code_coverage.txt, coverage_exclusions.csv, coverage_report.md |
| Functional coverage | 78 of 78 hit (100.0 %), 39 tests with the values of seed 1, `PARA_ASIL_TARGET` = 2 | logs/regression_summary.txt |
| Assertions | Assertions: 99, never fired: none, failed: none | logs/regression_summary.txt |
| Requirement coverage | 27 requirements, 4 without a simulation test (section 2.6) | vplan.csv |
| Static checks | rules PASS, lint 0 errors and 116 warnings, 18 of 18 parameter sets as expected, no register without a load | logs/static_checks.log |

The functional points are a list chosen by the author; they are not a proof of completeness.

---

## 12. Known gaps and inconsistencies

### 12.1 Inconsistencies between files

1. WF-017 differs from the simulation only in `o_pad_sda_oe` at the end of the SCL high phases; `waveforms_sim/waveform_compare.md` gives the reason (DEC-033, BUG-021). WF-001, WF-004 and WF-016 are corrected in the specification and match the simulation of 2026-12-26 (`waveforms_sim/waveform_compare.md`).
2. The HDS lists separate tests TEST-001 to TEST-022. The bench has 33 combined tests; the scenario IDs in section 9 give the relation.

### 12.2 Gaps of the method

| # | Gap | Effect |
|---|---|---|
| G1 | HDS items without a test (the uncovered lines in `coverage_report.md` show further branches): a stall of each ninth-bit type below and above the limit, HDR restart after an error, builds with `PARA_MAX_VER` 0 and 1, reset at random times (one fixed time is tested), random DMA lengths | A defect there is not seen |
| G2 | The I3C models are not a commercial VIP and were not compared with a silicon device | Section 8.7 |
| G3 | Reduced configurations (CFG-CTRL, CFG-TGT, CFG-I2C) are elaborated, not simulated | A functional defect of a reduced set is not seen |
| G4 | No formal proof of the items that the HDS marks FORMAL | They rest on simulation assertions |
| G5 | No timing data | REQ-IF-010 and REQ-CLK-002 rest on the gate count |
| G6 | The engineer approved the testcase waveforms of T01 to T32 on 2026-12-26 with one decision for all, without notes for each test. The fix of BUG-028 makes each STOP 1.7 ns longer and changed the waveform files of 25 of these tests; the sequence of values of each signal stayed the same. The engineer approved these 25 and the new T33 on 2026-12-27, also with one decision. The reviewer is Nguyen Quan, engineer (name given 2026-12-28, role given 2026-12-29; R-284). | `review_ledger.md` and section 14 show the state |
| G7 | The host-side model has no self test without the DUT, and it takes its field map from the CSR workbook | An error of the workbook is not found; section 5.12 lists what it does not judge |
| G8 | No test of a recovery with a target that sends on after the first 1 | BUG-021 is an analysis only |
| G9 | The target is 98 % for line, toggle and functional coverage (user, 2026-12-28). After the exclusions line has 98.1 % and functional coverage 100.0 %, but toggle only 69.9 % | Toggle coverage is not closed. The largest open groups are the tables DAT and DCT, the identities and the queue words; `coverage_report.md` |
| G10 | Folder and file names of the bug report and of the simulation output differ from the present layout rules of the verification skill, and older bug entries have no rows Source ID and Found on | Tools that expect the new names need the paths of section 4.5; the content is complete |
| G11 | No official model of an external device is used (R-323). Cores of two other vendors are connected as listed in section 8.11, outside the default build; the user accepted the self-written models on 2026-12-28 | The self-written models can repeat a misreading of the standard; behaviour of real parts is not covered |
| G12 | The fault campaign uses one workload and a sample of the bits of each element (section 6.5) | The measured rate has the stated interval; a fault without effect here can have an effect in other traffic |
| G13 | Gates, library cells and the memory macro have no fault runs | The coverage values of these parts rest on calculation and on T36 |

---

## 13. Risks, open questions and recommendations

| Item | Risk, question or recommendation | Options | Owner |
|---|---|---|---|
| 1 | Second opinion on the I3C models | Run T25 to T32 against a commercial model or a device | project |
| 2 | Tests for the items of G1 | Extend T05, T07, T14 | project |
| 3 | Simulation of CFG-CTRL and CFG-TGT | Add a parameter set to the bench | project |
| 4 | Code coverage target | Target set: 98 %. The list of exclusions exists (`coverage_exclusions.csv`). Open: more tests for toggle coverage | project |
| 5 | Reviewer in the ledger | Closed on 2026-12-29: Nguyen Quan, engineer | - |
| 6 | External devices | Decided on 2026-12-28: the self-written models are accepted, and models of other vendors are searched. The user agreed on 2026-12-28 to download the source of NXP, CHIPS Alliance and Caliptra RTL; these files stay outside the repository | user |
| 7 | BUG-031 to BUG-035 | Closed on 2026-12-29: fixed in commit 1fa67cc; T01 to T39 pass at `PARA_ASIL_TARGET` 0, 1 and 2 with seed 1 | - |
| 8 | Fault runs on a netlist | Repeat the campaign on the synthesized netlist with the target library | integrator |
| 9 | Few faults of `m_i3c_tgt_ccc` have an effect | Add command code traffic to the workload and inject more faults there | project |
| 10 | BUG-036 | Closed on 2026-12-30: fixed in commit f194972; T45 fails before and passes after the fix | - |

---

## 14. Approval

| Issue | Version | Reviewer (name, role) | Date | Disposition | Comments |
|---|---|---|---|---|---|
| as-built | 0.5 | Nguyen Quan, engineer | 2026-12-27 | Approved | Approved with the open items of sections 12.2 and 13; no comments |
| as-built | 0.6 | Nguyen Quan, engineer | 2026-12-28 | Approved | Approved with T34 to T39. The results of these tests were not in the document yet. On the same day the reviewer approved the waveforms of T34 to T39 and the list of coverage exclusions in advance, before they existed; nobody has inspected them at that time |

---

## Appendix A - Reproduction

```powershell
bash scripts/build.sh build_ms
bash scripts/build.sh build_syn -DVLSIT_SYNTHESIS
python scripts/regress.py build_ms out_ms --tests 1-33 --seeds 1,2,3 --logs logs
python scripts/regress.py build_syn out_syn --tests 1-33 --seeds 1 --logs logs
python scripts/negative.py ../rtl out_neg
$env:CELLS_DIR = 'tb/cells_dly'; bash scripts/build.sh build_dly; Remove-Item Env:CELLS_DIR
python scripts/regress.py build_dly out_dly --tests 22 --seeds 1 --args "+SLOW_CELL=u_dont_touch_val"
bash scripts/ext_models.sh ../../i3c_ext      # prints the values of NXP_DIR and CA_F: export both, then build
bash scripts/build.sh build_ext +define+ASIL=0
python scripts/regress.py build_ext out_ext --tests 40-41 --seeds 1,2,3
python scripts/waves.py build_wv waveforms_sim
python scripts/testwave.py build_wv waveforms_sim/tests
python scripts/coverage.py build_cov out_cov
python scripts/covreport.py
python scripts/param_sets.py
python scripts/ledger.py
python scripts/headers.py --check
python scripts/trace.py --check
```
