--!native
-- Edit 019: nobody sees the pits from the street. Two pieces of earth and rock (terrain): a shoulder of the ridge that closes the strip of
-- land between it and the fence of the horse track, down to the way on foot (z 527 to 541, which stays open), and a mound in front of the
-- fence of the pits
local LINES = { -- x, z, height, half width
	{ { 334, 470, 30, 17 }, { 322, 466, 22, 15 }, { 312, 464, 17.5, 13 }, { 303, 463, 16, 10.5 }, { 309, 478, 15.6, 10 }, { 312, 497, 16, 10 }, { 312.5, 516, 16.6, 10 } },
	{ { 315.5, 554.5, 11.5, 8.6 }, { 315, 566, 13.5, 9.2 }, { 315.5, 577.5, 12.5, 8.8 } },
}
local BOXES = { { 288, 340, -4, 44, 440, 528 }, { 304, 328, -4, 20, 544, 588 } }
local function height(x, z)
	local high = 0
	for _, line in LINES do
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local ex, ez = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * ex + (z - a[2]) * ez) / (ex * ex + ez * ez), 0, 1)
			local d = math.sqrt((x - a[1] - ex * t) ^ 2 + (z - a[2] - ez * t) ^ 2)
			local wide = (a[4] + (b[4] - a[4]) * t) * (0.96 + 0.1 * math.noise(x / 13, z / 13, 4.4))
			if d < wide then high = math.max(high, (a[3] + (b[3] - a[3]) * t) * (1 - (d / wide) ^ 2) ^ 0.6 * (0.97 + 0.2 * math.noise(x / 17, z / 17, 2.7)) + 0.8 * math.noise(x / 6, z / 6, 3.1)) end
		end
	end
	return high
end
return function(K, roblox, B, t)
	local voxels, highest = 0, 0
	for _, box in BOXES do
		local columns = {}
		for x = box[1], box[2] - 4, 4 do
			for z = box[5], box[6] - 4, 4 do
				local c = { share = 0 }
				for i = 0, 3 do for j = 0, 3 do local h = height(x + i + 0.5, z + j + 0.5) table.insert(c, h) if h > 0.8 then c.share += 1 / 16 end highest = math.max(highest, h) end end
				if c.share > 0 then columns[x * 10000 + z] = c end
			end
		end
		t:edit(box, function(material, fill, x, y, z)
			local c = columns[x * 10000 + z]
			if not c then return end
			if y < 0 then
				if c.share < 0.6 or (material ~= "Air" and material ~= "Water") then return end
				voxels += 1
				return "Ground", 255
			end
			local part = 0
			for i = 1, 16 do part += math.clamp((c[i] - y) / 4, 0, 1) / 16 end
			local f = math.round(part * 255)
			if f < 10 or (material ~= "Air" and material ~= "Water" and fill >= f) then return end -- (the ridge is higher there)
			voxels += 1
			return (x > 316 and z < 520 or math.noise(x / 9, z / 9, 8.8) + y / 30 > 0.22) and "Rock" or "Ground", f
		end)
	end
	print(string.format("   rock: %d voxels, up to %.0f studs", voxels, highest))
end
