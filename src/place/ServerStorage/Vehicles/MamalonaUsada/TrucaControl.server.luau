local model = script.Parent
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local seat = model:WaitForChild("Seat")
local chassis = model:WaitForChild("Chassis")
local function owner() return model:GetAttribute("OwnerUserId") end
seat:SetAttribute("IsMoped", true)
local function syncOwner() seat:SetAttribute("OwnerUserId", owner()) end
syncOwner()
model:GetAttributeChangedSignal("OwnerUserId"):Connect(syncOwner)
seat:GetPropertyChangedSignal("Occupant"):Connect(function()
	local hum = seat.Occupant
	local lv = chassis:FindFirstChild("DriveVelocity")
	if hum then
		local plr = Players:GetPlayerFromCharacter(hum.Parent)
		if plr and (owner() == nil or owner() == plr.UserId) then
			if owner() == nil then model:SetAttribute("OwnerUserId", plr.UserId) end
			pcall(function() chassis:SetNetworkOwner(plr) end)
		else
			task.defer(function() hum.Sit = false end) -- not your truck: ride in a passenger seat
		end
	elseif lv then
		lv.VectorVelocity = Vector3.zero
	end
end)
local lights = {}
for _, d in ipairs(model:GetDescendants()) do
	if d.Name == "LuzFaro" then table.insert(lights, d) end
end
local function updateLights()
	local t = Lighting.ClockTime
	for _, l in ipairs(lights) do l.Enabled = (t < 6.5 or t > 18) end
end
updateLights()
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(updateLights)
for _, d in ipairs(model:GetDescendants()) do
	if d:IsA("BasePart") then d.Anchored = false end
end
