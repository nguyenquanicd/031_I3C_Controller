# I3C Controller - Bug Report

| Item | Value |
|---|---|
| Document | `verification/bug_report.md` |
| IP | I3C controller and target, `m_i3c_top`, first RTL (not committed at the time of writing) |
| Version | 0.1 |
| Date | 2026-12-24 |
| Status | Analysis for engineering decision. No row is decided until an engineer fills the Engineer Confirmation column. |
| Author | AI agent, Claude Opus 5.6 |
| Companion documents | `verification/dv_spec.md`, `verification/logs/` |

**How to read this report.** This is the only list of defects of the IP. It covers the first RTL version, which had no earlier delivery. The defects with status "Fixed - awaiting regression" were found and corrected by the author while the RTL was being written, before any engineer decision; the correction still needs the confirmation of an engineer. The last four rows of a table are filled only by the engineer.

Errors of the tests themselves (for example a missing register setting) were corrected in the tests and are not listed.

---

## 1. Index

| Bug ID | Title | Severity | Classification | Proposed action | Engineer Confirmation | Status |
|---|---|---|---|---|---|---|
| BUG-001 | Identity bytes of ENTDAA stored in the wrong bit order | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-002 | Controller and target drive SDA together in the acknowledge bit | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-003 | Short HDR-DDR read reported as error 0x7 without request | Medium | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-004 | Register i3c_t_cmd reads 0 after i3c_t_msg | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-005 | Target reset pattern not detected | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-006 | New controller never takes the role | Critical | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-007 | Old controller has no address after a handoff | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-008 | Status still shows an HDR mode after the exit pattern | Low | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-009 | SDA value changes with the falling output enable | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-010 | SDA value changes with the rising enable at the start of an HDR-BT read | Medium | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-011 | Active controller without bus_en: role lost, or toggling every clock | Critical | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-012 | Spike filter returns after a handoff | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-013 | SCL domain paths deeper than 15 gates | High | RTL defect | Fix RTL | Pending | Fixed - awaiting regression |
| BUG-014 | REQ-IF-004 cannot be met after an end-of-data bit of 1 | Medium | Specification defect | Update document | Pending | Open |
| BUG-015 | Two register fields have no effect | Low | Specification ambiguity | Update document | Pending | Open |
| BUG-016 | Last partial word of a target write reaches the queue only at the end of the message | Low | Specification ambiguity | Update document | Pending | Open |
| BUG-017 | Three specification figures differ from the simulation | Low | Specification defect | Update document | Pending | Open |
| BUG-018 | Last byte of an HDR-DDR write is lost after a framing error | Low | RTL defect | Update document | Pending | Open |

## 2. Summary

| Item | Count |
|---|---|
| Bugs | 18 |
| Critical | 2 |
| High | 8 |
| Medium | 3 |
| Low | 5 |
| Pending confirmation | 18 |
| Engineer confirmed | 0 |
| Closed | 0 |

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
| Root-cause analysis | The command sequencer packed the received bits of the assignment in the wrong order: `rtl/m_i3c_ctrl_cmd.sv:1802`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery; T01 compares the DCT with the PID, BCR and DCR written in the target. |
| Conclusion | Packing error in the controller. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The output enable stayed on after SCL fell: `rtl/m_i3c_ctrl_bit.sv:1051`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: the driver leaves with the falling edge of SCL and the pull-up keeps the level. |
| Conclusion | Late release of SDA. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The result of the HDR engine was used without the option bit: `rtl/m_i3c_ctrl_cmd.sv:1946`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Corrected before delivery; T06 checks both the response and the moved length. |
| Conclusion | Missing condition. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The read of i3c_t_msg removes the entry, and i3c_t_cmd showed the next entry: `rtl/m_i3c_host.sv:727`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: the command bytes of the entry read last are held. The user confirmed this rule on 2026-12-24 (DEC-021). |
| Conclusion | The register pair did not fit the documented sequence; DEC-021 now defines it. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The detector cleared its state at that SCL pulse: `rtl/m_i3c_tgt_sdr.sv:416`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery; T11 also checks 13 edges and the HDR exit pattern. |
| Conclusion | Detector too strict. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The request to take the role came after the STOP that the role state machine waits for: `rtl/m_i3c_tgt_core.sv:1418`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Critical |
| Proposed action | Fix RTL: Corrected before delivery: the request comes with the acknowledged GETACCCR. |
| Conclusion | Order of two events between two modules. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The address preset depended on a pulse that arrived after the target was enabled: `rtl/m_i3c_tgt_core.sv:972`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: the preset follows the end of the active role. |
| Conclusion | Lost pulse. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The status followed a register of the SCL domain, and SCL stops after the pattern: `rtl/m_i3c_tgt_core.sv:1228`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Fix RTL: Corrected before delivery. |
| Conclusion | Status lag without a clock. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The edge that cleared the enable also loaded the next value: `rtl/m_i3c_tgt_sdr.sv:943`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery; I3C22 checks it in every test. |
| Conclusion | Possible glitch at the pad. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The first value was loaded at the edge that set the enable, in the HDR target engine: `rtl/m_i3c_tgt_hdr.sv:779`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Medium |
| Proposed action | Fix RTL: Corrected before delivery: the 1 is loaded one edge earlier. |
| Conclusion | Load one edge too late. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The role enable had no memory of a taken role: `rtl/m_i3c_ctrl_bit.sv:897`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Critical |
| Proposed action | Fix RTL: Corrected before delivery: a role taken by handoff stays without bus_en until software sets bus_en once. The user confirmed this rule on 2026-12-24 (DEC-019). |
| Conclusion | The HDS did not define the case; DEC-019 now defines it. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | The bypass followed the role multiplexer: `rtl/m_i3c_pad.sv:337`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: a device that was the controller of an I3C bus keeps the bypass. The user confirmed this rule on 2026-12-24 (DEC-020). |
| Conclusion | Role change moved a static pad control; DEC-020 now defines the rule. Keep the fix. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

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
| Root-cause analysis | Next-state and output logic of the target engines, mainly `rtl/m_i3c_tgt_hdr.sv:362`; the core path started at the register address and is cut at `rtl/m_i3c_host.sv:415`. |
| Evidence | The named test passes with the present RTL; see `logs/regression_summary.txt` |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | High |
| Proposed action | Fix RTL: Corrected before delivery: registered decode in the target engines, early increments and late selects in the controller, the queues and the host logic. The bus timing did not change. |
| Conclusion | Depth limit not met by the first version. After the correction one mapping recipe brings every path of the complete top to 15 gates or fewer at the default parameters; at the largest parameters 20 register inputs stay at 16 gates (HDS section 13.2, DEP-004). |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Fixed - awaiting regression |

### BUG-014 REQ-IF-004 cannot be met after an end-of-data bit of 1

| Field | Value |
|---|---|
| ID | BUG-014 |
| Title | REQ-IF-004 cannot be met after an end-of-data bit of 1 |
| Level | review |
| Found by | Analysis of the target engine |
| Testcase | T01 |
| Seed | 1 |
| Log | No failing log: found by analysis or by a report |
| Reproduction | `python scripts/regress.py build_ms out --tests 1 --seeds 1` |
| Symptom | After the last read byte no SCL edge is left on which the target could load a value before its next enable. |
| Expected | REQ-IF-004 asks for a stable value before every enable. |
| Root-cause analysis | Requirement `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:154` has no exception for this bit, while section 6.5.4 releases the line at the same edge. |
| Evidence | Analysis of section 6.5.4; I3C21 did not fail in the regression |
| Classification | Specification defect |
| Confidence | INFERENCE |
| Severity | Medium |
| Proposed action | Update document: Update the requirement: name the exception, or accept a delay of the enable. No RTL change is proposed. |
| Conclusion | The requirement and the bit table contradict each other. A decision is needed. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Open |

### BUG-015 Two register fields have no effect

| Field | Value |
|---|---|
| ID | BUG-015 |
| Title | Two register fields have no effect |
| Level | review |
| Found by | Port review of the top |
| Testcase | none |
| Seed | not random |
| Log | No failing log: found by analysis or by a report |
| Reproduction | Read the locations named below |
| Symptom | Fields i2c_dev of i3c_hc_ctrl and ibi_seg of i3c_que_thr can be written but change nothing. |
| Expected | HDS section 11 lists both fields without a behaviour in the module specifications. |
| Root-cause analysis | The outputs of the register block are not used: `rtl/m_i3c_top.sv:1185`. |
| Evidence | Open port connections in the top |
| Classification | Specification ambiguity |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: Define the behaviour, or mark both fields as stored only. |
| Conclusion | Open point of the HDS. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Open |

### BUG-016 Last partial word of a target write reaches the queue only at the end of the message

| Field | Value |
|---|---|
| ID | BUG-016 |
| Title | Last partial word of a target write reaches the queue only at the end of the message |
| Level | review |
| Found by | Review of the T14 result |
| Testcase | T14 |
| Seed | 1 |
| Log | No failing log: found by analysis or by a report |
| Reproduction | `python scripts/regress.py build_ms out --tests 14 --seeds 1` |
| Symptom | Up to three last bytes and the message entry appear with the next repeated START or STOP. |
| Expected | HDS OP-011 says that the last byte needs no later SCL edge. |
| Root-cause analysis | Text of `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3676` does not separate the crossing of a byte from the word of the receive queue. |
| Evidence | `logs/regression_summary.txt` |
| Classification | Specification ambiguity |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: Update OP-011: the byte crosses without another edge; the queue word closes with the message. |
| Conclusion | Wording only; the behaviour is needed to pack four bytes in a word. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Open |

### BUG-017 Three specification figures differ from the simulation

| Field | Value |
|---|---|
| ID | BUG-017 |
| Title | Three specification figures differ from the simulation |
| Level | review |
| Found by | Waveform comparison |
| Testcase | T12, T11, T10 |
| Seed | 1 |
| Log | No failing log: found by analysis or by a report |
| Reproduction | `python scripts/regress.py build_ms out --tests 12,11,10 --seeds 1` |
| Symptom | WF-001: SDA value stays 0 while the enable is 0. WF-016: the exit event also pulses inside the target reset pattern. WF-017: the SDA enable is 1 with value 0 at the end of an SCL high phase. |
| Expected | Figures of HDS section 10.3. |
| Root-cause analysis | Figures `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3691`, `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3706` and `spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md:3707` show a simplified behaviour. No bus rule is broken. |
| Evidence | waveforms_sim/waveform_compare.md |
| Classification | Specification defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: Update the three figures or add a note. |
| Conclusion | Harmless differences of the drawings. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Open |

### BUG-018 Last byte of an HDR-DDR write is lost after a framing error

| Field | Value |
|---|---|
| ID | BUG-018 |
| Title | Last byte of an HDR-DDR write is lost after a framing error |
| Level | review |
| Found by | Review by the author of the HDR target engine |
| Testcase | none |
| Seed | not random |
| Log | No failing log: found by analysis or by a report |
| Reproduction | Read the locations named below |
| Symptom | When an HDR-DDR write ends with a framing error, or early without the agreed checksum, the second byte of the last good word does not reach the receive queue. The message entry reports the error. |
| Expected | HDS module M09: the bytes of every good word are given to the target core. |
| Root-cause analysis | The two bytes of a word leave on two SCL periods, and only one rising edge follows before the exit pattern: `rtl/m_i3c_tgt_hdr.sv:914` drops it. |
| Evidence | Analysis of the crossing; no testcase covers it |
| Classification | RTL defect |
| Confidence | FACT |
| Severity | Low |
| Proposed action | Update document: Give both bytes of a word in one period, which widens the receive crossing, or state in the HDS that the data of a message with an error is not complete. |
| Conclusion | The message is already marked as bad, so software discards it. Decide between the RTL change and a line in the HDS. |
| Engineer Confirmation | Pending |
| Engineer |  |
| Date |  |
| Resolution |  |
| Status | Open |

---

## 4. Closing rules

- `Fix RTL`: the bug closes when the Resolution names the commit and the runs that fail before and pass after the fix.
- `Update document`: the bug closes when the Resolution names the document and its new revision.
- `Ignore (waive)`: the bug closes when the Resolution names the waiver with its reason, risk and the condition that would reopen it.
- `Need more info`: the bug stays open; the Resolution states the question and to whom it was asked.
