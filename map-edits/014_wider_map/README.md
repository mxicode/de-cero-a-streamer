# The wider map (a plan, 2026-12-28: not built yet, waits for Eze's yes)

Eze: "Can we make the map broader? Streets are to small for a speeding car help me plan a better map". Measured and tried out
on the list of parts of version 187. Nothing in the game has changed.

**Why it feels tight.** The boulevard is 40 studs wide, every other street 20 to 24; the Toro is 8.4 wide and 18.8 long. On
the best line it gets round a street corner at 68 studs/s (42 mph) of its 145 (90 mph).

## The three steps (each one can be published by itself, in this order)

1. **Wide streets.** Avenues 24 -> 56 (4 lanes), boulevard 40 -> 88 (6 lanes), the street of the Colonia 20 -> 44, round
   corners of radius 20 with the sidewalk along them. The blocks are not rebuilt: they move apart, each one in one piece.
2. **Freeway around the whole map.** 100 wide, 3 lanes each way, a rounded rectangle: middle line x -1166 and 1036, z -960
   and 860, bends of radius 320, 7,495 studs a lap. It crosses the drag strip on a bridge 18.6 high behind the finish line
   (climbs over 300 studs, comes down over 380 in the bend). Joins the city at the Expressway, the boulevard (longer, over
   the beach), a new road along the border and one to the drag strip, which gets a longer run-off.
3. **Mountain road.** 40 wide, about 1,480 studs, from the end of Av. Main Sur over the sierra to the freeway behind the
   lagoon, up to 73 high, 14% at the steepest, bends for sliding (one is still too tight: radius 24).

Later, if it should be bigger still: the two cities can move apart with a desert highway between them.

## How the blocks move (`layout.py`)

Every street is a cut: what lies beyond it moves away from the river (x = 0) and the boulevard (z = 0) by as much as the
street gets wider. All steps are multiples of 4 studs, because terrain can only be moved by whole voxels. Avenues move each
side by 16, the boulevard by 24, the Colonia by 12, so the edge of the city ends up 96 further out in x, 56 or 80 in z. The
speedway, stadium, horse track, drag strip, arena, Cerro, dunes, sierra, lagoon and burnout arena move as one piece. The ring
track and the sea go further out to make room for the freeway (x -192 and +316, z -196 and +80). The map grows from
2,269 x 1,950 to 2,777 x 2,226 studs (140%).

    lune run map-edits/014_wider_map/list_parts.luau <place.rbxl> <parts.txt>
    python3 map-edits/014_wider_map/layout.py <parts.txt>       # size, and which parts would stand in a new road

## What was checked

- Of 34,696 parts 384 would stand in a new road: traffic lights, posts, palms and booths of the medians and customs, benches,
  pieces of the border fence and of the drag strip's fence. No building. Those move or are built new.
- With the real physics (`../driving-tests/streets.luau`), best line: a corner between two avenues at 144 going in and never
  under 122 studs/s (89 and 76 mph). A lap of the freeway with the foot down, bridge included: Toro 51.5 s, Pony 61, slingshot
  75, motorcycle 156, never off the line by more than 1.5 studs, never in the air.
- Eight places in both cities: 7 to 19% fewer parts within 1,024 studs than today (new road not counted), because things
  stand further apart.

## To watch when building

- Fixed places in scripts have to move the same way: `MissionSystem` (routes), `RaptorGratis`, `ArranconesCarrera`, `Chute`,
  `BurnoutArena`, `futbol1v1`, `SpeedingVibesGarage`, `vehicleServer`, `Camera`, `Drive`, the client script (read each one), and
  the test scripts in `../driving-tests/cloud/`. Trips get about 15% longer: missions need a little more time.
- Not tried yet: the terrain in the real file, and how the game really looks. Both need the pipeline and Eze's phone.
