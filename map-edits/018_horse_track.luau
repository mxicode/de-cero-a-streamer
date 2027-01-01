--!native
--[[
  Edit 018: Carril Los Mochis with a track of 200 varas for horse races. See 018_horse_track/README.md.

    lune run map-edits/018_horse_track.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

  All measures of the track are in src/shared/Carril.luau (the scripts of the races read the same ones).
  018_horse_track/clear.luau    the old short track goes, the stands move to the new line, plants move onto the ridge
                  ridge.luau    the hills around it (terrain)
                  track.luau    ground, dirt, rails, poles every 50 varas
                  gate.luau     the starting gate
                  finish.luau   arch, judges, boards, winner's circle, painted walls, lamps
                  ranch.luau    the part at the street: avenue, paddock, stable with the rivals, band, tables
                  crowd.luau    pickups, people, what stands around
                  rival.luau    the horse of the house and its jockey, for the phones to copy (ReplicatedStorage)
                  build.sh      trucks, people and horses, shaped with python and joined in Roblox's cloud -> build/*.rbxm (first!)
  To undo: upload version 196 again (with the src/ of commit f412c9b).
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Terrain = require("./pipeline/terrain")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("Tiendas"), "this edit is for the map with the new stores")
assert(not map:GetAttribute("CarrilLargo"), "the long track is there already")
local K = require("./016_stores/kit")(roblox, map)
local rgb, CF = roblox.Color3.fromRGB, roblox.CFrame
local clock = os.clock()

local B = {
	Carril = require("../src/shared/Carril"), fs = fs, game = game,
	rgb = function(c) return rgb(c[1], c[2], c[3]) end,
	C = {
		earth = rgb(168, 136, 98), dirt = rgb(150, 112, 76), furrow = rgb(134, 98, 64), furrow2 = rgb(140, 104, 70), path = rgb(178, 148, 110), gravel = rgb(186, 176, 158),
		white = rgb(244, 244, 240), rail = rgb(240, 240, 238), green = rgb(20, 92, 56), red = rgb(196, 32, 34), yellow = rgb(250, 200, 30), blue = rgb(26, 78, 178),
		steel = rgb(150, 154, 160), floor = rgb(118, 120, 126), black = rgb(24, 24, 26), off = rgb(66, 18, 16), wood = rgb(112, 74, 44), wood2 = rgb(92, 60, 36),
		stone = rgb(206, 190, 160), lime = rgb(236, 232, 220), straw = rgb(214, 186, 110), straw2 = rgb(196, 166, 92), sheet = rgb(134, 138, 144), sheet2 = rgb(118, 116, 114),
		rust = rgb(142, 96, 70), hedge = rgb(52, 108, 50), gold = rgb(226, 180, 66),
	},
}
B.old = K.find("LosMochis_v4/15_Carril_Caballos")
K.near(B.old)
B.place = K.model(B.old, "Carril_Largo")

-- what build.sh made: one model per thing, feet or wheels at y = 0, looking to -z
local made = {}
for _, f in fs.readDir("map-edits/018_horse_track/build") do
	if string.match(f, "^%a+_%d%.rbxm$") then
		for _, m in roblox.deserializeModel(fs.readFile("map-edits/018_horse_track/build/" .. f))[1]:GetChildren() do made[m.Name] = m end
	end
end
-- puts one down: at = CFrame; colors = { name of the solid = Color3 }; solid = { width, height, length, middle x, y, z } what one bumps into
function B.thing(parent, what, at, colors, solid)
	local from = assert(made[what], "build.sh did not make " .. what)
	local pieces = from:GetChildren()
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
	if solid then
		K.part(m, "Cuerpo", roblox.Vector3.new(solid[1], solid[2], solid[3]), at * CF.new(solid[4] or 0, solid[5] or solid[2] / 2, solid[6] or 0), rgb(128, 128, 128), nil, { Transparency = 1, CastShadow = false, CanCollide = true })
	end
	return m ~= parent and m or first
end
-- x, z and the way it looks: 0 = north (-z), 90 = west, 180 = south, -90 = east; y = height of what it stands on
function B.at(x, z, turn, y) return CF.new(x, y or B.Carril.GROUND, z) * CF.Angles(0, math.rad(turn or 0), 0) end
-- always the same "chance", so the edit gives the same map every time
local seed = 7
function B.chance() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
function B.pick(list) return list[1 + math.floor(B.chance() * #list * 0.99999)] end

local t = Terrain.read(game)
B.ground = function() return 0 end
for _, name in { "clear", "ridge", "track", "gate", "finish", "ranch", "crowd", "rival" } do
	if fs.isFile("map-edits/018_horse_track/" .. name .. ".luau") then
		local n = #K.changes
		require("./018_horse_track/" .. name)(K, roblox, B, t)
		print(string.format("%-8s %4d things changed, removed or new", name, #K.changes - n))
	end
end
map:SetAttribute("CarrilLargo", 1)
t:write(game)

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
if process.args[4] then fs.writeFile(process.args[4], table.concat(t:lines(), "\n") .. "\n") end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2], string.format("%.1f s", os.clock() - clock))
