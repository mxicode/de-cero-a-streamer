-- The motorcycle's pretend gears (Engines.box) on real rides of the simulator: every gear is used, the needle goes up and
-- down the way it should, and the box never flutters between two gears.
--   lune run gears.luau
local Sim = require("../sim")
local Engines = require("../../../src/shared/Vehicle/Engines")
local bad = 0
local function ride(name, attr, seconds, drive, opts, most)
	most = most or 1
	local v = Sim.vehicle("Moto", attr, (opts and opts.world) or Sim.worlds.flat(), opts)
	local sim = v.sim
	local box = Engines.box("MOTO", v.spec)
	local used, back, last, lastAt, lastDir, top, low, trace = {}, 0, 0, -9, 0, 0, 9, {}
	for i = 1, seconds * 60 do
		local t = i / 60
		Sim.frame(v, 1 / 60, drive(t, v))
		local w = sim.wheels[2]
		local g = box.gear
		box:update(1 / 60, { rim = w.omega * w.radius, road = sim.forward, throttle = sim.throttle, air = sim.grounded == 0, reverse = sim.gear == -1, top = v.spec.maxSpeed })
		used[box.gear] = true
		if box.gear ~= g then
			local dir = box.gear > g and 1 or -1
			if dir ~= lastDir and t - lastAt < 0.4 then back += 1 end -- up and straight down again
			lastDir, lastAt = dir, t
			table.insert(trace, string.format("%.1fs %d", t, box.gear))
		end
		if i > 60 then top, low = math.max(top, box.rpm), math.min(low, box.rpm) end
	end
	local n = 0
	for _ in used do n += 1 end
	if back > most then bad += 1 end
	print(string.format("%-34s gears used %d, changes %3d (%.1f per second), flutters %d, needle %.2f - %.2f  %s", name, n, box.shifted, box.shifted / seconds, back, low, top, box.shifted < 16 and table.concat(trace, " ") or ""))
	return n, top
end
local n, top = ride("flat out from standing", nil, 9, function() return { gas = 1 } end)
if n < 5 or top < 0.9 then bad += 1 print("  WRONG: must go through all five gears") end
ride("flat out, best motor and turbo", { MaxSpeed = 64, BaseMaxSpeed = 48, Accel = 40, BaseAccel = 26 }, 9, function() return { gas = 1 } end)
ride("a quarter of the gas", nil, 12, function() return { gas = 0.25 } end)
ride("half the gas", nil, 10, function() return { gas = 0.5 } end)
ride("on and off the gas", nil, 16, function(t) return { gas = t % 2 < 1 and 1 or 0 } end)
ride("braking from top speed", nil, 6, function() return { brake = 1 } end, { speed = 47 })
ride("coasting from top speed", nil, 12, function() return {} end, { speed = 47 })
ride("long slide on dirt", nil, 10, function(t) return { gas = 1, steer = t > 1 and 1 or 0, hand = t > 1 and t < 2 and 1 or 0 } end, { speed = 30, world = Sim.worlds.flat("dirt") })
ride("burnout", nil, 6, function() return { gas = 1, hand = 1 } end)
ride("backing up", nil, 5, function() return { brake = 1 } end)
local seed = 7
local function rnd() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
local g, b, s, h = 1, 0, 0, 0
ride("wild thumbs", nil, 40, function(t)
	if math.floor(t * 60) % 21 == 0 then g, b, s, h = rnd() < 0.7 and rnd() or 0, rnd() < 0.15 and rnd() or 0, rnd() * 2 - 1, rnd() < 0.2 and 1 or 0 end
	return { gas = g, brake = b, steer = s, hand = h }
end, nil, 8)
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " WRONG")
