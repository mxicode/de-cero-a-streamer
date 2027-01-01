-- Runs in Roblox's cloud (pack.py puts META and DATA in front of it). Every body goes once through the engine, which proves that Roblox
-- accepts its shape; then the bodies of a solid become one part. What comes back: a folder with one model per thing, feet at y = 0.
local t0 = os.clock()
local raws = game:GetService("SerializationService"):DeserializeInstancesAsync(game:GetService("EncodingService"):Base64Decode(buffer.fromstring(DATA)))
local Geometry = game:GetService("GeometryService")
local out = Instance.new("Folder")
out.Name = "Cosas"
local big = Instance.new("Part")
big.Size, big.Anchored, big.Parent = Vector3.new(90, 90, 90), true, workspace
local HOW = { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic, SplitApart = false }
local nth, triangles, bad = 0, 0, 0
for _, m in ipairs(META) do
	local model = out:FindFirstChild(m.model)
	if not model then model = Instance.new("Model") model.Name = m.model model.Parent = out end
	local bodies, sum = {}, 0
	for b = 1, m.bodies do
		-- a body can come written in several ways (m.ways[b] of them): the first one that the engine takes is the one
		local first, ok, made = nil, false, nil
		for way = 1, m.ways and m.ways[b] or 1 do
			nth += 1
			local raw = raws[nth]
			assert(raw.Name == m.name, "wrong order: " .. raw.Name)
			if not ok then
				raw.Parent = workspace
				big.CFrame = raw.CFrame
				local done, got = pcall(function() return Geometry:IntersectAsync(raw, { big }, HOW) end)
				ok = done and #got == 1 and math.abs(got[1].TriangleCount - raw.TriangleCount) <= math.max(raw.TriangleCount <= 36 and 16 or 8, raw.TriangleCount * 0.1) and (got[1].Size - raw.Size).Magnitude <= 2e-3 and (raw.TriangleCount == 12 or got[1].TriangleCount > 12 or raw.TriangleCount <= 36 and raw.Size.Magnitude < 0.7)
				local worth = done and #got > 0 and (got[1].TriangleCount > 12 or raw.TriangleCount == 12) and got[1].TriangleCount / raw.TriangleCount or 0
				first = first or string.format("%d triangles, came back with %s", raw.TriangleCount, done and (#got == 1 and got[1].TriangleCount or #got .. " pieces") or tostring(got))
				if ok or (done and #got > 0 and (not made or worth > made.worth)) then made = { got[1], worth = ok and 2 or worth } end
			end
			raw:Destroy()
		end
		if not ok then
			bad += 1
			print(string.format("!!! %s.%s body %d: %s; kept %d %%", m.model, m.name, b, first, made and made.worth * 100 or 0))
		end
		if made then made[1].Parent = workspace table.insert(bodies, made[1]) sum += made[1].TriangleCount end
	end
	local p = table.remove(bodies, 1)
	local size = p.Size
	if #bodies > 0 then
		local made
		for first = 1, #bodies, 60 do
			local some = table.move(bodies, first, math.min(first + 59, #bodies), 1, {})
			local ok, r = pcall(function() return Geometry:UnionAsync(p, some, HOW) end)
			if not ok or #r ~= 1 then bad += 1 print("!!! union", m.model, m.name, ok and #r or r) break end
			made = r[1]
			made.Parent = workspace
			p:Destroy()
			p = made
		end
		for _, b in ipairs(bodies) do b:Destroy() end
	end
	if p.TriangleCount < sum * 0.35 then bad += 1 print(string.format("!!! %s.%s: only %d of %d triangles left", m.model, m.name, p.TriangleCount, sum)) end
	p.Name = m.name
	p.Material = Enum.Material[m.material]
	p.SmoothingAngle = m.smooth
	p.UsePartColor = m.paint
	p.Color = m.color
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, false
	p.Parent = model
	triangles += p.TriangleCount
	print(string.format("%-14s %-9s %3d bodies %5d triangles -> %5d", m.model, m.name, m.bodies, sum, p.TriangleCount))
end
big:Destroy()
local data = game:GetService("SerializationService"):SerializeInstancesAsync({ out })
print(string.format("%d models, %d triangles, %d problems, %.1f s, %d bytes", #out:GetChildren(), triangles, bad, os.clock() - t0, buffer.len(data)))
return { BinaryOutput = data }
