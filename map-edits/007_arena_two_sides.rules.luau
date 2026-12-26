-- Edit 007: split the 48 ringside VIP chairs (Seat "Silla" + leg "Pata" + backrest "Respaldo" in Map.Arena.Arena_v4_1)
-- into two blocks of 24, one on each side of the ring (north and south), all facing the ring, 7 studs from its edge.
-- Each block: 2 rows of 12; orange (McAllen) on the west half (x = -8.5 .. -26.5), green (Mochis) on the east half
-- (x = 8.5 .. 26.5), 3.6 studs apart, leaving a 15-stud centre gap so the south block clears the lobby spawn pad and ring step.
-- North rows z = 352, 356 (backrest at z + 1); south rows z = 308, 304 (turned 180 degrees, backrest at z - 1).
-- Bleachers (Grada*) are not touched. apply(game, CFrame) returns a report.
return function(game, CFrame)
	local turn = CFrame.Angles(0, math.pi, 0)
	local model = game:FindFirstChild("Workspace").Map.Arena.Arena_v4_1
	local function k(p) return string.format("%.1f,%.1f", p.CFrame.Position.X, p.CFrame.Position.Z) end
	local seats, legs, backs = {}, {}, {}
	for _, d in model:GetChildren() do
		local chairPart = d.Name == "Silla" or d.Name == "Pata" or d.Name == "Respaldo"
		assert(not chairPart or #d:GetChildren() == 0, "unexpected child under " .. d.Name)
		if d.Name == "Silla" then table.insert(seats, d)
		elseif d.Name == "Pata" then assert(legs[k(d)] == nil, "two legs at " .. k(d)) legs[k(d)] = d
		elseif d.Name == "Respaldo" then
			local p = d.CFrame.Position
			local look = (p.Z > 330) and -1 or 1 -- backrest sits 1 stud behind the seat
			local key = string.format("%.1f,%.1f", p.X, p.Z - (look == -1 and 1 or -1))
			assert(backs[key] == nil, "two backrests at " .. key) backs[key] = d
		end
	end
	assert(#seats == 48, "expected 48 seats, found " .. #seats)
	local groups = { west = {}, east = {} }
	for _, s in seats do
		local leg, back = legs[k(s)], backs[k(s)]
		assert(leg and back, "incomplete chair at " .. k(s))
		table.insert(s.CFrame.Position.X < 0 and groups.west or groups.east, { s, leg, back })
	end
	local r = { moved = 0, slots = {} }
	for side, list in groups do
		assert(#list == 24, side .. " has " .. #list .. " chairs")
		table.sort(list, function(a, b)
			local pa, pb = a[1].CFrame.Position, b[1].CFrame.Position
			if pa.Z ~= pb.Z then return pa.Z < pb.Z end return pa.X < pb.X end)
		local sign = side == "west" and -1 or 1
		for i, ch in list do
			local north = i <= 12
			local row, col = ((i - 1) % 12) // 6, (i - 1) % 6
			local x = sign * (8.5 + 3.6 * col)
			local z = north and (352 + 4 * row) or (308 - 4 * row)
			local rot = north and CFrame.new() or turn
			ch[1].CFrame = CFrame.new(x, 1.6, z) * rot
			ch[2].CFrame = CFrame.new(x, 0.7, z) * rot
			ch[3].CFrame = CFrame.new(x, 2.7, north and z + 1 or z - 1) * rot
			r.moved += 1
			table.insert(r.slots, string.format("%s %s %.1f,%.1f", side, north and "N" or "S", x, z))
		end
	end
	return r
end
