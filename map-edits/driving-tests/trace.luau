local process = require("@lune/process")
local Sim = require("./sim")
local key, every, secs = process.args[1], tonumber(process.args[2] or "6"), tonumber(process.args[3] or "5")
local v = Sim.vehicle(key, nil, Sim.worlds.flat())
for i = 1, 60 do Sim.frame(v, 1 / 60, {}) end
local last = 0
for i = 1, 60 * secs do
	Sim.frame(v, 1 / 60, { gas = 1 })
	if i % every == 0 then
		local s = v.sim
		local sp = Sim.speed(v)
		local sum = 0 for _, w in s.wheels do sum += w.Fx end
		print(string.format("t %.2f v %.1f a %.1f gear %d shift %.2f rpm %.0f thr %.2f cut %.2f Fx %.1f twist %.4f road %.2f drag %.1f", i / 60, sp, (sp - last) * 60 / every, s.gear, s.shiftLeft, s:rpm(), s.throttle, s.cut, sum, s.twist, sp / s.driveRadius * s.gearRatio[math.max(1, s.gear)] / s.redline, s.drag * sp * sp))
		last = sp
	end
end
