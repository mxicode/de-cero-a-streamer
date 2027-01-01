--[[
  DE CERO A STREAMER - Carril Los Mochis, the horse track (map edit 018)
  Its measures, its stalls and the rivals of the house. The builder of the map (map-edits/018_horse_track), the server
  (src/server/Carril) and the phones (src/client/Carril) all read them here, so they can't disagree. No Roblox types on
  purpose: the builder and the tests run this file without Roblox.

  The race: 200 varas (603 studs) straight on, from the gate in the east (START) to the line at the stands (FINISH), 1 to 6
  horses. Whoever is alone runs against a horse of the house. It is a fair race ("carrera pareja"): all horses are exactly as
  strong as each other, and who rides better wins (Carrera/Pace has the rules, for me and for the rival). Where a rival is at
  every moment is worked out the same way on the server and on every phone. Everybody pays nothing, nobody bets anything: one
  races for the prize of beating each rival once.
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
Carril.RULES = "HORSES"                          -- of Carrera/Pace
Carril.ROOM = 118                                -- studs behind the line in which a horse of the house slows down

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
-- The rivals, one after the other. prize = the first time one beats it. Every horse is exactly as strong as mine; what makes the
-- difference is who rides it:
-- drive: react = seconds until it is off; off = how far its rider is from the beat (seconds), early = how many of those come too soon
-- (0..1), miss = how many he forgets; spurs (nitro) = when (-1 = right out of the gate, 0 = as soon as it has found its rhythm,
-- 1 = as late as it can be), how much of them (Carrera/Pace).
-- Against a perfect ride La Chancla loses about two and a half seconds, the star a quarter of one (driving-tests/pace.luau).
-- weak = what one has to know about them
---------------------------------------------------------------------
Carril.RIVALS = {
	{ id = "chancla", name = "La Chancla", rider = "Don Beto", prize = 100,
		says = "Dicen que ya se jubiló dos veces… y aquí sigue.", weak = "Sale tarde y pierde el paso",
		drive = { react = 0.75, off = 0.20, early = 0.3, miss = 0.10, nitro = { 0.6, 0.65 } },
		coat = { body = { 158, 156, 152 }, legs = { 112, 110, 108 }, mane = { 214, 212, 208 } }, silk = { { 238, 236, 228 }, { 120, 84, 52 } } },
	{ id = "churro", name = "El Churro", rider = "El Güero", prize = 150,
		says = "Sale como cohete y se le acaba la pila a medio carril.", weak = "Se gasta las espuelas en la puerta: aguántalo",
		drive = { react = 0.25, off = 0.18, early = 0.7, miss = 0.10, nitro = { -1, 0.8 } },
		coat = { body = { 198, 146, 78 }, legs = { 222, 190, 140 }, mane = { 246, 232, 200 } }, silk = { { 255, 196, 30 }, { 24, 92, 190 } } },
	{ id = "comadre", name = "La Comadre", rider = "Lupita", prize = 200,
		says = "Se hace la dormida y remata al final. No te confíes.", weak = "Guarda todo para el final: sácale ventaja",
		drive = { react = 0.45, off = 0.15, early = 0.2, miss = 0.04, nitro = { 1, 0.9 } },
		coat = { body = { 104, 58, 34 }, legs = { 28, 22, 20 }, mane = { 20, 16, 15 } }, silk = { { 236, 60, 140 }, { 255, 255, 255 } } },
	{ id = "tamarindo", name = "El Tamarindo", rider = "El Flaco", prize = 300,
		says = "Parejo de la puerta a la raya: no regala nada.", weak = "Parejo todo el camino: no pierdas el paso",
		drive = { react = 0.35, off = 0.13, early = 0.5, miss = 0.03, nitro = { 0.4, 1 } },
		coat = { body = { 146, 70, 30 }, legs = { 240, 236, 228 }, mane = { 168, 92, 44 } }, silk = { { 22, 130, 70 }, { 250, 214, 60 } } },
	{ id = "chamuco", name = "El Chamuco", rider = "El Zurdo", prize = 450,
		says = "Nadie lo ha alcanzado saliendo de la puerta.", weak = "Sale con la campana: tú también tienes que salir",
		drive = { react = 0.20, off = 0.12, early = 0.6, miss = 0.02, nitro = { 0, 1 } },
		coat = { body = { 30, 27, 28 }, legs = { 22, 20, 21 }, mane = { 12, 10, 11 } }, silk = { { 206, 22, 26 }, { 20, 18, 20 } } },
	{ id = "fantasma", name = "El Fantasma", rider = "¿Quién sabe?", prize = 700,
		says = "Llega de noche, corre, y nadie sabe de dónde lo traen.", weak = "Remata como nadie: llega adelante a los últimos metros",
		drive = { react = 0.27, off = 0.09, early = 0.3, miss = 0, nitro = { 1, 1 } },
		coat = { body = { 236, 234, 228 }, legs = { 206, 204, 200 }, mane = { 252, 252, 250 } }, silk = { { 24, 24, 28 }, { 24, 24, 28 } } },
	-- the star of the other side of the border: who that is depends on where one comes from (Carril.star)
	{ id = "estrella", name = "?", rider = "?", prize = 1200, star = true, weak = "Nunca pierde el paso: tú tampoco puedes",
		drive = { react = 0.17, off = 0.075, early = 0.5, miss = 0, nitro = { 0.2, 1 } } },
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
