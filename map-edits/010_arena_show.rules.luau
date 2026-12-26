-- Edit 010: professional show production for the boxing arena, all inside one new folder Map.Arena.Show_v1
-- (delete that folder to undo). Nothing existing is moved or changed.
--   Ring:      4 extra white ropes (y 4 and 6) so each side has 4 ropes; black ring skirt with text on all 4 sides;
--              LED strip around the apron (orange McAllen west, green Mochis east, cyan north/south).
--   Rig:       2 cross trusses over the ring (y 28) carrying a 4-sided centre-hung screen (12x6x12, y 16..22).
--   Lights:    12 moving-head fixtures under the truss, each aimed at the ring centre with a SpotLight
--              (8 warm white on the north/south trusses, 2 orange on the west truss, 2 green on the east truss).
--   Sound:     4 flown line arrays (6 cabinets each, J-curve) on truss arms at the rig corners, facing the stands;
--              4 subwoofers on the floor at the ring corners.
--   Walkways:  neon edge strips from each entrance tunnel to that fighter's ring step.
return function(game, R)
	local CFrame, Vector3, Color3, Instance, Enum, UDim2 = R.CFrame, R.Vector3, R.Color3, R.Instance, R.Enum, R.UDim2
	local arena = game:FindFirstChild("Workspace").Map.Arena
	assert(arena:FindFirstChild("Show_v1") == nil, "Show_v1 already exists")
	local root = Instance.new("Folder") root.Name = "Show_v1"
	local count = { parts = 0, lights = 0 }
	local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
	local function part(parent, name, size, cf, color, material, props)
		local p = Instance.new("Part")
		p.Name = name p.Size = size p.CFrame = cf p.Color = color p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true p.CanCollide = false p.CanTouch = false p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in props or {} do p[k] = v end
		p.Parent = parent count.parts += 1
		return p
	end
	local function model(name) local m = Instance.new("Model") m.Name = name m.Parent = root return m end
	local function lookAt(pos, target)
		if CFrame.lookAt then return CFrame.lookAt(pos, target) end
		return CFrame.new(pos, target)
	end
	local function gui(p, face, lines, bg)
		local g = Instance.new("SurfaceGui")
		g.Face = face g.LightInfluence = 0 g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.PixelsPerStud = 30
		g.Parent = p
		local f = Instance.new("Frame") f.Size = UDim2.new(1, 0, 1, 0) f.BackgroundColor3 = bg or rgb(8, 8, 14) f.BorderSizePixel = 0 f.Parent = g
		local h = 1 / #lines
		for i, l in lines do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1 t.Size = UDim2.new(0.94, 0, h * 0.9, 0) t.Position = UDim2.new(0.03, 0, h * (i - 1) + h * 0.05, 0)
			t.Text = l[1] t.TextColor3 = l[2] t.TextScaled = true t.FontFace = R.Font.fromEnum(Enum.Font.GothamBlack) t.Parent = f
		end
	end
	local RING_Z, TOP = 330, 3 -- ring centre z, canvas height
	local ORANGE, GREEN, CYAN, WARM = rgb(235, 110, 30), rgb(60, 170, 70), rgb(80, 200, 255), rgb(255, 244, 220)
	local BLACK, TRUSS = rgb(18, 18, 22), rgb(40, 40, 46)

	-- RING DETAILS
	local ring = model("Ring_Detalles")
	for _, y in { 4, 6 } do
		part(ring, "Cuerda", Vector3.new(29, 0.3, 0.3), CFrame.new(0, y, RING_Z - 14.5), rgb(240, 240, 240))
		part(ring, "Cuerda", Vector3.new(29, 0.3, 0.3), CFrame.new(0, y, RING_Z + 14.5), rgb(240, 240, 240))
		part(ring, "Cuerda", Vector3.new(0.3, 0.3, 29), CFrame.new(-14.5, y, RING_Z), rgb(240, 240, 240))
		part(ring, "Cuerda", Vector3.new(0.3, 0.3, 29), CFrame.new(14.5, y, RING_Z), rgb(240, 240, 240))
	end
	local sides = {
		{ "N", CFrame.new(0, 1.35, RING_Z + 15.05), Vector3.new(30.2, 2.7, 0.1), Enum.NormalId.Back, "DE CERO A STREAMER", CYAN, Vector3.new(30.4, 0.3, 0.15), CFrame.new(0, 2.85, RING_Z + 15.1) },
		{ "S", CFrame.new(0, 1.35, RING_Z - 15.05), Vector3.new(30.2, 2.7, 0.1), Enum.NormalId.Front, "DE CERO A STREAMER", CYAN, Vector3.new(30.4, 0.3, 0.15), CFrame.new(0, 2.85, RING_Z - 15.1) },
		{ "W", CFrame.new(-15.05, 1.35, RING_Z), Vector3.new(0.1, 2.7, 30.2), Enum.NormalId.Left, "POCHO · McALLEN", ORANGE, Vector3.new(0.15, 0.3, 30.4), CFrame.new(-15.1, 2.85, RING_Z) },
		{ "E", CFrame.new(15.05, 1.35, RING_Z), Vector3.new(0.1, 2.7, 30.2), Enum.NormalId.Right, "PLEBE · LOS MOCHIS", GREEN, Vector3.new(0.15, 0.3, 30.4), CFrame.new(15.1, 2.85, RING_Z) },
	}
	for _, s in sides do
		local skirt = part(ring, "Faldon_" .. s[1], s[3], s[2], BLACK, Enum.Material.Fabric)
		gui(skirt, s[4], { { s[5], s[6] } }, BLACK)
		part(ring, "LED_Apron_" .. s[1], s[7], s[8], s[6], Enum.Material.Neon)
	end

	-- RIG + CENTRE-HUNG SCREEN
	local rig = model("Rig_Pantalla")
	part(rig, "TrussCruce_X", Vector3.new(34, 1, 1), CFrame.new(0, 28, RING_Z), TRUSS, Enum.Material.Metal)
	part(rig, "TrussCruce_Z", Vector3.new(1, 1, 36), CFrame.new(0, 28, RING_Z), TRUSS, Enum.Material.Metal)
	local screen = part(rig, "Pantalla", Vector3.new(12, 6, 12), CFrame.new(0, 19, RING_Z), BLACK)
	local lines = { { "● EN VIVO", rgb(255, 50, 50) }, { "DE CERO A STREAMER", rgb(255, 255, 255) }, { "McALLEN  vs  LOS MOCHIS", rgb(255, 200, 40) } }
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do gui(screen, f, lines) end
	for _, c in { { 0, 6.15, 12.4, 0.3 }, { 0, -6.15, 12.4, 0.3 }, { 6.15, 0, 0.3, 12.4 }, { -6.15, 0, 0.3, 12.4 } } do
		part(rig, "LED_Pantalla", Vector3.new(c[3], 0.4, c[4]), CFrame.new(c[1], 15.8, RING_Z + c[2]), CYAN, Enum.Material.Neon)
		part(rig, "LED_Pantalla", Vector3.new(c[3], 0.4, c[4]), CFrame.new(c[1], 22.2, RING_Z + c[2]), CYAN, Enum.Material.Neon)
	end
	for _, c in { { 0, -5 }, { 0, 5 }, { -5, 0 }, { 5, 0 } } do
		part(rig, "Cable", Vector3.new(0.15, 5.5, 0.15), CFrame.new(c[1], 24.75, RING_Z + c[2]), rgb(25, 25, 25), Enum.Material.Metal)
	end

	-- LIGHTS: moving heads aimed at the ring centre
	local lights = model("Iluminacion")
	local target = Vector3.new(0, TOP, RING_Z)
	local spots = {}
	for _, x in { -14, -5, 5, 14 } do table.insert(spots, { Vector3.new(x, 26.4, 311.5), WARM }) table.insert(spots, { Vector3.new(x, 26.4, 348.5), WARM }) end
	for _, z in { 320, 340 } do table.insert(spots, { Vector3.new(-17.5, 26.4, z), ORANGE }) table.insert(spots, { Vector3.new(17.5, 26.4, z), GREEN }) end
	for _, s in spots do
		local pos, col = s[1], s[2]
		part(lights, "Abrazadera", Vector3.new(0.8, 0.6, 0.8), CFrame.new(pos.X, 27.2, pos.Z), rgb(30, 30, 34), Enum.Material.Metal)
		part(lights, "Yugo", Vector3.new(1.8, 0.3, 0.5), CFrame.new(pos.X, 26.95, pos.Z), rgb(30, 30, 34), Enum.Material.Metal)
		local head = part(lights, "CabezaMovil", Vector3.new(1.3, 1.3, 1.7), lookAt(pos, target), rgb(22, 22, 26), Enum.Material.Metal)
		local lens = part(lights, "Lente", Vector3.new(1.0, 1.0, 0.12), head.CFrame * CFrame.new(0, 0, -0.9), col, Enum.Material.Neon)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front l.Angle = 40 l.Range = 60 l.Brightness = 3 l.Color = col l.Shadows = false
		l.Parent = lens count.lights += 1
	end

	-- SOUND: flown line arrays at the rig corners + floor subwoofers
	local sound = model("Sonido")
	for _, c in { { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } } do
		local sx, sz = c[1], c[2]
		local x, z = sx * 21.5, RING_Z + sz * 18.5
		part(sound, "BrazoTruss", Vector3.new(5, 1, 1), CFrame.new(sx * 20, 28, z), TRUSS, Enum.Material.Metal)
		part(sound, "Flybar", Vector3.new(4, 0.4, 3.6), CFrame.new(x, 27.3, z), rgb(30, 30, 34), Enum.Material.Metal)
		local facing = sz > 0 and 0 or math.pi -- cabinet fronts face the nearest stands
		local y = 26.4
		for i = 1, 6 do
			local tilt = math.rad(2 + (i - 1) * 3)
			local cab = CFrame.new(x, y, z) * CFrame.Angles(0, facing + math.pi, 0) * CFrame.Angles(-tilt, 0, 0)
			part(sound, "Gabinete", Vector3.new(3.6, 1.25, 3.2), cab, BLACK)
			part(sound, "Rejilla", Vector3.new(3.4, 1.05, 0.08), cab * CFrame.new(0, 0, -1.62), rgb(45, 45, 50), Enum.Material.DiamondPlate)
			y -= 1.3
		end
		local subCF = CFrame.new(sx * 21, 2, RING_Z + sz * 14) * CFrame.Angles(0, sx > 0 and -math.pi / 2 or math.pi / 2, 0)
		part(sound, "Subwoofer", Vector3.new(4, 4, 4), subCF, BLACK)
		part(sound, "RejillaSub", Vector3.new(3.6, 3.6, 0.08), subCF * CFrame.new(0, 0, -2.04), rgb(45, 45, 50), Enum.Material.DiamondPlate)
	end

	-- WALKWAYS: neon edges from each tunnel mouth to the ring step
	local walk = model("Pasarelas")
	for _, s in { { -1, ORANGE }, { 1, GREEN } } do
		for _, z in { RING_Z - 6.7, RING_Z + 6.7 } do
			part(walk, "LED_Pasarela", Vector3.new(21, 0.1, 0.6), CFrame.new(s[1] * 29.5, 0.1, z), s[2], Enum.Material.Neon)
		end
	end

	root.Parent = arena
	return count
end
