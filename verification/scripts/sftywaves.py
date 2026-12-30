"""sftywaves.py <dump folder> <evidence folder>: figures of the safety tests T34 to T39.

The dumps come from a build with +define+ASIL=2 (or 1), --trace, -DI3C_WAVE -DI3C_WAVE_SFTY and tb/i3c_wave.vlt, one folder
tNN with run.log and wave.vcd for each test, run with +WAVE. Each figure has one cell for each event; the first lane gives the
time after the start of the window in ns. For each figure the script measures the stated conditions in the dump and writes
i3c_sw_<name>.vcd, .json, .svg and the table sfty_waves.md. Exit code 1 when a condition is not met or a run did not pass."""
import json, os, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from waves import SVG, at, edges, lane, load

AL = {0: '00', 1: 'idle 01', 2: 'ERROR 10', 3: '11'}
hx = lambda v: '%X' % v
REG = {0x1200: 'sfty_cap'}


def first(s, f, a=0): return next(t for t, v in s if t >= a and f(v))
def last_before(s, f, b): return [t for t, v in s if t < b and f(v)][-1]
def ns(p): return p / 1000.0


def figures():
    apb = [('APB', 'access', 'APB', None)]
    sig = lambda x: [('Mechanism', 'status bits', x + '_sts', hx), ('Alarm', 'o_sfty_alarm', x + '_alarm', lambda v: AL[v]), ('Alarm', 'stop', x + '_stop', None), ('Alarm', 'release', x + '_release', None)]
    def w34(g):
        t = first(g['a_alarm'], lambda v: v == 2); a = last_before(g['a_psel'], lambda v: v == 1, t); e = first(g['a_alarm'], lambda v: v == 1, t)
        c = [('status bit 8 is set', at(g['a_sts'], t) & 0x100 != 0), ('release stays 0', all(v == 0 for x, v in g['a_release'] if a <= x <= e) and at(g['a_release'], a) == 0)]
        return a - 5000, e + 20000, c, 'APB access to alarm %.1f ns' % ns(t - a)
    def w35(g):
        f = first(g['a_x_adr'], lambda v: v == 1); t = first(g['a_alarm'], lambda v: v == 2, f); e = first(g['a_alarm'], lambda v: v == 1, t)
        return f - 5000, e + 20000, [('only status bit 0 is set', at(g['a_sts'], t) == 1), ('no alarm before the wrong code', all(v != 2 for x, v in g['a_alarm'] if x < f and x > 200000))], 'wrong code to alarm %.1f ns' % ns(t - f)
    def w35c(g):
        f = first(g['t_copy'], lambda v: v == 1); t = first(g['a_alarm'], lambda v: v == 2, f); r = first(g['a_release'], lambda v: v == 1, f); e = first(g['a_alarm'], lambda v: v == 1, t)
        return f - 5000, e + 20000, [('only status bit 1 is set', at(g['a_sts'], t) == 2), ('release is 1 within 10 ns of the alarm (the bus is idle, so the pads were not driven before)', r <= t + 10000)], 'difference to alarm %.1f ns' % ns(t - f)
    def w36(g):
        f = first(g['t_que'], lambda v: v == 1); t = first(g['a_sts'], lambda v: v & 0x200 != 0, f); e = t + 60000
        return f - 5000, e, [('no alarm and no status bit 2', at(g['a_alarm'], e) == 1 and at(g['a_sts'], e) & 4 == 0), ('one corrected word is counted', at(g['a_cor_cnt'], e) == 1)], 'wrong stored bit to event %.1f ns' % ns(t - f)
    def w36b(g):
        t = first(g['a_alarm'], lambda v: v == 2); f = last_before(g['t_que'], lambda v: v == 1, t)
        return f - 5000, t + 60000, [('status bit 2 is set', at(g['a_sts'], t) & 4 != 0), ('the stop is 1 after the alarm', at(g['a_stop'], t + 10000) == 1)], 'two wrong stored bits to alarm %.1f ns' % ns(t - f)
    def w37(g):
        f = first(g['t_sda_low'], lambda v: v == 1); t = first(g['a_alarm'], lambda v: v == 2, f); r = first(g['a_release'], lambda v: v == 1, f)
        return f - 200000, t + 60000, [('status bit 6 is set', at(g['a_sts'], t) & 0x40 != 0), ('both output enables are 0 within 10 ns of the release', at(g['a_scl_oe'], r + 10000) == 0 and at(g['a_sda_oe'], r + 10000) == 0)], 'SDA held at 0 to alarm %.1f ns' % ns(t - f)
    def w37b(g):
        ok = [x for x in edges(g['t_scl_low'], 1) if at(g['a_sts'], first(g['a_alarm'] + [(1 << 60, 2)], lambda v: v == 2, x)) & 0x80]; f = ok[0]; t = first(g['a_alarm'], lambda v: v == 2, f)
        n = at(g['a_wdg1'], t); return f - 20000, t + 60000, [('status bit 7 is set', at(g['a_sts'], t) & 0x80 != 0), ('time between 3.9 and 6.1 time bases of 1024 cycles', 3.9 * 1707 < ns(t - f) < 6.1 * 1707)], 'SCL held at 0 to alarm %.1f ns with the limit 4' % ns(t - f)
    def w38(g):
        t = first(g['a_sts'], lambda v: v & 8 != 0); q = last_before(g['a_inj'], lambda v: v == 1, t); a = last_before(g['a_psel'], lambda v: v == 1, q); e = first(g['a_alarm'], lambda v: v == 1, first(g['a_alarm'], lambda v: v == 2, a))
        return a - 5000, e + 20000, [('selected mechanism is 4', at(g['a_inj_sel'], q) == 4), ('status bit 3 and no other is set', at(g['a_sts'], t + 10000) == 8), ('the two copies stay equal: the test acts behind the comparison', all(v == 0 for x, v in g['a_dif_lck']))], 'request to status bit 3 %.1f ns' % ns(t - q)
    def w39(g):
        on = first(g['e_lines'], lambda v: v == 1); cut = edges(g['e_lines'], 0, on); a = first(g['scl'], lambda v: v == 0, on)
        al = [t for t, v in g['b_alarm'] + g['a_alarm'] if v in (0, 3, 2) and t > on]; ev = [t for t, v in g['b_evt'] if v & 0x2FF and t > on]
        x = [t for t in edges(g['scl']) if t >= a]; return a - 100000, x[36], [('no alarm of both devices in the whole test', not al), ('no error event of the target in the whole test', not ev)], 'target core clock 200 MHz; whole test %.0f us' % (g['scl'][-1][0] / 1e6)
    lines = [('Bus', 'SCL', 'scl', None), ('Bus', 'SDA', 'sda', None)]; oe = [('Pads of A', 'scl_oe', 'a_scl_oe', None), ('Pads of A', 'sda_oe', 'a_sda_oe', None)]
    return [('t34_overflow', 34, 'Queue overflow with its alarm enable: status bit 8, alarm, no release', apb + sig('a'), w34, 1),
            ('t35_apb_code', 35, 'Wrong APB address code: status bit 0 and alarm, then clear', apb + [('APB', 'wrong bit', 'a_x_adr', None), ('APB', 'address code', 'a_adr_code', hx)] + sig('a'), w35, 1),
            ('t35_reg_copy', 35, 'One bit of the register copy differs: status bit 1, alarm, release', [('Bench', 'forced bit', 't_copy', None)] + apb + sig('a') + oe, w35c, 1),
            ('t36_corrected', 36, 'One wrong stored bit in the command queue: corrected and counted, no alarm', [('Bench', 'bit changed', 't_que', None)] + sig('a') + [('Mechanism', 'corrected words', 'a_cor_cnt', hx)], w36, 1),
            ('t36_uncorrected', 36, 'Two wrong stored bits: uncorrectable event, alarm, stop', [('Bench', 'bits changed', 't_que', None)] + apb + sig('a') + [('Mechanism', 'corrected words', 'a_cor_cnt', hx)], w36b, 1),
            ('t37_sda_stuck', 37, 'SDA held at 0 during a write: pad monitor, alarm, lines released', [('Bench', 'SDA held low', 't_sda_low', None)] + lines + oe + sig('a'), w37, 1),
            ('t37_watchdog', 37, 'SCL held at 0: timer 1 of the watchdog passes the limit 4', [('Bench', 'SCL held low', 't_scl_low', None)] + lines + oe + [('Mechanism', 'timer 1', 'a_wdg1', str)] + sig('a'), w37b, 1),
            ('t38_injection', 38, 'Start-up test of the lockstep (sel 4): request, status bit 3, alarm, clear', apb + [('Request', 'sel', 'a_inj_sel', str), ('Request', 'grp', 'a_inj_grp', str), ('Request', 'state', 'a_inj', lambda v: {0: 'idle', 1: 'waits', 2: 'done', 4: 'refused'}.get(v, hx(v))), ('Mechanism', 'copies differ', 'a_dif_lck', None)] + sig('a'), w38, 1),
            ('t39_no_alarm', 39, 'Traffic with the lowest target clock (200 MHz): no event and no alarm', lines + [('Pads of B', 'sda_oe', 'b_sda_oe', None)] + sig('b'), w39, 1)]


def main():
    dumps, out = Path(sys.argv[1]), Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True); G = {}; rows, bad = [], 0
    for name, t, title, lanes, win, _ in figures():
        d = dumps / ('t%02d' % t); res = (re.findall('^RESULT.*', (d / 'run.log').read_text(errors='replace'), re.M) or ['no result'])[-1]
        if t not in G: G = {t: load(d / 'wave.vcd')}
        g = G[t]; g['APB'] = lane(lambda s, w, a: ('W ' if w else 'R ') + '%03X' % a if s else '-', g['a_psel'], g['a_pwr'], g['a_paddr'])
        a, e, cond, note = win(g); use = [x[2] for x in lanes]
        T = sorted({a} | {x for s in use for x, v in g[s] if a < x < e and v != at(g[s], x - 1)}); M = [T[0]]
        for x in T[1:]:
            if x - M[-1] >= 300: M.append(x)       # events closer than 0.3 ns share a cell
        cells = M; sample = [(cells[i + 1] if i + 1 < len(cells) else e) - 1 for i in range(len(cells))]
        groups = [{'name': 'time (ns)', 'wave': '=' * len(cells), 'data': ['%d' % round(ns(x - a)) for x in cells]}, {}]; vcd = {}
        for grp, nm, s, f in lanes:
            v = [at(g[s], x) for x in sample]; wv, data = '', []
            for i, q in enumerate(v):
                if i and q == v[i - 1]: wv += '.'
                elif f is None and not isinstance(q, str): wv += str(q)
                else: wv += '='; data.append(f(q) if f else q)
            it = {'name': nm, 'wave': wv}; it.update({'data': data} if data else {})
            x = next((x for x in groups if isinstance(x, list) and x[0] == grp), None)
            if x is None: x = [grp]; groups.append(x)
            x.append(it)
        js = {'signal': groups, 'head': {'text': 'T%02d simulated, PARA_ASIL_TARGET = 2: %s' % (t, title)}, 'foot': {'text': 'Window %.3f to %.3f us, one cell for each event, not to scale. %s.' % (a / 1e6, e / 1e6, note[0].upper() + note[1:])}, 'config': {'hscale': 2}}
        stem = 'i3c_sw_' + name; p = out / (stem + '.json')
        for h in (1, 2, 3, 4):
            js['config']['hscale'] = h; p.write_text(json.dumps(js, indent=1) + '\n', encoding='utf-8', newline='\n')
            if subprocess.run([sys.executable, str(SVG), 'check', str(p)], capture_output=True).returncode == 0: break
        r = subprocess.run([sys.executable, str(SVG), 'render', str(p), '--out', str(out / (stem + '.svg')), '--force'], capture_output=True, text=True)
        raw = [s for s in use if s != 'APB'] + (['a_psel', 'a_pen', 'a_pwr', 'a_prdy', 'a_paddr'] if 'APB' in use else []); ids = {s: 'n%d' % i for i, s in enumerate(raw)}; wd = {s: max(1, max(v for _, v in g[s]).bit_length()) for s in raw}
        fm = lambda s, v: '%d%s' % (v, ids[s]) if wd[s] == 1 else 'b%s %s' % (bin(v)[2:], ids[s]); ev = {}
        for s in raw:
            for i, (x, v) in enumerate(g[s]):
                if a < x < e and i and v != g[s][i - 1][1]: ev.setdefault(x, []).append(fm(s, v))
        (out / (stem + '.vcd')).write_text('\n'.join(['$comment test T%02d, %s $end' % (t, title), '$timescale 1ps $end', '$scope module i3c_wave $end'] + ['$var wire %d %s %s $end' % (wd[s], ids[s], s) for s in raw] + ['$upscope $end', '$enddefinitions $end', '#%d' % a, '$dumpvars'] + [fm(s, at(g[s], a)) for s in raw] + ['$end'] + ['#%d\n%s' % (x, '\n'.join(ev[x])) for x in sorted(ev)] + ['#%d' % e]) + '\n', encoding='ascii', newline='\n')
        ok = all(c for _, c in cond) and 'PASS' in res and r.returncode == 0; bad += not ok
        rows.append('| T%02d | [%s](%s.svg) | %.3f to %.3f us | %s | %s | %s |' % (t, title, stem, a / 1e6, e / 1e6, note, '; '.join('%s: %s' % (n, 'yes' if c else 'NO') for n, c in cond), res.replace('RESULT ', '')))
        print('%-18s cells %3d hscale %d %s %s | %s' % (name, len(cells), js['config']['hscale'], 'ok' if ok else 'BAD', note, r.stderr.strip()[:80] + ' ' + ', '.join(n for n, c in cond if not c)))
    (out / 'sfty_waves.md').write_text('# Waveforms of the safety tests\n\nWritten by `scripts/sftywaves.py` from the simulation dumps of T34 to T39, seed 1, `PARA_ASIL_TARGET` = 2, `PARA_MEM_TYPE` = 0. The script measures the times and the conditions in the dump; a condition that is not met makes it fail. Signal names are those of `tb/i3c_wave.sv`.\n\n| Test | Figure | Window | Measured | Conditions | Result of the run |\n|---|---|---|---|---|---|\n' + '\n'.join(rows) + '\n', encoding='utf-8', newline='\n')
    print('%d figures, %d not as expected' % (len(rows), bad)); return 1 if bad else 0


if __name__ == '__main__': sys.exit(main())
