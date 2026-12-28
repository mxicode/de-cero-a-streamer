--[[
  DE CERO A STREAMER - The little games (server): the arcade of McAllen, the hot wings and the drinks of the restaurants
  Free to play. The game itself runs on the player's phone (src/client/Juegos, Shared/Stores/Games); here is who plays what,
  whether a score can be true, what it pays (Goods.GAMES; a limit per day in Streaming) and the best scores of the week,
  which the boards on the wall show (tag "ArcadeRecords", attribute Juego). The machines have the tag "ArcadeCabinet".
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Goods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores"):WaitForChild("Goods"))

local TAG, BOARD = "ArcadeCabinet", "ArcadeRecords"
local REACH = 26
local TOP = 5 -- names on a board

local remote = Instance.new("RemoteFunction")
remote.Name = "JuegosRemote"
remote.Parent = ReplicatedStorage

local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	if ok then return r end
	return nil
end

local function hook(part)
	if not part:IsA("BasePart") or part:FindFirstChild("PromptJuego") then return end
	local info = Goods.GAMES[part:GetAttribute("Juego")]
	if not info then return end
	local p = Instance.new("ProximityPrompt")
	p.Name = "PromptJuego"
	p.ObjectText = info.name
	p.ActionText = "Jugar gratis"
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 9 + math.max(part.Size.X, part.Size.Z) / 2
	p.RequiresLineOfSight = false
	p.Parent = part
end
for _, p in ipairs(CollectionService:GetTagged(TAG)) do hook(p) end
CollectionService:GetInstanceAddedSignal(TAG):Connect(hook)

local function near(player, id)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	for _, p in ipairs(CollectionService:GetTagged(TAG)) do
		if p:IsA("BasePart") and p:GetAttribute("Juego") == id and (p.Position - root.Position).Magnitude < REACH then return true end
	end
	return false
end

---------------------------------------------------------------------
-- The best of the week. Without the data store (a test) only of this server
---------------------------------------------------------------------
local function week() return math.floor((os.time() + 3 * 86400) / (7 * 86400)) end -- (a new one starts on Monday)
local stores, names = {}, {}
local function storeOf(id)
	local key = "s" .. week() .. "_" .. id
	if stores[key] == nil then
		local ok, s = pcall(function() return DataStoreService:GetOrderedDataStore("DeCeroAStreamer_Juegos_v1", key) end)
		stores[key] = ok and s or false
	end
	return stores[key] or nil, key
end
local best = {} -- [week and game] = { [user id] = points } what this server knows
local function known(key) best[key] = best[key] or {} return best[key] end

local function myBest(player, id)
	local store, key = storeOf(id)
	local list = known(key)
	if list[player.UserId] == nil then
		local ok, v = pcall(function() return store and store:GetAsync("u_" .. player.UserId) end)
		if ok then list[player.UserId] = math.max(list[player.UserId] or 0, tonumber(v) or 0) end
	end
	return list[player.UserId] or 0
end
local function nameOf(userId)
	if names[userId] == nil then
		local p = Players:GetPlayerByUserId(userId)
		if p then names[userId] = p.Name else
			local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
			names[userId] = ok and n or "???"
		end
	end
	return names[userId]
end
local function drawBoard(id)
	local boards = {}
	for _, b in ipairs(CollectionService:GetTagged(BOARD)) do if b:GetAttribute("Juego") == id then table.insert(boards, b) end end
	if #boards == 0 then return end
	local store, key = storeOf(id)
	local list, rows = known(key), {}
	pcall(function()
		for _, e in ipairs(store:GetSortedAsync(false, TOP):GetCurrentPage()) do
			local user = tonumber((string.gsub(e.key, "%D", "")))
			if user then list[user] = math.max(list[user] or 0, e.value) end
		end
	end)
	for user, points in pairs(list) do if points > 0 then table.insert(rows, { user = user, points = points }) end end
	table.sort(rows, function(a, b) return a.points > b.points or (a.points == b.points and a.user < b.user) end)
	local text = {}
	for i = 1, TOP do text[i] = rows[i] and i .. " · " .. nameOf(rows[i].user) .. "  " .. rows[i].points or i .. " · ..." end
	for _, b in ipairs(boards) do
		local l = b:FindFirstChild("Lista", true)
		if l then l.Text = table.concat(text, "\n") end
	end
end
task.spawn(function()
	while true do
		for id in pairs(Goods.GAMES) do drawBoard(id) task.wait(1) end
		task.wait(110)
	end
end)

---------------------------------------------------------------------
-- A game: "empezar" gives a ticket, "fin" brings it back with the points
---------------------------------------------------------------------
local playing = {} -- [player] = { id, ticket, at }
local tickets = 0
-- (the stream and its chat know from this that one is not just standing around)
local function stop(player)
	playing[player] = nil
	player:SetAttribute("Jugando", nil)
end
task.spawn(function()
	while true do
		task.wait(5)
		for player, job in pairs(playing) do if os.clock() - job.at > 400 or not near(player, job.id) then stop(player) end end
	end
end)
local function finish(player, ticket, points, won)
	local job = playing[player]
	if not job or job.ticket ~= ticket then return nil end
	stop(player)
	local info = Goods.GAMES[job.id]
	local took = os.clock() - job.at
	points = tonumber(points)
	if not points or points ~= points or points < 0 then return nil end
	points = math.floor(points)
	-- nobody is that fast
	if points > 0 and (took < info.least or points > 40 + took * info.fast) then return { pagado = 0, puntos = points } end
	if not near(player, job.id) then return { pagado = 0, puntos = points } end
	local before = myBest(player, job.id)
	local record = points > before and (before > 0 or points >= 60)
	if points > before then
		local store, key = storeOf(job.id)
		known(key)[player.UserId] = points
		names[player.UserId] = player.Name
		task.spawn(function()
			pcall(function() store:UpdateAsync("u_" .. player.UserId, function(old) return math.max(tonumber(old) or 0, points) end) end)
			drawBoard(job.id)
		end)
	end
	local r = call("Streaming", "juego", player, math.min(math.floor(points * info.pay), info.most), { juego = job.id, puntos = points, record = record, gano = won }) or {}
	return { pagado = r.pagado or 0, queda = r.queda, puntos = points, record = record, mejor = math.max(before, points) }
end
remote.OnServerInvoke = function(player, action, a, b, c)
	if action == "ver" then
		return type(a) == "string" and Goods.GAMES[a] and { mejor = myBest(player, a) } or nil
	elseif action == "empezar" then
		if type(a) ~= "string" or not Goods.GAMES[a] or not near(player, a) then return nil end
		tickets += 1
		playing[player] = { id = a, ticket = tickets, at = os.clock() }
		player:SetAttribute("Jugando", a)
		return { ticket = tickets }
	elseif action == "fin" then
		if c ~= nil and type(c) ~= "boolean" then c = nil end
		return finish(player, a, b, c)
	elseif action == "salir" then
		stop(player)
	end
	return nil
end
Players.PlayerRemoving:Connect(function(player) playing[player] = nil end)
