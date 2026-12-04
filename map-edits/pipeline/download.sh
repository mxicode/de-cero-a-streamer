#!/bin/bash
# Download the CURRENT saved place file (read-only). Usage: download.sh <placeId> <outDir>
# outDir must be new/empty and OUTSIDE the repo. Writes <outDir>/place.rbxl and <outDir>/revision.txt
set -euo pipefail
PLACE=$1; OUT=$2
[ -e "$OUT" ] && [ -n "$(ls -A "$OUT")" ] && { echo "refusing: $OUT is not empty"; exit 1; }
mkdir -p "$OUT"; OUTABS=$(cd "$OUT" && pwd -P)
REPO=$(cd "$(dirname "$0")" && git rev-parse --show-toplevel)
case "$OUTABS/" in "$(cd "$REPO" && pwd -P)"/*) rmdir "$OUT" 2>/dev/null; echo "refusing: outDir is inside the repo"; exit 1;; esac
REV=$(curl -sSf "https://apis.roblox.com/assets/v1/assets/$PLACE" | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["revisionId"])')
LOC=$(curl -sSf "https://apis.roblox.com/asset-delivery-api/v1/assetId/$PLACE" | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["location"])')
curl -sSf --compressed -o "$OUT/place.rbxl" "$LOC"
head -c 8 "$OUT/place.rbxl" | grep -q '<roblox!' || { echo "not a binary place file"; exit 1; }
echo "$REV" > "$OUT/revision.txt"
echo "downloaded place $PLACE revision $REV: $(wc -c < "$OUT/place.rbxl") bytes, sha256 $(sha256sum "$OUT/place.rbxl" | cut -c1-16)"
