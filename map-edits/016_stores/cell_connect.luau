--[[
  Cell Connect on both sides (phones and streaming gear; what it sells and does: src/server/CellConnect).
    Texas:   in the mall, behind the blank north wall one looks at from the start; one can walk through from the park into the mall.
    Sinaloa: the corner by the plaza. The barber who was there moves next door, into the building of Electrónica Digital.
  Parts with the tag "CellConnect" open the shop (attribute Ver = what it shows first).
]]
return function(K, roblox)
	local V3, CF, rgb, M = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum.Material
	local BLUE, SKY, WHITE, PALE, DARK, OAK, GREY = rgb(22, 84, 200), rgb(90, 190, 255), rgb(246, 248, 252), rgb(222, 238, 250), rgb(22, 26, 34), rgb(214, 188, 154), rgb(176, 182, 192)
	local SCREENS = { rgb(70, 170, 255), rgb(255, 90, 120), rgb(90, 220, 140), rgb(255, 186, 60), rgb(168, 116, 255) }
	local OFF = { CanCollide = false }
	local LETTERS = "CELL CONNECT"

	-- (cf looks out of the screen)
	local function phone(m, cf, i, k)
		k = k or 1
		K.part(m, "Telefono", V3(0.74, 1.46, 0.1) * k, cf, DARK, nil, OFF)
		K.part(m, "PantallaTelefono", V3(0.64, 1.32, 0.04) * k, cf * CF.new(0, 0, -0.06 * k), SCREENS[i % #SCREENS + 1], M.Neon)
	end
	local function ring(m, cf, wide, back) -- ring light: looks along cf
		local turn = CF.Angles(0, math.pi / 2, 0)
		local r = K.part(m, "AroDeLuz", V3(0.16, wide, wide), cf * turn, rgb(255, 250, 238), M.Neon) r.Shape = roblox.Enum.PartType.Cylinder
		local h = K.part(m, "AroHueco", V3(0.12, wide * 0.72, wide * 0.72), cf * CF.new(0, 0, -0.04) * turn, back, nil, OFF) h.Shape = roblox.Enum.PartType.Cylinder
	end
	local function tripod(m, x, y, z, high)
		K.round(m, "Tripie", x, y + 0.6, z, high - 0.6, 0.16, DARK, M.Metal, OFF)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			K.part(m, "PataTripie", V3(0.12, 1.5, 0.12), CF.new(x, y + 0.6, z) * CF.Angles(0, a, 0) * CF.Angles(math.rad(48), 0, 0) * CF.new(0, -0.62, 0), DARK, M.Metal, OFF)
		end
	end
	local function mic(m, cf) -- on its little stand; cf = where it stands
		K.part(m, "BaseMicrofono", V3(0.7, 0.1, 0.7), cf * CF.new(0, 0.05, 0), DARK, M.Metal, OFF)
		K.part(m, "Microfono", V3(0.14, 0.7, 0.14), cf * CF.new(0, 0.4, 0), DARK, M.Metal, OFF)
		K.part(m, "Microfono", V3(0.46, 0.8, 0.46), cf * CF.new(0, 1.05, 0), rgb(40, 44, 54), nil, OFF)
		local b = K.part(m, "Microfono", V3(0.5, 0.5, 0.5), cf * CF.new(0, 1.45, 0), GREY, M.DiamondPlate, OFF) b.Shape = roblox.Enum.PartType.Ball
	end
	-- a table with phones to look at; long side along x (or along z)
	local function display(m, x, z, long, wide, alongZ, first)
		local at = CF.new(x, 0.65, z) * CF.Angles(0, alongZ and math.pi / 2 or 0, 0)
		local top = K.part(m, "MesaExhibicion", V3(long, 0.3, wide), at * CF.new(0, 2.85, 0), OAK, M.Wood)
		K.part(m, "MesaBase", V3(long - 1.6, 2.7, wide - 1.4), at * CF.new(0, 1.35, 0), WHITE)
		K.part(m, "MesaLuz", V3(long - 1.5, 0.12, wide - 1.3), at * CF.new(0, 2.6, 0), SKY, M.Neon)
		local n = math.floor(long / 1.55)
		for side = -1, 1, 2 do
			for i = 1, n do
				local cf = at * CF.new((i - (n + 1) / 2) * 1.5, 3, side * (wide / 2 - 0.75)) * CF.Angles(0, side == 1 and math.pi or 0, 0)
				K.part(m, "SoporteTelefono", V3(0.5, 0.5, 0.4), cf * CF.new(0, 0.25, 0.16), WHITE, nil, OFF)
				phone(m, cf * CF.new(0, 0.82, 0.05) * CF.Angles(math.rad(24), 0, 0), first + i + side)
			end
		end
		K.tag(top, "CellConnect", { Ver = "celulares" })
	end
	-- a wall full of streaming gear. at: on the floor in the middle of the wall, looks into the room
	local function gear(m, at, long)
		K.part(m, "ParedEquipo", V3(long, 10.4, 0.3), at * CF.new(0, 5.3, -0.15), rgb(30, 36, 50))
		local head = K.part(m, "LetreroEquipo", V3(long - 1, 1.5, 0.2), at * CF.new(0, 9.5, -0.36), BLUE)
		K.sign(head, "Front", "EQUIPO PARA STREAM", WHITE, { far = 90, high = 0.16 })
		local low
		for i, y in { 1.1, 3.7, 6.3 } do
			local shelf = K.part(m, "RepisaEquipo", V3(long - 0.6, 0.24, 1.7), at * CF.new(0, y, -1.1), WHITE, nil, { CanCollide = i < 3 })
			K.part(m, "LuzRepisa", V3(long - 0.8, 0.1, 0.1), at * CF.new(0, y - 0.16, -1.9), SKY, M.Neon)
			if i == 2 then low = shelf end
		end
		K.tag(low, "CellConnect", { Ver = "equipo" })
		local n = math.floor((long - 1) / 2.4)
		for i = 1, n do
			local x = (i - (n + 1) / 2) * 2.4
			ring(m, at * CF.new(x, 7.5, -1.05), 1.9, rgb(30, 36, 50)) -- light
			if i % 2 == 1 then mic(m, at * CF.new(x, 3.82, -1.1)) else -- microphones, headphones
				K.part(m, "Audifonos", V3(1.1, 0.16, 0.2), at * CF.new(x, 5.3, -1.1), DARK, nil, OFF)
				for s = -1, 1, 2 do
					K.part(m, "Audifonos", V3(0.16, 1, 0.2), at * CF.new(x + s * 0.5, 4.85, -1.1), DARK, nil, OFF)
					K.part(m, "Audifonos", V3(0.34, 0.8, 0.7), at * CF.new(x + s * 0.46, 4.35, -1.1), SCREENS[i % 5 + 1], nil, OFF)
				end
			end
			for k = -1, 1, 2 do K.part(m, "Bateria", V3(0.8, 1.3, 0.35), at * CF.new(x + k * 0.55, 1.88, -1.1), k == 1 and WHITE or DARK, nil, OFF) end -- batteries
			K.part(m, "LuzBateria", V3(0.5, 0.08, 0.04), at * CF.new(x + 0.55, 2.2, -1.3), rgb(90, 230, 130), M.Neon)
		end
	end
	-- the counter with who sells. at: on the floor, in the middle, looks at the customers
	local function counter(m, at, long, name)
		K.part(m, "MostradorBase", V3(long, 2.9, 1.9), at * CF.new(0, 1.5, 0), WHITE)
		K.part(m, "MostradorLuz", V3(long - 0.4, 0.16, 0.1), at * CF.new(0, 0.5, -0.97), SKY, M.Neon)
		local plate = K.part(m, "MostradorPlaca", V3(long * 0.7, 1.1, 0.1), at * CF.new(0, 1.75, -0.98), BLUE)
		K.sign(plate, "Front", LETTERS, WHITE, { far = 80 })
		local top = K.part(m, "Mostrador", V3(long + 0.4, 0.28, 2.4), at * CF.new(0, 3.08, 0), OAK, M.Wood)
		K.tag(top, "BusinessCounter", { BusinessName = name })
		K.tag(top, "CellConnect", { Ver = "celulares" })
		K.part(m, "Caja", V3(1.3, 0.9, 0.12), at * CF.new(long * 0.3, 3.95, 0.2) * CF.Angles(math.rad(-18), 0, 0), DARK, nil, OFF)
		K.part(m, "Pantalla", V3(1.15, 0.76, 0.05), at * CF.new(long * 0.3, 3.95, 0.2) * CF.Angles(math.rad(-18), 0, 0) * CF.new(0, 0, 0.09), SKY, M.Neon)
		for i = 0, 2 do phone(m, at * CF.new(-long * 0.36 + i * 1.1, 3.3, -0.3) * CF.Angles(math.rad(76), 0, 0), i, 0.8) end
		-- (K.person looks along -z like at, but its own angle is counted in degrees)
		local _, turn = at:ToEulerAnglesYXZ()
		local p = (at * CF.new(0.4, 0, 2.3)).Position
		K.person(m, "Vendedor", p.X, p.Y, p.Z, math.deg(turn), { shirt = BLUE, pants = rgb(30, 34, 46), cap = BLUE })
	end
	-- a corner to try it out: chair, ring light, phone on a tripod, lit sign. at: looks at whoever sits there from the camera
	local function set(m, at)
		K.part(m, "FondoStream", V3(7, 7.6, 0.3), at * CF.new(0, 4.2, -3.6), rgb(58, 28, 110))
		local live = K.part(m, "EnVivo", V3(4.6, 1.3, 0.2), at * CF.new(0, 6.4, -3.35), rgb(200, 20, 30))
		K.sign(live, "Back", "● EN VIVO", WHITE, { far = 80 })
		for i, c in { SKY, rgb(255, 60, 170) } do K.part(m, "NeonFondo", V3(0.16, 7, 0.16), at * CF.new(i == 1 and -3.2 or 3.2, 4.2, -3.38), c, M.Neon) end
		K.part(m, "SillaStream", V3(1.8, 0.4, 1.8), at * CF.new(0, 1.9, -1.9), rgb(190, 30, 50), M.Fabric)
		K.part(m, "SillaStream", V3(1.8, 2.8, 0.4), at * CF.new(0, 3.5, -2.8), rgb(190, 30, 50), M.Fabric, OFF)
		local foot = (at * CF.new(0, 0, -1.9)).Position
		K.round(m, "SillaPata", foot.X, 0.65, foot.Z, 1.1, 0.4, DARK, M.Metal, OFF)
		local t = (at * CF.new(0, 0, 2.2)).Position
		tripod(m, t.X, 0.65, t.Z, 4.4)
		ring(m, at * CF.new(0, 5.4, 2.1), 2.2, rgb(40, 44, 56))
		phone(m, at * CF.new(0, 5.4, 1.95), 0, 0.9)
	end
	-- bars of glass front. axis X: z is the outer face; phones look out (out = -1 to the north, 1 to the south)
	local GLASS = { CanCollide = true, CanQuery = true, Transparency = 0.72 }

	-- 1. Texas ----------------------------------------------------------------------------------------------------------------
	do
		local mall = K.find("McAllen_v4/5_Mall/PlazaDelValle")
		local inside = K.all(mall, "Interior", function(p) return p:GetAttribute("BusinessName") == "PLAZA DEL VALLE" end)[1]
		local X1, X2, Z1, Z2, MID = -195, -149, -432.5, -415, -172
		-- the three little shops that stood there
		local n = 0
		for _, p in inside:GetChildren() do
			local c = p:IsA("BasePart") and p.CFrame.Position
			if c and c.X > X1 and c.X < -147 and c.Z < -419 and (p.Name == "Local" or p.Name == "Mampara" or p.Name == "Letrero" or p.Name == "Estante" or p.Name == "Producto") then K.gone(p) n += 1 end
		end
		assert(n > 50, "the shops of the mall are not where they were: " .. n)
		-- Cell Connect is the only place for phones: the other two signs say something else now
		for _, p in K.all(inside, "Letrero") do if K.label(p).Text == "CELULARES" then K.write(p, p.CFrame.X < -170 and "REGALOS" or "MOCHILAS") n += 1000 end end
		for _, p in K.all(mall, "LetreroTienda") do if K.label(p).Text == "CELULARES" then K.write(p, "ZAPATOS") n += 1000 end end
		assert(n > 3000, "signs CELULARES")
		-- the wall opens
		K.hole(K.at(inside, "Pared", -175, 13, -433), "X", X1 + 0.4, X2 - 0.4, 10.6)
		K.hole(K.at(inside, "AcabadoInterior", -175, 6.8, -432.45), "X", X1, X2, 13.1)
		for _, z in K.all(K.find("Q3_Edificios/Muros"), "Zoclo", function(p) return (p.CFrame.Position - V3(-175, 0.4, -433.55)).Magnitude < 0.2 end) do K.hole(z, "X", X1, X2, 2) end

		local m = K.model(K.find("McAllen_v4/5_Mall"), "CellConnect")
		K.business(m, "CELL CONNECT", "phones", "McAllen")
		-- outside: frame, windows, doors, canopy, sign
		K.box(m, "Marco", X1, X2, 10.2, 12.3, -434.2, -433.5, DARK)
		for i = 0, 5 do
			local x = X1 + 0.5 + i * 9
			K.box(m, "Marco", x - 0.35, x + 0.35, 0.44, 10.3, -434.2, -432.6, DARK)
		end
		for i = 0, 4 do
			local a, b = X1 + 0.5 + i * 9 + 0.35, X1 + 0.5 + i * 9 + 8.65
			local mid = (a + b) / 2
			if i ~= 2 then
				K.box(m, "Zocalo", a, b, 0.44, 1.5, -434, -432.8, DARK)
				K.box(m, "Vitrina", a, b, 1.5, 10.2, -433.9, -433.7, PALE, M.Glass, GLASS)
				K.box(m, "RepisaVitrina", a + 0.3, b - 0.3, 1.5, 2.3, -433.5, -432.1, WHITE)
				for k = -1, 1 do
					K.box(m, "SoporteTelefono", mid + k * 2.4 - 0.3, mid + k * 2.4 + 0.3, 2.3, 2.9, -432.9, -432.5, WHITE, nil, OFF)
					phone(m, CF.new(mid + k * 2.4, 4.1, -432.9) * CF.Angles(math.rad(8), 0, 0), i * 3 + k, 1.75)
				end
			else
				K.box(m, "MarcoPuerta", a, b, 9.6, 10.2, -434, -432.8, DARK)
				for s = -1, 1, 2 do -- both leaves stand open, inside
					K.box(m, "HojaPuerta", s == -1 and a or b - 0.15, s == -1 and a + 0.15 or b, 0.7, 9.6, -432.6, -428.8, PALE, M.Glass, { CanCollide = false, Transparency = 0.6 })
					K.box(m, "Jaladera", (s == -1 and a or b) - s * 0.3 - 0.06, (s == -1 and a or b) - s * 0.3 + 0.06, 3.4, 6, -429.6, -429.4, GREY, M.Metal, OFF)
				end
				K.box(m, "Tapete", a + 0.4, b - 0.4, 0.44, 0.52, -437.6, -434.2, rgb(40, 46, 60), M.Fabric, OFF)
			end
		end
		K.box(m, "Marquesina", X1, X2, 12.2, 12.7, -437.5, -433.5, BLUE, nil, { CastShadow = false })
		for i = 0, 4 do
			local x = X1 + 5 + i * 9
			local l = K.box(m, "LuzMarquesina", x - 2, x + 2, 12.08, 12.2, -436, -435.2, WHITE, M.Neon)
			if i % 2 == 0 then K.light(l, 0.9, 16, rgb(230, 242, 255), true) end
		end
		local board = K.box(m, "Letrero", X1, X2, 13.1, 19.3, -434.7, -433.5, BLUE)
		K.sign(board, "Front", LETTERS, WHITE, { dots = 24, far = 900, side = 0.05, high = 0.14 })
		K.box(m, "LetreroLuz", X1, X2, 12.9, 13.1, -434.9, -434.6, SKY, M.Neon)
		K.box(m, "LetreroLuz", X1, X2, 19.3, 19.5, -434.9, -434.6, SKY, M.Neon)
		-- inside: side walls, glass with a second door to the mall, floor, light
		for _, x in { X1, X2 } do K.box(m, "Pared", x - 0.4, x + 0.4, 0.62, 13, Z1, Z2, WHITE) end
		K.box(m, "Piso", X1 + 0.4, X2 - 0.4, 0.6, 0.72, Z1, Z2, rgb(238, 240, 244), M.Marble, { CanCollide = false })
		K.box(m, "Marco", X1, X2, 10, 13, Z2 - 0.5, Z2 + 0.3, DARK)
		for i, x in { X1 + 0.75, MID - 4.75, MID + 4.75, X2 - 0.75 } do K.box(m, "Marco", x - 0.35, x + 0.35, 0.62, 10, Z2 - 0.4, Z2 + 0.2, DARK) end
		for _, s in { -1, 1 } do
			local a, b = s == -1 and X1 + 1.1 or MID + 5.1, s == -1 and MID - 5.1 or X2 - 1.1
			K.box(m, "Vitrina", a, b, 0.62, 10, Z2 - 0.2, Z2, PALE, M.Glass, GLASS)
		end
		local indoor = K.box(m, "LetreroInterior", MID - 12, MID + 12, 10.4, 12.6, Z2 + 0.3, Z2 + 0.6, BLUE)
		K.sign(indoor, "Back", LETTERS, WHITE, { far = 200 })
		for _, x in { -186, -172, -158 } do
			local l = K.box(m, "LuzInterior", x - 4, x + 4, 12.75, 12.95, -425, -423.4, WHITE, M.Neon)
			K.light(l, 0.8, 24, rgb(236, 244, 255), true)
		end
		-- what is for sale
		display(m, -184.6, -423.6, 9.6, 4, false, 0)
		display(m, -161.6, -423.6, 7.8, 4, false, 2)
		gear(m, CF.new(X1 + 0.4, 0.62, -423.6) * CF.Angles(0, -math.pi / 2, 0), 14.6)
		counter(m, CF.new(X2 - 5.2, 0.62, -423.6) * CF.Angles(0, math.pi / 2, 0), 9, "CELL CONNECT")
		local wall = K.box(m, "LogoPared", X2 - 0.6, X2 - 0.4, 6.4, 9.2, -430, -417.2, BLUE)
		K.sign(wall, "Left", LETTERS, WHITE, { far = 90 })
	end

	-- 2. Sinaloa --------------------------------------------------------------------------------------------------------------
	do
		local street = K.find("LosMochis_v4/1_Comercio")
		local corner, next_ = K.find("LosMochis_v4/1_Comercio/Tienda_BARBERÍA LOS PLEBES"), K.find("LosMochis_v4/1_Comercio/Tienda_ELECTRÓNICA DIGITAL")
		local here, there = corner:FindFirstChild("Body").CFrame.X, next_:FindFirstChild("Body").CFrame.X
		-- the barber moves into the building next door
		local b = next_:FindFirstChild("Interior")
		assert(K.goneAll(b, { "Mostrador", "Cubierta", "Caja", "Pantalla", "Estante", "Producto" }) > 20, "the shelves of Electrónica Digital")
		local a = corner:FindFirstChild("Interior")
		local moved = 0
		for _, name in { "Espejo", "Repisa", "Base", "Sillon", "SillonRespaldo", "Sofa", "SofaRespaldo", "Mostrador", "Cubierta", "PosteBarbero" } do
			for _, p in K.all(a, name) do K.shift(p, there - here, 0, 0) K.into(p, b) moved += 1 end
		end
		assert(moved == 20, "the barber has " .. moved .. " things")
		assert(K.goneAll(next_, { "Opening", "Cortina" }) == 2, "the shutter")
		K.hole(next_:FindFirstChild("Stripe"), "X", there - 3.5, there + 3.5, 9)
		local look = { Pared = rgb(160, 200, 120), Techo = rgb(160, 200, 120), AcabadoInterior = rgb(30, 30, 34), Piso = rgb(230, 230, 230) }
		for _, p in b:GetChildren() do if look[p.Name] then K.paint(p, look[p.Name]) end end
		K.paint(next_:FindFirstChild("Body"), rgb(160, 200, 120))
		for _, p in K.all(next_, "Stripe") do K.paint(p, rgb(40, 110, 70)) end
		K.paint(next_:FindFirstChild("Toldo"), rgb(30, 150, 90))
		K.write(next_:FindFirstChild("Letrero"), "BARBERÍA LOS PLEBES")
		K.rename(next_, "Tienda_BARBERÍA LOS PLEBES")
		K.business(next_, "BARBERÍA LOS PLEBES", "barber", "Los Mochis")
		K.near(next_)

		-- the corner: glass to the street and to the plaza
		local X1, X2, Z1, Z2 = here - 14, here + 14, 52, 82
		K.rename(corner, "Tienda_CELL CONNECT")
		K.business(corner, "CELL CONNECT", "phones", "Los Mochis")
		K.near(corner)
		assert(K.goneAll(corner, { "Opening", "Cortina", "Toldo", "Letrero", "Ventana", "Varilla", "Stripe" }) == 10, "the front of the corner")
		assert(K.goneAll(a, { "MarcoPuerta", "HojaPuerta", "Brazo", "Lamp", "Numero" }) == 6, "its door")
		local OPEN = 8.7 -- half of the open front
		for _, p in a:GetChildren() do
			local c = p:IsA("BasePart") and p.CFrame.Position
			if c and (p.Name == "Pared" or p.Name == "AcabadoInterior") then
				if c.Z < 54 then K.hole(p, "X", here - OPEN, here + OPEN, 9.6)
				elseif c.X > X2 - 2 and c.Z > 60 then
					local list = { p }
					for i = -1, 1 do -- three windows, one after the other in the piece that is left on that side
						local z = 67 + i * 8.5
						for _, q in list do
							local s, m = q.Size, q.CFrame.Position.Z
							local long = math.abs(q.CFrame.RightVector.Z) > 0.99 and s.X or s.Z
							if q.Parent and m - long / 2 < z - 3 and m + long / 2 > z + 3 and s.Y > 8 then
								for _, made in K.hole(q, "Z", z - 3.9, z + 3.9, 10.2, 1.5) do if not table.find(list, made) then table.insert(list, made) end end
								break
							end
						end
					end
				end
			end
		end
		K.hole(K.at(K.find("Q3_Edificios/Muros"), "Zoclo", here, 0.7, 51.94), "X", here - OPEN, here + OPEN, 9) -- (it ran on in front of the door)
		for _, p in a:GetChildren() do
			if p.Name == "Pared" or p.Name == "Techo" then K.paint(p, rgb(236, 240, 246)) elseif p.Name == "AcabadoInterior" then K.paint(p, WHITE) elseif p.Name == "Piso" then K.paint(p, rgb(238, 240, 244), M.Marble) end
		end
		K.paint(corner:FindFirstChild("Body"), rgb(236, 240, 246))
		K.paint(corner:FindFirstChild("Parapet"), BLUE)
		local m = K.model(corner, "Frente")
		-- front to the street
		K.box(m, "Marco", here - OPEN, here + OPEN, 9.2, 9.7, 51.8, 52.8, DARK)
		for _, x in { here - OPEN + 0.3, here - 3.9, here + 3.9, here + OPEN - 0.3 } do K.box(m, "Marco", x - 0.3, x + 0.3, 0.6, 9.3, 51.8, 52.8, DARK) end
		for s = -1, 1, 2 do
			local x1, x2 = math.min(here + s * 4.2, here + s * (OPEN - 0.6)), math.max(here + s * 4.2, here + s * (OPEN - 0.6))
			K.box(m, "Zocalo", x1, x2, 0.6, 1.5, 51.9, 52.7, DARK)
			K.box(m, "Vitrina", x1, x2, 1.5, 9.2, 52.1, 52.3, PALE, M.Glass, GLASS)
			K.box(m, "HojaPuerta", here + s * 3.6 - 0.08, here + s * 3.6 + 0.08, 0.7, 9.2, 52.9, 56.2, PALE, M.Glass, { CanCollide = false, Transparency = 0.6 })
			K.box(m, "Muro", math.min(here + s * OPEN, here + s * 14), math.max(here + s * OPEN, here + s * 14), 0.6, 1.9, 51.7, 52, BLUE)
			phone(m, CF.new(here + s * 6.15, 4, 53.1) * CF.Angles(math.rad(8), 0, 0), s + 3, 1.75)
			K.box(m, "RepisaVitrina", x1, x2, 1.5, 2.3, 52.7, 53.9, WHITE)
			K.box(m, "SoporteTelefono", here + s * 6.15 - 0.3, here + s * 6.15 + 0.3, 2.3, 2.9, 53, 53.4, WHITE, nil, OFF)
		end
		K.box(m, "Marquesina", X1 + 1, X2 + 0.2, 10.4, 10.85, 48.8, 52, BLUE, nil, { CastShadow = false })
		for i = -1, 1 do
			local l = K.box(m, "LuzMarquesina", here + i * 8 - 1.8, here + i * 8 + 1.8, 10.28, 10.4, 50, 50.7, WHITE, M.Neon)
			if i ~= 0 then K.light(l, 0.9, 15, rgb(230, 242, 255), true) end
		end
		local front = K.box(m, "Letrero", X1 + 1, X2 + 0.4, 11.4, 15.8, 51.1, 52, BLUE)
		K.sign(front, "Front", LETTERS, WHITE, { dots = 24, far = 700, side = 0.05, high = 0.16 })
		-- side to the plaza
		for i = -1, 1 do
			local z = 67 + i * 8.5
			K.box(m, "Vitrina", X2 - 0.6, X2 - 0.4, 1.5, 10.2, z - 3.9, z + 3.9, PALE, M.Glass, GLASS)
			for _, e in { { z - 3.9, z - 3.6 }, { z + 3.6, z + 3.9 } } do K.box(m, "Marco", X2 - 0.9, X2 + 0.2, 1.5, 10.2, e[1], e[2], DARK) end
			K.box(m, "Marco", X2 - 0.9, X2 + 0.2, 10, 10.4, z - 3.9, z + 3.9, DARK)
			K.box(m, "RepisaVitrina", X2 - 2.3, X2 - 1, 1.5, 2.3, z - 3.6, z + 3.6, WHITE)
			for k = -1, 1 do
				K.box(m, "SoporteTelefono", X2 - 1.9, X2 - 1.5, 2.3, 2.9, z + k * 2.3 - 0.3, z + k * 2.3 + 0.3, WHITE, nil, OFF)
				phone(m, CF.new(X2 - 1.5, 4.1, z + k * 2.3) * CF.Angles(0, -math.pi / 2, 0) * CF.Angles(math.rad(8), 0, 0), i * 3 + k + 6, 1.75)
			end
		end
		K.box(m, "Marquesina", X2, X2 + 3.2, 11.4, 11.85, 53, 81, BLUE, nil, { CastShadow = false })
		for _, z in { 59, 75 } do K.light(K.box(m, "LuzMarquesina", X2 + 1.2, X2 + 1.9, 11.28, 11.4, z - 2, z + 2, WHITE, M.Neon), 0.9, 15, rgb(230, 242, 255), true) end
		local side = K.box(m, "Letrero", X2, X2 + 0.9, 12.6, 18.2, 53, 81, BLUE)
		K.sign(side, "Right", LETTERS, WHITE, { dots = 24, far = 900, side = 0.05, high = 0.2 })
		-- inside
		local room = K.model(a, "Tienda")
		display(room, here - 5.4, 65.2, 9.6, 4, true, 1)
		display(room, here + 5.4, 65.2, 9.6, 4, true, 3)
		gear(room, CF.new(X1 + 1.1, 0.62, 66.5) * CF.Angles(0, -math.pi / 2, 0), 17.2)
		counter(room, CF.new(here - 4.6, 0.62, 76) * CF.Angles(0, 0, 0), 10, "CELL CONNECT")
		local wall = K.box(room, "LogoPared", here - 11, here + 1.8, 6.4, 9.2, 80.6, 80.8, BLUE)
		K.sign(wall, "Front", LETTERS, WHITE, { far = 90 })
		set(room, CF.new(here + 8.2, 0.62, 76.6) * CF.Angles(0, math.pi, 0))
		for _, z in { 60, 74 } do K.box(room, "LuzInterior", here - 9, here + 9, 12.8, 12.98, z - 0.5, z + 0.5, WHITE, M.Neon) end
	end
end
