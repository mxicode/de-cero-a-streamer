-- Edit 009: beer and taco stands next to the boxing arena wall. Rules in 009_stands_by_arena.rules.luau.
-- Usage: lune run map-edits/009_stands_by_arena.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local apply = require("./009_stands_by_arena.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local r = apply(game, roblox.CFrame, roblox.Vector3)
print("moved parts", r.parts, "from", r.oldBox)
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
