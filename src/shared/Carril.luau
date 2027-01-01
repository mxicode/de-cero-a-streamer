--[[
  DE CERO A STREAMER - Carril Los Mochis, the horse track (map edit 018)
  Its measures, its stalls and the rivals of the house. The builder of the map (map-edits/018_horse_track), the server
  (src/server/Carril) and the phones (src/client/Carril) all read them here, so they can't disagree. No Roblox types on
  purpose: the builder and the tests run this file without Roblox.

  The race: 200 varas (603 studs) straight on, from the gate in the east (START) to the line at the stands (FINISH), 1 to 6
  horses. Whoever is alone runs against a horse of the house. A rival runs by a plan (Carril.plan): how far it is at every moment
  is worked out the same way on the server and on every phone, from the rival, its time of that day and nothing else.
  Everybody pays nothing, nobody bets anything: one races for the prize of beating each rival once.
]]
local Carril = {}

---------------------------------------------------------------------
-- Where (studs; x east, z south). The race goes west: x gets smaller
---------------------------------------------------------------------
Carril.START, Carril.FINISH = 817, 214
Carril.LONG = Carril.START - Carril.FINISH
Carril.VARAS = 200
Carril.VARA = Carril.LONG / Carril.VARAS
Carril.LANES = { 646, 654, 662, 670, 678, 686 }  -- the middle of each stall; number 1 is next to the stands
Carril.HALF = 4                                  -- half a stall
Carril.STALL = 13                                -- how long a stall is
Carril.RAIL = { 640, 692 }                       -- the two rails
Carril.FLOOR = 0.3                               -- top of the dirt of the track
Carril.GROUND = 0.1                              -- top of the ground around it
Carril.WEST, Carril.EAST = 80, 884               -- where the dirt ends: room to stop behind the line, room to turn behind the gate
Carril.CROSS = { 179, 205 }                      -- here one gets on and off the track (gap in both rails, in front of the arch)
Carril.ROAD = { 717, 734 }                       -- the way back to the gate, behind the trucks
Carril.AREA = { 52, 902, 586, 760 }              -- all of it: x1, x2, z1, z2
Carril.PLAZA = { 80, 290, 436, 586 }             -- the old part at the street: gate, food, banda, stable
Carril.PADDOCK = { 137, 151, 509, 15.5 }         -- the next rival walks here: two half circles around (x1, z) and (x2, z), this wide
Carril.NACHO = { 206.6, 566 }                    -- Don Nacho, who puts one into the next race
Carril.NOSE = 3.9                                -- from the middle of a horse to its nose
Carril.LENGTH = 7.8                              -- "un cuerpo"
Carril.HIGH = 1.35                               -- the middle of a horse stands this much above the ground

-- where a horse stands in its stall (its middle), nose just behind the doors
function Carril.stall(lane)
	return Carril.START + Carril.NOSE + 0.5, Carril.FLOOR + Carril.HIGH, Carril.LANES[lane]
end
function Carril.laneOf(z)
	for i, at in ipairs(Carril.LANES) do if math.abs(z - at) <= Carril.HALF then return i end end
	return nil
end
function Carril.inside(area, x, z) return x >= area[1] and x <= area[2] and z >= area[3] and z <= area[4] end

-- the colors of the saddle cloths, as on every race track (number of the stall): cloth, number
Carril.CLOTH = {
	{ { 204, 32, 34 }, { 255, 255, 255 } }, { { 246, 246, 244 }, { 20, 20, 22 } }, { { 26, 78, 178 }, { 255, 255, 255 } },
	{ { 250, 200, 28 }, { 20, 20, 22 } }, { { 22, 128, 66 }, { 255, 255, 255 } }, { { 24, 24, 28 }, { 250, 214, 60 } },
}

---------------------------------------------------------------------
-- The race
---------------------------------------------------------------------
Carril.WAIT = 4          -- seconds the others get to come in once somebody stands in a stall
Carril.WAIT_MORE = 12    -- the most, while somebody else on a horse is on the grounds
Carril.HOLD = { 1.4, 3.1 } -- everybody is in: the bell rings after this long, nobody knows when
Carril.EARLY = 0.45      -- gas before the doors open: the horse stands up, and this much is lost
Carril.LIMIT = 40        -- seconds before a horse counts as not arrived
Carril.REVENGE = 14      -- seconds the card with the result stays (REVANCHA)

---------------------------------------------------------------------
-- The rivals, one after the other. time = seconds for the 200 varas; prize = the first time one beats it.
-- Gas a quarter of a second after the bell, a horse with nothing bought for it needs 14.2 s, 12.9 with its spurs well used; with
-- half of what the garage sells for the motorcycle (the horse has the same) 10.5, with everything 8.5 (cloud/races.luau WHAT=times).
-- style: "puntero" flies out of the gate and gets tired, "parejo" keeps its pace, "rematador" comes from behind at the end
---------------------------------------------------------------------
Carril.RIVALS = {
	{ id = "chancla", name = "La Chancla", rider = "Don Beto", time = 15.4, prize = 100, style = "parejo",
		says = "Dicen que ya se jubiló dos veces… y aquí sigue.",
		coat = { body = { 158, 156, 152 }, legs = { 112, 110, 108 }, mane = { 214, 212, 208 } }, silk = { { 238, 236, 228 }, { 120, 84, 52 } } },
	{ id = "churro", name = "El Churro", rider = "El Güero", time = 14.4, prize = 150, style = "puntero",
		says = "Sale como cohete y se le acaba la pila a medio carril.",
		coat = { body = { 198, 146, 78 }, legs = { 222, 190, 140 }, mane = { 246, 232, 200 } }, silk = { { 255, 196, 30 }, { 24, 92, 190 } } },
	{ id = "comadre", name = "La Comadre", rider = "Lupita", time = 13.8, prize = 200, style = "rematador",
		says = "Se hace la dormida y remata al final. No te confíes.",
		coat = { body = { 104, 58, 34 }, legs = { 28, 22, 20 }, mane = { 20, 16, 15 } }, silk = { { 236, 60, 140 }, { 255, 255, 255 } } },
	{ id = "tamarindo", name = "El Tamarindo", rider = "El Flaco", time = 13.0, prize = 300, style = "parejo",
		says = "Parejo de la puerta a la raya: no regala nada.",
		coat = { body = { 146, 70, 30 }, legs = { 240, 236, 228 }, mane = { 168, 92, 44 } }, silk = { { 22, 130, 70 }, { 250, 214, 60 } } },
	{ id = "chamuco", name = "El Chamuco", rider = "El Zurdo", time = 12.0, prize = 450, style = "puntero",
		says = "Nadie lo ha alcanzado saliendo de la puerta.",
		coat = { body = { 30, 27, 28 }, legs = { 22, 20, 21 }, mane = { 12, 10, 11 } }, silk = { { 206, 22, 26 }, { 20, 18, 20 } } },
	{ id = "fantasma", name = "El Fantasma", rider = "¿Quién sabe?", time = 11.0, prize = 700, style = "rematador",
		says = "Llega de noche, corre, y nadie sabe de dónde lo traen.",
		coat = { body = { 236, 234, 228 }, legs = { 206, 204, 200 }, mane = { 252, 252, 250 } }, silk = { { 24, 24, 28 }, { 24, 24, 28 } } },
	-- the star of the other side of the border: who that is depends on where one comes from (Carril.star)
	{ id = "estrella", name = "?", rider = "?", time = 10.0, prize = 1200, style = "parejo", star = true },
}
Carril.STARS = {
	McAllen = { name = "El Consentido", rider = "Félix «El Plebe»", says = "El orgullo de Los Mochis. Nadie de Texas le ha ganado aquí.",
		coat = { body = { 196, 154, 94 }, legs = { 30, 24, 20 }, mane = { 22, 18, 16 } }, silk = { { 20, 104, 62 }, { 200, 20, 30 } } },
	Mochis = { name = "Texas Thunder", rider = "Pablo «El Pocho»", says = "Vino desde McAllen nomás a ganarte en tu casa.",
		coat = { body = { 96, 42, 24 }, legs = { 240, 236, 230 }, mane = { 64, 28, 18 } }, silk = { { 26, 60, 150 }, { 214, 30, 40 } } },
}
-- rival number n for somebody from this side ("McAllen" or "Mochis"), complete
function Carril.rival(n, origin)
	local r = Carril.RIVALS[n]
	if not r then return nil end
	local out = {}
	for k, v in pairs(r) do out[k] = v end
	if r.star then for k, v in pairs(Carril.STARS[origin == "McAllen" and "McAllen" or "Mochis"]) do out[k] = v end end
	out.n = n
	return out
end
-- a rival one has beaten already pays a little, with the games of the arcade (a limit per day)
function Carril.again(n) return 20 + 10 * n end

---------------------------------------------------------------------
-- How a rival runs
---------------------------------------------------------------------
-- start = seconds until it reacts, quick = how fast it gets going (smaller = faster), spurs = from and to which part of the way it
-- sprints and how much faster, tired = its pace after that
local STYLE = {
	puntero = { start = 0.10, quick = 0.80, spurs = { 0.02, 0.36, 1.30 }, tired = 0.95 },
	parejo = { start = 0.24, quick = 0.95, spurs = { 0.46, 0.74, 1.18 }, tired = 1 },
	rematador = { start = 0.32, quick = 1.10, spurs = { 0.68, 1.02, 1.36 }, tired = 1 },
}
local STEP = 1 / 30
local STOP = 32 -- studs/s2 it slows down with behind the line

-- distance, speed and sprint (0 to 1) every STEP seconds, for a horse that is `pace` fast
local function run(style, pace, long)
	local s, v, f, t = 0, 0, 0, 0
	local far, fast, spur = { 0 }, { 0 }, { 0 }
	local arrived
	while #far < 2400 do
		t += STEP
		local at = s / long
		if at < 1 then
			local on = at >= style.spurs[1] and at < style.spurs[2]
			f += ((on and 1 or 0) - f) * STEP / 0.35
			local want = t < style.start and 0 or pace * (on and style.spurs[3] or (at >= style.spurs[2] and style.tired or 1))
			v += (want - v) * math.min(1, STEP / (want < v and 1.3 or (v > pace * 0.8 and 0.7 or style.quick)))
		else
			f += (0 - f) * STEP / 0.3
			v = math.max(0, v - STOP * STEP)
		end
		local before = s
		s += v * STEP
		if not arrived and s >= long then arrived = t - STEP + STEP * (long - before) / (s - before) end
		table.insert(far, s) table.insert(fast, v) table.insert(spur, f)
		if arrived and v <= 0 then break end
	end
	return far, fast, spur, arrived or math.huge
end
-- the plan of a rival that needs `time` seconds from the opening of the doors to the line
function Carril.plan(style, time, long)
	style, long = STYLE[style] or STYLE.parejo, long or Carril.LONG
	local slow, quick = 10, 200
	for _ = 1, 40 do
		local pace = (slow + quick) / 2
		local _, _, _, took = run(style, pace, long)
		if took > time then slow = pace else quick = pace end
	end
	local far, fast, spur, took = run(style, quick, long)
	return { far = far, fast = fast, spur = spur, time = took, pace = quick }
end
-- where it is `t` seconds after the doors opened: distance run, speed, sprint
function Carril.at(plan, t)
	if t <= 0 then return 0, 0, 0 end
	local x = t / STEP
	local i = math.floor(x)
	local n = #plan.far
	if i + 2 > n then return plan.far[n], 0, 0 end
	local k = x - i
	local function mix(list) return list[i + 1] + (list[i + 2] - list[i + 1]) * k end
	return mix(plan.far), mix(plan.fast), mix(plan.spur)
end
-- the time of that day: never the same twice, never far from what the rival is known for. luck = 0 to 1
function Carril.today(rival, luck) return rival.time + (luck - 0.5) * 0.24 end

---------------------------------------------------------------------
-- By how much? seconds between two horses at the line, and how fast the second one was
---------------------------------------------------------------------
local BY = {
	{ 0.05, "una nariz" }, { 0.2, "una cabeza" }, { 0.38, "un pescuezo" }, { 0.75, "medio cuerpo" }, { 1.25, "un cuerpo" }, { 1.75, "cuerpo y medio" },
}
function Carril.lengths(seconds, speed) return math.abs(seconds) * math.max(speed or 45, 20) / Carril.LENGTH end
function Carril.by(bodies)
	for _, b in ipairs(BY) do if bodies < b[1] then return b[2] end end
	if bodies >= 9.5 then return "un titipuchal de cuerpos" end
	return math.floor(bodies + 0.5) .. " cuerpos"
end
-- the judges have to look at the photo
function Carril.photo(bodies) return bodies < 0.2 end
function Carril.clock(seconds) return string.format("%.2f s", seconds) end

return Carril
