--[[
  DE CERO A STREAMER - Look of the driving screen: colors, small builders and the plan of where everything goes (client)
  Shared by Cockpit (wheel, pedals, buttons), Controls (what the fingers do), Options and Dash (gauges).
]]

local Ui = {}

Ui.PANEL = Color3.fromRGB(18, 20, 26)
Ui.GREEN = Color3.fromRGB(40, 200, 110)
Ui.RED = Color3.fromRGB(235, 70, 70)
Ui.AMBER = Color3.fromRGB(255, 190, 40)
Ui.BLUE = Color3.fromRGB(90, 170, 255)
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
-- The top of the screen, shared by every script that puts something there
---------------------------------------------------------------------
-- the EN VIVO panel (StreamHUD): 256 x 98 at (10, 8). Returns the size of its texts and chat, and of the panel itself
Ui.STREAM_W, Ui.STREAM_H = 256, 98
function Ui.stream(viewport)
	local k = math.clamp(math.min(viewport.X, viewport.Y) / 620, 0.62, 1)
	return k, math.min(k * 1.35, (viewport.X - 160) / Ui.STREAM_W)
end
-- the free sky between that panel and the buttons BAJAR and MENÚ: { x = its middle, w = width, y = where it starts }.
-- On a small screen it is lower: next to the round buttons, or in portrait next to the chat. W = width of the ScreenGui
function Ui.sky(W, viewport)
	local k, big = Ui.stream(viewport)
	local landscape = viewport.X > viewport.Y
	local left, right, y = 20 + Ui.STREAM_W * big, W - (landscape and 268 or 146), 0
	if right - left < 190 then
		if landscape then right, y = W - 168, 48 else left, right, y = 18 + 290 * k, W - 12, 98 end
	end
	local w = math.min(right - left, 460)
	return { x = math.clamp(W / 2, left + w / 2, right - w / 2), w = w, y = y }
end

---------------------------------------------------------------------
-- Where everything goes, from the size of the screen, so nothing overlaps in portrait or landscape.
-- Returns rectangles { x, y, w, h } by name, `Wheel` = { x, y, r } (its middle), `left` = how far down the left side is free
-- (the chat ends there), `talk` = Vector3(middle, width, bottom edge) of the free place for messages above the gauges.
-- `touch` = phone or tablet controls are showing. `choice` = the player's options (see Options).
---------------------------------------------------------------------
Ui.SIZES = { chico = 0.86, normal = 1, grande = 1.14 }
function Ui.plan(W, H, touch, choice)
	choice = choice or {}
	local short = math.min(W, H)
	local landscape = W > H
	local m = math.max(14, math.floor(short * 0.04))
	local u = math.clamp(short * (landscape and 0.24 or 0.19), 54, 120)
	if not touch then
		local dh = math.min(96, math.floor(u * 0.8))
		local dw = math.floor(dh * 3.26)
		return { unit = math.floor(u), gap = math.floor(u * 0.16), left = H, talk = Vector3.new(W / 2, 420, H - m - dh - 8), Dash = { x = math.floor((W - dw) / 2), y = H - m - dh, w = dw, h = dh } }
	end
	u *= Ui.SIZES[choice.tamano] or 1
	-- side by side: steering, extras (in landscape), brake, gas. One above the other: gas, nitro, small buttons, MENÚ
	local function wide(v) return 2 * m + v * (2.4 + 1.02 + 0.86 + 0.16 * 2) + (landscape and v * 0.72 or 0) + 10 end
	local function tall(v) return m + v * (1.5 + 0.62 + 0.16 * 3) + math.max(36, v * 0.5) + 54 end
	while (wide(u) > W or tall(u) > H) and u > 40 do u -= 1 end
	u = math.floor(u)
	local g = math.floor(u * 0.16)
	local bottom = H - m
	local r = { unit = u, gap = g }

	-- steering, bottom left. The wheel comes out of the bottom edge of the screen: big enough to turn with a thumb without
	-- taking more room than the old pad. The arrows are two keys.
	if choice.direccion == "flechas" then
		r.Steer = { x = m, y = bottom - math.floor(u * 1.05), w = math.floor(u * 2.4), h = math.floor(u * 1.05) }
	else
		local R = math.floor(u * 1.2)
		r.Wheel = { x = m + R, y = H - math.floor(u * 0.25), r = R }
		r.Steer = { x = m, y = r.Wheel.y - R, w = 2 * R, h = H - (r.Wheel.y - R) }
	end
	-- pedals, bottom right: gas outside and tall, brake next to it and wide, drift above the brake, nitro above the gas
	local gw, bw = math.floor(u * 0.86), math.floor(u * 1.02)
	local gh, bh, top = math.floor(u * 1.5), u, math.floor(u * 0.62)
	r.Gas = { x = W - m - gw, y = bottom - gh, w = gw, h = gh }
	r.Brake = { x = r.Gas.x - g - bw, y = bottom - bh, w = bw, h = bh }
	r.Hand = { x = r.Brake.x, y = r.Brake.y - g - top, w = bw, h = top }
	r.Nitro = { x = r.Gas.x, y = r.Gas.y - g - top, w = gw, h = top }
	-- garage extras: a column next to the brake, or on top of the small buttons when the screen is narrow
	local s = math.max(36, math.floor(u * 0.5))
	local smallY = r.Nitro.y - g - s
	local e = s + 2
	if landscape then
		for i = 1, 3 do r["Mod" .. i] = { x = r.Brake.x - g - e, y = bottom - e - (i - 1) * (e + 13) - 8, w = e, h = e } end
	end
	-- left-handed: wheel on the right, pedals on the left
	if choice.lado == "derecha" then
		for _, q in pairs(r) do if type(q) == "table" and q.w then q.x = W - q.x - q.w end end
		if r.Wheel then r.Wheel.x = W - r.Wheel.x end
		smallY = r.Steer.y - g - s
	end
	-- small round ones: camera, "back on the road" and options, always on the right
	for i, name in ipairs({ "Camera", "Reset", "Options" }) do
		r[name] = { x = W - m - s - (i - 1) * (s + 8), y = smallY, w = s, h = s }
		if not landscape then r["Mod" .. i] = { x = W - m - e, y = smallY - g - 8 - e - (i - 1) * (e + 13), w = e, h = e } end
	end
	-- get off: next to the MENÚ button (top right corner); under it when the screen is narrow, because the EN VIVO panel is
	-- on the other side
	if landscape then r.Exit = { x = W - 146 - 112, y = 8, w = 112, h = 42 } else r.Exit = { x = W - 12 - 124, y = 56, w = 124, h = 42 } end

	-- gauges in the middle between the thumbs, or above the left thumb when the screen is narrow. Clear of the bar that
	-- iPhones draw along the bottom edge
	local left, right = 0, W
	for _, name in ipairs({ "Steer", "Gas", "Brake", "Mod1" }) do
		local q = r[name]
		if q.x + q.w / 2 < W / 2 then left = math.max(left, q.x + q.w) else right = math.min(right, q.x) end
	end
	left += g right -= g
	local dw, dh = math.floor(u * 2.6), math.floor(u * 0.8)
	local first = H
	for _, name in ipairs({ "Steer", "Nitro", "Mod3" }) do if r[name].x + r[name].w / 2 < W / 2 then first = math.min(first, r[name].y) end end
	if right - left >= u * 1.9 then
		dw = math.min(dw, right - left)
		r.Dash = { x = math.floor(math.clamp((W - dw) / 2, left, right - dw)), y = H - math.max(m, 20) - dh, w = dw, h = dh }
		local side = math.min(r.Hand.x + r.Hand.w / 2 < W / 2 and W - r.Hand.x - r.Hand.w or r.Hand.x, r.Steer.x + r.Steer.w / 2 < W / 2 and W - r.Steer.x - r.Steer.w or r.Steer.x) - g
		r.talk = Vector3.new(W / 2, math.min(420, 2 * side - W), r.Dash.y - 8)
	else
		dw = math.min(dw, W - 2 * m - 3 * s - 16 - g)
		r.Dash = { x = m, y = first - g - dh, w = math.max(dw, math.floor(u * 1.9)), h = dh }
		first = r.Dash.y
		r.talk = Vector3.new(W / 2, math.min(420, W - 24), smallY - 8)
	end
	r.left = first
	return r
end

return Ui
