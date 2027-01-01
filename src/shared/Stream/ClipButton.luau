--[[
  DE CERO A STREAMER - ClipButton: the big round button that records a clip while one drives on a phone (client; StreamHUDv2 uses it)

  The CLIP of the EN VIVO panel is small and far from both thumbs. This one is in the column of the gas, one push of the thumb up from
  it (Ui.plan says where), and it is always there, in the same place: a thumb finds without looking what does not move. What comes and
  goes is how loud it is:
      ready       a red disc with a white ring, "CLIP"
      hot         something is worth a clip: for a few seconds it beats, the ring is gold, it says "¡CLIP!"
      recording   dark and see-through, so that it does not spoil the video: a ring of dots that runs out, the seconds, a square = stop
      a race      records itself until the photo finish: a small REC
      done        a green tick for a moment
  On foot, for a passenger and on a PC, CLIP is in the panel (and key C).

    local b = ClipButton.new(playerGui, tapped)     tapped() = a finger on it
    b:place(at, away)     at = Vector3.new(x, y, diameter) on the driving screen, nil = it is not there; away = it is, but is not
                          drawn for a moment (the photo finish from the sky)
    b:show(state, left)   "listo", "graba" (left = the seconds it has left), "carrera", "hecho"
    b:hot()               something is going on
    b:tick()              a few times a second
    b.there               it is on the screen: the panel does not need its own CLIP
]]
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Ui = require(script.Parent.Parent.Vehicle.Ui)
local Icons = require(script.Parent.Parent.Icons)

local ClipButton = {}
ClipButton.__index = ClipButton

local RED, GOLD = Color3.fromRGB(236, 38, 50), Color3.fromRGB(255, 208, 64)
local DOTS, SECONDS = 15, 30 -- a clip has at most 30 seconds, one dot is two of them
local HOT, REST = 5, 12 -- how long it beats, and how long it leaves one alone after that
local DONE = 1.8
local QUICK = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BACK = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local BEAT = TweenInfo.new(0.34, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
local WAVE = TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)

function ClipButton.new(playerGui, tapped)
	local self = setmetatable({ there = false, state = "listo", left = SECONDS, hotTill = 0, doneTill = 0, d = 0, tweens = {} }, ClipButton)
	local g = Instance.new("ScreenGui")
	-- (over the pedals and the messages, under the black curtain of the races, the list of the MENÚ and every window)
	g.Name, g.ResetOnSpawn, g.DisplayOrder, g.Enabled = "StreamHUDClip", false, 22, false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	self.gui = g
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.AutoButtonColor, b.BackgroundTransparency, b.BorderSizePixel = "ClipGrande", "", false, 1, 0
	b.Parent = g
	self.button = b
	CollectionService:AddTag(b, "SobreManejo") -- (a finger on it does not steer or press a pedal: see Controls)
	b.Activated:Connect(function() tapped() end)
	b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then self:press(true) end end)
	b.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then self:press(false) end end)
	g.Parent = playerGui
	return self
end

function ClipButton:press(on)
	if self.scale and not self.beating then TweenService:Create(self.scale, on and QUICK or BACK, { Scale = on and 0.9 or 1 }):Play() end
end

local function disc(parent, name, size, color, transparency, z)
	local f = Ui.frame(parent, name, color, transparency)
	f.AnchorPoint, f.Position, f.Size, f.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(size, size), z or 1
	Ui.corner(f, math.ceil(size / 2))
	return f
end
local function word(parent, name, text, d, y, w, h, most)
	local l = Ui.label(parent, text, Enum.Font.GothamBlack, UDim2.fromOffset((d - w) / 2, y - h / 2), UDim2.fromOffset(w, h), most)
	l.Name, l.ZIndex = name, 3
	return l
end

function ClipButton:build(d)
	self:calm()
	for _, o in ipairs(self.button:GetChildren()) do o:Destroy() end
	self.d = d
	local look = Ui.frame(self.button, "Look", Ui.INK, 1)
	look.Size = UDim2.fromOffset(d, d)
	look.AnchorPoint = Vector2.new(0.5, 0.5)
	self.look = look
	self.scale = Instance.new("UIScale")
	self.scale.Parent = look

	-- the wave that runs off while it beats
	self.wave = disc(look, "Onda", d, Ui.INK, 1, 0)
	self.waveEdge = Ui.stroke(self.wave, GOLD, 1, 3)
	self.wave.Visible = false

	self.base = disc(look, "Fondo", d, Ui.INK, 0.35)
	self.ring = Ui.stroke(self.base, Ui.WHITE, 0, math.max(2, math.floor(d * 0.045 + 0.5)))

	-- ready: what a phone's own camera looks like, with its name on it
	local ready = disc(look, "Listo", math.floor(d * 0.86), Ui.WHITE, 0, 2)
	Ui.fade(ready, 90, Color3.fromRGB(255, 84, 84), RED, Color3.fromRGB(178, 14, 28))
	self.ready = ready
	self.word = word(look, "Texto", "CLIP", d, d / 2, d * 0.74, d * 0.3, math.floor(d * 0.27))

	-- recording
	local rec = Ui.frame(look, "Graba", Ui.INK, 1)
	rec.Size = UDim2.fromScale(1, 1)
	rec.Visible = false
	self.rec = rec
	self.dots = {}
	local dot = math.max(3, math.floor(d * 0.075))
	for i = 1, DOTS do
		local a = math.rad((i - 0.5) * 360 / DOTS - 90)
		local o = disc(rec, "Punto" .. i, dot, Ui.WHITE, 0.15, 3)
		o.Position = UDim2.fromOffset(d / 2 + math.cos(a) * d * 0.43, d / 2 + math.sin(a) * d * 0.43)
		self.dots[i] = o
	end
	local stop = disc(rec, "Alto", math.floor(d * 0.25), RED, 0.1, 3)
	stop.Position = UDim2.fromOffset(d / 2, d * 0.37)
	stop:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, math.max(2, math.floor(d * 0.05)))
	self.seconds = Ui.steady(word(rec, "Segundos", "", d, d * 0.68, d * 0.5, d * 0.24, math.floor(d * 0.23)), "0123456789")

	-- a race
	local race = Ui.frame(look, "Carrera", Ui.INK, 1)
	race.Size = UDim2.fromScale(1, 1)
	race.Visible = false
	self.race = race
	self.lamp = disc(race, "Foco", math.max(6, math.floor(d * 0.15)), RED, 0, 3)
	self.lamp.Position = UDim2.fromOffset(d / 2, d * 0.34)
	word(race, "Rec", "REC", d, d * 0.62, d * 0.6, d * 0.24, math.floor(d * 0.23)).TextTransparency = 0.1

	-- done
	local done = disc(look, "Hecho", math.floor(d * 0.86), Ui.WHITE, 0, 4)
	Ui.fade(done, 90, Color3.fromRGB(70, 214, 126), Color3.fromRGB(22, 138, 74))
	Icons.new(done, "check", math.floor(d * 0.44), Ui.WHITE).ZIndex = 5
	done.Visible = false
	self.done = done
	self.shown = nil
end

function ClipButton:place(at, away)
	self.there = at ~= nil
	if at then
		local x, y, d = at.X, at.Y, at.Z
		if d ~= self.d then self:build(d) end
		-- the finger has more room than what is drawn: a bit all around, and everything up to the edge of the screen next to it
		local top, side = math.min(8, math.max(0, y - 51)), 6 -- (MENÚ ends at 50)
		self.button.Position = UDim2.fromOffset(x - side, y - top)
		self.button.Size = UDim2.fromOffset(side + d + 26, top + d + 6)
		self.look.Position = UDim2.fromOffset(side + d / 2, top + d / 2)
		self:draw()
	end
	self.gui.Enabled = self.there and not away
end

-- beating begins and ends
function ClipButton:beat()
	if self.beating then return end
	self.beating = true
	self.scale.Scale = 1
	self.wave.Visible, self.wave.Size, self.waveEdge.Transparency = true, UDim2.fromOffset(self.d, self.d), 0.1
	local out = math.floor(self.d * 1.5)
	self.tweens = {
		TweenService:Create(self.scale, BEAT, { Scale = 1.1 }),
		TweenService:Create(self.wave, WAVE, { Size = UDim2.fromOffset(out, out) }),
		TweenService:Create(self.waveEdge, WAVE, { Transparency = 1 }),
	}
	for _, t in ipairs(self.tweens) do t:Play() end
end
function ClipButton:calm()
	if not self.beating then return end
	self.beating = false
	for _, t in ipairs(self.tweens) do t:Cancel() end
	self.tweens = {}
	self.scale.Scale, self.wave.Visible = 1, false
end

function ClipButton:hot()
	local now = os.clock()
	if not self.there or self.state ~= "listo" or now < self.doneTill or now < self.hotTill + REST then return end
	self.hotTill = now + HOT
	self:draw()
end

function ClipButton:show(state, left)
	if state == "hecho" then
		self.doneTill, self.hotTill = os.clock() + DONE, os.clock() -- (and then it rests)
		state = "listo"
	elseif state ~= "listo" then self.doneTill, self.hotTill = 0, math.min(self.hotTill, os.clock()) end -- (it heard: no beating afterwards)
	self.state, self.left = state, left or SECONDS
	self:draw()
end
function ClipButton:tick() self:draw() end

function ClipButton:draw()
	if self.d == 0 or not self.there then return end
	local now = os.clock()
	local state = self.state
	if state == "listo" then state = now < self.doneTill and "hecho" or now < self.hotTill and "caliente" or state end
	if state ~= self.shown then
		self.shown = state
		local quiet = state == "graba" or state == "carrera"
		self.ready.Visible = state == "listo" or state == "caliente"
		self.word.Visible = self.ready.Visible
		self.word.Text = state == "caliente" and "¡CLIP!" or "CLIP"
		self.rec.Visible, self.race.Visible, self.done.Visible = state == "graba", state == "carrera", state == "hecho"
		self.base.BackgroundTransparency = quiet and 0.6 or 0.35
		self.ring.Color = state == "caliente" and GOLD or Ui.WHITE
		self.ring.Transparency = quiet and 0.75 or 0
		if state == "caliente" then self:beat() else self:calm() end
	end
	if state == "graba" then
		local left = math.clamp(self.left, 0, SECONDS)
		for i, o in ipairs(self.dots) do o.BackgroundTransparency = i * SECONDS / DOTS > SECONDS - left and 0.15 or 0.85 end
		self.seconds:set(tostring(math.ceil(left)))
	elseif state == "carrera" then
		self.lamp.BackgroundTransparency = math.floor(now * 1.6) % 2 == 0 and 0 or 0.75
	end
end

return ClipButton
