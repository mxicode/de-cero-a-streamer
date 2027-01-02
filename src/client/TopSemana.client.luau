--[[
  DE CERO A STREAMER - TOP SEMANA in the MENÚ (client): the boards of the plaza, anywhere and also while one drives.
  The button is made here; `HUD menu` puts it into its list. What the boards say: Shared/Plazuela/Tablero; prizes: Shared/Plaza.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plaza, W = require(Shared:WaitForChild("Plaza")), require(Shared:WaitForChild("Stores"):WaitForChild("Window"))
local Tablero = require(Shared:WaitForChild("Plazuela"):WaitForChild("Tablero"))
if not ReplicatedStorage:WaitForChild("PlazaEstado", 60) then return end
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local GOLD, DARK = rgb(255, 207, 74), rgb(26, 22, 12)

---------------------------------------------------------------------
local w, tabs, pages, on
local TABS = { "carreras", "clips", "horas", "dona" }
local NAMES = { carreras = "CARRERAS", clips = "CLIPS", horas = "EN VIVO", dona = "COOPERACHA" }
local UNIT = { carreras = { "carrera ganada", "carreras ganadas" }, clips = { "clip", "clips" } }
local function amount(list, v) return list == "horas" and Plaza.show(list, v) or v .. " " .. UNIT[list][v == 1 and 1 or 2] end

-- the line at the bottom: where I am, and what is missing for the first ten
local function mine()
	if on == "dona" then
		local n = player:GetAttribute("Donado") or 0
		w:say(n > 0 and "Tú has dado " .. Tablero.comma(n) .. " Robux. ¡Gracias! Los cochinitos están en la plaza de Los Mochis." or "Los cochinitos están en la plaza de Los Mochis: de 10, 50, 100 y 500 Robux.", W.WHITE)
		return
	end
	local v = math.floor(player:GetAttribute("Semana_" .. on) or 0)
	local rows, place = Tablero.rows(on), nil
	for i, r in ipairs(rows) do if r.i == player.UserId then place = i end end
	local text = "Tú: " .. amount(on, v)
	if place then
		text ..= " · vas en el lugar " .. place .. " · $" .. Tablero.comma(Plaza.PRIZES[place])
	else
		local last = rows[#Plaza.PRIZES]
		local need = math.max(1, (last and last.v or 0) - v + 1)
		text ..= on == "horas" and (need < 60 and " · ya casi entras al top 10" or " · te faltan " .. Plaza.show(on, need + 59) .. " para el top 10") or " · te " .. (need == 1 and "falta " or "faltan ") .. amount(on, need) .. " para el top 10"
	end
	local left = Tablero.left()
	w:say(text .. (left and " · quedan " .. left or ""), place and W.GREEN or W.WHITE)
end
local function refresh()
	for _, p in ipairs(pages[on].lists) do p:update(player.UserId) end
	mine()
end
local function show(id)
	on = id
	for _, t in ipairs(TABS) do
		local mineNow = t == id
		local c = Plaza.LIST[t] and Plaza.LIST[t].color or { 255, 207, 74 }
		tabs[t].BackgroundColor3 = mineNow and rgb(c[1], c[2], c[3]) or W.CARD2
		tabs[t].TextColor3 = mineNow and (t == "clips" or t == "dona") and DARK or W.WHITE
		pages[t].f.Visible = mineNow
	end
	pages[id].how.Text = Plaza.LIST[id] and Plaza.LIST[id].how .. ". Cada lunes se paga y se empieza de cero." or "No compras ventajas: tu nombre sale en la plaza y traes un título sobre la cabeza."
	refresh()
end
local function build()
	w = W.new({ name = "TopSemanaVentana", title = "TOP DE LA SEMANA", color = GOLD, ink = DARK, w = 760, h = 480, logo = 280, size = 22, foot = true, riding = true, sub = "Un premio por persona: el de tu mejor lugar" })
	w.sub.TextTruncate = Enum.TextTruncate.AtEnd
	tabs, pages = {}, {}
	for i, t in ipairs(TABS) do
		tabs[t] = W.button(w.body, "Pestana_" .. t, NAMES[t], 12 + (i - 1) * 185, 2, 181, 44, W.CARD2, function() show(t) end, 17)
		local f = W.make("Frame", { Name = "Hoja_" .. t, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 52), Size = UDim2.fromOffset(736, w.H - 54), Visible = false }, w.body)
		local p = { f = f, how = W.text(f, "Como", "", 2, 0, 732, 20, 14, W.GREY) }
		local lists = W.make("Frame", { Name = "Listas", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 24), Size = UDim2.fromOffset(736, w.H - 78) }, f)
		if t == "dona" then
			p.lists = { Tablero.few(lists, 362, w.H - 78, "siempre", 7), Tablero.few(lists, 362, w.H - 78, "semana", 7) }
			p.lists[2].f.Position = UDim2.fromOffset(374, 0)
		else p.lists = { Tablero.split(lists, 736, w.H - 78, t) } end
		pages[t] = p
	end
end
local function open()
	if not w then build() end
	if not w:open() then return end
	show(on or "carreras")
	task.spawn(function()
		while w.isOpen do
			task.wait(2)
			if w.isOpen then refresh() end
		end
	end)
end

---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "TopSemanaHUD"
gui.ResetOnSpawn = false
gui.Enabled = false -- (only the list of the MENÚ shows the button)
gui.Parent = player:WaitForChild("PlayerGui")
local b = Instance.new("TextButton")
b.Name = "TopButton"
b.Size = UDim2.fromOffset(128, 42)
b.BackgroundColor3, b.TextColor3 = GOLD, DARK
b.Font, b.TextSize, b.Text = Enum.Font.GothamBlack, 17, "🏆 TOP"
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, 10)
c.Parent = b
b.Activated:Connect(open)
b.Parent = gui
