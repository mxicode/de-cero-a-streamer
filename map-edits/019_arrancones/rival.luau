--!native
-- Edit 019: what the phones copy (ReplicatedStorage.ArranconesCarrera): the seven cars one races against, each with its driver and its four
-- wheels loose, and La Chispa's five poses. Nothing of it stands in the world. src/shared/Arranque/Car moves a copy by its chassis and turns the
-- wheels with the joints in Ruedas
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local M, rgb = B.M, roblox.Color3.fromRGB
	local storage = B.game:GetService("ReplicatedStorage")
	assert(not storage:FindFirstChild("ArranconesCarrera"), "the cars of the races are there already")
	local folder = roblox.Instance.new("Folder")
	folder.Name = "ArranconesCarrera"
	folder.Parent = storage
	K.touch(folder, "new")
	-- the brake lamps (cars.py): x from, x to, y from, y to, z
	local LAMPS = {
		Pulga = { { 2.18, 2.62, 1.96, 2.40, 6.26 } }, Cafetera = { { 2.06, 2.89, 2.08, 2.84, 7.80 } }, Bala = { { 1.40, 1.98, 2.50, 3.00, 6.52 }, { 2.05, 2.95, 2.50, 3.00, 6.45 } },
		Consentida = { { 2.66, 3.19, 2.12, 3.13, 8.68 } }, Caprichito = { { -3.05, 3.05, 2.57, 2.73, 7.64 } }, Alacran = { { 1.18, 1.59, 2.48, 2.89, 8.44 }, { 1.78, 2.19, 2.48, 2.89, 8.44 }, { 2.38, 2.79, 2.48, 2.89, 8.44 } },
	}
	local HIGH = 1.6 -- the chassis is this high over the road (attribute RideHeight)
	local names = {}
	for name in M.CARS do table.insert(names, name) end
	table.sort(names)
	local parts = 0
	for _, name in names do
		local w = M.CARS[name]
		local m = roblox.Instance.new("Model")
		m.Name = name
		local function piece(p, cast)
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, false, true, cast or false
			p.Parent = m
			return p
		end
		local function plain(what, size, at, color, material)
			local p = roblox.Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Color, p.Material = what, size, at, color, material or Enum.Material.SmoothPlastic
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			return piece(p)
		end
		local root = plain("Chassis", V3(3, 1, 6), CF.new(0, HIGH, 0), rgb(40, 40, 40))
		root.Transparency, root.Anchored, root.Massless = 1, true, false
		m.PrimaryPart = root
		local joints = roblox.Instance.new("Folder")
		joints.Name = "Ruedas"
		joints.Parent = m
		local function fix(b, on)
			local j = roblox.Instance.new("Weld")
			j.Name, j.Part0, j.Part1, j.C0 = b.Name, on or root, b, (on or root).CFrame:ToObjectSpace(b.CFrame)
			j.Parent = joints
			return j
		end
		-- body, glass, driver
		for _, p in B.made(name):GetChildren() do
			if p.Name == "Pintura" or p.Name == "Resto" or p.Name == "Vidrio" then
				local q = piece(p:Clone(), p.Name ~= "Vidrio")
				if q.Name == "Vidrio" then q.Name, q.Transparency = "Cristal", 0.4 end
				if q.Name == "Pintura" then q.Reflectance = 0.06 end
				fix(q)
			end
		end
		for _, p in B.made("P_" .. name):GetChildren() do
			local q = p:Clone()
			q.CFrame = CF.new(w.seat[1], w.seat[2] + 0.34 - 2.1, w.seat[3] + 0.1) * p.CFrame
			q.Name = "Piloto_" .. p.Name
			fix(piece(q))
		end
		-- wheels: each one turns around its own middle; the outer side of the model is +x, so the left ones are turned around
		for _, q in { { "F", 1 }, { "F", -1 }, { "T", 1 }, { "T", -1 } } do
			local front = q[1] == "F"
			local wheel = piece(B.made(name):FindFirstChild("Rueda_" .. q[1]):Clone(), true)
			local r = front and w.rf or w.rr
			local at = CF.new(q[2] * (front and w.xf or w.xr), r, front and w.zf or w.zr)
			wheel.CFrame = at * (q[2] < 0 and CF.Angles(0, math.pi, 0) or CF.new()) * wheel.CFrame
			wheel.Name = "Rueda_" .. q[1] .. (q[2] > 0 and "D" or "I")
			local j = roblox.Instance.new("Motor6D")
			j.Name, j.Part0, j.Part1 = wheel.Name, root, wheel
			j.C0, j.C1 = root.CFrame:ToObjectSpace(at), wheel.CFrame:ToObjectSpace(at)
			j.Parent = joints
		end
		-- the ends of the exhaust (flames come out here: Effects) and the lamps that light up when it brakes
		local extras = roblox.Instance.new("Folder")
		extras.Name = "GarageExtras"
		extras.Parent = m
		local tips = plain("Escape", V3(0.2, 0.2, 0.2), root.CFrame, rgb(40, 40, 40))
		tips.Transparency = 1
		fix(tips)
		tips.Parent = extras
		for _, e in w.pipes do
			-- the back side of the mark points where the gas goes: backwards, to the side (La Consentida), up and out (the star)
			local out = V3(0, 0, 1)
			if name == "Consentida" then out = V3(e[1] > 0 and 1 or -1, 0, 0.5) elseif name == "Dragster" then out = V3(e[1] > 0 and 0.55 or -0.55, 0.75, 0.6) end
			local a, at = roblox.Instance.new("Attachment"), V3(e[1], e[2], e[3])
			a.Name = "Flama"
			a.CFrame = root.CFrame:ToObjectSpace(CF.new(at, at - out))
			a:SetAttribute("Ancho", name == "Dragster" and 0.5 or 0.4)
			a.Parent = tips
		end
		for _, l in LAMPS[name] or {} do -- x from and to, y from and to, z: on both sides, or one all across
			for _, side in (l[1] < 0 and { 1 } or { 1, -1 }) do
				fix(plain("Calavera", V3(l[2] - l[1], l[4] - l[3], 0.06), CF.new(side * (l[1] + l[2]) / 2, (l[3] + l[4]) / 2, l[5]), rgb(176, 22, 24)))
			end
		end
		for k, v in { HalfLength = w.back, RideHeight = HIGH, Auto = name } do m:SetAttribute(k, v) end
		m.Parent = folder
		K.touch(m, "new")
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then K.touch(p, "new") parts += 1 end end
	end
	-- La Chispa's poses, feet at the middle of the model: waits, points to one, points to the other, flag up, flag down
	for i = 1, 5 do
		local m = B.made("Chispa" .. i):Clone()
		m.Name = "Chispa" .. i
		for _, p in m:GetChildren() do p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false parts += 1 K.touch(p, "new") end
		m.Parent = folder
		K.touch(m, "new")
	end
	print(string.format("   for the phones: %d cars, 5 poses, %d parts", #names, parts))
end
