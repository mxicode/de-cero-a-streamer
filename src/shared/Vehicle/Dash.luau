--[[
  DE CERO A STREAMER - Dash: gauges while driving (client)

    local dash = Dash.new(screenGui)
    dash:place(rect)                                      dash:top()    pixels from the top of the screen
    dash:show(on)                                         false = not for a moment (the photo finish)
    dash:update({ speed, mph, gear, rpm, throttle, abs, tcs, esc, nitro (0..1 or nil), nitroOn,
                  level = 1..4 (4 = Chuy's), manual, hot,
                  cvt = a belt instead of gears, last = in the last gear (nothing to shift to: the lights don't flash),
                  gait = "TROTE" on a horse: a horseshoe instead of the gear, and the gait instead of ABS, TC and ESP })
    if dash.checkup then dash:report(text) end

  Shift lights on top (they fill with the engine and flash when it is time to shift), gear, speed, and small lights
  for ABS, TC (traction control) and ESP (stability control) that come on while the car is helping you.
  Three quick taps on the gauges show or hide a line of numbers for finding problems (`checkup`): a screenshot of it
  says how well the real car follows the simulation on that phone.
]]

local GuiService = game:GetService("GuiService")

local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Parent.Icons)

local Dash = {}
Dash.__index = Dash
local LIGHTS = 24
local OFF = Color3.fromRGB(120, 126, 140)

local function text(parent, name, value, font, align)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Font = font
	l.Text = value
	l.TextColor3 = Ui.WHITE
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = parent
	return l
end

function Dash.new(gui)
	local self = setmetatable({ shown = {} }, Dash)
	local f = Ui.frame(gui, "Dash", Ui.WHITE, 0.14)
	Ui.corner(f, 14)
	Ui.fade(f, 90, Color3.fromRGB(44, 48, 59), Color3.fromRGB(17, 19, 25), Color3.fromRGB(12, 14, 18))
	Ui.fade(Ui.stroke(f, Ui.WHITE, 0.45, 1.5), 90, 0, 0.7)
	self.frame = f

	self.lights = {}
	for i = 1, LIGHTS do
		local l = Ui.frame(f, "L" .. i, Ui.WHITE, 0.86)
		Ui.corner(l, 2)
		self.lights[i] = l
	end

	local box = Ui.frame(f, "Gear", Ui.INK, 0.25)
	Ui.corner(box, 8)
	self.gearBox, self.gearEdge = box, Ui.stroke(box, Ui.WHITE, 0.5, 1.5)
	self.gear = text(box, "Number", "N", Enum.Font.GothamBlack)
	self.gear.Size = UDim2.fromScale(1, 1)
	self.speed = text(f, "Speed", "0", Enum.Font.GothamBlack, Enum.TextXAlignment.Right)
	self.speed.AutoLocalize, self.gear.AutoLocalize = false, false -- (nothing to translate)
	self.steadySpeed, self.steadyGear = Ui.steady(self.speed, "0123456789"), Ui.steady(self.gear, "NRDM123456")
	self.unit = text(f, "Unit", "km/h", Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	self.unit.TextTransparency = 0.15

	self.tell = {}
	for _, name in ipairs({ "ABS", "TC", "ESP" }) do
		local l = text(f, name, name, Enum.Font.GothamBlack)
		l.BackgroundColor3, l.BackgroundTransparency, l.TextColor3 = Ui.WHITE, 0.9, OFF
		Ui.corner(l, 3)
		self.tell[name] = l
	end

	-- on a horse
	self.shoe = Ui.frame(box, "Horseshoe", Ui.WHITE, 1)
	self.shoe.Size = UDim2.fromScale(1, 1)
	self.shoe.Visible = false
	self.gait = text(f, "Gait", "PASO", Enum.Font.GothamBlack, Enum.TextXAlignment.Left)
	self.steadyGait = Ui.steady(self.gait)
	self.steadyGait:each(function(l) l.Visible = false end)

	local tank = Ui.frame(f, "Nitro", Ui.WHITE, 0.82)
	tank.Visible = false
	Ui.corner(tank, 2)
	self.tank = tank
	self.fill = Ui.frame(tank, "Fill", Ui.BLUE, 0)
	self.fill.Size = UDim2.new(1, 0, 1, 0)
	Ui.corner(self.fill, 2)

	-- three taps: the line for finding problems
	local line = Ui.label(gui, "", Enum.Font.Code, UDim2.new(), UDim2.new(), 13)
	line.Name = "Checkup"
	line.TextWrapped = true
	line.TextStrokeTransparency = 0.4
	line.BackgroundColor3, line.BackgroundTransparency = Ui.PANEL, 0.25
	line.Visible = false
	self.line, self.checkup = line, false
	local taps, last = 0, 0
	f.Active = true
	f.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local now = os.clock()
		taps = now - last < 0.6 and taps + 1 or 1
		last = now
		if taps >= 3 then
			taps = 0
			self.checkup = not self.checkup
			line.Visible = self.checkup
		end
	end)
	return self
end

-- everything is drawn for a panel of 215 x 66 and made bigger or smaller with it
function Dash:place(rect)
	local w, h = rect.w, rect.h
	self.frame.Position, self.frame.Size = UDim2.fromOffset(rect.x, rect.y), UDim2.fromOffset(w, h)
	self.frame:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, math.floor(h * 0.21))
	local k = math.min(h / 66, w / 215)
	local x0, y0 = (w - 197 * k) / 2, (h - 66 * k) / 2
	local function put(o, x, y, ww, hh)
		o.Position, o.Size = UDim2.fromOffset(math.floor(x0 + x * k + 0.5), math.floor(y0 + y * k + 0.5)), UDim2.fromOffset(math.floor(ww * k + 0.5), math.floor(hh * k + 0.5))
	end
	-- the lights grow with the engine speed
	local step = 197 / LIGHTS
	for i, l in ipairs(self.lights) do
		local tall = (4.5 + 8.5 * ((i - 1) / (LIGHTS - 1)) ^ 1.3) * k
		l.Size = UDim2.fromOffset(math.max(2, math.floor((step - 2.4) * k + 0.5)), math.floor(tall + 0.5))
		l.Position = UDim2.fromOffset(math.floor(x0 + (i - 1) * step * k + 0.5), math.floor(y0 + 20 * k + 0.5) - math.floor(tall + 0.5))
	end
	put(self.gearBox, 0, 25, 36, 34)
	self.steadyGear:each(function(l) l.TextSize = math.floor(31 * k) end)
	self.steadySpeed:each(function(l)
		put(l, 38, 22, 90, 40)
		l.TextSize = math.floor(43 * k)
	end)
	put(self.unit, 133, 41, 64, 18)
	self.unit.TextSize = math.floor(17 * k)
	for i, name in ipairs({ "ABS", "TC", "ESP" }) do
		put(self.tell[name], 133 + (i - 1) * 22, 26, 20, 12)
		self.tell[name].TextSize = math.floor(9 * k)
	end
	self.steadyGait:each(function(l)
		put(l, 133, 26, 66, 13)
		l.TextSize = math.floor(13 * k)
	end)
	for _, c in ipairs(self.shoe:GetChildren()) do c:Destroy() end
	Icons.new(self.shoe, "horseshoe", math.floor(25 * k), self.shown.edge or Ui.WHITE, Color3.fromRGB(20, 22, 28))
	put(self.tank, 0, 61, 197, 2.6)
	-- above the gauges, a bit wider than them
	self.line.AnchorPoint = Vector2.new(0.5, 1)
	self.line.Position = UDim2.fromOffset(math.max(rect.x + rect.w / 2, 166), rect.y - 8)
	self.line.Size = UDim2.fromOffset(320, 64)
end

function Dash:top()
	return self.frame.AbsolutePosition.Y + GuiService:GetGuiInset().Y
end

function Dash:show(on)
	if self.frame.Visible ~= on then self.frame.Visible = on end
end

function Dash:report(text)
	self.line.Text = text
end

local function lightColor(i)
	if i <= LIGHTS * 0.55 then return Ui.GREEN end
	return i <= LIGHTS * 0.8 and Ui.AMBER or Ui.RED
end

function Dash:update(s)
	local shown = self.shown
	local function set(key, value, apply)
		if shown[key] ~= value then
			shown[key] = value
			apply(value)
		end
	end
	self.steadySpeed:set(tostring(math.floor(math.abs(s.speed) * (s.mph and 0.621 or 1) + 0.5)), s.hot and Ui.RED or Ui.WHITE)
	self.speed = self.steadySpeed.label
	set("unit", s.mph and "mph" or "km/h", function(v) self.unit.Text = v end)
	local gear = s.gear == -1 and "R" or (s.gear == 0 and "N") or (s.manual and "M" or "") .. tostring(s.gear)
	if s.cvt and s.gear > 0 then gear = "D" end
	if math.abs(s.speed) < 0.6 and (s.throttle or 0) < 0.05 and s.gear ~= -1 then gear = "N" end
	local color = gear == "R" and Ui.RED or (gear == "N" and Ui.WHITE or Ui.GREEN)
	self.steadyGear:set(gear, color)
	self.gear = self.steadyGear.label
	set("horse", s.gait ~= nil, function(v)
		self.steadyGear:each(function(l) l.Visible = not v end)
		self.steadyGait:each(function(l) l.Visible = v end)
		for _, l in pairs(self.tell) do l.Visible = not v end
		self.shoe.Visible = v
	end)
	set("edge", color, function(v)
		self.gearEdge.Color = v
		for _, c in ipairs(self.shoe:GetChildren()) do Icons.color(c, v) end
	end)
	if s.gait then
		self.steadyGait:set(s.gait, gear == "N" and OFF or Ui.WHITE)
		self.gait = self.steadyGait.label
	end

	-- shift lights: from half the redline up
	local x = math.clamp((s.rpm - 0.3) / 0.68, 0, 1)
	local lit = math.floor(x * LIGHTS + 0.5)
	local flash = s.rpm > 0.955 and not (s.cvt or s.last) and math.floor(os.clock() * 14) % 2 == 0
	set("lit", lit + (flash and 100 or 0) + (s.nitroOn and 1000 or 0), function()
		for i, l in ipairs(self.lights) do
			local on = i <= lit
			l.BackgroundTransparency = on and 0 or 0.86
			l.BackgroundColor3 = on and (flash and Ui.WHITE or (s.nitroOn and Ui.BLUE or lightColor(i))) or Ui.WHITE
		end
	end)

	for name, on in pairs({ ABS = s.abs, TC = s.tcs, ESP = s.esc }) do
		-- keep each light on long enough to see it
		local key = "until" .. name
		if on then shown[key] = os.clock() + 0.25 end
		set(name, (shown[key] or 0) > os.clock(), function(v)
			local l = self.tell[name]
			l.BackgroundColor3, l.BackgroundTransparency = v and Ui.AMBER or Ui.WHITE, v and 0 or 0.9
			l.TextColor3 = v and Ui.INK or OFF
		end)
	end

	set("tank", s.nitro ~= nil, function(v) self.tank.Visible = v end)
	if s.nitro then
		local color = s.level == 4 and Ui.CHUY or Ui.BLUE
		set("nitro", math.floor(s.nitro * 100) + 1000 * (s.level or 1), function(v)
			self.fill.Size = UDim2.new(v % 1000 / 100, 0, 1, 0)
			self.fill.BackgroundColor3 = v % 1000 >= 100 and color or color:Lerp(Ui.PANEL, 0.35)
		end)
	end
end

return Dash
