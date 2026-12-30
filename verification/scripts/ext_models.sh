#!/bin/bash
# ext_models.sh <new folder>: gets the I3C cores of other vendors for T40 and T41 and writes the file list of T41.
# The sources stay outside the repository. Each core has its own license: read the license file in its folder before use.
# Then set the two variables that the script prints and call build.sh.
set -eu
H=$(cd "$(dirname "$0")" && pwd); mkdir "$1" || { echo "folder exists: $1"; exit 2; }; cd "$1"; O=$(pwd -W 2>/dev/null || pwd)
get() { # folder, repository, commit, paths...
  local d=$1 u=$2 c=$3; shift 3; git init -q "$d"; git -C "$d" config core.autocrlf false; git -C "$d" fetch -q --depth 1 --filter=blob:none "$u" "$c"; git -C "$d" sparse-checkout set --no-cone "$@"
  git -C "$d" checkout -q FETCH_HEAD; echo "$d at $(git -C "$d" rev-parse --short HEAD), $(git -C "$d" ls-files -t | grep -c '^H') files"; }
get i3c-slave-design https://github.com/NXP/i3c-slave-design.git e82a728f93f9a7d82d2948c7d84f217dec4d4343 '*'
get i3c-core https://github.com/chipsalliance/i3c-core.git 92687619c517218daeb9b2a297b17201875c6ac7 src/ 'LICENSE*'
get caliptra-rtl https://github.com/chipsalliance/caliptra-rtl.git 6ec0e25bc206d6a192a59c4dba98c7fee682da70 src/libs/rtl/ src/caliptra_prim/rtl/ src/caliptra_prim_generic/rtl/ src/axi/rtl/ 'LICENSE*'
sed "s#@OUT@#$O#" "$H/ext_models.f" > ca.f; n=0; while read -r f; do case "$f" in +*) ;; *) [ -f "$f" ] || { echo "missing: $f"; n=1; };; esac; done < ca.f; [ $n = 0 ] || exit 1
[ -f i3c-slave-design/unzipped/src/i3c_slave_wrapper.v ] || { echo "missing: NXP sources"; exit 1; }
echo "export NXP_DIR=$O/i3c-slave-design/unzipped/src"; echo "export CA_F=$O/ca.f"
