--!native
--[[
  Edit 021: the new stretch, x 956 to 1232, along the beach: barriers with the sponsors, strings over the strip, lamps, a crowd on both
  sides, pickups, a stand, a cart and tables under umbrellas. People, pickups, carts and lamps are copies of those of the first half
  (edits 018 to 020 shaped them), turned a little, in other shirts and in another order.
]]
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, rgb = B.C, roblox.Color3.fromRGB
	local Neon, Metal, Fabric, Font = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Fabric, Enum.Font
	local NOCOL = { CanCollide = false }
	require("../019_arrancones/helpers")(K, roblox, B) -- (from it: what hangs over the strip, boards)
	local live = K.find("LosMochis_v4/10_Arrancones/Arrancones_Vivos")
	local place = K.model(live, "Tramo_Playa")
	local SOUTH, NORTH = 507.6, 437.5 -- the same lines as in the first half
	local FIRST, LAST = 978.9, 1228.9 -- the straight barriers, one every 10
	local function turned(x, y, z, a) return CF.new(x, y, z) * CF.Angles(0, a or 0, 0) end

	-------------------------------------------------------------- barriers
	local walls = K.model(place, "Barreras")
	local old = live.Barreras
	local block, eye, boards, names = nil, nil, {}, {}
	for _, p in old:GetChildren() do
		if p.Name == "Barrera" and math.abs(p.CFrame.X - 515) < 0.6 and p.CFrame.Z > 500 then block = p end
		if p.Name == "Foco" and p.CFrame.Z > 500 then eye = eye or p end
		if p.Name == "Patrocinador" then
			local text, south = K.label(p).Text, p.CFrame.Z > 470
			if not boards[text .. tostring(south)] then boards[text .. tostring(south)] = p end
			if not table.find(names, text) then table.insert(names, text) end
		end
	end
	table.sort(names)
	assert(block and eye and #names == 8, "barriers look different: " .. #names)
	local function barrier(x, z, a, paint) -- a = how far it is turned out of the line along x
		local p = B.copy(block, turned(x, 0, z, a) * CF.new(-block.CFrame.X, 0, -block.CFrame.Z), walls)
		p.Color = paint
		return p
	end
	local function light(x, z, side, a)
		local y = eye.CFrame.Y
		K.part(walls, "Foco", eye.Size, turned(x, 0, z, a) * CF.new(4.4, y, side * 0.42), eye.Color, Neon, NOCOL)
	end
	-- two more of them live here by the sea
	local BEACH = { { "MARISCOS EL CAPI", rgb(20, 108, 190), rgb(255, 255, 255) }, { "COCOS LA PALMA", rgb(40, 150, 80), rgb(255, 244, 200) } }
	local function sponsor(x, z, south, i)
		local side = south and -1 or 1
		local own = BEACH[i]
		local from = boards[(own and names[1] or names[(i - 3) % #names + 1]) .. tostring(south)] or boards[names[(i - 3) % #names + 1] .. tostring(not south)] or boards[names[1] .. tostring(south)]
		if (from.CFrame.Z > 470) ~= south then for k, p in boards do if (p.CFrame.Z > 470) == south then from = p break end end end
		local p = B.copy(from, CF.new(x - from.CFrame.X, 0, z - (from.CFrame.Z - side * 0.475)), walls)
		local label = K.label(p)
		if own then label.Text, label.TextColor3, p.Color = own[1], own[3], own[2]
		else
			local real = boards[names[(i - 3) % #names + 1] .. "true"] or boards[names[(i - 3) % #names + 1] .. "false"]
			label.Text, label.TextColor3, p.Color = K.label(real).Text, K.label(real).TextColor3, real.Color
		end
		return p.Color
	end
	local plain = { C.concrete, C.white, C.cyan }
	for s, z in { SOUTH, NORTH } do
		local south, side = s == 1, s == 1 and -1 or 1
		for k = 0, 25 do
			local x = FIRST + 10 * k
			local paint = plain[(k + s) % 3 + 1]
			if k % 2 == s % 2 then paint = sponsor(x, z, south, (k // 2 + (s - 1) * 5) % 10 + 1) end
			barrier(x, z, 0, paint) light(x, z, side, 0)
		end
		-- from the high wall they come in at an angle, so nobody runs into the end of one; where the high walls begin again one stands across
		local wall = south and 515.6 or 428.9
		local x1, x2 = 946.0, FIRST - 4.9
		local a = math.atan2(z - wall, x2 - x1)
		for k = 0, 2 do
			local u = (k + 0.5) / 3
			local x, zz = x1 + (x2 - x1) * u, wall + (z - wall) * u
			barrier(x, zz, -a, k % 2 == 0 and C.red or C.white) light(x, zz, side, -a)
		end
		K.part(walls, "LuzLinea", V3((x2 - x1) / math.cos(a) - 0.4, 0.16, 0.16), turned((x1 + x2) / 2, 3.11, (wall + z) / 2, -a), C.red, Neon, NOCOL)
		local across = barrier(LAST + 4.35, z + side * -5.0, math.pi / 2, C.red)
		assert(math.abs(across.CFrame.X - 1233.25) < 0.02, "the last barrier stands somewhere else")
		K.box(walls, "LuzLinea", x2 + 0.2, LAST + 4.9, 3.03, 3.19, z - 0.08, z + 0.08, south and rgb(255, 60, 160) or rgb(60, 200, 255), Neon, NOCOL)
	end

	-------------------------------------------------------------- what hangs over the strip: first a cloth with a word for who races, then bulbs and flags
	local over = K.model(place, "Encima")
	local hs, hn, HIGH = SOUTH + 2.2, NORTH - 1.9, 18.4
	local masts = { 975, 1013, 1051, 1089, 1127, 1165, 1203 }
	for i, x in masts do
		for _, z in { hs, hn } do K.round(over, "PosteAlto", x, 0, z, HIGH + 0.4, 0.42, C.steel, Metal, NOCOL) end
		local a, b = V3(x, HIGH, hn), V3(x, HIGH, hs)
		if i == 1 then
			for _, y in { 13.9, 17.7 } do K.part(over, "Cable", V3(0.09, 0.09, hs - hn), CF.new(x, y, (hs + hn) / 2), C.black, nil, NOCOL) end
			local cloth = K.box(over, "Manta", x - 0.05, x + 0.05, 14.0, 17.6, 455, 489, C.white, Fabric, NOCOL)
			K.sign(cloth, "Left", "¡PÍSALE, YA MERO!", C.red, { far = 420, font = Font.LuckiestGuy, high = 0.08, lit = true })
		elseif i % 2 == 0 then B.bulbs(over, a, b, 2.0, 12)
		elseif i % 4 == 3 then B.papers(over, a, b, 2.2, 15)
		else B.checkers(over, a, b, 2.2, 18) end
	end

	-------------------------------------------------------------- lamps: copies of a mast on each side
	local lamps = K.model(place, "Lamparas")
	local function mast(fx, fz, x, z, y)
		local n, way = 0, CF.new(x - fx, y, z - fz)
		for _, p in live.Lamparas:GetChildren() do
			local low, high = B.ends(p)
			if (low + high) / 2 > fx - 5 and (low + high) / 2 < fx + 5 and ((p:IsA("Model") and p:FindFirstChildWhichIsA("BasePart") or p).CFrame.Z > 470) == (fz > 470) then
				B.copy(p, way, lamps) n += 1
			end
		end
		assert(n == 10, "a mast has " .. n .. " pieces")
	end
	for _, x in { 994, 1092, 1190 } do mast(590, 512.2, x, 512.4, 0) end
	for _, x in { 1040, 1141 } do mast(646, 433.2, x, 433.2, 0) end

	-------------------------------------------------------------- people
	local shirts = { rgb(236, 236, 232), rgb(58, 108, 180), rgb(190, 38, 44), rgb(232, 190, 60), rgb(58, 128, 80), rgb(140, 78, 150), rgb(236, 128, 60), rgb(120, 160, 192), rgb(232, 110, 150), rgb(24, 60, 110), rgb(40, 180, 190), rgb(250, 236, 180), rgb(34, 34, 40) }
	local people = 0
	local function middle(m) -- where somebody or something stands
		local sum, n = V3(0, 0, 0), 0
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then sum += p.CFrame.Position n += 1 end end
		if m:IsA("BasePart") then return m.CFrame.Position end
		return sum / n
	end
	local function dress(m)
		local was = m.Camisa.Color
		local new = B.pick(shirts)
		if math.abs(new.R - was.R) + math.abs(new.G - was.G) + math.abs(new.B - was.B) < 0.1 then new = B.pick(shirts) end
		for _, p in m:GetChildren() do if p:IsA("PartOperation") and p.UsePartColor and p.Color == was then p.Color = new end end
	end
	-- copies a group that belongs together: from its own place (ax, az) to x, z
	local function group(list, ax, az, x, z, a, y, parent)
		local way = turned(x, y or 0, z, a) * CF.new(-ax, 0, -az)
		local made = {}
		for _, m in list do
			local q = B.copy(m, way, parent)
			if q:HasTag("Gente") then
				assert(not q:GetAttribute("Ruta"), "somebody who walks")
				people += 1
				if q.Name ~= "Hija" then dress(q) end
			end
			table.insert(made, q)
		end
		return made
	end
	local function shuffled(list)
		for i = #list, 2, -1 do local j = 1 + math.floor(B.chance() * i * 0.99999) list[i], list[j] = list[j], list[i] end
		return list
	end

	-- south: behind the barrier, the closer to the line the more
	local south = K.model(place, "Publico_Sur")
	local row = {}
	for _, m in live.Publico_Sur:GetChildren() do
		if m.Name ~= "Hija" then
			local unit = { m }
			if m.Name == "Hombros" then for _, h in live.Publico_Sur:GetChildren() do if h.Name == "Hija" then table.insert(unit, h) end end end
			table.insert(row, unit)
		end
	end
	shuffled(row)
	local posts = {}
	for _, x in masts do table.insert(posts, V3(x, 0, hs)) end
	for _, x in { 994, 1092, 1190 } do table.insert(posts, V3(x, 0, 512.4)) end
	for _, x in { 1056, 1156 } do table.insert(posts, V3(x, 0, 516.3)) end
	local function free(x, z) for _, p in posts do if math.abs(p.X - x) < 1.8 and math.abs(p.Z - z) < 1.8 then return false end end return true end
	local x, n = 981, 0
	while x < 1227 and n < #row do
		local z = 510.9 + 0.7 * B.chance()
		if free(x, z) then
			n += 1
			local at = middle(row[n][1])
			group(row[n], at.X, at.Z, x, z, 0.35 * (B.chance() - 0.5), 0, south)
		end
		if x > 1120 and n < #row and B.chance() < 0.34 and free(x + 1.8, 514.3) then
			n += 1
			local at = middle(row[n][1])
			group(row[n], at.X, at.Z, x + 1.8, 514.1 + 0.6 * B.chance(), 0.35 * (B.chance() - 0.5), 0, south)
		end
		x += 8.0 - (x - 981) / 246 * 4.4 + 1.4 * B.chance()
	end
	local first = people

	-- north: pickups with their tail to the strip and who stands between them
	local north = K.model(place, "Publico_Norte")
	local trucks, standing = {}, {}
	for _, m in live.Publico_Norte:GetChildren() do
		if m.Name == "Troca" or m.Name == "Mamalona" then
			local low, high = B.ends(m)
			table.insert(trucks, { m, low = low, high = high, x = (low + high) / 2 })
		end
	end
	table.sort(trucks, function(a, b) return a.x < b.x end)
	assert(#trucks == 11, "pickups: " .. #trucks)
	for _, m in live.Publico_Norte:GetChildren() do
		if m.Name ~= "Troca" and m.Name ~= "Mamalona" and m:IsA("Model") then
			local at = middle(m)
			local low = math.huge
			for _, p in m:GetDescendants() do if p:IsA("BasePart") then low = math.min(low, p.CFrame.Y - p.Size.Y / 2) end end
			local on
			for _, t in trucks do if at.X > t.low - 0.8 and at.X < t.high + 0.8 and low > 1.2 then on = t end end
			if on then table.insert(on, m) elseif m:HasTag("Gente") and at.Z > 431 and not m:GetAttribute("Sentado") then table.insert(standing, m) end
		end
	end
	local paints = { rgb(236, 236, 232), rgb(170, 28, 34), rgb(26, 64, 140), rgb(208, 92, 30), rgb(30, 84, 54), rgb(26, 26, 30), rgb(196, 164, 112), rgb(40, 140, 150), rgb(120, 40, 120) }
	shuffled(standing)
	local order, spots = { 8, 3, 10, 5, 6, 2, 9, 4 }, { 989.5, 1001.2, 1026, 1062, 1073.7, 1108, 1164, 1175.6 }
	local taken = {}
	for i, sx in spots do
		local t = trucks[order[i]]
		local cf = t[1].Cuerpo.CFrame
		local list = {}
		for _, m in ipairs(t) do table.insert(list, m) end
		local made = group(list, cf.X, cf.Z, sx, cf.Z, 0.05 * (B.chance() - 0.5), 0, north)
		made[1].Pintura.Color = paints[i]
		table.insert(taken, { sx - 6.0, sx + 6.0 })
	end
	for _, mx in { 1040, 1141 } do table.insert(taken, { mx - 1.9, mx + 1.9 }) end
	for _, mx in masts do table.insert(taken, { mx - 1.6, mx + 1.6 }) end
	local nx, k = 981, 0
	while nx < 1228 and k < #standing do
		local ok = true
		for _, q in taken do if nx > q[1] and nx < q[2] then ok = false end end
		if ok then
			k += 1
			local at = middle(standing[k])
			group({ standing[k] }, at.X, at.Z, nx, 434.3 - 0.5 * B.chance(), 0.3 * (B.chance() - 0.5), 0, north)
			nx += 5.6 + 3.4 * B.chance() - (nx - 981) / 246 * 2.4
		else nx += 0.5 end
	end
	local second = people

	-------------------------------------------------------------- a second small stand on the sand, like the one behind the line, seen in the mirror
	local pro = K.find("LosMochis_v4/10_Arrancones/ArranconesPro")
	local stand = pro.Gradas_Meta
	local SHIFT = 1128 - (988 + B.FINISH)
	local new = B.copy(stand, CF.new(SHIFT, 0, 0), place)
	new.Name = "Gradas_Playa"
	local sign = new.LetreroGradasMeta
	sign.Name, sign.Color = "LetreroGradasPlaya", rgb(20, 108, 190)
	K.label(sign).Text, K.label(sign).BackgroundColor3 = "GRADAS LA PLAYA", sign.Color
	local sit = K.model(place, "Publico_Gradas")
	local middleX = 1024 + B.FINISH
	for i, m in live.Meta:GetChildren() do
		if m:IsA("Model") and m:HasTag("Gente") then
			local at = middle(m)
			if at.Z > 528 then group({ m }, at.X, at.Z, 1164 + (middleX - at.X), at.Z, 0.25 * (B.chance() - 0.5), 0, sit) end
		end
	end
	local third = people

	-------------------------------------------------------------- behind the crowd: a cart, tables under umbrellas, ice boxes
	local sand = K.model(place, "Playa")
	local food = live.Comida
	local ON = -0.4 -- the walk of the first half is this much higher than the sand
	local function near(x1, x2, z1, z2, skip)
		local list = {}
		for _, m in food:GetChildren() do
			local at = middle(m)
			if at.X > x1 and at.X < x2 and at.Z > z1 and at.Z < z2 and not m:GetAttribute("Ruta") and not (skip and skip[m.Name]) then table.insert(list, m) end
		end
		return list
	end
	local cart = near(642, 653.5, 525, 536)
	local board
	for _, q in group(cart, 648, 531.6, 1086, 531.8, 0, ON, sand) do
		if q.Name == "LetreroComida" then board = q end
		if q.Name == "PosteLetrero" then B.span(q, "X", B.ends(q)) end
	end
	K.label(board).Text, board.Color = "COCOS Y RASPADOS", rgb(24, 132, 84)
	local umbrella, pole
	for _, p in K.find("LosMochis_v4/10_Arrancones/Arrancones_v4_3/ZonaComida"):GetChildren() do
		if math.abs(p.CFrame.X - 768) < 0.2 and math.abs(p.CFrame.Z - 528) < 0.2 then
			if p.Name == "Sombrilla" then umbrella = p elseif p.Name == "PosteSombrilla" then pole = p end
		end
	end
	assert(umbrella and pole, "no umbrella")
	for i, q in { { 511.4, 529.4, 1003, 530.0 }, { 590.0, 530.4, 1030, 532.4 }, { 664.0, 530.4, 1056, 529.6 } } do
		local set = near(q[1] - 4.4, q[1] + 4.4, q[2] - 4.4, q[2] + 4.4, { Hielera = true })
		assert(#set >= 6, "a table with " .. #set)
		group(set, q[1], q[2], q[3], q[4], i * 0.4, ON, sand)
		B.copy(umbrella, CF.new(q[3] - 768, -0.35, q[4] - 528), sand).Color = ({ C.cyan, C.yellow, C.pink })[i]
		B.copy(pole, CF.new(q[3] - 768, -0.35, q[4] - 528), sand)
	end
	local ice
	for _, m in food:GetChildren() do if m.Name == "Hielera" then ice = ice or m end end
	for i, q in { { 1008.5, 527.2 }, { 1024.4, 531.0 }, { 1093.5, 530.6 } } do
		local at = middle(ice)
		group({ ice }, at.X, at.Z, q[1], q[2], i * 1.1, ON, sand)[1].Hielera.Color = ({ C.blue, C.white, C.red })[i]
	end
	print(string.format("   people: %d at the south barrier, %d on the north side, %d in the stand, %d on the sand", first, second - first, third - second, people - third))

	-------------------------------------------------------------- who walks up and down there
	local WAYS = { { "Paseante", 1, "984,521;1118,521,4", 3.1 }, { "Paseante", 4, "1216,522.6,3;1100,522.6,5", 2.8 }, { "Botanas", 1, "1120,519.3;1066,519.3,6;1010,519.3,5;986,519.3,3", 2.6 } }
	local walks = 0
	for _, w in WAYS do
		local n, from = 0, nil
		for _, m in food:GetChildren() do if m.Name == w[1] and m:GetAttribute("Ruta") then n += 1 if n == w[2] then from = m end end end
		if not from then for _, m in food:GetChildren() do if m.Name == w[1] and m:GetAttribute("Ruta") then from = m end end end
		local at, px, pz = middle(from), string.match(w[3], "^([-%d.]+),([-%d.]+)")
		local q = B.copy(from, CF.new(tonumber(px) - at.X, ON, tonumber(pz) - at.Z), sand)
		q:SetAttribute("Ruta", w[3]) q:SetAttribute("Paso", w[4])
		if w[1] == "Paseante" then dress(q) end
		walks += 1
	end
	print("   " .. walks .. " more go for a walk")
end
