-- A horse race without the game: the gate takes the horse, the bell rings, it runs 200 varas and slows down behind the line
-- (src/shared/Carrera/Race.luau with the numbers of src/shared/Carril.luau and the rules of src/shared/Carrera/Pace.luau). The horse
-- here is a dot with a speed.
--   lune run race.luau                    -> what happened and "RESULT: OK"
local fs, luau = require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Carril.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local Carril = luau.load(fs.readFile(root .. "src/shared/Carril.luau"), { debugName = "Carril" })()
-- (Lune's CFrame has no lookAlong)
local CFrameX = setmetatable({ lookAlong = function(p, d) return CF.lookAt(p, p + d) end }, { __index = CF })
local Pace, Mine = require("../../src/shared/Carrera/Pace"), require("./racing").Mine
local spot = { Parent = { Pace = Pace, Mine = Mine, Parent = { Carril = Carril } } }
local Race = luau.load(fs.readFile(root .. "src/shared/Carrera/Race.luau"), {
	debugName = "Race", environment = { Vector3 = V3, CFrame = CFrameX, script = spot, require = function(what) return what end },
})()
local STRENGTH = { 48, 26, 1.32, 3, 0 }                          -- a horse with nothing bought for it
local BEST = Pace.best(Pace.HORSES, STRENGTH, Carril.LONG)

local bad = 0
local function check(ok, what)
	print((ok and "  ok   " or "  !!!  ") .. what)
	if not ok then bad += 1 end
end
local function near(a, b, by) return math.abs(a - b) <= by end

-- a dot that goes where its rider wants
local function horse(x, z, look)
	local h = { v = 0, placed = 0, sim = { forward = 0 } }
	h.chassis = { CFrame = CFrameX.lookAlong(V3.new(x, 1.65, z), look or V3.new(-1, 0, 0)), AssemblyLinearVelocity = V3.zero }
	function h:go(v) self.v, self.sim.forward, self.chassis.AssemblyLinearVelocity = v, v, self.chassis.CFrame.LookVector * v end
	function h:place(cf) self.chassis.CFrame = cf self:go(0) self.placed += 1 end
	function h:step(dt, input, top, accel)
		self.sim.forward = self.v -- (as in the game: what it was before this step)
		if input.brake > 0.1 then self.v = math.max(0, self.v - 60 * input.brake * dt)
		elseif input.goal then self.v += math.clamp(input.goal - self.v, -130 * dt, 130 * dt) -- (a race: as Physics does it)
		elseif input.gas > 0.1 then self.v = math.min(top, self.v + accel * dt)
		else self.v = math.max(0, self.v - 6 * dt) end
		if input.hand > 0.5 then self.v = math.max(0, self.v - 80 * dt) end
		local cf = self.chassis.CFrame
		self.chassis.CFrame, self.chassis.AssemblyLinearVelocity = cf + cf.LookVector * self.v * dt, cf.LookVector * self.v
	end
	return h
end
local function input(gas, brake, nitro) return { gas = gas or 0, brake = brake or 0, hand = 0, steer = 0, nitro = nitro or false, trick = false } end

-- one race. o = { lane, fps, bell = seconds after it stands, rider = function(t since the bell) -> gas, brake, nitro; from = { x, z },
-- beat = how its ARREs are: function(number) -> seconds too late for this one (or nil: none), strength = of the horse }. It uses the spurs when the pedal says so
local function run(o)
	local race, fps = Race.new(), o.fps or 60
	local dt, clock = 1 / fps, 100
	local lane, strength = o.lane or 3, o.strength or STRENGTH
	local h = horse(o.from and o.from[1] or 838, o.from and o.from[2] or Carril.LANES[lane] + 1.2)
	h:go(o.speed or 12)
	local gate = { s = "libre", t = 0, c = { 0, 0, 0, 0, 0, 0 }, k = { 0, 0, 0, 0, 0, 0 } }
	local log, bell, held = {}, nil, nil
	local bottle, left, gasWas, pressed = { on = false, charge = 1 }, strength[4], 0, -1
	local crossed, last, opened
	for _ = 1, 60 * fps do
		clock += dt
		local t = bell and clock - bell or -1
		local gas, brake, nitro = o.rider(t, race, h)
		local i = input(gas, brake, nitro)
		i.press = gas > 0.3 and gasWas <= 0.3
		gasWas = gas
		local call = race.race
		if call then
			local n = race.mine.pace.count
			local off = o.beat and o.beat(n)
			if off and pressed ~= n and call.due + off <= dt / 2 then i.press, pressed = true, n end
			if call.nitro and left > 0 and not o.dry then bottle.on = true end
			if bottle.on then left -= dt bottle.charge, bottle.on = math.max(0, left / strength[4]), left > 0 end
		end
		race:frame(dt, h, i, clock, gate, 7, bottle)
		for _, e in race:take() do
			table.insert(log, { e[1], e[2], e[3], e[4], at = clock })
			if e[1] == "listo" and not bell then
				gate.c[e[2]], gate.k[e[2]] = 7, strength
				gate.s = "espera"
				bell = clock + (o.bell or 1.5)
				gate.t = bell
				gate.s = "listos"
			end
			if e[1] == "abre" then opened = clock end
			if e[1] == "sale" then gate.c[lane] = 0 gate.s = "libre" bell = nil end
		end
		if race.mode == "cajon" then held = math.max(held or 0, (h.chassis.CFrame.Position - Race.stall(race.lane).Position).Magnitude) end
		local before = h.chassis.CFrame.X - Carril.NOSE
		h:step(dt, i, o.top or 50, o.accel or 30)
		if o.push then o.push(h, race, clock) end
		local after = h.chassis.CFrame.X - Carril.NOSE
		if opened and not crossed and after <= Carril.FINISH then crossed = clock - opened + dt * (before - Carril.FINISH) / (before - after) end
		if o.stop and o.stop(race, clock, log) then break end
	end
	return { race = race, log = log, held = held or 0, crossed = crossed, horse = h, clock = clock }
end
local function first(r, what) for _, e in r.log do if e[1] == what then return e end end return nil end
local function wait(t) return t >= 0.25 and 1 or 0, 0 end -- a good start: a quarter of a second after the bell
local function exact() return 0 end

print("into the gate, bell, line, slowing down")
for _, fps in { 30, 60, 120 } do
	Mine.Lag = 0
	local r = run({ fps = fps, beat = exact, rider = function(t, race, h) return race.mode == "corre" and wait(t) or race.mode == "libre" and not race.list[1] and t < 0 and 0.4 or 0, 0 end, stop = function(race, _, log) return #log > 0 and log[#log][1] == "suelto" end })
	local meta = first(r, "meta")
	check(first(r, "entra") and first(r, "listo") and first(r, "abre") and meta ~= nil, fps .. " fps: entra, listo, abre, meta")
	check(r.held < 0.21, string.format("%d fps: it stands still in the stall (%.3f studs)", fps, r.held))
	check(meta and r.crossed and near(meta[2], r.crossed, 0.5 / fps + 0.004), string.format("%d fps: time %.4f, really crossed after %.4f", fps, meta and meta[2] or 0, r.crossed or 0))
	check(not first(r, "falso"), fps .. " fps: no false start")
	check(meta and near(r.race.react, 0.25, 1.1 / fps) and near(meta[2], r.race.react + BEST, 0.03), string.format("%d fps: every ARRE on the beat: %.3f = reaction (%.3f) + perfect ride (%.3f)", fps, meta and meta[2] or 0, r.race.react or -1, BEST))
	local n, all = 0, true
	for _, e in r.log do if e[1] == "arre" then n += 1 all = all and e[2] == "perfecto" end end
	check(n >= 17 and all, fps .. " fps: " .. n .. " times ARRE, all perfect")
	local x = r.horse.chassis.CFrame.X
	check(x > Carril.WEST + 8, string.format("%d fps: slow again at x = %.0f (the dirt ends at %d)", fps, x, Carril.WEST))
end

print("the photo finish from the sky: it stops and stands, and waits for the end of the picture")
do
	Mine.Lag = 0
	local began, freed
	local r = run({ beat = exact, rider = function(t, race) return race.mode == "corre" and wait(race.time) or began and 1 or race.mode == "libre" and 0.3 or 0, 0 end, stop = function(race, clock, log)
		if race.mode == "frena" and not began then began, race.sky = clock, true end
		if began and clock - began >= 4.5 then race.sky = false end
		if began and race.mode == "libre" then freed = freed or clock - began end
		return #log > 0 and log[#log][1] == "suelto"
	end })
	check(freed and freed > 4.49 and freed < 4.6, string.format("the gas stays down all the time: mine again after %.2f s", freed or -1))
	check(r.horse.v < 0.01 and r.horse.chassis.CFrame.X > Carril.WEST + 40, string.format("it stands at x = %.0f", r.horse.chassis.CFrame.X))
end

print("the time does not depend on how fast the phone is")
do
	local times = {}
	for _, fps in { 24, 30, 45, 60, 90, 120, 240 } do
		Mine.Lag = 0
		local r = run({ fps = fps, beat = exact, rider = function(t, race) return race.mode == "corre" and wait(race.time) or 0.3, 0 end, stop = function(race, _, log) return first({ log = log }, "meta") ~= nil end })
		table.insert(times, first(r, "meta")[2])
	end
	table.sort(times)
	check(times[#times] - times[1] < 0.06, string.format("%.3f to %.3f s", times[1], times[#times]))
end

print("a horse really gets as far as its ride says")
do
	for name, k in { ["with nothing"] = STRENGTH, ["with everything"] = { 63.84, 40.3, 1.62, 5, 1 } } do
		local best = Pace.best(Pace.HORSES, k, Carril.LONG)
		for _, fps in { 30, 60, 120 } do
			Mine.Lag = 0
			local r = run({ fps = fps, strength = k, beat = exact, rider = function(_, race) return race.mode == "corre" and wait(race.time) or race.mode == "libre" and 0.3 or 0, 0 end, stop = function(_, _, log) return first({ log = log }, "meta") ~= nil end })
			local meta = first(r, "meta")
			check(near(meta[2], r.race.react + best, 0.035), string.format("%s, %d fps: %.3f s on the way, perfect is %.3f", name, fps, meta[2] - r.race.react, best))
		end
	end
end

print("trying and not trying")
do
	local function go(o)
		Mine.Lag = 0
		o.rider, o.stop = function(_, race) return race.mode == "corre" and wait(race.time) or race.mode == "libre" and 0.3 or 0, 0 end, function(_, _, log) return first({ log = log }, "meta") ~= nil end
		local r = run(o)
		local meta, count = first(r, "meta"), {}
		for _, e in r.log do if e[1] == "arre" then count[e[2]] = (count[e[2]] or 0) + 1 end end
		return meta[2] - r.race.react, meta[4], count, r
	end
	local perfect = go({ beat = exact })
	local lazy, lost, count = go({ dry = true })
	check(lazy > perfect + 2.5 and lost[1] > 1.2 and (count.nada or 0) > 15, string.format("only holding ARRE: %.2f s instead of %.2f (%.2f out of step, %.2f with the spurs)", lazy, perfect, lost[1], lost[2]))
	local off, _, count2 = go({ beat = function(n) return n % 2 == 0 and 0.24 or -0.24 end })
	check(off > perfect + 0.7 and off < lazy and not count2.perfecto, string.format("out of step: %.2f s", off))
	local near1, _, count3 = go({ beat = function(n) return n % 2 == 0 and 0.12 or -0.12 end })
	check(near1 > perfect + 0.1 and near1 < off and (count3.bien or 0) > 12, string.format("nearly: %.2f s", near1))
	local forgets = go({ beat = function(n) return n % 4 ~= 3 and 0 or nil end })
	check(forgets > perfect + 0.2 and forgets < lazy, string.format("one in four forgotten: %.2f s", forgets))
	check(first(select(4, go({ beat = exact })), "falso") == nil, "ARRE in a race never makes it stand up")
end

print("gas before the bell")
do
	local r = run({ rider = function(_, race) return race.mode == "corre" and 1 or race.mode == "cajon" and 1 or 0.3, 0 end, stop = function(_, _, log) return first({ log = log }, "meta") ~= nil end })
	local clean = run({ rider = function(_, race) return race.mode == "corre" and race.time > 0 and 1 or 0.3 * (race.mode == "cajon" and 0 or 1), 0 end, stop = function(_, _, log) return first({ log = log }, "meta") ~= nil end })
	check(first(r, "falso") ~= nil, "counts as a false start")
	local lost = first(r, "meta")[2] - first(clean, "meta")[2]
	check(near(lost, Carril.EARLY, 0.06), string.format("costs %.2f s", lost))
	local spurs = run({ rider = function(_, race) return race.mode == "corre" and 1 or 0, 0, race.mode ~= "libre" end, stop = function(_, _, log) return first({ log = log }, "abre") ~= nil end })
	-- (the event comes one frame later)
	check(first(spurs, "falso") ~= nil, "the spurs held before the bell as well")
end

print("changing one's mind")
do
	local r = run({ bell = 30, rider = function(_, race) return 0.2, race.mode == "cajon" and 1 or 0 end, stop = function(race, _, log) return first({ log = log }, "sale") ~= nil and race.mode == "libre" end })
	-- (the gate of this test closes at once: then the brake does nothing. So open it)
	check(first(r, "sale") == nil, "not while the gate is closed")
	local race, h = Race.new(), horse(838, Carril.LANES[2])
	local gate, clock, out = { s = "libre", t = 0, c = { 0, 0, 0, 0, 0, 0 } }, 0, nil
	local seen = {}
	for _ = 1, 600 do
		clock += 1 / 60
		local i = input(0.2, race.mode == "cajon" and 1 or 0)
		race:frame(1 / 60, h, i, clock, gate, 7)
		for _, e in race:take() do
			table.insert(seen, e[1])
			if e[1] == "listo" then gate.s, gate.c[2] = "espera", 7 gate.t = clock + 4 end
			if e[1] == "sale" then gate.c[2], out = 0, clock end
		end
		h:step(1 / 60, i, 30, 20)
		if race.mode == "libre" and out then break end
	end
	check(out ~= nil and race.mode == "libre", "holding the brake leads it out again (" .. table.concat(seen, " ") .. ")")
	check(h.chassis.CFrame.X > 833, string.format("backwards, to x = %.1f", h.chassis.CFrame.X))
	local again = 0
	for _ = 1, 60 do
		race:frame(1 / 60, h, input(), clock, gate, 7)
		if race.mode ~= "libre" then again += 1 end
	end
	check(again == 0, "and it is not taken again at once")
end

print("who gets in, who does not")
do
	local function try(x, z, look, gate, speed)
		local race, h = Race.new(), horse(x, z, look)
		h:go(speed or 10)
		race:frame(1 / 60, h, input(1), 50, gate or { s = "libre", t = 0, c = { 0, 0, 0, 0, 0, 0 } }, 7)
		return race.mode, race.lane, race:take()
	end
	for lane, z in Carril.LANES do
		local mode, got = try(836, z + 2.5)
		check(mode == "guia" and got == lane, "stall " .. lane)
	end
	check(try(836, Carril.LANES[3], V3.new(1, 0, 0)) == "libre", "not who rides the other way")
	check(try(850, Carril.LANES[3]) == "libre", "not from far behind")
	check(try(836, 634) == "libre" and try(836, 698) == "libre", "not beside the gate")
	check(try(790, Carril.LANES[3]) == "libre", "not in front of it")
	check(try(836, Carril.LANES[3], nil, nil, -4) == "libre", "not backwards")
	local mode, _, list = try(836, Carril.LANES[3], nil, { s = "espera", t = 60, c = { 0, 0, 9, 0, 0, 0 } })
	check(mode == "libre" and list[1] and list[1][1] == "ocupado", "not where somebody stands")
	check(try(836, Carril.LANES[3], nil, { s = "corre", t = 40, c = { 0, 0, 0, 0, 0, 0 } }) == "libre", "not during a race")
	check(try(836, Carril.LANES[3], nil, { s = "espera", t = 60, c = { 0, 0, 7, 0, 0, 0 } }) == "guia", "but into a stall kept for me")
end

print("put into the stall from the plaza, things that go wrong")
do
	local race, h = Race.new(), horse(206, 566)
	local gate = { s = "libre", t = 0, c = { 0, 0, 0, 7, 0, 0 } }
	race:put(4)
	race:frame(1 / 60, h, input(1), 10, gate, 7)
	check(race.mode == "cajon" and race:take()[1][1] == "listo" and near(h.chassis.CFrame.Z, Carril.LANES[4], 0.01) and near(h.chassis.CFrame.X, 821.4, 0.01), "stands in stall 4")
	gate.s, gate.t = "listos", 12
	race:frame(1 / 60, h, input(0), 11.99, gate, 7)
	check(race.mode == "cajon", "the doors stay closed until the bell")
	race:frame(1 / 60, h, input(0), 12.001, gate, 7)
	check(race.mode == "corre", "and open then")
	race:lost()
	check(race.mode == "libre" and race:take()[2][1] == "fuera", "off the horse = out")

	race = Race.new()
	race:put(2)
	gate = { s = "espera", t = 20, c = { 0, 7, 0, 0, 0, 0 } }
	race:frame(1 / 60, h, input(0), 10, gate, 7)
	race:take()
	h.chassis.CFrame = CFrameX.lookAlong(V3.new(700, 5, 600), V3.new(-1, 0, 0))
	race:frame(1 / 60, h, input(0), 10.1, gate, 7)
	local list = race:take()
	check(race.mode == "libre" and list[1] and list[1][1] == "suelto" and list[1][2] == "lejos", "taken somewhere else = not in the gate any more")

	-- the server never answers: it asks again, and nothing opens
	race, h = Race.new(), horse(206, 566)
	race:put(5)
	local asked = 0
	for i = 1, 600 do
		race:frame(1 / 60, h, input(0), 10 + i / 60, { s = "libre", t = 0, c = { 0, 0, 0, 0, 0, 0 } }, 7)
		for _, e in race:take() do if e[1] == "listo" then asked += 1 end end
	end
	check(asked >= 5 and race.mode == "cajon", "no answer: asked " .. asked .. " times in 10 s")
	-- the server lets it go
	gate = { s = "espera", t = 99, c = { 0, 0, 0, 0, 7, 0 } }
	race:frame(1 / 60, h, input(0), 30, gate, 7)
	gate.c[5] = 0
	race:frame(1 / 60, h, input(0), 30.1, gate, 7)
	check(race.mode == "libre", "the server takes the stall away: free")

	-- the bell is heard late (a slow connection): the time starts when it is heard
	race, h = Race.new(), horse(206, 566)
	race:put(1)
	gate = { s = "espera", t = 99, c = { 7, 0, 0, 0, 0, 0 } }
	race:frame(1 / 60, h, input(0), 30, gate, 7)
	gate.s, gate.t = "listos", 31
	race:frame(1 / 60, h, input(0), 32.5, gate, 7)
	check(race.mode == "corre" and race.time < 0.05, "a bell heard 1.5 s late costs nothing")
	-- over the rail
	h.chassis.CFrame = CFrameX.lookAlong(V3.new(600, 1.65, 628), V3.new(-1, 0, 0))
	race:frame(1 / 60, h, input(1), 36, gate, 7)
	local out = race:take()
	check(race.mode == "libre" and out[#out][1] == "fuera" and out[#out][2] == "salio", "off the track = out")
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then require("@lune/process").exit(1) end
