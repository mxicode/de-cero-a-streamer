# The wider map

Eze: "Can we make the map broader? Streets are to small for a speeding car help me plan a better map". Three steps, each one
can be published by itself:

1. **Wide streets: built** (edit 014, 2026-12-28; Eze's "Build it."). Which version is live: see `CLAUDE.md`.
2. **Freeway around the whole map**: planned, only after Eze's own yes.
3. **Mountain road**: planned, only after Eze's own yes.

## Step 1: wide streets

**Why.** The boulevard was 40 studs wide, every other street 20 to 24; the Toro is 8.4 wide and 18.8 long. On the best line it
got round a street corner at 68 studs/s (42 mph) of its 145 (90 mph).

**What it is now** (all numbers: `moves.luau` and `streets.luau`)
- Avenues 24 -> 56 (4 lanes, middles 7 and 21 from the middle line), boulevard 40 -> 88 (6 lanes: 10, 24, 37), the street of
  the Colonia 20 -> 44, the Expressway, the Malecón and the roads at the arena 56. Round corners of radius 20 with sidewalk and
  curb along them (16 or 14 where a wall stands close: `S.TIGHTER`).
- The blocks were not rebuilt: every street is a cut, and what lies beyond it moved away from the river (x = 0) and the
  boulevard (z = 0) by as much as the street got wider. Avenues move each side by 20, the boulevard by 24, the Colonia by 12.
  No building was torn down or turned. In one piece moved: arena (0, +68), dealership with garage and burnout arena (-120, 0),
  speedway with motocross (-60, +48), Border Patrol (0, -44), dunes Del Rio (0, -24), stadium (+100, -64), dunes El Ingenio,
  rental place and drag strip with its return lane (+120, +76), Cerro (0, +48), food park and horse track (0, +88), sierra
  (0, -64). The edge of the city is 120 further out in x, 64 to the south, 88 to the north. Multiples of 4, because terrain
  can only be moved by whole voxels.
- The customs: the rows of booths of the American side stand between the lanes (z 0, -17, -44.5, -60; before 11 apart), the
  booth and the barriers of the Mexican side beside them, so every painted lane is free. The speed bumps are still there.
- The medians with the palms stop 24 before a crossing (`M.MEDIAN`), six palms on each like before.
- New: ground, sea and invisible walls around the bigger land (`land.luau`). The sand that was buried under the drag strip is
  gone; everything one can see of the terrain only moved.
- The map carries the attribute `CallesAnchas`; tests ask for it (`World.WIDE`).

**Where is an old place now?** `lune run map-edits/014_wider_map/where.luau <x> <z>`. Fixed places in scripts were changed in
the same step: `MissionSystem` (also a wider circle to hit, 26, and more time: 150 and 190 s), `ArranconesCarrera`,
`BurnoutArena`, `futbol1v1`, `RaptorGratis`, `StreamHUDv2` (where the chat thinks you are), `Chute`. These scripts and the map
belong together: neither works right with the old version of the other.

**How it is made** (nothing by hand; the same live file gives the same result)

    python3 -I map-edits/pipeline/luau_file.py map-edits/014_wider_map/corners.luau corners.rbxm      # once: the round pieces
    lune run map-edits/014_wide_streets.luau <live.rbxl> <lune.rbxl> corners.rbxm old_to_new.txt
    python3 -I map-edits/pipeline/exact.py <lune.rbxl> <new.rbxl> old_to_new.txt.angles

**How it was checked**
- `verify.py`: after the upload every single thing in the game is held against the plan (41,766 things before, 42,213 after):
  each part that had to move is where it should be, everything else is exactly as it was, the new parts are the ones in the
  file. Every terrain voxel in the game is the one in the file.
- `scripts_moved.py`: runs the server's own scripts for a few seconds on the old and on the new map
  (`../pipeline/script_places.luau`) and compares what they moved and made. This is how a leftover showed: the inflatable
  dancers of the dealership stand where their attribute `Base` says, and that still was the old place.
- `../driving-tests/cloud/wide_streets.luau`: drives every lane of every street and every corner in Roblox's own engine. All
  lanes are free and flat.
- Corners, Toro on the best line, lowest speed: between two avenues 77 mph (72 at the narrower Colonia and at the arena),
  from and to the boulevard 85, where the palms leave only half of the boulevard 70, next to a street that ends soon after
  the corner 60 to 71 (60: Calle Arena at the Border Patrol gate). Before: 42. Pony 70 to 74 (short streets 60), the pickups
  their top speed everywhere.
- The whole test suite of `../driving-tests` on the test place with the new map: same results as version 187 on the old one.
  What happens at the very limit comes out differently from run to run on both maps (the Razer XP over the first gap of the
  motocross track: 8 of 10 before, 7 of 10 now), so compare many tries there, not one.
- Climbing (Toro, Pony, slingshot; Cerro, sierra and dunes): 177 of 183 ways worked before, 176 of 183 now, just as fast.
- Fewer parts near a player than before, because things stand further apart (28, 21, 17 and 14% less within 256, 400, 512 and
  768 studs).

## Step 2: freeway around the whole map (planned)

100 wide, 3 lanes each way, a rounded rectangle with bends of radius 320, about 7,500 studs a lap. Crosses the drag strip on
a bridge 18.6 high behind the finish line (climbs over 300 studs, comes down over 380 in the bend). Joins the city at the
Expressway, the boulevard (longer, over the beach), a new road along the border and one to the drag strip, which gets a longer
run-off. The ring track and the sea have to go further out to make room. With it the map is about 40% bigger than version 187.
**Since edit 021 the strip is 276 studs longer (finish at x 1256, net at 1480) and the world ends at x 1536: the east side of the freeway (x 1036) and its
bridge would cross the middle of the strip. Plan that side again before building.**
With the foot down, bridge included: Toro 51.5 s a lap, Pony 61, slingshot 75, motorcycle 156, never in the air.

## Step 3: mountain road (planned)

40 wide, about 1,480 studs, from the end of Av. Main Sur over the sierra to the freeway behind the lagoon, up to 73 high, 14%
at the steepest, bends for sliding (one is still too tight: radius 24).

Later, if it should be bigger still: the two cities can move apart with a desert highway between them.

**The numbers of steps 2 and 3 come from the plan** (`layout.py`, made on version 187 with avenues that moved by 16 instead of
20): measure them again on the map as it is now before building. `layout.py` shows which parts would stand in a new road:

    lune run map-edits/014_wider_map/list_parts.luau <place.rbxl> <parts.txt>
    python3 map-edits/014_wider_map/layout.py <parts.txt>
