-- The two streets that lead up to the rock in front of the drag strip (edit 015): who sees the yellow boards and brakes
-- 120 studs before has to stop without touching the rock; what happens to who does not brake is only written down.
--   pack.py rock_ends.luau CARS=Toro,OldPickup
assert(World.HIDDEN, "this map has no rock at the end of these streets")
local client = World.client()
World.strip()
local bad = 0
-- name, where the lane begins, the way it goes, how far it is to the rock's side of the street (end of the free part)
local LANES = {
	{ "Av. Centro Norte", Vector3.new(503, 0, 60), Vector3.new(0, 0, 1), 310 }, { "Av. Centro Norte", Vector3.new(489, 0, 60), Vector3.new(0, 0, 1), 310 },
	{ "Arena road", Vector3.new(60, 0, 405), Vector3.new(1, 0, 0), 290 }, { "Arena road", Vector3.new(60, 0, 419), Vector3.new(1, 0, 0), 280 },
}
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	local model = World.make(kind, 503, 100, 0)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	local chassis, car = model.Chassis, client.car()
	local height, v = chassis.Position.Y, model:GetAttribute("MaxSpeed")
	print(string.format("== %s, top speed %d", kind, v))
	for _, lane in LANES do
		local from, way, long = lane[2] + Vector3.new(0, height + 0.1, 0), lane[3], lane[4]
		for _, before in { 120, 80, 0 } do
			World.pad(0, 0, 0)
			chassis.CFrame = CFrame.lookAt(from, from + way)
			chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = way * v, Vector3.zero
			World.bodies[model].hits = {}
			for _, wheel in car.sim.wheels do wheel.omega = v / wheel.radius end
			local function gone() return (chassis.Position - from):Dot(way) end
			local at, stopped, minUp, high = 0, nil, 1, 0
			-- (the driver of the other tests, but from this place on the brake is down)
			local pad = World.pad
			World.pad = function(steer, gas, brake, b)
				if before > 0 and gone() > long - before then gas, brake = 0, 1 at = at > 0 and at or chassis.AssemblyLinearVelocity.Magnitude end
				if stopped then steer, gas, brake = 0, 0, 0 end -- (else it would go into reverse)
				pad(steer, gas, brake, b)
			end
			local to = from + way * 600
			World.follow(client, { speed = v, corner = v, pts = { { from.X, from.Z }, { to.X, to.Z } } }, 1 / 60, function()
				minUp, high = math.min(minUp, chassis.CFrame.UpVector.Y), math.max(high, chassis.Position.Y)
				if not stopped and at > 0 and chassis.AssemblyLinearVelocity.Magnitude < 2 then stopped = gone() end
			end, 8)
			World.pad = pad
			local hits, rock = {}, false
			for name, n in World.bodies[model].hits do table.insert(hits, name .. " x" .. n) if string.find(name, "Terrain") then rock = true end end
			local fine = before < 120 or (stopped and not rock)
			if not fine then bad += 1 end
			print(string.format("%s %s, lane at %.0f: %s | highest %.0f, up %.2f %s", fine and "ok  " or "!!! ", lane[1], way.X > 0 and from.Z or from.X,
				before == 0 and string.format("no braking: ends at %.0f, %.0f, %.0f", chassis.Position.X, chassis.Position.Y, chassis.Position.Z)
				or string.format("brakes %d before at %.0f studs/s: %s", before, at, stopped and string.format("stops %.0f before", long - stopped) or "does not stop"), high, minUp, table.concat(hits, "; ")))
		end
	end
	World.pad(0, 0, 0) World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
	World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
