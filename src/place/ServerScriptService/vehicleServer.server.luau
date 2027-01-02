--[[
  DE CERO A STREAMER - Starter Moped (server)

  WHERE IT GOES: ServerScriptService > insert a NEW Script (keep your mission Script too) > name it "VehicleServer" > paste this.
  Goes together with the VehicleClient LocalScript.

  WHAT IT DOES
  - Every player gets a free starter motoneta (orange for Pochos, green for Plebes).
  - Tap the MOTO button: it appears next to you and you hop on. Tap GUARDAR to put it away.
  - The CABALLO button does the same with your horse.
  - One of them at a time. It disappears when you leave the game, or when you take out your truck from the
    Lote de Trocas.
  How it drives: ReplicatedStorage > Shared > Vehicle > Specs (design sheets "Moto", "Caballo" and one per rental).

  v9 THE PLAZA: no motors in the plaza of Los Mochis (ReplicatedStorage > Shared > Plaza). Who taps MOTO in there finds it on the
  nearest street and sits on it; near its edge it comes out on the street side. The horse comes out anywhere, as always.

  v8 THE RACES: somebody who walks up to El Bujías at the drag strip finds their motorcycle on the start line (ServerStorage.Motos).

  v7 THE HORSE: as fast and as strong as the motorcycle, and free like it. Each side of the map has its own (ServerStorage >
  Vehicles > Caballo_McAllen, Caballo_Mochis, made by map-edits/017_horse), with your name on the back of the saddle.
  Next to a hill the motorcycle and the horse no longer come out half inside the rock: they stand sideways to it, and on a
  steep slope along it. The horse races (src/server/Carril) have somebody's horse brought into a stall of the starting gate
  with ServerStorage.Caballos.

  v6 REAL MOTORCYCLE: an enduro bike drawn for this game (ServerStorage > Vehicles > Motoneta, made by
  map-edits/013_motorcycle) instead of a few blocks. It gets the colour of your city, your name on the plate and your
  own racing number on the sides. If the model is missing, the simple one from before takes its place.

  v5 CONTROLES: keeps how each player likes to drive on the phone (how fast it turns, size, side, vibration)
  for the next visit. The window is ReplicatedStorage > Shared > Vehicle > Options.

  v4 REAL DRIVING: no hover movers any more. Setup (ReplicatedStorage > Shared > Vehicle) puts every wheel on its own
  joint, the driver's device runs the simulation, and startRelay passes steering, engine and skids to the players
  nearby. The wheels of the rentals were lying flat; now they stand, also on the ones parked at the stand.

  v3 OFF-ROAD RENTALS: the Renta Off-Road stand in Los Mochis (from the Los Mochis v4.1 script). Since the plaza it stands at the
  dunes by the river (map-edits/022_plaza).
  Walk up to a RENTA post and hold E: you get that Razer / Canam / Cuatrimoto / Arenero at the dunes
  for RENTAL_MINUTES. It replaces your moped while you have it (GUARDAR returns it). Free for now.

  v2 FIX (sinking / stuck moped):
  - The spawn spot ignores see-through or walk-through parts (decorations, invisible floors)
    and only lands on real solid ground or terrain.
  - It checks the spot is free before placing it; if not, it tries other spots around you.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Setup = require(Shared:WaitForChild("Vehicle"):WaitForChild("Setup"))
local Plaza = require(Shared:WaitForChild("Plaza"))
Setup.startRelay()
-- is this a place where no motor may be? (only on a map that has the plaza)
local function noMotors(x, z, more)
	local map = workspace:FindFirstChild("Map")
	return map ~= nil and map:GetAttribute("PlazaMochis") == true and Plaza.inside(x, z, more)
end

local RENTAL_MINUTES = 10

local COOLDOWN = 3 -- seconds between spawns

local event = ReplicatedStorage:FindFirstChild("VehicleEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "VehicleEvent"
	event.Parent = ReplicatedStorage
end

local COLORS = {
	McAllen = Color3.fromRGB(235, 110, 30),
	Mochis = Color3.fromRGB(60, 170, 70),
	[""] = Color3.fromRGB(230, 230, 230),
}

local mopeds = {}   -- [player] = model: the motorcycle, the horse or the rental they have out
local lastSpawn = {} -- [player] = os.clock()

local function notify(player, text)
	event:FireClient(player, "toast", text)
end

---------------------------------------------------------------------
-- The real motorcycle: a copy of the model, painted for its owner
---------------------------------------------------------------------
local PAINTED = { FrontFender = true, FrontShield = true, RearFender = true }
local PLACES = { McAllen = "TEXAS", Mochis = "SINALOA" }

-- letters on a flat invisible sheet (joined shapes can't carry them themselves). on = the part it moves with
local function sign(m, base, name, at, size, face, draw, on)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = base * at
	p.Transparency = 1
	p.Anchored, p.Massless = true, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 200
	gui.LightInfluence = 1
	gui.MaxDistance = 90
	gui.Parent = p
	draw(gui)
	if on then
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = on, p, p
	end
	p.Parent = m
end
local function letters(gui, text, color, position, size, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = position, size
	l.Text, l.TextColor3 = text, color
	l.TextScaled = true
	l.FontFace = font
	l.Parent = gui
end
local BLACK = Color3.fromRGB(22, 22, 26)
local HEAVY = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
local RACE = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)

local function buildMotorcycle(base, color, player, origin)
	local folder = ServerStorage:FindFirstChild("Vehicles")
	local template = folder and folder:FindFirstChild("Motoneta")
	if not (template and template:FindFirstChild("Chassis") and template:FindFirstChild("Seat")) then return nil end
	local m = template:Clone()
	local chassis, seat = m.Chassis, m.Seat
	m.PrimaryPart = chassis
	m:PivotTo(base)
	m:SetAttribute("OwnerUserId", player.UserId)
	m:SetAttribute("IsMoped", true)
	seat:SetAttribute("OwnerUserId", player.UserId)
	seat:SetAttribute("IsMoped", true)
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") and (PAINTED[p.Name] or string.match(p.Name, "^Paint")) then p.Color = color end
	end
	local plate, side = m:GetAttribute("PlateAt"), m:GetAttribute("NumberAt")
	if plate then
		sign(m, base, "Letrero", plate, Vector3.new(0.54, 0.3, 0.01), Enum.NormalId.Back, function(gui)
			letters(gui, PLACES[origin] or "STREAMER", Color3.fromRGB(190, 40, 40), UDim2.fromScale(0.1, 0.05), UDim2.fromScale(0.8, 0.25), HEAVY)
			letters(gui, string.upper(player.DisplayName), BLACK, UDim2.fromScale(0.05, 0.32), UDim2.fromScale(0.9, 0.62), HEAVY)
		end)
	end
	if side then
		local number = tostring(player.UserId % 98 + 2) -- everybody has their own, always the same
		for _, k in ipairs({ 1, -1 }) do
			local at = CFrame.new(side.X * k, side.Y, side.Z)
			sign(m, base, "Letrero", at, Vector3.new(0.01, 0.46, 0.62), k > 0 and Enum.NormalId.Right or Enum.NormalId.Left, function(gui)
				letters(gui, number, BLACK, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), RACE)
			end)
		end
	end
	return m, seat, chassis
end

---------------------------------------------------------------------
-- The horse: a copy of the one of your side
---------------------------------------------------------------------
local HORSES = { McAllen = "Caballo_McAllen", Mochis = "Caballo_Mochis" }
local function buildHorse(base, player, origin)
	local folder = ServerStorage:FindFirstChild("Vehicles")
	local template = folder and folder:FindFirstChild(HORSES[origin] or HORSES.McAllen)
	if not (template and template:FindFirstChild("Chassis") and template:FindFirstChild("Seat")) then return nil end
	local m = template:Clone()
	local chassis, seat = m.Chassis, m.Seat
	m.Name = "Caballo"
	m.PrimaryPart = chassis
	m:PivotTo(base)
	m:SetAttribute("VehicleKey", "Caballo")
	for _, x in ipairs({ m, seat }) do
		x:SetAttribute("OwnerUserId", player.UserId)
		x:SetAttribute("IsMoped", true)
	end
	local plate = m:GetAttribute("PlateAt")
	if plate then
		sign(m, base, "Letrero", plate, Vector3.new(0.5, 0.17, 0.01), Enum.NormalId.Back, function(gui)
			letters(gui, string.upper(player.DisplayName), BLACK, UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.84), HEAVY)
		end, m:FindFirstChild("Torso"))
	end
	return m, seat, chassis
end

---------------------------------------------------------------------
-- The simple motorcycle, only for when its model is missing (all parts are placed relative to `base`, the chassis center)
---------------------------------------------------------------------
local function buildMoped(base, color, ownerId)
	local m = Instance.new("Model")
	m.Name = "Motoneta"
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	m:SetAttribute("OwnerUserId", ownerId)

	local function p(name, size, offset, props)
		props = props or {}
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = base * offset
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Material = props.Material or Enum.Material.SmoothPlastic
		part.Color = props.Color or Color3.fromRGB(30, 30, 30)
		if props.Shape then part.Shape = props.Shape end
		if props.Transparency then part.Transparency = props.Transparency end
		if props.noCollide then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
		end
		part.Parent = m
		return part
	end

	-- chassis (floorboard) + invisible balls: one at each wheel, and two small ones that hold it up like a kickstand
	-- while it is parked (Setup and Drive take care of them)
	local chassis = p("Chassis", Vector3.new(1.6, 0.4, 4.6), CFrame.new(0, 0, 0), { Color = Color3.fromRGB(40, 40, 44) })
	for _, z in ipairs({ -2.1, 2.1 }) do
		local ball = p("Collider", Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, -0.15, z), { Shape = Enum.PartType.Ball, Transparency = 1 })
		ball.CanQuery = false
	end
	for _, x in ipairs({ -1, 1 }) do
		local ball = p("Soporte", Vector3.new(1, 1, 1), CFrame.new(x, -0.85, 0.3), { Shape = Enum.PartType.Ball, Transparency = 1 })
		ball.CanQuery = false
	end

	-- visual wheels
	for _, z in ipairs({ -2.1, 2.1 }) do
		p("Tire", Vector3.new(0.5, 2.4, 2.4), CFrame.new(0, -0.15, z), { Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(20, 20, 20), noCollide = true })
		p("Rim", Vector3.new(0.55, 1.2, 1.2), CFrame.new(0, -0.15, z), { Shape = Enum.PartType.Cylinder, Color = Color3.fromRGB(200, 200, 205), Material = Enum.Material.Metal, noCollide = true })
	end

	-- body
	p("RearBody", Vector3.new(1.8, 1.4, 2.4), CFrame.new(0, 0.9, 1.1), { Color = color, noCollide = true })
	p("RearFender", Vector3.new(0.9, 0.3, 1.8), CFrame.new(0, 0.95, 2.3), { Color = color, noCollide = true })
	p("TailLight", Vector3.new(0.8, 0.3, 0.2), CFrame.new(0, 1.2, 2.32), { Color = Color3.fromRGB(255, 40, 40), Material = Enum.Material.Neon, noCollide = true })
	p("FrontShield", Vector3.new(1.6, 2.2, 0.4), CFrame.new(0, 1.2, -1.9) * CFrame.Angles(math.rad(-12), 0, 0), { Color = color, noCollide = true })
	p("FrontFender", Vector3.new(0.8, 0.3, 1.4), CFrame.new(0, 1.05, -2.1), { Color = color, noCollide = true })
	p("Column", Vector3.new(0.4, 2.2, 0.4), CFrame.new(0, 1.6, -2.15) * CFrame.Angles(math.rad(-15), 0, 0), { Color = Color3.fromRGB(60, 60, 64), noCollide = true })
	p("Handlebar", Vector3.new(2.6, 0.25, 0.25), CFrame.new(0, 2.75, -1.9), { Color = Color3.fromRGB(30, 30, 30), noCollide = true })
	p("Headlight", Vector3.new(0.8, 0.6, 0.3), CFrame.new(0, 2.35, -2.25), { Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon, noCollide = true })
	p("Mirror", Vector3.new(0.4, 0.4, 0.1), CFrame.new(-1.1, 3.2, -1.9), { Color = Color3.fromRGB(180, 200, 210), Material = Enum.Material.Glass, noCollide = true })
	p("Mirror", Vector3.new(0.4, 0.4, 0.1), CFrame.new(1.1, 3.2, -1.9), { Color = Color3.fromRGB(180, 200, 210), Material = Enum.Material.Glass, noCollide = true })

	-- seat
	local seat = Instance.new("VehicleSeat")
	seat.Name = "Seat"
	seat.Size = Vector3.new(1.4, 0.5, 2)
	seat.CFrame = base * CFrame.new(0, 1.75, 0.9)
	seat.Anchored = true
	seat.Color = Color3.fromRGB(25, 25, 25)
	seat.Material = Enum.Material.Fabric
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.HeadsUpDisplay = false
	seat.Massless = true
	seat:SetAttribute("IsMoped", true)
	m:SetAttribute("IsMoped", true)
	seat:SetAttribute("OwnerUserId", ownerId)
	seat.Parent = m

	m.PrimaryPart = chassis
	return m, seat, chassis
end

---------------------------------------------------------------------
-- Spawn / despawn
---------------------------------------------------------------------
local function despawn(player)
	local m = mopeds[player]
	if m then m:Destroy() end
	mopeds[player] = nil
	player:SetAttribute("HasMoped", false)
	player:SetAttribute("HasHorse", false)
end

-- what a motorcycle and a horse need: where the middle of the box of air they stand in is and how big it is, how long they
-- really are (looked for first), their button's attribute
local NEEDS = {
	moto = { up = 2.2, box = Vector3.new(2.4, 3, 5.2), long = 6.6, has = "HasMoped", full = "Aquí no cabe la moto. Busca un lugar abierto en el piso." },
	caballo = { up = 3.5, box = Vector3.new(2.8, 5, 8.2), long = 8.2, has = "HasHorse", full = "Aquí no cabe el caballo. Busca un lugar abierto en el piso." },
}
local probe = Instance.new("Part") -- (as big as what is called: is it free there?)
probe.Name, probe.Anchored, probe.CanCollide, probe.CanTouch, probe.Transparency = "Hueco", true, false, false, 1
-- puts it there (`base` = where its chassis goes), takes the old one away and sets its owner on it, who may be somewhere else
-- (`far`). true = done
local function handOut(player, need, base, far)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return false end
	local origin2 = player:GetAttribute("Origin") or ""
	local color = COLORS[origin2] or COLORS[""]
	local m, seat, chassis
	if need == NEEDS.caballo then
		m, seat, chassis = buildHorse(base, player, origin2)
		if not m then
			warn("[DeCero] no horse in ServerStorage > Vehicles (map-edits/017_horse)")
			notify(player, "Tu caballo anda en el potrero. Mientras, usa la moto.")
			return false
		end
	else
		m, seat, chassis = buildMotorcycle(base, color, player, origin2)
		if not m then m, seat, chassis = buildMoped(base, color, player.UserId) end
	end
	despawn(player)
	m.Parent = workspace
	Setup.prepare(m)
	pcall(function() chassis:SetNetworkOwner(player) end)
	mopeds[player] = m
	player:SetAttribute(need.has, true)

	-- clean up if it gets destroyed some other way (for example, when the truck spawns)
	m.AncestryChanged:Connect(function(_, parent)
		if parent == nil and mopeds[player] == m then
			mopeds[player] = nil
			if player.Parent then player:SetAttribute(need.has, false) end
		end
	end)

	task.delay(0.15, function()
		if seat.Parent and humanoid.Parent and humanoid.Health > 0 then
			humanoid.Sit = false
			local root = far and char:FindFirstChild("HumanoidRootPart")
			if root then root.CFrame = seat.CFrame + Vector3.new(0, 3, 0) end
			seat:Sit(humanoid)
		end
	end)
	return true
end

-- the horse or the motorcycle of a player brought to a certain place, with its owner on it (the starting gate of the horse track,
-- src/server/Carril; the start line of the drag strip, ArranconesCarrera):
-- ServerStorage.Caballos:Invoke(player, CFrame of its chassis) -> true, and the same with ServerStorage.Motos
for name, need in pairs({ Caballos = NEEDS.caballo, Motos = NEEDS.moto }) do
	local bring = Instance.new("BindableFunction")
	bring.Name = name
	bring.OnInvoke = function(player, at)
		lastSpawn[player] = os.clock()
		return handOut(player, need, at, true)
	end
	bring.Parent = ServerStorage
end

local function spawnFor(player, what)
	local need = NEEDS[what] or NEEDS.moto
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < COOLDOWN then return end
	lastSpawn[player] = now

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end

	local look = root.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local yawCF = CFrame.Angles(0, yaw, 0)

	-- find solid ground next to you (skips decorations, invisible floors and anything you can walk through)
	local exclude = { char }
	for _, mm in pairs(mopeds) do table.insert(exclude, mm) end

	local function solidGround(origin)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = false
		local skip = table.clone(exclude)
		for _ = 1, 12 do
			params.FilterDescendantsInstances = skip
			local hit = workspace:Raycast(origin, Vector3.new(0, -60, 0), params)
			if not hit then return nil end
			local inst = hit.Instance
			if inst:IsA("Terrain") or (inst.CanCollide and inst.Transparency < 0.95) then
				return hit
			end
			table.insert(skip, inst)
		end
		return nil
	end

	-- is the space for it free of walls, cars, posts...?
	local function spotFree(groundPos, turn, long)
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = exclude
		op.RespectCanCollide = true
		local cf, size = CFrame.new(groundPos + Vector3.new(0, need.up, 0)) * turn, Vector3.new(need.box.X, need.box.Y, long)
		if #workspace:GetPartBoundsInBox(cf, size, op) == 0 then return true end
		-- that looked only at the box around each thing, and the one around a hedge goes over the whole garden and the way beside it:
		-- now the real shapes
		probe.Size, probe.CFrame, probe.Parent = size, cf, workspace
		local free = #workspace:GetPartsInPart(probe, op) == 0
		probe.Parent = nil
		return free
	end
	-- and of hills and rocks? (Terrain is no part, the box above doesn't see it: at the foot of the Cerro the front half of it
	-- stood inside the rock)
	local onlyTerrain = RaycastParams.new()
	onlyTerrain.FilterType = Enum.RaycastFilterType.Include
	onlyTerrain.FilterDescendantsInstances = { workspace.Terrain }
	local function clearOfRock(groundPos, turn)
		local over = workspace:Blockcast(CFrame.new(groundPos + Vector3.new(0, 80, 0)) * turn, Vector3.new(need.box.X, 1, need.long), Vector3.new(0, -90, 0), onlyTerrain)
		return over == nil or over.Position.Y < groundPos.Y + 1
	end

	-- no motors in the plaza: it waits on the nearest street, and there its owner gets on. (Here somebody else's motorcycle counts:
	-- nobody stands next to it to see that the place is taken.)
	if need == NEEDS.moto and noMotors(root.Position.X, root.Position.Z) then
		exclude = { char, mopeds[player] }
		for _, s in ipairs(Plaza.streets(root.Position.X, root.Position.Z)) do
			local turn = CFrame.Angles(0, s[4], 0)
			local ground = Vector3.new(s[1], s[2], s[3])
			if spotFree(ground, turn, need.long) then
				if handOut(player, need, CFrame.new(ground + Vector3.new(0, 1.6, 0)) * turn, true) then notify(player, "En la plaza no entran motores. Tu moto te espera en la calle.") end
				return
			end
		end
		notify(player, "En la plaza no entran motores. Sal a la calle y pide tu moto ahí.")
		return
	end

	-- facing the way you look; next to a hill rather sideways than into it; on a steep one, where nothing is level, along the
	-- slope (never where rock is in between: the ground found there is the one under the mountain)
	local hit, slope
	local across = yawCF * CFrame.Angles(0, math.pi / 2, 0)
	for _, try in ipairs({ { yawCF, true }, { across, true }, { yawCF, false } }) do
		for _, off in ipairs({ Vector3.new(4, 0, 0), Vector3.new(-4, 0, 0), Vector3.new(0, 0, 5), Vector3.new(0, 0, -5), Vector3.new(6, 0, 4), Vector3.new(-6, 0, 4), Vector3.new(0, 0, 0) }) do
			local origin = (CFrame.new(root.Position) * yawCF * CFrame.new(off)).Position + Vector3.new(0, 6, 0)
			local h = solidGround(origin)
			if h and h.Material ~= Enum.Material.Water and h.Position.Y > root.Position.Y - 12 and spotFree(h.Position, try[1], try[2] and need.long or need.box.Z)
				and not (need == NEEDS.moto and noMotors(h.Position.X, h.Position.Z, 3))
				and not workspace:Raycast(root.Position, origin - root.Position, onlyTerrain) and (not try[2] or clearOfRock(h.Position, try[1])) then
				hit, yawCF, slope = h, try[1], not try[2]
				break
			end
		end
		if hit then break end
	end
	if not hit then
		notify(player, need.full)
		return
	end

	local base = CFrame.new(hit.Position + Vector3.new(0, 1.6, 0)) * yawCF
	if slope then
		local function height(z)
			local r = workspace:Raycast((base * CFrame.new(0, 5, z)).Position, Vector3.new(0, -14, 0), onlyTerrain)
			return r and r.Position.Y
		end
		local front, back = height(-2.1), height(2.1)
		if front and back then
			local pitch = math.clamp(math.atan2(front - back, 4.2), -0.9, 0.9)
			local middle = math.max((front + back) / 2, hit.Position.Y) + 1.6 / math.cos(pitch)
			base = CFrame.new(hit.Position.X, middle, hit.Position.Z) * yawCF * CFrame.Angles(pitch, 0, 0)
		end
	end
	handOut(player, need, base)
end

---------------------------------------------------------------------
-- The window CONTROLES: one short text per player ("sensibilidad=normal;lado=izquierda;..."). The game sends it back in the
-- attribute `Controles`; the client only takes values it knows.
---------------------------------------------------------------------
local controlStore
pcall(function() controlStore = game:GetService("DataStoreService"):GetDataStore("DeCeroAStreamer_Controles_v1") end)
local unsaved = {} -- [player] = text not written yet
local function saveControls(player)
	local text = unsaved[player]
	unsaved[player] = nil
	if text and controlStore then
		local ok, err = pcall(function() controlStore:SetAsync("p_" .. player.UserId, text) end)
		if not ok then warn("[Controles] save failed: " .. tostring(err)) end
	end
end
local function validControls(text) return type(text) == "string" and #text <= 120 and string.match(text, "^[%w=;]+$") ~= nil end
local function keepControls(player, text)
	if not validControls(text) or player:GetAttribute("Controles") == text then return end
	player:SetAttribute("Controles", text)
	local waiting = unsaved[player] ~= nil
	unsaved[player] = text
	-- written once things have settled, not on every tap (and always when the player leaves)
	if not waiting then task.delay(15, function() if player.Parent then saveControls(player) end end) end
end
local function loadControls(player)
	if not controlStore then return end
	local ok, text = pcall(function() return controlStore:GetAsync("p_" .. player.UserId) end)
	if ok and validControls(text) and player:GetAttribute("Controles") == nil then player:SetAttribute("Controles", text) end
end
Players.PlayerAdded:Connect(loadControls)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(loadControls, p) end
game:BindToClose(function() for _, p in ipairs(Players:GetPlayers()) do saveControls(p) end end)

event.OnServerEvent:Connect(function(player, action, text)
	if action == "spawn" then
		spawnFor(player, "moto")
	elseif action == "horse" then
		spawnFor(player, "caballo")
	elseif action == "despawn" or action == "horseAway" then
		despawn(player)
	elseif action == "controles" then
		keepControls(player, text)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	despawn(player)
	lastSpawn[player] = nil
	saveControls(player)
end)

---------------------------------------------------------------------
-- Off-road rentals
---------------------------------------------------------------------
local function findDisplay(kind)
	for _, m in ipairs(workspace:GetDescendants()) do
		if m:IsA("Model") and m:GetAttribute("IsRentalDisplay") and m:GetAttribute("RentalKind") == kind then return m end
	end
	return nil
end

local function exitSpot(size, exclude)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = exclude
	op.RespectCanCollide = true
	for _, pad in ipairs(CollectionService:GetTagged("RentalExit")) do
		local yaw = math.rad(pad:GetAttribute("Yaw") or 0)
		local ground = pad.Position.Y
		local cf = CFrame.new(pad.Position.X, ground, pad.Position.Z) * CFrame.Angles(0, yaw, 0)
		local hits = workspace:GetPartBoundsInBox(cf + Vector3.new(0, size.Y / 2 + 0.6, 0), size, op)
		if #hits == 0 then return cf end
	end
	return nil
end

local function rentFor(player, kind)
	local now = os.clock()
	if lastSpawn[player] and now - lastSpawn[player] < COOLDOWN then return end
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local display = findDisplay(kind)
	if not display then notify(player, "Ese vehículo no está disponible.") return end
	lastSpawn[player] = now

	local _, ext = display:GetBoundingBox()
	local exclude = { char }
	for _, mm in pairs(mopeds) do table.insert(exclude, mm) end
	local spot = exitSpot(Vector3.new(math.max(ext.X, ext.Z) * 0.6, ext.Y, math.max(ext.X, ext.Z)), exclude)
	if not spot then notify(player, "La salida está ocupada, espera tantito.") return end

	despawn(player)
	local m = display:Clone()
	m.Name = "Renta_" .. kind .. "_" .. player.Name
	m:SetAttribute("IsRentalDisplay", nil)
	m:SetAttribute("IsMoped", true)
	m:SetAttribute("OwnerUserId", player.UserId)
	pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
	local chassis = m:FindFirstChild("Chassis")
	local seat = m:FindFirstChild("Seat")
	if not (chassis and seat) then m:Destroy() return end
	-- place it: the display is parked with its wheels on the lot; keep the same height above the ground
	local ride = m:GetAttribute("RideHeight") or 2
	local rel = chassis.CFrame:ToObjectSpace(m:GetPivot())
	m:PivotTo((spot * CFrame.new(0, ride + 0.4, 0)) * rel)

	seat.Disabled = false
	seat:SetAttribute("IsMoped", true)
	seat:SetAttribute("OwnerUserId", player.UserId)
	local passenger = m:FindFirstChild("Pasajero")
	if passenger then passenger.Disabled = false end

	m.PrimaryPart = chassis
	m.Parent = workspace
	Setup.prepare(m)
	pcall(function() chassis:SetNetworkOwner(player) end)
	mopeds[player] = m
	player:SetAttribute("HasMoped", true)
	m.AncestryChanged:Connect(function(_, parent)
		if parent == nil and mopeds[player] == m then
			mopeds[player] = nil
			if player.Parent then player:SetAttribute("HasMoped", false) end
		end
	end)
	notify(player, "¡Listo! Tu " .. (m:GetAttribute("RentalName") or kind) .. " es tuyo por " .. RENTAL_MINUTES .. " minutos. A las dunas.")

	task.delay(0.2, function()
		if seat.Parent and humanoid.Parent and humanoid.Health > 0 then
			humanoid.Sit = false
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then root.CFrame = seat.CFrame + Vector3.new(0, 3, 0) end
			seat:Sit(humanoid)
		end
	end)
	task.delay(RENTAL_MINUTES * 60 - 30, function()
		if m.Parent and mopeds[player] == m then notify(player, "Te quedan 30 segundos de renta.") end
	end)
	task.delay(RENTAL_MINUTES * 60, function()
		if m.Parent and mopeds[player] == m then
			notify(player, "Se acabó tu renta. ¡Vuelve pronto a Renta Off-Road del Río!")
			despawn(player)
		end
	end)
end

local function hookRentalPost(post)
	if not post:IsA("BasePart") or post:FindFirstChild("RentarPrompt") then return end
	local kind = post:GetAttribute("RentalKind")
	if not kind then return end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RentarPrompt"
	prompt.ActionText = "Rentar " .. kind
	prompt.ObjectText = "Renta Off-Road · " .. RENTAL_MINUTES .. " min"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = post
	prompt.Triggered:Connect(function(player) rentFor(player, kind) end)
end
for _, post in ipairs(CollectionService:GetTagged("RentalPost")) do hookRentalPost(post) end
CollectionService:GetInstanceAddedSignal("RentalPost"):Connect(hookRentalPost)

-- the ones on display: wheels standing up
for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") and m:GetAttribute("IsRentalDisplay") then Setup.stand(m) end
end

print("[DeCero] Starter motorcycle, horse + off-road rentals ready (v7)")
