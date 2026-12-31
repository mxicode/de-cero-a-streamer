--[[
  DE CERO A STREAMER - Hooves: what a horse sounds like and what its hooves leave on the ground (client)

  Effects.new gives one of these for an animal. It does for a horse what Effects does for a car, with the same names
  (update, sleep, crash, land, chute, loaded, destroy).

    fx:update(dt, state)      state = as in Effects, and also { hooves = horse.landed, steps = horse.steps, breath = horse.breath,
                              rear = up on its hind legs, jumps = how many times it has jumped }

    local voice = Hooves.voice()                     the plain numbers behind it, no Roblox parts (runs in the tests)
    local list = voice:update(dt, state, phone)      the sounds to play now: { set, id, from, to (seconds), volume, speed }, ...

  Every step is one knock of a real hoof: on packed dirt, or on a hard street (a bright clop; speakers with bass also get a
  soft thud under it). The hind hooves sound lower than the front ones and no knock comes twice in a row. Horse says how
  long ago each hoof came down, and every knock sounds the same moment later (LATE): so the beat of a gallop stays even
  on a slow phone. It breathes out once per stride when it gallops, neighs when it stands up, grunts when it jumps, and
  blows now and then when it stands around.

  Recordings: Roblox's licensed library (Pro Sound Effects). How they were chosen and measured:
  map-edits/driving-tests/README.md, "Sounds".
]]

local Hooves = {}
Hooves.__index = Hooves

local clamp, max, min, random, exp = math.clamp, math.max, math.min, math.random, math.exp
local function id(n) return "rbxassetid://" .. n end

local LATE = 1 / 30      -- seconds from the hoof on the ground to its sound

-- one hoof on the ground: when it hits (seconds into the recording), how long until something else is heard there, and the
-- volume that makes all of them equally loud, on a phone and on speakers with bass (sounds/hooves.py in the tests)
local function hit(at, long, phone, full) return { at = at, long = long, phone = phone, full = full } end
local KNOCKS = {
	dirt = { id = id(9114128071), speed = 1, hits = {
		hit(0.378, 0.178, 0.55, 0.66), hit(0.566, 0.200, 0.40, 0.76), hit(0.780, 0.154, 0.55, 0.79), hit(0.946, 0.188, 0.30, 0.54), hit(1.146, 0.200, 0.56, 0.74),
		hit(1.512, 0.172, 1.00, 1.38), hit(2.242, 0.188, 1.05, 1.20), hit(2.662, 0.190, 0.74, 0.92), hit(2.862, 0.192, 0.64, 1.06),
	} },
	road = { id = id(9120987370), speed = 0.75, hits = {
		hit(0.972, 0.200, 0.49, 1.38), hit(1.972, 0.200, 0.45, 1.24), hit(3.598, 0.200, 0.44, 1.27), hit(4.016, 0.200, 0.46, 1.26),
		hit(10.242, 0.200, 0.41, 1.12), hit(10.822, 0.200, 0.39, 1.08), hit(11.276, 0.200, 0.50, 1.41), hit(12.660, 0.200, 0.43, 1.20),
	} },
}
-- which of them, how loud and how high on every kind of ground
local ON = {
	dirt = { "dirt", 1, 1 }, grass = { "dirt", 0.72, 0.9 }, sand = { "dirt", 0.55, 0.8 },
	asphalt = { "road", 1, 1 }, concrete = { "road", 1, 1.06 }, tile = { "road", 1, 1.16 }, metal = { "road", 1.1, 1.2 },
	wood = { "road", 1.1, 0.78 }, ice = { "road", 0.8, 1.1 },
}
local THUD = { volume = 0.4, speed = 0.8 }      -- the weight under a clop

local function says(n, from, to, speed, phone, full) return { id = id(n), from = from, to = to, speed = speed, phone = phone, full = full } end
local SAYS = {
	neigh = says(9119236203, 0, 1.42, 0.57, 3.2, 2.6),
	call = says(9119236203, 0.61, 1.42, 0.58, 2.6, 2.1),       -- only the end of it
	nicker = says(9113636346, 0.2, 1.22, 1.7, 2.7, 1.3),
	grunt = says(9113636346, 1.48, 1.97, 1.7, 2, 1.3),
	blow = says(9119568397, 0.18, 0.7, 1, 5, 3.6),
	snort = says(9119568397, 1.26, 1.68, 1.06, 5, 3.6),
	out1 = says(9119568397, 0.2, 0.5, 1.35, 3, 2.2),           -- the breaths of a gallop
	out2 = says(9119568397, 1.28, 1.6, 1.38, 3, 2.2),
}
Hooves.Knocks, Hooves.On, Hooves.Says, Hooves.Late = KNOCKS, ON, SAYS, LATE

local NONE = {}
local function ease(a, b, rate, dt) return a + (b - a) * (1 - exp(-rate * dt)) end

---------------------------------------------------------------------
-- What to play
---------------------------------------------------------------------
local Voice = {}
Voice.__index = Voice

function Hooves.voice()
	return setmetatable({ list = {}, bag = {}, under = { "dirt", "dirt" }, neighed = 99, wait = 6, tired = 0 }, Voice)
end

-- a recorded knock, any but the last few
function Voice:pick(set)
	local hits, bag = KNOCKS[set].hits, self.bag[set]
	if not bag then
		bag = { at = 0 }
		for i in ipairs(hits) do bag[i] = i end
		self.bag[set] = bag
	end
	-- the first half of the bag has not been heard for the longest time: take one of those, and put it last
	local i = random(math.floor(#bag / 2))
	local n = table.remove(bag, i)
	table.insert(bag, n)
	return hits[n]
end

function Voice:knock(h, surface, phone)
	local how = ON[surface] or ON.asphalt
	local set, k = KNOCKS[how[1]], self:pick(how[1])
	local speed = set.speed * how[3] * (h.front and 1.05 or 0.95) * (h.side == "D" and 1.012 or 0.988) * (0.975 + 0.05 * random())
	local loud = how[2] * h.force ^ 0.9 * (h.front and 0.92 or 1) * (0.9 + 0.2 * random())
	local early = max(0, LATE - h.ago)
	table.insert(self.list, { set = how[1], id = set.id, from = k.at - early * speed, to = k.at + k.long, volume = loud * (phone and k.phone or k.full), speed = speed })
	if how[1] == "road" and not phone then
		local t = self:pick("dirt")
		speed = THUD.speed * (h.front and 1.05 or 0.95)
		table.insert(self.list, { set = "dirt", id = KNOCKS.dirt.id, from = t.at - early * speed, to = t.at + t.long, volume = loud * THUD.volume * t.full, speed = speed })
	end
end

function Voice:say(name, loud, phone)
	local r = SAYS[name]
	if name == "neigh" or name == "call" then self.neighed = 0 end
	table.insert(self.list, { set = "voice", id = r.id, from = r.from, to = r.to, volume = loud * (phone and r.phone or r.full), speed = r.speed * (0.97 + 0.06 * random()), name = name })
end

function Voice:update(dt, s, phone)
	table.clear(self.list)
	self.neighed += dt
	local wheels = s.wheels or NONE
	for i = 1, 2 do if wheels[i] and wheels[i].contact then self.under[i] = wheels[i].surface end end
	for _, h in ipairs(s.hooves or NONE) do
		if wheels[1] then self:knock(h, self.under[h.front and 1 or 2], phone) end
	end

	local speed = s.speed or 0
	if s.breath then
		self.second = not self.second
		self.tired = min(self.tired + 1, 40)
		self:say(self.second and "out2" or "out1", clamp(0.35 + (speed - 16) / 45, 0.3, 1.1), phone)
	end
	-- stands up; runs as fast as it can; jumps
	local rear, sprint = s.rear == true, (s.nitro or 0) > 0.5
	if rear and not self.reared and self.neighed > 4 then self:say("neigh", 1, phone) end
	if sprint and not self.sprinted then
		if self.neighed > 25 then self:say("call", 0.8, phone) else self:say("snort", 1.2, phone) end
	end
	if self.jumps and s.jumps and s.jumps ~= self.jumps then self:say("grunt", 0.9, phone) end
	self.reared, self.sprinted, self.jumps = rear, sprint, s.jumps
	-- somebody gets on: it says hello
	if s.on and not self.on and not s.rolling then self.wait = 0.5 self.hello = true end
	self.on = s.on
	-- standing around; after a long gallop it gets its breath back first
	if speed < 1.5 and not rear then
		if self.tired > 12 then self.wait, self.tired = 0.8, 0 end
		self.wait -= dt
		if self.wait <= 0 then
			self:say(self.hello and "nicker" or random() < 0.7 and "blow" or "nicker", self.hello and 0.9 or 0.7, phone)
			self.wait, self.hello = 9 + 13 * random(), false
		end
	else self.wait = max(self.wait, 3) end
	return self.list
end

---------------------------------------------------------------------
-- In the game. help = what it shares with Effects: Texture, TIRES, LOOSE, DUST, cloud, keys, tone
---------------------------------------------------------------------
function Hooves.ids()
	local list, seen = {}, {}
	for _, from in ipairs({ KNOCKS, SAYS }) do
		for _, r in pairs(from) do
			if not seen[r.id] then
				seen[r.id] = true
				table.insert(list, r.id)
			end
		end
	end
	return list
end

local AGAIN = { near = 9, far = 5 }      -- how many knocks of one kind can sound at the same time

function Hooves.new(model, sheet, near, help)
	local self = setmetatable({ model = model, sheet = sheet, near = near, help = help, chassis = model:FindFirstChild("Chassis"), voice = Hooves.voice(), sounds = {}, feet = {} }, Hooves)
	local input = game:GetService("UserInputService")
	self.phone = input.TouchEnabled and not input.MouseEnabled
	self.tone = self.phone and help.tone.phone or help.tone.computer
	for name, set in pairs(KNOCKS) do
		local pool = { next = 0 }
		for i = 1, near and AGAIN.near or AGAIN.far do
			pool[i] = self:sound("Casco", set.id, near and 220 or 190)
			self:shape(pool[i])
		end
		self.sounds[name] = pool
	end
	for _, r in pairs(SAYS) do
		self.sounds[r.id] = self.sounds[r.id] or { next = 0, self:sound("Voz", r.id, near and 220 or 190) }
	end
	self.gravel = help.Texture.new(self.chassis, help.TIRES.gravel, 190, near)
	if near then self.wind = help.Texture.new(self.chassis, help.TIRES.wind, 120, true) end
	return self
end

function Hooves:sound(name, soundId, range)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = soundId
	s.PlaybackRegionsEnabled = true
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 15
	s.RollOffMaxDistance = range
	s.Parent = self.chassis
	return s
end
-- a phone's speaker can't play the low part of a knock: see TONE in Effects
function Hooves:shape(sound)
	local d = Instance.new("DistortionSoundEffect")
	d.Level = self.tone.distortion
	d.Priority = 1
	d.Parent = sound
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = self.tone.low, self.tone.mid, self.tone.high
	eq.Priority = 0
	eq.Parent = sound
end

function Hooves:play(p)
	local pool = self.sounds[p.set] or self.sounds[p.id]
	pool.next = pool.next % #pool + 1
	local s = pool[pool.next]
	if not s.IsLoaded then return end -- (one that arrives late would be out of step)
	s.PlaybackRegion = NumberRange.new(max(0, p.from), p.to)
	s.TimePosition = max(0, p.from)
	s.PlaybackSpeed, s.Volume = p.speed, p.volume * (self.near and 1 or 0.9)
	s:Play()
end

function Hooves:loaded()
	local n, all, seen = 0, 0, {}
	for _, pool in pairs(self.sounds) do
		local s = pool[1]
		if s and not seen[s.SoundId] then
			seen[s.SoundId] = true
			all += 1
			if s.IsLoaded then n += 1 end
		end
	end
	return n, all
end

-- a body that hits something: dull, no metal and no glass
function Hooves:thump(volume, speed)
	local k = self.voice:pick("dirt")
	self:play({ set = "dirt", id = KNOCKS.dirt.id, from = k.at - 0.01, to = k.at + k.long, volume = volume * (self.phone and k.phone or k.full), speed = speed })
end
function Hooves:crash(size)
	self:thump(1.1 + 1.2 * size, 0.5)
	self:thump(0.8 + 0.8 * size, 0.68)
	if size > 0.3 then self:play(self:line(size > 0.6 and "call" or "grunt", 1)) end
end
function Hooves:land(size)
	self:thump(0.7 + 0.8 * size, 0.55)
	if size > 0.25 then self:play(self:line("grunt", 0.7 + 0.5 * size)) end
end
function Hooves:line(name, loud)
	local list = self.voice.list
	self.voice:say(name, loud, self.phone)
	return table.remove(list)
end
function Hooves:chute() end -- (nobody gets a horse to 150 km/h)

---------------------------------------------------------------------
-- What the hooves leave behind: a puff of dust for every step on loose ground, and when it slides, a cloud and the two
-- lines its hind hooves draw
---------------------------------------------------------------------
function Hooves:foot(n)
	local f = self.feet[n]
	if f then return f end
	local help, land = self.help, workspace.Terrain
	local at = Instance.new("Attachment")
	at.Name = "CascoPolvo"
	at.Parent = land
	f = { at = at, earth = help.cloud(at), hind = n <= 2 }
	f.earth.Lifetime = NumberRange.new(0.6, 1.3)
	f.earth.Speed = NumberRange.new(2.5, 7)
	f.earth.Acceleration = Vector3.new(0, -4, 0)
	f.earth.Size = help.keys({ { 0, 0.6 }, { 0.4, 2.3 }, { 1, 4.4 } })
	f.earth.Transparency = help.keys({ { 0, 1 }, { 0.08, 0.45 }, { 0.5, 0.72 }, { 1, 1 } })
	if f.hind then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Name, b.Name = "Marca", "Marca"
		a.Parent, b.Parent = land, land
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		t.FaceCamera = false
		t.LightEmission, t.LightInfluence = 0, 1
		t.Transparency = help.keys({ { 0, 0.35 }, { 0.75, 0.5 }, { 1, 1 } })
		t.Lifetime = self.near and 14 or 8
		t.MinLength = 0.3
		t.Enabled = false
		t.Parent = a
		f.a, f.b, f.trail = a, b, t
	end
	self.feet[n] = f
	return f
end
function Hooves:paint(f, surface)
	if f.surface == surface then return end
	f.surface = surface
	local c = self.help.DUST[surface]
	f.earth.Color = ColorSequence.new(c)
	if f.trail then f.trail.Color = ColorSequence.new(c:Lerp(Color3.new(0, 0, 0), 0.5)) end
end

function Hooves:ground(dt, state)
	local wheels, cf, loose = state.wheels or NONE, self.chassis.CFrame, self.help.LOOSE
	local sprint = 1 + 0.6 * (state.nitro or 0)
	for _, h in ipairs(state.hooves or NONE) do
		local g = wheels[h.front and 1 or 2]
		if g and g.contact and loose[g.surface] then
			local f = self:foot((h.front and 2 or 0) + (h.side == "D" and 2 or 1))
			self:paint(f, g.surface)
			f.at.WorldPosition = cf * h.at + Vector3.new(0, 0.2, 0)
			f.earth:Emit(math.floor((g.surface == "grass" and 1.5 or 3.5) * h.force * sprint + 0.5))
		end
	end
	-- sliding: the hind hooves draw two lines ("rayar")
	local slide, soft = 0, 0
	for n = 1, 2 do
		local st, g = state.steps and state.steps[n], wheels[2]
		local much = g and g.contact and g.slide or 0
		local on = st ~= nil and much > 5 and loose[g.surface] == true
		if on or self.feet[n] then
			local f = self:foot(n)
			if on then
				self:paint(f, g.surface)
				local at = cf * st.at + Vector3.new(0, 0.07, 0)
				f.a.WorldPosition, f.b.WorldPosition = at - g.right * 0.26, at + g.right * 0.26
				f.at.WorldPosition = at
			end
			f.earth.Rate = on and math.floor(clamp((much - 3) / 16, 0, 1) * 34) or 0
			if f.mark ~= on then
				f.mark = on
				f.trail.Enabled = on
			end
		end
	end
	for i = 1, 2 do
		local g = wheels[i]
		if g and g.contact then
			slide = max(slide, clamp((g.slide - 4) / 16, 0, 1))
			if loose[g.surface] then soft = 1 end
		end
	end
	self.sl = ease(self.sl or 0, slide * (soft > 0 and 1 or 0.45), 9, dt)
	self.gravel:set(self.sl, soft > 0 and 0.92 or 1.3)
	if self.wind then self.wind:set(clamp(((state.speed or 0) - 26) / 70, 0, 1) ^ 1.4, 0.9 + 0.5 * min(1, (state.speed or 0) / 90)) end
end

function Hooves:update(dt, state)
	if not self.chassis.Parent then return end
	self.asleep = false
	for _, p in ipairs(self.voice:update(dt, state, self.phone)) do self:play(p) end
	self:ground(dt, state)
end

function Hooves:sleep()
	if self.asleep then return end
	self.asleep = true
	self.gravel:set(0, 1)
	if self.wind then self.wind:set(0, 1) end
	self.sl = 0
	for _, f in pairs(self.feet) do
		f.earth.Rate = 0
		if f.trail then f.trail.Enabled, f.mark = false, false end
	end
end

function Hooves:destroy()
	self:sleep()
	for _, pool in pairs(self.sounds) do for _, s in ipairs(pool) do s:Destroy() end end
	self.gravel:destroy()
	if self.wind then self.wind:destroy() end
	local debris = game:GetService("Debris")
	for _, f in pairs(self.feet) do
		for _, a in ipairs({ f.at, f.a, f.b }) do debris:AddItem(a, 15) end
	end
	self.sounds, self.feet = {}, {}
end

return Hooves
