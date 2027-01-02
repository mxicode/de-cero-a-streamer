-- In-game comparison (read-only). Run the SAME script on the live place and on the uploaded
-- Saved version, then diff the outputs with compare.sh. Every line must match except planned changes.
local function h(acc, s) for i = 1, #s do acc = (acc * 31 + string.byte(s, i)) % 2147483647 end return acc end
local function num(fmt, v) local x = string.format(fmt, v) if string.match(x, "^%-0%.0+$") then x = string.sub(x, 2) end return x end
print("PlaceVersion", game.PlaceVersion)
local all = game:GetDescendants()
print("game descendants", #all)
local hist = {}
for _, d in all do hist[d.ClassName] = (hist[d.ClassName] or 0) + 1 end
local ks = {} for k in hist do table.insert(ks, k) end table.sort(ks)
for _, k in ks do print("CLASS", k, hist[k]) end
print("workspace descendants", #workspace:GetDescendants())
local map = workspace:FindFirstChild("Map")
print("Map children", #map:GetChildren(), "Map descendants", #map:GetDescendants())
for _, c in map:GetChildren() do
	local ls = {}
	for _, d in c:GetDescendants() do
		local s = d:GetFullName() .. "|" .. d.ClassName
		if d:IsA("BasePart") then
			local p, z = d.Position, d.Size
			s ..= "|" .. num("%.2f", p.X) .. "," .. num("%.2f", p.Y) .. "," .. num("%.2f", p.Z) .. "|" .. string.format("%.2f,%.2f,%.2f", z.X, z.Y, z.Z) .. "|" .. d.Material.Name .. "|" .. tostring(d.Color) .. "|" .. string.format("%.2f", d.Transparency) .. "|" .. tostring(d.Anchored)
		end
		table.insert(ls, s)
	end
	table.sort(ls)
	local x = 0 for _, s in ls do x = h(x, s) end
	print("MAPFOLDER", c.Name, #ls, x)
end
local border = map:FindFirstChild("Border")
local nm, lodc = 0, {}
for _, d in border:GetDescendants() do
	if d:IsA("Model") then nm += 1 local k = d.LevelOfDetail.Name lodc[k] = (lodc[k] or 0) + 1 end
end
local ls = {} for k, v in lodc do table.insert(ls, k .. "=" .. v) end table.sort(ls)
print("Border children", #border:GetChildren(), "descendants", #border:GetDescendants(), "models", nm, "LOD", table.concat(ls, ","))
-- Every BasePart in the game: CFrame (rotation to 6 decimals, -0 = 0), size, physics, collision
local plines = {}
for _, d in all do
	if d:IsA("BasePart") then
		local cp = {d.CFrame:GetComponents()}
		for i, v in cp do cp[i] = num(i <= 3 and "%.3f" or "%.6f", v) end
		local pp = d.CustomPhysicalProperties
		local ac = pp and select(2, pcall(function() return pp.AcousticAbsorption end)) or ""
		table.insert(plines, d:GetFullName() .. "|" .. d.ClassName .. "|" .. table.concat(cp, ",") .. "|" .. tostring(d.Size) .. "|" .. tostring(pp) .. "|" .. tostring(ac) .. "|" .. tostring(d.CanCollide) .. tostring(d.CanQuery) .. tostring(d.CanTouch) .. tostring(d.CastShadow))
	end
end
table.sort(plines)
local ph = 0 for _, s in plines do ph = h(ph, s) end
print("BaseParts", #plines, "fingerprint", ph)
-- Collision groups (what a vehicle bumps into): the rules, and which parts are in each group, folder by folder
local rules = {}
for _, g in game:GetService("PhysicsService"):GetRegisteredCollisionGroups() do table.insert(rules, "COLLISION " .. g.name .. " mask " .. g.mask) end
table.sort(rules)
for _, s in rules do print(s) end
local folder, members = {}, {}
for _, c in map:GetChildren() do
	folder[c] = "Map." .. c.Name
	for _, d in c:GetDescendants() do folder[d] = "Map." .. c.Name end
end
for _, d in all do
	if d:IsA("BasePart") then
		local k = (folder[d] or "elsewhere") .. " " .. d.CollisionGroup
		members[k] = members[k] or {}
		local p = d.Position
		table.insert(members[k], d:GetFullName() .. "|" .. num("%.2f", p.X) .. "," .. num("%.2f", p.Y) .. "," .. num("%.2f", p.Z))
	end
end
local gs = {}
for k, list in members do
	table.sort(list)
	local x = 0 for _, s in list do x = h(x, s) end
	table.insert(gs, string.format("GROUP %s %d %d", k, #list, x))
end
table.sort(gs)
for _, s in gs do print(s) end
for _, d in all do
	if d:IsA("Sound") then
		print(string.format("SOUND %s id=%s vol=%.3f rollmin=%.3f rollmax=%.3f mode=%s looped=%s", d:GetFullName(), d.SoundId, d.Volume, d.RollOffMinDistance, d.RollOffMaxDistance, d.RollOffMode.Name, tostring(d.Looped)))
	end
end
-- Every script, one line each (so a diff names exactly which script changed)
local srcs = {}
for _, d in all do
	if d:IsA("LuaSourceContainer") then
		local ok, src = pcall(function() return d.Source end)
		table.insert(srcs, "SCRIPT " .. d:GetFullName() .. " " .. d.ClassName .. " " .. (ok and (#src .. " " .. h(0, src)) or "nosource"))
	end
end
table.sort(srcs)
print("Scripts", #srcs)
for _, s in srcs do print(s) end
-- Terrain: every voxel, one line per block of 128 studs that is not empty. `terrain.luau` makes the same lines from a
-- place file. Per voxel: material, how full it is, and the water in it.
local t = workspace.Terrain
print("Terrain CountCells", t:CountCells())
local ids = {}
for id, name in { "Water", "Grass", "Slate", "Concrete", "Brick", "Sand", "WoodPlanks", "Rock", "Glacier", "Snow", "Sandstone", "Mud", "Basalt",
	"Ground", "CrackedLava", "Asphalt", "Cobblestone", "Ice", "LeafyGrass", "Salt", "Limestone", "Pavement" } do ids[(Enum.Material :: any)[name]] = id end
local AIR, floor = Enum.Material.Air, math.floor
local CHANNELS = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
local side = Vector3.new(128, 128, 128)
for bx = -11, 12 do task.wait() for by = -3, 2 do for bz = -10, 9 do -- (a pause per row: a script may not run too long in one go)
	local corner = Vector3.new(bx, by, bz) * 128
	local d = t:ReadVoxelChannels(Region3.new(corner, corner + side), 4, CHANNELS)
	local mats, fills, waters = d.SolidMaterial, d.SolidOccupancy, d.LiquidOccupancy
	local acc, count, any = 0, {}, false
	for y = 1, 32 do for z = 1, 32 do for x = 1, 32 do
		local m, water = mats[x][y][z], waters[x][y][z]
		local v = 0
		if m ~= AIR then
			any = true
			count[m.Name] = (count[m.Name] or 0) + 1
			v = (ids[m] or 99) * 65536 + (floor(fills[x][y][z] * 255 + 0.5) - 1) * 256 + floor(water * 255 + 0.5)
		elseif water > 0 then
			any = true
			count.Water = (count.Water or 0) + 1
			v = 65536 + (floor(water * 255 + 0.5) - 1) * 256
		end
		acc = (acc * 31 + v) % 2147483647
	end end end
	if any then
		local names = {}
		for name, n in count do table.insert(names, name .. "=" .. n) end
		table.sort(names)
		print(string.format("TERRAIN %d,%d,%d %d %s", corner.X, corner.Y, corner.Z, acc, table.concat(names, ",")))
	end
end end end
print("END")
