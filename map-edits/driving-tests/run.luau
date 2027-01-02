-- A drag race without the game: the line takes the vehicle, the lights come, it runs 800 studs and slows down behind the line
-- (src/shared/Arranque/Run.luau with the numbers of src/shared/Arrancones.luau and the rules of src/shared/Carrera/Pace.luau).
-- The vehicle here is a dot with a speed.
--   lune run run.luau                     -> what happened and "RESULT: OK"
local fs, luau = require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Arrancones.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local A = luau.load(fs.readFile(root .. "src/shared/Arrancones.luau"), { debugName = "Arrancones" })()
-- (Lune's CFrame has no lookAlong and no Rotation with Lerp of its own kind)
local CFrameX = setmetatable({ lookAlong = function(p, d) return CF.lookAt(p, p + d) end }, { __index = CF })
local Pace, Mine = require("../../src/shared/Carrera/Pace"), require("./racing").Mine
local spot = { Parent = { Parent = { Arrancones = A, Carrera = { Pace = Pace, Mine = Mine } } } }
local Run = luau.load(fs.readFile(root .. "src/shared/Arranque/Run.luau"), {
	debugName = "Run", environment = { Vector3 = V3, CFrame = CFrameX, script = spot, require = function(what) return what end },
})()
local STRENGTH = { 48, 26, 1.32, 3, 0 }                          -- the motorcycle with nothing bought for it
local BEST = Pace.best(Pace.CARS, STRENGTH, A.LONG)

local bad = 0
local function check(ok, what)
	print((ok and "  ok   " or "  !!!  ") .. what)
	if not ok then bad += 1 end
end
local function near(a, b, by) return type(a) == "number" and math.abs(a - b) <= by end
local EAST, FRONT = V3.new(1, 0, 0), 7

-- a dot that goes where its driver wants. animal = a horse
local function vehicle(x, z, look, animal)
	local h = { v = 0, placed = 0, spec = { animal = animal }, sim = { forward = 0, groundY = -1.6, shell = { front = animal and -3 or -FRONT }, wheels = { { front = true, radius = 1.3, spin = 0 }, { front = false, radius = 1.3, spin = 0 } } } }
	h.chassis = { CFrame = CFrameX.lookAlong(V3.new(x, 2, z), look or EAST), AssemblyLinearVelocity = V3.zero }
	function h:go(v) self.v, self.sim.forward, self.chassis.AssemblyLinearVelocity = v, v, self.chassis.CFrame.LookVector * v end
	function h:place(cf) self.chassis.CFrame = cf self:go(0) self.placed += 1 end
	function h:step(dt, input, top, accel)
		self.sim.forward = self.v -- (as in the game: what it was before this step)
		if input.brake > 0.1 then self.v = math.max(0, self.v - 110 * input.brake * dt)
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

-- one race. o = { lane, fps, green = seconds after it stands, driver = function(t since green, run) -> gas, brake, nitro; from = { x, z, look },
-- shifts = how its presses are: seconds too late for the next change (or nil: doesn't press), later = its light comes this much after the
-- first one, strength = of the vehicle (or the motorcycle's) }. It opens its nitro when the pedal says so
local function race(o)
	local run, fps = Run.new(), o.fps or 60
	local dt, clock = 1 / fps, 100
	local lane, strength = o.lane or 2, o.strength or STRENGTH
	local from = o.from or { 438, A.LANES[lane] + 2.5 }
	local h = vehicle(from[1], from[2], from[3], o.animal)
	h:go(o.speed or 12)
	local gate = { s = "libre", t = 0, c = { 0, 0, 0, 0 }, k = { 0, 0, 0, 0 } }
	local log, green, held, jump = {}, nil, nil, 0
	local bottle, left, gasWas, pressed = { on = false, charge = 1 }, strength[4], 0, -1
	local crossed, opened, burnt
	local marks = {}
	for _ = 1, 60 * fps do
		clock += dt
		local gas, brake, nitro = o.driver(green and clock - green or -99, run, h)
		local i = input(gas, brake, nitro)
		i.press = gas > 0.3 and gasWas <= 0.3
		gasWas = gas
		local call = run.race
		if call then
			-- presses for the next change as early or late as it does
			local off = o.shifts and o.shifts(call.shifts)
			if off and call.due and pressed ~= call.shifts and call.due + off <= dt / 2 then i.press, pressed = true, call.shifts end
			if call.nitro and left > 0 and not o.dry then bottle.on = true end
			if bottle.on then left -= dt bottle.charge, bottle.on = math.max(0, left / strength[4]), left > 0 end
		end
		local was = h.chassis.CFrame.Position
		run:frame(dt, h, i, clock, gate, 7, bottle)
		jump = math.max(jump, run.mode ~= "corre" and run.mode ~= "frena" and (h.chassis.CFrame.Position - was).Magnitude / dt or 0)
		for _, e in run:take() do
			table.insert(log, { e[1], e[2], e[3], e[4], at = clock })
			if e[1] == "listo" and not green then
				gate.c[e[2]], gate.k[e[2]], gate.s = 7, strength, "espera"
				green = clock + (o.green or 4)
				gate.t = green - (o.later or 0)
				if o.later then
					gate.h = { 0, 0, 0, 0 }
					gate.h[e[2]] = o.later
				end
				if not o.open then gate.s = "listos" end
			end
			if e[1] == "verde" then opened = clock end
			if e[1] == "sale" then gate.c[lane] = 0 gate.s = "libre" green = nil end
		end
		if gate.s == "listos" and clock >= gate.t then gate.s = "corre" end
		if run.mode == "linea" and run.to then held = math.max(held or 0, (h.chassis.CFrame.Position - run.to.Position).Magnitude) burnt = math.max(burnt or 0, run.burn) end
		local before = h.chassis.CFrame.X + FRONT
		h:step(dt, i, o.top or 50, o.accel or 30)
		local after = h.chassis.CFrame.X + FRONT
		local function passes(at) return opened and before < at and after >= at and clock - opened + dt * (at - before) / (after - before) or nil end
		crossed = crossed or passes(A.FINISH)
		for n, far in A.SPLITS do marks[n] = marks[n] or passes(A.START + far) end
		if o.stop and o.stop(run, clock, log) then break end
	end
	return { run = run, log = log, held = held or 0, crossed = crossed, marks = marks, vehicle = h, clock = clock, jump = jump, burnt = burnt or 0 }
end
local function first(r, what) for _, e in r.log do if e[1] == what then return e end end return nil end
local function good(t) return t >= 0.25 and 1 or 0, 0 end -- a good start: a quarter of a second after the light
local function over(_, _, log) return #log > 0 and log[#log][1] == "suelto" end
local function there(_, _, log) return first({ log = log }, "meta") ~= nil end
local function exact() return 0 end

print("onto the line, green, over the other line, slowing down")
for _, fps in { 30, 60, 120 } do
	Mine.Lag = 0
	local r = race({ fps = fps, shifts = exact, driver = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.4 or 0, 0 end, stop = over })
	local meta = first(r, "meta")
	check(first(r, "entra") and first(r, "listo") and first(r, "verde") and first(r, "arranca") and meta ~= nil, fps .. " fps: entra, listo, verde, arranca, meta")
	check(r.held < 0.21, string.format("%d fps: it stands still on the line (%.3f studs)", fps, r.held))
	check(r.jump < 60, string.format("%d fps: nothing jumps on the way to it (%.0f studs/s at the most)", fps, r.jump))
	check(meta and near(meta[2], r.crossed, 0.5 / fps + 0.004), string.format("%d fps: time %.4f, really crossed after %.4f", fps, meta and meta[2] or 0, r.crossed or 0))
	check(near(r.run.react, 0.25, 1.1 / fps), string.format("%d fps: reaction %.3f", fps, r.run.react or -1))
	check(near(r.run.splits[1], r.marks[1], 0.5 / fps + 0.004) and near(r.run.splits[2], r.marks[2], 0.5 / fps + 0.004), string.format("%d fps: 60 feet after %.3f (really %.3f), half after %.3f (%.3f)", fps, r.run.splits[1] or 0, r.marks[1] or 0, r.run.splits[2] or 0, r.marks[2] or 0))
	check(not first(r, "rojo") and not r.run.red, fps .. " fps: no red light")
	check(meta and near(meta[2], r.run.react + BEST, 0.03), string.format("%d fps: perfect presses and the nitro in its zone: %.3f = reaction + perfect run (%.3f)", fps, meta and meta[2] or 0, BEST))
	check(meta and meta[4][1] < 0.01 and meta[4][2] < 0.03, string.format("%d fps: its slip: %.3f lost with the changes, %.3f with the nitro", fps, meta and meta[4][1] or -1, meta and meta[4][2] or -1))
	local n, all = 0, true
	for _, e in r.log do if e[1] == "cambio" then n += 1 all = all and e[2] == "perfecto" and e[4] == n end end
	check(n == 6 and all, fps .. " fps: " .. n .. " changes, all perfect")
	check(r.run.race == nil and r.run.mode == "libre", fps .. " fps: and the pedals are mine again")
	check(r.vehicle.chassis.CFrame.X < A.FINISH + 150, string.format("%d fps: slow again at x = %.0f", fps, r.vehicle.chassis.CFrame.X))
end

print("the photo finish from the sky: it brakes until it stands, and waits for the end of the picture")
do
	Mine.Lag = 0
	-- o.stop is asked in every frame: 4.5 s of picture, from the frame after the line
	local began, freed
	local r = race({ shifts = exact, driver = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.4 or began and 1 or 0, 0 end, stop = function(run, clock, log)
		if run.mode == "frena" and not began then began, run.sky = clock, true end
		if began and clock - began >= 4.5 then run.sky = false end
		if began and run.mode == "libre" then freed = freed or clock - began end
		return over(nil, nil, log)
	end })
	check(freed and freed > 4.49 and freed < 4.6, string.format("the gas stays down all the time: mine again after %.2f s", freed or -1))
	check(r.vehicle.v < 0.01 and r.vehicle.chassis.CFrame.X < A.FINISH + 70, string.format("it stands at x = %.0f", r.vehicle.chassis.CFrame.X))
end

print("the time does not depend on how fast the phone is")
do
	local times = {}
	for _, fps in { 24, 30, 45, 60, 90, 120, 240 } do
		Mine.Lag = 0
		local r = race({ fps = fps, shifts = exact, driver = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.3 or 0, 0 end, stop = there })
		table.insert(times, first(r, "meta")[2])
	end
	table.sort(times)
	check(times[#times] - times[1] < 0.06, string.format("%.3f to %.3f s", times[1], times[#times]))
end

print("every vehicle really gets as far as its run says")
do
	for name, k in { ["the Razer with nothing"] = { 62, 30, 1.39, 3, 0 }, ["the Pony with nothing"] = { 122, 40, 1.35, 3, 0 }, ["the Toro with nothing"] = { 145, 46, 1.4, 3, 0 }, ["the Toro with everything"] = { 193, 71.3, 1.62, 5, 1 } } do
		local best = Pace.best(Pace.CARS, k, A.LONG)
		for _, fps in { 30, 60, 120 } do
			Mine.Lag = 0
			local r = race({ fps = fps, strength = k, shifts = exact, driver = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.3 or 0, 0 end, stop = there })
			local meta = first(r, "meta")
			check(near(meta[2], r.run.react + best, 0.035) and near(meta[2], r.crossed, 0.5 / fps + 0.004), string.format("%s, %d fps: %.3f s on the way, perfect is %.3f", name, fps, meta[2] - r.run.react, best))
		end
	end
end

print("trying and not trying")
do
	local function go(o)
		Mine.Lag = o.lag or 0
		o.driver, o.stop = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.3 or 0, 0 end, there
		local r = race(o)
		local meta = first(r, "meta")
		local words = {}
		for _, e in r.log do if e[1] == "cambio" then table.insert(words, e[2]) end end
		return meta[2] - r.run.react, meta[4], words, r
	end
	local perfect = go({ shifts = exact })
	local lazy, lost, words = go({ dry = true })
	check(lazy > perfect + 3 and lost[1] > 1.5 and #words >= 4 and words[1] == "nada", string.format("only holding the gas: %.2f s instead of %.2f (%.2f with the changes, %.2f with the nitro)", lazy, perfect, lost[1], lost[2]))
	local late, lost2, words2 = go({ shifts = function() return 0.25 end })
	check(late > perfect + 0.2 and late < lazy and words2[1] == "tarde" and lost2[1] > 0.2, string.format("a quarter of a second late every time: %.2f s (%s)", late, table.concat(words2, " ")))
	local soon, _, words3 = go({ shifts = function() return -0.3 end })
	check(soon > perfect + 0.2 and soon < lazy and words3[1] == "temprano", string.format("too early every time: %.2f s (%s)", soon, table.concat(words3, " ")))
	local one = go({ shifts = function(n) return n ~= 2 and 0 or nil end })
	check(one > perfect + 0.1 and one < late + 0.5, string.format("one change forgotten: %.2f s", one))
	-- a phone that is a little slow: what one sees and the press arrive late, and it learns that
	local _, _, words4, slow = go({ shifts = function() return 0.1 end })
	check(Mine.Lag > 0.05 and words4[#words4] == "perfecto", string.format("always a tenth late: that is the phone (it allows for %.3f s now: %s)", Mine.Lag, table.concat(words4, " ")))
	check(slow.run.mine.pace.streak >= 3, "and they count as perfect from then on")
end

print("the brake in the middle of it")
do
	Mine.Lag = 0
	local r = race({ shifts = exact, driver = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.3 or 0, run.mode == "corre" and run.time > 3 and run.time < 3.5 and 1 or 0 end, stop = there })
	local lost = first(r, "meta")[2] - r.run.react - BEST
	check(lost > 0.3 and lost < 2, string.format("half a second of brake costs %.2f s, and it goes on from where it is", lost))
end

print("several players: the slower vehicle goes first")
do
	Mine.Lag = 0
	local r = race({ shifts = exact, later = 2.5, green = 6, driver = function(t, run) return run.mode == "corre" and good(run.time) or t < -50 and 0.3 or 0, 0 end, stop = there })
	local green, meta = first(r, "verde"), first(r, "meta")
	check(green ~= nil and not first(r, "rojo"), "waits for its own light, no red one")
	check(near(meta[2], 0.25 + BEST, 0.04), string.format("its time counts from its own light: %.3f", meta[2]))
	local jumpy = race({ later = 2.5, green = 6, driver = function(t, run) return run.mode == "corre" and 1 or run.mode == "linea" and t > -0.6 and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(first(jumpy, "rojo") ~= nil, "gas at its own ambers: red light")
	local warm = race({ later = 2.5, green = 6, driver = function(t, run) return run.mode == "corre" and 1 or run.mode == "linea" and t > -2.9 and t < -2.4 and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(first(warm, "rojo") == nil, "gas when the other one's light is green: nothing happens")
end

print("warming the tires, and the red light")
do
	-- gas all the time while it waits: smoke first; when the ambers come the thumb is still on it = red
	local r = race({ green = 5, driver = function(t, run) return (run.mode == "corre" or run.mode == "linea") and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(r.burnt > 0.99 and first(r, "quema") ~= nil, string.format("gas on the line: the tires spin (%.2f) and the people see it", r.burnt))
	check(r.held < 0.21, string.format("and it stands on its line all the same (%.3f)", r.held))
	check(first(r, "rojo") ~= nil and near(r.clock, r.clock, 1), "the gas stays down when the ambers come: red light")
	-- lets go when the letters say so
	local clean = race({ green = 5, driver = function(t, run) return run.mode == "corre" and 1 or run.mode == "linea" and t < -Run.Quiet and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(clean.burnt > 0.99 and not first(clean, "rojo"), "lets go in time: no red light")
	local late = race({ green = 5, driver = function(t, run) return run.mode == "corre" and 1 or run.mode == "linea" and t < -3 * A.STEP + 0.25 and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(not first(late, "rojo"), "a thumb that lets go a moment after the first amber is forgiven")
	local lost = first(r, "meta")[2] - first(clean, "meta")[2]
	check(near(lost, A.EARLY, 0.06), string.format("the red light costs %.2f s", lost))
	local jumpy = race({ green = 5, driver = function(t, run) return run.mode == "corre" and 1 or run.mode == "linea" and t > -0.2 and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(first(jumpy, "rojo") ~= nil, "gas at the third amber: red light")
	local nitro = race({ green = 5, driver = function(t, run) return run.mode == "corre" and 1 or 0, 0, run.mode == "linea" and t > -1 end, stop = there })
	check(first(nitro, "rojo") ~= nil, "nitro before green as well")
	local dead = race({ green = 5, driver = function(t, run) return run.mode == "corre" and run.time > 0 and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(near(dead.run.react, 0, 0.04) and not first(dead, "rojo"), string.format("exactly with the light: %.3f", dead.run.react))
	local horse = race({ green = 5, animal = true, driver = function(t, run) return run.mode == "corre" and 1 or run.mode == "linea" and t < -3 and 1 or t < -50 and 0.3 or 0, 0 end, stop = there })
	check(horse.burnt == 0 and first(horse, "meta") ~= nil, "a horse burns no rubber")
end

print("the curve onto the line from the way in")
do
	for _, from in { { 425, 440, V3.new(0.35, 0, 0.94).Unit }, { 428, 447, V3.new(0.72, 0, 0.69).Unit }, { 441, 470, V3.new(0.95, 0, -0.3).Unit } } do
		local look = from[3]
		local r = race({ from = from, speed = 20, driver = function(t, run) return run.mode == "corre" and 1 or t < -50 and 0.2 or 0, 0 end, stop = function(_, clock, log) return first({ log = log }, "listo") ~= nil or clock > 104 end })
		print(string.format("       from %.0f %.0f looking %.2f %.2f: %s, %.0f studs/s at the most", from[1], from[2], look.X, look.Z, first(r, "listo") and "stands in lane " .. first(r, "listo")[2] or "not taken", r.jump))
		check(r.jump < 75, "no jumps")
	end
end

print("changing one's mind")
do
	local r = race({ green = 30, driver = function(_, run) return 0.2, run.mode == "linea" and 1 or 0 end, stop = function(run, _, log) return first({ log = log }, "sale") ~= nil and run.mode == "libre" end })
	check(first(r, "sale") == nil, "not once the lights are coming")
	r = race({ green = 30, open = true, driver = function(_, run) return 0, run.mode == "linea" and 1 or 0 end, stop = function(run, _, log) return first({ log = log }, "sale") ~= nil and run.mode == "libre" end })
	check(first(r, "sale") ~= nil and near(r.vehicle.chassis.CFrame.X, A.START - A.NOSE - FRONT - Run.Back, 0.6), string.format("holding the brake before that rolls it back, to x = %.1f", r.vehicle.chassis.CFrame.X))
	local again = 0
	local gate = { s = "libre", t = 0, c = { 0, 0, 0, 0 } }
	for _ = 1, 60 do
		r.run:frame(1 / 60, r.vehicle, input(), r.clock, gate, 7)
		if r.run.mode ~= "libre" then again += 1 end
	end
	check(again == 0, "and it is not taken again at once")
end

print("who gets onto the line, who does not")
do
	local function try(x, z, look, gate, speed)
		local run, h = Run.new(), vehicle(x, z, look)
		h:go(speed or 10)
		run:frame(1 / 60, h, input(1), 50, gate or { s = "libre", t = 0, c = { 0, 0, 0, 0 } }, 7)
		return run.mode, run.lane, run:take()
	end
	for lane, z in A.LANES do
		local mode, got = try(440, z + 3)
		check(mode == "guia" and got == lane, "lane " .. lane)
	end
	check(try(440, A.LANES[2], V3.new(-1, 0, 0)) == "libre", "not who drives the other way")
	check(try(420, A.LANES[2]) == "libre", "not from far behind")
	check(try(440, 436) == "libre" and try(440, 508) == "libre", "not beside the asphalt")
	check(try(470, A.LANES[2]) == "libre", "not in front of it")
	check(try(440, A.LANES[2], nil, nil, -4) == "libre", "not backwards")
	check(try(440, A.LANES[2], nil, nil, 50) == "libre", "not who races through")
	local mode, _, list = try(440, A.LANES[2], nil, { s = "espera", t = 60, c = { 0, 9, 0, 0 } })
	check(mode == "libre" and list[1] and list[1][1] == "ocupado" and list[1][2] == "carril", "not where somebody stands")
	mode, _, list = try(440, A.LANES[2], nil, { s = "corre", t = 40, c = { 0, 0, 0, 0 } })
	check(mode == "libre" and list[1] and list[1][2] == "carrera", "not during a race")
	check(try(440, A.LANES[2], nil, { s = "espera", t = 60, c = { 0, 7, 0, 0 } }) == "guia", "but into a lane kept for me")
end

print("put on the line from somewhere else, things that go wrong")
do
	local run, h = Run.new(), vehicle(A.FINISH + 120, 470)
	local gate = { s = "libre", t = 0, c = { 0, 0, 7, 0 } }
	run:put(3)
	run:frame(1 / 60, h, input(1), 10, gate, 7)
	check(run.mode == "linea" and run:take()[1][1] == "listo" and near(h.chassis.CFrame.Z, A.LANES[3], 0.01) and near(h.chassis.CFrame.X, A.START - A.NOSE - FRONT, 0.01) and near(h.chassis.CFrame.Y, 2, 0.01), "stands in lane 3, its bumper at the line")
	gate.s, gate.t = "listos", 12
	run:frame(1 / 60, h, input(0), 11.99, gate, 7)
	check(run.mode == "linea", "it stays there until green")
	run:frame(1 / 60, h, input(0), 12.001, gate, 7)
	check(run.mode == "corre", "and is free then")
	run:lost()
	local out = run:take()
	check(run.mode == "libre" and out[#out][1] == "fuera" and out[#out][2] == "bajo", "gets out = out")

	run = Run.new()
	run:put(2)
	gate = { s = "espera", t = 20, c = { 0, 7, 0, 0 } }
	run:frame(1 / 60, h, input(0), 10, gate, 7)
	run:take()
	h.chassis.CFrame = CFrameX.lookAlong(V3.new(700, 5, 600), EAST)
	run:frame(1 / 60, h, input(0), 10.1, gate, 7)
	local list = run:take()
	check(run.mode == "libre" and list[1] and list[1][1] == "suelto" and list[1][2] == "lejos", "taken somewhere else = not on the line any more")

	-- the server never answers: it asks again, and no light comes
	run, h = Run.new(), vehicle(430, 513)
	run:put(1)
	local asked = 0
	for i = 1, 600 do
		run:frame(1 / 60, h, input(0), 10 + i / 60, { s = "libre", t = 0, c = { 0, 0, 0, 0 } }, 7)
		for _, e in run:take() do if e[1] == "listo" then asked += 1 end end
	end
	check(asked >= 5 and run.mode == "linea", "no answer: asked " .. asked .. " times in 10 s")
	gate = { s = "espera", t = 99, c = { 7, 0, 0, 0 } }
	run:frame(1 / 60, h, input(0), 30, gate, 7)
	gate.c[1] = 0
	run:frame(1 / 60, h, input(0), 30.1, gate, 7)
	check(run.mode == "libre", "the server takes the lane away: free")

	-- the light is seen late (a slow connection): the time starts when it is seen
	run, h = Run.new(), vehicle(430, 513)
	run:put(1)
	gate = { s = "espera", t = 99, c = { 7, 0, 0, 0 } }
	run:frame(1 / 60, h, input(0), 30, gate, 7)
	gate.s, gate.t = "listos", 31
	run:frame(1 / 60, h, input(0), 32.5, gate, 7)
	check(run.mode == "corre" and run.time < 0.05, "a green light seen 1.5 s late costs nothing")
	h.chassis.CFrame = CFrameX.lookAlong(V3.new(700, 2, 530), EAST)
	run:frame(1 / 60, h, input(1), 36, gate, 7)
	out = run:take()
	check(run.mode == "libre" and out[#out][1] == "fuera" and out[#out][2] == "salio", "off the strip = out")
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then require("@lune/process").exit(1) end
