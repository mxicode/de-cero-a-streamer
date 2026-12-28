--!native
--[[
  The rock that hides the clandestine drag strip from the city: how high it is at any x, z. Studs; only numbers in here.
  015_hidden_track.luau puts it into the terrain, look.luau writes it down to look at it.

  Three pieces: the sierra between the city and the return lane, which also closes the end of the Arena road; the rock on the
  right side of that road, which leaves a gap of 29 studs and hides what is behind it; and the rocks on the beach.
  At the end of Av. Centro Norte the sierra stands 24 studs back: who comes too fast has room there, and the way to the
  dunes stays open.
  The rock never gets out of the outlines below: the noise only takes away from them.
]]
local R = {}

-- outline: corners in order. crest: { x, z, height }, in between it goes over from one to the next. deep: how far from
-- the edge the rock has its full height. bays: how far the noise may cut into the outline { up to x, studs }.
R.RANGES = {
	{
		name = "Sierra",
		outline = {
			{ 440, 421 }, { 476, 421 }, { 556, 390 }, { 908, 390 }, { 907, 372 }, { 902, 362 }, { 888, 359 }, { 874, 364 }, { 858, 373 }, { 808, 372 }, { 800, 360 },
			{ 789, 362 }, { 786, 372 }, { 705, 372 }, { 703, 360 }, { 695, 354 }, { 687, 358 }, { 682, 374 }, { 658, 377 }, { 622, 377 }, { 616, 369 },
			{ 586, 370 }, { 566, 374 }, { 548, 377 }, { 480, 377 }, { 470, 368 }, { 467, 343 }, { 386, 343 }, { 380, 350 }, { 382, 367 }, { 436, 367 }, { 440, 372 },
		},
		crest = {
			{ 384, 355, 32 }, { 410, 355, 40 }, { 436, 360, 48 }, { 458, 384, 58 }, { 500, 393, 60 }, { 536, 388, 54 }, { 564, 382, 50 }, { 600, 380, 47 },
			{ 640, 384, 42 }, { 672, 382, 46 }, { 695, 372, 54 }, { 740, 382, 44 }, { 776, 382, 47 }, { 797, 374, 54 }, { 834, 381, 46 }, { 866, 380, 44 },
			{ 888, 374, 46 }, { 904, 380, 38 },
		},
		deep = 12,
		bays = { { 436, 3 }, { 474, 5 }, { 530, 3 }, { 600, 1 }, { 684, 1.5 }, { 704, 4 }, { 2000, 2 } },
	},
	{
		name = "Paso",
		outline = {
			{ 372, 397 }, { 406, 396 }, { 412, 401 }, { 412, 416 }, { 408, 420 }, { 408, 516 }, { 402, 522 }, { 336, 522 }, { 322, 506 }, { 318, 470 }, { 324, 444 }, { 340, 430 }, { 356, 412 },
		},
		crest = { { 394, 408, 46 }, { 384, 440, 52 }, { 360, 470, 50 }, { 392, 490, 46 }, { 350, 510, 38 } },
		deep = 13,
		bays = { { 370, 4 }, { 394, 2.5 }, { 2000, 1 } },
	},
	{
		name = "Costa",
		outline = {
			{ 943, 388 }, { 1090, 387 }, { 1110, 382 }, { 1170, 382 }, { 1190, 394 }, { 1202, 416 }, { 1212, 410 }, { 1212, 376 }, { 1186, 362 },
			{ 1140, 354 }, { 1084, 360 }, { 1030, 352 }, { 984, 356 }, { 958, 360 }, { 943, 364 },
		},
		crest = { { 946, 376, 38 }, { 980, 372, 40 }, { 1030, 370, 42 }, { 1084, 374, 36 }, { 1140, 368, 40 }, { 1180, 374, 38 }, { 1206, 400, 28 } },
		deep = 12,
		bays = { { 954, 1 }, { 1000, 3 }, { 2000, 5 } },
	},
}

local function smooth(a, b, v) local t = math.clamp((v - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function random(i, j, k) local v = math.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453 return v - math.floor(v) end

-- distance to the outline, positive inside
function R.inside(outline, x, z)
	local best, inside = math.huge, false
	local n = #outline
	for i = 1, n do
		local a, b = outline[i], outline[i % n + 1]
		local ex, ez, px, pz = b[1] - a[1], b[2] - a[2], x - a[1], z - a[2]
		local t = math.clamp((px * ex + pz * ez) / (ex * ex + ez * ez), 0, 1)
		best = math.min(best, math.sqrt((px - ex * t) ^ 2 + (pz - ez * t) ^ 2))
		if (a[2] > z) ~= (b[2] > z) and x < a[1] + (z - a[2]) / ez * ex then inside = not inside end
	end
	return if inside then best else -best
end

local function between(points, x, z)
	local sum, weight = 0, 0
	for _, p in points do
		local w = 1 / ((x - p[1]) ^ 2 + (z - p[2]) ^ 2 + 9) ^ 1.6
		sum += p[3] * w weight += w
	end
	return sum / weight
end

-- the rock is made of towers about 24 studs wide with cracks between them: number of the tower, and how far from a crack
local WIDE = 25
local function tower(x, z)
	local wx = x + 5 * math.noise(x / 19, z / 19, 1.5)
	local wz = z + 5 * math.noise(x / 19, z / 19, 8.5)
	local ci, cj = math.floor(wx / WIDE), math.floor(wz / WIDE)
	local f1, f2, id = math.huge, math.huge, 0
	for i = ci - 1, ci + 1 do
		for j = cj - 1, cj + 1 do
			local px, pz = (i + 0.15 + 0.7 * random(i, j, 1)) * WIDE, (j + 0.15 + 0.7 * random(i, j, 2)) * WIDE
			local d = math.sqrt((wx - px) ^ 2 + (wz - pz) ^ 2)
			if d < f1 then f1, f2, id = d, f1, random(i, j, 3) elseif d < f2 then f2 = d end
		end
	end
	return id, f2 - f1
end

-- height of the rock at x, z (0 = none) and whether it is brown there
function R.height(x, z)
	local high, brown = 0, false
	for _, range in R.RANGES do
		local d = R.inside(range.outline, x, z)
		if d > 0 then
			local id, crack = tower(x, z)
			local open = smooth(0, 7, crack)
			local bay
			for _, b in range.bays do if x <= b[1] then bay = b[2] break end end
			local e = d - bay * (0.5 + 0.6 * math.noise(x / 17, z / 17, 3.7)) - (1 - open) * bay * 0.5
			if e > 0 then
				local crest = between(range.crest, x, z) * (0.88 + 0.24 * id) * (1 + 0.1 * math.noise(x / 31, z / 31, 9.1))
				local h = crest * math.sqrt(1 - (1 - math.min(1, e / range.deep)) ^ 3) * (0.9 + 0.1 * open) -- steep foot, round top
				-- ledges, as in layered rock
				local step = 11
				local k = math.floor(h / step)
				local f = h / step - k
				h = (k + f + 0.55 * (smooth(0.2, 0.8, f) - f)) * step + 1.3 * math.noise(x / 8, z / 8, 1.3)
				if h > high then high, brown = h, (id * 7.31) % 1 < 0.3 end
			end
		end
	end
	return high, brown
end

return R
