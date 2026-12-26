-- Edit 010: boxing arena show production (lights, sound, screen, ring details). Rules in 010_arena_show.rules.luau.
-- Usage: lune run map-edits/010_arena_show.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local apply = require("./010_arena_show.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local r = apply(game, roblox)
print("added parts", r.parts, "spotlights", r.lights)
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
