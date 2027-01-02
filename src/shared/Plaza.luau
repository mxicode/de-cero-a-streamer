--[[
  DE CERO A STREAMER - Plazuela 27 de Septiembre, the plaza of Los Mochis (map edit 022)
  Where everything is, who may come in, the boards and the prizes. The builder of the map (map-edits/022_plaza), the server
  (src/server/Plaza) and the phones (src/client/Plaza) all read it here, so they can't disagree. No Roblox types on purpose: the
  builder and the tests run this file without Roblox.

  The plaza is for walking and for horses: no cars, no motorcycle. Nothing here makes anybody stronger and nothing is won by chance.
]]
local Plaza = {}
local pi = math.pi

---------------------------------------------------------------------
-- Where (studs; x east, z south). turn = as in Roblox: 0 looks north, -pi/2 east, pi/2 west, pi south
---------------------------------------------------------------------
Plaza.NAME = "Plazuela 27 de Septiembre"
Plaza.FLOOR = 0.62
Plaza.AXIS = 670                                  -- the main walk: from the boulevard to the church
Plaza.ARRIVE = { x = 670, z = 64, turn = pi }     -- here players arrive, looking at the church
Plaza.STRINGS = { 76, 92, 108, 124, 215, 223 }    -- papel picado over the main walk
Plaza.KIOSKO = { x = 670, z = 172, r = 35, floor = 3.87 }
Plaza.FOUNTAIN = { x = 748, z = 172, r = 23 }
Plaza.TREE = { x = 592, z = 172, r = 23 }
Plaza.FLAG = { x = 755, z = 288 }
Plaza.MARKET = { x1 = 560, x2 = 619, z1 = 220, z2 = 338, rows = { 565.5, 583.5, 595.5, 613.5 } }
Plaza.CHURCH = { x = 670, z = 264, floor = 3.02, plate = { 677.6, 9.6, 263.1 }, candles = { 690.6, 322.5 }, bell = { 707.2, 48.6, 271.8 } }
-- a = the angle around the old tree
Plaza.CARTS = {
	{ what = "CarroElotes", a = -0.72 }, { what = "CarroRaspados", a = 0.72 }, { what = "CarroChurros", a = 2.42 }, { what = "Globero", a = -2.42 },
}
Plaza.HORSES = { { 763, 223 }, { 770, 223 }, { 777, 223 } } -- tied to the rail (z 217), looking north

-- no motors in here: two boxes (and the deck over the sand). x1, x2, z1, z2
Plaza.QUIET = { { 547.4, 800, 50.6, 352 }, { 800, 848.5, 74, 352.5 }, { 848.5, 874.5, 157.5, 186.5 } }
function Plaza.inside(x, z, more) -- more = this much further out
	local m = more or 0
	for _, b in ipairs(Plaza.QUIET) do
		if x > b[1] - m and x < b[2] + m and z > b[3] - m and z < b[4] + m then return true end
	end
	return false
end
-- where one gets on a motorcycle that was called inside: the nearest street. x, y, z, turn
Plaza.STREET = {
	{ 600, 0.42, 34, -pi / 2 }, { 670, 0.42, 34, -pi / 2 }, { 740, 0.42, 34, -pi / 2 },
	{ 528, 0.42, 120, 0 }, { 528, 0.42, 220, 0 }, { 528, 0.42, 320, 0 },
	{ 824, 0.35, 62, 0 },
}
function Plaza.nearestStreet(x, z)
	local best, far
	for _, s in ipairs(Plaza.STREET) do
		local d = (s[1] - x) ^ 2 + (s[3] - z) ^ 2
		if not far or d < far then best, far = s, d end
	end
	return best
end

---------------------------------------------------------------------
-- Donors: four piggy banks and a wall with two boards
---------------------------------------------------------------------
Plaza.DONORS = {
	x = 571.5, z = 99, yaw = -pi / 2,
	boards = { { name = "TableroSiempre", x = 12.2 }, { name = "TableroSemana", x = -12.2 } },
	pigs = {
		{ robux = 10, size = 5, x = 586, z = 79 },
		{ robux = 50, size = 6.6, x = 586.8, z = 88.5 },
		{ robux = 100, size = 8.2, x = 587.6, z = 101 },
		{ robux = 500, size = 10, x = 588.5, z = 114.5 },
	},
}

---------------------------------------------------------------------
-- The top of the week: three boards and a podium
---------------------------------------------------------------------
Plaza.TOP = {
	x = 784.5, z = 99, yaw = pi / 2,
	boards = { { name = "TableroCarreras", x = 17.5, list = "carreras" }, { name = "TableroClips", x = 0, list = "clips" }, { name = "TableroHoras", x = -17.5, list = "horas" } },
	podium = { { place = 1, x = 762, z = 99 }, { place = 2, x = 762, z = 90 }, { place = 3, x = 762, z = 108 } },
}

return Plaza
