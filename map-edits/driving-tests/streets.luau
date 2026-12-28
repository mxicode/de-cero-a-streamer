-- How much street a vehicle needs. A driver who follows the best line, on flat ground:
--   lune run streets.luau Toro corner               how fast through a street corner without touching the sidewalk
--   lune run streets.luau Toro loop 1820 2202 320   a lap with the foot down: length, width, radius of the bends
--   lune run streets.luau Toro real 1820 2202 320   the same with the bridge over the drag strip (map-edits/014_wider_map)
local process = require("@lune/process")
local Sim = require("./sim")
local key = process.args[1]
local lay = Sim.Layouts[key]
-- the body's outline
local hw, hl = 0, 0
for _, b in lay.boxes do hw = math.max(hw, math.abs(b.x) + b.sx / 2) hl = math.max(hl, math.abs(b.z) + b.sz / 2) end
local function follow(v, path, state, speed, look)
	-- path(s) -> x, z ; state.s = where the car is along it
	local best, bs = math.huge, state.s
	for d = -2, 14, 0.5 do local x, z = path(state.s + d) local e = (x - v.pos.x) ^ 2 + (z - v.pos.z) ^ 2 if e < best then best, bs = e, state.s + d end end
	state.s = bs
	local now = math.max(Sim.speed(v), 5)
	local L = math.max(12, now * (look or 0.32))
	local tx, tz = path(bs + L)
	local dx, dz = tx - v.pos.x, tz - v.pos.z
	local f = v.back * -1
	local side = dx * v.right.x + dz * v.right.z
	local ahead = dx * f.x + dz * f.z
	local err = math.atan2(side, ahead)
	local lat = 2 * now * now * math.sin(err) / math.sqrt(dx * dx + dz * dz)
	local cap = now < 30 and 30 + now * 0.8 or now < 60 and 54 + (now - 30) * 0.8 or 78 + math.min(9, (now - 60) * 0.3)
	state.steer = math.clamp(lat / (cap * (state.grip or 1)), -1, 1)
	return state.steer, math.sqrt(best)
end
local function corner(w, rc, speed)
	local m = hw + 1.5
	local R = (math.sqrt(2) * (w - m + rc) - m - rc) / (math.sqrt(2) - 1)
	local lead = 260
	local x0, z0 = -(w / 2 - m), -(w / 2 - m) + R -- where the bend starts
	local cx, cz = x0 + R, z0
	local arc = R * math.pi / 2
	local function path(s)
		if s < lead then return x0, z0 + (lead - s) end
		if s < lead + arc then local a = (s - lead) / R return cx - R * math.cos(a), cz - R * math.sin(a) end
		return cx + (s - lead - arc), cz - R
	end
	local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = speed, x = x0, z = z0 + lead })
	local st = { s = 0, grip = key == "Toro" and 1 or key == "Pony" and 1 or 0.85 }
	local out, slow = -1e9, 1e9
	for i = 1, 60 * 12 do
		local steer = follow(v, path, st, speed)
		local s = Sim.speed(v)
		Sim.frame(v, 1 / 60, { gas = math.clamp((speed - s) * 0.4, 0, 1), steer = steer })
		if st.s > lead - 20 then slow = math.min(slow, s) end
		-- every corner of the body: how far outside the street
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do
			local p = v.pos + v.right * (sx * hw) + v.back * (sz * hl)
			local inA = math.abs(p.x) - w / 2 -- outside street A (runs along z)
			local inB = math.abs(p.z) - w / 2 -- outside street B (runs along x)
			local o
			if p.x > w / 2 and p.z > w / 2 then
				-- beyond the inner corner: the sidewalk starts inside the round curb
				local qx, qz = w / 2 + rc - p.x, w / 2 + rc - p.z
				if qx > 0 and qz > 0 then o = rc - math.sqrt(qx * qx + qz * qz) else o = math.min(inA, inB) end
			else o = math.min(inA, inB) end
			if p.x < -w / 2 then o = math.max(o, -w / 2 - p.x) end
			if p.z < -w / 2 then o = math.max(o, -w / 2 - p.z) end
			if st.s > lead - 60 then out = math.max(out, o) end
		end end
		if st.s > lead + arc + 60 then break end
	end
	return out, slow, R, v
end
if process.args[2] == "corner" then
	for _, c in { { 24, 0 }, { 24, 4 }, { 40, 0 }, { 48, 20 }, { 56, 0 }, { 56, 20 }, { 56, 28 }, { 88, 28 } } do
		local top, r, low = 0, 0, 0
		for sp = 20, 150, 2 do
			if sp > Sim.Specs.forVehicle(lay.attr).maxSpeed then break end
			local out, slow, R = corner(c[1], c[2], sp)
			r = R
			if out <= 0.3 then top = sp low = slow else if sp > top + 8 then break end end
		end
		print(string.format("%s street %d wide, corner rounded %d: line radius %.0f, goes in at %d, never under %.0f studs/s = %.0f and %.0f mph", key, c[1], c[2], r, top, low, top * 0.621, low * 0.621))
	end
end

if process.args[2] == "loop" or process.args[2] == "real" then
	-- W x H rectangle with round corners of radius R; lane = how far from the middle line
	local W, H, R = tonumber(process.args[3]), tonumber(process.args[4]), tonumber(process.args[5])
	local legs = { W - 2 * R, H - 2 * R, W - 2 * R, H - 2 * R }
	local bend = R * math.pi / 2
	local total = 2 * (W + H) - 8 * R + 4 * bend
	-- start in the middle of the first side, heading -z like the car at rest: side 1 goes along -z
	local function path(s)
		s = s % total
		local x, z, a = 0, 0, 0 -- heading a: 0 = -z, turning right (+x)
		for i = 1, 4 do
			local len = legs[i]
			if s < len then return x + math.sin(a) * s, z - math.cos(a) * s end
			x += math.sin(a) * len z -= math.cos(a) * len s -= len
			if s < bend then
				local b = s / R
				-- center to the right
				local cx, cz = x + math.cos(a) * R, z + math.sin(a) * R
				local t = a + b
				return cx - math.cos(t) * R, cz - math.sin(t) * R
			end
			local cx, cz = x + math.cos(a) * R, z + math.sin(a) * R
			a += math.pi / 2
			x, z = cx - math.cos(a) * R, cz - math.sin(a) * R
			s -= bend
		end
		return x, z
	end
	local world = Sim.worlds.flat()
	if process.args[2] == "real" then
		-- the bridge over the drag strip on the third side: up, across, and down again in the bend
		local function smooth(q) q = math.clamp(q, 0, 1) return q * q * (3 - 2 * q) end
		local function h(q) if q < 1012 then return 18.6 * smooth((q - 712) / 300) elseif q <= 1152 then return 18.6 end return 18.6 * (1 - smooth((q - 1152) / 380)) end
		local cx = H - R
		world = function(x, z)
			if x < cx or z < -legs[1] then return 0, "asphalt" end
			if z <= 0 then return h(z + legs[1]), "asphalt" end
			return h(legs[1] + R * math.atan2(z, x - cx)), "asphalt"
		end
	end
	local v = Sim.vehicle(key, nil, world, { x = 0, z = 0 })
	local st = { s = 0, grip = 1 }
	local top, air, inAir = 0, 0, 0
	local lap, slowest, worst, braked, beta, t0 = nil, 1e9, 0, false, 0, nil
	for i = 1, 60 * 400 do
		local steer, off = follow(v, path, st, 0, 0.3)
		Sim.frame(v, 1 / 60, { gas = 1, steer = steer })
		local down = false
		for _, w in v.sim.wheels do if w.N > 0 then down = true end end
		inAir = down and 0 or inAir + 1 / 60
		if st.s > total * 0.25 then air = math.max(air, inAir) end
		if st.s > total * 0.25 then if not t0 then t0 = v.t end slowest = math.min(slowest, Sim.speed(v)) worst = math.max(worst, off) beta = math.max(beta, math.abs(math.deg(v.sim.beta))) end
		if t0 and st.s > total * 1.25 then lap = v.t - t0 break end
	end
	print(string.format("%s loop %.0f studs, bends of radius %d, foot down all the way: lap %s s, slowest %.0f studs/s (%.0f mph) of %d, at most %.1f studs off the line, nose %.1f deg, longest in the air %.2f s", key, total, R, lap and string.format("%.1f", lap) or "never", slowest, slowest * 0.621, v.spec.maxSpeed, worst, beta, air))
end
