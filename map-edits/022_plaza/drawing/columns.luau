-- columns.luau <place> <out.txt> x0 x1 z0 z1: the surface of the terrain, one line per column: x z height r g b
local fs, roblox, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
local Terrain = require("../../pipeline/terrain")
local a = process.args
local place = roblox.deserializePlace(fs.readFile(a[1]))
local t = Terrain.read(place)
local COLOR = { [1] = "40 110 150", [2] = "90 120 60", [6] = "214 190 140", [8] = "120 112 104", [14] = "128 98 70", [3] = "110 110 115", [11] = "190 160 110", [12] = "100 80 60" }
local out = {}
for x = tonumber(a[3]), tonumber(a[4]) - 4, 4 do
	for z = tonumber(a[5]), tonumber(a[6]) - 4, 4 do
		local done = false
		for by = 2, -2, -1 do
			local block = t.blocks[t.key(x // 128, by, z // 128)]
			if block then
				local at = (z // 4 % 32) * 32 + x // 4 % 32
				for y = 31, 0, -1 do
					local i = y * 1024 + at
					local m = buffer.readu8(block.material, i)
					if m ~= 0 or block.water[i] then
						local f = buffer.readu8(block.fill, i)
						if block.water[i] and m == 0 then f = block.water[i] end
						table.insert(out, string.format("%d %d %.2f %s", x, z, by * 128 + y * 4 + 2 + 4 * f / 255, COLOR[m] or "200 0 200"))
						done = true
						break
					end
				end
			end
			if done then break end
		end
	end
end
fs.writeFile(a[2], table.concat(out, "\n") .. "\n")
print(#out, "columns")
