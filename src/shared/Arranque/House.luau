--[[
  DE CERO A STREAMER - House: the rival of the house on this phone (client; src/client/Arrancones uses it)
  Comes down the way in, turns into the lane next to mine, warms its tires, rolls to the line, waits with a nervous engine, runs by
  its plan (Carrera/Pace: on every phone the same), brakes behind the line, by parachute if it has one, and stays there for a
  while.

    local house = House.new()
    house:update(dt, s)       every frame. s = { gate (what the server says), now, lane, mode = of my Run, mine = seconds since
                              MY green light while I run and after, or nil }
    house.there               it has a car here             house.far      studs from the line to its nose
    house.lane, house.who     its lane, and which rival     house.staged   it stands on the line
    house.burn                0..1 = it warms its tires     house.id       whose car is not in its pit (nil = all are)
    house:dismiss()

    House.come(data, star, smoke, lane, t) -> x, z, look, speed, steer, burn      `t` seconds after it was called: pure, for the tests
    House.READY                            it stands on the line after this many seconds
]]
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Arrancones = require(script.Parent.Parent.Arrancones)
local Pace = require(script.Parent.Parent.Carrera.Pace)
local Car = require(script.Parent.Car)

local House = {}
House.__index = House

local A = Arrancones
local clamp, max, min, sin, cos, abs, pi = math.clamp, math.max, math.min, math.sin, math.cos, math.abs, math.pi
local EAST = Vector3.new(1, 0, 0)
local WAY, TURN, FROM = 423, 13, 30    -- it comes south along this x and turns left on this radius, from this far before the turn
local DRIVE, WARM = 2.4, 4.0           -- seconds: there, tires warm
House.READY = 4.6
local BOX = 447                        -- its nose while the tires get warm
local BESIDE, ALONG = 6.6, 17          -- studs: so much room it leaves somebody who comes into its lane
local STAYS, GONE, FADE = 15, 170, 0.8 -- it stands behind the line for this long; or until nobody is this near

local function smooth(u) return u * u * (3 - 2 * u) end

function House.come(data, star, smoke, lane, t)
	local z = A.LANES[lane]
	local nose = A.START - A.NOSE
	local burn = 0
	local warm = star and 1 or DRIVE
	if smoke >= 0.5 and t > warm and t < WARM then burn = smoke * min(1, (t - warm) / 0.3, (WARM - t) / 0.2) end
	if t >= warm then
		local u = clamp((t - WARM) / (House.READY - WARM), 0, 1)
		local speed = u > 0 and u < 1 and (nose - BOX) * 6 * u * (1 - u) / (House.READY - WARM) or 0
		return BOX + (nose - BOX) * smooth(u) - data.front, z, EAST, speed, 0, burn
	end
	if star then
		-- seventeen studs of nose can't turn in there: its crew pushes it up from behind
		local u = clamp(t / warm, 0, 1)
		return BOX - 4 * (1 - u * (2 - u)) - data.front, z, EAST, 8 * (1 - u), 0, 0
	end
	local last = BOX - data.front - (WAY + TURN)            -- the straight bit in its lane
	local long = FROM + TURN * pi / 2 + last
	local u = clamp(t / DRIVE, 0, 1)
	local s, speed = long * (1 - (1 - u) ^ 1.6), long * 1.6 * (1 - u) ^ 0.6 / DRIVE
	if s < FROM then return WAY, z - TURN - FROM + s, Vector3.new(0, 0, 1), speed, 0, 0 end
	s -= FROM
	if s < TURN * pi / 2 then
		local a = s / TURN
		return WAY + TURN - TURN * cos(a), z - TURN + TURN * sin(a), Vector3.new(sin(a), 0, cos(a)), speed, 0.5 * min(1, 5 * a, 5 * (pi / 2 - a)), 0
	end
	return WAY + TURN + s - TURN * pi / 2, z, EAST, speed, 0, 0
end

function House.new() return setmetatable({ burn = 0, off = 0, stood = 0, ran = false, there = false }, House) end

function House:dismiss()
	if self.car then self.car:destroy() end
	self.car, self.there, self.race, self.who, self.id, self.lane, self.far, self.staged, self.plan, self.time = nil, false, nil, nil, nil, nil, nil, false, nil, nil
	self.luck = nil
	self.burn, self.off, self.stood, self.z, self.seen, self.mine, self.green = 0, 0, 0, nil, nil, nil, nil
	self.ran, self.gone = false, false
end

-- it makes room for whoever drives into its lane
function House:aside(dt, x)
	local push = 0
	for _, p in ipairs(Players:GetPlayers()) do
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if seat then
			local dx, dz = seat.Position.X - x, seat.Position.Z - self.z
			if abs(dx) < ALONG and abs(dz) < BESIDE then push = (dz > 0 and -1 or 1) * (BESIDE - abs(dz)) end
		end
	end
	local home = A.LANES[self.lane]
	local goal = clamp(home + self.off + push, A.ASPHALT[1] + 3.4, A.ASPHALT[2] - 3.4)
	self.off = (goal - home) * math.exp(-0.25 * dt)
	self.z += ((home + self.off) - self.z) * (1 - math.exp(-5 * dt))
end

-- an engine that can't wait: short stabs at the gas
local function nervous(t, strong) return max(0, sin(t * 2.7) * sin(t * 0.9 + 1)) ^ 2 * strong end

function House:update(dt, s)
	local g = s.gate
	local r = g.r
	if r and s.lane == r.c and s.mode ~= "libre" then return self:dismiss() end -- somebody drives onto its line (the server hears of it in a moment)
	-- (the word that they run gets here a moment after the green light: that is still the same race)
	local next = g.s == "espera" or g.s == "listos" and s.now < g.t
	local new = r and (not self.race or self.race.id ~= r.id or self.race.lado ~= r.lado or self.lane ~= r.c or self.ran and next)
	if new and (g.s == "espera" or g.s == "listos" or g.s == "corre") then
		self:dismiss()
		local who = A.rival(r.id, r.lado)
		if who then
			self.race, self.lane, self.who, self.id, self.since, self.z = r, r.c, who, who.id, os.clock(), A.LANES[r.c]
			self.car = Car.new(who)
			self.data = A.CARS[who.car]
			self.there = self.car ~= nil
		end
	elseif not r and self.race and not self.ran then return self:dismiss() end -- somebody else came: it is not needed
	if not self.race then return end
	-- as strong as whoever it runs against (r.k), and its luck of today (r.q). It crosses the line exactly when the server says (r.t)
	if r and r.k and (r.t ~= self.time or r.q ~= self.luck) then
		self.time, self.luck, self.plan = r.t, r.q, Pace.rival(A, self.who, r.k, r.q)
		self.who.plan, self.quick = self.plan, r.t and r.t > 0 and self.plan.time / r.t or 1
	end
	if g.s == "listos" or g.s == "corre" then self.green = g.t end
	local car, data, go = self.car, self.data, self.who.go
	if not car then return end

	-- seconds since the green light: mine if I run, or else the server's
	local t
	if s.mine then self.mine, self.at = s.mine, os.clock() end
	if self.mine then t = self.mine + (os.clock() - self.at) else t = self.green and s.now - self.green or -99 end

	if self.plan and t > 0 then
		self.ran, self.staged, self.burn = true, true, 0
		local far, speed, nitro, gear, rpm, pull = Pace.where(self.plan, t * self.quick)
		-- (its nose stood a little behind the line; at the other one it is exactly there)
		local nose = A.START - A.NOSE * (1 - min(1, far / 20)) + far
		self.far = nose - A.START
		local x = nose - data.front
		self:aside(dt, x)
		local behind = far > A.LONG
		if behind and go.parachute and far > A.LONG + 12 and speed > 60 then car:throw() end
		-- it stands there with its engine running, until nobody needs it any more
		if behind and speed <= 0 then
			self.stood += dt
			local left = STAYS - self.stood
			if left < FADE then car:fade(clamp(1 - left / FADE, 0, 1)) end
			if left <= 0 or (car.away or 0) > GONE then
				car:destroy()
				self.car, self.there, self.gone, self.id, self.far = nil, false, true, nil, nil
				return
			end
		end
		local quick = t < 0.9 and go.smoke * (1 - t / 0.9) or 0
		car:move(dt, x, self.z, EAST, {
			speed = speed, rpm = rpm, gas = behind and 0 or 1, nitro = behind and 0 or nitro, pull = pull, gear = gear, smoke = quick, brake = behind and speed > 2,
		})
		return
	end

	-- on the way to the line. Whoever sees it late finds it there in time
	local age = os.clock() - self.since
	if g.s == "listos" then age = max(age, House.READY + 0.2 - (g.t - s.now)) end
	local x, z, look, speed, steer, burn = House.come(data, self.who.star, go.smoke, self.lane, age)
	self.z, self.off = z, 0
	self.far, self.staged, self.burn = x + data.front - A.START, age >= House.READY, burn
	local strong = go.smoke >= 0.5 and 0.75 or 0.3
	local gas = burn > 0 and 1 or speed > 0 and 0.35 or nervous(os.clock(), strong)
	if g.s == "listos" and g.t - s.now < 3 * A.STEP + 0.3 then gas = 0.55 end -- it holds its engine up and waits for the light
	car:move(dt, x, z, look, { speed = speed, steer = steer, rpm = 0.16 + 0.62 * gas, gas = gas, burn = burn, pull = 0, gear = 1 })
	local seen = clamp(age / 0.3, 0, 1)
	if self.seen ~= seen then
		self.seen = seen
		car:fade(1 - seen)
	end
end

return House
