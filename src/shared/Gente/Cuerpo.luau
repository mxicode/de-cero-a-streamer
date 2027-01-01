--[[
  DE CERO A STREAMER - Cuerpo: the body of somebody who stands around in the game (client)
  Everybody is put together from pieces with joints (map-edits/020_people_move): chest, head, upper arms, forearms, and for whoever
  walks or dances also thighs, shins and feet. They move through these few numbers:

    local body = Cuerpo.new(model)         nil while parts of it are still missing
    local o = body.o                       what it should look like now (Gestos writes it, in every step):
        o.T, o.H      chest and head, Vector3(pitch, yaw, roll) in radians; minus pitch = bends forward, looks down
        o.look        a place in the world it looks at (on top of o.H), or nil
        o.uR, o.fR, o.tR, o.uL, o.fL, o.tL      where the upper arm and the forearm go and where the thumb is, seen from its chest
        o.lift, o.shift, o.turn                 off the ground; hips moved to (Vector3); turned around (radians, + = to its left)
        o.stepR, o.stepL                        each foot, moved from where it stands (Vector3; only with thighs)
        o.quick       how fast the joints follow: 6 = lazy, 9 = normal, 18 = claps
    body:step(dt)                          moves the joints towards that
    body:write(parts, cframes, hat)        adds all its parts for Workspace:BulkMoveTo. hat = a CFrame for a hat in the air, or nil
    body.base                              where it stands (feet); may be changed: somebody who walks

  The pivot of every piece (PivotOffset) is its joint. Nothing of this costs anything on the server: nobody but this phone sees it.
]]
local Cuerpo = {}
Cuerpo.__index = Cuerpo

local V3, CF = Vector3.new, CFrame.new
local clamp, exp, sqrt, max, min, abs, atan2, asin = math.clamp, math.exp, math.sqrt, math.max, math.min, math.abs, math.atan2, math.asin

-- somebody who stands at 0 and looks to -z (the same numbers as in kit.py)
local WAIST, NECK, SHOULDER = V3(0, 2.62, 0.02), V3(0, 1.60, 0.01), V3(0.70, 1.30, 0.02) -- neck and shoulders seen from the waist
local HIP, ANKLE = V3(0.29, -0.12, 0), V3(0.38, 0.34, 0.04)
local UPPER, FORE, THIGH, SHIN = 0.82, 0.84, 1.14, 1.02
Cuerpo.WAIST, Cuerpo.NECK, Cuerpo.SHOULDER, Cuerpo.UPPER, Cuerpo.FORE = WAIST, NECK, SHOULDER, UPPER, FORE
local SLIM = { H = 1, M = 0.86, G = 1.12 }

-- which joint a piece belongs to
local JOINT = {
	Camisa = "chest", Chaleco = "chest", Cosa = "chest", Cabeza = "head", Gorro = "hat", Pantalon = "ground", Botas = "ground", CosaS = "ground", Cadera = "hips",
	MangaD = "upR", MangaI = "upL", PunoD = "foreR", PunoI = "foreL", ManoD = "foreR", ManoI = "foreL", CosaD = "foreR", CosaI = "foreL",
	Piso = "ground", MusloD = "thighR", MusloI = "thighL", EspinillaD = "shinR", EspinillaI = "shinL", BotaD = "footR", BotaI = "footL",
}
local function rest()
	local down, fore, thumb = V3(0.2, -0.97, 0.07), V3(0.05, -0.97, -0.24), V3(0, 0, -1)
	local m = V3(-1, 1, 1)
	return {
		T = Vector3.zero, H = Vector3.zero, uR = down, fR = fore, tR = thumb, uL = down * m, fL = fore * m, tL = thumb,
		lift = 0, shift = Vector3.zero, turn = 0, stepR = Vector3.zero, stepL = Vector3.zero, quick = 9,
	}
end
Cuerpo.rest = rest
local KEYS = { "T", "H", "uR", "fR", "tR", "uL", "fL", "tL", "shift", "stepR", "stepL" }

-- a limb from `at` that goes along d with its front (-z) turned to `thumb`
local function limb(at, d, thumb)
	local y = -d.Unit
	local z = y * thumb:Dot(y) - thumb
	local l = z.Magnitude
	if l < 1e-3 then z = y:Cross(V3(1, 0, 0)) l = z.Magnitude end
	z = z / l
	return CFrame.fromMatrix(at, y:Cross(z), y, z)
end
Cuerpo.limb = limb

local function parts(model)
	local list = {}
	for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then table.insert(list, p) end end
	return list
end

-- base = where it stood when it was seen for the first time (only needed if it was moved already)
function Cuerpo.new(model, base)
	local list = parts(model)
	local wanted = model:GetAttribute("Piezas")
	if not wanted or #list < wanted then return nil end
	local self = setmetatable({ model = model, list = list, size = model:GetAttribute("Talla") or 1, by = {}, o = rest(), v = {}, turn = 0, tv = 0, lift = 0 }, Cuerpo)
	local by = self.by
	local function add(joint, p, off)
		local l = by[joint]
		if not l then
			l = {}
			by[joint] = l
		end
		table.insert(l, { p, off })
	end
	self.slim = SLIM[model:GetAttribute("Cuerpo") or "H"] or 1
	for _, p in ipairs(list) do add(JOINT[p.Name] or "ground", p, p.PivotOffset:Inverse()) end
	if not base then
		-- what stands on the ground has its joint where the feet are
		local p = model:FindFirstChild("Piso") or model:FindFirstChild("Botas") or model:FindFirstChild("Pantalon")
		if not p then return nil end
		base = p.CFrame * p.PivotOffset
	end
	self.base = base
	self.legs = by.thighR ~= nil
	for _, k in ipairs(KEYS) do
		self[k] = self.o[k]
		self.v[k] = Vector3.zero
	end
	-- lengths of this one
	local s = self.size
	self.waist, self.neck = WAIST * s, NECK * s
	self.shoulder = V3(SHOULDER.X * self.slim, SHOULDER.Y, SHOULDER.Z) * s
	self.upper, self.fore, self.thigh, self.shin = UPPER * s, FORE * s, THIGH * s, SHIN * s
	self.hip, self.ankle = HIP * s, ANKLE * s
	self.eyes = self.base * CF(self.waist + self.neck)
	self.dirty = true
	return self
end
-- is it still the same one, with everything that belongs to it? (parts come and go with the distance)
function Cuerpo:whole()
	for _, p in ipairs(self.list) do if p.Parent ~= self.model then return false end end
	return true
end

-- every joint goes the shortest way to where it should be and stops there without swinging over. Exact for any dt
function Cuerpo:step(dt)
	local o, v = self.o, self.v
	local w = o.quick
	local e = exp(-w * dt)
	local we = exp(-7 * dt)
	for _, k in ipairs(KEYS) do
		local goal = o[k]
		if k == "H" and o.look then
			-- the head turns to it, the chest helps
			local at = self.base * CFrame.Angles(0, self.turn + self.T.Y, 0)
			local eye = self.base.Position + V3(0, self.waist.Y + self.neck.Y + 0.35 * self.size + self.lift, 0)
			local to = at:VectorToObjectSpace(o.look - eye)
			local yaw = atan2(-to.X, -to.Z)
			if abs(yaw) > 2.4 then yaw = self.H.Y > 0 and 2.4 or -2.4 end -- (right behind: it stays on the side it was)
			goal += V3(clamp(asin(clamp(to.Y / max(to.Magnitude, 0.1), -1, 1)), -0.55, 0.6) - self.T.X * 0.8, clamp(yaw, -1.25, 1.25), 0)
		elseif k == "T" and o.look and not o.still then
			local at = self.base * CFrame.Angles(0, self.turn, 0)
			local to = at:VectorToObjectSpace(o.look - self.base.Position)
			local yaw = clamp(atan2(-to.X, -to.Z), -2.2, 2.2)
			goal += V3(0, clamp(yaw * 0.38, -0.62, 0.62), 0)
		end
		local f, ww = e, w
		if k == "H" or k == "T" or k == "shift" then f, ww = we, 7 end
		local d = self[k] - goal
		local q = (v[k] + d * ww) * dt
		self[k] = goal + (d + q) * f
		v[k] = (v[k] - q * ww) * f
	end
	-- jumps and turns are exact: whoever gives them has made them smooth already
	if self.lift ~= o.lift or self.turn ~= o.turn then self.dirty = true end
	self.lift, self.turn = o.lift, o.turn
end

local function put(list, at, parts_, cframes)
	if not list then return end
	for _, q in ipairs(list) do
		table.insert(parts_, q[1])
		table.insert(cframes, at * q[2])
	end
end
-- a leg bends at the knee so that the foot is where it should be
local function leg(hip, ankle, thigh, shin, front)
	local d = ankle - hip
	local l = clamp(d.Magnitude, 0.2, (thigh + shin) * 0.999)
	local u = d.Unit
	local a = (thigh * thigh - shin * shin + l * l) / (2 * l)
	local h = sqrt(max(0, thigh * thigh - a * a))
	local out = (front - u * front:Dot(u)).Unit
	return hip + u * a + out * h
end

function Cuerpo:write(parts_, cframes, hat)
	local by = self.by
	local base = self.base
	if self.turn ~= 0 or self.lift ~= 0 then base = base * CFrame.Angles(0, self.turn, 0) + V3(0, self.lift, 0) end
	if self.dirty or self.turn ~= 0 or self.lift ~= 0 then
		put(by.ground, base, parts_, cframes)
		self.dirty = false
	end
	local T, H, s = self.T, self.H, self.size
	local waist = base * CF(self.waist + self.shift * s)
	local chest = waist * CFrame.Angles(T.X, T.Y, T.Z)
	put(by.chest, chest, parts_, cframes)
	local head = chest * CF(self.neck) * CFrame.Angles(0, H.Y, 0) * CFrame.Angles(H.X, 0, H.Z)
	self.eyes = head
	put(by.head, head, parts_, cframes)
	put(by.hat, hat and head * hat or head, parts_, cframes)
	local S = self.shoulder
	local uR, uL = self.uR.Unit, self.uL.Unit
	local R, L = S, V3(-S.X, S.Y, S.Z)
	put(by.upR, chest * limb(R, uR, self.tR), parts_, cframes)
	put(by.foreR, chest * limb(R + uR * self.upper, self.fR, self.tR), parts_, cframes)
	put(by.upL, chest * limb(L, uL, self.tL), parts_, cframes)
	put(by.foreL, chest * limb(L + uL * self.upper, self.fL, self.tL), parts_, cframes)
	if self.legs then
		-- the hips turn a little with the chest; the feet stay where they stand
		local hips = CF(self.waist + self.shift * s) * CFrame.Angles(0, T.Y * 0.35, T.Z * 0.4)
		put(by.hips, base * hips, parts_, cframes)
		for side = 1, -1, -2 do
			local m = V3(side, 1, 1)
			local step = (side > 0 and self.stepR or self.stepL) * s
			local hip = (hips * CF(self.hip * m)).Position
			local ankle = self.ankle * m + step
			local knee = leg(hip, ankle, self.thigh, self.shin, V3(side * 0.22, 0.05, -1))
			local front = V3(side * 0.18, 0, -1)
			local R_ = side > 0
			put(R_ and by.thighR or by.thighL, base * limb(hip, knee - hip, front), parts_, cframes)
			put(R_ and by.shinR or by.shinL, base * limb(knee, ankle - knee, front), parts_, cframes)
			-- a lifted foot hangs down a bit
			put(R_ and by.footR or by.footL, base * CF(ankle) * CFrame.Angles(clamp(-step.Y * 1.1, -0.7, 0), -side * 0.2, 0), parts_, cframes)
		end
	end
end

return Cuerpo
