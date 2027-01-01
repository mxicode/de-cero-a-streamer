--[[
  DE CERO A STREAMER - Icons drawn with shapes (client)

    local Icons = require(ReplicatedStorage.Shared.Icons)
    local icon = Icons.new(parent, "close", 18, Color3.new(1, 1, 1))      a square of 18 pixels in the middle of `parent`
    Icons.color(icon, Color3.new(1, 0, 0))                                 changes its color

  Why: the game's font does not have symbols like the X, the menu lines or the round arrow, and on phones they show up as
  an empty box. These are made of frames, so they look the same on every device. Icons that need to look cut out
  (camera, handbrake letter) take the color behind them as the last argument.

  Safe to write as text: letters, numbers, · — • → ← ▲ ▼ ◀ ▶ ● ✓ and emoji. Anything else: draw it here.
]]

local Icons = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Color3.fromRGB(18, 20, 26)

local function frame(parent, w, h, x, y, color)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function corner(o, scale)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = o
end

-- the pen: everything in parts of the icon's size, measured from its top left corner
local function pen(holder, size, color, hole)
	local p = { size = size, color = color, hole = hole }
	function p.bar(x, y, w, h, turn, round)
		local f = frame(holder, w * size, h * size, x * size, y * size, color)
		f.Rotation = turn or 0
		corner(f, round or 0.5)
		return f
	end
	function p.dot(x, y, d, other)
		local f = frame(holder, d * size, d * size, x * size, y * size, other or color)
		if other then f:SetAttribute("Hole", true) end
		corner(f, 0.5)
		return f
	end
	-- a stroke with round ends between two points
	function p.line(x1, y1, x2, y2, t)
		local dx, dy = x2 - x1, y2 - y1
		return p.bar((x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + t, t, math.deg(math.atan2(dy, dx)))
	end
	-- a ring of outer diameter d and thickness t, turned by `turn`. `shown` = { {0, 0}, {0.6, 0}, {0.61, 1}, {1, 1} } hides
	-- part of it from its left (0) to its right (1)
	function p.ring(x, y, d, t, turn, shown)
		local inner = math.max(1, (d - 2 * t) * size)
		local f = frame(holder, inner, inner, x * size, y * size, color)
		f.BackgroundTransparency = 1
		f.Rotation = turn or 0
		corner(f, 0.5)
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness = color, math.max(1, t * size)
		s.Parent = f
		if shown then
			local keys = {}
			for i, k in ipairs(shown) do keys[i] = NumberSequenceKeypoint.new(k[1], k[2]) end
			local g = Instance.new("UIGradient")
			g.Transparency = NumberSequence.new(keys)
			g.Parent = s
		end
		return f
	end
	-- an arrow head with its tip at x, y pointing along `turn` (0 = right, 90 = down)
	function p.head(x, y, long, t, turn, open)
		for side = -1, 1, 2 do
			local a = math.rad(turn + 180 + side * (open or 44))
			p.line(x, y, x + math.cos(a) * long, y + math.sin(a) * long, t)
		end
	end
	return p
end

local DRAW = {
	close = function(p) p.bar(0.5, 0.5, 1, 0.19, 45) p.bar(0.5, 0.5, 1, 0.19, -45) end,
	menu = function(p) for i = 0, 2 do p.bar(0.5, 0.18 + i * 0.32, 0.94, 0.15) end end,
	minus = function(p) p.bar(0.5, 0.5, 0.8, 0.18) end,
	check = function(p) p.line(0.12, 0.54, 0.38, 0.8, 0.17) p.line(0.38, 0.8, 0.88, 0.22, 0.17) end,
	stop = function(p) p.bar(0.5, 0.5, 0.74, 0.74, 0, 0.18) end,
	-- save: an arrow into a tray
	save = function(p)
		p.line(0.5, 0.06, 0.5, 0.6, 0.13) p.head(0.5, 0.64, 0.29, 0.13, 90)
		p.line(0.1, 0.56, 0.1, 0.92, 0.12) p.line(0.1, 0.92, 0.9, 0.92, 0.12) p.line(0.9, 0.56, 0.9, 0.92, 0.12)
	end,
	-- share: the arrow leaves it
	share = function(p)
		p.line(0.5, 0.1, 0.5, 0.66, 0.13) p.head(0.5, 0.06, 0.29, 0.13, -90)
		p.line(0.1, 0.56, 0.1, 0.92, 0.12) p.line(0.1, 0.92, 0.9, 0.92, 0.12) p.line(0.9, 0.56, 0.9, 0.92, 0.12)
	end,
	record = function(p) p.dot(0.5, 0.5, 0.78) end,
	down = function(p) p.head(0.5, 0.7, 0.54, 0.19, 90) end,
	up = function(p) p.head(0.5, 0.3, 0.54, 0.19, -90) end,
	left = function(p) p.head(0.26, 0.5, 0.56, 0.2, 180) end,
	right = function(p) p.head(0.74, 0.5, 0.56, 0.2, 0) end,
	camera = function(p)
		p.bar(0.5, 0.25, 0.4, 0.2, 0, 0.25)
		p.bar(0.5, 0.57, 0.98, 0.62, 0, 0.18)
		p.dot(0.5, 0.57, 0.46, p.hole)
		p.dot(0.5, 0.57, 0.28)
	end,
	-- back on the road: a round arrow
	reset = function(p)
		p.ring(0.5, 0.54, 0.86, 0.14, -34, { { 0, 0 }, { 0.72, 0 }, { 0.725, 1 }, { 1, 1 } })
		p.head(0.7, 0.2, 0.27, 0.14, 12, 48)
	end,
	gear = function(p)
		for i = 0, 3 do p.bar(0.5, 0.5, 1, 0.2, i * 45, 0.3) end
		p.dot(0.5, 0.5, 0.74)
		p.dot(0.5, 0.5, 0.32, p.hole)
	end,
	-- get off: a door and an arrow that leaves
	exit = function(p)
		p.bar(0.1, 0.5, 0.13, 0.94) p.bar(0.28, 0.1, 0.48, 0.13) p.bar(0.28, 0.9, 0.48, 0.13)
		p.line(0.42, 0.5, 0.9, 0.5, 0.14) p.head(0.91, 0.5, 0.27, 0.14, 0, 45)
	end,
	-- the handbrake light of a real dashboard
	handbrake = function(p)
		p.ring(0.5, 0.5, 0.7, 0.09)
		p.ring(0.5, 0.5, 1, 0.09, 0, { { 0, 0 }, { 0.16, 0 }, { 0.165, 1 }, { 0.835, 1 }, { 0.84, 0 }, { 1, 0 } })
		p.bar(0.5, 0.45, 0.1, 0.26) p.dot(0.5, 0.66, 0.11)
	end,
	nitro = function(p)
		p.bar(0.5, 0.08, 0.42, 0.1) p.bar(0.5, 0.17, 0.14, 0.16, 0, 0.1)
		p.bar(0.5, 0.62, 0.52, 0.76, 0, 0.32)
		local band = p.bar(0.5, 0.62, 0.52, 0.12, 0, 0)
		band.BackgroundColor3 = p.hole band:SetAttribute("Hole", true)
	end,
	-- a motorcycle on its back wheel, with somebody on it
	wheelie = function(p)
		p.ring(0.26, 0.74, 0.46, 0.1) p.ring(0.78, 0.4, 0.42, 0.1)
		p.line(0.28, 0.72, 0.5, 0.52, 0.13) p.line(0.5, 0.52, 0.66, 0.34, 0.13) p.line(0.62, 0.16, 0.77, 0.4, 0.09)
		p.line(0.3, 0.44, 0.4, 0.22, 0.13) p.line(0.41, 0.26, 0.62, 0.22, 0.09) p.line(0.3, 0.46, 0.48, 0.52, 0.12)
		p.dot(0.42, 0.09, 0.19)
	end,
	-- for a horse. One that leaps, up on its hind legs
	leap = function(p)
		p.line(0.34, 0.60, 0.55, 0.41, 0.26) p.line(0.56, 0.38, 0.66, 0.16, 0.18) p.line(0.67, 0.14, 0.87, 0.27, 0.12) p.line(0.62, 0.05, 0.65, 0.12, 0.07)
		p.line(0.35, 0.66, 0.50, 0.79, 0.13) p.line(0.50, 0.79, 0.42, 0.95, 0.09) p.line(0.29, 0.64, 0.33, 0.81, 0.13) p.line(0.33, 0.81, 0.21, 0.94, 0.09)
		p.line(0.60, 0.44, 0.82, 0.41, 0.10) p.line(0.82, 0.41, 0.91, 0.54, 0.08) p.line(0.58, 0.51, 0.74, 0.59, 0.10) p.line(0.74, 0.59, 0.76, 0.74, 0.08)
		p.line(0.26, 0.55, 0.11, 0.59, 0.10) p.line(0.11, 0.59, 0.05, 0.77, 0.08)
	end,
	-- its head, looking to the right
	horsehead = function(p)
		p.line(0.34, 0.86, 0.44, 0.42, 0.36) p.line(0.22, 0.88, 0.30, 0.70, 0.24)
		p.line(0.50, 0.33, 0.81, 0.62, 0.24) p.dot(0.50, 0.32, 0.34) p.dot(0.81, 0.62, 0.26)
		p.line(0.42, 0.18, 0.43, 0.10, 0.11) p.line(0.55, 0.18, 0.59, 0.11, 0.09)
		p.dot(0.60, 0.34, 0.08, p.hole) p.dot(0.86, 0.61, 0.05, p.hole)
		for i = 0, 3 do p.line(0.31 - i * 0.045, 0.27 + i * 0.16, 0.23 - i * 0.045, 0.36 + i * 0.16, 0.09) end
	end,
	horseshoe = function(p)
		p.ring(0.5, 0.45, 0.88, 0.19, 90, { { 0, 0 }, { 0.7, 0 }, { 0.705, 1 }, { 1, 1 } })
		p.line(0.175, 0.56, 0.255, 0.88, 0.19) p.line(0.825, 0.56, 0.745, 0.88, 0.19)
		for _, k in ipairs({ -1, 1 }) do
			p.dot(0.5 + k * 0.31, 0.32, 0.065, p.hole) p.dot(0.5 + k * 0.345, 0.47, 0.065, p.hole) p.dot(0.5 + k * 0.315, 0.63, 0.065, p.hole) p.dot(0.5 + k * 0.275, 0.79, 0.065, p.hole)
		end
	end,
	-- the bit in its mouth, what the reins pull on
	bit = function(p)
		p.ring(0.22, 0.5, 0.44, 0.1) p.ring(0.78, 0.5, 0.44, 0.1)
		p.line(0.36, 0.47, 0.5, 0.55, 0.13) p.line(0.64, 0.47, 0.5, 0.55, 0.13) p.dot(0.5, 0.55, 0.19)
	end,
	-- a hoof that slides
	slide = function(p)
		p.ring(0.68, 0.5, 0.62, 0.15, 0, { { 0, 1 }, { 0.3, 1 }, { 0.305, 0 }, { 1, 0 } })
		p.line(0.50, 0.265, 0.60, 0.255, 0.15) p.line(0.50, 0.735, 0.60, 0.745, 0.15)
		p.line(0.05, 0.26, 0.34, 0.26, 0.09) p.line(0.14, 0.5, 0.56, 0.5, 0.09) p.line(0.05, 0.74, 0.34, 0.74, 0.09)
	end,
	-- a spur: the band around the heel and its little wheel
	spur = function(p)
		p.ring(0.30, 0.5, 0.60, 0.11, 0, { { 0, 1 }, { 0.42, 1 }, { 0.425, 0 }, { 1, 0 } })
		p.line(0.05, 0.255, 0.31, 0.255, 0.11) p.line(0.05, 0.745, 0.31, 0.745, 0.11)
		p.line(0.57, 0.5, 0.74, 0.5, 0.13)
		for i = 0, 3 do p.bar(0.82, 0.5, 0.36, 0.085, i * 45, 0.3) end
		p.dot(0.82, 0.5, 0.2) p.dot(0.82, 0.5, 0.08, p.hole)
	end,
	horn = function(p)
		p.bar(0.14, 0.5, 0.24, 0.32, 0, 0.15)
		p.bar(0.3, 0.34, 0.42, 0.13, -38) p.bar(0.3, 0.66, 0.42, 0.13, 38) p.bar(0.46, 0.5, 0.13, 0.76) p.bar(0.3, 0.5, 0.3, 0.32, 0, 0.1)
		p.ring(0.4, 0.5, 0.66, 0.09, 0, { { 0, 1 }, { 0.8, 1 }, { 0.805, 0 }, { 1, 0 } })
		p.ring(0.42, 0.5, 1.04, 0.09, 0, { { 0, 1 }, { 0.84, 1 }, { 0.845, 0 }, { 1, 0 } })
	end,
	lights = function(p)
		for i = 0, 7 do
			local a = math.rad(i * 45)
			p.bar(0.5 + math.cos(a) * 0.4, 0.5 + math.sin(a) * 0.4, 0.2, 0.11, i * 45)
		end
		p.dot(0.5, 0.5, 0.44)
	end,
	music = function(p)
		p.dot(0.3, 0.8, 0.34) p.bar(0.43, 0.46, 0.1, 0.76) p.bar(0.62, 0.24, 0.46, 0.17, 24)
	end,
}

-- draws icon `name`; returns the square that holds it
function Icons.new(parent, name, size, color, hole)
	local holder = Instance.new("Frame")
	holder.Name = "Icon"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(size, size)
	holder.BackgroundTransparency = 1
	holder:SetAttribute("Icon", name)
	local draw = DRAW[name] or error("no icon " .. tostring(name))
	draw(pen(holder, size, color or WHITE, hole or DARK))
	holder.Parent = parent
	return holder
end

function Icons.color(holder, color)
	for _, d in ipairs(holder:GetDescendants()) do
		if d:IsA("UIStroke") then d.Color = color
		elseif d:IsA("Frame") and not d:GetAttribute("Hole") then d.BackgroundColor3 = color end
	end
end
function Icons.fade(holder, transparency)
	for _, d in ipairs(holder:GetDescendants()) do
		if d:IsA("UIStroke") then d.Transparency = transparency
		elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then d.BackgroundTransparency = math.min(transparency, 0.99) end
	end
end

return Icons
