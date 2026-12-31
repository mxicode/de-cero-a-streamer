--!native
-- Edit 018: arch, judges' tower, boards, winner's circle, walls and lamps around the track
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.Carril, roblox.Color3.fromRGB
	local Metal, Wood, Fabric, Font = Enum.Material.Metal, Enum.Material.WoodPlanks, Enum.Material.Fabric, Enum.Font
	local G = M.GROUND
	local line, mid = M.FINISH, (M.CROSS[1] + M.CROSS[2]) / 2
	local z1, z2 = M.RAIL[1], M.RAIL[2]
	local NOCOL = { CanCollide = false }

	-------------------------------------------------------------- the arch one comes in through
	local arch = K.model(B.place, "Arco")
	for i, x in { M.CROSS[1] - 2.3, M.CROSS[2] + 2.3 } do
		K.box(arch, "Pilar", x - 2.2, x + 2.2, 0, 14, 583.8, 588.2, C.stone, Enum.Material.Limestone)
		K.box(arch, "PilarPie", x - 2.6, x + 2.6, 0, 1.6, 583.4, 588.6, rgb(150, 132, 104), Enum.Material.Limestone)
		K.box(arch, "PilarTapa", x - 2.7, x + 2.7, 14, 14.8, 583.3, 588.7, C.lime, Enum.Material.Concrete)
		-- a horseshoe on each pillar, both sides
		for _, z in { 583.7, 588.3 } do
			for a = -130, 130, 26 do
				local r = math.rad(a)
				K.part(arch, "Herradura", V3(0.62, 0.42, 0.3), CF.new(x + 1.15 * math.sin(r), 8.6 - 1.35 * math.cos(r) * -1, z) * CF.Angles(0, 0, -r), rgb(70, 72, 78), Metal, NOCOL)
			end
		end
		local lamp = K.ball(arch, "Farolito", x, 15.6, 586, 1.7, rgb(255, 214, 140), Enum.Material.Neon)
		K.light(lamp, 1.4, 34, rgb(255, 206, 130), false)
	end
	for _, y in { 12.6, 19.6 } do K.box(arch, "Viga", M.CROSS[1] - 0.4, M.CROSS[2] + 0.4, y, y + 0.9, 585.3, 586.7, C.wood, Wood) end
	local board = K.box(arch, "Letrero", M.CROSS[1] + 0.4, M.CROSS[2] - 0.4, 13.5, 19.6, 585.6, 586.4, C.wood2, Wood)
	for _, s in { { "Front", "SOLO PASA QUIEN SABE" }, { "Back", "VUELVA PRONTO · AQUÍ NO VIO NADA" } } do
		K.board(board, s[1], C.wood2, {
			{ "Nombre", s[1] == "Front" and "CARRIL LOS MOCHIS" or "GRACIAS POR SU VISITA", rgb(255, 224, 140), 0.03, 0.10, 0.94, 0.52 },
			{ "Dice", s[2], rgb(250, 244, 228), 0.05, 0.64, 0.90, 0.24 },
		}, { font = Font.Bangers, far = 380, bright = 1.3 })
	end
	-- a golden horse on top
	local gold = { Cuerpo = C.gold, Patas = C.gold, Crin = rgb(200, 152, 46), Detalle = rgb(200, 152, 46) }
	K.box(arch, "Base", mid - 3.4, mid + 3.4, 20.5, 21.1, 584.9, 587.1, C.wood, Wood)
	local top = B.thing(arch, "Caballo1", CF.new(mid, 21.1, 586) * CF.Angles(0, math.rad(90), 0), gold)
	for _, p in top:GetChildren() do p.UsePartColor = true p.Material = Metal p.CastShadow = true end

	-------------------------------------------------------------- hard ground between arch, stands and rail
	local floor = K.model(B.place, "Andador")
	K.box(floor, "Camino", M.CROSS[1], M.CROSS[2], -0.3, 0.17, 584, z1 - 4, C.path, Enum.Material.Ground)
	K.box(floor, "Grava", M.CROSS[2], 366, -0.3, 0.15, 589, z1 - 1.4, C.gravel, Enum.Material.Pebble)
	K.box(floor, "Grava", 116, M.CROSS[1], -0.3, 0.15, 595, z1 - 1.4, C.gravel, Enum.Material.Pebble)

	-------------------------------------------------------------- the judges: on the line, with the camera for the photo finish
	local j = K.model(B.place, "Jueces")
	local x1, x2, a, b = line - 6.5, line + 6.5, 620, 633
	for _, x in { x1 + 0.5, x2 - 0.5 } do for _, z in { a + 0.5, b - 0.5 } do K.box(j, "Poste", x - 0.5, x + 0.5, 0, 24, z - 0.5, z + 0.5, C.white, Metal) end end
	for _, y in { 8.6, 16.2 } do
		K.box(j, "Piso", x1 - 1, x2 + 1, y, y + 0.6, a - 1, b + 1.6, C.wood, Wood)
		K.box(j, "Franja", x1 - 1.1, x2 + 1.1, y - 0.1, y + 0.7, b + 1.5, b + 1.9, C.green, nil, NOCOL)
	end
	-- the cabin: wall below, glass around
	for _, w in { { x1, x2, a, a + 0.5 }, { x1, x2, b - 0.5, b }, { x1, x1 + 0.5, a, b }, { x2 - 0.5, x2, a, b } } do
		K.box(j, "Muro", w[1], w[2], 9.2, 11.6, w[3], w[4], C.white, Wood)
		K.box(j, "Vidrio", w[1] + 0.1, w[2] - 0.1, 11.6, 14.8, w[3] + 0.1, w[4] - 0.1, rgb(120, 160, 180), Enum.Material.Glass, { Transparency = 0.45, CanCollide = false })
		K.box(j, "Muro", w[1], w[2], 14.8, 16.2, w[3], w[4], C.white, Wood)
	end
	for _, z in { b + 1.5, a - 0.9 } do -- the railing of the upper floor
		K.box(j, "Barandal", x1 - 1, x2 + 1, 19.2, 19.5, z - 0.12, z + 0.12, C.green, Metal, NOCOL)
		for i = 0, 5 do K.box(j, "Barandal", x1 - 1 + i * 3 - 0.1, x1 - 1 + i * 3 + 0.1, 16.8, 19.2, z - 0.1, z + 0.1, C.green, Metal, NOCOL) end
	end
	K.box(j, "Techo", x1 - 2.2, x2 + 2.2, 24, 24.5, a - 2, b + 3, C.green, Metal)
	K.box(j, "TechoFranja", x1 - 2.3, x2 + 2.3, 23.2, 24.1, b + 2.9, b + 3.1, C.white, nil, NOCOL)
	local sign = K.box(j, "Letrero", x1, x2, 14.9, 16.1, b, b + 0.3, C.green)
	K.sign(sign, "Back", "JUECES", C.white, { far = 300 })
	-- the camera looks down exactly along the line; it stands on the upper floor
	K.box(j, "CamaraPie", line - 0.75, line - 0.55, 16.8, 20.2, b - 0.2, b, C.black, Metal, NOCOL)
	K.box(j, "Camara", line - 1.35, line + 0.05, 20.0, 21.3, b - 1.6, b + 1.0, C.black, nil, NOCOL)
	K.round(j, "CamaraLente", line - 0.65, 20.3, b + 1.3, 0.7, 0.8, rgb(60, 80, 110), Enum.Material.Glass, NOCOL).CFrame = CF.new(line - 0.65, 20.65, b + 1.3) * CF.Angles(0, math.rad(90), 0)
	local photo = K.box(j, "Letrero", x1 + 1.5, x2 - 1.5, 21.6, 23.1, b + 1.4, b + 1.6, C.black)
	K.sign(photo, "Back", "FOTO FINISH", rgb(255, 214, 80), { far = 220 })
	-- the clock of the last race, on the cabin towards the track
	local clock = K.box(j, "Reloj", x1 + 0.6, x2 - 0.6, 9.4, 11.5, b + 0.05, b + 0.35, rgb(12, 12, 14))
	K.tag(clock, "CarrilTablero", { Que = "reloj" })
	K.sign(clock, "Back", "0.00", rgb(255, 80, 50), { font = Font.Michroma, far = 320, bright = 2, high = 0.1 }).Name = "Reloj"
	-- stairs behind
	for i = 0, 10 do K.box(j, "Escalon", x2 + 0.4, x2 + 3.0, 0.4 + i * 0.78, 0.7 + i * 0.78, a - 5 + i * 1.05, a - 3.8 + i * 1.05, C.steel, Enum.Material.DiamondPlate, { CanCollide = true }) end
	K.box(j, "EscalonPiso", x2 + 0.4, x2 + 3.0, 8.6, 9.2, a + 6, a + 9, C.steel, Enum.Material.DiamondPlate)
	-- two poles with the target on the other side of the track, the line between them and the camera
	local goal = K.model(B.place, "Meta")
	for _, z in { z1 - 1.8, z2 + 1.8 } do
		for k = 0, 6 do K.round(goal, "PosteMeta", line - 0.6, G + k * 1.9, z, 1.9, 0.9, k % 2 == 0 and C.red or C.white, nil, { CanCollide = k < 3 }) end
		local ring = K.part(goal, "Mira", V3(0.35, 3.6, 3.6), CF.new(line - 0.6, 15.2, z), C.red, nil, NOCOL) ring.Shape = Enum.PartType.Cylinder
		local dot = K.part(goal, "Mira", V3(0.45, 2.2, 2.2), CF.new(line - 0.6, 15.2, z), C.white, nil, NOCOL) dot.Shape = Enum.PartType.Cylinder
		local eye = K.part(goal, "Mira", V3(0.55, 0.9, 0.9), CF.new(line - 0.6, 15.2, z), C.red, nil, NOCOL) eye.Shape = Enum.PartType.Cylinder
	end
	-- META, high over the track: one rides under it
	local over = K.box(goal, "VigaMeta", line - 1.1, line - 0.1, 17.3, 17.9, z1 - 2.4, z2 + 2.4, C.steel, Enum.Material.DiamondPlate, NOCOL)
	for _, z in { z1 - 2.2, z2 + 2.2 } do K.box(goal, "PosteAlto", line - 1.1, line - 0.1, G, 20.6, z - 0.4, z + 0.4, C.steel, Metal) end
	local meta = K.box(goal, "LetreroMeta", line - 0.8, line - 0.4, 17.9, 21.4, z1 + 6, z2 - 6, C.red)
	K.sign(meta, "Right", "META", C.white, { far = 700, font = Font.Bangers, high = 0.04, bright = 1.5 })
	K.sign(meta, "Left", "CARRIL LOS MOCHIS", C.white, { far = 400, font = Font.Bangers, high = 0.12 })

	-------------------------------------------------------------- the boards: one in front of whoever comes in, one for the stands
	local function results(name, x, z, face, wide, up)
		up = up or 0
		local m = K.model(B.place, name)
		local east = face == "Right"
		local p = east and K.box(m, "Pantalla", x - 0.5, x + 0.5, 8 + up, 23 + up, z - wide / 2, z + wide / 2, rgb(12, 14, 18)) or K.box(m, "Pantalla", x - wide / 2, x + wide / 2, 8 + up, 23 + up, z - 0.5, z + 0.5, rgb(12, 14, 18))
		for _, k in { -1, 1 } do
			local off = k * (wide / 2 - 2)
			if east then K.box(m, "PostePantalla", x - 1.6, x - 0.5, 0, 23.6 + up, z + off - 0.6, z + off + 0.6, C.steel, Metal) else K.box(m, "PostePantalla", x + off - 0.6, x + off + 0.6, 0, 23.6 + up, z + 0.5, z + 1.6, C.steel, Metal) end
		end
		local frame = { { 22.9 + up, 23.6 + up }, { 7.4 + up, 8.1 + up } }
		for _, f in frame do if east then K.box(m, "Marco", x - 0.6, x + 0.62, f[1], f[2], z - wide / 2 - 0.3, z + wide / 2 + 0.3, C.green, Metal, NOCOL) else K.box(m, "Marco", x - wide / 2 - 0.3, x + wide / 2 + 0.3, f[1], f[2], z - 0.62, z + 0.6, C.green, Metal, NOCOL) end end
		K.board(p, face, rgb(12, 14, 18), {
			{ "Titulo", "CARRIL LOS MOCHIS · 200 VARAS", rgb(255, 214, 80), 0.03, 0.04, 0.94, 0.14 },
			{ "Reloj", "0.00", rgb(255, 84, 52), 0.03, 0.19, 0.94, 0.24 },
			{ "Lista", "¿QUIÉN SE AVIENTA?\nMÉTETE A UN CAJÓN", rgb(235, 240, 245), 0.05, 0.46, 0.90, 0.36 },
			{ "Record", "RÉCORD DEL CARRIL: —", rgb(120, 230, 140), 0.03, 0.85, 0.94, 0.11 },
		}, { font = Font.GothamBold, far = 760, bright = 1.6, dots = 20 })
		K.tag(p, "CarrilTablero", { Que = "todo" })
		return m
	end
	results("TableroPoniente", 61, (z1 + z2) / 2, "Right", 34, 4.6)
	results("TableroGradas", 292, 738, "Front", 34)

	-------------------------------------------------------------- the winner's circle
	local w = K.model(B.place, "Circulo_Ganadores")
	local cx, cz = 143, 616
	K.round(w, "Tapete", cx, 0.12, cz, 0.12, 33, rgb(24, 110, 60), Enum.Material.Grass, { CanCollide = false })
	K.round(w, "TapeteCentro", cx, 0.14, cz, 0.12, 20, C.red, Fabric, { CanCollide = false })
	-- a horseshoe of flowers, open to the east where one rides in
	local colors = { rgb(214, 36, 44), rgb(250, 246, 240), rgb(236, 90, 150), rgb(250, 200, 40) }
	for i = 0, 26 do
		local r = math.rad(38 + i * 284 / 26)
		local x, z = cx + 17.6 * math.cos(r), cz + 17.6 * math.sin(r)
		K.part(w, "Seto", V3(4.4, 1.5, 1.6), CF.new(x, 0.85, z) * CF.Angles(0, -r + math.pi / 2, 0), C.hedge, Enum.Material.LeafyGrass)
		K.ball(w, "Flor", x, 1.75, z, 1.15, colors[i % 4 + 1], Fabric, NOCOL)
	end
	-- the wall behind the photo
	local wall = K.box(w, "Mampara", cx - 16, cx + 16, 0.2, 10.4, 595.6, 596.3, C.white)
	K.board(wall, "Back", C.white, {
		{ "Nombre", "CÍRCULO DE GANADORES", C.green, 0.03, 0.06, 0.94, 0.26 },
		{ "Raya", "CARRIL LOS MOCHIS · 200 VARAS · CARRIL LOS MOCHIS", C.red, 0.03, 0.36, 0.94, 0.12 },
		{ "Raya2", "AQUÍ GANAN LOS CABALLOS, NO LOS HABLADORES", rgb(60, 60, 64), 0.03, 0.52, 0.94, 0.12 },
		{ "Raya3", "CARRIL LOS MOCHIS · 200 VARAS · CARRIL LOS MOCHIS", C.red, 0.03, 0.68, 0.94, 0.12 },
	}, { font = Font.Bangers, far = 260 })
	for _, x in { cx - 16, cx + 16 } do K.box(w, "MamparaPoste", x - 0.4, x + 0.4, 0, 11, 595.4, 596.5, C.green, Metal) end
	for i, q in { { 0, 2.4, "1", C.gold }, { -3.4, 1.7, "2", rgb(206, 208, 214) }, { 3.4, 1.2, "3", rgb(176, 112, 60) } } do
		local p = K.box(w, "Podio", cx + q[1] - 1.7, cx + q[1] + 1.7, 0.2, 0.2 + q[2], 598.2, 601.4, C.white)
		K.sign(p, "Back", q[3], q[4], { far = 120 })
	end
	K.tag(w, "CarrilGanador", { Centro = V3(cx, G, cz) })

	-------------------------------------------------------------- walls. Sheet metal around the land, painted walls along the track
	local fence = K.model(B.place, "Cercas")
	local sheets = { C.sheet, C.sheet2, C.sheet, C.rust, C.sheet, C.sheet2 }
	local function sheet(xa, za, xb, zb) -- a row of corrugated sheets, not all of them straight
		local from, to = V3(xa, 0, za), V3(xb, 0, zb)
		local long = (to - from).Magnitude
		local n = math.max(1, math.round(long / 12))
		for i = 0, n - 1 do
			local at = CF.lookAt(from:Lerp(to, (i + 0.5) / n), to) * CF.Angles(0, math.rad(90), 0)
			local high = 9 + 1.4 * B.chance()
			K.part(fence, "Lamina", V3(long / n + 0.1, high, 0.25), at * CF.new(0, high / 2 - 0.1, 0) * CF.Angles(math.rad(1.6 * B.chance() - 0.8), 0, math.rad(1.4 * B.chance() - 0.7)), B.pick(sheets), Enum.Material.CorrodedMetal, { CanCollide = true, CastShadow = true })
			K.part(fence, "PosteLamina", V3(0.4, 9.6, 0.4), CF.new(from:Lerp(to, i / n)) * CF.new(0, 4.8, 0), C.wood2, Wood)
		end
	end
	sheet(290.5, 588, 884, 588) sheet(57, 589, 57, 742) sheet(57.5, 588, 80, 588)
	-- painted walls: whitewash, a stripe below, big letters. Nothing with a phone number or a price
	local says = {
		{ 392, "GRAN CARRERA PAREJA\n200 VARAS", C.red, rgb(250, 238, 200) }, { 444, "SE RENTA CARRIL\nCARRERAS · BODAS · XV AÑOS", rgb(24, 60, 140), rgb(248, 246, 236) },
		{ 496, "HERRAJES DON BETO\nMIENTRAS USTED ESPERA", rgb(20, 20, 22), rgb(250, 206, 60) }, { 548, "BOTAS EL CHARRO", rgb(255, 240, 200), rgb(128, 40, 30) },
		{ 600, "LA FOTO ES LA FOTO\nNO SE ACEPTAN LLORONES", rgb(180, 20, 40), rgb(248, 246, 236) }, { 652, "BANDA EN VIVO\nTACOS · ELOTES · AGUAS FRESCAS", rgb(255, 248, 226), rgb(20, 104, 66) },
		{ 704, "EL QUE SE RAJA\nPIERDE", rgb(250, 214, 60), rgb(30, 30, 34) }, { 756, "PROHIBIDO GRABAR\n(SI VAS A GRABAR, ETIQUETA)", rgb(190, 20, 24), rgb(248, 246, 236) },
	}
	for _, s in says do
		local x = s[1]
		local p = K.box(fence, "Barda", x - 21, x + 21, 0, 7.4, 633.6, 634.4, s[4], Enum.Material.Concrete)
		K.box(fence, "BardaPie", x - 21.02, x + 21.02, 0, 1.0, 633.5, 634.5, rgb(120, 40, 34), Enum.Material.Concrete, NOCOL)
		K.box(fence, "BardaTapa", x - 21.2, x + 21.2, 7.4, 7.8, 633.4, 634.6, rgb(176, 160, 140), Enum.Material.Concrete, NOCOL)
		K.sign(p, "Back", s[2], s[3], { font = Font.LuckiestGuy, far = 260, lit = true, bright = 1, high = 0.18, side = 0.03 })
	end

	-------------------------------------------------------------- the big lamps
	local lights = K.model(B.place, "Torres_Luz")
	for i, x in { 172, 226, 296, 366, 470, 574, 678, 782, 848 } do
		local z = 636.8
		local over = 1
		if x == 296 then z = 617.5 elseif x == 848 then z, over = 735.4, -1 end -- the last one stands behind the gate's yard and looks north
		K.round(lights, "PosteLuz", x, 0, z, 27, 0.9, C.steel, Metal)
		K.box(lights, "Cruceta", x - 4.4, x + 4.4, 26.6, 27.1, z - 0.25, z + 0.25, C.steel, Metal, NOCOL)
		for k = 0, 3 do
			local at = CF.new(x - 3.6 + k * 2.4, 27.9, z + 0.4 * over) * CF.Angles(0, over < 0 and math.pi or 0, 0) * CF.Angles(math.rad(-38), 0, 0)
			K.part(lights, "CajaLuz", V3(2.0, 1.5, 0.7), at, C.black, Metal, NOCOL)
			K.part(lights, "Reflector", V3(1.75, 1.25, 0.12), at * CF.new(0, 0, 0.38), rgb(255, 250, 230), Enum.Material.Neon, NOCOL)
		end
		local bulb = K.part(lights, "FocoTorre", V3(0.4, 0.4, 0.4), CF.new(x, 26, z + 3 * over) * CF.Angles(math.rad(-32 * over), 0, 0), C.steel, nil, { Transparency = 1, CanCollide = false, CastShadow = false })
		local l = roblox.Instance.new("SpotLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Bottom, 130, 60, 2.2, rgb(255, 246, 224), false
		l.Parent = bulb
	end
end
