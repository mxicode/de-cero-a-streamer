-- A robot driver takes every vehicle through routes on the REAL map, using the game's own physics module and Roblox's
-- shape casts for the wheels. Nothing is saved: this runs in a throwaway copy of the place.
local Physics = --[[module]] "src/shared/Vehicle/Physics.luau"
local Specs = --[[module]] "src/shared/Vehicle/Specs.luau"
local Layouts = --[[module]] "map-edits/driving-tests/layouts.luau"
local ONLY_ROUTES = nil --[[ROUTES]]
local ONLY_CARS = nil --[[CARS]]

local dot, cross, magnitude, normalize, vec = vector.dot, vector.cross, vector.magnitude, vector.normalize, vector.create
local params = RaycastParams.new()
params.CollisionGroup = "Vehiculos"
params.RespectCanCollide = true
params.IgnoreWater = true
local over = OverlapParams.new()
over.CollisionGroup = "Vehiculos"
over.RespectCanCollide = true
local wheelPart = Instance.new("Part")
wheelPart.Shape = Enum.PartType.Cylinder

local SURF = { Asphalt = "asphalt", Concrete = "concrete", Pavement = "concrete", Pebble = "dirt", Ground = "dirt", Mud = "dirt", Sand = "sand", Sandstone = "sand",
	Grass = "grass", LeafyGrass = "grass", Metal = "metal", DiamondPlate = "metal", CorrodedMetal = "metal", Wood = "wood", WoodPlanks = "wood", Ice = "ice", Glacier = "ice", Snow = "sand" }

local function frameOf(v) return CFrame.fromMatrix(v.pos, v.right, v.up, v.back) end
local function spawnCar(key, x, z, yaw, speed)
	local lay = Layouts[key]
	local spec = Specs.forVehicle(lay.attr)
	local sim = Physics.new(spec, lay.wheels)
	local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -80, 0), params)
	local gy = hit and hit.Position.Y or 0
	local v = { key = key, spec = spec, sim = sim, lay = lay, pos = vec(x, gy - sim.groundY + 0.3, z),
		right = vec(math.cos(yaw), 0, -math.sin(yaw)), up = vec(0, 1, 0), back = vec(math.sin(yaw), 0, math.cos(yaw)), ang = vec(0, 0, 0), scrape = 0, hits = {} }
	v.vel = v.back * -(speed or 0)
	sim.vel, sim.back, sim.up, sim.right = v.vel, v.back, v.up, v.right
	sim:reset()
	return v
end
local function frame(v, dt, input)
	local sim = v.sim
	sim:begin(dt, v.pos, v.right, v.up, v.back, v.vel, v.ang)
	for i, w in sim.wheels do
		local top, up, right, back = sim:castPose(i)
		wheelPart.Size = Vector3.new(w.width, w.radius * 2, w.radius * 2)
		local from = top + up
		local r = workspace:Shapecast(wheelPart, up * -(1 + w.travel + 1), params, CFrame.fromMatrix(from, right, up, back))
		if r then sim:setGround(i, r.Distance - 1, r.Position, r.Normal, SURF[r.Material.Name] or "asphalt") else sim:setGround(i, nil) end
	end
	local v0, w0 = v.vel, v.ang
	v.vel, v.ang = sim:step(dt, input)
	-- body corners against the ground (Roblox does this in the game)
	for _, box in v.lay.boxes do
		for sx = -1, 1, 2 do for sz = -1, 1, 2 do
			local off = v.right * (box.x + sx * box.sx / 2) + v.up * (box.y - box.sy / 2) + v.back * (box.z + sz * box.sz / 2)
			local p = v.pos + off
			local r = workspace:Raycast(p + v.up * box.sy, v.up * -box.sy, params)
			if r and r.Normal.Y > 0.5 then
				local depth = box.sy - r.Distance
				local pv = v.vel + cross(v.ang, off)
				local n = r.Normal
				local vn = dot(pv, n)
				local target = math.max(0, depth * 4)
				if vn < target then
					local rxn = cross(off, n)
					local iw = v.right * (dot(rxn, v.right) / sim.Ix) + v.up * (dot(rxn, v.up) / sim.Iy) + v.back * (dot(rxn, v.back) / sim.Iz)
					local j = (target - vn) / (1 + dot(cross(iw, off), n))
					v.vel += n * j v.ang += iw * j
					v.scrape = math.max(v.scrape, j)
				end
			end
		end end
	end
	v.pos += (v0 + v.vel) * 0.5 * dt
	local turn = (w0 + v.ang) * 0.5 * dt
	local up = normalize(v.up + cross(turn, v.up) + cross(turn, cross(turn, v.up)) * 0.5)
	local right = v.right + cross(turn, v.right) + cross(turn, cross(turn, v.right)) * 0.5
	right = normalize(right - up * dot(right, up))
	v.up, v.right, v.back = up, right, cross(right, up)
end

local function arc(cx, cz, r, a0, a1, n)
	local t = {}
	for i = 0, n do local a = math.rad(a0 + (a1 - a0) * i / n) table.insert(t, { cx + r * math.cos(a), cz + r * math.sin(a) }) end
	return t
end
local function join(...) local t = {} for _, l in { ... } do for _, p in l do table.insert(t, p) end end return t end
local WIDE = workspace.Map:GetAttribute("CallesAnchas") ~= nil -- the map with wide streets: every place moved (see world.luau)
local function at(dx, dz, pts) if WIDE then for _, p in pts do p[1] += dx p[2] += dz end end return pts end
local ROUTES = {
	{ name = "McAllen streets", speed = 48, corner = 24, pts = WIDE
		and { { -230, -24 }, { -474, -24 }, { -496, -48 }, { -496, -180 }, { -522, -208 }, { -650, -208 }, { -684, -180 }, { -684, -10 }, { -650, 24 }, { -240, 24 } }
		or { { -230, -8 }, { -430, -8 }, { -444, -20 }, { -444, -138 }, { -456, -156 }, { -560, -156 }, { -576, -140 }, { -576, -16 }, { -560, 8 }, { -240, 8 } } },
	{ name = "Los Mochis streets", speed = 48, corner = 24, pts = WIDE
		and { { 285, 24 }, { 500, 24 }, { 524, 0 }, { 524, -150 }, { 540, -180 }, { 630, -180 }, { 656, -160 }, { 656, -40 }, { 630, -24 }, { 295, -24 } }
		or { { 240, 8 }, { 430, 8 }, { 456, -10 }, { 456, -138 }, { 470, -156 }, { 556, -156 }, { 576, -140 }, { 576, -24 }, { 560, -8 }, { 250, -8 } } },
	{ name = "Speedway oval", speed = 200, corner = 70, pts = at(-60, 48, join({ { -740, 191 }, { -560, 191 } }, arc(-548, 398, 207, -90, 90, 14), { { -560, 605 }, { -740, 605 } }, arc(-758, 398, 207, 90, 270, 14), { { -650, 191 } })) },
	{ name = "Drag strip", speed = 300, corner = 300, pts = at(120, 76, { { 336, 389 }, { 600, 389 }, { 1010, 389 } }), stop = WIDE and 980 or 860 },
	{ name = "Off-road jump", speed = 60, corner = 60, pts = at(-120, -13.2, { { -1063, -150 }, { -1063, -227 }, { -1063, -275 }, { -1063, -360 } }) },
	{ name = "Big ramp over the strip", speed = 200, corner = 200, pts = at(120, 76, { { 805, 120 }, { 805, 274 }, { 805, 491 }, { 805, 640 } }) },
	{ name = "Motocross ramps", speed = 45, corner = 45, pts = at(-60, 48, { { -800, 510 }, { -760, 510 }, { -700, 510 }, { -600, 510 }, { -545, 510 } }) },
}
local names = Layouts.order
for _, route in ROUTES do
	if not ONLY_ROUTES or string.find(ONLY_ROUTES, route.name, 1, true) then
	print("######## " .. route.name)
	for _, key in names do
		if not ONLY_CARS or string.find(ONLY_CARS, key, 1, true) then
		local a, b = route.pts[1], route.pts[2]
		local yaw = math.atan2(a[1] - b[1], a[2] - b[2])
		local v = spawnCar(key, a[1], a[2], yaw)
		local dt = 1 / 60
		for i = 1, 60 do frame(v, dt, {}) end
		local idx, t, prevVy = 2, 0, v.vel.y
		local maxA, spikes, maxRoll, maxPitch, air, maxAir, maxOff, top, minUp = 0, 0, 0, 0, 0, 0, 0, 0, 1
		local where = {}
		local surfaces = {}
		local done = false
		while t < 90 and not done do
			t += dt
			-- pure pursuit
			local sp = magnitude(v.vel)
			local look = math.clamp(sp * 0.42, 10, 46)
			local target
			while true do
				local p, q = route.pts[idx - 1], route.pts[idx]
				local d = vec(q[1] - p[1], 0, q[2] - p[2])
				local L = magnitude(d) d /= L
				local rel = vec(v.pos.x - p[1], 0, v.pos.z - p[2])
				local s = dot(rel, d)
				if s > L - 2 and idx < #route.pts then idx += 1 continue end
				if s >= L - 2 and idx == #route.pts then done = true end
				maxOff = math.max(maxOff, magnitude(rel - d * s))
				local s2, i2 = s + look, idx
				while s2 > L and i2 < #route.pts do
					s2 -= L i2 += 1
					p, q = route.pts[i2 - 1], route.pts[i2]
					d = vec(q[1] - p[1], 0, q[2] - p[2]) L = magnitude(d) d /= L
				end
				target = vec(p[1], 0, p[2]) + d * s2
				break
			end
			if not target then break end
			local rel = target - vec(v.pos.x, 0, v.pos.z)
			local fwd = v.back * -1
			local err = math.atan2(dot(rel, v.right), dot(rel, fwd))
			-- slow down before corners: look at the direction change over the braking distance
			local want = route.speed
			do
				local brakeDist = sp * sp / (2 * 38) + 8
				local p, q = route.pts[idx - 1], route.pts[idx]
				local d0 = normalize(vec(q[1] - p[1], 0, q[2] - p[2]))
				local s = magnitude(vec(q[1] - v.pos.x, 0, q[2] - v.pos.z))
				local i3 = idx
				while s < brakeDist and i3 < #route.pts do
					local m, n = route.pts[i3], route.pts[i3 + 1]
					local d1 = normalize(vec(n[1] - m[1], 0, n[2] - m[2]))
					local ang = math.acos(math.clamp(dot(d0, d1), -1, 1))
					if ang > 0.3 then want = math.min(want, route.corner) end
					s += magnitude(vec(n[1] - m[1], 0, n[2] - m[2]))
					d0 = d1
					i3 += 1
				end
				if math.abs(err) > 0.12 then want = math.min(want, math.max(route.corner, sp * 0.96)) end
			end
			local curvature = 2 * math.sin(err) / math.max(look, 1)
			local steerAngle = math.atan(v.sim.wheelbase * curvature)
			local steer = math.clamp(steerAngle / math.min(v.sim.maxSteer, math.atan(v.sim.wheelbase * v.sim.gripAccel / math.max(sp * sp, 1)) + 0.05), -1, 1)
			local gas = math.clamp((want - sp) * 0.25, 0, 1)
			local brake = math.clamp((sp - want - 1) * 0.12, 0, 1)
			frame(v, dt, { steer = steer, gas = gas, brake = brake })
			top = math.max(top, sp)
			local ay = (v.vel.y - prevVy) / dt prevVy = v.vel.y
			if math.abs(ay) > math.abs(maxA) then maxA = ay where.a = string.format("%.0f,%.0f", v.pos.x, v.pos.z) end
			if math.abs(ay) > 60 then spikes += 1 end
			maxRoll = math.max(maxRoll, math.abs(math.deg(math.asin(math.clamp(v.right.y, -1, 1)))))
			local pitch = math.deg(math.asin(math.clamp(-v.back.y, -1, 1)))
			if math.abs(pitch) > math.abs(maxPitch) then maxPitch = pitch where.p = string.format("%.0f,%.0f", v.pos.x, v.pos.z) end
			minUp = math.min(minUp, v.up.y)
			if v.sim.grounded == 0 then air += dt maxAir = math.max(maxAir, air) else air = 0 end
			for _, w in v.sim.wheels do if w.contact then surfaces[w.surfaceName] = (surfaces[w.surfaceName] or 0) + 1 end end
			-- walls
			local box = v.lay.boxes[#v.lay.boxes]
			local cf = frameOf(v) * CFrame.new(box.x, box.y + 0.5, box.z)
			for _, p in workspace:GetPartBoundsInBox(cf, Vector3.new(box.sx, math.max(box.sy - 1, 0.3), box.sz), over) do
				local n = p.Parent.Name .. "." .. p.Name
				if not v.hits[n] then v.hits[n] = string.format("%.0f,%.0f", v.pos.x, v.pos.z) end
			end
			if route.stop and v.pos.x > route.stop then done = true end
			if v.pos.y < -20 then print("   fell out of the map at", v.pos) break end
		end
		local s = "" for k, n in surfaces do s ..= k .. " " end
		local h = "" for k, n in v.hits do h ..= k .. "@" .. n .. " " end
		print(string.format("%-14s %s %.1f s, top %.0f, off line %.1f | bump max %.0f at %s, spikes %d | roll %.1f pitch %.1f at %s minUp %.2f | air %.2f scrape %.1f | %s%s", key, done and "ok  " or "STUCK", t, top, maxOff, maxA, where.a or "-", spikes, maxRoll, maxPitch, where.p or "-", minUp, maxAir, v.scrape, s, h ~= "" and "| TOUCH " .. h or ""))
		end
	end
	end
end
