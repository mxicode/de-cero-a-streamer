--!native
-- Edit 018: the part at the street: avenue, paddock, saddling booths, Don Nacho, stable with the rivals, banda, tables, trucks
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.Carril, roblox.Color3.fromRGB
	local Metal, Wood, Fabric, Font = Enum.Material.Metal, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Font
	local Cylinder = Enum.PartType.Cylinder
	local old, G = B.old, M.GROUND
	local NOCOL = { CanCollide = false }
	local r = K.model(B.place, "Patio_Nuevo")
	local a, b = M.CROSS[1], M.CROSS[2]

	-------------------------------------------------------------- helpers, crowd.luau uses them as well
	local shirts = { rgb(236, 236, 232), rgb(58, 108, 180), rgb(190, 38, 44), rgb(34, 34, 40), rgb(232, 190, 60), rgb(58, 128, 80), rgb(140, 78, 150), rgb(236, 128, 60), rgb(120, 160, 192), rgb(204, 172, 140), rgb(232, 110, 150), rgb(24, 60, 110) }
	-- jump = goes up and down when a race is on (src/client/Carril)
	local flat = { Sentado1 = true, Sentado2 = true, Ella4 = true, Abuelo = true } -- whoever sits needs no shadow of their own
	function B.person(parent, kind, at, shirt, jump)
		local m = B.thing(parent, kind, at, { Camisa = shirt or B.pick(shirts) })
		if flat[kind] or at.Y > 2 then for _, p in m:GetChildren() do p.CastShadow = false end end
		if jump then K.tag(m, "CarrilPublico", { Brinca = jump }) end
		return m
	end
	-- sits on a chair (its place is that of the chair)
	function B.sits(parent, kind, x, z, turn, shirt) return B.person(parent, kind, B.at(x, z, turn, -0.05), shirt) end
	local paints = { rgb(170, 28, 34), rgb(236, 236, 232), rgb(26, 26, 30), rgb(26, 64, 140), rgb(150, 154, 162), rgb(30, 84, 54), rgb(196, 164, 112), rgb(40, 140, 150), rgb(208, 92, 30) }
	function B.truck(parent, kind, at, paint)
		local wide, high, long, mid = 7.8, 5.4, 19.6, 0
		if kind == "Mamalona" then wide, high, long = 8.6, 6.0, 19.8 end
		return B.thing(parent, kind, at, { Pintura = paint or B.pick(paints) }, { wide, high, long, 0, high / 2 + 0.2, mid })
	end
	function B.fire(parent, x, z, y)
		local d = B.thing(parent, "Tambo", B.at(x, z, B.chance() * 90, y))
		for i, f in { { 0, 3.7, 0, 1.2, rgb(255, 150, 40) }, { 0.35, 4.4, 0.2, 0.85, rgb(255, 196, 70) }, { -0.3, 4.2, -0.25, 0.75, rgb(255, 110, 30) } } do
			local p = K.part(parent, "Lumbre", V3(f[4], f[4] * 1.5, f[4]), CF.new(x + f[1], (y or G) + f[2], z + f[3]) * CF.Angles(0.5, i, 0.6), f[5], Enum.Material.Neon, NOCOL)
			K.tag(p, "CarrilLumbre", {})
			if i == 1 then K.light(p, 1.6, 26, rgb(255, 150, 70), true) end
		end
		return d
	end
	-- something hung across: cable in short pieces that sag, and what hangs on it
	local function hang(parent, from, to, sag, n, each)
		local function at(t) return from:Lerp(to, t) - V3(0, sag * 4 * t * (1 - t), 0) end
		for i = 0, 3 do
			local p, q = at(i / 4), at((i + 1) / 4)
			K.part(parent, "Cable", V3(0.09, 0.09, (q - p).Magnitude), CF.new((p + q) / 2, q), C.black, nil, NOCOL)
		end
		local look = CF.new(V3(0, 0, 0), to - from)
		for i = 1, n do each(CF.new(at((i - 0.5) / n)) * look, i) end
	end
	local papers = { rgb(236, 44, 120), rgb(20, 170, 190), rgb(252, 204, 40), rgb(60, 170, 70), rgb(240, 110, 30), rgb(126, 60, 176), rgb(244, 244, 240), rgb(214, 30, 40) }
	function B.papers(parent, from, to, sag, n) -- papel picado
		local first = math.floor(B.chance() * #papers)
		hang(parent, from, to, sag, n, function(at, i) K.part(parent, "PapelPicado", V3(0.05, 1.5, 2.0), at * CF.new(0, -0.8, 0), papers[(first + i) % #papers + 1], Fabric, NOCOL) end)
	end
	function B.bulbs(parent, from, to, sag, n) -- warm light bulbs. "Foco": DayNightCycle switches them
		hang(parent, from, to, sag, n, function(at) K.part(parent, "Foco", V3(0.6, 0.6, 0.6), at * CF.new(0, -0.4, 0), rgb(255, 220, 130), Enum.Material.Neon, NOCOL).Shape = Enum.PartType.Ball end)
	end

	-------------------------------------------------------------- the avenue from the street to the arch
	for i = 0, 1 do K.box(r, "Avenida", a, b, -0.2, 0.17, 438 + i * 73, 511 + i * 73, C.path, Enum.Material.Ground) end
	-- old tires half in the ground, painted, along both sides
	local flag = { rgb(24, 120, 62), C.white, rgb(200, 30, 34) }
	for _, s in { { a - 1, 451, 458 }, { a - 1, 475, 501 }, { a - 1, 517, 541 }, { b + 1, 451, 463 }, { b + 1, 474, 520 }, { b + 1, 543, 558 } } do
		local n = math.max(1, math.floor((s[3] - s[2]) / 4.4))
		for i = 0, n do
			local at = CF.new(s[1], 0.1, s[2] + (s[3] - s[2]) * i / n)
			K.part(r, "LlantaPintada", V3(0.9, 2.7, 2.7), at, flag[i % 3 + 1], nil, NOCOL).Shape = Cylinder
			K.part(r, "LlantaHueco", V3(0.94, 1.2, 1.2), at, C.black, nil, NOCOL).Shape = Cylinder
		end
	end
	for _, z in { 454, 468, 492, 506, 546 } do -- (none close to the arch: they would hide its name)
		for _, x in { a - 2, b + 2 } do K.round(r, "PostePapel", x, 0, z, 14.2, 0.4, C.wood, Wood, NOCOL) end
		B.papers(r, V3(a - 2, 14, z), V3(b + 2, 14, z), 1.3, 11)
	end

	-------------------------------------------------------------- the paddock: here the horses walk before the race
	local pad = K.model(r, "Paddock")
	local p1, p2, pz = M.PADDOCK[1], M.PADDOCK[2], M.PADDOCK[3]
	local out, inner = 20, 11
	local function oval(name, wide, y, color, material)
		K.box(pad, name, p1, p2, -0.1, y, pz - wide, pz + wide, color, material, { CanCollide = false })
		for _, x in { p1, p2 } do K.round(pad, name, x, -0.1, pz, y + 0.09, wide * 2, color, material, { CanCollide = false }) end
	end
	oval("PaddockTierra", out, 0.16, C.dirt, Enum.Material.Ground)
	oval("PaddockPasto", inner, 0.32, rgb(74, 128, 58), Enum.Material.Grass)
	local function rail(from, to)
		local mid = CF.new((from + to) / 2, to) * CF.Angles(0, math.pi / 2, 0)
		local long = (to - from).Magnitude
		K.part(pad, "Baranda", V3(long + 0.1, 0.4, 0.4), mid * CF.new(0, 3.4, 0), C.rail, nil, NOCOL).Shape = Cylinder
		K.part(pad, "BarandaBaja", V3(long + 0.1, 0.26, 0.26), mid * CF.new(0, 1.8, 0), C.rail, nil, { CanCollide = false, CastShadow = false }).Shape = Cylinder
		K.part(pad, "MuroBaranda", V3(long, 3.8, 0.4), mid * CF.new(0, 1.9, 0), C.rail, nil, { Transparency = 1, CastShadow = false, CanCollide = true, CanQuery = false })
		K.round(pad, "PosteBaranda", from.X, G, from.Z, 3.4, 0.34, C.rail, nil, NOCOL)
	end
	local n = 7
	for i = 0, n - 1 do
		local r1, r2 = math.rad(-90 + i * 180 / n), math.rad(-90 + (i + 1) * 180 / n)
		if i ~= (n - 1) / 2 then rail(V3(p2 + out * math.cos(r1), G, pz + out * math.sin(r1)), V3(p2 + out * math.cos(r2), G, pz + out * math.sin(r2))) end -- (open to the avenue)
		rail(V3(p1 - out * math.cos(r1), G, pz - out * math.sin(r1)), V3(p1 - out * math.cos(r2), G, pz - out * math.sin(r2)))
	end
	for _, k in { -1, 1 } do rail(V3(p1, G, pz + k * out), V3(p2, G, pz + k * out)) end
	K.round(pad, "PosteBaranda", p2 + out * math.cos(math.rad(-90 + 180 * 3 / n)), G, pz + out * math.sin(math.rad(-90 + 180 * 3 / n)), 3.4, 0.34, C.rail, nil, NOCOL)
	-- in the middle: a mesquite, flowers, somebody who watches the horses
	local mx = (p1 + p2) / 2
	K.round(pad, "Tronco", mx, 0.2, pz, 7.4, 1.1, rgb(92, 74, 56), Enum.Material.Wood)
	for _, q in { { 0, 9.2, 0, 8 }, { -3.2, 8.2, 1.2, 6 }, { 3.0, 8.4, -1.6, 6.4 }, { 0.8, 8.0, 3.0, 5.6 } } do K.ball(pad, "Copa", mx + q[1], q[2], pz + q[3], q[4], rgb(96, 122, 64), Enum.Material.Grass, NOCOL) end
	for i = 0, 15 do
		local t = math.rad(i * 22.5)
		local side = math.cos(t) >= 0 and p2 or p1
		K.ball(pad, "Flor", side + 9.6 * math.cos(t), 0.75, pz + 9.6 * math.sin(t), 1.1, ({ rgb(214, 36, 44), rgb(250, 246, 240), rgb(236, 90, 150), rgb(250, 200, 40) })[i % 4 + 1], Fabric, NOCOL)
	end
	B.person(pad, "Caballerango", B.at(p2 + 2, pz + 5, -60, 0.4))
	B.person(pad, "Abuelo", B.at(p1 - 1, pz + 4, 170, 0.0), rgb(236, 236, 232)) B.thing(pad, "Silla", B.at(p1 - 1, pz + 4, 170, 0.35))
	-- over the way in
	for _, k in { -1, 1 } do K.round(pad, "PosteLetrero", p2 + out + 0.6, 0, pz + k * 5.6, 12, 0.5, C.wood, Wood) end
	local name = K.box(pad, "Letrero", p2 + out + 0.4, p2 + out + 0.8, 9.2, 12, pz - 5.6, pz + 5.6, C.green)
	K.sign(name, "Right", "PADDOCK", C.white, { far = 260 }) K.sign(name, "Left", "SUERTE, COMPA", C.white, { far = 120 })
	-- whom one runs against next (every phone writes its own)
	local next = K.box(pad, "TableroRetador", p2 + out + 0.7, p2 + out + 1.1, 3.6, 10.6, pz - 19.5, pz - 7.2, rgb(16, 20, 26))
	for _, z in { pz - 19, pz - 7.7 } do K.round(pad, "PosteLetrero", p2 + out + 0.4, 0, z, 10.8, 0.4, C.steel, Metal) end
	K.board(next, "Right", rgb(16, 20, 26), {
		{ "Titulo", "TU SIGUIENTE RETADOR", rgb(255, 214, 80), 0.04, 0.05, 0.92, 0.16 }, { "Nombre", "LA CHANCLA", C.white, 0.04, 0.23, 0.92, 0.28 },
		{ "Jinete", "MONTA: DON BETO", rgb(190, 200, 210), 0.04, 0.53, 0.92, 0.13 }, { "Tiempo", "15.40 s · $100", rgb(120, 230, 140), 0.04, 0.70, 0.92, 0.22 },
	}, { font = Font.GothamBlack, far = 200, bright = 1.4 })
	K.tag(next, "CarrilTablero", { Que = "retador" })

	-------------------------------------------------------------- the two corrals keep three horses
	local corral = K.model(r, "Corral")
	local coat = function(q) return { Cuerpo = rgb(q[1][1], q[1][2], q[1][3]), Patas = rgb(q[2][1], q[2][2], q[2][3]), Crin = rgb(q[3][1], q[3][2], q[3][3]) } end
	function B.horse(parent, what, at, colors) return B.thing(parent, what, at, colors, { 2.0, 4.6, 6.6, 0, 3.4, 0 }) end
	B.coats = {
		coat({ { 122, 66, 34 }, { 40, 28, 24 }, { 26, 20, 18 } }), coat({ { 206, 162, 100 }, { 236, 226, 206 }, { 246, 238, 220 } }), coat({ { 60, 42, 34 }, { 40, 30, 26 }, { 22, 18, 17 } }),
		coat({ { 172, 168, 162 }, { 110, 106, 104 }, { 220, 218, 212 } }), coat({ { 150, 78, 40 }, { 238, 232, 222 }, { 176, 104, 56 } }),
	}
	B.horse(corral, "Caballo2", B.at(112, 556, 40), B.coats[1]) B.horse(corral, "Caballo1", B.at(126, 566, -70), B.coats[2]) B.horse(corral, "Caballo2", B.at(140, 552, 150), B.coats[4])
	B.horse(corral, "Caballo1", B.at(89, 491, 10), B.coats[3]) B.horse(corral, "Caballo2", B.at(90, 526, 185), B.coats[5])
	local warm = K.find("LosMochis_v4/15_Carril_Caballos/Corral_Calentamiento")
	assert(K.goneAll(warm, { "Persona" }) == 2)
	B.person(corral, "Caballerango", B.at(93.4, 489, 70, 0.2)) B.person(corral, "Cruzado", B.at(95, 527, 100, 0.2))
	B.person(corral, "Recargado", B.at(150.3, 556, 90)) B.person(corral, "Morro", B.at(150.6, 560, 80))
	for _, q in { { 118, 574 }, { 121, 574.4 }, { 119.6, 574.2, 1.7 } } do K.box(corral, "Paca", q[1] - 1.4, q[1] + 1.4, G + (q[3] or 0), G + 1.7 + (q[3] or 0), q[2] - 1, q[2] + 1, C.straw, Enum.Material.Grass) end

	-------------------------------------------------------------- scales, vet, farrier: open towards the avenue
	local function booth(name, z1, z2, color)
		local m = K.model(r, "Puesto_" .. name)
		K.box(m, "Piso", 163, 176, -0.1, 0.3, z1, z2, rgb(150, 146, 140), Enum.Material.Concrete)
		for _, z in { z1 + 0.3, z2 - 0.3 } do
			K.box(m, "Poste", 163.1, 163.6, 0, 9.0, z - 0.25, z + 0.25, C.wood2, Wood)
			K.box(m, "Poste", 175.2, 175.7, 0, 10.2, z - 0.25, z + 0.25, C.wood2, Wood)
		end
		K.box(m, "Fondo", 163, 163.4, 0.3, 8.9, z1, z2, C.wood, Wood, { CanCollide = true })
		K.part(m, "TechoLamina", V3(14.6, 0.3, z2 - z1 + 1.2), CF.new(169.6, 9.9, (z1 + z2) / 2) * CF.Angles(0, 0, math.rad(5.2)), C.sheet, Enum.Material.CorrodedMetal, { CanCollide = true, CastShadow = true })
		local s = K.box(m, "Letrero", 176.0, 176.35, 8.4, 10.3, z1 + 0.6, z2 - 0.6, color)
		K.sign(s, "Right", name, C.white, { far = 220 })
		return m
	end
	local scale = booth("BÁSCULA", 543, 554, C.blue)
	K.box(scale, "Plataforma", 167.6, 171.4, 0.3, 0.75, 546.6, 550.4, rgb(90, 94, 100), Enum.Material.DiamondPlate)
	K.box(scale, "Columna", 167.8, 168.4, 0.7, 5.6, 548.2, 548.8, C.steel, Metal)
	K.part(scale, "Caratula", V3(0.5, 2.9, 2.9), CF.new(168.3, 6.6, 548.5), C.red, Metal, NOCOL).Shape = Cylinder
	local dial = K.part(scale, "Caratula", V3(0.6, 2.4, 2.4), CF.new(168.32, 6.6, 548.5), C.white, nil, NOCOL) dial.Shape = Cylinder
	K.part(scale, "Aguja", V3(0.05, 1.1, 0.14), CF.new(168.66, 6.9, 548.7) * CF.Angles(math.rad(35), 0, 0), C.red, nil, NOCOL)
	B.person(scale, "Parado1", B.at(170.1, 548.5, -90, 0.75), rgb(250, 200, 30)) B.person(scale, "Ella3", B.at(172.6, 545.4, 150, 0.3), rgb(236, 236, 232))
	local rule = K.box(scale, "Regla", 163.4, 163.55, 3.2, 6.6, 544.2, 552.8, C.lime) K.sign(rule, "Right", "PESO PAREJO,\nCARRERA PAREJA", rgb(140, 30, 30), { far = 90, font = Font.LuckiestGuy })
	local vet = booth("VETERINARIO", 556, 567, rgb(22, 128, 70))
	B.horse(vet, "Caballo1", B.at(168.8, 561.5, 0, 0.3), B.coats[2]) B.person(vet, "Doctora", B.at(172.4, 560.6, 90, 0.3), rgb(240, 244, 246))
	K.box(vet, "Botiquin", 163.4, 163.9, 3.4, 5.6, 558.4, 561.0, C.white) K.box(vet, "Cruz", 163.88, 163.95, 4.1, 4.9, 559.1, 560.3, rgb(28, 140, 78), nil, NOCOL) K.box(vet, "Cruz", 163.88, 163.96, 3.8, 5.2, 559.4, 560.0, rgb(28, 140, 78), nil, NOCOL)
	local smith = booth("HERRERO", 569, 580, rgb(120, 58, 28))
	K.round(smith, "Tronco", 170.2, 0.3, 574.5, 1.7, 1.8, C.wood2, Enum.Material.Wood)
	K.box(smith, "Yunque", 169.6, 170.8, 2.0, 2.6, 574.0, 575.0, rgb(58, 60, 66), Metal) K.box(smith, "Yunque", 169.4, 171.0, 2.6, 3.2, 573.2, 576.2, rgb(70, 72, 78), Metal)
	K.box(smith, "Fragua", 164.4, 167.4, 0.3, 2.6, 570.4, 573.4, rgb(120, 84, 70), Enum.Material.Brick) K.box(smith, "Brasas", 164.7, 167.1, 2.5, 2.8, 570.7, 573.1, rgb(255, 110, 30), Enum.Material.Neon)
	for i = 0, 5 do
		for a2 = -120, 120, 40 do
			local q = math.rad(a2)
			K.part(smith, "Herradura", V3(0.2, 0.52, 0.22), CF.new(163.55, 6.2 + 0.62 * math.cos(q) * -1, 570.6 + i * 1.6 + 0.55 * math.sin(q)) * CF.Angles(q, 0, 0), rgb(84, 86, 92), Metal, NOCOL)
		end
	end
	B.person(smith, "Parado2", B.at(171.6, 577.2, 40, 0.3), rgb(180, 170, 150))

	-------------------------------------------------------------- Don Nacho: he puts one into the next race
	local nacho = K.model(r, "Inscripciones")
	K.box(nacho, "Piso", 206.5, 219, -0.1, 0.25, 561, 583, C.wood2, Wood)
	for _, z in { 561.4, 582.6 } do for _, x in { 207.0, 218.6 } do K.box(nacho, "Poste", x - 0.3, x + 0.3, 0, x < 210 and 14.6 or 13.4, z - 0.3, z + 0.3, C.wood, Wood) end end
	K.part(nacho, "TechoLamina", V3(15.4, 0.35, 24), CF.new(212.6, 14.2, 572) * CF.Angles(0, 0, math.rad(-5.4)), rgb(158, 60, 44), Enum.Material.CorrodedMetal, { CanCollide = true, CastShadow = true })
	local title = K.box(nacho, "Letrero", 205.8, 206.2, 12.0, 14.8, 561.5, 582.5, rgb(150, 26, 30))
	K.sign(title, "Left", "CARRERAS AQUÍ CON DON NACHO", rgb(255, 232, 170), { far = 300, font = Font.Bangers })
	local list = K.box(nacho, "TableroRetadores", 217.6, 218.0, 1.6, 12.4, 562.2, 581.8, rgb(24, 58, 42))
	local rows = { { "Titulo", "RETADORES DEL CARRIL", rgb(255, 214, 80), 0.03, 0.02, 0.94, 0.11 } }
	for i, q in M.RIVALS do
		table.insert(rows, { "Fila" .. i, string.format("%d · %s · %.1f s", i, q.star and "LA ESTRELLA" or string.upper(q.name), q.time), C.white, 0.04, 0.14 + (i - 1) * 0.105, 0.92, 0.095, true })
	end
	table.insert(rows, { "Abajo", "ARRASTRE LIMPIO · GANA LA PRIMERA NARIZ", rgb(200, 220, 205), 0.03, 0.90, 0.94, 0.07 })
	K.board(list, "Left", rgb(24, 58, 42), rows, { font = Font.GothamBold, far = 190, bright = 1.2 })
	K.tag(list, "CarrilTablero", { Que = "retadores" })
	K.box(nacho, "Mesa", 208.0, 210.4, 0.2, 3.2, 570.5, 579.5, C.wood, Wood) K.box(nacho, "Mantel", 207.9, 210.5, 3.2, 3.32, 570.4, 579.6, rgb(200, 36, 44), Fabric)
	for i = 0, 2 do K.box(nacho, "Trofeo", 208.8, 209.4, 3.3, 3.7, 572.4 + i * 1.4, 573.0 + i * 1.4, C.black) K.ball(nacho, "Trofeo", 209.1, 4.3, 572.7 + i * 1.4, 0.9, C.gold, Metal, NOCOL) end
	local boss = B.person(nacho, "DonNacho", B.at(M.NACHO[1], M.NACHO[2], 90, 0.25), rgb(240, 238, 230))
	K.tag(boss:FindFirstChild("Camisa"), "CarrilNacho", {})
	B.person(nacho, "Sentado1", B.at(212.6, 575, 90, -0.05), rgb(58, 108, 180)) B.thing(nacho, "Silla", B.at(212.6, 575, 90, 0.25))

	-------------------------------------------------------------- the stable: the rivals live here
	local st = K.model(r, "Retadores")
	for i, x in { 227, 237, 247, 257, 267, 277 } do
		local q = M.RIVALS[i]
		local away = q.id == "fantasma" -- comes at night, nobody knows from where: an empty stall
		if not away then B.horse(st, "Caballo1", B.at(x, 572.2, ({ 0, 14, -12, 6, -8 })[i], 0.4), coat({ q.coat.body, q.coat.legs, q.coat.mane })) end
		K.box(st, "Paja", x - 4.6, x + 4.6, 0.35, 0.55, 565, 578.8, C.straw, Enum.Material.Grass, NOCOL)
		local s = K.box(st, "LetreroRetador", x - 4.2, x + 4.2, 8.4, 10.2, 563.8, 564.1, away and C.black or C.green)
		K.sign(s, "Front", string.upper(q.name) .. (away and "\nLLEGA DE NOCHE" or "\n" .. string.format("%.1f s", q.time)), C.white, { far = 130, high = 0.06 })
	end
	K.box(st, "VigaLetreros", 222.5, 283.5, 10.2, 10.6, 563.7, 564.2, C.steel, Metal, NOCOL)
	-- (the name of the stable was on its back wall, behind these boards: now it stands on the edge of the roof)
	K.shift(old.LetreroCaballeriza, 0, 3.2, -40.7)
	B.person(st, "Caballerango", B.at(242, 560, 180, 0.4)) B.person(st, "Cruzado2", B.at(262, 559, 160, 0.4)) B.person(st, "Ella1", B.at(265.4, 558.6, 200, 0.4)).Name = "Ella1"
	-- the star sleeps in its own trailer
	local star = K.model(r, "Estrella")
	B.thing(star, "Remolque", B.at(213.4, 551, 180), { Pintura = rgb(20, 24, 40) }, { 7, 8.8, 12.6, 0, 4.6, -0.2 })
	local s = K.box(star, "Letrero", 209.7, 209.95, 5.0, 8.2, 546.2, 556.4, rgb(20, 24, 40))
	K.sign(s, "Left", "LA ESTRELLA\nNO MOLESTAR", rgb(255, 214, 80), { far = 200, font = Font.Bangers })
	B.person(star, "Cruzado", B.at(208.4, 545, 90), C.black)

	-------------------------------------------------------------- banda on the stage, people in front, trucks behind them
	local stage = K.find("LosMochis_v4/15_Carril_Caballos/Escenario")
	assert(K.goneAll(stage, { "Tuba", "Tambora", "Tarola" }) == 3)
	local band = K.model(r, "Banda")
	local wine = rgb(146, 22, 36)
	for _, q in { { "Tuba", 250.4, 446.4 }, { "Clarinete", 256, 446.8 }, { "Clarinete", 260, 446.8 }, { "Tambora", 266.0, 445.0 }, { "Tarola", 270.2, 445.4 }, { "Trompeta", 274, 446.8 }, { "Trompeta2", 278, 446.8 }, { "Canta", 263, 452.4 } } do
		K.tag(B.person(band, q[1], B.at(q[2], q[3], 180, 4.0), q[1] == "Canta" and C.white or wine), "CarrilBanda", {})
	end
	K.write(stage.PantallaLED, "BANDA LA MERA RAYA\nTAMBORA SINALOENSE EN VIVO")
	local dance = K.model(r, "Baile")
	for _, q in { { "Grito1", 243, 464, -20 }, { "Ella1", 247.4, 467, 10 }, { "Graba", 252, 462.4, -6 }, { "Ondea", 257, 466.6, 8 }, { "Ella2", 261.4, 463.4, -8 }, { "Grito2", 266, 467.6, 16 }, { "Morro", 269, 462.2, 12 }, { "Ella3", 273.6, 465.4, 24 }, { "Parado1", 278, 468.4, 30 } } do
		B.person(dance, q[1], B.at(q[2], q[3], q[4]), nil, 0.5)
	end
	for i, q in { { "Troca", 237, rgb(178, 30, 36) }, { "Mamalona", 249.5, rgb(24, 24, 28) }, { "Troca", 262, rgb(36, 140, 150) }, { "Mamalona", 274.5, rgb(236, 236, 232) } } do
		local at = B.at(q[2], 504, 180)
		B.truck(dance, q[1], at, q[3])
		local bed, tail = q[1] == "Troca" and 2.72 or 3.62, q[1] == "Troca" and 10.4 or 10.7
		if i % 2 == 0 then for k = -1, 1, 2 do B.thing(dance, "Bocina", at * CF.new(k * 1.6, bed, 5.6) * CF.Angles(0, math.pi, 0)) end end
		B.person(dance, ({ "Sentado1", "Ella4", "Abuelo", "Sentado2" })[i], at * CF.new(-1.6, bed + 0.05 - 2.1, tail - 0.4) * CF.Angles(0, math.pi, 0))
		if i ~= 3 then B.person(dance, ({ "Ella4", "Sentado2", "x", "Ella4" })[i], at * CF.new(1.5, bed + 0.05 - 2.1, tail - 0.4) * CF.Angles(0, math.pi, 0)) end
	end
	B.fire(dance, 255.8, 484) B.fire(dance, 231, 487)
	for _, q in { { "Parado2", 252.6, 482.6, -120 }, { "Ella3", 258.8, 485.4, 70 }, { "Cruzado2", 233.6, 484.8, 45 } } do B.person(dance, q[1], B.at(q[2], q[3], q[4])) end
	for i = 0, 2 do B.papers(dance, V3(236 + i * 17, 13, 458.6), V3(236 + i * 17, 12.4, 478), 1.4, 9) end
	-- elotes, where the avenue begins
	local corn = K.model(r, "Elotes")
	B.thing(corn, "Carrito", B.at(212, 468, 90), nil, { 3.8, 3.6, 2.6 })
	B.person(corn, "Ella3", B.at(215.4, 468, 90), rgb(236, 110, 60))
	local menu = K.box(corn, "Letrero", 210.0, 210.25, 7.9, 9.7, 464.6, 471.4, rgb(250, 196, 36)) K.sign(menu, "Left", "🌽 ELOTES · ESQUITES", rgb(120, 40, 20), { far = 160, font = Font.LuckiestGuy })
	B.person(corn, "Morro", B.at(208.6, 466.4, -80)) B.person(corn, "Ella2", B.at(207.8, 470.4, -70))

	-------------------------------------------------------------- the tables get chairs one knows, and guests
	local gone = K.goneAll(old, { "MesaPlastico", "SillaPlastico", "RespaldoSilla", "PatasSilla" })
	assert(gone == 2 + 8 + 8 + 8, "tables: " .. gone)
	local eat = K.model(r, "Mesas")
	function B.table(parent, x, z, guests, color)
		B.thing(parent, "Mesa", B.at(x, z, 0, 0.12), { Mesa = color or C.white }, { 3, 2.6, 3 })
		for i, q in { { 0, 2.6, 0 }, { 2.6, 0, 90 }, { 0, -2.6, 180 }, { -2.6, 0, -90 } } do
			B.thing(parent, "Silla", B.at(x + q[1], z + q[2], q[3], 0.12), { Silla = color or C.white })
			if guests[i] then B.sits(parent, guests[i], x + q[1], z + q[2], q[3]) end
		end
	end
	B.table(eat, 122, 466, { "Sentado1", nil, "Ella4", "Abuelo" }) B.table(eat, 158, 466, { nil, "Sentado2", "Ella4", nil }, rgb(200, 34, 38))
	B.table(eat, 140, 466, { "Ella4", "Sentado1", nil, nil }, rgb(30, 90, 170))
	for _, x in { 134, 146 } do for _, z in { 460.3, 471.7 } do K.box(eat, "PataToldo", x - 0.2, x + 0.2, 0, 9, z - 0.2, z + 0.2, C.steel, Metal) end end
	K.box(eat, "Lona", 134, 146, 9, 9.4, 460, 472, rgb(24, 110, 60), Fabric)

	-------------------------------------------------------------- the ones at the door
	local door = K.model(r, "Puerta")
	B.person(door, "Cruzado", B.at(206.6, 440.6, 30), C.black) B.person(door, "Parado2", B.at(174.4, 440.8, -30), rgb(60, 62, 70))
	local note = K.box(door, "Letrero", 205.2, 211.4, 2.6, 6.4, 436.55, 436.8, rgb(246, 240, 224))
	K.sign(note, "Front", "PÁSELE… PERO\nCALLADITO", rgb(170, 24, 28), { far = 110, font = Font.PermanentMarker })
end
