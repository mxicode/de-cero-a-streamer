# Driving tests

A small simulator for the car physics (`src/shared/Vehicle/Physics.luau` and `Specs.luau`). It runs with Lune, no
Roblox needed, and uses the real physics module, so a change can be checked in seconds.

    lune run quick.luau                 # every vehicle: launch, top speed, brakes, cornering
    lune run quick.luau Toro            # one vehicle
    lune run handling.luau all          # steering response, slalom, handbrake turn, donut, drift, curbs, jumps,
                                        # hills, and the same drive at different frame rates
    lune run handling.luau Toro drift   # one vehicle, one test
    lune run trace.luau Toro 6 5        # launch, step by step

`layouts.luau` holds each vehicle's wheel positions, measured from the models in the place.

## On the real map, with the game's own scripts: `cloud/`

These run in a throwaway copy of the place with Luau Execution (nothing is saved). `world.luau` plays the part of a
player's device (character, keys, fingers, gamepad, frame loop) and the game's real client and server scripts run on
top of it. Roblox's physics does not run there, so `World.step` moves each vehicle by the force and twist the driving
script asked for, plus gravity and a simple box against walls and ground. What only the real engine can show (how two
cars push each other, how it feels) has to be tried in the game.

    python3 cloud/pack.py cloud/smoke.luau CARS=Toro,Pony > /tmp/t.luau
    ../pipeline/luau_run.sh 136078190015044 latest /tmp/t.luau

| Test | What it checks |
|---|---|
| `smoke.luau` | the whole life of a vehicle: get on, launch, brake, reverse, hit a wall, on its roof, in the river, under the map, on a pole, get off while rolling, back on, park |
| `routes.luau` | every vehicle over the streets of both cities, the oval, the drag strip, ramps and motocross (`ROUTES=McAllen,Strip`) |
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
