-- Does the stream pay for what the player does with a car? The streaming script's own code watches the drives.
--   pack.py rewards.luau CARS=Toro,Moto [ONLY=donuts]
local bad = 0
local client = World.client()
local crowd = World.crowd()
local fresh, eyes, events = crowd.fresh, crowd.eyes, crowd.events
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	local line = { "== " .. kind }
	for _, name in OPT.ONLY == "donuts" and {} or { "McAllen", "Mochis", "Jump", "BigRamp", "Motocross" } do
		local route = World.ROUTES[name]
		local a, b = route.pts[1], route.pts[2]
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
		local model = World.make(kind, a[1], a[2], math.atan2(-d.X, -d.Z))
		World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
		fresh()
		World.follow(client, route, 1 / 60, eyes, 32)
		table.insert(line, "   " .. name .. ": " .. events())
		World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
		World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
	end
	-- donuts on the arena floor: 10 seconds of gas + DERRAPE + full steering, begun standing (a tight circle) and rolling (a wide one)
	for _, from in { "standing", "rolling" } do
		World.pad(0, 0, 0)
		local bx, bz = World.at("burnout", -872, 32)
		local model = World.make(kind, bx, bz, 0)
		World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
		local function speed() return (model.Chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude end
		if from == "rolling" then for _ = 1, 180 do World.pad(0, 1, 0) World.step(1 / 60) if speed() >= 20 then break end end end
		fresh()
		local spin, slow, count, c0, far, fast = 0, 0, 0, model.Chassis.Position, 0, 0
		for i = 1, 600 do
			World.pad(1, 1, 0, { "ButtonA" })
			World.step(1 / 60) eyes()
			if i > 90 then
				local w, v = math.abs(model.Chassis.AssemblyAngularVelocity.Y), speed()
				spin += w count += 1
				if not (w > 1.0 and v > 6) then slow += 1 end
				far, fast = math.max(far, (model.Chassis.Position - c0).Magnitude), math.max(fast, v)
			end
		end
		local paid = events()
		table.insert(line, string.format("   donuts from %s: %s | turning %.1f rad/s at up to %.0f, counts as a donut for the arena %.0f%% of the time, stays within %.0f studs", from, paid, spin / count, fast, 100 - slow / count * 100, far))
		if not string.find(paid, "dona", 1, true) then bad += 1 table.insert(line, "   !!! the stream pays nothing for these donuts") end
		World.pad(0, 0, 0)
		World.stand(me) for _ = 1, 30 do World.step(1 / 60) end
		World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
	end
	print(table.concat(line, "\n"))
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
