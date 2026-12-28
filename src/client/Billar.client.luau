--[[
  DE CERO A STREAMER - The billar of Los Mochis (client): choosing whom to play against, playing, how it ended, and the balls
  rolling for everybody who is around.
  The server works out every shot (src/server/Billar); here it is only played: the cue goes forward, the balls roll along the
  track, and then lie where the server says. Camera and buttons: Shared/Stores/PoolScreen. The chat stays where it is.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Stores = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores")
local remote = ReplicatedStorage:WaitForChild("BillarRemote", 60)
if not remote then return end
local event = ReplicatedStorage:WaitForChild("BillarEvento", 60)
local Goods, W = require(Stores:WaitForChild("Goods")), require(Stores:WaitForChild("Window"))
local Pool, Screen = require(Stores:WaitForChild("Pool")), require(Stores:WaitForChild("PoolScreen"))

local STRIKE = 0.14 -- the cue goes forward (the same in src/server/Billar)
local WHITE = Pool.WHITE
local GREEN, GOLD = Color3.fromRGB(16, 92, 52), Color3.fromRGB(255, 206, 96)
local LEVELS = {}
for _, l in ipairs(Goods.POOL) do LEVELS[l.id] = l end

local function ask(...)
	local args = table.pack(...)
	local ok, r = pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
	return ok and r or nil
end
local function chat(kind, n)
	local hud = playerGui:FindFirstChild("StreamHUD")
	local voice = hud and hud:FindFirstChild("Dice")
	if voice then voice:Fire(kind, n) end
end

---------------------------------------------------------------------
-- Sounds: on the table, so whoever walks by hears them from there
---------------------------------------------------------------------
local SOUNDS = {
	cue = { "rbxasset://sounds/clickfast.wav", 0.7, 0.8 },
	[Pool.HIT] = { "rbxasset://sounds/clickfast.wav", 0.8, 1.25 },
	[Pool.WALL] = { "rbxasset://sounds/clickfast.wav", 0.4, 0.55 },
	[Pool.HOLE] = { "rbxasset://sounds/clickfast.wav", 0.9, 0.4 },
}
local voices = {} -- [cloth] = { sounds, next }
local function click(cloth, kind, force)
	local s = SOUNDS[kind]
	if not s or force < 0.25 then return end
	local v = voices[cloth]
	if not v then v = { list = {}, next = 1 } voices[cloth] = v end
	local o = v.list[v.next]
	if not o then
		o = W.make("Sound", { Name = "Bolas", RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 12, RollOffMaxDistance = 70 }, cloth)
		v.list[v.next] = o
	end
	v.next = v.next % 8 + 1
	o.SoundId, o.Volume, o.PlaybackSpeed = s[1], s[2] * math.clamp(force / 9, 0.06, 1), s[3] * (0.95 + 0.1 * math.random())
	o:Play()
end

---------------------------------------------------------------------
-- A shot, for everybody
---------------------------------------------------------------------
local shows = {} -- [cloth] = the shot that is rolling there
local screen    -- (below)
local here      -- the table I am at: { cloth, level, ... }
local later = {} -- what the server said about my table while a shot was still rolling
local function partsOf(cloth)
	local list = {}
	for i = 1, WHITE do
		list[i] = cloth.Parent and cloth.Parent:FindFirstChild(i == WHITE and "BolaBlanca" or "Bola" .. i)
		if not list[i] then return nil end
	end
	return list
end
local function lay(cloth, parts, after)
	local top = cloth.CFrame * CFrame.new(0, cloth.Size.Y / 2, 0)
	for i, p in pairs(after) do if parts[i] then parts[i].CFrame = top * CFrame.new(p) end end
end
local cues = {} -- (the ones nobody uses right now)
local function endShow(cloth)
	local s = shows[cloth]
	shows[cloth] = nil
	if not s then return end
	s.cue:hide()
	table.insert(cues, s.cue)
	if cloth.Parent then lay(cloth, s.parts, s.after) end
	if here and here.cloth == cloth and s.lado then
		local mine = s.lado == here.side
		if s.blanca then screen:shout("SE FUE LA BLANCA", Color3.fromRGB(255, 120, 90)) chat("billarmal", 2)
		elseif s.cayeron > 0 then
			screen:shout(s.cayeron > 1 and "¡" .. s.cayeron .. " DE UN TIRO!" or "¡ADENTRO!", mine and GOLD or Color3.fromRGB(230, 230, 235))
			if mine then chat("billar", s.cayeron > 1 and 4 or 2) end
		elseif mine and math.random() < 0.4 then chat("billarmal", 1) end
	end
end
local function startShow(cloth, bytes, d)
	if typeof(cloth) ~= "Instance" or not cloth.Parent then return end -- (that table is too far away to be here)
	if shows[cloth] then endShow(cloth) end
	local parts = partsOf(cloth)
	if not parts then return end
	if here and here.cloth == cloth then screen:rest("") end
	shows[cloth] = { play = Pool.player(Pool.unpack(bytes)), parts = parts, t = -(d.look + STRIKE), look = d.look, time = d.time, after = d.after, falls = {}, cue = table.remove(cues) or Screen.cue(), angle = d.angle, speed = d.speed, x = d.x, y = d.y, lado = d.lado, cayeron = d.cayeron, blanca = d.blanca }
end
local function rollOn(cloth, s, dt)
	if not cloth.Parent then shows[cloth] = nil s.cue:hide() return end
	s.t += dt
	local back = Screen.PULL * math.clamp((s.speed - Pool.SOFT) / (Pool.HARD - Pool.SOFT), 0, 1) ^ (1 / 1.7)
	if s.t < 0 then
		-- pulled back while it takes aim, then forward
		local pull = s.t < -STRIKE and (s.look > 0 and math.clamp((s.t + STRIKE + s.look) / (s.look * 0.8), 0, 1) or 1) or -s.t / STRIKE
		s.cue:set(cloth, s.x, s.y, s.angle, Screen.REST + back * pull)
		return
	end
	if not s.hit then s.hit = true click(cloth, "cue", 3 + s.speed / 3) end
	if s.t < 0.35 then s.cue:set(cloth, s.x, s.y, s.angle, Pool.R - 0.1 + s.t * 0.6) else s.cue:hide() end
	local top = cloth.CFrame * CFrame.new(0, cloth.Size.Y / 2 + Pool.R, 0)
	s.play(s.t, function(i, x, y)
		if not s.falls[i] then s.parts[i].CFrame = top * CFrame.new(x, 0, y) end
	end, function(kind, i, x, y, force)
		if kind == Pool.HOLE then s.falls[i] = { t = 0, x = x, y = y, from = top:PointToObjectSpace(s.parts[i].CFrame.Position) } click(cloth, kind, math.max(force, 4))
		elseif kind ~= 0 then click(cloth, kind, force) end
	end)
	for i, f in pairs(s.falls) do -- into the pocket and down
		f.t += dt
		local a, down = math.min(1, f.t / 0.1), math.clamp((f.t - 0.05) / 0.2, 0, 1)
		s.parts[i].CFrame = top * CFrame.new(f.from.X + (f.x - f.from.X) * a, -0.6 * down * down, f.from.Z + (f.y - f.from.Z) * a)
	end
	if s.t > s.time + 0.05 then endShow(cloth) end
end

---------------------------------------------------------------------
-- The window: against whom, waiting, how it ended
---------------------------------------------------------------------
local w = W.new({ name = "BillarVentana", title = "BILLAR", color = GREEN, w = 760, h = 480, logo = 220, beside = true, ink = GOLD })
local begin
local function clear() for _, o in ipairs(w.body:GetChildren()) do o:Destroy() end end
local function showChoice(cloth, says)
	clear()
	w.panel.Visible = true
	W.text(w.body, "Pregunta", "¿Contra quién juegas?", 0, 0, w.W, 34, 24, W.WHITE, "c", Enum.Font.GothamBlack)
	for i, l in ipairs(Goods.POOL) do
		local x = 12 + (i - 1) * 186
		local card = W.box(w.body, l.id, x, 46, 178, 262, W.CARD, 12)
		W.text(card, "Nombre", l.friend and "UN AMIGO" or l.name, 8, 14, 162, 30, 23, W.WHITE, "c", Enum.Font.GothamBlack)
		W.text(card, "Texto", l.text, 12, 52, 154, 74, 16, W.GREY, "c")
		W.text(card, "Ganas", "Si ganas", 8, 132, 162, 20, 14, W.GREY, "c")
		W.text(card, "Pago", Goods.money(l.pay), 8, 152, 162, 34, 27, W.GREEN, "c", Enum.Font.GothamBlack)
		W.button(card, "Jugar", "JUGAR", 12, 196, 154, 54, l.color, function() begin(cloth, l.id) end, 19)
	end
	W.text(w.body, "Reglas", "Gana quien meta 5 bolas primero. Si metes una, sigues tú.", 12, 318, w.W - 24, 24, 17, W.WHITE, "c")
	W.text(w.body, "Como", says or "Arrastra en la mesa para apuntar. Jala la barra y suelta para tirar.", 12, 346, w.W - 24, 44, 17, says and W.AMBER or GOLD, "c")
end
local function showWait()
	clear()
	w.panel.Visible = true
	W.text(w.body, "Pregunta", "Esperando a tu rival...", 0, 96, w.W, 40, 30, GOLD, "c", Enum.Font.GothamBlack)
	W.text(w.body, "Texto", "Dile a un amigo que venga a esta mesa y toque RETAR.", 60, 150, w.W - 120, 60, 20, W.WHITE, "c")
	W.button(w.body, "Cancelar", "CANCELAR", w.W / 2 - 130, 250, 260, 64, W.CARD2, function() w:close() end, 22)
end
local function showEnd(d)
	clear()
	w.panel.Visible = true
	local won = d.gano
	W.text(w.body, "Titulo", d.solo and "TU RIVAL SE FUE" or won and "¡GANASTE!" or "GANÓ " .. string.upper(d.otro or "LA CASA"), 10, 24, w.W - 20, 58, 46, won and GOLD or W.WHITE, "c", Enum.Font.GothamBlack)
	W.text(w.body, "Marcador", d.mias .. " - " .. d.suyas, 0, 96, w.W, 56, 44, W.WHITE, "c", Enum.Font.GothamBlack)
	local pay = d.pagado > 0 and "+" .. Goods.money(d.pagado) .. " de tus viewers" or d.queda == 0 and "Hoy ya ganaste los " .. Goods.money(Goods.GAMES_A_DAY) .. " de los juegos" or won and "" or "¡La siguiente es tuya!"
	W.text(w.body, "Pago", pay, 0, 166, w.W, 36, 25, d.pagado > 0 and W.GREEN or W.GREY, "c", Enum.Font.GothamBlack)
	local cloth = here.cloth
	W.button(w.body, "Otra", won and "OTRA MESA" or "LA REVANCHA", w.W / 2 - 256, 250, 246, 76, W.GREEN, function() begin(cloth, d.nivel) end, 25)
	W.button(w.body, "Salir", "SALIR", w.W / 2 + 10, 250, 246, 76, W.CARD2, function() w:close() end, 25)
	W.button(w.body, "Nivel", "CAMBIAR DE RIVAL", w.W / 2 - 150, 340, 300, 44, W.CARD, function() showChoice(cloth) end, 17)
end

---------------------------------------------------------------------
-- A game
---------------------------------------------------------------------
screen = Screen.new(function(angle, power) ask("tirar", angle, power) end)
screen.onLeave = function() w:close() end

local busy = false
begin = function(cloth, id)
	if busy then return end
	busy = true
	here = here or { cloth = cloth }
	here.cloth, here.playing = cloth, true
	table.clear(later)
	local r = ask("jugar", cloth, id)
	busy = false
	if not w.isOpen then if r and r.ok then ask("salir") end return end
	if not r or not r.ok then
		here.playing = false
		showChoice(cloth, r and r.text or "Inténtalo otra vez")
	elseif r.espera then showWait() end
end
local function onTurn(d)
	if not screen.on then screen:open(here.cloth) end
	w.panel.Visible = false
	screen:veil(false)
	here.side = d.mio and d.turno or 3 - d.turno
	here.level = LEVELS[d.nivel]
	screen:score(d.mias, d.suyas, string.upper(d.otro), d.mio)
	here.till = d.mio and os.clock() + d.segundos or nil
	if d.mio then
		screen:turn(d.balls, here.level.line)
		if d.primera then screen:shout("Arrastra para apuntar.\nJala la barra y suelta.", W.WHITE, 4) end
	else screen:rest("TIRA " .. string.upper(d.otro)) end
end
local function onEnd(d)
	here.playing, here.till = false, nil
	screen:rest("")
	screen:veil(true)
	if d.gano then chat("billar", 3) end
	showEnd(d)
end
local HEARD = {
	turno = onTurn,
	fin = onEnd,
	fuera = function() w:close() W.hint("Tardaste mucho en tirar: la mesa ya está libre") end,
}
event.OnClientEvent:Connect(function(kind, cloth, a, b)
	if kind == "tiro" then startShow(cloth, a, b) return end
	if not here or cloth ~= here.cloth or not here.playing or not HEARD[kind] then return end
	table.insert(later, { kind, a })
end)

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 1 / 10)
	for cloth, s in pairs(shows) do rollOn(cloth, s, dt) end
	if not here then return end
	-- what the server says about my table counts when the balls lie still here too
	while here and later[1] and not shows[here.cloth] do
		local l = table.remove(later, 1)
		HEARD[l[1]](l[2])
	end
	screen:update(dt)
	if here and here.till and screen.mine then
		local left = math.max(0, math.ceil(here.till - os.clock()))
		screen:status("TU TURNO · " .. left, left <= 10 and W.AMBER or W.WHITE)
	end
end)

w.onClose = function()
	local was = here
	here = nil
	table.clear(later)
	screen:close()
	clear()
	if was and was.playing then task.spawn(ask, "salir") end
end
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local cloth = prompt.Parent
	if prompt.Name ~= "PromptBillar" or not cloth or not CollectionService:HasTag(cloth, "MesaBillar") or w.isOpen then return end
	if W.seated() then W.hint("Bájate del vehículo para jugar") return end
	local r = ask("mesa", cloth)
	if not r or r.ocupada then W.hint("Esa mesa ya está ocupada") return end
	if not w:open() then return end
	here = { cloth = cloth }
	showChoice(cloth)
	if r.reta then begin(cloth) end -- somebody waits here for a rival: right away
end)
