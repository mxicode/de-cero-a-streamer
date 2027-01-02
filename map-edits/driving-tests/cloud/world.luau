-- Plays the part of a player's device in a throwaway copy of the place: a made-up player with a real character, keys,
-- fingers and gamepad, and the frame loop. The game's own scripts run on top of it, unchanged except that a few
-- services come from here. Roblox's physics does not run in Luau Execution, so `World.step` moves each vehicle by the
-- force and torque the driving script asked for (plus gravity and a simple box against walls and ground).
local RS, SS, Players = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), game:GetService("Players")
local World = { log = {}, bodies = {}, clock = 0, frames = 0, cost = 0 }

local function Signal()
	local s = { list = {} }
	function s:Connect(f)
		table.insert(s.list, f)
		return { Disconnect = function() local i = table.find(s.list, f) if i then table.remove(s.list, i) end end }
	end
	function s:Fire(...) for _, f in ipairs(table.clone(s.list)) do f(...) end end
	return s
end
World.Signal = Signal

---------------------------------------------------------------------
-- a player
---------------------------------------------------------------------
local function character(name)
	local ok, ch = pcall(function() return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15) end)
	if not ok then error("no character: " .. tostring(ch)) end
	ch.Name = name
	for _, d in ch:GetDescendants() do if d:IsA("LuaSourceContainer") then d:Destroy() end end
	ch:PivotTo(CFrame.new(0, 200, 0))
	ch.Parent = workspace
	return ch
end
local function fakePlayer(name, id)
	local attributes, signals = {}, {}
	local gui = Instance.new("Folder") gui.Name = "Gui_" .. name gui.Parent = game:GetService("StarterGui")
	local scripts = Instance.new("Folder") scripts.Name = "Scripts_" .. name scripts.Parent = RS
	local pm = Instance.new("ModuleScript") pm.Name = "PlayerModule"
	pm.Source = "local t = { on = true } t.GetControls = function() return { Enable = function() t.on = true end, Disable = function() t.on = false end } end return t"
	pm.Parent = scripts
	local p = { UserId = id, Name = name, DisplayName = name, Parent = Players, CharacterAdded = Signal(), Character = character(name), PlayerGui = gui, PlayerScripts = scripts }
	p.walk = require(pm)
	function p:GetAttribute(n) return attributes[n] end
	function p:SetAttribute(n, v) if attributes[n] ~= v then attributes[n] = v if signals[n] then signals[n]:Fire() end end end
	function p:GetAttributeChangedSignal(n) signals[n] = signals[n] or Signal() return signals[n] end
	function p:WaitForChild(n) return ({ PlayerGui = gui, PlayerScripts = scripts })[n] end
	p.FindFirstChild = p.WaitForChild
	return p
end
World.fakePlayer = fakePlayer

---------------------------------------------------------------------
-- the services the scripts use
---------------------------------------------------------------------
local mockScript = Instance.new("ModuleScript")
mockScript.Name = "MOCK"
mockScript.Source = "return {}"
mockScript.Parent = RS
local MOCK = require(mockScript)
local me = fakePlayer("Tester", 777)
me:SetAttribute("Origin", "Mochis")
World.me, World.mock = me, MOCK
MOCK.Players = { LocalPlayer = me, list = { me }, PlayerRemoving = Signal(), PlayerAdded = Signal() }
function MOCK.Players:GetPlayers() return self.list end
function MOCK.Players:GetPlayerByUserId(id) for _, p in self.list do if p.UserId == id then return p end end return nil end
function MOCK.Players:GetPlayerFromCharacter(c) for _, p in self.list do if p.Character == c then return p end end return nil end
MOCK.keys = {}
function MOCK.now() return World.clock end
MOCK.UIS = { TouchEnabled = OPT.TOUCH == "1", GyroscopeEnabled = OPT.TOUCH == "1", MouseEnabled = OPT.TOUCH ~= "1", GamepadEnabled = false, MouseBehavior = Enum.MouseBehavior.Default,
	InputBegan = Signal(), InputEnded = Signal(), InputChanged = Signal(), TouchStarted = Signal(), TouchEnded = Signal() }
function MOCK.UIS:IsKeyDown(k) return MOCK.keys[k] == true end
function MOCK.UIS:GetFocusedTextBox() return nil end
function MOCK.UIS:GetDeviceGravity() return { Position = MOCK.gravity or Vector3.new(-9.81, 0, 0) } end -- held upright and level
function MOCK.UIS:GetGamepadState() return MOCK.pad or {} end
MOCK.Run = { PreSimulation = Signal(), PostSimulation = Signal(), Heartbeat = Signal(), RenderStepped = Signal(), Stepped = Signal() }
MOCK.drawing = {} -- what runs right before a picture is drawn, in the order of its priority
function MOCK.Run:BindToRenderStep(name, priority, f)
	self:UnbindFromRenderStep(name)
	table.insert(MOCK.drawing, { name = name, priority = priority, f = f })
	table.sort(MOCK.drawing, function(a, b) return a.priority < b.priority end)
end
function MOCK.Run:UnbindFromRenderStep(name)
	for i = #MOCK.drawing, 1, -1 do if MOCK.drawing[i].name == name then table.remove(MOCK.drawing, i) end end
end
MOCK.CAS = { bound = 0 }
function MOCK.CAS:BindActionAtPriority(name, f, touch, priority, ...) assert(type(f) == "function" and type(priority) == "number") self.bound += 1 end
function MOCK.CAS:UnbindAction() self.bound = 0 end
MOCK.Gui = { TouchControlsEnabled = true }
function MOCK.Gui:GetGuiInset() return Vector2.new(0, 36), Vector2.zero end
MOCK.view = Vector2.new(tonumber(string.match(OPT.VIEW or "", "^%d+")) or 800, tonumber(string.match(OPT.VIEW or "", "%d+$")) or 636) -- the whole screen (VIEW=874x402: an iPhone 16 Pro)
MOCK.sent = {}
MOCK.event = { OnClientEvent = Signal(), OnServerEvent = Signal() }
function MOCK.event:FireServer(...) table.insert(MOCK.sent, { ... }) self.OnServerEvent:Fire(me, ...) end
function MOCK.event:FireClient(p, kind, text) table.insert(World.log, kind .. ": " .. tostring(text)) if p == me then self.OnClientEvent:Fire(kind, text) end end
MOCK.relay = { OnServerEvent = Signal(), sent = 0 }
function MOCK.relay:FireClient(player, model, state) self.sent += 1 if player.viewer then player.viewer:Fire(model, state) end end
MOCK.state = { OnClientEvent = Signal(), OnServerEvent = Signal(), count = 0 }
function MOCK.state:FireServer(b) self.count += 1 self.last = b MOCK.relay.OnServerEvent:Fire(me, b) end

-- nothing a test does may touch what the game saved for real players
MOCK.saved, MOCK.writes = {}, 0
MOCK.Store = {}
function MOCK.Store:GetDataStore(name)
	local store = {}
	function store:GetAsync(k) return MOCK.saved[name .. "/" .. k] end
	function store:SetAsync(k, v) MOCK.writes += 1 MOCK.saved[name .. "/" .. k] = v end
	return store
end

local HEAD = 'local MOCK = require(game:GetService("ReplicatedStorage"):WaitForChild("MOCK")) '
local function prepare(text, extra)
	for from, to in { Players = "MOCK.Players", UserInputService = "MOCK.UIS", RunService = "MOCK.Run", ContextActionService = "MOCK.CAS", GuiService = "MOCK.Gui", DataStoreService = "MOCK.Store" } do
		text = string.gsub(text, 'game:GetService%("' .. from .. '"%)', to)
	end
	text = string.gsub(text, "os%.clock%(%)", "MOCK.now()") -- the test runs faster than real time
	for from, to in extra or {} do
		local a, b = string.find(text, from, 1, true)
		assert(a, "text not found: " .. from)
		text = string.sub(text, 1, a - 1) .. to .. string.sub(text, b + 1)
	end
	if string.sub(text, 1, 3) == "--!" then return text end
	return HEAD .. text
end
World.prepare = prepare

-- the shared modules, where the game has them
local shared = RS:FindFirstChild("Shared") or Instance.new("Folder")
shared.Name = "Shared" shared.Parent = RS
local published = shared:FindFirstChild("Vehicle")
if published then published:Destroy() end -- the place holds the modules it was saved with; the test is about the repo's
local vehicleFolder = Instance.new("Folder") vehicleFolder.Name = "Vehicle"
local folders = {} -- (Carrera: the horse races, Arranque: the drag races)
for path, text in SRC do
	local plain = string.match(path, "^src/shared/(%w+)%.luau$")
	if plain then
		local old = shared:FindFirstChild(plain)
		if old then old:Destroy() end
		local m = Instance.new("ModuleScript")
		m.Name, m.Source, m.Parent = plain, prepare(text), shared
	end
	local within, running = string.match(path, "^src/shared/(%w+)/(%w+)%.luau$")
	if running and within ~= "Vehicle" then
		if not folders[within] then folders[within] = Instance.new("Folder") folders[within].Name = within end
		local m = Instance.new("ModuleScript")
		if running == "Screen" then text = string.gsub(text, "camera%.ViewportSize", "MOCK.view") end -- (as for Camera below)
		m.Name, m.Source, m.Parent = running, prepare(text), folders[within]
	end
	local name = string.match(path, "^src/shared/Vehicle/(%w+)%.luau$")
	if name then
		local m = Instance.new("ModuleScript")
		m.Name = name
		if name == "Setup" then -- the relay between players, with a remote the test can fire
			m.Source = prepare(text, { ['Instance.new("UnreliableRemoteEvent")'] = "MOCK.relay", ['remote.Name = "VehicleState"\n'] = "\n", ['remote.Parent = ReplicatedStorage\n'] = "\n" })
		elseif name == "Camera" then -- (here the camera's own picture is 1 x 1; the interface is laid out on 800 x 600)
			m.Source = prepare(text, { ["= cam.ViewportSize"] = "= MOCK.view" })
		else m.Source = prepare(text) end
		m.Parent = vehicleFolder
	end
end
vehicleFolder.Parent = shared
for name, folder in folders do
	if shared:FindFirstChild(name) then shared[name]:Destroy() end
	folder.Parent = shared
end
World.Vehicle = vehicleFolder

-- runs a Script or LocalScript of the game as if it had just started
function World.run(path, parent, extra, tail)
	local m = Instance.new("ModuleScript")
	m.Name = "Run"
	m.Source = prepare(SRC[path], extra) .. "\n" .. (tail or "") .. "\nreturn true"
	m.Parent = parent
	local ok, err = pcall(require, m)
	if not ok then error(path .. ": " .. tostring(err)) end
	return m
end

---------------------------------------------------------------------
-- time and motion
---------------------------------------------------------------------
local camera = workspace.CurrentCamera
if not camera then camera = Instance.new("Camera") camera.Parent = workspace workspace.CurrentCamera = camera end
World.camera = camera

local bodyParams = RaycastParams.new()
bodyParams.RespectCanCollide, bodyParams.IgnoreWater = true, true
pcall(function() bodyParams.CollisionGroup = "Vehiculos" end)
function World.track(model)
	local chassis = model:FindFirstChild("Chassis")
	local b = { chassis = chassis, box = model:FindFirstChild("CuerpoColision"), hits = {}, supports = {} }
	if World.groups then b.group = model:GetAttribute("VehicleKey") == "Caballo" and "Caballos" or "Vehiculos" end -- (after ColisionVehiculos has run: plaza.luau)
	local folder = model:FindFirstChild("Suspension")
	for _, w in folder and folder:GetChildren() or {} do if w.Name == "Support" then table.insert(b.supports, w) end end
	World.bodies[model] = b
	return b
end
local G = Vector3.new(0, workspace.Gravity, 0)
World.walls = true

-- the shapes that touch things: the body box, the balls at the wheels (the hard stop of the suspension), and with
-- World.withChassis = true the chassis too (on slopes and ledges the car can rest on it)
local function touching(b, cf)
	local list = {}
	if World.withChassis and b.chassis.CanCollide then table.insert(list, { name = "chassis", cf = cf, box = b.chassis.Size }) end
	if b.box then table.insert(list, { name = "body", cf = cf * b.rest, box = b.box.Size }) end
	for _, w in b.supports do
		table.insert(list, { name = "ball", cf = cf * w.C0, ball = w.Part1.Size.X / 2 })
	end
	return list
end

local function move(model, b, dt)
	local chassis = b.chassis
	if not (chassis and chassis.Parent) then World.bodies[model] = nil return end
	if chassis.Anchored then return end
	local force, torque = chassis:FindFirstChild("DriveForce"), chassis:FindFirstChild("DriveTorque")
	if not force then return end -- parked: it stands on its supports
	local m = chassis.AssemblyMass
	local v, w = chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity
	local cf, com = chassis.CFrame, chassis.AssemblyCenterOfMass
	local skip = { model }
	for _, p in MOCK.Players.list do table.insert(skip, p.Character) end
	for other in World.bodies do table.insert(skip, other) end
	bodyParams.FilterDescendantsInstances = skip
	if b.group then bodyParams.CollisionGroup = b.group end
	-- like Roblox: the same push for the whole frame, in four small steps
	local h = dt / 4
	for _ = 1, 4 do
		v += (force.Force / m - G) * h
		w += chassis:TorqueToAngularAcceleration(torque.Torque, w) * h
		local out = Vector3.zero -- keeps the shapes from sinking in
		if World.walls then
			for _, s in touching(b, cf) do
				local r0 = s.cf.Position - com
				local travel = (v + w:Cross(r0)) * h
				local len = travel.Magnitude
				if len < 1e-4 then continue end
				local dir = travel / len
				-- start a little back, so a shape that already touches still finds the surface
				local back, reach = 0.15, len + 0.15 + 0.02
				local hit
				if s.box then hit = workspace:Blockcast(s.cf - dir * back, s.box, dir * reach, bodyParams)
				else hit = workspace:Spherecast(s.cf.Position - dir * back, s.ball, dir * reach, bodyParams) end
				if hit then
					local n = hit.Normal
					local r = hit.Position - com
					local vn = (v + w:Cross(r)):Dot(n)
					if vn < 0 then
						-- a push at the contact point, against the car's own weight and turning resistance
						local alpha = chassis:TorqueToAngularAcceleration(r:Cross(n) * m, Vector3.zero)
						local j = -vn / (1 + alpha:Cross(r):Dot(n))
						v += n * j
						w += alpha * j
						local deep = (len - (hit.Distance - back)) * -dir:Dot(n)
						if deep > 0 then out += n * math.max(0, math.min(deep, 0.5) - math.max(0, out:Dot(n))) end
						b.worst = math.max(b.worst or 0, j)
						local key = (s.ball and "ball:" or "") .. hit.Instance.Name
						b.hits[key] = (b.hits[key] or 0) + 1
						if World.onHit then World.onHit(model, b, hit, j, v, s) end
					end
				end
			end
		end
		local turn = w.Magnitude > 1e-6 and CFrame.fromAxisAngle(w.Unit, w.Magnitude * h) or CFrame.identity
		local com2 = com + v * h + out * 0.5
		cf = CFrame.new(com2) * turn * (cf - com)
		com = com2
	end
	chassis.CFrame = cf
	chassis.AssemblyLinearVelocity = v
	chassis.AssemblyAngularVelocity = w
end

World.move = move
function World.step(dt)
	World.clock += dt
	World.frames += 1
	local t = os.clock()
	MOCK.Run.PreSimulation:Fire(dt)
	World.cost += os.clock() - t
	for model, b in World.bodies do
		if not b.rest and b.box then b.rest = b.chassis.CFrame:ToObjectSpace(b.box.CFrame) end
		move(model, b, dt)
	end
	MOCK.Run.PostSimulation:Fire(dt)
	local t2 = os.clock()
	for _, d in table.clone(MOCK.drawing) do d.f(dt) end
	if World.eye then World.camera.CFrame = World.eye end -- (a test looks at something else)
	World.draw = (World.draw or 0) + os.clock() - t2
end

-- the ground under a point
function World.floor(x, z, from)
	local p = RaycastParams.new()
	p.RespectCanCollide, p.IgnoreWater = true, true
	local skip = {}
	for m in World.bodies do table.insert(skip, m) end
	for _, pl in MOCK.Players.list do table.insert(skip, pl.Character) end
	p.FilterDescendantsInstances = skip
	local r = workspace:Raycast(Vector3.new(x, from or World.top or 60, z), Vector3.new(0, -140, 0), p)
	return r and r.Position.Y or 0, r
end

-- Where things are. The numbers in the tests are those of the map until version 187. With the wide streets (edit 014, see
-- map-edits/014_wider_map) every place moved in one piece: World.at says where x, z of a place is on the map it runs on, so
-- the same test runs on both maps.
World.WIDE = workspace:FindFirstChild("Map") ~= nil and workspace.Map:GetAttribute("CallesAnchas") ~= nil
World.HIDDEN = World.WIDE and workspace.Map:GetAttribute("PistaEscondida") ~= nil -- the strip behind its rock (edit 015)
World.EAST = World.WIDE and workspace.Map:GetAttribute("ArranconesLargo") and 316 or 0 -- the strip ends this much further east since it is 800 long (edit 021)
World.LINE = World.EAST > 0 and 276 or 0 -- and its finish line this much
World.PLAZA = World.WIDE and workspace.Map:GetAttribute("PlazaMochis") ~= nil -- the plaza stands where the dunes were (edit 022): "dunes" are those by the river now
local MOVED = {
	strip = { 120, 76 }, dunes = World.PLAZA and { -410, -526 } or { 120, 76 }, cerro = { 0, 48 }, sierra = { 0, -64 }, speedway = { -60, 48 },
	jump = { -120, -13.2 }, burnout = { -120, 0 }, street = { 0, -16 },
}
function World.at(place, x, z)
	local m = assert(MOVED[place], place)
	if not World.WIDE then return x, z end
	return x + m[1], z + m[2]
end
local function all(place, pts) for _, p in pts do p[1], p[2] = World.at(place, p[1], p[2]) end return pts end

-- the drag strip as the server leaves it: without its sand, and with the wall behind its net
function World.strip()
	local text = SRC["src/place/ServerScriptService/ArranconesCarrera.server.luau"]
	-- (the sand: only up to version 204, since edit 021 the map has it right)
	local from = string.find(text, "\ndo\n", string.find(text, "-- The dunes were", 1, true) or string.find(text, "-- With nitro the fastest cars take off", 1, true), true)
	SRC.sand = string.sub(text, from, string.find(text, "\nlocal START_X", from, true) or string.find(text, "\n-- (somebody has to make it", from, true))
	World.run("sand", RS)
	task.wait(0.6)
end

-- a big empty floor high above the map
function World.slab()
	for x = -1, 1 do
		for z = -1, 1 do
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.Material = "PisoDePrueba", true, Enum.Material.Asphalt
			p.Size, p.Position = Vector3.new(2000, 10, 2000), Vector3.new(x * 2000, 395, z * 2000)
			p.Parent = workspace
		end
	end
	World.top = 440
end

function World.key(k, on) MOCK.keys[Enum.KeyCode[k]] = on or nil end
function World.tap(k)
	MOCK.UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard, UserInputState = Enum.UserInputState.Begin }, false)
end
function World.release() table.clear(MOCK.keys) end
-- getting out: the Humanoid does not step here and never lets go of the seat, so the player continues as a twin
-- standing where a character that just got up would be
function World.stand(player)
	local old = player.Character
	local seat = old:FindFirstChildOfClass("Humanoid").SeatPart
	local at = old:GetPivot()
	if seat then
		local w = seat:FindFirstChild("SeatWeld")
		if w then w:Destroy() end
	end
	player.Character = character(old.Name)
	player.Character:PivotTo(at + Vector3.new(0, 2, 0))
	old:Destroy()
end

-- drives the car you sit in along a list of points { x, z } with the gamepad. Calls watch(car, t) every frame.
function World.pad(steer, gas, brake, buttons)
	local x = math.abs(steer) < 0.004 and 0 or math.sign(steer) * (0.12 + 0.86 * math.min(1, math.abs(steer)) ^ (1 / 1.5))
	MOCK.UIS.GamepadEnabled = true
	MOCK.pad = {
		{ KeyCode = Enum.KeyCode.Thumbstick1, Position = Vector3.new(x, 0, 0), UserInputState = Enum.UserInputState.Change },
		{ KeyCode = Enum.KeyCode.ButtonR2, Position = Vector3.new(0, 0, gas), UserInputState = Enum.UserInputState.Change },
		{ KeyCode = Enum.KeyCode.ButtonL2, Position = Vector3.new(0, 0, brake), UserInputState = Enum.UserInputState.Change },
	}
	for _, b in buttons or {} do table.insert(MOCK.pad, { KeyCode = Enum.KeyCode[b], Position = Vector3.new(0, 0, 1), UserInputState = Enum.UserInputState.Begin }) end
end
function World.follow(client, route, dt, watch, limit)
	local pts, idx, t, off = route.pts, 2, 0, 0
	while t < (limit or 90) do
		local car = client.car()
		if not car then return "NO CAR", t, off end
		local cf = car.chassis.CFrame * car.rig.frame
		local pos, right, fwd = cf.Position, cf.RightVector, cf.LookVector
		local sp = car.chassis.AssemblyLinearVelocity.Magnitude
		local look = math.clamp(sp * 0.42, 10, 46)
		local target
		while true do
			local p, q = pts[idx - 1], pts[idx]
			local d = Vector3.new(q[1] - p[1], 0, q[2] - p[2])
			local L = d.Magnitude d /= L
			local rel = Vector3.new(pos.X - p[1], 0, pos.Z - p[2])
			local s = rel:Dot(d)
			if s > L - 2 and idx < #pts then idx += 1 continue end
			if s >= L - 2 and idx == #pts then return "ok", t, off end
			off = math.max(off, (rel - d * s).Magnitude)
			local s2, i2 = s + look, idx
			while s2 > L and i2 < #pts do
				s2 -= L i2 += 1
				p, q = pts[i2 - 1], pts[i2]
				d = Vector3.new(q[1] - p[1], 0, q[2] - p[2]) L = d.Magnitude d /= L
			end
			target = Vector3.new(p[1], 0, p[2]) + d * s2
			break
		end
		if route.stop and pos.X > route.stop then return "ok", t, off end
		local rel = target - Vector3.new(pos.X, 0, pos.Z)
		local err = math.atan2(rel:Dot(right), rel:Dot(fwd))
		-- slow down before corners
		local want = route.speed
		local brakeDist = sp * sp / (2 * 38) + 8
		local p, q = pts[idx - 1], pts[idx]
		local d0 = Vector3.new(q[1] - p[1], 0, q[2] - p[2]).Unit
		local s, i3 = Vector3.new(q[1] - pos.X, 0, q[2] - pos.Z).Magnitude, idx
		while s < brakeDist and i3 < #pts do
			local m, n = pts[i3], pts[i3 + 1]
			local d1 = Vector3.new(n[1] - m[1], 0, n[2] - m[2]).Unit
			if math.acos(math.clamp(d0:Dot(d1), -1, 1)) > 0.3 then want = math.min(want, route.corner) end
			s += Vector3.new(n[1] - m[1], 0, n[2] - m[2]).Magnitude
			d0 = d1 i3 += 1
		end
		if math.abs(err) > 0.12 then want = math.min(want, math.max(route.corner, sp * 0.96)) end
		local sim = car.sim
		local angle = math.atan(sim.wheelbase * 2 * math.sin(err) / look)
		local steer = math.clamp(angle / math.min(sim.maxSteer, math.atan(sim.wheelbase * sim.gripAccel / math.max(sp * sp, 1)) + 0.05), -1, 1)
		World.pad(steer, math.clamp((want - sp) * 0.25, 0, 1), math.clamp((sp - want - 1) * 0.12, 0, 1))
		World.step(dt)
		t += dt
		if watch then watch(car, t) end
	end
	return "STUCK", t, off
end
local function arc(cx, cz, r, a0, a1, n)
	local t = {}
	for i = 0, n do local a = math.rad(a0 + (a1 - a0) * i / n) table.insert(t, { cx + r * math.cos(a), cz + r * math.sin(a) }) end
	return t
end
local function join(...) local t = {} for _, l in { ... } do for _, p in l do table.insert(t, p) end end return t end
World.ROUTES = {
	McAllen = { speed = 48, corner = 24, pts = World.WIDE
		and { { -230, -24 }, { -474, -24 }, { -496, -48 }, { -496, -180 }, { -522, -208 }, { -650, -208 }, { -684, -180 }, { -684, -10 }, { -650, 24 }, { -240, 24 } }
		or { { -230, -8 }, { -430, -8 }, { -444, -20 }, { -444, -138 }, { -456, -156 }, { -560, -156 }, { -576, -140 }, { -576, -16 }, { -560, 8 }, { -240, 8 } } },
	Mochis = { speed = 48, corner = 24, pts = World.WIDE
		and { { 285, 24 }, { 500, 24 }, { 524, 0 }, { 524, -150 }, { 540, -180 }, { 630, -180 }, { 656, -160 }, { 656, -40 }, { 630, -24 }, { 295, -24 } }
		or { { 240, 8 }, { 430, 8 }, { 456, -10 }, { 456, -138 }, { 470, -156 }, { 556, -156 }, { 576, -140 }, { 576, -24 }, { 560, -8 }, { 250, -8 } } },
	Oval = { speed = 200, corner = 70, pts = all("speedway", join({ { -740, 191 }, { -560, 191 } }, arc(-548, 398, 207, -90, 90, 14), { { -560, 605 }, { -740, 605 } }, arc(-758, 398, 207, 90, 270, 14), { { -650, 191 } })) },
	Strip = { speed = 300, corner = 300, pts = all("strip", { { 328, 389 }, { 600, 389 }, { 1010 + World.LINE, 389 } }), stop = (World.at("strip", 868, 0)) + World.LINE },
	Return = World.HIDDEN and { speed = 90, corner = 22, pts = { { 1100 + World.EAST, 472 }, { 1132 + World.EAST, 470 }, { 1148 + World.EAST, 456 }, { 1151 + World.EAST, 426 }, { 1144 + World.EAST, 409 }, { 1126 + World.EAST, 403 }, { 560, 403 }, { 480, 435 }, { 452, 435 }, { 434, 442 }, { 428, 458 }, { 434, 474 }, { 454, 479 } } }
		or { speed = 90, corner = 22, pts = all("strip", { { 980, 396 }, { 1012, 394 }, { 1028, 380 }, { 1031, 350 }, { 1024, 333 }, { 1006, 327 }, { 332, 327 }, { 312, 331 }, { 305, 344 }, { 305, 360 }, { 314, 372 }, { 334, 375 } }) }, -- (a sign's post stands at 1020, 349)
	Jump = { speed = 60, corner = 60, pts = all("jump", { { -1063, -150 }, { -1063, -227 }, { -1063, -275 }, { -1063, -360 } }) },
	BigRamp = { speed = 200, corner = 200, pts = all("strip", { { 805, 120 }, { 805, 274 }, { 805, 491 }, { 805, 640 } }) },
	Motocross = { speed = 62, corner = 62, pts = all("speedway", { { -800, 510 }, { -760, 510 }, { -700, 510 }, { -600, 510 }, { -545, 510 } }) },
}

-- a vehicle, made the way the game makes it. kind = dealer model name, "Moto", "Caballo" or "Renta_<kind>"
local serverStarted
function World.server()
	if serverStarted then return end
	serverStarted = true
	World.run("src/place/ServerScriptService/vehicleServer.server.luau", game:GetService("ServerScriptService"), {
		['local event = ReplicatedStorage:FindFirstChild("VehicleEvent")'] = "local event = MOCK.event",
		['m:SetAttribute("IsRentalDisplay", nil)'] = 'm:SetAttribute("IsRentalDisplay", nil) MOCK.spawned = m',
		['	Setup.prepare(m)\n	pcall(function() chassis:SetNetworkOwner(player) end)\n	mopeds[player] = m\n	player:SetAttribute(need.has, true)\n\n	-- clean up'] = '	Setup.prepare(m) MOCK.spawned = m\n	pcall(function() chassis:SetNetworkOwner(player) end)\n	mopeds[player] = m\n	player:SetAttribute(need.has, true)\n\n	-- clean up',
	}, "MOCK.server = { spawnFor = spawnFor, rentFor = rentFor, despawn = despawn, lastSpawn = lastSpawn, give = handOut and function(p, at) return handOut(p, NEEDS.caballo, at, true) end, hand = handOut and function(p, at) return handOut(p, NEEDS.moto, at, true) end }")
end
function World.make(kind, x, z, yaw)
	local model
	local gy = World.floor(x, z)
	local spot = CFrame.new(x, gy, z) * CFrame.Angles(0, yaw or 0, 0)
	World.server()
	MOCK.spawned = nil
	if kind == "Moto" or kind == "Caballo" or string.sub(kind, 1, 6) == "Renta_" then
		table.clear(MOCK.server.lastSpawn)
		if kind == "Moto" or kind == "Caballo" then
			me.Character:PivotTo(spot * CFrame.new(-4, 3, 0))
			MOCK.server.spawnFor(me, kind == "Moto" and "moto" or "caballo")
		else
			MOCK.server.rentFor(me, string.sub(kind, 7))
		end
		model = MOCK.spawned
		if not model then error(kind .. " was not made: " .. tostring(World.log[#World.log])) end
	else
		model = SS.Vehicles[kind]:Clone()
		for _, d in model:GetDescendants() do if d:IsA("LuaSourceContainer") then d:Destroy() end end
		model:SetAttribute("OwnerUserId", me.UserId)
		model:PivotTo(CFrame.new(0, 500, 0))
		local chassis = model.Chassis
		local rel = chassis.CFrame:ToObjectSpace(model:GetPivot())
		model:PivotTo(spot * CFrame.new(0, model:GetAttribute("RideHeight") + 0.3, 0) * rel)
		model.Parent = workspace
		World.run("src/place/ServerStorage/Vehicles/Toro/TrucaControl.server.luau", model)
	end
	World.track(model)
	-- put it exactly where the test wants it (next to a hill the server looks for a better place: cloud/spawn.luau)
	if string.sub(kind, 1, 6) == "Renta_" then
		model.Chassis.CFrame = spot * CFrame.new(0, model:GetAttribute("RideHeight") + 0.4, 0)
	elseif kind == "Moto" or kind == "Caballo" then
		model.Chassis.CFrame = spot * CFrame.new(0, 1.6, 0)
	end
	return model
end
function World.sit(model, player)
	player = player or me
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	if hum.SeatPart == model.Seat then return true end -- (the server puts you on a new one by itself, a moment later)
	if hum.SeatPart then
		World.stand(player)
		hum = player.Character:FindFirstChildOfClass("Humanoid")
	end
	model.Seat:Sit(hum)
	return hum.SeatPart == model.Seat
end
function World.client()
	World.run("src/place/StarterPlayer/StarterPlayerScripts/vehicle client.client.luau", RS, {
		['ReplicatedStorage:WaitForChild("VehicleEvent")'] = "MOCK.event",
		['ReplicatedStorage:WaitForChild("VehicleState", 60)'] = "MOCK.state",
		["math.random() < 0.25 * bottle.burnt"] = "(MOCK.luck or math.random)() < 0.25 * bottle.burnt", -- a test can have Chuy's nitro overheat the engine, or never
	}, "MOCK.client = { car = function() return car end, fx = function() return fx end, chute = function() return chute end, box = function() return box end, driving = function() return driving end, cam = cam, controls = controls, dash = dash, others = others, screen = screen, options = options, haptics = haptics, toast = toastLabel, getOff = getOff, park = park, bottle = function() return bottle end, horse = function() return horse end, trickText = trickText }")
	return MOCK.client
end

---------------------------------------------------------------------
-- races (strip.luau, races.luau)
---------------------------------------------------------------------
-- somebody who runs by the rules of src/shared/Carrera/Pace: gas o.react seconds after the start, a new press whenever the marks meet
-- (o.off seconds late; o.press = false: only holds the gas), the nitro once when it is worth it (o.nitro = false: never; o.blue = true:
-- on the first blue mark instead of the gas, as the game tells everybody).
-- Call it in every frame with the seconds since the start (nil before) -> gas, nitro
function World.racer(o)
	local Lead = require(RS.Shared.Vehicle.Lead)
	local went, done = false, false
	local function press() MOCK.UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode.ButtonR2, Position = Vector3.zero, UserInputType = Enum.UserInputType.Gamepad1, UserInputState = Enum.UserInputState.Begin }, true) end
	return function(t)
		if not t then went, done = false, false return 0, false end
		if t < (o.react or 0.1) then return 0, false end
		if not went then
			went = true
			press()
			return 1, false
		end
		local call = Lead.race
		if not call then return 1, false end
		local due = call.due ~= nil and call.due <= 1 / 120 - (o.off or 0)
		if o.blue and call.blue then
			done = due
			return 1, due
		end
		if o.press ~= false and due and not done then done = true press() elseif not call.due or call.due > 0.1 then done = false end
		return 1, not o.blue and o.nitro ~= false and call.nitro == true
	end
end
-- the stream on this phone, as far as the races talk to it: what it was told to say, and when a clip had to end
function World.stream()
	local gui = me:WaitForChild("PlayerGui")
	local hud = Instance.new("ScreenGui")
	hud.Name = "StreamHUD"
	local s = { said = {}, cuts = 0 }
	for _, name in { "Dice", "Corta" } do local b = Instance.new("BindableEvent") b.Name, b.Parent = name, hud end
	hud.Dice.Event:Connect(function(kind) table.insert(s.said, kind) end)
	hud.Corta.Event:Connect(function() s.cuts += 1 end)
	hud.Parent = gui
	return s
end
-- looks at the photo finish from the sky (Carrera/Finish) while a race goes on. sky.each() in every frame, sky.check(check) after it
function World.sky(finish, line, way)
	local sky = { cost = {}, phases = {}, at = {}, notes = {} }
	local function note(ok, text) table.insert(sky.notes, { ok, text }) end
	local function f(x) return string.format("%.2f", x) end
	local make = finish.make
	finish.make = function(self, r)
		local t = os.clock()
		make(self, r)
		if r.ghost then table.insert(sky.cost, string.format("%s %.1f ms (%d parts, %d joints)", r.name, (os.clock() - t) * 1000, #r.ghost.model:GetDescendants(), #r.ghost.real)) end
	end
	local function pieces(list, root)
		for _, d in root:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then table.insert(list, d) end end
	end
	local seen = {} -- everything that gets hidden, and how it was before
	function sky.start()
		table.clear(sky.phases) table.clear(sky.at) table.clear(sky.notes) table.clear(sky.cost) table.clear(seen)
		sky.names, sky.over = nil, nil
	end
	function sky.each()
		local phase = finish.phase or "-"
		if sky.phases[#sky.phases] ~= phase then
			table.insert(sky.phases, phase)
			sky.at[phase] = World.clock
			if phase == "maneja" then
				local list = {}
				for _, r in finish.racers do
					note(r.ghost ~= nil, "a copy of " .. r.name)
					if not r.ghost then continue end
					pieces(list, r.model)
					for _, c in r.ghost.people do pieces(list, c) end
					local all, loose, real = 0, 0, {}
					for _, d in r.ghost.model:GetDescendants() do if d:IsA("BasePart") then all += 1 if d ~= r.ghost.chassis and d.AssemblyRootPart ~= r.ghost.chassis.AssemblyRootPart then loose += 1 end end end
					for _, root in { r.model, table.unpack(r.ghost.people) } do for _, d in root:GetDescendants() do if d:IsA("BasePart") then table.insert(real, d) end end end
					note(all == #real and loose == 0, string.format("%s: %d parts like the real one's %d, %d of them loose", r.name, all, #real, loose))
				end
				for _, m in finish.track.over() do pieces(list, m) end
				for _, d in list do seen[d] = d.LocalTransparencyModifier end
			elseif phase == "lenta" then
				sky.opened = true
				local shown, hidden = 0, 0
				for d in seen do
					local part = d:IsA("BasePart") and d or d:FindFirstAncestorWhichIsA("BasePart")
					local above = false
					for _, m in finish.track.over() do if d:IsDescendantOf(m) and part.Position.Y < finish.track.floor + 4 then above = true end end
					if not above then if d.LocalTransparencyModifier < 1 then shown += 1 else hidden += 1 end end
				end
				note(shown == 0 and hidden > 20, hidden .. " parts of the real ones out of sight, " .. shown .. " still there")
			elseif phase == "dicho" then
				-- where everybody is in the picture
				local box, cam = finish.box, World.camera
				local k = box.H / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
				note(math.abs(cam.FieldOfView - 50) < 0.01 and math.abs(cam.CFrame.Position.X - line) < 0.01, "from right over the line, " .. f(cam.CFrame.Position.Y) .. " up")
				local names = {}
				for _, r in finish.plan.order do
					local nose = (r.ghost.chassis.Position.X - line) * way + r.reach
					note(math.abs(nose + r.gap) < 0.35, string.format("%s: nose %s studs from the line, its time says %s", r.name, f(nose), f(-r.gap)))
					local low, high, right = math.huge, -math.huge, -math.huge
					for _, d in r.ghost.model:GetDescendants() do
						if d:IsA("BasePart") and d.Transparency < 0.95 and d.LocalTransparencyModifier < 0.95 then
							local p = cam.CFrame:PointToObjectSpace(d.Position)
							local x, y = box.W / 2 + p.X / -p.Z * k, box.H / 2 - p.Y / -p.Z * k
							low, high, right = math.min(low, y), math.max(high, y), math.max(right, x)
						end
					end
					note(low > box.top - 4 and high < box.bottom + 4 and right < box.W, string.format("%s is drawn from %d to %d, as far as %d to the right (free: %d to %d, %d)", r.name, low, high, right, box.top, box.bottom, box.right))
					table.insert(names, r.name1.Text .. " " .. r.name2.Text)
				end
				sky.names = table.concat(names, " | ")
			elseif phase == "-" and sky.opened then
				sky.opened = false
				local off, folder = 0, workspace:FindFirstChild("FotoFinish")
				for d, was in seen do if d.Parent and math.abs(d.LocalTransparencyModifier - was) > 0.01 then off += 1 end end
				note(off == 0, off .. " parts of the real ones look different than before")
				note(folder == nil or #folder:GetChildren() == 0, "nothing of the picture is left over")
			end
		end
	end
	function sky.check(check)
		local out = {}
		for i, p in sky.phases do
			local after = sky.phases[i + 1]
			if p ~= "-" and after then table.insert(out, p .. " " .. f(sky.at[after] - sky.at[p]) .. " s") end
		end
		print("   the photo finish: " .. table.concat(out, ", ") .. " | copies: " .. table.concat(sky.cost, ", "))
		if sky.names then print("   on the picture: " .. sky.names) end
		for _, n in sky.notes do check(n[1], n[2]) end
		check(sky.names ~= nil, "there was a picture")
	end
	return sky
end

---------------------------------------------------------------------
-- the stream: the server's own code watches the player (Streaming), what it would pay or say goes in a list.
--   local crowd = World.crowd()   crowd.fresh() starts over; crowd.eyes() once per frame; crowd.events() what happened, as text
---------------------------------------------------------------------
function World.crowd()
	local text = SRC["src/place/ServerScriptService/Streaming.server.luau"]
	local function cut(from, to)
		local a = assert(string.find(text, from, 1, true), from)
		local b = assert(string.find(text, to, a, true), to)
		return string.sub(text, a, b - 1)
	end
	MOCK.log = {}
	SRC.watcher = table.concat({
		"local CollectionService = game:GetService('CollectionService') local NOW = 0 local L = MOCK.log",
		cut("local CONFIG = {", "\n}\n") .. "\n}",
		"local Goods = nil " .. cut("local function gear(", "\nend\n") .. "\nend", -- (no streaming gear from Cell Connect)
		"local function hype(p, n, share, rep) table.insert(L, { 'hype', n * (rep or 1) }) return 1 end",
		"local function send(p, kind, d) table.insert(L, { kind, d and d.aire, d }) end",
		"local function donate(p, n, why) table.insert(L, { 'pays', math.floor(n), why }) return n end",
		cut("local function zoneFactor", "\n-----"), cut("local function zoneAt", "\n-----"), cut(string.find(text, "local function isHorse(", 1, true) and "local function isHorse(" or "local rayParams = RaycastParams.new()", "\n-----"),
		"MOCK.watch = { jumps = watchJumps, rest = watch, tick = function(t) NOW = t end }",
	}, "\n")
	World.run("watcher", RS)
	local W, crowd, n = MOCK.watch, {}, 0
	function crowd.fresh()
		crowd.state = { viewers = 10, hype = 0, enMision = false, zonas = {}, tel = 1, equipo = {}, air = nil, idle = 0, lastSpeed = 0, donut = 0, topSpeedPaid = {}, seguidores = 100, caballito = 0 }
		table.clear(MOCK.log)
	end
	function crowd.eyes()
		n += 1
		if n % 3 == 0 then W.jumps(me, crowd.state) end
		if n % 15 == 0 then W.tick(World.clock) W.rest(me, crowd.state, 0.25) end
	end
	function crowd.events()
		local out = {}
		for _, e in MOCK.log do
			if e[1] == "salto" then table.insert(out, "JUMP " .. tostring(e[2]) .. " s")
			elseif e[1] == "mortal" then table.insert(out, string.format("FLIP x%d %s s", e[3].vueltas, tostring(e[2])))
			elseif e[1] == "caballito" then table.insert(out, string.format("WHEELIE %s s%s", tostring(e[3].tiempo), e[3].record and " (record)" or ""))
			elseif e[1] == "nitro" then table.insert(out, "NITRO " .. tostring(e[3].nivel) .. (e[3].moto and " (moto)" or ""))
			elseif e[1] == "pays" then table.insert(out, "$" .. e[2] .. " (" .. e[3] .. ")")
			elseif e[1] ~= "hype" and e[1] ~= "grabar" then table.insert(out, e[1]) end
		end
		return #out > 0 and table.concat(out, ", ") or "nothing"
	end
	crowd.fresh()
	return crowd
end
