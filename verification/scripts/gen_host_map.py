"""gen_host_map.py <CSR workbook.xlsx> <out.svh>: field masks of every register for the host-side model i3c_ref_host.

Source is the CSR workbook of the specification, not the generated register RTL. For each address:
  rw   bits that software writes and reads back           zero  reserved and write-only bits, which read 0
  cst  read-only bits with a value fixed by the build     rst   reset value of the register (sum of the fields)
Needs openpyxl.
"""
import re, sys
import openpyxl

# Read-only fields without the word "constant" in their text that section 11.3 of the specification calls constants
CONST = ('i3c_version', 'i3c_id_ver', 'i3c_hci_ver')
ws = openpyxl.load_workbook(sys.argv[1], data_only=True)['ASYNC_CSR']
regs, cur = [], None
for r in ws.iter_rows(values_only=True):
    r = ['' if c is None else str(c).strip() for c in r]
    if r[0].startswith('i3c_'):
        cur = dict(name=r[0], ofs=int(r[1], 16), rw=0, zero=0, cst=0, rst=0, count=1, stride=0)
        if r[7] == 'PARAMETERIZED': cur['count'], cur['stride'] = int(r[8], 0), int(r[9], 0)
        regs.append(cur)
    elif cur and re.match(r'\[\d', r[3]):
        b = [int(x) for x in re.findall(r'\d+', r[3])]; hi, lo = b[0], b[-1]; m = ((1 << (hi - lo + 1)) - 1) << lo
        if r[4] == 'rw': cur['rw'] |= m
        if r[2] == 'reserved' or r[4] == 'wo': cur['zero'] |= m
        elif r[4] == 'ro' and (cur['name'] in CONST or re.search('constant|fixed at elaboration', r[6], re.I)): cur['cst'] |= m
        cur['rst'] |= int(r[5], 0) << lo
out = ['// Generated from the CSR workbook by scripts/gen_host_map.py; do not edit',
       'typedef struct packed {logic hit; logic [31:0] rw, zero, cst, rst;} map_t;',
       'function automatic map_t host_map(input logic [15:0] a);', '  case (a)']
n = 0
for g in regs:
    al = ', '.join("16'h%04X" % (g['ofs'] + i * g['stride']) for i in range(g['count'])); n += g['count']
    out.append("    %s: return {1'b1, 32'h%08X, 32'h%08X, 32'h%08X, 32'h%08X};   // %s" % (al, g['rw'], g['zero'], g['cst'], g['rst'], g['name']))
out += ["    default: return '0;", '  endcase', 'endfunction']
open(sys.argv[2], 'w', encoding='utf-8', newline='').write('\n'.join(out) + '\n')
print('%d registers, %d addresses' % (len(regs), n))
