-- What happens around the driving: the three camera views, the gauges, garage upgrades and the garage lift with you in
-- the car, and the rentals on display.                                          pack.py extras.luau CARS=Toro,Moto
local client = World.client()
World.slab()
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end end
local function run(seconds, each) for i = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) if each and each(i / 60) then return i / 60 end end end
local LIFT = { Raptor = 1, MamalonaUsada = 1, Toro = 0.4, Pony = 0.4, Resortera = 0.5, RazerXP = 0.6, Moto = 0, Razer = 0.6, Canam = 0.6, Cuatrimoto = 0.5, Arenero = 0.6 } -- from SpeedingVibesGarage
local X = 0

for _, kind in string.split(OPT.CARS or "Toro", ",") do
	X += 60
	local model = World.make(kind, X, 900, 0)
	World.sit(model) run(1.5)
	local car, cam = client.car(), client.cam
	local sim, chassis = car.sim, model.Chassis
	print(string.format("== %s", kind))

	-- 1. the views, standing and at speed
	local function view(name)
		local c = World.camera.CFrame
		local rel = chassis.CFrame:ToObjectSpace(c)
		return string.format("%s (%.1f, %.1f, %.1f) down %.0f deg, fov %.0f", name, rel.X, rel.Y, rel.Z, -math.deg(math.asin(c.LookVector.Y)), World.camera.FieldOfView)
	end
	local text = {}
	for i = 1, 3 do table.insert(text, (view(({ "CERCA", "LEJOS", "COFRE" })[cam.view]))) cam:next() run(1.2) end
	print("   views standing: " .. table.concat(text, " | "))
	check(cam.view == 1, "views do not go round")
	World.key("W", true) run(3)
	-- 2. gauges
	local d = client.dash
	me:SetAttribute("Origin", "Mochis") run(0.2) -- (a new number shows after its letters had time, see Ui.steady)
	local kmh = d.speed.Text .. " " .. d.unit.Text .. " " .. d.gear.Text
	local v = sim.forward
	me:SetAttribute("Origin", "McAllen") run(0.2)
	local mph = d.speed.Text .. " " .. d.unit.Text .. " " .. d.gear.Text
	check(math.abs(tonumber(d.speed.Text) - sim.forward * 0.621) < 2.5 and d.unit.Text == "mph", "mph wrong")
	text = {}
	for i = 1, 3 do table.insert(text, (view(({ "CERCA", "LEJOS", "COFRE" })[cam.view]))) cam:next() run(1) end
	World.key("B", true) run(0.6) table.insert(text, (view("looking back"))) World.key("B", nil)
	print("   views at speed: " .. table.concat(text, " | "))
	if sim.spec.animal then -- (no gears, no lamps and no garage lift: the rest of the horse is in horse.luau)
		World.release() run(1) World.bodies[model] = nil model:Destroy() run(0.6)
		me:SetAttribute("Origin", "Mochis")
		continue
	end
	local lights = 0 for _, l in d.lights do if l.BackgroundTransparency < 0.5 then lights += 1 end end
	World.release() World.key("S", true) run(0.4) local stopping = client.fx().braking
	run(2.6) local rev = d.gear.Text local white = client.fx().backing World.release() run(4.5) local still = d.gear.Text
	print(string.format("   gauges at %.0f studs/s: \"%s\", from McAllen \"%s\", %d of %d lights; braking lamps %s (%d parts), reversing \"%s\" lamps %s (%d parts), standing \"%s\"", v, kmh, mph, lights, #d.lights, tostring(stopping), #client.fx().brakes, rev, tostring(white), #client.fx().whites, still))
	check(rev == "R" and still == "N" and stopping and white, "gear or lamps wrong") check(#client.fx().brakes > 0, "no brake lamps")
	me:SetAttribute("Origin", "Mochis")

	-- 3. the garage lift: goes up 5 studs in 1.6 s (it arrives in steps, 20 per second), and down again
	local key = require(World.Vehicle.Specs).keyOf(model:GetAttributes())
	local floor = World.floor(chassis.Position.X, chassis.Position.Z)
	local bay = Instance.new("Part") bay.Name = "Bahia" bay.Anchored = true bay.Size = Vector3.new(14, 1, 26)
	local base = CFrame.new(chassis.Position.X, floor - 0.35, chassis.Position.Z)
	bay.CFrame = base bay.Parent = workspace
	run(1)
	local h0, from = chassis.Position.Y - bay.Position.Y, chassis.Position
	local worst, jolt, crash, down = 0, 0, 0, 99
	local lastV = chassis.AssemblyLinearVelocity.Y
	local function ride(a, b)
		run(1.6, function(t)
			local tt = math.floor(t * 20) / 20 / 1.6
			bay.CFrame = base + Vector3.new(0, a + (b - a) * math.sin(math.min(tt, 1) * math.pi / 2), 0)
			local vy = chassis.AssemblyLinearVelocity.Y
			worst = math.max(worst, math.abs(chassis.Position.Y - bay.Position.Y - h0)) jolt = math.max(jolt, math.abs(vy - lastV) * 60) lastV = vy
			crash = math.max(crash, car.crash) down = math.min(down, sim.grounded)
		end)
	end
	ride(0, 5) run(1)
	local top = chassis.Position.Y - bay.Position.Y - h0
	-- 4. on the lift the garage installs everything: motor 3, turbo 2, lift kit, tires
	local g = { speed = model:GetAttribute("MaxSpeed") or 48, accel = model:GetAttribute("Accel") or 26, ride = model:GetAttribute("RideHeight") or 1.4 }
	model:SetAttribute("BaseMaxSpeed", g.speed) model:SetAttribute("BaseAccel", g.accel) model:SetAttribute("BaseRideHeight", g.ride)
	model:SetAttribute("MaxSpeed", math.floor(g.speed * 1.33 + 0.5)) model:SetAttribute("Accel", g.accel * 1.55) model:SetAttribute("RideHeight", g.ride + (LIFT[key] or 0)) model:SetAttribute("Grip", 1.22)
	task.wait(0.1) -- (attribute events arrive when the script pauses)
	run(1.2)
	local raised = chassis.Position.Y - bay.Position.Y - h0
	h0 += raised
	ride(5, 0) run(1)
	print(string.format("   lift: %.2f studs from the platform at most, hardest push %.0f studs/s2, crash number %.1f, fewest wheels down %d, slid %.2f; lift kit raises it %.2f (should be %.2f)", worst, jolt, crash, down, ((chassis.Position - from) * Vector3.new(1, 0, 1)).Magnitude, raised - top, LIFT[key] or 0))
	check(crash < 6, "crash sound on the lift") check(math.abs(raised - top - (LIFT[key] or 0)) < 0.12, "lift kit height") check(worst < 0.8, "leaves the platform")
	-- 5. drives with the new parts
	World.key("W", true)
	local t60 run(9, function(t) if not t60 and sim.forward >= math.min(60, g.speed * 0.9) then t60 = t end end)
	local fast = sim.forward
	local off = 0 for i, w in sim.wheels do off = math.max(off, math.abs((chassis.CFrame * car.rig.wheels[i].motor.C0 * car.rig.wheels[i].motor.Transform).Position.Y - w.radius - World.floor(chassis.Position.X, chassis.Position.Z))) end
	World.key("W", nil) World.key("S", true) run(4, function() return sim.forward < 1 end) World.release() run(0.4)
	print(string.format("   upgraded: %.0f -> %.0f studs/s, 0-60 (or 90%%) in %s s, tires %.2f off the ground at most", g.speed, fast, t60 and f(t60) or "-", off))
	check(fast > g.speed * 1.22, "upgrade not felt") check(off < 0.25, "wheels float or sink")
	-- 6. parked with the lift kit: how high does it stand, where are the wheels?
	World.stand(me) run(4, function() return client.car() == nil end) run(1.5)
	local ballLift for _, w in model.Suspension:GetChildren() do if w.Name == "Support" then ballLift = w.C0.Position.Y - w:GetAttribute("Rest").Y end end
	local tireLift = 0 for _, w in model.Suspension:GetChildren() do if w:IsA("Motor6D") and w:GetAttribute("Kind") == "wheel" then tireLift = w.Transform.Position.Y end end
	print(string.format("   parked: balls %.2f lower, wheels %.2f lower than stock", -ballLift, -tireLift))
	check(math.abs(-ballLift - (LIFT[key] or 0)) < 0.02, "parking height") check(math.abs(-tireLift - (LIFT[key] or 0)) < 0.12, "parked wheels off the ground")
	bay:Destroy() World.bodies[model] = nil model:Destroy() run(0.6)
end

-- the rentals on display
World.server()
for _, m in workspace:GetDescendants() do
	if m:IsA("Model") and m:GetAttribute("IsRentalDisplay") then
		local chassis, n, tilt, gap = m.Chassis, 0, 0, 0
		for _, w in m:GetDescendants() do
			if w:IsA("BasePart") and w.Name == "Llanta" then
				n += 1
				tilt = math.max(tilt, math.deg(math.acos(math.min(1, math.abs(w.CFrame.RightVector:Dot(chassis.CFrame.RightVector))))))
				local p = RaycastParams.new() p.FilterDescendantsInstances = { m }
				local r = workspace:Raycast(w.Position, Vector3.new(0, -6, 0), p)
				gap = math.max(gap, r and math.abs(w.Position.Y - w.Size.Y / 2 - r.Position.Y) or 99)
			end
		end
		print(string.format("display %s: %d wheels, axles %.1f degrees off, tires %.2f from the ground, anchored %s", m.Name, n, tilt, gap, tostring(chassis.Anchored)))
		check(n >= 4 and tilt < 1 and gap < 0.15, "display wheels")
	end
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
