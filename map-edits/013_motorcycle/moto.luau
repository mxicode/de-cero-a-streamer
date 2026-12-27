-- The new motorcycle: a tall enduro / dual-sport bike, drawn from nothing with the shape tools (no brand).
-- Space of the chassis: +X right, +Y up, -Z forward, ground at y = -1.35, axles at (0, -0.15, -2.1) and (0, -0.15, 2.1),
-- tires 2.4 across. Those numbers are the ones the driving uses: they must stay.
--   Join (attribute) = what a part hangs on: "wheel", "fork" (steers), "hub" (steers and moves with the front wheel),
--   "swing" (rear swingarm); without it, it belongs to the frame.
local V = Vector3.new
local M = Enum.Material
local rgb = Color3.fromRGB

local STYLE = {
	paint = { M.SmoothPlastic, rgb(235, 110, 30), 0.06 },
	white = { M.SmoothPlastic, rgb(236, 236, 232), 0.03 },
	black = { M.SmoothPlastic, rgb(24, 24, 26), 0.02 },
	frame = { M.SmoothPlastic, rgb(34, 35, 38), 0.05 },
	rubber = { M.SmoothPlastic, rgb(27, 27, 28), 0 },
	seat = { M.Leather, rgb(30, 30, 32), 0 },
	engine = { M.Metal, rgb(92, 94, 99), 0.04 },
	dark = { M.Metal, rgb(46, 47, 50), 0.03 },
	alu = { M.Metal, rgb(168, 171, 176), 0.1 },
	chrome = { M.Metal, rgb(205, 207, 212), 0.25 },
	pipe = { M.Metal, rgb(150, 143, 134), 0.12 },
	spring = { M.SmoothPlastic, rgb(232, 178, 28), 0.05 },
	lamp = { M.Neon, rgb(255, 247, 224), 0 },
	red = { M.SmoothPlastic, rgb(150, 22, 20), 0 },
	amber = { M.SmoothPlastic, rgb(235, 130, 20), 0 },
	smoke = { M.Glass, rgb(38, 42, 48), 0.12, 0.35 },
	glass = { M.Glass, rgb(176, 196, 206), 0.35 },
	plate = { M.SmoothPlastic, rgb(240, 240, 236), 0 },
}

return function(S, only)
	local model = Instance.new("Model")
	model.Name = "Motoneta"
	local function put(name, style, shape, join, smooth)
		local st = STYLE[style]
		if type(shape) == "table" then shape = S.union(shape) end
		shape.Name = name
		shape.Material, shape.Color, shape.Reflectance, shape.Transparency = st[1], st[2], st[3], st[4] or 0
		if shape:IsA("PartOperation") then
			shape.UsePartColor = true
			shape.SmoothingAngle = smooth or 35
			shape.CollisionFidelity = Enum.CollisionFidelity.Box
		end
		shape.Anchored = true
		shape.CanCollide, shape.CanTouch, shape.CanQuery, shape.Massless = false, false, false, true
		if join then shape:SetAttribute("Join", join) end
		shape.Parent = model
		return shape
	end
	local function part(name, f) if not only or only[name] then f() end end

	---------------------------------------------------------------------
	-- Wheels. Front: big and narrow, rear: smaller rim and fatter tire
	---------------------------------------------------------------------
	local function wheel(z, wide, rim, sides, knobs)
		local at = V(0, -0.15, z)
		local h = wide / 2
		local base = 1.115
		local body = S.turned(at, { { -h, base - 0.13 }, { -h * 0.62, base - 0.035 }, { 0, base }, { h * 0.62, base - 0.035 }, { h, base - 0.13 } }, sides)
		local tread = {}
		local function knob(a, x, w, len, tilt, r)
			local cf = CFrame.new(at) * CFrame.Angles(a, 0, 0) * CFrame.new(x, r, 0) * CFrame.Angles(0, 0, tilt)
			table.insert(tread, S.block(V(w, 0.2, len), cf))
		end
		for i = 1, knobs do
			local a = i / knobs * math.pi * 2
			local half = math.pi / knobs
			-- two in the middle, then one on each shoulder, half a step further
			knob(a, -h * 0.27, h * 0.44, 0.15, 0, 1.1)
			knob(a, h * 0.27, h * 0.44, 0.15, 0, 1.1)
			knob(a + half, -h * 0.8, h * 0.5, 0.17, 0.42, 1.045)
			knob(a + half, h * 0.8, h * 0.5, 0.17, -0.42, 1.045)
		end
		local hole = S.turned(at, { { -1, rim }, { 1, rim } }, sides)
		put("Cubierta", "rubber", S.cut(body, { hole }), "wheel", 30)
		put("Tacos", "rubber", tread, "wheel", 10)

		-- rim: a ring with a groove in the middle
		local rh = wide * 0.36
		local outer = S.turned(at, { { -rh, rim + 0.03 }, { rh, rim + 0.03 } }, sides)
		local inner = S.turned(at, { { -1, rim - 0.075 }, { 1, rim - 0.075 } }, sides)
		put("Rim", "black", S.cut(outer, { inner }), "wheel", 28)
		-- hub and crossed spokes
		put("Maza", "alu", S.stack(at - V(rh + 0.02, 0, 0), Vector3.xAxis, { { 0, 0.26 }, { 0.03, 0.42 }, { 0.06, 0.42 }, { 0.09, 0.25 }, { rh * 2 - 0.05, 0.25 }, { rh * 2 - 0.02, 0.42 }, { rh * 2 + 0.01, 0.42 }, { rh * 2 + 0.04, 0.26 } }, 12), "wheel", 30)
		local metal = {}
		local n = 20
		for i = 1, n do
			local side = i % 2 == 0 and 1 or -1
			local a = i / n * math.pi * 2
			-- neighbours on the same side cross each other, one a little further out so that they do not touch
			local over = math.floor(i / 2) % 2 == 0
			local cross = (over and 1 or -1) * 0.42
			local from = at + V(side * rh * (over and 0.93 or 0.76), math.cos(a) * 0.17, math.sin(a) * 0.17)
			local to = at + V(side * (over and 0.055 or 0.02), math.cos(a + cross) * (rim - 0.05), math.sin(a + cross) * (rim - 0.05))
			table.insert(metal, S.stick(from, to, 0.034, 3))
		end
		put("Rayo", "alu", metal, "wheel", 30)
	end
	part("front wheel", function() wheel(-2.1, 0.37, 0.9, 28, 18) end)
	part("rear wheel", function() wheel(2.1, 0.47, 0.83, 28, 18) end)

	-- brake discs, and the sprocket of the chain on the other side of the rear wheel
	local function disc(at, x, r, inside, holes)
		local c = at + V(x, 0, 0)
		local ring = S.turned(c, { { -0.014, r }, { 0.014, r } }, 26)
		local cuts = { S.turned(c, { { -0.2, inside }, { 0.2, inside } }, 18) }
		for i = 1, holes do
			local a = i / holes * math.pi * 2
			local rr = (r + inside) / 2 + (i % 2 == 0 and 0.03 or -0.03)
			table.insert(cuts, S.stick(c + V(-0.1, math.cos(a) * rr, math.sin(a) * rr), c + V(0.1, math.cos(a) * rr, math.sin(a) * rr), 0.05, 5))
		end
		local out = { S.cut(ring, cuts) }
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			table.insert(out, S.bar(c + V(0, math.cos(a) * 0.12, math.sin(a) * 0.12), c + V(0, math.cos(a) * (inside + 0.02), math.sin(a) * (inside + 0.02)), 0.02, 0.07, Vector3.xAxis:Cross(V(0, math.cos(a), math.sin(a)))))
		end
		return out
	end
	part("discs", function()
		put("Disco", "chrome", disc(V(0, -0.15, -2.1), -0.205, 0.43, 0.29, 10), "wheel", 25)
		put("Disco", "chrome", disc(V(0, -0.15, 2.1), 0.245, 0.36, 0.24, 8), "wheel", 25)
		-- sprocket
		local c = V(-0.25, -0.15, 2.1)
		local teeth = { S.cut(S.turned(c, { { -0.018, 0.44 }, { 0.018, 0.44 } }, 24), { S.turned(c, { { -0.2, 0.31 }, { 0.2, 0.31 } }, 16) }) }
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			table.insert(teeth, S.bar(c + V(0, math.cos(a) * 0.1, math.sin(a) * 0.1), c + V(0, math.cos(a) * 0.32, math.sin(a) * 0.32), 0.025, 0.08, Vector3.xAxis:Cross(V(0, math.cos(a), math.sin(a)))))
		end
		put("Corona", "dark", teeth, "wheel", 25)
	end)

	---------------------------------------------------------------------
	-- Front fork: leans back 27 degrees. P(s, x) = a point on its tubes, s studs up from the axle
	---------------------------------------------------------------------
	local rake = math.rad(27)
	local up, ahead = V(0, math.cos(rake), math.sin(rake)), V(0, math.sin(rake), -math.cos(rake))
	local foot = V(0, -0.15, -2.1) - ahead * 0.1
	local function P(s, x, f) return foot + up * s + V(x or 0, 0, 0) + ahead * (f or 0) end
	local function both(f) f(1) f(-1) end
	part("fork", function()
		local legs, tubes, boots, clamps = {}, {}, {}, {}
		both(function(k)
			local x = 0.3 * k
			table.insert(legs, S.stack(P(-0.16, x), up, { { 0, 0.17 }, { 0.05, 0.2 }, { 1.38, 0.2 }, { 1.4, 0.24 }, { 1.5, 0.24 } }, 12))
			table.insert(legs, S.block(V(0.14, 0.34, 0.26), CFrame.fromMatrix(P(0.0, x, 0.06), Vector3.xAxis, up)))
			table.insert(tubes, S.stick(P(1.2, x), P(2.8, x), 0.15, 12))
			local folds = {}
			for i = 0, 10 do table.insert(folds, { i * 0.072, i % 2 == 0 and 0.225 or 0.285 }) end
			table.insert(boots, S.stack(P(1.32, x), up, folds, 9))
			table.insert(clamps, S.stick(P(2.14, x), P(2.28, x), 0.24, 12))
			table.insert(clamps, S.stick(P(2.62, x), P(2.74, x), 0.24, 12))
		end)
		table.insert(legs, S.stick(V(-0.42, -0.15, -2.1), V(0.42, -0.15, -2.1), 0.12, 6)) -- axle
		-- brake caliper on the left leg
		table.insert(legs, S.block(V(0.13, 0.36, 0.2), CFrame.fromMatrix(P(0.34, -0.225, -0.16), Vector3.xAxis, up)))
		put("Horquilla", "alu", legs, "hub", 40)
		put("Column", "chrome", tubes, "fork", 40)
		put("Fuelle", "black", boots, "fork", 30)
		for _, s in ipairs({ 2.21, 2.68 }) do
			table.insert(clamps, S.hull({ P(s - 0.05, 0.3, 0.09), P(s - 0.05, -0.3, 0.09), P(s + 0.05, 0.3, 0.09), P(s + 0.05, -0.3, 0.09), P(s - 0.05, 0.3, -0.09), P(s - 0.05, -0.3, -0.09), P(s + 0.05, 0.3, -0.09), P(s + 0.05, -0.3, -0.09),
				P(s - 0.05, 0.12, -0.26), P(s - 0.05, -0.12, -0.26), P(s + 0.05, 0.12, -0.26), P(s + 0.05, -0.12, -0.26) }))
		end
		put("Tijas", "alu", clamps, "fork", 35)
	end)

	---------------------------------------------------------------------
	-- Handlebar, grips, levers, hand guards, mirrors, dash
	---------------------------------------------------------------------
	part("bars", function()
		local bar, grips, levers, guards = {}, {}, {}, {}
		local C = V(0, 2.5, -0.71)
		both(function(k)
			local function m(x, y, z) return V(x * k, y, z) end
			table.insert(bar, S.stick(m(0.11, 2.24, -0.78), m(0.11, 2.5, -0.71), 0.12, 8)) -- risers
			table.insert(bar, S.tube({ V(0, C.Y, C.Z), m(0.24, 2.5, -0.71), m(0.32, 2.53, -0.712), m(0.46, 2.68, -0.71), m(0.56, 2.72, -0.695), m(0.86, 2.74, -0.62), m(1.3, 2.76, -0.5) }, 0.085, 8))
			table.insert(grips, S.stack(m(0.88, 2.741, -0.614), (m(1.32, 2.762, -0.494) - m(0.88, 2.741, -0.614)).Unit, { { 0, 0.21 }, { 0.035, 0.21 }, { 0.045, 0.145 }, { 0.44, 0.145 }, { 0.45, 0.17 }, { 0.475, 0.16 } }, 10))
			table.insert(grips, S.block(V(0.13, 0.15, 0.17), CFrame.new(m(0.8, 2.72, -0.65)))) -- switches
			table.insert(levers, S.tube({ m(0.78, 2.71, -0.72), m(0.92, 2.69, -0.84), m(1.28, 2.71, -0.72) }, 0.05, 6))
			-- hand guard: a curved shell in front of the fingers
			local function rib(x, z, h) return { m(x, 2.72 - h, z), m(x, 2.72 + h, z + 0.03), m(x, 2.72 + h, z + 0.075), m(x, 2.72 - h, z + 0.045) } end
			table.insert(guards, S.loft({ rib(0.68, -0.86, 0.07), rib(0.84, -1.0, 0.13), rib(1.08, -1.02, 0.145), rib(1.28, -0.9, 0.12), rib(1.4, -0.72, 0.06) }))
			table.insert(bar, S.stick(m(1.3, 2.76, -0.5), m(1.4, 2.74, -0.66), 0.05, 6))
		end)
		table.insert(bar, S.stick(V(-0.42, 2.64, -0.705), V(0.42, 2.64, -0.705), 0.06, 8))
		put("Handlebar", "dark", bar, "fork", 40)
		put("Punos", "rubber", grips, "fork", 40)
		put("Palancas", "alu", levers, "fork", 40)
		put("PaintManos", "paint", guards, "fork", 45)
	end)
	part("mirrors", function()
		local arms, glass = {}, {}
		both(function(k)
			local function m(x, y, z) return V(x * k, y, z) end
			table.insert(arms, S.tube({ m(0.74, 2.74, -0.66), m(0.8, 3.0, -0.72), m(0.93, 3.17, -0.72) }, 0.05, 6))
			local function oval(w, h, n) local o = {} for i = 1, n do local a = i / n * math.pi * 2 table.insert(o, { math.cos(a) * w, math.sin(a) * h }) end return o end
			local shell, face = {}, {}
			for _, q in ipairs(oval(0.23, 0.135, 12)) do
				table.insert(shell, m(1.02 + q[1], 3.24 + q[2], -0.7)) table.insert(shell, m(1.02 + q[1] * 0.7, 3.24 + q[2] * 0.7, -0.82))
				table.insert(face, m(1.02 + q[1] * 0.88, 3.24 + q[2] * 0.88, -0.71)) table.insert(face, m(1.02 + q[1] * 0.88, 3.24 + q[2] * 0.88, -0.69))
			end
			table.insert(arms, S.hull(shell))
			table.insert(glass, S.hull(face))
		end)
		put("Espejos", "black", arms, "fork", 40)
		put("Mirror", "glass", glass, "fork", 20)
	end)

	---------------------------------------------------------------------
	-- Headlight mask and front fender
	---------------------------------------------------------------------
	part("mask", function()
		-- a flat face with bevelled sides that wrap back around the fork
		local function level(y, w, z, d) return { V(w * 0.66, y, z), V(-w * 0.66, y, z), V(w, y, z + 0.13), V(-w, y, z + 0.13), V(w * 0.97, y, z + d), V(-w * 0.97, y, z + d) } end
		put("FrontShield", "paint", S.loft({ level(1.73, 0.17, -1.3, 0.2), level(1.88, 0.29, -1.375, 0.3), level(2.05, 0.355, -1.39, 0.4), level(2.3, 0.365, -1.34, 0.46), level(2.47, 0.31, -1.265, 0.4), level(2.6, 0.22, -1.18, 0.26) }), "fork", 22)
		-- small dark screen on top
		put("Cupula", "smoke", S.loft({ { V(0.25, 2.46, -1.24), V(-0.25, 2.46, -1.24), V(0.27, 2.45, -1.13), V(-0.27, 2.45, -1.13), V(0.23, 2.46, -1.2), V(-0.23, 2.46, -1.2) },
			{ V(0.19, 2.72, -1.12), V(-0.19, 2.72, -1.12), V(0.225, 2.71, -1.03), V(-0.225, 2.71, -1.03), V(0.18, 2.72, -1.08), V(-0.18, 2.72, -1.08) }, { V(0.1, 2.9, -1.01), V(-0.1, 2.9, -1.01), V(0.125, 2.89, -0.95), V(-0.125, 2.89, -0.95), V(0.09, 2.9, -0.98), V(-0.09, 2.9, -0.98) } }), "fork", 30)
		-- lamp: a black frame with the glass in it
		local function face(w, h, z, t) local o = {} for i = 1, 12 do local a = (i - 0.5) / 12 * math.pi * 2 local x, y = math.cos(a), math.sin(a)
			x, y = math.sign(x) * math.abs(x) ^ 0.6 * w, math.sign(y) * math.abs(y) ^ 0.6 * h
			table.insert(o, V(x, 2.13 + y, z + y * 0.22)) table.insert(o, V(x, 2.13 + y, z + y * 0.22 + t)) end return o end
		put("Bisel", "black", S.hull(face(0.245, 0.17, -1.435, 0.12)), "fork", 40)
		put("Headlight", "lamp", S.hull(face(0.205, 0.13, -1.46, 0.1)), "fork", 40)
		-- dash
		put("Tablero", "black", S.hull({ V(-0.2, 2.6, -1.02), V(0.2, 2.6, -1.02), V(-0.17, 2.52, -0.84), V(0.17, 2.52, -0.84), V(-0.2, 2.68, -1.0), V(0.2, 2.68, -1.0), V(-0.17, 2.6, -0.82), V(0.17, 2.6, -0.82) }), "fork", 20)
	end)
	part("front fender", function()
		local function rib(z, y, w, t) return { V(-w, y - 0.07, z), V(w, y - 0.07, z), V(-w, y - 0.02, z), V(w, y - 0.02, z), V(-w * 0.55, y + t * 0.75, z), V(w * 0.55, y + t * 0.75, z), V(0, y + t, z) } end
		put("FrontFender", "paint", S.loft({ rib(-0.92, 1.55, 0.16, 0.05), rib(-1.2, 1.63, 0.24, 0.07), rib(-1.5, 1.68, 0.285, 0.08), rib(-1.85, 1.7, 0.31, 0.09), rib(-2.2, 1.69, 0.31, 0.09), rib(-2.55, 1.65, 0.285, 0.085), rib(-2.85, 1.59, 0.235, 0.075), rib(-3.1, 1.52, 0.17, 0.055), rib(-3.28, 1.46, 0.08, 0.03) }), "fork", 40)
	end)

	---------------------------------------------------------------------
	-- Frame
	---------------------------------------------------------------------
	part("frame", function()
		local head = P(2.45, 0, -0.17)
		local f = { S.stick(head - up * 0.3, head + up * 0.3, 0.27, 12) }
		table.insert(f, S.tube(S.curve({ head + up * 0.12, V(0, 1.72, -0.35), V(0, 1.42, 0.22), V(0, 1.0, 0.5) }, 2), 0.17)) -- backbone
		table.insert(f, S.tube(S.curve({ head - up * 0.2, V(0, 1.0, -0.76), V(0, 0.1, -0.66), V(0, -0.3, -0.54) }, 2), 0.15)) -- down tube
		both(function(k)
			local function m(x, y, z) return V(x * k, y, z) end
			table.insert(f, S.tube(S.curve({ m(0.02, -0.22, -0.57), m(0.2, -0.44, -0.4), m(0.22, -0.48, 0.3), m(0.24, -0.2, 0.6), m(0.25, 0.45, 0.62), m(0.2, 1.0, 0.44) }, 2), 0.12, 6)) -- cradle
			table.insert(f, S.tube({ m(0.16, 1.3, 0.24), m(0.25, 1.32, 1.0), m(0.23, 1.46, 1.95) }, 0.1, 6)) -- seat rails
			table.insert(f, S.stick(m(0.25, 0.55, 0.64), m(0.25, 1.32, 1.6), 0.09, 6))
		end)
		put("Cuadro", "frame", f, nil, 40)
	end)

	---------------------------------------------------------------------
	-- Engine: one tall cylinder with fins
	---------------------------------------------------------------------
	part("engine", function()
		local case = { S.panel({ { -0.46, 0.14 }, { -0.52, -0.12 }, { -0.36, -0.4 }, { 0.32, -0.42 }, { 0.64, -0.12 }, { 0.56, 0.18 }, { 0.1, 0.32 }, { -0.4, 0.3 } }, function() return 0.27 end, 0.54) }
		table.insert(case, S.rod(V(-0.4, -0.06, -0.14), V(0.4, -0.06, -0.14), 0.62))
		table.insert(case, S.rod(V(-0.36, -0.02, 0.34), V(0.38, -0.02, 0.34), 0.44))
		put("Motor", "engine", case, nil, 35)
		local covers = {}
		both(function(k)
			table.insert(covers, S.turned(V(0.44 * k, -0.06, -0.14), k > 0 and { { -0.06, 0.29 }, { 0.02, 0.29 }, { 0.06, 0.24 } } or { { -0.06, 0.24 }, { -0.02, 0.29 }, { 0.06, 0.29 } }, 20))
			for i = 1, 6 do local a = i / 6 * math.pi * 2 table.insert(covers, S.stick(V(0.4 * k, -0.06 + math.cos(a) * 0.3, -0.14 + math.sin(a) * 0.3), V(0.475 * k, -0.06 + math.cos(a) * 0.3, -0.14 + math.sin(a) * 0.3), 0.075, 6)) end
		end)
		table.insert(covers, S.turned(V(0.4, -0.02, 0.36), { { -0.05, 0.2 }, { 0.02, 0.2 }, { 0.05, 0.16 } }, 18))
		put("Tapas", "alu", covers, nil, 35)
		-- cylinder, leaning forward
		local base = CFrame.new(0, 0.26, -0.15) * CFrame.Angles(math.rad(9), 0, 0)
		local barrel = { S.block(V(0.4, 0.95, 0.42), base * CFrame.new(0, 0.42, 0)) }
		for i = 0, 7 do table.insert(barrel, S.hull((function() local o = {} for _, q in ipairs({ { 0.33, 0.24 }, { 0.24, 0.34 }, { -0.24, 0.34 }, { -0.33, 0.24 }, { -0.33, -0.24 }, { -0.24, -0.34 }, { 0.24, -0.34 }, { 0.33, -0.24 } }) do
			local grow = i > 4 and 1.06 or 1
			table.insert(o, base * V(q[1] * grow, 0.1 + i * 0.09, q[2] * grow)) table.insert(o, base * V(q[1] * grow, 0.135 + i * 0.09, q[2] * grow)) end return o end)())) end
		put("Cilindro", "dark", barrel, nil, 25)
		local head = { S.block(V(0.5, 0.16, 0.5), base * CFrame.new(0, 0.86, 0)), S.rod(base * V(-0.27, 0.93, 0), base * V(0.27, 0.93, 0), 0.32) }
		table.insert(head, S.rod(base * V(0.24, 0.6, -0.1), base * V(0.34, 0.6, -0.1), 0.2))
		put("Culata", "alu", head, nil, 35)
		-- spark plug with its cable, and the kick starter
		put("Bujia", "black", { S.stick(base * V(-0.24, 0.8, -0.05), base * V(-0.42, 0.86, -0.08), 0.09, 6), S.tube(S.curve({ base * V(-0.4, 0.86, -0.08), V(-0.42, 1.3, -0.12), V(-0.2, 1.42, 0.1), V(-0.12, 1.36, 0.3) }, 2), 0.045, 5) }, nil, 45)
		put("Patada", "alu", { S.stick(V(0.42, 0.0, 0.36), V(0.5, 0.0, 0.36), 0.13, 8), S.tube({ V(0.47, 0.0, 0.36), V(0.44, 0.34, 0.5), V(0.42, 0.62, 0.62) }, 0.065, 6), S.stick(V(0.4, 0.62, 0.62), V(0.44, 0.65, 0.42), 0.075, 6) }, nil, 40)
		-- carburetor, intake, air box
		local dark = { S.stick(V(0, 1.0, 0.04), V(0, 1.04, 0.62), 0.24, 10), S.block(V(0.24, 0.32, 0.2), CFrame.new(0, 0.98, 0.26)) }
		table.insert(dark, S.panel({ { 0.56, 0.95 }, { 0.52, 1.28 }, { 1.3, 1.32 }, { 1.22, 1.03 }, { 0.95, 0.88 } }, function() return 0.23 end, 0.46))
		put("CajaAire", "black", dark, nil, 30)
	end)

	part("skid", function()
		local function rib(z, y, w) return { V(-w, y, z), V(w, y, z), V(-w, y - 0.035, z - 0.01), V(w, y - 0.035, z - 0.01) } end
		local plate = S.loft({ rib(-0.75, 0.16, 0.17), rib(-0.7, -0.22, 0.25), rib(-0.48, -0.48, 0.3), rib(0.3, -0.54, 0.3), rib(0.5, -0.46, 0.26) })
		put("Cubrecarter", "alu", { plate, S.bar(V(-0.3, -0.42, -0.42), V(-0.3, -0.46, 0.3), 0.03, 0.16), S.bar(V(0.3, -0.42, -0.42), V(0.3, -0.46, 0.3), 0.03, 0.16) }, nil, 30)
	end)

	---------------------------------------------------------------------
	-- Exhaust
	---------------------------------------------------------------------
	part("exhaust", function()
		local path = S.curve({ V(0.12, 1.0, -0.36), V(0.19, 1.0, -0.66), V(0.23, 0.76, -0.85), V(0.28, 0.42, -0.82), V(0.38, 0.27, -0.55), V(0.43, 0.36, -0.12), V(0.45, 0.5, 0.36), V(0.49, 0.66, 0.85) }, 3)
		put("Header", "pipe", S.tube(path, 0.15, 10), nil, 45)
		local a, b = V(0.49, 0.645, 0.8), V(0.52, 1.16, 2.28)
		local cf = CFrame.lookAt(a, b)
		local len = (b - a).Magnitude
		local function ring(t, w, h) local o = {} for i = 1, 14 do local g = i / 14 * math.pi * 2 table.insert(o, cf * V(math.cos(g) * w, math.sin(g) * h, -t * len)) end return o end
		put("Mofle", "alu", S.loft({ ring(0, 0.08, 0.08), ring(0.14, 0.13, 0.16), ring(0.24, 0.15, 0.185), ring(0.9, 0.15, 0.185) }), nil, 40)
		put("MofleTapa", "black", { S.loft({ ring(0.895, 0.155, 0.19), ring(0.96, 0.14, 0.17), ring(1.0, 0.1, 0.12) }), S.stick(cf * V(0, 0, -len * 0.98), cf * V(0, 0, -len * 1.05), 0.13, 10) }, nil, 40)
		put("Cubrecalor", "black", S.loft({ (function() local o = {} for _, q in ipairs({ { 0.17, -0.1 }, { 0.19, 0 }, { 0.17, 0.12 }, { 0.12, 0.12 }, { 0.12, -0.1 } }) do table.insert(o, cf * V(q[1], q[2], -len * 0.32)) end return o end)(),
			(function() local o = {} for _, q in ipairs({ { 0.17, -0.1 }, { 0.19, 0 }, { 0.17, 0.12 }, { 0.12, 0.12 }, { 0.12, -0.1 } }) do table.insert(o, cf * V(q[1], q[2], -len * 0.74)) end return o end)() }), nil, 40)
	end)

	---------------------------------------------------------------------
	-- Swingarm, shock, chain
	---------------------------------------------------------------------
	part("swing", function()
		local arm = {}
		both(function(k)
			local function rib(z, y, h, x) return { V(x * k - 0.05, y - h, z), V(x * k + 0.05, y - h, z), V(x * k - 0.05, y + h, z), V(x * k + 0.05, y + h, z) } end
			table.insert(arm, S.loft({ rib(0.48, 0.02, 0.11, 0.3), rib(0.95, 0, 0.15, 0.34), rib(1.5, -0.08, 0.11, 0.36), rib(2.28, -0.15, 0.09, 0.36) }))
			table.insert(arm, S.block(V(0.05, 0.2, 0.3), CFrame.new(0.42 * k, -0.15, 2.1)))
		end)
		table.insert(arm, S.block(V(0.62, 0.2, 0.16), CFrame.new(0, -0.02, 0.76)))
		table.insert(arm, S.stick(V(-0.36, 0.02, 0.55), V(0.36, 0.02, 0.55), 0.2, 10))
		table.insert(arm, S.stick(V(-0.5, -0.15, 2.1), V(0.5, -0.15, 2.1), 0.12, 6))
		-- rear caliper
		table.insert(arm, S.block(V(0.12, 0.2, 0.34), CFrame.new(0.27, 0.13, 1.88) * CFrame.Angles(math.rad(-35), 0, 0)))
		put("Basculante", "alu", arm, "swing", 35)
		-- chain around both sprockets
		local chain = {}
		local x = -0.25
		local function link(a, b) table.insert(chain, S.bar(a, b, 0.06, 0.07)) end
		link(V(x, 0.15, 0.4), V(x, 0.29, 2.06))
		link(V(x, -0.13, 0.4), V(x, -0.59, 2.06))
		for i = 0, 8 do
			local a, b = i / 9 * math.pi, (i + 1) / 9 * math.pi
			link(V(x, -0.15 + math.cos(a) * 0.44, 2.1 + math.sin(a) * 0.44), V(x, -0.15 + math.cos(b) * 0.44, 2.1 + math.sin(b) * 0.44))
		end
		put("Cadena", "dark", chain, "swing", 25)
		put("CubreCadena", "black", S.loft({ { V(-0.31, 0.24, 0.8), V(-0.19, 0.24, 0.8), V(-0.31, 0.28, 0.8), V(-0.19, 0.28, 0.8) }, { V(-0.31, 0.36, 1.9), V(-0.19, 0.36, 1.9), V(-0.31, 0.4, 1.9), V(-0.19, 0.4, 1.9) }, { V(-0.3, 0.3, 2.3), V(-0.2, 0.3, 2.3), V(-0.3, 0.33, 2.3), V(-0.2, 0.33, 2.3) } }), "swing", 30)
	end)
	part("shock", function()
		local top, low = V(0, 1.0, 0.52), V(0, 0.06, 0.68)
		local coil, dir = {}, (low - top).Unit
		local len = (low - top).Magnitude
		-- a coil: two turns of its thread are enough for the eye to see a spring
		for i = 0, 6 do
			local c = top + dir * (0.2 + i * (len - 0.36) / 6)
			table.insert(coil, S.stack(c - dir * 0.032, dir, { { 0, 0.27 }, { 0.02, 0.335 }, { 0.045, 0.335 }, { 0.065, 0.27 } }, 9))
		end
		local spring = put("Amortiguador", "spring", coil, nil, 30)
		local body = put("Amortiguador2", "dark", S.stack(top, dir, { { 0, 0.2 }, { 0.11, 0.2 }, { 0.12, 0.36 }, { 0.17, 0.36 }, { 0.18, 0.2 }, { 0.45, 0.2 }, { 0.46, 0.13 }, { len - 0.18, 0.13 }, { len - 0.17, 0.36 }, { len - 0.12, 0.36 }, { len - 0.11, 0.18 }, { len, 0.18 } }, 9), nil, 35)
		for _, p in ipairs({ spring, body }) do
			p:SetAttribute("Join", "arm")
			p:SetAttribute("A", top)
			p:SetAttribute("B", low)
			p:SetAttribute("Share", 0.25)
		end
	end)

	---------------------------------------------------------------------
	-- Bodywork
	---------------------------------------------------------------------
	part("tank", function()
		-- its measurements along the bike, rounded between them
		local list = S.curve({ V(-0.74, 1.66, 2.08), V(-0.6, 1.47, 2.2), V(-0.35, 1.33, 2.24), V(-0.08, 1.28, 2.18), V(0.16, 1.28, 2.04), V(0.36, 1.32, 1.86), V(0.46, 1.38, 1.76) }, 2)
		local wide = S.curve({ V(0.17, 0, 0), V(0.33, 0, 0), V(0.42, 0, 0), V(0.42, 0, 0), V(0.35, 0, 0), V(0.26, 0, 0), V(0.18, 0, 0) }, 2)
		local rings = {}
		for i, q in ipairs(list) do
			local z, yb, h, w, o = q.X, q.Y, q.Z - q.Y, wide[i].X, {}
			for k = 0, 15 do
				-- an egg on its thin end: round on top, flatter at the knees
				local a = (k + 0.5) / 16 * math.pi * 2
				local x, y = math.sin(a), math.cos(a)
				x = math.sign(x) * math.abs(x) ^ 0.8
				y = y > 0 and 0.42 + 0.58 * y ^ 0.85 or 0.42 - 0.42 * (-y) ^ 0.7
				table.insert(o, V(x * w, yb + y * h, z))
			end
			table.insert(rings, o)
		end
		put("PaintTanque", "paint", S.loft(rings), nil, 60)
		put("Tapon", "black", S.stack(V(0, 2.18, -0.3), V(0, 1, 0.08).Unit, { { 0, 0.25 }, { 0.1, 0.25 }, { 0.115, 0.22 }, { 0.12, 0.15 }, { 0.15, 0.14 } }, 14), nil, 40)
	end)
	-- a cover on both sides with a crease along it: list = { z, bottom, crease, top, x at the bottom, at the crease, at the top }
	local function cover(list, thick)
		local out = {}
		both(function(k)
			local rings = {}
			for _, q in ipairs(list) do
				local z, yb, yc, yt, xb, xc, xt = table.unpack(q)
				table.insert(rings, { V(xb * k, yb, z), V(xc * k, yc, z), V(xt * k, yt, z), V((xb - thick) * k, yb, z), V((xt - thick) * k, yt, z) })
			end
			table.insert(out, S.loft(rings))
		end)
		return out
	end
	-- a stripe lying on the part of a cover above (or below) its crease, between two shares of its height
	local function stripe(list, above, from, to, first, last)
		local out = {}
		both(function(k)
			local rings = {}
			for i = first, last do
				local z, yb, yc, yt, xb, xc, xt = table.unpack(list[i])
				local a, b = V(xc * k, yc, z), above and V(xt * k, yt, z) or V(xb * k, yb, z)
				local off = V(0.012 * k, 0, 0)
				local lo, hi = a:Lerp(b, type(from) == "table" and from[i - first + 1] or from), a:Lerp(b, type(to) == "table" and to[i - first + 1] or to)
				table.insert(rings, { lo + off, hi + off, lo - off * 2, hi - off * 2 })
			end
			table.insert(out, S.loft(rings))
		end)
		return out
	end
	part("shrouds", function()
		local list = { { -1.3, 1.2, 1.32, 1.46, 0.57, 0.6, 0.575 }, { -1.16, 0.98, 1.36, 1.68, 0.555, 0.63, 0.55 }, { -0.88, 0.86, 1.42, 1.88, 0.525, 0.625, 0.505 }, { -0.5, 1.02, 1.54, 2.0, 0.49, 0.575, 0.45 }, { -0.16, 1.32, 1.63, 1.93, 0.455, 0.49, 0.42 }, { 0.12, 1.52, 1.66, 1.78, 0.4, 0.415, 0.39 } }
		put("PaintDeflector", "paint", cover(list, 0.05), nil, 20)
		put("Franja", "white", stripe(list, true, { 0.12, 0.1, 0.08, 0.1, 0.2 }, { 0.42, 0.5, 0.56, 0.6, 0.62 }, 2, 6), nil, 20)
		put("Franja2", "black", stripe(list, false, { 0.12, 0.1, 0.1, 0.15 }, { 0.5, 0.62, 0.6, 0.55 }, 2, 5), nil, 20)
		local inner = {}
		both(function(k) table.insert(inner, S.panel({ { -0.45, 1.8 }, { -0.92, 1.72 }, { -1.0, 1.25 }, { -0.86, 1.02 }, { -0.5, 1.12 } }, function() return 0.42 * k end, 0.18)) end)
		put("Radiador", "black", inner, nil, 25)
	end)
	part("seat", function()
		local function rib(z, y, w, t) local o = {} for _, q in ipairs({ { 0, 0 }, { 0.5, -0.012 }, { 0.82, -0.05 }, { 1, -0.12 }, { 0.98, -t }, { 0.7, -t - 0.02 } }) do table.insert(o, V(q[1] * w, y + q[2], z)) if q[1] > 0 then table.insert(o, V(-q[1] * w, y + q[2], z)) end end return o end
		put("Asiento", "seat", S.loft({ rib(0.1, 1.97, 0.13, 0.3), rib(0.27, 1.82, 0.2, 0.36), rib(0.5, 1.67, 0.28, 0.3), rib(0.8, 1.6, 0.34, 0.25), rib(1.15, 1.6, 0.36, 0.24), rib(1.5, 1.66, 0.34, 0.24), rib(1.85, 1.77, 0.28, 0.22), rib(2.1, 1.85, 0.21, 0.18), rib(2.2, 1.86, 0.13, 0.12) }), nil, 45)
	end)
	part("side panels", function()
		local list = { { 0.28, 1.0, 1.22, 1.47, 0.3, 0.33, 0.3 }, { 0.5, 0.78, 1.15, 1.44, 0.32, 0.385, 0.325 }, { 0.82, 0.76, 1.16, 1.42, 0.335, 0.41, 0.35 }, { 1.2, 0.96, 1.25, 1.44, 0.34, 0.4, 0.36 }, { 1.55, 1.2, 1.36, 1.5, 0.335, 0.365, 0.345 }, { 1.85, 1.42, 1.49, 1.56, 0.325, 0.335, 0.325 } }
		put("PaintCostado", "paint", cover(list, 0.05), nil, 20)
		put("PlacaLateral", "white", { stripe(list, true, 0, { 0.72, 0.78, 0.76, 0.6 }, 2, 5)[1], stripe(list, true, 0, { 0.72, 0.78, 0.76, 0.6 }, 2, 5)[2], unpack(stripe(list, false, 0, { 0.6, 0.72, 0.66, 0.4 }, 2, 5)) }, nil, 20)
	end)
	part("tail", function()
		local function rib(z, y, w, t, drop) return { V(-w, y - drop, z), V(w, y - drop, z), V(-w, y, z), V(w, y, z), V(-w * 0.55, y + t, z), V(w * 0.55, y + t, z) } end
		put("RearFender", "paint", S.loft({ rib(1.3, 1.46, 0.3, 0.05, 0.1), rib(1.75, 1.55, 0.31, 0.06, 0.12), rib(2.2, 1.67, 0.295, 0.06, 0.12), rib(2.65, 1.79, 0.255, 0.055, 0.1), rib(3.0, 1.865, 0.19, 0.04, 0.07), rib(3.2, 1.89, 0.13, 0.025, 0.045), rib(3.3, 1.895, 0.07, 0.012, 0.03) }), nil, 40)
		-- black underside that carries plate and lamps
		local low = { S.loft({ rib(1.45, 1.36, 0.25, 0.04, 0.08), rib(2.2, 1.53, 0.24, 0.04, 0.1), rib(2.75, 1.68, 0.2, 0.04, 0.08) }) }
		table.insert(low, S.hull({ V(-0.1, 1.66, 2.55), V(0.1, 1.66, 2.55), V(-0.1, 1.7, 2.78), V(0.1, 1.7, 2.78), V(-0.12, 1.02, 3.02), V(0.12, 1.02, 3.02), V(-0.12, 1.0, 3.08), V(0.12, 1.0, 3.08) }))
		both(function(k) table.insert(low, S.stick(V(0.1 * k, 1.42, 2.84), V(0.4 * k, 1.42, 2.84), 0.05, 6)) end)
		put("BaseTrasera", "black", low, nil, 35)
		put("TailLight", "red", S.hull({ V(-0.17, 1.62, 2.86), V(0.17, 1.62, 2.86), V(-0.15, 1.77, 2.92), V(0.15, 1.77, 2.92), V(-0.15, 1.61, 3.02), V(0.15, 1.61, 3.02), V(-0.13, 1.76, 3.06), V(0.13, 1.76, 3.06) }), nil, 20)
		local tilt = CFrame.new(0, 1.19, 3.07) * CFrame.Angles(math.rad(-20), 0, 0)
		put("Placa", "plate", S.block(V(0.56, 0.32, 0.03), tilt), nil)
	end)
	part("signals", function()
		local amber, stalks = {}, {}
		both(function(k)
			table.insert(amber, S.turned(V(0.47 * k, 1.42, 2.84), { { -0.08, 0.05 }, { -0.03, 0.075 }, { 0.03, 0.075 }, { 0.08, 0.05 } }, 12))
		end)
		put("Direccional", "amber", amber, nil, 40)
		local front = {}
		both(function(k)
			table.insert(front, S.turned(V(0.47 * k, 1.98, -1.22), { { -0.08, 0.05 }, { -0.03, 0.075 }, { 0.03, 0.075 }, { 0.08, 0.05 } }, 12))
			table.insert(stalks, S.stick(V(0.26 * k, 1.98, -1.2), V(0.42 * k, 1.98, -1.22), 0.05, 6))
		end)
		put("Direccional", "amber", front, "fork", 40)
		put("Brazos", "black", stalks, "fork", 40)
	end)
	part("cables", function()
		local c = {}
		-- front brake hose: from the lever, in front of the dash, down the left leg
		table.insert(c, S.tube(S.curve({ V(0.8, 2.72, -0.7), V(0.5, 2.6, -1.12), V(0.05, 2.35, -1.02), V(-0.28, 2.05, -1.02), V(-0.36, 1.6, -1.18) }, 3), 0.04, 5))
		table.insert(c, S.tube(S.curve({ V(-0.8, 2.72, -0.7), V(-0.55, 2.62, -1.08), V(-0.16, 2.35, -0.98), V(-0.12, 2.0, -0.92) }, 3), 0.04, 5))
		put("Cables", "black", c, "fork", 50)
	end)
	part("pegs", function()
		local steel = {}
		both(function(k)
			table.insert(steel, S.block(V(0.42, 0.06, 0.18), CFrame.new(0.68 * k, 0.03, 0.42)))
			for i = -2, 2 do table.insert(steel, S.block(V(0.03, 0.05, 0.18), CFrame.new((0.68 + i * 0.09) * k, 0.075, 0.42))) end
			table.insert(steel, S.bar(V(0.24 * k, -0.08, 0.5), V(0.5 * k, 0.02, 0.42), 0.09, 0.1))
		end)
		table.insert(steel, S.tube({ V(0.44, -0.02, 0.3), V(0.52, -0.08, -0.1), V(0.56, 0.0, -0.34) }, 0.05, 6)) -- brake pedal
		table.insert(steel, S.tube({ V(-0.44, 0.1, 0.24), V(-0.5, 0.12, -0.1), V(-0.6, 0.13, -0.12) }, 0.05, 6)) -- gear lever
		table.insert(steel, S.tube({ V(-0.34, -0.36, 0.48), V(-0.46, -0.28, 1.0), V(-0.44, -0.2, 1.62) }, 0.07, 6)) -- side stand, folded
		put("Estribos", "dark", steel, nil, 35)
	end)
	return model
end
