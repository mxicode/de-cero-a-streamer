-- Apply every script from the Rojo project (default.project.json) into a place file, like a Rojo sync.
-- Usage: lune run apply_project.luau <in.rbxl> <out.rbxl> <repoRoot> <reportDir>
-- Supports what this repo uses: $className nodes, $path folders with *.server.luau / *.client.luau /
-- *.luau files and subfolders. Anything else (init.* files, *.meta.json, *.model.json, .lua) stops with an error.
-- Never deletes: instances in the place that the repo does not have are only reported (EXTRA).
-- Writes to <reportDir>: report.txt, changed.txt (instance paths that change), live/ and repo/ copies of changed sources.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local inPath, outPath, root, rep = process.args[1], process.args[2], process.args[3], process.args[4]
assert(inPath and outPath and root and rep, "usage: <in.rbxl> <out.rbxl> <repoRoot> <reportDir>")
for _, d in { rep, rep .. "/live", rep .. "/repo" } do if not fs.isDir(d) then fs.writeDir(d) end end

local project = serde.decode("json", fs.readFile(root .. "/default.project.json"))
local game = roblox.deserializePlace(fs.readFile(inPath))
local report, changed = {}, {}
local counts = { updated = 0, created = 0, unchanged = 0, extra = 0 }
local function log(s) table.insert(report, s) print(s) end
local function safe(p) return (string.gsub(p, "[^%w%._-]", "_")) end

local function scriptFor(file)
	if string.find(file, "^init%.") then error("unsupported init file: " .. file) end
	if string.find(file, "%.meta%.json$") or string.find(file, "%.model%.json$") or string.find(file, "%.lua$") then error("unsupported file: " .. file) end
	local name = string.match(file, "^(.+)%.server%.luau$")
	if name then return name, "Script" end
	name = string.match(file, "^(.+)%.client%.luau$")
	if name then return name, "LocalScript" end
	name = string.match(file, "^(.+)%.luau$")
	if name then return name, "ModuleScript" end
	return nil
end

local function syncDir(dirPath, inst)
	local seen = {}
	local entries = fs.readDir(dirPath)
	table.sort(entries)
	for _, entry in entries do
		local full = dirPath .. "/" .. entry
		if fs.isDir(full) then
			seen[entry] = true
			local child = inst:FindFirstChild(entry)
			if not child then
				child = roblox.Instance.new("Folder") child.Name = entry child.Parent = inst
				counts.created += 1 log("CREATED Folder " .. child:GetFullName())
			end
			syncDir(full, child)
		else
			local name, class = scriptFor(entry)
			if not name then log("SKIPPED non-script file " .. full) continue end
			seen[name] = true
			local src = fs.readFile(full)
			local child = inst:FindFirstChild(name)
			if child and child.ClassName ~= class then error("class mismatch at " .. child:GetFullName() .. ": place " .. child.ClassName .. ", repo " .. class) end
			if not child then
				child = roblox.Instance.new(class) child.Name = name child.Source = src child.Parent = inst
				counts.created += 1 table.insert(changed, child:GetFullName())
				fs.writeFile(rep .. "/repo/" .. safe(child:GetFullName()) .. ".luau", src)
				log(string.format("CREATED %s %s (repo %d bytes) from %s", class, child:GetFullName(), #src, full))
			elseif child.Source == src then
				counts.unchanged += 1 log("UNCHANGED " .. child:GetFullName())
			else
				local old = child.Source
				fs.writeFile(rep .. "/live/" .. safe(child:GetFullName()) .. ".luau", old)
				fs.writeFile(rep .. "/repo/" .. safe(child:GetFullName()) .. ".luau", src)
				child.Source = src
				counts.updated += 1 table.insert(changed, child:GetFullName())
				log(string.format("UPDATED %s %s (live %d bytes -> repo %d bytes) from %s", class, child:GetFullName(), #old, #src, full))
			end
		end
	end
	for _, c in inst:GetChildren() do
		if not seen[c.Name] then counts.extra += 1 log("EXTRA (in place, not in repo; left as is) " .. c.ClassName .. " " .. c:GetFullName()) end
	end
end

local function walk(node, inst)
	if node["$path"] then
		assert(fs.isDir(root .. "/" .. node["$path"]), "only directory $path is supported: " .. node["$path"])
		syncDir(root .. "/" .. node["$path"], inst)
	end
	for key, child in node do
		if string.sub(key, 1, 1) ~= "$" then
			local ci = inst:FindFirstChild(key)
			if not ci then
				local class = child["$className"] or "Folder"
				if inst == game then ci = game:GetService(class) else
					ci = roblox.Instance.new(class) ci.Name = key ci.Parent = inst
					counts.created += 1 log("CREATED " .. class .. " " .. ci:GetFullName())
				end
			end
			walk(child, ci)
		end
	end
end

walk(project.tree, game)
log(string.format("SUMMARY updated=%d created=%d unchanged=%d extra=%d", counts.updated, counts.created, counts.unchanged, counts.extra))
fs.writeFile(rep .. "/report.txt", table.concat(report, "\n") .. "\n")
fs.writeFile(rep .. "/changed.txt", table.concat(changed, "\n") .. (#changed > 0 and "\n" or ""))
fs.writeFile(outPath, roblox.serializePlace(game))
print("saved", outPath)
