--[[
  DE CERO A STREAMER - Streaming (server) v1
  Made by DeCeroAStreamer_StreamingSetup (it puts this Script in ServerScriptService for you).

  EVERYONE WITH A PHONE IS ALWAYS LIVE.
   - TELEFONO: somebody new has none. Nobody watches, no followers, no donations, until the first one is bought at
     Cell Connect (see Stores/Goods). Who already played before there were phones has the first one.
   - VIEWERS (Viewers) go up when you do cool stuff (jumps, flips, wheelies, top speed, nitro, missions) and drop when you
     crash, stand around, or fail. Your follower count sets how many viewers you start with.
   - SEGUIDORES (followers) = your streamer level. Earned everywhere, saved, never spent.
   - DONACIONES (money) mostly come from missions: missions add a live bonus on top of their pay.
     Off-mission, ONLY the stream zones pay a little (ramps, burnout pit, drag strip), each spot pays
     less every time you repeat it (comes back after a few minutes), and there is a daily cap.
   - REFERIDOS: when a NEW player joins the game through a clip someone shared, the sharer gets a
     referral. 5 / 10 / 25 referrals unlock rewards (attributes "Premio5", "Premio10", "Premio25").

  FOR OTHER SCRIPTS (missions, races, burnout...): ServerStorage > Streaming (BindableFunction)
   Streaming:Invoke("mision", player, pay, success, label)  -> bonus feria added on top (number)
       call it when a mission ends. success=false loses viewers. The base pay is NOT added here.
   Streaming:Invoke("enMision", player, true/false)       -> while true, zone donations pause
   Streaming:Invoke("evento", player, kind, strength)     -> hype from your own systems
       kind: "victoria", "derrota", "escape", "arresto", "truco" ; strength 1..3
   Streaming:Invoke("estado", player)                     -> { viewers, seguidores, nivel, titulo, referidos }
  FOR THE STORES (src/server):
   Streaming:Invoke("equipo", player)                     -> { tel = 0..4, equipo = { aro, mic, estab, bateria }, prueba } or nil
   Streaming:Invoke("ponTelefono", player, level)         -> true (it is paid already)
   Streaming:Invoke("ponEquipo", player, kind, level)     -> true (it is paid already)
   Streaming:Invoke("antojo", player, { nombre, icono, crowd, segundos }) -> more people for a while
   Streaming:Invoke("juego", player, feria, { juego, puntos, record, gano }) -> what it paid, and what is left for today
   Streaming:Invoke("grabar", player, "carrera")          -> a good moment for a clip begins (the phone decides)
   Streaming:Invoke("prueba", player)                     -> the game as somebody new sees it, nothing of it is saved
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local CONFIG = {
	DataStore = "DeCeroAStreamer_Stream_v1",
	-- streamer levels: followers needed + title (the client shows the same table)
	Levels = {
		{ 0, "Cero" }, { 100, "Nuevo" }, { 500, "Chiquito" }, { 2000, "Emergente" }, { 7500, "Conocido" },
		{ 25000, "Influencer" }, { 75000, "Famoso" }, { 200000, "Estrella" }, { 500000, "Leyenda" },
	},
	OffMissionDailyCap = 1000,   -- most feria per day from stream zones (outside missions)
	ZoneRepeatDrop = 0.55,       -- each repeat at the same spot pays this much of the last one
	ZoneRecover = 180,           -- seconds away from a spot before it pays full again
	MissionBonusMax = 0.30,      -- live bonus on mission pay at full hype (+30%)
	MinJumpAir = 0.4,            -- seconds with all wheels off the ground to count as a jump anywhere
	MinRampAir = 0.2,            -- the same, at a ramp that pays
	JumpFull = 0.5,              -- a jump this long pays the ramp's price; half as long pays half, twice as long double (up to 4x)
	FlipBonus = 1.5,             -- every full turn in the air counts like this much more jump (1 = one of JumpFull)
	FlipTurn = 220,              -- degrees that count as a full turn (it leaves with the nose up and lands before it is level)
	HorseKick = 8,               -- a horse in the air, going up this much faster (studs/s) than just before on the ground: its own legs,
	HorseJump = 0.8,             -- which is this many seconds in the air: only what a ramp or a hill adds counts as a jump
	HorseEvery = 10,             -- its own jump is nice to see, but not more often than this (seconds)
	MinWheelie = 1.5,            -- seconds on the back wheel of a motorcycle to count
	WheelieFull = 4,             -- one this long is a full moment; twice as long double (up to 3x)
	NitroSpeed = 1.12,           -- this many times its own top speed: only the nitro does that, and the chat sees it
	DonutSpin = 1.1,             -- how fast it has to spin (radians per second) to count as a donut
	DonutSpeed = 36,             -- and how fast it may go while it does (the fast cars: up to 60 % of their top speed)
	CrashDrop = 0.85,            -- viewers kept after a crash
	IdleSeconds = 25,            -- standing still this long and viewers start leaving
	ReferralMinutes = 5,         -- a referred new player has to play this long to count
	ReferralRewards = { 5, 10, 25 },
}

---------------------------------------------------------------------
-- Remotes + API
---------------------------------------------------------------------
local remote = ReplicatedStorage:FindFirstChild("StreamRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "StreamRemote"
	remote.Parent = ReplicatedStorage
end
local api = ServerStorage:FindFirstChild("Streaming")
if api then api:Destroy() end
api = Instance.new("BindableFunction")
api.Name = "Streaming"
api.Parent = ServerStorage

-- what Cell Connect sells. Without it, or without the store on the map, everybody has a phone as before
local Goods = nil
pcall(function() Goods = require(ReplicatedStorage.Shared.Stores.Goods) end)
local function phonesSold() return Goods ~= nil and #CollectionService:GetTagged("CellConnect") > 0 end

local store = nil
pcall(function() store = DataStoreService:GetDataStore(CONFIG.DataStore) end)

local function econ(action, player, amount)
	local e = ServerStorage:FindFirstChild("Economia")
	if not e then return nil end
	local ok, r = pcall(function() return e:Invoke(action, player, amount) end)
	return ok and r or nil
end

local NOW = 0 -- seconds since the server started (game time)
local function today() return math.floor(os.time() / 86400) end

local function levelOf(f)
	local lv = 1
	for i, l in ipairs(CONFIG.Levels) do if f >= l[1] then lv = i end end
	return lv, CONFIG.Levels[lv][2]
end

---------------------------------------------------------------------
-- Player state
---------------------------------------------------------------------
local S = {} -- [player] = state

local function newState(saved)
	saved = saved or {}
	return {
		seguidores = saved.seguidores or 0,
		referidos = saved.referidos or 0,
		premios = saved.premios or {},
		dia = saved.dia or today(),
		donadoHoy = saved.donadoHoy or 0,
		caballito = saved.caballito or 0, -- longest wheelie so far (seconds)
		nuevo = saved.seguidores == nil, -- first time in the game
		tel = saved.tel or (saved.seguidores and 1 or nil), -- phone: 0 = none yet, 1..4; nil = not known yet (see onJoin)
		equipo = type(saved.equipo) == "table" and saved.equipo or {}, -- { aro = 1..3, mic, estab, bateria }
		juegoHoy = saved.juegoHoy or 0, -- earned with games today
		clips = saved.clips, -- whether the phone's window for saving comes by itself after a clip: "solo", "yo" = only with GUARDAR, nil = never asked
		fotos = saved.fotos == true, -- it has put a clip into the photos of this player's phone
		prueba = nil,        -- { tel, equipo } the real ones, while the owner looks at the game as somebody new
		antojo = nil,        -- { crowd, till } after eating something
		viewers = 3,
		hype = 0,            -- 0..100, goes down by itself
		enMision = false,
		zonas = {},          -- [zone] = { n = repeats, t = last time }
		air = nil,           -- { t0, zone, last, turn, roll } while airborne
		wheelie = nil,       -- { t0, last } while on the back wheel
		idle = 0,
		lastSpeed = 0,
		lastPos = nil,
		donut = 0,
		topSpeedPaid = {},   -- [zone] = true once paid on this pass
		loaded = false,
		dirty = false,
	}
end

local function live(s) return (s.tel or 0) > 0 end
-- what a piece of streaming gear does at the level this player has (`none` without it)
local function gear(s, kind, none)
	local lv = tonumber(s.equipo[kind]) or 0
	return lv > 0 and Goods and Goods.GEAR[kind].value[math.min(lv, 3)] or none
end

local WITHOUT_PHONE = { referido = true, premio = true, prueba = true } -- (everything else is about the stream)
local function send(player, kind, data)
	local s = S[player]
	if s and not live(s) and not WITHOUT_PHONE[kind] then return end
	data = data or {}
	data.tipo = kind
	remote:FireClient(player, data)
end

-- followers live in the mission system (the "Seguidores" in the leaderboard) when it is there,
-- so missions that need followers and the stream use the same number
local function syncFollowers(player, s)
	local f = econ("followers", player)
	if type(f) == "number" then s.seguidores = f end
	local lv, title = levelOf(s.seguidores)
	if s.nivel and lv > s.nivel then
		send(player, "nivel", { nivel = lv, titulo = title })
		s.hype = math.min(100, s.hype + 30)
	end
	s.nivel = lv
end
local function addFollowers(player, n)
	local s = S[player]
	n = math.floor((n or 0) + 0.5)
	if not s or n <= 0 then return end
	if not econ("addFollowers", player, n) then s.seguidores = s.seguidores + n end
	s.dirty = true
	syncFollowers(player, s)
end

-- how this player wants clips saved (StreamHUDv2). Nothing while it is not known: somebody who chose long ago is not asked again
local function pushClips(player, s)
	if not s.loaded then return end
	player:SetAttribute("StreamClips", s.clips or "nada")
	player:SetAttribute("StreamFotos", s.fotos)
end
-- (during a mission nothing opens by itself on the phone either)
local function mission(player, s, on)
	s.enMision = on
	player:SetAttribute("StreamEnMision", on or nil)
end

local function push(player)
	local s = S[player]
	if not s then return end
	syncFollowers(player, s)
	local lv, title = levelOf(s.seguidores)
	player:SetAttribute("StreamTel", s.tel)
	player:SetAttribute("StreamViewers", live(s) and math.floor(s.viewers) or 0)
	player:SetAttribute("StreamSeguidores", math.floor(s.seguidores))
	player:SetAttribute("StreamNivel", lv)
	player:SetAttribute("StreamTitulo", title)
	player:SetAttribute("StreamHype", live(s) and math.floor(s.hype) or 0)
	player:SetAttribute("StreamReferidos", s.referidos)
	player:SetAttribute("StreamDonadoHoy", s.donadoHoy)
	player:SetAttribute("StreamTopeHoy", CONFIG.OffMissionDailyCap)
	pushClips(player, s)
	local ls = player:FindFirstChild("leaderstats")
	local v = ls and ls:FindFirstChild("Seguidores")
	if v then v.Value = math.floor(s.seguidores) end
	for _, need in ipairs(CONFIG.ReferralRewards) do
		if s.premios[tostring(need)] then player:SetAttribute("Premio" .. need, true) end
	end
end

-- a hype moment: viewers jump, a share of them follow
-- rep (0..1) = how fresh this trick is; repeating the same thing gets less and less
local function hype(player, amount, followShare, rep)
	local s = S[player]
	if not s or not live(s) then return 0 end
	rep = rep or 1
	s.hype = math.min(100, s.hype + amount * rep)
	s.viewers = s.viewers + math.max(rep, s.viewers * 0.04 * amount / 10 * rep)
	local f = s.viewers * (followShare or 0.02) * rep * gear(s, "aro", 1)
	f = (rep >= 0.25) and math.max(1, math.floor(f)) or math.floor(f)
	addFollowers(player, f)
	return f
end

local function newDay(s) if s.dia ~= today() then s.dia, s.donadoHoy, s.juegoHoy = today(), 0, 0 end end
local function donate(player, amount, why)
	local s = S[player]
	if not s or amount <= 0 or not live(s) then return 0 end
	amount *= gear(s, "mic", 1)
	newDay(s)
	local room = CONFIG.OffMissionDailyCap - s.donadoHoy
	if room <= 0 then
		send(player, "tope", {})
		return 0
	end
	amount = math.floor(math.min(amount, room))
	if amount <= 0 then return 0 end
	if econ("add", player, amount) then
		s.donadoHoy = s.donadoHoy + amount
		s.dirty = true
		send(player, "donacion", { monto = amount, motivo = why })
		return amount
	end
	return 0
end

-- each spot pays less when repeated, full again after a while
local function zoneFactor(s, zone)
	local z = s.zonas[zone]
	local now = NOW
	if not z or now - z.t > CONFIG.ZoneRecover then z = { n = 0, t = now } end
	local f = CONFIG.ZoneRepeatDrop ^ z.n
	z.n = z.n + 1
	z.t = now
	s.zonas[zone] = z
	return f
end

---------------------------------------------------------------------
-- Stream zones (tagged "StreamZona": Tipo = rampa / burnout / arrancones, Pago = base pay)
---------------------------------------------------------------------
local function zoneAt(pos)
	for _, z in ipairs(CollectionService:GetTagged("StreamZona")) do
		if z:IsA("BasePart") then
			local lp = z.CFrame:PointToObjectSpace(pos)
			local h = z.Size / 2
			if math.abs(lp.X) <= h.X and math.abs(lp.Y) <= h.Y and math.abs(lp.Z) <= h.Z then return z end
		end
	end
	return nil
end

---------------------------------------------------------------------
-- Watching each player (server-side, nothing trusted from the client)
---------------------------------------------------------------------
local function isHorse(vehicle) return vehicle ~= nil and vehicle:GetAttribute("VehicleKey") == "Caballo" end
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

-- is any wheel on (or very near) the ground? Also: any of the front ones, any of the back ones
local function wheelsDown(vehicle, seat)
	local chassis, rig = vehicle:FindFirstChild("Chassis"), vehicle:FindFirstChild("Suspension")
	if not (chassis and rig) then
		local down = workspace:Raycast(seat.Position, Vector3.new(0, -7, 0), rayParams) ~= nil
		return down, down, down
	end
	local cf = chassis.CFrame
	local lift = math.max(0, (vehicle:GetAttribute("RideHeight") or 0) - (vehicle:GetAttribute("BaseRideHeight") or math.huge))
	local front, back = false, false
	for _, joint in ipairs(rig:GetChildren()) do
		if joint:GetAttribute("Kind") == "wheel" then
			local at = joint.C0.Position
			local reach = (joint:GetAttribute("Radius") or 1.5) + lift + (joint:GetAttribute("Hang") or 1) + 0.2
			if workspace:Raycast(cf:PointToWorldSpace(at), -cf.UpVector * reach, rayParams) then
				if at.Z < 0 then front = true else back = true end
			end
		end
	end
	return front or back, front, back
end

-- how much it turned between two looks: over its nose or its tail, and around its own length (radians)
local function turned(before, now)
	local look = before:VectorToObjectSpace(now.LookVector)
	local up = before:VectorToObjectSpace(now.UpVector)
	return math.atan2(look.Y, -look.Z), math.atan2(-up.X, up.Y)
end

-- a motorcycle on its back wheel: the front one off the ground, the nose up, rolling along
local function watchWheelie(player, s, vehicle, seat, front, back, now)
	if not vehicle:GetAttribute("IsMoped") then s.wheelie = nil return end
	local nose = seat.CFrame.LookVector.Y
	local rolling = seat.AssemblyLinearVelocity.Magnitude > 6
	local w = s.wheelie
	if back and not front and nose > 0.25 and nose < 0.97 and rolling then
		if not w then
			w = { t0 = now }
			s.wheelie = w
		end
		w.last = now
		local long = now - w.t0
		-- the chat sees it while it lasts, and it keeps the stream hot
		if long > 2 and now - (w.cheer or 0) > 3.5 then
			w.cheer = now
			s.hype = math.min(100, s.hype + 3)
			send(player, "aguanta", {})
		end
	elseif w and now - w.last > 0.35 then
		-- (a bump that lifts the back wheel too, or a front one that brushes the ground, does not end it)
		s.wheelie = nil
		local long = w.last - w.t0
		if long < CONFIG.MinWheelie then return end
		long = math.floor(long * 10) / 10
		local record = long > s.caballito
		if record then
			s.caballito = long
			s.dirty = true
			if long >= 3 then s.zonas.caballito = nil end -- longer than ever is not repeating
		end
		local strength = math.clamp(long / CONFIG.WheelieFull, 0.4, 3)
		local f = hype(player, 8 * strength, 0.02 * strength, zoneFactor(s, "caballito"))
		send(player, "caballito", { tiempo = long, seguidores = f, record = record and long >= 3 })
	end
end

-- real jumps last between 0.2 and 1.8 seconds: this runs 20 times per second, the rest of the watching 4 times
local function watchJumps(player, s)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.Health > 0 and hum.SeatPart
	local vehicle = seat and seat:IsA("VehicleSeat") and seat:FindFirstAncestorOfClass("Model")
	if not vehicle then s.air, s.wheelie = nil, nil return end
	rayParams.FilterDescendantsInstances = { vehicle, char }
	local now = os.clock()
	local cf = seat.CFrame
	local up = cf.UpVector.Y
	local down, front, back = wheelsDown(vehicle, seat)
	watchWheelie(player, s, vehicle, seat, front, back, now)
	-- how fast it went up while it was on the ground, the last four looks: a ramp gives that slowly, a horse's legs at once
	local rise = seat.AssemblyLinearVelocity.Y
	if down then s.rise = { rise, (s.rise or {})[1] or 0, (s.rise or {})[2] or 0, (s.rise or {})[3] or 0 } end
	local a = s.air
	if not down and not a then
		-- lying on its roof or its side does not count as flying
		if up > 0.3 then s.air = { t0 = now, zone = zoneAt(seat.Position), last = cf, turn = 0, roll = 0, kick = isHorse(vehicle) and rise - math.min(table.unpack(s.rise or { 0 })) > CONFIG.HorseKick } end
		return
	elseif not a then return end
	local turn, roll = turned(a.last, cf)
	a.last, a.turn, a.roll = cf, a.turn + turn, a.roll + roll
	if not down and up <= 0.3 then
		-- turning over in the air, or already on its roof?
		local low = workspace:Raycast(seat.Position, Vector3.new(0, -4, 0), rayParams) ~= nil
		a.low = low and (a.low or now) or nil
		if a.low and now - a.low > 0.4 then s.air = nil end
	elseif down then
		s.air = nil
		local long = now - a.t0
		local air = a.kick and long - CONFIG.HorseJump or long
		local zone = a.zone or zoneAt(seat.Position)
		local ramp = zone and zone:GetAttribute("Tipo") == "rampa"
		if air >= (ramp and CONFIG.MinRampAir or CONFIG.MinJumpAir) and up > 0.3 then
			-- full turns in the air (only when it comes down on its wheels)
			local flips = math.floor((math.max(math.abs(a.turn), math.abs(a.roll)) + math.rad(360 - CONFIG.FlipTurn)) / (2 * math.pi))
			local strength = math.clamp(air / CONFIG.JumpFull, 0.4, 4) + CONFIG.FlipBonus * flips
			local rep = zoneFactor(s, zone or (flips > 0 and "mortal" or "saltoLibre"))
			local f = hype(player, 8 * strength, 0.02 * strength, rep)
			send(player, flips > 0 and "mortal" or "salto", { aire = math.floor(long * 10) / 10, seguidores = f, vueltas = flips, caballo = isHorse(vehicle) })
			if ramp and not s.enMision then
				donate(player, (zone:GetAttribute("Pago") or 30) * strength * rep, "salto")
			end
		elseif a.kick and up > 0.3 and now - (s.brinco or -99) > CONFIG.HorseEvery then
			s.brinco = now
			local f = hype(player, 4, 0.008, zoneFactor(s, "brinco"))
			send(player, "salto", { aire = math.floor(long * 10) / 10, seguidores = f, caballo = true, poco = true })
		end
	end
end

local TICK = 0.25
local function watch(player, s, dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return end
	local seat = hum.SeatPart
	local inVehicle = seat ~= nil and seat:IsA("VehicleSeat")
	local body = inVehicle and seat or root
	local vel = body.AssemblyLinearVelocity
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local pos = body.Position

	-- idle
	local playing = player:GetAttribute("Jugando") ~= nil -- at a machine of the arcade, at the billar: that is a show too
	if speed < 2 and not playing then s.idle = s.idle + dt else s.idle = 0 end

	if inVehicle then
		-- jumps are timed in watchJumps (below)
		local vehicleModel = seat:FindFirstAncestorOfClass("Model")
		local maxSpeed = (vehicleModel and vehicleModel:GetAttribute("MaxSpeed")) or 60
		s.max = maxSpeed
		-- crash: big sudden stop
		if s.lastSpeed > math.max(35, maxSpeed * 0.6) and speed < 8 and not s.air then
			s.viewers = s.viewers * gear(s, "estab", CONFIG.CrashDrop)
			s.hype = math.max(0, s.hype - 15)
			send(player, "choque", { caballo = isHorse(vehicleModel) })
		end
		-- top speed
		if speed > maxSpeed * 0.92 then
			s.hype = math.min(100, s.hype + 0.6)
			local zone = zoneAt(pos)
			if zone and zone:GetAttribute("Tipo") == "arrancones" and not s.enMision and not s.topSpeedPaid[zone] then
				s.topSpeedPaid[zone] = true
				local rep = zoneFactor(s, zone)
				hype(player, 10, 0.02, rep)
				donate(player, (zone:GetAttribute("Pago") or 50) * rep, "arrancon")
			end
		elseif speed < 15 then
			s.topSpeedPaid = {}
		end
		-- nitro: faster than it can go by itself. Counts once, until it is back at its own speed
		if speed > maxSpeed * CONFIG.NitroSpeed and vehicleModel and vehicleModel:GetAttribute("NitroPower") then
			if not s.nitro then
				s.nitro = true
				-- a stronger one is a better show (NitroNivel: the garage sets it, 4 = Chuy's)
				local level = vehicleModel:GetAttribute("NitroNivel") or 1
				local f = hype(player, 4 + level, 0.01 + 0.002 * level, zoneFactor(s, "nitro"))
				-- (only the motorcycle has neither of these: see keyOf in Specs)
				local moto = vehicleModel:GetAttribute("VehicleKey") == nil and vehicleModel:GetAttribute("RentalKind") == nil
				send(player, "nitro", { seguidores = f, nivel = level, moto = moto, caballo = isHorse(vehicleModel) })
			end
		elseif speed < maxSpeed * 1.03 then
			s.nitro = nil
		end
		-- burnout / donuts: spinning in place
		local spin = math.abs(seat.AssemblyAngularVelocity.Y)
		local zone = zoneAt(pos)
		if zone and zone:GetAttribute("Tipo") == "burnout" and spin > CONFIG.DonutSpin and speed < math.max(CONFIG.DonutSpeed, maxSpeed * 0.6) then
			s.donut = s.donut + dt
			if s.donut >= 4 then
				s.donut = 0
				local rep = zoneFactor(s, zone)
				hype(player, 6, 0.01, rep)
				if not s.enMision then donate(player, (zone:GetAttribute("Pago") or 30) * rep, "dona") end
			end
		else
			s.donut = math.max(0, s.donut - dt)
		end
	else
		s.donut = 0
	end
	s.lastSpeed = speed

	-- viewers drift toward an audience size set by followers + hype + activity
	local base = 4 + s.seguidores * 0.03
	local activity = 1
	if s.idle > CONFIG.IdleSeconds then activity = 0.35
	elseif playing then activity = 1.2
	elseif speed > (s.max or 60) * 0.75 then activity = 1.25
	elseif speed > 15 then activity = 1.05 end
	local crowd = Goods and Goods.PHONES[s.tel] and Goods.PHONES[s.tel].crowd or 1
	if s.antojo then
		if NOW < s.antojo.till then crowd *= s.antojo.crowd else
			s.antojo = nil
			player:SetAttribute("StreamAntojo", nil)
		end
	end
	local target = base * activity * (1 + s.hype / 60) * crowd
	local rate = (target > s.viewers) and 0.04 or 0.025
	s.viewers = math.max(1, s.viewers + (target - s.viewers) * rate)
	s.hype = math.max(0, s.hype - dt * gear(s, "bateria", 1.5))
end

---------------------------------------------------------------------
-- Save / load
---------------------------------------------------------------------
local function key(userId) return "u_" .. userId end
local function save(player)
	local s = S[player]
	if not s or not s.loaded or not store then return end
	if s.tel == nil then return end -- (left before it was known whether they are new)
	local mine = s.prueba or s
	local data = { seguidores = s.seguidores, referidos = s.referidos, premios = s.premios, dia = s.dia, donadoHoy = s.donadoHoy, caballito = s.caballito,
		tel = mine.tel, equipo = mine.equipo, juegoHoy = s.juegoHoy, clips = s.clips, fotos = s.fotos or nil }
	pcall(function() store:SetAsync(key(player.UserId), data) end)
	s.dirty = false
end

-- referrals are kept under their own key so they can be added while the sharer is offline
local function readReferrals(player)
	if not store then return nil end
	local ok, n = pcall(function() return store:GetAsync("refs_" .. player.UserId) end)
	return ok and tonumber(n) or nil
end

local function giveReferralRewards(player)
	local s = S[player]
	for _, need in ipairs(CONFIG.ReferralRewards) do
		local k = tostring(need)
		if s.referidos >= need and not s.premios[k] then
			s.premios[k] = true
			s.dirty = true
			send(player, "premio", { referidos = need })
		end
	end
end

local function checkReferral(player, s)
	-- who sent them? (launch data from a shared clip, or a friend invite)
	local ok, jd = pcall(function() return player:GetJoinData() end)
	if not ok or not jd then return end
	local ref = nil
	if jd.LaunchData and jd.LaunchData ~= "" then
		local ok2, t = pcall(function() return HttpService:JSONDecode(jd.LaunchData) end)
		if ok2 and type(t) == "table" then ref = tonumber(t.ref) end
	end
	ref = ref or tonumber(jd.ReferredByPlayerId)
	if not ref or ref == 0 or ref == player.UserId or not s.nuevo or not store then return end
	-- counts after they actually play a bit
	task.delay(CONFIG.ReferralMinutes * 60, function()
		if player.Parent ~= Players then return end
		local done = false
		pcall(function()
			store:UpdateAsync("refd_" .. player.UserId, function(old)
				if old then return nil end
				done = true
				return ref
			end)
		end)
		if not done then return end
		pcall(function()
			store:UpdateAsync("refs_" .. ref, function(old) return (tonumber(old) or 0) + 1 end)
		end)
		local sharer = Players:GetPlayerByUserId(ref)
		if sharer and S[sharer] then
			S[sharer].referidos = S[sharer].referidos + 1
			addFollowers(sharer, 250)
			send(sharer, "referido", { nombre = player.DisplayName, total = S[sharer].referidos })
			giveReferralRewards(sharer)
			push(sharer)
		end
	end)
end

local function onJoin(player)
	local saved, failed = nil, false
	if store then
		local ok, d = pcall(function() return store:GetAsync(key(player.UserId)) end)
		if ok then saved = d else failed = true end
	end
	local s = newState(saved)
	s.loaded = not failed -- never overwrite saved followers after a failed load
	if failed then s.nuevo = false end
	S[player] = s
	if s.tel == nil then
		-- nothing saved here: somebody new, unless the missions know them (or there is no store to buy a phone)
		if failed or not phonesSold() then s.tel = 1
		else
			task.spawn(function()
				local waited = 0
				while not player:GetAttribute("Loaded") and waited < 30 and player.Parent == Players do waited += task.wait(0.25) end
				if S[player] ~= s or s.tel then return end
				s.tel = player:GetAttribute("SinPartida") == true and 0 or 1
				s.dirty = true
				push(player)
			end)
		end
	end
	local refs = readReferrals(player)
	if refs and refs > s.referidos then
		-- people who joined from your clips while you were offline
		local new = refs - s.referidos
		s.referidos = refs
		task.delay(8, function() if S[player] then addFollowers(player, 250 * new) end end)
		task.delay(6, function() send(player, "referido", { total = refs, nuevos = new }) end)
	end
	giveReferralRewards(player)
	-- followers in the leaderboard, next to the mission system's stats
	task.spawn(function()
		local ls = player:WaitForChild("leaderstats", 15)
		if ls and not ls:FindFirstChild("Seguidores") then
			local v = Instance.new("IntValue")
			v.Name = "Seguidores"
			v.Value = math.floor(s.seguidores)
			v.Parent = ls
		end
	end)
	-- small "EN VIVO" tag over the head
	player.CharacterAdded:Connect(function(char)
		local head = char:WaitForChild("Head", 10)
		if not head then return end
		local bb = Instance.new("BillboardGui")
		bb.Name = "EnVivoTag"
		bb.Size = UDim2.fromOffset(120, 22)
		-- (right above the name, however far away one is; with titles over the name, above those: see addNameTag in MissionSystem)
		bb.StudsOffset = Vector3.new(0, 2.8, 0)
		bb.SizeOffset = Vector2.new(0, ((head:GetAttribute("TagAlto") or 25) + 3) / 22 + 0.5)
		bb.MaxDistance = 80
		bb.AlwaysOnTop = false
		bb.Enabled = live(s)
		local t = Instance.new("TextLabel")
		t.Name = "Texto"
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundColor3 = Color3.fromRGB(220, 30, 40)
		t.BackgroundTransparency = 0.15
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Text = "● EN VIVO"
		t.Parent = bb
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = t
		bb.Parent = head
	end)
	checkReferral(player, s)
	push(player)
end

local function short(n)
	if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
	if n >= 1000 then return string.format("%.1fK", n / 1000) end
	return tostring(math.floor(n))
end

Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onJoin, p) end
local zoneWasIn = {}
Players.PlayerRemoving:Connect(function(p) save(p); S[p] = nil; zoneWasIn[p] = nil end)
game:BindToClose(function() for _, p in ipairs(Players:GetPlayers()) do save(p) end end)

---------------------------------------------------------------------
-- The only thing a phone may tell: how its player wants clips saved (Shared/Stream/ClipSaver)
---------------------------------------------------------------------
remote.OnServerEvent:Connect(function(player, what, how, sure)
	local s = S[player]
	if what ~= "clips" or not s or (how ~= "solo" and how ~= "yo" and how ~= "nada") then return end
	local clips, fotos = how ~= "nada" and how or s.clips, s.fotos or sure == true
	if clips == s.clips and fotos == s.fotos then return end
	s.clips, s.fotos, s.dirty = clips, fotos, true
	pushClips(player, s)
end)

---------------------------------------------------------------------
-- API for missions and other systems
---------------------------------------------------------------------
api.OnInvoke = function(action, player, a, b, c)
	local s = player and S[player]
	if not s then return nil end
	if action == "estado" then
		local lv, title = levelOf(s.seguidores)
		return { viewers = math.floor(s.viewers), seguidores = s.seguidores, nivel = lv, titulo = title, referidos = s.referidos, hype = s.hype }
	elseif action == "equipo" then
		return s.tel and s.loaded and { tel = s.tel, equipo = table.clone(s.equipo), prueba = s.prueba ~= nil } or nil
	elseif action == "ponTelefono" then
		local first = not live(s)
		if first and s.prueba then s.tel, s.equipo, s.prueba = s.prueba.tel, s.prueba.equipo, nil -- the look as somebody new ends here
		else s.tel = math.clamp(math.floor(tonumber(a) or 1), 1, 4) end
		if first then s.viewers, s.hype = 1, math.max(s.hype, 55) end -- they come in one by one
		s.dirty = true
		send(player, "telefono", { primero = first, nivel = tonumber(a) or 1 })
		push(player)
		if not s.prueba then task.spawn(save, player) end
		return true
	elseif action == "ponEquipo" then
		if not (Goods and Goods.GEAR[a]) then return nil end
		s.equipo[a] = math.clamp(math.floor(tonumber(b) or 1), 1, 3)
		s.dirty = true
		s.hype = math.min(100, s.hype + 15)
		send(player, "equipo", { pieza = a, nivel = s.equipo[a] })
		if not s.prueba then task.spawn(save, player) end
		return true
	elseif action == "antojo" then
		if type(a) ~= "table" then return nil end
		if not live(s) then return nil end
		s.antojo = { crowd = math.clamp(tonumber(a.crowd) or 1, 1, 2), till = NOW + math.clamp(tonumber(a.segundos) or 0, 0, 600) }
		player:SetAttribute("StreamAntojo", a.icono)
		local f = hype(player, 8, 0.02, zoneFactor(s, "antojo"))
		send(player, "antojo", { nombre = a.nombre, icono = a.icono, seguidores = f })
		return true
	elseif action == "juego" then
		-- the arcade, the restaurants' games and the billar: their own limit per day, and nobody has to be live
		local info = type(b) == "table" and b or {}
		newDay(s)
		local cap = Goods and Goods.GAMES_A_DAY or 0
		local paid = math.floor(math.clamp(tonumber(a) or 0, 0, math.max(0, cap - s.juegoHoy)))
		if paid > 0 and econ("add", player, paid) then
			s.juegoHoy += paid
			s.dirty = true
		else paid = 0 end
		local f = hype(player, info.gano == false and 2 or 5 + 5 * math.clamp((tonumber(a) or 0) / 100, 0, 1) + (info.record and 10 or 0), 0.02, zoneFactor(s, "juego"))
		send(player, "juego", { juego = info.juego, puntos = info.puntos, record = info.record, gano = info.gano, seguidores = f })
		return { pagado = paid, queda = math.max(0, cap - s.juegoHoy) }
	elseif action == "grabar" then
		if live(s) then send(player, "grabar", { motivo = a }) end
		return true
	elseif action == "prueba" then
		if s.prueba or not live(s) then return nil end
		s.prueba = { tel = s.tel, equipo = s.equipo }
		s.tel, s.equipo, s.antojo = 0, {}, nil
		player:SetAttribute("StreamAntojo", nil)
		s.viewers, s.hype = 1, 0
		send(player, "prueba", {})
		push(player)
		return true
	elseif action == "enMision" then
		mission(player, s, a and true or false)
		if s.enMision then send(player, "grabar", { motivo = "mision" }) end
		return true
	elseif action == "mision" then
		local pay, ok, label = tonumber(a) or 0, b ~= false, c
		mission(player, s, false)
		if not live(s) then return 0 end
		if not ok then
			s.viewers = s.viewers * 0.8
			s.hype = math.max(0, s.hype - 25)
			send(player, "mision", { exito = false, etiqueta = label })
			return 0
		end
		local f = hype(player, 25, 0.05)
		local bonus = math.floor(pay * CONFIG.MissionBonusMax * math.clamp(s.hype / 100, 0.15, 1) * gear(s, "mic", 1))
		if bonus > 0 then econ("add", player, bonus) end
		send(player, "mision", { exito = true, etiqueta = label, bono = bonus, seguidores = f })
		return bonus
	elseif action == "evento" then
		local kind, strength = tostring(a), math.clamp(tonumber(b) or 1, 1, 3)
		if not live(s) then return true end
		if kind == "derrota" or kind == "arresto" then
			s.viewers = s.viewers * (kind == "arresto" and 0.7 or 0.85)
			s.hype = math.max(0, s.hype - 20)
			send(player, kind, {})
		else
			local f = hype(player, 10 * strength, 0.02 * strength)
			send(player, kind, { seguidores = f })
		end
		return true
	end
	return nil
end

---------------------------------------------------------------------
-- Main loop
---------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.05)
		for player, s in pairs(S) do
			if player.Parent == Players then
				local ok, err = pcall(watchJumps, player, s)
				if not ok then warn("Streaming:", err) end
			end
		end
	end
end)

local saveTimer, refTimer, pushTimer = 0, 0, 0
while true do
	local dt = task.wait(TICK)
	NOW = NOW + dt
	saveTimer, refTimer, pushTimer = saveTimer + dt, refTimer + dt, pushTimer + dt
	for player, s in pairs(S) do
		if player.Parent == Players then
			local ok, err = pcall(watch, player, s, dt)
			if not ok then warn("Streaming:", err) end
			-- entering a stream zone: hint the client to start a clip
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local z = root and zoneAt(root.Position)
			if z and zoneWasIn[player] ~= z then send(player, "grabar", { motivo = z:GetAttribute("Tipo") }) end
			zoneWasIn[player] = z
			-- head tag shows the live viewers
			local tag = char and char:FindFirstChild("Head") and char.Head:FindFirstChild("EnVivoTag")
			if tag and tag:FindFirstChild("Texto") then
				tag.Enabled = live(s)
				tag.Texto.Text = "● EN VIVO · " .. short(s.viewers)
			end
		end
	end
	if pushTimer >= 1 then
		pushTimer = 0
		for player in pairs(S) do push(player) end
	end
	if refTimer >= 90 then
		refTimer = 0
		for player, s in pairs(S) do
			local n = readReferrals(player)
			if n and n > s.referidos then
				s.referidos = n
				giveReferralRewards(player)
			end
		end
	end
	if saveTimer >= 120 then
		saveTimer = 0
		for player, s in pairs(S) do if s.dirty then task.spawn(save, player) end end
	end
end
