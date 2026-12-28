# Coverage report

Written by `scripts/covreport.py` from the logs. This is the only coverage report of the IP; `dv_spec.md` section 11 quotes it.

| Field | Value |
|---|---|
| Design and revision | `m_i3c_top`, default parameters (CFG-FULL), RTL of commit 4be2db5 with reset value 13 of `cbp` (BUG-028) |
| Campaign and scope | Verilator 5.055, synthesis branch off, 33 tests, seed 1, two instances of the IP merged, 2026-12-26. Library cells and the bench are not counted |
| Decision | target 98 % for line, toggle and functional coverage, set by the user on 2026-12-28; the user approved the list of exclusions in advance on the same day, before it was written; only points that are shown to be unreachable go into it. No closure is approved |

## Calculation method

- A line point is one statement block of the RTL, a toggle point is one direction of one bit. A point counts as hit when one test or more reaches it in one of the two instances.
- Before exclusions: hit / total. After exclusions: only approved exclusions reduce the total. None is approved, so both values are equal.
- `scripts/coverage.py` runs the tests and sums the points; the build needs `--coverage-line --coverage-toggle`.
- Functional points and assertions come from the regression with 3 seeds (`scripts/regress.py`). They are not mixed with code coverage. A percentage for each instance is not measured.

## Coverage before and after exclusions

| Metric | Scope | Raw hit / raw total | Raw % | Approved excluded hit / total | Adjusted hit / adjusted total | Adjusted % | Target and status | Evidence |
|---|---|---:|---:|---:|---:|---:|---|---|
| Line | two instances merged | 2437/2717 | 89.7 | 0/0 | 2437/2717 | 89.7 | 98 % (user, 2026-12-28): not reached | logs/code_coverage.txt |
| Toggle | two instances merged | 36008/61206 | 58.8 | 0/0 | 36008/61206 | 58.8 | 98 % (user, 2026-12-28): not reached | logs/code_coverage.txt |
| Functional points | regression, 3 seeds | 78/78 | 100.0 | 0/0 | 78/78 | 100.0 | 100, reached | logs/regression_summary.txt |
| Assertions exercised | regression, 3 seeds | 92/92 | 100.0 | 0/0 | 92/92 | 100.0 | 100, reached | logs/regression_summary.txt |

If the engineer approves all candidates below, 207 line points leave the total and the line coverage becomes 97.1 % (2437 of 2510). This number is information, not a result.

Coverage of each module:

```text
module                     line                         toggle
TOTAL                       89.7 % (2437 of 2717)        58.8 % (36008 of 61206)
m_i3c_ctrl_bit              96.2 % (229 of 238)          95.0 % (1330 of 1400)
m_i3c_ctrl_cmd              93.8 % (366 of 390)          77.2 % (2785 of 3608)
m_i3c_ctrl_hdr              94.0 % (235 of 250)          86.8 % (1231 of 1418)
m_i3c_fifo                  95.4 % (103 of 108)          72.9 % (2868 of 3932)
m_i3c_host                 100.0 % (72 of 72)            57.3 % (3749 of 6540)
m_i3c_mem                  100.0 % (30 of 30)            78.6 % (2010 of 2556)
m_i3c_pad                  100.0 % (19 of 19)            93.6 % (204 of 218)
m_i3c_tgt_ccc               83.3 % (110 of 132)          43.2 % (1321 of 3060)
m_i3c_tgt_core              96.0 % (145 of 151)          50.8 % (2805 of 5520)
m_i3c_tgt_hdr               99.3 % (142 of 143)          89.6 % (1186 of 1324)
m_i3c_tgt_sdr               95.6 % (129 of 135)          63.7 % (958 of 1504)
m_i3c_top                    0.0 % (0 of 0)              55.7 % (5115 of 9176)
m_vlsit_csr_i3c             81.7 % (857 of 1049)         49.8 % (10438 of 20942)
m_vlsit_csr_sync             0.0 % (0 of 0)             100.0 % (8 of 8)
```

## Uncovered points and exclusion decisions

`coverage_uncovered.csv` lists every source line and signal with an uncovered point; its last column names the group.

| Point ID(s) and scope | Metric | Requirement or clause | Disposition and reason | Evidence and proof limits | Planned test or alternative coverage | Owner | Expiry | Approver, date and decision |
|---|---|---|---|---|---|---|---|---|
| PARAM: 192 points on 192 lines, for example m_vlsit_csr_i3c:5899, m_vlsit_csr_i3c:5903, m_vlsit_csr_i3c:5907 | line | REQ-PARAM-001 | Condition of the generated register block that holds only parameters, so one side never runs in one build. candidate: unreachable in CFG-FULL | Inspection of the source text; no formal proof | Simulation of another number of registers (section 13, item 3 of dv_spec.md) | project | - | pending |
| FUNC: 11 points on 11 lines, for example m_i3c_tgt_ccc:1083, m_i3c_tgt_ccc:1084, m_i3c_tgt_ccc:1085 | line | REQ-FUNC-004, REQ-FUNC-008 | Lines inside the functions `f_pick` and `f_first`. The tool counts no hit there, but the tests check the results: GETPID returns six correct bytes (T02, T33), and address 1 is found (T08, T28, T33). candidate: limit of the tool | Inspection of the source text; no formal proof | Present tests; faults T08 and T33b of logs/negative.md | project | - | pending |
| VT: 4 points on 4 lines, for example m_i3c_tgt_ccc:650, m_i3c_tgt_ccc:651, m_i3c_tgt_ccc:958 | line | REQ-FUNC-008 | Selection of target address 2 or 3; the default build has two addresses. candidate: unreachable in CFG-FULL | Inspection of the source text; no formal proof | Simulation with four target addresses | project | - | pending |
| CCC: 11 points on 11 lines, for example m_i3c_tgt_ccc:1049, m_i3c_tgt_ccc:1050, m_i3c_tgt_ccc:1051 | line | REQ-FUNC-004 | Direct forms of RSTDAA, RSTGRPA, RSTACT and ENDXFER, GETCAPS with a defining byte, reset time answers. open: no test sends them | Inspection of the source text; no formal proof | New test with the model rc | project | - | pending |
| DISB: 2 points on 2 lines, for example m_i3c_ctrl_cmd:1244, m_i3c_ctrl_cmd:1702 | line | REQ-FUNC-002 | Program that sends DISEC after a refused request, second code. open: not reached | Inspection of the source text; no formal proof | Extend T03 or T26 | project | - | pending |
| ABORT: 2 points on 2 lines, for example m_i3c_ctrl_cmd:2084, m_i3c_ctrl_hdr:1138 | line | REQ-FUNC-011 | Error code 0x8 chosen while a transfer or an HDR frame is open. open: the abort of T10 takes another path | Inspection of the source text; no formal proof | Abort inside HDR-DDR and HDR-BT | project | - | pending |
| HDR-R: 7 points on 7 lines, for example m_i3c_ctrl_hdr:573, m_i3c_ctrl_hdr:639, m_i3c_ctrl_hdr:726 | line | REQ-FUNC-006, REQ-FUNC-007 | HDR restart pattern between two HDR commands. open: no test joins two HDR commands | Inspection of the source text; no formal proof | New test with a chain of HDR commands | project | - | pending |
| DEF: 21 points on 21 lines, for example m_i3c_ctrl_bit:1001, m_i3c_ctrl_bit:1008, m_i3c_ctrl_bit:1022 | line | REQ-FUNC-005, REQ-FUNC-011 | Default branch of a selection. Some belong to unused codes of a state, others to real conditions such as a STOP during a role handoff. open: not separated by a proof | Inspection of the source text; no formal proof | Test of the STOP during a handoff; formal proof for the unused codes | project | - | pending |
| SEQ: 30 points on 26 lines, for example m_i3c_ctrl_bit:1035, m_i3c_ctrl_bit:751, m_i3c_ctrl_cmd:1171 | line | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-011 | Other branches: rare next states, error priorities and one buffer case. open: not reached | Inspection of the source text; no formal proof | Extend T10, T18 and T14; the inventory names each line | project | - | pending |
| TOGGLE: 25198 points; most in m_vlsit_csr_i3c 10504, m_i3c_top 4061, m_i3c_host 2791, m_i3c_tgt_core 2715, m_i3c_tgt_ccc 1739 | toggle | - | Upper bits of addresses, identities, tables, counters and constant fields that no test changes in both directions. open: not separated signal by signal | Counted by the tool; the reasons are not proven | Random values in the tables DAT and DCT and in the identity registers | project | - | pending |

## Related files

| File or path | Purpose |
|---|---|
| `dv_spec.md` | Environment, results and gaps |
| `logs/code_coverage.txt` | Line and toggle numbers of each module |
| `coverage_uncovered.csv` | Inventory of the uncovered points |
| `vplan.csv`, `scripts/regress.py` | Functional points and their requirements |
| `logs/regression_summary.txt` | Hit counts of the functional points and assertions |
