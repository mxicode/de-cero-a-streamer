--!native
-- Edit 018: who watches and what they came in: stands, pickups at the rail, food between arch and stands, trailers, the gate's crew
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.Carril, roblox.Color3.fromRGB
	local Metal, Wood, Fabric, Font = Enum.Material.Metal, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Font
	local old, G = B.old, M.GROUND
	local NOCOL = { CanCollide = false }
	local z1, z2 = M.RAIL[1], M.RAIL[2]

	-------------------------------------------------------------- the stands: some sit, the loud ones stand on the bench
	local stands = K.model(B.place, "Publico_Gradas")
	local seats = K.all(old, "AsientoGrada")
	assert(#seats == 190, "seats: " .. #seats)
	table.sort(seats, function(p, q)
		local a, b = p.CFrame, q.CFrame
		if math.abs(a.X - b.X) > 0.5 then return a.X < b.X end
		return a.Z < b.Z
	end)
	local kinds = { "Sentado1", "Ella4", "Sentado2", "Sentado1", "Abuelo", "Ella4", "Sentado2" }
	local loud = { "Grito1", "Ella1", "Grito2", "Ondea", "Morro" }
	local sit, stand = 0, 0
	for i, seat in seats do
		if i % 5 == 2 or i % 13 == 7 then
			local top = seat.CFrame.Y + seat.Size.Y / 2
			local up = i % 4 == 1
			local kind = up and loud[stand % #loud + 1] or kinds[sit % #kinds + 1]
			if up then stand += 1 else sit += 1 end
			K.touch(seat, "taken") seat.Disabled = true
			local at = CF.new(seat.CFrame.X, up and top or top - 2.02, seat.CFrame.Z) * CF.Angles(0, math.pi + 0.3 * (B.chance() - 0.5), 0)
			B.person(stands, kind, at, nil, up and 0.9 or 0.35)
		end
	end
	print(string.format("   stands: %d sit, %d stand", sit, stand))

	-------------------------------------------------------------- pickups backed up to the rail on the other side
	local south = K.model(B.place, "Trocas_Barrera")
	local zc = 705.9
	local on = { { "Sentado1", "Ella4" }, { "Grito1", "Sentado2" }, { "Ella4", "Abuelo" }, { "Sentado2", "Ella1" }, { "Ondea", "Sentado1" }, { "Sentado1", "Morro" } }
	local xs = { 236, 249, 262, 275, 302, 315, 328, 356, 369, 382, 414, 427, 458, 504, 517, 562 }
	for i, x in xs do
		local kind = (i % 3 == 0 or i % 7 == 1) and "Mamalona" or "Troca"
		local at = B.at(x + 1.5 * (B.chance() - 0.5), zc + 0.8 * B.chance(), 0 + 5 * (B.chance() - 0.5)) * CF.Angles(0, math.pi, 0) * CF.Angles(0, math.pi, 0)
		at = CF.new(at.X, G, at.Z) * CF.Angles(0, math.rad(180 + 6 * (B.chance() - 0.5)), 0)
		B.truck(south, kind, at)
		local bed, tail = kind == "Troca" and 2.72 or 3.62, kind == "Troca" and 10.4 or 10.7
		local two = on[i % #on + 1]
		for k, who in two do
			local side = k == 1 and -1.7 or 1.7
			local sits = who == "Sentado1" or who == "Sentado2" or who == "Ella4" or who == "Abuelo"
			local p = at * CF.new(side, sits and bed + 0.05 - 2.1 or bed, sits and tail - 0.4 or 7.0 + B.chance()) * CF.Angles(0, math.pi + 0.4 * (B.chance() - 0.5), 0)
			B.person(south, who, p, nil, sits and 0.3 or 0.9)
		end
		if i % 5 == 3 then B.thing(south, "Hielera", at * CF.new(0, bed, 7.6), { Hielera = B.pick({ C.red, C.blue, C.white }) }) end
		if i % 6 == 5 then for k = -1, 1, 2 do B.thing(south, "Bocina", at * CF.new(k * 1.7, bed, 5.2) * CF.Angles(0, math.pi, 0)) end end
	end
	-- at the rail
	for i, q in { { "Recargado", 222, 0 }, { "Grito1", 226.6, 10 }, { "Graba", 229.4, 20 }, { "Recargado", 285, -5 }, { "Apunta", 289, 20 }, { "Ella2", 293.4, 5 }, { "Grito2", 341, 0 }, { "Morro", 344.4, 8 }, { "Recargado", 347.6, -6 },
		{ "Ella1", 395, 10 }, { "Ondea", 399.6, -8 }, { "Apunta", 440, 24 }, { "Recargado", 444, 4 }, { "Ella2", 472, 10 }, { "Cruzado", 533, -10 }, { "Grito1", 537, 6 }, { "Cruzado2", 579, 0 } } do
		B.person(south, q[1], B.at(q[2], z2 + 2.6 + (q[1] == "Recargado" and 0 or 0.8 * B.chance()), q[3]), nil, (q[1] == "Grito1" or q[1] == "Grito2" or q[1] == "Ondea" or q[1] == "Ella1" or q[1] == "Morro") and 0.9 or 0.35)
	end
	local north = K.model(B.place, "Publico_Barda")
	for i, q in { { "Recargado", 236, 180 }, { "Graba", 243, 170 }, { "Ella2", 262, 180 }, { "Recargado", 268, 186 }, { "Morro", 271, 176 }, { "Apunta", 311, 150 }, { "Recargado", 316, 180 }, { "Ella1", 345, 176 }, { "Cruzado", 350, 190 }, { "Grito2", 168, 176 }, { "Recargado", 172.6, 180 } } do
		B.person(north, q[1], B.at(q[2], z1 - 2.6, q[3]), nil, (q[1] == "Grito2" or q[1] == "Ella1" or q[1] == "Morro") and 0.9 or 0.35)
	end
	-- light towers with their generator, fire in drums, tires
	for _, x in { 288, 398, 473, 590, 716 } do
		local at = B.at(x, 703.5, 0)
		B.thing(south, "TorreLuz", at, nil, { 4.2, 4, 6.4 })
		for _, dx in { -2.4, 2.4 } do for _, y in { 18.65, 16.55 } do K.part(south, "Reflector", V3(1.7, 1.0, 0.1), at * CF.new(dx, y, -3.06), rgb(255, 250, 228), Enum.Material.Neon, NOCOL) end end
		local bulb = K.part(south, "FocoTorre", V3(0.3, 0.3, 0.3), at * CF.new(0, 17.6, -4) * CF.Angles(math.rad(34), 0, 0), C.steel, nil, { Transparency = 1, CanCollide = false, CastShadow = false })
		local l = roblox.Instance.new("SpotLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Bottom, 130, 58, 2, rgb(255, 246, 224), false
		l.Parent = bulb
	end
	for _, q in { { 229.5, 700 }, { 342, 704 }, { 441, 703 }, { 540, 702 }, { 612, 703 }, { 160, 700 } } do B.fire(south, q[1], q[2]) end
	for _, q in { { 344.6, 701.6, "Parado2", 60 }, { 339, 706, "Cruzado2", -50 }, { 537.4, 705.6, "Parado1", -40 }, { 542.8, 704.6, "Ella3", 60 }, { 609, 705, "Cruzado", -60 }, { 157.4, 702.4, "Abuelo", -50 }, { 162.6, 702.2, "Parado2", 50 } } do
		local seat = q[3] == "Abuelo"
		if seat then B.thing(south, "Silla", B.at(q[1], q[2], q[4])) end
		B.person(south, q[3], B.at(q[1], q[2], q[4], seat and -0.05 or nil))
	end
	for _, q in { { 176.2, z2 + 3 }, { 207.8, z2 + 3 }, { 176.2, z1 - 3 }, { 815, z1 - 4 }, { 815, z2 + 4 }, { 833, z1 - 4 }, { 833, z2 + 4 } } do
		B.thing(south, "Llantas", B.at(q[1], q[2], 30)) K.round(south, "LlantasTope", q[1], 0, q[2], 3.6, 2.7, C.black, nil, { Transparency = 1, CastShadow = false })
	end
	-- further out, where one is fast: pennants along the rail
	for i = 0, 11 do
		local x = 604 + i * 18
		if math.abs(x - 716) > 5 then
			K.round(south, "PosteBanderin", x, 0, z2 + 5, 9.4, 0.3, C.white, Metal, NOCOL)
			K.part(south, "Banderin", V3(2.8, 1.8, 0.06), CF.new(x + 1.5, 8.3, z2 + 5) * CF.Angles(0, 0.35, 0.05), ({ rgb(24, 120, 62), C.white, rgb(200, 30, 34), C.yellow })[i % 4 + 1], Fabric, NOCOL)
		end
	end
	-- the way back to the gate, and the brecha
	local ways = K.model(B.place, "Caminos")
	for i = 0, 2 do K.box(ways, "Camino", 150 + i * 244.6, 150 + (i + 1) * 244.6, -0.3, 0.16, M.ROAD[1], M.ROAD[2], C.path, Enum.Material.Ground) end
	K.box(ways, "Camino", M.CROSS[1], M.CROSS[2], -0.3, 0.18, z2 + 4, M.ROAD[2], C.path, Enum.Material.Ground)
	K.box(ways, "Brecha", 471, 485, -0.3, 0.15, M.ROAD[2], 760, C.path, Enum.Material.Ground)
	K.box(ways, "Carga", 831, 884, -0.3, 0.16, 592, M.ROAD[2], C.path, Enum.Material.Ground)
	local function plank(x, z, turn, text, color, y, wide)
		local at = CF.new(x, 0, z) * CF.Angles(0, math.rad(turn), 0)
		for _, k in { -1, 1 } do K.part(ways, "PosteLetrero", V3(0.4, y + 1.6, 0.4), at * CF.new(k * (wide / 2 - 0.8), y / 2 + 0.8, 0.25), C.wood2, Wood, NOCOL) end
		local p = K.part(ways, "LetreroTabla", V3(wide, 2.8, 0.25), at * CF.new(0, y, 0) * CF.Angles(0, 0, math.rad(2)), C.wood, Wood, NOCOL)
		K.sign(p, "Front", text, color, { far = 150, font = Font.PermanentMarker, lit = true, bright = 1 })
	end
	plank(210.6, 712, 90, "PARTIDERO →", C.white, 5.4, 11) -- looks west: whoever crosses the track sees it
	plank(489, 735.4, 0, "LA BRECHA · SALGA SIN LUCES", C.white, 5.2, 15)
	plank(478, 774.6, 180, "AQUÍ NO HAY NADA.\nREGRÉSESE.", rgb(255, 230, 190), 4.6, 12)
	-- who can't stop reads this
	K.box(ways, "Barda", 58.4, 59.2, 0, 11.4, z1 + 2, z2 - 2, rgb(248, 246, 236), Enum.Material.Concrete)
	local wall = K.box(ways, "BardaLetrero", 59.1, 59.3, 4.4, 10.8, z1 + 4, z2 - 4, rgb(248, 246, 236), Enum.Material.Concrete, NOCOL)
	K.sign(wall, "Right", "¡YA FRÉNALE, COMPA!", rgb(196, 26, 30), { font = Font.LuckiestGuy, far = 420, lit = true, bright = 1, high = 0.05 })
	K.box(ways, "BardaPie", 58.3, 59.3, 0, 1.0, z1 + 1.9, z2 - 1.9, rgb(120, 40, 34), Enum.Material.Concrete, NOCOL)

	-------------------------------------------------------------- between arch and stands: food, tables, light bulbs
	local plaza = K.model(B.place, "Plaza")
	for i = 0, 8 do
		local x = 214 + i * 19
		K.round(plaza, "PosteFoco", x, 0, i % 2 == 0 and 590.4 or 617.6, 12.4, 0.4, C.wood, Wood, NOCOL)
		if i < 8 then
			local za, zb = i % 2 == 0 and 590.4 or 617.6, i % 2 == 0 and 617.6 or 590.4
			B.bulbs(plaza, V3(x, 12.2, za), V3(x + 19, 12.2, zb), 1.6, 6)
		end
	end
	for _, z in { 597, 608, 619 } do
		for _, x in { M.CROSS[1] - 2, M.CROSS[2] + 2 } do K.round(plaza, "PostePapel", x, 0, z, 14.2, 0.4, C.wood, Wood, NOCOL) end
		B.papers(plaza, V3(M.CROSS[1] - 2, 14, z), V3(M.CROSS[2] + 2, 14, z), 1.3, 11)
	end
	local function stall(x, z, wide, name, color, letters, roof) -- a market stall that looks north, towards the walk
		K.box(plaza, "Mostrador", x - wide / 2, x + wide / 2, 0, 3.4, z - 0.6, z + 0.6, color, Wood) K.box(plaza, "MostradorTapa", x - wide / 2 - 0.2, x + wide / 2 + 0.2, 3.4, 3.65, z - 0.9, z + 0.8, C.steel, Metal)
		for _, dx in { -wide / 2 + 0.2, wide / 2 - 0.2 } do for _, dz in { -0.6, 6 } do K.box(plaza, "Poste", x + dx - 0.2, x + dx + 0.2, 0, 9.2, z + dz - 0.2, z + dz + 0.2, C.steel, Metal) end end
		for i = 0, 5 do local w = wide / 6 K.part(plaza, "Toldo", V3(w, 0.2, 9), CF.new(x - wide / 2 + w * (i + 0.5), 9.5, z + 2.4) * CF.Angles(math.rad(-7), 0, 0), i % 2 == 0 and roof or C.white, Fabric, NOCOL) end
		local s = K.box(plaza, "Letrero", x - wide / 2, x + wide / 2, 7.2, 9.0, z - 1.5, z - 1.25, color) K.sign(s, "Front", name, letters, { far = 170, font = Font.LuckiestGuy })
	end
	stall(236, 606.5, 13, "🌮 TACOS DE ASADA", rgb(200, 34, 34), rgb(255, 236, 180), rgb(200, 34, 34))
	K.box(plaza, "Asador", 231.5, 236.5, 3.65, 4.1, 607, 609, C.black, Metal) K.box(plaza, "Brasas", 231.8, 236.2, 4.05, 4.2, 607.2, 608.8, rgb(255, 104, 30), Enum.Material.Neon)
	B.person(plaza, "Parado1", B.at(238.6, 609.4, 0), C.white) B.person(plaza, "Ella3", B.at(233.6, 610.6, 10), C.white)
	stall(262, 606.5, 13, "🥤 AGUAS FRESCAS", rgb(24, 110, 160), C.white, rgb(30, 130, 180))
	for i, c in { rgb(170, 24, 50), rgb(240, 236, 220), rgb(236, 150, 40), rgb(120, 180, 70) } do K.round(plaza, "Vitrolero", 257.6 + (i - 1) * 2.4, 3.65, 606.5, 2.0, 1.6, c, Enum.Material.Glass, { Transparency = 0.15, CanCollide = false }) end
	B.person(plaza, "Ella3", B.at(262, 609.6, 0), rgb(232, 110, 150))
	B.thing(plaza, "Carrito", B.at(330, 602, 20), nil, { 3.8, 3.6, 2.6 }) B.person(plaza, "Caballerango", B.at(331.2, 605.4, 20), rgb(58, 128, 80))
	B.table(plaza, 284, 603, { "Sentado1", "Ella4", nil, "Sentado2" }, rgb(200, 34, 38)) B.table(plaza, 300, 607, { nil, "Abuelo", "Ella4", nil }, C.white) B.table(plaza, 314, 602, { "Ella4", nil, nil, "Sentado1" }, rgb(30, 90, 170))
	for _, q in { { "Parado2", 234, 602.6, 180 }, { "Ella2", 238.4, 602.8, 190 }, { "Morro", 240.8, 603, 170 }, { "Cruzado2", 259.4, 602.6, 186 }, { "Ella1", 264.6, 602.4, 175 }, { "Graba", 212.6, 612.4, 110 }, { "Parado1", 222, 598, 60 } } do B.person(plaza, q[1], B.at(q[2], q[3], q[4])) end
	B.fire(plaza, 346, 598) B.person(plaza, "Cruzado", B.at(343.4, 599.6, -60)) B.person(plaza, "Parado2", B.at(348.6, 599.4, 60))
	-- the photo of the winner
	B.person(plaza, "Graba", B.at(143, 628.6, 0), C.black) B.person(plaza, "Ella1", B.at(121, 611, -80), nil, 0.9) B.person(plaza, "Grito1", B.at(122, 618, -100), nil, 0.9)

	-------------------------------------------------------------- the judges
	local crew = K.model(B.place, "Equipo_Carril")
	B.person(crew, "Juez", B.at(M.FINISH + 2.6, 631.6, 180, 16.8), rgb(240, 240, 236)) B.person(crew, "Parado2", B.at(M.FINISH - 4, 630.8, 180, 16.8), rgb(30, 90, 60))
	-- the starter on his box next to the gate
	K.box(crew, "TarimaPiso", 805, 810, 4.6, 5.0, 633.6, 638.0, C.wood, Wood)
	for _, x in { 805.4, 809.6 } do for _, z in { 634, 637.6 } do K.box(crew, "TarimaPata", x - 0.25, x + 0.25, 0, 4.6, z - 0.25, z + 0.25, C.wood2, Wood) end end
	for i = 0, 3 do K.box(crew, "TarimaEscalon", 810 + i * 1.2, 811.2 + i * 1.2, 3.4 - i * 1.1, 3.8 - i * 1.1, 634.4, 637.2, C.wood, Wood) end
	local judge = K.box(crew, "Letrero", 804.8, 810.2, 5.4, 6.6, 638.0, 638.2, C.green) K.sign(judge, "Back", "JUEZ DE SALIDA", C.white, { far = 160 })
	B.person(crew, "Juez", B.at(807.4, 636, 180, 5.0), rgb(240, 240, 236))
	B.thing(crew, "Tractor", B.at(796, 611, 70), nil, { 6.6, 6.6, 13, 0, 3.4, -0.6 })
	B.thing(crew, "Pipa", B.at(877.4, 722, 0), nil, { 7.6, 8, 21, 0, 4.4, 0 })
	B.thing(crew, "Ambulancia", B.at(100, 620, -105), nil, { 7.2, 8, 18, 0, 4.2, 0 })
	B.person(crew, "Doctora", B.at(108.6, 625.6, -120), rgb(240, 244, 246))
	-- trailers of the horses, ramps down
	for i, q in { { 843, rgb(236, 236, 232) }, { 857, rgb(150, 26, 30) }, { 871, rgb(200, 204, 210) } } do B.thing(crew, "Remolque", B.at(q[1], 602, 0), { Pintura = q[2] }, { 7, 8.8, 12.6, 0, 4.6, -0.2 }) end
	B.horse(crew, "Caballo1", B.at(850, 611, 170), B.coats[5]) B.person(crew, "Caballerango", B.at(853, 613, 120)) B.horse(crew, "Caballo2", B.at(864, 612, 200), B.coats[1]) B.person(crew, "Cruzado2", B.at(861, 608, 160))
	local go = K.box(crew, "Letrero", 836, 856, 9.6, 13, 588.6, 589.0, C.green) K.sign(go, "Back", "ENTRE POR ATRÁS DEL PARTIDERO", C.white, { far = 260 })
	for _, x in { 836.4, 855.6 } do K.round(crew, "PosteLetrero", x, 0, 588.4, 13, 0.5, C.steel, Metal) end

	-------------------------------------------------------------- parked behind the painted walls: rigs that came from far away
	local park = K.model(B.place, "Estacionamiento")
	for _, x in { 396, 500, 604, 708 } do
		local at = B.at(x, 599, 90)
		B.truck(park, "Mamalona", at) B.thing(park, "Remolque", at * CF.new(0, 0, 19.8), { Pintura = B.pick({ C.white, rgb(150, 26, 30), rgb(26, 60, 120), rgb(200, 204, 210) }) }, { 7, 8.8, 12.6, 0, 4.6, -0.2 })
	end
	for i, x in { 446, 458, 470, 552, 564, 656, 668, 760, 772 } do B.truck(park, i % 3 == 1 and "Mamalona" or "Troca", B.at(x, 600.6, 3 * (B.chance() - 0.5))) end
	B.horse(park, "Caballo2", B.at(436, 609, -80), B.coats[4]) B.person(park, "Caballerango", B.at(436, 613, 20)) B.horse(park, "Caballo1", B.at(542, 610, 100), B.coats[3]) B.person(park, "Parado1", B.at(541, 614, 0))
	B.fire(park, 482, 606) for _, q in { { "Abuelo", 479, 607, -80 }, { "Sentado2", 485, 607.4, 80 } } do B.thing(park, "Silla", B.at(q[2], q[3], q[4])) B.sits(park, q[1], q[2], q[3], q[4]) end
end
