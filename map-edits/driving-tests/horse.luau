-- How the horse moves (src/shared/Vehicle/Horse.luau), checked without Roblox: do its bones stay together, do the hooves
-- stay where they step, does every joint bend the right way, in every gait, turning, jumping, sliding, on its hind legs?
--   lune run horse.luau                          -> a table and "RESULT: OK"
--   lune run horse.luau draw <case> [frames]     -> where every bone is, as JSON, one entry per frame (to draw it)
local process, serde, fs, luau = require("@lune/process"), require("@lune/serde"), require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local root = fs.isFile("src/shared/Vehicle/Horse.luau") and "" or "../../"
local Horse = luau.load(fs.readFile(root .. "src/shared/Vehicle/Horse.luau"), { debugName = "Horse", environment = { Vector3 = V3, CFrame = CF } })()

local bone = {}
for name, p in serde.decode("json", fs.readFile(root .. "map-edits/017_horse/bones.json")) do bone[name] = V3.new(p[1], p[2], p[3]) end

-- how(t) = what the horse is doing t seconds after it began; `warm` = seconds before the first frame counts
local FLAT = -1.35
local function going(v, more)
	return function() local h = { speed = v, front = FLAT, hind = FLAT, ridden = true } for k, x in more or {} do h[k] = x end return h end
end
local CASES = {
	parado = { going(0), 1 }, solo = { going(0, { ridden = false }), 9 }, paso = { going(4.5), 2 }, trote = { going(12), 2 }, medio = { going(24), 2 }, galope = { going(44), 2 }, nitro = { going(63, { nitro = 1 }), 2 },
	atras = { going(-6), 2 }, derecha = { going(26, { steer = 0.35 }), 2 }, izquierda = { going(26, { steer = -0.35 }), 2 },
	subida = { going(12, { front = FLAT + 0.6, hind = FLAT - 0.5 }), 2 }, bajada = { going(12, { front = FLAT - 0.5, hind = FLAT + 0.6 }), 2 }, ladeado = { going(10, { side = 0.3 }), 2 },
	rayar = { going(30, { hand = 1 }), 1.2 }, caballito = { going(0, { rear = true }), 1.5 },
	salto = { function(t) -- the jump: 18 studs/s up, gravity 42
		local fly = t > 0 and t < 0.857
		return { speed = 34, front = not fly and FLAT or nil, hind = not fly and FLAT or nil, vy = fly and 18 - 42 * t or 0, ridden = true }
	end, 1.5 },
}
local DT = 1 / 60
local function run(case, frames, each)
	local how, warm = CASES[case][1], CASES[case][2]
	local s = Horse.state()
	for i = 1, math.floor(warm / DT) do Horse.follow(s, DT, how(i * DT - warm)) end
	for i = 1, frames do
		local h = how(i * DT)
		Horse.follow(s, DT, h)
		each(i, Horse.solve(bone, s), s, h)
	end
end

if process.args[1] == "draw" then
	local out = {}
	run(process.args[2], tonumber(process.args[3]) or 1, function(_, pose, s)
		local f = { gait = s.gait, phase = s.phase, bones = {} }
		for name, cf in pose do if name ~= "steps" and name ~= "base" then f.bones[name] = { cf:GetComponents() } end end
		table.insert(out, f)
	end)
	print(serde.encode("json", out))
	return
end

-- which bones hang on which, and how far apart they may drift (the shoulder blade and the hip glide under the skin)
local LINKS = { { "neck", "trunk", 0.001 }, { "head", "neck", 0.001 } }
for _, x in { "D", "I" } do
	for _, l in { { "forearm", "shoulder", 0.001 }, { "cannon", "forearm", 0.02 }, { "hoof", "cannon", 0.02 }, { "gaskin", "thigh", 0.001 }, { "hcannon", "gaskin", 0.02 }, { "hhoof", "hcannon", 0.02 }, { "shoulder", "trunk", 0.43 }, { "thigh", "trunk", 0.31 } } do
		table.insert(LINKS, { l[1] .. x, l[2] .. x, l[3] })
	end
end
local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end end
print("case        gait  apart   slip   under   above  knee(min)  hock(min)  reach")
for _, case in { "parado", "solo", "paso", "trote", "medio", "galope", "nitro", "atras", "derecha", "izquierda", "subida", "bajada", "ladeado", "rayar", "caballito", "salto" } do
	local apart, slip, under, above, knee, hock, jumpy = 0, 0, 0, 0, 180, 180, 0
	local last, lastPose
	local gait
	run(case, 240, function(_, pose, s, h)
		gait = s.gait
		for _, l in LINKS do
			local a, b = pose[l[1]], pose[l[2]] or pose["trunk"]
			local parent = pose[l[2]] and l[2] or "trunk"
			local d = (a.Position - (b * CF.new(bone[l[1]] - bone[parent])).Position).Magnitude
			check(d <= l[3] + 1e-3, case .. ": " .. l[1] .. " comes off by " .. string.format("%.3f", d))
			if l[3] < 0.1 then apart = math.max(apart, d) end
		end
		for name, cf in pose do
			if typeof(cf) == "CFrame" or name ~= "steps" and name ~= "base" then
				local x = { cf:GetComponents() }
				for _, v in x do check(v == v, case .. ": not a number in " .. name) end
				if lastPose and lastPose[name] then jumpy = math.max(jumpy, (cf.Position - lastPose[name].Position).Magnitude) end
			end
		end
		-- a hoof on the ground has to move backwards exactly as fast as the horse goes forward
		for n, st in pose.steps do
			local ground = (h.front and h.hind) and (h.front + h.hind) / 2 + (h.hind - h.front) / 4.2 * st.at.Z + (h.side or 0) * st.at.X or nil
			local toe = st.front and V3.new(0, -0.68, -0.54) or V3.new(0, -0.70, -0.52)
			local real = (pose[(st.front and "hoof" or "hhoof") .. st.side] * CF.new(toe)).Position
			if st.down and ground and s.rear < 0.05 then
				if real.Y < ground then under = math.max(under, ground - real.Y) else above = math.max(above, real.Y - ground) end
				if last and last[n].down and s.slide < 0.05 and math.max(s.offF, s.offH) < 0.05 then slip = math.max(slip, math.abs((real.Z - last[n].real.Z) / DT - h.speed)) end
			end
			st.real = real
		end
		last, lastPose = pose.steps, pose
		for _, x in { "D", "I" } do
			local function angle(a, b, c) local u, v = (a - b).Unit, (c - b).Unit return math.deg(math.acos(math.clamp(u:Dot(v), -1, 1))) end
			local e, kn, f = pose["forearm" .. x].Position, pose["cannon" .. x].Position, pose["hoof" .. x].Position
			knee = math.min(knee, angle(e, kn, f))
			local st, ho, g = pose["gaskin" .. x].Position, pose["hcannon" .. x].Position, pose["hhoof" .. x].Position
			hock = math.min(hock, angle(st, ho, g))
		end
	end)
	print(string.format("%-11s %.1f  %6.4f %6.2f  %6.3f  %6.3f  %6.0f  %9.0f   %.2f/frame", case, gait, apart, slip, under, above, knee, hock, jumpy))
	check(under < 0.12, case .. ": a hoof goes into the ground")
	check(above < 0.45, case .. ": a hoof that should stand floats")
	check(knee > 20 and hock > 20, case .. ": a leg folds up")
	if case ~= "salto" then check(slip < (gait > 3.5 and 14 or gait > 2.5 and 6 or 2.5), case .. ": the hooves slip " .. string.format("%.1f", slip)) end
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
