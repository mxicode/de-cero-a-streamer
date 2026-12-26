local process = require("@lune/process")
local Sim = require("./sim")
local keys = process.args[1] and { process.args[1] } or Sim.Layouts.order
local function f1(x) return string.format("%.1f", x) end
local function f2(x) return string.format("%.2f", x) end
for _, key in keys do
	print("==== " .. key)
	-- 1. rest
	do
		local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { drop = 0.3 })
		local y0 = -v.sim.groundY
		local maxV = 0
		for i = 1, 240 do Sim.frame(v, 1 / 60, {}) if i > 150 then maxV = math.max(maxV, vector.magnitude(v.vel), vector.magnitude(v.ang)) end end
		print(string.format("rest: height %.3f (design %.3f) pitch %.2f roll %.2f moved %.3f residual motion %.5f", v.pos.y, y0, Sim.pitch(v), Sim.roll(v), math.sqrt(v.pos.x ^ 2 + v.pos.z ^ 2), maxV))
	end
	-- 2. launch
	do
		local v = Sim.vehicle(key, nil, Sim.worlds.flat())
		for i = 1, 60 do Sim.frame(v, 1 / 60, {}) end
		local marks, dist, top, gears, maxPitch, minPitch = {}, nil, 0, 1, 0, 0
		local t92
		local t0 = v.t
		local peakA, last = 0, 0
		for i = 1, 60 * 16 do
			Sim.frame(v, 1 / 60, { gas = 1 })
			local s = Sim.speed(v)
			peakA = math.max(peakA, (s - last) * 60) last = s
			for _, m in { 30, 60, 100 } do if s >= m and not marks[m] then marks[m] = v.t - t0 end end
			if not dist and -v.pos.z > 524 then dist = v.t - t0 end
			if s > v.spec.maxSpeed * 0.92 and not t92 then t92 = v.t - t0 end
			top = math.max(top, s) maxPitch = math.max(maxPitch, Sim.pitch(v)) gears = math.max(gears, v.sim.gear)
		end
		print(string.format("launch: 0-30 %s 0-60 %s 0-100 %s | 92%% of max %s | top %.1f of %d | 524 studs %s | peak accel %.0f | squat %.1f deg | gears %d drift %.2f", marks[30] and f2(marks[30]) or "-", marks[60] and f2(marks[60]) or "-", marks[100] and f2(marks[100]) or "-", t92 and f2(t92) or "NEVER", top, v.spec.maxSpeed, dist and f2(dist) or "-", peakA, maxPitch, gears, v.pos.x))
		-- 3. brake
		local z0, t1, s0 = v.pos.z, v.t, Sim.speed(v)
		local minp, lockMax = 0, 0
		while Sim.speed(v) > 0.5 and v.t - t1 < 10 do Sim.frame(v, 1 / 60, { brake = 1 }) minp = math.min(minp, Sim.pitch(v)) for _, w in v.sim.wheels do lockMax = math.max(lockMax, -w.slipRatio) end end
		print(string.format("brake: %.0f-0 in %.2f s, %.0f studs, %.0f studs/s2 | dive %.1f deg | x drift %.2f | worst lock %.2f", s0, v.t - t1, z0 - v.pos.z, s0 / (v.t - t1), minp, v.pos.x, lockMax))
	end
	-- 4. steady cornering
	for _, sp in { 30, 60, 90 } do
		local v = Sim.vehicle(key, nil, Sim.worlds.flat(), { speed = sp })
		if sp < v.spec.maxSpeed then
			local maxRoll, maxBeta = 0, 0
			local sumR, sumA, sumB, sumS, n = 0, 0, 0, 0, 0
			local minLoad = 1e9
			for i = 1, 60 * 5 do
				local s = Sim.speed(v)
				local gas = math.clamp((sp - s) * 0.4, 0, 1)
				Sim.frame(v, 1 / 60, { gas = gas, steer = math.min(1, i / 10) })
				maxRoll = math.max(maxRoll, math.abs(Sim.roll(v))) maxBeta = math.max(maxBeta, math.abs(v.sim.beta))
				if i > 150 then
					local yr = math.abs(vector.dot(v.ang, v.up))
					local sv = vector.magnitude(v.vel)
					sumR += sv / math.max(yr, 1e-3) sumA += sv * yr sumB += v.sim.beta sumS += sv n += 1
				end
				for _, w in v.sim.wheels do minLoad = math.min(minLoad, w.N / w.N0) end
			end
			print(string.format("corner @%d: settled speed %.0f radius %.0f lat %.0f studs/s2, beta %.1f deg (max %.1f), roll max %.1f, min wheel load %.2f, esc %s", sp, sumS / n, sumR / n, sumA / n, math.deg(sumB / n), math.deg(maxBeta), maxRoll, minLoad, tostring(v.sim.esc)))
		end
	end
end
