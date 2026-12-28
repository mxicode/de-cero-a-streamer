--!native
--!optimize 2
--[[
  Terrain of a place file, for Lune edit scripts. Reads and writes the two properties that hold it:
    Terrain.SmoothGrid    the voxels (4 studs each), in blocks of 32 x 32 x 32
    Terrain.PhysicsGrid   which small blocks (8 x 8 x 8 voxels) need collision; made again from the voxels

  It only touches a terrain it understands completely: read() stops unless writing everything back unchanged gives
  exactly the same bytes for both properties.

    local Terrain = require("./pipeline/terrain")
    local t = Terrain.read(game)                 -- game = a place opened with Lune
    t:edit({ x0, x1, y0, y1, z0, z1 }, function(material, fill, x, y, z) return newMaterial, newFill end)
    t:columns({ x0, x1, z0, z1 }, function(x, z) return oldX, oldZ end)   -- or make all of it again from its own columns
    t:write(game)                                -- then save the place as usual

  Box: studs, multiples of 4, from (included) to (not included). material: name as in Enum.Material.
  fill: 0 .. 255 (255 = full). x, y, z: the voxel's lowest corner in studs. Return nothing to leave a voxel alone.

  SmoothGrid: bytes 1, 5 (32 = 2^5), then for each block its position and its voxels.
    Position: x, y, z in blocks, each the difference to the block before, 32 bits, highest byte first, with the bytes of
    the three numbers mixed (x3 y3 z3 x2 y2 z2 x1 y1 z1 x0 y0 z0).
    Voxels: runs of equal voxels, x fastest, then z, then y. One byte: 6 bits material, 0x40 = a fill byte follows (else
    full), 0x80 = a count byte follows (count - 1). A count byte of 0 = one voxel that also holds water; one more byte
    says how much. Blocks are sorted by x, y, z, and a block of only air is left out.
  PhysicsGrid: bytes 2, 3 (8 = 2^3), then three lists of small blocks (32-bit count, positions as above):
    those with anything but air in them or one voxel around them; an always empty list; and those that are completely
    full, one voxel around them included.
]]
local N = 32
local CELLS = N * N * N
local NAMES = {
	[0] = "Air", "Water", "Grass", "Slate", "Concrete", "Brick", "Sand", "WoodPlanks", "Rock", "Glacier", "Snow", "Sandstone",
	"Mud", "Basalt", "Ground", "CrackedLava", "Asphalt", "Cobblestone", "Ice", "LeafyGrass", "Salt", "Limestone", "Pavement",
}
local IDS = {}
for id, name in NAMES do IDS[name] = id end

local T = { NAMES = NAMES, BLOCK = N * 4 }
T.__index = T

local u8, w8 = buffer.readu8, buffer.writeu8
local function key(x, y, z) return (x + 4096) * 67108864 + (y + 4096) * 8192 + (z + 4096) end
T.key = key -- self.blocks[T.key(x, y, z)]: the block at x, y, z (in blocks)

-- a growing list of bytes
local function writer()
	local b, n = buffer.create(65536), 0
	local w = {}
	function w.byte(v)
		if n >= buffer.len(b) then
			local bigger = buffer.create(buffer.len(b) * 2)
			buffer.copy(bigger, 0, b)
			b = bigger
		end
		w8(b, n, v)
		n += 1
	end
	function w.u32(v)
		w.byte(bit32.extract(v, 24, 8)) w.byte(bit32.extract(v, 16, 8)) w.byte(bit32.extract(v, 8, 8)) w.byte(bit32.extract(v, 0, 8))
	end
	function w.position(dx, dy, dz)
		dx, dy, dz = dx % 4294967296, dy % 4294967296, dz % 4294967296
		for shift = 24, 0, -8 do
			w.byte(bit32.extract(dx, shift, 8)) w.byte(bit32.extract(dy, shift, 8)) w.byte(bit32.extract(dz, shift, 8))
		end
	end
	function w.done() return buffer.readstring(b, 0, n) end
	return w
end
local function position(b, i)
	local v = { 0, 0, 0 }
	for a = 0, 2 do
		local n = u8(b, i + a) * 16777216 + u8(b, i + 3 + a) * 65536 + u8(b, i + 6 + a) * 256 + u8(b, i + 9 + a)
		v[a + 1] = n >= 2147483648 and n - 4294967296 or n
	end
	return v[1], v[2], v[3]
end

local function decode(text)
	local b = buffer.fromstring(text)
	local size = buffer.len(b)
	assert(size >= 2 and u8(b, 0) == 1 and u8(b, 1) == 5, "SmoothGrid: unknown version")
	local blocks, i = {}, 2
	local x, y, z = 0, 0, 0
	while i < size do
		local dx, dy, dz = position(b, i)
		i += 12
		x += dx y += dy z += dz
		local material, fill, water = buffer.create(CELLS), buffer.create(CELLS), {}
		local n = 0
		while n < CELLS do
			local c = u8(b, i)
			i += 1
			local m = bit32.band(c, 63)
			local f = m == 0 and 0 or 255
			if bit32.btest(c, 64) then f = u8(b, i) i += 1 end
			local count = 1
			if bit32.btest(c, 128) then
				count = u8(b, i) + 1
				i += 1
				if count == 1 then water[n] = u8(b, i) i += 1 end
			end
			assert(n + count <= CELLS, "SmoothGrid: a run goes past the end of its block")
			if m ~= 0 then buffer.fill(material, n, m, count) end
			if f ~= 0 then buffer.fill(fill, n, f, count) end
			n += count
		end
		blocks[key(x, y, z)] = { x = x, y = y, z = z, material = material, fill = fill, water = water }
	end
	return blocks
end

local function sorted(list)
	table.sort(list, function(a, b)
		if a.x ~= b.x then return a.x < b.x end
		if a.y ~= b.y then return a.y < b.y end
		return a.z < b.z
	end)
	return list
end

local function encode(blocks)
	local w = writer()
	w.byte(1) w.byte(5)
	local list = {}
	for _, block in blocks do table.insert(list, block) end
	local x, y, z = 0, 0, 0
	for _, block in sorted(list) do
		w.position(block.x - x, block.y - y, block.z - z)
		x, y, z = block.x, block.y, block.z
		local material, fill, water = block.material, block.fill, block.water
		local i = 0
		while i < CELLS do
			local m, f, wet = u8(material, i), u8(fill, i), water[i]
			local j = i + 1
			if not wet then
				while j < CELLS and j - i < 256 and u8(material, j) == m and u8(fill, j) == f and not water[j] do j += 1 end
			end
			local partly = m ~= 0 and f ~= 255
			w.byte(m + (partly and 64 or 0) + ((wet or j - i > 1) and 128 or 0))
			if partly then w.byte(f) end
			if wet then w.byte(0) w.byte(wet) elseif j - i > 1 then w.byte(j - i - 1) end
			i = j
		end
	end
	return w.done()
end

-- the small blocks that need collision, from the voxels
local function physics(blocks)
	local seen = {}
	for _, block in blocks do
		local material, fill = block.material, block.fill
		local bx, by, bz = block.x * N, block.y * N, block.z * N
		for i = 0, CELLS - 1 do
			local m = u8(material, i)
			if m ~= 0 then
				local full = (m ~= 1 and u8(fill, i) == 255) and 1 or 0
				local x, z, y = bx + i % N, bz + i // N % N, by + i // (N * N)
				-- the small block it is in, and the ones it only touches
				local x0, x1 = (x - 1) // 8, (x + 1) // 8
				local y0, y1 = (y - 1) // 8, (y + 1) // 8
				local z0, z1 = (z - 1) // 8, (z + 1) // 8
				for cx = x0, x1 do
					for cy = y0, y1 do
						for cz = z0, z1 do
							local k = key(cx, cy, cz)
							local s = seen[k]
							if s then s.full += full else seen[k] = { x = cx, y = cy, z = cz, full = full } end
						end
					end
				end
			end
		end
	end
	local some, all = {}, {}
	for _, s in seen do table.insert(s.full == 1000 and all or some, s) end
	local w = writer()
	w.byte(2) w.byte(3)
	for _, list in { some, {}, all } do
		w.u32(#list)
		local x, y, z = 0, 0, 0
		for _, s in sorted(list) do
			w.position(s.x - x, s.y - y, s.z - z)
			x, y, z = s.x, s.y, s.z
		end
	end
	return w.done()
end

local function find(game)
	local terrain = game:GetService("Workspace"):FindFirstChildOfClass("Terrain")
	assert(terrain, "no Terrain in this place")
	return terrain
end

function T.read(game)
	local terrain = find(game)
	local smooth, solid = terrain.SmoothGrid, terrain.PhysicsGrid
	local self = setmetatable({ blocks = decode(smooth) }, T)
	assert(encode(self.blocks) == smooth, "SmoothGrid: writing it back unchanged gives other bytes, so this tool can't be trusted with it")
	assert(physics(self.blocks) == solid, "PhysicsGrid: making it again gives other bytes, so this tool can't be trusted with it")
	return self
end

function T:write(game)
	local terrain = find(game)
	local smooth, solid = encode(self.blocks), physics(self.blocks)
	terrain.SmoothGrid = smooth
	terrain.PhysicsGrid = solid
	assert(terrain.SmoothGrid == smooth and terrain.PhysicsGrid == solid, "the terrain was not stored")
	return #smooth, #solid
end

-- calls change(material, fill, x, y, z) for every voxel in the box; returns how many changed, by material
function T:edit(box, change)
	for i, v in box do assert(v % 4 == 0, "box side " .. i .. " is not a multiple of 4: " .. v) end
	local x0, x1, y0, y1, z0, z1 = box[1] / 4, box[2] / 4 - 1, box[3] / 4, box[4] / 4 - 1, box[5] / 4, box[6] / 4 - 1
	local count = {}
	for bx = x0 // N, x1 // N do
		for by = y0 // N, y1 // N do
			for bz = z0 // N, z1 // N do
				local k = key(bx, by, bz)
				local block = self.blocks[k]
				local fresh = not block
				if fresh then block = { x = bx, y = by, z = bz, material = buffer.create(CELLS), fill = buffer.create(CELLS), water = {} } end
				for y = math.max(y0, by * N), math.min(y1, by * N + N - 1) do
					for z = math.max(z0, bz * N), math.min(z1, bz * N + N - 1) do
						for x = math.max(x0, bx * N), math.min(x1, bx * N + N - 1) do
							local i = (y - by * N) * N * N + (z - bz * N) * N + (x - bx * N)
							local m, f = u8(block.material, i), u8(block.fill, i)
							local name, fill = change(NAMES[m], f, x * 4, y * 4, z * 4)
							if name then
								local id = assert(IDS[name], "unknown material " .. tostring(name))
								fill = id == 0 and 0 or fill
								if id ~= m or fill ~= f then
									w8(block.material, i, id)
									w8(block.fill, i, fill)
									if id == 0 then block.water[i] = nil end
									count[NAMES[m]] = (count[NAMES[m]] or 0) + 1
								end
							end
						end
					end
				end
				-- a block of only air is not kept
				local empty = true
				for i = 0, CELLS - 4, 4 do if buffer.readu32(block.material, i) ~= 0 then empty = false break end end
				self.blocks[k] = if empty then nil else block
			end
		end
	end
	return count
end

-- makes the whole terrain again: at x, z (lowest corner of the voxel, in studs) comes the old column that `from` names, from
-- top to bottom, water included; nothing = only air. What lies outside the box is gone.
function T:columns(box, from)
	for i, v in box do assert(v % 4 == 0, "box side " .. i .. " is not a multiple of 4: " .. v) end
	local old, new = self.blocks, {}
	local lowest, highest = math.huge, -math.huge
	for _, block in old do lowest, highest = math.min(lowest, block.y), math.max(highest, block.y) end
	for z = box[3] / 4, box[4] / 4 - 1 do
		for x = box[1] / 4, box[2] / 4 - 1 do
			local ox, oz = from(x * 4, z * 4)
			if ox then
				assert(ox % 4 == 0 and oz % 4 == 0, "columns are 4 wide")
				ox, oz = ox / 4, oz / 4
				local at, to = (oz % N) * N + ox % N, (z % N) * N + x % N
				for by = lowest, highest do
					local block = old[key(ox // N, by, oz // N)]
					if block then
						local k = key(x // N, by, z // N)
						local copy = new[k]
						for y = 0, N - 1 do
							local i = y * N * N + at
							local m = u8(block.material, i)
							if m ~= 0 then
								if not copy then
									copy = { x = x // N, y = by, z = z // N, material = buffer.create(CELLS), fill = buffer.create(CELLS), water = {} }
									new[k] = copy
								end
								local j = y * N * N + to
								w8(copy.material, j, m)
								w8(copy.fill, j, u8(block.fill, i))
								copy.water[j] = block.water[i]
							end
						end
					end
				end
			end
		end
	end
	self.blocks = new
end

-- one line per block, the same as the TERRAIN lines of compare.luau print in the game
function T:lines()
	local list = {}
	for _, block in self.blocks do table.insert(list, block) end
	local out = {}
	for _, block in sorted(list) do
		local acc, count = 0, {}
		for i = 0, CELLS - 1 do
			local m, f, wet = u8(block.material, i), u8(block.fill, i), block.water[i]
			if m ~= 0 then count[m] = (count[m] or 0) + 1 end
			acc = (acc * 31 + m * 65536 + math.min(f, 254) * 256 + (wet or 0)) % 2147483647   -- (254 and 255 are both 1 in the game)
		end
		local names = {}
		for m, n in count do table.insert(names, NAMES[m] .. "=" .. n) end
		table.sort(names)
		table.insert(out, string.format("TERRAIN %d,%d,%d %d %s", block.x * T.BLOCK, block.y * T.BLOCK, block.z * T.BLOCK, acc, table.concat(names, ",")))
	end
	return out
end

return T
