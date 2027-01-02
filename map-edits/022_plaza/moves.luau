--[[
  What moves: the gym El Plebe to the market's square (turned around: its door looks at the boulevard), the off-road rental to the dunes of the
  river (turned by a quarter: one drives out onto the sand), the places where two missions start, and where players arrive.
]]
return function(X)
	local K, map, roblox = X.K, X.map, X.roblox
	local V3, CF, Enum = roblox.Vector3.new, roblox.CFrame.new, roblox.Enum
	-- everything of a model (or one part) gets a new place; T = the turn and the way
	local function turn(o, T, what)
		local n = 0
		local function one(d)
			if d:IsA("BasePart") then K.touch(d, what) d.CFrame = T * d.CFrame n += 1
			elseif d:IsA("Model") then
				K.near(d) -- its stand-in from afar was made looking the other way
				local pivot = d.WorldPivotData
				if pivot then d.WorldPivotData = T * pivot end
			end
		end
		one(o)
		for _, d in o:GetDescendants() do one(d) end
		return n
	end
	X.turn = turn
	local function write(sign, old, new)
		local label = sign:IsA("TextLabel") and sign or K.label(sign)
		assert(label.Text == old, "another text: " .. label.Text)
		K.touch(label, "text") K.touch(label:FindFirstAncestorWhichIsA("BasePart"), "text")
		label.Text = new
	end

	-- the gym: half a turn, (750, 52) -> (590, -57)
	local gym = CF(1340, 0, -5, -1, 0, 0, 0, 1, 0, 0, 0, -1)
	local n = turn(K.find("LosMochis_v4/7_Gym_Trocas/GimnasioDeBox"), gym, "moved to the market's square")
	assert(n == 119, "the gym has " .. n .. " parts")
	local more = 0
	for _, folder in { "Muros", "Azoteas", "Ventanas" } do
		for _, o in K.find("Q3_Edificios/" .. folder):GetChildren() do
			local p = X.at(o)
			local c = p and p.CFrame.Position
			if c and c.X > 708 and c.X < 790 and c.Z > 51 and c.Z < 132 then more += turn(o, gym, "moved to the market's square") end
		end
	end
	assert(more > 40, "the gym's windows and roof: " .. more)

	-- the rental: a quarter turn, the middle of its lot (744, 350) -> (236, -285)
	local rent = CF(-114, 0, 459, 0, 0, 1, 0, 1, 0, -1, 0, 0)
	local lot = K.find("LosMochis_v4/13_Renta_OffRoad")
	local m = turn(lot, rent, "moved to the dunes of the river")
	local exits = 0
	for _, p in lot:GetChildren() do
		if p:HasTag("RentalExit") then
			assert(p:GetAttribute("Yaw") == 0, "an exit that looks another way")
			p:SetAttribute("Yaw", 90) -- out onto the sand, to the west
			exits += 1
		end
	end
	assert(exits == 3, "exits: " .. exits)
	lot:SetAttribute("BusinessName", "Renta Off-Road del Río")
	K.touch(lot, "name of the business")
	-- its way in from the street
	local way = lot.Entrada
	K.box(lot, "Entrada", 224, 248, 0, 0.4, -243, -222.02, way.Color, way.Material)

	-- signs that name what is not there any more
	local function text(o, want)
		for _, d in o:GetDescendants() do if d:IsA("TextLabel") and d.Text == want then return d end end
		error("no sign says " .. want)
	end
	for _, s in X.SIGNS do
		local o = K.find(s[1])
		local found = 0
		local list = o:GetDescendants()
		for _, d in list do if d:IsA("TextLabel") and d.Text == s[2] then write(d, s[2], s[3]) found += 1 end end
		assert(found == s[4], string.format("%s: %d signs say %s", s[1], found, s[2]))
	end

	-- where two missions start
	local pads = map.MissionPads
	local function pad(name, x, y, z)
		local p = pads[name]
		K.touch(p, string.format("moved to %g, %g", x, z))
		p.CFrame = p.CFrame - p.CFrame.Position + V3(x, y, z)
	end
	pad("Pad_b_gym", 590, 0.8, -47.5)
	pad("Pad_b_mercado", 551, 0.82, 240)
	-- players arrive at the plaza, looking at the church
	local spawn = map.Spawns.Spawn_Mochis
	K.touch(spawn, "moved to the plaza")
	spawn.Size = V3(12, 0.3, 12)
	spawn.CFrame = CF(670, 0.64 - 0.15, 64, -1, 0, 0, 0, 1, 0, 0, 0, -1)
	spawn.Transparency = 1 -- the floor of the plaza is there

	-- The drag strip stays hidden (edit 015): over the off-road bridge, between the two rocks, the dunes hid the heads of two light
	-- towers of the strip. Without the dunes one saw them from four streets; 11 studs shorter they stand behind the bridge
	-- (driving-tests/cloud/hidden_view.luau). What is left over goes into the ground.
	local short = 0
	for _, p in K.find("LosMochis_v4/10_Arrancones/Arrancones_Vivos/Tramo_Playa/Lamparas"):GetDescendants() do
		if p:IsA("BasePart") and p.CFrame.Position.Z > 505 and p.CFrame.Position.X < 1100 then K.shift(p, 0, -11, 0) short += 1 end
	end
	assert(short == 22, "the light towers behind the bridge look different: " .. short)
	print(string.format("moved: gym %d + %d parts, rental %d", n, more, m))
end
