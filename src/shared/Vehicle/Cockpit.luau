--[[
  DE CERO A STREAMER - Cockpit: how the driving controls look (client). What the fingers do is in Controls.

    local wheel = Cockpit.wheel(parent, x, y, radius)        a steering wheel; wheel:set(steer -1..1, held)
    local bar   = Cockpit.handlebar(parent, x, y, radius)    the same for a motorcycle or quad
    local keys  = Cockpit.arrows(parent, width, height)      two keys; the same calls
    local pedal = Cockpit.pedal(parent, w, h, { text, accent, grip = { columns, rows } or icon = "nitro" })
                  pedal:set(held, level 0..1)
    local b     = Cockpit.round(parent, size, icon, accent)  the look of a small round button; b:set(held)

  Everything is made of frames, gradients and rounded corners in the pixels of this screen; Controls draws it again when
  the screen changes.
]]

local TweenService = game:GetService("TweenService")
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Parent.Icons)

local Cockpit = {}

local STEEL_1, STEEL_2, STEEL_3 = Color3.fromRGB(150, 157, 172), Color3.fromRGB(84, 90, 104), Color3.fromRGB(44, 48, 58)
local RUBBER_1, RUBBER_2 = Color3.fromRGB(58, 62, 72), Color3.fromRGB(16, 18, 23)
local QUICK = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BACK = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

---------------------------------------------------------------------
-- builders
---------------------------------------------------------------------
-- a box by its middle, in pixels
local function box(parent, name, x, y, w, h, color, transparency, round)
	local f = Ui.frame(parent, name, color, transparency)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	if round then Ui.corner(f, round) end
	return f
end
local function disc(parent, name, x, y, r, color, transparency)
	return box(parent, name, x, y, 2 * r, 2 * r, color, transparency, math.ceil(r))
end
-- a ring between two radii
local function ring(parent, name, x, y, outer, inner, color, transparency)
	local f = disc(parent, name, x, y, inner, color, 1)
	return Ui.stroke(f, color, transparency, outer - inner), f
end
local function clear(parent)
	for _, c in ipairs(parent:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
end

---------------------------------------------------------------------
-- Pedal
---------------------------------------------------------------------
function Cockpit.pedal(parent, w, h, o)
	clear(parent)
	local least = math.min(w, h)
	-- the hole it sits in, with the color that says what it does
	local well = box(parent, "Well", w / 2, h / 2, w, h, Ui.INK, 0.42, math.floor(least * 0.2))
	local edge = Ui.stroke(well, o.accent, 0.35, 1.5)
	-- the metal
	local gap = math.max(3, math.floor(least * 0.055))
	local fw, fh = w - 2 * gap, h - 2 * gap
	local face = box(parent, "Face", w / 2, h / 2, fw, fh, Ui.WHITE, 0.04, math.floor(least * 0.16))
	Ui.fade(face, 90, STEEL_1, STEEL_2, STEEL_3)
	Ui.fade(Ui.stroke(face, Ui.WHITE, 0.3, 1), 90, 0, 0.85, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = face
	-- how far down it is: fills from the bottom with its color
	local fill = Ui.frame(face, "Fill", o.accent, 0.3)
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	Ui.corner(fill, math.floor(least * 0.16))
	local self = { level = 0, held = false, fill = fill }

	local tall = h > w * 0.9
	local label = Ui.label(face, o.text, Enum.Font.GothamBlack, UDim2.fromOffset(3, tall and fh * 0.78 or fh * 0.6), UDim2.fromOffset(fw - 6, tall and fh * 0.17 or fh * 0.32), 14)
	label.TextStrokeTransparency = 0.7
	label.ZIndex = 3
	self.label = label
	if o.icon then
		self.icon = Icons.new(face, o.icon, math.floor(fh * 0.46), Ui.WHITE, STEEL_2)
		self.icon.Position = UDim2.fromScale(0.5, 0.35)
		self.icon.ZIndex = 3
	else
		-- rubber grips
		local cols, rows = o.grip[1], o.grip[2]
		local top, high, wide = fh * 0.09, fh * 0.66, fw * 0.8
		local d = math.floor(math.min(wide / cols, high / rows) * 0.64)
		for c = 1, cols do
			for r = 1, rows do
				local dot = disc(face, "Grip", fw / 2 + (c - (cols + 1) / 2) * wide / cols, top + (r - 0.5) * high / rows, d / 2, Ui.WHITE, 0)
				dot.ZIndex = 2
				Ui.fade(dot, 90, RUBBER_1, RUBBER_2)
			end
		end
	end

	function self:set(held, level)
		level = level or (held and 1 or 0)
		if held ~= self.held then
			self.held = held
			TweenService:Create(scale, held and QUICK or BACK, { Scale = held and 0.94 or 1 }):Play()
			edge.Transparency = held and 0 or 0.35
			edge.Thickness = held and 2.5 or 1.5
		end
		if math.abs(level - self.level) > 0.02 or (level == 0) ~= (self.level == 0) then
			self.level = level
			TweenService:Create(fill, held and QUICK or BACK, { Size = UDim2.fromScale(1, level) }):Play()
		end
	end
	function self:text(t) if label.Text ~= t then label.Text = t end end
	return self
end

---------------------------------------------------------------------
-- Small round button
---------------------------------------------------------------------
function Cockpit.round(parent, size, icon, accent, text)
	clear(parent)
	local d = disc(parent, "Look", size / 2, size / 2, size / 2, Ui.WHITE, 0.2)
	local top = accent and accent:Lerp(Ui.INK, 0.25) or Color3.fromRGB(46, 50, 61)
	Ui.fade(d, 90, top, accent and accent:Lerp(Ui.INK, 0.62) or Color3.fromRGB(16, 18, 24))
	local edge = Ui.stroke(d, Ui.WHITE, 0.45, 1.5)
	Ui.fade(edge, 90, 0, 0.6)
	local scale = Instance.new("UIScale")
	scale.Parent = d
	Icons.new(d, icon, math.floor(size * 0.5), Ui.WHITE, Color3.fromRGB(30, 33, 41))
	if text then
		local l = Ui.label(parent, text, Enum.Font.GothamBold, UDim2.fromOffset(-10, size - 5), UDim2.fromOffset(size + 20, 11), 11)
		l.TextStrokeTransparency = 0.4
	end
	local self = {}
	function self:set(held)
		if held == self.held then return end
		self.held = held
		TweenService:Create(scale, held and QUICK or BACK, { Scale = held and 0.88 or 1 }):Play()
	end
	return self
end

---------------------------------------------------------------------
-- Steering wheel. x, y = its middle inside `parent`. Light comes from above and does not turn with it.
---------------------------------------------------------------------
local LOCK = 105 -- degrees the drawn wheel turns at full steering
function Cockpit.wheel(parent, x, y, R)
	clear(parent)
	local t = math.floor(R * 0.19) -- thickness of the rim
	local self = { shown = 0 }
	disc(parent, "Shade", x, y, R - t, Ui.INK, 0.66)

	-- what turns
	local turn = box(parent, "Turn", x, y, 2 * R, 2 * R, Ui.WHITE, 1)
	turn.ZIndex = 3
	local function spoke(name, cx, cy, w, h, upright)
		local s = box(turn, name, cx, cy, w, h, Ui.WHITE, 0, 3)
		Ui.fade(s, upright and 0 or 90, STEEL_2, STEEL_3, RUBBER_2)
		local slot = box(turn, "Slot", cx + (upright and 0 or (cx < R and -1 or 1) * R * 0.05), cy + (upright and R * 0.05 or 0), w * (upright and 0.34 or 0.5), h * (upright and 0.5 or 0.34), Ui.INK, 0.15, 6)
		Ui.stroke(slot, Ui.WHITE, 0.86, 1)
	end
	local inner = R - t + 1
	spoke("Left", R - inner / 2, R, inner, R * 0.25, false)
	spoke("Right", R + inner / 2, R, inner, R * 0.25, false)
	spoke("Down", R, R + inner / 2, R * 0.27, inner, true)

	-- the rim: leather with light on top, a bright edge outside and a dark one inside
	local rim, rimFrame = ring(parent, "Rim", x, y, R, R - t, Ui.WHITE, 0)
	rimFrame.ZIndex = 4
	Ui.fade(rim, 90, Color3.fromRGB(92, 97, 110), Color3.fromRGB(38, 41, 49), Color3.fromRGB(18, 20, 25))
	local glow, glowFrame = ring(parent, "Edge", x, y, R + 1.5, R, Ui.WHITE, 0.45)
	local _, lip = ring(parent, "Lip", x, y, R - t + 1.5, R - t - 0.5, Ui.INK, 0.35)
	local shine, shineFrame = ring(parent, "Shine", x, y, R - t * 0.26, R - t * 0.4, Ui.WHITE, 0.55)
	glowFrame.ZIndex, lip.ZIndex, shineFrame.ZIndex = 4, 4, 4
	Ui.fade(shine, 90, 0, 0.75, 1, 1)

	-- marks on the rim that turn with it: the yellow one on top says "straight", grips where the hands go
	local marks = box(parent, "Marks", x, y, 2 * R, 2 * R, Ui.WHITE, 1)
	marks.ZIndex = 5
	local top = box(marks, "Top", R, t / 2, R * 0.16, t, Ui.YELLOW, 0, 3)
	Ui.fade(top, 90, Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 190, 190))
	for _, a in ipairs({ -128, -52, 128, 52 }) do -- from the top, clockwise
		local at = math.rad(a - 90)
		local m = box(marks, "Seam", R + math.cos(at) * (R - t / 2), R + math.sin(at) * (R - t / 2), 2.5, t - 2, Ui.WHITE, 0.62, 1)
		m.Rotation = a
	end

	-- the middle
	local hub = disc(parent, "Hub", x, y, R * 0.3, Ui.WHITE, 0)
	hub.ZIndex = 6
	Ui.fade(hub, 90, STEEL_2, RUBBER_2)
	Ui.stroke(hub, Ui.INK, 0.3, 2)
	local badge = box(parent, "Badge", x, y, R * 0.4, R * 0.4, Ui.WHITE, 1)
	badge.ZIndex = 7
	local plate = disc(badge, "Plate", R * 0.2, R * 0.2, R * 0.17, Color3.fromRGB(230, 36, 48), 0) -- the red dot of EN VIVO
	Ui.stroke(plate, Ui.WHITE, 0.15, math.max(1.5, R * 0.025))
	local dot = disc(badge, "Shine", R * 0.2, R * 0.13, R * 0.055, Ui.WHITE, 0.45)
	dot.ZIndex = 2

	function self:set(steer, held)
		if steer ~= self.shown and (math.abs(steer - self.shown) > 0.002 or steer == 0) then
			self.shown = steer
			local a = steer * LOCK
			turn.Rotation, marks.Rotation, badge.Rotation = a, a, a
		end
		if held ~= self.held then
			self.held = held
			glow.Transparency = held and 0 or 0.45
			glow.Color = held and Ui.YELLOW or Ui.WHITE
			glow.Thickness = held and 2.5 or 1.5
		end
	end
	self:set(0, false)
	return self
end

---------------------------------------------------------------------
-- Handlebar: the same place and the same calls, for the motorcycle and the quad
---------------------------------------------------------------------
local BAR = 30
function Cockpit.handlebar(parent, x, y, R)
	clear(parent)
	local self = { shown = 0 }
	local cy = y - R * 0.42
	local shade = disc(parent, "Shade", x, y, R, Ui.INK, 0.62)
	local glow = Ui.stroke(shade, Ui.WHITE, 0.6, 1.5)
	local turn = box(parent, "Turn", x, cy, 2 * R, 2 * R, Ui.WHITE, 1)
	turn.ZIndex = 2
	-- fork
	for side = -1, 1, 2 do
		local f = box(turn, "Fork", R + side * R * 0.17, R + R * 0.4, R * 0.1, R * 0.8, Ui.WHITE, 0, 4)
		Ui.fade(f, 0, STEEL_1, STEEL_3)
	end
	-- the bar goes up towards the hands
	local steel = function(name, x0, y0, x1, y1, w)
		local dx, dy = x1 - x0, y1 - y0
		local f = box(turn, name, R + (x0 + x1) / 2, R + (y0 + y1) / 2, math.sqrt(dx * dx + dy * dy) + w, w, Ui.WHITE, 0, math.ceil(w / 2))
		f.Rotation = math.deg(math.atan2(dy, dx))
		Ui.fade(f, 90, STEEL_1, STEEL_3)
		return f
	end
	for side = -1, 1, 2 do
		steel("Lever", side * R * 0.44, -R * 0.36, side * R * 0.84, -R * 0.42, R * 0.045)
		steel("Rise", side * R * 0.2, 0, side * R * 0.42, -R * 0.2, R * 0.1)
		steel("Bar", side * R * 0.42, -R * 0.2, side * R * 0.7, -R * 0.2, R * 0.1)
		-- rubber grip with ribs and a colored end
		local gx = R + side * R * 0.75
		local grip = box(turn, "Grip", gx, R - R * 0.2, R * 0.4, R * 0.19, Ui.WHITE, 0, math.floor(R * 0.06))
		Ui.fade(grip, 90, RUBBER_1, RUBBER_2)
		Ui.stroke(grip, Ui.INK, 0.3, 1.5)
		for i = -2, 2 do box(turn, "Rib", gx + i * R * 0.07, R - R * 0.2, 1.5, R * 0.15, Ui.WHITE, 0.78) end
		box(turn, "End", R + side * R * 0.95, R - R * 0.2, R * 0.05, R * 0.22, Ui.YELLOW, 0, 2)
	end
	steel("Middle", -R * 0.22, 0, R * 0.22, 0, R * 0.13)
	local hub = disc(turn, "Hub", R, R - R * 0.05, R * 0.19, Ui.WHITE, 0)
	Ui.fade(hub, 90, STEEL_2, RUBBER_2)
	Ui.stroke(hub, STEEL_1, 0.2, 2)
	disc(turn, "Dot", R, R - R * 0.05, R * 0.08, Color3.fromRGB(230, 36, 48), 0)

	function self:set(steer, held)
		if steer ~= self.shown and (math.abs(steer - self.shown) > 0.002 or steer == 0) then
			self.shown = steer
			turn.Rotation = steer * BAR
		end
		if held ~= self.held then
			self.held = held
			glow.Transparency = held and 0 or 0.6
			glow.Color = held and Ui.YELLOW or Ui.WHITE
			glow.Thickness = held and 2.5 or 1.5
		end
	end
	self:set(0, false)
	return self
end

---------------------------------------------------------------------
-- Two keys
---------------------------------------------------------------------
function Cockpit.arrows(parent, w, h)
	clear(parent)
	local self = {}
	local kw = math.floor((w - 8) / 2)
	local keys = {}
	for i, name in ipairs({ "left", "right" }) do
		local k = box(parent, name, i == 1 and kw / 2 or w - kw / 2, h / 2, kw, h, Ui.WHITE, 0.16, math.floor(h * 0.2))
		Ui.fade(k, 90, Color3.fromRGB(58, 63, 76), Color3.fromRGB(18, 20, 26))
		local edge = Ui.stroke(k, Ui.WHITE, 0.45, 1.5)
		local lit = Ui.frame(k, "Lit", Ui.YELLOW, 1)
		lit.Size = UDim2.fromScale(1, 1)
		Ui.corner(lit, math.floor(h * 0.2))
		local scale = Instance.new("UIScale")
		scale.Parent = k
		local icon = Icons.new(k, name, math.floor(h * 0.5), Ui.WHITE)
		icon.ZIndex = 2
		keys[i] = { lit = lit, edge = edge, scale = scale, on = false }
	end
	function self:set(steer, held)
		for i, k in ipairs(keys) do
			local x = math.clamp(i == 1 and -steer or steer, 0, 1)
			k.lit.BackgroundTransparency = 1 - 0.5 * x
			local on = held == true and x > 0.05
			if on ~= k.on then
				k.on = on
				k.edge.Color = on and Ui.YELLOW or Ui.WHITE
				k.edge.Transparency = on and 0 or 0.45
				TweenService:Create(k.scale, on and QUICK or BACK, { Scale = on and 0.95 or 1 }):Play()
			end
		end
	end
	self:set(0, false)
	return self
end

return Cockpit
