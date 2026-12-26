-- Edit 008: side spawn pads + side ring steps, chairs in continuous rows. Rules in 008_arena_sides.rules.luau.
-- Usage: lune run map-edits/008_arena_sides.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local apply = require("./008_arena_sides.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local r = apply(game, roblox.CFrame, roblox.Vector3, roblox.Color3)
print("spawns", r.spawns, "steps", r.steps, "chairs moved", r.moved)
assert(r.moved == 48)
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
