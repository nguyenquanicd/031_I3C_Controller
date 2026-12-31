"""covreport.py: writes coverage_report.md from logs/code_coverage.txt, logs/regression_summary.txt and coverage_uncovered.csv (R-303).

Every uncovered line gets a group from the source text, or EXCLUDED when coverage_exclusions.csv (scripts/cov_exclude.py) holds a proof for it;
the group is also written into the last column of the inventory. Only points with a proof leave the total."""
import collections, csv, re, sys
from pathlib import Path
V = Path(__file__).resolve().parent.parent; SRC = {}
PARAM = re.compile(r"(if|end else if) \(\(PARA_\w+_COUNT > 32'd\d+\) && \(PARA_\w+_COUNT <= LPARA_\w+\)\)")
G = collections.OrderedDict([
    ('PARAM', ('Condition of the generated register block that holds only parameters, so one side never runs in one build', 'open: no proof for these', 'REQ-PARAM-001', 'Simulation of another number of registers (section 13, item 3 of dv_spec.md)')),
    ('FUNC', ('Lines inside the functions `f_pick` and `f_first`. The tool counts no hit there, but the tests check the results: GETPID returns six correct bytes (T02, T33), address 1 is found (T08, T28, T33), and the checker m_i3c_sfty_tgt with its own `f_first` reports no error (T39)', 'open: limit of the tool, not unreachable, so not excluded', 'REQ-FUNC-004, REQ-FUNC-008', 'Present tests; faults T08 and T33b of logs/negative.md')),
    ('VT', ('Selection of target address 2 or 3; the default build has two addresses', 'open: no proof', 'REQ-FUNC-008', 'Simulation with four target addresses')),
    ('CCC', ('Direct forms of RSTDAA, RSTGRPA, RSTACT and ENDXFER, GETCAPS with a defining byte, reset time answers', 'open: no test sends them', 'REQ-FUNC-004', 'New test with the model rc')),
    ('DISB', ('Program that sends DISEC after a refused request, second code', 'open: not reached', 'REQ-FUNC-002', 'Extend T03 or T26')),
    ('ABORT', ('Error code 0x8 chosen while a transfer or an HDR frame is open', 'open: the abort of T10 takes another path', 'REQ-FUNC-011', 'Abort inside HDR-DDR and HDR-BT')),
    ('HDR-R', ('HDR restart pattern between two HDR commands', 'open: no test joins two HDR commands', 'REQ-FUNC-006, REQ-FUNC-007', 'New test with a chain of HDR commands')),
    ('DEF', ('Default branch of a selection. Some belong to unused codes of a state, others to real conditions such as a STOP during a role handoff', 'open: a module with free inputs can reach them, or the proof gave no result in 400 s', 'REQ-FUNC-005, REQ-FUNC-011', 'Disable of the bus in each role state, and commands with codes that are not defined')),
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
    X = list(csv.DictReader((V / 'coverage_exclusions.csv').open(encoding='utf-8'))); ex = collections.Counter(); eh = collections.Counter(); em = collections.Counter(); emh = collections.Counter(); ln = collections.Counter(); sig = collections.Counter(); cls = collections.defaultdict(lambda: [0, 0, 0, []])
    for x in X:
        a, b = int(x['points']), int(x['hit']); ex[x['metric']] += a; eh[x['metric']] += b; em[x['metric'], x['module']] += a; emh[x['metric'], x['module']] += b
        if x['metric'] == 'line': ln[x['module'], x['line']] += a - b
        else: sig[x['module'], x['line'], x['object']] += a - b
        c = cls[x['class'], x['metric']]; c[0] += 1; c[1] += a; c[2] += b; c[3].append(x['id'])
    for x in R:
        u = int(x['uncovered'])
        if x['kind'] == 'line':
            o = u - ln[x['module'], x['line']]; assert o in (0, u), x; x['group'] = group(x['module'], int(x['line'])) if o else 'EXCLUDED'
            if o: n[x['group']] += o; k[x['group']] += 1; mod[x['group']].add('%s:%s' % (x['module'], x['line']))
        else: x['excluded'] = sig[x['module'], x['line'], x['object']]; o = u - x['excluded']; assert o >= 0, x; x['group'] = 'TOGGLE' if o else 'EXCLUDED'; tog[x['module'], x['object'].split('.')[-1]] += o
        x['excluded'] = u - o
    with f.open('w', encoding='utf-8', newline='') as h: w = csv.DictWriter(h, ['kind', 'module', 'line', 'object', 'uncovered', 'points', 'excluded', 'group'], lineterminator='\n'); w.writeheader(); w.writerows(R)
    C = (V / 'logs/code_coverage.txt').read_text(encoding='utf-8').splitlines(); H = lambda s: [(int(b), int(c)) for _, b, c in re.findall(r'([\d.]+) % \((\d+) of (\d+)\)', s)]; (lh, lt), (th, tt) = H(next(x for x in C if x.startswith('TOTAL')))
    al, at = (lh - eh['line'], lt - ex['line']), (th - eh['toggle'], tt - ex['toggle'])
    assert sum(n.values()) == al[1] - al[0] and sum(tog.values()) == at[1] - at[0], ('inventory and coverage summary do not agree', sum(n.values()), al, sum(tog.values()), at)
    S = (V / 'logs/regression_summary.txt').read_text(encoding='utf-8'); fc = re.search(r'(\d+) of (\d+) hit', S); a = re.search(r'Assertions: (\d+), never fired: (\S+), failed: (\S+)', S); fc = [int(fc[1]), int(fc[2])]
    pc = lambda h, t: '%.1f' % (100 * h / t) if t else '-'; st = lambda h, t: '98 % (user, 2026-12-28): ' + ('reached' if 100 * h >= 98 * t else 'not reached'); info = (V / 'logs/coverage_run.txt').read_text(encoding='utf-8').strip().split('\n')
    row = lambda name, scope, h, t, x, y, target, ev: '| %s | %s | %d/%d | %s | %d/%d | %d/%d | %s | %s | %s |' % (name, scope, h, t, pc(h, t), x, y, h - x, t - y, pc(h - x, t - y), target, ev)
    o = ['# Coverage report', '', 'Written by `scripts/covreport.py` from the logs. This is the only coverage report of the IP; `dv_spec.md` section 11 quotes it.', '', '| Field | Value |', '|---|---|', '| Design and revision | %s |' % info[0], '| Campaign and scope | %s |' % info[1],
         '| Decision | Target 98 % for line, toggle and functional coverage, set by Nguyen Quan (engineer) on 2026-12-28. On the same day the engineer approved the list of exclusions in advance, limited to points that are shown to be unreachable. The list was written on 2026-12-30; `coverage_exclusions.csv` holds each entry. No closure is approved |', '',
         '## Calculation method', '', '- A line point is one statement block of the RTL, a toggle point is one direction of one bit. A point counts as hit when one test or more reaches it in one of the two instances.', '- Before exclusions: hit / total. After exclusions: an excluded point leaves the total, and it also leaves the hit count when it was counted there.',
         '- `scripts/coverage.py` runs the tests and sums the points; the build needs `--coverage-line --coverage-toggle`.', '- Functional points and assertions come from the regression with the values of seed 1 (`scripts/regress.py`). They are not mixed with code coverage. A percentage for each instance is not measured.', '',
         '## Coverage before and after exclusions', '', '| Metric | Scope | Raw hit / raw total | Raw % | Excluded hit / total | Adjusted hit / adjusted total | Adjusted % | Target and status | Evidence |', '|---|---|---:|---:|---:|---:|---:|---|---|',
         row('Line', 'two instances merged', lh, lt, eh['line'], ex['line'], st(*al), 'logs/code_coverage.txt'), row('Toggle', 'two instances merged', th, tt, eh['toggle'], ex['toggle'], st(*at), 'logs/code_coverage.txt'), row('Functional points', 'regression, seed 1', *fc, 0, 0, st(*fc), 'logs/regression_summary.txt'),
         row('Assertions exercised', 'regression, seed 1', int(a[1]), int(a[1]), 0, 0, '100, reached', 'logs/regression_summary.txt') if a[2].rstrip(',') == 'none' else '| Assertions exercised | - | - | - | - | - | - | not reached | logs/regression_summary.txt |', '', 'Coverage of each module:', '', '| Module | Line raw | Line adjusted | Toggle raw | Toggle adjusted | Toggle points open |', '|---|---:|---:|---:|---:|---:|']
    for x in C[3:]:
        if not x.startswith('m_'): continue
        m = x.split()[0]; (a1, b1), (a2, b2) = H(x); c1, d1, c2, d2 = a1 - emh['line', m], b1 - em['line', m], a2 - emh['toggle', m], b2 - em['toggle', m]; o.append('| %s | %s | %s | %s | %s | %d |' % (m, pc(a1, b1), pc(c1, d1), pc(a2, b2), pc(c2, d2), d2 - c2))
    W = {'CONST': ('Bit with a fixed value', 'The value follows from constants, parameters and reset values of the default build: upper bits of counters and levels, reserved register fields, identity fields that are not used, unused parts of shared structures', 'Synthesis of the whole IP with yosys: the net is tied to 0 or 1 in every instance. No excluded bit was seen to change in the 39 tests, except the step from the unknown start value to a constant 1'),
         ('CONST', 'line'): ('Branch for virtual target 2 or 3', 'The default build has two target addresses, so the address hits and requests of number 2 and 3 are always 0', 'The select bit of the branch is tied to 0 by the same synthesis run'),
         'PARAM': ('Condition of the generated register block with parameters only', 'One side never runs in one build', 'The condition is calculated from the parameters; the other side of each of these conditions was hit'),
         'FORMAL': ('Branch that never runs', 'Default branch for a code that the state register cannot hold, or a combination of conditions that exclude each other', 'An assert in the branch, proven with `pdr` of ABC for the module with free inputs; in each module an assert in a branch that the tests reach was refuted, as it must be')}
    o += ['', '## Exclusions', '', '`coverage_exclusions.csv` has one row for each signal or line: ID, instance (`dut.x` is instance x in both devices, `dut*` is every copy of the module in both devices), bits, number of points, points that were counted as hit, result and proof. The exclusions hold for the default parameters with `PARA_ASIL_TARGET` = 2 only.', '',
          '| Class | Metric | IDs | Rows | Points | Of them counted as hit | Content | Reason | Proof | Approver, date and decision |', '|---|---|---|---:|---:|---:|---|---|---|---|']
    for (g, m), c in sorted(cls.items()): o.append('| %s | %s | %s to %s | %d | %d | %d | %s | %s | %s | Nguyen Quan, engineer, 2026-12-28: approved in advance for points shown to be unreachable |' % (g, m, c[3][0], c[3][-1], c[0], c[1], c[2], *W.get((g, m), W[g])))
    o += ['', 'Not excluded, although no test reaches them: bits that are constant only because the bench ties an input, lines that the tool does not count (group FUNC), and every point for which a tool gave no result.', '', '## Open points', '', '`coverage_uncovered.csv` lists every source line and signal with an uncovered point; its last columns give the number of excluded points and the group.', '',
          '| Point ID(s) and scope | Metric | Requirement or clause | Disposition and reason | Planned test or alternative coverage | Owner |', '|---|---|---|---|---|---|']
    for g, (why, s, q, plan) in G.items():
        if n[g]: o.append('| %s: %d points on %d lines, for example %s | line | %s | %s. %s | %s | project |' % (g, n[g], k[g], ', '.join(sorted(mod[g])[:3]), q, why, s, plan))
    top = ', '.join('%s.%s %d' % (*x, y) for x, y in tog.most_common(8))
    o += ['| TOGGLE: %d points; most in %s | toggle | - | Bits that can change, but no test changes them in both directions: tables DAT and DCT, identities, addresses, queue words. open: not reached, or not decided by the proof | Random values in the tables, identity registers and queue words | project |' % (sum(tog.values()), top), '',
          '## Related files', '', '| File or path | Purpose |', '|---|---|', '| `dv_spec.md` | Environment, results and gaps |', '| `logs/code_coverage.txt`, `logs/coverage_run.txt` | Line and toggle numbers of each module; revision and scope of the run |', '| `coverage_uncovered.csv` | Inventory of the uncovered points |', '| `coverage_exclusions.csv`, `scripts/cov_exclude.py`, `logs/coverage_proof.txt` | Excluded points, the script that proves them, and the result of each formal proof |', '| `vplan.csv`, `scripts/regress.py` | Functional points and their requirements |', '| `logs/regression_summary.txt` | Hit counts of the functional points and assertions |', '']
    (V / 'coverage_report.md').write_text('\n'.join(o), encoding='utf-8', newline='\n'); print(dict(n)); print('\n'.join(x for x in o if x.startswith(('| Line', '| Toggle |', '| CONST', '| FORMAL', '| PARAM'))))


if __name__ == '__main__': sys.exit(main())
