--!native
--[[
  DE CERO A STREAMER - The billar: how the balls roll, the line one aims with, and how the house thinks
  Pure numbers, nothing of Roblox in here: map-edits/driving-tests/pool.luau tries it out by itself.
    The table is 10 x 5 studs with its middle at 0, 0; map edit 016 (billar.luau) builds cushions and pockets with these numbers.
    balls[1] .. balls[9] and balls[10], the white one: { x, y }, or false when it is not on the table.
    Pool.shoot(balls, angle, speed)   -> what happens: { track, potted, scratch, first, time, balls }
    Pool.aim(balls, angle)            -> where the white one touches something first, and where that goes
    Pool.think(balls, level, random)  -> angle, speed of the house
  The server decides every shot (src/server/Billar) and sends the track, which the phones play (src/client/Billar): one line for
  each time a ball gets another direction. In between it rolls straight, slower and slower (Pool.far).
]]
local Pool = {}
local L, W, R = 5, 2.5, 0.19 -- half the table, a ball
local D = 2 * R
local MID, CORNER = 0.42, 0.5 -- the gaps in the cushions: half of a middle pocket, how far a corner one reaches along each side
local WHITE = 10
local DRAG, KEEP = 0.9, 0.35 -- rolling: a ball loses DRAG + KEEP * its speed, per second
local BALL, CUSHION, NOSE, RUB = 0.96, 0.78, 0.55, 0.98 -- how much of the speed is left: ball on ball, off a cushion, off the corner of one; along a cushion
local STEP = 1 / 120
Pool.L, Pool.W, Pool.R, Pool.MID, Pool.CORNER, Pool.WHITE = L, W, R, MID, CORNER, WHITE
Pool.SOFT, Pool.HARD = 1.6, 30 -- slowest and hardest shot
Pool.HEAD, Pool.FOOT = -2.5, 2.5 -- where the white one starts, where the others stand

local sqrt, exp, log, abs, min, max = math.sqrt, math.exp, math.log, math.abs, math.min, math.max
local cos, sin, atan2 = math.cos, math.sin, math.atan2

-- pockets: a ball whose middle gets inside one of these circles falls
local HOLES = {}
for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do table.insert(HOLES, { sx * L, sy * W, 0.4 }) end end
for _, sy in { -1, 1 } do table.insert(HOLES, { 0, sy * (W + 0.28), 0.36 }) end
Pool.HOLES = HOLES
-- the corners of the cushions beside the pockets
local NOSES = {}
for _, sx in { -1, 1 } do
	for _, sy in { -1, 1 } do
		table.insert(NOSES, { sx * MID, sy * W })
		table.insert(NOSES, { sx * (L - CORNER), sy * W })
		table.insert(NOSES, { sx * L, sy * (W - CORNER) })
	end
end

---------------------------------------------------------------------
-- Rolling
---------------------------------------------------------------------
function Pool.rolls(v) return log(1 + KEEP * v / DRAG) / KEEP end -- seconds until it lies still
function Pool.far(v, t) -- how far it is after t seconds
	local stop = Pool.rolls(v)
	if t >= stop then t = stop end
	return (v + DRAG / KEEP) * (1 - exp(-KEEP * t)) / KEEP - DRAG / KEEP * t
end
local function way(v) return v / KEEP - DRAG / (KEEP * KEEP) * log(1 + KEEP * v / DRAG) end -- how far it gets in all
Pool.way = way
-- how fast it has to start to be `last` fast after `far` studs
function Pool.speedFor(far, last)
	local want, a, b = far + way(last), last, 400
	for _ = 1, 40 do
		local m = (a + b) / 2
		if way(m) < want then a = m else b = m end
	end
	return (a + b) / 2
end
-- from the bar (0 .. 1) to the speed: more room for the soft shots
function Pool.speed(power) return Pool.SOFT + (Pool.HARD - Pool.SOFT) * math.clamp(power, 0, 1) ^ 1.7 end

---------------------------------------------------------------------
-- The balls at the start, and one that comes back on the table
---------------------------------------------------------------------
function Pool.rack()
	local balls, i = {}, 0
	for r = 0, 4 do -- nine in a diamond, the same places as on the map
		local w = r < 3 and r or 4 - r
		for k = 0, w do
			i += 1
			balls[i] = { Pool.FOOT + r * R * 1.76, (k - w / 2) * R * 2.04 }
		end
	end
	balls[WHITE] = { Pool.HEAD, 0 }
	return balls
end
local function free(balls, x, y, skip)
	for i = 1, WHITE do
		local b = balls[i]
		if b and i ~= skip then
			local dx, dy = b[1] - x, b[2] - y
			if dx * dx + dy * dy < (D + 0.02) * (D + 0.02) then return false end
		end
	end
	return true
end
function Pool.spot(balls, i)
	local home = i == WHITE and Pool.HEAD or Pool.FOOT
	for ring = 0, 24 do
		for turn = 0, 7 do
			local a = turn * math.pi / 4
			local x, y = home + cos(a) * ring * 0.2, sin(a) * ring * 0.2
			if abs(x) < L - R - 0.1 and abs(y) < W - R - 0.1 and free(balls, x, y, i) then
				balls[i] = { x, y }
				return
			end
			if ring == 0 then break end
		end
	end
	balls[i] = { home, 0 }
end

---------------------------------------------------------------------
-- A shot. `quick` = without the track (the house trying something out)
---------------------------------------------------------------------
Pool.HIT, Pool.WALL, Pool.HOLE = 1, 2, 3
function Pool.shoot(balls, angle, speed, quick)
	local x, y, vx, vy = table.create(WHITE, 0), table.create(WHITE, 0), table.create(WHITE, 0), table.create(WHITE, 0)
	local ex, ey = table.create(WHITE, 0), table.create(WHITE, 0) -- how far it gets in the rest of a step, per second
	local on = table.create(WHITE, false)
	for i = 1, WHITE do
		local b = balls[i]
		if b then x[i], y[i], on[i] = b[1], b[2], true end
	end
	local track, potted, first = {}, {}, nil
	local t = 0
	local function note(i, kind, force) if not quick then table.insert(track, { t, i, x[i], y[i], vx[i], vy[i], kind, force }) end end
	vx[WHITE], vy[WHITE] = cos(angle) * speed, sin(angle) * speed
	note(WHITE, 0, speed)

	local function go(i, dt) -- on along its line for dt
		local v = sqrt(vx[i] * vx[i] + vy[i] * vy[i])
		if v <= 0 then return end
		local s = Pool.far(v, dt)
		x[i] += vx[i] / v * s
		y[i] += vy[i] / v * s
		local after = (v + DRAG / KEEP) * exp(-KEEP * dt) - DRAG / KEEP
		if after < 1e-4 then vx[i], vy[i] = 0, 0 else vx[i], vy[i] = vx[i] * after / v, vy[i] * after / v end
	end

	while t < 40 do
		local left, moving = STEP, false
		for _ = 1, 80 do
			moving = false
			for i = 1, WHITE do
				if on[i] and (vx[i] ~= 0 or vy[i] ~= 0) then
					moving = true
					local v = sqrt(vx[i] * vx[i] + vy[i] * vy[i])
					local s = Pool.far(v, left) / (v * left)
					ex[i], ey[i] = vx[i] * s, vy[i] * s
				else ex[i], ey[i] = 0, 0 end
			end
			if not moving then break end
			-- what happens first?
			local soon, what, who, with = left, 0, 0, 0
			for i = 1, WHITE do
				if on[i] then
					local ax, ay, bx, by = x[i], y[i], ex[i], ey[i]
					local still = bx == 0 and by == 0
					for j = i + 1, WHITE do
						if on[j] and not (still and ex[j] == 0 and ey[j] == 0) then
							local px, py, qx, qy = x[j] - ax, y[j] - ay, ex[j] - bx, ey[j] - by
							local b = px * qx + py * qy
							if b < 0 then
								local c = px * px + py * py - D * D
								-- (two that lie against each other and roll along together do not hit each other again and again)
								if c < -2 * b * soon and (c > 3e-5 or b < -0.02 * D) then
									local at = 0
									if c > 0 then
										local a = qx * qx + qy * qy
										local d = b * b - a * c
										at = d >= 0 and (-b - sqrt(d)) / a or 1e9
									end
									if at < soon then soon, what, who, with = at, 1, i, j end
								end
							end
						end
					end
					if not still then
						-- cushions, where they are straight
						if bx ~= 0 then
							local side = bx > 0 and 1 or -1
							local gap = L - R - side * ax
							if gap > -0.01 then
								local at = max(0, gap / abs(bx))
								if at < soon and abs(ay + by * at) < W - CORNER then soon, what, who, with = at, 2, i, side end
							end
						end
						if by ~= 0 then
							local side = by > 0 and 1 or -1
							local gap = W - R - side * ay
							if gap > -0.01 then
								local at = max(0, gap / abs(by))
								local cx = abs(ax + bx * at)
								if at < soon and cx > MID and cx < L - CORNER then soon, what, who, with = at, 3, i, side end
							end
						end
						-- their corners and the pockets
						if abs(ax) > L - 1 or abs(ay) > W - 1 then
							for n, q in NOSES do
								local px, py = q[1] - ax, q[2] - ay
								local b = -(px * bx + py * by)
								if b < 0 then
									local c = px * px + py * py - R * R
									if c < -2 * b * soon then
										local at = 0
										if c > 0 then
											local a = bx * bx + by * by
											local d = b * b - a * c
											at = d >= 0 and (-b - sqrt(d)) / a or 1e9
										end
										if at < soon then soon, what, who, with = at, 4, i, n end
									end
								end
							end
							for n, q in HOLES do
								local px, py = q[1] - ax, q[2] - ay
								local c = px * px + py * py - q[3] * q[3]
								if c <= 0 then soon, what, who, with = 0, 5, i, n break end
								local b = -(px * bx + py * by)
								if b < 0 and c < -2 * b * soon then
									local a = bx * bx + by * by
									local d = b * b - a * c
									local at = d >= 0 and (-b - sqrt(d)) / a or 1e9
									if at < soon then soon, what, who, with = at, 5, i, n end
								end
							end
							if abs(ax) > L + 0.1 or abs(ay) > W + 0.1 then soon, what, who, with = 0, 5, i, 1 end -- (never seen: but no ball may leave the table)
						end
					end
				end
			end
			for i = 1, WHITE do if on[i] then go(i, soon) end end
			t += soon
			left -= soon
			if what == 0 then break end
			if what == 1 then
				local i, j = who, with
				local nx, ny = x[j] - x[i], y[j] - y[i]
				local far = sqrt(nx * nx + ny * ny)
				nx, ny = nx / far, ny / far
				local close = (vx[i] - vx[j]) * nx + (vy[i] - vy[j]) * ny
				if close > 0 then
					local push = close * (1 + (close > 0.05 and BALL or 0)) / 2
					vx[i] -= push * nx vy[i] -= push * ny
					vx[j] += push * nx vy[j] += push * ny
					if not first and (i == WHITE or j == WHITE) then first = i == WHITE and j or i end
					note(i, 1, close)
					note(j, 1, 0)
				end
			elseif what == 2 then
				vx[who] = -with * abs(vx[who]) * CUSHION
				vy[who] *= RUB
				note(who, 2, abs(vx[who]))
			elseif what == 3 then
				vy[who] = -with * abs(vy[who]) * CUSHION
				vx[who] *= RUB
				note(who, 2, abs(vy[who]))
			elseif what == 4 then
				local q = NOSES[with]
				local nx, ny = x[who] - q[1], y[who] - q[2]
				local far = max(1e-6, sqrt(nx * nx + ny * ny))
				nx, ny = nx / far, ny / far
				local into = vx[who] * nx + vy[who] * ny
				if into < 0 then
					vx[who] -= (1 + NOSE) * into * nx
					vy[who] -= (1 + NOSE) * into * ny
					note(who, 2, -into)
				end
			else
				local force = sqrt(vx[who] * vx[who] + vy[who] * vy[who])
				on[who] = false
				x[who], y[who], vx[who], vy[who] = HOLES[with][1], HOLES[with][2], 0, 0
				table.insert(potted, who)
				note(who, 3, force)
			end
			if left <= 1e-9 then break end
		end
		if not moving then break end
	end
	local after = {}
	for i = 1, WHITE do after[i] = on[i] and { x[i], y[i] } or false end
	local scratch = not on[WHITE]
	if scratch then table.remove(potted, table.find(potted, WHITE)) end
	return { track = track, potted = potted, scratch = scratch, first = first, time = t, balls = after }
end

---------------------------------------------------------------------
-- The track as few bytes, and playing it
---------------------------------------------------------------------
local LINE = 22
function Pool.pack(track)
	local b = buffer.create(#track * LINE)
	for n, e in track do
		local o = (n - 1) * LINE
		buffer.writef32(b, o, e[1])
		buffer.writeu8(b, o + 4, e[2] + e[7] * 16)
		for k = 0, 3 do buffer.writef32(b, o + 5 + k * 4, e[3 + k]) end
		buffer.writeu8(b, o + 21, math.clamp(math.round(e[8] * 8), 0, 255))
	end
	return b
end
function Pool.unpack(b)
	local track = {}
	for n = 1, buffer.len(b) // LINE do
		local o = (n - 1) * LINE
		local who = buffer.readu8(b, o + 4)
		track[n] = { buffer.readf32(b, o), who % 16, buffer.readf32(b, o + 5), buffer.readf32(b, o + 9), buffer.readf32(b, o + 13), buffer.readf32(b, o + 17), who // 16, buffer.readu8(b, o + 21) / 8 }
	end
	return track
end
-- play = Pool.player(track)   play(t, move, event): move(i, x, y) for every ball that rolls, event(kind, i, x, y, force) once each
function Pool.player(track)
	local now, last = 0, {}
	return function(t, move, event)
		while now < #track and track[now + 1][1] <= t do
			now += 1
			local e = track[now]
			last[e[2]] = e
			if event then event(e[7], e[2], e[3], e[4], e[8]) end
		end
		for i, e in last do
			local v = sqrt(e[5] * e[5] + e[6] * e[6])
			local s = v > 0 and Pool.far(v, t - e[1]) / v or 0
			move(i, e[3] + e[5] * s, e[4] + e[6] * s)
			if e[7] == 3 then last[i] = nil end
		end
	end
end

---------------------------------------------------------------------
-- The line one aims with
---------------------------------------------------------------------
-- { far, x, y = where the white one is then, ball = which one it hits (nil: a cushion), ox, oy = where that one goes, wx, wy = where the
--   white one goes on, full = how full the hit is (1 = straight) }
function Pool.aim(balls, angle)
	local w = balls[WHITE]
	local dx, dy = cos(angle), sin(angle)
	local far, ball = 1e9, nil
	for i = 1, WHITE - 1 do
		local b = balls[i]
		if b then
			local px, py = b[1] - w[1], b[2] - w[2]
			local along = px * dx + py * dy
			if along > 0 then
				local d = along * along - (px * px + py * py - D * D)
				if d > 0 then
					local at = max(0, along - sqrt(d))
					if at < far then far, ball = at, i end
				end
			end
		end
	end
	if not ball then
		if dx ~= 0 then far = min(far, max(0, (L - R - w[1] * math.sign(dx)) / abs(dx))) end
		if dy ~= 0 then far = min(far, max(0, (W - R - w[2] * math.sign(dy)) / abs(dy))) end
	end
	local r = { far = far, x = w[1] + dx * far, y = w[2] + dy * far, ball = ball }
	if ball then
		local b = balls[ball]
		r.ox, r.oy = (b[1] - r.x) / D, (b[2] - r.y) / D
		r.full = math.clamp(dx * r.ox + dy * r.oy, 0, 1)
		r.wx, r.wy = dx - r.full * r.ox, dy - r.full * r.oy
		local s = sqrt(r.wx * r.wx + r.wy * r.wy)
		if s > 1e-6 then r.wx, r.wy = r.wx / s, r.wy / s end
	end
	return r
end
-- how far a ball can go from x, y that way before there is a cushion or another ball (for the long line of FÁCIL)
function Pool.open(balls, i, x, y, dx, dy)
	local far = 1e9
	if dx ~= 0 then far = min(far, max(0, (L - R * 0.6 - x * math.sign(dx)) / abs(dx))) end
	if dy ~= 0 then far = min(far, max(0, (W - R * 0.6 - y * math.sign(dy)) / abs(dy))) end
	for j = 1, WHITE - 1 do
		local b = balls[j]
		if b and j ~= i then
			local px, py = b[1] - x, b[2] - y
			local along = px * dx + py * dy
			if along > 0 then
				local d = along * along - (px * px + py * py - D * D)
				if d > 0 then far = min(far, max(0, along - sqrt(d))) end
			end
		end
	end
	return far
end

---------------------------------------------------------------------
-- The house
---------------------------------------------------------------------
-- where to send a ball so it falls: the middle of each opening
local GOALS = { { -4.84, -2.34 }, { -4.84, 2.34 }, { 4.84, -2.34 }, { 4.84, 2.34 }, { 0, -2.5 }, { 0, 2.5 } }
local function clear(balls, x1, y1, x2, y2, skip)
	local dx, dy = x2 - x1, y2 - y1
	local far = sqrt(dx * dx + dy * dy)
	if far < 1e-6 then return true end
	dx, dy = dx / far, dy / far
	for j = 1, WHITE - 1 do
		local b = balls[j]
		if b and j ~= skip then
			local px, py = b[1] - x1, b[2] - y1
			local along = px * dx + py * dy
			if along > -R and along < far + R then
				local off = abs(px * dy - py * dx)
				if off < D * 0.99 then return false end
			end
		end
	end
	return true
end
-- every ball that can be sent straight into a pocket: { ball, angle, speed, ease = how far off (radians) one can be and still make it }
function Pool.options(balls)
	local list = {}
	local w = balls[WHITE]
	for i = 1, WHITE - 1 do
		local b = balls[i]
		if b then
			for n, q in GOALS do
				local ux, uy = q[1] - b[1], q[2] - b[2]
				local out = sqrt(ux * ux + uy * uy)
				if out > 0.02 then
					ux, uy = ux / out, uy / out
					local gx, gy = b[1] - D * ux, b[2] - D * uy
					local cx, cy = gx - w[1], gy - w[2]
					local far = sqrt(cx * cx + cy * cy)
					local full = far > 0.02 and (cx * ux + cy * uy) / far or 1
					local steep = n > 4 and abs(uy) or 1 -- (a middle pocket only takes what comes from the front)
					if full > 0.26 and steep > 0.6 and abs(gx) <= L - R + 0.01 and abs(gy) <= W - R + 0.01 and clear(balls, w[1], w[2], gx, gy, i) and clear(balls, b[1], b[2], q[1], q[2], i) then
						local room = n > 4 and 0.2 * steep or 0.17
						local ease = math.atan(room / out) * D * full / max(0.35, far)
						local speed = Pool.speedFor(far, Pool.speedFor(out, 1.7) / (full * (1 + BALL) / 2))
						if speed < Pool.HARD then table.insert(list, { ball = i, goal = n, angle = far > 0.02 and atan2(cy, cx) or atan2(uy, ux), speed = speed, ease = ease }) end
					end
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.ease > b.ease end)
	return list
end

-- level = one of Goods.POOL: miss = how often it misses (by a hair, like people do), pick = plays any of its best so many shots,
-- plan = tries so many of them out first, at three speeds. (off = degrees it can be wrong instead: the tests play people with that.)
-- random() gives 0 .. 1, rest() is called between two tries
function Pool.think(balls, level, random, rest, start)
	random = random or math.random
	local function wrong(angle, ease)
		if level.off then return angle + math.rad(level.off) * ((random() + random() + random()) / 1.5 - 1) end
		ease = min(ease or 0.03, 0.12)
		if random() < level.miss then return angle + ease * (1.25 + 0.75 * random()) * (random() < 0.5 and -1 or 1) end
		return angle + ease * 0.5 * (2 * random() - 1)
	end
	local w = balls[WHITE]
	if start then -- the first shot: hard into the others
		local b = balls[1]
		return atan2(b[2] - w[2], b[1] - w[1]) + 0.03 * (random() - 0.5), Pool.HARD * (0.8 + 0.2 * random())
	end
	local list = Pool.options(balls)
	if level.plan then
		-- does it fall, does the white one stay, and what is there to play then?
		local best, value = nil, 0
		for n = 1, min(#list, level.plan) do
			local o = list[n]
			for _, more in { 1, 1.35, 1.8 } do
				local speed = min(Pool.HARD, o.speed * more)
				local r = Pool.shoot(balls, o.angle, speed, true)
				if #r.potted > 0 and not r.scratch then
					local next = Pool.options(r.balls)[1]
					local v = min(1, o.ease / 0.02) * (1 + 0.25 * (#r.potted - 1)) + 0.6 * min(1, (next and next.ease or 0) / 0.02)
					if v > value then best, value = { angle = o.angle, speed = speed, ease = o.ease }, v end
				end
				if rest then rest() end
			end
		end
		if best then return wrong(best.angle, best.ease), best.speed end
		-- nothing straight: anything that falls after all
		for _ = 1, 36 do
			local angle, speed = random() * 2 * math.pi, 9 + 16 * random()
			local r = Pool.shoot(balls, angle, speed, true)
			if rest then rest() end
			if #r.potted > 0 and not r.scratch then return wrong(angle, 0.01), speed end
		end
	end
	if #list > 0 then
		local o = list[level.pick and 1 + math.floor(random() * min(#list, level.pick)) or 1]
		return wrong(o.angle, o.ease), min(Pool.HARD, o.speed * (1.05 + 0.3 * random()))
	end
	-- at the nearest one it can see, or just at the nearest one
	local near, far, seen = nil, 1e9, false
	for i = 1, WHITE - 1 do
		local b = balls[i]
		if b then
			local d = sqrt((b[1] - w[1]) ^ 2 + (b[2] - w[2]) ^ 2)
			local see = clear(balls, w[1], w[2], b[1], b[2], i)
			if (see and not seen) or (see == seen and d < far) then near, far, seen = b, d, see end
		end
	end
	return wrong(atan2(near[2] - w[2], near[1] - w[1])), 8 + 6 * random()
end

return Pool
