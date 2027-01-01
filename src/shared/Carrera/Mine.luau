--[[
  DE CERO A STREAMER - Mine: my own run in a race, tied to what I really drive (client; Arranque/Run and Carrera/Race use it)
  How far one should be and how fast, and what every press was worth, is worked out in Carrera/Pace, by the same rules as for the
  rival. The vehicle does that speed (Physics: input.goal) with everything else as always: tires, springs, sounds, and the steering is
  all mine. Whoever brakes or hits something is where the vehicle is, and the run goes on from there.

    local mine = Mine.new(rules, strength, long, word)      word = what the gas pedal says: "CAMBIO", "ARRE"
    mine:frame(dt, far, speed, input, bottle)     in every frame, before the vehicle moves. far = studs from the line to its nose,
                                                  speed = studs/s, input as in Physics:step (and `press`: the gas was pressed anew)
    mine.call                                     for Lead.race; with due, after = seconds until the next two moments to press
    mine.news                                     what the last press was worth, once: { word, seconds off, good ones in a row }, or nil
    mine:lost(seconds, react)                     at the line: seconds lost on the way, and with the nitro
    mine.best                                     the perfect run with this strength
    mine.zone                                     { from, to }, parts of the way: here the nitro is worth all of it
    Mine.halt(input, speed, brake, turned, aside)     behind the line, while one doesn't see the road (the photo finish from the sky): it brakes
                                                  until it stands and keeps straight on; the thumb on the steering always comes first.
                                                  turned = how far it looks to the right of the way, aside = studs it is to the right

  No Roblox in here, so the tests can run a race without the game.
]]
local Pace = require(script.Parent.Pace)

local Mine = {}
Mine.__index = Mine

local clamp, min, max, abs, sin, floor = math.clamp, math.min, math.max, math.abs, math.sin, math.floor

Mine.Behind = 0.5     -- studs: a nose stands this far behind the line, and is exactly where it should be from NEAR on
local NEAR = 20
local HELD = 4        -- studs behind what it should be: something is in its way
local SPARE = 40      -- studs/s2: so much harder than the run itself it may pull to catch up
-- from what one sees to the press arriving here takes a moment on every phone. It is learned from one's own presses, and no press
-- counts as late because of it
Mine.Lag = 0.045
local LEARN, MOST = 0.2, 0.12

function Mine.new(rules, strength, long, word)
	local self = setmetatable({
		pace = Pace.new(rules, strength, long), best = Pace.best(rules, strength, long), strength = strength, word = word, heard = 0, call = {}, news = nil,
	}, Mine)
	self.pace.lag = Mine.Lag
	local from, to = Pace.window(rules, strength, long)
	self.zone, self.from = { from / long, to / long }, from
	self:show(nil)
	return self
end

function Mine:frame(dt, far, speed, input, bottle)
	local p = self.pace
	local gap = p.far - Mine.Behind * (1 - min(1, p.far / NEAR)) - far
	local braked = (input.brake or 0) > 0.3
	if braked or gap > HELD then p:at(max(0, far + Mine.Behind * (1 - clamp(far / NEAR, 0, 1)))) end
	local was = p.speed
	-- (the press that started it is not the first change)
	p:step(dt, input.press == true and p.t > 0.25, bottle ~= nil and bottle.on == true)
	input.goal = not braked and min(p.speed + clamp(gap * 4, -10, 10), speed + (max(0, (p.speed - was) / dt) + SPARE) * dt) or nil
	input.gas, input.hand = braked and 0 or 1, 0

	self.news = nil
	local said = p.said
	if said and said[3] ~= self.heard then
		self.heard = said[3]
		if said[1] ~= "nada" and abs(said[2]) < 0.2 then
			Mine.Lag = clamp(Mine.Lag + LEARN * said[2], 0, MOST)
			p.lag = Mine.Lag
		end
		self.news = { said[1], said[2], p.streak }
	end
	self:show(bottle)
end

function Mine:show(bottle)
	local p, c = self.pace, self.call
	local due = p.due[1]
	c.word, c.due, c.after, c.shifts, c.streak = self.word, due, p.due[2], p.shifts, p.streak
	c.nitro = p.far >= self.from and bottle ~= nil and not bottle.on and bottle.charge > 0.3
	if p.beat then
		c.glow = clamp(1.25 - abs(due) / 0.16, 0, 1)
		c.tact = (0.55 + (p.t - p.beat) / p.rules.beat * 2) % 1 -- (on the beat the leading front foot comes down)
	else
		c.glow = due and (due < 0 and 0.65 + 0.35 * sin(p.t * 40) or clamp(1.3 - due / 0.3, 0, 1)) or 0
		c.gear, c.last = p.gear, due == nil
		c.rpm = p.late and 0.96 + 0.04 * (floor(p.t * 14) % 2) or p.rpm
	end
end

-- (on the brake a vehicle that stands would roll back)
function Mine.halt(input, speed, brake, turned, aside)
	if abs(speed) > 3 then input.brake = max(input.brake or 0, brake) else input.brake, input.hand = 0, 1 end
	if abs(input.steer or 0) < 0.05 then input.steer = -clamp(2 * turned + 0.03 * aside, -0.35, 0.35) end
end

function Mine:lost(seconds, react) return Pace.lost(self.pace.missed, seconds, react, self.best) end

return Mine
