-- Edit 002: remove exact duplicate parts, empty folders/models, the Hello world script, stray SurfaceAppearance.
-- Usage: lune run map-edits/002_cleanup.luau <in.rbxl> <out.rbxl> <removed-list.txt>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local rules = require("./002_cleanup.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local function read(i, p) local ok, v = pcall(function() return i[p] end) return ok and v or nil end
local remove, report = rules(game, read)
local lines, parts = {}, 0
for _, d in remove do
	table.insert(lines, d.ClassName .. "\t" .. d:GetFullName())
	if d:IsA("BasePart") then parts += 1 end
end
table.sort(lines)
for _, d in remove do d.Parent = nil end
print("removed instances:", #remove, "| duplicate parts:", report.dupParts, "| empty folders/models:", #report.empty, "| other:", #report.other)
for _, e in report.empty do print("  EMPTY", e) end
for _, e in report.other do print("  OTHER", e) end
fs.writeFile(process.args[3], table.concat(lines, "\n") .. "\n")
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
