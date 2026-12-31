#!/bin/bash
# both horses, sculpted, painted and put together in Roblox's cloud (a throwaway copy of the test place) -> build/Caballo_<look>.rbxm
# PY = a python with numpy, scipy, scikit-image, fast-simplification, lz4, zstandard. `PY dress.py x.png all texas all` sculpts everything anew.
cd "$(dirname "$0")"; PY=${PY:-python3}; PLACE=${PLACE:-78689508614588}
$PY bones.py > /dev/null || exit 1
for l in texas sinaloa; do $PY pack.py $l > build/build_$l.luau || exit 1; rm -f build/Caballo_$l.rbxm; done
for l in texas sinaloa; do python3 -I ../pipeline/luau_file.py build/build_$l.luau build/Caballo_$l.rbxm $PLACE > build/$l.log 2>&1 & done; wait
for l in texas sinaloa; do cut -c1-200 build/$l.log | grep -v "^{"; $PY readback.py build/Caballo_$l.rbxm $l | tail -1; done
