--!native
-- Edit 019: the tower at the line, made of two shipping containers; El Bujías in front of it, who puts one on the line; the winner's photo
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.M, roblox.Color3.fromRGB
	local Metal, Wood, Fabric, Neon, Font = Enum.Material.Metal, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Material.Neon, Enum.Font
	local Plate = Enum.Material.DiamondPlate
	local NOCOL = B.NOCOL

	-------------------------------------------------------------- two containers, one on the other
	local t = K.model(B.place, "Torre")
	local x1, x2, z1, z2, G = 434, 454, 508, 516.2, 0.2
	local cx, cz = (x1 + x2) / 2, (z1 + z2) / 2
	local function box(y, paint, frame, dx)
		local at = CF.new(cx + (dx or 0), y, cz) * CF.Angles(0, math.pi / 2, 0)
		for _, p in B.thing(t, "Contenedor", at, { Lamina = paint, Marco = frame }, { 8.2, 8.4, 20 }):GetChildren() do if p.Name ~= "Cuerpo" then p.Material = Metal p.CastShadow = true end end
	end
	local DX, H1, H2 = 2.6, G + 8.4, G + 16.8 -- the upper one sticks out towards the line
	box(G, rgb(22, 74, 150), rgb(16, 56, 118)) box(H1, rgb(214, 74, 28), rgb(170, 52, 20), DX)
	local u1, u2 = x1 + DX, x2 + DX
	-- a beam under the part that sticks out
	for _, z in { z1 + 0.5, z2 - 0.5 } do K.round(t, "Columna", u2 - 0.5, G, z, 8.4, 0.6, C.steel, Metal) end
	-- the cabin of the timekeepers: one long window over the line, and one to the side where the race goes
	K.box(t, "Marco", u1 + 2.6, u2 - 0.5, H1 + 2.9, H1 + 7.3, z1 - 0.22, z1 + 0.1, C.black, Metal, NOCOL)
	K.box(t, "Cristal", u1 + 2.9, u2 - 0.8, H1 + 3.2, H1 + 7.0, z1 - 0.3, z1 - 0.2, rgb(110, 160, 190), nil, { Reflectance = 0.2, CanCollide = false })
	for i = 1, 2 do K.box(t, "Marco", u1 + 2.9 + i * 4.6, u1 + 3.1 + i * 4.6, H1 + 3.2, H1 + 7.0, z1 - 0.36, z1 - 0.2, C.black, Metal, NOCOL) end
	K.box(t, "Marco", u2 - 0.1, u2 + 0.22, H1 + 2.9, H1 + 7.3, z1 + 0.6, z2 - 0.8, C.black, Metal, NOCOL)
	K.box(t, "Cristal", u2 + 0.2, u2 + 0.3, H1 + 3.2, H1 + 7.0, z1 + 0.9, z2 - 1.1, rgb(110, 160, 190), nil, { Reflectance = 0.2, CanCollide = false })
	K.box(t, "LuzLinea", u1 + 0.3, u2 - 0.3, H1 + 0.5, H1 + 0.66, z1 - 0.16, z1 - 0.02, rgb(255, 210, 60), Neon, NOCOL)
	local name = K.box(t, "Letrero", u1 + 0.8, u2 - 0.8, H1 + 0.9, H1 + 2.7, z1 - 0.3, z1 - 0.05, C.black)
	K.sign(name, "Front", "TORRE DE CONTROL", rgb(255, 214, 70), { far = 320, font = Font.GothamBlack })
	-- on the blue one, towards the lanes: who is next (every phone writes its own)
	local next = K.box(t, "TableroRetador", x1 + 1.2, x2 - 1.0, G + 1.1, G + 7.5, z1 - 0.34, z1 - 0.06, rgb(14, 16, 22))
	K.box(t, "TableroMarco", x1 + 0.9, x2 - 0.7, G + 0.8, G + 7.8, z1 - 0.2, z1 + 0.02, C.yellow, Metal, NOCOL)
	K.board(next, "Front", rgb(14, 16, 22), {
		{ "Titulo", "TU SIGUIENTE RETADOR", rgb(255, 214, 80), 0.04, 0.05, 0.92, 0.15 }, { "Nombre", "LA PULGA", C.white, 0.04, 0.22, 0.92, 0.32 },
		{ "Piloto", B.up(M.RIVALS[1].rider), rgb(190, 200, 210), 0.04, 0.55, 0.92, 0.14 }, { "Tiempo", string.format("%.1f s · $%d", M.RIVALS[1].time, M.RIVALS[1].prize), rgb(120, 230, 140), 0.04, 0.72, 0.92, 0.22 },
	}, { font = Font.GothamBlack, far = 220, bright = 1.4 })
	K.tag(next, "ArranconesPizarra", { Que = "retador" })

	-------------------------------------------------------------- the roof: the voice of the strip, cameras, a big loudspeaker to each side
	local R = H2
	local e0 = 437.4 -- here the stairs arrive
	K.box(t, "Azotea", u1 - 0.2, u2 + 0.2, R, R + 0.25, z1 - 0.2, z2 + 0.2, C.dark, Plate, { CanCollide = true })
	local r = R + 0.25
	local function rail(a, b)
		local mid, long = (a + b) / 2, (b - a).Magnitude
		for _, y in { 1.7, 3.3 } do K.part(t, "BarandalTorre", V3(0.16, 0.16, long), CF.new(mid + V3(0, y, 0), b + V3(0, y, 0)), C.yellow, Metal, NOCOL) end
		local k = math.max(1, math.floor(long / 4.8 + 0.5))
		for i = 0, k do K.part(t, "BarandalTorre", V3(0.18, 3.4, 0.18), CF.new(a:Lerp(b, i / k) + V3(0, 1.7, 0)), C.yellow, Metal, NOCOL) end
		K.part(t, "BarandalMuro", V3(0.3, 3.6, long), CF.new(mid + V3(0, 1.8, 0), b + V3(0, 1.8, 0)), C.yellow, nil, { Transparency = 1, CastShadow = false, CanCollide = true, CanQuery = false })
	end
	rail(V3(u1, r, z1), V3(u2, r, z1)) rail(V3(u2, r, z1), V3(u2, r, z2)) rail(V3(e0, r, z2), V3(u2, r, z2)) rail(V3(u1, r, z1), V3(u1, r, z2))
	B.tent(t, (u1 + u2) / 2 + 2.6, cz, 11, 7.6, 7.4, C.red, r, C.white)
	local desk = (u1 + u2) / 2 + 2
	K.box(t, "Mesa", desk - 3.2, desk + 3.2, r, r + 2.8, z1 + 1.3, z1 + 2.7, C.black, Wood)
	for i = 0, 1 do K.box(t, "Pantalla", desk - 2.6 + i * 2.2, desk - 1.0 + i * 2.2, r + 2.9, r + 4.0, z1 + 1.8, z1 + 1.95, C.dark, nil, NOCOL) end
	B.person(t, "Locutor", B.at(desk + 0.6, z1 + 4.0, -24, r), C.yellow) B.person(t, "Ella3", B.at(desk - 2.6, z1 + 4.3, 12, r), C.violet)
	B.thing(t, "Camara", B.at(u2 - 1.6, z1 + 1.6, -58, r)) B.person(t, "Graba", B.at(u2 - 3.2, z1 + 3.2, -50, r), C.black)
	for _, q in { { u1 + 1.6, z1 + 1.5, 40 }, { u2 - 1.4, z2 - 1.5, 200 } } do B.thing(t, "Bocina", B.at(q[1], q[2], q[3], r)) end
	local radio = K.box(t, "Letrero", u1 + 1, u2 - 1, r + 8.9, r + 12.2, cz - 0.15, cz + 0.15, rgb(90, 40, 170))
	for _, x in { u1 + 1.6, u2 - 1.6 } do K.round(t, "PosteLetrero", x, r, cz + 0.3, 12.2, 0.4, C.steel, Metal, NOCOL) end
	for _, face in { "Front", "Back" } do K.sign(radio, face, "📻 RADIO LA PONCHADA 98.9", rgb(255, 230, 90), { far = 380, font = Font.Bangers, high = 0.14 }) end
	K.round(t, "Antena", u1 + 1.2, r, z2 - 1.2, 17, 0.2, C.steel, Metal, NOCOL)
	K.ball(t, "Foco", u1 + 1.2, r + 17.2, z2 - 1.2, 0.7, rgb(255, 40, 40), Neon, NOCOL)

	-------------------------------------------------------------- stairs at the back: up along the container, back beside it, so nobody bumps their head
	local s1, s2, s3, s4 = z2 + 0.15, z2 + 3.25, z2 + 3.55, z2 + 6.65
	local RUN, RISE = 1.15, 8.4 / 11
	local function flight(from, dir, y, a, b) -- 11 steps
		for i = 0, 10 do
			local x = from + dir * i * RUN
			K.box(t, "Escalon", math.min(x, x + dir * 1.25), math.max(x, x + dir * 1.25), y + (i + 1) * RISE - 0.3, y + (i + 1) * RISE, a, b, C.steel, Plate, { CanCollide = true })
		end
	end
	local function hand(ax, ay, bx, by, z) -- a handrail with its posts
		local a, b = V3(ax, ay + 3.3, z), V3(bx, by + 3.3, z)
		local long = (b - a).Magnitude
		if long > 0.1 then K.part(t, "Pasamanos", V3(0.18, 0.18, long), CF.new((a + b) / 2, b), C.yellow, Metal, NOCOL) end -- (or else only a post)
		local k = long > 0.1 and math.max(1, math.floor(long / 4.4 + 0.5)) or 0
		for i = 0, k do local q = a:Lerp(b, k > 0 and i / k or 0) K.box(t, "Pasamanos", q.X - 0.09, q.X + 0.09, q.Y - 3.3, q.Y, z - 0.09, z + 0.09, C.yellow, Metal, NOCOL) end
	end
	local e1, e2 = 436.2, 436.2 + 11 * RUN -- where the lower flight begins and ends
	flight(e1, 1, G, s1, s2) flight(e2, -1, H1, s3, s4)
	K.box(t, "Descanso", e2, e2 + 4, H1 - 0.3, H1, s1, s4, C.steel, Plate, { CanCollide = true }) -- between the two
	K.box(t, "Descanso", u1 - 0.2, e1 + 0.1, H2 - 0.05, H2 + 0.25, z2 + 0.1, s4, C.steel, Plate, { CanCollide = true })
	K.box(t, "Descanso", u1 - 3.0, u1 - 0.2, H2 - 0.05, H2 + 0.25, z2 - 0.2, s4, C.steel, Plate, { CanCollide = true })
	for _, q in { { e2 + 3.8, s4, H1 }, { e2 + 3.8, s1 + 0.2, H1 }, { u1 - 2.8, s4, H2 }, { u1 - 2.8, s1 + 0.2, H2 } } do K.box(t, "Columna", q[1] - 0.2, q[1] + 0.2, G, q[3], q[2] - 0.2, q[2] + 0.2, C.steel, Metal) end
	hand(e1, G, e2, H1, s2 + 0.15) hand(e2, H1, e1, H2, s4) -- (the one between the flights belongs to both)
	hand(e2 + 3.9, H1, e2 + 3.9, H1, s1 + 0.1)
	for _, q in { { V3(e2, H1, s4), V3(e2 + 3.9, H1, s4) }, { V3(e2 + 3.9, H1, s1), V3(e2 + 3.9, H1, s4) }, { V3(u1 - 2.9, H2 + 0.25, s4), V3(e1, H2 + 0.25, s4) }, { V3(u1 - 2.9, H2 + 0.25, z2 - 0.2), V3(u1 - 2.9, H2 + 0.25, s4) }, { V3(u1 - 2.9, H2 + 0.25, z2 - 0.2), V3(u1 - 0.2, H2 + 0.25, z2 - 0.2) } } do
		local a, b = q[1], q[2]
		for _, y in { 1.7, 3.3 } do K.part(t, "Pasamanos", V3(0.16, 0.16, (b - a).Magnitude), CF.new((a + b) / 2 + V3(0, y, 0), b + V3(0, y, 0)), C.yellow, Metal, NOCOL) end
		for _, e in { a, b } do K.box(t, "Pasamanos", e.X - 0.09, e.X + 0.09, e.Y, e.Y + 3.4, e.Z - 0.09, e.Z + 0.09, C.yellow, Metal, NOCOL) end
		K.part(t, "BarandalMuro", V3(0.3, 3.6, (b - a).Magnitude), CF.new((a + b) / 2 + V3(0, 1.8, 0), b + V3(0, 1.8, 0)), C.yellow, nil, { Transparency = 1, CastShadow = false, CanCollide = true, CanQuery = false })
	end
	local up = K.box(t, "Letrero", 448.6, 453.4, G + 3.0, G + 5.4, z2 + 0.02, z2 + 0.14, C.yellow) K.sign(up, "Back", "SUBE A VER ▲", C.black, { far = 110, font = Font.LuckiestGuy })

	-------------------------------------------------------------- El Bujías
	local d = K.model(B.place, "Inscripciones")
	local list = K.box(d, "TableroRetadores", x1 - 0.34, x1 - 0.06, G + 0.9, G + 7.9, z1 + 0.3, z2 - 0.3, rgb(20, 24, 32))
	local rows = { { "Titulo", "¿CON QUIÉN TE AVIENTAS?", rgb(255, 214, 80), 0.04, 0.02, 0.92, 0.11 } }
	for i, q in M.RIVALS do table.insert(rows, { "Fila" .. i, string.format("%d · %s · %.1f s", i, q.star and "LA ESTRELLA" or B.up(q.name), q.time), C.white, 0.05, 0.15 + (i - 1) * 0.105, 0.90, 0.088, true }) end
	table.insert(rows, { "Abajo", "GANA LA PRIMERA DEFENSA", rgb(190, 200, 210), 0.04, 0.90, 0.92, 0.07 })
	K.board(list, "Left", rgb(20, 24, 32), rows, { font = Font.GothamBold, far = 150, bright = 1.25 })
	K.tag(list, "ArranconesPizarra", { Que = "retadores" })
	local title = K.box(d, "Letrero", x1 - 0.5, x1 - 0.1, H1 + 0.3, H1 + 2.9, z1 - 0.6, z2 + 3.2, C.yellow)
	K.sign(title, "Left", "INSCRIPCIONES CON EL BUJÍAS", C.black, { far = 280, font = Font.Bangers, high = 0.06, side = 0.02 })
	K.box(d, "Mesa", 428.2, 431.8, 0, 3.0, 508.8, 510.6, C.wood, Wood) K.box(d, "Mantel", 428.0, 432.0, 3.0, 3.1, 508.6, 510.8, C.red, Fabric)
	for i, q in { { 428.9, 509.3, 12 }, { 429.9, 510.1, -8 }, { 430.9, 509.4, 20 } } do K.part(d, "Papeles", V3(0.9, 0.06 + i * 0.03, 1.2), B.at(q[1], q[2], q[3], 3.15), C.white, nil, NOCOL) end
	local boss = B.person(d, "Bujias", B.at(M.BUJIAS[1], M.BUJIAS[2], 72, 0), rgb(52, 62, 84))
	K.tag(boss:FindFirstChild("Camisa"), "ArranconesBujias", {})
	B.sits(d, "Laptop", 430.6, 506.6, 150, rgb(40, 40, 46), C.red)
	B.thing(d, "Extintor", B.at(427.2, 511.2, 0)) B.thing(d, "Generador", B.at(421, 520.4, 20), nil, { 3.6, 2.6, 2 })
	K.box(d, "Alfombra", 424.4, 433.6, -0.1, 0.12, 511.4, 518.6, C.mat, Fabric, NOCOL)

	-------------------------------------------------------------- the photo of the winner: a checkered floor, a wall, a podium, two photographers
	local f = K.model(B.place, "Foto_Ganador")
	local p1, p2, q1, q2 = M.PAD[1], M.PAD[2], M.PAD[3], M.PAD[4]
	K.box(f, "Piso", p1, p2, -0.2, 0.14, q1, q2, C.white, nil, { CanCollide = true })
	local nx, nz = 6, 10
	local wx, wz = (p2 - p1) / nx, (q2 - q1) / nz
	for i = 0, nx - 1 do for j = 0, nz - 1 do if (i + j) % 2 == 0 then K.box(f, "Cuadro", p1 + i * wx, p1 + (i + 1) * wx, -0.1, 0.17, q1 + j * wz, q1 + (j + 1) * wz, C.black, nil, { CanCollide = false, CanQuery = false }) end end end
	local back = K.box(f, "Lona", p1 - 0.9, p1 - 0.55, 1.0, 13.2, q1 - 0.4, q2 + 0.4, rgb(16, 18, 24))
	for _, z in { q1, (q1 + q2) / 2, q2 } do K.box(f, "PosteLona", p1 - 1.3, p1 - 0.9, 0, 13.6, z - 0.25, z + 0.25, C.steel, Metal) end
	K.box(f, "LuzLinea", p1 - 0.56, p1 - 0.4, 13.2, 13.36, q1 - 0.4, q2 + 0.4, rgb(255, 214, 70), Neon, NOCOL)
	K.board(back, "Right", rgb(16, 18, 24), {
		{ "Arriba", "ARRANCONES LOS MOCHIS", rgb(255, 255, 255), 0.03, 0.06, 0.94, 0.20 }, { "Nombre", "🏆 EL MÁS RÁPIDO DE HOY", rgb(255, 214, 70), 0.03, 0.27, 0.94, 0.32 },
		{ "Raya2", "TALLER EL TUERCAS · MOFLES EL RONCO · LLANTERA LA GÜERA", rgb(160, 168, 180), 0.03, 0.66, 0.94, 0.10 }, { "Marcas", "RADIO LA PONCHADA 98.9 · TACOS EL PARIENTE", rgb(160, 168, 180), 0.03, 0.80, 0.94, 0.10 },
	}, { font = Font.Bangers, far = 300, bright = 1.3 })
	K.tag(back, "ArranconesGanador", {}) -- (the server writes the winner's name on it)
	-- (everything along the fence: the rivals come down x 420 to 426 and the star's tail reaches to x 413 in lane 3, z 475 to 483)
	local px, pz = 414.4, q2 + 12.6
	for _, q in { { 0, 3.0, C.gold, "1" }, { 3.4, 2.1, rgb(196, 200, 206), "2" }, { -3.4, 1.4, rgb(176, 112, 62), "3" } } do
		local p = K.box(f, "Podio", px - 1.7, px + 1.7, 0, q[2], pz + q[1] - 1.7, pz + q[1] + 1.7, q[3]) K.sign(p, "Right", q[4], C.white, { far = 90 })
	end
	B.thing(f, "Trofeo", B.at(px, pz, -90, 3.0))
	B.person(f, "Foto", B.at(417.6, q2 + 5.9, -12), rgb(120, 116, 92)) B.person(f, "Selfie", B.at(414.5, q2 + 5.7, -19), nil, 0.5) B.person(f, "Porra", B.at(417.9, q2 + 9.4, -10), C.green, 0.9)
	B.person(f, "Ella1", B.at(414.4, q2 + 20.0, -50), nil, 0.9) B.person(f, "Hombros", B.at(417.8, q2 + 19.4, -62), nil, 0.35)
	local say = B.board(f, 413.0, 445.4, -90, 2.4, 5.2, 5.6, C.yellow, "¿GANASTE? ¡FOTO AQUÍ!", C.black, { far = 130, font = Font.LuckiestGuy, over = 0 })
	say.Name = "LetreroFoto"
end
