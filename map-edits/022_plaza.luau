--[[
  Edit 022: the plaza of Los Mochis, Plazuela 27 de Septiembre. What, why, measures and checks: 022_plaza/README.md
  lune run map-edits/022_plaza.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]
  Before: map-edits/022_plaza/forja/build.sh (the shapes) and map-edits/020_people_move/build.sh (the people)
]]
local fs, roblox, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
local args = process.args
assert(args[1] and args[2] and args[1] ~= args[2], "usage: lune run 022_plaza.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain.txt]")
local game = roblox.deserializePlace(fs.readFile(args[1]))
local map = game:GetService("Workspace").Map
assert(map:GetAttribute("ArranconesLargo") == 800, "edit 021 (the longer drag strip) has to be in the map")
assert(not map:GetAttribute("PlazaMochis"), "the plaza is in this map already")
local Terrain = require("./pipeline/terrain")
local K = require("./016_stores/kit")(roblox, map)
local X = { roblox = roblox, game = game, map = map, K = K, Plaza = require("../src/shared/Plaza"), ground = Terrain.read(game) }
-- always the same "chance", so the edit gives the same map every time
local seed = 22
X.D = {}
function X.D.chance() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
function X.D.pick(list) return list[1 + math.floor(X.D.chance() * #list * 0.99999)] end
for _ = 1, 8 do X.D.chance() end

-- small things: where (x, z, turn)
local pi = math.pi
X.BOLEROS = { { 616.5, 122.6, 0 } }
X.DOMINOS = { { 611, 186.5, 0.4 }, { 604, 194, 0.1 } }
X.FREE_STOOL = { false, true, false, true }
X.STONES = { { 716, 62.4, 0, "PLAZUELA 27 DE SEPTIEMBRE" }, { 624, 62.4, 0, "PLAZUELA 27 DE SEPTIEMBRE" } }
X.SIGNS = {
	{ "LosMochis_v4/13_Renta_OffRoad/Caseta/Letrero", "RENTA OFF-ROAD EL INGENIO", "RENTA OFF-ROAD DEL RÍO", 1 },
	{ "LosMochis_v4/13_Renta_OffRoad/LetreroAvenida", "RENTA · DUNAS →", "← RENTA · DUNAS", 1 },
	{ "LosMochis_v4/Calles/LetreroDunas", "← DUNAS EL INGENIO", "← PLAZUELA 27 DE SEPTIEMBRE", 1 },
}
for _, name in { "clear", "land", "moves", "streets", "shapes", "places", "people" } do
	if fs.isFile("map-edits/022_plaza/" .. name .. ".luau") then
		local n, t = #K.changes, os.clock()
		require("./022_plaza/" .. name)(X)
		print(string.format("%-8s %4d things changed, removed or new  %.1f s", name, #K.changes - n, os.clock() - t))
	end
end
X.ground:write(game)
map:SetAttribute("PlazaMochis", true)
-- the list for verify.py: what | full name | place before | size before | place now | size now | full name now
local function three(v) return v and string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z) or "" end
local list, parts, gone = {}, 0, 0
for _, c in K.changes do
	local p, was = c.part, c.was
	local part = p:IsA("BasePart") and c.what ~= "removed"
	if p:IsA("BasePart") then if c.what == "new" then parts += 1 elseif c.what == "removed" then gone += 1 end end
	table.insert(list, table.concat({ c.what, was and was[1] or p:GetFullName(), three(was and was[2]), three(was and was[3]), three(part and p.CFrame.Position), three(part and p.Size), c.what ~= "removed" and p:GetFullName() or "" }, " | "))
end
print(string.format("parts: %d new, %d removed", parts, gone))
if args[3] then fs.writeFile(args[3], table.concat(list, "\n") .. "\n") end
if args[4] then fs.writeFile(args[4], table.concat(Terrain.read(game):lines(), "\n") .. "\n") end
fs.writeFile(args[2], roblox.serializePlace(game))
print("saved " .. args[2])
