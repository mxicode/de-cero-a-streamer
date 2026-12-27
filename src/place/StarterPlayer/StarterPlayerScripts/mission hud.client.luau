--[[
  DE CERO A STREAMER - Mission HUD v2 (client)

  WHERE IT GOES: StarterPlayer > StarterPlayerScripts > LocalScript > paste this.

  - Side picker on first join ("¿De dónde eres?")
  - Mission status, countdown, pop-up messages, green beacon on your next stop
  - Opens both garitas just for you once your fight unlocks, or for everyone on fight day
  - TIENDA button: game passes + developer products (IDs come from the server CONFIG)

  v2.1: the mission text and its clock fit between the EN VIVO panel and the BAJAR / MENÚ buttons on phones (they were
  half hidden behind them); the side picker and the store are on top of the chat and the driving screen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("MissionEvent")
local Ui = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Vehicle"):WaitForChild("Ui"))

---------------------------------------------------------------------
-- UI basics
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "MissionHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
-- windows (the store, the side picker) go in front of the stream panel, the chat and the driving screen
local windows = Instance.new("ScreenGui")
windows.Name = "MissionWindows"
windows.ResetOnSpawn = false
windows.DisplayOrder = 28
windows.Parent = gui.Parent
local messages = Instance.new("ScreenGui") -- the green messages: in front of the chat, behind the windows
messages.Name = "MissionMessages"
messages.ResetOnSpawn = false
messages.DisplayOrder = 21
messages.Parent = gui.Parent

local function corner(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = obj
end

local function makeLabel(name, pos, size, textSize)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = pos
	l.Size = size
	l.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
	l.BackgroundTransparency = 0.25
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextSize = textSize
	l.TextWrapped = true
	l.Visible = false
	corner(l)
	l.Parent = gui
	return l
end

local statusLabel = makeLabel("Status", UDim2.new(0.5, 0, 0, 12), UDim2.new(0, 360, 0, 40), 18)
local timerLabel = makeLabel("Timer", UDim2.new(0.5, 0, 0, 58), UDim2.new(0, 110, 0, 32), 20)
timerLabel.TextColor3 = Color3.fromRGB(255, 220, 90)
statusLabel.TextScaled = true
do
	local most, pad = Instance.new("UITextSizeConstraint"), Instance.new("UIPadding")
	most.MaxTextSize, most.Parent = 18, statusLabel
	pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, 8), UDim.new(0, 8), statusLabel
end
local function placeStatus()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local sky = Ui.sky(gui.AbsoluteSize.X > 50 and gui.AbsoluteSize.X or cam.ViewportSize.X, cam.ViewportSize)
	local k = sky.k
	statusLabel.Position, statusLabel.Size = UDim2.fromOffset(sky.x, sky.y + 22 * k), UDim2.fromOffset(math.min(sky.w, 360), 40 * k)
	timerLabel.Position, timerLabel.Size, timerLabel.TextSize = UDim2.fromOffset(sky.x, sky.y + 65 * k), UDim2.fromOffset(110, 32 * k), 20 * k
end
placeStatus()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeStatus)

local toastHolder = Instance.new("Frame")
toastHolder.Name = "Toasts"
toastHolder.AnchorPoint = Vector2.new(0.5, 1)
toastHolder.Position = UDim2.new(0.5, 0, 1, -110)
toastHolder.Size = UDim2.new(0, 420, 0, 220)
toastHolder.BackgroundTransparency = 1
toastHolder.Parent = messages
local layout = Instance.new("UIListLayout")
layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = toastHolder

-- while driving they go above the gauges, between the chat and the pedals (see Ui.plan); on foot, next to the chat
local function placeToasts()
	local drive = gui.Parent:FindFirstChild("DriveControls")
	local spot = drive and drive.Enabled and drive:GetAttribute("Talk")
	if spot then
		toastHolder.Position, toastHolder.Size = UDim2.fromOffset(spot.X, spot.Z), UDim2.fromOffset(spot.Y, 220)
	else
		local W, cam = messages.AbsoluteSize.X, workspace.CurrentCamera
		local x, w = W / 2, math.min(420, W - 24)
		if cam and W > cam.ViewportSize.Y then x, w = Ui.between(W, Ui.chat(cam.ViewportSize) + 8, W - 12) end
		if W <= 50 then x, w = W / 2, 420 end
		toastHolder.Position, toastHolder.Size = UDim2.new(0, x, 1, -110), UDim2.fromOffset(w, 220)
	end
end

local toastCount = 0
local function toast(text)
	placeToasts()
	toastCount = toastCount + 1
	local t = Instance.new("TextLabel")
	t.LayoutOrder = toastCount
	t.Size = UDim2.new(1, 0, 0, 40)
	t.BackgroundColor3 = Color3.fromRGB(0, 160, 95)
	t.BackgroundTransparency = 0.1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextWrapped = true
	t.Text = text
	corner(t)
	local most, pad = Instance.new("UITextSizeConstraint"), Instance.new("UIPadding")
	most.MaxTextSize, most.Parent = 17, t
	pad.PaddingLeft, pad.PaddingRight, pad.Parent = UDim.new(0, 8), UDim.new(0, 8), t
	t.Parent = toastHolder
	task.delay(4, function() t:Destroy() end)
end

---------------------------------------------------------------------
-- Side picker
---------------------------------------------------------------------
local pick = Instance.new("Frame")
pick.Name = "SidePicker"
pick.Size = UDim2.new(1, 0, 1, 0)
pick.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
pick.BackgroundTransparency = 0.15
pick.Visible = false
pick.ZIndex = 10
pick.Parent = windows

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0.12, 0)
title.Position = UDim2.new(0, 0, 0.08, 0)
title.BackgroundTransparency = 1
title.Text = "¿POCHO O PLEBE?"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.ZIndex = 11
title.Parent = pick

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1, 0, 0.05, 0)
subtitle.Position = UDim2.new(0, 0, 0.2, 0)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Elige tu lado. Tu lado decide tu historia. No hay vuelta atrás."
subtitle.TextColor3 = Color3.fromRGB(200, 200, 200)
subtitle.Font = Enum.Font.GothamBold
subtitle.TextScaled = true
subtitle.ZIndex = 11
subtitle.Parent = pick

local function sideButton(side, xScale, color)
	local b = Instance.new("TextButton")
	b.Name = "Pick_" .. side
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(xScale, 0, 0.32, 0)
	b.Size = UDim2.new(0.4, 0, 0.5, 0)
	b.BackgroundColor3 = color
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextScaled = true
	b.ZIndex = 11
	corner(b, 18)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.Parent = b
	b.Parent = pick
	b.Activated:Connect(function()
		pick.Visible = false
		event:FireServer("pickSide", side)
	end)
	return b
end

local btnA = sideButton("McAllen", 0.27, Color3.fromRGB(230, 110, 30))
local btnB = sideButton("Mochis", 0.73, Color3.fromRGB(60, 170, 70))

local function buttonText(side)
	local other = side == "McAllen" and "Mochis" or "McAllen"
	local titleText = event:GetAttribute("Title_" .. side) or side
	local town = event:GetAttribute("Town_" .. side) or side
	local rival = event:GetAttribute("Name_" .. other) or "?"
	return string.upper(titleText) .. "\n" .. town .. "\nTu rival: " .. rival
end

local function refreshPick()
	local loaded = player:GetAttribute("Loaded") == true
	local origin = player:GetAttribute("Origin") or ""
	if loaded and origin == "" then
		btnA.Text = buttonText("McAllen")
		btnB.Text = buttonText("Mochis")
		pick.Visible = true
	else
		pick.Visible = false
	end
end
player:GetAttributeChangedSignal("Loaded"):Connect(refreshPick)
player:GetAttributeChangedSignal("Origin"):Connect(refreshPick)
refreshPick()

---------------------------------------------------------------------
-- Waypoint beacon (only this player sees it)
---------------------------------------------------------------------
local beacon = Instance.new("Part")
beacon.Name = "MissionBeacon"
beacon.Anchored = true
beacon.CanCollide = false
beacon.CanQuery = false
beacon.CastShadow = false
beacon.Shape = Enum.PartType.Cylinder
beacon.Size = Vector3.new(120, 8, 8)
beacon.Material = Enum.Material.Neon
beacon.Color = Color3.fromRGB(0, 255, 140)
beacon.Transparency = 0.45

local beaconBase = Instance.new("Part")
beaconBase.Name = "MissionBeaconAnchor"
beaconBase.Anchored = true
beaconBase.CanCollide = false
beaconBase.CanQuery = false
beaconBase.Transparency = 1
beaconBase.Size = Vector3.new(1, 1, 1)

local beaconGui = Instance.new("BillboardGui")
beaconGui.Size = UDim2.new(0, 160, 0, 40)
beaconGui.StudsOffset = Vector3.new(0, 8, 0)
beaconGui.AlwaysOnTop = true
beaconGui.LightInfluence = 0
beaconGui.Adornee = beaconBase
beaconGui.Parent = beaconBase
local distLabel = Instance.new("TextLabel")
distLabel.Size = UDim2.new(1, 0, 1, 0)
distLabel.BackgroundTransparency = 1
distLabel.TextColor3 = Color3.new(1, 1, 1)
distLabel.TextStrokeTransparency = 0.2
distLabel.Font = Enum.Font.GothamBlack
distLabel.TextScaled = true
distLabel.Parent = beaconGui

local target = nil
local function setWaypoint(pos)
	target = pos
	if pos then
		beacon.CFrame = CFrame.new(pos.X, 60, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
		beaconBase.Position = Vector3.new(pos.X, 4, pos.Z)
		beacon.Parent = workspace
		beaconBase.Parent = workspace
	else
		beacon.Parent = nil
		beaconBase.Parent = nil
	end
end

---------------------------------------------------------------------
-- Timer + distance
---------------------------------------------------------------------
local deadline = nil
RunService.Heartbeat:Connect(function()
	if deadline then
		local left = math.max(0, math.ceil(deadline - os.clock()))
		timerLabel.Text = string.format("%d:%02d", math.floor(left / 60), left % 60)
		timerLabel.Visible = true
	else
		timerLabel.Visible = false
	end
	if target then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local dx, dz = root.Position.X - target.X, root.Position.Z - target.Z
			distLabel.Text = "Destino · " .. math.floor(math.sqrt(dx * dx + dz * dz)) .. "m"
		end
	end
end)

---------------------------------------------------------------------
-- Messages from the server
---------------------------------------------------------------------
event.OnClientEvent:Connect(function(kind, payload)
	if kind == "toast" then
		toast(payload)
	elseif kind == "status" then
		statusLabel.Text = payload
		statusLabel.Visible = true
	elseif kind == "timer" then
		deadline = os.clock() + payload
	elseif kind == "waypoint" then
		setWaypoint(payload)
	elseif kind == "clear" then
		statusLabel.Visible = false
		deadline = nil
		setWaypoint(nil)
	end
end)

---------------------------------------------------------------------
-- Tienda (shop)
---------------------------------------------------------------------
local shopButton = Instance.new("TextButton")
shopButton.Name = "ShopButton"
shopButton.AnchorPoint = Vector2.new(0, 0.5)
shopButton.Position = UDim2.new(0, 12, 0.5, 0)
shopButton.Size = UDim2.new(0, 96, 0, 44)
shopButton.BackgroundColor3 = Color3.fromRGB(255, 190, 40)
shopButton.TextColor3 = Color3.fromRGB(30, 20, 0)
shopButton.Font = Enum.Font.GothamBlack
shopButton.TextSize = 18
shopButton.Text = "TIENDA"
corner(shopButton)
shopButton.Parent = gui

local shop = Instance.new("Frame")
shop.Name = "Shop"
shop.AnchorPoint = Vector2.new(0.5, 0.5)
shop.Position = UDim2.new(0.5, 0, 0.5, 0)
shop.Size = UDim2.new(0, 420, 0.75, 0)
shop.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
shop.BackgroundTransparency = 0.05
shop.Visible = false
shop.ZIndex = 5
shop.Active = true
corner(shop, 14)
CollectionService:AddTag(shop, "SobreManejo") -- fingers on it do not steer (see Vehicle > Controls)
shop.Parent = windows

local shopTitle = Instance.new("TextLabel")
shopTitle.Size = UDim2.new(1, -60, 0, 44)
shopTitle.Position = UDim2.new(0, 16, 0, 6)
shopTitle.BackgroundTransparency = 1
shopTitle.Text = "TIENDA"
shopTitle.TextXAlignment = Enum.TextXAlignment.Left
shopTitle.TextColor3 = Color3.fromRGB(255, 190, 40)
shopTitle.Font = Enum.Font.GothamBlack
shopTitle.TextSize = 24
shopTitle.ZIndex = 6
shopTitle.Parent = shop

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 36, 0, 36)
closeBtn.Position = UDim2.new(1, -46, 0, 10)
closeBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.TextSize = 18
closeBtn.ZIndex = 6
corner(closeBtn, 8)
closeBtn.Parent = shop

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -24, 1, -64)
list.Position = UDim2.new(0, 12, 0, 56)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.ZIndex = 6
list.Parent = shop
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local rows = {} -- key -> { row, buyBtn, item }

local function refreshRows()
	for _, r in pairs(rows) do
		local item = r.item
		if item.kind == "pass" and player:GetAttribute("Pass_" .. item.key) == true then
			r.buyBtn.Text = "Tuyo ✓"
			r.buyBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
		end
		if item.once then
			r.row.Visible = player:GetAttribute("StarterBought") ~= true
		end
	end
end

local function buildShop()
	local raw = event:GetAttribute("Shop")
	if not raw then return end
	local ok, items = pcall(function() return HttpService:JSONDecode(raw) end)
	if not ok then return end
	for i, item in ipairs(items) do
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, 70)
		row.BackgroundColor3 = item.once and Color3.fromRGB(70, 45, 10) or Color3.fromRGB(35, 35, 44)
		row.ZIndex = 6
		corner(row)
		row.Parent = list

		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -130, 0, 28)
		t.Position = UDim2.new(0, 12, 0, 8)
		t.BackgroundTransparency = 1
		t.Text = item.title
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Font = Enum.Font.GothamBlack
		t.TextSize = 18
		t.ZIndex = 7
		t.Parent = row

		local dsc = Instance.new("TextLabel")
		dsc.Size = UDim2.new(1, -130, 0, 28)
		dsc.Position = UDim2.new(0, 12, 0, 36)
		dsc.BackgroundTransparency = 1
		dsc.Text = item.desc
		dsc.TextXAlignment = Enum.TextXAlignment.Left
		dsc.TextWrapped = true
		dsc.TextColor3 = Color3.fromRGB(190, 190, 200)
		dsc.Font = Enum.Font.Gotham
		dsc.TextSize = 13
		dsc.ZIndex = 7
		dsc.Parent = row

		local buy = Instance.new("TextButton")
		buy.Size = UDim2.new(0, 104, 0, 40)
		buy.Position = UDim2.new(1, -114, 0.5, -20)
		buy.BackgroundColor3 = Color3.fromRGB(0, 170, 100)
		buy.TextColor3 = Color3.new(1, 1, 1)
		buy.Font = Enum.Font.GothamBlack
		buy.TextSize = 15
		buy.Text = "..."
		buy.ZIndex = 7
		corner(buy, 8)
		buy.Parent = row

		rows[item.key] = { row = row, buyBtn = buy, item = item }

		if item.id == 0 then
			buy.Text = "Falta ID"
			buy.BackgroundColor3 = Color3.fromRGB(120, 60, 60)
		else
			task.spawn(function()
				local infoType = item.kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product
				local okInfo, info = pcall(function()
					return MarketplaceService:GetProductInfo(item.id, infoType)
				end)
				if okInfo and info and info.PriceInRobux and buy.Text == "..." then
					buy.Text = "R$ " .. info.PriceInRobux
				elseif buy.Text == "..." then
					buy.Text = "Comprar"
				end
			end)
		end

		buy.Activated:Connect(function()
			if item.id == 0 then return end
			if item.kind == "pass" then
				if player:GetAttribute("Pass_" .. item.key) == true then return end
				MarketplaceService:PromptGamePassPurchase(player, item.id)
			else
				MarketplaceService:PromptProductPurchase(player, item.id)
			end
		end)
	end
	refreshRows()
end

buildShop()
event:GetAttributeChangedSignal("Shop"):Connect(function()
	if next(rows) == nil then buildShop() end
end)
player:GetAttributeChangedSignal("Pass_DoubleCash"):Connect(refreshRows)
player:GetAttributeChangedSignal("Pass_VIPGym"):Connect(refreshRows)
player:GetAttributeChangedSignal("StarterBought"):Connect(refreshRows)

shopButton.Activated:Connect(function()
	if pick.Visible then return end
	shop.Visible = not shop.Visible
end)
closeBtn.Activated:Connect(function() shop.Visible = false end)

---------------------------------------------------------------------
-- Garitas: open for this player when their fight unlocks, or for everyone on fight day
---------------------------------------------------------------------
local function updateGates()
	local open = player:GetAttribute("ArenaOpen") == true or event:GetAttribute("FightDay") == true
	for _, gate in ipairs(CollectionService:GetTagged("BorderGate")) do
		gate.CanCollide = not open
		gate.Transparency = open and 0.8 or 0
		gate.Color = open and Color3.fromRGB(60, 200, 90) or Color3.fromRGB(200, 40, 40)
	end
end

player:GetAttributeChangedSignal("ArenaOpen"):Connect(updateGates)
event:GetAttributeChangedSignal("FightDay"):Connect(updateGates)
CollectionService:GetInstanceAddedSignal("BorderGate"):Connect(updateGates)
updateGates()
