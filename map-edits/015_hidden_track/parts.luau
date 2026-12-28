--[[
  What changes on the map besides the rock, so the drag strip works with it (studs). Used by 015_hidden_track.luau.

  The return lane used to end on the Arena road, where the rock closes the view now. It turns off before: from (560, 403) it
  goes to (480, 435) and then straight on into the start area, inside. The arch, still the only way in from the street, goes
  9 studs north to make room for it.
]]
return function(roblox, map, ground)
	local V3, CF = roblox.Vector3.new, roblox.CFrame
	-- what was done to each thing, and how it was before (for verify.py)
	local changes, known = {}, {}
	local function look(p) return { p:GetFullName(), p:IsA("BasePart") and p.CFrame.Position or nil, p:IsA("BasePart") and p.Size or nil } end
	local function touch(p, what)
		local c = known[p]
		if c then c.what = c.what .. ", " .. what else c = { part = p, was = what ~= "new" and look(p) or nil, what = what } known[p] = c table.insert(changes, c) end
	end
	local function find(path)
		local at = map
		for name in string.gmatch(path, "[^/]+") do at = assert(at:FindFirstChild(name), "missing: " .. path) end
		return at
	end
	local function only(folder, name, x, y, z) -- the part of that name at that place
		local hit
		for _, p in find(folder):GetChildren() do
			if p.Name == name and p:IsA("BasePart") and (p.CFrame.Position - V3(x, y, z)).Magnitude < 0.06 then assert(not hit, "twice: " .. name) hit = p end
		end
		return assert(hit, string.format("not found: %s/%s at %.2f %.2f %.2f", folder, name, x, y, z))
	end
	local function shift(p, dx, dy, dz) touch(p, string.format("moved by %g, %g, %g", dx, dy, dz)) p.CFrame = p.CFrame + V3(dx, dy, dz) end
	local function span(p, axis, from, to) -- an upright box gets new ends along x or z
		local cf, s, c = p.CFrame, p.Size, p.CFrame.Position
		local right = math.abs(cf.RightVector[axis]) > 0.99
		assert(right or math.abs(cf.LookVector[axis]) > 0.99, "not upright: " .. p:GetFullName())
		touch(p, string.format("%s %g to %g", axis, from, to))
		p.Size = right and V3(to - from, s.Y, s.Z) or V3(s.X, s.Y, to - from)
		p.CFrame = cf - c + (axis == "X" and V3((from + to) / 2, c.Y, c.Z) or V3(c.X, c.Y, (from + to) / 2))
	end
	local function gone(p) touch(p, "removed") p.Parent = nil end
	local function new(from, name, size, cf, parent)
		local p = from:Clone()
		p.Name, p.Size, p.CFrame, p.Parent = name, size, cf, parent or from.Parent
		touch(p, "new")
		return p
	end

	local TRACK = "LosMochis_v4/10_Arrancones"
	local LANE = TRACK .. "/ArranconesPro/Regreso"

	-- 1. the return lane: straight up to x 560, 20 studs past the board with the results, then over to the start
	local lane = only(LANE, "CarrilRegreso", 798, 0.2, 403)
	local A, B = V3(560, 0, 403), V3(480, 0, 435)
	local way = B - A
	local turn = math.atan2(way.Z, -way.X) -- how far it bends to the left, for who drives back (toward -x)
	local function along(s) -- s studs after A: place and angle
		local on = way.Magnitude
		if s < 0 then return A - V3(s, 0, 0), 0 end
		if s <= on then return A + way * (s / on), turn end
		return V3(B.X - (s - on), 0, B.Z), 0
	end
	local function lying(p, angle, y) return CF.new(p.X, y, p.Z) * CF.Angles(0, angle, 0) end
	local thick, y = lane.Size.Y, lane.CFrame.Y -- (the pieces lie a hair lower where they overlap: no flicker)
	new(lane, "CarrilRegreso_Curva", V3(way.Magnitude, thick, 18), lying((A + B) / 2, turn, y - 0.01), nil)
	for _, p in { A, B } do -- round corners
		local disc = new(lane, "CarrilRegreso_Codo", V3(thick, 18, 18), CF.new(p.X, y - 0.005, p.Z) * CF.Angles(0, 0, math.pi / 2), nil)
		disc.Shape = roblox.Enum.PartType.Cylinder
	end
	new(lane, "CarrilRegreso_Salida", V3(B.X - 436, thick, 18), CF.new((B.X + 436) / 2, y, B.Z), nil)
	span(lane, "X", A.X, 1160)
	for i, x in { 551, 527, 503, 479, 455 } do -- the dashes go along
		local dash = only(LANE, "LineaRegreso", x, 0.425, 403)
		local p, angle = along(i * 24 - (575 - A.X))
		touch(dash, "along the new lane")
		dash.CFrame = lying(p, angle, dash.CFrame.Y)
	end
	-- its curb, on the side of the rock
	local curb = only(LANE, "OrillaRegreso", 778, 0.3, 393.6)
	local out = V3(way.Z, 0, -way.X).Unit * -9.4 -- to the north of the bend
	if out.Z > 0 then out = -out end
	local bend = 9.4 * math.tan(turn / 2)
	new(curb, "OrillaRegreso", V3(way.Magnitude, 0.6, 0.8), lying((A + B) / 2 + out - way.Unit * bend, turn, 0.3), nil)
	new(curb, "OrillaRegreso", V3(B.X - bend - 440, 0.6, 0.8), CF.new((B.X - bend + 440) / 2, 0.3, B.Z - 9.4), nil)
	span(curb, "X", A.X - bend, 1120)

	-- three yellow boards behind that curb show the bend from afar, to those who come back fast
	local board, pole = only(LANE, "LetreroRegreso", 1140, 9, 425), find(LANE .. "/PosteLetreroRegreso")
	for _, on in { -4, 22, 48 } do
		local p = A + way.Unit * on + out.Unit * 11.7
		local b = new(board, "LetreroCurva", V3(4.8, 2.8, 0.3), CF.lookAt(V3(p.X, 4.6, p.Z), V3(720, 4.6, 403)), nil)
		b.Color = roblox.Color3.fromRGB(255, 200, 20)
		local arrow = b:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel")
		arrow.Text, arrow.TextColor3 = "<<", roblox.Color3.fromRGB(20, 20, 22)
		local stick = new(pole, "PosteCurva", V3(0.4, 3.3, 0.4), CF.new(p.X - 0.35, 1.65, p.Z), nil)
		stick.CanCollide = false
	end

	-- 2. the arch, its sign and its barrier: 9 studs north
	for _, q in { { "ArcoPoste", 413, 7, 430 }, { "ArcoPoste", 437, 7, 430 }, { "ArcoViga", 425, 13.5, 430 }, { "Letrero", 425, 13.5, 428.8 } } do
		shift(only(TRACK, q[1], q[2], q[3], q[4]), 0, 0, -9)
	end
	local fence = TRACK .. "/Cerca_Arrancones"
	shift(only(fence, "Barrera", 438.2, 1.5, 430), 0, 0, -9)

	-- 3. signs. The one at the end of the lane hangs on the fence there and also shows the way out; "SOLO PILOTOS" stood
	-- outside, where the rock is: now whoever comes through the gap has it right in front.
	local sign = only(LANE, "LetreroRegreso2", 446, 6, 418)
	local text = sign:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel")
	assert(text.Text == "← ENTRADA", "the sign at the end of the lane says something else")
	touch(text, "new text")
	touch(sign, "on the fence")
	text.Text = "← A CORRER · A LA CIUDAD →"
	sign.Size = V3(18, 2.2, sign.Size.Z)
	sign.CFrame = sign.CFrame - sign.CFrame.Position + V3(411.9, 6, 440)
	gone(only(LANE, "PosteLetreroRegreso2", 446, 2.5, 418))
	local warning = only(fence, "Aviso", 411, 6.5, 438)
	local words = warning:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel")
	assert(words.Text == "SOLO PILOTOS · ENTRADA POR EL ARCO", "the sign on the fence says something else")
	touch(words, "new text")
	words.Text = "SOLO PILOTOS · ENTRADA POR EL ARCO →"
	shift(warning, 27.4, -0.5, -31)
	local post = find(LANE .. "/PosteLetreroRegreso")
	new(post, "PosteAviso", V3(0.4, 5, 0.4), CF.new(438.6, 2.5, 407), find(fence))

	-- 4. road and sidewalks end where the rock begins
	local roads, calles = "Roads", "LosMochis_v4/Calles"
	span(only(roads, "ArenaRoad_E_Line", 366.7, 0.425, 397.45), "X", 297.4, 372)
	span(only(roads, "ArenaRoad_E_Line", 366.7, 0.425, 398.55), "X", 297.4, 372)
	span(only(calles, "EdgeLine", 367, 0.425, 424.15), "X", 298, 350)
	local walk = "Q2_Calles/Banquetas"
	span(only(walk, "Banqueta", 346, 0.3, 430), "X", 290, 346)
	span(only(walk, "Bordillo", 346, 0.66, 426.3), "X", 290, 346)
	gone(only(walk, "Banqueta", 408, 0.3, 428))
	gone(only(walk, "Bordillo", 408, 0.66, 426.3))
	span(only(walk, "Banqueta", 438, 0.3, 381.5), "Z", 370, 412) -- across the old mouth of the lane
	span(only(walk, "Bordillo", 436.3, 0.66, 381.5), "Z", 370, 412)
	gone(only("Q2_Calles/Marcas", "Carril", 386.7, 0.425, 412))

	-- 5. six bushes stood where the rock is: they go to its foot, in the sand
	local dunes = find("LosMochis_v4/12_Dunas_ElIngenio")
	for _, b in { { 629.5, 385.7, 629.5, 372.5, 2 }, { 706, 383.5, 690, 351.5 }, { 768.5, 379.7, 795, 356 }, { 607.8, 381, 606.5, 366 }, { 681.5, 379.6, 675, 370.5 }, { 664.5, 386.8, 664.5, 373 } } do
		local n = 0
		local up = ground(b[3], b[4]) - ground(b[1], b[2], true)
		for _, p in dunes:GetChildren() do
			if p.Name == "Gobernadora" and math.abs(p.CFrame.X - b[1]) < 4 and math.abs(p.CFrame.Z - b[2]) < 4 then n += 1 shift(p, b[3] - b[1], up, b[4] - b[2]) end
		end
		assert(n == (b[5] or 3), string.format("bush at %g, %g: %d parts", b[1], b[2], n))
	end

	-- 6. the flag and the sign on top of the Loma de la Competencia: 12 studs away from the foot of the rock
	local DUNES = "LosMochis_v4/12_Dunas_ElIngenio"
	shift(only(DUNES, "AstaBandera", 642, 25.3, 376), 0, 0, -12)
	shift(only(DUNES, "BanderaMX", 642, 36.8, 378), 0, 0, -12)
	shift(only(DUNES, "BanderaMX", 642, 37.684, 381.4), 0, 0, -12)
	shift(only(DUNES, "BanderaMX", 642, 37.684, 384.8), 0, 0, -12)
	shift(only(DUNES, "LetreroLoma", 640, 13.44, 372), 0, ground(640, 360) - ground(640, 372, true), -12)

	-- 7. two streets lead up to the rock: yellow boards show from afar where the way goes on. Av. Centro Norte: to the left,
	-- into the dunes. The Arena road: to the left, through the gap. (No collision: a car that is late goes through them.)
	local streets = find("LosMochis_v4/Calles")
	local sample = find(LANE .. "/LetreroCurva")
	local function arrows(x, z, from) -- one board at x, z that looks at who comes from there
		local b = new(sample, "LetreroCurva", V3(7.6, 3.8, 0.3), CF.lookAt(V3(x, 4.7, z), V3(from.X, 4.7, from.Z)), streets)
		b.CanCollide = false
		local back = b.CFrame.LookVector * -0.35
		new(find(LANE .. "/PosteCurva"), "PosteCurva", V3(0.5, 3, 0.5), CF.new(x + back.X, 1.5, z + back.Z), streets)
	end
	for _, x in { 492, 510, 528 } do arrows(x, 371, V3(x, 0, 0)) end
	for _, p in { { 340.5, 421 }, { 351, 410 }, { 361.5, 399.5 } } do arrows(p[1], p[2], V3(150, 0, 410)) end
	local rent = "LosMochis_v4/13_Renta_OffRoad"
	local green = new(find(rent .. "/LetreroAvenida"), "LetreroDunas", V3(18, 3, 0.3), CF.lookAt(V3(510, 9.4, 371.5), V3(510, 9.4, 0)), streets)
	green.CanCollide = false
	green:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel").Text = "← DUNAS EL INGENIO"
	for _, x in { 503, 517 } do
		local stick = new(find(rent .. "/PosteAvenida"), "PosteDunas", V3(0.5, 10.6, 0.5), CF.new(x, 5.3, 371.95), streets)
		stick.CanCollide = false
	end

	-- 8. no stand-ins for the track (the simplified picture of a model which a phone shows while the real parts are too far
	-- away to be loaded): they were made with the old lane, and nobody should see the track from afar.
	for _, n in { "Cerca_Arrancones", "ArranconesPro", "Arrancones_v4_3" } do
		local m = find(TRACK .. "/" .. n)
		assert(m.LevelOfDetail == roblox.Enum.ModelLevelOfDetail.StreamingMesh, n)
		touch(m, "no stand-in")
		m.LevelOfDetail = roblox.Enum.ModelLevelOfDetail.Disabled
	end
	return changes
end
