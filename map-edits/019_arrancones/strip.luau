--!native
-- Edit 019: along the strip itself: barriers with the sponsors, the start lights, La Chispa's place, photo cells, lamps, what hangs over it
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.M, roblox.Color3.fromRGB
	local Metal, Neon, Font = Enum.Material.Metal, Enum.Material.Neon, Enum.Font
	local Cylinder = Enum.PartType.Cylinder
	local NOCOL, F = B.NOCOL, M.FLOOR

	-------------------------------------------------------------- concrete barriers: the crowd stands right behind them
	local walls = K.model(B.place, "Barreras")
	-- made up for this game: whoever paints a barrier lives in Los Mochis and sells something
	local SPONSORS = {
		{ "TALLER EL TUERCAS", rgb(24, 24, 28), rgb(255, 150, 40) }, { "TACOS EL PARIENTE", rgb(196, 30, 34), rgb(255, 236, 170) }, { "MOFLES EL RONCO", rgb(250, 200, 30), rgb(20, 20, 22) },
		{ "LLANTERA LA GÜERA", rgb(226, 40, 130), rgb(255, 255, 255) }, { "RADIO LA PONCHADA 98.9", rgb(90, 40, 170), rgb(255, 230, 90) }, { "REFACCIONES EL PISTÓN", rgb(20, 84, 190), rgb(255, 255, 255) },
		{ "RASPADOS DOÑA MARY", rgb(30, 176, 200), rgb(255, 255, 255) }, { "AQUÍ NO PASÓ NADA", rgb(240, 238, 230), rgb(190, 26, 30) },
	}
	local TILT = math.rad(5.9) -- the upper part of a barrier leans back this much
	-- side = where the strip is: -1 north of the barrier, 1 south of it
	local function barrier(x, z, along, side, paint, text, letters)
		local at = CF.new(x, 0.12, z) * (along == "x" and CF.Angles(0, math.pi / 2, 0) or CF.new())
		local p = B.thing(walls, "Barrera", at, { Barrera = paint })
		p.Material, p.CanCollide, p.CastShadow = Enum.Material.Concrete, true, true
		if along ~= "x" then return end
		if text then
			local face = CF.new(x, 2.07, z + side * 0.475) * CF.Angles(-side * TILT, side < 0 and 0 or math.pi, 0)
			local s = K.part(walls, "Patrocinador", V3(9.3, 1.5, 0.05), face, paint, nil, NOCOL)
			K.sign(s, "Front", text, letters, { far = 190, font = Font.LuckiestGuy, high = 0.06, side = 0.02, bright = 1.05 })
		end
		-- a cat's eye on every one: at night they count the speed
		K.part(walls, "Foco", V3(0.5, 0.26, 0.1), CF.new(x + 4.4, 2.78, z + side * 0.42), rgb(255, 170, 40), Neon, NOCOL)
	end
	local plain = { C.concrete, C.white, C.concrete }
	local south, north = 507.6, 437.5
	B.SOUTH, B.NORTH = south, north
	local n = 0
	for x = 505, 785, 10 do
		n += 1
		local s = n % 2 == 1 and SPONSORS[(n // 2) % #SPONSORS + 1]
		barrier(x, south, "x", -1, s and s[2] or plain[n % 3 + 1], s and s[1], s and s[3])
	end
	n = 0
	for x = 520, 780, 10 do
		n += 1
		local s = n % 2 == 0 and SPONSORS[(n // 2 + 3) % #SPONSORS + 1]
		barrier(x, north, "x", 1, s and s[2] or plain[n % 3 + 1], s and s[1], s and s[3])
	end
	-- the corners to the high walls of the second half
	barrier(789.3, 513.0, "z", 0, C.red) barrier(789.3, 432.6, "z", 0, C.red)
	-- where they begin: painted tires
	for _, q in { { 497.6, south }, { 511.6, north } } do
		B.thing(walls, "Llantas", B.at(q[1], q[2], 20, 0.1)) K.round(walls, "LlantasTope", q[1], 0, q[2], 3.6, 2.7, C.black, nil, { Transparency = 1, CastShadow = false })
		B.thing(walls, "Cono", B.at(q[1] - 2.6, q[2] + (q[2] == south and -0.4 or 0.4), 0, 0.2))
	end
	-- a line of light on top of them
	K.box(walls, "LuzLinea", 500.2, 789.8, 3.03, 3.19, south - 0.08, south + 0.08, rgb(255, 60, 160), Neon, NOCOL)
	K.box(walls, "LuzLinea", 515.2, 785.0, 3.03, 3.19, north - 0.08, north + 0.08, rgb(60, 200, 255), Neon, NOCOL)

	-------------------------------------------------------------- the start lights ("el arbolito"). The phones switch them (ArranconesLuz)
	local start = K.model(B.place, "Arbol_Salida")
	local OFF = { PreStage = rgb(66, 62, 52), Stage = rgb(66, 62, 52), Amber1 = rgb(74, 50, 14), Amber2 = rgb(74, 50, 14), Amber3 = rgb(74, 50, 14), Green = rgb(14, 56, 26), Red = rgb(64, 14, 14) }
	local KINDS = { "Amber1", "Amber2", "Amber3", "Green", "Red" }
	for i, q in M.TREES do
		local at = B.at(q[1], q[2], 90, F)
		B.thing(start, "Arbolito", at)
		K.round(start, "ArbolTope", q[1], F, q[2], 9, 1.0, C.black, nil, { Transparency = 1, CastShadow = false })
		for _, side in { 1, -1 } do -- its right side is north
			local lane = (i - 1) * 2 + (side == 1 and 1 or 2)
			local function lamp(kind, x, y, z, wide)
				local p = K.part(start, "Luz_" .. kind, V3(0.09, wide, wide), at * CF.new(side * x, y, z) * CF.Angles(0, math.pi / 2, 0), OFF[kind], nil, NOCOL)
				p.Shape = Cylinder
				K.tag(p, "ArranconesLuz", { Lane = lane, Kind = kind })
			end
			lamp("PreStage", 1.15, 10.85, -0.38, 0.38) lamp("Stage", 0.45, 10.85, -0.38, 0.38)
			for k, kind in KINDS do lamp(kind, 0.98, 9.3 - 1.45 * (k - 1), -0.3, 1.02) end
		end
	end
	-- La Chispa stands on the yellow line (the phones put her there in the pose of the moment; this is the one without them)
	K.round(start, "MarcaChispa", M.FLAG[1], F - 0.36, M.FLAG[2], 0.4, 5.4, C.red, nil, { CanCollide = false, CastShadow = false })
	K.round(start, "MarcaChispa", M.FLAG[1], F - 0.35, M.FLAG[2], 0.4, 4.2, C.white, nil, { CanCollide = false, CastShadow = false })
	K.tag(B.thing(start, "Chispa1", B.at(M.FLAG[1], M.FLAG[2], 90, F + 0.06)), "ArranconesChispa", {})
	-- photo cells: at the line, at 60 feet, halfway, at the finish
	local cells = K.model(B.place, "Celdas")
	for i, x in { M.START, M.START + M.SPLITS[1], M.START + M.SPLITS[2], M.FINISH } do
		for _, z in { M.ASPHALT[1] - 0.4, 458, 486, M.ASPHALT[2] + 0.4 } do
			K.box(cells, "Celda", x - 0.28, x + 0.28, F - 0.2, F + 0.62, z - 0.2, z + 0.2, C.black, nil, NOCOL)
			K.box(cells, "CeldaLuz", x - 0.1, x + 0.1, F + 0.34, F + 0.5, z - 0.23, z + 0.23, rgb(255, 50, 40), Neon, NOCOL)
		end
	end
	for _, q in { { M.START + M.SPLITS[1], "60 PIES" }, { M.START + M.SPLITS[2], "MITAD" } } do
		K.box(cells, "LineaTiempo", q[1] - 0.15, q[1] + 0.15, F - 0.1, F + 0.02, M.ASPHALT[1], M.ASPHALT[2], rgb(190, 190, 186), nil, NOCOL)
		for _, z in { south + 1.5, north - 1.5 } do B.board(cells, q[1], z, 90, 6.6, 8.6, 6.0, rgb(16, 18, 22), q[2], rgb(255, 222, 90), { far = 210, over = 0, one = true }) end
	end

	-------------------------------------------------------------- the burnout boxes: wet ground, one for each lane
	local ground = K.model(B.place, "Quemadero")
	for _, z in M.LANES do K.part(ground, "Charco", V3(13, 0.05, 9), CF.new(441, F + 0.02, z), rgb(44, 52, 62), nil, { Transparency = 0.35, Reflectance = 0.25, CanCollide = false, CastShadow = false }) end
	local warn = B.board(ground, 433.0, 504.2, 90, 2.4, 4.6, 6.4, C.yellow, "QUEMA LLANTA AQUÍ", C.black, { far = 150, font = Font.LuckiestGuy, over = 0 })
	warn.Name = "Letrero"

	-------------------------------------------------------------- what hangs over the strip: bulbs, paper flags, checkered flags, one after the other
	local over = K.model(B.place, "Encima")
	local SOUTH, NORTH, HIGH = south + 2.2, north - 1.9, 18.4
	for i, x in { 524, 562, 600, 638, 676, 714, 752 } do
		for _, z in { SOUTH, NORTH } do K.round(over, "PosteAlto", x, 0, z, HIGH + 0.4, 0.42, C.steel, Metal, NOCOL) end
		local a, b = V3(x, HIGH, NORTH), V3(x, HIGH, SOUTH)
		if i % 2 == 1 then B.bulbs(over, a, b, 2.0, 12)
		elseif i % 4 == 2 then B.papers(over, a, b, 2.2, 15)
		else B.checkers(over, a, b, 2.2, 18) end
	end

	-------------------------------------------------------------- lamps
	local lamps = K.model(B.place, "Lamparas")
	B.mast(lamps, 501.4, 511.6, 28, 0.2, 64) B.mast(lamps, 590, 512.2, 0, 0.2) B.mast(lamps, 690, 512.2, 0, 0.2) B.mast(lamps, 774, 511.8, 0, 0.2)
	B.mast(lamps, 515.4, 434.0, 152, 0.2, 64) B.mast(lamps, 646, 433.2, 180, 0) B.mast(lamps, 733, 433.2, 180, 0)
end
