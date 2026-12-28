--[[
  DE CERO A STREAMER - The screen of the little games (client): start, playing, how it went
  Opens at the machines of the arcade and at the two tables of the restaurants (tag "ArcadeCabinet", attribute Juego), next to
  the chat, which goes on while one plays. The games are the modules in Shared/Stores/Games (see Kit there); points, money
  and records: src/server/Juegos.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Stores = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores")
local Goods, W = require(Stores:WaitForChild("Goods")), require(Stores:WaitForChild("Window"))
local Games = Stores:WaitForChild("Games")
local Kit = require(Games:WaitForChild("Kit"))
local remote = ReplicatedStorage:WaitForChild("JuegosRemote", 60)
if not remote then return end

local w = W.new({ name = "JuegosVentana", title = "ARCADE", color = Goods.GAMES.trafico.color, w = 760, h = 480, logo = 280, beside = true })
local points = W.text(w.panel, "Puntos", "0", 306, 9, 170, 36, 27, Kit.GOLD, "l", Enum.Font.GothamBlack)
local right = W.text(w.panel, "Derecha", "", 476, 9, 214, 36, 23, W.WHITE, "r", Enum.Font.GothamBlack)

local id, info, module, running, canvas -- what is on the screen
local playing, over = false, false
local ticket, best = nil, 0
local finger -- the touch (or the mouse button) that holds something
local pops = {}
local beeps, nextBeep = {}, 1
local lastCheer = -99
local open = 0 -- counts, so a late answer of the server does not land in another game

---------------------------------------------------------------------
-- What the games ask for
---------------------------------------------------------------------
local g = { W = Kit.W, H = Kit.H }
function g.pop(_, text, x, y, color, size)
	local l = Kit.text(canvas, "Pop", text, x, y, 420, (size or 26) * 1.4, size or 26, color, 20)
	l.TextStrokeTransparency = 0.3
	table.insert(pops, { l = l, x = x, y = y, t = 0 })
end
function g.beep(_, pitch)
	local s = beeps[nextBeep]
	if not s then
		s = Kit.make("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.3 }, w.gui)
		beeps[nextBeep] = s
	end
	nextBeep = nextBeep % 5 + 1
	s.PlaybackSpeed = pitch or 1
	s:Play()
end
function g.cheer(_, kind, n)
	if os.clock() - lastCheer < 4 then return end
	lastCheer = os.clock()
	local hud = playerGui:FindFirstChild("StreamHUD")
	local voice = hud and hud:FindFirstChild("Dice")
	if voice then voice:Fire(kind, n) end
end

---------------------------------------------------------------------
-- Start and end: a card over the game
---------------------------------------------------------------------
local card
local function clear() if card then card:Destroy() card = nil end end
local function cover(name)
	clear()
	card = Kit.make("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 30 }, canvas)
	return card
end
local function line(text, y, size, color) return Kit.text(card, "Linea", text, Kit.W / 2, y, Kit.W - 40, size * 1.35, size, color, 31) end
local function bigButton(name, text, x, wide, color, tap)
	local b = W.button(card, name, text, x - wide / 2, 306, wide, 76, color, tap, 28)
	b.ZIndex = 31
	return b
end

local function build() -- the first picture of the game, standing still
	for _, o in ipairs(canvas:GetChildren()) do if not o:IsA("UICorner") then o:Destroy() end end
	card, pops, finger = nil, {}, nil
	running = module.new(g)
	points.Text, right.Text = "0", running.right or ""
end
local begin
local function showStart()
	build()
	cover("Inicio")
	line(module.icon, 78, 84)
	line(info.name, 156, 40, Kit.GOLD)
	local how = line(module.how, 214, 23)
	how.Size, how.TextWrapped = UDim2.fromOffset(620, 60), true
	line(best > 0 and "Tu mejor de la semana: " .. best or "Gana feria según tus puntos", 268, 20, Color3.fromRGB(190, 220, 255))
	bigButton("Jugar", "JUGAR", Kit.W / 2, 280, W.GREEN, begin)
end
local function showEnd(r)
	cover("Fin")
	local title = running.won and "¡GANASTE!" or (running.won == false and "GANÓ LA MÁQUINA" or (running.burnt and "¡TE ENCHILASTE!" or "¡FIN!"))
	line(title, 62, 46, running.won == false and Kit.WHITE or Kit.GOLD)
	line(running.score .. " puntos", 126, 38)
	local pay = line("Contando...", 184, 30, Color3.fromRGB(190, 192, 200))
	local extra = line("", 236, 24, Kit.GOLD)
	bigButton("Otra", "OTRA VEZ", Kit.W / 2 - 126, 236, W.GREEN, function() build() begin() end)
	bigButton("Salir", "SALIR", Kit.W / 2 + 126, 236, W.CARD2, function() w:close() end)
	return function(answer)
		if answer and answer.pagado > 0 then
			pay.Text, pay.TextColor3 = "+" .. Goods.money(answer.pagado) .. " de tus viewers", Kit.GREEN
			g:beep(1.6)
		elseif answer and answer.queda == 0 then pay.Text = "Hoy ya ganaste los " .. Goods.money(Goods.GAMES_A_DAY) .. " de los juegos"
		else pay.Text = running.score > 0 and "Esta vez no hubo feria" or "¡La siguiente sale mejor!" end
		if answer and answer.record then extra.Text = "🏆 ¡TU RÉCORD DE LA SEMANA!" elseif answer and (answer.mejor or 0) > 0 then extra.Text = "Tu mejor de la semana: " .. answer.mejor end
		best = answer and answer.mejor or best
	end
end

begin = function()
	clear()
	playing, over, ticket = true, false, nil
	local my = open
	g:beep(1.3)
	task.spawn(function()
		local ok, r = pcall(function() return remote:InvokeServer("empezar", id) end)
		if ok and type(r) == "table" and my == open then ticket = r.ticket end
	end)
end
local function ended()
	playing, over = false, true
	finger = nil
	local tell, my, game_ = showEnd(), open, running
	task.spawn(function()
		local ok, r = pcall(function() return ticket and remote:InvokeServer("fin", ticket, game_.score, game_.won) end)
		if my == open and running == game_ and over then tell(ok and type(r) == "table" and r or nil) end
	end)
end

---------------------------------------------------------------------
-- Fingers, mouse, keys
---------------------------------------------------------------------
local function point(position)
	local at, size = canvas.AbsolutePosition, canvas.AbsoluteSize
	if size.X < 1 then return 0, 0 end
	return (position.X - at.X) / size.X * Kit.W, (position.Y - at.Y) / size.Y * Kit.H
end
local function onPress(input)
	if not playing or (input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
	finger = input
	running:press(point(input.Position))
end
UserInputService.InputChanged:Connect(function(input)
	if playing and input.UserInputType == Enum.UserInputType.MouseMovement and running.move then running:move(point(input.Position)) end
end)
UserInputService.InputBegan:Connect(function(input) if playing and input.KeyCode ~= Enum.KeyCode.Unknown and running.key then running:key(input.KeyCode.Name, true) end end)
UserInputService.InputEnded:Connect(function(input) if playing and input.KeyCode ~= Enum.KeyCode.Unknown and running.key then running:key(input.KeyCode.Name, false) end end)

RunService.Heartbeat:Connect(function(dt)
	if not w.isOpen then return end
	dt = math.min(dt, 1 / 20)
	for i = #pops, 1, -1 do
		local p = pops[i]
		p.t += dt
		if p.t > 0.75 or not p.l.Parent then
			p.l:Destroy()
			table.remove(pops, i)
		else
			Kit.at(p.l, p.x, p.y - 46 * p.t)
			p.l.TextTransparency = math.max(0, p.t * 2.6 - 0.95)
		end
	end
	if not playing then return end
	if finger then
		if finger.UserInputState == Enum.UserInputState.End or finger.UserInputState == Enum.UserInputState.Cancel then
			finger = nil
		elseif running.move and finger.UserInputType == Enum.UserInputType.Touch then running:move(point(finger.Position)) end
	end
	local done = running:update(dt)
	points.Text = tostring(running.score)
	right.Text = running.right or ""
	if done then ended() end
end)

---------------------------------------------------------------------
-- At a machine
---------------------------------------------------------------------
w.onClose = function()
	open += 1
	if playing then task.spawn(function() pcall(function() remote:InvokeServer("salir") end) end) end
	playing, over, card = false, false, nil
	if canvas then canvas:Destroy() canvas = nil end
	pops = {}
end
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local part = prompt.Parent
	if prompt.Name ~= "PromptJuego" or not part or not CollectionService:HasTag(part, "ArcadeCabinet") then return end
	local want = part:GetAttribute("Juego")
	if not Goods.GAMES[want] or w.isOpen then return end
	id, info = want, Goods.GAMES[want]
	module = require(Games:WaitForChild(info.module))
	if not w:open() then
		if W.seated() then W.hint("Bájate del vehículo para jugar") end
		return
	end
	open += 1
	local my = open
	w:head(info.name, info.color)
	canvas = Kit.make("TextButton", { Name = "Juego", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(Kit.W, Kit.H), BackgroundColor3 = W.CARD, BorderSizePixel = 0, ClipsDescendants = true }, w.body)
	W.round(canvas, 10)
	canvas.InputBegan:Connect(onPress)
	g.canvas, best = canvas, 0
	showStart()
	local ok, r = pcall(function() return remote:InvokeServer("ver", want) end)
	if ok and type(r) == "table" and my == open and card and card.Name == "Inicio" and r.mejor > 0 then best = r.mejor showStart() end
end)
