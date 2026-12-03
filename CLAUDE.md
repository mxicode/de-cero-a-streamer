# De Cero a Streamer: instructions for Claude Code

Roblox game (McAllen + Los Mochis map, streamer mission game). Owner (Eze) works from his phone and wants everything automatic, one tab, minimal steps.

## IDs (not secret)
- Universe ID: 10772182760
- Place ID: 136078190015044

## How changes reach the game
1. **Scripts** live in `src/` (Rojo project, `default.project.json`). Commit and push to `main`. A Mac mini pulls GitHub every ~20s and Rojo syncs into Studio. Never run `rojo build` / `rojo upload` to overwrite the place: the map lives in the place file, not the repo, and an upload would erase it.
2. **Map / place edits** go through Roblox Open Cloud Luau Execution against the place above. Write the Luau as a file under `tools/` or `map-edits/` and commit it, so every map change is recorded.
3. **Publishing** is done through Open Cloud after the edit. Test edits first, then tell Eze what changed and how to test on his phone.

## Calling Roblox (no key handling)
The API key is a Network Secret on `apis.roblox.com`. A proxy adds the `x-api-key` header automatically. Never ask for, print, store or commit the key. Just call:

    POST https://apis.roblox.com/cloud/v2/universes/10772182760/places/136078190015044/luau-execution-session-tasks
    Content-Type: application/json
    {"script": "<luau source>"}

Poll the returned task path with GET until `state` is COMPLETE or FAILED and read its output. If a call returns 401/403, tell Eze the key or its permissions need checking in the Creator Hub (Luau Execution write, Place Publishing write, both on this experience).

## Open points (verify with a small test before relying on them)
- Whether Luau Execution edits are saved/published by themselves or need a separate publish call.
- Limits on terrain and some properties in headless execution.
Document what works here after the first successful test.

## Rules
- Make small, reversible map edits. State exactly what changed (names, positions).
- Known fix already live: models under `workspace.Map.Border` have `LevelOfDetail = Disabled` (stops the dark slab). Do not undo it.
- Studio on the Mac is the fallback for visual or fiddly map work. Do not claim a map change looks right unless it was actually seen; ask Eze to confirm in game.
- Repo is public: never commit secrets.
