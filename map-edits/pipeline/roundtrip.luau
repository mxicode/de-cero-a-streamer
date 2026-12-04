-- usage: lune run roundtrip.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local inPath, outPath = process.args[1], process.args[2]
local game = roblox.deserializePlace(fs.readFile(inPath))
print("loaded; workspace children:", #game:GetService("Workspace"):GetChildren())
fs.writeFile(outPath, roblox.serializePlace(game))
print("saved", outPath)
