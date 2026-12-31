-- Runs in Roblox's cloud (pack.py puts META, BONES, BIT, STRAP and DATA in front of it). Every piece goes once through the engine:
-- that gives it a proper mass and proves that Roblox accepts its shape. Then come the parts the driving needs, the joints, the reins.
local t0 = os.clock()
local pieces = game:GetService("SerializationService"):DeserializeInstancesAsync(game:GetService("EncodingService"):Base64Decode(buffer.fromstring(DATA)))
local Geometry = game:GetService("GeometryService")
local model = Instance.new("Model")
model.Name = "Caballo"
local big = Instance.new("Part")
big.Size, big.Anchored, big.Parent = V(40, 40, 40), true, workspace
local HOW = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false }
local byName, off, triangles, nth = {}, 0, 0, 0
for _, m in ipairs(META) do
	local bodies, count = {}, 0
	for b = 1, m.bodies do
		nth += 1
		local raw = pieces[nth]
		assert(raw.Name == m.name, "wrong order: " .. raw.Name)
		raw.Parent = workspace
		big.CFrame = raw.CFrame
		local made = Geometry:IntersectAsync(raw, { big }, HOW)
		assert(#made == 1, m.name .. ": came back in " .. #made .. " pieces")
		-- (it may leave out a triangle nobody could see)
		assert(math.abs(made[1].TriangleCount - raw.TriangleCount) <= 8, string.format("%s, body %d: %d triangles, came back with %d", m.name, b, raw.TriangleCount, made[1].TriangleCount))
		assert((made[1].Position - raw.Position).Magnitude < 1e-3 and (made[1].Size - raw.Size).Magnitude < 1e-3, m.name .. " moved")
		made[1].Parent = workspace
		raw:Destroy()
		bodies[b] = made[1]
	end
	local p = table.remove(bodies, 1)
	if #bodies > 0 then
		local made = Geometry:UnionAsync(p, bodies, HOW)
		assert(#made == 1, m.name .. ": the union came back in " .. #made .. " pieces")
		print(string.format("%-12s %d bodies, %d triangles drawn, %d after joining them", m.name, m.bodies, m.triangles, made[1].TriangleCount))
		p:Destroy()
		for _, b in ipairs(bodies) do b:Destroy() end
		p = made[1]
	end
	off = math.max(off, (p.Position - m.at).Magnitude)
	assert(p.Mass == p.Mass and p.Mass > 0, m.name .. " has no mass")
	p.Name = m.name
	p.Material = Enum.Material[m.material]
	p.SmoothingAngle = m.smooth
	p.UsePartColor = false
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
	p.CastShadow = not (string.find(m.name, "Plata") or string.find(m.name, "Brida") or string.find(m.name, "Copete"))
	p.Parent = model
	byName[m.name] = p
	triangles += p.TriangleCount
end
assert(nth == #pieces, "pieces left over")
big:Destroy()

local function solid(name, size, at, props)
	local p = Instance.new(props and props.Class or "Part")
	p.Name, p.Size, p.CFrame, p.Anchored = name, size, CFrame.new(at), true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material, p.Color, p.Transparency, p.CastShadow = Enum.Material.SmoothPlastic, Color3.fromRGB(40, 40, 44), 1, false
	for k, v in pairs(props or {}) do if k ~= "Class" then p[k] = v end end
	p.Parent = model
	return p
end
-- what the simulation and the server work with: the same parts in the same places as the motorcycle's (013_motorcycle), so it
-- runs, climbs and stands like it
local chassis = solid("Chassis", V(1.6, 0.4, 4.6), V(0, 0, 0))
for _, z in ipairs({ -2.1, 2.1 }) do
	solid("Collider", V(2.4, 2.4, 2.4), V(0, -0.15, z), { Shape = Enum.PartType.Ball, CanQuery = false })
	solid("Tire", V(0.5, 2.4, 2.4), V(0, -0.15, z), { Shape = Enum.PartType.Cylinder, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true })
end
-- (a horse weighs more than a motorcycle, and low: its rider sits 2 studs higher, and with the weight up there it was thrown
-- back 20 studs by a wall. So its center of mass is where the motorcycle's is. How it drives doesn't change with it)
local HEAVY = PhysicalProperties.new(12.2, 0.2, 0.5)
for _, x in ipairs({ -1, 1 }) do solid("Soporte", V(1, 1, 1), V(x, -0.85, 0.3), { Shape = Enum.PartType.Ball, CanQuery = false, CustomPhysicalProperties = HEAVY }) end
local box = solid("CuerpoColision", V(1.52, 3.25, 6), V(0, 1.975, 0.2), { CanTouch = false, CanQuery = false, Massless = true })
box:SetAttribute("Exacta", true)
local seat = solid("Seat", V(1.2, 0.4, 1), V(0, 3.45, 0.08), { Class = "VehicleSeat", Massless = true, MaxSpeed = 0, Torque = 0, HeadsUpDisplay = false })
seat:SetAttribute("IsMoped", true)

-- the bones: one joint each, from the chassis; the other pieces of a bone ride on its first one
local folder = Instance.new("Folder")
folder.Name = "Huesos"
local lead, joints = {}, 0
for _, m in ipairs(META) do
	local p, at = byName[m.name], CFrame.new(BONES[m.bone])
	local j
	if not lead[m.bone] then
		lead[m.bone] = p
		j = Instance.new("Motor6D")
		j.Part0, j.Part1, j.C0, j.C1 = chassis, p, at, p.CFrame:Inverse() * at
		j.Name = m.bone
		joints += 1
	else
		j = Instance.new("Weld")
		j.Part0, j.Part1, j.C0 = lead[m.bone], p, lead[m.bone].CFrame:Inverse() * p.CFrame
		j.Name = m.name
	end
	j.Parent = folder
end
folder:SetAttribute("Joints", joints)
folder.Parent = model

-- the reins: from the bit to the hands (Horse moves the ends that are held)
for _, side in ipairs({ { "D", 1 }, { "I", -1 } }) do
	local k = V(side[2], 1, 1)
	local function hook(name, part, at, along)
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = part.CFrame:ToObjectSpace(CFrame.fromMatrix(at * k, along.Unit, along.Unit:Cross(Vector3.xAxis).Unit))
		a.Parent = part
		return a
	end
	local rein = Instance.new("Beam")
	rein.Name = "Rienda" .. side[1]
	rein.Attachment0 = hook("Freno" .. side[1], byName.Cabeza, BIT, V(0, -0.35, 0.94))
	rein.Attachment1 = hook("Mano" .. side[1], byName.Torso, V(0.34, 4.02, -0.80), V(0, 0.25, 0.97))
	rein.CurveSize0, rein.CurveSize1 = 0.9, 0.9
	rein.Width0, rein.Width1 = 0.085, 0.085
	rein.Segments, rein.FaceCamera = 12, true
	rein.Color, rein.Transparency = ColorSequence.new(STRAP), NumberSequence.new(0)
	rein.LightEmission, rein.LightInfluence = 0, 1
	rein.Parent = byName.Cabeza
end

model.PrimaryPart = chassis
model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
for name, value in pairs({
	IsMoped = true, VehicleKey = "Caballo", HalfLength = 3.9, HalfWidth = 1.2,
	-- the rider, moving with the back: seat, hands with the reins, soles in the stirrups
	RiderHip = V(0, 3.72, 0.08), RiderHand = V(0.42, 4.55, -0.70), RiderGrip = V(0.86, 0.10, 0.5).Unit, RiderFoot = V(1.13, 1.85, -0.16),
	-- the name on the back of the saddle
	PlateAt = CFrame.new(0, 3.70, 0.575) * CFrame.Angles(math.rad(22.8), 0, 0),
}) do model:SetAttribute(name, value) end

local n = 0
for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then n += 1 end end
local data = game:GetService("SerializationService"):SerializeInstancesAsync({ model })
print(string.format("%s: %d parts, %d joints, %d triangles, largest difference to what was drawn %.5f, %.1f s, %d bytes", LOOK, n, joints, triangles, off, os.clock() - t0, buffer.len(data)))
return { BinaryOutput = data }
