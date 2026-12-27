--[[
  DE CERO A STREAMER - Vehicle rig

  The car models came with every wheel, hub, suspension arm and shock as its own part, but all of them were welded
  solid to the chassis. This joins them with Motor6Ds instead: wheels roll, steer and move up and down, and the arms
  and shocks follow them.

    Rig.build(model)                 server, once, while the vehicle is still anchored
    Rig.stand(model)                 server: only stands the wheels up (vehicles on display)
    local rig = Rig.open(model)      client: reads the joints (nil until all of them have arrived)
    rig:pose(i, rise, steer, spin)   client, before each physics step: wheel i sits `rise` studs above where it was
                                     modelled, turned `steer` radians to the right and rolled `spin` radians

  It works on every vehicle: dealer cars (Wheel_FL_*, Susp_hub_FL_*, Susp_aim_FL_*, Caliper_FL), rentals (Llanta,
  Rin, Rayo, Amortiguador, Volante, Manubrio) and the simple moto (Tire, Rim, Rayo, FrontFender, Column, Handlebar...).
  A model can also say it itself, which the real motorcycle does (map-edits/013_motorcycle): each part's attribute
  Join = "wheel", "hub" (steers and moves with the wheel), "fork" (steers), "swing" (swingarm) or "arm" (a shock, from
  A to B, with Share and Grip as below), and on the model Rake (degrees the fork leans back), Trail (how far the
  steering axis is behind the front axle, square to the fork) and SwingPivot.
  Everything is in chassis space: +X right, +Y up, -Z forward.
]]

local Rig = {}
Rig.__index = Rig

local FOLDER = "Suspension"
Rig.FolderName = FOLDER

---------------------------------------------------------------------
-- Suspension arms whose names say nothing about what they are. Left side, measured from the meshes; the right side
-- is the mirror image. a = end on the body, b = end on the wheel side, share = how much of the wheel's movement
-- that end gets (a shock stands on an arm, part of the way out), grip = which end a one-piece shock stays attached to
-- (0 body, 1 wheel, 0.5 halfway).
---------------------------------------------------------------------
local V3 = Vector3.new
local MEASURED = {
	-- Razer XP, front
	{ "5c622", "5c666", a = V3(-0.37, -0.15, -4.02), b = V3(-2.31, -0.75, -4.10) },
	{ "5c631", "5c1237", a = V3(-0.35, -0.07, -3.22), b = V3(-2.29, -0.33, -4.06) },
	{ "5c617", "5c672", a = V3(-0.48, 0.52, -3.28), b = V3(-2.19, 0.03, -4.17) },
	{ "5c584", "5c704", a = V3(-0.80, 0.02, -4.14), b = V3(-2.31, -0.64, -4.14) },
	{ "5c576", "5c816", a = V3(-0.91, 1.40, -3.83), b = V3(-1.64, 0.56, -4.04), share = 0.68, grip = 0.5 },
	{ "5c453", "5c835", a = V3(-0.91, 1.40, -3.83), b = V3(-1.64, 0.56, -4.04), share = 0.68, grip = 0.5 },
	-- Razer XP, rear (long trailing arm and two rods)
	{ "5c31", "5c1099", a = V3(-1.71, -0.52, 0.34), b = V3(-2.35, -0.59, 4.16) },
	{ "5c638", "5c1274", a = V3(-0.27, -0.18, 4.44), b = V3(-2.42, -0.39, 4.27) },
	{ "5c644", "5c645", a = V3(-0.23, -0.72, 4.41), b = V3(-2.46, -0.88, 4.27) },
	{ "5c87", "5c1196", a = V3(-0.54, -0.11, 3.90), b = V3(-2.07, -0.47, 4.24) },
	{ "5c111", "5c1184", a = V3(-1.80, 1.16, 2.45), b = V3(-2.19, -0.15, 3.01), share = 0.69, grip = 0 },
	{ "5c341", "5c960", a = V3(-1.80, 1.16, 2.45), b = V3(-2.19, -0.15, 3.01), share = 0.69, grip = 0.5 },
	{ "5c63", "5c1222", a = V3(-1.80, 1.16, 2.45), b = V3(-2.19, -0.15, 3.01), share = 0.69, grip = 1 },
	-- Resortera, front
	{ "3c1602", "3c3392", a = V3(-1.41, -0.97, -4.95), b = V3(-3.05, -1.01, -4.95) },
	{ "3c1100", "3c3895", a = V3(-1.66, -0.12, -4.95), b = V3(-2.66, -0.12, -4.95) },
	{ "5c1385", "5c1555", a = V3(-1.95, 0.05, -4.88), b = V3(-2.70, -0.92, -4.88), share = 0.79, grip = 0.5 },
	{ "9c20", "9c2929", a = V3(-1.95, 0.05, -4.88), b = V3(-2.70, -0.92, -4.88), share = 0.79, grip = 1 },
}
local BY_CODE = {}
for _, e in ipairs(MEASURED) do
	BY_CODE[e[1]] = { e = e, side = 1 }
	BY_CODE[e[2]] = { e = e, side = -1 }
end
-- Resortera's rear wheel hangs on one swingarm that turns around this point
local SWING_PIVOT = V3(0, -0.56, 2.90)

---------------------------------------------------------------------
-- Building (server)
---------------------------------------------------------------------
-- center and half size of a part along the chassis axes
local function bounds(rest, size)
	local x, y, z, h = rest.RightVector, rest.UpVector, rest.LookVector, size / 2
	return rest.Position, V3(
		math.abs(x.X) * h.X + math.abs(y.X) * h.Y + math.abs(z.X) * h.Z,
		math.abs(x.Y) * h.X + math.abs(y.Y) * h.Y + math.abs(z.Y) * h.Z,
		math.abs(x.Z) * h.X + math.abs(y.Z) * h.Y + math.abs(z.Z) * h.Z)
end

local function isTire(name)
	return name == "Llanta" or name == "Tire" or string.match(name, "^Wheel_%u%u_Tire") ~= nil
end
local FORK = { Column = true, Handlebar = true, Headlight = true, Mirror = true, Manubrio = true }

-- reads the model: which parts are wheels, hubs, arms... Nothing is changed here.
local function plan(model, chassis)
	local inverse = chassis.CFrame:Inverse()
	local list, byName = {}, {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= chassis then
			local p = { part = d, name = d.Name, rest = inverse * d.CFrame }
			table.insert(list, p)
			byName[d.Name] = p
		end
	end

	local wheels = {}
	for _, p in ipairs(list) do
		if isTire(p.name) then
			table.insert(wheels, { center = p.rest.Position, tire = p, radius = p.part.Size.Y / 2, width = p.part.Size.X, spin = {}, hub = {}, arms = {} })
		end
	end
	if #wheels < 2 then return nil end
	table.sort(wheels, function(a, b)
		if (a.center.Z < 0) ~= (b.center.Z < 0) then return a.center.Z < 0 end
		return a.center.X < b.center.X
	end)
	local front, rear, nf, nr = Vector3.zero, Vector3.zero, 0, 0
	for _, w in ipairs(wheels) do
		w.front = w.center.Z < 0
		if w.front then front += w.center nf += 1 else rear += w.center nr += 1 end
	end
	if nf == 0 or nr == 0 then return nil end
	front /= nf
	rear /= nr
	-- some models sit a degree or so crooked on their chassis: the car drives where its axles point
	local yaw = math.atan2(rear.X - front.X, rear.Z - front.Z)
	if math.abs(yaw) < 0.002 then yaw = 0 end
	local frame = CFrame.Angles(0, yaw, 0)

	local function nearest(pos)
		local best, bd
		for _, w in ipairs(wheels) do
			local d = (V3(pos.X, 0, pos.Z) - V3(w.center.X, 0, w.center.Z)).Magnitude
			if not bd or d < bd then best, bd = w, d end
		end
		return best, bd
	end

	local fork, swing, helms = {}, {}, {}
	local isBike = #wheels == 2
	for _, p in ipairs(list) do
		local name, at = p.name, p.rest.Position
		local on = p.part:GetAttribute("Join")
		if on == "wheel" then table.insert((nearest(at)).spin, p)
		elseif on == "hub" then table.insert((nearest(at)).hub, p)
		elseif on == "fork" then table.insert(fork, p)
		elseif on == "swing" then table.insert(swing, p)
		elseif on == "arm" then
			table.insert((nearest(at)).arms, { p = p, a = p.part:GetAttribute("A"), b = p.part:GetAttribute("B"), share = p.part:GetAttribute("Share") or 1, grip = p.part:GetAttribute("Grip") or 0.5 })
		elseif isTire(name) or name == "Rin" or name == "Rim" or name == "Rayo" or string.match(name, "^Wheel_%u%u_") then
			local w, d = nearest(at)
			if d < 1.6 then table.insert(w.spin, p) end
		elseif string.match(name, "_AX_") or (name == "Caliper_RL" and nr == 1) then
			table.insert(swing, p)
		elseif string.match(name, "^Caliper_%u%u$") or string.match(name, "^Susp_hub_") or (isBike and name == "FrontFender") then
			table.insert((nearest(at)).hub, p)
		elseif FORK[name] and (isBike or name == "Manubrio") then
			table.insert(fork, p)
		elseif name == "Volante" and p.part.ClassName == "Part" then
			table.insert(helms, p)
		elseif name == "Amortiguador" then
			local w = nearest(at)
			local along = p.rest.UpVector * (p.part.Size.Y / 2)
			if along.Y < 0 then along = -along end
			table.insert(w.arms, { p = p, a = at + along, b = at - along, share = 1, grip = 0.5 })
		elseif string.match(name, "^Susp_aim") then
			local w = nearest(at)
			local side = w.center.X < 0 and -1 or 1
			local c, h = bounds(p.rest, p.part.Size)
			local code = BY_CODE[string.match(name, "_(%w+)$") or ""]
			local corner = string.match(name, "_([FR][LR])_")
			local inner, outer = V3(c.X - side * h.X, c.Y, c.Z), V3(c.X + side * h.X, c.Y, c.Z)
			if code then
				local m = V3(code.side, 1, 1)
				table.insert(w.arms, { p = p, a = code.e.a * m, b = code.e.b * m, share = code.e.share or 1, grip = code.e.grip or 0 })
			elseif string.find(name, "TieRod", 1, true) then
				table.insert(w.arms, { p = p, a = inner, b = outer, share = 1, grip = 0, rod = true })
			elseif string.find(name, "Coilover", 1, true) then
				local shaft = byName["Susp_aim_" .. corner .. "_Coilover__Shaft"] or p
				local body = byName["Susp_fix_" .. corner .. "_Coilover__Body"] or p
				local lower = byName["Susp_aim_" .. corner .. "_LowerArm"]
				local sc, sh = bounds(shaft.rest, shaft.part.Size)
				local bc, bh = bounds(body.rest, body.part.Size)
				local share = 0.5
				if lower then
					local lc, lh = bounds(lower.rest, lower.part.Size)
					share = math.clamp((math.abs(sc.X) - (math.abs(lc.X) - lh.X)) / (2 * lh.X), 0.2, 1)
				end
				table.insert(w.arms, { p = p, a = V3(sc.X, bc.Y + bh.Y, sc.Z), b = V3(sc.X, sc.Y - sh.Y, sc.Z), share = share, grip = string.find(name, "Shaft", 1, true) and 1 or 0.5 })
			elseif string.find(name, "Arm", 1, true) or string.find(name, "_CV", 1, true) then
				table.insert(w.arms, { p = p, a = inner, b = outer, share = 1, grip = 0 })
			elseif string.match(name, "^Susp_aim_") then
				-- unknown piece on a new model: guess from its shape
				if h.Y >= math.max(h.X, h.Z) * 0.9 then
					table.insert(w.arms, { p = p, a = V3(c.X, c.Y + h.Y, c.Z), b = V3(c.X, c.Y - h.Y, c.Z), share = 0.65, grip = 0.5 })
				elseif h.Z > h.X and h.Z > 1 then
					local s = w.center.Z > c.Z and 1 or -1
					table.insert(w.arms, { p = p, a = V3(c.X, c.Y, c.Z - s * h.Z), b = V3(c.X, c.Y, c.Z + s * h.Z), share = 1, grip = 0 })
				else
					table.insert(w.arms, { p = p, a = inner, b = outer, share = 1, grip = 0 })
				end
			end
			-- (Susp_aimx_* pieces not listed above are brackets on the body: they stay welded)
		end
	end
	return { wheels = wheels, yaw = yaw, frame = frame, fork = fork, swing = swing, helms = helms, isBike = isBike }
end

-- takes the old solid welds off the parts that will move
local function unweld(model, chassis, moving)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("WeldConstraint") and (moving[d.Part0] or moving[d.Part1]) then
			local other = moving[d.Part0] and d.Part1 or d.Part0
			if other == chassis or moving[other] then d:Destroy() end
		end
	end
end

-- Wheels made of plain cylinders (rentals, moto): the axle runs along their X, so they stand up (the rentals came with
-- theirs lying flat like coins), and the rim gets spokes, because a plain disc looks like it never turns.
local function dressWheels(p, chassis)
	for _, w in ipairs(p.wheels) do
		local upright = CFrame.new(w.center) * p.frame
		local rim, dressed
		for _, q in ipairs(w.spin) do
			if q.name == "Rayo" then
				dressed = true
			elseif q.part.ClassName == "Part" then
				q.rest = upright
				q.part.CFrame = chassis.CFrame * upright
				if q ~= w.tire then rim = q end
			end
		end
		if rim and not dressed then
			local size, color = rim.part.Size, rim.part.Color
			for n = 0, 2 do
				local bar = Instance.new("Part")
				bar.Name = "Rayo"
				bar.Size = V3(size.X + 0.08, size.Y * 0.94, size.Y * 0.17)
				bar.TopSurface, bar.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				bar.Material, bar.Color = rim.part.Material, color
				bar.CanCollide, bar.CanQuery, bar.CanTouch, bar.CastShadow, bar.Massless = false, false, false, false, true
				bar.Anchored = true
				bar.CollisionGroup = rim.part.CollisionGroup
				local rest = upright * CFrame.Angles(n * math.pi / 3, 0, 0)
				bar.CFrame = chassis.CFrame * rest
				bar.Parent = rim.part.Parent
				table.insert(w.spin, { part = bar, name = "Rayo", rest = rest })
			end
			rim.part.Color = Color3.fromRGB(34, 34, 38)
		end
	end
end

function Rig.stand(model)
	local chassis = model:FindFirstChild("Chassis")
	local p = chassis and plan(model, chassis)
	if not p then return false end
	local moving = {}
	for _, w in ipairs(p.wheels) do
		for _, q in ipairs(w.spin) do moving[q.part] = true end
	end
	unweld(model, chassis, moving)
	dressWheels(p, chassis)
	return true
end

function Rig.build(model)
	local chassis = model:FindFirstChild("Chassis")
	if not chassis or model:FindFirstChild(FOLDER) then return nil end
	local p = plan(model, chassis)
	if not p then return nil end
	local frame = p.frame

	local moving = {}
	local function mark(list) for _, q in ipairs(list) do moving[q.part] = true end end
	for _, w in ipairs(p.wheels) do
		mark(w.spin)
		mark(w.hub)
		for _, a in ipairs(w.arms) do moving[a.p.part] = true end
	end
	mark(p.swing)
	mark(p.fork)
	mark(p.helms)
	unweld(model, chassis, moving)
	dressWheels(p, chassis)

	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	folder:SetAttribute("Yaw", p.yaw)
	local joints = 0

	-- joins `list` to the chassis at `pivot` (chassis space) with one motor; the rest of the list rides on the first
	local function join(name, list, pivot, attributes)
		if #list == 0 then return end
		local lead = list[1]
		for i, q in ipairs(list) do
			if q.moved then q.part.CFrame = chassis.CFrame * q.rest end
			local j
			if i == 1 then
				j = Instance.new("Motor6D")
				j.Part0, j.Part1 = chassis, q.part
				j.C0 = pivot
				j.C1 = q.rest:Inverse() * pivot
				for k, v in pairs(attributes) do j:SetAttribute(k, v) end
				joints += 1
			else
				j = Instance.new("Weld")
				j.Part0, j.Part1 = lead.part, q.part
				j.C0 = lead.rest:Inverse() * q.rest
			end
			j.Name = name
			j.Parent = folder
		end
	end

	-- a motorcycle's front fork leans back: the wheel steers around it and moves along it. Going up a leaning fork takes
	-- a little more way than going straight up (Slope)
	local lean = p.isBike and math.rad(model:GetAttribute("Rake") or 15) or 0
	local rake = p.isBike and CFrame.Angles(lean, 0, 0) or CFrame.identity
	local trail = p.isBike and model:GetAttribute("Trail") or nil
	local slope = trail and 1 / math.cos(lean) or nil
	local pivot = model:GetAttribute("SwingPivot") or SWING_PIVOT
	local forkAt = nil
	for i, w in ipairs(p.wheels) do
		local at = CFrame.new(w.center) * frame
		if p.isBike and w.front then at *= rake forkAt = at end
		-- the tire carries the rim, disc and caps
		table.sort(w.spin, function(a, b) return (a == w.tire) and (b ~= w.tire) end)
		join("Wheel" .. i, w.spin, at, { Kind = "wheel", Wheel = i, Radius = w.radius, Width = w.width, Front = w.front, Trail = w.front and trail or nil, Slope = w.front and slope or nil })

		-- hub: calipers turn with the wheel; a separate knuckle turns around its own ball joints
		local round, knuckle = {}, {}
		for _, q in ipairs(w.hub) do table.insert(string.find(q.name, "Knuckle", 1, true) and knuckle or round, q) end
		join("Hub" .. i, round, at, { Kind = "hub", Wheel = i })
		local kingpin = w.center
		if knuckle[1] then
			kingpin = V3(knuckle[1].rest.X, w.center.Y, w.center.Z)
			join("Knuckle" .. i, knuckle, CFrame.new(kingpin) * frame, { Kind = "hub", Wheel = i })
		end
		for n, a in ipairs(w.arms) do
			local attributes = { Kind = "arm", Wheel = i, Tip = frame:VectorToObjectSpace(a.b - a.a), Share = a.share, Grip = a.grip }
			if a.rod then attributes.Steer = frame:VectorToObjectSpace(a.b - kingpin) end
			join("Arm" .. i .. "_" .. n, { a.p }, CFrame.new(a.a) * frame, attributes)
		end
	end
	if #p.swing > 0 then
		local i = #p.wheels
		join("Swingarm", p.swing, CFrame.new(pivot) * frame, { Kind = "swing", Wheel = i, Reach = p.wheels[i].center.Z - pivot.Z })
	end
	if #p.fork > 0 then
		join("Fork", p.fork, forkAt or (CFrame.new(p.fork[1].rest.Position) * frame), { Kind = "fork", Wheel = 1 })
	end
	for n, q in ipairs(p.helms) do
		local size = q.part.Size
		if size.X > size.Z * 3 then
			-- a steering wheel modelled as a bar: make it the disc it was meant to be
			q.part.Size = V3(size.Z, size.X, size.Y)
			q.rest, q.moved = q.rest * CFrame.Angles(0, math.pi / 2, 0), true
		end
		join("Helm" .. n, { q }, q.rest, { Kind = "helm", Wheel = 1 })
	end

	folder:SetAttribute("Joints", joints)
	folder.Parent = model
	return p
end

---------------------------------------------------------------------
-- Moving it (clients)
---------------------------------------------------------------------
function Rig.open(model)
	local folder = model:FindFirstChild(FOLDER)
	local chassis = model:FindFirstChild("Chassis")
	local expected = folder and folder:GetAttribute("Joints")
	if not (expected and chassis) then return nil end
	local motors = {}
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Motor6D") and m.Part1 then table.insert(motors, m) end
	end
	if #motors < expected then return nil end

	local self = setmetatable({ model = model, chassis = chassis, wheels = {}, helms = {}, forks = {} }, Rig)
	self.frame = CFrame.Angles(0, folder:GetAttribute("Yaw") or 0, 0)
	local function slot(i)
		local w = self.wheels[i]
		if not w then w = { hubs = {}, arms = {} } self.wheels[i] = w end
		return w
	end
	for _, m in ipairs(motors) do
		local kind, w = m:GetAttribute("Kind"), slot(m:GetAttribute("Wheel"))
		if kind == "wheel" then
			w.motor, w.tire = m, m.Part1
			w.center = m.C0.Position
			w.radius, w.width, w.front = m:GetAttribute("Radius"), m:GetAttribute("Width"), m:GetAttribute("Front")
			w.trail, w.slope = m:GetAttribute("Trail"), m:GetAttribute("Slope") or 1
		elseif kind == "hub" then table.insert(w.hubs, m)
		elseif kind == "arm" then
			table.insert(w.arms, { m = m, tip = m:GetAttribute("Tip"), share = m:GetAttribute("Share"), grip = m:GetAttribute("Grip"), steer = m:GetAttribute("Steer") })
		elseif kind == "swing" then w.swing, w.reach = m, m:GetAttribute("Reach")
		elseif kind == "fork" then table.insert(self.forks, m)
		elseif kind == "helm" then table.insert(self.helms, m) end
	end
	-- wheel positions for the physics, along the way the car really points
	local frontX, rearX, nf, nr = 0, 0, 0, 0
	self.layout = {}
	for i, w in ipairs(self.wheels) do
		if not w.motor then return nil end
		local at = self.frame:PointToObjectSpace(w.center)
		self.layout[i] = { x = at.X, y = at.Y, z = at.Z, radius = w.radius, width = w.width, front = w.front }
		w.modelY = at.Y
		if w.front then frontX += at.X nf += 1 else rearX += at.X nr += 1 end
	end
	for _, l in ipairs(self.layout) do l.x -= l.front and frontX / nf or rearX / nr end
	return self
end

-- is every part still there? (false after the vehicle was removed)
function Rig:alive()
	return self.chassis.Parent ~= nil and self.model.Parent ~= nil
end

-- turning around a steering axis that is `trail` studs behind the axle
local function around(trail, steer)
	if not trail then return CFrame.Angles(0, -steer, 0) end
	return CFrame.new(0, 0, trail) * CFrame.Angles(0, -steer, 0) * CFrame.new(0, 0, -trail)
end

-- where the handlebar takes things (chassis space): moves a point of the fork the way it is steered
function Rig:steered(steer)
	local f, w = self.forks[1], self.wheels[1]
	if not f or steer == 0 then return CFrame.identity end
	return f.C0 * around(w.trail, steer) * f.C0:Inverse()
end

local between = CFrame.fromRotationBetweenVectors
function Rig:pose(i, rise, steer, spin, wheelsOnly)
	local w = self.wheels[i]
	local lift = CFrame.new(0, rise * w.slope, 0)
	local turned = steer ~= 0 and lift * around(w.trail, steer) or lift
	w.motor.Transform = turned * CFrame.Angles(-spin, 0, 0)
	if wheelsOnly then return end
	-- hubs, arms and shocks only need work when the wheel moved or steered
	if w.lastRise and math.abs(rise - w.lastRise) < 0.002 and math.abs(steer - w.lastSteer) < 0.002 then return end
	w.lastRise, w.lastSteer = rise, steer
	for _, h in ipairs(w.hubs) do h.Transform = turned end
	for _, a in ipairs(w.arms) do
		local tip = a.tip
		local to = tip + V3(0, rise * a.share, 0)
		local slide = Vector3.zero
		if a.steer and steer ~= 0 then
			-- steering rod: the rack pushes it sideways
			local d = CFrame.Angles(0, -steer, 0):VectorToWorldSpace(a.steer) - a.steer
			slide = V3(d.X, 0, 0)
			to += V3(0, 0, d.Z)
		end
		local turn = between(tip, to)
		if a.grip > 0 then slide += (to - turn:VectorToWorldSpace(tip)) * a.grip end
		a.m.Transform = CFrame.new(slide) * turn
	end
	if w.swing then w.swing.Transform = CFrame.Angles(-math.asin(math.clamp(rise / w.reach, -0.9, 0.9)), 0, 0) end
	if i == 1 then
		for _, f in ipairs(self.forks) do f.Transform = around(w.trail, steer) end
		for _, h in ipairs(self.helms) do h.Transform = CFrame.Angles(steer * 5, 0, 0) end
	end
end

return Rig
