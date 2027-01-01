-- The horse in Roblox's own engine, with the real model, the server's and the garage's own scripts and the complete client:
-- which one you get on each side, whether every bone moves and the hooves stay where they step, CABALLITO, the jump over a
-- wall, what the chat and the wallet make of it, what the player next to you sees and hears, and that it holds the same
-- numbers as the motorcycle at every upgrade of the garage.
--   pack.py horse.luau [WHAT=looks,legs,rear,jump,chat,others,parked,garage,spurs]
local WHAT = string.split(OPT.WHAT or "looks,legs,rear,jump,chat,others,parked,garage,spurs", ",")
local function on(name) return table.find(WHAT, name) ~= nil end
local me = World.me
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end return ok end
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local function run(seconds, each) for i = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) if each and each(i / 60) then return i / 60 end end end
if on("garage") or on("spurs") then World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { apply = apply, numbers = numbers, key = vehicleKey, vehicles = VEH, items = ITEM }") end
local client = World.client()
local crowd = World.crowd()
local Horse = require(World.Vehicle.Horse)
local SX, LANE = World.at("strip", 0, 389)
local function make(kind, x) local m = World.make(kind or "Caballo", (x or 330) + SX, LANE, -math.pi / 2) return m, m.Chassis end
local function away(m) World.release() World.bodies[m] = nil m:Destroy() run(0.8) end
-- where a bone's part is now: its joint goes from the chassis straight to it (nothing steps the joints in here)
local function place(m, name)
	local j = m.Huesos[name]
	return m.Chassis.CFrame * j.C0 * j.Transform * j.C1:Inverse(), j.Part1
end

if on("looks") then
	print("== which horse you get")
	for _, side in { { "McAllen", "Caballo_McAllen" }, { "Mochis", "Caballo_Mochis" }, { "", "Caballo_McAllen" } } do
		me:SetAttribute("Origin", side[1] ~= "" and side[1] or nil)
		local m, chassis = make()
		local function sum(x) local t = {} for _, d in x:GetDescendants() do if d:IsA("PartOperation") then table.insert(t, d.Name .. tostring(d.Size) .. d.TriangleCount) end end table.sort(t) return table.concat(t, "|"), #t end
		local mine, n = sum(m)
		check(mine == sum(game:GetService("ServerStorage").Vehicles[side[2]]), "that is not the one of " .. side[1])
		local plate = m:FindFirstChild("Letrero")
		local gui = plate and plate:FindFirstChildOfClass("SurfaceGui")
		local text = gui and gui:FindFirstChildOfClass("TextLabel")
		local w = plate and plate:FindFirstChildOfClass("WeldConstraint")
		local at = plate and chassis.CFrame:PointToObjectSpace(plate.Position) or Vector3.zero
		print(string.format("   from %-8s %s: %d pieces, %d joints, weighs %.0f (the motorcycle 13), the name \"%s\" behind the saddle at %.2f, %.2f, %.2f on %s", side[1] == "" and "nowhere" or side[1], side[2], n, #m.Huesos:GetChildren(), chassis.AssemblyMass, text and text.Text or "-", at.X, at.Y, at.Z, w and w.Part0 and w.Part0.Name or "nothing"))
		check(text and text.Text == string.upper(me.DisplayName) and w and w.Part0 == m.Torso, "no name on it") check(me:GetAttribute("HasHorse") == true and not me:GetAttribute("HasMoped"), "its button does not know it is out")
		local loose = 0
		for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.AssemblyRootPart ~= chassis then loose += 1 end if p:IsA("BasePart") and p.Anchored then loose += 1 end end
		check(loose == 0, loose .. " pieces are not joined to it")
		away(m)
	end
	me:SetAttribute("Origin", "Mochis")
	-- one of them at a time
	local horse = make()
	local moto = make("Moto", 380)
	run(0.3)
	check(horse.Parent == nil and moto.Parent ~= nil and me:GetAttribute("HasMoped") and not me:GetAttribute("HasHorse"), "the horse stays when the motorcycle comes")
	World.bodies[horse] = nil away(moto)
end

if on("legs") then
	print("== the legs, in the streets")
	for _, name in { "McAllen", "Mochis" } do
		local route = World.ROUTES[name]
		local p, q = route.pts[1], route.pts[2]
		local m = World.make("Caballo", p[1], p[2], math.atan2(-(q[1] - p[1]), -(q[2] - p[2])))
		World.sit(m) run(0.5)
		local seen, gap, worst, sunk, n, slip, slipped, last, still = {}, 0, 0, 0, 0, 0, 0, {}, 0
		local moved, before = {}, {}
		local floorOf = RaycastParams.new() floorOf.FilterDescendantsInstances = { m, me.Character } floorOf.RespectCanCollide, floorOf.IgnoreWater = true, true
		local result, t = World.follow(client, route, 1 / 60, function(car)
			local h = client.horse()
			if not h then return end
			seen[h.gait] = (seen[h.gait] or 0) + 1
			local cf = car.chassis.CFrame * car.rig.frame
			for i, s in h.steps do
				local at = cf:PointToWorldSpace(s.at)
				if s.down then
					local r = workspace:Raycast(at + Vector3.new(0, 1.2, 0), Vector3.new(0, -3, 0), floorOf)
					if r then
						local d = at.Y - r.Position.Y
						gap += math.abs(d) n += 1
						worst, sunk = math.max(worst, d), math.min(sunk, d)
					end
					if last[i] then local d = ((at - last[i]) * Vector3.new(1, 0, 1)).Magnitude slip += d slipped = math.max(slipped, d) still += 1 end
					last[i] = at
				else last[i] = nil end
			end
			for _, j in m.Huesos:GetChildren() do
				if j:IsA("Motor6D") then
					local now = j.Transform
					if before[j] then moved[j.Name] = math.max(moved[j.Name] or 0, (now.Position - before[j].Position).Magnitude + math.acos(math.clamp(now.LookVector:Dot(before[j].LookVector), -1, 1))) end
					before[j] = now
				end
			end
		end, 60)
		local row, stiff = {}, {}
		for i, g in Horse.Names do table.insert(row, string.format("%s %.0f s", g, (seen[i] or 0) / 60)) end
		for _, j in m.Huesos:GetChildren() do if j:IsA("Motor6D") and (moved[j.Name] or 0) < 0.002 then table.insert(stiff, j.Name) end end
		print(string.format("   %-8s %s in %.1f s: %s; a hoof that stands is %.3f studs off the ground on average (from %.2f to %.2f) and slides %.3f per frame (%.2f at most); bones that don't move: %s", name, result, t, table.concat(row, ", "), gap / math.max(n, 1), sunk, worst, slip / math.max(still, 1), slipped, #stiff == 0 and "none" or table.concat(stiff, ", ")))
		check(result == "ok", "did not get around") check(gap / math.max(n, 1) < 0.05 and worst < 0.5 and sunk > -0.5, "hooves off the ground") check(slip / math.max(still, 1) < 0.06, "hooves slide") check(#stiff == 0, "stiff bones")
		away(m)
	end
	-- each gait at its own speed
	MOCK.pad = {}
	local m = make() World.sit(m) run(0.8)
	local sim, dash = client.car().sim, client.dash
	local row = {}
	local function says() return dash.gait and dash.gait.Text or "?" end
	table.insert(row, "standing: " .. says()) check(says() == "PARADO", "the gauges don't say PARADO")
	for _, g in { { "PASO", 5 }, { "TROTE", 13 }, { "GALOPE", 25 }, { "CARRERA", 46 } } do
		run(3, function() World.pad(0, math.clamp((g[2] - sim.forward) * 0.3, 0, 1), math.clamp((sim.forward - g[2] - 1) * 0.2, 0, 1)) end)
		table.insert(row, string.format("%.0f: %s", sim.forward, says()))
		check(says() == g[1], "the gauges say " .. says() .. " at " .. f(sim.forward, 0) .. ", not " .. g[1])
	end
	MOCK.pad = {}
	print("   on the gauges: " .. table.concat(row, " | "))
	away(m)
end

if on("rear") then
	print("== CABALLITO: standing still it stands up on its hind legs")
	local m, chassis = make() World.sit(m) run(1.2)
	local sim = client.car().sim
	check(client.trickText() == "CABALLITO", "the button says " .. tostring(client.trickText()))
	local function hooves() local c = chassis.CFrame local s = client.horse().steps return math.min(s[3].at.Y, s[4].at.Y) + 1.35, math.max(math.abs(s[1].at.Y + 1.35), math.abs(s[2].at.Y + 1.35)) end
	local times, x = me:GetAttribute("DeManos") or 0, chassis.Position
	World.key("X", true) run(1.4)
	local front, hind = hooves()
	local head = place(m, "head")
	World.key("X", nil)
	local down = run(3, function() return (hooves()) < 0.05 end)
	print(string.format("   front hooves %.1f studs up, hind ones %.2f off the ground, the head %.1f high; down again after %s s; the horse moved %.2f studs; told the stream %d time(s)", front, hind, head.Position.Y, down and f(down, 1) or "-", (chassis.Position - x).Magnitude, (me:GetAttribute("DeManos") or 0) - times))
	check(front > 1.5 and hind < 0.1, "it does not stand up") check(down ~= nil, "it stays up") check((chassis.Position - x).Magnitude < 0.3, "it moves away") check((me:GetAttribute("DeManos") or 0) == times + 1, "the stream does not hear of it")
	-- gas ends it
	World.key("X", true) run(1) World.key("W", true) run(0.7)
	check((hooves()) < 0.9 and sim.forward > 8, "it does not run off when it is asked to: " .. f(sim.forward)) World.release() run(1.5)
	away(m)
end

if on("jump") then
	print("== the jump")
	for _, wall in { 1.5, 2.5, 3.2 } do
		for _, speed in { 24, 48 } do
			local m, chassis = make() World.sit(m) run(0.8)
			local sim = client.car().sim
			local at = chassis.Position.X + 150
			local p = Instance.new("Part") p.Name, p.Anchored, p.Size, p.Position, p.Parent = "Barda", true, Vector3.new(1, wall, 30), Vector3.new(at, wall / 2, LANE), workspace
			local high, crash, low, pressed, first, over = 0, 0, 99, false, chassis.Position.Y, nil
			local before = sim.leap.count
			run(9, function(t)
				World.pad(0, math.clamp((speed - sim.forward) * 0.3, 0, 1), 0, pressed and { "ButtonL1" } or nil)
				local gap = at - chassis.Position.X
				if not over and gap < sim.forward * 0.42 then pressed = true end
				if gap < -14 then pressed = false end
				crash = math.max(crash, client.car().crash)
				high = math.max(high, chassis.Position.Y - first)
				if gap < -30 then over = true return true end
			end)
			MOCK.pad = {}
			print(string.format("   wall %.1f at %.0f: %s, %.1f studs high, %d jump(s), crash %.1f, speed after it %.0f, nose %.0f deg", wall, speed, over and "over it" or "NOT over it", high, sim.leap.count - before, crash, sim.forward, math.deg(math.asin(chassis.CFrame.LookVector.Y))))
			check(over == true and crash < 8, "it does not clear it") check(sim.leap.count - before == 1, "one press, " .. (sim.leap.count - before) .. " jumps") check(sim.forward > speed * 0.7, "the wall stops it")
			p:Destroy() away(m)
		end
	end
end

if on("chat") then
	print("== the chat and the wallet")
	World.strip()
	local function ride(name, seconds, input)
		local m, chassis = make() World.sit(m) run(0.8)
		crowd.fresh()
		local sim, hype0, count, seen = client.car().sim, 0, {}, 0
		run(seconds, function(t)
			input(t, sim)
			local was = crowd.state.air
			crowd.eyes()
			local air = crowd.state.air
			if OPT.SAY == "1" and air and not was then print(string.format("      %.2f s: in the air, going up %.1f (seat %.1f), %d jumps, by itself: %s, nose %.0f", t, chassis.AssemblyLinearVelocity.Y, m.Seat.AssemblyLinearVelocity.Y, sim.leap.count, tostring(air.kick), math.deg(math.asin(chassis.CFrame.LookVector.Y)))) end
			for i = seen + 1, #MOCK.log do
				local e = MOCK.log[i]
				if OPT.SAY == "1" and e[1] ~= "hype" then print(string.format("      %.1f s at %.0f, %.1f, %.0f: %s %s%s", t, chassis.Position.X - SX, chassis.Position.Y, chassis.Position.Z - LANE, e[1], tostring(e[2]), type(e[3]) == "table" and e[3].poco and " (its own)" or "")) end
			end
			seen = #MOCK.log
			-- (round and round on the flat part of the strip)
			if chassis.Position.X > 820 + SX and sim.grounded == 2 then chassis.CFrame -= Vector3.new(460, 0, 0) client.cam:start(m, chassis) end
		end)
		MOCK.pad = {}
		for _, e in MOCK.log do count[e[1]] = (count[e[1]] or 0) + 1 if e[1] == "hype" then hype0 += e[2] end end
		local pays = 0
		for _, e in MOCK.log do if e[1] == "pays" then pays += e[2] end end
		local jumps, small = 0, 0
		for _, e in MOCK.log do if e[1] == "salto" then if e[3].poco then small += 1 else jumps += 1 end end end
		print(string.format("   %s for %d s: %d jumps of its own, chat: %d \"salto\", %d \"brinco\"; excitement %.0f, money $%d", name, seconds, sim.leap.count, jumps, small, hype0, pays))
		away(m)
		return jumps, small, hype0, pays
	end
	local j1, s1, h1, p1 = ride("jumping all the time", 45, function(t) World.pad(0, 1, 0, t % 1.5 < 0.2 and { "ButtonL1" } or nil) end)
	check(j1 == 0 and s1 >= 2 and s1 <= 5 and p1 == 0, "its own jump pays or counts too often")
	local j2, s2, h2, p2 = ride("just galloping", 45, function() World.pad(0, 1, 0) end)
	check(j2 == 0 and s2 == 0, "the chat sees jumps where there are none")
	print(string.format("   jumping gives %.0f more excitement than just running, in 45 s (one jump off a ramp gives 8)", h1 - h2))
end

if on("others") or on("parked") then
	local Others = require(World.Vehicle.Others)
	local other = World.fakePlayer("Otro", 888)
	table.insert(MOCK.Players.list, other)
	local ex, ez = 330 + SX + 40, LANE + 14
	other.Character:PivotTo(CFrame.new(ex, 4, ez))
	other.viewer = World.Signal()
	local viewer = Others.new(nil)
	viewer:listen({ OnClientEvent = other.viewer })
	local function eyes() World.camera.CFrame = CFrame.new(ex, 6, ez) end
	if on("others") then
		print("== what the player next to you sees")
		local m, chassis = make() World.sit(m)
		run(1, function() eyes() viewer:update(1 / 60, nil) end)
		local same, n, heard, rider, sawRear, sawSlide, grunt = 0, 0, 0, 0, 0, 0, 0
		local function watch(seconds, input)
			for i = 1, math.floor(seconds * 60) do
				input(i / 60)
				MOCK.Run.PreSimulation:Fire(1 / 60) World.clock += 1 / 60
				local car = client.car()
				local mine = {}
				for _, j in m.Huesos:GetChildren() do if j:IsA("Motor6D") then mine[j] = j.Transform end end
				local wheels = {} for k, w in car.rig.wheels do wheels[k] = w.motor.Transform end
				-- (his eyes go with it, he sees it up close)
				ex = chassis.Position.X + 6 eyes()
				viewer:update(1 / 60, nil)
				local his = viewer.cars[m]
				if his and his.horse then
					n += 1
					if math.abs(his.horse.gait - client.horse().gait) <= 1 then same += 1 end
					if his.fx and his.horse.landed and #his.horse.landed > 0 then heard += 1 end
					if his.rider then rider += 1 end
					if his.how.rear and his.horse.s.rear > 0.6 then sawRear += 1 end
					if his.horse.s.slide > 0.5 then sawSlide += 1 end
				end
				for j, t in mine do j.Transform = t end
				for k, w in car.rig.wheels do w.motor.Transform = wheels[k] end
				for b, d in World.bodies do if not d.rest and d.box then d.rest = d.chassis.CFrame:ToObjectSpace(d.box.CFrame) end World.move(b, d, 1 / 60) end
			end
		end
		watch(1.5, function() World.key("X", true) end) World.release()
		watch(4.5, function(t) World.key("W", true) World.key("X", t > 3 and t < 3.2 or nil) end) World.release()
		watch(1.6, function() World.key("Space", true) World.key("S", true) end) World.release()
		local his = viewer.cars[m]
		print(string.format("   the same gait (or the next one) %d %% of the time, hooves heard %d times in 7.6 s, somebody sits on it %d %%; sees it standing up for %.1f s and sliding to a stop for %.1f s; jumps told: %s of %d", same / math.max(n, 1) * 100, heard, rider / math.max(n, 1) * 100, sawRear / 60, sawSlide / 60, his and viewer.heard[m] and tostring(viewer.heard[m].shifted) or "-", client.car().sim.leap.count))
		check(n > 300 and same / n > 0.9, "he sees another gait") check(heard > 15, "he hears no hooves") check(rider / n > 0.9, "nobody sits on it") check(sawRear > 30, "he does not see it stand up") check(sawSlide > 10, "he does not see it slide")
		check(viewer.heard[m] and viewer.heard[m].shifted == client.car().sim.leap.count and client.car().sim.leap.count >= 1, "he does not hear of the jump")
		away(m)
	end
	if on("parked") then
		print("== a horse nobody rides")
		local m, chassis = make() World.sit(m) run(0.8)
		World.stand(me) run(4, function() return client.car() == nil end) run(1)
		local far = {}
		for _, d in { 20, 80, 150 } do
			World.camera.CFrame = CFrame.lookAt(chassis.Position + Vector3.new(0, 3, d), chassis.Position)
			local moves, last, from = 0, {}, {}
			for i = -29, 60 * 6 do -- (half a second to notice how far away it is)
				MOCK.Run.PreSimulation:Fire(1 / 60) World.clock += 1 / 60
				-- (the client's own camera would move away from here)
				World.camera.CFrame = CFrame.lookAt(chassis.Position + Vector3.new(0, 3, d), chassis.Position)
				local j = m.Huesos.head
				if last[1] and (j.Transform.Position - last[1].Position).Magnitude + (j.Transform.LookVector - last[1].LookVector).Magnitude > 1e-5 and i > 0 then moves += 1 end
				last[1] = j.Transform
			end
			far[d] = moves
		end
		print(string.format("   its head moves in %d of 360 frames from 20 studs away, %d from 80, %d from 150", far[20], far[80], far[150]))
		check(far[20] > 300 and far[80] > 60, "it stands there like a statue") check(far[150] == 0, "it moves where nobody sees it")
		away(m)
	end
end

if on("garage") then
	print("== the same numbers as the motorcycle at every upgrade")
	local G, Specs = MOCK.garage, require(World.Vehicle.Specs)
	local n, worst, row = 0, 0, {}
	local a = make("Moto", 330) World.bodies[a] = nil local moto = a:Clone() a:Destroy()
	local b = make("Caballo", 330) World.bodies[b] = nil local horse = b:Clone() b:Destroy()
	local function drives(m) local s = Specs.forVehicle(m:GetAttributes()) return { s.maxSpeed, s.zeroTo60 or 0, s.accel or 0, s.grip or 1, m:GetAttribute("NitroPower"), m:GetAttribute("NitroAccel"), m:GetAttribute("NitroTime"), m:GetAttribute("NitroRecharge"), m:GetAttribute("NitroPush"), m:GetAttribute("Accel"), m:GetAttribute("MaxSpeed") } end
	for motor = 0, #G.items.Motor.speed do for turbo = 0, #G.items.Turbo.accel do for level = 1, 4 do
		local parts = { Motor = motor > 0 and motor or nil, Turbo = turbo > 0 and turbo or nil, Nitro = level > 1 and math.min(level - 1, 2) or nil, NitroCasero = level == 4 and 1 or nil }
		G.numbers(moto, G.vehicles.Moto, parts, "Moto")
		G.numbers(horse, G.vehicles.Moto, parts, "Caballo")
		local x, y = drives(moto), drives(horse)
		for i = 1, #x do if x[i] ~= y[i] then worst = math.max(worst, math.abs((x[i] or 0) - (y[i] or 0))) end end
		check(not horse:GetAttribute("NitroCasero"), "Chuy's bottle would overheat the horse")
		n += 1
		if level == 1 and turbo == 0 or level == 4 and motor == #G.items.Motor.speed and turbo == #G.items.Turbo.accel then table.insert(row, string.format("motor %d turbo %d spurs %d: %.0f, with spurs %.0f", motor, turbo, level, y[1], y[1] * y[5])) end
	end end end
	print(string.format("   %d combinations, largest difference %.4f | %s", n, worst, table.concat(row, " | ")))
	check(worst < 1e-6 and n >= 24, "not the same as the motorcycle")
end

if on("spurs") then
	print("== the sprint next to the motorcycle's nitro, from standing on flat ground")
	local G = MOCK.garage
	World.slab()
	for level, parts in { {}, { Nitro = 1 }, { Nitro = 2 }, { Nitro = 2, NitroCasero = 1 } } do
		local got = {}
		for _, kind in { "Moto", "Caballo" } do
			local m, chassis = World.make(kind, 60, 900, 0) chassis = m.Chassis
			G.numbers(m, G.vehicles.Moto, parts, kind)
			World.sit(m) run(1)
			local sim, half = client.car().sim, nil
			World.key("W", true)
			run(7, function(t) if sim.forward >= 40 then half = half or t end end)
			local cruise, peak, dust = sim.forward, 0, 0
			client.bottle().charge = 1
			crowd.fresh()
			World.key("N", true)
			local long = m:GetAttribute("NitroTime")
			local fast = run(long + 0.3, function() peak = math.max(peak, sim.forward) crowd.eyes() end)
			World.key("N", nil) run(0.6, crowd.eyes)
			local fx = client.fx()
			got[kind] = { half or 99, cruise, peak, long, crowd.events() }
			check(kind == "Moto" or fx.fire == nil or #fx.fire == 0, "a horse with flames")
			away(m)
		end
		local a, b = got.Moto, got.Caballo
		print(string.format("   level %d: 0 to 40 in %.2f s (motorcycle %.2f), %.1f by itself (%.1f), %.1f with the spurs (%.1f) for %.1f s (%.1f); chat: %s (motorcycle: %s)", level, b[1], a[1], b[2], a[2], b[3], a[3], b[4], a[4], b[5], a[5]))
		check(math.abs(b[1] - a[1]) < 0.12 and math.abs(b[2] - a[2]) < 1 and math.abs(b[3] - a[3]) < 1.2 and b[4] == a[4], "not as fast and strong as the motorcycle")
		check(string.find(b[5], "NITRO " .. level, 1, true) ~= nil, "the chat does not see it")
	end
	-- now and then Chuy's nitro overheats the engine it is in, which is slow for eight seconds. Only that one: until version
	-- 193 the next vehicle you got on was slow as well
	local parts = { Nitro = 2, NitroCasero = 1 }
	local function make(kind)
		local m = World.make(kind, 60, 900, 0)
		G.numbers(m, G.vehicles.Moto, parts, kind)
		World.sit(m) run(0.2)
		return m, client.car().sim
	end
	local function launch(m, sim) World.key("W", true) local half run(2.5, function(t) if sim.forward >= 40 then half = half or t end end) return half or 99, sim.limp end
	for _, next in { "Caballo", "Moto" } do
		MOCK.luck = function() return 0 end -- (it does, this time)
		local m, sim = make("Moto")
		table.clear(MOCK.sent)
		client.bottle().charge = 1
		World.key("W", true) World.key("N", true) run(m:GetAttribute("NitroTime") + 0.5) World.key("N", nil) run(1)
		local told = false
		for _, e in MOCK.sent do told = told or e[1] == "sobrecalentado" end
		check(told and sim.limp and sim.forward < 48, "it does not get hot: " .. f(sim.forward, 1))
		away(m)
		MOCK.luck = nil
		local other, sim2 = make(next)
		local half, limp = launch(other, sim2)
		print(string.format("   the motorcycle's engine got hot (%.1f after a second); the %s that comes next: 0 to 40 in %.2f s", sim.forward, next == "Moto" and "new motorcycle" or "horse", half))
		check(half < 2.4 and not limp, "it is slow because the other engine was hot")
		away(other)
	end
	-- the same vehicle is still hot when you come back to it at once, and it has cooled down a little later
	MOCK.luck = function() return 0 end
	local m, sim = make("Moto")
	client.bottle().charge = 1
	World.key("W", true) World.key("N", true) run(m:GetAttribute("NitroTime") + 0.5) World.release() run(0.3)
	MOCK.luck = nil
	World.stand(me) run(2) World.sit(m) run(0.3)
	local soon = client.car().sim.limp
	World.stand(me) run(7) World.sit(m) run(0.3)
	local later = client.car().sim.limp
	print(string.format("   off and on again after 2 s: %s, after 7 more: %s", soon and "still hot" or "cold", later and "still hot" or "cold"))
	check(soon and not later, "a hot engine does not cool down the way it should")
	away(m)
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
