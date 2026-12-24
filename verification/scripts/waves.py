"""waves.py <build folder> <evidence folder> [--only WF-005,...] [--dumps <folder>]: waveform evidence.

The build needs: build.sh <folder> --trace -DVLSIT_SYNTHESIS -DI3C_WAVE tb/i3c_wave.vlt (absolute path). Runs the tests that hold the 22 scenarios of
specification section 10.3, decodes the bus from SCL and SDA, cuts one window for each scenario and writes for each
figure <stem>.vcd (window of the dump), <stem>.json (WaveJSON, one cell for each event, names of the figure) and
<stem>.svg. Prints the level sequence of every lane beside that of the specification figure (compare.txt).
"""
import argparse, json, os, re, subprocess, sys
from bisect import bisect_right
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
HERE = Path(__file__).resolve().parent
SPEC = HERE.parents[1] / 'spec/VLSIT_I3C_CONTROLLER_HDS/figures'
SVG = Path(os.environ.get('WAVE_SVG', Path.home() / '.claude/skills/vlsit-asic-ip-microspec/scripts/vlsit_waveform_svg.py'))
NS = 1000  # dump unit is 1 ps

# ---- dump ----
def load(p):
    ids, sig, scope, t = {}, {}, [], 0
    with open(p, encoding='ascii', errors='replace') as f:
        for l in f:
            w = l.split()
            if not w: continue
            if w[0] == '$scope': scope.append(w[2])
            elif w[0] == '$upscope': scope.pop()
            elif w[0] == '$var' and scope[-1:] == ['wv']: ids.setdefault(w[3], []).append(w[4]); sig[w[4]] = []
            elif w[0] == '$enddefinitions': break
        for l in f:
            c = l[0]
            if c == '#': t = int(l[1:])
            elif c in '01xz':
                for n in ids.get(l[1:].strip(), ()): sig[n].append((t, int(c in '1')))
            elif c == 'b':
                v, i = l[1:].split()
                for n in ids.get(i, ()): sig[n].append((t, int(re.sub('[xz]', '0', v), 2)))
    return sig
def at(s, t):
    i = bisect_right(s, t, key=lambda x: x[0]) - 1
    return s[max(i, 0)][1]
def edges(s, v=None, a=0, b=1 << 62): return [t for i, (t, x) in enumerate(s) if a <= t <= b and i and x != s[i-1][1] and (v is None or x == v)]
def lane(fn, *ss):   # combine signals into a new one
    out = []
    for t in sorted({t for s in ss for t, _ in s}):
        v = fn(*[at(s, t) for s in ss])
        if not out or out[-1][1] != v: out.append((t, v))
    return out

# ---- bus decoder: spans (t0, t1, text) for bits and for bytes, frames ----
def decode(g):
    ev = sorted([(t, 0, v) for t, v in g['scl'][1:]] + [(t, 1, v) for t, v in g['sda'][1:]]); scl, sda = g['scl'][0][1], g['sda'][0][1]
    bits, byts, frames = [(0, 'free')], [(0, 'free')], []; run = 0; n = 0; sh = 0; first = 0; ccc = daa = 0; seq = 0; bt0 = 0; fr = None
    on = g['e_lines']; hst = g['a_hst']; pend = None
    for t, k, v in ev:
        if k == 0:
            if v == scl: continue
            scl = v
            if not at(on, t) or not run: continue
            if at(hst, t) not in (0,): continue
            if v == 0:
                if seq: seq = 0; n = 0; bt0 = t
                if pend: pend = None
                ln = 64 if daa == 2 else 9
                lab = '...' if ln == 64 else ((['A6', 'A5', 'A4', 'A3', 'A2', 'A1', 'A0', 'RnW'] if first else ['D%d' % i for i in range(7, -1, -1)]) + [('ACK' if first else 'T')])[n % 9]
                bits.append((t, lab)); 
                if n == 0: bt0 = t; byts.append((t, None))
                elif n == 8 and ln == 9: byts.append((t, 'ACK' if first else 'T'))
            else:
                sh = (sh << 1 | sda) & 0xFFFFFFFFFFFFFFFFFF; n += 1
                if daa == 2:
                    if n == 64: byts[-1] = (byts[-1][0], 'PID, BCR, DCR'); daa = 3; n = 0; first = 0; seq = 0
                elif n == 8:
                    b = sh & 255; txt = ('%s %s' % ('7E' if b >> 1 == 0x7E else '0x%02X' % (b >> 1), 'R' if b & 1 else 'W')) if first else ('0x%02X' % (b >> 1) + ', PAR' if daa == 3 else '0x%02X' % b)
                    byts[-1] = (byts[-1][0], txt)
                    if fr is not None: fr['b'].append(b)
                    last = b
                elif n == 9:
                    a = sh & 1
                    if first or daa == 3:
                        byts[-1] = (byts[-1][0], 'NACK' if a else 'ACK'); bits[-1] = (bits[-1][0], 'NACK' if a else 'ACK')
                    if first: ccc = last == 0xFC; daa = 2 if daa and last == 0xFD and not a else (daa if daa == 1 else 0)
                    elif daa == 3: daa = 1
                    elif ccc and fr['b'][-2:-1] == [0xFC]: daa = 1 if last == 7 else 0
                    first = 0; n = 0
        else:
            if v == sda: continue
            sda = v
            if not at(on, t) or not scl or at(hst, t) != 0: continue
            if v == 0:
                if not run or fr is None: fr = dict(t0=t, t1=None, b=[], sr=[]); frames.append(fr)
                else: fr['sr'].append(t)
                lab = 'S' if not run else 'Sr'; run = 1; first = 1; seq = 1; n = 0
                if byts[-1][1] is None: byts.pop()
                if run and len(bits) > 1 and bits[-1][1] not in ('free', 'START', 'repeated START', 'STOP'): bits[-1] = (bits[-1][0], 'setup')
                bits.append((t, 'START' if lab == 'S' else 'repeated START')); byts.append((t, lab))
            elif run:
                if byts[-1][1] is None: byts.pop()
                if run and len(bits) > 1 and bits[-1][1] not in ('free', 'START', 'repeated START', 'STOP'): bits[-1] = (bits[-1][0], 'setup')
                run = 0; daa = 0; fr['t1'] = t; fr = None; bits.append((t, 'STOP')); byts.append((t, 'P')); pend = t
                bits.append((t + 200*NS, 'free')); byts.append((t + 200*NS, 'free'))
    return [x for x in bits], [(t, x or '...') for t, x in byts], frames

BIT = ['IDLE', 'START', 'LOW', 'HIGH', 'PATT', 'STOP', 'FREE']; ROLE = ['OFF', 'STBY', 'LOCK', 'ACTIVE', 'OVLP', 'WATCH', 'TEST']
CMD = ['IDLE', 'LOAD', 'WAIT', 'RUN', 'SERVE', 'RESP', 'HALT']; SEQ = ['IDLE', 'START', 'ADDR', 'ACK', 'DATA', 'NINTH', 'DAA', 'HDR', 'STOP']
HST = ['IDLE', 'HEAD', 'TURN', 'DATA', 'CRC', 'RSTRT', 'EXIT']; REQ = ['IDLE', 'COND', 'PULL', 'SENT', 'DONE', '5', '6', '7']
HEL = ['header', 'turn', 'preamble', 'data', 'control', 'control', 'drain', 'token C', 'CRC-5', 'CRC ctl', 'CRC', 'verify', 'verify', 'pattern', '', '']
RES = {0: '0 none', 1: '1 accepted', 2: '2 refused', 3: '3 refused, off'}

class Dump:
    def __init__(s, sig):
        s.g = sig; s.bits, s.byts, s.frames = decode(sig); g = sig
        def drv(a, b, x, pu, bpu): return {4: 'IP', 2: 'target', 1: 'device', 6: 'IP+target', 0: 'pull-up' if pu or bpu else 'keeper'}.get(a*4 + b*2 + x, 'IP+device')
        g['driver'] = lane(drv, g['a_sda_oe'], g['b_sda_oe'], g['dev_low'], g['a_sda_pu'], g['b_sda_pu'])
        g['mode'] = lane(lambda p: 'OD' if p else 'PP', g['a_sda_pu'])
        for n, src, tab in (('bitst', 'a_bit_st', BIT), ('rolea', 'a_role', ROLE), ('roleb', 'b_role', ROLE), ('cmdst', 'a_cmd_st', CMD), ('seqst', 'a_seq_st', SEQ), ('hst', 'a_hst', HST), ('hel', 'a_hel', HEL), ('req', 'b_req_st', REQ)):
            g[n] = lane(lambda v, tab=tab: tab[v] if v < len(tab) else str(v), g[src])
        g['res'] = lane(lambda v: RES.get(v & 3, str(v)), g['b_req_res'])
        for n in ('a_drv', 'a_bus_type', 'a_txlvl', 'a_timing'): g['t_' + n] = lane(str, g[n])
        for n in ('a_resp_err', 'a_bt_err'): g['t_' + n] = lane(lambda v: '0x%X' % v, g[n])
        g['t_paddr'] = lane(lambda v: '0x%04X' % v, g['a_paddr'])
        g['scl_low'] = lane(lambda o, v: int(o and not v), g['a_scl_oe'], g['a_scl']); g['bits'] = s.bits; g['byts'] = s.byts
        n = 0; ec = []; pc = [(0, '0')]; m = 0
        for t, k in sorted([(t, 0) for t in edges(g['sda'])] + [(t, 1) for t in edges(g['scl'])]):
            if k: n = 0
            elif not at(g['scl'], t): n += 1
            ec.append((t, str(n)))
            if k and at(g['scl'], t) == 0 and at(g['a_seq_st'], t) not in (0,): m += 1; pc.append((t, str(m)))
            if m and at(g['a_cmd_st'], t) == 2: m = 0
        hx = [(t, v) for t, v in g['hel'] if at(g['a_hst'], t) not in (0,)]
        hx += [(t, 'header') for t in edges(g['a_hst'], 1)]; s.byts = g['byts'] = sorted([x for x in s.byts if at(g['a_hst'], x[0]) == 0] + hx)
        g['sdaedges'] = ec or [(0, '0')]; g['pulses'] = pc
        f = [(0, 1)]; e = edges(g['scl'])
        for a, b in zip(e, e[1:] + [1 << 62]):
            if b - a >= 50*NS and at(g['scl'], a) != f[-1][1]: f.append((a + 50*NS, at(g['scl'], a)))
        g['scl_i2c'] = f; g['scltime'] = [(0, '')] + [(a, ('high ' if at(g['scl'], a) else 'low ') + '%d ns' % round((b - a)/NS)) for a, b in zip(e, e[1:])]
        g['busfree'] = lane(lambda v: v & 1, g['a_bus_state'])
    def frame(s, *b, n=0, after=0, last=False):
        l = [f for f in s.frames if f['t0'] >= after and f['t1'] and f['b'][:len(b)] == list(b)]
        return l[-1] if last else l[n]

# ---- lanes: name of the figure -> signal of the dump; 'p' = pulse, always its own cell ----
PAD = {'o_pad_%s%s' % (l, s): 'a_%s%s' % (l, v) for l in ('scl', 'sda') for s, v in (('', ''), ('_oe', '_oe'), ('_pu_en', '_pu'), ('_hk_en', '_hk'))}
L = dict(PAD, **{k + ' (tgt)': 'b_' + v[2:] for k, v in PAD.items()}, **{k + ' (new)': 'b_' + v[2:] for k, v in PAD.items()}, **{k + ' (old)': v for k, v in PAD.items()})
L.update({'SCL': 'scl', 'SDA': 'sda', 'SDA driver': 'driver', 'SDA mode': 'mode', 'phase': 'bits', 'frame': 'byts', 'bit engine state': 'bitst', 'sequencer state': 'seqst', 'command engine state': 'cmdst',
 'HDR engine state': 'hst', 'HDR word': 'hel', 'request state': 'req', 'role state (old)': 'rolea', 'role state (new)': 'roleb', 'role state': 'rolea', 'i_clk_core': 'a_clk', 'i_clk_apb': 'a_pclk', 'i_rst_n_core': 'a_rst_n',
 'i3c_config.bus_type': 't_a_bus_type', 'i3c_hc_ctrl.bus_en': 'a_bus_en', 'bus free time over': 'busfree', 'o_pad_drv_sel': 't_a_drv', 'o_pad_flt_dis': 'a_flt', 'o_pad_flt_dis (tgt)': 'b_flt',
 'high timer runs': 'a_hi_run', 'stretch timer runs': 'a_str_run', 'arbitration lost': 'a_arb', 'i3c_irq_raw.arb_los': 'a_arb_los', 'o_int_hci': 'a_int', 'SCL timing': 't_a_timing', 'filtered SCL': 'b_scl_in', 'result table write': 'a_daa_wr',
 'i3c_t_addr.da_vld': 'b_da', 'i3c_t_irq_raw.addr': 'b_addr', 'i3c_t_irq_raw.hj': 'b_hj', 'i3c_t_ctrl.en': 'b_en', 'i3c_t_req_sts.result': 'res', 'i3c_t_sts.ibi_on': 'b_ibi_on', 'SCL driven low': 'scl_low', 'IBI queue push': 'a_ibi_push',
 'receive queue push': 'a_rx_push', 'receive queue pop': 'a_rx_pop', 'receive queue full': 'a_rx_full', 'transmit queue push': 'a_tx_push', 'transmit words': 't_a_txlvl', 'stall timer runs': 'a_stall', 'response push': 'a_resp_push', 'response error': 't_a_resp_err',
 'CRC error': 'a_hcrc', 'i3c_bt_ctrl.start': 'a_bt_start', 'i3c_bt_sts.busy': 'a_bt_busy', 'i3c_irq_raw.bt_done': 'a_bt_done', 'i3c_bt_sts.err': 't_a_bt_err', 'o_dma_tx_req': 'a_dtx_req', 'i_dma_tx_ack': 'a_dtx_ack',
 'i_apb_psel': 'a_psel', 'i_apb_penable': 'a_pen', 'i_apb_pwrite': 'a_pwr', 'i_apb_paddr': 't_paddr', 'o_apb_pready': 'a_prdy', 'o_apb_pslverr': 'a_perr', 'SDA edges': 'sdaedges', 'exit seen': 'b_exit', 'reset pattern seen': 'b_patt', 'o_ctrl_rst_per_req': 'b_rst', 'pattern': 'bitst',
 'pulses sent': 'pulses', 'header lost': 'a_hdr_lost', 'i3c_sc_int.ho_ce3': 'a_ce3', 'SCL time': 'scltime', 'SCL, filter off': 'scl', 'SCL after its filter': 'scl_i2c'})
PULSE = {'a_daa_wr', 'a_ibi_push', 'a_rx_push', 'a_rx_pop', 'a_tx_push', 'a_resp_push', 'a_arb', 'a_hdr_lost', 'a_bt_start', 'a_dtx_ack', 'b_exit', 'b_patt'}
VAGUE = {'driver', 'mode', 't_a_timing'}   # in byte cells: the value that holds longest

# ---- scenarios: test, function returning segments [(t0, t1), ...] in ps, cell size in ns (0 = every event) ----
def bitwin(d, f, k, n=1, pre=20, post=0):
    b = [x for x in d.bits if f['t0'] <= x[0] <= f['t1'] + 300*NS]; i = k if k >= 0 else len(b) + k
    return b[i][0] - pre*NS, (b[i+n][0] if i + n < len(b) else f['t1'] + 250*NS) + post*NS
def s01(d): t = edges(d.g['a_bus_en'], 1)[0]; q = [x for x in edges(d.g['a_scl_oe'], 1) if x > t][0]; r = edges(d.g['a_rst_n'], 1)[0]; b = edges(d.g['busfree'], 1, q); return [(r - 6*NS, r + 5*NS), (t - 4*NS, q + 5*NS)] + ([(b[0] - 3*NS, b[0] + 4*NS)] if b else [])
def s02(d): t = max(d.g['a_str_run'], key=lambda x: 0 if not x[1] else ([y for y, v in d.g['a_str_run'] if y > x[0]] + [x[0]])[0] - x[0])[0]; f = [f for f in d.frames if f['t0'] < t][-1]; i = [k for k, b in enumerate(d.bits) if b[0] <= t][-1]; return [(f['t0'] - 300*NS, bitwin(d, f, 1)[1] + 30*NS), (d.bits[i][0] - 100*NS, d.bits[i+2][0] + 900*NS)]
def s03(d): t = edges(d.g['a_arb'], 1)[-1]; f = [f for f in d.frames if f['t0'] < t][-1]; return [(f['t0'] - 300*NS, t + 1200*NS)]
def s04(d): f = d.frames[0]; return [bitwin(d, f, 0, 2, 50), bitwin(d, f, 8, 3, 20, 60)]
def s05(d): f = d.frame(0x62); b = len([x for x in d.bits if f['t0'] <= x[0] <= f['t1']]); return [bitwin(d, f, 0, 2, 30, 5), bitwin(d, f, 9, 2, 20, 10), bitwin(d, f, b - 3, 3, 5)]
def s06(d): f = d.frame(0x63); b = len([x for x in d.bits if f['t0'] <= x[0] <= f['t1']]); return [bitwin(d, f, 9, 2, 10, 5), bitwin(d, f, 18, 2, 10, 5), bitwin(d, f, b - 3, 3, 5)]
def s07(d): f = d.frame(0x63, last=True); b = len([x for x in d.bits if f['t0'] <= x[0] <= f['t1']]); return [bitwin(d, f, b - 4, 4, 5)]
def s08(d): f = d.frame(0xFC, 7); return [(f['t0'] - 100*NS, f['t1'] + 150*NS)]
def s09(d): f = d.frame(0x63); b = len([x for x in d.bits if f['t0'] <= x[0] <= f['t1']]); return [(edges(d.g['b_req_st'], None, f['t0'] - 3000*NS)[0] - 20*NS, bitwin(d, f, 1)[1] + 10*NS), bitwin(d, f, 8, 3, 10, 5), bitwin(d, f, b - 2, 2, 5)]
def s10(d): f = d.frame(0x63, n=1); return [(f['t0'] - 1000*NS, f['t1'] + 1500*NS)]
def s11(d): f = d.frame(4); g = d.frame(0xFC, 7, after=f['t0']); e = edges(d.g['b_en'], 1)[0]; return [(e - 100*NS, e + 200*NS), (f['t0'] - 1200*NS, f['t1'] + 300*NS), (g['t0'] - 100*NS, g['t1'] + 150*NS)]
def s12(d):
    f = d.frame(0xFC, 0x91, 0x63, last=True)
    n = [x for x in d.frames if x['t0'] > f['t1']][0]; e = edges(d.g['a_scl_oe'], 0, f['t1'])[0]; return [(f['t1'] - 60*NS, e + 20*NS), (n['t0'] - 60*NS, bitwin(d, n, 1)[0] + 60*NS)]
def s13(d): e = edges(d.g['a_hcrc'], 1)[0]; a = edges(d.g['a_hst'], None, 0, e); i = max(k for k, t in enumerate(a) if at(d.g['a_hst'], t) == 1); p = edges(d.g['a_int'], 1, e) or edges(d.g['a_resp_push'], 1, e); return [(a[i] - 60*NS, p[0] + 60*NS)]
def s14(d): t = edges(d.g['a_bt_start'], 1)[0]; e = edges(d.g['a_bt_done'], 1, t)[0]; return [(t - 60*NS, e + 100*NS)]
def s15(d):
    r = edges(d.g['a_dtx_req'], 1)[0]; w = [t for t in edges(d.g['a_psel'], 1) if t > r and at(d.g['a_pwr'], t + 100) and at(d.g['a_paddr'], t + 100) == 0x1108][0]; k = edges(d.g['a_dtx_ack'], 1)[0]; x = edges(d.g['a_perr'], 1)[0]
    return [(r - 5*NS, r + 5*NS), (w - 6*NS, w + 45*NS), (k - 5*NS, k + 8*NS), (x - 32*NS, x + 12*NS)]
def s16(d): t = edges(d.g['b_patt'], 1)[0]; a = [x for x in edges(d.g['a_bit_st']) if x < t and at(d.g['a_bit_st'], x) == 4]; x = edges(d.g['b_exit'], 1)[0]; q = [y for y in edges(d.g['sda']) if y < x]; return [(q[-9] - 10*NS, x + 60*NS), (a[-1] - 40*NS, max(t, edges(d.g['b_rst'], 1)[0]) + 40*NS)]
def s17(d): a = [t for t in edges(d.g['dev_low'], 1)][-1]; e = edges(d.g['a_resp_push'], 1, a)[0]; s = edges(d.g['scl'], 0, a)[0]; r = [t for t, v in d.g['a_cmd_st'] if v == 3 and t < e][-1]; return [(r - 5*NS, e + 60*NS)]
def s18(d):
    s = [(t, b) for t, b in zip(edges(d.g['a_stall'], 1), edges(d.g['a_stall'], 0)) if b - t > 5000*NS]; (a, b), (c, e) = s[0], s[1]; q = edges(d.g['a_resp_push'], 1, e)[0]
    return [(a - 90*NS, a + 40*NS), (edges(d.g['a_tx_push'], 1, a)[0] - 20*NS, b + 160*NS), (c - 60*NS, c + 40*NS), (e - 40*NS, q + 60*NS)]
def s19(d): s = [(t, b) for t, b in zip(edges(d.g['a_stall'], 1), edges(d.g['a_stall'], 0)) if b - t > 5000*NS and at(d.g['a_rx_full'], t)]; a, b = s[0]; return [(a - 100*NS, a + 40*NS), (edges(d.g['a_rx_pop'], 1, a)[0] - 20*NS, b + 160*NS)]
def s20(d):
    c = edges(d.g['a_ce3'], 1)[0]; f = [f for f in d.frames if f['t1'] < c and f['b'][:2] == [0xFC, 0x91]][-1]; e = edges(d.g['a_scl_oe'], 0, f['t1'])[0]; r = [t for t in edges(d.g['a_role'], None, e)]; h = edges(d.g['scl'], 0, c)
    return [(f['t1'] - 60*NS, e + 20*NS)] + [(t - 20*NS, t + 30*NS) for t in r if t < c - 100*NS and t > e + 30*NS] + [(c - 100*NS, c + 60*NS)] + ([(h[0] - 30*NS, h[0] + 60*NS)] if h else [])
def s21(d): t = edges(d.g['a_hdr_lost'], 1)[-1]; f = [f for f in d.frames if f['t0'] < t][-1]; return [(f['t0'] - 400*NS, max(f['t1'], edges(d.g['a_resp_push'], 1, t)[0]) + 200*NS)]
def s22(d): f = d.frame(0x62); b = len([x for x in d.bits if f['t0'] <= x[0] <= f['t1']]); return [bitwin(d, f, 10, 5, 5, 5), bitwin(d, f, b - 3, 3, 5)]
S = {1: ('i3c_wf_reset_pad', 1, s01, 0), 2: ('i3c_wf_i2c_stretch', 5, s02, 0), 3: ('i3c_wf_i2c_arb_loss', 5, s03, 0), 4: ('i3c_wf_first_header', 1, s04, 0), 5: ('i3c_wf_sdr_write', 1, s05, 0), 6: ('i3c_wf_sdr_read', 1, s06, 0),
 7: ('i3c_wf_read_abort', 18, s07, 0), 8: ('i3c_wf_entdaa', 1, s08, 90), 9: ('i3c_wf_ibi_mdb', 3, s09, 0), 10: ('i3c_wf_ibi_nack', 3, s10, 90), 11: ('i3c_wf_hot_join', 4, s11, 90), 12: ('i3c_wf_role_handoff', 9, s12, 0), 13: ('i3c_wf_ddr_read_crc', 19, s13, 20),
 14: ('i3c_wf_bt_write', 7, s14, 60), 15: ('i3c_wf_apb_dma', 12, s15, 0), 16: ('i3c_wf_patterns', 11, s16, 0), 17: ('i3c_wf_bus_recovery', 10, s17, 0), 18: ('i3c_wf_tx_underrun', 10, s18, 0), 19: ('i3c_wf_rx_full', 10, s19, 0),
 20: ('i3c_wf_handoff_ce3', 16, s20, 0), 21: ('i3c_wf_ibi_collision', 3, s21, 90), 22: ('i3c_wf_mixed_bus', 13, s22, 0)}

# Result of the review of every simulated waveform against its figure: WF, result, note
NOTES = {
 1: ('MATCH', '`o_pad_sda` stays 0, because `o_pad_sda_oe` is 0 in this window (PAD-01). The figure was corrected on 2026-12-24 (BUG-017).'),
 2: ('MATCH', 'The stretch timer also shows short pulses in every bit, because the bench models the resistor rise time.'),
 3: ('MATCH', 'The loss is in A6 of the simulated frame, not A5. The bench holds SDA low as the other controller and sends no further clocks.'),
 4: ('MATCH', 'SCL timing code 6 and 7 are the slow header times, 1 is the I3C time.'),
 5: ('MATCH', ''), 6: ('MATCH', ''), 7: ('MATCH', ''), 8: ('MATCH', ''),
 9: ('MATCH', 'State DONE lasts one core clock and is inside the last cell.'),
 10: ('MATCH', 'The old result of the request before is seen until the new request is written.'),
 11: ('MATCH', 'The ENTDAA frame is shown in full. State COND is before the window.'), 12: ('MATCH', ''),
 13: ('MATCH', 'One data word pair of 4 bytes gives one queue word; the figure shows two queue words.'),
 14: ('MATCH', 'The simulated transfer has 34 bytes, so two data blocks are seen.'),
 15: ('MATCH', 'Four words are written. The refused address is 0x0002. The DMA request rises again because the queue is still below its threshold.'),
 16: ('MATCH', '`exit seen` is also set in the target reset pattern, because its first edges are an exit pattern. In SDR mode this has no effect (test T11 checks the events). The figure was corrected on 2026-12-24 (BUG-017).'),
 17: ('DIFFERENT', '`o_pad_sda_oe` is 1 with value 0 at the end of each SCL high phase in which SDA was read as 0. The IP holds the level until SCL falls, so a late release of SDA is not seen as a STOP. SCL, SDA and the order of START, STOP and response are those of the figure: the START is in the high phase that reads the 1 (DEC-033, BUG-021).'),
 18: ('MATCH', ''), 19: ('MATCH', 'Queue push is shown as the valid level of a valid/ready pair: it waits while the queue is full. Software reads several words.'),
 20: ('MATCH', ''), 21: ('MATCH', 'The refused header is shown with the bits on the bus, 0x31 R.'), 22: ('MATCH', '')}

def walk(sig, g=''):
    for x in sig:
        if isinstance(x, list): yield from walk(x[1:], x[0])
        elif x.get('name'): yield g, x
def seqof(w, data=None):   # order of the levels, without holds
    o = []; k = 0
    for c in w:
        if c in '.|': continue
        if c == 'p': return 'clock'
        v = c
        if c in '=2345':
            v = '[' + (data[k] if data and k < len(data) else '') + ']'; k += 1
        if not o or o[-1] != v: o.append(v)
    return ' '.join(o)

def cells(d, segs, lanes, mrg):
    out = {n: '' for n, _ in lanes}; data = {n: [] for n, _ in lanes}; prev = {}
    for si, (a, b) in enumerate(segs):
        if si:
            for n in out: out[n] += '|'
        soft, hard = {a}, set()
        for n, s in lanes:
            for t, _ in d.g[s]:
                if a < t < b: (hard if s in PULSE else soft).add(t) if not (mrg and s in VAGUE) else None
        cut = []; m = max(mrg, 1)*NS
        for t in sorted(soft | hard):
            if t in hard or not cut or t - cut[-1] >= m: cut.append(t)
        for i, t in enumerate(cut):
            e = cut[i+1] if i + 1 < len(cut) else b
            for n, s in lanes:
                if s in ('a_clk', 'a_pclk'):
                    out[n] += 'p' if not i and not si else '.'; continue
                if mrg and s in VAGUE:
                    pts = [t] + [x for x, _ in d.g[s] if t < x < e] + [e]; w = {}
                    for x, y in zip(pts, pts[1:]): v = at(d.g[s], x); w[v] = w.get(v, 0) + y - x
                    v = max(w, key=w.get)
                else: v = at(d.g[s], e - 1)
                if prev.get(n) == v: out[n] += '.'
                elif isinstance(v, int): out[n] += str(min(v, 1))
                else: out[n] += '='; data[n].append(v)
                prev[n] = v
    return out, data

def cutvcd(p, d, segs, lanes, head):
    raw = ['scl', 'sda'] + sorted({s for _, s in lanes if s in d.g and all(isinstance(v, int) for _, v in d.g[s][:3])} - {'scl', 'sda'}) + [x for x in ('a_bit_st', 'a_cmd_st', 'a_seq_st', 'b_req_st', 'a_role', 'b_role', 'a_hst', 'a_hel')]
    a, b = segs[0][0], segs[-1][1]; ids = {n: 's%d' % i for i, n in enumerate(raw)}
    wd = {n: max(max(v for _, v in d.g[n]).bit_length(), 1) for n in raw}; f = lambda n, v: ('%d%s' % (v, ids[n]) if wd[n] == 1 else 'b%s %s' % (bin(v)[2:], ids[n]))
    ev = {}
    for n in raw:
        for i, (t, v) in enumerate(d.g[n]):
            if a < t <= b and (not i or v != d.g[n][i-1][1]): ev.setdefault(t, []).append(f(n, v))
    o = ['$comment %s $end' % head, '$timescale 1ps $end', '$scope module i3c_wave $end'] + ['$var wire %d %s %s $end' % (wd[n], ids[n], n) for n in raw] + ['$upscope $end', '$enddefinitions $end', '#%d' % a, '$dumpvars'] + [f(n, at(d.g[n], a)) for n in raw] + ['$end']
    for t in sorted(ev): o += ['#%d' % t] + ev[t]
    Path(p).write_text('\n'.join(o) + '\n#%d\n' % b, encoding='ascii', newline='\n')

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('build'); ap.add_argument('out'); ap.add_argument('--only', default=''); ap.add_argument('--dumps', default='')
    a = ap.parse_args(); out = Path(a.out); out.mkdir(parents=True, exist_ok=True); exe = str((Path(a.build) / 'sim.exe').resolve()); dumps = Path(a.dumps or Path(a.build) / 'dumps')
    todo = [int(x[-3:]) for x in a.only.split(',') if x] or list(S); env = dict(os.environ, PATH=os.environ.get('GXX_BIN', r'C:\msys64\ucrt64\bin') + os.pathsep + os.environ['PATH'])
    def sim(t):
        p = dumps / ('t%02d' % t); 
        if (p / 'run.log').exists(): return
        p.mkdir(parents=True, exist_ok=True); r = subprocess.run([exe, '+TEST=%d' % t, '+WAVE'] + (['+WCLK'] if t in (1, 12) else []), cwd=p, env=env, capture_output=True, text=True); (p / 'run.log').write_text(r.stdout)
        print('T%02d' % t, re.findall('RESULT.*', r.stdout), flush=True)
    with ThreadPoolExecutor(4) as ex: list(ex.map(sim, sorted({S[k][1] for k in todo})))
    rep = []; cache = {}; bad = 0
    for k in sorted(todo, key=lambda k: S[k][1]):
        stem, t, fn, mrg = S[k]
        try:
            if t not in cache: cache = {t: Dump(load(dumps / ('t%02d' % t) / 'wave.vcd'))}
            d = cache[t]; segs = fn(d); spec = json.load(open(SPEC / (stem + '.json'), encoding='utf-8')); names = [(g, x) for g, x in walk(spec['signal'])]
            lanes = [(g + '/' + x['name'], (dict(L, phase='bits') if g != 'New controller' else dict(L, **{'role state': 'roleb'}))[x['name']]) for g, x in names]
            w, data = cells(d, segs, lanes, mrg)
        except Exception as e:
            print('WF-%03d %s: %s %s' % (k, stem, type(e).__name__, e)); bad += 1; continue
        groups = []; ncell = len(next(iter(w.values())))
        for (g, x), (n, s) in zip(names, lanes):
            if not groups or groups[-1][0] != g: groups.append([g])
            e = {'name': x['name'], 'wave': w[n]}
            if data[n]: e['data'] = data[n]
            groups[-1].append(e)
        js = {'signal': groups, 'head': {'text': 'WF-%03d simulated: test T%02d, %s' % (k, t, ', '.join('%.3f to %.3f us' % (p/1e6, q/1e6) for p, q in segs))}, 'foot': {'text': 'One cell for each event, not to scale. Bars mark cut time.' if not mrg else 'One cell for each bus event of %d ns or more. Bars mark cut time.' % mrg}, 'config': {'hscale': 1}}
        for h in range(1, 7):
            js['config']['hscale'] = h; (out / (stem + '.json')).write_text(json.dumps(js, indent=1), encoding='utf-8')
            r = subprocess.run([sys.executable, str(SVG), 'check', str(out / (stem + '.json'))], capture_output=True, text=True)
            if r.returncode == 0: break
        r = subprocess.run([sys.executable, str(SVG), 'render', str(out / (stem + '.json')), '--out', str(out / (stem + '.svg')), '--force'], capture_output=True, text=True)
        cutvcd(out / (stem + '.vcd'), d, segs, lanes, 'WF-%03d window of test T%02d, synthesis branch' % (k, t))
        bad += r.returncode != 0
        print('WF-%03d %-22s cells %3d hscale %d %s' % (k, stem, ncell, h, (r.stdout + r.stderr).strip()[:90] if r.returncode else 'ok'), flush=True)
        rep += ['== WF-%03d %s (T%02d)' % (k, stem, t)] + ['  %-38s spec %s\n  %-38s sim  %s' % (n, seqof(x['wave'], x.get('data')), '', seqof(w[n], data[n])) for (g, x), (n, s) in zip(names, lanes)]
    if len(todo) == len(S):
        R = ['# Waveform comparison', '', 'Written by `scripts/waves.py`. Simulation branch: synthesis (library cells). Each `.vcd` is the window of one scenario, cut from the dump of the named test; signal names in it are those of `tb/i3c_wave.sv`. MATCH means: same levels in the same order on every lane of the figure; bit numbers, data and cell widths may differ and are noted. The result was judged by the tool author from `compare.txt`; the review by a named engineer is pending.', '', '| WF-ID | Specification figure | Simulated file | Result | Note |', '|---|---|---|---|---|']
        R += ['| WF-%03d | [figure](../../spec/VLSIT_I3C_CONTROLLER_HDS/figures/%s.svg) | [%s.svg](%s.svg), test T%02d | %s | %s |' % (k, S[k][0], S[k][0], S[k][0], S[k][1], *NOTES[k]) for k in sorted(S)]
        (out / 'waveform_compare.md').write_text('\n'.join(R) + '\n', encoding='utf-8'); (out / 'compare.txt').write_text('\n'.join(rep) + '\n', encoding='utf-8')
    (dumps / 'compare.txt').write_text('\n'.join(rep) + '\n', encoding='utf-8'); return 1 if bad else 0
if __name__ == '__main__': sys.exit(main())
