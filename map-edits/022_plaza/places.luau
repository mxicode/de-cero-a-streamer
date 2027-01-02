--[[
  Everything of the plaza in its place (layout approved 2027-01-02, measures: drawing/parts.py and src/shared/Plaza.luau).
]]
return function(X)
	local K, map, roblox, D, P = X.K, X.map, X.roblox, X.D, X.Plaza
	local V3, CF, rgb, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum
	local M = Enum.Material
	local pi = math.pi
	local L = require("./lugares")
	local FLOOR, HERE, put = P.FLOOR, X.HERE, X.put
	local function at(x, z, yaw, y) return CF.new(x, y or FLOOR, z) * CF.Angles(0, yaw or 0, 0) end
	local plaza = roblox.Instance.new("Folder")
	plaza.Name = "2_Plazuela"
	plaza.Parent = K.find("LosMochis_v4")
	X.plaza = plaza
	local function group(name) local f = roblox.Instance.new("Folder") f.Name = name f.Parent = plaza return f end
	local WARM = rgb(255, 214, 150)
	local night = function(p, bright, range, color) return K.light(p, bright, range, color or WARM, false) end

	-- what moves, rings or shines on every phone by itself (src/shared/Plazuela/Ambiente): found by this tag and its name
	local function alive(m, names) for _, n in names do K.tag(assert(m:FindFirstChild(n), "no " .. n), "PlazaViva") end end
	-- a board somebody's phone writes on (src/shared/Plazuela/Tablero)
	local function board(parent, name, size, cf, color, list)
		K.tag(K.part(parent, name, size, cf, color, nil, { CanCollide = false }), "PlazaViva", { Lista = list })
	end

	-- the floor and the gardens
	put(plaza, "Piso", HERE)
	local beds = group("Jardines")
	local lawns = {}
	for i = 1, 13 do
		local m = put(beds, "Jardin" .. i, HERE)
		table.insert(lawns, m.Pasto)
	end
	local LAWN = lawns[1].CFrame.Y + lawns[1].Size.Y / 2

	-- trees: laureles de la India and tabachines in the beds, cut laurels around the kiosko, palms along two sides
	local trees = group("Arboles")
	for i, t in L.trees do
		local turn, s = D.chance() * 2 * pi, 0.9 + 0.16 * D.chance()
		local tabachin = (i - 1) % 5 == 1 or (i - 1) % 5 == 3
		local near = math.sqrt((t[1] - P.KIOSKO.x) ^ 2 + (t[2] - P.KIOSKO.z) ^ 2) < 52 -- around the kiosko they are cut
		put(trees, near and "Laurel4" or tabachin and D.pick({ "Tabachin1", "Tabachin2" }) or "Laurel" .. (i % 3 + 1), at(t[1], t[2], turn, LAWN - 0.1), { scale = near and 1 or s })
	end
	local SOIL = rgb(96, 74, 54)
	local function palm(x, z)
		put(trees, "Palma" .. D.pick({ 1, 2, 3 }), at(x, z, D.chance() * 6), { scale = 0.92 + 0.14 * D.chance() })
		K.round(trees, "Tierra", x, FLOOR - 0.02, z, 0.09, 4.2, SOIL, M.Ground, { CanCollide = false })
	end
	for x = 560, 800, 24 do if math.abs(x - 670) > 20 then palm(x, 58) end end
	for z = 70, 346, 23 do if math.abs(z - 172) > 15 then palm(794, z) end end

	-- benches one can sit on, lamps, bins
	local SEAT = { Class = "Seat", Transparency = 1, CanCollide = false, CanTouch = true, CanQuery = false, CastShadow = false }
	local function seat(parent, cf) return K.part(parent, "Asiento", V3(1.7, 0.2, 1.1), cf, rgb(255, 255, 255), nil, SEAT) end
	local benches = group("Bancas")
	X.seats = { bench = {}, tree = {} } -- (people.luau takes away the ones somebody sits on)
	for i, b in L.benches do
		local T = at(b[1], b[2], b[3])
		local m = put(benches, "Banca", T, { group = "PropsCalle" })
		-- (one sits looking along +z: a seat looks along its -z, so it is turned)
		X.seats.bench[i] = { T = T }
		for _, s in { -1, 1 } do X.seats.bench[i][s] = seat(m, T * CF.new(1.45 * s, 1.31, -0.15) * CF.Angles(0, pi, 0)) end
	end
	local lamps = group("Faroles")
	for _, l in L.lamps do
		local m = put(lamps, "Farol", at(l[1], l[2], l[3]), { group = "PropsCalle" })
		if l[4] == 1 then night(m.Globe, 1.3, 30) end
	end
	local bins = group("Botes")
	for _, b in L.bins do put(bins, "Bote", at(b[1], b[2], D.chance() * 6), { group = "PropsCalle" }) end

	-- papel picado: twelve strings from the kiosko, six over the main walk
	local paper = group("PapelPicado")
	local kx, kz = P.KIOSKO.x, P.KIOSKO.z
	for i = 0, 11 do
		local a = pi / 12 + i * pi / 6
		local c, s = math.cos(a), math.sin(a)
		put(paper, "Mastil13", at(kx + 32.5 * c, kz + 32.5 * s), { group = "PropsCalle" })
		local r = (13.6 + 32.5) / 2
		put(paper, "PapelKiosko" .. (i % 2 + 1), at(kx + r * c, kz + r * s, -a, FLOOR + 13.4))
	end
	for i, z in P.STRINGS do
		for _, s in { -17, 17 } do put(paper, "Mastil15", at(P.AXIS + s, z), { group = "PropsCalle" }) end
		put(paper, "PapelPaseo" .. (i % 2 + 1), at(P.AXIS, z, 0, FLOOR + 15))
	end

	-- kiosko, fountain, the old tree with its bench
	local kiosko = put(plaza, "Kiosko", HERE)
	local stage = K.part(kiosko, "Musica", V3(1, 1, 1), CF.new(kx, P.KIOSKO.floor + 5, kz), rgb(255, 255, 255), nil, { Transparency = 1, CanCollide = false, CastShadow = false })
	night(stage, 1.5, 34)
	local fountain = put(plaza, "Fuente", HERE)
	local water = K.part(fountain, "Chorro", V3(0.6, 0.2, 0.6), CF.new(P.FOUNTAIN.x, 13.2, P.FOUNTAIN.z), rgb(255, 255, 255), nil, { Transparency = 1, CanCollide = false, CastShadow = false })
	night(water, 1.1, 30, rgb(190, 226, 255))
	local tx, tz = P.TREE.x, P.TREE.z
	local tree = put(plaza, "ArbolGrande", at(tx, tz, 0.5, 1.92))
	put(plaza, "BancaDelArbol", HERE)
	for i = 0, 7 do
		local a = i * pi / 4 + pi / 8
		-- looking outwards: a seat looks along its -z
		X.seats.tree[i + 1] = seat(plaza.BancaDelArbol, CF.new(tx + 6.35 * math.cos(a), FLOOR + 1.31, tz + 6.35 * math.sin(a)) * CF.Angles(0, -a - pi / 2, 0))
	end

	-- carts around the tree
	local carts = group("Carritos")
	for _, c in P.CARTS do
		local x, z = tx + 15 * math.cos(c.a), tz + 15 * math.sin(c.a)
		local T = at(x, z, math.atan2(-math.cos(c.a), -math.sin(c.a)))
		local m = put(carts, c.what, T)
		if c.menu then -- here one orders (src/server/Comida), on the side of whoever buys
			K.tag(K.part(m, "Caja", V3(1, 1, 1), T * CF.new(0, 2.6, -2.8), rgb(255, 255, 255), nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }), "Comida", { Menu = c.menu })
		end
	end

	-- the wall of the donors with its two boards and the four piggy banks
	local donors = group("Donadores")
	local W = P.DONORS
	local wall = at(W.x, W.z, W.yaw)
	put(donors, "MuroDonadores", wall)
	local DARK = rgb(24, 20, 30)
	for _, b in W.boards do board(donors, b.name, V3(20.1, 11.2, 0.3), wall * CF.new(b.x, 12.05, 0), DARK, b.list) end
	for _, c in W.pigs do
		local T = at(c.x, c.z, c.turn)
		put(donors, "Peana", T, { scale = c.size })
		local pig = put(donors, "Cochinito" .. c.robux, T + V3(0, 0.22 * c.size, 0), { scale = c.size })
		K.tag(pig, "PlazaCochinito", { Robux = c.robux })
	end
	-- by night: light on the piggy banks and the boards behind them
	for _, z in { 84, 106 } do night(K.part(donors, "LuzCooperacha", V3(0.4, 0.4, 0.4), at(596.5, z, W.yaw, FLOOR + 13), WARM, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }), 1.5, 36) end

	-- the top of the week: three boards and the podium
	local top = group("TopSemana")
	local B = P.TOP
	local back = at(B.x, B.z, B.yaw)
	put(top, "TablerosTop", back)
	for _, b in B.boards do board(top, b.name, V3(15.4, 11.8, 0.3), back * CF.new(b.x, 14.8, 0), DARK, b.list) end
	for _, p in B.podium do
		local m = put(top, "Podio" .. p.place, at(p.x, p.z, B.yaw))
		K.touch(m, "new") m:SetAttribute("Lugar", p.place)
	end
	-- by night: light on the winners, from where people look at them
	night(K.part(top, "LuzPodio", V3(0.4, 0.4, 0.4), back * CF.new(0, 11, -33), WARM, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }), 1.7, 30)

	-- the market: two lanes of stalls under papel picado
	local market = group("Mercadito")
	local TARPS = { rgb(206, 62, 52), rgb(38, 110, 164), rgb(46, 138, 84), rgb(226, 150, 40), rgb(150, 62, 130), rgb(240, 236, 224) }
	local KINDS = { "PuestoFrutas", "PuestoSombreros", "PuestoBarro", "PuestoDulces", "PuestoFlores" }
	local k = 0
	for row, x in P.MARKET.rows do
		for i = 0, 7 do
			k += 1
			local m = put(market, KINDS[(k * 2 + row) % 5 + 1], at(x, 236 + 13 * i, row % 2 == 1 and -pi / 2 or pi / 2), { colors = { Lona = TARPS[(k + row * 2) % 6 + 1] } })
			m.Mesa.CollisionGroup = "Default"
		end
	end
	for i = 0, 7 do
		local z = 230 + 15 * i - 0.5
		for _, x in { 559.6, 589.5, 619.4 } do K.round(market, "Palo", x, FLOOR, z, 9.9, 0.3, rgb(120, 92, 62), M.Wood, { CollisionGroup = "PropsCalle" }) end
		for s, x in { 574.55, 604.45 } do
			local m = put(market, "PapelMercado" .. ((i + s) % 2 + 1), at(x, z, 0, FLOOR + 9.7))
			if i % 3 == 1 then night(m.Bulb, 1, 26) end
		end
	end
	for _, x in { 581, 598 } do K.round(market, "Palo", x, FLOOR, 226.6, 12.6, 0.5, rgb(120, 92, 62), M.Wood) end
	local sign = K.box(market, "LetreroMercadito", 579.6, 599.4, 9.6, 13, 226.45, 226.75, rgb(150, 40, 60), M.Wood, { CanCollide = false })
	for _, face in { "Front", "Back" } do K.sign(sign, face, "MERCADITO DE LA PLAZA", rgb(255, 232, 180), { far = 220 }) end

	-- the flag
	local fx, fz = P.FLAG.x, P.FLAG.z
	local flag = group("AstaBandera")
	put(flag, "Asta", at(fx, fz))
	local cloth = put(flag, "Bandera", CF.new(fx + 0.4, FLOOR + 43.2, fz))
	for i = 1, 9 do alive(cloth, { "Tela" .. i }) end
	K.light(flag.Asta.BaseBandera, 1.4, 40, rgb(255, 244, 224), false)

	-- where one ties the horse
	local tie = group("Caballos")
	put(tie, "Amarradero", at(770.5, 217))
	put(tie, "Abrevadero", at(788, 222))

	-- bollards: here the plaza begins
	local posts = group("Bolardos")
	local thin = { group = "PropsCalle" } -- (a horse goes through between two of them without getting stuck; motors stop at the wall of src/server/Plaza)
	put(posts, "BolardosN", at(560, 50.6), thin)
	put(posts, "BolardosO", at(547.4, 66, -pi / 2), thin)
	put(posts, "BolardosM", at(802, 74, 0, 0.35), thin)

	-- who may come in: a sign at each way in, for the street and for the plaza
	local GREEN, CREAM = rgb(22, 62, 44), rgb(255, 240, 206)
	for _, s in P.SIGNS do
		local T = at(s[1], s[2], s[3])
		local m = K.model(posts, "LetreroPlaza")
		for _, x in { -2.2, 2.2 } do K.part(m, "Poste", V3(0.3, 4.6, 0.3), T * CF.new(x, 2.3, 0), GREEN, M.Metal, { CollisionGroup = "PropsCalle" }) end
		local b = K.part(m, "Letrero", V3(5.4, 2.3, 0.4), T * CF.new(0, 3.55, 0), GREEN, M.Metal, { CanCollide = false })
		for _, face in { "Front", "Back" } do
			K.board(b, face, GREEN, {
				{ "Nombre", "PLAZUELA 27 DE SEPTIEMBRE", CREAM, 0.05, 0.08, 0.9, 0.24 }, { "Quien", "A PIE Y A CABALLO", rgb(255, 255, 255), 0.04, 0.33, 0.92, 0.34 },
				{ "No", "motores no, gracias", CREAM, 0.1, 0.69, 0.8, 0.22 },
			}, { far = 150 })
		end
	end

	-- who shines shoes, tables with dominoes, the stone with the name
	local more = group("Detalles")
	for _, b in X.BOLEROS do put(more, "Bolero", at(b[1], b[2], b[3])) end
	for _, b in X.DOMINOS do
		local m = put(more, "Domino", at(b[1], b[2], b[3]))
		for i = 0, 3 do -- a stool on each side
			local a = b[3] + i * pi / 2
			local cf = CF.new(b[1], FLOOR + 1.31, b[2]) * CF.Angles(0, a, 0) * CF.new(0, 0, -3)
			if X.FREE_STOOL[i + 1] then seat(m, cf * CF.Angles(0, pi, 0)) end
		end
	end
	for _, s in X.STONES do
		local m = put(more, "Lapida", at(s[1], s[2], s[3]))
		local face = K.part(m, "Texto", V3(9.6, 1.5, 0.12), at(s[1], s[2], s[3]) * CF.new(0, 2.2, -0.34), rgb(232, 224, 206), M.Limestone, { CanCollide = false })
		K.sign(face, "Front", s[4], rgb(84, 52, 34), { far = 130, font = Enum.Font.Garamond, lit = true })
	end

	-- the church with its forecourt
	local church = K.model(plaza, "Iglesia")
	K.business(church, "Parroquia del Sagrado Corazón", "church", "Los Mochis")
	alive(put(church, "Iglesia", HERE, { name = "Templo" }), { "Campana", "Vitrales" })
	local inside = put(church, "IglesiaDentro", HERE, { name = "Dentro" })
	alive(inside, { "VitralesDentro", "Flama" })
	put(church, "AtrioIglesia", HERE, { name = "Atrio" })
	local c = P.CHURCH
	local function lamp(name, x, y, z, bright, range, color, always)
		local p = K.part(church, name, V3(0.4, 0.4, 0.4), CF.new(x, y, z), rgb(255, 255, 255), nil, { Transparency = 1, CanCollide = false, CastShadow = false })
		return K.light(p, bright, range, color, always)
	end
	lamp("LuzNave", 670, 24, 284, 1.15, 44, rgb(255, 226, 180)) lamp("LuzNave", 670, 24, 306, 1.15, 44, rgb(255, 226, 180))
	lamp("LuzAltar", 670, 16, 326, 1.3, 30, rgb(255, 206, 140))
	-- its front looks north and never gets the sun: a little light from the forecourt, by day and by night
	for _, q in { { 646, 9, 246 }, { 670, 9, 242 }, { 694, 9, 246 } } do lamp("LuzFachada", q[1], q[2], q[3], 0.7, 46, rgb(255, 240, 218)) end
	lamp("LuzTorre", 707, 62, 252, 0.8, 50, rgb(255, 236, 208))
	local plate = K.part(church, "Placa", V3(3.4, 2.2, 0.14), CF.new(c.plate[1], c.plate[2], c.plate[3]), rgb(112, 82, 46), M.Metal, { CanCollide = false })
	K.sign(plate, "Front", "PARROQUIA DEL\nSAGRADO CORAZÓN\nDE JESÚS", rgb(246, 226, 176), { far = 60, font = Enum.Font.Garamond })
	-- one can sit down in the pews
	for row = 0, 6 do
		local z = P.CHURCH.z + 1.2 * (11.2 + 4.5 * row)
		for _, s in { -1, 1 } do for _, x in { 7.5, 15.5 } do
			seat(inside, CF.new(670 + s * x, FLOOR + 1.2 * 3.04 + 0.06, z) * CF.Angles(0, pi, 0))
		end end
	end

	-- the gym's square: small laurels in front of the rock garden
	for _, z in { -146, -122, -98, -74 } do for _, x in { 551, 629 } do
		put(X.gymSquare, "Laurel" .. D.pick({ 1, 2, 3 }), at(x, z, D.chance() * 6, 0.5), { scale = 0.6 })
		K.round(X.gymSquare, "Tierra", x, FLOOR - 0.02, z, 0.09, 4.6, SOIL, M.Ground, { CanCollide = false })
	end end
	-- the garden in front of the rock
	local green = X.green
	for i = 0, 56 do
		local x, z = 553 + 5.2 * i + D.chance() * 2, 358 + D.chance() * 12
		local near = math.abs(x - 670) < 17 and z < 360 -- behind the church's round end
		if not near then
			local what = D.pick({ "Agave1", "Agave2", "Bugambilia1", "Bugambilia2", "Nopal1", "Bugambilia1", "Agave1" })
			if i % 7 == 3 then put(green, "Laurel" .. D.pick({ 1, 2, 3 }), at(x, z + 2, D.chance() * 6, 1), { scale = 0.72 + 0.2 * D.chance() })
			else put(green, what, at(x, z, D.chance() * 6, 1.05), { scale = 1 + 0.5 * D.chance(), loose = true }) end
		end
	end
	local total = 0
	for _, q in X.count do total += q end
	print("things put down: " .. total)
end
