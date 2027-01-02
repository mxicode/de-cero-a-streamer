--[[
  DE CERO A STREAMER - Raptor (TROCA button) v5.2 · VEHÍCULOS
  v5.2: no motors in the plaza of Los Mochis (ReplicatedStorage > Shared > Plaza): who asks for one in there gets it on the nearest
      street, and sits in it.
  v5.1: the menu shows how fast each one is with its nitro. Top speeds and nitro come from Specs (STOCK, NITRO).
  v5: the TROCA button now opens a menu to pick your vehicle:
      La Mamalona (the old Raptor), Mamalona Usada, Toro V12, Pony GT3, Resortera, Razer XP.
      FREE_CARS = true -> everybody can take every vehicle (testing). Set false at launch: then only
      the ones you own (OwnsPickup for La Mamalona, attribute "Owns_<key>" for the rest).
      Garage upgrades go on them automatically (SpeedingVibesGarage v4). Needs the CarPicker LocalScript.

  WHERE IT GOES: ServerScriptService > Script "RaptorGratis" (DeCeroAStreamer_CarSetup puts it there).
  Chat: /carro (menu), /mamalona, /guardar
]]

local FREE_CARS = true -- <<< set to false at launch: then players need to own the vehicle first

-- key, template in ServerStorage > Vehicles, name on screen, price at the dealer, where it is sold (how fast it is: Specs)
local CARS = {
	{ key = "Raptor", template = "OldPickup", name = "La Mamalona", price = 8000, where = "Speeding Vibes McAllen" },
	{ key = "MamalonaUsada", template = "MamalonaUsada", name = "Mamalona Usada", price = 4500, where = "Taller de Chuy (seminuevos)" },
	{ key = "Toro", template = "Toro", name = "Toro V12", price = 100000, where = "Speeding Vibes McAllen" },
	{ key = "Pony", template = "Pony", name = "Pony GT3", price = 40000, where = "Speeding Vibes McAllen" },
	{ key = "Resortera", template = "Resortera", name = "Resortera", price = 12000, where = "Speeding Vibes McAllen" },
	{ key = "RazerXP", template = "RazerXP", name = "Razer XP", price = 6000, where = "Speeding Vibes McAllen" },
}
local CAR = {}
for _, c in ipairs(CARS) do CAR[c.key] = c end

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Specs = require(Shared:WaitForChild("Vehicle"):WaitForChild("Specs"))
local Plaza = require(Shared:WaitForChild("Plaza"))
-- is this a place where no motor may be? (only on a map that has the plaza)
local function noMotors(x, z, more)
	local map = Workspace:FindFirstChild("Map")
	return map ~= nil and map:GetAttribute("PlazaMochis") == true and Plaza.inside(x, z, more)
end

-- open areas used when there is no room around the player (Lote de Trocas of each side, then the highway)
local FALLBACK = {
	McAllen = { Vector3.new(-765, 0, -60), Vector3.new(-460, 0, 26) },
	Mochis = { Vector3.new(738, 0, -79), Vector3.new(360, 0, 26) },
	[""] = { Vector3.new(-460, 0, 26), Vector3.new(360, 0, 26) },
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

local function template(key)
	local folder = ServerStorage:FindFirstChild("Vehicles")
	local c = CAR[key or "Raptor"]
	return folder and c and folder:FindFirstChild(c.template)
end
local function owns(player, key)
	if FREE_CARS then return true end
	if key == "Raptor" then return player:GetAttribute("OwnsPickup") == true end
	return player:GetAttribute("Owns_" .. key) == true
end
local function choices(player)
	local out = {}
	for _, c in ipairs(CARS) do
		if template(c.key) then
			local top = Specs.Stock[c.key].speed
			table.insert(out, { key = c.key, name = c.name, speed = top, nitro = top * Specs.bottle(c.key, 1).power, price = c.price, where = c.where, owned = owns(player, c.key) })
		end
	end
	return out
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
	if noMotors(x, z, ext.Z / 2) then return nil end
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
local function giveTruck(player, key)
	key = (type(key) == "string" and CAR[key]) and key or "Raptor"
	local c = CAR[key]
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < 3 then return end
	lastSpawn[player] = now
	local t = template(key)
	if not t then
		toast(player, "No encuentro " .. c.name .. " (ServerStorage > Vehicles > " .. c.template .. "). Corre CarSetup y publica.")
		return
	end
	if not owns(player, key) then
		toast(player, "Primero compra " .. c.name .. " en " .. c.where .. ".")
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

		local spot
		local far, plaza = false, noMotors(root.Position.X, root.Position.Z)
		if plaza then
			for _, s in ipairs(Plaza.streets(root.Position.X, root.Position.Z)) do
				spot = roomAt(s[1], s[3], s[2] + 6, s[4], ext, ignore, s[2])
				if spot then break end
			end
		else
			spot = search(root.Position, root.Position.Y + 4, yaw, ext, ignore, look, root.Position.Y - 3)
		end
		if not spot then
			for _, p in ipairs(FALLBACK[player:GetAttribute("Origin") or ""] or FALLBACK[""]) do
				spot = roomAt(p.X, p.Z, 120, 0, ext, ignore, 0) or search(p, 120, 0, ext, ignore, Vector3.new(0, 0, -1), 0)
				if spot then break end
			end
			far = true
		end
		if not spot then
			toast(player, "No encontré lugar para " .. c.name .. ". Sal a la calle y vuelve a intentar.")
			return
		end

		removeMoped(player)
		local truck = t:Clone()
		truck.Name = key .. "_" .. player.Name
		truck:SetAttribute("OwnerUserId", player.UserId)
		truck:SetAttribute("VehicleKey", key)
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
		toast(player, plaza and not far and ("En la plaza no entran motores: " .. c.name .. " te esperaba en la calle y ya vas en ella.") or far and ("Aquí no cabía: " .. c.name .. " salió en el lote y ya vas en ella.") or (FREE_CARS and ("¡" .. c.name .. " está aquí! (prueba gratis)") or ("¡" .. c.name .. " está aquí!")))
	end)
	if not ok then toast(player, "Error al sacar " .. c.name .. ": " .. tostring(err)) end
end

-- TROCA button (VehicleClient v6) + chat commands
local function openMenu(player)
	local list = choices(player)
	if #list == 0 then
		toast(player, "No hay vehículos en ServerStorage > Vehicles. Corre CarSetup y publica.")
	elseif #list == 1 then
		giveTruck(player, list[1].key)
	else
		event:FireClient(player, "elegirCarro", list, FREE_CARS)
	end
end
event.OnServerEvent:Connect(function(player, action, key)
	if action == "truck" then
		if key then giveTruck(player, key) else openMenu(player) end
	elseif action == "truckAway" then removeTruck(player) end
end)
local function hookChat(player)
	player:SetAttribute("HasTruck", false)
	player.Chatted:Connect(function(msg)
		msg = string.lower(msg)
		if msg == "/carro" or msg == "/carros" then openMenu(player)
		elseif msg == "/raptor" or msg == "/mamalona" then giveTruck(player, "Raptor")
		elseif msg == "/guardar" then removeTruck(player) end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookChat(p) end
Players.PlayerAdded:Connect(hookChat)
Players.PlayerRemoving:Connect(function(p) removeTruck(p); lastSpawn[p] = nil end)

-- the old orange posts are gone; clean up any left in the map
local old = Workspace:FindFirstChild("RaptorGratisPosts")
if old then old:Destroy() end

print("[Vehiculos] ready: TROCA button opens the menu. Vehicles found: " .. #choices({ GetAttribute = function() return nil end }))
