--[[
  DE CERO A STREAMER - Carril Los Mochis (server): the horse races
  200 varas straight on, 1 to 6 riders. One gets into a stall of the starting gate by riding in from behind, or talks to Don
  Nacho in the plaza and is put into one (whoever comes on foot or by truck gets the horse too). Whoever is alone runs against a
  horse of the house, the next one on the list (Shared/Carril: RIVALS). Free, and nobody bets anything: the first time one beats
  a rival pays its prize, after that a little, with the games of the arcade (the same limit per day).

  Every race is fair (Shared/Carrera/Pace): all horses in it are exactly as strong as each other. Against the house that is the
  strength of one's own horse; with several players everybody gets that of the best horse in the race. The better rider wins.

  The gate closes, and some time later, nobody knows when, the bell rings and the doors open on every phone at the same moment
  (server time). Every phone measures its own rider from its own doors to its own nose on the line; here is checked whether that
  can be true, who won by how much, what it pays, and what the boards say.

  ReplicatedStorage.CarrilEstado, attribute Estado (JSON), is what every phone goes by:
      s = "libre" | "espera" (somebody stands in a stall) | "listos" (the bell rings at t) | "corre" (since t) | "foto" (results)
      t = server time, n = number of the race, c = { user id or 0 per stall }, k = { strength (Pace) or 0 per stall },
      m = { time at the line or 0 per stall } (once somebody is there),
      r = { id, lado, t, c, k, q }: the horse of the house, its side of the border, its time today, its stall, its strength, its luck
  ReplicatedStorage.CarrilRemote, from a phone: "listo" stall, "sale", "meta" seconds speed early { reaction, seconds lost out of
                                  step, with the spurs, has hit a blue mark }, "fuera", "otra"
                                  to a phone:   "alCajon" stall, "telon" on, "no" text, "aviso" text, "resultado" {...}
  The best times of the week and what everybody has beaten are kept in the DataStore DeCeroAStreamer_Carril_v1: `duelo` = the rivals
  beaten in a fair race; `won` = those from before (version 200), kept and not used any more; `azul` = has used the spurs on a blue
  mark once (attribute CarrilAzul: the phone explains them until then).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Carril = require(Shared:WaitForChild("Carril"))
local Pace = require(Shared:WaitForChild("Carrera"):WaitForChild("Pace"))
local Upper = require(Shared:WaitForChild("Upper"))
local RULES = Pace[Carril.RULES]
local map = workspace:FindFirstChild("Map")
if not (map and map:GetAttribute("CarrilLargo")) then return end -- a map from before the long track (map edit 018): no gate, no races

local STORE = "DeCeroAStreamer_Carril_v1"
local RESULTS = 4        -- seconds the result stands before the next riders can come in
local LATE = 9           -- seconds the others get once the first one is there
local RESERVED = 9       -- seconds somebody who was sent to a stall has to get there
local LEAST = 7.6        -- seconds: no horse is faster than that, whatever one buys for it (everything and a perfect ride: 7.83)
local HARD = 3           -- whoever has beaten all rivals meets one of the last ones again
local TOP = 5            -- names on the boards
local CIRCLE = 75        -- seconds the winner has to come to the circle for the photo

local remote = Instance.new("RemoteEvent")
remote.Name = "CarrilRemote"
remote.Parent = ReplicatedStorage
local told = Instance.new("Configuration")
told.Name = "CarrilEstado"
told.Parent = ReplicatedStorage

local function now() return workspace:GetServerTimeNow() end
local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	if ok then return r end
	warn("[Carril] " .. name .. ": " .. tostring(r))
	return nil
end
local function sideOf(player) return player:GetAttribute("Origin") == "McAllen" and "McAllen" or "Mochis" end
local function nameOf(player) return player.DisplayName ~= "" and player.DisplayName or player.Name end

---------------------------------------------------------------------
-- What everybody has done here, for good
---------------------------------------------------------------------
local store
pcall(function() store = DataStoreService:GetDataStore(STORE) end)
local data = {} -- [player] = { duelo = { [rival id] = true }, won = the same from before, best = seconds or nil, races, wins, azul }

local function show(player)
	local d = data[player]
	if not d then return end
	local won = {}
	for _, r in ipairs(Carril.RIVALS) do if d.duelo[r.id] then table.insert(won, r.id) end end
	player:SetAttribute("CarrilVencidos", table.concat(won, ","))
	player:SetAttribute("CarrilMejor", d.best)
	player:SetAttribute("CarrilAzul", d.azul)
end
local function key(player) return "u_" .. player.UserId end
-- two records become one: nobody ever loses a horse they have beaten, or a better time
local function merge(a, b)
	a, b = type(a) == "table" and a or {}, type(b) == "table" and b or {}
	local function both(x, y)
		local all = {}
		for _, list in ipairs({ type(x) == "table" and x or {}, type(y) == "table" and y or {} }) do for id, yes in pairs(list) do if yes then all[id] = true end end end
		return all
	end
	local best = math.min(tonumber(a.best) or math.huge, tonumber(b.best) or math.huge)
	return {
		duelo = both(a.duelo, b.duelo), won = both(a.won, b.won), best = best < math.huge and best or nil,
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
	local mine = { duelo = table.clone(d.duelo), won = table.clone(d.won), best = d.best, races = d.races, wins = d.wins, azul = d.azul }
	local ok, err = pcall(function() store:UpdateAsync(key(player), function(old) return merge(old, mine) end) end)
	if not ok then warn("[Carril] save: " .. tostring(err)) end
end

---------------------------------------------------------------------
-- The best of the week, and what the boards say
---------------------------------------------------------------------
local function week() return math.floor((os.time() + 3 * 86400) / (7 * 86400)) end -- (a new one starts on Monday)
local lists, names, known = {}, {}, {}
local function listOf()
	local k = "s" .. week()
	if lists[k] == nil then
		local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore(STORE, k) end)
		lists[k] = ok and s or false
	end
	known[k] = known[k] or {} -- [user id] = centiseconds: what this server knows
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
	for user, hundredths in pairs(mine) do table.insert(rows, { user = user, time = hundredths / 100 }) end
	table.sort(rows, function(a, b) return a.time < b.time or (a.time == b.time and a.user < b.user) end)
	for i = 1, math.min(#rows, TOP) do rows[i].name = whoIs(rows[i].user) end
	best = rows
end
local function keepTime(player, seconds)
	local list, mine = listOf()
	local hundredths = math.floor(seconds * 100 + 0.5)
	names[player.UserId] = nameOf(player)
	if (mine[player.UserId] or math.huge) <= hundredths then return end
	mine[player.UserId] = hundredths
	task.spawn(function()
		pcall(function() list:UpdateAsync("u_" .. player.UserId, function(old) return math.min(tonumber(old) or math.huge, hundredths) end) end)
	end)
end

-- texts on the boards of the track (tag CarrilTablero, attribute Que; the running clock is written by every phone itself)
local function write(what, label, text)
	for _, p in ipairs(CollectionService:GetTagged("CarrilTablero")) do
		if p:GetAttribute("Que") == what then
			for _, l in ipairs(p:GetDescendants()) do if l:IsA("TextLabel") and l.Name == label then l.Text = text end end
		end
	end
end
local function drawRecord()
	write("todo", "Record", best[1] and best[1].name and string.format("RÉCORD DE LA SEMANA: %s · %s", best[1].name, Carril.clock(best[1].time)) or "RÉCORD DE LA SEMANA: ¡PONLO TÚ!")
end
local function drawIdle()
	local rows = {}
	for i = 1, math.min(#best, 3) do rows[i] = string.format("%d · %s · %s", i, best[i].name or "???", Carril.clock(best[i].time)) end
	write("todo", "Lista", #rows > 0 and "LOS MEJORES DE LA SEMANA\n" .. table.concat(rows, "\n") or "¿QUIÉN SE AVIENTA?\nMÉTETE A UN CAJÓN")
	drawRecord()
end

---------------------------------------------------------------------
-- Who stands where
---------------------------------------------------------------------
local race = { s = "libre", t = 0, n = 0, lanes = {}, rival = nil, since = 0 }
local queue = {} -- who wants to be in the next one
local winners = {} -- [player] = { till, text }: the photo in the winner's circle

local function publish()
	local c, k, m, there = {}, {}, {}, false
	for i = 1, #Carril.LANES do
		local r = race.lanes[i]
		c[i], k[i], m[i] = r and r.uid or 0, r and r.strength or 0, r and r.time or 0
		if m[i] > 0 then there = true end
	end
	local r = race.rival
	local text = HttpService:JSONEncode({
		s = race.s, t = math.floor(race.t * 1000 + 0.5) / 1000, n = race.n, c = c, k = k, m = there and m or nil,
		r = r and { id = r.n, lado = r.side, t = r.today, c = r.lane, k = r.strength, q = r.luck } or nil,
	})
	if text ~= race.text then
		race.text = text
		told:SetAttribute("Estado", text)
	end
end

-- the horse somebody sits on
local function horseOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.Health > 0 and hum.SeatPart
	local m = seat and seat.Parent
	if m and m:GetAttribute("VehicleKey") == "Caballo" and m:GetAttribute("OwnerUserId") == player.UserId then return m, m:FindFirstChild("Chassis") end
	return nil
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
-- the best ones first: in the middle, with room for a rival next to it
local ORDER = { 3, 4, 2, 5, 1, 6 }
local function freeLane()
	for _, lane in ipairs(ORDER) do
		if not race.lanes[lane] and not (race.rival and race.rival.lane == lane) then return lane end
	end
	-- (all full but the one of the horse of the house: it makes room)
	if race.rival then return race.rival.lane end
	return nil
end
local function stallOf(lane)
	local x, y, z = Carril.stall(lane)
	return CFrame.lookAlong(Vector3.new(x, y, z), Vector3.new(-1, 0, 0))
end

---------------------------------------------------------------------
-- The horse of the house
---------------------------------------------------------------------
local random = Random.new()
local function nextFor(player)
	local d = data[player] or merge(nil, nil)
	for n, r in ipairs(Carril.RIVALS) do if not d.duelo[r.id] then return n end end
	return random:NextInteger(#Carril.RIVALS - HARD + 1, #Carril.RIVALS)
end
-- it is as strong as the horse it runs against. How it is ridden is up to its rider, and to the luck of today
local function invite(lane, r)
	local n, side, luck = nextFor(r.player), sideOf(r.player), random:NextInteger(1, 99999)
	local who = Carril.rival(n, side)
	local plan = Pace.rival(Carril, who, r.strength, luck)
	race.rival = {
		n = n, side = side, who = who, lane = lane < #Carril.LANES and lane + 1 or lane - 1, against = r.player, strength = r.strength, luck = luck,
		today = math.floor(plan.time * 1000 + 0.5) / 1000, slip = Pace.slip(plan),
	}
end
-- several players: all horses are as strong as the best one in the race
local function even()
	local most
	for _, r in pairs(race.lanes) do
		r.best = Pace.best(RULES, r.strength, Carril.LONG)
		if not most or r.best < most.best then most = r end
	end
	for _, r in pairs(race.lanes) do r.strength, r.best = most.strength, most.best end
end

---------------------------------------------------------------------
-- In and out of the stalls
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
-- how strong its horse is now (the garage puts the upgrades on a horse that was just called a moment later)
local function weigh(r)
	local m = horseOf(r.player)
	local k = m and Pace.strength(m:GetAttributes())
	if k and not (r.strength and table.concat(k, " ") == table.concat(r.strength, " ")) then
		r.strength = k
		if race.rival and race.rival.against == r.player then race.rival = nil end
	end
end
local function settle(player, lane) -- it stands in its stall
	local r = race.lanes[lane]
	weigh(r)
	r.ready = true
	r.name = nameOf(player)
	race.t = math.max(race.t, now() + 2)
end

local function place(player, lane)
	race.lanes[lane] = { player = player, uid = player.UserId, name = nameOf(player), ready = false, since = now() }
	if horseOf(player) then
		remote:FireClient(player, "alCajon", lane)
		return
	end
	-- on foot, or in something with wheels: the horse waits in the stall already
	remote:FireClient(player, "telon", true)
	task.spawn(function()
		local at = stallOf(lane)
		pcall(function() player:RequestStreamAroundAsync(at.Position, 5) end)
		if not player.Parent or select(2, laneOf(player)) == nil then return end
		local ok = call("Caballos", player, at + Vector3.new(0, 0.1, 0))
		if not ok then
			leave(player)
			remote:FireClient(player, "telon", false)
			remote:FireClient(player, "no", "Tu caballo anda en el potrero. Inténtalo otra vez.")
		end
	end)
end
local function enter(player)
	if laneOf(player) and race.s ~= "foto" then return end -- (while the result stands the stalls still hold who ran)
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
	if race.s ~= "foto" then tell(player, (race.s == "libre" or race.s == "espera") and "Ya no hay cajones. Entras en la que sigue." or "Hay carrera. Entras en la que sigue.") end
end

local function onNacho(part)
	if not part:IsA("BasePart") or part:FindFirstChild("PromptCarril") then return end
	local p = Instance.new("ProximityPrompt")
	p.Name = "PromptCarril"
	p.ObjectText = "Carreras · 200 varas"
	p.ActionText = "Correr (gratis)"
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 15
	p.RequiresLineOfSight = false
	p.Parent = part
	p.Triggered:Connect(enter)
end
for _, p in ipairs(CollectionService:GetTagged("CarrilNacho")) do onNacho(p) end
CollectionService:GetInstanceAddedSignal("CarrilNacho"):Connect(onNacho)

---------------------------------------------------------------------
-- The result
---------------------------------------------------------------------
local PLACES = { "1°", "2°", "3°", "4°", "5°", "6°" }
local function numbers(q) return q and { nombre = q.name, react = q.react, ritmo = q.missed, espuelas = q.nitro, t = q.time } or nil end
local function finish()
	local there, missing, rival = {}, {}, race.rival
	for lane, r in pairs(race.lanes) do
		if r.time then table.insert(there, { name = r.name, time = r.time, speed = r.speed, lane = lane, player = r.player, early = r.early, react = r.react, missed = r.missed, nitro = r.nitro })
		else table.insert(missing, { name = r.name, lane = lane, player = r.player }) end
	end
	if rival then
		local slip = rival.slip
		table.insert(there, { name = rival.who.name, time = rival.today, speed = slip.speed, lane = rival.lane, house = true, react = slip.react, missed = slip.missed, nitro = slip.nitro })
	end
	table.sort(there, function(a, b) return a.time < b.time or (a.time == b.time and a.lane < b.lane) end)
	local lines = {}
	for i, q in ipairs(there) do lines[i] = string.format("%s  %s  %s", PLACES[i], q.name, Carril.clock(q.time)) end
	for _, q in ipairs(missing) do table.insert(lines, "NO LLEGÓ: " .. q.name) end
	local first = there[1]
	write("todo", "Reloj", first and string.format("%.2f", first.time) or "--")
	write("reloj", "Reloj", first and string.format("%.2f", first.time) or "--")
	write("todo", "Lista", table.concat(lines, "\n", 1, math.min(#lines, 4)))

	for place, q in ipairs(there) do
		local player, d = q.player, q.player and data[q.player]
		if player and player.Parent and d then
			local against = there[place == 1 and 2 or 1]
			if rival then for _, x in ipairs(there) do if x.house then against = x end end end
			local ahead = against and against.time - q.time or 0
			local bodies = against and Carril.lengths(ahead, ahead > 0 and against.speed or q.speed) or 0
			local won = place == 1 and (#there > 1 or #missing > 0)
			local out = {
				n = race.n, lugar = place, de = #there + #missing, tiempo = q.time, gano = won, falso = q.early or nil,
				yo = numbers(q), el = numbers(against),
				cuerpos = against and Carril.by(bodies) or nil, foto = against ~= nil and Carril.photo(bodies) or nil,
			}
			d.races += 1
			local record = d.best ~= nil and q.time < d.best
			if d.best == nil or q.time < d.best then d.best = q.time end
			out.mejor, out.record = d.best, record or nil
			out.semana = (best[1] == nil or q.time < best[1].time) or nil
			keepTime(player, q.time)
			local feria = 0
			if won then
				d.wins += 1
				if rival and not d.duelo[rival.who.id] then
					d.duelo[rival.who.id] = true
					out.premio, out.primera = rival.who.prize, true
					call("Economia", "add", player, rival.who.prize)
				else feria = rival and Carril.again(rival.n) or 30 + 15 * (out.de - 1) end
				-- the top of the week in the plaza (src/server/TopSemana); who was beaten, if it was a player
				local other = not rival and (against or missing[1]) or nil
				call("Plaza", "gano", player, other and other.player and other.player.UserId or nil)
				winners[player] = { till = now() + CIRCLE, name = q.name, text = string.format("%s · LE GANÓ A %s", Carril.clock(q.time), Upper(against and against.name or "TODOS")) }
			end
			local paid = call("Streaming", "juego", player, feria, { juego = "carrera", gano = won, record = won and (record or out.semana) or nil }) or {}
			if feria > 0 then out.premio, out.queda = paid.pagado or 0, paid.queda end
			out.sigue = nextFor(player)
			if Carril.RIVALS[out.sigue] and d.duelo[Carril.RIVALS[out.sigue].id] then out.todos = true end -- (has beaten them all)
			show(player)
			task.spawn(save, player)
			remote:FireClient(player, "resultado", out)
		end
	end
	for _, q in ipairs(missing) do
		if q.player and q.player.Parent then remote:FireClient(q.player, "resultado", { n = race.n, gano = false, de = #there + #missing, el = numbers(first) }) end
	end
	task.spawn(function()
		readBest()
		drawRecord()
	end)
	race.s, race.t, race.drawn = "foto", now() + RESULTS, false
	publish()
end

---------------------------------------------------------------------
-- What the phones say
---------------------------------------------------------------------
-- a number that is only for looking at, if it can be one
local function good(v, most) return type(v) == "number" and v == v and v >= 0 and v <= most and v or nil end
local lastAsked = {}
remote.OnServerEvent:Connect(function(player, what, a, b, c, d)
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
		if type(a) ~= "number" or not Carril.LANES[a] then return end
		local lane, r = laneOf(player)
		if r and r.ready and lane == a then return end
		local _, chassis = horseOf(player)
		if not chassis then return end
		local away = (chassis.Position - stallOf(a).Position).Magnitude
		if away > 16 and not (r and lane == a and away < 900) then return end -- (somebody we sent there: the phone is ahead of us)
		if race.s ~= "libre" and race.s ~= "espera" then return remote:FireClient(player, "no", "Hay carrera. En cuanto acabe, entras.") end
		if race.lanes[a] and race.lanes[a].player ~= player then return remote:FireClient(player, "no", "Ese cajón ya está ocupado.") end
		if lane and lane ~= a then race.lanes[lane] = nil end
		if race.rival and (race.rival.lane == a or race.rival.against ~= player) then race.rival = nil end
		race.lanes[a] = race.lanes[a] or { player = player, uid = player.UserId, since = now() }
		if race.s == "libre" then race.s, race.since, race.t = "espera", now(), now() + Carril.WAIT end
		settle(player, a)
		local i = table.find(queue, player)
		if i then table.remove(queue, i) end
		publish()
	elseif what == "sale" then
		leave(player)
	elseif what == "fuera" then
		local _, r = laneOf(player)
		if r and not r.time then r.out = true end
	elseif what == "meta" then
		local _, r = laneOf(player)
		if race.s ~= "corre" or not r or r.time or r.out or type(a) ~= "number" or a ~= a then return end
		local real = now() - race.t
		local _, chassis = horseOf(player)
		local near = chassis ~= nil and chassis.Position.X < Carril.FINISH + 120 and chassis.Position.X > Carril.WEST - 40
		-- nobody is faster than a perfect ride, the clock can't have run ahead of ours, and one has to be at the line
		if a < math.max(LEAST, r.best - 0.08) or a > real + 0.8 or not near then
			r.out = true
			return
		end
		if real - a > 4 then a = real - 4 end
		r.time, r.speed, r.early = a, type(b) == "number" and math.clamp(b, 10, 160) or 50, c == true
		if type(d) == "table" then
			r.react, r.missed, r.nitro = good(d[1], a), good(d[2], a), good(d[3], a)
			if d[4] == true and data[player] then data[player].azul = true end -- (show and save come with the results)
		end
		race.first = race.first or now()
		publish() -- (the others' photo finish needs it)
	end
end)

---------------------------------------------------------------------
-- The gate
---------------------------------------------------------------------
-- is anybody else here with a horse? Then the gate waits a little longer
local function othersComing()
	for _, p in ipairs(Players:GetPlayers()) do
		if not laneOf(p) then
			local _, chassis = horseOf(p)
			if chassis then
				local at = chassis.Position
				if at.Y < 70 and (Carril.inside(Carril.AREA, at.X, at.Z) or Carril.inside(Carril.PLAZA, at.X, at.Z)) then return true end
			end
		end
	end
	return false
end

local function waiting(t)
	for lane, r in pairs(race.lanes) do
		local m = horseOf(r.player)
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
	if race.s == "libre" then race.s, race.since, race.t = "espera", t, t + Carril.WAIT end
	if n > 1 then race.rival = nil
	elseif not race.rival then for lane, r in pairs(race.lanes) do if r.ready then invite(lane, r) end end end
	local most = race.since + Carril.WAIT_MORE
	if ready < n then race.t = math.max(race.t, t + 1) -- somebody is on the way
	elseif race.t < most - 1 and race.t - t < 1 and othersComing() then race.t = math.min(most, t + 2) end
	if ready == n and t >= race.t then
		race.s, race.n = "listos", race.n + 1
		race.t = t + 0.5 + random:NextNumber(Carril.HOLD[1], Carril.HOLD[2])
		for _, r in pairs(race.lanes) do call("Streaming", "grabar", r.player, "carrera") end
		race.first = nil
		for _, r in pairs(race.lanes) do r.time, r.out, r.react, r.missed, r.nitro = nil, nil, nil, nil, nil end
		even()
		write("todo", "Reloj", "0.00") write("reloj", "Reloj", "0.00")
		local list = {}
		for lane = 1, #Carril.LANES do
			local r = race.lanes[lane]
			if r then table.insert(list, lane .. " · " .. r.name) elseif race.rival and race.rival.lane == lane then table.insert(list, lane .. " · " .. race.rival.who.name) end
		end
		write("todo", "Lista", "EN EL PARTIDERO\n" .. table.concat(list, "\n", 1, math.min(#list, 4)))
	end
	publish()
end

local function running(t)
	local left = 0
	for _, r in pairs(race.lanes) do
		if not r.time and not r.out then
			if r.player.Parent ~= Players or not horseOf(r.player) or t - race.t > Carril.LIMIT + 2 then r.out = true else left += 1 end
		end
	end
	if left == 0 or (race.first and t - race.first > LATE) then finish() end
end

-- the winner comes to the circle: the wall gets the name, the stream goes wild
local function circle(t)
	if next(winners) == nil then return end
	local w = CollectionService:GetTagged("CarrilGanador")[1]
	local middle = w and w:GetAttribute("Centro")
	for player, q in pairs(winners) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if player.Parent ~= Players or t > q.till then winners[player] = nil
		elseif middle and root and ((root.Position - middle) * Vector3.new(1, 0, 1)).Magnitude < 11 and root.AssemblyLinearVelocity.Magnitude < 7 then
			winners[player] = nil
			for _, l in ipairs(w:GetDescendants()) do
				if l:IsA("TextLabel") then
					if l.Name == "Nombre" then l.Text = "¡GANÓ " .. Upper(q.name) .. "!" elseif l.Name == "Raya2" then l.Text = q.text end
				end
			end
			remote:FireAllClients("circulo", player.UserId)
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
	circle(t)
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
		if race.s == "libre" or race.s == "espera" then drawIdle() else drawRecord() end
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
print("[Carril] carreras de caballos listas: 200 varas, " .. #Carril.LANES .. " cajones")
