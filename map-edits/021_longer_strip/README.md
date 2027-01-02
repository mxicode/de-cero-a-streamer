# Edit 021: the drag strip is 800 studs long

Eze, 2027-01-01, after racing on version 204: "Let's update the arrancones track. I've played while racing it feels like a short race.
It's very hard for the espuelas to be utilized on a race since the goal is to hit target while riding. Same for the nitro. For the cars racing."
Then: "Build 800 studs".

**Map and scripts belong together.** The map has the attribute `ArranconesLargo` (800); the server runs no races on a map where it is missing or another
number than `Arrancones.LONG`. The horse track (edit 018) stays as it is.

## The measures
All of them in `src/shared/Arrancones.luau` (and the parachute in `Vehicle/Chute`); map edit, server and phones read them there.

| | until 204 | now |
|---|---|---|
| start (white line; tower, pits, El Bujías, podium around it) | x 456 | x 456 |
| finish (gantry, photo cells, small stand, man with the flag) | x 980 | **x 1256** |
| halfway | x 718 | x 856 |
| a house car stands still by | x 1128 | x 1444 |
| sand pit, net, turn into the return lane | x 1160 | x 1476: 40 studs more to slow down |
| parachute opens, lets go | 992, 1100 | 1268, 1416 |

Why 800: a race is one clip and Roblox ends a clip after 30 seconds. The slowest one (a motorcycle that only holds the gas, 20 s) just fits, see below.

## What stands on the new stretch
- **x 956 to 1232, along the beach** (model `Arrancones_Vivos/Tramo_Playa`): barriers with the sponsors, strings of bulbs and flags over the strip, lamps, a
  crowd on both sides (112 people with joints, like everybody since edit 020), eight pickups backed up to the north barrier, the stand GRADAS LA PLAYA, a cart
  COCOS Y RASPADOS, three tables under umbrellas, three people who walk. They are copies of what the first half has, in another order and other clothes.
- The high walls, the distance boards (200 to 700), the return lane, the light towers, the beach, the sea and the invisible walls are longer or go on.
- **The rock along the shore** is as long as the strip (x 943 to 1528, up to 48 studs): nobody sees the strip from the city.
- 1,536 parts new, 58 removed (wall pieces and posts that got new ones), about 470 moved or longer.

**The sand.** Roblox draws and feels sand 2 studs above the bottom of its block plus 4 times how full it is: the beach lies at 1.5 to 2.0, the asphalt at 0.4. Until 204 a
script took the sand off the strip every time the server started; now the map itself has none on the strip, the return lane and the turn (`land.luau`, last
part), and the script no longer touches it. Whoever builds here: measure the real height, don't trust the block.

## Espuelas and nitro: one thumb for two buttons
Measured first: with more length alone the nitro does not get easier. There was a mark to hit (CAMBIO, ARRE) every 0.6 to 1.5 seconds, and the best moment for the nitro fell between two
of them: 0.42 s in the Toro on the old strip, 0.45 s on the long one. On the horse a mark comes every 0.65 s however long the track is. Whoever went for NITRO missed a mark. So, on both race tracks:
- **The marks in which the nitro is worth all it can be are blue.** The word under them says NITRO or ESPUELAS, that button lights up, and pressed there **it counts for both**: it opens the bottle and hits the mark.
  Pressed up to 0.6 s too soon, the next mark counts as hit too. When the bottle is used up the marks are white again. A mark has its color from the moment it is the next one.
- In a car one of the gear changes, never the first, comes right after the tires have their grip (`changes` in `Pace`): there the nitro belongs.
- Who presses NITRO on the first blue mark loses 0 to 0.07 s against a perfect run; 0.3 s too soon, 0 to 0.08 s (`pace.luau blue`).
- Nobody has to: NITRO anywhere else works as before.
- **The word has to be readable.** On a horse the next mark is there 0.65 s later, and the verdict of the last press (¡PERFECTO!) stood in the same place for 0.55 s: whoever hit every mark never saw the word. Before a blue
  mark the verdict leaves after 0.25 s (`BRIEF` in `Carrera/Screen`); `screen/check.sh carril arrancones` measures how long one can read it (0.3 s at least).
- **It gets explained until one has hit a blue mark with it once** (opened anywhere else doesn't count), also to whoever raced here before: big letters in the race (in three races of a visit at most), and a line while one waits. Whoever races alone waits 4 seconds
  and reads two lines, so what is still to learn is the second. Who has done it: `azul` in both DataStores, attributes `ArranconesAzul`, `CarrilAzul`.

## How long a race takes now
Perfect runs in seconds, nothing bought / everything bought (`arrancones.luau`), and somebody who only holds the gas:

| | 524 studs | 800 studs | only the gas |
|---|---|---|---|
| motorcycle, horse | 10.77 / 6.94 | 16.52 / 10.88 | 20.1 / 16.0 |
| Cuatrimoto | 9.12 / 6.18 | 14.05 / 9.24 | 17.8 / 13.9 |
| Razer | 8.31 / 5.76 | 12.76 / 8.28 | 16.5 / 13.0 |
| Arenero | 8.16 / 5.67 | 12.47 / 8.04 | 16.2 / 12.7 |
| RazerXP | 7.80 / 5.45 | 11.98 / 7.68 | 15.8 / 12.4 |
| Canam | 7.62 / 5.39 | 11.67 / 7.55 | 15.5 / 12.2 |
| Mamalona | 7.28 / 5.56 | 11.20 / 7.70 | 15.3 / 12.1 |
| Raptor | 6.60 / 5.15 | 10.03 / 7.07 | 13.7 / 11.2 |
| slingshot | 5.71 / 4.42 | 8.25 / 5.73 | 11.7 / 9.2 |
| Pony | 5.10 / 4.07 | 6.76 / 5.14 | 10.0 / 8.2 |
| Toro | 4.66 / 3.77 | 5.92 / 4.67 | 9.1 / 7.4 |

With everything the Toro crosses the line at 313 km/h; the parachute and 220 studs are enough, late brakes too (`cloud/chute.luau`). `Arrancones.LEAST` is 4.6.
The rivals are as they were. On the motorcycle and in the Toro they win about as often as on the short strip. In mid-speed cars, where they used to be hardest, the last ones lose more often now: against an average
player in the Razer XP the sixth loses 70 of 100 races (19 before), in the Pony 37 (15 before); against a good one in the Razer XP the star loses 83 (24 before). `pace.luau people`, compared with the scripts of 204.

- **The clip** begins with the lights, as before. Only where the slowest in the race would not be at the line within 30 seconds it begins a bit later (`Photo.before`, `record` in the server): at most 29.0 s, the
  photo finish is always in it. Measured in the cloud (`strip.luau WHAT=ride`): 23.1 s for a good race on the motorcycle, 27.0 s for one that only holds the gas.
- **Times count per length**: one's best time and the list of the week start anew on the long strip (`times["800"]`, the list `s<week>_800`). The old ones stay saved (`best`), and everybody keeps the rivals they have beaten.
- Cars faster than their gearbox: `chooseGear` in `Physics` puts the next gear in at once, only in a race. Everything else drives exactly as in 204 (eleven tests, the same to the last line).

## Building it again
    lune run map-edits/021_longer_strip.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

From version 204 on (it refuses a map that has the long strip already). `move` = what moves and gets longer, `land` = beach, sea, sand, invisible walls, `rock` = the outline of the rock, `stretch` = the new
stretch. The same "chance" every time, so the same map every time.

## Checks
- `filecheck.py --terrain`; in-game comparison with the list of changes (`016_stores/verify.py`); every block of terrain in the game against the file (`compare.luau` looks as far as x 1664 now).
- `driving-tests/`: `pace` (five parts), `arrancones`, `run`, `photo`, `strip_server`, `house`, `carril`, `race`, `race_server`, `people.sh`, `clear_way`; `screen/check.sh`, all of it; in the cloud `strip`, `races`, `chute`, `routes`,
  `hidden_view` (0.02 % of the strip from the streets on average; 0.03 % in version 200), `hidden_track`, `rock_ends`, `smoke`, `phone`.
- A pickup hops a little over the curb of a sidewalk on the way out to the city (`hidden_track`, OldPickup and MamalonaUsada): the same on the map of 204.

## Versions
Test place: 66 the map, 67 with the scripts, 69 with the word of a blue mark and the explanation for everybody (nothing is blue without a
bottle), 70 with the last fix (NITRO opened anywhere but on a blue mark doesn't count as known). Real place: **205 is the map with the old
scripts, 206 and 207 lack those fixes: publish none of them.** 208 has everything and is live since 2027-01-02.

## Going back
Version 204 with the `src/` of commit `71da1c7`.

## For the freeway (step 2 of the wider map)
Its east side was planned at x 1036, "behind the finish line": that is the middle of the strip now. Measure again before anything is built there.
