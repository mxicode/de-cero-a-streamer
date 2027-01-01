-- What the people of the kit do, as the game's own code moves them, for a picture (look.py draws it)
--   lune run look.luau <out.json> <case> [<case>...]       a case: kind[:gesture][@seconds][!heat][/seed]   e.g. Parado1:charla@2.5   L_Grita1:brinca@1.2!0.6
local fs, roblox, process, serde = require("@lune/fs"), require("@lune/roblox"), require("@lune/process"), require("@lune/serde")
local root = fs.isFile("src/shared/Gente/Cuerpo.luau") and "" or "../../"
local P = require("./people")(roblox, root .. "map-edits/020_people_move", root)
P.mark = true
local V3, CF, rgb = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB
local out = {}
local shirts = { rgb(236, 234, 226), rgb(188, 44, 40), rgb(36, 84, 160), rgb(58, 128, 80), rgb(232, 190, 60), rgb(40, 40, 46), rgb(214, 120, 50), rgb(140, 78, 150), rgb(120, 170, 210) }
for i = 2, #process.args do
	local case = process.args[i]
	local kind, gesture, at, heat, seed = string.match(case, "^([%w_]+):?([%a%d]*)@?([%d.]*)!?([%d.]*)/?(%d*)$")
	assert(kind, "?? " .. case)
	seed = tonumber(seed) or 7 + i * 13
	local r = seed
	local function chance() r = (r * 16807) % 2147483647 return r / 2147483647 end
	for _ = 1, 5 do chance() end
	local D = { chance = chance, pick = function(l) return l[math.floor(chance() * #l) + 1] end, vaquero = 0.5 }
	local folder = roblox.Instance.new("Folder")
	local s = P.WHO[kind](D)
	s.shirt = s.shirt or D.pick(shirts)
	if gesture == "camina" or gesture == "baila" then s.legs = "todas" end
	local base = CF.new(0, 0, 0)
	local people = { { P.build(folder, kind, base, s), base } }
	if s.child then table.insert(people, { P.build(folder, "Hija", base * CF.new(0, 2.95, 0.10), P.CHILD), base * CF.new(0, 2.95, 0.10) }) end
	local h = tonumber(heat) or 0
	local c = { now = seed * 0.37 % 60, heat = h, near = h > 0 and h * 0.8 or 0, lead = h > 0 and V3(16, 3, -26) or nil, focus = V3(-10, 3, -40), song = 2, me = V3(-5, 4, -16), away = 99, pose = tonumber(string.match(case, "pose(%d)")) }
	local shape = {}
	for _, q in people do
		local b = P.body(q[1], q[2])
		local p = P.Gestos.person(b, q[1]:GetAttribute("Papel"), seed + 31)
		local mate = { body = { eyes = CF.new(3, 4.4, -0.4) }, id = 1 }
		p.mate, p.mateSide, p.pair = mate, 1, 0.3
		local dt, t = 1 / 30, 0
		local goal = tonumber(at) or 2
		for _ = 1, 20 do P.Gestos.think(p, c) end
		if gesture ~= "" and not string.find(gesture, "pose") then p.name, p.long, p.t = gesture, 99, 0 end
		while t < goal do
			t += dt c.now += dt
			p.way_ = (p.way_ or 0) + 3.4 * dt
			if gesture == "" then P.Gestos.think(p, c) end
			P.Gestos.act(p, dt, c)
			b:step(dt)
		end
		b.dirty = true
		local parts, cframes = {}, {}
		b:write(parts, cframes)
		print(string.format("%-30s %-10s %-12s %d pieces", case, kind, p.name, #parts))
		for n, part in parts do
			if part.Name == "Piso" then continue end
			table.insert(shape, { piece = part:GetAttribute("De"), at = { (cframes[n]):GetComponents() }, size = { part.Size.X, part.Size.Y, part.Size.Z }, color = { part.Color.R, part.Color.G, part.Color.B }, paint = part.UsePartColor, name = part.Name })
		end
	end
	table.insert(out, { name = case, parts = shape })
end
fs.writeFile(process.args[1], serde.encode("json", out))
