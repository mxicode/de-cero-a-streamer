-- The motorcycle's tricks, without Roblox: on the back wheel and turning over off a ramp.
--   lune run tricks.luau                 all of them; must end with RESULT: OK
--   lune run tricks.luau wheelie         one group (wheelie, flip, plain, nitro)
--   lune run tricks.luau trace wheelie [speed] [surface]                              one of them step by step
--   lune run tricks.luau trace flip [speed] [degrees|cliff] [length] [all] [deck]      all = the button held from the start
--   (nitro1 to nitro4 at the end of these: with the nitro of that level burning)
local process = require("@lune/process")
local Sim = require("./sim")
local dot, vec = vector.dot, vector.create
local args = process.args
local FPS = 60
local bad, n = {}, 0
local function check(ok, what) n += 1 if not ok then table.insert(bad, what) end end

-- the game asks Roblox where a flight ends (Drive); here the ground is a formula
local function landing(world, low)
	return function(pos, vel, g)
		local t = 0
		while t < 3 do
			t += 0.02
			local p = pos + vel * t - vec(0, 0.5 * g * t * t, 0)
			local h = world(p.x, p.z)
			if p.y + low <= h then
				local e = 0.2
				return t, vector.normalize(vec(-(world(p.x + e, p.z) - world(p.x - e, p.z)) / (2 * e), 1, -(world(p.x, p.z + e) - world(p.x, p.z - e)) / (2 * e)))
			end
		end
		return 3, vec(0, 1, 0)
	end
end
local function make(world, opts)
	local v = Sim.vehicle("Moto", opts and opts.attr, world, opts)
	v.sim.landing = landing(world, v.sim.groundY - v.sim.com.y)
	v.sim.clear = function(from, to)
		for k = 0, 1, 0.05 do
			local p = from + (to - from) * k
			if p.y < (world(p.x, p.z)) then return false end
		end
		return true
	end
	return v
end
-- the input of a frame, with the nitro of this level burning (nil: without)
local FULL = { MaxSpeed = math.floor(Sim.Specs.Stock.Moto.speed * 1.33 + 0.5), Accel = Sim.Specs.Stock.Moto.accel * 1.55 }
local function burning(input, level)
	local n = level and Sim.Specs.bottle("Moto", level)
	if n then input.nitro, input.nitroPower, input.nitroAccel, input.nitroPush = true, n.power, n.accel, n.push end
	return input
end
local function pitch(v) return math.deg(math.atan2(-v.back.y, v.up.y)) end
-- how far the rider's head is from the ground (about 5 studs above the chassis, 0.9 behind its middle)
local function headroom(v, world)
	local at = v.pos + v.up * 5 + v.back * 0.9
	return at.y - (world(at.x, at.z))
end

-- a ramp the vehicle takes going to -z: up `deg` degrees from z = 0, `long` studs, then a flat gap and a landing like it
-- (`deck`: after the ramp it goes on at that height, like a bridge)
local function ramp(deg, long, gap, down, deck)
	local k = math.tan(math.rad(deg))
	local top = k * long
	return function(x, z)
		local d = -z
		if d < 0 then return 0, "asphalt" end
		if d < long then return d * k, "wood" end
		if deck then return top, "asphalt" end
		if gap and d < long + gap then return 0, "asphalt" end
		if gap and down then
			local e = d - long - gap
			local kd = math.tan(math.rad(down))
			return math.max(0, top - e * kd), "wood"
		end
		return 0, "asphalt"
	end
end

local GROUPS = {}
function GROUPS.wheelie()
	for _, c in {
		{ name = "from a stop", speed = 0 }, { name = "20 km/h", speed = 20 }, { name = "45 km/h", speed = 45 },
		{ name = "on dirt", speed = 25, surface = "dirt" }, { name = "on sand", speed = 25, surface = "sand" }, { name = "on grass", speed = 25, surface = "grass" },
		{ name = "turning", speed = 25, steer = 0.6 }, { name = "turning on dirt", speed = 25, steer = 1, surface = "dirt" }, { name = "wiggling", speed = 30, wiggle = true },
		{ name = "every upgrade", speed = 40, attr = { MaxSpeed = 64, Accel = 40, Grip = 1.22, BaseRideHeight = 1, RideHeight = 1.7 } },
		{ name = "uphill 8 degrees", speed = 25, slope = 8 }, { name = "downhill 8 degrees", speed = 25, slope = -8 },
		{ name = "nitro 1 from a stop", speed = 0, boost = 1 }, { name = "nitro 1", speed = 40, boost = 1 }, { name = "nitro 3", speed = 40, boost = 3 }, { name = "Chuy's nitro", speed = 40, boost = 4 },
		{ name = "Chuy's, turning", speed = 40, boost = 4, steer = 0.6 }, { name = "Chuy's on dirt, wiggling", speed = 30, boost = 4, surface = "dirt", wiggle = true },
		{ name = "Chuy's on sand", speed = 25, boost = 4, surface = "sand" }, { name = "Chuy's, every upgrade", speed = 60, boost = 4, attr = FULL }, { name = "Chuy's, uphill 8 degrees", speed = 25, boost = 4, slope = 8 },
		{ name = "Chuy's, every upgrade, low waves", speed = 40, boost = 4, attr = FULL, waves = 0.2 }, { name = "Chuy's, 12 frames per second", speed = 40, boost = 4, fps = 12 },
		-- (higher waves than these, that fast, are jumps: it turns over off them, as it should)
		{ name = "waves", speed = 30, waves = 0.35 }, { name = "waves of earth", speed = 30, waves = 0.35, surface = "dirt" }, { name = "10 frames per second", speed = 25, fps = 12 }, { name = "120 frames per second", speed = 25, fps = 120 },
	} do
		local k = math.tan(math.rad(c.slope or 0))
		local world = function(x, z) return -z * k + (c.waves or 0) * math.sin(z / 6), c.surface or "asphalt" end
		local v = make(world, { speed = c.speed, attr = c.attr, look = c.surface and "wild" or "built" })
		local dt = 1 / (c.fps or FPS)
		local up, sum, count, lowest, highest, worstRoll, frontDown = nil, 0, 0, 90, -90, 0, 0
		local x0 = v.pos.x
		local grade = math.deg(math.atan(k))
		local spin = 0
		for i = 1, math.floor(5 / dt) do
			local t = i * dt
			local steer = c.steer or (c.wiggle and math.sin(t * 2.5) or 0)
			Sim.frame(v, dt, burning({ gas = 1, brake = 0, hand = 0, steer = t > 0.5 and steer or 0, trick = t > 0.3 }, t > 0.8 and c.boost or nil))
			local p = pitch(v) - grade
			if not up and p > 25 then up = t - 0.3 end
			if t > 1.6 then
				sum += p count += 1
				lowest, highest = math.min(lowest, p), math.max(highest, p)
				worstRoll = math.max(worstRoll, math.abs(Sim.roll(v)))
				if v.sim.fronts[1].contact then frontDown += 1 end
			end
			spin = math.max(spin, math.abs(v.sim.beta))
		end
		local road = v.sim.forward
		-- letting go: the front comes down softly
		local hardest, downAt = 0, nil
		for i = 1, math.floor(2 / dt) do
			local was = v.ang
			Sim.frame(v, dt, { gas = 0.5, brake = 0, hand = 0, steer = 0 })
			hardest = math.max(hardest, vector.magnitude(v.ang - was) / dt)
			if not downAt and v.sim.fronts[1].contact and math.abs(pitch(v) - grade) < 5 then downAt = i * dt end
		end
		print(string.format("  %-20s up after %s s, %2.0f degrees (%2.0f to %2.0f), leaning at most %2.0f, tail out %2.0f, front touches %d frames, %2.0f km/h; down %s s after letting go, side %.0f",
			c.name, up and string.format("%.2f", up) or "never", sum / count, lowest, highest, worstRoll, math.deg(spin), frontDown, road, downAt and string.format("%.2f", downAt) or "never", v.pos.x - x0))
		check(up and up < 0.9, c.name .. ": the front never came up in time")
		check(lowest > 18 and highest < 62, c.name .. ": not balanced")
		check(worstRoll < 40, c.name .. ": falls over to the side")
		check(downAt and downAt < 1.2, c.name .. ": the front does not come down")
		check(v.up.y > 0.8, c.name .. ": ends up lying down")
		check(math.deg(spin) < 35, c.name .. ": the tail comes around")
		check(v.scrape < 0.5, c.name .. ": the body hits the ground")
		check(road > 30, c.name .. ": loses its speed")
	end
end

function GROUPS.flip()
	for _, c in {
		{ name = "10 degrees, 48 km/h", deg = 10, long = 16, speed = 48 }, { name = "10 degrees, 35 km/h", deg = 10, long = 16, speed = 35, may = true },
		{ name = "15 degrees, 48 km/h", deg = 15, long = 16, speed = 48 }, { name = "15 degrees, 30 km/h", deg = 15, long = 16, speed = 30, may = true },
		{ name = "20 degrees, 45 km/h", deg = 20, long = 14, speed = 45 }, { name = "30 degrees, 45 km/h", deg = 30, long = 10, speed = 45 },
		{ name = "20 degrees and a gap", deg = 20, long = 14, speed = 46, gap = 26, down = 15 }, { name = "80 km/h", deg = 20, long = 14, speed = 80, attr = { MaxSpeed = 80, Accel = 45 } },
		{ name = "nitro 1, 15 degrees", deg = 15, long = 16, speed = 60, boost = 1 }, { name = "nitro 3, 20 degrees", deg = 20, long = 14, speed = 66, boost = 3 },
		{ name = "Chuy's nitro, 15 degrees", deg = 15, long = 16, speed = 70, boost = 4 }, { name = "Chuy's, 20 degrees, every upgrade", deg = 20, long = 14, speed = 98, boost = 4, attr = FULL },
		{ name = "Chuy's, 10 degrees, back wheel", deg = 10, long = 30, speed = 60, boost = 4, all = true }, { name = "Chuy's, 30 degrees, every upgrade", deg = 30, long = 14, speed = 95, boost = 4, attr = FULL },
		{ name = "Chuy's, 12 frames per second", deg = 18, long = 14, speed = 70, boost = 4, fps = 12 },
		{ name = "at an angle", deg = 15, long = 16, speed = 46, yaw = 0.25 }, { name = "turning at the lip", deg = 15, long = 16, speed = 46, steer = 0.5 },
		{ name = "12 frames per second", deg = 18, long = 14, speed = 46, fps = 12 }, { name = "30 frames per second", deg = 18, long = 14, speed = 46, fps = 30 }, { name = "120 frames per second", deg = 18, long = 14, speed = 46, fps = 120 },
		{ name = "14 degrees onto a bridge", deg = 14, long = 70, speed = 42, deck = true }, { name = "the same on the back wheel", deg = 14, long = 70, speed = 42, deck = true, all = true },
		{ name = "10 degrees on the back wheel", deg = 10, long = 30, speed = 45, all = true }, { name = "13 degrees, short, back wheel", deg = 13, long = 20, speed = 42, all = true },
		{ name = "down a cliff, pressed in the air", deg = 5, long = 10, speed = 45, cliff = 40, late = 0.3 },
	} do
		local base = ramp(c.deg, c.long, c.gap, c.down, c.deck)
		local world = c.cliff and function(x, z) if -z > c.long then return -c.cliff, "dirt" end return base(x, z) end or base
		local dt = 1 / (c.fps or FPS)
		-- the same jump without the trick, to know how hard that one lands
		local plain, plainAir, air = make(world, { speed = c.speed, attr = c.attr, z = c.all and 34 or 14, yaw = c.yaw, look = "built" }), 0, 0
		for i = 1, math.floor((c.cliff and 5 or 4) / dt) do
			air = plain.sim.grounded == 0 and air + dt or 0
			plainAir = math.max(plainAir, air)
			Sim.frame(plain, dt, burning({ gas = 1, brake = 0, hand = 0, steer = 0 }, c.boost))
		end
		local v = make(world, { speed = c.speed, attr = c.attr, z = c.all and 34 or 14, yaw = c.yaw, look = "built" })
		local turned, best, landed, crashed, flew = 0, 0, nil, 0, nil
		air = 0
		local after = 0
		local peak, fast, room = -99, 0, 99
		for i = 1, math.floor((c.cliff and 5 or 4) / dt) do
			local t = i * dt
			local flying = v.sim.grounded == 0
			air = flying and air + dt or 0
			best = math.max(best, air)
			local press = (c.all or -v.pos.z > 2) and not landed
			if c.late then press = air > c.late and not landed end
			Sim.frame(v, dt, burning({ gas = 1, brake = 0, hand = 0, steer = (c.steer and -v.pos.z > 8) and c.steer or 0, trick = press }, c.boost))
			turned += math.deg(dot(v.ang, v.right)) * dt
			peak = math.max(peak, v.pos.y)
			room = math.min(room, headroom(v, world))
			fast = math.max(fast, math.deg(vector.magnitude(v.ang)))
			if air > 0.2 and (v.sim.trick.mode == "mortal" or -v.pos.z > c.long) then flew = true end      -- (not a hop at the foot of the ramp)
			if flew and v.sim.grounded > 0 and not landed then landed = v.sim.trick.flips after = t end
			if landed and t < after + 1.2 and t > after + 0.05 then crashed = math.max(crashed, 1 - v.up.y) end
		end
		print(string.format("  %-34s %d over, longest flight %.2f s (%.2f without), turns %3.0f degrees/s, lands with up %.2f, body hit %4.1f (%4.1f without), then %2.0f km/h, side %.1f, head %.1f from the ground", c.name, v.sim.trick.flips, best, plainAir, fast, 1 - crashed, v.scrape, plain.scrape, Sim.speed(v), v.pos.x, room))
		check(room > 0.3, c.name .. ": the rider's head touches the ground")
		check(c.may or v.sim.trick.flips >= 1, c.name .. ": did not turn over")
		check(landed ~= nil and crashed < 0.45, c.name .. ": lands badly")
		check(v.up.y > 0.85, c.name .. ": ends up lying down")
		check(v.scrape < math.max(6, plain.scrape * 1.4 + 4), c.name .. ": the body hits the ground harder than in a normal jump")
	end
end

-- without the button nothing changes: two runs, one with the sheet's trick part taken out
function GROUPS.plain()
	for _, surface in { "asphalt", "dirt" } do
		local world = function(x, z) return 0.3 * math.sin(z / 9) + 0.2 * math.sin(x / 7), surface end
		local a, b = make(world, { speed = 20 }), make(world, { speed = 20, spec = { trick = false } })
		local far = 0
		for i = 1, 60 * 20 do
			local t = i / 60
			local input = function() return { gas = math.sin(t * 0.7) > -0.5 and 1 or 0, brake = math.sin(t * 0.9) > 0.85 and 1 or 0, hand = math.sin(t * 1.3) > 0.8 and 1 or 0, steer = math.sin(t * 1.9) } end
			Sim.frame(a, 1 / 60, input()) Sim.frame(b, 1 / 60, input())
			far = math.max(far, vector.magnitude(a.pos - b.pos))
		end
		print(string.format("  without the button on %s: %.6f studs apart after 20 s", surface, far))
		check(far == 0, "the tricks change normal driving on " .. surface)
	end
end

-- the nitro alone, without CABALLITO: a strong push that neither lifts the front high nor throws the rider off
function GROUPS.nitro()
	for _, c in {
		{ name = "level 1 from a stop", speed = 0, boost = 1 }, { name = "level 2 at 30 km/h", speed = 30, boost = 2 }, { name = "level 3 at 48 km/h", speed = 48, boost = 3 }, { name = "Chuy's from a stop", speed = 0, boost = 4 },
		{ name = "Chuy's, every upgrade", speed = 30, boost = 4, attr = FULL }, { name = "Chuy's, turning", speed = 30, boost = 4, steer = 0.5 }, { name = "Chuy's, full stick", speed = 30, boost = 4, steer = 1 },
		{ name = "Chuy's, wiggling", speed = 48, boost = 4, wiggle = true }, { name = "Chuy's on dirt", speed = 20, boost = 4, surface = "dirt", wiggle = true }, { name = "Chuy's on sand", speed = 20, boost = 4, surface = "sand" },
		{ name = "Chuy's, waves", speed = 40, boost = 4, waves = true }, { name = "Chuy's, every upgrade, waves of earth", speed = 60, boost = 4, attr = FULL, waves = true, surface = "dirt" },
		{ name = "Chuy's, uphill 20 degrees", speed = 30, boost = 4, slope = 20 }, { name = "Chuy's, 12 frames per second", speed = 20, boost = 4, fps = 12, wiggle = true },
	} do
		local k = math.tan(math.rad(c.slope or 0))
		local world = function(x, z) return -z * k + (c.waves and 0.35 * math.sin(z / 6) or 0), c.surface or "asphalt" end
		local dt = 1 / (c.fps or FPS)
		local n = Sim.Specs.bottle("Moto", c.boost)
		local function ride(boost)
			local v = make(world, { speed = c.speed, attr = c.attr, look = c.surface and "wild" or "built" })
			local most, lean, high, fell = 0, 0, 0, false
			local grade = math.deg(math.atan(k))
			for i = 1, math.floor((n.time + 2.5) / dt) do
				local t = i * dt
				local steer = c.steer or (c.wiggle and math.sin(t * 2.5) or 0)
				local input = { gas = 1, brake = 0, hand = 0, steer = t > 0.3 and steer or 0 }
				Sim.frame(v, dt, (boost and t > 0.2 and t < 0.2 + n.time) and burning(input, c.boost) or input)
				most = math.max(most, Sim.speed(v))
				lean = math.max(lean, math.abs(Sim.roll(v)))
				high = math.max(high, pitch(v) - grade)
				if v.up.y < 0.35 then fell = true end
			end
			return most, lean, high, fell, v
		end
		local s0, l0, h0 = ride(false)
		local s1, l1, h1, fell, v = ride(true)
		print(string.format("  %-40s %3.0f -> %3.0f km/h, front up %2.0f -> %2.0f degrees, leans %2.0f -> %2.0f", c.name, s0, s1, h0, h1, l0, l1))
		check(not fell and v.up.y > 0.6, c.name .. ": falls over")
		check(h1 < math.max(16, h0 + 12), c.name .. ": the front lifts without asking for it")
		check(l1 < math.max(50, l0 + 12), c.name .. ": leans too far")
		check(s1 > s0 * 1.15, c.name .. ": the nitro is not felt")
	end
end

if args[1] == "trace" then
	-- trace wheelie [speed] [surface]    trace flip [speed] [degrees|cliff] [long] [all] [deck]
	local flip = args[2] == "flip"
	local speed = tonumber(args[3]) or 40
	local cliff = args[4] == "cliff"
	local all, deck = table.find(args, "all") ~= nil, table.find(args, "deck") ~= nil
	local level
	for _, a in args do level = level or tonumber(string.match(a, "^nitro(%d)$") or "") end
	local base = ramp(cliff and 5 or tonumber(args[4]) or 15, cliff and 10 or tonumber(args[5]) or 16, nil, nil, deck)
	local world = cliff and function(x, z) if -z > 10 then return -40, "dirt" end return base(x, z) end or base
	if not flip then world = function() return 0, args[4] or "asphalt" end end
	local v = make(world, { speed = speed, z = flip and (all and 34 or 14) or 0, look = "built" })
	local air = 0
	for i = 1, 60 * 5 do
		air = v.sim.grounded == 0 and air + 1 / 60 or 0
		local press = i > 18 and i < 100
		if cliff then press = air > 0.3 elseif flip then press = all or -v.pos.z > 2 end
		Sim.frame(v, 1 / 60, burning({ gas = 1, brake = 0, hand = 0, steer = 0, trick = press }, level))
		local s = v.sim.trick
		if i % 3 == 0 then print(string.format("%.2f s  z %6.1f y %5.2f above %5.2f head %5.2f  %s  pitch %4.0f  turning %4.0f  wants %3.0f mix %.1f  left %4.0f land %.2f  wheels %s%s  v %.0f up %.1f", i / 60, v.pos.z, v.pos.y, v.pos.y - world(v.pos.x, v.pos.z), headroom(v, world), s.mode or "-", pitch(v), math.deg(dot(v.ang, v.right)), math.deg(s.angle), s.mix, math.deg(s.left), s.land, v.sim.fronts[1].contact and "F" or "-", v.sim.rears[1].contact and "R" or "-", v.sim.forward, v.vel.y)) end
	end
	return
end
for _, g in { "wheelie", "flip", "plain", "nitro" } do
	if not args[1] or args[1] == g then print(g) GROUPS[g]() end
end
for _, b in bad do print("PROBLEM " .. b) end
print(string.format("%d checks", n))
print(#bad == 0 and "RESULT: OK" or "RESULT: PROBLEMS")
process.exit(#bad == 0 and 0 or 1)
