-- The horse track, without Roblox: are its rivals complete, do they stop before the end of the dirt, and does the player's horse? (The
-- rules of the races, who beats whom and the times: pace.luau)
--   lune run carril.luau        -> tables and "RESULT: OK"
local Carril = require("../../src/shared/Carril")
local Pace = require("../../src/shared/Carrera/Pace")
local Carrera = require("./racing")
local Sim = require("./sim")
local process = require("@lune/process")
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end return ok end

print("== the rivals")
local dirt = Carril.FINISH - Carril.WEST
for n, one in Carril.RIVALS do
	for _, side in one.star and { "McAllen", "Mochis" } or { "Mochis" } do
		local r = Carril.rival(n, side)
		check(r.name ~= "?" and r.rider ~= "?" and r.says and r.weak and r.drive and r.coat and r.silk, "rival " .. n .. " is not complete")
		local stops, jerk = 0, 0
		for _, full in Carrera.SETUPS do
			local plan = Pace.rival(Carril, r, Carrera.strength("Caballo", full), 4711 * n)
			local lastV = 0
			for i = 1, 60 * 40 do
				local far, v = Pace.where(plan, i / 60)
				stops, jerk, lastV = math.max(stops, far - Carril.LONG), math.max(jerk, math.abs(v - lastV) * 60), v
			end
		end
		check(stops < dirt - 10, string.format("%s stops %.0f studs behind the line, there are %d", r.name, stops, dirt))
		check(jerk < 90, r.name .. ": no horse moves like that: " .. jerk)
		print(string.format("   %d %-14s %-18s $%-5d stops %3.0f behind the line   %s", n, r.name, r.rider, r.prize, stops, r.weak))
	end
end

print("== the player's horse behind the line (" .. dirt .. " studs of dirt)")
for _, full in Carrera.SETUPS do
	Carrera.Mine.Lag = 0
	local took, react, s, _, r = Carrera.run(Carril, "Caballo", full, 60)
	local v, from, t = r.v, r.v.pos.z, 0
	while Sim.speed(v) > 12 and t < 12 do
		t += 1 / 60
		Sim.frame(v, 1 / 60, { brake = 0.75 })
	end
	check(from - v.pos.z < dirt - 10, string.format("needs %.0f studs to stop", from - v.pos.z))
	print(string.format("   engine %d turbo %d nitro %d: %.2f s (perfect %.2f), %3.0f at the line, slow again %3.0f studs behind it", full[1], full[2], full[3], took, Pace.best(Pace.HORSES, s, Carril.LONG) + react, r.speed, from - v.pos.z))
end

print("== the same while one looks at the photo finish from the sky: it stops and stands, and keeps straight on by itself")
for _, full in Carrera.SETUPS do
	Carrera.Mine.Lag = 0
	local _, _, _, _, r = Carrera.run(Carril, "Caballo", full, 60)
	local far, rest, aside, t = Carrera.halt(r.v, 0.75)
	print(string.format("   from %3.0f: %3.0f studs, %.1f s, %.1f aside", r.speed, far, t, aside))
	check(far < dirt - 10 and rest < 0.6 and aside < 2.6, string.format("stands after %.0f studs, moves %.2f after that, %.1f to the side", far, rest, aside))
end

print("== the words")
for _, b in { 0.01, 0.1, 0.3, 0.5, 1, 1.5, 2, 5, 12 } do print(string.format("   %5.2f: por %s%s", b, Carril.by(b), Carril.photo(b) and " (photo)" or "")) end
for i, z in Carril.LANES do check(Carril.laneOf(z) == i and Carril.laneOf(z + 3.9) == i, "stall " .. i) end
check(Carril.laneOf(Carril.RAIL[1] - 1) == nil, "a stall outside the rail")
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
