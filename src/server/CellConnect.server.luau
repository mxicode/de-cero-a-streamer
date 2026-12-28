--[[
  DE CERO A STREAMER - Cell Connect (server): the store on both sides where everybody buys the first phone, better ones, and
  the gear to stream with. What there is and what it costs: Shared/Stores/Goods. What a player has is kept by Streaming (it
  is part of the stream's save); the window is CellConnect in src/client.
  The furniture one can look at has the tag "CellConnect" (attribute Ver = "celulares" or "equipo").
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Goods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores"):WaitForChild("Goods"))

local TAG = "CellConnect"
local REACH = 24 -- studs from the furniture: that far one can be with the window open

local remote = Instance.new("RemoteFunction")
remote.Name = "CellConnectRemote"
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
	if not part:IsA("BasePart") or part:FindFirstChild("PromptCell") then return end
	local p = Instance.new("ProximityPrompt")
	p.Name = "PromptCell"
	p.ObjectText = "Cell Connect"
	p.ActionText = part:GetAttribute("Ver") == "equipo" and "Ver equipo para stream" or "Ver celulares"
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 11
	p.RequiresLineOfSight = false
	p.Parent = part
end
for _, p in ipairs(CollectionService:GetTagged(TAG)) do hook(p) end
CollectionService:GetInstanceAddedSignal(TAG):Connect(hook)

local function near(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	for _, p in ipairs(CollectionService:GetTagged(TAG)) do
		if p:IsA("BasePart") and (p.Position - root.Position).Magnitude < REACH + p.Size.Magnitude / 2 then return true end
	end
	return false
end

-- the owner of the game (or of its group) can look at it as somebody new
local function owner(player)
	if game.CreatorType == Enum.CreatorType.User then return player.UserId == game.CreatorId end
	local ok, rank = pcall(function() return player:GetRankInGroup(game.CreatorId) end)
	return ok and rank == 255
end
local owners = {}
local function isOwner(player)
	if owners[player] == nil then owners[player] = owner(player) end
	return owners[player]
end

local function state(player)
	local has = call("Streaming", "equipo", player)
	if not has then return nil end
	return { tel = has.tel, equipo = has.equipo, prueba = has.prueba, cash = call("Economia", "get", player) or 0, dueno = isOwner(player) }
end

local busy = {}
local function answer(player, ok, msg, big) return { ok = ok, msg = msg, big = big, state = state(player) } end
local function buy(player, what, level)
	local has = call("Streaming", "equipo", player)
	if not has then return answer(player, false, "Tu partida todavía se está cargando. Intenta en un momento.") end
	if not near(player) then return answer(player, false, "Acércate al mostrador de Cell Connect") end
	level = math.floor(tonumber(level) or 0)
	local price, name
	if what == "tel" then
		local phone = Goods.PHONES[level]
		if not phone then return answer(player, false, "Ese celular no existe") end
		if level <= has.tel then return answer(player, false, "Ya tienes uno igual o mejor") end
		price, name = phone.price, phone.name
	else
		local piece = type(what) == "string" and Goods.GEAR[what]
		if not piece or not piece.price[level] then return answer(player, false, "Eso no lo tenemos") end
		if has.tel == 0 then return answer(player, false, "Primero compra un celular") end
		if level ~= (tonumber(has.equipo[what]) or 0) + 1 then return answer(player, false, "Los niveles van uno por uno") end
		price, name = piece.price[level], piece.name .. " nivel " .. level
	end
	-- (looking at it as somebody new, the owner pays nothing)
	if not has.prueba then
		local cash = call("Economia", "get", player)
		if not cash then return answer(player, false, "Tu partida todavía se está cargando. Intenta en un momento.") end
		if cash < price then return answer(player, false, "Te faltan " .. Goods.money(price - cash)) end
		if not call("Economia", "spend", player, price) then return answer(player, false, "No se pudo cobrar. Intenta otra vez.") end
	end
	local done
	if what == "tel" then done = call("Streaming", "ponTelefono", player, level) else done = call("Streaming", "ponEquipo", player, what, level) end
	if not done then
		if not has.prueba then call("Economia", "add", player, price) end
		return answer(player, false, "No se pudo entregar. No se te cobró nada.")
	end
	if what == "tel" and has.tel == 0 then return answer(player, true, "¡Ya tienes celular! Estás EN VIVO.", true) end
	return answer(player, true, "¡Listo! " .. name .. " es tuyo")
end

remote.OnServerInvoke = function(player, action, what, level)
	if busy[player] then return nil end -- (one thing at a time: two fast taps do not buy twice)
	busy[player] = true
	local ok, r = pcall(function()
		if action == "ver" then return state(player)
		elseif action == "comprar" then return buy(player, what, level)
		elseif action == "nuevo" and isOwner(player) then
			if call("Streaming", "prueba", player) then return answer(player, true, "Así lo ve alguien nuevo. No se guarda nada de esto.") end
			return answer(player, false, "Ya estás viendo el juego como alguien nuevo")
		end
		return nil
	end)
	busy[player] = nil
	return ok and r or nil
end
Players.PlayerRemoving:Connect(function(player) busy[player], owners[player] = nil, nil end)
