-- ALITAS DEL DIABLO: 45 seconds of the hottest wings. Every bite burns more; before the thermometer is full one has to drink
local Kit = require(script.Parent:WaitForChild("Kit"))
local rgb = Color3.fromRGB
local G = { how = "Toca la alita para morder. ¡Toma antes de enchilarte!", icon = "🔥" }
local TIME, BITES = 45, 5
local FACES = { { 0, "😋" }, { 30, "😅" }, { 52, "😰" }, { 70, "😭" }, { 86, "🔥" } }

function G.new(g)
	local W, H = g.W, g.H
	local self = { score = 0, right = TIME .. " s", t = 0, heat = 12, wings = 0, bites = 0 }
	local c = g.canvas
	c.BackgroundColor3 = rgb(70, 18, 14)
	local glow = Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 190, 120), rgb(255, 90, 60)) }, c)
	local face = Kit.icon(c, "Cara", "😋", 104, 130, 110, 3)
	-- the thermometer
	Kit.box(c, "Termometro", 104, 300, 168, 34, rgb(30, 10, 10), 17, 3)
	local hot = Kit.make("Frame", { Name = "Picor", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(24, 300), Size = UDim2.fromOffset(10, 26), BackgroundColor3 = Kit.GREEN, BorderSizePixel = 0, ZIndex = 4 }, c)
	Kit.make("UICorner", { CornerRadius = UDim.new(0, 13) }, hot)
	Kit.text(c, "Letrero", "PICOR", 104, 340, 160, 28, 20, Kit.WHITE, 3)
	-- the wing on its plate
	Kit.box(c, "Plato", 372, 236, 292, 262, rgb(246, 244, 238), 131, 1)
	Kit.box(c, "Fondo", 372, 236, 236, 208, rgb(228, 224, 214), 104, 2)
	local wing = Kit.icon(c, "Alita", "🍗", 372, 228, 170, 3)
	local wingScale = wing:FindFirstChildOfClass("UIScale")
	local level = Kit.text(c, "Nivel", "ALITA 1", 372, 392, 280, 30, 22, Kit.GOLD, 4)
	-- the drink
	local drink = Kit.box(c, "Toma", 632, 236, 176, 236, rgb(30, 120, 220), 26, 2)
	Kit.icon(drink, "Vaso", "🥤", 88, 92, 100, 3)
	Kit.text(drink, "Texto", "¡TOMA!", 88, 196, 160, 40, 30, Kit.WHITE, 3)
	local drinking, shake = 0, 0

	local function bite()
		if drinking > 0 then return end
		self.bites += 1
		self.heat += 6.4 + self.wings * 0.34
		shake = 0.12
		g:pop("¡ÑAM!", 372 + math.random(-70, 70), 130 + math.random(-20, 20), Kit.WHITE, 26)
		g:beep(0.9 + self.bites * 0.08)
		if self.bites >= BITES then
			self.bites = 0
			self.wings += 1
			self.score = self.wings * 10
			g:pop("+10", 372, 90, Kit.GOLD, 40)
			level.Text = "ALITA " .. self.wings + 1
			if self.wings % 4 == 0 then g:cheer("picante", 2) end
		end
	end
	local function sip()
		if drinking > 0 then return end
		drinking = 0.85
		g:beep(1.5)
	end
	function self.press(_, x, y) if x > 536 then sip() elseif x > 200 or y > 380 then bite() end end
	function self.key(_, name, down)
		if down == false then return end
		if name == "Space" or name == "E" then bite() elseif name == "D" or name == "Right" or name == "Q" then sip() end
	end
	function self.update(_, dt)
		self.t += dt
		self.right = math.max(0, math.ceil(TIME - self.t)) .. " s"
		self.heat = math.max(0, self.heat - dt * 6)
		if drinking > 0 then
			drinking -= dt
			self.heat = math.max(0, self.heat - dt * 48)
		end
		shake = math.max(0, shake - dt)
		drink.BackgroundColor3 = drinking > 0 and rgb(110, 190, 255) or (self.heat > 68 and math.floor(self.t * 6) % 2 == 0 and rgb(255, 196, 40) or rgb(30, 120, 220))
		wingScale.Scale = 170 / 90 * (1 - self.bites * 0.12) * (shake > 0 and 0.94 or 1)
		wing.Rotation = shake > 0 and math.random(-9, 9) or 0
		local h = math.clamp(self.heat / 100, 0, 1)
		hot.Size = UDim2.fromOffset(math.max(26, 160 * h), 26)
		hot.BackgroundColor3 = h < 0.5 and rgb(70, 214, 120):Lerp(rgb(255, 200, 50), h * 2) or rgb(255, 200, 50):Lerp(rgb(255, 40, 30), h * 2 - 1)
		glow.Offset = Vector2.new(0, 0.5 - h)
		local now = "😋"
		for _, f in ipairs(FACES) do if self.heat >= f[1] then now = f[2] end end
		face.Text = drinking > 0 and "😌" or now
		face.Rotation = h > 0.7 and math.sin(self.t * 40) * 6 or 0
		if self.heat >= 100 then
			self.burnt = true
			g:pop("¡TE ENCHILASTE!", W / 2, H / 2 - 30, Kit.GOLD, 54)
			g:beep(0.4)
			g:cheer("picante", 4)
			return true
		end
		return self.t >= TIME
	end
	return self
end
return G
