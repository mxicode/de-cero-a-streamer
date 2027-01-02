-- Sets up a made-up phone (or tablet, or PC) and runs the game's real interface scripts on it: `vehicle client` with the
-- driving screen (the car itself is a stand-in), the stream panel with its chat and clips, the menu, the car picker.
local serde = require("@lune/serde")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Gui = require("./gui")
local Vector2, Vector3, Enum = roblox.Vector2, roblox.Vector3, roblox.Enum
local Signal = Gui.Signal
local Stage = {}
local CLIENT = "src/place/StarterPlayer/StarterPlayerScripts/"

-- W, H = the whole glass; the rest = what Roblox keeps free at each side (its top bar, the notch)
Stage.DEVICES = {
	{ name = "iphone16pro", W = 874, H = 402, left = 62, right = 62, top = 58 },
	{ name = "iphone16pro-portrait", W = 402, H = 874, left = 0, right = 0, top = 62 + 48 },
	{ name = "iphone-se", W = 667, H = 375, left = 0, right = 0, top = 58 },
	{ name = "iphone-se-portrait", W = 375, H = 667, left = 0, right = 0, top = 58 },
	{ name = "iphone-promax", W = 956, H = 440, left = 62, right = 62, top = 58 },
	{ name = "android-small", W = 640, H = 360, left = 24, right = 0, top = 58 },
	{ name = "android-small-portrait", W = 360, H = 640, left = 0, right = 0, top = 58 },
	{ name = "android-wide", W = 915, H = 412, left = 36, right = 0, top = 58 },
	{ name = "fold", W = 837, H = 697, left = 0, right = 0, top = 58 },
	{ name = "fold-portrait", W = 697, H = 837, left = 0, right = 0, top = 58 },
	{ name = "ipad", W = 1024, H = 768, left = 0, right = 0, top = 58 },
	{ name = "ipad-portrait", W = 768, H = 1024, left = 0, right = 0, top = 58 },
	{ name = "pc", W = 1280, H = 720, left = 0, right = 0, top = 58, mouse = true },
}
function Stage.device(name) for _, d in Stage.DEVICES do if d.name == name then return d end end error("no device " .. name) end

function Stage.new(root, device, opt)
	opt = opt or {}
	Gui.start(root)
	Gui.W, Gui.H, Gui.TOP = device.W - device.left - device.right, device.H - device.top, device.top
	Gui.LEFT, Gui.RIGHT = device.left, device.right
	Gui.clock, Gui.played, Gui.errors = 100, {}, {}
	local self = { device = device, Gui = Gui, sent = {}, prompts = {} }

	-- services
	local playerGui, scripts = Gui.make("Folder", "PlayerGui"), Gui.make("Folder", "PlayerScripts")
	local pm = Gui.make("ModuleScript", "PlayerModule") pm.Parent = scripts
	local player = Gui.make("Model", "Tester77")
	player.UserId, player.DisplayName = 777, "Tester77"
	player:SetAttribute("Origin", "McAllen")
	playerGui.Parent, scripts.Parent = player, player
	self.player, self.playerGui = player, playerGui
	local camera = Gui.make("Camera", "Camera")
	camera.ViewportSize = Vector2.new(device.W, device.H)
	self.camera = camera
	local workspace = Gui.make("Model", "Workspace")
	workspace.CurrentCamera, workspace.Spherecast, workspace.ChildAdded = camera, function() return nil end, Signal()
	self.workspace = workspace
	local RS = Gui.make("Folder", "ReplicatedStorage")
	local function remote(name)
		local r = Gui.make("RemoteEvent", name)
		r.OnClientEvent = Signal()
		r.FireServer = nil
		r.Parent = RS
		return r
	end
	local vehicleEvent, streamRemote = remote("VehicleEvent"), remote("StreamRemote")
	remote("FutbolRemote") remote("VehicleState")
	self.missionEvent = remote("MissionEvent")
	self.vehicleEvent, self.streamRemote = vehicleEvent, streamRemote
	local fire = function(_, ...) table.insert(self.sent, { ... }) end
	local UIS = { TouchEnabled = not device.mouse, MouseEnabled = device.mouse == true, KeyboardEnabled = device.mouse == true, GamepadEnabled = false, GyroscopeEnabled = not device.mouse, AccelerometerEnabled = not device.mouse,
		MouseBehavior = Enum.MouseBehavior.Default, InputBegan = Signal(), InputEnded = Signal(), InputChanged = Signal(), TouchStarted = Signal(), TouchEnded = Signal(), TouchMoved = Signal(), LastInputTypeChanged = Signal() }
	self.UIS, self.keys = UIS, {}
	function UIS.IsKeyDown(_, k) return self.keys[k] == true end
	function UIS.GetFocusedTextBox() return nil end
	function UIS.GetGamepadState() return self.pad or {} end
	function UIS.GetDeviceGravity() return { Position = self.gravity or Vector3.new(-9.81, 0, 0) } end
	-- clips: `self.capture` holds the running one
	local Capture = {}
	function Capture.StartVideoCaptureAsync(_, ready)
		if self.noCapture then return self.noCapture end
		if Gui.clock < (self.putAway or 0) then return Enum.VideoCaptureStartedResult.CapturingAlready end
		self.capture = { ready = ready, from = Gui.clock }
		return Enum.VideoCaptureStartedResult.Success
	end
	function Capture.StopVideoCapture()
		local c = self.capture
		if c then self.capture, self.putAway = nil, Gui.clock + 0.3 Gui.task.delay(0.3, c.ready, Enum.VideoCaptureResult.Success, { TimeLength = Gui.clock - c.from, LocalId = "clip" .. Gui.clock }) end
	end
	function Capture.PromptShareCapture(_, content, launch, yes, no) table.insert(self.prompts, { kind = "share", content = content, launch = launch, yes = yes, no = no }) end
	function Capture.PromptSaveCapturesToGallery(_, list, done) table.insert(self.prompts, { kind = "save", list = list, done = done }) end
	Capture.UserCaptureSaved = Signal()
	self.success = Enum.VideoCaptureResult.Success
	local tags = {}
	local Collection = {
		AddTag = function(_, o, t) tags[t] = tags[t] or {} table.insert(tags[t], o) end,
		HasTag = function(_, o, t) return tags[t] ~= nil and table.find(tags[t], o) ~= nil end,
		GetTagged = function(_, t) return table.clone(tags[t] or {}) end,
		GetInstanceAddedSignal = function() return Signal() end, GetInstanceRemovedSignal = function() return Signal() end,
	}
	local drawn = {}
	local services = {
		Players = setmetatable({ LocalPlayer = player, PlayerAdded = Signal(), PlayerRemoving = Signal() }, { __index = { GetPlayers = function() return { player } end } }),
		Workspace = workspace, ReplicatedStorage = RS, UserInputService = UIS, CaptureService = Capture, CollectionService = Collection,
		TweenService = { Create = function(_, o, info, goals) return { Play = function() for k, v in goals do o[k] = v end end, Cancel = function() end, Pause = function() end } end },
		RunService = { PreSimulation = Gui.frame, PostSimulation = Gui.frame, Heartbeat = Gui.frame, RenderStepped = Gui.frame,
			BindToRenderStep = function(_, name, _, f) drawn[name] = Gui.frame:Connect(f) end, UnbindFromRenderStep = function(_, name) drawn[name].Disconnect() drawn[name] = nil end },
		Lighting = { ClockTime = 14 },
		PolicyService = { GetPolicyInfoForPlayerAsync = function() return { IsContentSharingAllowed = self.mayShare ~= false } end },
		GuiService = { TouchControlsEnabled = true, MenuIsOpen = false, GetGuiInset = function() return Vector2.new(0, device.top), Vector2.zero end },
		ContextActionService = { BindActionAtPriority = function() end, UnbindAction = function() end },
		LocalizationService = { SystemLocaleId = opt.language or "es-mx", RobloxLocaleId = opt.language or "es-es" },
		HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, v) return serde.decode("json", v) end },
		Debris = { AddItem = function() end },
		MarketplaceService = { GetProductInfo = function() return { PriceInRobux = 99 } end, PromptGamePassPurchase = function() end, PromptProductPurchase = function() end },
	}
	local game = { GetService = function(_, n) return services[n] or error("no service " .. n) end }
	self.services, self.game = services, game

	-- modules: ReplicatedStorage.Shared, as in the game
	local files, loaded = {}, {}
	local shared = Gui.make("Folder", "Shared") shared.Parent = RS
	local function addFolder(dir, into)
		for _, name in fs.readDir(root .. "/" .. dir) do
			local full = dir .. "/" .. name
			if fs.isDir(root .. "/" .. full) then
				local f = Gui.make("Folder", name) f.Parent = into
				addFolder(full, f)
			elseif string.find(name, "%.luau$") then
				local m = Gui.make("ModuleScript", (string.gsub(name, "%.luau$", ""))) m.Parent = into
				files[m] = full
				Gui.read(full)
			end
		end
	end
	addFolder("src/shared", shared)
	for _, name in fs.readDir(root .. "/" .. CLIENT) do if string.find(name, "%.client%.luau$") then Gui.read(CLIENT .. name) end end
	local env
	local function run(path, script, tail)
		local e = table.clone(env)
		e.script = script
		return Gui.source(path, e, tail)
	end
	env = Gui.env({ game = game, workspace = workspace })
	env.require = function(m)
		if m == pm then return { GetControls = function() return { Enable = function() self.walking = true end, Disable = function() self.walking = false end } end } end
		if loaded[m] == nil then loaded[m] = Stage.standIn[m.Name] and Stage.standIn[m.Name](self) or run(assert(files[m], "not a module: " .. tostring(m)), m)() end
		return loaded[m]
	end
	vehicleEvent.FireServer, streamRemote.FireServer = fire, fire
	self.shared, self.require = shared, env.require
	function self.real(m) return run(files[m], m)() end -- a module itself, where the game gets a stand-in
	-- starts a LocalScript; `tail` = extra code at its end, what it returns comes back
	function self.script(path, tail)
		local got
		local f = run(path, Gui.make("ModuleScript", "script"), tail)
		Gui.spawn(function() got = table.pack(f()) end)
		if got then return table.unpack(got, 1, got.n) end
		return nil
	end
	return self
end

---------------------------------------------------------------------
-- Stand-ins for the modules that need the real world: the car, its camera, sounds and the other players' vehicles
---------------------------------------------------------------------
local nothing = function() end
Stage.standIn = {
	Drive = function(self) return { new = function(model)
		local wheels = {}
		for i = 1, 4 do
			wheels[i] = { front = i < 3, angle = 0, omega = 0, radius = 1.4, contact = true, surfaceName = "asphalt", slipSpeed = 0, width = 1, s = 0.4, travel = 1, spin = 0, contactPos = Vector3.zero, contactNormal = vector.create(0, 1, 0), y = 0, bump = 0 }
		end
		local car = { model = model, spec = model.spec, crash = 0, twisted = 0, rig = { alive = function() return true end, wheels = { { modelY = 0 }, { modelY = 0 }, { modelY = 0 }, { modelY = 0 } } },
			chassis = model.Chassis,
			sim = { wheels = wheels, speed = 0, forward = 0, engine = 900, redline = 6500, throttle = 0, brake = 0, gear = 1, shifted = 0, grounded = 4, airTime = 0, latAcc = 0, longAcc = 0, right = vector.create(1, 0, 0), up = vector.create(0, 1, 0), back = vector.create(0, 0, 1),
				climb = { steep = 0, n = Vector3.new(0, 1, 0) }, trick = { mode = nil, mix = 0, flips = 0 }, leap = { count = 0 }, pilot = { mix = 0 }, nitro = 0, extra = 1,
				revs = function(sim) return sim.engine / sim.redline end } }
		for k, v in self.state or {} do car.sim[k] = v end
		function car.frame(c, _, input) c.input = input return true end
		function car.rescue(c, why) table.insert(self.did, "rescue " .. why) end
		function car.done() return true end
		car.resume, car.close, car.leave, car.help = nothing, nothing, nothing, nothing
		self.car = car
		return car
	end } end,
	Camera = function(self) return { new = function() return {
		next = function() table.insert(self.did, "camera") return "Lejos" end, start = nothing, stop = nothing, hit = nothing,
		update = function(_, _, _, look) self.look.yaw += look.yaw self.look.pitch += look.pitch self.look.zoom += look.zoom end,
	} end } end,
	Effects = function() return { fetch = nothing, new = function() return { update = nothing, crash = nothing, land = nothing, destroy = nothing, loaded = function() return 12, 12 end } end } end,
	Others = function() return { new = function() return { listen = nothing, update = nothing, adopt = nothing, horseOf = nothing, send = nothing } end } end,
	Ground = function() return { ray = function() return nil end, riding = nothing } end,
	Rider = function() return { new = function() return nil end } end,
	Cabin = function() return { new = function() return nil end } end,
	-- (the photo finish is the real one, only nobody in it has a body)
	Finish = function(self)
		local F = self.real(self.shared.Carrera.Finish)
		function F.copy(_, chassis)
			local whole, c = Gui.make("Model", "Copia"), Gui.make("Part", "Chassis")
			c.CFrame, c.Parent = chassis.CFrame, whole
			return { model = whole, chassis = c, joints = {}, real = {}, people = {} }
		end
		return F
	end,
	Horse = function(self) return { Names = self.real(self.shared.Vehicle.Horse).Names, new = function()
		return { gait = 1, landed = {}, steps = {}, ground = function() return 0 end, alive = function() return true end,
			pose = function(h, _, how) self.posed, h.gait = table.clone(how), how.speed < 7 and 1 or how.speed < 17 and 2 or how.speed < 36 and 3 or 4 end,
			rider = function(_, how) return how end }
	end } end,
}

-- runs the real `vehicle client`; `opt.ride` = the vehicle to get on right away, `opt.state` = what its gauges say
function Stage:drive(opt)
	opt = opt or {}
	self.did, self.look, self.state = {}, { yaw = 0, pitch = 0, zoom = 0 }, opt.state
	local char = Gui.make("Model", "Tester77")
	self.humanoid = Gui.make("Humanoid", "Humanoid")
	self.humanoid.Health = 100
	self.humanoid.Parent = char
	self.player.Character, self.player.CharacterAdded = char, Signal()
	-- (the script's own Controls and Dash, for the tests)
	self.controls, self.dash, self.options, self.haptics = self.script(CLIENT .. "vehicle client.client.luau", "\nreturn controls, dash, options, haptics")
	self.screen = self.playerGui.DriveControls
	if opt.ride ~= false then self:getOn(opt.ride or "Raptor", opt.mods) end
	return self
end
function Stage:getOn(kind, mods)
	local Specs = self.require(self.shared.Vehicle.Specs)
	local model = Gui.make("Model", kind)
	model:SetAttribute("VehicleKey", kind)
	for k, v in mods or {} do model:SetAttribute(k, v) end
	model.spec = Specs.forVehicle(model:GetAttributes())
	local seat = Gui.make("Seat", "Seat")
	seat:SetAttribute("IsMoped", true)
	seat:SetAttribute("OwnerUserId", self.player.UserId)
	seat.Position, seat.AssemblyLinearVelocity = Vector3.zero, Vector3.zero
	local chassis = Gui.make("Part", "Chassis")
	chassis.AssemblyLinearVelocity, chassis.CFrame, chassis.Position, chassis.Size, chassis.ReceiveAge = Vector3.zero, roblox.CFrame.new(), Vector3.zero, Vector3.new(5, 1, 9), 0
	seat.Parent, chassis.Parent, model.Parent = model, model, self.workspace
	self.model = model
	self.humanoid.SeatPart = seat
	Gui.run(0.05)
end
function Stage:getOff() self.humanoid.SeatPart = nil Gui.run(0.05) end
-- where the player is and how fast: what comes up by itself waits until one stands still
function Stage:moves(speed)
	local root = self.player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		root = Gui.make("Part", "HumanoidRootPart")
		root.Position = Vector3.new(0, 500, 4000) -- (no place the chat knows)
		root.Parent = self.player.Character
	end
	root.AssemblyLinearVelocity = Vector3.new(speed or 0, 0, 0)
end
-- the other interface scripts of the game
function Stage:hud(...)
	for _, name in { ... } do self.script(CLIENT .. name .. ".client.luau") end
end
-- the shops with the game's own server scripts: the garage (what is sold, prices, buying) and the car menu.
--   opt = { shop = "Mochis" for Chuy's, cash, saved = what the player has: { [vehicle] = { lv = {}, ilv = {} } } }
function Stage:shops(opt)
	opt = opt or {}
	local RS, player = self.services.ReplicatedStorage, self.player
	self.cash = opt.cash or 100000
	local storage, cars, economy, counter = Gui.make("Folder", "ServerStorage"), Gui.make("Folder", "Vehicles"), Gui.make("Model", "Economia"), Gui.make("Part", "Caja")
	cars.Parent, economy.Parent = storage, storage
	for _, name in { "OldPickup", "MamalonaUsada", "Toro", "Pony", "Resortera", "RazerXP" } do Gui.make("Model", name).Parent = cars end
	function economy.Invoke(_, what, _, amount)
		if what == "get" then return self.cash end
		if self.cash < amount then return false end
		self.cash -= amount
		return true
	end
	counter.Position, counter.PromptGarage = Vector3.zero, nil
	Gui.make("Model", "PromptGarage").Parent = counter -- (so the script does not make its own)
	self.services.ServerStorage = storage
	self.services.DataStoreService = { GetDataStore = function() return { GetAsync = function() return opt.saved and { vehicles = opt.saved } or nil end, SetAsync = function(_, _, data) self.saved = data end } end }
	self.services.Players.GetPlayerByUserId = function(_, id) return id == player.UserId and player or nil end
	self.services.Players.GetPlayerFromCharacter = function(_, c) return c == player.Character and player or nil end
	self.game.BindToClose = nothing
	local remote, event = Gui.make("RemoteFunction", "GarageRemote"), Gui.make("RemoteEvent", "GarageEvent")
	remote.Parent, event.Parent = RS, RS
	remote.InvokeServer = function(_, ...) return remote.OnServerInvoke(player, ...) end
	event.OnClientEvent, self.vehicleEvent.OnServerEvent, player.Chatted = Signal(), Signal(), Signal()
	self.vehicleEvent.FireClient = function(_, _, ...) self.vehicleEvent.OnClientEvent:Fire(...) end
	if not player.Character then player.Character = Gui.make("Model", "Tester77") end
	local root = Gui.make("Part", "HumanoidRootPart")
	root.Position, root.Parent = Vector3.zero, player.Character
	local SERVER = "src/place/ServerScriptService/"
	Gui.read(SERVER .. "SpeedingVibesGarage.server.luau") Gui.read(SERVER .. "RaptorGratis.server.luau")
	-- (tail: what the tests look at, and the counter in front of the player)
	self.garage = self.script(SERVER .. "SpeedingVibesGarage.server.luau", "\nreturn { data = gdata, open = openShop, vehicles = VEHICLES, item = ITEM, price = price, pending = pending, apply = apply }")
	self.garage.names = {}
	for _, v in self.garage.vehicles do self.garage.names[v.key] = v.name end
	self.garage.open[player] = { shop = opt.shop or "McAllen", pos = Vector3.zero }
	self.carMenu = self.script(SERVER .. "RaptorGratis.server.luau", "\nreturn { choices = choices, open = openMenu }")
	self:hud("GarageUI", "CarPicker")
	function self.openGarage() event.OnClientEvent:Fire("open", opt.shop or "McAllen") Gui.run(0.05) return self.playerGui.GarageShop end
	function self.openCars() self.carMenu.open(player) Gui.run(0.05) return self.playerGui.CarPicker end
	return self
end

-- fingers (points on the screen)
function Stage:finger(x, y)
	local t = { Position = Vector3.new(x, y, 0), UserInputState = Enum.UserInputState.Begin, UserInputType = Enum.UserInputType.Touch }
	local b = Gui.buttonAt(self.playerGui, x, y)
	t.on = b
	self.UIS.TouchStarted:Fire(t, b ~= nil)
	if b then b.InputBegan:Fire(t) end
	return t
end
function Stage:move(t, x, y) t.Position, t.UserInputState = Vector3.new(x, y, 0), Enum.UserInputState.Change end
function Stage:lift(t)
	t.UserInputState = Enum.UserInputState.End
	self.UIS.TouchEnded:Fire(t, false)
	if t.on then
		t.on.InputEnded:Fire(t)
		if Gui.buttonAt(self.playerGui, t.Position.X, t.Position.Y) == t.on and t.on:IsA("GuiButton") then t.on.Activated:Fire(t, 1) end
	end
end
function Stage:tap(x, y) local t = self:finger(x, y) Gui.run(0.05) self:lift(t) Gui.run(0.05) return t.on end
function Stage:tapOn(o) local r = Gui.rect(o) return self:tap(r.x + r.w / 2, r.y + r.h / 2) end
-- CLIP: the big one next to the gas where it is there, or the one in the stream panel
function Stage:clipButton()
	local big = self.playerGui:FindFirstChild("StreamHUDClip")
	if big and big.Enabled then return big.ClipGrande.Look, true end
	return self.playerGui.StreamHUD:FindFirstChild("Clip", true), false
end
function Stage:tapClip() return self:tapOn((self:clipButton())) end

-- Roblox's own round buttons in the corner, and the iPhone's bar at the bottom, to see what is close to them
local function glass(d)
	local o = string.format('<div style="position:absolute;left:%dpx;top:12px;width:44px;height:44px;border-radius:22px;background:#fffffff0"></div><div style="position:absolute;left:%dpx;top:12px;width:140px;height:44px;border-radius:22px;background:#fffffff0"></div>', d.left + 16, d.left + 68)
	if string.find(d.name, "iphone16") or string.find(d.name, "promax") then
		local w = d.W > d.H and 225 or 140
		o ..= string.format('<div style="position:absolute;left:%dpx;top:%dpx;width:%dpx;height:5px;border-radius:3px;background:#fff;z-index:99"></div>', (d.W - w) / 2, d.H - 13, w)
	end
	return o
end
function Stage:picture(name, back)
	local d = self.device
	return { name = name or d.name, W = d.W, H = d.H, left = d.left, top = d.top, back = back, extra = glass(d), layers = Gui.screen(self.playerGui) }
end

-- a rival of the house without a body: only its chassis goes where it is moved
function Stage.body(self)
	local m, c = Gui.make("Model", "Rival"), Gui.make("Part", "Chassis")
	c.CFrame, c.Parent, m.Parent = roblox.CFrame.new(), m, self.workspace
	return m, function(x, z, look) c.CFrame = Gui.CFrame.lookAlong(Vector3.new(x, 2, z), look) end
end

local new = Stage.new
function Stage.new(...)
	local s = new(...)
	return setmetatable(s, { __index = Stage })
end
Stage.Gui = Gui
return Stage
