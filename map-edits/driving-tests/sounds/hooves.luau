-- What the horse sounds like (src/shared/Vehicle/Hooves.luau on top of Horse.luau), without Roblox.
--   lune run hooves.luau                         the beat of every gait at different frame rates, which knocks are played, what it says when -> RESULT: OK
--   lune run hooves.luau table > hooves.json     the recordings, for hooves.py (evens them out)
--   lune run hooves.luau ride [surface] [computer] > ride.json     one ride with everything in it, for hooves.py (makes a sound file)
local process, serde, fs, luau = require("@lune/process"), require("@lune/serde"), require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local root = fs.isFile("src/shared/Vehicle/Horse.luau") and "" or "../../../"
local function load(name) return luau.load(fs.readFile(root .. "src/shared/Vehicle/" .. name .. ".luau"), { debugName = name, environment = { Vector3 = V3, CFrame = CF } })() end
local Horse, Hooves = load("Horse"), load("Hooves")
local bone = {}
for name, p in serde.decode("json", fs.readFile(root .. "map-edits/017_horse/bones.json")) do bone[name] = V3.new(p[1], p[2], p[3]) end
local FLAT = -1.35

if process.args[1] == "table" then
	print(serde.encode("json", { knocks = Hooves.Knocks, says = Hooves.Says, on = Hooves.On }))
	return
end

-- a horse that runs and says which sounds it makes: step(dt, how) returns the list
local function new(surface, phone)
	local s, landed, voice = Horse.state(), {}, Hooves.voice()
	local h = { s = s, landed = landed, voice = voice }
	function h.step(dt, how)
		local before = s.phase
		Horse.follow(s, dt, how)
		local pose = Horse.solve(bone, s)
		Horse.beat(s, pose, before, landed)
		local g = { contact = how.front ~= nil, surface = surface, slide = (how.hand or 0) * 12 }
		return voice:update(dt, { on = how.ridden, speed = math.abs(how.speed), hooves = landed, steps = pose.steps, breath = s.breath, rear = how.rear, jumps = how.jumps or 0, nitro = how.nitro, wheels = { g, g } }, phone)
	end
	return h
end
local function hitOf(p) -- when the hoof itself is heard, after the sound starts
	for _, k in Hooves.Knocks[p.set].hits do if math.abs(k.at + k.long - p.to) < 1e-6 then return (k.at - p.from) / p.speed, k end end
	error("not a knock")
end

if process.args[1] == "ride" then
	-- gets on, walks, trots, canters, gallops, sprints, jumps, slides to a stop, stands up, stands around
	local phone, surface = process.args[3] ~= "computer", process.args[2] or "dirt"
	local h, out, dt, t, v = new(surface, phone), {}, 1 / 60, 0, 0
	math.randomseed(4)
	local plan = { { 3, 0 }, { 3, 5 }, { 3, 12 }, { 3, 24 }, { 4, 44 }, { 3, 62, nitro = 1 }, { 3, 44, jump = true }, { 1.4, 0, hand = 1, rate = 30 }, { 1, 0 }, { 2.2, 0, rear = true }, { 8, 0 } }
	local jumps = 0
	for _, step in plan do
		if step.jump then jumps += 1 end
		for i = 1, math.floor(step[1] / dt) do
			local rate = step.rate or 22
			v += math.clamp(step[2] - v, -rate * dt, rate * dt)
			local fly = step.jump and i * dt < 0.85
			local how = { speed = v, ridden = true, front = not fly and FLAT or nil, hind = not fly and FLAT or nil, vy = fly and 20.5 - 48 * i * dt or 0, hand = step.hand, rear = step.rear, nitro = step.nitro or 0, jumps = jumps }
			for _, p in h.step(dt, how) do table.insert(out, { t = t, set = p.set, id = p.id, from = p.from, to = p.to, volume = p.volume, speed = p.speed, name = p.name }) end
			t += dt
		end
	end
	print(serde.encode("json", { seconds = t, plan = plan, sounds = out }))
	return
end

local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end end

-- the beat: when is each knock heard, and when should it be? The truth = the same ride at 2000 frames a second
print("gait          speed   strides/s   beats of one stride (parts of it)          knocks off the beat by, ms: 120 fps  60 fps  30 fps  20-60 fps")
for _, c in { { 1, 4.5 }, { 2, 12 }, { 3, 24 }, { 4, 46 }, { 4, 70 } } do
	local v = c[2]
	local function ride(frames, seconds)
		local h, t, heard = new("dirt", true), 0, {}
		math.randomseed(1)
		while t < seconds do
			local dt = type(frames) == "function" and frames() or 1 / frames
			local list = h.step(dt, { speed = v, front = FLAT, hind = FLAT, ridden = true })
			t += dt
			for _, p in list do
				if p.set ~= "voice" then table.insert(heard, t + hitOf(p)) end
			end
		end
		return heard, h.s.rate
	end
	local truth, rate = ride(2000, 7)
	local beats, first = {}, nil
	for _, t in truth do if t > 4 and #beats < 5 then first = first or t table.insert(beats, string.format("%.2f", (t - first) * rate)) end end
	local off = {}
	for i, frames in { 120, 60, 30, function() return 1 / (20 + 40 * math.random()) end } do
		local worst, n = 0, 0
		for _, t in ride(frames, 7) do
			if t > 3 and t < 6.8 then
				local best = 9
				for _, x in truth do best = math.min(best, math.abs(x - t)) end
				-- (its phase drifts a little with the frame rate while it gets going: only the spread counts)
				n += 1
				worst = math.max(worst, best)
			end
		end
		off[i] = worst * 1000
		check(n > 3.8 * rate * (c[1] == 2 and 3.4 or 3.7), string.format("%s: only %d knocks", Horse.Names[c[1]], n))
	end
	print(string.format("%-13s %4.0f   %8.2f   %-48s %6.1f %7.1f %7.1f %9.1f", Horse.Names[c[1]], v, rate, table.concat(beats, " "), off[1], off[2], off[3], off[4]))
end

-- the spread of the beat itself: the pauses between knocks of a steady gallop, compared to the ones they should be
for _, c in { { "60 fps", 1 / 60 }, { "30 fps", 1 / 30 } } do
	local h, t, times = new("road", true), 0, {}
	while t < 12 do
		local list = h.step(c[2], { speed = 46, front = FLAT, hind = FLAT, ridden = true })
		t += c[2]
		for _, p in list do if p.set == "road" and t > 4 then table.insert(times, t + hitOf(p)) end end
	end
	local worst = 0
	for i = 5, #times do worst = math.max(worst, math.abs((times[i] - times[i - 4]) - 1 / h.s.rate)) end
	print(string.format("steady gallop at %s: a stride is off by %.2f ms at most (%d knocks)", c[1], worst * 1000, #times))
	check(worst < 0.002, "the gallop is not even")
end

-- the knocks themselves: never the same twice in a row (within 3), always inside the recording, never too loud
do
	local h, last, most, least, count = new("dirt", true), {}, 0, 9, 0
	for _ = 1, 60 * 60 do
		for _, p in h.step(1 / 60, { speed = 46, front = FLAT, hind = FLAT, ridden = true }) do
			if p.set == "dirt" then
				local _, k = hitOf(p)
				for i = 1, 3 do check(last[i] ~= k, "the same knock again") end
				last[3], last[2], last[1] = last[2], last[1], k
				check(p.from >= 0 and p.to > p.from, "outside the recording")
				most, least, count = math.max(most, p.volume), math.min(least, p.volume), count + 1
			end
		end
	end
	print(string.format("one minute of gallop: %d knocks, volume %.2f to %.2f", count, least, most))
	check(most < 1.6, "a knock is too loud")
end

-- what it says
do
	local h, said = new("grass", true), {}
	local t = 0
	local jumps = 0
	local function ride(what, seconds, how)
		said[what] = {}
		for _ = 1, seconds * 60 do
			t += 1 / 60
			for _, p in h.step(1 / 60, how) do if p.set == "voice" then said[what][p.name] = (said[what][p.name] or 0) + 1 end end
		end
	end
	local ground = { front = FLAT, hind = FLAT }
	local function how(o) for k, x in ground do if o[k] == nil then o[k] = x end end o.jumps = jumps return o end
	ride("alone", 3, how({ speed = 0 }))
	ride("getting on", 2, how({ speed = 0, ridden = true }))
	ride("walking", 10, how({ speed = 5, ridden = true }))
	ride("galloping", 8, how({ speed = 46, ridden = true }))
	ride("sprint", 3, how({ speed = 62, ridden = true, nitro = 1 }))
	jumps += 1
	ride("jump", 0.8, { speed = 40, vy = 10, ridden = true, jumps = jumps })
	ride("standing", 25, how({ speed = 0, ridden = true }))
	ride("on its hind legs", 1.5, how({ speed = 0, ridden = true, rear = true }))
	for _, what in { "alone", "getting on", "walking", "galloping", "sprint", "jump", "standing", "on its hind legs" } do
		local parts = {}
		for name, n in said[what] do table.insert(parts, name .. " x" .. n) end
		table.sort(parts)
		print(string.format("%-18s %s", what, #parts > 0 and table.concat(parts, ", ") or "-"))
	end
	check(said["getting on"].nicker == 1, "it does not say hello")
	check(next(said.walking) == nil, "it talks while it walks")
	check((said.galloping.out1 or 0) + (said.galloping.out2 or 0) >= 14, "it does not breathe")
	check(said.jump.grunt == 1, "no grunt for the jump") check(said["on its hind legs"].neigh == 1, "no neigh")
	check((said.standing.blow or 0) + (said.standing.nicker or 0) >= 2 and (said.standing.blow or 0) + (said.standing.nicker or 0) <= 5, "standing around: too quiet or too talkative")
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
