#!/bin/bash
# draw.sh <place.rbxl> <work folder>: draws the plaza on the map of this place and takes all pictures. Both outside the repo.
# Needs: LUNE, PY (python with numpy, lz4, zstandard, shapely, mapbox_earcut), node with playwright; FONTS = folder with Montserrat-500/700/900.ttf
set -e
[ $# = 2 ] || { sed -n 2,3p "$0"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd); place=$(realpath "$1"); mkdir -p "$2"; work=$(realpath "$2"); PY=${PY:-python3}
case "$work/" in "$(cd "$here/../../.." && pwd)"/*) echo "the work folder has to be outside the repo"; exit 1;; esac
export NODE_PATH=${NODE_PATH:-$(npm root -g)}
cd "$here"
"${LUNE:-lune}" run columns.luau "$place" "$work/columns.txt" 420 980 -240 520
PYTHONDONTWRITEBYTECODE=1 "$PY" plaza.py "$place" "$work/columns.txt" "$work/scene"
see() { mid=$1 half=$2 w=$3 h=$4; shift 4; MID=$mid HALF=$half timeout 110 node view.js "$work/scene" "$work/f_" "$w" "$h" day "$@" 2>&1 | grep -v "GL Driver" || true; }
far=$("$PY" -c "import math; print(2*math.degrees(math.atan(279/4600)))") # from so high up that everything is seen straight down
see 690,0,110 340 2110 2790 "top:689,4600,119>689,0,119:$far" &
see 670,0,170 230 1800 1000 "n:670,11,36>670,25,260:58" "air:545,125,15>690,8,205:55" "iglesia:668,10,188>677,37,264:64" &
SUN=.62,1.0,-.5 see 670,0,170 230 1800 1000 "don:636,18,97>572,10.5,98.5:58" &
see 670,0,170 230 1800 1000 "top5:714,14,99>786,13.5,99:60" "kio:653.5,10.2,143.5>673,10.2,175:74" &
wait
"$PY" layout.py "$work"; "$PY" looks.py "$work"
for page in layout looks1 looks2; do node photo.js "$work/$page.html" "$work/$page.png" 1600 & done; wait
ls -la "$work"/layout.png "$work"/looks1.png "$work"/looks2.png
