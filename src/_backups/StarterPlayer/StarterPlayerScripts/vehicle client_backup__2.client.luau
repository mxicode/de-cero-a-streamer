--[[
  DE CERO A STREAMER - Vehicle client v10 - pro driving controls

  WHERE IT GOES: StarterPlayer > StarterPlayerScripts > your "vehicle client" LocalScript.
  Select everything in it, delete, and paste this.

  CONTROLS
  - PC: W/S gas and brake/reverse, A/D steer, Space to get off.
  - Phone (appears only while riding):
      bottom left  = steering ◀ ▶
      bottom right = FRENO and ACELERAR pedals
      BAJAR        = get off
    You can slide your thumb from one button to the next without lifting it.
    Roblox's own joystick and jump button are hidden while riding so nothing overlaps.
  - Speedometer: mph for Pochos, km/h for Plebes. D = drive, R = reverse, N = stopped.
  - MOTO button (left side, under TIENDA): call your moped. GUARDAR: put it away.

  v10: CHUY'S MODS (Los Mochis taller): CORNETA (La Cucaracha, H), LUCES strobes (L), MÚSICA bed speakers
       (M) as small buttons on phones; straight pipes pop and flame when you lift off the gas at speed;
       nitro casero is stronger but 1 in 4 uses overheats the engine (8 s slower, smoke).
  v9: STREET PROPS: light poles, traffic lights, benches, trash cans, planters, signs and street trees no
      longer stop vehicles (collision group "PropsCalle", set up by DeCeroAStreamer_CallesFix). The ride
      height ignores them too, so you don't hop over a bench. People walking still bump into them.
  v8: SPEEDING VIBES GARAGE upgrades. Motor / turbo change top speed and launch (already read from the
      vehicle), all-terrain tires = better grip and less slowdown on dunes, and NITRO: a blue NITRO
      button above the brake on phones, Shift or N on PC. 3 seconds of boost, then it recharges.
  v7: DUNES / OFF-ROAD DRIVING. Vehicles now tilt with the ground (nose up on climbs, nose down on
      the way down, lean sideways on side slopes) instead of staying flat and digging their bumpers
      into the sand. Climbs and drops follow the slope smoothly, you fly off crests and ramps when you
      go fast (gravity decides, not the suspension), you lose a little speed going up and gain a
      little going down. Curbs and steps work like before (no tilt on a step).
  v6: TROCA button under MOTO (brings out your truck / GUARDAR puts it away) and messages show
      in the middle of the screen.
  v5: also drives the Raptor truck from the Lote de Trocas (trucks barely lean in turns; each vehicle
      can set its own lean with a "Lean" attribute).
  v4: also drives the off-road rentals (Razer, Canam, Cuatrimoto, Arenero). Each one has its own
  top speed, acceleration and suspension height.

  v3 FIX (sinking / stuck moped): the moped now rides on a hover suspension that follows the
  real ground (roads, lots, terrain, ramps, curbs) and ignores decorations and walk-through parts.
  If it ever gets wedged inside something it pops itself back on top automatically.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local CONFIG = {
	MaxSpeed = 48,          -- studs/second (walking is 16). The truck will be faster later.
	ReverseSpeed = 14,
	Acceleration = 26,
	Brake = 60,
	Coast = 14,             -- slowdown when you let go of the gas
	TurnRate = 2.3,         -- radians/second at full steering
	TurnAtTopSpeed = 0.65,  -- steering is gentler at top speed so it doesn't spin out
	TurnWhenStopped = 0.35, -- a little steering even when stopped, so ◀ ▶ always respond
	Lean = 0.2,             -- how much it tilts into turns
	RideHeight = 1.4,       -- chassis height above the ground (suspension)
	StepUp = 3,             -- tallest curb/step it can climb onto
}

---------------------------------------------------------------------
-- Ground finder: only real solid ground (skips decorations, invisible floors, other mopeds)
---------------------------------------------------------------------
local function solidGroundY(origin, length, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	pcall(function() params.CollisionGroup = "Vehiculos" end)
	local skip = table.clone(ignore)
	for _ = 1, 10 do
		params.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(origin, Vector3.new(0, -length, 0), params)
		if not hit then return nil end
		local inst = hit.Instance
		local isMoped = inst.Parent and inst.Parent:GetAttribute("IsMoped")
		if not isMoped and (inst:IsA("Terrain") or (inst.CanCollide and inst.Transparency < 0.95)) then
			return hit.Position.Y
		end
		table.insert(skip, inst)
	end
	return nil
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local event = ReplicatedStorage:WaitForChild("VehicleEvent")

local function corner(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
	return c
end

local function stroke(parent, color, transparency, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function label(parent, text, font, pos, size, maxText)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = font
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Position = pos
	l.Size = size
	l.Parent = parent
	if maxText then
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = maxText
		c.Parent = l
	end
	return l
end

---------------------------------------------------------------------
-- MOTO / GUARDAR button
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "VehicleHUD"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "MotoButton"
button.AnchorPoint = Vector2.new(0, 0.5)
button.Position = UDim2.new(0, 12, 0.5, 54)
button.Size = UDim2.new(0, 96, 0, 44)
button.BackgroundColor3 = Color3.fromRGB(40, 170, 200)
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBlack
button.TextSize = 17
button.Text = "🛵 MOTO"
button.Visible = false
corner(button, 10)
button.Parent = gui

local function refreshButton()
	local origin = player:GetAttribute("Origin") or ""
	button.Visible = origin ~= ""
	if player:GetAttribute("HasMoped") then
		button.Text = "GUARDAR"
		button.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
	else
		button.Text = "🛵 MOTO"
		button.BackgroundColor3 = Color3.fromRGB(40, 170, 200)
	end
end
player:GetAttributeChangedSignal("Origin"):Connect(refreshButton)
player:GetAttributeChangedSignal("HasMoped"):Connect(refreshButton)
refreshButton()

button.Activated:Connect(function()
	if player:GetAttribute("HasMoped") then
		event:FireServer("despawn")
	else
		event:FireServer("spawn")
	end
end)

-- TROCA button (the truck: free while RaptorGratis is in ServerScriptService)
local truckBtn = Instance.new("TextButton")
truckBtn.Name = "TrocaButton"
truckBtn.AnchorPoint = Vector2.new(0, 0.5)
truckBtn.Position = UDim2.new(0, 12, 0.5, 106)
truckBtn.Size = UDim2.new(0, 96, 0, 44)
truckBtn.BackgroundColor3 = Color3.fromRGB(235, 110, 30)
truckBtn.TextColor3 = Color3.new(1, 1, 1)
truckBtn.Font = Enum.Font.GothamBlack
truckBtn.TextSize = 17
truckBtn.Text = "🛻 TROCA"
truckBtn.Visible = false
corner(truckBtn, 10)
truckBtn.Parent = gui
local function refreshTruck()
	truckBtn.Visible = (player:GetAttribute("Origin") or "") ~= ""
	if player:GetAttribute("HasTruck") then
		truckBtn.Text = "GUARDAR"
		truckBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
	else
		truckBtn.Text = "🛻 TROCA"
		truckBtn.BackgroundColor3 = Color3.fromRGB(235, 110, 30)
	end
end
player:GetAttributeChangedSignal("Origin"):Connect(refreshTruck)
player:GetAttributeChangedSignal("HasTruck"):Connect(refreshTruck)
refreshTruck()
truckBtn.Activated:Connect(function()
	if player:GetAttribute("HasTruck") then
		event:FireServer("truckAway")
	else
		event:FireServer("truck")
	end
end)

-- on-screen message (the Roblox corner notification is easy to miss on phones)
local toastLabel = Instance.new("TextLabel")
toastLabel.Name = "Toast"
toastLabel.AnchorPoint = Vector2.new(0.5, 0)
toastLabel.Position = UDim2.new(0.5, 0, 0, 70)
toastLabel.Size = UDim2.new(0.6, 0, 0, 40)
toastLabel.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
toastLabel.BackgroundTransparency = 0.15
toastLabel.TextColor3 = Color3.new(1, 1, 1)
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextScaled = true
toastLabel.Visible = false
corner(toastLabel, 10)
local tsc = Instance.new("UITextSizeConstraint")
tsc.MaxTextSize = 20
tsc.Parent = toastLabel
toastLabel.Parent = gui
local toastId = 0
local function localToast(text)
	toastId = toastId + 1
	local my = toastId
	toastLabel.Text = text
	toastLabel.Visible = true
	task.delay(4, function() if toastId == my then toastLabel.Visible = false end end)
end

event.OnClientEvent:Connect(function(kind, text)
	if kind == "toast" then
		toastId = toastId + 1
		local my = toastId
		toastLabel.Text = text
		toastLabel.Visible = true
		task.delay(4, function() if toastId == my then toastLabel.Visible = false end end)
	end
end)

---------------------------------------------------------------------
-- Driving screen (speedometer for everyone, pedals + steering on phones)
---------------------------------------------------------------------
local PANEL = Color3.fromRGB(18, 20, 26)
local GREEN = Color3.fromRGB(40, 200, 110)
local RED = Color3.fromRGB(235, 70, 70)
local AMBER = Color3.fromRGB(255, 190, 40)

local drive = Instance.new("ScreenGui")
drive.Name = "DriveControls"
drive.ResetOnSpawn = false
drive.IgnoreGuiInset = false
drive.DisplayOrder = 20
drive.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
drive.Enabled = false
drive.Parent = playerGui

local pad = Instance.new("Frame")
pad.Name = "Pad"
pad.BackgroundTransparency = 1
pad.Size = UDim2.new(1, 0, 1, 0)
pad.Parent = drive

local controlsUI = {}  -- [name] = { btn, scale, stroke, accent, corner, pressed }
local cornerFactor = {} -- [UICorner] = fraction of the button's short side

local function makeControl(name, bg, accent, icon, sub)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.Active = true
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = bg
	b.BackgroundTransparency = 0.3
	b.Parent = pad
	local c = corner(b, 16)
	local s = stroke(b, Color3.new(1, 1, 1), 0.75, 2)
	local sc = Instance.new("UIScale")
	sc.Parent = b

	if sub then
		-- pedal: icon on top, grip lines, label at the bottom
		label(b, icon, Enum.Font.GothamBlack, UDim2.new(0.1, 0, 0.08, 0), UDim2.new(0.8, 0, 0.36, 0))
		for i = 0, 2 do
			local line = Instance.new("Frame")
			line.BorderSizePixel = 0
			line.BackgroundColor3 = Color3.new(1, 1, 1)
			line.BackgroundTransparency = 0.75
			line.AnchorPoint = Vector2.new(0.5, 0)
			line.Position = UDim2.new(0.5, 0, 0.5 + i * 0.07, 0)
			line.Size = UDim2.new(0.56, 0, 0, 3)
			line.Parent = b
			corner(line, 2)
		end
		label(b, sub, Enum.Font.GothamBold, UDim2.new(0.06, 0, 0.76, 0), UDim2.new(0.88, 0, 0.15, 0), 16)
	else
		label(b, icon, Enum.Font.GothamBlack, UDim2.new(0.18, 0, 0.18, 0), UDim2.new(0.64, 0, 0.64, 0))
	end

	controlsUI[name] = { btn = b, scale = sc, stroke = s, accent = accent, pressed = false }
	cornerFactor[c] = 0.22
	return b
end

local btnLeft = makeControl("Left", PANEL, Color3.new(1, 1, 1), "◀")
local btnRight = makeControl("Right", PANEL, Color3.new(1, 1, 1), "▶")
local btnBrake = makeControl("Brake", Color3.fromRGB(120, 28, 32), RED, "▼", "FRENO")
local btnGas = makeControl("Gas", Color3.fromRGB(18, 110, 60), GREEN, "▲", "ACELERAR")
local btnNitro = makeControl("Nitro", Color3.fromRGB(20, 60, 160), Color3.fromRGB(90, 170, 255), "NITRO")
btnNitro.Visible = false
local nitroLabel = btnNitro:FindFirstChildWhichIsA("TextLabel")

local btnExit = Instance.new("TextButton")
btnExit.Name = "Exit"
btnExit.AnchorPoint = Vector2.new(0.5, 0.5)
btnExit.BackgroundColor3 = PANEL
btnExit.BackgroundTransparency = 0.3
btnExit.Text = "BAJAR"
btnExit.Font = Enum.Font.GothamBlack
btnExit.TextColor3 = Color3.new(1, 1, 1)
btnExit.TextScaled = true
btnExit.AutoButtonColor = true
btnExit.Parent = pad
do
	local c = corner(btnExit, 12)
	cornerFactor[c] = 0.5
	stroke(btnExit, Color3.new(1, 1, 1), 0.75, 2)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0.22, 0)
	p.PaddingBottom = UDim.new(0.22, 0)
	p.Parent = btnExit
	local t = Instance.new("UITextSizeConstraint")
	t.MaxTextSize = 18
	t.Parent = btnExit
end

-- Speedometer
local speedo = Instance.new("Frame")
speedo.Name = "Speedometer"
speedo.BackgroundColor3 = PANEL
speedo.BackgroundTransparency = 0.25
speedo.Parent = drive
local speedoCorner = corner(speedo, 14)
cornerFactor[speedoCorner] = 0.22
stroke(speedo, Color3.new(1, 1, 1), 0.8, 1.5)

local gearBox = Instance.new("Frame")
gearBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
gearBox.BackgroundTransparency = 0.88
gearBox.Position = UDim2.new(0.05, 0, 0.12, 0)
gearBox.Size = UDim2.new(0.24, 0, 0.6, 0)
gearBox.Parent = speedo
corner(gearBox, 8)
local gearText = label(gearBox, "N", Enum.Font.GothamBlack, UDim2.new(0.1, 0, 0.1, 0), UDim2.new(0.8, 0, 0.8, 0))

local speedText = label(speedo, "0", Enum.Font.GothamBlack, UDim2.new(0.33, 0, 0.04, 0), UDim2.new(0.62, 0, 0.56, 0))
local unitText = label(speedo, "km/h", Enum.Font.GothamBold, UDim2.new(0.33, 0, 0.58, 0), UDim2.new(0.62, 0, 0.18, 0), 14)
unitText.TextTransparency = 0.25

local barBg = Instance.new("Frame")
barBg.BorderSizePixel = 0
barBg.BackgroundColor3 = Color3.new(1, 1, 1)
barBg.BackgroundTransparency = 0.85
barBg.Position = UDim2.new(0.06, 0, 0.82, 0)
barBg.Size = UDim2.new(0.88, 0, 0.08, 0)
barBg.Parent = speedo
corner(barBg, 3)
local barFill = Instance.new("Frame")
barFill.BorderSizePixel = 0
barFill.BackgroundColor3 = GREEN
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.Parent = barBg
corner(barFill, 3)

---------------------------------------------------------------------
-- Layout: sizes everything from the screen so it never overlaps (portrait or landscape)
---------------------------------------------------------------------
local padVisible = false
local hitPad = 6

local function place(obj, x, y, w, h)
	-- x, y = top-left corner; objects are center-anchored so the press animation shrinks to the middle
	obj.Size = UDim2.fromOffset(w, h)
	if obj.AnchorPoint.X == 0.5 then
		obj.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
	else
		obj.Position = UDim2.fromOffset(x, y)
	end
end

local function layout()
	local size = drive.AbsoluteSize
	local W, H = size.X, size.Y
	if W < 50 or H < 50 then
		local cam = workspace.CurrentCamera
		if not cam then return end
		W = cam.ViewportSize.X
		H = cam.ViewportSize.Y - GuiService:GetGuiInset().Y
	end
	local short = math.min(W, H)
	local landscape = W > H
	local m = math.max(14, math.floor(short * 0.04))
	local u = math.clamp(short * (landscape and 0.24 or 0.19), 56, 120)

	-- make sure the whole bottom row fits with breathing room in the middle
	local function rowWidth(uu)
		local g = uu * 0.16
		return 2 * m + uu * 2 + g + uu * 0.95 * 2 + g + 28
	end
	while rowWidth(u) > W and u > 44 do
		u = u - 2
	end
	u = math.floor(u)
	local g = math.floor(u * 0.16)
	hitPad = math.floor(g * 0.4)
	local bottom = H - m

	-- steering, bottom left
	place(btnLeft, m, bottom - u, u, u)
	place(btnRight, m + u + g, bottom - u, u, u)

	-- pedals, bottom right (gas on the outside, taller, like a real pedal)
	local pw = math.floor(u * 0.95)
	local gasH = math.floor(u * 1.45)
	local brakeH = math.floor(u * 1.05)
	local gasX = W - m - pw
	local brakeX = gasX - g - pw
	place(btnGas, gasX, bottom - gasH, pw, gasH)
	place(btnBrake, brakeX, bottom - brakeH, pw, brakeH)
	-- nitro: above the brake pedal
	local nh = math.floor(u * 0.62)
	place(btnNitro, brakeX, bottom - brakeH - g - nh, pw, nh)

	-- get-off button: well above the pedals so you don't hit it by accident
	local ew, eh = math.floor(pw * 1.25), math.floor(u * 0.48)
	place(btnExit, W - m - ew, bottom - gasH - math.floor(u * 0.45) - eh, ew, eh)
	-- mod buttons: a small column above the steering buttons
	modLayout = { x = m, y = bottom - u - g, w = math.floor(u * 1.3), h = math.floor(u * 0.42) }

	-- speedometer
	local sw, sh = math.floor(u * 1.7), math.floor(u * 0.8)
	local leftEdge = m + 2 * u + g
	local free = brakeX - leftEdge
	if not padVisible then
		place(speedo, math.floor((W - sw) / 2), bottom - sh, sw, sh)
	elseif free >= sw + 2 * g then
		place(speedo, leftEdge + math.floor((free - sw) / 2), bottom - sh, sw, sh)
	else
		place(speedo, math.floor((W - sw) / 2), bottom - gasH - g - sh, sw, sh)
	end

	for c, f in pairs(cornerFactor) do
		local p = c.Parent
		if p then
			local s = p.AbsoluteSize
			local shortSide = math.min(s.X, s.Y)
			if shortSide < 2 then shortSide = u end
			c.CornerRadius = UDim.new(0, math.floor(shortSide * f))
		end
	end
end

drive:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

---------------------------------------------------------------------
-- Touch tracking (multi-touch; every finger is checked against every button each frame)
---------------------------------------------------------------------
local touches = {} -- [InputObject] = true

UserInputService.TouchStarted:Connect(function(touch)
	if drive.Enabled and padVisible then
		touches[touch] = true
	end
end)
UserInputService.TouchEnded:Connect(function(touch)
	touches[touch] = nil
end)

local function inside(btn, pos)
	local p, s = btn.AbsolutePosition, btn.AbsoluteSize
	return pos.X >= p.X - hitPad and pos.X <= p.X + s.X + hitPad
		and pos.Y >= p.Y - hitPad and pos.Y <= p.Y + s.Y + hitPad
end

local function setPressed(name, on)
	local c = controlsUI[name]
	if c.pressed == on then return end
	c.pressed = on
	local info = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(c.scale, info, { Scale = on and 0.92 or 1 }):Play()
	TweenService:Create(c.btn, info, { BackgroundTransparency = on and 0.05 or 0.3 }):Play()
	c.stroke.Color = on and c.accent or Color3.new(1, 1, 1)
	c.stroke.Transparency = on and 0 or 0.75
	c.stroke.Thickness = on and 3 or 2
end

local function readPad()
	local held = { Left = false, Right = false, Gas = false, Brake = false }
	if padVisible then
		for touch in pairs(touches) do
			local state = touch.UserInputState
			if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				touches[touch] = nil
			else
				local pos = Vector2.new(touch.Position.X, touch.Position.Y)
				for name, c in pairs(controlsUI) do
					if inside(c.btn, pos) then held[name] = true end
				end
			end
		end
	end
	for name in pairs(controlsUI) do
		setPressed(name, held[name])
	end
	local throttle = (held.Gas and 1 or 0) - (held.Brake and 1 or 0)
	local steer = (held.Right and 1 or 0) - (held.Left and 1 or 0)
	return throttle, steer
end

---------------------------------------------------------------------
-- Show / hide (and hide Roblox's own joystick + jump button while riding)
---------------------------------------------------------------------
local playerControls = nil
task.spawn(function()
	pcall(function()
		local playerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
		playerControls = playerModule:GetControls()
	end)
end)

local function setDefaultTouchControls(on)
	pcall(function() GuiService.TouchControlsEnabled = on end)
	if playerControls then
		pcall(function()
			if on then playerControls:Enable() else playerControls:Disable() end
		end)
	end
end

local function showDriveUI(on)
	local touch = UserInputService.TouchEnabled
	padVisible = on and touch
	pad.Visible = padVisible
	drive.Enabled = on
	if on then layout() end
	if touch then setDefaultTouchControls(not on) end
	if not on then
		table.clear(touches)
		for name in pairs(controlsUI) do setPressed(name, false) end
	end
end

-- Chuy's mods: small tap buttons (phones) + keys H / L / M (PC)
local modButtons = {}
local function modButton(name, label, color, action)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.25
	b.Text = label
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Visible = false
	b.Parent = pad
	local c = corner(b, 10)
	cornerFactor[c] = 0.3
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0.2, 0)
	p.PaddingBottom = UDim.new(0.2, 0)
	p.PaddingLeft = UDim.new(0.08, 0)
	p.PaddingRight = UDim.new(0.08, 0)
	p.Parent = b
	b.Activated:Connect(function() event:FireServer(action) end)
	table.insert(modButtons, { btn = b, attr = name })
	return b
end
modButton("Corneta", "CORNETA", Color3.fromRGB(150, 110, 20), "corneta")
modButton("Estrobos", "LUCES", Color3.fromRGB(30, 60, 160), "estrobos")
modButton("Bocinas", "MÚSICA", Color3.fromRGB(150, 30, 120), "bocinas")
local modLayout = { x = 0, y = 0, w = 0, h = 0 }

btnExit.Activated:Connect(function()
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
		humanoid.Jump = true
	end
end)

---------------------------------------------------------------------
-- Driving (runs on your own device so it feels instant)
---------------------------------------------------------------------
local speed, yaw = 0, 0
local pitch, roll = 0, 0 -- current body tilt (follows the ground)
local nitroCharge, nitroLeft, nitroKey = 1, 0, false -- 1 = full; nitroLeft = seconds of boost running
local overheat, lastThrottle, lastPop = 0, 0, 0
local function setNitroFx(on)
	pcall(function() event:FireServer("nitro", on) end)
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.N then nitroKey = true end
	if drivingSeat then
		if input.KeyCode == Enum.KeyCode.H then event:FireServer("corneta")
		elseif input.KeyCode == Enum.KeyCode.L then event:FireServer("estrobos")
		elseif input.KeyCode == Enum.KeyCode.M then event:FireServer("bocinas") end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.N then nitroKey = false end
end)
local drivingSeat = nil
local stuckTime = 0

local function stopDriving()
	if drivingSeat then
		local chassis = drivingSeat.Parent and drivingSeat.Parent:FindFirstChild("Chassis")
		local lv = chassis and chassis:FindFirstChild("DriveVelocity")
		if lv then lv.VectorVelocity = Vector3.zero end
	end
	if drivingSeat then
		local chassis = drivingSeat.Parent and drivingSeat.Parent:FindFirstChild("Chassis")
		local lv = chassis and chassis:FindFirstChild("DriveVelocity")
		if lv then lv.MaxAxesForce = Vector3.new(40000, 0, 40000) end -- parked: let gravity hold it
	end
	drivingSeat = nil
	speed = 0
	stuckTime = 0
	showDriveUI(false)
end

local barMax = CONFIG.MaxSpeed
local function updateSpeedo(throttle)
	local mph = (player:GetAttribute("Origin") or "") == "McAllen"
	-- 1 stud/second is about 1 km/h with Roblox's standard character scale
	local shown = math.abs(speed) * (mph and 0.621 or 1)
	speedText.Text = tostring(math.floor(shown + 0.5))
	unitText.Text = mph and "mph" or "km/h"

	local gear, gearColor
	if speed < -0.5 or (throttle < -0.05 and speed <= 0.5) then
		gear, gearColor = "R", RED
	elseif speed > 0.5 or throttle > 0.05 then
		gear, gearColor = "D", GREEN
	else
		gear, gearColor = "N", Color3.new(1, 1, 1)
	end
	gearText.Text = gear
	gearText.TextColor3 = gearColor

	local f = math.clamp(math.abs(speed) / barMax, 0, 1)
	barFill.Size = UDim2.new(f, 0, 1, 0)
	if f < 0.6 then
		barFill.BackgroundColor3 = GREEN:Lerp(AMBER, f / 0.6)
	else
		barFill.BackgroundColor3 = AMBER:Lerp(RED, (f - 0.6) / 0.4)
	end
end

RunService.Heartbeat:Connect(function(dt)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart

	if not (seat and seat:GetAttribute("IsMoped") and seat:GetAttribute("OwnerUserId") == player.UserId) then
		if drivingSeat then stopDriving() end
		return
	end

	local chassis = seat.Parent and seat.Parent:FindFirstChild("Chassis")
	local lv = chassis and chassis:FindFirstChild("DriveVelocity")
	local ao = chassis and chassis:FindFirstChild("DriveAlign")
	if not (lv and ao) then return end

	if drivingSeat ~= seat then
		-- just got on: start from the way the moped is facing
		drivingSeat = seat
		speed = 0
		local look = chassis.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch, roll = 0, 0
		nitroLeft = 0
		showDriveUI(true)
		local hasN = seat.Parent:GetAttribute("NitroPower") ~= nil
		btnNitro.Visible = hasN and padVisible
		local m0 = seat.Parent
		local keys = {}
		if hasN then table.insert(keys, "NITRO: Shift o N") end
		if m0:GetAttribute("Corneta") then table.insert(keys, "CORNETA: H") end
		if m0:GetAttribute("Estrobos") then table.insert(keys, "LUCES: L") end
		if m0:GetAttribute("Bocinas") then table.insert(keys, "MÚSICA: M") end
		if #keys > 0 and not UserInputService.TouchEnabled then localToast(table.concat(keys, " · ")) end
	end

	-- per-vehicle tuning (rentals carry their own numbers)
	local model = seat.Parent
	local maxSpeed = model:GetAttribute("MaxSpeed") or CONFIG.MaxSpeed
	local accel = model:GetAttribute("Accel") or CONFIG.Acceleration
	local rideHeight = model:GetAttribute("RideHeight") or CONFIG.RideHeight
	local halfLen = model:GetAttribute("HalfLength") or 2.1
	local tireGrip = model:GetAttribute("Grip") or 1
	barMax = maxSpeed

	-- keyboard / gamepad come through the seat; phone buttons override when pressed harder
	local throttle, steer = seat.ThrottleFloat, seat.SteerFloat
	local pt, ps = readPad()
	if math.abs(pt) > math.abs(throttle) then throttle = pt end
	if math.abs(ps) > math.abs(steer) then steer = ps end

	-- Chuy's mod buttons (phones)
	local row = 0
	for _, mb in ipairs(modButtons) do
		local show = padVisible and model:GetAttribute(mb.attr) == true
		mb.btn.Visible = show
		if show then
			mb.btn.Size = UDim2.fromOffset(modLayout.w, modLayout.h)
			mb.btn.Position = UDim2.fromOffset(modLayout.x + modLayout.w / 2, modLayout.y - row * (modLayout.h + 6) - modLayout.h / 2)
			row = row + 1
		end
	end
	-- overheated engine (nitro casero): slower for a while
	if overheat > 0 then
		overheat = overheat - dt
		maxSpeed = maxSpeed * 0.6
	end
	-- straight pipes: pop when you lift off the gas going fast
	if model:GetAttribute("EscapeDirecto") and lastThrottle > 0.5 and throttle < 0.1 and speed > maxSpeed * 0.55 and os.clock() - lastPop > 0.7 then
		lastPop = os.clock()
		event:FireServer("petardeo")
	end
	lastThrottle = throttle

	-- NITRO (garage upgrade): hold the button / Shift / N with a full tank
	local nPower = model:GetAttribute("NitroPower")
	btnNitro.Visible = nPower ~= nil and padVisible
	if nPower then
		local wants = nitroKey or (controlsUI.Nitro and controlsUI.Nitro.pressed)
		if nitroLeft <= 0 and wants and nitroCharge >= 1 and throttle > 0 then
			nitroLeft = model:GetAttribute("NitroTime") or 3
			nitroCharge = 0
			setNitroFx(true)
		end
		if nitroLeft > 0 then
			nitroLeft = nitroLeft - dt
			maxSpeed = maxSpeed * nPower
			accel = accel * (model:GetAttribute("NitroAccel") or 2)
			if nitroLeft <= 0 then
				setNitroFx(false)
				if model:GetAttribute("NitroCasero") and math.random() < 0.25 then
					overheat = 8
					event:FireServer("sobrecalentado")
				end
			end
		else
			nitroCharge = math.min(1, nitroCharge + dt / (model:GetAttribute("NitroRecharge") or 20))
		end
		if nitroLabel then
			nitroLabel.Text = nitroLeft > 0 and "¡NITRO!" or (nitroCharge >= 1 and "NITRO" or (math.floor(nitroCharge * 100) .. "%"))
		end
	end

	if throttle > 0.05 then
		if speed < 0 then
			speed = math.min(speed + CONFIG.Brake * dt, 0)
		else
			if speed > maxSpeed then
				speed = math.max(maxSpeed, speed - CONFIG.Coast * 1.5 * dt) -- coming down from nitro
			else
				speed = math.min(speed + accel * throttle * dt, maxSpeed)
			end
		end
	elseif throttle < -0.05 then
		if speed > 0 then
			speed = math.max(speed - CONFIG.Brake * dt, 0)
		else
			speed = math.max(speed + accel * throttle * dt, -CONFIG.ReverseSpeed)
		end
	else
		if speed > 0 then
			speed = math.max(speed - CONFIG.Coast * dt, 0)
		else
			speed = math.min(speed + CONFIG.Coast * dt, 0)
		end
	end

	-- steering: full grip from ~8 studs/s, gentler at top speed, a little even when stopped
	local frac = math.abs(speed) / maxSpeed
	local grip = math.max(math.clamp(math.abs(speed) / 8, 0, 1), CONFIG.TurnWhenStopped)
	grip = grip * (1 - (1 - CONFIG.TurnAtTopSpeed) * frac)
	local dir = speed >= -0.5 and 1 or -1 -- flips when reversing, like a real bike
	yaw = yaw - steer * CONFIG.TurnRate * grip * tireGrip * dir * dt

	local heading = CFrame.Angles(0, yaw, 0)

	-- hover suspension v7: find the ground under the front, back, left, right and middle
	local ignore = { model, char }
	local pos = chassis.Position
	local flat = CFrame.new(pos) * heading
	local halfW = model:GetAttribute("HalfWidth") or math.clamp(halfLen * 0.55, 1.1, 4)
	local baseY = pos.Y - rideHeight -- where the ground was last frame (about)
	-- a sample may be higher than a step only when it is part of a smooth slope (dunes, ramps, hills)
	local function sample(dx, dz)
		local off = math.max(math.abs(dx), math.abs(dz))
		local o = (flat * CFrame.new(dx, 0, dz)).Position + Vector3.new(0, CONFIG.StepUp + off * 0.9, 0)
		local y = solidGroundY(o, 60 + off, ignore)
		if y and y > baseY + rideHeight + CONFIG.StepUp + off * 0.85 then return nil end -- a wall, not a slope
		return y
	end
	local stepTop = baseY + rideHeight + CONFIG.StepUp -- tallest step it climbs without a slope
	local hc = sample(0, 0)
	local hf, hb = sample(0, -halfLen), sample(0, halfLen)
	local hl, hr = sample(-halfW, 0), sample(halfW, 0)

	-- along one axis: smooth slope -> tilt and ride the slope; step/curb/edge -> stay level, climb it
	local function axis(a, c, b, L)
		if a and b and c then
			local bend = c - (a + b) / 2
			if math.abs(bend) < 0.35 + 0.12 * L and math.abs(a - b) > 0.08 then
				return math.atan((a - b) / (2 * L)), math.max(c, (a + b) / 2), (a - b) / (2 * L)
			end
		end
		local m = c
		for _, v in ipairs({ a, b }) do if v and v <= stepTop and (not m or v > m) then m = v end end
		return 0, m, 0
	end
	local pT, yP, slope = axis(hf, hc, hb, halfLen)
	local rT, yR = axis(hr, hc, hl, halfW)
	local groundY = yP
	if yR and (not groundY or yR > groundY) then groundY = yR end

	local vy
	local curVY = chassis.AssemblyLinearVelocity.Y
	local g = workspace.Gravity
	local grounded = false
	if groundY then
		local err = (groundY + rideHeight) - pos.Y
		if err < -0.6 then
			vy = math.max(curVY - g * dt, err * 10, -90) -- falling off a ledge / flying off a crest
		else
			grounded = true
			-- follow the slope (feed-forward) + spring to the ride height
			local want = math.clamp(speed * slope + err * 12, -60, 55)
			-- the ground can't pull the vehicle down faster than gravity: that is a jump
			vy = math.max(want, curVY - g * 1.15 * dt)
			if vy > want + 0.5 then grounded = false end
		end
	else
		vy = math.max(curVY - g * dt, -90) -- nothing below: just fall
	end

	-- body tilt: match the ground when touching it, ease back slowly while flying
	pT = math.clamp(pT, -0.65, 0.65)
	rT = math.clamp(rT, -0.5, 0.5)
	if grounded then
		local k = math.min(1, dt * 9)
		pitch = pitch + (pT - pitch) * k
		roll = roll + (rT - roll) * k
		-- a bit slower up the dunes, a bit faster down
		speed = speed - g * math.sin(pitch) * (tireGrip > 1 and 0.05 or 0.12) * dt
		speed = math.clamp(speed, -CONFIG.ReverseSpeed * 1.2, maxSpeed * 1.12)
	else
		local k = math.min(1, dt * 1.6)
		pitch = pitch + (-0.05 - pitch) * k
		roll = roll + (0 - roll) * k
	end
	lv.MaxAxesForce = Vector3.new(40000, 80000, 40000)
	lv.VectorVelocity = heading.LookVector * speed + Vector3.new(0, vy, 0)

	-- unstick: gas held but not moving, or sitting below the ground -> pop back on top
	local flatVel = chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local buried = groundY and pos.Y < groundY + 0.3
	if (math.abs(throttle) > 0.3 and flatVel.Magnitude < 1.5) or buried then
		stuckTime = stuckTime + dt
	else
		stuckTime = 0
	end
	if stuckTime > (buried and 0.3 or 1.2) then
		stuckTime = 0
		local wallParams = RaycastParams.new()
		wallParams.FilterType = Enum.RaycastFilterType.Exclude
		wallParams.FilterDescendantsInstances = ignore
		pcall(function() wallParams.CollisionGroup = "Vehiculos" end)
		local dirSign = speed >= 0 and 1 or -1
		local wall = workspace:Raycast(pos + Vector3.new(0, 1.5, 0), heading.LookVector * 4 * dirSign, wallParams)
		if buried or not (wall and wall.Instance.CanCollide) then
			local topY = solidGroundY(pos + Vector3.new(0, 6, 0), 20, ignore) or pos.Y
			model:PivotTo(CFrame.new(pos.X, math.max(topY, groundY or topY) + rideHeight + 0.5, pos.Z) * heading)
			chassis.AssemblyLinearVelocity = Vector3.zero
		end
	end
	ao.CFrame = heading * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, roll - steer * (model:GetAttribute("Lean") or CONFIG.Lean) * math.clamp(frac, 0, 1))

	updateSpeedo(throttle)
end)

-- if the character resets while riding, put Roblox's controls back
player.CharacterAdded:Connect(function()
	if drivingSeat then stopDriving() end
end)
