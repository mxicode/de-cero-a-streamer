-- Edit 012: vehicles pass through the cactuses, lamp posts and benches of the Cerro. Rules in 012_cerro_props.rules.luau.
-- Usage: lune run map-edits/012_cerro_props.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs") local process = require("@lune/process") local roblox = require("@lune/roblox")
local choose = require("./012_cerro_props.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
-- the number the file uses for that group, as on the street furniture
local id
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") and d.CollisionGroup == "PropsCalle" then id = d.CollisionGroupId break end
end
assert(id, "no part is in PropsCalle")
local parts = choose(map)
for _, p in parts do
	assert(p.CollisionGroup == "Default", `{p:GetFullName()} is already in {p.CollisionGroup}`)
	p.CollisionGroup = "PropsCalle"
	p.CollisionGroupId = id
end
print("now in PropsCalle:", #parts, "parts, group number", id)
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
