-- The nitro bottle and its button (src/shared/Vehicle/Nitro.luau): taps, holding, braking, filling up.   lune run bottle.luau
local Nitro = require("../../src/shared/Vehicle/Nitro")
local HZ = 1 / 60
local bad, n = 0, 0
local function check(name, ok, text)
	n += 1
	if not ok then bad += 1 end
	print((ok and "ok   " or "!!!  ") .. name .. (text and "  (" .. text .. ")" or ""))
end
local TIME, FILL = 3, 20
-- runs `seconds`; `f(t)` gives { held, gas, brake, fun }; returns how long it burned
local function run(b, seconds, f)
	local burned = 0
	for i = 1, math.floor(seconds / HZ + 0.5) do
		local q = f(i * HZ)
		if b:update(HZ, { time = TIME, recharge = FILL, held = q[1], gas = q[2] or 0, brake = q[3] or 0, fun = q[4] or 0 }) then burned += HZ end
	end
	return burned
end
local function near(a, b, by) return math.abs(a - b) <= (by or 0.05) end
local T = "%.2f s"

local b = Nitro.new()
check("a new one is full and closed", b.charge == 1 and not b.on and b:ready())
local t = run(b, 5, function(t) return { t < 0.12, 1 } end)
check("a tap burns the whole bottle", near(t, TIME) and b.opened == 1 and b.closed == 1 and near(b.burnt, 1), string.format(T, t))
check("and it starts to fill up again", b.charge > 0.02 and b.charge < 0.15, string.format("%.2f", b.charge))

b = Nitro.new()
t = run(b, 3, function(t) return { t < 1.2, 1 } end)
check("held for 1.2 s: burns that long", near(t, 1.2), string.format(T, t))
check("the rest stays in", b.charge > 0.6 and b.charge < 0.72, string.format("%.2f", b.charge))
t = run(b, 1, function(t) return { t < 0.6, 1 } end)
check("and can be used right away", near(t, 0.6), string.format(T, t))

b = Nitro.new()
t = run(b, 8, function() return { true, 1 } end)
check("held on and on: once, until it is empty", near(t, TIME) and b.opened == 1, string.format("%.2f s, opened %d", t, b.opened))
check("it stays closed until the button is pressed again", not b.on)

b = Nitro.new()
-- phone: the thumb goes from NITRO back to the gas, a moment in the air
t = run(b, 4, function(t) return { t < 0.15, (t < 0.15 or t > 0.45) and 1 or 0 } end)
check("a tap, and the thumb takes 0.3 s back to the gas: keeps burning", near(t, TIME), string.format(T, t))
b = Nitro.new()
t = run(b, 4, function(t) return { t < 0.15, t < 0.15 and 1 or 0 } end)
check("a tap, and no thumb on the gas: closes soon", t < 0.7 and b.charge > 0.75, string.format("%.2f s, %.2f left", t, b.charge))
b = Nitro.new()
t = run(b, 2, function(t) return { t < 1.5, 1, t > 0.5 and 1 or 0 } end)
check("braking closes it", near(t, 0.5), string.format(T, t))
b = Nitro.new()
t = run(b, 1, function(t) return { true, 0, 1 } end)
check("it doesn't open on the brake", t == 0)

b = Nitro.new()
b.charge = 0.15
t = run(b, 0.3, function() return { true, 1 } end)
check("nearly empty: doesn't open", t == 0 and not b:ready())
b.charge, b.was = 0.5, false
t = run(b, 3, function(t) return { t < 0.1, 1 } end)
check("half full: burns half as long", near(t, TIME / 2), string.format(T, t))

b = Nitro.new()
b.charge = 0
run(b, FILL / 2, function() return { false, 1 } end)
check("fills up in " .. FILL .. " s", near(b.charge, 0.5, 0.01), string.format("half after %.0f s: %.2f", FILL / 2, b.charge))
b.charge = 0
run(b, FILL / Nitro.Fun, function() return { false, 1, 0, 1 } end)
check("faster while sliding or flying", near(b.charge, 1, 0.01), string.format("full after %.0f s", FILL / Nitro.Fun))
b.charge = 0.2
b:rest(8, FILL)
check("and while it is parked", near(b.charge, 0.6, 0.01))

b = Nitro.new()
t = run(b, 6, function(t) return { (t * 5) % 1 < 0.5, 1 } end)
check("mashing the button: one long burst, then only when there is enough again", b.opened <= 3, string.format("%.2f s in 6 s, opened %d times", t, b.opened))
b = Nitro.new()
t = run(b, 4, function(t) return { t < 0.1 or (t > 0.8 and t < 1.6), 1 } end)
check("a tap, then held for a while: closes when it is let go", near(t, 1.6), string.format("%.2f s", t))
print(bad == 0 and "RESULT: OK (" .. n .. " checks)" or "RESULT: " .. bad .. " PROBLEMS")
