-- Around the drawing: the parts the driving needs (the same ones, in the same places, as the simple motorcycle had),
-- and the numbers other scripts read from the model. Comes back as a model file (see pack.py).
local t0 = os.clock()
local model = build(S, only)
local V = Vector3.new

local function solid(name, size, at, props)
	local p = Instance.new(props and props.Class or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(at)
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(40, 40, 44)
	p.Transparency = 1
	p.CastShadow = false
	for k, v in pairs(props or {}) do if k ~= "Class" then p[k] = v end end
	p.Parent = model
	return p
end
local GHOST = { CanCollide = false, CanTouch = false, CanQuery = false, Massless = true }
local function with(t, more) local o = table.clone(t) for k, v in pairs(more) do o[k] = v end return o end

local chassis = solid("Chassis", V(1.6, 0.4, 4.6), V(0, 0, 0))
for _, z in ipairs({ -2.1, 2.1 }) do
	solid("Collider", V(2.4, 2.4, 2.4), V(0, -0.15, z), { Shape = Enum.PartType.Ball, CanQuery = false })
	-- the wheel the driving works with; what you see (Cubierta, Tacos, Rim, Rayo...) turns with it
	solid("Tire", V(0.5, 2.4, 2.4), V(0, -0.15, z), with(GHOST, { Shape = Enum.PartType.Cylinder }))
end
for _, x in ipairs({ -1, 1 }) do solid("Soporte", V(1, 1, 1), V(x, -0.85, 0.3), { Shape = Enum.PartType.Ball, CanQuery = false }) end
local box = solid("CuerpoColision", V(1.52, 2.65, 6), V(0, 1.675, 0.2), { CanTouch = false, CanQuery = false, Massless = true })
box:SetAttribute("Exacta", true)
local seat = solid("Seat", V(1.4, 0.5, 2), V(0, 1.35, 1.0), { Class = "VehicleSeat", Material = Enum.Material.Fabric, Massless = true, MaxSpeed = 0, Torque = 0, HeadsUpDisplay = false })
seat:SetAttribute("IsMoped", true)

model.PrimaryPart = chassis
model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
for name, value in pairs({
	IsMoped = true,
	Rake = 27, Trail = 0.27, SwingPivot = V(0, 0.02, 0.55),
	RiderHip = V(0, 1.85, 1.0), RiderHand = V(1.1, 2.755, -0.554), RiderGrip = V(0.44, 0.021, 0.12).Unit, RiderFoot = V(0.93, 0.1, 0.42),
	PlateAt = CFrame.new(0, 1.19, 3.07) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, 0, 0.022), NumberAt = V(0.432, 1.15, 0.84),
	PipeAt = CFrame.lookAt(V(0.52, 1.16, 2.28), V(0.49, 0.645, 0.8)), GlowAt = V(0, -0.6, -0.05), StrobeRear = V(0, 1.99, 2.9), StrobeFront = V(0, 2.72, -1.2),
}) do model:SetAttribute(name, value) end

-- small things don't need a shadow of their own
local SHADOW = {}
for _, n in ipairs({ "Cubierta", "Tacos", "Rim", "Horquilla", "Column", "Fuelle", "Handlebar", "PaintManos", "Espejos", "FrontShield", "FrontFender", "Cuadro", "Motor", "CajaAire", "Cubrecarter", "Header", "Mofle", "Basculante", "PaintTanque", "PaintDeflector", "Asiento", "PaintCostado", "RearFender", "BaseTrasera", "Estribos" }) do SHADOW[n] = true end
for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then p.CastShadow = SHADOW[p.Name] == true end end

local triangles, n = 0, 0
for _, p in ipairs(model:GetChildren()) do
	n += 1
	if p:IsA("PartOperation") then triangles += p.TriangleCount print(string.format("%-16s %5d triangles  %s", p.Name, p.TriangleCount, tostring(p.Size))) end
end
local data = game:GetService("SerializationService"):SerializeInstancesAsync({ model })
print(string.format("%d parts, %d triangles, %d steps, %.1f s, %d bytes", n, triangles, S.ops, os.clock() - t0, buffer.len(data)))
return { BinaryOutput = data }
