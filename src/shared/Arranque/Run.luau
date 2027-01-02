--[[
  DE CERO A STREAMER - Run: my own run down the drag strip, from the line to behind the line (client; Shared/Arrancones has the
  numbers, src/client/Arrancones uses it)

    local run = Run.new()
    run:frame(dt, car, input, now, gate, me, bottle)      in every frame, for the vehicle one drives (see Lead)
        car     a Drive: car.chassis (CFrame, AssemblyLinearVelocity), car:place(cframe), car.sim (shell, groundY, wheels), car.spec.animal
        input   what the fingers want (as in Physics:step); changed while the vehicle is held
        now     server time (workspace:GetServerTimeNow())
        gate    what the server says: { s = "libre" | "espera" | "listos" | "corre" | "foto", t = server time of the green light,
                c = { user id or 0 for each lane }, k = { strength (Pace) or 0 for each lane },
                h = { seconds later than t its light turns green, for each lane } }: who drives something faster lets the others go first
        me      my user id
        bottle  its nitro (Vehicle/Nitro)
    run:put(lane)           straight onto that line (El Bujías, REVANCHA)
    run:out()               back from the line
    run:lost()              not in the vehicle any more
    run.mode                "libre"   the vehicle is mine
                            "guia"    rolls up to the line by itself      "linea"   stands there and waits for the green light
                            "corre"   the run                             "frena"   behind the line: brakes by itself
    run.sky                 set from outside: one sees the line from the sky right now (Carrera/Finish). Until that is over it goes on
                            braking until it stands, and goes straight on by itself when nobody steers
                            "sale"    rolls back from the line
    run.lane, run.time      my lane; seconds since the green light (this phone's own, exact to a fraction of a frame)
    run.far                 studs from the line to my front bumper
    run.react, run.splits   gas how long after green; seconds since green at the marks of Arrancones.SPLITS (nil = not yet)
    run.red                 the red light: gas before green
    run.walk, run.holds, run.burn, run.race     for Lead
    run.mine                the run itself (Carrera/Mine): from the gas to the line
    run:take()              what happened since the last call: { { "entra", lane }, { "listo", lane, again }, { "rojo" }, { "verde" },
                            { "arranca", react }, { "cambio", how it was (Mine: news), seconds off, good ones in a row, nitro on a blue mark },
                            { "meta", seconds, speed, { on the way, with the nitro: seconds lost } }, { "fuera", why }, { "sale", lane },
                            { "suelto" }, { "ocupado", what }, { "quema" } }

  Everybody's time is measured on their own phone, from their own green light to their own bumper on the line: a slow connection
  changes nothing. The server only checks whether it can be true.
  While one waits, GAS spins the tires on the spot. From the first amber on the gas has to rest: gas before green is a red
  light and costs half a second.
  No Roblox service in here, so the tests can run a race without the game.
]]
local Arrancones = require(script.Parent.Parent.Arrancones)
local Pace = require(script.Parent.Parent.Carrera.Pace)
local Mine = require(script.Parent.Parent.Carrera.Mine)

local Run = {}
Run.__index = Run

local clamp, min, max, abs = math.clamp, math.min, math.max, math.abs
local EAST = Vector3.new(1, 0, 0)
local A = Arrancones

Run.Behind, Run.Past = 13, 3      -- studs: this far behind and past the line a bumper counts as "wants to race"
Run.Most = 32                     -- studs/s: whoever is faster just drives through
Run.Back = 16                     -- how far back it rolls when one changes one's mind
Run.Away = 2.5                    -- seconds before it is taken again after that
Run.Slow = 40                     -- studs/s: behind the line, from here on it is mine again
Run.Brake = 0.8
Run.Stay = 3.4                    -- seconds behind the line, at the most
Run.Quiet = 3 * A.STEP + 1.1      -- seconds before green: no more smoke, the gas rests
Run.Grace = 0.35                  -- a thumb that is still letting go when the first amber comes on

function Run.new()
	return setmetatable({
		mode = "libre", cool = 0, time = 0, far = 0, list = {}, pressed = false, sure = false, asked = 0, told = 0, back = 0, splits = {},
		walk = nil, holds = false, burn = 0, hot = 0,
	}, Run)
end

function Run:tell(...) table.insert(self.list, { ... }) end
function Run:take()
	local list = self.list
	if #list == 0 then return list end
	self.list = {}
	return list
end

-- how far the front bumper is in front of the chassis, and how high the chassis stands over the road
function Run.reach(car)
	local shell = car.sim.shell
	local front = shell and -shell.front or 3.5
	return car.spec and car.spec.animal and max(front, A.HORSE) or front
end
function Run.spot(car, lane)
	return CFrame.lookAlong(Vector3.new(A.START - A.NOSE - Run.reach(car), A.FLOOR - (car.sim.groundY or -1.6), A.LANES[lane]), EAST)
end

local function still(input)
	input.gas, input.brake, input.hand, input.steer, input.nitro, input.trick = 0, 0, 1, 0, false, false
end

-- the wheels turn while it is moved by its chassis
local function roll(car, studs)
	for _, w in ipairs(car.sim.wheels or {}) do w.spin = (w.spin + studs / w.radius) % (2 * math.pi) end
end

-- on rails from one place to another. Forward it drives a curve that begins the way it looks and ends straight in the lane
function Run:lead(from, to, seconds, mode)
	self.mode, self.from, self.to, self.total, self.u, self.at = mode, from, to, seconds, 0, from.Position
	local way = to.Position - from.Position
	local ahead = way:Dot(from.LookVector)
	self.curve = nil
	if mode == "guia" and ahead > 4 then
		local k = way.Magnitude * 0.42
		self.curve = { from.Position, from.Position + from.LookVector * k, to.Position - to.LookVector * k, to.Position }
	end
end
local function curve(c, u)
	local v = 1 - u
	return c[1] * (v * v * v) + c[2] * (3 * v * v * u) + c[3] * (3 * v * u * u) + c[4] * (u * u * u),
		(c[2] - c[1]) * (v * v) + (c[3] - c[2]) * (2 * v * u) + (c[4] - c[3]) * (u * u)
end

-- how strong it is: what the server says, so that the rival has just as much; or else what the vehicle says itself
function Run.strength(gate, lane, car)
	local k = gate.k and gate.k[lane]
	if type(k) == "table" then return k end
	local m = car.model
	return Pace.strength(m and m:GetAttributes() or {}, car.spec and { speed = car.spec.maxSpeed })
end

function Run:put(lane)
	self.lane, self.mode, self.fresh, self.pressed, self.back, self.asked = lane, "linea", true, false, 0, 0
	self.from, self.to, self.sure, self.red, self.burn, self.hot = nil, nil, false, false, 0, 0
end

function Run:free(why)
	self.mode, self.lane, self.fresh, self.cool, self.burn = "libre", nil, false, max(self.cool, Run.Away), 0
	if why then self:tell("suelto", why) end
end

function Run:out()
	if self.mode ~= "linea" and self.mode ~= "guia" then return end
	local lane = self.lane
	if not self.to then return self:free("fuera") end
	self:lead(self.to, self.to - EAST * Run.Back, 1.4, "sale")
	self:tell("sale", lane)
end

function Run:lost()
	if self.mode == "libre" then return end
	local was, lane = self.mode, self.lane
	self.mode, self.lane, self.cool, self.burn = "libre", nil, Run.Away, 0
	if was == "corre" then self:tell("fuera", "bajo") elseif was == "linea" or was == "guia" then self:tell("sale", lane) end
end

-- driving up to the line: which lane is that?
function Run:entering(pos, look, speed, nose)
	if look.X < 0.6 or speed < -1 or speed > Run.Most or pos.Y > 9 then return nil end
	if nose < A.START - Run.Behind or nose > A.START + Run.Past then return nil end
	return A.laneOf(pos.Z)
end

function Run:frame(dt, car, input, now, gate, me, bottle)
	self.walk, self.holds, self.race = nil, false, nil
	local cf = car.chassis.CFrame
	local pos, look = cf.Position, cf.LookVector
	local speed = car.chassis.AssemblyLinearVelocity:Dot(look) -- right now (car.sim.forward is what it was one frame ago)
	local nose = pos.X + look.X * Run.reach(car)
	self.far = nose - A.START
	self.cool = max(0, self.cool - dt)
	local pressed = (input.gas or 0) > 0.3 or input.nitro == true
	local open = gate.s == "libre" or gate.s == "espera"

	if self.mode == "libre" then
		self.burn = 0
		if self.cool > 0 then return end
		local lane = self:entering(pos, look, speed, nose)
		if not lane then
			self.told = max(0, self.told - dt)
			return
		end
		local who = gate.c and gate.c[lane] or 0
		if not open or (who ~= 0 and who ~= me) then
			-- a race is on, or somebody else stands there
			if self.told <= 0 then self:tell("ocupado", open and "carril" or "carrera") end
			self.told = 4
			return
		end
		self.lane, self.back, self.red, self.hot = lane, 0, false, 0
		local to = Run.spot(car, lane)
		self:lead(cf, to, clamp((pos - to.Position).Magnitude * 1.7 / max(14, speed), 0.6, 1.8), "guia")
		self:tell("entra", lane)
	end

	if self.mode == "guia" or self.mode == "sale" then
		self.u = min(1, self.u + dt / self.total)
		-- it comes as fast as it was and rolls out on the line
		local u = self.mode == "guia" and 1 - (1 - self.u) ^ 1.7 or self.u * self.u * (3 - 2 * self.u)
		local a, b = self.from, self.to
		local p, turned
		if self.curve then
			local along
			p, along = curve(self.curve, u)
			along *= Vector3.new(1, 0, 1)
			turned = along.Magnitude > 0.5 and CFrame.lookAlong(Vector3.zero, along.Unit) or b.Rotation
			-- (the last bit straightens it out, level with the road)
			turned = turned:Lerp(b.Rotation, u * u)
			if u < 0.25 then turned = a.Rotation:Lerp(turned, u * 4) end
		else
			p, turned = a.Position:Lerp(b.Position, u), a.Rotation:Lerp(b.Rotation, u)
		end
		car:place(CFrame.new(p) * turned)
		local way = self.mode == "sale" and -1 or 1
		local moved = (p - self.at).Magnitude
		roll(car, moved * way)
		self.walk = clamp(moved / max(dt, 1e-3), 0, 16) * way
		self.at, self.holds = p, true
		still(input)
		if self.u >= 1 then
			if self.mode == "sale" then return self:free() end
			self.mode, self.fresh, self.pressed, self.sure, self.asked = "linea", false, pressed, false, 0
			self:tell("listo", self.lane)
		end
		return
	end

	if self.mode == "linea" then
		if self.fresh then
			-- put here from somewhere else
			self.to = Run.spot(car, self.lane)
			car:place(self.to)
			self.fresh, self.from, pos, look = false, self.to, self.to.Position, EAST
			nose = pos.X + Run.reach(car)
			self:tell("listo", self.lane)
		elseif (pos - self.to.Position).Magnitude > 25 then
			return self:free("lejos") -- (the button that takes it back to the road, or a reset)
		end
		-- the server gave the lane to somebody else, or sent everybody away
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
		local later = gate.h and gate.h[self.lane] or 0
		local left = mine and (gate.s == "listos" or gate.s == "corre") and gate.t and gate.t + later - now or math.huge
		if left <= 0 then
			self.sure, self.mode, self.time, self.last, self.step, self.react, self.splits, self.mine = false, "corre", 0, nose, 0, nil, {}, nil
			self.early, self.burn = self.red and A.EARLY or 0, 0
			self:tell("verde", self.lane)
		else
			self.holds = true
			if (pos - self.to.Position).Magnitude > 0.2 or look.X < 0.999 then car:place(self.to) end
			-- gas during the ambers: the red light
			local ambers = A.lamps(left)
			if ambers > 0 and pressed and not self.red and (not self.pressed or left < 3 * A.STEP - Run.Grace) then
				self.red = true
				self:tell("rojo")
			end
			-- gas before them: the tires spin on the spot
			local smoke = pressed and left > Run.Quiet and not (car.spec and car.spec.animal)
			self.burn = smoke and min(1, self.burn + dt * 2.4) or max(0, self.burn - dt * 4)
			if self.burn > 0 then
				for _, w in ipairs(car.sim.wheels or {}) do if not w.front then w.spin = (w.spin + 44 * self.burn * dt / w.radius) % (2 * math.pi) end end
				local was = self.hot
				self.hot += dt * self.burn
				if was < 1.1 and self.hot >= 1.1 then self:tell("quema") end
			end
			-- holding the brake for a moment: back again
			self.back = open and (input.brake or 0) > 0.5 and self.back + dt or 0
			self.pressed = pressed
			still(input)
			if self.back > 0.7 then self:out() end
			return
		end
	end

	if self.mode == "corre" then
		-- `time` is when this position was reached: since the green light, all steps but the one that comes now
		local function at(mark) -- when the bumper was there, between the last frame and this one
			local part = nose > self.last and clamp((mark - self.last) / (nose - self.last), 0, 1) or 1
			return self.time - self.step * (1 - part)
		end
		for i, far in ipairs(A.SPLITS) do
			if not self.splits[i] and nose >= A.START + far then self.splits[i] = at(A.START + far) end
		end
		if nose >= A.FINISH then
			local took = at(A.FINISH)
			self.mode, self.stay, self.side, self.lane = "frena", 0, pos.Z, nil
			self:tell("meta", took, abs(speed), self.mine and { self.mine:lost(took, self.react) } or {})
		elseif self.time > A.LIMIT then
			self:tell("fuera", "tarde")
			return self:free()
		elseif pos.X < A.START - 40 or pos.Z < A.ASPHALT[1] - 14 or pos.Z > A.ASPHALT[2] + 14 then
			self:tell("fuera", "salio")
			return self:free()
		else
			if self.early > 0 then
				-- too early: it stands there and the others are gone
				self.early -= dt
				self.holds = true
				still(input)
			elseif not self.react and pressed then
				self.react = self.time
				self.mine = Mine.new(Pace.CARS, Run.strength(gate, self.lane, car), A.LONG, "CAMBIO")
				self:tell("arranca", self.react)
			end
			if self.mine then
				self.mine:frame(dt, self.far, speed, input, bottle)
				self.race = self.mine.call
				local news = self.mine.news
				if news then self:tell("cambio", news[1], news[2], news[3], news[4]) end
			end
			self.last, self.step = nose, dt
			self.time += dt
			return
		end
	end

	if self.mode == "frena" then
		self.stay += dt
		input.gas, input.nitro, input.trick = 0, false, false
		if self.sky then Mine.halt(input, speed, Run.Brake, look.Z, pos.Z - self.side)
		elseif (abs(speed) > Run.Slow or self.stay < 0.1) and self.stay < Run.Stay then input.brake = max(input.brake or 0, Run.Brake)
		else
			self.mode, self.cool = "libre", 1
			self:tell("suelto")
		end
	end
end

return Run
