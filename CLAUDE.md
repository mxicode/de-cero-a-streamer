# De Cero a Streamer: instructions for Claude Code

Roblox game (McAllen + Los Mochis map, streamer mission game). Owner (Eze) works from his phone and wants everything automatic, one tab, minimal steps.

## IDs (not secret)
- Universe ID: 10772182760
- Place ID: 136078190015044

## How changes reach the game
1. **Scripts** live in `src/` (Rojo project, `default.project.json`). Commit and push to `main`. A Mac mini pulls GitHub every ~20s and Rojo syncs into Studio. Never run `rojo build` / `rojo upload` to overwrite the place: the map lives in the place file, not the repo, and an upload would erase it.
2. **Map / place edits** go through the place file pipeline in `map-edits/pipeline/` (download, edit with Lune, upload, verify). Luau Execution is for read-only checks and dry runs, since its edits are not saved. Commit every edit script under `map-edits/` so each change is recorded.
3. **Publishing** is the last step of the pipeline, only after a clean check. Then tell Eze what changed and how to test on his phone.

## Calling Roblox (no key handling)
The API key is a Network Secret on `apis.roblox.com`. A proxy adds the `x-api-key` header automatically. Never ask for, print, store or commit the key. Just call:

    POST https://apis.roblox.com/cloud/v2/universes/10772182760/places/136078190015044/luau-execution-session-tasks
    Content-Type: application/json
    {"script": "<luau source>"}

Poll the returned task path with GET until `state` is COMPLETE or FAILED and read its output. If a call returns 401/403, tell Eze the key or its permissions need checking in the Creator Hub (Luau Execution write, Place Publishing write, both on this experience).

## Tested findings (2026-12-03)
- Luau Execution works (key + proxy OK). Each task runs in a fresh, throwaway copy of the latest saved version (task path shows `versions/<n>`). `print` output comes from GET `<task path>/logs`, not from `output`.
- **Edits made by Luau Execution are NOT saved.** Test: created `workspace.ZZ_ClaudeTest`, version stayed 161, a following task could not find the part. There is no flag to save; `enableBinaryOutput` only serializes a table the script returns.
- Saving/publishing through Open Cloud means uploading a full place file (Place Publishing API, `POST https://apis.roblox.com/universes/v1/10772182760/places/136078190015044/versions?versionType=Saved|Published`, body = .rbxl). Never upload a file that wasn't built from the current place: it would replace the map.
- Downloading works (key has Assets read + legacy-asset manage): the asset-delivery API returns a link on `fts.rbxcdn.com` (places, models) or `contentdelivery.roblox.com` (recordings), which must be allowed hosts.
- A script in Luau Execution can hand back a file (`map-edits/pipeline/luau_file.py`): this is how models are built, there is no key permission to upload meshes. `ContentProvider:PreloadAsync` says "Success" there for anything, even made-up ids: it proves nothing about sounds. `Sound.IsLoaded` does: `map-edits/driving-tests/cloud/recordings.luau` loads every recording the vehicles use inside the place (run it after changing any).
- Tested on the test place (2026-12-04): unchanged upload, Lune round trip, added part, and a `src/` script change all matched the live place in game except the planned change. Known Lune quirks are listed in `map-edits/pipeline/README.md`.
- The published place can lag behind the repo: Rojo syncs `src/` into Studio, but the live place only has what was last published (on 2026-12-04 it had an older `RojoTest` comment than `main`).

## Script layout (since 2026-12-04)
- `src/place/<place path>/` holds the game's scripts exported from the live place; each is mapped in `default.project.json` by its own node (`$path` file + `$ignoreUnknownInstances: true`). Never map place locations with a folder `$path`: Rojo would delete everything there that is not in the repo.
- `src/_backups/` is an archive of the `*_backup` copies (duplicate names), not synced. Roblox standard scripts (PlayerModule, RbxCharacterSounds) are added at runtime and are not in the repo.
- Any change to `default.project.json` must pass `map-edits/pipeline/rojo_check.luau` against a fresh download first.
- Studio can hold unpublished edits that are newer than the published place. Rojo overwrites Studio's copy of every mapped script, so check with Eze before mapping scripts he may be editing in Studio.

## Driving (since 2026-12-26)
- All vehicles run on a real simulation in `src/shared/Vehicle/` (21 modules; list and tests in `map-edits/driving-tests/README.md`). To change how one vehicle drives, edit its sheet in `Specs.luau`; its top speed, launch and nitro are in `STOCK` and `NITRO` at the end of that file, prices in the garage's script; the upgrades reach the simulation as the vehicle's attributes.
- Roblox physics does not run in Luau Execution, so the tests move vehicles with a stand-in. How it feels has to be checked by Eze in the game. Three quick taps on the gauges show a line of numbers; ask for a screenshot of it when something feels off.
- Drifting: every vehicle has a `slide` table in its sheet (a driver who holds the slide the stick asks for). Live for the slingshot (`Resortera`) and both Razers since version 175, for the motorcycle (`Moto`, the free one from the MOTO button) since version 179, for all the others since version 182 (2026-12-27; the line of numbers starts with v17). Test with `slides.luau` (see the README there).
- Climbing: every vehicle has a `climb` table in its sheet and gets up any terrain (the Cerro, the sierra, the dunes). Live for the Razers since version 178, for the motorcycle since version 179, for all the others since version 182. Only terrain counts, not built ramps or walls. Test with `cloud/climb.luau` (see the README there).
- Eze wants every vehicle to slide and climb like the Razers (asked for it on the motorcycle, then on all of them). After a change to `Physics` or a shared table in `Specs`, compare the vehicles it isn't meant for with the live version (the same tests with the live scripts): they have to drive the same.
- **The motorcycle is every player's first vehicle: it has to be fun and look real** (Eze, 2026-12-27). Its model is `ServerStorage.Vehicles.Motoneta`, built by `map-edits/013_motorcycle/` (README there; without it the server builds the old simple one). Hold CABALLITO (X, LB) = on the back wheel; off a ramp or in the air = it turns over (`trick` table in its sheet, only the motorcycle has one); the stream reacts and pays for flips. `Rider` keeps hands and feet on it, the third camera looks over the handlebars. Live since version 184 (2026-12-27; the line of numbers starts with v18). Test with `tricks.luau` here and in `cloud/`.
- **Nitro in every vehicle, the motorcycle too, with levels** (Eze, 2026-12-27: "lets add nitro to all the cars", "proportional to the type of car", "levels of nitro", "even the motorcycle"). Level 1 comes with the vehicle, the garage sells 2 and 3, Chuy's is the strongest. What each level does to each kind of vehicle: `NITRO` in `Specs`. Hold NITRO = burns until you let go, a tap = all of it; fills up by itself, faster while sliding or flying. Where each exhaust ends (`EXHAUSTS`, a new car needs its line there) is in `SpeedingVibesGarage`; the rest in `Nitro`, `Physics`, `Effects`, `Engines`. On a phone the gauges cover the back of the car, so while it burns the camera steps back and looks down until the flames show (`Camera`; `screen/check.sh flames`). Without the button every vehicle must drive as before, and nobody may lose anything they bought. How to test: "Nitro" in the README of the tests. Live since version 187 (2026-12-28; the line of numbers starts with v21). (First version, without levels and not on the motorcycle: live since 185.)
- **The Toro, the Pony and the slingshot are faster** (Eze, 2026-12-27: "make a few of them faster like the lambo"; the Toro is the Lambo): 145, 122 and 100 km/h instead of 118, 104 and 86. With every upgrade and Chuy's nitro the Toro crosses the finish line of the drag strip at 283, and no brakes stop that before the net: so over 150 a parachute opens there by itself (`Chute`; "The parachute" in the README of the tests). Up a mountain the three use the gears and the pull they had before (`climb` in `STOCK`): with more they got stuck. A car that gets faster has to climb as well as before: compare a grid of ways up with the live version. Live since version 187 (2026-12-28).
- **Every engine sounds like what it is** (Eze: "the motorcycle sounds just like a car"): real recordings per kind of engine in `Engines`, from Roblox's licensed library and SpartanXGeneral's public loops; live since version 184. Never use sounds taken from other games, never commit recordings. How to choose, measure and listen: "Sounds" in the README of the tests. How it really sounds only Eze's phone can tell.
- **The chat is what the game is about** (Eze, 2026-12-27): it gets all the room on the left, from the EN VIVO panel down to the first control. Nothing goes on top of it, and what is drawn of the controls stays small (the place that answers to the thumb can be bigger).
- Steering on a phone is a small button that slides from side to side, with the feel of version 179; it and the bigger chat are live since version 181 (2026-12-27; the line of numbers starts with v16). **It is always there and always answers to the thumb: no option may take it away or make it smaller.** That rule is live since version 186 (2026-12-27; the line of numbers starts with v20). (Until version 185 one could choose to tilt the phone; Eze had that saved, saw a thin line instead of the button and could not turn.) Eze does not want a steering wheel drawn on the screen (version 180 had one).
- The driving screen (steering, pedals, gauges, window CONTROLES behind the gear, vibration): `Controls`, `Cockpit`, `Ui`, `Dash`, `Options`, `Haptics`; live since version 180 (2026-12-27). The player's options are kept in the DataStore `DeCeroAStreamer_Controles_v1` (attribute `Controles`). A text that changes all the time (speed, gear, NITRO) goes through `Ui.steady`: in Eze's screenshot of 2026-12-27 the speed was missing while driving. The likely reason (from Roblox's own forum: phones run out of room for drawn letters) is not proven here; ask Eze whether the number still disappears, and if it does, the 968 signs of the map (no `MaxDistance`) are the next suspects. After any change to something on the screen run `map-edits/driving-tests/screen/check.sh` (a few seconds; must say `RESULT: OK`).
- Phones have no letters for ✕ ☰ ▾ ▴ ↺ and similar symbols and show an empty box: draw them with `src/shared/Icons.luau`. A window that opens on top of the driving screen gets the CollectionService tag `SobreManejo`, so fingers on it do not press the pedals.
- Clips (`StreamHUDv2`): a clip that is ready shows inside the EN VIVO panel (share, save, close) and goes away by itself after 12 seconds; the last five clips wait in 🎬. The soccer game hides every ScreenGui whose name does not start with `StreamHUD`.
- The client script, `vehicleServer`, `TrucaControl` and the modules belong together: change and commit them in one commit.
- Live since version 173 (2026-12-26). The last version with the old driving is 172; an older version can be fetched with `asset-delivery-api/v1/assetId/<place>/version/<n>` and uploaded again to go back.

## Place file pipeline: required checks (every time)
Test place for dry runs: `78689508614588` (same universe). Full commands: `map-edits/pipeline/README.md`.
1. **Download fresh first** (`download.sh`). Never edit an older copy; note the revision you started from.
2. Edit with Lune, then run `filecheck.py` (original vs edited; `--terrain` only when a terrain edit is planned). Anything but `RESULT: OK` = stop. Terrain can be edited in the file with `terrain.luau`.
3. **Upload as Saved first** (`upload.sh ... Saved`). Never upload straight to Published.
4. **Verify with the in-game comparison** (`compare.sh` live revision vs the new Saved version). Every difference must be the planned change. Rotation differences under 0.000001 count as matching.
5. **Promote to Published only if clean**: upload the same verified file with `Published`. Never publish on any unexpected difference: stop and report it to Eze instead.
6. **Never commit place files** (`*.rbxl`, `*.rbxlx`) or the API key. Keep place files in a scratch folder outside the repo.
7. Before publishing, check the live revision has not changed since step 1; if it has, start again from step 1.

## Wider map (step 1 live since 2026-12-28)
- Eze asked for a broader map with streets that fit fast cars ("Streets are to small for a speeding car"). Three steps: wide streets, freeway around the map, mountain road. Each one needs Eze's yes before it is built, and another yes before it is published. Numbers, checks and the plan of steps 2 and 3: `map-edits/014_wider_map/README.md`.
- **Step 1, wide streets, is live since version 189** (2026-12-28; edit 014): avenues 4 lanes, boulevard 6, round corners. The blocks moved apart in one piece, nothing was torn down. Version 187 is the last one with the narrow streets and the way back (188 = the new map with the old scripts: never publish that one).
- **Map and scripts belong together**: the scripts on `main` have the places of the wide streets (commit `6ef9073`: missions, races, burnout, soccer, the free Raptor, what the chat says about where you are, the parachute). Going back to 187 means going back to the `src/` of commit `c26f519` as well. An old copy of the place that is still open in Studio must never be published: open the game fresh first.
- Coordinates in map edits 002 to 013 and in older notes are those of the narrow streets. Where a place is now: `lune run map-edits/014_wider_map/where.luau <x> <z>`. The tests know both maps (`World.at`, `World.WIDE`).
- After an edit that moves things, compare what the scripts do before and after (`map-edits/pipeline/script_places.luau`): that is how the dealership's inflatable dancers showed, which stand where an attribute says and not where their parts are.
- Steps 2 and 3 are only planned.

## The drag strip is hidden (edit 015, live since version 191, 2026-12-28)
- Eze: "It was supposed to be a clandestina track hidden from the city. Now it's exposed and everyone can see it." Rock stands along the whole strip again (edit 011 had taken the old one off the return lane). The way in is a gap at the end of the Arena road; the return lane runs along the foot of the rock and ends inside, at the start. What, why and how checked: `map-edits/015_hidden_track/README.md`.
- **Nothing may show the strip from the streets again.** After an edit near it run `cloud/hidden_view.luau` (now 0.13 % of the strip on average; without the rock 14.5 %), `cloud/hidden_track.luau` (every vehicle in, back, around and out) and `cloud/rock_ends.luau` (room to brake where two streets end at the rock). No sign in the city says where it is; whether to add one is Eze's decision.
- Map and scripts belong together here too: the first stop of the vlog mission moved out of the rock (`MissionSystem`, commit `0278c2a`). 190 is the map with the old script: never publish that one. The last version without the rock is 189; going back = 189 with the `src/` of commit `80b0204`.

## Stores of the city (edit 016, live since version 193, 2026-12-28)
- **What Eze wants the city to be** (2026-12-28): everything on the map has a use, and both sides have the same things, each with its own character. Eze gets a numbered list and picks; only what is picked gets built, and publishing needs another yes. Stores where a mission starts have to keep working (`Map.MissionPads`).
- Built after Eze's yes: **Cell Connect on both sides** (first phone, better phones, streaming gear), **arcade, Michelabs and a stream studio in Texas**, **billar and Clamatos & Wings in Sinaloa**. Where, what, tags, checks, the count of all 74 businesses (19 do something now): `map-edits/016_stores/README.md`.
- **Map and scripts belong together**: 192 is the new map with the old scripts, never publish that one. The last version without the new stores is 191; going back = 191 with the `src/` of commit `748d22c`.
- **The first phone**: somebody new has none and is not EN VIVO yet; the green light leads to a first job at Cell Connect that pays the $300 of the first phone. **Whoever played before keeps everything and has the first phone already: never change that.** Prices, menus, what games pay: `src/shared/Stores/Goods.luau`.
- **No alcohol anywhere** (no bottles, not the words beer, bar, cantina, wine), **no bets, nothing won by chance**: with them Roblox lets only people over 18 in, or nobody. Games are free to play and pay for points, at most 600 a day together.
- **Real brands (Cell Connect, Michelabs) carry only their name or logo.** That is no ad for Roblox. An address, a phone number, a website, real prices or offers would make it one, which has to be registered in the Ads Manager first (links in the README there). Logos: waiting for Eze; until then plain letters.
- The size of a pool table is written in `Stores/Pool.luau` and in `016_stores/billar.luau`: change both. After any change to a store run `cloud/stores.luau`, `pool.luau` and `screen/check.sh`.
- Not decided: the lap race of the Speedway and a use for the other stores (offered as the next step), car wash and school. Two missions start where nothing fits them: "Car Wash" behind a pillar of Speeding Vibes, "Escuela" in the line of the Club Medianoche. That club stands three times on the same spot: clean it only after asking.

## The horse (edit 017, live since version 196, 2026-12-31)
- Eze: "I'd like to add a horse as a transport. The horse needs to be as fast and strong as the motorcycle". Button CABALLO in the MENÚ, free, the right horse for each side (sorrel with a western saddle in Texas, black with a charro saddle in Sinaloa). Only one of horse and motorcycle is out at a time. The line of numbers starts with v22. Model, buttons, numbers, checks: `map-edits/017_horse/README.md`.
- **It always has the motorcycle's strength.** Its sheet in `Specs` starts from the motorcycle's and the garage gives it the motorcycle's upgrades: never give it numbers of its own. After a change to the motorcycle run `cloud/horse.luau WHAT=garage,spurs`.
- `Horse` works out every leg from the speed and the ground (nothing is recorded), `Hooves` plays the hoofbeats. After a change there: `horse`, `jump`, `mounted`, `sounds/hooves` and `cloud/horse.luau` (README of the tests).
- What is written for vehicles has to make sense on a horse too: no tires, lamps, engine or exhaust; the chat has its own words for it (`rides` in `StreamHUDv2`; `screen/check.sh chat`). Its own jump pays nothing, only what a ramp or a hill adds.
- A horse or motorcycle that is called comes out only where there is room, never half inside a hill (`spawnFor` in `vehicleServer`; test `cloud/spawn.luau`).
- **Map and scripts belong together**: 194 is the map with the horses and the old scripts, 195 lacks the last fix: publish neither. The last version without the horse is 193; going back = 193 with the `src/` of commit `62cfcf0`.
- Ideas to offer, nothing decided: the stable as the place where one gets the horse, saddles at Botas El Charro.

## The horse track and its races (edit 018, live since version 198, 2027-01-01)
- Eze, 2026-12-31: "Starting from version 196, make the horse track longer so it can host horse races like the arrancones. Use the side land for the longer track. Make it as close to a professional horse track as possible, but with a Mexican, callejera, clandestine mix." What stands where, the rules, the rivals, measured times, checks: `map-edits/018_horse_track/README.md`.
- **Carril Los Mochis**, south of the drag strip: 200 varas (603 studs), six stalls, from the gate (x 817) west to the line (x 214). One comes in through the gate of the old horse compound at the street (x 190) and under the arch. All measures, rivals and times: `src/shared/Carril.luau`; the map edit, the server (`src/server/Carril`) and the phones (`src/client/Carril`, `src/shared/Carrera/`) read them there. The line of numbers starts with v23.
- Alone one runs against seven horses of the house, one after the other; several players run against each other. **No bets, no odds, no alcohol.** First win over each rival pays once, more only a little (with the games of the stores at most $600 a day).
- **The race is decided by what one buys for the horse (= the motorcycle) and by the spurs.** After a change to the motorcycle's speed or nitro run `carril.luau` and `cloud/races.luau WHAT=times`: with nothing bought one has to beat the first three rivals, with everything also the star.
- **Map and scripts belong together**: 197 is the new map with the old scripts, never publish that one. The last version without the track is 196; going back = 196 with the `src/` of commit `f412c9b`.
- It is clandestine like the drag strip: hills around it, no sign in the city; the chat tells whoever rides a horse about it. After an edit near it run `cloud/hidden_view.luau` and `cloud/races.luau WHAT=walls`.

## The drag strip comes alive, and its races (edit 019, saved as version 200, 2027-01-01; not published yet)
- Eze, 2027-01-01: "The arrancones pista needs revisit. The horse track looks way better than the arrancones pista let's add NPCS and anything you think it makes it feel authentic. The horse races are perfect. Do the same with the car pista." What stands where, the rules, the rivals, every vehicle's times, sounds, checks: `map-edits/019_arrancones/README.md`.
- **Arrancones Los Mochis**: about 300 people, tower of two containers, seven pits with the rivals' cars and crews, sonidero, start lights, La Chispa with the flags, El Bujías (puts one on the line), the winner's wall. All measures, rivals and times: `src/shared/Arrancones.luau`; the map edit, the server (`ArranconesCarrera`) and the phones (`src/client/Arrancones`, `src/shared/Arranque/`) read them there. `src/shared/Carrera/` (Grounds, Noise, Screen) serves both race tracks: after a change there run the tests of both. The line of numbers starts with v24.
- Alone one races seven rivals, one after the other; up to four players race each other. **No bets, no odds, no alcohol, no real brands, nothing of real crime.** First win over each rival pays once, more only a little (with the horses and the games of the stores at most $600 a day).
- **What one buys decides how far one gets.** After a change to speed, pull or nitro of any vehicle run `arrancones.luau times` and `cloud/strip.luau WHAT=times`: who is there for the first time, late and without nitro, still beats La Pulga; the star falls only to the fastest cars. The server refuses times under `LEAST` (3.7 s; a Toro with everything and a perfect start needs 3.9): a faster car needs a lower one.
- People and decoration don't show up in the game's own searches (`CanQuery` is false): `clear_way.luau <place>` finds whoever stands where somebody drives. Cars come in at x 414 to 436 and need the floor from x 419 on free; the podium stays along the fence.
- **Map and scripts belong together**: 199 is the new map with the old scripts, never publish that one. The last version without all this is 198; going back = 198 with the `src/` of commit `20e0b2b`.
- It stays clandestine (rules of edit 015). After an edit near it run `cloud/hidden_view.luau`, `hidden_track.luau`, `rock_ends.luau` and `cloud/strip.luau WHAT=walls,enter`.

## Open points
- Limits on some properties in headless execution.

## Rules
- Make small, reversible map edits. State exactly what changed (names, positions).
- Known fix already live: models under `workspace.Map.Border` have `LevelOfDetail = Disabled` (stops the dark slab). Do not undo it.
- Studio on the Mac is the fallback for visual or fiddly map work. Do not claim a map change looks right unless it was actually seen; ask Eze to confirm in game.
- Repo is public: never commit secrets.
