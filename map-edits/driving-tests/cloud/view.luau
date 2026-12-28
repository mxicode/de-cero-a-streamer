-- What another player sees and hears: a second person stands by the road while the first drives past. The messages go the
-- real way (driver -> server relay -> viewer) and the viewer's wheels are compared with the driver's own.
--   pack.py view.luau CARS=Toro,Moto
local client = World.client()
local Others, Effects = require(World.Vehicle.Others), require(World.Vehicle.Effects)
local other = World.fakePlayer("Otro", 888)
table.insert(MOCK.Players.list, other)
other.Character:PivotTo(CFrame.new(200, 404, -30))
other.viewer = World.Signal()
local viewer = Others.new(nil)
viewer:listen({ OnClientEvent = other.viewer })
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local function parts(m) local cf = m.Transform return cf.Position.Y, cf end
World.slab()
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	local model = World.make(kind, 90, World.WIDE and -24 or -8, -math.pi / 2)
	World.sit(model)
	local rel0, count0 = MOCK.relay.sent, MOCK.state.count
	local worstRise, worstSteer, sumRise, sumSteer, n, sounds = 0, 0, 0, 0, 0, {}
	local chassis = model.Chassis
	local lastMine, lastSeen
	for i = 1, 60 * 6 do
		local t = i / 60
		World.pad(t > 1.6 and t < 4.4 and math.sin(t * 4) * 0.5 or 0, (t > 0.8 and t < 3.6) and 1 or 0, t > 4.2 and 1 or 0, (t > 3.2 and t < 3.9) and { "ButtonA" } or nil)
		World.camera.CFrame = CFrame.new(200, 406, -30) -- the viewer's eyes, for its distances
		MOCK.Run.PreSimulation:Fire(1 / 60)
		World.clock += 1 / 60
		local car = client.car()
		if not car then continue end
		local mine = {}
		for k, w in car.rig.wheels do mine[k] = w.motor.Transform end
		viewer:update(1 / 60, nil)
		local seen = {}
		for k, w in car.rig.wheels do seen[k] = w.motor.Transform w.motor.Transform = mine[k] end
		if t > 1 and viewer.cars[model] then
			for k, w in car.rig.wheels do
				n += 1
				local dy, da = math.abs(mine[k].Position.Y - seen[k].Position.Y), w.front and math.abs(car.sim.wheels[k].angle - viewer.cars[model].steer) or 0
				worstRise, sumRise = math.max(worstRise, dy), sumRise + dy
				worstSteer, sumSteer = math.max(worstSteer, da), sumSteer + da
			end
		end
		-- the car moves on
		for m, b in World.bodies do
			if not b.rest and b.box then b.rest = b.chassis.CFrame:ToObjectSpace(b.box.CFrame) end
			World.move(m, b, 1 / 60)
		end
		if i % 45 == 0 and viewer.cars[model] then
			local v = viewer.cars[model]
			local fx, mfx = v.fx, client.fx()
			-- volume x pitch of every recording of the engine that sounds right now
			local function engine(e)
				if not e then return "-" end
				local row = {}
				for _, m in e.motors do table.insert(row, m.sound.Volume > 0.003 and string.format("%.2f x%.2f", m.sound.Volume, m.sound.PlaybackSpeed) or "quiet") end
				return table.concat(row, ", ")
			end
			local box = client.box and client.box()
			table.insert(sounds, string.format("      %.2f s speed %3.0f | driver: rev counter %.2f%s, engine [%s], squeal %.2f | viewer: rev counter %.2f, engine [%s], squeal %.2f, brake lights %s, distance %.0f", t, car.sim.forward,
				box and box.rpm or car.sim.engine / car.sim.redline, box and " in gear " .. box.gear or "", engine(mfx), mfx.squeal.level,
				v.rpm, engine(fx), fx and fx.squeal.level or -1, tostring(fx and fx.braking), v.distance))
		end
	end
	-- nitro: the flames and their sound on the viewer's device, in the colors of its level (Chuy's, then the garage's level 2)
	local v, burned = viewer.cars[model], ""
	if v and v.fx then
		local part = Instance.new("Part") part.Name = "PuntoNitro" part.Transparency = 1 part.CanCollide = false part.Massless = true part.Size = Vector3.one * 0.2 part.CFrame = chassis.CFrame * CFrame.new(0, 0, 5)
		local extras = model:FindFirstChild("GarageExtras") or Instance.new("Folder") extras.Name = "GarageExtras" extras.Parent = model
		local weld = Instance.new("WeldConstraint") weld.Part0, weld.Part1, weld.Parent = chassis, part, part part.Parent = extras
		local tip = Instance.new("Attachment") tip.Name = "Flama" tip.Parent = part
		model:SetAttribute("NitroNivel", 4) model:SetAttribute("NitroPower", 1.35)
		local function frames(n, nitro)
			for _ = 1, n do
				World.pad(0, 1, 0, nitro and { "ButtonX" } or nil)
				World.camera.CFrame = CFrame.new((chassis.CFrame * CFrame.new(20, 6, 10)).Position)
				World.step(1 / 60) viewer:update(1 / 60, nil)
			end
		end
		frames(70, false) frames(45, true)
		local fire, burns = v.fx.fire, v.fx.fireLevel
		local on = fire and #fire == 1 and fire[1].body.Enabled
		local loud = v.fx.jet and v.fx.jet.flame.Volume or 0
		frames(45, false)
		burned = string.format("nitro seen: flames %s of level %s, sound %.2f, afterwards flames %s, sound %.2f", tostring(on), tostring(burns), loud, tostring(fire and fire[1].body.Enabled), v.fx.jet and v.fx.jet.flame.Volume or 0)
		if not (on and burns == 4 and loud > 0.05 and not fire[1].body.Enabled and v.fx.jet.flame.Volume < 0.02) then burned = "!!! " .. burned end
		model:SetAttribute("NitroNivel", 2)
		frames(20, false) frames(30, true) -- (soon: the server only tells players who are near)
		local now, jets = v.fx.fire, 0
		for _, d in model:GetDescendants() do if d:IsA("Beam") and d.Name == "Chorro" then jets += 1 end end
		burned ..= string.format("; then level %s, flames %s, %d jets on the car", tostring(v.fx.fireLevel), tostring(now[1].body.Enabled), jets)
		if not (v.fx.fireLevel == 2 and now[1].body.Enabled and now[1] ~= fire[1] and jets == 2) then burned = "!!! " .. burned end -- (the driver's and the viewer's)
		World.pad(0, 0, 0)
	end
	local seen = viewer.cars[model]
	print(string.format("== %s: seen %s, %d samples, wheel height differs %.3f studs on average and %.2f at most, steering %.1f and %.1f degrees; %d messages from the driver, %d passed on (6 s)", kind, tostring(seen ~= nil), n, sumRise / n, worstRise, math.deg(sumSteer / n), math.deg(worstSteer), MOCK.state.count - count0, MOCK.relay.sent - rel0))
	for _, l in sounds do print(l) end
	print("   " .. burned)
	-- everything the viewer made goes away with the car
	World.stand(me)
	for _ = 1, 30 do World.step(1 / 60) end
	World.bodies[model] = nil
	model:Destroy()
	for _ = 1, 30 do World.step(1 / 60) viewer:update(1 / 60, nil) end
	local left = 0 for _ in viewer.cars do left += 1 end
	print("   after it is gone the viewer still has " .. left .. " cars")
end
-- the message itself
local s = { on = true, brake = true, reverse = false, nitro = 1, air = false, steer = -0.41, rpm = 0.83, throttle = 0.6, slideF = 3.2, slideR = 21.7, wheel = -37.4, shifted = 300 }
local b = Others.pack(s)
local u = Others.unpack(b)
print("message", buffer.len(b), "bytes:", u.on, u.brake, u.reverse, u.nitro, u.air, f(u.steer), f(u.rpm), f(u.throttle), f(u.slideF), f(u.slideR), f(u.wheel), u.shifted, "| rubbish:", tostring(Others.unpack("x")), tostring(Others.unpack(buffer.create(3))))
-- the search for the steady part of a recording: 1.5 s quiet, 3 s loud, 2 s fading
local wave = {} for i = 1, 4000 do local t = i / 4000 * 6.5 wave[i] = math.sin(i * 1.7) * (t < 1.5 and 0.05 or (t < 4.5 and 0.8 or 0.8 * math.max(0, 1 - (t - 4.5) / 0.6))) end
print("steady part of a test recording (should be about 1.5 to 4.6):", Effects.steadyPart(wave, 6.5, 1.2))
print("silence:", Effects.steadyPart(table.create(4000, 0), 6.5, 1.2), "too short:", Effects.steadyPart({ 1, 2, 3 }, 1, 1))
