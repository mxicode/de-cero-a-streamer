--[[
  DE CERO A STREAMER - Grounds: the horse track comes alive (client; src/client/Carril uses it)
  Everything here is this phone's own: the server knows nothing about doors that swing and people who jump. It costs nothing
  while one is somewhere else in the city.

    local grounds = Grounds.new()
    grounds:update(dt, s)     every frame. s = { now, gate (what the server says), lane = mine or nil, mode = of my Race,
                              lead = x of the first horse or nil, clock = seconds since the doors opened or nil,
                              coming = the stall the horse of the house walks into right now, or nil }
    grounds:bell()            the doors fly open now (the client knows the moment to a frame)
    grounds:cheer()           somebody has reached the line          grounds:click()     the camera at the line
    grounds:bugle()           everybody to the gate                   grounds:shut(lane)  the door behind a horse
    grounds:next(rival, won)  whom I run against next: walks in the paddock, stands on the boards. won = { [rival id] = true }

  What is what in the map (map-edits/018_horse_track) says a CollectionService tag: CarrilPuerta, CarrilLuz, CarrilPublico,
  CarrilBanda, CarrilLumbre, CarrilTablero.
]]
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Carril = require(Shared.Carril)
local Rival = require(script.Parent.Rival)
local Noise = require(script.Parent.Noise)

local Grounds = {}
Grounds.__index = Grounds
Grounds.Tags = { publico = "CarrilPublico", banda = "CarrilBanda" } -- who jumps (the drag strip has its own: Shared/Arranque/Strip)

local clamp, max, min, sin, abs, rad, pi = math.clamp, math.max, math.min, math.sin, math.abs, math.rad, math.pi
local PEOPLE, MOST = 170, 42         -- studs, how many at the most: who jumps
local BOX = { 52 - 330, 902 + 330, 436 - 330, 760 + 330 } -- further away nothing of this happens
local CROWD = { 150, 720 }           -- along the track there are people from here to here (x)

local function ease(a, b, rate, dt) return a + (b - a) * (1 - math.exp(-rate * dt)) end

local function anchor(name, at)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, Vector3.one
	p.CFrame = CFrame.new(at)
	local f = Workspace:FindFirstChild("CarrilCaballos") or Instance.new("Folder")
	f.Name, f.Parent = "CarrilCaballos", Workspace
	p.Parent = f
	return p
end

function Grounds.new()
	return setmetatable({
		-- by instance. Never as weak tables: those forget a part that still stands there, and a door that is open would count as
		-- closed from then on. Everything is forgotten when one leaves (Grounds:far)
		homes = {}, doors = {}, places = {},
		people = {}, look = 1, heat = 0, step = 0, clockAt = 0, phase = 0, yellAt = 4, walk = 0, flame = 0, tune = 0,
	}, Grounds)
end

---------------------------------------------------------------------
-- Sounds sit on two parts of their own: the gate may not have arrived yet on a phone at the stands
---------------------------------------------------------------------
function Grounds:voices()
	if self.noise then return self.noise end
	Noise.fetch()
	local gate = anchor("SonidoPartidero", Vector3.new(Carril.START + 4, 9, Carril.LANES[1]))
	local crowd = anchor("SonidoPublico", Vector3.new(240, 8, Carril.RAIL[1] - 10))
	local line = anchor("SonidoMeta", Vector3.new(Carril.FINISH, 18, Carril.RAIL[1] - 8))
	local stage = anchor("SonidoBanda", Vector3.new(263, 10, 446))
	local v = { crowd = crowd, yells = {}, stage = stage, songs = {} }
	for _, name in ipairs({ "bell", "open", "shut", "bugle" }) do v[name] = Noise.at(gate, name) end
	v.camera = Noise.at(line, "camera")
	for _, name in ipairs({ "murmur", "roar", "cheer" }) do v[name] = Noise.at(crowd, name) end
	for i, y in ipairs(Noise.YELLS) do
		local a = Instance.new("Attachment")
		a.Parent = crowd
		v.yells[i] = Noise.at(a, { y[1], y[2], y[3], y[4], 26, 240 })
	end
	self.noise = v
	return v
end
function Grounds:bell()
	local v = self:voices()
	v.bugle:stop(0.15)
	v.bell:play()
	v.open:play()
	self.flung = os.clock()
	self.heat = max(self.heat, 0.5)
end
function Grounds:bugle() self:voices().bugle:play() end
function Grounds:shut() self:voices().shut:play(1, 0.96 + 0.08 * math.random()) end
function Grounds:click() self:voices().camera:play() end
function Grounds:cheer()
	if self.cheered and os.clock() - self.cheered < 3 then return end
	self.cheered = os.clock()
	self:voices().cheer:play()
	self.heat, self.yellAt = 1.25, 0.25
end
function Grounds:yell(volume)
	local v = self:voices()
	self.last = (self.last or 0) % #v.yells + math.random(1, #v.yells - 1)
	local y = v.yells[(self.last - 1) % #v.yells + 1]
	local at = v.crowd.Position
	y.sound.Parent.WorldPosition = Vector3.new(at.X + math.random(-60, 60), 7, math.random() < 0.6 and Carril.RAIL[1] - 14 or Carril.RAIL[2] + 8)
	y:play(volume, 0.95 + 0.12 * math.random())
end

---------------------------------------------------------------------
-- The gate
---------------------------------------------------------------------
-- where a part belongs: the first time it is seen it is where the map put it
function Grounds:home(p)
	local h = self.homes[p]
	if not h then
		h = p.CFrame
		self.homes[p] = h
	end
	return h
end

local FRONT, REAR = rad(98), rad(-96) -- (the one behind opens to the outside: inside stands the horse)
local OFF, GREEN, AMBER, RED = Color3.fromRGB(66, 18, 16), Color3.fromRGB(70, 255, 110), Color3.fromRGB(255, 186, 40), Color3.fromRGB(255, 52, 40)
function Grounds:gates(dt, s, fresh)
	local g = s.gate
	local running = g.s == "corre" or g.s == "foto"
	local open = running or (g.s == "listos" and s.now >= g.t) or self.flung ~= nil and os.clock() - self.flung < 1
	local inviting = g.s == "libre" or g.s == "espera"
	for _, m in ipairs(CollectionService:GetTagged("CarrilPuerta")) do
		local lane, side, hinge = m:GetAttribute("Cajon"), m:GetAttribute("Lado"), m:GetAttribute("Eje")
		if lane and side and hinge then
			local d = self.doors[m]
			if not d then
				d = { angle = 0 }
				self.doors[m] = d
			end
			local who = g.c[lane] or 0
			local taken = who ~= 0 or (g.r ~= nil and g.r.c == lane)
			local wide -- 0 = closed, 1 = open
			if side ~= 0 then wide = open and 1 or 0
			elseif s.lane == lane then wide = s.mode ~= "cajon" and s.mode ~= "corre" and 1 or 0
			elseif s.coming == lane then wide = 1
			else wide = inviting and not taken and 1 or 0 end
			local goal = side ~= 0 and wide * side * FRONT or wide * REAR
			local was = d.angle
			if d.angle ~= goal then
				d.angle = side ~= 0 and wide == 1 and ease(d.angle, goal, 26, dt) or ease(d.angle, goal, 9, dt)
				if abs(d.angle - goal) < 0.01 then d.angle = goal end
			end
			if was ~= d.angle or fresh then
				local pivot = CFrame.new(hinge)
				local turn = pivot * CFrame.Angles(0, d.angle, 0) * pivot:Inverse()
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") then
						local cf = turn * self:home(p)
						if (p.CFrame.Position - cf.Position).Magnitude > 0.002 then p.CFrame = cf end
						if p.Name == "Hoja" then
							local solid = wide == 0 and abs(d.angle) < 0.35
							if p.CanCollide ~= solid then p.CanCollide = solid end
						end
					end
				end
			end
		end
	end
	if not fresh and self.lit == g.s then return end
	self.lit = g.s
	for _, l in ipairs(CollectionService:GetTagged("CarrilLuz")) do
		local lane = l:GetAttribute("Cajon")
		local taken = (g.c[lane] or 0) ~= 0 or (g.r ~= nil and g.r.c == lane)
		local color -- green = come in, amber = somebody stands there, red = it is about to open
		if inviting then color = taken and AMBER or GREEN else color = taken and (running and GREEN or RED) or OFF end
		if l.Color ~= color then
			l.Color = color
			l.Material = color == OFF and Enum.Material.SmoothPlastic or Enum.Material.Neon
		end
	end
end

---------------------------------------------------------------------
-- The people
---------------------------------------------------------------------
-- who is near enough to be seen jumping, twice a second
function Grounds:gather(eye)
	local list = {}
	for kind, tag in pairs(self.Tags) do
		for _, m in ipairs(CollectionService:GetTagged(tag)) do
			local q = self.places[m]
			if not q then
				local first = m:FindFirstChildWhichIsA("BasePart")
				if first then
					local at = self:home(first).Position
					q = { at = at, power = m:GetAttribute("Brinca") or 0.4, phase = (at.X * 0.37 + at.Z * 0.61) % 1, kind = kind, rest = true }
					self.places[m] = q
				end
			end
			if q then
				local d = (q.at - eye).Magnitude
				if d < PEOPLE then table.insert(list, { model = m, q = q, away = d }) end
			end
		end
	end
	table.sort(list, function(a, b) return a.away < b.away end)
	for i = #list, MOST + 1, -1 do list[i] = nil end
	local stays = {}
	for _, one in ipairs(list) do stays[one.model] = true end
	-- whoever is not looked at any more stands still again
	for _, one in ipairs(self.people) do if not stays[one.model] and not one.q.rest then self:settle(one) end end
	self.people = list
end
function Grounds:settle(one)
	one.q.rest = true
	for _, p in ipairs(one.model:GetChildren()) do
		if p:IsA("BasePart") and self.homes[p] then p.CFrame = self.homes[p] end
	end
end

function Grounds:crowd(dt, lead)
	self.phase += dt
	local parts, cframes = {}, {}
	for _, one in ipairs(self.people) do
		local q = one.q
		local lift, sway
		if q.kind == "banda" then
			-- on the beat
			lift, sway = 0.13 * abs(sin((self.phase * 2.1 + q.phase * 0.2) * pi)), 0.07 * sin(self.phase * 2.1 * pi + q.phase * 6)
		else
			-- the horses come closer: the loudest right next to them
			local near = lead and max(0, 1 - abs(q.at.X - lead) / 95) or 0
			local level = clamp(self.heat * 0.6 + near * 0.9, 0, 1.15)
			if level < 0.07 then
				if not q.rest then self:settle(one) end
				continue
			end
			local rate = 1.7 + 0.5 * q.phase
			lift = q.power * level * 0.95 * abs(sin((self.phase * rate + q.phase * 3) * pi))
			sway = (0.05 + 0.05 * level) * sin(self.phase * rate * 2.3 + q.phase * 9)
		end
		q.rest = false
		for _, p in ipairs(one.model:GetChildren()) do
			if p:IsA("BasePart") then
				local home = self:home(p)
				local pivot = q.pivot
				if not pivot then
					pivot = CFrame.new(q.at.X, q.at.Y - 2, q.at.Z)
					q.pivot = pivot
				end
				table.insert(parts, p)
				table.insert(cframes, pivot * CFrame.new(0, lift, 0) * CFrame.Angles(0, sway, sway * 0.4) * pivot:Inverse() * home)
			end
		end
	end
	if #parts > 0 then Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged) end
end

---------------------------------------------------------------------
-- The boards
---------------------------------------------------------------------
local function write(what, label, text, color)
	for _, p in ipairs(CollectionService:GetTagged("CarrilTablero")) do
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
function Grounds:next(rival, won)
	self.rival, self.won = rival, won or {}
	self:boards()
	if self.walker then
		self.walker:destroy()
		self.walker = nil
	end
end
local WHITE, GOLD, DIM = Color3.new(1, 1, 1), Color3.fromRGB(255, 214, 80), Color3.fromRGB(120, 230, 140)
function Grounds:boards()
	local r = self.rival
	if not r then return end
	local done = self.won[r.id]
	write("retador", "Nombre", string.upper(r.name))
	write("retador", "Jinete", "MONTA: " .. string.upper(r.rider))
	write("retador", "Tiempo", Carril.clock(r.time) .. (done and " · YA LE GANASTE" or " · $" .. r.prize))
	for i, q in ipairs(Carril.RIVALS) do
		local name = i == r.n and r.name or q.star and "LA ESTRELLA" or q.name
		local beat = self.won[q.id]
		write("retadores", "Fila" .. i, string.format("%d · %s · %.1f s%s", i, string.upper(name), q.time, beat and " ✓" or ""), beat and DIM or i == r.n and GOLD or WHITE)
	end
end

---------------------------------------------------------------------
-- The next one walks around the paddock
---------------------------------------------------------------------
local function ring(way) -- counterclockwise seen from above: two half circles and two straights
	local x1, x2, z, r = Carril.PADDOCK[1], Carril.PADDOCK[2], Carril.PADDOCK[3], Carril.PADDOCK[4]
	local straight, half = x2 - x1, pi * r
	way %= 2 * (straight + half)
	if way < straight then return x1 + way, z + r, Vector3.new(1, 0, 0), 0 end
	way -= straight
	if way < half then
		local a = pi / 2 - way / r
		return x2 + r * math.cos(a), z + r * sin(a), Vector3.new(sin(a), 0, -math.cos(a)), 1
	end
	way -= half
	if way < straight then return x2 - way, z - r, Vector3.new(-1, 0, 0), 0 end
	way -= straight
	local a = -pi / 2 - way / r
	return x1 + r * math.cos(a), z + r * sin(a), Vector3.new(sin(a), 0, -math.cos(a)), 1
end
Grounds.ring = ring
local PACE = 4.4 -- studs/s: a walk
function Grounds:paddock(dt, eye, busy)
	local r = self.rival
	local there = r ~= nil and not busy and (eye - Vector3.new(144, 4, Carril.PADDOCK[3])).Magnitude < 190
	if not there then
		if self.walker then
			self.walker:destroy()
			self.walker = nil
		end
		return
	end
	if not self.walker then
		self.walker = Rival.new(r, nil)
		if not self.walker then self.rival = nil return end
	end
	self.walk += PACE * dt
	local x, z, look, turning = ring(self.walk)
	self.walker:move(dt, x, z, look, { speed = PACE, spur = 0, steer = 0.18 * turning, floor = 0.16 })
end

---------------------------------------------------------------------
-- The band plays one song after the other, with a pause
---------------------------------------------------------------------
function Grounds:music(dt, eye)
	local v = self:voices()
	local near = (eye - v.stage.Position).Magnitude < 190
	local one = self.song and v.songs[self.song]
	if not near then
		if one and one.sound.Playing then one:stop(1) end
		return
	end
	if one and one.sound.Playing then return end
	self.tune -= dt
	if self.tune > 0 then return end
	self.tune = Noise.PAUSE
	self.song = (self.song or math.random(1, #Noise.SONGS)) % #Noise.SONGS + 1
	local q = Noise.SONGS[self.song]
	v.songs[self.song] = v.songs[self.song] or Noise.at(v.stage, { q[1], q[2], q[3], q[4], 20, 170 })
	v.songs[self.song]:play()
end

---------------------------------------------------------------------
function Grounds:far()
	-- somewhere else in the city
	if not self.awake then return end
	self.awake = false
	-- everything stands again where the map has it. Parts come and go while one is far away, so nothing of them is kept
	for p, home in pairs(self.homes) do if p.Parent then p.CFrame = home end end
	for m in pairs(self.doors) do
		local leaf = m:FindFirstChild("Hoja")
		if leaf then leaf.CanCollide = true end
	end
	self.homes, self.doors, self.places, self.people, self.lit = {}, {}, {}, {}, nil
	if self.noise then
		for _, name in ipairs({ "murmur", "roar" }) do self.noise[name]:set(0) end
		for _, one in pairs(self.noise.songs) do one:stop(0.5) end
	end
	if self.walker then
		self.walker:destroy()
		self.walker = nil
	end
end

function Grounds:update(dt, s)
	local camera = Workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	if not eye or not (eye.X > BOX[1] and eye.X < BOX[2] and eye.Z > BOX[3] and eye.Z < BOX[4]) then return self:far() end
	self.awake = true
	local g = s.gate
	local running = g.s == "corre"

	self.look += dt
	local fresh = self.look > 0.5
	if fresh then
		self.look = 0
		self:gather(eye)
		self:boards()
	end
	self:gates(dt, s, fresh)

	-- how excited they are
	local goal = running and 0.45 or g.s == "listos" and 0.16 or g.s == "espera" and 0.08 or 0
	self.heat = self.heat > goal and max(goal, self.heat - dt * (self.heat > 0.9 and 0.16 or 0.3)) or ease(self.heat, goal, 3, dt)
	self.step += dt
	if self.step > 0.03 then
		self:crowd(self.step, running and s.lead or nil)
		self.step = 0
	end

	-- the fires
	self.flame += dt
	if self.flame > 0.1 then
		self.flame = 0
		self.tick = (self.tick or 0) + 1
		for i, p in ipairs(CollectionService:GetTagged("CarrilLumbre")) do
			local h = self:home(p)
			if (h.Position - eye).Magnitude < 130 then
				p.CFrame = h * CFrame.Angles(0, self.tick * 0.9 + i, 0) + Vector3.new(0, 0.22 * sin(self.tick * 1.7 + i * 2), 0)
				local l = p:FindFirstChildWhichIsA("Light")
				if l then l.Brightness = 1.3 + 0.7 * math.random() end
			end
		end
	end

	-- the clock on the towers, while they run
	self.clockAt += dt
	if running and s.clock and self.clockAt > 0.1 then
		self.clockAt = 0
		local text = string.format("%.1f", s.clock)
		write("todo", "Reloj", text)
		write("reloj", "Reloj", text)
	end

	-- what one hears of the people: they are all along the track, so the sound goes along with whoever listens
	local v = self:voices()
	local x = clamp(eye.X, CROWD[1], CROWD[2])
	if abs(v.crowd.Position.X - x) > 6 then v.crowd.Position = Vector3.new(x, 8, Carril.RAIL[1] - 10) end
	local close = running and s.lead and clamp(1 - (s.lead - Carril.FINISH) / Carril.LONG, 0, 1) or 0
	self.loud = ease(self.loud or 0, running and 0.3 + 0.7 * close * close or 0, running and 1.5 or 0.7, dt)
	v.roar:set(self.loud)
	v.murmur:set(0.55 + 0.45 * min(1, self.heat * 2))
	self.yellAt -= dt * (running and 3.2 or self.heat > 0.6 and 5 or self.heat > 0.05 and 1.6 or 1)
	if self.yellAt < 0 then
		self.yellAt = 5 + 6 * math.random()
		self:yell(running and 0.9 or self.heat > 0.6 and 1 or 0.55)
	end
	self:music(dt, eye)
	self:paddock(dt, eye, g.r ~= nil and self.rival ~= nil and g.r.id == self.rival.n)
end

return Grounds
