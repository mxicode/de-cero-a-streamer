--!native
-- Edit 021: 316 studs more of beach and sea, the rock along them, and the end of the world that much further east
return function(K, roblox, B, t)
	local V3, CF = roblox.Vector3.new, roblox.CFrame
	local Rock = require("./rock")
	local FAR = B.FAR
	local EDGE = 1220 -- the world ended here
	local KEEP = Rock.KEEP // 4 * 4

	-------------------------------------------------------------- slabs and invisible walls
	for _, p in K.find("LosMochis_v4/10_Arrancones/ArranconesPro/PlayaArrancones"):GetChildren() do
		local low, high = B.ends(p)
		assert(math.abs(low - 956) < 0.1 and math.abs(high - EDGE) < 0.1, "another beach: " .. p.Name)
		B.span(p, "X", 956, EDGE + FAR)
	end
	local moved = 0
	for _, p in K.find("Bounds"):GetChildren() do
		local low, high = B.ends(p)
		if high > EDGE then
			moved += 1
			if p.Name == "East" then K.shift(p, FAR, 0, 0) else B.span(p, "X", low, EDGE + 4 + FAR) end
		end
	end
	assert(moved == 4, "invisible walls: " .. moved)

	-------------------------------------------------------------- sea and sand: the same columns as next to them
	local WATER, SAND = { 1100, 340 }, 1100
	t:columns({ -1408, 1664, -1152, 1152 }, function(x, z)
		if x < KEEP then return x, z end
		if x >= EDGE + FAR then return nil end
		if z >= 340 and z < 604 then
			if z < 380 then return WATER[1], WATER[2] end -- (the old rock goes, the new one comes below)
			return SAND, math.max(z, 388)
		end
		return x < EDGE and x or 1180, z
	end)

	-------------------------------------------------------------- the rock (as in 015_hidden_track.luau)
	local DEEP = -12 -- it stands on the ground of the sea
	local columns, highest, count, voxels = {}, 0, 0, 0
	for x = KEEP, 1524, 4 do
		for z = 348, 416, 4 do
			local c = { brown = 0, share = 0 }
			for i = 0, 3 do
				for j = 0, 3 do
					local h, brown = Rock.height(x + i + 0.5, z + j + 0.5)
					h = math.max(h, 0)
					table.insert(c, h)
					highest = math.max(highest, h)
					if h > 1 then c.share += 1 / 16 end
					if brown then c.brown += 1 end
				end
			end
			if c.share > 0 then columns[x * 10000 + z] = c count += 1 end
		end
	end
	t:edit({ KEEP, 1528, DEEP, highest // 4 * 4 + 4, 348, 420 }, function(material, fill, x, y, z)
		local c = columns[x * 10000 + z]
		if not c then return end
		local kind = c.brown > 8 and "Ground" or "Rock"
		if y < 0 then
			if c.share < 0.5 then return end
			voxels += 1
			return kind, 255
		end
		local part = 0
		for i = 1, 16 do part += math.clamp((c[i] - y) / 4, 0, 1) / 16 end
		local f = math.round(part * 255)
		if f < 10 or (material ~= "Air" and material ~= "Water" and fill >= f) then return end
		voxels += 1
		return kind, f
	end)
	print(string.format("   rock: %d columns, %d voxels, up to %.0f studs high", count, voxels, highest))

	-------------------------------------------------------------- the sand along the strip
	-- Roblox draws (and feels) sand higher than one would think: at the lowest corner of the top voxel + 2 + 4 * how full it is.
	-- So the beach lies at 1.5 to 2, over the asphalt (0.4). Until now the server took the sand off the strip and the return lane
	-- each time it started (ArranconesCarrera); here it is right from the beginning, and that part of the script is gone.
	-- Where the crowd stands in the new stretch it goes down as well, to just under the shoulders (0.3); behind the finish line and
	-- toward the sea everything stays on 1.5 as it was
	local UNDER, FLOOR = 102, 133 -- -0.4 and 0.09
	local PLACES = {
		{ 792, B.M.SAND + 4, 440, 504, UNDER }, { 792, B.M.SAND + 4, 392, 416, UNDER }, { B.M.SAND - 44, B.M.SAND + 4, 416, 440, UNDER },
		{ 960, 1236, 416, 440, FLOOR }, { 960, 1236, 504, 548, FLOOR },
	}
	local low, off, rock = 0, 0, 0
	t:edit({ 792, 1480, -4, 64, 392, 548 }, function(material, fill, x, y, z)
		if material == "Air" or material == "Water" then return end
		for _, a in PLACES do
			if x >= a[1] and x < a[2] and z >= a[3] and z < a[4] then
				if material ~= "Sand" then rock += 1 end
				if y >= 0 then off += 1 return "Air", 0 end
				if fill > a[5] then low += 1 return material, a[5] end
				return
			end
		end
	end)
	print(string.format("   sand: %d voxels lower, %d gone (%d of them rock)", low, off, rock))
end
