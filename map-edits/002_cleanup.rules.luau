-- Shared selection rules for edit 002 (used by the Lune edit and the in-game verification).
-- Returns a function(game, read) -> list of instances to remove, plus a report table.
-- read(inst, prop) must return the property value or nil.
return function(game, read)
	local map = game:FindFirstChild("Workspace"):FindFirstChild("Map")
	local remove, report = {}, { dupParts = 0, empty = {}, other = {} }
	local function fmt(x) local s = string.format("%.3f", x) if s == "-0.000" then s = "0.000" end return s end
	local PARTCLASSES = { Part = true, WedgePart = true, CornerWedgePart = true, MeshPart = true, TrussPart = true }
	-- 1. instances referenced by another instance (never removed)
	local referenced = {}
	local REFPROPS = { "Part0", "Part1", "PrimaryPart", "Adornee", "Value", "Attachment0", "Attachment1" }
	for _, d in game:GetDescendants() do
		for _, p in REFPROPS do
			local v = read(d, p)
			if typeof(v) == "Instance" then referenced[v] = true end
		end
	end
	-- 2. exact duplicate parts in Map
	local groups = {}
	for _, d in map:GetDescendants() do
		if PARTCLASSES[d.ClassName] and #d:GetChildren() == 0 and read(d, "Anchored") == true and not referenced[d] then
			local c = { read(d, "CFrame"):GetComponents() }
			for i, x in c do c[i] = fmt(x) end
			local s, col = read(d, "Size"), read(d, "Color")
			local key = table.concat({ d.ClassName, table.concat(c, ","), fmt(s.X), fmt(s.Y), fmt(s.Z),
				fmt(col.R), fmt(col.G), fmt(col.B), read(d, "Material").Name, fmt(read(d, "Transparency")), fmt(read(d, "Reflectance")),
				tostring(read(d, "CanCollide")), tostring(read(d, "CastShadow")), tostring(read(d, "CanQuery")), tostring(read(d, "CanTouch")),
				tostring(read(d, "MeshId") or ""), tostring(read(d, "TextureID") or ""), tostring(read(d, "Shape") and read(d, "Shape").Name or "") }, "|")
			groups[key] = groups[key] or {}
			table.insert(groups[key], d)
		end
	end
	local gone = {}
	for _, g in groups do
		if #g > 1 then
			table.sort(g, function(a, b) return a:GetFullName() < b:GetFullName() end)
			for i = 2, #g do table.insert(remove, g[i]) gone[g[i]] = true report.dupParts += 1 end
		end
	end
	-- 3. empty Folders/Models in Map (repeat: removing children can empty a parent)
	local changed = true
	while changed do
		changed = false
		for _, d in map:GetDescendants() do
			if not gone[d] and (d.ClassName == "Folder" or d.ClassName == "Model") and not referenced[d] then
				local left = 0
				for _, c in d:GetChildren() do if not gone[c] then left += 1 end end
				if left == 0 then
					local anc = d.Parent local inside = false
					while anc and anc ~= map do if gone[anc] then inside = true end anc = anc.Parent end
					if not inside then gone[d] = true table.insert(remove, d) table.insert(report.empty, d:GetFullName()) changed = true end
				end
			end
		end
	end
	-- 4. Studio "Hello world!" template script directly in Workspace
	for _, d in game:FindFirstChild("Workspace"):GetChildren() do
		if d.ClassName == "Script" and d.Name == "Script" and #d:GetChildren() == 0 then
			local src = read(d, "Source")
			if src == 'print("Hello world!")' or src == 'print("Hello world!")\n' then table.insert(remove, d) table.insert(report.other, d:GetFullName()) end
		end
	end
	-- 5. stray SurfaceAppearance directly in Lighting
	for _, d in game:FindFirstChild("Lighting"):GetChildren() do
		if d.ClassName == "SurfaceAppearance" and #d:GetChildren() == 0 then table.insert(remove, d) table.insert(report.other, d:GetFullName()) end
	end
	return remove, report
end
