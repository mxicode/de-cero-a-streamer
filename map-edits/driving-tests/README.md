# Driving tests

A small simulator for the car physics (`src/shared/Vehicle/Physics.luau` and `Specs.luau`). It runs with Lune, no
Roblox needed, and uses the real physics module, so a change can be checked in seconds.

    lune run quick.luau                 # every vehicle: launch, top speed, brakes, cornering
    lune run quick.luau Toro            # one vehicle
    lune run handling.luau all          # steering response, slalom, handbrake turn, donut, drift, curbs, jumps,
                                        # hills, and the same drive at different frame rates
    lune run handling.luau Toro drift   # one vehicle, one test
    lune run trace.luau Toro 6 5        # launch, step by step
    lune run slides.luau Resortera      # drifting: slide held at a stick position, following the stick, swinging side to
                                        # side, letting go, handbrake turns, donuts, hills, mashing the buttons
    lune run slides.luau RazerXP hold dirt full     # one test, one surface, with every garage upgrade
    lune run slide_trace.luau RazerXP dirt 50       # one slide step by step: what the driver's hands and feet do

`layouts.luau` holds each vehicle's wheel positions, measured from the models in the place.

## On the real map, with the game's own scripts: `cloud/`

These run in a throwaway copy of the place with Luau Execution (nothing is saved), always with the scripts of this repo
instead of the ones the place was published with. `world.luau` plays the part of a
player's device (character, keys, fingers, gamepad, frame loop) and the game's real client and server scripts run on
top of it. Roblox's physics does not run there, so `World.step` moves each vehicle by the force and twist the driving
script asked for, plus gravity and a simple box against walls and ground. What only the real engine can show (how two
cars push each other, how it feels) has to be tried in the game.

    python3 cloud/pack.py cloud/smoke.luau CARS=Toro,Pony > /tmp/t.luau
    ../pipeline/luau_run.sh 136078190015044 latest /tmp/t.luau

| Test | What it checks |
|---|---|
| `smoke.luau` | the whole life of a vehicle: get on, launch, brake, reverse, hit a wall, on its roof, in the river, under the map, on a pole, get off while rolling, back on, park |
| `routes.luau` | every vehicle over the streets of both cities, the oval, the drag strip and its return lane, ramps and motocross (`ROUTES=McAllen,Strip`). The slingshot, the rental Razer and others get stuck at the motocross landing wall (x -724): known, not a driving problem |
| `phone.luau` | fingers on a phone (`TOUCH=1 CAR=Pony`): pedals, steering pad, sliding onto DERRAPE and NITRO, looking around, extras, BAJAR |
| `extras.luau` | camera views, gauges, garage upgrades, the garage lift with you in the car, rentals on display |
| `view.luau` | what another player sees and hears of your car |
| `rewards.luau` | which jumps and donuts the stream pays for |
| `rig_check.luau` (with `bundle.py`) | that putting wheels and arms on joints moves nothing |
| `trace.luau` | one vehicle on one route, frame by frame, to find out why something happened |
| `drive_map.luau` (with `bundle.py`) | the physics alone on the real map, without the game's scripts |

Vehicle names: `Toro Pony Resortera OldPickup MamalonaUsada RazerXP Moto Renta_Razer Renta_Canam Renta_Arenero
Renta_Cuatrimoto`. Give each run two vehicles at most (it has to finish in about a minute) and start at most five runs
at once, 1.5 seconds apart.

In the game itself: three quick taps on the gauges show a line of numbers (frame rate, how far the real car is from the
simulated one, how squeezed each wheel is, surface, sounds that arrived). A screenshot of it helps to find problems.

## Where the driving code is

`src/shared/Vehicle/`: `Physics` (the simulation), `Specs` (one design sheet per vehicle: start here to change how one
drives), `Drive` (moves your vehicle), `Ground` (what is under the wheels), `Rig` (joints of wheels and suspension),
`Setup` (server side), `Controls`, `Camera`, `Dash`, `Ui`, `Effects` (sound, smoke, skid marks), `Others` (everybody
else's vehicles). `vehicle client` puts them together; `TrucaControl` and `vehicleServer` prepare the vehicles.

## Sliding

Vehicles with a `slide` table in their sheet (the slingshot and both Razers) have a driver who holds the slide the stick
asks for: his hands counter-steer and his feet work the gas, at every step of the simulation (SLIDING in `Physics`).
Vehicles without that table never run that code. The numbers worth changing:

| In `slide` | What it does |
|---|---|
| `angle`, `angleLoose` | how far the tail comes out with DERRAPE + gas and the stick all the way, on the road and on dirt or sand (degrees) |
| `angleTurn` | the same with DERRAPE alone: a handbrake turn |
| `pace`, `paceLoose` | speed held in a full-stick slide, as a part of the top speed (higher = wider circles) |
| `donut` | speed of a donut from standing (higher = bigger) |
| `quick`, `swing`, `follow` | how fast the tail follows the stick |
| `power`, `spin` | how far the tail steps out on loose ground with the gas alone |
| `guard`, `guardMost` | the hidden push that stops a spin: from how many degrees past the wanted angle, and how strong at most |

After a change run `slides.luau` for that vehicle, stock and `full`: the slide should hold within a few degrees with
`help 0%`, and mashing the buttons should not end in spins.
