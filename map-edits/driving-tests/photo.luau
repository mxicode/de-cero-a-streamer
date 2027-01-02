-- The photo finish without the game (src/shared/Carrera/Photo.luau): is the first one in the picture the first one of the result, with
-- what a phone really sees (few frames, others a moment late)? Does the slow motion end on that moment? Is the line a straight line in
-- the middle, and does everybody fit between the big letters and the edge, on every phone? (The picture itself, with the real models:
-- cloud/strip.luau and cloud/races.luau WHAT=photo.)
--   lune run photo.luau                 -> what it found and "RESULT: OK"
local Photo = require("../../src/shared/Carrera/Photo")
local A = require("../../src/shared/Arrancones")
local Carril = require("../../src/shared/Carril")
local process = require("@lune/process")
local bad = 0
local function check(ok, what)
	print((ok and "  ok   " or "  !!!  ") .. what)
	if not ok then bad += 1 end
end
local function near(a, b, by) return type(a) == "number" and math.abs(a - b) <= by end

-- what a phone remembers of somebody who crosses the line after `at` seconds with this speed. lag = it sees it so much later,
-- fps, from = seconds of it, to = it stops remembering then
local function way(long, at, speed, o)
	o = o or {}
	local list, lag, step = {}, o.lag or 0, 1 / (o.fps or 40)
	local t = at - (o.from or 3) + (o.off or 0) * step
	while t <= (o.to or at + 0.4) do
		table.insert(list, { t = t, far = long + (t - lag - at) * speed })
		t += step
	end
	return list
end
local function racer(lane, me, long, at, speed, o)
	o = o or {}
	return { lane = lane, me = me, list = way(long, at, speed, o), cross = o.cross == nil and at or o.cross or nil }
end

print("finding a moment in somebody's way")
do
	local list = { { t = 1, far = 10 }, { t = 2, far = 30 }, { t = 4, far = 50 } }
	local one = { list = list }
	for _, q in { { 1, 10 }, { 1.5, 20 }, { 2, 30 }, { 3, 40 }, { 4, 50 }, { 0, 10 }, { 4.2, 52 }, { 9, 55 } } do
		check(near(Photo.far(one, q[1]), q[2], 1e-6), string.format("after %.1f s: %.0f", q[1], Photo.far(one, q[1])))
	end
	check(Photo.far({ list = {} }, 1) == nil and Photo.far({ list = { { t = 5, far = 7 } } }, 1) == 7, "nothing, or only one moment: no error")
	check(near(Photo.crossing(list, 40), 3, 1e-6) and Photo.crossing(list, 60) == nil and Photo.crossing(list, 5) == nil, "when it was at the line, or not yet")
	check(near(select(2, Photo.crossing(way(524, 9, 100, { to = 8.7 }), 524)), 9, 1e-3) and select(2, Photo.crossing({ { t = 1, far = -6 }, { t = 2, far = -6 } }, 524)) == nil, "and when it will be")
end

print("who is first, and by how much")
for _, track in { { name = "cars", long = A.LONG, size = A.CAR }, { name = "horses", long = Carril.LONG, size = Carril.LENGTH } } do
	local worst, wrong, n = 0, 0, 0
	local random = Random and Random.new(5)
	local function roll(a, b) return a + (b - a) * (random and random:NextNumber() or math.random()) end
	for _ = 1, 400 do
		local mine, other = roll(7, 9), nil
		other = mine + roll(-0.25, 0.25)
		local speed, speed2 = roll(60, 250), nil
		speed2 = speed * roll(0.9, 1.1)
		-- mine: a frame old. The other one: up to a fifth of a second old, seen in few frames
		local me = racer(2, true, track.long, mine, speed, { fps = roll(24, 120), lag = roll(0, 0.03), off = roll(0, 1) })
		local you = racer(3, false, track.long, other, speed2, { fps = roll(15, 60), lag = roll(0, 0.2), off = roll(0, 1), to = mine + 0.4 })
		local plan = Photo.plan({ me, you }, track.long, 80)
		n += 1
		local first = mine < other and me or you
		if plan.order[1] ~= first or first.place ~= 1 or (first == me and you or me).place ~= 2 then wrong += 1 end
		-- the first nose is on the line, the other one as far back as its time says
		worst = math.max(worst, math.abs(plan.order[1].gap), math.abs(plan.order[2].gap - math.abs(mine - other) * (first == me and speed2 or speed)))
	end
	check(wrong == 0 and worst < 0.05, string.format("%s: %d close finishes, never the wrong one first, %.3f studs off at the most", track.name, n, worst))
end

print("which moment")
do
	local long = A.LONG
	-- far behind: the picture is of my own nose, and the other one is long gone
	local plan = Photo.plan({ racer(2, true, long, 9, 100), racer(3, false, long, 8, 120) }, long, 50)
	check(plan.moment == 9 and #plan.order == 1 and plan.order[1].me and plan.mine.place == 2, "a second behind: I am alone in my picture, and second")
	plan = Photo.plan({ racer(2, true, long, 8, 120), racer(3, false, long, 9, 100, { cross = false, to = 8.35 }) }, long, 50)
	check(plan.moment == 8 and #plan.order == 1 and plan.mine.place == 1 and plan.racers == nil, "a second in front: alone, and first")
	-- the others: in front of the one right in front of me somebody far away
	local a, b, c = racer(1, false, long, 7, 140), racer(2, true, long, 8.2, 100), racer(3, false, long, 8.1, 110)
	plan = Photo.plan({ a, b, c }, long, 50)
	check(plan.moment == 8.1 and #plan.order == 2 and plan.order[1] == c and plan.order[2] == b and b.place == 3 and c.place == 2 and a.place == 1, "three: the one in front of me and I are in it, the first one is not")
	-- the official time is not here yet: what this phone saw
	local you = racer(3, false, long, 8.05, 100, { cross = false, lag = 0.1, to = 8.6 })
	plan = Photo.plan({ racer(2, true, long, 8, 100), you }, long, 50)
	check(near(you.at, 8.15, 0.03) and you.place == 2 and near(you.gap, 15, 3), string.format("no official time yet: as seen here (%.2f)", you.at))
	check(Photo.plan({ racer(2, true, long, 8, 100) }, long, 50).order[1].me, "nobody else: a picture of me")
	check(Photo.plan({ { lane = 2, me = true, list = {}, cross = 8 } }, long, 50) == nil, "nothing remembered of me: no picture")
	check(Photo.plan({ racer(3, false, long, 8, 100) }, long, 50) == nil, "without me: no picture")
	local lone = { lane = 3, me = false, list = { { t = 2, far = -6 } } }
	plan = Photo.plan({ racer(2, true, long, 8, 100), lone }, long, 50)
	check(#plan.order == 1 and lone.place == nil, "somebody who never left the line is not in it")
	local tie = Photo.plan({ racer(3, true, long, 8, 100), racer(2, false, long, 8, 100) }, long, 50)
	check(tie.mine.place == 1 and tie.order[2].place == 1 and tie.order[1].lane == 2, "to the thousandth the same: both first")
end

print("slow motion")
for _, speed in { 40, 80, 150, 272 } do
	local lead = Photo.lead(speed)
	local last, lastStep, fine = Photo.slow(0, 8, lead), math.huge, true
	local start = last
	for i = 1, 200 do
		local t = Photo.slow(i / 60, 8, lead)
		local step = t - last
		fine = fine and step >= -1e-9 and step <= lastStep + 1e-9
		last, lastStep = t, step
	end
	local at, done = Photo.slow(Photo.Slow, 8, lead)
	check(fine and near(start, 8 - lead, 1e-6) and at == 8 and done and not select(2, Photo.slow(Photo.Slow - 0.01, 8, lead)),
		string.format("%3d studs/s: the last %.2f s (%.0f studs) take %.1f s, slower and slower, and end on that moment", speed, lead, lead * speed, Photo.Slow))
end

---------------------------------------------------------------------
-- The camera: the same as Finish does with it, drawn on a screen of W x H pixels
---------------------------------------------------------------------
print("where the camera hangs")
local DEVICES = { -- the free part as Screen:free gives it: under the big letters, up to the edge
	{ "iPhone 16 Pro", 874, 402, 190, 806 }, { "iPhone SE", 667, 375, 165, 661 }, { "iPhone Pro Max", 956, 440, 200, 888 },
	{ "small Android", 640, 360, 150, 634 }, { "fold", 882, 740, 200, 876 }, { "iPad", 1180, 820, 210, 1174 }, { "PC", 1920, 1080, 220, 1914 },
}
local sees = 0
for _, track in { { name = "cars", lanes = A.LANES, side = 4.5, look = 1, size = 14 }, { name = "horses", lanes = Carril.LANES, side = 3, look = -1, size = 9 } } do
	for _, d in DEVICES do
		local box = { W = d[2], H = d[3], top = d[4], bottom = d[3] - 14, right = d[5] }
		local most = math.max(20, Photo.room(box) - track.size)
		for _, q in { { 2, 3, 6 }, { 2, 3, most }, { 1, #track.lanes, 10 }, { 3, 3, 0 } } do
			local z1, z2 = track.lanes[q[1]], track.lanes[q[2]]
			local wide, behind, middle = z2 - z1 + 2 * track.side, q[3] + track.size, (z1 + z2) / 2
			local high = Photo.high(box, wide, behind)
			local away = Photo.away(box, wide, high)
			-- a point on the ground, studs behind the line in this lane -> pixels on the screen
			local k = math.tan(math.rad(Photo.FOV / 2))
			local function pixel(back, z)
				local ahead = (z - middle) * track.look + away
				local deep = high * math.cos(Photo.Tilt) + ahead * math.sin(Photo.Tilt)
				local up = ahead * math.cos(Photo.Tilt) - high * math.sin(Photo.Tilt)
				return box.W / 2 + back / deep / k * box.H / 2, box.H / 2 - up / deep / k * box.H / 2
			end
			local near1, far1 = middle - track.look * wide / 2, middle + track.look * wide / 2
			local x1, lower = pixel(0, near1)
			local x2, upper = pixel(0, far1)
			local tail = pixel(behind, near1)
			local across = (lower - upper) / wide
			local fine = near(x1, box.W / 2, 0.01) and near(x2, box.W / 2, 0.01) and near(upper - box.top, box.bottom - lower, 1) and upper > box.top - 1 and tail < box.right - 100 and high > 15
			if not fine or q[3] == 6 or d[1] == "iPhone 16 Pro" then
				check(fine, string.format("%-6s %-14s lanes %d-%d, %3.0f studs behind: %4.1f px per stud, %3.0f high, line from y %3.0f to %3.0f (free %3.0f to %3.0f), last tail at x %4.0f of %4.0f",
					track.name, d[1], q[1], q[2], q[3], across, high, upper, lower, box.top, box.bottom, tail, box.right))
			end
			sees += 1
		end
	end
end
check(sees == 56, sees .. " pictures worked out")
-- how long all of it takes: from my nose on the line to the card, and the clip (at most 30 s)
local all = Photo.Drive + Photo.Wait + Photo.Slow + Photo.Close + Photo.Hold
check(all < 6, string.format("from my nose on the line to the card %.1f s at the most", all))
-- even with the slowest vehicle, and somebody who only holds the gas: lights, race and picture are in it. On the horse track it begins with the gates
local Pace, Racing = require("../../src/shared/Carrera/Pace"), require("./racing")
local longest, soonest, who = 0, 9, ""
for _, key in Racing.KEYS do
	for _, full in Racing.SETUPS do
		local slow = Pace.lazy(Pace[A.RULES], Racing.strength(key, full), A.LONG)
		local before = Photo.before(slow)
		local long = math.min(before, A.HOLD[2] + 0.5) + 1 + slow + all
		if long > longest then longest, who = long, key end
		soonest = math.min(soonest, before)
	end
end
check(longest <= Photo.Clip - 0.9, string.format("the longest clip of a race (%s, only the gas) has %.1f s", who, longest))
check(soonest > 3 * A.STEP + 0.5, string.format("and begins %.1f s before the green light at the latest: all the lights are in it", soonest))
local ride = Carril.HOLD[2] + 0.5 + 1 + Pace.lazy(Pace[Carril.RULES], Racing.strength("Caballo", Racing.SETUPS[1]), Carril.LONG) + all
check(ride <= Photo.Clip - 0.9, string.format("the longest one on the horse track has %.1f s", ride))
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
