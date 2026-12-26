-- Edit 006: ringside VIP chairs in the boxing arena. Rules in 006_arena_vip.rules.luau.
-- Usage: lune run map-edits/006_arena_vip.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local apply = require("./006_arena_vip.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local r = apply(game, roblox.CFrame)
print("chairs moved", r.moved)
assert(r.moved == 48)
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
