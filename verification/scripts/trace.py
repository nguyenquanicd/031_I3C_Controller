"""trace.py [--check]: requirement traceability from vplan.csv and the run logs (R-305).

Reads vplan.csv (the plan), logs/regression_summary.txt, logs/regression_synthesis.txt (results, functional points) and the
requirement table of the design specification. Writes status and evidence back into vplan.csv, requirements.txt, the table
between the markers TRACE in dv_spec.md and the list of missing edges. --check writes nothing and returns 1 on a difference."""
import csv, io, re, sys
from pathlib import Path
V = Path(__file__).resolve().parent.parent; HDS = next((V.parent / 'spec').glob('*_HDS/*_HDS.md'))
LOGS = ['logs/regression_summary.txt', 'logs/regression_synthesis.txt']; LATER = 'logs/regression_bug036.txt'; STATIC = {'clock_domain_inspection': 'not recorded for this version', 'static_timing': 'not run: timing data are needed', 'logic_depth_report': 'accepted, DEC-037 of the design specification', 'parameter_elaboration': 'pass, 18 of 18 sets, logs/static_checks.log', 'lint_and_rule_check': 'pass, logs/static_checks.log'}


def short(ts):
    n = sorted(int(t[1:]) for t in ts); o = []
    while n:
        k = 1
        while k < len(n) and n[k] == n[0] + k: k += 1
        o += ['T%02d to T%02d' % (n[0], n[k-1])] if k > 2 else ['T%02d' % x for x in n[:k]]; n = n[k:]
    return ', '.join(o)


def main():
    txt = [(V / l).read_text(encoding='utf-8') for l in LOGS]; res = {}
    for t in txt:
        for n, r in re.findall(r'^(T\d\d) seed \d+: RESULT (\w+)', t, re.M): res.setdefault(n, []).append(r == 'PASS')
    for n, r in re.findall(r'^ASIL \d (T4\d) seed \d+: RESULT (\w+)', (V / LATER).read_text(encoding='utf-8'), re.M): res.setdefault(n, []).append(r == 'PASS')
    points = [m for t in txt for m in re.findall(r'^([a-z]\w+) (\d+)$', t, re.M)]
    req = list(dict.fromkeys(re.findall(r'^\| (REQ-[A-Z]+-\d+) \|', HDS.read_text(encoding='utf-8'), re.M)))
    rows = list(csv.DictReader(io.StringIO((V / 'vplan.csv').read_text(encoding='utf-8')))); gaps = []; tab = []
    for r in rows:
        ts = r['test'].split(';'); sim = r['method'] == 'simulation'
        if sim:
            ran = [res[t] for t in ts if t in res]; ok = len(ran) == len(ts) and all(all(x) for x in ran)
            r['status'] = 'passing' if ok else 'failing' if any(not all(x) for x in ran) else 'implemented'; r['evidence'] = ';'.join(LOGS) if ran else ''
            out = '%s, %d of %d runs' % ('pass' if ok else r['status'], sum(map(sum, ran)), sum(map(len, ran)))
        else:
            r['status'] = 'planned' if 'static_timing' in ts else 'implemented'; out = STATIC.get(ts[0], 'not recorded')
        for b in filter(None, r['coverage_bin'].split(';')):
            if sum(int(c) for p, c in points if p.startswith(b) or b in p) == 0: gaps.append('%s: no hit of the coverage point %s' % (r['req_id'], b))
        if not sim: gaps.append('%s: no simulation test; %s' % (r['req_id'], out))
        elif not r['coverage_bin']: gaps.append('%s: no functional coverage point, reached by %s' % (r['req_id'], (r['assertion'] if not r['assertion'].startswith('none') else '').replace(';', ', ') or r['checker'].replace(';', ', ')))
        who = 'All' if len(ts) > 32 else short(ts) if sim else 'none (%s)' % ts[0].replace('_', ' ')
        tab.append('| %s | %s | %s | %s | %s |' % (r['req_id'], who, '; '.join(x for x in (r['checker'].replace(';', ', '), r['assertion'].replace(';', ', ') if not r['assertion'].startswith('none') else '') if x), r['coverage_bin'].replace(';', ', ') or '-', out))
    gaps += ['%s: not in vplan.csv' % q for q in req if q not in {r['req_id'] for r in rows}]
    s = io.StringIO(); w = csv.DictWriter(s, rows[0].keys(), lineterminator='\n'); w.writeheader(); w.writerows(rows)
    block = '\n'.join(['| Requirement | Testcases | Checks (check calls, assertion IDs) | Coverage points | Latest result |', '|---|---|---|---|---|'] + tab + ['', 'Missing edges found by the script:', ''] + ['- ' + g for g in gaps])
    d = (V / 'dv_spec.md').read_text(encoding='utf-8'); a, b = '<!-- TRACE BEGIN -->\n', '\n<!-- TRACE END -->'
    new = {'vplan.csv': s.getvalue(), 'requirements.txt': '\n'.join(req) + '\n'}
    if a in d: new['dv_spec.md'] = d[:d.index(a) + len(a)] + '\n' + block + '\n' + d[d.index(b):]
    bad = 0
    for f, t in new.items():
        same = (V / f).exists() and (V / f).read_text(encoding='utf-8') == t; bad += not same
        if '--check' not in sys.argv and not same: (V / f).write_text(t, encoding='utf-8', newline='\n')
    print('%d requirements, %d rows, %d missing edges, %d files %s' % (len(req), len(rows), len(gaps), bad, 'out of date' if '--check' in sys.argv else 'written')); return 1 if bad and '--check' in sys.argv else 0


if __name__ == '__main__': sys.exit(main())
