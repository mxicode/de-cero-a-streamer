-- Edit 011: rock ridge off the drag strip's return lane, and the sign it held up. Rules in 011_return_lane_hill.rules.luau.
-- Usage: lune run map-edits/011_return_lane_hill.luau <in.rbxl> <out.rbxl> [file for the TERRAIN lines]
local fs = require("@lune/fs") local process = require("@lune/process") local roblox = require("@lune/roblox")
local Terrain = require("./pipeline/terrain")
local rules = require("./011_return_lane_hill.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local t = Terrain.read(game)
local before = t:lines()
local gone = t:edit(rules.box, function(material) if rules.clear[material] then return "Air", 0 end end)
for name, n in rules.expected do
	print("removed", name, gone[name] or 0, "voxels")
	assert(gone[name] == n, `expected {n} voxels of {name}, found {gone[name] or 0} (already removed, or the map changed?)`)
end
t:write(game)
local after, was = t:lines(), {}
for _, l in before do was[string.match(l, "TERRAIN (%S+)")] = l end
for _, l in after do
	local k = string.match(l, "TERRAIN (%S+)")
	if was[k] ~= l then print("changed block:", was[k]) print("            ->", l) end
	was[k] = nil
end
for _, l in was do print("block now empty:", l) end
print("sign and its new post:", rules.sign(game:GetService("Workspace"):FindFirstChild("Map"), roblox.CFrame, roblox.Vector3))
fs.writeFile(process.args[2], roblox.serializePlace(game))
if process.args[3] then fs.writeFile(process.args[3], table.concat(after, "\n") .. "\n") end
print("saved", process.args[2])
