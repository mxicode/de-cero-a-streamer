--[[
  DE CERO A STREAMER - Vehicle setup (server only)

    Setup.prepare(model)   makes a vehicle ready to drive: wheels and suspension arms on joints (Rig), parked on its
                           tires, seat rules, headlights. Call it once, when the model is already in the Workspace.
    Setup.stand(display)   stands the wheels of a vehicle on display up (the rentals came with theirs lying flat)
    Setup.startRelay()     passes what each driver is doing (steering, engine, skids) on to the players nearby, so
                           everybody sees and hears every car right. Called once by vehicleServer.

  Who moves the vehicle: the driver's own device (see the Drive module). The server only decides who may drive.

  What a vehicle model needs: a part named Chassis, a VehicleSeat named Seat, wheels the Rig module knows, the
  attribute OwnerUserId (who may drive it) and invisible balls named Collider at the wheels. The rest is optional.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rig = require(script.Parent.Rig)
local Specs = require(script.Parent.Specs)

local Setup = {}

-- parked: the invisible balls stand on the ground like tires with the handbrake on
local PARKED = PhysicalProperties.new(0.7, 0.95, 0, 100, 1)

local function joinedToChassis(model, chassis)
	local links = {}
	local function link(a, b)
		if not (a and b) then return end
		links[a] = links[a] or {}
		links[b] = links[b] or {}
		table.insert(links[a], b)
		table.insert(links[b], a)
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("WeldConstraint") or d:IsA("JointInstance") then link(d.Part0, d.Part1) end
	end
	local seen, queue = { [chassis] = true }, { chassis }
	while #queue > 0 do
		for _, p in ipairs(links[table.remove(queue)] or {}) do
			if not seen[p] then
				seen[p] = true
				table.insert(queue, p)
			end
		end
	end
	return seen
end

-- the balls under the wheels: same size as the tires, not wider than them
local function supports(model, chassis, plan, folder)
	local bike = plan.isBike
	for _, ball in ipairs(model:GetChildren()) do
		if ball:IsA("BasePart") and ball.Name == "Collider" then
			local at = chassis.CFrame:PointToObjectSpace(ball.Position)
			local best, index, bd
			for i, w in ipairs(plan.wheels) do
				local d = (Vector3.new(at.X, 0, at.Z) - Vector3.new(w.center.X, 0, w.center.Z)).Magnitude
				if not bd or d < bd then best, index, bd = w, i, d end
			end
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("WeldConstraint") and (d.Part0 == ball or d.Part1 == ball) then d:Destroy() end
			end
			local side = at.X < 0 and -1 or 1
			local x = side * (math.abs(best.center.X) + best.width / 2 - best.radius)
			if bike then x = 0 elseif math.abs(best.center.X) < 0.5 then x = side * 0.9 end
			local rest = Vector3.new(x, best.center.Y, best.center.Z)
			ball.Size = Vector3.one * best.radius * 2
			ball.CustomPhysicalProperties = PARKED
			ball.CanCollide = true
			local weld = Instance.new("Weld")
			weld.Name = "Support"
			weld.Part0, weld.Part1 = chassis, ball
			weld.C0 = CFrame.new(rest)
			weld:SetAttribute("Rest", rest)
			weld:SetAttribute("Wheel", index)
			weld.Parent = folder
		end
	end
end

-- garage lift kit: the wheels stay on the ground and the body goes up
local function applyLift(model, folder)
	local base, now = model:GetAttribute("BaseRideHeight"), model:GetAttribute("RideHeight")
	local lift = (base and now) and math.max(0, now - base) or 0
	for _, w in ipairs(folder:GetChildren()) do
		if w.Name == "Support" then w.C0 = CFrame.new(w:GetAttribute("Rest") - Vector3.new(0, lift, 0)) end
	end
end

-- the box that hits walls and other cars. Dealer cars have one; it is lowered to bumper height so low walls stop
-- the bumper and not something behind it. Rentals and the simple moto had none. A box with the attribute Exacta stays
-- the way it was made (the motorcycle's).
local WHEEL = { Llanta = true, Rin = true, Rayo = true, Tire = true, Rim = true }   -- the tires reach further than the body
local function body(model, chassis, plan)
	local box = model:FindFirstChild("CuerpoColision")
	local ground = 0
	for _, w in ipairs(plan.wheels) do ground = math.min(ground, w.center.Y - w.radius) end
	if box then
		local at = chassis.CFrame:ToObjectSpace(box.CFrame)
		local top, bottom = at.Y + box.Size.Y / 2, at.Y - box.Size.Y / 2
		local overhang = math.max(1, math.abs(at.Z) + box.Size.Z / 2 - math.abs(plan.wheels[1].center.Z))
		-- high enough to go up a 25 degree ramp without touching
		local want = math.clamp(ground + overhang * 0.47, ground + 1.55, bottom)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("WeldConstraint") and (d.Part0 == box or d.Part1 == box) then d:Destroy() end
		end
		if not box:GetAttribute("Exacta") then
			box.Size = Vector3.new(box.Size.X, top - want, box.Size.Z)
			box.CFrame = chassis.CFrame * CFrame.new(at.X, (top + want) / 2, at.Z)
		end
	else
		local minZ, maxZ, top = 0, 0, 1
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 0.9 and not string.find(d.Name, "atigo", 1, true) and not WHEEL[d.Name] then
				local c, h = chassis.CFrame:ToObjectSpace(d.CFrame), d.Size / 2
				local reach = math.abs(c.RightVector.Z) * h.X + math.abs(c.UpVector.Z) * h.Y + math.abs(c.LookVector.Z) * h.Z
				minZ, maxZ = math.min(minZ, c.Z - reach), math.max(maxZ, c.Z + reach)
				top = math.max(top, c.Y)
			end
		end
		box = Instance.new("Part")
		box.Name = "CuerpoColision"
		local bottom = ground + 1.7
		top = math.clamp(top, bottom + 1, 3)
		box.Size = Vector3.new(math.max(chassis.Size.X * 0.95, 1), top - bottom, maxZ - minZ)
		box.CFrame = chassis.CFrame * CFrame.new(0, (top + bottom) / 2, (minZ + maxZ) / 2)
		box.Transparency = 1
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box.Massless = true
		box.CollisionGroup = chassis.CollisionGroup
		box.Anchored = true
		box.Parent = model
	end
	-- sheet metal slides along a wall, it does not stick to it or bounce like rubber
	box.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.12, 0.12, 20, 20)
	chassis.CustomPhysicalProperties = PhysicalProperties.new(chassis.CurrentPhysicalProperties.Density, 0.12, 0.05, 20, 20)
end

-- the pickups' lamps only glow on the left (TailLight is neon, TailLight2 is not): both sides look the same
local function pairLamps(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			local twin = model:FindFirstChild(d.Name .. "2", true)
			if twin and twin:IsA("BasePart") and twin.Material ~= Enum.Material.Neon then
				twin.Material, twin.Color = d.Material, d.Color
			end
		end
	end
end

-- something at the back has to light up when it brakes: the quad came without lamps there
local function tailLamp(model, chassis)
	local fender, far
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			if string.match(d.Name, "^BrakeLight") or string.match(d.Name, "^Tail") or d.Name == "ThirdBrake" or d.Name == "Calavera" then return end
			local z = chassis.CFrame:PointToObjectSpace(d.Position).Z
			if d.Name == "Salpicadera" and (not far or z > far) then fender, far = d, z end
		end
	end
	if not fender or far < 0 then return end
	local lamp = Instance.new("Part")
	lamp.Name = "TailLight"
	lamp.Size = Vector3.new(math.min(1.8, fender.Size.X * 0.5), 0.26, 0.14)
	lamp.CFrame = fender.CFrame * CFrame.new(0, 0, fender.Size.Z / 2 + 0.05)
	lamp.Color = Color3.fromRGB(150, 22, 20)
	lamp.Material = Enum.Material.SmoothPlastic
	lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = false, false, false, false
	lamp.Massless = true
	lamp.Anchored = true
	lamp.Parent = model
end

local function headlights(model)
	local lamps = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d.Name == "LuzFaro" then table.insert(lamps, d) end
	end
	if #lamps == 0 then
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and (d.Name == "Faro" or d.Name == "Headlight") then
				local l = Instance.new("SpotLight")
				l.Name = "LuzFaro"
				l.Face = Enum.NormalId.Front
				l.Angle, l.Range, l.Brightness = 80, 50, 3
				l.Color = Color3.fromRGB(255, 244, 220)
				l.Parent = d
				table.insert(lamps, l)
			end
		end
	end
	local function update()
		local t = Lighting.ClockTime
		local on = t < 6.5 or t > 18
		for _, l in ipairs(lamps) do l.Enabled = on end
	end
	update()
	local c = Lighting:GetPropertyChangedSignal("ClockTime"):Connect(update)
	model.Destroying:Connect(function() c:Disconnect() end)
end

local function seatRules(model, chassis, seat)
	seat:SetAttribute("IsMoped", true)
	model:SetAttribute("IsMoped", true)
	local function syncOwner() seat:SetAttribute("OwnerUserId", model:GetAttribute("OwnerUserId")) end
	syncOwner()
	model:GetAttributeChangedSignal("OwnerUserId"):Connect(syncOwner)
	local function occupied()
		local hum = seat.Occupant
		if not hum then return end
		local plr = Players:GetPlayerFromCharacter(hum.Parent)
		local owner = model:GetAttribute("OwnerUserId")
		if plr and (owner == nil or owner == plr.UserId) then
			if owner == nil then model:SetAttribute("OwnerUserId", plr.UserId) end
			pcall(function() chassis:SetNetworkOwner(plr) end)
		else
			task.defer(function() hum.Sit = false end) -- not yours: ride in a passenger seat
		end
	end
	seat:GetPropertyChangedSignal("Occupant"):Connect(occupied)
	occupied()
end

function Setup.prepare(model)
	local chassis = model:FindFirstChild("Chassis")
	local seat = model:FindFirstChild("Seat")
	if not (chassis and seat) or model:FindFirstChild(Rig.FolderName) then return false end
	-- the movers of the old driving system would fight the new one
	for _, name in ipairs({ "DriveVelocity", "DriveAlign", "DriveAttachment" }) do
		local d = chassis:FindFirstChild(name)
		if d then d:Destroy() end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true end
	end
	local plan = Rig.build(model)
	if plan then
		local folder = model:FindFirstChild(Rig.FolderName)
		supports(model, chassis, plan, folder)
		body(model, chassis, plan)
		tailLamp(model, chassis)
		applyLift(model, folder)
		model:GetAttributeChangedSignal("RideHeight"):Connect(function() applyLift(model, folder) end)
		model:GetAttributeChangedSignal("BaseRideHeight"):Connect(function() applyLift(model, folder) end)
	else
		warn("[Vehiculos] " .. model.Name .. ": no encontré sus llantas, no se va a poder manejar")
	end
	-- everything that is not on a joint is part of the body
	local joined = joinedToChassis(model, chassis)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and not joined[d] then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = chassis, d
			w.Parent = chassis
		end
	end
	-- top speed and launch: its stock numbers (the garage puts its upgrades on top of them a moment later)
	local kind = { VehicleKey = model:GetAttribute("VehicleKey"), RentalKind = model:GetAttribute("RentalKind") }
	local stock = Specs.Stock[Specs.keyOf(kind)]
	if stock and model:GetAttribute("BaseMaxSpeed") == nil then
		model:SetAttribute("MaxSpeed", stock.speed)
		model:SetAttribute("Accel", stock.accel)
	end
	-- how far each wheel can hang down: the stream uses it to tell when the vehicle is really flying
	if plan then
		local sheet = Specs.forVehicle(kind)
		for _, j in ipairs(model[Rig.FolderName]:GetChildren()) do
			if j:GetAttribute("Kind") == "wheel" then j:SetAttribute("Hang", (j:GetAttribute("Front") and sheet.front or sheet.rear).droop) end
		end
	end
	chassis.RootPriority = 100
	model.PrimaryPart = chassis
	pairLamps(model)
	headlights(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = false end
	end
	seatRules(model, chassis, seat)
	return plan ~= nil
end

function Setup.stand(display)
	return Rig.stand(display)
end

---------------------------------------------------------------------
-- Telling the players nearby what each driver is doing (steering, engine, skids). It only changes how that car
-- looks and sounds to them: a cheater can't move anything with it.
---------------------------------------------------------------------
Setup.StateBytes = 10
local RELAY_RANGE = 420

function Setup.startRelay()
	local remote = ReplicatedStorage:FindFirstChild("VehicleState")
	if remote then return remote end
	remote = Instance.new("UnreliableRemoteEvent")
	remote.Name = "VehicleState"
	remote.Parent = ReplicatedStorage
	local last = {}
	remote.OnServerEvent:Connect(function(player, state)
		if typeof(state) ~= "buffer" or buffer.len(state) ~= Setup.StateBytes then return end
		local now = os.clock()
		if now - (last[player] or 0) < 0.05 then return end
		last[player] = now
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		local model = seat and seat.Parent
		if not (model and seat.Name == "Seat" and model:GetAttribute("OwnerUserId") == player.UserId) then return end
		local from = seat.Position
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - from).Magnitude < RELAY_RANGE then remote:FireClient(other, model, state) end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
	return remote
end

return Setup
