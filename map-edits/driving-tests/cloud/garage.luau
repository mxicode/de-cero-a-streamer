-- Puts upgrades on a vehicle with the garage's own code and hands the vehicle back as a file, to look at it outside Roblox:
--   python3 pack.py garage.luau CAR=Moto WITH=Escape,Estrobos,Nitro WRAP=<option> RINES=<option> NEON=<option> > g.luau
--   python3 map-edits/pipeline/luau_file.py g.luau car.rbxm [place] [version]
local garage = "src/place/ServerScriptService/SpeedingVibesGarage.server.luau"
World.run(garage, game:GetService("ServerScriptService"), {}, "MOCK.garage = { apply = apply, key = vehicleKey, vehicles = VEH, items = ITEM }")
local model = World.make(OPT.CAR or "Moto", 0, 0, 0)
World.stand(me)
local G = MOCK.garage
local key = G.key(model)
local v = { lv = {}, ilv = {}, own = {}, sel = {}, isel = { Wrap = OPT.WRAP, Rines = OPT.RINES, Neon = OPT.NEON } }
local with = OPT.WITH or ""
if with == "all" then with = table.concat(G.vehicles[key].items, ",") end
for _, id in string.split(with, ",") do if G.items[id] and G.items[id].levels then v.ilv[id] = #G.items[id].levels end end
G.apply(model, v, key)
local chassis = model.Chassis
print(string.format("%s = %s, top speed %s, accel %s", model.Name, tostring(key), tostring(model:GetAttribute("MaxSpeed")), tostring(model:GetAttribute("Accel"))))
for _, d in model:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "Letrero" or d:FindFirstAncestor("GarageExtras")) then
		local at = chassis.CFrame:PointToObjectSpace(d.Position)
		print(string.format("   %-14s at %.2f %.2f %.2f, size %.2f %.2f %.2f, transparent %.1f", d.Name, at.X, at.Y, at.Z, d.Size.X, d.Size.Y, d.Size.Z, d.Transparency))
	end
end
for _, d in model:GetDescendants() do if d:IsA("LuaSourceContainer") then d:Destroy() end end
model:PivotTo(CFrame.identity * chassis.CFrame:ToObjectSpace(model:GetPivot()))
return { BinaryOutput = game:GetService("SerializationService"):SerializeInstancesAsync({ model }) }
