-- What the phones show at the drag strip, without the game: how the rival of the house drives up to the line, which lamps of the
-- start lights are on, what La Chispa does, which song the sonidero plays (src/shared/Arranque/House.luau and Strip.luau).
--   lune run house.luau            -> "RESULT: OK"
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Arrancones.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local function load(path, env) return luau.load(fs.readFile(root .. path), { debugName = path, environment = env })() end
local A = load("src/shared/Arrancones.luau", nil)
local nothing = setmetatable({}, { __index = function() return function() end end })
local Shared = { Arrancones = "A", Carrera = { Grounds = "Grounds", Noise = "Noise" } }
local spot = { Parent = { Parent = Shared, Car = "Car" } }
local Noise = load("src/shared/Carrera/Noise.luau", { game = { GetService = function() return nothing end }, Enum = roblox.Enum, Instance = roblox.Instance, Vector3 = V3 })
local function need(what) return what == "A" and A or what == "Noise" and Noise or what == "Grounds" and { new = function() return {} end } or { Folder = "ArranconesCarrera" } end
local env = { game = { GetService = function() return nothing end }, script = spot, require = need, Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum, Instance = roblox.Instance }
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
for _, text in { { "El Alacrán", "EL ALACRÁN" }, { "La Güera", "LA GÜERA" }, { "Doña Chelo", "DOÑA CHELO" } } do check(Strip.upper(text[1]) == text[2], Strip.upper(text[1])) end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
