--!native
--[[
  Edit 019: Arrancones Los Mochis comes alive: crowd, pits with the rivals' cars, tower, start lights, barriers, lamps.
  See 019_arrancones/README.md.

    lune run map-edits/019_arrancones.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

  All measures of the strip are in src/shared/Arrancones.luau (the scripts of the races read the same ones).
  019_arrancones/helpers.luau   people, cars, trucks, tents, strings of bulbs
                 clear.luau     what goes (tents, floating lamps, the old start lights) and what moves behind the barriers
                 strip.luau     barriers with sponsors, start lights, La Chispa, photo cells, lamps, strings over the strip
                 tower.luau     the tower at the line, El Bujías, the winner's photo
                 pits.luau      the seven rivals with their cars and crews
                 stands.luau    benches, steps and people in the stands
                 crowd.luau     people behind the barriers, pickups, sonidero, food
                 finish.luau    flag, cameras, ambulance and tow truck behind the line
                 rock.luau      a shoulder of the ridge and a mound, so the pits can't be seen from the street (terrain)
                 rival.luau     what the phones copy: the rivals' cars, La Chispa's moves (ReplicatedStorage.ArranconesCarrera)
                 build.sh       cars, people and things, shaped with python and joined in Roblox's cloud -> build/*.rbxm (first!)
  Trucks, chairs, tires and some of the people come from 018_horse_track/build (its build.sh makes them).
  To undo: upload version 198 again (with the src/ of commit 20e0b2b).
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Terrain = require("./pipeline/terrain")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("CarrilLargo"), "this edit is for the map with the long horse track")
assert(not map:GetAttribute("ArranconesVivos"), "the strip has its crowd already")
local K = require("./016_stores/kit")(roblox, map)
local rgb, CF = roblox.Color3.fromRGB, roblox.CFrame
local clock = os.clock()

local B = {
	M = require("../src/shared/Arrancones"), fs = fs, game = game,
	rgb = function(c) return rgb(c[1], c[2], c[3]) end,
	C = {
		white = rgb(244, 244, 240), black = rgb(24, 24, 26), red = rgb(204, 30, 34), yellow = rgb(250, 200, 30), blue = rgb(26, 92, 200), green = rgb(22, 128, 66), orange = rgb(240, 120, 28),
		pink = rgb(236, 44, 140), cyan = rgb(30, 180, 214), violet = rgb(112, 52, 190), steel = rgb(150, 154, 160), concrete = rgb(206, 204, 198), dark = rgb(44, 46, 52), mat = rgb(52, 54, 60),
		wood = rgb(112, 74, 44), wood2 = rgb(92, 60, 36), earth = rgb(150, 120, 90), sheet = rgb(134, 138, 144), gold = rgb(226, 180, 66),
	},
}
B.old = K.find("LosMochis_v4/10_Arrancones")
K.near(B.old)
B.place = K.model(B.old, "Arrancones_Vivos")

-- what the two build.sh made: one model per thing, feet or wheels at y = 0, looking to -z
local made = {}
for _, dir in { "map-edits/018_horse_track/build/", "map-edits/019_arrancones/build/" } do
	for _, f in fs.readDir(dir) do
		if string.match(f, "^%a+_%d%.rbxm$") then
			for _, m in roblox.deserializeModel(fs.readFile(dir .. f))[1]:GetChildren() do
				assert(not made[m.Name], "twice: " .. m.Name)
				made[m.Name] = m
			end
		end
	end
end
function B.made(what) return assert(made[what], "build.sh did not make " .. what) end
-- what one can't walk through, wherever it stands
local BODY = {
	Herramienta = { 3.5, 4.9, 1.9 }, Motor = { 2.6, 4, 2.6 }, GruaMotor = { 2.4, 6.9, 6, 0, 3.45, -1 }, Plataforma = { 9.9, 2.7, 25.4, 0, 1.35, -0.2 }, Asador = { 5.2, 3.5, 2, 0.6, 1.75, 0 },
	Generador = { 3.5, 2.7, 1.9 }, Tambo = { 2.1, 3.5, 2.1 }, Llantas = { 2.7, 3.4, 2.7 }, Hielera = { 2.3, 1.5, 1.4 }, Bocina = { 2.6, 4.4, 2.3 },
}
-- puts one down: at = CFrame; colors = { name of the solid = Color3 }; solid = { width, height, length, middle x, y, z } what one bumps into
function B.thing(parent, what, at, colors, solid)
	solid = solid or BODY[what]
	local pieces = B.made(what):GetChildren()
	local m = (#pieces > 1 or solid) and K.model(parent, what) or parent
	local first
	for _, p in pieces do
		local q = p:Clone()
		q.CFrame = at * p.CFrame
		if #pieces == 1 then q.Name = what end
		if colors and colors[p.Name] then q.Color = colors[p.Name] end
		q.Parent = m
		K.touch(q, "new")
		first = first or q
	end
	if solid then B.solid(m, at, solid) end
	return m ~= parent and m or first
end
function B.solid(m, at, s)
	return K.part(m, "Cuerpo", roblox.Vector3.new(s[1], s[2], s[3]), at * CF.new(s[4] or 0, s[5] or s[2] / 2, s[6] or 0), rgb(128, 128, 128), nil, { Transparency = 1, CastShadow = false, CanCollide = true })
end
-- x, z and the way it looks: 0 = north (-z), 90 = west, 180 = south, -90 = east (where the race goes); y = height of what it stands on
function B.at(x, z, turn, y) return CF.new(x, y or 0, z) * CF.Angles(0, math.rad(turn or 0), 0) end
-- always the same "chance", so the edit gives the same map every time
local seed = 19
function B.chance() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
function B.pick(list) return list[1 + math.floor(B.chance() * #list * 0.99999)] end

require("./019_arrancones/helpers")(K, roblox, B)
local ground = Terrain.read(game)
for _, name in { "clear", "strip", "tower", "pits", "stands", "crowd", "finish", "rock", "rival" } do
	if fs.isFile("map-edits/019_arrancones/" .. name .. ".luau") then
		local n, parts = #K.changes, 0
		require("./019_arrancones/" .. name)(K, roblox, B, ground)
		for i = n + 1, #K.changes do if K.changes[i].what == "new" and K.changes[i].part:IsA("BasePart") then parts += 1 end end
		print(string.format("%-8s %4d things changed, removed or new (%d new parts)", name, #K.changes - n, parts))
	end
end
ground:write(game)
map:SetAttribute("ArranconesVivos", 1)

-- the list for verify.py: what | full name | place before | size before | place now | size now
local function three(v) return v and string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z) or "" end
local list, parts, gone = {}, 0, 0
for _, c in K.changes do
	local p, was = c.part, c.was
	local part = p:IsA("BasePart") and c.what ~= "removed"
	if p:IsA("BasePart") then if c.what == "new" then parts += 1 elseif c.what == "removed" then gone += 1 end end
	table.insert(list, table.concat({ c.what, was and was[1] or p:GetFullName(), three(was and was[2]), three(was and was[3]), three(part and p.CFrame.Position), three(part and p.Size), c.what ~= "removed" and p:GetFullName() or "" }, " | "))
end
print(string.format("parts: %d new, %d removed", parts, gone))
if process.args[3] then fs.writeFile(process.args[3], table.concat(list, "\n") .. "\n") end
if process.args[4] then fs.writeFile(process.args[4], table.concat(Terrain.read(game):lines(), "\n") .. "\n") end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2], string.format("%.1f s", os.clock() - clock))
