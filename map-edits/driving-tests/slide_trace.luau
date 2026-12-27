-- One slide step by step: what the driver's hands and feet do.   lune run slide_trace.luau Resortera asphalt 60 [stick] [seconds] [hand 0/1] [full]
local process = require("@lune/process")
local Sim = require("./sim")
local key, surface, sp = process.args[1] or "Resortera", process.args[2] or "asphalt", tonumber(process.args[3] or "60")
local stick, seconds, hand = tonumber(process.args[4] or "1"), tonumber(process.args[5] or "3"), tonumber(process.args[6] or "1")
local a, attr = Sim.Layouts[key].attr, nil
if process.args[7] == "full" then      -- all the upgrades the garage sells for it
	attr = { MaxSpeed = math.floor(a.MaxSpeed * 1.33 + 0.5), Accel = a.Accel * 1.55 }
	local lift = ({ Toro = 0.4, Pony = 0.4, Resortera = 0.5, Raptor = 1, MamalonaUsada = 1, RazerXP = 0.6, Razer = 0.6, Canam = 0.6, Arenero = 0.6, Cuatrimoto = 0.5 })[key]
	if lift then attr.Grip, attr.BaseRideHeight, attr.RideHeight = 1.22, a.RideHeight, a.RideHeight + lift end
end
local v = Sim.vehicle(key, attr, Sim.worlds.flat(surface), { speed = sp })
for _ = 1, 45 do Sim.frame(v, 1 / 60, { gas = math.clamp((sp - Sim.speed(v)) * 0.5, 0, 1) }) end
local x = 0
print("time  slide  aim want | speed steer  rim ->want | gas gear rpm | loss asked over mix feet | yaw rate, sideways g")
for i = 1, seconds * 60 do
	x = math.min(stick, x + 5 / 60)
	v.sim.guarded = 0
	Sim.frame(v, 1 / 60, { steer = x, gas = 1, hand = hand, assist = 1 })
	local s, p = v.sim, v.sim.pilot
	local w = s.wheels[#s.wheels]
	if i % 4 == 0 or i < 12 then
		print(string.format("%.2f  %4.0f %4.0f %4.0f | %3.0f %5.0f  %3.0f %3.0f | %.2f %d %.2f | %5.1f %5.1f %5.0f %.1f %.1f %s| %.2f %.2f", i / 60, math.deg(p.angle), math.deg(p.aim), math.deg(p.want), vector.magnitude(v.vel), math.deg(s.steer),
			w.omega * w.radius, p.rim, p.foot or -1, s.gear, s.engine / s.redline, p.loss, p.speedAsked, math.deg(p.over), p.mix, p.feet, s.guarded > 0 and "GUARD " or "", -vector.dot(v.ang, v.up), p.side / 42)
			.. (hand > 0 and "" or string.format(" | cut %.2f spin %.1f/%.1f more %.1f, front slip %.0f of %.0f", s.cut, w.slipRatio / w.kappaPeak, p.spin, p.more, math.deg(s.wheels[1].slipAngle), math.deg(s.wheels[1].peakNow or 0))))
	end
end
