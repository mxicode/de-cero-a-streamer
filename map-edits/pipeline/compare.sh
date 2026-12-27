#!/bin/bash
# Compare the live place with an uploaded Saved version, in game. Read-only.
# Usage: compare.sh <livePlaceId> <liveVersion> <candidatePlaceId> <candidateVersion> <outDir>
# Prints the diff (PlaceVersion lines ignored). Exit 0 = identical, 1 = differences (review them all).
set -uo pipefail
D=$(cd "$(dirname "$0")" && pwd); OUT=$5; mkdir -p "$OUT"
read_side() {  # read_side <name> <placeId> <version>   (both sides are read at the same time)
  for i in 1 2 3; do "$D/luau_run.sh" "$2" "$3" "$D/compare.luau" > "$OUT/$1.txt" 2>&1; grep -q '^END$' "$OUT/$1.txt" && return 0; sleep 15; done
  echo "comparison run failed for $1: see $OUT/$1.txt"; return 1
}
rm -f "$OUT/live.txt" "$OUT/cand.txt"
read_side live "$1" "$2" & A=$!
sleep 2
read_side cand "$3" "$4" & B=$!
wait $A; ra=$?; wait $B; rb=$?
[ $ra = 0 ] && [ $rb = 0 ] || exit 2
strip() { grep -v -E '^(task:|state:|PlaceVersion|submit failed .*retrying$)' "$1"; }   # lines of the runner, not of the place
if diff <(strip "$OUT/live.txt") <(strip "$OUT/cand.txt"); then echo "IDENTICAL"; exit 0; else exit 1; fi
