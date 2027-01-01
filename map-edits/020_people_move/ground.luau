-- What one stands on and what is in the way, from the boxes of the parts (people themselves don't count)
--   G.top(x, z, y)        -> the highest floor at x, z that is not more than 0.75 over y, and the part it belongs to
--   G.way(points, r)      -> floor of a way { {x, z}, ... }; stops with an error if it is not level or if something stands within r of it
return function(roblox, map)
	local V3 = roblox.Vector3.new
	local CELL, cells, big = 16, {}, {}
	local function add(p)
		local cf, h = p.CFrame, p.Size / 2
		local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
		local ex = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(b.X) * h.Z
		local ey = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(b.Y) * h.Z
		local ez = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(b.Z) * h.Z
		local q = { p = p, cf = cf, h = h, top = cf.Y + ey, low = cf.Y - ey, level = p.ClassName == "Part" and math.max(math.abs(u.Y), math.abs(r.Y), math.abs(b.Y)) > 0.9999 }
		if ex > 300 or ez > 300 then table.insert(big, q) return end
		for i = math.floor((cf.X - ex) / CELL), math.floor((cf.X + ex) / CELL) do
			for j = math.floor((cf.Z - ez) / CELL), math.floor((cf.Z + ez) / CELL) do
				local k = i * 4096 + j
				cells[k] = cells[k] or {}
				table.insert(cells[k], q)
			end
		end
	end
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d.ClassName ~= "Terrain" and d.Transparency < 0.9 then
			local m = d.Parent
			if not (m:FindFirstChild("Camisa") or m:FindFirstChild("Torso") and (m:FindFirstChild("Cabeza") or m:FindFirstChild("Head"))) then add(d) end
		end
	end
	local function over(q, x, z, r)
		local at = q.cf:PointToObjectSpace(V3(x, (q.top + q.low) / 2, z))
		return math.abs(at.X) <= q.h.X + r and math.abs(at.Y) <= q.h.Y + r and math.abs(at.Z) <= q.h.Z + r
	end
	local function near(x, z) return cells[math.floor(x / CELL) * 4096 + math.floor(z / CELL)] or {} end
	local G = {}
	function G.top(x, z, y)
		local best, who = nil, nil
		for _, list in { near(x, z), big } do
			for _, q in list do
				if q.level and q.top <= y + 0.75 and (not best or q.top > best) and over(q, x, z, 0) then best, who = q.top, q.p end
			end
		end
		return best, who
	end
	function G.way(points, r)
		local low, high = math.huge, -math.huge
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local far = math.max(1, math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)))
			for s = 0, far do
				local x, z = a[1] + (b[1] - a[1]) * s / far, a[2] + (b[2] - a[2]) * s / far
				local y = assert(G.top(x, z, 0.2), string.format("no floor at %.1f %.1f", x, z))
				low, high = math.min(low, y), math.max(high, y)
				for _, dx in { -CELL / 2, CELL / 2 } do
					for _, dz in { -CELL / 2, CELL / 2 } do
						for _, q in near(x + dx, z + dz) do
							if q.top > y + 0.5 and q.low < y + 5.4 and over(q, x, z, r) then error(string.format("%s stands in the way at %.1f %.1f", q.p:GetFullName(), x, z)) end
						end
					end
				end
			end
		end
		assert(high - low < 0.25, string.format("not level: %.2f to %.2f", low, high))
		return high
	end
	return G
end
