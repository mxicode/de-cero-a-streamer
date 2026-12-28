-- Every part of the map as one line, to measure and draw it outside Roblox: lune run list_parts.luau <place.rbxl> <parts.txt>
-- path~number (m = model, f = folder) | class | center | size | axes (right, up, look) | material | color | transparency | collides | shape
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local ws = game:GetService("Workspace")
local out = {}
local function walk(inst, path)
	local idx = 0
	for _, c in inst:GetChildren() do
		idx += 1
		local p = path .. "/" .. c.Name .. "~" .. idx .. (if c:IsA("Model") then "m" elseif c:IsA("Folder") then "f" else "")
		if c:IsA("BasePart") and c.ClassName ~= "Terrain" then
			local ok, cf = pcall(function() return c.CFrame end)
			if ok and cf then
				local s = c.Size
				local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
				local mat = tostring(c.Material):gsub("Enum.Material.", "")
				local col = c.Color
				local shape = "" pcall(function() shape = tostring(c.Shape):gsub("Enum.PartType.", "") end)
				table.insert(out, table.concat({ p, c.ClassName, string.format("%.3f,%.3f,%.3f", cf.X, cf.Y, cf.Z), string.format("%.3f,%.3f,%.3f", s.X, s.Y, s.Z),
					string.format("%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f", r.X, r.Y, r.Z, u.X, u.Y, u.Z, l.X, l.Y, l.Z), mat,
					string.format("%d,%d,%d", math.round(col.R * 255), math.round(col.G * 255), math.round(col.B * 255)), string.format("%.2f", c.Transparency), tostring(c.CanCollide), shape }, "|"))
			end
		end
		walk(c, p)
	end
end
walk(ws, "")
fs.writeFile(process.args[2], table.concat(out, "\n"))
print(#out, "parts")
