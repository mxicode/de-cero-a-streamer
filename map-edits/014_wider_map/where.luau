-- Where is a place of the old map (version 187) now? lune run where.luau <x> <z> [<x> <z> ...]
-- Prints the answer for something that stands on a block, for something that lies on the street, and for the open land.
local process = require("@lune/process")
local M = require("./moves")
local a = process.args
local function on(x, z) -- which new street is that?
	for _, s in M.STREETS do if x >= s[7] and x <= s[8] and z >= s[9] and z <= s[10] then return s[1] end end
	return "-"
end
for i = 1, #a, 2 do
	local x, z = assert(tonumber(a[i])), assert(tonumber(a[i + 1]))
	local dx, dz = M.zone(x, z)
	local sx, sz = M.asphalt(x, z)
	local ox, oz = M.outside(x, z)
	print(string.format("%7.1f %7.1f  block %7.1f %7.1f (%s)   street %7.1f %7.1f (%s)   land %7.1f %7.1f", x, z, x + dx, z + dz, on(x + dx, z + dz), sx, sz, on(sx, sz), ox, oz))
end
