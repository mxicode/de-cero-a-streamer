-- Home Run Derby (client): swing input, camera behind home plate, scoreboard.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("HomeRunDerby")
local swingRemote = remotes:WaitForChild("Swing")
local stateRemote = remotes:WaitForChild("State")

---------------------------------------------------------------- HUD
local gui = Instance.new("ScreenGui")
gui.Name = "DerbyHUD"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeLabel(name, y, h)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.new(0.5, 0, y, 0)
	l.Size = UDim2.new(0.8, 0, 0, h)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.3
	l.Text = ""
	l.Parent = gui
	return l
end
local scoreLabel = makeLabel("Score", 0.03, 44)
local msgLabel = makeLabel("Message", 0.78, 56)

---------------------------------------------------------------- camera + swing input
local camera = Workspace.CurrentCamera
local active = false
local baseCF

local function onSwing(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		swingRemote:FireServer()
	end
	return Enum.ContextActionResult.Sink
end

local function enable(cf)
	baseCF = cf
	if active then return end
	active = true
	camera.CameraType = Enum.CameraType.Scriptable
	ContextActionService:BindAction("DerbySwing", onSwing, true, Enum.KeyCode.Space, Enum.UserInputType.MouseButton1)
	ContextActionService:SetTitle("DerbySwing", "SWING")
	RunService:BindToRenderStep("DerbyCamera", Enum.RenderPriority.Camera.Value + 1, function()
		local ball = Workspace:FindFirstChild("DerbyBall_" .. player.UserId)
		camera.CFrame = ball and CFrame.lookAt(baseCF.Position, ball.Position) or baseCF
	end)
end

local function disable()
	if not active then return end
	active = false
	RunService:UnbindFromRenderStep("DerbyCamera")
	ContextActionService:UnbindAction("DerbySwing")
	camera.CameraType = Enum.CameraType.Custom
end

---------------------------------------------------------------- server messages
stateRemote.OnClientEvent:Connect(function(d)
	gui.Enabled = true

	if d.busy then
		scoreLabel.Text = ""
		msgLabel.Text = d.msg
		task.delay(3, function()
			if not active then gui.Enabled = false end
		end)
		return
	end

	if d.active then
		enable(d.cam)
		scoreLabel.Text = ("HR %d    OUTS %d/%d    LONGEST %d ft"):format(d.hr, d.outs, d.maxOuts, d.longest)
		msgLabel.Text = d.msg
	else
		disable()
		scoreLabel.Text = ("FINAL: %d HR    LONGEST %d ft"):format(d.hr, d.longest)
		msgLabel.Text = "Derby over!"
		task.delay(5, function()
			if not active then gui.Enabled = false end
		end)
	end
end)
