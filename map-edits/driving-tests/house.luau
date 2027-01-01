-- What the phones show at the drag strip, without the game: how the rival of the house drives up to the line and crosses the other one
-- when the server says, which lamps of the start lights are on, what La Chispa does and the people hear of it, which song the sonidero
-- plays (src/shared/Arranque/House.luau and Strip.luau).
--   lune run house.luau            -> "RESULT: OK"
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Arrancones.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local function load(path, env) return luau.load(fs.readFile(root .. path), { debugName = path, environment = env })() end
local A = load("src/shared/Arrancones.luau", nil)
local Pace = require("../../src/shared/Carrera/Pace")
local nothing = setmetatable({}, { __index = function() return function() end end })
local Noise = load("src/shared/Carrera/Noise.luau", { game = { GetService = function() return nothing end }, Enum = roblox.Enum, Instance = roblox.Instance, Vector3 = V3 })
local moods = {}
local Gente = { mood = function(place, m) moods[place] = m end }
local Shared = { Arrancones = A, Carrera = { Grounds = { new = function() return {} end }, Noise = Noise, Pace = Pace }, Gente = { Gente = Gente }, Upper = require("../../src/shared/Upper") }
-- (a car of the house that only remembers where it was put)
local moved, made = {}, 0
local Car = { Folder = "ArranconesCarrera", new = function(who) made += 1 return { who = who, move = function(_, dt, x, z, look, how) table.insert(moved, { dt = dt, x = x, z = z, speed = how.speed or 0 }) end, destroy = function() end, fade = function() end, throw = function(self) self.thrown = true end } end }
local clock = 50
local spot = { Parent = { Parent = Shared, Car = Car } }
local env = { game = { GetService = function(_, name) return name == "Players" and { GetPlayers = function() return {} end } or nothing end }, script = spot, require = function(what) return what end, Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Instance = roblox.Instance, os = { clock = function() return clock end } }
local House = load("src/shared/Arranque/House.luau", env)
local Strip = load("src/shared/Arranque/Strip.luau", env)
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end return ok end

print("== every rival on its way to every line")
for n, r in A.RIVALS do
	local data = A.CARS[r.car]
	local top, near, burnt = 0, math.huge, 0
	for lane, z in A.LANES do
		local px, pz, plook, pspeed
		local dt = 1 / 120
		for i = 0, math.floor((House.READY + 0.5) / dt) do
			local t = i * dt
			local x, zz, look, speed, steer, burn = House.come(data, r.star, r.go.smoke, lane, t)
			check(math.abs(look.Magnitude - 1) < 1e-3, "the direction has no length")
			check(burn >= 0 and burn <= 1 and speed >= 0 and math.abs(steer) <= 1, "a burn, speed or steering that can't be")
			if px then
				local moved = math.sqrt((x - px) ^ 2 + (zz - pz) ^ 2)
				top = math.max(top, moved / dt)
				check(moved / dt < 62, string.format("%s, lane %d, %.2f s: jumps %.2f studs", r.name, lane, t, moved))
				check(math.abs(moved / dt - (speed + pspeed) / 2) < 3, string.format("%s, lane %d, %.2f s: moves at %.1f, its wheels at %.1f", r.name, lane, t, moved / dt, speed))
				check(look:Dot(plook) > math.cos(math.rad(4)), string.format("%s, lane %d, %.2f s: turns too suddenly", r.name, lane, t))
				if moved > 0.01 then check((x - px) * look.X + (zz - pz) * look.Z > moved * 0.97, string.format("%s, lane %d, %.2f s: drives sideways", r.name, lane, t)) end
			end
			-- on the way in or on the asphalt, and not through whoever stands in the lane beside
			check(x - 4 > 412 and zz > 394 and zz < A.ASPHALT[2] - 3 and (zz > A.ASPHALT[1] + 3 or x < 438), string.format("%s, lane %d, %.2f s: at %.1f %.1f", r.name, lane, t, x, zz))
			for mine = 1, 4 do
				if A.beside(mine) == lane then
					-- mine stands from 441 to 456 in its lane, 3.5 to each side
					local half = math.abs(look.Z) * data.front + 3.4
					local cx, cz = x + look.X * 0, zz
					local inX = cx + math.abs(look.X) * data.front + math.abs(look.Z) * 3.4 > 441.5
					local gap = math.abs(cz - A.LANES[mine]) - 3.5 - half
					if inX then near = math.min(near, gap) end
				end
			end
			burnt = math.max(burnt, burn)
			px, pz, plook, pspeed = x, zz, look, speed
		end
		local x, zz, look, speed = House.come(data, r.star, r.go.smoke, lane, House.READY)
		check(math.abs(x + data.front - (A.START - A.NOSE)) < 0.01 and zz == z and look.X > 0.9999 and speed < 0.01, string.format("%s does not stand on the line of lane %d: nose at %.2f, z %.2f", r.name, lane, x + data.front, zz))
	end
	check(near > 0.4, string.format("%s comes too near to whoever stands beside it: %.2f", r.name, near))
	check((burnt > 0.49) == (r.go.smoke >= 0.5), r.name .. ": burns its tires or not, as it says")
	print(string.format("   %-14s %.0f studs/s at the most, %.1f studs beside me, smoke %.1f", r.name, top, near, burnt))
end
check(House.READY < A.WAIT + A.HOLD[1] - 3 * A.STEP, "it is on the line before the ambers come")

print("== and in the race: over the line exactly when the server says")
for n, r in A.RIVALS do
	local row = ""
	for _, k in { { 48, 26, 1.32, 3, 0 }, { 193, 71.3, 1.62, 5, 1 } } do
		local plan = Pace.rival(A, A.rival(n, "Mochis"), k, 77 * n)
		local said = math.floor(plan.time * 1000 + 0.5) / 1000 + 0.02 -- (a little off, as if this phone had it from somewhere else)
		local gate = { s = "espera", t = 0, c = { 0, 7, 0, 0 }, r = { id = n, lado = "Mochis", c = 3, t = said, k = k, q = 77 * n } }
		local house, dt = House.new(), 1 / 60
		moved = {}
		for i = 1, 400 do -- it comes and waits
			clock += dt
			house:update(dt, { gate = gate, now = clock, lane = 2, mode = "linea", mine = nil })
		end
		check(house.staged and math.abs(house.far + A.NOSE) < 0.01, r.name .. " does not stand on the line")
		gate.s, gate.t = "corre", clock
		local t, crossed, last, back = 0, nil, house.far, 0
		for i = 1, 1500 do
			clock += dt
			t += dt
			house:update(dt, { gate = gate, now = clock, lane = 2, mode = "corre", mine = t })
			if not house.far then break end
			if house.far < last - 1e-6 then back += 1 end
			if not crossed and house.far >= A.LONG then crossed = t - dt * (house.far - A.LONG) / (house.far - last) end
			last = house.far
		end
		check(crossed ~= nil and math.abs(crossed - said) < 0.006, string.format("%s crosses after %.3f s, the server said %.3f", r.name, crossed or -1, said))
		check(back == 0 and last < A.LONG + A.ROOM + 1, string.format("%s: backwards, or stops only after %.0f studs", r.name, last - A.LONG))
		-- (on the way in it comes from the side)
		for i, m in moved do if i > 400 and math.abs(m.z - A.LANES[3]) > 0.01 then check(false, r.name .. " leaves its lane") break end end
		row ..= string.format("  %6.3f of %6.3f s%s", crossed or -1, said, house.car and house.car.thrown and ", parachute" or "")
	end
	print(string.format("   %-14s%s", r.name, row))
end

print("== one car for each race")
do
	-- the word of the server comes a little late: "listos" is still there while it already runs
	local house, dt = House.new(), 1 / 60
	local gate = { s = "espera", t = 0, c = { 0, 7, 0, 0 }, r = { id = 1, lado = "Mochis", c = 3, t = 12, k = { 48, 26, 1.32, 3, 0 }, q = 5 } }
	local function run(state, seconds, mode, mine)
		gate.s = state
		for _ = 1, math.floor(seconds / dt) do
			clock += dt
			house:update(dt, { gate = gate, now = clock, lane = 2, mode = mode, mine = mine and clock - gate.t or nil })
		end
	end
	made = 0
	for n = 1, 3 do
		run("espera", 3, "linea")
		gate.t = clock + 4
		run("listos", 4, "linea")
		local car = house.car
		run("listos", 0.25, "corre", true)
		run("corre", 11, "corre", true)
		check(made == n and car ~= nil and house.car == car, string.format("race %d: %d cars so far, %s one at the line as at the start", n, made, house.car == car and "the same" or "another"))
		run("foto", 4, "frena")
	end
	print("   " .. made .. " cars in 3 races")
end

print("== the lights")
local KINDS = { "PreStage", "Stage", "Amber1", "Amber2", "Amber3", "Green", "Red" }
local function lit(used, up, red, left)
	local l = {}
	for _, k in KINDS do if Strip.lit(k, used, up, red, left) then table.insert(l, k) end end
	return table.concat(l, " ")
end
for _, q in {
	{ false, false, false, nil, "" }, { true, false, false, nil, "PreStage" }, { true, true, false, nil, "PreStage Stage" },
	{ true, true, false, 3, "PreStage Stage" }, { true, true, false, 1.45, "PreStage Stage Amber1" }, { true, true, false, 0.9, "PreStage Stage Amber1 Amber2" },
	{ true, true, false, 0.1, "PreStage Stage Amber1 Amber2 Amber3" }, { true, true, false, 0, "PreStage Stage Green" }, { true, true, true, 0.8, "PreStage Stage Red" },
	{ true, true, true, -1, "PreStage Stage Red" }, { true, false, false, -2, "PreStage Green" }, { true, false, false, -6, "PreStage" }, { false, false, false, -1, "" },
} do
	local got = lit(q[1], q[2], q[3], q[4])
	check(got == q[5], string.format("used %s, up %s, red %s, %s s: '%s' instead of '%s'", tostring(q[1]), tostring(q[2]), tostring(q[3]), tostring(q[4]), got, q[5]))
end

print("== La Chispa")
local seen = {}
for i = 0, 600 do
	local left = 4 - i / 100
	local p = Strip.pose(left > 0 and "listos" or "corre", left)
	if seen[#seen] ~= p then table.insert(seen, p) end
end
check(table.concat(seen, " ") == "1 2 3 4 5" or table.concat(seen, " ") == "1 2 3 4 5 1", "her poses come in this order: " .. table.concat(seen, " "))
check(Strip.pose("libre", 0) == 1 and Strip.pose("espera", 0) == 1 and Strip.pose("foto", 0) == 1, "she waits while nobody runs")
check(Strip.pose("listos", 0.01) == 4 and Strip.pose("corre", 0) == 5, "the flags fall with the green light")

print("== what the people hear")
do
	local strip = setmetatable({ mood = {}, heat = 0.4 }, { __index = Strip })
	local function hear(state, c, up, left, lead)
		strip:people(0.1, { gate = { s = state, c = c or { 0, 0, 0, 0 } }, left = left, up = up or { false, false, false, false } }, lead, 1)
		return moods.pista
	end
	local m = hear("espera", { 0, 7, 0, 0 })
	check(m.call == 0.5 and m.focus ~= nil and m.pose == 1, "somebody is on the way to the line")
	m = hear("espera", { 0, 7, 0, 0 }, { false, true, false, false })
	check(m.call == 1, "and stands there now")
	for _ = 1, 30 do m = hear("espera", { 0, 7, 0, 0 }, { false, true, false, false }) end
	check(m.call == 0, "El Bujías is done with that one")
	m = hear("listos", { 0, 7, 0, 0 }, nil, 1)
	check(m.pose == 4, "the flags are up")
	m = hear("corre", { 0, 7, 0, 0 }, nil, -1, 700)
	check(m.pose == 5 and m.lead ~= nil and math.abs(m.lead.X - 700) < 0.01 and m.focus == nil, "they look at whoever is first")
	check(hear("libre").lead == nil, "and after that at nobody")
end

print("== the sonidero")
local round, silent, last, changes = 0, 0, nil, 0
for _, q in Noise.SONIDERO do round += q[2] + 2 end
for i = 0, math.floor(round * 10) do
	local t = 5 * round + i / 10 + 0.001
	local song, at = Strip.playing(t)
	if song then
		check(at >= 0 and at < Noise.SONIDERO[song][2], "behind the end of a song")
		if last and last ~= song then changes += 1 end
		last = song
	else silent += 0.1 end
end
check(changes == #Noise.SONIDERO or changes == #Noise.SONIDERO - 1, "one song after the other: " .. changes)
check(math.abs(silent - 2 * #Noise.SONIDERO) < 0.5, string.format("%.1f s of silence in a round of %.0f", silent, round))
for _, text in { { "El Alacrán", "EL ALACRÁN" }, { "La Güera", "LA GÜERA" }, { "Doña Chelo", "DOÑA CHELO" } } do check(Shared.Upper(text[1]) == text[2], Shared.Upper(text[1])) end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
