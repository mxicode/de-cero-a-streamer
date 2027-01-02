# Edit 019: Arrancones Los Mochis, the drag strip comes alive

Eze, 2027-01-01: "The arrancones pista needs revisit. The horse track looks way better than the arrancones pista let's add NPCS and anything
you think it makes it feel authentic. The horse races are perfect. Do the same with the car pista."

**Since edit 020 (2027-01-01) the people here move, the races are decided by who drives better, and every race is a clip with a photo finish**: what is
new about that is in `../020_people_move/README.md`, and the sections below say how it is now.
**Since edit 021 the strip is 800 studs long** (finish at x 1256 instead of 980, the end of the track 316 studs further east) with a new stretch along the
beach, and the nitro belongs to a blue mark: `../021_longer_strip/README.md`. Places behind x 956 in this file are those of the shorter strip.

The strip itself, its ridge, the return lane, the bridge, the net and the parachute zone are where they were (edits 007, 011, 015). New is
what makes it a day at the races, and the races.

## What stands where
All measures are in `src/shared/Arrancones.luau`; the edit, the server and the phones read them there. The race goes east, from x 456 to
x 980: 524 studs, four lanes (z 451, 465, 479, 493).

- **At the line (x 456)**: two start lights ("arbolitos") with two heads each, 28 lamps; La Chispa with her flags on the yellow line; wet
  burnout boxes behind it; photo cells at the line, at 60 feet, halfway and at the end; the tower of two shipping containers, one can walk up to its roof (x 435
  to 455, z 502 to 517); El Bujías at his table, who puts one on the line (430, 513); the wall and the podium for the winner's photo (412 to 432, 449 to 497).
- **Along it**: painted concrete barriers with the sponsors of Los Mochis, cat's eyes and a line of light on top; strings of bulbs and paper flags across;
  light towers; 51 people at the south barrier, 43 at the north one between pickups backed up to it, a second row where it is full.
- **The stands**: the bare steps have benches in three colors, stairs, 118 people and 64 free seats players can sit on (north side stays free: that is the
  return lane).
- **The sonidero** (548, 422) with his wall of loudspeakers and lights; food, ice, fire in drums on the walk behind the barrier.
- **The pits** (x 330 to 455, z 541 to 576, along the way one comes in on foot): every rival has a tent, a crew and the car one races against: La Pulga
  with the shopping of Doña Chelo, La Cafetera on supports, El Bala with its loud stereo, La Consentida, El Caprichito on a carpet behind ropes, El
  Alacrán in a whole workshop, and the star's dragster in a tent twice as long.
- **Behind the line**: the man with the checkered flag, photographers on platforms, ambulance (green cross), tow truck, people on the small stands.
- **Nobody sees it from the city** (rule of edit 015): two pieces of earth and rock, a shoulder of the ridge (x 300 to 334, z 463 to 516) and a mound in front of
  the pits (x 315, z 554 to 578).
- Gone: the old tents, tires and tool boxes, 20 lamps that hung in the air, four square lamp posts, flat stripes, the two old start lights, ten pieces of the
  string of bulbs (41 others moved 8 studs south, off the asphalt). Eight benches that looked away from the strip look at it.
- **No bets, no odds, no alcohol, no real brands**, nothing of real crime.

2,112 parts new, 133 removed, 436,000 triangles for what is sculpted here (one million in the whole place; most of it only loads nearby).
In the file: 15.1 MB instead of 10.9.

## The race
Server `src/place/ServerScriptService/ArranconesCarrera`, phone `src/client/Arrancones.client.luau` with `src/shared/Arranque/` (Run = my own run, House = the
rival of the house, Car = its car, Strip = lights, La Chispa, people, sonidero, boards, Slip = the time slip) and what the horse track has too
(`src/shared/Carrera/`: Pace = the rules that decide, Mine, Grounds, Noise, Screen, Photo and Finish = the picture from the sky). Rivals: `src/shared/Arrancones.luau`.

1. One drives up to the line in any lane, with anything one can drive (the horse too), or talks to El Bujías: one's own car that stands nearby, or else the
   motorcycle, is on the line at once. The car rolls into place by itself. GAS = warm the tires, FRENO = back out.
2. Alone: a car of the house comes down and stands in the next lane. Others on the way: everybody waits up to 12 seconds; up to four run.
3. La Chispa points at one, at the other, flags up. Three ambers, half a second apart, then green; nobody knows when they begin. **Gas before green = red
   light, half a second lost.**
4. On the way the pedal says CAMBIO and two marks run together on the screen: press when they meet, 3 to 6 times. One tap of nitro while it is blue. What one
   presses too early or too late costs time (`Pace`). Steering and braking work as always.
5. First bumper over the line wins. Every phone measures its own time from its own green to its own bumper (to the thousandth), so a slow connection costs
   nothing; the server checks that it can be true (not faster than the perfect run of that vehicle, somebody has to be at the line, its own clock).
6. The last moments once more from the sky, in slow motion, until the first bumper is on the line (closer than a bumper: the judges look at it first). Then "el boleto", the
   slip a real strip hands out: in big letters where it was lost, then reaction, gear changes, nitro, time and speed, next to the
   rival's; who won by how much ("por un pelito", "por el puro cofre", "por carro y medio", "por un titipuchal de carros"), prize, next rival. REVANCHA = back on
   the line at once.
7. Whoever won and stops on the checkered floor at the wall gets the photo, and the wall their name.

**It is always a fair race.** The rival of the house has exactly the strength of what one drives, whatever that is and whatever one has bought for it. Several players with different
vehicles: the slower one gets its green light first, by as much as it needs longer with a perfect run (as in handicap drag racing).

**The rivals**, one after the other (who has beaten all meets one of the last three, a different one each time):

| | car | what one has to know | first win |
|---|---|---|---|
| La Pulga (Doña Chelo) | old beetle with the shopping on the roof | sleeps at the green light, changes late | $150 |
| La Cafetera (Don Toño) | old taxi with a million km, its water boils | spares the engine: changes late, nitro at the very end | $200 |
| El Bala (El Pollo) | little hatchback, loud, with a big wing | in a hurry: changes too early | $250 |
| La Consentida (La Güera) | pink drag pickup she built herself | drives well, opens the nitro late | $400 |
| El Caprichito (El Junior) | the newest and dearest one, a present from his dad | the car hardly fails, he dreams at the start | $600 |
| El Alacrán (El Tuercas) | coupe out of his own workshop, its engine sticks out of the hood | hardly fails: one has to leave with the green light | $900 |
| the star: La Chuparrosa for who is from McAllen, Texas Tornado for who is from Los Mochis | dragster with a parachute | never fails | $1,500 |

What a rival does is worked out from the strength, the rival and the number of the race (`Pace.rival`), so every phone and the server see the same one; no two races are the same. Winning again pays $30
to $90, together with the games of the stores and the horses at most $600 a day.

How fast every vehicle can be, who beats whom and how to change a rival: `../020_people_move/README.md`. Every car is slow enough for the turn before the sand begins, 180 studs behind the
line; over 150 km/h the parachute does it.

**The stream**: the chat talks about it at the line, while one burns rubber, at a perfect start, a red light, when one is ahead, behind, in rhythm, late with a gear, wins, loses or waits for the
photo; every race is one clip, from the lights to the picture from the sky, if the player has clips on AUTO (one has, until one turns it off). Whoever has never raced hears a rumor about the hidden strip now and then.

**Kept**: whom one has beaten (`duelo`; `won` is the list from before the fair races, not used any more) and one's best time (DataStore `DeCeroAStreamer_Arrancones_v1`, attributes
`ArranconesVencidos`, `ArranconesMejor`), the best of the week
(ordered store, scope `s<week>`) on the big board.

## Sounds
Engines of the rivals: V8, turbo, twelve cylinders, and two new ones, an air-cooled flat four (`AIRE`) and an old six (`VIEJO`), from the same sources as all
others. New: the relay of each lamp and the big one of the green light, whistles, horns of pickups, four songs of the sonidero (instrumental cumbia, APM). All from
Roblox's licensed library: `src/shared/Carrera/Noise.luau`. The music can only be heard within 200 studs and goes down while somebody races. The library is licensed for
use inside Roblox: a clip somebody puts on another platform could get a claim for the music.

## Building it again
    cd map-edits/019_arrancones && ./build.sh             cars, people, things: python makes the shapes, Roblox's cloud joins them
    lune run map-edits/019_arrancones.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

`build.sh` needs LUNE, PY, NODE_PATH (see its head) and writes `build/*.rbxm` (not in the repo); some things come from `018_horse_track/build`. The edit
starts from 198 and refuses a map that has the crowd already (attribute `ArranconesVivos` of `Workspace.Map`; without it the server runs no races).

What is what in the map says a tag: `ArranconesLuz` (lamps; Lane, Kind), `ArranconesChispa`, `Gente` (people: edit 020), `ArranconesPizarra` (Que = retador, retadores,
estrella), `ArranconesTablero` (Lane 1 to 4, 0 = the big one), `ArranconesGanador`, `ArranconesBujias`, `ArranconesCoche` (Id), `ArranconesSonido`, and
`CarrilLumbre` (fire). The rivals' cars are in `ReplicatedStorage.ArranconesCarrera`; every phone moves its own copies.

## Checks
- `filecheck.py --terrain`, in-game comparison against the list of changes (`016_stores/verify.py`).
- `driving-tests/`: `pace.luau` (the rules, who beats whom), `arrancones.luau` (the real vehicles do what the rules say), `run.luau` (my own run at 24 to 240 pictures a second), `photo.luau` (the
  picture from the sky), `strip_server.luau` (the real server with made-up drivers, also in crowds), `house.luau` (how a rival drives in, lamps, La Chispa, songs), `clear_way.luau` (nobody and nothing stands where somebody drives),
  `cloud/strip.luau` (the real game on the real map), `screen/check.sh arrancones` (all phones), `cloud/recordings.luau` (sounds).
- The strip stays hidden and every way open: `cloud/hidden_view.luau`, `hidden_track.luau`, `rock_ends.luau`.

## Versions, going back
Live 198 -> Saved 199 (this map with the old scripts: never publish that one) -> 200 with the scripts, published 2027-01-01. The hidden view got
better with it (0.03 % of the strip on average, before 0.13 %). Going back: version 198 with the `src/` of commit `20e0b2b`.

## Ideas, nothing decided
A tournament with rounds, races at night that pay more, one's own car in a pit of one's own, a lap race at the Speedway (offered with the stores).
