-- Edit 004: remove the test sign added by 003. Usage: lune run map-edits/004_remove_test_sign.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local m = game:GetService("Workspace"):FindFirstChild("ZZ_PruebaPipeline")
assert(m, "test sign not found")
m.Parent = nil
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("removed Workspace.ZZ_PruebaPipeline; saved", process.args[2])
