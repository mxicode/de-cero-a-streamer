-- Driving one of the real vehicles (the simulation) in a race by the rules of src/shared/Carrera/Pace.luau: the tests pace.luau,
-- arrancones.luau and carril.luau use it. Not a test itself.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local root = fs.isFile("src/shared/Arrancones.luau") and "" or "../../"
local Pace = require("../../src/shared/Carrera/Pace")
local Carril = require("../../src/shared/Carril")
local Sim = require("./sim")
local Specs = Sim.Specs
local Racing = {}
Racing.Mine = luau.load(fs.readFile(root .. "src/shared/Carrera/Mine.luau"), {
	debugName = "Mine", environment = { script = { Parent = { Pace = "Pace" } }, require = function() return Pace end },
})()
local Mine = Racing.Mine

-- what a vehicle has with this in it. full = { engine, turbo, level of its nitro }
local MOTOR, TURBO = { [0] = 0, 0.10, 0.20, 0.33 }, { [0] = 0, 0.25, 0.55 }
function Racing.attributes(key, full)
	local a = Specs.Stock[key]
	local N = Specs.bottle(key, full[3])
	return { MaxSpeed = math.floor(a.speed * (1 + MOTOR[full[1]]) + 0.5), BaseMaxSpeed = a.speed, BaseAccel = a.accel, Accel = a.accel * (1 + TURBO[full[2]]), NitroPower = N.power, NitroTime = N.time, NitroNivel = full[3] }, N
end
function Racing.strength(key, full) return Pace.strength((Racing.attributes(key, full))) end
Racing.SETUPS = { { 0, 0, 1 }, { 1, 1, 2 }, { 2, 1, 3 }, { 3, 2, 4 } }
Racing.KEYS = { "Moto", "Cuatrimoto", "Razer", "Arenero", "Canam", "RazerXP", "MamalonaUsada", "Raptor", "Resortera", "Pony", "Toro" }

-- from the line to the line with perfect presses, a quarter of a second late at the start. brake = after this many seconds half a second
-- of brake. Returns seconds, its reaction, its strength, its run (Mine), { speed at the line, studs it was away from where it should be,
-- degrees its nose went up, studs to the side, how many presses, how many of them perfect, the vehicle }
function Racing.run(track, key, full, fps, brake)
	local attr, N = Racing.attributes(key, full)
	local s = Pace.strength(attr)
	local v = Sim.vehicle(key, attr, Sim.worlds.flat(track == Carril and "dirt" or "asphalt"), {})
	local dt = 1 / fps
	for _ = 1, fps do Sim.frame(v, dt, { hand = 1 }) end
	local start, side, t = v.pos.z, v.pos.x, 0
	local mine, react = nil, nil
	local bottle = { on = false, charge = 1 }
	local left, last, off, pitch, drift, perfect, presses = N.time, 0, 0, 0, 0, 0, 0
	local pressed = false
	while t < 60 do
		local far = start - v.pos.z
		if far >= track.LONG then
			local took = t - dt * (1 - (track.LONG - last) / (far - last))
			return took, react, s, mine, { speed = Sim.speed(v), off = off, pitch = pitch, drift = drift, perfect = perfect, presses = presses, v = v }
		end
		last = far
		local q = { gas = 0, brake = 0, hand = 0, steer = 0 }
		if not react and t >= 0.25 then
			react = t
			mine = Mine.new(Pace[track.RULES], s, track.LONG, "CAMBIO")
			q.press = true
		end
		if mine then
			local call = mine.call
			-- presses when the marks meet (once for each)
			if call.due and call.due <= dt / 2 and not pressed then q.press, pressed = true, true elseif not call.due or call.due > 0.1 then pressed = false end
			if call.nitro and left > 0 then bottle.on = true end
			if bottle.on then
				left -= dt
				bottle.charge = math.max(0, left / N.time)
				if left <= 0 then bottle.on = false end
			end
			if brake and t > brake and t < brake + 0.5 then q.brake = 1 end
			mine:frame(dt, far, Sim.speed(v), q, bottle)
			if mine.news then
				presses += 1
				if mine.news[1] == "perfecto" then perfect += 1 end
			end
			if bottle.on then q.nitro, q.nitroPower, q.nitroAccel, q.nitroPush = true, N.power, N.accel, N.push end
		else q.hand = 1 end
		Sim.frame(v, dt, q)
		t += dt
		if mine and not brake then off = math.max(off, math.abs(mine.pace.far - (start - v.pos.z) - Mine.Behind * (1 - math.min(1, mine.pace.far / 20)))) end
		pitch, drift = math.max(pitch, math.abs(Sim.pitch(v))), math.max(drift, math.abs(v.pos.x - side))
	end
	return 99
end

-- behind the line while one looks at the photo finish (Mine.halt), a little crooked when it begins. -> studs until it stands (and how
-- far it still moves after that), studs to the side, seconds until then. thumb = somebody steers all the time
function Racing.halt(v, brake, thumb)
	local a = math.rad(2)
	local function turn(q) return vector.create(q.x * math.cos(a) + q.z * math.sin(a), q.y, q.z * math.cos(a) - q.x * math.sin(a)) end
	v.right, v.back, v.vel = turn(v.right), turn(v.back), turn(v.vel)
	local from, side, far, stood, rest, t, dt = v.pos.z, v.pos.x, 0, nil, 0, 0, 1 / 60
	for _ = 1, 60 * 12 do
		t += dt
		local q = { gas = 0, brake = 0, hand = 0, steer = thumb or 0 }
		Mine.halt(q, Sim.speed(v), brake, -v.back.x, v.pos.x - side)
		Sim.frame(v, dt, q)
		far = math.max(far, math.abs(v.pos.x - side))
		if not stood and math.abs(Sim.speed(v)) < 0.5 then stood = { from - v.pos.z, t } end
		if stood then
			rest = math.max(rest, math.abs(from - v.pos.z - stood[1]))
			if t > stood[2] + 3 then break end
		end
	end
	return stood and stood[1] or 999, rest, far, stood and stood[2] or 99
end
return Racing
