--[[
  What goes away for the plaza: the old plaza with the Parroquia, the market and the museum, the dunes El Ingenio with what stood on them
  (only those), the street between them and its sidewalks, poles and lights. Every group has to have exactly as many parts as expected.
]]
return function(X)
	local K, map = X.K, X.map
	local function box(p)
		local cf, s = p.CFrame, p.Size
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local c = cf.Position
		local ex = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2
		local ez = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
		return c.X - ex, c.X + ex, c.Z - ez, c.Z + ez, c.X, c.Z, c.Y
	end
	X.box = box
	local function parts(o)
		local n = o:IsA("BasePart") and 1 or 0
		for _, d in o:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
		return n
	end
	X.parts = parts
	-- a part, or the first part of a model: where it is
	local function at(o)
		local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
		if not p then return nil end
		return p
	end
	X.at = at
	local total = 0
	local function gone(o) total += parts(o) K.gone(o) end
	local function whole(path, n)
		local o = K.find(path)
		local have = parts(o)
		assert(have == n, string.format("%s: %d parts instead of %d", path, have, n))
		gone(o)
	end
	-- the children of a folder that pass
	local function some(path, names, n, test)
		local want = {}
		for _, name in names do want[name] = true end
		local list = {}
		for _, o in K.find(path):GetChildren() do
			if want[o.Name] then
				local p = at(o)
				if p and test(box(p)) then table.insert(list, o) end
			end
		end
		assert(#list == n, string.format("%s %s: %d instead of %d", path, table.concat(names, "/"), #list, n))
		for _, o in list do gone(o) end
	end
	local function within(a, b, c, d) return function(x0, x1, z0, z1) return x0 >= a - 0.05 and x1 <= b + 0.05 and z0 >= c - 0.05 and z1 <= d + 0.05 end end
	local function middle(a, b, c, d) return function(_, _, _, _, x, z) return x > a and x < b and z > c and z < d end end

	whole("LosMochis_v4/2_Centro", 140)
	whole("LosMochis_v4/3_Mercado_Museo", 336)
	whole("Beach/Mirador_Dunas", 15)
	whole("Beach/MaleconMarker", 1)
	-- the dunes: 17 of its bushes stand behind the rock, next to the horse track, and stay
	local dunes, n = K.find("LosMochis_v4/12_Dunas_ElIngenio"), 0
	for _, o in dunes:GetChildren() do
		local _, _, _, _, _, z = box(at(o))
		if z < 376 then n += parts(o) gone(o) end
	end
	assert(n == 161 and parts(dunes) == 17, "the dunes are not as they were: " .. n)

	-- the street between the old plaza and the gym
	some("LosMochis_v4/Calles", { "Av_Estadio_Norte" }, 1, within(642, 698, 44, 252))
	some("LosMochis_v4/Calles", { "Av_Estadio_Norte_Line", "EdgeLine" }, 4, within(642, 698, 63, 252))
	some("Q2_Calles/Marcas", { "Carril", "Coladera", "Alcantarilla" }, 14, within(642, 686, 72, 243))
	some("Q2_Calles/PasosPeatonales", { "Cebra", "LineaAlto" }, 8, within(644, 697.2, 52, 63.4))
	some("Q2_Calles/Banquetas", { "Banqueta", "Bordillo" }, 10, function(x0, x1, z0, z1) return z0 >= 63.9 and z1 <= 252.1 and ((x0 >= 629.9 and x1 <= 642.1) or (x0 >= 697.9 and x1 <= 710.1)) end)
	some("Q2_Calles/Banquetas", { "Banqueta", "Bordillo", "Esquina" }, 6, function(x0, x1, z0, z1) return z0 >= 43.9 and z1 <= 64.1 and z1 - z0 > 10 and ((x0 >= 621.9 and x1 <= 642.1) or (x0 >= 697.9 and x1 <= 718.1)) end)
	some("Q2_Calles/PostesLuz", { "Cable" }, 24, within(708, 715, 51, 136.1))
	some("Q2_Calles/PostesLuz", { "PosteLuz" }, 2, middle(708, 715, 51, 136))
	some("Q2_Calles/Mobiliario", { "Banca", "Basurero", "Hidrante" }, 5, middle(560, 790, 60, 352))
	some("Q2_Calles/Semaforos", { "PosteSemaforo" }, 1, middle(676, 704, 52, 64))
	some("Props", { "Streetlight" }, 6, middle(798, 806, 80, 300))
	-- what the houses wore that go away (walls, windows and roofs are in folders of their own)
	local function on(_, _, _, _, x, z) return x > 540 and x < 640 and ((z > -156 and z < -60) or (z > 140 and z < 200)) end
	some("Q3_Edificios/Muros", { "Mancha", "Zoclo", "Bajante" }, 53, on)
	some("Q3_Edificios/Azoteas", { "Ventila", "VentilaTapa", "Remate", "ClimaAzotea", "Antena", "Tendedero" }, 29, on)
	some("Q3_Edificios/Ventanas", { "MiniSplit", "Travesano", "Parteluz", "Jamba", "Repisa", "Dintel" }, 14, on)
	print("cleared " .. total .. " parts")
end
