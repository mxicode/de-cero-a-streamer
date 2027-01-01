--[[
  DE CERO A STREAMER - Look of the driving screen: colors, small builders and the plan of where everything goes (client)
  Shared by Cockpit (steering button, pedals, small buttons), Controls (what the fingers do), Options and Dash (gauges),
  and by the stream panel with its chat: the game is about the chat, so everything here leaves it as much room as it can.
]]

local Ui = {}

Ui.PANEL = Color3.fromRGB(18, 20, 26)
Ui.GREEN = Color3.fromRGB(40, 200, 110)
Ui.RED = Color3.fromRGB(235, 70, 70)
Ui.AMBER = Color3.fromRGB(255, 190, 40)
Ui.BLUE = Color3.fromRGB(90, 170, 255)
Ui.SKY = Color3.fromRGB(178, 236, 255) -- the lights of the nitro's level
Ui.CHUY = Color3.fromRGB(240, 120, 255) -- ... and Chuy's nitro
Ui.WHITE = Color3.new(1, 1, 1)
Ui.INK = Color3.fromRGB(8, 10, 14)
Ui.YELLOW = Color3.fromRGB(255, 190, 30) -- the MENÚ button

function Ui.corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function Ui.stroke(parent, color, transparency, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Ui.frame(parent, name, color, transparency)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or Ui.WHITE
	f.BackgroundTransparency = transparency or 0
	f.Parent = parent
	return f
end

function Ui.label(parent, text, font, position, size, maxText)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = font
	l.TextColor3 = Ui.WHITE
	l.TextScaled = true
	l.Position = position
	l.Size = size
	l.Parent = parent
	if maxText then
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = maxText
		c.Parent = l
	end
	return l
end

-- puts an object with a centered anchor on a rectangle { x, y, w, h } (pixels)
function Ui.place(object, r)
	object.Size = UDim2.fromOffset(r.w, r.h)
	object.Position = UDim2.fromOffset(r.x + r.w * object.AnchorPoint.X, r.y + r.h * object.AnchorPoint.Y)
	local c = object:FindFirstChildOfClass("UICorner")
	if c then c.CornerRadius = UDim.new(0, math.floor(math.min(r.w, r.h) * (object:GetAttribute("Round") or 0.22))) end
end

-- a gradient from one color to another (90 = top to bottom), or of transparency when given numbers
function Ui.fade(parent, turn, ...)
	local list = { ... }
	local g = Instance.new("UIGradient")
	g.Rotation = turn
	if type(list[1]) == "number" then
		local keys = {}
		for i, t in ipairs(list) do keys[i] = NumberSequenceKeypoint.new((i - 1) / (#list - 1), t) end
		g.Transparency = NumberSequence.new(keys)
	else
		local keys = {}
		for i, c in ipairs(list) do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#list - 1), c) end
		g.Color = ColorSequence.new(keys)
	end
	g.Parent = parent
	return g
end

---------------------------------------------------------------------
-- A text that changes all the time: the speed, the percent on a button. The letters of all texts in the game (signs in the
-- city too) share one small picture, and a phone throws out the ones that are not in use. A label whose text changes stays
-- empty until its new letters are drawn again, so a running number blinks or is not there at all. (Eze's screenshot of the
-- motorcycle, 2026-12-27: "mph" without a number.) So there are two of them: the new text goes on the one nobody sees, and
-- when its letters have had time, they change places. With `letters`, all it can ever say stays drawn as well.
--    local number = Ui.steady(label, "0123456789")   number:set(text, color)  every frame    number.label = the one that shows
--    number:each(f)      f(label) for all of them (place, size)
---------------------------------------------------------------------
local UNSEEN = 0.99 -- (letters that are completely transparent are not drawn at all)
local FRAMES, SECONDS = 4, 0.07 -- (and nobody can read a number that changes more than 12 times a second)
function Ui.steady(label, letters)
	local look, edge, color, z = label.TextTransparency, label.TextStrokeTransparency, label.TextColor3, label.ZIndex
	local function show(l, on)
		l.ZIndex = on and z + 1 or z -- (on top of all the hidden ones, which have the color of the panel behind them)
		l.TextTransparency = on and look or UNSEEN
		if edge < 1 then l.TextStrokeTransparency = on and edge or UNSEEN end
		l.TextColor3 = on and color or Ui.PANEL
	end
	show(label, true)
	local all = { label }
	local function copy(name, text)
		local l = label:Clone()
		l.Name = label.Name .. name
		l.Text = text
		show(l, false)
		l.Parent = label.Parent
		table.insert(all, l)
		return l
	end
	local spare = copy("Next", label.Text)
	for _, c in utf8.codes(letters or "") do copy("Letter", utf8.char(c)) end
	local self = { label = label }
	local wait, ready = 0, 0
	function self:set(text, wanted)
		if wait > 0 then
			wait -= 1
			if wait > 0 or os.clock() < ready then
				wait = math.max(wait, 1)
				return
			end
			wait = 0
			color = wanted or color
			show(spare, true)
			show(self.label, false)
			self.label, spare = spare, self.label
		end
		if text ~= self.label.Text then
			spare.Text = text
			wait, ready = FRAMES, os.clock() + SECONDS
		elseif wanted and wanted ~= color then
			color = wanted
			self.label.TextColor3 = color
		end
	end
	function self:each(f) for _, l in ipairs(all) do f(l) end end
	return self
end

---------------------------------------------------------------------
-- The top of the screen, shared by every script that puts something there
---------------------------------------------------------------------
-- the EN VIVO panel (StreamHUD): 256 x 86 at (10, 8). Returns the size of its texts and chat, and of the panel itself
Ui.STREAM_W, Ui.STREAM_H = 256, 86
function Ui.stream(viewport)
	local k = math.clamp(math.min(viewport.X, viewport.Y) / 620, 0.62, 1)
	return k, math.min(k * 1.35, (viewport.X - 160) / Ui.STREAM_W)
end
-- how far to the right the chat goes: as wide as that panel (in portrait the mission texts need the place next to it)
function Ui.chat(viewport)
	local k, big = Ui.stream(viewport)
	return 10 + (viewport.X > viewport.Y and Ui.STREAM_W * big or math.min(290 * k, viewport.X - 160))
end
-- a place for messages between two edges: in the middle of the screen, narrower or to one side when the chat is there.
-- Returns its middle and its width
function Ui.between(W, left, right)
	local w = math.clamp(2 * math.min(W / 2 - left, right - W / 2), math.min(300, right - left), 420)
	return math.max(left + w / 2, math.min(W / 2, right - w / 2)), w
end
-- the free sky between that panel and the buttons BAJAR and MENÚ: { x = its middle, w = width, y = where it starts, k = how
-- tall texts can be there (1 = as designed; less where the gauges are close) }.
-- On a small screen it is lower: next to the round buttons (CLIP, camera, reset: see Ui.plan), or in portrait next to the chat.
-- W = width of the ScreenGui
function Ui.sky(W, viewport)
	local _, big = Ui.stream(viewport)
	local landscape = viewport.X > viewport.Y
	local left, right, y = 20 + Ui.STREAM_W * big, W - (landscape and 268 or 146), 0
	if right - left < 190 then
		local row = math.max(168, math.ceil(viewport.Y * 0.47) + 2) -- how much of the right side those buttons take
		if landscape and W - row - left >= 130 then right, y = W - row, 48
		else
			right, y = W - 12, 98
			if 8 + Ui.STREAM_H * big < y then left = 8 + Ui.chat(viewport) end
		end
	end
	local w = math.min(right - left, 460)
	return { x = math.max(left + w / 2, math.min(W / 2, right - w / 2)), w = w, y = y, k = y > 0 and viewport.Y < 480 and 0.8 or 1 }
end

---------------------------------------------------------------------
-- Where everything goes, from the size of the screen, so nothing overlaps in portrait or landscape.
-- Returns rectangles { x, y, w, h } by name; `Steer` is what is drawn of the steering and `Thumb` the much bigger place where
-- a thumb moves it; `left` = how far down the left side is free (the chat ends there), `talk` = Vector3(middle, width, bottom
-- edge) of the free place for messages above the gauges.
-- `touch` = phone or tablet controls are showing. `choice` = the player's options (see Options). `chat` = see Ui.chat.
-- `has` = { nitro = , mods = , trick = }: does this vehicle have the button NITRO, the ones from Chuy, and the one for tricks
-- (the motorcycle and the horse)? The others leave their room. (Controls gets `animal` in it too: it changes how the buttons
-- look, not where they are.)
---------------------------------------------------------------------
Ui.SIZES = { chico = 0.86, normal = 1, grande = 1.14 }
function Ui.plan(W, H, touch, choice, chat, has)
	choice, chat, has = choice or {}, chat or 0, has or { nitro = true, mods = true }
	local short = math.min(W, H)
	local landscape = W > H
	local m = math.max(14, math.floor(short * 0.04))
	local u = math.clamp(short * (landscape and 0.24 or 0.19), 54, 120)
	if not touch then
		local dh = math.min(96, math.floor(u * 0.8))
		local dw = math.floor(dh * 3.26)
		return { unit = math.floor(u), gap = math.floor(u * 0.16), left = H, talk = Vector3.new(W / 2, 420, H - m - dh - 8), Dash = { x = math.floor((W - dw) / 2), y = H - m - dh, w = dw, h = dh } }
	end
	-- side by side: steering, brake, gas; in landscape also the gauges and the extras. One above the other: gas, nitro, CLIP,
	-- MENÚ; in portrait also the small buttons, the extras, two messages and what a mission says (see Ui.sky)
	local function round(v) return math.clamp(math.floor(v * 0.78), 46, 84) end -- CLIP
	local own = landscape or H >= 640 -- (a small phone held upright has no room for it: there it stays in the EN VIVO panel)
	local function wide(v) return 2 * m + v * (2.35 + 1.02 + 0.86 + 0.16 * 2) + (landscape and v * (0.72 + 1.9 + 0.16 * 2) or 0) + 10 end
	local function tall(v)
		local s = math.max(36, v * 0.5)
		return m + v * (1.5 + 0.62 + 0.16 * 3) + (landscape and 46 + 56 or s + (own and 10 + round(v) or 0) + v * 0.16 + s + math.min(250, H / 2))
	end
	local function fit(v)
		while (wide(v) > W or tall(v) > H) and v > 40 do v -= 1 end
		return math.floor(v)
	end
	local v = fit(u) -- for the steering: CHICO makes the pedals smaller, never the steering
	u = fit(u * (Ui.SIZES[choice.tamano] or 1))
	v = math.max(u, v)
	local g = math.floor(u * 0.16)
	local bottom = H - m
	local r = { unit = u, gap = g }

	-- steering, bottom left: a small track with a button that slides from side to side, low enough to leave the room to the
	-- chat and high enough to stay off the edge where iPhones listen for swipes
	r.Thumb = { x = m, y = bottom - math.floor(v * 1.05), w = math.floor(v * 2.35), h = math.floor(v * 1.05) }
	local sw, sh = math.floor(v * 1.65), math.max(24, math.floor(v * 0.34))
	r.Steer = { x = m + math.floor((r.Thumb.w - sw) / 2), y = r.Thumb.y + math.floor((r.Thumb.h - sh) / 2), w = sw, h = sh } -- (lower down there)
	-- pedals, bottom right: gas outside and tall, brake next to it and wide, drift above the brake, nitro above the gas
	local gw, bw = math.floor(u * 0.86), math.floor(u * 1.02)
	local gh, bh, top = math.floor(u * 1.5), u, math.floor(u * 0.62)
	r.Gas = { x = W - m - gw, y = bottom - gh, w = gw, h = gh }
	r.Brake = { x = r.Gas.x - g - bw, y = bottom - bh, w = bw, h = bh }
	r.Hand = { x = r.Brake.x, y = r.Brake.y - g - top, w = bw, h = top }
	r.Nitro = { x = r.Gas.x, y = r.Gas.y - g - top, w = gw, h = top }
	-- garage extras: a column next to the brake, or a row above everything else when the screen is narrow
	local s = math.max(36, math.floor(u * 0.5))
	local over = r.Nitro.y - g -- where what is above the pedals ends (or above the steering, when that is on the right)
	local e = s + 2
	-- tricks: right above the gas, one push of the thumb away from it. The nitro then lies above the drift
	r.Trick = { x = r.Nitro.x, y = r.Nitro.y, w = gw, h = top }
	if has.trick then
		r.Nitro = { x = r.Hand.x, y = r.Trick.y, w = bw, h = r.Hand.y - math.max(5, math.floor(g / 2)) - r.Trick.y }
	end
	if landscape then
		-- (a little closer together where the small buttons are right above them)
		local each = math.clamp(math.floor((bottom - 8 - e - over + math.floor((round(u) - s) / 2) - 3) / 2), e + 9, e + 13)
		for i = 1, 3 do r["Mod" .. i] = { x = r.Brake.x - g - e, y = bottom - e - (i - 1) * each - 8, w = e, h = e } end
	end
	-- left-handed: steering on the right, pedals on the left
	if choice.lado == "derecha" then
		for _, q in pairs(r) do if type(q) == "table" then q.x = W - q.x - q.w end end
		over = r.Thumb.y - g
	end
	-- CLIP, always on the right: big and round, in the column of the gas, one push of the thumb up from it (see Stream/ClipButton)
	local d = round(u)
	if landscape then d = math.clamp(over - 56, 40, d) end -- (MENÚ ends at 50)
	local x = math.floor(math.min(W - m, (choice.lado == "derecha" and W or r.Gas.x + (gw + d) / 2)) - d)
	r.Clip = { x = x, y = over - d, w = d, h = d }
	-- get off: next to the MENÚ button (top right corner); under it when the screen is narrow, because the EN VIVO panel is
	-- on the other side
	if landscape then r.Exit = { x = W - 146 - 112, y = 8, w = 112, h = 42 } else r.Exit = { x = W - 12 - 124, y = 56, w = 124, h = 42 } end
	-- small round ones: camera, "back on the road" and options, next to it. Where the chat has that room, under it
	local edge, smallY = x - 10, over - math.floor((d + s) / 2)
	if edge - 3 * s - 16 < chat + 8 then
		edge, smallY = W - m, over - s
		r.Clip.y = smallY - 10 - d
	end
	if not own then r.Clip = nil end
	local highest = math.min(smallY, r.Clip and r.Clip.y or smallY)
	for i, name in ipairs({ "Camera", "Reset", "Options" }) do
		r[name] = { x = edge - s - (i - 1) * (s + 8), y = smallY, w = s, h = s }
		if not landscape then r["Mod" .. i] = { x = W - m - s - (i - 1) * (s + 8) - 1, y = highest - g - 8 - e, w = e, h = e } end
	end
	-- a small phone held sideways: the free sky is next to these buttons (Ui.sky), so the options make room for it and go up,
	-- next to the button BAJAR
	local row = r.Options -- the last one of the row
	if landscape and W - 268 - chat - 10 < 190 and r.Exit.x - 8 - s >= chat + 8 then
		row = r.Reset
		local q = math.min(s, 42)
		r.Options = { x = r.Exit.x - 8 - q, y = 8 + math.floor((42 - q) / 2), w = q, h = q }
	end

	-- what stands on the left (and how high) and on the right
	local shown = { "Gas", "Brake", "Hand", "Camera", "Reset", "Options" }
	if r.Clip then table.insert(shown, "Clip") end
	if has.nitro then table.insert(shown, "Nitro") end
	if has.trick then table.insert(shown, "Trick") end
	if has.mods then for i = 1, 3 do table.insert(shown, "Mod" .. i) end end
	local same = r.Thumb.x < W / 2 -- the steering is on the side of the chat
	local left, right, top = 0, W, H
	if same then left, top = r.Thumb.x + r.Thumb.w, r.Steer.y else right = r.Thumb.x end
	local dw, dh, least = math.floor(u * 2.6), math.floor(u * 0.8), u * 1.9 - 2
	local low = H - math.max(m, 20) -- clear of the bar that iPhones draw along the bottom edge
	for _, name in ipairs(shown) do
		local q = r[name]
		local beside = q.y + q.h > low - dh - g -- (what is higher up does not stand next to the gauges)
		if q.x + q.w / 2 < W / 2 then
			top = math.min(top, q.y)
			if beside then left = math.max(left, q.x + q.w) end
		elseif beside then right = math.min(right, q.x) end
	end
	left += g right -= g
	-- gauges in the middle between the thumbs, or above the left thumb when the screen is narrow
	local between = right - left >= least
	if between then
		if landscape then r.Steer.y = low - sh end
		-- to the right of the chat, which then goes on down to the steering
		if same and right - chat - 8 >= least then left = math.max(left, chat + 8) end
		dw = math.min(dw, right - left)
		r.Dash = { x = math.floor(math.max(left, math.min((W - dw) / 2, right - dw))), y = low - dh, w = dw, h = dh }
	else
		dw = math.max(math.min(dw, W - 2 * m - 3 * s - 16 - g), math.floor(least))
		r.Dash = { x = m, y = top - g - dh, w = dw, h = dh }
	end
	-- the chat goes down to the first thing that is under it
	table.insert(shown, "Steer") table.insert(shown, "Dash")
	r.left = H
	for _, name in ipairs(shown) do if r[name].x < chat + 4 then r.left = math.min(r.left, r[name].y) end end
	-- messages: above the gauges, between the chat and the pedals. Without room there, next to the chat, above CLIP and the
	-- small buttons (and in portrait the extras)
	local from, till, under = math.max(left, chat + 8), choice.lado == "derecha" and row.x - 8 or right, r.Dash.y - 8
	if not landscape or (till - from < 150 and highest - 94 > 98) then
		from, till, under = math.max(chat + 8, same and 0 or r.Hand.x + r.Hand.w + 8), W - 12, highest - 8
		if has.mods then under = math.min(under, r.Mod3.y - 8) end
		if r.Dash.x + r.Dash.w > from and r.Dash.y < under then under = r.Dash.y - 8 end
	end
	local middle, w = Ui.between(W, from, till)
	r.talk = Vector3.new(middle, w, under)
	return r
end

return Ui
