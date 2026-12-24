#!/bin/bash
# build.sh <new build folder> [verilator arguments]: compile tb_i3c_top with Verilator and g++.
# The folder must not exist yet, so no file of an earlier build is mixed in and nothing is deleted.
# CELLS_DIR=tb/cells_dly selects library cells with a delay for the pad order runs (T22).
set -u
H=$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd); R=${RTL_DIR:-$H/../rtl}; C=${VLSIT_COMMON:-$H/../../000_Common}
O=$1; shift; mkdir "$O" || { echo "build folder exists: $O"; exit 2; }
export PATH=${OSS_CAD:-/c/Tools/oss-cad-suite}/bin:${OSS_CAD:-/c/Tools/oss-cad-suite}/lib:$PATH VERILATOR_ROOT=${VERILATOR_ROOT:-C:/Tools/oss-cad-suite/share/verilator}
verilator_bin --cc --main --timing -Wno-fatal -Wno-lint -Wno-style --output-split 12000 --top-module tb_i3c_top \
  -I$H/tb -I$H/tests -y $H/tb -y $R -y $R/csr -y $C/rtl_lib ${CELLS_DIR:+-y $CELLS_DIR} -y $C/rtl_cells "$@" --Mdir $O $H/tb/tb_i3c_top.sv > $O/verilate.log 2>&1
grep -A4 '^%Error' $O/verilate.log | head -40; [ -f $O/Vtb_i3c_top.h ] || exit 1
export PATH=${GXX_BIN:-/c/msys64/ucrt64/bin}:$PATH; V=$VERILATOR_ROOT/include
T=0; case " $* " in *" --trace "*) T=1;; esac; K=0; case " $* " in *" --coverage"*) K=1;; esac
F="-std=c++20 -fcoroutines -O1 -DVL_TIME_CONTEXT -DVM_COVERAGE=$K -DVM_SC=0 -DVM_TRACE=$T -DVM_TRACE_VCD=$T -DVM_TIMING=1 -I$O -I$V -I$V/vltstd"
L="verilated verilated_timing verilated_threads"; [ $T = 1 ] && L="$L verilated_vcd_c verilated_rtmd"; [ $K = 1 ] && L="$L verilated_cov"
{ for m in $L; do echo $V/$m.cpp; done; ls $O/*.cpp; } | xargs -P ${JOBS:-6} -I{} sh -c 'g++ '"$F"' -c {} -o '$O'/$(basename {} .cpp).o' 2>&1 | grep -E 'error' | head
g++ $O/*.o -o $O/sim.exe -lpsapi -lbcrypt 2>&1 | grep -iE 'error|undefined' | head -5; [ -f $O/sim.exe ]
