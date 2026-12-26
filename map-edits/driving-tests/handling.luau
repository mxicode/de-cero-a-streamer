-- Dynamic handling checks: step steer, release, slalom, handbrake turn, donut, curbs, ramps, hill hold, frame rates
local process = require("@lune/process")
local Sim = require("./sim")
local keys = process.args[1] and process.args[1] ~= "all" and { process.args[1] } or Sim.Layouts.order
local only = process.args[2]
local DT = 1 / 60
local function deg(x) return math.deg(x) end
local function pr(...) print(string.format(...)) end
local dot, magnitude = vector.dot, vector.magnitude

-- a phone thumb: the steering input the game builds from a held button
local function shaper()
	local x = 0
	return function(target, dt, speed)
		local rate = target == 0 and 7 or (6 - 2.5 * math.clamp(speed / 110, 0, 1))
		if x * target < 0 then rate = 9 end
		if x < target then x = math.min(target, x + rate * dt) else x = math.max(target, x - rate * dt) end
		return x
	end
end
local function cruise(v, sp) return math.clamp((sp - Sim.speed(v)) * 0.5, 0, 1) end
local tests = {}

function tests.step(key)
	for _, frac in { 0.5, 0.95 } do
		local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 1 })
		local sp = v.spec.maxSpeed * frac
		v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = sp })
		for i = 1, 60 do Sim.frame(v, DT, { gas = cruise(v, sp) }) end
		local st = shaper()
		local peak, t90, ss, betaMax, y0 = 0, nil, 0, 0, Sim.yaw(v)
		local hist = {}
		for i = 1, 90 do
			Sim.frame(v, DT, { gas = cruise(v, sp), steer = st(1, DT, sp) })
			local r = -dot(v.ang, v.up)
			hist[i] = r peak = math.max(peak, r) betaMax = math.max(betaMax, math.abs(v.sim.beta))
		end
		for i = 70, 90 do ss += hist[i] / 21 end
		for i = 1, 90 do if hist[i] > 0.9 * ss then t90 = i * DT break end end
		-- release: how long until it runs straight, does it wag its tail?
		local settle, swing, dirY = nil, 0, Sim.yaw(v)
		for i = 1, 120 do
			Sim.frame(v, DT, { gas = cruise(v, sp), steer = st(0, DT, sp) })
			local r = -dot(v.ang, v.up)
			swing = math.min(swing, r)
			if math.abs(r) > 0.06 then settle = i * DT end
		end
		pr("  step @%.0f: yaw rate %.2f rad/s (peak %.2f, +%.0f%%) reached 90%% in %.2f s, slide max %.1f deg | release: straight after %.2f s, swing back %.2f, lost speed %.0f", sp, ss, peak, (peak / ss - 1) * 100, t90 or -1, deg(betaMax), settle or 0, swing, sp - Sim.speed(v))
	end
end

function tests.slalom(key)
	local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 1 })
	local sp = math.min(v.spec.maxSpeed * 0.8, 75)
	v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = sp })
	local st = shaper()
	local bmax, rollmax, xmax, xmin = 0, 0, 0, 0
	for i = 1, 60 * 8 do
		local phase = math.floor(i / 30) % 2 == 0 and 1 or -1
		if i < 15 then phase = 1 end
		Sim.frame(v, DT, { gas = cruise(v, sp), steer = st(phase, DT, sp) })
		bmax = math.max(bmax, math.abs(v.sim.beta)) rollmax = math.max(rollmax, math.abs(Sim.roll(v)))
		xmax = math.max(xmax, v.pos.x) xmin = math.min(xmin, v.pos.x)
	end
	pr("  slalom @%.0f (0.5 s each side): slide max %.1f deg, roll max %.1f deg, up %.2f, ends at %.0f studs/s heading %.0f deg", sp, deg(bmax), rollmax, v.up.y, magnitude(v.vel), deg(Sim.yaw(v)))
end

function tests.handbrake(key)
	local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 55 })
	if v.spec.maxSpeed < 60 then v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 42 }) end
	local st = shaper()
	local bmax, y90, spun = 0, nil, 0
	local s = ""
	for i = 1, 60 * 2.6 do
		local t = i * DT
		local inp = { steer = st(t < 1.1 and 1 or 0, DT, 50), hand = (t > 0.15 and t < 0.75) and 1 or 0, gas = t > 0.75 and 1 or 0 }
		Sim.frame(v, DT, inp)
		bmax = math.max(bmax, math.abs(v.sim.beta))
		if not y90 and Sim.yaw(v) < -math.pi / 2 then y90 = t end
		if i % 20 == 0 then s ..= string.format(" %.0f/%.0f", -deg(Sim.yaw(v)), deg(v.sim.beta)) end
	end
	pr("  handbrake turn: 90 deg after %s s, slide max %.0f deg, final heading %.0f, speed %.0f | heading/slide every 1/3 s:%s", y90 and string.format("%.2f", y90) or "-", deg(bmax), -deg(Sim.yaw(v)), Sim.speed(v), s)
end

function tests.donut(key)
	local v = Sim.vehicle(key, nil, Sim.worlds.flat("concrete"))
	local st = shaper()
	local turned, minR, sumS, sumR, n, slip = 0, 1e9, 0, 0, 0, 0
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for i = 1, 60 * 9 do
		local t = i * DT
		Sim.frame(v, DT, { steer = st(1, DT, 10), gas = 1, hand = 1 })
		local r = -dot(v.ang, v.up)
		if t > 3 then
			sumR += r sumS += magnitude(v.vel) n += 1 slip += math.abs(v.sim.beta)
			x0 = math.min(x0, v.pos.x) x1 = math.max(x1, v.pos.x) z0 = math.min(z0, v.pos.z) z1 = math.max(z1, v.pos.z)
		end
	end
	pr("  donut (gas + handbrake + steer): yaw %.2f rad/s, speed %.0f, slide %.0f deg, area %.0f x %.0f, up %.2f", sumR / n, sumS / n, deg(slip / n), x1 - x0, z1 - z0, v.up.y)
end

function tests.drift(key)
	-- hold the slide button with the gas: right for 3 s, then swing it to the left for 3 s, then let go
	local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 1 })
	local sp = math.min(60, v.spec.maxSpeed * 0.8)
	v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = sp })
	local st = shaper()
	local s = ""
	local b1, b2, n1, n2, bmax = 0, 0, 0, 0, 0
	for i = 1, 60 * 8 do
		local t = i * DT
		local dir = t < 3 and 1 or (t < 6 and -1 or 0)
		Sim.frame(v, DT, { steer = st(dir, DT, 60), hand = t < 6 and 1 or 0, gas = 1 })
		if t > 1.5 and t < 3 then b1 += v.sim.beta n1 += 1 end
		if t > 4.5 and t < 6 then b2 += v.sim.beta n2 += 1 end
		bmax = math.max(bmax, math.abs(v.sim.beta))
		if i % 30 == 0 then s ..= string.format(" %.0f/%.0f", deg(v.sim.beta), magnitude(v.vel)) end
	end
	pr("  drift from %.0f: holds %.0f deg right, then %.0f deg left, max %.0f, exit slide %.1f deg | slide/speed every 0.5 s:%s", sp, deg(b1 / n1), deg(b2 / n2), deg(bmax), deg(v.sim.beta), s)
end

function tests.powerslide(key)
	-- full gas in the middle of a slow corner, no handbrake
	local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 28 })
	local st = shaper()
	local bmax = 0
	for i = 1, 60 * 4 do
		Sim.frame(v, DT, { steer = st(1, DT, 30), gas = i > 40 and 1 or 0.2 })
		bmax = math.max(bmax, math.abs(v.sim.beta))
	end
	pr("  full gas in a slow corner: slide max %.1f deg, speed after %.0f, tcs %s", deg(bmax), Sim.speed(v), tostring(v.sim.tcs))
end

function tests.curb(key)
	for _, c in { { 0.6, 30 }, { 0.6, 60 }, { 1.0, 40 } } do
		local world = function(x, z) if z < -60 and z > -90 then return c[1], "concrete" end return 0, "asphalt" end
		local v = Sim.vehicle(key, nil, world, { speed = c[2] })
		local amax, pmax, air, vy, lastV = 0, 0, 0, 0, v.vel.y
		local minUp, scr = 1, 0
		for i = 1, 60 * 5 do
			Sim.frame(v, DT, { gas = cruise(v, c[2]) })
			amax = math.max(amax, math.abs(v.vel.y - lastV) / DT) lastV = v.vel.y
			pmax = math.max(pmax, math.abs(Sim.pitch(v))) if v.sim.grounded == 0 then air += DT end
			minUp = math.min(minUp, v.up.y) vy = math.max(vy, v.vel.y) scr = math.max(scr, v.scrape)
		end
		pr("  curb %.1f @%d: peak vertical accel %.0f, max rise speed %.1f, pitch %.1f deg, all wheels off %.2f s, speed after %.0f, sideways %.1f, scrape %.1f", c[1], c[2], amax, vy, pmax, air, Sim.speed(v), v.pos.x, scr)
	end
end

function tests.ramp(key)
	-- the map's standard jump: 10 deg up, flat gap, 11.6 deg landing ramp
	local function world(x, z)
		local d = -z
		local y = 0
		if d > 100 and d <= 130 then y = (d - 100) * 0.178 end
		if d > 148 and d <= 174 then y = math.max(y, 5.3 - (d - 148) * 0.204) end
		return y, "dirt"
	end
	for _, f in { 0.6, 1.0 } do
		local v = Sim.vehicle(key, nil, world, { speed = 1 })
		local sp = v.spec.maxSpeed * f
		v = Sim.vehicle(key, nil, world, { speed = sp })
		local air, seatAir, best, scr, minUp, bounce, pm = 0, 0, 0, 0, 1, 0, 0
		for i = 1, 60 * 6 do
			Sim.frame(v, DT, { gas = cruise(v, sp) })
			if v.sim.grounded == 0 then air += DT best = math.max(best, air) else air = 0 end
			minUp = math.min(minUp, v.up.y) scr = math.max(scr, v.scrape)
			if v.sim.grounded == 0 then pm = math.max(pm, math.abs(Sim.pitch(v))) end
		end
		pr("  jump @%.0f: longest flight %.2f s, worst tilt up=%.2f, pitch in air %.0f deg, body hit %.1f, speed after %.0f, sideways %.1f", sp, best, minUp, pm, scr, Sim.speed(v), v.pos.x)
	end
end

function tests.hill(key)
	local function world(x, z) return -z * 0.25, "asphalt" end
	local v = Sim.vehicle(key, nil, world)
	for i = 1, 60 do Sim.frame(v, DT, { hand = 1 }) end
	for i = 1, 60 do Sim.frame(v, DT, {}) end
	local z0 = v.pos.z
	for i = 1, 300 do Sim.frame(v, DT, {}) end
	local slip = v.pos.z - z0
	for i = 1, 240 do Sim.frame(v, DT, { gas = 1 }) end
	pr("  parked on a 14 deg hill: moved %.3f studs in 5 s | climbs at %.0f studs/s after 4 s", slip, Sim.speed(v))
end

function tests.fps(key)
	local out = {}
	for _, fps in { 15, 20, 30, 60, 120, 0 } do
		local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = 50 })
		local st = shaper()
		local t, bad = 0, 0
		math.randomseed(5)
		while t < 5 do
			local dt = fps == 0 and (0.008 + math.random() * 0.05) or 1 / fps
			Sim.frame(v, dt, { gas = 0.7, steer = st((t > 1 and t < 2.2) and 1 or 0, dt, 50), brake = t > 4 and 0.6 or 0 })
			t += dt
		end
		table.insert(out, string.format("%s: (%.0f,%.0f) %.0f deg v%.0f", fps == 0 and "jitter" or fps .. "fps", v.pos.x, v.pos.z, -deg(Sim.yaw(v)), Sim.speed(v)))
	end
	pr("  same drive at different frame rates: %s", table.concat(out, " | "))
end

local list = { "step", "slalom", "handbrake", "donut", "drift", "powerslide", "curb", "ramp", "hill", "fps" }
for _, key in keys do
	print("==== " .. key)
	for _, t in list do if not only or only == t then tests[t](key) end end
end
