--[[
  Texas: the arcade, in the building of The Whiskey Room (Zona Rosa, open to the street in the east). 18 machines and two
  air hockey tables, all of them can be played (src/server/Arcade). Tags: "ArcadeCabinet" (attribute Juego = which game),
  "ArcadeRecords" (attribute Juego = whose best scores the board shows).
]]
return function(K, roblox)
	local V3, CF, rgb, M = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum.Material
	local CYAN, PINK, YELLOW, GREEN, VIOLET = rgb(60, 220, 255), rgb(255, 60, 170), rgb(255, 210, 50), rgb(110, 255, 120), rgb(160, 110, 255)
	local BLACK, WHITE = rgb(20, 18, 28), rgb(248, 248, 252)
	local OFF = { CanCollide = false }
	local GAMES = {
		trafico = { name = "TRAFICAZO", icon = "🛻", body = rgb(26, 40, 96), glow = CYAN, screen = rgb(20, 26, 60) },
		tacos = { name = "LLUVIA DE TACOS", icon = "🌮", body = rgb(120, 34, 26), glow = YELLOW, screen = rgb(60, 24, 14) },
		topos = { name = "¡PÉGALE AL TOPO!", icon = "🔨", body = rgb(24, 84, 44), glow = GREEN, screen = rgb(14, 44, 24) },
	}
	local m = K.find("McAllen_v4/14_ZonaRosa/WhiskeyRoom")
	local room = m:FindFirstChild("Interior")
	-- out with the bar
	assert(K.goneAll(room, { "Botella", "Repisa", "Banco", "Silla", "Respaldo", "Patas", "Pata", "Mesa", "Barra", "Cubierta" }) > 60, "the bar")
	K.gone(m:FindFirstChild("Cava"))
	K.rename(m, "Arcade")
	K.business(m, "ARCADE", "arcade", "McAllen")
	K.near(m)
	-- colors of the room and of the front
	local WALL, LINING = rgb(44, 36, 60), rgb(70, 42, 114)
	for _, p in room:GetChildren() do
		if p.Name == "Pared" or p.Name == "Techo" then K.paint(p, WALL, M.Plaster)
		elseif p.Name == "AcabadoInterior" then K.paint(p, LINING)
		elseif p.Name == "Piso" then K.paint(p, rgb(34, 28, 46), M.Carpet)
		elseif p.Name == "Plafon" then K.paint(p, rgb(26, 20, 38))
		elseif p.Name == "LuzInterior" then
			K.paint(p, rgb(214, 190, 255))
			local l = p:FindFirstChildOfClass("PointLight")
			l.Color, l.Brightness = rgb(206, 178, 255), 1
			K.touch(l, "light")
		end
	end
	K.paint(m:FindFirstChild("Body"), WALL, M.Plaster)
	K.write(m:FindFirstChild("Letrero"), "ARCADE", PINK, rgb(30, 14, 58))
	K.paint(m:FindFirstChild("Toldo"), rgb(30, 14, 58))
	for i, p in K.all(m, "Lampara") do K.paint(p, i == 1 and CYAN or PINK) end
	local front = m:FindFirstChild("FrenteAbierto")
	K.paint(front:FindFirstChild("Cabezal"), rgb(30, 22, 44))
	K.paint(front:FindFirstChild("LEDCalido"), PINK)
	K.paint(front:FindFirstChild("MolduraLaton"), CYAN, M.Neon)
	for _, n in { "Pilastra", "PilastraBase" } do for _, p in K.all(front, n) do K.paint(p, rgb(40, 28, 66), M.SmoothPlastic) end end

	local box = K.model(m, "Maquinas")
	-- one machine. at: on the floor in its middle, looks at who plays
	local function machine(at, game)
		local g = GAMES[game]
		local one = K.model(box, "Maquina")
		local base = K.part(one, "Mueble", V3(2.8, 2.7, 2.4), at * CF.new(0, 1.35, 0.1), g.body)
		K.tag(base, "ArcadeCabinet", { Juego = game })
		K.part(one, "Espalda", V3(2.8, 4.4, 1.1), at * CF.new(0, 4.9, 0.75), g.body)
		for s = -1, 1, 2 do
			K.part(one, "Costado", V3(0.2, 7.2, 2.5), at * CF.new(s * 1.5, 3.6, 0.05), BLACK, nil, OFF)
			K.part(one, "FiloNeon", V3(0.1, 7.1, 0.1), at * CF.new(s * 1.5, 3.6, -1.24), g.glow, M.Neon)
		end
		local screen = K.part(one, "PantallaJuego", V3(2.6, 2.3, 0.12), at * CF.new(0, 4.6, -0.12) * CF.Angles(math.rad(-14), 0, 0), g.screen, nil, OFF)
		K.board(screen, "Front", g.screen, { { "Dibujo", g.icon, WHITE, 0.2, 0.06, 0.6, 0.56 }, { "Nombre", g.name, g.glow, 0.05, 0.64, 0.9, 0.3 } }, { dots = 50, far = 55 })
		K.part(one, "Tablero", V3(2.8, 0.25, 1.3), at * CF.new(0, 2.95, -1.35) * CF.Angles(math.rad(-10), 0, 0), BLACK, nil, OFF)
		local deck = at * CF.new(0, 3.08, -1.35) * CF.Angles(math.rad(-10), 0, 0)
		K.part(one, "Palanca", V3(0.1, 0.5, 0.1), deck * CF.new(-0.75, 0.25, 0), rgb(200, 200, 206), M.Metal, OFF)
		local ball = K.part(one, "Palanca", V3(0.32, 0.32, 0.32), deck * CF.new(-0.75, 0.55, 0), rgb(235, 40, 50), nil, OFF)
		ball.Shape = roblox.Enum.PartType.Ball
		for i, c in { YELLOW, PINK, CYAN } do
			local b = K.part(one, "Boton", V3(0.14, 0.34, 0.34), deck * CF.new(0.05 + i * 0.34, 0.06, i == 2 and -0.2 or 0.08) * CF.Angles(0, 0, math.pi / 2), c, M.Neon)
			b.Shape = roblox.Enum.PartType.Cylinder
		end
		local top = K.part(one, "Marquesina", V3(2.8, 1, 1.2), at * CF.new(0, 6.7, -0.45), g.body, nil, OFF)
		K.sign(top, "Front", g.name, g.glow, { dots = 40, far = 80, high = 0.18 })
		K.part(one, "Monedero", V3(0.9, 1, 0.06), at * CF.new(0, 1.4, -1.13), rgb(120, 122, 130), M.Metal, OFF)
	end
	local ORDER = { "trafico", "tacos", "topos" }
	for i = 0, 7 do machine(CF.new(-467.35, 0.65, -384.5 + i * 4.4) * CF.Angles(0, -math.pi / 2, 0), ORDER[i % 3 + 1]) end
	for i = 0, 4 do
		machine(CF.new(-460 + i * 5, 0.65, -386.4) * CF.Angles(0, math.pi, 0), ORDER[(i + 2) % 3 + 1])
		machine(CF.new(-460 + i * 5, 0.65, -351.6), ORDER[(i + 1) % 3 + 1])
	end

	-- air hockey: long side along x
	for i, z in { -375, -363 } do
		local t = K.model(box, "HockeyDeAire")
		local x = -448
		K.box(t, "MesaHockey", x - 4.2, x + 4.2, 2.3, 3.3, z - 2.4, z + 2.4, rgb(34, 30, 58))
		for _, dx in { -3, 3 } do K.box(t, "PataHockey", x + dx - 0.5, x + dx + 0.5, 0.65, 2.3, z - 1.6, z + 1.6, BLACK) end
		local ice = K.box(t, "Cancha", x - 3.8, x + 3.8, 3.3, 3.38, z - 2, z + 2, rgb(206, 240, 255), nil, OFF)
		K.tag(ice, "ArcadeCabinet", { Juego = "hockey" })
		K.box(t, "Raya", x - 0.05, x + 0.05, 3.38, 3.4, z - 2, z + 2, rgb(255, 60, 90), nil, OFF)
		local circle = K.round(t, "Circulo", x, 3.37, z, 0.05, 1.3, rgb(255, 120, 140), nil, OFF) circle.CastShadow = false
		for s = -1, 1, 2 do
			K.box(t, "Orilla", x - 4.2, x + 4.2, 3.3, 3.62, z + s * 2.2 - 0.2, z + s * 2.2 + 0.2, rgb(34, 30, 58), nil, OFF)
			K.box(t, "FiloNeon", x - 4.2, x + 4.2, 3.62, 3.68, z + s * 2.38 - 0.05, z + s * 2.38 + 0.05, i == 1 and CYAN or PINK, M.Neon)
			for q = -1, 1, 2 do K.box(t, "Orilla", x + s * 4 - 0.2, x + s * 4 + 0.2, 3.3, 3.62, z + q * 1.5 - 0.7, z + q * 1.5 + 0.7, rgb(34, 30, 58), nil, OFF) end
			K.box(t, "Porteria", x + s * 4.2 - 0.06, x + s * 4.2 + 0.06, 2.6, 3.4, z - 0.8, z + 0.8, BLACK, nil, OFF)
			K.round(t, "Mazo", x + s * 2.8, 3.38, z, 0.12, 0.7, s == 1 and rgb(235, 60, 70) or rgb(60, 140, 255), nil, OFF)
			K.round(t, "Mazo", x + s * 2.8, 3.5, z, 0.28, 0.3, s == 1 and rgb(235, 60, 70) or rgb(60, 140, 255), nil, OFF)
			K.box(t, "Cadena", x + s * 3 - 0.04, x + s * 3 + 0.04, 9.4, 13, z - 0.04, z + 0.04, BLACK, M.Metal, OFF)
		end
		K.round(t, "Disco", x + 0.5, 3.38, z + 0.4, 0.08, 0.44, rgb(255, 80, 60), nil, OFF)
		local lamp = K.box(t, "Marcador", x - 3.6, x + 3.6, 8, 9.4, z - 0.5, z + 0.5, rgb(22, 16, 40), nil, OFF)
		for _, f in { "Front", "Back" } do K.sign(lamp, f, "HOCKEY DE AIRE", i == 1 and CYAN or PINK, { far = 90 }) end
		local tube = K.box(t, "Tubo", x - 3.4, x + 3.4, 7.86, 8, z - 0.3, z + 0.3, WHITE, M.Neon)
		K.light(tube, 1, 14, i == 1 and rgb(170, 236, 255) or rgb(255, 190, 226), true)
	end

	-- the best scores, over the machines at the back wall
	for i, id in ORDER do
		local g = GAMES[id]
		local z = -369 + (i - 2) * 12
		local b = K.box(box, "Records", -468.9, -468.6, 8, 12.7, z - 5.5, z + 5.5, rgb(16, 12, 28), nil, OFF)
		K.tag(b, "ArcadeRecords", { Juego = id })
		K.board(b, "Right", rgb(16, 12, 28), {
			{ "Titulo", "RÉCORDS · " .. g.name, g.glow, 0.04, 0.05, 0.92, 0.2 },
			{ "Lista", "1 · ...\n2 · ...\n3 · ...", WHITE, 0.06, 0.28, 0.88, 0.66, true },
		}, { dots = 40, far = 90 })
		K.box(box, "FiloNeon", -468.62, -468.5, 7.86, 7.98, z - 5.5, z + 5.5, g.glow, M.Neon)
	end
	-- light, floor
	for i, z in { -381, -369, -357 } do
		local c = ({ CYAN, PINK, VIOLET })[i]
		for k, x in { -461, -443 } do
			local s = K.box(box, "NeonTecho", x - 7, x + 7, 12.8, 12.96, z - 0.2, z + 0.2, c, M.Neon)
			if (i + k) % 2 == 0 then K.light(s, 0.8, 20, c, true) end
		end
	end
	local dots = 0
	for i = 0, 6 do -- colored shapes on the carpet, as in every arcade
		for k = 0, 6 do
			local n = (i * 7 + k * 3) % 5
			local x, z = -464 + i * 4.6 + (k % 2) * 2.1, -384 + k * 5 + (i % 3) * 0.9
			local p = K.part(box, "Alfombra", V3(n % 2 == 0 and 1.5 or 0.5, 0.02, n % 2 == 0 and 0.22 or 0.5), CF.new(x, 0.665, z) * CF.Angles(0, i * 1.1 + k * 0.7, 0), ({ CYAN, PINK, YELLOW, GREEN, VIOLET })[n + 1], nil, OFF)
			p.CastShadow = false
			dots += 1
		end
	end
	-- something cold and something to eat, left and right of the entrance
	for i, q in { { -387, "SODAS", rgb(210, 30, 40), 1 }, { -351, "BOTANAS", rgb(250, 160, 20), -1 } } do
		local at = CF.new(-436.7, 0.65, q[1] + q[4] * 0.45) * CF.Angles(0, q[4] == 1 and math.pi or 0, 0)
		local v = K.model(box, "Maquina" .. q[2])
		K.part(v, "Cuerpo", V3(2.8, 7, 2), at * CF.new(0, 3.5, 0), q[3])
		K.part(v, "Vidrio", V3(1.8, 4.6, 0.1), at * CF.new(-0.35, 4, -1), rgb(20, 24, 34), nil, OFF)
		for r = 0, 3 do
			for c = 0, 2 do
				K.part(v, "Bote", V3(0.36, 0.7, 0.1), at * CF.new(-0.95 + c * 0.6, 2.3 + r * 1.15, -1.06), ({ CYAN, YELLOW, GREEN, PINK, WHITE })[(r * 2 + c + i) % 5 + 1], M.Neon)
			end
		end
		local s = K.part(v, "Letra", V3(2.6, 0.8, 0.1), at * CF.new(0, 6.6, -1.02), BLACK, nil, OFF)
		K.sign(s, "Front", q[2], WHITE, { dots = 40, far = 60 })
	end
	assert(dots == 49)
end
