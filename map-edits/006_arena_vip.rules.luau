-- Edit 006: move the 48 arena chairs (Seat "Silla" + leg "Pata" + backrest "Respaldo" in Map.Arena.Arena_v4_1)
-- from the four corner blocks to one ringside VIP block on the north side of the ring, facing the ring.
-- Layout: 4 rows (z = 352, 356, 360, 364; first row 3 studs clear of the ring light towers), 6-stud centre aisle; orange (McAllen) chairs on the west half (x = -3 .. -21),
-- green (Mochis) chairs on the east half (x = 3 .. 21), 3.6 studs apart. Seat y 1.6, leg y 0.7, backrest y 2.7 at z + 1.
-- Bleachers (Grada*) are not touched. apply(game, CFrame) returns a report.
return function(game, CFrame)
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
			local row, col = (i - 1) // 6, (i - 1) % 6
			local x, z = sign * (3 + 3.6 * col), 352 + 4 * row
			ch[1].CFrame = CFrame.new(x, 1.6, z)
			ch[2].CFrame = CFrame.new(x, 0.7, z)
			ch[3].CFrame = CFrame.new(x, 2.7, z + 1)
			r.moved += 1
			table.insert(r.slots, string.format("%s %.1f,%.1f", side, x, z))
		end
	end
	return r
end
