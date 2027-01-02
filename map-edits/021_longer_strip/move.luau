--!native
-- Edit 021: what moves with the finish line, what moves with the end of the track, and what gets longer
return function(K, roblox, B)
	local V3, CF = roblox.Vector3.new, roblox.CFrame
	local OLD = "LosMochis_v4/10_Arrancones/"
	local pro, live = K.find(OLD .. "ArranconesPro"), K.find(OLD .. "Arrancones_Vivos")
	local FINISH, FAR, CUT, HIGH = B.FINISH, B.FAR, B.CUT, B.HIGH
	local M = B.M

	-------------------------------------------------------------- the track itself
	local track = pro.Pista_Extension
	local LONGER = { Pista = { 786, M.SAND }, LineaCentral = { 786, M.SAND }, LineaDivisoria = { 786, M.SAND }, Hombro_S = { 786, M.SAND }, Hombro_S2 = { 786, M.SAND - 40 }, Hombro_N = { 786, 1198 + FAR } }
	local END = { TrampaArena = 1, BandaMuro = 1, LlantaMuro = 63, LetreroFin = 1, PosteRed = 10, Red = 1 }
	local count = {}
	for _, p in track:GetChildren() do
		local low, high = B.ends(p)
		if high > CUT then
			local n = p.Name
			count[n] = (count[n] or 0) + 1
			if LONGER[n] then
				assert(math.abs(low - 786) < 0.1, "begins somewhere else: " .. n)
				B.span(p, "X", LONGER[n][1], LONGER[n][2])
			elseif n == "Meta" then K.shift(p, FINISH, 0, 0)
			else
				assert(END[n], "what is this: " .. p:GetFullName())
				K.shift(p, FAR, 0, 0)
			end
		end
	end
	for n, many in END do assert(count[n] == many, n .. ": " .. tostring(count[n])) end
	assert(count.Meta == 56 and count.LineaCentral == 2, "the line has other pieces")

	-------------------------------------------------------------- gantry, stand and lamps behind the line, people there
	K.shift(pro.Portico_Meta, FINISH, 0, 0)
	K.shift(pro.Gradas_Meta, FINISH, 0, 0)
	for _, p in pro.TorresLuz:GetChildren() do
		if p.CFrame.X > 1100 then K.shift(p, FAR, 0, 0) elseif p.CFrame.X > CUT then K.shift(p, FINISH, 0, 0) end
	end
	-- ambulance, tow truck, photographers: edit 019 left them 1.5 studs up in the air, where the sand of an old hill had been
	local UP = { Camara = 1, Foto = 1, Graba = 1, Ambulancia = 1, Doctora = 1, Grua = 1, Mecanica = 1, Cono = 3 }
	local down = {}
	for _, p in live.Meta:GetChildren() do
		local cf = p:IsA("Model") and p:FindFirstChildWhichIsA("BasePart").CFrame or p.CFrame
		local air = UP[p.Name] and cf.Z < 430
		if air then down[p.Name] = (down[p.Name] or 0) + 1 end
		K.shift(p, FINISH, air and -1.5 or 0, 0)
	end
	for n, many in UP do assert(down[n] == many, n .. " at the finish: " .. tostring(down[n])) end

	-------------------------------------------------------------- photo cells: the line and the half way mark
	-- half way stands between the high walls now: its boards go in front of them
	local half, moved = M.START + M.SPLITS[2] - 718, 0
	for _, p in live.Celdas:GetChildren() do
		local x, z = p.CFrame.X, p.CFrame.Z
		if x > 970 then K.shift(p, FINISH, 0, 0) moved += 1
		elseif x > 700 then
			local board = p.Name == "Letrero" or p.Name == "PosteLetrero"
			K.shift(p, half, 0, board and (z > 470 and 4.6 or -3.6) or 0) moved += 1
		end
	end
	assert(moved == 8 + 13, "photo cells: " .. moved)

	-------------------------------------------------------------- high walls: the old ones up to the cut, new ones from HIGH on
	local walls = pro.Muros
	local white, red, post
	for _, p in walls:GetChildren() do
		if p.Name == "MuroConcreto" then
			if p.CFrame.X < 800 then white = p elseif p.CFrame.X < 812 then red = p end
			if p.CFrame.X > CUT then K.gone(p) end
		elseif p.Name == "PosteMalla" then
			post = post or p
			if p.CFrame.X > CUT + 1 then K.gone(p) end
		end
	end
	assert(white and red and post, "no wall to copy")
	local function wall(x1, x2, z, n)
		local from = n % 2 == 0 and white or red
		local p = B.copy(from, CF.new((x1 + x2) / 2 - 0.05 - from.CFrame.X, 0, z - from.CFrame.Z), walls)
		if x2 - x1 < 11.99 then B.span(p, "X", x1, x2 - 0.1) end
	end
	local function row(from, to, z, n)
		for x = from, to - 0.5, 12 do wall(x, math.min(x + 12, to), z, n) n += 1 end
	end
	local TURN = M.SAND - 40 -- the way out to the return lane
	row(HIGH, TURN, 427.25, 1) row(M.SAND, M.SAND + 28, 427.25, 0)
	row(HIGH, 1197 + FAR, 517.25, 1)
	for _, name in { "BarraMalla", "Malla" } do
		local p = walls[name]
		local q = B.copy(p, CF.new(), walls)
		B.span(p, "X", 788, CUT + 0.2)
		B.span(q, "X", HIGH, 1197 + FAR)
	end
	for x = HIGH, 1197 + FAR, 12 do B.copy(post, CF.new(x - post.CFrame.X, 0, 0), walls) end
	-- how far one has come: two more boards. In the first half and here there is no high wall to stand on, so their posts go down to the ground
	local board, pole
	for _, p in walls:GetChildren() do
		if p.Name == "Distancia" and math.abs(p.CFrame.X - 555.5) < 0.1 then board = p end
		if p.Name == "PosteDistancia" and math.abs(p.CFrame.X - 556) < 0.1 then pole = p end
	end
	for i = 6, 7 do
		local b = B.copy(board, CF.new((i - 1) * 100, 0, 0), walls)
		K.label(b).Text = tostring(i * 100)
		B.copy(pole, CF.new((i - 1) * 100, 0, 0), walls)
	end
	for _, p in walls:GetChildren() do
		if p.Name == "PosteDistancia" and (p.CFrame.X < 780 or p.CFrame.X > 1000) then
			local top = p.CFrame.Y + p.Size.Y / 2
			local low = p.CFrame.X < 780 and 0.35 or -0.1
			K.touch(p, "down to the ground")
			p.Size = V3(p.Size.X, top - low, p.Size.Z)
			p.CFrame = CF.new(p.CFrame.X, (top + low) / 2, p.CFrame.Z)
		end
	end

	-------------------------------------------------------------- the way back
	local lane, dash = pro.Regreso, nil
	for _, p in lane:GetChildren() do
		local low, high = B.ends(p)
		if p.Name == "CarrilRegreso" then B.span(p, "X", 560, M.SAND)
		elseif p.Name == "OrillaRegreso" and high > 1100 then B.span(p, "X", low, TURN)
		elseif p.Name == "LineaRegreso" then if high > 1100 then dash = p end
		elseif high > CUT then
			assert(p.Name == "ConexionRegreso" or p.Name == "LetreroRegreso" or p.Name == "PosteLetreroRegreso", "what is this: " .. p:GetFullName())
			K.shift(p, FAR, 0, 0)
		end
	end
	for i = 1, 13 do B.copy(dash, CF.new(24 * i, 0, 0), lane) end

	-------------------------------------------------------------- where the phones know the stream gets better
	B.span(K.find("StreamZonas/Zona_Arrancones"), "X", M.START, M.FINISH)
end
