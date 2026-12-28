--!native
--[[
  Edit 016: stores with a use, the same on both sides but each with its own character. See 016_stores/README.md.

    lune run map-edits/016_stores.luau <in.rbxl> <out.rbxl> [changes.txt]

  016_stores/kit.luau            building blocks
             cell_connect.luau   phones and streaming gear, both sides (the barber moves next door)
             arcade.luau         Texas: arcade instead of The Whiskey Room
             billar.luau         Sinaloa: pool hall instead of Mueblería El Fuerte and Llantera y Taller
             food.luau           Michelabs (Texas), Clamatos & Wings (Sinaloa)
             studio.luau         stream studio in Texas
             no_alcohol.luau     no bottles, beer or bars on the rest of the map
             pads.luau           where the new jobs start
  To undo: upload version 191 again (with the src/ of commit 748d22c).
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("PistaEscondida"), "this edit is for the map with the hidden drag strip")
assert(not map:GetAttribute("Tiendas"), "the stores are there already")
local K = require("./016_stores/kit")(roblox, map)
local only = process.env.ONLY -- (to look at one store while building it)
local clock = os.clock()
for _, name in { "cell_connect", "arcade", "billar", "food", "studio", "no_alcohol", "pads" } do
	if fs.isFile("map-edits/016_stores/" .. name .. ".luau") and (not only or string.find(only, name, 1, true)) then
		local n = #K.changes
		require("./016_stores/" .. name)(K, roblox)
		print(string.format("%-14s %4d things changed, removed or new", name, #K.changes - n))
	end
end
map:SetAttribute("Tiendas", 1)

-- the list for verify.py: what | full name | place before | size before | place now | size now
local function three(v) return v and string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z) or "" end
local list = {}
for _, c in K.changes do
	local p, was = c.part, c.was
	local part = p:IsA("BasePart") and c.what ~= "removed"
	table.insert(list, table.concat({ c.what, was and was[1] or p:GetFullName(), three(was and was[2]), three(was and was[3]), three(part and p.CFrame.Position), three(part and p.Size), c.what ~= "removed" and p:GetFullName() or "" }, " | "))
end
if process.args[3] then fs.writeFile(process.args[3], table.concat(list, "\n") .. "\n") end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2], string.format("%.1f s", os.clock() - clock))
