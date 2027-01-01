--!native
-- Edit 018: what goes, and what moves
return function(K, roblox, B)
	local V3, CF = roblox.Vector3.new, roblox.CFrame
	local old, M = B.old, B.Carril
	local function box(p, x1, x2, z1, z2) local c = p.CFrame return c.X > x1 and c.X < x2 and c.Z > z1 and c.Z < z2 end

	-- 1. the short track inside the walls: dirt, gate, line, tower, its rails; the block horses (sculpted ones come instead)
	local n = K.goneAll(old, { "Carril", "PostePartidor", "VigaPartidor", "PasilloPartidor", "Compuerta", "LetreroPartidor", "Raya", "PosteMeta", "LetreroMeta", "TorreJueces", "TorreFranja",
		"VentanaJueces", "TechoJueces", "LetreroJueces", "Escalera", "Caballo", "TorreBocina" })
	assert(n == 1 + 3 + 1 + 1 + 4 + 1 + 1 + 2 + 1 + 1 + 1 + 1 + 1 + 1 + 1 + 14 + 2, "the old track is not what it was: " .. n)
	local warm = K.find("LosMochis_v4/15_Carril_Caballos/Corral_Calentamiento")
	for _, m in warm:GetChildren() do if m.Name == "Caballo" then K.gone(m) end end
	for _, name in { "PosteTubo", "Tubo" } do
		for _, p in K.all(old, name) do
			-- the rails of the track, and the corral that stood where the avenue goes through now
			if box(p, 90, 290, 494, 526) or box(p, 152.4, 215, 526, 584) then K.gone(p) end
		end
	end
	-- the bales in front of the stable stood in the way as well
	for _, p in K.all(old, "Paca") do K.shift(p, 0, 0, 8) end
	for _, p in K.all(old, "Agua") do if p.CFrame.X > 150 then K.gone(p) end end
	for _, p in K.all(old, "Bebedero") do if p.CFrame.X > 150 then K.gone(p) end end

	-- 2. what stood in the avenue (x 179 to 205)
	for _, name in { "PosteReflector", "Reflector" } do
		for _, p in K.all(old, name) do
			if math.abs(p.CFrame.X - 188) < 0.5 then K.shift(p, 22, 0, -10) elseif math.abs(p.CFrame.X - 182) < 0.5 then K.shift(p, -7.4, 0, 3) end
		end
	end
	for _, p in K.all(old, "PosteFoco") do if math.abs(p.CFrame.X - 190) < 0.5 then K.gone(p) end end

	-- 3. the wall in the south opens: four sheets of it
	for _, name in { "Lamina", "PosteLamina" } do
		for _, p in K.all(old, name) do if p.CFrame.Z > 584.5 and p.CFrame.X > M.CROSS[1] - 3.5 and p.CFrame.X < M.CROSS[2] + 3.5 then K.gone(p) end end
	end

	-- 4. the two stands go to the new line
	for _, name in { "GradaEscalon", "AsientoGrada", "PosteLona", "LonaGradas", "Barandal", "LonaSponsor", "LonaSponsor2" } do
		for _, p in K.all(old, name) do
			assert(box(p, 110, 264, 478, 496), "not part of the stands: " .. name)
			K.shift(p, p.CFrame.X < 187 and 120 or 98, 0, 141.2)
		end
	end
	K.write(old.LonaSponsor, "CARRIL LOS MOCHIS · 200 VARAS")
	K.write(old.LonaSponsor2, "CARRERAS EN LA RAYA")

	-- 5. cactus, mesquites and rocks of the land move onto the hills around the track
	local a = M.AREA
	B.plants = {}
	for _, p in K.find("Expansion_OffRoad/Paisaje"):GetChildren() do
		local x, z, low, count = 0, 0, math.huge, 0
		for _, q in p:IsA("BasePart") and { p } or p:GetDescendants() do
			if q:IsA("BasePart") then x += q.CFrame.X z += q.CFrame.Z count += 1 low = math.min(low, q.CFrame.Y - (p == q and 0 or q.Size.Y / 2)) end
		end
		x, z = x / count, z / count
		if M.inside({ a[1], a[2], a[3], a[4] + 4 }, x, z) then table.insert(B.plants, { it = p, x = x, z = z, kind = p.Name }) end
	end
	print("   plants and rocks to move:", #B.plants)
end
