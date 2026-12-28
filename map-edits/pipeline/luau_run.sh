#!/bin/bash
# Run a Luau script with Open Cloud Luau Execution (changes are NOT saved). Prints the logs.
# Usage: luau_run.sh <placeId> <version|latest> <script.luau>
# Roblox starts five a minute; when that is used up its answer says when the next one may start, and this waits for it.
set -uo pipefail
UNIVERSE=10772182760
BASE=https://apis.roblox.com/cloud/v2/universes/$UNIVERSE/places/$1
[ "$2" != latest ] && BASE=$BASE/versions/$2
BODY=$(mktemp); HEAD=$(mktemp); trap 'rm -f "$BODY" "$HEAD"' EXIT   # a file, because long scripts do not fit on a command line
python3 -I -c 'import json,sys;json.dump({"script":open(sys.argv[1],encoding="utf-8").read()},open(sys.argv[2],"w"))' "$3" "$BODY" || exit 1
for attempt in 1 2 3 4 5 6; do
  R=$(curl -sS -D "$HEAD" -X POST -H 'Content-Type: application/json' --data-binary @"$BODY" "$BASE/luau-execution-session-tasks")
  P=$(echo "$R" | python3 -I -c 'import json,sys;print(json.load(sys.stdin).get("path",""))' 2>/dev/null)
  [ -n "$P" ] && break; echo "submit failed ($R), retrying" >&2
  WAIT=$(tr -d '\r' < "$HEAD" | sed -n 's/^x-ratelimit-reset: *\([0-9][0-9]*\).*/\1/Ip' | tail -1)
  sleep $((${WAIT:-14} + 1 + RANDOM % 3))
done
[ -z "$P" ] && { echo "submit failed"; exit 1; }
echo "task: $P"
for i in $(seq 1 100); do R=$(curl -sS "https://apis.roblox.com/cloud/v2/$P"); echo "$R" | grep -q '"state":"\(PROCESSING\|QUEUED\)"' || break; sleep 3; done
echo "$R" | python3 -I -c 'import json,sys;d=json.load(sys.stdin);print("state:",d.get("state"),"error:",d.get("error"))'
TOK=""; while :; do
  L=$(curl -sS "https://apis.roblox.com/cloud/v2/$P/logs?maxPageSize=10000&pageToken=$TOK")
  echo "$L" | python3 -I -c 'import json,sys;[print(m) for l in json.load(sys.stdin).get("luauExecutionSessionTaskLogs",[]) for m in l["messages"]]'
  TOK=$(echo "$L" | python3 -I -c 'import json,sys;print(json.load(sys.stdin).get("nextPageToken",""))'); [ -z "$TOK" ] && break
done
echo "$R" | grep -q '"state":"COMPLETE"'
