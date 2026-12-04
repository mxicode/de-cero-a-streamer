--[[
  DE CERO A STREAMER - Futbol controls (client half of Futbol 1v1 v6.1 - joystick + chat stay visible in the match)

  WHERE IT GOES: StarterPlayer > StarterPlayerScripts > LocalScript named FutbolControls.
  Replace everything in it with this. Make sure there is only ONE copy of this LocalScript.

  DURING A SOCCER MATCH THE SCREEN SHOWS ONLY
   - top center: a slim score bar  (you  1 - 0  rival   time)
   - under it: a small chip that says who has the ball, and one short message line
   - bottom right: TIRAR (shoot, hold for power) and ROBAR (tackle)
   - a short hint at the bottom for the first few seconds
  Everything else of the game (TIENDA, MOTO, GUARDAR, stream HUD) is hidden and comes back when the match ends.
  PC: F or left click = shoot, E = tackle.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("FutbolRemote")
local playerGui = player:WaitForChild("PlayerGui")

local CHARGE_TIME = 0.9   -- seconds of holding for a full-power shot
local TACKLE_CD = 1.5     -- keep in step with CONFIG.TackleCooldown on the server
local HINT_SECONDS = 7    -- how long the control hint stays on screen
local MSG_SECONDS = 2.2   -- how long each message stays

local PANEL = Color3.fromRGB(18, 20, 26)
local RED = Color3.fromRGB(235, 70, 70)
local BLUE = Color3.fromRGB(50, 120, 235)
local GREEN = Color3.fromRGB(60, 200, 110)
local GRAY = Color3.fromRGB(150, 155, 165)

-- remove an old copy of this screen if the script was reloaded
local oldGui = playerGui:FindFirstChild("FutbolControles")
if oldGui then oldGui:Destroy() end

---------------------------------------------------------------------
-- UI
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "FutbolControles"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 100
gui.Enabled = false
gui.Parent = playerGui

local function round(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
	return c
end

-- score bar (top center, slim)
local scoreBar = Instance.new("Frame")
scoreBar.AnchorPoint = Vector2.new(0.5, 0)
scoreBar.Position = UDim2.new(0.5, 0, 0, 6)
scoreBar.Size = UDim2.fromOffset(380, 34)
scoreBar.BackgroundColor3 = PANEL
scoreBar.BackgroundTransparency = 0.25
scoreBar.Parent = gui
round(scoreBar, 17)

local score = Instance.new("TextLabel")
score.Size = UDim2.fromScale(1, 1)
score.BackgroundTransparency = 1
score.TextColor3 = Color3.new(1, 1, 1)
score.Font = Enum.Font.GothamBold
score.TextSize = 18
score.Text = ""
score.Parent = scoreBar

-- who has the ball (small chip under the score)
local chip = Instance.new("Frame")
chip.AnchorPoint = Vector2.new(0.5, 0)
chip.Position = UDim2.new(0.5, 0, 0, 46)
chip.Size = UDim2.fromOffset(190, 22)
chip.BackgroundColor3 = PANEL
chip.BackgroundTransparency = 0.35
chip.Parent = gui
round(chip, 11)

local chipDot = Instance.new("Frame")
chipDot.AnchorPoint = Vector2.new(0, 0.5)
chipDot.Position = UDim2.new(0, 9, 0.5, 0)
chipDot.Size = UDim2.fromOffset(10, 10)
chipDot.BackgroundColor3 = GRAY
chipDot.Parent = chip
round(chipDot, 5)

local chipText = Instance.new("TextLabel")
chipText.Position = UDim2.new(0, 26, 0, 0)
chipText.Size = UDim2.new(1, -30, 1, 0)
chipText.BackgroundTransparency = 1
chipText.TextXAlignment = Enum.TextXAlignment.Left
chipText.TextColor3 = Color3.new(1, 1, 1)
chipText.Font = Enum.Font.GothamMedium
chipText.TextSize = 13
chipText.Text = "Balón libre"
chipText.Parent = chip

-- arrow that points toward the goal you attack (turns as you turn the camera)
local arrow = Instance.new("TextLabel")
arrow.AnchorPoint = Vector2.new(0.5, 0.5)
arrow.Position = UDim2.new(0.5, 118, 0, 57)
arrow.Size = UDim2.fromOffset(30, 30)
arrow.BackgroundColor3 = PANEL
arrow.BackgroundTransparency = 0.3
arrow.TextColor3 = GREEN
arrow.Font = Enum.Font.GothamBlack
arrow.TextSize = 20
arrow.Text = "▲"
arrow.Parent = gui
round(arrow, 15)

-- one short message line (goals, steals...)
local msg = Instance.new("TextLabel")
msg.AnchorPoint = Vector2.new(0.5, 0)
msg.Position = UDim2.new(0.5, 0, 0, 74)
msg.Size = UDim2.fromOffset(340, 26)
msg.BackgroundColor3 = PANEL
msg.BackgroundTransparency = 0.3
msg.TextColor3 = Color3.new(1, 1, 1)
msg.Font = Enum.Font.GothamBold
msg.TextSize = 16
msg.Text = ""
msg.Visible = false
msg.Parent = gui
round(msg, 13)

-- control hint (bottom center, only for the first seconds)
local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 1, -14)
hint.Size = UDim2.fromOffset(420, 24)
hint.BackgroundColor3 = PANEL
hint.BackgroundTransparency = 0.4
hint.TextColor3 = Color3.fromRGB(235, 235, 235)
hint.Font = Enum.Font.Gotham
hint.TextSize = 14
hint.Text = UserInputService.TouchEnabled
	and "Ataca la portería VERDE  ·  TIRAR: mantén = fuerza  ·  ROBAR: quita el balón"
	or "Ataca la portería VERDE  ·  F / clic: tirar  ·  E: robar"
hint.Parent = gui
round(hint, 12)

-- buttons (bottom right)
local function makeButton(name, text, color, size, pos, textSize)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = pos
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.15
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = textSize
	b.AutoButtonColor = false
	b.Active = true
	b.Parent = gui
	round(b, size)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.new(1, 1, 1)
	st.Transparency = 0.4
	st.Parent = b
	return b
end

local shootBtn = makeButton("Tirar", "TIRAR", RED, 104, UDim2.new(1, -80, 1, -110), 22)
local tackleBtn = makeButton("Robar", "ROBAR", BLUE, 78, UDim2.new(1, -178, 1, -70), 16)

-- power bar under TIRAR
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.new(1, -80, 1, -50)
barBack.Size = UDim2.fromOffset(104, 8)
barBack.BackgroundColor3 = PANEL
barBack.BackgroundTransparency = 0.3
barBack.Parent = gui
round(barBack, 4)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = Color3.fromRGB(255, 190, 40)
barFill.BorderSizePixel = 0
barFill.Parent = barBack
round(barFill, 4)

---------------------------------------------------------------------
-- Hide the rest of the game's screens during the match
---------------------------------------------------------------------
local hidden = {}
local KEEP_VISIBLE = { TouchGui = true, StreamHUD = true, StreamHUDv2 = true }
local function hideOthers()
	for _, g in ipairs(playerGui:GetChildren()) do
		-- never hide Roblox's joystick (TouchGui) or the stream chat (StreamHUD)
		local keep = KEEP_VISIBLE[g.Name] or g.Name:find("^StreamHUD")
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and not keep then
			hidden[g] = true
			g.Enabled = false
		end
	end
end
local function restoreOthers()
	for g in pairs(hidden) do
		if g.Parent then g.Enabled = true end
	end
	table.clear(hidden)
end

local hiddenWorld = {}
local function hideWorldLabels()
	-- the stands' signs and the name tags over your head only get in the way during a match
	local function hideIn(root)
		if not root then return end
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BillboardGui") and d.Enabled then
				hiddenWorld[d] = true
				d.Enabled = false
			end
		end
	end
	hideIn(Workspace:FindFirstChild("Futbol1v1"))
	hideIn(player.Character)
end
local function restoreWorldLabels()
	for d in pairs(hiddenWorld) do
		if d.Parent then d.Enabled = true end
	end
	table.clear(hiddenWorld)
end

---------------------------------------------------------------------
-- Shooting + tackle
---------------------------------------------------------------------
local inMatch = false
local charging = false
local chargeStart = 0
local activeInput = nil

local function beginCharge()
	if not inMatch or charging then return end
	charging = true
	chargeStart = os.clock()
end

local function release()
	if not charging then return end
	charging = false
	local c = math.clamp((os.clock() - chargeStart) / CHARGE_TIME, 0, 1)
	barFill.Size = UDim2.fromScale(0, 1)
	shootBtn.BackgroundColor3 = RED
	remote:FireServer("shoot", c)
end

local lastTackle = 0
local function doTackle()
	if not inMatch then return end
	local now = os.clock()
	if now - lastTackle < TACKLE_CD then return end
	lastTackle = now
	remote:FireServer("tackle")
	tackleBtn.BackgroundTransparency = 0.65
	task.delay(TACKLE_CD, function() tackleBtn.BackgroundTransparency = 0.15 end)
end
tackleBtn.Activated:Connect(doTackle)

shootBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		activeInput = input
		beginCharge()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not inMatch then return end
	if input.KeyCode == Enum.KeyCode.E then
		doTackle()
	elseif input.KeyCode == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
		activeInput = input
		beginCharge()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == activeInput then
		activeInput = nil
		release()
	elseif input.KeyCode == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 then
		release()
	end
end)

RunService.RenderStepped:Connect(function()
	if charging then
		local c = math.clamp((os.clock() - chargeStart) / CHARGE_TIME, 0, 1)
		barFill.Size = UDim2.fromScale(c, 1)
		shootBtn.BackgroundColor3 = Color3.fromRGB(235, 70 + math.floor(120 * c), 70)
	end
end)

-- the tackle lunge runs here because you own your character
local lungeUntil = 0
local lungeVec = Vector3.zero
RunService.Heartbeat:Connect(function()
	if os.clock() < lungeUntil then
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(lungeVec.X, v.Y, lungeVec.Z)
		end
	end
end)

---------------------------------------------------------------------
-- Messages from the server
---------------------------------------------------------------------
local msgId = 0
local function showMessage(text)
	msgId = msgId + 1
	local my = msgId
	msg.Text = text
	msg.Size = UDim2.fromOffset(math.clamp(#text * 9 + 40, 200, 420), 26)
	msg.Visible = true
	task.delay(MSG_SECONDS, function()
		if msgId == my then msg.Visible = false end
	end)
end

local function setOwner(who)
	if who == "player" then
		chipDot.BackgroundColor3 = GREEN
		chipText.Text = "Tienes el balón"
	elseif who == "npc" then
		chipDot.BackgroundColor3 = RED
		chipText.Text = "Lo tiene el rival"
	else
		chipDot.BackgroundColor3 = GRAY
		chipText.Text = "Balón libre"
	end
end

local goalPos = nil

RunService.RenderStepped:Connect(function()
	if not inMatch or not goalPos then return end
	local cam = Workspace.CurrentCamera
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not cam or not root then return end
	local to = goalPos - root.Position
	to = Vector3.new(to.X, 0, to.Z)
	if to.Magnitude < 0.1 then return end
	local look = cam.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	if look.Magnitude < 0.01 then return end
	look = look.Unit
	local right = look:Cross(Vector3.yAxis)
	local ang = math.deg(math.atan2(to.Unit:Dot(right), to.Unit:Dot(look)))
	arrow.Rotation = ang
end)

-- turn the camera to face the goal you attack (every kickoff)
local function faceGoal()
	local cam = Workspace.CurrentCamera
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not cam or not root or not goalPos then return end
	local dir = goalPos - root.Position
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.1 then return end
	dir = dir.Unit
	local pos = root.Position
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(pos - dir * 14 + Vector3.new(0, 7, 0), pos + dir * 20 + Vector3.new(0, 2, 0))
	RunService.RenderStepped:Wait()
	cam.CameraType = Enum.CameraType.Custom
end

local hintId = 0
remote.OnClientEvent:Connect(function(kind, a, b)
	if kind == "match" then
		if a then
			inMatch = true
			if b and b.goalR then goalPos = Vector3.new(b.goalR, b.top or 0, b.cz) end
			hideOthers()
			hideWorldLabels()
			gui.Enabled = true
			msg.Visible = false
			setOwner("none")
			hint.Visible = true
			hintId = hintId + 1
			local my = hintId
			task.delay(HINT_SECONDS, function()
				if hintId == my then hint.Visible = false end
			end)
		else
			inMatch = false
			charging = false
			activeInput = nil
			gui.Enabled = false
			barFill.Size = UDim2.fromScale(0, 1)
			restoreOthers()
			restoreWorldLabels()
			goalPos = nil
		end
	elseif kind == "score" then
		score.Text = a
	elseif kind == "msg" then
		showMessage(a)
	elseif kind == "own" then
		setOwner(a)
	elseif kind == "kickoff" then
		task.delay(0.15, faceGoal)
	elseif kind == "lunge" then
		lungeVec = a
		lungeUntil = os.clock() + 0.18
	end
end)

-- tell the server the controls are loaded (it will not start a match without this)
remote:FireServer("ready")