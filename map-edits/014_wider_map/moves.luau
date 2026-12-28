--[[
  Where every place of the old map (version 187) is on the map with wide streets. Studs; x < 0 is McAllen, x > 0 Los
  Mochis, x = 0 the river, z = 0 the boulevard. Only numbers in here: map-edits/014_wide_streets.luau moves the map with it,
  and fixed places in scripts were changed with it (where.luau answers "where is x, z now?").

  Every street is a cut: what lies beyond it moves away from the river and the boulevard by as much as the street got wider.
  Each side of an avenue moves by A, of the boulevard by B, of the street of the Colonia by C. All moves of ground that has
  terrain on it are multiples of 4.
]]
local M = {}
local A, B, C = 20, 24, 12
M.A, M.B, M.C = A, B, C
M.S, M.N, M.W, M.E = -(B + 2 * A), B + 2 * C + 2 * A, -6 * A, 6 * A -- how far the south, north, west and east edge move
M.ARENA = B + 2 * C + A -- the arena stays in the middle of its street
M.DRAG = 76 -- drag strip, dunes El Ingenio and rental place: so the return lane ends in the wide Arena road

-- straight pieces between fixed points: { from, to, from, to, ... }; outside them it goes on as at the end
local function along(v, knots)
	local n = #knots
	if v <= knots[1] then return v + knots[2] - knots[1] end
	if v >= knots[n - 1] then return v + knots[n] - knots[n - 1] end
	for i = 3, n - 1, 2 do
		if v <= knots[i] then
			local a, b = knots[i - 2], knots[i - 1]
			return b + (v - a) / (knots[i] - a) * (knots[i + 1] - b)
		end
	end
	return v
end
M.along = along

-- things that keep their shape although they reach over a cut: { x0, x1, z0, z1, dx, dz }, the first that fits counts
local WHOLE = {
	{ -76, 76, 245, 416, 0, M.ARENA },             -- arena
	{ -2000, -586, -135.5, 106.6, -6 * A, 0 },     -- dealership with its entrance, garage and burnout arena
	{ -2000, -302, 106.6, 700, -3 * A, B + 2 * C }, -- speedway
	{ -207, -120, -165, -97, 0, -(B + A) },        -- Border Patrol station
	{ 56, 204, -360, -104, 0, -B },                -- dunes Del Rio
	{ 383, 787, -807, -440, 5 * A, -(B + 2 * A) }, -- baseball stadium
	{ 462, 1200, 176, 560, M.E, M.DRAG },          -- dunes El Ingenio, rental place, drag strip with its beach and bridge
	{ 582, 676, 110, 560, M.E, M.DRAG },
	{ 313, 1200, 346, 560, M.E, M.DRAG },
	{ -306, 0, 342, 426, 0, B + 2 * C + 2 * A },   -- food park, memorial
	{ 0, 313, 342, 526, 0, B + 2 * C + 2 * A },    -- horse track
}
M.WHOLE = WHOLE

-- how far a thing of the city moves that stands at x, z
function M.zone(x: number, z: number): (number, number)
	for _, w in WHOLE do
		if x >= w[1] and x <= w[2] and z >= w[3] and z <= w[4] then return w[5], w[6] end
	end
	local dx, dz
	if x < 0 then
		local first = z < -150 and -322.5 or -290
		dx = -2 * A * (x < -570 and 3 or x < -450 and 2 or x < first and 1 or 0)
	else
		local first = z < -150 and 210 or z < 0 and 212 or 230
		dx = 2 * A * (x > 570 and 3 or x > 450 and 2 or x > first and 1 or 0)
	end
	if z < 0 then
		dz = z < -150 and -(B + 2 * A) or -B
	else
		local extra = x < 0 and 113 or x < 230 and 145 or x < 450 and 160 or x < 570 and 176 or 110
		dz = z > 330 and B + 2 * C + 2 * A or z > extra and B + 2 * C or B
	end
	return dx, dz
end

-- the streets: name, "x" or "z" = the way it runs, old box x0, x1, z0, z1 and new box. Things on the sidewalk stay as far
-- from the edge of the street as they were (M.curb), drains and manholes keep their share of the width (M.asphalt).
M.STREETS = {
	{ "Highway_McAllen", "x", -588, -50, -20, 20, -698, -50, -44, 44 },
	{ "Highway_LosMochis", "x", 50, 680, -20, 20, 50, 800, -44, 44 },
	{ "Expressway_Sur", "x", -712, -205, -162, -138, -832, -205, -222, -166 },
	{ "Calle_Malecon_Sur", "x", 222, 668, -162, -138, 204, 788, -222, -166 },
	{ "ArenaRoad_W", "x", -300, -56, 318, 342, -338, -56, 370, 426 },
	{ "ArenaRoad_E", "x", 56, 300, 318, 342, 56, 436, 370, 426 },
	{ "Calle_Colonia", "x", 242, 438, 150, 170, 278, 482, 174, 218 },
	{ "Calle_Arena_W", "z", -302, -278, 20, 318, -338, -282, 44, 370 },
	{ "Calle_Sur_W", "z", -302, -278, -162, -20, -338, -282, -166, -44 },
	{ "Av_Main_Norte", "z", -462, -438, 20, 106, -538, -482, 44, 154 },
	{ "Av_Main_Sur", "z", -462, -438, -430, -20, -538, -482, -494, -44 },
	{ "Av_Ware_Sur", "z", -582, -558, -430, -20, -698, -642, -494, -44 },
	{ "Calle_Arena", "z", 218, 242, 20, 318, 222, 278, 44, 370 },
	{ "Calle_Sur", "z", 202, 222, -162, -20, 204, 260, -166, -44 },
	{ "Av_Centro_Norte", "z", 438, 462, 20, 305, 482, 538, 44, 353 },
	{ "Av_Centro_Sur", "z", 438, 462, -340, -20, 482, 538, -404, -44 },
	{ "Av_Estadio_Norte", "z", 558, 582, 20, 176, 642, 698, 44, 252 },
	{ "Av_Estadio_Sur", "z", 558, 582, -470, -20, 642, 698, -534, -44 },
}
-- what stands on a sidewalk, up to `reach` from the edge of the street
function M.curb(x: number, z: number, reach: number?): (number, number)
	local dx, dz = M.zone(x, z)
	local nx, nz = x + dx, z + dz
	local r = reach or 7
	for _, s in M.STREETS do
		if s[2] == "x" and x > s[3] - r and x < s[4] + r then
			if z >= s[6] and z <= s[6] + r then nz = s[10] + z - s[6] elseif z <= s[5] and z >= s[5] - r then nz = s[9] + z - s[5] end
		elseif s[2] == "z" and z > s[5] - r and z < s[6] + r then
			if x >= s[4] and x <= s[4] + r then nx = s[8] + x - s[4] elseif x <= s[3] and x >= s[3] - r then nx = s[7] + x - s[3] end
		end
	end
	return nx, nz
end
-- what lies on the asphalt
function M.asphalt(x: number, z: number): (number, number)
	local dx, dz = M.zone(x, z)
	local nx, nz = x + dx, z + dz
	local function share(v, a, b, c, d) -- drains stay at the edge
		if v - a < 2 then return c + v - a elseif b - v < 2 then return d + v - b end
		return c + (v - a) / (b - a) * (d - c)
	end
	for _, s in M.STREETS do
		if x >= s[3] and x <= s[4] and z >= s[5] and z <= s[6] then
			if s[2] == "x" then return nx, share(z, s[5], s[6], s[9], s[10]) end
			return share(x, s[3], s[4], s[7], s[8]), nz
		end
	end
	return nx, nz
end

-- the medians of the boulevard: from, to (6 wide)
M.MEDIAN = { { -458, -362 }, { 302, 458 } }

-- lines that run through and get longer: border fence and patrol road, river banks, beach promenade
local S, N = M.S, M.N
function M.fence(z) return along(z, { -440, -440 + S, -50, -74, 50, 74, 318, 366, 342, 430 }) end
function M.river(z) return along(z, { -440, -440 + S, -360, -360 + S, -50, -74, 50, 74, 170, 218, 232, 280, 240, 308, 415, 483, 425, 513 }) end
function M.beachX(x) return along(x, { 56, 56, 558, 638, 582, 702 }) end
function M.beachZ(z) return along(z, { -440, -440 + S, -360, -360 + S, -26, -50, 26, 50 }) end

-- open land, dirt ring track and water around the city. The dirt track keeps its shape at its start (west), at the river
-- bridge (north) and at the bridge over the drag strip (east); in between it gets a little longer.
local OX = { -1030, -1030 + M.W, -130, -130, 60, 60, 783, 783 + M.E }
local OZ_WEST = { -827, -827 + S, -100, -100, 130, 130, 860, 860 + N }
local OZ_EAST = { -827, -827 + S, 225, 225 + M.DRAG, 540, 540 + M.DRAG, 860, 860 + N }
function M.outside(x: number, z: number): (number, number)
	return along(x, OX), along(z, x < 0 and OZ_WEST or OZ_EAST)
end

return M
