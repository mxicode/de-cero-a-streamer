-- The rider of the motorcycle (src/shared/Vehicle/Rider.luau), checked with Roblox's default avatar and with short, tall
-- and thin ones: do the hands stay on the grips and the feet on the pegs, and do elbows and knees bend the right way?
--   lune run rider.luau                 -> a table and "RESULT: OK"
--   lune run rider.luau draw <case>     -> the parts of the avatar as JSON (to draw them)
local process, serde, fs, luau = require("@lune/process"), require("@lune/serde"), require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local Avatar = require("./avatar")

local source = fs.readFile((fs.isFile("src/shared/Vehicle/Rider.luau") and "" or "../../") .. "src/shared/Vehicle/Rider.luau")
local Rider = luau.load(source, { debugName = "Rider", environment = { Vector3 = V3, CFrame = CF } })()

-- where things are on the motorcycle (the same numbers map-edits/013_motorcycle writes on the model)
local points = { hip = V3.new(0, 1.85, 1.0), hand = CF.new(1.1, 2.755, -0.554), grip = V3.new(0.44, 0.021, 0.12).Unit, foot = V3.new(0.93, 0.1, 0.42) }
local RAKE, TRAIL = math.rad(27), 0.27
local fork = CF.new(0, -0.15, -2.1) * CF.Angles(RAKE, 0, 0) * CF.new(0, 0, TRAIL)
local function steered(steer) return fork * CF.Angles(0, -steer, 0) * fork:Inverse() end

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

local CASES = {
	parado = {}, recto = { gas = 0.6, speed = 40 }, izquierda = { steer = -0.35, lean = -0.6, speed = 25 }, derecha = { steer = 0.35, lean = 0.6, speed = 25 },
	tope = { steer = 0.66, speed = 3 }, frenando = { brake = 1, speed = 40 }, salto = { air = true, speed = 40 }, caballito = { up = 0.35, back = 1, gas = 1, speed = 30, nod = -0.3 },
}
local function run(case, tall, wide)
	local body, sizes = avatar(tall, wide)
	local how, s = CASES[case], Rider.state()
	for _ = 1, 240 do Rider.follow(s, 1 / 60, how) end
	local st = steered(how.steer or 0)
	local parts = Rider.solve(body, points, st, s)
	return body, sizes, parts, st, Rider.transforms(body, CF.new(0, 1.35 + 0.25 + 1.4864, 1.0), table.clone(parts))
end

if process.args[1] == "draw" then
	local _, sizes, parts = run(process.args[2] or "recto", tonumber(process.args[3]) or 1, tonumber(process.args[4]) or 1)
	local out = {}
	for key, name in NAMES do table.insert(out, { name = name, size = { sizes[name].X, sizes[name].Y, sizes[name].Z }, cf = { parts[key]:GetComponents() } }) end
	print(serde.encode("json", { parts = out, steer = CASES[process.args[2] or "recto"].steer or 0 }))
	return
end

local bad = 0
local function check(ok, what) if not ok then bad += 1 print("   PROBLEM: " .. what) end end
for _, size in { { "normal", 1, 1 }, { "bajito", 0.8, 0.9 }, { "alto", 1.05, 1 }, { "delgado", 1.05, 0.7 } } do
	for _, case in { "parado", "recto", "izquierda", "derecha", "tope", "frenando", "salto", "caballito" } do
		local body, sizes, p, st, t = run(case, size[2], size[3])
		local worst, handOff, footOff, knee, elbow, lift = 0, 0, 0, 999, 999, 0
		for name, cf in t do
			if name ~= "Root" then worst = math.max(worst, cf.Position.Magnitude) end
			local x = { cf:GetComponents() }
			for _, v in x do if v ~= v then worst = 99 end end
		end
		for _, side in { "Right", "Left" } do
			local m = V3.new(side == "Right" and 1 or -1, 1, 1)
			handOff = math.max(handOff, (p[side .. "Hand"].Position - (st * CF.new(points.hand.Position * m)).Position).Magnitude)
			local foot = p[side .. "End"]
			footOff = math.max(footOff, ((foot * CF.new(0, -sizes[side .. "Foot"].Y / 2, 0)).Position - points.foot * m).Magnitude)
			local function bend(a, b) return math.deg(math.acos(math.clamp(a.UpVector:Dot(b.UpVector), -1, 1))), a:VectorToObjectSpace(-b.UpVector).Z end
			local kb, kz = bend(p[side .. "Upper"], p[side .. "Lower"])
			local eb, ez = bend(p[side .. "Arm"], p[side .. "Fore"])
			knee, elbow = math.min(knee, 180 - kb), math.min(elbow, 180 - eb)
			check(kz > -0.02, case .. "/" .. size[1] .. ": knee bends forward")
			check(ez < 0.05, case .. "/" .. size[1] .. ": elbow bends backward " .. string.format("%.2f", ez))
		end
		print(string.format("%-8s %-10s joints %.4f  hand off %.3f  foot off %.3f  smallest knee %3.0f  elbow %3.0f", size[1], case, worst, handOff, footOff, knee, elbow))
		check(worst < 0.02, case .. "/" .. size[1] .. ": a joint comes apart")
		check(handOff < 0.2, case .. "/" .. size[1] .. ": hand off the grip")
		check(footOff < (size[2] < 0.9 and 0.3 or 0.02), case .. "/" .. size[1] .. ": foot off the peg")
	end
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
