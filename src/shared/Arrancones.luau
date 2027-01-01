--[[
  DE CERO A STREAMER - Arrancones Los Mochis, the drag strip (map edit 019)
  Its measures, its lanes and the rivals of the house. The builder of the map (map-edits/019_arrancones), the server
  (src/place/ServerScriptService/ArranconesCarrera) and the phones (src/client/Arrancones, src/shared/Arranque) all read them here, so
  they can't disagree. No Roblox types on purpose: the builder and the tests run this file without Roblox.

  The race: 524 studs straight on, from the white line (START) to the gantry (FINISH), 1 to 4 vehicles of any kind. Whoever is alone runs
  against a car of the house. A rival runs by a plan (Arrancones.plan): how far it is at every moment is worked out the same way on the
  server and on every phone, from the rival, its time of that day and nothing else. Everybody pays nothing, nobody bets anything: one
  races for the prize of beating each rival once.
]]
local Arrancones = {}

---------------------------------------------------------------------
-- Where (studs; x east, z south). The race goes east: x gets bigger
---------------------------------------------------------------------
Arrancones.START, Arrancones.FINISH = 456, 980
Arrancones.LONG = Arrancones.FINISH - Arrancones.START
Arrancones.LANES = { 451, 465, 479, 493 }          -- the middle of each lane; number 1 is the one in the north, next to the way back
Arrancones.DUEL = { 2, 3 }                         -- two of them run here, left and right of the yellow line
Arrancones.HALF = 7                                -- half a lane
Arrancones.ASPHALT = { 444, 500 }
Arrancones.YELLOW = 472
Arrancones.FLOOR = 0.4                             -- top of the asphalt
Arrancones.GROUND = 0.2                            -- top of the earth next to it
Arrancones.TREES = { { 468, 458 }, { 468, 486 } }  -- the start lights: one between lanes 1 and 2, one between 3 and 4
Arrancones.FLAG = { 471, 472 }                     -- La Chispa, who starts the race, on the yellow line
Arrancones.BUJIAS = { 430.4, 513.4 }               -- El Bujías, who puts one on the line
Arrancones.PAD = { 412.6, 431.6, 449, 479 }        -- the winner's photo: x1, x2, z1, z2 (the vehicle stands across it, nose to the strip)
Arrancones.BURN = { 434, 450 }                     -- here the tires get warm
Arrancones.STOP = 1128                             -- nobody of the house rolls further than this (the sand begins at 1160)
Arrancones.AREA = { 326, 1200, 380, 588 }          -- all of it: x1, x2, z1, z2
Arrancones.SPLITS = { 65, 262 }                    -- where the time is taken on the way: 60 feet, and half of it
Arrancones.NOSE = 0.5                              -- a front bumper stands this far behind the line
Arrancones.HORSE = 3.9                             -- (on horseback the nose counts: this far from the middle of the horse)

Arrancones.LEAST = 3.7                             -- seconds: nothing on wheels is faster than that, whatever one buys for it (a Toro with
                                                   -- everything and a perfect start: 3.9)

-- the lane of the rival of the house next to somebody who stands in this one: together in the middle if it can be
function Arrancones.beside(lane) return ({ 2, 3, 2, 3 })[lane] end
function Arrancones.laneOf(z)
	for i, at in ipairs(Arrancones.LANES) do if math.abs(z - at) <= Arrancones.HALF then return i end end
	return nil
end
function Arrancones.inside(area, x, z) return x >= area[1] and x <= area[2] and z >= area[3] and z <= area[4] end

-- the color of each lane on the boards and on the screen: back, letters
Arrancones.COLOR = {
	{ { 204, 32, 34 }, { 255, 255, 255 } }, { { 250, 200, 28 }, { 20, 20, 22 } }, { { 26, 110, 214 }, { 255, 255, 255 } }, { { 22, 148, 76 }, { 255, 255, 255 } },
}

---------------------------------------------------------------------
-- The start
---------------------------------------------------------------------
Arrancones.WAIT = 4            -- seconds the others get to come once somebody stands on the line (meanwhile one warms one's tires)
Arrancones.WAIT_MORE = 12      -- the most, while somebody else is on the way to the line
Arrancones.HOLD = { 2.9, 4.3 } -- everybody is there: green comes after this long, nobody knows when...
Arrancones.STEP = 0.5          -- ...but three ambers come before it, this far apart
Arrancones.EARLY = 0.5         -- gas before green: the red light goes on, and this much is lost
Arrancones.LIMIT = 30          -- seconds before a car counts as not arrived
Arrancones.REVENGE = 14        -- seconds the slip with the result stays (REVANCHA)
Arrancones.PERFECT = 0.15      -- a reaction quicker than this is one to be proud of

-- which lamp is on. left = seconds until green (below 0: after it). -> how many of the three ambers, green
function Arrancones.lamps(left)
	if left <= 0 then return 3, true end
	local n = 3 - math.ceil(left / Arrancones.STEP) + 1
	return math.clamp(n, 0, 3), false
end

---------------------------------------------------------------------
-- The rivals, one after the other. time = seconds from green to the line, reaction and all; prize = the first time one beats it.
-- A motorcycle with nothing bought for it needs 12.4 (a reaction of a quarter of a second included), 11.1 with its own nitro used well;
-- with half of what the garage sells 8.0, with everything 7.2. A Pony 6.6 and 5.6, with everything 4.9; a Toro 5.95 and 5.05, with
-- everything 4.3 (map-edits/driving-tests/arrancones.luau, and the same in the real game: cloud/strip.luau WHAT=times). The first one is
-- for somebody who has never been there: late at the green light, no nitro, and still ahead at the line.
-- car = its model (map-edits/019_arrancones/cars.py), paint = the color of its body.
-- go: react = until it moves; quick = how hard it pulls against its own top speed; shifts = where it changes gear (parts of the top speed),
-- each one takes `shift` seconds; nitro = from and to which part of the way, how much faster; fade = its top speed in the last part;
-- lift = how high the front goes at the start; smoke = of its tires; parachute = opens one behind the line
---------------------------------------------------------------------
Arrancones.RIVALS = {
	{ id = "pulga", name = "La Pulga", rider = "Doña Chelo", car = "Pulga", time = 13.2, prize = 150, paint = { 96, 196, 204 },
		says = "Vengo del mandado, mijo. Pero a ti sí te gano.", lost = "¡Ay, se me cayeron los jitomates!", won = "¿Viste, mijo? Y con el mandado arriba.",
		go = { react = 0.48, quick = 0.56, shifts = { 0.34, 0.66 }, shift = 0.42, lift = 0.02, smoke = 0.1 } },
	{ id = "cafetera", name = "La Cafetera", rider = "Don Toño", car = "Cafetera", time = 11.8, prize = 200, paint = { 244, 238, 214 },
		says = "Un millón de kilómetros y nomás echa tantito humo.", lost = "Es que ya le tocaba su agua, pobrecita.", won = "¿Lo espero, joven? Yo ya llegué.",
		go = { react = 0.40, quick = 0.50, shifts = { 0.30, 0.58, 0.84 }, shift = 0.36, lift = 0.02, smoke = 0.15, steam = true } },
	{ id = "bala", name = "El Bala", rider = "El Pollo", car = "Bala", time = 10.4, prize = 250, paint = { 30, 110, 226 },
		says = "Le puse alerón. Con eso ya corre más.", lost = "El alerón venía flojo, compa.", won = "¿Qué te dije del alerón?",
		go = { react = 0.34, quick = 0.50, shifts = { 0.30, 0.54, 0.78 }, shift = 0.2, nitro = { 0.34, 0.60, 1.16 }, lift = 0.03, smoke = 0.7 } },
	{ id = "consentida", name = "La Consentida", rider = "La Güera", car = "Consentida", time = 9.3, prize = 400, paint = { 224, 28, 120 },
		says = "Esta troca la armé yo, tornillo por tornillo.", lost = "Bien corrido. Le muevo tantito y nos vemos.", won = "Tornillo por tornillo, compa.",
		go = { react = 0.22, quick = 0.66, shifts = { 0.44, 0.78 }, shift = 0.16, fade = 0.93, lift = 0.13, smoke = 0.9 } },
	{ id = "caprichito", name = "El Caprichito", rider = "El Junior", car = "Caprichito", time = 8.1, prize = 600, paint = { 240, 240, 244 },
		says = "Mi papá me compró el más caro.", lost = "Le voy a decir a mi papá.", won = "Lo caro se nota, ¿verdad?",
		go = { react = 0.62, quick = 0.46, shifts = { 0.26, 0.46, 0.66, 0.85 }, shift = 0.08, nitro = { 0.52, 0.98, 1.14 }, lift = 0.02, smoke = 0.3 } },
	{ id = "alacran", name = "El Alacrán", rider = "El Tuercas", car = "Alacran", time = 6.9, prize = 900, paint = { 232, 112, 24 },
		says = "Si ves mis calaveras, ya perdiste.", lost = "Me picaste, compa. Respeto.", won = "El alacrán no avisa: pica.",
		go = { react = 0.20, quick = 0.50, shifts = { 0.36, 0.64, 0.88 }, shift = 0.14, nitro = { 0.58, 0.94, 1.12 }, lift = 0.16, smoke = 1, flames = true, parachute = true } },
	-- the star of the other side of the border: who that is depends on where one comes from (Arrancones.STARS)
	{ id = "estrella", name = "?", rider = "?", car = "Dragster", time = 5.1, prize = 1500, star = true,
		go = { react = 0.18, quick = 0.44, shifts = { 0.52 }, shift = 0.08, lift = 0.10, smoke = 1, flames = true, parachute = true } },
}
Arrancones.STARS = {
	McAllen = { name = "La Chuparrosa", rider = "Marisol «La Voladora»", paint = { 20, 150, 110 }, suit = { 226, 34, 120 },
		says = "La más rápida de Sinaloa. Nadie de Texas le ha visto la cara.", lost = "¡Órale! Ya tienes quien te cuente en Los Mochis.", won = "Vuela, vuela… y ya no la viste." },
	Mochis = { name = "Texas Tornado", rider = "Randy «El Tejano»", paint = { 24, 62, 158 }, suit = { 206, 26, 40 },
		says = "Vino desde McAllen nomás a ganarte en tu casa.", lost = "¡No way! Me llevo la mala noticia a McAllen.", won = "Everything is bigger in Texas, compa." },
}
-- rival number n for somebody from this side ("McAllen" or "Mochis"), complete
function Arrancones.rival(n, origin)
	local r = Arrancones.RIVALS[n]
	if not r then return nil end
	local out = {}
	for k, v in pairs(r) do out[k] = v end
	if r.star then for k, v in pairs(Arrancones.STARS[origin == "McAllen" and "McAllen" or "Mochis"]) do out[k] = v end end
	out.n = n
	return out
end
-- a rival one has beaten already pays a little, with the games of the arcade and the horse races (a limit per day)
function Arrancones.again(n) return 20 + 10 * n end

-- their models: where the axles are (z, minus = in front), how big the wheels, how far out; where the driver sits; how long in front and behind
-- (the middle of a car is between its axles on the ground; map-edits/019_arrancones/cars.py, WHEELS). sound, idle, redline = its engine
-- (Vehicle/Engines)
Arrancones.CARS = {
	Pulga = { zf = -4.35, zr = 4.15, rf = 1.15, rr = 1.45, xf = 2.62, xr = 2.62, seat = { -1.05, 1.2, 0.95 }, front = 7.1, back = 7.4, pipes = { { 1.0, 1.35, 7.3 }, { -1.0, 1.35, 7.3 } }, sound = "AIRE", idle = 850, redline = 4700 },
	Cafetera = { zf = -5.0, zr = 4.7, rf = 1.2, rr = 1.25, xf = 2.78, xr = 2.75, seat = { -1.3, 1.35, 0.55 }, front = 8.6, back = 8.8, pipes = { { 1.9, 0.9, 8.8 } }, sound = "VIEJO", idle = 780, redline = 5400 },
	Bala = { zf = -4.75, zr = 4.25, rf = 1.25, rr = 1.25, xf = 3.0, xr = 3.0, seat = { -1.2, 1.05, 0.7 }, front = 8.2, back = 7.2, pipes = { { 1.9, 1.1, 7.3 } }, sound = "TURBO4", idle = 900, redline = 7000 },
	Consentida = { zf = -5.9, zr = 5.3, rf = 1.15, rr = 1.62, xf = 3.05, xr = 2.4, seat = { -1.25, 1.15, 0.35 }, front = 9.4, back = 9.0, pipes = { { -2.9, 1.0, 2.4 }, { 2.9, 1.0, 2.4 } }, sound = "V8OPEN", idle = 820, redline = 6000 },
	Caprichito = { zf = -5.1, zr = 4.7, rf = 1.28, rr = 1.38, xf = 3.05, xr = 3.05, seat = { -1.2, 0.72, 0.2 }, front = 8.8, back = 8.2, pipes = { { 1.0, 1.3, 8.1 }, { -1.0, 1.3, 8.1 } }, sound = "V12", idle = 1000, redline = 8600 },
	Alacran = { zf = -5.5, zr = 5.1, rf = 1.22, rr = 1.55, xf = 3.0, xr = 2.95, seat = { -1.25, 1.15, 0.95 }, front = 9.2, back = 8.7, pipes = { { 1.95, 1.0, 8.8 }, { -1.95, 1.0, 8.8 } }, sound = "V8OPEN", idle = 900, redline = 6600 },
	Dragster = { zf = -15.2, zr = 5.6, rf = 0.95, rr = 2.15, xf = 1.6, xr = 2.75, seat = { 0, 1.0, -1.5 }, front = 17.0, back = 12.0, pipes = { { 2.35, 3.15, 2.0 }, { -2.35, 3.15, 2.0 }, { 2.35, 3.15, 3.6 }, { -2.35, 3.15, 3.6 } }, sound = "V8OPEN", idle = 1050, redline = 7400 },
}

---------------------------------------------------------------------
-- How a rival runs
---------------------------------------------------------------------
local TICK = 1 / 30
local function push(x) return x < 1 and 1 - x ^ 1.7 or -(x - 1) * 4 end

-- distance, speed, nitro (0 to 1), gear and shifting (1 = the clutch is down) every TICK seconds, for a car that is `pace` fast
local function run(go, pace, long, room)
	local s, v, f, t, gear, cut = 0, 0, 0, 0, 1, 0
	local out = { far = { 0 }, fast = { 0 }, nitro = { 0 }, gear = { 1 }, cut = { 0 } }
	local arrived, cross, stop
	while #out.far < 2400 do
		t += TICK
		if not arrived then
			local at = s / long
			local n = go.nitro
			local on = n ~= nil and at >= n[1] and at < n[2]
			f += ((on and 1 or 0) - f) * TICK / 0.18
			local top = pace * (1 + (n and n[3] - 1 or 0) * f) * (go.fade and at > 0.6 and 1 - (1 - go.fade) * math.min(1, (at - 0.6) / 0.25) or 1)
			local pull = pace * go.quick * (1 + (n and (n[3] - 1) * 3 or 0) * f) * push(v / top)
			if t < go.react then pull = 0 else pull *= math.min(1, (t - go.react) / 0.22) end
			cut = math.max(0, cut - TICK)
			if go.shifts[gear] and v >= go.shifts[gear] * pace then gear += 1 cut = go.shift end
			if cut > 0 and pull > 0 then pull *= 0.12 end
			v = math.max(0, v + pull * TICK)
		else
			f += (0 - f) * TICK / 0.12
			cut = 0
			if t - arrived > 0.3 then v = math.max(0, v - stop * TICK) end
			while gear > 1 and v < go.shifts[gear - 1] * pace * 0.7 do gear -= 1 end
		end
		local before = s
		s += v * TICK
		if not arrived and s >= long then
			arrived = t - TICK + TICK * (long - before) / math.max(s - before, 1e-6)
			cross = v
			-- brakes, and a parachute if that is not enough: it stands still before the room behind the line ends
			stop = math.max(30, v * v / (2 * math.max(20, room - v * 0.36)))
		end
		table.insert(out.far, s) table.insert(out.fast, v) table.insert(out.nitro, f) table.insert(out.gear, gear) table.insert(out.cut, cut > 0 and 1 or 0)
		if arrived and v <= 0 then break end
	end
	out.time, out.cross = arrived or math.huge, cross or v
	return out
end
-- the plan of a rival that needs `time` seconds from green to the line. go = as in RIVALS
function Arrancones.plan(go, time, long)
	long = long or Arrancones.LONG
	local room = Arrancones.STOP - Arrancones.FINISH
	local slow, quick = 10, 420
	for _ = 1, 40 do
		local pace = (slow + quick) / 2
		if run(go, pace, long, room).time > time then slow = pace else quick = pace end
	end
	local p = run(go, quick, long, room)
	p.pace, p.go, p.long = quick, go, long
	return p
end
-- where it is `t` seconds after green: distance run, speed, nitro, gear, how fast the engine turns (0 to 1), how hard it pulls (studs/s2)
function Arrancones.at(plan, t)
	local go = plan.go
	if t <= 0 then return 0, 0, 0, 1, 0.3, 0 end
	local x = t / TICK
	local i = math.floor(x)
	local n = #plan.far
	if i + 2 > n then return plan.far[n], 0, 0, 1, 0.14, 0 end
	local k = x - i
	local function mix(list) return list[i + 1] + (list[i + 2] - list[i + 1]) * k end
	local v, gear = mix(plan.fast), plan.gear[i + 1]
	local low = gear > 1 and go.shifts[gear - 1] * plan.pace or 0
	local high = (go.shifts[gear] or 1.04) * plan.pace
	local rpm = gear == 1 and math.max(0.62, v / high) or 0.62 + 0.38 * (v - low) / math.max(high - low, 1)
	if t > plan.time then rpm = 0.2 + 0.5 * v / plan.pace end
	if plan.cut[i + 1] > 0 then rpm *= 0.8 end
	return mix(plan.far), v, mix(plan.nitro), gear, math.clamp(rpm, 0.14, 1), (plan.fast[i + 2] - plan.fast[i + 1]) / TICK
end
-- what its slip says: reaction, the two splits and the line (seconds since green, so whoever has the smaller number was ahead there),
-- speed at the line
function Arrancones.slip(plan)
	local out = { react = plan.go.react, time = plan.time, speed = plan.cross }
	for n, far in ipairs(Arrancones.SPLITS) do
		for i = 2, #plan.far do
			if plan.far[i] >= far then
				local a, b = plan.far[i - 1], plan.far[i]
				out[n] = (i - 2 + (far - a) / math.max(b - a, 1e-6)) * TICK
				break
			end
		end
	end
	return out
end
-- the time of that day: never the same twice, never far from what the rival is known for. luck = 0 to 1
function Arrancones.today(rival, luck) return rival.time + (luck - 0.5) * 0.2 end

---------------------------------------------------------------------
-- By how much? seconds between two cars at the line, and how fast the second one was
---------------------------------------------------------------------
Arrancones.CAR = 14.5 -- "un carro"
local BY = { { 0.03, "un pelito" }, { 0.13, "una defensa" }, { 0.38, "el puro cofre" }, { 0.75, "medio carro" }, { 1.25, "un carro" }, { 1.75, "carro y medio" } }
function Arrancones.cars(seconds, speed) return math.abs(seconds) * math.max(speed or 60, 30) / Arrancones.CAR end
function Arrancones.by(cars)
	for _, b in ipairs(BY) do if cars < b[1] then return b[2] end end
	if cars >= 9.5 then return "un titipuchal de carros" end
	return math.floor(cars + 0.5) .. " carros"
end
-- nobody could see who was first
function Arrancones.close(cars) return cars < 0.13 end
function Arrancones.clock(seconds) return string.format("%.3f", seconds) end

return Arrancones
