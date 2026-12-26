-- Edit 007: VIP chairs split 24/24 on both sides of the boxing ring. Rules in 007_arena_two_sides.rules.luau.
-- Usage: lune run map-edits/007_arena_two_sides.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local apply = require("./007_arena_two_sides.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local r = apply(game, roblox.CFrame)
print("chairs moved", r.moved)
assert(r.moved == 48)
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
