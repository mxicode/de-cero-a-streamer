--!native
-- Edit 018: the horse of the house, for the phones to copy (ReplicatedStorage.CaballoCarrera). The same body as the players' horse
-- (edit 017) without the western saddle, every piece in one color that src/shared/Carrera/Rival paints, and a jockey on its back.
-- Only its chassis is anchored; the legs hang on the joints in Huesos, which src/shared/Vehicle/Horse moves
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local rgb = roblox.Color3.fromRGB
	local storage = B.game:GetService("ReplicatedStorage")
	assert(not storage:FindFirstChild("CaballoCarrera"), "the rival's horse is there already")
	local from = assert(B.game:GetService("ServerStorage").Vehicles:FindFirstChild("Caballo_McAllen"), "no horse of edit 017")
	local m = from:Clone()
	m.Name = "CaballoCarrera"
	for name in m:GetAttributes() do m:SetAttribute(name, nil) end
	for _, c in { "CarrilPublico" } do if m:HasTag(c) then m:RemoveTag(c) end end

	-- what a race horse does without: the heavy saddle with its silver and stirrups, seat, wheels, supports
	local joints = m.Huesos
	for _, name in { "stirrupD", "stirrupI", "Montura", "PlataCabeza", "PlataSilla" } do joints[name]:Destroy() end
	for _, name in { "Montura", "PlataCabeza", "PlataSilla", "EstriboD", "EstriboI", "Seat", "CuerpoColision" } do m[name]:Destroy() end
	for _, p in m:GetChildren() do if p.Name == "Collider" or p.Name == "Tire" or p.Name == "Soporte" then p:Destroy() end end
	local n = 0
	for _, j in joints:GetChildren() do if j.ClassName == "Motor6D" then n += 1 end end
	assert(n == 31, "joints: " .. n)
	joints:SetAttribute("Joints", n)

	local root = m.Chassis
	local base = root.CFrame
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored = p == root
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.Massless = p ~= root
			if p.ClassName == "PartOperation" then p.UsePartColor = true end
		end
	end
	local function piece(name, size, at, color, shape)
		local p = roblox.Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color = name, size, base * at, color
		if shape then p.Shape = shape end
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, false, true, false
		p.Parent = m
		return p
	end
	local function fix(a, b) -- b stays where it is on a
		local w = roblox.Instance.new("Weld")
		w.Name, w.Part0, w.Part1, w.C0 = b.Name, a, b, a.CFrame:ToObjectSpace(b.CFrame)
		w.Parent = joints
	end
	-- its eyes were painted on the head, which has one color now
	for _, k in { 1, -1 } do fix(m.Cabeza, piece("Ojo", V3(0.196, 0.196, 0.196), CF.new(0.262 * k, 4.293, -3.094), rgb(16, 11, 9), Enum.PartType.Ball)) end
	-- the number of its stall on both sides of the cloth, behind the boot
	for _, k in { 1, -1 } do
		local p = piece("Numero", V3(0.02, 0.8, 0.8), CF.new(0.935 * k, 2.62, 0.36), rgb(255, 255, 255))
		p.Transparency = 1
		K.sign(p, k > 0 and "Right" or "Left", "1", rgb(255, 255, 255), { far = 110, high = 0 }).Name = "Texto"
		fix(m.Torso, p)
	end
	-- the jockey (build.sh), crouched over the neck: its own joint, so it can stay level while the back goes up and down
	local rider = B.thing(m, "Jinete", base * CF.new(0, 1.34, 0.10))
	local rest
	for _, p in rider:GetChildren() do
		p.Anchored, p.Massless, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, true, false, false, false, p.Name ~= "Gorra"
		if p.Name == "Resto" then rest = p end
	end
	assert(rest and rider:FindFirstChild("Camisa") and rider:FindFirstChild("Gorra"), "the jockey is not complete")
	fix(rest, rider.Camisa) fix(rest, rider.Gorra)
	local j = roblox.Instance.new("Motor6D")
	j.Name, j.Part0, j.Part1 = "Jinete", root, rest
	j.C0, j.C1 = CF.new(0, 1.34, 0.10), rest.CFrame:ToObjectSpace(base * CF.new(0, 1.34, 0.10))
	j.Parent = rider
	m:SetAttribute("RiderHand", V3(0.37, 3.58, -1.9)) -- where its hands hold the reins
	m.PrimaryPart = root
	m.Parent = storage
	K.touch(m, "new")
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then K.touch(p, "new") end end
	local parts, triangles = 0, 0
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then parts += 1 end end
	print(string.format("rival: %d parts, %d joints", parts, n))
	return m
end
