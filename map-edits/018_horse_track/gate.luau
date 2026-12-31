--!native
-- Edit 018: the starting gate ("partidero"), six padded stalls. The doors are opened and closed by every phone (src/client/Carril):
-- tag CarrilPuerta, attributes Cajon (1 to 6) and Lado (1 or -1 in front, 0 behind)
return function(K, roblox, B)
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame, roblox.Enum
	local C, M = B.C, B.Carril
	local g = K.model(B.place, "Partidero")
	local x1, x2 = M.START, M.START + M.STALL
	local F, H = M.FLOOR, M.HALF
	local top = 11.2
	local pad = Enum.Material.Fabric
	-- the walls between the stalls: steel frame, padding on both sides, and a post in front that carries the doors
	for i = 0, #M.LANES do
		local z = M.LANES[1] - H + i * H * 2
		K.box(g, "Tubo", x1, x1 + 0.6, F, top, z - 0.3, z + 0.3, C.steel, Enum.Material.Metal)
		K.box(g, "Tubo", x2 - 0.6, x2, F, top, z - 0.3, z + 0.3, C.steel, Enum.Material.Metal)
		K.box(g, "Acolchado", x1 + 0.6, x2 - 0.6, F + 1.5, F + 5.4, z - 0.34, z + 0.34, C.green, pad)
		K.box(g, "AcolchadoFranja", x1 + 0.7, x2 - 0.7, F + 3.5, F + 4.1, z - 0.37, z + 0.37, C.white, pad, { CanCollide = false, CastShadow = false })
		K.box(g, "Tubo", x1 + 0.6, x2 - 0.6, F + 0.5, F + 0.9, z - 0.18, z + 0.18, C.steel, Enum.Material.Metal, { CanCollide = false })
		-- the wheels it is towed on
		if i == 0 or i == #M.LANES then
			local out = i == 0 and -1 or 1
			for _, x in { x1 + 2.2, x2 - 2.2 } do
				local w = K.part(g, "Rueda", V3(0.9, 2.6, 2.6), CF.new(x, F + 1.2, z + out * 0.95) * CF.Angles(0, math.pi / 2, 0), C.black, nil, { CanCollide = false })
				w.Shape = Enum.PartType.Cylinder
				local r = K.part(g, "Rin", V3(1, 1.3, 1.3), CF.new(x, F + 1.2, z + out * 0.98) * CF.Angles(0, math.pi / 2, 0), C.white, Enum.Material.Metal, { CanCollide = false })
				r.Shape = Enum.PartType.Cylinder
			end
		end
	end
	local z1, z2 = M.LANES[1] - H - 0.3, M.LANES[#M.LANES] + H + 0.3
	-- the bridge above: two beams, a floor, and what it says on both sides
	for _, x in { x1 + 0.3, x2 - 0.3 } do K.box(g, "Viga", x - 0.35, x + 0.35, top, top + 0.8, z1, z2, C.steel, Enum.Material.Metal) end
	K.box(g, "Pasillo", x1, x2, top + 0.8, top + 1.1, z1, z2, C.floor, Enum.Material.DiamondPlate)
	for _, x in { x1 + 0.2, x2 - 0.2 } do
		K.box(g, "Barandal", x - 0.12, x + 0.12, top + 3.6, top + 3.85, z1, z2, C.yellow, Enum.Material.Metal, { CanCollide = false })
		for i = 0, 6 do K.box(g, "BarandalPoste", x - 0.1, x + 0.1, top + 1.1, top + 3.6, z1 + (z2 - z1) * i / 6 - 0.1, z1 + (z2 - z1) * i / 6 + 0.1, C.yellow, Enum.Material.Metal, { CanCollide = false }) end
	end
	local mid = (z1 + z2) / 2
	local front = K.box(g, "Letrero", x1 - 0.35, x1, top + 1.3, top + 4.6, mid - 17, mid + 17, C.green)
	K.sign(front, "Left", "CARRIL LOS MOCHIS", C.white, { far = 500 })
	local back = K.box(g, "Letrero", x2, x2 + 0.35, top + 1.3, top + 4.6, mid - 17, mid + 17, C.green)
	K.sign(back, "Right", "PARTIDERO · MÉTETE A UN CAJÓN", C.white, { far = 420 })
	-- number, light, doors of each stall
	for i, z in M.LANES do
		local cloth = M.CLOTH[i]
		for _, side in { { x1 - 0.32, x1 - 0.02, "Left" }, { x2 + 0.02, x2 + 0.32, "Right" } } do
			local s = K.box(g, "Numero", side[1], side[2], top - 1.9, top + 0.7, z - 1.5, z + 1.5, B.rgb(cloth[1]))
			K.sign(s, side[3], tostring(i), B.rgb(cloth[2]), { far = 360, high = 0.02 })
		end
		for _, side in { x1 - 0.3, x2 + 0.3 } do
			local l = K.ball(g, "LuzPartidero", side, top - 0.6, z + 2.5, 0.9, C.off)
			K.tag(l, "CarrilLuz", { Cajon = i }) l:SetAttribute("AlwaysOn", true)
		end
		for _, side in { -1, 1 } do
			-- a leaf hangs on the post and closes at the middle of the stall. Its model turns around the post
			local d = K.model(g, "Puerta")
			K.tag(d, "CarrilPuerta", { Cajon = i, Lado = side, Eje = V3(x1 - 0.15, F, z + side * (H - 0.35)) })
			local za, zb = z + side * 0.06, z + side * (H - 0.38)
			local lo, hi = math.min(za, zb), math.max(za, zb)
			local body = K.box(d, "Hoja", x1 - 0.45, x1 + 0.05, F + 0.7, F + 5.0, lo, hi, C.white, pad)
			K.box(d, "HojaFranja", x1 - 0.5, x1 + 0.1, F + 2.3, F + 3.4, lo + 0.02, hi - 0.02, C.green, pad, { CanCollide = false, CastShadow = false })
			K.box(d, "HojaMarco", x1 - 0.42, x1 + 0.02, F + 5.0, F + 5.25, lo, hi, C.steel, Enum.Material.Metal, { CanCollide = false })
			d.PrimaryPart = body
		end
		local r = K.model(g, "PuertaTrasera")
		K.tag(r, "CarrilPuerta", { Cajon = i, Lado = 0, Eje = V3(x2 - 0.2, F, z - H + 0.35) })
		local body = K.box(r, "Hoja", x2 - 0.4, x2, F + 1.2, F + 4.2, z - H + 0.38, z + H - 0.38, C.green, pad)
		K.box(r, "HojaFranja", x2 - 0.44, x2 + 0.04, F + 2.4, F + 3.0, z - H + 0.4, z + H - 0.4, C.white, pad, { CanCollide = false, CastShadow = false })
		r.PrimaryPart = body
	end
	K.tag(g, "CarrilPartidero", {})
	-- the bell, in front of stall 1
	K.box(g, "Campana", x1 - 0.8, x1 - 0.3, top - 0.6, top + 0.8, z1 + 0.4, z1 + 1.8, C.red, Enum.Material.Metal, { CanCollide = false })
	return g
end
