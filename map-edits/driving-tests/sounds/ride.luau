-- One ride in the simulator, and everything the vehicle's voice does during it, 60 times a second (for mix.py).
--   lune run ride.luau <vehicle> [phone|computer] [turbo] [straight] > ride.json
local process = require("@lune/process")
local serde = require("@lune/serde")
local Sim = require("../sim")
local Engines = require("../../../src/shared/Vehicle/Engines")
local key = process.args[1]
local flags = {}
for i = 2, #process.args do flags[process.args[i]] = true end

local v = Sim.vehicle(key, nil, Sim.worlds.flat())
local sheet, sim = v.spec, v.sim
local voice, box = Engines.voice(sheet.engine.sound, sheet), Engines.box(sheet.engine.sound, sheet)
if voice.fit then voice:fit({ turbo = flags.turbo and 0.8 or 0, straight = flags.straight }) end

-- start it, let it idle, two blips, pull away flat out, lift off, pull again, brake, idle
local plan = {
	{ 2.6, 0, 0 }, { 0.22, 0.9, 0, true }, { 0.75, 0, 0, true }, { 0.3, 1, 0, true }, { 1.0, 0, 0, true },
	{ 6.2, 1, 0 }, { 1.5, 0, 0 }, { 2.6, 1, 0 }, { 0.5, 0, 0 }, { 1.8, 0.55, 0 }, { 0.4, 0, 0 }, { 2.4, 0, 0.8 }, { 1.2, 0, 0 },
}
local out = { key = key, name = sheet.name, kind = sheet.engine.sound, row = voice.row, dull = voice.kind.dull, whistle = Engines.Whistle, frames = {}, shots = {} }
local t, dt, blip = 0, 1 / 60, 0
for _, step in plan do
	for _ = 1, math.floor(step[1] * 60 + 0.5) do
		local gas, brake, neutral = step[2], step[3], step[4]
		Sim.frame(v, dt, { gas = neutral and 0 or gas, brake = brake })
		local rim, n = 0, 0
		for _, w in sim.wheels do if not w.front then rim += w.omega * w.radius n += 1 end end
		local rpm, shifted = sim.engine / sim.redline, sim.shifted or 0
		local throttle = neutral and gas or sim.throttle
		if box and not neutral then
			box:update(dt, { rim = rim / n, road = sim.forward, throttle = throttle, air = sim.grounded == 0, reverse = sim.gear == -1 })
			rpm, shifted = box.rpm, box.shifted
		end
		-- the blips standing still: revved with the clutch in (the simulated car itself stays put)
		if neutral then blip = blip + ((gas > 0 and 0.8 * gas or 0) - blip) * (1 - math.exp(-(gas > 0 and 9 or 3.2) * dt)) rpm = math.max(rpm, sheet.engine.idle / sheet.engine.redline + blip) end
		local now = voice:update(dt, { rpm = rpm, throttle = throttle, on = true, shifted = shifted, nitro = 0, air = false }, not flags.computer)
		table.insert(out.frames, { rpm = rpm, gear = box and box.gear or sim.gear, speed = sim.forward, throttle = throttle, volume = table.clone(now.volume), rate = table.clone(now.speed), open = now.open, whistle = now.whistle, whistleSpeed = now.whistleSpeed })
		for _, s in now.shots do table.insert(out.shots, { t = t, id = s.shot.id, from = s.shot.from, to = s.shot.to, volume = s.shot.volume * s.volume, speed = s.shot.speed * s.speed }) end
		t += dt
	end
end
print(serde.encode("json", out))
