-- From how many places on the streets of Los Mochis can the drag strip be seen? With Roblox's own rays, in the place as it is
-- saved (runs by itself: luau_run.sh <place> <version> hidden_view.luau). Live version 189, without the rock: from most.
local map = workspace.Map
local folder = map.LosMochis_v4["10_Arrancones"]
-- what there is to see: the things of the track over 1 stud high (not its fence, its beach and the off-road bridge), the
-- strip itself and the return lane. One point per 8 studs.
local points, seen = {}, {}
local function add(x, y, z, what)
	local key = string.format("%d %d %d", x // 8, y // 8, z // 8)
	if not seen[key] then seen[key] = true table.insert(points, { p = Vector3.new(x, y, z), what = what, n = 0 }) end
end
for _, p in folder:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.5 and not p:FindFirstAncestor("Puente_OffRoad") and not p:FindFirstAncestor("PlayaArrancones") and not p:FindFirstAncestor("Cerca_Arrancones") then
		local c, s = p.CFrame, p.Size
		local ex = (math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y + math.abs(c.LookVector.X) * s.Z) / 2
		local ey = (math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z) / 2
		if c.Y + ey > 1.5 and math.max(s.X, s.Y, s.Z) > 1.4 then
			local k = math.max(1, math.round(ex / 10))
			for i = 0, k - 1 do add(c.X - ex + (2 * i + 1) * ex / k, c.Y + ey * 0.6, c.Z, p.Name) end
		end
	end
end
local hidden = map:GetAttribute("PistaEscondida") ~= nil
for x = 440, map:GetAttribute("ArranconesLargo") and 1496 or 1180, 20 do
	for _, z in { 450, 472, 494 } do add(x, 4, z, "strip") end
	add(x, 4, (not hidden or x > 560) and 403 or x > 480 and 403 + (560 - x) * 0.4 or 435, "return lane")
end
local STREETS = {
	{ "Arena road", 56, 404, 370, 426 }, { "Calle Arena", 222, 278, 44, 370 }, { "Calle Sur", 204, 260, -166, -44 }, { "Av. Centro N", 482, 538, 44, 353 },
	{ "Av. Centro S", 482, 538, -404, -44 }, { "Av. Estadio N", 642, 698, 44, 252 }, { "Av. Estadio S", 642, 698, -534, -44 }, { "Boulevard", 50, 800, -44, 44 },
	{ "Calle Malecon", 204, 788, -222, -166 }, { "Calle Colonia", 278, 482, 174, 218 },
}
if map:GetAttribute("PlazaMochis") then -- edit 022: the plaza stands where the dunes hid the strip from the north
	for x = 546, 738, 64 do table.insert(STREETS, { "Plaza", x, x + 64, 52, 352 }) end
	table.insert(STREETS, { "Malecon", 800, 848, -200, 352 })
	table.insert(STREETS, { "Beach", 848, 904, -200, 312 })
end
local params = RaycastParams.new()
params.IgnoreWater = true
-- glass, light beams and invisible walls do not hide anything
local clear = {}
for _, p in workspace:GetDescendants() do if p:IsA("BasePart") and p ~= workspace.Terrain and p.Transparency > 0.4 then table.insert(clear, p) end end
params.FilterDescendantsInstances = clear
-- a place inside the rock is none (the Arena road ends at its foot)
local only = RaycastParams.new()
only.FilterType, only.FilterDescendantsInstances, only.IgnoreWater = Enum.RaycastFilterType.Include, { workspace.Terrain }, true
local function buried(eye) return workspace:Raycast(eye + Vector3.new(0, 200, 0), Vector3.new(0, -200, 0), only) ~= nil end
local places, any, share, rays = 0, 0, 0, 0
for _, s in STREETS do
	local n, some, sum = 0, 0, 0
	local alongX = s[3] - s[2] > s[5] - s[4]
	local from, to = alongX and s[2] or s[4], alongX and s[3] or s[5]
	for t = from + 8, to - 4, 32 do
		for _, w in { 0.25, 0.75 } do
			local x, z = alongX and t or s[2] + w * (s[3] - s[2]), alongX and s[4] + w * (s[5] - s[4]) or t
			for _, h in { 7, 14 } do
				local eye, hit = Vector3.new(x, h, z), 0
				if buried(eye) then continue end
				for _, q in points do
					local d = q.p - eye
					local len = d.Magnitude
					rays += 1
					if not workspace:Raycast(eye, d * ((len - 3) / len), params) then hit += 1 q.n += 1 end
				end
				n += 1 sum += hit / #points
				if hit > 0 then some += 1 end
			end
		end
	end
	places += n any += some share += sum
	print(string.format("%-14s seen from %5.1f %% of %d places, on average %.2f %% of the track", s[1], some / n * 100, n, sum / n * 100))
	task.wait()
end
print(string.format("ALL            seen from %5.1f %% of %d places, on average %.2f %% of the track (%d points, %d rays)", any / places * 100, places, share / places * 100, #points, rays))
table.sort(points, function(a, b) return a.n > b.n end)
for i = 1, 12 do local q = points[i] print(string.format("   %s at %.0f, %.0f, %.0f: from %d places", q.what, q.p.X, q.p.Y, q.p.Z, q.n)) end
