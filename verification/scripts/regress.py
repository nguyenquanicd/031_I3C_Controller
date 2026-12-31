"""regress.py <build folder> <result folder> [--tests 1-16] [--seeds 1,2,3] [--jobs 6] [--args "..."]
Runs sim.exe for every test and seed and merges results, assertion hits and functional coverage points.
Exit 0 only when every run passes, no assertion fails and every required assertion fired at least once."""
import argparse, concurrent.futures as cf, os, pathlib, re, subprocess, sys
from collections import Counter
# Functional points that the test plan requires (specification section 15): prefix -> meaning
NEED = """cmd_attr_0 cmd_attr_1 cmd_attr_2 cmd_attr_7 reg_mode0_read reg_mode0_write reg_mode1_ reg_mode2_ reg_mode3_ reg_mode4_ reg_mode6_read reg_mode6_write
_keep _stop reg_len_0 reg_len_1_4 reg_len_5_16 reg_len_17_64 reg_len_65_256 reg_len_over_256 assign_07_ assign_87_ internal_4 internal_5 internal_7
ccc_01_ ccc_06_ ccc_08_ ccc_09_ ccc_2a_ ccc_2c_ ccc_80_ ccc_88_ ccc_8a_ ccc_8c_ ccc_8d_ ccc_8e_ ccc_90_ ccc_9b_
resp_err_0 resp_err_1 resp_err_2 resp_err_5 resp_err_6 resp_err_7 resp_err_8 resp_err_9 resp_err_a msg_type0_vt0 msg_type0_vt1 msg_type1_vt0 msg_type1_vt1 msg_type2_ msg_type3_ msg_type4_ msg_type5_ msg_type6_ msg_type7_ msg_type8_ msg_type9_
msg_err_0 msg_err_1 msg_err_2 msg_err_3 msg_err_4 msg_err_5 req_type0_len0 req_type0_len2 req_result_1 req_result_2 req_result_3 bt_write_opt0 bt_read_opt1 bt_err_0 bt_err_1 bt_err_9 role_own_0 role_own_1""".split()
def rng(s):
    o = []
    for x in s.split(','):
        a, _, b = x.partition('-'); o += range(int(a), int(b or a) + 1)
    return o
def main():
    p = argparse.ArgumentParser(); p.add_argument('build'); p.add_argument('out'); p.add_argument('--tests', default='1-39'); p.add_argument('--seeds', default='1'); p.add_argument('--timeout', type=int, default=900, help='seconds for one run; 3600 on a loaded machine'); p.add_argument('--jobs', type=int, default=6); p.add_argument('--args', default=''); p.add_argument('--logs', default='', help='folder for one merged log per seed and branch')
    p.add_argument('--reuse', default='', help='folder with tNN_sS.log of finished runs: only merge them'); a = p.parse_args(); out = pathlib.Path(a.out); out.mkdir(parents=True, exist_ok=True); exe = str(pathlib.Path(a.build).resolve() / 'sim.exe')
    env = dict(os.environ); env['PATH'] = os.environ.get('GXX_BIN', 'C:/msys64/ucrt64/bin') + os.pathsep + env['PATH']
    def run(ts):
        t, s = ts; d = out / f't{t:02d}_s{s}'; d.mkdir(exist_ok=True)
        if a.reuse: return t, s, (pathlib.Path(a.reuse) / f't{t:02d}_s{s}.log').read_text(encoding='utf-8')
        try: r = subprocess.run([exe, f'+TEST={t}', f'+SEED={s}', f'+AFIFO_MSYNC_SEED={s}', f'+RSTSYNC_MSYNC_SEED={s}', f'+verilator+seed+{s}', *a.args.split()], cwd=d, env=env, capture_output=True, text=True, timeout=a.timeout).stdout
        except subprocess.TimeoutExpired as e: r = 'RESULT FAIL timeout\n' + (e.stdout if isinstance(e.stdout, str) else (e.stdout or b'').decode(errors='replace'))   # first line: it decides, also when the run printed its own result late
        (d / 'sim.log').write_text(r, encoding='utf-8'); return t, s, r
    hit, bad, fc, fails, L = Counter(), Counter(), Counter(), 0, []; ml = {}
    with cf.ThreadPoolExecutor(a.jobs) as ex:
        for t, s, r in ex.map(run, [(t, s) for t in rng(a.tests) for s in rng(a.seeds)]):
            m = re.search(r'^RESULT (\w+).*', r, re.M); ok = bool(m) and m.group(1) == 'PASS'; fails += not ok
            br = re.search(r'^SIM-BRANCH.*', r, re.M); L.append(f"T{t:02d} seed {s}: {m.group(0) if m else 'no result'} [{br.group(0) if br else ''}]")
            g = ml.setdefault((br.group(0) if br else 'SIM-BRANCH: unknown', s), [[], Counter(), Counter(), 0]); g[0].append(L[-1]); g[3] += not ok
            for n, h, b in re.findall(r'^ASSERTION (\w+) hits (\d+) fails (\d+)', r, re.M): g[1][n] += int(h); g[2][n] += int(b)
            if not ok: L += ['    ' + x[:200] for x in r.splitlines() if x.startswith('FAIL') or 'ASSERT ' in x][:12]
            for n, h, b in re.findall(r'^ASSERTION (\w+) hits (\d+) fails (\d+)', r, re.M): hit[n] += int(h); bad[n] += int(b)
            for n, c in re.findall(r'^FCOV (\S+) (\d+)', r, re.M): fc[n] += int(c)
    never = [n for n in hit if hit[n] == 0]; miss = [n for n in NEED if not any((n in k) if n[0] == '_' else (k == n or (k.startswith(n) and not k[len(n):len(n)+1].isalnum() or (n[-1] == '_' and k.startswith(n)))) for k in fc)]
    L += ['', f'Runs: {sum(len(m[0]) for m in ml.values())}, failed runs: {fails}', f'Assertions: {len(hit)}, never fired: {never or "none"}, failed: {[n for n in bad if bad[n]] or "none"}', f'assertion failures: {sum(bad.values())}, assertions never exercised: {len(never)}',
          f'Functional points: {len(NEED) - len(miss)} of {len(NEED)} hit ({100 * (len(NEED) - len(miss)) / len(NEED):.1f} %), missing: {miss or "none"}']
    if a.logs:
        lg = pathlib.Path(a.logs); lg.mkdir(parents=True, exist_ok=True)
        for (br, s), (rows, h, b, f) in ml.items():
            T = [f'{br}', f'Merged log of regress.py: tests {a.tests}, one simulation for each test, seed {s}. The last line sums the assertion counters of these simulations.'] + rows + [f'{n} hits {h[n]} fails {b[n]}' for n in h]
            T += [f'failed simulations: {f}', f'assertion failures: {sum(b.values())}, assertions never exercised: {sum(1 for n in h if not h[n])}']
            (lg / f"{'synthesis' if 'synthesis' in br else 'metastable'}_seed{s}.log").write_text('\n'.join(T) + '\n', encoding='utf-8')
    print('\n'.join(L)); (out / 'summary.txt').write_text('\n'.join(L) + '\n\n' + '\n'.join(f'{n} hits {hit[n]} fails {bad[n]}' for n in hit) + '\n\n' + '\n'.join(f'{n} {fc[n]}' for n in sorted(fc)) + '\n', encoding='utf-8')
    return 1 if fails or never or any(bad.values()) else 0
sys.exit(main())
