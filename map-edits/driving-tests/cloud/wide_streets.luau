-- The wide streets (edit 014) in Roblox's own engine: is every lane free and flat, and how fast do the corners go?
--   pack.py wide_streets.luau WHAT=lanes [CARS=Toro] [ONLY=Main,Ware] [SPEED=140]     every lane of every street, both ways
--   pack.py wide_streets.luau WHAT=corners [CARS=Toro] [ONLY=Main]                    every corner, both ways, on the best line
-- Needs the map with wide streets. A wheel that is not on the asphalt (0.42 high) counts as off the street; the speed bumps
-- at the Mexican customs (Tope, 0.56 high) belong there.
assert(World.WIDE, "this map has no wide streets")
local client = World.client()
-- as in map-edits/014_wider_map/moves.luau: name, the way it runs, x0, x1, z0, z1, lane middles seen from the middle line
local TWO, THREE = { 7, 21 }, { 10, 24, 37 }
local STREETS = {
	{ "Boulevard", "x", -698, 800, -44, 44, THREE }, { "Expressway", "x", -832, -205, -222, -166, TWO },
	{ "Malecon", "x", 204, 788, -222, -166, TWO }, { "ArenaRoad_W", "x", -338, -56, 370, 426, TWO },
	{ "ArenaRoad_E", "x", 56, World.HIDDEN and 330 or 436, 370, 426, TWO }, { "Colonia", "x", 278, 482, 174, 218, { 11 } },
	{ "Calle_Arena_W", "z", -338, -282, -166, 370, TWO }, { "Main", "z", -538, -482, -494, 154, TWO },
	{ "Ware", "z", -698, -642, -494, -44, TWO }, { "Calle_Arena", "z", 222, 278, 44, 370, TWO },
	{ "Calle_Sur", "z", 204, 260, -166, -44, TWO }, { "Centro", "z", 482, 538, -404, 353, TWO },
	{ "Estadio", "z", 642, 698, -534, World.PLAZA and 44 or 252, TWO }, -- (since edit 022 it ends at the plaza)
}
-- the boulevard has palms in the middle (x from, to) and a customs on either side of the bridge
local PALMS, CUSTOMS = { { -458, -362 }, { 302, 458 } }, { -170, 205 }
-- radius of the round corners: 20, less where a wall stands close (TIGHTER in streets.luau)
local TIGHTER = { ["-642,-222"] = 16, ["-538,-222"] = 16, ["482,-44"] = 14, ["482,44"] = 14 }
local function chosen(name) if not OPT.ONLY then return true end for _, n in string.split(OPT.ONLY, ",") do if string.find(name, n, 1, true) then return true end end return false end
local under = RaycastParams.new()
under.RespectCanCollide, under.IgnoreWater = true, true
local bad = 0
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	local model = World.make(kind, -400, 24, -math.pi / 2)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	local chassis, car = model.Chassis, client.car()
	local height = chassis.Position.Y
	local box = model.CuerpoColision.Size
	local half = box.X / 2
	under.FilterDescendantsInstances = { model, me.Character }
	print(string.format("== %s, %.1f wide, %.1f long, top speed %d", kind, box.X, box.Z, model:GetAttribute("MaxSpeed")))
	local function start(x, z, dx, dz, speed)
		World.pad(0, 0, 0)
		chassis.CFrame = CFrame.lookAt(Vector3.new(x, height, z), Vector3.new(x + dx, height, z + dz))
		chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.new(dx, 0, dz) * speed, Vector3.zero
		World.bodies[model].hits = {}
		for _, w in car.sim.wheels do w.omega = speed / w.radius end -- rolling, not with locked wheels
	end
	-- what is wrong while it drives: wheels that leave the asphalt, bumps, things it touches
	local found, minUp, low, last, air
	local function fresh() found, minUp, low, last, air = {}, 1, math.huge, nil, 0 end
	local function eyes(c, t)
		if t < 0.35 then return end -- it is put down a little above the street
		local v = chassis.AssemblyLinearVelocity
		low = math.min(low, v.Magnitude)
		minUp = math.min(minUp, chassis.CFrame.UpVector.Y)
		if last and math.abs(v.Y - last) * 60 > 60 then found.jolt = found.jolt or string.format("jolt at %.0f, %.0f", chassis.Position.X, chassis.Position.Z) end
		last = v.Y
		local flying = 0
		for _, w in c.sim.wheels do
			local p = w.contactPos
			if w.contact and (p.Y > 0.55 or p.Y < 0.3) then
				local r = workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, -3, 0), under)
				local name = r and r.Instance.Name or "?"
				if name == "Tope" then continue end
				found[name] = found[name] or string.format("wheel on %s, %.2f high, at %.0f, %.0f", name, p.Y, p.X, p.Z)
			elseif not w.contact then flying += 1 end
		end
		-- a light wheel at the inside of a fast corner does not count, nor the hop over a speed bump
		air = flying > 1 and air + 1 or 0
		if air > 15 then found.air = found.air or string.format("in the air at %.0f, %.0f", chassis.Position.X, chassis.Position.Z) end
	end
	local function report()
		local t = {}
		for _, text in found do table.insert(t, text) end
		for k, n in World.bodies[model].hits do table.insert(t, "TOUCHED " .. k .. " x" .. n) end
		return t
	end
	if (OPT.WHAT or "lanes") == "lanes" then
		local n, sum = 0, 0
		for _, s in STREETS do
			if not chosen(s[1]) then continue end
			local along = s[2] == "x"
			local mid = along and (s[5] + s[6]) / 2 or (s[3] + s[4]) / 2
			local a, b = along and s[3] or s[5], along and s[4] or s[6]
			for _, dir in { 1, -1 } do
				for _, lane in s[7] do
					-- on the right: heading +x the right is +z, heading +z it is -x
					local side = mid + (along and dir or -dir) * lane
					local from, to = dir > 0 and a + 14 or b - 14, dir > 0 and b - 14 or a + 14
					local p, q = along and { from, side } or { side, from }, along and { to, side } or { side, to }
					fresh()
					start(p[1], p[2], along and dir or 0, along and 0 or dir, math.min(60, math.abs(to - from) / 3))
					local how, t, off = World.follow(client, { speed = tonumber(OPT.SPEED or 140), corner = 60, pts = { p, q } }, 1 / 60, eyes, 25)
					local r = report()
					n += 1 sum += math.abs(to - from)
					if how ~= "ok" or #r > 0 or off > 1.5 or minUp < 0.98 then
						bad += 1
						print(string.format("   %s lane %d heading %s%s: %s in %.1f s, %.1f off the line, leans to %.2f; %s", s[1], lane, dir > 0 and "+" or "-", s[2], how, t, off, minUp, table.concat(r, "; ")))
					end
				end
			end
		end
		print(string.format("   %d lanes, %d studs driven", n, sum))
	else
		local m, out = half + 1.5, half + 2.5 -- this far the middle of the car stays from the curb it turns around, and from the outer one
		-- first a stretch straight on, until the gearbox is in the gear for this speed
		fresh() start(-640, 24, 1, 0, 100)
		World.follow(client, { speed = 140, corner = 140, pts = { { -640, 24 }, { -200, 24 } } }, 1 / 60, nil, 8)
		local kinds, order = {}, { "between avenues", "from and to the boulevard", "beside the palms", "short street" }
		for _, k in order do kinds[k] = { n = 0, low = math.huge, bend = math.huge } end
		for _, sx in STREETS do
			for _, sz in STREETS do
				if sx[2] ~= "x" or sz[2] ~= "z" or not (chosen(sx[1]) or chosen(sz[1])) then continue end
				-- do they cross?
				if sz[4] < sx[3] or sz[3] > sx[4] or sx[6] < sz[5] or sx[5] > sz[6] then continue end
				local blvd = sx[1] == "Boulevard"
				local x0, x1 = sx[3], sx[4]
				if blvd then if sz[3] < 0 then x1 = CUSTOMS[1] else x0 = CUSTOMS[2] end end
				for _, east in { 1, -1 } do for _, north in { 1, -1 } do
					-- the block of this corner lies towards east (x), north (z)
					local cx, cz = east > 0 and sz[4] or sz[3], north > 0 and sx[6] or sx[5]
					local armX, armZ = (east > 0 and x1 or x0) - cx, (north > 0 and sz[6] or sz[5]) - cz
					armX, armZ = armX * east, armZ * north
					if armX < 60 or armZ < 60 then continue end
					local rc = TIGHTER[cx .. "," .. cz] or 20
					local palms -- how far from the crossing they begin on this side
					if blvd then for _, p in PALMS do local d = east > 0 and p[1] - cx or cx - p[2] if d > 0 and d < 100 then palms = d end end end
					for _, way in { 1, 2 } do
						-- way 1: out of the street along z into the one along x. The block is on the right or on the left of the car.
						local right = (east * north > 0) == (way == 1)
						local a, b = sz[4] - sz[3] - out, sx[6] - sx[5] - out
						-- beside the palms a car has its own half: the one next to the block when it turns right
						if palms and right then b = 44 - 3.1 - out end
						-- best line: from the outer edge past the corner to the outer edge. (R - rc - m)^2 = (R - a - rc)^2 + (R - b - rc)^2
						local A, B, C = rc + m, a + rc, b + rc
						local half_b, c = B + C - A, B * B + C * C - A * A
						local R = half_b + math.sqrt(math.max(half_b * half_b - c, 0))
						-- turning left it has to pass the end of the median, which is on the inside then
						if palms and not right then while (R - a - palms) ^ 2 + (R - b + 47.1) ^ 2 > (R - m) ^ 2 do R -= 1 end end
						local full = R
						R = math.min(R, armZ - 18 + b, armX - 18 + a) -- it has to be straight again before a street ends
						local kind = R < full - 3 and order[4] or palms and order[3] or blvd and order[2] or order[1]
						local ox, oz = cx - east * a + east * R, cz - north * b + north * R -- middle of the bend
						local arc = {}
						for i = 0, 24 do local w = math.rad(i * 90 / 24) table.insert(arc, { ox - east * R * math.cos(w), oz - north * R * math.sin(w) }) end
						local inZ, inX = math.min(armZ + b - R, 90), math.min(armX + a - R, 90)
						local pts = { { arc[1][1], arc[1][2] + north * (inZ - 14) } }
						for _, p in arc do table.insert(pts, p) end
						table.insert(pts, { arc[25][1] + east * (inX - 14), arc[25][2] })
						if way == 2 then local t = {} for i = #pts, 1, -1 do table.insert(t, pts[i]) end pts = t end
						local speed = math.min(tonumber(OPT.SPEED or 140), model:GetAttribute("MaxSpeed"), math.sqrt(R * 92))
						local p, q = pts[1], pts[2]
						local d = Vector3.new(q[1] - p[1], 0, q[2] - p[2]).Unit
						fresh()
						start(p[1], p[2], d.X, d.Z, speed)
						local how, _, off = World.follow(client, { speed = speed, corner = speed, pts = pts }, 1 / 60, eyes, 12)
						local r = report()
						local k = kinds[kind]
						k.n += 1 k.low = math.min(k.low, low) k.bend = math.min(k.bend, R)
						if how ~= "ok" or #r > 0 or minUp < 0.9 or OPT.ALL then
							if how ~= "ok" or #r > 0 or minUp < 0.9 then bad += 1 end
							print(string.format("   %s / %s corner at %.0f, %.0f, %s, %s: %s, bend %.0f, in at %.0f, never under %.0f, %.1f off the line, leans to %.2f; %s", sx[1], sz[1], cx, cz, right and "to the right" or "to the left", kind, how, R, speed, low, off, minUp, table.concat(r, "; ")))
						end
					end
				end end
			end
		end
		for _, name in order do local k = kinds[name] if k.n > 0 then print(string.format("   %s: %d ways round a corner, never under %.0f studs/s = %.0f mph (tightest bend %.0f)", name, k.n, k.low, k.low * 0.621, k.bend)) end end
	end
	World.pad(0, 0, 0) World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
	World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
