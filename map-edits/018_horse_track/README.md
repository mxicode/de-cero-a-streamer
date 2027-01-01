# Edit 018: Carril Los Mochis, the long horse track with races

Eze, 2026-12-31: "Starting from version 196, make the horse track longer so it can host horse races like the arrancones. Use the
side land for the longer track. Make it as close to a professional horse track as possible, but with a Mexican, callejera,
clandestine mix."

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
horse of the house, Grounds = doors, lights, people, boards, sounds, Screen), rules and rivals `src/shared/Carril.luau`.

1. One rides into a stall from behind (any of the six), or talks to Don Nacho: whoever has no horse gets one, and is in the gate at once.
   The horse is led in and stands still. FRENO = out again.
2. Alone: 4 seconds later it starts against a horse of the house. Somebody else comes in: everybody waits up to 12 seconds for more, up
   to six run, and no horse of the house.
3. "¡LISTOS!", it gets quiet, 1.4 to 3.1 seconds later the bell rings and the doors open. **Who has the gas pressed by then loses 0.45 s**
   (the horse stands up): let go, then press.
4. First nose over the line wins. Every phone measures its own time from its own doors to its own nose at the line (to the thousandth,
   whatever the phone's speed is), so a slow connection costs nothing; the server checks that the way and the time make sense.
5. Closer than a head: photo finish, the judges look at it first. Then the card: who won by how much ("por una nariz", "por un
   pescuezo", "por cuerpo y medio", "por un titipuchal de cuerpos"), times, prize, the next rival. REVANCHA = back in the gate at once.

**The rivals** (one after the other; who has beaten all goes on against the star for time):

| | time | first win |
|---|---|---|
| La Chancla (Don Beto) | 15.4 s | $100 |
| El Churro (El Güero) | 14.4 s | $150 |
| La Comadre (Lupita) | 13.8 s | $200 |
| El Tamarindo (El Flaco) | 13.0 s | $300 |
| El Chamuco (El Zurdo) | 12.0 s | $450 |
| El Fantasma (nobody knows) | 11.0 s | $700 |
| the star: El Consentido for who is from McAllen, Texas Thunder for who is from Los Mochis | 10.0 s | $1,200 |

Each has its own way to run: some leave like a shot and get tired, some sleep until the middle. A rival is a pure function of time
(`Carril.plan`, `Carril.at`), so every phone and the server see the same race. Winning again pays a little, together with the games of
the stores at most $600 a day.

**The horse has the motorcycle's upgrades** (`017_horse/README.md`), so what one buys for it decides how far one gets. Measured in the
real engine, gas a quarter of a second after the bell (`cloud/races.luau WHAT=times`):

| | no spurs | spurs at once | after 3 s | after 6 s |
|---|---|---|---|---|
| nothing bought | 14.18 | 13.00 | 12.96 | 12.94 |
| spurs (nitro) level 2 | 14.18 | 11.82 | 11.76 | 11.97 |
| spurs level 3 | 14.18 | 11.20 | 11.10 | 11.62 |
| engine 1, turbo 1, spurs 2 | 12.91 | 10.74 | 10.54 | 11.00 |
| everything, Chuy's too | 11.02 | 8.51 | 8.48 | 9.48 |

With nothing bought one beats the first three and has a photo finish with El Tamarindo. After the line every horse is slow again before
x 140, with 60 studs of dirt to spare.

**The stream**: the chat talks about it in the gate, on the track, when one wins, loses, starts too early or waits for the photo; a clip
begins when the gate closes, if the player has clips on AUTO; winning brings followers. What is written on the screen
stands under the name of the game and under a mission's text, never on the chat; hints and banners make room (`Screen:stand`).

**Kept**: whom one has beaten and one's best time (DataStore `DeCeroAStreamer_Carril_v1`, attributes `CarrilVencidos`, `CarrilMejor`), the best of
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
retador, retadores), `CarrilGanador`, `CarrilNacho`, `CarrilBanda`, `CarrilPublico` (jumps when somebody wins), `CarrilLumbre`.
The horse of the house is `ReplicatedStorage.CaballoCarrera`; every phone moves its own copy.

## Checks
- `filecheck.py --terrain`, in-game comparison against the list of changes (`016_stores/verify.py`): nothing that was not planned.
- `driving-tests/race.luau` (the race itself at 24 to 240 pictures a second), `race_server.luau` (the real server with made-up riders, also in crowds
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
