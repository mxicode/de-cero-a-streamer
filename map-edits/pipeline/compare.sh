#!/bin/bash
# Compare the live place with an uploaded Saved version, in game. Read-only.
# Usage: compare.sh <livePlaceId> <liveVersion> <candidatePlaceId> <candidateVersion> <outDir>
# Prints the diff (PlaceVersion lines ignored). Exit 0 = identical, 1 = differences (review them all).
set -uo pipefail
D=$(cd "$(dirname "$0")" && pwd); OUT=$5; mkdir -p "$OUT"
for side in "live $1 $2" "cand $3 $4"; do
  set -- $side
  for i in 1 2 3; do "$D/luau_run.sh" "$2" "$3" "$D/compare.luau" > "$OUT/$1.txt" 2>&1; grep -q '^END$' "$OUT/$1.txt" && break; sleep 15; done
  grep -q '^END$' "$OUT/$1.txt" || { echo "comparison run failed for $1: see $OUT/$1.txt"; exit 2; }
done
strip() { grep -v -E '^(task:|state:|PlaceVersion)' "$1"; }
if diff <(strip "$OUT/live.txt") <(strip "$OUT/cand.txt"); then echo "IDENTICAL"; exit 0; else exit 1; fi
