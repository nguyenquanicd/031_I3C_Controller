"""covreport.py: writes coverage_report.md from logs/code_coverage.txt, logs/regression_summary.txt and coverage_uncovered.csv (R-303).

Every uncovered line gets a group from the source text; the group is also written into the last column of the inventory.
Nothing is excluded here: a group marked as candidate waits for the decision of the engineer."""
import collections, csv, re, sys
from pathlib import Path
V = Path(__file__).resolve().parent.parent; SRC = {}
PARAM = re.compile(r"(if|end else if) \(\(PARA_\w+_COUNT > 32'd\d+\) && \(PARA_\w+_COUNT <= LPARA_\w+\)\)")
G = collections.OrderedDict([
    ('PARAM', ('Condition of the generated register block that holds only parameters, so one side never runs in one build', 'candidate: unreachable in CFG-FULL', 'REQ-PARAM-001', 'Simulation of another number of registers (section 13, item 3 of dv_spec.md)')),
    ('FUNC', ('Lines inside the functions `f_pick` and `f_first`. The tool counts no hit there, but the tests check the results: GETPID returns six correct bytes (T02, T33), and address 1 is found (T08, T28, T33)', 'candidate: limit of the tool', 'REQ-FUNC-004, REQ-FUNC-008', 'Present tests; faults T08 and T33b of logs/negative.md')),
    ('VT', ('Selection of target address 2 or 3; the default build has two addresses', 'candidate: unreachable in CFG-FULL', 'REQ-FUNC-008', 'Simulation with four target addresses')),
    ('CCC', ('Direct forms of RSTDAA, RSTGRPA, RSTACT and ENDXFER, GETCAPS with a defining byte, reset time answers', 'open: no test sends them', 'REQ-FUNC-004', 'New test with the model rc')),
    ('DISB', ('Program that sends DISEC after a refused request, second code', 'open: not reached', 'REQ-FUNC-002', 'Extend T03 or T26')),
    ('ABORT', ('Error code 0x8 chosen while a transfer or an HDR frame is open', 'open: the abort of T10 takes another path', 'REQ-FUNC-011', 'Abort inside HDR-DDR and HDR-BT')),
    ('HDR-R', ('HDR restart pattern between two HDR commands', 'open: no test joins two HDR commands', 'REQ-FUNC-006, REQ-FUNC-007', 'New test with a chain of HDR commands')),
    ('DEF', ('Default branch of a selection. Some belong to unused codes of a state, others to real conditions such as a STOP during a role handoff', 'open: not separated by a proof', 'REQ-FUNC-005, REQ-FUNC-011', 'Test of the STOP during a handoff; formal proof for the unused codes')),
    ('SEQ', ('Other branches: rare next states, error priorities and one buffer case', 'open: not reached', 'REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-011', 'Extend T10, T18 and T14; the inventory names each line'))])


def group(m, n):
    p = V.parent / 'rtl' / ('csr' if 'csr' in m else '') / (m + '.sv'); L = SRC.setdefault(m, p.read_text(encoding='utf-8').splitlines()); s = L[n - 1].strip()
    if PARAM.search(s): return 'PARAM'
    f = next((re.search(r'function automatic .*? (f_\w+)\(', x) for x in reversed(L[max(n - 14, 0):n]) if 'function automatic' in x or 'endfunction' in x), None)
    if f and f.group(1) in ('f_pick', 'f_first'): return 'FUNC'
    if s.startswith('default'): return 'DEF'
    if 'LPARA_VT' in s or (m == 'm_i3c_tgt_ccc' and re.match(r"4'b(\?100|1000)", s)): return 'VT'
    if m == 'm_i3c_ctrl_hdr' and ('RSTRT' in s or 'reg_done_pat' in s): return 'HDR-R'
    return 'ABORT' if 'ABORT' in s else 'DISB' if 'DISB' in s else 'CCC' if m == 'm_i3c_tgt_ccc' else 'SEQ'


def main():
    f = V / 'coverage_uncovered.csv'; R = list(csv.DictReader(f.open(encoding='utf-8'))); n, k, mod, tog = collections.Counter(), collections.Counter(), collections.defaultdict(set), collections.Counter()
    for x in R:
        x['group'] = group(x['module'], int(x['line'])) if x['kind'] == 'line' else 'TOGGLE'
        if x['kind'] == 'line': n[x['group']] += int(x['uncovered']); k[x['group']] += 1; mod[x['group']].add('%s:%s' % (x['module'], x['line']))
        else: tog[x['module']] += int(x['uncovered'])
    with f.open('w', encoding='utf-8', newline='') as h: w = csv.DictWriter(h, ['kind', 'module', 'line', 'object', 'uncovered', 'points', 'group'], lineterminator='\n'); w.writeheader(); w.writerows(R)
    C = (V / 'logs/code_coverage.txt').read_text(encoding='utf-8').splitlines(); H = lambda s: re.findall(r'([\d.]+) % \((\d+) of (\d+)\)', s); (lp, lh, lt), (tp, th, tt) = H(next(x for x in C if x.startswith('TOTAL')))
    assert sum(n.values()) == int(lt) - int(lh) and sum(tog.values()) == int(tt) - int(th), 'inventory and coverage summary do not agree'
    S = (V / 'logs/regression_summary.txt').read_text(encoding='utf-8'); fc = re.search(r'(\d+) of (\d+) hit', S); a = re.search(r'Assertions: (\d+), never fired: (\S+), failed: (\S+)', S)
    cand = sum(n[g] for g in G if G[g][1].startswith('candidate')); open_ = 'open: the user has not set a target'
    o = ['# Coverage report', '', 'Written by `scripts/covreport.py` from the logs. This is the only coverage report of the IP; `dv_spec.md` section 11 quotes it.', '', '| Field | Value |', '|---|---|',
         '| Design and revision | `m_i3c_top`, default parameters (CFG-FULL), RTL of commit 4be2db5 with reset value 13 of `cbp` (BUG-028) |', '| Campaign and scope | Verilator 5.055, synthesis branch off, 33 tests, seed 1, two instances of the IP merged, 2026-12-26. Library cells and the bench are not counted |', '| Decision | pending: no target, no exclusion and no closure is approved |', '',
         '## Calculation method', '', '- A line point is one statement block of the RTL, a toggle point is one direction of one bit. A point counts as hit when one test or more reaches it in one of the two instances.', '- Before exclusions: hit / total. After exclusions: only approved exclusions reduce the total. None is approved, so both values are equal.', '- `scripts/coverage.py` runs the tests and sums the points; the build needs `--coverage-line --coverage-toggle`.', '- Functional points and assertions come from the regression with 3 seeds (`scripts/regress.py`). They are not mixed with code coverage. A percentage for each instance is not measured.', '',
         '## Coverage before and after exclusions', '', '| Metric | Scope | Raw hit / raw total | Raw % | Approved excluded hit / total | Adjusted hit / adjusted total | Adjusted % | Target and status | Evidence |', '|---|---|---:|---:|---:|---:|---:|---|---|',
         '| Line | two instances merged | %s/%s | %s | 0/0 | %s/%s | %s | %s | logs/code_coverage.txt |' % (lh, lt, lp, lh, lt, lp, open_), '| Toggle | two instances merged | %s/%s | %s | 0/0 | %s/%s | %s | %s | logs/code_coverage.txt |' % (th, tt, tp, th, tt, tp, open_),
         '| Functional points | regression, 3 seeds | %s/%s | %.1f | 0/0 | %s/%s | %.1f | 100, reached | logs/regression_summary.txt |' % (fc[1], fc[2], 100 * int(fc[1]) / int(fc[2]), fc[1], fc[2], 100 * int(fc[1]) / int(fc[2])),
         '| Assertions exercised | regression, 3 seeds | %s/%s | 100.0 | 0/0 | %s/%s | 100.0 | 100, reached | logs/regression_summary.txt |' % ((a[1],) * 4) if a[2].rstrip(',') == 'none' else '| Assertions exercised | - | - | - | - | - | - | not reached | logs/regression_summary.txt |', '',
         'If the engineer approves all candidates below, %d line points leave the total and the line coverage becomes %.1f %% (%s of %d). This number is information, not a result.' % (cand, 100 * int(lh) / (int(lt) - cand), lh, int(lt) - cand), '', 'Coverage of each module:', '', '```text'] + C[2:] + ['```', '',
         '## Uncovered points and exclusion decisions', '', '`coverage_uncovered.csv` lists every source line and signal with an uncovered point; its last column names the group.', '',
         '| Point ID(s) and scope | Metric | Requirement or clause | Disposition and reason | Evidence and proof limits | Planned test or alternative coverage | Owner | Expiry | Approver, date and decision |', '|---|---|---|---|---|---|---|---|---|']
    for g, (why, st, q, plan) in G.items():
        if n[g]: o.append('| %s: %d points on %d lines, for example %s | line | %s | %s. %s | Inspection of the source text; no formal proof | %s | project | - | pending |' % (g, n[g], k[g], ', '.join(sorted(mod[g])[:3]), q, why, st, plan))
    top = ', '.join('%s %d' % x for x in tog.most_common(5))
    o += ['| TOGGLE: %d points; most in %s | toggle | - | Upper bits of addresses, identities, tables, counters and constant fields that no test changes in both directions. open: not separated signal by signal | Counted by the tool; the reasons are not proven | Random values in the tables DAT and DCT and in the identity registers | project | - | pending |' % (sum(tog.values()), top), '',
          '## Related files', '', '| File or path | Purpose |', '|---|---|', '| `dv_spec.md` | Environment, results and gaps |', '| `logs/code_coverage.txt` | Line and toggle numbers of each module |', '| `coverage_uncovered.csv` | Inventory of the uncovered points |', '| `vplan.csv`, `scripts/regress.py` | Functional points and their requirements |', '| `logs/regression_summary.txt` | Hit counts of the functional points and assertions |', '']
    (V / 'coverage_report.md').write_text('\n'.join(o), encoding='utf-8', newline='\n'); print(dict(n), 'candidates', cand)


if __name__ == '__main__': sys.exit(main())
