--[[
  DE CERO A STREAMER - The boards of the plaza (client): the top of the week and who cooperates, on the walls of the plaza and in the
  window of the MENÚ. What they say comes from ReplicatedStorage.PlazaEstado (src/server/TopSemana), rules and words from Shared/Plaza.

    Tablero.rows("carreras")                       what the server says: { { i = user id, n = name, v = value }, ... the best first }
    local b = Tablero.top(parent, w, h, list)      one list of the week, as on the wall: first to third big, fourth to tenth below
    local b = Tablero.split(parent, w, h, list)    the same for a wide window: the first three left, the others right
    local b = Tablero.donors(parent, w, h, what)   "siempre" or "semana": ten at a time, in two columns
    b:update(me)                                   writes what has changed. me = my user id (that row is marked)
]]
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Plaza = require(script.Parent.Parent.Plaza)

local Tablero = {}
Tablero.__index = Tablero

local rgb = Color3.fromRGB
local BG, CARD, WHITE, GREY, GREEN, GOLD = rgb(20, 18, 28), rgb(36, 33, 48), rgb(255, 255, 255), rgb(168, 166, 184), rgb(70, 214, 124), rgb(255, 207, 74)
local MEDAL = { GOLD, rgb(214, 220, 232), rgb(226, 152, 92) }
local MINE = rgb(96, 74, 18)
local ROBUX = utf8.char(0xE002) -- (Roblox's own letter for it)
Tablero.PAGE = 7                -- seconds until the next ten donors

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local ALIGN = { l = Enum.TextXAlignment.Left, c = Enum.TextXAlignment.Center, r = Enum.TextXAlignment.Right }
local function text(parent, name, x, y, w, h, size, color, align, font)
	return make("TextLabel", { Name = name, BackgroundTransparency = 1, Text = "", Font = font or Enum.Font.GothamBold, TextSize = size, TextColor3 = color, TextXAlignment = ALIGN[align or "l"],
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, parent)
end
local function round(o, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function write(l, t) if l.Text ~= t then l.Text = t end end
local function comma(n)
	local s = string.gsub(string.reverse(tostring(math.floor(n))), "(%d%d%d)", "%1,")
	s = string.reverse(s)
	return string.sub(s, 1, 1) == "," and string.sub(s, 2) or s
end
Tablero.comma = comma

-- what the server says, taken apart only when it has changed
local read = {}
function Tablero.rows(what)
	local told = ReplicatedStorage:FindFirstChild("PlazaEstado")
	local json = told and told:GetAttribute(what) or nil
	local r = read[what]
	if not r or r.json ~= json then
		local ok, rows = pcall(function() return HttpService:JSONDecode(json or "[]") end)
		r = { json = json, rows = ok and type(rows) == "table" and rows or {} }
		read[what] = r
	end
	return r.rows
end
function Tablero.left() -- until the week ends: "3 días 4 h"
	local told = ReplicatedStorage:FindFirstChild("PlazaEstado")
	local ends = told and told:GetAttribute("Acaba")
	return ends and Plaza.left(ends - Workspace:GetServerTimeNow()) or nil
end

---------------------------------------------------------------------
-- One row: number, picture (if it is high enough), name, a small line below it, value
---------------------------------------------------------------------
local function name(parent, x, y, w, h, size, font) -- (a long one gets smaller)
	local l = text(parent, "Nombre", x, y, w, h, size, WHITE, "l", font)
	l.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = size }, l)
	return l
end
local function row(parent, x, y, w, h, side)
	local big = h >= 56
	local f = make("Frame", { Name = "Fila", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h - (big and 6 or 3)), BackgroundColor3 = CARD, BorderSizePixel = 0 }, parent)
	round(f, big and 10 or 6)
	h -= big and 6 or 3
	local r = { f = f, big = big, narrow = w < 560 }
	local n = big and h * (r.narrow and 0.5 or 0.62) or h * 1.5
	r.place = make("TextLabel", { Name = "Lugar", Text = "", Font = Enum.Font.GothamBlack, TextSize = h * (big and 0.4 or 0.62), TextColor3 = GREY, BackgroundTransparency = 1, Position = UDim2.fromOffset(big and 6 or 2, 0), Size = UDim2.fromOffset(n, h) }, f)
	local at = n + (big and 12 or 6)
	if not big then
		r.name = name(f, at, h * 0.14, w - at - side - 16, h * 0.72, h * 0.62)
		r.value = text(f, "Valor", w - side - 10, 0, side, h, h * 0.62, WHITE, "r", Enum.Font.GothamBlack)
		return r
	end
	r.face = make("ImageLabel", { Name = "Cara", BackgroundColor3 = rgb(58, 54, 76), BorderSizePixel = 0, Position = UDim2.fromOffset(at, 5), Size = UDim2.fromOffset(h - 10, h - 10), Image = "" }, f)
	round(r.face, 999)
	at += h
	if r.narrow then -- the value stands below the name
		r.name = name(f, at, h * 0.07, w - at - 12, h * 0.46, h * 0.31, Enum.Font.GothamBlack)
		r.small = text(f, "Detalle", at, h * 0.54, w - at - 12, h * 0.38, h * 0.25, GREY)
		r.value = text(f, "Valor", w - side - 12, h * 0.5, side, h * 0.44, h * 0.29, WHITE, "r", Enum.Font.GothamBlack)
	else
		r.name = name(f, at, h * 0.07, w - at - side - 20, h * 0.5, h * 0.4, Enum.Font.GothamBlack)
		r.small = text(f, "Detalle", at, h * 0.56, w - at - side - 20, h * 0.34, h * 0.27, GREY)
		r.value = text(f, "Valor", w - side - 12, 0, side, h, h * 0.42, WHITE, "r", Enum.Font.GothamBlack)
	end
	return r
end
-- e = { i, n, v } or nil (nobody yet)
local function fill(r, place, e, value, small, me, free, color)
	local who = e and e.i or 0
	write(r.place, tostring(place))
	local medal = MEDAL[place]
	r.place.TextColor3 = medal or GREY
	write(r.name, e and tostring(e.n) or free or "")
	r.name.TextColor3 = e and WHITE or GREY
	write(r.value, e and value or "")
	r.value.TextColor3 = color or WHITE
	if r.small then
		write(r.small, small or "")
		r.small.TextColor3 = GREEN
	elseif not e and small then
		write(r.value, small)
		r.value.TextColor3 = GREEN
	end
	r.f.BackgroundColor3 = e and me == e.i and MINE or CARD
	if r.face and r.who ~= who then
		r.who = who
		r.face.Image = who > 0 and "rbxthumb://type=AvatarHeadShot&id=" .. who .. "&w=150&h=150" or ""
	end
end

---------------------------------------------------------------------
local function new(parent, w, h)
	local f = make("Frame", { Name = "Tablero", Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1 }, parent)
	return setmetatable({ f = f, w = w, h = h, rows = {} }, Tablero)
end
local function weekly(self, me)
	local rows = Tablero.rows(self.list)
	for place, r in ipairs(self.rows) do
		local e = rows[place]
		local prize = "$" .. comma(Plaza.PRIZES[place])
		fill(r, place, e, e and Plaza.show(self.list, e.v) or nil, r.big and (r.narrow and prize or "Premio " .. prize) or (not e and prize or nil), me, r.big and "LUGAR LIBRE" or "·")
	end
	if self.ends then
		local left = Tablero.left()
		write(self.ends, left and "QUEDAN " .. string.upper(string.gsub(left, "í", "Í")) or "")
	end
end
function Tablero.top(parent, w, h, list)
	local self = new(parent, w, h)
	local l = Plaza.LIST[list]
	local c = rgb(l.color[1], l.color[2], l.color[3])
	self.list = list
	self.f.BackgroundColor3, self.f.BackgroundTransparency, self.f.BorderSizePixel = BG, 0, 0
	local top = h * 0.145
	local t = text(self.f, "Titulo", 18, 4, w * 0.62, top * 0.66, top * 0.6, c, "l", Enum.Font.GothamBlack)
	t.Text = l.name
	text(self.f, "Como", 19, top * 0.64, w * 0.66, top * 0.32, top * 0.25, GREY).Text = l.how
	self.ends = text(self.f, "Quedan", w * 0.55, 4, w * 0.45 - 18, top * 0.66, top * 0.28, WHITE, "r")
	local a, b = h * 0.158, h * 0.0535
	local y = top + 2
	for place = 1, 3 do self.rows[place] = row(self.f, 12, y + a * (place - 1), w - 24, a, w * 0.3) end
	y += 3 * a
	for place = 4, 10 do self.rows[place] = row(self.f, 12, y + b * (place - 4), w - 24, b, w * 0.3) end
	self.write = weekly
	return self
end
function Tablero.split(parent, w, h, list)
	local self = new(parent, w, h)
	self.list, self.write = list, weekly
	local half = (w - 12) / 2
	local wide = list == "horas" and 1 or 0.6 -- ("42 h 30 m" needs more room than "128")
	for place = 1, 3 do self.rows[place] = row(self.f, 0, (place - 1) * h / 3, half, h / 3, half * 0.42) end
	for place = 4, 10 do self.rows[place] = row(self.f, half + 12, (place - 4) * h / 7, half, h / 7, half * 0.34 * wide) end
	return self
end

---------------------------------------------------------------------
local WORDS = { siempre = { "DE SIEMPRE", "Gracias a quienes apoyan el juego" }, semana = { "ESTA SEMANA", "Quién ha cooperado desde el lunes" } }
local function giving(self, me)
	local rows = Tablero.rows(self.what)
	local n = #self.rows
	local pages = math.max(1, math.ceil(#rows / n))
	local page = self.still and 0 or math.floor(Workspace:GetServerTimeNow() / Tablero.PAGE) % pages
	for i, r in ipairs(self.rows) do
		local e = rows[page * n + i]
		r.f.Visible = e ~= nil
		if e then
			local p = Plaza.pillar(e.v)
			fill(r, page * n + i, e, ROBUX .. " " .. comma(e.v), nil, me, nil, GOLD)
			if r.small then
				write(r.small, self.what == "siempre" and p and p.name or "")
				if p then r.small.TextColor3 = rgb(p.color[1], p.color[2], p.color[3]) end
			end
		end
	end
	self.nobody.Visible = #rows == 0
	if self.page then write(self.page, pages > 1 and page + 1 .. " / " .. pages or "") end
end
function Tablero.donors(parent, w, h, what)
	local self = new(parent, w, h)
	self.what, self.write = what, giving
	self.f.BackgroundColor3, self.f.BackgroundTransparency, self.f.BorderSizePixel = BG, 0, 0
	local top = h * 0.16
	text(self.f, "Titulo", 20, 4, w * 0.7, top * 0.66, top * 0.58, GOLD, "l", Enum.Font.GothamBlack).Text = WORDS[what][1]
	text(self.f, "Como", 21, top * 0.63, w * 0.8, top * 0.32, top * 0.25, GREY).Text = WORDS[what][2]
	self.page = text(self.f, "Hoja", w * 0.7, 4, w * 0.3 - 20, top * 0.66, top * 0.3, GREY, "r")
	local a, half = (h - top - 8) / 5, (w - 36) / 2
	for i = 0, 9 do self.rows[i + 1] = row(self.f, 12 + (i >= 5 and half + 12 or 0), top + a * (i % 5), half, a, half * 0.3) end
	self.nobody = text(self.f, "Nadie", 20, top, w - 40, h - top, h * 0.085, WHITE, "c", Enum.Font.GothamBlack)
	self.nobody.Text = "TODAVÍA NADIE.\n¡SÉ EL PRIMERO!"
	return self
end
-- a plain list of them for the window: as many as fit, no pages
function Tablero.few(parent, w, h, what, n)
	local self = new(parent, w, h)
	self.what, self.write, self.still = what, giving, true
	text(self.f, "Titulo", 4, 0, w - 8, 26, 18, GOLD, "l", Enum.Font.GothamBlack).Text = WORDS[what][1]
	for i = 1, n do self.rows[i] = row(self.f, 0, 28 + (i - 1) * (h - 28) / n, w, (h - 28) / n, w * 0.3) end
	self.nobody = text(self.f, "Nadie", 0, 28, w, h - 28, 17, GREY, "c")
	self.nobody.Text = "Todavía nadie. ¡Sé el primero!"
	return self
end

function Tablero:update(me) self:write(me) end
function Tablero:destroy() self.f:Destroy() end

---------------------------------------------------------------------
-- On a wall of the plaza: letters on a part of the map
---------------------------------------------------------------------
local DOTS = 50 -- pixels per stud
function Tablero.wall(part, gui)
	local what = part:GetAttribute("Lista")
	if not what then return nil end
	local s = make("SurfaceGui", { Name = "Plaza_" .. what, Adornee = part, Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = DOTS, LightInfluence = 0,
		MaxDistance = 190, ResetOnSpawn = false, ClipsDescendants = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, gui)
	local w, h = part.Size.X * DOTS, part.Size.Y * DOTS
	local b = Plaza.LIST[what] and Tablero.top(s, w, h, what) or Tablero.donors(s, w, h, what)
	b.gui = s
	return b
end

return Tablero
