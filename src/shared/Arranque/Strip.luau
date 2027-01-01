--[[
  DE CERO A STREAMER - Strip: the drag strip comes alive (client; src/client/Arrancones uses it)
  A Carrera/Grounds of another place: how people jump and who is near enough to be seen is the same as at the horse track, the rest
  is its own. Everything here is this phone's own, and it costs nothing while one is somewhere else in the city.

    local strip = Strip.new()
    strip:update(dt, s)      every frame. s = { now, gate (what the server says), left = seconds until green or nil (below 0: since),
                             up = { lane = true }: who stands on the line, red = my lane if I left too early, lead = x of the first
                             car or nil, smoke = 0..1: somebody burns rubber, away = rival id whose car is not in its pit now }
    strip:cheer()            somebody has reached the line     strip:click()     the camera at the line
    strip:next(rival, won)   whom I run against next: on the boards. won = { [rival id] = true }

  What is what in the map (map-edits/019_arrancones) says a CollectionService tag: ArranconesLuz (Lane, Kind), ArranconesChispa,
  ArranconesPublico, ArranconesPizarra (Que), ArranconesCoche (Id), ArranconesSonido.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Arrancones = require(Shared.Arrancones)
local Grounds = require(Shared.Carrera.Grounds)
local Noise = require(Shared.Carrera.Noise)
local Car = require(script.Parent.Car)

local Strip = setmetatable({ Tags = { publico = "ArranconesPublico" } }, { __index = Grounds })
Strip.__index = Strip

local clamp, max, min, sin, abs = math.clamp, math.max, math.min, math.sin, math.abs
local A = Arrancones
local BOX = { A.AREA[1] - 300, A.AREA[2] + 300, A.AREA[3] - 300, A.AREA[4] + 300 } -- further away nothing of this happens
local CROWD = { 500, 1050 }          -- along the strip there are people from here to here (x)
local MIDDLE = (A.ASPHALT[1] + A.ASPHALT[2]) / 2

local function ease(a, b, rate, dt) return a + (b - a) * (1 - math.exp(-rate * dt)) end
-- (string.upper leaves the Spanish letters small)
local BIG = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }
function Strip.upper(text)
	text = string.upper(text)
	for a, b in pairs(BIG) do text = string.gsub(text, a, b) end
	return text
end

local function home()
	local f = Workspace:FindFirstChild("ArranconesCarros") or Instance.new("Folder")
	f.Name, f.Parent = "ArranconesCarros", Workspace
	return f
end
local function anchor(name, at)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, Vector3.one
	p.CFrame = CFrame.new(at)
	p.Parent = home()
	return p
end

function Strip.new()
	local self = Grounds.new()
	self.lamps, self.red = {}, {}
	return setmetatable(self, Strip)
end

---------------------------------------------------------------------
-- Sounds sit on parts of their own: what the map has may not have arrived yet
---------------------------------------------------------------------
function Strip:voices()
	if self.noise then return self.noise end
	Noise.fetch(Noise.STRIP)
	local tree = anchor("SonidoArbolito", Vector3.new(A.START + 8, 7, MIDDLE))
	local crowd = anchor("SonidoPublico", Vector3.new(640, 8, A.ASPHALT[2] + 14))
	local line = anchor("SonidoMeta", Vector3.new(A.FINISH, 18, A.ASPHALT[1] - 8))
	local stage = anchor("SonidoSonidero", Vector3.new(548, 7, 424))
	local v = { crowd = crowd, yells = {}, stage = stage, songs = {} }
	for _, name in ipairs({ "lamp", "green" }) do v[name] = Noise.at(tree, name) end
	v.camera = Noise.at(line, "camera")
	for _, name in ipairs({ "murmur", "roar", "cheer" }) do v[name] = Noise.at(crowd, name) end
	for kind, list in pairs({ grito = Noise.YELLS, silbido = Noise.WHISTLES, claxon = Noise.HORNS }) do
		for _, y in ipairs(list) do
			local at = Instance.new("Attachment")
			at.Parent = crowd
			table.insert(v.yells, { voice = Noise.at(at, { y[1], y[2], y[3], y[4], kind == "claxon" and 34 or 26, kind == "claxon" and 320 or 240 }), kind = kind })
		end
	end
	self.noise = v
	return v
end
-- somebody shouts or whistles; horns only when it is worth it
function Strip:yell(volume, loud)
	local v = self:voices()
	local y
	for _ = 1, 8 do
		y = v.yells[math.random(1, #v.yells)]
		if y ~= self.last and (loud or y.kind ~= "claxon") then break end
	end
	self.last = y
	local x = v.crowd.Position.X + math.random(-60, 60)
	y.voice.sound.Parent.WorldPosition = Vector3.new(x, 7, math.random() < 0.6 and A.ASPHALT[2] + 13 or A.ASPHALT[1] - 12)
	y.voice:play(volume * (y.kind == "grito" and 1 or 0.85), 0.95 + 0.12 * math.random())
end
function Strip:click() self:voices().camera:play() end

---------------------------------------------------------------------
-- The start lights, the same for everybody: they follow the server's time
---------------------------------------------------------------------
local OFF = {
	PreStage = Color3.fromRGB(66, 62, 52), Stage = Color3.fromRGB(66, 62, 52), Amber1 = Color3.fromRGB(74, 50, 14), Amber2 = Color3.fromRGB(74, 50, 14), Amber3 = Color3.fromRGB(74, 50, 14),
	Green = Color3.fromRGB(14, 56, 26), Red = Color3.fromRGB(64, 14, 14),
}
local AMBER = Color3.fromRGB(255, 176, 20)
local ON = {
	PreStage = Color3.fromRGB(255, 244, 214), Stage = Color3.fromRGB(255, 244, 214), Amber1 = AMBER, Amber2 = AMBER, Amber3 = AMBER,
	Green = Color3.fromRGB(40, 255, 90), Red = Color3.fromRGB(255, 34, 30),
}
-- what is on for a lane. used = somebody is in it, up = stands on the line, red = started too early
function Strip.lit(kind, used, up, red, left)
	if not used then return false end
	if kind == "PreStage" then return true elseif kind == "Stage" then return up end
	if not left then return false end
	local ambers, green = A.lamps(left)
	if kind == "Red" then return red end
	if kind == "Green" then return green and not red and left > -5 end
	return not green and not red and ambers >= tonumber(string.sub(kind, 6)) -- (Amber1 comes first)
end
function Strip:tree(s, fresh)
	local g = s.gate
	local left = (g.s == "listos" or g.s == "corre") and s.left or nil
	for _, p in ipairs(CollectionService:GetTagged("ArranconesLuz")) do
		local lane, kind = p:GetAttribute("Lane"), p:GetAttribute("Kind")
		if lane and ON[kind] then
			local used = (g.c[lane] or 0) ~= 0 or (g.r ~= nil and g.r.c == lane)
			local on = Strip.lit(kind, used, s.up[lane] == true, s.red == lane or g.e ~= nil and table.find(g.e, lane) ~= nil, left)
			if self.lamps[p] ~= on or fresh then
				self.lamps[p] = on
				p.Color = on and ON[kind] or OFF[kind]
				p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			end
		end
	end
	-- a relay clicks with every lamp
	local ambers, green = 0, false
	if left then ambers, green = A.lamps(left) end
	local step = green and 4 or ambers
	if step ~= (self.counted or 0) then
		if step > (self.counted or 0) and (left or 0) > -1 then self:voices()[green and "green" or "lamp"]:play() end
		self.counted = step
	end
end

---------------------------------------------------------------------
-- La Chispa gives the start: waits, points to one, points to the other, both flags up... and down
---------------------------------------------------------------------
-- which pose: 1 to 5. Before the ambers the flags go up, with the green light they come down
function Strip.pose(state, left)
	if state == "listos" or state == "corre" then
		if left <= 0 then return left > -2.4 and 5 or 1 end
		if left < 3 * A.STEP + 0.7 then return 4 end
		if left < 3 * A.STEP + 1.4 then return 3 end
		return left < 3 * A.STEP + 2.1 and 2 or 1
	end
	return 1
end
function Strip:starter(s)
	local stands = CollectionService:GetTagged("ArranconesChispa")[1]
	local folder = ReplicatedStorage:FindFirstChild(Car.Folder)
	if not stands or not folder then return end
	if not self.poses then
		self.poses = {}
		local at = CFrame.lookAlong(Vector3.new(A.FLAG[1], A.FLOOR + 0.06, A.FLAG[2]), Vector3.new(-1, 0, 0))
		for i = 1, 5 do
			local m = folder:FindFirstChild("Chispa" .. i)
			if not m then self.poses = nil return end
			local c = m:Clone()
			for _, p in ipairs(c:GetChildren()) do if p:IsA("BasePart") then p.CFrame = at * p.CFrame end end
			c.Parent = home()
			self.poses[i] = c
		end
		self.posed = nil
	end
	local pose = Strip.pose(s.gate.s, s.left or 0)
	if self.posed == pose and not s.fresh then return end
	self.posed = pose
	for i, m in ipairs(self.poses) do
		for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = i == pose and 0 or 1 end end
	end
	for _, p in ipairs(stands:GetChildren()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end end -- (the one of the map)
end

---------------------------------------------------------------------
-- The boards and the pits: who is next, and the car of whoever is on the strip is not in its pit
---------------------------------------------------------------------
local function write(what, label, text, color)
	for _, p in ipairs(CollectionService:GetTagged("ArranconesPizarra")) do
		if p:GetAttribute("Que") == what then
			for _, l in ipairs(p:GetDescendants()) do
				if l:IsA("TextLabel") and l.Name == label then
					if l.Text ~= text then l.Text = text end
					if color and l.TextColor3 ~= color then l.TextColor3 = color end
				end
			end
		end
	end
end
local WHITE, GOLD, DIM = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 80), Color3.fromRGB(120, 230, 140)
function Strip:next(rival, won, star)
	self.rival, self.won, self.star = rival, won or {}, star
	self:boards()
end
function Strip:boards()
	local r = self.rival
	if not r then return end
	local star = self.star
	write("retador", "Nombre", Strip.upper(r.name))
	write("retador", "Piloto", Strip.upper(r.rider))
	write("retador", "Tiempo", string.format("%.1f s", r.time) .. (self.won[r.id] and " · YA LE GANASTE" or " · $" .. r.prize))
	for i, q in ipairs(A.RIVALS) do
		local name = q.star and (i == r.n and star.name or "LA ESTRELLA") or q.name
		local beat = self.won[q.id]
		write("retadores", "Fila" .. i, string.format("%d · %s · %.1f s%s", i, Strip.upper(name), q.time, beat and " ✓" or ""), beat and DIM or i == r.n and GOLD or WHITE)
	end
	if star then
		write("estrella", "Nombre", "⭐ " .. Strip.upper(star.name))
		write("estrella", "Piloto", string.format("%s · %.1f s", Strip.upper(star.rider), star.time))
	end
end
function Strip:pits(away)
	for _, m in ipairs(CollectionService:GetTagged("ArranconesCoche")) do
		local id = m:GetAttribute("Id")
		local gone = id == away and 1 or 0
		local first = m:FindFirstChildWhichIsA("BasePart")
		if first and first.LocalTransparencyModifier ~= gone then
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = gone end end
		end
		if id == "estrella" and self.star then Car.paint(m, self.star) end
	end
end

---------------------------------------------------------------------
-- The sonidero plays one song after the other, the same one for everybody. While somebody races one wants to hear the engines
---------------------------------------------------------------------
local PAUSE = 2
local ROUND = 0
for _, q in ipairs(Noise.SONIDERO) do ROUND += q[2] + PAUSE end
-- which song, and how far into it (nil = the pause between two)
function Strip.playing(now)
	local t = now % ROUND
	for i, q in ipairs(Noise.SONIDERO) do
		if t < q[2] then return i, t end
		t -= q[2] + PAUSE
		if t < 0 then return nil end
	end
	return nil
end
function Strip:music(dt, eye, now, racing)
	local v = self:voices()
	local near = (eye - v.stage.Position).Magnitude < 210
	local song, at
	if near then song, at = Strip.playing(now) end
	for i, s in pairs(v.songs) do
		if i ~= song then
			s:Destroy()
			v.songs[i] = nil
		end
	end
	self.quiet = ease(self.quiet or 1, racing and 0.3 or 1, racing and 2.5 or 0.7, dt)
	if song then
		local q, s = Noise.SONIDERO[song], v.songs[song]
		if not s then
			s = Instance.new("Sound")
			s.Name, s.SoundId = "Sonidero", q[1]
			s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 24, 200
			s.Parent = v.stage
			v.songs[song] = s
		end
		if s.IsLoaded and not s.Playing then
			s.TimePosition = at
			s:Play()
		end
		s.Volume = q[3] * self.quiet * min(1, at / 1.5, (q[2] - at) / 2.5)
	end
	-- its lights, in time with it
	self.beat = (self.beat or 0) + dt
	if self.beat > 0.12 then
		self.beat = 0
		local son = CollectionService:GetTagged("ArranconesSonido")[1]
		if son and (eye - v.stage.Position).Magnitude < 260 then
			local n = 0
			for _, p in ipairs(son:GetChildren()) do
				if p.Name == "FocoSonido" then
					n += 1
					p.LocalTransparencyModifier = song and (math.floor(now * 128 / 60) + n) % 3 ~= 0 and 0.75 or 0
				end
			end
		end
	end
end

---------------------------------------------------------------------
function Strip:far()
	if not self.awake then return end
	self.awake = false
	for p, where in pairs(self.homes) do if p.Parent then p.CFrame = where end end
	self.homes, self.places, self.people, self.lamps = {}, {}, {}, {}
	if self.noise then
		for _, name in ipairs({ "murmur", "roar" }) do self.noise[name]:set(0) end
		for i, s in pairs(self.noise.songs) do
			s:Destroy()
			self.noise.songs[i] = nil
		end
	end
	for _, m in ipairs(self.poses or {}) do m:Destroy() end
	self.poses = nil
end

function Strip:update(dt, s)
	local camera = Workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	if not eye or not (eye.X > BOX[1] and eye.X < BOX[2] and eye.Z > BOX[3] and eye.Z < BOX[4]) then return self:far() end
	self.awake = true
	local g = s.gate
	local running = g.s == "corre"

	self.look += dt
	local fresh = self.look > 0.5
	s.fresh = fresh
	if fresh then
		self.look = 0
		self:gather(eye)
		self:boards()
		self:pits(s.away)
	end
	self:tree(s, fresh)
	self:starter(s)

	-- how excited they are: the smoke of warm tires alone is worth a shout
	local goal = running and 0.45 or g.s == "listos" and 0.16 or g.s == "espera" and 0.08 or 0
	goal = max(goal, 0.5 * (s.smoke or 0))
	self.heat = self.heat > goal and max(goal, self.heat - dt * (self.heat > 0.9 and 0.16 or 0.3)) or ease(self.heat, goal, 3, dt)
	self.step += dt
	if self.step > 0.03 then
		self:crowd(self.step, running and s.lead or nil)
		self.step = 0
	end

	-- the sound of the people goes along with whoever listens
	local v = self:voices()
	local x = clamp(eye.X, CROWD[1], CROWD[2])
	if abs(v.crowd.Position.X - x) > 6 then v.crowd.Position = Vector3.new(x, 8, eye.Z < MIDDLE and A.ASPHALT[1] - 12 or A.ASPHALT[2] + 14) end
	local close = running and s.lead and clamp((s.lead - A.START) / A.LONG, 0, 1) or 0
	self.loud = ease(self.loud or 0, running and 0.3 + 0.7 * close * close or 0, running and 1.5 or 0.7, dt)
	v.roar:set(self.loud)
	v.murmur:set(0.55 + 0.45 * min(1, self.heat * 2))
	self.yellAt -= dt * (running and 3.2 or self.heat > 0.6 and 5 or self.heat > 0.05 and 1.8 or 1)
	if self.yellAt < 0 then
		self.yellAt = 4 + 6 * math.random()
		self:yell(running and 0.9 or self.heat > 0.6 and 1 or 0.55, running or self.heat > 0.6)
	end
	self:music(dt, eye, s.now, running or g.s == "listos")
end

return Strip
