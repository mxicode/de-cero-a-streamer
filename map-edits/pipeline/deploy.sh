#!/bin/bash
# Full deploy of src/ scripts into a place file:
#   fresh download -> apply every src/ script (default.project.json) -> filecheck -> upload Saved
#   -> in-game comparison (only the planned script changes may differ) -> promote to Published only if clean.
#
# Usage: deploy.sh <sourcePlaceId> <targetPlaceId> <workDir>
#   sourcePlaceId: place to download as the base (the live place, 136078190015044).
#   targetPlaceId: place to upload to. Dry run: 78689508614588 (test). Real: same as source.
#   workDir:       new/empty scratch folder OUTSIDE the repo (place files never go in the repo).
# Env:
#   LUNE=<path to lune>                     required
#   ALLOW_REAL_PLACE=1                      required when target is the real place
#   CONFIRM_PUBLISH=<targetPlaceId>         required to promote; without it the run stops after Saved + check
# Exit: 0 = done (published, or nothing to deploy, or verified Saved without CONFIRM_PUBLISH), non-zero = stopped.
set -uo pipefail
REAL=136078190015044; TEST=78689508614588
SRC=${1:?sourcePlaceId}; TGT=${2:?targetPlaceId}; W=${3:?workDir}
D=$(cd "$(dirname "$0")" && pwd); REPO=$(cd "$D" && git rev-parse --show-toplevel)
LUNE=${LUNE:?set LUNE to the lune binary}
step() { echo; echo "=== $*"; }
die() { echo "STOPPED: $*"; exit 1; }

[ "$SRC" = "$REAL" ] || die "source must be the live place $REAL"
case "$TGT" in "$REAL"|"$TEST") ;; *) die "unknown target $TGT";; esac
[ "$TGT" = "$REAL" ] && [ "${ALLOW_REAL_PLACE:-}" != 1 ] && die "real place target needs ALLOW_REAL_PLACE=1"
[ -n "$(cd "$REPO" && git status --porcelain -- src default.project.json)" ] && die "src/ or default.project.json has uncommitted changes; deploy only committed code"

step "1. Fresh download of live place $SRC"
"$D/download.sh" "$SRC" "$W/live" || die "download failed"
REV=$(cat "$W/live/revision.txt"); echo "base revision: $REV, repo commit: $(cd "$REPO" && git rev-parse --short HEAD)"

step "2. Apply src/ per default.project.json"
"$LUNE" run "$D/apply_project.luau" "$W/live/place.rbxl" "$W/edited.rbxl" "$REPO" "$W/apply" || die "apply failed"
if [ ! -s "$W/apply/changed.txt" ]; then echo "Nothing to deploy: every repo script already matches the live place."; exit 0; fi
grep -q '^CREATED' "$W/apply/report.txt" && die "apply would CREATE instances; review $W/apply/report.txt and deploy by hand"
echo "planned script changes:"; sed 's/^/  /' "$W/apply/changed.txt"

step "3. File check"
python3 -I "$D/filecheck.py" "$W/live/place.rbxl" "$W/edited.rbxl" || die "file check failed"

step "4. Upload to $TGT as Saved"
OUT=$("$D/upload.sh" "$TGT" "$W/edited.rbxl" Saved) || die "upload failed: $OUT"
echo "$OUT"; VER=$(echo "$OUT" | head -1 | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["versionNumber"])') || die "no versionNumber"
echo "Saved version: $VER"

verify() {  # verify <version> <outdir>: only planned SCRIPT lines may differ, and they must equal the repo source
  "$D/compare.sh" "$SRC" "$REV" "$TGT" "$1" "$2" > "$2.diff"; local rc=$?
  [ $rc -ge 2 ] && { cat "$2.diff"; return 2; }
  python3 -I - "$2.diff" "$W/apply/changed.txt" "$W/apply/repo" "$2/cand.txt" <<'PY'
import sys, re, os
diff, changed, repodir, cand = sys.argv[1:5]
planned = set(l.strip() for l in open(changed) if l.strip())
def h(b):
    acc = 0
    for x in b: acc = (acc * 31 + x) % 2147483647
    return acc
bad = []
for l in open(diff):
    l = l.rstrip("\n")
    if l in ("IDENTICAL",) or re.match(r"^(\d+(,\d+)?[acd]\d+(,\d+)?|---)$", l): continue
    m = re.match(r"^[<>] SCRIPT (\S+) ", l)
    if m and m.group(1) in planned: continue
    bad.append(l)
safe = lambda p: re.sub(r"[^\w.\-]", "_", p)
for p in planned:
    src = open(os.path.join(repodir, safe(p) + ".luau"), "rb").read()
    want = f"SCRIPT {p} "
    line = next((l for l in open(cand) if l.startswith(want)), None)
    got = line.split()[-2:] if line else None
    if got != [str(len(src)), str(h(src))]: bad.append(f"{p}: in-game source does not match repo (got {got}, want {[len(src), h(src)]})")
print("planned script changes checked:", len(planned))
if bad:
    print("UNEXPECTED DIFFERENCES:"); [print("  " + b) for b in bad]; sys.exit(1)
print("CLEAN: only the planned script changes differ")
PY
}

step "5. In-game comparison: live v$REV vs $TGT v$VER"
verify "$VER" "$W/compare_saved" || die "comparison not clean; NOT promoting (see $W/compare_saved.diff)"

step "6. Promote to Published"
[ "${CONFIRM_PUBLISH:-}" = "$TGT" ] || { echo "CONFIRM_PUBLISH=$TGT not set: verified Saved version $VER left unpublished."; exit 0; }
NOW=$(curl -sSf "https://apis.roblox.com/assets/v1/assets/$SRC" | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["revisionId"])')
# Latest revision must be either the base we downloaded (Saved upload not counted yet) or exactly the
# Saved version this run uploaded and verified. Anything else means someone else saved: start again.
if [ "$NOW" = "$VER" ]; then echo "latest revision is $NOW = the Saved version this run uploaded and verified"
elif [ "$NOW" = "$REV" ]; then echo "latest revision is still the base $REV"
else die "latest revision is $NOW, expected $VER (this run's verified Saved upload) or base $REV; someone else saved, start again"; fi
POUT=$("$D/upload.sh" "$TGT" "$W/edited.rbxl" Published) || die "publish failed: $POUT"
echo "$POUT"; PVER=$(echo "$POUT" | head -1 | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["versionNumber"])')

step "7. Verify published version $PVER"
verify "$PVER" "$W/compare_published" || die "published version $PVER differs unexpectedly: tell Eze and roll back in Creator Hub"
echo; echo "DONE: $TGT published as version $PVER (base live revision $REV, repo $(cd "$REPO" && git rev-parse --short HEAD))"
