--!native
--[[
  Edit 020: everybody on the map can move. See 020_people_move/README.md.

    lune run map-edits/020_people_move.luau <in.rbxl> <out.rbxl> [changes.txt]

  Until now every person was one or two fused pieces, or a pile of blocks. Each of them is made anew from pieces with joints, in the same
  place, looking the same way, in the same shirt and doing the same job; what they do is up to src/shared/Gente (on the phones only).
  A few walk now: they sell snacks or go for a stroll (attribute `Ruta`).
    020_people_move/build.sh      shapes the pieces (kit.py) and has Roblox's cloud put them together -> build/kit_*.rbxm (first!)
                    people.luau   puts one person together; who is who
                    old.luau      where the old ones had their feet
                    ground.luau   what they stand on, whether a way is free
                    ways.luau     who walks where
  The server's own scripts find Don Nacho, El Bujías and La Chispa by the same tags as before.
  To undo: upload version 200 again (with the src/ of commit 245718c).
]]
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local map = game:GetService("Workspace"):FindFirstChild("Map")
assert(map:GetAttribute("ArranconesVivos"), "this edit is for the map with the living drag strip")
assert(not map:GetAttribute("GenteViva"), "the people can move already")
local K = require("./016_stores/kit")(roblox, map)
local P = require("./020_people_move/people")(roblox, "map-edits/020_people_move", "")
local OLD = require("./020_people_move/old")
local G = require("./020_people_move/ground")(roblox, map)
local V3, CF, rgb = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB
local clock = os.clock()

-- always the same "chance", so the edit gives the same map every time
local seed = 20
local D = { vaquero = 0.3 }
function D.chance() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
function D.pick(list) return list[1 + math.floor(D.chance() * #list * 0.99999)] end
for _ = 1, 8 do D.chance() end

-- nobody stands with the shoes in the pavement (some did, up to 0.6 studs)
local raised = 0
local function up(base)
	local top, on = G.top(base.X, base.Z, base.Y)
	if top and top - base.Y > 0.03 then
		raised += 1
		if process.args[4] then print(string.format("   up %.2f at %.1f %.1f on %s", top - base.Y, base.X, base.Z, on.Name)) end
		return CF.new(0, top - base.Y, 0) * base
	end
	return base
end
-- who stands at a grill or behind a counter at the tracks: what they really do there (x, z -> role)
local JOBS = { { 497.4, 535.2, "cocina" }, { 341.4, 575.2, "cocina" }, { 233.6, 610.6, "cocina" }, { 238.6, 609.4, "mostrador" }, { 262, 609.6, "mostrador" }, { 331.2, 605.4, "mostrador" } }

local made, walkers = {}, {}
local function stand(parent, name, base, spec)
	local m = P.build(parent, name, base, spec)
	K.touch(m, "new")
	for _, p in m:GetChildren() do K.touch(p, "new") end
	table.insert(made, { m, base })
	return m
end

---------------------------------------------------------------------
-- The people of both race tracks (edits 018 and 019)
---------------------------------------------------------------------
local function inside(p, name) local q = p.Parent while q do if q.Name == name then return true end q = q.Parent end return false end
local list = {}
for _, p in map:GetDescendants() do
	if p.Name == "Camisa" and p.ClassName == "PartOperation" and p.Parent:FindFirstChild("Resto") then table.insert(list, p) end
end
local kinds = {}
for _, shirt in list do
	local m = shirt.Parent
	local kind = m.Name
	local was = assert(OLD[kind], "who is " .. kind)
	assert((shirt.Size - V3(was[4], was[5], was[6])).Magnitude < 2e-3, "not as it was made: " .. m:GetFullName())
	assert(#m:GetChildren() == 2, "something more in " .. m:GetFullName())
	local base = shirt.CFrame * CF.new(was[1], was[2], was[3]):Inverse()
	if P.WHO[kind](D).legs ~= "Sentado" then base = up(base) end
	local strip = inside(m, "Arrancones_Vivos")
	D.vaquero = strip and 0.2 or 0.62
	local s = assert(P.WHO[kind], "nobody knows how to make " .. kind)(D)
	s.shirt = s.shirt or shirt.Color
	s.shadow = shirt.CastShadow
	s.place = strip and "pista" or "carril"
	if kind == "Recargado" then s.role = "barda" end
	local parent = m.Parent
	if inside(m, "Baile") and s.legs ~= "Sentado" and not s.size then s.role, s.legs = "baila", "todas" end
	if kind == "Botanas" then s.legs, s.role = "todas", "camina" end
	for _, j in JOBS do
		if math.abs(base.X - j[1]) < 0.3 and math.abs(base.Z - j[2]) < 0.3 then
			assert(not j.done, "two at one counter") j.done = true
			s.role, s.on, s.hold, s.bare = j[3], { "Mandil" }, nil, nil
		end
	end
	local new = stand(parent, kind == "Chispa1" and "LaChispa" or kind, base, s)
	if s.child then
		local up = base * CF.new(0, 2.95, 0.10)
		P.CHILD.place = s.place
		stand(parent, "Hija", up, P.CHILD)
	end
	-- what the server's scripts look for
	for _, t in shirt:GetTags() do new.Camisa:AddTag(t) end
	for _, t in m:GetTags() do if t == "ArranconesChispa" then new:AddTag(t) end end
	kinds[kind] = (kinds[kind] or 0) + 1
	K.gone(m)
end
for _, j in JOBS do assert(j.done, "nobody at the counter " .. j[1]) end
print(#list .. " people at the two race tracks")
-- La Chispa moves by herself now: her five stiff figures are not needed any more
local folder = game:GetService("ReplicatedStorage").ArranconesCarrera
for i = 1, 5 do K.gone(assert(folder:FindFirstChild("Chispa" .. i))) end

---------------------------------------------------------------------
-- The ones made of blocks, all over the city
---------------------------------------------------------------------
local WHITE, DARK, BOOT = rgb(232, 232, 228), rgb(40, 28, 22), rgb(92, 56, 32)
local HE, SHE = { { "H4" }, { "H1", "Dj", "H1" }, { "H2", "H2", "H5" }, { "H3" } }, { { "E1" }, { "E3", "E4" }, { "E2" }, { "E5" } }
local function skin(c) -- which of the four is nearest
	local best, far = 1, 9
	for i, s in P.SKIN do
		local d = math.abs(s.R - c.R) + math.abs(s.G - c.G) + math.abs(s.B - c.B)
		if d < far then best, far = i, d end
	end
	return best
end
local blocks = {}
for _, m in map:GetDescendants() do
	if m.ClassName == "Model" then
		local t, h = m:FindFirstChild("Torso"), m:FindFirstChild("Cabeza") or m:FindFirstChild("Head")
		if t and h and t.ClassName == "Part" then table.insert(blocks, { m, t, h }) end
	end
end
local n = 0
for _, q in blocks do
	local m, t, h = q[1], q[2], q[3]
	n += 1
	local low, c = math.huge, {}
	for _, p in m:GetChildren() do
		assert(p:IsA("BasePart"), "not a part: " .. p:GetFullName())
		assert(#p:GetTags() == 0 and #m:GetTags() == 0, "somebody looks for " .. m:GetFullName())
		low = math.min(low, p.CFrame.Y - p.Size.Y / 2)
		c[p.Name] = p.Color
	end
	local look = t.CFrame.LookVector
	local base = up(CF.new(t.CFrame.X, low, t.CFrame.Z) * CF.Angles(0, math.atan2(-look.X, -look.Z), 0))
	local name = m.Name
	local tone = skin(h.Color)
	local she = string.find(name, "Officer") and n % 3 == 0 or name == "Persona" and D.chance() < 0.45
	local s = { shirt = t.Color, pants = c.LegL or c.Pierna, boots = c.Bota or rgb(24, 24, 26), head = D.pick((she and SHE or HE)[tone]), body = she and "M" or nil, legs = D.chance() < 0.5 and "Firme" or "Parado", shadow = true, skin = nil }
	if c.Gorra then s.hat = { "Gorra", c.Gorra } end
	if c.Copa then s.hat = { "Paja" } end
	if c.Mandil then s.on = { "Mandil" } s.apron = c.Mandil end
	if not c.Manga and c.Brazo == t.Color then s.long = true end
	if string.find(name, "Officer") then s.hat, s.on, s.role, s.long = { "Gorra", c.Cap }, { "Servicio" }, "guardia", true
	elseif name == "Soldado" then s.hat, s.armor, s.on, s.role, s.long = { "Casco", c.Casco }, c.Chaleco, { "Rifle" }, "soldado", true
	elseif name == "Mecanico" then s.role, s.hold, s.long = "taller", { R = "Llave" }, false
	elseif name == "Chuy" then s.role, s.hold, s.long, s.body, s.head = "taller", { R = "Llave" }, false, "G", "H1"
	elseif name == "Cocinero" then s.role = "cocina"
	elseif name == "Mesero" or name == "Cantinero" or name == "Cajero" or name == "Vendedor" or inside(m, "Carpa_AGUAS") or inside(m, "Carpa_TACOS") then s.role = "mostrador"
	elseif name == "Mentor" then s.role = "mentor"
	elseif name == "Persona" and inside(m, "SegundoPisoVIP") then s.role, s.legs, s.long = "disco", "todas", false
	elseif name == "Persona" and inside(m, "ClubMedianoche") and t.Color.R < 0.08 and t.Color.B < 0.08 then s.role, s.body, s.head = "portero", "G", tone == 3 and "H5" or "H3"
	else
		s.role, s.long = "publico", false
		if D.chance() < 0.5 then s.hold = { R = "Celular" } end
		if she then s.bare = D.chance() < 0.4 end
	end
	local solid = t.CanCollide
	local parent = m.Parent
	K.gone(m)
	local new = stand(parent, name, base, s)
	if s.apron then K.paint(new.Cosa, s.apron) new.Cosa.UsePartColor = true end
	-- nobody walks through somebody who could not be walked through before
	if solid then K.part(parent, "Bulto", V3(1.7, 5, 1.1), base * CF.new(0, 2.5, 0), rgb(128, 128, 128), nil, { Transparency = 1, CastShadow = false, CanCollide = true, CanQuery = false, CanTouch = false }) end
end
print(#blocks .. " people all over the city; " .. raised .. " stood with their shoes in the ground")

---------------------------------------------------------------------
-- Those who walk. Ways that are free: 020_people_move/ways.luau
---------------------------------------------------------------------
local WAYS = require("./020_people_move/ways")
local function floor(way) -- of a way that is free
	local points = {}
	for x, z in string.gmatch(way, "([-%d.]+),([-%d.]+)[^;]*") do table.insert(points, { tonumber(x), tonumber(z) }) end
	assert(#points >= 2, way)
	return G.way(points, 0.9)
end
for _, q in made do
	if q[1].Name == "Botanas" then table.insert(walkers, q) end
end
assert(#walkers == 2, "two who sell snacks at the strip")
for i, q in walkers do
	local w = WAYS.vendors[i]
	assert(math.abs(floor(w[1]) - q[2].Y) < 0.1, "another floor")
	q[1]:SetAttribute("Ruta", w[1]) q[1]:SetAttribute("Paso", w[2])
end
for _, w in WAYS.new do
	local parent = K.find(w.where)
	D.vaquero = w.vaquero or 0.2
	local s = w.kind and P.WHO[w.kind](D) or P.somebody(D, D.vaquero, w.ella or 0.5)
	s.shirt = w.shirt and rgb(table.unpack(w.shirt)) or s.shirt or rgb(table.unpack(D.pick({ { 236, 234, 226 }, { 188, 44, 40 }, { 36, 84, 160 }, { 58, 128, 80 }, { 232, 190, 60 }, { 214, 120, 50 }, { 140, 78, 150 }, { 120, 170, 210 }, { 232, 110, 150 } })))
	s.legs, s.role, s.place, s.shadow = "todas", "camina", w.place, true
	if w.hold and not s.on then s.hold = { R = w.hold } end
	local x, z = string.match(w.way, "^([-%d.]+),([-%d.]+)")
	local m = stand(parent, w.name or "Paseante", CF.new(tonumber(x), floor(w.way), tonumber(z)), s)
	m:SetAttribute("Ruta", w.way) m:SetAttribute("Paso", w.pace)
end
print(#WAYS.new .. " more go for a walk")

---------------------------------------------------------------------
-- Everybody in a pose of its own, as the game's code would have it a few seconds later: nobody stands there like a puppet before
-- the phone has loaded everything
---------------------------------------------------------------------
local triangles = 0
for i, q in made do
	P.pose(q[1], q[2], 1000 + i * 37, nil, 1.5 + D.chance())
	for _, p in q[1]:GetChildren() do if p:IsA("PartOperation") then triangles += P.triangles and P.triangles[p] or 0 end end
end
map:SetAttribute("GenteViva", 1)

-- the list for verify.py: what | full name | place before | size before | place now | size now
local function three(v) return v and string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z) or "" end
local out, parts, gone = {}, 0, 0
for _, c in K.changes do
	local p, was = c.part, c.was
	local part = p:IsA("BasePart") and c.what ~= "removed"
	if p:IsA("BasePart") then if c.what == "new" then parts += 1 elseif c.what == "removed" then gone += 1 end end
	table.insert(out, table.concat({ c.what, was and was[1] or p:GetFullName(), three(was and was[2]), three(was and was[3]), three(part and p.CFrame.Position), three(part and p.Size), c.what ~= "removed" and p:GetFullName() or "" }, " | "))
end
print(string.format("parts: %d new, %d removed", parts, gone))
if process.args[3] then fs.writeFile(process.args[3], table.concat(out, "\n") .. "\n") end
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("saved", process.args[2], string.format("%.1f s", os.clock() - clock))
