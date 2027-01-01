--[[
  DE CERO A STREAMER - Chute: the parachute behind the finish line of the drag strip (client)

    local chute = Chute.new(model, chassis)
    local pull = chute:update(dt)     every frame: opens it, draws it, and says how hard it holds the vehicle back (studs/s2,
                                      0 = closed). Your own vehicle passes it on to Physics; on the others it is only drawn
    chute:throw(vel), chute:update(dt, vel)      for something that is moved by its place and has no speed of its own (a rival
                                      of the house, Shared/Arranque/Car)
    chute.opened                      how many times it opened (for the sound, the shake and the chat)
    chute.tail                        the middle of the parachute while it is out, seen from the chassis (for the camera)
    chute:destroy()

  Behind META there are 180 studs of asphalt, then sand and a net. With a strong nitro a car gets there at 200 to 280 km/h,
  and no brakes can stop it in that room. Real drag racing has the same problem, and this is its answer: over a certain
  speed a parachute opens behind the car. Here it opens by itself and lets go when the car is slow enough for the turn to
  the return lane. Nothing is sent to other players: every device sees the same car cross the same line and opens the same
  parachute.
]]

local Workspace = game:GetService("Workspace")

local Chute = {}
Chute.__index = Chute

-- The strip runs toward +X (FINISH = 1256 in Shared/Arrancones since edit 021, 980 before). It opens a little behind the line, so it takes
-- nothing off the speed that is measured there
local FROM, LAST, SIDE_A, SIDE_B = 1268, 1416, 440, 504 -- (edit 021: 276 further east, and 40 more room to let go)
local SPEED = 150              -- faster than this it opens; anybody slower has room to brake
local SLOW, TO = 55, 1448      -- by x = TO the vehicle is down to this speed, however fast it came
local MOST = 420               -- studs/s2
Chute.Speed, Chute.Slow, Chute.To = SPEED, SLOW, TO

-- how hard it has to pull at x with this speed
function Chute.need(x, speed)
	return math.clamp((speed * speed - SLOW * SLOW) / (2 * math.max(TO - x, 4)), 0, MOST)
end

-- the cloth: a cross, like most parachutes in drag racing. A square in the middle and four arms that bend toward the car,
-- each of three strips; two cords at the end of each arm
local CORDS, WIDTH, STRIP = 8, 2, 0.95
local BENDS = { 20, 46, 74 } -- how far each strip is bent (degrees)
local ORANGE, WHITE = Color3.fromRGB(255, 106, 26), Color3.fromRGB(245, 245, 240)
local OPENING, FALLING = 0.32, 0.9 -- seconds
local SHAPE, REACH, DEPTH = {}, WIDTH / 2, 0 -- seen from the middle of its mouth, +Z = the way its top points
for _, bend in ipairs(BENDS) do
	REACH += STRIP * math.cos(math.rad(bend))
	DEPTH += STRIP * math.sin(math.rad(bend))
end
table.insert(SHAPE, { at = CFrame.new(0, 0, DEPTH), size = Vector3.new(WIDTH, WIDTH, 0.1), color = ORANGE })
for arm = 0, 3 do
	local r, z = WIDTH / 2, DEPTH
	for i, bend in ipairs(BENDS) do
		local dr, dz = STRIP * math.cos(math.rad(bend)), STRIP * math.sin(math.rad(bend))
		table.insert(SHAPE, {
			at = CFrame.Angles(0, 0, arm * math.pi / 2) * CFrame.new(0, r + dr / 2, z - dz / 2) * CFrame.Angles(-math.rad(bend), 0, 0),
			size = Vector3.new(WIDTH, STRIP + 0.05, 0.1), color = i % 2 == 1 and WHITE or ORANGE, last = i == #BENDS,
		})
		r, z = r + dr, z - dz
	end
end

function Chute.new(model, chassis)
	return setmetatable({ model = model, chassis = chassis, open = false, opened = 0, age = 0, gone = 0 }, Chute)
end

-- where it is tied: between the pipes, or at the back of the box that hits things
function Chute:hook()
	local extras, sum, n = self.model:FindFirstChild("GarageExtras"), Vector3.zero, 0
	for _, d in ipairs(extras and extras:GetDescendants() or {}) do
		if d.Name == "Flama" and d:IsA("Attachment") then
			sum += self.chassis.CFrame:PointToObjectSpace(d.WorldPosition)
			n += 1
		end
	end
	if n == 0 then return Vector3.new(0, 0.5, (self.model:GetAttribute("HalfLength") or 4) + 1) end
	return Vector3.new(0, sum.Y / n + 0.6, sum.Z / n - 0.4)
end

function Chute:throw(vel)
	self:destroy()
	self.open, self.age, self.gone = true, 0, 0
	self.opened += 1
	self.tie = self:hook()
	-- the cords rise just enough to keep the cloth off the road
	self.rise = math.max(0.02, (REACH + 0.75 - (self.model:GetAttribute("RideHeight") or 1.35) - self.tie.Y) / CORDS)
	local folder = Instance.new("Folder")
	folder.Name = "Paracaidas"
	local knot = Instance.new("Attachment")
	knot.Name, knot.Position, knot.Parent = "Paracaidas", self.tie, self.chassis
	self.folder, self.knot, self.panels, self.cords = folder, knot, {}, {}
	for i, s in ipairs(SHAPE) do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Massless = "Tela", true, true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Material, p.Color, p.Size = Enum.Material.Fabric, s.color, s.size * 0.1
		p.Parent = folder
		self.panels[i] = p
		for side = -1, s.last and 1 or -2, 2 do
			local at = Instance.new("Attachment")
			at.Parent = p
			local cord = Instance.new("Beam")
			cord.Name, cord.Attachment0, cord.Attachment1 = "Cuerda", knot, at
			cord.FaceCamera, cord.Segments, cord.Width0, cord.Width1 = true, 1, 0.07, 0.07
			cord.Color, cord.Transparency, cord.LightInfluence = ColorSequence.new(Color3.fromRGB(225, 225, 220)), NumberSequence.new(0), 1
			cord.Parent = p
			table.insert(self.cords, { at = at, beam = cord, corner = Vector3.new(side * s.size.X / 2, s.size.Y / 2, 0) })
		end
	end
	self.way = -(vel or self.chassis.AssemblyLinearVelocity).Unit
	folder.Parent = Workspace
end

-- puts every piece in its place: `middle` = the middle of its mouth, `way` = where its top points, `wide` 0..1 = how open it
-- is, `flat` 0..1 = how much it still bulges, `turn` = around its own axis
function Chute:place(middle, way, wide, flat, turn)
	local frame = CFrame.lookAlong(middle, -way) * CFrame.Angles(0, 0, turn)
	for i, s in ipairs(SHAPE) do
		local at = s.at
		self.panels[i].Size = Vector3.new(s.size.X * wide, s.size.Y * wide, 0.1)
		self.panels[i].CFrame = frame * (at.Rotation + Vector3.new(at.X * wide, at.Y * wide, at.Z * wide * flat))
	end
	for _, c in ipairs(self.cords) do c.at.Position = c.corner * wide end
end

function Chute:update(dt, vel)
	local chassis = self.chassis
	local pos = chassis.Position
	vel = vel or chassis.AssemblyLinearVelocity
	if not self.open then
		if vel.X > SPEED and pos.X > FROM and pos.X < LAST and pos.Z > SIDE_A and pos.Z < SIDE_B then
			self:throw(vel)
		elseif self.folder then
			-- let go: it stays behind, folds up and fades away
			self.gone += dt
			local t = self.gone / FALLING
			if t >= 1 then self:destroy() return 0 end
			self.drift *= math.exp(-7 * dt)
			self.middle += self.drift * dt - Vector3.new(0, 2.2 * dt, 0)
			self:place(self.middle, self.way, 1 - 0.4 * t, 1 - 0.7 * t, self.turn)
			for _, p in ipairs(self.panels) do p.Transparency = t * t end
			return 0
		else return 0 end
	elseif vel.X < SLOW + 4 or vel.Magnitude < 1 then
		self.open, self.gone, self.tail = false, 0, nil
		self.drift = vel
		for _, c in ipairs(self.cords) do c.beam.Enabled = false end
		return 0
	end
	self.age += dt
	-- shoots out behind the car, opens with a jerk, then breathes and swings a little
	local t = math.min(1, self.age / OPENING)
	local far = 1 - (1 - t) ^ 2.2
	local wide = 0.12 + 0.88 * t ^ 1.6 + 0.1 * math.sin(math.pi * math.clamp((self.age - 0.2) / 0.3, 0, 1)) + 0.025 * t * math.sin(self.age * 31)
	local want = (-vel.Unit + Vector3.new(0, self.rise + 0.02 * math.sin(self.age * 9), 0.05 * math.sin(self.age * 6.5))).Unit
	self.way = self.way:Lerp(want, 1 - math.exp(-9 * dt)).Unit
	-- the car moves on before the picture is drawn
	local tie = chassis.CFrame:PointToWorldSpace(self.tie) + vel * dt
	self.middle = tie + self.way * (1.5 + (CORDS - 1.5) * far)
	self.turn = 0.2 * math.sin(self.age * 3.4)
	self:place(self.middle, self.way, wide, 1, self.turn)
	self.tail = self.tie + Vector3.new(0, self.rise * CORDS, CORDS + 0.4 * DEPTH)
	return Chute.need(pos.X, vel.X) * math.min(1, self.age / 0.08)
end

function Chute:destroy()
	if self.folder then
		self.folder:Destroy()
		self.knot:Destroy()
		self.folder, self.knot = nil, nil
	end
	self.open, self.tail = false, nil
end

return Chute
