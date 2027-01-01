--!native
-- Edit 019: the pits. Every rival of the house has a place of its own, with the car one races against, the people who work on it and what
-- they need for it. The cars carry the tag ArranconesCoche: while one of them runs on the strip, the phones hide it here
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.M, roblox.Color3.fromRGB
	local Metal, Wood, Fabric, Neon, Font = Enum.Material.Metal, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Material.Neon, Enum.Font
	local NOCOL = B.NOCOL
	local pits = K.model(B.place, "Pits")

	-- one place: x = its middle; the front (z 543.6) looks north, to the path. tent = its color
	local FRONT, BACK = 543.6, 566.4
	local ground = { [true] = 0, [false] = 0.2 }
	local function place(n, x, tent, o)
		o = o or {}
		local r = M.RIVALS[n]
		local y = ground[x < 432]
		local m = K.model(pits, "Pit_" .. n)
		local z = o.z or 554.2
		K.box(m, "Tapete", x - 6.6, x + 6.6, y - 0.1, y + 0.08, z - 9.8, z + 9.4, o.floor or C.mat, nil, NOCOL)
		B.tent(m, x, z + 1.4, 14.2, 13.4, 8.2, tent, y, o.border or C.white)
		-- who it is: over the front edge of the tent
		local sign = K.box(m, "LetreroPit", x - 6.2, x + 6.2, y + 7.2, y + 10.2, z - 5.75, z - 5.5, o.back or C.black)
		K.board(sign, "Front", o.back or C.black, {
			{ "Nombre", r.star and "⭐ LA ESTRELLA" or B.up(r.name), o.letters or C.white, 0.03, 0.05, 0.94, 0.58 },
			{ "Piloto", (r.star and "VIENE DEL OTRO LADO" or B.up(r.rider)) .. string.format(" · %.1f s", r.time), o.small or rgb(255, 214, 80), 0.03, 0.66, 0.94, 0.28 },
		}, { font = Font.Bangers, far = 210, bright = 1.3 })
		if r.star then K.tag(sign, "ArranconesPizarra", { Que = "estrella" }) end
		local car = B.car(m, r.car, B.at(x + (o.dx or 0), z + (o.dz or 0), o.turn or 0, y + 0.08), B.rgb(r.paint or M.STARS.McAllen.paint), { jack = o.jack })
		K.tag(car, "ArranconesCoche", { Id = r.id })
		return m, y, z
	end
	local function jacks(m, x, z, y) for _, dx in { -1.7, 1.7 } do B.thing(m, "Burro", B.at(x + dx, z, 0, y)) end end
	local function crate(m, x, z, y, color, what) -- a box with vegetables or bottles of water on top
		K.box(m, "Caja", x - 0.9, x + 0.9, y, y + 1.1, z - 0.7, z + 0.7, color, Wood, { CanCollide = true })
		for i = 0, 5 do K.ball(m, "Verdura", x - 0.55 + (i % 3) * 0.55, y + 1.2, z - 0.3 + (i // 3) * 0.6, 0.56, what, nil, NOCOL) end
	end

	-------------------------------------------------------------- 1 La Pulga: came from the market, and her shopping is still on the ground
	local m, y, z = place(1, 337.8, rgb(40, 176, 190), { letters = rgb(120, 236, 244) })
	crate(m, 332.6, 549.8, y, C.wood, rgb(214, 46, 34)) crate(m, 332.4, 551.8, y, C.wood2, rgb(90, 160, 50)) crate(m, 332.8, 553.8, y, C.wood, rgb(250, 180, 40))
	B.sits(m, "Abuelo", 343.2, 549.4, 20, rgb(214, 208, 190), C.red) B.thing(m, "Hielera", B.at(343.4, 552.6, 90))
	B.person(m, "Ella1", B.at(333.6, 546.6, -20), rgb(232, 110, 150), 0.4)

	-------------------------------------------------------------- 2 La Cafetera: always hot, so the front stands on supports and there is water
	m, y, z = place(2, 353.4, C.yellow, { letters = rgb(255, 222, 130), jack = 0.85 })
	jacks(m, 353.4, 547.9, y)
	B.person(m, "Mecanico2", B.at(349.0, 548.6, -70, y), rgb(60, 90, 140)) B.sits(m, "Sentado1", 358.8, 548.4, 30, rgb(230, 220, 190), C.white)
	B.thing(m, "Bidon", B.at(348.0, 552.4, 10, y), { Bidon = C.blue }) B.thing(m, "Bidon", B.at(347.9, 554.2, -14, y), { Bidon = C.blue }) B.thing(m, "Gato", B.at(355.8, 545.6, 170, y))
	local km = K.box(m, "Letrero", 357.2, 360.4, 0, 3.4, 556.6, 556.8, C.wood2, Wood) K.sign(km, "Front", "1,000,000 KM", rgb(255, 236, 190), { far = 60, font = Font.Fondamento, high = 0.2 })

	-------------------------------------------------------------- 3 El Bala: a loud stereo, a big wing and friends with phones
	m, y, z = place(3, 369, C.blue, { letters = rgb(110, 190, 255) })
	B.thing(m, "Bocina", B.at(363.6, 558.6, -30, y), nil) B.thing(m, "Llantas", B.at(374.4, 558.2, 30, y)) B.thing(m, "Herramienta", B.at(364.0, 551.0, -90, y))
	B.person(m, "Foto", B.at(367.4, 544.2, 190, y), rgb(250, 90, 60)) B.person(m, "Selfie", B.at(374.0, 547.4, 30, y), rgb(40, 180, 190), 0.3) B.person(m, "L_Graba", B.at(372.2, 544.0, 160, y), C.black)
	K.box(m, "LuzLinea", 362.4, 375.6, y + 0.08, y + 0.2, 544.3, 544.5, rgb(60, 160, 255), Neon, NOCOL)

	-------------------------------------------------------------- 4 La Consentida: everything in its place, and the one who built it holds the wrench
	m, y, z = place(4, 384.6, C.pink, { letters = rgb(255, 130, 196) })
	B.thing(m, "Herramienta", B.at(379.2, 556.6, -90, y)) B.thing(m, "Herramienta", B.at(379.2, 560.4, -90, y)) B.person(m, "Mecanica", B.at(390.0, 550.2, 60, y), rgb(40, 40, 46))
	B.thing(m, "Llantas", B.at(390.2, 560.6, 12, y)) B.person(m, "Mecanico1", B.at(380.6, 548.6, -96, y), rgb(150, 30, 90)) B.thing(m, "Extintor", B.at(390.4, 555.6, 0, y))

	-------------------------------------------------------------- 5 El Caprichito: no tools, but a carpet, ropes and a sofa
	m, y, z = place(5, 400.2, C.white, { letters = rgb(244, 220, 150), floor = rgb(150, 20, 34), border = C.gold })
	for _, q in { { 394.2, 544.6 }, { 397.4, 544.6 }, { 403.0, 544.6 }, { 406.2, 544.6 } } do K.round(m, "PosteVIP", q[1], y, q[2], 2.9, 0.26, C.gold, Metal, NOCOL) K.ball(m, "PosteVIP", q[1], y + 3.0, q[2], 0.42, C.gold, Metal, NOCOL) end
	for _, q in { { 394.2, 397.4 }, { 403.0, 406.2 } } do K.box(m, "CuerdaVIP", q[1], q[2], y + 2.35, y + 2.6, 544.5, 544.7, rgb(150, 20, 34), Fabric, NOCOL) end
	K.box(m, "Sofa", 404.8, 406.8, y, y + 1.5, 550.6, 556.6, rgb(30, 30, 34), nil, { CanCollide = true }) K.box(m, "Sofa", 406.2, 406.9, y + 1.5, y + 3.2, 550.6, 556.6, rgb(30, 30, 34), nil)
	B.person(m, "Sentado2", B.at(405.7, 553.4, 90, y - 0.5), rgb(236, 236, 232)) B.thing(m, "Hielera", B.at(405.6, 559.0, 90, y)) B.person(m, "Cruzado2", B.at(394.8, 547.4, 160, y), C.black)

	-------------------------------------------------------------- 6 El Alacrán: a whole workshop, with an engine hanging on the hoist
	m, y, z = place(6, 421.4, C.orange, { letters = rgb(255, 160, 60), dz = -0.4 })
	B.thing(m, "GruaMotor", B.at(414.4, 562.6, 90, y)) B.thing(m, "Motor", B.at(414.3, 556.4, 30, y)) B.thing(m, "Herramienta", B.at(427.2, 551.0, 90, y)) B.thing(m, "Herramienta", B.at(427.2, 554.8, 90, y))
	B.person(m, "Mecanico1", B.at(417.0, 548.9, -84, y), rgb(200, 90, 20)) B.person(m, "Mecanico2", B.at(426.0, 559.2, 84, y), rgb(200, 90, 20)) B.thing(m, "Llantas", B.at(428.2, 562.8, 40, y)) B.thing(m, "Gato", B.at(425.2, 546.4, -150, y))
	local shop = B.board(m, 421.4, 566.8, 0, 2.2, 7.0, 12.6, rgb(24, 24, 28), "TALLER EL TUERCAS", rgb(255, 150, 40), { far = 190, font = Font.Bangers, over = 0.2 })
	shop.Name = "LetreroTaller"

	-------------------------------------------------------------- 7 the star: a tent twice as long, a crew of its own, and the box it travelled in
	m = K.model(pits, "Pit_7")
	local sx, sz = 445.4, 557.6
	y = 0.2
	K.box(m, "Tapete", sx - 8.4, sx + 8.4, y - 0.1, y + 0.08, 541.6, 576.0, rgb(24, 26, 34), nil, NOCOL)
	B.tent(m, sx, 559.6, 16.6, 27.4, 9.4, rgb(22, 24, 34), y, C.gold)
	local star = K.box(m, "LetreroPit", sx - 7.6, sx + 7.6, y + 8.3, y + 12.3, 545.2, 545.5, C.black)
	K.board(star, "Front", C.black, { { "Nombre", "⭐ LA ESTRELLA", rgb(255, 214, 80), 0.03, 0.04, 0.94, 0.6 }, { "Piloto", string.format("VIENE DEL OTRO LADO · %.1f s", M.RIVALS[7].time), C.white, 0.03, 0.66, 0.94, 0.28 } }, { font = Font.Bangers, far = 260, bright = 1.35 })
	K.tag(star, "ArranconesPizarra", { Que = "estrella" })
	local dragster = B.car(m, "Dragster", B.at(sx, sz, 0, y + 0.08), B.rgb(M.STARS.McAllen.paint))
	K.tag(dragster, "ArranconesCoche", { Id = "estrella" })
	for _, q in { { -7.4, 542.2 }, { -3.0, 542.2 }, { 3.0, 542.2 }, { 7.4, 542.2 } } do K.round(m, "PosteVIP", sx + q[1], y, q[2], 2.9, 0.26, C.gold, Metal, NOCOL) end
	for _, q in { { -7.4, -3.0 }, { 3.0, 7.4 } } do K.box(m, "CuerdaVIP", sx + q[1], sx + q[2], y + 2.35, y + 2.6, 542.1, 542.3, rgb(150, 20, 34), Fabric, NOCOL) end
	B.person(m, "Mecanico1", B.at(sx - 4.6, 561.4, -88, y), rgb(40, 44, 60)) B.person(m, "Mecanica", B.at(sx + 5.4, 566.6, 70, y), rgb(40, 44, 60)) B.sits(m, "Laptop", sx + 5.8, 556.6, 90, rgb(40, 44, 60), C.black, y)
	B.thing(m, "Herramienta", B.at(sx - 7.2, 566.6, -90, y)) B.thing(m, "Herramienta", B.at(sx - 7.2, 570.2, -90, y)) B.thing(m, "Llantas", B.at(sx + 6.6, 571.6, 0, y)) B.thing(m, "Generador", B.at(sx - 6.6, 574.2, 0, y))
	local box = B.thing(m, "Contenedor", CF.new(sx - 3.6, 0, 581.0) * CF.Angles(0, math.pi / 2, 0), { Lamina = rgb(28, 32, 48), Marco = C.gold }, { 8.2, 8.4, 20 })
	for _, p in box:GetChildren() do if p.Name ~= "Cuerpo" then p.Material = Metal end end
	local art = K.box(m, "LonaEstrella", sx - 13.0, sx + 5.8, 1.3, 7.3, 576.6, 576.84, C.black)
	K.sign(art, "Front", "⭐ RUMBO AL RÉCORD ⭐", rgb(255, 214, 80), { far = 260, font = Font.Bangers, high = 0.14 })

	-------------------------------------------------------------- around: a fence of sheet metal to the street side, the big sign, lamps, a fire, somebody who sells
	local yard = K.model(pits, "Patio")
	for i = 0, 10 do K.box(yard, "Lamina", 326.6, 327.0, 0, 7.6, 543.4 + i * 3.9, 547.2 + i * 3.9, i % 3 == 0 and rgb(140, 92, 70) or C.sheet, Enum.Material.CorrodedMetal, { CanCollide = true }) end
	for i = 0, 4 do K.box(yard, "PosteLamina", 327.0, 327.4, 0, 8.0, 543.4 + i * 9.7, 543.8 + i * 9.7, C.dark, Metal) end
	local big = B.board(yard, 376.8, 541.9, 0, 11.6, 16.0, 32.2, C.black, "🔧 PITS · LOS RETADORES", rgb(255, 214, 80), { far = 340, font = Font.Bangers, high = 0.05, over = 0.3 })
	big.Name = "LetreroPits"
	local between = { 330.2, 361.2, 392.4, 411.2, 431.6 } -- posts only where one pit ends and the next begins
	for i, x in between do
		local y = i == 1 and 7.6 or 11 -- (the first one no higher than the fence: it can't be seen from the street)
		K.round(yard, "PosteFoco", x, 0, 542.6, y + 0.2, 0.34, C.steel, Metal, NOCOL)
		local b = between[i + 1]
		if b then B.bulbs(yard, V3(x, y, 542.6), V3(b, 11.0, 542.6), 0.03 * (b - x), math.floor((b - x) / 3.3), { rgb(255, 210, 90), rgb(255, 90, 80), rgb(90, 200, 255), rgb(120, 255, 130) }) end
	end
	-- light under the tents, at night
	for _, q in { { 345.6, 552, 30 }, { 376.8, 552, 30 }, { 400.2, 552, 26 }, { 421.4, 552, 26 }, { sx, 556, 34 } } do
		local lamp = K.part(yard, "FocoPit", V3(0.4, 0.3, 1.6), CF.new(q[1], 8.0, q[2]), rgb(255, 246, 224), nil, { CanCollide = false, CastShadow = false, Transparency = 0.2 })
		K.light(lamp, 1.5, q[3], rgb(255, 238, 206), false)
	end
	B.fire(yard, 377.0, 572.6) B.sits(yard, "Ella4", 373.6, 571.4, -70, nil, C.white) B.sits(yard, "Sentado2", 380.2, 570.8, 64, nil, C.white) B.person(yard, "Parado1", B.at(378.6, 576.4, 10)) B.person(yard, "Recargado", B.at(374.4, 575.6, -24))
	B.truck(yard, "Troca", B.at(351.6, 577.0, 90), rgb(150, 154, 162)) B.thing(yard, "Plataforma", B.at(400.6, 577.4, 90)) B.truck(yard, "Mamalona", B.at(424.2, 577.4, 90), rgb(26, 26, 30))
	local law = B.board(yard, 337.4, 569.2, 0, 2.6, 6.2, 11.4, C.wood2, "SI LLEGA LA PATRULLA, ES CARNE ASADA", rgb(255, 244, 214), { far = 120, font = Font.LuckiestGuy, wood = true, post = C.wood, over = 0.1 })
	law.Name = "LetreroPatrulla"
	B.thing(yard, "Asador", B.at(341.4, 572.4, 180)) B.person(yard, "Mecanica", B.at(341.4, 575.2, 0), C.red)
	B.person(yard, "L_Morro", B.at(364.0, 540.6, 176, 0.3)) B.person(yard, "Parado2", B.at(390.6, 540.8, 168, 0.3)) B.person(yard, "Ella2", B.at(408.8, 540.2, 200, 0.3)) B.person(yard, "L_Apunta", B.at(434.4, 538.6, 196, 0.4)) B.person(yard, "L_Graba", B.at(456.0, 538.4, 160, 0.4))
end
