--[[
  The wide streets themselves: asphalt, paint, sidewalks with round corners, crosswalks. Everything is made of copies of the
  old pieces (same material and color), in the same folders and with the same names. The round pieces come from corners.luau
  (made in Roblox's cloud). All numbers are places on the NEW map.
]]
local M = require("./moves")

local S = {}

-- asphalt: folder, name, x0, x1, z0, z1, top. Streets are cut at crossings, so no two pieces lie in each other.
S.ASPHALT = {
	{ "Roads", "Highway_McAllen", -698, -50, -44, 44, 0.44 },
	{ "Roads", "Highway_McAllen", -708, -698, -20, 20, 0.44 }, -- narrows to the entrance of the dealership
	{ "Roads", "Highway_LosMochis", 50, 800, -44, 44, 0.44 },
	{ "Roads", "ArenaRoad_W", -338, -56, 370, 426, 0.44 },
	{ "Roads", "ArenaRoad_E", 56, 436, 370, 426, 0.44 },
	{ "McAllen_v4/Calles", "Calle_Arena_W", -338, -282, 44, 370, 0.42 },
	{ "McAllen_v4/Calles", "Calle_Sur_W", -338, -282, -166, -44, 0.42 },
	{ "McAllen_v4/Calles", "Expressway_Sur", -832, -205, -222, -166, 0.43 },
	{ "McAllen_v4/Calles", "Av_Main_Norte", -538, -482, 44, 152, 0.42 },
	{ "McAllen_v4/Calles", "Av_Main_Norte", -522, -498, 152, 188, 0.42 }, -- through the arch of the speedway
	{ "McAllen_v4/Calles", "Av_Main_Sur", -538, -482, -166, -44, 0.42 },
	{ "McAllen_v4/Calles", "Av_Main_Sur", -538, -482, -494, -222, 0.42 },
	{ "McAllen_v4/Calles", "Av_Ware_Sur", -698, -642, -166, -44, 0.42 },
	{ "McAllen_v4/Calles", "Av_Ware_Sur", -698, -642, -494, -222, 0.42 },
	{ "LosMochis_v4/Calles", "Calle_Arena", 222, 278, 44, 370, 0.42 },
	{ "LosMochis_v4/Calles", "Calle_Sur", 204, 260, -166, -44, 0.42 },
	{ "LosMochis_v4/Calles", "Calle_Malecon_Sur", 204, 788, -222, -166, 0.43 },
	{ "LosMochis_v4/Calles", "Av_Centro_Norte", 482, 538, 44, 353, 0.42 },
	{ "LosMochis_v4/Calles", "Av_Centro_Sur", 482, 538, -166, -44, 0.42 },
	{ "LosMochis_v4/Calles", "Av_Centro_Sur", 482, 538, -404, -222, 0.42 },
	{ "LosMochis_v4/Calles", "Av_Estadio_Norte", 642, 698, 44, 252, 0.42 },
	{ "LosMochis_v4/Calles", "Av_Estadio_Sur", 642, 698, -166, -44, 0.42 },
	{ "LosMochis_v4/Calles", "Av_Estadio_Sur", 642, 698, -534, -222, 0.42 },
	{ "LosMochis_v4/Calles", "Calle_Colonia", 278, 482, 174, 218, 0.43 },
}

-- sidewalks: "x" = runs along x at the edge z (or "z": runs along z at the edge x), side, start, then { end, depth, kind }.
-- No kind = raised, with a curb; "flat" = driveway, level with the street; "none" = nothing.
S.RUNS = {
	-- boulevard
	{ "x", -44, -1, -642, { -538, 8 } },
	{ "x", -44, -1, -482, { -338, 8 } },
	{ "x", -44, -1, -282, { -200, 8 } },
	{ "x", -44, -1, 260, { 482, 8 } },
	{ "x", -44, -1, 538, { 642, 8 } },
	{ "x", -44, -1, 698, { 800, 8 } },
	{ "x", 44, 1, -698, { -538, 8 } },
	{ "x", 44, 1, -482, { -338, 8 } },
	{ "x", 44, 1, -282, { -200, 8 } },
	{ "x", 44, 1, 200, { 222, 8 } },
	{ "x", 44, 1, 278, { 482, 8 } },
	{ "x", 44, 1, 538, { 642, 8 } },
	{ "x", 44, 1, 698, { 800, 8 } },
	{ "z", -698, -1, -44, { -20, 10 } }, -- the end of the boulevard, beside the entrance of the dealership
	{ "z", -698, -1, 20, { 44, 10 } },
	-- Expressway
	{ "x", -222, -1, -832, { -698, 12 } },
	{ "x", -222, -1, -642, { -538, 8 } },
	{ "x", -222, -1, -482, { -434, 12 }, { -426, 8 }, { -410, 4 }, { -402, 8 }, { -364, 12 }, { -321, 8 }, { -235, 4, "flat" }, { -205, 12 } },
	{ "x", -166, 1, -832, { -698, 8 } },
	{ "x", -166, 1, -642, { -538, 8 } },
	{ "x", -166, 1, -482, { -338, 8 } },
	{ "x", -166, 1, -282, { -205, 12 } },
	-- Malecón Sur
	{ "x", -222, -1, 204, { 330, 6 }, { 352, 7, "flat" }, { 424, 6 }, { 462, 8, "flat" }, { 482, 8 } },
	{ "x", -222, -1, 538, { 642, 8 } },
	{ "x", -222, -1, 698, { 788, 8 } },
	{ "x", -166, 1, 260, { 306, 8 }, { 482, 12 } },
	{ "x", -166, 1, 538, { 642, 12 } },
	{ "x", -166, 1, 698, { 788, 6 } },
	-- Arena road
	{ "x", 370, -1, -282, { -118, 12 }, { -106, 12, "flat" }, { -56, 12 } },
	{ "x", 426, 1, -338, { -118, 12 }, { -106, 12, "flat" }, { -56, 12 } },
	{ "x", 370, -1, 56, { 222, 12 } },
	{ "x", 370, -1, 278, { 436, 12 } },
	{ "x", 426, 1, 56, { 290, 12 }, { 402, 8 }, { 414, 4 } },
	{ "z", 436, 1, 370, { 393, 4 } },
	{ "z", 436, 1, 412, { 426, 4 } },
	-- Colonia
	{ "x", 174, -1, 278, { 322, 8 }, { 330, 8, "flat" }, { 354, 8 }, { 370, 8, "flat" }, { 394, 8 }, { 402, 8, "flat" }, { 426, 8 }, { 442, 8, "flat" }, { 482, 8 } },
	{ "x", 218, 1, 278, { 482, 8 } },
	-- McAllen, north and south
	{ "z", -338, -1, 44, { 426, 8 } },
	{ "z", -282, 1, 44, { 66, 6 }, { 120, 6, "flat" }, { 128, 6 }, { 370, 12 } },
	{ "z", -338, -1, -166, { -90, 12 }, { -44, 8 } },
	{ "z", -282, 1, -166, { -130, 12 }, { -122, 6 }, { -66, 6, "flat" }, { -44, 6 } },
	{ "z", -538, -1, 44, { 152, 8 } },
	{ "z", -482, 1, 44, { 152, 8 } },
	{ "z", -538, -1, -494, { -264, 4 }, { -252, 4, "flat" }, { -222, 4 } },
	{ "z", -538, -1, -166, { -84, 8 }, { -66, 4, "flat" }, { -44, 4 } },
	{ "z", -482, 1, -494, { -222, 8 } },
	{ "z", -482, 1, -166, { -44, 8 } },
	{ "z", -698, -1, -494, { -330, 8 }, { -314, 12, "flat" }, { -222, 8 } },
	{ "z", -698, -1, -166, { -44, 8 } },
	{ "z", -642, 1, -494, { -222, 4 } },
	{ "z", -642, 1, -166, { -84, 8 }, { -66, 4, "flat" }, { -44, 4 } },
	-- Los Mochis, north and south
	{ "z", 222, -1, 44, { 269.5, 12 }, { 276.5, 12, "none" }, { 370, 12 } }, -- the gap: stairs of the Cerro
	{ "z", 278, 1, 44, { 85, 8 }, { 137, 5, "flat" }, { 174, 8 } },
	{ "z", 278, 1, 218, { 252, 8 }, { 370, 12 } },
	{ "z", 204, -1, -222, { -72, 10 }, { -44, 4, "flat" } },
	{ "z", 260, 1, -166, { -124, 8 }, { -44, 10 } },
	{ "z", 482, -1, 44, { 85, 4 }, { 137, 4, "flat" }, { 174, 8 } },
	{ "z", 482, -1, 218, { 353, 12 } },
	{ "z", 538, 1, 44, { 148, 7 }, { 196, 12 }, { 353, 8 } },
	{ "z", 482, -1, -404, { -284, 12 }, { -240, 4, "flat" }, { -222, 4 } },
	{ "z", 482, -1, -166, { -146, 6 }, { -96, 6, "flat" }, { -44, 4 } },
	{ "z", 538, 1, -404, { -222, 7 } },
	{ "z", 538, 1, -166, { -74, 7 }, { -44, 4 } },
	{ "z", 642, -1, 44, { 148, 7 }, { 196, 12 }, { 252, 8 } },
	{ "z", 698, 1, 44, { 196, 12 }, { 252, 8 } },
	{ "z", 642, -1, -404, { -222, 7 } },
	{ "z", 642, -1, -166, { -144, 12 }, { -74, 6 }, { -44, 4 } },
	{ "z", 698, 1, -404, { -222, 12 } },
	{ "z", 698, 1, -166, { -44, 12 } },
}

-- sidewalk that goes around the outside of a bend: x0, x1, z0, z1 (raised, no curb)
S.FILL = {
	{ -708, -698, 44, 52 }, -- end of the boulevard
	{ 194, 204, -228, -222 }, -- Calle Sur and Malecón
	{ -346, -338, 426, 438 }, -- Calle Arena West and the Arena road
}

-- crossings: x0, x1, z0, z1, and the sides on which a street leads away (with a crosswalk)
S.CROSSINGS = {
	{ -698, -642, -44, 44, "ES" },
	{ -538, -482, -44, 44, "WENS" },
	{ -338, -282, -44, 44, "WENS" },
	{ -338, -282, 370, 426, "ES" },
	{ -698, -642, -222, -166, "WENS" },
	{ -538, -482, -222, -166, "WENS" },
	{ -338, -282, -222, -166, "WEN" },
	{ 204, 278, -44, 44, "WENS" }, -- Calle Arena (north) and Calle Sur (south) are not opposite each other
	{ 482, 538, -44, 44, "WENS" },
	{ 642, 698, -44, 44, "WENS" },
	{ 204, 260, -222, -166, "EN" },
	{ 482, 538, -222, -166, "WENS" },
	{ 642, 698, -222, -166, "WENS" },
	{ 222, 278, 174, 218, "ENS" },
	{ 482, 538, 174, 218, "WNS" },
	{ 222, 278, 370, 426, "WES" },
}

S.ROUND = 20 -- radius of a round corner
-- less round where a wall stands close: the walls of Las Palmas, the furniture store and the barber shop
S.TIGHTER = { ["-642,-222"] = 16, ["-538,-222"] = 16, ["482,-44"] = 14, ["482,44"] = 14 }

-- every round corner: { x, z, sx, sz, r, wx, wz }: the block lies towards sx, sz; its sidewalks are wx and wz deep
function S.corners()
	local at = {}
	-- depth of the sidewalk along the edge that begins (or ends) at v and runs towards `into`
	local function depth(axis, edge, side, v, into)
		for _, run in S.RUNS do
			if run[1] == axis and run[2] == edge and run[3] == side then
				if into > 0 and run[4] == v and run[5][3] == nil then return run[5][2] end
				local last = run[#run]
				if into < 0 and last[1] == v and last[3] == nil then return last[2] end
			end
		end
	end
	for _, c in S.CROSSINGS do
		for _, sx in { -1, 1 } do for _, sz in { -1, 1 } do
			local x, z = sx < 0 and c[1] or c[2], sz < 0 and c[3] or c[4]
			-- Calle Arena and Calle Sur are not opposite each other
			if c[1] == 204 and c[2] == 278 then x = sz > 0 and (sx < 0 and 222 or 278) or (sx < 0 and 204 or 260) end
			local wz, wx = depth("x", z, sz, x, sx), depth("z", x, sx, z, sz)
			if wz and wx then table.insert(at, { x, z, sx, sz, S.TIGHTER[x .. "," .. z] or S.ROUND, wx, wz }) end
		end end
	end
	return at
end
-- corners.luau makes them for the corner that opens to +x and +z; the others are the same pieces turned
function S.kind(c)
	local a, b = c[6], c[7]
	if c[3] ~= c[4] then a, b = b, a end
	return string.format("%d_%d_%d", c[5], a, b)
end
function S.turn(c) return c[3] > 0 and (c[4] > 0 and 0 or 90) or (c[4] > 0 and 270 or 180) end

function S.build(roblox, map, shift, shapes)
	local V3, CF = roblox.Vector3, roblox.CFrame
	local find = shift.find
	local count = {}
	local function first(path, name)
		for _, p in find(path):GetChildren() do if p.Name == name then return p end end
		error("no " .. name .. " in " .. path)
	end
	-- copies to start from
	local FROM = {
		asphalt = first("Roads", "Highway_McAllen"), calle = first("McAllen_v4/Calles", "Calle_Arena_W"), yellow = first("Roads", "Highway_McAllen_Line"),
		edge = first("McAllen_v4/Calles", "EdgeLine"), walk = first("Q2_Calles/Banquetas", "Banqueta"), curb = first("Q2_Calles/Banquetas", "Bordillo"),
		flat = first("McAllen_v4/Calles", "Banqueta_N"), stripe = first("Q2_Calles/PasosPeatonales", "Cebra"), stop = first("Q2_Calles/PasosPeatonales", "LineaAlto"),
		dash = first("Q2_Calles/Marcas", "Carril"),
	}
	for k, p in FROM do FROM[k] = p:Clone() end
	local function slab(kind, path, name, x0, x1, z0, z1, y0, y1)
		assert(x1 > x0 and z1 > z0 and y1 > y0, name)
		local p = FROM[kind]:Clone()
		p.Name = name
		p.CFrame = CF.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
		p.Size = V3.new(x1 - x0, y1 - y0, z1 - z0)
		p.Parent = find(path)
		count[name] = (count[name] or 0) + 1
		return p
	end
	S.slab = slab

	for _, a in S.ASPHALT do
		local p = slab(a[1] == "Roads" and "asphalt" or "calle", a[1], a[2], a[3], a[4], a[5], a[6], 0, a[7])
	end

	-- round corners
	local corners = S.corners()
	local round = {} -- "x,z,sx,sz" of the corner -> radius: that far its pieces go along each street
	local WALKS = "Q2_Calles/Banquetas"
	for _, c in corners do
		local x, z, sx, sz, r, wx, wz = table.unpack(c)
		round[x .. "," .. z .. "," .. sx .. "," .. sz] = r
		local kind, turn = S.kind(c), CF.Angles(0, math.rad(S.turn(c)), 0)
		for _, piece in { { "Esquina_", "Banqueta", FROM.walk }, { "Cordon_", "Bordillo", FROM.curb }, { "Asfalto_", "Esquina", FROM.calle } } do
			local from = shapes:FindFirstChild(piece[1] .. (piece[1] == "Esquina_" and kind or tostring(r)))
			assert(from, "corners.luau has no " .. piece[1] .. kind)
			local p = from:Clone()
			p.Name = piece[2]
			p.Material, p.Color = piece[3].Material, piece[3].Color
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = piece[3].CanCollide, piece[3].CanTouch, piece[3].CanQuery, piece[3].CastShadow
			p.CFrame = CF.new(x, 0, z) * turn * from.CFrame
			p.Parent = find(WALKS)
			count[piece[1]] = (count[piece[1]] or 0) + 1
		end
	end

	-- straight sidewalks between them
	local function covered(axis, edge, side, v, into)
		if axis == "x" then return round[v .. "," .. edge .. "," .. into .. "," .. side] or 0 end
		return round[edge .. "," .. v .. "," .. side .. "," .. into] or 0
	end
	for _, run in S.RUNS do
		local axis, edge, side, at = run[1], run[2], run[3], run[4]
		local from = at + covered(axis, edge, side, at, 1)
		local stop = run[#run][1] - covered(axis, edge, side, run[#run][1], -1)
		for i = 5, #run do
			local to, depth, kind = run[i][1], run[i][2], run[i][3]
			local a, b = math.max(at, from), math.min(to, stop)
			at = to
			if kind == "none" or b - a < 0.05 then continue end
			local u0, u1 = side > 0 and edge or edge - depth, side > 0 and edge + depth or edge
			local c0, c1 = side > 0 and edge or edge - 0.6, side > 0 and edge + 0.6 or edge
			local function put(k, name, lo, hi, y0, y1)
				if axis == "x" then slab(k, WALKS, name, a, b, lo, hi, y0, y1) else slab(k, WALKS, name, lo, hi, a, b, y0, y1) end
			end
			if kind == "flat" then put("flat", "Cochera", u0, u1, 0, 0.41)
			else
				put("walk", "Banqueta", u0, u1, 0, 0.62)
				put("curb", "Bordillo", c0, c1, 0.62, 0.7)
			end
		end
	end

	for _, f in S.FILL do slab("walk", WALKS, "Banqueta", f[1], f[2], f[3], f[4], 0, 0.62) end

	S.paint(slab, count)
	S.count, S.placed = count, corners
	return S
end

-- lines, dashes, crosswalks. y: the tops of the streets are 0.42 to 0.44, the paint lies just above.
function S.paint(slab, count)
	local PASO, MARCAS, MC, LM = "Q2_Calles/PasosPeatonales", "Q2_Calles/Marcas", "McAllen_v4/Calles", "LosMochis_v4/Calles"
	local Y0, Y1 = 0.41, 0.47
	-- crosswalks (stripes 4 wide, 4 apart, 8 long) and the lines to stop at, on every side of a crossing
	local function walk(axis, edge, out, lo, hi, skip, stopLo, stopHi)
		local a, b = edge + out * 8, edge + out * 16
		a, b = math.min(a, b), math.max(a, b)
		local n = math.floor((hi - lo) / 8)
		local at = (lo + hi) / 2 - (n * 8 - 4) / 2
		for i = 0, n - 1 do
			local s0 = at + i * 8
			if not (skip and s0 < 3.2 and s0 + 4 > -3.2) then
				if axis == "x" then slab("stripe", PASO, "Cebra", a, b, s0, s0 + 4, Y0, Y1) else slab("stripe", PASO, "Cebra", s0, s0 + 4, a, b, Y0, Y1) end
			end
		end
		local l0, l1 = edge + out * 18, edge + out * 19.4
		l0, l1 = math.min(l0, l1), math.max(l0, l1)
		if axis == "x" then slab("stop", PASO, "LineaAlto", l0, l1, stopLo, stopHi, Y0, Y1) else slab("stop", PASO, "LineaAlto", stopLo, stopHi, l0, l1, Y0, Y1) end
	end
	local MEDIAN = M.MEDIAN
	local function median(x) for _, m in MEDIAN do if x > m[1] - 1 and x < m[2] + 1 then return true end end return false end
	for _, c in S.CROSSINGS do
		local x0, x1, z0, z1, legs = table.unpack(c)
		local odd = x0 == 204 and x1 == 278
		local zm = (z0 + z1) / 2
		-- cars keep to the right: towards +x they drive on the +z side, towards +z on the -x side
		if string.find(legs, "W") then walk("x", x0, -1, z0, z1, median(x0 - 12), zm + 0.8, z1 - 0.8) end
		if string.find(legs, "E") then walk("x", x1, 1, z0, z1, median(x1 + 12), z0 + 0.8, zm - 0.8) end
		if string.find(legs, "S") then
			local a, b = odd and 204 or x0, odd and 260 or x1
			walk("z", z0, -1, a, b, false, a + 0.8, (a + b) / 2 - 0.8)
		end
		if string.find(legs, "N") then
			local a, b = odd and 222 or x0, odd and 278 or x1
			walk("z", z1, 1, a, b, false, (a + b) / 2 + 0.8, b - 0.8)
		end
	end
	-- over the beach promenade at the stadium
	for i = 0, 6 do slab("stripe", "LosMochis_v4/Calles/CruceMalecon", "Cebra", 644 + i * 8, 648 + i * 8, -468, -428, Y0, Y1) end

	-- lines along the streets, block by block: middle of the street, from, to, where the white dashes run, yellow in the
	-- middle?, how much of each end stays free, where the white lines at the edge run
	local function lines(axis, folder, name, mid, from, to, dashes, yellow, gapA, gapB, edges, y0, y1)
		local a, b = from + gapA, to - gapB
		if b - a < 6 then return end
		local function put(kind, path, n, off, w, s, e)
			if axis == "x" then slab(kind, path, n, s, e, mid + off - w / 2, mid + off + w / 2, y0 or Y0, y1 or Y1)
			else slab(kind, path, n, mid + off - w / 2, mid + off + w / 2, s, e, y0 or Y0, y1 or Y1) end
		end
		if yellow then put("yellow", folder, name .. "_Line", -0.55, 0.5, a, b) put("yellow", folder, name .. "_Line", 0.55, 0.5, a, b) end
		local ea, eb = from + (gapA > 0 and 20 or 0), to - (gapB > 0 and 20 or 0)
		if edges then for _, off in edges do put("edge", folder ~= "Roads" and folder or a < 0 and MC or LM, "EdgeLine", off, 0.5, ea, eb) end end
		local n = math.floor((b - a + 30) / 40)
		local start = (a + b) / 2 - (n * 40 - 30) / 2
		for i = 0, n - 1 do for _, off in dashes do put("dash", MARCAS, "Carril", off, 0.5, start + i * 40, start + i * 40 + 10) end end
	end
	local G = 19.4 -- the lines begin where cars stop
	local BLVD, EDGE = { -30.5, -17.5, 17.5, 30.5 }, { -42.2, 42.2 }
	lines("x", "Roads", "Highway_McAllen", 0, -642, -538, BLVD, true, G, G, EDGE)
	lines("x", "Roads", "Highway_McAllen", 0, -482, -338, BLVD, false, G, G, EDGE)
	lines("x", "Roads", "Highway_McAllen", 0, -282, -200, BLVD, true, G, 0, EDGE)
	lines("x", "Roads", "Highway_McAllen", 0, -106, -51, BLVD, true, 0, 0, EDGE)
	lines("x", "Roads", "Highway_McAllen", 0, -200, -106, { -30.5, 17.5, 30.5 }, false, 0, 0, nil) -- between the booths, and out of the country beside them
	lines("x", "Border", "Bridge", 0, -51, 51, BLVD, true, 0, 0, EDGE, 0.45, 0.51)
	lines("x", "Roads", "Highway_LosMochis", 0, 51, 100, BLVD, true, 0, 0, EDGE)
	lines("x", "Roads", "Highway_LosMochis", 0, 100, 204, { -30.5, -17.5, 17.5, 30.5 }, false, 0, G, nil)
	lines("x", "Roads", "Highway_LosMochis", 0, 278, 482, BLVD, false, G, G, EDGE)
	lines("x", "Roads", "Highway_LosMochis", 0, 538, 642, BLVD, true, G, G, EDGE)
	lines("x", "Roads", "Highway_LosMochis", 0, 698, 800, BLVD, true, G, 0, EDGE)
	local AV, SIDE = { -14, 14 }, { -26.2, 26.2 }
	lines("x", "Roads", "ArenaRoad_W", 398, -282, -56, AV, true, G, 0, SIDE)
	lines("x", "Roads", "ArenaRoad_E", 398, 56, 222, AV, true, 0, G, SIDE)
	lines("x", "Roads", "ArenaRoad_E", 398, 278, 436, AV, true, G, 0, SIDE)
	lines("x", MC, "Expressway_Sur", -194, -832, -698, AV, true, 0, G, SIDE)
	lines("x", MC, "Expressway_Sur", -194, -642, -538, AV, true, G, G, SIDE)
	lines("x", MC, "Expressway_Sur", -194, -482, -338, AV, true, G, G, SIDE)
	lines("x", MC, "Expressway_Sur", -194, -282, -205, AV, true, G, 0, SIDE)
	lines("z", MC, "Calle_Arena_W", -310, 44, 370, AV, true, G, G, SIDE)
	lines("z", MC, "Calle_Sur_W", -310, -166, -44, AV, true, G, G, SIDE)
	lines("z", MC, "Av_Main_Norte", -510, 44, 152, AV, true, G, 0, SIDE)
	lines("z", MC, "Av_Main_Sur", -510, -166, -44, AV, true, G, G, SIDE)
	lines("z", MC, "Av_Main_Sur", -510, -494, -222, AV, true, 0, G, SIDE)
	lines("z", MC, "Av_Ware_Sur", -670, -166, -44, AV, true, G, G, SIDE)
	lines("z", MC, "Av_Ware_Sur", -670, -494, -222, AV, true, 0, G, SIDE)
	lines("x", LM, "Calle_Malecon_Sur", -194, 260, 482, AV, true, G, G, SIDE)
	lines("x", LM, "Calle_Malecon_Sur", -194, 538, 642, AV, true, G, G, SIDE)
	lines("x", LM, "Calle_Malecon_Sur", -194, 698, 788, AV, true, G, 0, SIDE)
	lines("z", LM, "Calle_Arena", 250, 44, 174, AV, true, G, G, SIDE)
	lines("z", LM, "Calle_Arena", 250, 218, 370, AV, true, G, G, SIDE)
	lines("z", LM, "Calle_Sur", 232, -166, -44, AV, true, G, G, SIDE)
	lines("z", LM, "Av_Centro_Norte", 510, 44, 174, AV, true, G, G, SIDE)
	lines("z", LM, "Av_Centro_Norte", 510, 218, 353, AV, true, G, 0, SIDE)
	lines("z", LM, "Av_Centro_Sur", 510, -166, -44, AV, true, G, G, SIDE)
	lines("z", LM, "Av_Centro_Sur", 510, -404, -222, AV, true, 0, G, SIDE)
	lines("z", LM, "Av_Estadio_Norte", 670, 44, 252, AV, true, G, 0, SIDE)
	lines("z", LM, "Av_Estadio_Sur", 670, -166, -44, AV, true, G, G, SIDE)
	lines("z", LM, "Av_Estadio_Sur", 670, -424, -222, AV, true, 0, G, SIDE)
	lines("x", LM, "Calle_Colonia", 196, 278, 482, {}, true, G, G, { -14, 14 }) -- parking outside the white lines
end

return S
