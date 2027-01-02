--[[
  DE CERO A STREAMER - HudMenu (LocalScript) v1.4
  WHERE IT GOES: StarterPlayer > StarterPlayerScripts, new LocalScript named "HudMenu".
  REPLACES HudDeclutter and TagLift: delete both of those.

  TOP-RIGHT
   - One yellow MENÚ button. Tap it and a small menu drops down with:
       TIENDA (the store), MOTO / GUARDAR, CABALLO / GUARDAR, TROCA / GUARDAR, TOP (the best of the week)
     Tapping any of them does what it always did, then the menu closes.
   - BAJAR (get off) sits right next to it while you drive.
  LEFT SIDE is left free for the stream chat (StreamHUD v2.1 makes the chat taller).
  Your own EN VIVO / name tag over your head is hidden ON YOUR SCREEN ONLY (others still see it).
  Set HIDE_MY_TAGS = false to see it again.

  It finds the buttons by name/text, so you don't have to edit the vehicle scripts.

  v1.4: TOP, the boards of the plaza (src/client/TopSemana).
  v1.3: the horse.
  v1.2: the lines and the arrow of the button are drawn (Shared > Icons): phones have no letters for them and showed
        empty boxes. Fingers on the open menu no longer press the pedals underneath.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Icons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local HIDE_MY_TAGS = true
local YELLOW = Color3.fromRGB(255, 190, 30)
local DARK = Color3.fromRGB(20, 20, 26)

local old = playerGui:FindFirstChild("HudMenu")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "HudMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

-- main TIENDA button
local menuBtn = Instance.new("TextButton")
menuBtn.Name = "MenuTienda"
menuBtn.AnchorPoint = Vector2.new(1, 0)
menuBtn.Position = UDim2.new(1, -12, 0, 8)
menuBtn.Size = UDim2.fromOffset(124, 42)
menuBtn.BackgroundColor3 = YELLOW
menuBtn.Font = Enum.Font.GothamBlack
menuBtn.TextSize = 18
menuBtn.TextColor3 = DARK
menuBtn.Text = "MENÚ"
corner(menuBtn, 10)
menuBtn.Parent = gui
Icons.new(menuBtn, "menu", 18, DARK).Position = UDim2.new(0, 21, 0.5, 0)
local arrow = Icons.new(menuBtn, "down", 13, DARK)
arrow.Position = UDim2.new(1, -18, 0.5, 0)

-- the drop-down
local drop = Instance.new("Frame")
drop.Name = "Menu"
drop.AnchorPoint = Vector2.new(1, 0)
drop.Position = UDim2.new(1, -12, 0, 56)
drop.Size = UDim2.fromOffset(140, 0)
drop.AutomaticSize = Enum.AutomaticSize.Y
drop.BackgroundColor3 = DARK
drop.BackgroundTransparency = 0.25
drop.Visible = false
corner(drop, 10)
CollectionService:AddTag(drop, "SobreManejo")
drop.Parent = gui
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
pad.Parent = drop
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 6)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Parent = drop

local function setOpen(on)
	drop.Visible = on
	arrow.Rotation = on and 180 or 0
end
menuBtn.Activated:Connect(function() setOpen(not drop.Visible) end)

local handled = {}

-- move an existing button into the drop-down (its own script keeps working)
local function adopt(b, order)
	handled[b] = true
	local busy = false
	local function place()
		if busy then return end
		busy = true
		if b.Parent ~= drop then b.Parent = drop end
		b.AnchorPoint = Vector2.new(0, 0)
		b.Size = UDim2.fromOffset(128, 42)
		b.LayoutOrder = order
		busy = false
	end
	place()
	b:GetPropertyChangedSignal("Size"):Connect(place)
	b:GetPropertyChangedSignal("Parent"):Connect(function()
		if b.Parent and b.Parent ~= drop then place() end
	end)
	b.Activated:Connect(function() task.defer(setOpen, false) end)
end

-- BAJAR stays in the driving controls but moves to the top-right, next to TIENDA
local function moveBajar(b)
	handled[b] = true
	local busy = false
	local function place()
		if busy then return end
		busy = true
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -146, 0, 8)
		b.Size = UDim2.fromOffset(112, 42)
		busy = false
	end
	place()
	for _, p in ipairs({ "Position", "Size", "AnchorPoint" }) do
		b:GetPropertyChangedSignal(p):Connect(place)
	end
end

local function hasText(b, word)
	if b:IsA("TextButton") and string.upper(b.Text):find(word, 1, true) then return true end
	for _, d in ipairs(b:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.upper(d.Text):find(word, 1, true) then return true end
	end
	return false
end

local function scan()
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiButton") and not handled[d] and not d:IsDescendantOf(gui) then
			local big = d.AbsoluteSize.X > 260 or d.AbsoluteSize.Y > 120
			if d.Name == "MotoButton" then
				adopt(d, 2)
			elseif d.Name == "CaballoButton" then
				adopt(d, 3)
			elseif d.Name == "TrocaButton" then
				adopt(d, 4)
			elseif d.Name == "TopButton" then
				adopt(d, 5)
			elseif not big and d:IsA("TextButton") and string.upper(d.Text):find("TIENDA", 1, true) then
				adopt(d, 1)
			elseif d:GetAttribute("OwnPlace") then
				handled[d] = true -- the driving screen already puts BAJAR next to this menu, or below it on a narrow screen
			elseif not big and hasText(d, "BAJAR") then
				moveBajar(d)
			end
		end
	end
end

local function hideMyTags()
	if not HIDE_MY_TAGS then return end
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then return end
	for _, g in ipairs(head:GetChildren()) do
		if g:IsA("BillboardGui") and (g.Name == "EnVivoTag" or g.Name == "SideTag") then g.Enabled = false end
	end
end

while true do
	pcall(scan)
	pcall(hideMyTags)
	task.wait(1)
end