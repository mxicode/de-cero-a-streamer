-- Edit 013: puts the real motorcycle (drawn by map-edits/013_motorcycle/) in ServerStorage > Vehicles > Motoneta, next to
-- the models of the dealer's cars. The server copies it for each player (vehicleServer). Nothing else changes.
-- The model file is made in Roblox's cloud first (see 013_motorcycle/README.md) and is not in the repo.
-- To undo: remove ServerStorage.Vehicles.Motoneta (the server then builds the simple moto it had before).
-- Usage: lune run map-edits/013_motorcycle.luau <in.rbxl> <out.rbxl> <motorcycle.rbxm>
local fs = require("@lune/fs") local process = require("@lune/process") local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local model = roblox.deserializeModel(fs.readFile(process.args[3]))
assert(#model == 1 and model[1].ClassName == "Model" and model[1].Name == "Motoneta", "that is not the motorcycle")
local bike = model[1]
local folder = game:GetService("ServerStorage"):FindFirstChild("Vehicles")
assert(folder, "ServerStorage.Vehicles is missing")
local old = folder:FindFirstChild("Motoneta")
if old then old:Destroy() print("replaces the motorcycle that was there") end
-- what the game needs from it
local count = {}
for _, p in bike:GetChildren() do count[p.Name] = (count[p.Name] or 0) + 1 end
for name, n in { Chassis = 1, Seat = 1, Collider = 2, Soporte = 2, Tire = 2, CuerpoColision = 1, Headlight = 1, TailLight = 1, Handlebar = 1 } do
	assert(count[name] == n, `{name}: expected {n}, found {count[name] or 0}`)
end
for _, a in { "RiderHip", "RiderHand", "RiderGrip", "RiderFoot", "Rake", "Trail", "SwingPivot", "PipeAt", "PlateAt", "NumberAt" } do assert(bike:GetAttribute(a) ~= nil, "attribute missing: " .. a) end
bike.Parent = folder
print("added", #bike:GetDescendants(), "instances in", bike:GetFullName())
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
