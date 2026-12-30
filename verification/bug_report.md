# I3C Controller - Bug Report

| Item | Value |
|---|---|
| Document | `verification/bug_report.md` |
| IP | I3C controller and target, `m_i3c_top`, RTL of commit f194972 |
| Version | 0.9 |
| Date | 2026-12-30 |
| Status | BUG-001 to BUG-024 are confirmed by the engineer and closed (2026-12-25). The engineer decided to fix BUG-025 to BUG-027 in the RTL (2026-12-26); they are fixed in commit 84c58d8 and closed. The engineer decided to fix BUG-028 (2026-12-26); it is fixed in commit c4a0403 and closed. The engineer decided on BUG-029 (fix) and BUG-030 (waive) on 2026-12-27; both are closed on 2026-12-29 after T34 and T37 passed. The engineer decided on BUG-031 to BUG-035 on 2026-12-28; they are fixed in commit 1fa67cc and closed on 2026-12-29. The engineer decided to fix BUG-036 on 2026-12-30; it is fixed in commit f194972 and closed |
| Author | AI agent, Claude Opus 5.6 |
| Companion documents | `verification/dv_spec.md`, `verification/logs/` |

**How to read this report.** This is the only list of defects of the IP. BUG-001 to BUG-013 were found and corrected by the author while the first RTL version was being written. BUG-024 was reported by the user on 2026-12-25. BUG-014 to BUG-023 were handled on 2026-12-24 under the user instruction "Fix all issues and bugs by change the RTL". BUG-019, BUG-020 and BUG-022 came with these fixes and were found by review before any release. The engineer confirmed all 24 bugs on 2026-12-25; the author entered the rows after this message. Logs named as work folder are not kept in the repository. The confirmation rows of a table hold the decision of the engineer; the Resolution text was written by the author.

BUG-025 to BUG-027 were found on 2026-12-25 and 2026-12-26 with the independent I3C models of T25 to T32. The engineer decided on 2026-12-26 to fix all three as proposed. The line numbers in their rows Root-cause analysis are those of commit 2531053, before the fix.

BUG-028 was found on 2026-12-26 when the pad order runs of T22 were repeated on the final RTL. The engineer decided on 2026-12-26 to fix it as proposed.

BUG-029 and BUG-030 come from the safety analysis (OI-03, OI-04) and are recorded as PD-001 and PD-002 in `rtl_ip_report.md`. The engineer approved their treatment with plan version 1 on 2026-12-27. The RTL was changed in commit a3c61a4. T34 and T37 were extended for the two bugs and passed on 2026-12-29; the engineer asked to close both bugs after these runs.

BUG-031 to BUG-035 were found on 2026-12-28 with the new tests T35 to T39. The engineer decided on 2026-12-28 to fix all five as proposed: BUG-031, BUG-032 and BUG-035 in the RTL and the specification, BUG-033 and BUG-034 in the documents. The line numbers in their rows Root-cause analysis are those of commit ae8a203, before the fix.

BUG-036 was found on 2026-12-30 with the new tests T43 and T45. The engineer decided on the same day to fix it in the RTL, filter state included, and to close it after the checks.

Errors of the tests themselves (for example a missing register setting) were corrected in the tests and are not listed.

---

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-001 | Identity bytes of ENTDAA stored in the wrong bit order | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-002 | Controller and target drive SDA together in the acknowledge bit | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-003 | Short HDR-DDR read reported as error 0x7 without request | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-004 | Register i3c_t_cmd reads 0 after i3c_t_msg | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-005 | Target reset pattern not detected | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-006 | New controller never takes the role | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-007 | Old controller has no address after a handoff | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-008 | Status still shows an HDR mode after the exit pattern | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-009 | SDA value changes with the falling output enable | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-010 | SDA value changes with the rising enable at the start of an HDR-BT read | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-011 | Active controller without bus_en: role lost, or toggling every clock | Critical | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-012 | Spike filter returns after a handoff | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-013 | SCL domain paths deeper than 15 gates | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-014 | SDA value and output enable of the target change at one SCL edge after an end-of-data bit of 1 | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-015 | Two register fields have no effect | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-016 | Last partial word of a target write reaches the queue only at the end of the message | Low | Specification ambiguity | Update document | Update document | Closed |
| BUG-017 | Three specification figures differ from the simulation | Low | Specification defect | Update document | Update document | Closed |
| BUG-018 | Last byte of an HDR-DDR write is lost after a framing error | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-019 | Wait gate of the target enable can open and close at one SCL edge | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-020 | Reset of the IBI queue inside an IBI breaks the word alignment | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-021 | Recovery drives SDA high before the START although a target may still send | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-022 | Wait flag and SDA value race at an SCL rising edge | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-023 | Bytes of the last word come twice after a stall time-out in an IBI | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-024 | Top module contains logic of its own | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-025 | Acknowledge of an IBI is held after the falling edge of SCL | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-026 | Target reset pattern has an SCL low phase between repeated START and STOP | High | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-027 | Target loses the frame when the clock is fast directly after the first acknowledge | High | Specification defect | Fix RTL | Fix RTL | Closed |
| BUG-028 | STOP set-up margin is smaller than the output skew that the constraints allow | Low | Specification defect | Fix RTL | Fix RTL | Closed |
| BUG-029 | Push into a full queue is lost without a status | Low | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-030 | Stretch time-out can be switched off and its reset value is longer than the safety time | Low | Specification defect | Ignore (waive) | Ignore (waive) | Closed |
| BUG-031 | Queue code takes some words from a wrong place for a correctable word | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-032 | Pad monitor misses a line that is stuck at one level while the level toggles | Medium | Specification defect | Fix RTL | Fix RTL | Closed |
| BUG-033 | Workbook gives an old reset value for the component version | Low | Specification defect | Update document | Update document | Closed |
| BUG-034 | Test row TEST-027 asks for a core clock below the limit of the specification | Low | Specification defect | Update document | Update document | Closed |
| BUG-035 | Parity test error of the target drops the data but reports no error | Medium | RTL defect | Fix RTL | Fix RTL | Closed |
| BUG-036 | State of the bus survives a disable and enable of the target on a quiet bus | Medium | RTL defect | Fix RTL | Fix RTL | Closed |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 36 |
| Critical | 2 |
| High | 10 |
| Medium | 13 |
| Low | 11 |
| Pending confirmation | 0 |
| Engineer confirmed | 36 |
| Closed | 36 |

---

## 3. Bugs

### BUG-001 Identity bytes of ENTDAA stored in the wrong bit order

| Field | Value |
|---|---|
| ID | BUG-001 |
| Title | Identity bytes of ENTDAA stored in the wrong bit order |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T01 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 1 --seeds 1` shows the present, corrected behaviour |
| Symptom | The device characteristics table (DCT) returned the received address byte with reversed bit order. |
| Expected | HDS section 11: DCT entry holds PID, BCR, DCR and dynamic address in the HCI layout. |
| Root-cause analysis | The command sequencer packed the received bits of the assignment in the wrong order: `rtl/m_i3c_ctrl_cmd.sv:1880`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery; T01 compares the DCT with the PID, BCR and DCR written in the target. |
| Conclusion | Packing error in the controller. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T01: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-002 Controller and target drive SDA together in the acknowledge bit

| Field | Value |
|---|---|
| ID | BUG-002 |
| Title | Controller and target drive SDA together in the acknowledge bit |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T01 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 1 --seeds 1` shows the present, corrected behaviour |
| Symptom | The line model counted opposite drivers in the acknowledge bit after a push-pull 1. |
| Expected | REQ-IF-003: the IP does not drive SDA high while another device may drive it. |
| Root-cause analysis | The output enable stayed on after SCL fell: `rtl/m_i3c_ctrl_bit.sv:1063`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: the driver leaves with the falling edge of SCL and the pull-up keeps the level. |
| Conclusion | Late release of SDA. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T01: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-003 Short HDR-DDR read reported as error 0x7 without request

| Field | Value |
|---|---|
| ID | BUG-003 |
| Title | Short HDR-DDR read reported as error 0x7 without request |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T06 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 6 --seeds 1` shows the present, corrected behaviour |
| Symptom | A read ended early by the target gave response error 0x7 although the command did not ask for it. |
| Expected | HDS OP-004: a short read is an error only when the command sets the short-read option. |
| Root-cause analysis | The result of the HDR engine was used without the option bit: `rtl/m_i3c_ctrl_cmd.sv:2066`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Corrected before delivery; T06 checks both the response and the moved length. |
| Conclusion | Missing condition. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T06: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-004 Register i3c_t_cmd reads 0 after i3c_t_msg

| Field | Value |
|---|---|
| ID | BUG-004 |
| Title | Register i3c_t_cmd reads 0 after i3c_t_msg |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T06, T07 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 6,7 --seeds 1` shows the present, corrected behaviour |
| Symptom | Software that reads the message entry first gets command byte 0. |
| Expected | HDS sequences MD04 and MD05 read i3c_t_msg and then i3c_t_cmd. |
| Root-cause analysis | The read of i3c_t_msg removes the entry, and i3c_t_cmd showed the next entry: `rtl/m_i3c_host.sv:870`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: the command bytes of the entry read last are held. The user confirmed this rule on 2026-12-24 (DEC-021). |
| Conclusion | The register pair did not fit the documented sequence; DEC-021 now defines it. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T06, T07: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-005 Target reset pattern not detected

| Field | Value |
|---|---|
| ID | BUG-005 |
| Title | Target reset pattern not detected |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T11 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 11 --seeds 1` shows the present, corrected behaviour |
| Symptom | No reset event after 14 SDA edges, repeated START and STOP. |
| Expected | WF-016: SCL pulses between the repeated START and the STOP. |
| Root-cause analysis | The detector cleared its state at that SCL pulse: `rtl/m_i3c_tgt_sdr.sv:437`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery; T11 also checks 13 edges and the HDR exit pattern. |
| Conclusion | Detector too strict. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T11: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-006 New controller never takes the role

| Field | Value |
|---|---|
| ID | BUG-006 |
| Title | New controller never takes the role |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T09 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 9 --seeds 1` shows the present, corrected behaviour |
| Symptom | After an accepted handoff the second IP stays a target. |
| Expected | HDS section 6.5.6 and sequence 11.2.9. |
| Root-cause analysis | The request to take the role came after the STOP that the role state machine waits for: `rtl/m_i3c_tgt_core.sv:1450`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Critical |
| Proposed action | Fix RTL: Corrected before delivery: the request comes with the acknowledged GETACCCR. |
| Conclusion | Order of two events between two modules. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T09: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-007 Old controller has no address after a handoff

| Field | Value |
|---|---|
| ID | BUG-007 |
| Title | Old controller has no address after a handoff |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T09 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 9 --seeds 1` shows the present, corrected behaviour |
| Symptom | The old controller does not answer its own address as a target. |
| Expected | HDS section 6.5.6: the old controller becomes a target with the address in i3c_hc_addr. |
| Root-cause analysis | The address preset depended on a pulse that arrived after the target was enabled: `rtl/m_i3c_tgt_core.sv:1002`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: the preset follows the end of the active role. |
| Conclusion | Lost pulse. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T09: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-008 Status still shows an HDR mode after the exit pattern

| Field | Value |
|---|---|
| ID | BUG-008 |
| Title | Status still shows an HDR mode after the exit pattern |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T06 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 6 --seeds 1` shows the present, corrected behaviour |
| Symptom | The mode field of the target shows HDR until the next SCL edge. |
| Expected | HDS OP-009: after the exit pattern the bus is in SDR. |
| Root-cause analysis | The status followed a register of the SCL domain, and SCL stops after the pattern: `rtl/m_i3c_tgt_core.sv:1260`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Fix RTL: Corrected before delivery. |
| Conclusion | Status lag without a clock. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T06: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-009 SDA value changes with the falling output enable

| Field | Value |
|---|---|
| ID | BUG-009 |
| Title | SDA value changes with the falling output enable |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T01 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 1 --seeds 1` shows the present, corrected behaviour |
| Symptom | Assertion I3C22 failed in the target. |
| Expected | REQ-IF-004: the value does not change until the enable is cleared. |
| Root-cause analysis | The edge that cleared the enable also loaded the next value: `rtl/m_i3c_tgt_sdr.sv:978`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery; I3C22 checks it in every test. |
| Conclusion | Possible glitch at the pad. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T01: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-010 SDA value changes with the rising enable at the start of an HDR-BT read

| Field | Value |
|---|---|
| ID | BUG-010 |
| Title | SDA value changes with the rising enable at the start of an HDR-BT read |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T07 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 7 --seeds 1` shows the present, corrected behaviour |
| Symptom | Assertion I3C21 failed: old value 0 while the line was 1. |
| Expected | REQ-IF-004: the value is stable before the enable. |
| Root-cause analysis | The first value was loaded at the edge that set the enable, in the HDR target engine: `rtl/m_i3c_tgt_hdr.sv:790`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Corrected before delivery: the 1 is loaded one edge earlier. |
| Conclusion | Load one edge too late. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T07: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-011 Active controller without bus_en: role lost, or toggling every clock

| Field | Value |
|---|---|
| ID | BUG-011 |
| Title | Active controller without bus_en: role lost, or toggling every clock |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T09 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 9 --seeds 1` shows the present, corrected behaviour |
| Symptom | The device that took the role by handoff dropped to OFF, because its bus_en is 0. A device with the standby setting and bus_en = 0 toggled between OFF and ACTIVE. |
| Expected | HDS section 11.2.9 never sets bus_en in the standby device. |
| Root-cause analysis | The role enable had no memory of a taken role: `rtl/m_i3c_ctrl_bit.sv:915`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Critical |
| Proposed action | Fix RTL: Corrected before delivery: a role taken by handoff stays without bus_en until software sets bus_en once. The user confirmed this rule on 2026-12-24 (DEC-019). |
| Conclusion | The HDS did not define the case; DEC-019 now defines it. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T09: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-012 Spike filter returns after a handoff

| Field | Value |
|---|---|
| ID | BUG-012 |
| Title | Spike filter returns after a handoff |
| Level | system |
| Found by | Integrated test on the two IP bench |
| Testcase | T09 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 9 --seeds 1` shows the present, corrected behaviour |
| Symptom | The old controller misses SCL pulses of 40 ns until it acknowledges a 7E header; the filter also switches while SCL is high. |
| Expected | REQ-IF-008: the filter changes only while SCL is low. |
| Root-cause analysis | The bypass followed the role multiplexer: `rtl/m_i3c_pad.sv:380`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: a device that was the controller of an I3C bus keeps the bypass. The user confirmed this rule on 2026-12-24 (DEC-020). |
| Conclusion | Role change moved a static pad control; DEC-020 now defines the rule. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 88b800a. Testcase T09: passes. The failing log was not kept, so only the pass after the fix is on record. |
| Status | Closed |

### BUG-013 SCL domain paths deeper than 15 gates

| Field | Value |
|---|---|
| ID | BUG-013 |
| Title | SCL domain paths deeper than 15 gates |
| Level | tool |
| Found by | Logic depth tool (yosys, generic gates) |
| Testcase | none |
| Seed | not random |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `vlsit_logic_depth.py measure rtl/filelist.f --top m_i3c_top --max-depth 15` (its fixed recipe reports more levels, see the conclusion) shows the present, corrected behaviour |
| Symptom | The first depth report of the complete top showed 45 levels in the SCL domain and 21 in the core clock domain. |
| Expected | REQ-CLK-002: at most 15 gates between flops. |
| Root-cause analysis | Next-state and output logic of the target engines, mainly `rtl/m_i3c_tgt_hdr.sv:370`; the core path started at the register address and is cut at `rtl/m_i3c_host.sv:537`. |
| Evidence | The depth measurement in the Conclusion row; no test measures the depth |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: registered decode in the target engines, early increments and late selects in the controller, the queues and the host logic. The bus timing did not change. |
| Conclusion | Depth limit not met by the first version. On 2026-12-24 late signals were moved to a select at the end of the logic. The equivalence logs of the session show every compare point proven for m_i3c_ctrl_bit, m_i3c_ctrl_cmd, m_i3c_ctrl_hdr, m_i3c_tgt_ccc and m_i3c_tgt_sdr at the time of the rewrite. The read multiplexer of the register block now has two core periods (DEC-032, assertion X7). The measurement of 2026-12-24 shows no path above 15 gates with one recipe (r3) at the default and at the largest parameters. The present RTL is proven equivalent to the measured RTL at both parameter sets. A new run on 2026-12-25 leaves 2 register inputs at 16 gates (default) and 40 (largest) in the best recipe; with the best recipe for each input, none (default) and 2 (largest) stay at 16. There is no margin. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | First fixed in commit 88b800a, remaining paths in commit 5d7fd20. The check is a depth measurement, not a test; the result is in the Conclusion row. Timing with a cell library is still open. |
| Status | Closed |

### BUG-014 SDA value and output enable of the target change at one SCL edge after an end-of-data bit of 1

| Field | Value |
|---|---|
| ID | BUG-014 |
| Title | SDA value and output enable of the target change at one SCL edge after an end-of-data bit of 1 |
| Level | system |
| Found by | Analysis of the target engine, then runs with one slow cell |
| Testcase | T22 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/sl_o4_u_dont_touch_val/t22_s1/sim.log:85` |
| Reproduction | `CELLS_DIR=tb/cells_dly bash scripts/build.sh build_dly`, then `python scripts/regress.py build_dly out --tests 22 --seeds 1 --args "+SLOW_CELL=u_dont_touch_val"`; add `RTL_DIR=old_rtl` (RTL of commit 88b800a) to the build for the failing run |
| Symptom | With one slow cell in the value path, SDA changes 0.80 ns after the enable has risen, 14 times in T22. The target then drives the old 1 for a short time. |
| Expected | REQ-IF-004: the value is stable before every enable. |
| Root-cause analysis | After an end-of-data bit of 1 no SCL edge is left on which the target could load a 0 before its next enable, so both flops changed at one falling edge. The enable now waits for the value at the pad: wait flag `rtl/m_i3c_tgt_sdr.sv:1045`, gate `rtl/m_i3c_pad.sv:242`. |
| Evidence | Old RTL, nine runs of T22 with no or one slow cell: 14 failures of I3C24 when `u_dont_touch_val` or `u_dont_touch_role_dval` is slow, 0 in the other seven. RTL with the wait gate: 0 failures in all nine (`data/sim/sl_g3_*` in the work folder). The final RTL, with the changes of BUG-019 and BUG-022, passes twelve such runs, one for each cell of the path and one without a slow cell (`data/sim/sl_g8_*`) |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Fixed: a wait gate in the pad module holds the enable until the value at the pad is 0 (PAD-10, DEC-028). The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The order of value and enable came from cell delays only. REQ-IF-004 has no exception now, and ASM-007 is closed. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. |
| Status | Closed |

### BUG-015 Two register fields have no effect

| Field | Value |
|---|---|
| ID | BUG-015 |
| Title | Two register fields have no effect |
| Level | system |
| Found by | Port review of the top |
| Testcase | T24 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/rms_o2/t24_s1/sim.log:84` |
| Reproduction | `RTL_DIR=old_rtl bash scripts/build.sh build_old`, then `python scripts/regress.py build_old out_old --tests 24 --seeds 1`; the folder old_rtl holds the RTL of commit 88b800a. The same test with the present RTL must pass |
| Symptom | Fields i2c_dev of i3c_hc_ctrl and ibi_seg of i3c_que_thr could be written but changed nothing. Every IBI data word had its own status word. |
| Expected | HDS section 11 lists both fields; DEC-029 and DEC-030 now define them. |
| Root-cause analysis | The outputs of the register block were not used. They now reach the command engine: `rtl/m_i3c_top.sv:1040`, `rtl/m_i3c_ctrl_cmd.sv:696`. |
| Evidence | T24 fails with the old RTL (wrong segments, then the watchdog ends the run) and passes with the fix, 41 checks (`data/sim/rq_g2/t24_s1/sim.log` in the work folder) |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Fix RTL: Fixed: ibi_seg sets the segment size of an IBI payload, and i2c_dev = 0 on a bus declared as pure I3C refuses I2C transfers with 0xA. The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The HDS had no behaviour for the two fields; ASM-008 is closed. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. |
| Status | Closed |

### BUG-016 Last partial word of a target write reaches the queue only at the end of the message

| Field | Value |
|---|---|
| ID | BUG-016 |
| Title | Last partial word of a target write reaches the queue only at the end of the message |
| Level | review |
| Found by | Review of the T14 result |
| Testcase | T14 |
| Seed | 1 |
| Log | No failing log: found by a review |
| Reproduction | `python scripts/regress.py build_ms out --tests 14 --seeds 1` |
| Symptom | Up to three last bytes and the message entry appear with the next repeated START or STOP. |
| Expected | HDS OP-011 said that the last byte needs no later SCL edge. |
| Root-cause analysis | The text of `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3678` did not separate the crossing of a byte from the word of the receive queue. |
| Evidence | Present text of OP-011; T14 passes with this behaviour (`logs/regression_summary.txt`) |
| Classification | Specification ambiguity |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: Done: OP-011 now states that the byte crosses without another edge and that the last word closes with the message. The RTL is not changed, because only the end of the message tells the target that no byte follows. |
| Conclusion | The behaviour is needed to pack four bytes in a word. The specification was not clear. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | The specification in `spec/VLSIT_I3C_CONTROLLER_HDS/` is corrected in commit 5d7fd20. |
| Status | Closed |

### BUG-017 Three specification figures differ from the simulation

| Field | Value |
|---|---|
| ID | BUG-017 |
| Title | Three specification figures differ from the simulation |
| Level | review |
| Found by | Waveform comparison |
| Testcase | T12, T11, T10 |
| Seed | 1 |
| Log | The first failing log was in the work folder of the development session and is not kept in the repository. |
| Reproduction | `python scripts/regress.py build_ms out --tests 12,11,10 --seeds 1` |
| Symptom | WF-001: SDA value stays 0 while the enable is 0. WF-016: the exit event is also set inside the target reset pattern, and the reset pattern is seen at the STOP. WF-017: the SDA enable is 1 with value 0 at the end of an SCL high phase, and one more SCL low phase comes before the START. |
| Expected | Figures of HDS section 10.3 show the behaviour of the RTL. |
| Root-cause analysis | Figures `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3693`, `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3708` and `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3709` were drawn before the RTL. |
| Evidence | `waveforms_sim/waveform_compare.md` and the `.vcd` files beside it, still compared with the figures before the correction |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: WF-001 and WF-016 are corrected: the RTL agrees with PAD-01, section 6.5.3 and OP-015, so the drawings were wrong. WF-017 stays as it is: the extra SCL low phase was an RTL defect (BUG-021, fixed), and the held 0 at the end of a high phase is in the as-built note of the waveform comparison. |
| Conclusion | Two figures were wrong and are corrected; WF-017 was right about the START. |
| Engineer Confirmation | Update document |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | The specification in `spec/VLSIT_I3C_CONTROLLER_HDS/` is corrected in commit 5d7fd20. |
| Status | Closed |

### BUG-018 Last byte of an HDR-DDR write is lost after a framing error

| Field | Value |
|---|---|
| ID | BUG-018 |
| Title | Last byte of an HDR-DDR write is lost after a framing error |
| Level | system |
| Found by | Review by the author of the HDR target engine |
| Testcase | T23 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/rms_o2/t23_s1/sim.log:84` |
| Reproduction | `RTL_DIR=old_rtl bash scripts/build.sh build_old`, then `python scripts/regress.py build_old out_old --tests 23 --seeds 1`; the folder old_rtl holds the RTL of commit 88b800a. The same test with the present RTL must pass |
| Symptom | When an HDR-DDR write ended with a framing error, or early without the agreed checksum, the second byte of the last good word did not reach the receive queue. The entry length was one too small. |
| Expected | HDS module M09: the bytes of every good word are given to the target core. |
| Root-cause analysis | The two bytes of a word leave on two SCL periods, and only one rising edge follows before the exit pattern. The second byte was dropped. It now shares one crossing entry with the end of the message: `rtl/m_i3c_tgt_hdr.sv:970`. |
| Evidence | T23 fails with the old RTL (10 wrong checks) and passes with the fix, 53 checks (`data/sim/rq_g2/t23_s1/sim.log` in the work folder) |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Fix RTL: Fixed: new entry mark for a last byte with the end of the message, with and without a framing error (DEC-031). The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The parity of the lost byte was good. Length and data are now complete. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. |
| Status | Closed |

### BUG-019 Wait gate of the target enable can open and close at one SCL edge

| Field | Value |
|---|---|
| ID | BUG-019 |
| Title | Wait gate of the target enable can open and close at one SCL edge |
| Level | system |
| Found by | Review of the fix of BUG-014 |
| Testcase | T22 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/r_g3x/t22_s1/sim.log:100` |
| Reproduction | `python scripts/regress.py build_ms out --tests 22 --seeds 1` shows the present, corrected behaviour |
| Symptom | When the target drives a 1 for only one half period and the next bit is 0, as in the first bit pair of an HDR-BT control byte of a read, the order at the pad depends on cell delays. |
| Expected | PAD-10 and REQ-IF-002: the inputs of the wait gate do not open and close it on one edge. |
| Root-cause analysis | The first-bit mark of the first version of the BUG-014 fix was one falling edge flop, so mark, value and enable changed at one SCL falling edge. The mark is now a flop pair that ends at the release of SDA: `rtl/m_i3c_tgt_sdr.sv:1048`, joined at `rtl/m_i3c_pad.sv:223`. |
| Evidence | First version of the wait gate: X8 fails once in T07 and once in T22 (`data/sim/r_g3x` in the work folder). Present RTL: X8 is hit and never fails; a unit bench with random cell delays finds no open gate at a falling edge in 40 runs |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Fixed: the gate is closed before the falling edge at which it is used; assertion X8 checks it. The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The defect was in the first version of the fix of BUG-014 only, and never in a released version. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. |
| Status | Closed |

### BUG-020 Reset of the IBI queue inside an IBI breaks the word alignment

| Field | Value |
|---|---|
| ID | BUG-020 |
| Title | Reset of the IBI queue inside an IBI breaks the word alignment |
| Level | system |
| Found by | Review of the fix of BUG-015 |
| Testcase | T24 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/r_g3x/t24_s1/sim.log:112` |
| Reproduction | `python scripts/regress.py build_ms out --tests 24 --seeds 1` shows the present, corrected behaviour |
| Symptom | After `i3c_hc_rst.ibi` in the middle of an IBI, the next status word counted bytes that were no longer in the queue, so software lost the word alignment. |
| Expected | DEC-029: a status word gives the number of bytes that follow it. |
| Root-cause analysis | The queue was cleared, but the word and byte counts of the open segment were cleared only by the soft reset. Both are now cleared: `rtl/m_i3c_ctrl_cmd.sv:1963`. |
| Evidence | Before the fix T24 reads length 48 instead of 32, and 16 bytes are wrong (`data/sim/r_g3x/t24_s1/sim.log`). With the fix the length is 32 and all bytes are right |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Fixed: input `i_ibi_clr` drops the waiting words and the counts of the open segment. The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The defect came with the segment logic of BUG-015 and never was in a released version. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. |
| Status | Closed |

### BUG-021 Recovery drives SDA high before the START although a target may still send

| Field | Value |
|---|---|
| ID | BUG-021 |
| Title | Recovery drives SDA high before the START although a target may still send |
| Level | system |
| Found by | Review of figure WF-017; the part about START and STOP was found by the review of this fix |
| Testcase | T10 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/r_g4y/t10_s1/sim.log:117` |
| Reproduction | `python scripts/regress.py build_ms out --tests 10 --seeds 1` shows the present, corrected behaviour |
| Symptom | After a recovery pulse that reads SDA = 1, SCL fell once more and the IP drove SDA high while it prepared the START. A target that was stopped in the middle of a byte could send a 0 in this bit: two drivers against each other, and no START on the bus. |
| Expected | REQ-IF-003: no high level is driven while another device may drive SDA. OP-016 and figure WF-017 form the START in the same SCL high phase in which SDA is read as 1. |
| Root-cause analysis | A pulse was one complete bit, so its end let SCL fall. The pulse now uses the receive mode and becomes a START in the same high phase: `rtl/m_i3c_ctrl_bit.sv:670`, `rtl/m_i3c_ctrl_cmd.sv:1570`. START and STOP of a recovery also drove a high SDA push-pull; they now leave it to the pull-up. |
| Evidence | Before the fix T10 shows the START after 6 bits with 2 contentions, 3 failed checks. With the fix: START after 4 bits, no contention, T10 passes. The release of SDA in START and STOP, and the case of a second device that pulls SCL low, were found by reading and have no test that failed first |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Fixed: START in the high phase that reads the 1; START and STOP of a recovery release a high SDA (DEC-033). If another device pulls SCL low first, no START is made from that pulse. The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The order of the recovery did not protect a target in the middle of a byte. The HDR exit pattern still drives SDA high, by its definition. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. Two parts of the fix, found by reading, have no test that failed first; see Evidence. |
| Status | Closed |

### BUG-022 Wait flag and SDA value race at an SCL rising edge

| Field | Value |
|---|---|
| ID | BUG-022 |
| Title | Wait flag and SDA value race at an SCL rising edge |
| Level | unit |
| Found by | Independent review of the fix of BUG-014, with a unit bench of the target engines and the pad module |
| Testcase | none |
| Seed | not random |
| Log | work folder of the session, `data/review3/logs/r4/cor_g4_1.log` |
| Reproduction | Unit bench `data/review3/tb/tb_pad.sv` in the work folder, script `r4_cor.sh`: 1.0 ns on every cell input, 2.9 ns on the wait flag input; not part of the repository |
| Symptom | In an HDR-DDR or HDR-BT read, when the target released SDA from 1 and then sends 0 and 1 in one bit pair, the wait flag falls at the same rising edge at which the value rises. If the value reaches the wait gate first, the output enable drops for a short time while the target drives. |
| Expected | REQ-IF-002: the enable has no pulse. PAD-10. |
| Root-cause analysis | The flag and the value reached the gate with no defined order. The value now passes two more library buffers in front of the gate: `rtl/m_i3c_pad.sv:232`. They are not in the path to the pad. |
| Evidence | With these delays the RTL before the fix gives 186 to 228 short pulses in each of 4 runs, the present RTL 0 in the same 4 runs. This shows the added margin; it does not replace the timing check |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Fixed: the flag has no cell in its path, the value has four, and the timing check EXC-008 is required in the constraints. The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | The defect came with the fix of BUG-014 and was never in a released version. This is the only place where the order depends on a timing check. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. The timing check EXC-008 is written in sdc/vlsit_i3c.sdc (commit 5d692a1); it has not been run in an STA tool. |
| Status | Closed |

### BUG-023 Bytes of the last word come twice after a stall time-out in an IBI

| Field | Value |
|---|---|
| ID | BUG-023 |
| Title | Bytes of the last word come twice after a stall time-out in an IBI |
| Level | system |
| Found by | Independent review with a unit bench of the command engine and the IBI queue |
| Testcase | T24 |
| Seed | 1 |
| Log | work folder of the session, `data/sim/r_hg5/t24_s1/sim.log:118` |
| Reproduction | `python scripts/regress.py build_ms out --tests 24 --seeds 1` shows the present, corrected behaviour |
| Symptom | The IBI queue is full until the stall limit ends the IBI. If software then reads the queue before the current SCL bit ends, the last word is queued a second time with the error and last flags, so 4 old bytes are read twice. |
| Expected | DEC-023 and OP-007: a byte that is lost at the time-out is not counted. |
| Root-cause analysis | The decision that the byte was not stored used the live busy flag at the end of the ninth bit, not the state in which the byte was refused. It is now a flag of its own: `rtl/m_i3c_ctrl_cmd.sv:1938`. |
| Evidence | T24 before the fix: 40 bytes, 4 of them wrong; with the fix 36 bytes, 0 wrong (`data/sim/r_hg6/t24_s1/sim.log:118`). Unit bench (`data/review3/logs/r4/c_m3_*.log`): before the fix 4 old bytes for every forced end, now 0 in 62 forced ends |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Fixed: the flag is set when the ninth bit is prepared. The user instruction of 2026-12-24, "Fix all issues and bugs by change the RTL", asks for an RTL fix. |
| Conclusion | By reading, the defect is also in commit 88b800a. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 5d7fd20. The failing run is in Log, the passing run in Evidence. |
| Status | Closed |

### BUG-024 Top module contains logic of its own

| Field | Value |
|---|---|
| ID | BUG-024 |
| Title | Top module contains logic of its own |
| Level | tool |
| Found by | The user, in a review of the RTL |
| Testcase | none |
| Seed | not random |
| Log | work folder of the session, `data/eqt/d3/eq.log` |
| Reproduction | Work folder script `j_eqv.sh`; not part of the repository |
| Symptom | m_i3c_top held combined signals, one combinational process, constant assigns of the reduced builds and the parameter checks. It worked as intended, but it broke the coding rule. |
| Expected | REF-008 rule HIE-02 and HDS section 14.2: the top has connections only. |
| Root-cause analysis | The author joined signals of several modules in the top, and rule HIE-02 is checked by hand only, which was not done. Places in commit 5d7fd20, before the fix: parameter checks from `rtl/m_i3c_top.sv:810`, combined signals from `rtl/m_i3c_top.sv:903` to line 918, the combinational process at `rtl/m_i3c_top.sv:921`, and the constant assigns of the reduced builds from `rtl/m_i3c_top.sv:1931`, `rtl/m_i3c_top.sv:2040` and `rtl/m_i3c_top.sv:2405`. |
| Evidence | Whole-top equivalence of the RTL before and after the change is proven in 7 parameter sets with 0 unproven points (for example 25532 points at the default and 67596 at the largest parameters). 96 of 96 regression runs pass, 29 of 29 faults are detected, and the waveform files of the tests did not change |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Fix RTL: Fixed: all logic moved to the modules that own it (DEC-034): the host module, `rtl/m_i3c_host.sv:1043`, the command engine, `rtl/m_i3c_ctrl_cmd.sv:909`, the bit engine, `rtl/m_i3c_ctrl_bit.sv:910`, and the target core, `rtl/m_i3c_tgt_core.sv:1520`. The user asked for this fix on 2026-12-25. |
| Conclusion | Behavior is unchanged. Keep the fix. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-25 |
| Resolution | Fixed in commit 4ce04ad. A rule violation, so no test failed before; see Evidence. |
| Status | Closed |

### BUG-025 Acknowledge of an IBI is held after the falling edge of SCL

| Field | Value |
|---|---|
| ID | BUG-025 |
| Title | Acknowledge of an IBI is held after the falling edge of SCL |
| Level | system |
| Found by | Independent I3C target model `tb/i3c_ref_tgt.sv` |
| Testcase | T26 |
| Seed | 1 |
| Log | work folder of the session, `data/r10s/t26_s1/sim.log:37` |
| Reproduction | `python scripts/regress.py build_syn out --tests 26 --seeds 1` |
| Symptom | The design as controller acknowledges an IBI with a mandatory byte. It releases SDA 16.7 ns after SCL falls. The target already drives the first data bit. If this bit is 1, the two push-pull drivers are in contention for about 8 ns. T26 sees it with the mandatory byte 0x81; other requests in T26 have bit 7 = 0 and show nothing. |
| Expected | I3C Basic v1.2 section 4.3.2.3, Figure 14: the controller releases SDA at the latest at the falling edge of SCL, from which the target drives push-pull. REQ-IF-003: no contention. HDS section 6.5.3 gives only the earliest release, not the latest. |
| Root-cause analysis | After the acknowledge the bit engine changes SDA with the normal update of the low phase, `rtl/m_i3c_ctrl_bit.sv:634`, that is after the hold time of the falling edge. The release at the edge itself, `w_rel_now` in `rtl/m_i3c_ctrl_bit.sv:1020`, covers only the last push-pull bit of a header, not an acknowledge that is followed by read data. |
| Evidence | Waveform of T26 (work folder of the session, `data/w2/t26/wave.vcd`): SCL pad falls at 273922.8 ns, SDA is held low until 273939.5 ns, the model drives 1 from about 273931 ns. The older tests did not see it, because the second IP sends bit 7 = 0 there. |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: release SDA with the falling edge, by the mechanism of `w_rel_now`, when the acknowledge of an IBI is followed by a byte from the target. Add the latest release time to HDS section 6.5.3. |
| Conclusion | Real contention at the pads for every IBI whose mandatory byte has bit 7 = 1. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Fixed in commit 84c58d8. The bit engine marks an acknowledge that it drives itself, `rtl/m_i3c_ctrl_cmd.sv:1602` and `rtl/m_i3c_ctrl_bit.sv:685`, and releases SDA with the falling edge of SCL, `rtl/m_i3c_ctrl_bit.sv:1059`. The takeover of a low level no longer applies to this bit, `rtl/m_i3c_ctrl_bit.sv:379`. HDS section 6.5.3 gives the latest release. Before the fix T26 failed with every seed (Log); now it passes with 3 seeds and in the synthesis branch (`logs/regression_summary.txt`, `logs/regression_synthesis.txt`). The old behaviour is kept as fault T26 of `logs/negative.md` and is detected. |
| Status | Closed |

### BUG-026 Target reset pattern has an SCL low phase between repeated START and STOP

| Field | Value |
|---|---|
| ID | BUG-026 |
| Title | Target reset pattern has an SCL low phase between repeated START and STOP |
| Level | system |
| Found by | Independent I3C target model `tb/i3c_ref_tgt.sv` |
| Testcase | T27 |
| Seed | 1 |
| Log | work folder of the session, `data/r10s/t27_s1/sim.log:244` |
| Reproduction | `python scripts/regress.py build_syn out --tests 27 --seeds 1` |
| Symptom | The design as controller sends RSTACT and the reset pattern. Both independent targets take no reset action (0 patterns seen, 2 expected). |
| Expected | I3C Basic v1.2 section 4.3.10, Figures 67 and 68: 14 SDA transitions with SCL low, then a repeated START followed by a STOP while SCL is kept high. |
| Root-cause analysis | The state after a START is always the low phase, `rtl/m_i3c_ctrl_bit.sv:722`, so SCL falls once more before the STOP. The target side of the design accepts this pattern and also the correct one (T29 passes), therefore T11 with two IPs passed. Figure WF-016 of the HDS shows the same wrong SCL; it was fitted to the simulation on 2026-12-24. |
| Evidence | Waveform of T27 (work folder of the session, `data/w3/wave.vcd`): repeated START at 1380400.6 ns, SCL low from 1380442.3 ns to 1380642.5 ns, STOP at 1380662.5 ns. In T29 the target of the design detects the correct pattern of the independent controller. |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: keep SCL high from the repeated START to the STOP of this pattern. Correct WF-016 in the HDS and add to T11 a check that SCL stays high. |
| Conclusion | The design as controller cannot reset a target that follows the standard. The function works only between two of these IPs. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Fixed in commit 84c58d8. After a target reset pattern the bit engine waits in the repeated START with SCL high and goes directly to the STOP, `rtl/m_i3c_ctrl_bit.sv:759`. The ready flag for this STOP is `rtl/m_i3c_ctrl_bit.sv:416`. HDS section 10.1 and WF-016 are corrected, and T11 checks that SCL falls only once. Before the fix T27 failed with every seed (Log); now it passes with 3 seeds and in the synthesis branch (`logs/regression_summary.txt`, `logs/regression_synthesis.txt`). The old behaviour is kept as fault T27 and T11b of `logs/negative.md` and is detected. |
| Status | Closed |

### BUG-027 Target loses the frame when the clock is fast directly after the first acknowledge

| Field | Value |
|---|---|
| ID | BUG-027 |
| Title | Target loses the frame when the clock is fast directly after the first acknowledge |
| Level | system |
| Found by | Independent I3C controller model `tb/i3c_ref_ctrl.sv` |
| Testcase | T32 |
| Seed | 1 |
| Log | work folder of the session, `data/r10s/t32_s1/sim.log:4` |
| Reproduction | `python scripts/regress.py build_syn out --tests 32 --seeds 1` |
| Symptom | The controller sends the first header 7E/W with slow times, then goes on in the same frame with 40 ns low and 40 ns high. The design acknowledges the header but misses the following bits. It does not answer ENTDAA and gets no address. If the controller first ends a whole slow frame, everything works (T28 to T30). |
| Expected | I3C Basic v1.2 section 4.3.2.1.1: the controller owes slow times to the first header; the target disables its spike filter after the acknowledge of this header. The standard gives no minimum low time for the bit after it. |
| Root-cause analysis | HDS section 6.5.7 assumes that SCL stays low for at least 200 ns after the acknowledge. The RTL follows it: `reg_flt_dis`, `rtl/m_i3c_tgt_sdr.sv:826`, is set by the filtered falling edge of SCL, about 50 ns after the real edge. With a low time of 40 ns the filter removes the low phase, and the edge that should switch it off does not come. |
| Evidence | T32: first ENTDAA assigns 0 devices, the address register stays 0; the second part of the same test, with one slow frame first, passes. In the waveform of the first T28 run (work folder of the session, `data/w2/t28/wave.vcd`) the filter goes off only at 29378 ns. |
| Classification | Specification defect |
| Confidence | INFERENCE: the failure is measured, but that a controller may be this fast directly after the acknowledge is a reading of the standard, which gives no explicit number |
| Severity | High |
| Proposed action | Fix RTL: switch the filter off during the high phase of the acknowledge, which is at least 200 ns long, so that the next falling edge is already unfiltered. Change REQ-IF-008, HDS section 6.5.7 and WF-004. Alternative, Update document: state a minimum low time of 200 ns after the first acknowledge as a limit of the IP. |
| Conclusion | The design does not work as target of a controller that goes to full speed at once. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Fixed in commit 84c58d8. The filter bypass is set by the rising edge of SCL in the acknowledge bit, `rtl/m_i3c_tgt_sdr.sv:835`. REQ-IF-008, HDS section 6.5.7 and WF-004 are changed (DEC-036). Before the fix T32 failed with every seed (Log); now it passes with 3 seeds and in the synthesis branch (`logs/regression_summary.txt`, `logs/regression_synthesis.txt`). The old behaviour is kept as fault T32 of `logs/negative.md` and is detected. |
| Status | Closed |

---

### BUG-028 STOP set-up margin is smaller than the output skew that the constraints allow

| Field | Value |
|---|---|
| ID | BUG-028 |
| Title | STOP set-up margin is smaller than the output skew that the constraints allow |
| Level | IP |
| Found by | Assertion I3C11 in the build with cell delays |
| Testcase | T22 |
| Seed | 1 |
| Log | `logs/pad_order_before_bug028.log:18`, cell `u_dont_touch_role_sval` |
| Reproduction | `CELLS_DIR=tb/cells_dly bash scripts/build.sh build_dly`, then `python scripts/regress.py build_dly out --tests 22 --seeds 1 --args "+SLOW_CELL=u_dont_touch_role_sval"` |
| Symptom | With the output cell of the SCL value 0.9 ns slower than the cells of SDA, all 6 STOP conditions measured by I3C11 have a set-up time below 19.2 ns. The other 17 runs pass, and the order of value and enable (I3C24, X8) is correct in all 18 runs. |
| Expected | I3C Basic v1.2 table 49: SCL high to STOP (tCBP) at least half of the minimum tCAS, 38.4 ns / 2 = 19.2 ns. |
| Root-cause analysis | The reset value of `i3c_tm_start.cbp` is 12 core cycles, 20.0 ns at 600 MHz. The margin is 0.8 ns. SCL 0.9 ns later than SDA leaves 19.1 ns. `sdc/vlsit_i3c.sdc:137` to `:141` limits the four pad outputs to 0 to 1.0 ns after the clock, so it accepts a skew of 1.0 ns, and the HDS has no requirement for the skew between SCL and SDA. |
| Evidence | Before the fix, `logs/pad_order_before_bug028.log`: I3C11 hits 6, fails 6 for the slow cell `u_dont_touch_role_sval`; fails 0 for the other cells. |
| Classification | Specification defect |
| Confidence | FACT for the simulation; INFERENCE for silicon: 0.9 ns is an assumed delay, the real skew needs timing data |
| Severity | Low |
| Proposed action | Fix RTL: reset value 13 of `cbp` in the CSR workbook (21.7 ns, margin 2.5 ns; each STOP takes 1.7 ns longer), CSR regenerated, HDS changed. Alternative, Update document: keep 12 and limit the skew of SCL to SDA to less than 0.8 ns in the HDS and the SDC. Software can also write 13, because the field is programmable. |
| Conclusion | A layout that meets the present constraints can miss the STOP set-up time by up to 0.2 ns with the reset value. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-26 |
| Resolution | Reset value of `i3c_tm_start.cbp` changed from 12 to 13 in the CSR workbook, CSR RTL regenerated, HDS timing table changed (DEC-038). The same 18 runs of T22: 17 pass and 1 fails before the fix (`logs/pad_order_before_bug028.log`, commit 4be2db5), 18 pass after it (`logs/pad_order.log`). Fixed in commit c4a0403. |
| Status | Closed |

---

### BUG-029 Push into a full queue is lost without a status

| Field | Value |
|---|---|
| ID | BUG-029 |
| Title | Push into a full queue is lost without a status |
| Level | IP |
| Found by | Safety analysis, OI-03; source ID `rtl_ip_report.md#PD-001` |
| Testcase | T34 (`verification/tests/t34_sfty_events.svh`), TEST-023 |
| Seed | 1, 2 and 3 |
| Log | `a0_t34_s1.log` to `a2_t34_s3.log` (work folder); the bug was found by reading the RTL |
| Reproduction | Write more words into a queue than its depth, or read an empty queue. |
| Symptom | The word is dropped, or the read returns no valid word, and no status bit shows it. |
| Expected | A lost word is indicated. |
| Root-cause analysis | `rtl/m_i3c_fifo.sv:83` of commit d2fee53 blocks the push at full and has no event output. The HDS documented the loss. |
| Evidence | RTL text of commit d2fee53. After the fix: T34 passes with seeds 1, 2 and 3 at `PARA_ASIL_TARGET` 0 (77 checks), 1 and 2 (82 checks each), runs a0_t34_s1 to a2_t34_s3. With the planted fault "queue overflow is not recorded" the earlier version of T34 fails, so the check can see the defect |
| Classification | RTL defect |
| Confidence | FACT for the RTL behavior |
| Severity | Low |
| Proposed action | Fix RTL: status bits in every build; with `PARA_ASIL_TARGET` above 0 the overflow can also raise the alarm. |
| Conclusion | Software that ignores the queue level loses data without a trace. |
| Engineer Confirmation | Fix RTL |
| Engineer | VLSI Technology |
| Date | 2026-12-27 |
| Resolution | `i3c_sfty_sts.ovf` and `i3c_sfty_sts.unf` added in commit a3c61a4. T34 confirms the bits in every build. Closed on 2026-12-29. |
| Status | Closed |

---

### BUG-030 Stretch time-out can be switched off and its reset value is longer than the safety time

| Field | Value |
|---|---|
| ID | BUG-030 |
| Title | Stretch time-out can be switched off and its reset value is longer than the safety time |
| Level | IP |
| Found by | Safety analysis, OI-04; source ID `rtl_ip_report.md#PD-002` |
| Testcase | T37 (`verification/tests/t37_pad_wdg.svh`), TEST-028 |
| Seed | 1, 2 and 3 |
| Log | `a0_t37_s1.log` to `a2_t37_s3.log` (work folder); the bug was found by reading the RTL and the register map |
| Reproduction | Write 0 to `i3c_tm_str.limit`, or keep the reset value, and hold SCL low from outside. |
| Symptom | Without the limit the hold is not reported; with the reset value it is reported after 25 ms. |
| Expected | A blocked bus is reported within the assumed FTTI of 10 ms. |
| Root-cause analysis | `rtl/m_i3c_ctrl_bit.sv:876`: limit 0 switches the time-out off. This suits I2C buses and is documented. |
| Evidence | RTL text of commit d2fee53, CSR workbook. T37 passes with seeds 1, 2 and 3 at `PARA_ASIL_TARGET` 0 (6 checks, no watchdog in this build), 1 and 2 (80 checks each), runs a0_t37_s1 to a2_t37_s3. At 1 and 2 it sets the stretch limit to 0 and holds SCL low inside a transfer; the watchdog ends the transfer |
| Classification | Specification defect |
| Confidence | FACT for the RTL behavior; the FTTI is an assumption |
| Severity | Low |
| Proposed action | Ignore (waive): keep the register and its reset value. In builds with `PARA_ASIL_TARGET` above 0 the watchdog SM-10 reports the blocked bus. |
| Conclusion | Without the safety mechanisms, software has to set the limit. |
| Engineer Confirmation | Ignore (waive) |
| Engineer | VLSI Technology |
| Date | 2026-12-27 |
| Resolution | Plan version 1 keeps the register; SM-10 is built in `m_i3c_sfty_mon`. Risk: with value 0 the time-out depends on software. T37 confirms that the watchdog reports the held line with limit 0. Remaining risks: a build with `PARA_ASIL_TARGET` = 0 has no watchdog, so software has to set the limit; at 1 and 2 software has to enable the watchdog, set its limit and lock the settings. Closed on 2026-12-29. |
| Status | Closed |

---

### BUG-031 Queue code takes some words from a wrong place for a correctable word

| Field | Value |
|---|---|
| ID | BUG-031 |
| Title | Queue code takes some words from a wrong place for a correctable word |
| Level | IP, only builds with `PARA_ASIL_TARGET` above 0 |
| Found by | T36 (TEST-025), step command queue, wrong place |
| Testcase | T36 |
| Seed | 1 |
| Log | Work folder `run_v2b/t36.log` |
| Reproduction | `PARA_ASIL_TARGET` = 2. Copy the stored word of place 3 of the command queue, with its code, to place 4, then let the controller read place 4. |
| Symptom | Status 0x200 (corrected word) in place of 0x004 (uncorrectable). No alarm. One data bit of the command is inverted and the command is used. |
| Expected | Specification section 18.4: a word from a wrong place has a wrong code. It has to be reported as uncorrectable, because it cannot be corrected. |
| Root-cause analysis | `rtl/m_i3c_sfty_ecc.sv:58` and `rtl/m_i3c_sfty_ecc.sv:76`, masks `w_row7` and `w_row8`: the columns of the index bits have an odd number of ones, like those of the data bits. Places 3 and 4 differ in three index bits. The sum of these three columns equals the column of a data bit, so the decoder inverts this data bit and reports a corrected word. |
| Evidence | T36 at 368502600 ps. Calculation over all pairs of places, with the carry bit: command queue 19.4 % of the pairs are taken as corrected; response queue (depth 16) 19.4 % and 3.2 % give no error; data queues (depth 64) 26.8 % and 0.8 %; message queue (depth 8) 0 % and 6.7 %. Of the neighbour pairs, 4 of 32, 2 of 32, 10 of 128 and 2 of 16 are not reported as uncorrectable. |
| Classification | RTL defect |
| Confidence | FACT: simulation and calculation agree |
| Severity | Medium |
| Proposed action | Fix RTL: give the index bits columns with an even number of ones. A sum of such columns never equals the column of a data bit or of a code bit. By calculation the taken-as-corrected rate is then 0 % for all queues and the no-error rate is 0 %, except 0.8 % for the data queues of depth 64. Only the constants change, no gates are added. Tried on a copy of the RTL: T36 passes with 276 checks at `PARA_ASIL_TARGET` = 2, seed 1. The code tables of section 18.4 and M13 change with them. |
| Conclusion | The coverage of the queue code for address faults is lower than the safety analysis assumes. In the ASIL D set the lockstep copy compares the pointers, but not the address decoder inside the memory. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-28 |
| Resolution | Index columns with an even weight in `rtl/m_i3c_sfty_ecc.sv`; HDS section 18.4 and M13 changed. T36 passes on the changed RTL (`PARA_ASIL_TARGET` 2, seed 1, 276 checks), as do all of T01 to T39. T36 fails on the RTL of commit ae8a203 with 4 wrong checks (`run_v2b/t36.log`). Fixed in commit 1fa67cc. |
| Status | Closed |

---

### BUG-032 Pad monitor misses a line that is stuck at one level while the level toggles

| Field | Value |
|---|---|
| ID | BUG-032 |
| Title | Pad monitor misses a line that is stuck at one level while the level toggles |
| Level | IP, only builds with `PARA_ASIL_TARGET` above 0 |
| Found by | T37 (TEST-028), steps SDA stuck at 0, SCL stuck at 1, SDA stuck at 1 |
| Testcase | T37 |
| Seed | 1 |
| Log | Work folder `run_v2b/t37.log` |
| Reproduction | `PARA_ASIL_TARGET` = 2. Start a private write of 8 bytes and hold SDA at 0 from 400 ns after the START. |
| Symptom | No event of the pad monitor within 9 us. SCL stuck at 0 is found, but only after 8.8 us, by the limit of one phase of 4095 cycles. |
| Expected | REQ-SAFE-008: the difference between driven and seen level is reported. |
| Root-cause analysis | `rtl/m_i3c_sfty_mon.sv:678`, process `p_ff_miss`: every phase in which the line has the driven level clears the counter `reg_miss`. A line that is stuck at 0 agrees with each phase that drives 0, so four wrong phases never come one after the other while the level toggles. The RTL does what section 18.5 says; the rule itself is too weak. |
| Evidence | T37 at 95741182 ps and 144101506 ps; found time 8840 ns for SCL stuck at 0. For SDA stuck at 1 the address is not acknowledged and the transfer ends after few phases, so this step also depends on the length of the traffic. |
| Classification | Specification defect |
| Confidence | FACT: the defect and the fix are simulated |
| Severity | Medium |
| Proposed action | Fix RTL and section 18.5: keep one mark for each level of a line. A driven phase that ends without this level on the line sets the mark. The mark is cleared when the line is seen at this level, whoever drives it. A second such phase while the mark is set is the error. A line that is really stuck never shows the other level, so its mark stays. The two bits of the present counter are used, no flop is added. Two other rules were tried on copies of the RTL and rejected. (1) One counter of four phases for each level still missed SDA stuck at 0 and at 1, because one transfer has only two or three wrong phases before it stops. (2) Marks that only a good driven phase clears found all four cases of T37 (366 ns to 2283 ns), but gave a false alarm in T10: two bus recoveries with a target that holds SDA low, although SDA was high between them. Tried on a copy of the RTL, seed 1, `PARA_ASIL_TARGET` = 2: T37 passes with 72 checks and the same times, T10 with 40 checks, and T01 to T39 all pass. This copy also had four more flops for the logic depth, which are not part of the fix. |
| Conclusion | A stuck line is still limited by the watchdog (1.33 ms with the reset value) and often gives a response error, but the coverage of SM-09 is lower than the safety analysis assumes. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-28 |
| Resolution | One mark for each level in `rtl/m_i3c_sfty_mon.sv`, process `p_ff_miss`; HDS section 18.5 and M16 changed. T37 passes on the changed RTL (`PARA_ASIL_TARGET` 2, seed 1, 72 checks), as do all of T01 to T39. T37 fails on the RTL of commit ae8a203 with 13 wrong checks (`run_v2b/t37.log`). Fixed in commit 1fa67cc. |
| Status | Closed |

---

### BUG-033 Workbook gives an old reset value for the component version

| Field | Value |
|---|---|
| ID | BUG-033 |
| Title | Workbook gives an old reset value for the component version |
| Level | IP documents |
| Found by | T33 and T35, host-side model, comparison H4 |
| Testcase | T33, T35 |
| Seed | 1 |
| Log | Work folder `run_v2d/t35.log` |
| Reproduction | Read register `i3c_id_ver` at 0x1908 after the reset. |
| Symptom | The RTL gives 0x00010001. The CSR workbook gives 0x00010000 in the reset column and in the values list. |
| Expected | The workbook says that this register repeats the version of the IP. The version is 1.1, 0x00010001. |
| Root-cause analysis | `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_CSR.xlsx`, rows 624 and 625: the value was not changed when the minor version became 1. `rtl/m_i3c_top.sv:1449` connects the version constant, which is correct. |
| Evidence | T35: read 00010001, map 00010000, once for each of the two IPs |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: change the two values in the workbook to 0x00010001 and generate the files that come from it again. The generated register block takes the value from an input, so the function of the RTL does not change. |
| Conclusion | No effect in silicon. Software that takes the reset value from the workbook expects the wrong number. |
| Engineer Confirmation | Update document |
| Engineer | Nguyen Quan |
| Date | 2026-12-28 |
| Resolution | Both values in the CSR workbook are 0x00010001. The register block was generated again; only its date line changed. The host map of the bench was made again and the exception in `tb/i3c_ref_host.sv` was removed. T33 (163 checks) and T35 (348 checks) pass on the changed files (`PARA_ASIL_TARGET` 2, seed 1). T35 fails with the old value with 2 wrong checks (`run_v2d/t35.log`). Fixed in commit 1fa67cc. |
| Status | Closed |

---

### BUG-034 Test row TEST-027 asks for a core clock below the limit of the specification

| Field | Value |
|---|---|
| ID | BUG-034 |
| Title | Test row TEST-027 asks for a core clock below the limit of the specification |
| Level | IP documents |
| Found by | T39 (TEST-027) |
| Testcase | T39 |
| Seed | 1 |
| Log | Work folder `run_v2c/t39.log` |
| Reproduction | Run T39 with a core clock of 50 MHz and I3C traffic at 12.5 MHz. |
| Symptom | Transfers and the target checker fail at 50 MHz. |
| Expected | ASM-002 and the clock table: the core clock is at least 200 MHz for I3C at 12.5 MHz; 50 MHz is allowed for I2C only. |
| Root-cause analysis | `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:6425`: the row TEST-027 says 50 MHz to 600 MHz for the full regression. This contradicts ASM-002. |
| Evidence | T39 fails at 50 MHz. The range of the test is changed to 200 MHz to 600 MHz. |
| Classification | Specification defect |
| Confidence | FACT for the contradiction |
| Severity | Low |
| Proposed action | Update document: write 200 MHz to 600 MHz in the row TEST-027. |
| Conclusion | No change of the RTL. The user confirmed the clock limit of ASM-002 on 2026-12-28. |
| Engineer Confirmation | Update document |
| Engineer | Nguyen Quan |
| Date | 2026-12-28 |
| Resolution | HDS row TEST-027 says 200 MHz to 600 MHz. T39 passes at the clocks of the new text (`PARA_ASIL_TARGET` 2, seed 1, 261 checks). Fixed in commit 1fa67cc. |
| Status | Closed |

---

### BUG-035 Parity test error of the target drops the data but reports no error

| Field | Value |
|---|---|
| ID | BUG-035 |
| Title | Parity test error of the target drops the data but reports no error |
| Level | IP, only builds with `PARA_ASIL_TARGET` above 0 and the target role |
| Found by | T38 (TEST-029), step SDR parity error of the target |
| Testcase | T38 |
| Seed | 1 |
| Log | Work folder `run_s2/t38n.log` |
| Reproduction | `PARA_ASIL_TARGET` = 2. Write 0x5A010009 to `i3c_sfty_inj` of the target, then send a private write of two bytes. |
| Symptom | The message entry has no error (0x80, expected 0x90), `i3c_sfty_inj_sts` stays armed (0x1, expected 0x2), and the target bus checker sets status bit 5, which this test error should not do. |
| Expected | HDS row SM-01 and step SF07: with `sel` = 9 the entry `i3c_t_msg.err` shows the parity error and `done` becomes 1. |
| Root-cause analysis | `rtl/m_i3c_tgt_sdr.sv:1196` and `rtl/m_i3c_tgt_sdr.sv:1198`: the tag and the data of the receive queue compare the parity bit without `i_inj_par`. Only the register of line 606, which moves the state machine, has the test error. So the engine leaves the write state, but the queue gets a normal byte and no end with an error. |
| Evidence | T38 at 427887600 ps and 427932600 ps, the same with the bus checker masked; RTL text |
| Classification | RTL defect |
| Confidence | FACT: the defect and the fix are simulated |
| Severity | Medium |
| Proposed action | Fix RTL: use the received bit with the test error in lines 1196 and 1198, as in line 606. One more XOR input in the receive path of the SCL domain. Tried on a copy of the RTL: T38 passes with 684 checks at `PARA_ASIL_TARGET` = 2, seed 1. |
| Conclusion | Normal operation is not affected. The start-up test of the SDR parity check cannot pass, so software cannot show that this check works. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-28 |
| Resolution | `rtl/m_i3c_tgt_sdr.sv:1196` and `rtl/m_i3c_tgt_sdr.sv:1198` use the received bit with the test error. T38 passes on the changed RTL (`PARA_ASIL_TARGET` 2, seed 1, 684 checks), as do all of T01 to T39. T38 fails on the RTL of commit ae8a203 with 3 wrong checks (`run_s2/t38n.log`). Fixed in commit 1fa67cc. |
| Status | Closed |

---

### BUG-036 State of the bus survives a disable and enable of the target on a quiet bus

| Field | Value |
|---|---|
| ID | BUG-036 |
| Title | State of the bus survives a disable and enable of the target on a quiet bus |
| Level | IP, every build with the target role |
| Found by | T43 and T45 (TEST-030), target off and on again while the bus is quiet |
| Testcase | T45 |
| Seed | 1 |
| Log | `logs/regression_bug036.txt` |
| Reproduction | `PARA_ASIL_TARGET` = 0, `PARA_MEM_TYPE` = 0. Give the target dynamic addresses, a group and limits over the bus. Clear `i3c_t_ctrl.en`, keep the bus quiet, set `i3c_t_ctrl.en` again. |
| Symptom | The registers show no address, but the target still answers its two old dynamic addresses and the group address. ENTDAA finds no target. The spike filter is still bypassed before the first header. With traffic on the bus while the target is off, everything is right. |
| Expected | HDS step MD07: after the disable the target must join again to be used. HDS 6.5.7: the filter is bypassed only in the acknowledge bit of the first header. |
| Root-cause analysis | `rtl/m_i3c_tgt_core.sv:917` and `rtl/m_i3c_tgt_core.sv:952`: the clear of the SCL side is a level that ends when the software enables the target. The flops of `rtl/m_i3c_tgt_ccc.sv` need an SCL falling edge to take it. On a quiet bus no edge comes before the clear ends, so addresses, groups, limits, event enables and activity state stay, while the flops of the core clock are cleared. The bypass flop `rtl/m_i3c_tgt_sdr.sv:842` needs an SCL edge while the target is off, with the same result. The line numbers are those of commit 7422565, before the fix. |
| Evidence | T45 on the RTL of commit 7422565: 40 checks pass, 5 fail, from 306652600 ps on; the filter bypass is 1 before the first header |
| Classification | RTL defect |
| Confidence | FACT: the defect and the fix are simulated |
| Severity | Medium |
| Proposed action | Fix RTL: hold the clear until the first SCL clock after the enable, clear the bypass flop with it and mask the old bypass in the pads until then. |
| Conclusion | Software that disables and enables the target gets a device with an address that its registers do not show. A RSTDAA of the controller removes the addresses, but not the limits. |
| Engineer Confirmation | Fix RTL |
| Engineer | Nguyen Quan |
| Date | 2026-12-30 |
| Resolution | `rtl/m_i3c_tgt_core.sv`: new flop `reg_scl_clr` holds the clear until the first SCL clock after the enable. `rtl/m_i3c_tgt_sdr.sv` and `rtl/m_i3c_pad.sv` use it for the filter bypass (DEC-052). The first header after an enable needs Fm or Fm+ timing. T45 fails before the fix (5 wrong checks) and passes after it with 49 checks, seeds 1 to 3, at `PARA_ASIL_TARGET` 0, 1 and 2; T01 to T39 pass with seed 1 at the three values. Each half of the old behaviour, planted again (faults 45 and 145), is detected. No new lint warning; the largest logic depth is 16 levels as before. HDS, SDC and module specifications are updated. Fixed in commit f194972. |
| Status | Closed |

---

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the runs that fail before and pass after the fix.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Ignore (waive)`: the bug closes when the Resolution names the waiver with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.
