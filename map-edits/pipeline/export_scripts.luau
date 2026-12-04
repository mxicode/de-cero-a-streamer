-- Export scripts from a place file into the repo (see map-edits/pipeline/README.md).
-- Usage: lune run export_scripts.luau <place.rbxl> <repoRoot> <manifest.json>
-- Active scripts -> src/place/<place path>/<Name>.<server|client|>.luau (mapped in default.project.json by sync_project.py)
-- Names containing "_backup" -> src/_backups/<place path>/<Name>__<n>.<...>.luau (archive only, never synced by Rojo)
-- Skipped: scripts already mapped by the existing $path folders (src/shared, src/server, src/client),
--          Roblox/Studio auto-generated ones (default "Hello world!" scripts, PlayerModule, RbxCharacterSounds).
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local placePath, root, manifestPath = process.args[1], process.args[2], process.args[3]
local game = roblox.deserializePlace(fs.readFile(placePath))
local MANAGED = { "ReplicatedStorage.Shared", "ServerScriptService.Server", "StarterPlayer.StarterPlayerScripts.Client" }
local function ext(d)
	if d.ClassName == "Script" then return ".server.luau" elseif d.ClassName == "LocalScript" then return ".client.luau" else return ".luau" end
end
local function segs(d)
	local t = {} local a = d
	while a and a ~= game do table.insert(t, 1, { name = a.Name, class = a.ClassName }) a = a.Parent end
	return t
end
local function mkdirs(p)
	local cur = ""
	for part in string.gmatch(p, "[^/]+") do
		cur = cur == "" and part or cur .. "/" .. part
		if not fs.isDir(root .. "/" .. cur) then fs.writeDir(root .. "/" .. cur) end
	end
end
local manifest = { active = {}, backups = {}, skipped = {} }
local backupCount = {}
for _, d in game:GetDescendants() do
	if not d:IsA("LuaSourceContainer") then continue end
	local full = d:GetFullName()
	local s = segs(d)
	local managed = false
	for _, m in MANAGED do if string.sub(full, 1, #m + 1) == m .. "." then managed = true end end
	for _, x in s do if x.name == "PlayerModule" or x.name == "RbxCharacterSounds" then managed = nil end end
	if managed then
		table.insert(manifest.skipped, { path = full, reason = "already in repo via existing $path folder" })
	elseif managed == nil then
		table.insert(manifest.skipped, { path = full, reason = "Roblox standard script" })
	elseif d.Source == 'print("Hello world!")' or d.Source == 'print("Hello world!")\n' then
		table.insert(manifest.skipped, { path = full, reason = "Studio default template (auto-generated)" })
	elseif #d:GetChildren() > 0 then
		error("script has children, not supported by this exporter: " .. full)
	else
		local dirs = {}
		for i = 1, #s - 1 do table.insert(dirs, s[i].name) end
		local dirPath = table.concat(dirs, "/")
		if string.find(d.Name, "_backup") then
			local key = full .. "|" .. d.ClassName
			backupCount[key] = (backupCount[key] or 0) + 1
			local rel = "src/_backups/" .. dirPath .. "/" .. d.Name .. "__" .. backupCount[key] .. ext(d)
			mkdirs("src/_backups/" .. dirPath)
			fs.writeFile(root .. "/" .. rel, d.Source)
			table.insert(manifest.backups, { path = full, class = d.ClassName, file = rel, bytes = #d.Source })
		else
			local rel = "src/place/" .. dirPath .. "/" .. d.Name .. ext(d)
			assert(not fs.isFile(root .. "/" .. rel), "two active scripts map to the same file: " .. rel)
			mkdirs("src/place/" .. dirPath)
			fs.writeFile(root .. "/" .. rel, d.Source)
			table.insert(manifest.active, { path = full, class = d.ClassName, file = rel, bytes = #d.Source, segments = s })
		end
	end
end
fs.writeFile(manifestPath, serde.encode("json", manifest, true))
print(string.format("active=%d backups=%d skipped=%d", #manifest.active, #manifest.backups, #manifest.skipped))
