--!native
-- Edit 019: what its parts have in common: people, cars, trucks, tents, tables, strings of bulbs and paper flags, boards
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M, rgb = B.C, B.M, roblox.Color3.fromRGB
	local Metal, Fabric, Neon = Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon
	B.NOCOL = { CanCollide = false }
	-- capital letters, the Spanish ones too (string.upper leaves them small)
	local BIG = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }
	function B.up(text) text = string.upper(text) for a, b in BIG do text = string.gsub(text, a, b) end return text end

	-------------------------------------------------------------- people
	local shirts = { rgb(236, 236, 232), rgb(58, 108, 180), rgb(190, 38, 44), rgb(34, 34, 40), rgb(232, 190, 60), rgb(58, 128, 80), rgb(140, 78, 150), rgb(236, 128, 60), rgb(120, 160, 192), rgb(204, 172, 140), rgb(232, 110, 150), rgb(24, 60, 110), rgb(40, 180, 190), rgb(250, 90, 60) }
	local sits = { Sentado1 = true, Sentado2 = true, Ella4 = true, Abuelo = true, Laptop = true }
	-- jump = goes up and down when a race is on (src/shared/Arranque/Strip)
	function B.person(parent, kind, at, shirt, jump)
		local m = B.thing(parent, kind, at, { Camisa = shirt or B.pick(shirts) })
		-- a shadow only for who stands on the ground and is seen from close by
		if sits[kind] or string.sub(kind, 1, 2) == "L_" or at.Y > 1.6 then for _, p in m:GetChildren() do p.CastShadow = false end end
		if jump then K.tag(m, "ArranconesPublico", { Brinca = jump }) end
		return m
	end
	-- sits on a chair of its own; what the model sits on is 2.02 over its feet
	function B.sits(parent, kind, x, z, turn, shirt, chair, y)
		if chair ~= false then B.thing(parent, "Silla", B.at(x, z, turn, y), { Silla = chair or C.white }) end
		return B.person(parent, kind, B.at(x, z, turn, (y or 0) - 0.05), shirt)
	end

	-------------------------------------------------------------- cars of edit 019, pickups of edit 018
	-- o = { driver = true, suit = Color3, jack = how high the nose stands on its stands }. Its four wheels are one piece here (`Ruedas`)
	function B.car(parent, name, at, paint, o)
		o = o or {}
		local w = M.CARS[name]
		local m = K.model(parent, o.name or name)
		if o.jack then at = at * CF.new(0, 0, w.zr) * CF.Angles(math.asin(o.jack / (w.zr - w.zf)), 0, 0) * CF.new(0, 0, -w.zr) end
		for _, p in B.made(name):GetChildren() do
			if p.Name ~= "Rueda_F" and p.Name ~= "Rueda_T" then
				local q = p:Clone()
				q.CFrame = at * p.CFrame
				if p.Name == "Pintura" then q.Color = paint q.Reflectance = 0.06 end
				-- (not "Vidrio": windows of that name light up at night, DayNightCycle)
				if p.Name == "Vidrio" then q.Name, q.Transparency, q.CastShadow = "Cristal", 0.4, false end
				q.Parent = m
				K.touch(q, "new")
			end
		end
		if o.driver then
			for _, p in B.thing(m, "P_" .. name, at * CF.new(w.seat[1], w.seat[2] + 0.34 - 2.1, w.seat[3] + 0.1), { Camisa = o.suit }):GetChildren() do p.CastShadow = false end
		end
		B.solid(m, at, { w.xf * 2 + 1.5, 3.4, w.front + w.back - 0.6, 0, 2.1, (w.back - w.front) / 2 })
		return m
	end
	local paints = { rgb(170, 28, 34), rgb(236, 236, 232), rgb(26, 26, 30), rgb(26, 64, 140), rgb(150, 154, 162), rgb(30, 84, 54), rgb(196, 164, 112), rgb(40, 140, 150), rgb(208, 92, 30), rgb(120, 40, 120) }
	B.BED, B.TAIL = { Troca = 2.72, Mamalona = 3.62 }, { Troca = 10.4, Mamalona = 10.7 }
	function B.truck(parent, kind, at, paint)
		local wide, high, long = 7.8, 5.4, 19.6
		if kind == "Mamalona" then wide, high, long = 8.6, 6.0, 19.8 end
		return B.thing(parent, kind, at, { Pintura = paint or B.pick(paints) }, { wide, high, long, 0, high / 2 + 0.2, 0 })
	end

	-------------------------------------------------------------- fire in a drum (the phones let it flicker: CarrilLumbre)
	function B.fire(parent, x, z, y)
		B.thing(parent, "Tambo", B.at(x, z, B.chance() * 90, y))
		for i, f in { { 0, 3.7, 0, 1.2, rgb(255, 150, 40) }, { 0.35, 4.4, 0.2, 0.85, rgb(255, 196, 70) }, { -0.3, 4.2, -0.25, 0.75, rgb(255, 110, 30) } } do
			local p = K.part(parent, "Lumbre", V3(f[4], f[4] * 1.5, f[4]), CF.new(x + f[1], (y or 0) + f[2], z + f[3]) * CF.Angles(0.5, i, 0.6), f[5], Neon, B.NOCOL)
			K.tag(p, "CarrilLumbre", {})
			if i == 1 then K.light(p, 1.6, 26, rgb(255, 150, 70), true) end
		end
	end

	-------------------------------------------------------------- something hung across: cable in short pieces that sag, and what hangs on it
	local function hang(parent, from, to, sag, n, each, pieces)
		local function at(t) return from:Lerp(to, t) - V3(0, sag * 4 * t * (1 - t), 0) end
		pieces = pieces or 4
		for i = 0, pieces - 1 do
			local p, q = at(i / pieces), at((i + 1) / pieces)
			K.part(parent, "Cable", V3(0.09, 0.09, (q - p).Magnitude), CF.new((p + q) / 2, q), C.black, nil, B.NOCOL)
		end
		local look = CF.new(V3(0, 0, 0), to - from)
		for i = 1, n do each(CF.new(at((i - 0.5) / n)) * look, i) end
	end
	local papers = { rgb(236, 44, 120), rgb(20, 170, 190), rgb(252, 204, 40), rgb(60, 170, 70), rgb(240, 110, 30), rgb(126, 60, 176), rgb(244, 244, 240), rgb(214, 30, 40) }
	function B.papers(parent, from, to, sag, n) -- papel picado
		local first = math.floor(B.chance() * #papers)
		hang(parent, from, to, sag, n, function(at, i) K.part(parent, "PapelPicado", V3(0.05, 1.5, 2.0), at * CF.new(0, -0.8, 0), papers[(first + i) % #papers + 1], Fabric, B.NOCOL) end)
	end
	function B.checkers(parent, from, to, sag, n) -- small flags, black and white
		hang(parent, from, to, sag, n, function(at, i) K.part(parent, "Banderin", V3(0.05, 1.2, 1.5), at * CF.new(0, -0.65, 0), i % 2 == 0 and C.black or C.white, Fabric, B.NOCOL) end)
	end
	function B.bulbs(parent, from, to, sag, n, colors) -- "Foco": DayNightCycle switches them
		hang(parent, from, to, sag, n, function(at, i) K.part(parent, "Foco", V3(0.62, 0.62, 0.62), at * CF.new(0, -0.4, 0), colors and colors[i % #colors + 1] or rgb(255, 220, 130), Neon, B.NOCOL).Shape = Enum.PartType.Ball end)
	end
	-- a mast of stadium lamps; turn = where its light goes
	function B.mast(parent, x, z, turn, y, range)
		local at = B.at(x, z, turn, y)
		B.thing(parent, "Reflectores", at, nil, { 1.3, 26, 1.3 })
		for _, ly in { 24.8, 27.2 } do for _, lx in { -3.3, -1.1, 1.1, 3.3 } do
			K.part(parent, "Reflector", V3(1.5, 1.2, 0.12), at * CF.new(lx, ly - 0.15, -1.2) * CF.Angles(math.rad(-28), 0, 0), rgb(255, 250, 232), Neon, B.NOCOL)
		end end
		local bulb = K.part(parent, "FocoTorre", V3(0.3, 0.3, 0.3), at * CF.new(0, 25.6, -2) * CF.Angles(math.rad(42), 0, 0), C.steel, nil, { Transparency = 1, CanCollide = false, CastShadow = false })
		local l = roblox.Instance.new("SpotLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Bottom, 130, range or 60, 2.2, rgb(255, 248, 230), false
		l.Parent = bulb
	end

	-------------------------------------------------------------- a tent: four legs and a roof with two slopes; wide in x, deep in z, open on all sides
	function B.tent(parent, x, z, wide, deep, high, color, y, border)
		y = y or 0
		for _, dx in { -1, 1 } do for _, dz in { -1, 1 } do K.round(parent, "PataCarpa", x + dx * (wide / 2 - 0.3), y, z + dz * (deep / 2 - 0.3), high, 0.34, C.steel, Metal) end end
		local rise = wide * 0.13
		local half = math.sqrt((wide / 2 + 0.4) ^ 2 + rise ^ 2)
		local slope = math.atan2(rise, wide / 2 + 0.4)
		for _, s in { -1, 1 } do
			K.part(parent, "Carpa", V3(half, 0.22, deep + 0.6), CF.new(x + s * (wide / 4 + 0.2), y + high + rise / 2, z) * CF.Angles(0, 0, -s * slope), color, Fabric, { CanCollide = false, CastShadow = true })
		end
		for _, dz in { -1, 1 } do K.box(parent, "CarpaOrilla", x - wide / 2 - 0.3, x + wide / 2 + 0.3, y + high - 1.1, y + high + 0.1, z + dz * (deep / 2 + 0.25) - 0.08, z + dz * (deep / 2 + 0.25) + 0.08, border or color, Fabric, B.NOCOL) end
	end

	-------------------------------------------------------------- a table with four chairs; guests = who sits north, east, south, west
	function B.table(parent, x, z, guests, color, y)
		B.thing(parent, "Mesa", B.at(x, z, 0, y), { Mesa = color or C.white }, { 3, 2.6, 3 })
		for i, q in { { 0, 2.6, 0 }, { 2.6, 0, 90 }, { 0, -2.6, 180 }, { -2.6, 0, -90 } } do
			if guests[i] ~= nil then
				if guests[i] then B.sits(parent, guests[i], x + q[1], z + q[2], q[3], nil, color, y) else B.thing(parent, "Silla", B.at(x + q[1], z + q[2], q[3], y), { Silla = color or C.white }) end
			end
		end
	end

	-------------------------------------------------------------- a board on two posts. turn = where its face looks; far = how close one has to be to read it, one = one post in the middle
	function B.board(parent, x, z, turn, y1, y2, wide, back, text, color, o)
		o = o or {}
		local at = B.at(x, z, turn, 0)
		for _, k in o.one and { 0 } or { -1, 1 } do K.part(parent, "PosteLetrero", V3(0.4, y2 + (o.over or 0.2), 0.4), at * CF.new(k * (wide / 2 - 0.5), (y2 + (o.over or 0.2)) / 2, 0.35), o.post or C.steel, o.wood and Enum.Material.WoodPlanks or Metal, B.NOCOL) end
		local p = K.part(parent, o.name or "Letrero", V3(wide, y2 - y1, 0.3), at * CF.new(0, (y1 + y2) / 2, 0), back, o.wood and Enum.Material.WoodPlanks or nil, B.NOCOL)
		if text then K.sign(p, "Front", text, color, { far = o.far or 160, font = o.font, high = o.high, side = o.side, lit = o.lit, bright = o.bright }) end
		return p, at
	end
end
