--[[
  DE CERO A STREAMER - What is under the wheels (client)

    Ground.refresh()                                       keeps the list of things wheels ignore up to date
    Ground.wheel(part, top, up, right, back, travel)       drops a wheel-shaped cylinder onto the ground
    Ground.ray(from, direction)                            a single ray with the same rules
    Ground.feel(from, direction, length)                   how far to the ground that way (for climbers)
    Ground.surface(material)                               the kind of ground, for the physics and the effects
    Ground.water(position)                                 height of the water surface there, or nil
    Ground.riding(animal)                                  on a horse (true) or on something with a motor: they are stopped by
                                                           different things (no motors in the plaza)

  Wheels ignore every vehicle, every character, anything you can walk through, and street furniture (the collision
  group rules of ColisionVehiculos).
]]

local Players = game:GetService("Players")

local Ground = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true
pcall(function() params.CollisionGroup = "Vehiculos" end)
Ground.params = params
function Ground.riding(animal) pcall(function() params.CollisionGroup = animal and "Caballos" or "Vehiculos" end) end

local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.IgnoreWater = false

local SURFACE = {
	Asphalt = "asphalt", Concrete = "concrete", Pavement = "concrete", Cobblestone = "concrete", Brick = "concrete",
	Pebble = "dirt", Ground = "dirt", Mud = "dirt", Rock = "dirt", Slate = "dirt", Basalt = "dirt", Limestone = "dirt",
	Sand = "sand", Sandstone = "sand", Salt = "sand", Snow = "sand",
	Grass = "grass", LeafyGrass = "grass",
	Marble = "tile", Granite = "tile", CeramicTiles = "tile", Glass = "tile",
	Metal = "metal", DiamondPlate = "metal", CorrodedMetal = "metal", Foil = "metal",
	Wood = "wood", WoodPlanks = "wood", Ice = "ice", Glacier = "ice",
}
function Ground.surface(material)
	return SURFACE[material.Name] or "asphalt"
end

local function isVehicle(m)
	return m:IsA("Model") and m:FindFirstChild("Chassis") ~= nil and (m:GetAttribute("OwnerUserId") ~= nil or m:GetAttribute("IsMoped") ~= nil)
end
Ground.isVehicle = isVehicle

local refreshed = -1
function Ground.refresh(force)
	local now = os.clock()
	if not force and now - refreshed < 0.4 then return end
	refreshed = now
	local skip = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then table.insert(skip, p.Character) end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if isVehicle(m) then table.insert(skip, m) end
	end
	params.FilterDescendantsInstances = skip
	waterParams.FilterDescendantsInstances = { workspace.Terrain }
end

-- a wheel for casting: a cylinder that is not in the Workspace. It is a hair smaller than the tire, so a tire that rubs
-- against a wall does not find the wall when it looks for the ground.
local LESS = 0.07
function Ground.newWheel(radius, width)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(width * 0.92, (radius - LESS) * 2, (radius - LESS) * 2)
	return p
end

-- `top` = wheel center with the suspension fully squeezed. Returns how far down the center can go before the tire
-- touches, the contact point, the normal, the kind of ground, how fast that ground moves and whether it is natural
-- ground (terrain, not something built); or nil in the air.
local ABOVE = 1
local WALL = 0.35 -- steeper than about 70 degrees against the car is a wall, not something to stand on
local shapes = true
function Ground.wheel(part, top, up, right, back, travel)
	local hit, distance
	if shapes then
		local ok
		ok, hit = pcall(workspace.Shapecast, workspace, part, up * -(ABOVE + travel + 1), params, CFrame.fromMatrix(top + up * ABOVE, right, up, back))
		if not ok then shapes, hit = false, nil end
	end
	local slope = hit and hit.Normal:Dot(up) or 0
	if slope >= WALL then
		distance = hit.Distance - ABOVE - LESS / slope
	elseif hit or not shapes then
		-- the tire is against a wall or a high step (it can't climb that): what is straight below the wheel?
		local r = part.Size.Y / 2 + LESS
		hit = workspace:Raycast(top + up * ABOVE, up * -(ABOVE + travel + 1 + r), params)
		slope = hit and hit.Normal:Dot(up) or 0
		if slope < WALL then return nil end
		distance = hit.Distance - ABOVE - r / slope
	end
	if not hit then return nil end
	local inst, moving = hit.Instance, nil
	if inst ~= workspace.Terrain and inst.AssemblyLinearVelocity.Magnitude > 0.05 then moving = inst:GetVelocityAtPosition(hit.Position) end
	return distance, hit.Position, hit.Normal, SURFACE[hit.Material.Name] or "asphalt", moving, inst == workspace.Terrain
end

function Ground.ray(from, direction)
	return workspace:Raycast(from, direction, params)
end

-- the first thing in that direction (a unit vector), if it is terrain or a floor: distance, kind of ground, whether it is
-- terrain, and which way it faces. nil when there is nothing, or a wall, a car, a tree
function Ground.feel(from, direction, length)
	local hit = workspace:Raycast(from, direction * length, params)
	if not hit then return nil end
	local wild = hit.Instance == workspace.Terrain
	local normal = hit.Normal
	if not wild and normal.Y < 0.8 then return nil end
	return hit.Distance, SURFACE[hit.Material.Name] or "asphalt", wild, normal
end

function Ground.water(position)
	local hit = workspace:Raycast(position + Vector3.new(0, 14, 0), Vector3.new(0, -16, 0), waterParams)
	return hit and hit.Material == Enum.Material.Water and hit.Position.Y or nil
end

return Ground
