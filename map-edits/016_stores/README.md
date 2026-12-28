# Stores of the city: what is there and what gets replaced (plan, nothing built yet)

Eze, 2026-12-28: "I'd like for everything that's on the map to have use for", "an equally set city on both sides but each having its own essence".
Counted in the live map (version 191). Before building: Eze's yes to the swaps. Before publishing: another yes.

## The count
37 businesses in Texas, 37 in Sinaloa; 4 and 8 of them do something today. "(goes)" = replaced in the proposal below.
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

## The proposal
| | Texas | Sinaloa |
|---|---|---|
| Cell Connect: first phone, streaming gear | north wall of the mall, what one sees at the start (-172, -477): blank today, x -216.5 to -133.5, z -433.5, 26 high; the three small shops behind it (Perfumes, Lentes, Moda; z -426) go | corner by the plaza, today Barbería Los Plebes (x 450 to 478, z 47 to 82; the side wall x 478 looks at the plaza); the barber moves next door, where Electrónica Digital is. The start is at (590, 132) |
| Mini games | arcade in The Whiskey Room (x -472 to -432, z -387 to -351, open front to the east) | billar in Mueblería El Fuerte and Llantera y Taller joined (58 x 35, room for about six tables) |
| Bar and restaurant | Michelabs in Cantina El Tequilazo | clamatos in Mariscos La Palma (Eze picks the name) |
| Stream studio | in Celulares y Accesorios (otherwise a second phone store); the Escuela mission could start there | Estudio de Stream, stays |
| Track | the Speedway needs a lap race | the hidden drag strip has its races |

First phone: a new player starts with 0 feria and is live from the first second today (`Streaming`: "EVERYONE IS ALWAYS LIVE"). Idea: one job (they pay 250 to 600), then the phone, then live. Whoever has played before keeps everything.

## What is ready for giving every store a use
- 93 models carry the tag `Business` (attributes `BusinessName`, `BusinessType`, `Side`, `Owner` = empty) and 88 counters the tag `BusinessCounter`; no script uses them yet. `businesses.luau` lists them with place and size: `lune run map-edits/016_stores/businesses.luau <place.rbxl>`.
- Club Medianoche stands three times on the same spot (327, 239 and 50 objects; the one with 239 holds the VIP floor). Clean it when the Zona Rosa is touched, ask first.

## Rules of Roblox that matter here (read in search results only, the pages do not open from the cloud session)
- **Alcohol**: showing it, or places that sell it, makes a game "Restricted": nobody under 18 can play it. The game is rated 13+ and shows alcohol in about ten places (Cantina El Tequilazo, The Whiskey Room, Rooftop 956, Sports Bar El Gol, Club Medianoche, Club Las Palmas, the wine sign of La Hacienda Prime, SIXSEVEN, the beer tent of the horse track, the birria truck at the drag strip). Clean that before the game opens to everyone.
- **Real brands** on signs count as advertising since 2026-05-04: they have to be registered with Roblox before players see them, with stricter rules for players under 13 (`PolicyService`, `AreAdsAllowed`). The game is private today.
