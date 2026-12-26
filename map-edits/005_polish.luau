-- Edit 005: flicker fixes, lighter ZonaRosa fountain, remove test sign. Rules in 005_polish.rules.luau.
-- Usage: lune run map-edits/005_polish.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local apply = require("./005_polish.rules")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local r = apply(game)
for _, s in r.heads do print("REMOVED Persona", s) end
for _, s in r.beach do print("REMOVED", s) end
print("fountain emitters", r.emitters, "total rate", r.rateBefore, "->", r.rateAfter)
print("test sign removed", r.sign)
assert(#r.heads == 8 and #r.beach == 2 and r.emitters == 26 and r.sign, "unexpected counts, stopping")
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2])
