-- the engine recipes of src/shared/Vehicle/Engines.luau as JSON (for calibrate.py and mix.py)
local Engines = require("../../../src/shared/Vehicle/Engines")
local Specs = require("../../../src/shared/Vehicle/Specs")
local serde = require("@lune/serde")
local out = {}
for key, sheet in Specs.Vehicles do
	local kind = sheet.engine.sound
	out[kind] = out[kind] or { idle = sheet.engine.idle, redline = sheet.engine.redline, row = Engines.Kinds[kind].row, vehicles = {} }
	table.insert(out[kind].vehicles, key)
end
print(serde.encode("json", out))
