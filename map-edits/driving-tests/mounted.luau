-- Somebody on the horse (src/shared/Vehicle/Horse.luau and Rider.luau together), checked without Roblox in every gait, turning,
-- jumping, sliding and on its hind legs: do the hands stay on the reins and the feet in the stirrups, does no joint come
-- apart, does nobody sink into the saddle or the neck?
--   lune run mounted.luau                          -> a table and "RESULT: OK"
--   lune run mounted.luau draw <case> [frames]     -> the bones of the horse and the parts of the avatar as JSON (to draw them)
local process, serde, fs, luau = require("@lune/process"), require("@lune/serde"), require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local Avatar = require("./avatar")
local root = fs.isFile("src/shared/Vehicle/Horse.luau") and "" or "../../"
local function load(name) return luau.load(fs.readFile(root .. "src/shared/Vehicle/" .. name .. ".luau"), { debugName = name, environment = { Vector3 = V3, CFrame = CF } })() end
local Horse, Rider = load("Horse"), load("Rider")

local bone = {}
for name, p in serde.decode("json", fs.readFile(root .. "map-edits/017_horse/bones.json")) do bone[name] = V3.new(p[1], p[2], p[3]) end
-- the rider's points: the same numbers map-edits/017_horse/assemble.luau writes on the model
local text = fs.readFile(root .. "map-edits/017_horse/assemble.luau")
local function point(name)
	local x, y, z = string.match(text, name .. " = V%(([-%d.]+), ([-%d.]+), ([-%d.]+)%)")
	return V3.new(tonumber(x), tonumber(y), tonumber(z))
end
local hand = point("RiderHand")
local points = { hip = point("RiderHip"), hand = CF.new(hand), grip = point("RiderGrip").Unit, foot = point("RiderFoot") }
local seat = CF.new(0, 3.45 + 0.2 + 1.4864, 0.08) -- where the avatar's root part is while it sits there

local FLAT = -1.35
local function going(v, more)
	return function() local h = { speed = v, front = FLAT, hind = FLAT, ridden = true } for k, x in more or {} do h[k] = x end return h end
end
local CASES = {
	parado = { going(0), 1 }, paso = { going(4.5), 2 }, trote = { going(12), 2 }, medio = { going(24), 2 }, galope = { going(44), 2 }, nitro = { going(63, { nitro = 1 }), 2 },
	atras = { going(-6), 2 }, derecha = { going(26, { steer = 0.35 }), 2 }, izquierda = { going(26, { steer = -0.35 }), 2 }, tope = { going(6, { steer = 0.7 }), 2 },
	subida = { going(12, { front = FLAT + 0.6, hind = FLAT - 0.5 }), 2 }, bajada = { going(12, { front = FLAT - 0.5, hind = FLAT + 0.6 }), 2 },
	rayar = { going(30, { hand = 1 }), 1.2 }, caballito = { going(0, { rear = true }), 1.5 },
	salto = { function(t)
		local fly = t > 0 and t < 0.857
		return { speed = 34, front = not fly and FLAT or nil, hind = not fly and FLAT or nil, vy = fly and 18 - 42 * t or 0, ridden = true, air = fly }
	end, 1.5 },
}
local ORDER = { "parado", "paso", "trote", "medio", "galope", "nitro", "atras", "derecha", "izquierda", "tope", "subida", "bajada", "rayar", "caballito", "salto" }

local function avatar(tall, wide)
	local body, sizes = { sole = {} }, {}
	local s = V3.new(wide, tall, wide)
	for n, p in Avatar.parts do sizes[n] = V3.new(p[1], p[2], p[3]) * s end
	for n, j in Avatar.joints do body[n] = { c0 = CF.new(V3.new(j[3][1], j[3][2], j[3][3]) * s), c1 = CF.new(V3.new(j[4][1], j[4][2], j[4][3]) * s) } end
	for _, side in { "Left", "Right" } do body.sole[side] = sizes[side .. "Foot"].Y / 2 end
	return body, sizes
end
local NAMES = { Hips = "LowerTorso", Chest = "UpperTorso", Head = "Head", LeftArm = "LeftUpperArm", LeftFore = "LeftLowerArm", LeftHand = "LeftHand", RightArm = "RightUpperArm", RightFore = "RightLowerArm", RightHand = "RightHand",
	LeftUpper = "LeftUpperLeg", LeftLower = "LeftLowerLeg", LeftEnd = "LeftFoot", RightUpper = "RightUpperLeg", RightLower = "RightLowerLeg", RightEnd = "RightFoot" }

local DT = 1 / 60
local function run(case, body, frames, each)
	local how, warm = CASES[case][1], CASES[case][2]
	local horse = setmetatable({ s = Horse.state(), base = CF.new(), hold = CF.new() }, Horse)
	local r = Rider.state()
	local function step(t, n)
		local h = how(t)
		Horse.follow(horse.s, DT, h)
		local pose = Horse.solve(bone, horse.s)
		horse.base, horse.hold = pose.base, Horse.hands(horse.s)
		local ride = horse:rider({ air = h.air })
		Rider.follow(r, DT, ride)
		if n then
			local parts = Rider.solve(body, points, ride.hold, r)
			each(n, pose, parts, ride, Rider.transforms(body, ride.base:ToObjectSpace(seat), table.clone(parts)), horse.s, r)
		end
	end
	for i = 1, math.floor(warm / DT) do step(i * DT - warm) end
	for i = 1, frames do step(i * DT, i) end
end

if process.args[1] == "draw" then
	local out = {}
	local body, sizes = avatar(tonumber(process.args[4]) or 1, tonumber(process.args[5]) or 1)
	run(process.args[2], body, tonumber(process.args[3]) or 1, function(_, pose, parts, ride)
		local f = { bones = {}, parts = {}, hold = {} }
		for name, cf in pose do if name ~= "steps" and name ~= "base" then f.bones[name] = { cf:GetComponents() } end end
		for key, name in NAMES do table.insert(f.parts, { name = name, size = { sizes[name].X, sizes[name].Y, sizes[name].Z }, cf = { (ride.base * parts[key]):GetComponents() } }) end
		for _, k in { 1, -1 } do local p = (ride.base * ride.hold * CF.new(hand * V3.new(k, 1, 1))).Position table.insert(f.hold, { p.X, p.Y, p.Z }) end
		table.insert(out, f)
	end)
	print(serde.encode("json", out))
	return
end

local bad, said = 0, {}
local function check(ok, what) if not ok then bad += 1 if not said[what] then said[what] = true print("   PROBLEM: " .. what) end end end
for _, size in { { "normal", 1, 1 }, { "bajito", 0.8, 0.9 }, { "alto", 1.05, 1 }, { "delgado", 1.05, 0.7 } } do
	local body, sizes = avatar(size[2], size[3])
	for _, case in ORDER do
		local worst, handOff, footOff, knee, elbow, sits, near = 0, 0, 0, 999, 999, 999, 999
		run(case, body, 120, function(_, pose, p, ride, t, s)
			for name, cf in t do
				if name ~= "Root" then worst = math.max(worst, cf.Position.Magnitude) end
				for _, v in { cf:GetComponents() } do if v ~= v then worst = 99 end end
			end
			for _, side in { "Right", "Left" } do
				local m = V3.new(side == "Right" and 1 or -1, 1, 1)
				handOff = math.max(handOff, (p[side .. "Hand"].Position - (ride.hold * CF.new(hand * m)).Position).Magnitude)
				footOff = math.max(footOff, ((p[side .. "End"] * CF.new(0, -sizes[side .. "Foot"].Y / 2, 0)).Position - points.foot * m).Magnitude)
				local function bend(a, b) return math.deg(math.acos(math.clamp(a.UpVector:Dot(b.UpVector), -1, 1))), a:VectorToObjectSpace(-b.UpVector).Z end
				local kb, kz = bend(p[side .. "Upper"], p[side .. "Lower"])
				local eb, ez = bend(p[side .. "Arm"], p[side .. "Fore"])
				knee, elbow = math.min(knee, 180 - kb), math.min(elbow, 180 - eb)
				check(kz > -0.02, case .. "/" .. size[1] .. ": knee bends forward")
				check(ez < 0.08, case .. "/" .. size[1] .. ": elbow bends backward")
			end
			-- the seat of the pants over the saddle, and the chest away from the neck (its top line from the withers to the poll)
			sits = math.min(sits, (p.Hips * CF.new(0, -sizes.LowerTorso.Y / 2, 0)).Position.Y - 3.62)
			local neck = pose.base:Inverse() * pose.neck
			for _, y in { 1.0, 1.5, 2.0 } do
				local crest = (neck * CF.new(V3.new(0, 4.2 + (y - 1.5) * 0.7, -1.5 - (y - 1.5) * 0.7) - bone.neck)).Position
				for _, q in { "Chest", "Head" } do
					local at = p[q]:PointToObjectSpace(crest)
					local h = (q == "Chest" and sizes.UpperTorso or sizes.Head) / 2
					local out = V3.new(math.max(0, math.abs(at.X) - h.X), math.max(0, math.abs(at.Y) - h.Y), math.max(0, math.abs(at.Z) - h.Z)).Magnitude
					near = math.min(near, out)
				end
			end
		end)
		print(string.format("%-8s %-10s joints %.4f  hand off %.3f  foot off %.3f  smallest knee %3.0f  elbow %3.0f  over the saddle %5.2f  to the neck %.2f", size[1], case, worst, handOff, footOff, knee, elbow, sits, near))
		check(worst < 0.02, case .. "/" .. size[1] .. ": a joint comes apart")
		check(handOff < 0.25, case .. "/" .. size[1] .. ": hand off the reins " .. string.format("%.2f", handOff))
		check(footOff < (size[2] < 0.9 and 0.45 or 0.08), case .. "/" .. size[1] .. ": foot out of the stirrup " .. string.format("%.2f", footOff))
		check(sits > -0.12, case .. "/" .. size[1] .. ": sinks into the saddle " .. string.format("%.2f", sits))
		check(near > 0.02, case .. "/" .. size[1] .. ": body in the neck")
	end
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
