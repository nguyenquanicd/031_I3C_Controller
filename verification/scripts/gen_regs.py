"""gen_regs.py <CSR workbook.xlsx> <out.svh>: address constants of the CSR map for the testbench. Needs openpyxl."""
import sys
import openpyxl

out = ["// Generated from the CSR workbook by scripts/gen_regs.py; do not edit"]
for r in openpyxl.load_workbook(sys.argv[1], data_only=True)["ASYNC_CSR"].iter_rows(values_only=True):
    if r[0] and str(r[0]).strip().startswith("i3c_"):
        out.append("localparam logic [15:0] A_%-10s = 16'h%04X;" % (str(r[0]).strip()[4:].upper(), int(str(r[1]), 16)))
open(sys.argv[2], "w", encoding="utf-8", newline="").write("\n".join(out) + "\n")
print("%d addresses" % (len(out) - 1))
