# Edit 020: everybody moves, races one has to drive, a photo finish in every clip

Eze, 2027-01-01: "I like the music and the crowd sound. However all the npcs are standing frozen is there a way to get them moving or acting normal? Also id
like for a clipping system at every race car and horses. Fotofinish from sky view to look at the finish line. Maybe a video of the race driving POV and a finish
line sky view for the end only. Also my characters head pops out the roof on any car. For the rivals they were actually pretty easy. How can we get the player to
actually have to try? For the horse races also I'd like for the race to be fair and the player to actually try to win."

The map edit is only the people. Everything else is scripts, and described here because it came in the same version.

Versions (2027-01-01): live 200 -> Saved 201 (the new people with the old scripts: never publish that one) -> 202 (with the scripts), published. Going back: 200 with the
`src/` of commit `245718c`.

## Everybody moves
Until now every person was one or two fused pieces, or a pile of blocks. All of them (582) are made anew from 8 to 19 pieces with joints, in the same place, looking the same
way, in the same shirt, with the same job:

- **506 at the two race tracks, 65 in the city** (officers, soldiers, mechanics, Chuy, cooks, sellers, waiters, the mentor, the clubs, the plaza), and 9 more who go for a walk
  along the strip, through the pits and over the plaza of the horse track. Two who stood at the strip with a tray of snacks walk now too.
- **What they do** is up to their role (attribute `Papel`): talk with whoever stands beside them, look at the phone, drink, eat, laugh, scratch their neck, look at whoever
  comes near and greet them; mechanics turn wrenches, the sonidero mixes, the band plays, cooks cook. At a race they film the leader, shout, jump, wave, and go wild when
  somebody is over the line. Nobody starts at the same moment or does the same as the one beside.
- **It happens on the phone only** (`src/shared/Gente/`, `src/client/Gente.client.luau`): `Cuerpo` = a body and its joints, `Gestos` = roles and what they do, `Gente` = who moves how often.
  The nearest 75 times a second, far ones 8 times, nobody beyond 240 studs or out of sight. It does as much as the phone can take: when that gets slower than 45 pictures a
  second, the far ones move less often. Next to 300 to 400 people about 1 ms a frame, in the city 0.1 to 0.2 ms, far away nothing.
- The races tell them what goes on (`Gente.mood`: how hot it is, where the leader is, which song).
- 144 people of the city stood with their shoes up to 0.4 studs in the pavement: they stand on it now.
- Not touched: the riders of the horses and the drivers of the rivals' cars (they move with them).

5,676 parts new, 1,713 removed; all without collision (`CanQuery` false as before; where an old torso was solid an invisible `Bulto` stays). The file is 3 MB smaller.

**Somebody new**: a model made with `people.luau` and the tag `Gente`, with the attributes Papel, Lugar (`pista`, `carril` or nil), Piezas, Cuerpo (H, M, G), and if needed Talla, Sentado,
Trae, Sombrero, Ruta ("x,z;x,z,seconds to wait;...") and Paso. What they can hold: see `kit.py`.

## Races one has to drive
Before, a rival had a fixed time and one only held the gas: a Toro with nothing bought beat six of seven. Now (`src/shared/Carrera/Pace.luau`, for cars and horses):

- **The rival of the house always has exactly the strength of what I drive** (top speed, pull, nitro). Motorcycle or Toro, bought or not: the race is fair. Several cars against
  each other: the slower one gets its green light first, as in real handicap drag racing, by the difference between their perfect runs. Several horses: all are as strong as the best one.
- **For every vehicle there is a perfect run; whoever loses less against it wins.** One loses time at the start (from the green light to the gas), with every gear (3 to 6 of them: the
  pedal says CAMBIO, two marks run together on the screen, press when they meet) and with the nitro (one tap while it is blue). On a horse: ARRE in time with its gallop, and the spurs.
  Within 0.08 s of the moment = perfect, costs nothing.
- **What one buys** makes the perfect run faster (a better time, the board of the week) and gives a start of up to 0.15 s over the house. It does not win the race by itself.
- Everybody of the house drives with a weakness, and one is told which ("Se duerme en la verde y cambia tarde"). The same rival has better and worse days.
- After the race the card says in big letters where it was lost ("PERDISTE 0.31 EN CAMBIOS") and what helps.
- The list of rivals starts anew for everybody, and first wins pay again: the old ones were won under other rules. Money, vehicles and best times stay.

Perfect runs, seconds from the gas to the line (`driving-tests/pace.luau vehicles`; the same in the real engine: `cloud/strip.luau WHAT=times`, `cloud/races.luau WHAT=times`). On the strip of
524 studs, as it was until version 204; on the one of 800: `../021_longer_strip/README.md`. The horse track has not changed.

| | nothing bought | engine 1, turbo 1, nitro 2 | engine 2, turbo 1, nitro 3 | everything, Chuy's too |
|---|---|---|---|---|
| Moto | 10.77 | 8.48 | 7.74 | 6.94 |
| Cuatrimoto | 9.12 | 7.31 | 6.88 | 6.18 |
| Razer | 8.31 | 6.83 | 6.41 | 5.76 |
| Arenero | 8.16 | 6.73 | 6.29 | 5.67 |
| Razer XP | 7.80 | 6.44 | 6.08 | 5.45 |
| Canam | 7.62 | 6.33 | 5.95 | 5.39 |
| Mamalona usada | 7.28 | 6.41 | 6.28 | 5.56 |
| Mamalona (Raptor) | 6.60 | 5.93 | 5.79 | 5.15 |
| Resortera | 5.71 | 5.14 | 4.83 | 4.42 |
| Pony | 5.10 | 4.66 | 4.44 | 4.07 |
| Toro | 4.66 | 4.27 | 4.08 | 3.77 |
| Caballo (horse track) | 12.41 | 9.97 | 8.83 | 7.83 |

Who beats whom, out of 100 races with the motorcycle and nothing bought (`pace.luau people`; the other vehicles are alike):

| | 1 | 2 | 3 | 4 | 5 | 6 | the star |
|---|---|---|---|---|---|---|---|
| only holds the gas | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| here for the first time | 93 | 63 | 50 | 28 | 18 | 5 | 1 |
| average | 100 | 99 | 98 | 95 | 84 | 55 | 5 |
| good | 100 | 100 | 100 | 100 | 100 | 99 | 38 |
| an expert | 100 | 100 | 100 | 100 | 100 | 100 | 98 |

To make a rival harder or easier: its `drive` in `src/shared/Arrancones.luau` or `Carril.luau` (react = seconds at the start, off = how far off its gears are, early = how many of them too early,
nitro = { when, how well }), then `pace.luau rivals` and `people`. **Never give one a time or a strength of its own again**: then it is the car that wins.

My own run is in `Carrera/Mine`: the race says how fast the vehicle has to be at the end of each frame (`input.goal`), `Physics` pushes what is missing; tires, springs and steering stay as they are. The
speed for that is read from the chassis in the same moment: one frame late, and the fast cars lose a quarter of a second (`run.luau`, "every vehicle really gets as far as its run says").

## The photo finish and the clip
- **Every race is one clip**, cars and horses, as long as AUTO is on: from the start lights, the whole race as one sees it from behind the wheel, and at the end the finish line from the sky. 18 to 28
  seconds (Roblox stops at 30). At the other spots it is still at most one every 90 seconds. A clip that had begun by itself on the way to the line makes room for the one of the race; one
  that the player began stays.
- **Over the line** (`Carrera/Finish`, `Carrera/Photo`): a third of a second later one sees the last moments once more from right above the line, in slow motion, until the first nose is on it. There the picture
  stands still, with places, names and times; when it was close, the judges need a second first. Then one is back behind the wheel and the card comes. 4 to 5 seconds, all in all.
- What moves in it are copies that do what everybody did; each crosses the line exactly when its official time says, so the picture never disagrees with the result. Who is more than 45 studs behind is not
  in it. The vehicle stops by itself meanwhile; the steering button and the chat stay, pedals and gauges step aside.
- The chat and the banners keep quiet about who won until the picture shows it.

## Nobody's head comes through the roof
`src/shared/Vehicle/Cabin.luau`; what it does and how to measure a new car: "Who sits in the cars" in `driving-tests/README.md`.

## Building it again
    cd map-edits/020_people_move && ./build.sh                       the pieces: python makes the shapes, Roblox's cloud joins them (7 s)
    lune run map-edits/020_people_move.luau <in.rbxl> <out.rbxl> [changes.txt]

`build.sh` needs LUNE and PY (see its head) and writes `build/*.rbxm` (not in the repo). `look.py` and `look.luau` draw somebody in any pose, `demo.py` the whole kit. The edit starts from 200 and refuses a map
where the people can move already (attribute `GenteViva` of `Workspace.Map`).

| | |
|---|---|
| `kit.py`, `pack.py` | the shapes of every piece and everything they hold |
| `people.luau` | puts one person together; who is who |
| `old.luau` | where the old ones had their feet |
| `ground.luau`, `ways.luau` | what they stand on, who walks where and whether the way is free |

La Chispa stands on the strip as a person with joints now (`LaChispa`, five poses); her five copies in `ReplicatedStorage.ArranconesCarrera` are gone. Gone with the old people: the tags `ArranconesPublico`,
`ArranconesCuadros`, `CarrilPublico`, `CarrilBanda`.

## Checks
- `filecheck.py`, `driving-tests/clear_way.luau` (nobody stands where somebody drives), in-game comparison against the list of changes (`016_stores/verify.py`).
- `driving-tests/`: `people.sh` (everybody at every kind of moment: joints, feet on the ground, hands where they belong, nobody through another), `pace.luau`, `run.luau`, `race.luau`, `photo.luau`, `cabin.luau`,
  both servers with made-up players, `screen/check.sh` (all phones).
- In the real engine: `cloud/strip.luau` and `cloud/races.luau` (`ride`, `photo`, `times`, `people`...).
- Driving without a race is the same as in 200, letter by letter: every vehicle through `quick`, `handling`, `slides`, `tricks`, `nitro`, `horse` and `mounted`, with both versions of the scripts.

## Ideas, nothing decided
The photo finish as a still picture to share, a tournament with rounds.
