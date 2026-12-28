--[[
  Where do the game's own scripts put things? Runs the server scripts that are inside a version of the place for a few seconds
  (in the throwaway copy, with a made-up store: nothing is saved) and lists every part they moved, made or took away, with its
  place. For map edits: run it on the version before and on the new one, each has its own scripts, and compare the two lists
  (example: ../014_wider_map/scripts_moved.py). A place that a script still holds from the old map shows at once.

    python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/script_places.luau <out.txt> <placeId> <version>
]]
local SECONDS = 12
local STORE = "({ GetDataStore = function() return setmetatable({}, { __index = function() return function() return nil end end }) end })"
local function parts()
	local t = {}
	for _, p in workspace:GetDescendants() do if p:IsA("BasePart") and not p:IsA("Terrain") then t[p] = p.CFrame end end
	return t
end
local out = {}
local function say(...) table.insert(out, string.format(...)) end
local before, names = parts(), {}
for p in before do names[p] = p:GetFullName() end
local cells = workspace.Terrain:CountCells()

local list = {}
for _, root in { game:GetService("ServerScriptService"), workspace } do
	for _, s in root:GetDescendants() do if s:IsA("Script") and s.Enabled and not string.find(s.Name, "backup") then table.insert(list, s) end end
end
local failed = {}
for _, s in list do
	local m = Instance.new("ModuleScript")
	m.Name = s.Name
	m.Source = string.gsub(s.Source, 'game:GetService%("DataStoreService"%)', function() return STORE end) .. "\nreturn true"
	local name = s:GetFullName()
	m.Parent = s.Parent
	task.spawn(function()
		local ok, err = pcall(require, m)
		if not ok then table.insert(failed, name .. ": " .. tostring(err)) end
	end)
end
task.wait(SECONDS)

local moved, made, gone = {}, {}, {}
local now = parts()
for p, cf in before do
	local at = now[p]
	if not at then table.insert(gone, string.format("gone\t%s\t%.1f,%.1f,%.1f", names[p], cf.X, cf.Y, cf.Z))
	elseif (at.Position - cf.Position).Magnitude > 0.5 then table.insert(moved, string.format("moved\t%s\t%.1f,%.1f,%.1f\t%.1f,%.1f,%.1f", names[p], cf.X, cf.Y, cf.Z, at.X, at.Y, at.Z)) end
end
for p, at in now do if not before[p] then table.insert(made, string.format("made\t%s\t%.1f,%.1f,%.1f\t%.1f,%.1f,%.1f", p:GetFullName(), at.X, at.Y, at.Z, p.Size.X, p.Size.Y, p.Size.Z)) end end
for _, s in list do say("script\t%s", s:GetFullName()) end
for _, f in failed do say("failed\t%s", (string.gsub(f, "%s+", " "))) end
for _, t in { gone, moved, made } do table.sort(t) for _, l in t do table.insert(out, l) end end
say("terrain\t%d cells before, %d after", cells, workspace.Terrain:CountCells())
print(#list .. " scripts, " .. #failed .. " failed, " .. #gone .. " gone, " .. #moved .. " moved, " .. #made .. " made")
return { BinaryOutput = buffer.fromstring(table.concat(out, "\n") .. "\n") }
