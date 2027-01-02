-- Runs in Roblox's cloud (pack.py puts META and DATA in front of it). Every shape goes once through the engine, which proves that Roblox accepts it
-- and gives it the shape one bumps into. What comes back: a folder with one model per thing, made around the plaza's origin.
local t0 = os.clock()
local raws = game:GetService("SerializationService"):DeserializeInstancesAsync(game:GetService("EncodingService"):Base64Decode(buffer.fromstring(DATA)))
local Geometry = game:GetService("GeometryService")
local out = Instance.new("Folder")
out.Name = "Plaza"
local big = Instance.new("Part")
big.Size, big.Anchored, big.Parent = Vector3.new(900, 600, 900), true, workspace
local KIND = { [""] = Enum.CollisionFidelity.Box, Box = Enum.CollisionFidelity.Box, Hull = Enum.CollisionFidelity.Hull, Precise = Enum.CollisionFidelity.PreciseConvexDecomposition }
local triangles, bad = 0, 0
for k, m in ipairs(META) do
	local model = out:FindFirstChild(m.model)
	if not model then model = Instance.new("Model") model.Name = m.model model.Parent = out end
	local raw = raws[k]
	assert(raw.Name == m.name, "wrong order: " .. raw.Name)
	raw.Parent = workspace
	big.CFrame = CFrame.new(raw.Position)
	local ok, got = pcall(function() return Geometry:IntersectAsync(raw, { big }, { CollisionFidelity = KIND[m.solid], RenderFidelity = m.fine and Enum.RenderFidelity.Precise or Enum.RenderFidelity.Automatic, SplitApart = false }) end)
	local p = ok and got[1]
	-- (fewer triangles are fine: the engine joins flat ones of the same color. leer.py compares color by color what came back)
	if not p or #got ~= 1 or p.TriangleCount > m.triangles * 1.1 + 8 or p.TriangleCount < m.triangles * 0.5 or (p.Size - raw.Size).Magnitude > 0.01 then
		bad += 1
		print(string.format("!!! %s.%s: %d triangles, came back with %s %s", m.model, m.name, m.triangles, ok and (p and p.TriangleCount or "nothing") or tostring(got), p and tostring(p.Size - raw.Size) or ""))
	end
	raw:Destroy()
	if p then
		p.Name, p.Material, p.SmoothingAngle, p.UsePartColor, p.Color = m.name, Enum.Material[m.material], m.smooth, m.paint, m.color
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, m.solid ~= "", false, m.solid ~= "", false
		p.CastShadow, p.Transparency, p.Reflectance = m.shadow, m.clear, m.shine
		p.Parent = model
		triangles += p.TriangleCount
		print(string.format("%-16s %-16s %5d -> %5d %s", m.model, m.name, m.triangles, p.TriangleCount, m.solid))
	end
end
big:Destroy()
local data = game:GetService("SerializationService"):SerializeInstancesAsync({ out })
print(string.format("%d models, %d triangles, %d problems, %.1f s, %d bytes", #out:GetChildren(), triangles, bad, os.clock() - t0, buffer.len(data)))
return { BinaryOutput = data }
