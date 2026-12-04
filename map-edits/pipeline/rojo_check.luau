-- Check that a Rojo sync of the project into a place would not create, duplicate, move or delete anything.
-- Usage: rojo sourcemap default.project.json --output <sm.json>
--        lune run rojo_check.luau <place.rbxl> <sm.json> <repoRoot>
-- For every Rojo node: exactly one instance with that name at that path, same class (no create / no duplicate / no move);
-- script sources equal the repo files; under folder $path nodes (Rojo deletes unknown children there) the place
-- has no children the repo lacks. Also lists every place script and whether Rojo maps it.
local fs = require("@lune/fs"); local process = require("@lune/process")
local roblox = require("@lune/roblox"); local serde = require("@lune/serde")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local sm = serde.decode("json", fs.readFile(process.args[2]))
local root = process.args[3]
local project = serde.decode("json", fs.readFile(root .. "/default.project.json"))
local problems, nodes, scripts = {}, 0, 0
local mapped = {}
local function bad(s) table.insert(problems, s) end
-- folder $path nodes (ignoreUnknownInstances = false) from the project
local strict = {}
local function scan(node, path)
	for k, v in node do
		if string.sub(k, 1, 1) ~= "$" then
			local p = path == "" and k or path .. "." .. k
			if v["$path"] and fs.isDir(root .. "/" .. v["$path"]) and v["$ignoreUnknownInstances"] ~= true then strict[p] = true end
			scan(v, p)
		end
	end
end
scan(project.tree, "")
local function check(node, inst, path, underStrict)
	for _, c in node.children or {} do
		nodes += 1
		local p = path == "" and c.name or path .. "." .. c.name
		local found = {}
		for _, x in inst:GetChildren() do if x.Name == c.name then table.insert(found, x) end end
		if #found == 0 then bad("WOULD CREATE " .. c.className .. " " .. p)
		elseif #found > 1 then bad("AMBIGUOUS (" .. #found .. " same-name) " .. p)
		elseif found[1].ClassName ~= c.className then bad("CLASS MISMATCH " .. p .. ": place " .. found[1].ClassName .. ", rojo " .. c.className)
		else
			local x = found[1]
			if x:IsA("LuaSourceContainer") then
				scripts += 1 mapped[x] = true
				local file
				for _, f in c.filePaths or {} do if string.find(f, "%.luau$") then file = f end end
				if not file then bad("NO FILE for script " .. p)
				elseif fs.readFile(file) ~= x.Source then bad("SOURCE DIFFERS " .. p .. " (" .. file .. ")") end
			end
			local s = underStrict or strict[p]
			if s then
				local known = {} for _, cc in c.children or {} do known[cc.name] = true end
				for _, xc in x:GetChildren() do
					if not known[xc.Name] then bad("ROJO WOULD DELETE " .. xc.ClassName .. " " .. xc:GetFullName()) end
				end
			end
			check(c, x, p, s)
		end
	end
end
check(sm, game, "", false)
local unm = {}
for _, d in game:GetDescendants() do
	if d:IsA("LuaSourceContainer") and not mapped[d] then table.insert(unm, d:GetFullName()) end
end
table.sort(unm)
print(string.format("rojo nodes checked: %d, scripts mapped: %d, place scripts not mapped (left untouched): %d", nodes, scripts, #unm))
for _, u in unm do print("  NOT MAPPED " .. u) end
if #problems == 0 then print("ROJO CHECK OK: no creates, duplicates, moves, deletes or source differences")
else for _, p in problems do print("PROBLEM " .. p) end process.exit(1) end
