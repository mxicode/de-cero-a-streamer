--[[
  Sinaloa: the pool hall, in the buildings of Mueblería El Fuerte and Llantera y Taller, joined into one room. Four tables,
  all of them can be played (src/server/Billar). Tag "MesaBillar" = the cloth of a table: 10 x 5 studs from cushion to
  cushion, long side along its x; beside it in the same model the balls (Bola1..Bola9, BolaBlanca) and the lamp.
]]
return function(K, roblox)
	local V3, CF, rgb, M = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum.Material
	local BRICK, GREEN, DEEP, GOLD, DARK, WOOD, WARM = rgb(150, 54, 44), rgb(16, 92, 52), rgb(12, 64, 38), rgb(255, 206, 96), rgb(40, 24, 20), rgb(104, 58, 30), rgb(255, 222, 170)
	local OFF = { CanCollide = false }
	local street = K.find("LosMochis_v4/1_Comercio")
	local hall, tires = street:FindFirstChild("Tienda_MUEBLERÍA EL FUERTE"), street:FindFirstChild("Tienda_LLANTERA Y TALLER")
	local a, b = hall:FindFirstChild("Interior"), tires:FindFirstChild("Interior")
	local out, inside = { "Opening", "Cortina", "Stripe", "Ventana", "Varilla", "Letrero" }, { "MarcoPuerta", "HojaPuerta", "Brazo", "Lamp", "Numero", "Mostrador", "Cubierta", "Caja", "Pantalla", "Estante", "Producto", "Exhibidor", "Maceta", "Planta", "Llanta", "Rin" }
	assert(K.goneAll(hall, out) == 9 and K.goneAll(tires, out) == 9, "the fronts")
	K.goneAll(a, inside) K.goneAll(b, inside)
	for _, r in { a, b } do
		for _, p in r:GetChildren() do assert(({ Pared = 1, AcabadoInterior = 1, Techo = 1, Plafon = 1, Piso = 1, LuzInterior = 1 })[p.Name], "left over: " .. p.Name) end
	end
	-- the power line ended on a pole that stood in the furniture store: it ends behind the building now
	local lines = K.find("Q2_Calles/PostesLuz")
	local pole
	for _, m in K.all(lines, "PosteLuz") do local p = m:FindFirstChild("Poste") if (p.CFrame.Position - V3(468.5, 13.1, -62)).Magnitude < 0.1 then pole = m end end
	K.shift(assert(pole, "the pole"), 0, 0, -21)
	local n = 0
	for _, x in { 465.5, 468.5, 471.5 } do
		K.gone(K.at(lines, "Cable", x, 23.475, -67.25)) K.gone(K.at(lines, "Cable", x, 22.375, -77.75))
		local c = K.at(lines, "Cable", x, 22.375, -88.25)
		local from, to = V3(x, 22.65, -93.5), V3(x, 24.3, -83)
		K.touch(c, "to the pole")
		c.Size = V3(0.12, 0.12, (to - from).Magnitude)
		c.CFrame = CF.lookAt((from + to) / 2, to)
		n += 1
	end
	assert(n == 3)

	-- one room out of two: the walls between them go, up to the ceiling
	for _, p in a:GetChildren() do if p.Name == "Pared" and p.CFrame.X < 453 then K.hole(p, "Z", -81, -53, 13.31) end end
	for _, p in b:GetChildren() do if p.Name == "Pared" and p.CFrame.X > 447 then K.hole(p, "Z", -81, -53, 13.31) end end
	K.gone(K.at(a, "AcabadoInterior", 452.55, 6.8, -67)) K.gone(K.at(b, "AcabadoInterior", 447.45, 6.8, -67))
	-- two big windows and the door in the middle
	local TOP, SILL = 9.4, 1.9
	for _, r in { a, b } do
		for _, p in r:GetChildren() do
			if (p.Name == "Pared" or p.Name == "AcabadoInterior") and p.CFrame.Z > -53.5 and p.Size.Y > 1 then
				local list = { p }
				for _, q in { { 426.6, 443.4, SILL }, { 456.6, 473.4, SILL }, { 446.3, 453.7 } } do
					local more = {}
					for _, w in list do
						local l = w.CFrame.X - math.max(w.Size.X, w.Size.Z) / 2
						local e = w.CFrame.X + math.max(w.Size.X, w.Size.Z) / 2
						if w.Parent and e > q[1] + 0.05 and l < q[2] - 0.05 then for _, z in K.hole(w, "X", q[1], q[2], TOP, q[3]) do table.insert(more, z) end else table.insert(more, w) end
					end
					list = more
				end
			end
		end
	end
	for _, r in { a, b } do
		for _, p in r:GetChildren() do
			if p.Name == "Pared" or p.Name == "Techo" then K.paint(p, BRICK, p.Name == "Pared" and M.Brick or nil)
			elseif p.Name == "AcabadoInterior" then K.paint(p, rgb(34, 78, 56))
			elseif p.Name == "Piso" then K.paint(p, rgb(116, 76, 46), M.WoodPlanks)
			elseif p.Name == "Plafon" then K.paint(p, rgb(58, 44, 38))
			elseif p.Name == "LuzInterior" then
				K.paint(p, rgb(255, 226, 184))
				local l = p:FindFirstChildOfClass("PointLight")
				l.Color, l.Brightness = rgb(255, 214, 160), 0.8
				K.touch(l, "light")
			end
		end
	end
	for _, m in { hall, tires } do
		K.paint(m:FindFirstChild("Body"), BRICK)
		K.paint(m:FindFirstChild("Parapet"), rgb(214, 196, 164))
		K.paint(m:FindFirstChild("Toldo"), GREEN)
	end
	-- (one building from now on)
	for _, p in b:GetChildren() do K.into(p, a) end
	for _, p in tires:GetChildren() do if p ~= b then K.into(p, hall) end end
	K.gone(tires)
	K.rename(hall, "Tienda_BILLAR")
	K.business(hall, "BILLAR", "billar", "Los Mochis")
	K.near(hall)
	-- what stuck out of the roof and stood in front
	local roofs, walls = K.find("Q3_Edificios/Azoteas"), K.find("Q3_Edificios/Muros")
	n = 0
	for _, p in K.all(roofs, "Varilla", function(p) local c = p.CFrame.Position return c.X > 451 and c.X < 479 and c.Z > -82 and c.Z < -52 end) do K.gone(p) n += 1 end
	assert(n == 16, "rods on the roof: " .. n)
	K.gone(K.at(walls, "Zoclo", 435, 0.7, -51.94))
	K.gone(K.at(roofs, "Remate", 465, 19.65, -52.15)) K.gone(K.at(roofs, "Remate", 435, 21.65, -52.15))
	K.gone(K.at(roofs, "Remate", 451.65, 19.65, -67)) K.gone(K.at(roofs, "Remate", 448.35, 21.65, -67))

	-- the street lamp stood right in front of the new door
	n = 0
	for _, l in K.all(K.find("LosMochis_v4/Calles"), "Luminaria") do
		if (l:FindFirstChild("Pole").CFrame.Position - V3(450, 7.6, -49)).Magnitude < 0.5 then K.shift(l, -6.6, 0, 0) n += 1 end
	end
	assert(n == 1, "street lamp")

	-- what was the gap between the two
	local f = K.model(hall, "Frente")
	local X1, X2, FRONT = 421.5, 478.5, -52
	K.box(f, "Body", 448.5, 451.5, 0, 0.6, -82, FRONT, BRICK)
	K.box(a, "Piso", 447.5, 452.5, 0.6, 0.645, -81, FRONT - 1, rgb(116, 76, 46), M.WoodPlanks, { CanCollide = false, CastShadow = false })
	K.box(a, "Plafon", 447.5, 452.5, 13, 13.3, -81, -53, rgb(58, 44, 38))
	K.box(f, "Techo", 448.5, 451.5, 17.3, 20, -82, FRONT, BRICK)
	K.box(f, "Pared", 448.5, 451.5, 0.6, 17.3, -82, -81, BRICK, M.Brick)
	K.box(f, "AcabadoInterior", 447.5, 452.5, 0.6, 13, -81, -80.9, rgb(34, 78, 56), M.Plaster)
	K.box(f, "Pared", 448.5, 451.5, TOP, 17.3, -53, FRONT, BRICK, M.Brick)
	-- the front: one height, one sign, base, windows, door
	K.box(f, "Fachada", X1, X2, 16.4, 21.45, FRONT, FRONT + 0.5, BRICK, M.Brick)
	K.box(f, "Cornisa", X1 - 0.3, X2 + 0.3, 21.4, 22, FRONT - 0.3, FRONT + 0.9, rgb(214, 196, 164), M.Concrete)
	local board = K.box(f, "Letrero", 422.5, 477.5, 12.1, 16.7, FRONT + 0.3, FRONT + 1.1, DEEP)
	K.sign(board, "Back", "BILLAR", GOLD, { dots = 24, far = 900, high = 0.12 })
	for _, y in { { 11.95, 12.1 }, { 16.7, 16.85 } } do K.box(f, "LetreroLuz", 422.5, 477.5, y[1], y[2], FRONT + 0.8, FRONT + 1.15, GOLD, M.Neon) end
	for _, s in { { X1, 446.3 }, { 453.7, X2 } } do K.box(f, "Zocalo", s[1], s[2], 0.6, SILL + 0.06, FRONT - 0.6, FRONT + 0.35, DARK, M.WoodPlanks) end
	for _, x in { 435, 465 } do
		K.box(f, "Vitrina", x - 8.4, x + 8.4, SILL, TOP, -52.6, -52.4, WARM, M.Glass, { CanQuery = true, CanCollide = true, Transparency = 0.8 })
		for i = 0, 4 do K.box(f, "Marco", x - 8.4 + i * 4.2 - 0.15, x - 8.4 + i * 4.2 + 0.15, SILL, TOP, -52.8, -51.8, DARK, M.Wood) end
		K.box(f, "Marco", x - 8.5, x + 8.5, TOP - 0.3, TOP + 0.1, -52.8, -51.8, DARK, M.Wood)
		K.box(f, "Marco", x - 8.5, x + 8.5, 7.2, 7.4, -52.7, -51.9, DARK, M.Wood)
	end
	for _, x in { 446.3, 453.7 } do
		K.box(f, "MarcoPuerta", x - 0.3, x + 0.3, 0.6, TOP, -53, -51.8, DARK, M.Wood)
		local inner = x < 450 and x + 0.4 or x - 0.4
		K.box(f, "HojaPuerta", inner - 0.08, inner + 0.08, 0.7, TOP - 0.3, -56.4, -53, WARM, M.Glass, { CanCollide = false, Transparency = 0.6 })
		local lamp = K.box(f, "Farol", x - 0.35, x + 0.35, 7.6, 8.8, -51.7, -51, WARM, M.Neon)
		K.light(lamp, 1, 14, rgb(255, 206, 140), true)
	end
	K.box(f, "MarcoPuerta", 446.3, 453.7, TOP - 0.3, TOP + 0.1, -53, -51.8, DARK, M.Wood)
	K.box(f, "Tapete", 447, 453, 0.62, 0.7, -51.6, -48.6, rgb(60, 20, 18), M.Fabric, OFF)

	-- the tables
	-- (the green one light and the last one pink: dark green gets lost on the cloth, cream next to the white ball)
	local BALLS = { rgb(250, 205, 40), rgb(50, 110, 240), rgb(225, 45, 40), rgb(150, 75, 215), rgb(250, 130, 30), rgb(150, 235, 110), rgb(140, 32, 44), rgb(20, 20, 22), rgb(255, 135, 195) }
	local room = K.model(hall, "Mesas")
	local R = 0.19 -- a ball
	for _, at in { { 434.5, -61.4 }, { 434.5, -74.2 }, { 465.5, -61.4 }, { 465.5, -74.2 } } do
		local x, z = at[1], at[2]
		local t = K.model(room, "Mesa")
		local CLOTH = 3.3
		local cloth = K.box(t, "Pano", x - 5, x + 5, CLOTH - 0.2, CLOTH, z - 2.5, z + 2.5, rgb(20, 122, 74), M.Fabric)
		K.tag(cloth, "MesaBillar")
		K.box(t, "MesaCuerpo", x - 5.5, x + 5.5, 2.2, CLOTH - 0.2, z - 3, z + 3, WOOD, M.Wood)
		-- rails with cushions: the gaps are the pockets (the numbers of MID and CORNER in Shared/Stores/Pool: the balls roll by those)
		local P, C = 0.42, 0.5
		for s = -1, 1, 2 do
			for q = -1, 1, 2 do
				local x1, x2 = x + math.min(q * P, q * (5 - C)), x + math.max(q * P, q * (5 - C))
				K.box(t, "Banda", x1, x2, CLOTH, CLOTH + 0.34, z + math.min(s * 2.5, s * 2.8), z + math.max(s * 2.5, s * 2.8), rgb(16, 100, 60), M.Fabric)
			end
			K.box(t, "Banda", x + math.min(s * 5, s * 5.3), x + math.max(s * 5, s * 5.3), CLOTH, CLOTH + 0.34, z - 2.5 + C, z + 2.5 - C, rgb(16, 100, 60), M.Fabric)
			K.box(t, "Marco", x - 5.9, x + 5.9, CLOTH - 0.3, CLOTH + 0.4, z + math.min(s * 2.95, s * 3.4), z + math.max(s * 2.95, s * 3.4), WOOD, M.Wood)
			K.box(t, "Marco", x + math.min(s * 5.45, s * 5.9), x + math.max(s * 5.45, s * 5.9), CLOTH - 0.3, CLOTH + 0.4, z - 2.95, z + 2.95, WOOD, M.Wood)
			for q = -1, 1, 2 do K.box(t, "Pata", x + s * 4.6 - 0.45, x + s * 4.6 + 0.45, 0.65, 2.2, z + q * 2.2 - 0.45, z + q * 2.2 + 0.45, DARK, M.Wood) end
			for _, px in { -5, 0, 5 } do -- pockets
				K.round(t, "Tronera", x + px, CLOTH - 0.05, z + s * (px == 0 and 2.72 or 2.56), 0.075, P * 2.1, rgb(8, 8, 10), nil, OFF)
			end
			for _, dx in { -3.75, -2.5, -1.25, 1.25, 2.5, 3.75 } do K.box(t, "Diamante", x + dx - 0.05, x + dx + 0.05, CLOTH + 0.4, CLOTH + 0.42, z + s * 3.17 - 0.05, z + s * 3.17 + 0.05, rgb(240, 232, 210), nil, OFF) end
		end
		for r = 0, 4 do -- nine balls in a diamond, the white one at the other end
			local w = r < 3 and r or 4 - r
			for k = 0, w do
				local i = ({ 1, 2, 4, 7, 9 })[r + 1] + k
				K.ball(t, "Bola" .. i, x + 2.5 + r * R * 1.76, CLOTH + R, z + (k - w / 2) * R * 2.04, R * 2, BALLS[i], nil, OFF)
			end
		end
		K.ball(t, "BolaBlanca", x - 2.5, CLOTH + R, z, R * 2, rgb(252, 250, 242), nil, OFF)
		-- the lamp over it
		local l = K.model(t, "Lampara")
		K.box(l, "Pantalla", x - 3.4, x + 3.4, 8.7, 9.3, z - 0.75, z + 0.75, DEEP, M.Metal, OFF)
		K.box(l, "PantallaFilo", x - 3.45, x + 3.45, 8.6, 8.72, z - 0.8, z + 0.8, GOLD, M.Metal, OFF)
		local tube = K.box(l, "Tubo", x - 3.2, x + 3.2, 8.56, 8.62, z - 0.55, z + 0.55, rgb(255, 240, 208), M.Neon)
		K.light(tube, 1.1, 15, rgb(255, 230, 186), true)
		for s = -1, 1, 2 do K.box(l, "Cadena", x + s * 2.6 - 0.04, x + s * 2.6 + 0.04, 9.3, 13, z - 0.04, z + 0.04, DARK, M.Metal, OFF) end
	end

	-- counter with sodas and snacks
	local c = K.model(hall, "Barra")
	K.box(c, "MostradorBase", 445.4, 454.6, 0.65, 3.5, -77.4, -75.8, WOOD, M.WoodPlanks)
	local top = K.box(c, "Mostrador", 445.1, 454.9, 3.5, 3.8, -77.7, -75.4, rgb(66, 36, 22), M.Wood)
	K.tag(top, "BusinessCounter", { BusinessName = "BILLAR" })
	K.box(c, "ApoyaPies", 445.6, 454.4, 1, 1.12, -75.6, -75.48, GOLD, M.Metal, OFF)
	for i = 0, 3 do
		K.round(c, "Banco", 446.4 + i * 2.4, 2.4, -74.2, 0.35, 1.5, rgb(140, 28, 30), M.Fabric, OFF)
		K.round(c, "BancoPata", 446.4 + i * 2.4, 0.65, -74.2, 1.8, 0.3, rgb(150, 152, 158), M.Metal, OFF)
	end
	K.person(c, "Cantinero", 450, 0.65, -79, 180, { shirt = rgb(20, 20, 22), pants = rgb(40, 36, 34), apron = GREEN })
	for i, x in { 446.6, 453.4 } do -- fridges with sodas
		K.box(c, "Refri", x - 1.4, x + 1.4, 0.65, 8.2, -80.9, -79.6, rgb(180, 30, 34), M.Metal)
		K.box(c, "RefriVidrio", x - 1.15, x + 1.15, 1.4, 7.2, -79.6, -79.52, rgb(18, 26, 36), nil, OFF)
		for r = 0, 3 do for q = -1, 1 do K.box(c, "Bote", x + q * 0.7 - 0.2, x + q * 0.7 + 0.2, 1.8 + r * 1.35, 2.6 + r * 1.35, -79.5, -79.42, ({ rgb(255, 70, 60), rgb(90, 210, 90), rgb(255, 170, 40), rgb(80, 170, 255) })[(r + q + i) % 4 + 1], M.Neon) end end
		local s = K.box(c, "Letra", x - 1.3, x + 1.3, 7.3, 8.1, -79.6, -79.5, rgb(250, 246, 236), nil, OFF)
		K.sign(s, "Back", "SODAS", rgb(190, 26, 30), { dots = 40, far = 60 })
	end
	local menu = K.box(c, "Menu", 447.2, 452.8, 8.7, 12.4, -80.9, -80.7, rgb(18, 22, 20), nil, OFF)
	K.board(menu, "Back", rgb(18, 22, 20), {
		{ "Titulo", "BILLAR", GOLD, 0.05, 0.05, 0.9, 0.3 },
		{ "Reglas", "Gana quien meta 5 bolas primero\nSi metes una, sigues tú\nSi se te va la blanca, pierdes tu turno", rgb(240, 238, 228), 0.05, 0.38, 0.9, 0.56 },
	}, { dots = 50, far = 80 })
	-- cues on both side walls, a bench by the windows
	for s = -1, 1, 2 do
		local wx = s == -1 and 422.65 or 477.35
		K.box(c, "Taquera", math.min(wx, wx - s * 0.25), math.max(wx, wx - s * 0.25), 2.4, 9, -70.6, -65, WOOD, M.Wood)
		for i = 0, 5 do
			local z = -70 + i * 0.88
			K.round(c, "Taco", wx - s * 0.42, 2.6, z, 2.4, 0.18, rgb(60, 30, 20), M.Wood, OFF)
			K.round(c, "Taco", wx - s * 0.42, 5, z, 3.4, 0.12, rgb(226, 190, 130), M.Wood, OFF)
		end
	end
	for _, x in { 435, 465 } do
		K.box(c, "Banca", x - 7, x + 7, 2, 2.4, -55.4, -53.9, rgb(140, 28, 30), M.Fabric)
		K.box(c, "BancaBase", x - 6.6, x + 6.6, 0.65, 2, -55.2, -54, DARK, M.Wood)
	end
end
