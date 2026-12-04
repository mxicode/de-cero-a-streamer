--[[
  DE CERO A STREAMER - Raptor (TROCA button) v4
  v4: FREE_RAPTOR switch. true = everyone gets the Raptor (testing). false = only players who bought
      their truck (Speeding Vibes McAllen / Lote de Trocas Los Mochis) can call it. Garage upgrades are
      put on it automatically by the SpeedingVibesGarage script. Needs Mission System v4.3.

  WHERE IT GOES: ServerScriptService > Script "RaptorGratis" (replace everything in it with this).
  Goes with DeCeroAStreamer_VehicleClient_v6 (adds the TROCA button under MOTO).
  Needs the truck in ServerStorage > Vehicles > OldPickup (made by DeCeroAStreamer_RaptorSetup).

  HOW TO GET THE TRUCK (free while testing)
  - TROCA button on the left (under MOTO). Tap again (GUARDAR) to put it away.
  - Or chat  /raptor   and  /guardar

  v3 FIX: the truck used to be placed straight in front of you. Indoors (Arena) it landed inside
  the ring / seats, the physics shoved it away and you never got in. Now it looks for an open spot
  that fits the whole truck around you; if there is none (indoors), it brings the truck out at your
  side's Lote de Trocas and puts you in it. Every result shows a message on screen.
  Delete this script when the truck should cost money again (the Lote de Trocas still sells it).
]]

local FREE_RAPTOR = true -- <<< set to false at launch: then the Raptor has to be bought first

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- open areas used when there is no room around the player (Lote de Trocas of each side, then the highway)
local FALLBACK = {
	McAllen = { Vector3.new(-645, 0, -60), Vector3.new(-420, 0, 0) },
	Mochis = { Vector3.new(618, 0, -55), Vector3.new(320, 0, 0) },
	[""] = { Vector3.new(-420, 0, 0), Vector3.new(320, 0, 0) },
}

local event = ReplicatedStorage:FindFirstChild("VehicleEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "VehicleEvent"
	event.Parent = ReplicatedStorage
end

local function toast(player, text)
	event:FireClient(player, "toast", text)
	print("[RaptorGratis] " .. player.Name .. ": " .. text)
end

local function template()
	local folder = ServerStorage:FindFirstChild("Vehicles")
	return folder and folder:FindFirstChild("OldPickup")
end

local trucks = {} -- [player] = model
local function removeTruck(player)
	local t = trucks[player]
	if t and t.Parent then t:Destroy() end
	trucks[player] = nil
	if player.Parent then player:SetAttribute("HasTruck", false) end
end
local function removeMoped(player)
	for _, v in ipairs(Workspace:GetChildren()) do
		if v:IsA("Model") and v:GetAttribute("OwnerUserId") == player.UserId and not v:GetAttribute("VehicleName") then v:Destroy() end
	end
end

-- real solid ground under a point (skips decorations and see-through parts)
local function groundAt(pos, ignore, depth)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local skip = table.clone(ignore)
	for _ = 1, 12 do
		params.FilterDescendantsInstances = skip
		local hit = Workspace:Raycast(pos, Vector3.new(0, -(depth or 40), 0), params)
		if not hit then return nil end
		local inst = hit.Instance
		if inst:IsA("Terrain") or (inst.CanCollide and inst.Transparency < 0.95) then return hit.Position.Y end
		table.insert(skip, inst)
	end
	return nil
end

-- is there room for the truck at (x, z)? returns the ground CFrame or nil
local function roomAt(x, z, fromY, yaw, ext, ignore, nearY)
	local gy = groundAt(Vector3.new(x, fromY, z), ignore, 200)
	if not gy then return nil end
	if nearY and math.abs(gy - nearY) > 10 then return nil end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = ignore
	op.RespectCanCollide = true
	local box = CFrame.new(x, gy + 0.5 + ext.Y / 2, z) * CFrame.Angles(0, yaw, 0)
	local hits = Workspace:GetPartBoundsInBox(box, Vector3.new(ext.X + 1, ext.Y - 0.6, ext.Z + 1), op)
	if #hits > 0 then return nil end
	-- open sky above (so it isn't put on a floor inside a building)
	local up = Workspace:Raycast(Vector3.new(x, gy + 1, z), Vector3.new(0, 60, 0))
	if up and up.Instance.CanCollide and up.Instance.Transparency < 0.95 then return nil end
	return CFrame.new(x, gy, z) * CFrame.Angles(0, yaw, 0)
end

local function search(center, fromY, yaw, ext, ignore, look, nearY)
	local radii = { 16, 26, 38, 52, 70 }
	for _, r in ipairs(radii) do
		for k = 0, 11 do
			-- start straight ahead, then alternate left/right
			local ang = ((k % 2 == 0) and 1 or -1) * math.ceil(k / 2) * math.pi / 6
			local dir = (CFrame.Angles(0, ang, 0) * CFrame.new(look)).Position
			local p = center + dir * r
			local cf = roomAt(p.X, p.Z, fromY, yaw, ext, ignore, nearY)
			if cf then return cf end
		end
	end
	return nil
end

local lastSpawn = {}
local function giveTruck(player)
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < 3 then return end
	lastSpawn[player] = now
	local t = template()
	if not t then
		toast(player, "No encuentro la Raptor (ServerStorage > Vehicles > OldPickup). Corre RaptorSetup y publica.")
		return
	end
	if not FREE_RAPTOR and not player:GetAttribute("OwnsPickup") then
		toast(player, "Primero compra tu Raptor en Speeding Vibes (McAllen) o en el Lote de Trocas (Los Mochis).")
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then return end

	local ok, err = pcall(function()
		removeTruck(player)
		local _, ext = t:GetBoundingBox()
		local ride = t:GetAttribute("RideHeight") or 2.5
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
		look = look.Unit
		local yaw = math.atan2(-look.X, -look.Z)
		local ignore = { char }

		local spot = search(root.Position, root.Position.Y + 4, yaw, ext, ignore, look, root.Position.Y - 3)
		local far = false
		if not spot then
			for _, p in ipairs(FALLBACK[player:GetAttribute("Origin") or ""] or FALLBACK[""]) do
				spot = roomAt(p.X, p.Z, 120, 0, ext, ignore, 0) or search(p, 120, 0, ext, ignore, Vector3.new(0, 0, -1), 0)
				if spot then break end
			end
			far = true
		end
		if not spot then
			toast(player, "No encontré lugar para la Raptor. Sal a la calle y vuelve a intentar.")
			return
		end

		removeMoped(player)
		local truck = t:Clone()
		truck.Name = "Raptor_" .. player.Name
		truck:SetAttribute("OwnerUserId", player.UserId)
		truck:SetAttribute("VehicleKey", "Raptor")
		local chassis = truck:FindFirstChild("Chassis")
		local rel = chassis.CFrame:ToObjectSpace(truck:GetPivot())
		truck:PivotTo((spot * CFrame.new(0, ride + 0.3, 0)) * rel)
		truck.Parent = Workspace
		trucks[player] = truck
		player:SetAttribute("HasTruck", true)
		truck.AncestryChanged:Connect(function(_, parent)
			if parent == nil and trucks[player] == truck then
				trucks[player] = nil
				if player.Parent then player:SetAttribute("HasTruck", false) end
			end
		end)
		task.delay(0.5, function()
			local seat = truck:FindFirstChild("Seat")
			if seat and hum.Parent and hum.Health > 0 then seat:Sit(hum) end
		end)
		toast(player, far and "Aquí no cabía: tu Raptor salió en el Lote de Trocas y ya vas en ella." or (FREE_RAPTOR and "¡Tu Raptor está aquí! (prueba gratis)" or "¡Tu Raptor está aquí!"))
	end)
	if not ok then toast(player, "Error al sacar la Raptor: " .. tostring(err)) end
end

-- TROCA button (VehicleClient v6) + chat commands
event.OnServerEvent:Connect(function(player, action)
	if action == "truck" then giveTruck(player)
	elseif action == "truckAway" then removeTruck(player) end
end)
local function hookChat(player)
	player:SetAttribute("HasTruck", false)
	player.Chatted:Connect(function(msg)
		msg = string.lower(msg)
		if msg == "/raptor" then giveTruck(player)
		elseif msg == "/guardar" then removeTruck(player) end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
Players.PlayerAdded:Connect(hookChat)
Players.PlayerRemoving:Connect(function(p) removeTruck(p); lastSpawn[p] = nil end)

-- the old orange posts are gone; clean up any left in the map
local old = Workspace:FindFirstChild("RaptorGratisPosts")
if old then old:Destroy() end

if not template() then
	warn("[RaptorGratis] no truck in ServerStorage > Vehicles > OldPickup yet. Run DeCeroAStreamer_RaptorSetup in the Command Bar.")
else
	print("[RaptorGratis] ready: TROCA button and /raptor")
end
