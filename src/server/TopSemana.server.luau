--[[
  DE CERO A STREAMER - The boards of the plaza (server): the top of the week and who gives for the plaza (Shared/Plaza)

  THE TOP OF THE WEEK: three lists, a new one every Monday at 0:00 UTC.
    carreras  races won (both race tracks tell: ServerStorage.Plaza "gano")
    clips     clips that got ready (the phone tells; so many a day, not closer together than somebody can take them)
    horas     seconds EN VIVO in which somebody really plays: who only stands around does not count
  Once a week is over, everybody in a list gets the prize of the best place they have (ServerStorage.Economia "premio": each week
  exactly once, even if they only come back later) and, during the week after it, a title over the head (attribute TituloSemana).

  DONORS: MissionSystem keeps what somebody has given (attributes Donado, DonadoSemana); here it goes onto the wall.

  What a player has done is kept in the DataStore DeCeroAStreamer_Plaza_v1, key u_<id>:
    semana = the week the three numbers belong to, carreras, clips, horas
    dia, hoy = the day, and how many clips on it
    debe = weeks whose prize is not settled yet
    titulo = { w = the week it is for, t = text }
  It is always written as "so much more than before", so two servers can't undo each other. The lists are ordered stores of the same
  name: carreras_s<week>, clips_s<week>, horas_s<week>, dona_s<week>, dona_siempre.

  Every phone reads ReplicatedStorage.PlazaEstado (attributes carreras, clips, horas, siempre, semana = JSON { { i = user id, n = name,
  v = value }, ... the best first }, podio, Numero = of the week, Acaba = when it ends) and hears PlazaRemote ("dono", "premio").
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")
local Plaza = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Plaza"))

local STORE = "DeCeroAStreamer_Plaza_v1"
local TICK, SAVE, LOOK = 5, 120, 30 -- seconds: who is playing; a player's numbers are written; one of the lists is read again
local STILL = 60                    -- seconds without a move: not playing
local DONORS = 50                   -- so many names on the wall (it turns the pages)
local KEEP = 8                      -- weeks that can wait for somebody to come back for their prize

local told = Instance.new("Configuration")
told.Name = "PlazaEstado"
told.Parent = ReplicatedStorage
local remote = Instance.new("RemoteEvent")
remote.Name = "PlazaRemote"
remote.Parent = ReplicatedStorage

local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	if ok then return r end
	warn("[TopSemana] " .. name .. ": " .. tostring(r))
	return nil
end
local function thisWeek() return Plaza.week(os.time()) end

---------------------------------------------------------------------
-- The lists
---------------------------------------------------------------------
local stores, known, names = {}, {}, {}
local function listOf(scope)
	if stores[scope] == nil then
		local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore(STORE, scope) end)
		stores[scope] = ok and s or false
	end
	known[scope] = known[scope] or {} -- [user id] = value: what this server knows
	return stores[scope] or nil, known[scope]
end
local function nameOf(player) return player.DisplayName ~= "" and player.DisplayName or player.Name end
-- names[id] for everybody in `ids`
local function learn(ids)
	local missing = {}
	for _, id in ipairs(ids) do
		local p = Players:GetPlayerByUserId(id)
		if p then names[id] = nameOf(p) elseif not names[id] then table.insert(missing, id) end
	end
	if #missing == 0 then return end
	pcall(function()
		for _, u in ipairs(UserService:GetUserInfosByUserIdsAsync(missing)) do names[u.Id] = u.DisplayName ~= "" and u.DisplayName or u.Username end
	end)
	for _, id in ipairs(missing) do
		if not names[id] then
			local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
			if ok and n then names[id] = n end
		end
	end
end
-- a list (the first `top`): rows { i, v }, the best first. how: nil = the store is asked, and what this server knows counts too; "aqui" =
-- only that (Roblox lets a game ask for few lists a minute); "final" = only the store (everywhere the same), ok = false: no answer
local function read(scope, top, how)
	local store, mine = listOf(scope)
	if how == "final" then mine = {} end
	local ok = how == "aqui" or pcall(function()
		for _, e in ipairs(store:GetSortedAsync(false, top):GetCurrentPage()) do
			local user = tonumber((string.gsub(e.key, "%D", "")))
			if user then mine[user] = math.max(mine[user] or 0, tonumber(e.value) or 0) end
		end
	end)
	local rows = {}
	for user, v in pairs(mine) do if v > 0 then table.insert(rows, { i = user, v = v }) end end
	table.sort(rows, function(a, b) return a.v > b.v or (a.v == b.v and a.i < b.i) end)
	for i = #rows, top + 1, -1 do rows[i] = nil end
	return rows, ok
end
-- somebody has this much now (it never gets less within a list)
local function put(scope, user, v)
	local store, mine = listOf(scope)
	if (mine[user] or 0) < v then mine[user] = v end
	return (pcall(function() store:UpdateAsync("u_" .. user, function(old) return math.max(tonumber(old) or 0, v) end) end))
end

local shown = {} -- [attribute] = rows
local function scopeOf(what)
	if what == "siempre" then return "dona_siempre" end
	return (what == "semana" and "dona" or what) .. "_s" .. thisWeek()
end
local function publish(what, how)
	local rows = read(scopeOf(what), (what == "siempre" or what == "semana") and DONORS or #Plaza.PRIZES, how)
	local ids = {}
	for i, r in ipairs(rows) do ids[i] = r.i end
	learn(ids)
	for _, r in ipairs(rows) do r.n = names[r.i] or "???" end
	shown[what] = rows
	told:SetAttribute(what, HttpService:JSONEncode(rows))
	if Plaza.LIST[what] then
		local best = Plaza.best(shown)
		for i = #best, 4, -1 do best[i] = nil end
		told:SetAttribute("podio", HttpService:JSONEncode(best))
	end
end
-- a list that has just changed here is shown again soon (from what this server knows), but not for every single point
local changed = {}

---------------------------------------------------------------------
-- What everybody does this week
---------------------------------------------------------------------
local S = {} -- [player] = { more = { [week] = { carreras, clips, horas } } not written yet, n = the numbers of `week`, hoy, dia, beat, ... }
local function today() return math.floor(os.time() / 86400) end
local function merge(old, week, more, day)
	old = type(old) == "table" and old or {}
	local r = { semana = tonumber(old.semana) or week, dia = tonumber(old.dia) or day, hoy = tonumber(old.hoy) or 0, debe = {}, titulo = type(old.titulo) == "table" and old.titulo or nil }
	for _, w in ipairs(type(old.debe) == "table" and old.debe or {}) do table.insert(r.debe, w) end
	for _, l in ipairs(Plaza.LISTS) do r[l.id] = tonumber(old[l.id]) or 0 end
	if r.semana < week then
		local any = false
		for _, l in ipairs(Plaza.LISTS) do if r[l.id] > 0 then any = true end end
		if any and not table.find(r.debe, r.semana) then table.insert(r.debe, r.semana) end
		while #r.debe > KEEP do table.remove(r.debe, 1) end
		for _, l in ipairs(Plaza.LISTS) do r[l.id] = 0 end
		r.semana = week
	end
	if r.dia ~= day then r.dia, r.hoy = day, 0 end
	if more and r.semana == week then -- (older: written too late, that week is settled)
		for _, l in ipairs(Plaza.LISTS) do r[l.id] += more[l.id] or 0 end
		r.hoy += more.hoy or 0
	end
	return r
end

local function show(player)
	local s = S[player]
	if not s then return end
	for _, l in ipairs(Plaza.LISTS) do player:SetAttribute("Semana_" .. l.id, s.n[l.id]) end
end
local function title(player, t)
	if player:GetAttribute("TituloSemana") ~= t then player:SetAttribute("TituloSemana", t) end
end
-- the record as the store has it now
local function take(player, r)
	local s = S[player]
	if not s or not r then return end
	local week = thisWeek()
	s.read = true
	s.debe = r.debe or {}
	local more = s.more[week]
	for _, l in ipairs(Plaza.LISTS) do s.n[l.id] = (r.semana == week and tonumber(r[l.id]) or 0) + (more and more[l.id] or 0) end
	s.week = week
	s.dia, s.hoy = today(), (r.dia == today() and tonumber(r.hoy) or 0) + (more and more.hoy or 0)
	title(player, r.titulo and r.titulo.w == week and r.titulo.t or nil)
	show(player)
end

local store
pcall(function() store = DataStoreService:GetDataStore(STORE) end)
local function key(player) return "u_" .. player.UserId end
-- f(old) -> the new record, and false if there is nothing to write (then it is only read)
local function update(player, f)
	local out
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function(old)
			local r, write = f(old)
			out = r
			if write == false then return nil end
			return r
		end)
	end)
	if not ok then warn("[TopSemana] save: " .. tostring(err)) return nil end
	return out
end

local function save(player)
	local s = S[player]
	if not s or s.saving then return end
	s.saving = true
	local weeks = {}
	for w in pairs(s.more) do table.insert(weeks, w) end
	table.sort(weeks)
	local now, last = thisWeek(), nil
	-- (a new week has begun: also without anything new the old one has to be closed)
	if not s.read or (s.stored and s.stored < now) then if not table.find(weeks, now) then table.insert(weeks, now) end end
	for _, w in ipairs(weeks) do
		local more = s.more[w]
		s.more[w] = nil -- (what happens while this is being written counts for the next time)
		local r = update(player, function(old)
			return merge(old, w, more, today()), more ~= nil or (type(old) == "table" and (tonumber(old.semana) or w) < w)
		end)
		if r then
			last, s.stored = r, r.semana
			if more and r.semana == w then
				for _, l in ipairs(Plaza.LISTS) do
					if (more[l.id] or 0) > 0 then s.list[l.id .. "_s" .. w] = r[l.id] end
				end
			end
		elseif more then
			local new = s.more[w] or {}
			for k, v in pairs(more) do new[k] = (new[k] or 0) + v end
			s.more[w] = new
			break
		end
	end
	if last then take(player, last) end
	for scope, v in pairs(s.list) do
		if put(scope, player.UserId, v) and s.list[scope] == v then s.list[scope] = nil end
	end
	s.saving = false
end

-- one more race won, one more clip, so many more seconds
local function count(player, what, n)
	local s = S[player]
	if not s then return end
	local w = thisWeek()
	if s.week ~= w then -- Monday
		s.week = w
		for _, l in ipairs(Plaza.LISTS) do s.n[l.id] = 0 end
		title(player, nil)
		task.spawn(save, player)
	end
	local more = s.more[w] or {}
	s.more[w] = more
	more[what] = (more[what] or 0) + n
	s.n[what] += n
	if s.read then -- (before that one does not know how much there was already)
		local _, mine = listOf(what .. "_s" .. w)
		mine[player.UserId] = math.max(mine[player.UserId] or 0, s.n[what])
	end
	show(player)
end

---------------------------------------------------------------------
-- A week is over: prize and title
---------------------------------------------------------------------
local final = {} -- [week] = { carreras = rows, clips = rows, horas = rows }
local function finished(week)
	if final[week] then return final[week] end
	local lists = {}
	for _, l in ipairs(Plaza.LISTS) do
		local rows, ok = read(l.id .. "_s" .. week, 20, "final")
		if not ok then return nil end
		lists[l.id] = rows
	end
	final[week] = lists
	return lists
end
local function settle(player)
	local s = S[player]
	if not s or s.settling or not s.debe or #s.debe == 0 then return end
	s.settling = true
	local weeks = table.clone(s.debe)
	table.sort(weeks)
	for _, w in ipairs(weeks) do
		if os.time() < Plaza.ends(w) + Plaza.WAIT then break end
		local lists = finished(w)
		if not lists or not S[player] then break end
		local list, place = Plaza.place(lists, player.UserId)
		local paid
		if list then
			paid = call("Economia", "premio", player, Plaza.PRIZES[place], w)
			if not paid then break end -- (still loading, or it could not be written down: again in a while)
		end
		local t = list and w == thisWeek() - 1 and { w = w + 1, t = Plaza.title(list, place) } or nil
		local r = update(player, function(old)
			local n = merge(old, thisWeek(), nil, today())
			local i = table.find(n.debe, w)
			if i then table.remove(n.debe, i) end
			if t then n.titulo = t end
			return n
		end)
		if r then take(player, r) elseif t then title(player, t.t) end
		if paid == "pagado" then
			remote:FireClient(player, "premio", { lista = list, lugar = place, feria = Plaza.PRIZES[place], titulo = t and t.t or nil })
		end
		if not r then break end
	end
	s.settling = false
end

---------------------------------------------------------------------
-- What the other scripts tell
---------------------------------------------------------------------
-- somebody has given something: onto the wall, and everybody hears it
local function given(player, robux)
	local id, name = player.UserId, nameOf(player)
	local all, week = player:GetAttribute("Donado") or robux, player:GetAttribute("DonadoSemana") or robux
	names[id] = name
	remote:FireAllClients("dono", { i = id, n = name, r = robux, t = all })
	local scope = scopeOf("semana")
	put("dona_siempre", id, all)
	put(scope, id, week)
	publish("siempre", "aqui")
	publish("semana", "aqui")
end
local hook = Instance.new("BindableFunction")
hook.Name = "Plaza"
hook.OnInvoke = function(what, player, n)
	if not player then return nil end
	if what == "dono" then
		task.spawn(given, player, math.max(0, math.floor(tonumber(n) or 0)))
	elseif what == "gano" then -- n = who was beaten, if it was a player
		local s = S[player]
		if not s then return nil end
		if n then
			if s.beatDay ~= today() then s.beat, s.beatDay = {}, today() end
			s.beat[n] = (s.beat[n] or 0) + 1
			if s.beat[n] > Plaza.LIMITS.sameRival then return false end
		end
		count(player, "carreras", 1)
		task.delay(9, function() changed.carreras = true end) -- (nobody says who has won before the photo finish has shown it)
	end
	return true
end
hook.Parent = ServerStorage

local function hasPhone(player)
	local t = player:GetAttribute("StreamTel")
	return t == nil or t > 0
end
remote.OnServerEvent:Connect(function(player, what)
	local s = S[player]
	if what ~= "clip" or not s or not hasPhone(player) or not s.moved then return end
	local now = os.clock()
	if s.clipAt and now - s.clipAt < Plaza.LIMITS.clipEvery then return end
	s.clipAt = now
	if s.dia ~= today() then s.dia, s.hoy = today(), 0 end
	if s.hoy >= Plaza.LIMITS.clips then return end
	s.hoy += 1
	count(player, "clips", 1)
	local more = s.more[thisWeek()]
	more.hoy = (more.hoy or 0) + 1
	changed.clips = true
end)

---------------------------------------------------------------------
-- Everybody who comes and goes
---------------------------------------------------------------------
local function empty() local n = {} for _, l in ipairs(Plaza.LISTS) do n[l.id] = 0 end return n end
local function join(player)
	if S[player] then return end
	S[player] = { more = {}, n = empty(), list = {}, hoy = 0, dia = today(), week = thisWeek(), beat = {}, joined = os.clock(), nextSave = os.clock() + SAVE * (0.5 + 0.5 * math.random()) }
	show(player)
	save(player)
	settle(player)
	-- what they have given before (a failed write repairs itself here)
	for _ = 1, 30 do
		if not S[player] or player:GetAttribute("Donado") ~= nil then break end
		task.wait(2)
	end
	if not S[player] then return end
	local all, week = player:GetAttribute("Donado") or 0, player:GetAttribute("DonadoSemana") or 0
	if all > 0 then put("dona_siempre", player.UserId, all) end
	if week > 0 then put(scopeOf("semana"), player.UserId, week) end
end
Players.PlayerAdded:Connect(join)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(player)
	local s = S[player]
	if not s then return end
	for _ = 1, 20 do if not s.saving then break end task.wait(0.5) end -- (what came in while it was being written)
	save(player)
	S[player] = nil
end)
game:BindToClose(function()
	local left = 0
	for _, p in ipairs(Players:GetPlayers()) do
		left += 1
		task.spawn(function()
			pcall(save, p)
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 20 do task.wait(0.25) end
end)

-- is somebody really playing? They have moved a little while ago, or play something where one stands still
local function playing(player, s, now)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		local at = root.Position
		if not s.at or (Vector3.new(at.X, 0, at.Z) - s.at).Magnitude > 4 then
			if s.at then s.moved = now end
			s.at = Vector3.new(at.X, 0, at.Z)
		end
	end
	return (s.moved ~= nil and now - s.moved < STILL) or player:GetAttribute("Jugando") ~= nil or player:GetAttribute("StreamEnMision") == true
end

task.spawn(function()
	local order, next = { "carreras", "clips", "horas", "siempre", "semana" }, 1
	local last, look, week = os.clock(), 0, nil
	while true do
		local now = os.clock()
		local dt = math.min(now - last, TICK * 2)
		last = now
		if week ~= thisWeek() then
			week = thisWeek()
			told:SetAttribute("Numero", week)
			told:SetAttribute("Acaba", Plaza.ends(week))
			shown = {}
			for p, s in pairs(S) do s.nextSave = math.min(s.nextSave, now + 5 + 20 * math.random()) end
			for _, what in ipairs(order) do publish(what) end
		end
		for p, s in pairs(S) do
			if playing(p, s, now) and hasPhone(p) and dt > 0 and now - s.joined > TICK then count(p, "horas", math.floor(dt + 0.5)) end
			if now > s.nextSave then
				s.nextSave = now + SAVE
				task.spawn(function()
					save(p)
					settle(p)
				end)
			end
		end
		if now > look then
			look = now + LOOK
			changed[order[next]] = nil
			task.spawn(publish, order[next])
			next = next % #order + 1
		end
		for what in pairs(changed) do
			changed[what] = nil
			task.spawn(publish, what, "aqui")
		end
		task.wait(TICK)
	end
end)
