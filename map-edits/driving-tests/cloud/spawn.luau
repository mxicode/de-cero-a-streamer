-- Where does the ride appear when a player calls it? The motorcycle and the horse, called next to hills, rocks, walls and in
-- the streets, looking four ways. Nothing of it may stand inside a rock, a wall or another thing.
--   pack.py spawn.luau [WHAT=moto,caballo] [SAY=1] [ONLY=Pista] [OLD=1]     SAY=1 names every spot with something in it or where nothing came; OLD=1: the way it
-- was until version 193, when only walls and things were looked for, not hills (5 to 7 times as many inside the rock)
local RIDES = { moto = "Moto", caballo = "Caballo" }
if OPT.OLD == "1" then
	local path = "src/place/ServerScriptService/vehicleServer.server.luau"
	local text, n = string.gsub(SRC[path], "{ { yawCF, true }, { across, true }, { yawCF, false } }", "{ { yawCF, false } }")
	local text2, n2 = string.gsub(text, "\n%s+and not workspace:Raycast%(root%.Position, origin %- root%.Position, onlyTerrain%) and %(not try%[2%] or clearOfRock%(h%.Position, try%[1%]%)%) then", " then")
	local text3, n3 = string.gsub(text2, "\tif slope then\n", "\tif false then\n")
	assert(n == 1 and n2 == 1 and n3 == 1, "the server's script reads differently now") SRC[path] = text3
end
World.server()
local me = World.me
local spots = {}
local function add(where, x, z) if not OPT.ONLY or OPT.ONLY == where then table.insert(spots, { where, x, z }) end end
do -- at the foot of the Cerro and on its slopes, along the sierra, at the dunes, along the rock of the hidden strip
	local cx, cz = World.at("cerro", 140, 225)
	for a = 0, 345, 15 do
		for _, r in { 90, 82, 76, 70, 60 } do add("Cerro", cx + math.cos(math.rad(a)) * r, cz + math.sin(math.rad(a)) * r) end
	end
	local _, dz = World.at("sierra", 0, 0)
	for x = -740, -60, 34 do for _, z in { -466, -478, -490 } do add("Sierra", x, z + dz) end end
	for z = 202, 298, 16 do local x, z2 = World.at("dunes", 490, z) add("Dunas", x, z2) add("Dunas", x + 14, z2) end
	local crowd = workspace.Map:GetAttribute("ArranconesVivos") -- (edit 019: at z 426 stand pickups now, so beside the return lane)
	if World.HIDDEN then
		for x = 470, 1130 + World.EAST, 30 do
			add("Pista", x, 440)
			if not crowd then add("Pista", x, 426) elseif x >= 560 then add("Pista", x, 408) end
		end
	end
	if crowd then
		for x = 300, 450, 10 do add("Pits", x, 534) end -- the path one comes in on foot
		for x = 490, 930, 40 do add("Gradas", x, 527) end -- in front of the stands
	end
	-- the streets and the sidewalks in front of the stores
	for x = -660, -200, 23 do add("McAllen", x, -30) add("McAllen", x, 34) end
	for x = 260, 700, 23 do add("Mochis", x, -30) add("Mochis", x, 34) end
end
local terrain = workspace.Terrain
local function solidAt(p) -- is this point inside rock or earth?
	local cell = Vector3.new(math.floor(p.X / 4), math.floor(p.Y / 4), math.floor(p.Z / 4)) * 4
	local mats, occ = terrain:ReadVoxels(Region3.new(cell, cell + Vector3.new(4, 4, 4)), 4)
	return occ[1][1][1] > 0.6 and mats[1][1][1] ~= Enum.Material.Water and mats[1][1][1] ~= Enum.Material.Air
end
local bad = 0
for _, what in string.split(OPT.WHAT or "moto,caballo", ",") do
	local kind = RIDES[what]
	local count = {}
	for _, spot in spots do
		local c = count[spot[1]] or { asked = 0, came = 0, rock = 0, thing = 0, deep = 0, much = 0 }
		count[spot[1]] = c
		World.top = 70
		local ground, hit = World.floor(spot[2], spot[3])
		if not hit or hit.Material == Enum.Material.Water then continue end
		for turn = 0, 3 do
			me.Character:PivotTo(CFrame.new(spot[2], ground + 3, spot[3]) * CFrame.Angles(0, math.rad(90 * turn + 20), 0))
			table.clear(MOCK.server.lastSpawn)
			MOCK.spawned = nil
			MOCK.server.spawnFor(me, what)
			c.asked += 1
			local m = MOCK.spawned
			if not m then
				if OPT.SAY == "1" then print(string.format("   %s: nothing came to %.0f, %.1f, %.0f looking %d, on %s", kind, spot[2], ground, spot[3], 90 * turn + 20, hit.Instance:GetFullName())) end
				continue
			end
			c.came += 1
			local cf, box = m.Chassis.CFrame, m.CuerpoColision
			local at = cf:ToObjectSpace(box.CFrame).Position
			local inside = 0
			for x = -1, 1, 2 do for z = -1, 1, 0.5 do for y = -0.5, 1, 0.5 do
				if solidAt(cf:PointToWorldSpace(at + Vector3.new(x * 0.6, y * box.Size.Y / 2, z * box.Size.Z / 2))) then inside += 1 end
			end end end
			if inside >= 4 then c.much += 1 end
			if inside > 0 then c.rock += 1 c.deep = math.max(c.deep, inside) if OPT.SAY == "1" then print(string.format("   %s: in the rock with %d of 40 points at %.0f, %.0f, %.0f (called from %.0f, %.0f)", kind, inside, cf.X, cf.Y, cf.Z, spot[2], spot[3])) end end
			local op = OverlapParams.new()
			op.FilterDescendantsInstances = { m, me.Character }
			op.RespectCanCollide = true
			local things = workspace:GetPartsInPart(box, op)
			for _, p in things do if not p:IsA("Terrain") then c.thing += 1 if OPT.SAY == "1" then print(string.format("   %s: in %s at %.0f, %.0f", kind, p:GetFullName(), cf.X, cf.Z)) end break end end
			m:Destroy()
		end
		task.wait()
	end
	local asked, wrong = 0, 0
	for name, c in count do
		print(string.format("%-8s %-8s called %3d times, came %3d, touching rock %3d (up to %2d of 40 points), inside something %d", kind, name, c.asked, c.came, c.rock, c.deep, c.thing))
		asked, wrong = asked + c.asked, wrong + c.much + c.thing + (c.asked - c.came)
	end
	-- (somebody can stand in a cleft where nothing fits: one in 200 may be wrong)
	print(string.format("%s: %d of %d not good", kind, wrong, asked))
	if wrong > asked / 200 then bad += 1 end
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
