-- the engine recipes of src/shared/Vehicle/Engines.luau as JSON (for calibrate.py and mix.py)
local Engines = require("../../../src/shared/Vehicle/Engines")
local Specs = require("../../../src/shared/Vehicle/Specs")
local serde = require("@lune/serde")
local out = {}
for key, sheet in Specs.Vehicles do
	local kind = sheet.engine.sound
	if not Engines.Kinds[kind] then continue end -- (the horse: Hooves)
	out[kind] = out[kind] or { idle = sheet.engine.idle, redline = sheet.engine.redline, row = Engines.Kinds[kind].row, vehicles = {} }
	table.insert(out[kind].vehicles, key)
end
-- the rivals of the drag strip (Arrancones.CARS) have engines too, two of them their own kind
for name, car in require("../../../src/shared/Arrancones").CARS do
	if not out[car.sound] then out[car.sound] = { idle = car.idle, redline = car.redline, row = Engines.Kinds[car.sound].row, vehicles = {} } end
	table.insert(out[car.sound].vehicles, name)
end
print(serde.encode("json", out))
