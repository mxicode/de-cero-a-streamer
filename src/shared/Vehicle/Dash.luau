--[[
  DE CERO A STREAMER - Dash: gauges while driving (client)

    local dash = Dash.new(screenGui)
    dash:place(rect)
    dash:update({ speed, mph, gear, rpm, throttle, abs, tcs, esc, nitro (0..1 or nil), nitroOn, manual, hot })
    if dash.checkup then dash:report(text) end

  Shift lights on top (they fill with the engine and flash when it is time to shift), gear, speed, and small lights
  for ABS, TC (traction control) and ESP (stability control) that come on while the car is helping you.
  Three quick taps on the gauges show or hide a line of numbers for finding problems (`checkup`): a screenshot of it
  says how well the real car follows the simulation on that phone.
]]

local Ui = require(script.Parent.Ui)

local Dash = {}
Dash.__index = Dash
local LIGHTS = 20

function Dash.new(gui)
	local self = setmetatable({ shown = {} }, Dash)
	local f = Ui.frame(gui, "Dash", Ui.PANEL, 0.2)
	f:SetAttribute("Round", 0.2)
	Ui.corner(f, 14)
	Ui.stroke(f, Ui.WHITE, 0.8, 1.5)
	self.frame = f

	self.lights = {}
	for i = 1, LIGHTS do
		local l = Ui.frame(f, "L" .. i, Ui.WHITE, 0.86)
		l.Position = UDim2.new(0.04 + 0.92 * (i - 1) / LIGHTS, 1, 0.1, 0)
		l.Size = UDim2.new(0.92 / LIGHTS, -2, 0.15, 0)
		Ui.corner(l, 2)
		self.lights[i] = l
	end

	local box = Ui.frame(f, "Gear", Ui.WHITE, 0.88)
	box.Position = UDim2.new(0.04, 0, 0.34, 0)
	box.Size = UDim2.new(0.19, 0, 0.54, 0)
	Ui.corner(box, 8)
	self.gear = Ui.label(box, "N", Enum.Font.GothamBlack, UDim2.new(0.08, 0, 0.06, 0), UDim2.new(0.84, 0, 0.88, 0))

	self.speed = Ui.label(f, "0", Enum.Font.GothamBlack, UDim2.new(0.25, 0, 0.29, 0), UDim2.new(0.45, 0, 0.64, 0))
	self.unit = Ui.label(f, "km/h", Enum.Font.GothamBold, UDim2.new(0.72, 0, 0.62, 0), UDim2.new(0.25, 0, 0.26, 0), 20)
	self.unit.TextTransparency = 0.2

	self.tell = {}
	for i, name in ipairs({ "ABS", "TC", "ESP" }) do
		local l = Ui.label(f, name, Enum.Font.GothamBold, UDim2.new(0.715 + (i - 1) * 0.088, 0, 0.36, 0), UDim2.new(0.082, 0, 0.2, 0), 14)
		l.TextTransparency = 0.78
		self.tell[name] = l
	end

	local tank = Ui.frame(f, "Nitro", Ui.WHITE, 0.85)
	tank.Position = UDim2.new(0.04, 0, 0.925, 0)
	tank.Size = UDim2.new(0.92, 0, 0.04, 0)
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

function Dash:place(rect)
	Ui.place(self.frame, rect)
	-- above the gauges, a bit wider than them
	self.line.AnchorPoint = Vector2.new(0.5, 1)
	self.line.Position = UDim2.fromOffset(math.max(rect.x + rect.w / 2, 166), rect.y - 8)
	self.line.Size = UDim2.fromOffset(320, 64)
end

function Dash:report(text)
	self.line.Text = text
end

local function lightColor(i)
	if i <= 11 then return Ui.GREEN end
	return i <= 16 and Ui.AMBER or Ui.RED
end

function Dash:update(s)
	local shown = self.shown
	local function set(key, value, apply)
		if shown[key] ~= value then
			shown[key] = value
			apply(value)
		end
	end
	set("speed", math.floor(math.abs(s.speed) * (s.mph and 0.621 or 1) + 0.5), function(v) self.speed.Text = tostring(v) end)
	set("unit", s.mph and "mph" or "km/h", function(v) self.unit.Text = v end)
	local gear = s.gear == -1 and "R" or (s.gear == 0 and "N") or (s.manual and "M" or "") .. tostring(s.gear)
	if s.cvt and s.gear > 0 then gear = "D" end
	if math.abs(s.speed) < 0.6 and (s.throttle or 0) < 0.05 and s.gear ~= -1 then gear = "N" end
	set("gear", gear, function(v)
		self.gear.Text = v
		self.gear.TextColor3 = v == "R" and Ui.RED or (v == "N" and Ui.WHITE or Ui.GREEN)
	end)

	-- shift lights: from half the redline up
	local x = math.clamp((s.rpm - 0.3) / 0.68, 0, 1)
	local lit = math.floor(x * LIGHTS + 0.5)
	local flash = s.rpm > 0.955 and not s.cvt and math.floor(os.clock() * 14) % 2 == 0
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
			self.tell[name].TextTransparency = v and 0 or 0.78
			self.tell[name].TextColor3 = v and Ui.AMBER or Ui.WHITE
		end)
	end

	set("tank", s.nitro ~= nil, function(v) self.tank.Visible = v end)
	if s.nitro then
		set("nitro", math.floor(s.nitro * 100), function(v)
			self.fill.Size = UDim2.new(v / 100, 0, 1, 0)
			self.fill.BackgroundColor3 = v >= 100 and Ui.BLUE or Ui.BLUE:Lerp(Ui.PANEL, 0.35)
		end)
	end
	set("hot", s.hot == true, function(v) self.speed.TextColor3 = v and Ui.RED or Ui.WHITE end)
end

return Dash
