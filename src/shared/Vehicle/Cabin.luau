--[[
  DE CERO A STREAMER - Cabin: how somebody sits in a car (client)

    local crew = Cabin.new(model, rig)       nil for what one sits on and not in (motorcycle, horse, ATV: see Rider)
    crew:pose(dt, how)                       every frame before physics, right after rig:pose: the driver and every passenger
      how = { steer = radians to the right, side = studs/s² to the right (in a turn to the right), push = studs/s² forward }
    crew:free()                              lets go of the avatars (their own animations take over again, hats come back)

  Roblox sits everybody bolt upright, 3.75 studs over the seat. Every roof of the game is lower than that, so heads came out of it.
  Here they sit like in the real car: low in the seat, leaned back, arms on the steering wheel, feet at the pedals. Nothing is
  recorded: each avatar is measured when it gets in, and it leans back (and sinks into the seat, if it is very tall) just as far as it
  takes to have the top of its head, hair included, under the roof. Broad shoulders are pulled in until they fit between the doors.
  Hair and hats always stay on: one sits deeper to make room for them, and what is taller still shows through the roof.
  Wings or a backpack that do not fit come off until it gets out.
  Only how it looks: every player's device does it for the people it can see.

  ROOMS says how each car is inside, in chassis space (+X right, +Y up, -Z forward). Measured from the real shapes of the cars
  ("Who sits in the cars" in map-edits/driving-tests/README.md); map-edits/driving-tests/cabin.luau checks that every avatar fits.
]]

local Rider = require(script.Parent.Rider)

local Cabin = {}
Cabin.__index = Cabin

local V3, CF = Vector3.new, CFrame.new
local clamp, max, min, sin, cos, sqrt, rad = math.clamp, math.max, math.min, math.sin, math.cos, math.sqrt, math.rad

-- roof    = its lowest place over the heads            floor  = where the feet are            wheel = middle, radius, how far it leans (radians)
-- seats   = by the name of the seat: hip = the joint of the hips of somebody who sits well: in the middle of the seat, a little into
--           the cushion, as far back as it goes         lean = how far back they lean if there is room (degrees)
--           sink = how much deeper into the cushion they can sit before it shows        feet = how far forward the feet can go (z)
--           door = how far it is from the middle of the car to the inside of the door (nothing: no door, arms can stick out)
local PICKUP = {
	roof = 4.33, floor = 0.25, door = 2.96, wheel = { V3(-1.68, 2.59, -2.55), 0.58, 0.31 },
	seats = {
		Seat = { hip = V3(-1.66, 1.42, -1.20), lean = 16, sink = 0.6, feet = -4.3 }, Pasajero = { hip = V3(1.60, 1.42, -1.25), lean = 18, sink = 0.6, feet = -4.3 },
		Pasajero2 = { hip = V3(-1.50, 1.55, 2.30), lean = 14, sink = 0.75, feet = 0.5, roof = 4.28, door = 2.86 }, Pasajero3 = { hip = V3(1.46, 1.55, 2.30), lean = 14, sink = 0.75, feet = 0.5, roof = 4.28, door = 2.86 },
	},
}
local function rental(x, roof)
	return {
		roof = roof, floor = 0.35, wheel = { V3(-x, 2.6, -1.04), 0.55, 0.52 },
		seats = { Seat = { hip = V3(-x, 1.92, 0.25), lean = 8, sink = 0.25, feet = -1.9 }, Pasajero = { hip = V3(x, 1.92, 0.25), lean = 8, sink = 0.25, feet = -1.9 } },
	}
end
local ROOMS = {
	Toro = {
		roof = 2.33, floor = -1.22, door = 2.66, wheel = { V3(-1.37, 0.96, -1.84), 0.60, 0.23 },
		seats = { Seat = { hip = V3(-1.36, -0.60, -0.50), lean = 24, sink = 0.35, feet = -3.9 }, Pasajero = { hip = V3(1.36, -0.60, -0.72), lean = 26, sink = 0.35, feet = -3.9 } },
	},
	Pony = {
		roof = 2.52, floor = -1.15, door = 2.74, wheel = { V3(-1.14, 1.09, -0.16), 0.53, 0.18 },
		seats = { Seat = { hip = V3(-1.14, -0.42, 1.10), lean = 18, sink = 0.45, feet = -2.6 } },
	},
	Resortera = {
		roof = 2.92, floor = -1.05, wheel = { V3(-1.40, 1.15, -0.51), 0.60, 0.32 },
		seats = { Seat = { hip = V3(-1.40, -0.08, 0.95), lean = 18, sink = 0.35, feet = -2.6 }, Pasajero = { hip = V3(1.40, -0.08, 0.70), lean = 20, sink = 0.35, feet = -2.6 } },
	},
	RazerXP = {
		roof = 4.72, floor = 0.0, wheel = { V3(-1.18, 2.63, -1.22), 0.62, 0.52 },
		seats = { Seat = { hip = V3(-1.15, 1.36, 0.25), lean = 10, sink = 0.3, feet = -2.1 }, Pasajero = { hip = V3(1.15, 1.36, 0.25), lean = 12, sink = 0.3, feet = -2.1 } },
	},
	Raptor = PICKUP, MamalonaUsada = PICKUP,
	Razer = rental(0.8, 5.73), Canam = rental(1.0, 5.32), Arenero = rental(1.1, 5.72),
}
Cabin.Rooms = ROOMS

local MOST = rad(36)                     -- nobody leans back further than this
local AIR = 0.11                         -- between the hair and the roof
local HAIR = 0.34                        -- worn on the body (wings, a backpack): what sticks up more than this over the head comes off
local TALL = 0.55                        -- worn on the head (hair, a hat) it never comes off: up to this much over the head gets its room
local TURN = 0.55                        -- how far the hands go round with the steering wheel (radians)

local function trunk(body, hip, lean, roll, push)
	roll, push = roll or 0, push or 0
	local lower = CF(hip) * CFrame.Angles(0, 0, -roll * 0.3) * CFrame.Angles(lean + 0.05, 0, 0) * body.Root.c1:Inverse()
	local upper = lower * body.Waist.c0 * CFrame.Angles(-0.08 + push, 0, -roll * 0.7) * body.Waist.c1:Inverse()
	return lower, upper
end
-- a hand on each side of the steering wheel, a little over its middle; they go round with it. k = 1 the right one, -1 the left one
local function onWheel(wheel, k, turn)
	local a = k * 1.32 + turn
	local out = V3(sin(a), cos(a) * cos(wheel[3]), -cos(a) * sin(wheel[3]))
	return wheel[1] + out * wheel[2], out * k
end

---------------------------------------------------------------------
-- Everything about one avatar in one seat that stays the same: where its hips go and how far it leans back.
-- body = as in Rider, top = from the joint of its neck to the top of its hair
---------------------------------------------------------------------
function Cabin.fit(body, room, seat, top, driver)
	local wheel = driver and room.wheel
	local arms = (body.RightElbow.c0.Position - body.RightShoulder.c1.Position).Magnitude + (body.RightWrist.c0.Position - body.RightElbow.c1.Position).Magnitude + body.RightWrist.c1.Position.Magnitude
	local roof, door = (seat.roof or room.roof) - AIR, seat.door or room.door
	local natural, hip, lean = rad(seat.lean), nil, nil
	-- how far the shoulders have to come in, and the whole person toward the middle of the car
	local joint, arm = body.RightShoulder, body.arm or 0.5
	local pull, middle = 0, 0
	if door then
		local wide = max(0, math.abs(seat.hip.X) + joint.c0.X - joint.c1.X + arm - door)
		middle = min(0.15, wide * 0.25)
		pull = min(wide - middle, arm * 1.3)
		middle = min(0.45, wide - pull) * (seat.hip.X > 0 and -1 or 1)
	end
	-- t = 0: as one sits with room to spare; 1: as low and as far back as it goes; deeper = further down still
	local function try(t, deeper)
		lean = natural + (MOST - natural) * t
		hip = seat.hip + V3(middle, -seat.sink * t - (deeper or 0), 0)
		local _, upper = trunk(body, hip, lean)
		if wheel then
			-- forward until both arms reach, also with the steering wheel turned
			local near = 0
			for k = -1, 1, 2 do
				local from = (upper * CF(-pull * k, 0, 0) * body[k > 0 and "RightShoulder" or "LeftShoulder"].c0).Position
				for turn = -TURN, TURN, TURN do
					local d = from - onWheel(wheel, k, turn)
					near = max(near, d.Z - sqrt(max(0.04, (arms * 0.985) ^ 2 - d.X * d.X - d.Y * d.Y)))
				end
			end
			near = min(near, hip.Z - wheel[1].Z - 0.35)
			hip -= V3(0, 0, near)
			upper -= V3(0, 0, near)
		end
		return (upper * body.Neck.c0).Position.Y + top - roof
	end
	if try(0) > 0 then
		local a, b = 0, 1
		for _ = 1, 12 do
			local m = (a + b) / 2
			if try(m) > 0 then a = m else b = m end
		end
		local over = try(b)
		if over > 0 then try(b, over) end
	end
	return { hip = hip, lean = lean, pull = pull, sway = door and 0.3 or 1, sunk = hip.Y < room.floor + 0.3 }
end

---------------------------------------------------------------------
-- The whole pose, in chassis space (as Rider.solve). s = Cabin.state()
---------------------------------------------------------------------
function Cabin.solve(body, room, seat, fit, driver, s)
	local out = {}
	local roll = s.roll * fit.sway -- (next to a door there is no room to lean far)
	local lower, upper = trunk(body, fit.hip, fit.lean, roll, s.push)
	out.Hips, out.Chest = lower, upper
	local neck = (upper * body.Neck.c0).Position
	out.Head = CF(neck) * CFrame.Angles(0, -s.look, 0) * CFrame.Angles(-0.04 + s.push, 0, -s.roll * 0.3) * body.Neck.c1:Inverse()
	local legs = (body.RightKnee.c0.Position - body.RightHip.c1.Position).Magnitude + (body.RightAnkle.c0.Position - body.RightKnee.c1.Position).Magnitude
	local wheel = driver and room.wheel
	for _, side in ipairs({ "Right", "Left" }) do
		local k = side == "Right" and 1 or -1
		local shoulder = (upper * CF(-fit.pull * k, 0, 0) * body[side .. "Shoulder"].c0).Position
		if wheel then
			local at, along = onWheel(wheel, k, s.turn)
			Rider.arm(out, side, body, shoulder, Rider.frame(at, along, Vector3.zAxis), V3(0.15 * k, -1, 0.25))
		else
			-- hands on the thighs
			local at = (lower * body[side .. "Hip"].c0).Position + V3(-0.04 * k, 0.60, -0.86)
			Rider.arm(out, side, body, shoulder, Rider.frame(at, Vector3.xAxis, V3(0, 0.35, 1)), V3((fit.pull > 0 and 0.1 or 0.9) * k, -0.4, 0.5))
		end
		local hip = (lower * body[side .. "Hip"].c0).Position
		local far = max(seat.feet, hip.Z - legs * 0.9)
		Rider.leg(out, side, body, hip, V3(hip.X - 0.10 * k, room.floor + 0.30, far), CFrame.Angles(0.62, -0.06 * k, 0), V3(0.16 * k, 1, -0.25))
	end
	return out
end

function Cabin.state() return { turn = 0, look = 0, roll = 0, push = 0 } end
function Cabin.follow(s, dt, how)
	local function go(name, to, rate) s[name] += (to - s[name]) * (1 - math.exp(-rate * dt)) end
	go("turn", clamp((how.steer or 0) * 2.4, -TURN, TURN), 12)
	go("look", clamp((how.steer or 0) * 1.1, -0.6, 0.6), 7)
	go("roll", clamp(-(how.side or 0) * 0.0034, -0.14, 0.14), 6)
	go("push", clamp((how.push or 0) * 0.0016, -0.05, 0.04), 6)
	return s
end

---------------------------------------------------------------------
function Cabin.new(model, rig)
	local key = model:GetAttribute("VehicleKey") or model:GetAttribute("RentalKind")
	local room = ROOMS[key]
	if not room then return nil end
	return setmetatable({ model = model, rig = rig, room = room, seats = {}, look = 0 }, Cabin)
end

-- hair, hats and what goes on the face: nobody gets in a car and turns bald
local function onHead(accessory, handle, head)
	local weld = handle:FindFirstChild("AccessoryWeld")
	if weld and (weld.Part0 == head or weld.Part1 == head) then return true end
	local kind = accessory.AccessoryType
	return kind == Enum.AccessoryType.Hair or kind == Enum.AccessoryType.Hat or kind == Enum.AccessoryType.Face
end

-- top = from the joint of the neck to the top of the hair or hat; off = what has to come off because it does not fit in a car
local function measure(character, body)
	local head = character:FindFirstChild("Head")
	if not head then return nil end
	local arm = character:FindFirstChild("RightUpperArm")
	body.arm = arm and arm.Size.X / 2
	local neck, mesh = body.Neck.c1.Position.Y, head:FindFirstChildOfClass("SpecialMesh")
	local bare = head.Size.Y / 2 * (mesh and max(1, mesh.Scale.Y) or 1) - neck
	local top, off = bare, {}
	for _, a in ipairs(character:GetChildren()) do
		local handle = a:IsA("Accessory") and a:FindFirstChild("Handle")
		-- (clothes that lie on the body are no problem)
		if handle and handle:IsA("BasePart") and not handle:FindFirstChildWhichIsA("WrapLayer") then
			local at, h = head.CFrame:ToObjectSpace(handle.CFrame), handle.Size / 2
			local r, u, l = at.RightVector, at.UpVector, at.LookVector
			local ex = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
			local ey = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z
			local ez = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
			local high = at.Y + ey - neck
			if onHead(a, handle, head) then top = max(top, math.min(high, bare + TALL))
			elseif high > bare + HAIR or math.abs(at.X) + ex > 1.15 or at.Z + ez > 1.5 or at.Z - ez < -1.5 then table.insert(off, handle)
			elseif at.Y > -0.6 then top = max(top, high) end
		end
	end
	return top, off
end

local LEGS = { "LowerTorso", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local function dress(r, on) -- what does not fit is not drawn while it sits in there
	if on then
		if r.bareAt and os.clock() < r.bareAt then return end
		r.bareAt = os.clock() + 0.5 -- (again now and then: clothes can still arrive, and Roblox's own camera sets the same value)
		for _, p in ipairs(r.off) do
			p.LocalTransparencyModifier = 1
			for _, d in ipairs(p:GetDescendants()) do if d:IsA("Decal") or d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end end
		end
	elseif r.off then
		for _, p in ipairs(r.off) do
			p.LocalTransparencyModifier = 0
			for _, d in ipairs(p:GetDescendants()) do if d:IsA("Decal") or d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
		end
		r.off, r.fit = nil, nil
	end
end

-- an old kind of avatar (R6) has no waist and no elbows: it only sits lower
local function simple(r, room, seat, at, weight)
	local character = r.humanoid.Parent
	local root, head = character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChild("Head")
	local joint = root and root:FindFirstChild("RootJoint")
	if not (joint and head) then return end
	local top = at:PointToObjectSpace(root.Position).Y + 2.1 + 0.25
	local down = max(0, top - ((seat.roof or room.roof) - AIR))
	local move = CF(0, -down * weight, 0)
	joint.Transform = joint.C0:Inverse() * move * joint.C0
end

-- which seats there are (passengers' seats can arrive later)
function Cabin:list()
	for name, seat in pairs(self.room.seats) do
		local part = self.model:FindFirstChild(name)
		if part and part:IsA("BasePart") and not self.seats[name] then
			self.seats[name] = setmetatable({ model = self.model, rig = self.rig, name = name, at = seat, driver = name == "Seat" }, Rider)
		end
	end
end

function Cabin:pose(dt, how)
	self.look -= dt
	if self.look <= 0 then
		self.look = 1
		self:list()
	end
	local chassis = self.rig.chassis.CFrame
	for name, r in pairs(self.seats) do
		local part = r.seat and r.seat.Parent and r.seat or self.model:FindFirstChild(name)
		local humanoid = part and part.Occupant
		if r.humanoid and r.humanoid ~= humanoid then dress(r, false) end
		local ready = r:bind()
		if not humanoid then continue end
		r.weight = min(1, r.weight + dt * 4)
		local w = r.weight * r.weight * (3 - 2 * r.weight)
		if not ready then
			if humanoid.RigType == Enum.HumanoidRigType.R6 then simple(r, self.room, r.at, chassis, w) end
			continue
		end
		if r.fitted ~= r.body then
			local top, off = measure(humanoid.Parent, r.body)
			if not top then continue end
			dress(r, false)
			r.fitted, r.off = r.body, off
			r.fit = Cabin.fit(r.body, self.room, r.at, top, r.driver)
			r.state = Cabin.state()
			-- somebody so tall that its legs would come out under the car: nobody sees them in there anyway
			if r.fit.sunk then for _, n in ipairs(LEGS) do table.insert(off, humanoid.Parent:FindFirstChild(n)) end end
			r.again = os.clock() + 3
		elseif r.again and os.clock() > r.again then
			-- hair and hats can arrive a little after the avatar
			r.again, r.fitted = nil, nil
			continue
		end
		local root = chassis:ToObjectSpace(r.root.CFrame)
		if (root.Position - r.at.hip).Magnitude > 4.5 then continue end -- (just getting in or out)
		dress(r, true)
		local s = Cabin.follow(r.state, dt, how)
		local parts = Cabin.solve(r.body, self.room, r.at, r.fit, r.driver, s)
		for n, t in pairs(Rider.transforms(r.body, root, parts)) do
			local j = r.joints[n]
			j.Transform = w >= 1 and t or j.Transform:Lerp(t, w)
		end
	end
end

function Cabin:free()
	for _, r in pairs(self.seats) do
		dress(r, false)
		r.humanoid, r.body, r.joints, r.root = nil, nil, nil, nil
	end
	self.seats = {}
end

return Cabin
