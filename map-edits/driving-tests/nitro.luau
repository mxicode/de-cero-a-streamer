-- What the nitro does to a vehicle: how much faster it gets, and does it stay under control?
--   lune run nitro.luau [vehicle ...] [fabrica | grande | chuy] [full] [power= accel= time=]
-- fabrica = the bottle it comes with, grande = the one from the shop, chuy = Chuy's (their numbers are read from the garage's
-- script); full = with every other garage upgrade as well; or any numbers you like.
local process = require("@lune/process")
local fs = require("@lune/fs")
local Sim = require("./sim")
local garage = fs.readFile("../../src/place/ServerScriptService/SpeedingVibesGarage.server.luau")
local BOTTLES = { fabrica = "FABRICA", grande = "NITRO", chuy = "CASERO" }
local which, own = "fabrica", {}
local keys, full = {}, false
for _, a in process.args do
	local k, v = string.match(a, "^(%a+)=([%d%.]+)$")
	if k then own[k] = tonumber(v)
	elseif a == "full" then full = true
	elseif BOTTLES[a] then which = a
	else table.insert(keys, a) end
end
local N = {}
for k, v in string.gmatch(assert(string.match(garage, "\nlocal " .. BOTTLES[which] .. " = (%b{})"), "the garage has no such bottle"), "(%a+) = ([%d%.]+)") do N[k] = tonumber(v) end
local function bottleFor(key)
	N.time = own.time or which ~= "fabrica" and N.time or tonumber(string.match(garage, 'key = "' .. key .. '"[^\n]- nitro = ([%d%.]+)')) or 3
	N.power, N.accel = own.power or N.power, own.accel or N.accel
end
if #keys == 0 then keys = Sim.Layouts.order end
local HZ = 1 / 60
local bad = 0
local function make(key, world, opts)
	local attr
	if full then
		local a = Sim.Layouts[key].attr
		attr = { MaxSpeed = math.floor(a.MaxSpeed * 1.33 + 0.5), BaseMaxSpeed = a.MaxSpeed, BaseAccel = a.Accel, Accel = a.Accel * 1.55, Grip = 1.22 }
	end
	local v = Sim.vehicle(key, attr, world, opts)
	return v
end
local function go(v, seconds, input, each)
	for i = 1, math.floor(seconds * 60 + 0.5) do
		local q = type(input) == "function" and input(i * HZ) or input
		if q.nitro then q.nitroPower, q.nitroAccel = N.power, N.accel end
		Sim.frame(v, HZ, q)
		if each then each(i * HZ) end
	end
end
local GAS, BOOST = { gas = 1 }, { gas = 1, nitro = true }

for _, key in keys do
	bottleFor(key)
	local flat = Sim.worlds.flat()
	local top = make(key, flat).spec.maxSpeed
	-- off the line, with and without
	local line = {}
	for _, on in { false, true } do
		local v = make(key, flat)
		go(v, 0.5, {})
		local t60, t100, x0, dist, spin = nil, nil, v.pos.x, nil, 0
		go(v, 12, function(t) return { gas = 1, nitro = on and t < N.time } end, function(t)
			local s = Sim.speed(v)
			if s >= top * 0.5 and not t60 then t60 = t end
			if s >= top * 0.9 and not t100 then t100 = t end
			if not dist and -v.pos.z > 524 then dist = t end
			for _, w in v.sim.wheels do if t < 3 then spin = math.max(spin, w.slipRatio or 0) end end
		end)
		table.insert(line, { half = t60, ninety = t100, dist = dist, drift = v.pos.x - x0, spin = spin })
	end
	-- from half the top speed: what the bottle adds
	local roll = {}
	for _, on in { false, true } do
		local v = make(key, flat, { speed = top * 0.5 })
		go(v, 0.6, { gas = 0.35 })
		local z0, most = v.pos.z, 0
		go(v, N.time, { gas = 1, nitro = on }, function() most = math.max(most, Sim.speed(v)) end)
		table.insert(roll, { speed = Sim.speed(v), way = z0 - v.pos.z })
	end
	-- at top speed: how fast it gets, and how it comes back down: not like braking, and without over-revving the engine
	local v = make(key, flat, { speed = top })
	go(v, 9, GAS)
	local cruise = Sim.speed(v)
	go(v, N.time, BOOST)
	local peak, back, hard, revs, was = Sim.speed(v), 0, 0, 0, nil
	go(v, 8, GAS, function(t)
		local s = Sim.speed(v)
		if s > cruise * 1.03 then back = t end
		if was and t > 0.1 then hard = math.max(hard, (was - s) * 60) end
		was = s
		revs = math.max(revs, v.sim.engine / v.sim.redline)
	end)
	-- (far above its own top speed the air alone slows it down: about a fifth of its speed per second at most)
	if peak < cruise * 1.2 or back < 1.2 or back > 5 or hard > math.max(35, peak * 0.2) or revs > 1.03 then bad += 1 end
	print(string.format("%-14s top %3.0f | off the line: half speed in %.2f -> %.2f s, 90%% in %s -> %s s, drag strip %.2f -> %.2f s, wheels slip %.2f -> %.2f | from half speed in %.1f s: %.0f -> %.0f, %.0f studs further | flat out: %.0f -> %.0f, glides back in %.1f s (at most %.0f studs/s2, revs %.2f)",
		key, top, line[1].half or 0, line[2].half or 0, line[1].ninety and string.format("%.2f", line[1].ninety) or "-", line[2].ninety and string.format("%.2f", line[2].ninety) or "-", line[1].dist or 0, line[2].dist or 0, line[1].spin, line[2].spin,
		N.time, roll[1].speed, roll[2].speed, roll[2].way - roll[1].way, cruise, peak, back, hard, revs))
	-- under control? steering with the bottle open, on asphalt and on dirt; bumps; braking right after
	local worst = {}
	local function watch(name, world, speed, seconds, input, limitBeta)
		local c = make(key, world, { speed = speed })
		go(c, 0.4, GAS)
		local beta, tilt, spun = 0, 1, 0
		go(c, seconds, input, function()
			if not c.stood and Sim.speed(c) < 3 then c.stood = true end -- (braked to a stop: from there on it backs up)
			if c.stood then return end
			if Sim.speed(c) > 10 then beta = math.max(beta, math.abs(math.deg(c.sim.beta))) end
			if not c.spec.bike then tilt = math.min(tilt, c.up.y) end
			if vector.dot(c.vel, c.back) > 5 then spun = 1 end
		end)
		local wrong = spun == 1 or beta > limitBeta or tilt < 0.9
		if wrong and limitBeta > 0 then bad += 1 end
		if limitBeta > 0 then table.insert(worst, string.format("%s%s slides %.0f deg, up %.2f", wrong and "!!! " or "", name, beta, tilt)) end
		return beta
	end
	local dirt = Sim.worlds.flat("dirt")
	local bumps = function(x, z) return 0.35 * math.sin(z / 9) + 0.2 * math.sin(z / 4.3 + x / 7), "dirt" end
	watch("lane change", flat, top, N.time, function(t) return { gas = 1, nitro = true, steer = t < 0.5 and 0.6 or (t < 1 and -0.6 or 0) } end, 14)
	watch("corner", flat, top * 0.6, N.time, function(t) return { gas = 1, nitro = true, steer = 1 } end, 25)
	watch("lane change on dirt", dirt, top * 0.8, N.time, function(t) return { gas = 1, nitro = true, steer = t < 0.5 and 0.6 or (t < 1 and -0.6 or 0) } end, 40)
	-- (so fast that it flies from wave to wave: it may land a bit sideways, but not turn around)
	watch("bumps", bumps, top * 0.6, N.time, function(t) return { gas = 1, nitro = true, steer = 0.15 * math.sin(t * 3) } end, 60)
	-- braking hard in a turn, right after the nitro: not much worse than the same vehicle from its own top speed
	local plain = watch("", flat, top, 2, { brake = 1, steer = 0.5 }, 0)
	watch("then brake and turn", flat, top, N.time + 2, function(t) return t < N.time and { gas = 1, nitro = true } or { brake = 1, steer = 0.5 } end, math.max(20, plain + 15))
	watch("drift", flat, top * 0.5, N.time, function(t) return { gas = 1, hand = 1, steer = 1, nitro = true } end, 80)
	print("               " .. table.concat(worst, " | "))
end
print(bad == 0 and "RESULT: OK" or ("RESULT: " .. bad .. " PROBLEMS"))
