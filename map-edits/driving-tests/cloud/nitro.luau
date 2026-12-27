-- Nitro in Roblox's own engine, with the garage's own code: every car comes with its bottle and a flame at each end of its
-- exhaust, the gas and the fire are heard, the chat hears about it, and new parts from the garage change both.
--   pack.py nitro.luau CARS=Toro,Pony
World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { apply = apply, key = vehicleKey, vehicles = VEH }")
local G = MOCK.garage
local client, crowd = World.client(), World.crowd()
World.slab()
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end end
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local function run(seconds, each) for i = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) crowd.eyes() if each then each(i / 60) end end end
local X = 0

for _, kind in string.split(OPT.CARS or "Toro", ",") do
	X += 60
	local model = World.make(kind, X, 900, 0)
	local chassis, key = model.Chassis, G.key(model)
	local spec = G.vehicles[key]
	local function install(parts) G.apply(model, { lv = {}, ilv = parts, own = {}, sel = {}, isel = {} }, key) end
	local function a(n) return model:GetAttribute(n) end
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
	print(string.format("== %s (%s): power %s, pull %s, %s s, full again in %s s", kind, key, tostring(a("NitroPower")), tostring(a("NitroAccel")), tostring(a("NitroTime")), tostring(a("NitroRecharge"))))
	check((a("NitroPower") ~= nil) == (spec.nitro ~= nil) and a("NitroTime") == spec.nitro, "the bottle it comes with")
	check((key == "Moto") == (spec.nitro == nil), "every car but the motorcycle comes with nitro")
	if not spec.nitro then install({ Nitro = 1 }) end

	World.sit(model) run(1.5) task.wait(0.4) run(0.2)
	local fx, car = client.fx(), client.car()
	local sim = car.sim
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

	-- flat out, then the whole bottle
	World.key("W", true)
	local top = model:GetAttribute("MaxSpeed")
	run(top > 90 and 9 or 7)
	local cruise = sim.forward
	crowd.fresh()
	local peak, on, light, longest, gas, fire, played = 0, 0, 0, 0, 0, 0, false
	local eye, low, shown = World.camera, client.dash:top(), -math.huge
	World.key("N", true)
	run(a("NitroTime") + 0.3, function(t)
		-- the camera: a second later the gauges must not cover the flames
		if t > 1 and sim.nitro > 0.5 then
			for _, x in fx.fire do
				local p = eye.CFrame:PointToObjectSpace(x.at.WorldPosition:Lerp(x.tip.WorldPosition, 0.8))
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
	local still = burning()
	print(string.format("   %.0f -> %.0f km/h; %d of %d pipes on fire (up to %.1f studs), %d lights; gas %.2f, flame %.2f%s; chat: %s", cruise, peak, on, #pipes, longest, light, gas, fire, played and ", playing" or "", crowd.events()))
	check(peak > cruise * 1.2, "it does not go faster") check(on == #pipes and light >= 1, "not every pipe burns") check(still == 0, "it keeps burning after the bottle is empty")
	print(string.format("   on the screen (%.0f x %.0f) the flames end at %.0f, the gauges begin at %.0f", MOCK.view.X, MOCK.view.Y, shown, low))
	check(shown > 0 and shown < low + 4, "the gauges cover the flames")
	check(gas > 0.05 and fire > 0.05, "no sound") check(fx.jet.flame.Volume < 0.02 and not fx.jet.flame.Playing, "the sound stays")
	check(string.find(crowd.events(), "nitro") ~= nil, "the chat does not see it")
	run(4) check(math.abs(sim.forward - cruise) < 5, "it does not come back to its own speed: " .. f(sim.forward, 0))

	-- new pipes while you sit in it, and Chuy's bottle: the flames move, the bottle is another one
	install({ Escape = 1, EscapeDirecto = 1, Nitro = 1, NitroCasero = 1 })
	run(1.3)
	local more, places = ends()
	check(a("NitroPower") == 1.55 and a("NitroCasero") == true and a("NitroTime") == 4.5, "Chuy's bottle")
	check(#fx.fire == #more and fx.fire[1].at:IsDescendantOf(model), "the flames stay at the old pipes")
	for _, e in more do check(e.part.Name == "Escape" or e.part.Name == "EscapeDirecto", "a flame at " .. e.part.Name) end
	local pops = 0 for _, d in model.GarageExtras:GetDescendants() do if d.Name == "LlamaPetardo" then pops += 1 end end
	check(pops > 0, "no backfire at the straight pipe")
	run(3) World.key("N", true) run(0.8)
	local again = burning()
	-- getting off while it burns
	World.stand(me) World.key("N", nil) run(0.6)
	check(again == #more, "not every new pipe burns: " .. again) check(not (fx.fire and burning() > 0), "it burns with nobody on it")
	print("   from the garage: " .. places)
	install({ Nitro = 1 })
	check(a("NitroPower") == 1.42 and a("NitroCasero") == nil and a("NitroTime") == 5, "the big bottle")
	World.release() run(0.5)
	World.bodies[model] = nil model:Destroy() run(0.3)
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
