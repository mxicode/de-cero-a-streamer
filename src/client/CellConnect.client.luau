--[[
  DE CERO A STREAMER - The window of Cell Connect (client): CELULARES and EQUIPO
  It opens at the display tables, the counter and the wall of gear (tag "CellConnect", attribute Ver). What one has and what
  is paid is decided by the server (src/server/CellConnect); prices and effects: Shared/Stores/Goods.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Stores = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores")
local Goods, Window = require(Stores:WaitForChild("Goods")), require(Stores:WaitForChild("Window"))
local remote = ReplicatedStorage:WaitForChild("CellConnectRemote", 60)
if not remote then return end

local BLUE = Color3.fromRGB(22, 84, 200)
local W = Window
local w = Window.new({ name = "CellConnectVentana", title = "Cell Connect", color = BLUE, w = 760, h = 480, feria = true, foot = true })
local body = w.body
local state, tab, waiting = nil, "celulares", false
local draw -- (below)

local tabs = {}
for i, t in ipairs({ { "celulares", "📱 CELULARES" }, { "equipo", "🎥 EQUIPO" } }) do
	tabs[t[1]] = W.button(body, "Tab_" .. t[1], t[2], 12 + (i - 1) * 186, 2, 176, 36, W.CARD2, function() tab = t[1] draw() end, 15)
end
local pages = {}
for id in pairs(tabs) do pages[id] = W.make("Frame", { Name = "Hoja_" .. id, Position = UDim2.fromOffset(12, 46), Size = UDim2.fromOffset(736, 324), BackgroundTransparency = 1 }, body) end

local function ping()
	pcall(function()
		local s = W.make("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.6, PlaybackSpeed = 1.1 }, w.gui)
		s:Play()
		game:GetService("Debris"):AddItem(s, 2)
	end)
end
local function ask(...)
	if waiting then return end
	waiting = true
	local args = table.pack(...)
	local ok, r = pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
	waiting = false
	if not ok or type(r) ~= "table" then w:say("No hay señal con la tienda. Intenta otra vez.", W.AMBER) return end
	if r.ok == nil then state = r else
		state = r.state or state
		w:say(r.msg, r.ok and W.GREEN or W.AMBER)
		if r.ok then ping() end
		if r.big then task.delay(0.7, function() w:close() end) end
	end
	draw()
end

---------------------------------------------------------------------
-- CELULARES: four phones side by side
---------------------------------------------------------------------
local phones = {}
for i, p in ipairs(Goods.PHONES) do
	local card = W.box(pages.celulares, "Cel" .. i, (i - 1) * 186, 0, 178, 324, W.CARD, 12)
	local edge = W.make("UIStroke", { Color = p.color, Thickness = 2, Enabled = false }, card)
	-- the phone: bigger the better it is, live on its screen
	local pw, ph = 54 + i * 5, 102 + i * 6
	local case = W.box(card, "Telefono", 89 - pw / 2, 14 + (126 - ph) / 2, pw, ph, p.color, 12)
	local glass = W.box(case, "Pantalla", 4, 6, pw - 8, ph - 12, Color3.fromRGB(18, 20, 30), 8)
	W.box(glass, "Camara", (pw - 8) / 2 - 7, 4, 14, 4, Color3.fromRGB(6, 6, 10), 2)
	local live = W.text(glass, "EnVivo", "EN VIVO", (pw - 8) / 2 - 20, 14, 40, 12, 8, W.WHITE, "c", Enum.Font.GothamBlack)
	live.BackgroundColor3, live.BackgroundTransparency = Color3.fromRGB(226, 32, 46), 0
	W.round(live, 4)
	for n = 1, 3 do W.box(glass, "Chat" .. n, 6, ph - 44 + n * 8, 14 + (n * 7 + i * 5) % 17, 4, Color3.fromRGB(90, 96, 116), 2) end
	for n = 1, i do W.box(case, "Lente" .. n, pw - 6, 12 + n * 9, 3, 6, Color3.fromRGB(16, 18, 24), 1) end
	W.text(card, "Nombre", p.name, 8, 146, 162, 24, 19, W.WHITE, "c", Enum.Font.GothamBlack)
	W.text(card, "Texto", p.text, 10, 170, 158, 40, 14, W.GREY, "c")
	local price = W.text(card, "Precio", Goods.money(p.price), 8, 214, 162, 30, 23, W.GREEN, "c", Enum.Font.GothamBlack)
	local b = W.button(card, "Comprar", "COMPRAR", 12, 262, 154, 50, W.GREEN, nil, 16)
	phones[i] = { edge = edge, price = price, b = b }
	W.twoTaps(b, "¿SEGURO? " .. Goods.money(p.price), function() ask("comprar", "tel", i) end)
end

---------------------------------------------------------------------
-- EQUIPO: four things with three levels each
---------------------------------------------------------------------
local gear = {}
for i, id in ipairs(Goods.GEAR_ORDER) do
	local g = Goods.GEAR[id]
	local card = W.box(pages.equipo, id, ((i - 1) % 2) * 372, math.floor((i - 1) / 2) * 166, 364, 158, W.CARD, 12)
	W.text(card, "Icono", g.icon, 10, 12, 56, 56, 40, W.WHITE, "c")
	W.text(card, "Nombre", g.name, 74, 10, 190, 26, 19, W.WHITE, "l", Enum.Font.GothamBlack)
	W.text(card, "Texto", g.text, 74, 34, 280, 22, 13, W.GREY)
	local lamps = {}
	for n = 1, 3 do lamps[n] = W.box(card, "Nivel" .. n, 270 + (n - 1) * 28, 18, 22, 10, W.CARD2, 4) end
	local now = W.text(card, "Ahora", "", 14, 72, 200, 34, 14, W.WHITE)
	local after = W.text(card, "Sigue", "", 14, 108, 200, 40, 14, W.GREEN)
	local b = W.button(card, "Comprar", "", 222, 78, 130, 66, W.GREEN, nil, 15)
	gear[id] = { lamps = lamps, now = now, after = after, b = b }
	W.twoTaps(b, "¿SEGURO?", function() if state then ask("comprar", id, (state.equipo[id] or 0) + 1) end end)
end

---------------------------------------------------------------------
-- Only for the owner of the game: how it starts for somebody new
---------------------------------------------------------------------
local test = W.button(w.foot, "ComoNuevo", "VER COMO NUEVO", 548, 4, 182, 32, W.CARD2, nil, 13)
test.Visible = false
W.twoTaps(test, "¿EMPEZAR SIN CEL?", function()
	ask("nuevo")
	task.delay(1.2, function() w:close() end)
end)

draw = function()
	for id, b in pairs(tabs) do
		b.BackgroundColor3 = id == tab and BLUE or W.CARD2
		pages[id].Visible = id == tab
	end
	if not state then return end
	w:cash(state.cash)
	test.Visible = state.dueno == true and state.tel > 0
	local free = state.prueba -- (looking at it as somebody new, the owner pays nothing)
	for i, p in ipairs(phones) do
		local cost = Goods.PHONES[i].price
		local have, first = state.tel >= i, state.tel == 0
		p.edge.Enabled = state.tel == i or (first and i == 1)
		p.b.Text = state.tel == i and "✓ ES EL TUYO" or (have and "✓" or "COMPRAR")
		p.b.Active, p.b.AutoButtonColor = not have, not have
		p.b.BackgroundColor3 = have and W.CARD2 or ((state.cash >= cost or free) and W.GREEN or Color3.fromRGB(70, 74, 86))
		p.price.Text = have and "" or (free and "GRATIS (prueba)" or Goods.money(cost))
		p.price.TextSize = free and 15 or 23
	end
	for id, g in pairs(gear) do
		local info, lv = Goods.GEAR[id], state.equipo[id] or 0
		for n = 1, 3 do g.lamps[n].BackgroundColor3 = n <= lv and W.AMBER or W.CARD2 end
		g.now.Text = lv > 0 and "Tienes: " .. info.says[lv] or "Todavía no lo tienes"
		g.now.TextColor3 = lv > 0 and W.WHITE or W.GREY
		g.after.Text = lv < 3 and "Nivel " .. lv + 1 .. ": " .. info.says[lv + 1] or "¡Ya es el mejor!"
		local cost = info.price[lv + 1]
		g.b.Text = state.tel == 0 and "PRIMERO UN CELULAR" or (cost and "NIVEL " .. lv + 1 .. "\n" .. Goods.money(cost) or "✓")
		g.b.Active = cost ~= nil and state.tel > 0
		g.b.BackgroundColor3 = (state.tel == 0 or not cost) and W.CARD2 or ((state.cash >= cost or free) and W.GREEN or Color3.fromRGB(70, 74, 86))
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local part = prompt.Parent
	if prompt.Name ~= "PromptCell" or not part or not CollectionService:HasTag(part, "CellConnect") then return end
	if not w:open() then
		if Window.seated() then Window.hint("Bájate del vehículo para comprar") end
		return
	end
	tab = part:GetAttribute("Ver") == "equipo" and "equipo" or "celulares"
	state = nil
	w:say("Cargando...", W.GREY)
	draw()
	ask("ver")
	if state then
		if state.tel == 0 then w:say(state.prueba and "Así lo ve alguien nuevo. Compra el primero: a ti no te cobra." or "Con tu primer celular sales EN VIVO y te empieza a ver la gente.")
		else w:say("Mejor celular = más gente. Mejor equipo = más donaciones y seguidores.") end
	end
end)
draw()
