-- Every vehicle over the real map with the game's complete driving script, driven with a gamepad.
--   pack.py routes.luau CARS=Toro,Moto [ROUTES=McAllen,Strip]
local client = World.client()
-- the drag strip script takes the sand off the asphalt first (only that part of it runs here)
do
	local text = SRC["src/place/ServerScriptService/ArranconesCarrera.server.luau"]
	local a = string.find(text, "-- The dunes were", 1, true)
	local from = string.find(text, "\ndo\n", a, true)
	local to = string.find(text, "\nend\n", from, true)
	SRC.sand = "local ok = true\n" .. string.sub(text, from, to + 4)
	World.run("sand", RS)
	task.wait(0.6)
end
local TRACE = OPT.TRACE == "1"
if TRACE then
	World.onHit = function(model, b, hit, j, v, s)
		if j < 3 then return end
		local cf = b.chassis.CFrame
		print(string.format("      %s hit %s at %.0f,%.1f,%.0f normal %.2f,%.2f,%.2f push %.0f | car at %.0f,%.0f nose %.0f deg up, roll %.0f, speed %.0f vy %.0f, point on car %.1f,%.1f,%.1f", s.name, hit.Instance.Name, hit.Position.X, hit.Position.Y, hit.Position.Z,
			hit.Normal.X, hit.Normal.Y, hit.Normal.Z, j, cf.Position.X, cf.Position.Z, math.deg(math.asin(cf.LookVector.Y)), math.deg(math.asin(cf.RightVector.Y)), v.Magnitude, v.Y,
			cf:PointToObjectSpace(hit.Position).X, cf:PointToObjectSpace(hit.Position).Y, cf:PointToObjectSpace(hit.Position).Z))
	end
end
local order = string.split(OPT.ROUTES or "McAllen,Mochis,Oval,Strip,Return,Jump,BigRamp,Motocross", ",")
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	print("== " .. kind)
	for _, name in order do
		local route = World.ROUTES[name]
		local a, b = route.pts[1], route.pts[2]
		local model = World.make(kind, a[1], a[2], math.atan2(a[1] - b[1], a[2] - b[2]))
		World.sit(model)
		MOCK.pad = {}
		for _ = 1, 60 do World.step(1 / 60) end
		local chassis = model.Chassis
		local top, air, maxAir, minUp, helped, crash, gap, spikes, lastV = 0, 0, 0, 1, {}, 0, 0, 0, Vector3.zero
		local fin, surfaces = nil, {}
		local moved = chassis.Position
		local result, t, off = World.follow(client, route, 1 / 60, function(car, now)
			local v = chassis.AssemblyLinearVelocity
			top = math.max(top, v.Magnitude)
			if car.sim.grounded == 0 then air += 1 / 60 maxAir = math.max(maxAir, air) else air = 0 end
			minUp = math.min(minUp, chassis.CFrame.UpVector.Y)
			crash = math.max(crash, car.crash)
			if math.abs(v.Y - lastV.Y) * 60 > 60 then spikes += 1 end
			lastV = v
			if (chassis.Position - moved).Magnitude > 8 then table.insert(helped, string.format("moved at %.0f,%.0f", moved.X, moved.Z)) end
			moved = chassis.Position
			if name == "Strip" and not fin and chassis.Position.X > (World.at("strip", 860, 0)) then fin = now end
			-- does each tire really sit on the ground? (where the joint holds it against where the simulation touches)
			for i, w in car.sim.wheels do
				if w.contact then
					if TRACE and name == "Strip" and w.surfaceName == "sand" and (surfaces.sand or 0) < 12 then print("      sand at", w.contactPos, "wheel", i) end
					surfaces[w.surfaceName] = (surfaces[w.surfaceName] or 0) + 1
					local m = car.rig.wheels[i].motor
					local at = chassis.CFrame * (m.C0 * m.Transform * m.C1:Inverse())
					local low = (at.Position - w.contactPos):Dot(w.contactNormal) - w.radius
					gap = math.max(gap, math.abs(low))
				end
			end
		end, 75)
		local s, h = {}, {}
		for k in surfaces do table.insert(s, k) end
		for k, n in World.bodies[model].hits do table.insert(h, k .. "x" .. n) end
		print(string.format("%-10s %-5s %5.1f s  top %3.0f  off line %4.1f  air %.2f  tilt %.2f  jolts %d  crash %2.0f  tire gap %.2f  %s%s%s%s", name, result, t, top, off, maxAir, minUp, spikes, crash, gap, table.concat(s, "+"),
			fin and string.format("  finish %.2f s", fin) or "", #h > 0 and "  TOUCHED " .. table.concat(h, " ") or "", #helped > 0 and "  HELPED " .. table.concat(helped, " ") or ""))
		World.stand(me)
		for _ = 1, 2 do World.step(1 / 60) end
		World.bodies[model] = nil
		model:Destroy()
		for _ = 1, 2 do World.step(1 / 60) end
	end
end
print(string.format("script time per frame: %.3f ms before physics, %.3f ms before drawing", World.cost / World.frames * 1000, World.draw / World.frames * 1000))
for _, l in World.log do if not string.find(l, "Listo") then print("message:", l) end end
