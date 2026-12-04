#!/bin/bash
# Upload a place file. Usage: upload.sh <placeId> <file.rbxl> <Saved|Published>
# Guards: real place needs ALLOW_REAL_PLACE=1. Published needs CONFIRM_PUBLISH=<placeId>.
set -euo pipefail
UNIVERSE=10772182760; REAL=136078190015044; TEST=78689508614588
PLACE=$1; FILE=$2; VT=$3
case "$PLACE" in "$REAL"|"$TEST") ;; *) echo "refusing: unknown place $PLACE"; exit 1;; esac
case "$VT" in Saved|Published) ;; *) echo "refusing: versionType must be Saved or Published"; exit 1;; esac
[ "$PLACE" = "$REAL" ] && [ "${ALLOW_REAL_PLACE:-}" != 1 ] && { echo "refusing: real place needs ALLOW_REAL_PLACE=1"; exit 1; }
[ "$VT" = Published ] && [ "${CONFIRM_PUBLISH:-}" != "$PLACE" ] && { echo "refusing: Published needs CONFIRM_PUBLISH=$PLACE"; exit 1; }
head -c 8 "$FILE" | grep -q '<roblox!' || { echo "refusing: not a binary place file"; exit 1; }
curl -sS -w '\nHTTP %{http_code}\n' -X POST -H 'Content-Type: application/octet-stream' --data-binary @"$FILE" \
  "https://apis.roblox.com/universes/v1/$UNIVERSE/places/$PLACE/versions?versionType=$VT"
