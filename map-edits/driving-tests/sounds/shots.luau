-- the one-time engine sounds of Engines.luau (starts, pops, blow-off, nitro) as JSON (for shots.py)
local Engines = require("../../../src/shared/Vehicle/Engines")
local serde = require("@lune/serde")
local out = {}
local function add(name, s, speed, loud) table.insert(out, { name = name, id = s.id, from = s.from, to = s.to, volume = s.volume * (loud or 1), speed = s.speed * (speed or 1) }) end
for kind, k in Engines.Kinds do
	add(kind .. " start", k.start)
	for i, p in k.pop do add(kind .. " pop " .. i, p, k.popSpeed, 0.7) end
end
add("blow-off", Engines.Blow, 1.1, 0.8)
add("nitro opens", Engines.Nitro.open)
add("nitro closes", Engines.Nitro.close)
print(serde.encode("json", out))
