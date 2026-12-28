--[[
  Where one eats and drinks on stream (src/server/Comida), nothing with alcohol:
    Texas:   Michelabs, in the building of Cantina El Tequilazo (Zona Rosa, open to the west, with a patio).
    Sinaloa: Clamatos & Wings, in the building of Mariscos La Palma.
  Tag "Comida" (attribute Menu) = where one orders. "ArcadeCabinet" (attribute Juego) = a little game, as in the arcade.
]]
return function(K, roblox)
	local V3, CF, rgb, M = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum.Material
	local RED, WHITE, CREAM, LIME, DARK, GOLD, TOMATO, CHILE = rgb(196, 26, 30), rgb(252, 250, 244), rgb(250, 238, 216), rgb(130, 205, 50), rgb(26, 24, 26), rgb(255, 206, 96), rgb(206, 48, 30), rgb(120, 22, 14)
	local OFF = { CanCollide = false }
	local JUICE = { TOMATO, rgb(255, 176, 40), rgb(160, 30, 70), TOMATO, rgb(122, 72, 34), rgb(150, 210, 70) } -- tomato, mango, jamaica, tomato, tamarindo, limon

	local function cup(m, x, y, z, k, i) -- a tall cup with a chile rim, a slice of lime and a straw
		K.round(m, "Vaso", x, y, z, 1.1 * k, 0.62 * k, JUICE[i % #JUICE + 1], nil, OFF)
		K.round(m, "VasoOrilla", x, y + 1.05 * k, z, 0.14 * k, 0.7 * k, CHILE, M.Sand, OFF)
		local lime = K.part(m, "Limon", V3(0.1, 0.46, 0.46) * k, CF.new(x + 0.24 * k, y + 1.3 * k, z) * CF.Angles(0, i, 0), LIME, nil, OFF)
		lime.Shape = roblox.Enum.PartType.Cylinder
		K.part(m, "Popote", V3(0.08, 1, 0.08) * k, CF.new(x - 0.1 * k, y + 1.5 * k, z) * CF.Angles(0, 0, 0.2), i % 2 == 0 and WHITE or RED, nil, OFF)
	end
	local function wings(m, x, y, z, k) -- a plate of wings
		K.round(m, "Plato", x, y, z, 0.08 * k, 1.7 * k, WHITE, nil, OFF)
		for i = 0, 5 do
			local a = i * 1.05
			local r = i == 5 and 0 or 0.42
			local w = K.part(m, "Alita", V3(0.62, 0.3, 0.3) * k, CF.new(x + math.cos(a) * r * k, y + (i == 5 and 0.44 or 0.22) * k, z + math.sin(a) * r * k) * CF.Angles(0, -a * 1.7, 0.2), i % 2 == 0 and rgb(176, 78, 26) or rgb(196, 58, 24), nil, OFF)
			w.Shape = roblox.Enum.PartType.Cylinder
		end
		K.round(m, "Salsa", x + 0.62 * k, y + 0.08 * k, z - 0.4 * k, 0.16 * k, 0.4 * k, WHITE, nil, OFF)
	end
	local function till(m, x, y, z, angle, menu, wide) -- where one orders: a screen on the counter, seen from both sides
		local at = CF.new(x, y, z) * CF.Angles(0, math.rad(angle), 0)
		local p = K.part(m, "Caja", V3(wide or 1.5, 1, 0.14), at * CF.new(0, 0.62, 0) * CF.Angles(math.rad(-12), 0, 0), DARK, nil, OFF)
		K.sign(p, "Front", "PIDE AQUÍ", WHITE, { dots = 50, far = 50 })
		return K.tag(p, "Comida", { Menu = menu })
	end
	local function stool(m, x, z, color)
		K.round(m, "Banco", x, 2.4, z, 0.35, 1.5, color, M.Fabric, OFF)
		K.round(m, "BancoPata", x, 0.9, z, 1.6, 0.3, rgb(150, 152, 158), M.Metal, OFF)
	end
	local function giantCup(m, x, y, z, k) -- on the roof, seen from far away
		cup(m, x, y, z, k, 0)
		K.round(m, "VasoHielo", x, y + 0.98 * k, z, 0.1 * k, 0.6 * k, rgb(232, 96, 66), nil, OFF)
		local c = K.part(m, "Apio", V3(0.13, 1.1, 0.1) * k, CF.new(x - 0.12 * k, y + 1.45 * k, z + 0.14 * k) * CF.Angles(0.1, 0, 0.16), rgb(120, 190, 70), nil, OFF)
		c.CastShadow = true
	end

	-- 1. Texas: Michelabs ------------------------------------------------------------------------------------------------------
	do
		local m = K.find("McAllen_v4/14_ZonaRosa/CantinaTequilazo")
		local room = m:FindFirstChild("Interior")
		assert(K.goneAll(room, { "Botella" }) > 10, "the bottles")
		assert(K.goneAll(m, { "Barril", "Letrero" }) == 5, "the barrels")
		K.rename(m, "Michelabs")
		K.business(m, "MICHELABS", "restaurant", "McAllen")
		K.near(m)
		for _, p in room:GetChildren() do
			if p.Name == "AcabadoInterior" then K.paint(p, CREAM)
			elseif p.Name == "Piso" then K.paint(p, rgb(120, 82, 56))
			elseif p.Name == "Barra" then K.paint(p, RED, M.CeramicTiles) K.tag(p, "BusinessCounter", { BusinessName = "MICHELABS" })
			elseif p.Name == "Repisa" then K.paint(p, WHITE)
			elseif p.Name == "Banco" then K.paint(p, rgb(30, 30, 34)) end
		end
		local f = K.model(m, "Michelabs")
		local board = K.box(f, "Letrero", -395.1, -394.5, 11, 15.4, -357, -325, RED)
		K.sign(board, "Left", "MICHELABS", WHITE, { dots = 24, far = 900, high = 0.14 })
		for _, y in { { 10.86, 11 }, { 15.4, 15.54 } } do K.box(f, "LetreroLuz", -395.2, -394.8, y[1], y[2], -357, -325, WHITE, M.Neon) end
		giantCup(f, -389.6, 16.6, -350.6, 7.6)
		-- behind the bar: cups and jars instead of bottles, and what there is to eat
		for r, y in { 3.85, 6.35 } do
			for i = 0, 9 do
				local z = -356.4 + i * 3.4
				cup(f, -369.8, y, z, 1, i + r)
				for k = 1, 2 do K.round(f, "Frasco", -369.8, y, z + k * 1.05, 0.8, 0.6, ({ CHILE, rgb(222, 160, 60), LIME, rgb(236, 226, 206) })[(i * 2 + k + r) % 4 + 1], nil, OFF) end
			end
		end
		local menu = K.box(f, "Menu", -369.3, -369.1, 9.3, 12.8, -354, -328, DARK, nil, OFF)
		K.board(menu, "Left", DARK, {
			{ "Titulo", "MICHELABS", RED, 0.02, 0.05, 0.3, 0.9 },
			{ "Bebidas", "🍅 CLAMATO PREPARADO\n🥭 MANGONADA\n🌺 AGUA DE JAMAICA", WHITE, 0.35, 0.08, 0.31, 0.84, true },
			{ "Comida", "🍗 ALITAS\n🧀 NACHOS\n🍟 PAPAS CON CHILITO", WHITE, 0.69, 0.08, 0.29, 0.84, true },
		}, { dots = 40, far = 110 })
		for _, z in { -353, -341, -329 } do till(f, -374.6, 4.35, z, 90, "michelabs") end
		for i, z in { -347, -335 } do K.person(f, "Mesero", -371.6, 0.65, z, 90, { shirt = rgb(24, 24, 28), pants = rgb(40, 42, 50), cap = RED, apron = RED, hair = nil, skin = i == 1 and rgb(196, 150, 110) or rgb(232, 190, 150) }) end
		for _, z in { -349.6, -337.6, -332.4 } do wings(f, -374.4, 4.36, z, 0.8) end
		for i, z in { -350.8, -344.2, -338.8 } do cup(f, -374.8, 4.36, z, 0.8, i) end
		-- prepare one yourself (little game)
		local lab = K.box(f, "MesaLab", -390.6, -386.6, 0.65, 3.5, -342.6, -339.4, RED, M.CeramicTiles)
		K.box(f, "MesaLabCubierta", -390.8, -386.4, 3.5, 3.75, -342.8, -339.2, WHITE, M.Marble)
		K.tag(lab, "ArcadeCabinet", { Juego = "preparado" })
		for i = 0, 4 do K.round(f, "Ingrediente", -390 + i * 0.72, 3.75, -341.8, 0.5, 0.56, ({ TOMATO, LIME, CHILE, rgb(255, 176, 40), rgb(210, 236, 255) })[i + 1], nil, OFF) end
		cup(f, -388.6, 3.75, -340.3, 1.2, 0)
		local call = K.box(f, "LetreroJuego", -388.7, -388.5, 7.4, 8.8, -343.4, -338.6, DARK, nil, OFF)
		for _, s in { "Left", "Right" } do K.sign(call, s, "PREPÁRALO TÚ", GOLD, { dots = 40, far = 80 }) end
		for s = -1, 1, 2 do K.box(f, "Cadena", -388.63, -388.57, 8.8, 13, -341 + s * 2 - 0.03, -341 + s * 2 + 0.03, DARK, M.Metal, OFF) end
		-- the patio: high tables instead of the barrels
		for i, z in { -325, -335, -347, -357 } do
			K.round(f, "MesaAlta", -398, 4, z, 0.25, 2.8, i % 2 == 0 and RED or WHITE, nil, { CanCollide = true })
			K.round(f, "MesaAltaPata", -398, 0.9, z, 3.1, 0.5, DARK, M.Metal, { CanCollide = true })
			stool(f, -398, z - 2.2, DARK) stool(f, -398, z + 2.2, DARK)
			cup(f, -398.4, 4.25, z - 0.5, 0.8, i)
			if i % 2 == 0 then wings(f, -397.6, 4.25, z + 0.4, 0.8) end
		end
		for i, z in { -355.85, -326.15 } do cup(f, -385.6, 3.7, z, 0.8, i + 2) wings(f, -384.4, 3.7, z + 0.3, 0.9) end
	end

	-- 2. Sinaloa: Clamatos & Wings ----------------------------------------------------------------------------------------------
	do
		local m = K.find("LosMochis_v4/1_Comercio/Tienda_MARISCOS LA PALMA")
		local room = m:FindFirstChild("Interior")
		assert(K.goneAll(m, { "Opening", "Cortina", "Stripe", "Ventana", "Varilla", "Letrero" }) == 9, "the front of La Palma")
		assert(K.goneAll(room, { "MarcoPuerta", "HojaPuerta", "Brazo", "Lamp", "Numero", "Letrero", "Caja", "Pantalla" }) == 9, "its door")
		K.rename(m, "Tienda_CLAMATOS & WINGS")
		K.business(m, "CLAMATOS & WINGS", "restaurant", "Los Mochis")
		K.near(m)
		local X1, X2, FRONT = 331.5, 358.5, -52
		local L, R, TOP = 337, 353, 9.4 -- open to the street, as a taqueria
		for _, p in room:GetChildren() do
			if (p.Name == "Pared" or p.Name == "AcabadoInterior") and p.CFrame.Z > -53.5 then K.hole(p, "X", L, R, TOP) end
		end
		for _, p in room:GetChildren() do
			if p.Name == "Pared" or p.Name == "Techo" then K.paint(p, CREAM)
			elseif p.Name == "AcabadoInterior" then K.paint(p, rgb(255, 246, 226))
			elseif p.Name == "Silla" or p.Name == "Respaldo" then K.paint(p, RED)
			elseif p.Name == "Mostrador" then K.paint(p, rgb(120, 190, 40), M.CeramicTiles) K.tag(p, "BusinessCounter", { BusinessName = "CLAMATOS & WINGS" }) end
		end
		K.paint(m:FindFirstChild("Body"), CREAM)
		K.paint(m:FindFirstChild("Parapet"), RED)
		K.paint(m:FindFirstChild("Toldo"), rgb(120, 190, 40))
		local f = K.model(m, "Frente")
		local board = K.box(f, "Letrero", X1 + 0.8, X2 - 0.8, 12, 16.6, FRONT, FRONT + 0.8, rgb(200, 34, 28))
		K.sign(board, "Back", "CLAMATOS & WINGS", WHITE, { dots = 24, far = 900, high = 0.16 })
		for _, y in { { 11.86, 12 }, { 16.6, 16.74 } } do K.box(f, "LetreroLuz", X1 + 0.8, X2 - 0.8, y[1], y[2], FRONT + 0.5, FRONT + 0.85, GOLD, M.Neon) end
		for _, s in { { X1, L }, { R, X2 } } do K.box(f, "Zocalo", s[1], s[2], 0.6, 3, FRONT - 0.1, FRONT + 0.25, RED, M.CeramicTiles) end
		for _, x in { L, R } do K.box(f, "Marco", x - 0.3, x + 0.3, 0.6, TOP, -53, FRONT + 0.2, RED) end
		K.box(f, "Marco", L - 0.3, R + 0.3, TOP - 0.3, TOP + 0.1, -53, FRONT + 0.2, RED)
		giantCup(f, 336.6, 19.4, -57.4, 6.4)
		-- a bucket of wings on the other corner of the roof
		K.round(f, "Cubeta", 353.4, 19.4, -57.4, 4.4, 4.6, RED, nil, OFF)
		K.round(f, "CubetaRaya", 353.4, 20.8, -57.4, 1.4, 4.7, WHITE, nil, OFF)
		for i = 0, 6 do
			local a = i * 0.9
			local r = i == 6 and 0 or 1.35
			local w = K.part(f, "Alita", V3(3, 1.3, 1.3), CF.new(353.4 + math.cos(a) * r, i == 6 and 25 or 24.1, -57.4 + math.sin(a) * r) * CF.Angles(0, -a, 0.7), i % 2 == 0 and rgb(176, 78, 26) or rgb(204, 62, 24), nil, OFF)
			w.Shape = roblox.Enum.PartType.Cylinder
		end
		-- lamps at the entrance, paper flags inside
		for _, x in { L - 2.6, R + 2.6 } do K.light(K.box(f, "Farol", x - 0.35, x + 0.35, 7.4, 8.6, FRONT, FRONT + 0.7, rgb(255, 224, 160), M.Neon), 1, 14, rgb(255, 212, 150), true) end
		for r = 0, 2 do
			local z = -57 - r * 5
			K.box(f, "Hilo", X1 + 1.2, X2 - 1.2, 12.28, 12.32, z - 0.02, z + 0.02, DARK, nil, OFF)
			for i = 0, 9 do
				K.box(f, "PapelPicado", X1 + 2.4 + i * 2.3, X1 + 4.1 + i * 2.3, 11, 12.28, z - 0.03, z + 0.03, ({ rgb(255, 60, 120), rgb(255, 200, 40), rgb(60, 180, 90), rgb(60, 140, 240), rgb(240, 120, 30) })[(i + r) % 5 + 1], M.Fabric, OFF)
			end
		end
		-- counter and kitchen (it was all there: the menu looks at the guests now)
		local menu = K.box(f, "Menu", 335.4, 354.6, 8.6, 12.2, -74.2, -74, DARK, nil, OFF)
		K.board(menu, "Back", DARK, {
			{ "Titulo", "CLAMATOS\n& WINGS", rgb(255, 90, 60), 0.02, 0.08, 0.3, 0.84 },
			{ "Bebidas", "🍅 CLAMATO PREPARADO\n🥤 CEBADA CON LECHE\n🍋 LIMONADA", WHITE, 0.34, 0.08, 0.33, 0.84, true },
			{ "Comida", "🍗 ALITAS\n🔥 ALITAS DEL DIABLO\n🦐 AGUACHILE", WHITE, 0.69, 0.08, 0.3, 0.84, true },
		}, { dots = 40, far = 110 })
		for _, x in { 336.4, 353.6 } do K.box(f, "Cadena", x - 0.03, x + 0.03, 12.2, 13, -74.13, -74.07, DARK, M.Metal, OFF) end
		for _, x in { 338, 345, 352 } do till(f, x, 4.35, -72.4, 180, "clamatos") end
		for i, x in { 341, 349.6 } do K.person(f, "Cocinero", x, 0.65, -75.7, 180, { shirt = WHITE, pants = rgb(40, 42, 50), cap = i == 1 and RED or rgb(120, 190, 40), apron = RED, skin = i == 1 and rgb(206, 160, 120) or rgb(176, 126, 90) }) end
		for _, x in { 340, 347.2, 354.4 } do wings(f, x, 4.36, -72.6, 0.9) end
		for i, x in { 335.6, 342.4, 349.6 } do cup(f, x, 4.36, -72.4, 0.85, i) end
		for i = 0, 3 do K.round(f, "Olla", 339 + i * 2.6, 4.25, -79.5, 0.9, 1.5, i % 2 == 0 and rgb(60, 62, 66) or rgb(190, 194, 198), M.Metal, OFF) end
		-- the hot wings challenge (little game)
		local t = K.box(f, "MesaReto", 354.3, 357.3, 0.65, 3.4, -61, -57, rgb(60, 20, 16), M.Wood)
		K.tag(t, "ArcadeCabinet", { Juego = "alitas" })
		K.box(f, "MesaRetoCubierta", 354.1, 357.4, 3.4, 3.62, -61.2, -56.8, rgb(230, 70, 30), nil, { CanCollide = false })
		wings(f, 355.6, 3.62, -59.6, 1) wings(f, 355.6, 3.62, -58, 1)
		local call = K.box(f, "LetreroJuego", 357.2, 357.4, 6.2, 9.4, -62.6, -55.4, rgb(40, 10, 8), nil, OFF)
		K.board(call, "Left", rgb(40, 10, 8), {
			{ "Titulo", "🔥 RETO 🔥", GOLD, 0.05, 0.08, 0.9, 0.42 },
			{ "Nombre", "ALITAS DEL DIABLO", rgb(255, 90, 50), 0.05, 0.52, 0.9, 0.4 },
		}, { dots = 40, far = 80 })
		for i, z in { -59.1, -64.9 } do cup(f, 350.1 + i * 0.4, 3.7, -62, 0.8, i) end
		wings(f, 351.3, 3.7, -62.5, 0.9) wings(f, 339.8, 3.7, -61.7, 0.9)
	end
end
