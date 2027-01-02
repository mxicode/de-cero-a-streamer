-- Whoever sits in a car (src/shared/Vehicle/Cabin.luau), checked with Roblox's default avatar and with short, tall, thin and
-- big-haired ones in every car and every seat: is the top of the head under the roof, do the hands hold the steering wheel (also
-- while it turns), do elbows and knees bend the right way, does no joint come apart? And with a stand-in for the avatar: does it
-- work from getting in to getting out, does a big hat come off and go back on?
--   lune run cabin.luau                                          -> a table and "RESULT: OK"
--   lune run cabin.luau draw <car> <seat> <avatar> [case]        -> the parts of the avatar as JSON (to draw them in the car)
local process, serde, fs, luau = require("@lune/process"), require("@lune/serde"), require("@lune/fs"), require("@lune/luau")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local Avatar = require("./avatar")

local root = fs.isFile("src/shared/Vehicle/Rider.luau") and "" or "../../"
local function load(name, environment) return luau.load(fs.readFile(root .. "src/shared/Vehicle/" .. name .. ".luau"), { debugName = name, environment = environment })() end
local Rider = load("Rider", { Vector3 = V3, CFrame = CF, Enum = roblox.Enum })
local clock = 0
local Cabin = load("Cabin", { Vector3 = V3, CFrame = CF, Enum = roblox.Enum, os = { clock = function() return clock end }, script = { Parent = { Rider = "Rider" } }, require = function() return Rider end })

-- name = { tall, wide, head, hair (studs over the head) }
local AVATARS = { normal = { 1, 1, 1, 0 }, melena = { 1, 1, 1, 0.33 }, bajito = { 0.8, 0.9, 0.95, 0.1 }, alto = { 1.05, 1, 1, 0.33 }, delgado = { 1.05, 0.7, 1, 0.2 }, modelo = { 1.28, 0.9, 0.86, 0.2 }, gigante = { 1.5, 1.1, 1, 0.33 }, sombrero = { 1, 1, 1, 0.55 } }
local CASES = {
	parado = {}, izquierda = { steer = -0.3, side = -25 }, derecha = { steer = 0.3, side = 25 }, tope = { steer = 0.62 }, arranca = { push = 40 }, frena = { push = -45 },
}
local NAMES = { Hips = "LowerTorso", Chest = "UpperTorso", Head = "Head", LeftArm = "LeftUpperArm", LeftFore = "LeftLowerArm", LeftHand = "LeftHand", RightArm = "RightUpperArm", RightFore = "RightLowerArm", RightHand = "RightHand",
	LeftUpper = "LeftUpperLeg", LeftLower = "LeftLowerLeg", LeftEnd = "LeftFoot", RightUpper = "RightUpperLeg", RightLower = "RightLowerLeg", RightEnd = "RightFoot" }

local function avatar(a)
	local tall, wide, head = a[1], a[2], a[3]
	local s, h = V3.new(wide, tall, wide), V3.new(head, head, head)
	local body, sizes = { sole = {} }, {}
	for n, p in Avatar.parts do sizes[n] = V3.new(p[1], p[2], p[3]) * (n == "Head" and h or s) end
	for n, j in Avatar.joints do body[n] = { c0 = CF.new(V3.new(j[3][1], j[3][2], j[3][3]) * s), c1 = CF.new(V3.new(j[4][1], j[4][2], j[4][3]) * (n == "Neck" and h or s)) } end
	for _, side in { "Left", "Right" } do body.sole[side] = sizes[side .. "Foot"].Y / 2 end
	body.arm = sizes.RightUpperArm.X / 2
	return body, sizes, sizes.Head.Y / 2 - body.Neck.c1.Position.Y + a[4]
end
local function run(car, name, who, case)
	local room = Cabin.Rooms[car]
	local seat = room.seats[name]
	local body, sizes, top = avatar(AVATARS[who])
	local fit = Cabin.fit(body, room, seat, top, name == "Seat")
	local s = Cabin.state()
	for _ = 1, 240 do Cabin.follow(s, 1 / 60, CASES[case]) end
	local parts = Cabin.solve(body, room, seat, fit, name == "Seat", s)
	return { room = room, seat = seat, body = body, sizes = sizes, top = top, fit = fit, s = s, parts = parts, hair = AVATARS[who][4] }
end

if process.args[1] == "draw" then
	local r = run(process.args[2], process.args[3], process.args[4], process.args[5] or "parado")
	local out = {}
	for key, name in NAMES do table.insert(out, { name = name, size = { r.sizes[name].X, r.sizes[name].Y, r.sizes[name].Z }, cf = { r.parts[key]:GetComponents() } }) end
	print(serde.encode("json", { parts = out, hair = r.hair, turn = r.s.turn, lean = math.deg(r.fit.lean), hip = { r.fit.hip.X, r.fit.hip.Y, r.fit.hip.Z }, roof = r.seat.roof or r.room.roof, wheel = r.room.wheel and { at = { r.room.wheel[1].X, r.room.wheel[1].Y, r.room.wheel[1].Z }, r = r.room.wheel[2], tilt = r.room.wheel[3] } or nil }))
	return
end

local bad = 0
local function check(ok, what) if not ok then bad += 1 if bad <= 40 then print("   PROBLEM: " .. what) end end end
local cars = {}
for car in Cabin.Rooms do table.insert(cars, car) end
table.sort(cars)
for _, car in cars do
	local seats = {}
	for name in Cabin.Rooms[car].seats do table.insert(seats, name) end
	table.sort(seats, function(a, b) return (a == "Seat" and "" or a) < (b == "Seat" and "" or b) end)
	for _, seat in seats do
		for _, who in { "normal", "melena", "bajito", "alto", "delgado", "modelo", "gigante", "sombrero" } do
			local room, first = nil, nil
			local worst, over, out, off, still, elbow, knee, sole = 0, -99, -99, 0, 0, 999, 999, 99
			for case in CASES do
				local r = run(car, seat, who, case)
				local label = car .. "/" .. seat .. "/" .. who .. "/" .. case
				local p, body = r.parts, r.body
				if case == "parado" then first = r end
				room = (r.seat.roof or r.room.roof)
				for name, cf in Rider.transforms(body, CF.new(r.seat.hip + V3.new(0, 1.5, 0)), table.clone(p)) do
					-- (shoulders that were pulled in are meant to)
					if string.find(name, "Shoulder") then cf = cf - V3.new(name == "LeftShoulder" and r.fit.pull or -r.fit.pull, 0, 0) end
					if name ~= "Root" then worst = math.max(worst, cf.Position.Magnitude) end
					for _, v in { cf:GetComponents() } do if v ~= v then worst = 99 end end
				end
				-- the top of the head with its hair: the corners of a box
				local h = r.sizes.Head
				for _, x in { -0.3, 0.3 } do for _, z in { -0.3, 0.3 } do over = math.max(over, (p.Head * V3.new(h.X * x, h.Y / 2 + r.hair, h.Z * z)).Y - room) end end
				-- the arm next to the door stays inside
				local door, near = r.seat.door or r.room.door, r.seat.hip.X > 0 and "Right" or "Left"
				if door then
					for part, name in { Arm = "UpperArm", Fore = "LowerArm", Hand = "Hand" } do
						local z = r.sizes[near .. name]
						for _, x in { -0.5, 0.5 } do for _, y in { -0.5, 0.5 } do for _, k in { -0.5, 0.5 } do out = math.max(out, math.abs((p[near .. part] * (z * V3.new(x, y, k))).X) - door) end end end
					end
				end
				for _, side in { "Right", "Left" } do
					local function bend(a, b) return math.deg(math.acos(math.clamp(a.UpVector:Dot(b.UpVector), -1, 1))) end
					elbow, knee = math.min(elbow, 180 - bend(p[side .. "Arm"], p[side .. "Fore"])), math.min(knee, 180 - bend(p[side .. "Upper"], p[side .. "Lower"]))
					if seat == "Seat" then
						local w = r.room.wheel
						local n = V3.new(0, math.sin(w[3]), math.cos(w[3]))
						local d = p[side .. "Hand"].Position - w[1]
						local flat = d - n * d:Dot(n)
						local away = math.sqrt((flat.Magnitude - w[2]) ^ 2 + d:Dot(n) ^ 2)
						off = math.max(off, away)
						if case == "parado" then still = math.max(still, away) end
					end
					local foot = p[side .. "End"]
					sole = math.min(sole, (foot * V3.new(0, -r.sizes.LeftFoot.Y / 2, 0)).Y - r.room.floor)
				end
				check(worst < 0.03, label .. ": a joint comes apart " .. string.format("%.3f", worst))
			end
			local f = first.fit
			print(string.format("%-14s %-10s %-8s lean %2.0f  hip %5.2f %5.2f (%+.2f)%s  shoulders in %.2f  over the roof %+.2f  out of the door %+.2f  hand off %.2f, turning %.2f  elbow %3.0f  knee %3.0f  sole %+.2f  joints %.3f", car, seat, who, math.deg(f.lean), f.hip.Y, f.hip.Z, f.hip.Y - first.seat.hip.Y, f.sunk and " hidden legs" or "", f.pull, over, out, still, off, elbow, knee, sole, worst))
			check(out < 0.2, car .. "/" .. seat .. "/" .. who .. string.format(": an arm %.2f through the door", out))
			check(over < 0.005, car .. "/" .. seat .. "/" .. who .. string.format(": the head is %.2f over the roof", over))
			-- (the hand of a blocky avatar is one stud wide: a third of a stud further it still covers the rim)
			check(still < 0.16 and off < 0.4, car .. "/" .. seat .. "/" .. who .. string.format(": a hand %.2f / %.2f off the steering wheel", still, off))
		end
	end
end

-- getting in and out, with stand-ins for the instances
local function thing(class, name, t)
	t = t or {}
	t.ClassName, t.Name, t.kids, t.attributes = class, name, t.kids or {}, t.attributes or {}
	function t.GetAttribute(_, n) return t.attributes[n] end
	function t.IsA(_, c) return c == class or (c == "BasePart" and (class == "MeshPart" or class == "Part" or class == "Seat" or class == "VehicleSeat")) end
	function t.GetChildren() return t.kids end
	function t.GetDescendants()
		local all = {}
		local function walk(x) for _, k in x.kids do table.insert(all, k) walk(k) end end
		walk(t)
		return all
	end
	function t.FindFirstChild(_, n) for _, k in t.kids do if k.Name == n then return k end end return nil end
	function t.FindFirstChildOfClass(_, c) for _, k in t.kids do if k.ClassName == c then return k end end return nil end
	t.FindFirstChildWhichIsA = t.FindFirstChildOfClass
	for _, k in t.kids do k.Parent = t end
	return t
end
local function person(a, hats)
	local body, sizes = avatar(a)
	local parts, all = {}, {}
	for n, size in sizes do parts[n] = thing("MeshPart", n, { Size = size, CFrame = CF.new(0, 50, 0), LocalTransparencyModifier = 0 }) table.insert(all, parts[n]) end
	for n, j in Avatar.joints do
		local joint = thing("Motor6D", n, { C0 = body[n].c0, C1 = body[n].c1, Transform = CF.identity })
		table.insert(parts[j[2]].kids, joint)
		joint.Parent = parts[j[2]]
	end
	for n, hat in hats do
		local handle = thing("Part", "Handle", { Size = hat[1], CFrame = CF.new(0, 50, 0) * hat[2], LocalTransparencyModifier = 0 })
		table.insert(all, thing("Accessory", n, { kids = { handle }, AccessoryType = (n == "Pelo" and roblox.Enum.AccessoryType.Hair) or (n == "Sombrero" and roblox.Enum.AccessoryType.Hat) or nil }))
	end
	local humanoid = thing("Humanoid", "Humanoid", { RigType = roblox.Enum.HumanoidRigType.R15 })
	table.insert(all, humanoid)
	thing("Model", "Eze", { kids = all })
	return humanoid, parts
end
do
	local seat = thing("VehicleSeat", "Seat")
	local side = thing("Seat", "Pasajero")
	local model = thing("Model", "Toro", { attributes = { VehicleKey = "Toro" }, kids = { seat, side } })
	local chassis = { CFrame = CF.new(10, 3, -20) * CF.Angles(0.1, 2, 0.05) }
	local crew = Cabin.new(model, { chassis = chassis })
	check(Cabin.new(thing("Model", "Moto"), {}) == nil, "a motorcycle has no cabin")
	local hats = { Alas = { V3.new(3.4, 2.4, 0.5), CF.new(0, -0.3, 0.9) }, Pelo = { V3.new(1.3, 0.8, 1.4), CF.new(0, 0.5, 0) }, Sombrero = { V3.new(3.4, 1.2, 3.4), CF.new(0, 0.9, 0) }, Collar = { V3.new(1, 0.4, 0.5), CF.new(0, -0.9, -0.5) } }
	local humanoid, parts = person(AVATARS.normal, hats)
	local character = humanoid.Parent
	local root = chassis.CFrame * CF.new(-1.3, 1.1, 0.31)
	parts.HumanoidRootPart.CFrame = root
	local function frames(n) for _ = 1, n do clock += 1 / 60 crew:pose(1 / 60, { steer = 0.1, side = 10, push = 5 }) end end
	frames(30)
	check(parts.Head.kids[1].Transform == CF.identity, "nobody in it: nobody is moved")
	seat.Occupant = humanoid
	frames(90)
	-- where the head is now: down the chain of joints
	local function at(name)
		local function joint(n) for _, p in parts do for _, k in p.kids do if k.Name == n then return k end end end return nil end
		local cf = root
		for _, n in name do local j = joint(n) cf = cf * j.C0 * j.Transform * j.C1:Inverse() end
		return chassis.CFrame:ToObjectSpace(cf)
	end
	local head = at({ "Root", "Waist", "Neck" })
	local top = (head * V3.new(0, 0.591 + 0.31, 0)).Y
	check(top < Cabin.Rooms.Toro.roof, string.format("in the Toro the hair ends at %.2f, the roof is at %.2f", top, Cabin.Rooms.Toro.roof))
	local function seen(name) return character:FindFirstChild(name).kids[1].LocalTransparencyModifier end
	check(seen("Sombrero") == 0, "a big sombrero stays on")
	check(seen("Alas") == 1, "big wings come off")
	check(seen("Pelo") == 0 and seen("Collar") == 0, "hair and a necklace stay on")
	seat.Occupant = nil
	frames(5)
	check(seen("Alas") == 0, "the wings are back on after getting out")
	side.Occupant = humanoid
	frames(90)
	head = at({ "Root", "Waist", "Neck" })
	check(head.X > 0.9 and (head * V3.new(0, 0.9, 0)).Y < Cabin.Rooms.Toro.roof, "the passenger sits on the other side, under the roof too")
	crew:free()
	check(seen("Alas") == 0, "the wings are back on when the car is gone")
end
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
