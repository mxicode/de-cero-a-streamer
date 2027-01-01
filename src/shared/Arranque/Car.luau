--[[
  DE CERO A STREAMER - Car: a rival of the house on the drag strip, with whoever drives it (client)
  A copy of one of the models in ReplicatedStorage.ArranconesCarrera (map-edits/019_arrancones/rival.luau) in the paint of one of
  Arrancones.RIVALS. Every phone moves its own: nothing of it is on the server, one can't bump into it, and it costs nothing
  while nobody is near.

    local car = Car.new(rival)                 rival = Arrancones.rival(n, side), its plan in rival.plan (may come later)
    car:move(dt, x, z, look, how)              x, z = the middle between its axles, look = the way it goes. how = { speed, steer,
                                               rpm = 0..1, gas = 0..1, nitro = 0..1, pull = studs/s2, gear, burn = 0..1 (its tires
                                               spin and smoke), brake, on = false: engine off }
    car.data                                   its measures (Arrancones.CARS): front = from the middle to its nose
    car:throw()                                the parachute
    car:fade(part)                             0 = there, 1 = gone
    car:destroy()

  The body lifts its front when it pulls (the strong ones take the wheels off the ground) and dips when it brakes, the wheels turn
  as far as it goes, and it has the sound, smoke and flames of every other vehicle (Vehicle/Effects, Vehicle/Engines).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Arrancones = require(Shared.Arrancones)
local Effects = require(Shared.Vehicle.Effects)
local Chute = require(Shared.Vehicle.Chute)

local Car = {}
Car.__index = Car
Car.Folder = "ArranconesCarrera"

local HEAR, ALL, FAR = 260, 110, 560     -- studs: one hears it; moved in every frame; not moved at all from here on
local clamp, max, min, sin = math.clamp, math.max, math.min, math.sin

local function rgb(c) return Color3.fromRGB(c[1], c[2], c[3]) end
local function ease(a, b, rate, dt) return a + (b - a) * (1 - math.exp(-rate * dt)) end

-- the paint, and what the star wears
function Car.paint(model, rival)
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			if p.Name == "Pintura" and rival.paint then p.Color = rgb(rival.paint)
			elseif (p.Name == "Piloto_Camisa" or p.Name == "Piloto_Casco") and rival.suit then p.Color = rgb(rival.suit) end
		end
	end
end

local function home()
	local f = Workspace:FindFirstChild("ArranconesCarros")
	if not f then
		f = Instance.new("Folder")
		f.Name = "ArranconesCarros"
		f.Parent = Workspace
	end
	return f
end

function Car.new(rival)
	local folder = ReplicatedStorage:FindFirstChild(Car.Folder)
	local template = folder and folder:FindFirstChild(rival.car)
	local data = Arrancones.CARS[rival.car]
	if not (template and data and template:FindFirstChild("Chassis") and template:FindFirstChild("Ruedas")) then return nil end
	local m = template:Clone()
	m.Name = rival.id or "Rival"
	m:SetAttribute("NitroNivel", rival.car == "Caprichito" and 3 or 2)
	Car.paint(m, rival)
	local self = setmetatable({
		model = m, chassis = m.Chassis, rival = rival, data = data, late = 1, pitch = 0, roll = 0, front = 0, back = 0, shifts = 0, gear = 1, clock = math.random() * 9,
	}, Car)
	m.Chassis.CFrame = CFrame.new(Arrancones.START, -60, Arrancones.LANES[3])
	m.Parent = home()
	-- the joints of its four wheels, and where the two that leave smoke and marks stand on the ground
	self.joints, self.tires = {}, {}
	for _, j in ipairs(m.Ruedas:GetChildren()) do
		if j:IsA("Motor6D") then table.insert(self.joints, { joint = j, front = string.sub(j.Name, 7, 7) == "F" }) end
	end
	self.high = m:GetAttribute("RideHeight") or 1.6
	for i, side in ipairs({ -1, 1 }) do
		self.tires[i] = { contact = true, surface = "asphalt", slide = 0, width = rival.car == "Dragster" and 1.9 or 1.1, normal = Vector3.yAxis, at = Vector3.new(side * data.xr, -self.high, data.zr) }
	end
	self.sheet = { engine = { sound = data.sound, idle = data.idle, redline = data.redline } }
	if rival.go.steam then
		-- its radiator boils, always
		local at = Instance.new("Attachment")
		at.Name, at.Position = "Vapor", Vector3.new(0, 1.6, -data.front + 2.2)
		at.Parent = m.Chassis
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", 7, 1
		e.Lifetime, e.Speed, e.Acceleration = NumberRange.new(1, 1.8), NumberRange.new(1.5, 3), Vector3.new(0, 2, 0)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 3.4) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		e.EmissionDirection, e.SpreadAngle = Enum.NormalId.Top, Vector2.new(16, 16)
		e.Parent = at
		self.steam = e
	end
	return self
end

function Car:move(dt, x, z, look, how)
	local data, go = self.data, self.rival.go
	local middle = Vector3.new(x, Arrancones.FLOOR, z)
	local camera = Workspace.CurrentCamera
	local away = camera and (camera.CFrame.Position - middle).Magnitude or 0
	local burn, speed = how.burn or 0, how.speed or 0
	self.away = away
	self.clock += dt
	-- the wheels turn as far as it goes, the back ones also when they spin on the spot
	self.front = (self.front + speed * dt / data.rf) % (2 * math.pi)
	self.back = (self.back + (speed + 46 * burn) * dt / data.rr) % (2 * math.pi)
	-- its front comes up when it pulls (go.lift = how high with all it has) and dips when it brakes
	local pull = how.pull or 0
	local want = pull >= 0 and go.lift * min(1, pull / max((self.rival.plan and self.rival.plan.pace or 60) * go.quick, 1) * 1.25) or max(-0.03, pull * 0.0006)
	self.pitch = ease(self.pitch, want, want > self.pitch and 11 or 5, dt)
	-- an engine that runs shakes the whole car
	self.roll = how.on == false and 0 or 0.004 * sin(self.clock * 31) * (1 - min(1, speed / 30)) + 0.006 * burn * sin(self.clock * 47)
	self.late += dt
	if away > FAR or self.late < (away < ALL and 0 or 0.03) then
		if self.fx and away > HEAR then self.fx:sleep() end
		return
	end
	local step = min(self.late, 0.1)
	self.late = 0

	-- it turns around its back axle
	local axle = CFrame.new(0, data.rr - self.high, data.zr)
	local road = CFrame.lookAlong(middle + Vector3.new(0, self.high, 0), look)
	self.chassis.CFrame = road * axle * CFrame.Angles(self.pitch, 0, 0) * axle:Inverse() * CFrame.Angles(0, 0, self.roll)
	-- the back wheels stay on the road, the front ones hang down as far as their springs let them
	local droop = clamp(sin(self.pitch) * (data.zr - data.zf), -0.2, 0.42)
	local front = CFrame.new(0, -droop, 0) * CFrame.Angles(0, how.steer or 0, 0) * CFrame.Angles(-self.front, 0, 0)
	local back = CFrame.Angles(-self.back, 0, 0)
	for _, w in ipairs(self.joints) do w.joint.Transform = w.front and front or back end
	if self.steam then self.steam.Enabled = away < 200 and not self.faded end
	if self.chute then self.chute:update(step, look * max(speed, 0.01)) end
	if away < HEAR then
		if not self.fx then self.fx = Effects.new(self.model, self.sheet, false) end
		local gear = how.gear or 1
		if gear > self.gear then self.shifts += 1 end
		self.gear = gear
		for _, w in ipairs(self.tires) do
			w.point, w.right, w.slide = road:PointToWorldSpace(w.at), road.RightVector, max(burn * 34, (how.smoke or 0) * 30)
		end
		self.fx:update(step, {
			speed = speed, on = how.on ~= false, rolling = false, nitro = how.nitro or 0, wheels = self.tires, brake = how.brake == true, reverse = false, air = false,
			shifted = self.shifts, rpm = max(how.rpm or 0.14, burn * 0.86), throttle = max(how.gas or 0, burn),
		})
	elseif self.fx then self.fx:sleep() end
end

-- a parachute of the same kind as everybody's; it opens only once
function Car:throw()
	if self.chute or (self.away or 0) > FAR then return end
	self.chute = Chute.new(self.model, self.chassis)
	self.chute:throw(Vector3.xAxis)
	if self.fx then self.fx:chute() end
end

function Car:fade(part)
	self.faded = part > 0 or nil
	for _, p in ipairs(self.model:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = part end
	end
end

function Car:destroy()
	if self.fx then self.fx:destroy() end
	if self.chute then self.chute:destroy() end
	self.fx, self.chute = nil, nil
	self.model:Destroy()
end

return Car
