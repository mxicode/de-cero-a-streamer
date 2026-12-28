# Place file pipeline

Edits the real place file safely: download, edit with Lune, check, upload as **Saved**, compare in game, and only then publish.
Place files (`*.rbxl`) are never committed (they are in `.gitignore`). Keep them in a scratch folder outside the repo.

IDs: universe `10772182760`, live place `136078190015044`, test place `78689508614588`.
The API key is added by the proxy (Network Secret on `apis.roblox.com`). Never handle it.

## One-time setup (per session)
- Network: `fts.rbxcdn.com` must be allowed (place file downloads come from there), and `contentdelivery.roblox.com` to
  download recordings from Roblox's library for the sound tests.
- Python libs: `pip install lz4 zstandard`
- Lune (GitHub downloads are blocked, so build from crates.io; takes a few minutes):
  `cargo install lune --locked --version 0.11.2 --root <scratch>/lune`

## Files
| File | What it does |
|---|---|
| `download.sh <placeId> <outDir>` | Fresh read-only download of the current place to `<outDir>/place.rbxl` (refuses a dir inside the repo). |
| `apply_src.luau` | Lune: copy one `src/` script file into the place (`<in> <out> <src file> <instance path>`). |
| `apply_project.luau` | Lune: apply every `src/` script per `default.project.json` (used by `deploy.sh`). |
| `deploy.sh` | The whole flow in one command (see below). |
| `export_scripts.luau` | Lune: export place scripts into `src/place/` (active) and `src/_backups/` (archive). |
| `sync_project.py` | Add exported scripts to `default.project.json`, one explicit node per script. |
| `rojo_check.luau` | With `rojo sourcemap`: prove a Rojo sync would not create, duplicate, move or delete anything. |
| `roundtrip.luau` | Lune: load and save with no change (tool test). |
| `filecheck.py <original> <edited> [--terrain]` | File-level safety check. Exit 1 = do not upload. Any terrain change stops it, unless `--terrain` says one is planned. |
| `terrain.luau` | Lune module: read, edit and write the place's terrain voxel by voxel (how to use it is in its header; example: `../011_return_lane_hill.luau`). |
| `exact.py <edited> <out> <angles>` | Puts the exact angles back into a file Lune has edited (see "Known Lune behaviour"). For edits that move tilted parts. |
| `inspect_file.py <file>` | Quick look: instance count, `workspace.Map`, `Map.Border`, LevelOfDetail. |
| `upload.sh <placeId> <file> <Saved\|Published>` | Upload. Real place needs `ALLOW_REAL_PLACE=1`; Published needs `CONFIRM_PUBLISH=<placeId>`. |
| `luau_run.sh <placeId> <version\|latest> <script>` | Run a Luau script with Luau Execution (nothing is saved) and print its logs. |
| `luau_file.py <script> <out file> [place] [version]` | The same, for a script that returns a file: `return { BinaryOutput = <buffer> }`, for example a model from `SerializationService`. This is how the motorcycle was built (`../013_motorcycle/`). |
| `dump.luau` | With `luau_file.py`: one line per thing in the place with all its properties. For edits that move so much that `compare.sh` can only say "different": hold the lines before and after against the plan of the edit (example: `../014_wider_map/verify.py`). |
| `script_places.luau` | With `luau_file.py`: runs the server scripts that are inside a version for 12 seconds (made-up store, nothing saved) and lists every part they moved, made or took away. After an edit that moves things: run it on the version before and the one after, a place that a script still has from before shows at once (example: `../014_wider_map/scripts_moved.py`). |
| `compare.luau` / `compare.sh` | In-game comparison of the live place vs an uploaded version, every terrain voxel (`TERRAIN` lines: one per block of 128 studs) and the collision groups (`GROUP` lines: which parts are in which group, per map folder) included. Exit 0 = identical. |

## One command: `deploy.sh`
Runs the whole flow for all `src/` scripts (per `default.project.json`): fresh download, apply, filecheck,
upload Saved, in-game comparison (only the planned script changes may differ, and they must equal the repo),
then promote to Published only if clean, and verify the published version.
```bash
# dry run on the test place (base = live place):
LUNE=<scratch>/lune/bin/lune CONFIRM_PUBLISH=78689508614588 map-edits/pipeline/deploy.sh 136078190015044 78689508614588 <scratch>/deployN
# real place (only when Eze agreed):
LUNE=... ALLOW_REAL_PLACE=1 CONFIRM_PUBLISH=136078190015044 map-edits/pipeline/deploy.sh 136078190015044 136078190015044 <scratch>/deployN
```
Without `CONFIRM_PUBLISH` it stops after the verified Saved upload. It refuses uncommitted `src/` changes, never deletes
instances (place-only scripts are reported as EXTRA), and stops if it would create new instances. When new modules are
planned, list them in a file, one `<Class> <full name>` per line (for example `ModuleScript ReplicatedStorage.Shared.Foo`),
and add `PLANNED_NEW=<file>`: the run stops unless exactly those are created, and the in-game check wants the counts to
grow by exactly that many.
Uploading a byte-identical file returns the existing version number instead of a new one.

**A place edit and scripts that belong together** (like the motorcycle, edit 013): first the place edit by hand up to its
verified Saved version, then `deploy.sh`, which starts from the newest version, Saved ones included. Only the last one gets
published. To rehearse it, do the same on the test place: `deploy.sh 78689508614588 78689508614588 <scratch>/deployN`.

## Flow by hand (example: push one `src/` script change into the place)
```bash
P=map-edits/pipeline; W=<scratch>/run1; LUNE=<scratch>/lune/bin/lune
$P/download.sh 136078190015044 $W/live                       # 1. always download fresh first; note the revision
mkdir -p $W/work
$LUNE run $P/apply_src.luau $W/live/place.rbxl $W/work/edited.rbxl \
  src/client/RojoTest.client.luau StarterPlayer.StarterPlayerScripts.Client.RojoTest   # 2. edit
python3 -I $P/filecheck.py $W/live/place.rbxl $W/work/edited.rbxl                   # 3. must say RESULT: OK
ALLOW_REAL_PLACE=1 $P/upload.sh 136078190015044 $W/work/edited.rbxl Saved           # 4. Saved first -> versionNumber N
$P/compare.sh 136078190015044 <liveRevision> 136078190015044 <N> $W/compare          # 5. only planned diffs allowed
# 6. only if step 5 shows nothing but the planned change, and the owner agreed:
#    ALLOW_REAL_PLACE=1 CONFIRM_PUBLISH=136078190015044 $P/upload.sh 136078190015044 $W/work/edited.rbxl Published
```
For a dry run, upload to the test place `78689508614588` instead and compare live `<rev>` against test `<N>`.
Note: in step 4 on the real place, "latest saved" becomes N, so later Luau Execution runs default to N.

## Terrain edits
`Terrain.read(game)` stops unless writing the terrain back unchanged gives exactly the same bytes, so a file in a format it
doesn't know is never touched. After the edit: `filecheck.py ... --terrain`, upload as Saved, and in the in-game comparison
only the planned `TERRAIN` blocks and `CountCells` may differ. `t:lines()` makes the same `TERRAIN` lines from the file, so
file and game can be compared too. `t:columns()` gives the terrain column by column, to move whole hills (whole voxels only:
steps of 4 studs; example: `../014_wider_map/land.luau`). The sand on the drag strip is still cleared by a script at the start of the game
(`ArranconesCarrera`), not in the place file.

## Known Lune (rbx_binary 3.0.1) behaviour (checked 2026-12-04)
- Drops properties stored with binary types newer than 0x22. Here: `Terrain.VoxelGridAssetContentMap` (0x23), allowed only while it is the known empty value (filecheck enforces this).
- Writes `CustomPhysicalProperties` in the older format; values (incl. `AcousticAbsorption` = 1.0) survived here. A non-default `AcousticAbsorption` might not: compare.luau checks it.
- Writes `Sound.RollOffMin/MaxDistance` under legacy names (`EmitterSize`, `xmlRead_MaxDistance_3`); values survive.
- Snaps near-zero rotation values (e.g. -0 to 0), differences under 0.000001; compare.luau ignores those.
- Rounds every CFrame it sets to steps of 1/65536 (0.000015): a tilted part that was only moved comes out turned by up to 0.000008. An edit that moves many of them writes down the angles it wanted and `exact.py` puts them back (example: `../014_wide_streets.luau`).
- New parts: once in the place, sizes read back a few millionths off (0.8 -> 0.800003). When an in-game check rebuilds an edit to compare fingerprints, round sizes (3 decimals), as `verify` scripts for edit 010 do.
- Lune has no `Font` from `Enum.Font` on `TextLabel.Font`; set `FontFace = Font.fromEnum(...)` instead (writing fails otherwise).
- Reorders instances, changes tag storage and compression (file grows ~4.4 to ~5.8 MB). Harmless.

## Script layout and Rojo safety
- `src/shared`, `src/server`, `src/client`: original Rojo folders (`$path` folders: Rojo deletes unknown children there).
- `src/place/<place path>/`: scripts exported from the place, each mapped by its own project node
  (`$path` to the file + `$ignoreUnknownInstances: true`), never as a folder, so Rojo never deletes place content.
- `src/_backups/`: archive of `*_backup` copies, not mapped (see its README).
- Before changing `default.project.json`, run (Rojo 7.4.4: `cargo install rojo --version 7.4.4 --locked --root <scratch>/rojo`):
  `rojo sourcemap default.project.json --output <scratch>/sm.json && lune run map-edits/pipeline/rojo_check.luau <fresh live place.rbxl> <scratch>/sm.json .`
  It must print `ROJO CHECK OK`.

## Older files
`../001_*`: the first Luau Execution write test (Luau Execution edits are not saved).
