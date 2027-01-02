--[[
  DE CERO A STREAMER - ColisionVehiculos (server) v2
  Made by DeCeroAStreamer_CallesFix (it puts this Script in ServerScriptService for you).

  v2 THE PLAZA: a horse and its rider have a group of their own, "Caballos", with the same rules as the vehicles. That way the
  plaza of Los Mochis can keep the motors out and let the horses in: what is in "SoloMotor" stops only "Vehiculos", what is in
  "SoloCaballo" (the door of the church) stops only "Caballos". Nobody else notices either of them (src/server/Plaza puts them up).

  Every vehicle (moto, Raptor, rentals, lot trucks, new cars later) and whoever is riding it goes in the
  collision group "Vehiculos". Street props (light poles, traffic lights, benches, trash cans, planters,
  signs, street trees) are in "PropsCalle". Those two groups don't collide, so you don't crash into
  street furniture at full speed. People walking still bump into the props like before.
]]

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local VEH, PROPS, HORSE, NO_MOTOR, NO_HORSE = "Vehiculos", "PropsCalle", "Caballos", "SoloMotor", "SoloCaballo"
local ALL = { "Default", VEH, PROPS, HORSE, NO_MOTOR, NO_HORSE, "FutbolBall", "FutbolPlayers" } -- (the last two belong to futbol1v1)
for _, g in ipairs(ALL) do
	if g ~= "Default" then pcall(function() PhysicsService:RegisterCollisionGroup(g) end) end
end
local function apart(a, b) pcall(function() PhysicsService:CollisionGroupSetCollidable(a, b, false) end) end
apart(VEH, PROPS)
apart(HORSE, PROPS)
for _, g in ipairs(ALL) do
	if g ~= VEH then apart(NO_MOTOR, g) end
	if g ~= HORSE then apart(NO_HORSE, g) end
end

local function isVehicle(m)
	return m:IsA("Model") and (m:GetAttribute("IsMoped") or m:GetAttribute("OwnerUserId") or m:GetAttribute("RentalKind")) and m:FindFirstChild("Chassis") ~= nil
end
local function groupOf(m) return m:GetAttribute("VehicleKey") == "Caballo" and HORSE or VEH end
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
	local group = groupOf(m)
	setGroup(m, group)
	m.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then d.CollisionGroup = group end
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
		setGroup(char, inVehicle and groupOf(seat.Parent) or "Default")
	end)
end
local function hookPlayer(p)
	p.CharacterAdded:Connect(hookCharacter)
	if p.Character then task.spawn(hookCharacter, p.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end

print("[ColisionVehiculos] vehicles ignore street props")
