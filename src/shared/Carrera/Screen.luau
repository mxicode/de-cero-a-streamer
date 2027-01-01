--[[
  DE CERO A STREAMER - Screen of the races (client; src/client/Carril and src/client/Arrancones use it)

    local screen = Screen.new(playerGui, { again = f, close = f }, style)     style = Screen.CABALLOS (also without it) or
                                Shared/Arranque/Slip: names, colors, and what stands in the middle of the card
    screen:bar(info)            the race: info = { time, place, of, marks = { { lane, part = 0..1, me }, ... },
                                zone = { from, to } = here the nitro belongs (blue), nil = not any more }, nil = gone
    screen:pulse(call)          right under it: two marks run to the middle and meet when it is time for CAMBIO (ARRE). call = Lead.race
                                (due, after: seconds until the next two), nil = gone
    screen:verdict(word, color) what the last press was worth, for a moment
    screen:say(text, sub, color, seconds)     big letters under it (nil seconds = until the next ones; nil text = gone)
    screen:lights(info)         the start lights, where the race will be: info = { ambers = 0..3, green, red }, nil = gone
    screen:card(result, more)   who won, by how much, what it pays, REVANCHA. nil = gone
    screen:curtain(text)        black while the horse is taken to the gate; nil = open again
    screen:fit()                after the size of the screen changed (by itself, too)

  Everything stands in the free sky between the stream panel and the buttons BAJAR and MENÚ (Ui.sky), never on the chat and
  never on the pedals, under the name of the game (it has to be on every clip) and under what a mission says. The card has the
  tag SobreManejo: fingers on it don't press anything underneath.
]]
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Carril = require(Shared.Carril)
local Pace = require(Shared.Carrera.Pace)
local Ui = require(Shared.Vehicle.Ui)
local Icons = require(Shared.Icons)

local Screen = {}
Screen.__index = Screen

local BLACK, BOLD = Enum.Font.GothamBlack, Enum.Font.GothamBold
local GOLD, GREEN, GREY, RED = Color3.fromRGB(255, 214, 80), Color3.fromRGB(70, 220, 120), Color3.fromRGB(176, 182, 194), Color3.fromRGB(255, 96, 84)
Screen.GOLD, Screen.GREEN, Screen.GREY, Screen.RED, Screen.BLUE = GOLD, GREEN, GREY, RED, Ui.BLUE
-- the start lights: three ambers, green, red
local AMBER = Color3.fromRGB(255, 186, 30)
local ON = { AMBER, AMBER, AMBER, Color3.fromRGB(50, 255, 100), Color3.fromRGB(255, 46, 40) }
local OFF = { Color3.fromRGB(64, 48, 22), Color3.fromRGB(64, 48, 22), Color3.fromRGB(64, 48, 22), Color3.fromRGB(20, 56, 32), Color3.fromRGB(62, 22, 22) }
local function rgb(c) return Color3.fromRGB(c[1], c[2], c[3]) end
local LEAD = 0.9 -- seconds one sees the moment coming
local function goodOf(style) return style.hud == "CarrilHUD" and Pace.HORSES.close or Pace.GOOD end

local function gui(name, order, inset)
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.DisplayOrder, g.IgnoreGuiInset = name, false, order, inset == true
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return g
end
local function text(parent, name, font, size, color, align)
	local l = Instance.new("TextLabel")
	l.Name, l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3, l.Text = name, 1, font, size, color or Ui.WHITE, ""
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = parent
	return l
end
-- as big as it fits, never bigger than `size`
local function fits(l, size, least)
	l.TextScaled, l.TextWrapped = true, true
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize, c.MinTextSize = size, least or 8
	c.Parent = l
	return l
end
local function put(o, x, y, w, h) o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h) end
Screen.text, Screen.fits, Screen.put = text, fits, put

---------------------------------------------------------------------
-- The middle of the card at the horse track: the photo at the line and the two times. The race goes to the left (the little
-- horse of every phone looks that way), the first nose is on the line and the other one as far behind as it really was, one
-- body = one horse
---------------------------------------------------------------------
local Photo = {}
Photo.__index = Photo
function Photo.new(card)
	local self = setmetatable({ runs = {} }, Photo)
	local photo = Ui.frame(card, "Foto", Color3.fromRGB(150, 112, 76), 0)
	photo.ClipsDescendants = true
	Ui.corner(photo, 7)
	self.photo = photo
	local wire = Ui.frame(photo, "Raya", Ui.WHITE, 0)
	wire.ZIndex = 3
	self.wire = wire
	for i = 1, 2 do
		local r = {}
		r.horse = text(photo, "Caballo" .. i, BOLD, 30, Ui.WHITE, Enum.TextXAlignment.Left)
		r.horse.Text, r.horse.ZIndex = "🐎", 2
		r.name = text(photo, "Nombre" .. i, BLACK, 11, Ui.WHITE, Enum.TextXAlignment.Right)
		r.name.TextStrokeTransparency, r.name.ZIndex, r.name.TextTruncate = 0.5, 4, Enum.TextTruncate.AtEnd
		fits(r.name, 11, 7).TextWrapped = false
		self.runs[i] = r
	end
	self.times = fits(text(card, "Tiempos", BOLD, 14, Ui.WHITE), 14)
	return self
end
-- where it goes on the card -> how much room it takes
function Photo:place(x, y, w, small)
	self.wide, self.tall = w, small and 46 or 58
	put(self.photo, x, y, w, self.tall)
	put(self.times, x, y + self.tall + 5, w, 19)
	return self.tall + 5 + 19 + 2
end
function Photo:show(r)
	self.times.Text = r.times or ""
	local w, h = self.wide, self.tall
	self.photo.Visible = r.runs ~= nil
	local line = 26
	put(self.wire, line, 0, 2, h)
	local size = math.floor(math.min(h * 0.62, w * 0.24))
	local body = size * 0.95
	local most = w - line - size - 4
	for i, q in ipairs(self.runs) do
		local run = r.runs and r.runs[i]
		q.horse.Visible, q.name.Visible = run ~= nil, run ~= nil
		if run then
			local x = line + math.min(run.behind * body, most)
			q.horse.TextSize = size
			put(q.horse, x, (i - 1) * (h - size - 4) * 0.8 + 1, size + 8, size + 2)
			q.name.Text = run.name
			q.name.TextColor3 = run.me and GOLD or Ui.WHITE
			-- next to the horse, on the side with more room
			local right = w - x - size - 14
			if right > 70 or right > x - line - 14 then
				q.name.TextXAlignment = Enum.TextXAlignment.Left
				put(q.name, x + size + 10, (i - 1) * (h - size - 4) * 0.8 + size * 0.3, right, 14)
			else
				q.name.TextXAlignment = Enum.TextXAlignment.Right
				put(q.name, line + 8, (i - 1) * (h - size - 4) * 0.8 + size * 0.3, x - line - 14, 14)
			end
		end
	end
end

-- hud, curtain = names of its two ScreenGuis; road = the color of the way, lines = marks on it (0..1), cloth = colors of each lane;
-- seconds = how long the card stays; body = the middle of the card
Screen.CABALLOS = { hud = "CarrilHUD", curtain = "CarrilTelon", road = Color3.fromRGB(150, 112, 76), lines = { 0.25, 0.5, 0.75 }, cloth = Carril.CLOTH, seconds = Carril.REVENGE, body = Photo }

function Screen.new(playerGui, on, style)
	style = style or Screen.CABALLOS
	local self = setmetatable({ on = on or {}, marks = {}, shown = 0, root = playerGui, style = style }, Screen)
	local g = gui(style.hud, 23)
	self.gui = g

	---------------------------------------------------------------- the race
	local bar = Ui.frame(g, "Barra", Ui.PANEL, 0.22)
	Ui.corner(bar, 9)
	bar.Visible = false
	self.barra = bar
	self.place = text(bar, "Lugar", BLACK, 20, GOLD, Enum.TextXAlignment.Left)
	self.clock = Ui.steady(text(bar, "Reloj", BLACK, 20, Ui.WHITE, Enum.TextXAlignment.Right), "0123456789.")
	local way = Ui.frame(bar, "Pista", style.road, 0)
	Ui.corner(way, 4)
	self.way = way
	for _, part in ipairs(style.lines) do
		local t = Ui.frame(way, "Vara", Ui.WHITE, 0.45)
		t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0), UDim2.fromScale(part, 0), UDim2.new(0, 2, 1, 0)
	end
	local line = Ui.frame(way, "Meta", Ui.WHITE)
	line.AnchorPoint, line.Position, line.Size = Vector2.new(1, 0.5), UDim2.fromScale(1, 0.5), UDim2.new(0, 5, 1, 12)
	for i = 0, 3 do
		local q = Ui.frame(line, "Cuadro", Ui.INK)
		q.Position, q.Size = UDim2.fromScale(i % 2 * 0.5, i / 4), UDim2.fromScale(0.5, 0.25)
	end

	local zone = Ui.frame(way, "Zona", Ui.BLUE, 0.1)
	zone.Visible, zone.ZIndex = false, 2
	Ui.corner(zone, 4)
	self.zona = zone

	---------------------------------------------------------------- the beat
	local pulse = Ui.frame(g, "Pulso", Ui.INK, 0.12)
	pulse.ClipsDescendants, pulse.Visible = true, false
	Ui.corner(pulse, 8)
	self.pulso = pulse
	self.good, self.perfect = Ui.frame(pulse, "Bien", GREEN, 0.62), Ui.frame(pulse, "Perfecto", GOLD, 0.12)
	self.hands = {}
	for i = 1, 4 do -- two pairs: the next one, and the one after that
		local m = Ui.frame(pulse, "Marca" .. i, Ui.WHITE, i > 2 and 0.55 or 0)
		m.ZIndex, m.AnchorPoint = 3, Vector2.new(0.5, 0.5)
		Ui.corner(m, 3)
		self.hands[i] = m
	end
	self.word2 = text(g, "Fallo", BLACK, 20, GOLD)
	self.word2.TextStrokeTransparency, self.word2.Visible = 0.35, false

	---------------------------------------------------------------- the start lights
	local lamps = Ui.frame(g, "Luces", Ui.INK, 0.08)
	Ui.corner(lamps, 9)
	Ui.stroke(lamps, Ui.AMBER, 0.45, 1.5)
	lamps.Visible = false
	self.luces, self.lamps = lamps, {}
	for i = 1, 5 do
		local f = Ui.frame(lamps, "Foco" .. i, OFF[i])
		Ui.corner(f, 30)
		self.lamps[i] = { frame = f, edge = Ui.stroke(f, ON[i], 1, 3), on = false }
	end

	---------------------------------------------------------------- big letters
	local say = Ui.frame(g, "Aviso", Ui.PANEL, 0.18)
	Ui.corner(say, 10)
	say.Visible = false
	self.aviso = say
	self.big = fits(text(say, "Grande", BLACK, 30, GOLD), 30)
	self.small = fits(text(say, "Chico", BOLD, 15, Ui.WHITE), 15)

	---------------------------------------------------------------- the card
	local card = Ui.frame(g, "Tarjeta", Ui.PANEL, 0.06)
	card.Active = true -- (a finger on it does nothing to what is below)
	Ui.corner(card, 12)
	self.edge = Ui.stroke(card, GOLD, 0.2, 2)
	card.Visible = false
	CollectionService:AddTag(card, "SobreManejo")
	self.tarjeta = card
	self.title = fits(text(card, "Titulo", BLACK, 24, GOLD), 24)
	self.body = style.body.new(card)
	self.pay = fits(text(card, "Premio", BLACK, 17, GREEN), 17)
	self.tip = fits(text(card, "Consejo", BOLD, 12, GREY), 12)
	local function button(name, color)
		local b = Instance.new("TextButton")
		b.Name, b.BackgroundColor3, b.BorderSizePixel, b.AutoButtonColor, b.Font, b.TextColor3, b.Text = name, color, 0, true, BLACK, Ui.WHITE, ""
		b.Parent = card
		Ui.corner(b, 9)
		return fits(b, 15)
	end
	self.again = button("Revancha", Color3.fromRGB(30, 140, 80))
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = self.again
	self.shut = button("Cerrar", Color3.fromRGB(58, 60, 72))
	Icons.new(self.shut, "close", 18, Ui.WHITE)
	local timer = Ui.frame(card, "Reloj", GOLD, 0.25)
	self.timer = timer
	self.again.Activated:Connect(function() if self:awake() and self.on.again then self.on.again() end end)
	self.shut.Activated:Connect(function()
		if not self:awake() then return end
		self:card(nil)
		if self.on.close then self.on.close() end
	end)
	g.Parent = playerGui

	---------------------------------------------------------------- the curtain
	local c = gui(style.curtain, 90, true)
	c.Enabled = false
	local black = Ui.frame(c, "Negro", Color3.new(0, 0, 0), 1)
	black.Size = UDim2.fromScale(1, 1)
	self.black = black
	self.word = text(black, "Texto", BLACK, 24, Ui.WHITE)
	self.word.Size, self.word.TextTransparency = UDim2.fromScale(1, 1), 1
	self.telon = c
	c.Parent = playerGui

	self:fit()
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:fit() end)
	task.spawn(function() -- a mission can begin or end meanwhile
		local mission = playerGui:WaitForChild("MissionHUD", 60)
		for _, name in ipairs({ "Status", "Timer" }) do
			local l = mission and mission:WaitForChild(name, 10)
			if l then l:GetPropertyChangedSignal("Visible"):Connect(function() self:stand() end) end
		end
	end)
	return self
end

-- (a tap meant for something that was there a moment ago must not press REVANCHA)
function Screen:awake() return self.tarjeta.Visible and os.clock() - self.shown > 0.45 end

function Screen:fit()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local view = camera.ViewportSize
	local W = self.gui.AbsoluteSize.X > 50 and self.gui.AbsoluteSize.X or view.X
	local H = self.gui.AbsoluteSize.Y > 50 and self.gui.AbsoluteSize.Y or view.Y - GuiService:GetGuiInset().Y
	local sky = Ui.sky(W, view)
	local k, w = sky.k, math.floor(sky.w)
	local h = math.floor(52 * k)
	self.sky, self.x, self.h = sky, math.floor(sky.x - w / 2), h
	self.barra.Size = UDim2.fromOffset(w, h)
	put(self.place, 10, 1, 90, math.floor(24 * k))
	self.clock:each(function(l) put(l, w - 100, 1, 90, math.floor(24 * k)) end)
	local thick = math.floor(9 * k)
	put(self.way, 16, h - thick - math.floor(8 * k), w - 32, thick)
	-- the beat: as wide as the bar. The marks need LEAD seconds from the edge to the middle
	local ph = math.floor(24 * k)
	self.ph, self.run = ph, (w / 2 - 8) / LEAD
	self.pulso.Size = UDim2.fromOffset(w, ph)
	local function middle(f, seconds) put(f, math.floor(w / 2 - seconds * self.run), 0, math.floor(2 * seconds * self.run), ph) end
	middle(self.good, goodOf(self.style)) middle(self.perfect, Pace.PERFECT)
	for _, m in ipairs(self.hands) do m.Size = UDim2.fromOffset(math.max(4, math.floor(6 * k)), ph - 4) end
	self.word2.Size, self.word2.TextSize = UDim2.fromOffset(w, math.floor(24 * k)), math.floor(21 * k)
	self.luces.Size = UDim2.fromOffset(w, h)
	local size, space = math.floor(34 * k), math.floor(12 * k)
	if size * 5 + space * 4 > w - 20 then size, space = math.floor((w - 20) * 0.16), math.floor((w - 20) * 0.05) end
	local lx = math.floor((w - size * 5 - space * 4) / 2)
	for i, l in ipairs(self.lamps) do put(l.frame, lx + (i - 1) * (size + space), math.floor((h - size) / 2), size, size) end
	self:letters()

	local cw = math.min(w, 380)
	local small = H < 330
	local a = { title = 30, pay = 22, tip = small and 0 or 17, button = 42 }
	local cy, gap = 8, 5
	local cx = 12
	put(self.title, cx, cy, cw - 24, a.title) cy += a.title + gap
	cy += self.body:place(cx, cy, cw - 24, small)
	put(self.pay, cx, cy, cw - 24, a.pay) cy += a.pay + 2
	self.tip.Visible = a.tip > 0
	put(self.tip, cx, cy, cw - 24, math.max(a.tip, 1)) cy += a.tip + (a.tip > 0 and gap or 2)
	put(self.again, cx, cy, cw - 24 - 54, a.button)
	put(self.shut, cw - 12 - 46, cy, 46, a.button)
	cy += a.button + 9
	put(self.timer, cx, cy - 5, cw - 24, 2)
	self.tarjeta.Size = UDim2.fromOffset(cw, cy)
	self.cx, self.width = math.floor(sky.x - cw / 2), cw - 24
	self:stand()
	if self.result then self.body:show(self.result) end
end

-- under the name of the game; during a mission under what it says. (Everybody else who writes there looks at the attribute
-- Ocupado: "letras" = the bar or big letters, "tarjeta" = the card. The hints of the driving wait, the stream's banners move)
function Screen:stand()
	local top = self.barra.Visible or self.luces.Visible
	local full = self.tarjeta.Visible and "tarjeta" or (top or self.aviso.Visible) and "letras" or nil
	if self.gui:GetAttribute("Ocupado") ~= full then self.gui:SetAttribute("Ocupado", full) end
	if not self.sky then return end
	local y, k = self.sky.y, self.sky.k
	local mission = self.root:FindFirstChild("MissionHUD")
	local status, clock = mission and mission:FindFirstChild("Status"), mission and mission:FindFirstChild("Timer")
	local busy = status and status.Visible
	self.tarjeta.Position = UDim2.fromOffset(self.cx, math.floor(y + (busy and 21 * k or 26))) -- (the card stands in front of it)
	y = math.floor(y + (clock and clock.Visible and 99 * k or busy and 64 * k or 26))
	self.barra.Position, self.luces.Position = UDim2.fromOffset(self.x, y), UDim2.fromOffset(self.x, y)
	if top then y += self.h + 5 end
	self.pulso.Position, self.word2.Position = UDim2.fromOffset(self.x, y), UDim2.fromOffset(self.x, y + self.ph + 1)
	if self.pulso.Visible then y += self.ph + math.floor(26 * k) end
	self.aviso.Position = UDim2.fromOffset(self.x, y)
end

---------------------------------------------------------------------
function Screen:bar(info)
	if self.barra.Visible ~= (info ~= nil) then
		self.barra.Visible = info ~= nil
		self:stand()
	end
	if not info then return end
	self.clock:set(string.format("%.1f", info.time))
	local place = info.place and info.place .. "° de " .. info.of or ""
	if self.place.Text ~= place then
		self.place.Text = place
		self.place.TextColor3 = info.place == 1 and GOLD or Ui.WHITE
	end
	for i, m in ipairs(info.marks) do
		local d = self.marks[i]
		if not d then
			local f = Ui.frame(self.way, "Caballo", Ui.WHITE)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			Ui.corner(f, 20)
			d = { frame = f, edge = Ui.stroke(f, Ui.INK, 0.2, 1.5), label = text(f, "Numero", BLACK, 11) }
			d.label.Size = UDim2.fromScale(1, 1)
			self.marks[i] = d
		end
		if d.lane ~= m.lane or d.me ~= m.me then
			d.lane, d.me = m.lane, m.me
			local cloth = self.style.cloth[m.lane]
			d.frame.BackgroundColor3, d.label.TextColor3, d.label.Text = rgb(cloth[1]), rgb(cloth[2]), tostring(m.lane)
			local s = math.floor((m.me and 22 or 16) * self.sky.k)
			d.frame.Size, d.frame.ZIndex, d.label.ZIndex = UDim2.fromOffset(s, s), m.me and 5 or 4, m.me and 6 or 5
			d.label.TextSize = math.floor((m.me and 14 or 11) * self.sky.k)
			d.edge.Color, d.edge.Thickness = m.me and GOLD or Ui.INK, m.me and 2.5 or 1.5
		end
		d.frame.Visible = true
		d.frame.Position = UDim2.fromScale(math.clamp(m.part, 0, 1), 0.5)
	end
	for i = #info.marks + 1, #self.marks do self.marks[i].frame.Visible = false end
	local z = info.zone
	if self.zona.Visible ~= (z ~= nil) then self.zona.Visible = z ~= nil end
	if z and z ~= self.zoned then
		self.zoned = z
		self.zona.Position, self.zona.Size = UDim2.fromScale(z[1], 0), UDim2.fromScale(z[2] - z[1], 1)
	end
end

function Screen:pulse(call)
	if self.pulso.Visible ~= (call ~= nil) then
		self.pulso.Visible = call ~= nil
		if not call then self.word2.Visible = false end
		self:stand()
	end
	if not call then return end
	local w, y = self.sky and math.floor(self.sky.w) or 300, self.ph / 2
	local late = call.due ~= nil and call.due < -Pace.PERFECT
	for i, m in ipairs(self.hands) do
		local due = i > 2 and call.after or i <= 2 and call.due or nil
		local on = due ~= nil and math.abs(due) < LEAD + 0.05
		if m.Visible ~= on then m.Visible = on end
		if on then
			m.Position = UDim2.fromOffset(w / 2 + (i % 2 == 0 and 1 or -1) * math.abs(due) * self.run, y)
			if i <= 2 then m.BackgroundColor3 = late and RED or Ui.WHITE end
		end
	end
	local shine = (call.glow or 0) > 0.95 and 0 or 0.35
	if self.perfect.BackgroundTransparency ~= shine then self.perfect.BackgroundTransparency = shine end
end

local verdicts = 0
function Screen:verdict(word, color)
	verdicts += 1
	local my = verdicts
	self.word2.Text, self.word2.TextColor3, self.word2.Visible = word, color or GOLD, self.pulso.Visible
	task.delay(0.55, function() if verdicts == my then self.word2.Visible = false end end)
end

function Screen:lights(info)
	if self.luces.Visible ~= (info ~= nil) then
		self.luces.Visible = info ~= nil
		self:stand()
	end
	if not info then return end
	for i, l in ipairs(self.lamps) do
		local on
		if i < 4 then on = not info.green and not info.red and info.ambers >= i elseif i == 4 then on = info.green == true else on = info.red == true end
		if on ~= l.on then
			l.on = on
			l.frame.BackgroundColor3, l.edge.Transparency = on and ON[i] or OFF[i], on and 0.45 or 1
		end
	end
end

-- the box of the big letters is as high as what it says
function Screen:letters()
	if not self.sky then return end
	local k, w, alone = self.sky.k, math.floor(self.sky.w), self.small.Text == ""
	self.aviso.Size = UDim2.fromOffset(w, math.floor((alone and 42 or 62) * k))
	put(self.big, 8, math.floor((alone and 4 or 3) * k), w - 16, math.floor(34 * k))
	put(self.small, 8, math.floor(37 * k), w - 16, math.floor(20 * k))
end

local sayId = 0
function Screen:say(big, sub, color, seconds)
	sayId += 1
	local my = sayId
	self.aviso.Visible = big ~= nil
	self:stand()
	if not big then return end
	self.big.Text, self.big.TextColor3 = big, color or GOLD
	self.small.Text = sub or ""
	self:letters()
	if seconds then
		task.delay(seconds, function()
			if sayId == my then
				self.aviso.Visible = false
				self:stand()
			end
		end)
	end
end

---------------------------------------------------------------------
-- The card
---------------------------------------------------------------------
-- result = { title, color, pay, tip, again, seconds, and for the middle: runs = { { name, behind = bodies, me }, ... }, times (or what
-- Arranque/Slip wants) }
function Screen:card(result)
	self.result = result
	self.tarjeta.Visible = result ~= nil
	self:stand()
	if not result then return end
	self.shown = os.clock()
	self.title.Text, self.title.TextColor3, self.edge.Color = result.title, result.color or GOLD, result.color or GOLD
	self.pay.Text, self.tip.Text = result.pay or "", result.tip or ""
	self.pay.TextColor3 = result.payColor or GREEN
	self.again.Text = result.again or "REVANCHA"
	self.body:show(result)
	local seconds = result.seconds or self.style.seconds
	local w = self.width
	self.timer.Size = UDim2.fromOffset(w, 2)
	TweenService:Create(self.timer, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset(0, 2) }):Play()
	local mine = result
	task.delay(seconds, function()
		if self.result == mine then
			self:card(nil)
			if self.on.close then self.on.close() end
		end
	end)
end

function Screen:curtain(word)
	local on = word ~= nil
	if on then
		self.telon.Enabled = true
		self.word.Text = word
	end
	self.dark = on
	local info = TweenInfo.new(on and 0.18 or 0.35)
	TweenService:Create(self.black, info, { BackgroundTransparency = on and 0 or 1 }):Play()
	TweenService:Create(self.word, info, { TextTransparency = on and 0 or 1 }):Play()
	if not on then task.delay(0.4, function() if not self.dark then self.telon.Enabled = false end end) end
end

return Screen
