#!/usr/bin/env python3
"""Put a test script and the game's own vehicle scripts into one file that Luau Execution can run.
The test gets every script's text in the table SRC (key = path in the repo) and OPT (KEY=VALUE from the command line).
Usage: pack.py test.luau [KEY=VALUE ...] > out.luau     (world.luau next to this file is put in front of the test)
Luau Execution takes one megabyte at most: of the scripts that are no modules only those go along whose name the test (or world.luau)
has in it."""
import glob, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
files = sorted(glob.glob(os.path.join(ROOT, "src/shared/*.luau")) + glob.glob(os.path.join(ROOT, "src/shared/Vehicle/*.luau")) + glob.glob(os.path.join(ROOT, "src/shared/Carrera/*.luau")) + glob.glob(os.path.join(ROOT, "src/shared/Arranque/*.luau")) + glob.glob(os.path.join(ROOT, "src/shared/Gente/*.luau"))) + [p for p in (os.path.join(ROOT, q) for q in (
    "src/place/StarterPlayer/StarterPlayerScripts/vehicle client.client.luau",
    "src/place/StarterPlayer/StarterPlayerScripts/StreamHUDv2.client.luau",
    "src/place/StarterPlayer/StarterPlayerScripts/HUD menu.client.luau",
    "src/place/StarterPlayer/StarterPlayerScripts/CarPicker.client.luau",
    "src/place/StarterPlayer/StarterPlayerScripts/mission hud.client.luau",
    "src/place/ServerScriptService/vehicleServer.server.luau",
    "src/client/Carril.client.luau",
    "src/client/Arrancones.client.luau",
    "src/client/Gente.client.luau",
    "src/server/Carril.server.luau",
    "src/place/ServerScriptService/ArranconesCarrera.server.luau",
    "src/place/ServerScriptService/Streaming.server.luau",
    "src/place/ServerScriptService/SpeedingVibesGarage.server.luau",
    "src/place/ServerStorage/Vehicles/Toro/TrucaControl.server.luau")) if os.path.exists(p)]
tests = []
for name in ("world.luau", sys.argv[1]):
    path = name if os.path.isabs(name) or os.path.exists(name) else os.path.join(HERE, name)
    tests.append(open(path, encoding="utf-8").read())
files = [f for f in files if "/src/shared/" in f or any(os.path.basename(f).split(".")[0] in t for t in tests)]
if any(f.endswith("StreamHUDv2.client.luau") for f in files): files += sorted(glob.glob(os.path.join(ROOT, "src/shared/Stream/*.luau"))) # (only it needs them)
if "src/server/Plaza.server.luau" in tests[1]: # the plaza of Los Mochis (plaza.luau)
    files += sorted(glob.glob(os.path.join(ROOT, "src/shared/Plazuela/*.luau"))) + [os.path.join(ROOT, q) for q in ("src/client/Plaza.client.luau", "src/server/Plaza.server.luau",
        "src/place/ServerScriptService/ColisionVehiculos.server.luau", "src/place/ServerScriptService/RaptorGratis.server.luau")]
out = ["--!optimize 1", "local SRC = {"]
for f in files:
    text = open(f, encoding="utf-8").read()
    if text.startswith("--[["): # of the long comment at the top only its first line goes along: name and version (the lines keep their numbers)
        end = text.index("]]") + 2
        text = "--[[" + text[4:end - 2].strip().split("\n")[0] + "]]" + "\n" * text.count("\n", 0, end) + text[end:]
    level = 4
    while "]" + "=" * level + "]" in text: level += 1
    eq = "=" * level
    out.append(f'["{os.path.relpath(f, ROOT)}"] = [{eq}[\n{text}]{eq}],')
out.append("}")
out.append("local OPT = {")
for a in sys.argv[2:]:
    k, v = a.split("=", 1)
    out.append(f'{k} = "{v}",')
out.append("}")
out += tests
sys.stdout.write("\n".join(out))
