--!native
-- Edit 018: hills of earth and rock around the track, so nobody sees it from the off-road land; plants on top of them
local LINES = { -- x, z, height, half width. Higher where something tall stands behind it
	{ { 60, 750, 9, 9 }, { 92, 747, 15, 12.5 }, { 126, 750, 9.5, 10 }, { 160, 749, 13, 11.5 }, { 196, 748, 11, 10.5 }, { 236, 753, 17, 15 }, { 268, 757, 24, 18.5 }, { 298, 757, 26.5, 19 }, { 324, 756, 21, 17.5 }, { 352, 750, 13, 12.5 },
		{ 388, 748, 10.5, 10.5 }, { 420, 751, 16, 13.5 }, { 446, 749, 12, 11.5 }, { 459, 746, 13, 10 } }, -- up to the brecha
	{ { 499, 746, 13, 10 }, { 520, 750, 17, 13 }, { 556, 748, 10.5, 10.5 }, { 592, 751, 15, 13 }, { 622, 748, 11, 10.5 }, { 664, 752, 18, 14.5 }, { 700, 748, 11, 10.5 }, { 738, 750, 14.5, 12.5 }, { 780, 748, 10.5, 10.5 },
		{ 816, 752, 17, 14.5 }, { 852, 750, 14, 12.5 }, { 884, 746, 15, 12 }, { 893, 724, 12, 8.5 }, { 893, 690, 14.5, 8.5 }, { 893.5, 650, 12, 8 }, { 893, 618, 13.5, 8.5 }, { 892, 600, 9, 7.5 } },
	{ { 482, 766, 10, 8 }, { 495, 769, 12.5, 10 }, { 512, 766, 8, 7 } }, -- a hill in front of the brecha: one has to go around it
	-- loose hills on the outside, so it is no wall
	{ { 104, 772, 6, 11 }, { 122, 776, 8.5, 12 } }, { { 216, 778, 8, 12 }, { 238, 780, 5, 10 } }, { { 392, 774, 7, 11 }, { 410, 778, 9.5, 12 } }, { { 572, 776, 8, 12 }, { 584, 781, 6, 11 } }, { { 690, 777, 9.5, 13 }, { 712, 780, 6, 10 } }, { { 842, 778, 8, 12 }, { 858, 776, 6, 10 } },
}
local function height(x, z)
	local best, high = 0, 0
	for _, line in LINES do
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local ex, ez = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * ex + (z - a[2]) * ez) / (ex * ex + ez * ez), 0, 1)
			local d = math.sqrt((x - a[1] - ex * t) ^ 2 + (z - a[2] - ez * t) ^ 2)
			local wide = (a[4] + (b[4] - a[4]) * t) * (0.94 + 0.16 * math.noise(x / 13, z / 13, 2.3))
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
		for z = 588, 796, 4 do
			local c = { share = 0 }
			for i = 0, 3 do for j = 0, 3 do local h = height(x + i + 0.5, z + j + 0.5) table.insert(c, h) if h > 0.8 then c.share += 1 / 16 end highest = math.max(highest, h) end end
			if c.share > 0 then columns[x * 10000 + z] = c count += 1 end
		end
	end
	local tops, voxels = {}, 0
	t:edit({ 48, 908, -4, 36, 588, 800 }, function(material, fill, x, y, z)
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
		local z = rock and 764 + 4 * B.chance() or 746 + 6 * B.chance()
		if x > 884 then x = 880 end
		local y = B.ground(x, z)
		K.shift(p.it, x - p.x, rock and math.max(0, y - 0.5) or y - 0.5, z - p.z)
	end
end
