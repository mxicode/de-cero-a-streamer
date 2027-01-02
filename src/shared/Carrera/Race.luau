--[[
  DE CERO A STREAMER - Race: my own horse, from the stall to the line (client; Shared/Carril has the numbers)

    local race = Race.new()
    race:frame(dt, car, input, now, gate, me, bottle)     in every frame, for the horse one rides (see Lead)
        car     a Drive: car.chassis (CFrame, AssemblyLinearVelocity), car:place(cframe)
        input   what the fingers want (as in Physics:step); changed while the gate holds the horse
        now     server time (workspace:GetServerTimeNow())
        gate    what the server says: { s = "libre" | "espera" | "listos" | "corre" | "foto", t = server time of the bell,
                c = { user id or 0 for each stall }, k = { strength (Pace) or 0 for each stall } }
        me      my user id
        bottle  how fresh it is for the spurs (Vehicle/Nitro)
    race:put(lane)          straight into that stall (Don Nacho, REVANCHA)
    race:out()              back out of the stall
    race:lost()             not on the horse any more
    race.mode               "libre"   the horse is mine
                            "guia"    led into the stall          "cajon"   stands there and waits for the bell
                            "corre"   the race                    "frena"   behind the line: slows down by itself
                            "sale"    led back out of the stall
    race.sky                set from outside: one sees the line from the sky right now (Carrera/Finish). Until that is over the horse goes
                            on slowing down until it stands, and goes straight on by itself when nobody steers
    race.lane, race.time    my stall; seconds since the doors opened (this phone's own, exact to a fraction of a frame)
    race.far                studs from the start to my horse's nose
    race.walk, race.holds, race.race   for Lead
    race.react, race.mine   ARRE how long after the bell; the run itself (Carrera/Mine): from there to the line
    race:take()             what happened since the last call: { { "entra", lane }, { "listo", lane, again }, { "abre" }, { "falso" },
                            { "arranca", react }, { "arre", how it was (Mine: news), seconds off, good ones in a row, spurs on a blue mark },
                            { "meta", seconds, speed, { on the way, with the spurs: seconds lost } }, { "fuera", why }, { "sale", lane },
                            { "suelto" }, { "ocupado" } }

  Everybody's time is measured on their own phone, from their own doors to their own nose on the line: a slow connection
  changes nothing. The server only checks whether it can be true.
  No Roblox service in here, so the tests can run a race without the game.
]]
local Carril = require(script.Parent.Parent.Carril)
local Pace = require(script.Parent.Pace)
local Mine = require(script.Parent.Mine)

local Race = {}
Race.__index = Race

local clamp, min, max, abs = math.clamp, math.min, math.max, math.abs
local WEST = Vector3.new(-1, 0, 0)

Race.Ahead = 6          -- studs behind the gate where somebody takes the halter
Race.Back = 15          -- how far back it is led when one changes one's mind
Race.Away = 2.5         -- seconds before it is taken again after that
Race.Slow = 15          -- studs/s: behind the line, from here on it is mine again
Race.Brake = 0.75
Race.Stay = 3.4         -- seconds behind the line, at the most

function Race.new()
	return setmetatable({ mode = "libre", cool = 0, time = 0, far = 0, list = {}, pressed = false, sure = false, asked = 0, walk = nil, holds = false, told = 0, back = 0 }, Race)
end

function Race:tell(...) table.insert(self.list, { ... }) end
function Race:take()
	local list = self.list
	if #list == 0 then return list end
	self.list = {}
	return list
end

local function stall(lane)
	local x, y, z = Carril.stall(lane)
	return CFrame.lookAlong(Vector3.new(x, y, z), WEST)
end
Race.stall = stall

local function still(input)
	input.gas, input.brake, input.hand, input.steer, input.nitro, input.trick = 0, 0, 1, 0, false, false
end

-- on rails from one place to another: it turns and lines up first, then it walks in
function Race:lead(from, to, seconds, mode)
	self.mode, self.from, self.to, self.total, self.u, self.at = mode, from, to, seconds, 0, from.Position
end

-- how strong it is: what the server says (all horses of a race have as much), or else what the horse says itself
function Race.strength(gate, lane, car)
	local k = gate.k and gate.k[lane]
	if type(k) == "table" then return k end
	local m = car.model
	return Pace.strength(m and m:GetAttributes() or {}, car.spec and { speed = car.spec.maxSpeed })
end

function Race:put(lane)
	self.lane, self.mode, self.fresh, self.pressed, self.back, self.asked = lane, "cajon", true, false, 0, 0
	self.from, self.to, self.sure = nil, stall(lane), false
end

function Race:free(why)
	self.mode, self.lane, self.fresh, self.cool = "libre", nil, false, max(self.cool, Race.Away)
	if why then self:tell("suelto", why) end
end

function Race:out()
	if self.mode ~= "cajon" and self.mode ~= "guia" then return end
	local lane = self.lane
	self:lead(self.to, self.to + Vector3.new(Race.Back, 0, 0), 1.5, "sale")
	self:tell("sale", lane)
end

function Race:lost()
	if self.mode == "libre" then return end
	local was, lane = self.mode, self.lane
	self.mode, self.lane, self.cool = "libre", nil, Race.Away
	if was == "corre" then self:tell("fuera", "bajo") elseif was == "cajon" or was == "guia" then self:tell("sale", lane) end
end

-- riding in from behind: which stall is that? (any place between the rails belongs to one)
local function entering(pos, look, speed)
	if look.X > -0.55 or speed < -1 or pos.Y > 9 then return nil end
	local x = pos.X - Carril.NOSE
	if x < Carril.START - 1 or x > Carril.START + Carril.STALL + Race.Ahead then return nil end
	return Carril.laneOf(pos.Z)
end

function Race:frame(dt, car, input, now, gate, me, bottle)
	self.walk, self.holds, self.race = nil, false, nil
	local cf = car.chassis.CFrame
	local pos, look = cf.Position, cf.LookVector
	local speed = car.chassis.AssemblyLinearVelocity:Dot(look) -- right now (car.sim.forward is what it was one frame ago)
	local nose = pos.X + look.X * Carril.NOSE
	self.far = Carril.START - nose
	self.cool = max(0, self.cool - dt)
	local pressed = (input.gas or 0) > 0.3 or input.nitro == true
	local open = gate.s == "libre" or gate.s == "espera"

	if self.mode == "libre" then
		if self.cool > 0 then return end
		local lane = entering(pos, look, speed)
		if not lane then
			self.told = max(0, self.told - dt)
			return
		end
		local who = gate.c and gate.c[lane] or 0
		if not open or (who ~= 0 and who ~= me) then
			-- the doors are closed, or somebody else is in there
			if self.told <= 0 then self:tell("ocupado", open and "cajon" or "carrera") end
			self.told = 4
			return
		end
		self.lane, self.back = lane, 0
		local to = stall(lane)
		self:lead(cf, to, clamp((pos - to.Position).Magnitude / max(11, speed * 0.55), 0.45, 1.4), "guia")
		self:tell("entra", lane)
	end

	if self.mode == "guia" or self.mode == "sale" then
		self.u = min(1, self.u + dt / self.total)
		local u = self.u
		local way = u * u * (3 - 2 * u)
		local turn = min(1, u * 1.9)
		turn = turn * turn * (3 - 2 * turn)
		if self.mode == "sale" then turn = way end
		local a, b = self.from, self.to
		local p = a.Position:Lerp(b.Position, way)
		p = Vector3.new(p.X, a.Y + (b.Y - a.Y) * turn, a.Z + (b.Z - a.Z) * turn)
		car:place(CFrame.new(p) * a.Rotation:Lerp(b.Rotation, turn))
		self.walk = clamp((p - self.at).Magnitude / max(dt, 1e-3), 0, 16) * (self.mode == "sale" and -1 or 1)
		self.at, self.holds = p, true
		still(input)
		if u >= 1 then
			if self.mode == "sale" then return self:free() end
			self.mode, self.fresh, self.pressed, self.sure, self.asked = "cajon", false, false, false, 0
			self:tell("listo", self.lane)
		end
		return
	end

	if self.mode == "cajon" then
		local to = self.to
		if self.fresh then
			-- put here from somewhere else
			car:place(to)
			self.fresh, self.from = false, to
			self:tell("listo", self.lane)
		elseif (pos - to.Position).Magnitude > 25 then
			return self:free("lejos") -- (the button that takes it back to the road, or a reset)
		end
		-- the server gave the stall to somebody else, or let everybody go
		local mine = gate.c and gate.c[self.lane] == me
		if mine then self.sure = true elseif self.sure then
			self.sure = false
			return self:free("fuera")
		else
			-- no answer yet: it asks again
			self.asked += dt
			if self.asked > 1.5 then
				self.asked = 0
				self:tell("listo", self.lane, true)
			end
		end
		if mine and (gate.s == "listos" or gate.s == "corre") and gate.t and now >= gate.t then
			-- the doors fly open
			self.sure, self.mode, self.time, self.last, self.step, self.react, self.mine = false, "corre", 0, nose, 0, nil, nil
			self.early = pressed and self.pressed and Carril.EARLY or 0
			self:tell("abre", self.lane)
			if self.early > 0 then self:tell("falso") end
		else
			self.holds = true
			if (pos - to.Position).Magnitude > 0.2 or look.X > -0.999 then car:place(to) end
			-- holding the brake for a moment: out again
			self.back = open and (input.brake or 0) > 0.5 and self.back + dt or 0
			self.pressed = pressed
			still(input)
			if self.back > 0.7 then self:out() end
			return
		end
	end

	if self.mode == "corre" then
		-- `time` is when this position was reached: since the doors opened, all steps but the one that comes now
		if nose <= Carril.FINISH then
			local part = self.last > nose and clamp((self.last - Carril.FINISH) / (self.last - nose), 0, 1) or 1
			local took = self.time - self.step * (1 - part)
			self.mode, self.stay, self.side, self.lane = "frena", 0, pos.Z, nil
			self:tell("meta", took, abs(speed), self.mine and { self.mine:lost(took, self.react) } or {})
		elseif self.time > Carril.LIMIT then
			self:tell("fuera", "tarde")
			return self:free()
		elseif pos.X > Carril.START + 40 or pos.Z < Carril.RAIL[1] - 8 or pos.Z > Carril.RAIL[2] + 8 then
			self:tell("fuera", "salio")
			return self:free()
		else
			self.last, self.step = nose, dt
			self.time += dt
			if self.early > 0 then
				-- too early: it stands up on its hind legs and the others are gone
				self.early -= dt
				self.holds = true
				still(input)
				input.trick = true
				return
			elseif not self.react and pressed then
				self.react = self.time - dt -- (`time` is one step further already)
				self.mine = Mine.new(Pace.HORSES, Race.strength(gate, self.lane, car), Carril.LONG, "ARRE")
				self:tell("arranca", self.react)
			end
			input.trick = false -- (nobody jumps in a race)
			if self.mine then
				self.mine:frame(dt, self.far, speed, input, bottle)
				self.race = self.mine.call
				local news = self.mine.news
				if news then self:tell("arre", news[1], news[2], news[3], news[4]) end
			end
			return
		end
	end

	if self.mode == "frena" then
		self.stay += dt
		input.gas, input.nitro, input.trick = 0, false, false
		if self.sky then Mine.halt(input, speed, Race.Brake, -look.Z, self.side - pos.Z)
		elseif (abs(speed) > Race.Slow or self.stay < 0.1) and self.stay < Race.Stay then input.brake = max(input.brake or 0, Race.Brake)
		else
			self.mode, self.cool = "libre", 1
			self:tell("suelto")
		end
	end
end

return Race
