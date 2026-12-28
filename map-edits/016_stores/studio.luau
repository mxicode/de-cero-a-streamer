--[[
  Texas gets a stream studio like the one in Sinaloa, in the store Celulares y Accesorios (Calle Arena): classes start in
  front of it (Pad_a_mentor). And the door of the one in Sinaloa opens: it was shut behind a painted shutter.
]]
return function(K, roblox)
	local V3, CF, rgb, M = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum.Material
	local RED, BLACK, WHITE, VIOLET, PINK, CYAN = rgb(214, 30, 40), rgb(20, 20, 26), rgb(250, 250, 252), rgb(140, 90, 255), rgb(255, 60, 170), rgb(70, 190, 255)
	local OFF = { CanCollide = false }

	-- 1. Texas
	local m = K.find("McAllen_v4/13_CalleArenaShops/Tienda_CELULARES Y ACCESORIOS")
	local room = m:FindFirstChild("Interior")
	assert(K.goneAll(room, { "Mostrador", "Cubierta", "Caja", "Pantalla", "Estante", "Producto", "Exhibidor", "Maceta", "Planta" }) > 20, "the store")
	K.gone(m:FindFirstChild("Letrero"))
	K.rename(m, "Tienda_STREAM STUDIO")
	K.business(m, "STREAM STUDIO", "studio", "McAllen")
	K.near(m)
	-- (the window went on in front of the door)
	local D1, D2, DOOR = 277.08, 282.08, 279.58
	K.hole(m:FindFirstChild("Vitrina"), "Z", D1, D2, 9)
	K.gone(K.at(m, "Parteluz", -270.22, 4.6, DOOR))
	for _, z in { D1, D2 } do K.box(m, "Parteluz", -270.37, -270.07, 1, 8.2, z - 0.17, z + 0.17, rgb(48, 40, 34), M.Metal) end
	K.paint(m:FindFirstChild("Toldo"), RED)
	for _, p in room:GetChildren() do
		if p.Name == "AcabadoInterior" then K.paint(p, rgb(34, 32, 44)) elseif p.Name == "Piso" then K.paint(p, rgb(50, 48, 60), M.Carpet) elseif p.Name == "Plafon" then K.paint(p, rgb(30, 28, 38)) end
	end
	local s = K.model(m, "Estudio")
	local board = K.box(s, "Letrero", -271.1, -270.5, 10.8, 14.4, 271.7, 293.7, BLACK)
	K.board(board, "Left", BLACK, { { "Punto", "●", RED, 0.03, 0.16, 0.13, 0.68 }, { "Nombre", "STREAM STUDIO", WHITE, 0.17, 0.14, 0.8, 0.72 } }, { dots = 24, far = 700 })
	for _, y in { { 10.66, 10.8 }, { 14.4, 14.54 } } do K.box(s, "LetreroLuz", -271.2, -270.9, y[1], y[2], 271.7, 293.7, RED, M.Neon) end
	-- a place to stream from. at: on the floor, looks from the chair to the screen
	local function place(at, c, i)
		K.part(s, "Escritorio", V3(5.2, 0.28, 2.5), at * CF.new(0, 2.8, 0), rgb(28, 28, 34), M.Wood)
		for k = -1, 1, 2 do K.part(s, "EscritorioPata", V3(0.3, 2.7, 2.2), at * CF.new(k * 2.4, 1.35, 0), BLACK, M.Metal) end
		K.part(s, "LuzEscritorio", V3(5.2, 0.1, 0.1), at * CF.new(0, 2.62, 1.26), c, M.Neon)
		for k = -1, 1, 2 do
			local screen = at * CF.new(k * 1.25, 3.95, -0.7) * CF.Angles(0, -k * 0.2, 0)
			K.part(s, "Monitor", V3(2.4, 1.5, 0.12), screen, BLACK, nil, OFF)
			K.part(s, "Pantalla", V3(2.24, 1.34, 0.05), screen * CF.new(0, 0, 0.08), k == 1 and c or rgb(40, 60, 120), M.Neon)
			K.part(s, "MonitorPie", V3(0.2, 0.6, 0.2), at * CF.new(k * 1.25, 3.1, -0.8), BLACK, M.Metal, OFF)
		end
		K.part(s, "Teclado", V3(1.5, 0.08, 0.5), at * CF.new(0, 2.98, 0.5), rgb(50, 52, 62), nil, OFF)
		K.part(s, "Microfono", V3(0.24, 0.6, 0.24), at * CF.new(-1.7, 3.7, 0.35), rgb(190, 194, 204), M.Metal, OFF)
		K.part(s, "Microfono", V3(0.08, 0.7, 0.08), at * CF.new(-1.7, 3.2, 0.35), BLACK, M.Metal, OFF)
		K.part(s, "SillaGamer", V3(1.9, 0.4, 1.9), at * CF.new(0, 1.75, 2.5), c, M.Fabric, OFF)
		K.part(s, "SillaGamer", V3(1.9, 3.2, 0.4), at * CF.new(0, 3.4, 3.4), BLACK, M.Fabric, OFF)
		K.part(s, "SillaGamer", V3(0.5, 3.2, 0.06), at * CF.new(0, 3.4, 3.62), c, M.Fabric, OFF)
		K.part(s, "SillaPata", V3(0.3, 1.5, 0.3), at * CF.new(0, 0.8, 2.5), rgb(120, 122, 130), M.Metal, OFF)
		-- foam on the wall behind it
		for a = -2, 2 do for b = 0, 1 do K.part(s, "Espuma", V3(1.05, 1.05, 0.14), at * CF.new(a * 1.12, 6.4 + b * 1.12, -1.52), (a + b + i) % 2 == 0 and rgb(52, 50, 66) or c:Lerp(rgb(30, 28, 40), 0.55), M.Fabric, OFF) end end
	end
	local C = { VIOLET, PINK, CYAN, rgb(80, 220, 130), rgb(255, 170, 40) }
	for i, x in { -264.4, -257.2, -250 } do place(CF.new(x, 0.65, 292) * CF.Angles(0, math.pi, 0), C[i], i) end -- south wall
	for i, x in { -262.6, -255.4 } do place(CF.new(x, 0.65, 273.4), C[i + 3], i) end -- north wall
	-- the stage: a wall of light, a sofa for two, lamps and cameras
	local wall = K.box(s, "Pantallota", -243.4, -243.15, 3.6, 11, 274.4, 291, rgb(20, 16, 40), nil, OFF)
	K.board(wall, "Left", rgb(24, 16, 54), { { "Vivo", "● EN VIVO", rgb(255, 60, 70), 0.05, 0.08, 0.9, 0.36 }, { "Lema", "DE CERO A STREAMER", WHITE, 0.05, 0.48, 0.9, 0.24 }, { "Lugar", "McALLEN", VIOLET, 0.05, 0.74, 0.9, 0.18 } }, { dots = 30, far = 120 })
	for _, z in { 274.2, 291.2 } do K.box(s, "NeonEscenario", -243.5, -243.2, 1, 11.2, z - 0.1, z + 0.1, PINK, M.Neon) end
	K.box(s, "Escenario", -249, -243.1, 0.62, 1.1, 275, 290.4, rgb(60, 44, 96), M.Carpet)
	K.box(s, "EscenarioLuz", -249.1, -249, 0.8, 0.95, 275, 290.4, VIOLET, M.Neon)
	K.box(s, "Sofa", -246.4, -244.1, 1.1, 2.5, 279.2, 286.2, RED, M.Fabric)
	K.box(s, "SofaRespaldo", -244.7, -243.9, 2.5, 4.4, 279.2, 286.2, RED, M.Fabric)
	for _, z in { 279, 286.4 } do K.box(s, "SofaBrazo", -246.4, -243.9, 1.1, 3.3, z - 0.3, z + 0.3, RED, M.Fabric) end
	for i, z in { 277, 288.4 } do -- soft boxes left and right, a camera in front
		K.round(s, "PieLuz", -248, 1.1, z, 5.6, 0.16, BLACK, M.Metal, OFF)
		K.part(s, "CajaDeLuz", V3(2.2, 2.2, 0.5), CF.lookAt(V3(-248, 7.4, z), V3(-245, 4, 282.7)), BLACK, nil, OFF)
		local l = K.part(s, "CajaDeLuz", V3(2, 2, 0.08), CF.lookAt(V3(-248, 7.4, z), V3(-245, 4, 282.7)) * CF.new(0, 0, -0.3), rgb(255, 248, 232), M.Neon)
		if i == 1 then K.light(l, 0.9, 18, rgb(255, 240, 220), true) end
	end
	K.round(s, "PieCamara", -251.4, 0.65, 282.7, 3.6, 0.18, BLACK, M.Metal, OFF)
	K.box(s, "Camara", -252.2, -250.8, 4.2, 5, 282.3, 283.1, rgb(36, 36, 42), nil, OFF)
	K.box(s, "Camara", -250.8, -250.2, 4.35, 4.85, 282.45, 282.95, rgb(60, 62, 70), M.Metal, OFF)
	K.ball(s, "CamaraLuz", -251.6, 5.1, 282.7, 0.2, RED, M.Neon)
	K.person(s, "Mentor", -266.4, 0.65, 286, 60, { shirt = VIOLET, pants = rgb(36, 36, 44), cap = BLACK, skin = rgb(206, 160, 120) })
	for _, z in { 276, 289.4 } do K.box(s, "NeonTecho", -266, -250, 12.8, 12.96, z - 0.12, z + 0.12, z < 280 and CYAN or PINK, M.Neon) end

	-- 2. Sinaloa: only the door
	local other = K.find("LosMochis_v4/1_Comercio/Tienda_ESTUDIO DE STREAM")
	assert(K.goneAll(other, { "Opening", "Cortina" }) == 2, "the shutter of the studio")
	local x = other:FindFirstChild("Body").CFrame.X
	K.hole(other:FindFirstChild("Stripe"), "X", x - 3.5, x + 3.5, 9)
	K.hole(K.at(K.find("Q3_Edificios/Muros"), "Zoclo", 400.85, 0.7, 51.94), "X", x - 3.5, x + 3.5, 9)
	K.near(other)
end
