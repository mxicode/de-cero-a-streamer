--[[
  DE CERO A STREAMER - Cockpit: how the driving controls look (client). What the fingers do is in Controls.

    local steer = Cockpit.slider(parent, w, h)               a button that slides from side to side; steer:set(steer -1..1, held)
    local pedal = Cockpit.pedal(parent, w, h, { text, accent, grip = { columns, rows } or icon = "nitro", levels = true,
                                                leather = true (a horse has no metal pedals) })
                  pedal:set(held, level 0..1)     pedal:text(words)     pedal:grade(1..4)  how many of its lights are on
                  pedal:glow(0..1)                it shines in its color: press it now (races)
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
local LEATHER_1, LEATHER_2, LEATHER_3, THREAD = Color3.fromRGB(158, 102, 60), Color3.fromRGB(116, 70, 39), Color3.fromRGB(66, 38, 21), Color3.fromRGB(238, 212, 168)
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
	-- the metal, or the leather with its seam
	local gap = math.max(3, math.floor(least * 0.055))
	local fw, fh = w - 2 * gap, h - 2 * gap
	local face = box(parent, "Face", w / 2, h / 2, fw, fh, Ui.WHITE, 0.04, math.floor(least * 0.16))
	Ui.fade(face, 90, o.leather and LEATHER_1 or STEEL_1, o.leather and LEATHER_2 or STEEL_2, o.leather and LEATHER_3 or STEEL_3)
	Ui.fade(Ui.stroke(face, Ui.WHITE, 0.3, 1), 90, 0, 0.85, 1)
	if o.leather then
		local seam = box(face, "Seam", fw / 2, fh / 2, fw - 2 * gap - 2, fh - 2 * gap - 2, Ui.WHITE, 1, math.floor(least * 0.11))
		Ui.stroke(seam, THREAD, 0.5, 1)
	end
	local scale = Instance.new("UIScale")
	scale.Parent = face
	-- how far down it is: fills from the bottom with its color
	local fill = Ui.frame(face, "Fill", o.accent, 0.3)
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	Ui.corner(fill, math.floor(least * 0.16))
	local self = { level = 0, held = false, fill = fill }

	local tall, low = h > w * 0.9, o.icon ~= nil and h < w * 0.5 -- (a low one has its icon next to the text)
	local label = Ui.label(face, o.text, Enum.Font.GothamBlack, UDim2.fromOffset(3, tall and fh * 0.78 or fh * 0.6), UDim2.fromOffset(fw - 6, tall and fh * 0.17 or fh * 0.32), 14)
	if low then label.Position, label.Size = UDim2.fromOffset(fh * 0.95, fh * 0.2), UDim2.fromOffset(fw - fh * 0.95 - 5, fh * 0.6) end
	-- the level of the nitro: four lights right under the word
	local lights
	if o.levels then
		local at, wide = label.Position.X.Offset, label.Size.X.Offset
		local high, room = math.max(3, math.floor(fh * 0.085)), math.max(2, math.floor(fw * 0.03))
		local each = math.floor((math.min(wide * 0.9, fw * 0.72) - 3 * room) / 4)
		local from, y = at + (wide - 4 * each - 3 * room) / 2, low and fh * 0.8 or fh * 0.9
		label.Position -= UDim2.fromOffset(0, fh * (low and 0.1 or 0.08))
		lights = {}
		for i = 1, 4 do
			local x = from + (i - 1) * (each + room) + each / 2
			box(face, "Shade", x, y, each + 2, high + 2, Ui.INK, 0.35, math.ceil(high / 2) + 1).ZIndex = 3
			lights[i] = box(face, "Light", x, y, each, high, Ui.WHITE, 1, math.ceil(high / 2))
			lights[i].ZIndex = 4
		end
	end
	label.TextStrokeTransparency = 0.7
	label.ZIndex = 3
	local steady -- only for the ones that change (NITRO, CABALLITO)
	self.label = label
	if o.icon then
		self.icon = Icons.new(face, o.icon, math.floor(math.min(fh * (low and 0.7 or o.size or 0.46), fw * 0.8)), Ui.WHITE, o.leather and LEATHER_2 or STEEL_2)
		self.icon.Position = low and UDim2.new(0, fh * 0.5, 0.5, 0) or UDim2.fromScale(0.5, o.levels and 0.31 or 0.35)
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
	-- the garage's nitros light up to three; Chuy's all four, in its own color
	function self:grade(n) -- every frame
		if n == self.graded or not lights then return end
		self.graded = n
		for i, l in ipairs(lights) do
			l.BackgroundColor3 = n == 4 and Ui.CHUY or Ui.SKY
			l.BackgroundTransparency = i > n and 1 or 0
		end
	end
	local halo, glowing
	function self:glow(k) -- every frame
		k = math.floor(math.clamp(k, 0, 1) * 12 + 0.5) / 12
		if k == (glowing or 0) then return end
		glowing = k
		if not halo then
			halo = Ui.frame(face, "Glow", o.accent, 1)
			halo.Size, halo.ZIndex = UDim2.fromScale(1, 1), 2
			Ui.corner(halo, math.floor(least * 0.16))
		end
		halo.BackgroundTransparency = 1 - 0.8 * k
		edge.Color = k > 0.6 and Ui.WHITE or o.accent
	end
	function self:text(t) -- every frame
		steady = steady or Ui.steady(label)
		steady:set(t)
		self.label = steady.label
	end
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
-- Steering: a button that slides from side to side between two arrows. It is small on purpose (the chat needs the room);
-- the place where the thumb moves it is much bigger, see Ui.plan.
---------------------------------------------------------------------
function Cockpit.slider(parent, w, h)
	clear(parent)
	local round = math.floor(h * 0.36)
	local well = box(parent, "Well", w / 2, h / 2, w, h, Ui.WHITE, 0.3, round)
	Ui.fade(well, 90, Color3.fromRGB(16, 18, 23), Color3.fromRGB(40, 44, 54))
	local edge = Ui.stroke(well, Ui.WHITE, 0.5, 1.5)
	-- the button, and the slot it runs in: it fills with yellow from the middle to the button
	local gap = math.max(3, math.floor(h * 0.1))
	local kh = h - 2 * gap
	local kw = math.floor(kh * 1.35)
	local run = (w - kw) / 2 - gap
	local arrow = math.floor(h * 0.4)
	box(parent, "Slot", w / 2, h / 2, w - 4 * arrow, 4, Ui.WHITE, 0.82, 2)
	local fill = box(parent, "Fill", w / 2, h / 2, 0, 4, Ui.YELLOW, 0, 2)
	box(parent, "Middle", w / 2, h / 2, 2, math.floor(h * 0.36), Ui.WHITE, 0.55)
	local arrows = {}
	for i, name in ipairs({ "left", "right" }) do
		local icon = Icons.new(parent, name, arrow, Ui.WHITE)
		icon.Position = UDim2.fromOffset(i == 1 and arrow * 0.95 or w - arrow * 0.95, h / 2)
		Icons.fade(icon, 0.25)
		arrows[i] = icon
	end
	local knob = box(parent, "Knob", w / 2, h / 2, kw, kh, Ui.WHITE, 0, math.max(2, round - gap + 1))
	knob.ZIndex = 3
	Ui.fade(knob, 90, Color3.fromRGB(236, 239, 246), STEEL_1, STEEL_2)
	Ui.stroke(knob, Ui.INK, 0.45, 1)
	for i = -1, 1 do -- grips
		local grip = box(knob, "Grip", kw / 2 + i * kw * 0.17, kh / 2, math.max(2, math.floor(kw * 0.07)), math.floor(kh * 0.5), Ui.WHITE, 0, 1)
		Ui.fade(grip, 90, RUBBER_1, RUBBER_2)
	end

	local self = { shown = 0, knob = knob }
	function self:set(steer, held)
		if steer ~= self.shown and (math.abs(steer - self.shown) > 0.002 or steer == 0) then
			self.shown = steer
			knob.Position = UDim2.fromOffset(w / 2 + run * steer, h / 2)
			fill.Position = UDim2.fromOffset(w / 2 + run * steer / 2, h / 2)
			fill.Size = UDim2.fromOffset(run * math.abs(steer), 4)
			for i, icon in ipairs(arrows) do
				local on = (i == 1 and -steer or steer) > 0.1
				if on ~= self[i] then
					self[i] = on
					Icons.color(icon, on and Ui.YELLOW or Ui.WHITE)
				end
			end
		end
		if held ~= self.held then
			self.held = held
			edge.Transparency = held and 0 or 0.5
			edge.Color = held and Ui.YELLOW or Ui.WHITE
		end
	end
	self:set(0, false)
	return self
end

return Cockpit
