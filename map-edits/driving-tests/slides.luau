-- How accurately does a vehicle slide? Drifts on asphalt, dirt and sand, held at different stick positions, swung from
-- side to side, let go, plus the slides nobody asked for (gas or brakes in a corner).
--   lune run slides.luau Resortera              every test
--   lune run slides.luau RazerXP hold dirt      one test, one surface
--   lune run slides.luau RazerXP all dirt full  the same with garage upgrades: motor turbo tires lift nitro (Chuy's; nitro1 to 3) full
--   lune run slides.luau RazerXP path dirt      the path as numbers (time x z heading slide speed steer), to draw it
-- "help" = how much of the time the hidden push against a spin had to work (the tires should do it alone: 0%)
local process = require("@lune/process")
local Sim = require("./sim")
local key, only, onlySurface, upgrades = process.args[1] or "Resortera", process.args[2], process.args[3], process.args[4] or ""
if onlySurface == "all" then onlySurface = nil end
local dot, magnitude = vector.dot, vector.magnitude
local function deg(x) return math.deg(x) end
local function pr(...) print(string.format(...)) end
local DT = 1 / 60

-- a phone thumb held on an arrow, or resting part of the way: the same shaping as Controls.shape
local function shaper()
	local x = 0
	return function(target, dt, speed)
		local analog = math.abs(target) > 0 and math.abs(target) < 0.98
		local rate = target == 0 and 7 or (6 - 2.5 * math.clamp(speed / 110, 0, 1))
		if x * target < 0 then rate = 9 end
		if analog then rate = 11 end
		if x < target then x = math.min(target, x + rate * dt) else x = math.max(target, x - rate * dt) end
		return x
	end
end
-- a leaning motorcycle is measured along the ground
local function axes(v)
	if not v.spec.bike then return v.right, v.up end
	return vector.normalize(vector.cross(vector.create(0, 1, 0), v.back)), vector.create(0, 1, 0)
end
-- how far the tail is out: angle between where the car points and where its rear axle goes, + = sliding through a right
-- turn (0 for a car that just rolls around a corner). `at` = place along the car: nil = rear axle, else the center of mass
local function slide(v, at)
	local s = v.sim
	local right, up = axes(v)
	local off = up * (s.com.y) + v.back * (at and s.com.z or s.zr)
	local vc = v.vel + vector.cross(v.ang, off)
	local f, r = -dot(vc, v.back), dot(vc, right)
	if magnitude(vc) < 4 or f < -2 then return 0 end
	return deg(math.atan2(-r, f))
end
local function yawRate(v) return -dot(v.ang, select(2, axes(v))) end
-- what the garage can do to it (SpeedingVibesGarage)
local LIFT = { Toro = 0.4, Pony = 0.4, Resortera = 0.5, Raptor = 1, MamalonaUsada = 1, RazerXP = 0.6, Razer = 0.6, Canam = 0.6, Arenero = 0.6, Cuatrimoto = 0.5 }
local attr, nitro = nil, nil
do
	local a = Sim.Layouts[key].attr
	local full = upgrades == "full"
	local more = {}
	if full or upgrades == "motor" then more.MaxSpeed = math.floor(a.MaxSpeed * 1.33 + 0.5) end
	if full or upgrades == "turbo" then more.Accel = a.Accel * 1.55 end
	-- (the motorcycle takes no tires and no lift)
	if LIFT[key] then
		if full or upgrades == "tires" then more.Grip = 1.22 end
		if full or upgrades == "lift" then more.BaseRideHeight, more.RideHeight = a.RideHeight, a.RideHeight + LIFT[key] end
	end
	-- (nitro = Chuy's, the strongest; nitro1 = the one it comes with)
	local level = string.match(upgrades, "^nitro(%d?)$")
	nitro = level and Sim.Specs.bottle(key, tonumber(level) or 4) or nil
	attr = more
end
local function start(surface, speed, world)
	local v = Sim.vehicle(key, attr, world or Sim.worlds.flat(surface), { speed = speed })
	for _ = 1, 45 do Sim.frame(v, DT, { gas = math.clamp((speed - Sim.speed(v)) * 0.5, 0, 1) }) end
	v.sim.guarded = 0
	return v
end
-- runs a plan: function(t) -> stick, gas, hand, brake ; returns a list of samples
local function run(v, seconds, plan, dt)
	dt = dt or DT
	local st, out, t = shaper(), {}, 0
	while t < seconds - 1e-6 do
		local stick, gas, hand, brake = plan(t)
		local d = type(dt) == "function" and dt() or dt
		Sim.frame(v, d, { steer = st(stick, d, magnitude(v.vel)), gas = gas or 0, hand = hand or 0, brake = brake or 0, assist = 1,
			nitro = nitro ~= nil, nitroPower = nitro and nitro.power, nitroAccel = nitro and nitro.accel, nitroPush = nitro and nitro.push })
		t += d
		table.insert(out, { t = t, x = v.pos.x, z = v.pos.z, yaw = Sim.yaw(v), b = slide(v), car = slide(v, true), v = magnitude(v.vel), r = yawRate(v), st = deg(v.sim.steer), up = v.up.y, roll = Sim.roll(v),
			rim = v.sim.wheels[#v.sim.wheels].omega * v.sim.wheels[#v.sim.wheels].radius, rpm = v.sim.engine / v.sim.redline })
	end
	return out
end
local function stats(list, a, b, f)
	local s, n, lo, hi = 0, 0, math.huge, -math.huge
	for _, p in list do if p.t > a and p.t <= b then local x = f(p) s += x n += 1 lo = math.min(lo, x) hi = math.max(hi, x) end end
	local m = s / math.max(n, 1)
	local d = 0
	for _, p in list do if p.t > a and p.t <= b then d += (f(p) - m) ^ 2 end end
	return m, math.sqrt(d / math.max(n, 1)), lo, hi
end
local function top() return Sim.vehicle(key, nil, Sim.worlds.flat()).spec.maxSpeed end
local function help(v, seconds) return (v.sim.guarded or 0) / seconds * 100 end
local tests = {}

function tests.hold(surface)
	-- gas + DERRAPE with the stick held at different places: does the angle follow the stick and stay there?
	for _, from in { 0.45, 0.8 } do
		for _, stick in { 1, 0.6, 0.3 } do
			local sp = top() * from
			local v = start(surface, sp)
			local p = run(v, 6, function() return stick, 1, 1 end)
			local m, sd = stats(p, 2, 6, function(q) return q.b end)
			local peak, rise = 0, nil
			for _, q in p do peak = math.max(peak, q.b) if not rise and q.b > m * 0.8 then rise = q.t end end
			local v3 = stats(p, 2.5, 3.5, function(q) return q.v end)
			local v6 = stats(p, 5.5, 6, function(q) return q.v end)
			local r = stats(p, 2, 6, function(q) return q.r end)
			local vm = stats(p, 2, 6, function(q) return q.v end)
			pr("  hold %-8s from %2.0f stick %.1f: slide %3.0f deg +-%2.0f (peak %2.0f, there in %.2f s), whole car %2.0f | speed %2.0f -> %2.0f | turn %.2f rad/s, circle %3.0f studs | rim %.0f rpm %.2f roll %.0f help %.0f%%",
				surface, sp, stick, m, sd, peak, rise or -1, stats(p, 2, 6, function(q) return q.car end), v3, v6, r, 2 * vm / math.max(math.abs(r), 0.01), stats(p, 2, 6, function(q) return q.rim end), stats(p, 2, 6, function(q) return q.rpm end), stats(p, 2, 6, function(q) return q.roll end), help(v, 6))
		end
	end
end

function tests.flick(surface)
	local sp = top() * 0.7
	local v = start(surface, sp)
	local p = run(v, 9, function(t) return (t < 2.5 and 1) or (t < 5 and -1) or (t < 7.5 and 1) or 0, 1, t < 7.5 and 1 or 0 end)
	local s = ""
	for i, q in p do if i % 15 == 0 then s ..= string.format(" %.0f", q.b) end end
	-- time from the swing of the stick to 80% of the other angle
	local function cross(a, target) for _, q in p do if q.t > a and q.b * math.sign(target) > math.abs(target) then return q.t - a end end return -1 end
	local m1 = stats(p, 1.5, 2.5, function(q) return q.b end)
	local m2 = stats(p, 4, 5, function(q) return q.b end)
	local _, _, lo = stats(p, 2.5, 5, function(q) return q.b end)
	pr("  flick %-8s from %2.0f: %.0f deg right, %.0f deg left (most %.0f), swing takes %.2f s and %.2f s back, speed at the end %.0f, help %.0f%% | every 1/4 s:%s", surface, sp, m1, m2, lo, cross(2.5, m2 * 0.8), cross(5, m1 * 0.8), p[#p].v, help(v, 9), s)
end

function tests.follow(surface)
	-- the stick moves slowly to one side and back, then to the other: how far off is the slide from what the stick asks?
	local v = start(surface, top() * 0.7)
	local st, worst, sum, n = nil, 0, 0, 0
	local s = ""
	for i = 1, 60 * 10 do
		local t = i * DT
		local stick = math.sin(t / 8 * 2 * math.pi - math.pi / 6) * math.min(1, t)      -- one full wave takes 8 s
		Sim.frame(v, DT, { steer = stick, gas = 1, hand = 1, assist = 1 })
		local sheet, p = v.spec.slide, v.sim.pilot
		if t > 2 then
			local b = slide(v)
			local want = (sheet and stick * (sheet.angle + (sheet.angleLoose - sheet.angle) * p.loose)) or stick * v.spec.drift.angle
			worst = math.max(worst, math.abs(b - want)) sum += math.abs(b - want) n += 1
			if i % 60 == 0 then s ..= string.format(" %.0f/%.0f", b, want) end
		end
	end
	pr("  follow %-8s: slide is %.1f deg off on average, %.0f at most, help %.0f%% | slide/asked each second:%s", surface, sum / n, worst, help(v, 10), s)
end

function tests.hills(surface)
	-- drifting where it isn't level: across a slope, up and down it, and over rough ground
	local worlds = {
		{ "slope 12%", function(x, z) return x * 0.12, surface end },
		{ "waves", function(x, z) return 1.2 * math.sin(x / 14) * math.sin(z / 17), surface end },
		{ "rough", function(x, z) return 0.25 * math.sin(x / 2.3) * math.sin(z / 2.9), surface end },
	}
	for _, w in worlds do
		local v = start(surface, top() * 0.7, w[2])
		local p = run(v, 8, function(t) return t < 4 and 1 or -1, 1, 1 end)
		local m1, sd1 = stats(p, 1.5, 4, function(q) return q.b end)
		local m2, sd2 = stats(p, 5.5, 8, function(q) return q.b end)
		local _, _, lo, hi = stats(p, 0, 8, function(q) return q.b end)
		local _, _, _, up = stats(p, 0, 8, function(q) return -q.up end)
		pr("  hills %-8s %-9s: %.0f deg +-%.0f right, %.0f +-%.0f left (between %.0f and %.0f), speed %.0f, most tilted up=%.2f, help %.0f%%", surface, w[1], m1, sd1, m2, sd2, lo, hi, p[#p].v, -up, help(v, 8))
	end
end

function tests.edge(surface)
	-- drifting from the road onto dirt or sand and back
	if surface == "asphalt" then return end
	local v = start("asphalt", top() * 0.7, function(x, z) return 0, (math.floor(z / 60) % 2 == 0) and "asphalt" or surface end)
	local p = run(v, 8, function(t) return t < 4 and 1 or -1, 1, 1 end)
	local m1, sd1 = stats(p, 1.5, 4, function(q) return q.b end)
	local m2, sd2 = stats(p, 5.5, 8, function(q) return q.b end)
	local _, _, lo, hi = stats(p, 0, 8, function(q) return q.b end)
	pr("  edge asphalt/%-5s: %.0f deg +-%.0f right, %.0f +-%.0f left (between %.0f and %.0f), speed %.0f, help %.0f%%", surface, m1, sd1, m2, sd2, lo, hi, p[#p].v, help(v, 8))
end

function tests.exit(surface)
	-- letting go of the slide: only DERRAPE (still steering), DERRAPE and the stick, everything
	for _, how in { "button", "button+stick", "all" } do
		local sp = top() * 0.7
		local v = start(surface, sp)
		local p = run(v, 5, function(t)
			if t < 2 then return 1, 1, 1 end
			return how == "button" and 1 or 0, how == "all" and 0 or 1, 0
		end)
		local b0 = stats(p, 1.7, 2, function(q) return q.b end)
		local done, back = nil, 0
		local rest = stats(p, 4, 5, function(q) return q.b end)      -- on the gas alone in loose ground a small slide stays
		for _, q in p do
			if q.t > 2 then
				if how ~= "button" then back = math.min(back, q.b) end
				if math.abs(q.b - rest) > 6 then done = nil elseif not done then done = q.t - 2 end
			end
		end
		local h2, h5 = p[120].yaw, p[#p].yaw
		pr("  exit %-8s let go of %-12s: from %.0f to %.0f deg in %.2f s, swings %.0f deg the other way, speed %.0f -> %.0f, still turns %.0f deg", surface, how, b0, rest, done or -1, -back, p[120].v, p[#p].v, deg(h2 - h5) % 360)
	end
end

function tests.tap(surface)
	-- short pull of the handbrake into a corner, with and without gas
	for _, gas in { 0, 1 } do
		local sp = math.min(55, top() * 0.75)
		local v = start(surface, sp)
		local p = run(v, 3, function(t) return t < 1.3 and 1 or 0, (gas == 1 or t > 0.9) and 1 or 0, (t > 0.1 and t < 0.7) and 1 or 0 end)
		local peak, t90 = 0, nil
		for _, q in p do peak = math.max(peak, math.abs(q.b)) if not t90 and p[1].yaw - q.yaw > math.pi / 2 then t90 = q.t end end
		pr("  tap  %-8s from %2.0f, 0.6 s of DERRAPE %s gas: slide up to %.0f deg, turned %.0f deg (90 after %s), speed after %.0f", surface, sp, gas == 1 and "with" or "no", peak, deg(p[1].yaw - p[#p].yaw), t90 and string.format("%.2f s", t90) or "-", p[#p].v)
	end
end

function tests.power(surface)
	-- no handbrake: gas in the middle of a corner, lifting off, braking
	for _, sp in { 26, top() * 0.6 } do
		local v = start(surface, sp)
		local p = run(v, 4, function(t) return 1, t < 0.6 and 0.25 or 1 end)
		local m = stats(p, 1.2, 3, function(q) return q.b end)
		local _, _, lo, hi = stats(p, 0, 4, function(q) return q.b end)
		pr("  gas in a corner %-8s @%2.0f: slide %.0f deg (between %.0f and %.0f), speed after %.0f, turn %.2f rad/s", surface, sp, m, lo, hi, p[#p].v, stats(p, 1.2, 3, function(q) return q.r end))
	end
	local sp = top() * 0.85
	for _, what in { "lift", "brake" } do
		local v = start(surface, sp)
		local p = run(v, 3, function(t) if t < 0.8 then return 1, 0.7 end return 1, 0, 0, what == "brake" and 1 or 0 end)
		local _, _, lo, hi = stats(p, 0, 3, function(q) return q.v > 6 and q.b or 0 end)
		pr("  %s in a corner %-8s @%2.0f: slide between %.0f and %.0f deg", what, surface, sp, lo, hi)
	end
end

function tests.turn(surface)
	-- no DERRAPE, on ground where the tail steps out by itself: more stick always has to turn more, also with little gas
	if surface == "asphalt" then return end
	for _, gas in { 0.35, 0.65, 1 } do
		local out, most, bad = {}, 0, false
		for _, stick in { 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1 } do
			local v = start(surface, top() * 0.5)
			local r = deg(stats(run(v, 3.3, function() return stick, gas end), 1.5, 3.3, function(q) return q.r end))
			bad = bad or r < most * 0.9
			most = math.max(most, r)
			table.insert(out, string.format("%.0f", r))
		end
		pr("  turn %-8s gas %.2f, stick from 0.3 to 1: %s deg/s %s", surface, gas, table.concat(out, " "), bad and "!!! LESS WITH MORE STICK" or "ok")
	end
end

function tests.slalom(surface)
	local sp = math.min(top() * 0.8, 75)
	local v = start(surface, sp)
	local p = run(v, 8, function(t) return math.floor((t + 0.25) / 0.5) % 2 == 0 and 1 or -1, math.clamp((sp - Sim.speed(v)) * 0.5, 0, 1) end)
	local _, _, lo, hi = stats(p, 0, 8, function(q) return q.b end)
	local _, _, _, up = stats(p, 0, 8, function(q) return -q.up end)
	pr("  slalom %-8s @%2.0f: slide between %.0f and %.0f deg, most tilted up=%.2f, speed after %.0f", surface, sp, lo, hi, -up, p[#p].v)
end

function tests.donut(surface)
	local v = Sim.vehicle(key, attr, Sim.worlds.flat(surface))
	local p = run(v, 9, function() return 1, 1, 1 end)
	local _, _, x0, x1 = stats(p, 4, 9, function(q) return q.x end)
	local _, _, z0, z1 = stats(p, 4, 9, function(q) return q.z end)
	pr("  donut %-8s from standing: turn %.2f rad/s, speed %.0f, slide %.0f deg +-%.0f, %.0f x %.0f studs", surface, stats(p, 4, 9, function(q) return q.r end), stats(p, 4, 9, function(q) return q.v end),
		stats(p, 4, 9, function(q) return q.b end), select(2, stats(p, 4, 9, function(q) return q.b end)), x1 - x0, z1 - z0)
end

function tests.fps(surface)
	-- the same drift at different frame rates has to end in the same place
	local out = {}
	math.randomseed(7)
	for _, fps in { 15, 20, 30, 60, 120, 0 } do
		local v = start(surface, top() * 0.7)
		local x, z, yaw = v.pos.x, v.pos.z, Sim.yaw(v)
		local dt = fps == 0 and function() return 0.008 + math.random() * 0.05 end or 1 / fps
		local p = run(v, 4, function(t) return t < 2 and 1 or -0.7, 1, 1 end, dt)
		local m = stats(p, 1.2, 2, function(q) return q.b end)
		local _, _, lo, hi = stats(p, 0, 4, function(q) return q.b end)
		table.insert(out, string.format("%s %.0f deg (%.0f..%.0f) at %.0f,%.0f v%.0f", fps == 0 and "uneven" or fps, m, lo, hi, v.pos.x - x, v.pos.z - z, magnitude(v.vel)))
	end
	pr("  frame rates %-8s: %s", surface, table.concat(out, " | "))
end

function tests.monkey(surface)
	-- somebody mashing the buttons for four minutes: it must never spin around, roll over or go wild
	local worst, spins, n, tilt, helped = 0, 0, 0, 1, 0
	math.randomseed(11)
	for _ = 1, 8 do
		local v = start(surface, top() * 0.6)
		local st, next, stick, gas, hand, brake = shaper(), 0, 0, 1, 0, 0
		for i = 1, 60 * 30 do
			local t = i * DT
			if t > next then
				next = t + 0.15 + math.random() * 1.2
				stick = ({ -1, -0.6, 0, 0.5, 1 })[math.random(1, 5)] gas = math.random() < 0.8 and 1 or 0 hand = math.random() < 0.45 and 1 or 0 brake = math.random() < 0.12 and 1 or 0
			end
			Sim.frame(v, DT, { steer = st(stick, DT, magnitude(v.vel)), gas = gas, hand = hand, brake = brake, assist = 1 })
			local b, sp = math.abs(slide(v)), magnitude(v.vel)
			assert(b == b, "not a number")
			tilt = math.min(tilt, v.up.y)
			if sp > 14 and Sim.speed(v) > -2 then worst = math.max(worst, b) n += 1 if b > 75 then spins += 1 end end
		end
		helped += help(v, 30) / 8
	end
	pr("  mashing %-8s: worst slide %.0f deg above walking speed, %.1f%% of the time past 75, most tilted up=%.2f, help %.1f%%", surface, worst, spins / math.max(n, 1) * 100, tilt, helped)
end

function tests.path(surface)
	local v = start(surface, top() * 0.7)
	local p = run(v, 9, function(t) return (t < 3 and 1) or (t < 5.5 and -1) or (t < 7 and 0.5) or 0, 1, t < 7 and 1 or 0 end)
	for i, q in p do if i % 3 == 0 then print(string.format("P %.2f %.2f %.2f %.4f %.1f %.1f %.1f %.1f", q.t, q.x, q.z, q.yaw, q.b, q.v, q.st, q.rim)) end end
end

pr("==== %s %s", key, upgrades)
for _, t in { "hold", "follow", "flick", "exit", "tap", "power", "turn", "slalom", "donut", "hills", "edge", "fps", "monkey" } do
	if not only or only == t or only == "all" then
		for _, surface in { "asphalt", "dirt", "sand" } do
			if not onlySurface or onlySurface == surface then tests[t](surface) end
		end
	end
end
if only == "path" then tests.path(onlySurface or "asphalt") end
