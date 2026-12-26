"""param_sets.py [--jobs 4]: elaborates m_i3c_top with legal and illegal parameter sets (REQ-PARAM-001, TEST-019).

A legal set must elaborate without an error; an illegal set must stop with a message that names a parameter. Prints one line for each set.
The lint warning SELRANGE is off here, because Verilator would stop on it; the lint run reports it."""
import argparse, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
V = Path(__file__).resolve().parent.parent; CT = 'EN_TGT=0 EN_HANDOFF=0 EN_HDR_BT=0 GRP_NUM=0'
LEGAL = {'CFG-FULL': '', 'CFG-CTRL': CT, 'CFG-TGT': 'EN_CTRL=0 EN_HANDOFF=0 EN_HDR_DDR=0 EN_HDR_BT=0 GRP_NUM=0 VTGT_NUM=1', 'CFG-I2C': CT + ' EN_HDR_DDR=0', 'version 1.0': 'MAX_VER=0 EN_HDR_DDR=0 EN_HDR_BT=0 GRP_NUM=0',
         'largest': 'DEV_NUM=32 VTGT_NUM=4 GRP_NUM=4 CMD_DEPTH=128 RESP_DEPTH=64 IBI_DEPTH=128 TX_DEPTH=256 RX_DEPTH=256 TGT_TX_DEPTH=256 TGT_RX_DEPTH=256', 'smallest': 'DEV_NUM=4 VTGT_NUM=1 GRP_NUM=1 CMD_DEPTH=4 RESP_DEPTH=4 IBI_DEPTH=4 TX_DEPTH=8 RX_DEPTH=8 TGT_TX_DEPTH=8 TGT_RX_DEPTH=8',
         'SRAM queues': 'MEM_TYPE=1', 'DDR only': 'EN_HDR_BT=0 EN_HANDOFF=0'}
ILLEGAL = ['MAX_VER=3', 'EN_CTRL=0 EN_TGT=0 EN_HANDOFF=0', 'EN_TGT=0', 'MAX_VER=0', 'DEV_NUM=12', 'TX_DEPTH=48', 'VTGT_NUM=0', 'CMD_DEPTH=256', 'MEM_TYPE=2']


def main():
    a = argparse.ArgumentParser(); a.add_argument('--jobs', type=int, default=4); a = a.parse_args(); C = os.environ.get('VLSIT_COMMON', str(V.parent.parent / '000_Common')); O = os.environ.get('OSS_CAD', 'C:/Tools/oss-cad-suite')
    env = dict(os.environ, VERILATOR_ROOT=os.environ.get('VERILATOR_ROOT', O + '/share/verilator'), PATH=os.pathsep.join([O + '/bin', O + '/lib', os.environ['PATH']]))

    def run(x):
        n, s, legal = x; r = subprocess.run([shutil.which('verilator_bin', path=env['PATH']), '--lint-only', '-Wno-lint', '-Wno-style', '-Wno-SELRANGE', '--timing', '--top-module', 'm_i3c_top', '-y', '.', '-y', 'csr', '-y', C + '/rtl_lib', '-y', C + '/rtl_cells'] + ['-GPARA_' + p for p in s.split()] + ['m_i3c_top.sv'], cwd=V.parent / 'rtl', env=env, capture_output=True, text=True)
        e = [l for l in r.stderr.splitlines() if l.startswith(('%Error', '%Warning-USERERROR'))]; m = next((l for l in e if 'PARA_' in l), ''); ok = (r.returncode == 0 and not e) if legal else (r.returncode != 0 and bool(m))
        return ok, '%s %-8s %-12s %s%s' % ('PASS' if ok else 'FAIL', 'legal' if legal else 'illegal', n, s or 'default values', ' -> ' + re.sub(r'^.*?\.sv:\d+:\d+: ', '', m)[:150] if m else (' -> ' + e[0][:150] if e else ''))
    with ThreadPoolExecutor(a.jobs) as ex: R = list(ex.map(run, [(n, s, True) for n, s in LEGAL.items()] + [('', s, False) for s in ILLEGAL]))
    print('\n'.join(x for _, x in R)); print('RESULT: %d of %d parameter sets as expected' % (sum(o for o, _ in R), len(R))); return 0 if all(o for o, _ in R) else 1


if __name__ == '__main__': sys.exit(main())
