--[[
  The ground around the plaza: the sidewalk of the boulevard goes on where the closed street came out, the market's square gets its floor,
  parking places at the end of the avenue, the malecón goes on to the rock with a deck over the sand, and a garden in front of the rock.
]]
return function(X)
	local K, map, roblox = X.K, X.map, X.roblox
	local V3, CF, rgb, Enum = roblox.Vector3.new, roblox.CFrame.new, roblox.Color3.fromRGB, roblox.Enum
	local M = Enum.Material
	local walks = K.find("Q2_Calles/Banquetas")
	local WALK, CURB, PAINT = rgb(204, 200, 190), rgb(226, 224, 218), rgb(245, 245, 240)
	local function like(name, x0, x1, z0, z1, n) -- the one sidewalk (or curb) with exactly these edges
		for _, p in walks:GetChildren() do
			if p.Name == name then
				local a, b, c, d = X.box(p)
				if math.abs(a - x0) < 0.06 and math.abs(b - x1) < 0.06 and math.abs(c - z0) < 0.06 and math.abs(d - z1) < 0.06 then return p end
			end
		end
		error(string.format("no %s at %g..%g %g..%g", name, x0, x1, z0, z1))
	end
	local function resize(p, x0, x1, z0, z1)
		K.touch(p, "other size")
		local cf, s = p.CFrame, p.Size
		assert(math.abs(cf.RightVector.X) > 0.999, "turned: " .. p:GetFullName())
		p.Size = V3(x1 - x0, s.Y, z1 - z0)
		p.CFrame = cf - cf.Position + V3((x0 + x1) / 2, cf.Y, (z0 + z1) / 2)
	end

	-- the boulevard's south side in one piece
	K.box(walks, "Banqueta", 622, 718, 0, 0.62, 44, 52, WALK, M.Pavement)
	K.box(walks, "Bordillo", 622, 718, 0.62, 0.7, 44, 44.6, CURB, M.Concrete, { CanCollide = false, CastShadow = false })
	K.box(K.find("LosMochis_v4/Calles"), "EdgeLine", 622, 718, 0.41, 0.47, 41.9, 42.4, rgb(240, 240, 235), M.SmoothPlastic, { CanCollide = false })
	-- along Av. G. Leyva the sidewalk ends where the plaza begins; the round corner lies a hair lower, the plaza's floor covers it
	resize(like("Banqueta", 538, 545, 64, 148), 538, 546, 64, 148)
	resize(like("Banqueta", 538, 550, 148, 196), 538, 546, 148, 196)
	K.shift(like("Banqueta", 538, 558, 44, 64), 0, -0.05, 0)

	-- the market's square: one floor around the gym, as high as the sidewalks
	local square = K.model(K.find("LosMochis_v4/7_Gym_Trocas"), "PlazaDelGym")
	for _, b in { { 545, 630, -146, -144 }, { 545, 636, -144, -74 }, { 542, 638, -74, -64 }, { 558, 622, -154, -146 }, { 558, 622, -64, -52 } } do
		K.box(square, "Banqueta", b[1], b[2], 0, 0.62, b[3], b[4], WALK, M.Pavement)
	end
	for _, x in { 542.5, 622 } do for _, z in { -157, -64 } do -- under the round corners
		K.box(square, "Banqueta", x, x + 15.5, 0, 0.57, z, z + (z == -64 and 12 or 11), WALK, M.Pavement)
	end end
	X.gymSquare = square

	-- parking: eight places at the end of the avenue, where nobody drives through
	local park = K.model(K.find("LosMochis_v4"), "2_Estacionamiento")
	local edge
	for _, p in K.find("LosMochis_v4/Calles"):GetChildren() do
		if p.Name == "EdgeLine" then
			local a, b, c, d = X.box(p)
			if a > 535.9 and b < 536.6 and c > 237 and d > 352 then assert(not edge) edge = p end
		end
	end
	do -- (its size may be written along any axis)
		local p = assert(edge, "the line along the curb")
		K.touch(p, "shorter")
		local cf, s = p.CFrame, p.Size
		local long = math.abs(cf.RightVector.Z) > 0.9 and "X" or "Z"
		p.Size = long == "X" and V3(261.5 - 238, s.Y, s.Z) or V3(s.X, s.Y, 261.5 - 238)
		p.CFrame = cf - cf.Position + V3(cf.X, cf.Y, (238 + 261.5) / 2)
	end
	local marks = 0
	for _, p in K.find("Q2_Calles/Marcas"):GetChildren() do -- the dashes between the lanes end where the parking begins
		if p.Name == "Carril" then
			local a, _, c = X.box(p)
			if math.abs(a - 523.8) < 0.1 and c > 262 then K.gone(p) marks += 1 end
		end
	end
	assert(marks == 2, "dashes: " .. marks)
	local flat = { CanCollide = false }
	for i = 0, 8 do K.box(park, "Raya", 521, 537.9, 0.42, 0.47, 262 + i * 10.5 - 0.25, 262 + i * 10.5 + 0.25, PAINT, M.SmoothPlastic, flat) end
	for i = 0, 7 do
		local z = 262 + (i + 0.5) * 10.5
		local p = K.box(park, "Letra", 527.4, 532.6, 0.42, 0.46, z - 2.6, z + 2.6, rgb(36, 84, 168), M.SmoothPlastic, flat)
		K.sign(p, "Top", "P", PAINT, { far = 70 })
	end
	for _, z in { 258.6, 349.6 } do -- a blue sign at both ends, looking down the avenue and up
		K.round(park, "Poste", 540.6, 0.6, z, 9, 0.3, rgb(150, 150, 155), M.Metal, { CollisionGroup = "PropsCalle" })
		local s = K.box(park, "Letrero", 538.5, 542.7, 7.2, 10.6, z - 0.1, z + 0.1, rgb(36, 84, 168), M.SmoothPlastic, flat)
		for _, face in { "Front", "Back" } do K.sign(s, face, "P\nESTACIONAMIENTO", PAINT, { far = 90 }) end
	end

	-- the malecón goes on, in the same style
	local beach = map.Beach
	local boards = K.find("Beach/Malecon_v4_1")
	local long = beach.Malecon_Back
	K.touch(long, "longer")
	do local a, b, c, d = X.box(long) assert(math.abs(a - 800) < 0.02 and math.abs(b - 848) < 0.02 and math.abs(c + 472) < 0.02 and math.abs(d - 124) < 0.02, "the malecón is not as it was") end
	assert(math.abs(long.CFrame.RightVector.X) > 0.999)
	long.Size = V3(long.Size.X, long.Size.Y, 823.98)
	long.CFrame = long.CFrame - long.CFrame.Position + V3(824, long.CFrame.Y, -60)
	local strip
	for _, p in boards:GetChildren() do if p.Name == "Franja" then local a, _, _, d = X.box(p) if a > 800 and d > 120 then strip = p end end end
	K.touch(assert(strip), "longer")
	assert(math.abs(strip.CFrame.RightVector.X) > 0.999)
	strip.Size = V3(strip.Size.X, strip.Size.Y, 820)
	strip.CFrame = strip.CFrame - strip.CFrame.Position + V3(824, strip.CFrame.Y, -58)
	local function copy(parent, name, x, z, nx, nz) -- one more like the one at x, z
		local hit
		for _, p in parent:GetChildren() do
			if p.Name == name then
				local c = X.at(p).CFrame.Position
				if p:IsA("BasePart") and math.abs(c.X - x) < 0.3 and math.abs(c.Z - z) < 0.3 then hit = p end
			end
		end
		local p = assert(hit, "nothing to copy: " .. name):Clone()
		p.CFrame = p.CFrame + V3(nx - x, 0, nz - z)
		p.Parent = parent
		K.touch(p, "new")
		return p
	end
	for _, z in { 133.3, 190.5, 231.9, 281.2, 330.5 } do
		copy(boards, "PosteMalecon", 818, 84, 818, z)
		local f = copy(boards, "FarolMalecon", 818, 84, 818, z)
		if not f:FindFirstChildWhichIsA("PointLight") then K.light(f, 1.2, 26, rgb(255, 232, 190), false) end
	end
	for i, z in { 147.3, 203.6, 245.9, 295.2 } do
		copy(boards, "BancaMalecon", 832, 98, 832, z)
		copy(boards, "BancaPata", 832, 94.85, 832, z - 3.15) copy(boards, "BancaPata", 832, 101.15, 832, z + 3.15)
	end
	for i, z in { 217.6, 261.9, 311.2 } do
		copy(boards, "BancaMalecon", 816, 114, 816, z)
		copy(boards, "BancaPata", 816, 110.85, 816, z - 3.15) copy(boards, "BancaPata", 816, 117.15, 816, z + 3.15)
	end
	local WHITE = rgb(245, 245, 245)
	local function rail(x0, x1, z0, z1, y) K.box(beach, "MaleconRail", x0, x1, y or 0.4, (y or 0.4) + 3, z0, z1, WHITE, M.SmoothPlastic) end
	-- (gaps of nine studs, as on the rest of it: here one goes down to the sand)
	rail(848, 848.5, 133, 158) rail(848, 848.5, 186, 262) rail(848, 848.5, 271, 352)
	rail(800, 848.5, 352, 352.5)
	-- the deck: the cross walk of the plaza goes on over the sand, and ends looking at the sea
	local deck = K.model(beach, "Muelle")
	local PLANK, BEAM = rgb(150, 112, 78), rgb(104, 76, 52)
	K.box(deck, "Piso", 848, 874, 0.3, 0.7, 158, 186, PLANK, M.WoodPlanks)
	K.box(deck, "Rampa", 845.6, 848, 0.1, 0.55, 158.4, 185.6, PLANK, M.WoodPlanks)
	for _, x in { 853, 861, 869 } do for _, z in { 160, 172, 184 } do K.round(deck, "Pilote", x, -0.6, z, 1.0, 1, BEAM, M.Wood) end end
	for _, r in { { 848, 874.5, 157.5, 158 }, { 848, 874.5, 186, 186.5 }, { 874, 874.5, 158, 186 } } do rail(r[1], r[2], r[3], r[4], 0.7) end
	for _, z in { 164.5, 179.5 } do -- to look far out
		K.round(deck, "Poste", 871.4, 0.7, z, 3.4, 0.5, rgb(40, 96, 110), M.Metal)
		K.part(deck, "Telescopio", V3(0.7, 0.7, 2.2), CF(871.5, 4.5, z) * roblox.CFrame.Angles(0, -math.pi / 2, 0) * roblox.CFrame.Angles(-0.12, 0, 0), rgb(36, 84, 168), M.Metal)
	end
	-- palms on the sand
	local palm
	for _, o in beach:GetChildren() do if o.Name == "BeachPalm" then local c = X.at(o).CFrame.Position if c.X > 845 and c.Z > 50 then palm = palm or o end end end
	local foot
	for _, p in palm:GetChildren() do if p:IsA("BasePart") and (not foot or p.CFrame.Y - p.Size.Y / 2 < foot.CFrame.Y - foot.Size.Y / 2) then foot = p end end
	local fx, fz = foot.CFrame.X, foot.CFrame.Z
	for i, z in { 146, 206, 230, 254, 288, 312, 336 } do
		local n = palm:Clone()
		local T = CF(858 + (i % 3 - 1) * 3, 0, z) * roblox.CFrame.Angles(0, i * 2.1, 0) * CF(-fx, 0, -fz)
		for _, p in n:GetDescendants() do if p:IsA("BasePart") then p.CFrame = T * p.CFrame K.touch(p, "new") end end
		n.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
		n.Parent = beach
		K.touch(n, "new")
	end

	-- a garden in front of the rock, where the dunes were
	local green = K.model(K.find("LosMochis_v4"), "2_JardinDeLaPena")
	K.box(green, "Pasto", 546, 849, 0, 1.1, 352.9, 384, rgb(92, 128, 62), M.Grass)
	K.box(green, "Cantera", 546, 800, 0, 1.5, 352, 352.9, rgb(196, 182, 158), M.Limestone)
	K.box(green, "Cantera", 800, 849, 0, 1.3, 352.5, 352.9, rgb(196, 182, 158), M.Limestone)
	X.green = green
end
