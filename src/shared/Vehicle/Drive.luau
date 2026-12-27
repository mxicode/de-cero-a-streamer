--[[
  DE CERO A STREAMER - Drive: one vehicle, simulated on the driver's own device (client)

    local car = Drive.new(model)       nil until every part of the vehicle has arrived
    car:frame(dt, input)               before every physics step; `input` as in Physics:step
    car:help(dt, input)                a few times per second: flipped, in the water, stuck -> puts it back on the road
    car:rescue(why)                    puts it back right now
    car:leave() / car:resume()         the driver got out: the car brakes to a stop by itself (keep calling frame)
    car:close()                        lets go of the vehicle; it stands on its parking supports

  Every frame it reads where the chassis is and how it moves, drops each wheel onto the ground, lets the Physics
  module work out the suspension, tires and engine, and gives the chassis exactly the push and twist that come out of
  it. Everything else (walls, other cars, gravity) is still Roblox's own physics.
]]

local Physics = require(script.Parent.Physics)
local Specs = require(script.Parent.Specs)
local Rig = require(script.Parent.Rig)
local Ground = require(script.Parent.Ground)

local Drive = {}
Drive.__index = Drive

-- while driving, the balls sit where the wheels are when the suspension is fully squeezed: walls and high steps stop
-- them, and they are the hard stop of the suspension
local SLICK = PhysicalProperties.new(0.7, 0, 0, 100, 100)
local PARKED = PhysicalProperties.new(0.7, 0.95, 0, 100, 1)

-- the box that hits things (Setup.body), as the simulation wants it
local function shell(model, rig)
	local box, chassis = model:FindFirstChild("CuerpoColision"), rig.chassis
	if not box then return nil end
	local at = chassis.CFrame:ToObjectSpace(box.CFrame).Position
	local h = box.Size / 2
	return { front = at.Z - h.Z, rear = at.Z + h.Z, bottom = at.Y - h.Y, belly = -chassis.Size.Y / 2, half = h.X * 0.9 }
end

function Drive.new(model)
	local rig = Rig.open(model)
	if not rig then return nil end
	local self = setmetatable({}, Drive)
	self.model, self.rig, self.chassis = model, rig, rig.chassis
	self.spec = Specs.forVehicle(model:GetAttributes())
	self.sim = Physics.new(self.spec, rig.layout, shell(model, rig))
	self.sim.landing = function(from, velocity, gravity) return self:landing(from, velocity, gravity) end
	self.sim.clear = function(from, to) return Ground.ray(from, to - from) == nil end
	self.casters = {}
	for i, w in ipairs(self.sim.wheels) do self.casters[i] = Ground.newWheel(w.radius, w.width) end

	local chassis = self.chassis
	local at = Instance.new("Attachment")
	at.Name = "DriveCenter"
	at.Parent = chassis
	local force = Instance.new("VectorForce")
	force.Name = "DriveForce"
	force.Attachment0 = at
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.zero
	force.Parent = chassis
	local torque = Instance.new("Torque")
	torque.Name = "DriveTorque"
	torque.Attachment0 = at
	torque.RelativeTo = Enum.ActuatorRelativeTo.World
	torque.Torque = Vector3.zero
	torque.Parent = chassis
	self.at, self.force, self.torque = at, force, torque

	self.supports = {}
	for _, w in ipairs(model[Rig.FolderName]:GetChildren()) do
		if w.Name == "Support" and w.Part1 then table.insert(self.supports, { weld = w, ball = w.Part1, rest = w:GetAttribute("Rest"), wheel = w:GetAttribute("Wheel") }) end
	end
	self.stand = {}
	for _, d in ipairs(model:GetChildren()) do
		if d.Name == "Soporte" then table.insert(self.stand, d) end
	end

	self.retune = false
	self.changed = model.AttributeChanged:Connect(function(name)
		if name == "MaxSpeed" or name == "Accel" or name == "Grip" or name == "RideHeight" or name == "BaseRideHeight" then self.retune = true end
	end)

	-- pick up the motion it already has
	local v = chassis.AssemblyLinearVelocity
	local cf = chassis.CFrame * rig.frame
	self.sim.vel, self.sim.back, self.sim.up, self.sim.right = v, -cf.LookVector, cf.UpVector, cf.RightVector
	self.sim:reset()
	self.time, self.crash = 0, 0
	Ground.refresh(true) -- the wheels must not land on this car's own body
	self.safe, self.safeAt = {}, 0
	self.trouble = { flip = 0, water = 0, stuck = 0, rescues = 0, last = -100 }
	self:guards(true)
	return self
end

-- the balls: at bump height and slippery while driving, on the ground with grip when parked
function Drive:guards(driving)
	local lift = self.spec.lift or 0
	for _, s in ipairs(self.supports) do
		local w = self.sim.wheels[s.wheel]
		local want = CFrame.new(s.rest + Vector3.new(0, (driving and w.bump or 0) - lift, 0))
		if s.weld.C0 ~= want then s.weld.C0 = want end
		if s.slick ~= driving then
			s.slick = driving
			s.ball.CustomPhysicalProperties = driving and SLICK or PARKED
		end
	end
	for _, p in ipairs(self.stand) do
		if p.CanCollide == driving then p.CanCollide = not driving end
	end
	self.guardCheck = 0
end

function Drive:frame(dt, input)
	local chassis, sim, rig = self.chassis, self.sim, self.rig
	if dt <= 0 or not rig:alive() then return false end
	self.time += dt
	if self.retune then
		self.retune = false
		self.spec = Specs.forVehicle(self.model:GetAttributes())
		sim:tune(self.spec)
		self:guards(true)
	end
	-- the server owns the parking position of the balls; keep ours while driving
	self.guardCheck += dt
	if self.guardCheck > 0.5 then self:guards(true) end
	Ground.refresh()

	local cf = chassis.CFrame * rig.frame
	local right, up, back, pos = cf.RightVector, cf.UpVector, -cf.LookVector, cf.Position
	local mass = chassis.AssemblyMass
	local arm = pos - chassis.AssemblyCenterOfMass
	local vc, spin = chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity

	-- something other than the car's own physics changed its speed: a crash
	local hit, twist = 0, 0
	if self.expect and self.time > 0.6 then hit, twist = (vc - self.expect).Magnitude, (spin - self.expectSpin).Magnitude end
	self.crash, self.twisted = hit, twist

	-- just got in: until the server hands the car over it is not ours to move (and an anchored car can't move)
	local waiting = (chassis.ReceiveAge > 0 and self.time < 1.5) or mass > 1e6
	if waiting then
		sim.vel, sim.back, sim.up, sim.right = vc, back, up, right
		sim:reset()
	end

	sim:begin(dt, pos, right, up, back, vc + spin:Cross(arm), spin)
	if sim.spec.climb then sim:lookAhead(Ground.feel) end
	for i, w in ipairs(sim.wheels) do
		local top, u, r, b = sim:castPose(i)
		local distance, point, normal, surface, moving, wild = Ground.wheel(self.casters[i], top, u, r, b, w.travel)
		if sim.spec.climb then sim:feel(i, distance, point, normal, surface, moving, wild)
		else sim:setGround(i, distance, point, normal, surface, moving, wild) end
	end
	if self.leaving then
		local speed = vc.Magnitude
		input = { hand = 1, brake = speed > 4 and 1 or 0 }
		self.stopped = (speed < 0.6 and spin.Magnitude < 0.3 and sim.grounded and sim.grounded > 0) and (self.stopped or 0) + dt or 0
	end
	local v1, w1 = sim:step(dt, input)
	if v1 ~= v1 or w1 ~= w1 or v1.Magnitude > 2000 then
		-- should never happen; start over from how the car really moves
		sim.vel = vector.zero
		sim:reset()
		self.force.Force, self.torque.Torque, self.expect = Vector3.new(0, mass * workspace.Gravity, 0), Vector3.zero, nil
		return false
	end
	local goal = v1 - w1:Cross(arm + spin:Cross(arm) * dt)
	if waiting then
		self.force.Force, self.torque.Torque, self.expect = Vector3.zero, Vector3.zero, nil
	else
		self.force.Force = mass * ((goal - vc) / dt + Vector3.new(0, workspace.Gravity, 0))
		self.torque.Torque = chassis:AngularAccelerationToTorque((w1 - spin) / dt, spin)
		self.expect, self.expectSpin = goal, w1
	end

	for i, w in ipairs(sim.wheels) do
		rig:pose(i, w.y + w.bump - w.s - rig.wheels[i].modelY, w.angle, w.spin)
	end
	self.speed = sim.forward
	return true
end

-- how long a flight that starts here lasts (seconds, 3 at the most) and which way the ground faces where it comes down.
-- The rider of a motorcycle has to know before turning over (TRICKS in Physics). `from` = the center of mass
local LONGEST = 3
function Drive:landing(from, velocity, gravity)
	local low = self.sim.groundY - self.sim.com.y + 0.25 -- the tires, a little above their lowest point
	local under = Ground.ray(from, Vector3.new(0, low, 0))
	if under then return 0, under.Normal end
	local at, t = from + Vector3.new(0, low, 0), 0
	while t < LONGEST do
		local dt = t < 1 and 0.1 or 0.2
		local move = velocity * dt - Vector3.new(0, gravity * dt * (t + dt / 2), 0)
		local hit = Ground.ray(at, move)
		if hit then return t + dt * hit.Distance / math.max(vector.magnitude(move), 0.01), hit.Normal end
		at, t = at + move, t + dt
	end
	return LONGEST, Vector3.yAxis
end

---------------------------------------------------------------------
-- Help: puts the vehicle back on the road when it can't get there by itself
---------------------------------------------------------------------
function Drive:place(cf)
	local chassis = self.chassis
	chassis.CFrame = cf
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	self.sim.vel = vector.zero
	self.sim:reset()
	self.expect = nil
end

local function upright(cf, lift)
	local look = cf.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.05 then look = cf.UpVector * Vector3.new(1, 0, 1) end
	if look.Magnitude < 0.05 then look = Vector3.zAxis end
	return CFrame.lookAlong(cf.Position + Vector3.new(0, lift or 0, 0), look)
end

-- the last good spot on the way here, at least `away` studs from where it is now
function Drive:lastSafe(away)
	local here = self.chassis.Position
	for i = #self.safe, 1, -1 do
		if (self.safe[i].Position - here).Magnitude > away then
			local cf = self.safe[i]
			for k = #self.safe, i, -1 do table.remove(self.safe, k) end
			return cf
		end
	end
	return nil
end

-- returns what was wrong ("agua", "fuera", "volcado", "atorado") or nil
function Drive:help(dt, input)
	local chassis, sim, t = self.chassis, self.sim, self.trouble
	local cf = chassis.CFrame
	local pos, up = cf.Position, cf.UpVector
	local speed = chassis.AssemblyLinearVelocity.Magnitude
	local standing = -sim.groundY

	-- under water, floating with no wheel on the bottom, or below the floor of the map (no dry ground is that low)
	local water = Ground.water(pos)
	local wheelsDown = sim.grounded or 0
	local under = pos.Y < -5 or (water ~= nil and (water > pos.Y + 0.4 or (wheelsDown == 0 and water > pos.Y - 1)))
	local all = wheelsDown == #sim.wheels

	-- remember good spots along the way
	self.safeAt += dt
	if all and up.Y > 0.93 and speed > 3 and not (water and water > pos.Y - standing) and self.safeAt > 0.25 then
		self.safeAt = 0
		local last = self.safe[#self.safe]
		if not last or (last.Position - pos).Magnitude > 14 then
			table.insert(self.safe, upright(cf))
			if #self.safe > 12 then table.remove(self.safe, 1) end
		end
	end

	t.water = under and t.water + dt or 0
	-- nose up on a steep slope with the tires on the ground is not upside down (vehicles that climb)
	local steep = sim.climb.steep > 0.3 and wheelsDown > 0 and vector.dot(sim.up, sim.climb.n) > 0.6
	t.flip = (up.Y < 0.35 and speed < 8 and not steep) and t.flip + dt or 0
	local pushing = (input.gas or 0) > 0.3 or (input.brake or 0) > 0.3
	t.stuck = (pushing and speed < 1.5 and wheelsDown <= #sim.wheels / 2 and up.Y >= 0.35) and t.stuck + dt * (steep and 0.5 or 1) or 0

	local what
	if t.water > 1.1 or pos.Y < -60 then what = water and "agua" or "fuera"
	elseif t.flip > 1.4 then what = "volcado"
	elseif t.stuck > 1.6 then what = "atorado" end
	if what then self:rescue(what) end
	return what
end

function Drive:rescue(why)
	local t = self.trouble
	t.water, t.flip, t.stuck = 0, 0, 0
	local again = self.time - t.last < 8
	t.last = self.time
	local cf = self.chassis.CFrame
	local pos = cf.Position
	local to
	if why == "volcado" and not again then
		-- set it on its wheels right here, on top of whatever is below
		local floor = Ground.ray(pos + Vector3.new(0, 5, 0), Vector3.new(0, -16, 0))
		local y = (floor and floor.Position.Y - self.sim.groundY or pos.Y) + 0.6
		to = upright(cf) + Vector3.new(0, y - pos.Y, 0)
	else
		local safe = self:lastSafe((why == "agua" or why == "fuera") and 10 or 6)
		to = safe and safe + Vector3.new(0, 0.6, 0) or upright(cf, 4)
	end
	self:place(to)
end

---------------------------------------------------------------------
function Drive:leave()
	self.leaving, self.stopped, self.leftAt = true, 0, self.time
end

function Drive:resume()
	self.leaving = false
end

-- true when a car without a driver has come to rest (or is gone)
function Drive:done()
	return not self.rig:alive() or (self.leaving == true and (self.stopped > 0.25 or self.time - self.leftAt > 12))
end

function Drive:close()
	if self.closed then return end
	self.closed = true
	self.changed:Disconnect()
	self.force:Destroy()
	self.torque:Destroy()
	self.at:Destroy()
	if self.rig:alive() then self:guards(false) end
	for _, p in ipairs(self.casters) do p:Destroy() end
end

return Drive
