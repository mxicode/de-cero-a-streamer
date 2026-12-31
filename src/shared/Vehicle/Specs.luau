--[[
  DE CERO A STREAMER - Vehicle design sheets

  One entry per vehicle. The numbers players see and buy start from STOCK and NITRO (at the end of this file) and reach the
  simulation as attributes of the vehicle: Setup gives it its stock numbers, the garage puts its upgrades on top of them.
  They change the real engine, gears, tires and suspension.

  UNITS: studs (1 stud = 0.28 m), seconds, degrees for angles. See Physics for what each part does.
    frontWeight   share of the weight on the front axle            comHeight  height of the center of mass
    freq          how stiff the springs are (bounces per second)   antiRoll   anti-roll bar, against the spring
    bump / droop  how far the wheel can move up / down
    tire.mu       grip   alphaF/R  slip angle where the front / rear tires grip most
    firstGear     speed at the redline in first gear, as a share of top speed
    launch        push off the line, against the vehicle's "Accel" number
    power         what the engine could push in first gear without that limit (sets how hard it pulls at speed)
]]

local Specs = {}

local function merge(base, over)
	local out = table.clone(base)
	for k, v in pairs(over) do
		if type(v) == "table" and type(out[k]) == "table" and #v == 0 then out[k] = merge(out[k], v) else out[k] = v end
	end
	return out
end

-- engine torque against engine speed (0 = stopped, 1 = redline)
local V12 = { { 0, 0.35 }, { 0.15, 0.62 }, { 0.35, 0.82 }, { 0.55, 0.94 }, { 0.75, 1.0 }, { 0.9, 0.97 }, { 1, 0.88 } }
local FLAT6 = { { 0, 0.3 }, { 0.15, 0.55 }, { 0.35, 0.78 }, { 0.55, 0.92 }, { 0.78, 1.0 }, { 0.92, 0.97 }, { 1, 0.9 } }
local TURBO4 = { { 0, 0.3 }, { 0.15, 0.5 }, { 0.3, 0.86 }, { 0.42, 1.0 }, { 0.7, 0.98 }, { 0.88, 0.86 }, { 1, 0.72 } }
local V8 = { { 0, 0.4 }, { 0.14, 0.72 }, { 0.3, 0.94 }, { 0.48, 1.0 }, { 0.68, 0.96 }, { 0.86, 0.84 }, { 1, 0.7 } }
local TWIN = { { 0, 0.4 }, { 0.2, 0.7 }, { 0.45, 0.92 }, { 0.7, 1.0 }, { 0.9, 0.95 }, { 1, 0.85 } }

local BASE = {
	name = "Vehículo",
	gravity = 42,             -- a touch heavier than real gravity at this scale (35)
	drive = "RWD", frontTorque = 0, lsd = 0.4,
	gearbox = "AUTO", gears = 6, firstGear = 0.3, shiftTime = 0.12, launch = 1.4, power = 2, topMargin = 1.1,
	reverseSpeed = 24, engineBrake = 0.22,
	engine = { idle = 850, redline = 7000, launch = 3200, torque = V8, sound = "V8", cylinders = 8 },
	length = 17, width = 7.4, height = 4.6, inertia = 0.66,
	frontWeight = 0.5, comHeight = 1.5, rollCenter = 0.45,
	front = { freq = 2.0, bumpDamp = 0.32, reboundDamp = 0.55, bump = 0.75, droop = 0.5, antiRoll = 0.6 },
	rear = { freq = 2.1, bumpDamp = 0.32, reboundDamp = 0.55, bump = 0.75, droop = 0.5, antiRoll = 0.4 },
	bumpStop = 6, damperKnee = 3.5,
	unsprung = 0.035, tireSag = 0.07, wheelInertia = 0.013,
	tire = { mu = 1.6, front = 0.98, rear = 1.0, alphaF = 8.5, alphaR = 7.5, kappa = 0.11, loadSens = 0.08, relaxX = 0.8, relaxY = 1.4 },
	offroad = 1,
	brakes = { power = 2.1, front = 0.62 },
	steering = { lock = 34, bite = 1.12, caster = 0.85, rate = 4.2, slip = 1 },
	stability = { angle = 7, gain = 26, damp = 2.2, max = 6 },
	tcsSlip = 1.0,
	downforce = 0,
	air = { level = 16, damp = 6, follow = 0.75 },
	drift = { angle = 34, gain = 9, damp = 5, max = 9 },   -- slide angle at full stick with handbrake + gas
	burnPower = 1.6, burnGrip = 0.85,                      -- handbrake + gas: extra torque, polished rear tires
	rollGuard = 0, rollGuardAngle = 0.2,
}

-- SLIDING and CLIMBING (see Physics): every vehicle has a `slide` part, the driver who holds the slide the stick asks for, and
-- a `climb` part, which gets it up any natural ground. These are the Razers' numbers; the other sheets change a few of them.
-- What each number does: map-edits/driving-tests/README.md
local SLIDE = {
	angle = 34, angleLoose = 44, angleTurn = 70, power = 20, powerFrom = 6, powerFull = 14, spin = 4, side = 0.8,
	pace = 0.55, paceLoose = 0.58, donut = 13, lineLock = 0.15, melt = 0.85, push = 9, ease = 8, front = 0.5, axle = 4, dig = 0.4,
	from = 8, yank = 0.24, kickUp = 0.8, calm = 6, catch = 15, quick = 9, quickTurn = 9, lead = 0.6, swing = 22, follow = 4, firm = 10, most = 14, lift = 1.1, kick = 0.35,
	hands = 7, lock = 38, guard = 14, guardMost = 4, keep = 0.6, ebb = 0.7,
}
local CLIMB = {
	from = 26, full = 42, fast = 45, hold = 1.3, push = 1, pace = 34, paceSteep = 20, lock = 4, spin = 12,
	crawl = 6, digPush = 0.8, digHold = 0.4,
	ramp = 58, rise = 13, flat = 0.3, tall = 5, follow = 10, lean = 0.12, square = 120, calm = 12, down = 20,
}
-- road cars: street tires, long and low. Up a hill the nose, the belly and the tail are kept clear of the ground too (`clear`)
-- and all the wheels turn together (`spool`)
local ROAD_SLIDE = merge(SLIDE, { angleTurn = 60, side = 0.95, dig = 0.15, lock = 44 })
local ROAD_CLIMB = merge(CLIMB, { clear = 0.2, spool = true })

local V = {}

-- Toro V12: all-wheel-drive mid-engine supercar
V.Toro = {
	name = "Toro V12",
	drive = "AWD", frontTorque = 0.32, lsd = 0.45,
	gears = 7, firstGear = 0.3, shiftTime = 0.07, launch = 1.4, power = 2.25,
	engine = { idle = 1000, redline = 8500, launch = 4200, torque = V12, sound = "V12", cylinders = 12 },
	length = 18.4, width = 7.8, height = 4.4, inertia = 0.6,
	frontWeight = 0.43, comHeight = 1.3, rollCenter = 0.3,
	front = { freq = 1.95, bumpDamp = 0.34, reboundDamp = 0.6, bump = 0.6, droop = 0.4, antiRoll = 0.4 },
	rear = { freq = 2.1, bumpDamp = 0.34, reboundDamp = 0.6, bump = 0.6, droop = 0.4, antiRoll = 0.2 },
	tire = { mu = 1.85, front = 0.97, rear = 1.03, alphaF = 8, alphaR = 7, kappa = 0.1 },
	brakes = { power = 2.5, front = 0.6 },
	downforce = 0.35, offroad = 0.8, burnGrip = 1, burnPower = 2.2,
	-- wide and fast (`pace` is a share of the top speed: 47 studs/s on asphalt)
	slide = merge(ROAD_SLIDE, { angle = 38, angleLoose = 42, pace = 0.326, paceLoose = 0.309, donut = 15, front = 0.3 }),
	climb = ROAD_CLIMB,
}

-- Pony GT3: rear-wheel-drive, engine behind the rear axle
V.Pony = {
	name = "Pony GT3",
	drive = "RWD", lsd = 0.5,
	gears = 7, firstGear = 0.31, shiftTime = 0.07, launch = 1.4, power = 2.2,
	engine = { idle = 950, redline = 9000, launch = 4500, torque = FLAT6, sound = "FLAT6", cylinders = 6 },
	length = 17.6, width = 7.3, height = 4.9, inertia = 0.58,
	frontWeight = 0.4, comHeight = 1.3, rollCenter = 0.3,
	front = { freq = 2.0, bumpDamp = 0.34, reboundDamp = 0.6, bump = 0.6, droop = 0.4, antiRoll = 0.5 },
	rear = { freq = 2.15, bumpDamp = 0.34, reboundDamp = 0.6, bump = 0.6, droop = 0.4, antiRoll = 0.2 },
	tire = { mu = 1.82, front = 0.98, rear = 1.06, alphaF = 8, alphaR = 7, kappa = 0.1 },
	brakes = { power = 2.5, front = 0.58 },
	downforce = 0.45, offroad = 0.8, burnGrip = 1, burnPower = 2,
	-- the engine behind the axle swings the tail out far
	slide = merge(ROAD_SLIDE, { angle = 42, angleLoose = 44, pace = 0.358, paceLoose = 0.341, donut = 14, melt = 0.7, front = 0 }),
	climb = ROAD_CLIMB,
}

-- Resortera: three wheels, two in front and one driven wheel behind
V.Resortera = {
	name = "Resortera",
	drive = "RWD", lsd = 0,
	gears = 6, firstGear = 0.34, shiftTime = 0.1, launch = 1.35, power = 2.2,
	engine = { idle = 950, redline = 8200, launch = 3800, torque = TURBO4, sound = "TURBO4", cylinders = 4 },
	length = 13.6, width = 7.2, height = 4.4, inertia = 0.66,
	frontWeight = 0.64, comHeight = 1.2, rollCenter = 0.5,
	front = { freq = 2.3, bumpDamp = 0.34, reboundDamp = 0.58, bump = 0.6, droop = 0.4, antiRoll = 1.4 },
	rear = { freq = 2.2, bumpDamp = 0.34, reboundDamp = 0.58, bump = 0.6, droop = 0.4, antiRoll = 0 },
	tire = { mu = 1.7, front = 0.97, rear = 1.1, alphaF = 8.5, alphaR = 8, kappa = 0.11 },
	brakes = { power = 2.2, front = 0.72 },
	offroad = 0.85, burnGrip = 1, rollGuard = 60, rollGuardAngle = 0.1,
	slide = {
		angle = 45, angleLoose = 45, angleTurn = 70, power = 20, powerFrom = 6, powerFull = 14, spin = 2.5, side = 0.95,
		pace = 0.396, paceLoose = 0.361, donut = 14, lineLock = 0.15, melt = 0.85, push = 9, ease = 8, front = 0, dig = 0.15,
		from = 8, yank = 0.24, kickUp = 0.8, calm = 6, catch = 15, quick = 9, quickTurn = 9, lead = 0.6, swing = 22, follow = 4, firm = 10, most = 14, lift = 1.1, kick = 0.35,
		hands = 7, lock = 38, guard = 14, guardMost = 4, keep = 0.6, ebb = 0.7,
	},
	climb = ROAD_CLIMB,
}

-- Mamalona: heavy pickup with a V8, tall and soft
V.Raptor = {
	name = "Mamalona",
	drive = "AWD", frontTorque = 0.36, lsd = 0.45,
	gears = 6, firstGear = 0.33, shiftTime = 0.16, launch = 1.3, power = 2.1,
	engine = { idle = 700, redline = 5800, launch = 2400, torque = V8, sound = "V8", cylinders = 8 },
	length = 21.5, width = 8.4, height = 6.6, inertia = 0.6, rollInertia = 1.1,
	frontWeight = 0.55, comHeight = 2.1, rollCenter = 0.7,
	front = { freq = 1.6, bumpDamp = 0.3, reboundDamp = 0.5, bump = 1.0, droop = 0.75, antiRoll = 0.55 },
	rear = { freq = 1.7, bumpDamp = 0.3, reboundDamp = 0.5, bump = 1.0, droop = 0.75, antiRoll = 0.25 },
	unsprung = 0.045,
	tire = { mu = 1.4, front = 0.96, rear = 1.02, alphaF = 9.5, alphaR = 8.5, kappa = 0.12 },
	brakes = { power = 1.8, front = 0.6 },
	steering = { lock = 34, rate = 3.4 },
	stability = { angle = 6, gain = 26, damp = 2.4, max = 6 },
	offroad = 1.12, rollGuard = 80, rollGuardAngle = 0.16,
	burnPower = 2.3, burnGrip = 1,
	-- heavy and lazy. In a slide the driver changes gear quicker than the gearbox does by itself (`shift`)
	slide = merge(ROAD_SLIDE, { angle = 34, angleLoose = 40, angleTurn = 55, pace = 0.46, paceLoose = 0.47, donut = 14, front = 0.4, dig = 0.2, shift = 0.06 }),
	-- `heave` = how fast its nose rises over a ledge: lifted, not thrown
	climb = merge(ROAD_CLIMB, { heave = 14 }),
}
V.OldPickup = V.Raptor
V.MamalonaUsada = merge(V.Raptor, {
	name = "Mamalona Usada", shiftTime = 0.22,
	-- worn shocks: it floats a little more
	front = { bumpDamp = 0.22, reboundDamp = 0.36 },
	rear = { bumpDamp = 0.2, reboundDamp = 0.34 },
	tire = { mu = 1.32 },
})

-- side-by-side off-roaders: long suspension, belt drive, all-wheel drive
local UTV = {
	drive = "AWD", frontTorque = 0.42, lsd = 0.6,
	gearbox = "CVT", firstGear = 0.36, launch = 1.2, power = 1.9,
	engine = { idle = 1300, redline = 8300, launch = 3600, torque = TWIN, sound = "TWIN", cylinders = 2 },
	length = 11.5, width = 6.4, height = 6, inertia = 0.75,
	frontWeight = 0.46, comHeight = 1.75, rollCenter = 0.6,
	front = { freq = 1.65, bumpDamp = 0.3, reboundDamp = 0.5, bump = 1.15, droop = 0.8, antiRoll = 0.5 },
	rear = { freq = 1.75, bumpDamp = 0.3, reboundDamp = 0.5, bump = 1.15, droop = 0.8, antiRoll = 0.3 },
	unsprung = 0.05,
	tire = { mu = 1.35, front = 0.97, rear = 1.02, alphaF = 10, alphaR = 9, kappa = 0.14 },
	brakes = { power = 1.8, front = 0.56 },
	steering = { lock = 34, rate = 4 },
	stability = { angle = 9, gain = 22, damp = 2, max = 6 },
	offroad = 1.4, rollGuard = 50, rollGuardAngle = 0.18,
	air = { level = 24, damp = 8 },
}
V.RazerXP = merge(UTV, { name = "Razer XP", burnGrip = 1, burnPower = 1.9, slide = SLIDE, climb = CLIMB })
V.Razer = merge(UTV, { name = "Razer", length = 10.8, burnGrip = 1, burnPower = 2.2, slide = SLIDE, climb = CLIMB })
V.Canam = merge(UTV, {
	name = "Canam", length = 11.7, width = 7, burnGrip = 1, burnPower = 1.9,
	engine = merge(UTV.engine, { sound = "TWINTURBO" }),
	slide = merge(SLIDE, { angle = 36, angleTurn = 64 }), climb = merge(CLIMB, { spool = true }),
})
V.Arenero = merge(UTV, {
	name = "Arenero", drive = "RWD", frontTorque = 0, length = 11.3, width = 7.2, frontWeight = 0.4, comHeight = 1.6,
	gearbox = "AUTO", gears = 4, firstGear = 0.36, shiftTime = 0.14, launch = 1.25, power = 2,
	engine = { idle = 900, redline = 6200, launch = 2800, torque = V8, sound = "V8OPEN", cylinders = 8 },
	offroad = 1.45, burnGrip = 1, burnPower = 2.4,
	-- light nose, V8 in the tail, made for sand
	slide = merge(SLIDE, { angle = 40, angleTurn = 62, front = 0, axle = 1.5, lock = 44, firm = 14, most = 20, shift = 0.08, trail = 0.15 }),
	climb = merge(CLIMB, { spool = true }),
})
V.Cuatrimoto = merge(UTV, {
	name = "Cuatrimoto", length = 7.6, width = 5, height = 5, comHeight = 1.25, rollCenter = 0.55,
	engine = merge(UTV.engine, { sound = "SINGLE", cylinders = 1 }),
	front = { freq = 2.1, bump = 0.8, droop = 0.55 }, rear = { freq = 2.2, bump = 0.8, droop = 0.55 },
	steering = { lock = 36, rate = 4.6 },
	-- short: it turns on the spot
	burnGrip = 1, burnPower = 2.4, slide = merge(SLIDE, { angleLoose = 42, angleTurn = 62, side = 0.75, lock = 44 }), climb = merge(CLIMB, { spool = true }),
})

-- Moto: two wheels, leans into turns
V.Moto = {
	name = "Moto",
	drive = "RWD", lsd = 0, gearbox = "CVT", firstGear = 0.4, launch = 1.1, power = 1.9,
	engine = { idle = 1500, redline = 9000, launch = 3600, torque = TWIN, sound = "MOTO", cylinders = 1 },
	length = 6.4, width = 2.2, height = 4.4, inertia = 0.9, rollInertia = 1.6,
	frontWeight = 0.5, comHeight = 1.1, rollCenter = 0,
	front = { freq = 1.95, bumpDamp = 0.4, reboundDamp = 0.65, bump = 0.8, droop = 0.55, antiRoll = 0 },
	rear = { freq = 2.05, bumpDamp = 0.4, reboundDamp = 0.65, bump = 0.8, droop = 0.55, antiRoll = 0 },
	unsprung = 0.05,
	tire = { mu = 1.5, front = 1.05, rear = 1.0, alphaF = 9, alphaR = 7.5, kappa = 0.12 },
	brakes = { power = 1.6, front = 0.55 },
	steering = { lock = 38, rate = 5, bite = 1 },
	air = { level = 24, damp = 8 },
	offroad = 1.4, burnGrip = 0.85, burnPower = 1.6,
	-- the rider: `gravity` sets how much it leans for a given turn, `quick` / `rate` how fast they move, `throw` how far out
	-- the tail is (degrees) when they lean all the way into a slide, `shift` how hard they go forward when the front gets light,
	-- `rise` = part of the lean they give up on the gas at low speed
	bike = { maxLean = 43, gravity = 64, quick = 9, rate = 3.4, trim = 0.12, stiff = 260, damp = 28, throw = 12, shift = 0.6, rise = 0.35 },
	-- slides and climbs like the Razers, on two wheels. `rev` = how much faster than the road the belt lets the engine turn the
	-- sliding wheel. On a climb: `both` = the front wheel's share of the power, `shaft` = how hard the two wheels hold each
	-- other to the same speed (times what a tire carries)
	slide = merge(SLIDE, { powerFrom = 0, powerFull = 3, front = 0, axle = 0, rev = 0.3, follow = 6, firm = 24, most = 34, lift = 0.7, kick = 0, kickUp = 0.3, lock = 45 }),
	climb = merge(CLIMB, { both = 0.4, shaft = 1.5 }),
	-- TRICKS (see Physics). On the back wheel: `angle` over the ground at walking speed and at `fast`, `most` = how far from level
	-- it goes on a ramp, how quickly the front comes up and goes down (`raise`, `lower`), and how much of its lean it keeps.
	-- In the air: `fromRamp` = how fast it has to go up when it leaves a ramp (studs/s), `from` = the same for a bump or natural
	-- ground, `pop` = the most the rider adds by pushing off, `spin` = the fastest it turns over (radians/s), `lazy` = the
	-- slowest, `snap` = how quickly it starts and stops, `head`, `headBack` = how far above and behind the middle the
	-- rider's head is
	trick = { angle = 44, angleFast = 34, fast = 60, most = 50, raise = 6.5, lower = 4.6, stiff = 150, damp = 23, lean = 0.5, from = 7, fromRamp = 4.5, pop = 11, spin = 8.4, lazy = 3.8, snap = 50, head = 5.4, headBack = 0.9 },
}

-- Caballo: runs, brakes, slides and climbs like the motorcycle (Eze: "as fast and strong as the motorcycle"), because it is its
-- sheet: whatever changes there changes here. What is different is what a horse is: it leans much less for the same turn (17
-- degrees; a real one does no more), doesn't turn over in the air, and it jumps. `animal` = drawn by Horse, sounds from Hooves
V.Caballo = merge(V.Moto, {
	name = "Caballo", animal = true,
	bike = { maxLean = 17, gravity = 64 * math.tan(math.rad(43)) / math.tan(math.rad(17)), rate = 3.4 * 17 / 43 },
	engine = { sound = "CABALLO" },
	-- the jump: `up` = how fast it goes up (studs/s), never more than `most` together with what a ramp gives; only from `from`
	-- studs/s on; `rest` = seconds on the ground before the next one; `early` = pressed this long before it lands still counts;
	-- `soft`, `give`, `calm` = how long its legs take the fall after it lands, how hard, and how hard they keep it from bouncing
	jump = { up = 20.5, most = 30, from = 8, rest = 0.3, early = 0.28, soft = 0.5, give = 6, calm = 30 },
})
V.Caballo.trick = nil

-- where the hood camera sits, from the chassis center: just above the hood, in front of the windshield (on the motorcycle
-- over the handlebars, looking down a little more: hoodDown, radians)
V.Toro.hood = vector.create(0, 2.6, -3.3)
V.Pony.hood = vector.create(0, 2.7, -2.5)
V.Resortera.hood = vector.create(0, 2.7, -2.3)
V.Raptor.hood, V.MamalonaUsada.hood = vector.create(0, 4.1, -4.7), vector.create(0, 4.1, -4.7)
V.RazerXP.hood = vector.create(0, 3.6, -2.8)
for _, k in ipairs({ "Razer", "Canam", "Arenero" }) do V[k].hood = vector.create(0, 3.1, -2.3) end
V.Cuatrimoto.hood = vector.create(0, 3.5, -1.7)
V.Moto.hood, V.Moto.hoodDown = vector.create(0, 3.6, 0.25), 0.17
V.Caballo.hood, V.Caballo.hoodDown = vector.create(0, 6.3, 0.1), 0.2      -- over its neck

for _, v in pairs(V) do
	if not v.gravity then
		local full = merge(BASE, v)
		for k, x in pairs(full) do v[k] = x end
	end
end
Specs.Vehicles = V
Specs.Base = BASE

-- which sheet fits this vehicle? (model = the vehicle Model, or a plain table of attributes in tests)
function Specs.keyOf(attr)
	return attr.VehicleKey or attr.RentalKind or "Moto"
end

-- STOCK: the numbers a vehicle comes with. The menus show them and the garage's upgrades go on top of them.
--   speed = top speed (studs/s = km/h), accel = launch, nitro = the kind of nitro it takes (NITRO)
--   climb = { speed, accel }: up a mountain it has the gears and the pull of a car like that (its low range). More would only
--           spin the wheels and make it hop at the foot of every steep wall
local STOCK = {
	Toro = { speed = 145, accel = 46, nitro = "super", climb = { 118, 42 } },
	Pony = { speed = 122, accel = 40, nitro = "sport", climb = { 104, 38 } },
	Resortera = { speed = 100, accel = 38, nitro = "sling", climb = { 86, 34 } },
	Raptor = { speed = 78, accel = 30, nitro = "truck" },
	MamalonaUsada = { speed = 70, accel = 27, nitro = "truck" },
	RazerXP = { speed = 66, accel = 33, nitro = "offroad" },
	Razer = { speed = 62, accel = 30, nitro = "offroad" },
	Canam = { speed = 68, accel = 32, nitro = "offroad" },
	Arenero = { speed = 64, accel = 28, nitro = "offroad" },
	Cuatrimoto = { speed = 56, accel = 30, nitro = "quad" },
	Moto = { speed = 48, accel = 26, nitro = "moto" },
}
STOCK.Caballo = table.clone(STOCK.Moto)       -- exactly as fast and as strong, whatever the motorcycle gets
Specs.Stock = STOCK

-- NITRO: what it does fits the kind of vehicle, and it has levels. 1 = every vehicle comes with it, 2 and 3 = the garage
-- sells them, 4 = Chuy's: the strongest, but now and then it overheats the engine.
--   { top speed x, pull of the engine x, seconds in a full bottle, seconds until it is full again, push of its own that needs
--     no grip (studs/s2) }                                         (what happens while it burns: Nitro, Physics, Effects)
local NITRO = {
	-- built for speed: the most km/h of all
	super = { { 1.40, 2.3, 4, 18, 8 }, { 1.47, 2.6, 5, 15, 11 }, { 1.55, 2.9, 6, 12, 14 }, { 1.62, 3.2, 5, 10, 18 } },
	sport = { { 1.38, 2.2, 3.5, 18, 8 }, { 1.45, 2.5, 5, 15, 11 }, { 1.52, 2.8, 5.5, 13, 14 }, { 1.60, 3.1, 5, 11, 18 } },
	-- its one driven wheel can't put more power on the road, so it gets the strongest push of its own, like a rocket
	sling = { { 1.35, 2.2, 3, 20, 12 }, { 1.42, 2.4, 5, 16, 16 }, { 1.50, 2.7, 5.5, 13, 20 }, { 1.58, 3.0, 5, 11, 24 } },
	-- heavy: pulls the hardest, and carries the biggest bottle
	truck = { { 1.35, 2.5, 4, 20, 8 }, { 1.42, 2.9, 6, 16, 10 }, { 1.50, 3.3, 7.5, 13, 12 }, { 1.57, 3.6, 6, 12, 15 } },
	-- for jumps and dunes: ready again soon
	offroad = { { 1.35, 2.3, 3, 14, 8 }, { 1.42, 2.6, 5, 12, 11 }, { 1.50, 2.9, 5.5, 10, 14 }, { 1.57, 3.2, 5, 8, 17 } },
	quad = { { 1.35, 2.2, 3, 14, 7 }, { 1.42, 2.4, 5, 12, 9 }, { 1.48, 2.7, 5.5, 10, 11 }, { 1.55, 2.9, 5, 8, 14 } },
	-- small and light: a short kick, ready again the soonest
	moto = { { 1.32, 2.0, 3, 12, 6 }, { 1.42, 2.4, 5, 11, 8 }, { 1.50, 2.6, 5.5, 9, 10 }, { 1.58, 2.9, 5, 7, 12 } },
}
Specs.Nitro = NITRO
-- the nitro of this level for this vehicle
function Specs.bottle(key, level)
	local kind = STOCK[key] and NITRO[STOCK[key].nitro]
	local n = kind and kind[level]
	return n and { level = level, power = n[1], accel = n[2], time = n[3], recharge = n[4], push = n[5] } or nil
end

-- the design sheet with this vehicle's own numbers (attributes) filled in
function Specs.forVehicle(attr)
	local key = Specs.keyOf(attr)
	local sheet = V[key] or V.RazerXP
	local s = table.clone(sheet)
	local stock = STOCK[key]
	s.key = V[key] and key or "RazerXP"
	s.maxSpeed = attr.MaxSpeed or (stock and stock.speed) or 60
	s.accel = attr.Accel or (stock and stock.accel) or 28
	s.low = stock and stock.climb and { gear = stock.climb[1] / stock.speed, pull = stock.climb[2] / stock.accel } or nil
	s.grip = attr.Grip or 1
	local base = attr.BaseRideHeight
	s.lift = (base and attr.RideHeight) and math.max(0, attr.RideHeight - base) or 0
	s.raised = s.lift * 0.8                    -- how much higher its weight sits
	if s.lift > 0 then
		-- lift kit: taller, with more wheel travel
		s.comHeight = s.comHeight + s.raised
		s.front = merge(s.front, { bump = s.front.bump + s.lift * 0.45, droop = s.front.droop + s.lift * 0.35 })
		s.rear = merge(s.rear, { bump = s.rear.bump + s.lift * 0.45, droop = s.rear.droop + s.lift * 0.35 })
	end
	return s
end

return Specs
