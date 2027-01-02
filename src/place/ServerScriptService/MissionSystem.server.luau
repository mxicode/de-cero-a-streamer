--[[
  DE CERO A STREAMER - Mission System v4.6 (server)
  v4.6: the plaza of Los Mochis (Shared > Plaza, map-edits/022_plaza). Donations: four developer products named "Cooperacha 10 / 50 /
        100 / 500", found by their name; what somebody has given is saved together with the receipt (Donated, DonWeek, DonWeekSum)
        and gives a title over the head, nothing else. The prizes of the week come in through ServerStorage > Economia ("premio"),
        each week once. The title of the week stands over the head, too. Market route: its last stop is the kiosko.
  v4.5: the first phone. Somebody new has none and is not live yet (see Streaming): the green light leads to a first job at
        Cell Connect (a_cell / b_cell) and, with the money for it, into the store. Without a phone nobody follows, and what is
        about streaming has to wait. Classes at the Stream Studio of McAllen (a_mentor), like the ones in Los Mochis.
  v4.4: works with the Streaming system: missions add a live bonus (ServerStorage > Streaming), and
        the stream adds followers through ServerStorage > Economia ("followers" / "addFollowers").
  v4.3: feria hook for the Speeding Vibes garage (ServerStorage > Economia) + "OwnsPickup" shown on the
        player so the TROCA button knows who owns a truck. Missions are the same as v4.2.
  v4.2: snacks + school routes moved off the bigger speedway.
  v4.1: school delivery route moved off the new speedway and into the new mall lot.
  v4: McAllen delivery routes (snacks, escuela, merch) updated for the McAllen v4 town.
  v3: mercado delivery route updated for the Los Mochis v4 town. Everything else is the same as v2.

  WHERE IT GOES: ServerScriptService > Script > paste this.
  Needs Map Builder v3 already run, and the MissionHUD v2 LocalScript.

  WHO YOU ARE
  Players keep their own avatar + username. Picking a side gives them a title shown over their head:
  McAllen = "Pocho", Los Mochis = "Plebe". Pablo and Félix are the NPC stars of each side:
  a McAllen player's rival (and later LA partner) is Félix; a Mochis player's is Pablo.

  STORY FLOW
  1. New player spawns in the arena lobby and picks a side: ¿Pocho o Plebe?
  2. Act 1: hustle in your own town (side-only missions, own truck lot, own gym)
  3. Reach the fight requirements (level + strength) -> your arena gate opens -> La Pelea vs the other side's star
  4. Win or lose, the fight is the turning point -> LA invite (LA coming soon)

  FIGHT DAY: a weekly window (CONFIG.FightDay) opens both arena gates for everyone.
  SHOP: game passes + developer products in CONFIG.Passes / CONFIG.Products (paste your IDs).
  Tune names, prices, timers and requirements in CONFIG.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Teams = game:GetService("Teams")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")

---------------------------------------------------------------------
-- CONFIG (tune here)
---------------------------------------------------------------------
local CONFIG = {
	-- NPC stars of each side (your rival is the OTHER side's star)
	Names = { McAllen = "Pablo", Mochis = "Félix" },
	Nicknames = { McAllen = "El Pocho", Mochis = "El Plebe" },
	-- Player titles shown over their heads
	Titles = { McAllen = "Pocho", Mochis = "Plebe" },
	TeamNames = { McAllen = "McAllen", Mochis = "Los Mochis" },
	TeamColors = { McAllen = BrickColor.new("Deep orange"), Mochis = BrickColor.new("Lime green") },

	FightUnlockLevel = 6,
	FightUnlockStrength = 3,

	-- Weekly fight day in UTC. wday: 1 = Sunday ... 7 = Saturday.
	-- Default: Sunday 01:00-03:00 UTC = Saturday 6-8 PM Arizona/Sonora time.
	FightDay = { force = false, weekdayUTC = 1, startHourUTC = 1, endHourUTC = 3 },

	WaypointRadius = 26, -- as wide as the streets: a car in any lane gets there
	WorkRadius = 14,
	AutosaveSeconds = 120,

	-----------------------------------------------------------------
	-- MONETIZATION
	-- Create these in Creator Dashboard > your experience > Monetization,
	-- then paste each ID here. Items with ID 0 show "Falta ID" in the shop.
	-----------------------------------------------------------------
	Passes = { -- one-time, permanent
		DoubleCash = { id = 0, title = "2x Feria", desc = "Doble feria en todas las chambas y peleas" },
		VIPGym = { id = 0, title = "VIP Gym", desc = "Entrena el doble de rápido" },
	},
	Products = { -- can be bought again
		StarterPack = { id = 0, title = "Paquete Inicial", desc = "Tu primera troca + $5,000. Solo una vez.", cash = 5000, pickup = true, once = true },
		Cash5K = { id = 0, title = "$5,000", desc = "Feria para tu siguiente upgrade", cash = 5000 },
		Cash25K = { id = 0, title = "$25,000", desc = "Un buen empujón", cash = 25000 },
		Cash100K = { id = 0, title = "$100,000", desc = "Pa'l carro del año", cash = 100000 },
		InstantGym = { id = 0, title = "Sesión de Gym", desc = "+1 fuerza al instante", strength = 1 },
		-- the piggy banks of the plaza. Their IDs are found by the name of the product (donate = how many Robux), no need to paste them
		Coopera10 = { id = 0, title = "Cooperacha de 10", desc = "Ayudas a que el juego crezca", donate = 10 },
		Coopera50 = { id = 0, title = "Cooperacha de 50", desc = "Ayudas a que el juego crezca", donate = 50 },
		Coopera100 = { id = 0, title = "Cooperacha de 100", desc = "Ayudas a que el juego crezca", donate = 100 },
		Coopera500 = { id = 0, title = "Cooperacha de 500", desc = "Ayudas a que el juego crezca", donate = 500 },
	},
	ShopOrder = {
		{ kind = "product", key = "StarterPack" },
		{ kind = "pass", key = "DoubleCash" },
		{ kind = "pass", key = "VIPGym" },
		{ kind = "product", key = "Cash5K" },
		{ kind = "product", key = "Cash25K" },
		{ kind = "product", key = "Cash100K" },
		{ kind = "product", key = "InstantGym" },
	},

	Missions = {
		------------------------------------------------ McAllen
		a_snacks = {
			side = "McAllen", type = "route", prompt = "Vender snacks", timeLimit = 150,
			pay = 400, xp = 40, followers = 2, stepText = "Lleva los snacks al cliente",
			points = { Vector3.new(-200, 0, 398), Vector3.new(-590, 0, -69), Vector3.new(-310, 0, -124) }, -- v4.2: Arena Rd, library lot, south street
		},
		a_school = {
			side = "McAllen", type = "route", prompt = "Hacer entregas", timeLimit = 190,
			pay = 350, xp = 40, followers = 2, stepText = "Entrega el pedido",
			points = { Vector3.new(-510, 0, 84), Vector3.new(-510, 0, -314), Vector3.new(-278, 0, -364) }, -- v4.2: Main Ave (speedway end), Main Ave south, mall lot
		},
		a_carwash = {
			side = "McAllen", type = "work", prompt = "Lavar carros", duration = 45,
			pay = 250, xp = 30, followers = 1, stepText = "Lavando carros...",
		},
		a_stream = {
			side = "McAllen", type = "work", prompt = "Stream en tu cuarto", duration = 40, needsPhone = true,
			pay = 300, xp = 35, hype = true, followersMin = 10, followersMax = 30, stepText = "En vivo...",
		},
		a_merch = {
			side = "McAllen", type = "route", prompt = "Drop de merch", timeLimit = 190, minFollowers = 50, needsPhone = true,
			pay = 600, xp = 50, followers = 15, stepText = "Entrega la merch",
			points = { Vector3.new(-310, 0, 248), Vector3.new(-670, 0, -322), Vector3.new(-510, 0, -434) }, -- v4: arena street, Quinta gate, Las Palmas gate
		},
		a_gym = {
			side = "McAllen", type = "work", prompt = "Entrenar", duration = 30,
			pay = 0, xp = 25, strength = 1, stepText = "Entrenando...",
		},
		a_cell = { -- the first job: past the arcade and Michelabs, the parking lot of the mall, and back to the store
			side = "McAllen", type = "route", place = "Cell Connect", prompt = "Repartir celulares", timeLimit = 180,
			pay = 300, xp = 30, followers = 2, stepText = "Entrega el celular",
			points = { Vector3.new(-416, 0, -352), Vector3.new(-278, 0, -364), Vector3.new(-184, 0, -440) },
		},
		a_mentor = {
			side = "McAllen", type = "work", place = "Estudio de Stream", prompt = "Clases de stream", duration = 40, needsPhone = true,
			pay = 300, xp = 35, hype = true, followersMin = 10, followersMax = 30, stepText = "Aprendiendo a stremear...",
		},
		a_trucks = { side = "McAllen", type = "shop", prompt = "Comprar troca ($8,000)", price = 8000 },

		------------------------------------------------ Los Mochis
		b_mercado = {
			side = "Mochis", type = "route", prompt = "Mandados del mercado", timeLimit = 190,
			pay = 400, xp = 40, followers = 2, stepText = "Entrega el mandado",
			points = { Vector3.new(390, 0, 196), Vector3.new(670, 0, -194), Vector3.new(670, 0, 172) }, -- the colonia, the south belt, the banda on the kiosko (on foot: no motors in the plaza)
		},
		b_cell = { -- the first job: Clamatos & Wings, the colonia, and back to the store
			side = "Mochis", type = "route", place = "Cell Connect", prompt = "Repartir celulares", timeLimit = 180,
			pay = 300, xp = 30, followers = 2, stepText = "Entrega el celular",
			points = { Vector3.new(345, 0, -36), Vector3.new(390, 0, 196), Vector3.new(459, 0, 38) },
		},
		b_ciber = {
			side = "Mochis", type = "work", prompt = "Torneo en el ciber", duration = 40,
			payMin = 150, payMax = 600, xp = 35, followers = 3, stepText = "Jugando el torneo...",
		},
		b_mentor = {
			side = "Mochis", type = "work", prompt = "Clases de stream", duration = 40, needsPhone = true,
			pay = 300, xp = 35, hype = true, followersMin = 10, followersMax = 30, stepText = "Aprendiendo a stremear...",
		},
		b_vlog = {
			side = "Mochis", type = "route", prompt = "Vlog en el malecón", timeLimit = 190, minFollowers = 30, needsPhone = true,
			pay = 300, xp = 45, followers = 20, stepText = "Graba en el malecón",
			points = { Vector3.new(806, 0, 332), Vector3.new(806, 0, -324), Vector3.new(455, 0, -430) },
		},
		b_gym = {
			side = "Mochis", type = "work", prompt = "Entrenar box", duration = 30,
			pay = 0, xp = 25, strength = 1, stepText = "Entrenando...",
		},
		b_trucks = { side = "Mochis", type = "shop", prompt = "Comprar troca ($8,000)", price = 8000 },

		------------------------------------------------ Neutral
		arena_fight = {
			side = "Neutral", type = "fight", prompt = "La Pelea", duration = 25,
			winPay = 5000, losePay = 1000, xp = 100, followers = 100, stepText = "Peleando...",
		},
	},
}

---------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------
local event = ReplicatedStorage:FindFirstChild("MissionEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "MissionEvent"
	event.Parent = ReplicatedStorage
end
-- The HUD reads character names from these attributes
for side, name in pairs(CONFIG.Names) do
	event:SetAttribute("Name_" .. side, name)
	event:SetAttribute("Nick_" .. side, CONFIG.Nicknames[side])
	event:SetAttribute("Town_" .. side, CONFIG.TeamNames[side])
	event:SetAttribute("Title_" .. side, CONFIG.Titles[side])
end

local teamObjs = {}
for side, color in pairs(CONFIG.TeamColors) do
	local t = Teams:FindFirstChild(CONFIG.TeamNames[side])
	if not t then
		t = Instance.new("Team")
		t.Name = CONFIG.TeamNames[side]
		t.TeamColor = color
		t.AutoAssignable = false
		t.Parent = Teams
	end
	teamObjs[side] = t
end

-- New players (no side yet) land on the "Llegando" team, which only spawns on the bridge.
-- Returning players are moved to their side's team as soon as their save loads.
local lobbyTeam = Teams:FindFirstChild("Llegando")
if not lobbyTeam then
	lobbyTeam = Instance.new("Team")
	lobbyTeam.Name = "Llegando"
	lobbyTeam.TeamColor = BrickColor.new("White")
	lobbyTeam.Parent = Teams
end
lobbyTeam.AutoAssignable = true
for _, t in pairs(teamObjs) do t.AutoAssignable = false end

local store = DataStoreService:GetDataStore("DeCeroAStreamer_v2")

local DEFAULTS = {
	Origin = "", Cash = 0, XP = 0, Level = 1, Followers = 0, Strength = 0,
	ArenaOpen = false, FightDone = false, FightWon = false, Stage = "Act1", OwnsPickup = false,
	StarterBought = false, Receipts = {},
	Donated = 0, DonWeek = 0, DonWeekSum = 0, PrizeWeek = 0, -- the plaza: given in all, in which week how much, last week whose prize is paid
}
local Plaza = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Plaza"))

local passOwned = {} -- [player] = { DoubleCash = true, ... }
local function hasPass(player, key)
	local t = passOwned[player]
	return t ~= nil and t[key] == true
end

local data = {}
local active = {}

local function notify(player, text) event:FireClient(player, "toast", text) end
local function setStatus(player, text) event:FireClient(player, "status", text) end
local function setTimer(player, seconds) event:FireClient(player, "timer", seconds) end
local function setWaypoint(player, pos) event:FireClient(player, "waypoint", pos) end
local function clearUI(player) event:FireClient(player, "clear") end

-- somebody new has no phone yet (Streaming keeps it; nil = no phones in this version of the game: everybody is live)
local function noPhone(player) return player:GetAttribute("StreamTel") == 0 end
local PHONE_PRICE = 300
pcall(function() PHONE_PRICE = require(ReplicatedStorage.Shared.Stores.Goods).PHONES[1].price end)

local function rivalName(origin)
	if origin == "McAllen" then return CONFIG.Names.Mochis end
	return CONFIG.Names.McAllen
end

local function xpNeeded(level) return 50 * level end

local function sync(player)
	local d = data[player]
	local ls = player:FindFirstChild("leaderstats")
	if not d or not ls then return end
	ls.Feria.Value = d.Cash
	ls.Nivel.Value = d.Level
	ls.Seguidores.Value = d.Followers
	player:SetAttribute("Origin", d.Origin)
	player:SetAttribute("ArenaOpen", d.ArenaOpen)
	player:SetAttribute("Strength", d.Strength)
	player:SetAttribute("Stage", d.Stage)
	player:SetAttribute("StarterBought", d.StarterBought)
	player:SetAttribute("OwnsPickup", d.OwnsPickup == true)
	player:SetAttribute("Donado", d.Donated)
	player:SetAttribute("DonadoSemana", d.DonWeek == Plaza.week(os.time()) and d.DonWeekSum or 0)
end

local function checkFightUnlock(player)
	local d = data[player]
	if not d or d.Origin == "" or d.ArenaOpen then return end
	if d.Level >= CONFIG.FightUnlockLevel and d.Strength >= CONFIG.FightUnlockStrength then
		d.ArenaOpen = true
		sync(player)
		notify(player, rivalName(d.Origin) .. " te retó a pelear. ¡La arena está abierta para ti, ve a la frontera!")
	end
end

-- live stream hooks (does nothing if the Streaming script isn't in the game)
local function stream(action, player, a, b, c)
	local api = ServerStorage:FindFirstChild("Streaming")
	if not api then return nil end
	local ok, r = pcall(function() return api:Invoke(action, player, a, b, c) end)
	return ok and r or nil
end

local function reward(player, cash, xp, followers)
	local d = data[player]
	if not d then return end
	d.Cash = d.Cash + (cash or 0)
	d.Followers = d.Followers + (followers or 0)
	d.XP = d.XP + (xp or 0)
	while d.XP >= xpNeeded(d.Level) do
		d.XP = d.XP - xpNeeded(d.Level)
		d.Level = d.Level + 1
		notify(player, "¡Subiste a nivel " .. d.Level .. "!")
	end
	sync(player)
	checkFightUnlock(player)
end

local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function flatDist(a, b)
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

-- Name tag over the head: username + side title in team color; above them the title of the week (Shared/Plaza) and the one of who
-- has given something for the plaza. It grows upwards: name and side stay where they are, EN VIVO (Streaming) moves up with it
local ROW = 20
local function addNameTag(player, character)
	local d = data[player]
	local head = character:WaitForChild("Head", 10)
	if not d or d.Origin == "" or not head then return end
	local old = head:FindFirstChild("SideTag")
	if old then old:Destroy() end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end

	local over, pillar = {}, Plaza.pillar(d.Donated)
	local title = player:GetAttribute("TituloSemana")
	if type(title) == "string" and title ~= "" then table.insert(over, { title, Color3.fromRGB(255, 221, 96) }) end
	if pillar then table.insert(over, { pillar.name, Color3.fromRGB(pillar.color[1], pillar.color[2], pillar.color[3]) }) end
	local extra = ROW * #over

	local tag = Instance.new("BillboardGui")
	tag.Name = "SideTag"
	tag.Size = UDim2.new(0, 200, 0, 50 + extra)
	tag.SizeOffset = Vector2.new(0, extra / 2 / (50 + extra))
	tag.StudsOffset = Vector3.new(0, 2.8, 0)
	tag.MaxDistance = 80
	tag.LightInfluence = 0
	tag.Adornee = head

	for i, o in ipairs(over) do
		local l = Instance.new("TextLabel")
		l.Name = "Titulo" .. i
		l.Size = UDim2.new(1, 0, 0, ROW)
		l.Position = UDim2.new(0, 0, 0, ROW * (i - 1))
		l.BackgroundTransparency = 1
		l.Text = o[1]
		l.TextColor3 = o[2]
		l.TextStrokeTransparency = 0.2
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.Parent = tag
	end

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0, 27)
	nameLabel.Position = UDim2.new(0, 0, 0, extra)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = player.DisplayName
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.3
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.Parent = tag

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, 0, 0, 23)
	titleLabel.Position = UDim2.new(0, 0, 0, extra + 27)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = string.upper(CONFIG.Titles[d.Origin]) .. " · " .. CONFIG.TeamNames[d.Origin]
	titleLabel.TextColor3 = CONFIG.TeamColors[d.Origin].Color
	titleLabel.TextStrokeTransparency = 0.3
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextScaled = true
	titleLabel.Parent = tag

	tag.Parent = head
	head:SetAttribute("TagAlto", 25 + extra) -- pixels from the point both tags hang on up to the top of this one
	local live = head:FindFirstChild("EnVivoTag")
	if live then live.SizeOffset = Vector2.new(0, (25 + extra + 3) / 22 + 0.5) end
end

local function assignTeam(player, respawn)
	local d = data[player]
	local t = d and teamObjs[d.Origin]
	if not t then return end
	player.Team = t
	player.Neutral = false
	if respawn then player:LoadCharacter() end
end

---------------------------------------------------------------------
-- Saving / loading
---------------------------------------------------------------------
local function savePlayer(player)
	local d = data[player]
	if not d or d._loadFailed then return false end
	local out = {}
	for k in pairs(DEFAULTS) do out[k] = d[k] end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, out)
	end)
	if not ok then warn("[DeCero] Save failed for " .. player.Name .. ": " .. tostring(err)) end
	return ok
end

local function refreshPasses(player)
	passOwned[player] = passOwned[player] or {}
	for key, p in pairs(CONFIG.Passes) do
		if p.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, p.id)
			end)
			if ok and owns then
				passOwned[player][key] = true
				player:SetAttribute("Pass_" .. key, true)
			end
		end
	end
end

local function loadPlayer(player)
	local saved
	local ok, err = pcall(function()
		saved = store:GetAsync("p_" .. player.UserId)
	end)
	local d = {}
	for k, v in pairs(DEFAULTS) do d[k] = v end
	d.Receipts = {} -- fresh table per player (never share the DEFAULTS table)
	if ok then
		if type(saved) == "table" then
			for k, v in pairs(saved) do
				if DEFAULTS[k] ~= nil then d[k] = v end
			end
			if type(d.Receipts) ~= "table" then d.Receipts = {} end
		end
	else
		d._loadFailed = true
		warn("[DeCero] Load failed for " .. player.Name .. " (progress won't save this session): " .. tostring(err))
	end
	data[player] = d
	player:SetAttribute("SinPartida", ok and type(saved) ~= "table") -- never played before: Streaming starts them without a phone

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, name in ipairs({ "Feria", "Nivel", "Seguidores" }) do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = ls
	end
	ls.Parent = player
	sync(player)
	refreshPasses(player)

	if d.Origin ~= "" then assignTeam(player, true) end
	player:SetAttribute("Loaded", true) -- HUD shows the side picker if Origin is still empty
end

---------------------------------------------------------------------
-- Mission runners (return true when completed)
---------------------------------------------------------------------
local function runRoute(player, job, m)
	local deadline = os.clock() + m.timeLimit
	setTimer(player, m.timeLimit)
	for i, point in ipairs(m.points) do
		setWaypoint(player, point)
		setStatus(player, m.stepText .. " (" .. i .. "/" .. #m.points .. ")")
		local reached = false
		while not reached do
			if active[player] ~= job or not player.Parent then return false end
			if os.clock() > deadline then
				notify(player, "Se acabó el tiempo. Intenta otra vez.")
				return false
			end
			local root = getRoot(player)
			if root and flatDist(root.Position, point) <= CONFIG.WaypointRadius then
				reached = true
			end
			task.wait(0.25)
		end
	end
	return true
end

local function runWork(player, job, m, padPos)
	local elapsed = 0
	local duration = m.duration
	if m.strength and hasPass(player, "VIPGym") then duration = math.ceil(duration / 2) end
	setWaypoint(player, nil)
	while elapsed < duration do
		if active[player] ~= job or not player.Parent then return false end
		local root = getRoot(player)
		if root and flatDist(root.Position, padPos) <= CONFIG.WorkRadius then
			elapsed = elapsed + 1
			setStatus(player, m.stepText .. " " .. math.floor(elapsed / duration * 100) .. "%")
		else
			setStatus(player, "Regresa al área para seguir")
		end
		task.wait(1)
	end
	return true
end

local function payoutFight(player, m)
	local d = data[player]
	local rival = rivalName(d.Origin)
	local first = not d.FightDone
	local scale = first and 1 or 0.2 -- rematches pay less so the fight can't be farmed
	if hasPass(player, "DoubleCash") then scale = scale * 2 end
	local chance = math.min(0.9, 0.35 + d.Strength * 0.05)
	local cash, followers
	if math.random() < chance then
		d.FightWon = true
		cash = math.floor(m.winPay * scale)
		followers = math.floor(m.followers * scale)
		notify(player, "¡Le ganaste a " .. rival .. "! +$" .. cash)
	else
		cash = math.floor(m.losePay * scale)
		followers = math.floor(m.followers * scale / 2)
		notify(player, "Perdiste contra " .. rival .. ". Revancha cuando quieras. +$" .. cash)
	end
	d.FightDone = true
	reward(player, cash, math.floor(m.xp * scale), followers)

	if first then
		d.Stage = "LA"
		sync(player)
		task.delay(2.5, function()
			if player.Parent then
				notify(player, rival .. ": \"Vente a LA, hay que hacer streams juntos.\"")
				notify(player, "Los Ángeles: próximamente")
			end
		end)
	end
end

local function payout(player, m)
	local d = data[player]
	if not d then return end
	if m.type == "fight" then payoutFight(player, m) return end

	local cash = m.pay or 0
	if m.payMin then cash = math.random(m.payMin, m.payMax) end
	local followers = m.followers or 0
	if m.hype then
		cash = math.floor(cash * (1 + math.min(d.Followers / 1000, 2)))
		followers = math.random(m.followersMin, m.followersMax)
	end
	if noPhone(player) then followers = 0 end -- (nobody saw it)
	if m.strength then d.Strength = d.Strength + m.strength end
	local doubled = cash > 0 and hasPass(player, "DoubleCash")
	if doubled then cash = cash * 2 end

	local msg = "¡Misión completada!"
	if cash > 0 then msg = msg .. " +$" .. cash end
	if doubled then msg = msg .. " (x2)" end
	if followers > 0 then msg = msg .. " +" .. followers .. (followers == 1 and " seguidor" or " seguidores") end
	if m.strength then msg = msg .. " +" .. m.strength .. " fuerza (total " .. d.Strength .. ")" end
	notify(player, msg)
	reward(player, cash, m.xp, followers)
	if noPhone(player) and d.Cash >= PHONE_PRICE then notify(player, "Ya te alcanza para tu primer celular: ¡vamos a Cell Connect!") end
	stream("mision", player, cash, true, m.prompt)
end

---------------------------------------------------------------------
-- Truck lots
---------------------------------------------------------------------
local function spawnPickup(player, pad)
	local folder = ServerStorage:FindFirstChild("Vehicles")
	local model = folder and folder:FindFirstChild("OldPickup")
	if not model then
		notify(player, "Troca guardada. (Dev: agrega un modelo 'OldPickup' en ServerStorage > Vehicles)")
		return
	end
	for _, v in ipairs(workspace:GetChildren()) do
		if v:GetAttribute("OwnerUserId") == player.UserId then v:Destroy() end
	end
	local car = model:Clone()
	car:SetAttribute("OwnerUserId", player.UserId)
	car:PivotTo(CFrame.new(pad.Position + Vector3.new(0, 5, 28)))
	car.Parent = workspace
	notify(player, "Tu troca está en la carretera")
end

local function handleShop(player, m, pad)
	local d = data[player]
	if d.OwnsPickup then spawnPickup(player, pad) return end
	if d.Cash < m.price then
		notify(player, "Te faltan $" .. (m.price - d.Cash) .. " para la troca")
		return
	end
	d.Cash = d.Cash - m.price
	d.OwnsPickup = true
	sync(player)
	notify(player, "¡Compraste tu primera troca!")
	spawnPickup(player, pad)
end

---------------------------------------------------------------------
-- Start / cancel
---------------------------------------------------------------------
local function startMission(player, id, pad)
	local m = CONFIG.Missions[id]
	local d = data[player]
	if not m or not d then return end

	if d.Origin == "" then notify(player, "Primero elige tu lado") return end
	if m.side ~= "Neutral" and m.side ~= d.Origin then
		notify(player, "Esta chamba es del otro lado")
		return
	end
	if m.type == "shop" then handleShop(player, m, pad) return end

	local current = active[player]
	if current then
		if current.id == id then
			active[player] = nil
			clearUI(player)
			notify(player, "Misión cancelada")
		else
			notify(player, "Ya tienes una misión activa")
		end
		return
	end

	if m.type == "fight" and not d.ArenaOpen then
		notify(player, "Todavía no te toca. Llega a nivel " .. CONFIG.FightUnlockLevel .. " y fuerza " .. CONFIG.FightUnlockStrength)
		return
	end
	if m.needsPhone and noPhone(player) then
		notify(player, "Primero necesitas un celular. Cómpralo en Cell Connect.")
		return
	end
	if m.minFollowers and d.Followers < m.minFollowers then
		notify(player, "Necesitas " .. m.minFollowers .. " seguidores (tienes " .. d.Followers .. "). Haz streams.")
		return
	end

	local job = { id = id }
	active[player] = job
	if m.type == "fight" then
		notify(player, "¡Pelea contra " .. rivalName(d.Origin) .. "! Quédate en el ring")
	else
		notify(player, "Misión: " .. m.prompt)
	end

	task.spawn(function()
		local done
		stream("enMision", player, true)
		if m.type == "route" then
			done = runRoute(player, job, m)
		else
			done = runWork(player, job, m, pad.Position)
		end
		if done and active[player] == job then
			payout(player, m)
		else
			stream("mision", player, 0, false, m.prompt)
		end
		if active[player] == job then
			active[player] = nil
			clearUI(player)
		end
	end)
end

---------------------------------------------------------------------
-- Without a phone the green light shows the way: to the first job, and into the store once there is money for it
---------------------------------------------------------------------
local led = {} -- [player] = where the light is now
local function closest(tag, attribute, value, to)
	local best, near
	for _, p in ipairs(CollectionService:GetTagged(tag)) do
		if p:IsA("BasePart") and p:GetAttribute(attribute) == value then
			local far = to and flatDist(p.Position, to) or 0
			if not near or far < near then best, near = p, far end
		end
	end
	return best and best.Position
end
local function guide(player)
	local d = data[player]
	if not d or d.Origin == "" or active[player] then led[player] = nil return end
	if not noPhone(player) then
		if led[player] then led[player] = nil setWaypoint(player, nil) end
		return
	end
	local to = d.Cash >= PHONE_PRICE and "tienda" or "chamba"
	if led[player] == to then return end
	local pad = closest("MissionPad", "MissionId", d.Origin == "McAllen" and "a_cell" or "b_cell")
	local place = to == "chamba" and pad or closest("CellConnect", "Ver", "celulares", pad)
	if place then led[player] = to setWaypoint(player, place) end
end
task.spawn(function()
	while true do
		task.wait(1)
		for _, p in ipairs(Players:GetPlayers()) do guide(p) end
	end
end)

---------------------------------------------------------------------
-- Side picker
---------------------------------------------------------------------
event.OnServerEvent:Connect(function(player, kind, side)
	if kind ~= "pickSide" then return end
	local d = data[player]
	if not d or d.Origin ~= "" then return end
	if side ~= "McAllen" and side ~= "Mochis" then return end
	d.Origin = side
	sync(player)
	assignTeam(player, true)
	notify(player, "Ahora eres " .. CONFIG.Titles[side] .. " de " .. CONFIG.TeamNames[side] .. ". ¡A chambear!")
	task.delay(3, function()
		if player.Parent then
			local rival = rivalName(side)
			local rivalSide = side == "McAllen" and "Mochis" or "McAllen"
			notify(player, "Dicen que " .. rival .. " " .. CONFIG.Nicknames[rivalSide] .. " es el mejor del otro lado...")
		end
	end)
	savePlayer(player)
end)

---------------------------------------------------------------------
-- Monetization: shop list, passes, developer product receipts
---------------------------------------------------------------------
-- Shop list for the HUD (titles, descriptions, IDs)
do
	local list = {}
	for _, entry in ipairs(CONFIG.ShopOrder) do
		local src = entry.kind == "pass" and CONFIG.Passes[entry.key] or CONFIG.Products[entry.key]
		if src then
			table.insert(list, { kind = entry.kind, key = entry.key, id = src.id, title = src.title, desc = src.desc, once = src.once == true })
		end
	end
	event:SetAttribute("Shop", HttpService:JSONEncode(list))
end

-- The Cooperacha: whoever makes the four products in the Creator Hub ("Cooperacha 10", "Cooperacha 50", ...) has nothing to paste.
-- The game looks for them when it starts, and until all four are there every ten minutes
local function gift(amount)
	for _, p in pairs(CONFIG.Products) do if p.donate == amount then return p end end
	return nil
end
local function findGifts()
	local ok, err = pcall(function()
		local pages = MarketplaceService:GetDeveloperProductsAsync()
		while true do
			for _, it in ipairs(pages:GetCurrentPage()) do
				local p = gift(Plaza.gift(it.Name))
				if p and p.id == 0 and tonumber(it.ProductId) then p.id, p.price = it.ProductId, it.PriceInRobux end
			end
			if pages.IsFinished then break end
			pages:AdvanceToNextPageAsync()
		end
	end)
	if not ok then warn("[DeCero] Cooperacha: " .. tostring(err)) end
	local there = {}
	for _, n in ipairs(Plaza.GIFTS) do if gift(n).id ~= 0 then table.insert(there, n) end end
	event:SetAttribute("Cooperacha", table.concat(there, ","))
	return #there == #Plaza.GIFTS
end
task.spawn(function()
	while not findGifts() do task.wait(600) end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then return end
	for key, p in pairs(CONFIG.Passes) do
		if p.id == passId then
			passOwned[player] = passOwned[player] or {}
			passOwned[player][key] = true
			player:SetAttribute("Pass_" .. key, true)
			notify(player, "¡Gracias! Pase activado: " .. p.title)
		end
	end
end)

local function findProduct(productId)
	for key, p in pairs(CONFIG.Products) do
		if p.id == productId then return key, p end
	end
	return nil, nil
end

-- Roblox calls this for every developer product purchase, and retries until it returns PurchaseGranted.
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local d = player and data[player]
	if not d or d._loadFailed then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- player left or data not ready; Roblox retries later
	end

	-- Already granted this exact purchase? Don't grant twice. (If it could not be written down then, it has to be now: only what is
	-- saved is really theirs, and only then Roblox may stop asking.)
	for _, id in ipairs(d.Receipts) do
		if id == receipt.PurchaseId then
			if d._unsaved and d._unsaved[id] then
				if not savePlayer(player) then return Enum.ProductPurchaseDecision.NotProcessedYet end
				d._unsaved[id] = nil
			end
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end

	local key, p = findProduct(receipt.ProductId)
	if not p then
		warn("[DeCero] Unknown product ID " .. tostring(receipt.ProductId) .. ". Add it to CONFIG.Products.")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if p.cash then d.Cash = d.Cash + p.cash end
	if p.strength then d.Strength = d.Strength + p.strength end
	if p.pickup then d.OwnsPickup = true end
	if p.once then d.StarterBought = true end
	if p.donate then
		local week = Plaza.week(os.time())
		if d.DonWeek ~= week then d.DonWeek, d.DonWeekSum = week, 0 end
		d.Donated, d.DonWeekSum = (tonumber(d.Donated) or 0) + p.donate, (tonumber(d.DonWeekSum) or 0) + p.donate
	end

	table.insert(d.Receipts, receipt.PurchaseId)
	while #d.Receipts > 50 do table.remove(d.Receipts, 1) end

	local saved = savePlayer(player)
	sync(player)
	checkFightUnlock(player)
	if p.donate then
		-- the wall of the plaza, the bell, the chat (src/server/Plaza)
		local wall = ServerStorage:FindFirstChild("Plaza")
		if wall then task.spawn(function() pcall(function() wall:Invoke("dono", player, p.donate) end) end) end
	else
		notify(player, "¡Gracias! " .. p.title .. " recibido")
	end
	if not saved then
		d._unsaved = d._unsaved or {}
		d._unsaved[receipt.PurchaseId] = true
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried later; the receipt check above prevents double grants
	end
	if p.pickup then notify(player, "Tu troca te espera en el Lote de Trocas") end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

---------------------------------------------------------------------
-- Pads, gates, fight day, players
---------------------------------------------------------------------
local function hookPad(pad)
	local id = pad:GetAttribute("MissionId")
	local m = id and CONFIG.Missions[id]
	local prompt = pad:FindFirstChildOfClass("ProximityPrompt")
	if not m or not prompt then return end
	prompt.ActionText = m.prompt
	if m.place then prompt.ObjectText = m.place end -- (the sign of the spot itself says "Casa")
	prompt.HoldDuration = 0.3
	prompt.Triggered:Connect(function(player)
		startMission(player, id, pad)
	end)
end

for _, pad in ipairs(CollectionService:GetTagged("MissionPad")) do hookPad(pad) end
CollectionService:GetInstanceAddedSignal("MissionPad"):Connect(hookPad)

-- Gates stay solid on the server; the HUD opens them per player
for _, gate in ipairs(CollectionService:GetTagged("BorderGate")) do gate.CanCollide = true end
if #CollectionService:GetTagged("BorderGate") == 0 then
	warn("[DeCero] No border gates found. Run Map Builder v2 first.")
end

local function isFightDay()
	local fd = CONFIG.FightDay
	if fd.force then return true end
	local t = os.date("!*t")
	return t.wday == fd.weekdayUTC and t.hour >= fd.startHourUTC and t.hour < fd.endHourUTC
end

task.spawn(function()
	while true do
		local now = isFightDay()
		if event:GetAttribute("FightDay") ~= now then
			event:SetAttribute("FightDay", now)
			if now then
				for _, p in ipairs(Players:GetPlayers()) do
					notify(p, "¡ES DÍA DE LA PELEA! La arena está abierta. Todos a la frontera.")
				end
			end
		end
		task.wait(30)
	end
end)

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		addNameTag(player, character)
	end)
	loadPlayer(player)
	if player.Character then addNameTag(player, player.Character) end
	-- a new title, or the first thing given for the plaza: over the head at once
	local function again() if player.Character then addNameTag(player, player.Character) end end
	player:GetAttributeChangedSignal("TituloSemana"):Connect(again)
	local pillar = Plaza.pillar(player:GetAttribute("Donado"))
	player:GetAttributeChangedSignal("Donado"):Connect(function()
		local now = Plaza.pillar(player:GetAttribute("Donado"))
		if now ~= pillar then pillar = now again() end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(onPlayerAdded, p) end

Players.PlayerRemoving:Connect(function(player)
	active[player], led[player] = nil, nil
	savePlayer(player)
	for _, v in ipairs(workspace:GetChildren()) do
		if v:GetAttribute("OwnerUserId") == player.UserId then v:Destroy() end
	end
	data[player] = nil
	passOwned[player] = nil
end)

game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do savePlayer(p) end
end)

task.spawn(function()
	while true do
		task.wait(CONFIG.AutosaveSeconds)
		for _, p in ipairs(Players:GetPlayers()) do savePlayer(p) end
	end
end)

---------------------------------------------------------------------
-- Feria hook for other server scripts (Speeding Vibes garage, future shops)
-- ServerStorage.Economia:Invoke("get", player)          -> cash or nil (nil = still loading)
-- ServerStorage.Economia:Invoke("spend", player, amount) -> true / false
-- ServerStorage.Economia:Invoke("add", player, amount)   -> true / false
-- ServerStorage.Economia:Invoke("premio", player, amount, week) -> "pagado" / "ya" (that week was paid before) / false (try again later)
-- ServerStorage.Economia:Invoke("cooperar", player, robux) -> true (Roblox asks the player) / false (no such product yet) / nil
---------------------------------------------------------------------
local econ = ServerStorage:FindFirstChild("Economia")
if econ then econ:Destroy() end
econ = Instance.new("BindableFunction")
econ.Name = "Economia"
econ.OnInvoke = function(action, player, amount, week)
	local d = player and data[player]
	if not d then return nil end
	if action == "premio" then
		-- money and the number of the week are written in one go: paid exactly once, whatever happens in between
		amount, week = math.floor(tonumber(amount) or 0), math.floor(tonumber(week) or 0)
		if d._loadFailed or amount <= 0 or week <= 0 then return false end
		if (tonumber(d.PrizeWeek) or 0) >= week then return "ya" end
		local before = d.PrizeWeek
		d.Cash, d.PrizeWeek = d.Cash + amount, week
		if not savePlayer(player) then
			d.Cash, d.PrizeWeek = d.Cash - amount, before
			return false
		end
		sync(player)
		return "pagado"
	elseif action == "cooperar" then
		if d._loadFailed then return nil end -- (nothing of this visit can be saved: no purchases)
		local p = gift(tonumber(amount))
		if not p or p.id == 0 then return false end
		MarketplaceService:PromptProductPurchase(player, p.id)
		return true
	end
	if action == "get" then return d.Cash end
	amount = math.floor(tonumber(amount) or 0)
	if amount < 0 then return false end
	if action == "spend" then
		if d._loadFailed or d.Cash < amount then return false end
		d.Cash = d.Cash - amount
		sync(player)
		return true
	elseif action == "add" then
		d.Cash = d.Cash + amount
		sync(player)
		return true
	elseif action == "followers" then
		return d.Followers
	elseif action == "addFollowers" then
		d.Followers = d.Followers + amount
		sync(player)
		return true
	elseif action == "ownsPickup" then
		return d.OwnsPickup == true
	end
	return nil
end
econ.Parent = ServerStorage

print("[DeCero] Mission system v4.6 ready: " .. #CollectionService:GetTagged("MissionPad") .. " pads hooked")
