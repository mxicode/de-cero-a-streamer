-- Wheel positions and body boxes of every vehicle, measured from the place file (chassis space: +X right, +Y up,
-- -Z forward).
local Specs = require("../../src/shared/Vehicle/Specs")
local function four(xf, yf, zf, rf, wf, xr, yr, zr, rr, wr)
	return {
		{ x = -xf, y = yf, z = zf, radius = rf, width = wf, front = true },
		{ x = xf, y = yf, z = zf, radius = rf, width = wf, front = true },
		{ x = -xr, y = yr, z = zr, radius = rr, width = wr, front = false },
		{ x = xr, y = yr, z = zr, radius = rr, width = wr, front = false },
	}
end
local function box(x, y, z, sx, sy, sz) return { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz } end
local L = {}
L.Toro = { attr = { VehicleKey = "Toro", RideHeight = 1.871 },
	wheels = four(3.16, -0.58, -5.03, 1.29, 1.27, 3.12, -0.48, 5.03, 1.375, 1.42), boxes = { box(0, 0, 0, 5.05, 1.2, 12.13), box(0, 1.38, -0.36, 6.89, 1.57, 16.96) } }
L.Pony = { attr = { VehicleKey = "Pony", RideHeight = 1.89 },
	wheels = four(2.93, -0.57, -5.07, 1.27, 1.1, 2.89, -0.57, 5.07, 1.32, 1.4), boxes = { box(0, 0, 0, 4.69, 1.2, 12.16), box(0, 1.56, 0.18, 6.21, 1.92, 16.71) } }
L.Resortera = { attr = { VehicleKey = "Resortera", RideHeight = 1.905 },
	wheels = { { x = -3.24, y = -0.59, z = -4.97, radius = 1.315, width = 0.9, front = true }, { x = 3.24, y = -0.59, z = -4.97, radius = 1.315, width = 0.9, front = true }, { x = 0, y = -0.59, z = 4.97, radius = 1.315, width = 1.3, front = false } },
	boxes = { box(0, 0, 0, 5.18, 1.2, 12.05), box(-0.01, 1.56, -0.85, 6.15, 1.92, 12.85) } }
L.RazerXP = { attr = { VehicleKey = "RazerXP", RideHeight = 2.026 },
	wheels = four(2.61, -0.63, -4.25, 1.395, 1, 2.61, -0.63, 4.25, 1.395, 1), boxes = { box(0, 0, 0, 4.17, 1.2, 10.75), box(0, 2.26, 0, 5.14, 3.32, 10.17) } }
L.Raptor = { attr = { VehicleKey = "Raptor", RideHeight = 2.473 },
	wheels = four(3.33, -0.77, -6.63, 1.71, 1.6, 3.1, -0.77, 6.75, 1.71, 1.6), boxes = { box(0, 0, 0, 5.15, 1.2, 16.11), box(0, 2.26, 0.67, 7.42, 3.31, 19.8) } }
L.MamalonaUsada = { attr = { VehicleKey = "MamalonaUsada", RideHeight = 2.473 }, wheels = L.Raptor.wheels, boxes = L.Raptor.boxes }
L.Arenero = { attr = { RentalKind = "Arenero", RideHeight = 2.2 },
	wheels = four(3, -0.45, -3.7, 1.75, 1.2, 3, -0.45, 3.7, 1.75, 1.2), boxes = { box(0, 0, 0, 4.8, 0.6, 8.5) } }
L.Canam = { attr = { RentalKind = "Canam", RideHeight = 2.1 },
	wheels = four(2.9, -0.4, -3.9, 1.7, 1.2, 2.9, -0.4, 3.9, 1.7, 1.2), boxes = { box(0, 0, 0, 4.6, 0.6, 9.1) } }
L.Razer = { attr = { RentalKind = "Razer", RideHeight = 2.3 },
	wheels = four(2.7, -0.7, -3.5, 1.6, 1.1, 2.7, -0.7, 3.5, 1.6, 1.1), boxes = { box(0, 0, 0, 4.2, 0.6, 8.1) } }
L.Cuatrimoto = { attr = { RentalKind = "Cuatrimoto", RideHeight = 1.8 },
	wheels = four(1.8, -0.55, -2.1, 1.25, 1, 1.8, -0.55, 2.1, 1.25, 1), boxes = { box(0, 0, 0, 2.4, 0.6, 4.7) } }
L.Moto = { attr = {  }, wheels = { { x = 0, y = -0.15, z = -2.1, radius = 1.2, width = 0.5, front = true }, { x = 0, y = -0.15, z = 2.1, radius = 1.2, width = 0.5, front = false } },
	boxes = { box(0, 0, 0, 1.6, 0.4, 4.6) } }
L.Caballo = { attr = { VehicleKey = "Caballo" }, wheels = L.Moto.wheels, boxes = L.Moto.boxes }    -- (two invisible wheels)
-- (top speed and launch: the game's own list)
for key, l in L do l.attr.MaxSpeed, l.attr.Accel = Specs.Stock[key].speed, Specs.Stock[key].accel end
L.order = { "Toro", "Pony", "Resortera", "Raptor", "MamalonaUsada", "RazerXP", "Razer", "Canam", "Arenero", "Cuatrimoto", "Moto", "Caballo" }
return L
