-- One vehicle on one route, frame by frame around the first strange moment.
--   pack.py trace.luau CAR=Renta_Canam ROUTE=McAllen [FROM=seconds] [TO=seconds]
local client = World.client()
local route = World.ROUTES[OPT.ROUTE]
local a, b = route.pts[1], route.pts[2]
local model = World.make(OPT.CAR, a[1], a[2], math.atan2(a[1] - b[1], a[2] - b[2]))
World.sit(model) MOCK.pad = {}
for _ = 1, 60 do World.step(1 / 60) end
local chassis = model.Chassis
local ring, printed, lastV = {}, 0, Vector3.zero
local from, to = tonumber(OPT.FROM or "-1"), tonumber(OPT.TO or "-1")
local hitText = ""
World.onHit = function(_, _, hit, j, _, s) if j < 1 then return end hitText ..= string.format(" HIT %s>%s n(%.2f,%.2f,%.2f) j%.0f", s.name, hit.Instance.Name, hit.Normal.X, hit.Normal.Y, hit.Normal.Z, j) end
local done = false
local r, t, off = World.follow(client, route, 1 / 60, function(car, now)
	if done then return end
	local cf, v, w = chassis.CFrame, chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity
	local ws = {}
	for i, x in car.sim.wheels do ws[i] = string.format("%s%.2f/%.0f", x.contact and "" or "-", x.s, x.N or 0) end
	local line = string.format("%.2fs at %.1f,%.2f,%.1f v %.0f (%.0f,%.0f,%.0f) spin %.1f,%.1f,%.1f up %.2f nose %.0f roll %.0f hand %.0f steer %.2f gas %.1f brake %.1f slide %.0f | %s%s", now, cf.Position.X, cf.Position.Y, cf.Position.Z, v.Magnitude, v.X, v.Y, v.Z, w.X, w.Y, w.Z, cf.UpVector.Y,
		math.deg(math.asin(cf.LookVector.Y)), math.deg(math.asin(cf.RightVector.Y)), car.sim.hand or 0, car.sim.steer or 0, car.sim.throttle or 0, car.sim.brake or 0, math.deg(car.sim.beta or 0), table.concat(ws, " "), hitText)
	hitText = ""
	table.insert(ring, line)
	if #ring > 28 then table.remove(ring, 1) end
	local odd = (v - lastV).Magnitude > 12 or cf.UpVector.Y < 0.6
	lastV = v
	if from >= 0 then
		if now >= from and now <= to then print(line) end
		if now > to then done = true end
	elseif printed == 0 and odd then
		for _, l in ring do print(l) end
		printed = 1
	elseif printed > 0 and printed < 25 then print(line) printed += 1
	elseif printed >= 25 then done = true end
end, tonumber(OPT.LIMIT or "40"))
print("ended", r, t, off)
