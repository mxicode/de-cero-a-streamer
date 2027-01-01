#!/bin/bash
# build.sh: shapes the pieces of kit.py and has them put together in Roblox's cloud (a throwaway copy of the test place) -> build/kit_<n>.rbxm
# PY = a python with numpy, scipy, scikit-image, fast-simplification, manifold3d, lz4, zstandard
cd "$(dirname "$0")"; PY=${PY:-python3}; PLACE=${PLACE:-78689508614588}; mkdir -p build; N=3
for i in $(seq 0 $((N-1))); do
	(rm -f build/kit_$i.rbxm; $PY pack.py $N $i > build/kit_$i.luau && python3 -I ../pipeline/luau_file.py build/kit_$i.luau build/kit_$i.rbxm $PLACE > build/kit_$i.log 2>&1) &
done; wait
grep -h "!!!\|models,\|state [^C]" build/kit_*.log | cut -c1-200
