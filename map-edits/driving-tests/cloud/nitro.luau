-- Nitro in Roblox's own engine, with the garage's own code: every vehicle comes with its bottle and a flame at each end of its
-- exhaust, and each level (2 and 3 from the garage, 4 = Chuy's) is faster, burns longer flames in its own colors, is heard,
-- and the chat hears which one it was.      pack.py nitro.luau CARS=Toro,Pony [LEVELS=1,2,3,4]
World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { apply = apply, key = vehicleKey, vehicles = VEH }")
local G = MOCK.garage
local Specs = require(World.Vehicle.Specs)
local client, crowd = World.client(), World.crowd()
World.slab()
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end end
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local function run(seconds, each) for i = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) crowd.eyes() if each then each(i / 60) end end end
local PARTS = { {}, { Nitro = 1 }, { Nitro = 2 }, { Nitro = 2, NitroCasero = 1, Escape = 1, EscapeDirecto = 1 } }
local HOLDS = { NitroPower = "power", NitroAccel = "accel", NitroTime = "time", NitroRecharge = "recharge", NitroPush = "push" }
local X = 0

for _, kind in string.split(OPT.CARS or "Toro", ",") do
	X += 60
	local model = World.make(kind, X, 900, 0)
	local chassis, key = model.Chassis, G.key(model)
	local moped = key == "Moto"
	local function install(parts) G.apply(model, { lv = {}, ilv = parts, own = {}, sel = {}, isel = {} }, key) end
	local function a(n) return model:GetAttribute(n) end
	local function holds(level) -- the numbers it drives with are the ones in Specs
		local want = Specs.bottle(key, level)
		local ok = a("NitroNivel") == level and (a("NitroCasero") == true) == (level == 4)
		for name, field in HOLDS do ok = ok and a(name) ~= nil and math.abs(a(name) - want[field]) < 1e-4 end
		check(ok, "it does not hold the bottle of level " .. level)
		return want
	end
	-- the ends of the exhaust, seen from the chassis
	local function ends()
		local list, text = {}, {}
		for _, d in model.GarageExtras:GetDescendants() do
			if d.Name == "Flama" then
				local at = chassis.CFrame:ToObjectSpace(d.WorldCFrame)
				local back = -at.LookVector
				table.insert(list, { at = at, back = back, part = d.Parent })
				table.insert(text, string.format("(%.2f, %.2f, %.2f)%s", at.X, at.Y, at.Z, d.Parent.Transparency < 1 and " " .. d.Parent.Name or ""))
				check(at.Z > 1.2 and back.Z > 0.7, "a flame points at the car: " .. text[#text] .. " towards " .. tostring(back))
			end
		end
		return list, table.concat(text, " ")
	end
	-- nobody buys anything: the garage's own round (once a second) has to give it its bottle
	check(a("NitroPower") == nil and a("GarageSig") == nil, "it has nitro before the garage saw it")
	task.wait(1.2)
	check(a("GarageSig") ~= nil, "the garage did not look at it")
	local top = model:GetAttribute("MaxSpeed")
	print(string.format("== %s (%s): %s km/h by itself; its nitro: %sx, pull %sx, %s s, full again in %s s", kind, key, tostring(top), tostring(a("NitroPower")), tostring(a("NitroAccel")), tostring(a("NitroTime")), tostring(a("NitroRecharge"))))
	holds(1)
	World.sit(model) run(1.5) task.wait(0.4) run(0.2)
	local fx, car = client.fx(), client.car()
	local sim, eye = car.sim, World.camera
	local pipes, where = ends()
	print("   flames at " .. where)
	check(fx.fire ~= nil and #fx.fire == #pipes and fx.jet ~= nil, "nothing is ready before the first time")
	local function burning()
		local on, light = 0, 0
		for _, x in fx.fire do if x.body.Enabled and x.core.Enabled and x.loose.Enabled then on += 1 end end
		for _, l in fx.lights do if l.light.Enabled and l.light.Brightness > 0.3 then light += 1 end end
		return on, light
	end
	check(burning() == 0, "it burns by itself")

	-- flat out, then the whole bottle, once for every level
	local before, first = {}, true
	for level in string.gmatch(OPT.LEVELS or "1,2,3,4", "%d") do
		level = tonumber(level)
		if level > 1 then install(PARTS[level]) end
		local want = holds(level)
		if first then -- all the way from standing
			World.key("W", true) run(top > 90 and 9 or 7)
		else -- back to where the floor begins, as fast as it was
			chassis.CFrame += Vector3.new(0, 0, 900 - chassis.Position.Z)
			client.cam:start(model, chassis)
			run(1)
		end
		local cruise = sim.forward
		client.bottle().charge = 1
		crowd.fresh()
		local peak, on, light, longest, gas, fire, played = 0, 0, 0, 0, 0, 0, false
		local low, shown = client.dash:top(), -math.huge
		World.key("N", true)
		run(want.time + 0.3, function(t)
			-- the camera: a second later the gauges must not cover the flames
			if t > 1 and sim.nitro > 0.5 then
				for _, x in fx.fire do
					local p = eye.CFrame:PointToObjectSpace(x.at.WorldCFrame:PointToWorldSpace(x.to * x.long * 0.87)) -- (without the shiver)
					local half = MOCK.view.Y / 2
					shown = math.max(shown, half + p.Y / p.Z * half / math.tan(math.rad(eye.FieldOfView) / 2))
				end
			end
			peak = math.max(peak, sim.forward)
			local n, l = burning()
			on, light = math.max(on, n), math.max(light, l)
			for _, x in fx.fire do
				if (fx.lit or 0) > 0.6 then longest = math.max(longest, (x.tip.WorldPosition - x.at.WorldPosition).Magnitude) end
				if x.body.Enabled then check((x.tip.WorldPosition - x.from.WorldPosition):Dot(-x.at.WorldCFrame.LookVector) > 0, "the jet points into the pipe") end
			end
			gas, fire, played = math.max(gas, fx.jet.gas.Volume), math.max(fire, fx.jet.flame.Volume), played or fx.jet.flame.Playing
		end)
		World.key("N", nil)
		run(0.5)
		local still, list = burning(), ends()
		-- the color in the middle of the jet: blue, or Chuy's
		local middle = Color3.new()
		for _, k in fx.fire[1].body.Color.Keypoints do if k.Time < 0.62 then middle = k.Value end end
		local seen = crowd.events()
		print(string.format("   level %d: %.0f -> %.0f km/h (%.2fx); %d of %d pipes on fire (up to %.1f studs, %d %d %d), %d lights; gas %.2f, flame %.2f%s; chat: %s; on the screen (%.0f x %.0f) they end at %.0f, the gauges begin at %.0f",
			level, cruise, peak, peak / top, on, #list, longest, middle.R * 255, middle.G * 255, middle.B * 255, light, gas, fire, played and ", playing" or "", seen, MOCK.view.X, MOCK.view.Y, shown, low))
		check(math.abs(cruise - top) < math.max(4, top * 0.06), "it did not start from its own top speed")
		check(peak > top * (1 + 0.85 * (want.power - 1)) and peak < top * want.power + 4, "that is not what this level promises: " .. f(want.power) .. "x")
		check(on == #list and light >= 1, "not every pipe burns") check(still == 0, "it keeps burning after the bottle is empty")
		check(fx.fireLevel == level, "it burns like level " .. tostring(fx.fireLevel))
		check((middle.R > middle.G * 1.5) == (level == 4) and middle.B > 0.85, "the wrong color for level " .. level)
		check(shown > 0 and shown < low + 4, "the gauges cover the flames")
		for _, x in fx.fire do
			local tip = chassis.CFrame:PointToObjectSpace(x.at.WorldCFrame:PointToWorldSpace(x.to * x.long))
			check(tip.Y > -(a("RideHeight") or 1.35) + 0.3, "the flames run into the road: " .. tostring(tip))
		end
		check(gas > 0.05 and fire > 0.05, "no sound") check(fx.jet.flame.Volume < 0.02 and not fx.jet.flame.Playing, "the sound stays")
		check(string.find(seen, "NITRO " .. level, 1, true) ~= nil and (string.find(seen, "(moto)", 1, true) ~= nil) == moped, "the chat does not see which nitro it was")
		if before.level then check(peak > before.peak + 0.5 and longest > before.longest, "not better than level " .. before.level) end
		before = { level = level, peak = peak, longest = longest }
		if first then run(4) check(math.abs(sim.forward - cruise) < 5, "it does not come back to its own speed: " .. f(sim.forward, 0)) else run(1.5) end
		first = false
	end

	-- new pipes while you sit in it: the flames move there and it backfires. Getting off while it burns puts it out
	install(PARTS[4]) run(1.3)
	local more, places = ends()
	check(#fx.fire == #more and fx.fire[1].at:IsDescendantOf(model), "the flames stay at the old pipes")
	for _, e in more do check(e.part.Name == "Escape" or e.part.Name == "EscapeDirecto", "a flame at " .. e.part.Name) end
	local pops = 0 for _, d in model.GarageExtras:GetDescendants() do if d.Name == "LlamaPetardo" then pops += 1 end end
	check(pops > 0, "no backfire at the straight pipe")
	local hot = false -- (now and then Chuy's overheats the engine, and for eight seconds there is no nitro)
	for _, e in MOCK.sent do hot = hot or e[1] == "sobrecalentado" end
	if hot then
		World.key("N", true) run(0.5) World.key("N", nil)
		check(burning() == 0, "it burns while the engine is too hot")
		run(8) print("   (Chuy's overheated the engine)")
		table.clear(MOCK.sent)
	end
	client.bottle().charge = 1
	World.key("N", true) run(0.8)
	local again = burning()
	World.stand(me) World.key("N", nil) run(0.6)
	check(again == #more, "not every new pipe burns: " .. again) check(not (fx.fire and burning() > 0), "it burns with nobody on it")
	print("   from the garage: " .. places)
	install(PARTS[2]) holds(2) -- (Chuy's taken off again)
	World.release() run(0.5)
	World.bodies[model] = nil model:Destroy() run(0.3)
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
