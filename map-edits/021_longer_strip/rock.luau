--!native
-- Edit 021: the rock on the shore, as long as the strip. The same kind of rock as in edit 015 (its module works out the height);
-- west of KEEP the old one stays as it is.
local Rock = require("../015_hidden_track/rock")
local R = { KEEP = 1060 }
R.COAST = {
	name = "Costa",
	outline = {
		{ 943, 388 }, { 1406, 387 }, { 1426, 382 }, { 1486, 382 }, { 1506, 394 }, { 1518, 416 }, { 1528, 410 }, { 1528, 376 }, { 1502, 362 },
		{ 1456, 354 }, { 1404, 360 }, { 1356, 352 }, { 1306, 357 }, { 1258, 350 }, { 1206, 358 }, { 1150, 351 }, { 1096, 359 }, { 1030, 352 },
		{ 984, 356 }, { 958, 360 }, { 943, 364 },
	},
	crest = {
		{ 946, 376, 38 }, { 980, 372, 40 }, { 1030, 370, 42 }, { 1084, 374, 37 }, { 1130, 370, 43 }, { 1176, 373, 39 }, { 1218, 370, 44 }, { 1262, 371, 40 },
		{ 1308, 373, 45 }, { 1352, 370, 39 }, { 1400, 374, 42 }, { 1456, 368, 41 }, { 1496, 374, 38 }, { 1522, 400, 28 },
	},
	deep = 12,
	bays = { { 954, 1 }, { 1000, 3 }, { 2000, 5 } },
}
function R.height(x, z)
	Rock.RANGES = { R.COAST }
	return Rock.height(x, z)
end
return R
