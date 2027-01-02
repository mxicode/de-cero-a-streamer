#!/bin/bash
# build.sh [thing ...]: makes the shapes and has Roblox's cloud turn them into parts (a throwaway copy of the test place) -> build/plaza_<n>.rbxm
# PY = a python with numpy, scipy, scikit-image, fast-simplification, manifold3d, shapely (2.1 or newer), lz4, zstandard. N = how many scripts at the same time
cd "$(dirname "$0")"; PY=${PY:-python3}; PLACE=${PLACE:-78689508614588}; N=${N:-6}; mkdir -p build; rm -f build/plaza_*.rbxm build/plaza_*.log
for i in $(seq 0 $((N-1))); do
	($PY pack.py $N $i "$@" > build/plaza_$i.luau && python3 -I ../../pipeline/luau_file.py build/plaza_$i.luau build/plaza_$i.rbxm $PLACE > build/plaza_$i.log 2>&1) &
done; wait
grep -h "!!!\|models,\|state [^C]\|rror" build/plaza_*.log | cut -c1-220
