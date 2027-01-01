--!native
-- Puts people together from the pieces of build/kit_*.rbxm (used by ../020_people_move.luau and by look.luau)
--   local People = require("./020_people_move/people")(roblox, folder with build/, root of the repo)
--   People.build(parent, name, base, spec) -> Model      spec: see WHO below
--   People.WHO[kind](pick) -> spec of everybody that edits 018 and 019 placed under that name. pick(list), chance() = the edit's own dice
local fs, luau = require("@lune/fs"), require("@lune/luau")
return function(roblox, here, root)
	local V3, CF, rgb = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB
	local P = {}
	local function load(path, env) return luau.load(fs.readFile(root .. path), { debugName = path, environment = env })() end
	local env = { Vector3 = roblox.Vector3, CFrame = CF }
	local Cuerpo, Gestos = load("src/shared/Gente/Cuerpo.luau", env), load("src/shared/Gente/Gestos.luau", env)
	P.Cuerpo, P.Gestos = Cuerpo, Gestos

	local made = {}
	for i = 0, 2 do
		for _, folder in roblox.deserializeModel(fs.readFile(here .. "/build/kit_" .. i .. ".rbxm")) do
			for _, m in folder:GetChildren() do made[m.Name] = m end
		end
	end
	P.made = made

	local SKIN = { rgb(236, 184, 142), rgb(206, 146, 102), rgb(168, 110, 72), rgb(126, 80, 52) }
	P.SKIN = SKIN
	-- the hands of a head, and whether the hair needs a hat
	local HEAD = { H1 = 2, H2 = 3, H3 = 4, H4 = 1, H5 = 3, Abuelo = 3, Abuela = 2, E1 = 1, E2 = 3, E3 = 2, E4 = 2, E5 = 4, Nina = 2, Dj = 2 }

	-------------------------------------------------------------- one person
	local function piece(parent, kind, name, size, color, off)
		local from = assert(made[kind], "no piece " .. kind)
		for _, p in from:GetChildren() do
			local q = p:Clone()
			local at = p.CFrame
			if off then at = off * at end
			q.Name = name or p.Name
			q.Size = p.Size * size
			q.PivotOffset = CF.new(at.Position * size):Inverse()
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
			if type(color) == "table" then q.Color = color[p.Name] or q.Color elseif color and p.UsePartColor then q.Color = color end
			if P.mark then q:SetAttribute("De", kind .. "/" .. p.Name) end -- (for look.luau)
			q.Parent = parent
		end
	end
	local OFFSET = { Llanta = V3(0, 0.43, -1.07), Tambora = true, Tarola = true }
	local CHEST = { Charola = true, Laptop = true, Mandil = true, Tuba = true, Llanta = true, Servicio = true, Rifle = true }
	-- spec = { head, hat = { kind, color, back to front }, body = "H" | "M" | "G", shirt, pants, boots, legs = "Parado" | "Firme" | "Sentado" | "Hincado" | "todas", size, bare (no sleeves),
	--          long (sleeves to the hands), vest, armor, hold = { R = prop, L = prop }, on = { props on the chest or the ground }, role, shadow, skin }
	function P.build(parent, name, base, s)
		local m = roblox.Instance.new("Model")
		m.Name = name
		m.LevelOfDetail = roblox.Enum.ModelLevelOfDetail.Disabled
		local z = s.size or 1
		local body = s.body or "H"
		local skin = s.skin or SKIN[assert(HEAD[s.head], s.head)]
		piece(m, "Camisa_" .. body, "Camisa", z, s.shirt)
		piece(m, "Cabeza_" .. s.head, "Cabeza", z)
		if s.hat then piece(m, "Gorro_" .. s.hat[1], "Gorro", z, s.hat[2], s.hat[3] and CF.Angles(0, math.pi, 0) or nil) end
		if s.vest then piece(m, "Chaleco", "Chaleco", z, s.vest) end
		if s.armor then piece(m, "Blindaje", "Chaleco", z, s.armor) end
		for _, side in { "D", "I" } do
			piece(m, body == "M" and "Manga_M" or "Manga", "Manga" .. side, z, s.bare and skin or s.sleeve or s.shirt)
			piece(m, "Mano", "Mano" .. side, z, s.gloves or skin)
			if s.long then piece(m, "Puno", "Puno" .. side, z, s.shirt) end
			local q = s.hold and s.hold[side == "D" and "R" or "L"]
			if q then piece(m, "Cosa_" .. q, "Cosa" .. side, z) end
		end
		for _, q in s.on or {} do
			local off = OFFSET[q]
			piece(m, "Cosa_" .. q, CHEST[q] and "Cosa" or "CosaS", z, nil, type(off) ~= "boolean" and off and CF.new(off) or nil)
		end
		local legs = s.legs or "Parado"
		if legs == "todas" then
			piece(m, "Cadera", nil, z, s.pants)
			for _, side in { "D", "I" } do
				piece(m, "Muslo", "Muslo" .. side, z, s.pants)
				piece(m, "Espinilla", "Espinilla" .. side, z, s.pants)
				piece(m, "Bota", "Bota" .. side, z, s.boots)
			end
			-- (where it stands; the legs themselves move)
			local f = roblox.Instance.new("Part")
			f.Name, f.Size, f.Transparency, f.Anchored, f.CanCollide, f.CanTouch, f.CanQuery, f.CastShadow = "Piso", V3(0.2, 0.2, 0.2), 1, true, false, false, false, false
			f.Parent = m
		else piece(m, legs, nil, z, { Pantalon = s.pants, Botas = s.boots }) end
		for _, p in m:GetChildren() do
			if s.shadow and (p.Name == "Camisa" or p.Name == "Pantalon" or p.Name == "Gorro" or p.Name == "Cabeza" or string.find(p.Name, "Muslo") or string.find(p.Name, "Espinilla")) then p.CastShadow = true end
			p.CFrame = base
		end
		m:SetAttribute("Piezas", #m:GetChildren())
		if z ~= 1 then m:SetAttribute("Talla", z) end
		if body ~= "H" then m:SetAttribute("Cuerpo", body) end
		m:SetAttribute("Papel", s.role or "publico")
		if legs == "Sentado" or legs == "Hincado" then m:SetAttribute("Sentado", true) end
		if s.hold and s.hold.R then m:SetAttribute("Trae", s.hold.R) end
		if s.hat and s.hat[1] ~= "Gorra" and s.hat[1] ~= "Casco" then m:SetAttribute("Sombrero", true) end
		if s.place then m:SetAttribute("Lugar", s.place) end
		m:AddTag("Gente")
		m.Parent = parent
		return m
	end

	-------------------------------------------------------------- what the game's own code makes of it
	local function ground(m)
		for _, n in { "Piso", "Botas", "Pantalon" } do
			local p = m:FindFirstChild(n)
			if p then return p end
		end
		return nil
	end
	-- a body at `base`, as the game would see it (Model:GetPivot is not there without Roblox)
	local function body(m, base)
		return Cuerpo.new(m, base)
	end
	P.body = body
	-- lets it do what it does for `seconds` with the world `c`, then writes down where everything is: so it stands there before any script runs
	function P.pose(m, base, seed, c, seconds)
		local b = body(m, base)
		local p = Gestos.person(b, m:GetAttribute("Papel"), seed)
		c = c or { now = (seed * 0.37) % 60, heat = 0, near = 0, focus = (base * CF.new(0, 4, -30)).Position, me = V3(0, -500, 0), away = 999 }
		local dt = 1 / 15
		for _ = 1, math.floor((seconds or 2) / dt) do
			c.now += dt
			Gestos.think(p, c)
			Gestos.act(p, dt, c)
			b:step(dt)
		end
		b.lift, b.dirty = 0, true
		local parts, cframes = {}, {}
		b:write(parts, cframes)
		for i, q in parts do q.CFrame = cframes[i] end
		return b, p
	end
	P.ground = ground

	-------------------------------------------------------------- who is who
	local W = {}
	P.WHO = W
	local STRAW, FELT = "Paja", "Cafe"
	local JEANS, BLUE, BLACK, KHAKI, NAVY, GRAY = rgb(44, 62, 104), rgb(74, 98, 146), rgb(30, 30, 34), rgb(150, 124, 84), rgb(36, 42, 66), rgb(96, 98, 104)
	local BOOT, DARK, WHITE, RED = rgb(92, 56, 32), rgb(40, 28, 22), rgb(232, 232, 228), rgb(188, 44, 40)
	local PANTS, SHOES = { JEANS, JEANS, BLUE, BLUE, BLACK, KHAKI, NAVY, GRAY }, { WHITE, WHITE, BOOT, DARK, RED, rgb(60, 60, 66) }
	local CAPS = { rgb(206, 34, 40), rgb(30, 60, 150), rgb(24, 110, 60), rgb(30, 30, 34), rgb(250, 206, 40), rgb(240, 240, 236), rgb(40, 120, 220), rgb(232, 110, 40), rgb(120, 60, 160) }
	local function copy(t) local r = {} for k, v in t do r[k] = v end return r end
	-- somebody out of the crowd. vaquero = how many wear a hat (0..1), ella = how many are women
	function P.somebody(D, vaquero, ella)
		local s = { pants = D.pick(PANTS), boots = D.pick(SHOES) }
		if D.chance() < ella then
			s.body, s.head = "M", D.pick({ "E1", "E2", "E3", "E4", "E5", "E1", "E2", "E3", "Abuela" })
			if s.head ~= "Abuela" and D.chance() < 0.24 then s.hat = D.chance() < vaquero and { D.pick({ "Blanco", "Paja" }) } or { "Gorra", D.pick(CAPS), D.chance() < 0.2 } end
			s.bare = D.chance() < 0.4
		else
			s.head = D.pick({ "H1", "H2", "H3", "H4", "H5", "H1", "H2", "Abuelo" })
			if D.chance() < 0.2 then s.body = "G" end
			local r = D.chance()
			if r < vaquero then s.hat, s.boots = { D.pick({ "Paja", "Paja", "Negro", "Blanco", "Cafe" }) }, D.pick({ BOOT, DARK, BOOT }) elseif r < vaquero + (1 - vaquero) * 0.62 then s.hat = { "Gorra", D.pick(CAPS), D.chance() < 0.3 } end
			if D.chance() < 0.10 then s.vest = D.pick({ rgb(96, 60, 36), rgb(40, 40, 46), rgb(44, 62, 104) }) end
		end
		return s
	end
	-- what one of the crowd holds
	local function holds(D, film, drink, cloth)
		local r = D.chance()
		if r < film then return { R = "Celular" } end
		if r < film + drink then return { R = D.pick({ "Vaso", "Vaso", "Elote", "Dogo" }) } end
		if r < film + drink + cloth then return { R = D.pick({ "Trapo", "Sombrero", "Trapo" }) } end
		return nil
	end
	local function crowd(legs, film, drink, cloth, fixed)
		return function(D)
			local s = P.somebody(D, D.vaquero, 0.42)
			s.hold = holds(D, film, drink, cloth)
			if s.hold and s.hold.R == "Sombrero" then s.hat = nil end
			s.legs = legs == "Parado" and D.chance() < 0.5 and "Firme" or legs
			for k, v in fixed or {} do s[k] = v end
			return s
		end
	end
	local function kid(D)
		local girl = D.chance() < 0.5
		return { head = girl and "Nina" or D.pick({ "H2", "H4" }), body = "M", size = 0.72, pants = D.pick({ JEANS, BLUE, RED, BLACK }), boots = D.pick({ WHITE, RED, WHITE }), role = "juega", legs = "Parado",
			hat = not girl and (D.chance() < D.vaquero and { "Paja" } or D.chance() < 0.7 and { "Gorra", D.pick(CAPS), D.chance() < 0.3 }) or nil }
	end
	local function fixed(s) return function() return copy(s) end end

	for _, n in { "Parado1", "Parado2", "Cruzado", "Cruzado2", "Ella1", "Ella2", "Ella3", "Recargado" } do W[n] = crowd("Parado", 0.24, 0.22, 0.03) end
	for _, n in { "Grito1", "Grito2", "L_Grita1", "L_Grita2", "L_Aplaude", "L_Apunta", "Apunta", "Oidos", "Oidos2", "Brazos" } do W[n] = crowd("Parado", 0.22, 0.14, 0.08) end
	for _, n in { "Graba", "L_Graba" } do W[n] = crowd("Parado", 1, 0, 0) end
	for _, n in { "Sentado1", "Sentado2", "Ella4", "L_Sienta1", "L_Sienta2", "L_Sienta3" } do W[n] = crowd("Sentado", 0.24, 0.26, 0.04) end
	W.L_Sienta4 = crowd("Sentado", 1, 0, 0)
	W.Abuelo = function(D) local s = { head = "Abuelo", hat = { D.pick({ "Blanco", "Paja" }) }, pants = D.pick({ KHAKI, GRAY, JEANS }), boots = BOOT, legs = "Sentado", hold = holds(D, 0, 0.3, 0.1) } if s.hold and s.hold.R == "Sombrero" then s.hat = nil end return s end
	W.Ondea = crowd("Parado", 0, 0, 0, { hold = { R = "Sombrero" }, head = "H1", body = "H", bare = false })
	W.Porra = crowd("Parado", 0, 0, 0, { hold = { R = "Trapo" }, head = "H3", body = "H", bare = false })
	W.Morro, W.L_Morro = kid, kid
	W.Selfie = fixed({ head = "E4", body = "M", pants = BLACK, boots = WHITE, hold = { R = "Selfie" }, role = "selfie", legs = "Firme" })
	W.Foto = fixed({ head = "H2", hat = { "Gorra", rgb(70, 70, 76) }, vest = rgb(94, 88, 64), pants = KHAKI, boots = BLACK, legs = "Hincado", hold = { R = "Camara" }, role = "foto" })
	W.Botanas = fixed({ head = "H3", hat = { "Paja" }, pants = KHAKI, boots = BOOT, on = { "Charola" }, role = "vende" })
	W.Hombros = fixed({ head = "H1", hat = { "Gorra", rgb(30, 60, 150) }, shirt = rgb(230, 90, 40), pants = JEANS, boots = WHITE, role = "hombros", child = true })
	P.CHILD = { head = "Nina", body = "M", size = 0.62, shirt = rgb(250, 120, 170), pants = BLUE, boots = WHITE, legs = "Sentado", role = "ninohombros" }
	-- who works here
	local GREASE = rgb(70, 84, 110)
	W.Mecanico1 = fixed({ head = "H2", hat = { "Gorra", rgb(40, 90, 180) }, pants = GREASE, boots = BLACK, hold = { R = "Llave" }, role = "cofre", legs = "Firme" })
	W.Mecanico2 = fixed({ head = "H1", hat = { "Gorra", rgb(180, 30, 34) }, pants = NAVY, boots = BLACK, hold = { R = "Llave" }, role = "mecanico", legs = "Hincado" })
	W.Mecanica = fixed({ head = "E3", body = "M", pants = NAVY, boots = BLACK, on = { "Llanta" }, role = "llanta" })
	W.Laptop = fixed({ head = "H5", hat = { "Gorra", BLACK }, pants = NAVY, boots = WHITE, legs = "Sentado", on = { "Laptop" }, role = "laptop" })
	W.Dj = fixed({ head = "Dj", pants = BLACK, boots = WHITE, role = "dj" })
	W.Locutor = fixed({ head = "H2", hat = { "Gorra", rgb(206, 30, 40) }, pants = JEANS, boots = WHITE, hold = { R = "Micro" }, role = "locutor" })
	W.Cuadros1 = fixed({ head = "H3", hat = { "Gorra", rgb(20, 20, 24) }, shirt = rgb(244, 244, 240), pants = BLACK, boots = WHITE, hold = { R = "CuadrosGrande" }, role = "cuadros", legs = "Firme" })
	W.Bujias = fixed({ head = "Abuelo", body = "G", hat = { "Gorra", rgb(250, 206, 40) }, pants = GREASE, boots = BLACK, hold = { R = "Megafono", L = "Tabla" }, role = "bujias" })
	W.DonNacho = fixed({ head = "Abuelo", body = "G", hat = { "Negro" }, vest = rgb(118, 72, 38), long = true, pants = BLACK, boots = BOOT, hold = { L = "Tabla" }, role = "nacho" })
	W.Juez = fixed({ head = "Abuelo", hat = { "Blanco" }, vest = rgb(30, 110, 60), long = true, pants = KHAKI, boots = BOOT, hold = { L = "Tabla" }, role = "juez" })
	W.Doctora = fixed({ head = "E1", body = "M", vest = rgb(238, 240, 242), pants = KHAKI, boots = BOOT, hold = { L = "Tabla" }, role = "juez" })
	W.Caballerango = fixed({ head = "H3", hat = { "Paja" }, pants = BLUE, boots = BOOT, legs = "Firme" })
	local O = rgb(226, 62, 30)
	W.Chispa1 = fixed({ head = "E3", body = "M", hat = { "Gorra", rgb(250, 206, 40), true }, shirt = O, long = true, pants = O, boots = BLACK, legs = "todas", hold = { R = "Cuadros", L = "Cuadros" }, role = "chispa" })
	-- the band, all dressed alike
	local suit = { shirt = rgb(28, 70, 170), long = true, pants = rgb(26, 26, 30), boots = DARK }
	local function plays(head, hat, body, hold, on, role) local s = copy(suit) s.head, s.hat, s.body, s.hold, s.on, s.role = head, { hat }, body, hold, on, role return fixed(s) end
	W.Tuba = plays("H1", "Blanco", "G", nil, { "Tuba" }, "tuba") W.Trompeta = plays("H4", "Blanco", "H", { R = "Trompeta" }, nil, "trompeta") W.Trompeta2 = plays("H2", "Blanco", "H", { R = "Trompeta" }, nil, "trompeta")
	W.Clarinete = plays("H3", "Blanco", "H", { R = "Clarinete" }, nil, "clarinete") W.Tambora = plays("H3", "Blanco", "G", { R = "Mazo", L = "Baqueta" }, { "Tambora" }, "tambora") W.Tarola = plays("H2", "Blanco", "H", { R = "Baqueta", L = "Baqueta" }, { "Tarola" }, "tarola")
	W.Canta = function() local s = copy(suit) s.head, s.hat, s.vest, s.hold, s.role, s.legs = "H1", { "Negro" }, rgb(150, 24, 30), { R = "Micro" }, "canta", "Firme" return s end
	return P
end
