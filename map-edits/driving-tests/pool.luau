--[[
  The billar by itself: do the balls behave, does the line one aims with tell the truth, how good is the house?
    lune run map-edits/driving-tests/pool.luau [games]
]]
local ROOT = string.match(debug.info(1, "s"), "^(.*)/map%-edits/") or "."
local fs, process = require("@lune/fs"), require("@lune/process")
local luau, roblox = require("@lune/luau"), require("@lune/roblox")
local function load(name)
	return luau.load(luau.compile(fs.readFile(ROOT .. "/src/shared/Stores/" .. name .. ".luau")), { debugName = name, environment = setmetatable({ Color3 = roblox.Color3 }, { __index = getfenv(0) or _G }) })()
end
local Pool, Goods = load("Pool"), load("Goods")
local bad, checks = 0, 0
local function ok(good, text) checks += 1 if not good then bad += 1 if bad < 25 then print("PROBLEM  " .. text) end end end
local R, L, W, WHITE = Pool.R, Pool.L, Pool.W, Pool.WHITE

local function fine(balls, when)
	for i = 1, WHITE do
		local a = balls[i]
		if a then
			ok(a[1] == a[1] and math.abs(a[1]) <= L - R + 1e-3 or math.abs(a[1]) <= L and math.abs(a[2]) > W - Pool.CORNER, when .. ": ball " .. i .. " in the cushion " .. a[1] .. ", " .. a[2])
			ok(math.abs(a[2]) <= W - R + 1e-3 or math.abs(a[1]) < Pool.MID or math.abs(a[1]) > L - Pool.CORNER, when .. ": ball " .. i .. " in the long cushion " .. a[1] .. ", " .. a[2])
			for j = i + 1, WHITE do
				local b = balls[j]
				if b then ok(math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) > 2 * R - 2e-3, when .. ": balls " .. i .. " and " .. j .. " in each other") end
			end
		end
	end
end
local function count(balls) local n = 0 for i = 1, WHITE - 1 do if balls[i] then n += 1 end end return n end

-- one ball by itself: rolls straight, slower, comes off the cushion at (nearly) the same angle
do
	local balls = table.create(WHITE, false)
	balls[WHITE] = { -2, -1 }
	local r = Pool.shoot(balls, 0, 4)
	ok(math.abs(r.balls[WHITE][1] - (-2 + Pool.way(4))) < 1e-6 and r.balls[WHITE][2] == -1, "a ball alone: " .. r.balls[WHITE][1])
	ok(math.abs(r.time - Pool.rolls(4)) < 0.01, "how long it rolls: " .. r.time)
	ok(math.abs(Pool.way(Pool.speedFor(3, 0)) - 3) < 1e-6, "speedFor")
	r = Pool.shoot(balls, math.rad(40), 14)
	ok(r.track[2][7] == Pool.WALL and #r.track >= 3, "it comes off the cushion")
	for _, a in { 0, 90, 180, 270 } do
		local v = Pool.speedFor(20, 0)
		r = Pool.shoot({ false, false, false, false, false, false, false, false, false, { 1.9, 0.4 } }, math.rad(a), v)
		ok(r.balls[WHITE] and not r.scratch, "straight at a cushion")
	end
end
-- a straight one: the white ball stays, the other goes in
do
	local balls = table.create(WHITE, false)
	balls[1], balls[WHITE] = { 3.4, 0.9 }, { 2.0, -0.5 }
	local o = Pool.options(balls)[1]
	ok(o and o.ball == 1 and o.goal == 4, "the shot is seen")
	local r = Pool.shoot(balls, o.angle, o.speed)
	ok(r.potted[1] == 1 and not r.scratch and r.first == 1, "a straight ball falls")
end

-- shots of all kinds
local random = math.random
math.randomseed(7)
local clock, longest, events, shots, biggest = os.clock(), 0, 0, 0, 0
local time, scratches, breaks, onBreak = 0, 0, 0, 0
for n = 1, 400 do
	local balls = Pool.rack()
	if n % 4 ~= 0 then -- a table in the middle of a game
		for i = 1, WHITE do balls[i] = false end
		for i = 1, WHITE do if i == WHITE or random() < 0.7 then Pool.spot(balls, i) local tries = 0 repeat tries += 1 local x, y = (random() * 2 - 1) * (L - R - 0.02), (random() * 2 - 1) * (W - R - 0.02) local free = true for j = 1, WHITE do if j ~= i and balls[j] and math.sqrt((balls[j][1] - x) ^ 2 + (balls[j][2] - y) ^ 2) < 2 * R + 0.005 then free = false end end if free then balls[i] = { x, y } end until free or tries > 50 end end
	end
	fine(balls, "before")
	local angle, speed = random() * 2 * math.pi, Pool.speed(random())
	if n % 4 == 0 then angle, speed = (random() - 0.5) * 0.1, Pool.HARD * (0.8 + 0.2 * random()) breaks += 1 end
	local before = count(balls)
	local r = Pool.shoot(balls, angle, speed)
	fine(r.balls, "after")
	ok(count(r.balls) + #r.potted == before, "a ball is lost")
	ok(r.time < 20, "it takes " .. r.time .. " s")
	if n % 4 == 0 then onBreak += #r.potted end
	time += r.time longest = math.max(longest, r.time) events += #r.track shots += 1 biggest = math.max(biggest, #r.track)
	if r.scratch then scratches += 1 end
	-- the line one aims with
	local aim = Pool.aim(balls, angle)
	if aim.far < Pool.way(speed) and not (aim.ball == nil and (math.abs(aim.x) < Pool.MID + 0.05 or math.abs(aim.x) > L - Pool.CORNER - 0.05)) then
		local e = r.track[2]
		if aim.ball then
			ok(r.first == aim.ball, "the line says ball " .. aim.ball .. ", it hits " .. tostring(r.first))
			local hit = r.track[3]
			ok(hit[2] == aim.ball or e[2] == aim.ball, "the first thing it touches")
			local o = hit[2] == aim.ball and hit or e
			local v = math.sqrt(o[5] ^ 2 + o[6] ^ 2)
			if aim.full > 0.05 then ok(math.abs(o[5] / v - aim.ox) < 0.01 and math.abs(o[6] / v - aim.oy) < 0.01, string.format("the other ball goes %.3f %.3f, the line says %.3f %.3f", o[5] / v, o[6] / v, aim.ox, aim.oy)) end
		else ok(e and e[7] ~= Pool.HIT and math.abs(e[3] - aim.x) < 0.01 and math.abs(e[4] - aim.y) < 0.01, "where it reaches the cushion") end
	end
	-- played from the bytes it ends where it ended
	local track = Pool.unpack(Pool.pack(r.track))
	ok(#track == #r.track, "lines lost")
	local play, at, seen = Pool.player(track), {}, {}
	local t = 0
	while t < r.time + 0.05 do
		play(t, function(i, x, y) at[i] = { x, y } end, function(kind, i) seen[kind] = (seen[kind] or 0) + 1 end)
		t += 1 / 60
	end
	play(r.time + 0.1, function(i, x, y) at[i] = { x, y } end)
	for i, b in r.balls do if b and at[i] then ok(math.abs(b[1] - at[i][1]) < 0.005 and math.abs(b[2] - at[i][2]) < 0.005, string.format("ball %d ends at %.3f %.3f, played %.3f %.3f", i, b[1], b[2], at[i][1], at[i][2])) end end
	ok((seen[Pool.HOLE] or 0) == #r.potted + (r.scratch and 1 or 0), "the balls that fall")
end
print(string.format("%d shots: %.1f s on average, longest %.1f s; %.0f lines on average, %d at most; the white one falls in %.0f%%; %.2f balls per break; %.1f ms of computing each (all checks included)", shots, time / shots, longest, events / shots, biggest, scratches / shots * 100, onBreak / breaks, (os.clock() - clock) / shots * 1000))

-- how good they are: whole games by the rules on the wall. A person = aims as exactly as `off`, picks the easiest
local function game(a, b)
	local balls, score, turn, n, seconds, runs = Pool.rack(), { 0, 0 }, 1, 0, 0, {}
	local who = { a, b }
	while score[1] < Goods.POOL_WIN and score[2] < Goods.POOL_WIN and n < 200 do
		local angle, speed = Pool.think(balls, who[turn], nil, nil, n == 0)
		local r = Pool.shoot(balls, angle, speed, true)
		n += 1 seconds += r.time + 1.6
		balls = r.balls
		if r.scratch then
			for _, i in r.potted do Pool.spot(balls, i) end
			Pool.spot(balls, WHITE)
			turn = 3 - turn
		elseif #r.potted > 0 then score[turn] += #r.potted else turn = 3 - turn end
	end
	return score[1] >= Goods.POOL_WIN, n, seconds
end
local GAMES = tonumber(process.args[1]) or 60
local PERSON = { { "beginner", { off = 3 } }, { "gets better", { off = 1.5 } }, { "good", { off = 0.7 } } }
for _, p in PERSON do
	local text = {}
	for i = 1, 3 do
		local won, shots, seconds, c = 0, 0, 0, os.clock()
		for _ = 1, GAMES do
			local w, n, s = game(p[2], Goods.POOL[i])
			won += w and 1 or 0 shots += n seconds += s
		end
		table.insert(text, string.format("%s wins %2.0f%% (%.0f shots, %.0f s)", Goods.POOL[i].id, won / GAMES * 100, shots / GAMES, seconds / GAMES))
	end
	print(string.format("a person who is a %-12s against %s", p[1], table.concat(text, "   ")))
end
do -- how long the house thinks
	local worst = 0
	for _ = 1, 30 do
		local balls = Pool.shoot(Pool.rack(), 0.02 * math.random(), 28, true).balls
		if not balls[WHITE] then Pool.spot(balls, WHITE) end
		local c = os.clock()
		Pool.think(balls, Goods.POOL[3])
		worst = math.max(worst, os.clock() - c)
	end
	print(string.format("DIFÍCIL thinks at most %.0f ms", worst * 1000))
end
print(string.format("%d checks, %d problems", checks, bad))
process.exit(bad == 0 and 0 or 1)
