--[[
  DE CERO A STREAMER - ArranconesCarrera (server): the races on the drag strip "Arrancones Los Mochis"
  800 studs straight on, 1 to 4 vehicles of any kind. One drives up to the line, or talks to El Bujías next to it and is put on it
  (on foot one gets the own vehicle that stands nearby, or else the motorcycle). Whoever is alone runs against a car of the house,
  the next one on the list (Shared/Arrancones: RIVALS). Free, and nobody bets anything: the first time one beats a rival pays its
  prize, after that a little, with the games of the arcade (the same limit per day).

  Every race is fair (Shared/Carrera/Pace): the rival of the house is exactly as strong as what one drives, and wins or loses by how
  it drives. With several players the slower vehicles get their green light first, by as much as they need longer with a perfect run,
  so at the line it is the better driver again.

  Once everybody stands on the line the lights come, nobody knows when: three ambers, then green, on every phone at the same moment
  (server time). Every phone measures its own driver from its own green to its own bumper on the line; here is checked whether that
  can be true, who won by how much, what it pays, and what the boards say. Gas before green = red light: half a second lost.

  ReplicatedStorage.ArranconesEstado, attribute Estado (JSON), is what every phone goes by:
      s = "libre" | "espera" (somebody stands on the line) | "listos" (green at t) | "corre" (since t) | "foto" (results)
      t = server time, n = number of the race, c = { user id or 0 per lane }, k = { strength (Pace) or 0 per lane }, h = { seconds
      later than t its green light comes, per lane } (only with several players), e = { lanes with a red light },
      m = { time at the line, since the own green light, or 0 per lane } (once somebody is there),
      r = { id, lado, t, c, k, q }: the rival of the house, its side of the border, its time today, its lane, its strength, its luck
  ReplicatedStorage.ArranconesRemote, from a phone: "listo" lane, "sale", "rojo", "meta" seconds speed { reaction, seconds lost with
                                      the gear changes, with the nitro, has hit a blue mark }, "fuera", "otra"
                                      to a phone:   "alCarril" lane, "telon" on, "no" text, "aviso" text, "resultado" {...}, "foto" user id
  The best times of the week and what everybody has beaten are kept in the DataStore DeCeroAStreamer_Arrancones_v1: `duelo` = the
  rivals beaten in a fair race; `won` = those from before (version 200), kept and not used any more. A time only counts against others
  over the same distance: `times` = the best one for every length there has been, "800" and so on; `best` = the one from the strip of
  524 studs (until version 204), kept. The list of the week has the length in its name, too. `azul` = has used the nitro on a blue mark
  once (attribute ArranconesAzul: the phone explains them until then).
  Everything one sees and hears there (lights, people, the rival's car) belongs to the phones: src/client/Arrancones.

  It also puts a wall behind the net (see below). The sand of the beach lies higher than the asphalt; the map itself leaves it out of
  the strip since edit 021 (until version 204 this script took it off each time the server started).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

---------------------------------------------------------------------
-- With nitro the fastest cars take off at the tire wall and fly over the net behind the finish line (14 studs high).
-- An invisible wall right behind that net, and higher, keeps them on the map.
---------------------------------------------------------------------
do
	local track = workspace:FindFirstChild("Pista_Extension", true)
	local net = track and track:FindFirstChild("Red")
	if net then
		local wall = Instance.new("Part")
		wall.Name = "RedInvisible"
		wall.Anchored, wall.CanTouch, wall.CastShadow, wall.Transparency = true, false, false, 1
		wall.Size = Vector3.new(6, 60, net.Size.Z)
		wall.Position = Vector3.new(net.Position.X + net.Size.X / 2 + 3, 30, net.Position.Z)
		wall.Parent = track
	else warn("[Arrancones] no encuentro la red del final") end
end

-- (somebody has to make it, whoever comes first)
if not ReplicatedStorage:FindFirstChild("VehicleEvent") then
	local event = Instance.new("RemoteEvent")
	event.Name = "VehicleEvent"
	event.Parent = ReplicatedStorage
end

---------------------------------------------------------------------
-- The races
---------------------------------------------------------------------
local map = workspace:FindFirstChild("Map")
if not (map and map:GetAttribute("ArranconesVivos")) then return end -- a map from before the new strip (map edit 019): no races
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Arrancones = require(Shared:WaitForChild("Arrancones"))
local Pace = require(Shared:WaitForChild("Carrera"):WaitForChild("Pace"))
local Photo = require(Shared:WaitForChild("Carrera"):WaitForChild("Photo"))
local Upper = require(Shared:WaitForChild("Upper"))
local A = Arrancones
local RULES = Pace[A.RULES]
-- map and script belong together: the line has to be where this one looks for it (map edit 021: 800 studs)
if map:GetAttribute("ArranconesLargo") ~= A.LONG then warn("[Arrancones] el mapa no tiene la pista de " .. A.LONG .. ": no hay carreras") return end

local STORE = "DeCeroAStreamer_Arrancones_v1"
local LENGTH = tostring(A.LONG) -- times are kept for each length of the strip
local RESULTS = 4        -- seconds the result stands before the next ones can come in
local LATE = 9           -- seconds the others get once the first one is there
local RESERVED = 9       -- seconds somebody who was sent to the line has to get there
local TOP = 5            -- names on the board
local PHOTO = 90         -- seconds the winner has to come back for the photo
local NEAR = 260         -- studs: one's own vehicle counts as "here" up to this far from El Bujías
local HARD = 3           -- whoever has beaten all rivals meets one of the last ones again

local remote = Instance.new("RemoteEvent")
remote.Name = "ArranconesRemote"
remote.Parent = ReplicatedStorage
local told = Instance.new("Configuration")
told.Name = "ArranconesEstado"
told.Parent = ReplicatedStorage

local function now() return workspace:GetServerTimeNow() end
local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	if ok then return r end
	warn("[Arrancones] " .. name .. ": " .. tostring(r))
	return nil
end
local function sideOf(player) return player:GetAttribute("Origin") == "McAllen" and "McAllen" or "Mochis" end
local function nameOf(player) return player.DisplayName ~= "" and player.DisplayName or player.Name end
local function kmh(v) return math.floor(v + 0.5) .. " km/h" end

---------------------------------------------------------------------
-- What everybody has done here, for good
---------------------------------------------------------------------
local store
pcall(function() store = DataStoreService:GetDataStore(STORE) end)
local data = {} -- [player] = { duelo = { [rival id] = true }, won = the same from before, times = { [length] = seconds }, best = from before, races, wins, azul }

local function show(player)
	local d = data[player]
	if not d then return end
	local won = {}
	for _, r in ipairs(A.RIVALS) do if d.duelo[r.id] then table.insert(won, r.id) end end
	player:SetAttribute("ArranconesVencidos", table.concat(won, ","))
	player:SetAttribute("ArranconesMejor", d.times[LENGTH])
	player:SetAttribute("ArranconesAzul", d.azul)
end
local function key(player) return "u_" .. player.UserId end
-- two records become one: nobody ever loses a rival they have beaten, or a better time
local function merge(a, b)
	a, b = type(a) == "table" and a or {}, type(b) == "table" and b or {}
	local function both(x, y)
		local all = {}
		for _, list in ipairs({ type(x) == "table" and x or {}, type(y) == "table" and y or {} }) do for id, yes in pairs(list) do if yes then all[id] = true end end end
		return all
	end
	local best, times = math.min(tonumber(a.best) or math.huge, tonumber(b.best) or math.huge), {}
	for _, list in ipairs({ type(a.times) == "table" and a.times or {}, type(b.times) == "table" and b.times or {} }) do
		for long, t in pairs(list) do if tonumber(t) then times[long] = math.min(times[long] or math.huge, tonumber(t)) end end
	end
	return {
		duelo = both(a.duelo, b.duelo), won = both(a.won, b.won), times = times, best = best < math.huge and best or nil,
		races = math.max(tonumber(a.races) or 0, tonumber(b.races) or 0), wins = math.max(tonumber(a.wins) or 0, tonumber(b.wins) or 0),
		azul = (a.azul == true or b.azul == true) or nil,
	}
end
local function load(player)
	if data[player] then return end
	data[player] = merge(nil, nil)
	show(player)
	local ok, saved = pcall(function() return store and store:GetAsync(key(player)) end)
	if ok and data[player] then
		data[player] = merge(data[player], saved)
		show(player)
	end
end
local function save(player)
	local d = data[player]
	if not (d and store) then return end
	local mine = { duelo = table.clone(d.duelo), won = table.clone(d.won), times = table.clone(d.times), best = d.best, races = d.races, wins = d.wins, azul = d.azul }
	local ok, err = pcall(function() store:UpdateAsync(key(player), function(old) return merge(old, mine) end) end)
	if not ok then warn("[Arrancones] save: " .. tostring(err)) end
end

---------------------------------------------------------------------
-- The best of the week, and what the boards say
---------------------------------------------------------------------
local function week() return math.floor((os.time() + 3 * 86400) / (7 * 86400)) end -- (a new one starts on Monday)
local lists, names, known = {}, {}, {}
local function listOf()
	local k = "s" .. week() .. "_" .. LENGTH
	if lists[k] == nil then
		local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore(STORE, k) end)
		lists[k] = ok and s or false
	end
	known[k] = known[k] or {} -- [user id] = milliseconds: what this server knows
	return lists[k] or nil, known[k]
end
local function whoIs(userId)
	if names[userId] == nil then
		local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
		names[userId] = ok and n or "???"
	end
	return names[userId]
end
local best = {} -- { { user, name, time }, ... } the fastest first
local function readBest()
	local list, mine = listOf()
	pcall(function()
		for _, e in ipairs(list:GetSortedAsync(true, TOP):GetCurrentPage()) do
			local user = tonumber((string.gsub(e.key, "%D", "")))
			if user then mine[user] = math.min(mine[user] or math.huge, e.value) end
		end
	end)
	local rows = {}
	for user, ms in pairs(mine) do table.insert(rows, { user = user, time = ms / 1000 }) end
	table.sort(rows, function(a, b) return a.time < b.time or (a.time == b.time and a.user < b.user) end)
	for i = 1, math.min(#rows, TOP) do rows[i].name = whoIs(rows[i].user) end
	best = rows
end
local function keepTime(player, seconds)
	local list, mine = listOf()
	local ms = math.floor(seconds * 1000 + 0.5)
	names[player.UserId] = nameOf(player)
	if (mine[player.UserId] or math.huge) <= ms then return end
	mine[player.UserId] = ms
	task.spawn(function()
		pcall(function() list:UpdateAsync("u_" .. player.UserId, function(old) return math.min(tonumber(old) or math.huge, ms) end) end)
	end)
end

-- the boards (parts tagged ArranconesTablero, Lane 1-4 = over that lane at META, 0 = the big one at the start)
local function board(lane, text)
	for _, p in ipairs(CollectionService:GetTagged("ArranconesTablero")) do
		if (p:GetAttribute("Lane") or 0) == lane then
			for _, l in ipairs(p:GetDescendants()) do if l:IsA("TextLabel") and l.Name == "Texto" then l.Text = text end end
		end
	end
end
local function recordText()
	return best[1] and best[1].name and string.format("RÉCORD DE LA SEMANA: %s · %s", best[1].name, A.clock(best[1].time)) or "RÉCORD DE LA SEMANA: ¡PONLO TÚ!"
end
local function drawIdle()
	local rows = { "ARRANCONES LOS MOCHIS" }
	if #best > 0 then
		table.insert(rows, "LOS MÁS RÁPIDOS DE LA SEMANA")
		for i = 1, math.min(#best, 4) do table.insert(rows, string.format("%d°  %s  %s", i, best[i].name or "???", A.clock(best[i].time))) end
	else
		table.insert(rows, "¿QUIÉN SE AVIENTA?")
		table.insert(rows, "ARRÍMATE A LA LÍNEA DE SALIDA")
		table.insert(rows, recordText())
	end
	board(0, table.concat(rows, "\n"))
	for lane = 1, #A.LANES do board(lane, "CARRIL " .. lane) end
end

---------------------------------------------------------------------
-- Who stands where
---------------------------------------------------------------------
local race = { s = "libre", t = 0, n = 0, lanes = {}, rival = nil, since = 0 }
local queue = {} -- who wants to be in the next one
local winners = {} -- [player] = { till, name, text }: the photo

local function publish()
	local c, k, h, e, m, handicap, there = {}, {}, {}, {}, {}, false, false
	for i = 1, #A.LANES do
		local r = race.lanes[i]
		c[i], k[i], h[i], m[i] = r and r.uid or 0, r and r.strength or 0, r and r.later or 0, r and r.time or 0
		if h[i] > 0 then handicap = true end
		if m[i] > 0 then there = true end
		if r and r.red then table.insert(e, i) end
	end
	local r = race.rival
	local text = HttpService:JSONEncode({
		s = race.s, t = math.floor(race.t * 1000 + 0.5) / 1000, n = race.n, c = c, k = k, h = handicap and h or nil, e = #e > 0 and e or nil, m = there and m or nil,
		r = r and { id = r.n, lado = r.side, t = r.today, c = r.lane, k = r.strength, q = r.luck } or nil,
	})
	if text ~= race.text then
		race.text = text
		told:SetAttribute("Estado", text)
	end
end

-- what somebody drives: model, chassis
local function rideOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.Health > 0 and hum.SeatPart
	local m = seat and seat:GetAttribute("IsMoped") and seat.Parent
	local chassis = m and m:FindFirstChild("Chassis")
	if chassis then return m, chassis end
	return nil
end
-- the own vehicle that stands nearby with nobody in it
local function parkedOf(player)
	local found, near
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") == player.UserId then
			local chassis, seat = m:FindFirstChild("Chassis"), m:FindFirstChild("Seat")
			if chassis and seat and not seat.Occupant then
				local away = (chassis.Position - Vector3.new(A.BUJIAS[1], 2, A.BUJIAS[2])).Magnitude
				if away < NEAR and (not near or away < near) then found, near = m, away end
			end
		end
	end
	return found
end
local function laneOf(player)
	for lane, r in pairs(race.lanes) do if r.player == player then return lane, r end end
	return nil
end
local function count()
	local n, ready = 0, 0
	for _, r in pairs(race.lanes) do
		n += 1
		if r.ready then ready += 1 end
	end
	return n, ready
end
-- the best ones first: left and right of the yellow line
local ORDER = { 2, 3, 1, 4 }
local function freeLane()
	for _, lane in ipairs(ORDER) do
		if not race.lanes[lane] and not (race.rival and race.rival.lane == lane) then return lane end
	end
	-- (all full but the one of the rival of the house: it makes room)
	if race.rival then return race.rival.lane end
	return nil
end
local function lineOf(lane) return CFrame.lookAlong(Vector3.new(A.START - 5, A.FLOOR + 1.7, A.LANES[lane]), Vector3.new(1, 0, 0)) end

---------------------------------------------------------------------
-- The rival of the house
---------------------------------------------------------------------
local random = Random.new()
local function nextFor(player)
	local d = data[player] or merge(nil, nil)
	for n, r in ipairs(A.RIVALS) do if not d.duelo[r.id] then return n end end
	return random:NextInteger(#A.RIVALS - HARD + 1, #A.RIVALS)
end
-- it gets what the other one drives: the same top speed, pull and nitro. How it drives that is up to it, and to its luck of today
local function invite(lane, r)
	local n, side, luck = nextFor(r.player), sideOf(r.player), random:NextInteger(1, 99999)
	local who = A.rival(n, side)
	local plan = Pace.rival(A, who, r.strength, luck)
	race.rival = {
		n = n, side = side, who = who, lane = A.beside(lane), against = r.player, strength = r.strength, luck = luck,
		today = math.floor(plan.time * 1000 + 0.5) / 1000, slip = Pace.slip(plan),
	}
end
-- several players: who has the slower vehicle gets the green light first
local function handicap()
	local most, n = 0, 0
	for _, r in pairs(race.lanes) do
		r.best, n = Pace.best(RULES, r.strength, A.LONG), n + 1
		most = math.max(most, r.best)
	end
	for _, r in pairs(race.lanes) do r.later = n > 1 and math.floor((most - r.best) * 1000 + 0.5) / 1000 or 0 end
end
-- everybody's clip, from the lights on. With a slow vehicle, or behind one, it begins a little later: after 30 seconds Roblox ends it, and the
-- finish has to be in it
local function record(lane, r)
	local n = race.n
	task.delay(math.max(0, race.t + r.later - Photo.before(Pace.lazy(RULES, r.strength, A.LONG)) - now()), function()
		if race.n == n and race.lanes[lane] == r and not r.out then call("Streaming", "grabar", r.player, "arrancon") end
	end)
end

---------------------------------------------------------------------
-- Onto the line and off it
---------------------------------------------------------------------
local function tell(player, text) remote:FireClient(player, "aviso", text) end
local function leave(player)
	local lane = laneOf(player)
	if lane and (race.s == "libre" or race.s == "espera") then
		race.lanes[lane] = nil
		if race.rival and race.rival.against == player then race.rival = nil end
	elseif lane then
		race.lanes[lane].out = true
	end
end
-- how strong its vehicle is now (the garage puts its upgrades on a motorcycle that was just called a moment later)
local function weigh(r)
	local m = rideOf(r.player)
	local k = m and Pace.strength(m:GetAttributes())
	if k and not (r.strength and table.concat(k, " ") == table.concat(r.strength, " ")) then
		r.strength = k
		if race.rival and race.rival.against == r.player then race.rival = nil end
	end
end
local function settle(player, lane) -- it stands on its line
	local r = race.lanes[lane]
	weigh(r)
	r.ready = true
	r.name = nameOf(player)
	race.t = math.max(race.t, now() + 2)
end

local function place(player, lane)
	race.lanes[lane] = { player = player, uid = player.UserId, name = nameOf(player), ready = false, since = now() }
	if rideOf(player) then
		remote:FireClient(player, "alCarril", lane)
		return
	end
	remote:FireClient(player, "telon", true)
	task.spawn(function()
		local at = lineOf(lane)
		pcall(function() player:RequestStreamAroundAsync(at.Position, 5) end)
		if not player.Parent or select(2, laneOf(player)) == nil then return end
		-- one's own car stands somewhere here: into it. Or else the motorcycle waits on the line
		local m = parkedOf(player)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if m and hum and root and hum.Health > 0 then
			hum.Sit = false
			root.CFrame = m.Seat.CFrame + Vector3.new(0, 3, 0)
			m.Seat:Sit(hum)
			remote:FireClient(player, "alCarril", lane)
			return
		end
		if not call("Motos", player, at) then
			leave(player)
			remote:FireClient(player, "telon", false)
			remote:FireClient(player, "no", "Tu moto no quiso prender. Inténtalo otra vez.")
		end
	end)
end
local function enter(player)
	if laneOf(player) and race.s ~= "foto" then return end -- (while the result stands the lanes still hold who ran)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or (player:GetAttribute("Origin") or "") == "" then return end
	if race.s == "libre" or race.s == "espera" then
		local lane = freeLane()
		if lane then
			if race.rival then race.rival = nil end
			return place(player, lane)
		end
	end
	if not table.find(queue, player) then table.insert(queue, player) end
	if race.s ~= "foto" then tell(player, (race.s == "libre" or race.s == "espera") and "Ya no hay carriles. Entras en la que sigue." or "Hay carrera. Entras en la que sigue.") end
end

local function onBujias(part)
	if not part:IsA("BasePart") or part:FindFirstChild("PromptArrancones") then return end
	local p = Instance.new("ProximityPrompt")
	p.Name = "PromptArrancones"
	p.ObjectText = "El Bujías · Arrancones"
	p.ActionText = "Correr (gratis)"
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 15
	p.RequiresLineOfSight = false
	p.Parent = part
	p.Triggered:Connect(enter)
end
for _, p in ipairs(CollectionService:GetTagged("ArranconesBujias")) do onBujias(p) end
CollectionService:GetInstanceAddedSignal("ArranconesBujias"):Connect(onBujias)

---------------------------------------------------------------------
-- The result
---------------------------------------------------------------------
local function numbers(q)
	if not q then return nil end
	return { nombre = q.name, react = q.react, cambios = q.missed, nitro = q.nitro, t = q.time, v = q.speed, roja = q.red or nil }
end
local function finish()
	local there, missing, rival = {}, {}, race.rival
	for lane, r in pairs(race.lanes) do
		if r.time then table.insert(there, { name = r.name, time = r.time, at = r.time + r.later, speed = r.speed, lane = lane, player = r.player, red = r.red, react = r.react, missed = r.missed, nitro = r.nitro })
		else table.insert(missing, { name = r.name, lane = lane, player = r.player }) end
	end
	if rival then
		local slip = rival.slip
		table.insert(there, { name = rival.who.name, time = rival.today, at = rival.today, speed = slip.speed, lane = rival.lane, house = true, react = slip.react, missed = slip.missed, nitro = slip.nitro })
	end
	-- (at = when it was at the line, counted from the first green light)
	table.sort(there, function(a, b) return a.at < b.at or (a.at == b.at and a.lane < b.lane) end)
	local lines = { "ÚLTIMA CARRERA" }
	for i, q in ipairs(there) do
		table.insert(lines, string.format("%d°  %s  %s  %s", i, q.name, A.clock(q.time), kmh(q.speed)))
		board(q.lane, "CARRIL " .. q.lane .. "\n" .. A.clock(q.time) .. "  " .. kmh(q.speed))
	end
	for _, q in ipairs(missing) do
		table.insert(lines, "NO LLEGÓ: " .. q.name)
		board(q.lane, "CARRIL " .. q.lane .. "\n--")
	end

	for place, q in ipairs(there) do
		local player, d = q.player, q.player and data[q.player]
		if player and player.Parent and d then
			local against = there[place == 1 and 2 or 1]
			if rival then for _, x in ipairs(there) do if x.house then against = x end end end
			local ahead = against and against.at - q.at or 0
			local cars = against and A.cars(ahead, ahead > 0 and against.speed or q.speed) or 0
			local won = place == 1 and (#there > 1 or #missing > 0)
			local out = {
				n = race.n, lugar = place, de = #there + #missing, gano = won, yo = numbers(q), contra = numbers(against), rival = rival and rival.n or nil,
				carros = against and A.by(cars) or nil, foto = against ~= nil and A.close(cars) or nil,
			}
			d.races += 1
			local mine = d.times[LENGTH]
			local record = mine ~= nil and q.time < mine
			if mine == nil or q.time < mine then d.times[LENGTH] = q.time end
			out.mejor, out.record = d.times[LENGTH], record or nil
			out.semana = (best[1] == nil or q.time < best[1].time) or nil
			keepTime(player, q.time)
			local feria = 0
			if won then
				d.wins += 1
				if rival and not d.duelo[rival.who.id] then
					d.duelo[rival.who.id] = true
					out.premio, out.primera = rival.who.prize, true
					call("Economia", "add", player, rival.who.prize)
				else feria = rival and A.again(rival.n) or 30 + 15 * (out.de - 1) end
				-- the top of the week in the plaza (src/server/TopSemana); who was beaten, if it was a player
				local other = not rival and (against or missing[1]) or nil
				call("Plaza", "gano", player, other and other.player and other.player.UserId or nil)
				winners[player] = { till = now() + PHOTO, name = q.name, text = string.format("%s · LE GANÓ A %s", A.clock(q.time), Upper(against and against.name or "TODOS")) }
			end
			local paid = call("Streaming", "juego", player, feria, { juego = "arrancon", gano = won, record = won and (record or out.semana) or nil }) or {}
			if feria > 0 then out.premio, out.queda = paid.pagado or 0, paid.queda end
			out.sigue = nextFor(player)
			if A.RIVALS[out.sigue] and d.duelo[A.RIVALS[out.sigue].id] then out.todos = true end -- (has beaten them all)
			show(player)
			task.spawn(save, player)
			remote:FireClient(player, "resultado", out)
		end
	end
	for _, q in ipairs(missing) do
		if q.player and q.player.Parent then
			remote:FireClient(q.player, "resultado", { n = race.n, gano = false, de = #there + #missing, yo = { nombre = q.name }, contra = numbers(there[1]), rival = rival and rival.n or nil })
		end
	end
	while #lines > 5 do table.remove(lines) end
	race.s, race.t, race.drawn = "foto", now() + RESULTS, false
	publish()
	local n = race.n
	local function draw() board(0, table.concat(lines, "\n") .. "\n" .. recordText()) end
	draw()
	task.spawn(function() -- (and once more with the new record of the week, if it is one)
		readBest()
		if race.n == n and not race.drawn and race.s ~= "listos" then draw() end
	end)
end

---------------------------------------------------------------------
-- What the phones say
---------------------------------------------------------------------
-- a number of somebody's slip, if it can be one
local function good(v, least, most) return type(v) == "number" and v == v and v >= least and v <= most and v or nil end

local lastAsked = {}
remote.OnServerEvent:Connect(function(player, what, a, b, c)
	if what == "otra" then
		if os.clock() - (lastAsked[player] or -10) < 1 then return end
		lastAsked[player] = os.clock()
		enter(player)
		-- everybody who ran wants to go again: no need to wait for the results to come down
		if race.s == "foto" then
			for _, r in pairs(race.lanes) do if r.player.Parent == Players and not table.find(queue, r.player) then return end end
			race.t = math.min(race.t, now() + 0.2)
		end
		return
	elseif what == "listo" then
		if type(a) ~= "number" or not A.LANES[a] then return end
		local lane, r = laneOf(player)
		if r and r.ready and lane == a then return end
		local m, chassis = rideOf(player)
		if not m then return end
		local away = (chassis.Position - lineOf(a).Position).Magnitude
		if away > 22 and not (r and lane == a and away < 900) then return end -- (somebody we sent there: the phone is ahead of us)
		if race.s ~= "libre" and race.s ~= "espera" then return remote:FireClient(player, "no", "Hay carrera. En cuanto acabe, entras.") end
		if race.lanes[a] and race.lanes[a].player ~= player then return remote:FireClient(player, "no", "Ese carril ya está ocupado.") end
		if lane and lane ~= a then race.lanes[lane] = nil end
		if race.rival and (race.rival.lane == a or race.rival.against ~= player) then race.rival = nil end
		race.lanes[a] = race.lanes[a] or { player = player, uid = player.UserId, since = now() }
		if race.s == "libre" then race.s, race.since, race.t = "espera", now(), now() + A.WAIT end
		settle(player, a)
		local i = table.find(queue, player)
		if i then table.remove(queue, i) end
		publish()
	elseif what == "rojo" then
		local _, r = laneOf(player)
		if r and not r.red and (race.s == "listos" or (race.s == "corre" and now() - race.t - r.later < 1.5)) then
			r.red = true
			publish()
		end
	elseif what == "sale" then
		leave(player)
	elseif what == "fuera" then
		local _, r = laneOf(player)
		if r and not r.time then r.out = true end
	elseif what == "meta" then
		local lane, r = laneOf(player)
		if race.s ~= "corre" or not r or r.time or r.out or not good(a, 0, 100) then return end
		local real = now() - race.t - r.later -- (since its own green light)
		local _, chassis = rideOf(player)
		local near = chassis ~= nil and chassis.Position.X > A.FINISH - 70 and chassis.Position.X < A.AREA[2] + 60
		-- nobody is faster than a perfect run, the clock can't have run ahead of ours, and one has to be at the line
		if a < math.max(A.LEAST, r.best - 0.08) or a > real + 0.8 or not near then
			r.out = true
			return
		end
		if real - a > 4 then a = real - 4 end
		r.time, r.speed = a, good(b, 1, 400) or 50
		-- the rest of the slip is only for looking at
		if type(c) == "table" then
			r.react, r.missed, r.nitro = good(c[1], 0, a), good(c[2], 0, a), good(c[3], 0, a)
			if c[4] == true and data[player] then data[player].azul = true end -- (show and save come with the results)
		end
		race.first = race.first or now()
		publish() -- (the others' photo finish needs it)
		board(lane, "CARRIL " .. lane .. "\n" .. A.clock(r.time) .. "  " .. kmh(r.speed))
	end
end)

---------------------------------------------------------------------
-- The line
---------------------------------------------------------------------
-- is anybody else on the way to it? Then the lights wait a little longer
local function othersComing()
	for _, p in ipairs(Players:GetPlayers()) do
		if not laneOf(p) then
			local _, chassis = rideOf(p)
			local at = chassis and chassis.Position
			-- (in front of the line, or on the way back to it)
			if at and at.Y < 12 and (A.inside({ 396, A.START, 384, 500 }, at.X, at.Z) or (A.inside({ A.START, 760, 388, 418 }, at.X, at.Z) and chassis.CFrame.LookVector.X < -0.5)) then return true end
		end
	end
	return false
end

local function waiting(t)
	for lane, r in pairs(race.lanes) do
		local m = rideOf(r.player)
		local gone = r.player.Parent ~= Players or (r.ready and not m) or (not r.ready and t - r.since > RESERVED)
		if gone then
			if not r.ready and r.player.Parent == Players then remote:FireClient(r.player, "telon", false) end
			race.lanes[lane] = nil
			if race.rival and race.rival.against == r.player then race.rival = nil end
		elseif r.ready then weigh(r) end
	end
	while #queue > 0 do
		local p = queue[1]
		if p.Parent ~= Players then table.remove(queue, 1) else
			local lane = freeLane()
			if not lane then break end
			table.remove(queue, 1)
			if not laneOf(p) then
				race.rival = nil
				place(p, lane)
			end
		end
	end
	local n, ready = count()
	if n == 0 then
		race.s, race.rival = "libre", nil
		return publish()
	end
	if race.s == "libre" then race.s, race.since, race.t = "espera", t, t + A.WAIT end
	if n > 1 then race.rival = nil
	elseif not race.rival then for lane, r in pairs(race.lanes) do if r.ready then invite(lane, r) end end end
	local most = race.since + A.WAIT_MORE
	if ready < n then race.t = math.max(race.t, t + 1) -- somebody is on the way
	elseif race.t < most - 1 and race.t - t < 1 and othersComing() then race.t = math.min(most, t + 2) end
	if ready == n and t >= race.t then
		race.s, race.n = "listos", race.n + 1
		race.t = t + 0.5 + random:NextNumber(A.HOLD[1], A.HOLD[2])
		race.first = nil
		handicap()
		local list = { "EN LA LÍNEA" }
		for lane = 1, #A.LANES do
			local r = race.lanes[lane]
			local name
			if r then
				r.time, r.out, r.red, r.react, r.missed, r.nitro = nil, nil, nil, nil, nil, nil
				record(lane, r)
				name = r.name
			elseif race.rival and race.rival.lane == lane then name = race.rival.who.name end
			if name then table.insert(list, "CARRIL " .. lane .. " · " .. name) end
			board(lane, name and "CARRIL " .. lane .. "\n" .. name or "CARRIL " .. lane)
		end
		table.insert(list, recordText())
		board(0, table.concat(list, "\n"))
	end
	publish()
end

local function running(t)
	local left = 0
	for _, r in pairs(race.lanes) do
		if not r.time and not r.out then
			if r.player.Parent ~= Players or not rideOf(r.player) or t - race.t - r.later > A.LIMIT + 2 then r.out = true else left += 1 end
		end
	end
	local rival = race.rival
	if rival and not rival.there and t - race.t >= rival.today then
		rival.there = true
		board(rival.lane, "CARRIL " .. rival.lane .. "\n" .. A.clock(rival.today))
	end
	if left == 0 or (race.first and t - race.first > LATE) then finish() end
end

-- the winner comes back for the photo: the wall gets the name, the stream goes wild
local function photo(t)
	if next(winners) == nil then return end
	local wall
	for player, q in pairs(winners) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if player.Parent ~= Players or t > q.till then winners[player] = nil
		elseif root and A.inside(A.PAD, root.Position.X, root.Position.Z) and root.Position.Y < 14 and root.AssemblyLinearVelocity.Magnitude < 7 then
			winners[player] = nil
			wall = wall or CollectionService:GetTagged("ArranconesGanador")[1]
			for _, l in ipairs(wall and wall:GetDescendants() or {}) do
				if l:IsA("TextLabel") then
					if l.Name == "Nombre" then l.Text = "¡GANÓ " .. Upper(q.name) .. "!" elseif l.Name == "Raya2" then l.Text = q.text end
				end
			end
			remote:FireAllClients("foto", player.UserId)
			call("Streaming", "evento", player, "victoria", 1)
		end
	end
end

local last = 0
RunService.Heartbeat:Connect(function()
	local t = now()
	if t - last < 0.1 then return end
	last = t
	if race.s == "libre" or race.s == "espera" then waiting(t)
	elseif race.s == "listos" then
		if t >= race.t then
			race.s = "corre"
			publish()
		end
	elseif race.s == "corre" then running(t)
	elseif race.s == "foto" and t >= race.t then
		race.s, race.lanes, race.rival = "libre", {}, nil
		publish()
	end
	photo(t)
end)

Players.PlayerAdded:Connect(load)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(player)
	leave(player)
	local i = table.find(queue, player)
	if i then table.remove(queue, i) end
	data[player], winners[player], lastAsked[player] = nil, nil, nil
end)

publish()
task.spawn(function()
	while true do
		readBest()
		if race.s == "libre" or race.s == "espera" then if race.n == 0 or race.drawn then drawIdle() end end
		task.wait(race.n > 0 and 60 or 120)
	end
end)
-- the boards stop showing the last race after a while
task.spawn(function()
	while true do
		task.wait(5)
		if race.s == "libre" and race.n > 0 and not race.drawn and now() - race.t > 25 then
			race.drawn = true
			drawIdle()
		end
	end
end)
print("[Arrancones] carreras listas: " .. #A.LANES .. " carriles, " .. #A.RIVALS .. " rivales")
