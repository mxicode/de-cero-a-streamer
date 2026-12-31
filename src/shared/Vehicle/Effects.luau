--[[
  DE CERO A STREAMER - Effects: what a vehicle sounds like and what its tires leave behind (client)

    local fx = Effects.new(model, sheet, near)      near = true for your own car (full sound), false for the others
    fx:update(dt, state)                            every frame
    fx:sleep()                                      quiet, no smoke (parked)
    fx:crash(size) fx:land(size)                    one-time sounds, size 0..1
    fx:shoot(shot, volume, speed)                   plays one part of a recording once (see Engines)
    fx:destroy()
    Effects.fetch(kind)                             gets an engine's recordings onto this device ahead of time ("NITRO" = the nitro's,
                                                    "CABALLO" = the horse's)
  For a horse (`animal` in its sheet) Effects.new gives a Hooves instead: the same calls, other sounds.

  state = {
    pos, vel, speed (studs/s), rpm (0..1 of the redline), throttle (0..1), on (engine running), shifted (counter),
    brake (bool), reverse (bool), nitro (0..1), air (bool), rolling (bool: it was already on the way when you saw it),
    wheels = { { point, normal, right, surface, slide (studs/s the tire slips), width, contact }, ... }
  }

  ENGINE: every kind of engine has its own recordings, from idle to flat out, blended by engine speed (Engines). Their
  pitch follows the engine, so you hear every gear change; lifting off the gas makes it duller and quieter.
  NITRO: a flame at every end of the exhaust, and the sound of gas and fire on top of the engine.
  TIRES: a squeal that follows how much the tires really slide on asphalt, a gravel slide and a rolling rumble on dirt.
  Sounds are Roblox's licensed library (Pro Sound Effects); see Engines for the engines.
]]

local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Engines = require(script.Parent.Engines)
local Hooves = require(script.Parent.Hooves)

local Effects = {}
Effects.__index = Effects

local function id(n) return "rbxassetid://" .. n end

-- Measured: most of what an engine recording holds is below 300 Hz, and a phone speaker can't play that. So on phones
-- the bass is traded for the higher notes (distortion makes them out of the bass); computers keep the rumble.
local TONE = {
	phone = { distortion = 0.4, low = -8, mid = 9, high = 4 },
	computer = { distortion = 0.12, low = 0, mid = 2, high = 1 },
}
Effects.Tone = TONE

-- recordings with the part to repeat, in seconds (`find` = look for the steadiest loud part on the player's device)
local TIRES = {
	squeal = { id = id(9120399077), from = 2.4, to = 5.0, find = true, volume = 0.65 },
	gravel = { id = id(9119186268), from = 7.0, to = 12.0, volume = 1.1 },
	roll = { id = id(9126156741), from = 14.0, to = 24.0, volume = 1.3 },
	wind = { id = id(9113286782), from = 1.0, to = 11.0, volume = 0.5 },
}
local CRASH = { id(9116546593), id(9116546968), id(9116546326) }
local GLASS, SHIFT = id(9114600644), id(9116499192)
Effects.Tires, Effects.OneShots = TIRES, { CRASH[1], CRASH[2], CRASH[3], GLASS, SHIFT }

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
-- the part of a recording that repeats (`part` = { id, from, to })
local function loopSound(parent, part, range)
	local s = Instance.new("Sound")
	s.Name = "Motor"
	s.SoundId = part.id
	s.Looped = true
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(part.from, part.to + 0.5) -- it starts at `from`, and goes back there at `to`
	s.LoopRegion = NumberRange.new(part.from, part.to)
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
local FIRE = "rbxasset://textures/particles/fire_main.dds"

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

-- a recording takes a moment to arrive: the first vehicle somebody drives should not be silent until then
local fetched = {}
function Effects.fetch(kind)
	local k = Engines.Kinds[kind]
	if not (k or kind == "NITRO" or kind == "CABALLO") or fetched[kind] then return end
	local list, seen = {}, {}
	local function add(soundId)
		if seen[soundId] then return end
		seen[soundId] = true
		local s = Instance.new("Sound")
		s.SoundId = soundId
		table.insert(list, s)
	end
	if k then
		for _, part in ipairs(k.row) do add(part.id) end
		add(k.start.id)
		for _, p in ipairs(k.pop) do add(p.id) end
		add(SHIFT)
	elseif kind == "CABALLO" then
		for _, soundId in ipairs(Hooves.ids()) do add(soundId) end
	else
		for _, part in pairs(Engines.Nitro) do add(part.id) end
	end
	fetched[kind] = list
	task.spawn(function()
		pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
	end)
end

local SHARED = { Texture = Texture, TIRES = TIRES, LOOSE = LOOSE, DUST = DUST, cloud = cloud, keys = keys, tone = TONE }
function Effects.new(model, sheet, near)
	if sheet.animal then return Hooves.new(model, sheet, near, SHARED) end
	local self = setmetatable({ model = model, near = near, sheet = sheet }, Effects)
	local chassis = model:FindFirstChild("Chassis")
	self.chassis = chassis
	local range = near and 220 or 190
	self.phone = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	self.tone = self.phone and TONE.phone or TONE.computer
	self.voice = Engines.voice(sheet.engine.sound, sheet, not near)
	self.motors = {}
	for i, part in ipairs(self.voice.row) do
		local s = loopSound(chassis, part, range)
		self.motors[i] = { sound = s, eq = self:shape(s), part = part }
	end
	self:parts()

	self.squeal = Texture.new(chassis, TIRES.squeal, range, near)
	self.gravel = Texture.new(chassis, TIRES.gravel, range, near)
	if near then
		self.roll = Texture.new(chassis, TIRES.roll, 120, true)
		self.wind = Texture.new(chassis, TIRES.wind, 120, true)
	end
	-- tire smoke, dust and skid marks live in the world, not on the car
	self.wheels = {}
	self:lamps()
	return self
end

-- distortion and equalizer: see TONE
function Effects:shape(sound)
	local d = Instance.new("DistortionSoundEffect")
	d.Level = self.tone.distortion
	d.Priority = 1
	d.Parent = sound
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = self.tone.low, self.tone.mid, self.tone.high
	eq.Priority = 0
	eq.Parent = sound
	return eq
end

-- what the garage put on it: a turbo you can hear, and a straight pipe
function Effects:parts()
	local m = self.model
	local base, accel = m:GetAttribute("BaseAccel"), m:GetAttribute("Accel")
	local turbo = (base and accel and base > 0) and math.clamp((accel / base - 1) / 0.55, 0, 1) or 0
	self.voice:fit({ turbo = turbo, straight = m:GetAttribute("EscapeDirecto") == true })
	if self.near and self.voice.turbo > 0 and not self.whistle then
		self.whistle = loopSound(self.chassis, Engines.Whistle, 90)
	end
	if self.near and m:GetAttribute("NitroPower") ~= nil then
		self:jets()
		self:pipes()
	end
end

-- the gas and the flame of the nitro (loud and bright enough as they are: no TONE)
function Effects:jets()
	if self.jet then return end
	local range = self.near and 200 or 170
	self.jet = { gas = loopSound(self.chassis, Engines.Nitro.gas, range), flame = loopSound(self.chassis, Engines.Nitro.flame, range) }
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

-- one part of a recording, once; it fades out at the end
function Effects:shoot(shot, volume, speed)
	local s = Instance.new("Sound")
	s.Name = "Motor1"
	s.SoundId = shot.id
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(shot.from, shot.to)
	s.PlaybackSpeed = shot.speed * (speed or 1)
	s.Volume = shot.volume * volume
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 16
	s.RollOffMaxDistance = 170
	s.Parent = self.chassis
	self:shape(s)
	s:Play()
	local length = (shot.to - shot.from) / s.PlaybackSpeed
	local fade = math.min(0.35, length * 0.4)
	task.delay(length - fade, function()
		if s.Parent then TweenService:Create(s, TweenInfo.new(fade), { Volume = 0 }):Play() end
	end)
	Debris:AddItem(s, length + 1.5)
	return s
end

function Effects:crash(size)
	self:oneShot(CRASH[math.random(#CRASH)], 0.25 + 0.75 * size, 0.92 + math.random() * 0.18)
	if size > 0.6 then self:oneShot(GLASS, 0.35 * size, 1) end
end
function Effects:land(size)
	self:oneShot(CRASH[math.random(#CRASH)], 0.12 + 0.25 * size, 0.55 + math.random() * 0.1, 120)
end
-- a parachute that catches the air (Chute): a deep breath out
function Effects:chute()
	self:shoot(Engines.Blow, 3, 0.5)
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
	-- parts can change while it is running (the garage)
	self.sinceParts = (self.sinceParts or 0) + dt
	if self.sinceParts > 1 then
		self.sinceParts = 0
		self:parts()
	end
	local now = self.voice:update(dt, state, self.phone)
	if not state.on then
		if self.started then
			self.started = false
			for _, m in ipairs(self.motors) do m.sound:Stop() end
			if self.whistle then self.whistle:Stop() end
			for _, s in pairs(self.jet or {}) do s:Stop() end
		end
		return
	end
	self.started = true
	-- off the gas the engine sounds duller
	local shut = (1 - now.open) * self.voice.kind.dull
	for i, m in ipairs(self.motors) do
		local s, volume = m.sound, now.volume[i]
		-- a recording that has nothing to say right now rests (only on the other players' vehicles: yours must answer at once)
		if volume > 0 or self.near then
			if not s.Playing and s.IsLoaded then s:Play() end
			s.Volume = volume
			s.PlaybackSpeed = now.speed[i]
			m.eq.HighGain = self.tone.high - shut - 3 * (1 - now.open)
			m.eq.MidGain = math.min(10, self.tone.mid - shut * 0.55 + 1.5 * (state.nitro or 0))
		elseif s.Playing or s.Volume > 0 then
			s:Stop()
			s.Volume = 0
		end
	end
	if self.whistle then
		if now.whistle > 0.002 and not self.whistle.Playing and self.whistle.IsLoaded then self.whistle:Play() end
		self.whistle.Volume, self.whistle.PlaybackSpeed = now.whistle, now.whistleSpeed
	end
	if now.flame > 0 then self:jets() end
	for name, s in pairs(self.jet or {}) do
		local volume = now[name]
		if volume > 0.004 then
			if not s.Playing and s.IsLoaded then s:Play() end
			s.Volume, s.PlaybackSpeed = volume, now.gasSpeed * Engines.Nitro[name].speed
		elseif s.Playing then
			s:Stop()
			s.Volume = 0
		end
	end
	for _, shot in ipairs(now.shots) do
		if self.near or shot.pop then self:shoot(shot.shot, shot.volume * (self.near and 1 or 0.8), shot.speed) end
	end
	-- gear changes
	if now.changed and self.near then
		local small = self.voice.kind.gears ~= nil -- the click of a motorcycle's gear lever
		self:oneShot(SHIFT, small and 0.16 or 0.22, (small and 1.7 or 1.1) + math.random() * 0.1, 60)
	end
end

---------------------------------------------------------------------
-- Nitro: a jet of fire out of the exhaust, blue where the gas burns and orange at the end. The garage marks the ends of the
-- pipes on the model (attachments "Flama" in GarageExtras: their back side points where the gas goes, the attribute Ancho
-- says how wide the pipe is). What is drawn there exists on this device only. The jet itself is a pair of beams: phones on
-- low graphics leave out most particles, so those are only the loose bits of fire around it.
-- Everybody can see the level of a nitro (attribute NitroNivel): each one burns longer, and level 3 burns blue almost to the
-- tip, as very hot gas does. Whatever Chuy puts in his burns purple.
---------------------------------------------------------------------
local WHITE, PALE, BLUE = Color3.new(1, 1, 1), Color3.fromRGB(190, 220, 255), Color3.fromRGB(70, 135, 255)
local YELLOW, ORANGE, RED = Color3.fromRGB(255, 214, 130), Color3.fromRGB(255, 150, 56), Color3.fromRGB(255, 84, 24)
local VIOLET, PINK, ROSE = Color3.fromRGB(160, 64, 255), Color3.fromRGB(255, 96, 226), Color3.fromRGB(255, 206, 250)
-- by level: how long it is, the colors from the pipe to the tip, the ones of the loose fire and of the burst, and its glow
local LEVELS = {
	{ size = 1, body = { { 0, PALE }, { 0.25, BLUE }, { 0.45, BLUE }, { 0.65, ORANGE }, { 1, RED } }, loose = { BLUE, ORANGE, RED }, burst = { YELLOW, ORANGE, RED }, glow = Color3.fromRGB(150, 185, 255) },
	{ size = 1.2, body = { { 0, PALE }, { 0.3, BLUE }, { 0.58, BLUE }, { 0.78, ORANGE }, { 1, RED } }, loose = { BLUE, ORANGE, RED }, burst = { YELLOW, ORANGE, RED }, glow = Color3.fromRGB(140, 180, 255) },
	{ size = 1.4, body = { { 0, WHITE }, { 0.25, PALE }, { 0.5, BLUE }, { 0.86, BLUE }, { 1, ORANGE } }, loose = { PALE, BLUE, ORANGE }, burst = { PALE, BLUE, ORANGE }, glow = Color3.fromRGB(120, 170, 255) },
	{ size = 1.5, body = { { 0, ROSE }, { 0.3, PINK }, { 0.6, VIOLET }, { 1, VIOLET } }, core = { ROSE, PINK }, loose = { ROSE, PINK, VIOLET }, burst = { ROSE, PINK, VIOLET }, glow = Color3.fromRGB(214, 130, 255) },
}
local function colors(list)
	local out = {}
	for i, k in ipairs(list) do out[i] = ColorSequenceKeypoint.new(k[1], k[2]) end
	return ColorSequence.new(out)
end
local function flame(parent, name, rate, life, speed)
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = FIRE
	e.EmissionDirection = Enum.NormalId.Back
	e.LockedToPart = true -- it stays at the pipe, however fast the car goes
	e.LightInfluence, e.LightEmission = 0, 0.8
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-200, 200)
	e.Rate, e.Lifetime, e.Speed = rate, NumberRange.new(life[1], life[2]), NumberRange.new(speed[1], speed[2])
	e.Enabled = false
	e.Parent = parent
	return e
end
local function jet(from, to, name, bright)
	local b = Instance.new("Beam")
	b.Name = name
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = FIRE, Enum.TextureMode.Stretch, 1, 0 -- one long lick of fire
	b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = from, to, true, 10
	b.LightInfluence, b.LightEmission, b.Brightness = 0, 0.9, bright
	b.Enabled = false
	b.Parent = from
	return b
end
local function spot(at, name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = at.CFrame
	a.Parent = at.Parent
	return a
end
-- The shape of one flame, seen from the chassis: `mouth` = the end of its pipe, `wide` = the pipe, `pipes` = how many there
-- are (a single one gets a bigger flame), `size` = of its level, `road` = how high the road is there (below the chassis: < 0).
-- Returns how long it is, the way its tip points and how thick it is. The wind takes one that would run into the road and
-- sweeps it back just above it
function Effects.lick(mouth, wide, pipes, size, road)
	local alone = pipes == 1 and 1.25 or 1
	local thick = wide * alone
	local long = math.min(4.5, (2.2 + 3 * thick) * alone) * size
	local back = -mouth.LookVector
	local low = math.clamp((road + 0.7 - mouth.Position.Y) / long, -1, 0)
	if back.Y < low then back = Vector3.new(back.X, 0, back.Z).Unit * math.sqrt(1 - low * low) + Vector3.new(0, low, 0) end
	return long, back, thick
end

function Effects:pipes()
	local level = self.model:GetAttribute("NitroNivel") or 1
	local look = LEVELS[level] or LEVELS[1]
	if self.fire then
		local whole = #self.fire > 0 and self.fireLevel == level
		for _, f in ipairs(self.fire) do whole = whole and f.at:IsDescendantOf(self.model) end
		if whole then return end -- (the garage builds new ones when it changes something)
	end
	self:cold()
	local ends, extras = {}, self.model:FindFirstChild("GarageExtras")
	for _, d in ipairs(extras and extras:GetDescendants() or {}) do
		if d.Name == "Flama" and d:IsA("Attachment") then table.insert(ends, d) end
	end
	if #ends == 0 then return end
	local share = 1 / math.sqrt(#ends) -- more pipes, fewer particles each
	local road = -(self.model:GetAttribute("RideHeight") or 1.35) -- (the motorcycle has none)
	self.fire, self.lights, self.heat, self.fireLevel = {}, {}, 0, level
	self.tail = Vector3.new(0, math.huge, 0) -- where the flames end, seen from the chassis: lowest and furthest back (for the camera)
	local left, right = {}, {}
	for i, at in ipairs(ends) do
		local mouth = self.chassis.CFrame:ToObjectSpace(at.WorldCFrame)
		local long, back, w = Effects.lick(mouth, at:GetAttribute("Ancho") or 0.5, #ends, look.size, road)
		local f = { at = at, wide = w * (0.6 + 0.4 * look.size), long = long, seed = i * 7.3 }
		f.to = mouth:VectorToObjectSpace(back) -- the way it goes, seen from the pipe
		f.from, f.mid, f.tip = spot(at, "Dentro"), spot(at, "Medio"), spot(at, "Punta")
		f.body = jet(f.from, f.tip, "Chorro", 1.6)
		f.body.Color = colors(look.body)
		f.body.Transparency = keys({ { 0, 0.05 }, { 0.6, 0.15 }, { 1, 0.7 } })
		f.core = jet(f.from, f.mid, "Nucleo", 2.5)
		f.core.Color = look.core and colors({ { 0, WHITE }, { 0.6, look.core[1] }, { 1, look.core[2] } }) or colors({ { 0, WHITE }, { 0.6, PALE }, { 1, BLUE } })
		f.core.Transparency = keys({ { 0, 0 }, { 1, 0.35 } })
		f.core.ZOffset = 0.05
		-- one that the wind bends leaves the pipe the way the pipe points (a beam's curve follows the X axis of its ends)
		f.start, f.stop, f.bend = CFrame.identity, CFrame.identity, f.to.Z < 0.998
		if f.bend then
			f.start = CFrame.lookAlong(Vector3.zero, Vector3.zAxis) * CFrame.Angles(0, math.pi / 2, 0)
			f.stop = CFrame.lookAlong(Vector3.zero, f.to) * CFrame.Angles(0, math.pi / 2, 0)
			f.mouth = spot(at, "Boca")
			f.mouth.CFrame = at.CFrame * CFrame.lookAlong(Vector3.zero, -f.to)
		end
		f.loose = flame(f.mouth or at, "Lumbre", 75 * share, { 0.08, 0.16 }, { 18 * look.size, 28 * look.size })
		f.loose.SpreadAngle = Vector2.new(4, 4)
		f.loose.Brightness = 1.6
		f.loose.Color = colors({ { 0, look.loose[1] }, { 0.45, look.loose[2] }, { 1, look.loose[3] } })
		f.loose.Size = keys({ { 0, w * 0.8 }, { 0.5, w * 1.7, w * 0.4 }, { 1, w * 0.7 } })
		f.loose.Transparency = keys({ { 0, 0.5 }, { 0.5, 0.35 }, { 1, 1 } })
		f.burst = flame(f.mouth or at, "Flamazo", 20, { 0.12, 0.3 }, { 9, 24 })
		f.burst.SpreadAngle = Vector2.new(14, 14)
		f.burst.Brightness = 1.8
		f.burst.Color = colors({ { 0, look.burst[1] }, { 0.4, look.burst[2] }, { 1, look.burst[3] } })
		f.burst.Size = keys({ { 0, w * 1.6 }, { 0.4, w * 3.8, w * 0.8 }, { 1, w * 1.4 } })
		f.burst.Transparency = keys({ { 0, 0.15 }, { 0.5, 0.45 }, { 1, 1 } })
		self.fire[i] = f
		-- (where its light shines from: the middle of the flame)
		local p, tip = mouth.Position + back * 0.5 * long, mouth.Position + back * 0.9 * long
		table.insert(p.X < -1 and left or right, p)
		self.tail = Vector3.new(0, math.min(self.tail.Y, tip.Y), math.max(self.tail.Z, tip.Z))
	end
	-- one light for all of them, or one at each side, so the road and the back of the car glow too
	for _, side in ipairs({ left, right }) do
		if #side > 0 then
			local middle = Vector3.zero
			for _, p in ipairs(side) do middle += p / #side end
			local shine = Instance.new("Attachment")
			shine.Name = "LuzNitro"
			shine.Position = middle
			shine.Parent = self.chassis
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Enabled = look.glow, 12 * look.size, false
			light.Parent = shine
			table.insert(self.lights, { at = shine, light = light })
		end
	end
end

function Effects:flames(dt, state)
	local on = state.on == true and (state.nitro or 0) > 0.5
	if on ~= (self.burning == true) then
		self.burning, self.lit = on, 0
		if on then self:pipes() end
		for _, f in ipairs(self.fire or {}) do f.burst:Emit(on and 7 or 4) end
	end
	if not self.fire or not (on or self.heat > 0) then return end
	-- it shoots out longer than it stays, trembles, and dies down when the bottle closes
	self.lit += dt
	self.heat = on and math.min(1, self.heat + 14 * dt) or math.max(0, self.heat - 9 * dt)
	local heat, now = self.heat, os.clock()
	local size = heat * (1 + (on and 0.55 * math.max(0, 1 - self.lit / 0.45) or 0))
	for _, f in ipairs(self.fire) do
		local shiver = math.noise(now * 19, f.seed)
		local long = f.long * size * (1 + 0.3 * shiver)
		local wide = f.wide * (0.45 + 0.55 * heat) * (1 + 0.25 * math.noise(now * 23, f.seed + 40))
		local at = f.at.CFrame
		f.from.CFrame, f.tip.CFrame, f.mid.CFrame = at * (f.start + Vector3.new(0, 0, -0.3 * long)), at * (f.stop + f.to * long), at * (f.stop + f.to * 0.5 * long)
		if f.bend then
			f.body.CurveSize0, f.body.CurveSize1 = 0.43 * long, 0.43 * long
			f.core.CurveSize0, f.core.CurveSize1 = 0.27 * long, 0.27 * long
		end
		f.body.Width0, f.body.Width1 = wide * 2.6, wide * 1.7
		f.core.Width0, f.core.Width1 = wide * 1.6, wide * 1.1
		local show = heat > 0.02
		f.body.Enabled, f.core.Enabled, f.loose.Enabled = show, show, on
	end
	for _, l in ipairs(self.lights) do
		l.light.Enabled = heat > 0.02
		l.light.Brightness = heat * (2.4 + 1.6 * math.noise(now * 17, 3)) / math.sqrt(#self.lights)
	end
end

function Effects:cold()
	for _, f in ipairs(self.fire or {}) do
		for _, x in ipairs({ f.body, f.core, f.loose, f.burst, f.from, f.mid, f.tip, f.mouth }) do x:Destroy() end
	end
	for _, l in ipairs(self.lights or {}) do l.at:Destroy() end
	self.fire, self.lights, self.heat = nil, nil, 0
end

function Effects:update(dt, state)
	if not self.chassis.Parent then return end
	self.asleep = false
	self:motor(dt, state)
	self:flames(dt, state)
	self:ground(dt, state)
	self:setLamps(state.brake == true, state.reverse == true)
end

function Effects:sleep()
	if self.asleep then return end
	self.asleep = true
	self:motor(0.016, { on = false })
	self:flames(1, { on = false })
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
	for _, m in ipairs(self.motors) do m.sound:Destroy() end
	if self.whistle then self.whistle:Destroy() end
	for _, s in pairs(self.jet or {}) do s:Destroy() end
	self:cold()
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
