--[[
  DE CERO A STREAMER - Gestos: what people do all day (client)
  Everybody has a role (attribute `Papel`): the public of the races, the band, mechanics, officers, who sells something... and does one
  thing after the other that belongs to it: talks with whoever stands beside, looks at the phone, drinks, claps, films the leader, cheers.

    local p = Gestos.person(body, role, seed)      everything this module knows about one person
    Gestos.think(p, c)                             now and then: does it go on with what it does, or something else? where does it look?
    Gestos.act(p, dt, c)                           writes into body.o what its body should look like now

  c = what it knows about the world: { now, heat = 0..1.2 how excited its place is, near = 0..1 the race is right here, lead = where the
  first one is, focus = what there is to see otherwise, song = beats per second of the music or nil, me = where the player is,
  away = how far the player is, pose = what La Chispa shows, call = 0..1 El Bujías has somebody to put on the line }
  Places are in the world; what belongs to an arm is seen from the chest (../Gente/Cuerpo.luau).
]]
local Gestos = {}

local V3, CF = Vector3.new, CFrame.new
local sin, cos, abs, floor, max, min, clamp, sqrt, pi = math.sin, math.cos, math.abs, math.floor, math.max, math.min, math.clamp, math.sqrt, math.pi
local ZERO, M = Vector3.zero, V3(-1, 1, 1)

---------------------------------------------------------------------
-- Poses of an arm. Written for the right one of somebody who stands at 0 and looks to -z (feet 0, belt 2.6, mouth 4.4, 5.3 tall):
-- where the middle of the hand is, where the elbow points to, where the thumb is
---------------------------------------------------------------------
local S = V3(0.70, 3.92, 0.04)
local UPPER, HAND = 0.82, 1.03
local function reach(h, out, thumb)
	local d = h - S
	local l = clamp(d.Magnitude, 0.35, UPPER + HAND - 0.004)
	local u = d.Unit
	local a = (UPPER * UPPER - HAND * HAND + l * l) / (2 * l)
	local k = (out - u * out:Dot(u)).Unit * sqrt(max(0, UPPER * UPPER - a * a))
	local e = u * a + k
	return { e, u * l - e, thumb }
end
local function A(hx, hy, hz, ox, oy, oz, tx, ty, tz)
	local q = reach(V3(hx, hy, hz), V3(ox, oy, oz), V3(tx, ty, tz))
	return { q[1], q[2], q[3], q[1] * M, q[2] * M, q[3] * M }
end
local HANG = A(0.92, 2.14, -0.10, 1, 0, 0.7, -0.15, 0, -1)
local LOOSE = A(0.98, 2.16, -0.26, 1, 0, 0.6, -0.1, 0, -1)
local BELT = A(0.60, 2.68, -0.24, 1, 0, 0.45, 0, 0.35, 1)
local POCKET = A(0.64, 2.30, -0.20, 0.8, 0, 1, -0.2, 0, -1)
local LAP = A(0.46, 2.84, -0.92, 1, -0.3, 0.3, -0.5, 0.25, -0.8)
local LAP2 = A(0.20, 2.80, -0.78, 1, -0.2, 0.3, -0.3, 0.5, -0.7)
local ELBOWS = A(0.10, 3.02, -1.20, 0.8, -1, -0.2, -0.2, 0.9, -0.2)   -- (leaning forward: seen from the chest)
local FOLD_R, FOLD_L = A(-0.24, 3.40, -0.60, 0.8, -0.7, -0.35, 0, 1, 0), A(-0.20, 3.22, -0.66, 0.8, -0.7, -0.35, 0, 1, 0)
local BEHIND = A(0.16, 2.72, 0.60, 1, 0, 0.3, 0, 0, 1)
local TALK1, TALK2 = A(0.58, 3.22, -0.92, 0.9, -0.7, 0.2, 0.3, 0.9, -0.2), A(1.02, 3.55, -0.98, 0.8, -0.9, 0.2, 0.55, 0.8, 0.1)
local TALK3 = A(0.22, 3.42, -0.88, 0.9, -0.6, 0.1, -0.2, 0.9, 0.2)
local READ = A(0.16, 3.52, -0.90, 0.9, -0.8, 0.1, -1, 0.1, 0.25)
local READ_L = A(0.10, 3.36, -0.80, 0.9, -0.8, 0.1, -0.4, 0.8, 0)
local FILM, FILM_L = A(0.10, 4.34, -1.10, 0.8, -0.9, 0, -1, 0, 0.15), A(0.06, 4.20, -1.02, 0.9, -0.8, 0, 0, 0.8, 0.5)
local FILM_HIGH = A(0.34, 5.15, -0.95, 0.9, -0.5, 0, -1, 0, 0.1)
local CARRY = A(0.50, 3.26, -0.78, 0.9, -0.7, 0.3, -0.1, 1, 0)
local MOUTH = A(0.10, 3.86, -0.76, 1, -0.5, 0, 0.05, 1, 0.16)           -- a cup: its straw ends .56 over the hand
local BITE = A(0.36, 4.24, -0.84, 1, -0.5, 0, -0.9, 0.25, 0.15)          -- food that is held across the mouth
local UP, UP2 = A(0.82, 5.62, -0.16, 1, 0, -0.1, -1, 0, 0.1), A(1.10, 5.45, -0.30, 1, 0, -0.1, -1, 0, 0.2)
local FIST = A(0.96, 4.72, -0.66, 1, -0.5, 0, -1, 0, 0.2)
local CLAP_A, CLAP_B = A(0.46, 3.62, -0.92, 1, -0.6, 0.1, 0, 0.9, -0.3), A(0.09, 3.66, -0.98, 1, -0.6, 0.1, 0, 0.9, -0.3)
local HIGH_A, HIGH_B = A(0.46, 4.66, -0.88, 1, -0.4, 0, 0, 0.6, 0.6), A(0.09, 4.72, -0.92, 1, -0.4, 0, 0, 0.6, 0.6)
local SHOUT = A(0.24, 4.40, -0.66, 1, -0.5, 0.1, 0, 1, 0.1)
local BROW = A(0.26, 4.86, -0.66, 1, -0.2, -0.1, -0.1, 0, 1)
local BRIM = A(0.50, 4.96, -0.46, 1, -0.3, -0.1, -0.2, -0.3, 1)
local HEADS = A(0.55, 4.90, -0.14, 1, 0.1, -0.35, 0, 0.3, -1)            -- "no manches": both hands at the head
local CHIN = A(0.08, 4.16, -0.60, 0.9, -0.9, 0, -0.1, 0.9, 0.3)
local NAPE = A(0.16, 4.44, 0.44, 1, 0.5, 0, 0, 0.3, 1)
local WRIST = A(0.06, 3.42, -0.74, 0.9, -0.6, 0.2, -0.2, 0.9, 0)
local WAVE = A(0.96, 5.05, -0.44, 1, -0.5, 0, -0.9, 0, -0.3)
local BELLY = A(0.14, 3.02, -0.60, 1, -0.3, 0.2, -0.2, 0.9, 0)
local STRETCH = A(0.20, 5.66, 0.10, 1, 0, 0.1, -1, 0, 0)
local SWING = A(0.86, 5.58, -0.10, 1, 0, 0, 0, 0, -1)                    -- turns something over the head
local GUN_R, GUN_L = A(0.10, 2.90, -0.74, 1, -0.3, 0.3, 0, 0.5, -1), A(-0.20, 3.42, -0.96, 0.9, -0.7, 0, 0, 0.5, -1)
local SALUTE = A(0.36, 4.84, -0.38, 1, 0, 0, -0.1, -0.2, 1)
local RAIL = A(0.30, 3.30, -1.16, 1, -0.5, 0.1, -0.5, 0.6, -0.3)            -- (bends forward: seen from the chest)
local STOP = A(0.56, 4.40, -1.30, 0.9, -0.6, 0, -1, 0.3, 0)
local COME_A, COME_B = A(0.66, 3.70, -1.28, 0.8, -0.8, 0, -0.9, 0.2, 0.2), A(0.52, 4.46, -0.72, 0.9, -0.7, 0, -0.9, 0, -0.3)
local DROP = A(1.50, 2.62, 1.02, 0.6, 0.4, 0.8, 0, -0.4, -1)
Gestos.reach = reach

-- what it does with its right arm, its left arm
local function right(o, q) o.uR, o.fR, o.tR = q[1], q[2], q[3] end
local function left(o, q) o.uL, o.fL, o.tL = q[4], q[5], q[6] end
local function right2(o, a, b, k) o.uR, o.fR, o.tR = a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k end
local function left2(o, a, b, k) o.uL, o.fL, o.tL = a[4] + (b[4] - a[4]) * k, a[5] + (b[5] - a[5]) * k, a[6] + (b[6] - a[6]) * k end
local function both(o, q) right(o, q) left(o, q) end
local function both2(o, a, b, k) right2(o, a, b, k) left2(o, a, b, k) end
-- the free hand, if the right one holds something
local function free(o, p, q) if p.hold then left(o, q) else right(o, q) end end
local function free2(o, p, a, b, k) if p.hold then left2(o, a, b, k) else right2(o, a, b, k) end end
-- up and down between 0 and 1, `rate` times a second
local function pulse(t, rate) return 0.5 - 0.5 * cos(2 * pi * rate * t) end
-- something that never repeats, between -1 and 1
local function drift(t, k) return 0.6 * sin(t * 0.9 + k * 17) + 0.4 * sin(t * 2.1 + k * 41) end
local function hop(t, rate) return abs(sin(pi * rate * t)) end

-- an arm straight at a place in the world. Never behind its back
local function aim(p, at, side)
	local b = p.body
	local chest = b.base * CFrame.Angles(0, b.turn + b.T.Y, 0)
	local from = chest * (b.waist + V3(b.shoulder.X * side, b.shoulder.Y, b.shoulder.Z))
	local d = chest:VectorToObjectSpace((at - from).Unit)
	if d.Z > -0.25 then d = V3(d.X, d.Y, -0.25).Unit end
	return d
end

---------------------------------------------------------------------
-- How it stands or sits while it does nothing
---------------------------------------------------------------------
local REST = {
	function(o) both(o, HANG) end,
	function(o) right(o, LOOSE) left(o, POCKET) end,
	function(o) both(o, BELT) end,
	function(o) right(o, HANG) left(o, BELT) end,
	function(o) both(o, POCKET) end,
}
local SEATED = {
	function(o) both(o, LAP) end,
	function(o) both(o, LAP2) end,
	function(o) both(o, ELBOWS) o.T = V3(-0.34, 0, 0) o.H += V3(0.26, 0, 0) end,
	function(o) right(o, LAP) left(o, LAP2) end,
}
local function holds(o, p) -- something in its hand: a cup or food in front of it, a phone hangs down or lies in the lap
	if not p.hold then return end
	if p.hold == "Celular" or p.hold == "Trapo" or p.hold == "Sombrero" then right(o, p.sit and LAP2 or LOOSE) else right(o, CARRY) end
end
local function rest(o, p)
	if p.sit then SEATED[p.way % #SEATED + 1](o) else REST[p.way % #REST + 1](o) end
	holds(o, p)
end
Gestos.rest = rest

---------------------------------------------------------------------
-- Gestures: (o, p, t = seconds since it began, c)
---------------------------------------------------------------------
local G = {}
function G.quieto(o, p) rest(o, p) end
function G.cruzado(o) right(o, FOLD_R) left(o, FOLD_L) o.T += V3(0.05, 0, 0) end
function G.apoyado(o, p, t, c) -- leans on the barrier with both arms
	both(o, RAIL)
	o.T += V3(-0.24, 0, 0)
	o.H += V3(0.16, 0, 0)
	if p.hold then right(o, RAIL) end
end
function G.atras(o) both(o, BEHIND) o.T += V3(0.04, 0, 0) end
-- two talk: one after the other, both know whose turn it is
function G.charla(o, p, t, c)
	local mate = p.mate
	if not mate then return rest(o, p) end
	o.look = mate.body.eyes.Position
	local turn = (c.now + p.pair * 9) / 4.6
	local first = sin(floor(turn) * 12.9898 + p.pair * 78.233) * 43758.5453 % 1 < 0.5
	local mine = first == (p.id < mate.id)
	rest(o, p)
	if mine then
		local k = clamp(0.5 + 0.9 * drift(t * 2.2, p.a), 0, 1)
		free2(o, p, TALK1, TALK2, k)
		if p.b > 0.55 and not p.hold then left2(o, TALK1, TALK3, clamp(0.5 + 0.9 * drift(t * 1.9, p.b), 0, 1)) end
		o.H += V3(0.05 * sin(t * 5.3), 0.06 * drift(t * 1.4, p.b), 0.05 * drift(t, p.a))
		o.T += V3(-0.05 + 0.03 * sin(t * 2.3), 0, 0)
	else
		if p.a < 0.35 and not p.hold then right(o, FOLD_R) left(o, FOLD_L) elseif p.a < 0.5 then free(o, p, CHIN) end
		-- nods, and sometimes laughs about it
		local part = turn % 1
		if p.b * 0.6 + 0.3 < part and part < p.b * 0.6 + 0.5 then o.T += V3(0.13 + 0.05 * sin(t * 17), 0, 0) o.H += V3(0.10 + 0.06 * sin(t * 17), 0, 0) else o.H += V3(-0.07 * max(0, sin(t * 4.1)), 0, 0) end
	end
end
function G.rie(o, p, t)
	rest(o, p)
	free(o, p, BELLY)
	local k = sin(pi * min(1, t / p.long))
	o.T += V3(0.16 * k + 0.05 * sin(t * 16) * k, 0, 0.05 * k)
	o.H += V3(0.16 * k, 0, -0.06 * k)
end
function G.celular(o, p, t, c)
	rest(o, p)
	right(o, READ)
	if p.a > 0.5 then left2(o, READ_L, TALK3, 0.25 * max(0, sin(t * 6.0)) * (sin(t * 0.8) > 0 and 1 or 0)) end
	o.look = nil
	o.H = V3(-0.42 + 0.03 * sin(t * 1.1), -0.06, 0)
	o.T += V3(-0.05, 0, 0)
end
function G.ensena(o, p, t, c) -- shows the phone to whoever stands beside
	rest(o, p)
	local s = p.mate and p.mateSide or 1
	right2(o, READ, s > 0 and TALK2 or TALK3, 0.5)
	o.T += V3(0, -0.30 * s, 0)
	o.H += V3(-0.25, 0.1 * s, 0)
	if p.mate and t % 3 > 1.8 then o.look = p.mate.body.eyes.Position else o.look = nil end
end
function G.bebe(o, p, t)
	rest(o, p)
	local k = clamp(min(t, p.long - t) * 2.2, 0, 1)
	right2(o, CARRY, MOUTH, k)
	o.H += V3(-0.05 * k, 0, 0)
	if k > 0.6 then o.look = nil end
end
function G.come(o, p, t)
	rest(o, p)
	local bite = pulse(t, 0.42)
	right2(o, CARRY, BITE, bite * bite)
	o.H += V3(-0.10 * bite + 0.02 * sin(t * 15) * (1 - bite), 0, 0)
	if bite > 0.5 then o.look = nil end
end
function G.ala(o, p, t) -- the hand at the brim of the hat
	rest(o, p)
	free2(o, p, BRIM, SHOUT, 0.06 * sin(t * 5))
	o.H += V3(-0.12 * pulse(t, 1 / p.long), 0, 0)
end
function G.lejos(o, p, t, c) -- what comes there?
	rest(o, p)
	free(o, p, BROW)
	o.look = c.focus
	o.T += V3(-0.07, 0, 0)
end
function G.senala(o, p, t, c)
	rest(o, p)
	local at = p.spot or c.focus
	if not at then return end
	local d = aim(p, at, p.hold and -1 or 1)
	if p.hold then o.uL, o.fL, o.tL = d, d + V3(0, 0.05 * sin(t * 6), 0), V3(0, 1, 0) else o.uR, o.fR, o.tR = d, d + V3(0, 0.05 * sin(t * 6), 0), V3(0, 1, 0) end
	if p.mate and t % 2.4 > 1.5 then o.look = p.mate.body.eyes.Position else o.look = at end
end
function G.estira(o, p, t)
	local k = sin(pi * min(1, t / p.long))
	rest(o, p)
	if p.hold then left2(o, HANG, STRETCH, k) else both2(o, HANG, STRETCH, k) end
	o.T += V3(0.12 * k, 0, 0.05 * k * sin(t * 1.5))
	o.H += V3(0.20 * k, 0, 0)
	o.look = nil
end
function G.nuca(o, p, t) rest(o, p) free(o, p, NAPE) o.H += V3(-0.12, 0.05 * sin(t * 4), 0.05) end
function G.reloj(o, p, t) rest(o, p) left(o, WRIST) o.look = nil o.H = V3(-0.45, 0.10, 0) end
function G.barba(o, p, t) rest(o, p) left2(o, WRIST, FOLD_L, 0.5) free(o, p, CHIN) o.H += V3(0, 0, 0.04) end
function G.saluda(o, p, t, c)
	rest(o, p)
	local k = sin(t * 11) * 0.5 + 0.5
	local a, b = WAVE, UP2
	free2(o, p, a, b, k * 0.55)
	o.look = p.spot or c.me
	o.H += V3(0.06, 0, 0.05)
	o.quick = 14
end
-- music: in the knees, the shoulders and the head, on the beat
function G.ritmo(o, p, t, c)
	rest(o, p)
	local b = (c.now + p.a * 0.04) * (c.song or 2.1)
	local s = sin(pi * b)
	o.shift = V3(0.07 * s, -0.05 * abs(s), 0)
	o.T += V3(0.03 * abs(s), 0.10 * s, 0.06 * s)
	o.H += V3(-0.10 * abs(s), 0, -0.05 * s)
	if not p.sit then
		if p.b < 0.4 then free2(o, p, TALK1, FIST, 0.35 + 0.35 * abs(s)) elseif p.b < 0.6 and not p.hold then both2(o, TALK1, TALK3, 0.5 + 0.5 * s) end
	end
	o.quick = 13
end

-- there is something to see
function G.graba(o, p, t, c)
	rest(o, p)
	if p.a < 0.45 and not p.sit then right(o, FILM_HIGH) else right(o, FILM) left(o, FILM_L) end
	o.look = p.spot or c.lead or c.focus
	o.T += V3(0.02, 0, 0.015 * drift(t, p.a))
end
function G.aplaude(o, p, t, c)
	local k = pulse(t + p.a, 2.4 + 0.9 * p.b)
	if p.b > 0.66 then both2(o, HIGH_A, HIGH_B, k) else both2(o, CLAP_A, CLAP_B, k) end
	o.quick = 30
	o.look = c.lead or p.gaze
	o.H += V3(0.05, 0, 0.04 * sin(t * 4))
	if not p.sit then o.lift = 0.05 * hop(t, 2.4) end
end
function G.grita(o, p, t, c)
	local k = pulse(t + p.b, 1.7 + 0.5 * p.a)
	rest(o, p)
	if p.a > 0.4 and not p.hold then both2(o, FIST, UP, k) else free2(o, p, FIST, UP, k) end
	o.quick = 20
	o.look = c.lead or c.focus
	o.H += V3(0.12, 0, 0)
	o.T += V3(0.04 - 0.08 * k, 0, 0)
	o.lift = (p.sit and 0.03 or 0.10) * k
end
function G.brinca(o, p, t, c)
	local rate = 1.9 + 0.35 * p.a
	local h = hop(t + p.b, rate)
	local high = (p.kid and 0.85 or 0.55) * (0.5 + 0.5 * min(1, c.heat + c.near))
	rest(o, p)
	if p.sit then h *= 0.15 end
	o.lift = high * h
	if p.hold then left2(o, FIST, UP, h) right(o, p.hold == "Celular" and FILM_HIGH or CARRY) else both2(o, FIST, UP2, h) end
	o.T += V3(0.05 - 0.10 * (1 - h), 0, 0)
	o.quick = 20
	o.look = c.lead or c.focus
end
function G.megafono(o, p, t, c) -- shouts with its hands around the mouth
	if p.hold then rest(o, p) left(o, SHOUT) else both(o, SHOUT) end
	local k = max(0, sin(t * 2.6))
	o.T += V3(-0.10 * k, 0, 0)
	o.H += V3(0.14 * k, 0, 0)
	o.look = c.lead or c.focus
end
function G.apunta(o, p, t, c)
	if not c.lead then return G.senala(o, p, t, c) end
	rest(o, p)
	local d = aim(p, c.lead, p.hold and -1 or 1)
	if p.hold then o.uL, o.fL, o.tL = d, d, V3(0, 1, 0) else o.uR, o.fR, o.tR = d, d, V3(0, 1, 0) left2(o, HANG, FIST, pulse(t, 1.8)) end
	o.look = c.lead
	o.quick = 14
	o.lift = p.sit and 0 or 0.08 * hop(t, 1.9)
end
function G.nomanches(o, p, t, c)
	if p.hold then rest(o, p) left(o, HEADS) else both(o, HEADS) end
	o.T += V3(0.10, 0.06 * sin(t * 3), 0)
	o.H += V3(0.05, 0.10 * sin(t * 6) * (t > 1 and 1 or 0), 0)
	o.look = c.lead or c.focus
end
function G.ondea(o, p, t, c) -- a hat or a cloth over the head, round and round
	rest(o, p)
	local a = t * 2 * pi * 1.6
	right(o, SWING)
	o.fR = SWING[2] + V3(0.55 * cos(a), 0, 0.55 * sin(a))
	o.tR = V3(0.4 * cos(a), 0, -1)
	left2(o, HANG, FIST, 0.5 + 0.5 * sin(t * 9))
	o.quick = 22
	o.look = c.lead or c.focus
	o.lift = p.sit and 0 or 0.12 * hop(t, 1.7)
end
function G.abraza(o, p, t, c) -- they won, or nearly
	local s = p.mate and p.mateSide or 1
	rest(o, p)
	if s > 0 then o.uR, o.fR, o.tR = V3(0.9, 0.05, -0.1), V3(0.95, 0.15, -0.35), V3(0, 1, 0) left2(o, FIST, UP, pulse(t, 2)) else o.uL, o.fL, o.tL = V3(-0.9, 0.05, -0.1), V3(-0.95, 0.15, -0.35), V3(0, 1, 0) right2(o, FIST, UP, pulse(t, 2)) end
	o.T += V3(0, 0, -0.10 * s)
	o.shift = V3(0.10 * s, 0, 0)
	if p.mate then o.look = p.mate.body.eyes.Position end
	o.lift = p.sit and 0 or 0.16 * hop(t, 2)
	o.quick = 14
end

-- who works
local WORK_A, WORK_B, WORK_L = A(0.40, 2.95, -1.30, 1, -0.2, 0.2, -0.3, 0.2, -1), A(0.62, 3.25, -1.20, 1, -0.2, 0.2, 0.5, 0.5, -0.8), A(0.34, 2.98, -1.34, 1, -0.2, 0.1, -0.2, 0.7, -0.6)
function G.llave(o, p, t, c) -- bent over an engine, turns a wrench
	local k = pulse(t, 0.75)
	right2(o, WORK_A, WORK_B, k)
	left(o, WORK_L)
	o.T = V3(p.sit and -0.18 or -0.62, 0.05 * sin(t * 0.7), 0.03 * (k - 0.5))
	o.H = V3(0.12, 0.10 * drift(t * 0.5, p.a), 0)
	o.look = nil
	o.quick = 12
end
function G.revisa(o, p, t, c) -- stands up, wipes the forehead, looks at what was done
	rest(o, p)
	right(o, p.hold and CARRY or BELT)
	left2(o, BROW, BELT, t > 1.4 and 1 or 0)
	o.H += V3(-0.15, 0, 0)
end
local KEY_A, KEY_B = A(0.24, 2.98, -1.02, 1, -0.3, 0.2, -0.2, 0.3, -1), A(0.18, 2.92, -1.08, 1, -0.3, 0.2, -0.2, 0.3, -1)
function G.teclea(o, p, t)
	rest(o, p)
	local on = sin(t * 0.9 + p.a * 6) > -0.5
	right2(o, KEY_A, KEY_B, on and pulse(t, 5.1) or 0)
	left2(o, KEY_A, KEY_B, on and pulse(t + 0.11, 4.3) or 0)
	o.look = nil
	o.H = V3(-0.30, 0.05 * drift(t * 0.4, p.b), 0)
	o.T = V3(-0.08, 0, 0)
	o.quick = 26
end
local MIC = A(0.06, 4.06, -0.78, 0.9, -0.8, 0, -0.1, 0.8, 0.55)
function G.canta(o, p, t, c)
	local b = c.now * (c.song or 1.9)
	right(o, MIC)
	left2(o, TALK2, WAVE, clamp(0.5 + 0.7 * sin(b * pi / 4), 0, 1))
	o.T = V3(0.05 * sin(b * pi / 2), 0.14 * sin(b * pi / 4), 0.04 * sin(b * pi / 2))
	o.H = V3(0.06 * sin(b * pi / 2), 0.10 * sin(b * pi / 4), 0)
	o.shift = V3(0.05 * sin(b * pi / 2), 0, 0)
end
function G.narra(o, p, t, c) -- the one with the microphone in the tower: the more there is to see, the wilder
	local hot = clamp(c.heat + c.near, 0, 1)
	right(o, MIC)
	left2(o, hot > 0.5 and FIST or TALK1, hot > 0.5 and UP2 or TALK2, clamp(0.5 + 0.8 * drift(t * (2 + 3 * hot), p.a), 0, 1))
	o.look = c.lead or p.gaze
	o.T += V3(-0.05 - 0.07 * hot, 0, 0.03 * drift(t * 2, p.b))
	o.H += V3(0.04 * sin(t * 7), 0, 0)
	o.quick = 11 + 6 * hot
end
local PHONES, MIX_A, MIX_B = A(0.52, 4.64, -0.08, 1, -0.2, -0.1, 0, 0.3, -1), A(0.52, 3.26, -1.22, 0.9, -0.7, 0, -0.3, 0.2, -1), A(0.20, 3.30, -1.30, 0.9, -0.7, 0, -0.3, 0.2, -1)
function G.mezcla(o, p, t, c) -- behind the desk of the sonidero
	local b = c.now * (c.song or 2.13)
	local s = abs(sin(pi * b / 2))
	local part = (t * 0.11 + p.a) % 1
	right2(o, MIX_A, MIX_B, clamp(0.5 + 0.8 * drift(t * 1.3, p.a), 0, 1))
	if part < 0.45 then left(o, PHONES) elseif part < 0.75 then left2(o, MIX_A, MIX_B, clamp(0.5 + 0.8 * drift(t * 1.1, p.b), 0, 1)) else left2(o, FIST, UP2, s) end
	o.look = part > 0.45 and c.focus or nil
	o.H += V3(-0.12 - 0.13 * s, part < 0.45 and -0.2 or 0, part < 0.45 and 0.16 or 0)
	o.T = V3(-0.10 - 0.04 * s, 0.05 * sin(pi * b / 2), 0)
	o.shift = V3(0.05 * sin(pi * b / 2), -0.04 * s, 0)
	o.quick = 14
end
-- holds a board on the left arm and writes on it
local BOARD, WRITE = A(0.10, 3.24, -0.94, 1, -0.5, 0.2, 0.55, 0.33, -0.75), A(-0.10, 3.56, -0.92, 1, -0.3, 0.1, -0.5, -0.3, -0.7)
function G.apunte(o, p, t, c)
	left(o, BOARD)
	local writes = (t * 0.17 + p.a) % 1 < 0.6
	if writes then
		right2(o, WRITE, BOARD, 0.10 + 0.07 * sin(t * 8))
		o.look = nil
		o.H = V3(-0.42, 0.05, 0)
	else
		right(o, p.b > 0.5 and CARRY or LOOSE)
		o.look = c.lead or c.focus or p.gaze
	end
	o.T += V3(-0.04, 0, 0)
end
function G.vende(o, p, t, c) -- a tray hangs from the neck
	both(o, Gestos.TRAY)
	local k = max(0, sin(t * 1.9 + p.a * 6))
	o.H += V3(0.12 * k, 0, 0)
	o.T += V3(0.04, 0, 0)
	if (t * 0.13 + p.b) % 1 > 0.7 then right2(o, SHOUT, WAVE, 0.15) o.H += V3(0.06, 0, 0) end
end
Gestos.TRAY = A(1.06, 3.04, -1.02, 1, -0.4, 0.3, 0, 0.9, -0.4)
local CAM, CAM_L = A(-0.10, 4.34, -0.72, 1, -0.6, 0, 0, 0.1, -1), A(0.02, 4.34, -1.35, 0.9, -0.9, 0, 0, 0.9, 0)
function G.foto(o, p, t, c)
	-- the camera at the eye while there is something; else it looks at its pictures
	local hot = c.heat > 0.3 or c.near > 0.05 or (t * 0.12 + p.a) % 1 > 0.55
	if hot then
		right(o, CAM) left(o, CAM_L)
		o.look = p.spot or c.lead or c.focus
		o.H += V3(0, 0, 0.05)
	else
		right2(o, READ, CARRY, 0.5) left(o, READ_L)
		o.look = nil
		o.H = V3(-0.40, 0, 0)
	end
end
function G.llanta(o, p, t) -- carries a wheel
	both(o, Gestos.WHEEL)
	o.T = V3(0.12, 0.03 * sin(t * 0.8), 0.02 * sin(t * 1.1))
end
Gestos.WHEEL = A(0.56, 2.72, -1.05, 1, -0.2, 0.3, -0.4, 0.3, -0.8)
function G.limpia(o, p, t, c) -- wipes the counter
	local k = pulse(t, 0.9)
	right2(o, WORK_A, WORK_B, k)
	left(o, LAP)
	o.T = V3(-0.28, 0.10 * (k - 0.5), 0)
	o.H += V3(-0.05, 0, 0)
	if t % 5 < 3.4 then o.look = nil end
end
function G.cocina(o, p, t, c) -- chops
	right2(o, KEY_A, TALK1, 0.45 * pulse(t, 2.6))
	left(o, KEY_A)
	o.T = V3(-0.16, 0, 0)
	if t % 6 < 4.2 then o.look = nil o.H = V3(-0.35, 0, 0) end
	o.quick = 20
end

-- the band
local function plays(o, c, k)
	local b = c.now * c.song
	o.T = V3(0.03 * sin(b * pi), 0.06 * sin(b * pi / 2 + k), 0.05 * sin(b * pi + k))
	o.shift = V3(0.06 * sin(b * pi + k), -0.03 * abs(sin(b * pi)), 0)
	return b
end
local TUBA_R, TUBA_L = A(0.50, 3.42, -0.74, 1, -0.5, 0.1, -0.5, 0.2, -0.8), A(0.62, 3.00, -0.55, 1, -0.3, 0.2, -0.2, 0.9, -0.2)
function G.tuba(o, p, t, c)
	right(o, TUBA_R) left(o, TUBA_L)
	if c.song then plays(o, c, 0) o.fR = TUBA_R[2] + V3(0, 0.03 * sin(t * 15), 0) o.H += V3(0.04, 0, 0) end
end
local HORN, HORN_L = A(0.02, 4.36, -1.08, 0.9, -0.9, 0, 0, 0.02, -1), A(0.02, 4.26, -0.96, 0.9, -0.9, 0, 0, 0.9, -0.1)
function G.trompeta(o, p, t, c)
	local on = c.song and (c.now * 0.16 + p.a * 0.25) % 1 < 0.78
	if on then
		local b = plays(o, c, 1)
		right(o, HORN) left(o, HORN_L)
		o.look = nil
		o.H = V3(0.05 + 0.05 * sin(b * pi / 4), 0, 0)
		o.T += V3(0.05 + 0.06 * sin(b * pi / 4), 0, 0)
	else right2(o, CARRY, LOOSE, 0.35) left(o, p.sit and LAP or HANG) end
end
local REED, REED_L = A(0.02, 3.96, -0.95, 0.9, -0.9, 0, 0, -0.72, -0.69), A(-0.02, 4.18, -0.72, 0.9, -0.8, 0, -0.5, 0.5, -0.4)
function G.clarinete(o, p, t, c)
	local on = c.song and (c.now * 0.16 + 0.45 + p.a * 0.2) % 1 < 0.8
	if on then
		plays(o, c, 2)
		right(o, REED) left(o, REED_L)
		o.look = nil
		o.H = V3(-0.06, 0, 0)
	else right2(o, CARRY, LOOSE, 0.5) left(o, HANG) end
end
local BEAT_A, BEAT_B, CYM_A, CYM_B = A(1.22, 2.86, -0.78, 1, 0, 0.4, 0.35, 0.1, -1), A(1.02, 2.74, -0.86, 1, 0, 0.4, -0.42, -0.1, -1), A(0.52, 4.42, -0.78, 1, -0.3, 0, -0.4, 0.5, -0.8), A(0.50, 4.28, -0.88, 1, -0.3, 0, -0.4, -0.05, -0.9)
function G.tambora(o, p, t, c)
	if not c.song then right(o, LOOSE) left(o, LOOSE) return end
	local b = plays(o, c, 0)
	local h1, h2 = (b % 1), ((b + 0.5) % 1)
	right2(o, BEAT_B, BEAT_A, sin(pi * h1) ^ 0.7)
	left2(o, CYM_B, CYM_A, sin(pi * h2) ^ 0.7)
	o.quick = 34
end
local STICK_A, STICK_B = A(0.52, 3.78, -0.66, 1, -0.4, 0.1, -0.30, 0.25, -0.9), A(0.48, 3.56, -0.74, 1, -0.4, 0.1, -0.30, -0.35, -0.9)
function G.tarola(o, p, t, c)
	if not c.song then right(o, LOOSE) left(o, LOOSE) return end
	local b = plays(o, c, 1)
	right2(o, STICK_B, STICK_A, sin(pi * ((b * 2) % 1)))
	left2(o, STICK_B, STICK_A, sin(pi * ((b * 2 + 0.5) % 1)))
	o.look = nil
	o.H = V3(-0.20, 0, 0)
	o.quick = 36
end

-- the start and the finish
local FLAG_DOWN, FLAG_OUT, FLAG_UP = A(1.22, 2.32, -0.30, 1, 0, 0.5, 0, 0, -1), A(1.98, 4.28, -1.02, 0.7, -0.5, 0.3, 0, 1, 0), A(0.96, 5.66, -0.18, 1, 0, -0.1, 0, 0, -1)
function G.chispa(o, p, t, c)
	local n = c.pose or 1
	o.look = nil
	if n == 2 or n == 3 then -- "you... and you: ready?"
		local s = n == 2 and 1 or -1
		if s > 0 then right(o, FLAG_OUT) left(o, FLAG_DOWN) else left(o, FLAG_OUT) right(o, FLAG_DOWN) end
		o.T, o.H = V3(0, -0.20 * s, 0), V3(0, -0.42 * s, 0)
		o.stepR, o.stepL = V3(0.05, 0, 0), V3(-0.05, 0, 0)
	elseif n == 4 then
		right(o, FLAG_UP) left(o, FLAG_UP)
		o.T, o.H = V3(0.10, 0, 0), V3(0.10, 0, 0)
		o.stepR, o.stepL = V3(0.20, 0, 0), V3(-0.20, 0, 0)
		o.shift = V3(0, 0.02, 0)
	elseif n == 5 then
		-- both flags swing down to the back, the whole body goes with them
		right(o, DROP) left(o, DROP)
		o.T, o.H = V3(-0.82, 0, 0), V3(0.72, 0, 0)
		o.shift = V3(0, -0.34, 0.10)
		o.stepR, o.stepL = V3(0.22, 0, -0.62), V3(-0.24, 0, 0.66)
		o.quick = 17
	else
		-- waits: weight from one leg to the other, looks at who comes, the flags swing a little
		local s = sin(t * 0.8)
		right2(o, FLAG_DOWN, LOOSE, 0.3 + 0.3 * s) left2(o, FLAG_DOWN, LOOSE, 0.3 - 0.3 * s)
		o.look = p.gaze
		o.shift = V3(0.09 * s, -0.02, 0)
		o.T = V3(0, 0.06 * s, -0.03 * s)
	end
end
function G.cuadros(o, p, t, c) -- the checkered flag
	if c.near > 0.25 or c.heat > 0.9 then
		local a = t * 2 * pi * 1.15
		right2(o, FLAG_UP, WAVE, 0.30 + 0.30 * sin(a))
		o.fR += V3(0.75 * sin(a), 0, 0.30 * sin(2 * a))
		left2(o, FIST, UP2, pulse(t, 2))
		o.lift = 0.14 * hop(t, 2.3)
		o.quick = 20
	else
		right2(o, FLAG_OUT, FLAG_UP, 0.35 + 0.05 * sin(t))
		left(o, BELT)
	end
	o.look = c.lead or c.focus
end
-- El Bujías puts somebody on the line: a little more... a little more... stop
function G.bujias(o, p, t, c)
	left(o, BOARD)
	if c.call and c.call > 0 then
		o.look = p.spot or c.me
		if c.call >= 1 then right(o, STOP) else right2(o, COME_A, COME_B, pulse(t, 1.5)) end
		o.quick = 16
	else
		local part = (t * 0.09 + p.a) % 1
		if part < 0.3 then right(o, SHOUT) o.look = c.focus o.T += V3(-0.05 * max(0, sin(t * 3)), 0, 0) elseif part < 0.6 then right(o, LOOSE) o.look = nil o.H = V3(-0.40, 0.10, 0) else right(o, LOOSE) end
	end
end
function G.juez(o, p, t, c) if c.heat > 0.3 then right(o, BROW) left(o, BOARD) o.look = c.lead or c.focus else G.apunte(o, p, t, c) end end
-- officers and soldiers
function G.saludo(o, p, t, c) rest(o, p) right(o, SALUTE) o.look = c.me end
function G.arma(o, p, t, c) right(o, GUN_R) left(o, GUN_L) end
function G.radio(o, p, t, c) right(o, CHIN) left(o, BELT) o.H += V3(-0.08, -0.15, 0.1) o.T += V3(0, 0.05 * sin(t), 0) o.look = nil end
function G.explica(o, p, t, c) -- somebody asks: tells them about it
	both2(o, TALK1, TALK2, clamp(0.5 + 0.9 * drift(t * 2, p.a), 0, 1))
	left2(o, TALK1, TALK3, clamp(0.5 + 0.9 * drift(t * 1.7, p.b), 0, 1))
	o.look = c.me
	o.H += V3(0.05 * sin(t * 4.6), 0, 0.04 * drift(t, p.a))
end
function G.baila(o, p, t, c) -- with its whole body; with legs also steps
	local b = (c.now + p.a * 0.05) * (c.song or 2)
	local s, s2 = sin(pi * b / 2), sin(pi * b)
	o.shift = V3(0.16 * s, -0.10 * abs(s2), 0)
	o.T = V3(0.04 * s2, 0.22 * s, 0.10 * s)
	o.H = V3(-0.06 * abs(s2), -0.10 * s, -0.10 * s)
	if p.b < 0.35 and not p.hold then both2(o, FIST, UP2, 0.5 + 0.5 * s2) elseif p.b < 0.7 then right2(o, TALK1, TALK3, 0.5 + 0.5 * s) left2(o, TALK1, TALK3, 0.5 - 0.5 * s) else right2(o, TALK2, FIST, 0.5 + 0.5 * s) left2(o, TALK2, BELLY, 0.5 + 0.5 * s) end
	if p.hold then right(o, CARRY) end
	o.stepR, o.stepL = V3(0.10 + 0.10 * s, max(0, s2) * 0.16, -0.10 * s), V3(-0.10 + 0.10 * s, max(0, -s2) * 0.16, 0.10 * s)
	o.turn = p.legs and 0.35 * sin(pi * b / 8 + p.a * 6) or 0
	o.look = nil
	o.quick = 13
end

-- the plaza (map edit 022)
local RAG_A, RAG_B = A(0.62, 2.95, -1.28, 1, -0.3, 0.2, -0.9, 0.3, -0.3), A(-0.12, 2.95, -1.28, 1, -0.3, 0.2, -0.9, 0.3, -0.3)
function G.bolea(o, p, t, c) -- shines a shoe: both hands at the cloth, to and fro
	local s = sin(t * 2 * pi * 2.2) * (sin(t * 0.8 + p.a * 6) > -0.75 and 1 or 0)
	right2(o, RAG_A, RAG_B, 0.5 - 0.5 * s)
	o.uL, o.fL, o.tL = RAG_A[4] + (RAG_B[4] - RAG_A[4]) * (0.5 + 0.5 * s), RAG_A[5] + (RAG_B[5] - RAG_A[5]) * (0.5 + 0.5 * s), RAG_A[6]
	o.T = V3(-0.30, 0.06 * s, 0)
	o.H = V3(-0.10, 0.04 * s, 0)
	o.look = nil
	o.quick = 26
end
local PIECE_A, PIECE_B = A(0.34, 3.30, -0.92, 1, -0.4, 0.2, -0.3, 0.5, -0.6), A(0.10, 3.34, -1.62, 1, -0.3, 0.2, -0.3, 0.5, -0.8)
function G.ficha(o, p, t, c) -- puts a domino on the table: waits, puts it down with a bang, leans back
	local k = clamp(1 - abs(t - p.long * 0.55) * 3.2, 0, 1)
	right2(o, PIECE_A, PIECE_B, k)
	left(o, PIECE_A)
	o.T = V3(-0.10 - 0.16 * k, 0.06 * k, 0)
	o.H = V3(-0.30 + 0.24 * clamp(t - p.long * 0.7, 0, 1), 0.05 * drift(t * 0.5, p.a), 0)
	o.look = nil
	o.quick = k > 0 and 24 or 8
end
function G.piensa(o, p, t, c) -- what to play now?
	left(o, PIECE_A) right(o, CHIN)
	o.T = V3(-0.12, 0, 0)
	o.H = V3(-0.28, 0.08 * drift(t * 0.6, p.b), 0.04)
	o.look = nil
end
function G.globos(o, p, t, c) -- the strings of all the balloons in the right hand, a little up and down
	rest(o, p)
	right(o, CARRY)
	o.fR = CARRY[2] + V3(0, 0.05 * sin(t * 1.3), 0)
	o.T += V3(0, 0.05 * sin(t * 0.8), 0.02 * sin(t * 1.3))
	if (t * 0.11 + p.b) % 1 > 0.72 then left2(o, SHOUT, WAVE, 0.12) o.H += V3(0.08, 0, 0) end
end
function G.mira(o, p, t, c) -- reads what stands in front, high up, and points at a line of it
	rest(o, p)
	local row = V3(3.5 * drift(t * 0.35, p.a), 12 + 4 * drift(t * 0.5, p.b), -15)
	local at = p.body.base * row
	o.look = at
	local part = (t * 0.10 + p.a) % 1
	if part > 0.72 then
		local d = aim(p, at, p.hold and -1 or 1)
		if p.hold then o.uL, o.fL, o.tL = d, d, V3(0, 1, 0) else o.uR, o.fR, o.tR = d, d, V3(0, 1, 0) end
	elseif part < 0.3 and not p.hold then right(o, CHIN) left2(o, WRIST, FOLD_L, 0.5) end
end
local PRAY = A(0.07, 3.52, -0.86, 1, -0.7, 0.1, -0.1, 0.55, 0.8)
function G.reza(o, p, t, c)
	both(o, PRAY)
	o.look = nil
	o.H = V3(-0.34 + 0.05 * sin(t * 0.5 + p.a * 6), 0, 0)
	o.T += V3(-0.07, 0, 0)
end
function G.posa(o, p, t, c) -- for a photo: one pose after the other
	local n = floor(t / 2.6 + p.a * 5) % 4
	if n == 0 then both(o, BELT) o.turn, o.H = 0.30, V3(0.04, -0.28, 0.10)
	elseif n == 1 then right(o, WAVE) left(o, BELT) o.H = V3(0.06, 0, -0.10)
	elseif n == 2 then both(o, LOOSE) o.uR, o.uL = V3(0.95, -0.35, -0.05), V3(-0.95, -0.35, -0.05) o.turn, o.H = -0.25, V3(0.08, 0.24, 0.08)
	else both(o, CARRY) o.H = V3(-0.05, 0, 0.12) end
	o.look = nil
	o.quick = 5
end
Gestos.G = G

---------------------------------------------------------------------
-- Roles: what it does, one after the other. { gesture, how often, seconds at least, at most }
---------------------------------------------------------------------
local CALM = { { "charla", 5, 6, 14 }, { "quieto", 2.2, 3, 7 }, { "cruzado", 1.6, 5, 11, "empty" }, { "rie", 0.7, 1.8, 2.6 }, { "celular", 7, 6, 14, "Celular" }, { "ensena", 2, 4, 7, "Celular" }, { "bebe", 4, 2.2, 3.2, "Vaso" }, { "come", 5, 4, 8, "food" },
	{ "ala", 0.8, 1.6, 2.4, "hat" }, { "lejos", 0.9, 2.5, 4.5 }, { "senala", 0.9, 2.6, 4.2 }, { "estira", 0.3, 2.2, 3 }, { "nuca", 0.4, 1.6, 2.6 }, { "reloj", 0.3, 1.6, 2.2 }, { "barba", 0.5, 3, 6, "empty" }, { "ritmo", 1.5, 6, 12, "song" } }
local HOT = { { "graba", 9, 3, 7, "Celular" }, { "grita", 3, 1.6, 3.2 }, { "brinca", 2.6, 1.4, 3, "stands" }, { "aplaude", 2.2, 1.6, 3.2, "empty" }, { "apunta", 1.6, 1.2, 2.2 }, { "megafono", 1.2, 1.6, 2.8 }, { "ondea", 12, 2.5, 5, "cloth" }, { "nomanches", 0.5, 1.4, 2.2 } }
local WON = { { "aplaude", 4, 2.5, 4.5, "empty" }, { "brinca", 3, 2, 4, "stands" }, { "grita", 3, 2, 4 }, { "nomanches", 1.5, 1.8, 2.6 }, { "ondea", 12, 2.5, 5, "cloth" }, { "abraza", 2, 2, 4, "mate" }, { "graba", 4, 2, 4, "Celular" } }
local function always(name) return { { name, 1, 30, 60 } } end
Gestos.ROLES = {
	publico = { calm = CALM, hot = HOT, won = WON },
	barda = { calm = { { "apoyado", 7, 8, 18 }, { "charla", 3, 5, 10 }, { "bebe", 2, 2.2, 3.2, "Vaso" }, { "come", 3, 4, 8, "food" }, { "celular", 3, 6, 12, "Celular" }, { "senala", 1, 2.6, 4.2 } }, hot = HOT, won = WON },
	baila = { calm = { { "baila", 9, 9, 18, "song" }, { "charla", 2, 5, 9 }, { "bebe", 3, 2.2, 3.2, "Vaso" }, { "aplaude", 1, 2, 3, "empty" }, { "quieto", 1, 3, 5 } } },
	disco = { calm = always("baila") },
	mecanico = { calm = { { "llave", 5, 7, 14 }, { "revisa", 2, 3, 5 }, { "charla", 1.5, 5, 9 } } },
	cofre = { calm = { { "llave", 6, 9, 18 }, { "revisa", 1, 3, 5 } } },
	laptop = { calm = { { "teclea", 6, 8, 16 }, { "charla", 1, 4, 7 }, { "barba", 1, 3, 5 } } },
	llanta = { calm = always("llanta") },
	dj = { calm = always("mezcla") },
	locutor = { calm = always("narra") },
	juez = { calm = always("juez") },
	vende = { calm = always("vende") },
	foto = { calm = always("foto") },
	selfie = { calm = { { "selfie", 5, 6, 12 }, { "saluda", 0.5, 2, 3 } }, hot = always("selfie") },
	hombros = { calm = always("hombros") },
	ninohombros = { calm = always("encima") },
	tuba = { calm = always("tuba") }, trompeta = { calm = always("trompeta") }, clarinete = { calm = always("clarinete") }, tambora = { calm = always("tambora") }, tarola = { calm = always("tarola") }, canta = { calm = always("cantante") },
	chispa = { calm = always("chispa") }, cuadros = { calm = always("cuadros") }, bujias = { calm = always("bujias") },
	nacho = { calm = { { "atiende", 4, 8, 16 }, { "apunte", 3, 6, 10 }, { "ala", 1, 1.6, 2.4 } } },
	guardia = { calm = { { "quieto", 4, 5, 10 }, { "cruzado", 2, 6, 12, "empty" }, { "atras", 2, 6, 12 }, { "radio", 1.2, 3, 5 }, { "lejos", 1, 2, 4 } } },
	soldado = { calm = always("arma") },
	portero = { calm = { { "cruzado", 5, 8, 16 }, { "atras", 2, 6, 12 }, { "radio", 1, 3, 5 }, { "quieto", 1, 3, 6 } } },
	mostrador = { calm = { { "atiende", 4, 5, 9 }, { "limpia", 2.5, 5, 9 }, { "cruzado", 1, 4, 8 } } },
	mentor = { calm = { { "atiende", 5, 6, 12 }, { "barba", 1, 3, 5 }, { "cruzado", 1, 4, 8 } } },
	taller = { calm = { { "revisa", 2, 3, 5 }, { "atiende", 3, 5, 9 }, { "llave", 1.5, 5, 9 }, { "nuca", 0.6, 1.6, 2.6 }, { "limpia", 1, 4, 7 } } },
	cocina = { calm = { { "cocina", 5, 7, 14 }, { "limpia", 1, 4, 7 }, { "revisa", 1, 3, 4 } } },
	camina = { calm = always("pasea") },
	-- the plaza: who listens to the banda, reads the boards, shines shoes, plays dominoes, sells balloons, prays, gets her picture taken
	escucha = { calm = { { "ritmo", 6, 6, 14, "song" }, { "charla", 3, 5, 10 }, { "aplaude", 1.2, 2, 3.4, "empty" }, { "graba", 4, 4, 8, "Celular" }, { "celular", 3, 5, 10, "Celular" }, { "bebe", 3, 2.2, 3.2, "Vaso" }, { "come", 4, 4, 8, "food" },
		{ "quieto", 1.2, 3, 6 }, { "rie", 0.6, 1.8, 2.6 }, { "cruzado", 0.8, 5, 9, "empty" } }, hot = HOT, won = WON },
	mira = { calm = { { "mira", 6, 7, 14 }, { "charla", 2.5, 5, 9 }, { "celular", 3, 5, 9, "Celular" }, { "graba", 2, 3, 6, "Celular" }, { "quieto", 0.8, 2, 4 } }, hot = HOT, won = WON },
	bolero = { calm = { { "bolea", 6, 8, 16 }, { "charla", 1, 4, 7 } } },
	domino = { calm = { { "piensa", 3, 4, 9 }, { "ficha", 3, 2.4, 3.6 }, { "charla", 3, 4, 8 }, { "rie", 0.8, 1.8, 2.6 }, { "ala", 0.4, 1.6, 2.4, "hat" } }, hot = HOT, won = WON },
	globero = { calm = always("globos") },
	reza = { calm = always("reza") },
	posa = { calm = always("posa") },
	juega = { calm = { { "brinca", 2, 1.5, 3 }, { "corretea", 3, 3, 6 }, { "charla", 1, 3, 5 }, { "senala", 1, 2, 3 }, { "gira", 1, 1.6, 2.4 } }, hot = HOT, won = WON },
}
-- (a few that need one of the others)
function G.cantante(o, p, t, c) if c.song then G.canta(o, p, t, c) else rest(o, p) right2(o, CARRY, LOOSE, 0.4) end end
function G.atiende(o, p, t, c) if c.away < 16 then G.explica(o, p, t, c) else G.quieto(o, p, t, c) end end
local STICK = A(0.98, 4.56, -1.10, 0.9, -0.7, 0, -1, 0.1, 0)
function G.selfie(o, p, t, c)
	rest(o, p)
	right(o, STICK)
	o.fR = STICK[2] + V3(0.10 * sin(t * 0.7), 0.08 * sin(t * 1.1), 0)
	left2(o, WAVE, FIST, clamp(0.5 + 0.9 * drift(t * 2.4, p.b), 0, 1))
	o.look = nil
	o.H = V3(0.12, -0.34 + 0.08 * sin(t * 1.3), 0.07 * sin(t * 1.9))
	o.T = V3(0, 0.08 * sin(t * 0.7), 0.04 * sin(t * 1.9))
end
local KNEE = A(0.34, 3.72, -0.80, 1, -0.7, 0, 0, 0.8, 0.2)
function G.hombros(o, p, t, c) both(o, KNEE) o.look = c.lead or c.focus o.T += V3(0.03 * sin(t * 1.3), 0, 0) o.lift = 0.06 * hop(t, 1.6) * min(1, c.heat + c.near) end
function G.encima(o, p, t, c) -- a child on its father's shoulders
	local hot = min(1, c.heat + c.near)
	if hot > 0.1 then both2(o, FIST, UP2, pulse(t, 2)) else both2(o, TALK1, TALK2, 0.5 + 0.5 * drift(t, p.a)) end
	o.look = c.lead or p.gaze or c.focus
	o.T += V3(0, 0.10 * sin(t * 1.1), 0.05 * sin(t * 1.7))
	o.lift = 0.06 * hop(t, 1.6) * hot
	o.quick = 14
end
-- with legs: a walk. p.pace = studs per second
function G.camina(o, p, t, c)
	local pace = p.pace or 3.4
	local size = p.body.size
	local stride = 1.25 * size * (0.6 + 0.4 * min(1, pace / 3.4))         -- how far a foot is before and behind
	local way = (p.way_ or 0) / (4 * stride)                               -- whole steps
	for side = 1, -1, -2 do
		local k = (way + (side > 0 and 0 or 0.5)) % 1
		local z, y
		if k < 0.5 then z, y = -stride + 4 * stride * k, 0 else local s = (k - 0.5) * 2 z, y = stride - 2 * stride * s, 0.42 * sin(pi * s) end
		local v = V3(0, y * min(1, pace / 2), z * min(1, pace / 1.5)) / size
		if side > 0 then o.stepR = v else o.stepL = v end
	end
	local a = 2 * pi * way
	o.shift = V3(0.04 * sin(a), -0.05 + 0.05 * abs(cos(a)) - 0.03, 0)
	o.T = V3(-0.05, 0.10 * cos(a), 0)
	o.H += V3(0.03, -0.08 * cos(a), 0)
	if p.tray then both(o, Gestos.TRAY) else
		local s = cos(a)
		if not p.hold then right2(o, HANG, TALK1, 0.28 - 0.28 * s) o.uR += V3(0, 0, 0.28 * s) else right(o, CARRY) end
		left2(o, HANG, TALK1, 0.28 + 0.28 * s) o.uL += V3(0, 0, -0.28 * s)
	end
	o.quick = 26
end
function G.pasea(o, p, t, c)
	if c.goes ~= false then return G.camina(o, p, t, c) end
	if p.tray then return G.vende(o, p, t, c) end
	if p.hold == "Celular" then return G.celular(o, p, t, c) end
	return G.quieto(o, p, t, c)
end
function G.corretea(o, p, t, c) -- a child runs on the spot, arms like wings
	local a = t * 2 * pi * 2.1
	o.lift = 0.16 * abs(sin(a))
	o.turn = 0.9 * sin(t * 1.3 + p.a * 6)
	o.T = V3(-0.10, 0.12 * sin(a), 0.16 * sin(t * 1.3))
	both2(o, LOOSE, WAVE, 0.45)
	o.uR, o.uL = V3(0.95, -0.1, 0), V3(-0.95, -0.1, 0)
	o.fR, o.fL = V3(0.9, 0.05 + 0.2 * sin(a), 0), V3(-0.9, 0.05 - 0.2 * sin(a), 0)
	o.look = nil
	o.quick = 18
end
function G.gira(o, p, t, c) local k = min(1, t / 1.5) o.turn = 2 * pi * k * k * (3 - 2 * k) both(o, WAVE) o.lift = 0.10 * hop(t, 2) o.look = nil end

---------------------------------------------------------------------
-- One person
---------------------------------------------------------------------
-- a row of numbers that belongs to this one: the same people do the same on every phone, more or less
local function roll(p) p.seed = (p.seed * 16807) % 2147483647 return p.seed / 2147483647 end
Gestos.roll = roll
function Gestos.person(body, role, seed)
	local m = body.model
	local p = { body = body, role = Gestos.ROLES[role] and role or "publico", seed = floor(seed) % 2147483646 + 1, t = 0, long = 0, name = "quieto", next = 0, id = seed, pair = 0, mood = m and m:GetAttribute("Lugar") or nil }
	roll(p) roll(p)
	p.a, p.b = roll(p), roll(p)
	p.way = floor(roll(p) * 20)
	if m then
		p.sit, p.hold, p.hat = m:GetAttribute("Sentado") == true, m:GetAttribute("Trae"), m:GetAttribute("Sombrero") == true
		p.kid = body.size < 0.85
	end
	p.legs = body.legs
	return p
end
local function may(p, c, need)
	if not need then return true end
	if need == "empty" then return p.hold == nil end
	if need == "food" then return p.hold == "Elote" or p.hold == "Dogo" end
	if need == "cloth" then return p.hold == "Trapo" or p.hold == "Sombrero" end
	if need == "hat" then return p.hat and p.hold ~= "Sombrero" end
	if need == "mate" then return p.mate ~= nil end
	if need == "stands" then return not p.sit end
	if need == "song" then return c.song ~= nil end
	return p.hold == need
end
local function choose(p, c, list)
	local sum = 0
	for _, q in ipairs(list) do if may(p, c, q[5]) then sum += q[2] end end
	local r = roll(p) * sum
	for _, q in ipairs(list) do
		if may(p, c, q[5]) then
			r -= q[2]
			if r <= 0 then return q end
		end
	end
	return list[1]
end
-- how excited it is: the race right here counts more than the one somewhere else on the track
function Gestos.level(p, c) return clamp(c.heat * 0.6 + c.near * 0.9, 0, 1.15) end

local GREETS = { publico = true, escucha = true, domino = true, barda = true, juega = true, mostrador = true, guardia = true, taller = true, mentor = true, baila = true }
function Gestos.think(p, c)
	local R = Gestos.ROLES[p.role]
	local level = Gestos.level(p, c)
	local mode = R.won and c.heat > 0.85 and "won" or R.hot and level > 0.12 + 0.22 * p.b and "hot" or "calm"
	-- somebody they know from the screen stands right there
	local seen = c.away < 13 and mode == "calm"
	if seen and not p.seen and GREETS[p.role] and c.now - (p.greeted or -99) > 40 then
		p.greeted = c.now
		local r = roll(p)
		p.spot = nil
		if p.hold == "Celular" and r < 0.5 then p.name, p.long, p.spot = "graba", 4 + 4 * roll(p), c.me
		elseif p.role == "guardia" and not p.sit and r < 0.5 then p.name, p.long = "saludo", 1.8
		elseif r < 0.62 then p.name, p.long = "saluda", 1.8 + 1.2 * roll(p)
		else p.name, p.long = "quieto", 3 end
		p.t, p.mode, p.seen, p.gaze, p.next = 0, mode, true, c.me, c.now + p.long
		return
	end
	if c.away > 20 then p.seen = false end
	if p.t >= p.long or (mode ~= p.mode and p.t > 0.6) then
		local list = R[mode]
		-- (the first time somewhere in the middle: not everybody begins at once)
		local q = choose(p, c, list)
		if q[1] == p.name and #list > 1 then q = choose(p, c, list) end
		p.long = q[3] + (q[4] - q[3]) * roll(p)
		p.t = p.mode == nil and p.long * 0.8 * roll(p) or 0
		p.name, p.mode, p.spot = q[1], mode, nil
		if q[1] == "senala" and c.focus then p.spot = c.focus + V3((roll(p) - 0.5) * 80, 0, 0) end
	end
	-- where it looks while it has nothing better to look at
	if c.now >= p.next then
		p.next = c.now + 1.6 + 3.6 * roll(p)
		local r = roll(p)
		if c.away < 24 and r < 0.45 then p.gaze = c.me
		elseif p.mate and r < 0.6 then p.gaze = p.mate.body.eyes.Position
		elseif c.focus and r < 0.85 then p.gaze = c.focus + V3((roll(p) - 0.5) * 110, 0, 0)
		else
			local b = p.body.base
			p.gaze = b * V3((roll(p) - 0.5) * 50, 4 + 4 * roll(p), -24)
		end
	end
end

function Gestos.act(p, dt, c)
	p.t += dt
	local o = p.body.o
	local t = p.t
	-- everybody breathes and nobody stands quite still
	local s = c.now * 0.55 + p.a * 20
	o.T = V3(0.014 * sin(c.now * 1.7 + p.b * 9), 0.05 * sin(s * 0.7), 0.022 * sin(s))
	o.shift = p.sit and ZERO or V3(-0.045 * sin(s), 0, 0)
	o.H, o.lift, o.turn, o.stepR, o.stepL, o.quick = ZERO, 0, 0, ZERO, ZERO, p.mode == "calm" and 6.5 or 10
	o.look = p.gaze
	;(G[p.name] or G.quieto)(o, p, t, c)
	if p.sit then o.lift = min(o.lift, 0.08) end
end

return Gestos
