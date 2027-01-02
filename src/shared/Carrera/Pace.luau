--[[
  DE CERO A STREAMER - Pace: how a race is decided, on the drag strip and on the horse track

  A race has to be fair, and one has to try. So the rival of the house gets exactly the strength of what I drive, and both run by
  the same rules, the ones in here. For every vehicle there is a perfect run (from its top speed, its pull and its nitro).
  Whoever drives loses time against it:
      at the start      every moment between the green light (the bell) and the gas
      on the way        cars: changing gear too early or too late. Horses: every stride one doesn't ride along with
      with the nitro    opened while the tires still spin, or so late that it isn't used up at the line (a horse: out of rhythm)
  Who loses less wins. What one buys makes the perfect run faster, and gives a small start over the house (Pace.EDGE).

  The server, every phone and the tests run the same numbers: no Roblox in here, and nothing that could come out differently.

    Pace.strength(attributes, stock)          how strong a vehicle is: { top speed, pull, nitro x, seconds of nitro, 0..1 bought }
    Pace.best(rules, strength, long)          the perfect run: seconds from the gas to the line. rules = Pace.CARS or Pace.HORSES
    Pace.lazy(rules, strength, long)          the same for somebody who only holds the gas: nobody who races takes longer
    Pace.window(rules, strength, long)        studs from, to: opened in between the nitro is worth all it can be, or nearly
    local run = Pace.new(rules, strength, long)     somebody's run, from the moment of the gas on
    run:step(dt, tap, open)                   tap = CAMBIO / ARRE was pressed in this frame, open = the nitro burns
        run.far, run.speed                    studs from the line, studs/s: what the vehicle has to do (Physics: input.goal)
        run.gear, run.rpm, run.shifts         cars: the gear one hears and sees, 0..1, how many changes so far
        run.due                               { seconds until the next moment to press (below 0: after it), and the one after that }
        run.said                              what the last press was worth: { word, seconds off, number }, word = "perfecto", "bien",
                                              "temprano", "tarde", or "nada" (nobody pressed); number = how many so far
        run.streak                            how many good ones in a row
        run.missed, run.late                  seconds lost on the way so far; it is past the moment now
        run.zone                              the nitro is worth all of it now
    run.lag                                   seconds from what one sees to the press arriving here (0 = none): doesn't count as late
    run:at(far)                               it was held up, and really is here: the run goes on from there
    run:ahead(seconds)                        how far it will be by then, if everything goes on like this
    Pace.lost(missed, seconds, react, best)   a finished run: seconds lost on the way, and with the nitro
    Pace.plan(rules, strength, long, driver, seed, best, room)     the whole run of a rival, from the green light to standing still
    Pace.rival(track, who, strength, seed)    the same for one of Arrancones.RIVALS or Carril.RIVALS against somebody with this strength
    Pace.slip(plan)                           its numbers for the card: { react, missed, nitro, time, speed }
    Pace.where(plan, t) -> far, speed, nitro, gear, rpm, pull
]]
local Pace = {}
Pace.__index = Pace

local min, max, abs, exp, log, floor, ceil, clamp, sqrt, huge = math.min, math.max, math.abs, math.exp, math.log, math.floor, math.ceil, math.clamp, math.sqrt, math.huge

---------------------------------------------------------------------
-- The rules
---------------------------------------------------------------------
Pace.PERFECT = 0.08        -- seconds off, to either side: perfect, costs nothing
Pace.GOOD = 0.20           -- up to here it is still a good one
Pace.EDGE = 0.15           -- seconds of a start over the house for somebody who has bought everything there is
local RISE = 0.15          -- this part of the top speed comes little by little, all the way to the line
local UP, DOWN = 0.4, 0.25 -- how fast a lost moment shows: the speed drops by this part of it per second, and comes back
local BOG = 0.22           -- it never drops by more than that
local BURN, FADE = 0.7, 1.4 -- seconds until the nitro pushes with all it has, and until that is gone again
local WORTH = 2.5          -- seconds a whole bottle can save at the most: the race is not decided by the bottle alone
local TICK = 1 / 120

Pace.CARS = {
	kind = "cars",
	grip = 65,             -- studs: until the mark of the 60 feet the tires spin. Nitro only makes them smoke,
	spin = 0.3,            -- and costs this many seconds for every second it burns too soon
	early = 0.5,           -- seconds lost for every second a gear comes too early (past PERFECT)...
	late = 0.5,            -- ...and too late
	latest = 1.0,          -- after that it changes by itself
	soonest = 0.6,         -- a press before that is not meant for this change: nothing happens
	rest = 0.3,            -- seconds after a change in which a second press counts for nothing
}
Pace.HORSES = {
	kind = "horses",
	grip = 0, spin = 0,
	first = 0.95,          -- seconds from the gas to the first ARRE
	beat = 2 / 3.1,        -- one for every two strides of a horse that runs as fast as it can (Horse: FASTEST)
	close = 0.17,          -- up to here it was with the horse
	soft = 0.33,           -- seconds lost for every second off, up to there
	bad = 0.07, none = 0.09, stray = 0.025,     -- seconds lost: out of step, nobody pressed, pressed in between
	window = 0.30,         -- a press further away than that is not meant for this one
	least = 0.35,          -- the spurs of somebody who doesn't ride along at all
}

---------------------------------------------------------------------
-- The run without nitro: v' = a (1 - (v / top)^2) as far as RISE lets it, and the rest little by little
---------------------------------------------------------------------
local LN2 = log(2)
local function lncosh(x) return x + log(1 + exp(-2 * x)) - LN2 end
local function tanh(x) local e = exp(-2 * x) return (1 - e) / (1 + e) end

local function profile(top, pull, long)
	local v = (1 - RISE) * top
	pull /= 1 + max(0, pull - 30) / 100 -- (tires can only hand over so much)
	local function far(t) return v * v / pull * lncosh(pull * t / v) + RISE * top * t end
	local a, b = 0, 200
	for _ = 1, 50 do
		local m = (a + b) / 2
		if far(m) < long then a = m else b = m end
	end
	return { v = v, pull = pull, rise = RISE * top / b, time = b, long = long }
end
local function farOf(p, t) return t <= 0 and 0 or p.v * p.v / p.pull * lncosh(p.pull * t / p.v) + p.rise * t * t end
local function speedOf(p, t) return t <= 0 and 0 or p.v * tanh(p.pull * t / p.v) + 2 * p.rise * t end
local function timeOf(p, far, most)
	local a, b = 0, most
	for _ = 1, 30 do
		local m = (a + b) / 2
		if farOf(p, m) < far then a = m else b = m end
	end
	return b
end

function Pace.strength(attr, stock)
	stock = stock or {}
	local top, pull = attr.MaxSpeed or stock.speed or 60, attr.Accel or stock.accel or 28
	local base, first = attr.BaseMaxSpeed or stock.speed or top, attr.BaseAccel or stock.accel or pull
	-- how much of what the garage sells is in it: engine, turbo, nitro
	local bought = (clamp((top / base - 1) / 0.33, 0, 1) + clamp((pull / first - 1) / 0.55, 0, 1) + clamp(((attr.NitroNivel or 1) - 1) / 3, 0, 1)) / 3
	local function two(x) return floor(x * 100 + 0.5) / 100 end
	return { two(clamp(top, 20, 400)), two(clamp(pull, 8, 200)), two(clamp(attr.NitroPower or 1, 1, 2.5)), two(clamp(attr.NitroTime or 0, 0, 12)), two(bought) }
end

-- where one changes gear, in seconds of the perfect run without nitro: closer together at the start, as in a real car. A run that
-- is over sooner has fewer of them, so there is always time to think of the next one. One of them, never the first, comes right after
-- the tires got their grip (`grip` = when): there the nitro belongs, and one press of NITRO is good for both (Carrera/Mine)
local WITH = 0.2
local function changes(time, grip)
	local n = clamp(floor(1.6 + 0.33 * time + 0.5), 3, 6)
	local list = {}
	for i = 1, n do list[i] = time * (i / (n + 1)) ^ 1.2 end
	-- the one next to it moves there, and the others with it
	local at, k = grip + WITH, 2
	for i = 3, n do if abs(list[i] - at) < abs(list[k] - at) then k = i end end
	local was = list[k]
	for i = 1, n do list[i] = i <= k and list[i] * at / was or at + (list[i] - was) * (time - at) / (time - was) end
	return list
end

---------------------------------------------------------------------
function Pace.new(rules, strength, long)
	local p = profile(strength[1], strength[2], long)
	local more = strength[3] - 1                            -- how much faster the nitro makes it, and for how long
	local most = WORTH / max(strength[4] + (FADE - BURN) / 2, 1)
	local self = setmetatable({
		rules = rules, road = p, long = long, pace = 1,
		gain = min(more * min(1, p.time / 8), most),
		t = 0, clock = 0, far = 0, speed = 0, boost = 0, debt = 0, drag = 0, missed = 0, streak = 0, count = 0, strays = 0,
		gear = 1, shifts = 0, rpm = 0.35, since = 0, late = false, zone = false, rhythm = 0.5, due = {}, lag = 0,
	}, Pace)
	if rules.kind == "cars" then self.marks = changes(p.time, timeOf(p, rules.grip, p.time)) else self.beat = rules.first end
	self:look(1)
	return self
end

local function owe(self, seconds)
	self.debt += seconds
	self.missed += seconds
end
local function say(self, word, off)
	self.count += 1
	self.said = { word, off, self.count }
	self.streak = (word == "perfecto" or word == "bien") and self.streak + 1 or 0
end

-- cars: how long until the needle is where one changes gear, and where it is now
local LOW = { 0.35, 0.6 } -- the needle right after the start and right after a change
function Pace:look(rate)
	if self.beat then
		self.due[1], self.due[2] = self.beat - self.t, self.beat + self.rules.beat - self.t
		return
	end
	local list = self.marks
	local g = self.gear
	local from, to = list[g - 1] or 0, list[g]
	self.due[1] = to and (to - self.clock) / rate or nil
	self.due[2] = nil
	local low = LOW[min(g, 2)]
	if to then
		local u = (self.clock - from) / (to - from)
		self.rpm = min(1, low + (0.94 - low) * u)
	else
		self.rpm = min(1, low + 0.36 * (self.clock - from) / (self.road.time - from)) -- (the last one goes on to the line)
	end
end

local function change(self, word, off)
	say(self, word, off)
	self.gear += 1
	self.shifts += 1
	self.since, self.late = 0, false
end

function Pace:drive(h, tap, rate)
	local r = self.rules
	self.since += h
	if not self.due[1] then return end
	local off = -self.due[1] - self.lag -- below 0: too early
	if tap and self.since > r.rest and off > -r.soonest then
		if off < -Pace.PERFECT then owe(self, r.early * (-off - Pace.PERFECT)) end
		change(self, abs(off) <= Pace.PERFECT and "perfecto" or abs(off) <= Pace.GOOD and "bien" or off < 0 and "temprano" or "tarde", off)
	elseif off > Pace.PERFECT then
		-- the engine hangs on its limit, and the other one doesn't wait
		self.late = true
		owe(self, r.late * h)
		if off > r.latest then change(self, "nada", off) end
	end
end

function Pace:ride(h, tap)
	local r = self.rules
	local off = self.t - self.beat - self.lag
	local q
	if tap then
		if off > -r.window then
			local d = abs(off)
			if d <= Pace.PERFECT then q = 1 say(self, "perfecto", off)
			elseif d <= r.close then
				q = 0.7
				owe(self, r.soft * (d - Pace.PERFECT))
				say(self, "bien", off)
			else
				q = 0.2
				owe(self, r.bad)
				say(self, off < 0 and "temprano" or "tarde", off)
			end
			self.beat += r.beat
		else
			self.strays += 1
			owe(self, r.stray)
		end
	elseif off > r.window - 0.05 then
		q = 0
		owe(self, r.none)
		say(self, "nada", off)
		self.beat += r.beat
	end
	if q then
		self.rhythm += (q - self.rhythm) * 0.3
		self.shifts += 1
	end
end

function Pace:step(dt, tap, open)
	local n = max(1, ceil(dt / TICK - 1e-6))
	local h = dt / n
	local r, p = self.rules, self.road
	for i = 1, n do
		self.t += h
		-- the nitro: with the tires still spinning, or a horse out of its rhythm, it is not worth much
		local want = 0
		self.zone = self.far >= r.grip
		if open and self.zone then
			want = self.beat and r.least + (1 - r.least) * min(1, self.rhythm * 1.1) or 1
		elseif open then self.debt += r.spin * h end
		self.boost += clamp(want - self.boost, -h / FADE, h / BURN)
		-- what was lost shows little by little: it bogs down, and catches up with itself again
		local most = min(BOG, sqrt(2 * DOWN * self.debt))
		self.drag += clamp(most - self.drag, -2 * DOWN * h, UP * h)
		if self.drag * h > self.debt then self.drag = self.debt / h end
		self.debt -= self.drag * h
		local rate = max(0.05, (1 + self.gain * self.boost - self.drag) * self.pace)
		self.clock += rate * h
		self.far, self.speed = farOf(p, self.clock), speedOf(p, self.clock) * rate
		self:look(rate)
		local press = tap and i == 1
		if self.beat then self:ride(h, press) else self:drive(h, press, rate) end
	end
	self:look(max(0.05, (1 + self.gain * self.boost - self.drag) * self.pace))
end

-- how far it will be in so many seconds, if everything goes on like this
function Pace:ahead(seconds)
	return farOf(self.road, self.clock + seconds * max(0.05, (1 + self.gain * self.boost - self.drag) * self.pace))
end

-- something held it up (a wall, another car, the brake): it is here and not where it should be. The run goes on from here
function Pace:at(far)
	local p = self.road
	local b = timeOf(p, far, self.clock)
	self.missed += max(0, self.clock - b)
	self.clock, self.far = b, farOf(p, b)
	self:look(1)
end

-- where the time went: what the start, the changes (the strides) and the nitro cost, all together is what one was slower than perfect
function Pace.lost(missed, seconds, react, best)
	local all = max(0, seconds - react - best)
	missed = min(missed, all)
	return missed, all - missed
end

---------------------------------------------------------------------
-- The perfect run
---------------------------------------------------------------------
-- a run to the line with somebody at the wheel: f(run) -> tap, open. Returns seconds (exact between two steps) and the run
local function race(run, f, dt)
	while run.t < 90 do
		local before, t = run.far, run.t
		local tap, open = f(run)
		run:step(dt, tap, open)
		if run.far >= run.long then return t + dt * (run.long - before) / max(run.far - before, 1e-9), run end
	end
	return huge, run
end
local known = {}
local function perfect(rules, strength, long, wait)
	local run = Pace.new(rules, strength, long)
	local left, from, at = strength[4], nil, 0
	local path, i = {}, 0
	local time = race(run, function(r)
		if i % 12 == 0 then table.insert(path, r.far) end
		i += 1
		local open = left > 0 and r.far >= rules.grip and r.count >= wait
		if open then
			left -= TICK
			if not from then from, at = r.far, r.t end
		end
		return (r.due[1] or huge) <= TICK / 2, open
	end, TICK)
	return { time = time, path = path, from = from or 0, at = at, gain = run.gain }
end
local function know(rules, strength, long)
	local key = string.format("%s %g %g %g %g %g", rules.kind, strength[1], strength[2], strength[3], strength[4], long)
	if not known[key] then
		local best = { time = huge }
		-- a horse has to find its rhythm first: after how many strides are the spurs worth the most?
		for wait = 0, rules.kind == "horses" and 6 or 0 do
			local one = perfect(rules, strength, long, wait)
			if one.time < best.time then best = one end
		end
		known[key] = best
	end
	return known[key]
end
function Pace.best(rules, strength, long) return know(rules, strength, long).time end
function Pace.lazy(rules, strength, long)
	local run = Pace.new(rules, strength, long)
	while run.far < long and run.t < 60 do run:step(TICK * 2, false, false) end
	return run.t
end
function Pace.window(rules, strength, long)
	local b = know(rules, strength, long)
	-- the latest moment to burn all of it, and then some: until it costs a tenth of a second
	local last = max(b.at, b.time - strength[4] - 0.2) + 0.1 * (1 + b.gain) / max(b.gain, 0.02)
	return b.from, max(b.from + 0.05 * long, b.path[clamp(floor(last * 10) + 1, 1, #b.path)]) -- (it knows the run every tenth of a second)
end

---------------------------------------------------------------------
-- How a rival runs: by the same rules, with hands of its own.
-- driver = { react = seconds until it is on the gas,
--     off = how far its presses are from the right moment (seconds, on average), early = how many of them come too early (0..1),
--     miss = how many strides it forgets (0..1, horses),
--     nitro = { when: 0 = as soon as it is worth all of it, 1 = as late as it can be to burn all of it, -1 = right at the start;
--               how much of it (0..1) } }
-- best = the perfect run of whoever it runs against: the rival gets the same one, whatever it drives itself
-- room = studs behind the line until it stands still
---------------------------------------------------------------------
local STEP = 1 / 30
function Pace.plan(rules, strength, long, driver, seed, best, room)
	local own = Pace.best(rules, strength, long)
	local target = (best or own) + Pace.EDGE * (strength[5] or 0)
	local run = Pace.new(rules, strength, long)
	run.pace = own / target
	-- its luck of today: the same numbers everywhere
	local luck = floor(seed or 0) % 2147483646 + 1
	local function random()
		luck = luck * 16807 % 2147483647
		return luck / 2147483647
	end
	for _ = 1, 3 do random() end
	local aim, aimed, skip = 0, -1, false
	local function press(r)
		local due = r.due[1]
		if not due then return false end
		if aimed ~= r.count then
			aimed = r.count
			local off = (driver.off or 0) * (0.5 + random())
			aim = random() < (driver.early or 0.3) and -off or off
			skip = random() < (driver.miss or 0)
			if r.beat then aim = clamp(aim, -0.28, 0.24) else aim = clamp(aim, -0.55, 0.95) end
		end
		return not skip and due + aim <= STEP / 8
	end
	local when, burn = driver.nitro[1], driver.nitro[2] * strength[4]
	local zone, opens -- since when the nitro is worth it, and when this one opens it
	local function open(r, h)
		if not zone and (when < 0 or r.zone and (not r.beat or r.count >= 3)) then
			zone = r.t
			opens = zone + max(when, 0) * max(0, target - burn - 0.6 - zone)
			burn = min(burn, driver.nitro[2] * max(0.5, target - opens))
		end
		if not opens or r.t < opens or burn <= 0 then return false end
		burn -= h
		return true
	end

	local out = { far = { 0 }, fast = { 0 }, nitro = { 0 }, gear = { 1 }, rpm = { 0.35 }, off = { 0 } }
	local arrived, cross, f
	local s, v, stop = 0, 0, 30
	local i = 0
	while i < 2400 do
		i += 1
		local t = i * STEP
		if not arrived then
			local before = s
			-- four steps for each one that is kept
			for k = 1, 4 do
				local at = (i - 1 + k / 4) * STEP
				local go = min(STEP / 4, at - driver.react)
				if go > 0 then
					local last, was = run.far, run.t
					run:step(go, press(run), open(run, go))
					if not arrived and run.far >= long then
						arrived = driver.react + was + go * (long - last) / max(run.far - last, 1e-9)
						cross = run.speed
						stop = max(30, cross * cross / (2 * max(20, (room or 140) - cross * 0.36)))
						f = run.boost
					end
				end
			end
			s, v = run.far, run.speed
			if s < before then s = before end
		else
			f = max(0, f - STEP / 0.12)
			if t - arrived > 0.3 then v = max(0, v - stop * STEP) end
			s += v * STEP
		end
		table.insert(out.far, s) table.insert(out.fast, v) table.insert(out.nitro, arrived and f or min(1, run.boost))
		table.insert(out.gear, run.gear) table.insert(out.rpm, arrived and 0.2 + 0.5 * v / max(cross, 1) or run.rpm)
		table.insert(out.off, not arrived and run.late and 1 or 0)
		if arrived and v <= 0 then break end
	end
	out.time, out.cross, out.react, out.missed = arrived or huge, cross or v, driver.react, run.missed
	out.best, out.long, out.pull = target, long, strength[2]
	return out
end

function Pace.rival(track, who, strength, seed)
	return Pace.plan(Pace[track.RULES], strength, track.LONG, who.drive, seed, nil, track.ROOM)
end
function Pace.slip(plan)
	local missed, nitro = Pace.lost(plan.missed, plan.time, plan.react, plan.best)
	return { react = plan.react, missed = missed, nitro = nitro, time = plan.time, speed = plan.cross }
end

-- where it is `t` seconds after the green light: distance run, speed, nitro (0 to 1), gear, how fast the engine turns (0 to 1), how hard
-- it pulls (studs/s2)
function Pace.where(plan, t)
	if t <= 0 then return 0, 0, 0, 1, 0.3, 0 end
	local x = t / STEP
	local i = floor(x)
	local n = #plan.far
	if i + 2 > n then return plan.far[n], 0, 0, 1, 0.14, 0 end
	local k = x - i
	local function mix(list) return list[i + 1] + (list[i + 2] - list[i + 1]) * k end
	-- (at the limit of its engine the needle trembles)
	local rpm = plan.off[i + 1] > 0 and 0.96 + 0.04 * (floor(t * 14) % 2) or mix(plan.rpm)
	if t < plan.react then rpm = 0.5 end
	return mix(plan.far), mix(plan.fast), mix(plan.nitro), plan.gear[i + 1], clamp(rpm, 0.14, 1), (plan.fast[i + 2] - plan.fast[i + 1]) / STEP
end
return Pace
