--[[
  DE CERO A STREAMER - Engines: what each kind of engine sounds like (plain numbers, no Roblox parts: runs in the tests)

    local voice = Engines.voice(kind, sheet, far)      kind = "MOTO", "V8" ... (Specs: engine.sound); far = fewer recordings
    local now = voice:update(dt, { rpm, throttle, on, shifted, nitro, air }, phone)
        now.volume[i], now.speed[i]    for every recording in voice.row
        now.open                       0..1 how open the throttle sounds (shut = duller)
        now.whistle, now.whistleSpeed  the turbo spinning (0 = silent)
        now.gas, now.flame, now.gasSpeed   nitro: the gas under pressure and the flame it makes (0 = silent)
        now.shots                      sounds to play once, now: { shot, volume, speed }
    voice:fit({ turbo = 0..1, straight = bool })       parts from the garage: you can hear a turbo and a straight pipe

    local box = Engines.box(kind, sheet)               pretend gears (motorcycle), or nil
    box:update(dt, { rim, road, throttle, air, reverse, top })   then box.rpm (0..1), box.gear, box.shifted
        rim = speed of the driven wheel, road = of the motorcycle (studs/s); top = its top speed

  Each engine is a row of recordings of an engine of that kind, from slow to fast. `rpm` is where the rev counter stands
  when a recording sounds just the way it was recorded. In between, two neighbors blend; their pitch follows the engine.
  How each part was chosen and measured: map-edits/driving-tests/README.md, "Sounds".

  Recordings: Roblox's licensed library (Pro Sound Effects), and for the V12, the flat six and the turbo four also free
  engine loops made for games by SpartanXGeneral.

  NITRO sounds the same on every vehicle: a rocket engine that runs on nitrous oxide lights up, gas leaves a pressure
  bottle and a torch roars while it burns, and the line blows off when it closes.
]]

local Engines = {}

local function id(n) return "rbxassetid://" .. n end
-- the part to repeat (seconds) and the rev counter. The last three even the recordings out: volume on a phone, how much
-- louder a phone plays it per doubling of its speed, and volume on speakers with bass (see `calibrate` in the README)
local function rec(n, from, to, rpm, phone, rise, full)
	return { id = id(n), from = from, to = to, rpm = rpm, phone = phone, rise = rise, full = full }
end
local function shot(n, from, to, volume, speed) return { id = id(n), from = from, to = to, volume = volume, speed = speed or 1 } end

-- pops of an exhaust when you lift off
local POPS = {
	V12 = { shot(111137517557742, 6.31, 6.84, 1.1), shot(111137517557742, 6.84, 7.42, 1.2) },
	V8 = { shot(101995601981089, 6.31, 6.84, 1.2), shot(101995601981089, 6.84, 7.42, 1.3) },
	SMALL = { shot(81468793872029, 6.31, 6.86, 0.5), shot(81468793872029, 6.86, 7.42, 1) },
}
local WHISTLE = { id = id(9120293777), from = 10.5, to = 14.5, volume = 1 }
local BLOW = shot(9119623101, 0.04, 0.95, 0.3, 1) -- the turbo letting its air out
local NITRO = {
	gas = { id = id(9113073596), from = 1.78, to = 3.0343, volume = 0.4, speed = 0.8 },
	flame = { id = id(9114443841), from = 2.08, to = 4.2555, volume = 1, speed = 1.1 },
	open = shot(9118591417, 0.54, 1.3, 0.3),
	close = shot(9114437231, 0, 0.45, 0.17, 1.2),
}

-- volume = the whole engine; idle = how loud it is standing still (part of volume); pops = how often it pops when you lift
-- off at high revs; far = the recordings other players' vehicles do with; catch = seconds the starter turns before the engine runs; dull = how much the sound closes off the gas
local KINDS = {
	-- one big cylinder: a real Honda XL 250 enduro, every beat on its own. Five gears you can hear (its belt has none)
	MOTO = {
		row = { rec(9114819130, 10.6243, 11.9023, 2254, 2.64, 0.95, 2.73), rec(9114819130, 15.488, 15.8439, 8622, 0.35, 0.10, 0.67) },
		start = shot(9114819130, 0.27, 1.25, 1.5), catch = 0.75, volume = 0.92, idle = 0.42, hunt = 0.06,
		pops = 0.45, pop = POPS.SMALL, popSpeed = 0.8, dull = 8,
		gears = { 0.29, 0.47, 0.66, 0.86, 1.08 },
	},
	-- the four-wheeler: the same kind of engine, but a bigger and lazier one
	SINGLE = {
		row = { rec(9114819130, 10.6243, 11.9023, 2630, 2.52, 0.85, 2.75), rec(9114819130, 15.488, 15.8439, 10060, 0.34, 0.14, 0.67) },
		start = shot(9114819251, 0.18, 1.0, 1.4, 0.85), catch = 0.7, volume = 0.9, idle = 0.4, hunt = 0.05,
		pops = 0.15, pop = POPS.SMALL, popSpeed = 0.7, dull = 9,
	},
	-- two cylinders, four strokes: the Razers
	TWIN = {
		row = { rec(9112787824, 31.1943, 34.853, 1262, 2.60, 0.23, 4.59), rec(9112787824, 20.82, 23.1441, 3204, 0.51, 0.36, 1.01) },
		start = shot(125314997970165, 6.37, 6.88, 0.8, 0.9), catch = 0.45, volume = 0.92, idle = 0.38, hunt = 0.03,
		pops = 0.2, pop = POPS.SMALL, popSpeed = 0.75, dull = 8,
	},
	-- the Canam: revs higher, with a turbo
	TWINTURBO = {
		row = { rec(9112787824, 31.1943, 34.853, 1120, 2.61, 0.26, 4.53), rec(9112787824, 4.7114, 6.2466, 3050, 0.39, 0.37, 0.75) },
		start = shot(125314997970165, 6.37, 6.88, 0.8, 1), catch = 0.45, volume = 0.92, idle = 0.38, hunt = 0.03,
		pops = 0.2, pop = POPS.SMALL, popSpeed = 0.85, dull = 8, turbo = 0.75,
	},
	-- the pickups: a real 1969 Chevrolet idling, and a real hot rod pulling
	V8 = {
		row = { rec(9112735119, 3.1714, 8.3268, 980, 2.72, 0.44, 1.76), rec(9114833668, 53.4114, 55.5712, 3590, 1.09, 0.38, 1.95) },
		start = shot(9125350177, 0.57, 2.9, 0.4), catch = 0.35, volume = 1.1, idle = 0.38, hunt = 0.04,
		pops = 0.25, pop = POPS.V8, popSpeed = 1.1, dull = 9,
	},
	-- the sand rail: the same, with open pipes
	V8OPEN = {
		row = { rec(9112735119, 3.1714, 8.3268, 850, 2.78, 0.56, 1.76), rec(9114833668, 24.77, 26.0574, 3600, 1.26, 0.50, 2.05) },
		start = shot(135959731667475, 6.22, 7.85, 0.55), catch = 0.6, volume = 1.12, idle = 0.4, hunt = 0.06,
		pops = 0.7, pop = POPS.V8, popSpeed = 1.25, dull = 5,
	},
	-- the slingshot
	TURBO4 = {
		row = {
			rec(125314997970165, 0.2428, 2.9095, 900, 0.54, 0.50, 0.79), rec(125314997970165, 3.3714, 5.9896, 2200, 0.46, 0.36, 0.77),
			rec(81468793872029, 0.05, 2.66, 4000, 0.41, 0.34, 0.69), rec(81468793872029, 3.3206, 5.9206, 6600, 0.30, 0.41, 0.61),
		},
		start = shot(125314997970165, 6.37, 7.95, 0.5), catch = 0.6, volume = 0.96, idle = 0.34, hunt = 0.02,
		pops = 0.4, pop = POPS.SMALL, popSpeed = 1, dull = 9, turbo = 0.8, far = { 1, 3 },
	},
	-- the Pony: a flat six that loves to rev; low down, a real six from 1965
	FLAT6 = {
		row = {
			rec(90128839222187, 0, 3, 860, 1.48, 0.77, 0.44), rec(9112952425, 5.6771, 8.0023, 2030, 0.71, 0.46, 0.82),
			rec(118831079014167, 0.44, 3.0309, 4400, 0.37, 0.54, 0.68), rec(118831079014167, 3.4097, 6.0097, 7200, 0.29, 0.40, 0.62),
		},
		start = shot(9112952425, 0.14, 2.5, 0.28), catch = 1.3, volume = 1.05, idle = 0.34, hunt = 0.02,
		pops = 0.5, pop = POPS.V12, popSpeed = 1.15, dull = 9, far = { 2, 3 },
	},
	-- the Toro: starts and idles like the real Ferrari it was recorded from, and screams on twelve cylinders
	V12 = {
		row = {
			rec(9125556863, 18.7429, 22.8644, 1217, 2.78, 1.40, 0.48), rec(111137517557742, 0.0871, 2.6914, 4700, 0.27, 0.42, 0.65),
			rec(111137517557742, 3.2314, 5.8367, 7600, 0.22, 0.22, 0.58),
		},
		start = shot(9125556839, 2.86, 5.0, 1.5), catch = 0.95, volume = 1.15, idle = 0.36, hunt = 0.02,
		pops = 0.75, pop = POPS.V12, popSpeed = 1.2, dull = 9, far = { 1, 2 },
	},
	-- only rivals of the drag strip (Arrancones.CARS) have the next two.
	-- Doña Chelo's: a small boxer engine in the back. Idles like the real Beetle it was recorded from, and blats when it has to hurry
	AIRE = {
		row = { rec(9125349932, 14.45, 15.7939, 804, 2.94, 0.15, 4.52), rec(9114819130, 15.488, 15.8439, 2155, 0.32, 0.20, 0.66) },
		start = shot(125314997970165, 6.37, 6.88, 0.8, 0.9), catch = 0.45, volume = 0.9, idle = 0.42, hunt = 0.05,
		pops = 0.85, pop = POPS.SMALL, popSpeed = 0.75, dull = 7,
	},
	-- Don Toño's taxi: an old engine where everything rattles (a real one from 1934, at idle)
	VIEJO = {
		row = { rec(9112919271, 19.56, 21.142, 474, 0.86, 0.09, 2.08), rec(125314997970165, 3.3714, 5.9896, 2200, 0.47, 0.39, 0.77), rec(81468793872029, 0.05, 2.66, 4000, 0.41, 0.34, 0.69) },
		start = shot(125314997970165, 6.37, 6.88, 0.8, 0.8), catch = 0.6, volume = 0.92, idle = 0.46, hunt = 0.09,
		pops = 0.6, pop = POPS.SMALL, popSpeed = 0.62, dull = 10,
	},
}
Engines.Kinds, Engines.Whistle, Engines.Blow, Engines.Nitro = KINDS, WHISTLE, BLOW, NITRO

local clamp, log, exp, sin, cos, abs = math.clamp, math.log, math.exp, math.sin, math.cos, math.abs
local function ease(a, b, rate, dt) return a + (b - a) * (1 - exp(-rate * dt)) end

---------------------------------------------------------------------
-- How much of each recording sounds at this engine speed: one, or two neighbors blending
---------------------------------------------------------------------
local BLEND = 0.24 -- half the width of a blend, on a scale where 0.69 is a doubling of the revs
function Engines.shares(row, rpm, out)
	out = out or {}
	local at = log(math.max(rpm, 1))
	for i in ipairs(row) do out[i] = 0 end
	local left = 1
	for i = 1, #row - 1 do
		local a, b = log(row[i].rpm), log(row[i + 1].rpm)
		-- the blend sits where both are played about equally far from their own speed
		local x = clamp((at - (a + b) / 2) / BLEND * 0.5 + 0.5, 0, 1)
		if x < 1 then
			out[i] = left * cos(x * math.pi / 2)
			out[i + 1] = left * sin(x * math.pi / 2)
			return out
		end
	end
	out[#row] = left
	return out
end

---------------------------------------------------------------------
-- The voice of one engine
---------------------------------------------------------------------
local Voice = {}
Voice.__index = Voice

function Engines.voice(kind, sheet, far)
	local k = KINDS[kind] or KINDS.V8
	local row = k.row
	if far and k.far then
		row = {}
		for i, n in ipairs(k.far) do row[i] = k.row[n] end
	end
	local now = { volume = {}, speed = {}, open = 0, whistle = 0, whistleSpeed = 0.4, gas = 0, flame = 0, gasSpeed = 1, shots = {} }
	for i in ipairs(row) do now.volume[i], now.speed[i] = 0, 1 end
	return setmetatable({
		kind = k, row = row, now = now, idle = sheet.engine.idle, redline = sheet.engine.redline, share = {},
		load = 0, cut = 0, warm = 0, spool = 0, clock = 0, sincePop = 9, high = 0, turbo = k.turbo or 0, jet = 0, burning = 0,
	}, Voice)
end

-- parts from the garage
function Voice:fit(parts)
	self.turbo = math.max(self.kind.turbo or 0, parts.turbo or 0)
	self.straight = parts.straight == true
end

local function noise(t) return sin(t * 7.1) * 0.5 + sin(t * 11.7 + 1.3) * 0.3 + sin(t * 23.9 + 0.7) * 0.2 end

function Voice:update(dt, s, phone)
	local k, now, shots = self.kind, self.now, self.now.shots
	table.clear(shots)
	self.clock += dt
	if not s.on then
		self.running, self.warm, self.load, self.spool, self.last = false, 0, 0, 0, nil
		for i in ipairs(self.row) do now.volume[i] = 0 end
		now.whistle, now.changed = 0, false
		self.jet, self.burning, now.gas, now.flame = 0, 0, 0, 0
		return now
	end
	if not self.running then
		self.running, self.warm, self.since = true, 0, 0
		if not s.rolling then
			self.wait = k.catch
			table.insert(shots, { shot = k.start, volume = 1, speed = 1, start = true })
		else self.wait = 0 end
	end
	-- the starter turns, then the engine runs
	self.since += dt
	if self.since > self.wait then self.warm = math.min(1, self.warm + dt / 0.45) end

	-- a gear change: the gas is off for a moment
	if self.last == nil then self.last = s.shifted end
	if s.shifted ~= self.last then
		self.last = s.shifted
		self.cut = 0.12
		now.changed = true
	else now.changed = false end
	self.cut = math.max(0, self.cut - dt)
	local throttle = self.cut > 0 and 0.12 or s.throttle
	local was = self.load
	self.load = ease(self.load, throttle, throttle > self.load and 16 or 9, dt)
	local load = self.load

	local rpm = math.max(s.rpm * self.redline, self.idle * 0.92)
	local frac = clamp((rpm - self.idle) / (self.redline - self.idle), 0, 1.05)
	-- at idle an engine never turns perfectly even; a big single least of all
	rpm *= 1 + noise(self.clock) * k.hunt * (1 - clamp(frac * 5, 0, 1)) + noise(self.clock * 0.31) * 0.009
	-- against the limiter the ignition cuts in and out
	local limiter = (s.rpm > 0.985 and load > 0.6 and math.floor(self.clock * 24) % 2 == 0) and 0.55 or 1

	-- quiet at idle, loud under load, and an engine braking downhill is still there
	local loud = k.idle + (1 - k.idle) * clamp(frac * 1.6, 0, 1) * (0.36 + 0.64 * load) + 0.22 * load * (1 - frac)
	local volume = k.volume * math.min(loud, 1.05) * self.warm * limiter * (1 + 0.12 * (s.nitro or 0)) * (self.straight and 1.18 or 1)
	local share = Engines.shares(self.row, rpm, self.share)
	for i, r in ipairs(self.row) do
		local speed = rpm / r.rpm
		now.speed[i] = clamp(speed, 0.2, 4)
		local even = phone and r.phone * speed ^ -r.rise or r.full
		now.volume[i] = share[i] > 0.003 and volume * share[i] * even or 0
	end
	now.open = clamp(0.2 + 0.8 * load + 0.2 * (s.nitro or 0) + (self.straight and 0.3 or 0), 0, 1)

	-- turbo: takes a moment to spin up, whistles, and lets its air out when you lift off
	if self.turbo > 0 then
		local want = load * clamp(frac * 1.5, 0, 1)
		self.spool = ease(self.spool, want, want > self.spool and 2.2 or 1.6, dt)
		now.whistle = self.turbo * self.spool ^ 2 * 0.085 * self.warm
		now.whistleSpeed = 0.36 + 0.42 * self.spool
		if was > 0.5 and load <= 0.5 and self.spool > 0.35 then
			table.insert(shots, { shot = BLOW, volume = self.turbo * (0.4 + 0.6 * self.spool), speed = 0.95 + 0.25 * self.spool })
			self.spool *= 0.45
		end
	else now.whistle = 0 end

	-- nitro: lights up, hisses and roars a little higher the longer it burns, and blows off when it closes
	local nitro = (s.nitro or 0) > 0.5
	if nitro and self.burning == 0 then table.insert(shots, { shot = NITRO.open, volume = 1, speed = 1, pop = true })
	elseif not nitro and self.burning > 0.25 then table.insert(shots, { shot = NITRO.close, volume = 1, speed = 1, pop = true }) end
	self.burning = nitro and self.burning + dt or 0
	self.jet = ease(self.jet, nitro and 1 or 0, nitro and 14 or 9, dt)
	if self.jet < 0.01 and not nitro then self.jet = 0 end
	now.gas, now.flame = NITRO.gas.volume * self.jet, NITRO.flame.volume * self.jet
	now.gasSpeed = 0.94 + 0.16 * clamp(self.burning / 2.5, 0, 1)

	-- lifting off at high revs: unburnt gas pops in the pipe
	self.sincePop += dt
	self.high = math.max(self.high - dt * 1.6, load > 0.6 and frac or 0)
	local pops = self.straight and math.max(k.pops, 0.9) or k.pops
	if was > 0.35 and load <= 0.35 and self.cut <= 0 and self.high > 0.55 and self.sincePop > 0.9 then
		self.sincePop = 0
		if math.random() < pops then
			local p = k.pop[math.random(#k.pop)]
			table.insert(shots, { shot = p, volume = (self.straight and 1.3 or 0.7) * (0.5 + 0.5 * self.high), speed = k.popSpeed * (0.92 + math.random() * 0.16), pop = true })
		end
	end
	return now
end

---------------------------------------------------------------------
-- Pretend gears. The motorcycle's belt always finds the right ratio by itself: good to ride, dull to hear. This gives the
-- engine you hear, and the rev counter, five gears that go with the speed. How it drives does not change.
---------------------------------------------------------------------
local Box = {}
Box.__index = Box
function Engines.box(kind, sheet)
	local k = KINDS[kind]
	if not (k and k.gears) then return nil end
	return setmetatable({ list = k.gears, gear = 1, shifted = 0, since = 1, idle = sheet.engine.idle / sheet.engine.redline, rpm = sheet.engine.idle / sheet.engine.redline, top = sheet.maxSpeed }, Box)
end

function Box:update(dt, s)
	local f, n = self.list, #self.list
	local rim, gas = abs(s.rim), clamp(s.throttle, 0, 1)
	self.since += dt
	self.top = s.top or self.top -- a better motor from the garage makes every gear longer
	self.mood = ease(self.mood or gas, gas, 3.5, dt) -- a rider changes gear for what they are doing, not for every twitch
	local mood = self.mood
	local going = math.max(rim, abs(s.road)) -- a wheel locked by the brake is no reason to change gear
	local function at(g) return going / (self.top * f[g]) end
	if s.reverse then self.gear = 1
	elseif s.air then
		-- the wheel turns free: stay in this gear
	elseif self.since > 0.24 then
		local g = self.gear
		local calm = self.since > 0.8 -- not straight back into the gear it came from, unless it has to
		if g < n and at(g) > 0.68 + 0.28 * math.max(mood, gas * 0.8) and (calm or self.way ~= -1 or at(g) > 1) then
			-- a wheel that spins up all at once skips gears
			repeat g += 1 until g == n or at(g) < 0.95
		elseif g > 1 and at(g - 1) < 0.56 + 0.2 * mood and (calm or self.way ~= 1 or at(g - 1) < 0.5) then
			repeat g -= 1 until g == 1 or at(g - 1) > 0.56 + 0.2 * mood
		end
		if g ~= self.gear then self.way, self.gear, self.since, self.shifted = g > self.gear and 1 or -1, g, 0, self.shifted + 1 end
	end
	local want = s.reverse and math.min(0.6, rim / (self.top * 0.5)) or rim / (self.top * f[self.gear])
	if self.gear == 1 then want = math.max(want, self.idle + 0.42 * gas) end -- the clutch slips until the wheel catches up
	if s.air then want = math.max(want, self.idle + (1 - self.idle) * gas) end
	want = clamp(want, self.idle, 1.02)
	self.rpm = ease(self.rpm, want, self.since < 0.2 and 24 or want > self.rpm and 14 or 10, dt)
	return self.rpm
end

return Engines
