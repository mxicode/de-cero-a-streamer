--!native
-- Edit 018: the ground, the dirt, the rails, the marks every 50 varas
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M = B.C, B.Carril
	local m = K.model(B.place, "Pista")
	local W, E = M.WEST, M.EAST
	local z1, z2 = M.RAIL[1], M.RAIL[2]

	-- the ground of the whole place (the old map ended here with a strip of beach)
	local area = M.AREA
	for i = 0, 3 do -- (four pieces: a part that is very long gets one dull light)
		local a = area[1] + (area[2] - area[1]) * i / 4
		K.box(m, "Tierra", a, a + (area[2] - area[1]) / 4, -0.5, M.GROUND, area[3] + 0.3, area[4], C.earth, Enum.Material.Ground)
	end
	-- the dirt, raked: darker furrows along the whole track, the way the tractor leaves it
	for i = 0, 3 do
		local a = W + (E - W) * i / 4
		K.box(m, "Arena", a, a + (E - W) / 4, -0.4, M.FLOOR, z1, z2, C.dirt, Enum.Material.Ground)
	end
	for i = 0, 12 do
		local z = z1 + 2 + i * 4
		for part = 0, 2 do
			local a = 206 + (M.START - 208) * part / 3
			K.box(m, "Surco", a, a + (M.START - 208) / 3, M.FLOOR - 0.1, M.FLOOR + 0.05, z - 0.7, z + 0.7, part % 2 == 0 and C.furrow or C.furrow2, Enum.Material.Ground, { CastShadow = false, CanCollide = false })
		end
	end
	-- where one crosses it: hard and light, in front of the arch
	K.box(m, "Paso", M.CROSS[1], M.CROSS[2], -0.3, M.FLOOR + 0.04, z1 - 4, z2 + 4, C.path, Enum.Material.Ground)
	-- the line
	K.box(m, "Raya", M.FINISH - 1.4, M.FINISH, M.FLOOR - 0.1, M.FLOOR + 0.08, z1, z2, C.white, nil, { CastShadow = false, CanCollide = false })

	-- the rails: white, posts that lean away from the horses. An unseen wall behind them stops who runs into them
	function B.rail(parent, x1, x2, z, out, o)
		o = o or {}
		local floor, high = o.floor or M.GROUND, o.high or 3.6
		local long = x2 - x1
		local pieces = math.ceil(long / 210)
		for i = 0, pieces - 1 do
			local a = x1 + long * i / pieces
			local mid = CF.new(a + long / pieces / 2, floor + high, z)
			local top = K.part(parent, "Baranda", V3(long / pieces, 0.5, 0.5), mid, C.rail, Enum.Material.SmoothPlastic, { CanCollide = false })
			top.Shape = Enum.PartType.Cylinder
			local low = K.part(parent, "BarandaBaja", V3(long / pieces, 0.26, 0.26), mid * CF.new(0, -1.7, out * 0.55), C.rail, Enum.Material.SmoothPlastic, { CanCollide = false, CastShadow = false })
			low.Shape = Enum.PartType.Cylinder
			K.box(parent, "MuroBaranda", a, a + long / pieces, floor - 0.2, floor + high + 0.4, z - 0.25, z + 0.25, C.rail, nil, { Transparency = 1, CastShadow = false, CanQuery = false })
		end
		local n = math.max(1, math.floor(long / 11))
		for i = 0, n do
			local x = x1 + long * i / n
			local lean = 1.1
			local from, to = V3(x, floor, z + out * lean), V3(x, floor + high, z)
			local p = K.part(parent, "PosteBaranda", V3((to - from).Magnitude, 0.34, 0.34), CF.new((from + to) / 2, to) * CF.Angles(0, math.pi / 2, 0), C.rail, Enum.Material.SmoothPlastic, { CanCollide = false })
			p.Shape = Enum.PartType.Cylinder
		end
	end
	local rails = K.model(B.place, "Barandas")
	local a, b = M.CROSS[1], M.CROSS[2]
	B.rail(rails, W + 2, a, z1, -1) B.rail(rails, b, M.START + 2, z1, -1)
	B.rail(rails, W + 2, a, z2, 1) B.rail(rails, b, M.START + 2, z2, 1)
	-- who can't stop: straw at the end of the dirt
	for i = 0, 12 do
		for row = 0, 1 do
			if (i + row) % 5 ~= 4 then
				K.part(m, "Paca", V3(2.2, 1.9, 3.6), CF.new(W - 2.2 + row * 0.2, 1 + row * 1.9, z1 + 2 + i * 4) * CF.Angles(0, math.rad((i * 37) % 9 - 4), 0), (i + row) % 2 == 0 and C.straw or C.straw2, Enum.Material.Grass)
			end
		end
	end

	-- every 50 varas: a striped pole on each side with the number
	for i = 1, 3 do
		local x = M.START - i * 50 * M.VARA
		for _, side in { { z1 - 2.6, "Back" }, { z2 + 2.6, "Front" } } do
			local z = side[1]
			for k = 0, 4 do K.round(m, "PosteVaras", x, M.GROUND + k * 1.9, z, 1.9, 0.75, k % 2 == 0 and C.white or C.green, nil, { CanCollide = k < 3 }) end
			local s = K.box(m, "LetreroVaras", x - 3, x + 3, 9.4, 12.4, z - 0.2, z + 0.2, C.green)
			for _, face in { "Front", "Back" } do K.sign(s, face, tostring(i * 50) .. "\nVARAS", C.white, { far = 320, high = 0.06 }) end
		end
	end
	return m
end
