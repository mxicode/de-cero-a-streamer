--!native
--[[
  Edit 015: rock along the side of the drag strip again, so the clandestine track is hidden from the city, and the return
  lane works behind it. See 015_hidden_track/README.md.

    lune run map-edits/015_hidden_track.luau <in.rbxl> <out.rbxl> [changes.txt] [terrain_lines.txt]

  015_hidden_track/rock.luau    the shape of the rock (numbers only)
                   parts.luau   return lane, arch, signs, sidewalks, bushes
  To undo: upload version 189 again.
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local Terrain = require("./pipeline/terrain")
local Rock = require("./015_hidden_track/rock")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("CallesAnchas"), "this edit is for the map with the wide streets")
assert(not map:GetAttribute("PistaEscondida"), "the rock is there already")

-- 1. the rock, 4 x 4 x 4 studs at a time: how much of each voxel is in it, from 16 heights per column
local t = Terrain.read(game)
local lines = {}
for _, l in t:lines() do lines[string.match(l, "TERRAIN (%S+)")] = l end
local SEA, DEEP = 944, -12 -- from this x on the rock stands on the shore: it goes down to the ground of the sea
local columns, box = {}, { math.huge, -math.huge, 0, 0, math.huge, -math.huge }
for _, r in Rock.RANGES do
	for _, c in r.outline do
		box[1], box[2] = math.min(box[1], c[1] // 4 * 4), math.max(box[2], c[1] // 4 * 4 + 4)
		box[5], box[6] = math.min(box[5], c[2] // 4 * 4), math.max(box[6], c[2] // 4 * 4 + 4)
	end
end
local highest, count = 0, 0
for x = box[1], box[2] - 4, 4 do
	for z = box[5], box[6] - 4, 4 do
		local c = { brown = 0, share = 0 }
		for i = 0, 3 do
			for j = 0, 3 do
				local h, brown = Rock.height(x + i + 0.5, z + j + 0.5)
				h = math.max(h, 0)
				table.insert(c, h)
				highest = math.max(highest, h)
				if h > 1 then c.share += 1 / 16 end
				if brown then c.brown += 1 end
			end
		end
		if c.share > 0 then columns[x * 10000 + z] = c count += 1 end
	end
end
box[3], box[4] = DEEP, highest // 4 * 4 + 4
local voxels, old = 0, {}
t:edit(box, function(material, fill, x, y, z)
	if material ~= "Air" and material ~= "Water" then old[x * 10000 + z] = math.max(old[x * 10000 + z] or -math.huge, y + 4 * fill / 255) end
	local c = columns[x * 10000 + z]
	if not c then return end
	local kind = c.brown > 8 and "Ground" or "Rock"
	if y < 0 then -- under the ground: so its foot has no gaps
		if c.share < 0.5 or (y < -4 and x < SEA) then return end
		voxels += 1
		return kind, 255
	end
	local part = 0
	for i = 1, 16 do part += math.clamp((c[i] - y) / 4, 0, 1) / 16 end
	local f = math.round(part * 255)
	if f < 10 or (material ~= "Air" and material ~= "Water" and fill >= f) then return end -- (a dune can be higher)
	voxels += 1
	return kind, f
end)
print(string.format("rock: %d columns, %d voxels, up to %.0f studs high", count, voxels, highest))

-- 2. everything else. ground(x, z) = height of the sand, with the rock; ground(x, z, true) = before
local function top(x, z)
	local vx, vz = x // 4, z // 4
	for y = 31, -8, -1 do
		local b = t.blocks[Terrain.key(vx // 32, y // 32, vz // 32)]
		if b then
			local i = (y % 32) * 1024 + (vz % 32) * 32 + vx % 32
			if buffer.readu8(b.material, i) > 1 then return y * 4 + 4 * buffer.readu8(b.fill, i) / 255 end
		end
	end
	return 0
end
local function ground(x, z, before) return before and old[x // 4 * 4 * 10000 + z // 4 * 4] or top(x, z) end
local changes = require("./015_hidden_track/parts")(roblox, map, ground)
map:SetAttribute("PistaEscondida", 1)
t:write(game)

-- the list for verify.py: what | full name | place before | size before | place now | size now
local function three(v) return v and string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z) or "" end
local list = {}
for _, c in changes do
	local p, was = c.part, c.was
	local part = p:IsA("BasePart") and c.what ~= "removed"
	table.insert(list, table.concat({ c.what, was and was[1] or p:GetFullName(), three(was and was[2]), three(was and was[3]), three(part and p.CFrame.Position), three(part and p.Size) }, " | "))
end
print(#changes, "things changed, removed or new")
if process.args[3] then fs.writeFile(process.args[3], table.concat(list, "\n") .. "\n") end
if process.args[4] then fs.writeFile(process.args[4], table.concat(t:lines(), "\n") .. "\n") end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
