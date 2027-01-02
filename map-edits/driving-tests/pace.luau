-- The rules of the races (src/shared/Carrera/Pace.luau, Mine.luau) for cars and horses, without Roblox. Five parts:
--   rules      nothing is quicker than a perfect run, every mistake costs, everything one buys helps
--   blue       one thumb for two buttons: NITRO (ESPUELAS) on a blue mark counts for both, and costs (nearly) nothing
--   rivals     every rival of the house: in time at the line, never backwards, stands still soon enough, its numbers add up
--   people     who beats whom: a thousand races of people of different skill against every rival
--   vehicles   the real vehicles (the simulation) do what the rules say, at 30 and 60 frames per second
-- lune run pace.luau [part]              -> tables and "RESULT: OK"
local process = require("@lune/process")
local Pace = require("../../src/shared/Carrera/Pace")
local Arrancones, Carril = require("../../src/shared/Arrancones"), require("../../src/shared/Carril")
local Racing = require("./racing")
local Mine = Racing.Mine
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end return ok end
local part = process.args[1]
local function wanted(name) return part == nil or part == name end

local attributes, strength, SETUPS, KEYS = Racing.attributes, Racing.strength, Racing.SETUPS, Racing.KEYS
local TRACKS = { { Arrancones, KEYS }, { Carril, { "Caballo" } } }

---------------------------------------------------------------------
if wanted("rules") then
	print("== a perfect run: seconds from the gas to the line (nothing bought / engine 1, turbo 1, nitro 2 / engine 2, turbo 1, nitro 3 / everything)")
	-- how = { opens = studs, shift = seconds every press is off, skip = this press is forgotten, gas = nobody presses anything }
	local function go(rules, s, long, how)
		local run, dt, left = Pace.new(rules, s, long), 1 / 120, s[4]
		while run.t < 90 do
			local tap = not how.gas and how.skip ~= run.count and run.due[1] ~= nil and run.due[1] + (how.shift or 0) <= 1e-6
			local open = not how.gas and left > 0 and run.far >= how.opens
			if open then left -= dt end
			local before, t = run.far, run.t
			run:step(dt, tap, open)
			if run.far >= long then return t + dt * (long - before) / (run.far - before), run end
		end
		return 99, run
	end
	for _, q in TRACKS do
		local track = q[1]
		local rules, long = Pace[track.RULES], track.LONG
		for _, key in q[2] do
			local row, last = "", math.huge
			for _, full in SETUPS do
				local s = strength(key, full)
				local best = Pace.best(rules, s, long)
				local from, to = Pace.window(rules, s, long)
				row ..= string.format("  %5.2f (nitro %3.0f to %3.0f)", best, from, to)
				check(best < last - 0.1, key .. ": what one buys does not make it faster")
				last = best
				for opens = 0, 200, 20 do for _, shift in { -0.07, 0, 0.07 } do
					local t = go(rules, s, long, { opens = opens, shift = shift })
					check(t > best - 0.02, string.format("%s: %.3f is quicker than the perfect run (%.3f), nitro at %d", key, t, best, opens))
				end end
				-- in the blue zone it is worth nearly all of it, before and far behind it is not
				local a, b = go(rules, s, long, { opens = from }), go(rules, s, long, { opens = (from + to) / 2 })
				check(a < best + 0.06 and b < best + 0.16, string.format("%s: opened in the blue zone it still costs %.2f / %.2f", key, a - best, b - best))
				if track.RULES == "CARS" then check(go(rules, s, long, { opens = 0 }) > best + 0.1, key .. ": nitro with spinning tires costs nothing") end
				check(go(rules, s, long, { opens = math.min(long - 60, to + 180) }) > best + 0.08, key .. ": nitro at the very end costs nothing")
				-- a forgotten press, and presses that are off
				check(go(rules, s, long, { opens = from, skip = 2 }) > a + 0.05, key .. ": a forgotten press costs nothing")
				local off = go(rules, s, long, { opens = from, shift = 0.15 })
				check(off > a + 0.03 and go(rules, s, long, { opens = from, shift = 0.28 }) > off + 0.05, key .. ": presses that are off cost nothing")
				check(go(rules, s, long, { gas = true }) > best + 1, key .. ": one only has to hold the gas")
			end
			print(string.format("   %-14s%s", key, row))
		end
	end
end

---------------------------------------------------------------------
if wanted("blue") then
	print("== one thumb: seconds lost against the perfect run (nothing bought / everything) with NITRO on the first blue mark, 0.3 s before it, 0.1 s behind it, on the second one")
	-- it presses at every mark, but NITRO at blue mark number `nth`, `off` seconds late. After that it needs 0.6 s to get back to the gas
	local function thumb(track, s, nth, off)
		local mine = Mine.new(Pace[track.RULES], s, track.LONG, "CAMBIO")
		local bottle, left = { on = false, charge = 1 }, s[4]
		local dt, t, busy, was, blue, opened, pressed = 1 / 60, 0, -1, -1, 0, nil, nil
		local good, all, hit = 0, 0, nil -- hit = the run says that the nitro was on a blue mark
		local next, color -- (a mark has its color from the moment it is the next one: nobody can answer to one that comes at the last moment)
		while t < 90 do
			local call, far = mine.call, mine.pace.far
			local q = { gas = 1, brake = 0, hand = 0, steer = 0 }
			local due, now = call.due, call.shifts
			if due and not bottle.on and left == s[4] then
				if next ~= now then next, color = now, call.blue elseif color ~= call.blue then check(false, string.format("mark %d changes its color %.2f s before it", now + 1, due)) color = call.blue end
			end
			if due and call.blue and now ~= was then was = now blue += 1 end
			if due and not opened and blue >= nth and call.blue and due + off <= dt / 2 then
				q.nitro, opened, busy, pressed = true, far, t + 0.6, now
			elseif due and t > busy and due <= dt / 2 and pressed ~= now and not (call.blue and not opened and blue >= nth) then q.press, pressed = true, now end
			mine:frame(dt, far, mine.pace.speed, q, bottle)
			bottle.on = bottle.on or q.nitro == true -- (the game opens it after the race has seen the button)
			if bottle.on then left -= dt bottle.charge, bottle.on = math.max(0, left / s[4]), left > 0 end
			local n = mine.news
			if n then mine.news = nil all += 1 if n[1] == "perfecto" or n[1] == "bien" or n[1] == "nitro" then good += 1 end if n[1] == "nitro" then hit = n[4] end end
			if mine.pace.far >= track.LONG then return t + dt * (track.LONG - far) / (mine.pace.far - far), opened, good, all, mine, hit end
			t += dt
		end
		return 99
	end
	for _, q in TRACKS do
		local track = q[1]
		for _, key in q[2] do
			local row = ""
			for _, full in { SETUPS[1], SETUPS[#SETUPS] } do
				local s = strength(key, full)
				Mine.Lag = 0
				local best = Pace.best(Pace[track.RULES], s, track.LONG)
				local lost = {}
				for i, how in { { 1, 0 }, { 1, -0.3 }, { 1, 0.1 }, { 2, 0 } } do
					Mine.Lag = 0
					local time, opened, good, all, mine, hit = thumb(track, s, how[1], how[2])
					lost[i] = opened and time - best or nil
					if i <= 3 then check(opened ~= nil, key .. ": no mark is blue") end
					if opened then
						check(good == all, string.format("%s: NITRO on blue mark %d (%.1f s off): %d of %d presses were bad", key, how[1], how[2], all - good, all))
						check(hit == true, string.format("%s: NITRO on blue mark %d (%.1f s off) does not count as one", key, how[1], how[2]))
						check(mine.pace.streak == mine.pace.shifts, string.format("%s: the series broke (%d of %d)", key, mine.pace.streak, mine.pace.shifts))
					end
				end
				check(lost[1] < 0.12, string.format("%s: NITRO on the first blue mark costs %.2f", key, lost[1]))
				-- opened right after the start, where nothing is blue: that is not it, whoever does that still has to hear of the blue marks
				local early = Mine.new(Pace[track.RULES], s, track.LONG, "CAMBIO")
				local b, said = { on = false, charge = 1 }, nil
				for i = 1, 40 do
					early:frame(1 / 60, early.pace.far, early.pace.speed, { gas = 1, brake = 0, hand = 0, steer = 0, nitro = i == 24 }, b)
					local n = early.news
					if n and n[1] == "nitro" then said = n[4] early.news = nil b.on = true end
				end
				check(said == false, string.format("%s: NITRO right after the start counts as a blue mark (%s)", key, tostring(said)))
				row ..= "   |  " .. string.format("%.2f  %.2f  %.2f  %s", lost[1], lost[2], lost[3], lost[4] and string.format("%.2f", lost[4]) or " -- ")
			end
			print(string.format("%-14s", key) .. row)
		end
		-- something without a bottle: nothing is blue, and it runs all the same
		local s = { 48, 26, 1, 0, 0 }
		local mine = Mine.new(Pace[track.RULES], s, track.LONG, "CAMBIO")
		local bottle, t, blue, pressed = { on = false, charge = 1 }, 0, 0, -1
		while mine.pace.far < track.LONG and t < 90 do
			local call = mine.call
			if call.blue or call.nitro then blue += 1 end
			local q = { gas = 1, brake = 0, hand = 0, steer = 0 }
			if call.due and call.due <= 1 / 120 and pressed ~= call.shifts then q.press, pressed = true, call.shifts end
			mine:frame(1 / 60, mine.pace.far, mine.pace.speed, q, bottle)
			t += 1 / 60
		end
		check(blue == 0 and mine.zone == nil and math.abs(t - mine.best) < 0.1, string.format("without a bottle: %d blue pictures, %.2f s (perfect %.2f)", blue, t, mine.best))
	end
end

---------------------------------------------------------------------
if wanted("rivals") then
	print("== the rivals: seconds behind a perfect run of the same strength")
	local clock, plans = os.clock(), 0
	for _, q in TRACKS do
		local track = q[1]
		for _, key in track == Carril and { "Caballo" } or { "Moto", "RazerXP", "Pony", "Toro" } do
			for _, full in { SETUPS[1], SETUPS[4] } do
				local s = strength(key, full)
				local best = Pace.best(Pace[track.RULES], s, track.LONG)
				local row, before = "", math.huge
				for n = 1, #track.RIVALS do
					local who = track.rival(n, "Mochis")
					local sum, lowest, highest = 0, math.huge, 0
					for seed = 1, 10 do
						local plan = Pace.rival(track, who, s, seed * 7919)
						plans += 1
						sum += plan.time / 10
						lowest, highest = math.min(lowest, plan.time), math.max(highest, plan.time)
						check(math.abs(Pace.where(plan, plan.time) - track.LONG) < 0.5, who.name .. ": at the line it is at " .. Pace.where(plan, plan.time))
						local far, fastest = 0, 0
						for i = 1, 60 * 45 do
							local f, v, nitro, gear, rpm = Pace.where(plan, i / 60)
							check(f >= far - 1e-9 and nitro >= -0.01 and nitro <= 1.01 and gear >= 1 and rpm >= 0.13 and rpm <= 1.001, who.name .. ": backwards, or an impossible nitro, gear or engine")
							far, fastest = f, math.max(fastest, v)
						end
						check(far - track.LONG < track.ROOM + 1, string.format("%s stops %.0f studs behind the line, there are %d", who.name, far - track.LONG, track.ROOM))
						local slip = Pace.slip(plan)
						check(math.abs(slip.react + slip.missed + slip.nitro + plan.best - slip.time) < 0.02 and slip.nitro >= 0 and slip.missed >= 0, string.format("%s: its numbers don't add up: %.2f + %.2f + %.2f + %.2f = %.2f", who.name, slip.react, slip.missed, slip.nitro, plan.best, slip.time))
						check(plan.time > best, who.name .. " is quicker than the perfect run")
					end
					check(sum - best < before + 0.02, who.name .. " is easier than the one before")
					check(highest - lowest < 0.9, string.format("%s: its luck decides too much (%.2f s)", who.name, highest - lowest))
					before = sum - best
					row ..= string.format("  %.2f", sum - best)
				end
				check(before > 0.15, "nobody could beat the star")
				print(string.format("   %-8s %d%d%d %5.2f:%s", key, full[1], full[2], full[3], best, row))
			end
		end
		for n, r in track.RIVALS do
			for _, side in { "McAllen", "Mochis" } do
				local who = track.rival(n, side)
				check(who.name ~= "?" and who.rider ~= "?" and who.says and who.weak and who.drive and who.prize, "rival " .. n .. " is not complete")
			end
			check(n == 1 or r.prize > track.RIVALS[n - 1].prize, "rival " .. n .. " pays less than the one before")
		end
	end
	print(string.format("   %.1f ms for one plan", (os.clock() - clock) * 1000 / plans))
end

---------------------------------------------------------------------
if wanted("people") then
	local function gauss(m, s) return m + s * math.sqrt(-2 * math.log(1 - math.random())) * math.cos(6.2831853 * math.random()) end
	-- react = seconds to the gas; off = how far their presses are off (cars, horses); forgets = how many; nitro = who uses it, late = when
	local PEOPLE = {
		{ "only the gas", react = 0.45, off = { 0, 0 }, forgets = 1, nitro = 0, late = { 0, 0 } },
		{ "new here", react = 0.42, off = { 0.17, 0.13 }, forgets = 0.15, nitro = 0.7, late = { 0.2, 2.0 } },
		{ "average", react = 0.33, off = { 0.10, 0.085 }, forgets = 0.03, nitro = 0.97, late = { 0.1, 0.9 } },
		{ "good", react = 0.25, off = { 0.06, 0.055 }, forgets = 0, nitro = 1, late = { 0.05, 0.4 } },
		{ "an expert", react = 0.16, off = { 0.04, 0.035 }, forgets = 0, nitro = 1, late = { 0, 0.2 } },
	}
	local function drive(rules, s, long, p)
		local run, dt, horse = Pace.new(rules, s, long), 1 / 60, rules.kind == "horses"
		local aim, aimed, skip, zone, left = 0, -1, false, nil, s[4]
		local opens = math.random() < p.nitro and p.late[1] + math.random() * (p.late[2] - p.late[1]) + (horse and 1.5 or 0) or 1e9
		while run.t < 90 do
			if run.zone and not zone then zone = run.t end
			if aimed ~= run.count then aimed, aim, skip = run.count, gauss(0, p.off[horse and 2 or 1]), math.random() < p.forgets end
			local open = zone ~= nil and run.t - zone > opens and left > 0
			if open then left -= dt end
			local before, t = run.far, run.t
			run:step(dt, not skip and run.due[1] ~= nil and run.due[1] + aim <= 0, open)
			if run.far >= long then return t + dt * (long - before) / (run.far - before) + math.max(0.03, gauss(p.react, p.react * 0.25)) end
		end
		return 99
	end
	print("== who beats whom (out of 100 races each; the rivals in their order, the star last)")
	for _, q in {
		{ Arrancones, "Moto", SETUPS[1] }, { Arrancones, "RazerXP", SETUPS[2] }, { Arrancones, "Pony", SETUPS[1] }, { Arrancones, "Toro", SETUPS[4] },
		{ Carril, "Caballo", SETUPS[1] }, { Carril, "Caballo", SETUPS[3] }, { Carril, "Caballo", SETUPS[4] },
	} do
		math.randomseed(7) -- (everybody with the same dice: a change to one track must not change the numbers of the other)
		local track, s = q[1], strength(q[2], q[3])
		local rules = Pace[track.RULES]
		local best = Pace.best(rules, s, track.LONG)
		local plans = {}
		for n = 1, #track.RIVALS do
			plans[n] = {}
			for seed = 1, 10 do plans[n][seed] = Pace.rival(track, track.rival(n, "Mochis"), s, seed * 977).time end
		end
		print(string.format("   %s %d%d%d, perfect %.2f", q[2], q[3][1], q[3][2], q[3][3], best))
		for i, p in PEOPLE do
			local wins, behind, N = table.create(#plans, 0), 0, 900 -- (with 150 the same driver beat the star 37 or 47 times)
			for k = 1, N do
				local t = drive(rules, s, track.LONG, p)
				behind += (t - best) / N
				for n, list in plans do if t < list[(k - 1) % 10 + 1] then wins[n] += 100 / N end end
			end
			local row = ""
			for _, w in wins do row ..= string.format(" %4.0f", w) end
			print(string.format("      %-13s%s    %.2f s behind a perfect run", p[1], row, behind))
			local star = wins[#wins]
			if i == 1 then check(wins[1] == 0, "who only holds the gas beats somebody")
			elseif i == 2 then check(wins[1] >= 55 and star <= 8, "somebody new has to beat the first one, and never the star")
			elseif i == 3 then check(wins[1] >= 95 and wins[2] >= 85 and star <= 45, "an average driver: the first two, hardly the star")
			elseif i == 4 then check(wins[5] >= 85, "a good driver beats the first five")
			else check(star >= 55, "an expert has to be able to beat the star") end
		end
	end
end

---------------------------------------------------------------------
if wanted("vehicles") then
	print("== the real vehicles, driven by the rules (perfect presses, a quarter of a second late at the start; with the brake in the middle)")
	for _, q in TRACKS do
		for _, key in q[2] do
			local row = ""
			for _, full in { SETUPS[1], SETUPS[4] } do
				for _, fps in { 60, 30 } do
					Mine.Lag = 0
					local took, react, s, mine, r = Racing.run(q[1], key, full, fps)
					if not check(took < 60, key .. " never arrives") then continue end
					local best = Pace.best(Pace[q[1].RULES], s, q[1].LONG)
					row ..= string.format("  %6.3f (%+.3f, %.2f studs, %3.0f)", took, took - react - best, r.off, r.speed)
					check(math.abs(took - react - best) < 0.07, string.format("%s %d fps: %.3f s, by the rules %.3f", key, fps, took - react, best))
					check(r.off < 0.9, string.format("%s %d fps: %.2f studs away from where it should be", key, fps, r.off))
					check(r.pitch < 9 and r.drift < 1, string.format("%s: its nose goes up %.0f degrees, %.1f studs to the side", key, r.pitch, r.drift))
					check(r.perfect == r.presses and r.presses >= 3, string.format("%s %d fps: only %d of %d presses perfect", key, fps, r.perfect, r.presses))
					local missed, nitro = mine:lost(took, react)
					check(missed < 0.01 and nitro < 0.07, string.format("%s: lost %.3f and %.3f with a perfect run", key, missed, nitro))
				end
			end
			-- the brake in the middle of it: it is where it is, and goes on from there
			Mine.Lag = 0
			local took, react, s = Racing.run(q[1], key, SETUPS[1], 60, 2.5)
			local best = Pace.best(Pace[q[1].RULES], s, q[1].LONG)
			check(took < 60 and took - react - best > 0.3 and took - react - best < 4, string.format("%s: half a second of brake costs %.2f s", key, took - react - best))
			print(string.format("   %-14s%s   brake +%.2f", key, row, took - react - best))
		end
	end
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
