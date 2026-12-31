-- The rivals of the horse track, without Roblox: does every plan arrive in the time it promises, does it look like a horse, and how do the
-- races against the real horse (the simulation) end?
--   lune run carril.luau        -> tables and "RESULT: OK"
local Carril = require("../../src/shared/Carril")
local Sim = require("./sim")
local Specs = Sim.Specs
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end return ok end

print("== the plans")
local clock = os.clock()
for n = 1, #Carril.RIVALS do
	for _, side in Carril.RIVALS[n].star and { "McAllen", "Mochis" } or { "Mochis" } do
		local r = Carril.rival(n, side)
		check(r.name ~= "?" and r.says and r.coat and r.silk, "rival " .. n .. " is not complete")
		for _, luck in { 0, 0.5, 1 } do
			local want = Carril.today(r, luck)
			local plan = Carril.plan(r.style, want)
			check(math.abs(plan.time - want) < 0.01, string.format("%s needs %.3f s instead of %.3f", r.name, plan.time, want))
			-- the line is where it says, it never runs backwards, no jerks a horse could not do, and it stops before the end of the track
			local far = Carril.at(plan, plan.time)
			check(math.abs(far - Carril.LONG) < 0.6, "at the line it is at " .. far)
			local last, lastV, most, jerk = 0, 0, 0, 0
			for i = 1, 60 * 30 do
				local s, v, f = Carril.at(plan, i / 60)
				check(s >= last - 1e-9 and f >= -0.01 and f <= 1.01, "backwards or an impossible sprint")
				jerk = math.max(jerk, math.abs(v - lastV) * 60)
				most, last, lastV = math.max(most, v), s, v
			end
			local room = Carril.FINISH - Carril.WEST
			check(last - Carril.LONG < room - 10, string.format("%s stops %.0f studs behind the line, there are %d", r.name, last - Carril.LONG, room))
			check(jerk < 80, "nobody starts like that: " .. jerk)
			if luck == 0.5 then
				local row = {}
				for _, part in { 0.25, 0.5, 0.75, 1 } do
					local t = 0
					while Carril.at(plan, t) < Carril.LONG * part - 0.01 do t += 1 / 120 end
					table.insert(row, string.format("%.1f", t))
				end
				print(string.format("   %d %-14s %-10s %-18s %5.2f s, quarters at %s, fastest %.0f, stops %.0f behind the line", n, r.name, r.style, r.rider, plan.time, table.concat(row, " / "), most, last - Carril.LONG))
			end
		end
	end
end
print(string.format("   %.1f ms for one plan", (os.clock() - clock) * 1000 / 24))

print("== against the player's horse on the dirt of the track")
local function ride(full, level, react, spurs)
	local attr
	if full > 0 then
		local a = Sim.Layouts.Caballo.attr
		local motor, turbo = ({ [0] = 0, 0.10, 0.20, 0.33 })[full], ({ [0] = 0, 0, 0.25, 0.55 })[full]
		attr = { MaxSpeed = math.floor(a.MaxSpeed * (1 + motor) + 0.5), BaseMaxSpeed = a.MaxSpeed, BaseAccel = a.Accel, Accel = a.Accel * (1 + turbo) }
	end
	local v = Sim.vehicle("Caballo", attr, Sim.worlds.flat("dirt"), {})
	local N, dt = Specs.bottle("Caballo", level), 1 / 60
	for _ = 1, 60 do Sim.frame(v, dt, { brake = 1 }) end
	local from, t, bottle = v.pos.z, 0, N.time
	while t < 40 do
		t += dt
		local far = from - v.pos.z
		if far >= Carril.LONG then break end
		local q = { gas = t > react and 1 or 0 }
		if spurs and t > react and far >= spurs and bottle > 0 then q.nitro, q.nitroPower, q.nitroAccel, q.nitroPush = true, N.power, N.accel, N.push bottle -= dt end
		Sim.frame(v, dt, q)
	end
	return t, Sim.speed(v)
end
local KINDS = {
	{ "never uses the spurs, starts late", 0, 1, 0.6, nil }, { "spurs at the gate", 0, 1, 0.35, 0 }, { "good start, spurs after 90 studs", 0, 1, 0.25, 90 },
	{ "perfect", 0, 1, 0.12, 100 }, { "nitro 2", 0, 2, 0.3, 90 }, { "nitro 3, motor 1", 1, 3, 0.3, 90 }, { "nitro 3, motor 2, turbo 1", 2, 3, 0.3, 90 }, { "everything", 3, 4, 0.3, 90 },
}
local beats = {}
for i, k in KINDS do
	local t, v = ride(k[2], k[3], k[4], k[5])
	local n = 0
	for r = 1, #Carril.RIVALS do if t < Carril.RIVALS[r].time then n = r end end
	beats[i] = n
	print(string.format("   %-34s %5.2f s at %3.0f: beats %d of %d%s", k[1], t, v, n, #Carril.RIVALS, n < #Carril.RIVALS and string.format(", the next one by %s", Carril.by(Carril.lengths(t - Carril.RIVALS[n + 1].time, v))) or ""))
end
check(beats[1] >= 1, "even a bad race has to beat the first one")
check(beats[2] >= 2 and beats[3] >= 3, "a horse with nothing bought for it has to beat the first three")
check(beats[4] <= 3, "the fourth has to need something better")
check(beats[#beats] == #Carril.RIVALS, "with everything one has to beat them all")
for i = 5, #beats do check(beats[i] > beats[i - 1] or beats[i] == #Carril.RIVALS, "what one buys has to help: " .. KINDS[i][1]) end

print("== the words")
for _, b in { 0.01, 0.1, 0.3, 0.5, 1, 1.5, 2, 5, 12 } do print(string.format("   %5.2f: por %s%s", b, Carril.by(b), Carril.photo(b) and " (photo)" or "")) end
for i, z in Carril.LANES do check(Carril.laneOf(z) == i and Carril.laneOf(z + 3.9) == i, "stall " .. i) end
check(Carril.laneOf(Carril.RAIL[1] - 1) == nil, "a stall outside the rail")
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
