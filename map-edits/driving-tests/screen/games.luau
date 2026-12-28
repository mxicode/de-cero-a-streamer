-- Players for the little games (src/shared/Stores/Games): each bot sees what is on the screen and taps like a person would,
-- with a reaction time. Used by the tests, and alone to see how the games pay:
--   lune run games.luau <repo> [game] [how many] [skill 0..1]
local process, roblox = require("@lune/process"), require("@lune/roblox")
local Vector3 = roblox.Vector3
local Games = {}

-- press(x, y), move(x, y): points of the game's screen. skill 1 = quick and exact, 0 = slow and clumsy
Games.BOTS = {
	Trafico = function(game, press, skill)
		local d, think = game.debug, 0
		return function(dt)
			think -= dt
			if think > 0 then return end
			think = 0.3 - 0.18 * skill
			-- the lane with the most room ahead, the own one if it is free long enough
			local function room(lane)
				local best = 9
				for _, o in d.cars do if o.lane == lane and not o.spin and o.x > d.PX - 95 then best = math.min(best, math.max(0, (o.x - d.PX - 95) / (game.speed * d.PACE[lane]))) end end
				return best
			end
			local now = room(game.lane)
			if now > 0.55 + 0.5 * skill then return end
			local up, down = game.lane > 1 and room(game.lane - 1) or -1, game.lane < 4 and room(game.lane + 1) or -1
			local beside = math.max(up, down)
			if beside > 0.25 and beside > now then press(400, up >= down and d.y() - 60 or d.y() + 60)
			elseif beside > 0.12 and now < 0.35 then press(400, up >= down and d.y() - 60 or d.y() + 60) end
		end
	end,
	Tacos = function(game, _, skill, move)
		local d, off, at = game.debug, 0, 368
		return function(dt)
			local low
			for _, o in d.items do if o.kind ~= "shoe" and o.y < d.FLOOR + 10 and (not low or o.y > low.y) then low = o end end
			if low then
				off = math.sin(game.t * 1.7) * 70 * (1 - skill)
				local x = low.x + off
				for _, o in d.items do -- not under a shoe
					if o.kind == "shoe" and o.y > d.FLOOR - 150 and math.abs(o.x - x) < 90 and math.abs(o.x - low.x) > 30 then x = low.x + (low.x > o.x and 60 or -60) end
				end
				-- (a finger is quick, but it does not jump)
				local most = (500 + 900 * skill) * dt
				at += math.clamp(x - at, -most, most)
				move(at, 300)
			end
		end
	end,
	Topos = function(game, press, skill)
		local seen = {}
		return function(dt)
			for i, h in game.debug.holes do
				if h.state == "up" and h.up > 0.3 then seen[i] = (seen[i] or 0) + dt else seen[i] = nil end
				if seen[i] and seen[i] > 0.5 - 0.25 * skill and (h.kind ~= "dog" or math.random() < 0.002) then press(h.x + 10, h.y - 50) seen[i] = -9 return end
			end
		end
	end,
	Hockey = function(game, _, skill, move)
		local d, think, x, y = game.debug, 0, 120, 206
		return function(dt)
			think -= dt
			if think > 0 then return end
			think = 0.1 - 0.07 * skill
			local p = d.puck
			local gx, gy = 90, 206 + (p.y - 206) * 0.6
			if p.x < 380 then
				if p.x > d.me.x + 6 then gx, gy = p.x + 20, p.y + math.sin(game.t * 3) * 24 * (1 - skill) + math.sin(game.t * 1.3) * 12
				else gx, gy = 40, 206 + (p.y > 206 and -60 or 60) end
			end
			-- (a hand is not infinitely quick)
			local most = (700 + 700 * skill) * 0.05
			x, y = x + math.clamp(gx - x, -most, most), y + math.clamp(gy - y, -most, most)
			move(x - 42, y)
		end
	end,
	Alitas = function(game, press, skill)
		local next_ = 0
		return function(dt)
			next_ -= dt
			if next_ > 0 then return end
			next_ = 1 / (3.5 + 3 * skill)
			if game.heat > 74 + 8 * skill then press(632, 236) else press(372, 230) end
		end
	end,
	Preparado = function(game, press, skill)
		local next_ = 0.8
		return function(dt)
			next_ -= dt
			if next_ > 0 then return end
			next_ = 0.8 - 0.4 * skill
			local b = game.debug.want()
			if math.random() < 0.06 * (1 - skill) then b = game.debug.buttons[math.random(1, 8)] end
			press(b.x, b.y)
		end
	end,
	Nobody = function() return function() end end,
}

-- one game without the window. Returns { score, t, won, most = the most points per second over any stretch }
function Games.play(s, name, skill, longest, bot)
	local Gui = s.Gui
	local canvas = Gui.make("TextButton", "Juego")
	canvas.Size = roblox.UDim2.fromOffset(736, 412)
	local cheers = 0
	local g = { W = 736, H = 412, canvas = canvas, pop = function() end, beep = function() end, cheer = function() cheers += 1 end }
	local game = s.require(s.shared.Stores.Games[name]).new(g)
	local act = Games.BOTS[bot or name](game, function(x, y) game:press(x, y) end, skill or 0.7, function(x, y) (game.move or game.press)(game, x, y) end)
	local t, over = 0, false
	while t < (longest or 240) and not over do
		act(1 / 60)
		over = game:update(1 / 60)
		t += 1 / 60
	end
	canvas:Destroy()
	return { score = game.score, t = t, won = game.won, over = over, cheers = cheers, game = game }
end

if string.find(process.args[0] or "", "games") or process.args[2] ~= nil and Games.BOTS[process.args[2]] or process.args[2] == "all" then
	local Stage = require("./stage")
	local s = Stage.new(process.args[1], Stage.device("iphone16pro"))
	local Goods = s.require(s.shared.Stores.Goods)
	for id, info in Goods.GAMES do
		local name = info.module
		if process.args[2] == "all" or process.args[2] == name then
			for _, skill in process.args[4] and { tonumber(process.args[4]) } or { 0, 0.5, 1 } do
				local sum, time, pay, wins, low, high, fast = 0, 0, 0, 0, 1e9, 0, 0
				local n = tonumber(process.args[3] or "20")
				for _ = 1, n do
					local r = Games.play(s, name, skill)
					sum += r.score time += r.t pay += math.min(info.most, math.floor(r.score * info.pay)) wins += r.won and 1 or 0
					low, high, fast = math.min(low, r.score), math.max(high, r.score), math.max(fast, (r.score - 40) / r.t)
				end
				print(string.format("%-10s skill %.1f: %4.0f points (%d to %d) in %3.0f s, pays %3.0f%s, %.1f points/s of %d allowed", name, skill, sum / n, low, high, time / n, pay / n, name == "Hockey" and string.format(", won %d of %d", wins, n) or "", fast, info.fast))
			end
		end
	end
	for _, e in s.Gui.errors do print(e) end
end
return Games
