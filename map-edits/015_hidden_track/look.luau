--!native
-- The rock as a list, to look at it outside Roblox: lune run look.luau <out.txt>: "x z height material", one line per 4 x 4 studs
local fs, process = require("@lune/fs"), require("@lune/process")
local R = require("./rock")
local out, x0, x1, z0, z1 = {}, math.huge, -math.huge, math.huge, -math.huge
for _, r in R.RANGES do for _, c in r.outline do x0, x1, z0, z1 = math.min(x0, c[1]), math.max(x1, c[1]), math.min(z0, c[2]), math.max(z1, c[2]) end end
for x = x0 // 4 * 4, x1, 4 do
	for z = z0 // 4 * 4, z1, 4 do
		local sum, brown = 0, 0
		for i = 0, 3 do for j = 0, 3 do local h, b = R.height(x + i + 0.5, z + j + 0.5) sum += math.max(h, 0) brown += b and 1 or 0 end end
		if sum > 8 then table.insert(out, string.format("%d %d %.2f %s", x, z, sum / 16, brown > 8 and "Ground" or "Rock")) end
	end
end
fs.writeFile(process.args[1], table.concat(out, "\n"))
print(#out, "columns of rock")
