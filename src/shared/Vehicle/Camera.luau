--[[
  DE CERO A STREAMER - Camera: how you see your vehicle while driving (client)

    local cam = Camera.new()
    cam:start(model, chassis)      takes the screen camera
    cam:update(dt, state, look)    every frame before drawing. state = { vel, up, forward, latAcc, longAcc, airTime,
                                   nitro (0..1), offroad (0..1), hood (Vector3), hoodDown (how far that view looks down,
                                   radians), bike, steep (0..1) and ground (the normal) while climbing,
                                   tail (where its flames end, seen from the chassis), low (pixels from the top of the
                                   screen to the gauges) };
                                   look = Controls:takeLook()
    cam:hit(size)                  shake: crashes and hard landings (size 0..1)
    cam:next()                     near -> far -> hood (a motorcycle: over the handlebars); returns the name of the view
    cam:inside()                   true while the picture is taken from the rider's place on a motorcycle
    cam:stop()                     gives the camera back to Roblox

  Near / far: follows behind with a little delay, so you see the car turn; in a drift it looks where the car is
  going, not where the nose points; it widens and drops back as you go faster and pulls in under braking; it never
  goes through walls or the ground. On a mountain it looks up or down the slope with the car. With nitro the car leaps
  away from it, and it looks down just as far as it takes to see the flames above the gauges. Dragging a finger (or the
  right mouse button) looks around, and it comes back by itself when you drive on.
]]

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Ground = require(script.Parent.Ground)

local Camera = {}
Camera.__index = Camera

local VIEWS = { "CERCA", "LEJOS", "COFRE" }
local UP = Vector3.yAxis

-- moves a toward b, the same way at any frame rate
local function ease(a, b, rate, dt)
	return a + (b - a) * (1 - math.exp(-rate * dt))
end
local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local function yawOf(v)
	return math.atan2(-v.X, -v.Z)
end
Camera.ease, Camera.wrap, Camera.yawOf = ease, wrap, yawOf

function Camera.new()
	return setmetatable({ view = 1, zoom = 1 }, Camera)
end

function Camera:start(model, chassis)
	self.model, self.chassis = model, chassis
	local cam = Workspace.CurrentCamera
	self.oldFov = self.on and self.oldFov or cam.FieldOfView
	self.on = true
	self.half = model:GetAttribute("HalfLength") or 4
	self.tall = 1.5
	local cf = chassis.CFrame
	self.yaw = yawOf(cf.LookVector)
	self.turn = 0
	self.y = cf.Position.Y
	self.slope, self.pull, self.wide, self.roll, self.air = 0, 0, 0, 0, 0
	self.steep, self.hill, self.boost, self.down = 0, 0, 0, 0
	self.freeYaw, self.freePitch, self.idle = 0, 0, 10
	self.shake, self.clock = 0, math.random() * 100
	self.room = nil
	-- glide in from wherever the camera was
	self.from, self.blend = cam.CFrame, 0
	cam.CameraType = Enum.CameraType.Scriptable
end

function Camera:stop()
	if not self.on then return end
	self.on = false
	local cam = Workspace.CurrentCamera
	cam.FieldOfView = self.oldFov or 70
	cam.CameraType = Enum.CameraType.Custom
	local char = Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then cam.CameraSubject = hum end
	self.model, self.chassis = nil, nil
end

function Camera:next()
	self.view = self.view % #VIEWS + 1
	self.from, self.blend = Workspace.CurrentCamera.CFrame, 0.35
	return self.view == 3 and self.bike and "MANUBRIO" or VIEWS[self.view]
end

function Camera:inside()
	return self.on and self.bike and self.view == 3 and (not self.from or self.blend > 0.6)
end

function Camera:hit(size)
	self.shake = math.min(1, math.max(self.shake, size))
end

-- how far back the camera can go before something solid is in the way
function Camera:clear(focus, back, distance)
	local ok, hit = pcall(Workspace.Spherecast, Workspace, focus, 0.7, back * distance, Ground.params)
	if ok and hit then return math.max(1.5, hit.Distance - 0.2) end
	return distance
end

function Camera:update(dt, s, look)
	local cam, chassis = Workspace.CurrentCamera, self.chassis
	if not (self.on and chassis and chassis.Parent) then return end
	dt = math.min(dt, 0.1)
	if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
	self.clock += dt
	self.bike = s.bike == true

	local cf, vel = chassis.CFrame, s.vel
	local flat = vel * Vector3.new(1, 0, 1)
	local speed = flat.Magnitude
	local upright = cf.UpVector.Y > 0.45
	local heading = cf.LookVector
	-- climbing: with the nose near straight up only the axles still tell which way it goes. A motorcycle's axles lean
	-- over with the rider; there it is the way it lies on the ground
	local steep = s.steep or 0
	if steep > 0.3 then
		local right = s.bike and heading:Cross(s.ground) or cf.RightVector
		upright, heading = true, heading * Vector3.new(1, 0, 1) + UP:Cross(right)
	end

	-- looking around
	self.idle += dt
	if look.yaw ~= 0 or look.pitch ~= 0 then
		self.idle = 0
		self.freeYaw = wrap(self.freeYaw + look.yaw)
		self.freePitch = math.clamp(self.freePitch + look.pitch, -0.35, 0.85)
	elseif self.idle > 1.4 and speed > 6 then
		self.freeYaw = ease(self.freeYaw, 0, 2.6, dt)
		self.freePitch = ease(self.freePitch, 0, 2.6, dt)
	end
	if look.zoom ~= 0 then self.zoom = math.clamp(self.zoom + look.zoom * 0.08, 0.7, 1.7) end

	-- which way to look: with the nose, or part of the way toward where it is sliding
	local want = self.yaw
	if upright then
		want = yawOf(heading)
		if speed > 10 and s.forward > 4 then
			local slide = wrap(yawOf(flat) - want)
			local much = math.clamp((math.abs(slide) - 0.08) / 0.3, 0, 1) * math.clamp((speed - 10) / 14, 0, 1)
			want += math.clamp(slide, -1.1, 1.1) * 0.55 * much
		end
	elseif speed > 10 then
		want = yawOf(flat)
	end
	-- follows like a spring without bounce: quick to react, no jerks
	local stiff = 7.5 + 3 * math.clamp(speed / 90, 0, 1)
	local error = wrap(want - self.yaw)
	local steps = math.max(1, math.ceil(dt / 0.012))
	local h = dt / steps
	for _ = 1, steps do
		self.turn += (stiff * stiff * error - 2 * stiff * self.turn) * h
		self.yaw += self.turn * h
		error = wrap(want - self.yaw)
	end
	self.yaw = wrap(self.yaw)

	-- height follows the road, not every bump
	local pos = cf.Position
	self.y = ease(self.y, pos.Y, (s.airTime or 0) > 0.15 and 9 or 13, dt)
	if math.abs(self.y - pos.Y) > 9 then self.y = pos.Y + 9 * math.sign(self.y - pos.Y) end
	local climb = (speed > 5 and s.forward > 0 and (s.airTime or 0) < 0.1) and math.clamp(vel.Y / speed, -0.4, 0.4) or 0
	self.slope = ease(self.slope, climb, 3, dt)
	-- on a mountain it tilts with the ground, uphill or downhill
	self.steep = ease(self.steep, steep, 3, dt)
	if steep > 0.05 then
		local dir = Vector3.new(-math.sin(self.yaw), 0, -math.cos(self.yaw))
		self.hill = ease(self.hill, math.atan2(-s.ground:Dot(dir), math.max(s.ground.Y, 0.1)), 4, dt)
	end

	-- speed: wider and further back
	local fast = math.clamp(speed / 125, 0, 1.15)
	local size = cam.ViewportSize
	local tallScreen = size.Y > size.X
	local nitro = s.nitro or 0
	local wide, pull = 15 * fast ^ 1.3 + 7 * nitro, math.clamp((s.longAcc or 0) * 0.032, -2, 3.2) + 1.6 * nitro + (s.forward < -3 and 3 or 0)
	self.wide = ease(self.wide, wide, nitro > 0.5 and 5.5 or 3.5, dt)
	self.pull = ease(self.pull, pull, nitro > 0.5 and 5.5 or 3.2, dt)
	self.boost = ease(self.boost, nitro, nitro > self.boost and 5 or 2.4, dt)
	self.roll = ease(self.roll, math.clamp(-(s.latAcc or 0) * 0.00022, -0.022, 0.022), 4, dt)

	-- shaking: crashes, landings, very high speed, rough ground
	self.shake = math.max(0, self.shake - dt * (1.6 + 2 * self.shake))
	local buzz = 0.05 * math.clamp((speed - 75) / 60, 0, 1) + 0.055 * (s.offroad or 0) * math.clamp(speed / 50, 0, 1) + 0.06 * (s.nitro or 0)
	local amount, t = buzz + 1.1 * self.shake * self.shake, self.clock * 11
	local jolt = Vector3.new(math.noise(t, 1.3), math.noise(t, 7.7), math.noise(t, 13.1)) * amount

	local goal
	if self.view == 3 then
		-- on the hood: moves with the car
		local at = s.hood or Vector3.new(0, 3, -2)
		local down = 0.05 + (s.hoodDown or 0)
		if s.bike then
			-- a rider keeps his eyes on the road: when the front comes up the view follows only halfway (not while turning over)
			local level = math.clamp((cf.UpVector.Y - 0.25) / 0.35, 0, 1) * (look.back and -1 or 1)
			down += math.asin(math.clamp(cf.LookVector.Y, -1, 1)) * 0.5 * level
		end
		local turn = CFrame.Angles(0, self.freeYaw + (look.back and math.pi or 0), 0) * CFrame.Angles(math.clamp(self.freePitch, -0.35, 0.5) - down, 0, 0)
		goal = CFrame.new((cf * CFrame.new(at)).Position) * cf.Rotation * turn + jolt * 0.35
		self.focus = pos
	else
		local far = self.view == 2 and 1.45 or 1
		local span = (self.half * 1.72 + 6.6) * self.zoom * (tallScreen and 1.14 or 1)
		local leap = self.view == 2 and 0 or 0.12 -- with nitro
		local distance = span * (far + leap * self.boost) + self.pull
		local along = self.hill * (self.hill > 0 and 0.7 or 1)
		local tilt = self.slope * 0.55 * (1 - self.steep) + along * self.steep
		local pitch = math.rad(13.5 + (self.view == 2 and 3 or 0) + (tallScreen and 2 or 0)) + self.freePitch - tilt
		pitch = math.clamp(pitch, math.rad(-6) - math.max(along, 0) * self.steep, math.rad(75))
		local yaw = self.yaw + self.freeYaw + (look.back and math.pi or 0)
		local focus = Vector3.new(pos.X, self.y, pos.Z) + UP * (s.bike and 1.9 or self.tall)
		local turn = CFrame.Angles(0, yaw, 0) * CFrame.Angles(-pitch, 0, 0)
		local back = -turn.LookVector
		local free = self:clear(focus, back, distance)
		-- jumps in at once when something is in the way, comes out slowly
		if not self.room or free < self.room then self.room = free else self.room = ease(self.room, free, 3.5 + 4 * nitro, dt) end
		-- look a little above the car, so the road ahead fills the screen
		goal = CFrame.new(focus + back * math.min(self.room, distance)) * turn.Rotation * CFrame.Angles(math.rad(6), 0, 0) + jolt
		-- nitro: on a phone the gauges cover the back of the car. Look down as far as it takes to see the flames above them,
		-- worked out for where the camera is going to be, so it goes there in one move
		local need = 0
		if nitro > 0.5 and s.tail and s.low and size.Y > 50 then
			local there = free < distance and free or span * (far + leap) + pull
			local p = (goal.Rotation + focus + back * there):PointToObjectSpace(cf:PointToWorldSpace(s.tail))
			local fov = math.rad((tallScreen and 76 or 67) + wide)
			if p.Z < -1 then need = math.atan2(-p.Y, -p.Z) - math.atan((s.low / size.Y * 2 - 1.02) * math.tan(fov / 2)) end
		end
		self.down = ease(self.down, math.clamp(need, 0, 0.21), nitro > 0.5 and 6 or 2.4, dt)
		goal *= CFrame.Angles(-self.down, 0, 0)
		goal *= CFrame.Angles(0, 0, self.roll)
		self.focus = focus
	end

	-- glide when getting in or changing the view
	if self.from then
		self.blend = math.min(1, self.blend + dt / 0.55)
		local b = self.blend * self.blend * (3 - 2 * self.blend)
		if self.blend >= 1 then self.from = nil else goal = self.from:Lerp(goal, b) end
	end

	cam.CFrame = goal
	cam.Focus = CFrame.new(self.focus)
	cam.FieldOfView = math.clamp((tallScreen and 76 or 67) + (self.view == 3 and 6 or 0) + self.wide, 40, 100)
end

return Camera
