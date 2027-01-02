# 022: the plaza of Los Mochis (only planned)

**Nothing of this is in the game.** What Eze wants: `BRIEF.md`. The layout was drawn on the live map (version 209) and sent to Eze on 2027-01-02.
Building needs Eze's yes to the layout, publishing another one.

Still missing from Eze (asked for on 2027-01-02): the two screenshots with the yellow marks and the photo of the church. They never arrived in the session, so the yellow lines
below are read from the brief, and the church from what is written about the real one.

To see the layout again: `LUNE=... PY=... FONTS=... drawing/draw.sh <fresh download of the live place> <folder outside the repo>` (about 15 seconds). It makes `layout.png` (from above,
with numbers), `looks1.png` and `looks2.png` (from the ground). Every measure of the plaza is in `drawing/parts.py`, in studs of the map; what goes away is `cut` in `drawing/plaza.py`.

## The layout
Floor x 546 to 800, z 52 to 352, height 0.62 (like the sidewalks); east of it the malecón, x 800 to 848, goes on to z 352. The main walk runs along x 670 from Blvd. Rosales to the church,
the cross walk along z 172 from Av. G. Leyva to the sea.

| | what | where (x, z) | whose idea |
|---|---|---|---|
| 1 | church, looks north onto the plaza; 53 wide, gable 56 high, bell tower 95 high on the left of whoever looks at it; ends at z 350, before the rock | front at (670, 264) | Eze |
| 2 | kiosko, the banda (8 musicians) plays in it | (670, 172) | Eze |
| 3 | donors, "La Cooperacha": wall with the boards ESTA SEMANA and DE SIEMPRE, four piggy banks 10, 50, 100, 500 Robux | around (600, 99), wall x 571.5 | Eze; the piggy banks are an idea |
| 4 | Top de la semana: boards CARRERAS, CLIPS, HORAS EN VIVO, podium with the three best | around (747, 99), boards x 784.5, podium x 762 | Eze; the podium is an idea |
| 5 | big old tree with the carts: elotes, raspados, churros, balloons | (592, 172) | Eze |
| 6 | fountain | (748, 172) | Eze |
| 7 | market stalls under tarps; "Mandados del mercado" starts here | x 560 to 619, z 220 to 338, pad (551, 240) | idea |
| 8 | gardens with the big flag, which stands on the dunes today | (755, 288) | idea |
| 9 | rail to tie the horses to, trough | x 757 to 784, z 217 | idea |
| 10 | the malecón goes on along the plaza, with a deck to the beach | deck x 848 to 874, z 158 to 186 | idea |
| 11 | everybody who comes to the Mochis side arrives here | (670, 64) | needed: today's spot goes away |
| 12 | eight parking bays at the dead end of Av. G. Leyva | x 521 to 538, z 262 to 346 | idea |
| A | Gimnasio El Plebe, turned around, door to Blvd. Rosales | x 542 to 638, z -150 to -52 | Eze |

25 shade trees and the palms, 85 white iron benches, 85 lamps, papel picado over the main walk and around the kiosko, about 90 people who move (rule of edit 020).
Green strip in front of the rock, z 352 to 372. The plaza could carry the name of the real one, Plazuela 27 de Septiembre, on a small tile: no LOS MOCHIS letters.

**Which square for the gym?** The brief says "across the street into the marked square". Read as A, the block with Mercado and Museo. If Eze means another one, only the gym's place changes.

## What stands there today, and what happens with it
| today | does something? | with the plaza |
|---|---|---|
| small plaza with fountain, kiosco, beige Parroquia (`LosMochis_v4.2_Centro`, x 543 to 637, z 52 to 196) | `Spawns.Spawn_Mochis` (590, 132): everybody on the Mochis side appears there; third stop of "Mandados del mercado" (590, 136) | goes away; arrival at 11; the stop moves to the kiosko |
| Gimnasio El Plebe (x 713 to 787, z 52 to 131) | mission "Entrenar box", `Pad_b_gym` (750, 48) | moves to A with its pad |
| Mercado (x 542 to 638, z -150 to -52) | mission "Mandados del mercado" starts there, `Pad_b_mercado` (570, -62) | goes away; the mission starts at the stalls (7) |
| Museo (same block) | nothing | goes away |
| Dunas El Ingenio (x 589 to 864, z 190 to 375), with 74 bushes, 12 whip flags, two camps, signs, Mirador de Dunas | nothing of a mission | goes away, down to the floor; **only these dunes**, the ones of the river stay |
| Renta Off-Road (`LosMochis_v4.13_Renta_OffRoad`, x 702 to 786, z 312 to 370): Razer, Canam, Cuatrimoto, Arenero | **yes: the only place to rent them** | proposal: moves to the Dunas del Río (x 63 to 197, z -379 to -144), with its messages in `vehicleServer` |
| end of the malecón | "Vlog en el malecón": `Pad_b_vlog` (806, 64), first stop (806, 332) | both lie on the longer malecón; only to be reached on foot or on the horse: try whether 190 seconds are still enough |
| end of Blvd. Centenario (z 44 to 252), C. Zaragoza between Av. G. Leyva and the malecón | streets | close |

Scripts that know these places: `MissionSystem` (two stops, lines 136 and 154), `vehicleServer` (texts of the rental, where a vehicle comes out), `StreamHUDv2` (`PLACES`: "iglesia"; the chat could know
plaza, kiosko, donors, weekly top). Tests that drive on these dunes: `World.at("dunes")`, `cloud/climb.luau`, `cloud/spawn.luau`.

## How it is meant to work
- **Walking and horses only.** An own collision group for the horse; an invisible wall stops everything else with a motor; what one sees are bollards. Whoever presses MOTO inside gets it at the nearest entrance,
  CABALLO right there. A vehicle that is called, parked or pushed may never end up inside.
- **Donors.** Four developer products (10, 50, 100, 500 Robux): a purchase counts once, also when the player leaves right away. Boards of the week and of all time; title over the head, for instance PILAR DE LA PLAZA
  (fits everybody); the banda plays a fanfare. Nothing one gets makes anybody stronger or faster.
- **Top of the week**, Monday to Sunday, also in the MENÚ: race wins (a tougher rival counts more), clips (only so many a day count), hours live (only while one does something).
- **Prizes, proposal.** In each list: first $2,500, second $1,500, third $1,000, fourth to tenth $300; one prize per person and week, the best one. So at most $2,500 a week, less than the $4,200 that races and games
  together can pay in a week (7 x $600). Title for a week, for instance LEYENDA DE LA PISTA / DEL CLIP / DEL EN VIVO. Nothing by chance, no bets.
- **Light.** The sun of the game goes from east to west almost overhead: a front that looks north never gets direct sun. The church needs hidden lights in front of it with the attribute `AlwaysOn` (`DayNightCycle`
  switches all others off by day).

## Order of work after the yes
1. Fresh download. Map: take away, sand down to the floor, close the rock to the ground behind it, build, move gym, flag and rental. Saved only.
2. Scripts: places of the missions, arrival, horse and bollards, rental, chat; then donors; then the week's lists, prizes and the board in the MENÚ.
3. Checks: the pipeline's, `script_places.luau`, `people.sh` (and `cloud/strip.luau WHAT=people`), missions that start or stop here, `cloud/climb`, `cloud/spawn`, `cloud/stores`, `screen/check.sh`, and that the drag strip stays hidden
   (`cloud/hidden_view`, `hidden_track`, `rock_ends`). Speed on a phone: the plaza stands where everybody arrives, so count parts and people there first.
4. Map and scripts are saved and published together, after Eze's second yes.
