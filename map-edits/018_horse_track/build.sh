#!/bin/bash
# build.sh [props] [people] [horses]: shapes them and has them put together in Roblox's cloud (a throwaway copy of the test place) -> build/<name>_<n>.rbxm
# PY = a python with numpy, scipy, scikit-image, fast-simplification, manifold3d, lz4, zstandard. The horses need ../017_horse/build/shapes.pkl (its build.sh)
cd "$(dirname "$0")"; PY=${PY:-python3}; PLACE=${PLACE:-78689508614588}; mkdir -p build
declare -A PARTS=([props]=3 [people]=3 [horses]=1)
for w in ${@:-props people horses}; do for i in $(seq 0 $((${PARTS[$w]}-1))); do
	(rm -f build/${w}_$i.rbxm; $PY pack.py $w ${PARTS[$w]} $i > build/${w}_$i.luau && python3 -I ../pipeline/luau_file.py build/${w}_$i.luau build/${w}_$i.rbxm $PLACE > build/${w}_$i.log 2>&1) &
done; done; wait
grep -h "!!!\|models,\|state [^C]" build/{props,people,horses}_*.log 2>/dev/null | cut -c1-200
