-- Edit 017: puts the two horses (drawn by map-edits/017_horse/) in ServerStorage > Vehicles, next to the motorcycle and the
-- models of the dealer's cars: Caballo_McAllen (sorrel, western saddle) and Caballo_Mochis (black, charro saddle). The server
-- copies one for each player who asks for it (vehicleServer). Nothing else changes: nothing in the city moves.
-- The model files are made in Roblox's cloud first (017_horse/build.sh) and are not in the repo.
-- To undo: remove both models (the CABALLO button then says that the horse is not there; the scripts of before don't have it).
-- Usage: lune run map-edits/017_horse.luau <in.rbxl> <out.rbxl> <Caballo_texas.rbxm> <Caballo_sinaloa.rbxm>
local fs = require("@lune/fs") local process = require("@lune/process") local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local folder = game:GetService("ServerStorage"):FindFirstChild("Vehicles")
assert(folder, "ServerStorage.Vehicles is missing")
for i, name in { "Caballo_McAllen", "Caballo_Mochis" } do
	local model = roblox.deserializeModel(fs.readFile(process.args[2 + i]))
	assert(#model == 1 and model[1].ClassName == "Model" and model[1].Name == "Caballo", "that is not a horse: " .. process.args[2 + i])
	local horse = model[1]
	local old = folder:FindFirstChild(name)
	if old then old:Destroy() print("replaces the " .. name .. " that was there") end
	-- what the game needs from it
	local count, solids = {}, 0
	for _, p in horse:GetChildren() do
		count[p.Name] = (count[p.Name] or 0) + 1
		if p.ClassName == "PartOperation" or p.ClassName == "UnionOperation" then solids += 1 end
	end
	for part, n in { Chassis = 1, Seat = 1, Collider = 2, Soporte = 2, Tire = 2, CuerpoColision = 1, Torso = 1, Cuello = 1, Cabeza = 1, Montura = 1, Brida = 1, PlataSilla = 1, Huesos = 1 } do
		assert(count[part] == n, `{name}: {part}: expected {n}, found {count[part] or 0}`)
	end
	assert(solids == 38, `{name}: {solids} painted pieces instead of 38`)
	local joints = 0
	for _, j in horse.Huesos:GetChildren() do if j.ClassName == "Motor6D" then joints += 1 end end
	assert(joints == 33 and horse.Huesos:GetAttribute("Joints") == 33, name .. ": joints " .. joints)
	for _, a in { "RiderHip", "RiderHand", "RiderGrip", "RiderFoot", "PlateAt", "HalfLength", "HalfWidth", "VehicleKey", "IsMoped" } do assert(horse:GetAttribute(a) ~= nil, "attribute missing: " .. a) end
	horse.Name = name
	horse.Parent = folder
	print("added", #horse:GetDescendants(), "instances in", horse:GetFullName())
end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
