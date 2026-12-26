-- Edit 005 rules (shared by the Lune edit and the in-game check). apply(game) changes the place and returns a report.
-- 1. Flicker: remove head-only "Persona" models (left from stacked copies) whose head overlaps another Persona's head,
--    and the yellow Beach UmbrellaTop/Towel stacked on identical red ones (red kept).
-- 2. ZonaRosa FuenteMonumental: halve every ParticleEmitter Rate.
-- 3. Remove the pipeline test sign Workspace.ZZ_PruebaPipeline.
return function(game)
	local ws = game:FindFirstChild("Workspace")
	local map = ws:FindFirstChild("Map")
	local function key(p)
		local c = { p.CFrame:GetComponents() }
		for i, x in c do c[i] = string.format("%.3f", x):gsub("^%-0%.000$", "0.000") end
		return table.concat(c, ",") .. "|" .. tostring(p.Size)
	end
	local function rgb(p) return string.format("%d,%d,%d", p.Color.R * 255 + 0.5, p.Color.G * 255 + 0.5, p.Color.B * 255 + 0.5) end
	local r = { heads = {}, beach = {}, emitters = 0, rateBefore = 0, rateAfter = 0, sign = false }
	-- 1a. Persona heads
	local full, headOnly = {}, {}
	for _, d in map:GetDescendants() do
		if d.Name == "Persona" and d.ClassName == "Model" then
			local h = d:FindFirstChild("Cabeza")
			if h and #d:GetChildren() == 1 then table.insert(headOnly, d) elseif h then full[key(h)] = true end
		end
	end
	for _, m in headOnly do
		if full[key(m.Cabeza)] then
			table.insert(r.heads, m.Parent.Name .. " head " .. rgb(m.Cabeza) .. " at " .. tostring(m.Cabeza.CFrame.Position))
			m.Parent = nil
		end
	end
	-- 1b. Beach umbrella top / towel
	local beach = map:FindFirstChild("Beach")
	for _, name in { "UmbrellaTop", "Towel" } do
		local byKey = {}
		for _, p in beach:GetChildren() do
			if p.Name == name and p.ClassName == "Part" then byKey[key(p)] = byKey[key(p)] or {} table.insert(byKey[key(p)], p) end
		end
		for _, g in byKey do
			if #g == 2 and rgb(g[1]) ~= rgb(g[2]) then
				for _, p in g do
					if rgb(p) == "250,200,40" and #p:GetChildren() == 0 then
						table.insert(r.beach, "Beach." .. name .. " yellow at " .. tostring(p.CFrame.Position)) p.Parent = nil
					end
				end
			end
		end
	end
	-- 2. fountain particles
	local zr
	for _, d in map:GetDescendants() do if d.Name == "FuenteMonumental" and d:GetFullName() == "Workspace.Map.McAllen_v4.14_ZonaRosa.FuenteMonumental" then assert(zr == nil, "two fountains") zr = d end end
	for _, e in zr:GetDescendants() do
		if e.ClassName == "ParticleEmitter" then
			r.emitters += 1 r.rateBefore += e.Rate
			e.Rate = e.Rate / 2
			r.rateAfter += e.Rate
		end
	end
	-- 3. test sign
	local sign = ws:FindFirstChild("ZZ_PruebaPipeline")
	if sign then sign.Parent = nil r.sign = true end
	return r
end
