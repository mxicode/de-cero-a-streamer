# Driving tests

A small simulator for the car physics (`src/shared/Vehicle/Physics.luau` and `Specs.luau`). It runs with Lune, no
Roblox needed, and uses the real physics module, so a change can be checked in seconds.

    lune run quick.luau                 # every vehicle: launch, top speed, brakes, cornering
    lune run quick.luau Toro            # one vehicle
    lune run handling.luau all          # steering response, slalom, handbrake turn, donut, drift, curbs, jumps,
                                        # hills, and the same drive at different frame rates
    lune run handling.luau Toro drift   # one vehicle, one test
    lune run streets.luau Toro corner    # how wide a street has to be: speed through a corner, lap of a freeway
    lune run trace.luau Toro 6 5        # launch, step by step
    lune run slides.luau Resortera      # drifting: slide held at a stick position, following the stick, swinging side to
                                        # side, letting go, handbrake turns, donuts, hills, mashing the buttons
    lune run slides.luau RazerXP hold dirt full     # one test, one surface, with every garage upgrade
    lune run slides.luau Toro turn                  # dirt and sand without DERRAPE: does more stick turn more?
    lune run slides.luau Toro all all nitro1        # with a level of nitro burning (nitro alone = Chuy's)
    lune run slide_trace.luau RazerXP dirt 50       # one slide step by step: what the driver's hands and feet do
    lune run tricks.luau                # the motorcycle on its back wheel and turning over off ramps. RESULT: OK
    lune run tricks.luau trace flip 48 14 80 all    # one trick step by step (options at the top of the file)
    lune run nitro.luau Toro            # nitro: how much faster, does it stay under control on every surface. Last line: OK
    lune run nitro.luau Toro 4 full     # its level (1 = comes with it, 2 and 3 = garage, 4 = Chuy's), with every garage upgrade
    lune run bottle.luau                # the NITRO button and the bottle: taps, holding, braking, filling up. RESULT: OK
    lune run rider.luau                 # do the rider's hands and feet stay on the motorcycle, for any avatar size?
    lune run sounds/gears.luau          # the five gears you hear on the motorcycle
    lune run horse.luau                 # how the horse moves, in every gait, turning, sliding, jumping, on its hind legs: do its
                                        # bones stay together, do the hooves stay where they step? RESULT: OK
    lune run jump.luau                  # its jump: how high, how far, over which walls, on every ground, and never by itself
    lune run mounted.luau               # somebody on it, of any size: hands on the reins, feet in the stirrups, nobody in its neck
    (cd sounds; lune run hooves.luau)   # its hoofbeats: which hoof is heard when, on which ground
    lune run cabin.luau                 # does everybody fit in every seat of every car, whatever their size: head under the roof, hands on the
                                        # wheel? RESULT: OK
    lune run pace.luau                  # how the races are decided (rules, blue, rivals, people, vehicles: parts that can run side by side): is the
                                        # perfect run perfect, does NITRO on a blue mark count for both, whom does somebody who is new, average
                                        # or good beat, do the real vehicles get there?
    lune run arrancones.luau            # the drag strip: is every vehicle where the rules say, in every frame, is there room to stop?
    lune run carril.luau                # the same for the horse track
    lune run run.luau                   # one's own run down the strip: onto the line, burnout, lights, red light, changes of gear, nitro, splits,
                                        # time, at 24 to 240 pictures a second, from the motorcycle to the fastest Toro. RESULT: OK
    lune run race.luau                  # the same for one's own horse: led into the gate, bell, ARRE, spurs, line, out, started too early
    lune run strip_server.luau          # the server of the drag races with made-up drivers: alone, four at once, slow connections, people who leave
                                        # or cheat, a broken store; `crowd 30 4` = half an hour of them doing anything
    lune run race_server.luau           # the same for the horse races
    lune run top_server.luau            # the plaza's lists of the week, prizes, titles and donations over weeks of made-up players, with a store
                                        # that fails now and then and servers that close: everything counts once, everybody is paid once
    lune run house.luau                 # how the rival of the house drives up and runs, lamps, La Chispa, songs
    lune run photo.luau                 # the photo finish from the sky: is the first in the picture the first in the result, does everybody fit?
    lune run clear_way.luau place.rbxl  # does anybody or anything stand where the rivals and the players drive at the strip? (a download)
    LUNE=lune ./people.sh place.rbxl    # everybody on the map, at every kind of moment: joints, hands, feet on the ground, who walks where
    lune run pool.luau 12               # the billar without a screen: do the balls behave, does the line one aims with tell the
                                        # truth, how good is the house (12 games per level). Last line: checks, 0 problems

`layouts.luau` holds each vehicle's wheel positions, measured from the models in the place; `avatar.luau` the sizes and joints
of Roblox's own avatar; `racing.luau` drives one of the real vehicles in a race (for `pace`, `arrancones` and `carril`).

**Did anything change for the others?** Copy `src` and `map-edits/driving-tests` of the live version somewhere else, run `quick`,
`handling <key>` and `slides <key> all` there and here, and compare the outputs with `cmp`: vehicles a change isn't meant
for have to give exactly the same text. (Put the newest `sim.luau` in both copies: it is the test stand.)

## The driving screen, the clips and the menus: `screen/`

Runs the game's real interface scripts on thirteen made-up phones, tablets and a PC (`stage.luau`; the vehicle itself is a
stand-in) and works out where everything lands, so it can be checked and seen without a phone.

    LUNE=<path to lune> screen/check.sh             # everything, in a few seconds. Must end with RESULT: OK
    LUNE=<path to lune> screen/check.sh clips       # one part

| Part | What it checks |
|---|---|
| `letters` | no script writes a symbol that phones show as an empty box (the X, the menu lines, small arrows...): those are drawn with `src/shared/Icons.luau` |
| `clips` | CLIP, the big one next to the gas and the one in the panel: ready, beating, recording, a race, done. A clip that is ready: closing with the X, closing by itself, sharing, saying no, no answer, an error, a recording that never comes back, the list 🎬, AUTO. Saving onto the phone: GUARDAR opens the phone's window at the tap with the same call as COMPARTIR, the question behind it, the other way through Roblox's gallery only when asked for or after an error, a phone in English, a computer. And the chat: always full, no message cut in half |
| `guardar` | AUTO-GUARDAR: the first clip asks, after a yes the phone's window comes by itself when one stands still, and never over driving, a finger on the gas, a race, the photo finish, a mission, a game, a menu, a window, somebody who types; the X, NO, no answer, somebody who drives off; Roblox refusing; the switch in 🎬; earlier visits. (What the server keeps: `stores`. The card with the result of a race waits: `carril`, `arrancones`) |
| `fingers` | the button that slides to steer (it has to turn exactly as in version 179) and stays there whatever is chosen in the window CONTROLES, pedals, NITRO held and tapped, sliding from one to another, CLIP while the other thumbs drive, looking around, small buttons, windows on top of the pedals, the window CONTROLES and what it sends to the server, vibration, keyboard and gamepad |
| `numbers` | the speed, the gear and the percent on NITRO change all the time: the one that shows always had time to be drawn (phones seem to show a label empty right after its text changes, see `Ui.steady`), and it is right |
| `places` | every device with every combination of options: nothing on top of anything else, nothing off the screen, everything big enough for a thumb (CLIP above all), the three pages of the window that saves clips and its switch, and the chat as big as it can be |
| `flames` | while the nitro burns, the game's real camera shows the fire of every vehicle above the gauges, on every device, at any speed and level, with the car's own pipes and the garage's; and behind the drag strip most of the parachute, never too close |
| `shops` | the garage and the car menu, with the server's own code: the right speeds, nitro levels, lights and prices for every vehicle in both shops, buying a level, and no text without room |
| `stores` | the stores with the game's own servers (`stores.luau`): somebody new without a phone, first job, first phone, EN VIVO; who played before keeps everything; prices, menus, every little game played by a bot (`games.luau`), the limit of a day, cheated scores; every window on every device |
| `carril` | the horse races (`races.luau`): bar, big letters and card on every device with every option, also while a mission says something: never on the chat, the buttons or the gauges; REVANCHA, closing, the curtain; hints, donations and a new level wait or make room; the marks for ARRE; the picture from the sky (pedals and gauges away, steering and chat there) |
| `arrancones` | the drag races (`strip.luau`): the same for the strip, and the lights on the screen, smoke, red light, perfect start, the slip with every kind of result, watching from the stands, a horse there; both races' scripts at once |
| `chat` | ten minutes of chat on the horse, the motorcycle, a truck, a rental, a chair, on foot and at the horse track: the chat talks about what you ride and where you are, and about nothing else |
| `plaza` | the plaza of Los Mochis with the game's own servers (`plaza.luau`): TOP in the MENÚ and its window on every device, also while driving; the boards on the walls; a purchase at a piggy bank from the button to the wall, the title over the head and the chat; prize of the week; before the products exist; the chat about the place one stays at |
| `billar` | the pool tables (`billar.luau`): whole games by touch against the house and between two players, leaving in the middle, a shot that was made up, what the others around see, every screen on every device |
| `sizes` | the plan alone on thousands of screen sizes, held either way, with every option: no overlaps, nothing squeezed |

Pictures of it (`draw.js` needs Node with Playwright, and Montserrat in place of Roblox's Gotham):

    lune run screen/looks.luau <repo> out.json STATE=drive,clip,options DEVICES=iphone16pro,ipad
    node screen/draw.js out.json <folder> 2 <folder with Montserrat-500/700/900.ttf>

(All states are at the top of `looks.luau`, the stores and the games too. For the billar the file says where the table's parts are and
where the camera stands, so a 3D picture can go behind it.)

They are drawings from the real code, not screenshots: text is a little different, and how it feels in the hands, the
vibration, whether a text blinks and recording a real video can only be tried on a phone.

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
| `routes.luau` | every vehicle over the streets of both cities, the oval, the drag strip and its return lane, ramps and motocross (`ROUTES=McAllen,Strip`). All but the two sports cars and the Razer XP get stuck at the motocross landing wall (x -724): known, not a driving problem. That first gap needs about 47 studs/s at the lip; the Razer XP gets there with 40 to 45 and scrambles over the edge in 7 or 8 of 10 tries, so one failure of it says nothing |
| `wide_streets.luau` | the wide streets (map edit 014): every lane of every street both ways, free and flat? (`WHAT=lanes`), and how fast every corner goes on the best line, both ways (`WHAT=corners`, `ALL=1` lists each one). `ONLY=Boulevard,Main` picks streets, `CARS=OldPickup` another vehicle. "Beside the palms" = the median leaves half of the boulevard; "short street" = the street ends soon, so the bend is as wide as it allows |
| `hidden_track.luau` | the clandestine drag strip behind its rock (map edit 015): in through the gap and the arch, the return lane with its bend, the turn back into the lanes, out to the city, and braking late (`CARS=Toro,Moto SPEED=110`) |
| `rock_ends.luau` | the two streets that end at the rock (map edit 015): who brakes 120 studs before stops in time, and what happens to who does not brake (`CARS=Toro,OldPickup`) |
| `hidden_view.luau` | from how many places on the streets the strip can be seen, and which parts of it. Runs by itself, without `pack.py`, on any version: `luau_run.sh <place> <version> hidden_view.luau`. Since the plaza (edit 022) also from there, the malecón and the beach |
| `climb.luau` | every vehicle over the mountains: the Cerro from twelve sides, the sierra from the front and from behind, the dunes, or any line (`CARS=RazerXP HILL=Sierra`, `LINE=232,225,160,225`, `UP=full` = with every upgrade; all options are at the top of the file). `PROPS=1` leaves cactuses and lamp posts as they are in the place. Known: from 180 it meets the river railing, from 270 a building, and on the way down from 60 a post and from 120 a building; the sierra at x -380 a pool (with the wide streets the big fountain stands 40 further west: -440 to -390), at -300 and -260 a fence and the stands, at -100 posts; the dunes at 264 a trailer, at 282 tires, at 298 a sign. One way that worked before and does not now says little (a stone more or less at the start is enough): count over a grid of 20 to 40 ways on both versions |
| `phone.luau` | fingers on a phone (`TOUCH=1 CAR=Pony`): pedals, the button that slides to steer (also with the choices Eze had saved when it was gone), sliding onto DERRAPE and NITRO, looking around, extras, BAJAR, and the window CONTROLES up to what the server keeps (a made-up store; tests never touch saved data) |
| `screens.luau` | the real engine builds the other screens (`TOUCH=1`): stream panel, clips from recording to saving and closing, the big CLIP with all its looks, whether the letters of both fit as Roblox measures them, MENÚ, vehicle picker, missions |
| `hair.luau` | the 60 most liked hair and hats of Roblox's own catalog, on real avatars, in every car with a roof: nothing may vanish, and how far does it come through the roof? (`CARS=Toro,Pony,Resortera`, a few cars at a time; `MANY=` how many of each kind). Until version 208 37 of the 60 vanished; now none does, 51 fit under every roof, two hairdos and a cowboy hat end inside the roof panel, and six tall pieces (horns, wings, a box) stick out |
| `extras.luau` | camera views, gauges, garage upgrades, the garage lift with you in the car, rentals on display |
| `view.luau` | what another player sees and hears of your car, its nitro included |
| `nitro.luau` | nitro from start to end: the garage gives every vehicle its bottle by itself; each level is as fast as `Specs` promises, burns in its own colors at every pipe, is heard, and the chat hears which one it was; levels and pipes put on while you sit in it, getting off while it burns |
| `nitro_map.luau` | nitro on the drag strip and the big ramp: is there room to stop (parachute included), and does the end of the strip hold a car that brakes late (`LATE=0.5`) or not at all (`LATE=4`), also with `WITH=Motor3,Turbo2,NitroCasero1` |
| `chute.luau` | the parachute behind the finish line, at the speeds the fastest cars get there with (`CAR=Toro`): when it opens and lets go, how fast it brings the car down, that it stays off the road and in the picture, that others see it, and that it stays closed everywhere else |
| `rewards.luau` | which jumps and donuts the stream pays for (donuts begun standing and rolling have to pay in every vehicle; `ONLY=donuts` leaves the drives out) |
| `tricks.luau` | the motorcycle's tricks: on the back wheel down a road, how the rider holds on, the view over the handlebars (`WHAT=wheelie`); turning over off the ramps (`WHAT=flips ROUTES=Jump,BigRamp,Motocross`, `PRESS=always` = button held all the way); the button held over the dunes, the sierra and the Cerro (`WHAT=wild`). It prints what the stream said and paid |
| `horse.luau` | the horse (`WHAT=looks,legs,rear,jump,chat,others,parked,garage,spurs`): which one you get on each side, bones and hooves over real streets, CABALLITO, over walls, what the stream makes of its jumps, what the player next to you sees and hears, a horse nobody rides, and **that it has the motorcycle's numbers at every upgrade** (`garage`) and is as fast with every level (`spurs`) |
| `races.luau` | the horse races with the real horse, the real server and the real phone script (`WHAT=ride,photo,times,spurs,nacho,wheels,walls,pose`): a whole race and REVANCHA, the photo finish with the real models, a perfect ride and one that only holds ARRE, with and without upgrades (`KIND=1` to 4), Don Nacho, what happens to somebody with wheels, whether a lane is blocked, and where every piece of the horses is, for a picture |
| `strip.luau` | the drag races with real vehicles, the real server and the real phone script on the real map (`WHAT=ride,photo,enter,bujias,horse,walls,people,times,fast,pose`): a whole race and REVANCHA, driving into every lane, El Bujías, a perfect run and one that only holds the gas with four sets of upgrades (`times KIND=Toro`, `SET=1+4`; `TRACE=6` prints every sixth frame), the fastest car against the star with both parachutes, whether a lane or a rival's way is blocked. `photo KIND=Pony+Moto` = the photo finish with the real models: are the copies complete and the real ones out of sight, is every nose where its time says, does everybody fit on the screen, is everything as before afterwards? `people` = does everybody near really move, and what does that cost in a frame (`PLACES=x,y,z,x,y,z+...` = from there, looking there)? |
| `spawn.luau` | calls the motorcycle and the horse 1,300 times next to hills, rocks, stores and in the streets, and counts how often one comes out inside something (`WHAT=moto`, `SAY=1` = where; `OLD=1` = as it was until version 193: 25 to 30 times half inside the rock) |
| `walls.luau` | into a wall, low walls, a slanted wall and a pole at full speed (`CARS=Caballo,Moto`): how far it is thrown back and how soon it stands again. Shows a model with its weight too high |
| `garage.luau` | puts garage upgrades on a vehicle with the garage's own code and returns the vehicle as a file, to look at it outside Roblox (how to: top of the file) |
| `stores.luau` (on its own) | the stores of map edit 016: everything the scripts look for is there, every counter, machine, table and job spot gets its button, Roblox's own path finder walks to each one from the street, the pool tables are what `Stores/Pool` thinks they are, and how long the server works on a shot |
| `plaza.luau` | the plaza of Los Mochis (map edit 022): every vehicle at full speed and nitro against every side of it (`WHAT=walls CARS=Toro,Moto`), the horse through it (`horse`), what stands inside all the same, MOTO and CABALLO called inside, the rentals at the river (`guard`), on foot to everything, seats free (`walk`), piggy banks, candle, coin, podium (`do`), what every phone draws by itself (`phone`) |
| `inplace.luau` (on its own) | the scripts inside a saved version of the place: every module loads, every vehicle gets prepared, no loose parts |
| `recordings.luau` (on its own) | may the game play its recordings? Roblox's engine loads every one named in the modules and says why it refuses one; made-up ones have to be refused |
| `rig_check.luau` (with `bundle.py`) | that putting wheels and arms on joints moves nothing |
| `trace.luau` | one vehicle on one route, frame by frame, to find out why something happened |
| `drive_map.luau` (with `bundle.py`) | the physics alone on the real map, without the game's scripts |

The tests run on the map with wide streets and on the one before it (versions up to 187): `World.WIDE` says which one it is,
`World.at("strip", x, z)` where a place of the old map is on this one (places: strip, dunes, cerro, sierra, speedway, jump,
burnout, street). Coordinates in this file are those of the old map. They know both lengths of the drag strip, too (edit 021): `World.EAST` =
how much further east its end is (0 or 316), `World.LINE` = its finish line (0 or 276). And whether the plaza stands (edit 022): `World.PLAZA`; then the
dunes are the ones at the river, El Ingenio is gone.

Vehicle names: `Toro Pony Resortera OldPickup MamalonaUsada RazerXP Moto Caballo Renta_Razer Renta_Canam Renta_Arenero
Renta_Cuatrimoto`. Give each run two vehicles at most (it has to finish in about a minute) and start at most five runs
at once, 1.5 seconds apart.

In the game itself: three quick taps on the gauges show a line of numbers (frame rate, how far the real car is from the
simulated one, how squeezed each wheel is, surface, sounds that arrived). A screenshot of it helps to find problems.

## Where the driving code is

`src/shared/Vehicle/`: `Physics` (the simulation), `Specs` (one design sheet per vehicle: start here to change how one
drives), `Drive` (moves your vehicle), `Ground` (what is under the wheels), `Rig` (joints of wheels and suspension),
`Setup` (server side), `Camera`, `Effects` (sound, smoke, skid marks), `Engines` (which recordings make up each engine),
`Rider` (how somebody sits on the motorcycle and the horse), `Cabin` (the same for cars), `Horse` (how the horse moves), `Hooves` (its hoofbeats), `Nitro` (the bottle and its button), `Chute` (the parachute behind the finish line
of the drag strip), `Others` (everybody else's vehicles).
The screen: `Controls` (what fingers, keys and gamepad do), `Cockpit` (how the steering, the pedals and the buttons look),
`Ui` (colors, sizes, and the plan of where everything goes), `Dash` (gauges), `Options` (the window CONTROLES),
`Haptics` (vibration), and `src/shared/Icons.luau` (icons made of shapes).
`vehicle client` puts them together; `TrucaControl` and `vehicleServer` prepare the vehicles.

## Sliding

Every vehicle has a `slide` table in its sheet: a driver who holds the slide the stick asks for. Their hands counter-steer
and their feet work the gas, at every step of the simulation (SLIDING in `Physics`). The numbers they share are `SLIDE` (the
off-roaders) and `ROAD_SLIDE` (cars and pickups) at the top of `Specs`; each sheet says only what is different about that
vehicle. A vehicle without the table never runs that code and gets a simpler help (`drift`). The numbers worth changing:

| In `slide` | What it does |
|---|---|
| `angle`, `angleLoose` | how far the tail comes out with DERRAPE + gas and the stick all the way, on the road and on dirt or sand (degrees) |
| `angleTurn` | the same with DERRAPE alone: a handbrake turn. Too much of it and a heavy or tail-heavy car spins |
| `pace`, `paceLoose` | speed held in a full-stick slide, as a part of the top speed (higher = wider circles) |
| `donut` | speed of a donut from standing (higher = bigger) |
| `quick`, `swing`, `follow` | how fast the tail follows the stick |
| `power`, `spin` | how far the tail steps out on loose ground with the gas alone |
| `powerFrom`, `powerFull` | on the gas alone: between these two angles (degrees) the driver takes over from tires that simply grip. Without it, a car with a little gas on dirt turned less with more stick |
| `side`, `dig` | how much of their sideways hold the tires keep on loose ground, and how much of it the rear ones lose while the tail comes out |
| `front` | all-wheel drive, on the gas alone: how much of their power the front wheels keep in a slide (with DERRAPE they get none) |
| `lock` | how far the driver counter-steers at most (degrees). More of it catches the slides that go too far on bumps, or where the road ends |
| `axle` | how firmly the two rear wheels turn together in a slide |
| `melt` | how much grip the rear tires keep in a donut (less = they spin more easily) |
| `shift` | how long a change of gear takes in a slide: with a slow gearbox a heavy car wobbles |
| `trail` | left foot on the brake in a gentle slide, for a car that would get faster and faster |
| `guard`, `guardMost` | the hidden push that stops a spin: from how many degrees past the wanted angle, and how strong at most |
| `rev` | belt drives: how much faster than the road the engine may turn the sliding wheels (without it a small engine runs out of revs) |

Next to it in the sheet, `burnPower` and `burnGrip` are the engine and the rear tires with DERRAPE + gas: a vehicle that slows
down or grips in the middle of a slide needs more `burnPower`. `rollGuard` keeps tall ones from tipping over.

The motorcycle also leans: its rider throws it over to the side the tail comes out for (`throw` in its `bike` table),
moves forward when the front wheel gets light (`shift` there; not at a wall, where it has to come up) and on the gas at low speed
stands it up a little, so the rear tire can push it out of the corner (`rise`).

After a change run `slides.luau` for that vehicle, stock and `full` (everything the garage sells): the slide should hold within
a few degrees with `help 0%`, mashing the buttons should not end in spins or tip it far (`most tilted up` above 0.95), and
`turn` must say `ok`: more stick always turns more.

## Climbing

Every vehicle has a `climb` table in its sheet and gets up any natural ground: slopes of 45 degrees and more, and the
near-vertical ledges at the foot of the mountains (CLIMBING in `Physics`). Only terrain counts: ramps, curbs, walls and
everything else that is built works as if the table weren't there, and vehicles without it never run that code. Shared numbers:
`CLIMB` (the off-roaders) and `ROAD_CLIMB` (cars and pickups).

- Ahead of the front tires a few rays look for steep ground; the nose starts to rise in time, as if a ramp led up to it.
- Cars and pickups are long and low, so the same rays also keep their nose, belly and tail clear of the ground (`clear`). Stuck
  with the nose against a rock that no ray met, the car feels its way up.
- On the slope the tires bite, low range carries part of the weight, all four wheels turn together (the motorcycle's front
  wheel pulls too) and the car stays square to the slope. Stopped, it stays parked; downhill without gas the engine holds it back.
- On uneven ground, where the springs are squeezed very differently or a tire hangs in the air, the wheels turn together
  too and may spin. Otherwise traction control cuts the engine at every bump.
- Gas on and still not moving: after a moment it digs in harder until it moves.
- A car that got faster than a mountain can use (Toro, Pony, slingshot) climbs with shorter gears and less pull, those of `climb`
  in its line of `STOCK`. Without that it spins its wheels at the foot of a steep wall and hops there: when it got
  faster, the Toro first failed on 6 of 20 ways up the Cerro that it had climbed before. Everywhere else that code does nothing.

| In `climb` | What it does |
|---|---|
| `from`, `full` | slope where the help starts, and where all of it is there (degrees) |
| `fast` | speed from which the help fades (gone 25 above it) |
| `hold` | how hard the tires are pulled onto the slope |
| `push`, `pace`, `paceSteep` | low range: part of the weight it carries, and up to which speed, on 45 and on 80 degrees |
| `down` | speed it holds downhill without gas |
| `ramp`, `rise`, `flat` | the ramp the nose follows: steepest (degrees), how fast it lifts the car (higher = harder knocks), flattest |
| `heave` | heavy vehicles: how fast the nose may be lifted over a ledge, or it throws the whole pickup up in the air |
| `clear` | the gap (studs) kept under the nose, the belly and the tail. Without it only the tires are looked after |
| `follow`, `square`, `calm` | how fast the car takes the angle of the ground, and how firmly it stays square to it |
| `lock`, `spin` | how firmly the four wheels turn together, and how much they may spin (1 = as on the road) |
| `spool` | the wheels without an engine turn along too, so a single driven wheel in the air doesn't take all the power |
| `both`, `shaft` | the motorcycle: its front wheel's share of the power, and how hard the two wheels hold each other to the same speed (without it a rear wheel in the air takes all the power) |
| `crawl`, `digPush`, `digHold` | under which speed it counts as stuck, and how hard it digs in then |

After a change run `cloud/climb.luau` for that vehicle on the Cerro, the sierra and the dunes, stock and with `UP=full`, and
`smoke.luau`. `over` = it got to the other side; `SLOW` with a hard crash at the end usually means that it went over and hit a
building or a post at the bottom (`KNOCKS=1` says which). One path says little: a few studs further it can end differently. So
compare a whole grid (`FROM=` with a dozen or more places) with the same grid in the live version. Leave out the ways where
something built stands: the Cerro from 180, 195, 255, 270 and 285, the sierra at x -645 and from -425 to -365 (tree, plaza), the
dunes at z 264 to 290. The sierra from behind (`HILL=Back`) is a cliff: the off-roaders get
up most of it, the cars about half and the pickups hardly ever.

## Tricks

Only the motorcycle has a `trick` table in its sheet (TRICKS in `Physics`). Holding CABALLITO (key X, LB on a gamepad) lifts the
front; a rider keeps the balance and slows down only a little. In the air, or over the edge of a ramp, the same button makes it
turn over backwards. Without the button that code does nothing.

A flip only starts when it can end well: the script knows how long the flight lasts and how the ground lies where it comes
down (`Drive:landing`), turns as fast as it must to land on its wheels, one to three times, and checks first that there
is room for the rider's head while upside down (`headroom`). No room or no time = it just stays on its back wheel.

| In `trick` | What it does |
|---|---|
| `angle`, `angleFast`, `fast` | how high the front goes, slowly and at `fast` studs/s (degrees); `most` = never more than this |
| `raise`, `lower`, `stiff`, `damp`, `lean` | how quickly it goes up and comes down, how firmly it is held, how much of its lean it keeps |
| `from`, `fromRamp`, `pop` | how fast it has to be going up to turn over: off a bump, off a built ramp; and the little jump the rider may add |
| `spin`, `lazy`, `snap` | fastest and slowest turn (radians/s), and how quickly the turning starts and stops |
| `head`, `headBack` | where the rider's head is, above and behind the chassis (studs) |

The server pays (`Streaming`): a jump with a turn counts `FlipBonus` more for every turn; a wheelie brings viewers and hype and
goes for the player's record (`caballito`, saved with the rest), but no money. After a change run `tricks.luau` here and in
`cloud/`: it must always land on its wheels.

## Top speeds

`STOCK` at the end of `Specs` holds what each vehicle comes with: top speed, launch and kind of nitro. The car menu, the garage and
`Setup` read it there, so one line changes everything. After changing one: the slides are measured in shares of the top speed
(`pace`, `paceLoose`), so scale them the other way; it needs a `climb` with the numbers it climbed well with (see "Climbing"); and
the drag strip has 180 studs behind its finish line to stop in.

## Nitro

Every vehicle comes with a bottle. Hold NITRO (key Shift or N, X on a gamepad) and it burns until you let go; a tap burns all of
it; braking or no gas closes it. It fills up by itself, four times faster while the vehicle slides or flies (`Nitro.Fun`). The
motorcycle can burn it on its back wheel too; by itself the nitro never lifts the front far, and while the motorcycle turns over in
the air the jet doesn't push.

- **The numbers are in `Specs`** (`NITRO`): one line per kind of vehicle, with four levels. 1 = it comes with it, 2 and 3 = the
  garage sells them, 4 = Chuy's, which now and then overheats the engine of that vehicle (in the tests `MOCK.luck` decides when). Each level says how much higher the top speed goes,
  how much harder the engine pulls, how long a full bottle lasts, how long it takes to fill up, and how hard the jet pushes by
  itself (that part needs no grip). The kinds are different on purpose: the sports cars get the most km/h, the pickups pull the
  hardest and have the biggest bottle, the slingshot flies off like a rocket, the off-roaders fill up fast for the next jump,
  and the motorcycle gets a short kick, soon ready again.
- **The garage writes them on the vehicle** as the attributes `NitroNivel` (1 to 4), `NitroPower`, `NitroAccel`, `NitroPush`, `NitroTime`
  and `NitroRecharge`. What it sells and for how much: `Nitro` (`comes = 1`: the level everybody has) and `NitroCasero` in its `ITEMS`.
- **What it does** is in `Physics` (NITRO): torque, longer gears past the end of the last one, the push of the jet, and a speed limit
  that comes down little by little afterwards, so the car glides back.
- **Where the fire comes out**: `EXHAUSTS` in the garage's script, measured on each model (the motorcycle's model says it itself).
  The pipes the garage sells go on those ends too. Each end gets an attachment `Flama` (`Ancho` = how thick), and `Effects` draws the
  flame there on every player's device: two beams (phones on low graphics leave most particles out) plus a few sparks, and a
  light. Size and colors of each level: `LEVELS` there; `Effects.lick` works out where a flame ends, so that it never burns
  into the road. A new car needs a line in `EXHAUSTS`; without one it gets a short pipe at the back.
- **The button** (`Cockpit`, `Dash`) shows the level as small lights, Chuy's in another color.
- **The camera** lets the car leap away while it burns, looks down and steps back just far enough: on a phone the gauges cover the
  back of the car, and the flames with it. `Effects` says where they end (`tail`), `Dash` where the gauges begin (`top`), `Camera`
  does the rest.
- **Sound**: `NITRO` in `Engines`, the same for all vehicles.
- The chat sees it (`NitroSpeed` in `Streaming`, `LINES.nitro` in `StreamHUDv2`), and says something else for blue flames, Chuy's
  and the motorcycle.

After a change run `nitro.luau` for every vehicle with each level, stock and `full`; `bottle.luau`; `slides.luau <key> all all nitro`;
`tricks.luau`; `screen/check.sh`; and in `cloud/` `nitro.luau`, `nitro_map.luau`, `chute.luau` and `view.luau`. Without the button every
vehicle has to drive exactly as before.

## The parachute

With every upgrade and a strong nitro the Toro crosses the finish line at more than 280 km/h (313 on the strip of 800 studs), and no
brakes stop that before the turn. So over 150 km/h a parachute opens there by itself, as in real drag racing (`Chute`): a little behind the line, so it takes
nothing off the measured speed, and it pulls just hard enough to bring any car down to 55 km/h before the turn to the return
lane. While it is out the engine rests; then it lets go and the car drives on. Slower vehicles never see it. Nothing is sent to other
players: every device sees the same car cross the same line and opens the same parachute.

`FLAT` in `Physics`: over 195 km/h the air stops pressing harder. The Toro and the Pony were pushed so far down that they rode
on the ends of their springs and hopped on every edge.

## Sounds

Every vehicle has the engine it really would have (`engine.sound` in its sheet, recipes in `Engines`): one big cylinder for the
motorcycle, two for the Razers, a V8 for the pickups, twelve cylinders for the Toro, and so on. Each recipe is two to four parts of
real recordings, from idle to flat out. They come from Roblox's licensed library (Pro Sound Effects, in the Creator Store)
and from loops made for games by SpartanXGeneral (verified, public). Never use a copy of another game's sound, and never commit or
upload a recording: the scripts only name the asset.

How a part was chosen: a stretch where the engine holds its speed; the beat of its cylinders measured from the sound, which
gives the revs (`rpm`: where the rev counter of that vehicle stands when it sounds as recorded); and a start and an end that fit
together, so that repeating it makes no click. The last three numbers even the recordings out and come from `calibrate.py`: most of
an engine is bass that a phone can't play, so on phones the bass is traded for higher notes (`TONE` in `Effects`).

The motorcycle has a belt that always finds the right ratio: good to ride, dull to hear. `Engines.box` gives it five gears to hear
and to see on the rev counter; how it drives does not change.

    export RECORDINGS=<folder outside the repo>      # <asset id>.bin, downloaded with the asset delivery API
    lune run sounds/kinds.luau > kinds.json;  python3 sounds/calibrate.py kinds.json          # the three numbers
    lune run sounds/shots.luau > shots.json;  python3 sounds/shots.py shots.json              # starters, pops, turbo, nitro: how loud
    lune run sounds/ride.luau Moto > ride.json;  python3 sounds/mix.py ride.json moto.wav     # hear a ride, as on a phone
    lune run sounds/ride.luau Toro computer straight > ride.json;  python3 sounds/mix.py ride.json toro.wav computer
    lune run sounds/ride.luau Pony phone nitro > ride.json;  python3 sounds/mix.py ride.json pony.wav     # with three bursts of nitro

`mix.py` is a stand-in for Roblox's sound engine: good for comparing, not the real thing. The real check is a phone in the game; the
line of numbers (three taps on the gauges) says how many sounds arrived.

The pool tables (`Stores/PoolSounds`) sound like real ones from the same library: from each recording one knock is cut out, with
nothing else within a tenth of a second. Every hit of the simulation plays its own knock, as loud as it was hard.

The horse (`Hooves`): every step is one knock of a real hoof, on packed dirt or on a street, cut out of a recording at the moments
listed in `KNOCKS`; no knock comes twice in a row, and all of them are as loud as the motorcycle's engine on a phone. `Horse` says when
each hoof comes down, so the beat is the one of the legs one sees.

The horse track (`Carrera/Noise`) has the same library (Pro Sound Effects; bugle and band from APM). Of each recording only the stretch
that counts is played (`PlaybackRegion`), chosen by looking at how loud it is from one hundredth of a second to the next: the bell
from its first stroke, the doors without the steps before them, one shout out of a minute of them. The bugle is a lively call, not the "Call to the
Post" of American race tracks: that one is not in the library. Every one has a volume that makes it as loud as it should be next to a horse.

The drag strip adds the relay of each lamp and of the green light, whistles and horns, and the sonidero: four instrumental cumbias, the same one at the
same moment for everybody (server time), only within 200 studs, and quieter while somebody races. `AIRE` and `VIEJO` in `Engines` are the engines of two
rivals.

    cd sounds;  lune run hooves.luau table > hooves.json;  python3 hooves.py even hooves.json        # evens the knocks out
    lune run hooves.luau ride asphalt > ride.json;  python3 hooves.py mix ride.json horse.wav        # hear a ride, as on a phone

## The horse

`Horse` has no recorded movement either: the simulation drives it like the motorcycle, on two invisible wheels, and this module puts a
horse on top. For every hoof it knows when it comes down, how long it stays and how far it carries the body in each gait, and works out
the leg from the hoof up. So the hooves stay where they step at any speed, uphill too. The same code moves everybody else's horses, from
what is seen of them (speed, ground) and three things their rider's message tells: standing up, RAYAR, jumping. The model and its
points: `../017_horse/README.md`. Change something there, run `horse`, `jump`, `mounted`, `sounds/hooves` here and `cloud/horse.luau`.

## The rider

`Rider` puts whoever sits on the motorcycle in place: hands on the grips, feet on the pegs, leaning, standing up on rough ground,
back on a wheelie. Nothing is recorded: arms and legs are worked out from the points on the model (`Rider...` attributes, see
`../013_motorcycle/README.md`), so any size of avatar fits. Each phone does it for the riders it sees; it moves only the avatar's
joints and never the vehicle. In the view over the handlebars the own rider is not drawn.

## Who sits in the cars

Roblox sits everybody bolt upright, with the top of the head 3.75 studs over the seat (more with hair), and every roof of the game is 0.6 to 0.9 studs
lower than that. So heads came out of every car. `Cabin` seats driver and passengers the way one sits in the real thing: hips down in the cushion, leaned back as
far as it takes to fit, hands on the steering wheel (they go around with it), feet at the pedals; they lean into the corners and nod when it brakes. Very tall avatars sink a little
deeper, broad shoulders are pulled in. Hair and hats always stay on (one sinks to make room, up to a limit); wings or a backpack that don't fit are not drawn until one gets out. An avatar is measured when it gets in and once more
after three seconds, when its clothes have arrived. Every phone does this for everybody it sees; the vehicle itself knows nothing of it.

How a car is inside says its line in `ROOMS` there: lowest place of the roof over the heads, floor, steering wheel (middle, radius, how far it leans), and for each seat where the hips go, how
far back one leans, how deep the cushion is, where the feet end and how far away the door is. **A new car needs its line**: measure it in its real mesh, then run `cabin.luau` (it knows seven
sizes of avatar, in six situations) and look at it. Without a line everybody in it sits as Roblox has it.
