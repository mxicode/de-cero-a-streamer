--[[
  DE CERO A STREAMER - Horse: how the horse moves (client)

    local horse = Horse.new(model, rig)      nil for everything that is not a horse (or while parts of it are still missing)
    horse:pose(dt, how)                      every frame before physics, right after rig:pose
      how = { speed = studs/s along the horse (- = backwards), steer = radians to the right, vy = how fast it goes up,
              front, hind = height of the ground under the front and back wheel (chassis space), nil = nothing there,
              side = how much that ground goes up to the right (studs per stud), hand = 0..1 (RAYAR: slides on its hind legs),
              rear = true (up on its hind legs), nitro = 0..1, ridden = somebody sits on it }
    horse:ground(i, rise)                    `front` or `hind` for wheel i, from where Rig puts that wheel
    horse:rider(how)                         what Rider needs to know to sit on it (more of `how` for Rider can be given)
    horse.base                               where the back is now (chassis space): the rider moves with it
    horse.landed                             the hooves that came down in this frame: { { front, side, at (chassis space),
                                             ago = seconds since it touched the ground, force = 0..1.4 }, ... }
    horse.steps                              all four: { front, side, at, down = on the ground, p }, the hind ones first
    horse.breath                             it breathes out in this frame (galloping it does that once per stride), or nil
    horse.gait                               1 paso, 2 trote, 3 galope (medio galope), 4 carrera (galope tendido): Horse.Names

  A horse has no wheels: the simulation drives it like the motorcycle, on two invisible ones, and this puts a horse on top.
  Nothing is recorded. For every hoof it knows when it comes down, how long it stays there and how far it carries the
  body, so the hooves stay where they step at any speed. From the hoof up it works out fetlock, hock, knee, stifle and
  shoulder. The order in which the hooves come down is the real one of each gait.

  The model (map-edits/017_horse) brings one joint per bone in the folder Huesos; the joint's C0 is where the bone turns.
  Everything in chassis space: +X right, +Y up, -Z forward. D = right side, I = left side.
]]

local Horse = {}
Horse.__index = Horse

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local abs, min, max, clamp, sin, cos, sqrt, atan, atan2, exp, floor = math.abs, math.min, math.max, math.clamp, math.sin, math.cos, math.sqrt, math.atan, math.atan2, math.exp, math.floor
local PI, TURN = math.pi, 2 * math.pi

Horse.FolderName = "Huesos"
local GROUND = -1.35                      -- the ground under a horse standing still
local AXLE = 2.1                          -- the two invisible wheels stand this far in front of and behind the chassis
local TOE_F, TOE_H = V3(0, -0.68, -0.54), V3(0, -0.70, -0.52)   -- from the fetlock to the tip of the hoof

local function toward(a, b, k) return a + (b - a) * k end
local function tilt(x) return math.asin(clamp(x, -1, 1)) end
local function smooth(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------------
-- The gaits. to = up to this speed; duty = how much of a stride each hoof stays on the ground; sweep = how far it carries the
-- body in that time (studs, slowest and fastest); feet = when each one comes down (left hind, right hind, left front, right
-- front), as a part of the stride; lift = how high the hooves go (front, hind); reach = where the middle of the step is
-- (front, hind); drop = the body runs lower; bob = it goes up and down `beats` times per stride, highest at `high`;
-- rock = nose up and down once per stride, highest at `nose`; neck = how far it stretches forward; nod = and moves with the stride
---------------------------------------------------------------------
local GAITS = {
	{ to = 7, duty = 0.62, sweep = { 1.8, 2.5 }, feet = { 0, 0.5, 0.25, 0.75 }, lift = { 0.42, 0.28 }, fold = { 0.75, 0.45 }, reach = { 0.10, -0.20 }, drop = 0.07, bob = 0.03, beats = 2, high = 0.10, rock = 0.012, nose = 0.30, neck = 0.10, nod = 0.055 },
	{ to = 17, duty = 0.42, sweep = { 2.2, 2.8 }, feet = { 0, 0.5, 0.5, 1 }, lift = { 0.95, 0.60 }, fold = { 1.15, 0.70 }, reach = { 0.05, -0.22 }, drop = 0.11, bob = 0.12, beats = 2, high = 0.46, rock = 0.006, nose = 0, neck = 0.06, nod = 0.015 },
	{ to = 31, duty = 0.32, sweep = { 2.7, 3.2 }, feet = { 0, 0.30, 0.30, 0.57 }, lift = { 1.10, 0.80 }, fold = { 1.25, 0.90 }, reach = { 0.05, -0.36 }, drop = 0.19, bob = 0.13, beats = 1, high = 0.94, rock = 0.070, nose = 0.10, neck = 0.15, nod = 0.085 },
	{ to = 1e9, duty = 0.22, sweep = { 3.3, 3.6 }, feet = { 0, 0.18, 0.34, 0.55 }, lift = { 1.35, 1.00 }, fold = { 1.35, 1.10 }, reach = { 0.02, -0.46 }, drop = 0.29, bob = 0.12, beats = 1, high = 0.92, rock = 0.055, nose = 0.17, neck = 0.34, nod = 0.110 },
}
Horse.Names = { "PASO", "TROTE", "GALOPE", "CARRERA" }
local OTHER = { 2, 1, 4, 3 }          -- the same foot on the other side
local FASTEST = 3.1                   -- strides per second
local SLOWEST = 0.8

-- a stride at this speed: how far each hoof carries the body, and strides per second
local function tempo(gait, v)
	local a = GAITS[floor(gait)]
	local b = GAITS[min(4, floor(gait) + 1)]
	local k = gait - floor(gait)
	local function of(g, from)
		local t = clamp((v - from) / (min(g.to, 62) - from), 0, 1)
		return g.sweep[1] + (g.sweep[2] - g.sweep[1]) * t
	end
	local i = floor(gait)
	local s1 = of(a, i > 1 and GAITS[i - 1].to or 2)
	local s2 = of(b, a.to < 1e8 and a.to or 31)
	local duty, want = toward(a.duty, b.duty, k), toward(s1, s2, k)
	local rate = clamp(v * duty / want, SLOWEST, FASTEST)
	return duty, min(v * duty / rate, want * 1.12), rate
end
Horse.tempo = tempo

-- one step. p = 0..1 since the hoof came down. Returns how far behind the middle of the step the toe is, how high (0..1),
-- and how far the hoof is bent back
local function step(p, duty, fold)
	if p < duty then
		local u = p / duty
		return u - 0.5, 0, 0.5 * smooth(0.70, 1, u), true
	end
	local u = (p - duty) / (1 - duty)
	local m = min((1 - duty) / duty, 1.1)          -- it leaves and arrives moving with the ground
	local u2, u3 = u * u, u * u * u
	local z = (2 * u3 - 3 * u2 + 1) * 0.5 + (u3 - 2 * u2 + u) * m - (3 * u2 - 2 * u3) * 0.5 + (u3 - u2) * m
	local bend = 0.5 * (1 - u) ^ 2 + fold * sin(PI * min(1, u * 1.1)) - 0.16 * smooth(0.72, 0.92, u) * (1 - smooth(0.92, 1, u))
	return z, sin(PI * u ^ 0.82), bend, false
end

---------------------------------------------------------------------
-- Bones
---------------------------------------------------------------------
-- the smallest turn that takes direction a to direction b
local function turn(a, b)
	local axis = a:Cross(b)
	local m = axis.Magnitude
	if m < 1e-5 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis / m, atan2(m, a:Dot(b)))
end

-- two bones that have to reach from a to b: where is the joint between them? It bends forward
local function middle(a, b, la, lb)
	local d = b - a
	local len = max(d.Magnitude, 1e-3)
	local dir = d / len
	local reach = clamp(len, abs(la - lb) + 0.02, (la + lb) * 0.9995)
	local along = (la * la - lb * lb + reach * reach) / (2 * reach)
	local side = V3(0, 0, -1) + dir * dir.Z
	side = side.Magnitude > 1e-3 and side.Unit or V3(0, 1, 0)
	return a + dir * along + side * sqrt(max(0, la * la - along * along))
end

-- a front leg, from where its toe is. The shoulder blade is not on a joint: it glides over the ribs
local function foreleg(out, bone, side, T, toe, R, fold)
	local S0, E0, K0, F0 = bone["shoulder" .. side], bone["forearm" .. side], bone["cannon" .. side], bone["hoof" .. side]
	local F = toe - R:VectorToWorldSpace(TOE_F)
	local dz = T:PointToObjectSpace(F).Z - F0.Z
	local swing = ANG(clamp(-dz * 0.13, -0.24, 0.30) + fold * 0.16, 0, 0)
	local shoulder = T * CF(S0) * swing
	local E = shoulder * (E0 - S0)
	local la, lb = (K0 - E0).Magnitude, (F0 - K0).Magnitude
	local d = F - E
	local far = d.Magnitude - (la + lb) * 0.9995
	if far > 0 then
		local dir = d.Unit
		local give = dir * min(far, 0.42)
		shoulder, E = shoulder + give, E + give
		if far > 0.42 then F = E + dir * ((la + lb) * 0.9995) end
	elseif d.Magnitude < abs(la - lb) + 0.4 then
		F = E + d.Unit * (abs(la - lb) + 0.4)              -- folded as far as it goes
	end
	local K = middle(E, F, la, lb)
	out["shoulder" .. side] = shoulder
	out["forearm" .. side] = CF(E) * turn(K0 - E0, K - E)
	out["cannon" .. side] = CF(K) * turn(F0 - K0, F - K)
	out["hoof" .. side] = CF(F) * R
	return far
end

-- a hind leg. Its tendons bend stifle and hock together: thigh and cannon always stay parallel to how they stand
local function hindleg(out, bone, side, T, toe, R)
	local P0, T0, C0, G0 = bone["thigh" .. side], bone["gaskin" .. side], bone["hcannon" .. side], bone["hhoof" .. side]
	local G = toe - R:VectorToWorldSpace(TOE_H)
	local P = T * P0
	local both, shin = (T0 - P0) + (G0 - C0), C0 - T0
	local la, lb = both.Magnitude, shin.Magnitude
	local d = G - P
	local far = d.Magnitude - (la + lb) * 0.985
	if far > 0 then
		local dir = d.Unit
		P += dir * min(far, 0.30)
		if far > 0.30 then G = P + dir * ((la + lb) * 0.985) end
	elseif d.Magnitude < abs(la - lb) + 0.4 then
		G = P + d.Unit * (abs(la - lb) + 0.4)
	end
	local v = middle(P, G, la, lb)
	local thigh = turn(both, v - P)
	local stifle, hock = P + thigh * (T0 - P0), G + thigh * (C0 - G0)
	out["thigh" .. side] = CF(P) * thigh
	out["gaskin" .. side] = CF(stifle) * turn(shin, hock - stifle)
	out["hcannon" .. side] = CF(hock) * thigh
	out["hhoof" .. side] = CF(G) * R
	return far
end

---------------------------------------------------------------------
-- What the horse is doing, smoothed
---------------------------------------------------------------------
function Horse.state()
	return {
		time = 0, phase = 0, gait = 1, kind = 1, bow = 0, lead = 1, leading = 1, asked = 0, speed = 0, amount = 0,
		offF = 0, offH = 0, vy = 0, front = GROUND, hind = GROUND, side = 0,
		slide = 0, rear = 0, steer = 0, look = 0, nitro = 0, sway = 0, still = 0, ridden = 0, blow = 0, landed = {}, was = {},
	}
end

function Horse.follow(s, dt, how)
	local function go(name, to, rate) s[name] = toward(s[name], to, 1 - exp(-rate * dt)) end
	s.time += dt
	local v = abs(how.speed or 0)
	go("speed", v, 14)
	go("offF", how.front and 0 or 1, how.front and 22 or 11)
	go("offH", how.hind and 0 or 1, how.hind and 22 or 11)
	go("vy", how.vy or 0, 10)
	if how.front then go("front", how.front, 40) end
	if how.hind then go("hind", how.hind, 40) end
	go("side", clamp(how.side or 0, -0.8, 0.8), 14)
	local slide = v > 3 and clamp(how.hand or 0, 0, 1) or 0
	go("slide", slide, slide > s.slide and 9 or 6)
	go("rear", how.rear and 1 or 0, how.rear and 5.5 or 5)
	go("steer", how.steer or 0, 9)
	go("look", clamp((how.steer or 0) * 1.1, -0.45, 0.45), 6)
	go("nitro", how.nitro or 0, 5)
	go("ridden", how.ridden and 1 or 0, 3)
	go("blow", v, 3)
	s.still = v < 0.7 and s.still + dt or 0

	-- which gait: it changes a little later on the way up than on the way down
	local kind = s.kind
	while kind < 4 and v > GAITS[kind].to + 0.8 do kind += 1 end
	while kind > 1 and v < GAITS[kind - 1].to - 0.8 do kind -= 1 end
	s.kind = kind
	s.gait += clamp(kind - s.gait, -dt * 3.2, dt * 3.2)

	-- the leading front leg is the inside one of the turn. Walking and trotting both sides do the same, so it can simply
	-- count from the other side; galloping it changes in the air
	s.asked = abs(s.steer) > 0.06 and s.asked + dt or 0
	local leading = s.steer > 0 and 1 or 0
	if s.asked > 0.35 and leading ~= s.leading then
		s.leading = leading
		if s.gait <= 2 then
			s.lead = leading
			s.phase = (s.phase + 0.5) % 1
		end
	end
	if s.gait > 2 then s.lead += clamp(s.leading - s.lead, -dt * 2.6, dt * 2.6) elseif s.lead ~= s.leading then s.lead = s.leading end

	local duty, sweep, rate = tempo(s.gait, s.speed)
	s.duty, s.sweep, s.rate = duty, sweep, rate
	s.amount = smooth(0, 2.4, s.speed)                       -- standing: every hoof is under its shoulder
	local flying = min(s.offF, s.offH)
	local moving = v > 0.25 and rate * (1 - 0.55 * flying) * (1 - 0.35 * s.slide) or 0
	-- in a race the legs keep the beat of ARRE (`tact` = where they should be now)
	if how.tact and moving > 2.7 then moving *= 1 + clamp(((how.tact - s.phase + 0.5) % 1 - 0.5) * 2.5, -0.3, 0.3) end
	s.back = (how.speed or 0) < 0
	s.phase = (s.phase + dt * moving * (s.back and -1 or 1)) % 1
	return s
end

---------------------------------------------------------------------
-- The whole pose. bone = { [name] = where it turns when standing still }, s = Horse.follow. Returns where each bone goes
-- (chassis space); `out.steps` = the four toes and whether they stand on the ground
---------------------------------------------------------------------
local FEET = { { "I", false }, { "D", false }, { "I", true }, { "D", true } }       -- left hind, right hind, left front, right front

function Horse.solve(bone, s)
	local out, steps = {}, {}
	local time, phase = s.time, s.phase
	local i = floor(s.gait)
	local a, b, k = GAITS[i], GAITS[min(4, i + 1)], s.gait - i
	local amount = s.amount
	local wave = TURN * phase
	local function row(name) return toward(a[name], b[name], k) end
	local function pair(name, n) return toward(a[name][n], b[name][n], k) end
	local function beat(g) return g.bob * cos(g.beats * (wave - TURN * g.high)) end
	local function rock(g) return g.rock * cos(wave - TURN * g.nose) end
	local flying = min(s.offF, s.offH)
	local ground = amount * (1 - flying) * (1 - s.slide) * (1 - s.rear)       -- how much of the gait there is
	local rear, slide = s.rear, s.slide
	local fall = clamp(-s.vy / 15, -1, 1)                                     -- -1 just jumped, 0 at the top, 1 coming down

	-- the ground under it
	local slope = (s.hind - s.front) / (2 * AXLE)                             -- + = goes down towards the front
	local function floorAt(x, z) return (s.front + s.hind) / 2 + slope * z + s.side * x end
	local lie = ANG(-atan(slope), 0, 0) * ANG(0, 0, atan(s.side))

	-- the body
	local y = -(row("drop") * amount) * (1 - flying) + toward(beat(a), beat(b), k) * ground - 0.10 * slide
	local pitch = toward(rock(a), rock(b), k) * ground
	local breath = 0.012 * sin(time * 1.7) * (1 - amount)
	-- where the ground falls away under one end, that end goes down with it: the legs only reach so far
	local lowF, lowH = min(0, s.front - GROUND) * 1.3 * (1 - s.offF), min(0, s.hind - GROUND) * 1.3 * (1 - s.offH)
	y += (lowF + lowH) / 2
	pitch += atan((lowF - lowH) / (2 * AXLE))
	local middleOf = bone.trunk
	local T = CF(middleOf + V3(0, y + breath, 0)) * ANG(pitch, 0, 0.010 * sin(wave) * ground) * CF(-middleOf)
	if slide > 0.001 then                                                     -- sits down on its hind legs
		local at = bone.neck
		T = CF(at) * ANG(0.17 * slide, 0, 0) * CF(-at) * T
	end
	if rear > 0.001 then                                                      -- stands up on them
		local hip = V3(0, bone.thighD.Y, bone.thighD.Z)
		T = CF(hip + V3(0, -0.38, -0.22) * rear) * ANG((0.80 + 0.05 * sin(time * 5)) * rear, 0, 0) * CF(-hip) * T
	end
	out.trunk = T * CF(middleOf)
	out.base = T

	-- the legs
	local lead = s.lead
	for n = 1, 4 do
		local side, front = FEET[n][1], FEET[n][2]
		local m = OTHER[n]
		local when = toward(toward(a.feet[m], a.feet[n], lead), toward(b.feet[m], b.feet[n], lead), k)
		local p = (phase - when) % 1
		local which = front and 1 or 2
		local fold = pair("fold", which)
		local z, h, bend, down = step(p, s.duty, fold)
		local fetlock = bone[(front and "hoof" or "hhoof") .. side]
		local toe0 = fetlock + (front and TOE_F or TOE_H)
		local reach = pair("reach", which)
		local moving = amount * (1 - slide * (front and 0.45 or 1)) * (1 - rear)
		local at = V3(toe0.X, 0, toe0.Z + (reach + z * s.sweep / max(amount, 0.05)) * moving)
		local high = h * pair("lift", which) * moving
		bend *= moving
		if not front then at += V3(0, 0, -1.15 * slide - 0.80 * rear) end
		at = V3(at.X, floorAt(at.X, at.Z) + high, at.Z)
		local R = lie * ANG(-bend, 0, 0)

		-- in the air: folded on the way up, reaching for the ground on the way down
		local off = front and s.offF or s.offH
		if off > 0.001 then
			local up, land = max(0, -fall), max(0, fall)
			local late = 0.12 * (n % 2 == 1 and 1 or -1)
			local to, bent
			if front then
				to = toe0 + V3(0, 1.75 + 0.15 * up - 1.55 * land + late, 0.10 - 0.25 * up - 1.05 * land + late)
				bent = 1.35 - 1.35 * land
			else
				to = toe0 + V3(0, 1.15 - 0.75 * up - 0.35 * land + late, 0.55 + 0.75 * up - 0.75 * land - late)
				bent = 0.90 - 0.10 * up - 0.55 * land
			end
			at = at:Lerp(T * to, off)
			R = R:Lerp(T.Rotation * ANG(-bent, 0, 0), off)
			down = down and off < 0.4
		end
		-- up on its hind legs: the front ones paw at the air
		if front and rear > 0.001 then
			local paw = sin(time * 7 + (side == "D" and 0 or 2.1))
			local to = toe0 + V3(0, 1.55 + 0.32 * paw, -0.35 - 0.30 * paw)
			at = at:Lerp(T * to, smooth(0, 0.7, rear))
			R = R:Lerp(T.Rotation * ANG(-1.25 + 0.35 * paw, 0, 0), smooth(0, 0.7, rear))
			down = false
		end
		if front then foreleg(out, bone, side, T, at, R, h * moving * (fold / 1.35)) else hindleg(out, bone, side, T, at, R) end
		steps[n] = { front = front, side = side, at = at, down = down and (moving < 0.05 or p < s.duty), p = p }
	end
	out.steps = steps

	-- neck and head: stretch with the speed, nod against the stride, look into the turn
	local rest = (1 - s.ridden) * smooth(2, 5, s.still)                        -- nobody on it: it relaxes
	local idle = 1 - amount
	local nod = toward(a.nod * cos(a.beats == 2 and 2 * wave or wave - TURN * a.nose), b.nod * cos(b.beats == 2 and 2 * wave or wave - TURN * b.nose), k) * ground
	local bow = -row("neck") * amount - nod - pitch * 0.5 - 0.42 * rest + 0.025 * sin(time * 0.9) * idle + 0.14 * slide - 0.30 * rear - 0.10 * s.nitro * amount
	bow += flying * (0.05 - 0.28 * (1 - abs(fall)))
	local curious = idle * (0.16 * sin(time * 0.37) * sin(time * 0.23 + 1) * (1 - s.ridden * 0.6))
	local neck = T * CF(bone.neck) * ANG(0, -s.look * 0.75 + curious, 0) * ANG(bow, 0, 0)
	out.neck, s.bow = neck, bow
	local chin = row("neck") * 0.45 * amount + nod * 0.7 + 0.16 * rest - 0.12 * slide - 0.22 * rear + 0.03 * sin(time * 0.9 + 1) * idle
	local head = neck * CF(bone.head - bone.neck) * ANG(0, -s.look * 0.45 + curious * 0.8, 0) * ANG(chin, 0, 0)
	out.head = head
	local laid = smooth(26, 50, s.speed) * 0.50 + 0.25 * s.nitro + 0.2 * rear
	for n, side in ipairs({ "D", "I" }) do
		local q = n == 1 and 1 or -1
		local flick = idle * 0.5 * max(0, sin(time * 1.3 + n * 2.4)) ^ 24
		out["ear" .. side] = head * CF(bone["ear" .. side] - bone.head) * ANG(laid + 0.05 * sin(time * 2 + n), q * (0.12 * rest + flick), -q * (laid * 0.25 + flick * 0.4))
	end

	-- mane and tail: the wind of its own speed, and every step
	local wind = smooth(6, 46, s.blow)
	local shake = 0.5 + 0.5 * wind
	for n = 1, 5 do
		local w = sin(wave * a.beats - n * 0.75) * (0.10 + 0.10 * wind) * ground + sin(time * (5 + 7 * wind) - n * 0.9) * (0.015 + 0.10 * wind)
		local at = bone["mane" .. n]
		if at then out["mane" .. n] = neck * CF(at - bone.neck) * ANG(-0.30 * wind - w * 0.5, 0, 0.05 + 0.34 * wind + w * shake + flying * 0.25 + rear * 0.12) end
	end
	if bone.forelock then
		local w = sin(wave * a.beats + 0.6) * 0.06 * ground + sin(time * 9) * 0.05 * wind
		out.forelock = head * CF(bone.forelock - bone.head) * ANG(0.16 * wind + w, 0, w * 0.6)
	end
	local lift = 0.10 * amount + 0.62 * wind + 0.30 * flying + 0.12 * s.nitro
	local swish = idle * 0.34 * sin(time * 1.9) * max(0, sin(time * 0.31)) ^ 2
	local level = -tilt(T.LookVector.Y) * 0.75
	local last, from = T, bone.trunk
	for n = 1, 4 do
		local at = bone["tail" .. n]
		if not at then break end
		local share = ({ 0.62, 0.34, 0.16, 0.06 })[n]
		local w = sin(wave * a.beats - n * 0.8) * (0.05 + 0.05 * n) * ground * 0.8 + sin(time * 8 - n) * 0.03 * wind * n
		last = last * CF(n == 1 and at or at - from) * ANG((n == 1 and level or 0) - lift * share - w, 0, (s.look * 0.45 + swish) * (0.4 + 0.25 * n) + 0.05 * sin(time * 1.3 - n) )
		from = at
		out["tail" .. n] = last
	end
	for n, side in ipairs({ "D", "I" }) do
		local at = bone["stirrup" .. side]
		if at then
			local w = (1 - s.ridden) * (sin(wave * a.beats + n) * 0.16 * ground + 0.02 * sin(time * 1.4 + n))
			out["stirrup" .. side] = T * CF(at) * ANG(w - (1 - s.ridden) * pitch, 0, 0)
		end
	end
	return out
end

---------------------------------------------------------------------
-- The horse in the game
---------------------------------------------------------------------
local HARD = { 0.35, 0.62, 0.85, 1 }        -- how hard the hooves come down, by gait
local BREATH = 0.62                         -- galloping, it breathes out while the front legs carry it (part of the stride)

function Horse.new(model, rig)
	local folder = model:FindFirstChild(Horse.FolderName)
	local expected = folder and folder:GetAttribute("Joints")
	if not (expected and rig) then return nil end
	local motors, inverse, bone, n = {}, {}, {}, 0
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Motor6D") and m.Part1 then
			motors[m.Name], bone[m.Name], inverse[m.Name] = m, m.C0.Position, m.C0:Inverse()
			n += 1
		end
	end
	if n < expected then return nil end
	local self = setmetatable({ model = model, rig = rig, folder = folder, motors = motors, inverse = inverse, bone = bone, s = Horse.state(), landed = {}, gait = 1, base = CFrame.identity, hold = CFrame.identity }, Horse)
	-- the reins: `out` = where the hand's end is when nobody holds it (chassis space, horse standing still)
	local back = motors.trunk
	self.reins = {}
	for _, side in ipairs({ "D", "I" }) do
		local a = back.Part1:FindFirstChild("Mano" .. side)
		if a then
			local rest = back.C0 * back.C1:Inverse()
			table.insert(self.reins, { at = a, into = rest:Inverse(), out = rest * a.CFrame, k = side == "D" and 1 or -1 })
		end
	end
	self.hand = model:GetAttribute("RiderHand")
	return self
end

function Horse:alive()
	return self.folder.Parent ~= nil and self.motors.trunk.Part1 ~= nil
end

function Horse:ground(i, rise)
	local w = self.rig.wheels[i]
	return w.center.Y + rise - w.radius
end

-- where the hands are, compared to where they are on a horse standing still: they go with its mouth, pull to the side they
-- want to go, and up and back to stop it
function Horse.hands(s)
	return CF(s.look * 0.42, 0.04 * s.amount + 0.24 * s.slide + 0.10 * s.rear, 0.55 * clamp(s.bow, -0.6, 0.3) + 0.30 * s.slide)
end

function Horse:pose(dt, how)
	local s = self.s
	local before = s.phase
	Horse.follow(s, dt, how)
	local pose = Horse.solve(self.bone, s)
	for name, m in pairs(self.motors) do
		local at = pose[name]
		if at then m.Transform = self.inverse[name] * at end
	end
	self.base, self.gait, self.steps = pose.base, floor(s.gait + 0.5), pose.steps
	self.hold = Horse.hands(s)
	for _, r in ipairs(self.reins) do
		local to = r.out.Position
		if self.hand and s.ridden > 0.001 then to = to:Lerp(self.hold * (self.hand * V3(r.k, 1, 1)), s.ridden) end
		r.at.CFrame = r.into * (r.out.Rotation + to)
	end
	Horse.beat(s, pose, before, self.landed)
	self.breath = s.breath
end

-- which hooves came down in this frame, and when exactly: 30 pictures a second are too few for the beat of a gallop
function Horse.beat(s, pose, before, landed)
	table.clear(landed)
	local flying = min(s.offF, s.offH)
	for n, st in ipairs(pose.steps) do
		if st.down and s.was[n] == false then
			local ago = 0
			if flying < 0.05 and s.rate then ago = clamp((s.back and s.duty - st.p or st.p) / s.rate, 0, 0.2) end
			local hard = toward(HARD[floor(s.gait)], HARD[min(4, floor(s.gait) + 1)], s.gait - floor(s.gait))
			landed[#landed + 1] = { front = st.front, side = st.side, at = st.at, ago = ago, force = max(hard, clamp(-s.vy / 16, 0, 1.4)) }
		end
		s.was[n] = st.down
	end
	s.breath = nil
	if s.gait > 2.6 and s.speed > 12 and flying < 0.3 and (s.phase - BREATH) % 1 < (before - BREATH) % 1 then s.breath = true end
end

function Horse:rider(how)
	local s = self.s
	local g = s.gait
	how = how or {}
	how.base, how.hold = self.base, self.hold
	how.steer, how.speed = s.steer, s.speed
	-- walking and trotting upright in the saddle; galloping up in the stirrups and leaning forward; pulling the reins, back
	how.gas = smooth(2.4, 4, g) * 0.8 + 0.5 * s.nitro
	how.brake = s.slide * 1.1
	how.up = max(how.up or 0, 0.42 * smooth(2.8, 4, g) + 0.15 * s.nitro, 0.35 * s.rear)
	how.back = max(how.back or 0, 0)
	how.lift = (g < 2.5 and 0.16 * smooth(1.3, 2, g) or 0.13) * s.amount * cos(TURN * (s.phase - 0.2)) * (1 - s.slide) * (1 - min(s.offF, s.offH))
	if s.rear > 0.02 then how.fold = s.rear end -- stays over its neck when it stands up
	how.nod = (how.nod or 0) - tilt(self.base.LookVector.Y) * 0.8 -- and the head stays level, whatever the back does
	return how
end

return Horse
