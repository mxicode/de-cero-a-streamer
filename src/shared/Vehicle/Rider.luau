--[[
  DE CERO A STREAMER - Rider: how somebody sits on the motorcycle or on the horse (client)

    local rider = Rider.new(model, rig)      nil for vehicles without rider points
    rider:pose(dt, how)                      every frame before physics, right after rig:pose
      how = { steer = radians to the right, gas = 0..1, brake = 0..1, speed = studs/s, air = true in a jump,
              lean = radians to the right (how much the motorcycle leans), up = 0..1 (standing on the pegs) }
              on the horse also (Horse:rider): base = where its back is (chassis space), hold = where the hands with the reins
              are, compared to the points below, lift = up and down in the saddle, fold = 0..1 (bent over its neck)
    rider:hide(on)                           not drawn on this device: the view over the handlebars (the body would fill it)
    rider:free()                             lets go of the avatar (its own animations take over again)

  Avatars come in every size, so nothing is recorded: the hips go where the seat is, and arms and legs are worked out
  from there so that the hands are on the grips and the feet on the pegs, also while it steers, jumps or stands up on
  the back wheel. Only how it looks: every player's device does it for the riders it can see.

  The motorcycle says where things are with attributes on its model, in chassis space (+X right, +Y up, -Z forward),
  for the right side (the left one is the mirror image):
    RiderHip   where the hips are when sitting       RiderHand  middle of the grip       RiderGrip  which way the grip points
    RiderFoot  middle of the sole on the peg
]]

local Rider = {}
Rider.__index = Rider

local V3 = Vector3.new
local JOINTS = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist", "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }

local function toward(a, b, k) return a + (b - a) * k end
local function frame(at, x, y)
	-- x is kept, y gets as close as it can
	x = x.Unit
	local z = x:Cross(y).Unit
	return CFrame.fromMatrix(at, x, z:Cross(x), z)
end

---------------------------------------------------------------------
-- Two bones that have to reach from `a` to `b`: where is the joint between them? `pole` = the side it bends to.
---------------------------------------------------------------------
local function middle(a, b, la, lb, pole)
	local d = b - a
	local len = d.Magnitude
	local dir = len > 1e-4 and d / len or -Vector3.yAxis
	local reach = math.clamp(len, math.abs(la - lb) + 0.02, (la + lb) * 0.999)
	local along = (la * la - lb * lb + reach * reach) / (2 * reach)
	local side = pole - dir * pole:Dot(dir)
	side = side.Magnitude > 1e-3 and side.Unit or dir:Cross(Vector3.xAxis).Unit
	return a + dir * along + side * math.sqrt(math.max(0, la * la - along * along)), a + dir * reach, side
end

-- a leg: hip -> knee -> ankle. The knee is a hinge, so both bones share its axis
local function leg(out, side, body, hip, sole, toes, pole)
	local h, k, f = body[side .. "Hip"], body[side .. "Knee"], body[side .. "Ankle"]
	local thigh, shin = k.c0.Position - h.c1.Position, f.c0.Position - k.c1.Position
	local foot = CFrame.new(sole) * toes * CFrame.new(0, body.sole[side], 0)
	local ankle = (foot * f.c1).Position
	local knee, reached = middle(hip, ankle, thigh.Magnitude, shin.Magnitude, pole)
	local axis = (ankle - hip):Cross(pole)
	axis = axis.Magnitude > 1e-3 and axis.Unit or Vector3.xAxis
	local upper = frame(Vector3.zero, axis, hip - knee)
	upper = upper + (hip - upper:VectorToWorldSpace(h.c1.Position))
	local lower = frame(Vector3.zero, axis, knee - reached)
	lower = lower + (knee - lower:VectorToWorldSpace(k.c1.Position))
	out[side .. "Upper"], out[side .. "Lower"] = upper, lower
	out[side .. "End"] = foot.Rotation + (reached - foot:VectorToWorldSpace(f.c1.Position))
end

-- an arm: its shoulder joint is on the inner side of the arm, not in the middle, so the upper arm can't simply point
-- at the elbow. Of all the ways it can hold the elbow there, take the one where the elbow bends like a hinge
local function arm(out, side, body, shoulder, grip, pole)
	local s, e, w = body[side .. "Shoulder"], body[side .. "Elbow"], body[side .. "Wrist"]
	local u, f = e.c0.Position - s.c1.Position, w.c0.Position - e.c1.Position
	local lu, lf = u.Magnitude, f.Magnitude
	local palm = w.c1.Position -- from the middle of the hand to the wrist
	local back = (shoulder - grip.Position).Unit
	local hand, elbow
	for _ = 1, 3 do
		hand = frame(grip.Position, grip.RightVector, back)
		local wrist = hand * palm
		elbow = middle(shoulder, wrist, lu, lf, pole)
		back = (elbow - wrist).Unit
	end
	local a, d = (elbow - shoulder).Unit, -back -- upper arm, forearm
	local c = u.X / lu
	local r = math.sqrt(1 - c * c)
	local flat = d - a * d:Dot(a)
	flat = flat.Magnitude > 1e-3 and flat.Unit or a:Cross(Vector3.zAxis).Unit
	local other = a:Cross(flat)
	local bend = d:Dot(flat)
	local turn = math.clamp(-(c / r) * a:Dot(d) / math.max(bend, 1e-3), -1, 1)
	local best
	for _, sign in ipairs({ 1, -1 }) do
		local x = a * c + (flat * turn + other * (sign * math.sqrt(1 - turn * turn))) * r
		local y = (a * lu - x * u.X) / u.Y
		local z = x:Cross(y)
		-- the forearm folds forward (towards -z), not backward
		if not best or d:Dot(z) < best[3] then best = { x, y, d:Dot(z) } end
	end
	local upper = frame(Vector3.zero, best[1], best[2])
	upper = upper + (shoulder - upper:VectorToWorldSpace(s.c1.Position))
	local lower = frame(Vector3.zero, best[1], back)
	lower = lower + ((upper * e.c0).Position - lower:VectorToWorldSpace(e.c1.Position))
	out[side .. "Arm"], out[side .. "Fore"] = upper, lower
	out[side .. "Hand"] = hand.Rotation + ((lower * w.c0).Position - hand:VectorToWorldSpace(palm))
end

Rider.frame, Rider.leg, Rider.arm = frame, leg, arm -- (Cabin sits people in cars with them)

---------------------------------------------------------------------
-- The whole pose. body = { [joint] = { c0, c1 }, sole = { Left =, Right = } }, root = where the avatar's root part is,
-- points = { hip, hand, grip, foot }, steered = moves a point of the fork the way the handlebar is turned.
-- Everything in chassis space. Returns where each part of the body goes.
---------------------------------------------------------------------
function Rider.solve(body, points, steered, s)
	local out = {}
	-- hips: on the seat, or up and a little forward when standing on the pegs; they slide back when the front comes up
	local legs = (body.RightKnee.c0.Position - body.RightHip.c1.Position).Magnitude + (body.RightAnkle.c0.Position - body.RightKnee.c1.Position).Magnitude
	local arms = (body.RightElbow.c0.Position - body.RightShoulder.c1.Position).Magnitude + (body.RightWrist.c0.Position - body.RightElbow.c1.Position).Magnitude + body.RightWrist.c1.Position.Magnitude
	-- nobody can stand higher than their legs are long
	local room = legs * 0.985 - (points.hip.Y - points.foot.Y - body.sole.Right - body.RightAnkle.c1.Y)
	local rise = math.min(s.up * 0.34 + math.max(0, s.lift or 0), math.max(0, room - 0.06))
	local hip = points.hip + V3(s.slide * 0.12, rise, s.back * 0.3 - s.up * 0.22)
	local pitch = -(math.rad(9) + s.tuck * 0.16 + s.up * 0.3 - s.back * 0.1 + (s.fold or 0) * 0.4)
	local lower, upper
	for _ = 1, 5 do
		lower = CFrame.new(hip) * CFrame.Angles(0, -s.look * 0.12, 0) * CFrame.Angles(pitch * 0.75, 0, -s.roll * 0.55) * body.Root.c1:Inverse()
		upper = lower * body.Waist.c0 * CFrame.Angles(pitch * 0.45, -s.look * 0.1, -s.roll * 0.45) * body.Waist.c1:Inverse()
		-- short arms: slide forward on the seat and lean over until both hands reach
		local over = 0
		for k = -1, 1, 2 do
			local shoulder = upper * body[k > 0 and "RightShoulder" or "LeftShoulder"].c0
			over = math.max(over, (shoulder.Position - steered * (points.hand.Position * V3(k, 1, 1))).Magnitude - arms * 0.97)
		end
		if over <= 0 then break end
		hip += V3(0, 0, -over * 0.45)
		pitch -= over * 0.5
	end
	out.Hips, out.Chest = lower, upper
	-- the head looks where the motorcycle is going and stays level
	local neck = (upper * body.Neck.c0).Position
	out.Head = CFrame.new(neck) * CFrame.Angles(0, -s.look * 0.75, 0) * CFrame.Angles(-0.06 - s.up * 0.05 + s.nod, 0, -s.roll * 0.25) * body.Neck.c1:Inverse()
	for _, side in ipairs({ "Right", "Left" }) do
		local k = side == "Right" and 1 or -1
		local m = V3(k, 1, 1)
		-- along the grip, always from left to right
		local along = V3(points.grip.X, points.grip.Y * k, points.grip.Z * k)
		local grip = steered * frame(points.hand.Position * m, along, Vector3.yAxis)
		arm(out, side, body, (upper * body[side .. "Shoulder"].c0).Position, grip, V3(0.9 * k, 0.12 + s.up * 0.35, 0.55))
		leg(out, side, body, (lower * body[side .. "Hip"].c0).Position, points.foot * m, CFrame.Angles(0, -0.12 * k, 0), V3(0.42 * k, 0.1, -1))
	end
	return out
end

local PARENT = { -- joint -> the two parts it joins
	Root = { "Root", "Hips" }, Waist = { "Hips", "Chest" }, Neck = { "Chest", "Head" },
	LeftShoulder = { "Chest", "LeftArm" }, LeftElbow = { "LeftArm", "LeftFore" }, LeftWrist = { "LeftFore", "LeftHand" },
	RightShoulder = { "Chest", "RightArm" }, RightElbow = { "RightArm", "RightFore" }, RightWrist = { "RightFore", "RightHand" },
	LeftHip = { "Hips", "LeftUpper" }, LeftKnee = { "LeftUpper", "LeftLower" }, LeftAnkle = { "LeftLower", "LeftEnd" },
	RightHip = { "Hips", "RightUpper" }, RightKnee = { "RightUpper", "RightLower" }, RightAnkle = { "RightLower", "RightEnd" },
}
-- what each joint has to be set to for that
function Rider.transforms(body, root, parts)
	parts.Root = root
	local t = {}
	for _, name in ipairs(JOINTS) do
		local pair, j = PARENT[name], body[name]
		t[name] = (parts[pair[1]] * j.c0):Inverse() * parts[pair[2]] * j.c1
	end
	return t
end

-- the moving parts of the pose, smoothed: a person takes a moment to react
function Rider.state()
	return { up = 0, tuck = 0, back = 0, look = 0, roll = 0, slide = 0, nod = 0 }
end
function Rider.follow(s, dt, how)
	local function go(name, to, rate) s[name] = toward(s[name], to, 1 - math.exp(-rate * dt)) end
	local speed = math.clamp((how.speed or 0) / 45, 0, 1)
	local up = math.max(how.air and 1 or 0, how.up or 0)
	go("up", up, up > s.up and 9 or 6)
	go("tuck", (how.gas or 0) * speed - (how.brake or 0) * 0.8, 5)
	go("back", how.back or 0, 7)
	go("look", math.clamp((how.steer or 0) * 1.4 + (how.lean or 0) * 0.5, -0.8, 0.8), 8)
	-- it leans with the motorcycle but keeps its head up: the body stays a little more upright than the machine
	go("roll", math.clamp(-(how.lean or 0) * 0.3, -0.3, 0.3), 8)
	go("slide", math.clamp((how.lean or 0) * 0.8, -1, 1), 6)
	go("nod", math.clamp(how.nod or 0, -0.5, 0.5), 8)
	s.lift, s.fold = how.lift, how.fold
	return s
end

---------------------------------------------------------------------
function Rider.new(model, rig)
	local hip, hand, foot = model:GetAttribute("RiderHip"), model:GetAttribute("RiderHand"), model:GetAttribute("RiderFoot")
	if not (hip and hand and foot) then return nil end
	return setmetatable({
		model = model, rig = rig, seat = nil,
		points = { hip = hip, hand = CFrame.new(hand), grip = model:GetAttribute("RiderGrip") or Vector3.xAxis, foot = foot },
	}, Rider)
end

-- finds the joints of whoever sits on it; false while there is nobody (or the avatar is not a modern one)
function Rider:bind()
	local seat = self.seat
	if not (seat and seat.Parent) then
		seat = self.model:FindFirstChild(self.name or "Seat")
		self.seat = seat
	end
	local humanoid = seat and seat.Occupant
	if humanoid ~= self.humanoid then
		self.humanoid, self.body, self.tries = humanoid, nil, 0
		self.how, self.weight = Rider.state(), 0
	end
	if not humanoid then return false end
	if self.body then
		if self.root.Parent and self.joints.LeftKnee.Parent then return true end
		self.body, self.tries = nil, 0
	end
	-- not all of the avatar may have arrived: look again a few times
	self.tries += 1
	if self.tries > 600 or self.tries % 10 ~= 1 then return false end
	local character = humanoid.Parent
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or humanoid.RigType ~= Enum.HumanoidRigType.R15 then return false end
	local body, joints, wanted = { sole = {} }, {}, {}
	for _, n in ipairs(JOINTS) do wanted[n] = true end
	for _, d in ipairs(character:GetDescendants()) do
		if wanted[d.Name] and not joints[d.Name] and (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) then
			joints[d.Name] = d
			body[d.Name] = { c0 = d.C0, c1 = d.C1 }
		end
	end
	for _, n in ipairs(JOINTS) do if not joints[n] then return false end end
	for _, side in ipairs({ "Left", "Right" }) do
		local foot = character:FindFirstChild(side .. "Foot")
		if not foot then return false end
		body.sole[side] = foot.Size.Y / 2
	end
	self.root, self.joints, self.body = root, joints, body
	return true
end

function Rider:pose(dt, how)
	if not self:bind() then return false end
	self.weight = math.min(1, self.weight + dt * 4)
	local s = Rider.follow(self.how, dt, how)
	local at = self.rig.chassis.CFrame
	if how.base then at *= how.base end -- (a horse's back moves by itself: everything below is seen from there)
	local root = at:ToObjectSpace(self.root.CFrame)
	-- somewhere else than on the seat (just getting on or off): leave it alone
	if (root.Position - self.points.hip).Magnitude > 4 then return false end
	local parts = Rider.solve(self.body, self.points, how.hold or self.rig:steered(how.steer or 0), s)
	local t = Rider.transforms(self.body, root, parts)
	local w = self.weight * self.weight * (3 - 2 * self.weight)
	for name, j in pairs(self.joints) do
		j.Transform = w >= 1 and t[name] or j.Transform:Lerp(t[name], w)
	end
	return true
end

function Rider:hide(on)
	if on then
		local character = self.humanoid and self.humanoid.Parent
		if not character or (self.unseen and os.clock() < self.again) then return end
		-- again now and then: clothes can still arrive, and Roblox's own camera sets the same value
		self.unseen, self.again = {}, os.clock() + 0.5
		for _, d in ipairs(character:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = 1
				table.insert(self.unseen, d)
			end
		end
	elseif self.unseen then
		for _, d in ipairs(self.unseen) do d.LocalTransparencyModifier = 0 end
		self.unseen = nil
	end
end

function Rider:free()
	self:hide(false)
	self.humanoid, self.body, self.joints, self.root = nil, nil, nil, nil
end

return Rider
