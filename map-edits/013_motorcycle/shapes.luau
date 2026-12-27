-- Shape tools for models that Roblox's cloud builds out of joined and carved solids (GeometryService). Everything is in
-- the model's own space: +X right, +Y up, -Z forward.
local G = game:GetService("GeometryService")
local V = Vector3.new
local JOIN = { SplitApart = false, CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic }

local S = {}
S.ops = 0

local function raw(size, cf, shape, class)
	local p = Instance.new(class or "Part")
	if shape then p.Shape = shape end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Size = size
	p.CFrame = cf or CFrame.identity
	return p
end
S.raw = raw

local function run(op, main, others)
	S.ops += 1
	local ok, r = pcall(function() return G[op](G, main, others, JOIN) end)
	if not ok or not r or not r[1] then error(op .. " failed: " .. tostring(ok and "empty" or r), 3) end
	return r[1]
end
-- many at a time, in groups, so that no single step gets too big
function S.union(list)
	assert(#list > 0, "nothing to join")
	while #list > 1 do
		local out = {}
		for i = 1, #list, 12 do
			local others = {}
			for k = i + 1, math.min(i + 11, #list) do table.insert(others, list[k]) end
			table.insert(out, #others > 0 and run("UnionAsync", list[i], others) or list[i])
		end
		list = out
	end
	return list[1]
end
function S.cut(main, others) return run("SubtractAsync", main, others) end
function S.both(main, others) return run("IntersectAsync", main, others) end

-- solid between planes: { { point, normal (outwards) }, ... } cut out of a box
function S.planes(lo, hi, planes)
	local size = hi - lo
	local reach = math.max(size.X, size.Y, size.Z) * 4 + 1
	local cutters = {}
	for _, p in ipairs(planes) do
		local c = p[1] + p[2] * (reach / 2)
		local up = math.abs(p[2].Y) > 0.9 and Vector3.xAxis or Vector3.yAxis
		table.insert(cutters, raw(Vector3.one * reach, CFrame.lookAt(c, c + p[2], up)))
	end
	local pad = V(0.02, 0.02, 0.02)
	return S.cut(raw(size + pad, CFrame.new((lo + hi) / 2)), cutters)
end

-- the solid that wraps around a cloud of points
function S.hull(points)
	local lo, hi = points[1], points[1]
	local mid = Vector3.zero
	for _, p in ipairs(points) do lo, hi = lo:Min(p), hi:Max(p) mid += p / #points end
	local planes = {}
	local n = #points
	for i = 1, n - 2 do
		for j = i + 1, n - 1 do
			for k = j + 1, n do
				local a = points[i]
				local normal = (points[j] - a):Cross(points[k] - a)
				if normal.Magnitude > 1e-7 then
					normal = normal.Unit
					if normal:Dot(a - mid) < 0 then normal = -normal end
					local d, all = normal:Dot(a), true
					for _, q in ipairs(points) do if normal:Dot(q) > d + 1e-4 then all = false break end end
					if all then
						local known = false
						for _, p in ipairs(planes) do if p[2]:Dot(normal) > 0.9999995 and math.abs(p[2]:Dot(p[1]) - d) < 2e-4 then known = true break end end
						if not known then table.insert(planes, { a, normal }) end
					end
				end
			end
		end
	end
	return S.planes(lo, hi, planes)
end

-- one body through a row of outlines (each a list of points around the body, every one convex)
function S.loft(rings)
	local bands = {}
	for i = 1, #rings - 1 do
		local all = table.clone(rings[i])
		for _, p in ipairs(rings[i + 1]) do table.insert(all, p) end
		table.insert(bands, S.hull(all))
	end
	return S.union(bands)
end

-- a flat outline (list of { z, y }) between two sides: `side(z, y)` gives x of the outer face, `thick` how thick
function S.panel(outline, side, thick)
	local points = {}
	for _, q in ipairs(outline) do
		local x = side(q[1], q[2])
		table.insert(points, V(x, q[2], q[1]))
		table.insert(points, V(x - math.sign(x) * thick, q[2], q[1]))
	end
	return S.hull(points)
end

local function alongX(a, b)
	local d = b - a
	local x = d.Unit
	local ref = math.abs(x.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis
	local z = x:Cross(ref).Unit
	return CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z), d.Magnitude
end
function S.rod(a, b, d)
	local cf, len = alongX(a, b)
	return raw(V(len, d, d), cf, Enum.PartType.Cylinder)
end
function S.ball(at, d) return raw(Vector3.one * d, CFrame.new(at), Enum.PartType.Ball) end
function S.block(size, cf) return raw(size, typeof(cf) == "Vector3" and CFrame.new(cf) or cf) end
-- a bar with a rectangular section, `up` = the way its height points
function S.bar(a, b, w, h, up)
	local cf = CFrame.lookAt((a + b) / 2, b, up or Vector3.yAxis)
	return raw(V(w, h, (b - a).Magnitude), cf)
end
-- a straight bar with `n` sides and one with a different thickness at each end
local function across(dir)
	local side = math.abs(dir.Y) > 0.95 and Vector3.zAxis or Vector3.yAxis
	local x = dir:Cross(side).Unit
	return x, x:Cross(dir)
end
local function round(at, x, y, r, n)
	local o = {}
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		table.insert(o, at + x * (math.cos(a) * r) + y * (math.sin(a) * r))
	end
	return o
end
function S.stick(a, b, d, n, d2)
	local x, y = across((b - a).Unit)
	return S.loft({ round(a, x, y, d / 2, n or 8), round(b, x, y, (d2 or d) / 2, n or 8) })
end
-- a stack of rings along a line: list = { { how far from a, diameter }, ... }
function S.stack(a, dir, list, n)
	local x, y = across(dir)
	local rings = {}
	for _, q in ipairs(list) do table.insert(rings, round(a + dir * q[1], x, y, q[2] / 2, n or 10)) end
	return S.loft(rings)
end
-- a bent tube through points, with mitred corners (few triangles, no seams)
function S.tube(points, d, n)
	n = n or 8
	local clean = { points[1] }
	for i = 2, #points do if (points[i] - clean[#clean]).Magnitude > 1e-3 then table.insert(clean, points[i]) end end
	points = clean
	local dir = (points[2] - points[1]).Unit
	local x, y = across(dir)
	local rings = { round(points[1], x, y, d / 2, n) }
	for i = 2, #points do
		local nextDir = i < #points and (points[i + 1] - points[i]).Unit or dir
		local plane = dir + nextDir
		plane = plane.Magnitude > 0.05 and plane.Unit or dir
		local ring = {}
		for k, q in ipairs(rings[i - 1]) do
			-- along this piece until it meets the plane of the corner
			ring[k] = q + dir * ((points[i] - q):Dot(plane) / dir:Dot(plane))
		end
		rings[i] = ring
		dir = nextDir
	end
	return S.loft(rings)
end
-- points on a smooth curve through the given ones
function S.curve(p, n)
	local out = {}
	for i = 1, #p - 1 do
		local a, b, c, d = p[i - 1] or p[i] * 2 - p[i + 1], p[i], p[i + 1], p[i + 2] or p[i + 1] * 2 - p[i]
		for k = 0, n - 1 do
			local t = k / n
			table.insert(out, ((b * 2) + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t ^ 2 + (b * 3 - a - c * 3 + d) * t ^ 3) / 2)
		end
	end
	table.insert(out, p[#p])
	return out
end
-- something turned on a lathe around the X axis: profile = { { x, radius }, ... } from left to right, convex; sides = facets
function S.turned(center, profile, sides, turn)
	local lo, hi, planes = math.huge, -math.huge, {}
	local big = 0
	for _, q in ipairs(profile) do lo, hi, big = math.min(lo, q[1]), math.max(hi, q[1]), math.max(big, q[2]) end
	for i = 1, #profile - 1 do
		local a, b = profile[i], profile[i + 1]
		if math.abs(b[1] - a[1]) > 1e-4 then
			local slope = Vector2.new(-(b[2] - a[2]), b[1] - a[1]).Unit -- normal of this band: x and outwards
			for k = 1, sides do
				local t = (k - 0.5 + (turn or 0)) / sides * math.pi * 2
				local out = V(0, math.cos(t), math.sin(t))
				table.insert(planes, { center + V(a[1], 0, 0) + out * a[2], V(slope.X, 0, 0) + out * slope.Y })
			end
		end
	end
	local r = big / math.cos(math.pi / sides) + 0.01
	return S.planes(center + V(lo, -r, -r), center + V(hi, r, r), planes)
end
-- mirror image of a list of points
function S.flip(points)
	local out = {}
	for i, p in ipairs(points) do out[i] = V(-p.X, p.Y, p.Z) end
	return out
end

return S
