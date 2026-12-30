"""headers.py [--check]: writes the reproducibility fields of every testcase header (R-281).

The fields Config, Defect, Replay and Waveform follow the hand-written lines Checks of tests/tNN_*.svh. Defect comes from the
fault table of negative.py and Replay from the runner, so that header, fault run and command cannot differ. The headers of
tests that are not in CFG (T34 and later) are written by hand: only the presence of the fields is checked. With --check
nothing is written and the exit code is 1 when a header is missing or out of date."""
import re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from negative import EXTRA, FAULTS
V = Path(__file__).resolve().parent.parent
PAIR = 'A is controller, B is target, both m_i3c_top with the default parameters; '
RT = 'design A is controller, the models rt0 and rt1 are the targets, design B is off; '
RC = 'design B is target, the model rc is the controller; '
CFG = {
    1: PAIR + 'pure I3C bus, no address assigned before the test', 2: PAIR + 'pure I3C bus, address assigned by pair_up',
    3: PAIR + 'pure I3C bus, address assigned by pair_up', 4: PAIR + 'B gets its enable and Hot-Join only after the bus runs',
    5: 'A is controller with bus_type 0x0 (I2C), the I2C device model at address 0x50 answers, B is off', 6: PAIR + 'HDR-DDR enabled in B',
    7: PAIR + 'HDR-BT enabled in B', 8: PAIR + 'two target addresses in B', 9: 'A is active controller, B is standby controller and target',
    10: PAIR + 'pure I3C bus, address assigned by pair_up', 11: PAIR + 'HDR-DDR enabled in B', 12: PAIR + 'DMA enables of the target queues set in B',
    13: PAIR + 'mixed bus (bus_type 0x2) with the I2C device model', 14: PAIR + 'two target addresses, random clock periods from the seed',
    15: PAIR + 'core clock of B at 200 MHz, then stopped', 16: 'A is active controller, B is standby controller and target; the core clock of B stops',
    17: 'B is target with a static address, the bench drives SCL and SDA, A is off', 18: PAIR + 'pure I3C bus, address assigned by pair_up',
    19: PAIR + 'HDR-DDR and HDR-BT enabled in B', 20: 'A is controller with bus_type 0x0 (I2C), the I2C device model answers a 10-bit address, B is off',
    21: PAIR + 'HDR-BT enabled in B', 22: PAIR + 'HDR-DDR and HDR-BT enabled in B; the build with tb/cells_dly makes one cell slow',
    23: PAIR + 'HDR-DDR and HDR-BT enabled in B', 24: PAIR + 'the bench adds a target of its own for long payloads',
    25: RT + 'no address assigned before the test', 26: RT + 'no address assigned before the test', 27: RT + 'both models support HDR-DDR and HDR-BT',
    28: RC + 'two target addresses', 29: RC + 'HDR-DDR and HDR-BT enabled in B', 30: RC + 'Hot-Join enabled in B, rt0 is a second target',
    31: 'design A starts as controller and becomes target; rt0 is the new device and rc drives the bus in its name; B is off',
    32: RC + 'the spike filters of the pads are on, no frame before the test', 33: 'first design A without a bus, then A with rt0 as target, then B with two target addresses and rc as controller; the host-side model hm listens at both APB ports'}


def fields(t):
    d = '; '.join('%s (fault %d of scripts/negative.py)' % (FAULTS[n][3], n) for n in sorted(FAULTS) if n % 100 == t)
    r = 'python scripts/regress.py <build folder> <result folder> --tests %d --seeds 1' % t + (' --args "%s"' % ' '.join(EXTRA[t]) if t in EXTRA else '')
    return ['// Config: ' + CFG[t] + '. Reset before the first access.', '// Defect: ' + d + '.',
            '// Replay: ' + r + '; build by scripts/build.sh. Any failed check, assertion or time-out makes the run fail.',
            '// Waveform: waveforms_sim/tests/t%02d_bus.vcd (lines, enables, engine states); full dump with +WAVE.' % t]


def main():
    bad = 0
    for f in sorted((V / 'tests').glob('t[0-9][0-9]_*.svh')):
        t = int(f.name[1:3]); raw = f.read_bytes().decode('utf-8'); nl = '\r\n' if '\r\n' in raw else '\n'; L = raw.replace('\r\n', '\n').split('\n')
        n = next(i for i, l in enumerate(L) if not l.startswith('//')); head = [l for l in L[:n] if not re.match(r'// (Config|Defect|Replay|Waveform): ', l)]
        if not any(l.startswith('// Checks: ') for l in head) or (t in CFG and not any(n % 100 == t for n in FAULTS)): print(f.name, 'has no Checks line or no fault'); bad += 1; continue
        if t not in CFG:
            m = [k for k in ('Config', 'Defect', 'Replay', 'Waveform') if not any(l.startswith('// %s: ' % k) for l in L[:n])]
            if m: print(f.name, 'has no', ', '.join(m)); bad += 1
            continue
        new = nl.join(head + fields(t) + L[n:])
        if new != raw:
            bad += '--check' in sys.argv; print(f.name, 'out of date' if '--check' in sys.argv else 'written')
            if '--check' not in sys.argv: f.write_bytes(new.encode('utf-8'))
    print('%d problems' % bad); return 1 if bad else 0


if __name__ == '__main__': sys.exit(main())
