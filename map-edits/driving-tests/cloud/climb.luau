-- Can a vehicle climb the mountains? Sends it over a hill from every side, full gas, on the real map with the game's
-- complete driving script.
--   pack.py climb.luau CARS=RazerXP [HILL=Cerro] [FROM=0,30,60] [RUN=84] [PASS=24] [PROPS=1] [TRACE=1] [KNOCKS=1]
-- HILL = Cerro, Sierra (from the city side), Back (over the sierra from behind, a cliff) or Dunas; for the last three FROM
-- says where: the x along the sierra, or the z of the dunes. LINE=x,z,x,z = any other line, from here over there
-- FROM = where it starts, degrees around the hill (0 = east, 90 = south); RUN = distance from the center where it
-- starts (the foot of the Cerro is at 72); PASS = how far beside the center it goes over (there is a monument on top)
-- PROPS=1 leaves cactuses, lamp posts and the like as solid as they are in the place. Without it only the terrain and
-- the buildings count. KNOCKS=1 says what the car hits hard, TRACE=1 [EVERY=15] shows the drive step by step.
-- UP=full gives it everything the garage sells for driving (motor, turbo, tires, lift kit).
local client = World.client()
World.withChassis = true
local hill = OPT.HILL or "Cerro"
local wild = { Cactus = true, Brazo = true, Tronco = true, Tallo = true, Post = true, Lamp = true, TowerPole = true, Banca = true, Leg = true }
if OPT.PROPS ~= "1" then
	for _, d in workspace.Map:GetDescendants() do if d:IsA("BasePart") and wild[d.Name] then d.CanCollide = false end end
end
local runs = {}
if OPT.LINE then
	for _, line in string.split(OPT.LINE, "/") do
		local n = string.split(line, ",")
		local a, b = Vector3.new(tonumber(n[1]), 0, tonumber(n[2])), Vector3.new(tonumber(n[3]), 0, tonumber(n[4]))
		table.insert(runs, { name = line, start = a, aim = b, far = (b - a).Magnitude - 2 })
	end
elseif hill == "Cerro" then
	local run, pass = tonumber(OPT.RUN or 84), tonumber(OPT.PASS or 24)
	local cx, cz = World.at("cerro", 140, 225)
	local c = Vector3.new(cx, 0, cz)
	for _, a in string.split(OPT.FROM or "0,30,60,90,120,150,180,210,240,270,300,330", ",") do
		local r = math.rad(tonumber(a))
		local out = Vector3.new(math.cos(r), 0, math.sin(r))
		table.insert(runs, { name = "from " .. a, start = c + out * run, aim = c + Vector3.new(-out.Z, 0, out.X) * pass, far = run * 1.9 })
	end
elseif hill == "Dunas" then
	for _, z in string.split(OPT.FROM or "202,220,238,264,282,298", ",") do
		local dx, dz = World.at("dunes", 0, tonumber(z))
		table.insert(runs, { name = "z " .. z, start = Vector3.new(484 + dx, 0, dz), aim = Vector3.new(530 + dx, 0, dz), far = 84 })
	end
else
	local back = hill == "Back"
	local _, dz = World.at("sierra", 0, 0)
	for _, x in string.split(OPT.FROM or "-740,-660,-580,-500,-420,-340,-260,-180,-60", ",") do
		table.insert(runs, { name = "x " .. x, start = Vector3.new(tonumber(x), 0, (back and -685 or -448) + dz), aim = Vector3.new(tonumber(x), 0, (back and -540 or -600) + dz), far = 190 })
	end
end
local LIFT = { Toro = 0.4, Pony = 0.4, Resortera = 0.5, Raptor = 1, OldPickup = 1, MamalonaUsada = 1, RazerXP = 0.6, Razer = 0.6, Canam = 0.6, Arenero = 0.6, Cuatrimoto = 0.5 }
local function upgrade(model)
	if OPT.UP ~= "full" then return end
	model:SetAttribute("MaxSpeed", math.floor((model:GetAttribute("MaxSpeed") or 48) * 1.33 + 0.5))
	model:SetAttribute("Accel", (model:GetAttribute("Accel") or 26) * 1.55)
	local lift, high = LIFT[model:GetAttribute("VehicleKey") or model:GetAttribute("RentalKind") or "Moto"], model:GetAttribute("RideHeight")
	if lift then model:SetAttribute("BaseRideHeight", high) model:SetAttribute("RideHeight", high + lift) model:SetAttribute("Grip", 1.22) end
end
for _, kind in string.split(OPT.CARS or "RazerXP", ",") do
	print("== " .. kind .. " on the " .. (OPT.LINE and "map" or hill))
	for _, run in runs do
		local start, aim = run.start, run.aim
		local dir = (aim - start).Unit
		World.top = tonumber(OPT.TOP or 60)
		local model = World.make(kind, start.X, start.Z, math.atan2(-dir.X, -dir.Z))
		if not OPT.LINE then
			-- a long vehicle must not start on top of the first rock: back until the ground under all of it is level
			local box, back = model.CuerpoColision.Size + Vector3.new(1, 0, 3), 0
			local free = RaycastParams.new()
			free.RespectCanCollide, free.FilterDescendantsInstances = true, { model }
			for k = 0, 30, 2 do
				local at = start - dir * k
				local floor = World.floor(at.X, at.Z)
				local hit = workspace:Blockcast(CFrame.lookAlong(Vector3.new(at.X, 45, at.Z), dir), Vector3.new(box.X, 1, box.Z), Vector3.new(0, -60, 0), free)
				if hit and floor < 3 and hit.Position.Y - floor < 0.8 then back = k break end      -- (not on a roof)
			end
			if back > 0 then
				start -= dir * back
				run = { name = run.name, far = run.far + back }
				World.bodies[model] = nil
				model:Destroy()
				model = World.make(kind, start.X, start.Z, math.atan2(-dir.X, -dir.Z))
			end
		end
		upgrade(model)
		World.sit(model)
		MOCK.pad = {}
		local logged = #World.log
		for _ = 1, 45 do World.step(1 / 60) end
		local chassis = model.Chassis
		local high, at, minUp, result, t, slow, crash, steep, moved = -99, nil, 1, nil, 0, 0, 0, 0, chassis.Position
		local topSpeed, best, up, bestT, air, room, aside, jolt, lastV = 0, 0, chassis.Position.Y, 0, 0, 99, 0, 0, chassis.AssemblyLinearVelocity
		-- what it hits hard on the way
		World.onHit = OPT.KNOCKS == "1" and function(m, b, hit, j, v, shape)
			if m ~= model or j < 5 then return end
			local cf = chassis.CFrame
			local p, w = cf:PointToObjectSpace(hit.Position), chassis.CFrame.LookVector
			print(string.format("      %.2f s: %s hit %s with %.0f at %.0f,%.0f y %.1f (on the car %.1f,%.1f,%.1f) normal %.2f,%.2f,%.2f, speed %.0f nose %.0f", t, shape.name, hit.Instance.Name, j, hit.Position.X, hit.Position.Z, hit.Position.Y, p.X, p.Y, p.Z, hit.Normal.X, hit.Normal.Y, hit.Normal.Z, v.Magnitude, math.deg(math.asin(w.Y))))
		end or nil
		while t < tonumber(OPT.TIME or 20) do
			local car = client.car()
			if not car then result = "NO CAR" break end
			local cf = chassis.CFrame * car.rig.frame
			local flat = Vector3.new(cf.Position.X, 0, cf.Position.Z)
			local target = (flat - start):Dot(dir) < (aim - start).Magnitude - 12 and aim or flat + dir * 30
			-- the way over the ground that leads there (on a wall that is up), like someone who watches the screen
			local way = car.sim.climb.n:Cross((target - flat).Unit:Cross(Vector3.yAxis))
			local err = math.atan2(way:Dot(cf.RightVector), way:Dot(cf.LookVector))
			World.pad(math.clamp(err * 1.6, -1, 1), 1, 0)
			World.step(1 / 60)
			t += 1 / 60
			local pos, v = chassis.Position, chassis.AssemblyLinearVelocity
			if pos.Y > high then high, at = pos.Y, pos end
			minUp = math.min(minUp, chassis.CFrame.UpVector.Y)
			topSpeed = math.max(topSpeed, v.Magnitude)
			crash = math.max(crash, car.crash)
			jolt = math.max(jolt, (v - lastV).Magnitude) lastV = v
			if v.Magnitude < 2 and t > 1 then slow += 1 / 60 end
			local s = car.sim
			if s.grounded == 0 then air += 1 / 60 end
			-- does the camera still see the car, and does it look the way it goes?
			local cam = workspace.CurrentCamera.CFrame
			if t > 1 then
				room = math.min(room, (cam.Position - pos).Magnitude)
				if (target - flat).Magnitude > 20 then aside = math.max(aside, math.deg(math.acos(math.clamp((cam.LookVector * Vector3.new(1, 0, 1)).Unit:Dot((target - flat).Unit), -1, 1)))) end
			end
			local n = Vector3.zero
			for _, w in s.wheels do if w.contact then n += w.contactNormal end end
			if n.Magnitude > 0.1 then steep = math.max(steep, math.deg(math.acos(math.clamp(n.Unit.Y, -1, 1)))) end
			if OPT.TRACE == "1" and math.floor(t * 60 + 0.5) % tonumber(OPT.EVERY or 6) == 0 then
				local ws, k = {}, s.climb
				for _, w in s.wheels do table.insert(ws, (w.contact and string.format("%d%%/%.1f", w.s / w.travel * 100, w.slipRatio) or "air") .. ((w.lift or 0) > 0.05 and string.format("^%.1f", w.lift) or "")) end
				print(string.format("   %.1f at %.0f,%.0f y %.1f speed %.0f nose %.0f up %.2f | wheels %s cut %.2f push %.0f crash %.1f%s | camera %.0f away, %.0f deg down", t, pos.X, pos.Z, pos.Y, s.forward, math.deg(math.asin(cf.LookVector.Y)), cf.UpVector.Y,
					table.concat(ws, " "), s.cut, s.longAcc or 0, car.crash, k and string.format(" steep %.2f dig %.2f plane %.0f", k.steep, k.dig, math.deg(math.acos(math.clamp(k.n.y, -1, 1)))) or "", (cam.Position - pos).Magnitude, -math.deg(math.asin(cam.LookVector.Y))))
			end
			if (pos - moved).Magnitude > 8 then result = string.format("PUT BACK from %.0f,%.0f y %.0f", moved.X, moved.Z, moved.Y) break end
			moved = pos
			local along = (Vector3.new(pos.X, 0, pos.Z) - start):Dot(dir)
			if along > best + 1 then best, bestT = along, t end
			if pos.Y > up + 1 then up, bestT = pos.Y, t end      -- straight up a wall is getting on too
			if along > run.far then result = "over" break end
			if t - bestT > 5 then result = "STUCK" break end
		end
		local h = {}
		for k, n in World.bodies[model].hits do table.insert(h, k .. "x" .. n) end
		print(string.format("%-9s %-6s %4.1f s  highest %4.1f  ends at %.0f,%.0f  steepest %2.0f deg  slow %.1f s  up %.2f  air %.1f s  top %2.0f  crash %2.0f  jolt %2.0f  camera %2.0f away, %2.0f aside  %s%s", run.name, result and string.match(result, "^%u+%s?%u*") or result or "SLOW", t, high, chassis.Position.X, chassis.Position.Z, steep, slow, minUp, air, topSpeed, crash, jolt, room, aside,
			result and #result > 6 and result or "", #h > 0 and "  TOUCHED " .. table.concat(h, " ") or ""))
		for i = logged + 1, #World.log do if not string.find(World.log[i], "Listo") then print("      message: " .. World.log[i]) end end
		World.stand(me)
		for _ = 1, 2 do World.step(1 / 60) end
		World.bodies[model] = nil
		model:Destroy()
		for _ = 1, 2 do World.step(1 / 60) end
	end
end
print(string.format("script time per frame: %.3f ms", World.cost / World.frames * 1000))
