-- Test simulator for the vehicle physics (src/shared/Vehicle). No Roblox needed: runs with Lune.
-- It plays the part of the game world: a ground made from a height function, and a body that moves the way
-- Roblox would move it. The physics module itself is the real one.
local Physics = require("../../src/shared/Vehicle/Physics")
local Specs = require("../../src/shared/Vehicle/Specs")
local Layouts = require("./layouts")

local dot, cross, magnitude, normalize, vec = vector.dot, vector.cross, vector.magnitude, vector.normalize, vector.create
local Sim = {}
Sim.Physics, Sim.Specs, Sim.Layouts = Physics, Specs, Layouts

-- worlds: height(x, z) -> y, surface name
Sim.worlds = {}
function Sim.worlds.flat(surface) return function() return 0, surface or "asphalt" end end

-- the wheel (a cylinder) moved straight down until it touches the ground
local function castWheel(world, top, up, right, back, radius, width, maxDist)
	if up.y < 0.05 then return nil end -- upside down: there is only sky that way
	local best, bs, bw, bp = math.huge, 0, 0, nil
	local function try(s, w)
		local rim = math.sqrt(math.max(0, radius * radius - s * s))
		local p = top + back * s + right * w - up * rim
		-- walk down along -up onto the height field (two corrections are enough for these worlds)
		local h = world(p.x, p.z)
		local d = (p.y - h) / math.max(up.y, 0.3)
		local q = p - up * d
		d = (p.y - (world(q.x, q.z))) / math.max(up.y, 0.3)
		if up.y < 0.6 then
			-- nearly on end (turning over in the air): walk along until it is under the ground
			d = p.y < h and (p.y - h) / 0.3 or math.huge
			for k = 0, math.ceil(maxDist / 0.1) do
				local at = p - up * (k * 0.1)
				if d == math.huge and at.y < world(at.x, at.z) then d = k * 0.1 end
			end
			if d == math.huge then return end
		end
		if d < best then best, bs, bw = d, s, w bp = p - up * d end
	end
	local n = 12
	for i = -n, n do try(radius * i / n * 0.999, 0) end
	local s0 = bs
	for i = -6, 6 do local s = s0 + radius / n * i / 6 if math.abs(s) < radius then try(s, 0) end end
	try(bs, width * 0.45) try(bs, -width * 0.45)
	if best > maxDist then return nil end
	local _, surf = world(bp.x, bp.z)
	-- normal: the ground's own slope, or for an edge the line from the edge to the axle
	local e = 0.05
	local hx = (world(bp.x + e, bp.z) - world(bp.x - e, bp.z)) / (2 * e)
	local hz = (world(bp.x, bp.z + e) - world(bp.x, bp.z - e)) / (2 * e)
	local normal
	if math.abs(hx) < 1.2 and math.abs(hz) < 1.2 then normal = normalize(vec(-hx, 1, -hz))
	else
		local center = top - up * best
		local n3 = center - bp
		n3 -= right * dot(n3, right)
		normal = magnitude(n3) > 1e-3 and normalize(n3) or up
	end
	return best, bp, normal, surf
end
Sim.castWheel = castWheel

function Sim.vehicle(key, attr, world, opts)
	opts = opts or {}
	local lay = Layouts[key]
	local a = table.clone(lay.attr)
	for k, v in attr or {} do a[k] = v end
	local spec = Specs.forVehicle(a)
	for k, v in opts.spec or {} do spec[k] = v end
	local lift = spec.lift or 0
	local wheels = {}
	for i, w in lay.wheels do
		wheels[i] = { x = w.x, y = w.y - lift, z = w.z, radius = w.radius, width = w.width, front = w.front }
	end
	local sim = Physics.new(spec, wheels)
	local ride = -(sim.groundY)
	local x0, z0 = opts.x or 0, opts.z or 0
	local yaw = opts.yaw or 0
	local v = {
		key = key, spec = spec, sim = sim, world = world, lay = lay, attr = a,
		pos = vec(x0, (world(x0, z0)) + ride + (opts.drop or 0), z0),
		right = vec(math.cos(yaw), 0, -math.sin(yaw)), up = vec(0, 1, 0), back = vec(math.sin(yaw), 0, math.cos(yaw)),
		vel = vec(0, 0, 0), ang = vec(0, 0, 0), t = 0, scrape = 0, look = opts.look,
	}
	if opts.speed then v.vel = v.back * -opts.speed end
	sim.vel, sim.back, sim.up, sim.right = v.vel, v.back, v.up, v.right
	sim:reset()
	return v
end

-- body corners against the ground (the part Roblox does in the game)
local function bodyContacts(v, dt)
	local lay = v.lay
	for _, box in lay.boxes do
		for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
			local off = v.right * (box.x + sx * box.sx / 2) + v.up * (box.y + sy * box.sy / 2) + v.back * (box.z + sz * box.sz / 2)
			local p = v.pos + off
			local h = v.world(p.x, p.z)
			if p.y < h and h - p.y < 3 then
				local pv = v.vel + cross(v.ang, off)
				local vn = pv.y
				local n = vec(0, 1, 0)
				local target = math.max(0, (h - p.y) * 4)
				if vn < target then
					local rxn = cross(off, n)
					local iA = vec(dot(rxn, v.right) / v.sim.Ix, dot(rxn, v.up) / v.sim.Iy, dot(rxn, v.back) / v.sim.Iz)
					local iw = v.right * iA.x + v.up * iA.y + v.back * iA.z
					local k = 1 + dot(cross(iw, off), n)
					local j = (target - vn) / k
					v.vel += n * j
					v.ang += iw * j
					-- friction
					local tv = vec(pv.x, 0, pv.z)
					local m = magnitude(tv)
					if m > 0.1 then v.vel -= tv / m * math.min(j * 0.3, m) end
					v.scrape = math.max(v.scrape, j)
				end
			end
		end end end
	end
end

-- the climbing helper's look ahead (Ground.feel): the first ground in that direction. opts.look: "built" or "wild" (terrain)
local function feel(v)
	return function(from, direction, length)
		local world = v.world
		local last = 0
		for t = 0.1, length, 0.1 do
			local at = from + direction * t
			if at.y < (world(at.x, at.z)) then
				for _ = 1, 5 do
					local mid = (last + t) / 2
					local m = from + direction * mid
					if m.y < (world(m.x, m.z)) then t = mid else last = mid end
				end
				at = from + direction * t
				local e = 0.05
				local n = normalize(vec(-((world(at.x + e, at.z)) - (world(at.x - e, at.z))) / (2 * e), 1, -((world(at.x, at.z + e)) - (world(at.x, at.z - e))) / (2 * e)))
				if v.look ~= "wild" and n.y < 0.8 then return nil end
				local _, surf = world(at.x, at.z)
				return t, surf, v.look == "wild", n
			end
			last = t
		end
		return nil
	end
end

function Sim.frame(v, dt, input)
	local sim = v.sim
	sim:begin(dt, v.pos, v.right, v.up, v.back, v.vel, v.ang)
	if v.look then sim:lookAhead(feel(v)) end
	for i, w in sim.wheels do
		local top, up, right, back = sim:castPose(i)
		local raise = 1
		local d, p, n, surf = castWheel(v.world, top + up * raise, up, right, back, w.radius, w.width, raise + w.travel + 1.5)
		if v.look then sim:feel(i, d and d - raise, p, n, surf, nil, v.look == "wild")
		elseif d then sim:setGround(i, d - raise, p, n, surf) else sim:setGround(i, nil) end
	end
	local v1, w1 = sim:step(dt, input)
	local v0, w0 = v.vel, v.ang
	v.vel, v.ang = v1, w1
	bodyContacts(v, dt)
	v.pos += (v0 + v.vel) * 0.5 * dt
	local turn = (w0 + v.ang) * 0.5 * dt
	local up = normalize(v.up + cross(turn, v.up) + cross(turn, cross(turn, v.up)) * 0.5)
	local right = v.right + cross(turn, v.right) + cross(turn, cross(turn, v.right)) * 0.5
	right = normalize(right - up * dot(right, up))
	v.up, v.right, v.back = up, right, cross(right, up)
	v.t += dt
end

function Sim.speed(v) return -dot(v.vel, v.back) end
function Sim.yaw(v) return math.atan2(v.back.x, v.back.z) end        -- + = turned left
function Sim.pitch(v) return math.deg(math.asin(math.clamp(-v.back.y, -1, 1))) end -- + = nose up
function Sim.roll(v) return math.deg(math.asin(math.clamp(-v.right.y, -1, 1))) end -- + = leaning right
return Sim
