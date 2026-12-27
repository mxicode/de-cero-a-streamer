--[[
  DE CERO A STREAMER - Controls: phone, keyboard and gamepad, turned into pedals and steering (client)

    local c = Controls.new(screenGui, { exit = f, camera = f, reset = f, mod = f(name), options = f, feel = f(kind) })
    c:show(true / false)
    c:layout(width, height, chat, has)     chat = how far to the right the stream chat goes; has = see Ui.plan
    c:choose(choice)                 the player's options: direccion, sensibilidad, tamano, lado (see Options). Lay out after
    local input = c:read(dt, { speed, mods = { Corneta = bool, ... }, nitro = "text" or nil, charge = 0..1,
                               trick = what the button for tricks says, or nil when this vehicle does none })
    local look = c:takeLook()        how much the player dragged the camera: { yaw, pitch, zoom, back }

  PHONE  steering: a button that slides from side to side: the further from the middle, the harder it turns; a tap on an
         arrow turns all the way. What is drawn is small, so the chat has room; the place that answers to the thumb is much
         bigger (`Thumb` in Ui.plan) and goes on to the edges of the screen. (Or tilting the phone: options.)
         pedals: ACELERAR, FRENO, DERRAPE (handbrake; slide onto it from the gas to keep the power on and drift), NITRO,
         and on the motorcycle CABALLITO right above the gas (it keeps the power on too).
         A thumb can slide from one to the next. Sliding down on the gas or the brake eases it off. Their touch areas go
         on to the edges of the screen. Drag anywhere else to look around.
  PC     W A S D or arrows · Space handbrake · Shift or N nitro · F get off · V camera · B look back · R / Q shift ·
         T back on the road · X tricks on the motorcycle · H L M garage extras · right mouse button look around
  GAMEPAD triggers, left stick · A handbrake · X nitro · Y get off · RB / LB shift (on the motorcycle LB = tricks) ·
         right stick look · R3 camera

  How it all looks is in Cockpit, where it goes in Ui.plan.
]]

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)
local Cockpit = require(script.Parent.Cockpit)
local Icons = require(script.Parent.Parent.Icons)

local Controls = {}
Controls.__index = Controls
local Key = Enum.KeyCode
local SINK = "ManejoTeclas"

---------------------------------------------------------------------
-- Roblox's own walking controls are off while driving (Space must not make you jump out of the car)
---------------------------------------------------------------------
local walking
task.spawn(function()
	pcall(function()
		local player = Players.LocalPlayer
		walking = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	end)
end)
local function walkingControls(on)
	if UserInputService.TouchEnabled then pcall(function() GuiService.TouchControlsEnabled = on end) end
	if walking then
		pcall(function() if on then walking:Enable() else walking:Disable() end end)
	end
	if on then
		pcall(function() ContextActionService:UnbindAction(SINK) end)
	else
		pcall(function()
			ContextActionService:BindActionAtPriority(SINK, function() return Enum.ContextActionResult.Sink end, false, 3000,
				Key.Space, Key.W, Key.A, Key.S, Key.D, Key.Up, Key.Down, Key.Left, Key.Right,
				Key.ButtonA, Key.ButtonX, Key.ButtonY, Key.ButtonR2, Key.ButtonL2, Key.ButtonR1, Key.ButtonL1, Key.Thumbstick1)
		end)
	end
end

---------------------------------------------------------------------
-- Steering feel: a thumb or a key is on or off, the front wheels are not. The faster you go the calmer they turn.
---------------------------------------------------------------------
local FULL = 0.56 -- how far the thumb slides for full lock, in half widths of its place (`Thumb` in Ui.plan)
function Controls.shape(x, target, dt, speed, analog)
	local rate = target == 0 and 7 or (6 - 2.5 * math.clamp(speed / 110, 0, 1))
	if x * target < 0 then rate = 9 end
	if analog then rate = 11 end
	if x < target then return math.min(target, x + rate * dt) end
	return math.max(target, x - rate * dt)
end
-- where the thumb is, -1 .. 1 from side to side, to steering: the middle is for small corrections, full lock comes at `full`
function Controls.padToSteer(offset, full)
	local x = math.clamp((math.abs(offset) - 0.06) / (full or FULL), 0, 1)
	return math.sign(offset) * x ^ 1.25
end
-- the gas and the brake: full from the first touch; sliding down from there eases off, to 30% at the bottom of the pedal
function Controls.ease(y, from, bottom)
	local room = bottom - from
	if room < 14 then return 1 end
	return 1 - 0.7 * math.clamp(((y - from) / room - 0.25) / 0.75, 0, 1)
end
-- how far the phone is turned, from the direction of gravity on it: 0 = level (portrait or landscape, whichever is
-- closest), positive = to the right. nil when it lies flat on a table.
local function around(a) return (a + math.pi) % (2 * math.pi) - math.pi end
function Controls.roll(gravity, level)
	local side, all = math.sqrt(gravity.X ^ 2 + gravity.Z ^ 2), gravity.Magnitude
	if all < 0.01 or side < 0.25 * all then return nil, level end
	local a = math.atan2(gravity.Z, -gravity.X)
	if not level or math.abs(around(a - level)) > math.rad(60) then level = math.round(a / (math.pi / 2)) * math.pi / 2 end
	return around(a - level), level
end
function Controls.stickToSteer(v)
	local x = math.clamp((math.abs(v) - 0.12) / 0.86, 0, 1)
	return math.sign(v) * x ^ 1.5
end

---------------------------------------------------------------------
local SENSE = { suave = 1.35, normal = 1, rapida = 0.75 }
local TILT = 26 -- degrees of tilting for full lock

function Controls.new(gui, actions)
	local self = setmetatable({}, Controls)
	self.gui, self.actions = gui, actions
	self.steer, self.manualLeft = 0, 0
	self.touches = {}
	self.look = { yaw = 0, pitch = 0, zoom = 0 }
	self.on = false
	self.choice = { direccion = "boton", sensibilidad = "normal", tamano = "normal", lado = "izquierda" }

	local pad = Instance.new("Frame")
	pad.Name = "Pad"
	pad.BackgroundTransparency = 1
	pad.Size = UDim2.new(1, 0, 1, 0)
	pad.Visible = false
	pad.Parent = gui
	self.pad = pad
	self:build()
	self:connect()
	return self
end

-- The buttons themselves are invisible rectangles that never go away (a finger may be on one while the screen changes);
-- `draw` puts the look of Cockpit into them.
local PEDALS = {
	Gas = { text = "ACELERAR", accent = Ui.GREEN, grip = { 3, 5 } },
	Brake = { text = "FRENO", accent = Ui.RED, grip = { 5, 4 } },
	Hand = { text = "DERRAPE", accent = Ui.AMBER, icon = "handbrake" },
	Nitro = { text = "NITRO", accent = Ui.BLUE, icon = "nitro" },
	Trick = { text = "CABALLITO", accent = Ui.YELLOW, icon = "wheelie", size = 0.56 },
}
function Controls:build()
	local pad, act = self.pad, self.actions
	local function area(name, action)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.BorderSizePixel = 0
		b.Parent = pad
		if action then
			b.Activated:Connect(function() self:feel("tap") action() end)
			b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then self:down(name, true) end end)
			b.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then self:down(name, false) end end)
		end
		return b
	end
	self.steerPad = area("Steer")
	self.buttons = {}
	for name in pairs(PEDALS) do self.buttons[name] = { button = area(name), held = false, level = 0 } end
	self.buttons.Nitro.button.Visible, self.buttons.Trick.button.Visible = false, false

	self.small = {
		Camera = { button = area("Camera", function() act.camera() end), icon = "camera" },
		Reset = { button = area("Reset", function() act.reset() end), icon = "reset" },
		Options = { button = area("Options", function() if act.options then act.options() end end), icon = "gear" },
	}
	self.mods = {
		{ attribute = "Corneta", button = area("Corneta", function() act.mod("corneta") end), icon = "horn", accent = Color3.fromRGB(230, 170, 40), text = "CORNETA" },
		{ attribute = "Estrobos", button = area("Estrobos", function() act.mod("estrobos") end), icon = "lights", accent = Color3.fromRGB(70, 120, 255), text = "LUCES" },
		{ attribute = "Bocinas", button = area("Bocinas", function() act.mod("bocinas") end), icon = "music", accent = Color3.fromRGB(230, 60, 180), text = "MÚSICA" },
	}
	for _, m in ipairs(self.mods) do m.button.Visible = false end

	-- BAJAR, next to the MENÚ button
	local exit = area("Exit", function() act.exit() end)
	exit:SetAttribute("OwnPlace", true) -- (the HUD menu leaves it where it is)
	local look = Ui.frame(exit, "Look", Ui.WHITE, 0.16)
	look.Size = UDim2.fromScale(1, 1)
	Ui.corner(look, 10)
	Ui.fade(look, 90, Color3.fromRGB(56, 61, 74), Color3.fromRGB(18, 20, 26))
	Ui.fade(Ui.stroke(look, Ui.WHITE, 0.45, 1.5), 90, 0, 0.6)
	Icons.new(look, "exit", 18, Ui.WHITE).Position = UDim2.new(0, 22, 0.5, 0)
	Ui.label(look, "BAJAR", Enum.Font.GothamBlack, UDim2.new(0, 38, 0, 0), UDim2.new(1, -46, 1, 0), 17)
	self.exitButton = exit
end

function Controls:feel(kind) if self.actions.feel then self.actions.feel(kind) end end
-- a small button looks pressed while a finger is on it
function Controls:down(name, on)
	local b = self.small[name]
	if not b then for _, m in ipairs(self.mods) do if m.attribute == name then b = m end end end
	if b and b.look then b.look:set(on) end
end

function Controls:layout(W, H, chat, has)
	self.W, self.H = W, H
	local r = Ui.plan(W, H, self.pad.Visible, self.choice, chat, has)
	self.rects = r
	if r.Steer then
		for name, b in pairs(self.buttons) do Ui.place(b.button, r[name]) end
		for name, b in pairs(self.small) do Ui.place(b.button, r[name]) end
		Ui.place(self.steerPad, r.Steer)
		Ui.place(self.exitButton, r.Exit)
		self:draw()
	end
	self.modsShown = nil
	return r
end
function Controls:draw()
	local r = self.rects
	for name, b in pairs(self.buttons) do
		b.look = Cockpit.pedal(b.button, r[name].w, r[name].h, PEDALS[name])
		b.held, b.level = false, 0
	end
	for name, b in pairs(self.small) do b.look = Cockpit.round(b.button, r[name].w, b.icon) end
	for _, m in ipairs(self.mods) do m.look = Cockpit.round(m.button, r.Mod1.w, m.icon, m.accent, m.text) end
	self.slider = Cockpit.slider(self.steerPad, r.Steer.w, r.Steer.h)
	self.slider:set(self.steer, false)
end
function Controls:choose(choice)
	for k, v in pairs(choice) do self.choice[k] = v end
	table.clear(self.touches)
	self.level = nil
end

---------------------------------------------------------------------
-- Events
---------------------------------------------------------------------
function Controls:connect()
	local MODS = { [Key.H] = "corneta", [Key.L] = "estrobos", [Key.M] = "bocinas" }
	UserInputService.InputBegan:Connect(function(input, processed)
		if not self.on then return end
		local k = input.KeyCode
		-- gamepad buttons are held back from the walking controls, so they arrive as "processed"
		if k == Key.ButtonY then self.actions.exit()
		elseif k == Key.ButtonR3 then self.actions.camera()
		elseif k == Key.ButtonR1 then self.shiftUp = true
		elseif k == Key.ButtonL1 then self.shiftDown = true
		elseif k == Key.DPadDown then self.actions.reset()
		elseif k == Key.DPadUp then self.actions.mod("corneta") end
		if processed then return end
		if k == Key.F then self.actions.exit()
		elseif k == Key.V then self.actions.camera()
		elseif k == Key.T then self.actions.reset()
		elseif k == Key.R then self.shiftUp = true
		elseif k == Key.Q then self.shiftDown = true
		elseif MODS[k] then self.actions.mod(MODS[k])
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			self.mouseLook = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and self.mouseLook then
			self.mouseLook = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if not self.on then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement and self.mouseLook then
			self.look.yaw -= input.Delta.X * 0.006
			self.look.pitch -= input.Delta.Y * 0.004
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			self.look.zoom -= input.Position.Z
		end
	end)
	UserInputService.TouchStarted:Connect(function(touch, processed)
		if not (self.on and self.pad.Visible and self.rects and self.rects.Steer) then return end
		local at = Vector2.new(touch.Position.X, touch.Position.Y)
		if self:covered(at) then return end
		local role
		-- (a finger on another button counts for that button only: the zones around the steering and the pedals give way)
		if not self:holding("steer") and self:steers(at, processed) then role = "steer"
		elseif self:pedalAt(at, processed) then role = "pedals"
		elseif not processed then role = "look" end
		if role then self.touches[touch] = { role = role, last = at } end
	end)
	UserInputService.TouchEnded:Connect(function(touch) self.touches[touch] = nil end)
end

-- windows and menus that lie on top of the driving screen carry the tag "SobreManejo": a finger on one of them is not
-- steering or pressing the pedal underneath
function Controls:covered(at)
	for _, o in ipairs(CollectionService:GetTagged("SobreManejo")) do
		local p, s = o.AbsolutePosition, o.AbsoluteSize
		if at.X >= p.X and at.X <= p.X + s.X and at.Y >= p.Y and at.Y <= p.Y + s.Y then
			local up = o
			while up and up:IsA("GuiObject") and up.Visible do up = up.Parent end
			if up and up:IsA("LayerCollector") and up.Enabled then return true end
		end
	end
	return false
end
function Controls:holding(role)
	for _, t in pairs(self.touches) do if t.role == role then return true end end
	return false
end
-- is the point on this rectangle of the plan (made bigger by l, t, r, b pixels)? Fingers and the plan are measured from
-- different corners when the phone has a notch, so the plan starts where the pad really is.
function Controls:within(q, at, l, t, r, b)
	local o = self.pad.AbsolutePosition
	local x, y = at.X - o.X, at.Y - o.Y
	return x >= q.x - (l or 0) and x <= q.x + q.w + (r or 0) and y >= q.y - (t or 0) and y <= q.y + q.h + (b or 0)
end
-- the thumb has all of its place, a bit around it, and everything between it and the edges of the screen
function Controls:steers(at, processed)
	if self.choice.direccion == "inclinar" then return false end
	if self:within(self.rects.Steer, at) then return true end
	local q = self.rects.Thumb
	local m = q.h * 0.35
	local l, r = m, m
	if q.x + q.w / 2 < self.W / 2 then l += 60 else r += 60 end
	return not processed and self:within(q, at, l, m, r, 60)
end
function Controls:pedalAt(at, strict)
	local best, bd
	local o = self.pad.AbsolutePosition
	local m = self.rects.gap / 2 + 1 -- the gaps between pedals belong to the closest one
	for name, b in pairs(self.buttons) do
		if b.button.Visible then
			local q = self.rects[name]
			-- the outer ones go on to the edge of the glass
			local left, right, down = m, m, m
			if name == "Gas" or name == "Brake" then down = 60 end
			if math.abs(q.x + q.w - self.rects.Gas.x - self.rects.Gas.w) < 2 then if q.x + q.w / 2 > self.W / 2 then right = 90 else left = 90 end end
			if self:within(q, at, left, m, right, down) and not (strict and not self:within(q, at)) then
				local dx = math.max(q.x + o.X - at.X, 0, at.X - q.x - o.X - q.w)
				local dy = math.max(q.y + o.Y - at.Y, 0, at.Y - q.y - o.Y - q.h)
				local d = dx * dx + dy * dy
				if not bd or d < bd then best, bd = name, d end
			end
		end
	end
	return best
end

function Controls:show(on)
	if self.on == on then return end
	self.on = on
	self.pad.Visible = on and UserInputService.TouchEnabled
	walkingControls(not on)
	self.steer, self.manualLeft, self.shiftUp, self.shiftDown = 0, 0, false, false
	table.clear(self.touches)
	for name in pairs(self.buttons) do self:press(name, false, 0) end
	self.level, self.lean = nil, 0
	if self.mouseLook then
		self.mouseLook = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end

function Controls:press(name, on, level)
	local b = self.buttons[name]
	if on and not b.held then self:feel("press") end
	b.held, b.level = on, level
	if b.look and name ~= "Nitro" then b.look:set(on, level) end
end

---------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------
function Controls:read(dt, info)
	local gas, brake, hand, nitro, steer, analog = 0, 0, 0, false, 0, false
	local lookBack, trick = false, false

	-- keyboard
	if not UserInputService:GetFocusedTextBox() then
		local function down(a, b) return UserInputService:IsKeyDown(a) or (b ~= nil and UserInputService:IsKeyDown(b)) end
		if down(Key.W, Key.Up) then gas = 1 end
		if down(Key.S, Key.Down) then brake = 1 end
		if down(Key.Space) then hand = 1 end
		if down(Key.LeftShift, Key.N) then nitro = true end
		if down(Key.X) then trick = true end
		if down(Key.D, Key.Right) then steer += 1 end
		if down(Key.A, Key.Left) then steer -= 1 end
		lookBack = down(Key.B)
	end

	-- gamepad
	if UserInputService.GamepadEnabled then
		local ok, state = pcall(UserInputService.GetGamepadState, UserInputService, Enum.UserInputType.Gamepad1)
		for _, i in ipairs(ok and state or {}) do
			local k = i.KeyCode
			if k == Key.ButtonR2 then gas = math.max(gas, i.Position.Z)
			elseif k == Key.ButtonL2 then brake = math.max(brake, i.Position.Z)
			elseif k == Key.Thumbstick1 then
				local v = Controls.stickToSteer(i.Position.X)
				if math.abs(v) > math.abs(steer) then steer, analog = v, true end
			elseif k == Key.Thumbstick2 then
				local x, y = i.Position.X, i.Position.Y
				if math.abs(x) > 0.15 then self.look.yaw -= x * 2.6 * dt end
				if math.abs(y) > 0.15 then self.look.pitch += y * 1.6 * dt end
			elseif i.UserInputState == Enum.UserInputState.Begin then
				if k == Key.ButtonA then hand = 1 elseif k == Key.ButtonX then nitro = true elseif k == Key.ButtonB then lookBack = true
				elseif k == Key.ButtonL1 then trick = true end
			end
		end
	end

	-- phone
	if self.pad.Visible then
		local held, thumb = {}, nil
		local lookers = {}
		local o = self.pad.AbsolutePosition
		for touch, t in pairs(self.touches) do
			local state = touch.UserInputState
			if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				self.touches[touch] = nil
			else
				local at = Vector2.new(touch.Position.X, touch.Position.Y)
				if t.role == "steer" then
					local q = self.rects.Thumb
					thumb = math.clamp((at.X - o.X - q.x - q.w / 2) / (q.w / 2), -1, 1)
				elseif t.role == "pedals" then
					local name = self:pedalAt(at)
					if name then
						local q = self.rects[name]
						local y = at.Y - o.Y
						if t.name ~= name then t.name, t.y = name, math.max(y, q.y + q.h / 2) end
						held[name] = math.max(held[name] or 0, (name == "Gas" or name == "Brake") and Controls.ease(y, t.y, q.y + q.h) or 1)
						-- sliding from the gas to drift keeps the power on (NITRO and tricks: below)
						if name == "Gas" or name == "Trick" or name == "Nitro" then t.gas = true elseif name == "Brake" then t.gas = false end
						if name == "Hand" and t.gas then gas = 1 end
					else t.name = nil end
				else
					table.insert(lookers, { t = t, at = at })
				end
			end
		end
		gas, brake = math.max(gas, held.Gas or 0), math.max(brake, held.Brake or 0)
		if held.Hand then hand = 1 end
		if held.Nitro then nitro = true end
		if held.Trick then trick = true end
		for name in pairs(self.buttons) do self:press(name, held[name] ~= nil, held[name] or 0) end
		if thumb then
			local v = Controls.padToSteer(thumb, FULL * (SENSE[self.choice.sensibilidad] or 1))
			if math.abs(v) > math.abs(steer) then steer, analog = v, math.abs(v) < 0.98 end
		elseif self.choice.direccion == "inclinar" then
			local ok, g = pcall(UserInputService.GetDeviceGravity, UserInputService)
			local roll
			if ok and g then roll, self.level = Controls.roll(g.Position, self.level) end
			local x = roll and math.clamp((math.abs(math.deg(roll)) - 1.5) / (TILT * (SENSE[self.choice.sensibilidad] or 1)), 0, 1) or 0
			self.lean = (self.lean or 0) + ((roll and math.sign(roll) or 0) * x ^ 1.2 - (self.lean or 0)) * math.min(1, dt * 16)
			if math.abs(self.lean) > math.abs(steer) then steer, analog = self.lean, true end
		end
		self.touching = thumb ~= nil
		if #lookers == 1 then
			local l = lookers[1]
			local d = l.at - l.t.last
			self.look.yaw -= d.X * 0.0075
			self.look.pitch -= d.Y * 0.005
		elseif #lookers >= 2 then
			local a, b = lookers[1], lookers[2]
			self.look.zoom += ((a.t.last - b.t.last).Magnitude - (a.at - b.at).Magnitude) * 0.02
		end
		for _, l in ipairs(lookers) do l.t.last = l.at end
	end

	self.steer = Controls.shape(self.steer, math.clamp(steer, -1, 1), dt, math.abs(info.speed or 0), analog)
	if self.pad.Visible and self.slider then
		self.slider:set(self.steer, self.touching)
		local n = self.buttons.Nitro
		if n.button.Visible ~= (info.nitro ~= nil) then n.button.Visible = info.nitro ~= nil end
		if info.nitro then
			n.look:text(info.nitro)
			n.look:set(n.held, info.charge or 1) -- the bottle fills up again
		end
		local t = self.buttons.Trick
		if t.button.Visible ~= (info.trick ~= nil) then t.button.Visible = info.trick ~= nil end
		if info.trick then t.look:text(info.trick) end
		self:showMods(info.mods or {})
	end

	-- tricks and nitro need power: pressing one of them is full gas, unless you are braking
	trick, nitro = trick and info.trick ~= nil, nitro and info.nitro ~= nil
	if (trick or nitro) and brake < 0.05 then gas = 1 end
	-- the motorcycle that does tricks has no gears to shift by hand
	if info.trick then self.shiftUp, self.shiftDown = false, false end

	-- shifting by hand takes over from the automatic for a few seconds
	local up, down = self.shiftUp == true, self.shiftDown == true
	self.shiftUp, self.shiftDown = false, false
	if up or down then self.manualLeft = 7 end
	self.manualLeft = math.max(0, self.manualLeft - dt)
	if math.abs(info.speed or 0) < 3 then self.manualLeft = 0 end
	self.look.back = lookBack
	return { steer = self.steer, gas = gas, brake = brake, hand = hand, nitro = nitro, trick = trick, manual = self.manualLeft > 0, shiftUp = up, shiftDown = down, assist = 1 }
end

function Controls:showMods(mods)
	local key = (mods.Corneta and "C" or "-") .. (mods.Estrobos and "E" or "-") .. (mods.Bocinas and "B" or "-")
	if key == self.modsShown or not (self.rects and self.rects.Mod1) then return end
	self.modsShown = key
	local row = 0
	for _, m in ipairs(self.mods) do
		local on = mods[m.attribute] == true
		m.button.Visible = on
		if on then
			row += 1
			Ui.place(m.button, self.rects["Mod" .. row])
		end
	end
end

function Controls:takeLook()
	local l = self.look
	local out = { yaw = l.yaw, pitch = l.pitch, zoom = l.zoom, back = l.back }
	l.yaw, l.pitch, l.zoom = 0, 0, 0
	return out
end

return Controls
