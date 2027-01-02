--[[
  DE CERO A STREAMER - The windows of the stores (client): Cell Connect, the restaurants, the arcade and the billar
  One look for all of them (the garage's), and what every window has to do: fit every screen, close by itself when one gets
  on something or starts again, and keep the walking controls away while a thumb plays on it.
    local w = Window.new({ name = "CellConnectTienda", title = "Cell Connect", color = blue, w = 760, h = 480 })
    w.body            put things here (w.W x w.H, below the title)
    w:open() w:close() w.onClose = f        w:cash(n)        w:say("text", color)  -- the line at the bottom, if it has one
  Texts here must not have the words TIENDA or BAJAR on small buttons: `HUD menu` moves those (see there).
]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Ui = require(script.Parent.Parent:WaitForChild("Vehicle"):WaitForChild("Ui")) -- (where the chat ends)

local Window = {}
Window.__index = Window
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
Window.BG, Window.CARD, Window.CARD2 = rgb(16, 17, 22), rgb(30, 32, 40), rgb(42, 44, 54)
Window.WHITE, Window.GREY = Color3.new(1, 1, 1), rgb(164, 167, 178)
Window.GREEN, Window.AMBER, Window.RED = rgb(40, 190, 100), rgb(255, 190, 40), rgb(214, 48, 48)

---------------------------------------------------------------------
-- Small builders
---------------------------------------------------------------------
function Window.make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local make = Window.make
function Window.round(o, r) return make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
function Window.box(parent, name, x, y, w, h, color, r)
	local f = make("Frame", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or Window.CARD, BorderSizePixel = 0 }, parent)
	if r then Window.round(f, r) end
	return f
end
-- align: "l" left (usual), "c" middle, "r" right
local ALIGN = { l = Enum.TextXAlignment.Left, c = Enum.TextXAlignment.Center, r = Enum.TextXAlignment.Right }
function Window.text(parent, name, t, x, y, w, h, size, color, align, font)
	return make("TextLabel", { Name = name, BackgroundTransparency = 1, Text = t, Font = font or Enum.Font.GothamBold, TextSize = size or 16,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), TextColor3 = color or Window.WHITE, TextXAlignment = ALIGN[align or "l"],
		TextWrapped = true }, parent)
end
function Window.button(parent, name, t, x, y, w, h, color, tap, size)
	local b = make("TextButton", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or Window.CARD2, BorderSizePixel = 0,
		Text = t, Font = Enum.Font.GothamBlack, TextSize = size or 15, TextColor3 = Window.WHITE, TextWrapped = true }, parent)
	Window.round(b, 8)
	if tap then b.Activated:Connect(function() tap(b) end) end
	return b
end
-- a button that spends money: the first tap asks, the second one within three seconds does it
function Window.twoTaps(b, ask, action)
	local usual, color, till = b.Text, b.BackgroundColor3, 0
	b.Activated:Connect(function()
		if os.clock() < till then till = 0 action() return end
		local my = os.clock() + 3
		till = my
		usual, color = b.Text, b.BackgroundColor3
		b.Text, b.BackgroundColor3 = ask, Window.AMBER
		task.delay(3, function() if till == my and b.Parent then till = 0 b.Text, b.BackgroundColor3 = usual, color end end)
	end)
end

---------------------------------------------------------------------
-- Roblox's walking controls (the round stick, the jump button, the keys)
---------------------------------------------------------------------
local walking
task.spawn(function()
	pcall(function() walking = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls() end)
end)
function Window.seated()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.SeatPart ~= nil and hum.SeatPart:GetAttribute("IsMoped") == true
end
-- (on something with wheels they belong to Vehicle/Controls: nothing here may touch them then)
function Window.walk(on)
	if Window.seated() then return end
	if UserInputService.TouchEnabled then pcall(function() GuiService.TouchControlsEnabled = on end) end
	if walking then pcall(function() if on then walking:Enable() else walking:Disable() end end) end
end

---------------------------------------------------------------------
-- A line for a moment, without a window ("Esa mesa está ocupada")
---------------------------------------------------------------------
local hintGui, hintAt
function Window.hint(t)
	if not hintGui then
		hintGui = make("ScreenGui", { Name = "AvisoTiendas", ResetOnSpawn = false, DisplayOrder = 31 }, player:WaitForChild("PlayerGui"))
		local l = make("TextLabel", { Name = "Texto", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -120), Size = UDim2.fromOffset(340, 40), BackgroundColor3 = Window.BG,
			BackgroundTransparency = 0.1, TextColor3 = Window.WHITE, Font = Enum.Font.GothamBold, TextSize = 16, TextWrapped = true }, hintGui)
		Window.round(l, 10)
	end
	hintGui.Texto.Text, hintGui.Enabled = t, true
	local my = os.clock()
	hintAt = my
	task.delay(3, function() if hintAt == my then hintGui.Enabled = false end end)
end

---------------------------------------------------------------------
-- The window
---------------------------------------------------------------------
local all = {}
local HEAD, FOOT = 52, 44
-- opt.foot = with a line at the bottom, opt.feria = with the money at the top, opt.beside = next to the chat (the games),
-- opt.riding = one can also open it while one sits on something (then it stays off the steering button)
function Window.new(opt)
	local self = setmetatable({ isOpen = false, onClose = nil, riding = opt.riding }, Window)
	local w, h = opt.w or 760, opt.h or 480
	local gui = make("ScreenGui", { Name = opt.name, ResetOnSpawn = false, DisplayOrder = 30, Enabled = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local dim = make("TextButton", { Name = "Fondo", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, gui) -- (a button: taps beside the window stay here)
	CollectionService:AddTag(dim, "SobreManejo")
	-- where the steering button answers, when somebody drives with the thumbs: from x to x, and where it starts
	local function steering()
		local drive = opt.riding and Window.seated() and player.PlayerGui:FindFirstChild("DriveControls")
		local pad = drive and drive:FindFirstChild("Steer", true)
		local up = pad
		while up and up:IsA("GuiObject") and up.Visible do up = up.Parent end
		if not (up and up:IsA("LayerCollector") and up.Enabled and pad.AbsoluteSize.X > 1) then return nil end
		local p, s, o = pad.AbsolutePosition, pad.AbsoluteSize, gui.AbsolutePosition
		return p.X - o.X - s.X * 0.25, p.X - o.X + s.X * 1.25, p.Y - o.Y - s.Y
	end
	local panel = make("Frame", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Window.BG, BorderSizePixel = 0, Active = true }, gui)
	Window.round(panel, 14)
	if opt.riding then CollectionService:AddTag(panel, "SobreManejo") end
	local edge = make("UIStroke", { Color = opt.color, Thickness = 2 }, panel)
	local scale = make("UIScale", {}, panel)
	-- upright a game is under the chat, which then ends above it (see arrange in StreamHUDv2)
	local function under(y)
		local hud = player.PlayerGui:FindFirstChild("StreamHUD")
		if hud then hud:SetAttribute("Piso", y and gui.AbsolutePosition.Y + y - hud.AbsolutePosition.Y or nil) end
	end
	self.under = under
	local function fit()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local v = cam.ViewportSize
		if opt.beside then
			-- a game: next to the chat, which goes on while one plays. In portrait below it, where the walking stick was
			local room = gui.AbsoluteSize
			local W, H = room.X > 50 and room.X or v.X, room.Y > 50 and room.Y or v.Y
			if v.X > v.Y then
				local left = Ui.chat(v) + 8
				scale.Scale = math.clamp(math.min((W - left - 8) / w, (H - 14) / h), 0.4, 1.4)
				panel.Position = UDim2.new(0, math.min((left + W - 8) / 2, W - 8 - w * scale.Scale / 2), 0.5, 0)
				if self.isOpen then under(nil) end
			else
				scale.Scale = math.clamp(math.min((W - 12) / w, H * 0.42 / h), 0.4, 1.4)
				panel.Position = UDim2.new(0.5, 0, 1, -26 - h * scale.Scale / 2)
				if self.isOpen then under(H - 26 - h * scale.Scale) end
			end
			dim.Visible = false -- (the buttons of the stream go on working)
			return
		end
		local left, right, top = steering()
		dim.Visible = left == nil
		if left then -- (who drives goes on steering)
			local room = gui.AbsoluteSize
			local W, H = room.X > 50 and room.X or v.X, room.Y > 50 and room.Y or v.Y
			if W > H then
				local a, b = 8, W - 8
				if left + right < W then a = math.max(a, right) else b = math.min(b, left) end
				scale.Scale = math.clamp(math.min((b - a) / w, (H - 12) / h), 0.4, 1.4)
				panel.Position = UDim2.new(0, (a + b) / 2, 0.5, 0)
			else
				scale.Scale = math.clamp(math.min((W - 16) / w, (top - 16) / h), 0.4, 1.4)
				panel.Position = UDim2.new(0.5, 0, 0, math.min(H / 2, top - 8 - h * scale.Scale / 2))
			end
			return
		end
		scale.Scale = math.clamp(math.min((v.X - 16) / w, (v.Y - 12) / h), 0.4, 1.4)
		panel.Position = UDim2.fromScale(0.5, 0.5)
	end
	fit()
	if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	self.fit = fit

	local logo = Window.box(panel, "Logo", 12, 9, opt.logo or 220, 36, opt.color, 6)
	local name = Window.text(logo, "Nombre", opt.title, 0, 0, opt.logo or 220, 36, opt.size or 21, opt.ink or Window.WHITE, "c", Enum.Font.GothamBlack)
	pcall(function() name.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic) end)
	self.sub = Window.text(panel, "Subtitulo", opt.sub or "", (opt.logo or 220) + 24, 9, w - (opt.logo or 220) - 24 - (opt.feria and 220 or 70), 36, 15, Window.GREY)
	if opt.feria then self.feria = Window.text(panel, "Feria", "$0", w - 216, 9, 150, 36, 20, Window.GREEN, "r", Enum.Font.GothamBlack) end
	-- (the button is bigger than what is drawn of it: easy to hit)
	local x = make("TextButton", { Name = "Cerrar", Position = UDim2.fromOffset(w - 62, 0), Size = UDim2.fromOffset(62, 56), BackgroundTransparency = 1, Text = "" }, panel)
	local look = make("TextLabel", { Name = "Look", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Window.CARD2, BorderSizePixel = 0,
		Text = "X", Font = Enum.Font.GothamBlack, TextSize = 19, TextColor3 = Window.WHITE }, x)
	Window.round(look, 8)
	x.Activated:Connect(function() self:close() end)
	if opt.foot then
		local foot = Window.box(panel, "Pie", 12, h - FOOT - 8, w - 24, FOOT - 4, Window.CARD, 8)
		self.line = Window.text(foot, "Mensaje", "", 12, 0, w - 48, FOOT - 4, 15)
		self.foot = foot
	end
	function self.head(_, t, color) name.Text, logo.BackgroundColor3, edge.Color = t, color, color end -- another title
	self.gui, self.panel, self.scale = gui, panel, scale
	self.W, self.H = w, h - HEAD - (opt.foot and FOOT + 12 or 0)
	self.body = make("Frame", { Name = "Cuerpo", Position = UDim2.fromOffset(0, HEAD), Size = UDim2.fromOffset(self.W, self.H), BackgroundTransparency = 1 }, panel)
	table.insert(all, self)
	return self
end
function Window:open()
	if self.isOpen or (Window.seated() and not self.riding) then return false end
	for _, other in ipairs(all) do other:close() end
	self.isOpen, self.gui.Enabled = true, true
	self.fit()
	Window.walk(false)
	ProximityPromptService.Enabled = false -- (what else one could do around here would show through)
	return true
end
function Window:close()
	if not self.isOpen then return end
	self.isOpen, self.gui.Enabled = false, false
	self.under(nil)
	Window.walk(true)
	ProximityPromptService.Enabled = true
	if self.onClose then self.onClose() end
end
function Window:say(t, color) if self.line then self.line.Text, self.line.TextColor3 = t or "", color or Window.WHITE end end
function Window:cash(n)
	if self.feria then
		local s = tostring(math.floor(n or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		self.feria.Text = "$" .. (s:sub(1, 1) == "," and s:sub(2) or s)
	end
end

-- a new body, a seat, the key: closed
local function closeAll() for _, w in ipairs(all) do w:close() end end
local function watch(char)
	closeAll()
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum:GetPropertyChangedSignal("SeatPart"):Connect(function() if hum.SeatPart then closeAll() end end)
		hum.Died:Connect(closeAll)
	end
end
if player then -- (cloud/inplace.luau loads the modules where there is nobody)
	player.CharacterAdded:Connect(watch)
	if player.Character then task.spawn(watch, player.Character) end
end
UserInputService.InputBegan:Connect(function(input) if input.KeyCode == Enum.KeyCode.ButtonB then closeAll() end end)

return Window
