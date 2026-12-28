# The clandestine drag strip behind its rock

Eze (2026-12-28): "For the racetrack I'd like to go back to having the rock along the side of the track. It was supposed to be
a clandestina track hidden from the city. Now it's exposed and everyone can see it. It might be on the way of the return strip
so make the right changes so everything works properly." (Edit 011 had taken the old rock away because it stood on the return
lane.) Which version is live: see `CLAUDE.md`.

**What it is now** (studs; the map with the wide streets)
- **The rock** (`rock.luau`: three outlines, the noise only takes away from them; 1,935 columns, 21,504 voxels, up to 66 high)
  - Sierra: x 380 to 908, z 343 to 421, between the city and the return lane. It closes the ends of the Arena road and of Av.
    Centro Norte and stands behind the dunes, the camp site and the rental place. At the end of Av. Centro Norte it stands
    24 studs back: room to stop, and the way to the left into the dunes stays open.
  - Paso: x 318 to 412, z 396 to 522, on the right side of the Arena road. Between it and the sierra is the way in, a gap 29
    wide; the track is around the corner, one cannot look in from the street.
  - Costa: x 943 to 1212, z 354 to 416, on the shore from the off-road bridge to the end of the strip.
- **The return lane** goes straight to x 560, 20 studs past the board with the results, bends to (480, 435) and ends inside, at
  the start: who comes back turns around into a lane and races again, without going out to the street. Three yellow boards `<<`
  show the bend. New sign at its end: "← A CORRER · A LA CIUDAD →".
- **The arch** (still the only way in from the street) moved 9 north, to z 421, to make room for that. "SOLO PILOTOS · ENTRADA
  POR EL ARCO →" now stands behind the gap at (438, 407).
- **Two streets lead up to the rock**: yellow boards `<<` at the end of Av. Centro Norte (to the dunes, with a green sign
  "← DUNAS EL INGENIO") and at the end of the Arena road (to the gap). They have no collision.
- Flag and sign of the Loma de la Competencia 12 north, six bushes to the foot of the rock, road lines and sidewalks end where
  the rock begins.
- The three models of the track have no stand-in any more (`LevelOfDetail` Disabled): that simplified picture is what a phone
  shows of things it has not loaded, and it was made with the old lane.
- `MissionSystem`: the first stop of the vlog mission was where the rock is, (806, 376) -> (806, 332). Script and map belong
  together.
- The map carries the attribute `PistaEscondida`; tests ask for it (`World.HIDDEN`).

**How it is made** (nothing by hand; the same live file gives the same result)

    lune run map-edits/015_hidden_track.luau <live.rbxl> <new.rbxl> changes.txt terrain_lines.txt

**How it was checked**
- `verify.py`: every thing in the game before and after, with all its properties, against the list the edit wrote down (28 new,
  48 changed, 4 removed, everything else exactly as it was); all 245 blocks of terrain as in the file.
- `../driving-tests/cloud/hidden_view.luau`, rays in Roblox's own engine from 468 places on the streets of Los Mochis: before,
  the track was seen from 83% of them, on average 14.5% of it; now 0.13% of it on average. What is left is the top of the finish
  gantry above the ramp of the off-road bridge (from 13.7% of the places) and a glimpse through the gap.
- `../driving-tests/cloud/hidden_track.luau`, all eleven vehicles, from the quad to the big pickup: in through gap and arch to
  the start line, the return lane with its bend at up to 108 studs/s, the turn from the lane into lane 3 and into lane 2, and
  out to the city. All stay on the road and touch nothing (one wheel of the two big pickups brushes the sidewalk at the way
  out). A Toro at full speed that brakes only where the bend begins stops at x 470, 60 before the fence.
- `../driving-tests/cloud/rock_ends.luau`: who comes at full speed down one of the two streets and brakes 120 before the rock
  stops without touching it (Toro: 47 before). The first version of the rock stood right at the end of the asphalt there: the
  test of all lanes (`wide_streets.luau`) showed it.
- Strip, parachute, off-road bridge: same as on the map before. `script_places.luau`: the scripts put everything where they did.

To undo: upload version 189 again, with the `src/` of commit `80b0204`.
