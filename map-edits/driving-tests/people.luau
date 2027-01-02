-- Everybody on the map moves (src/shared/Gente): what they do for minutes, without Roblox.
--   people.sh <place.rbxl>                            everything at once (about half a minute), "RESULT: OK" in every part
--   lune run people.luau <place.rbxl> [what]         a place with the people of edit 020. what = a role | 2/5 (the second fifth of the people) | rides
-- 1. every person alone, calm, while a race goes by and when it is over: no broken number, nothing flies away, no hand inside the body,
--    nobody sinks into the ground, no joint jumps
-- 2. whoever walks: the foot that stands does not slide, and after a while they are where the other phones have them too
-- 3. a ride past everybody: how many parts are moved in one frame, how long it takes
local fs, luau, process, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/roblox")
local root = fs.isFile("src/shared/Gente/Gente.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local what = process.args[2] or ""
local share, shares = string.match(what, "^(%d+)/(%d+)$")
share, shares = tonumber(share), tonumber(shares)
local only = not share and what ~= "" and what or nil
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end return ok end

-- the people of the file as plain tables (in Lune the same part is another thing each time one asks for it)
local place = roblox.deserializePlace(fs.readFile(process.args[1]))
local World = { moved = 0 }
function World:BulkMoveTo(parts, cframes) for i, p in parts do p.CFrame = cframes[i] end World.moved += #parts end
local people = {}
local Part = {} Part.__index = function(p, k) if k == "Position" then return rawget(p, "CFrame").Position end return Part[k] end
function Part:IsA(c) return c == "BasePart" end
local Model = {} Model.__index = Model
function Model:GetAttribute(k) return self.at[k] end
function Model:GetChildren() return self.list end
function Model:FindFirstChild(n) for _, p in self.list do if p.Name == n then return p end end return nil end
function Model:FindFirstChildWhichIsA() return self.list[1] end
function Model:IsDescendantOf() return true end
for _, d in place:GetService("Workspace"):GetDescendants() do
	if d.ClassName == "Model" and d:HasTag("Gente") then
		local m = setmetatable({ Name = d.Name, Parent = World, at = d:GetAttributes(), list = {}, full = d:GetFullName() }, Model)
		for _, p in d:GetChildren() do table.insert(m.list, setmetatable({ Name = p.Name, CFrame = p.CFrame, home = p.CFrame, PivotOffset = p.PivotOffset, Size = p.Size, Parent = m }, Part)) end
		table.insert(people, m)
	end
end
print(#people .. " people in the file")
check(#people > 500, "too few people")

local function load(path, env) return luau.load(fs.readFile(root .. path), { debugName = path, environment = env })() end
local base = { Vector3 = V3, CFrame = CF, Enum = { BulkMoveMode = { FireCFrameChanged = 1 } } }
local Cuerpo = load("src/shared/Gente/Cuerpo.luau", base)
local Gestos = load("src/shared/Gente/Gestos.luau", base)
local env = table.clone(base)
env.script = { Parent = { Cuerpo = Cuerpo, Gestos = Gestos } }
env.require = function(x) return x end
env.game = { GetService = function(_, n) return n == "Workspace" and World or { GetTagged = function() return people end } end }
local Gente = load("src/shared/Gente/Gente.luau", env)

local function fine(v) return v == v and math.abs(v) < 1e6 end
---------------------------------------------------------------------
-- 1. each one alone
---------------------------------------------------------------------
local done, inside, jumps, seen, roles = 0, {}, {}, {}, {}
local function look(m, seed)
	local b = Cuerpo.new(m)
	if not check(b, "no body: " .. m.full) then return end
	local role = m.at.Papel
	check(Gestos.ROLES[role], "nobody knows the role " .. tostring(role) .. " of " .. m.full)
	if m.at.Trae then check(m:FindFirstChild("CosaD"), "nothing in the hand of " .. m.full) end
	roles[role] = (roles[role] or 0) + 1
	local p = Gestos.person(b, role, seed)
	local feet = b.base.Position
	local lead = V3.new(0, 3, 0)
	local c = { now = seed % 1000, heat = 0, near = 0, me = V3.new(0, -500, 0), away = 999, focus = (b.base * CF.new(6, 3, -40)).Position, song = m.at.Lugar and 2 or nil }
	local dt, reach = 1 / 15, 3.2 * b.size
	local hands = {}
	for step = 1, roles[role] > 6 and 450 or 1800 do -- the first of each role for two minutes, the others for 30 seconds
		c.now += dt
		local t = step * dt % 60
		if t < 25 then c.heat, c.near, c.lead = 0, 0, nil elseif t < 45 then
			c.heat = math.min(1, (t - 25) / 6)
			lead = (b.base * CF.new(120 - (t - 30) * 30, 2, -24)).Position
			c.lead, c.near = lead, math.max(0, 1 - math.abs(t - 34) / 4)
		else c.heat, c.near, c.lead = 0.4, 0, nil end
		c.pose, c.call = math.floor(t / 4) % 5 + 1, t > 50 and 1 or 0
		if t > 52 then c.me, c.away = (b.base * CF.new(1, 2, -6)).Position, 6 else c.me, c.away = V3.new(0, -500, 0), 999 end
		if p.body.legs and role == "camina" then p.way_ = (p.way_ or 0) + 3 * dt p.pace = 3 c.goes = true end
		Gestos.think(p, c)
		Gestos.act(p, dt, c)
		b:step(dt)
		local parts, cframes = {}, {}
		b:write(parts, cframes)
		done += 1
		seen[p.name] = (seen[p.name] or 0) + 1
		for i, q in parts do
			local at = cframes[i]
			local x, y, z = at.X, at.Y, at.Z
			if not (fine(x) and fine(y) and fine(z) and fine(at.LookVector.X) and math.abs(at.LookVector.Magnitude - 1) < 1e-3) then check(false, "broken: " .. q.Name .. " of " .. m.full .. " doing " .. p.name) return end
			local far = (at.Position - feet - V3.new(0, 2.6 * b.size, 0)).Magnitude
			if far > reach + b.lift + 1.6 then check(false, string.format("%s of %s is %.1f away (%s)", q.Name, m.full, far, p.name)) return end
		end
		-- the hands: not inside the chest or the head, no jumps
		for _, side in { 1, -1 } do
			local u, f = side > 0 and b.uR or b.uL, side > 0 and b.fR or b.fL
			local s = b.shoulder
			local h = V3.new(s.X * side, s.Y, s.Z) + u.Unit * b.upper + f.Unit * 1.03 * b.size
			local z = b.size
			if h.Y > 0.1 * z and h.Y < 1.3 * z and math.abs(h.X) < 0.40 * z * b.slim and math.abs(h.Z) < 0.24 * z then inside[p.name] = (inside[p.name] or 0) + 1 end
			local head = h - b.neck
			if (head - V3.new(0, 0.42 * z, -0.02)).Magnitude < 0.40 * z then inside[p.name .. " (head)"] = (inside[p.name .. " (head)"] or 0) + 1 end
			if hands[side] then
				local v = (h - hands[side]).Magnitude / dt
				if v > 22 * z then jumps[p.name] = math.max(jumps[p.name] or 0, v) end
			end
			hands[side] = h
		end
	end
end
for i, m in people do if (not only or m.at.Papel == only) and (not share or i % shares == share - 1) then look(m, i * 7919) end end
local names = {}
for k, n in seen do table.insert(names, { k, n }) end
table.sort(names, function(a, b) return a[2] > b[2] end)
local line = {}
for _, q in names do table.insert(line, string.format("%s %d%%", q[1], math.ceil(100 * q[2] / done))) end
if done > 0 then print(string.format("1. %d looks; what they did: %s", done, table.concat(line, ", "))) end
for k, n in inside do
	local all = seen[string.gsub(k, " %(head%)", "")] or 1
	print(string.format("   a hand inside the body during %-20s %.1f %%", k, 100 * n / all / 2))
	check(n / all / 2 < 0.06, "hands inside the body: " .. k)
end
for k, v in jumps do print(string.format("   a fast hand during %-14s %.0f studs/s", k, v)) check(v < 50, "a hand jumps: " .. k) end

---------------------------------------------------------------------
-- 2. those who walk
---------------------------------------------------------------------
if only == "rides" then
	local walkers, worst = 0, 0
	for _, m in people do
		if not m.at.Ruta then continue end
		walkers += 1
		local ways = Gente.route(m.at.Ruta, m.at.Paso)
		local one, other = Gente.walk(ways, 86000.5), Gente.walk(ways, 86000.5 + ways.time * 3)
		check((one - other).Magnitude < 1e-3, "not the same on two phones: " .. m.full)
		local b = Cuerpo.new(m)
		local p = Gestos.person(b, "camina", walkers)
		p.route, p.pace, p.at, p.floor, p.id = ways, m.at.Paso, b.base.Position, b.base.Position.Y, 1
		local g = setmetatable({}, Gente)
		local c, dt = { now = 500, heat = 0, near = 0, me = V3.new(0, -500, 0), away = 999 }, 1 / 60
		local old, slide, count, low = {}, 0, 0, math.huge
		for step = 1, 60 * 60 do
			c.now += dt
			g.walks(g, p, dt, c)
			Gestos.think(p, c) Gestos.act(p, dt, c) b:step(dt)
			local parts, cframes = {}, {}
			b:write(parts, cframes)
			for i, q in parts do
				if q.Name == "BotaD" or q.Name == "BotaI" then
					local at = (cframes[i] * q.PivotOffset).Position
					local h = at.Y - b.base.Y - 0.34 * b.size
					low = math.min(low, h)
					if old[q.Name] and h < 0.02 and old[q.Name][2] < 0.02 and p.pace > 0 and step > 120 then
						slide += (at - old[q.Name][1]).Magnitude / dt count += 1
					end
					old[q.Name] = { at, h }
				end
			end
		end
		worst = math.max(worst, slide / math.max(count, 1))
		check(low > -0.05, string.format("a foot %.2f in the ground: %s", -low, m.full))
		check(slide / math.max(count, 1) < 0.9, string.format("feet slide with %.1f studs/s: %s (%s)", slide / math.max(count, 1), m.full, m.Name))
		for _, q in m.list do q.CFrame = q.home end
	end
	print(string.format("2. %d walk; a foot on the ground slides %.2f studs/s at most", walkers, worst))
	check(walkers >= 8, "too few walk")

	---------------------------------------------------------------------
	-- 3. past everybody
	---------------------------------------------------------------------
	for _, ride in {
		{ "along the strip at 100", V3.new(456, 6, 480), V3.new(place:GetService("Workspace").Map:GetAttribute("ArranconesLargo") and 1256 or 980, 6, 480), 100, "pista" },
		{ "standing at the line", V3.new(470, 7, 486), V3.new(471, 7, 486), 0.1, "pista" },
		{ "in the food court", V3.new(560, 6, 522), V3.new(660, 6, 522), 12, "pista" },
		{ "along the horse track", V3.new(817, 7, 666), V3.new(214, 7, 666), 48, "carril" },
		{ "the plaza of the horses", V3.new(300, 6, 600), V3.new(200, 6, 600), 12, "carril" },
		{ "over the border", V3.new(-200, 6, 10), V3.new(200, 6, 10), 40, nil },
	} do
		local g = Gente.new()
		local way = ride[3] - ride[2]
		local time = math.min(way.Magnitude / ride[4], 12)
		local now, t, dt = 4000, 0, 1 / 60
		local most, sum, frames, crowd, load = 0, 0, 0, 0, 1
		local clock = os.clock()
		local slowest = 0
		while t < time do
			t += dt now += dt
			local eye = ride[2] + way.Unit * ride[4] * t
			if ride[5] then Gente.mood(ride[5], { heat = 1, lead = eye + way.Unit * 20, song = 2, track = { z = eye.Z, from = math.min(ride[2].X, ride[3].X), to = math.max(ride[2].X, ride[3].X) } }) end
			local a = os.clock()
			g:update(dt, now, eye, way.Unit, nil)
			local one = os.clock() - a
			if frames > 2 then slowest = math.max(slowest, one) end
			most = math.max(most, g.moved) sum += g.moved crowd = math.max(crowd, g.count) load = math.max(load, g.load)
			frames += 1
		end
		if ride[5] then Gente.mood(ride[5], nil) end
		print(string.format("3. %-26s %4d parts in a frame (at most %d), %3d people at most, %.2f ms a frame on average here, slowest %.2f, near %d, load %.2f", ride[1], sum / frames, most, crowd, (os.clock() - clock) / frames * 1000, slowest * 1000, #g.near, load))
		check(most <= 1020, "too many parts in one frame")
	end
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
