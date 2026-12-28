-- PREPÁRALO TÚ: the glasses of Michelabs. The order says what goes in and in which order; a wrong one costs two seconds
local Kit = require(script.Parent:WaitForChild("Kit"))
local rgb = Color3.fromRGB
local G = { how = "Pon los ingredientes en el orden del pedido", icon = "🍅" }
local TIME = 60
-- color, how high the layer in the glass is
local SHELF = {
	{ id = "limon", icon = "🍋", name = "LIMÓN", color = rgb(206, 226, 70), high = 0.5 }, { id = "chile", icon = "🌶️", name = "CHILITO", color = rgb(204, 40, 24), high = 0.4 },
	{ id = "clamato", icon = "🍅", name = "CLAMATO", color = rgb(214, 70, 40), high = 1.5 }, { id = "hielo", name = "HIELO", color = rgb(140, 196, 236), high = 0.8 },
	{ id = "mango", name = "MANGO", color = rgb(255, 176, 40), high = 1.5 }, { id = "pepino", icon = "🥒", name = "PEPINO", color = rgb(110, 180, 80), high = 0.6 },
	{ id = "camaron", icon = "🦐", name = "CAMARÓN", color = rgb(250, 150, 120), high = 0.6 }, { id = "salsa", icon = "🥄", name = "SALSA", color = rgb(110, 50, 30), high = 0.4 },
}
local ORDERS = {
	{ "EL CLÁSICO", "hielo", "limon", "clamato", "chile" }, { "LA MANGONADA", "hielo", "mango", "chile", "limon" }, { "EL VERDE", "hielo", "pepino", "limon", "salsa" },
	{ "EL MARINERO", "hielo", "limon", "clamato", "camaron", "chile" }, { "EL TROPICAL", "chile", "hielo", "mango", "pepino", "limon" }, { "EL DOBLE", "limon", "hielo", "clamato", "hielo", "salsa" },
	{ "EL COMPLETO", "chile", "hielo", "limon", "salsa", "clamato", "camaron" }, { "EL MICHELABS", "limon", "chile", "hielo", "clamato", "pepino", "camaron" },
}
local WHERE = {}
for i, s in ipairs(SHELF) do WHERE[s.id] = i end

function G.new(g)
	local W, H = g.W, g.H
	local self = { score = 0, right = TIME .. " s", t = 0, left = TIME, glasses = 0 }
	local c = g.canvas
	c.BackgroundColor3 = rgb(40, 30, 30)
	Kit.box(c, "Barra", W / 2, H - 14, W, 28, rgb(120, 72, 40), nil, 1)
	-- an ingredient, drawn: its picture letter, or a mango and ice cubes made here (older phones have no letters for them)
	local function picture(parent, s, x, y, size, z)
		if s.icon then return Kit.icon(parent, "Dibujo", s.icon, x, y, size, z) end
		local f = Kit.make("Frame", { Name = "Dibujo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z }, parent)
		if s.id == "mango" then
			local body = Kit.box(f, "Mango", size * 0.5, size * 0.54, size * 0.92, size * 0.68, rgb(255, 178, 36), math.floor(size * 0.34), z)
			body.Rotation = -24
			Kit.box(body, "Rubor", size * 0.68, size * 0.24, size * 0.36, size * 0.34, rgb(240, 96, 44), math.floor(size * 0.17), z).BackgroundTransparency = 0.35
			Kit.box(body, "Brillo", size * 0.26, size * 0.2, size * 0.22, size * 0.12, rgb(255, 232, 150), math.floor(size * 0.06), z)
			Kit.box(f, "Hoja", size * 0.8, size * 0.16, size * 0.34, size * 0.15, rgb(70, 160, 60), math.floor(size * 0.07), z).Rotation = 24
			return f
		end
		for _, p in ipairs({ { 0.3, 0.64, -12 }, { 0.7, 0.68, 9 }, { 0.5, 0.28, 4 } }) do
			local cube = Kit.box(f, "Hielo", p[1] * size, p[2] * size, size * 0.42, size * 0.42, rgb(222, 242, 253), math.floor(size * 0.08), z)
			cube.Rotation = p[3]
			Kit.box(cube, "Brillo", size * 0.13, size * 0.13, size * 0.12, size * 0.12, Kit.WHITE, math.floor(size * 0.04), z)
		end
		return f
	end
	-- the glass
	local GX, FLOOR, WIDE, TALL = 118, H - 30, 150, 230
	Kit.box(c, "Vaso", GX, FLOOR - TALL / 2, WIDE + 12, TALL + 12, rgb(226, 238, 246), 16, 2).BackgroundTransparency = 0.7
	local inside = Kit.make("Frame", { Name = "Adentro", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(GX, FLOOR), Size = UDim2.fromOffset(WIDE, TALL), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 }, c)
	-- the order
	local title = Kit.text(c, "Pedido", "", W / 2 + 60, 30, 420, 34, 26, Kit.GOLD, 4)
	local strip = Kit.make("Frame", { Name = "Receta", Position = UDim2.fromOffset(0, 50), Size = UDim2.fromOffset(W, 66), BackgroundTransparency = 1 }, c)
	-- the shelf: four by two
	local buttons = {}
	for i, s in ipairs(SHELF) do
		local x, y = 290 + ((i - 1) % 4) * 124, 182 + math.floor((i - 1) / 4) * 134
		local b = Kit.box(c, s.id, x, y, 114, 124, s.color:Lerp(rgb(24, 24, 30), 0.55), 16, 2)
		picture(b, s, 57, 50, 62, 3)
		Kit.text(b, "Nombre", s.name, 57, 104, 112, 24, 17, Kit.WHITE, 3)
		buttons[i] = { x = x, y = y, gui = b, color = b.BackgroundColor3, lit = 0 }
	end
	local order, at, high, since, marks, unit = nil, 1, 0, 0, {}, 1
	local function take()
		local most = self.glasses < 2 and 3 or (self.glasses < 5 and 6 or #ORDERS)
		local pick
		repeat pick = ORDERS[math.random(self.glasses < 5 and 1 or 4, most)] until pick ~= order
		order, at, high, since, marks = pick, 1, 0, 0, {}
		title.Text = order[1]
		for _, o in ipairs(strip:GetChildren()) do o:Destroy() end
		for _, o in ipairs(inside:GetChildren()) do o:Destroy() end
		local n, sum = #order - 1, 0
		for i = 1, n do
			local s = SHELF[WHERE[order[i + 1]]]
			sum += s.high
			local x = W / 2 + 60 + (i - (n + 1) / 2) * 72
			local ground = Kit.box(strip, "Paso" .. i, x, 33, 62, 62, rgb(70, 60, 60), 14, 3)
			picture(ground, s, 31, 31, 42, 4)
			marks[i] = ground
		end
		unit = TALL * 0.96 / sum
	end
	take()

	local function put(i)
		local b, s = buttons[i], SHELF[i]
		b.lit = 0.16
		if order[at + 1] ~= s.id then
			self.left -= 2
			g:pop("-2 s", b.x, b.y - 40, Kit.RED, 34)
			g:beep(0.5)
			return
		end
		local tall = s.high * unit
		local layer = Kit.make("Frame", { Name = "Capa", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(0, TALL - high), Size = UDim2.fromOffset(WIDE, tall + 1), BackgroundColor3 = s.color, BorderSizePixel = 0, ZIndex = 3 }, inside)
		if tall > 34 then for k = 1, 3 do picture(layer, s, WIDE * (k * 0.27 - 0.04), tall / 2, 30, 4) end end
		high += tall
		marks[at].BackgroundColor3 = rgb(40, 170, 90)
		at += 1
		g:beep(1 + at * 0.1)
		if at > #order - 1 then
			local quick = math.max(0, 10 - math.floor(since * 1.2))
			self.glasses += 1
			self.score += 20 + quick
			g:pop("¡SALE! +" .. 20 + quick, GX + 20, 90, Kit.GOLD, 34)
			g:beep(1.8)
			if self.glasses % 3 == 0 then g:cheer("juego", 2) end
			take()
		end
	end
	function self.press(_, x, y)
		for i, b in ipairs(buttons) do if math.abs(x - b.x) <= 61 and math.abs(y - b.y) <= 66 then put(i) return end end
	end
	function self.key(_, name, down)
		local n = ({ One = 1, Two = 2, Three = 3, Four = 4, Five = 5, Six = 6, Seven = 7, Eight = 8 })[name]
		if n and down ~= false then put(n) end
	end
	function self.update(_, dt)
		self.t += dt
		self.left -= dt
		since += dt
		self.right = math.max(0, math.ceil(self.left)) .. " s"
		for _, b in ipairs(buttons) do
			b.lit = math.max(0, b.lit - dt)
			b.gui.BackgroundColor3 = b.lit > 0 and Kit.WHITE:Lerp(b.color, 0.45) or b.color
		end
		return self.left <= 0
	end
	self.debug = { want = function() return buttons[WHERE[order[at + 1]]] end, buttons = buttons }
	return self
end
return G
