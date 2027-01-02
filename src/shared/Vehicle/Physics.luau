--!native
--!optimize 2
--[[
  DE CERO A STREAMER - Vehicle physics core

  A real vehicle simulation, with no Roblox objects in it. It only does math, so the same file runs in the
  game (on the driver's device) and in the test simulator (map-edits/driving-tests).

  What is simulated for every wheel, about 240 times per second:
   - spring, damper (soft when compressing, firm when extending), anti-roll bar and bump stop
   - the weight of the wheel itself bouncing between the spring and the tire
   - tire grip: side slip and wheel spin share one grip limit, more load gives less grip per kilo, a sliding
     tire grips less than a rolling one, and a parked tire holds the car on a hill
   - brakes with ABS, handbrake, traction control and stability control
  Plus: engine torque curve, clutch, automatic / manual gearbox or CVT, limited-slip differentials,
  air drag, downforce and engine braking.

  UNITS: studs, seconds, radians. 1 stud = 0.28 m, so 1 stud/s = 1 km/h. Everything is per unit of vehicle
  mass (forces are accelerations), so Roblox's mass does not change how a vehicle drives.

  HOW IT IS USED EACH FRAME
    sim:begin(dt, pos, right, up, back, vel, angVel)      where the chassis is and how it moves
    for each wheel: ask the world for the ground at sim:castPose(i), then sim:setGround(i, ...)
    vel, angVel = sim:step(dt, input)                     how it should be moving after dt seconds
]]

local dot, cross, magnitude, normalize, vec = vector.dot, vector.cross, vector.magnitude, vector.normalize, vector.create
local abs, min, max, clamp, sqrt, sign = math.abs, math.min, math.max, math.clamp, math.sqrt, math.sign
local atan, atan2, tan, sin, cos, ceil = math.atan, math.atan2, math.tan, math.sin, math.cos, math.ceil
local noise, pi, huge = math.noise, math.pi, math.huge

local ZERO = vector.zero
local WORLD_UP = vec(0, 1, 0)
local RPM = 60 / (2 * pi)
local TURN = 2 * pi

local Physics = {}
Physics.__index = Physics

---------------------------------------------------------------------
-- Ground types. mu = grip against dry asphalt, roll = rolling drag (in g), slide = grip kept while sliding,
-- bump = height of the small bumps in the surface, loose = 1 for ground that all-terrain tires bite into
---------------------------------------------------------------------
Physics.Surfaces = {
	asphalt = { mu = 1.00, roll = 0.012, slide = 0.78, bump = 0.000, loose = 0 },
	concrete = { mu = 0.98, roll = 0.012, slide = 0.78, bump = 0.000, loose = 0 },
	tile = { mu = 0.80, roll = 0.010, slide = 0.72, bump = 0.000, loose = 0 },
	metal = { mu = 0.80, roll = 0.010, slide = 0.72, bump = 0.000, loose = 0 },
	wood = { mu = 0.85, roll = 0.015, slide = 0.76, bump = 0.010, loose = 0 },
	dirt = { mu = 0.80, roll = 0.030, slide = 0.90, bump = 0.045, loose = 0.7 },
	grass = { mu = 0.66, roll = 0.045, slide = 0.88, bump = 0.040, loose = 0.8 },
	sand = { mu = 0.64, roll = 0.085, slide = 0.94, bump = 0.050, loose = 1 },
	ice = { mu = 0.25, roll = 0.010, slide = 0.85, bump = 0.000, loose = 0 },
}

local function smooth(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function approach(x, target, step)
	if x < target then return min(target, x + step) end
	return max(target, x - step)
end
local function curve(points, x)
	local n = #points
	if x <= points[1][1] then return points[1][2] end
	for i = 2, n do
		local p = points[i]
		if x <= p[1] then
			local q = points[i - 1]
			return q[2] + (p[2] - q[2]) * (x - q[1]) / (p[1] - q[1])
		end
	end
	return points[n][2]
end
Physics.curve = curve

---------------------------------------------------------------------
-- Building a vehicle from its design sheet (Specs) and where its wheels are
--   wheels: array of { x, y, z, radius, width, front = bool }  positions from the chassis center, car standing still
--   shell:  { front, rear, bottom, belly, half }  the body box that hits things: where it begins and ends (z), its lowest
--           point and that of the chassis (y), half its width. Only climbers with a long nose use it (`clear` in their sheet)
---------------------------------------------------------------------
function Physics.new(spec, wheels, shell)
	local self = setmetatable({}, Physics)
	self.shell = shell
	self.wheels = {}
	for i, w in ipairs(wheels) do
		self.wheels[i] = {
			x = w.x, y = w.y, z = w.z, y0 = w.y, radius = w.radius, width = w.width, front = w.front,
			s = 0, sv = 0, wv = 0, omega = 0, zx = 0, zy = 0, angle = 0, spin = 0,
			N = 0, Fx = 0, Fy = 0, sigma = 0, slipRatio = 0, slipAngle = 0, slipSpeed = 0,
			contact = false, surface = Physics.Surfaces.asphalt, surfaceName = "asphalt",
			contactPos = ZERO, contactNormal = WORLD_UP, brakeCut = 1, escBrake = 0,
			aHit = false, aP = ZERO, aN = WORLD_UP, aReach = 0, aVel = ZERO,
			bHit = false, bP = ZERO, bN = WORLD_UP, bReach = 0, bVel = ZERO,
		}
	end
	self.pos, self.right, self.up, self.back = ZERO, vec(1, 0, 0), vec(0, 1, 0), vec(0, 0, 1)
	self.vel, self.ang = ZERO, ZERO
	self.gear, self.shiftLeft, self.shiftTo, self.sinceShift = 1, 0, 1, 1
	self.engine = 0            -- engine speed, rad/s
	self.twist = 0             -- how far the clutch and shafts are wound up, rad
	self.steer = 0             -- current road wheel angle (before left/right difference)
	self.lean, self.bikeTurn = 0, 0   -- motorcycles: how far the rider leans (+ = right) and the turn rate that gives
	self.level = WORLD_UP             -- and what they balance against: straight up, on a wall the wall itself
	self.upright, self.beside = 1, 0
	self.reverseHold, self.stopping = 0, false
	self.nitro, self.drift, self.airTime, self.fresh = 0, 0, 0, true
	self.nitroPower, self.nitroAccel, self.nitroPush, self.sag = 1, 1, 0, 0
	self.spare = 0
	self.range, self.pull = 1, 1                      -- climbing: how much shorter the gears are (low range), how much of its pull the engine gives
	self.reach, self.extra, self.long = 0, 1, 1       -- nitro: how open the speed limit is (0..1), how much higher that makes it, how much longer the gears are
	-- the driver in a slide (only vehicles with a `slide` part in their sheet)
	self.pilot = { mix = 0, feet = 0, want = 0, aim = 0, aimRate = 0, side = 0, loss = 0, loose = 0, speedAsked = 0, angle = 0, rim = 0, over = 0, yank = 0, held = false, donut = false, pulled = false, more = 0, spin = 1, dig = 0, foot = 0, brake = 0, melt = 0, late = 0, keep = 0 }
	-- steep ground (only vehicles with a `climb` part in their sheet)
	self.climb = { n = WORLD_UP, turn = ZERO, steep = 0, dig = 0, still = 0, wall = 0, bite = 0, rough = 0, hold = 0, extra = 0, away = 0, down = 0, normal = WORLD_UP, face = false, alert = 0, near = false, grope = 0, low = 0 }
	-- tricks (only vehicles with a `trick` part in their sheet)
	self.trick = { mode = nil, mix = 0, angle = 0, rate = 0, n = WORLD_UP, wild = false, time = 0, flying = false, left = 0, turns = 1, wait = 0, land = 0, landN = WORLD_UP, look = 0, axis = vec(1, 0, 0), flips = 0 }
	-- the horse's jump (only vehicles with a `jump` part in their sheet)
	self.leap = { held = false, wish = 0, rest = 0, soft = 0, count = 0 }
	self.throttle, self.brake, self.hand, self.burn = 0, 0, 0, false
	self.abs, self.tcs, self.esc = false, false, false
	self.cut = 1               -- engine cut from traction / stability control
	self:tune(spec)
	self:reset()
	return self
end

-- (re)compute everything that depends on the design sheet; called again when upgrades change it
function Physics:tune(spec)
	self.spec = spec
	local W = self.wheels
	local g = spec.gravity
	local nf, nr, zf, zr, xf, xr, rf, rr, yf = 0, 0, 0, 0, 0, 0, 0, 0, 0
	for _, w in ipairs(W) do
		-- a lift kit sets the wheels lower under the body; a wheel that is moving keeps its place in the world
		local y, top = w.y0 - (spec.lift or 0), w.y + (w.bump or 0)
		w.y = y
		w.oldTop = w.bump and top
		if w.front then nf += 1 zf += w.z xf = max(xf, abs(w.x)) rf += w.radius yf += w.y
		else nr += 1 zr += w.z xr = max(xr, abs(w.x)) rr += w.radius end
	end
	zf /= nf zr /= nr rf /= nf rr /= nr yf /= nf
	self.zf, self.zr, self.wheelbase = zf, zr, zr - zf
	self.halfTrackF, self.halfTrackR = xf, xr
	self.driveRadius = (spec.drive == "FWD") and rf or rr
	local ground = yf - rf                         -- height of the ground under a car standing still
	local comZ = zf + (zr - zf) * (1 - spec.frontWeight)
	self.com = vec(0, ground + spec.comHeight, comZ)
	self.comHeight = spec.comHeight
	self.groundY = ground
	-- turning inertia per unit of mass (a box of the vehicle's size)
	local L, B, H = spec.length, spec.width, spec.height
	local k = spec.inertia or 1
	self.Ix = (L * L + H * H) / 12 * k * (spec.pitchInertia or 1)
	self.Iy = (L * L + B * B) / 12 * k
	self.Iz = (B * B + H * H) / 12 * k * (spec.rollInertia or 1)

	local loadF, loadR = g * spec.frontWeight, g * (1 - spec.frontWeight)
	local mateF, mateR = {}, {}
	for i, w in ipairs(W) do
		local axle = w.front and spec.front or spec.rear
		w.N0 = w.front and loadF / nf or loadR / nr
		local m = w.N0 / g
		local wn = 2 * pi * axle.freq
		w.ks = wn * wn * m
		local crit = 2 * wn * m
		w.cb, w.cr = axle.bumpDamp * crit, axle.reboundDamp * crit
		w.knee = spec.damperKnee or 3.5
		w.bump, w.droop = axle.bump, axle.droop
		w.travel = axle.bump + axle.droop
		w.s0 = axle.bump
		if w.oldTop then w.s = clamp(w.s + (w.y + w.bump - w.oldTop), 0, w.travel) end
		w.kb = w.ks * (spec.bumpStop or 6)
		w.mu = spec.unsprung * ((w.front and spec.frontWeight / nf or (1 - spec.frontWeight) / nr) * 4)
		w.sag = spec.tireSag or 0.07                 -- how much the tire flattens standing still
		w.kt = (w.N0 + w.mu * g) / w.sag
		w.ct = 2 * 0.16 * sqrt(w.kt * w.mu)
		w.J = spec.wheelInertia * w.radius * w.radius * (w.front and 1 or (nr == 1 and 1.8 or 1))
		w.maxN = w.N0 * 7
		local tire = spec.tire
		w.muPeak = tire.mu * (w.front and (tire.front or 1) or (tire.rear or 1))
		w.alphaPeak = math.rad(w.front and tire.alphaF or tire.alphaR)
		w.kappaPeak = tire.kappa
		w.Lx, w.Ly = tire.relaxX or 0.8, tire.relaxY or 1.5
		w.arb = 0
		w.steered = w.front
		if w.front then table.insert(mateF, i) else table.insert(mateR, i) end
	end
	-- anti-roll bars join the two wheels of an axle
	self.pairs = {}
	if #mateF == 2 then
		local a, b = W[mateF[1]], W[mateF[2]]
		table.insert(self.pairs, { a = a, b = b, k = a.ks * spec.front.antiRoll, front = true })
	end
	if #mateR == 2 then
		local a, b = W[mateR[1]], W[mateR[2]]
		table.insert(self.pairs, { a = a, b = b, k = a.ks * spec.rear.antiRoll, front = false })
	end

	-- driven wheels and how the torque is shared
	self.driven, self.fronts, self.rears = {}, {}, {}
	for _, w in ipairs(W) do table.insert(w.front and self.fronts or self.rears, w) end
	local share = spec.frontTorque or 0
	if spec.drive == "RWD" then share = 0 elseif spec.drive == "FWD" then share = 1 end
	self.frontShare = share
	for _, w in ipairs(W) do
		w.share = w.front and share / nf or (1 - share) / nr
		if w.share > 0 then table.insert(self.driven, w) end
	end

	-- engine: the top speed and launch numbers of the vehicle set the gears, the torque and the air drag
	-- (the air would stop it at topMargin x top speed; an electronic limiter holds the exact number)
	local vmax = spec.maxSpeed * (spec.topMargin or 1.1)
	self.vmax = vmax
	self.limitSpeed = spec.maxSpeed * 1.028
	local e = spec.engine
	self.redline, self.idle = e.redline / RPM, e.idle / RPM
	self.launchRpm = e.launch / RPM
	local R = self.driveRadius
	local eff = 0.92
	self.eff = eff
	local tq = curve(e.torque, 0.94)
	if spec.gearbox == "CVT" then
		local first = vmax * spec.firstGear
		self.cvtLow = self.redline * R / first
		self.cvtHigh = self.redline * 0.97 * R / vmax
		self.cvt = self.cvtLow
		self.gearRatio = { self.cvtLow }
		self.topThrustRatio = self.cvtHigh
	else
		local n = spec.gears
		local v1, vn = vmax * spec.firstGear, vmax * 1.06
		self.gearRatio = {}
		for i = 1, n do
			local f = ((i - 1) / (n - 1)) ^ (spec.gearSpread or 0.92)
			self.gearRatio[i] = self.redline * R / (v1 * (vn / v1) ^ f)
		end
		self.topThrustRatio = self.gearRatio[n]
	end
	local reverseSpeed = spec.reverseSpeed or 24
	self.reverseRatio = self.redline * 0.8 * R / reverseSpeed
	self.reverseSpeed = reverseSpeed
	-- `power` = push the engine could give in first gear; `launch` = the most the electronics let through
	local a1 = spec.accel * spec.power
	self.launchCap = spec.accel * spec.launch
	self.peakTorque = a1 * R / (self.gearRatio[1] * eff)
	self.flywheel = 0.16 * R * R / (self.gearRatio[1] ^ 2)
	self.engineJ = self.flywheel * self.range * self.range
	self.engineDrag = self.peakTorque * (spec.engineBrake or 0.22)
	self.clutchMax = self.peakTorque * 2.2
	local topThrust = self.peakTorque * tq * self.topThrustRatio * eff / R
	local roll = 0.012 * g
	self.drag = max(0.00005, (topThrust - roll) / (vmax * vmax))
	self.downforce = (spec.downforce or 0) * g / (118 * 118) -- (`downforce` = how much at 118 km/h, in g)

	-- brakes: strong enough to lock every wheel on asphalt, ABS does the rest
	local b = spec.brakes
	for _, w in ipairs(W) do
		local bias = w.front and b.front or (1 - b.front)
		local per = bias / (w.front and nf or nr)
		w.brakeMax = b.power * g * per * w.radius
		w.handMax = (not w.front) and (spec.tire.mu * w.N0 * (b.hand or 1.5) * w.radius) or 0
	end
	-- cornering limit on asphalt, used by the steering help
	self.gripAccel = spec.tire.mu * g * 0.95
	self.maxSteer = math.rad(spec.steering.lock)
	-- the slowest speed where full lock is more than the tires can take
	local rmin = self.wheelbase / tan(self.maxSteer)
	self.gripSpeed = sqrt(self.gripAccel * rmin)
	self.ready = true
end

-- put the wheels at rest height, turning at the speed the car is moving
function Physics:reset()
	local v = -dot(self.vel, self.back)
	for _, w in ipairs(self.wheels) do
		w.s, w.wv = w.s0, dot(self.vel, self.up)
		w.omega = v / w.radius
		w.zx, w.zy, w.N = 0, 0, w.N0
		w.aHit, w.bHit = false, false
		w.brakeCut, w.escBrake = 1, 0
	end
	self.engine = max(self.idle, abs(v) / self.driveRadius * self.gearRatio[1])
	self.engine = min(self.engine, self.redline)
	self.gear, self.shiftLeft, self.sinceShift, self.twist = 1, 0, 1, 0
	self.steer, self.lean, self.drift, self.airTime, self.cut = 0, 0, 0, 0, 1
	self.level, self.upright = WORLD_UP, 1
	self.nitro, self.reach, self.extra, self.long, self.sag = 0, 0, 1, 1, 0
	self.range, self.pull = 1, 1
	local p = self.pilot
	p.mix, p.feet, p.want, p.aim, p.aimRate, p.side, p.loss, p.angle, p.rim, p.over, p.yank, p.held, p.more, p.dig, p.foot, p.brake, p.melt, p.late, p.keep = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, false, 0, 0, 0, 0, 0, 0, 0
	local k = self.climb
	k.n, k.turn, k.steep, k.dig, k.still, k.wall, k.bite, k.rough, k.hold, k.extra, k.away, k.down, k.face = self.up, ZERO, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, false
	k.low = 0
	k.alert, k.near, k.grope = 25, false, 0
	local t = self.trick
	t.mode, t.mix, t.angle, t.rate, t.n, t.time, t.flying = nil, 0, 0, 0, WORLD_UP, 0, true
	self.leap.wish, self.leap.soft = 0, 0
	self.fresh = true
end

---------------------------------------------------------------------
-- Each frame, part 1: where is the car, and where will each wheel be at the end of the frame?
---------------------------------------------------------------------
function Physics:begin(dt, pos, right, up, back, vel, ang)
	-- pos is the chassis center; vel is the velocity at the chassis center
	self.right, self.up, self.back = right, up, back
	self.frameTime = dt
	local com = self.com
	local off = right * com.x + up * com.y + back * com.z
	self.pos = pos + off
	self.vel = vel + cross(ang, off)
	self.ang = ang
	-- predicted pose at the end of the frame
	local rot = ang * dt
	self.pr = normalize(right + cross(rot, right))
	self.pu = normalize(up + cross(rot, up))
	self.pb = normalize(back + cross(rot, back))
	self.pp = self.pos + self.vel * dt
end

-- top of the suspension travel for wheel i at the end of the frame, the direction down, and the wheel's axle
function Physics:castPose(i)
	local w = self.wheels[i]
	local com = self.com
	local top = self.pp + self.pr * (w.x - com.x) + self.pu * (w.y + w.bump - com.y) + self.pb * (w.z - com.z)
	return top, self.pu, self.pr, self.pb
end

-- the answer: `distance` = how far the wheel's center travels down from the top before the tire touches
-- (nil = nothing there); contact point, surface normal, surface name and the ground's own velocity
function Physics:setGround(i, distance, point, normal, surfaceName, groundVel, wild)
	local w = self.wheels[i]
	w.wild = distance ~= nil and wild == true          -- natural ground (terrain), not something built
	-- last frame's sample is the ground at the start of this frame
	w.aHit, w.aP, w.aN, w.aReach, w.aVel = w.bHit, w.bP, w.bN, w.bReach, w.bVel
	if not distance then
		w.bHit = false
	else
		local top, up = self:castPose(i)
		-- a wheel riding up an edge: use a gentler plane so the climb is not exaggerated
		local c = dot(normal, up)
		local least = self.spec.bike and 0.6 or 0.82 + 0.1 * self.climb.bite
		if c < least then
			local side = normal - up * c
			local m = magnitude(side)
			if m > 1e-4 then normal = normalize(up * least + side * (sqrt(1 - least * least) / m)) else normal = up end
		end
		local center = top - up * distance
		w.bHit, w.bP, w.bN = true, point, normal
		w.bReach = dot(center - point, normal)
		w.bVel = groundVel or ZERO
		local surf = Physics.Surfaces[surfaceName]
		w.surface, w.surfaceName = surf or Physics.Surfaces.asphalt, surf and surfaceName or "asphalt"
	end
	if self.fresh then w.aHit, w.aP, w.aN, w.aReach, w.aVel = w.bHit, w.bP, w.bN, w.bReach, w.bVel end
end

---------------------------------------------------------------------
-- Engine helpers
---------------------------------------------------------------------
function Physics:ratio()
	local r
	if self.gear == -1 then return -self.reverseRatio end
	if self.gear == 0 then return 0 end
	if self.spec.gearbox == "CVT" then r = self.cvt else r = self.gearRatio[self.gear] end
	return r / (self.long * self.range)
end

function Physics:rpm() return self.engine * RPM end

-- engine speed for the gauges and the sound, 0..1 of the redline. (`engine` is caught at the end of a small step, just
-- after the clutch has pulled it down. With the torque of the nitro that is a lot: without `sag` it would sound slower.)
function Physics:revs()
	local r = self.engine / self.redline
	return self.nitro > 0 and max(r, min(r + self.sag / self.redline, 0.97)) or r
end

local function engineTorque(self, throttle)
	local x = self.engine / self.redline
	local t = curve(self.spec.engine.torque, x)
	-- fuel cut at the redline
	if x > 1 then t = t * clamp(1 - (x - 1) * 40, 0, 1) end
	local boost = 1 + self.nitro * (self.nitroAccel - 1)
	local torque = self.peakTorque * self.pull * self.range
	local full = t * boost * torque * (self.limp and 0.5 or 1)
	if not self.burn then
		-- low gears push harder than the tires can take: hold the torque back
		full = min(full, self.launchCap * self.pull * boost * self.driveRadius / (max(abs(self:ratio()), 0.1) * self.eff))
	end
	if self.burn then full *= self.spec.burnPower end
	local drive = throttle * full
	local dragT = (1 - throttle) * self.engineDrag * self.pull * self.range * (0.35 + 0.65 * x)
	-- idle control keeps it from stalling
	if self.engine < self.idle then
		drive = max(drive, torque * clamp((self.idle - self.engine) / (self.idle * 0.15), 0, 1) * 0.5)
		dragT = 0
	end
	return drive - dragT
end

---------------------------------------------------------------------
-- Gear choice (once per frame)
---------------------------------------------------------------------
local function chooseGear(self, dt, forward, input)
	local spec = self.spec
	self.sinceShift += dt
	if self.shiftLeft > 0 then
		self.shiftLeft -= dt
		if self.shiftLeft <= 0 then
			self.gear, self.shiftLeft, self.sinceShift = self.shiftTo, 0, 0
			self.shifted = (self.shifted or 0) + 1
		end
		return
	end
	if self.gear < 1 then return end
	local R = self.driveRadius
	local p = self.pilot
	if p.feet > 0.4 and p.rim > 0 and not input.manual then
		-- sliding on the power: the engine sits high in its revs at the wheel speed the slide needs
		local rim = p.rim / R / (self.long * self.range)
		if spec.gearbox == "CVT" then
			self.cvt += (clamp(self.redline * 0.9 / rim, self.cvtHigh * 0.7, self.cvtLow) - self.cvt) * min(1, dt * 9)
			return
		end
		local g, last = self.gear, #self.gearRatio
		if p.yank > 0 then
			-- clutch in: straight into the gear the slide will need
			local speed = max(forward, 0) * 1.7 / R
			g = 1
			while g < last and speed * self.gearRatio[g] > self.redline * 0.92 do g += 1 end
			if g ~= self.gear then self.gear, self.sinceShift, self.shifted = g, 0, (self.shifted or 0) + 1 end
			return
		end
		if self.sinceShift < 0.35 then return end
		local time = spec.slide.shift or spec.shiftTime
		if p.donut then
			local to = 1
			while to < last and (self.spec.slide.donut * 2 + 10) / R * self.gearRatio[to] > self.redline * 0.95 do to += 1 end
			if to ~= g then self.shiftTo, self.shiftLeft, self.shiftUp = to, time, to > g end
			return
		end
		if g < last and rim * self.gearRatio[g] > self.redline * 0.96 then self.shiftTo, self.shiftLeft, self.shiftUp = g + 1, time, true
		elseif g > 1 and rim * self.gearRatio[g - 1] < self.redline * 0.8 then self.shiftTo, self.shiftLeft, self.shiftUp = g - 1, time, false end
		return
	end
	if spec.gearbox == "CVT" then
		-- belt drive: hold the engine where the driver's foot asks and let the ratio follow the speed
		local want = self.redline * (0.42 + 0.53 * self.throttle)
		if self.nitro > 0 then want = self.redline * 0.96 end
		local v = max(abs(forward), 2) / (self.long * self.range)
		-- (in a slide the belt may follow the spinning wheel, so there is power left to keep it spinning)
		if p.mix > 0 and spec.slide.rev then v = clamp(self.driven[1].omega * R, v, v * (1 + spec.slide.rev * p.mix)) end
		local r = clamp(want * R / v, self.cvtHigh, self.cvtLow)
		self.cvt += (r - self.cvt) * min(1, dt * 9)
		return
	end
	local n = #self.gearRatio
	local function shift(to, time)
		self.shiftTo, self.shiftLeft = to, time
		self.shiftUp = to > self.gear
	end
	if input.manual then
		if input.shiftUp and self.gear < n then shift(self.gear + 1, spec.shiftTime)
		elseif input.shiftDown and self.gear > 1 then
			-- refuse a downshift that would blow the engine
			if abs(forward) / R * self.gearRatio[self.gear - 1] < self.redline * 1.03 then shift(self.gear - 1, spec.shiftTime * 0.8) end
		end
		return
	end
	if self.airTime > 0.05 then return end
	if self.burn then
		-- sliding on the power: pick the gear that lets the rear wheels spin well past the road speed
		local rim = (abs(forward) * 1.55 + 22) / R / self.redline
		local to = 1
		while to < n and rim * self.gearRatio[to] > 1 do to += 1 end
		if to ~= self.gear and self.sinceShift > 0.25 then shift(to, spec.shiftTime) end
		return
	end
	local road = max(forward, 0) / R / (self.long * self.range) -- wheel speed from the road, so wheelspin does not cause shifts
	local here = road * self.gearRatio[self.gear] / self.redline
	local up = 0.55 + 0.42 * self.throttle
	-- a race (see `goal`) can be faster through the gears than a gearbox shifts: then the next one is in at once, or the engine would hold
	-- it back (what one hears and sees are the gears of the race, Lead.race)
	if input.goal and self.gear < n and here > 1 then
		while self.gear < n and road * self.gearRatio[self.gear] / self.redline > up do self.gear += 1 end
		self.sinceShift, self.shifted = 0, (self.shifted or 0) + 1
		return
	end
	if self.gear < n and here > up and self.sinceShift > 0.18 and self.throttle > 0.05 then
		shift(self.gear + 1, spec.shiftTime)
		return
	end
	if self.gear > 1 and self.sinceShift > 0.25 then
		-- best lower gear for how hard the driver is asking
		local floorX = 0.34 + 0.24 * self.throttle + 0.14 * self.brake + 0.12 * self.nitro
		local ceilX = 0.62 + 0.28 * max(self.throttle, self.brake)
		if here < floorX then
			local to = self.gear
			while to > 1 and road * self.gearRatio[to - 1] / self.redline < ceilX do
				to -= 1
				if road * self.gearRatio[to] / self.redline > floorX then break end
			end
			if to < self.gear then shift(to, spec.shiftTime * 0.9) end
		end
	end
end

---------------------------------------------------------------------
-- NITRO. While the bottle is open: more torque (input.nitroAccel), more top speed (input.nitroPower), and a push of its
-- own (input.nitroPush) that needs no grip, so it is also felt with the wheels spinning, on sand and in the air.
-- How much of each: by kind of vehicle and level, see NITRO in Specs.
-- Past the end of the last gear the gears get longer with the speed, so the engine stays high in its revs.
-- When the bottle closes, the torque is gone at once, but the speed limit comes down little by little: the car glides
-- back to its normal top speed. (All at once, it would hang on an engine turning too fast, as if it was braking.)
---------------------------------------------------------------------
local GLIDE = 3.2 -- seconds from the highest speed limit back to the normal one
local PUSH = 7    -- studs/s2, for a nitro that doesn't say how hard it pushes
local function planNitro(self, dt, input, gas, forward)
	if input.nitroPower then self.nitroPower, self.nitroAccel, self.nitroPush = input.nitroPower, input.nitroAccel or 1, input.nitroPush or PUSH
	elseif self.reach <= 0 then self.nitroPower, self.nitroAccel, self.nitroPush = 1, 1, 0 end
	local power = self.nitroPower
	self.nitro = approach(self.nitro, (input.nitro and gas > 0.05 and self.gear > 0) and 1 or 0, dt * 5)
	local reach = self.reach
	if reach > self.nitro then
		-- already slower than these gears are for (braked, a hill): no reason to wait
		local need = power > 1 and clamp((forward / self.limitSpeed - 1) / (power - 1), 0, 1) or 0
		reach -= dt * (reach > need + 0.2 and 5 or 1 / GLIDE)
	end
	self.reach = max(reach, self.nitro)
	-- (a race may take it over its own top speed, see `goal`: the gears have to reach there too, and a while longer)
	self.spare = max(self.spare - dt / GLIDE, input.goal and input.goal * 1.06 / self.limitSpeed - 1 or 0, 0)
	self.extra = max(1 + self.reach * (power - 1), 1 + self.spare)
	local top = self.spec.gearbox == "CVT" and self.cvtHigh or self.gearRatio[#self.gearRatio]
	local v = max(forward, self.pilot.mix > 0.3 and self.driven[1].omega * self.driven[1].radius or 0)
	self.long = clamp(v / self.driveRadius * top / (self.redline * 0.98), 1, self.extra)
end

---------------------------------------------------------------------
-- TRICKS, for a motorcycle with a `trick` part in its sheet. One button (input.trick):
--   on the ground    "caballito": the rider pulls the front wheel up and balances on the back one while the button is held.
--                    Steering still leans it, less than usual. The brake or letting go sets the front down gently.
--   off a ramp       "mortal": holding it while leaving the ground, the rider pushes off a bit harder and turns over
--                    backwards. How fast depends on how long the jump is, so that it lands on its wheels. A jump that is
--                    too short for that stays a normal jump. In a long jump the button can also be pressed in the air, and
--                    if there is time for two (or three) it does them while the button is held.
-- What is around comes from outside (Drive): self.landing(from, velocity, gravity) says how long that flight lasts and which
-- way the ground there faces, self.clear(from, to) whether there is nothing between two points.
---------------------------------------------------------------------
local function flightTime(self, vel)
	local t, n = self.landing(self.pos, vel, self.spec.gravity)
	return t, n or WORLD_UP
end
-- how far it still has to turn (nose over tail) until it lies along the ground where it lands
local function turnLeft(self, axis, ground)
	local ahead = cross(WORLD_UP, axis)
	local now = atan2(-dot(self.back, WORLD_UP), -dot(self.back, ahead))
	return clamp(atan2(-dot(ground, ahead), max(ground.y, 0.2)), -0.6, 0.6) + 0.05 - now
end
-- how fast it has to turn (radians/s) to be done with `rest` in `time` seconds
local function turnSpeed(tr, rest, time)
	time -= 0.07
	local root = time * time - 2 * rest / tr.snap
	local need = (root > 0 and time > 0) and tr.snap * (time - sqrt(root)) or huge
	return min(max(need, tr.lazy), 8.9)
end
-- upside down the rider's head is far below the wheels: is there room for it on the way?
local HEAD_DOWN = { math.rad(125), math.rad(155), math.rad(185), math.rad(215) }
local function headroom(self, axis, vel, time, turn, turns, wait)
	if not self.clear then return true end
	local tr = self.spec.trick
	local ahead = cross(WORLD_UP, axis)
	local now = atan2(-dot(self.back, WORLD_UP), -dot(self.back, ahead))
	local speed = turnSpeed(tr, turn, time)
	local drag = self.drag * magnitude(vel) / 2                      -- the wind holds it back
	for _, a in ipairs(HEAD_DOWN) do
		local t = wait + speed / (3 * tr.snap) + (a - now) / speed
		local head = (WORLD_UP * cos(a) - ahead * sin(a)) * tr.head - (ahead * cos(a) + WORLD_UP * sin(a)) * tr.headBack
		for lap = 0, turns - 1 do
			for late = -0.11, 0.03, 0.07 do                 -- (it never goes exactly as planned)
				local when = t + lap * 2 * pi / speed + late
				local at = self.pos + vel * (when - drag * when * when) - WORLD_UP * (self.spec.gravity * when * when / 2)
				if not self.clear(at, at + head) then return false end
			end
		end
	end
	return true
end
local function planTrick(self, dt, asked, gas, brk, hand, forward, grounded, steep)
	local tr, s = self.spec.trick, self.trick
	local rear, front = self.rears[1], self.fronts[1]
	asked = asked and brk < 0.05 and hand < 0.3
	if rear.contact then s.n = normalize(s.n + (rear.normal - s.n) * min(1, dt * 12)) end
	if rear.bHit then s.wild = rear.wild end

	if s.mode == "mortal" then
		s.look -= dt
		if grounded > 0 then
			-- touched down: close enough to level counts
			s.mode = nil
			if s.left < 0.8 then s.flips += s.turns end
		elseif s.left < 0.02 then
			s.mode = nil
			s.flips += s.turns
		elseif s.turns > 1 and not asked and s.left > 2 * pi + 0.6 then
			s.turns -= 1                                      -- let go in time: one less
			s.left -= 2 * pi
		elseif s.look <= 0 then
			s.look = 0.1
			local n
			s.land, n = flightTime(self, self.vel)
			local endAt = turnLeft(self, s.axis, n) - turnLeft(self, s.axis, s.landN)
			s.left, s.landN = s.left + endAt, n
		end
	end

	-- leaving the ground, or already flying: is there time to turn over?
	if grounded == 0 and asked and s.mode ~= "mortal" and self.landing and (not s.flying or s.look <= 0) then
		local side = self.right - WORLD_UP * self.right.y
		local axis = magnitude(side) > 0.5 and normalize(side) or nil
		-- the wheels just left a ramp, or a bump that throws it up as much
		local ramp = axis and not s.wild and -dot(s.n, cross(WORLD_UP, axis)) > 0.08
		local jump = self.airTime < 0.1 and steep < 0.3 and self.vel.y >= (ramp and tr.fromRamp or tr.from)      -- (not while climbing a wall)
		if jump or self.airTime > 0.1 then
			for extra = 0, jump and tr.pop or 0, tr.pop / 5 do
				if not axis then break end
				local v = self.vel + WORLD_UP * extra
				local time, n = flightTime(self, v)
				local turn = turnLeft(self, axis, n) + 2 * pi
				local room = (time - 0.1 - tr.spin / tr.snap) * tr.spin       -- how far it can turn until then
				local turns = min(1 + math.floor((room - turn) / (2 * pi)), 3)
				local wait = jump and 0.06 or 0                              -- the tail has to clear the ramp first
				if room > turn and headroom(self, axis, v, time, turn + (turns - 1) * 2 * pi, turns, wait) then
					s.turns, s.wait = turns, wait
					s.mode, s.mix, s.axis, s.land, s.landN, s.left, s.look = "mortal", 0, axis, time, n, turn + (turns - 1) * 2 * pi, 0.1
					self.vel = v
					break
				end
			end
		end
		if s.mode ~= "mortal" then s.look = 0.1 end
	elseif s.mode ~= "mortal" then
		s.look = max(0, s.look - dt)
	end
	s.flying = grounded == 0
	if s.mode == "mortal" then return s end

	-- on the back wheel
	local going = gas > 0.2 or forward > 12
	if s.mode == nil and asked and going and grounded > 0 and rear.contact and steep < 0.2 and self.gear > 0 and forward > 1 then
		s.mode, s.time = "caballito", 0
		s.angle, s.rate = math.asin(clamp(-dot(self.back, s.n), -1, 1)), dot(self.ang, self.right)
	end
	if s.mode == "caballito" then
		s.time += dt
		local hold = asked and going and steep < 0.3
		local goal = 0
		if hold then
			goal = tr.angle + (tr.angleFast - tr.angle) * clamp(forward / tr.fast, 0, 1)
			local rise = math.deg(math.asin(clamp(-dot(self.back, WORLD_UP), -1, 1)) - math.asin(clamp(-dot(self.back, s.n), -1, 1)))
			goal = math.rad(clamp(tr.most - rise, 8, goal))
		end
		local k = hold and tr.raise or tr.lower
		local steps = max(1, ceil(dt * 120))
		for _ = 1, steps do
			s.rate += (k * k * (goal - s.angle) - 2 * k * s.rate) * dt / steps
			s.angle += s.rate * dt / steps
		end
		s.mix = min(1, s.mix + dt * 10)
		if self.airTime > 0.3 or (not hold and s.angle < 0.06 and front.contact) then s.mode = nil end
	else
		s.mix = max(0, s.mix - dt * 8)
	end
	return s.mix > 0 and s or nil
end

-- turning over in the air: nothing else turns it. Fast enough to be done when it lands, calm again at the end
local function flipOver(self, s, h, right, up, back, ang)
	local tr = self.spec.trick
	local rest = max(s.left, 0)
	local want = min(turnSpeed(tr, rest, s.land), sqrt(2 * tr.snap * rest) * 0.92)
	local now = dot(ang, s.axis)
	if s.wait > 0 then
		s.wait -= h
		want = clamp(now, 0, 1.5)
	end
	s.left -= now * h
	s.land -= h
	local acc = s.axis * clamp((want - now) * 30, -1.6 * tr.snap, 1.6 * tr.snap) + cross(right, s.axis) * 150 - (ang - s.axis * now) * 24
	return right * (dot(acc, right) * self.Ix) + up * (dot(acc, up) * self.Iy) + back * (dot(acc, back) * self.Iz)
end

---------------------------------------------------------------------
-- THE JUMP, for a horse (a `jump` part in its sheet). One press of the button (input.trick) and it pushes off: as soon as it is
-- on the ground and moving, not up a wall and not right after landing. A ramp adds its own. It lands on legs, not on springs:
-- coming down they take the fall and don't throw it up again.
---------------------------------------------------------------------
local function planJump(self, dt, asked, forward, grounded, steep)
	local j, s = self.spec.jump, self.leap
	if asked and not s.held then s.wish = j.early end
	s.held = asked
	if grounded == 0 then
		s.rest = j.rest
		if self.airTime > 0.2 then s.soft = j.soft end
	else
		s.rest = max(0, s.rest - dt)
		if s.soft > 0 then
			s.soft -= dt
			local n = ZERO
			for _, w in ipairs(self.wheels) do if w.contact then n += w.normal end end
			if magnitude(n) > 0.1 then
				n = normalize(n)
				local away = dot(self.vel, n)
				self.vel -= n * (away * min(1, dt * (away > 0 and j.calm or j.give)))
			end
		end
	end
	if s.wish <= 0 then return end
	s.wish -= dt
	if grounded > 0 and s.rest <= 0 and forward > j.from and steep < 0.2 then
		s.wish, s.rest, s.soft = 0, j.rest, 0
		s.count += 1
		self.vel += WORLD_UP * max(0, min(j.up, j.most - self.vel.y))
	end
end

---------------------------------------------------------------------
-- SLIDING, for vehicles with a `slide` part in their sheet. The stick asks for a slide angle, and the driver holds it
-- the way a real one does, at every small step of the simulation:
--   hands: the front tires are pointed so they pull sideways exactly as hard as it takes to keep the tail at that
--          angle. What you see is counter-steering.
--   feet:  the gas keeps the rear tires spinning just enough. More spin pushes more and lets the tail out, less spin
--          holds the tail and tightens the line.
-- Only the tires turn the car. A small extra push exists for one case: far past the wanted angle, on its way to a spin.
-- Angles are measured at the rear axle, + = the tail is out to the left (sliding through a right turn).
---------------------------------------------------------------------
local function planSlide(self, dt, steerIn, gas, hand, forward, speed, grounded)
	local sl, p = self.spec.slide, self.pilot
	local stick = abs(steerIn)
	-- road or loose ground under the rear tires
	local soft, n = 0, 0
	for _, w in ipairs(self.wheels) do if not w.front and w.contact then soft += w.surface.loose n += 1 end end
	if n > 0 then p.loose = approach(p.loose, soft / n, dt * 5) end
	local loose = p.loose
	local function on(road, ground) return road + (ground - road) * loose end

	local want, asked = 0, false
	local part, done = 1, math.rad(5)              -- how much of the steering the driver takes; below this angle a slide is over
	p.pulled = false
	if hand > 0.3 then
		asked = true
		if gas > 0.3 then want = on(sl.angle, sl.angleLoose) else want = sl.angleTurn p.pulled = true end
		want = math.rad(want) * steerIn
	elseif gas > 0.3 and stick > 0.3 and loose > 0 then
		-- on the gas alone the tail steps out on loose ground; on the road the tires simply grip
		local a = sl.power * loose * smooth(0.3, 0.8, stick) * self.throttle
		asked = a > 3
		want = math.rad(a) * sign(steerIn)
		-- a tail that is only a little out turns a car less than tires that simply grip, so the driver takes over bit by bit
		part, done = smooth(sl.powerFrom, sl.powerFull, a), max(done, abs(want) + math.rad(1.5))
	end
	p.want = want
	-- let go of DERRAPE with the stick still in the turn (see slideHands)
	p.keep = hand > 0.3 and 0 or smooth(0.1, 0.5, steerIn * sign(p.aim))

	local able = grounded >= min(2, #self.wheels - 1) and self.gear > 0 and forward > 0 and self.climb.steep < 0.3
	local out = abs(p.angle)
	local slow = smooth(sl.from, sl.from + 8, speed)
	-- also catches a slide nobody asked for
	local lost = out > math.rad(on(sl.catch, sl.catch * 1.5)) and speed > 20
	local busy = p.mix > 0 and (out > math.rad(8) or abs(p.aim) > done)
	local goal = not able and 0 or (lost or busy) and slow or asked and slow * part or 0
	if p.mix <= 0 then p.aim, p.aimRate = p.angle, 0 end
	p.mix = approach(p.mix, goal, dt * (goal > p.mix and 9 or 4))

	-- DERRAPE with the gas on: a short pull of the handbrake (clutch in) breaks the rear tires loose, then the power holds them
	local pressed = hand > 0.3 and gas > 0.3
	p.feet = approach(p.feet, (goal > 0 and pressed) and slow or 0, dt * 10)
	if pressed and not p.held and able then p.yank = sl.yank end
	p.held = pressed
	-- all the gas and the tail still hasn't come out at all (nearly at top speed): one more pull
	p.late = (pressed and p.yank <= 0 and p.foot > 0.95 and abs(p.aim) > math.rad(10) and p.angle * sign(p.aim) < abs(p.aim) * 0.4) and p.late + dt or 0
	if p.late > 0.35 then p.yank, p.late = sl.yank * 1.5, 0 end
	if p.yank > 0 then
		p.yank -= dt
		if not pressed or not able or stick > 0.2 and p.angle * sign(steerIn) > abs(want) * 0.45 then p.yank = 0 end
	end

	-- the speed the driver is after
	if pressed then
		-- DERRAPE: the harder the turn, the slower. Started from walking pace with the stick all the way: a tight donut
		local most = self.spec.maxSpeed * (self.limp and 0.6 or 1) * self.extra
		local pace = most * on(sl.pace, sl.paceLoose)
		if speed < sl.donut * 0.9 then p.donut = stick > 0.6 elseif stick < 0.5 or speed > pace then p.donut = false end
		local target = p.donut and sl.donut or pace + (most - pace) * (1 - smooth(0.1, 1, stick)) ^ 1.5
		p.speedAsked = clamp((target - speed) * (p.donut and 1.2 or 0.55), -sl.ease, sl.push)
		if p.donut and gas > 0.05 then p.feet = 1 end
		-- in a donut the front brakes hold the car on the spot while the rear wheels spin
		p.brake = p.donut and sl.lineLock * clamp((speed - sl.donut * 0.6) / 8, 0, 1) or 0
		-- a gentle slide pushes a tail-heavy car on and on: the left foot keeps the speed down
		if sl.trail and not p.donut then p.brake = sl.trail * clamp((speed - target) / 8, 0, 1) end
	else
		p.brake = 0
		-- on the gas alone the wheels may spin until the tail is out as far as wanted (see traction control)
		p.donut = false
		p.spin = self.spec.tcsSlip + sl.spin * loose * clamp(-p.over / 0.12, 0, 1) - 0.5 * clamp(p.over / 0.15, 0, 1)
	end
	-- tires spinning on one spot melt or dig themselves in: they push less
	p.melt = approach(p.melt, p.donut and 1 or 0, dt * 3)
	return p
end

-- hands: returns nothing, sets the angle of the steered wheels
local function slideHands(self, p, h, gripTarget, right, up, back, vel, ang, force)
	local sl, W, com = self.spec.slide, self.wheels, self.com
	local a, b = com.z - self.zf, self.zr - com.z
	local swing = 0
	if self.spec.bike then
		-- a leaning bike is measured along the ground. Leaning over swings its tires out to the side
		local flat = normalize(cross(self.level, back))
		swing = -self.comHeight * dot(cross(ang, up), flat)
		up, right = self.level, flat
	end
	local vx, vy, r = -dot(vel, back), dot(vel, right), -dot(ang, up)
	local speed = sqrt(vx * vx + vy * vy)
	local D = atan2(r * b - vy, max(vx, 0.5))
	p.angle, p.vx, p.slip = D, vx, abs(r * b - vy)
	p.body = atan2(-vy, max(vx, 0.5))              -- the same for the middle of the car
	-- how fast the direction of travel turns: the sideways push along the path, against the speed
	local side = speed > 3 and (dot(force, right) * vx + dot(force, back) * vy) / speed or 0
	p.side += (side - p.side) * min(1, h * sl.calm)
	local course = p.side / max(speed, 6)
	-- the wanted angle builds up smoothly
	local q = p.pulled and sl.quickTurn or sl.quick
	local acc = clamp(q * q * (p.want - p.aim) - 2 * q * p.aimRate, -sl.swing, sl.swing)
	p.aimRate += acc * h
	local s = p.aim ~= 0 and sign(p.aim) or sign(D)
	if p.keep > 0 then
		-- the nose keeps turning the way the stick points and the path catches up with it, instead of the nose swinging back
		local turning = min(self.gripAccel / max(speed, 1), speed / (2.2 * self.wheelbase))
		local least = max(course * s - sl.keep * turning, sl.ebb) + (1 - p.keep) * 8
		if p.aimRate * s < -least then p.aimRate = -least * s end
	end
	p.aim += p.aimRate * h
	p.over = (D - p.aim) * s
	-- on the gas in loose ground the rear tires dig in and hold less sideways, until the tail is out as far as wanted
	p.dig = sl.dig * self.throttle * p.mix * clamp(-p.over / 0.12, 0, 1)
	-- turning rate that leads there, and the turning push that takes
	local wish = course + p.aimRate + sl.follow * (p.aim - D)
	local turn = clamp(sl.firm * (wish - r) + sl.lead * acc, -sl.most, sl.most)
	local rear, front, peak, n = 0, 0, 0, 0
	for _, w in ipairs(W) do
		if w.front then
			if w.N > 0 then front += w.grip or 0 end
			peak += w.peakNow or w.alphaPeak n += 1
		else rear += w.Fy end
	end
	-- what turns it besides the front tires. A leaning bike is also pushed beside its center of mass (see `beside`)
	local others = self.spec.bike and self.beside or -b * rear
	local need = (self.Iy * turn - others) / a
	local u = clamp(need / max(front, 1), -0.98, 0.98)
	-- the front tires alone can't bring the tail out: the feet help with more spin
	p.more = approach(p.more, sl.kickUp * smooth(0.75, 0.95, u * s) * clamp((-p.over - 0.02) / 0.12, 0, 1), h * 5)
	local slip = atan(tan(peak / n) * u / (1 + sqrt(1 - u * u)))
	local travel = atan2(vy + swing + r * a, max(vx, 0.5))
	local lock = math.rad(sl.lock)
	local upright = self.upright
	if self.spec.bike then lock = min(lock, atan(tan(self.maxSteer) / upright)) end
	local m = p.mix
	local target = clamp(gripTarget + (travel + slip - gripTarget) * m, -lock, lock)
	self.steer = approach(self.steer, target, h * (self.spec.steering.rate + (sl.hands - self.spec.steering.rate) * m))
	local L, t = self.wheelbase, tan(self.steer)
	for _, w in ipairs(W) do
		if w.steered then
			-- gripping: each wheel follows its own circle; sliding: each follows the way it really travels
			local own = atan2(vy + swing + r * a, max(vx - r * w.x, 0.5)) - travel
			local even = atan(L * t / (L - w.x * t))
			w.angle = even + (self.steer + clamp(own, -0.2, 0.2) - even) * m
			if upright < 1 then w.angle = atan(tan(w.angle) * upright) end
		end
	end
end

-- feet: how far the gas is open (0..1) so the rear tires spin as fast as the slide needs
local function slideFeet(self, p, h, back, right, vel, force, ratio)
	local sl = self.spec.slide
	local hold, Fx, Fy, J, rim, share = 0, 0, 0, 0, 0, 0
	for _, w in ipairs(self.driven) do
		if not w.front then
			hold += w.sigma > 1.2 and sqrt(w.Fx * w.Fx + w.Fy * w.Fy) or (w.grip or 0) * w.surface.slide
			Fx += w.Fx Fy += w.Fy
			rim += w.omega * w.radius share += 1
		end
		J += w.J
	end
	rim /= max(share, 1)
	local speed = magnitude(vel)
	if speed > 3 then
		-- what the front tires, the air and the ground take away along the path
		local dir = vel / speed
		local rear = dot(back * -Fx + right * Fy, dir)
		p.loss += (clamp(rear - dot(force, dir), -5, 30) - p.loss) * min(1, h * 4)
	end
	local vx = max(p.vx or 0, 0)
	-- friction points straight against the slide, so the wheel speed sets how much of it pushes the car
	local push = math.asin(clamp((p.speedAsked + p.loss) / max(hold, 1), -0.95, 0.95))
	local lean = clamp((p.body or 0) * (p.angle < 0 and -1 or 1) + push - sl.lift * p.over + p.more, 0, 1.3)
	local slip = max(p.slip or 0, 0.1 * vx + 1.5)
	local want = vx + slip * tan(lean) + (vx * sl.kick + 9) * clamp(-p.over / 0.35, 0, 1)
	if p.donut then
		-- on the spot: the wheels keep spinning from the first moment, or the tires bite and the car shoots off
		local spin = max(sl.donut * 2 + 10, vx + 14)
		want = min(want, spin)
		want += (spin - want) * clamp((abs(p.want) - p.angle * sign(p.want)) / 0.1, 0, 1)
	else
		want = min(want, vx * 2 + 26)
	end
	p.rim = want
	if ratio == 0 then return 0 end
	local R = self.driveRadius
	local Je = J + self.engineJ * ratio * ratio
	local te = (Fx * R + Je * 22 * (want - rim) / R) / (ratio * self.eff)
	local x = self.engine / self.redline
	local full = curve(self.spec.engine.torque, x) * self.peakTorque * (1 + self.nitro * (self.nitroAccel - 1)) * self.spec.burnPower * (self.limp and 0.5 or 1)
	local dragT = self.engineDrag * (0.35 + 0.65 * x)
	return clamp((te + dragT) / max(full + dragT, 1e-6), 0, 1)
end

---------------------------------------------------------------------
-- CLIMBING, for vehicles with a `climb` part in their sheet: they get up any natural ground.
--   lookAhead: a ledge taller than the tire is a wall to a wheel. The car looks for steep ground ahead and its nose
--              starts to rise in time, as if a ramp led up to it.
--   planClimb: on a steep slope the tires bite into the ground as if the car weighed as much on it as on flat ground, low
--              range pushes harder, the four wheels turn together and the car stays square to the slope. On uneven ground,
--              with tires light or in the air one after the other, the wheels turn together too.
---------------------------------------------------------------------
-- Once per frame, between `begin` and the wheels: how far does each corner have to rise to get over what is ahead?
-- `ray(from, direction, length)` answers the distance to the ground in that direction, the kind of ground, whether it is
-- natural ground and which way it faces (nil = nothing there, or something that is not ground is in the way).
local FAN = { math.rad(10), math.rad(-12), math.rad(32), math.rad(54), math.rad(-35) }      -- up or down from straight ahead
local STEP = { math.rad(22), math.rad(22), math.rad(22), math.rad(20), math.rad(23) }       -- to the next one above
function Physics:lookAhead(ray)
	local c, k, W = self.spec.climb, self.climb, self.wheels
	if self.trick.mode == "mortal" then                -- turning over in the air there is nothing to climb
		for _, w in ipairs(W) do w.lift, w.liftBy = 0, nil end
		return
	end
	local up, back = self.pu, self.pb
	local ahead = self.gear == -1 and back or -back
	local v = max(dot(self.vel, ahead), 0)
	local bike = self.spec.bike
	-- the ramp the tires follow: steep at walking pace, longer and flatter at speed, so there is time to lift the nose
	local slope = clamp(c.rise / max(v, 1), c.flat, tan(math.rad(c.ramp)))
	local cosA = 1 / sqrt(1 + slope * slope)
	local sinA = slope * cosA
	local floorToo = ahead.y < -0.25                   -- nose down: the flat ground below counts as well
	k.normal, k.face = up * cosA - ahead * sinA, false
	k.raise = c.heave and max(c.heave, v * slope + 1) or nil     -- a heavy car is lifted at that speed, not thrown
	-- a body that sticks out in front of the tires has to come up in time as well (`clear` = the gap it keeps)
	local leading = self.gear ~= -1
	local shell = c.clear and self.shell
	local nose, gain = 0, 1
	if shell then
		nose = leading and self.zf - shell.front or shell.rear - self.zr
		gain = self.wheelbase / (self.wheelbase + nose)         -- lifting the axle lifts the nose a little more
	end
	-- slow on natural ground: a long car looks up as well, a rock can hang over it
	local slow = shell ~= nil and shell ~= false and v < 15 and (k.alert > 0 or k.near)
	k.near = false
	-- (hub = center of the tire; `high` = where that is, from the chassis center, for the tires with a nose in front of them)
	local function column(hub, R, high)
		local reach = R * sinA + c.tall / slope
		local most = -R / cosA + reach * slope
		local under = high and shell.bottom - high - c.clear or 0
		if high then
			local top = c.tall - R
			reach = max(reach, nose + max(top - under, 0) * gain / slope)
			most = max(most, top)
		end
		-- (a bumper can meet a ledge that passes between two of the rays: then the edge is looked for all the same)
		local lift, name, best, step, body = shell and -1.2 or 0, nil, nil, 0, false
		-- how much higher the hub has to be to pass over the ground in that direction on such a ramp
		local function look(a)
			local ca, sa = cos(a), sin(a)
			local t, kind, wild, wall = ray(hub, ahead * ca + up * sa, reach / ca)
			if not t or not (wild or floorToo) then return -huge end
			local x, y = t * ca, min(t * sa, most)
			if wild and x < R + 0.7 and a > -0.3 then k.face = true end
			if wild then k.near = true end
			if bike and wall and wall.y < 0.7 then
				-- a car has a second wheel out there; a bike meets a wall at an angle with one, so the distance that
				-- counts is the one square to the wall
				local flat = sqrt((wall.x * wall.x + wall.z * wall.z) * (ahead.x * ahead.x + ahead.z * ahead.z))
				x *= clamp(-(wall.x * ahead.x + wall.z * ahead.z) / max(flat, 1e-3), 0.7, 1)
			end
			local over = y - (x < R * sinA and -sqrt(R * R - x * x) or -R / cosA + x * slope)
			if high then
				local b = (y - under) * gain - max(x - nose, 0) * slope
				if b > over then return b, kind, true end
			end
			return over, kind, false
		end
		local near = -huge
		for j, a in ipairs(FAN) do
			local l, kind, b = look(a)
			near = max(near, l)
			if l > lift then lift, name, best, step, body = l, kind, a, STEP[j], b end
			if j == 2 and near < -1.2 and not slow then break end      -- nothing steep in sight
		end
		if best then
			-- where exactly is the edge?
			for _ = 1, 3 do
				step /= 2
				local l, kind, b = look(best + step)
				if l > lift then lift, name, best, body = l, kind, best + step, b end
			end
		end
		return max(lift, 0), name, body
	end
	-- in front of each leading tire, and between the two
	local hubs, n, R, high = ZERO, 0, 0, 0
	local highest = 0
	for i, w in ipairs(W) do
		w.lift, w.liftBy = 0, nil
		if w.front == leading then
			local hub = self:castPose(i) - up * w.s
			local at = w.y + w.bump - w.s
			local body
			w.lift, w.liftOn, body = column(hub, w.radius, shell and at or nil)
			if body then w.liftBy = up end                 -- the body needs it, not the tire: straight up, not along the ramp
			hubs += hub
			n += 1
			R = w.radius
			high += at
			highest = max(highest, w.lift)
		end
	end
	if n > 1 then
		local mid, on, body = column(hubs / n, R, shell and high / n or nil)
		for _, w in ipairs(W) do
			if w.front == leading and mid > w.lift then w.lift, w.liftOn, w.liftBy = mid, on, body and up or nil end
		end
		highest = max(highest, mid)
	end
	if shell then
		-- stuck with the nose against a rock that none of these rays met: it feels its way up, slowly
		local rock = k.dig > 0 and self:blocked(ray, leading)
		local dt = self.frameTime
		k.grope = rock and clamp(k.grope + (4 - dot(self.vel + cross(self.ang, hubs / n - self.pp), up)) * dt, 0, 0.6) or max(k.grope - dt * 2, 0)
		if k.grope > 0 then
			for _, w in ipairs(W) do
				if w.front == leading and k.grope > w.lift then w.lift, w.liftOn, w.liftBy = k.grope, "dirt", up end
			end
			highest = max(highest, k.grope)
		end
		-- what the nose went over still has to pass under the belly, the wheels that follow and the tail
		k.alert = highest > 0.03 and shell.rear - shell.front or max(k.alert - v * self.frameTime, 0)
		if k.alert > 0 or k.steep > 0 then
			for i, w in ipairs(W) do
				if w.front ~= leading then w.lift, w.liftOn = column(self:castPose(i) - up * w.s, w.radius, nil) end
			end
			self:clearBelow(ray, leading)
		end
	end
end

-- Is there rock right in front of the body?
function Physics:blocked(ray, leading)
	local shell, com = self.shell, self.com
	local up, right, back = self.pu, self.pr, self.pb
	local ahead = leading and -back or back
	local face = leading and shell.front + 1 or shell.rear - 1
	for _, y in ipairs({ 0.15, 1.1, 2.2 }) do
		for _, x in ipairs({ -0.95, -0.4, 0.4, 0.95 }) do
			local from = self.pp + right * (x * shell.half - com.x) + up * (shell.bottom + y - com.y) + back * (face - com.z)
			local t, _, wild = ray(from, ahead, 2)
			if t and wild then return true end
		end
	end
	return false
end

-- A long body on uneven ground: does the ground come up under its belly or its tail? Then the axles stand higher.
function Physics:clearBelow(ray, leading)
	local shell, W, com = self.shell, self.wheels, self.com
	local gap = self.spec.climb.clear + 0.6 * self.climb.dig      -- stuck: it stands taller, until the tires carry it again
	local up, right, back = self.pu, self.pr, self.pb
	local START = 2.4                                      -- the rays start this far above the underside
	local function deep(x, y, z, any)
		local from = self.pp + right * (x - com.x) + up * (y + START - com.y) + back * (z - com.z)
		local t, kind, wild = ray(from, -up, START + gap)
		local d = t and (wild or any) and START + gap - t or 0
		if d > 1.6 then return 0, nil end                   -- that is no ground it could stand on
		return d, kind
	end
	local L, zf, zr = self.wheelbase, self.zf, self.zr
	local trailing, ahead = 0, 0
	local on
	-- the end that follows (at the foot of a mountain that is the road it comes from: it counts too)
	local z = leading and shell.rear or shell.front
	local far = leading and z - zr or zf - z
	if far > 0 then
		for _, x in ipairs({ -shell.half, shell.half }) do
			local d, kind = deep(x, shell.bottom, z, true)
			d *= L / (L + far)
			if d > trailing then trailing, on = d, kind end
		end
	end
	-- between the axles
	for _, part in ipairs({ 0.2, 0.5, 0.8 }) do
		for x = -0.5, 0.5 do
			local d, kind = deep(x * shell.half, shell.belly, zf + L * part)
			if d > 0 then
				on = on or kind
				ahead, trailing = max(ahead, d), max(trailing, d)
			end
		end
	end
	for _, w in ipairs(W) do
		local need = w.front == leading and ahead or trailing
		if need > w.lift then w.lift, w.liftOn, w.liftBy = need, on, up end
	end
end

-- For climbers instead of setGround: the real ground, or the ramp when that is higher
function Physics:feel(i, distance, point, normal, surfaceName, groundVel, wild)
	local w, k = self.wheels[i], self.climb
	w.raise = nil
	if w.lift > 0.03 and (not distance or w.s - w.lift < distance) then
		w.raise = k.raise
		distance = w.s - w.lift
		normal = w.liftBy or k.normal
		point = self:castPose(i) - self.pu * distance - normal * w.radius
		surfaceName, groundVel, wild = w.liftOn or "dirt", nil, true
	end
	self:setGround(i, distance, point, normal, surfaceName, groundVel, wild)
end

local function planClimb(self, dt, gas, hand, speed)
	local c, k, g = self.spec.climb, self.climb, self.spec.gravity
	-- the plane under the car, from the four places the tires stand on (or would)
	local f, b, l, r, lies, wild, near, lifted = ZERO, ZERO, ZERO, ZERO, ZERO, 0, 0, 0
	local least, most = 1, 0
	local nf, nr = #self.fronts, #self.rears
	for _, w in ipairs(self.wheels) do
		local squeezed = w.contact and clamp(w.s / w.travel, 0, 1) or 0
		least, most = min(least, squeezed), max(most, squeezed)
		local at
		if w.bHit then
			at = w.bP
			lies += w.bN
			near += 1
			if w.wild then wild += 1 end
			lifted = max(lifted, w.lift or 0)
		else
			at = self.pp + self.pr * (w.x - self.com.x) + self.pu * (w.y - w.droop - w.radius - self.com.y) + self.pb * (w.z - self.com.z)
		end
		if w.front then f += at / nf else b += at / nr end
		if w.x < -0.5 then l += at elseif w.x > 0.5 then r += at end      -- (three wheels: the one in the middle is on neither side)
	end
	if near > 0 then
		local n, was = nil, k.n
		if self.spec.bike then
			-- two tires in line: along them it is as steep as they stand, sideways as the ground lies
			local along = normalize(f - b)
			n = normalize(lies - along * dot(lies, along))
			if self.trick.mix > 0 and not self.fronts[1].bHit then n = normalize(lies) end        -- on the back wheel
		else
			n = normalize(cross(r - l, f - b))
		end
		if k.away > 0.35 then was = n end                              -- just landed: a new place
		k.n = normalize(was + (n - was) * min(1, dt * c.follow))
		k.turn += (cross(was, k.n) / dt - k.turn) * min(1, dt * 20)     -- how fast that plane is turning
		k.away = 0
	else
		k.turn *= 1 - min(1, dt * 20)
		k.away += dt
	end
	local angle = math.deg(math.acos(clamp(k.n.y, -1, 1)))
	local want = 0
	if wild > 0 then
		want = max(smooth(c.from, c.full, angle), smooth(0.1, 0.6, lifted)) * (1 - smooth(c.fast, c.fast + 25, speed))
	elseif near == 0 and k.away < 0.35 and speed < 30 then
		want = k.steep                                                 -- a hop
	end
	k.steep = approach(k.steep, want, dt * (want > k.steep and 8 or 4))
	-- gas on and hardly moving for a moment: it digs in harder and harder until it moves again
	local stuck = (wild > 0 or k.face or k.near and c.clear ~= nil) and gas > 0.3 and speed < c.crawl and hand < 0.1
	k.still = stuck and k.still + dt or 0
	k.dig = approach(k.dig, k.still > 0.25 and 1 or 0, dt * (stuck and 2 or hand > 0.1 and 4 or 0.3 + 2.5 * smooth(c.crawl, c.crawl * 2, speed)))
	k.bite = max(k.steep, k.dig)
	-- low range (only cars that got faster gears than a mountain can use: `low`). In before it gets steep, and it stays in over a hop
	local low = self.spec.low
	if low then
		local into = k.dig
		if wild > 0 then into = max(into, max(smooth(8, 18, angle), smooth(0.02, 0.2, lifted)) * (1 - smooth(c.fast, c.fast + 25, speed)))
		elseif near == 0 and k.away < 1 then into = max(into, k.low) end
		k.low = approach(k.low, into, dt * (into > k.low and 12 or 2))
		self.range, self.pull = 1 + (low.gear - 1) * k.low, 1 + (low.pull - 1) * k.low
		self.engineJ = self.flywheel * self.range * self.range
	end
	-- slowly against a wall, on the gas
	k.wall = approach(k.wall, (k.face and gas > 0.3 and speed < c.crawl * 2) and 1 or 0, dt * 5)
	-- uneven ground at climbing speed: springs squeezed very differently, or a tire in the air
	local uneven = (wild > 0 and gas > 0.05 and hand < 0.1) and smooth(0.1, 0.3, most - least) * (1 - smooth(c.pace * 0.7, c.pace * 1.1, speed)) or 0
	k.rough = approach(k.rough, uneven, dt * (uneven > k.rough and 10 or hand > 0.1 and 6 or 1.5))
	-- the tires bite: pulled onto the slope as hard as the slope takes weight off them
	k.hold = g * (c.hold * (1 - clamp(k.n.y, 0, 1)) * k.steep + c.digHold * k.dig)
	-- low range: carries the car's weight up the slope, up to climbing speed
	local way = self.gear == -1 and 1 or -1
	local rise, v = self.back.y * way, dot(self.vel, self.back) * way
	local pace = c.pace + (c.paceSteep - c.pace) * smooth(45, 80, angle)
	k.extra = g * (max(rise, 0) * c.push * k.steep + c.digPush * k.dig) * clamp((pace - v) / 8, 0, 1)
	-- down a steep slope without gas: the engine holds it back
	k.down = (rise < -0.35 and gas < 0.05) and clamp((v - c.down) * 0.12, 0, 0.7) * k.steep or 0
end

-- The air presses harder the faster it goes, up to this speed. More would squash the car onto the hard stops of its springs,
-- where every little edge of the road throws it up: from here on the wing lies flat, as on real cars this fast
local FLAT = 195
local GOAL_MOST = 130 -- studs/s2: a race never pushes or holds harder than that (a wall is still a wall)

---------------------------------------------------------------------
-- Each frame, part 2: run the simulation for dt seconds.
-- input = { steer -1..1, gas 0..1, brake 0..1, hand 0..1, nitro = bool, nitroPower, nitroAccel, nitroPush, limp = bool,
--           manual, shiftUp, shiftDown, assist = 0..1, chute = how hard a parachute pulls, studs/s2 (Chute),
--           goal = how fast it is at the end of this frame, studs/s: a race says so (Carrera/Pace), nil = nobody does }
-- returns the velocity at the chassis center and the angular velocity after dt seconds
---------------------------------------------------------------------
function Physics:step(dt, input)
	local spec = self.spec
	local W = self.wheels
	local g = spec.gravity
	local com = self.com
	local right, up, back = self.right, self.up, self.back
	local pos, vel, ang = self.pos, self.vel, self.ang
	self.fresh = false

	local grounded = 0
	for _, w in ipairs(W) do if w.contact then grounded += 1 end end
	if grounded == 0 then self.airTime += dt else self.airTime = 0 end
	self.grounded = grounded

	local forward = -dot(vel, back)
	local sideways = dot(vel, right)
	local speed = magnitude(vel)
	local t = self.trick
	-- nose up on the back wheel, or turning over: along the road, not along its own length
	if t.mode == "mortal" then forward = dot(vel, cross(WORLD_UP, t.axis))
	elseif t.mix > 0 then forward = -dot(vel, normalize(back - t.n * dot(back, t.n))) end
	self.forward, self.sideways, self.speed = forward, sideways, speed
	-- slide angle of the rear axle: 0 when it just rolls, large when the tail is out
	local rearSide = sideways + dot(cross(ang, back * (self.zr - com.z)), right)
	local beta = speed > 4 and atan2(rearSide, abs(forward)) or 0
	self.beta = beta
	local yawRate = -dot(ang, up)                   -- positive = turning right

	-- pedals: gas and brake; holding the brake when stopped backs up, like every driving game
	local gas, brk = clamp(input.gas or 0, 0, 1), clamp(input.brake or 0, 0, 1)
	local hand = clamp(input.hand or 0, 0, 1)
	if self.gear == -1 then
		if gas > 0.05 and brk < 0.05 then
			if forward > -1.5 then self.gear, self.reverseHold = 1, 0 end
			gas, brk = 0, max(gas, 0.35)
		elseif brk > 0.05 then
			gas, brk = brk, gas
			-- reversing speed is limited
			gas *= clamp((self.reverseSpeed + forward) / 3, 0, 1)
		else
			gas = 0
			if forward > -0.6 then self.gear = 1 end
		end
		self.reversing = true
	else
		self.reversing = false
		if brk > 0.05 and gas < 0.05 then
			-- braked to a stop: stands still for a moment first; pressed when already stopped: backs up right away
			if forward > 4 then self.stopping = true end
			if forward < 1.2 then
				self.reverseHold += dt
				if self.reverseHold > (self.stopping and 0.45 or 0.1) then self.gear, self.shiftLeft, self.reverseHold = -1, 0, 0 end
			end
		else
			self.reverseHold, self.stopping = 0, false
		end
	end
	-- pedal feel: quick, not instant
	self.throttle = approach(self.throttle, gas, dt * (gas > self.throttle and 7 or 12))
	self.brake = approach(self.brake, brk, dt * (brk > self.brake and 8 or 14))
	self.hand = approach(self.hand, hand, dt * 14)
	local throttle, brake, handbrake = self.throttle, self.brake, self.hand
	-- no pedals: under walking speed it brakes gently to a stop and then holds, also on a hill
	local hold = 0
	if gas < 0.03 and brk < 0.03 and speed < 12 then hold = speed < 2.2 and 0.6 or 0.3 * (1 - speed / 12) end
	self.holding = hold

	-- nitro: see NITRO
	planNitro(self, dt, input, gas, forward)
	self.limp = input.limp and true or false
	local limit = self.limitSpeed * (self.limp and 0.6 or 1) * self.extra
	local governor = clamp((limit - forward) / (0.03 * limit), 0, 1)
	chooseGear(self, dt, forward, input)

	-- drifting on purpose: the handbrake relaxes the electronics for a moment.
	-- handbrake + gas = burnout / power slide: all the torque goes to the rear wheels and they may spin
	local assist = input.assist or 1
	if handbrake > 0.3 then self.drift = 1 end
	local sliding = abs(beta) > 0.16
	self.drift = approach(self.drift, 0, dt * ((sliding and gas > 0.3) and 0.6 or 1.4))
	local help = assist * (1 - 0.9 * self.drift)
	self.burn = handbrake > 0.3 and gas > 0.3 and self.gear > 0
	local climb = spec.climb and self.climb or nil
	if climb then
		planClimb(self, dt, gas, hand, speed)
		help *= 1 - climb.bite
		brake = max(brake, climb.down)
		if hold > 0 then hold += (1.6 * (1 - speed / 12) - hold) * climb.steep end                 -- parks on any slope
	end
	local steep = climb and climb.steep or 0
	local bite = climb and climb.bite or 0
	if spec.bike then
		local wall = steep * (1 - smooth(0.17, 0.7, self.climb.n.y))       -- from 45 to 80 degrees
		self.level = wall > 0 and normalize(WORLD_UP * (1 - wall) + self.climb.n * wall) or WORLD_UP
		-- leaning over, the same turn of the bars points the tire further round on the ground
		self.upright = clamp(dot(up, self.level), 0.5, 1)
	end
	local stunt = spec.trick and planTrick(self, dt, input.trick == true, gas, brk, hand, forward, grounded, steep) or nil
	if spec.jump then planJump(self, dt, input.trick == true, forward, grounded, steep) end
	vel = self.vel                                  -- (pushing off for a flip or a jump changes it)
	local flip = stunt ~= nil and stunt.mode == "mortal"
	local steady = stunt and stunt.mix or 0         -- on the back wheel nobody slides
	local pilot = spec.slide and planSlide(self, dt, steady > 0 and 0 or clamp(input.steer or 0, -1, 1), gas, steady > 0 and 0 or hand, forward, speed, grounded) or nil
	if pilot then help *= 1 - pilot.mix end
	local locked = climb and max(bite, climb.rough * (pilot and 1 - pilot.mix or 1)) or 0       -- all four wheels turn together

	-- STEERING. At walking speed the wheel angle follows the stick. At speed the front tires are pointed so the
	-- stick asks for grip: full stick = the tire's best slip angle, never far past it. Because the angle is
	-- measured from where the car is really going, letting go or steering out of a slide counter-steers.
	local st = spec.steering
	local steerIn = clamp(input.steer or 0, -1, 1)
	local fv = vel + cross(ang, back * (self.zf - com.z))
	local ff, fs = -dot(fv, back), dot(fv, right)
	local travelAngle = (ff > 3) and atan2(fs, ff) or 0
	local aPeak = math.rad(spec.tire.alphaF) * st.bite
	local limitAngle = min(self.maxSteer, atan(self.wheelbase * self.gripAccel / max(forward * forward, 1)) + aPeak)
	local direct = steerIn * limitAngle
	local bySlip = travelAngle * st.caster + steerIn * aPeak
	local blend = (forward > 0 and grounded > 0) and smooth(self.gripSpeed * 0.55, self.gripSpeed * 1.25, forward) * (st.slip or 1) or 0
	local target = clamp(direct + (bySlip - direct) * blend, -self.maxSteer, self.maxSteer)
	if spec.bike then
		-- a bike turns by leaning: the stick asks for a lean, and the bike turns as much as it is leaning
		local b = spec.bike
		local most = math.rad(b.maxLean)
		local sp = max(abs(forward), 1)
		local tight = atan(max(sp * sp, 20) * tan(self.maxSteer) / self.wheelbase / b.gravity)   -- lean of the tightest turn
		-- on the gas the rear tire needs grip to push: at low speed the rider stands it up a little, so it pulls out of the turn
		local room = atan(tan(most) * (1 - b.rise * throttle * (1 - smooth(16, 40, forward))))
		local want = steerIn * min(room, tight) * (grounded > 0 and 1 or 0.3)
		if steady > 0 then want *= 1 - (1 - spec.trick.lean) * steady end
		if pilot and pilot.mix > 0 then
			-- in a slide the rider throws it over to the side the tail is meant to come out for, as far as the tires push it
			local push = max(abs(pilot.side), self.gripAccel * 0.45) * clamp(pilot.aim / math.rad(b.throw), -1, 1)
			want += (clamp(atan(push / b.gravity), -most, most) - want) * pilot.mix
		end
		self.lean = approach(self.lean, self.lean + (want - self.lean) * min(1, dt * b.quick), dt * b.rate)
		local side = b.gravity * tan(self.lean)
		local wish = side / max(sp, 5)
		self.bikeTurn = wish
		target = atan(self.wheelbase * side / max(sp * sp, 20)) + clamp(wish - yawRate / self.upright, -1, 1) * b.trim
		if forward < 0 then target = steerIn * self.maxSteer * 0.6 end
		target = clamp(target, -self.maxSteer, self.maxSteer)
	end
	local gripTarget = target
	local sliding3 = pilot ~= nil and pilot.mix > 0        -- the driver's hands take over, step by step (slideHands)
	if not sliding3 then self.steer = approach(self.steer, target, dt * st.rate) end

	-- left / right wheels turn different amounts so neither scrubs
	local L = self.wheelbase
	local t = tan(self.steer)
	for _, w in ipairs(W) do
		if w.steered then
			w.angle = atan(L * t / (L - w.x * t))
			if self.upright < 1 then w.angle = atan(t * self.upright) end
		else
			w.angle = 0
		end
		w.escBrake = 0
	end

	-- STABILITY CONTROL: brakes one front wheel and eases the gas when the car turns more than asked
	self.esc = false
	local escCut = 1
	if grounded >= 2 and forward > 14 and help > 0 and #W > 2 then
		local slideLimit = math.rad(spec.stability.angle)
		local wish = steerIn * self.gripAccel / forward
		local over = 0
		if abs(beta) > slideLimit then over = (abs(beta) - slideLimit) * spec.stability.gain * -sign(beta) end
		-- spinning faster than the grip can hold
		local extra = yawRate - clamp(wish, -huge, huge)
		local spinLimit = self.gripAccel / forward * 0.35 + 0.25
		local damp = 0
		if abs(extra) > spinLimit and sign(extra) == sign(yawRate) then damp = (abs(extra) - spinLimit) * sign(extra) * spec.stability.damp end
		-- beta > 0: sliding to the right = nose points left of travel = turning left too much. Needs a push to the right.
		local moment = (-over + 0) * 1 - damp          -- positive = turn right
		moment = clamp(moment * help, -spec.stability.max, spec.stability.max)
		if abs(moment) > 0.4 then
			self.esc = true
			escCut = clamp(1 - abs(moment) / spec.stability.max * 0.8, 0.2, 1)
			-- braking the right front wheel turns the car right
			for _, w in ipairs(W) do
				if w.front and ((moment > 0 and w.x > 0) or (moment < 0 and w.x < 0)) then
					w.escBrake = abs(moment) * self.Iy / max(abs(w.x), 1) * w.radius
				end
			end
		end
	end

	-- DRIFT HELP: with the rear wheels loose, steer towards a slide angle instead of spinning around
	local driftHelp, driftDamp = 0, 0
	if self.drift > 0.4 and grounded >= 2 and speed > 16 and #W > 2 and assist > 0 and not pilot then
		local dr = spec.drift
		local wantBeta = -steerIn * math.rad(dr.angle)
		local ramp = smooth(16, 32, speed) * self.drift * assist
		-- turning rate that keeps the car on the curve it is sliding along, plus a pull to the wanted angle
		local course = clamp(self.latAcc or 0, -self.gripAccel, self.gripAccel) / max(speed, 10)
		local pull = (beta - wantBeta) * dr.gain
		driftHelp = (pull + course * dr.damp) * ramp
		driftDamp = dr.damp * ramp
	end

	if spec.bike and grounded > 0 and speed > 6 then
		-- the rider keeps the tail from coming around (not in a slide: there it is out on purpose, see SLIDING)
		local firm = pilot and 1 - pilot.mix or 1
		driftHelp = (beta * 40 + self.bikeTurn * self.upright * 9) * firm
		driftDamp = 9 * firm
	end

	-- which way is "level" for a car in the air: square to its flight path
	local airHelp, airUp = 0, WORLD_UP
	do
		local frontOn, rearOn = false, false
		for _, w in ipairs(W) do if w.contact then if w.front then frontOn = true else rearOn = true end end end
		if grounded == 0 then airHelp = min(1, 0.4 + self.airTime * 6)
		elseif speed > 12 and not (frontOn and rearOn) then airHelp = 0.8 * (1 - steep) end
		if airHelp > 0 and speed > 12 then
			local dir = vel / speed
			local flat = WORLD_UP - dir * (dir.y * spec.air.follow)
			airUp = normalize(flat)
		end
	end

	-- number of small steps
	local n = clamp(ceil(dt * 240 - 0.25), 1, 24)
	local h = dt / n
	local ix, iy, iz = 1 / self.Ix, 1 / self.Iy, 1 / self.Iz
	local driven = self.driven
	local nd = #driven
	local tcsOn = help > 0.2 or false
	local rollC = spec.rollCenter or 0.3
	-- in a slide a lift kit doesn't make it tip more: it would rock on its two outer wheels all the way through
	if pilot then rollC += spec.raised * pilot.mix end
	local isBike = spec.bike
	local latAcc, longAcc = 0, 0
	local tcsActive, absActive = false, false
	local gripScale = spec.grip or 1
	local burn = self.burn
	local shifting = self.shiftLeft > 0
	local maxImpact = 0
	local lastForce = self.lastForce or ZERO
	local handCut = 1
	-- the push of the nitro: fades out at the speed the nitro can reach; turning over in the air it would push anywhere
	local jet = flip and 0 or self.nitro * self.nitroPush * clamp((limit - forward) / (0.08 * limit), 0, 1)
	-- a race: everything else stays as it is (tires, springs, steering), and what is missing to that speed is pushed along the road
	local goal = self.airTime < 0.15 and input.goal or nil
	local ahead = goal and normalize(vec(-back.x, 0, -back.z)) or nil
	local began = goal and dot(vel, ahead) or 0

	for step = 1, n do
		local f = (step - 0.5) / n
		local force = WORLD_UP * -g
		local torque = ZERO
		if pilot then
			if sliding3 then
				slideHands(self, pilot, h, gripTarget, right, up, back, vel, ang, lastForce)
				-- handbrake turn: let go of it a little when the tail is out far enough
				if pilot.pulled then handCut = 1 - pilot.mix * clamp((pilot.over + 0.05) / 0.2, 0, 1) end
			else
				local b = self.zr - com.z
				local u, r = up, right
				if isBike then u = self.level r = normalize(cross(u, back)) end
				pilot.angle = speed > 4 and atan2(-dot(ang, u) * b - dot(vel, r), max(-dot(vel, back), 0.5)) or 0
			end
		end

		-- 1. suspension and tire load
		for _, w in ipairs(W) do
			local q = right * (w.x - com.x) + up * (w.y + w.bump - com.y) + back * (w.z - com.z)
			local top = pos + q
			local d, normal, gv
			if w.aHit and w.bHit then
				local ca, cb = dot(w.aN, up), dot(w.bN, up)
				local da = ca > 0.25 and (dot(top - w.aP, w.aN) - w.aReach) / ca or huge
				local db = cb > 0.25 and (dot(top - w.bP, w.bN) - w.bReach) / cb or huge
				if da == huge then d = db elseif db == huge then d = da else d = da + (db - da) * f end
				normal = normalize(w.aN + (w.bN - w.aN) * f)
				gv = w.bVel
			elseif w.bHit then
				local cb = dot(w.bN, up)
				d = cb > 0.25 and (dot(top - w.bP, w.bN) - w.bReach) / cb or huge
				normal, gv = w.bN, w.bVel
			elseif w.aHit and f < 0.5 then
				local ca = dot(w.aN, up)
				d = ca > 0.25 and (dot(top - w.aP, w.aN) - w.aReach) / ca or huge
				normal, gv = w.aN, w.aVel
			else
				d, normal, gv = huge, up, ZERO
			end
			local surf = w.surface
			if surf.bump > 0 and d < huge and speed > 1 then
				-- small bumps in dirt, grass and sand
				local p = top
				d -= surf.bump * (noise(p.x * 0.31, p.z * 0.31, 3.7) + 0.5 * noise(p.x * 0.83, p.z * 0.83, 9.1)) * min(1, speed / 12)
			end
			w.q = q
			local hubV = vel + cross(ang, q)
			local mv = dot(hubV, up)
			local squash = w.s - d + w.sag
			local N = 0
			if squash > 0 then
				local wheelV = hubV + up * (w.wv - mv) - gv
				local rate = -dot(wheelV, normal) / max(dot(normal, up), 0.3)
				N = w.kt * squash + w.ct * rate
				if w.raise then N = min(N, w.N0 * (1 + 0.5 * (w.raise - mv))) end
				if N < 0 then N = 0 elseif N > w.maxN then N = w.maxN end
			end
			w.N = N
			w.contact = N > 0
			w.normal = normal
			w.gv = gv
			w.mv = mv
			w.hubV = hubV
		end
		for _, p in ipairs(self.pairs) do
			local tw = (p.b.s - p.a.s) * p.k          -- a more compressed than b: push a's corner up
			p.a.arb, p.b.arb = tw, -tw
		end
		for _, w in ipairs(W) do
			if flip and not w.contact then
				-- turning over: the springs hang loose. (What pushes them is measured along the vehicle, which turns too fast here)
				w.s += (w.travel * 0.9 - w.s) * min(1, h * 9)
				w.wv, w.sv, w.Fs = w.mv, 0, 0
				continue
			end
			local sv = w.mv - w.wv                    -- + = extending
			local c = sv < 0 and w.cb or w.cr
			local av = abs(sv)
			local fd = av < w.knee and c * av or c * (w.knee + 0.3 * (av - w.knee))
			local Fs = w.N0 + w.ks * (w.s0 - w.s) + w.arb + (sv < 0 and fd or -fd)
			local stop = w.bump * 0.35
			if w.s < stop then
				local x = stop - w.s
				Fs += w.kb * x * (1 + 2 * x / stop)
			end
			if Fs < -w.N0 * 0.5 then Fs = -w.N0 * 0.5 end
			-- the wheel itself
			w.wv += ((w.N - Fs) / w.mu - g * dot(up, WORLD_UP)) * h
			w.s += (w.mv - w.wv) * h
			if w.s < 0 then
				w.s = 0
				if w.wv > w.mv then w.wv = w.mv end
				if w.N > Fs then Fs = w.N maxImpact = max(maxImpact, w.N) end
			elseif w.s > w.travel then
				w.s = w.travel
				if w.wv < w.mv then w.wv = w.mv end
				Fs = max(Fs, 0) * 0
			end
			w.sv = sv
			w.Fs = Fs
			force += up * Fs
			torque += cross(w.q, up * Fs)
		end

		-- 2. engine, clutch, gearbox, differentials
		local yank = pilot ~= nil and pilot.yank > 0
		local ratio = (shifting or yank) and 0 or self:ratio()
		if shifting and spec.gearbox ~= "CVT" and self.shiftTo >= 1 then ratio = 0 end
		local cut = self.cut * escCut
		local power = throttle * governor * cut
		if pilot and pilot.feet > 0 then
			-- (the driver keeps to the top speed here: cutting the gas would pull the tail back in)
			local foot = slideFeet(self, pilot, h, back, right, vel, lastForce, ratio) * clamp((limit * 1.08 - forward) / (0.03 * limit), 0, 1)
			pilot.foot = foot
			power += (min(foot, throttle) - power) * pilot.feet
		end
		if shifting then power = self.shiftUp and 0 or 0.35 end
		if yank then power = self.engine < self.redline * 0.9 and 1 or 0 end      -- revs up, ready for when the clutch bites
		local te = engineTorque(self, power)
		local wheelSpeed = 0
		local burnShare = 0
		for _, w in ipairs(driven) do
			local sh = w.share
			if burn and self.frontShare > 0 and self.frontShare < 1 then sh = w.front and 0 or (0.5 / (nd == 4 and 1 or 1))
			elseif pilot and pilot.mix > 0 and self.frontShare > 0 then
				-- all-wheel drive sends its power to the back in a slide
				local fs = self.frontShare * (1 - (1 - spec.slide.front) * pilot.mix)
				sh = w.front and fs / 2 or (1 - fs) / 2
			end
			w.sh = sh
			w.gearing = w.radius / self.driveRadius   -- evens out front and rear wheels of different size
			burnShare += sh
			wheelSpeed += w.omega * w.gearing * sh
		end
		wheelSpeed /= max(burnShare, 1e-6)
		local clutchT = 0
		self.engine += te / self.engineJ * h
		if self.nitro > 0 then self.sag = max(te, 0) / self.engineJ * h * (1 - 1 / (1 + self.nitro * (self.nitroAccel - 1))) end
		if ratio == 0 then
			self.twist = 0
		else
			local gs = wheelSpeed * ratio
			local cap = self.clutchMax * self.pull * self.range * (1 + self.nitro * (self.nitroAccel - 1))
			-- pulling away: the clutch slips so the engine stays in its power
			local bite = self.idle + (self.launchRpm - self.idle) * throttle
			if gs < bite then
				local e = clamp((self.engine - self.idle * 0.95) / max(bite - self.idle * 0.95, 1), 0, 1)
				cap = cap * e * e * 0.55
				if throttle < 0.03 then cap = 0 end
			end
			-- inertia seen on the other side of the clutch
			local Jg = 0
			for _, w in ipairs(driven) do Jg += w.J * (w.sh > 0 and 1 or 0) end
			Jg = Jg / (ratio * ratio)
			-- the clutch and shafts act like a stiff spring with a damper between the engine and the wheels
			local dw = self.engine - gs
			local kc, cc = self.engineJ * 12800, self.engineJ * 160
			local soft = 1 + h * (kc * h + cc) * (1 / self.engineJ + 1 / Jg)
			local twist = self.twist + dw * h
			clutchT = (kc * twist + cc * dw) / soft
			if clutchT > cap then clutchT = cap elseif clutchT < -cap then clutchT = -cap end
			local most = cap * soft / kc
			self.twist = clamp(twist, -most, most)
			self.engine -= clutchT * h / self.engineJ
		end
		if self.engine > self.redline * 1.06 then self.engine = self.redline * 1.06 end
		if self.engine < 0 then self.engine = 0 end
		local axleT = clutchT * ratio * self.eff
		if bite > 0 and ratio ~= 0 then axleT += sign(ratio) * climb.extra * self.driveRadius * min(1, throttle * (1 + climb.dig)) * cut end
		-- limited-slip: some torque moves from the faster wheel to the slower one
		local lsd = spec.lsd or 0.3
		if sliding3 and spec.slide.axle then lsd += (spec.slide.axle - lsd) * pilot.feet end     -- both rear wheels turn together
		if locked > 0 then lsd = max(lsd, spec.climb.lock * locked) end
		for _, w in ipairs(driven) do
			local diff = wheelSpeed - w.omega * w.gearing
			w.Td = axleT * w.sh * w.gearing / max(burnShare, 1e-6)
			if w.sh > 0 then
				local lock = lsd * w.J * 60 * diff
				local capT = (abs(axleT) * 0.5 + w.N0 * w.radius * 0.35) * lsd
				w.Td += clamp(lock, -capT, capT)
			end
		end
		if isBike and climb then
			-- on a climb the front wheel pulls too: it gets its share of the power, and a shaft makes the two turn together,
			-- so a wheel in the air doesn't take it all
			local f, r = W[1], W[2]
			if not f.front then f, r = r, f end
			local most = r.N0 * r.radius * spec.climb.shaft
			local shaft = clamp((r.omega - f.omega * f.radius / r.radius) * r.J * 120, -most, most)
			local pull = (r.Td * spec.climb.both + shaft) * locked
			r.Td -= pull
			f.Td = pull * f.radius / r.radius
		end

		-- 3. tires
		local worstSpin = 0
		for _, w in ipairs(W) do
			local surf = w.surface
			local Td = w.Td or 0
			local R = w.radius
			local N = w.N
			local J = w.J
			-- brakes
			local tb = brake * w.brakeMax * w.brakeCut + w.escBrake
			if pilot and w.front then tb = max(tb, pilot.brake * w.brakeMax * surf.mu) end
			if hold > 0 then tb = max(tb, w.brakeMax * hold) end
			local th = handbrake * w.handMax * handCut
			if burn and w.share > 0 and not yank then th = 0 end
			if N > 0 then
				local n3 = w.normal
				local s = w.s
				local qc = w.q - up * (s + R)
				local hx = w.angle ~= 0 and (back * -cos(w.angle) + right * sin(w.angle)) or -back
				local tl = normalize(hx - n3 * dot(hx, n3))
				-- (a leaning wheel rolls along the line where its disc cuts the ground)
				if isBike then tl = normalize(cross(n3, right * cos(w.angle) + back * sin(w.angle))) end
				local ts = cross(tl, n3)
				local vc = vel + cross(ang, qc) - w.gv
				local Vx, Vy = dot(vc, tl), dot(vc, ts)
				local aVx = abs(Vx)
				local sx, sy = w.omega * R - Vx, -Vy
				local kp, ap = w.kappaPeak, w.alphaPeak
				if surf.loose > 0 then kp = kp * (1 + surf.loose) ap = ap * (1 + 0.7 * surf.loose) end
				local Lx, Ly = w.Lx, w.Ly
				-- grip on this surface
				local mu = w.muPeak * surf.mu
				if surf.loose > 0 then
					mu *= 1 + ((spec.offroad or 1) - 1) * surf.loose
					if gripScale > 1 then mu *= 1 + (gripScale - 1) * (0.35 + 0.65 * surf.loose) end
				elseif gripScale > 1 then
					mu *= 1 + (gripScale - 1) * 0.35
				end
				local loadX = N / w.N0
				mu *= clamp(1 - spec.tire.loadSens * (loadX - 1), 0.6, 1.15)
				if burn and not w.front then
					mu *= spec.burnGrip
					if pilot then mu *= 1 - (1 - spec.slide.melt) * pilot.melt end
				end
				local grip = mu * N / max(dot(n3, up), 0.5)
				local sideHold = 1
				if pilot then
					-- knobby tires dig in to push, but slip sideways on loose ground
					if surf.loose > 0 then
						sideHold = 1 - (1 - spec.slide.side) * surf.loose
						if sliding3 and not w.front then sideHold *= 1 - pilot.dig * surf.loose end
					end
					w.grip, w.peakNow = grip * sideHold, ap
				end
				-- how far the rubber is stretched (builds up as the wheel rolls)
				local decay = 1 + h * aVx / Lx
				local zx = (w.zx + sx * h) / decay
				local zy = (w.zy + sy * h) / (1 + h * aVx / Ly)
				local slow = max(0, 1 - aVx / 8) * 0.022
				local kx = (zx + sx * slow) / (Lx * kp)
				local ky = (zy + sy * slow * 1.4) / (Ly * ap)
				local sig = sqrt(kx * kx + ky * ky)
				-- a tire can't stretch forever: past the limit it slides
				local vref = max(aVx, 3)
				local ssx, ssy = sx / vref / kp, sy / vref / ap
				local sigMax = max(1.05, sqrt(ssx * ssx + ssy * ssy) * 1.05)
				if sig > sigMax then
					local m = sigMax / sig
					zx *= m zy *= m kx *= m ky *= m sig = sigMax
				end
				w.zx, w.zy = zx, zy
				local shape, slope
				if sig < 1 then
					shape = 2 * sig / (1 + sig * sig)
					slope = 2 / (1 + sig * sig)
				else
					local sl = surf.slide
					shape = sl + (1 - sl) * 2 * sig / (1 + sig * sig)
					slope = 0
				end
				local Fx, Fy = 0, 0
				if sig > 1e-6 then
					local ux, uy = kx / sig, ky / sig
					if sig > 1 then
						-- fully sliding: friction points straight against the slide
						local sm = sqrt(sx * sx + sy * sy)
						if sm > 0.5 then
							local b = 1 - 1 / sig
							ux += (sx / sm - ux) * b
							uy += (sy / sm - uy) * b
						end
					end
					Fx, Fy = grip * shape * ux, grip * shape * uy
					if sideHold ~= 1 then Fy *= sideHold end
				end
				-- wheel speed: solved so that a stiff tire can't make it oscillate
				local k = slope * grip / (Lx * kp) * (h / decay + slow)
				local troll = (surf.roll * (surf.loose > 0 and 1 / (spec.offroad or 1) / (1 + (gripScale - 1) * 1.5) or 1)) * N * R
				local om = w.omega
				local wo = om + h / J * (Td - Fx * R) / (1 + h / J * k * R * R)
				-- handbrake locks the wheel, ABS keeps the foot brake from doing it
				local stopT = (tb + th + troll * min(1, aVx)) * h / J / (1 + h / J * k * R * R)
				if wo > stopT then wo -= stopT elseif wo < -stopT then wo += stopT else wo = 0 end
				w.omega = wo
				-- slip numbers for the driving aids, sound and smoke
				local kap = (wo * R - Vx) / max(aVx, 4)
				w.slipRatio = kap
				w.slipAngle = aVx > 2 and atan2(Vy, aVx) or 0
				w.sigma = sig
				w.slipSpeed = sqrt(sx * sx + sy * sy)
				if brake > 0.05 and hold == 0 and aVx > 4 then
					local lockup = -kap * sign(Vx) / kp
					if lockup > 0.95 then
						w.brakeCut = max(0, w.brakeCut - h * 14) absActive = true
					else
						w.brakeCut = min(1, w.brakeCut + h * 9)
					end
				else
					w.brakeCut = min(1, w.brakeCut + h * 9)
				end
				if w.share > 0 and throttle > 0.05 then worstSpin = max(worstSpin, kap * sign(ratio == 0 and 1 or ratio) / kp) end
				w.Fx, w.Fy = Fx, Fy
				local F = tl * Fx + ts * Fy
				-- side push of a tilted surface
				local cn = max(dot(n3, up), 0.5)
				F += n3 * (N / cn) - up * N
				force += F
				torque += cross(qc + up * rollC, F)
				if step == n then
					w.contactPos = pos + qc
					w.contactNormal = n3
					w.groundVelX = Vx
				end
				latAcc += Fy / n
				longAcc += Fx / n
			else
				w.zx, w.zy = 0, 0
				w.Fx, w.Fy, w.sigma, w.slipRatio, w.slipSpeed = 0, 0, 0, 0, 0
				local om = w.omega + Td / J * h
				local stopT = (tb + th + 0.02) * h / J
				if om > stopT then om -= stopT elseif om < -stopT then om += stopT else om = 0 end
				w.omega = om
				w.brakeCut = 1
			end
			w.spin = (w.spin + w.omega * h) % TURN
		end
		if locked > 0 and spec.climb.spool then
			-- low range with everything locked: all the wheels turn together, also those that are not driven otherwise.
			-- So the ones that carry the weight get the power, and one in the air doesn't take it
			local sum, all = 0, 0
			for _, w in ipairs(W) do
				local j = w.J / w.radius
				sum += w.omega * j
				all += j / w.radius
			end
			local together, how = sum / all, min(1, locked * locked * h * 240)
			for _, w in ipairs(W) do w.omega += (together / w.radius - w.omega) * how end
		end

		-- traction control: ease the gas while the driven wheels spin
		local spinLimit = (pilot and pilot.mix > 0.3) and pilot.spin or spec.tcsSlip
		if locked > 0 then spinLimit += (spec.climb.spin - spinLimit) * locked end
		if (tcsOn or spinLimit ~= spec.tcsSlip) and not burn and worstSpin > spinLimit then
			tcsActive = spinLimit == spec.tcsSlip
			self.cut = max(0.12, self.cut - h * 16 * min(3, worstSpin - spinLimit + 0.2))
		else
			self.cut = min(1, self.cut + h * 5)
		end

		if jet > 0 then force -= back * jet end

		-- 4. air
		local sp = magnitude(vel)
		if sp > 0.1 then
			force -= vel * (self.drag * sp + (input.chute or 0) / sp)
			if grounded > 0 and self.downforce > 0 then
				force -= up * (self.downforce * min(sp * sp, FLAT * FLAT))
			end
		end
		if airHelp > 0 then
			-- flying (or a wheel pair already in the air): the body follows the arc of the jump, so it lands on its wheels
			local a = spec.air
			local tip = cross(up, airUp)
			local turning = ang - up * dot(ang, up)
			if isBike then tip = right * dot(tip, right) turning = right * dot(turning, right) end
			torque += tip * (a.level * self.Ix * airHelp)
			torque -= turning * (a.damp * self.Ix * airHelp)
			if grounded == 0 then torque -= up * (dot(ang, up) * a.damp * 0.4 * self.Iy) end
		end
		if bite > 0 then
			force -= climb.n * climb.hold
			-- stays square to the slope: no rocking, and no falling over backwards
			local tip = cross(up, climb.n)
			local m = magnitude(tip)
			local far = atan2(m, dot(up, climb.n)) - spec.climb.lean
			local turning = ang - climb.turn
			turning -= up * dot(turning, up)
			if far > 0 and m > 1e-4 then torque += tip * (far * spec.climb.square * self.Ix * steep / m) end
			torque -= turning * (spec.climb.calm * self.Ix * steep)
		end
		if grounded > 0 and spec.rollGuard > 0 and #W > 2 then
			-- tall vehicles: help against tipping over in a turn
			local n3 = ZERO
			for _, w in ipairs(W) do if w.contact then n3 += w.normal end end
			if magnitude(n3) > 0.1 then
				n3 = normalize(n3)
				local lean = dot(n3, right)           -- + = leaning onto its left side (right side up)
				local ex = abs(lean) - spec.rollGuardAngle
				if ex > 0 then
					local rollRate = dot(ang, back)
					torque += back * ((-sign(lean) * ex * spec.rollGuard - rollRate * 3) * self.Iz)
				end
			end
		end
		if pilot and pilot.mix > 0 then
			-- the hidden hand: only far past the wanted angle
			local far = pilot.over - math.rad(spec.slide.guard)
			if far > 0 then
				local s = pilot.aim ~= 0 and sign(pilot.aim) or sign(pilot.angle)
				torque += up * (s * min(far * 30, spec.slide.guardMost) * pilot.mix * self.Iy)
				self.guarded = (self.guarded or 0) + h
			end
		end
		if driftHelp ~= 0 or driftDamp > 0 then
			-- holds the slide angle the stick asks for (gentle: the tires still do the work)
			local r = -dot(ang, up)
			local m = clamp(driftHelp - driftDamp * r, -spec.drift.max, spec.drift.max)
			torque -= up * (m * self.Iy)
		end
		if isBike then
			-- the front gets light: the rider moves forward, but not at a wall, where it has to come up
			local front, rear = 0, 0
			for _, w in ipairs(W) do if w.front then front += w.N / w.N0 else rear += w.N / w.N0 end end
			if rear > 0.1 and front < 0.7 then torque -= right * (g * isBike.shift * (1 - front / 0.7) * (1 - (climb and climb.wall or 0))) end
			local pull = 0
			for _, w in ipairs(W) do if w.front then pull += w.Fy end end
			self.beside = -dot(torque, self.level) - pull * (com.z - self.zf)       -- turning it right, without the front tire
			-- the rider decides the lean; the tires only turn and push the bike
			torque += back * (self:balance(up, right, ang, back) * self.Iz - dot(torque, back))
			if flip then torque = flipOver(self, stunt, h, right, up, back, ang)
			elseif steady > 0 then
				-- on the back wheel: the rider also decides how high the front is
				local over = math.asin(clamp(-dot(back, stunt.n), -1, 1))
				local acc = (stunt.angle - over) * spec.trick.stiff + (stunt.rate - dot(ang, right)) * spec.trick.damp
				torque += right * ((acc * self.Ix - dot(torque, right)) * steady)
			end
		end

		-- 5. move the body
		lastForce = force
		vel += force * h
		if goal then
			local missing = clamp(began + (goal - began) * step / n - dot(vel, ahead), -GOAL_MOST * h, GOAL_MOST * h)
			vel += ahead * missing
			longAcc += missing / h / n
		end
		local alpha = right * (dot(torque, right) * ix) + up * (dot(torque, up) * iy) + back * (dot(torque, back) * iz)
		ang += alpha * h
		local turn = ang * h
		pos += vel * h
		up = normalize(up + cross(turn, up))
		right += cross(turn, right)
		right = normalize(right - up * dot(right, up))
		back = cross(right, up)
	end

	self.latAcc, self.longAcc, self.lastForce = latAcc, longAcc, lastForce
	self.abs, self.tcs = absActive, tcsActive
	self.impact = maxImpact
	local limitTurn = 9
	local am = magnitude(ang)
	if am > limitTurn then ang = ang * (limitTurn / am) end
	self.endVel, self.endAng = vel, ang
	self.endRight, self.endUp, self.endBack, self.endPos = right, up, back, pos
	-- back to the chassis center
	local off = right * com.x + up * com.y + back * com.z
	return vel - cross(ang, off), ang
end

-- two wheels: roll acceleration (about `back`) that holds the lean the rider wants
function Physics:balance(up, right, ang, back)
	local b, level = self.spec.bike, self.level
	local lean = atan2(-dot(right, level), dot(up, level))    -- + = leaning right
	local rate = -dot(ang, back)
	-- nose up, turning on the road is partly turning around its own length: that is not leaning
	if self.trick.mix > 0 then rate += dot(ang, level) * dot(level, back) * self.trick.mix end
	return rate * b.damp - (self.lean - lean) * b.stiff
end

return Physics
