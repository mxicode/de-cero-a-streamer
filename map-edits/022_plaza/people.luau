--[[
  The people of the plaza: the banda in the kiosko and whoever listens or dances, who sells, who plays dominoes, families on the
  benches, a quinceañera in front of the church, walkers. Put together like everybody on the map (../020_people_move/people.luau); what
  they do is up to src/shared/Gente on the phones (attribute `Papel`), the music and the mood to src/client/Plaza.
  About a hundred. Nobody stands frozen, nobody stands in a flower bed (checked from above with the drawn beds).
]]
return function(X)
	local K, roblox, D, P = X.K, X.roblox, X.D, X.Plaza
	local People = require("../020_people_move/people")(roblox, "map-edits/020_people_move", "")
	local V3, CF, rgb = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB
	local pi, cos, sin, rad = math.pi, math.cos, math.sin, math.rad
	local FLOOR, ATRIO = P.FLOOR, P.CHURCH.floor
	-- whoever sits: the underside of the legs is 2.1 over the foot of the model, the soles 1.05. All seats of the plaza are 1.25 high
	local SEAT, KNEEL = 1.25 - 2.1, -0.40
	local folder = roblox.Instance.new("Folder")
	folder.Name = "Gente"
	folder.Parent = X.plaza
	local made = {}
	-- where somebody is decides what they live through (attribute Lugar): in the church nobody cheers, around the kiosko they hear the
	-- banda, in front of the donors' wall they clap when somebody gives (src/shared/Plazuela/Ambiente)
	local function where(p)
		if p.Z > P.CHURCH.z + 3 and math.abs(p.X - P.CHURCH.x) < 30 then return "iglesia" end
		if (p.X - P.KIOSKO.x) ^ 2 + (p.Z - P.KIOSKO.z) ^ 2 < 47 ^ 2 then return "kiosko" end
		return p.X < 640 and p.Z < 135 and "cooperacha" or "plaza"
	end
	local function stand(name, base, spec)
		spec.place, spec.shadow = where(base.Position), true
		local m = People.build(folder, name, base, spec)
		K.touch(m, "new")
		for _, p in m:GetChildren() do K.touch(p, "new") end
		table.insert(made, { m, base })
		return m
	end
	local function at(x, z, tx, tz, y) return CF.new(x, y or FLOOR, z) * CF.Angles(0, math.atan2(-(tx - x), -(tz - z)), 0) end
	-- a seat of the map somebody sits on now: nobody else can
	local function free(seat)
		for i, c in K.changes do if c.part == seat then table.remove(K.changes, i) break end end
		seat:Destroy()
	end
	local SHIRTS = { { 236, 234, 226 }, { 188, 44, 40 }, { 36, 84, 160 }, { 58, 128, 80 }, { 232, 190, 60 }, { 214, 120, 50 }, { 140, 78, 150 }, { 120, 170, 210 }, { 240, 150, 170 }, { 232, 232, 228 }, { 44, 62, 104 }, { 250, 206, 150 }, { 30, 140, 140 } }
	local function shirt() return rgb(table.unpack(D.pick(SHIRTS))) end
	-- somebody out of the crowd; o = what has to be as it says
	local function one(o)
		o = o or {}
		local s = People.somebody(D, o.vaquero or 0.34, o.ella or 0.5)
		s.shirt, s.role = shirt(), "publico"
		s.legs = D.chance() < 0.5 and "Firme" or "Parado"
		for k, v in o do if k ~= "vaquero" and k ~= "ella" then s[k] = v end end
		if s.hold == false then s.hold = nil end
		if s.hat == false then s.hat = nil end
		return s
	end
	local function child() local s = People.WHO.Morro(D) s.shirt = shirt() return s end
	D.vaquero = 0.3
	local THINGS = { "Celular", "Elote", "Vaso", "Celular", "Trapo" }
	local function maybe(k) return D.chance() < k and { R = D.pick(THINGS) } or nil end

	-- the banda, dressed alike: wine red, white hats. They play for whoever arrives
	local k = P.KIOSKO
	local WINE = rgb(126, 24, 40)
	for _, q in { { "Canta", 0, -8 }, { "Trompeta", -5.5, -4.5 }, { "Trompeta2", 5.5, -4.5 }, { "Clarinete", -9, 0 }, { "Clarinete", 9, 0 }, { "Tarola", -3.5, 3 }, { "Tambora", 3.5, 3 }, { "Tuba", 0, 8 } } do
		local s = People.WHO[q[1]](D)
		s.shirt = WINE
		if q[1] == "Canta" then s.vest = rgb(28, 26, 30) end
		stand(q[1], CF.new(k.x + 0.84 * q[2], k.floor, k.z + 0.84 * q[3]) * CF.Angles(0, -0.10 * q[2] / 5, 0), s)
	end
	-- who listens: in an arc on the side of the arrival and here and there around it
	local function around(a, r) return k.x + r * cos(rad(a)), k.z + r * sin(rad(a)) end
	for _, q in { { -139, 24 }, { -133, 24.8 }, { -123, 22 }, { -116, 25.2 }, { -111, 22.2 }, { -77, 22.4 }, { -71, 24.8 }, { -62, 22 }, { -56, 24.4 }, { -172, 23.5 }, { -166, 24.8 }, { -8, 23 }, { 20, 23.4 }, { 158, 24 } } do
		local x, z = around(q[1], q[2])
		stand("Oyente", at(x, z, k.x, k.z), one({ role = "escucha", hold = maybe(0.5) or false }))
	end
	for _, q in { { -27, 25.6 }, { -152, 26 }, { 44, 25.4 } } do
		local x, z = around(q[1], q[2])
		local tx, tz = -sin(rad(q[1])) * 1.3, cos(rad(q[1])) * 1.3
		stand("Baila", at(x + tx, z + tz, x, z), one({ role = "baila", legs = "todas", ella = 0, vaquero = 0.8 }))
		stand("Baila", at(x - tx, z - tz, x, z), one({ role = "baila", legs = "todas", ella = 1, bare = true }))
	end
	do
		local x, z = around(-101.5, 25.4)
		local base = at(x, z, k.x, k.z)
		local s = People.WHO.Hombros(D)
		stand("Hombros", base, s)
		stand("Hija", base * CF.new(0, 2.95, 0.10), table.clone(People.CHILD))
	end

	-- around the old tree: who sells at the carts (behind them, on the side of the tree), who buys, who sits on the round bench
	local t = P.TREE
	local function cart(i) -- its frame: -z looks outwards
		local a = P.CARTS[i].a
		return CF.new(t.x + 15 * cos(a), FLOOR, t.z + 15 * sin(a)) * CF.Angles(0, math.atan2(-cos(a), -sin(a)), 0)
	end
	for i = 1, 3 do stand("Vendedor", cart(i) * CF.new(0.4, 0, 3.5), one({ role = "mostrador", on = { "Mandil" }, ella = i == 2 and 1 or 0, vaquero = 1, legs = "Firme" })) end
	do
		local m = stand("Globero", cart(4) * CF.new(-0.5, 0, 0.78), one({ role = "globero", ella = 0, vaquero = 1, hat = { "Paja" }, legs = "Firme" }))
		m:SetAttribute("Trae", "Globos") -- the strings end in the right hand
	end
	local BACK = CF.Angles(0, pi, 0)
	for _, q in { { 1, -1.3, -3.6, { hold = { R = "Elote" } } }, { 1, 1.5, -3.9, { ella = 1 } }, { 2, -0.9, -3.7, { hold = { R = "Vaso" } } }, { 3, 1.2, -3.7, { hold = { R = "Celular" } } } } do
		stand("Cliente", cart(q[1]) * CF.new(q[2], 0, q[3]) * BACK, one(q[4]))
	end
	for _, q in { { 2, 1.3, -3.5 }, { 4, 1.4, -3.4 }, { 4, -1.5, -3.8 } } do stand("Morro", cart(q[1]) * CF.new(q[2], 0, q[3]) * BACK, child()) end
	for _, i in { 2, 5, 6 } do
		local a = (i - 1) * pi / 4 + pi / 8
		free(X.seats.tree[i])
		stand("Sentado", CF.new(t.x + 6.3 * cos(a), FLOOR + SEAT, t.z + 6.3 * sin(a)) * CF.Angles(0, -a - pi / 2, 0), one({ legs = "Sentado", hold = maybe(0.4) or false }))
	end

	-- on the benches. On most of them there is room for whoever wants to sit down too
	local function bench(x, z)
		for _, b in X.seats.bench do if math.abs(b.T.X - x) < 0.5 and math.abs(b.T.Z - z) < 0.5 then return b end end
		error("no bench at " .. x .. " " .. z)
	end
	for _, q in { { 657, 72, -1 }, { 683, 80, 1 }, { 683, 80, -1 }, { 609.3, 75.1, -1 }, { 657, 120.2, 1 }, { 683, 117.6, -1 }, { 688.5, 144.8, -1 }, { 603, 154.2, 1 }, { 736.8, 154.4, 1 }, { 736.8, 154.4, -1 }, { 756, 152.7, 1 }, { 639.9, 188.8, 1 }, { 587.3, 193.6, 1 }, { 704.5, 190.2, -1 }, { 704.5, 190.2, 1 }, { 657, 214.9, 1 }, { 717.9, 275.6, -1 } } do
		local b = bench(q[1], q[2])
		free(b[q[3]])
		stand("Sentado", b.T * CF.new(1.45 * q[3], SEAT, -0.08) * BACK, one({ legs = "Sentado", hold = maybe(0.45) or false, vaquero = 0.5 }))
	end

	-- dominoes: four old men, somebody who knows better; who shines shoes
	for i, b in X.DOMINOS do
		for _, side in { 0, 2 } do
			local base = CF.new(b[1], FLOOR, b[2]) * CF.Angles(0, b[3] + side * pi / 2, 0) * CF.new(0, SEAT, -2.95) * BACK
			stand("Dominoes", base, { head = "Abuelo", body = i == 1 and side == 0 and "G" or nil, hat = { D.pick({ "Paja", "Blanco", "Cafe" }) }, shirt = shirt(), pants = rgb(150, 124, 84), boots = rgb(92, 56, 32), legs = "Sentado", role = "domino" })
		end
	end
	stand("Miron", at(615.6, 189.6, 611, 186.5), one({ role = "publico", ella = 0, vaquero = 1, hold = false }))
	for _, b in X.BOLEROS do
		local T = CF.new(b[1], FLOOR, b[2]) * CF.Angles(0, b[3], 0)
		stand("Cliente", T * CF.new(0, 2.42 - 2.1, -0.25), { head = "H1", hat = { "Blanco" }, shirt = rgb(232, 232, 228), pants = rgb(36, 42, 66), boots = rgb(40, 28, 22), legs = "Sentado", role = "publico", hold = { R = "Celular" } })
		stand("Bolero", T * CF.new(0, KNEEL, -3.3) * BACK, { head = "H3", hat = { "Gorra", rgb(30, 60, 150) }, shirt = rgb(70, 120, 170), pants = rgb(60, 60, 66), boots = rgb(30, 30, 34), legs = "Hincado", hold = { R = "Trapo" }, role = "bolero" })
	end

	-- at the wall of the donors: who tells what it is about, who reads the names. In front of the boards of the week too
	stand("Cooperacha", at(595.6, 94.8, 640, 92), one({ head = "Abuela", body = "M", ella = 1, hat = false, role = "mostrador", legs = "Firme", shirt = rgb(214, 90, 120), hold = false }))
	for _, q in { { 597, 84, 572, 84 }, { 597.5, 108, 572, 110 } } do stand("Lee", at(table.unpack(q)), one({ role = "mira", hold = maybe(0.4) or false })) end
	for _, q in { { 752, 86.5, 784, 84 }, { 748, 99, 784, 99 }, { 748.6, 102, 784, 102 }, { 752, 113, 784, 115 } } do stand("Lee", at(table.unpack(q)), one({ role = "mira", hold = maybe(0.4) or false })) end

	-- the market: behind the counters and in front of them
	local rows = P.MARKET.rows
	for _, q in { { 1, 0 }, { 1, 2 }, { 1, 5 }, { 2, 1 }, { 2, 4 }, { 2, 6 }, { 3, 0 }, { 3, 3 }, { 3, 6 }, { 4, 2 }, { 4, 4 }, { 4, 7 } } do
		local yaw = q[1] % 2 == 1 and -pi / 2 or pi / 2
		stand("Marchante", CF.new(rows[q[1]], FLOOR, 236 + 13 * q[2]) * CF.Angles(0, yaw, 0) * CF.new(D.chance() * 3 - 1.5, 0, 0.9), one({ role = "mostrador", on = D.chance() < 0.6 and { "Mandil" } or nil, ella = 0.55, vaquero = 0.5, legs = "Firme" }))
	end
	for _, q in { { 571.1, 251, 560, 251 }, { 571.3, 302, 560, 302 }, { 578, 288, 590, 288 }, { 601, 237, 590, 237 }, { 601.2, 276, 590, 276 }, { 608, 262, 620, 262 } } do
		stand("Clienta", at(table.unpack(q)), one({ role = "barda", ella = 0.7, hold = false }))
	end

	-- in front of the church: a quinceañera gets her picture taken, her family looks on; two at the door. Three inside
	local qx, qz = 686, 246
	local pink = rgb(255, 150, 190)
	local girl = at(qx, qz, 681, 237, ATRIO)
	stand("Quinceanera", girl, { head = "E2", body = "M", shirt = pink, bare = true, pants = pink, boots = rgb(244, 244, 240), legs = "Firme", role = "posa" })
	X.put(folder, "Vestido", girl)
	stand("Foto", at(680.6, 237, qx, qz, ATRIO + KNEEL), People.WHO.Foto(D)):SetAttribute("Papel", "foto")
	stand("Chambelan", at(689.3, 244.6, 682, 238, ATRIO), { head = "H2", shirt = rgb(34, 34, 40), long = true, pants = rgb(30, 30, 34), boots = rgb(24, 24, 26), legs = "Firme", role = "publico" })
	stand("Mama", at(677, 241.6, qx, qz, ATRIO), one({ head = "E3", body = "M", ella = 1, hat = false, role = "publico", hold = { R = "Celular" } }))
	stand("Papa", at(674.6, 239.4, qx, qz, ATRIO), one({ head = "H1", ella = 0, hat = { "Negro" }, role = "publico", shirt = rgb(236, 234, 226), long = true, hold = false }))
	stand("Abuela", at(660.4, 258.6, 663, 257, ATRIO), one({ head = "Abuela", body = "M", ella = 1, hat = false, hold = false }))
	stand("Vecina", at(663.4, 256.8, 660, 258.4, ATRIO), one({ head = "E5", body = "M", ella = 1, hat = false, hold = false }))
	for _, q in { { -11.4, 1 }, { -11.4, 3 }, { 11.4, 2 } } do
		stand("Reza", CF.new(670 + q[1], ATRIO + SEAT, P.CHURCH.z + 1.2 * (11.2 + 4.5 * q[2]) - 0.05) * BACK, one({ role = "reza", legs = "Sentado", hat = false, hold = false, ella = 0.7 }))
	end
	stand("Veladora", at(687.2, 320.4, P.CHURCH.candles[1], P.CHURCH.candles[2], ATRIO), one({ head = "Abuela", body = "M", ella = 1, hat = false, role = "reza", hold = false, legs = "Firme" }))

	-- around the fountain
	local f = P.FOUNTAIN
	stand("Selfie", at(f.x + 11, f.z + 15.4, f.x + 20, f.z + 30), People.WHO.Selfie(D)).Camisa.Color = rgb(250, 206, 150)
	for _, q in { { 735.2, 184.4 }, { 738, 186.4 } } do stand("Morro", at(q[1], q[2], f.x, f.z), child()) end
	for _, q in { { 747, 189, 748, 172 }, { 750, 189.2, 748, 172 } } do stand("Paseante", at(table.unpack(q)), one({ hold = maybe(0.5) or false })) end

	-- the flag, the horses, two who see to it that no motor comes in
	stand("Paseante", at(742.6, 278.6, 755, 288), one({ role = "mira", ella = 0, hold = false }))
	stand("Morro", at(740.6, 281.6, 755, 288), child())
	stand("Caballerango", at(782.4, 218.6, 770, 220), { head = "H3", hat = { "Paja" }, shirt = rgb(206, 170, 110), pants = rgb(74, 98, 146), boots = rgb(92, 56, 32), legs = "Firme", role = "publico" })
	local NAVY = rgb(24, 32, 62)
	for _, q in { { 688.4, 55.4, 688.4, 20 }, { 804.5, 79, 812, 60 } } do
		stand("Transito", at(table.unpack(q)), { head = D.pick({ "H2", "H1" }), hat = { "Gorra", NAVY }, shirt = NAVY, long = true, pants = NAVY, boots = rgb(24, 24, 26), on = { "Servicio" }, legs = "Firme", role = "guardia" })
	end

	-- the malecón: looking at the sea, a picture with the sea behind
	for _, q in { { 846.3, 117 }, { 846.3, 120 }, { 846.3, 214 }, { 846.3, 303 }, { 846.3, 306 } } do stand("Mira", at(q[1], q[2], 900, q[2]), one({ role = "barda", hold = maybe(0.3) or false })) end
	stand("Selfie", at(843, 246, 820, 240), People.WHO.Selfie(D)).Camisa.Color = rgb(120, 200, 190)

	-- who walks: there and back again, or round and round. Ways that are free
	local ring = {}
	for i = 0, 12 do table.insert(ring, string.format("%.1f,%.1f%s", k.x + 29.4 * cos(i * pi / 6), k.z + 29.4 * sin(i * pi / 6), i == 6 and ",3" or "")) end
	local seaside = "705,172;730.5,172;733.3,163.5;739.5,157.3;748,155;756.5,157.3;762.7,163.5;765.5,172,2;794,172;820,172,3"
	for _, w in {
		{ way = "662.3,57,2;662.3,134,3", pace = 3.0, hold = { R = "Celular" } },
		{ way = "678,134,4;678,57,5", pace = 2.5, kind = "Botanas" },
		{ way = table.concat(ring, ";"), pace = 3.2 },
		{ way = seaside, pace = 3.4, hold = { R = "Vaso" } },
		{ way = "574.5,228,3;574.5,336,4", pace = 2.7, hold = { R = "Elote" } },
		{ way = "604.5,336,2;604.5,228,5", pace = 3.1 },
		{ way = "549,172,2;581,172,5", pace = 3.0 },
		{ way = "632,232;708,232,4", pace = 2.8, ella = 1 },
		{ way = "836.6,82,3;836.6,346,5", pace = 3.3 },
		{ way = "841.2,344,3;841.2,86,4", pace = 4.6, hat = { "Gorra", rgb(232, 110, 40) } },
	} do
		local s = w.kind and People.WHO[w.kind](D) or one({ hold = w.hold or false, ella = w.ella, hat = w.hat })
		s.shirt, s.legs, s.role = s.shirt or rgb(58, 128, 80), "todas", "camina"
		local x, z = string.match(w.way, "^([-%d.]+),([-%d.]+)")
		x, z = tonumber(x), tonumber(z)
		local y = z > 226 and x > 622 and x < 718 and ATRIO or x > 800 and 0.35 or FLOOR
		local m = stand(w.kind or "Paseante", CF.new(x, y, z), s)
		m:SetAttribute("Ruta", w.way)
		m:SetAttribute("Paso", w.pace)
	end

	-- everybody in a pose of its own, as it would be while the banda plays: nobody stands there like a puppet before the phone has loaded everything
	for i, q in made do
		People.pose(q[1], q[2], 2200 + i * 37, { now = 40 + (i * 0.37) % 20, heat = 0, near = 0, song = 2, focus = V3(k.x, 8, k.z), me = V3(0, -500, 0), away = 999 }, 1.5 + D.chance())
	end
	print("people of the plaza: " .. #made)
end
