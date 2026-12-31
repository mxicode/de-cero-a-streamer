-- The whole life of a vehicle: made by the server code, a player sits down, launches, brakes, hits a wall, ends up on
-- its roof, in the water and hanging on a pole, gets out while rolling, gets back in, gets out again and it parks.
--   pack.py smoke.luau CARS=Toro,Pony [TOUCH=1]
local client = World.client()
do -- the drag strip without its sand
	local text = SRC["src/place/ServerScriptService/ArranconesCarrera.server.luau"]
	local from = string.find(text, "\ndo\n", string.find(text, "-- The dunes were", 1, true), true)
	SRC.sand = "local ok = true\n" .. string.sub(text, from, string.find(text, "\nend\n", from, true) + 4)
	World.run("sand", RS)
	task.wait(0.6)
end
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local SX, LANE = World.at("strip", 0, 389) -- how far the strip moved to the side, and the middle of its second lane
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end end
local function run(seconds, each) for i = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) if each and each(i / 60) then return i / 60 end end end
local function supportLift(model)
	for _, w in model.Suspension:GetChildren() do if w.Name == "Support" then return w.C0.Position.Y - w:GetAttribute("Rest").Y end end
end
local function toastText() return client.toast.Visible and client.toast.Text or "" end

for _, kind in string.split(OPT.CARS or "Toro", ",") do
	-- 1. made and boarded
	local model = World.make(kind, 330 + SX, LANE, -math.pi / 2)
	local chassis = model.Chassis
	local loose, total, motors = {}, 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			total += 1
			if d.AssemblyRootPart ~= chassis.AssemblyRootPart or d.Anchored then table.insert(loose, d.Name) end
		elseif d:IsA("Motor6D") then motors += 1 end
	end
	print(string.format("== %s: %d parts on %d joints, mass %.0f", kind, total, motors, chassis.AssemblyMass))
	check(#loose == 0, "not attached: " .. table.concat(loose, ","))
	check(chassis.AssemblyRootPart == chassis, "root is " .. chassis.AssemblyRootPart.Name)
	check(model.Seat:GetAttribute("OwnerUserId") == me.UserId and model.Seat:GetAttribute("IsMoped") == true, "seat not marked")
	check(World.sit(model), "could not sit")
	run(1.5)
	local car = client.car()
	if not car then check(false, "no car on the client") continue end
	local rest = chassis.Position.Y - World.floor(330 + SX, LANE)
	print(string.format("   standing: chassis %.2f above the ground (parking height %.2f), %d wheels down, camera %s", rest, -car.sim.groundY, car.sim.grounded, World.camera.CameraType.Name))
	check(car.sim.grounded == #car.sim.wheels, "a wheel hangs") check(client.screen.Enabled, "driving screen is off") check(not me.walk.on, "walking controls still on")
	check(math.abs(rest + car.sim.groundY) < 0.25, "ride height is off") check(math.abs(supportLift(model) - (car.sim.wheels[1].bump - (car.spec.lift or 0))) < 0.35, "balls not lifted")
	check(World.camera.CameraType == Enum.CameraType.Scriptable, "camera not taken")

	-- 2. launch and brakes, by keyboard
	local spec, sim = car.spec, car.sim
	local ahead = (chassis.CFrame * car.rig.frame).LookVector -- (the pickups' bodies sit 1 degree crooked on their axles)
	local side = ahead.Z / ahead.X * 290
	World.key("W", true)
	local t60, gears, shiftTop = nil, 1, 0
	local goal = math.min(60, spec.maxSpeed * 0.9)
	run(5, function(t)
		if not t60 and sim.forward >= goal then t60 = t end
		gears = math.max(gears, sim.gear) shiftTop = math.max(shiftTop, sim.engine / sim.redline)
	end)
	local camBack = (World.camera.CFrame.Position - chassis.Position).Magnitude
	local topV = sim.forward
	local lamps = kind ~= "Caballo"            -- a horse has none
	check(client.fx().braking == false or not lamps, "brake lights on while accelerating")
	World.release() World.key("S", true)
	local x1 = chassis.Position.X
	run(0.2) check(client.fx().braking == true or not lamps, "no brake lights")
	local stop = run(4, function() return sim.forward < 1 end)
	local dist = chassis.Position.X - x1
	World.release()
	print(string.format("   gas 5 s: 0-%.0f in %s s, reached %.0f, gear %d, engine to %.2f of redline, %.1f off line, camera %.0f back at fov %.0f; stops from %.0f in %s s / %.0f studs", goal, t60 and f(t60) or "-", topV, gears, shiftTop, chassis.Position.Z - LANE, camBack, World.camera.FieldOfView, topV, stop and f(stop) or "-", dist))
	check(t60 ~= nil, "never got going") check(stop ~= nil, "does not stop") check(math.abs(chassis.Position.Z - LANE - side) < 1.5, "pulls to a side")
	-- reverse
	World.key("S", true) run(2.5) local back = sim.forward World.release() run(4)
	print(string.format("   reverse: %.0f, gear %d; let go: %.1f", back, sim.gear, sim.forward))
	check(back < -8, "no reverse") check(math.abs(sim.forward) < 1.5, "does not hold still")

	-- 3. into a wall at speed
	local wall = Instance.new("Part") wall.Name = "Pared" wall.Anchored = true wall.Size = Vector3.new(4, 14, 40)
	wall.Position = Vector3.new(chassis.Position.X + 130, 7, LANE) wall.Parent = workspace
	local shake, crashes, minUp, fast = 0, 0, 1, 0
	local realCrash = client.fx().crash
	local fxNow = client.fx() fxNow.crash = function(self, size) crashes += 1 return realCrash(self, size) end
	World.key("W", true)
	run(4, function() shake = math.max(shake, client.cam.shake) minUp = math.min(minUp, chassis.CFrame.UpVector.Y) fast = math.max(fast, sim.forward) return crashes > 0 end)
	local v0 = fast
	run(1.5, function() minUp = math.min(minUp, chassis.CFrame.UpVector.Y) shake = math.max(shake, client.cam.shake) end)
	World.release()
	print(string.format("   wall at %.0f: %d crash sound(s), shake %.2f, leaned to %.2f, front %.1f studs from the wall", v0, crashes, shake, minUp, wall.Position.X - 2 - chassis.Position.X))
	check(crashes >= 1 and crashes <= 3, "crash sounds: " .. crashes) check(minUp > 0.5, "flipped on the wall") check(chassis.Position.X < wall.Position.X - 2, "went through the wall")
	wall:Destroy()
	World.key("S", true) run(1.5) World.release() run(0.8)

	-- 4. on its roof
	local before = chassis.Position
	chassis.CFrame = CFrame.new(before + Vector3.new(0, 3, 0)) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, 0, math.pi)
	chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	local fixed = run(6, function() return chassis.CFrame.UpVector.Y > 0.95 end)
	local text = toastText() run(1)
	print(string.format("   on its roof: back on its wheels after %s s, \"%s\", %d wheels down", fixed and f(fixed, 1) or "-", text, sim.grounded))
	check(fixed ~= nil and sim.grounded == #sim.wheels, "stays on its roof")

	-- (each of the next steps from the start of the strip: the fast cars use it up, and behind it are the tires and the net)
	local function start()
		chassis.CFrame = CFrame.new(360 + SX, chassis.Position.Y, LANE) * CFrame.Angles(0, -math.pi / 2, 0)
		chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		run(0.5)
	end

	-- 5. in the river, and in the hollow under the floor of the map
	for _, where in { { "in the river", Vector3.new(0, -3, -200) }, { "under the map", Vector3.new(805 + SX, -5, 690 + LANE - 389) } } do
		start()
		World.key("W", true) run(2.2) World.release() World.key("S", true) run(1.6, function() return sim.forward < 1 end) World.release() run(0.3)
		local dry = chassis.Position
		chassis.CFrame = CFrame.new(where[2]) * chassis.CFrame.Rotation
		chassis.AssemblyLinearVelocity = Vector3.zero
		local out = run(6, function() return chassis.Position.Y > 0.5 and math.abs(chassis.Position.Z - LANE) < 40 end)
		text = toastText() run(1)
		print(string.format("   %s: out after %s s, \"%s\", %.0f studs from where it was, %d wheels down", where[1], out and f(out, 1) or "-", text, (chassis.Position - dry).Magnitude, sim.grounded))
		check(out ~= nil and sim.grounded == #sim.wheels, "stays " .. where[1])
	end

	-- 6. hanging on a pole with the wheels in the air
	start()
	World.key("W", true) run(2) World.release() World.key("S", true) run(1.6, function() return sim.forward < 1 end) World.release() run(0.3)
	local pole = Instance.new("Part") pole.Name = "Poste" pole.Anchored = true pole.Size = Vector3.new(2.5, 6, 2.5)
	pole.Position = Vector3.new(chassis.Position.X, 3, LANE) pole.Parent = workspace
	local box = model:FindFirstChild("CuerpoColision")
	local under = chassis.CFrame:PointToObjectSpace(box.Position).Y - box.Size.Y / 2
	chassis.CFrame = CFrame.new(chassis.Position.X, 6 - under + 0.05, LANE) * CFrame.Angles(0, -math.pi / 2, 0)
	chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	World.key("W", true)
	local free = run(7, function() return sim.grounded >= #sim.wheels - 1 and chassis.Position.Y < 4 end)
	World.release() text = toastText()
	pole:Destroy() run(1)
	print(string.format("   hanging on a pole: free after %s s, \"%s\"", free and f(free, 1) or "-", text))
	check(free ~= nil, "stays stuck")

	-- 7. out while rolling, back in, out again
	start()
	World.key("W", true) run(1.6) World.release()
	local speed = sim.forward
	World.stand(me)
	run(0.25)
	check(client.driving() == nil and client.car() ~= nil, "should still be rolling to a stop") check(me.walk.on and not client.screen.Enabled, "walking controls / screen after getting out")
	World.sit(model)
	run(0.3)
	check(client.driving() == model and client.car() == car, "getting back in while it rolls")
	World.key("W", true) run(0.8) World.release()
	local at, speed2 = chassis.Position, sim.forward
	check(speed > 15 and speed2 > 15, "did not get going for the exit test")
	World.stand(me)
	local parked = run(8, function() return client.car() == nil end)
	run(1)
	print(string.format("   got out at %.0f, back in, out at %.0f: parked after %s s and %.0f studs, balls %.2f from the ground position, player %.1f studs from the seat, camera %s", speed, speed2, parked and f(parked, 1) or "-", (chassis.Position - at).Magnitude, supportLift(model) + (car.spec.lift or 0), (me.Character:GetPivot().Position - model.Seat.Position).Magnitude, World.camera.CameraType.Name))
	check(parked ~= nil, "never parks") check(math.abs(supportLift(model) + (car.spec.lift or 0)) < 0.01, "balls not on the ground") check(World.camera.CameraType == Enum.CameraType.Custom, "camera not given back")
	check(chassis:FindFirstChild("DriveForce") == nil and chassis:FindFirstChild("DriveTorque") == nil, "force left behind")
	local others = 0
	for _, c in client.others.cars do others += 1 end
	print(string.format("   script time per frame %.3f + %.3f ms, messages to others %d, vehicles seen parked %d", World.cost / World.frames * 1000, World.draw / World.frames * 1000, MOCK.state.count, others))
	World.cost, World.draw, World.frames, MOCK.state.count = 0, 0, 0, 0
	World.bodies[model] = nil
	model:Destroy()
	run(0.8)
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
for _, l in World.log do if not string.find(l, "Listo") then print("message:", l) end end
