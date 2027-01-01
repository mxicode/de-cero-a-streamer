#!/bin/bash
# people.sh <place.rbxl>: people.luau in five parts at the same time. LUNE = lune
cd "$(dirname "$0")/../.."; LUNE=${LUNE:-lune}; o=$(mktemp -d)
for w in 1/4 2/4 3/4 4/4 rides; do $LUNE run map-edits/driving-tests/people.luau "$1" $w > $o/${w/\//_}.txt 2>&1 & done; wait
cat $o/*.txt; n=$(cat $o/*.txt | grep -c "RESULT: OK"); rm -r $o
[ $n = 5 ] && echo "ALL FIVE PARTS: OK" || { echo "!!! only $n of 5 parts OK"; exit 1; }
