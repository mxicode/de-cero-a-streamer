--[[
  DE CERO A STREAMER - Look of the driving screen: colors and small builders shared by Controls and Dash (client)
]]

local Ui = {}

Ui.PANEL = Color3.fromRGB(18, 20, 26)
Ui.GREEN = Color3.fromRGB(40, 200, 110)
Ui.RED = Color3.fromRGB(235, 70, 70)
Ui.AMBER = Color3.fromRGB(255, 190, 40)
Ui.BLUE = Color3.fromRGB(90, 170, 255)
Ui.WHITE = Color3.new(1, 1, 1)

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

---------------------------------------------------------------------
-- Where everything goes, from the size of the screen, so nothing overlaps in portrait or landscape.
-- Returns rectangles { x, y, w, h } by name. `touch` = phone or tablet controls are showing.
---------------------------------------------------------------------
function Ui.plan(W, H, touch)
	local short = math.min(W, H)
	local landscape = W > H
	local m = math.max(14, math.floor(short * 0.04))
	local u = math.clamp(short * (landscape and 0.24 or 0.19), 54, 120)
	local function row(uu) return 2 * m + uu * 2.35 + uu * 0.16 * 2 + uu * 0.95 * 2 + 22 end
	while touch and row(u) > W and u > 40 do u -= 1 end
	u = math.floor(u)
	local g = math.floor(u * 0.16)
	local bottom = H - m
	local r = { unit = u, gap = g }

	if touch then
		-- steering, bottom left: one wide pad, the thumb slides on it
		r.Steer = { x = m, y = bottom - math.floor(u * 1.05), w = math.floor(u * 2.35), h = math.floor(u * 1.05) }
		-- pedals, bottom right: gas outside and taller, brake next to it, drift above the brake
		local pw = math.floor(u * 0.95)
		local gasX, brakeX = W - m - pw, W - m - pw - g - pw
		local gasH, brakeH, driftH = math.floor(u * 1.45), math.floor(u * 0.92), math.floor(u * 0.62)
		r.Gas = { x = gasX, y = bottom - gasH, w = pw, h = gasH }
		r.Brake = { x = brakeX, y = bottom - brakeH, w = pw, h = brakeH }
		r.Hand = { x = brakeX, y = bottom - brakeH - g - driftH, w = pw, h = driftH }
		r.Nitro = { x = gasX, y = bottom - gasH - g - driftH, w = pw, h = driftH }
		-- small ones: camera and "back on the road" above the nitro, garage extras above the drift button
		local s = math.floor((pw - 6) / 2)
		local sy = r.Nitro.y - g - s
		r.Camera = { x = gasX, y = sy, w = s, h = s }
		r.Reset = { x = gasX + s + 6, y = sy, w = s, h = s }
		local mh = math.floor(u * 0.4)
		for i = 1, 3 do r["Mod" .. i] = { x = brakeX, y = r.Hand.y - i * (mh + 6) - (g - 6), w = pw, h = mh } end
		-- get off: next to the MENÚ button (top right corner); under it when the screen is narrow, because the EN VIVO
		-- panel is on the other side
		if landscape then r.Exit = { x = W - 146 - 112, y = 8, w = 112, h = 42 } else r.Exit = { x = W - 12 - 124, y = 56, w = 124, h = 42 } end
		-- gauges between the thumbs, or above them when the screen is narrow
		local left, right = r.Steer.x + r.Steer.w + g, brakeX - g
		local dw, dh = math.floor(u * 2.5), math.floor(u * 0.8)
		if right - left >= u * 1.9 then
			dw = math.min(dw, right - left)
			r.Dash = { x = math.floor((left + right - dw) / 2), y = bottom - dh, w = dw, h = dh }
		else
			dw = math.min(dw, W - 2 * m - 2 * pw - 2 * g)
			r.Dash = { x = m, y = r.Steer.y - g - dh, w = math.max(dw, math.floor(u * 1.9)), h = dh }
		end
	else
		local dh = math.min(96, math.floor(u * 0.8))
		local dw = math.floor(dh * 3.1)
		r.Dash = { x = math.floor((W - dw) / 2), y = bottom - dh, w = dw, h = dh }
	end
	return r
end

return Ui
