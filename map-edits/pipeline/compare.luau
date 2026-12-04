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
-- Terrain
local t = workspace.Terrain
print("Terrain CountCells", t:CountCells())
local function region(cx, cy, cz)
	local r = Region3.new(Vector3.new(cx - 128, cy - 64, cz - 128), Vector3.new(cx + 128, cy + 64, cz + 128)):ExpandToGrid(4)
	local mats, occs = t:ReadVoxels(r, 4)
	local size = mats.Size
	local acc, solid, occsum, mc = 0, 0, 0, {}
	for x = 1, size.X do for y = 1, size.Y do for z = 1, size.Z do
		local m, o = mats[x][y][z], occs[x][y][z]
		if m ~= Enum.Material.Air then solid += 1 mc[m.Name] = (mc[m.Name] or 0) + 1 end
		occsum += o
		acc = h(acc, m.Name .. string.format("%.3f", o))
	end end end
	local ml = {} for k, v in mc do table.insert(ml, k .. "=" .. v) end table.sort(ml)
	print(string.format("VOX (%d,%d,%d) solid %d occ %.2f hash %d mats %s", cx, cy, cz, solid, occsum, acc, table.concat(ml, ",")))
end
for _, c in {{0,0,0},{512,0,512},{-512,0,-512},{1024,0,-1024},{-1024,0,1024},{2048,0,0},{0,-64,2048},{-256,0,256},{256,0,-256},{-768,0,0},{0,0,-768}} do
	region(c[1], c[2], c[3])
end
print("END")
