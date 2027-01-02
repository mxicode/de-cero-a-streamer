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
-- a = the angle around the old tree, menu = what it sells (Shared/Stores/Goods)
Plaza.CARTS = {
	{ what = "CarroElotes", a = -0.72, menu = "elotes" }, { what = "CarroRaspados", a = 0.72, menu = "raspados" }, { what = "CarroChurros", a = 2.42, menu = "churros" },
	{ what = "Globero", a = -2.42 },
}
Plaza.SIGNS = { { 651, 52.6, 0 }, { 689, 52.6, 0 }, { 549.6, 160, pi / 2 }, { 797, 75.6, 0 } } -- who may come in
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
Plaza.STREET = { { 824, 0.35, 62, 0 } }
for _, x in ipairs({ 575, 600, 625, 670, 715, 740, 765 }) do table.insert(Plaza.STREET, { x, 0.42, 34, -pi / 2 }) end
for _, z in ipairs({ 90, 120, 150, 190, 220, 250, 290, 320 }) do table.insert(Plaza.STREET, { 528, 0.42, z, 0 }) end
function Plaza.streets(x, z) -- all of them, the nearest first
	local list = {}
	for i, s in ipairs(Plaza.STREET) do list[i] = { s = s, d = (s[1] - x) ^ 2 + (s[3] - z) ^ 2 } end
	table.sort(list, function(a, b) return a.d < b.d end)
	for i, e in ipairs(list) do list[i] = e.s end
	return list
end

-- walls nobody sees, only for who is riding: x1, x2, z1, z2. MOTORS: what has a motor stops at the line of the posts (they reach
-- inwards: the faster one comes, the thicker a wall has to be). HORSES: into the church and up to the banda one goes on foot
Plaza.WALLS = {
	motors = {
		{ 547.4, 800, 50.6, 60.6 }, { 790, 800, 50.6, 84 }, { 790, 848.5, 74, 84 }, { 838.5, 848.5, 74, 352.5 }, { 848.5, 874.5, 157.5, 186.5 },
		{ 547.4, 557.4, 50.6, 352 }, { 547.4, 848.5, 342, 352.5 },
	},
	horses = { { 662, 678, 265.5, 270 }, { 659, 681, 161, 183 } },
	high = 120,
}

---------------------------------------------------------------------
-- The week: a new one starts on Monday at 0:00 UTC (as at both race tracks and in the arcade)
---------------------------------------------------------------------
local DAY, SHIFT = 86400, 3 * 86400
function Plaza.week(now) return math.floor((now + SHIFT) / (7 * DAY)) end
function Plaza.ends(week) return (week + 1) * 7 * DAY - SHIFT end
function Plaza.left(seconds) -- "3 días 4 h", "5 h 20 min", "12 min"
	local m = math.max(0, math.ceil(seconds / 60))
	local d, h = math.floor(m / 1440), math.floor(m % 1440 / 60)
	if d > 0 then return d .. (d == 1 and " día " or " días ") .. h .. " h" end
	if h > 0 then return h .. " h " .. m % 60 .. " min" end
	return m .. " min"
end

---------------------------------------------------------------------
-- Donors: four piggy banks and a wall with two boards
---------------------------------------------------------------------
-- What one can give, in Robux. In the Creator Hub there has to be a developer product for each with "Cooperacha" and the number in
-- its name ("Cooperacha 50"): MissionSystem finds them by that, no id to copy. Nothing of it makes anybody stronger.
Plaza.GIFTS = { 10, 50, 100, 500 }
function Plaza.gift(name) -- the amount of the product with this name, or nil
	local n = type(name) == "string" and tonumber(string.match(string.lower(name), "cooperacha%D*(%d+)"))
	for _, g in ipairs(Plaza.GIFTS) do if g == n then return g end end
	return nil
end
-- the title over the head, by everything somebody has ever given
Plaza.PILLARS = {
	{ from = 500, name = "PILAR DE DIAMANTE", color = { 130, 226, 255 } }, { from = 100, name = "PILAR DE ORO", color = { 255, 207, 74 } },
	{ from = 50, name = "PILAR DE PLATA", color = { 222, 228, 238 } }, { from = 10, name = "PILAR DE BRONCE", color = { 236, 160, 98 } },
}
function Plaza.pillar(total)
	for _, p in ipairs(Plaza.PILLARS) do if (tonumber(total) or 0) >= p.from then return p end end
	return nil
end
Plaza.DONORS = {
	x = 571.5, z = 99, yaw = -pi / 2,
	boards = { { name = "TableroSiempre", x = 12.2, list = "siempre" }, { name = "TableroSemana", x = -12.2, list = "semana" } },
	-- two on each side of the way to the wall, looking at whoever comes: nothing stands in front of the names. turn = where they look
	pigs = {
		{ robux = 10, size = 5, x = 606, z = 113.5, turn = -1.22 },
		{ robux = 50, size = 6.6, x = 604, z = 85, turn = -1.92 },
		{ robux = 100, size = 8.2, x = 589.5, z = 82.5, turn = -1.92 },
		{ robux = 500, size = 10, x = 590.5, z = 115.5, turn = -1.22 },
	},
}

---------------------------------------------------------------------
-- The top of the week: three boards and a podium
---------------------------------------------------------------------
-- title: for a week, over the head of who was 1st, and of who was 2nd or 3rd
Plaza.LISTS = {
	{ id = "carreras", name = "CARRERAS", how = "Carreras ganadas: arrancones y caballos", color = { 64, 156, 255 }, title = { "LEYENDA DE LA PISTA", "ESTRELLA DE LA PISTA" } },
	{ id = "clips", name = "CLIPS", how = "Clips que sacas, hasta 20 al día", color = { 255, 196, 46 }, title = { "LEYENDA DEL CLIP", "ESTRELLA DEL CLIP" } },
	{ id = "horas", name = "HORAS EN VIVO", how = "Tiempo jugando en vivo", color = { 240, 66, 76 }, title = { "LEYENDA DEL EN VIVO", "ESTRELLA DEL EN VIVO" } },
}
Plaza.LIST = {}
for _, l in ipairs(Plaza.LISTS) do Plaza.LIST[l.id] = l end
Plaza.PRIZES = { 2500, 1500, 1000, 300, 300, 300, 300, 300, 300, 300 } -- one per player and week: the best place they have
Plaza.LIMITS = { clips = 20, clipEvery = 8, sameRival = 5 }              -- clips a day, seconds between two, wins a day over the same player
Plaza.WAIT = 300                                                        -- seconds after the week ends until the lists are final
function Plaza.title(list, place)
	local l = Plaza.LIST[list]
	if not l or not place or place < 1 or place > #Plaza.PRIZES then return nil end
	return place == 1 and l.title[1] or place <= 3 and l.title[2] or "TOP 10 DE LA SEMANA"
end
-- what a value of a list looks like
function Plaza.show(list, v)
	v = math.max(0, math.floor(tonumber(v) or 0))
	if list ~= "horas" then return tostring(v) end
	local m = math.floor(v / 60)
	return m >= 60 and string.format("%d h %02d m", math.floor(m / 60), m % 60) or m .. " min"
end
-- who stands on the podium: 1st in a list = 10 points, 10th = 1. lists = { [id] = { { i = user, ... }, ... the best first } }
function Plaza.best(lists)
	local points, rows = {}, {}
	for _, l in ipairs(Plaza.LISTS) do
		for place, e in ipairs(lists[l.id] or {}) do
			if place <= 10 then
				local p = points[e.i]
				if not p then
					p = { i = e.i, n = e.n, p = 0, first = place, list = l.id }
					points[e.i] = p
					table.insert(rows, p)
				end
				p.p += 11 - place
				if place < p.first then p.first, p.list = place, l.id end
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.p ~= b.p then return a.p > b.p end
		if a.first ~= b.first then return a.first < b.first end
		return a.i < b.i
	end)
	return rows
end
-- the best place somebody has in the lists of a week -> list, place (nil = none). More than one the same: the order of LISTS
function Plaza.place(lists, user)
	local best, where
	for _, l in ipairs(Plaza.LISTS) do
		for place, e in ipairs(lists[l.id] or {}) do
			if e.i == user and place <= #Plaza.PRIZES and (not best or place < best) then best, where = place, l.id end
		end
	end
	return where, best
end

Plaza.TOP = {
	x = 784.5, z = 99, yaw = pi / 2,
	boards = { { name = "TableroCarreras", x = 17.5, list = "carreras" }, { name = "TableroClips", x = 0, list = "clips" }, { name = "TableroHoras", x = -17.5, list = "horas" } },
	podium = { { place = 1, x = 762, z = 99 }, { place = 2, x = 762, z = 90 }, { place = 3, x = 762, z = 108 } },
}

return Plaza
