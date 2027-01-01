# Edit 018: Carril Los Mochis, the long horse track with races

Eze, 2026-12-31: "Starting from version 196, make the horse track longer so it can host horse races like the arrancones. Use the
side land for the longer track. Make it as close to a professional horse track as possible, but with a Mexican, callejera,
clandestine mix."

**Since edit 020 (2027-01-01) the people here move, the races are decided by who rides better, and every race is a clip with a photo finish**: what is new about that is in
`../020_people_move/README.md`, and the sections below say how it is now.

## What stands where
The old track inside the compound had 168 studs between gate and line. The new one lies on the empty land south of it.

- **The track: 200 varas (603 studs)**, six lanes, straight on from east (gate, x 817) to west (line, x 214), z 642 to 690. Behind the
  line there is dirt to stop on until x 80. Mexican quarter horses run straight races like this one, and one sees everybody the whole
  way. All measures are in `src/shared/Carril.luau`; the builder, the server and the phones read them there.
- **Where one comes in** (the gate of the old compound at the street, x 190, then the new arch at z 586): avenue with papel picado, Don
  Nacho's stand (206, 566), paddock with a tree where the next rival walks around (144, 509), stable with the rivals (253, 540), scales,
  saddling booths, vet, band on its stage, tables, food.
- **At the line**: judges' tower with the photo finish, stands on both sides, boards (clock, next rival, all rivals, best of the week),
  winner's circle with a horseshoe of flowers (143, 616).
- **At the gate** (the far end; the way back is the road behind the trucks): padded starting gate with six stalls, doors, lights and
  bell, trailers, tractor with its harrow, water truck.
- **Professional**: white rails that lean away from the horses, raked dirt, poles every 50 varas, cloths in the colors of the stalls,
  ambulance along the track.
- **Callejera, clandestina**: lamina and painted walls, pickups backed up to the rail, light towers with a generator, fire in drums, "SOLO
  PASA QUIEN SABE" over the gate, a brecha through the hills as a second way in, and hills of earth and rock around it, up to 27
  studs, with cactus and mesquite on top, so nobody sees it from outside.
- The 16 simple block horses of the old compound are gone; sculpted ones stand in their place. 50 people watch (38 sit, 12 stand).
- **No bets, no odds, no alcohol** (rules of the repo), nothing of real crime, nobody in chains, no whip.

2,294 parts new, 689 removed, about 300 moved; 564,000 triangles in the whole place for what is sculpted (most of it only loads near
the track). In the file: 10.9 MB instead of 7.6.

## The race
Server `src/server/Carril.server.luau`, phone `src/client/Carril.client.luau` with `src/shared/Carrera/` (Race = my horse, Rival = the
horse of the house, Pace = the rules that decide, Grounds = doors, lights, people, boards, sounds, Screen, Photo and Finish = the picture from the sky), rivals `src/shared/Carril.luau`.

1. One rides into a stall from behind (any of the six), or talks to Don Nacho: whoever has no horse gets one, and is in the gate at once.
   The horse is led in and stands still. FRENO = out again.
2. Alone: 4 seconds later it starts against a horse of the house. Somebody else comes in: everybody waits up to 12 seconds for more, up
   to six run, and no horse of the house.
3. "¡LISTOS!", it gets quiet, 1.4 to 3.1 seconds later the bell rings and the doors open. **Who has the gas pressed by then loses 0.45 s**
   (the horse stands up): let go, then press.
4. On the way the pedal says ARRE and two marks run together on the screen: press in time with the gallop, once every two strides. The spurs once, while one is in rhythm. What one presses
   too early, too late or not at all costs time (`Pace`).
5. First nose over the line wins. Every phone measures its own time from its own doors to its own nose at the line (to the thousandth,
   whatever the phone's speed is), so a slow connection costs nothing; the server checks that the way and the time make sense.
6. The last moments once more from the sky, in slow motion, until the first nose is on the line (closer than a head: the judges look at it first). Then the card: in big letters where it was lost, who won
   by how much ("por una nariz", "por un pescuezo", "por cuerpo y medio", "por un titipuchal de cuerpos"), times, prize, the next rival. REVANCHA = back in the gate at once.

**It is always a fair race.** The horse of the house is exactly as strong as one's own, and when several players race, all their horses are as strong as the best one.

**The rivals** (one after the other; who has beaten all meets one of the last three, a different one each time):

| | what one has to know | first win |
|---|---|---|
| La Chancla (Don Beto) | leaves late, loses its rhythm | $100 |
| El Churro (El Güero) | spends its spurs at the gate: hold on | $150 |
| La Comadre (Lupita) | keeps everything for the end: get away from it | $200 |
| El Tamarindo (El Flaco) | even all the way | $300 |
| El Chamuco (El Zurdo) | leaves with the bell | $450 |
| El Fantasma (nobody knows) | nobody finishes like it | $700 |
| the star: El Consentido for who is from McAllen, Texas Thunder for who is from Los Mochis | never loses its rhythm | $1,200 |

What a rival does is worked out from the strength, the rival and the number of the race (`Pace.rival`), so every phone and the server see the same one; no two races are the same. Winning again pays a little,
together with the games of the stores at most $600 a day.

**The horse has the motorcycle's upgrades** (`017_horse/README.md`): what one buys for it makes the perfect ride faster (12.41 s with nothing, 9.97 with engine 1, turbo 1 and spurs 2, 7.83 with everything) and gives a start of
up to 0.15 s over the house. Who beats whom and how to change a rival: `../020_people_move/README.md`. After the line every horse is slow again before x 140, with 60 studs of dirt to spare.

**The stream**: the chat talks about it in the gate, on the track, in rhythm and out of it, when one wins, loses, starts too early or waits for the photo; every race
is one clip, from the gate to the picture from the sky, if the player has clips on AUTO (one has, until one turns it off); winning brings followers. What is written on the screen
stands under the name of the game and under a mission's text, never on the chat; hints and banners make room (`Screen:stand`).

**Kept**: whom one has beaten (`duelo`; `won` is the list from before the fair races, not used any more) and one's best time (DataStore `DeCeroAStreamer_Carril_v1`, attributes `CarrilVencidos`, `CarrilMejor`), the best of
the week (ordered store, scope `s<week>`), on the big board.

## Sounds
Hoofbeats are the ones of the horse. New: bell, doors, camera, the people far away and while they run, ten yells, a bugle, two songs of the band.
All from Roblox's licensed library (Pro Sound Effects, APM): `src/shared/Carrera/Noise.luau`. The band plays quietly and only near its stage. The
library is licensed for use inside Roblox: a clip somebody puts on another platform could get a claim for the music.

## Building it again
    cd map-edits/018_horse_track && ./build.sh            trucks, people, horses: python makes the shapes, Roblox's cloud joins them (25 s)
    lune run map-edits/018_horse_track.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

`build.sh` needs LUNE, THREE, PY, NODE_PATH (see its head) and writes `build/*.rbxm` (not in the repo). The edit starts from 196 and
refuses a map that has the long track already (attribute `CarrilLargo` of `Workspace.Map`).
`props.py`, `people.py`, `horses.py` draw what they make: `$PY props.py out.png`.

What is what in the map says a tag: `CarrilPuerta` (doors; attributes Cajon, Lado), `CarrilLuz`, `CarrilPartidero`, `CarrilTablero` (Que = todo, reloj,
retador, retadores), `CarrilGanador`, `CarrilNacho`, `Gente` (people, the band too: edit 020), `CarrilLumbre`.
The horse of the house is `ReplicatedStorage.CaballoCarrera`; every phone moves its own copy.

## Checks
- `filecheck.py --terrain`, in-game comparison against the list of changes (`016_stores/verify.py`): nothing that was not planned.
- `driving-tests/pace.luau` (the rules, who beats whom), `race.luau` (the race itself at 24 to 240 pictures a second), `photo.luau` (the picture from the sky), `race_server.luau` (the real server with made-up riders, also in crowds
  for hours), `cloud/races.luau` (the real game on the real map), `screen/check.sh carril` (all phones).
- Sounds: `cloud/recordings.luau`.
- The drag strip stays hidden, everything else drives as before: the same tests as for 196.

Results (2027-01-01): live 196 -> Saved 197 (map only) -> Saved 198 (with the scripts), published the same day. 198 against 196 in the game: 2,626 things new, 707 gone, 304
changed, all on the list. 51 tests in the cloud on the test place, the eight of the races included: no problem, and routes, climbs, tricks and
rewards of every vehicle give the same text as in 196, line for line. 61 of 61 recordings load. The drag strip can be seen from the streets as little
as before (0.13 %). The races' own part of a frame: 0.15 ms.

What only a phone can tell: how the track runs on it (it is the busiest place of the map), how the race feels, how loud bell, people and band are, how it
looks at night.

## Going back
Version 196 with the `src/` of commit `f412c9b`.

## Ideas, nothing decided
A horse that costs something and lives in the stable, saddles at Botas El Charro, a tournament with rounds, races at night that pay more.
