--[[
  DE CERO A STREAMER - Speeding Vibes Garage shop screen (LocalScript) v2.2
  v2.2: the levels of the nitro, and what each one does to the vehicle on the screen. Speeds in the unit of your gauges.
  v2.1: NITRO says which bottle a vehicle has (every car comes with one now).
  v2: third tab DE CHUY (mods only sold at the Los Mochis taller, marked ILEGAL).
  Made by DeCeroAStreamer_GarageSetup (it goes in StarterPlayer > StarterPlayerScripts as "GarageUI").
  Opens when you use the CAJA counter at the garage. Talks to the SpeedingVibesGarage server Script.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("GarageRemote")
local gEvent = ReplicatedStorage:WaitForChild("GarageEvent")

local RED = Color3.fromRGB(196, 48, 44)
local BG = Color3.fromRGB(16, 17, 22)
local CARD = Color3.fromRGB(30, 32, 40)
local CARD2 = Color3.fromRGB(42, 44, 54)
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(150, 152, 160)
local GREEN = Color3.fromRGB(40, 190, 100)
local AMBER = Color3.fromRGB(255, 190, 40)

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function text(parent, t, font, size, pos, sz, color, align)
	return new("TextLabel", {
		BackgroundTransparency = 1, Text = t, Font = font or Enum.Font.GothamBold, TextSize = size or 16,
		Position = pos, Size = sz, TextColor3 = color or WHITE, TextXAlignment = align or Enum.TextXAlignment.Left,
		TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
end
local function money(n)
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return "$" .. out
end

---------------------------------------------------------------------
-- Screen
---------------------------------------------------------------------
local gui = new("ScreenGui", { Name = "GarageShop", ResetOnSpawn = false, DisplayOrder = 30, Enabled = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local dim = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1) }, gui)
local W, H = 760, 480
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = BG }, gui)
corner(panel, 14)
new("UIStroke", { Color = RED, Thickness = 2 }, panel)
local scale = new("UIScale", {}, panel)
local function rescale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local v = cam.ViewportSize
	scale.Scale = math.clamp(math.min((v.X - 16) / W, (v.Y - 16) / H), 0.45, 1.25)
end
rescale()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end

-- header: logo box, shop name, feria, close
local logo = new("Frame", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(190, 38), BackgroundColor3 = RED }, panel)
corner(logo, 4)
local logoText = text(logo, "Speeding Vibes", Enum.Font.GothamBlack, 22, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), WHITE, Enum.TextXAlignment.Center)
pcall(function() logoText.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic) end)
local shopLabel = text(panel, "GARAGE", Enum.Font.GothamBold, 16, UDim2.fromOffset(214, 10), UDim2.fromOffset(250, 38), GREY)
local cashLabel = text(panel, "$0", Enum.Font.GothamBlack, 22, UDim2.fromOffset(470, 10), UDim2.fromOffset(220, 38), GREEN, Enum.TextXAlignment.Right)
local closeBtn = new("TextButton", { Position = UDim2.fromOffset(W - 52, 10), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = CARD2,
	Text = "X", Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = WHITE }, panel)
corner(closeBtn, 8)

-- vehicle chips
local vRow = new("ScrollingFrame", { Position = UDim2.fromOffset(14, 56), Size = UDim2.fromOffset(W - 28, 40), BackgroundTransparency = 1,
	ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X, AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new() }, panel)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, vRow)

-- tabs
local tabs = {}
local function tabBtn(id, label, x)
	local b = new("TextButton", { Position = UDim2.fromOffset(x, 102), Size = UDim2.fromOffset(160, 32), BackgroundColor3 = CARD2,
		Text = label, Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = WHITE }, panel)
	corner(b, 8)
	tabs[id] = b
	return b
end
tabBtn("perf", "RENDIMIENTO", 14)
tabBtn("style", "ESTILO", 182)
tabBtn("chuy", "DE CHUY", 350)

-- stats card
local stats = new("Frame", { Position = UDim2.fromOffset(14, 142), Size = UDim2.fromOffset(232, 278), BackgroundColor3 = CARD }, panel)
corner(stats, 10)
local statTitle = text(stats, "RAPTOR", Enum.Font.GothamBlack, 18, UDim2.fromOffset(12, 6), UDim2.fromOffset(208, 28))
local statRows = {}
local function statRow(i, name)
	local y = 40 + (i - 1) * 46
	text(stats, name, Enum.Font.GothamBold, 13, UDim2.fromOffset(12, y), UDim2.fromOffset(120, 16), GREY)
	local val = text(stats, "", Enum.Font.GothamBold, 13, UDim2.fromOffset(60, y), UDim2.fromOffset(160, 16), WHITE, Enum.TextXAlignment.Right)
	local bg = new("Frame", { Position = UDim2.fromOffset(12, y + 20), Size = UDim2.fromOffset(208, 10), BackgroundColor3 = CARD2, BorderSizePixel = 0 }, stats)
	corner(bg, 5)
	local after = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = AMBER, BorderSizePixel = 0 }, bg)
	corner(after, 5)
	local now = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, bg)
	corner(now, 5)
	statRows[name] = { val = val, now = now, after = after }
end
statRow(1, "VELOCIDAD")
statRow(2, "ARRANQUE")
statRow(3, "AGARRE")
statRow(4, "ALTURA")
statRow(5, "NITRO")
text(stats, "verde = instalado · amarillo = pendiente", Enum.Font.Gotham, 11, UDim2.fromOffset(12, 252), UDim2.fromOffset(208, 18), GREY)

-- item list
local list = new("ScrollingFrame", { Position = UDim2.fromOffset(258, 142), Size = UDim2.fromOffset(W - 272, 278), BackgroundTransparency = 1,
	ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, panel)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

-- footer message
local footer = new("Frame", { Position = UDim2.fromOffset(14, 428), Size = UDim2.fromOffset(W - 28, 40), BackgroundColor3 = CARD }, panel)
corner(footer, 8)
local msg = text(footer, "", Enum.Font.GothamBold, 14, UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0), WHITE)

---------------------------------------------------------------------
-- State + drawing
---------------------------------------------------------------------
local state = nil
local curV = "Raptor"
local curTab = "perf"
local armed = nil -- two taps to buy: { key, t }
local DEFAULT_MSG = "Compra aquí y maneja tu vehículo a una BAHÍA para instalar."

local function veh()
	if not state then return nil end
	for _, v in ipairs(state.vehicles) do if v.key == curV then return v end end
	return state.vehicles[1]
end
local function item(id)
	for _, it in ipairs(state.items) do if it.id == id then return it end end
	return nil
end
local function setMsg(t, color)
	msg.Text = t
	msg.TextColor3 = color or WHITE
end

-- speeds in what the player's gauges say (Dash): miles for those from McAllen
local function unit()
	if player:GetAttribute("Origin") == "McAllen" then return 0.621, "mph" end
	return 1, "km/h"
end

local CHUY = 4 -- the level of his nitro: 1 comes with every vehicle, 2 and 3 are sold here
local function statsFor(v, useOwned)
	local lv = useOwned and v.lv or v.ilv
	local m = item("Motor").speed[lv.Motor or 0] or 0
	local t = item("Turbo").accel[lv.Turbo or 0] or 0
	return {
		speed = v.speed * (1 + m),
		accel = v.accel * (1 + t),
		grip = (lv.Llantas or 0) > 0 and state.grip or 1,
		lift = (lv.Suspension or 0) > 0 and v.lift or 0,
		nitro = (lv.NitroCasero or 0) > 0 and CHUY or item("Nitro").comes + (lv.Nitro or 0),
	}
end
-- what this level of nitro adds to the top speed it has
local function nitroGain(v, level, speed)
	local k, per = unit()
	return "+" .. math.floor(speed * (v.nitro[level].power - 1) * k + 0.5) .. " " .. per
end
local function drawStats(v)
	statTitle.Text = string.upper(v.name)
	local a, b = statsFor(v, false), statsFor(v, true)
	local function set(name, now, after, maxv, shown)
		local r = statRows[name]
		r.now.Size = UDim2.fromScale(math.clamp(now / maxv, 0, 1), 1)
		r.after.Size = UDim2.fromScale(math.clamp(after / maxv, 0, 1), 1)
		r.val.Text = shown
	end
	local k, per = unit()
	set("VELOCIDAD", a.speed, b.speed, 195, math.floor(a.speed * k + 0.5) .. (b.speed > a.speed + 0.5 and (" → " .. math.floor(b.speed * k + 0.5)) or "") .. " " .. per)
	set("ARRANQUE", a.accel, b.accel, 72, math.floor(a.accel + 0.5) .. (b.accel > a.accel + 0.5 and (" → " .. math.floor(b.accel + 0.5)) or ""))
	set("AGARRE", a.grip, b.grip, 1.3, (a.grip > 1 and "Todo terreno" or "Normal") .. ((b.grip > a.grip) and " → TT" or ""))
	set("ALTURA", 1 + a.lift, 1 + b.lift, 2.1, (a.lift > 0 and "Levantada" or "Normal") .. ((b.lift > a.lift) and " → Lift" or ""))
	local now = a.nitro == CHUY and "De Chuy" or "Nivel " .. a.nitro
	set("NITRO", a.nitro, b.nitro, CHUY, now .. (b.nitro > a.nitro and " → " .. (b.nitro == CHUY and "de Chuy" or b.nitro) or " · " .. nitroGain(v, a.nitro, a.speed)))
end

local draw -- forward
local function call(action, vkey, itemId, opt)
	setMsg("...", GREY)
	local ok, res = pcall(function() return remote:InvokeServer(action, vkey, itemId, opt) end)
	if not ok or type(res) ~= "table" then setMsg("No se pudo conectar. Intenta otra vez.", RED) return end
	if res.state then state = res.state end
	setMsg(res.msg or DEFAULT_MSG, res.ok and GREEN or RED)
	draw()
end
local function tryBuy(key, label, cost, fn)
	local now = os.clock()
	if armed and armed.key == key and now - armed.t < 3 then
		armed = nil
		fn()
	else
		armed = { key = key, t = now }
		setMsg("Toca otra vez para comprar " .. label .. " por " .. money(cost), AMBER)
	end
end

local function clearList()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
end

local function levelCard(v, it, order)
	local card = new("Frame", { Size = UDim2.new(1, -10, 0, 70), BackgroundColor3 = CARD, LayoutOrder = order }, list)
	corner(card, 10)
	text(card, it.name, Enum.Font.GothamBlack, 16, UDim2.fromOffset(12, 6), UDim2.new(1, -170, 0, 22))
	local owned, inst = v.lv[it.id] or 0, v.ilv[it.id] or 0
	local comes = it.comes or 0 -- levels it came with: they are not for sale, but they count
	-- the nitro says what the next level does to this vehicle
	local desc = it.desc
	if it.id == "Nitro" or it.id == "NitroCasero" then
		local level = it.id == "NitroCasero" and CHUY or comes + math.min(owned + 1, it.maxLevel)
		local n, gain = v.nitro[level], nitroGain(v, level, statsFor(v, true).speed)
		desc = level == CHUY and string.format("%s por %g s, pero a veces se calienta", gain, n.time) or string.format("Nivel %d: %s por %g s, se llena en %d s", level, gain, n.time, n.recharge)
	end
	text(card, desc, Enum.Font.Gotham, 13, UDim2.fromOffset(12, 28), UDim2.new(1, -170, 0, 18), GREY)
	if it.ilegal then
		local badge = text(card, "ILEGAL", Enum.Font.GothamBlack, 11, UDim2.new(1, -214, 0, 8), UDim2.fromOffset(52, 16), WHITE, Enum.TextXAlignment.Center)
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = RED
		corner(badge, 4)
	end
	-- level pips
	for l = 1, comes + it.maxLevel do
		local col = (l <= comes + inst) and GREEN or ((l <= comes + owned) and AMBER or CARD2)
		local pip = new("Frame", { Position = UDim2.fromOffset(12 + (l - 1) * 30, 52), Size = UDim2.fromOffset(24, 8), BackgroundColor3 = col, BorderSizePixel = 0 }, card)
		corner(pip, 4)
	end
	local btn = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(140, 44),
		Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = WHITE }, card)
	corner(btn, 8)
	if it.only and it.only ~= state.shop and owned < it.maxLevel then
		btn.Text = "SOLO CON CHUY"
		btn.TextSize = 13
		btn.BackgroundColor3 = CARD2
		btn.AutoButtonColor = false
		btn.Activated:Connect(function() setMsg("Eso solo lo vende Chuy en el taller de Los Mochis.", AMBER) end)
	elseif owned >= it.maxLevel then
		btn.Text = (inst >= it.maxLevel) and "INSTALADO ✓" or "PENDIENTE"
		btn.BackgroundColor3 = (inst >= it.maxLevel) and CARD2 or Color3.fromRGB(120, 90, 20)
		btn.AutoButtonColor = false
		if inst < it.maxLevel then
			btn.Activated:Connect(function() setMsg("Ya lo compraste: maneja tu " .. v.name .. " a una BAHÍA para instalarlo.", AMBER) end)
		end
	else
		local cost = v.prices[it.id][owned + 1]
		btn.Text = (it.maxLevel > 1 and ("Nivel " .. (comes + owned + 1) .. "  ") or "") .. money(cost)
		btn.BackgroundColor3 = (state.cash or 0) >= cost and GREEN or CARD2
		btn.Activated:Connect(function()
			local label = it.name .. (it.maxLevel > 1 and (" nivel " .. (comes + owned + 1)) or "")
			tryBuy(v.key .. it.id .. (owned + 1), label, cost, function() call("buy", v.key, it.id) end)
		end)
	end
end

local function choiceCard(v, it, order)
	local card = new("Frame", { Size = UDim2.new(1, -10, 0, 104), BackgroundColor3 = CARD, LayoutOrder = order }, list)
	corner(card, 10)
	local cost = v.prices[it.id][1]
	text(card, it.name .. "  ·  " .. money(cost) .. " c/u", Enum.Font.GothamBlack, 16, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 22))
	text(card, it.desc .. ". Los que ya compraste se cambian gratis.", Enum.Font.Gotham, 13, UDim2.fromOffset(12, 28), UDim2.new(1, -24, 0, 18), GREY)
	local own = v.own[it.id] or {}
	local sel, isel = v.sel[it.id], v.isel[it.id]
	local x = 12
	-- "none" chip to go back to the original
	local none = new("TextButton", { Position = UDim2.fromOffset(x, 56), Size = UDim2.fromOffset(64, 38), BackgroundColor3 = CARD2,
		Text = "Original", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE }, card)
	corner(none, 8)
	if sel == nil then new("UIStroke", { Color = WHITE, Thickness = 2 }, none) end
	none.Activated:Connect(function() if sel ~= nil then call("select", v.key, it.id, "") end end)
	x = x + 72
	for _, o in ipairs(it.options) do
		local sw = new("TextButton", { Position = UDim2.fromOffset(x, 56), Size = UDim2.fromOffset(38, 38), Text = "",
			BackgroundColor3 = Color3.fromRGB(o.color[1], o.color[2], o.color[3]), AutoButtonColor = true }, card)
		corner(sw, 19)
		if sel == o.id then new("UIStroke", { Color = WHITE, Thickness = 3 }, sw) end
		if own[o.id] then
			local mark = text(sw, (isel == o.id) and "✓" or "•", Enum.Font.GothamBlack, 16, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), WHITE, Enum.TextXAlignment.Center)
			mark.TextStrokeTransparency = 0.3
		end
		sw.Activated:Connect(function()
			if own[o.id] then
				call("buy", v.key, it.id, o.id) -- owned: just selects it
			else
				tryBuy(v.key .. it.id .. o.id, it.name .. " " .. o.id, cost, function() call("buy", v.key, it.id, o.id) end)
			end
		end)
		x = x + 46
	end
end

draw = function()
	if not state then return end
	shopLabel.Text = string.upper(state.shopName or "")
	cashLabel.Text = state.cash and money(state.cash) or "--"
	-- vehicle chips
	for _, c in ipairs(vRow:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	for i, v in ipairs(state.vehicles) do
		local b = new("TextButton", { Size = UDim2.fromOffset(math.max(112, 34 + 9 * #v.name), 38), LayoutOrder = i, BackgroundColor3 = (v.key == curV) and RED or CARD2,
			Text = v.name .. (v.pending and "  •" or ""), Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = v.pending and AMBER or WHITE }, vRow)
		if v.key == curV then b.TextColor3 = WHITE end
		corner(b, 8)
		b.Activated:Connect(function() curV = v.key; armed = nil; draw() end)
	end
	for id, b in pairs(tabs) do b.BackgroundColor3 = (id == curTab) and RED or CARD2 end
	local v = veh()
	if not v then return end
	drawStats(v)
	clearList()
	local order = 0
	for _, id in ipairs(v.items) do
		local it = item(id)
		if it and it.tab == curTab then
			order = order + 1
			if it.choice then choiceCard(v, it, order) else levelCard(v, it, order) end
		end
	end
end

for id, b in pairs(tabs) do
	b.Activated:Connect(function() curTab = id; armed = nil; draw() end)
end

local function close()
	gui.Enabled = false
	armed = nil
end
closeBtn.Activated:Connect(close)
UserInputService.InputBegan:Connect(function(input)
	if gui.Enabled and input.KeyCode == Enum.KeyCode.Escape then close() end
end)

gEvent.OnClientEvent:Connect(function(kind, shop)
	if kind ~= "open" then return end
	-- start on whatever you are driving / last drove
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if seat and seat.Parent then
		local m = seat.Parent
		local k = m:GetAttribute("VehicleKey") or m:GetAttribute("RentalKind") or m:GetAttribute("VehicleName") or (m.Name == "Motoneta" and "Moto")
		if k == "Caballo" then k = "Moto" end -- (the horse runs with what the motorcycle has installed)
		if k then curV = k end
	end
	rescale()
	gui.Enabled = true
	setMsg("Cargando...", GREY)
	local ok, res = pcall(function() return remote:InvokeServer("state") end)
	if ok and type(res) == "table" and res.vehicles then
		state = res
		setMsg(DEFAULT_MSG, WHITE)
		draw()
	else
		setMsg((type(res) == "table" and res.msg) or "No se pudo abrir la tienda.", RED)
	end
end)
