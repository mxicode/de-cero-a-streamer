-- The motorcycle's tricks in the real map: wheelies on the road, flips off the ramps, how the rider sits meanwhile, and what
-- the stream makes of it.
--   pack.py tricks.luau [WHAT=wheelie|flips|wild] [ROUTES=Jump,BigRamp,Motocross] [PRESS=ramp|always] [CARS=Moto] [TRACE=1]
-- WHAT=wild rides over natural ground with the button held (PRESS=never: without it). LINES=x,z,x,z/... = from here over there
local client = World.client()
local crowd = World.crowd()
local Ground = require(World.Vehicle.Ground)
local WHAT = OPT.WHAT or "wheelie"
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end end
local function nose(cf) return math.deg(math.asin(math.clamp(cf.LookVector.Y, -1, 1))) end

-- the avatar's hands and feet, worked out through its joints: how far are they from the grips and the pegs?
local JOINTS = { Hand = { "Root", "Waist", "Shoulder", "Elbow", "Wrist" }, Foot = { "Root", "Hip", "Knee", "Ankle" } }
local function held(model)
	local char, chassis = me.Character, model.Chassis
	local root = char:FindFirstChild("HumanoidRootPart")
	local list = {}
	for _, d in char:GetDescendants() do if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then list[d.Name] = d end end
	local worst, set = 0, false
	for _, side in { "Left", "Right" } do
		local k = side == "Right" and 1 or -1
		for what, chain in JOINTS do
			local cf = root.CFrame
			for _, n in chain do
				local j = list[n] or list[side .. n]
				if not j then return nil end
				if j.Transform ~= CFrame.identity then set = true end
				cf = cf * j.C0 * j.Transform * j.C1:Inverse()
			end
			local at = model:GetAttribute(what == "Hand" and "RiderHand" or "RiderFoot") * Vector3.new(k, 1, 1)
			local goal
			if what == "Hand" then goal = chassis.CFrame * (client.car().rig:steered(client.car().sim.wheels[1].angle) * at)
			else goal = chassis.CFrame * at + chassis.CFrame.UpVector * (char[side .. "Foot"].Size.Y / 2) end
			worst = math.max(worst, (cf.Position - goal).Magnitude)
		end
	end
	return worst, set
end

local kind = OPT.CARS or "Moto"
if WHAT == "wheelie" then
	World.slab()
	local model = World.make(kind, 90, World.WIDE and -24 or -8, -math.pi / 2)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	local car = client.car()
	print(string.format("== %s: rider points %s, trick button %s", kind, tostring(model:GetAttribute("RiderHip")), tostring(car.spec.trick ~= nil)))
	crowd.fresh()
	local top, low, up, reach, toast, lean = -99, 99, nil, 0, "", 0
	for i = 1, 60 * 12 do
		local t = i / 60
		World.pad(t > 4 and t < 7 and 0.5 or 0, 1, 0, (t > 1.5 and t < 9) and { "ButtonL1" } or nil)
		World.step(1 / 60) crowd.eyes()
		local a = nose(model.Chassis.CFrame)
		if t > 1.5 and not up and a > 25 then up = t - 1.5 end
		if t > 3 and t < 9 then top, low = math.max(top, a), math.min(low, a) lean = math.max(lean, math.abs(math.deg(math.asin(model.Chassis.CFrame.RightVector.Y)))) end
		if t > 1.2 then local r = held(model) if r then reach = math.max(reach, r) end end
		if t < 9 and client.toast.Visible then toast = client.toast.Text end
		if OPT.TRACE and i % 15 == 0 then
			local sim = car.sim
			local gap, posed = held(model)
			print(string.format("   %.2f s  nose %3.0f  speed %2.0f  %s  wheels %s%s  gear %d rev %.2f  hands and feet off by %.3f%s  \"%s\"", t, a, sim.forward, sim.trick.mode or "-", sim.wheels[1].contact and "F" or "-", sim.wheels[2].contact and "R" or "-", client.box().gear, client.box().rpm, gap or -1, posed and "" or " (no pose)", client.toast.Visible and client.toast.Text or ""))
		end
	end
	local _, posed = held(model)
	print(string.format("   front up after %s s, then %.0f to %.0f degrees, leaning at most %.0f; at the end %.0f degrees, speed %.0f", up and string.format("%.2f", up) or "never", low, top, lean, nose(model.Chassis.CFrame), car.sim.forward))
	print("   on the screen: " .. toast .. " | the stream: " .. crowd.events())
	print(string.format("   hands and feet are at most %.3f studs from the grips and the pegs", reach))
	check(up and low > 20 and top < 60, "no steady wheelie") check(math.abs(nose(model.Chassis.CFrame)) < 5, "the front stays up")
	check(posed, "the rider has no pose") check(reach < 0.12, "the rider lets go") check(string.find(crowd.events(), "WHEELIE") ~= nil, "the stream does not see it")
	-- the view over the handlebars: the rider is not drawn in it, and is back afterwards
	local function hidden()
		local n, all = 0, 0
		for _, d in me.Character:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then all += 1 if d.LocalTransparencyModifier > 0.9 then n += 1 end end end
		return n, all
	end
	local function run(seconds, trick) for _ = 1, seconds * 60 do World.pad(0, 1, 0, trick and { "ButtonL1" } or nil) World.step(1 / 60) end end
	local function see()
		local at = model.Chassis.CFrame:ToObjectSpace(World.camera.CFrame)
		return at.Position, math.deg(math.asin(World.camera.CFrame.LookVector.Y))
	end
	check(hidden() == 0, "the rider is hidden in the normal view")
	local name
	while client.cam.view ~= 3 do name = client.cam:next() end
	run(1)
	local gone, all = hidden()
	local at, tilt = see()
	run(1.5, true)
	local at2, tilt2 = see()
	print(string.format("   view %s: camera at %.2f %.2f %.2f on the motorcycle, looking %.0f degrees up (on the back wheel, nose at %.0f: %.0f), %d of %d parts of the rider not drawn", name, at.X, at.Y, at.Z, tilt, nose(model.Chassis.CFrame), tilt2, gone, all))
	check(name == "MANUBRIO" and gone == all and (at - Vector3.new(0, 3.6, 0.25)).Magnitude < 0.3, "the view over the handlebars")
	client.cam:next() run(1) check(hidden() == 0, "the rider stays hidden in the next view")
	client.cam:next() client.cam:next() run(1) check(hidden() == all, "the rider is drawn over the handlebars")
	local before = {}
	for _, d in me.Character:GetDescendants() do if d:IsA("BasePart") then table.insert(before, d) end end
	World.stand(me)
	for _ = 1, 10 do World.step(1 / 60) end
	local seen = 0
	for _, d in before do if d.LocalTransparencyModifier == 0 then seen += 1 end end
	check(client.driving() == nil and seen == #before, string.format("after getting off %d of %d parts of the rider are drawn", seen, #before))
elseif WHAT == "wild" then
	local wild = { Cactus = true, Brazo = true, Tronco = true, Tallo = true, Post = true, Lamp = true, TowerPole = true, Banca = true, Leg = true }
	for _, d in workspace.Map:GetDescendants() do if d:IsA("BasePart") and wild[d.Name] then d.CanCollide = false end end
	World.withChassis = true
	local wide = "604,314,686,314/604,358,686,358/224,273,56,297/140,357,164,189/-500,-512,-500,-664" -- the same lines on the map with wide streets
	for _, line in string.split(OPT.LINES or World.WIDE and wide or "484,238,566,238/484,282,566,282/224,225,56,249/140,309,164,141/-500,-448,-500,-600", "/") do
		local q = string.split(line, ",")
		local a, b = { tonumber(q[1]), tonumber(q[2]) }, { tonumber(q[3]), tonumber(q[4]) }
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
		local model = World.make(kind, a[1], a[2], math.atan2(-d.X, -d.Z))
		World.sit(model)
		for _ = 1, 60 do World.step(1 / 60) end
		crowd.fresh()
		local pad = World.pad
		World.pad = function(steer, gas, brake) pad(steer, 1, 0, OPT.PRESS ~= "never" and { "ButtonL1" } or nil) end
		local n, back, air, lowest, hits, fast, head = 0, 0, 0, 1, 0, 0, 99
		local logged, flips = #World.log, client.car().sim.trick.flips
		World.onHit = function(m, body, hit, j) if j > 12 then hits += 1 end end
		local out, time = World.follow(client, { speed = 200, corner = 200, pts = { a, b } }, 1 / 60, function(car, t)
			crowd.eyes()
			local sim, cf = car.sim, model.Chassis.CFrame
			n += 1
			if sim.trick.mode == "caballito" and not sim.wheels[1].contact then back += 1 end
			if sim.grounded == 0 then air += 1 end
			if sim.grounded > 0 then lowest = math.min(lowest, cf.UpVector.Y) end
			fast = math.max(fast, sim.forward)
			local top = cf * Vector3.new(0, 5, 0.9)
			local under = Ground.ray(cf.Position, top - cf.Position)
			if under then head = math.min(head, -(top - under.Position).Magnitude) end
			if OPT.TRACE and n % 6 == 0 then
				print(string.format("   %.2f s  %.0f %.1f %.0f  nose %3.0f up %.2f  %s  wheels %s%s  steep %.2f lift %.2f  v %.0f up %.0f", t, cf.X, cf.Y, cf.Z, nose(cf), cf.UpVector.Y, sim.trick.mode or "-", sim.wheels[1].contact and "F" or "-", sim.wheels[2].contact and "R" or "-", sim.climb.steep, sim.wheels[1].lift or 0, sim.forward, model.Chassis.AssemblyLinearVelocity.Y))
			end
		end, 14)
		World.pad = pad
		local said = {}
		for i = logged + 1, #World.log do table.insert(said, World.log[i]) end
		print(string.format("   %-26s %-5s %4.1f s, %2.0f km/h at most, on the back wheel %3.0f%%, in the air %2.0f%%, turned over %d, leans over to up %.2f on the ground, %d hard knocks%s | %s %s", line, out, time, fast, back / n * 100, air / n * 100, client.car() and client.car().sim.trick.flips - flips or -1, lowest, hits, head < 90 and string.format(", rider's head %.1f under the ground", -head) or "", crowd.events(), table.concat(said, " ")))
		World.pad(0, 0, 0)
		World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
		World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
	end
else
	-- hold the button: "ramp" = from the moment the road goes up, "always" = all the way
	local pad, press = World.pad, false
	World.pad = function(steer, gas, brake, buttons)
		buttons = buttons or {}
		if press then table.insert(buttons, "ButtonL1") end
		return pad(steer, press and 1 or gas, press and 0 or brake, buttons)
	end
	for _, name in string.split(OPT.ROUTES or "Jump,BigRamp,Motocross", ",") do
		local route = World.ROUTES[name]
		if name == "Motocross" then local dx, z = World.at("speedway", 0, 510) route = { pts = { { -846 + dx, z }, { -700 + dx, z }, { -600 + dx, z }, { -545 + dx, z } } } end      -- from further back: the first jump is a wide one
		local a, b = route.pts[1], route.pts[2]
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
		local model = World.make(kind, a[1], a[2], math.atan2(-d.X, -d.Z))
		World.sit(model) press = false
		for _ = 1, 60 do World.step(1 / 60) end
		crowd.fresh()
		local list, air, flight = {}, 0, nil
		local flips, reach, lastV = client.car().sim.trick.flips, 0, 0
		local out, time = World.follow(client, { speed = OPT.SPEED and tonumber(OPT.SPEED) or 200, corner = 60, pts = route.pts }, 1 / 60, function(car, t)
			crowd.eyes()
			local sim, cf = car.sim, model.Chassis.CFrame
			local vy = model.Chassis.AssemblyLinearVelocity.Y
			press = OPT.PRESS == "always" or (vy > 3 or (press and sim.grounded == 0))
			reach = math.max(reach, held(model) or 0)
			if sim.grounded == 0 then
				air += 1 / 60
				if not flight then flight = { t = t, x = cf.X, z = cf.Z, vy = vy, v = sim.forward, y = cf.Y } end
				flight.top = math.max(flight.top or -99, cf.Y)
			elseif flight and air > 0.15 then
				table.insert(list, string.format("%.1f s at %.0f, %.0f: %.0f km/h, up %.0f, in the air %.2f s, %.0f studs high, turned over %d, lands %s", flight.t, flight.x, flight.z, flight.v, flight.vy, air, flight.top - flight.y, sim.trick.flips - flips, cf.UpVector.Y > 0.6 and "on its wheels" or string.format("BADLY (%.2f)", cf.UpVector.Y)))
				check(cf.UpVector.Y > 0.6, "lands badly")
				air, flight, flips = 0, nil, sim.trick.flips
			else air, flight = 0, nil end
			if OPT.TRACE and (sim.grounded == 0 or sim.trick.mode) then
				print(string.format("   %.2f s  %.1f %.1f %.1f  nose %4.0f up %.2f  %s left %.0f land %.2f  v %.0f %.0f  wheels %d", t, cf.X, cf.Y, cf.Z, nose(cf), cf.UpVector.Y, sim.trick.mode or "-", math.deg(sim.trick.left), sim.trick.land, sim.forward, vy, sim.grounded))
			end
		end, 32)
		print(string.format("== %s on %s: %s after %.1f s, the stream: %s; hands and feet at most %.3f off", kind, name, out, time, crowd.events(), reach))
		for _, l in list do print("      " .. l) end
		check(reach < 0.12, "the rider lets go")
		check(out == "ok", "does not finish the route")
		World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
		World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
	end
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
