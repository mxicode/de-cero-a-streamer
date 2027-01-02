-- Does a rival of the house drive through anything on its way to the line, people too? And does anybody stand where the players
-- drive in, into each lane, back and out? (People and decoration can't be found with the searches of the game itself, they are
-- left out there on purpose; cloud/strip.luau WHAT=walls and cloud/hidden_track.luau look at the rest.)
--   lune run clear_way.luau <place.rbxl>         a downloaded place with the strip of edit 019 -> "RESULT: OK"
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Arrancones.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local function load(path, env) return luau.load(fs.readFile(root .. path), { debugName = path, environment = env })() end
local A = load("src/shared/Arrancones.luau", nil)
local nothing = setmetatable({}, { __index = function() return function() end end })
local spot = { Parent = { Parent = { Arrancones = "A", Carrera = { Pace = "Pace" } }, Car = "Car" } }
local House = load("src/shared/Arranque/House.luau", { game = { GetService = function() return nothing end }, script = spot, Vector3 = V3, CFrame = CF,
	require = function(what) return what == "A" and A or { Folder = "ArranconesCarrera" } end })

local game = roblox.deserializePlace(fs.readFile(process.args[1]))
-- everything between the way in and the braking zone that is higher than a curb
local X1, X2, Z1, Z2 = 190, A.STOP + 60, 375, 520
local list = {}
local function gather(at)
	for _, p in at:GetChildren() do
		if p:IsA("BasePart") and p.ClassName ~= "Terrain" and p.Transparency < 0.95 then
			local cf, h = p.CFrame, p.Size / 2
			local r, u, b = cf.RightVector, cf.UpVector, cf.LookVector
			local ex = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(b.X) * h.Z
			local ey = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(b.Y) * h.Z
			local ez = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(b.Z) * h.Z
			if cf.X + ex > X1 and cf.X - ex < X2 and cf.Z + ez > Z1 and cf.Z - ez < Z2 and cf.Y + ey > 0.75 and cf.Y - ey < 4.6 then table.insert(list, { p = p, cf = cf, h = h, ex = ex, ez = ez, x = cf.X, z = cf.Z }) end
		end
		gather(p)
	end
end
gather(game:GetService("Workspace"))
print(#list .. " parts near the lanes that are higher than a curb")

-- two rectangles seen from above: the car and the part's own box (as wide as it is from above)
local function apart(x, z, look, long, wide, q)
	local dx, dz = q.x - x, q.z - z
	local side = V3.new(-look.Z, 0, look.X)
	local along, across = math.abs(dx * look.X + dz * look.Z), math.abs(dx * side.X + dz * side.Z)
	local a = math.abs(look.X) * q.ex + math.abs(look.Z) * q.ez
	local b = math.abs(side.X) * q.ex + math.abs(side.Z) * q.ez
	if along > long + a or across > wide + b then return true end
	local ex, ez = math.abs(look.X) * long + math.abs(side.X) * wide, math.abs(look.Z) * long + math.abs(side.Z) * wide
	return math.abs(dx) > ex + q.ex or math.abs(dz) > ez + q.ez
end
local bad = 0
local used = {}
for lane = 1, 4 do used[A.beside(lane)] = true end
for n, r in A.RIVALS do
	local data = A.CARS[r.car]
	local half = (data.front + (data.back or data.front)) / 2
	local seen = {}
	for lane in used do
		local function at(x, z, look)
			local mx, mz = x + look.X * (data.front - half), z + look.Z * (data.front - half)
			for _, q in list do
				if math.abs(q.x - mx) < 16 + q.ex and math.abs(q.z - mz) < 16 + q.ez and not apart(mx, mz, look, half, 3.1, q) then seen[q.p:GetFullName()] = (seen[q.p:GetFullName()] or 0) + 1 end
			end
		end
		for i = 0, math.ceil(House.READY / 0.03) do
			local x, z, look = House.come(data, r.star, r.go.smoke, lane, i * 0.03)
			at(x, z, look)
		end
		for x = A.START, A.STOP, 4 do at(x, A.LANES[lane], V3.new(1, 0, 0)) end
	end
	local names = {}
	for name, c in seen do table.insert(names, string.match(name, "([^%.]+%.[^%.]+%.[^%.]+)$") .. " x" .. c) end
	table.sort(names)
	if #names > 0 then bad += 1 end
	print((#names == 0 and "   ok  " or "   PROBLEM: ") .. r.name .. (#names == 0 and ": its way is free" or " drives through " .. table.concat(names, ", ")))
end
-- the players' ways, for a car as wide as the widest
local function arc(cx, cz, r, a0, a1)
	local t = {}
	for i = 0, 12 do local a = math.rad(a0 + (a1 - a0) * i / 12) table.insert(t, { cx + r * math.cos(a), cz + r * math.sin(a) }) end
	return t
end
local function join(...) local t = {} for _, l in { ... } do for _, p in l do table.insert(t, p) end end return t end
local E = A.SAND - 1160 -- (the strip was shorter until edit 021)
local WAYS = {
	{ "in from the city", join({ { 200, 405 }, { 320, 405 }, { 366, 384 }, { 396, 384 } }, arc(400, 408, 24, -90, 0), { { 425, 440 } }) },
	{ "back to the start", { { 1100 + E, 472 }, { 1132 + E, 470 }, { 1148 + E, 456 }, { 1151 + E, 426 }, { 1144 + E, 409 }, { 1126 + E, 403 }, { 560, 403 }, { 480, 435 }, { 452, 435 } } },
	{ "out to the city", join({ { 520, 419 }, { 480, 435 }, { 446, 435 } }, arc(445, 415, 20, 90, 180), { { 425, 404 } }, arc(405, 404, 20, 0, -90), { { 366, 384 }, { 200, 384 } }) },
}
for lane, z in A.LANES do table.insert(WAYS, { "into lane " .. lane, { { 424, 414 }, { 425, math.max(z - 16, 424) }, { 430, z - 5 }, { 442, z }, { 470, z }, { A.STOP, z } } }) end
for _, w in WAYS do
	local seen = {}
	for i = 2, #w[2] do
		local p, q = w[2][i - 1], w[2][i]
		local d = V3.new(q[1] - p[1], 0, q[2] - p[2])
		local long = d.Magnitude
		if long < 0.01 then continue end
		d = d.Unit
		for s = 0, long, 1.5 do
			local x, z = p[1] + d.X * s, p[2] + d.Z * s
			for _, k in list do
				if math.abs(k.x - x) < 12 + k.ex and math.abs(k.z - z) < 12 + k.ez and not apart(x, z, d, 5, 3.4, k) then seen[k.p:GetFullName()] = (seen[k.p:GetFullName()] or 0) + 1 end
			end
		end
	end
	local names = {}
	for name, c in seen do table.insert(names, string.match(name, "([^%.]+%.[^%.]+%.[^%.]+)$") .. " x" .. c) end
	table.sort(names)
	if #names > 0 then bad += 1 end
	print((#names == 0 and "   ok  " or "   PROBLEM: ") .. w[1] .. (#names == 0 and ": free" or " goes through " .. table.concat(names, ", ")))
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
