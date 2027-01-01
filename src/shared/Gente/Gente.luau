--[[
  DE CERO A STREAMER - Gente: everybody who stands around in the game moves (client; src/client/Gente uses it)
  Whoever has the CollectionService tag `Gente` (map-edits/020_people_move) gets a body with joints (Cuerpo) and something to do (Gestos).
  Everything happens on this phone only: the server knows nothing of it, and it costs nothing for whoever is far away or out of sight.

    local gente = Gente.new()
    gente:update(dt, now, eye, look, me)     every frame. now = the server's time, eye and look = of the camera, me = where I am, or nil
    Gente.mood(place, m)                     what goes on at a place (attribute `Lugar`): the races say it in every frame, nil = nothing.
        m = { heat = 0..1.25, lead = where the first one is (Vector3) or nil, track = { z = , from = , to = } (x), focus = or nil, song = beats per
        second or nil, pose = of La Chispa, call = 0 | 0.5 | 1 for El Bujías }

  Attributes of a person: Papel = its role, Lugar, Piezas = how many parts it has, Talla (children), Cuerpo (H, M, G), Sentado, Trae = what it
  holds, Sombrero, Ruta = "x,z;x,z,seconds to wait;..." for whoever walks, Paso = studs per second.
]]
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Cuerpo = require(script.Parent.Cuerpo)
local Gestos = require(script.Parent.Gestos)

local Gente = { Tag = "Gente" }
Gente.__index = Gente

local V3, CF = Vector3.new, CFrame.new
local max, min, abs, floor, clamp, atan2, pi = math.max, math.min, math.abs, math.floor, math.clamp, math.atan2, math.pi
-- how far from the camera, seconds between two steps
local BANDS = { { 45, 1 / 75 }, { 95, 1 / 30 }, { 160, 1 / 15 }, { 240, 1 / 8 } }
local FAR = BANDS[#BANDS][1]
-- parts in one second: as many as this phone can do without getting slower than SMOOTH frames a second
local LEAST, FIRST, MOST, SMOOTH = 9000, 25000, 60000, 45
local NEW = 5                             -- bodies made in one frame (a whole crowd at once would be a hiccup)
local WIDE = 0.38                         -- (cosine) what is further to the side than this nobody sees
local MATE = 4.8                          -- studs: who stands so near talks with each other
local NOTHING = { heat = 0 }

local moods = {}
function Gente.mood(place, m) moods[place] = m end

function Gente.new()
	return setmetatable({ all = {}, bases = {}, near = {}, queue = {}, look = 1, load = 1, most = FIRST, pace = 1 / 60, c = {}, count = 0, moved = 0 }, Gente)
end

---------------------------------------------------------------------
-- A walk: where somebody is at a certain moment is the same on every phone
---------------------------------------------------------------------
-- "x,z;x,z,wait;..." there and back again. If the last point is the first one it goes round and round
function Gente.route(text, pace)
	local points = {}
	for part in string.gmatch(text, "[^;]+") do
		local x, z, wait = string.match(part, "^%s*([-%d.]+),([-%d.]+),?([%d.]*)")
		table.insert(points, { tonumber(x), tonumber(z), tonumber(wait) or 0 })
	end
	local round = #points > 2 and points[1][1] == points[#points][1] and points[1][2] == points[#points][2]
	if not round then for i = #points - 1, 1, -1 do table.insert(points, points[i]) end end
	local list, t, way = {}, 0, 0
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local d = V3(b[1] - a[1], 0, b[2] - a[2])
		local l = d.Magnitude
		table.insert(list, { t = t, from = V3(a[1], 0, a[2]), go = d.Unit, l = l, wait = b[3], way = way, yaw = atan2(-d.X, -d.Z) })
		t += l / pace + b[3]
		way += l
	end
	return { list = list, time = t, pace = pace }
end
-- position (y = 0), direction (yaw), how far it has walked, does it walk
function Gente.walk(r, now)
	local t = now % r.time
	local s = r.list[#r.list]
	for i = 2, #r.list do if r.list[i].t > t then s = r.list[i - 1] break end end
	local d = (t - s.t) * r.pace
	if d >= s.l then return s.from + s.go * s.l, s.yaw, s.way + s.l, false end
	return s.from + s.go * d, s.yaw, s.way + d, true
end

---------------------------------------------------------------------
-- Who is there
---------------------------------------------------------------------
function Gente:person(m)
	local body = Cuerpo.new(m, self.bases[m])
	if not body then return nil end
	self.bases[m] = self.bases[m] or body.base
	local at = body.base.Position
	local id = floor(at.X * 7.31) * 131 + floor(at.Z * 7.31) * 7 + floor(at.Y * 3)
	local p = Gestos.person(body, m:GetAttribute("Papel"), id * 48271)
	p.at, p.id, p.acc, p.every, p.thinkAt, p.model = at, id, 0, 0, 0, m
	p.head = V3(0, body.waist.Y + body.neck.Y, 0)
	local way = m:GetAttribute("Ruta")
	if way then
		p.pace = m:GetAttribute("Paso") or 3.4
		p.route = Gente.route(way, p.pace)
		p.floor = at.Y
		p.tray = m:FindFirstChild("Cosa") ~= nil
	end
	return p
end
-- who stands beside it
local function mate(p, list)
	local best, far
	for _, q in ipairs(list) do
		if q ~= p and not q.route and q.mood == p.mood then
			local d = (q.at - p.at).Magnitude
			if d < MATE and (not best or d < far) then best, far = q, d end
		end
	end
	p.mate = best
	if best then
		p.mateSide = p.body.base:PointToObjectSpace(best.at).X >= 0 and 1 or -1
		p.pair = ((p.id + best.id) * 0.61803) % 1
	end
end
local function nearer(a, b) return a.away < b.away end
-- twice a second: who is near enough to be seen moving
function Gente:gather(eye)
	local list, queue, stays = {}, {}, {}
	for _, m in ipairs(CollectionService:GetTagged(Gente.Tag)) do
		local p = self.all[m]
		local at = p and p.at
		if not at then
			local base = self.bases[m]
			if base then at = base.Position else
				local part = m:FindFirstChildWhichIsA("BasePart")
				at = part and part.Position
			end
		end
		local d = at and (at - eye).Magnitude or FAR
		if d < FAR and m:IsDescendantOf(Workspace) then
			if p and not p.body:whole() then p = nil end
			if p then
				p.away = d
				stays[p] = true
				table.insert(list, p)
			else table.insert(queue, { m = m, away = d }) end
		end
	end
	table.sort(list, nearer)
	table.sort(queue, nearer)
	-- whoever is not looked at any more keeps still, but not in the middle of a jump
	local parts, cframes = {}, {}
	for _, p in ipairs(self.near) do
		if not stays[p] then
			local b = p.body
			if b.lift ~= 0 and b:whole() then
				b.lift, b.o.lift, b.dirty = 0, 0, true
				b:write(parts, cframes)
			end
			if self.all[p.model] == p then self.all[p.model] = nil end -- (made anew when somebody comes again)
		end
	end
	if #parts > 0 then Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged) end
	self.near, self.queue, self.next = list, queue, 1
	for _, p in ipairs(list) do if p.mate and not stays[p.mate] then mate(p, list) end end
	for m in pairs(self.bases) do if m.Parent == nil then self.bases[m], self.all[m] = nil, nil end end
end
-- a few new ones in every frame, the nearest first
function Gente:arrive()
	for _ = 1, NEW do
		local q = self.queue[self.next]
		if not q then return end
		self.next += 1
		local p = q.m.Parent and not self.all[q.m] and self:person(q.m)
		if p then
			p.away = q.away
			self.all[q.m] = p
			table.insert(self.near, p)
			if not p.route then
				mate(p, self.near)
				-- (and whoever stood there alone until now)
				local o = p.mate
				if o and not o.mate then mate(o, self.near) end
			end
		end
	end
end

---------------------------------------------------------------------
function Gente:update(dt, now, eye, look, me)
	self.look += dt
	if self.look > 0.5 then
		self.look = 0
		self:gather(eye)
	end
	self:arrive()
	-- how much this phone can do
	self.pace += (min(dt, 0.1) - self.pace) * 0.05
	if self.pace > 1 / SMOOTH then self.most = max(LEAST, self.most - 9000 * dt) elseif self.load > 1.02 and self.pace < 1.15 / 60 then self.most = min(MOST, self.most + 5000 * dt) end
	local most = self.most * min(dt, 1 / 30)
	local parts, cframes = {}, {}
	local c = self.c
	c.now = now % 86400
	c.me = me or eye
	local n = 0
	for _, p in ipairs(self.near) do
		p.acc = min(p.acc + dt, 0.4)
		local to = p.at - eye
		local d = to.Magnitude
		if d > 14 and to:Dot(look) < d * WIDE then continue end
		local every = BANDS[#BANDS][2]
		for _, b in ipairs(BANDS) do if d < b[1] then every = b[2] break end end
		if p.acc < every * self.load or #parts >= most then continue end
		local step = p.acc
		p.acc = 0
		n += 1

		local m = moods[p.mood] or NOTHING
		c.heat, c.lead, c.song, c.pose, c.call = m.heat or 0, m.lead, m.song, m.pose, m.call
		c.near = m.lead and max(0, 1 - abs(p.at.X - m.lead.X) / 95) or 0
		local tr = m.track
		c.focus = m.focus and (p.at - m.focus).Magnitude < 260 and m.focus or tr and V3(clamp(p.at.X, tr.from, tr.to), 4, tr.z) or nil
		c.away = me and (p.at - me).Magnitude or 999
		if p.route then self:walks(p, step, c) end
		if c.now >= p.thinkAt or p.thinkAt > c.now + 5 then
			p.thinkAt = c.now + 0.2
			Gestos.think(p, c)
		end
		Gestos.act(p, step, c)
		p.body:step(step)
		p.body:write(parts, cframes)
	end
	self.moved, self.count = #parts, n
	-- too much at once: everybody a little less often, until it fits again
	self.load = clamp(self.load * (#parts >= most and 1.15 or 0.99), 1, 4)
	if #parts > 0 then Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged) end
end
function Gente:walks(p, dt, c)
	local at, yaw, way, goes = Gente.walk(p.route, c.now + p.a * p.route.time)
	local b = p.body
	if p.yaw then
		local d = (yaw - p.yaw + pi) % (2 * pi) - pi
		p.yaw += d * (1 - math.exp(-7 * dt))
	else p.yaw = yaw end
	p.pace = goes and p.route.pace or 0
	p.way_ = way
	p.at = V3(at.X, p.floor, at.Z)
	b.base = CF(p.at) * CFrame.Angles(0, p.yaw, 0)
	b.dirty = true
	c.goes = goes
end

return Gente
