--[[
  DE CERO A STREAMER - The plaza lives (client; src/client/Plaza uses it). Every phone does it by itself, only while one is near:
    the banda plays one piece after the other (the same one for everybody), people listen, dance and clap; water, flag, three horses tied
    to the rail; the bell at 6, 12 and 18 hours; the windows of the church shine outside at night and inside by day; what somebody does
    there (a candle, a coin) and what happens when somebody cooperates.

    local a = Ambiente.new()
    a:update(dt, now, eye)          every frame. now = the server's time, eye = where the camera is
    a:candle() a:coin(from)         from = where the coin is thrown (Vector3)
    a:given(robux)                  somebody cooperated: coin into the piggy bank, fanfare, confetti, bell, applause

  What it moves, lights up or writes on has the CollectionService tag PlazaViva (map-edits/022_plaza/places.luau) and is known by its
  name. Parts come and go while one is far away, so they are looked up again all the time and nothing of them is kept.
]]
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Plaza = require(Shared.Plaza)
local Carril = require(Shared.Carril)
local Noise = require(Shared.Carrera.Noise)
local Rival = require(Shared.Carrera.Rival)
local Gente = require(Shared.Gente.Gente)
local Sonidos = require(script.Parent.Sonidos)

local Ambiente = {}
Ambiente.__index = Ambiente

local V3, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local sin, cos, pi, max, min, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp
local AWAKE = 260                                   -- studs around the plaza
local X1, X2, Z1, Z2 = Plaza.QUIET[1][1], Plaza.QUIET[2][2], Plaza.QUIET[1][3], Plaza.QUIET[1][4]
local STAGE = V3(Plaza.KIOSKO.x, Plaza.KIOSKO.floor + 5, Plaza.KIOSKO.z)
local WATER = V3(Plaza.FOUNTAIN.x, 5, Plaza.FOUNTAIN.z)
local WALL = V3(Plaza.DONORS.x + 3, 12, Plaza.DONORS.z)
local BELL = V3(table.unpack(Plaza.CHURCH.bell))
local function ease(a, b, k, dt) return a + (b - a) * (1 - math.exp(-k * dt)) end

local function home()
	local f = Workspace:FindFirstChild("PlazaViva")
	if not f then
		f = Instance.new("Folder")
		f.Name = "PlazaViva"
		f.Parent = Workspace
	end
	return f
end
local function ghost(name, at, size)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = name, true, false, false, false, false, 1
	p.Size, p.CFrame = size or Vector3.one, CF(at)
	p.Parent = home()
	return p
end
local function thing(name, size, color, shape, material)
	local p = ghost(name, V3(0, -50, 0), size)
	p.Transparency, p.Color, p.Material = 0, color, material or Enum.Material.SmoothPlastic
	if shape then p.Shape = shape end
	return p
end

function Ambiente.new()
	return setmetatable({ live = {}, homes = {}, look = 1, heat = 0, cheer = 0, flying = {}, lit = {}, hour = Lighting.ClockTime }, Ambiente)
end

---------------------------------------------------------------------
-- The banda
---------------------------------------------------------------------
local ROUND = 0
for _, q in ipairs(Sonidos.BANDA) do ROUND += q[2] + Sonidos.PAUSE end
-- which piece and how far into it; in the pause nil and how long ago the last one ended
function Ambiente.playing(now)
	local t = now % ROUND
	for i, q in ipairs(Sonidos.BANDA) do
		if t < q[2] then return i, t end
		t -= q[2]
		if t < Sonidos.PAUSE then return nil, t end
		t -= Sonidos.PAUSE
	end
	return nil, Sonidos.PAUSE
end

function Ambiente:voices()
	if self.v then return self.v end
	local v = { stage = ghost("Banda", STAGE), water = ghost("Agua", WATER), people = ghost("Gente", V3(670, 6, 172)), bell = ghost("Campana", BELL), wall = ghost("Muro", WALL) }
	v.clap = Noise.at(v.stage, Sonidos.LIST.aplauso)
	v.agua, v.chapuzon = Noise.at(v.water, Sonidos.LIST.agua), Noise.at(v.water, Sonidos.LIST.chapuzon)
	local soft = Instance.new("EqualizerSoundEffect") -- (the recording hisses)
	soft.HighGain, soft.MidGain, soft.LowGain = -16, -4, 3
	soft.Parent = v.agua.sound
	v.agua.sound.PlaybackSpeed = 0.72
	v.parque, v.voces = Noise.at(v.people, Sonidos.LIST.parque), Noise.at(v.people, Sonidos.LIST.voces)
	v.campana = Noise.at(v.bell, Sonidos.LIST.campana)
	v.fanfarria, v.moneda = Noise.at(v.wall, Sonidos.LIST.fanfarria), Noise.at(v.wall, Sonidos.LIST.moneda)
	self.v = v
	return v
end
function Ambiente:music(dt, now, eye)
	local v = self:voices()
	local i, at = Ambiente.playing(now)
	local near = (eye - STAGE).Magnitude < 210
	if self.song and (self.song ~= i or not near) then
		self.sound:Destroy()
		self.sound, self.song = nil, nil
	end
	if i and near then
		local q = Sonidos.BANDA[i]
		if not self.song then
			local s = Instance.new("Sound")
			s.Name, s.SoundId = "Pieza", q[1]
			s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 24, 205
			s.Parent = v.stage
			self.song, self.sound = i, s
		end
		local s = self.sound
		if s.IsLoaded and not s.Playing then
			s.TimePosition = at
			s:Play()
		end
		self.quiet = ease(self.quiet or 1, self.party and self.party > 0 and 0.35 or 1, 3, dt) -- (the fanfare is heard over it)
		s.Volume = q[3] * self.quiet * min(1, at / 0.6, (q[2] - at) / 1.2)
	end
	-- who listens: claps at the end of a piece
	if not i and at < 1.5 and not self.clapped then
		self.clapped, self.cheer = true, 1.05
		if near then v.clap:play(1) end
	elseif i then self.clapped = false end
	self.cheer = max(0, self.cheer - dt * (self.cheer > 0.88 and 0.035 or 0.3))
	local song = i and Sonidos.BANDA[i][4] or nil
	local m = self.mood or { focus = STAGE }
	self.mood = m
	m.song, m.heat = song, max(self.cheer, song and 0.10 or 0)
	Gente.mood("kiosko", m)
end

---------------------------------------------------------------------
-- Water
---------------------------------------------------------------------
local function drops(parent, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightInfluence, e.Color = "rbxasset://textures/particles/smoke_main.dds", 0.8, ColorSequence.new(rgb(226, 242, 250))
	for k, v in pairs(o) do e[k] = v end
	e.Parent = parent
	return e
end
local function seq(a, b) return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) }) end
function Ambiente:fountain(eye)
	local near = (eye - WATER).Magnitude < 170
	if near and not self.jet then
		local top, pool = ghost("Chorro", V3(Plaza.FOUNTAIN.x, 13.3, Plaza.FOUNTAIN.z), V3(0.4, 0.2, 0.4)), ghost("Salpica", V3(Plaza.FOUNTAIN.x, 3.1, Plaza.FOUNTAIN.z), V3(15, 0.2, 15))
		self.jet = { top, pool }
		drops(top, { Rate = 64, Speed = NumberRange.new(12, 15), Lifetime = NumberRange.new(0.8, 1), Acceleration = V3(0, -30, 0), SpreadAngle = Vector2.new(9, 9), EmissionDirection = Enum.NormalId.Top, Size = seq(0.32, 0.7), Transparency = seq(0.25, 0.75) })
		drops(pool, { Rate = 34, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.35, 0.6), Acceleration = V3(0, -9, 0), SpreadAngle = Vector2.new(25, 25), EmissionDirection = Enum.NormalId.Top, Size = seq(0.5, 1.3), Transparency = seq(0.55, 1) })
	elseif not near and self.jet then
		for _, p in ipairs(self.jet) do p:Destroy() end
		self.jet = nil
	end
	self:voices().agua:set(near and 1 or 0)
end

---------------------------------------------------------------------
-- The flag: nine strips, each one starts where the one before ends
---------------------------------------------------------------------
function Ambiente:flag(now, eye)
	local first = self.live.Tela1
	if not first or (eye - first.Position).Magnitude > 330 then return end
	local origin = self.homes[first]
	if not origin then
		for i = 1, 9 do
			local p = self.live["Tela" .. i]
			if not p then return end
			self.homes[p] = p.CFrame
		end
		origin = self.homes[first]
	end
	local long = first.Size.X
	local x, z = -long / 2, 0
	for i = 1, 9 do
		local p = self.live["Tela" .. i]
		if not p then return end
		local a = (0.10 + 0.34 * i / 9) * sin(now * 3.1 - i * 0.85) + 0.07 * sin(now * 1.3 + i)
		p.CFrame = origin * CF(x + long / 2 * cos(a), 0, z - long / 2 * sin(a)) * CFrame.Angles(0, a, 0)
		x += long * cos(a)
		z -= long * sin(a)
	end
end

---------------------------------------------------------------------
-- Three horses, tied to the rail
---------------------------------------------------------------------
local RAIL = 217
function Ambiente:horses(dt, eye)
	local at = V3(Plaza.HORSES[2][1], 3, Plaza.HORSES[2][2])
	local far = (eye - at).Magnitude
	if self.stable and far > 190 then
		for _, h in ipairs(self.stable) do h.rope:Destroy() h.horse:destroy() end
		self.stable = nil
	elseif not self.stable and far < 160 then
		self.stable = {}
		for i, q in ipairs(Plaza.HORSES) do
			local h = Rival.new(Carril.RIVALS[i * 2], nil)
			if h then
				local rider = h.model:FindFirstChild("Jinete")
				if rider then
					rider:Destroy()
					h.joint = nil
				end
				local post = ghost("Lazo", V3(q[1] + 0.3, Plaza.FLOOR + 3.3, RAIL), V3(0.2, 0.2, 0.2))
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Parent = post
				b.Name = "Lazo"
				b.Parent = h.model:FindFirstChild("Cabeza") or h.chassis
				local rope = Instance.new("Beam")
				rope.Attachment0, rope.Attachment1 = a, b
				rope.Width0, rope.Width1, rope.Color, rope.LightInfluence, rope.FaceCamera = 0.12, 0.12, ColorSequence.new(rgb(150, 116, 74)), 1, true
				rope.Transparency, rope.Segments = NumberSequence.new(0), 6
				a.Orientation, b.Orientation = V3(0, 0, -90), V3(0, 0, 90) -- (it hangs down a little in the middle)
				rope.CurveSize0, rope.CurveSize1 = 0.9, 0.9
				rope.Parent = post
				table.insert(self.stable, { horse = h, rope = post, x = q[1], z = q[2], turn = (i - 2) * 0.06, how = { speed = 0, spur = 0, steer = 0, floor = Plaza.FLOOR } })
			end
		end
	end
	for _, h in ipairs(self.stable or {}) do h.horse:move(dt, h.x, h.z, V3(h.turn, 0, -1).Unit, h.how) end
end

---------------------------------------------------------------------
-- The bell, the windows, the candles
---------------------------------------------------------------------
local SWING = 2.5 -- seconds there and back again; it sounds once on each way
function Ambiente:ring(n)
	if self.tolls and self.tolls.left > 0 then self.tolls.left = max(self.tolls.left, n) return end
	self.tolls = { left = n, t = 0, wide = 0 }
end
function Ambiente:bell(dt)
	local b = self.tolls
	if not b then return end
	local part = self.live.Campana
	local before = sin(2 * pi * b.t / SWING)
	b.t += dt
	local now = sin(2 * pi * b.t / SWING)
	b.wide = ease(b.wide, b.left > 0 and 0.34 or 0, b.left > 0 and 2.2 or 0.9, dt)
	if b.left > 0 and before < 0.9 and now >= 0.9 then
		b.left -= 1
		self:voices().campana:play(1)
	end
	if part then
		local at = self.homes[part]
		if not at then at = part.CFrame self.homes[part] = at end
		local up = part.Size.Y / 2
		part.CFrame = at * CF(0, up, 0) * CFrame.Angles(b.wide * now, 0, 0) * CF(0, -up, 0)
		if b.left <= 0 and b.wide < 0.01 then part.CFrame = at end
	end
	if b.left <= 0 and b.wide < 0.01 then self.tolls = nil end
end
function Ambiente:hours()
	local h = Lighting.ClockTime
	for _, at in ipairs({ 6, 12, 18 }) do
		if self.hour < at and h >= at and h - self.hour < 1 then self:ring(6) end
	end
	self.hour = h
end
function Ambiente:windows()
	local night = Lighting:GetAttribute("IsNight") == true
	local out, inside = self.live.Vitrales, self.live.VitralesDentro
	local a, b = night and Enum.Material.Neon or Enum.Material.Glass, night and Enum.Material.SmoothPlastic or Enum.Material.Neon
	if out and out.Material ~= a then out.Material = a end
	if inside and inside.Material ~= b then inside.Material = b end
end

-- Four of the candles on the stand are not lit: these are the ones one can light (numbers from map-edits/022_plaza/forja/iglesia.py)
local FREE, BURNS = {}, 300
for _, q in ipairs({ { 5, 1 }, { 3, 2 }, { 0, 0 }, { 7, 0 } }) do
	table.insert(FREE, V3(Plaza.CHURCH.x + 1.2 * (17.2 - 2.55 + q[1] * 0.73), 0.62 + 1.2 * (2 + 2.62 + 0.62 * q[2]), Plaza.CHURCH.z + 1.2 * (48.9 + q[2] * 0.75)))
end
Ambiente.Candles = FREE
function Ambiente:candle()
	local old = 1
	for i = 1, #FREE do
		if not self.lit[i] then old = i break end
		if self.lit[i].till < self.lit[old].till then old = i end
	end
	if self.lit[old] then self.lit[old].part:Destroy() end
	local p = thing("Llama", V3(0.2, 0.42, 0.2), rgb(255, 190, 90), Enum.PartType.Ball, Enum.Material.Neon)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.CFrame = CF(FREE[old])
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = rgb(255, 184, 96), 1.6, 9, false
	l.Parent = p
	self.lit[old] = { part = p, light = l, till = os.clock() + BURNS }
end
function Ambiente:flames(now)
	for i, c in pairs(self.lit) do
		if os.clock() > c.till then
			c.part:Destroy()
			self.lit[i] = nil
		else c.light.Brightness = 1.5 + 0.35 * sin(now * 11 + i) * sin(now * 7.3 + i * 2) end
	end
	local f = self.live.Flama
	if f then
		local k = 0.5 + 0.5 * sin(now * 9.7) * sin(now * 6.1)
		f.Color = rgb(255, 184 + 20 * k, 78 + 26 * k)
	end
end

---------------------------------------------------------------------
-- What flies through the air: coins, confetti. Each one with a place, a speed, a time
---------------------------------------------------------------------
local GOLD = rgb(255, 205, 70)
function Ambiente:toss(part, at, speed, o)
	table.insert(self.flying, { part = part, at = at, v = speed, t = 0, o = o, spin = V3(math.random() * 6, math.random() * 6, math.random() * 6) })
end
function Ambiente:fly(dt)
	for i = #self.flying, 1, -1 do
		local f = self.flying[i]
		f.t += dt
		local drag = f.o.drag or 0
		f.v = V3(f.v.X * (1 - drag * dt), max(f.v.Y - (f.o.fall or 32) * dt, -(f.o.slowest or 200)), f.v.Z * (1 - drag * dt))
		f.at += f.v * dt
		if f.t > f.o.time or (f.o.floor and f.at.Y < f.o.floor and f.v.Y < 0) then
			if f.o.done then f.o.done() end
			f.part:Destroy()
			table.remove(self.flying, i)
		else
			local s = f.o.sway and V3(f.o.sway * sin(f.t * 3 + f.spin.X), 0, f.o.sway * cos(f.t * 2.6 + f.spin.Y)) or Vector3.zero
			f.part.CFrame = CF(f.at + s) * CFrame.Angles(f.spin.X + f.t * (f.o.turn or 9), f.spin.Y + f.t * 2, f.spin.Z + f.t * (f.o.turn or 9) * 0.4)
		end
	end
end
-- thrown so that it is at `to` after `time` seconds
local function arc(from, to, time, fall) return V3((to.X - from.X) / time, (to.Y - from.Y) / time + fall * time / 2, (to.Z - from.Z) / time) end
function Ambiente:coin(from)
	if not self.awake then return end
	local to = V3(Plaza.FOUNTAIN.x, 3.2, Plaza.FOUNTAIN.z)
	local away = (from - to) * V3(1, 0, 1)
	if away.Magnitude > 60 then return end
	to += (away.Magnitude > 0.1 and away.Unit or Vector3.xAxis) * 6.4 -- (into the water, not onto the bowls in the middle)
	self:toss(thing("Moneda", V3(0.09, 0.5, 0.5), GOLD, Enum.PartType.Cylinder, Enum.Material.Metal), from, arc(from, to, 0.95, 32), { time = 0.95, done = function()
		if self.v then self.v.chapuzon:play(1, 1 + 0.1 * math.random()) end
	end })
end
local PAPER = { rgb(230, 50, 90), rgb(40, 160, 220), rgb(250, 190, 40), rgb(60, 180, 90), rgb(240, 120, 30), rgb(150, 70, 190), rgb(245, 245, 240) }
function Ambiente:given(robux)
	if not self.awake then return end
	self.party = 8
	local pig
	for _, m in ipairs(CollectionService:GetTagged("PlazaCochinito")) do if m:GetAttribute("Robux") == robux then pig = m end end
	local v = self:voices()
	local many = robux >= 500 and 90 or robux >= 100 and 65 or 44
	local function party()
		v.fanfarria:play(1)
		for i = 1, many do
			local side = Plaza.DONORS.z - 24 + 48 * (i - 0.5) / many
			self:toss(thing("Papel", V3(0.05, 0.55, 0.42), PAPER[i % #PAPER + 1]), V3(Plaza.DONORS.x + 2.5, 20 + math.random() * 2, side), V3(7 + 9 * math.random(), 9 + 9 * math.random(), 8 * (math.random() - 0.5)),
				{ time = 6.5, fall = 16, slowest = 4.6, drag = 1.3, sway = 0.7, turn = 7, floor = Plaza.FLOOR })
		end
		if robux >= 100 then self:ring(robux >= 500 and 5 or 3) end
	end
	if not pig then return party() end
	-- a coin falls into it, it hops, and then everybody celebrates
	local c, size = pig:GetBoundingBox()
	self:toss(thing("Moneda", V3(0.16, 1.5, 1.5), GOLD, Enum.PartType.Cylinder, Enum.Material.Metal), c.Position + V3(0, size.Y / 2 + 9, 0), Vector3.zero, { time = 2, turn = 5, floor = c.Position.Y + size.Y / 2 - 0.3, done = function()
		v.moneda:play(1)
		self.hop = { pig = pig, at = pig:GetPivot(), t = 0 }
		party()
	end })
end
function Ambiente:hops(dt)
	local h = self.hop
	if not h then return end
	h.t += dt
	local t = h.t
	local y = t < 1.35 and math.abs(sin(t * pi / 0.45)) * 1.1 * (1 - t / 1.35) or 0
	if h.pig.Parent then h.pig:PivotTo(h.at * CF(0, y, 0) * CFrame.Angles(0, 0, 0.1 * sin(t * 14) * max(0, 1 - t / 1.35))) end
	if t > 1.35 then self.hop = nil end
end

---------------------------------------------------------------------
function Ambiente:far()
	if not self.awake then return end
	self.awake = false
	for p, at in pairs(self.homes) do if p.Parent then p.CFrame = at end end
	if self.hop and self.hop.pig.Parent then self.hop.pig:PivotTo(self.hop.at) end
	self.homes, self.live, self.hop, self.tolls, self.party = {}, {}, nil, nil, nil
	for _, name in ipairs({ "kiosko", "cooperacha" }) do Gente.mood(name, nil) end
	if self.sound then self.sound:Destroy() self.sound, self.song = nil, nil end
	for _, f in ipairs(self.flying) do f.part:Destroy() end
	self.flying = {}
	if self.v then for _, name in ipairs({ "agua", "parque", "voces" }) do self.v[name]:set(0) end end
	self:horses(0, V3(0, 9999, 0))
	if self.jet then
		for _, p in ipairs(self.jet) do p:Destroy() end
		self.jet = nil
	end
end

function Ambiente:update(dt, now, eye)
	local away = V3(max(X1 - eye.X, 0, eye.X - X2), 0, max(Z1 - eye.Z, 0, eye.Z - Z2)).Magnitude
	if away > AWAKE then
		self.hour = Lighting.ClockTime
		return self:far()
	end
	self.awake = true
	self.look += dt
	if self.look > 0.5 then
		self.look = 0
		local live = {}
		for _, p in ipairs(CollectionService:GetTagged("PlazaViva")) do live[p.Name] = p end
		self.live = live
		self:windows()
		self:hours()
	end
	self:music(dt, now, eye)
	self:fountain(eye)
	self:flag(now, eye)
	self:horses(dt, eye)
	self:bell(dt)
	self:flames(now)
	self:fly(dt)
	self:hops(dt)
	-- people who talk, children who play: around whoever listens, by day more of them
	local v = self:voices()
	local x, z = clamp(eye.X, X1 + 20, X2 - 20), clamp(eye.Z, Z1 + 20, Z2 - 70)
	if (v.people.Position - V3(x, 6, z)).Magnitude > 8 then v.people.CFrame = CF(x, 6, z) end
	local night = Lighting:GetAttribute("IsNight") == true
	self.day = ease(self.day or (night and 0 or 1), night and 0 or 1, 0.4, dt)
	v.parque:set(away < 200 and self.day or 0)
	v.voces:set(away < 200 and 1 or 0)
	if self.party then
		self.party -= dt
		local m = self.wall or { focus = WALL }
		self.wall = m
		m.heat = self.party > 3.5 and 1.05 or max(0, self.party / 3.5 * 0.8)
		Gente.mood("cooperacha", m)
		if self.party <= 0 then
			self.party = nil
			Gente.mood("cooperacha", nil)
		end
	end
end

return Ambiente
