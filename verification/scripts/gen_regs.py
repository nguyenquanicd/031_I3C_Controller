"""gen_regs.py <regdump.txt> <out.svh>: address constants of the CSR map for the testbench"""
import re, sys
out = ["// Generated from the CSR workbook by scripts/gen_regs.py; do not edit"]
for m in re.finditer(r"^## i3c_(\w+) (0x[0-9A-Fa-f]+)", open(sys.argv[1], encoding="utf-8").read(), re.M):
    out.append("localparam logic [15:0] A_%-10s = 16'h%04X;" % (m[1].upper(), int(m[2], 16)))
open(sys.argv[2], "w", encoding="utf-8", newline="").write("\n".join(out) + "\n")
