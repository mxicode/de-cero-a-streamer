-- The horse's jump, without Roblox: how high and how far, does it land on its feet, and does the button do only what it should?
--   lune run jump.luau        -> a table and "RESULT: OK"
local Sim = require("./sim")
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end end

-- the ground: flat, a wall across the way (`fence` studs high), a ramp of `deg` degrees and `long` studs, bumps
local function ground(c)
	return function(x, z)
		local y = 0
		if c.fence and z < -60 and z > -61.5 then y = c.fence end
		if c.deg and z < -40 and z > -40 - c.long then y = -(z + 40) * math.tan(math.rad(c.deg)) end
		if c.bumps then y = 0.35 * math.sin(z * 0.5) * math.sin(x * 0.31 + z * 0.13) end
		if c.hill then y = -z * math.tan(math.rad(c.hill)) end
		return y, c.surface or "asphalt"
	end
end
-- press = { { from, to }, ... } seconds the button is held
local function ride(c)
	local v = Sim.vehicle("Caballo", c.attr, ground(c), { speed = c.speed, look = c.look })
	local dt = 1 / (c.fps or 60)
	local base = v.pos.y
	local r = { jumps = {}, highest = 0, low = 1, tip = 0, side = 0, after = 0 }
	local flying, start
	for i = 1, math.floor((c.time or 5) / dt) do
		local t = i * dt
		local held = false
		for _, p in c.press or {} do if t >= p[1] and t < p[2] then held = true end end
		Sim.frame(v, dt, { gas = c.gas or math.clamp((c.speed - Sim.speed(v)) * 0.5, 0, 1), brake = c.brake or 0, trick = held, steer = c.steer or 0, nitro = c.nitro })
		local up = v.sim.grounded == 0
		if up and not flying then flying, start = t, v.pos end
		if up then r.tip = math.max(r.tip, math.abs(Sim.pitch(v))) end
		if not up and flying then
			local air = t - flying
			if air > 0.12 then table.insert(r.jumps, { at = flying, air = air, far = vector.magnitude(v.pos - start) }) end
			flying = nil
		end
		r.highest = math.max(r.highest, v.pos.y - base)
		r.low = math.min(r.low, v.up.y)
		r.side = math.max(r.side, math.abs(v.pos.x))
	end
	r.count, r.speed, r.scrape = v.sim.leap.count, Sim.speed(v), v.scrape
	return r
end
local function show(name, r)
	local first = r.jumps[1]
	print(string.format("%-34s jumps %d  highest %.1f  first %.2f s in the air, %.0f studs far  nose %2.0f deg  upright %.2f  sideways %.1f  speed after %.0f  touched the ground %.1f",
		name, r.count, r.highest, first and first.air or 0, first and first.far or 0, r.tip, r.low, r.side, r.speed, r.scrape))
	return r
end
local ONE = { { 1, 1.15 } }
for _, v in { 12, 24, 36, 48, 64 } do
	local r = show("at " .. v, ride({ speed = v, press = ONE, attr = v > 48 and { MaxSpeed = 64 } or nil }))
	check(r.count == 1 and #r.jumps == 1, "one press, one jump")
	check(r.highest > 3.3 and r.highest < 4.6, "height")
	check(r.jumps[1] and r.jumps[1].air > 0.75 and r.jumps[1].air < 1.05, "time in the air")
	check(r.low > 0.8 and r.scrape < 1 and r.speed > v - 4, "lands on its feet and runs on")
end
for _, fps in { 15, 30, 120 } do
	local r = show("at 36, " .. fps .. " frames a second", ride({ speed = 36, press = ONE, fps = fps }))
	check(r.count == 1 and r.highest > 3.2 and r.highest < 4.8 and r.low > 0.8, "the same at any frame rate")
end
local r = show("button held for 4 s", ride({ speed = 36, press = { { 1, 5 } } }))
check(r.count == 1, "holding it is one jump")
r = show("pressed again just before landing", ride({ speed = 36, press = { { 1, 1.1 }, { 1.75, 1.85 } } }))
check(r.count == 1 or r.count == 2, "early press")
r = show("pressed like mad (10 times a second)", ride({ speed = 36, time = 9, press = (function() local p = {} for i = 0, 70 do table.insert(p, { 1 + i * 0.1, 1.05 + i * 0.1 }) end return p end)() }))
check(r.count >= 5 and r.count <= 7, "jump after jump, with a breath in between")
r = show("standing", ride({ speed = 0, press = ONE }))
check(r.count == 0 and r.highest < 0.1, "standing it does not jump")
r = show("walking (6)", ride({ speed = 6, press = ONE }))
check(r.count == 0, "walking it does not jump")
r = show("in a turn", ride({ speed = 30, press = ONE, steer = 0.6 }))
check(r.count == 1 and r.low > 0.8, "jumps in a turn")
r = show("braking", ride({ speed = 40, press = ONE, gas = 0, time = 2 }))
check(r.count == 1 and r.low > 0.8, "jumps off the gas")
for _, f in { 1.5, 2.5, 3.2 } do
	-- off in time for the wall at 60 studs
	local at = (60 - 14) / 36
	r = show(string.format("over a wall of %.1f", f), ride({ speed = 36, fence = f, press = { { at, at + 0.1 } }, time = 4 }))
	check(r.count == 1 and r.low > 0.8 and r.speed > 30 and r.scrape < 1, "clears it")
end
r = show("off a ramp (15 deg, 16 long)", ride({ speed = 44, deg = 15, long = 16, press = { { (40 + 14) / 44, (40 + 14) / 44 + 0.1 } } }))
check(r.count == 1 and r.low > 0.6 and r.highest < 13, "jump and ramp together")
r = show("uphill 20 deg", ride({ speed = 30, hill = 20, press = ONE, time = 3, look = "wild", surface = "dirt" }))
check(r.count <= 1 and r.low > 0.6, "uphill")
r = show("over bumps", ride({ speed = 36, bumps = true, press = ONE, surface = "dirt" }))
check(r.count == 1 and r.low > 0.75, "over bumps")
-- the motorcycle keeps its own button
local m = Sim.vehicle("Moto", nil, Sim.worlds.flat(), { speed = 30 })
for i = 1, 60 do Sim.frame(m, 1 / 60, { gas = 1, trick = true }) end
check(m.sim.leap.count == 0 and Sim.pitch(m) > 20, "the motorcycle still goes on its back wheel")
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
