# Stores of the city (map edit 016 and the scripts that belong to it)

Eze, 2026-12-28: "I'd like for everything that's on the map to have use for", "an equally set city on both sides but each having its
own essence". Then, to the proposal: "Yes let's do Clamatos & wings instead of beer" = the four swaps below, drinks without alcohol,
and the alcohol signs and bottles off the rest of the map. Built from live 191; **live since version 193** (2026-12-28; 192 = the new map
with the old scripts: never publish that one).

## What was built
| | Texas | Sinaloa |
|---|---|---|
| **Cell Connect**: first phone, better phones, streaming gear | in the north wall of the mall, what one sees at the start: x -198 to -146, z -439 to -412 (Perfumes, Lentes and Moda behind it went) | corner by the plaza: x 448 to 483, z 47 to 84, two fronts. Barbería Los Plebes moved next door, Electrónica Digital went |
| **Mini games** | arcade in The Whiskey Room: x -472 to -429, z -392 to -346. 18 machines (TRAFICAZO, LLUVIA DE TACOS, ¡PÉGALE AL TOPO!), two air hockey tables, boards with the records | billar in Mueblería El Fuerte and Llantera y Taller, joined: x 419 to 481, z -84 to -47. Four tables to play on, against the house or a friend |
| **Restaurant** | Michelabs in Cantina El Tequilazo: x -404 to -366, z -366 to -316, with the game PREPÁRALO TÚ | Clamatos & Wings in Mariscos La Palma: x 329 to 361, z -84 to -47, with the game ALITAS DEL DIABLO |
| **Stream studio** | in Celulares y Accesorios: x -275 to -240, z 268 to 297. Classes start there (`a_mentor`) | was there (x 384 to 417, z 47 to 84); its door is open now |

Also: new job spots `Pad_a_cell` (-184, -440), `Pad_b_cell` (459, 48) and `Pad_a_mentor` (-276, 280); the street lamp in front of the
billar's door stands 6.6 studs further west (x 443); the attribute `Tiendas = 1` on `Workspace.Map`.
Off the rest of the map (`no_alcohol.luau`): bottles became glasses of juice or went; the words beer, bar, cantina, wine and tequila went
from the signs of the Rooftop, El Gol, La Hacienda Prime, the clubs, the border, the horse track (`Carpa_BEER` is `Carpa_AGUAS` now),
SIXSEVEN (sodas and snacks) and the birria truck.

## How it works
- **The numbers of everything** (prices, what a phone or a dish brings, what a game pays) are in `src/shared/Stores/Goods.luau`.
- **The first phone.** Somebody who has never played has no phone: nobody watches yet. The green light leads to a first job at Cell
  Connect that pays 300, the first phone costs 300, and with it they are EN VIVO. **Whoever has played before keeps everything and has
  the first phone already** (`Streaming`: `tel` in the save; `MissionSystem`: attribute `SinPartida`). Without the store on the map
  everybody has a phone, as before. Eze has a button VER COMO NUEVO at the counter (only the owner sees it): the game as somebody new
  sees it, nothing of it is saved.
- **Eating on stream** brings 15 to 50 % more people for 3 or 4 minutes; the last dish counts.
- **Games are free to play** and pay feria for points, all together at most 600 a day (`Goods.GAMES_A_DAY`). The server throws out
  scores nobody can make.
- What the scripts look for on the map (CollectionService tags):

| Tag | On | Attribute | Script in `src/server`, `src/client` |
|---|---|---|---|
| `CellConnect` | 6 counters, 2 walls | `Ver` = celulares, equipo | `CellConnect` |
| `Comida` | 3 registers in each restaurant | `Menu` = michelabs, clamatos | `Comida` |
| `ArcadeCabinet` | 18 machines, 2 hockey tables, `MesaLab`, `MesaReto` | `Juego` = trafico, tacos, topos, hockey, preparado, alitas | `Juegos` (the games: `src/shared/Stores/Games`) |
| `ArcadeRecords` | 3 boards | `Juego` | `Juegos` |
| `MesaBillar` | the cloth of 4 tables | | `Billar` (balls and the house: `Stores/Pool`, the screen: `PoolScreen`, sounds: `PoolSounds`) |

- The size of a pool table, its pockets and where the balls lie are written twice: in `Pool.luau` and in `billar.luau` here. Change both;
  `cloud/stores.luau` compares them.
- A store window closes when one gets on something and hides the other buttons in the world. While the billar is open, the chat ends above
  the table (attribute `Piso` on `StreamHUD`) and the watermark goes on its wood (`MarcaEn`).

## Files
`../016_stores.luau` is the edit (`lune run map-edits/016_stores.luau <place.rbxl> <edited.rbxl> <changes.txt>`, `ONLY=billar,...` for one
part); here are its parts: `kit` (walls, doors, signs, counters), `cell_connect`, `arcade`, `billar`, `food`, `studio`, `no_alcohol`, `pads`.
`businesses.luau <place.rbxl>` lists the stores with place and size.
**Check in Roblox**: `python3 -I verify.py before.txt after.txt changes.txt [--scripts <planned>]` compares two dumps (`pipeline/dump.luau`)
with the list of changes the edit writes: every difference has to be on it. 191 to 192: 980 things removed, 490 changed, 1,988 new, nothing else.
Then `driving-tests/cloud/stores.luau` (every counter, machine, table and job spot has its button and can be reached on foot) and the parts
`stores` and `billar` of `driving-tests/screen/check.sh`.
**Going back**: version 191 with the `src/` of commit `748d22c`.

## Rules of Roblox that matter here (read in its own documentation)
- **Alcohol** ([content ratings](https://create.roblox.com/docs/production/promotion/content-ratings)): bottles of beer or wine, or a place that sells
  alcohol, make a game "Restricted": only for people whose age was checked as 18 or more. So: no bottles, and not the words beer, bar, cantina, wine.
- **Bets**: playing for stakes is not allowed at any age. The billar and the games cost nothing, pay for points, and nothing is won by chance.
- **Real brands** ([ad integrations](https://create.roblox.com/docs/production/promotion/ad-integrations)): a store that only carries a name and sells things of
  the game is no ad and has to be registered nowhere. It turns into an ad (Ads Manager, Ad integrations, Register; then an "Ad" label, and
  rewards only for players of 13 or more) when it tells about the real thing outside: an address, a phone number, a website, real prices, offers. So
  the stores carry **names (and later logos) only**.

## What is next (Eze has not decided)
- 19 of the 74 businesses do something now (12 before). Next step offered: the lap race of the Speedway, then a use for the others.
- In Sinaloa about nine stores still have a closed door.
- The logos of Cell Connect and Michelabs: plain letters until Eze sends them.

## Fewer, bigger stores (plan of 2026-12-28, nothing built)
Eze: "Instead of having 6 stores in a row, downsize to 3 but giving them that double space ... I will choose which we will keep". The numbers Eze got
to choose with (each row as seen from the street, left first; **bold** = does something today):

| Row (where) | Stores |
|---|---|
| Texas, S 10th St, north side (front z -47, x -473 to -347) | 1 Joyería Oro Valle, 2 Barbería Los Compas, 3 Donas y Café, 4 Panadería La Esperanza, 5 Botas El Charro |
| Texas, S 10th St, south side (front z 47, x -371 to -474) | 6 Café 17, **7 De Cero Wear**, 8 Discos del Valle, **9 Gym del Valle** (two lots already) |
| Texas, Bicentennial Blvd (front x -275, z 172 to 344) | 10 Taquería El Tráiler, 11 Barbería Fade Kings, 12 Tenis y Gorras, 13 Nieves La Michoacana, **14 Stream Studio**, 15 Boutique La Reina, 16 Tattoo 956 |
| Texas, Zona Rosa (42 to 83 wide already) | 17 La Hacienda Prime, 18 Sushi Koi, **19 Arcade**, 20 Rooftop 956, 21 El Gol, 22 Mariscos La Perla, **23 Michelabs**, 24 Club Neón |
| Texas, on their own | 25 Plaza del Valle, **26 Cell Connect** and 27 Cinemas Valle (both in the mall), **28 Speeding Vibes**, 29 BV Hamburguesas, 30 Valle Gas, 31 Club Medianoche, 32 Club Las Palmas |
| Sinaloa, Blvd. Rosales, north side (front z -47, x 271 to 479) | 33 Casa de Cambio, 34 Tiendita 24, **35 Clamatos & Wings**, 36 Tacos Don Tito, 37 Ropa y Tenis, **38 Billar** (two lots already) |
| Sinaloa, Blvd. Rosales, south side (front z 47, x 481 to 292) | **39 Cell Connect**, 40 Barbería Los Plebes, **41 Estudio de Stream**, 42 Raspados El Oasis, 43 Farmacia del Valle, **44 Cibercafé** |
| Sinaloa, on their own | **45 Mercado Municipal**, 46 SIXSEVEN, 47 Gasofa, **48 Speeding Vibes**, **49 Renta Off-Road**, **50 Gimnasio El Plebe** |

Not numbered: 17 food stands, the tracks and the sports fields.

- Suggested (28 stores in the five tight rows become 17; every store that does something stays on its spot and grows to the side):
  1+2 Barbería Los Compas, 3, 4+5 Botas El Charro; 6, 7+8 De Cero Wear, 9; 10+11 Taquería El Tráiler, 12+13 Tenis y Gorras, 14+15 Stream Studio, 16;
  33 becomes Barbería Los Plebes (moves over from 40), 34+35 Clamatos & Wings, 36+37 Ropa y Tenis, 38; 39+40 Cell Connect, 41+42 Estudio de Stream, 43+44 Cibercafé.
- A lot is 25 x 35 in Texas and 28 x 35 in Sinaloa. How big a double is can be seen at the gym (51 x 36) and the billar (58 x 35).
- **Waiting for Eze's choice.** Building needs a yes, publishing another one.

## The count before the swaps
Version 191: 37 businesses in Texas, 37 in Sinaloa; 4 and 8 of them did something. "(goes)" = replaced by this edit. The last column was the idea.
Not counted: houses, parks, offices, library, convention center, museum, church. The missions Car Wash and Escuela have no building.

| Kind | Texas | Sinaloa | Use (idea) |
|---|---|---|---|
| Phones and stream | 1: Celulares y Accesorios *(goes)* | 2: Estudio de Stream **(works)**, Electrónica Digital *(goes)* | first phone, then gear for more viewers |
| Mini games | 0: none | 1: Cibercafé **(works)** | play for feria |
| Racing | 1: Valley Speedway | 2: Arrancones, the hidden track **(works)**, Horse track | Races for feria and followers |
| Boxing gym | 1: Gym del Valle **(works)** | 1: Gimnasio El Plebe **(works)** | Strength for La Pelea |
| Cars | 1: Speeding Vibes **(works)** | 3: Speeding Vibes **(works)**, Renta Off-Road **(works)**, Llantera y Taller *(goes)* | Buy, rent, upgrade |
| Gas | 1: Valle Gas | 1: Gasofa | fill up, nitro comes back faster |
| Restaurants | 9: BV Hamburguesas, Café 17, Donas y Café, La Hacienda Prime, Mariscos La Perla, Nieves La Michoacana, Panadería La Esperanza, Sushi Koi, Taquería El Tráiler | 3: Raspados El Oasis, Tacos Don Tito, Mariscos La Palma *(goes)* | eat on stream, more viewers for minutes |
| Food stands | 4: Papitas y Más **(works)**, Birria Tacos, Elotes y Esquites, Raspas y Aguas | 13: 3 food trucks, 3 at the border plaza, 3 beach carts, 2 at the hidden track, 2 at the horse track | the same, cheaper and shorter |
| Bars and clubs | 7: Club Las Palmas, Club Medianoche, Club Neón, Rooftop 956, Sports Bar El Gol, Cantina El Tequilazo *(goes)*, The Whiskey Room *(goes)* | 1: SIXSEVEN, beer store | dance on stream, get followers |
| Clothes, hair, jewelry | 8: De Cero Wear **(works)**, Barbería Fade Kings, Barbería Los Compas, Botas El Charro, Boutique La Reina, Joyería Oro Valle, Tattoo 956, Tenis y Gorras | 2: Ropa y Tenis, Barbería Los Plebes *(moves next door)* | a new look for your streamer |
| Shopping | 3: Plaza del Valle, mall, Cinemas Valle, Discos del Valle | 5: Mercado Municipal **(works)**, Casa de Cambio, Farmacia del Valle, Tiendita 24, Mueblería El Fuerte *(goes)* | delivery jobs start here |
| Sports | 1: Pickleball | 3: Soccer field **(works)**, Baseball stadium, Volleyball | play a match |

Valley Speedway has no race, only the ramps in the middle pay. Both gyms have a 16 x 16 boxing ring.

## What is ready for giving every store a use
- The models carry the tag `Business` (attributes `BusinessName`, `BusinessType`, `Side`, `Owner` = empty) and their counters the tag
  `BusinessCounter`; no script uses them yet.
- Club Medianoche stands three times on the same spot (327, 239 and 50 objects; the one with 239 holds the VIP floor). Clean it when the
  Zona Rosa is touched again, ask first.
