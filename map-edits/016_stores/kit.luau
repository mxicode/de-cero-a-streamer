--[[
  Building blocks for edit 016 (stores). Coordinates in studs, north = -z, east = +x.
  Everything that is made, changed or taken away goes through here, so the edit can write down a list for verify.py.
]]
return function(roblox, map)
	local V3, CF, rgb, Enum, UDim2, UDim = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum, roblox.UDim2, roblox.UDim
	local K = { map = map, changes = {} }
	local known = {}
	local function look(p) return { p:GetFullName(), p:IsA("BasePart") and p.CFrame.Position or nil, p:IsA("BasePart") and p.Size or nil } end
	function K.touch(p, what)
		local c = known[p]
		if c then
			if c.what ~= "new" then c.what = what == "removed" and what or c.what .. ", " .. what end
			return p
		end
		c = { part = p, was = what ~= "new" and look(p) or nil, what = what }
		known[p] = c
		table.insert(K.changes, c)
		return p
	end

	-- finding what is there (every part that is to be changed has to be exactly where it is expected)
	function K.find(path)
		local at = map
		for name in string.gmatch(path, "[^/]+") do at = assert(at:FindFirstChild(name), "missing: " .. path) end
		return at
	end
	function K.all(parent, name, test)
		local list = {}
		for _, p in parent:GetChildren() do if p.Name == name and (not test or test(p)) then table.insert(list, p) end end
		return list
	end
	function K.at(parent, name, x, y, z) -- the part of that name at that place
		local hit
		for _, p in parent:GetChildren() do
			if p.Name == name and p:IsA("BasePart") and (p.CFrame.Position - V3(x, y, z)).Magnitude < 0.08 then assert(not hit, "twice: " .. name) hit = p end
		end
		return assert(hit, string.format("not found: %s.%s at %.2f %.2f %.2f", parent:GetFullName(), name, x, y, z))
	end
	function K.label(sign) return assert(sign:FindFirstChildWhichIsA("SurfaceGui") and sign:FindFirstChildWhichIsA("SurfaceGui"):FindFirstChildWhichIsA("TextLabel"), "no text: " .. sign:GetFullName()) end

	-- changing
	function K.gone(p)
		assert(p.Parent, "gone already")
		for _, d in p:GetDescendants() do if d:IsA("BasePart") or d:IsA("Model") then K.touch(d, "removed") end end
		K.touch(p, "removed")
		p.Parent = nil
	end
	function K.goneAll(parent, names) -- every child with one of these names; how many
		local want, n = {}, 0
		for _, name in names do want[name] = true end
		for _, p in parent:GetChildren() do if want[p.Name] then K.gone(p) n += 1 end end
		return n
	end
	function K.paint(p, color, material)
		K.touch(p, "color")
		p.Color = color
		if material then p.Material = material end
		return p
	end
	function K.write(sign, text, color, back)
		local label = K.label(sign)
		K.touch(label, "text") K.touch(sign, "text")
		label.Text = text
		if color then label.TextColor3 = color end
		if back then label.BackgroundColor3 = back sign.Color = back end
		return label
	end
	function K.shift(p, dx, dy, dz)
		if p:IsA("BasePart") then K.touch(p, string.format("moved by %g, %g, %g", dx, dy, dz)) p.CFrame = p.CFrame + V3(dx, dy, dz) end
		for _, d in p:GetDescendants() do
			if d:IsA("BasePart") then K.touch(d, string.format("moved by %g, %g, %g", dx, dy, dz)) d.CFrame = d.CFrame + V3(dx, dy, dz) end
		end
	end
	function K.rename(p, name) K.touch(p, "name") p.Name = name end
	function K.into(p, parent) K.touch(p, "other folder") for _, d in p:GetDescendants() do if d:IsA("BasePart") or d:IsA("Model") then K.touch(d, "other folder") end end p.Parent = parent end
	function K.near(m) -- no stand-in from afar for a model that looks different now (it was made with the old look)
		if m:IsA("Model") and m.LevelOfDetail ~= Enum.ModelLevelOfDetail.Disabled then K.touch(m, "no stand-in") m.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled end
		for _, d in m:GetDescendants() do
			if d:IsA("Model") and d.LevelOfDetail == Enum.ModelLevelOfDetail.StreamingMesh then K.touch(d, "no stand-in") d.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled end
		end
	end
	-- a wall (axis = the way it runs, "X" or "Z") gets a hole from..to, up to the height top (and from the height bottom on, if
	-- given): the pieces left, right, above and below stay. Works for walls, linings and skirtings.
	function K.hole(wall, axis, from, to, top, bottom)
		local cf, s = wall.CFrame, wall.Size
		local c = cf.Position
		local long = math.abs(cf.RightVector[axis]) > 0.99 and "X" or "Z"
		assert(math.abs(long == "X" and cf.RightVector[axis] or cf.LookVector[axis]) > 0.99, "not upright: " .. wall:GetFullName())
		local len = s[long]
		local a, b = c[axis] - len / 2, c[axis] + len / 2
		local up, low = c.Y + s.Y / 2, c.Y - s.Y / 2
		local made = {}
		local function piece(a1, b1, y1, y2)
			if b1 - a1 < 0.05 or y2 - y1 < 0.05 then return end
			local p = #made == 0 and wall or wall:Clone()
			if p ~= wall then p.Parent = wall.Parent K.touch(p, "new") else K.touch(p, "a hole") end
			p.Size = long == "X" and V3(b1 - a1, y2 - y1, s.Z) or V3(s.X, y2 - y1, b1 - a1)
			p.CFrame = cf - c + (axis == "X" and V3((a1 + b1) / 2, (y1 + y2) / 2, c.Z) or V3(c.X, (y1 + y2) / 2, (a1 + b1) / 2))
			table.insert(made, p)
		end
		piece(a, math.min(from, b), low, up)
		piece(math.max(to, a), b, low, up)
		piece(math.max(from, a), math.min(to, b), math.max(top, low), up)
		if bottom then piece(math.max(from, a), math.min(to, b), low, math.min(bottom, up)) end
		if #made == 0 then K.gone(wall) end
		return made
	end

	-- making
	local SMOOTH = Enum.SurfaceType.Smooth
	function K.part(parent, name, size, cf, color, material, props)
		local look = cf.LookVector -- (looking from a place to the same place has no direction: Roblox puts such a part nowhere)
		assert(cf.X == cf.X and look.X == look.X and look.Y == look.Y and look.Z == look.Z, "a part without a direction: " .. name)
		local p = roblox.Instance.new(props and props.Class or "Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.TopSurface, p.BottomSurface = SMOOTH, SMOOTH
		local thin = math.min(size.X, size.Y, size.Z) < 0.35
		p.CastShadow = not thin and p.Material ~= Enum.Material.Neon and p.Material ~= Enum.Material.Glass
		p.CanCollide = not thin
		p.CanTouch = false
		if p.Material == Enum.Material.Neon then p.CanCollide = false end
		for k, v in props or {} do if k ~= "Class" then p[k] = v end end
		if not p.CanCollide and (not props or props.CanQuery == nil) then p.CanQuery = false end
		p.Parent = parent
		return K.touch(p, "new")
	end
	-- a box from its edges
	function K.box(parent, name, x1, x2, y1, y2, z1, z2, color, material, props)
		return K.part(parent, name, V3(x2 - x1, y2 - y1, z2 - z1), CF.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2), color, material, props)
	end
	-- an upright round piece standing on y
	function K.round(parent, name, x, y, z, height, wide, color, material, props)
		local p = K.part(parent, name, V3(height, wide, wide), CF.new(x, y + height / 2, z) * CF.Angles(0, 0, math.pi / 2), color, material, props)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	function K.ball(parent, name, x, y, z, wide, color, material, props)
		local p = K.part(parent, name, V3(wide, wide, wide), CF.new(x, y, z), color, material, props)
		p.Shape = Enum.PartType.Ball
		return p
	end
	function K.model(parent, name) local m = roblox.Instance.new("Model") m.Name = name m.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled m.Parent = parent return K.touch(m, "new") end
	-- letters on one side of a part. far = how close one has to be to see them (phones have little room for drawn letters)
	function K.sign(p, face, text, color, o)
		o = o or {}
		local g = roblox.Instance.new("SurfaceGui")
		g.Face = Enum.NormalId[face]
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = o.dots or 30
		g.LightInfluence = o.lit and 1 or 0
		g.Brightness = o.bright or 1.15
		g.MaxDistance = o.far or 300
		g.ClipsDescendants = false
		g.Parent = p
		local t = roblox.Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.BorderSizePixel = UDim2.new(1, 0, 1, 0), 1, 0
		t.Text, t.TextColor3, t.TextScaled, t.RichText = text, color, true, o.rich or false
		t.FontFace = roblox.Font.fromEnum(o.font or Enum.Font.GothamBlack)
		t.TextXAlignment = o.left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		t.Parent = g
		local pad = roblox.Instance.new("UIPadding")
		local side, high = UDim.new(o.side or 0.04, 0), UDim.new(o.high or 0.12, 0)
		pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = side, side, high, high
		pad.Parent = t
		return t
	end
	-- a board with several texts. list = { name, text, color, x, y, w, h (parts of the board) , left }
	function K.board(p, face, back, list, o)
		o = o or {}
		local first = K.sign(p, face, "", list[1][3], o)
		local g = first.Parent
		first.Parent = nil
		for _, q in list do
			local t = first:Clone()
			t:ClearAllChildren()
			t.Name, t.Text, t.TextColor3 = q[1], q[2], q[3]
			t.Position, t.Size = UDim2.new(q[4], 0, q[5], 0), UDim2.new(q[6], 0, q[7], 0)
			t.TextXAlignment = q[8] and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
			t.Parent = g
		end
		p.Color = back
		return g
	end
	function K.light(p, brightness, range, color, always)
		local l = roblox.Instance.new("PointLight")
		l.Brightness, l.Range, l.Color, l.Shadows = brightness, range, color, false
		if always ~= false then l:SetAttribute("AlwaysOn", true) end
		l.Parent = p
		return l
	end
	function K.tag(p, tag, attributes)
		p:AddTag(tag)
		for k, v in attributes or {} do p:SetAttribute(k, v) end
		return p
	end
	function K.business(m, name, kind, side)
		K.touch(m, "business")
		return K.tag(m, "Business", { BusinessName = name, BusinessType = kind, Owner = "", Side = side })
	end
	-- somebody who works there, like the ones of Speeding Vibes. angle: 0 = looks north (-z), 90 = west, 180 = south, -90 = east
	function K.person(parent, name, x, y, z, angle, o)
		o = o or {}
		local m = K.model(parent, name)
		local at = CF.new(x, y, z) * CF.Angles(0, math.rad(angle), 0)
		local shirt, pants, skin, cap = o.shirt or rgb(16, 16, 18), o.pants or rgb(44, 44, 48), o.skin or rgb(196, 150, 110), o.cap
		local soft = Enum.Material.Fabric
		for _, s in { -0.5, 0.5 } do
			K.part(m, "Pierna", V3(0.95, 2, 0.95), at * CF.new(s, 1.5, 0), pants, soft)
			K.part(m, "Bota", V3(1, 0.5, 1.2), at * CF.new(s, 0.3, -0.1), rgb(240, 240, 240), nil, { CanCollide = false })
			K.part(m, "Brazo", V3(1, 2, 1), at * CF.new(s * 3, 3.5, 0), o.sleeves and shirt or skin, o.sleeves and soft or nil, { CanCollide = false })
			if not o.sleeves then K.part(m, "Manga", V3(1.04, 0.9, 1.04), at * CF.new(s * 3, 4.08, 0), shirt, soft, { CanCollide = false }) end
			K.part(m, "Ojo", V3(0.14, 0.2, 0.04), at * CF.new(s * 0.5, 5.2, -0.58), rgb(20, 16, 14), nil, { CanCollide = false })
		end
		K.part(m, "Torso", V3(2, 2, 1), at * CF.new(0, 3.5, 0), shirt, soft)
		K.part(m, "Cabeza", V3(1.15, 1.15, 1.15), at * CF.new(0, 5.1, 0), skin, nil, { CanCollide = false })
		if cap then
			K.part(m, "Gorra", V3(1.3, 0.45, 1.3), at * CF.new(0, 5.85, 0), cap, soft, { CanCollide = false })
			K.part(m, "Visera", V3(1.2, 0.12, 0.8), at * CF.new(0, 5.7, -0.95), cap, soft, { CanCollide = false })
		else
			K.part(m, "Pelo", V3(1.25, 0.5, 1.25), at * CF.new(0, 5.75, 0.05), o.hair or rgb(30, 22, 18), soft, { CanCollide = false })
			K.part(m, "Pelo", V3(1.25, 0.9, 0.3), at * CF.new(0, 5.25, 0.55), o.hair or rgb(30, 22, 18), soft, { CanCollide = false })
		end
		if o.apron then
			K.part(m, "Mandil", V3(1.7, 2.6, 0.12), at * CF.new(0, 2.95, -0.56), o.apron, soft, { CanCollide = false })
		end
		return m
	end
	return K
end
