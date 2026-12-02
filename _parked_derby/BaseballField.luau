-- Builds the baseball field at runtime (home plate sits on the part named
-- "BaseballFieldAnchor" in Workspace; the field faces that part's -Z direction).
-- If a model named "BaseballField" already exists it is reused untouched.

local Workspace = game:GetService("Workspace")

---------------------------------------------------------------- settings (1 stud = 1 ft)
local FOUL_DIST   = 330
local CENTER_DIST = 400
local FENCE_H     = 10
local TRACK_W     = 15

local GRASS  = Color3.fromRGB(58, 125, 44)
local GRASS2 = Color3.fromRGB(70, 140, 52)
local DIRT   = Color3.fromRGB(176, 124, 78)
local WHITE  = Color3.fromRGB(245, 245, 245)
local WALL   = Color3.fromRGB(24, 74, 44)
local YELLOW = Color3.fromRGB(255, 214, 0)

---------------------------------------------------------------- origin
local function build()
local anchor = Workspace:FindFirstChild("BaseballFieldAnchor")
if not anchor then
	warn("BaseballField: no part named BaseballFieldAnchor in Workspace, building at 0,0,0")
end
local anchorCF = anchor and anchor.CFrame or CFrame.new(0, 0, 0)
local _, yaw = anchorCF:ToOrientation()
local origin = anchorCF.Position
if anchor then
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { anchor }
	local hit = Workspace:Raycast(anchorCF.Position + Vector3.new(0, 50, 0), Vector3.new(0, -200, 0), params)
	if hit then origin = hit.Position end
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Anchored = true
end
local ROOT = CFrame.new(origin) * CFrame.Angles(0, yaw, 0)

local model = Instance.new("Model")
model.Name = "BaseballField"

local function folder(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = model
	return f
end

-- every local coordinate below is relative to home plate; -Z is toward center field
local function mk(name, parent, size, localCF, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = ROOT * localCF
	p.Anchored = true
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Parent = parent
	return p
end

local function dir(a) return Vector3.new(math.sin(a), 0, -math.cos(a)) end
local function fenceR(a) return FOUL_DIST + (CENTER_DIST - FOUL_DIST) * math.cos(2 * a) end

-- flat strip (or wall, if thick is large) between two local points
local function strip(name, parent, width, thick, p0, p1, topY, color, material)
	local mid = (p0 + p1) / 2 + Vector3.new(0, topY - thick / 2, 0)
	return mk(name, parent, Vector3.new(width, thick, (p1 - p0).Magnitude),
		CFrame.lookAt(mid, mid + (p1 - p0)), color, material)
end

local function disc(name, parent, diameter, c, topY, thick, color, material)
	return mk(name, parent, Vector3.new(thick, diameter, diameter),
		CFrame.new(c.X, topY - thick / 2, c.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color, material, Enum.PartType.Cylinder)
end

---------------------------------------------------------------- key points
local HOME  = Vector3.new(0, 0, 0)
local B1    = Vector3.new(63.64, 0, -63.64)
local B2    = Vector3.new(0, 0, -127.28)
local B3    = Vector3.new(-63.64, 0, -63.64)
local MOUND = Vector3.new(0, 0, -60.5)

---------------------------------------------------------------- outfield grass (fan shaped)
local grass = folder("Grass")
local N = 90
for i = 0, N - 1 do
	local a = math.rad(-45 + (i + 0.5) * 90 / N)
	local r = fenceR(a)
	local w = r * math.rad(90 / N) * 1.3 + 1
	strip("GrassSlice", grass, w, 0.3, HOME, dir(a) * r, 0.3, (i % 2 == 0) and GRASS or GRASS2, Enum.Material.Grass)
end

---------------------------------------------------------------- infield
local infield = folder("Infield")
disc("InfieldDirt", infield, 190, MOUND, 0.5, 0.2, DIRT, Enum.Material.Ground)
mk("InfieldGrass", infield, Vector3.new(76, 0.2, 76),
	CFrame.new(0, 0.6, -63.64) * CFrame.Angles(0, math.rad(45), 0), GRASS, Enum.Material.Grass)

for _, pair in ipairs({ { HOME, B1 }, { B1, B2 }, { B2, B3 }, { B3, HOME } }) do
	strip("BasePath", infield, 8, 0.2, pair[1], pair[2], 0.9, DIRT, Enum.Material.Ground)
end
for _, b in ipairs({ B1, B2, B3 }) do
	disc("BaseDirt", infield, 20, b, 0.9, 0.2, DIRT, Enum.Material.Ground)
end
disc("HomeDirt", infield, 26, HOME, 0.9, 0.2, DIRT, Enum.Material.Ground)
disc("Mound", infield, 18, MOUND, 1.5, 1.5, DIRT, Enum.Material.Ground)
mk("PitchingRubber", infield, Vector3.new(2, 0.2, 0.5), CFrame.new(MOUND.X, 1.6, MOUND.Z), WHITE)

for i, b in ipairs({ B1, B2, B3 }) do
	mk("Base" .. i, infield, Vector3.new(1.5, 0.3, 1.5),
		CFrame.new(b.X, 1.05, b.Z) * CFrame.Angles(0, math.rad(45), 0), WHITE)
end
mk("HomePlate", infield, Vector3.new(1.7, 0.15, 1.7), CFrame.new(0, 0.975, 0), WHITE)

-- foul lines (raised over the infield dirt, flat on the grass)
for _, sign in ipairs({ -1, 1 }) do
	local d = dir(math.rad(45 * sign))
	strip("FoulLine", infield, 0.6, 0.05, HOME, d * 130, 0.95, WHITE)
	strip("FoulLine", infield, 0.6, 0.05, d * 130, d * FOUL_DIST, 0.35, WHITE)
end

---------------------------------------------------------------- fence, warning track, poles, signs
local fence = folder("Fence")
local track = folder("WarningTrack")
local M = 72
for k = 0, M - 1 do
	local a0 = math.rad(-45 + k * 90 / M)
	local a1 = math.rad(-45 + (k + 1) * 90 / M)
	local p0, p1 = dir(a0) * fenceR(a0), dir(a1) * fenceR(a1)
	strip("Wall", fence, 1.2, FENCE_H, p0, p1, FENCE_H, WALL)
	strip("WallCap", fence, 1.5, 0.6, p0, p1, FENCE_H + 0.6, YELLOW)
	local t0 = dir(a0) * (fenceR(a0) - TRACK_W / 2)
	local t1 = dir(a1) * (fenceR(a1) - TRACK_W / 2)
	strip("Track", track, TRACK_W, 0.2, t0, t1, 0.5, DIRT, Enum.Material.Ground)
end

for _, sign in ipairs({ -1, 1 }) do
	local pos = dir(math.rad(45 * sign)) * FOUL_DIST + Vector3.new(0, 35, 0)
	mk("FoulPole", fence, Vector3.new(70, 1.6, 1.6), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
		YELLOW, nil, Enum.PartType.Cylinder)
end

local signs = folder("DistanceSigns")
for _, deg in ipairs({ -40, -20, 0, 20, 40 }) do
	local a = math.rad(deg)
	local r = fenceR(a)
	local pos = dir(a) * (r - 0.9) + Vector3.new(0, 5, 0)
	local sign = mk("DistanceSign", signs, Vector3.new(7, 4, 0.3),
		CFrame.lookAt(pos, Vector3.new(0, 5, 0)), Color3.fromRGB(20, 60, 30))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = sign
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextScaled = true
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextColor3 = WHITE
	lbl.Text = tostring(math.round(r))
	lbl.Parent = gui
end

---------------------------------------------------------------- backstop
local back = folder("Backstop")
for deg = 120, 230, 10 do
	local p0 = dir(math.rad(deg)) * 55
	local p1 = dir(math.rad(deg + 10)) * 55
	local s = strip("Backstop", back, 0.5, 22, p0, p1, 22, Color3.fromRGB(30, 30, 30), Enum.Material.Glass)
	s.Transparency = 0.5
end

---------------------------------------------------------------- derby / mission markers
local function marker(name, localCF)
	local p = mk(name, model, Vector3.new(1, 1, 1), localCF, WHITE)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local fieldOrigin = marker("FieldOrigin", CFrame.new(0, 0, 0))      -- ground-level reference for all math
marker("BatterSpawn", CFrame.new(-4.5, 4, 0))                        -- where the batter stands
marker("PitchRelease", CFrame.new(0, 7, -60.5))                      -- where the ball comes from

local pad = mk("DerbyPad", model, Vector3.new(6, 0.2, 6), CFrame.new(-16, 0.6, 8),
	Color3.fromRGB(255, 140, 0), Enum.Material.Neon)
local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Play"
prompt.ObjectText = "Home Run Derby"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 14
prompt.RequiresLineOfSight = false
prompt.Parent = pad

local bb = Instance.new("BillboardGui")
bb.Size = UDim2.fromOffset(260, 50)
bb.StudsOffset = Vector3.new(0, 4, 0)
bb.Parent = pad
local bl = Instance.new("TextLabel")
bl.Size = UDim2.fromScale(1, 1)
bl.BackgroundTransparency = 1
bl.TextScaled = true
bl.Font = Enum.Font.GothamBlack
bl.TextColor3 = WHITE
bl.TextStrokeTransparency = 0.3
bl.Text = "HOME RUN DERBY"
bl.Parent = bb

model:SetAttribute("FoulDistance", FOUL_DIST)
model:SetAttribute("CenterDistance", CENTER_DIST)
model:SetAttribute("FenceHeight", FENCE_H)
model.PrimaryPart = fieldOrigin
model.Parent = Workspace

return model
end

local BaseballField = {}

function BaseballField.getOrBuild()
	return Workspace:FindFirstChild("BaseballField") or build()
end

return BaseballField
