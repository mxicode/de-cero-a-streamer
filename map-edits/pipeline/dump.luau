--[[
  Everything there is in a place, one line per thing, as a file (nothing changes in the place). For map edits that move so
  much that compare.sh can only say "different": the lines before and after can be held against the plan of the edit
  (example: ../014_wider_map/verify.py).

    python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau <out.txt> <placeId> <version>

  A line: full name, class, where it is (parts, attachments, models: position to 3 decimals, rotation to 6), size (parts),
  attributes, a number made of all its other properties (whatever Roblox's own list of properties says it has), and how it
  looks (parts: material, color, transparency) or the length of its source and a number made of it (scripts).
]]
local Reflection = game:GetService("ReflectionService")
local Collection = game:GetService("CollectionService")
-- where something is, or what only the running session knows
local SKIP = {}
for name in string.gmatch([[
	CFrame Position Orientation Rotation Origin WorldPivot WorldPivotData ModelMeshCFrame ExtentsCFrame WorldCFrame WorldPosition
	WorldOrientation WorldRotation WorldAxis WorldSecondaryAxis AssemblyCenterOfMass AssemblyRootPart AssemblyMass Size size ExtentsSize
	Mass MeshSize Parent ReceiveAge NetworkIsSleeping NetworkOwnerV3 NumExpectedDirectChildren numExpectedDirectChildren Source
	AbsolutePosition AbsoluteSize AbsoluteRotation TextBounds TextFits Name ClassName className PlaceVersion JobId ServerStartTime
	DistributedGameTime CurrentCamera Pivot Offset
]], "%S+") do SKIP[name] = true end
local GUI = { Size = true, Position = true, Rotation = true } -- on a screen or a sign: part of how it looks
local function num(fmt, v) local x = string.format(fmt, v) if string.match(x, "^%-0%.0+$") then x = string.sub(x, 2) end return x end
local function hash(text) -- 2 x 31 bits
	local a, b = 7, 11
	for i = 1, #text do local c = string.byte(text, i) a = (a * 31 + c) % 2147483647 b = (b * 131 + c) % 2147483629 end
	return string.format("%08x%08x", a, b)
end
local function show(v)
	local t = typeof(v)
	if t == "Instance" then return "<" .. v.ClassName .. " " .. v.Name .. ">" end
	if t == "number" then return num("%.4f", v) end
	if t == "table" then return "table" end
	return tostring(v)
end
local function frame(cf)
	local c = { cf:GetComponents() }
	for i, v in c do c[i] = num(i <= 3 and "%.3f" or "%.6f", v) end
	return table.concat(c, ",")
end
local names = {}
local function properties(d)
	local list = names[d.ClassName]
	if not list then
		list = {}
		for _, p in Reflection:GetPropertiesOfClass(d.ClassName) or {} do
			-- (not everything in the list can be read by a script)
			if (not SKIP[p.Name] or d:IsA("GuiObject") and GUI[p.Name]) and pcall(function() return (d :: any)[p.Name] end) then table.insert(list, p.Name) end
		end
		if d:IsA("Model") then table.insert(list, "LevelOfDetail") end -- (missing in Roblox's list)
		table.sort(list)
		names[d.ClassName] = list
	end
	return list
end
local out = {}
local clock = os.clock()
for i, d in game:GetDescendants() do
	local text = {}
	for _, name in properties(d) do
		local ok, v = pcall(function() return (d :: any)[name] end)
		table.insert(text, name .. "=" .. (ok and show(v) or "?"))
	end
	local tags = Collection:GetTags(d)
	table.sort(tags)
	table.insert(text, "tags=" .. table.concat(tags, ","))
	local attributes = {}
	for k, v in d:GetAttributes() do table.insert(attributes, k .. "=" .. (typeof(v) == "Vector3" and num("%.3f", v.X) .. " " .. num("%.3f", v.Y) .. " " .. num("%.3f", v.Z) or show(v))) end
	table.sort(attributes)
	local at, size, code = "", "", "" -- (code = the last column)
	if d:IsA("BasePart") then at, size = frame(d.CFrame), string.format("%.3f,%.3f,%.3f", d.Size.X, d.Size.Y, d.Size.Z)
		code = string.format("%s %d,%d,%d %.2f", d.Material.Name, math.round(d.Color.R * 255), math.round(d.Color.G * 255), math.round(d.Color.B * 255), d.Transparency)
	elseif d:IsA("Attachment") then at = frame(d.CFrame)
	elseif d:IsA("Model") then at = frame(d:GetPivot())
	elseif d:IsA("LuaSourceContainer") then
		local ok, source = pcall(function() return (d :: any).Source end)
		code = ok and #source .. " " .. hash(source) or "nosource"
	end
	local line = { d:GetFullName(), d.ClassName, at, size, table.concat(attributes, ";"), hash(table.concat(text, "\n")), code }
	for k, v in line do line[k] = string.gsub(v, "[\t\r\n]", " ") end
	table.insert(out, table.concat(line, "\t"))
	if os.clock() - clock > 5 then task.wait() clock = os.clock() end
end
local kinds = {}
for class, list in names do table.insert(kinds, "#" .. class .. "\t" .. table.concat(list, " ")) end
table.sort(kinds)
local text = table.concat(out, "\n") .. "\n" .. table.concat(kinds, "\n") .. "\n"
print(#out, "things", #text, "bytes")
return { BinaryOutput = buffer.fromstring(text) }
