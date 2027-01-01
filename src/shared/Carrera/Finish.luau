--[[
  DE CERO A STREAMER - Finish: the photo finish from the sky (client; src/client/Arrancones and src/client/Carril use it)
  One drives the whole race from behind the wheel. Once I am over the line, one sees the last moments again from right over the finish line,
  in slow motion, until the first nose is on it: there the picture stands still, with the names and the times. Then one is back behind the
  wheel, and only then comes the card with the result. All of it is in the clip of the race (StreamHUDv2).

    local finish = Finish.new(track, on)
        track = { start, line = x of both lines, way = 1 (it runs to where x gets bigger) or -1, long, floor, lanes = z of each, side = studs from
                  the middle of somebody to where the picture may end, look = 1 (the camera looks to where z gets bigger) or -1,
                  over = f() -> models that hang over the line }
        on = { box = f() -> the free part of the screen (Photo.room), close = f(plan) -> true when nobody can say yet who won,
               open = f(plan), freeze = f(plan, close), tell = f(plan), cut = f() (the clip ends here), stop = f(), clock = f(seconds) -> text }
    finish:ready(racers)        the start lights come on. racers = { { lane, me, name, find = f() -> its model, or nil while that is not here yet,
                                reach, tail = studs from its chassis to its nose and to its back (nil = what the model says), player = somebody
                                real (and not me), later = seconds its green light comes after mine }, ... }: makes a copy of each, one per frame
    finish:watch(dt, t)         after the physics of every frame. t = seconds since my green light while I run, nil before and after
    finish:official(lane, t)    the time of somebody else, since their own green light, as soon as it is known for sure
    finish:cross(t)             I am over the line (finish.busy: there will be a picture)
    finish:frame(dt)            before the physics of every frame
    finish.busy                 from my nose on the line until the picture is over: the vehicle stops by itself, the card waits
    finish.showing              one sees it from the sky right now
    finish:drop()               it is over at once (got out, left the track)

  What moves in the picture are copies: everybody's way in the last seconds is remembered (where the chassis was, how every joint was turned:
  legs, wheels, riders), and the copies do it once more. The real ones go on to where they brake, and nobody sees them meanwhile. Every copy
  crosses the line exactly when its official time says, so the picture never disagrees with the result. The numbers: Carrera/Photo.
]]
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Photo = require(script.Parent.Photo)

local Finish = {}
Finish.__index = Finish
Finish.Folder = "FotoFinish"
Finish.Step = "FotoFinishCamara"

local MARK, UNSEEN = "FotoN", "FotoSin"     -- attributes that find the same joint in the copy
local BELOW = -80                           -- studs: here the copies wait until it is their turn
local GOLD, WHITE = Color3.fromRGB(255, 214, 80), Color3.new(1, 1, 1)
local EVERY = 0.025                         -- seconds between two things that are remembered
local FAR = 45                              -- studs: whoever is further behind than this would make everybody in the picture very small

function Finish.new(track, on)
	return setmetatable({ track = track, on = on, racers = {}, busy = false, showing = false, hidden = {}, people = {} }, Finish)
end

---------------------------------------------------------------------
-- A copy of somebody: the vehicle and whoever sits on it, in one piece that only its chassis holds, with all its joints
---------------------------------------------------------------------
local function turns(d) return d:IsA("Motor6D") or d:IsA("AnimationConstraint") end

local function riders(model)
	local list = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Seat") or d:IsA("VehicleSeat") then
			local character = d.Occupant and d.Occupant.Parent
			if character and character:IsA("Model") and character:FindFirstChild("HumanoidRootPart") and not table.find(list, character) then table.insert(list, character) end
		end
	end
	return list
end

-- what a picture doesn't need, or what would do something: scripts, sounds, prompts, smoke, signs with names
local GONE = { "LuaSourceContainer", "Sound", "ProximityPrompt", "ClickDetector", "BillboardGui", "ParticleEmitter", "Trail", "Fire", "Smoke", "Sparkles", "Animator", "ForceField", "BodyMover", "AnimationController" }
local function useless(d)
	for _, class in ipairs(GONE) do if d:IsA(class) then return true end end
	return false
end
local function clean(copy, person)
	local function inside(o) return o ~= nil and (o == copy or o:IsDescendantOf(copy)) end
	for _, d in ipairs(copy:GetDescendants()) do
		for _, tag in ipairs(CollectionService:GetTags(d)) do CollectionService:RemoveTag(d, tag) end
		if useless(d) then d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, false, true
			d.LocalTransparencyModifier = 0
			if d:IsA("Seat") or d:IsA("VehicleSeat") then
				d.Disabled = true
				for name in pairs(d:GetAttributes()) do d:SetAttribute(name, nil) end
			end
			if d:GetAttribute(UNSEEN) then d.Transparency = 1 end
		elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("NoCollisionConstraint") then
			-- (the weld that holds somebody real on the seat would hold them on the copy too)
			if not (inside(d.Part0) and inside(d.Part1)) then d:Destroy() end
		elseif d:IsA("Constraint") then
			if not person or not (inside(d.Attachment0) and inside(d.Attachment1)) then d:Destroy() end
		elseif d:IsA("Humanoid") then
			-- (it stays for the clothes, and does nothing)
			d.RequiresNeck, d.BreakJointsOnDeath, d.EvaluateStateMachine = false, false, false
			d.DisplayDistanceType, d.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
		elseif d:IsA("Decal") then d.LocalTransparencyModifier = 0
		end
	end
	for _, tag in ipairs(CollectionService:GetTags(copy)) do CollectionService:RemoveTag(copy, tag) end
	for name in pairs(copy:GetAttributes()) do copy:SetAttribute(name, nil) end
end

local function twin(o)
	local was = o.Archivable
	o.Archivable = true
	local c = o:Clone()
	o.Archivable = was
	return c
end

function Finish.copy(model, chassis)
	local people = riders(model)
	local joints, unseen = {}, {}
	local roots = { model, table.unpack(people) }
	for i, root in ipairs(roots) do
		local head = i > 1 and root:FindFirstChild("Head")
		local shown = head and head.LocalTransparencyModifier < 0.5
		for _, d in ipairs(root:GetDescendants()) do
			if turns(d) then
				table.insert(joints, d)
				d:SetAttribute(MARK, #joints)
			elseif shown and d:IsA("BasePart") and d.LocalTransparencyModifier > 0.5 then
				-- a hat that doesn't fit under the roof (Vehicle/Cabin)
				table.insert(unseen, d)
				d:SetAttribute(UNSEEN, true)
			end
		end
	end
	local whole = Instance.new("Model")
	whole.Name = "Copia"
	local out = { model = whole, joints = {}, real = joints, people = people }
	for i, root in ipairs(roots) do
		local c = twin(root)
		clean(c, i > 1)
		c.Parent = whole
		if i == 1 then
			out.chassis = c:FindFirstChild(chassis.Name)
			if out.chassis then out.chassis.Anchored = true end
		else
			local hip, real = c:FindFirstChild("HumanoidRootPart"), root:FindFirstChild("HumanoidRootPart")
			if out.chassis and hip and real then
				local w = Instance.new("Weld")
				w.Name, w.Part0, w.Part1, w.C0 = "Sentado", out.chassis, hip, chassis.CFrame:ToObjectSpace(real.CFrame)
				w.Parent = hip
			end
		end
	end
	for _, d in ipairs(whole:GetDescendants()) do
		local n = d:GetAttribute(MARK)
		if n then
			out.joints[n] = d
			d:SetAttribute(MARK, nil)
		end
	end
	for _, d in ipairs(joints) do d:SetAttribute(MARK, nil) end
	for _, d in ipairs(unseen) do d:SetAttribute(UNSEEN, nil) end
	if not out.chassis then
		whole:Destroy()
		return nil
	end
	return out
end

---------------------------------------------------------------------
-- Before and during the race
---------------------------------------------------------------------
function Finish:clear()
	if self.showing then self:close() end
	for _, r in ipairs(self.racers) do if r.ghost then r.ghost.model:Destroy() end end
	self.racers, self.clock, self.copying, self.busy, self.phase = {}, nil, nil, false, nil
end

function Finish:ready(racers)
	self:clear()
	for _, r in ipairs(racers) do r.list, r.far, r.speed, r.gone, r.tries = {}, nil, 0, false, 0 end
	self.racers, self.copying = racers, true
end

function Finish:make(r)
	if r.ghost then return end
	r.tries += 1
	local model = r.find()
	local chassis = model and model.Parent and model:FindFirstChild("Chassis")
	if not chassis then return end
	r.model, r.chassis = model, chassis
	local half = model:GetAttribute("HalfLength") or 6
	r.reach, r.tail = r.reach or half, r.tail or half
	local ok, ghost = pcall(Finish.copy, model, chassis)
	if ok then r.ghost = ghost else
		warn("FotoFinish: " .. tostring(ghost))
		r.tries = 99
	end
end

function Finish:watch(dt, t)
	if #self.racers == 0 then return end
	if t then self.clock = t elseif self.clock then self.clock += dt end
	if self.copying then
		local next
		for _, r in ipairs(self.racers) do if not r.ghost and r.tries < 60 and not (next and next.tries <= r.tries) then next = r end end
		if next then self:make(next) end
		self.copying = next ~= nil and not self.clock
	end
	if not self.clock or self.phase == "quieta" or self.phase == "dicho" then return end
	local track = self.track
	for _, r in ipairs(self.racers) do
		local chassis = r.chassis
		if r.gone or not (r.ghost and chassis.Parent) then continue end
		local cf = chassis.CFrame
		local far = (cf.Position.X - track.start) * track.way + r.reach * math.abs(cf.LookVector.X)
		local speed = r.far and (far - r.far) / math.max(dt, 1e-3) or 0
		r.far = far
		r.speed += (speed - r.speed) * math.min(1, dt * 8)
		if far < track.long - math.max(60, r.speed * Photo.Keep) then continue end
		local last = r.list[#r.list]
		if last and self.clock - last.t < EVERY then continue end
		local s = { t = self.clock, far = far, cf = cf }
		for i, j in ipairs(r.ghost.real) do s[i] = j.Transform end
		table.insert(r.list, s)
		r.gone = far > track.long + 30
	end
end

function Finish:official(lane, t)
	for _, r in ipairs(self.racers) do if r.lane == lane and not r.me then r.cross = t + (r.later or 0) end end
end

---------------------------------------------------------------------
-- Over the line
---------------------------------------------------------------------
function Finish:cross(t)
	local mine
	for _, r in ipairs(self.racers) do if r.me then mine = r end end
	if not (mine and mine.ghost) then return self:clear() end
	mine.cross = t
	self.busy, self.phase, self.real = true, "maneja", 0
end

function Finish:home()
	local f = Workspace:FindFirstChild(Finish.Folder)
	if not f then
		f = Instance.new("Folder")
		f.Name = Finish.Folder
		f.Parent = Workspace
	end
	return f
end

function Finish:frame(dt)
	if not self.busy then return end
	self.real += dt
	local track = self.track
	if self.phase == "maneja" then
		-- the copies come in, one per frame, where nobody sees them
		for _, r in ipairs(self.racers) do
			if r.ghost and not r.ghost.model.Parent then
				r.ghost.model.Parent = self:home()
				r.ghost.chassis.CFrame = CFrame.new(track.line, BELOW, track.lanes[r.lane] or 0)
				break
			end
		end
		if self.real < Photo.Drive then return end
		if self.real < Photo.Drive + Photo.Wait then
			for _, r in ipairs(self.racers) do
				local last = r.list[#r.list]
				if r.player and not r.cross and last and last.far > track.long - 60 then return end
			end
		end
		self:open()
	elseif self.phase == "lenta" then
		local t, still = Photo.slow(self.real, self.plan.moment, self.lead)
		self:pose(t)
		if still then
			self.phase, self.real = "quieta", 0
			self:flash()
			self.on.freeze(self.plan, self.near)
		end
	elseif self.phase == "quieta" then
		if self.real >= (self.near and Photo.Close or 0) then
			self.phase, self.real = "dicho", 0
			self:times()
			self.on.tell(self.plan)
		end
	elseif self.phase == "dicho" then
		if self.real >= Photo.Hold - 0.15 and not self.ended then
			self.ended = true
			self.on.cut()
		end
		if self.real >= Photo.Hold then self:over() end
	end
end

function Finish:over()
	self:clear()
	self.on.stop()
end

-- everybody where they were at that moment
function Finish:pose(t)
	for _, r in ipairs(self.plan.order) do
		local ghost = r.ghost
		local i, part = Photo.find(r.list, t - r.shift)
		if not (ghost and i) then continue end
		local a = r.list[i]
		local b = r.list[i + 1] or a
		local k = math.min(part, 1)
		local cf = a.cf:Lerp(b.cf, k)
		if part > 1 then cf += (b.cf.Position - a.cf.Position) * (part - 1) end
		ghost.chassis.CFrame = cf
		for n, joint in pairs(ghost.joints) do
			if a[n] and b[n] then joint.Transform = a[n]:Lerp(b[n], k) end
		end
	end
end

---------------------------------------------------------------------
-- The picture
---------------------------------------------------------------------
-- out of sight for a moment (only on this phone); `above`: only what is higher than this
local function conceal(list, root, above)
	for _, d in ipairs(root:GetDescendants()) do
		if above then
			local part = d:IsA("BasePart") and d or d:FindFirstAncestorWhichIsA("BasePart")
			if not part or part.Position.Y < above then continue end
		end
		if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			table.insert(list, { d, "LocalTransparencyModifier", d.LocalTransparencyModifier })
			d.LocalTransparencyModifier = 1
		elseif d:IsA("LayerCollector") then
			table.insert(list, { d, "Enabled", d.Enabled })
			d.Enabled = false
		end
	end
end

function Finish:hide()
	local track = self.track
	self.actors = {}
	for _, r in ipairs(self.racers) do
		if r.model and r.model.Parent then conceal(self.hidden, r.model) end
		for _, character in ipairs(r.ghost and r.ghost.people or {}) do
			if character.Parent then
				table.insert(self.actors, character)
				local from = #self.hidden
				conceal(self.hidden, character)
				-- (Roblox's own camera shows my character again by itself)
				for i = from + 1, #self.hidden do if self.hidden[i][2] == "LocalTransparencyModifier" then table.insert(self.people, self.hidden[i][1]) end end
			end
		end
	end
	for _, m in ipairs(track.over()) do conceal(self.hidden, m, track.floor + 4) end
	-- a parachute behind the line belongs to nobody
	local function chute(o) if o.Name == "Paracaidas" then conceal(self.hidden, o) end end
	for _, o in ipairs(Workspace:GetChildren()) do chute(o) end
	self.chutes = Workspace.ChildAdded:Connect(chute)
end
function Finish:show()
	if self.chutes then self.chutes:Disconnect() end
	for _, h in ipairs(self.hidden) do if h[1].Parent then h[1][h[2]] = h[3] end end
	-- whoever got out meanwhile: what the view over the handlebars or a low roof had hidden of them has to be there again
	for _, character in ipairs(self.actors or {}) do
		local humanoid = character.Parent and character:FindFirstChildOfClass("Humanoid")
		if humanoid and not humanoid.SeatPart then
			for _, d in ipairs(character:GetDescendants()) do if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end end
		end
	end
	self.hidden, self.people, self.actors, self.chutes = {}, {}, nil, nil
end

local function part(name, size, at, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, CFrame.new(at)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = parent
	return p
end

-- the name behind each tail
local function label(r)
	local at = Instance.new("Attachment")
	at.Name, at.Position = "Nombre", Vector3.new(0, 1, r.tail + 1)
	at.Parent = r.ghost.chassis
	local b = Instance.new("BillboardGui")
	b.Name, b.Adornee, b.AlwaysOnTop, b.LightInfluence = "Nombre", at, true, 0
	b.Size, b.SizeOffset, b.ResetOnSpawn = UDim2.fromOffset(160, 36), Vector2.new(0.5, 0), false
	local function line(name, y, size, color)
		local l = Instance.new("TextLabel")
		l.Name, l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3 = name, 1, Enum.Font.GothamBlack, size, color
		l.Position, l.Size, l.TextXAlignment = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, size + 3), Enum.TextXAlignment.Left
		l.TextStrokeTransparency, l.Text = 0.25, ""
		l.Parent = b
		return l
	end
	r.name1, r.name2 = line("Quien", 0, 16, r.me and GOLD or WHITE), line("Tiempo", 19, 14, WHITE)
	r.name1.Text = r.name
	b.Parent = at
end

function Finish:open()
	local track, box = self.track, self.on.box()
	local size = 0
	for _, r in ipairs(self.racers) do if r.ghost then size = math.max(size, r.reach + r.tail) end end
	local plan = box and Photo.plan(self.racers, track.long, math.clamp(Photo.room(box) - size, 20, FAR))
	if not plan then -- (nothing to look at: then the card comes right away)
		self.on.cut()
		return self:over()
	end
	self.plan, self.near, self.ended = plan, self.on.close(plan) == true, false
	self.lead = Photo.lead(plan.speed)
	-- from whom to whom, and how far back: the last tail that is in it
	local first, last, behind = math.huge, -math.huge, 1
	for _, r in ipairs(plan.order) do
		local z = r.list[Photo.find(r.list, plan.moment - r.shift)].cf.Position.Z
		first, last, behind = math.min(first, z), math.max(last, z), math.max(behind, r.gap + r.reach + r.tail)
	end
	local wide = last - first + 2 * track.side
	self.box, self.wide, self.middle, self.high = box, wide, (first + last) / 2, Photo.high(box, wide, behind)
	self:hide()
	local home = self:home()
	self.things = {}
	local laser = part("Raya", Vector3.new(0.35, 0.08, wide + 8), Vector3.new(track.line, track.floor + 0.07, self.middle), home)
	laser.Material, laser.Color = Enum.Material.Neon, Color3.fromRGB(255, 40, 36)
	self.laser = laser
	table.insert(self.things, laser)
	if Lighting.ClockTime < 6.6 or Lighting.ClockTime > 17.6 then
		-- at night somebody holds a light over it
		local lamp = part("Luz", Vector3.new(1, 1, 1), Vector3.new(track.line - track.way * 8, track.floor + 36, self.middle), home)
		lamp.Transparency = 1
		local l = Instance.new("SpotLight")
		l.Face, l.Angle, l.Range, l.Brightness, l.Shadows = Enum.NormalId.Bottom, 120, 60, 1.6, false
		l.Parent = lamp
		table.insert(self.things, lamp)
	end
	for _, r in ipairs(plan.order) do if r.ghost then label(r) end end
	self.phase, self.real, self.showing, self.closer = "lenta", 0, true, 0
	self:pose(plan.moment - self.lead)
	self.fov = Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView
	RunService:BindToRenderStep(Finish.Step, Enum.RenderPriority.Camera.Value + 2, function(dt) self:look(dt) end)
	self.on.open(plan)
end

-- over the line, always a little closer
function Finish:look(dt)
	local camera, track = Workspace.CurrentCamera, self.track
	if not (camera and self.showing) then return end
	self.closer += dt
	local high = self.high / (0.9 + 0.1 * math.min(1, self.closer / (Photo.Slow + 1)))
	local at = Vector3.new(track.line, track.floor + 1 + high, self.middle - track.look * Photo.away(self.box, self.wide, high))
	camera.CFrame = CFrame.lookAlong(at, Vector3.new(0, -math.cos(Photo.Tilt), track.look * math.sin(Photo.Tilt)))
	camera.FieldOfView = Photo.FOV
	for _, d in ipairs(self.people) do if d.LocalTransparencyModifier ~= 1 then d.LocalTransparencyModifier = 1 end end
end

-- the camera of the photo: everything white for a moment, under the letters and the chat
function Finish:flash()
	self.laser.Color = GOLD
	local root = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not root then return end
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.DisplayOrder, g.ResetOnSpawn = "FotoFlash", true, -5, false
	local f = Instance.new("Frame")
	f.Size, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = UDim2.fromScale(1, 1), WHITE, 0.1, 0
	f.Parent = g
	g.Parent = root
	TweenService:Create(f, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	task.delay(0.5, function() g:Destroy() end)
end

-- who was first, and when
function Finish:times()
	for _, r in ipairs(self.plan.order) do
		if r.name1 and r.at then
			r.name1.Text = r.place .. "°  " .. r.name
			r.name2.Text = self.on.clock(r.at - (r.later or 0))
		end
	end
end

-- back behind the wheel
function Finish:close()
	if not self.showing then return end
	self.showing = false
	RunService:UnbindFromRenderStep(Finish.Step)
	self:show()
	for _, o in ipairs(self.things or {}) do o:Destroy() end
	self.things = nil
	local camera = Workspace.CurrentCamera
	if camera and self.fov then camera.FieldOfView = self.fov end
end

function Finish:drop()
	local was = self.busy
	self:clear()
	if not was then return end
	self.on.cut()
	self.on.stop()
end

return Finish
