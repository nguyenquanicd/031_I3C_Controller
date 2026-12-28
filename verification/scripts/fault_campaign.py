"""fault_campaign.py: fault injection campaign of the safety mechanisms (TEST-026, TEST-027).

  list  <netlist.json> <work folder> --asil N --count N [--seed N]   sample the faults, write fault_list.svh and faults.csv
  run   <build folder> <work folder> [--jobs N] [--part K/N]         one simulation for each fault, results.csv (finished faults are kept)
  report <work folder>                                                table for each element and mechanism, report.md

netlist.json: hierarchical design from yosys (read_slang; proc; write_json), with the registers and wires of the RTL.
Fault models: seu = one flop bit inverted for one core clock; sa0 / sa1 = one bit of a register or a wire stuck from the injection time to the end.
Classes, for the injected device: detected (event of a mechanism), indicated (error code of the protocol checks), dangerous (failed check or
changed output without any report), no effect (same outputs as the fault-free run, nothing reported). Words in the queue memories are not
sampled: test T36 covers them. Coverage = (detected + indicated) / (detected + indicated + dangerous), with the 95 % Wilson interval.
"""
import argparse, csv, json, math, os, random, re, subprocess, sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

RTL = Path(__file__).resolve().parents[2] / 'rtl'
# Device that uses the element in the workload: A is the controller, B the target; others alternate
DEV_A = ('u_ctrl_', 'fifo_cmd', 'fifo_resp', 'fifo_ibi', 'fifo_tx', 'fifo_rx'); DEV_B = ('u_tgt', 'fifo_tgt', 'u_sfty_tgt')


def element(path):
    p = path.split('.')
    names = [x for x in p if x.startswith('u_')]
    if 'u_sfty_dcls' in names: return 'copy ' + (names[1] if len(names) > 1 else 'comparators')
    f = [x for x in names if 'fifo_' in x]
    if f: return f[0].replace('u_i3c_', '') + ' control'
    return names[0] if names else 'top wiring'


LOW = {}   # lowest index of the outer range of these names


def ranges():
    """number of packed ranges of each name declared with two or more in the RTL"""
    two = {}
    for f in list(RTL.glob('*.sv')) + list(RTL.glob('csr/*.sv')):
        for m in re.finditer(r'logic\s*((?:\[[^\]]*\]\s*)+)\s*(\w+)', f.read_text(encoding='utf-8')):
            if m[1].count('[') > 1: two[f.stem, m[2]] = m[1].count('['); low = re.match(r'\[[^:\]]*:\s*(\d+)', m[1]); LOW[f.stem, m[2]] = int(low[1]) if low else 0
    return two


def owner(path):
    """module that declares the signal: the last instance of the path"""
    i = [x for x in path.split('.')[:-1] if x.startswith('u_')]
    if not i: return 'm_i3c_top'
    n = re.sub('_copy$', '', i[-1])[2:]
    for k, m in (('i3c_fifo', 'm_i3c_fifo'), ('i3c_sfty_ecc', 'm_i3c_sfty_ecc'), ('i3c_mem', 'm_i3c_mem'), ('csr', 'm_vlsit_csr_i3c')):
        if n.startswith(k): return m
    m = 'm_' + n if (RTL / ('m_%s.sv' % n)).is_file() else 'm_i3c_' + n
    if not (RTL / (m + '.sv')).is_file(): raise SystemExit('no module for ' + path)
    return m


def do_list(a):
    mods = json.load(open(a.netlist, encoding='utf-8'))['modules']; two = ranges(); pts = []
    base = lambda n: re.sub(r'^\\', '', n).split('$')[0].split('\\')[0]
    top = next(n for n in mods if base(n) == 'm_i3c_top')
    def walk(mod, path):
        m = mods[mod]; q = set()
        for c in m['cells'].values():
            if re.match(r'\$_?(a|s|al)?dff', c['type'].lower()) or 'dff' in c['type'].lower():
                q |= {b for b in c['connections'].get('Q', []) if isinstance(b, int)}
        for n, w in m['netnames'].items():
            leaf = n.split('.')[-1]
            if w.get('hide_name') or not re.match(r'(reg_|w_)', leaf) or re.search(r'unused|^reg_mem$|dummy', leaf) or re.search(r'u_dont_touch|gen_sync', n) or '[' in n: continue   # library cells: their outputs are sampled in the parent
            for i, b in enumerate(w['bits']):
                if isinstance(b, int): pts.append((path + n, i, b in q and leaf.startswith('reg_'), two.get((owner(path + n), leaf), 1)))
        for n, c in m['cells'].items():
            if c['type'] in mods and base(c['type']).startswith(('m_i3c', 'm_vlsit_csr_i3c')): walk(c['type'], path + n + '.')
    walk(top, ''); by = defaultdict(list)
    for p in pts: by[element(p[0])].append(p)
    r = random.Random(a.seed); tot = sum(len(v) for v in by.values()); rows, fid = [], 0
    print('%d signal bits, %d of them register bits' % (len(pts), sum(p[2] for p in pts)))
    for e in sorted(by):
        k = max(a.min, round(a.count * len(by[e]) / tot)); flops = [p for p in by[e] if p[2]]
        for j in range(k):
            fid += 1; kind = ('seu', 'sa0', 'sa1')[j % 3]; src = flops if kind == 'seu' and flops else by[e]; kind = kind if src is flops or kind != 'seu' else 'sa0'
            p = r.choice(src); dev = 0 if any(x in p[0] for x in DEV_A) and 'tgt' not in e else 1 if any(x in e for x in DEV_B) else fid % 2
            rows.append(dict(id=fid, element=e, model=kind, dev=dev, signal=p[0], bit=p[1], two=int(p[3]), low=LOW.get((owner(p[0]), p[0].split('.')[-1]), 0), time=r.randrange(4000, a.span)))
    w = Path(a.work); w.mkdir(parents=True, exist_ok=True)
    with open(w / 'faults.csv', 'w', newline='', encoding='utf-8') as f: c = csv.DictWriter(f, rows[0]); c.writeheader(); c.writerows(rows)
    out = ['// Generated by scripts/fault_campaign.py; do not edit', 'function automatic logic flt_seu(input int n); return n inside {%s}; endfunction' % ', '.join(str(x['id']) for x in rows if x['model'] == 'seu')]
    for x in rows:
        p = 'd[%d].dut.%s' % (x['dev'], x['signal']); one = len([1 for q in by[x['element']] if q[0] == x['signal']]) == 1
        b = x['bit']
        if not one:
            for _ in range(x['two'] - 1): e = '$bits(%s[%d])' % (p, x['low'] if _ == 0 else 0); p += '[(%s) / %s + %d]' % (b, e, x['low'] if _ == 0 else 0); b = '(%s) %% %s' % (b, e)
            p += '[%s]' % b
        v = '~' + p if x['model'] == 'seu' else "1'b" + x['model'][2]
        out.append('logic fv%d; always @(flt_on) if (fid == %d) begin if (flt_on) begin if ($bits(%s) != 1) $fatal(1, "fault is not one bit"); fv%d = %s; force %s = fv%d; end else release %s; end' % (x['id'], x['id'], p, x['id'], v, p, x['id'], p))
    (w / 'fault_list.svh').write_text('\n'.join(out) + '\n', encoding='utf-8', newline='\n'); print('%d faults in %d elements' % (len(rows), len(by)))


RE = re.compile(r'^FAULT (\d+) alarm (\d) evt (\d+) dt (-?\d+) ind (\d) bad (\d+) crc (\w+) end (\d+)', re.M)


def take(rows, n):
    """the first n faults of each element; every element is its own random sample"""
    c, out = defaultdict(int), []
    for x in rows:
        c[x['element']] += 1
        if n == 0 or c[x['element']] <= n: out.append(x)
    return out


def do_run(a):
    w = Path(a.work); rows = take(list(csv.DictReader(open(w / 'faults.csv', encoding='utf-8'))), a.per); k, n = (int(x) for x in a.part.split('/')); exe = str(Path(a.build).resolve() / 'sim.exe')
    env = dict(os.environ); env['PATH'] = os.environ.get('GXX_BIN', 'C:/msys64/ucrt64/bin') + os.pathsep + env['PATH']; res = w / ('results_%d.csv' % k); done = {r.split(',')[0] for r in res.read_text().split('\n')} if res.exists() else set()
    def one(x):
        try: o = subprocess.run([exe, '+TEST=90', '+TAIL', '+FID=%s' % x['id'], '+FTIME=%s' % x['time']], env=env, capture_output=True, text=True, timeout=a.timeout).stdout
        except subprocess.TimeoutExpired: o = ''
        m = RE.search(o); return ','.join(m.groups()) if m else '%s,time-out' % x['id']
    todo = [x for x in ([dict(id='0', time='0')] + rows) if x['id'] not in done and int(x['id']) % n == k % n]
    with ThreadPoolExecutor(a.jobs) as ex, open(res, 'a', encoding='utf-8') as f:
        for r in ex.map(one, todo): f.write(r + '\n'); f.flush()
    print('part %s: %d runs' % (a.part, len(todo)))


def wilson(k, n):
    if n == 0: return (0.0, 1.0)
    z, p = 1.96, k / n; c = p + z * z / (2 * n); d = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)); return ((c - d) / (1 + z * z / n), (c + d) / (1 + z * z / n))


def do_report(a):
    w = Path(a.work); rows = take(list(csv.DictReader(open(w / 'faults.csv', encoding='utf-8'))), a.per); R = {}
    for f in w.glob('results_*.csv'):
        for l in f.read_text(encoding='utf-8').split('\n'):
            if l: R[l.split(',')[0]] = l.split(',')
    if '0' not in R or len(R['0']) < 8: print('no fault-free run'); return 2
    g = R['0']; print('fault-free run: alarm %s, failed checks %s' % (g[1], g[5])); T = defaultdict(lambda: defaultdict(int)); out, dts, mech = [], [], defaultdict(int)
    for x in rows:
        r = R.get(x['id']); e = x['element']
        if r is None: c = 'missing'
        elif len(r) < 8: c = 'time-out'
        elif int(r[2][3:], 2): c = 'detected'; dts.append(int(r[3])); mech[int(math.log2(int(r[2][3:], 2) & -int(r[2][3:], 2)))] += 1
        elif r[4] == '2': c = 'detected'; mech['read code'] += 1   # SM-03: the code comes from the copy, the host compares it
        elif r[4] == '1': c = 'indicated'
        elif r[5] != g[5] or r[6] != g[6]: c = 'dangerous'
        else: c = 'no effect'
        T[e][c] += 1; T[e][x['model']] += 1; T['all'][c] += 1; out.append(dict(x, result=c, events=r[2] if r and len(r) > 7 else '', dt=r[3] if r and len(r) > 7 else '', bad=r[5] if r and len(r) > 7 else ''))
    with open(w / 'classified.csv', 'w', newline='', encoding='utf-8') as f: c = csv.DictWriter(f, out[0]); c.writeheader(); c.writerows(out)
    L = ['| Element | Faults | Detected | Indicated | Dangerous | No effect | Time-out | Not run | Coverage | 95 % interval |', '|---|---|---|---|---|---|---|---|---|---|']
    for e in sorted(T, key=lambda z: (z == 'all', z)):
        t = T[e]; k = t['detected'] + t['indicated']; n = k + t['dangerous']; lo, hi = wilson(k, n)
        L.append('| %s | %d | %d | %d | %d | %d | %d | %d | %s | %s |' % (e, sum(t[c] for c in ('detected', 'indicated', 'dangerous', 'no effect', 'time-out', 'missing')), t['detected'], t['indicated'], t['dangerous'], t['no effect'], t['time-out'], t['missing'], '%.1f %%' % (100 * k / n) if n else '-', '%.0f to %.0f %%' % (100 * lo, 100 * hi) if n else '-'))
    dts.sort(); L += ['', 'First event by status bit: ' + ', '.join('%s: %d' % ('bit %d' % k if isinstance(k, int) else k, n) for k, n in sorted(mech.items(), key=str)), 'Time from the fault to the event: median %d ns, largest %d ns' % (dts[len(dts) // 2], dts[-1]) if dts else 'no event']
    (w / 'report.md').write_text('\n'.join(L) + '\n', encoding='utf-8'); print('\n'.join(L)); return 0


p = argparse.ArgumentParser(description=__doc__.split('\n')[0]); s = p.add_subparsers(dest='act', required=True)
q = s.add_parser('list'); q.add_argument('netlist'); q.add_argument('work'); q.add_argument('--asil', type=int); q.add_argument('--count', type=int, default=600); q.add_argument('--min', type=int, default=9); q.add_argument('--seed', type=int, default=1); q.add_argument('--span', type=int, default=90000, help='latest injection time in ns')
q = s.add_parser('run'); q.add_argument('build'); q.add_argument('work'); q.add_argument('--jobs', type=int, default=3); q.add_argument('--part', default='0/1'); q.add_argument('--timeout', type=int, default=600); q.add_argument('--per', type=int, default=0, help='only the first N faults of each element')
q = s.add_parser('report'); q.add_argument('work'); q.add_argument('--per', type=int, default=0)
a = p.parse_args(); sys.exit({'list': do_list, 'run': do_run, 'report': do_report}[a.act](a))
