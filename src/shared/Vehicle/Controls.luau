--[[
  DE CERO A STREAMER - Controls: phone, keyboard and gamepad, turned into pedals and a steering wheel (client)

    local c = Controls.new(screenGui, { exit = f, camera = f, reset = f, mod = f(name) })
    c:show(true / false)
    c:layout(width, height)
    local input = c:read(dt, { speed, mods = { Corneta = bool, ... }, nitro = "text" or nil })
    local look = c:takeLook()        how much the player dragged the camera: { yaw, pitch, zoom, back }

  PHONE  left: one wide pad. Tap ◀ ▶ like buttons, or slide the thumb: the further out, the harder it turns.
         right: ACELERAR, FRENO, DERRAPE (handbrake; slide onto it from the gas to keep the power on and drift),
         NITRO. A thumb can slide from one button to the next. Drag anywhere else to look around.
  PC     W A S D or arrows · Space handbrake · Shift or N nitro · F get off · V camera · B look back · R / Q shift ·
         T back on the road · H L M garage extras · right mouse button look around
  GAMEPAD triggers, left stick · A handbrake · X nitro · Y get off · RB / LB shift · right stick look · R3 camera
]]

local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Ui = require(script.Parent.Ui)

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
-- Steering feel: a thumb or a key is on or off, a steering wheel is not. The faster you go the calmer it turns.
---------------------------------------------------------------------
function Controls.shape(x, target, dt, speed, analog)
	local rate = target == 0 and 7 or (6 - 2.5 * math.clamp(speed / 110, 0, 1))
	if x * target < 0 then rate = 9 end
	if analog then rate = 11 end
	if x < target then return math.min(target, x + rate * dt) end
	return math.max(target, x - rate * dt)
end
-- thumb position on the pad, -1 .. 1, to steering: the arrows give full lock, the middle is for small corrections
function Controls.padToSteer(offset)
	local x = math.clamp((math.abs(offset) - 0.06) / 0.56, 0, 1)
	return math.sign(offset) * x ^ 1.25
end
function Controls.stickToSteer(v)
	local x = math.clamp((math.abs(v) - 0.12) / 0.86, 0, 1)
	return math.sign(v) * x ^ 1.5
end

---------------------------------------------------------------------
function Controls.new(gui, actions)
	local self = setmetatable({}, Controls)
	self.gui, self.actions = gui, actions
	self.steer, self.manualLeft = 0, 0
	self.touches = {}
	self.look = { yaw = 0, pitch = 0, zoom = 0 }
	self.on = false
	self.buttons = {}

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

function Controls:build()
	local pad = self.pad
	-- a held button: pedal look with grip lines when it is tall
	local function hold(name, color, accent, icon, text, tall)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.AutoButtonColor = false
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.BackgroundColor3 = color
		b.BackgroundTransparency = 0.3
		b.Parent = pad
		Ui.corner(b, 16)
		local s = Ui.stroke(b, Ui.WHITE, 0.75, 2)
		local scale = Instance.new("UIScale")
		scale.Parent = b
		if tall then
			Ui.label(b, icon, Enum.Font.GothamBlack, UDim2.new(0.1, 0, 0.08, 0), UDim2.new(0.8, 0, 0.36, 0))
			for i = 0, 2 do
				local line = Ui.frame(b, "Line", Ui.WHITE, 0.75)
				line.AnchorPoint = Vector2.new(0.5, 0)
				line.Position = UDim2.new(0.5, 0, 0.5 + i * 0.07, 0)
				line.Size = UDim2.new(0.56, 0, 0, 3)
				Ui.corner(line, 2)
			end
			Ui.label(b, text, Enum.Font.GothamBold, UDim2.new(0.06, 0, 0.75, 0), UDim2.new(0.88, 0, 0.17, 0), 16)
		else
			Ui.label(b, text, Enum.Font.GothamBlack, UDim2.new(0.08, 0, 0.26, 0), UDim2.new(0.84, 0, 0.48, 0), 18)
		end
		self.buttons[name] = { button = b, scale = scale, stroke = s, accent = accent, held = false }
		return b
	end
	hold("Gas", Color3.fromRGB(18, 110, 60), Ui.GREEN, "▲", "ACELERAR", true)
	hold("Brake", Color3.fromRGB(120, 28, 32), Ui.RED, "▼", "FRENO", true)
	hold("Hand", Color3.fromRGB(120, 84, 16), Ui.AMBER, "", "DERRAPE")
	local nitro = hold("Nitro", Color3.fromRGB(20, 60, 160), Ui.BLUE, "", "NITRO")
	nitro.Visible = false
	self.nitroText = nitro:FindFirstChildWhichIsA("TextLabel")

	-- steering pad
	local s = Instance.new("TextButton")
	s.Name = "Steer"
	s.Text = ""
	s.AutoButtonColor = false
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.BackgroundColor3 = Ui.PANEL
	s.BackgroundTransparency = 0.35
	s.Parent = pad
	Ui.corner(s, 16)
	self.steerStroke = Ui.stroke(s, Ui.WHITE, 0.75, 2)
	self.knob = Ui.frame(s, "Knob", Ui.WHITE, 0.8)
	self.knob.AnchorPoint = Vector2.new(0.5, 0.5)
	self.knob.Position = UDim2.new(0.5, 0, 0.5, 0)
	self.knob.Size = UDim2.new(0.2, 0, 0.8, 0)
	Ui.corner(self.knob, 12)
	self.left = Ui.label(s, "◀", Enum.Font.GothamBlack, UDim2.new(0.07, 0, 0.24, 0), UDim2.new(0.26, 0, 0.52, 0))
	self.right = Ui.label(s, "▶", Enum.Font.GothamBlack, UDim2.new(0.67, 0, 0.24, 0), UDim2.new(0.26, 0, 0.52, 0))
	self.steerPad = s

	-- taps
	local function tap(name, text, color, action, textSize)
		local b = Instance.new("TextButton")
		b.Name = name
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.BackgroundColor3 = color
		b.BackgroundTransparency = 0.3
		b.Text = text
		b.Font = Enum.Font.GothamBlack
		b.TextColor3 = Ui.WHITE
		b.TextScaled = true
		b.Parent = pad
		b:SetAttribute("Round", 0.3)
		Ui.corner(b, 10)
		Ui.stroke(b, Ui.WHITE, 0.75, 1.5)
		local p = Instance.new("UIPadding")
		p.PaddingTop, p.PaddingBottom = UDim.new(0.2, 0), UDim.new(0.2, 0)
		p.PaddingLeft, p.PaddingRight = UDim.new(0.08, 0), UDim.new(0.08, 0)
		p.Parent = b
		if textSize then
			local c = Instance.new("UITextSizeConstraint")
			c.MaxTextSize = textSize
			c.Parent = b
		end
		b.Activated:Connect(action)
		return b
	end
	local act = self.actions
	self.exitButton = tap("Exit", "BAJAR", Ui.PANEL, function() act.exit() end, 18)
	self.exitButton:SetAttribute("Round", 0.24)
	self.exitButton:SetAttribute("OwnPlace", true) -- (the HUD menu leaves it where it is)
	self.cameraButton = tap("Camera", "📷", Ui.PANEL, function() act.camera() end)
	self.resetButton = tap("Reset", "↺", Ui.PANEL, function() act.reset() end)
	self.mods = {
		{ attribute = "Corneta", button = tap("Corneta", "CORNETA", Color3.fromRGB(150, 110, 20), function() act.mod("corneta") end) },
		{ attribute = "Estrobos", button = tap("Estrobos", "LUCES", Color3.fromRGB(30, 60, 160), function() act.mod("estrobos") end) },
		{ attribute = "Bocinas", button = tap("Bocinas", "MÚSICA", Color3.fromRGB(150, 30, 120), function() act.mod("bocinas") end) },
	}
	for _, m in ipairs(self.mods) do m.button.Visible = false end
end

function Controls:layout(W, H)
	local r = Ui.plan(W, H, self.pad.Visible)
	self.rects = r
	if r.Steer then
		for name, b in pairs(self.buttons) do Ui.place(b.button, r[name]) end
		Ui.place(self.steerPad, r.Steer)
		Ui.place(self.exitButton, r.Exit)
		Ui.place(self.cameraButton, r.Camera)
		Ui.place(self.resetButton, r.Reset)
	end
	self.modsShown = nil
	return r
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
		if not (self.on and self.pad.Visible) then return end
		local at = Vector2.new(touch.Position.X, touch.Position.Y)
		local role
		if self:over(self.steerPad, at, 0.35) and not self:holding("steer") then role = "steer"
		elseif self:pedalAt(at) then role = "pedals"
		elseif not processed then role = "look" end
		if role then self.touches[touch] = { role = role, last = at } end
	end)
	UserInputService.TouchEnded:Connect(function(touch) self.touches[touch] = nil end)
end

function Controls:holding(role)
	for _, t in pairs(self.touches) do if t.role == role then return true end end
	return false
end
-- is the point on this object (made bigger by `margin` of its height)?
function Controls:over(object, at, margin)
	local p, s = object.AbsolutePosition, object.AbsoluteSize
	local m = s.Y * margin
	return at.X >= p.X - m and at.X <= p.X + s.X + m and at.Y >= p.Y - m and at.Y <= p.Y + s.Y + m
end
function Controls:pedalAt(at)
	local best, bd
	for name, b in pairs(self.buttons) do
		if b.button.Visible and self:over(b.button, at, 0.07) then
			local c = b.button.AbsolutePosition + b.button.AbsoluteSize / 2
			local d = (c - at).Magnitude / b.button.AbsoluteSize.Y
			if not bd or d < bd then best, bd = name, d end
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
	for name in pairs(self.buttons) do self:press(name, false) end
	if self.mouseLook then
		self.mouseLook = false
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
end

local QUICK = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
function Controls:press(name, on)
	local b = self.buttons[name]
	if b.held == on then return end
	b.held = on
	TweenService:Create(b.scale, QUICK, { Scale = on and 0.93 or 1 }):Play()
	b.button.BackgroundTransparency = on and 0.05 or 0.3
	b.stroke.Color = on and b.accent or Ui.WHITE
	b.stroke.Transparency = on and 0 or 0.75
end

---------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------
function Controls:read(dt, info)
	local gas, brake, hand, nitro, steer, analog = 0, 0, 0, false, 0, false
	local lookBack = false

	-- keyboard
	if not UserInputService:GetFocusedTextBox() then
		local function down(a, b) return UserInputService:IsKeyDown(a) or (b ~= nil and UserInputService:IsKeyDown(b)) end
		if down(Key.W, Key.Up) then gas = 1 end
		if down(Key.S, Key.Down) then brake = 1 end
		if down(Key.Space) then hand = 1 end
		if down(Key.LeftShift, Key.N) then nitro = true end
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
				if k == Key.ButtonA then hand = 1 elseif k == Key.ButtonX then nitro = true elseif k == Key.ButtonB then lookBack = true end
			end
		end
	end

	-- phone
	if self.pad.Visible then
		local held, thumb = {}, nil
		local lookers = {}
		for touch, t in pairs(self.touches) do
			local state = touch.UserInputState
			if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				self.touches[touch] = nil
			else
				local at = Vector2.new(touch.Position.X, touch.Position.Y)
				if t.role == "steer" then
					local p, s = self.steerPad.AbsolutePosition, self.steerPad.AbsoluteSize
					thumb = math.clamp((at.X - (p.X + s.X / 2)) / math.max(s.X / 2, 1), -1, 1)
				elseif t.role == "pedals" then
					local name = self:pedalAt(at)
					if name then
						held[name] = true
						-- sliding from the gas to drift (or nitro) keeps the power on
						if name == "Gas" then t.gas = true elseif name == "Brake" then t.gas = false end
						if (name == "Hand" and t.gas) or name == "Nitro" then gas = 1 end
					end
				else
					table.insert(lookers, { t = t, at = at })
				end
			end
		end
		if held.Gas then gas = 1 end
		if held.Brake then brake = 1 end
		if held.Hand then hand = 1 end
		if held.Nitro then nitro = true end
		for name in pairs(self.buttons) do self:press(name, held[name] == true) end
		if thumb then
			local v = Controls.padToSteer(thumb)
			if math.abs(v) > math.abs(steer) then steer, analog = v, math.abs(v) < 0.98 end
		end
		self.steerStroke.Transparency = thumb and 0 or 0.75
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
	if self.pad.Visible then
		self.knob.Position = UDim2.new(0.5 + 0.38 * self.steer, 0, 0.5, 0)
		self.left.TextTransparency = self.steer < -0.1 and 0 or 0.35
		self.right.TextTransparency = self.steer > 0.1 and 0 or 0.35
		local n = self.buttons.Nitro.button
		if n.Visible ~= (info.nitro ~= nil) then n.Visible = info.nitro ~= nil end
		if info.nitro and self.nitroText.Text ~= info.nitro then self.nitroText.Text = info.nitro end
		self:showMods(info.mods or {})
	end

	-- shifting by hand takes over from the automatic for a few seconds
	local up, down = self.shiftUp == true, self.shiftDown == true
	self.shiftUp, self.shiftDown = false, false
	if up or down then self.manualLeft = 7 end
	self.manualLeft = math.max(0, self.manualLeft - dt)
	if math.abs(info.speed or 0) < 3 then self.manualLeft = 0 end
	self.look.back = lookBack
	return { steer = self.steer, gas = gas, brake = brake, hand = hand, nitro = nitro, manual = self.manualLeft > 0, shiftUp = up, shiftDown = down, assist = 1 }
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
