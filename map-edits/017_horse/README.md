# The horse (edit 017)

Eze, 2026-12-31: "I'd like to add a horse as a transport. The horse needs to be as fast and strong as the motorcycle".

Live since version 196 (2026-12-31, after Eze's yes). 194 = the two horses with the old scripts, 195 = with the new ones except the hot
engine, see below: publish neither. The way back is version 193 with the `src/` of commit `62cfcf0`.

## What there is
Two horses in `ServerStorage.Vehicles`, nothing in the world changes: `Caballo_McAllen` (sorrel, western saddle, orange blanket) and
`Caballo_Mochis` (black with white stockings, charro saddle, blanket in green, white and red). `vehicleServer` copies the one of the
player's side when CABALLO is tapped. It is free, like the motorcycle, and only one of the two is out at a time.

**As fast and as strong as the motorcycle, always.** Its sheet (`Caballo` in `Specs`) starts from the motorcycle's, and the garage gives it
the numbers of the motor, the turbo and the nitro level the player's motorcycle has. Measured side by side in the cloud
(`cloud/horse.luau WHAT=garage,spurs`): the same launch, top speed and sprint at every upgrade; the Cerro from twelve sides in the same time.
If the motorcycle ever changes, the horse changes with it. What is its own:

| Button | What it does |
|---|---|
| ARRE, FRENO | go and stop; the gait goes with the speed: PASO up to 7, TROTE 17, GALOPE 31, CARRERA |
| RAYAR | slides to a stop on its hind legs; with ARRE it slides like the motorcycle |
| ESPUELAS | the sprint: the motorcycle's nitro, with its levels; no flames, and Chuy's never overheats it |
| SALTAR | jumps 4 studs high and some 27 far at a gallop, over walls of 3 |
| CABALLITO | the same button while it stands: up on its hind legs. Only to be seen, it goes nowhere |

The stream has its own words for all of it. Its own jump is nice to see but pays nothing; what a ramp or a hill adds does (`HorseKick`,
`HorseJump`, `HorseEvery` in `Streaming`).

## Where it is
`Horse` (how it moves: every bone from the speed, the ground and what one asks for; also used for everybody else's horses), `Hooves` (its
sounds), `Specs` (the sheet, and `jump`), `Physics` (JUMPING), `Rider` (somebody on it, hands on the reins), `Controls`, `Cockpit`, `Dash`,
`Icons` (its buttons and gauges), `Camera` (a little higher; the third view looks between its ears), `Others` (a rider's message says when it
stands up, slides or jumps; the legs are worked out on each phone), `vehicleServer`, `SpeedingVibesGarage`, `Streaming`, `StreamHUDv2`.

A new horse model needs the attributes `IsMoped`, `VehicleKey = "Caballo"`, `HalfLength`, `HalfWidth`, `RiderHip`, `RiderHand`, `RiderGrip`,
`RiderFoot`, `PlateAt` and a folder `Huesos` with one joint per bone (`assemble.luau` writes all of it).

**Its weight stands in its feet on purpose.** The two balls at the axles (`Soporte`) are the heaviest pieces, so with somebody on it the center of
mass is 1.6 studs above the chassis, where the motorcycle has it. Before that a wall threw it back 20 studs, because its rider sits 2 studs
higher. How it rides doesn't change with it (the simulation has its own weight). Test: `cloud/walls.luau`.

## How the model is made
Roblox gives no permission to upload meshes with our key, and meshes with bones are not possible that way. But a solid that the engine
made itself (a union) lives inside the place file, with any triangles, normals and colors. So:

1. `clay.py` = tools to sculpt with (rounded shapes that melt into each other), `horse.py` = the body and its joints, `hair.py` = mane,
   forelock and tail out of strands, `tack.py` = saddle, blanket, girth, stirrups, bridle, `dress.py` = the paint of each look.
2. `solidmesh.py`, `rbxm.py` write the pieces as a Roblox model file; `pack.py` + `assemble.luau` send them through Roblox's engine in the
   cloud (that proves it takes every shape), add the parts the driving needs and one joint per bone (`Huesos`).
3. `readback.py` reads the finished file and compares every piece with what was drawn; `act.py` draws it moving, posed by the game's own
   code (`src/shared/Vehicle/Horse.luau`).

`./build.sh` does all of it (`PY` = a python with numpy, scipy, scikit-image, fast-simplification, lz4, zstandard; `THREE` = three.js for
the drawings). The model files stay out of the repo. A piece Roblox does not take comes back as a plain box: `check_solid.py` finds out why.
Each horse: 38 solids, 33 joints that move and 5 that hold, 21,184 triangles.

Into the place: `lune run map-edits/017_horse.luau <place.rbxl> <out.rbxl> build/Caballo_texas.rbxm build/Caballo_sinaloa.rbxm`.

## Checked
- The place: version 194 against 193 inside the game. Without the two horses every line is the same.
- Version 196 against 193 inside the game after publishing: the two horses, 20 changed scripts and the two new ones, nothing else.
- 44 tests in the cloud, all vehicles, on the test place (version 45, the same map and scripts): no problem.
- Next to the motorcycle: 0 to 40 in 2.15 s and 48 by itself, both. With ESPUELAS (nitro) 64, 68, 72 and 76 at levels 1 to 4, both.
- Climbing: the Cerro from twelve sides 12 of 12, both; the sierra from the front 6 of 9, both; from behind 7 of 9 (motorcycle 6: it
  stops at the same two places and at one more).
- The eight routes of `routes.luau`, the motocross with its long gap too, where the motorcycle gets stuck (it did before this edit).
- Into walls at full speed: thrown back 4 to 7 studs, on its feet again within half a second, like the motorcycle.
- Called 1,300 times all over the map: twice a leg in the rock, never inside a building. This is also better for the motorcycle now: one
  that was called next to a hill stood half inside it 25 to 30 times out of 1,300.
- The screen on every phone and tablet in `screen/check.sh`, and pictures of all three cameras over a street of Los Mochis.
- One of these tests found something older: when Chuy's nitro had overheated the motorcycle, the horse (or any other vehicle) one got on
  next was slow for the rest of the eight seconds. The hot engine belongs to its vehicle now. `cloud/horse.luau WHAT=spurs` forces it to
  happen; the same test with the scripts of before finds it.
- The other vehicles drive exactly as in version 193 (the same tests with the scripts of 193).

What only a phone can tell: how it feels, whether the hoofbeats sound right, whether the camera is pleasant for a long ride.

## Ideas, nothing decided
The horse track of Los Mochis (`Map.LosMochis_v4.15_Carril_Caballos`: stable, corral, stands, 16 simple block horses) has no use yet: races of
two horses there (no bets), the stable as the place where one gets the horse, saddles at Botas El Charro, the new model for the 16 horses.
