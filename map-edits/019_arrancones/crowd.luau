--!native
-- Edit 019: who stands right at the strip: the crowd behind both barriers, pickups backed up to it, the sonidero, and what one eats
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, rgb = B.C, roblox.Color3.fromRGB
	local Metal, Fabric, Neon, Font = Enum.Material.Metal, Enum.Material.Fabric, Enum.Material.Neon, Enum.Font
	local NOCOL = B.NOCOL
	local south, north = B.SOUTH, B.NORTH

	-------------------------------------------------------------- south: shoulder to shoulder at the barrier near the start, thinner further on
	local m = K.model(B.place, "Publico_Sur")
	-- who one sees from close by, next to the start, is shaped in more detail (gente.py)
	local near = { { "Oidos", 503.6, 4 }, { "Hombros", 507.4, -4 }, { "Graba", 510.8, 20 }, { "Brazos", 514.0, 10 }, { "Oidos2", 517.2, 26 }, { "Porra", 520.6, 6 }, { "Selfie", 527.4, 150 } }
	for _, q in near do B.person(m, q[1], B.at(q[2], 511.0 + 0.5 * B.chance(), q[3] + 8, 0.2), nil, (q[1] == "Porra" or q[1] == "Hombros" or q[1] == "Brazos") and 0.9 or 0.35) end
	local kinds = { "L_Grita1", "L_Graba", "L_Aplaude", "L_Grita2", "L_Apunta", "L_Morro", "L_Graba", "L_Grita1", "L_Aplaude", "L_Grita2" }
	local posts = {} -- what stands there already
	for _, p in B.place:GetDescendants() do
		if p:IsA("BasePart") and (p.Name == "PosteAlto" or p.Name == "Cuerpo" or p.Name == "PosteLetrero") and p.CFrame.Z > 508.5 and p.CFrame.Z < 517 then table.insert(posts, p.CFrame.Position) end
	end
	for _, p in B.old:GetChildren() do if p:IsA("BasePart") and p.Name == "PosteFoco" and math.abs(p.CFrame.Z - 510) < 1 then table.insert(posts, p.CFrame.Position) end end
	for _, q in near do table.insert(posts, V3(q[2], 0, 511.2)) end
	local function free(x, z) for _, p in posts do if math.abs(p.X - x) < 1.7 and math.abs(p.Z - z) < 1.7 then return false end end return true end
	local n, x = 0, 524
	while x < 772 do
		local z = 510.9 + 0.7 * B.chance()
		if free(x, z) then n += 1 B.person(m, kinds[n % #kinds + 1], B.at(x, z, 14 + 30 * (B.chance() - 0.35), 0.2), nil, 0.9) end
		-- a second row behind the first one, where it is full
		if x < 640 and B.chance() < 0.5 and free(x + 1.7, 514.2) then n += 1 B.person(m, kinds[(n * 3) % #kinds + 1], B.at(x + 1.7, 513.9 + 0.9 * B.chance(), 10 + 24 * (B.chance() - 0.4), 0.2), nil, 0.9) end
		x += 3.1 + (x - 524) / 248 * 5.2 + 1.5 * B.chance()
	end
	print("   south:", n + #near)

	-------------------------------------------------------------- food and everything else on the walk between barrier and stands
	local walk = K.model(B.place, "Comida")
	local W = 0.4
	B.thing(walk, "Dogos", B.at(572.5, 531.6, 0, W), nil, { 5.6, 4, 3.8 }) B.thing(walk, "Raspados", B.at(648.0, 531.6, 0, W), nil, { 5.2, 4, 4 })
	B.thing(walk, "Asador", B.at(497.4, 532.4, 180, W), nil, { 5.2, 3.5, 2 })
	B.person(walk, "Mecanica", B.at(497.4, 535.2, 0, W), C.red) B.person(walk, "Graba", B.at(501.2, 528.6, 160, W)) B.person(walk, "Cruzado", B.at(494.0, 528.4, 196, W))
	B.person(walk, "Ella2", B.at(569.6, 526.6, 168, W)) B.person(walk, "Parado2", B.at(573.4, 526.0, 184, W)) B.person(walk, "Morro", B.at(576.2, 527.4, 210, W), nil, 0.5)
	B.person(walk, "L_Morro", B.at(645.0, 526.8, 190, W), nil, 0.6) B.person(walk, "Ella1", B.at(648.6, 526.0, 176, W)) B.person(walk, "Botanas", B.at(532.0, 524.4, 20, W), C.yellow) B.person(walk, "Botanas", B.at(700.0, 525.0, -30, W), C.white)
	B.table(walk, 511.4, 529.4, { "Sentado2", "Ella4", false, "Sentado1" }, C.red, W) B.table(walk, 590.0, 530.4, { "Ella4", false, "Sentado2" }, C.yellow, W) B.table(walk, 664.0, 530.4, { false, "Abuelo", "Ella4" }, C.white, W)
	for _, q in { { 517.6, 526.0 }, { 584.0, 533.6 }, { 655.2, 533.8 } } do B.thing(walk, "Hielera", B.at(q[1], q[2], 30 * B.chance(), W), { Hielera = B.pick({ C.red, C.blue, C.white }) }) end
	for _, q in { { 572.5, "HOT DOGS EL DOGUERO", C.red, rgb(255, 236, 170) }, { 648.0, "RASPADOS DOÑA MARY", rgb(30, 176, 200), C.white } } do
		local s = B.board(walk, q[1], 534.6, 0, 8.4, 10.6, 10.5, q[3], q[2], q[4], { far = 200, font = Font.LuckiestGuy, over = 0.1, lit = true })
		s.Name = "LetreroComida"
	end
	B.thing(walk, "Camara", B.at(527.0, 519.6, 24, W)) B.person(walk, "Foto", B.at(523.4, 519.2, 14, W), rgb(120, 116, 92))
	-- where one goes through to the line on foot
	for _, q in { { 459.6, 501.8 }, { 464.4, 501.8 }, { 471.2, 501.8 }, { 478.0, 501.8 }, { 484.8, 501.8 }, { 491.6, 501.8 } } do B.thing(walk, "Cono", B.at(q[1], q[2], 0, 0.3)) end
	B.fire(walk, 480.6, 520.4, 0.4) B.person(walk, "Parado1", B.at(477.4, 522.0, -60, W)) B.person(walk, "Oidos2", B.at(483.8, 518.6, 20, W)) B.person(walk, "Ella2", B.at(482.8, 523.6, 40, W))

	-------------------------------------------------------------- north: between the barrier and the way back. Pickups with their tail to the strip
	local pen = K.model(B.place, "Publico_Norte")
	local on = { { "L_Sienta1", "L_Sienta3" }, { "L_Grita1", "L_Sienta2" }, { "L_Sienta3", "L_Sienta4" }, { "L_Sienta2", "L_Grita2" }, { "L_Aplaude", "L_Sienta1" }, { "L_Sienta4", "L_Morro" } }
	local xs, k = { 571.5, 583.5, 595.5, 658.5, 670.5, 682.5, 694.5, 709.5, 745.5, 757.5, 769.5 }, 0
	for i, px in xs do
		local kind = (i % 3 == 0 or i == 7) and "Mamalona" or "Troca"
		local at = B.at(px + 1.2 * (B.chance() - 0.5), 424.0 + 0.5 * B.chance(), 3 * (B.chance() - 0.5), 0)
		B.truck(pen, kind, at)
		local bed, tail = B.BED[kind], B.TAIL[kind]
		for s, who in on[i % #on + 1] do
			local sits = string.find(who, "Sienta") ~= nil
			local p = at * CF.new(s == 1 and -1.7 or 1.7, sits and bed + 0.05 - 2.1 or bed, sits and tail - 0.4 or 7.2 + B.chance()) * CF.Angles(0, math.pi - 0.25 + 0.4 * (B.chance() - 0.5), 0)
			B.person(pen, who, p, nil, sits and 0.3 or 0.9) k += 1
		end
		if i % 4 == 2 then for s = -1, 1, 2 do B.thing(pen, "Bocina", at * CF.new(s * 1.9, bed, 4.6) * CF.Angles(0, math.pi, 0)) end end
		if i % 4 == 0 then B.thing(pen, "Hielera", at * CF.new(0, bed, 6.4), { Hielera = B.pick({ C.red, C.blue, C.white }) }) end
	end
	for _, q in { { "L_Grita1", 520.4, -14 }, { "L_Graba", 524.0, -30 }, { "L_Grita2", 527.6, -8 }, { "L_Apunta", 531.4, -30 }, { "L_Aplaude", 536.6, -12 }, { "L_Morro", 539.8, -6 }, { "L_Graba", 544.0, -26 }, { "L_Grita1", 558.4, -10 }, { "L_Aplaude", 562.4, -16 },
		{ "L_Graba", 589.5, -20 }, { "L_Grita2", 606.6, -6 }, { "L_Grita1", 611.0, -14 }, { "L_Apunta", 618.0, -24 }, { "L_Morro", 622.4, 4 }, { "L_Aplaude", 630.0, -8 }, { "L_Grita2", 651.0, -12 }, { "L_Graba", 664.5, -20 }, { "L_Aplaude", 701.6, 0 }, { "L_Grita1", 720.0, -6 }, { "L_Graba", 727.0, -18 }, { "L_Aplaude", 751.6, -4 } } do
		B.person(pen, q[1], B.at(q[2], 434.2 - 0.5 * B.chance(), 180 + q[3]), nil, 0.9) k += 1
	end
	print("   north:", k)

	-------------------------------------------------------------- the sonidero: a wall of loudspeakers and lights, and who plays the music
	local son = K.model(B.place, "Sonidero")
	local sx, sz = 548, 421.6
	B.thing(son, "Sonidero", B.at(sx, sz, 180, 0), nil, { 14, 10.4, 3 })
	for i = 0, 5 do K.part(son, "FocoSonido", V3(1.1, 1.1, 0.14), B.at(sx, sz, 180) * CF.new(-5.5 + 2.2 * i, 8.48, -0.72), ({ rgb(255, 50, 130), rgb(60, 220, 255), rgb(255, 220, 60), rgb(130, 90, 255), rgb(70, 255, 130), rgb(255, 110, 40) })[i + 1], Neon, NOCOL) end
	K.tag(son, "ArranconesSonido", {})
	local top = K.box(son, "Letrero", sx - 6.8, sx + 6.8, 10.5, 13.5, sz - 0.3, sz, rgb(40, 16, 70))
	K.sign(top, "Back", "🔊 SONIDO EL RELÁMPAGO", rgb(255, 230, 60), { far = 300, font = Font.Bangers, high = 0.08 })
	B.thing(son, "Consola", B.at(sx, sz + 6.0, 180, 0), nil, { 5, 3.5, 2 }) B.person(son, "Dj", B.at(sx, sz + 3.6, 180, 0), rgb(40, 16, 70))
	B.thing(son, "Generador", B.at(sx + 9.0, sz + 1.0, 90, 0))
	B.fire(pen, 637.4, 427.4) B.person(pen, "Parado1", B.at(634.0, 426.2, -80)) B.person(pen, "Cruzado", B.at(640.6, 429.0, 110)) B.person(pen, "Parado2", B.at(638.0, 423.8, 176))
	B.fire(pen, 733.6, 428.6) B.sits(pen, "Sentado1", 729.8, 427.6, -80, nil, C.white) B.sits(pen, "Ella4", 737.2, 427.2, 80, nil, C.red)
end
