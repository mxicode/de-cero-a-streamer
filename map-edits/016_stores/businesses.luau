local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local g = roblox.deserializePlace(fs.readFile(process.args[1]))
local function attrs(d) local a = {} for k, v in d:GetAttributes() do table.insert(a, k .. "=" .. tostring(v)) end table.sort(a) return table.concat(a, " ") end
local function box(m)
	local x0, x1, z0, z1, y1, n = 1e9, -1e9, 1e9, -1e9, -1e9, 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local c, s = p.CFrame, p.Size
			local ex = (math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y + math.abs(c.LookVector.X) * s.Z) / 2
			local ez = (math.abs(c.RightVector.Z) * s.X + math.abs(c.UpVector.Z) * s.Y + math.abs(c.LookVector.Z) * s.Z) / 2
			x0, x1, z0, z1 = math.min(x0, c.X - ex), math.max(x1, c.X + ex), math.min(z0, c.Z - ez), math.max(z1, c.Z + ez)
			y1 = math.max(y1, c.Y) n += 1
		end
	end
	return string.format("x %.0f..%.0f z %.0f..%.0f high %.0f parts %d", x0, x1, z0, z1, y1, n)
end
for _, d in g:GetService("Workspace"):GetDescendants() do
	for _, t in d:GetTags() do
		if t == "Business" then
			print("B", (d:GetFullName():gsub("Workspace%.Map%.", "")), "|", attrs(d), "|", box(d))
		elseif t == "BusinessCounter" then
			local c = d.CFrame
			print("C", (d:GetFullName():gsub("Workspace%.Map%.", "")), "|", attrs(d), "|", string.format("%.0f %.0f %.0f", c.X, c.Y, c.Z))
		end
	end
end
