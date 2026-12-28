--[[
  DE CERO A STREAMER - Car picker (LocalScript) v1.2
  Made by DeCeroAStreamer_CarSetup (StarterPlayer > StarterPlayerScripts > "CarPicker").
  The TROCA button (or /carro in chat) opens this menu. Tap a vehicle to bring it.

  v1.2: says how fast each one is, by itself and with its nitro, in the unit of your gauges.
  v1.1: the X is drawn (phones showed an empty box) and easier to hit; the window is on top of the driving screen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Icons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Icons"))

local player = Players.LocalPlayer
local event = ReplicatedStorage:WaitForChild("VehicleEvent")

local RED = Color3.fromRGB(196, 48, 44)
local BG = Color3.fromRGB(16, 17, 22)
local CARD = Color3.fromRGB(30, 32, 40)
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(160, 162, 170)
local GREEN = Color3.fromRGB(40, 190, 100)

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function money(n)
	local s = tostring(math.floor(n or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if s:sub(1, 1) == "," then s = s:sub(2) end
	return "$" .. s
end

local gui = new("ScreenGui", { Name = "CarPicker", ResetOnSpawn = false, DisplayOrder = 28, Enabled = false }, player:WaitForChild("PlayerGui"))
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 330), BackgroundColor3 = BG, BackgroundTransparency = 0.05, Active = true }, gui)
corner(panel, 14)
CollectionService:AddTag(panel, "SobreManejo")
local scale = new("UIScale", {}, panel)
local function rescale()
	local cam = workspace.CurrentCamera
	if cam then scale.Scale = math.clamp(math.min(cam.ViewportSize.X / 600, cam.ViewportSize.Y / 360), 0.55, 1) end
end
rescale()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end

new("TextLabel", { Position = UDim2.fromOffset(18, 10), Size = UDim2.fromOffset(400, 34), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "ELIGE TU CARRO" }, panel)
local sub = new("TextLabel", { Position = UDim2.fromOffset(18, 40), Size = UDim2.fromOffset(420, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, panel)
local close = new("TextButton", { Name = "Cerrar", Position = UDim2.new(1, -62, 0, 0), Size = UDim2.fromOffset(66, 62), BackgroundTransparency = 1, Text = "" }, panel)
local closeLook = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(70, 72, 84), BorderSizePixel = 0 }, close)
corner(closeLook, 20)
Icons.new(closeLook, "close", 17, WHITE)
close.Activated:Connect(function() gui.Enabled = false end)

local grid = new("ScrollingFrame", { Position = UDim2.fromOffset(14, 68), Size = UDim2.new(1, -28, 1, -82), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
new("UIGridLayout", { CellSize = UDim2.fromOffset(170, 112), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)

local function show(list, free)
	for _, c in ipairs(grid:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	sub.Text = free and "PRUEBA GRATIS: todos los carros disponibles" or "Tus vehículos"
	local miles = player:GetAttribute("Origin") == "McAllen" -- (like the gauges: Dash)
	local function shown(speed) return math.floor((speed or 0) * (miles and 0.621 or 1) + 0.5) end
	for i, v in ipairs(list) do
		local card = new("TextButton", { LayoutOrder = i, BackgroundColor3 = CARD, AutoButtonColor = true, Text = "" }, grid)
		corner(card, 10)
		new("TextLabel", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextScaled = false, Text = v.name }, card)
		new("TextLabel", { Position = UDim2.fromOffset(10, 31), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = shown(v.speed) .. (miles and " mph" or " km/h") .. "  ·  nitro " .. shown(v.nitro) }, card)
		new("TextLabel", { Position = UDim2.fromOffset(10, 47), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left, Text = money(v.price) }, card)
		new("TextLabel", { Position = UDim2.fromOffset(10, 60), Size = UDim2.new(1, -20, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Text = v.where or "" }, card)
		local tag = new("TextLabel", { Position = UDim2.new(0, 10, 1, -36), Size = UDim2.new(1, -20, 0, 28), BackgroundColor3 = v.owned and RED or Color3.fromRGB(60, 60, 70), Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = WHITE, Text = v.owned and "SACAR" or "🔒 CÓMPRALO" }, card)
		corner(tag, 6)
		card.Activated:Connect(function()
			if not v.owned then return end
			gui.Enabled = false
			event:FireServer("truck", v.key)
		end)
	end
	gui.Enabled = true
end

event.OnClientEvent:Connect(function(kind, list, free)
	if kind == "elegirCarro" and type(list) == "table" then show(list, free) end
end)
