-- The clandestine drag strip behind its rock (edit 015) in Roblox's own engine: in through the gap and the arch up to the
-- start line, the return lane with its bend, the turn back into the lanes, and out to the city again.
--   pack.py hidden_track.luau CARS=Toro,Pony [SPEED=120]
-- What the wheels stand on is written down: nothing but road, start area and dirt may show up, no rock, no sidewalk.
assert(workspace.Map:GetAttribute("PistaEscondida"), "this map has no hidden track")
local client = World.client()
World.strip()
local bad = 0
local under = RaycastParams.new()
under.RespectCanCollide, under.IgnoreWater = true, true
local function arc(cx, cz, r, a0, a1) -- angles in degrees: 0 = +x, 90 = +z
	local t = {}
	for i = 0, 18 do local a = math.rad(a0 + (a1 - a0) * i / 18) table.insert(t, { cx + r * math.cos(a), cz + r * math.sin(a) }) end
	return t
end
local function join(...) -- (a point twice in a row has no direction)
	local t = {}
	for _, l in { ... } do for _, p in l do local q = t[#t] if not q or math.abs(p[1] - q[1]) + math.abs(p[2] - q[2]) > 0.1 then table.insert(t, p) end end end
	return t
end
-- name, speed on the straight parts, speed at the start, slow places { x, z, reach, speed }, points
local FAST = tonumber(OPT.SPEED or 110)
local E = World.EAST
local WAYS = {
	{ "in: Arena road, gap, arch, lane 3", 60, 50, { { 410, 400, 70, 30 }, { 440, 470, 45, 26 } },
		join({ { 200, 405 }, { 320, 405 }, { 366, 384 }, { 396, 384 } }, arc(400, 408, 24, -90, 0), { { 425, 440 }, { 425, 452 } }, arc(449, 452, 24, 180, 90), { { 452, 477 }, { 460, 479 } }) },
	{ "back: end of the strip, return lane, bend", FAST, 30, { { 1150 + E, 440, 60, 28 }, { 440, 435, 60, 45 } },
		{ { 1100 + E, 472 }, { 1132 + E, 470 }, { 1148 + E, 456 }, { 1151 + E, 426 }, { 1144 + E, 409 }, { 1126 + E, 403 }, { 560, 403 }, { 480, 435 }, { 452, 435 } } },
	{ "turn: from the lane into lane 3", 34, 34, { { 440, 455, 45, 26 } }, join({ { 520, 419 }, { 480, 435 }, { 455, 435 } }, arc(452, 457, 22, -90, -270), { { 460, 479 } }) },
	{ "turn: from the lane into lane 2", 26, 26, { { 440, 450, 45, 20 } }, join({ { 520, 419 }, { 480, 435 }, { 440, 435 } }, arc(436, 450, 15, -90, -270), { { 460, 465 } }) },
	{ "out: from the lane through the arch to the city", 45, 34, { { 425, 415, 62, 24 } }, join({ { 520, 419 }, { 480, 435 }, { 446, 435 } }, arc(445, 415, 20, 90, 180), { { 425, 404 } }, arc(405, 404, 20, 0, -90), { { 366, 384 }, { 200, 384 } }) },
}
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	local model = World.make(kind, 300, 405, -math.pi / 2)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	local chassis, car = model.Chassis, client.car()
	local height, box = chassis.Position.Y, model.CuerpoColision.Size
	under.FilterDescendantsInstances = { model, me.Character }
	print(string.format("== %s, %.1f wide, %.1f long, top speed %d", kind, box.X, box.Z, model:GetAttribute("MaxSpeed")))
	for _, w in WAYS do
		local pts, speed = w[5], math.min(w[2], model:GetAttribute("MaxSpeed"))
		local route = { speed = speed, corner = 24, pts = pts }
		local d = Vector3.new(pts[2][1] - pts[1][1], 0, pts[2][2] - pts[1][2]).Unit
		World.pad(0, 0, 0)
		chassis.CFrame = CFrame.lookAt(Vector3.new(pts[1][1], height + 0.1, pts[1][2]), Vector3.new(pts[1][1], height + 0.1, pts[1][2]) + d)
		chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = d * math.min(w[3], speed), Vector3.zero
		World.bodies[model].hits = {}
		for _, wheel in car.sim.wheels do wheel.omega = math.min(w[3], speed) / wheel.radius end
		local on, low, high, minUp, last, jolt, top, slow = {}, math.huge, -math.huge, 1, nil, 0, 0, math.huge
		local how, t, off = World.follow(client, route, 1 / 60, function(c, time)
			route.speed = speed
			for _, slow in w[4] do if math.sqrt((chassis.Position.X - slow[1]) ^ 2 + (chassis.Position.Z - slow[2]) ^ 2) < slow[3] then route.speed = math.min(route.speed, slow[4]) end end
			if time < 0.4 then return end
			local v = chassis.AssemblyLinearVelocity
			top, slow = math.max(top, v.Magnitude), math.min(slow, v.Magnitude)
			minUp = math.min(minUp, chassis.CFrame.UpVector.Y)
			if last then jolt = math.max(jolt, math.abs(v.Y - last) * 60) end
			last = v.Y
			for _, wheel in c.sim.wheels do
				local p = wheel.contactPos
				if wheel.contact then
					low, high = math.min(low, p.Y), math.max(high, p.Y)
					local r = workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, -3, 0), under)
					local name = r and (r.Instance == workspace.Terrain and "TERRAIN " .. r.Material.Name or r.Instance.Name) or "?"
					on[name] = (on[name] or 0) + 1
				end
			end
		end, 45)
		local ground, wrong = {}, {}
		for name, n in on do
			table.insert(ground, name .. " " .. n)
			if string.find(name, "TERRAIN") or string.find(name, "Banqueta") or string.find(name, "Orilla") or name == "?" then table.insert(wrong, name) end
		end
		for name, n in World.bodies[model].hits do table.insert(wrong, "TOUCHED " .. name .. " x" .. n) end
		table.sort(ground)
		local fine = how == "ok" and #wrong == 0 and minUp > (kind == "Moto" and 0.8 or 0.9) -- (a motorcycle leans)
		if not fine then bad += 1 end
		print(string.format("%s %s: %s in %.1f s, %.0f to %.0f studs/s, %.1f off the line, ground %.2f to %.2f high, leans to %.2f, bump %.0f %s", fine and "ok  " or "!!! ", w[1], how, t, slow, top, off, low, high, minUp, jolt, table.concat(wrong, "; ")))
		print("       on " .. table.concat(ground, ", "))
	end
	-- somebody comes back at full speed and brakes late: where does the car stop?
	for _, from in { 640, 600, 560 } do
		local v = model:GetAttribute("MaxSpeed")
		World.pad(0, 0, 0)
		chassis.CFrame = CFrame.lookAt(Vector3.new(900, height + 0.1, 403), Vector3.new(800, height + 0.1, 403))
		chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.new(-v, 0, 0), Vector3.zero
		World.bodies[model].hits = {}
		for _, wheel in car.sim.wheels do wheel.omega = v / wheel.radius end
		local pts = { { 900, 403 }, { 560, 403 }, { 480, 435 }, { 380, 435 } }
		local at, stopped = 0, nil
		-- (the same driver, but from this place on the brake is down)
		local pad = World.pad
		World.pad = function(steer, gas, brake, b) if chassis.Position.X < from then gas, brake = 0, 1 at = at > 0 and at or chassis.AssemblyLinearVelocity.Magnitude end if stopped then steer, gas, brake = 0, 0, 0 end pad(steer, gas, brake, b) end
		World.follow(client, { speed = v, corner = v, pts = pts }, 1 / 60, function() if not stopped and at > 0 and chassis.AssemblyLinearVelocity.Magnitude < 2 then stopped = chassis.Position end end, 9)
		World.pad = pad
		local hits = {} for name, n in World.bodies[model].hits do table.insert(hits, name .. " x" .. n) end
		print(string.format("     full speed, brakes from x %d on at %.0f studs/s: %s %s", from, at, stopped and string.format("stops at x %.0f, z %.0f", stopped.X, stopped.Z) or string.format("does not stop, last at x %.0f, z %.0f", chassis.Position.X, chassis.Position.Z), table.concat(hits, "; ")))
	end
	World.pad(0, 0, 0) World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
	World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
