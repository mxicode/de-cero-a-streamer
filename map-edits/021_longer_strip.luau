--!native
--[[
  Edit 021: the drag strip is 800 studs long instead of 524 (Eze, 2027-01-01: "while racing it feels like a short race", then
  "Build 800 studs"). See 021_longer_strip/README.md.

    lune run map-edits/021_longer_strip.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

  The start stays where it is. Everything from the finish line on moves east, and a new stretch with its own crowd comes in between.
  All measures of the strip are in src/shared/Arrancones.luau (the scripts of the races read the same ones).
  021_longer_strip/land.luau      beach, sea, rock and the invisible walls at the end of the world
                   move.luau      what moves with the finish and with the end of the track, what gets longer
                   stretch.luau   the new stretch: barriers, strings over the strip, lamps, people, pickups, stand
                   rock.luau      the outline of the longer rock on the shore
  People, pickups, carts and lamps of the new stretch are copies of those of the first half, in another order and other colors.
  To undo: upload version 204 again (with the src/ of commit 71da1c7).
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Terrain = require("./pipeline/terrain")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("GenteViva"), "this edit is for the map where the people can move")
assert(not map:GetAttribute("ArranconesLargo"), "the strip is long already")
local K = require("./016_stores/kit")(roblox, map)
local rgb, CF, V3 = roblox.Color3.fromRGB, roblox.CFrame, roblox.Vector3.new
local clock = os.clock()

local B = {
	M = require("../src/shared/Arrancones"), game = game, map = map,
	FINISH = 276, -- the finish line and what belongs to it goes this far east
	FAR = 316,    -- the sand, the net and the turn into the return lane this far: 40 more studs to slow down
	CUT = 956,    -- from this x on things move (the bridge of the off-road track ends at 942 and stays)
	HIGH = 1232,  -- here the high walls begin again
	C = {
		white = rgb(244, 244, 240), black = rgb(24, 24, 26), red = rgb(204, 30, 34), yellow = rgb(250, 200, 30), blue = rgb(26, 92, 200), green = rgb(22, 128, 66), orange = rgb(240, 120, 28),
		pink = rgb(236, 44, 140), cyan = rgb(30, 180, 214), violet = rgb(112, 52, 190), steel = rgb(150, 154, 160), concrete = rgb(206, 204, 198), dark = rgb(44, 46, 52),
	},
}
assert(B.M.FINISH == 980 + B.FINISH and B.M.SAND == 1160 + B.FAR and B.M.START == 456, "other measures in src/shared/Arrancones.luau")
-- always the same "chance", so the edit gives the same map every time
local seed = 21
function B.chance() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
function B.pick(list) return list[1 + math.floor(B.chance() * #list * 0.99999)] end
for _ = 1, 8 do B.chance() end

-- an upright box gets new ends along x or z
function B.span(p, axis, from, to)
	local cf, s = p.CFrame, p.Size
	local c = cf.Position
	local right = math.abs(cf.RightVector[axis]) > 0.99
	assert(right or math.abs(cf.LookVector[axis]) > 0.99, "not upright: " .. p:GetFullName())
	K.touch(p, string.format("%s %g to %g", axis, from, to))
	p.Size = right and V3(to - from, s.Y, s.Z) or V3(s.X, s.Y, to - from)
	p.CFrame = cf - c + (axis == "X" and V3((from + to) / 2, c.Y, c.Z) or V3(c.X, c.Y, (from + to) / 2))
	return p
end
-- a copy of something, with everything in it. way = CFrame it is moved by
function B.copy(p, way, parent)
	local q = p:Clone()
	q.Parent = parent or p.Parent
	K.touch(q, "new")
	if q:IsA("BasePart") then q.CFrame = way * q.CFrame end
	for _, d in q:GetDescendants() do
		if d:IsA("BasePart") then d.CFrame = way * d.CFrame end
		if d:IsA("BasePart") or d:IsA("Model") then K.touch(d, "new") end
	end
	return q
end
-- left and right end of something along x
function B.ends(p)
	local low, high = math.huge, -math.huge
	local list = p:GetDescendants()
	table.insert(list, p)
	for _, d in list do
		if d:IsA("BasePart") then
			local cf, s = d.CFrame, d.Size
			local half = (math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z) / 2
			low, high = math.min(low, cf.X - half), math.max(high, cf.X + half)
		end
	end
	return low, high
end

local ground = Terrain.read(game)
B.Terrain = Terrain
for _, name in { "move", "land", "stretch" } do
	local n, parts = #K.changes, 0
	require("./021_longer_strip/" .. name)(K, roblox, B, ground)
	for i = n + 1, #K.changes do if K.changes[i].what == "new" and K.changes[i].part:IsA("BasePart") then parts += 1 end end
	print(string.format("%-8s %4d things changed, removed or new (%d new parts)", name, #K.changes - n, parts))
end
ground:write(game)
map:SetAttribute("ArranconesLargo", B.M.LONG)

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
