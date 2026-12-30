"""coverage.py <coverage build> <work folder> [--tests 1-39] [--wave] [--jobs 4]: line and toggle coverage of the RTL, seed 1, one row for each module.
The build needs --coverage-line --coverage-toggle. Library and testbench files are left out. Writes code_coverage.txt
and coverage_uncovered.csv: one row for each source line or signal with a point that no test reached."""
import argparse, collections, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('build'); ap.add_argument('out'); ap.add_argument('--tests', default='1-39'); ap.add_argument('--wave', action='store_true'); ap.add_argument('--jobs', type=int, default=4); a = ap.parse_args()
    lo, _, hi = a.tests.partition('-'); T = range(int(lo), int(hi or lo) + 1); out = Path(a.out); out.mkdir(parents=True, exist_ok=True); exe = str((Path(a.build) / 'sim.exe').resolve())
    env = dict(os.environ, PATH=os.environ.get('GXX_BIN', r'C:\msys64\ucrt64\bin') + os.pathsep + os.environ['PATH'])

    def run(t):
        d = out / ('t%02d' % t); d.mkdir(exist_ok=True)
        if (d / 'cov.dat').exists() and (d / 'run.log').exists(): r = (d / 'run.log').read_text(errors='replace')   # a finished run is not repeated
        else: r = subprocess.run([exe, '+TEST=%d' % t, '+verilator+coverage+file+cov.dat'] + ['+WAVE'] * a.wave, cwd=d, env=env, capture_output=True, text=True).stdout; (d / 'run.log').write_text(r)
        return 'RESULT PASS' in r and (d / 'cov.dat').exists()
    with ThreadPoolExecutor(a.jobs) as ex: ok = list(ex.map(run, T))
    pts = collections.Counter()
    for t in T:
        for l in open(out / ('t%02d' % t) / 'cov.dat', encoding='utf-8', errors='replace'):
            m = re.match(r"C '(.*)' (\d+)$", l)
            if m: pts[m.group(1)] += int(m.group(2))
    cov = collections.defaultdict(lambda: [0, 0]); miss = collections.defaultdict(lambda: [0, 0])
    for k, n in pts.items():
        f = dict(x.split('\x02', 1) for x in k.split('\x01') if '\x02' in x); src = f.get('f', '').replace('\\', '/'); page = f.get('page', '')
        if '/rtl/' not in src and 'm_i3c' not in src and 'm_vlsit_csr' not in src: continue
        if '000_Common' in src: continue
        kind = 'toggle' if 'toggle' in page else 'line' if ('line' in page or 'branch' in page) else None
        if kind:
            for name in (Path(src).stem, 'TOTAL'): cov[name, kind][1] += 1; cov[name, kind][0] += n > 0
            obj = re.sub(r'(\[\d+\])*(:[01]->[01])?$', '', f.get('o', '')); q = miss[kind, Path(src).stem, int(f.get('l', 0)), obj]; q[0] += n == 0; q[1] += 1
    (out / 'points.csv').write_text('hits\tpoint\n' + ''.join('%d\t%s\n' % (n, k.replace('\x01', '|').replace('\x02', '=')) for k, n in sorted(pts.items())), encoding='utf-8', newline='\n')
    p = lambda m, k: '%5.1f %% (%d of %d)' % (100 * cov[m, k][0] / max(cov[m, k][1], 1), *cov[m, k])
    L = ['line %s, toggle %s; %d of %d tests passed, seed 1, the two IPs of the bench merged, toggle counts both directions' % (p('TOTAL', 'line').strip(), p('TOTAL', 'toggle').strip(), sum(ok), len(ok)), '', '%-26s %-28s %s' % ('module', 'line', 'toggle')]
    L += ['%-26s %-28s %s' % (m, p(m, 'line'), p(m, 'toggle')) for m in sorted({m for m, _ in cov})]
    (out / 'code_coverage.txt').write_text('\n'.join(L) + '\n', encoding='utf-8', newline='\n'); print('\n'.join(L))
    (out / 'coverage_uncovered.csv').write_text('kind,module,line,object,uncovered,points\n' + ''.join('%s,%s,%d,"%s",%d,%d\n' % (k + tuple(v)) for k, v in sorted(miss.items()) if v[0]), encoding='utf-8', newline='\n'); return 0 if all(ok) else 1


if __name__ == '__main__': sys.exit(main())
