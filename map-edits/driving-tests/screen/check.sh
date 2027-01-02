#!/bin/bash
# All tests of the driving screen, the clips and the shops, side by side (a few seconds).
#   LUNE=<path to lune> map-edits/driving-tests/screen/check.sh [letters] [clips] [guardar] [fingers] [places] [sizes] [flames] [numbers] [shops] [stores] [plaza] [billar] [carril] [arrancones] [chat]
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
export LUNE=${LUNE:-lune} OUT=$(mktemp -d); trap 'rm -rf "$OUT"' EXIT
for what in ${*:-letters clips guardar sizes flames numbers shops stores plaza billar carril arrancones chat fingers places}; do
  case $what in
    places) for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo "$what $i/12"; done;;
    clips) for i in 1 2 3 4; do echo "$what $i/4"; done;;
    guardar) for i in 1 2 3 4 5; do echo "$what $i/5"; done;;
    fingers|flames|carril|arrancones|plaza|chat) for i in 1 2 3 4 5; do echo "$what $i/5"; done;;
    *) echo "$what 1/1";;
  esac
done | xargs -P 4 -L 1 bash -c 'f=$OUT/$0-${1%/*}.txt; timeout 100 "$LUNE" run map-edits/driving-tests/screen/check.luau "$PWD" "$0" "$1" > "$f" 2>&1; echo "exit $?" >> "$f"'
bad=0
for f in "$OUT"/*.txt; do
  echo "$(basename "$f" .txt): $(grep "checks," "$f") ($(tail -1 "$f"))"
  [ "$(tail -1 "$f")" = "exit 0" ] || bad=1
done
if [ $bad = 1 ]; then grep -hv "checks,\|^exit" "$OUT"/*.txt | sort -u | head -60; echo "RESULT: PROBLEMS"; exit 1; fi
echo "RESULT: OK"
