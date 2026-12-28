-- HOCKEY DE AIRE: against the machine, first to five or ahead after 90 seconds. The mallet goes where the finger is, a little ahead of it so one sees it
local Kit = require(script.Parent:WaitForChild("Kit"))
local rgb = Color3.fromRGB
local G = { how = "Arrastra tu mazo. ¡Gana quien meta 5!", icon = "🏒" }
local PUCK, MALLET, GOAL, EDGE = 18, 34, 84, 12 -- (GOAL = half its opening)
local GOALS, FAST, TIME = 5, 1050, 90

function G.new(g)
	local W, H = g.W, g.H
	local self = { score = 0, right = "0 - 0 · " .. TIME .. " s", t = 0, mine = 0, theirs = 0 }
	local c = g.canvas
	c.BackgroundColor3 = rgb(236, 244, 250)
	Kit.box(c, "Media", W / 2, H / 2, 6, H, rgb(226, 60, 70), nil, 1)
	local ring = Kit.box(c, "Circulo", W / 2, H / 2, 130, 130, rgb(236, 244, 250), 65, 1)
	Kit.make("UIStroke", { Color = rgb(226, 60, 70), Thickness = 5 }, ring)
	for _, x in ipairs({ 0, W }) do
		local half = Kit.box(c, "Area", x, H / 2, 190, 190, rgb(210, 230, 246), 95, 1)
		Kit.make("UIStroke", { Color = rgb(70, 140, 220), Thickness = 4 }, half)
	end
	for _, y in ipairs({ EDGE / 2, H - EDGE / 2 }) do Kit.box(c, "Orilla", W / 2, y, W, EDGE, rgb(26, 60, 130), nil, 3) end
	for _, x in ipairs({ EDGE / 2, W - EDGE / 2 }) do for _, s in ipairs({ -1, 1 }) do
		local long = H / 2 - GOAL
		Kit.box(c, "Orilla", x, H / 2 + s * (GOAL + long / 2), EDGE, long, rgb(26, 60, 130), nil, 3)
	end end
	local function mallet(name, color)
		local m = Kit.box(c, name, 0, 0, MALLET * 2, MALLET * 2, color, MALLET, 5)
		Kit.box(m, "Aro", MALLET, MALLET, MALLET * 1.45, MALLET * 1.45, color:Lerp(Color3.new(), 0.25), MALLET, 5)
		Kit.box(m, "Mango", MALLET, MALLET, MALLET * 0.9, MALLET * 0.9, color:Lerp(Kit.WHITE, 0.25), MALLET, 5)
		return m
	end
	local me = { x = 120, y = H / 2, vx = 0, vy = 0, gui = mallet("Tuyo", rgb(40, 130, 240)), tx = 120, ty = H / 2 }
	local it = { x = W - 110, y = H / 2, vx = 0, vy = 0, gui = mallet("Maquina", rgb(230, 50, 60)) }
	local puck = { x = W / 2 - 90, y = H / 2, vx = 0, vy = 0, gui = Kit.box(c, "Disco", 0, 0, PUCK * 2, PUCK * 2, rgb(24, 26, 34), PUCK, 4) }
	Kit.box(puck.gui, "Aro", PUCK, PUCK, PUCK * 1.3, PUCK * 1.3, rgb(70, 74, 90), PUCK, 4)
	local wait, stuck, aim = 0.6, 0, 0

	function self.press(_, x, y) me.tx, me.ty = x + 42, y end
	self.move = self.press
	local keys = {}
	function self.key(_, name, down) keys[name] = down ~= false or nil end

	local function step(m, x, y, dt, most) -- a mallet moves to a point, no faster than `most`
		local dx, dy = x - m.x, y - m.y
		local far = math.sqrt(dx * dx + dy * dy)
		if far > most * dt then dx, dy = dx / far * most * dt, dy / far * most * dt end
		m.vx, m.vy = dx / dt, dy / dt
		m.x, m.y = m.x + dx, m.y + dy
	end
	local function strike(m)
		local dx, dy = puck.x - m.x, puck.y - m.y
		local far = math.sqrt(dx * dx + dy * dy)
		if far >= PUCK + MALLET or far < 1e-6 then return end
		local nx, ny = dx / far, dy / far
		puck.x, puck.y = m.x + nx * (PUCK + MALLET), m.y + ny * (PUCK + MALLET)
		local along = (puck.vx - m.vx) * nx + (puck.vy - m.vy) * ny
		if along < 0 then
			puck.vx, puck.vy = puck.vx - 1.85 * along * nx, puck.vy - 1.85 * along * ny
			if along < -120 then g:beep(m == me and 1.3 or 1) end
		end
	end
	local function goal(mine)
		if mine then self.mine += 1 else self.theirs += 1 end
		self.score, self.right = self.mine * 20, self.mine .. " - " .. self.theirs
		g:pop(mine and "¡GOOOL!" or "GOL DE LA MÁQUINA", W / 2, H / 2 - 40, mine and Kit.GOLD or Kit.RED, 46)
		g:beep(mine and 1.7 or 0.5)
		g:cheer(mine and "gol" or "juegomal", mine and 3 or 2)
		puck.x, puck.y, puck.vx, puck.vy = W / 2 + (mine and 90 or -90), H / 2, 0, 0
		wait, stuck = 1.1, 0
		return self.mine >= GOALS or self.theirs >= GOALS or self.t >= TIME
	end
	local function finish()
		self.won = self.mine > self.theirs
		if self.won then self.score += 100 + 10 * (GOALS - self.theirs) + math.max(0, 60 - math.floor(self.t)) end
		return true
	end
	local function draw() for _, o in ipairs({ me, it, puck }) do Kit.at(o.gui, o.x, o.y) end end
	draw()

	function self.update(_, dt)
		self.t += dt
		self.right = self.mine .. " - " .. self.theirs .. (self.t < TIME and " · " .. math.ceil(TIME - self.t) .. " s" or " · ¡GOL GANA!")
		if self.t >= TIME and self.mine ~= self.theirs then return finish() end
		wait = math.max(0, wait - dt)
		local sx = (keys.D or keys.Right) and 1 or ((keys.A or keys.Left) and -1 or 0)
		local sy = (keys.S or keys.Down) and 1 or ((keys.W or keys.Up) and -1 or 0)
		me.tx, me.ty = me.tx + sx * 700 * dt, me.ty + sy * 700 * dt
		me.tx = math.clamp(me.tx, EDGE + MALLET, W / 2 - MALLET)
		me.ty = math.clamp(me.ty, EDGE + MALLET, H - EDGE - MALLET)
		-- the machine: goes behind the puck and hits it when it is on its side, else it waits in front of its goal. It gets
		-- quicker with every goal of the player, and it does not aim perfectly
		local gx, gy, pace = W - 96, H / 2 + (puck.y - H / 2) * 0.55, 318 + self.mine * 46
		if puck.x > W / 2 - 10 and wait <= 0 then
			if puck.vx < 260 then
				if self.t > aim then aim, self.off = self.t + 0.5, (math.random() * 2 - 1) * 30 end
				if puck.x < it.x - 8 then gx, gy = puck.x + 10, puck.y + (self.off or 0) * 0.4
				else gx, gy = W - 50, H / 2 + (puck.y > H / 2 and -1 or 1) * 46 end -- (it got behind: around it, not into its own goal)
			else gx, gy = W - 82, puck.y end
		end
		gx, gy = math.clamp(gx, W / 2 + MALLET, W - EDGE - MALLET), math.clamp(gy, EDGE + MALLET, H - EDGE - MALLET)
		local n = 4
		local h = dt / n
		for _ = 1, n do
			step(me, me.tx, me.ty, h, 1900)
			step(it, gx, gy, h, pace)
			if wait <= 0 then
				puck.x, puck.y = puck.x + puck.vx * h, puck.y + puck.vy * h
				strike(me)
				strike(it)
				local v = math.sqrt(puck.vx ^ 2 + puck.vy ^ 2)
				if v > FAST then puck.vx, puck.vy = puck.vx * FAST / v, puck.vy * FAST / v end
				local slow = math.exp(-0.28 * h)
				puck.vx, puck.vy = puck.vx * slow, puck.vy * slow
				if puck.y < EDGE + PUCK then puck.y, puck.vy = EDGE + PUCK, math.abs(puck.vy) * 0.93 end
				if puck.y > H - EDGE - PUCK then puck.y, puck.vy = H - EDGE - PUCK, -math.abs(puck.vy) * 0.93 end
				if math.abs(puck.y - H / 2) > GOAL - PUCK * 0.6 then
					if puck.x < EDGE + PUCK then puck.x, puck.vx = EDGE + PUCK, math.abs(puck.vx) * 0.93 end
					if puck.x > W - EDGE - PUCK then puck.x, puck.vx = W - EDGE - PUCK, -math.abs(puck.vx) * 0.93 end
				elseif puck.x < -PUCK or puck.x > W + PUCK then
					local over = goal(puck.x > W / 2)
					if over then
						draw()
						return finish()
					end
					break
				end
			end
		end
		-- lying where nobody gets to it: back to the middle
		stuck = (wait <= 0 and math.abs(puck.vx) + math.abs(puck.vy) < 30) and stuck + dt or 0
		if stuck > 5 then puck.x, puck.y, stuck = W / 2 - 90, H / 2, 0 end
		draw()
		return false
	end
	self.debug = { puck = puck, me = me, it = it }
	return self
end
return G
