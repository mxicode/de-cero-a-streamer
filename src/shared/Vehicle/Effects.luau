--[[
  DE CERO A STREAMER - Effects: what a vehicle sounds like and what its tires leave behind (client)

    local fx = Effects.new(model, sheet, near)      near = true for your own car (full sound), false for the others
    fx:update(dt, state)                            every frame
    fx:sleep()                                      quiet, no smoke (parked)
    fx:crash(size) fx:land(size)                    one-time sounds, size 0..1
    fx:destroy()

  state = {
    pos, vel, speed (studs/s), rpm (0..1 of the redline), throttle (0..1), on (engine running), shifted (counter),
    brake (bool), reverse (bool), nitro (0..1), air (bool),
    wheels = { { point, normal, right, surface, slide (studs/s the tire slips), width, contact }, ... }
  }

  ENGINE: two recordings of the same engine, one idling and one under load, blended by engine speed. Their pitch
  follows the simulated engine exactly, so you hear every gear change; lifting off the gas makes it duller and quieter.
  TIRES: a squeal that follows how much the tires really slide on asphalt, a gravel slide and a rolling rumble on dirt.
  Sounds are Roblox's licensed library (Pro Sound Effects) and free engine loops made for games by SpartanXGeneral.
]]

local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local Effects = {}
Effects.__index = Effects

local function id(n) return "rbxassetid://" .. n end

---------------------------------------------------------------------
-- Engines: idle and rev loops. `rev` = engine speed (rpm) the rev loop was recorded at, `pitch` fits a loop to an
-- engine with fewer or more cylinders
---------------------------------------------------------------------
local LOOPS = {
	V8 = { idle = id(138474360849146), rev = id(84345318154654), at = 3840 },
	SIX = { idle = id(90128839222187), rev = id(93634035970897), at = 3900 },
	FOUR = { idle = id(100103543982989), rev = id(88371564154279), at = 3900 },
	V12 = { idle = id(74605626841360), rev = id(128538660646440), at = 3900 },
}
local ENGINES = {
	V12 = { loop = "V12", pitch = 0.92, volume = 0.52 },
	FLAT6 = { loop = "SIX", pitch = 0.95, volume = 0.5 },
	V8 = { loop = "V8", pitch = 1, volume = 0.54 },
	TURBO4 = { loop = "FOUR", pitch = 0.92, volume = 0.48 },
	TWIN = { loop = "FOUR", pitch = 0.62, volume = 0.45, quietStart = true },
	MOTO = { loop = "FOUR", pitch = 0.72, volume = 0.34, quietStart = true },
}
-- Measured: 87% of an engine recording is below 150 Hz, and a phone speaker can't play that. So on phones the bass
-- is traded for the higher notes (distortion makes them out of the bass); computers keep the rumble.
local TONE = {
	phone = { distortion = 0.5, low = -10, mid = 9, high = 4 },
	computer = { distortion = 0.28, low = -2, mid = 3, high = 1 },
}
Effects.Engines, Effects.Loops = ENGINES, LOOPS

-- recordings with the part to repeat, in seconds (`find` = look for the steadiest loud part on the player's device)
local TIRES = {
	squeal = { id = id(9120399077), from = 2.4, to = 5.0, find = true, volume = 0.65 },
	gravel = { id = id(9119186268), from = 7.0, to = 12.0, volume = 1.1 },
	roll = { id = id(9126156741), from = 14.0, to = 24.0, volume = 1.3 },
	wind = { id = id(9113286782), from = 1.0, to = 11.0, volume = 0.5 },
}
local CRASH = { id(9116546593), id(9116546968), id(9116546326) }
local GLASS, SHIFT, START = id(9114600644), id(9116499192), id(9112983172)
Effects.Tires, Effects.OneShots = TIRES, { CRASH[1], CRASH[2], CRASH[3], GLASS, SHIFT, START }

local LOOSE = { dirt = true, sand = true, grass = true }
local DUST = {
	dirt = Color3.fromRGB(150, 122, 92), sand = Color3.fromRGB(205, 180, 138), grass = Color3.fromRGB(112, 98, 66),
}

local function ease(a, b, rate, dt)
	return a + (b - a) * (1 - math.exp(-rate * dt))
end

---------------------------------------------------------------------
-- The steadiest loud part of a recording: `wave` = samples (-1..1) spread over `length` seconds.
-- Returns from, to (seconds) and how loud it is, or nil when the recording has no such part.
---------------------------------------------------------------------
function Effects.steadyPart(wave, length, least)
	local n = #wave
	if n < 200 or length <= 0 then return nil end
	local size = 0.1 -- seconds per slot
	local slots = math.floor(length / size)
	local per = n / slots
	local level, peak = {}, 0
	for k = 1, slots do
		local sum, c = 0, 0
		for i = math.floor((k - 1) * per) + 1, math.min(n, math.floor(k * per)) do
			sum += wave[i] * wave[i]
			c += 1
		end
		level[k] = c > 0 and math.sqrt(sum / c) or 0
		peak = math.max(peak, level[k])
	end
	if peak < 0.004 then return nil end
	-- longest stretch that stays above a share of the loudest part; lower the share until one is long enough
	for _, share in ipairs({ 0.6, 0.5, 0.4, 0.32, 0.25 }) do
		local best, bs, be = 0, nil, nil
		local start
		for k = 1, slots + 1 do
			if k <= slots and level[k] >= peak * share then
				start = start or k
			elseif start then
				if k - start > best then best, bs, be = k - start, start, k - 1 end
				start = nil
			end
		end
		if bs and best * size >= least then
			local sum = 0
			for k = bs, be do sum += level[k] end
			return (bs - 1) * size, be * size, sum / best
		end
	end
	return nil
end

local measured = {} -- [sound id] = { from, to, gain }: asked once per recording
local function measure(sheet)
	if measured[sheet.id] then return measured[sheet.id] end
	local out = { from = sheet.from, to = sheet.to, gain = 1 }
	measured[sheet.id] = out
	if not sheet.find then return out end
	task.spawn(function()
		pcall(function()
			local p = Instance.new("AudioPlayer")
			p.Asset = sheet.id
			p.Parent = Workspace
			local t0 = os.clock()
			while not p.IsReady and os.clock() - t0 < 20 do task.wait(0.25) end
			local wave = {}
			for _, samples in ipairs({ 4000, 1000 }) do
				if p.IsReady and #wave == 0 then
					pcall(function() wave = p:GetWaveformAsync(NumberRange.new(0, p.TimeLength), samples) end)
				end
			end
			local from, to, loud = Effects.steadyPart(wave, p.TimeLength, 1.2)
			p:Destroy()
			if from then
				out.from, out.to = from + 0.05, to - 0.05
				out.gain = math.clamp(0.16 / loud, 0.5, 2.5)
				out.version = 1
			end
		end)
	end)
	return out
end

---------------------------------------------------------------------
-- A sound without a beginning or end: two copies of the same part, each fading in and out in turn
---------------------------------------------------------------------
local Texture = {}
Texture.__index = Texture
function Texture.new(parent, sheet, range, double)
	local self = setmetatable({ sheet = sheet, part = measure(sheet), level = 0, voices = {} }, Texture)
	for i = 1, double and 2 or 1 do
		local s = Instance.new("Sound")
		s.Name = "Textura"
		s.SoundId = sheet.id
		s.Volume = 0
		s.Looped = true
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 14
		s.RollOffMaxDistance = range
		s.Parent = parent
		self.voices[i] = s
	end
	self:region()
	return self
end
function Texture:region()
	local p = self.part
	self.version = p.version
	for _, s in ipairs(self.voices) do
		s.PlaybackRegionsEnabled = true
		s.LoopRegion = NumberRange.new(p.from, p.to)
	end
end
function Texture:set(level, speed)
	local p = self.part
	if self.version ~= p.version then self:region() end
	self.level = level
	local length = p.to - p.from
	for i, s in ipairs(self.voices) do
		if level < 0.004 then
			if s.Playing then s:Stop() end
		else
			if not s.Playing then
				s.TimePosition = p.from + length * (i == 1 and math.random() * 0.4 or 0.5 + math.random() * 0.4)
				s:Play()
			end
			local x = math.clamp((s.TimePosition - p.from) / length, 0, 1)
			local window = #self.voices == 2 and math.sin(math.pi * x) ^ 2 or math.clamp(math.min(x, 1 - x) * 12, 0, 1)
			s.Volume = level * self.sheet.volume * p.gain * window
			s.PlaybackSpeed = speed
		end
	end
end
function Texture:destroy()
	for _, s in ipairs(self.voices) do s:Destroy() end
end

---------------------------------------------------------------------
local function loopSound(parent, soundId, range)
	local s = Instance.new("Sound")
	s.Name = "Motor"
	s.SoundId = soundId
	s.Looped = true
	s.Volume = 0
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 16
	s.RollOffMaxDistance = range
	s.Parent = parent
	return s
end

local function keys(list)
	local out = {}
	for i, k in ipairs(list) do out[i] = NumberSequenceKeypoint.new(k[1], k[2], k[3] or 0) end
	return NumberSequence.new(out)
end
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function cloud(parent)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SMOKE
	e.Rate = 0
	e.Enabled = true
	e.LightInfluence = 1
	e.Drag = 1.4
	e.SpreadAngle = Vector2.new(35, 35)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-40, 40)
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = parent
	return e
end

function Effects.new(model, sheet, near)
	local self = setmetatable({ model = model, near = near, sheet = sheet }, Effects)
	local chassis = model:FindFirstChild("Chassis")
	self.chassis = chassis
	local range = near and 220 or 190
	local e = ENGINES[sheet.engine.sound] or ENGINES.V8
	self.engine, self.loop = e, LOOPS[e.loop]
	self.redline, self.idleRpm = sheet.engine.redline, sheet.engine.idle
	self.idleSound = loopSound(chassis, self.loop.idle, range)
	self.revSound = loopSound(chassis, self.loop.rev, range)
	local tone = (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) and TONE.phone or TONE.computer
	self.tone = tone
	local function shape(sound)
		local d = Instance.new("DistortionSoundEffect")
		d.Level = tone.distortion
		d.Priority = 1
		d.Parent = sound
		local eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain, eq.MidGain, eq.HighGain = tone.low, tone.mid, tone.high
		eq.Priority = 0
		eq.Parent = sound
		return eq
	end
	shape(self.idleSound)
	self.eq = shape(self.revSound)

	self.squeal = Texture.new(chassis, TIRES.squeal, range, near)
	self.gravel = Texture.new(chassis, TIRES.gravel, range, near)
	if near then
		self.roll = Texture.new(chassis, TIRES.roll, 120, true)
		self.wind = Texture.new(chassis, TIRES.wind, 120, true)
	end
	self.load, self.heard, self.shifted = 0, 0, nil
	self.started = false

	-- tire smoke, dust and skid marks live in the world, not on the car
	self.wheels = {}
	self:lamps()
	return self
end

-- how many of its loops have arrived, and how many there are
function Effects:loaded()
	local n, all = 0, 0
	for _, s in ipairs(self.chassis:GetChildren()) do
		if s:IsA("Sound") and s.Looped then
			all += 1
			if s.IsLoaded then n += 1 end
		end
	end
	return n, all
end

function Effects:oneShot(soundId, volume, speed, range)
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = volume
	s.PlaybackSpeed = speed or 1
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 14
	s.RollOffMaxDistance = range or 200
	s.Parent = self.chassis
	s:Play()
	Debris:AddItem(s, 6)
	return s
end

function Effects:crash(size)
	self:oneShot(CRASH[math.random(#CRASH)], 0.25 + 0.75 * size, 0.92 + math.random() * 0.18)
	if size > 0.6 then self:oneShot(GLASS, 0.35 * size, 1) end
end
function Effects:land(size)
	self:oneShot(CRASH[math.random(#CRASH)], 0.12 + 0.25 * size, 0.55 + math.random() * 0.1, 120)
end

---------------------------------------------------------------------
-- Lamps: brake lights glow when braking, white lamps in reverse
---------------------------------------------------------------------
function Effects:lamps()
	self.brakes, self.whites = {}, {}
	for _, d in ipairs(self.model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.9 then
			local n = d.Name
			local list
			if string.match(n, "^BrakeLight") or n == "ThirdBrake" or n == "Calavera" then list = self.brakes
			elseif string.match(n, "^ReverseLight") then list = self.whites end
			if list then table.insert(list, { part = d, color = d.Color, material = d.Material }) end
		end
	end
	-- vehicles with a single tail lamp use it for both
	if #self.brakes == 0 then
		for _, n in ipairs({ "TailLight", "TailLED" }) do
			local d = self.model:FindFirstChild(n, true)
			if d and d:IsA("BasePart") then table.insert(self.brakes, { part = d, color = d.Color, material = d.Material }) end
		end
	end
	local back = Instance.new("Attachment")
	back.Name = "LuzFreno"
	back.Position = Vector3.new(0, 1.2, (self.model:GetAttribute("HalfLength") or 3) + 0.6)
	back.Parent = self.chassis
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 40, 30)
	glow.Range, glow.Brightness, glow.Enabled = 11, 1.6, false
	glow.Parent = back
	self.back, self.glow = back, glow
end
-- a lamp that is not braking still shines a little if the model has it on (tail lights); braking makes it bright
function Effects:setLamps(brake, reverse)
	if self.braking ~= brake then
		self.braking = brake
		for _, l in ipairs(self.brakes) do
			l.part.Material = brake and Enum.Material.Neon or l.material
			if brake then l.part.Color = Color3.fromRGB(255, 36, 28)
			else l.part.Color = l.material == Enum.Material.Neon and l.color:Lerp(Color3.new(0, 0, 0), 0.5) or l.color end
		end
		self.glow.Enabled = brake
	end
	if self.backing ~= reverse then
		self.backing = reverse
		for _, l in ipairs(self.whites) do
			l.part.Material = reverse and Enum.Material.Neon or l.material
			l.part.Color = reverse and Color3.fromRGB(255, 250, 235) or l.color
		end
	end
end
function Effects:lampsBack()
	for _, list in ipairs({ self.brakes, self.whites }) do
		for _, l in ipairs(list) do l.part.Material, l.part.Color = l.material, l.color end
	end
	self.braking, self.backing = nil, nil
end

---------------------------------------------------------------------
-- Tires on the ground
---------------------------------------------------------------------
function Effects:wheel(i, width)
	local w = self.wheels[i]
	if w then return w end
	w = { dust = 0, mark = false }
	local at = Instance.new("Attachment")
	at.Name = "LlantaHumo"
	at.Parent = Workspace.Terrain
	w.at = at
	w.smoke = cloud(at)
	w.smoke.Color = ColorSequence.new(Color3.fromRGB(225, 225, 228))
	w.smoke.Lifetime = NumberRange.new(0.9, 1.7)
	w.smoke.Speed = NumberRange.new(2, 5)
	w.smoke.Acceleration = Vector3.new(0, 3.5, 0)
	w.smoke.Size = keys({ { 0, 1.2 }, { 0.4, 4 }, { 1, 7.5 } })
	w.smoke.Transparency = keys({ { 0, 1 }, { 0.08, 0.55 }, { 0.5, 0.78 }, { 1, 1 } })
	w.earth = cloud(at)
	w.earth.Lifetime = NumberRange.new(0.7, 1.5)
	w.earth.Speed = NumberRange.new(3, 9)
	w.earth.Acceleration = Vector3.new(0, -5, 0)
	w.earth.Size = keys({ { 0, 0.9 }, { 0.4, 3.2 }, { 1, 6 } })
	w.earth.Transparency = keys({ { 0, 1 }, { 0.08, 0.5 }, { 0.5, 0.74 }, { 1, 1 } })
	-- skid mark: a flat ribbon between the two edges of the tire
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Name, b.Name = "Marca", "Marca"
	a.Parent, b.Parent = Workspace.Terrain, Workspace.Terrain
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a, b
	t.FaceCamera = false
	t.LightEmission, t.LightInfluence = 0, 1
	t.Color = ColorSequence.new(Color3.fromRGB(14, 14, 15))
	t.Transparency = keys({ { 0, 0.42 }, { 0.75, 0.55 }, { 1, 1 } })
	t.Lifetime = self.near and 14 or 8
	t.MinLength = 0.35
	t.Enabled = false
	t.Parent = a
	w.a, w.b, w.trail = a, b, t
	w.half = width * 0.42
	self.wheels[i] = w
	return w
end

function Effects:ground(dt, state)
	local squeal, gravel, loose = 0, 0, 0
	local speed = state.speed
	local n = math.max(1, #state.wheels)
	for i, g in ipairs(state.wheels) do
		local w = self:wheel(i, g.width)
		local slide = g.contact and g.slide or 0
		local soft = LOOSE[g.surface]
		local smoke, earth, mark = 0, 0, false
		if g.contact then
			w.at.WorldPosition = g.point + g.normal * 0.25
			local edge = g.right * w.half
			local lift = g.normal * 0.07
			w.a.WorldPosition, w.b.WorldPosition = g.point - edge + lift, g.point + edge + lift
			if soft then
				gravel += math.clamp((slide - 4) / 16, 0, 1) / n
				loose += 1 / n
				earth = math.clamp((speed - 14) / 60, 0, 1) * 16 + math.clamp((slide - 3) / 16, 0, 1) * 42
				mark = slide > 7
				if w.surface ~= g.surface then
					w.surface = g.surface
					local c = DUST[g.surface]
					w.earth.Color = ColorSequence.new(c)
					w.trail.Color = ColorSequence.new(c:Lerp(Color3.new(0, 0, 0), 0.55))
				end
			else
				squeal += math.clamp((slide - 4) / 14, 0, 1) / n
				smoke = math.clamp((slide - 9) / 22, 0, 1) * 46
				mark = slide > 6
				if w.surface ~= "hard" then
					w.surface = "hard"
					w.trail.Color = ColorSequence.new(Color3.fromRGB(14, 14, 15))
				end
			end
		end
		w.smoke.Rate, w.earth.Rate = math.floor(smoke), math.floor(earth)
		if w.mark ~= mark then
			w.mark = mark
			w.trail.Enabled = mark
		end
	end
	-- one tire sliding is already loud
	squeal = math.clamp(squeal * 2.2, 0, 1)
	gravel = math.clamp(gravel * 2, 0, 1)
	self.sq = ease(self.sq or 0, squeal, squeal > (self.sq or 0) and 16 or 9, dt)
	self.gr = ease(self.gr or 0, gravel, 9, dt)
	self.squeal:set(self.sq, 0.92 + 0.2 * math.clamp(speed / 90, 0, 1) + 0.05 * self.sq)
	self.gravel:set(self.gr, 0.95 + 0.15 * math.clamp(speed / 80, 0, 1))
	if self.roll then
		self.ro = ease(self.ro or 0, loose * math.clamp(speed / 55, 0, 1), 6, dt)
		self.roll:set(self.ro, 0.75 + 0.6 * math.clamp(speed / 80, 0, 1.2))
		self.wind:set(math.clamp((speed - 30) / 100, 0, 1) ^ 1.6, 0.9 + 0.5 * math.clamp(speed / 120, 0, 1.2))
	end
end

---------------------------------------------------------------------
-- Engine
---------------------------------------------------------------------
function Effects:motor(dt, state)
	local e, loop = self.engine, self.loop
	if not state.on then
		if self.started then
			self.started = false
			self.idleSound:Stop()
			self.revSound:Stop()
		end
		return
	end
	if not self.started then
		self.started = true
		self.idleSound:Play()
		self.revSound:Play()
		if self.near and not e.quietStart then self:oneShot(START, 0.5, 1.1, 100) end
		self.warm = 0
	end
	self.warm = math.min(1, (self.warm or 1) + dt / 0.7)
	-- a little life in the needle at idle
	local rpm = math.max(state.rpm * self.redline, self.idleRpm * 0.92)
	local frac = math.clamp((rpm - self.idleRpm) / (self.redline - self.idleRpm), 0, 1.05)
	local wobble = 1 + math.noise(os.clock() * 5.3, self.redline * 0.001) * 0.03 * (1 - frac)
	self.load = ease(self.load, state.throttle, state.throttle > self.load and 14 or 7, dt)
	local load = self.load
	-- idle recording fades out early, the rev recording takes over
	local mix = math.clamp((frac - 0.02) / 0.2, 0, 1)
	mix = mix * mix * (3 - 2 * mix)
	-- hitting the limiter: the ignition cuts in and out
	local limiter = (state.rpm > 0.985 and load > 0.6) and (math.floor(os.clock() * 26) % 2 == 0 and 0.72 or 1) or 1
	local volume = e.volume * self.warm * limiter * (self.near and 1 or 0.9)
	self.idleSound.Volume = volume * (1 - mix) * 0.85
	self.idleSound.PlaybackSpeed = math.clamp(rpm / self.idleRpm * e.pitch * wobble, 0.4, 2.6)
	self.revSound.Volume = volume * mix * (0.5 + 0.32 * load + 0.3 * frac) * (0.72 + 0.28 * load)
	self.revSound.PlaybackSpeed = math.clamp(rpm / loop.at * e.pitch * wobble, 0.12, 3.2)
	-- off the gas the engine sounds duller
	local open = math.clamp(0.25 + 0.75 * load + 0.2 * (state.nitro or 0), 0, 1)
	self.eq.HighGain = self.tone.high - 13 * (1 - open)
	self.eq.MidGain = math.min(10, self.tone.mid - 5 * (1 - open) + 1.5 * (state.nitro or 0))
	-- gear changes
	if self.shifted == nil then self.shifted = state.shifted end
	if state.shifted ~= self.shifted then
		self.shifted = state.shifted
		if self.near then self:oneShot(SHIFT, 0.22, 1.1 + math.random() * 0.1, 60) end
	end
end

function Effects:update(dt, state)
	if not self.chassis.Parent then return end
	self.asleep = false
	self:motor(dt, state)
	self:ground(dt, state)
	self:setLamps(state.brake == true, state.reverse == true)
end

function Effects:sleep()
	if self.asleep then return end
	self.asleep = true
	self:motor(0.016, { on = false })
	for _, t in ipairs({ self.squeal, self.gravel }) do t:set(0, 1) end
	if self.roll then self.roll:set(0, 1) self.wind:set(0, 1) end
	self.sq, self.gr, self.ro = 0, 0, 0
	for _, w in pairs(self.wheels) do
		w.smoke.Rate, w.earth.Rate = 0, 0
		w.trail.Enabled, w.mark = false, false
	end
	self:setLamps(false, false)
end

function Effects:destroy()
	self:sleep()
	self.idleSound:Destroy()
	self.revSound:Destroy()
	self.squeal:destroy()
	self.gravel:destroy()
	if self.roll then self.roll:destroy() self.wind:destroy() end
	self:lampsBack()
	self.back:Destroy()
	for _, w in pairs(self.wheels) do
		-- the marks and the smoke fade out on their own first
		for _, a in ipairs({ w.at, w.a, w.b }) do Debris:AddItem(a, 15) end
	end
	self.wheels = {}
end

return Effects
