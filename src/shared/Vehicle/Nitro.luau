--[[
  DE CERO A STREAMER - Nitro: the bottle and its button (plain numbers, no Roblox parts: runs in the tests)

    local bottle = Nitro.new()
    local on = bottle:update(dt, { time, recharge, held, gas, brake, fun, dry })      every frame while driving
        time      seconds of nitro in a full bottle          recharge   seconds to fill it up again
        held      the button is down                         gas, brake 0..1
        fun       0..1: sliding, flying, on the back wheel: it fills up faster
        dry       it doesn't fill up at all: in a race everybody has one bottle
    bottle:rest(seconds, recharge)      it was parked that long
    bottle.charge      0..1 how full                 bottle.on       the valve is open
    bottle.opened      how many times it opened      bottle.closed   ... and closed
    bottle.burnt       what the last time took, 1 = a full bottle
    bottle:ready()     is there enough to open it?

  For the player: hold the button and it burns until you let go; what is left stays in. A quick tap burns all of it, with
  the thumb back on the gas. Braking, or taking the foot off the gas, closes it. What it does to the vehicle is in Physics.
]]

local Nitro = {}
Nitro.__index = Nitro

Nitro.Least = 0.2      -- how full it has to be to open it
local TAP = 0.35       -- seconds: shorter is a tap
local GRACE = 0.45     -- seconds the thumb has to get back to the gas after a tap
local BRAKED = 0.1
local WAIT = 0.5       -- seconds until it starts filling up again
Nitro.Fun = 4          -- how much faster it fills up while the vehicle does something worth watching

function Nitro.new()
	return setmetatable({ charge = 1, on = false, opened = 0, closed = 0, burnt = 0, down = 0, tapped = false, loose = 0, wait = 0, was = false }, Nitro)
end

function Nitro:ready() return self.charge >= Nitro.Least end

function Nitro:close()
	if not self.on then return end
	self.on, self.tapped, self.wait = false, false, WAIT
	self.closed += 1
end

function Nitro:update(dt, s)
	local held, braked = s.held == true, s.brake > BRAKED
	local pressed = held and not self.was
	self.was = held
	if pressed and not self.on and self:ready() and not braked then
		self.on, self.tapped, self.down, self.loose, self.burnt = true, false, 0, 0, 0
		self.opened += 1
	elseif pressed and self.on then
		self.tapped, self.down = false, 0 -- pressed again while it burns: another tap changes nothing, holding takes over
	end
	if self.on then
		if held then self.down += dt
		elseif not self.tapped then
			if self.down >= TAP then self:close() else self.tapped = true end
		end
	end
	if self.on then
		self.loose = (held or s.gas > 0.05) and 0 or self.loose + dt
		local burn = math.min(self.charge, dt / s.time)
		self.charge -= burn
		self.burnt += burn
		if self.charge <= 1e-6 or braked or self.loose > GRACE then
			if self.charge <= 1e-6 then self.charge = 0 end
			self:close()
		end
	elseif self.wait > 0 then self.wait -= dt
	elseif not s.dry then self.charge = math.min(1, self.charge + dt / s.recharge * (1 + (Nitro.Fun - 1) * math.clamp(s.fun or 0, 0, 1))) end
	return self.on
end

function Nitro:rest(seconds, recharge)
	self:close()
	self.was = false
	self.charge = math.min(1, self.charge + seconds / recharge)
end

return Nitro
