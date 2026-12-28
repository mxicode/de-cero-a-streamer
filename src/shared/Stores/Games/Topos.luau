-- ¡PÉGALE AL TOPO!: eight holes, 45 seconds. The one with the golden helmet pays three times as much, the little dog is a friend
local Kit = require(script.Parent:WaitForChild("Kit"))
local rgb = Color3.fromRGB
local G = { how = "¡Dale a los topos! Al perrito NO", icon = "🔨" }
local TIME, UP = 45, 118

local function mole(parent)
	local m = Kit.make("Frame", { Name = "Topo", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(112, UP + 20), BackgroundTransparency = 1, ZIndex = 3 }, parent)
	Kit.box(m, "Cuerpo", 56, 86, 92, 120, rgb(122, 84, 58), 44, 3)
	Kit.box(m, "Panza", 56, 116, 58, 80, rgb(176, 134, 100), 28, 3)
	for _, x in ipairs({ 38, 74 }) do
		Kit.box(m, "Ojo", x, 58, 20, 22, Kit.WHITE, 10, 4)
		Kit.box(m, "Pupila", x + 1, 61, 9, 11, rgb(20, 16, 16), 5, 4)
	end
	Kit.box(m, "Hocico", 56, 82, 44, 26, rgb(206, 166, 132), 13, 4)
	Kit.box(m, "Nariz", 56, 74, 20, 14, rgb(240, 110, 140), 7, 5)
	Kit.box(m, "Dientes", 56, 97, 16, 13, Kit.WHITE, 3, 4)
	local helmet = Kit.box(m, "Casco", 56, 32, 84, 30, rgb(255, 196, 40), 14, 4)
	Kit.box(m, "Visera", 56, 44, 96, 9, rgb(230, 160, 20), 4, 4)
	return m, helmet
end

function G.new(g)
	local self = { score = 0, right = TIME .. " s", t = 0, hits = 0 }
	local c = g.canvas
	c.BackgroundColor3 = rgb(88, 168, 72)
	for i = 0, 5 do if i % 2 == 0 then Kit.box(c, "Pasto", 62 + i * 123, g.H / 2, 123, g.H, rgb(80, 156, 66), nil, 1) end end
	local holes = {}
	for row = 0, 1 do
		for col = 0, 3 do
			local x, y = 92 + col * 184, 172 + row * 194
			Kit.box(c, "Tierra", x, y + 4, 156, 54, rgb(134, 92, 58), 27, 1)
			Kit.box(c, "Hoyo", x, y, 128, 36, rgb(36, 22, 16), 18, 2)
			local clip = Kit.make("Frame", { Name = "Ventana", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, y + 6), Size = UDim2.fromOffset(140, UP + 14), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 }, c)
			local m, helmet = mole(clip)
			local dog = Kit.icon(clip, "Perrito", "🐶", 70, 200, 88, 3)
			Kit.box(c, "Borde", x, y + 20, 140, 18, rgb(150, 106, 68), 9, 5)
			table.insert(holes, { x = x, y = y, clip = clip, mole = m, helmet = helmet, dog = dog, up = 0, state = "empty", left = 0 })
			m.Position = UDim2.fromOffset(70, UP + 30)
		end
	end
	local nextOne, last = 0.4, 0

	local function hit(h)
		if h.state ~= "up" or h.up < 0.25 then return end
		h.state, h.left = "hit", 0.28
		if h.kind == "dog" then
			self.score = math.max(0, self.score - 10)
			g:pop("¡NO! -10", h.x, h.y - 90, Kit.RED, 32)
			g:beep(0.45)
			g:cheer("juegomal", 2)
		else
			local points = h.kind == "gold" and 15 or 5
			self.score += points
			self.hits += 1
			g:pop("💥", h.x, h.y - 66, Kit.WHITE, 62)
			g:pop("+" .. points, h.x + 44, h.y - 110, h.kind == "gold" and Kit.GOLD or Kit.WHITE, 30)
			g:beep(h.kind == "gold" and 1.8 or 1.1)
			if self.hits % 15 == 0 then g:cheer("juego", 2) end
		end
	end
	function self.press(_, px, py)
		local best, near
		for _, h in ipairs(holes) do
			local dx, dy = math.abs(px - h.x), math.abs(py - (h.y - 52))
			if dx < 88 and dy < 90 and h.state == "up" and (not near or dx + dy < near) then best, near = h, dx + dy end
		end
		if best then hit(best) end
	end
	function self.key(_, name, down)
		local n = ({ One = 1, Two = 2, Three = 3, Four = 4, Five = 5, Six = 6, Seven = 7, Eight = 8 })[name]
		if down ~= false and n and holes[n] then hit(holes[n]) end
	end
	function self.update(_, dt)
		self.t += dt
		self.right = math.max(0, math.ceil(TIME - self.t)) .. " s"
		if self.t >= TIME then return true end
		nextOne -= dt
		if nextOne <= 0 then
			nextOne = math.max(0.34, 0.8 - self.t * 0.011) * (0.8 + math.random() * 0.4)
			local free = {}
			for i, h in ipairs(holes) do if h.state == "empty" and i ~= last then table.insert(free, i) end end
			if #free > 3 then
				local i = free[math.random(1, #free)]
				local h, r = holes[i], math.random()
				last = i
				h.kind = r < 0.1 and "gold" or (r < 0.24 and self.t > 5 and "dog" or "mole")
				h.state, h.left = "up", math.max(0.62, 1.2 - self.t * 0.013)
				h.helmet.BackgroundColor3 = h.kind == "gold" and rgb(255, 224, 90) or rgb(226, 70, 60)
				h.mole.Visera.BackgroundColor3 = h.kind == "gold" and rgb(236, 180, 30) or rgb(180, 44, 40)
				h.mole.Visible, h.dog.Visible = h.kind ~= "dog", h.kind == "dog"
			end
		end
		for _, h in ipairs(holes) do
			if h.state ~= "empty" then
				h.left -= dt
				local goal = h.state == "up" and h.left > 0 and 1 or 0
				h.up += math.clamp(goal - h.up, -dt * 8, dt * 8)
				if h.left <= 0 and h.up <= 0 then h.state = "empty" end
				local y = (1 - h.up) * (UP + 24) + 8
				if h.kind == "dog" then Kit.at(h.dog, 70, y + 62) else h.mole.Position = UDim2.fromOffset(70, y + (h.state == "hit" and 14 or 0)) end
			end
		end
		return false
	end
	self.debug = { holes = holes }
	return self
end
return G
