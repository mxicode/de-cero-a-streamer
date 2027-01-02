# Edit 022: the plaza of Los Mochis, Plazuela 27 de Septiembre

What Eze wants: `BRIEF.md` (Eze's own words). The layout was drawn on the live map and sent on 2027-01-02; Eze said yes to all of it, the ideas of this chat included. Live since version 211 (2027-01-02, Eze's own yes).
**Map and scripts belong together**: the server does nothing of the plaza on a map without the attribute `PlazaMochis`, and the new map with the old scripts would let every car in.

Still missing from Eze (asked for twice): the two screenshots with the yellow marks and the photo of the church. So the church is made from what is written about the real one
(white, bell tower with a dome on the left, arched door, cross on the gable, balustrade, three tall arched windows), and the gym stands on the block where Mercado and Museo stood.

## What stands where
Every measure the scripts need is in `src/shared/Plaza.luau`; map edit, server and phones read them there. Trees, benches, lamps and bins: `lugares.luau`.

| | what | where (x, z) |
|---|---|---|
| 1 | church Sagrado Corazón, looks north onto the plaza, forecourt with steps; one can go in: pews, altar, candles to light | front z 264, x 643 to 697; forecourt x 622 to 718, z 226 to 266 |
| 2 | kiosko with the banda (8 musicians, four pieces one after the other, people listen and dance) | (670, 172) |
| 3 | La Cooperacha: wall with the boards DE SIEMPRE and ESTA SEMANA, four piggy banks (10, 50, 100, 500 Robux), two on each side so that none stands in front of the names | wall x 571.5, z 74 to 124; pigs x 589 to 606, z 82.5 to 85 and 113.5 to 115.5 |
| 4 | Top de la semana: boards CARRERAS, CLIPS, HORAS EN VIVO and the podium with the three best | boards x 784.5, podium (762, 90 / 99 / 108) |
| 5 | big old tree, carts that sell: elotes, raspados, churros; balloons, bolero, domino | (592, 172) |
| 6 | fountain; throw a coin for $5 | (748, 172) |
| 7 | market under tarps; "Mandados del mercado" starts here | x 560 to 619, z 220 to 338; pad (551, 240) |
| 8 | garden with the big flag | (755, 288) |
| 9 | rail with three tied horses, trough | (770, 220) |
| 10 | the malecón goes on along the plaza, with a deck to the beach | x 800 to 848, z 124 to 352; deck x 848 to 874, z 158 to 186 |
| 11 | everybody who comes to the Mochis side arrives here, looking at the church | (670, 64) |
| 12 | parking at the dead end of Av. G. Leyva | x 521 to 538, z 262 to 346 |
| A | Gimnasio El Plebe, half a turn, door to Blvd. Rosales | x 542 to 638, z -150 to -52; pad (590, -47.5) |
| R | Renta Off-Road del Río, in front of the river dunes | lot around (236, -285), vehicles come out at (203, -265) |

25 shade trees and the palms, 42 benches (104 seats with those of the church), 49 lamps, papel picado over the main walk and around the kiosko, 130 people who move. No LOS MOCHIS letters, as Eze asked; a small
tile carries the name of the real plaza. The drag strip stays hidden: see "Checks".

## What went, what moved, what was written anew
- **Gone** (898 parts): the small plaza with fountain, kiosco and beige Parroquia, Mercado, Museo, Dunas El Ingenio with their bushes, whip flags, camps and Mirador (the dunes at the river stay), the end of
  Blvd. Centenario (it ends at z 44 now) and C. Zaragoza. Nothing of it did anything except what the next lines say.
- **Moved:** the gym with its pad ("Entrenar box"), the rental with its four vehicles and the message that says where it is, the pad of "Mandados del mercado" (its last stop is the kiosko now), the arrival `Spawn_Mochis`, the flag.
- "Vlog en el malecón" starts where it did, (806, 64); its first stop (806, 332) lies inside the plaza, so one gets there on foot or on the horse. On foot the whole round is about 1,300 studs, 80 of the 190 seconds.
- **Two light towers of the drag strip** (x 994 and 1092, z 512) are 11 studs shorter: the dunes had hidden their heads from four streets.

## Who may come in
Walking and on a horse. What one sees are green posts and four small signs; what stops a motor are walls nobody sees (`src/server/Plaza`), in a collision group of their own, so feet and hooves go through. Something with a
motor that stands inside all the same (called, pushed, thrown) is put on the nearest street within two seconds. MOTO pressed inside: it waits on the street, with its rider on it. CABALLO comes right there. Horses don't go
into the church nor up to the banda. Groups: `ColisionVehiculos` (`Caballos`, `SoloMotor`, `SoloCaballo`).

## Donors
Four **developer products** have to exist in the Creator Hub, named `Cooperacha 10`, `Cooperacha 50`, `Cooperacha 100`, `Cooperacha 500`, with these prices. The game finds them by their name when a server starts and then every ten
minutes until all four are there: no number to copy, nothing to publish again. Until then a piggy bank answers "Este cochinito abre muy pronto". Our API key may not create them (403), only Eze can, or give the key the permission "developer products".
In the Creator Hub: Creations, the game, Monetization, Developer Products, Create developer product: name, price, save, four times (https://create.roblox.com/docs/production/monetization/developer-products). Buying costs real Robux, for Eze too.
- `MissionSystem` counts a purchase once, also when Roblox asks again or the player leaves right away, and keeps `Donated`, `DonWeek`, `DonWeekSum` with the rest of the player.
- What one gets: the name on the wall, a title over the head (PILAR DE BRONCE from 10, PLATA 50, ORO 100, DIAMANTE 500 Robux in all), a moment of fanfare, confetti and bell that everybody in the plaza sees. **Nothing that makes anybody
  stronger, faster or richer.** The boards say so, too.

## The top of the week
Monday 0:00 UTC to Sunday, as at both race tracks. Three lists: races won (cars and horses; over the same player at most 5 a day), clips (at most 20 a day), time EN VIVO in which somebody really plays. The boards in the plaza, and the same ones
in the window TOP of the MENÚ, from anywhere.
- **Prizes:** in each list 1st $2,500, 2nd $1,500, 3rd $1,000, 4th to 10th $300; one per player and week, the best place they have. Paid exactly once, also if somebody only comes back weeks later (`Economia` "premio").
- **Title** for the week after: LEYENDA / ESTRELLA DE LA PISTA, DEL CLIP, DEL EN VIVO, TOP 10 DE LA SEMANA.
- On the podium stand the three best of all lists together, with their own avatars. A race counts on the boards nine seconds after it, so nobody reads who won before the photo finish shows it.
- Nothing by chance, no bets. Kept in the DataStore `DeCeroAStreamer_Plaza_v1`.

## What lives there (`src/shared/Plazuela/Ambiente`, every phone by itself)
Banda, water, flag, horses, bell at 6, 12 and 18 hours, church windows that shine outside at night and inside by day, candle, coin, what happens when somebody gives. 0.1 to 0.2 ms a frame, nothing at all further than 260 studs away.
The sun of the game never shines on a front that looks north: the church has hidden lights in front of it with the attribute `AlwaysOn` (`DayNightCycle` switches all others off by day).

### Sounds
All from Roblox's licensed library (Pro Sound Effects; the music APM), listed in `Plazuela/Sonidos.luau` with seconds and volume: bell of a real church tower, water of a fountain, children in a park, people talking, applause, coin, splash, and for the
banda "Viva México", a danzón, "La Cucaracha" and "Jarabe Tapatío". Searched with `AssetService:SearchAudioAsync`, measured for loudness, cut to the good seconds. After a change run `cloud/recordings.luau`.

## The shapes (`forja/`)
76 things (church, kiosko, fountain, piggy banks, trees, benches, carts, stalls ...), 257 parts, about 490,000 triangles in all where they stand: as much per square stud as the two race tracks. Python makes the shapes,
Roblox's cloud turns them into parts:

    PY=<python with numpy, scipy, scikit-image, manifold3d, shapely 2.1+> FONT=<Montserrat-900.ttf> forja/build.sh        # about a minute; needs Roblox's cloud
    PY=... python forja/leer.py                                                                                          # compares what came back with what was sent
    lune run map-edits/022_plaza.luau <fresh download> <new file> changes.txt terrain.txt                                 # the edit itself, a few seconds

`forja/build/` is not in the repo (`.gitignore`): build it before running the edit. The people come from `../020_people_move/build.sh`.
To look at the map without Roblox: `drawing/` (`draw.sh` = the layout as it was sent; `world.py` + `view.js` = pictures of any place file, `NIGHT=1` at night).

## Checks (README of `../driving-tests`)
- `cloud/plaza.luau`, six parts: every vehicle at full speed and nitro against every side 117 times (none gets in), the horse everywhere, the guard, calling MOTO and CABALLO at 119 places inside, Roblox's own path finder to 25 places, all 104 seats free,
  piggy banks, candle, coin, podium, what the phone draws.
- `top_server.luau` (lists, prizes, purchases with a store that fails now and then), `screen/check.sh plaza` (window, boards, buttons, purchases, chat on 13 screens), `people.sh`, `clear_way.luau`, `cloud/stores.luau`, `cloud/strip.luau WHAT=people` with places in the plaza.
- **The drag strip is hidden better than before**: `cloud/hidden_view.luau` finds something of it from 4.1 % of the places on the streets (7.1 % in version 209) and from none in the plaza or on the beach.
- After an edit here: all of these, and `wide_streets.luau` for Av. G. Leyva and the boulevard.

## To do
- When the photo of the church comes: compare, give it its real face (`forja/iglesia.py`).
- When the marked squares come: if the gym belongs somewhere else, only `moves.luau` changes.
