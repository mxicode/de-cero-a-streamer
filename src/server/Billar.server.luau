--[[
  DE CERO A STREAMER - The billar of Los Mochis (server)
  Four tables (tag "MesaBillar" = the cloth; in the same model the balls and the lamp: map edit 016, billar.luau). Against the house, three
  levels, or two players at one table. The rules hang on the wall: whoever has Goods.POOL_WIN balls first wins; a ball in = another
  turn; the white one in = the turn is over, and what fell with it comes back. No bets: a game pays what Goods.POOL says, out of
  the limit per day that all the games share (Streaming, "juego").
  A phone only says angle and strength. Every shot is worked out here (Shared/Stores/Pool) and goes to everybody as a track,
  which the phones play (src/client/Billar). When it is over the balls are put where they lie, for whoever comes by later.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Stores = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores")
local Goods, Pool = require(Stores:WaitForChild("Goods")), require(Stores:WaitForChild("Pool"))

local TAG = "MesaBillar"
local REACH = 17
local TURN = 40        -- seconds for a shot; twice in a row without one = out
local STRIKE = 0.14    -- the cue goes forward (the same in src/client/Billar)
local LOOK = 0.9       -- how long the house takes aim where everybody can see it
local SHORT = 8        -- shots: when a player leaves before that, the other one gets nothing for it
local WHITE = Pool.WHITE
local LEVELS = {}
for _, l in ipairs(Goods.POOL) do LEVELS[l.id] = l end

local remote = Instance.new("RemoteFunction")
remote.Name = "BillarRemote"
remote.Parent = ReplicatedStorage
local event = Instance.new("RemoteEvent")
event.Name = "BillarEvento"
event.Parent = ReplicatedStorage

local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	if ok then return r end
	return nil
end

---------------------------------------------------------------------
-- The tables
---------------------------------------------------------------------
local tables = {} -- [cloth] = { cloth, balls = { parts }, prompt, game }
local at = {}     -- [player] = the game this player is in

-- where every ball lies, in the table's own space: on the cloth, or on the wood in front of whoever has it
local function places(match)
	local list = {}
	for i = 1, WHITE do
		local b = match.balls[i]
		if b then list[i] = Vector3.new(b[1], Pool.R, b[2]) end
	end
	for side = 1, 2 do
		for n, i in ipairs(match.mine[side]) do list[i] = Vector3.new(-4.6 + n * 0.5, 0.4 + Pool.R, side == 1 and 3.17 or -3.17) end
	end
	return list
end
local function lay(T, match)
	local top = T.cloth.CFrame * CFrame.new(0, T.cloth.Size.Y / 2, 0)
	for i, p in pairs(places(match)) do T.balls[i].CFrame = top * CFrame.new(p) end
end
local function dress(T)
	local match = T.match
	T.prompt.Enabled = match == nil or match.waiting == true
	T.prompt.ActionText = match and match.waiting and "Retar a " .. match.who[1].DisplayName or "Jugar"
end
local function hook(cloth)
	if tables[cloth] or not cloth:IsA("BasePart") or not cloth.Parent then return end
	local balls = {}
	for i = 1, WHITE do
		balls[i] = cloth.Parent:FindFirstChild(i == WHITE and "BolaBlanca" or "Bola" .. i)
		if not balls[i] then return end
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "PromptBillar"
	p.ObjectText = "Mesa de billar"
	p.ActionText = "Jugar"
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p.Parent = cloth
	tables[cloth] = { cloth = cloth, balls = balls, prompt = p }
end
for _, p in ipairs(CollectionService:GetTagged(TAG)) do hook(p) end
CollectionService:GetInstanceAddedSignal(TAG):Connect(hook)

local function near(player, T)
	local char = player.Character
	local root, hum = char and char:FindFirstChild("HumanoidRootPart"), char and char:FindFirstChildOfClass("Humanoid")
	return root ~= nil and hum ~= nil and hum.Health > 0 and not hum.SeatPart and (root.Position - T.cloth.Position).Magnitude < REACH
end

---------------------------------------------------------------------
-- A game
---------------------------------------------------------------------
local function tell(match, kind, data)
	for side = 1, 2 do
		local p = match.who[side]
		if p then event:FireClient(p, kind, match.T.cloth, data(side)) end
	end
end
local function name(match, side) return match.who[side] and match.who[side].DisplayName or "LA CASA" end
-- whose turn it is, and how it stands
local function state(match)
	local balls = {}
	for i = 1, WHITE do local b = match.balls[i] balls[i] = b and { b[1], b[2] } or false end
	tell(match, "turno", function(side)
		return { mio = match.turn == side, turno = match.turn, mias = #match.mine[side], suyas = #match.mine[3 - side], otro = name(match, 3 - side), nivel = match.level.id, segundos = TURN, balls = balls, primera = match.shots == 0 }
	end)
end

local function shoot(match, angle, speed, look)
	local side = match.turn
	local r = Pool.shoot(match.balls, angle, speed)
	local from = match.balls[WHITE]
	match.shots += 1
	match.balls = r.balls
	if r.scratch then
		for _, i in ipairs(r.potted) do Pool.spot(match.balls, i) end
		Pool.spot(match.balls, WHITE)
		match.turn = 3 - side
	elseif #r.potted > 0 then
		for _, i in ipairs(r.potted) do table.insert(match.mine[side], i) end
	else match.turn = 3 - side end
	event:FireAllClients("tiro", match.T.cloth, Pool.pack(r.track), { angle = angle, speed = speed, x = from[1], y = from[2], look = look, time = r.time, after = places(match), cayeron = r.scratch and 0 or #r.potted, blanca = r.scratch, lado = side })
	task.wait(look + STRIKE + r.time + 0.35)
	lay(match.T, match)
	if #match.mine[side] >= Goods.POOL_WIN then match.over, match.winner = true, side end
end

local function finish(match)
	local T = match.T
	for side = 1, 2 do
		local p = match.who[side]
		if p then
			local won = match.winner == side
			local pay = won and match.level.pay or #match.mine[side] * Goods.POOL_BALL
			if match.left and match.shots < SHORT then pay = 0 end
			at[p] = nil
			p:SetAttribute("Jugando", nil)
			local r = call("Streaming", "juego", p, pay, { juego = "billar", puntos = #match.mine[side], gano = won }) or {}
			event:FireClient(p, "fin", T.cloth, { gano = won, mias = #match.mine[side], suyas = #match.mine[3 - side], otro = match.names[3 - side], solo = match.left, pagado = r.pagado or 0, queda = r.queda, nivel = match.level.id })
		end
	end
	T.match = nil
	dress(T)
	task.delay(5, function() if not T.match then lay(T, { balls = Pool.rack(), mine = { {}, {} } }) end end) -- ready for the next one
end

local function leave(player)
	local match = at[player]
	at[player] = nil
	player:SetAttribute("Jugando", nil)
	if not match then return end
	if match.waiting then
		match.T.match = nil
		dress(match.T)
		return
	end
	local side = match.who[1] == player and 1 or 2
	match.who[side] = nil
	match.over, match.left = true, true
	match.winner = match.who[3 - side] and 3 - side or nil
end

local function play(match)
	local T = match.T
	match.names = { name(match, 1), name(match, 2) }
	lay(T, match)
	dress(T)
	local calm = 0 -- (the house thinks a little at a time)
	local function rest() if os.clock() - calm > 0.004 then task.wait() calm = os.clock() end end
	while not match.over do
		local side = match.turn
		local player = match.who[side]
		state(match)
		if player then
			match.shot, match.till = nil, os.clock() + TURN + 1.5
			repeat task.wait(0.05) until match.shot or match.over or os.clock() > match.till
			match.till = nil
			if match.over then break end
			if match.shot then
				match.asleep[side] = 0
				shoot(match, match.shot[1], match.shot[2], 0)
			else
				match.asleep[side] += 1
				match.turn = 3 - side
				if match.asleep[side] >= 2 then
					event:FireClient(player, "fuera", T.cloth)
					leave(player)
				end
			end
		else
			task.wait(0.6)
			calm = os.clock()
			local angle, speed = Pool.think(match.balls, match.level, nil, rest, match.shots == 0)
			if not match.over then shoot(match, angle, speed, LOOK) end
		end
	end
	finish(match)
end

local function join(player, cloth, id)
	local T = typeof(cloth) == "Instance" and tables[cloth]
	if not T or at[player] or not near(player, T) then return { ok = false, text = "Acércate más a la mesa" } end
	local match = T.match
	if match then
		if not match.waiting then return { ok = false, text = "Esa mesa ya está ocupada" } end
		match.waiting, match.who[2] = false, player
	else
		local level = type(id) == "string" and LEVELS[id]
		if not level then return { ok = false, text = "" } end
		match = { T = T, level = level, who = { player }, waiting = level.friend, balls = Pool.rack(), mine = { {}, {} }, asleep = { 0, 0 }, turn = 1, shots = 0 }
		T.match = match
	end
	at[player] = match
	player:SetAttribute("Jugando", "billar")
	dress(T)
	if not match.waiting then task.spawn(play, match) end
	return { ok = true, espera = match.waiting or nil }
end

remote.OnServerInvoke = function(player, action, a, b)
	if action == "mesa" then
		local T = typeof(a) == "Instance" and tables[a]
		if not T then return nil end
		return { reta = T.match and T.match.waiting and T.match.who[1] ~= player and T.match.who[1].DisplayName or nil, ocupada = T.match ~= nil and not T.match.waiting }
	elseif action == "jugar" then
		return join(player, a, b)
	elseif action == "tirar" then
		local match = at[player]
		if not match or match.waiting or not match.till or match.shot or match.who[match.turn] ~= player then return false end
		if type(a) ~= "number" or type(b) ~= "number" or a ~= a or b ~= b or math.abs(a) > 100 then return false end
		match.shot = { a, Pool.speed(b) }
		return true
	elseif action == "salir" then
		leave(player)
	end
	return nil
end
Players.PlayerRemoving:Connect(function(player) leave(player) at[player] = nil end)
task.spawn(function()
	while true do
		task.wait(1)
		for player, match in pairs(at) do if not near(player, match.T) then leave(player) end end
	end
end)
