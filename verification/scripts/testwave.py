"""testwave.py <trace build> <evidence folder> [--dumps folder] [--kb 400]: one bus waveform for every testcase.

Runs each test with +WAVE (or uses the dump that scripts/waves.py left in the dumps folder) and writes tNN_bus.vcd with the
lines, the output enables of both IPs and the engine states, from the first bus activity until the size limit. The
file tests.md lists window, result, size and SHA-256 of each file. Exit code 1 when a run fails or a dump is missing."""
import argparse, hashlib, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from waves import at, load
SIG = 'scl sda a_scl_oe a_sda_oe a_sda b_scl_oe b_sda_oe b_sda a_sda_pu a_bit_st a_cmd_st a_role b_role b_req_st a_resp_push a_ibi_push a_int e_lines a_alarm b_alarm a_sts b_sts a_release b_release'.split()


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('build'); ap.add_argument('out'); ap.add_argument('--dumps', default=''); ap.add_argument('--kb', type=int, default=400); ap.add_argument('--tests', default='1-99', help='only these tests; the rows of the others stay')
    a = ap.parse_args(); out = Path(a.out); out.mkdir(parents=True, exist_ok=True); exe = str((Path(a.build) / 'sim.exe').resolve()); dumps = Path(a.dumps or Path(a.build) / 'dumps')
    src = {int(p.name[1:3]): p for p in (Path(__file__).resolve().parent.parent / 'tests').glob('t[0-9][0-9]_*.svh')}; lo, _, hi = a.tests.partition('-'); src = {t: p for t, p in src.items() if int(lo) <= t <= int(hi or lo)}
    env = dict(os.environ, PATH=os.environ.get('GXX_BIN', r'C:\msys64\ucrt64\bin') + os.pathsep + os.environ['PATH'])

    def sim(t):
        p = dumps / ('t%02d' % t); log = p / 'run.log'
        if not log.exists():
            p.mkdir(parents=True, exist_ok=True); r = subprocess.run([exe, '+TEST=%d' % t, '+WAVE'], cwd=p, env=env, capture_output=True, text=True); log.write_text(r.stdout)
        return (re.findall('^RESULT.*', log.read_text(), re.M) or ['no result'])[-1]
    with ThreadPoolExecutor(4) as ex: res = dict(zip(sorted(src), ex.map(sim, sorted(src))))
    rows, bad = [], 0
    for t in sorted(src):
        g = load(dumps / ('t%02d' % t) / 'wave.vcd'); sig = [s for s in SIG if s in g]; ids = {s: 'n%d' % i for i, s in enumerate(sig)}
        wd = {s: max(max(v for _, v in g[s]).bit_length(), 1) for s in sig}; f = lambda s, v: '%d%s' % (v, ids[s]) if wd[s] == 1 else 'b%s %s' % (bin(v)[2:], ids[s])
        ev = {}
        for s in sig:
            for i, (x, v) in enumerate(g[s]):
                if i and v != g[s][i-1][1]: ev.setdefault(x, []).append(f(s, v))
        first = next((x for x, v in g['scl'] if x and not v), 0); a0 = max(first - 2000000, 0); end = max(ev); n = 0; body = []
        for x in sorted(ev):
            if x <= a0: continue
            row = '#%d\n%s\n' % (x, '\n'.join(ev[x])); n += len(row)
            if n > a.kb * 1024: end = x; break
            body.append(row)
        head = ['$comment test T%02d, bus level, %s branch $end' % (t, (re.findall(r'SIM-BRANCH: (\w+)', (dumps / ('t%02d' % t) / 'run.log').read_text()) or ['synthesis'])[0]), '$timescale 1ps $end', '$scope module i3c_wave $end'] + ['$var wire %d %s %s $end' % (wd[s], ids[s], s) for s in sig] + ['$upscope $end', '$enddefinitions $end', '#%d' % a0, '$dumpvars'] + [f(s, at(g[s], a0)) for s in sig] + ['$end']
        q = out / ('t%02d_bus.vcd' % t); q.write_text('\n'.join(head) + '\n' + ''.join(body) + '#%d\n' % end, encoding='ascii', newline='\n')
        ok = 'PASS' in res[t]; bad += not ok; h = lambda p: hashlib.sha256(p.read_bytes().replace(b'\r\n', b'\n')).hexdigest()[:16]
        code = lambda p: hashlib.sha256('\n'.join(l for l in p.read_text(encoding='utf-8').splitlines() if not l.lstrip().startswith('//')).encode('utf-8')).hexdigest()[:16]
        rows.append('| T%02d | `tests/%s` | %s | [t%02d_bus.vcd](t%02d_bus.vcd) | %s | %.1f to %.1f us%s | %s |' % (t, src[t].name, code(src[t]), t, t, h(q), a0/1e6, end/1e6, '' if end == max(ev) else ' (cut at the size limit)', res[t]))
    old = (out / 'tests.md').read_text(encoding='utf-8').splitlines() if (out / 'tests.md').exists() else []
    rows = sorted(rows + [x for x in old if re.match(r'\| T\d\d ', x) and int(x[3:5]) not in src])
    (out / 'tests.md').write_text('# Waveform of each testcase\n\nWritten by `scripts/testwave.py`. The hashes are the first 16 digits of SHA-256, with LF line ends; the source hash leaves out lines that hold only a comment.\n\n| Test | Source | Source hash | Waveform | Waveform hash | Window | Result of the run |\n|---|---|---|---|---|---|---|\n' + '\n'.join(rows) + '\n', encoding='utf-8', newline='\n')
    print('%d testcase waveforms written, %d in the table, %d failed runs' % (len(src), len(rows), bad)); return 1 if bad else 0


if __name__ == '__main__': sys.exit(main())
