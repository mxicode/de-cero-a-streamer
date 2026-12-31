--!native
-- Edit 018: hills of earth and rock around the track, so nobody sees it from the off-road land; plants on top of them
local LINES = { -- x, z, height, half width
	{ { 62, 749, 9, 10 }, { 110, 747, 12, 11.5 }, { 170, 748, 10, 10.5 }, { 230, 746.5, 13, 12 }, { 300, 748, 11, 11 }, { 360, 747, 14, 12 }, { 420, 748, 11, 11 }, { 458, 747, 13, 11 } }, -- up to the brecha
	{ { 500, 747, 13, 11 }, { 540, 748, 11, 11 }, { 600, 747, 14, 12 }, { 660, 748, 11, 11 }, { 720, 746.5, 13.5, 12 }, { 790, 748, 11, 11 }, { 850, 747, 14, 12 }, { 884, 744, 13, 11 }, { 893, 724, 12, 8.5 }, { 893, 690, 14, 8.5 },
		{ 893.5, 650, 12, 8 }, { 893, 618, 13, 8.5 }, { 892, 600, 9, 7.5 } },
	{ { 484, 763, 10, 8 }, { 496, 766, 11, 9 }, { 512, 764, 8, 7 } }, -- a hill in front of the brecha: one has to go around it
}
local function height(x, z)
	local best, high = 0, 0
	for _, line in LINES do
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local ex, ez = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * ex + (z - a[2]) * ez) / (ex * ex + ez * ez), 0, 1)
			local d = math.sqrt((x - a[1] - ex * t) ^ 2 + (z - a[2] - ez * t) ^ 2)
			local wide = (a[4] + (b[4] - a[4]) * t) * (0.94 + 0.10 * math.noise(x / 13, z / 13, 2.3))
			if d < wide then
				local h = (a[3] + (b[3] - a[3]) * t) * (1 - (d / wide) ^ 2) ^ 0.75 * (0.92 + 0.34 * math.noise(x / 21, z / 21, 5.1)) + 0.9 * math.noise(x / 6, z / 6, 1.7)
				high = math.max(high, h)
			end
		end
	end
	return high
end
return function(K, roblox, B, t)
	local V3, CF = roblox.Vector3.new, roblox.CFrame
	local columns, count, highest = {}, 0, 0
	for x = 48, 904, 4 do
		for z = 588, 776, 4 do
			local c = { share = 0 }
			for i = 0, 3 do for j = 0, 3 do local h = height(x + i + 0.5, z + j + 0.5) table.insert(c, h) if h > 0.8 then c.share += 1 / 16 end highest = math.max(highest, h) end end
			if c.share > 0 then columns[x * 10000 + z] = c count += 1 end
		end
	end
	local tops, voxels = {}, 0
	t:edit({ 48, 908, -4, 20, 588, 780 }, function(material, fill, x, y, z)
		local c = columns[x * 10000 + z]
		if not c then return end
		assert(material == "Air" or y < 0, string.format("there is terrain already at %d %d %d", x, y, z))
		if y < 0 then if c.share < 0.6 then return end voxels += 1 return "Ground", 255 end
		local part = 0
		for i = 1, 16 do part += math.clamp((c[i] - y) / 4, 0, 1) / 16 end
		local f = math.round(part * 255)
		if f < 10 then return end
		voxels += 1
		tops[x * 10000 + z] = math.max(tops[x * 10000 + z] or 0, y + 4 * f / 255)
		return math.noise(x / 17, z / 11, 8.8) + y / 40 > 0.22 and "Rock" or "Ground", f
	end)
	print(string.format("   hills: %d columns, %d voxels, up to %.0f studs", count, voxels, highest))
	B.ground = function(x, z) return tops[x // 4 * 4 * 10000 + z // 4 * 4] or 0 end

	-- the plants: along the hills, evenly, rocks at their foot
	local spots = {}
	for i = 0, 40 do table.insert(spots, 76 + i * 20.5) end
	local nth = 0
	for _, p in B.plants do
		nth += 1
		local rock = p.kind == "Peña"
		local x = spots[(nth * 7) % #spots + 1] + 6 * (B.chance() - 0.5)
		if x > 456 and x < 502 then x += 52 end
		local z = rock and 758 + 3 * B.chance() or 744 + 6 * B.chance()
		if x > 884 then x = 880 end
		local y = B.ground(x, z)
		K.shift(p.it, x - p.x, rock and math.max(0, y - 0.5) or y - 0.5, z - p.z)
	end
end
