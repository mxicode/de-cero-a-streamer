--!native
-- Edit 019: what goes: the old tents, tires and lamps that hung in the air, the two old start lights, flat stripes that were meant as stairs,
-- four square lamp posts. What moves: the string of bulbs (it hung over the edge of the asphalt) and the benches (they looked away from the strip)
return function(K, roblox, B)
	local CF = roblox.CFrame
	local old = B.old
	local v3 = K.find("LosMochis_v4/10_Arrancones/Arrancones_v4_3")
	local function count(n, want, what) assert(n == want, string.format("%s: %d, not %d", what, n, want)) end

	count(K.goneAll(v3, { "PataCarpa", "Carpa", "CajaHerramienta", "Llanta", "LetreroPits" }), 12 + 3 + 3 + 9 + 1, "tents")
	local n = 0
	for _, m in { old, v3 } do
		for _, p in K.all(m, "Foco") do if math.abs(p.CFrame.X - 453.6) < 0.01 then K.gone(p) n += 1 end end
	end
	count(n, 20, "floating lamps")
	count(K.goneAll(v3, { "TorreLuz", "Reflector" }), 8, "lamp posts")
	count(K.goneAll(v3, { "Escalera" }), 5, "stripes")
	K.gone(K.find("LosMochis_v4/10_Arrancones/ArranconesPro/Arbol_Salida"))

	-- the string of bulbs along the strip: behind the barrier. Its first pieces hung where one comes onto the strip on foot
	local moved, gone = 0, 0
	for _, p in old:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "PosteFoco" or p.Name == "Cable" or p.Name == "Foco") and math.abs(p.CFrame.Z - 502) < 0.5 then
			if p.CFrame.X < 507 then K.gone(p) gone += 1 else K.shift(p, 0, 0, 8) moved += 1 end
		end
	end
	print(string.format("   string of bulbs: %d moved, %d gone", moved, gone))
	-- the benches in front of the stands look at the strip now
	for _, p in K.all(v3, "BancaAndador") do
		K.touch(p, "turned")
		p.CFrame = p.CFrame * CF.Angles(0, math.pi, 0)
	end
end
