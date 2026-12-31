# Coverage report

Written by `scripts/covreport.py` from the logs. This is the only coverage report of the IP; `dv_spec.md` section 11 quotes it.

| Field | Value |
|---|---|
| Design and revision | RTL of commit 5180a00, default parameters with `PARA_ASIL_TARGET` = 2 and `PARA_MEM_TYPE` = 0 |
| Campaign and scope | T01 to T39, seed 1, metastability branch, Verilator, 2026-12-29 and 2026-12-30; all 39 tests pass. The two IPs of the bench are merged |
| Decision | Target 98 % for line, toggle and functional coverage, set by Nguyen Quan (engineer) on 2026-12-28. On the same day the engineer approved the list of exclusions in advance, limited to points that are shown to be unreachable. The list was written on 2026-12-30; `coverage_exclusions.csv` holds each entry. No closure is approved |

## Calculation method

- A line point is one statement block of the RTL, a toggle point is one direction of one bit. A point counts as hit when one test or more reaches it in one of the two instances.
- Before exclusions: hit / total. After exclusions: an excluded point leaves the total, and it also leaves the hit count when it was counted there.
- `scripts/coverage.py` runs the tests and sums the points; the build needs `--coverage-line --coverage-toggle`.
- Functional points and assertions come from the regression with the values of seed 1 (`scripts/regress.py`). They are not mixed with code coverage. A percentage for each instance is not measured.

## Coverage before and after exclusions

| Metric | Scope | Raw hit / raw total | Raw % | Excluded hit / total | Adjusted hit / adjusted total | Adjusted % | Target and status | Evidence |
|---|---|---:|---:|---:|---:|---:|---|---|
| Line | two instances merged | 4134/4617 | 89.5 | 0/402 | 4134/4215 | 98.1 | 98 % (user, 2026-12-28): reached | logs/code_coverage.txt |
| Toggle | two instances merged | 76655/130970 | 58.5 | 807/22468 | 75848/108502 | 69.9 | 98 % (user, 2026-12-28): not reached | logs/code_coverage.txt |
| Functional points | regression, seed 1 | 78/78 | 100.0 | 0/0 | 78/78 | 100.0 | 98 % (user, 2026-12-28): reached | logs/regression_summary.txt |
| Assertions exercised | regression, seed 1 | 99/99 | 100.0 | 0/0 | 99/99 | 100.0 | 100, reached | logs/regression_summary.txt |

Coverage of each module:

| Module | Line raw | Line adjusted | Toggle raw | Toggle adjusted | Toggle points open |
|---|---:|---:|---:|---:|---:|
| m_i3c_ctrl_bit | 96.2 | 97.0 | 93.9 | 93.9 | 85 |
| m_i3c_ctrl_cmd | 94.4 | 95.6 | 77.2 | 79.9 | 702 |
| m_i3c_ctrl_hdr | 94.0 | 94.8 | 86.8 | 87.7 | 172 |
| m_i3c_fifo | 96.5 | 96.5 | 73.4 | 81.5 | 2638 |
| m_i3c_host | 100.0 | 100.0 | 59.1 | 61.6 | 5218 |
| m_i3c_mem | 100.0 | 100.0 | 83.2 | 84.0 | 470 |
| m_i3c_pad | 100.0 | 100.0 | 94.5 | 94.5 | 14 |
| m_i3c_sfty_dcls | 100.0 | 100.0 | 57.2 | 66.4 | 3908 |
| m_i3c_sfty_ecc | - | - | 40.7 | 47.9 | 2280 |
| m_i3c_sfty_mon | 100.0 | 100.0 | 90.9 | 91.6 | 165 |
| m_i3c_sfty_tgt | 98.0 | 98.0 | 62.2 | 75.1 | 831 |
| m_i3c_tgt_ccc | 83.3 | 86.6 | 43.1 | 61.5 | 823 |
| m_i3c_tgt_cdc | 100.0 | 100.0 | 84.0 | 84.0 | 81 |
| m_i3c_tgt_core | 95.7 | 97.8 | 50.0 | 62.8 | 1606 |
| m_i3c_tgt_hdr | 99.3 | 99.3 | 89.7 | 91.1 | 116 |
| m_i3c_tgt_sdr | 95.6 | 96.3 | 63.9 | 86.9 | 145 |
| m_i3c_top | - | - | 58.8 | 65.2 | 3258 |
| m_vlsit_csr_i3c | 82.0 | 100.0 | 49.1 | 67.4 | 10142 |
| m_vlsit_csr_sync | - | - | 100.0 | 100.0 | 0 |

## Exclusions

`coverage_exclusions.csv` has one row for each signal or line: ID, instance (`dut.x` is instance x in both devices, `dut*` is every copy of the module in both devices), bits, number of points, points that were counted as hit, result and proof. The exclusions hold for the default parameters with `PARA_ASIL_TARGET` = 2 only.

| Class | Metric | IDs | Rows | Points | Of them counted as hit | Content | Reason | Proof | Approver, date and decision |
|---|---|---|---:|---:|---:|---|---|---|---|
| CONST | line | EX-0969 to EX-0972 | 4 | 4 | 0 | Branch for virtual target 2 or 3 | The default build has two target addresses, so the address hits and requests of number 2 and 3 are always 0 | The select bit of the branch is tied to 0 by the same synthesis run | Nguyen Quan, engineer, 2026-12-28: approved in advance for points shown to be unreachable |
| CONST | toggle | EX-0001 to EX-0968 | 968 | 22468 | 807 | Bit with a fixed value | The value follows from constants, parameters and reset values of the default build: upper bits of counters and levels, reserved register fields, identity fields that are not used, unused parts of shared structures | Synthesis of the whole IP with yosys: the net is tied to 0 or 1 in every instance. No excluded bit was seen to change in the 39 tests, except the step from the unknown start value to a constant 1 | Nguyen Quan, engineer, 2026-12-28: approved in advance for points shown to be unreachable |
| FORMAL | line | EX-0973 to EX-0986 | 14 | 14 | 0 | Branch that never runs | Default branch for a code that the state register cannot hold, or a combination of conditions that exclude each other | An assert in the branch, proven with `pdr` of ABC for the module with free inputs; in each module an assert in a branch that the tests reach was refuted, as it must be | Nguyen Quan, engineer, 2026-12-28: approved in advance for points shown to be unreachable |
| PARAM | line | EX-0987 to EX-1370 | 384 | 384 | 0 | Condition of the generated register block with parameters only | One side never runs in one build | The condition is calculated from the parameters; the other side of each of these conditions was hit | Nguyen Quan, engineer, 2026-12-28: approved in advance for points shown to be unreachable |

Not excluded, although no test reaches them: bits that are constant only because the bench ties an input, lines that the tool does not count (group FUNC), and every point for which a tool gave no result.

## Open points

`coverage_uncovered.csv` lists every source line and signal with an uncovered point; its last columns give the number of excluded points and the group.

| Point ID(s) and scope | Metric | Requirement or clause | Disposition and reason | Planned test or alternative coverage | Owner |
|---|---|---|---|---|---|
| FUNC: 16 points on 16 lines, for example m_i3c_sfty_tgt:469, m_i3c_sfty_tgt:470, m_i3c_sfty_tgt:471 | line | REQ-FUNC-004, REQ-FUNC-008 | Lines inside the functions `f_pick` and `f_first`. The tool counts no hit there, but the tests check the results: GETPID returns six correct bytes (T02, T33), address 1 is found (T08, T28, T33), and the checker m_i3c_sfty_tgt with its own `f_first` reports no error (T39). open: limit of the tool, not unreachable, so not excluded | Present tests; faults T08 and T33b of logs/negative.md | project |
| CCC: 11 points on 11 lines, for example m_i3c_tgt_ccc:1049, m_i3c_tgt_ccc:1050, m_i3c_tgt_ccc:1051 | line | REQ-FUNC-004 | Direct forms of RSTDAA, RSTGRPA, RSTACT and ENDXFER, GETCAPS with a defining byte, reset time answers. open: no test sends them | New test with the model rc | project |
| DISB: 2 points on 2 lines, for example m_i3c_ctrl_cmd:1245, m_i3c_ctrl_cmd:1703 | line | REQ-FUNC-002 | Program that sends DISEC after a refused request, second code. open: not reached | Extend T03 or T26 | project |
| ABORT: 2 points on 2 lines, for example m_i3c_ctrl_cmd:2085, m_i3c_ctrl_hdr:1141 | line | REQ-FUNC-011 | Error code 0x8 chosen while a transfer or an HDR frame is open. open: the abort of T10 takes another path | Abort inside HDR-DDR and HDR-BT | project |
| HDR-R: 7 points on 7 lines, for example m_i3c_ctrl_hdr:576, m_i3c_ctrl_hdr:642, m_i3c_ctrl_hdr:729 | line | REQ-FUNC-006, REQ-FUNC-007 | HDR restart pattern between two HDR commands. open: no test joins two HDR commands | New test with a chain of HDR commands | project |
| DEF: 8 points on 8 lines, for example m_i3c_ctrl_bit:1001, m_i3c_ctrl_bit:1008, m_i3c_ctrl_bit:1022 | line | REQ-FUNC-005, REQ-FUNC-011 | Default branch of a selection. Some belong to unused codes of a state, others to real conditions such as a STOP during a role handoff. open: a module with free inputs can reach them, or the proof gave no result in 400 s | Disable of the bus in each role state, and commands with codes that are not defined | project |
| SEQ: 35 points on 26 lines, for example m_i3c_ctrl_bit:1035, m_i3c_ctrl_bit:751, m_i3c_ctrl_cmd:1172 | line | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-011 | Other branches: rare next states, error priorities and one buffer case. open: not reached | Extend T10, T18 and T14; the inventory names each line | project |
| TOGGLE: 32654 points; most in m_i3c_sfty_ecc.w_col 1067, m_i3c_host.o_sts_dct_pl 944, m_vlsit_csr_i3c.i_i3c_dct_pl_pid 944, m_i3c_fifo.reg_word1 510, m_i3c_host.o_sts_dct_dcr 484, m_vlsit_csr_i3c.i_i3c_dct_ch_dcr 484, m_i3c_host.o_sts_dct_bcr 482, m_i3c_host.o_sts_dct_da 482 | toggle | - | Bits that can change, but no test changes them in both directions: tables DAT and DCT, identities, addresses, queue words. open: not reached, or not decided by the proof | Random values in the tables, identity registers and queue words | project |

## Related files

| File or path | Purpose |
|---|---|
| `dv_spec.md` | Environment, results and gaps |
| `logs/code_coverage.txt`, `logs/coverage_run.txt` | Line and toggle numbers of each module; revision and scope of the run |
| `coverage_uncovered.csv` | Inventory of the uncovered points |
| `coverage_exclusions.csv`, `scripts/cov_exclude.py`, `logs/coverage_proof.txt` | Excluded points, the script that proves them, and the result of each formal proof |
| `vplan.csv`, `scripts/regress.py` | Functional points and their requirements |
| `logs/regression_summary.txt` | Hit counts of the functional points and assertions |
