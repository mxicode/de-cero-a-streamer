-- The drag strip, without Roblox: are its rivals complete, and how much room does every vehicle need behind the line? (The rules of the
-- races, who beats whom and every vehicle's times: pace.luau)
--   lune run arrancones.luau            -> tables and "RESULT: OK"
local A = require("../../src/shared/Arrancones")
local Carrera = require("./racing")
local Sim = require("./sim")
local process = require("@lune/process")
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end return ok end

print("== the rivals")
for n, one in A.RIVALS do
	for _, side in one.star and { "McAllen", "Mochis" } or { "Mochis" } do
		local r = A.rival(n, side)
		check(r.name ~= "?" and r.rider ~= "?" and r.says and r.lost and r.won and r.weak and r.paint and r.drive and r.go and A.CARS[r.car], "rival " .. n .. " is not complete")
		print(string.format("   %d %-14s %-20s $%-5d %s", n, r.name, r.rider, r.prize, r.weak))
	end
end

---------------------------------------------------------------------
-- behind the line: what Run does (brakes until 40 studs/s or 3.4 s), then whoever drives keeps braking. -> room until it is slow enough
-- for the turn (30)
---------------------------------------------------------------------
local function room(v)
	local start, t, dt = v.pos.z, 0, 1 / 60
	local held
	while t < 12 do
		t += dt
		local speed = Sim.speed(v)
		if not held and (speed <= 40 or t > 3.4) then held = { start - v.pos.z, speed, t } end
		if speed <= 30 then break end
		Sim.frame(v, dt, { brake = held and 1 or 0.8 })
	end
	return start - v.pos.z, held and held[1] or 0
end
print("== room behind the line (the sand begins " .. A.SAND - A.FINISH .. " studs behind it, the turn about 190; over 150 a parachute does it)")
local fastest = 0
for _, key in Carrera.KEYS do
	local row = {}
	for _, full in Carrera.SETUPS do
		Carrera.Mine.Lag = 0
		local _, _, _, _, r = Carrera.run(A, key, full, 60)
		fastest = math.max(fastest, r.speed)
		if r.speed > 150 then table.insert(row, string.format("%3.0f: parachute          ", r.speed)) else
			local far, held = room(r.v)
			table.insert(row, string.format("%3.0f: %3.0f (mine after %3.0f)", r.speed, far, held))
			check(far < 150, string.format("%s: needs %.0f studs to slow down from %.0f", key, far, r.speed))
		end
	end
	print(string.format("   %-14s %s", key, table.concat(row, "   ")))
end
print("== the same while one looks at the photo finish from the sky: it brakes until it stands, and keeps straight on by itself")
for _, key in Carrera.KEYS do
	local row = {}
	for _, full in Carrera.SETUPS do
		Carrera.Mine.Lag = 0
		local _, _, _, _, r = Carrera.run(A, key, full, 60)
		if r.speed > 150 then continue end
		local far, rest, aside, t = Carrera.halt(r.v, 0.8)
		table.insert(row, string.format("%3.0f: %3.0f studs, %.1f s, %.1f aside", r.speed, far, t, aside))
		check(far < 170 and rest < 0.6 and aside < 3.4, string.format("%s from %.0f: stands after %.0f studs, moves %.2f after that, %.1f to the side", key, r.speed, far, rest, aside))
	end
	print(string.format("   %-14s %s", key, table.concat(row, "   ")))
end
do
	local _, _, _, _, r = Carrera.run(A, "Moto", { 0, 0, 1 }, 60)
	local _, _, aside = Carrera.halt(r.v, 0.8, 0.5)
	check(aside > 3, string.format("the thumb on the steering still counts (%.1f to the side)", aside))
end
check(fastest < 318, string.format("%.0f at the line: the parachute was tried out with 322 (cloud/chute.luau)", fastest))

print("== the words, the lights")
for _, b in { 0.01, 0.1, 0.3, 0.6, 1, 1.5, 2, 5, 12 } do print(string.format("   %5.2f: por %s%s", b, A.by(b), A.close(b) and " (photo)" or "")) end
for i, z in A.LANES do check(A.laneOf(z) == i and A.laneOf(z + 6.9) == i, "lane " .. i) end
check(A.laneOf(A.ASPHALT[1] - 1) == nil and A.laneOf(A.ASPHALT[2] + 1) == nil, "a lane beside the asphalt")
for lane = 1, 4 do check(A.beside(lane) ~= lane and math.abs(A.beside(lane) - lane) == 1, "the rival next to lane " .. lane) end
for _, q in { { 3, 0 }, { 1.6, 0 }, { 1.49, 1 }, { 1.01, 1 }, { 0.99, 2 }, { 0.49, 3 }, { 0.01, 3 } } do local n, green = A.lamps(q[1]) check(n == q[2] and not green, string.format("%.2f s before green: %d ambers", q[1], n)) end
check(select(2, A.lamps(0)) and select(2, A.lamps(-3)), "green")
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
