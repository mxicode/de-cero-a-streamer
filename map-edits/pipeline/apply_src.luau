-- Copy one script file from src/ into a place file (same as Rojo would).
-- Usage: lune run apply_src.luau <in.rbxl> <out.rbxl> <src file> <instance path, dot separated>
-- e.g.  ... src/client/RojoTest.client.luau StarterPlayer.StarterPlayerScripts.Client.RojoTest
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local inPath, outPath, srcPath, instPath = process.args[1], process.args[2], process.args[3], process.args[4]
assert(inPath and outPath and srcPath and instPath, "usage: <in.rbxl> <out.rbxl> <src file> <instance path>")
local expected = if string.find(srcPath, "%.server%.luau$") then "Script"
	elseif string.find(srcPath, "%.client%.luau$") then "LocalScript" else "ModuleScript"
local game = roblox.deserializePlace(fs.readFile(inPath))
local inst = game
for seg in string.gmatch(instPath, "[^%.]+") do
	inst = inst:FindFirstChild(seg)
	assert(inst, "instance not found at segment: " .. seg)
end
assert(inst.ClassName == expected, "class mismatch: place has " .. inst.ClassName .. ", file implies " .. expected)
local newSource = fs.readFile(srcPath)
if inst.Source == newSource then print("no change: source already matches") end
inst.Source = newSource
print("applied", srcPath, "->", inst:GetFullName(), "(" .. #newSource .. " bytes)")
fs.writeFile(outPath, roblox.serializePlace(game))
print("saved", outPath)
