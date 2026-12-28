-- TRAFICAZO: the truck in the traffic of the boulevard. Tap above it or below it to change lanes, tacos on the way are points
local Kit = require(script.Parent:WaitForChild("Kit"))
local rgb = Color3.fromRGB
local G = { how = "Toca ARRIBA o ABAJO de tu troca para cambiar de carril", icon = "🚗" }
local LANES, TOP, HIGH = 4, 26, 92
local PACE = { 0.92, 0.8, 0.72, 0.84 } -- how fast the cars of each lane come closer (1 = as fast as the road)
local PX = 128 -- where the truck is
local COLORS = { rgb(70, 130, 220), rgb(220, 70, 70), rgb(236, 236, 240), rgb(60, 170, 110), rgb(150, 90, 200), rgb(60, 64, 74) }
local function laneY(i) return TOP + HIGH * (i - 0.5) end

function G.new(g)
	local self = { score = 0, right = Kit.lives(3), lives = 3, t = 0, speed = 300, lane = 2 }
	local c = g.canvas
	c.BackgroundColor3 = rgb(62, 66, 74)
	Kit.box(c, "Banqueta", g.W / 2, TOP / 2 - 2, g.W, TOP - 4, rgb(150, 146, 138), nil, 1)
	Kit.box(c, "Banqueta", g.W / 2, g.H - (g.H - TOP - LANES * HIGH) / 2 + 2, g.W, g.H - TOP - LANES * HIGH - 4, rgb(150, 146, 138), nil, 1)
	local lines = Kit.make("Frame", { Name = "Rayas", Size = UDim2.fromOffset(g.W + 200, g.H), BackgroundTransparency = 1 }, c)
	for i = 1, LANES - 1 do for n = 0, 9 do Kit.box(lines, "Raya", n * 100 + 30, TOP + HIGH * i, 50, 5, i == 2 and rgb(255, 206, 60) or rgb(214, 216, 220), 2, 1) end end
	local truck = Kit.car(c, "Troca", rgb(235, 110, 30), "troca", 4)
	local y = laneY(self.lane)
	Kit.at(truck, PX, y)
	local cars, tacos, spare = {}, {}, {}
	local nextCar, nextTaco, safe, road = 0.6, 1.4, 0, 0

	local function spawnCar()
		local free = {}
		for i = 1, LANES do
			-- when it would get here, and which other lanes are closed at that moment: one always has to be open
			local at, closed, ok = (g.W + 70 - PX) / (self.speed * PACE[i]), {}, true
			for _, o in ipairs(cars) do
				if o.lane == i then if o.x > g.W - 90 then ok = false end
				elseif math.abs((o.x - PX) / (self.speed * PACE[o.lane]) - at) < (self.t < 20 and 0.62 or 0.46) then closed[o.lane] = true end
			end
			local n = 0
			for _ in pairs(closed) do n += 1 end
			if ok and n <= (self.t < 15 and 1 or 2) then table.insert(free, i) end
		end
		if #free == 0 then return end
		local lane = free[math.random(1, #free)]
		local kind = ({ "carro", "carro", "van", "taxi" })[math.random(1, 4)]
		local o = table.remove(spare)
		if not o then
			o = { gui = Kit.car(c, "Carro", kind == "taxi" and rgb(255, 204, 40) or COLORS[math.random(1, #COLORS)], kind, 3) }
			o.half = o.gui.Size.X.Offset / 2
		end
		o.lane, o.x, o.y, o.spin = lane, g.W + 70, laneY(lane), nil
		o.gui.Rotation, o.gui.Visible = 0, true
		table.insert(cars, o)
	end
	local function drop(list, i, o)
		o.gui.Visible = false
		table.remove(list, i)
		if list == cars then table.insert(spare, 1, o) else o.gui:Destroy() end
	end

	function self.press(_, _, py) self:key(py < y and "Up" or "Down") end
	function self.key(_, name, down)
		if down == false then return end
		if name == "Up" or name == "W" then self.lane = math.max(1, self.lane - 1) elseif name == "Down" or name == "S" then self.lane = math.min(LANES, self.lane + 1) end
	end
	function self.update(_, dt)
		self.t += dt
		self.speed = math.min(300 + self.t * 7, 660)
		local v = self.speed * (safe > 0.8 and 0.55 or 1)
		self.exact = (self.exact or 0) + v * dt / 100
		self.score = math.floor(self.exact)
		road = (road + v * dt) % 100
		lines.Position = UDim2.fromOffset(-road, 0)
		y += (laneY(self.lane) - y) * math.min(1, dt * 15)
		safe = math.max(0, safe - dt)
		Kit.at(truck, PX, y)
		truck.Rotation = math.clamp((laneY(self.lane) - y) * 0.16, -9, 9)
		truck.Visible = safe <= 0 or math.floor(safe * 9) % 2 == 0

		nextCar -= dt
		if nextCar <= 0 then
			nextCar = math.max(0.4, 1.05 - self.t * 0.012) * (0.8 + math.random() * 0.4)
			spawnCar()
		end
		nextTaco -= dt
		if nextTaco <= 0 then
			nextTaco = 1.3 + math.random() * 0.8
			local lane = math.random(1, LANES)
			table.insert(tacos, { gui = Kit.icon(c, "Taco", "🌮", g.W + 40, laneY(lane), 40, 2), x = g.W + 40, y = laneY(lane) })
		end
		for i = #cars, 1, -1 do
			local o = cars[i]
			o.x -= v * PACE[o.lane] * dt
			if o.spin then -- hit: it slides away
				o.spin += dt
				o.x += v * 1.5 * dt
				o.y += o.push * dt
				o.gui.Rotation = o.spin * 420
			elseif safe <= 0 and math.abs(o.x - PX) < o.half + 48 and math.abs(o.y - y) < 40 then
				self.lives -= 1
				self.right = Kit.lives(self.lives)
				o.spin, o.push = 0, o.y >= y and 260 or -260
				safe = 1.8
				g:pop("💥", (o.x + PX) / 2, y, Kit.WHITE, 60)
				g:beep(0.5)
				g:cheer("juegomal", 2)
				if self.lives <= 0 then return true end
			end
			Kit.at(o.gui, o.x, o.y)
			if o.x < -80 or o.x > g.W + 200 or o.y < -60 or o.y > g.H + 60 then drop(cars, i, o) end
		end
		for i = #tacos, 1, -1 do
			local o = tacos[i]
			o.x -= v * dt
			Kit.at(o.gui, o.x, o.y)
			if math.abs(o.x - PX) < 66 and math.abs(o.y - y) < 40 then
				self.exact += 10
				g:pop("+10", o.x, o.y - 26, Kit.GOLD)
				g:beep(1.4)
				drop(tacos, i, o)
			elseif o.x < -40 then drop(tacos, i, o) end
		end
		return false
	end
	self.debug = { cars = cars, tacos = tacos, y = function() return y end, laneY = laneY, PX = PX, PACE = PACE }
	return self
end
return G
