--[[
  The round corners of the wide streets: one sidewalk piece, one curb and one piece of asphalt per kind of corner. A place
  file can only hold such shapes once Roblox has made them, so this runs in Roblox's cloud (changes nothing there):

    python3 -I map-edits/pipeline/luau_file.py map-edits/014_wider_map/corners.luau corners.rbxm

  streets.luau puts copies of them on the map. Every piece is drawn for the corner whose block lies towards +x and +z: the
  corner of the straight edges is at 0, 0 and the curb runs along the circle around r, r.
]]
local G = game:GetService("GeometryService")
-- radius, depth of the sidewalk that runs along z, depth of the one along x, least width around the bend (0 = a wall is near)
local KINDS = {
	{ 14, 4, 8, 0 }, { 14, 8, 4, 0 }, { 16, 4, 8, 0 }, { 16, 8, 4, 0 },
	{ 20, 4, 8, 4.5 }, { 20, 8, 4, 4.5 }, { 20, 6, 8, 4.5 }, { 20, 8, 6, 4.5 }, { 20, 7, 8, 4.5 }, { 20, 8, 7, 4.5 },
	{ 20, 8, 8, 0 }, { 20, 8, 10, 0 }, { 20, 10, 8, 0 }, { 20, 8, 12, 0 }, { 20, 12, 8, 0 }, { 20, 7, 12, 0 }, { 20, 12, 7, 0 },
	{ 20, 6, 12, 0 }, { 20, 12, 6, 0 }, { 20, 12, 12, 0 },
}
local WALK, CURB, ROAD = 0.62, 0.7, 0.42 -- heights, as the old sidewalks and streets
local out = Instance.new("Folder")
out.Name = "Esquinas"
local function box(x0, x1, z0, z1, y0, y1)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	p.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	return p
end
local function run(op, main, others, collide)
	local r = (G :: any)[op](G, main, others, {
		SplitApart = false, RenderFidelity = Enum.RenderFidelity.Precise,
		CollisionFidelity = collide or Enum.CollisionFidelity.Box,
	})
	assert(r and r[1], op .. " gave nothing")
	return r[1]
end
-- a quarter of a round column around r, r, open towards +x and +z; `steps` straight pieces (12: at most 0.05 off the circle)
local function column(r, radius, steps)
	local c, big = Vector3.new(r, 0, r), radius * 6
	local cutters = {}
	for i = 1, steps do
		local a = math.rad((i - 0.5) * 90 / steps)
		local out2 = Vector3.new(-math.cos(a), 0, -math.sin(a))
		local at = c + out2 * (radius * math.cos(math.rad(45 / steps)) + big / 2)
		local cut = box(0, big, 0, big, 0, 8)
		cut.CFrame = CFrame.lookAt(at, at + out2)
		table.insert(cutters, cut)
	end
	return run("SubtractAsync", box(r - radius - 1, r + 2, r - radius - 1, r + 2, -3, 3), cutters)
end
local function finish(p, name)
	p.Name = name
	p.UsePartColor = true
	p.Anchored = true
	p.Parent = out
	print(string.format("%-18s %4d triangles  size %.3f %.3f %.3f  at %.3f %.3f %.3f", name, p.TriangleCount, p.Size.X, p.Size.Y, p.Size.Z, p.Position.X, p.Position.Y, p.Position.Z))
	return p
end

-- everything on the side of the street
local function street(r, steps) return run("SubtractAsync", box(-2, r, -2, r, -2, 2), { column(r, r, steps) }) end
local function sidewalk(r, a, b, least, steps)
	-- out of a full square, so that the middle of the piece is the middle of its box
	local lot = box(a, r + 1, b, r + 1, -2, 2)
	if least > 0 then lot = run("IntersectAsync", lot, { column(r, r - least, steps) }) end
	return run("SubtractAsync", box(0, r, 0, r, 0, WALK), { lot, street(r, steps) }, Enum.CollisionFidelity.PreciseConvexDecomposition)
end

-- how well the collision (which Roblox works out by itself) follows the shape: rays from above on a grid. How many are wrong?
local rays = 0
local function wrong(p, r, a, b, least)
	local home = p.CFrame
	p.CFrame = CFrame.new(5000, 0, 5000) * home
	p.Parent = workspace
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { p }
	local n = 0
	for i = 0, 60 do for j = 0, 60 do
		local x, z = (i + 0.5) / 61 * r, (j + 0.5) / 61 * r
		local d = math.sqrt((r - x) ^ 2 + (r - z) ^ 2)
		local want = d < r and (x < a or z < b or d > r - least)
		local edge = math.abs(d - r) < 0.2 or (least > 0 and math.abs(d - (r - least)) < 0.2) or math.abs(x - a) < 0.2 or math.abs(z - b) < 0.2
		local hit = workspace:Raycast(Vector3.new(5000 + x, 5, 5000 + z), Vector3.new(0, -10, 0), params)
		rays += 1
		if not edge and ((hit ~= nil) ~= want or hit and math.abs(hit.Position.Y - WALK) > 0.02) then n += 1 end
	end end
	p.Parent = nil
	p.CFrame = home
	return n
end

local made = {}
for _, k in KINDS do
	local r, a, b, least = table.unpack(k)
	if not made[r] then
		made[r] = true
		-- the asphalt reaches a little under the sidewalk, so nothing shows between them
		finish(run("SubtractAsync", box(0, r, 0, r, 0, ROAD), { column(r, r - 0.3, 12) }, Enum.CollisionFidelity.Hull), "Asfalto_" .. r)
		finish(run("SubtractAsync", box(0, r, 0, r, WALK, CURB), { column(r, r - 0.6, 12), street(r, 12) }), "Cordon_" .. r)
	end
	-- with some numbers of pieces the collision has holes: take the first number without any
	local best
	for _, steps in { 12, 13, 11, 14, 10, 15, 16, 18 } do
		local p = sidewalk(r, a, b, least, steps)
		local n = wrong(p, r, a, b, least)
		if n == 0 then best = p print("steps", steps) break end
	end
	assert(best, "no clean collision for " .. table.concat(k, "_"))
	finish(best, string.format("Esquina_%d_%d_%d", r, a, b))
end
print("rays", rays)
local data = game:GetService("SerializationService"):SerializeInstancesAsync({ out })
print(buffer.len(data), "bytes")
return { BinaryOutput = data }
