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

## The driving screen, the clips and the menus: `screen/`

Runs the game's real interface scripts on thirteen made-up phones, tablets and a PC (`stage.luau`; the vehicle itself is a
stand-in) and works out where everything lands, so it can be checked and seen without a phone.

    LUNE=<path to lune> screen/check.sh             # everything, in a few seconds. Must end with RESULT: OK
    LUNE=<path to lune> screen/check.sh clips       # one part

| Part | What it checks |
|---|---|
| `letters` | no script writes a symbol that phones show as an empty box (the X, the menu lines, small arrows...): those are drawn with `src/shared/Icons.luau` |
| `clips` | a clip that is ready, in the EN VIVO panel: recording, closing with the X, closing by itself, sharing, saving, saying no, no answer, a clip that is gone, the list 🎬, AUTO. And the chat: always full, no message cut in half |
| `fingers` | the button that slides to steer (it has to turn exactly as in version 179), tilting, pedals, sliding from one to another, looking around, small buttons, windows on top of the pedals, the window CONTROLES and what it sends to the server, vibration, keyboard and gamepad |
| `places` | every device with every combination of options: nothing on top of anything else, nothing off the screen, everything big enough for a thumb, and the chat as big as it can be |
| `sizes` | the plan alone on thousands of screen sizes, held either way, with every option: no overlaps, nothing squeezed |

Pictures of it (`draw.js` needs Node with Playwright, and Montserrat in place of Roblox's Gotham):

    lune run screen/looks.luau <repo> out.json STATE=drive,clip,options DEVICES=iphone16pro,ipad
    node screen/draw.js out.json <folder> 2 <folder with Montserrat-500/700/900.ttf>

They are drawings from the real code, not screenshots: text is a little different, and how it feels in the hands, the
vibration, tilting the phone and recording a real video can only be tried on a phone.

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
| `routes.luau` | every vehicle over the streets of both cities, the oval, the drag strip and its return lane, ramps and motocross (`ROUTES=McAllen,Strip`). The slingshot, the rental Razer, the motorcycle and others get stuck at the motocross landing wall (x -724): known, not a driving problem. That first gap needs about 47 studs/s at the lip |
| `climb.luau` | the climbers over the mountains: the Cerro from twelve sides, the sierra from the front and from behind, the dunes, or any line (`CARS=RazerXP HILL=Sierra`, `LINE=232,225,160,225`; all options are at the top of the file). `PROPS=1` leaves cactuses and lamp posts as they are in the place. Known: from 180 it meets the river railing, from 270 a building; the sierra at x -380 a pool, at -300 and -260 a fence and the stands, at -100 posts |
| `phone.luau` | fingers on a phone (`TOUCH=1 CAR=Pony`): pedals, the button that slides to steer, tilting, sliding onto DERRAPE and NITRO, looking around, extras, BAJAR, and the window CONTROLES up to what the server keeps (a made-up store; tests never touch saved data) |
| `screens.luau` | the real engine builds the other screens (`TOUCH=1`): stream panel, clips from recording to closing, MENÚ, vehicle picker, missions |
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
`Setup` (server side), `Camera`, `Effects` (sound, smoke, skid marks), `Others` (everybody else's vehicles).
The screen: `Controls` (what fingers, keys and gamepad do), `Cockpit` (how the steering, the pedals and the buttons look),
`Ui` (colors, sizes, and the plan of where everything goes), `Dash` (gauges), `Options` (the window CONTROLES),
`Haptics` (vibration), and `src/shared/Icons.luau` (icons made of shapes).
`vehicle client` puts them together; `TrucaControl` and `vehicleServer` prepare the vehicles.

## Sliding

Vehicles with a `slide` table in their sheet (the slingshot, both Razers and the motorcycle) have a driver who holds the
slide the stick asks for: their hands counter-steer and their feet work the gas, at every step of the simulation (SLIDING in `Physics`).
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
| `rev` | belt drives: how much faster than the road the engine may turn the sliding wheels (without it a small engine runs out of revs) |

The motorcycle also leans: its rider throws it over to the side the tail comes out for (`throw` in its `bike` table),
moves forward when the front wheel gets light (`shift`; not at a wall, where it has to come up) and on the gas at low speed
stands it up a little, so the rear tire can push it out of the corner (`rise`).

After a change run `slides.luau` for that vehicle, stock and `full`: the slide should hold within a few degrees with
`help 0%`, and mashing the buttons should not end in spins.

## Climbing

Vehicles with a `climb` table in their sheet (both Razers and the motorcycle) get up any natural ground: slopes of 45
degrees and more, and the near-vertical ledges at the foot of the mountains (CLIMBING in `Physics`). Only terrain counts:
ramps, curbs, walls and everything else that is built works as for the other vehicles, and vehicles without the table never
run that code.

- Ahead of the front tires a few rays look for steep ground; the nose starts to rise in time, as if a ramp led up to it.
- On the slope the tires bite, low range carries part of the weight, all four wheels turn together (the motorcycle's front
  wheel pulls too) and the car stays square to the slope. Stopped, it stays parked; downhill without gas the engine holds it back.
- On uneven ground, where the springs are squeezed very differently or a tire hangs in the air, the wheels turn together
  too and may spin. Otherwise traction control cuts the engine at every bump.
- Gas on and still not moving: after a moment it digs in harder until it moves.

| In `climb` | What it does |
|---|---|
| `from`, `full` | slope where the help starts, and where all of it is there (degrees) |
| `fast` | speed from which the help fades (gone 25 above it) |
| `hold` | how hard the tires are pulled onto the slope |
| `push`, `pace`, `paceSteep` | low range: part of the weight it carries, and up to which speed, on 45 and on 80 degrees |
| `down` | speed it holds downhill without gas |
| `ramp`, `rise`, `flat` | the ramp the nose follows: steepest (degrees), how fast it lifts the car (higher = harder knocks), flattest |
| `follow`, `square`, `calm` | how fast the car takes the angle of the ground, and how firmly it stays square to it |
| `lock`, `spin` | how firmly the four wheels turn together, and how much they may spin (1 = as on the road) |
| `both`, `shaft` | the motorcycle: its front wheel's share of the power, and how hard the two wheels hold each other to the same speed (without it a rear wheel in the air takes all the power) |
| `crawl`, `digPush`, `digHold` | under which speed it counts as stuck, and how hard it digs in then |

After a change run `cloud/climb.luau` for that vehicle on all four hills, and `smoke.luau`. To let another vehicle climb,
give it a `climb` table and run the same.
