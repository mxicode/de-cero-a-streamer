-- The parachute behind the finish line of the drag strip (Chute): when it opens, how fast it brings the car down, what the
-- driver sees of it, and that everybody else sees it too. Any vehicle, at the speeds the fastest ones get there with.
--   pack.py chute.luau CAR=Toro
local bad = 0
local function ok(good, text) print((good and "ok   " or "!!!  ") .. text) if not good then bad += 1 end return good end
local function f(x, d) return string.format("%." .. (d or 0) .. "f", x) end
World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { apply = apply, key = vehicleKey, vehicles = VEH }")
local G = MOCK.garage
local client = World.client()
World.strip()
local Chute, Others = require(World.Vehicle.Chute), require(World.Vehicle.Others)
local other = World.fakePlayer("Otro", 888) -- somebody who watches
table.insert(MOCK.Players.list, other)
local SX, SZ = World.at("strip", 0, 0) -- (the numbers here are those of the strip before it moved and before it got longer)
SX += World.LINE
other.Character:PivotTo(CFrame.new(900 + SX, 6, 440 + SZ))
other.viewer = World.Signal()
local viewer = Others.new(nil)
viewer:listen({ OnClientEvent = other.viewer })
local touched, hardest = nil, 0
World.onHit = function(_, _, hit, j, _, s)
	hardest = math.max(hardest, j)
	if j > 8 and not touched then touched = string.format("%s of the car on %s at x %.0f (%.0f)", s.name, hit.Instance.Name, hit.Position.X, j) end
end

local kind = OPT.CAR or "Toro"
local model = World.make(kind, 700 + SX, 389 + SZ, -math.pi / 2)
G.apply(model, { lv = {}, ilv = { Motor = 3, Turbo = 2, NitroCasero = 1 }, own = {}, sel = {}, isel = {} }, G.key(model))
World.sit(model)
for _ = 1, 60 do World.step(1 / 60) end
local chassis, car = model.Chassis, client.car()
local cf, size = model:GetBoundingBox()
local reach = (cf.Position - chassis.Position):Dot(chassis.CFrame.LookVector) + size.Z / 2
local height = chassis.Position.Y
local eye = World.camera
local function clothes() local n = 0 for _, d in workspace:GetChildren() do if d.Name == "Paracaidas" then n += 1 end end return n end
local function screenY(p) local q = eye.CFrame:PointToObjectSpace(p) local half = MOCK.view.Y / 2 return q.Z < -0.5 and half + q.Y / q.Z * half / math.tan(math.rad(eye.FieldOfView) / 2) or math.huge end
-- puts the car at x, z, going dx (+1 or -1) at this speed, keeps the speed up to `hold`, then the driver does what `how` says
local function run(x, z, dx, speed, hold, how, seconds, watch)
	x, z, hold = x + SX, z + SZ, hold + SX
	World.pad(0, 0, 0)
	chassis.CFrame = CFrame.new(x, height, z) * CFrame.Angles(0, -dx * math.pi / 2, 0)
	chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.new(dx * speed, 0, 0), Vector3.zero
	client.cam:start(model, chassis)
	client.bottle().charge = 1
	local free
	for i = 1, seconds * 60 do
		if not free and (chassis.Position.X - hold) * dx < 0 then
			local v = chassis.AssemblyLinearVelocity
			chassis.AssemblyLinearVelocity = Vector3.new(dx * speed, v.Y, v.Z)
		elseif not free then free = true touched, hardest = nil, 0 end
		local h = free and how or "gas"
		World.pad(0, (h == "gas" or h == "nitro") and 1 or 0, h == "brake" and 1 or 0, h == "nitro" and { "ButtonX" } or nil)
		World.step(1 / 60)
		viewer:update(1 / 60, nil)
		if watch then watch(i / 60) end
	end
end

print(string.format("== %s: opens above %d km/h, down to %d at x %d", kind, Chute.Speed, Chute.Slow, Chute.To))
local LINE = 860 + SX - reach -- where the chassis is when the nose crosses META
local HOLD = 871 -- the speed is kept up to there, also by those that can't go that fast by themselves
for _, case in { { 153, "gas" }, { 205, "nitro" }, { 205, "none" }, { 240, "brake" }, { 285, "nitro" }, { 285, "brake" }, { 315, "nitro" }, { 322, "nitro" }, { 322, "brake" } } do
	local speed, how = case[1], case[2]
	if speed > model:GetAttribute("MaxSpeed") * model:GetAttribute("NitroPower") * 1.04 then continue end -- (this one never gets that fast)
	local chute, before, heard = client.chute(), client.chute().opened, #MOCK.sent
	local x0, x1, vEnd, most, low, high, left, top, back, pushed, late = nil, nil, 0, 0, math.huge, 0, 0, math.huge, -math.huge, 0, 0
	local after = {}
	run(560, 389, 1, speed, HOLD, how, 311 / speed + 3, function(t)
		local p, v = chassis.Position, car.sim.forward
		if chute.open and not x0 then x0 = p.X after.t, after.z = t, p.Z end
		if x0 and not x1 and not chute.open then x1, vEnd = p.X, v after.off, after.touched = t, touched end
		if chute.open then
			pushed = math.max(pushed, car.sim.throttle * (t > after.t + 0.2 and 1 or 0)) late = math.max(late, car.sim.nitro * (t > after.t + 0.3 and 1 or 0))
			most = math.max(most, Chute.need(p.X, v))
			local bottom = math.huge
			for _, part in chute.panels do
				for x = -1, 1, 2 do for y = -1, 1, 2 do bottom = math.min(bottom, (part.CFrame * Vector3.new(x * part.Size.X / 2, y * part.Size.Y / 2, 0)).Y) end end
			end
			if t > after.t + 0.35 then
				low = math.min(low, bottom)
				local y = screenY(chute.middle + p - (after.p or p)) -- (the picture is drawn after the car has moved)
				top, back = math.min(top, y), math.max(back, y)
			end
			local seen = viewer.cars[model]
			after.both = after.both or clothes() == 2 and seen ~= nil and seen.chute ~= nil and seen.chute.open
		end
		after.p = p
		if x1 and not after.speed and t > after.off + 0.4 then after.speed = v end
		if x1 and not after.gone and clothes() == 0 then after.gone = t - after.off end
		if x0 and not x1 then left, high = math.max(left, math.abs(p.Z - after.z)), math.max(high, p.Y) end
	end)
	print(string.format("-- %d km/h at META, then %s: opens at x %s, pulls %d studs/s2 at most, lets go at x %s with %d km/h; the middle of the cloth is at %s to %s px (the gauges begin at %d), its hem %s above the road",
		speed, how, x0 and f(x0) or "-", most, x1 and f(x1) or "-", vEnd, f(top), f(back), client.dash:top(), f(low - (height - (model:GetAttribute("RideHeight") or 1.35)), 1)))
	if ok(x0 ~= nil and x1 ~= nil and chute.opened == before + 1, "it opens once and lets go") then
		ok(x0 + reach > 872 + SX, "after the speed at META has been measured (nose at x " .. f(x0 + reach) .. ")")
		ok(x1 < Chute.To + 6 and vEnd < 64, "slow enough before the turn to the return lane")
		ok(after.touched == nil and left < 3 and high < height + 1, string.format("straight, on its wheels, touches nothing (%.1f to the side, %.1f up)", left, high - height) .. (after.touched and ": " .. after.touched or ""))
		ok(pushed < 0.2 and late < 0.1, "the engine and the nitro rest while it is out")
		ok(top > 0 and back < client.dash:top() + 6, "the driver sees it, above the gauges")
		ok(low > 0.02 + height - (model:GetAttribute("RideHeight") or 1.35), "the cloth does not touch the road")
		ok(after.both == true, "the other player sees one too")
		ok(after.gone ~= nil and after.gone < 1.2 and chassis:FindFirstChild("Paracaidas") == nil, "and then it is gone")
		if how == "nitro" or how == "gas" then ok(after.speed ~= nil and after.speed > vEnd + 3, "the gas works again (" .. f(vEnd) .. " to " .. f(after.speed or 0) .. " km/h)") end
	end
end
ok((MOCK.Players.LocalPlayer:GetAttribute("Paracaidas") or 0) == client.chute().opened, "the chat hears of every one")
-- and where it has no business
local n = client.chute().opened
local function never(text, ...) run(...) ok(client.chute().opened == n and clothes() == 0, "stays closed: " .. text) end
never("148 km/h at META", 560, 389, 1, 148, HOLD, "brake", 3.6)
never("250 km/h before META", 420, 389, 1, 250, 800, "brake", 1.4)
never("250 km/h on the return lane", 960, 327, -1, 250, 500, "brake", 1.6)
never("250 km/h on the highway", -300 - SX, (World.WIDE and 24 or 8) - SZ, 1, 250, 300 - SX, "brake", 2)
-- the car goes away while it is out
run(560, 389, 1, 205, HOLD, "none", 1.9)
ok(client.chute().open and clothes() == 2, "out again")
World.stand(me) World.bodies[model] = nil model:Destroy()
for _ = 1, 40 do World.step(1 / 60) viewer:update(1 / 60, nil) end
ok(clothes() == 0, "a car that is gone leaves nothing behind")
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
