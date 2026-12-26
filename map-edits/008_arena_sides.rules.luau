-- Edit 008: boxing arena entrances by the sides.
-- 1. The white lobby spawn pad (Map.Spawns.Spawn_Lobby, was at 0,0.5,306 in front of the ring) becomes two side pads,
--    one per fighter: west/McAllen at (-26, 0.5, 330) in orange, east/Mochis at (26, 0.5, 330) in green (clone named
--    Spawn_Lobby_Mochis). Both stay neutral spawns and face the ring.
-- 2. The ring step (Map.Arena.RingStep, was at 0,0.8,313 on the spawn side) moves to the west side of the ring at
--    (-17, 0.8, 330) turned along the ring edge (4 x 1.5 x 6); a copy goes on the east side at (17, 0.8, 330).
-- 3. Chairs: both blocks become continuous rows of 12 (no centre gap): x = -19.8 .. 19.8, 3.6 apart,
--    orange (McAllen) west, green (Mochis) east; north rows z 352, 356; south rows z 308, 304 facing the ring.
return function(game, CFrame, Vector3, Color3)
	local map = game:FindFirstChild("Workspace").Map
	local turn = CFrame.Angles(0, math.pi, 0)
	local r = {}
	-- 1. spawns
	local spawn = map.Spawns:FindFirstChild("Spawn_Lobby")
	assert(spawn and spawn.ClassName == "SpawnLocation" and spawn.Neutral and #spawn:GetChildren() == 0, "Spawn_Lobby not as expected")
	assert(map.Spawns:FindFirstChild("Spawn_Lobby_Mochis") == nil, "east spawn already exists")
	local east = spawn:Clone()
	east.Name = "Spawn_Lobby_Mochis"
	spawn.CFrame = CFrame.new(-26, 0.5, 330) * CFrame.Angles(0, -math.pi / 2, 0) -- faces +X (the ring)
	spawn.Color = Color3.fromRGB(235, 110, 30)
	east.CFrame = CFrame.new(26, 0.5, 330) * CFrame.Angles(0, math.pi / 2, 0) -- faces -X (the ring)
	east.Color = Color3.fromRGB(60, 170, 70)
	east.Parent = map.Spawns
	r.spawns = 2
	-- 2. ring steps
	local step = map.Arena:FindFirstChild("RingStep")
	assert(step and #step:GetChildren() == 0, "RingStep not as expected")
	local step2 = step:Clone()
	step.Size = Vector3.new(4, 1.5, 6) step.CFrame = CFrame.new(-17, 0.8, 330)
	step2.Size = Vector3.new(4, 1.5, 6) step2.CFrame = CFrame.new(17, 0.8, 330)
	step2.Parent = map.Arena
	r.steps = 2
	-- 3. chairs
	local model = map.Arena.Arena_v4_1
	local function k(p) return string.format("%.1f,%.1f", p.CFrame.Position.X, p.CFrame.Position.Z) end
	local seats, legs, backs = {}, {}, {}
	for _, d in model:GetChildren() do
		if d.Name == "Silla" then table.insert(seats, d)
		elseif d.Name == "Pata" then assert(legs[k(d)] == nil) legs[k(d)] = d
		elseif d.Name == "Respaldo" then
			local p = d.CFrame.Position
			local key = string.format("%.1f,%.1f", p.X, p.Z > 330 and p.Z - 1 or p.Z + 1)
			assert(backs[key] == nil) backs[key] = d
		end
	end
	assert(#seats == 48, "expected 48 seats")
	local groups = { west = {}, east = {} }
	for _, s in seats do
		local leg, back = legs[k(s)], backs[k(s)]
		assert(leg and back, "incomplete chair at " .. k(s))
		table.insert(s.CFrame.Position.X < 0 and groups.west or groups.east, { s, leg, back })
	end
	r.moved = 0
	for side, list in groups do
		assert(#list == 24)
		table.sort(list, function(a, b) local pa, pb = a[1].CFrame.Position, b[1].CFrame.Position
			if pa.Z ~= pb.Z then return pa.Z > pb.Z end return math.abs(pa.X) < math.abs(pb.X) end)
		local sign = side == "west" and -1 or 1
		for i, ch in list do
			local north = i <= 12
			local row, col = ((i - 1) % 12) // 6, (i - 1) % 6
			local x = sign * (1.8 + 3.6 * col)
			local z = north and (352 + 4 * row) or (308 - 4 * row)
			local rot = north and CFrame.new() or turn
			ch[1].CFrame = CFrame.new(x, 1.6, z) * rot
			ch[2].CFrame = CFrame.new(x, 0.7, z) * rot
			ch[3].CFrame = CFrame.new(x, 2.7, north and z + 1 or z - 1) * rot
			r.moved += 1
		end
	end
	return r
end
