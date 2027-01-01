-- The rivals of the drag strip, without Roblox: does every plan arrive in the time it promises, does it stop in time, and how do the
-- races against the real vehicles (the simulation) end? Also: how much room does each of them need behind the line?
--   lune run arrancones.luau            -> tables and "RESULT: OK"
--   lune run arrancones.luau times      -> only the table of times (a little slower, all vehicles)
local A = require("../../src/shared/Arrancones")
local process = require("@lune/process")
local Sim = require("./sim")
local Specs = Sim.Specs
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end return ok end

print("== the plans")
local clock, plans = os.clock(), 0
for n = 1, #A.RIVALS do
	for _, side in A.RIVALS[n].star and { "McAllen", "Mochis" } or { "Mochis" } do
		local r = A.rival(n, side)
		check(r.name ~= "?" and r.rider ~= "?" and r.says and r.lost and r.won and r.paint and A.CARS[r.car], "rival " .. n .. " is not complete")
		for _, luck in { 0, 0.5, 1 } do
			local want = A.today(r, luck)
			local plan = A.plan(r.go, want)
			plans += 1
			check(math.abs(plan.time - want) < 0.005, string.format("%s needs %.3f s instead of %.3f", r.name, plan.time, want))
			check(math.abs(A.at(plan, plan.time) - A.LONG) < 2, "at the line it is at " .. A.at(plan, plan.time))
			local last, most, jerk, lastV = 0, 0, 0, 0
			for i = 1, 60 * 40 do
				local s, v, f, gear, rpm = A.at(plan, i / 60)
				check(s >= last - 1e-9 and f >= -0.01 and f <= 1.01 and gear >= 1 and rpm >= 0.13 and rpm <= 1.001, "backwards, an impossible nitro, gear or engine")
				jerk, most, last, lastV = math.max(jerk, math.abs(v - lastV) * 60), math.max(most, v), s, v
			end
			check(A.FINISH + last - A.LONG <= A.STOP + 0.5, string.format("%s stops at x = %.0f", r.name, A.FINISH + last - A.LONG))
			if luck == 0.5 then
				local s = A.slip(plan)
				check(s.react < s[1] and s[1] < s[2] and s[2] < s.time, "its slip makes no sense")
				print(string.format("   %d %-14s %-22s reaction %.2f, 60 feet %.2f, half %.2f, line %.2f at %3.0f, fastest %3.0f, stops at x %.0f", n, r.name, r.rider, s.react, s[1], s[2], s.time, s.speed, most, A.FINISH + last - A.LONG))
			end
		end
	end
end
print(string.format("   %.1f ms for one plan", (os.clock() - clock) * 1000 / plans))

---------------------------------------------------------------------
-- a vehicle of a player. full = { motor, turbo, nitro level }, react = gas this long after green, nitro from so many studs on
---------------------------------------------------------------------
local MOTOR, TURBO = { [0] = 0, 0.10, 0.20, 0.33 }, { [0] = 0, 0.25, 0.55 }
local function drive(key, full, react, from)
	local a = Sim.Layouts[key].attr
	local attr = { MaxSpeed = math.floor(a.MaxSpeed * (1 + MOTOR[full[1]]) + 0.5), BaseMaxSpeed = a.MaxSpeed, BaseAccel = a.Accel, Accel = a.Accel * (1 + TURBO[full[2]]) }
	local v = Sim.vehicle(key, attr, Sim.worlds.flat("asphalt"), {})
	local N, dt = Specs.bottle(key, full[3]), 1 / 60
	for _ = 1, 60 do Sim.frame(v, dt, { hand = 1 }) end -- (as Run holds it; the brake would put it in reverse)
	local start, t, bottle = v.pos.z, 0, N.time
	while t < 40 do
		t += dt
		local far = start - v.pos.z
		if far >= A.LONG then break end
		local q = { gas = t > react and 1 or 0 }
		if from and t > react and far >= from and bottle > 0 then
			q.nitro, q.nitroPower, q.nitroAccel, q.nitroPush = true, N.power, N.accel, N.push
			bottle -= dt
		end
		Sim.frame(v, dt, q)
	end
	return t, Sim.speed(v), v
end
-- behind the line: what Run does (brakes until 40 studs/s or 3.4 s), then whoever drives keeps braking. -> room until it is slow enough
-- for the turn (30)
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
	return start - v.pos.z, held and held[1] or 0, held and held[2] or 0
end

local SETUPS = { { "nothing, no nitro", { 0, 0, 1 }, nil }, { "nothing, its nitro", { 0, 0, 1 }, 40 }, { "motor 1 turbo 1 nitro 2", { 1, 1, 2 }, 40 }, { "motor 2 turbo 1 nitro 3", { 2, 1, 3 }, 40 }, { "everything, Chuy", { 3, 2, 4 }, 40 } }
local KEYS = process.args[1] == "times" and { "Cuatrimoto", "Moto", "Razer", "Arenero", "Canam", "RazerXP", "MamalonaUsada", "Raptor", "Resortera", "Pony", "Toro" } or { "Moto", "RazerXP", "Pony", "Toro" }
print("== the vehicles, a quarter of a second after green, nitro after 40 studs: seconds, speed at the line, rivals beaten")
local beats = {}
for _, key in KEYS do
	if not Sim.Layouts[key] then continue end
	local row = {}
	beats[key] = {}
	for i, s in SETUPS do
		local t, v = drive(key, s[2], 0.25, s[3])
		local n = 0
		for r = 1, #A.RIVALS do if t < A.RIVALS[r].time then n = r end end
		beats[key][i] = n
		table.insert(row, string.format("%5.2f @%3.0f (%d)", t, v, n))
	end
	print(string.format("   %-14s %s", key, table.concat(row, "   ")))
end
check(drive("Moto", { 0, 0, 1 }, 0.7, nil) < A.RIVALS[1].time - 0.1, "somebody new has to beat the first one: late, and without nitro")
check(beats.Moto[2] >= 2, "the free motorcycle with its own nitro has to beat the first two")
check(beats.Moto[5] >= 5 and beats.Moto[5] < #A.RIVALS, "with everything the first five, but not the star")
check(beats.Pony[5] == #A.RIVALS and beats.Toro[5] == #A.RIVALS, "the star falls to a Pony or a Toro with everything")
check(A.LEAST < drive("Toro", { 3, 2, 4 }, 0, 0) - 0.1 and A.LEAST > 3, "the server has to believe the best time there can be")
check(beats.Pony[1] < #A.RIVALS, "but not to one with nothing")
for key, list in beats do for i = 2, #list do check(list[i] >= list[i - 1], key .. ": what one buys has to help") end end

print("== room behind the line (the sand begins " .. 1160 - A.FINISH .. " studs behind it, the turn about 150; over 150 a parachute does it)")
for _, key in KEYS do
	if not Sim.Layouts[key] then continue end
	local row = {}
	for i, s in SETUPS do
		local _, speed, v = drive(key, s[2], 0.25, s[3])
		if speed > 150 then table.insert(row, string.format("%3.0f: parachute", speed)) else
			local far, held, left = room(v)
			table.insert(row, string.format("%3.0f: %3.0f (mine after %.0f)", speed, far, held))
			check(far < 150, string.format("%s, %s: needs %.0f studs to slow down from %.0f", key, s[1], far, speed))
		end
	end
	print(string.format("   %-14s %s", key, table.concat(row, "   ")))
end

print("== the words, the lights")
for _, b in { 0.01, 0.1, 0.3, 0.6, 1, 1.5, 2, 5, 12 } do print(string.format("   %5.2f: por %s%s", b, A.by(b), A.close(b) and " (photo)" or "")) end
for i, z in A.LANES do check(A.laneOf(z) == i and A.laneOf(z + 6.9) == i, "lane " .. i) end
check(A.laneOf(A.ASPHALT[1] - 1) == nil and A.laneOf(A.ASPHALT[2] + 1) == nil, "a lane beside the asphalt")
for lane = 1, 4 do check(A.beside(lane) ~= lane and math.abs(A.beside(lane) - lane) == 1, "the rival next to lane " .. lane) end
for _, q in { { 3, 0 }, { 1.6, 0 }, { 1.49, 1 }, { 1.01, 1 }, { 0.99, 2 }, { 0.49, 3 }, { 0.01, 3 } } do local n, green = A.lamps(q[1]) check(n == q[2] and not green, string.format("%.2f s before green: %d ambers", q[1], n)) end
check(select(2, A.lamps(0)) and select(2, A.lamps(-3)), "green")
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
