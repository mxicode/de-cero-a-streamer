-- LLUVIA DE TACOS: move the plate with the finger, catch the food, let the shoes fall
local Kit = require(script.Parent:WaitForChild("Kit"))
local rgb = Color3.fromRGB
local G = { how = "Mueve el plato con el dedo. Atrapa la comida, ¡los zapatos no!", icon = "🌮" }
local FLOOR, HALF = 368, 68
local FOOD = { "🌮", "🌮", "🌮", "🌯", "🍗" }

function G.new(g)
	local self = { score = 0, right = Kit.lives(3), lives = 3, t = 0, x = g.W / 2, want = g.W / 2, row = 0 }
	local c = g.canvas
	c.BackgroundColor3 = Kit.WHITE
	Kit.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(58, 44, 120), rgb(214, 96, 96)) }, c) -- (the sky in the evening)
	for i = 0, 7 do Kit.box(c, "Papel", 46 + i * 92, 12, 78, 24, ({ rgb(236, 64, 90), rgb(255, 190, 40), rgb(60, 200, 130), rgb(70, 160, 240) })[i % 4 + 1], 4, 1) end
	Kit.box(c, "Mesa", g.W / 2, g.H - 12, g.W, 24, rgb(120, 72, 40), nil, 1)
	local plate = Kit.make("Frame", { Name = "Plato", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(HALF * 2, 24), BackgroundTransparency = 1, ZIndex = 4 }, c)
	Kit.box(plate, "Orilla", HALF, 10, HALF * 2, 20, rgb(250, 250, 250), 10, 4)
	Kit.box(plate, "Fondo", HALF, 8, HALF * 1.5, 7, rgb(120, 180, 235), 4, 4)
	Kit.at(plate, self.x, FLOOR)
	local items, nextOne, lastX, left, shoe = {}, 0.5, g.W / 2, 0, nil

	function self.press(_, px) self.want = px end
	self.move = self.press
	function self.key(_, name, down) left = down == false and 0 or (name == "Left" or name == "A") and -1 or ((name == "Right" or name == "D") and 1 or 0) end
	function self.update(_, dt)
		self.t += dt
		self.want = math.clamp(self.want + left * 620 * dt, HALF, g.W - HALF)
		self.x += (self.want - self.x) * math.min(1, dt * 22)
		Kit.at(plate, self.x, FLOOR)
		nextOne -= dt
		if nextOne <= 0 then
			nextOne = math.max(0.24, 0.95 - self.t * 0.012) * (0.85 + math.random() * 0.3)
			local kind = "food"
			if self.t > 6 and math.random() < 0.18 then kind = "shoe" elseif math.random() < 0.06 then kind = "star" end
			-- never further than the plate can go in that time, and a shoe never where one has to be for the food
			local x
			for _ = 1, 20 do
				x = math.clamp(lastX + (math.random() * 2 - 1) * 330, 44, g.W - 44)
				if kind == "shoe" then
					x = 44 + math.random() * (g.W - 88)
					if math.abs(x - lastX) > 190 then break end
				elseif not shoe or self.t - shoe.t > 1.6 or math.abs(x - shoe.x) > 190 then break end
			end
			if kind == "shoe" then shoe = { x = x, t = self.t } else lastX = x end
			table.insert(items, { kind = kind, x = x, y = -30, v = math.min(175 + self.t * 5.5, 900), turn = math.random(-90, 90),
				gui = Kit.icon(c, kind, kind == "shoe" and "👟" or (kind == "star" and "⭐" or FOOD[math.random(1, #FOOD)]), x, -30, 50, 3) })
		end
		for i = #items, 1, -1 do
			local o = items[i]
			o.y += o.v * dt
			Kit.at(o.gui, o.x, o.y)
			o.gui.Rotation = o.turn * math.sin(o.y / 70) * 0.3
			local caught = o.y > FLOOR - 26 and o.y < FLOOR + 14 and math.abs(o.x - self.x) < HALF + 14
			local lost = false
			if caught and o.kind == "shoe" then
				lost = true
				g:pop("¡GUÁCALA!", o.x, FLOOR - 60, Kit.RED)
			elseif caught then
				self.row += 1
				local points = o.kind == "star" and 15 or 5
				if self.row % 10 == 0 then
					points += 10
					g:pop("¡" .. self.row .. " SEGUIDOS! +10", g.W / 2, 150, Kit.GOLD, 34)
					g:cheer("juego", 2)
				end
				self.score += points
				g:pop("+" .. points, o.x, FLOOR - 50, o.kind == "star" and Kit.GOLD or Kit.WHITE)
				g:beep(o.kind == "star" and 1.8 or 1.2)
			elseif o.y > g.H + 20 and o.kind == "food" then
				lost = true
				g:pop("¡Se cayó!", o.x, FLOOR - 40, Kit.RED)
			end
			if lost then
				self.lives -= 1
				self.row = 0
				self.right = Kit.lives(self.lives)
				g:beep(0.5)
				g:cheer("juegomal", 1)
			end
			if caught or o.y > g.H + 20 then
				o.gui:Destroy()
				table.remove(items, i)
			end
			if self.lives <= 0 then return true end
		end
		return false
	end
	self.debug = { items = items, FLOOR = FLOOR }
	return self
end
return G
