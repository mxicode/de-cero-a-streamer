--[[
  DE CERO A STREAMER - ColisionVehiculos (server) v1
  Made by DeCeroAStreamer_CallesFix (it puts this Script in ServerScriptService for you).

  Every vehicle (moto, Raptor, rentals, lot trucks, new cars later) and whoever is riding it goes in the
  collision group "Vehiculos". Street props (light poles, traffic lights, benches, trash cans, planters,
  signs, street trees) are in "PropsCalle". Those two groups don't collide, so you don't crash into
  street furniture at full speed. People walking still bump into the props like before.
]]

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local VEH, PROPS = "Vehiculos", "PropsCalle"
pcall(function() PhysicsService:RegisterCollisionGroup(VEH) end)
pcall(function() PhysicsService:RegisterCollisionGroup(PROPS) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable(VEH, PROPS, false) end)

local function isVehicle(m)
	return m:IsA("Model") and (m:GetAttribute("IsMoped") or m:GetAttribute("OwnerUserId") or m:GetAttribute("RentalKind")) and m:FindFirstChild("Chassis") ~= nil
end
local function setGroup(root, group)
	if root:IsA("BasePart") then root.CollisionGroup = group end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then d.CollisionGroup = group end
	end
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(m)
	if watched[m] then return end
	watched[m] = true
	setGroup(m, VEH)
	m.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then d.CollisionGroup = VEH end
	end)
end
workspace.ChildAdded:Connect(function(c)
	task.wait() -- let the spawner finish setting attributes / parts
	if isVehicle(c) then watch(c) end
end)
task.spawn(function()
	while true do
		for _, c in ipairs(workspace:GetChildren()) do
			if not watched[c] and isVehicle(c) then watch(c) end
		end
		task.wait(2)
	end
end)

-- riders: their body moves with the vehicle, so it ignores the props too while seated
local function hookCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	hum.Seated:Connect(function(active, seat)
		local inVehicle = active and seat and seat.Parent and isVehicle(seat.Parent)
		setGroup(char, inVehicle and VEH or "Default")
	end)
end
local function hookPlayer(p)
	p.CharacterAdded:Connect(hookCharacter)
	if p.Character then task.spawn(hookCharacter, p.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end

print("[ColisionVehiculos] vehicles ignore street props")
