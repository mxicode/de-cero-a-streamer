--[[
  Edit 014: wide streets in McAllen and Los Mochis (step 1 of the wider map, see 014_wider_map/README.md). Avenues get 56 wide
  (they were 24), the boulevard 88 (40), round corners; the blocks move apart in one piece and the land grows around them.

    python3 -I map-edits/pipeline/luau_file.py map-edits/014_wider_map/corners.luau corners.rbxm      (once: the round corners)
    lune run map-edits/014_wide_streets.luau <in.rbxl> <out.rbxl> <corners.rbxm> <old_to_new.txt>
    python3 -I map-edits/pipeline/exact.py <out.rbxl> <final.rbxl> <old_to_new.txt>.angles             (Lune rounds angles)

  014_wider_map/moves.luau    where everything goes (numbers only)
                shift.luau    moves what stands on the map
                streets.luau  makes streets, sidewalks, crosswalks and lines
                land.luau     the ground, the water and the hills
                corners.luau  the round corners (runs in Roblox's cloud)
  To undo: upload version 187 again.
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local input, output, shapesFile, listFile = process.args[1], process.args[2], process.args[3], process.args[4]
assert(listFile, "in.rbxl, out.rbxl, corners.rbxm, old_to_new.txt")
local game = roblox.deserializePlace(fs.readFile(input))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("CallesAnchas") == nil, "this map has the wide streets already")
local shapes = roblox.deserializeModel(fs.readFile(shapesFile))[1]
local V3, CF = roblox.Vector3, roblox.CFrame

local all, instances = {}, {}
for _, p in map:GetDescendants() do
	if p:IsA("BasePart") then table.insert(all, p) end
	table.insert(instances, p)
end

-- Lune rounds what it sets: what is in the file now, and the angle it should have (for pipeline/exact.py)
local angles = {}
local function exact(want, now)
	local a, b = { want:GetComponents() }, { now:GetComponents() }
	local differs = false
	for i = 4, 12 do if a[i] ~= b[i] then differs = true end end
	if not differs then return end
	for i = 4, 12 do table.insert(b, a[i]) end
	for i, v in b do b[i] = string.format("%.9g", v) end
	table.insert(angles, table.concat(b, " "))
end

-- 1. where everything goes: every part must have a place
local shift = require("./014_wider_map/shift")(roblox, map)
local plan, gone = shift.plan, shift.gone
for _, q in shift.open do print("NO PLACE", q[1]:GetFullName(), q[2]) end
local lost = #shift.open
local moved, same, removed = 0, 0, 0
for _, p in all do
	if gone[p] then removed += 1 assert(not plan[p], "both gone and moved: " .. p:GetFullName())
	elseif not plan[p] then lost += 1 print("NO PLACE", p:GetFullName())
	elseif (plan[p].cf.Position - p.CFrame.Position).Magnitude < 0.0005 and not plan[p].size then same += 1
	else moved += 1 end
end
assert(lost == 0, lost .. " parts without a place")

-- 2. what else holds a place in the world: pivots and far-away stand-ins of models, attributes read by scripts
local function deltaOf(p) return plan[p].cf.Position - p.CFrame.Position end
local pivots, stand, mixed, attributes = 0, 0, 0, 0
local later = {}
for _, m in instances do
	if m:IsA("Model") then
		local list, count = {}, {}
		for _, d in m:GetDescendants() do if d:IsA("BasePart") and plan[d] then table.insert(list, d) end end
		if #list > 0 then
			local best, n
			for _, d in list do
				local v = deltaOf(d)
				local k = string.format("%.2f %.2f %.2f", v.X, v.Y, v.Z)
				count[k] = count[k] or { 0, v }
				count[k][1] += 1
				if not n or count[k][1] > n then best, n = count[k][2], count[k][1] end
			end
			local pivot = (m :: any).WorldPivotData
			if pivot then
				-- goes with the part next to it
				local near, far
				for _, d in list do local q = (d.CFrame.Position - pivot.Position).Magnitude if not far or q < far then near, far = d, q end end
				table.insert(later, function() (m :: any).WorldPivotData = pivot + deltaOf(near) exact(pivot, (m :: any).WorldPivotData) end)
				pivots += 1
			end
			local mesh = (m :: any).ModelMeshCFrame
			if mesh and mesh.Position.Magnitude > 0.01 then
				if n < #list * 0.9 and (m :: any).LevelOfDetail == roblox.Enum.ModelLevelOfDetail.StreamingMesh then
					mixed += 1
					print("moves in pieces, no stand-in any more:", m:GetFullName(), n, "of", #list)
					table.insert(later, function() (m :: any).LevelOfDetail = roblox.Enum.ModelLevelOfDetail.Disabled end)
				end
				table.insert(later, function() (m :: any).ModelMeshCFrame = mesh + best exact(mesh, (m :: any).ModelMeshCFrame) end)
				stand += 1
			end
			local base = m:GetAttribute("Base") -- the inflatable dancers of the dealership stand where this says
			if typeof(base) == "Vector3" then local to = base + best table.insert(later, function() m:SetAttribute("Base", to) end) attributes += 1 end
		end
	elseif m:IsA("BasePart") and plan[m] then
		local v
		local function delta() v = v or deltaOf(m) return v end
		local base = m:GetAttribute("Base")
		if typeof(base) == "Vector3" then local to = base + delta() table.insert(later, function() m:SetAttribute("Base", to) end) attributes += 1 end
		for name, axis in { X1 = "X", X2 = "X", Z1 = "Z", Z2 = "Z" } do
			local a = m:GetAttribute(name)
			if a then
				assert(not plan[m].size, m:GetFullName())
				local to = a + (delta() :: any)[axis]
				table.insert(later, function() m:SetAttribute(name, to) end)
				attributes += 1
			end
		end
	elseif m:IsA("CFrameValue") or m:IsA("Vector3Value") or m:IsA("Attachment") and not m.Parent:IsA("BasePart") then
		error("holds a place: " .. m:GetFullName())
	end
end

-- (any other stored place would be a surprise)
local KNOWN = { Base = true }
for _, m in game:GetDescendants() do
	for name, v in m:GetAttributes() do
		local at = typeof(v) == "Vector3" and v or typeof(v) == "CFrame" and v.Position or nil
		assert(not at or at.Magnitude < 20 or KNOWN[name], "holds a place: " .. m:GetFullName() .. " " .. name)
	end
end

-- 3. new streets (copies of the old ones, so before those go), more ground
local streets = require("./014_wider_map/streets").build(roblox, map, shift, shapes)
local list = {}
local function line(kind, p, cf, size) -- the last column: only for what gets a new angle
	local s, turned = size or p.Size, ""
	local a, b = { p.CFrame:GetComponents() }, { cf:GetComponents() }
	for i = 4, 12 do
		if a[i] ~= b[i] then
			for k = 4, 12 do b[k] = string.format("%.6f", b[k]) end
			turned = table.concat(b, ",", 4)
			break
		end
	end
	table.insert(list, string.format("%s\t%s\t%.3f,%.3f,%.3f\t%.3f,%.3f,%.3f\t%.3f,%.3f,%.3f\t%s", kind, p:GetFullName(), p.CFrame.X, p.CFrame.Y, p.CFrame.Z, cf.X, cf.Y, cf.Z, s.X, s.Y, s.Z, turned))
end
for _, c in shift.copies do
	local p = c.from:Clone()
	local b = shift.box(c.from)
	p.Size = V3.new(c.x1 - c.x0, b.y1 - b.y0, c.z1 - c.z0)
	p.CFrame = CF.new((c.x0 + c.x1) / 2, b.y, (c.z0 + c.z1) / 2)
	p.Parent = c.from.Parent
end

-- 4. do it
for _, f in later do f() end
for p, q in plan do
	line(q.size and "sized" or "moved", p, q.cf, q.size)
	p.CFrame = q.cf
	exact(q.cf, p.CFrame)
	if q.size then p.Size = q.size end
end
for p in gone do line("gone", p, p.CFrame) end
for p in gone do p:Destroy() end
map:SetAttribute("CallesAnchas", "v1")

-- 5. water and hills
local Terrain = require("./pipeline/terrain")
require("./014_wider_map/land").terrain(Terrain, game):write(game)

local new, now = 0, 0
for _, p in map:GetDescendants() do if p:IsA("BasePart") then now += 1 end end
for _, n in streets.count do new += n end
print(string.format("%d parts before: %d moved, %d stay, %d replaced; %d new street parts, %d new ground; %d parts now", #all, moved, same, removed, new, #shift.copies, now))
print(string.format("pivots %d, stand-ins %d (%d switched off), attributes %d", pivots, stand, mixed, attributes))
local names = {}
for k, n in streets.count do table.insert(names, k .. " " .. n) end
table.sort(names)
print(table.concat(names, ", "))
assert(now == #all - removed + new + #shift.copies, "the count does not add up")
fs.writeFile(output, roblox.serializePlace(game))
table.sort(list)
fs.writeFile(listFile, table.concat(list, "\n"))
fs.writeFile(listFile .. ".angles", table.concat(angles, "\n") .. "\n")
print("saved", output, #angles, "rounded angles")
