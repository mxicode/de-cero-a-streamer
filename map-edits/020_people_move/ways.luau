-- Who walks where: "x,z;x,z,seconds to wait;..." there and back again (if the last point is the first one: round and round), studs a second.
-- The edit looks whether the way is level and free, and stops if it isn't
local FOOD = "LosMochis_v4/10_Arrancones/Arrancones_Vivos/Comida"
local PLAZA = "LosMochis_v4/15_Carril_Caballos/Carril_Largo/Plaza"
return {
	-- the two who sell snacks between the barrier and the stands of the strip
	vendors = { { "536,521.4;606,521.4,6;642,521.4,5", 2.6 }, { "758,521.4;702,521.4,6;660,521.4,5", 2.6 } },
	new = {
		-- the strip, the same walk (z 517 to 524)
		{ where = FOOD, place = "pista", way = "534,518,3;762,518,8", pace = 3.2 },
		{ where = FOOD, place = "pista", way = "650,519.7,2;760,519.7,5", pace = 3.0, hold = "Celular" },
		{ where = FOOD, place = "pista", way = "540,519.7;640,519.7,2", pace = 3.8, kind = "Morro", name = "Morro" },
		{ where = FOOD, place = "pista", way = "538,523.2,4;694,523.2,6", pace = 2.9, hold = "Vaso" },
		-- somebody of a crew goes to and fro in the pits
		{ where = "LosMochis_v4/10_Arrancones/Arrancones_Vivos/Pits", place = "pista", way = "334,565.8,5;404,565.8,6", pace = 3.6, kind = "Mecanico1", name = "Mecanico1" },
		-- the plaza of the horse track
		{ where = PLAZA, place = "carril", way = "172,593.2,4;350,593.2,6", pace = 2.8, vaquero = 0.8 },
		{ where = PLAZA, place = "carril", way = "268,595.1,3;176,595.1,5", pace = 3.1, vaquero = 0.8, hold = "Elote" },
		{ where = PLAZA, place = "carril", way = "274,595.1,7;346,595.1,7", pace = 2.4, kind = "Botanas", name = "Botanas", shirt = { 58, 128, 80 } },
		{ where = PLAZA, place = "carril", way = "290,596.9;228,596.9,1", pace = 3.8, kind = "Morro", name = "Morro" },
	},
}
