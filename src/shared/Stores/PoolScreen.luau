--[[
  DE CERO A STREAMER - The billar: what one sees and touches while playing (client)
  The camera hangs over the real table, to the right of the chat (upright: under it). Dragging on the table turns the cue, a tap
  aims right there, < > turn it a hair, and the bar is the cue: pull it, let go, and it shoots.
    local s = Screen.new(onShoot)          onShoot(angle, power 0..1)
    s:open(cloth) s:close()                camera and buttons; the other windows are away meanwhile
    s:turn(balls, line) s:rest(text)       my turn: aim with a line that long  /  somebody else's, or the balls are rolling
    s:score(mine, theirs, name, my turn)   s:shout(text, color)   s:status(text, color)
  Screen.plan says where everything goes, for any screen. Screen.cue is the cue on the table, for every shot anybody sees.
]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local W = require(script.Parent:WaitForChild("Window"))
local Pool = require(script.Parent:WaitForChild("Pool"))
local Ui = require(script.Parent.Parent:WaitForChild("Vehicle"):WaitForChild("Ui")) -- (where the chat ends)
local Icons = require(script.Parent.Parent:WaitForChild("Icons"))

local Screen = {}
Screen.__index = Screen
local player = Players.LocalPlayer
local make = W.make
local rgb = Color3.fromRGB
local UP = 9.2 -- the camera over the balls: right under the ceiling
local WIDE, TALL = 12, 7 -- what has to be seen of the table (studs): the wood is 11.8 x 6.8
local RAIL = 3.175 -- the middle of the wood along the long sides
local FELT, GOLD, GREY = rgb(14, 60, 38), rgb(255, 206, 96), rgb(170, 172, 182)

---------------------------------------------------------------------
-- Where everything goes. V = the whole screen, safe = the part of it without notch { x, y, w, h }, chat = its right edge.
-- Rectangles { x, y, w, h } count from the corner of `safe`; s = pixels per stud, cx, cy = the middle of the table
---------------------------------------------------------------------
function Screen.plan(V, safe, chat)
	local k = math.clamp(math.min(V.X, V.Y) / 402, 0.88, 1.5)
	local r = { k = k }
	local low = math.min(safe.h, V.Y - safe.y - (V.X > V.Y and 20 or 32)) - 4 -- clear of the bar that iPhones draw along the bottom edge
	local head, foot, left, right, top = math.floor(38 * k), math.floor(50 * k), nil, nil, nil
	if V.X > V.Y then
		left, right, top = chat + 10, safe.w - 8, 6
		r.s = math.min((right - left) / WIDE, (low - foot - head - 8 - top) / TALL)
	else
		left, right = 6, safe.w - 6
		r.s = math.min((right - left) / WIDE, (V.Y * 0.5 - head - foot - 8) / TALL)
		top = low - foot - head - 8 - r.s * (TALL + 0.6) -- (the balls that went in lie on the wood: they show all of it)
	end
	local w = right - left
	r.head = { x = left, y = top, w = w, h = head }
	r.foot = { x = left, y = low - foot, w = w, h = foot }
	r.table = { x = left, y = top + head + 2, w = w, h = low - foot - head - 4 - top }
	r.cx, r.cy = left + w / 2, r.table.y + r.table.h / 2
	r.top = top
	return r
end

---------------------------------------------------------------------
-- The cue
---------------------------------------------------------------------
local function part(name, color, material, size, parent, shape)
	return make("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Color = color, Material = material, Size = size, Shape = shape or Enum.PartType.Block,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, parent)
end
local LONG = 5.4
function Screen.cue()
	local f = make("Folder", { Name = "Taco" }, nil)
	local bar = Enum.PartType.Cylinder
	-- { how far its middle is behind the tip, part }
	local bits = {
		{ 0.05, part("Suela", rgb(60, 120, 200), Enum.Material.SmoothPlastic, Vector3.new(0.1, 0.13, 0.13), f, bar) },
		{ 0.2, part("Casquillo", rgb(250, 248, 238), Enum.Material.SmoothPlastic, Vector3.new(0.2, 0.14, 0.14), f, bar) },
		{ 1.8, part("Flecha", rgb(228, 194, 136), Enum.Material.Wood, Vector3.new(3, 0.15, 0.15), f, bar) },
		{ 3.35, part("Anillo", rgb(214, 170, 60), Enum.Material.Metal, Vector3.new(0.12, 0.2, 0.2), f, bar) },
		{ 4.4, part("Mango", rgb(62, 26, 18), Enum.Material.Wood, Vector3.new(2, 0.2, 0.2), f, bar) },
	}
	local cue = {}
	-- behind the white ball at x, y; back = how far the tip is from its middle
	function cue.set(_, cloth, x, y, angle, back)
		local tip = cloth.CFrame * CFrame.new(x, cloth.Size.Y / 2 + Pool.R + 0.03, y) * CFrame.Angles(0, -angle, 0) * CFrame.new(-back, 0, 0) * CFrame.Angles(0, 0, math.rad(-7)) -- (the back end a bit up, over the cushion)
		for _, b in ipairs(bits) do b[2].CFrame = tip * CFrame.new(-b[1], 0, 0) end
		if f.Parent ~= Workspace then f.Parent = Workspace end
	end
	function cue.hide() if f.Parent then f.Parent = nil end end
	return cue
end
Screen.LONG = LONG
Screen.REST, Screen.PULL = Pool.R + 0.12, 1.7 -- the tip from the middle of the white ball: usually, and how much further with all the strength

---------------------------------------------------------------------
-- The screen
---------------------------------------------------------------------
function Screen.new(onShoot)
	local self = setmetatable({ on = false, mine = false, angle = 0, power = 0, onShoot = onShoot }, Screen)
	local full = make("ScreenGui", { Name = "BillarPlano", ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = -10 }, player:WaitForChild("PlayerGui")) -- (empty: it tells how big the whole screen is)
	local gui = make("ScreenGui", { Name = "BillarJuego", ResetOnSpawn = false, DisplayOrder = 30, Enabled = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	self.full, self.gui = full, gui

	-- the whole place where the table is: here one aims
	local cloth = make("TextButton", { Name = "Mesa", Text = "", AutoButtonColor = false, BackgroundTransparency = 1 }, gui)
	local head = make("Frame", { Name = "Arriba", BackgroundTransparency = 1 }, gui)
	local function pill(n)
		local l = make("TextLabel", { Name = n, BackgroundColor3 = W.CARD, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextColor3 = W.WHITE, Text = "", TextTruncate = Enum.TextTruncate.AtEnd }, head)
		W.round(l, 10)
		return l
	end
	self.me, self.other, self.state = pill("Yo"), pill("Otro"), pill("Estado")
	self.state.Font = Enum.Font.GothamBold
	local out = make("TextButton", { Name = "Salir", BackgroundColor3 = W.CARD2, BorderSizePixel = 0, Text = "X", Font = Enum.Font.GothamBlack, TextColor3 = W.WHITE }, head)
	W.round(out, 10)
	out.Activated:Connect(function() if self.onLeave then self.onLeave() end end)

	local foot = make("Frame", { Name = "Abajo", BackgroundTransparency = 1 }, gui)
	local function side(n)
		local b = make("TextButton", { Name = n, BackgroundColor3 = W.CARD2, BorderSizePixel = 0, AutoButtonColor = false, Text = "" }, foot)
		W.round(b, 10)
		return b
	end
	local less, more = side("Izquierda"), side("Derecha")
	local bar = make("TextButton", { Name = "Jala", BackgroundColor3 = W.BG, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ClipsDescendants = true }, foot)
	W.round(bar, 10)
	make("UIStroke", { Color = GOLD, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, bar)
	local fill = make("Frame", { Name = "Fuerza", BackgroundColor3 = W.GREEN, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) }, bar)
	W.round(fill, 10)
	local word = make("TextLabel", { Name = "Texto", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, TextColor3 = W.WHITE, Text = "", ZIndex = 3 }, bar)
	local shout = make("TextLabel", { Name = "Aviso", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextStrokeTransparency = 0.2, Text = "", Visible = false, TextWrapped = true }, gui)
	for _, o in ipairs({ cloth, less, more, bar, out }) do CollectionService:AddTag(o, "SobreManejo") end
	self.parts = { cloth = cloth, head = head, foot = foot, less = less, more = more, bar = bar, fill = fill, word = word, shoutLabel = shout, out = out }

	-- what one aims with, on the table itself
	local guide = make("Folder", { Name = "BillarLineas" }, nil)
	local neon, thin = Enum.Material.Neon, Vector3.new(1, 0.02, 0.045)
	self.guide = guide
	self.line = part("Linea", W.WHITE, neon, thin, guide)
	self.goes = part("Va", GOLD, neon, thin, guide)
	self.white = part("Sigue", W.WHITE, neon, thin, guide)
	self.ghost = part("Fantasma", W.WHITE, Enum.Material.SmoothPlastic, Vector3.one * Pool.R * 2, guide, Enum.PartType.Ball)
	self.line.Transparency, self.white.Transparency, self.ghost.Transparency = 0.25, 0.55, 0.55
	self.stick = Screen.cue()

	-- fingers: one on the table turns the cue, one on the bar pulls it. (The mouse is a finger too.)
	local function finger(input) return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 end
	cloth.InputBegan:Connect(function(input)
		if not self.mine or not finger(input) or self.hand then return end
		local at = self:bearing(input.Position)
		self.hand = { input = input, from = at, angle = self.angle, x = input.Position.X, y = input.Position.Y }
	end)
	bar.InputBegan:Connect(function(input)
		if not self.mine or not finger(input) or self.pull then return end
		self.pull = { input = input, x = input.Position.X }
	end)
	for _, b in ipairs({ { less, -1 }, { more, 1 } }) do
		b[1].InputBegan:Connect(function(input)
			if not self.mine or not finger(input) then return end
			self.nudge = { input = input, way = b[2], t = 0 }
			self.angle += b[2] * math.rad(0.12)
		end)
	end
	UserInputService.InputBegan:Connect(function(input)
		if not self.mine or not self.on then return end
		local way = input.KeyCode == Enum.KeyCode.Left and -1 or input.KeyCode == Enum.KeyCode.Right and 1
		if way then self.nudge = { input = input, way = way, t = 0 } self.angle += way * math.rad(0.12) end
	end)
	-- (the mouse only tells here where it is)
	UserInputService.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement then self.mouse = input.Position end end)

	local function fit() if self.on then self:fit() end end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	full:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	if Workspace.CurrentCamera then Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
	return self
end

-- everything in its place, and the camera so that the table is exactly behind it
function Screen:fit()
	local cam = Workspace.CurrentCamera
	local V, a, b = cam.ViewportSize, self.full.AbsolutePosition, self.gui.AbsolutePosition
	local size = self.gui.AbsoluteSize
	local safe = size.X > 50 and { x = b.X - a.X, y = b.Y - a.Y, w = size.X, h = size.Y } or { x = 0, y = 0, w = V.X, h = V.Y }
	local r = Screen.plan(V, safe, Ui.chat(V))
	self.r = r
	local p, k = self.parts, r.k
	local function put(o, x, y, w, h) o.Position, o.Size = UDim2.fromOffset(math.floor(x), math.floor(y)), UDim2.fromOffset(math.floor(w), math.floor(h)) end
	put(p.cloth, r.table.x, r.table.y, r.table.w, r.table.h)
	put(p.head, r.head.x, r.head.y, r.head.w, r.head.h)
	put(p.foot, r.foot.x, r.foot.y, r.foot.w, r.foot.h)
	local w, h, g = r.head.w, r.head.h, 5 * k
	put(p.out, w - h, 0, h, h)
	local who = math.min((w - h - g * 3) * 0.31, 170 * k)
	put(self.me, 0, 0, who, h)
	put(self.other, who + g, 0, who, h)
	put(self.state, 2 * (who + g), 0, w - h - g - 2 * (who + g), h)
	for _, l in ipairs({ self.me, self.other, self.state, p.out }) do l.TextSize = math.floor((l == p.out and 19 or w < 420 and 12 or 14.5) * k) end
	w, h = r.foot.w, r.foot.h
	put(p.less, 0, 0, h * 1.15, h)
	put(p.more, h * 1.15 + g, 0, h * 1.15, h)
	put(p.bar, 2 * (h * 1.15 + g), 0, w - 2 * (h * 1.15 + g), h)
	p.word.TextSize = math.floor(17 * k)
	for b, name in pairs({ [p.less] = "left", [p.more] = "right" }) do
		local old = b:FindFirstChild("Icon")
		if old then old:Destroy() end
		Icons.new(b, name, math.floor(22 * k), W.WHITE)
	end
	p.shoutLabel.Position, p.shoutLabel.Size, p.shoutLabel.TextSize = UDim2.fromOffset(r.cx, r.cy + r.s * 1.55), UDim2.fromOffset(r.table.w - 20, 60 * k), math.floor(24 * k) -- (below the middle: there the balls are at the start)

	local x, y = safe.x + r.cx - V.X / 2, safe.y + r.cy - V.Y / 2 -- from the middle of the screen to the middle of the table
	self.fov = math.clamp(math.deg(2 * math.atan(V.Y / 2 / (r.s * UP))), 5, 120)
	self.view = self.cloth.CFrame * CFrame.new(-x / r.s, self.cloth.Size.Y / 2 + Pool.R + UP, -y / r.s) * CFrame.Angles(-math.pi / 2, 0, 0)
	-- upright the chat ends above all this (see arrange in StreamHUDv2); lying down the watermark goes on the wood of the far side
	local hud = player.PlayerGui:FindFirstChild("StreamHUD")
	if hud then
		local o = hud.AbsolutePosition
		hud:SetAttribute("Piso", V.X <= V.Y and b.Y + r.top - o.Y or nil)
		hud:SetAttribute("MarcaEn", V.X > V.Y and Vector3.new(b.X + r.cx - o.X, b.Y + r.cy - RAIL * r.s - o.Y, 0.36 * r.s) or nil)
	end
end
-- from a finger to the table, and to the angle around the white ball
function Screen:point(position)
	local p = self.parts.cloth.AbsolutePosition
	local r = self.r
	return (position.X - p.X - (r.cx - r.table.x)) / r.s, (position.Y - p.Y - (r.cy - r.table.y)) / r.s
end
function Screen:bearing(position)
	local x, y = self:point(position)
	local w = self.balls and self.balls[Pool.WHITE]
	if not w then return 0 end
	return math.atan2(y - w[2], x - w[1])
end

---------------------------------------------------------------------
-- In and out
---------------------------------------------------------------------
local function hideOthers(self)
	self.hidden = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= self.gui and g ~= self.full and g.Enabled and not string.find(g.Name, "^StreamHUD") and g.Name ~= "TouchGui" and g.Name ~= "BillarVentana" then
			self.hidden[g] = true
			g.Enabled = false
		end
	end
	-- the tags over people's heads, the lamp over the table, and the dots on the wood of the far side (the watermark goes there)
	self.tags, self.lamp = {}, {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			for _, d in ipairs(p.Character:GetDescendants()) do
				if d:IsA("BillboardGui") and d.Enabled then d.Enabled = false self.tags[d] = true end
			end
		end
	end
	for _, p in ipairs(self.cloth.Parent and self.cloth.Parent:GetDescendants() or {}) do
		if p:IsA("BasePart") and (p.Parent.Name == "Lampara" or p.Name == "Diamante" and self.cloth.CFrame:PointToObjectSpace(p.CFrame.Position).Z < 0) then
			p.LocalTransparencyModifier = 1
			table.insert(self.lamp, p)
		end
	end
end
function Screen:open(cloth)
	if self.on then self:close() end
	local cam = Workspace.CurrentCamera
	self.on, self.cloth, self.mine = true, cloth, false
	self.gui.Enabled = true
	hideOthers(self)
	self.from, self.fromFov, self.t = cam.CFrame, cam.FieldOfView, 0
	cam.CameraType = Enum.CameraType.Scriptable
	self:fit()
	self:rest("")
end
function Screen:close()
	if not self.on then return end
	self:rest("")
	self.on = false
	self.gui.Enabled = false
	self.parts.shoutLabel.Visible = false
	for g in pairs(self.hidden) do if g.Parent then g.Enabled = true end end
	for d in pairs(self.tags) do if d.Parent then d.Enabled = true end end
	for _, p in ipairs(self.lamp) do p.LocalTransparencyModifier = 0 end
	self.hidden, self.tags, self.lamp = {}, {}, {}
	local hud = player.PlayerGui:FindFirstChild("StreamHUD")
	if hud then hud:SetAttribute("Piso", nil) hud:SetAttribute("MarcaEn", nil) end
	-- (something with wheels already has the camera if one got on it)
	if not W.seated() then
		local cam = Workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = self.fromFov or 70
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then cam.CameraSubject = hum end
	end
	self.cloth = nil
end
-- the buttons away (a window comes over the table: how it ended), the view stays
function Screen:veil(on) self.gui.Enabled = self.on and not on end

---------------------------------------------------------------------
-- What is said
---------------------------------------------------------------------
function Screen:score(mine, theirs, name, myTurn)
	self.me.Text = "TÚ  " .. mine
	self.other.Text = name .. "  " .. theirs
	self.me.BackgroundColor3 = myTurn and W.GREEN or W.CARD
	self.other.BackgroundColor3 = myTurn == false and rgb(200, 90, 40) or W.CARD
end
function Screen:status(t, color) self.state.Text, self.state.TextColor3 = t, color or W.WHITE end
function Screen:shout(t, color, seconds)
	local l = self.parts.shoutLabel
	l.Text, l.TextColor3, l.TextTransparency, l.TextStrokeTransparency, l.Visible = t, color or GOLD, 0, 0.2, true
	self.shoutTill = os.clock() + (seconds or 1.6)
end

---------------------------------------------------------------------
-- My turn, and not
---------------------------------------------------------------------
function Screen:turn(balls, line)
	self.balls, self.reach, self.mine = balls, line, true
	self.power, self.pull, self.hand, self.nudge = 0, nil, nil, nil
	-- at the nearest ball, for a start
	local w, near, far = balls[Pool.WHITE], nil, 1e9
	for i = 1, Pool.WHITE - 1 do
		local b = balls[i]
		if b then
			local d = (b[1] - w[1]) ^ 2 + (b[2] - w[2]) ^ 2
			if d < far then near, far = b, d end
		end
	end
	if near then self.angle = math.atan2(near[2] - w[2], near[1] - w[1]) end
	self.parts.foot.Visible = true
	self.guide.Parent = Workspace
	self:draw()
end
function Screen:rest(t)
	self.mine, self.pull, self.hand, self.nudge = false, nil, nil, nil
	self.parts.foot.Visible = false
	self.guide.Parent = nil
	self.stick:hide()
	if t then self:status(t, GREY) end
end

-- a line on the cloth from x, y that way
local function lay(self, p, x, y, dx, dy, long)
	p.LocalTransparencyModifier = long > 0.03 and 0 or 1
	long = math.max(long, 0.03)
	p.Size = Vector3.new(long, 0.02, 0.045)
	p.CFrame = self.cloth.CFrame * CFrame.new(x + dx * long / 2, self.cloth.Size.Y / 2 + 0.03, y + dy * long / 2) * CFrame.Angles(0, -math.atan2(dy, dx), 0)
end
function Screen:draw()
	local w = self.balls[Pool.WHITE]
	local a = Pool.aim(self.balls, self.angle)
	self.aim = a
	local dx, dy = math.cos(self.angle), math.sin(self.angle)
	lay(self, self.line, w[1] + dx * Pool.R, w[2] + dy * Pool.R, dx, dy, math.max(0, a.far - Pool.R * 2))
	self.ghost.CFrame = self.cloth.CFrame * CFrame.new(a.x, self.cloth.Size.Y / 2 + Pool.R, a.y)
	if a.ball then
		local b = self.balls[a.ball]
		-- (a ball that is only brushed does not go far: neither does its line)
		local long = math.min(self.reach * (0.25 + 0.75 * a.full), Pool.open(self.balls, a.ball, b[1], b[2], a.ox, a.oy))
		lay(self, self.goes, b[1] + a.ox * Pool.R, b[2] + a.oy * Pool.R, a.ox, a.oy, long)
		lay(self, self.white, a.x, a.y, a.wx, a.wy, math.min(self.reach, 2.4) * 0.5 * math.sqrt(math.max(0, 1 - a.full * a.full)))
	else
		lay(self, self.goes, 0, 0, 1, 0, 0)
		lay(self, self.white, 0, 0, 1, 0, 0)
	end
	self.stick:set(self.cloth, w[1], w[2], self.angle, Screen.REST + Screen.PULL * self.power)
	local p = self.parts
	p.fill.Size = UDim2.fromScale(self.power, 1)
	p.fill.BackgroundColor3 = self.power < 0.5 and W.GREEN:Lerp(W.AMBER, self.power * 2) or W.AMBER:Lerp(W.RED, self.power * 2 - 1)
	p.word.Text = self.pull and (self.power < 0.04 and "JALA →" or "FUERZA " .. math.floor(self.power * 100 + 0.5) .. "%") or "JALA Y SUELTA →"
end

---------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------
local function ended(input) return input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel end
local function where(self, input) return input.UserInputType == Enum.UserInputType.Touch and input.Position or self.mouse or input.Position end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
function Screen:update(dt)
	if not self.on then return end
	-- the camera: over the table in half a second
	local cam = Workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
	self.t = math.min(1, self.t + dt / 0.55)
	local e = self.t * self.t * (3 - 2 * self.t)
	cam.CFrame = e < 1 and self.from:Lerp(self.view, e) or self.view
	cam.FieldOfView = self.fromFov + (self.fov - self.fromFov) * e
	local l = self.parts.shoutLabel
	if l.Visible then
		local left = self.shoutTill - os.clock()
		if left <= 0 then l.Visible = false elseif left < 0.4 then l.TextTransparency, l.TextStrokeTransparency = 1 - left / 0.4, 1 - left / 0.4 * 0.8 end
	end
	if not self.mine then return end

	local hand, pull, nudge = self.hand, self.pull, self.nudge
	if hand then
		local p = where(self, hand.input)
		if not hand.moved and (math.abs(p.X - hand.x) > 5 or math.abs(p.Y - hand.y) > 5) then hand.moved = true end
		-- dragging turns it with the finger, wherever that is; a tap points it there
		if hand.moved then self.angle = hand.angle + wrap(self:bearing(p) - hand.from) end
		if ended(hand.input) then
			if not hand.moved then self.angle = hand.from end
			self.hand = nil
		end
	end
	if nudge then
		if ended(nudge.input) then self.nudge = nil else
			nudge.t += dt
			if nudge.t > 0.3 then self.angle += nudge.way * math.rad(math.min(14, 2 + (nudge.t - 0.3) * 8)) * dt end
		end
	end
	if pull then
		local p = where(self, pull.input)
		self.power = math.clamp((p.X - pull.x) / (self.parts.bar.AbsoluteSize.X * 0.72), 0, 1)
		if ended(pull.input) then
			self.pull = nil
			local power = self.power
			if power >= 0.04 and pull.input.UserInputState == Enum.UserInputState.End then
				local angle = self.angle
				self.mine = false
				self.guide.Parent = nil
				self.parts.foot.Visible = false
				self.onShoot(angle, power)
				return
			end
			self.power = 0
		end
	end
	self:draw()
end

return Screen
