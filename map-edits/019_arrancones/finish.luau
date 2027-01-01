--!native
-- Edit 019: behind the line: the checkered flag, who takes the pictures, the ambulance (green cross) and the tow truck, and people on the small stands
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, rgb = B.C, roblox.Color3.fromRGB
	local Wood, Font = Enum.Material.WoodPlanks, Enum.Font
	local NOCOL = B.NOCOL
	local m = K.model(B.place, "Meta")
	local G = 1.5 -- the sand here is this high

	-- a wooden platform behind the high wall: from it the flag can be seen over the wall
	local x, z = 972.4, 421.6
	K.box(m, "Tarima", x - 3.4, x + 3.4, 5.0, 5.4, z - 2.6, z + 2.6, C.wood, Wood, { CanCollide = true })
	for _, dx in { -3.1, 3.1 } do for _, dz in { -2.3, 2.3 } do K.box(m, "PataTarima", x + dx - 0.25, x + dx + 0.25, 0, 5.0, z + dz - 0.25, z + dz + 0.25, C.wood2, Wood) end end
	K.box(m, "MantaTarima", x - 3.4, x + 3.4, 3.6, 5.0, z - 2.72, z - 2.6, C.black) -- its back, to the way home
	K.tag(B.person(m, "Cuadros1", B.at(x, z + 0.6, 180, 5.4), C.white), "ArranconesCuadros", {})
	B.thing(m, "Camara", B.at(988.6, 423.4, 150, G)) B.person(m, "Foto", B.at(992.4, 423.0, 160, G), rgb(120, 116, 92)) B.person(m, "Graba", B.at(996.0, 423.4, 150, G))

	-- ready behind the wall: a doctor with her ambulance, and the tow truck for whoever breaks down
	B.thing(m, "Ambulancia", B.at(1022, 418.4, 90, G), nil, { 7.2, 8, 18, 0, 4.2, 0 }) B.person(m, "Doctora", B.at(1034.6, 420.8, 190, G), C.white)
	B.thing(m, "Grua", B.at(1054, 418.4, 90, G), { Pintura = C.yellow }, { 7.6, 6.4, 19 }) B.person(m, "Mecanica", B.at(1066.6, 421.0, 170, G), C.orange)
	for i = 0, 2 do B.thing(m, "Cono", B.at(1041.2 + i * 2.1, 424.2, 0, G)) end

	-- the small stands behind the line: steps with the tops 1.4, 2.6, 3.8, 4.9 and 6.1, people sit on their front edge
	local sit, loud = { "L_Sienta2", "L_Sienta1", "L_Sienta4", "L_Sienta3" }, { "L_Grita1", "L_Aplaude", "L_Graba", "L_Grita2" }
	local benches = {}
	for _, p in K.find("LosMochis_v4/10_Arrancones/ArranconesPro"):GetDescendants() do
		if p:IsA("BasePart") and p.CFrame.X > 988 and p.CFrame.X < 1060 and p.CFrame.Z > 528 and p.CFrame.Z < 547 and string.find(p.Name, "Banca") then table.insert(benches, p) end
	end
	table.sort(benches, function(a, b) return a.CFrame.Z < b.CFrame.Z end)
	local n = 0
	for i, b in benches do
		local top, z = b.CFrame.Y + b.Size.Y / 2, b.CFrame.Z
		for k = 0, 3 do
			local px = b.CFrame.X - b.Size.X / 2 + 3 + (k + 0.15 + 0.6 * B.chance()) * (b.Size.X - 6) / 4
			local up = (i + k) % 3 == 0
			n += 1
			B.person(m, up and loud[n % 4 + 1] or sit[n % 4 + 1], B.at(px, z, 24 + 20 * (B.chance() - 0.5), up and top or top - 2.02), nil, up and 0.9 or 0.35)
		end
	end
	print("   finish: " .. #benches .. " benches, " .. n .. " people")
end
