--[[
  The land and the water under the wider city: the ground slabs, the breakwaters, the invisible walls at the end of the world,
  and the terrain (sea, river, lagoon, bay, hills). The numbers are places on the NEW map.
]]
local M = require("./moves")
local S, N, W, E = M.S, M.N, M.W, M.E

local L = {}

-- { folder, name, which one of that name, then the boxes it has now { x0, x1, z0, z1 }: the first is the old piece, for the
-- others it is copied }. Heights stay. No part can be longer than 2048, so the long ones are made of two.
L.SLABS = {
	{ "Ground", "Ground_McAllen", 1, { -842, -50, -504, 513 } },
	{ "McAllen_v4/MontanasSur", "Ground_SurExt", 1, { -842, -50, -536, -504 } },
	{ "Ground", "Ground_LosMochis", 1, { 50, 800, -424, 513 } },
	{ "Ground", "Beach_South", 1, { 50, 800, -504, -424 } },
	{ "Ground", "Beach_Back", 1, { 800, 890, -504, 513 } },
	{ "Ground", "Ground_Norte", 1, { 50, 800, 513, 588 } },
	{ "Ground", "Beach_Norte", 1, { 50, 800, 588, 612 } },
	{ "Ground", "Beach_Back_Norte", 1, { 800, 890, 513, 612 } },
	{ "Ground", "Ground_Estadio", 1, { 495, 875, -859, -504 } },
	{ "Ground", "Beach_Estadio", 1, { 483, 495, -871, -504 } },
	{ "Ground", "Beach_Estadio", 2, { 875, 887, -871, -504 } },
	{ "Ground", "Beach_Estadio", 3, { 495, 875, -871, -859 } },
	{ "Expansion_OffRoad/TierraNueva", "Playa_Este", 1, { 870, 960, -864, -138 } },
	{ "Expansion_OffRoad/TierraNueva", "Playa_Este", 2, { 870, 960, -138, 612 } },
	{ "Expansion_OffRoad/TierraNueva", "Playa_Sur", 1, { -50, 960, -945, -864 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_SurMcAllen", 1, { -842, -50, -754, -536 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_SurMcAllen", 2, { -842, -50, -945, -869 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_NorteMcAllen", 1, { -842, -50, 513, 1009 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_NorteMochis", 1, { 50, 960, 612, 1009 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_Oeste", 1, { -880, -842, -945, 25 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_Oeste", 2, { -1211, -842, 25, 1009 } },
	{ "Expansion_OffRoad/TierraNueva", "Tierra_Oeste", 3, { -842, -760, -869, -754 } }, -- the west end of the lagoon
	{ "Expansion_OffRoad/TierraNueva", "Tierra_Oeste", 4, { -1211, -880, -945, 25 } },
	{ "Expansion_OffRoad/TierraNueva", "Orilla_Oeste", 1, { -1281, -1271, -1015, 32 }, { -1281, -1271, 32, 1079 } },
	{ "Expansion_OffRoad/TierraNueva", "Orilla_Norte", 1, { -1281, -160, 1069, 1079 }, { -160, 960, 1069, 1079 } },
	{ "Expansion_OffRoad/TierraNueva", "Orilla_Sur", 1, { -1281, -160, -1015, -1005 }, { -160, 960, -1015, -1005 } },
	{ "Bounds", "West", 1, { -1285, -1281, -1019, 32 }, { -1285, -1281, 32, 1083 } },
	{ "Bounds", "East", 1, { 1220, 1224, -1019, 32 }, { 1220, 1224, 32, 1083 } },
	{ "Bounds", "North", 1, { -1285, -30, 1079, 1083 }, { -30, 1224, 1079, 1083 } },
	{ "Bounds", "South", 1, { -1285, -30, -1019, -1015 }, { -30, 1224, -1019, -1015 } },
}

function L.slabs(shift)
	for _, s in L.SLABS do
		local n, part = 0, nil
		for _, p in shift.find(s[1]):GetChildren() do
			if p.Name == s[2] then n += 1 if n == s[3] then part = p break end end
		end
		assert(part, "missing: " .. s[1] .. "/" .. s[2])
		for i = 4, #s do
			local b = s[i]
			assert(b[2] - b[1] <= 2048 and b[4] - b[3] <= 2048, s[2])
			if i == 4 then shift.to(part, b[1], b[2], b[3], b[4])
			else table.insert(shift.copies, { from = part, x0 = b[1], x1 = b[2], z0 = b[3], z1 = b[4] }) end
		end
	end
end

-- terrain: which old column stands at x, z now? Hills go with their place, the shores with the edge of the land they belong
-- to, and in between the same water goes on. Under the land there is none any more (old sand lay buried there).
local HILLS = { -- new box x0, x1, z0, z1, and how far it moved
	{ 56, 224, 188, 360, 0, M.B + 2 * M.C },           -- the Cerro
	{ 56, 208, -384, -120, 0, -M.B },                  -- dunes Del Rio
	{ 580, 896, 176, 604, E, M.DRAG },                 -- dunes El Ingenio, with their tail beside the drag strip
	{ 960, 1220, 372, 608, E, M.DRAG },                -- the beach of the drag strip
}
function L.column(x, z)
	for _, h in HILLS do if x >= h[1] and x < h[2] and z >= h[3] and z < h[4] then return x - h[5], z - h[6] end end
	if x >= 960 and z >= -944 and z < 1008 then return x - E, 0 end -- the sea in the east
	if math.abs(x) < 60 and z >= -520 and z < 1008 then return x, 0 end -- the river
	if z < -520 then -- sierra, lagoon, bay, south shore
		local ox
		if x < -1180 then ox = x - W elseif x < -900 then ox = -1000 elseif x < 300 then ox = x elseif x < 400 then ox = 300
		elseif x < 640 then ox = x - 5 * M.A elseif x < 700 then ox = 540 else ox = x - E end
		return ox, z - S
	end
	local ox = x < -1180 and x - W or x < -900 and -1000 or x < 400 and x or x < 700 and 400 or x - E
	if z >= 960 then return ox, z - N end -- north shore
	return ox, 0
end
function L.terrain(Terrain, game)
	local t = Terrain.read(game)
	-- keep only columns that are wet or part of a hill
	local keep = {}
	local function solid(x, z)
		local k = x * 8192 + z
		local v = keep[k]
		if v ~= nil then return v end
		v = false
		for by = -2, 0 do
			local block = t.blocks[t.key(x // 128, by, z // 128)]
			if block then
				local at = (z // 4 % 32) * 32 + x // 4 % 32
				for y = 0, 31 do
					local i = y * 1024 + at
					local m = buffer.readu8(block.material, i)
					if m == 1 or block.water[i] or (m ~= 0 and by * 128 + y * 4 >= -12) then v = true break end
				end
			end
			if v then break end
		end
		keep[k] = v
		return v
	end
	t:columns({ -1408, 1408, -1152, 1152 }, function(x, z)
		local ox, oz = L.column(x, z)
		if solid(ox, oz) then return ox, oz end
		return nil
	end)
	return t
end

return L
