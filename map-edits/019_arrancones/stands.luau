--!native
-- Edit 019: the stands. They were bare steps of 1.7 studs: now there are benches in three colors, stairs one can walk up, and people who watch
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, rgb = B.C, roblox.Color3.fromRGB
	local Metal, Fabric, Font = Enum.Material.Metal, Enum.Material.Fabric, Enum.Font
	local NOCOL = B.NOCOL
	local stands = K.model(B.place, "Gradas")
	-- the old steps: where each one begins, how high it is (Grada1 to Grada6)
	local STEPS = {}
	for i = 1, 6 do
		local p = K.find("LosMochis_v4/10_Arrancones/Arrancones_v4_3/Grada" .. i)
		STEPS[i] = { z = p.CFrame.Z - p.Size.Z / 2, y = p.CFrame.Y + p.Size.Y / 2 }
	end
	local X1, X2 = 460, 760
	local AISLES, HALF = { 461.9, 535, 610, 685, 758.1 }, 1.9
	local SEAT, COLORS = 2.02, { { rgb(206, 30, 36), rgb(236, 236, 232), rgb(28, 120, 62) }, { rgb(26, 84, 180), rgb(250, 200, 30), rgb(26, 84, 180) } }

	-------------------------------------------------------------- stairs: two steps between one row and the next, painted yellow in front
	for _, x in AISLES do
		for i, s in STEPS do
			local before = i == 1 and 0.4 or STEPS[i - 1].y
			local rise = (s.y - before) / 3
			for k = 1, 2 do
				K.box(stands, "Escalon", x - HALF, x + HALF, before, before + rise * k, s.z - 0.95 * (3 - k), s.z - 0.95 * (2 - k), C.concrete, Enum.Material.Concrete, { CanCollide = true })
				K.box(stands, "FiloEscalon", x - HALF, x + HALF, before + rise * k - 0.02, before + rise * k + 0.02, s.z - 0.95 * (3 - k), s.z - 0.95 * (3 - k) + 0.16, C.yellow, nil, NOCOL)
			end
		end
	end

	-------------------------------------------------------------- benches
	local places = {}
	for block = 1, 4 do
		local a, b = AISLES[block] + HALF + 0.3, AISLES[block + 1] - HALF - 0.3
		for i, s in STEPS do
			local color = COLORS[block % 2 + 1][(i - 1) % 3 + 1]
			local z = s.z + 3.0
			K.box(stands, "Asiento", a, b, s.y + SEAT - 0.24, s.y + SEAT, z - 0.75, z + 0.75, color, nil, { CanCollide = true, CastShadow = false })
			for k = 0, 4 do local x = a + 1 + (b - a - 2) * k / 4 K.box(stands, "PataAsiento", x - 0.14, x + 0.14, s.y, s.y + SEAT - 0.24, z - 0.5, z + 0.5, C.dark, Metal, NOCOL) end
			table.insert(places, { block = block, row = i, a = a, b = b, y = s.y, z = z })
		end
	end
	-- some of them can be sat on by players: an invisible Seat on the bench, always two next to each other
	local n = 0
	for _, p in places do
		if p.row <= 4 then
			for _, at in { 0.33, 0.66 } do for k = 0, 1 do
				local x = p.a + (p.b - p.a) * at + k * 3
				K.part(stands, "AsientoLibre", V3(2.4, 0.2, 1.4), CF.new(x, p.y + SEAT - 0.1, p.z), C.white, nil, { Class = "Seat", Transparency = 1, CanCollide = false, CastShadow = false, CanTouch = true })
				p.free = p.free or {}
				table.insert(p.free, x) n += 1
			end end
		end
	end

	-------------------------------------------------------------- people: close together near the start, fewer towards the other end. The loud ones stand in front of their bench
	local sit, loud = { "L_Sienta1", "L_Sienta3", "L_Sienta2", "L_Sienta4", "L_Sienta3", "L_Sienta1", "L_Sienta2" }, { "L_Grita2", "L_Aplaude", "L_Grita1", "L_Graba", "L_Apunta", "L_Morro" }
	local many = { [1] = 0.17, [2] = 0.12, [3] = 0.075, [4] = 0.045 } -- people per stud of bench
	local i, s1, s2 = 0, 0, 0
	for _, p in places do
		local count = math.floor((p.b - p.a) * many[p.block] * (1 - 0.06 * (p.row - 1)) + B.chance())
		local gap = (p.b - p.a) / count
		for k = 1, count do
			local x = p.a + gap * (k - 0.5) + (B.chance() - 0.5) * (gap - 3)
			local taken = false
			for _, f in p.free or {} do if math.abs(f - x) < 2.6 then taken = true end end
			if not taken then
				i += 1
				local up = B.chance() < 0.36
				local kind = up and loud[s2 % #loud + 1] or sit[s1 % #sit + 1]
				if up then s2 += 1 else s1 += 1 end
				-- towards the start (west) from the far blocks, so heads follow the cars
				local turn = (p.block - 1.6) * 9 + (B.chance() - 0.5) * 26
				B.person(stands, kind, B.at(x, up and p.z - 1.5 or p.z, turn, up and p.y or p.y + SEAT - 2.02), nil, up and 0.9 or 0.35)
			end
		end
	end
	print(string.format("   stands: %d sit, %d stand, %d free seats", s1, s2, n))

	-------------------------------------------------------------- what people hang over the rail and the wall behind
	local back = STEPS[6].y
	for k, q in { { 498, 24, "¡ÁNDALE, CONSENTIDA!", rgb(224, 28, 120), C.white }, { 572, 26, "PURO LOS MOCHIS", rgb(22, 120, 62), C.white }, { 648, 24, "¡VUELA, ALACRÁN!", rgb(24, 24, 28), rgb(255, 150, 40) }, { 722, 22, "AQUÍ SE CORRE LIMPIO", rgb(26, 84, 180), C.white } } do
		local p = K.box(stands, "Manta", q[1] - q[2] / 2, q[1] + q[2] / 2, back + 3.9, back + 5.7, 574.3, 574.5, q[4], Fabric, NOCOL)
		K.sign(p, "Front", q[3], q[5], { far = 260, font = Font.Bangers, high = 0.08 })
	end
	for _, x in { 480, 520, 560, 600, 640, 680, 720 } do -- lamps under the roof
		local lamp = K.box(stands, "FocoGrada", x - 1.6, x + 1.6, 18.0, 18.16, 563, 563.5, rgb(255, 246, 224), nil, { CanCollide = false, CastShadow = false })
		K.light(lamp, 1.1, 34, rgb(255, 240, 210), false)
	end
end
