# Edit 021: a longer drag strip (PLAN, not built yet)

Eze, 2027-01-01, after racing on version 204: "Let's update the arrancones track. I've played while racing it feels like a short race.
It's very hard for the espuelas to be utilized on a race since the goal is to hit target while riding. Same for the nitro. For the cars racing."
(And 2026-12-31 for the horse track: "Make it the closest to a professional horse track but Mexican and callejera clandestine mix". The horse
track got its 200 varas in edit 018 and stays as it is.)

**This branch has only the scripts' half.** The new measures are in `src/shared/Arrancones.luau`; the map still has the 524-stud strip.
Map and scripts belong together: **never publish these scripts on the old map**, and never publish before Eze says yes.
This plan was written in a session that could not reach Roblox (no download, no Lune): build, check and measure it with the pipeline.

## Why the race felt short
A Toro with nothing bought crossed 524 studs in 4.66 s with a perfect run, and its nitro bottle holds 4 s that only count after the 60 feet
(65 studs): there was hardly room to open it, and 3 gear changes. The motorcycle (and the horse, as strong) needed 10.8 s.

## The new strip: 800 studs (was 524)
| | old | new |
|---|---|---|
| START (white line) | x 456 | x 456 (the tower, pits, El Bujías, the podium stay where they are) |
| FINISH (gantry, photo cells) | x 980 | **x 1256** (+276) |
| half-way split | x 718 (262) | x 856 (400) |
| STOP (house cars stand still) | x 1128 | x 1444 (+316: 40 studs more run-off, the cars cross faster now) |
| sand / net begins | x 1160 | x 1476 |
| AREA east end | x 1200 | x 1516 |
| parachute (`Vehicle/Chute`) | opens 992, lets go 1100, slow by 1132 | 1268, 1416, 1448 |
| LIMIT (not arrived) | 30 s | 40 s |

Estimated perfect runs with level-1 nitro (from `Pace`'s own curve, scaled by the nitro's gain on the old strip; measure the real ones):
Toro about 6.4 s (was 4.66), Pony 7.2 (5.10), Raptor 10 (6.60), motorcycle and horse about 16 (10.77). More time after the 60 feet for
the nitro, 4 to 6 gear changes instead of 3 to 4.

Why not longer: every race is one clip and Roblox stops a clip at 30 s. It starts 0.5 + 2.9..4.3 s before the green light and ends
with the photo finish (4 to 5 s). A motorcycle alone: about 27 s at the worst on 800 studs. At 900 it would be cut.

## Espuelas and nitro: no new numbers needed
`Carrera/Pace` works everything out from the length: the gear marks (`changes`: 3 to 6 by the time of the run), the nitro window
(`Pace.window` from the perfect run) and how much a full bottle is worth (`gain` grows with the run up to 8 s, at most WORTH = 2.5 s).
On 800 studs the blue window opens at the same 65 studs and stays open far longer, and the bottle counts for more. On a horse the spurs
count once it has its rhythm (3 strides), the same as before, with more race left after that. The rivals' `drive` stays; check
`pace.luau rivals` and `people` that the table of who beats whom still holds (a longer race gives a good rider more room to catch up).

## What the map edit has to do (the way edits 015 and 019 did it: from a fresh download, nothing by hand)
1. **Land**: the strip ends near the sea. Push the shore, the sea and the invisible walls of `014_wider_map/land.luau` east by at least
   320 studs along z 380 to 588, so the strip, its run-off, the sand and the net fit (to x 1516 + the net).
2. **Asphalt, lanes, paint, cat's eyes, the line of light, the barriers with their sponsors, the bulbs and flags, the light towers**: go on
   east to the new gantry. Move the gantry, the photo cells (60 ft, half, end), the finish boards, `SonidoMeta` and the big board with them.
3. **Sand, net, the turn into the return lane**: 316 further east. The return lane gets 316 longer and keeps its bend at (480, 435).
4. **Hidden** (rules of edit 015): the Costa rock (x 943 to 1212, z 354 to 416) goes on to about x 1560, and whatever closes the east end.
   No sign, nothing of the strip seen from the streets: `cloud/hidden_view.luau` has to stay about 0.03 % on average.
5. **People**: the rows at the barriers go on along the new part (the same kit as 019/020, with joints: nobody frozen). Fewer per stud is fine.
6. The off-road bridge, the dunes and the planned freeway (step 2 of the wider map) cross near the end: check `layout.py` before building.
7. The map gets the attribute `ArranconesLargo` (800), and the scripts can refuse to run races without it, like `ArranconesVivos`.

## Scripts in this branch
- `src/shared/Arrancones.luau`: FINISH, STOP, AREA, SPLITS, LIMIT (LEAST stays 3.7: still safe, tighten it after measuring).
- `src/shared/Vehicle/Chute.luau`: where the parachute opens and lets go.
- `StreamHUDv2`: the zone where the chat knows you are at the arrancones.
- Everything else reads `Arrancones.luau`: the server (`ArranconesCarrera`), the phones (`Arranque/`, `Carrera/`), the map builder 019.

## Checks before it can be published
`pace.luau` (vehicles, rivals, people), `arrancones.luau`, `run.luau`, `photo.luau`, `strip_server.luau`, `house.luau`, `clear_way.luau`,
`cloud/strip.luau WHAT=times,walls,enter,people`, `screen/check.sh arrancones`, `cloud/hidden_view.luau`, `hidden_track.luau`,
`rock_ends.luau`, the parachute (README of the tests), and a race clip with the motorcycle: it has to end with the photo finish inside 30 s.
Then Saved, compare, and Eze's yes before Published.
