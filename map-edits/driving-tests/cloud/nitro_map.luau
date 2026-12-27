-- Nitro on the real map: room to stop after the drag strip, and where the big ramp throws a car that comes with nitro.
--   pack.py nitro_map.luau CARS=Toro,Pony [WITH=Motor3,Turbo2,NitroCasero1] [NITRO=no] [LATE=0.5]
--   LATE = seconds after the finish line until the driver brakes (nitro and gas on until then)
World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { apply = apply, key = vehicleKey, vehicles = VEH }")
local G = MOCK.garage
local client = World.client()
do -- the drag strip without its sand, and with the wall behind its net
	local text = SRC["src/place/ServerScriptService/ArranconesCarrera.server.luau"]
	local from = string.find(text, "\ndo\n", string.find(text, "-- The dunes were", 1, true), true)
	SRC.sand = string.sub(text, from, string.find(text, "\nlocal START_X", from, true))
	World.run("sand", RS)
	task.wait(0.6)
end
local parts = {}
for name, level in string.gmatch(OPT.WITH or "", "(%a+)(%d)") do parts[name] = tonumber(level) end
local nitro, pad = false, World.pad
World.pad = function(steer, gas, brake, buttons) return pad(steer, gas, brake, nitro and { "ButtonX" } or buttons) end
local hits
World.onHit = function(_, _, hit, j, v)
	if j < 12 or not hits then return end
	local name = hit.Instance.Name .. (hit.Instance.Parent and "<" .. hit.Instance.Parent.Name or "")
	if hits[name] and hits[name].j >= j then return end
	hits[name] = { j = math.floor(j), at = hit.Position }
end
local function touched() local t = {} for n, h in hits do table.insert(t, string.format("%s (%d, at %.0f, %.1f, %.0f)", n, h.j, h.at.X, h.at.Y, h.at.Z)) end return #t > 0 and table.concat(t, ", ") or "nothing" end
local function on(kind, x, z, dx, dz)
	local model = World.make(kind, x, z, math.atan2(-dx, -dz))
	G.apply(model, { lv = {}, ilv = parts, own = {}, sel = {}, isel = {} }, G.key(model))
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	hits = {}
	return model
end
local function away(model)
	nitro = false World.pad(0, 0, 0) World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
	World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
end
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	-- the drag strip: nitro from the line, brakes at META (x 860)
	local model = on(kind, 336, 389, 1, 0)
	nitro = OPT.NITRO ~= "no"
	local how, t = World.follow(client, World.ROUTES.Strip, 1 / 60, nil, 20)
	local car = client.car()
	local trap = car.sim.forward
	local far, slow, high = 0, nil, 0
	for _ = 1, math.floor((tonumber(OPT.LATE) or 0) * 60) do
		World.pad(0, 1, 0) World.step(1 / 60)
		far, high = math.max(far, car.chassis.Position.X), math.max(high, car.chassis.Position.Y)
	end
	nitro = false
	for i = 1, 60 * 9 do
		World.pad(0, 0, car.sim.forward > 1 and 1 or 0) World.step(1 / 60)
		far, high = math.max(far, car.chassis.Position.X), math.max(high, car.chassis.Position.Y)
		if not slow and car.sim.speed < 2 then slow = i / 60 end
	end
	local p = car.chassis.Position
	print(string.format("== %s, top speed %d: strip %s in %.2f s, %.0f km/h at META; brakes: stops in %s s at x %.0f (z %.0f, y %.1f), furthest x %.0f, highest %.1f, upright %.2f; hits %s", kind, model:GetAttribute("MaxSpeed"), how, t, trap, slow and string.format("%.1f", slow) or "-", p.X, p.Z, p.Y, far, high, car.chassis.CFrame.UpVector.Y, touched()))
	away(model)
	if OPT.LATE then continue end
	-- the big ramp, already at top speed when the nitro opens
	model = on(kind, 805, 100, 0, 1)
	car = client.car()
	car.chassis.AssemblyLinearVelocity = Vector3.new(0, 0, model:GetAttribute("MaxSpeed") * 0.9)
	nitro = OPT.NITRO ~= "no"
	local left, land, landed, fast
	high, fast = 0, 0
	World.follow(client, { speed = 400, corner = 400, pts = { { 805, 100 }, { 805, 274 }, { 805, 491 }, { 805, 900 } } }, 1 / 60, function(c, now)
		local q = c.chassis.Position
		high = math.max(high, q.Y) fast = math.max(fast, c.sim.speed)
		if c.sim.airTime > 0.3 and q.Y > 8 and not left then left = q.Z end
		if left and not land and c.sim.grounded > 0 and c.sim.airTime == 0 then land, landed, nitro = q.Z, now, false end
		if landed and now > landed + 0.1 then World.pad(0, 0, 1) end
	end, 5)
	for _ = 1, 60 * 5 do World.pad(0, 0, car.sim.forward > 1 and 1 or 0) World.step(1 / 60) end
	p = car.chassis.Position
	print(string.format("   big ramp: %.0f km/h, %.0f studs high, in the air from z %s, lands at z %s, ends at (%.0f, %.1f, %.0f), upright %.2f; hits %s", fast, high, left and string.format("%.0f", left) or "-", land and string.format("%.0f", land) or "-", p.X, p.Y, p.Z, car.chassis.CFrame.UpVector.Y, touched()))
	away(model)
end
print("DONE")
