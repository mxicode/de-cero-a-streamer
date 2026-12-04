--[[
  DE CERO A STREAMER - Stream HUD (LocalScript) v2.2  -  LIVE CHAT THAT FEELS REAL
  WHERE IT GOES: StarterPlayer > StarterPlayerScripts, replace the "StreamHUD" LocalScript with this.
  Talks to the Streaming server Script (ReplicatedStorage > StreamRemote).

  ON SCREEN (top-left): ● EN VIVO + viewers, level + followers bar, live chat, donations,
  and the "De Cero a Streamer · @you" watermark, so every clip people post advertises the game.

  CONTROLS
   📹 CLIP  (or key C)  record up to 30 s, tap again to stop. Then COMPARTIR or GUARDAR.
   AUTO                 starts a clip by itself at hype spots (ramps, burnout pit, drag strip, missions).
   💬                   chat on/off
   —                    shrink the stream panel to a small pill

  v2.2: EN VIVO panel 35% bigger, chat runs top-down (newest on top), messages stay until pushed out,
        chat never goes quiet (new message every 1-3.5 s).
  v2.1: chat is bigger: wider, larger text, up to 12 messages, fills the left side above the steering.
  v2 CHAT (what changed)
   - Regulars with their own color, and some are MODS (🔧) or SUBS (⭐). Same people keep coming back.
   - Viewers talk to YOU by name (@you) and those messages stand out.
   - It reacts to where you are (Aduana, arrancones, taller, auto center, cancha, iglesia),
     what you drive, how fast, crashes, jumps, missions, level ups, donations and soccer goals.
   - Reactions come in waves, not all at once: one person says it, then others pile on (F F F, W W W, 🔥🔥).
   - Typos, lowercase, no accents, "jajaja" stretching, English + Spanish mixed.
   - Never repeats the same line twice in a row; new fake viewers show up, "X se unió", "X te siguió".
   - Chat speed follows viewers and hype. Busy when you do wild stuff, slow when you stand still.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CaptureService = nil
pcall(function() CaptureService = game:GetService("CaptureService") end)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("StreamRemote")

local LEVELS = {
	{ 0, "Cero" }, { 100, "Nuevo" }, { 500, "Chiquito" }, { 2000, "Emergente" }, { 7500, "Conocido" },
	{ 25000, "Influencer" }, { 75000, "Famoso" }, { 200000, "Estrella" }, { 500000, "Leyenda" },
}
local RED = Color3.fromRGB(230, 36, 48)
local BG = Color3.fromRGB(12, 12, 16)
local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 172, 180)
local GOLD = Color3.fromRGB(255, 200, 50)
local GREEN = Color3.fromRGB(60, 220, 120)
local PURPLE = Color3.fromRGB(150, 90, 255)

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function short(n)
	n = math.floor(n or 0)
	if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
	if n >= 10000 then return string.format("%.0fK", n / 1000) end
	if n >= 1000 then return string.format("%.1fK", n / 1000) end
	return tostring(n)
end
local function comma(n)
	local s = tostring(math.floor(n or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if s:sub(1, 1) == "," then s = s:sub(2) end
	return s
end

---------------------------------------------------------------------
-- Screen
---------------------------------------------------------------------
local gui = new("ScreenGui", { Name = "StreamHUD", ResetOnSpawn = false, DisplayOrder = 4, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)

-- watermark (shows in every clip)
local mark = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(360, 22),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = WHITE,
	TextTransparency = 0.25, TextStrokeTransparency = 0.5, Text = "DE CERO A STREAMER · @" .. player.Name,
}, gui)

-- main panel
local panel = new("Frame", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(236, 92), BackgroundColor3 = BG, BackgroundTransparency = 0.3 }, gui)
corner(panel, 10)
local live = new("TextLabel", { Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(84, 22), BackgroundColor3 = RED, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE, Text = "● EN VIVO" }, panel)
corner(live, 6)
local viewersLbl = new("TextLabel", { Position = UDim2.fromOffset(98, 7), Size = UDim2.fromOffset(80, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "👁 0" }, panel)
local hypeBg = new("Frame", { Position = UDim2.fromOffset(180, 15), Size = UDim2.fromOffset(48, 6), BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0 }, panel)
corner(hypeBg, 3)
local hypeFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 120, 40), BorderSizePixel = 0 }, hypeBg)
corner(hypeFill, 3)
new("TextLabel", { Position = UDim2.fromOffset(180, 2), Size = UDim2.fromOffset(48, 12), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = GREY, Text = "HYPE" }, panel)
local levelLbl = new("TextLabel", { Position = UDim2.fromOffset(8, 33), Size = UDim2.fromOffset(150, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "Nivel 1 · Cero" }, panel)
local folLbl = new("TextLabel", { Position = UDim2.fromOffset(130, 33), Size = UDim2.fromOffset(98, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right, Text = "0 seg." }, panel)
local barBg = new("Frame", { Position = UDim2.fromOffset(8, 52), Size = UDim2.fromOffset(220, 5), BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0 }, panel)
corner(barBg, 3)
local barFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, barBg)
corner(barFill, 3)

local function button(text, x, w, col)
	local b = new("TextButton", { Position = UDim2.fromOffset(x, 62), Size = UDim2.fromOffset(w, 24), BackgroundColor3 = col or Color3.fromRGB(40, 40, 50), AutoButtonColor = true, Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = WHITE, Text = text }, panel)
	corner(b, 6)
	return b
end
local clipBtn = button("📹 CLIP", 8, 78, RED)
local autoBtn = button("AUTO ✓", 90, 62)
local chatBtn = button("💬", 156, 34)
local miniBtn = button("—", 194, 34)

-- mini pill (when the panel is shrunk)
local pill = new("TextButton", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(110, 26), BackgroundColor3 = RED, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE, Text = "● 0", Visible = false }, gui)
corner(pill, 8)

-- live chat
local chat = new("Frame", { Position = UDim2.fromOffset(10, 106), Size = UDim2.fromOffset(290, 260), BackgroundTransparency = 1, ClipsDescendants = true }, gui)
new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Top, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, chat)

-- donation banner
local don = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 118), Size = UDim2.fromOffset(340, 44),
	BackgroundColor3 = PURPLE, Font = Enum.Font.GothamBlack, TextSize = 17, TextColor3 = WHITE, TextWrapped = true, Visible = false, Text = "",
}, gui)
corner(don, 10)

-- big center banner (level up, rewards)
local big = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(420, 70),
	BackgroundColor3 = BG, BackgroundTransparency = 0.15, Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = GOLD, TextWrapped = true, Visible = false, Text = "",
}, gui)
corner(big, 12)

-- clip ready card
local card = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.fromOffset(300, 112), BackgroundColor3 = BG, BackgroundTransparency = 0.1, Visible = false }, gui)
corner(card, 12)
new("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(276, 24), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 17, TextColor3 = WHITE, Text = "🎬 ¡Clip listo!" }, card)
new("TextLabel", { Position = UDim2.fromOffset(12, 32), Size = UDim2.fromOffset(276, 30), BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = GREY, TextWrapped = true, Text = "Súbelo a TikTok: quien entre al juego con tu link cuenta como TU referido." }, card)
local shareBtn = new("TextButton", { Position = UDim2.fromOffset(12, 70), Size = UDim2.fromOffset(130, 32), BackgroundColor3 = RED, Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = WHITE, Text = "📤 COMPARTIR" }, card)
corner(shareBtn, 8)
local saveBtn = new("TextButton", { Position = UDim2.fromOffset(148, 70), Size = UDim2.fromOffset(100, 32), BackgroundColor3 = Color3.fromRGB(40, 40, 50), Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = WHITE, Text = "💾 GUARDAR" }, card)
corner(saveBtn, 8)
local closeBtn = new("TextButton", { Position = UDim2.fromOffset(254, 70), Size = UDim2.fromOffset(34, 32), BackgroundColor3 = Color3.fromRGB(40, 40, 50), Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = WHITE, Text = "✕" }, card)
corner(closeBtn, 8)

-- smaller on phones (the EN VIVO panel stays bigger: PANEL_BIG)
local PANEL_BIG = 1.35
local scaled = { mark, panel, pill, chat, don, big, card }
local scales = {}
for _, o in ipairs(scaled) do scales[o] = new("UIScale", { Scale = 1 }, o) end
local function rescale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local k = math.clamp(math.min(cam.ViewportSize.X, cam.ViewportSize.Y) / 620, 0.62, 1)
	for _, sc in pairs(scales) do sc.Scale = k end
	scales[panel].Scale = k * PANEL_BIG
	scales[pill].Scale = k * PANEL_BIG
	local top = math.floor(8 + 98 * k * PANEL_BIG)
	chat.Position = UDim2.fromOffset(10, top)
	-- the chat takes the left side down to just above the steering buttons (about 70% of the screen)
	local h = math.max(120, cam.ViewportSize.Y * 0.70 - top - 36)
	chat.Size = UDim2.fromOffset(290, math.floor(h / k))
	don.Position = UDim2.new(0.5, 0, 0, math.floor(118 * k))
end
rescale()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end

---------------------------------------------------------------------
-- CHAT ENGINE v2
---------------------------------------------------------------------
local ME = "@" .. player.Name

-- regulars: the same people keep showing up. role: "mod" 🔧, "sub" ⭐, nil = normal
local REGULARS = {
	{ "plebito77", "sub" }, { "pocha.vibes" }, { "elcompa_luis", "mod" }, { "trocas4life", "sub" }, { "lacuh_mx" },
	{ "speedyMochis", "sub" }, { "valle_rider" }, { "el_guero956", "mod" }, { "morrita.sin" }, { "rgv_kid" },
	{ "compadre_tj" }, { "nachito_xd", "sub" }, { "la_jefa_668" }, { "drift_king" }, { "pancho.exe" },
	{ "mochis_vibes", "sub" }, { "taquero_pro" }, { "chuy_fan_1" }, { "border_boy", "mod" }, { "la_raza_rgv" },
	{ "tacos_al_pastor" }, { "neon_ninja" }, { "la_prieta_956" }, { "cholo.gamer" }, { "ruka_sinaloa" },
}
local PRE = { "pocho", "plebe", "valle", "mochis", "rgv", "sinaloa", "border", "taco", "troca", "neon", "speedy", "lil", "el", "la", "puro", "big" }
local SUF = { "_xd", "77", "956", "668", "_mx", "gamer", "_01", ".exe", "tv", "_rgv", "99", "_jr" }
local COLORS = {
	Color3.fromRGB(255, 120, 120), Color3.fromRGB(120, 200, 255), Color3.fromRGB(140, 255, 160), Color3.fromRGB(255, 210, 110),
	Color3.fromRGB(220, 150, 255), Color3.fromRGB(255, 160, 220), Color3.fromRGB(120, 255, 230), Color3.fromRGB(255, 170, 100),
}
local function colorFor(name)
	local h = 0
	for i = 1, #name do h = (h * 31 + string.byte(name, i)) % 9973 end
	return COLORS[(h % #COLORS) + 1]
end
local guests = {}
local function viewerName()
	if math.random() < 0.28 then
		-- someone new walks in (and may come back later)
		local n = PRE[math.random(1, #PRE)] .. SUF[math.random(1, #SUF)]
		if #guests < 14 then table.insert(guests, { n }) end
		return { n }
	elseif #guests > 0 and math.random() < 0.18 then
		return guests[math.random(1, #guests)]
	end
	return REGULARS[math.random(1, #REGULARS)]
end

-- lines. {me} becomes @yourname
local LINES = {
	salto = { "¡QUÉ SALTOTE! 🔥", "volaste compa 😮", "W jump", "eso fue limpio", "OTRA OTRA", "clip it!!", "ni la gravedad te alcanza", "bro is flying 💀", "{me} eso estuvo ENFERMO", "se salió del mapa jajaja", "eso va al tiktok seguro", "NO MAMES 😭🔥" },
	choque = { "jajaja F", "se le olvidó el freno 💀", "RIP troca", "L", "eso dolió 😭", "¿quién te enseñó a manejar?", "{me} el seguro no cubre eso", "bro no tiene licencia", "pagas tú eso 💀", "F en el chat", "ayyy cabrón", "that was ROUGH" },
	rapido = { "va volando 🚀", "pisale pisale", "speed!!", "que no te agarren jaja", "esa troca corre 🔥", "{me} no te mates plebe", "se va a cansar el motor", "ZOOOOM", "así se maneja compa", "dale gas!!" },
	idle = { "¿y luego?", "haz algo jaja", "aburrido 😴", "¿sigues ahí?", "me voy a otro stream...", "{me} hay que hacer algo mijo", "lag?", "¿se durmió?", "wake up streamer", "😴😴😴", "vamos a la arena!!" },
	general = { "saludos desde Los Mochis 👋", "hello from McAllen!", "¿qué troca es esa?", "first", "¿dónde es eso?", "puro Speeding Vibes", "jaja este vato", "sígueme pa' que me sigas", "¿cuándo la pelea?", "eres mi streamer favorito", "¿ya fuiste con Chuy?", "plebe o pocho? 👀", "ese wrap está chido", "gg", "😂😂", "🔥🔥🔥", "{me} saluda a mi mamá", "alguien sabe cuánto cuesta el Pony?", "este juego está bien chido", "quién más viene del tiktok?", "pocho o plebe, no hay de otra", "el chat está vivo hoy", "ya merito llegas a LA", "dale follow al compa", "yo llegué hace 5 min y ya soy fan", "música!! pon música" },
	hype = { "ESTÁ ON FIRE 🔥🔥", "CLIP CLIP CLIP", "esto está LOCO", "W streamer W", "no me lo pierdo por nada", "HYPE HYPE HYPE", "cómo es que nadie lo conoce aún", "{me} te van a hacer famoso" },
	mision = { "¡GG!", "¡LO LOGRÓ! 🙌", "eres el mejor", "W streamer", "eso merece un follow", "{me} PAGA PAGA", "limpio limpio", "ese es mi compa", "lo sabía 🔥" },
	fallo = { "nooo 😭", "a la otra compa", "L", "F en el chat", "casi casi", "{me} tú puedes, otra vez", "eso era fácil jaja", "ánimo plebe" },
	donacion = { "pa' la gasolina ⛽", "pa' las llantas", "ten pa' unos tacos", "por ese salto", "sigue así!!", "pa' Chuy 🔧", "pa' que no andes de a pie", "una chela por ahí 🍺" },
	nivel = { "SUBIÓ DE NIVEL 🎉", "LEVEL UP!!", "ya crece el canal 📈", "{me} FELICIDADES", "vas pa' arriba compa", "🔥🔥🔥 nivel nuevo" },
	gol = { "GOOOOOL 🔥", "GOLAZO", "qué golazo compa", "{me} eso fue de crack", "ese gol vale oro", "SIUUUU", "¡GOOOOL!", "nadie lo paraba", "el portero ni lo vio 😭" },
	partido = { "va a haber fut!!", "{me} gánale al compa", "yo le voy al streamer ⚽", "apuesto 50 a que gana el compa", "vamos a ver qué tal juega", "tres goles gana, ¿no?" },
	-- places
	aduana = { "ay la aduana 👀", "cuidado con el semáforo fiscal jaja", "{me} no lleves nada raro", "la migra anda cerca 😬", "saludos a los de la garita", "se me hace que hay revisión", "no corras en la aduana plebe" },
	arrancones = { "ARRANCONES 🏁", "{me} pícale al gas", "a ver quién gana", "cuarto de milla!!", "{me} quiero ver ese tiempo", "los arrancones de Los Mochis, qué bueno 🔥" },
	taller = { "ya fue con Chuy 🔧", "uuuh el taller, aquí se gasta", "{me} no gastes todo en rines jaja", "Speeding Vibes pa' todo", "a meterle upgrades!!" },
	autocenter = { "Auto Center del Valle 🚗", "ahí venden buenas trocas", "{me} ahorra primero", "puro troca nueva ahí", "el lote de trocas se ve bien" },
	cancha = { "la cancha ⚽", "{me} a jugar el 1v1", "hay que meterle goles", "yo juego de portero jaja", "ya hay que echar cascarita" },
	iglesia = { "la parroquia 🙏", "bendición pa' todos", "{me} échate la señal de la cruz antes de manejar", "se ve bonita la iglesia" },
	moto = { "esa motoneta aguanta", "{me} dale con la moto", "la moto de la salsa jaja", "pochos en moto 😂" },
	troca = { "esa troca está pesada", "{me} qué rifada de troca", "troca grande, billetera chica jaja", "se ve bien esa troca" },
	spam = { "W", "F", "L", "🔥", "🔥🔥🔥", "jajajaja", "xd", "KEKW", "gg", "😂😂😂", "💀", "o sea???", "uffff" },
}
-- where things are (rough boxes: x1, x2, z1, z2 in studs). Tune these if a comment fires in the wrong place.
local PLACES = {
	{ "aduana", 70, 170, -50, 50 },
	{ "arrancones", 290, 1050, 340, 450 },
	{ "cancha", 260, 430, 205, 300 },
	{ "iglesia", 470, 550, 115, 180 },
	{ "taller", 585, 670, -140, -25 },
	{ "autocenter", -720, -585, -135, 108 },
}
local function placeAt(p)
	for _, b in ipairs(PLACES) do
		if p.X >= b[2] and p.X <= b[3] and p.Z >= b[4] and p.Z <= b[5] then return b[1] end
	end
	return nil
end

-- never repeat a recent line
local recent, recentList = {}, {}
local function remember(t)
	recent[t] = true
	table.insert(recentList, t)
	if #recentList > 18 then recent[table.remove(recentList, 1)] = nil end
end
local function pickLine(kind)
	local list = LINES[kind]
	if not list then return nil end
	local t
	for _ = 1, 8 do
		t = list[math.random(1, #list)]
		if not recent[t] then break end
	end
	remember(t)
	return (t:gsub("{me}", ME))
end
-- a little human sloppiness
local function messy(t)
	local r = math.random()
	if r < 0.10 and #t > 4 then
		t = t:lower():gsub("¿", ""):gsub("¡", "")
	elseif r < 0.16 then
		t = t:gsub("%.$", "")
	elseif r < 0.22 and t:lower():find("jaja") then
		t = t:gsub("[jJ][aA][jJ][aA]+", "jajajaja" .. string.rep("ja", math.random(0, 2)))
	elseif r < 0.27 and #t < 8 then
		t = t .. t:sub(-1) .. t:sub(-1)
	end
	return t
end

local chatOn = true
local order = 0
local MAX_LINES = 12 -- how many messages fit on screen at once
local function addChat(name, text, nameColor, special, role)
	if not chatOn then return end
	order = order + 1
	local col = nameColor or colorFor(name)
	local hex = string.format("#%02X%02X%02X", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
	local badge = role == "mod" and "🔧 " or (role == "sub" and "⭐ " or "")
	local mention = text:find(ME, 1, true) ~= nil
	local l = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = mention and Color3.fromRGB(70, 50, 8) or BG,
		BackgroundTransparency = (special or mention) and 0.2 or 0.45, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, RichText = true, LayoutOrder = -order, -- newest on top
		Text = string.format('%s<font color="%s">%s</font> %s', badge, hex, name, text),
	}, chat)
	corner(l, 5)
	new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) }, l)
	local kids = {}
	for _, c in ipairs(chat:GetChildren()) do if c:IsA("TextLabel") then table.insert(kids, c) end end
	if #kids > MAX_LINES then
		table.sort(kids, function(a, b) return a.LayoutOrder > b.LayoutOrder end) -- oldest first (bottom of the list)
		for i = 1, #kids - MAX_LINES do kids[i]:Destroy() end
	end
	-- quick fade-in so new messages catch the eye
	local bgT = l.BackgroundTransparency
	l.TextTransparency, l.BackgroundTransparency = 1, 1
	TweenService:Create(l, TweenInfo.new(0.25), { TextTransparency = 0, BackgroundTransparency = bgT }):Play()
end

-- one viewer says something
local function viewerSays(text)
	local v = viewerName()
	addChat(v[1], text, nil, false, v[2])
end
-- a wave: the first message lands right away, the rest trickle in
local function say(kind, n, spread)
	local count = n or 1
	spread = spread or 1.4
	for i = 1, count do
		local t = pickLine(kind)
		if t then
			local delay = (i == 1) and (math.random() * 0.3) or (0.3 + math.random() * spread * i * 0.6)
			task.delay(delay, function() viewerSays(messy(t)) end)
		end
	end
	-- sometimes the crowd piles on with the same short reaction
	if count >= 2 and math.random() < 0.45 then
		local piece = LINES.spam[math.random(1, #LINES.spam)]
		for i = 1, math.random(2, 4) do
			task.delay(1 + i * (0.25 + math.random() * 0.4), function() viewerSays(piece) end)
		end
	end
end

---------------------------------------------------------------------
-- Banners
---------------------------------------------------------------------
local donToken = 0
local function showDonation(text)
	donToken = donToken + 1
	local my = donToken
	don.Text = text
	don.Visible = true
	don.Size = UDim2.fromOffset(300, 38)
	TweenService:Create(don, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(340, 44) }):Play()
	pcall(function()
		local s = new("Sound", { SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.6, PlaybackSpeed = 1.3 }, gui)
		s:Play()
		game:GetService("Debris"):AddItem(s, 2)
	end)
	task.delay(3.5, function() if donToken == my then don.Visible = false end end)
end
local bigToken = 0
local function showBig(text, col)
	bigToken = bigToken + 1
	local my = bigToken
	big.Text = text
	big.TextColor3 = col or GOLD
	big.Visible = true
	task.delay(4, function() if bigToken == my then big.Visible = false end end)
end

---------------------------------------------------------------------
-- Clips
---------------------------------------------------------------------
local recording, recStart, lastCapture = false, 0, nil
local auto = true
local lastAuto = -999
local function setClipButton()
	if recording then
		clipBtn.Text = string.format("⏹ 0:%02d", math.max(0, 30 - math.floor(os.clock() - recStart)))
		clipBtn.BackgroundColor3 = Color3.fromRGB(120, 20, 30)
	else
		clipBtn.Text = "📹 CLIP"
		clipBtn.BackgroundColor3 = RED
	end
end
local function onCaptureReady(result, capture)
	recording = false
	setClipButton()
	if capture then
		lastCapture = capture
		card.Visible = true
	end
end
local function startClip(why)
	if recording or not CaptureService then
		if not CaptureService then addChat("SISTEMA", "Los clips no funcionan en este dispositivo.", GREY, true) end
		return
	end
	recording = true
	recStart = os.clock()
	setClipButton()
	task.spawn(function()
		local ok, res = pcall(function() return CaptureService:StartVideoCaptureAsync(onCaptureReady, {}) end)
		if not ok or res ~= Enum.VideoCaptureStartedResult.Success then
			recording = false
			setClipButton()
			addChat("SISTEMA", "No se pudo grabar el clip aquí (" .. tostring(ok and res or "error") .. ").", GREY, true)
		elseif why then
			addChat("SISTEMA", "🎬 Grabando clip: " .. why, GREY, true)
		end
	end)
end
local function stopClip()
	if recording and CaptureService then pcall(function() CaptureService:StopVideoCapture() end) end
end
local function toggleClip() if recording then stopClip() else startClip(nil) end end

clipBtn.Activated:Connect(toggleClip)
autoBtn.Activated:Connect(function()
	auto = not auto
	autoBtn.Text = auto and "AUTO ✓" or "AUTO ✕"
	autoBtn.BackgroundColor3 = auto and Color3.fromRGB(40, 40, 50) or Color3.fromRGB(25, 25, 30)
end)
chatBtn.Activated:Connect(function()
	chatOn = not chatOn
	chat.Visible = chatOn
	chatBtn.BackgroundColor3 = chatOn and Color3.fromRGB(40, 40, 50) or Color3.fromRGB(25, 25, 30)
end)
local function setMini(on)
	panel.Visible = not on
	pill.Visible = on
end
miniBtn.Activated:Connect(function() setMini(true) end)
pill.Activated:Connect(function() setMini(false) end)
shareBtn.Activated:Connect(function()
	if not lastCapture or not CaptureService then return end
	local launch = HttpService:JSONEncode({ ref = player.UserId })
	pcall(function()
		CaptureService:PromptShareCapture(Content.fromObject(lastCapture), launch, function()
			addChat("SISTEMA", "¡Gracias por compartir! Cada jugador nuevo que entre con tu link es tu referido.", GREEN, true)
		end, function() end)
	end)
	card.Visible = false
end)
saveBtn.Activated:Connect(function()
	if not lastCapture or not CaptureService then return end
	pcall(function() CaptureService:PromptSaveCapturesToGallery({ lastCapture }, function() end) end)
	card.Visible = false
end)
closeBtn.Activated:Connect(function() card.Visible = false end)
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.C then toggleClip() end
end)

---------------------------------------------------------------------
-- Live numbers from the server (and the chat noticing them)
---------------------------------------------------------------------
local lastViewers, lastFollowers = nil, nil
local lastActivity = os.clock() -- anything the chat can react to resets this
local function refresh()
	local v = player:GetAttribute("StreamViewers") or 0
	local f = player:GetAttribute("StreamSeguidores") or 0
	local lv = player:GetAttribute("StreamNivel") or 1
	local title = player:GetAttribute("StreamTitulo") or "Cero"
	local hype = player:GetAttribute("StreamHype") or 0
	viewersLbl.Text = "👁 " .. short(v)
	pill.Text = "● " .. short(v)
	levelLbl.Text = "Nivel " .. lv .. " · " .. title
	folLbl.Text = short(f) .. " seg."
	local cur = LEVELS[lv] and LEVELS[lv][1] or 0
	local nxt = LEVELS[lv + 1] and LEVELS[lv + 1][1]
	barFill.Size = UDim2.new(nxt and math.clamp((f - cur) / (nxt - cur), 0, 1) or 1, 0, 1, 0)
	hypeFill.Size = UDim2.new(math.clamp(hype / 100, 0, 1), 0, 1, 0)
	-- people come and go
	if lastViewers and v >= lastViewers + 2 and math.random() < 0.6 then
		local n = viewerName()[1]
		addChat(n, "se unió al stream", GREY, true)
	end
	lastViewers = v
	if lastFollowers and f > lastFollowers and math.random() < 0.7 then
		local n = viewerName()
		addChat("⭐ " .. n[1], "te siguió", GOLD, true, n[2])
	end
	lastFollowers = f
end
for _, a in ipairs({ "StreamViewers", "StreamSeguidores", "StreamNivel", "StreamHype" }) do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

local function bump() lastActivity = os.clock() end

remote.OnClientEvent:Connect(function(d)
	local k = d.tipo
	bump()
	if k == "salto" then
		say("salto", math.random(2, 4))
		if d.seguidores and d.seguidores > 0 then addChat("⭐", "+" .. d.seguidores .. " seguidores (" .. d.aire .. " s en el aire)", GOLD, true) end
	elseif k == "choque" then
		say("choque", math.random(2, 4))
	elseif k == "donacion" then
		local who = viewerName()
		local msg = LINES.donacion[math.random(1, #LINES.donacion)]
		showDonation("💸 " .. who[1] .. " donó $" .. comma(d.monto) .. "\n" .. msg)
		addChat(who[1], "donó $" .. comma(d.monto) .. " 💸", PURPLE, true, who[2])
		say("donacion", 2)
	elseif k == "tope" then
		addChat("SISTEMA", "Ya llegaste al tope de donaciones de hoy fuera de misiones. Las misiones siguen pagando.", GREY, true)
	elseif k == "nivel" then
		showBig("⭐ ¡SUBISTE DE NIVEL! ⭐\nNivel " .. d.nivel .. " · " .. d.titulo, GOLD)
		say("nivel", 4)
	elseif k == "mision" then
		if d.exito then
			say("mision", math.random(3, 4))
			if d.bono and d.bono > 0 then showDonation("🔴 Bono en vivo: +$" .. comma(d.bono)) end
		else
			say("fallo", 3)
		end
	elseif k == "victoria" or k == "escape" or k == "truco" then
		say(k == "escape" and "rapido" or "mision", 3)
	elseif k == "derrota" or k == "arresto" then
		say("fallo", 3)
	elseif k == "referido" then
		local txt = d.nombre and (d.nombre .. " entró al juego con tu clip!") or ((d.nuevos or 1) .. " jugadores nuevos entraron con tus clips!")
		showBig("🔗 " .. txt .. "\nReferidos: " .. (d.total or 0), GREEN)
	elseif k == "premio" then
		showBig("🏆 ¡" .. d.referidos .. " REFERIDOS! Desbloqueaste un premio", GOLD)
	elseif k == "grabar" then
		if auto and not recording and os.clock() - lastAuto > 90 then
			lastAuto = os.clock()
			local why = ({ rampa = "rampa", burnout = "burnout pit", arrancones = "arrancones", mision = "misión" })[d.motivo or ""]
			startClip(why)
		end
	end
end)

-- soccer: the chat watches the match too
task.spawn(function()
	local fr = ReplicatedStorage:WaitForChild("FutbolRemote", 40)
	if not fr then return end
	fr.OnClientEvent:Connect(function(kind, a)
		if kind == "score" then
			bump()
			say("gol", math.random(3, 5), 1)
		elseif kind == "match" and type(a) == "table" then
			bump()
			say("partido", 3)
		end
	end)
end)

---------------------------------------------------------------------
-- The live pulse, the clip timer, and chat that keeps moving
---------------------------------------------------------------------
local nextChat = os.clock() + 3
local lastSpeedNote, lastPlace, lastPlaceAt, lastRide = 0, nil, 0, nil
local lastKindAt = {}
local function cooled(kind, secs)
	local t = os.clock()
	if t - (lastKindAt[kind] or -999) < secs then return false end
	lastKindAt[kind] = t
	return true
end

while true do
	task.wait(0.25)
	live.BackgroundTransparency = (math.floor(os.clock() * 1.2) % 2 == 0) and 0 or 0.35
	if recording then setClipButton() end
	if os.clock() >= nextChat then
		local v = player:GetAttribute("StreamViewers") or 1
		local hype = player:GetAttribute("StreamHype") or 0
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local seat = hum and hum.SeatPart
		local speed = seat and seat.AssemblyLinearVelocity.Magnitude or 0
		local place = root and placeAt(root.Position) or nil
		local now = os.clock()

		-- noticed a new place
		if place and place ~= lastPlace and now - lastPlaceAt > 25 then
			lastPlaceAt = now
			say(place, math.random(1, 3))
			-- just got on something
		elseif seat and lastRide == nil and cooled("ride", 40) then
			local m = seat.Parent
			local isMoto = (seat:GetAttribute("IsMoped") or (m and m.Name == "Motoneta")) and true or false
			say(isMoto and "moto" or "troca", 1)
		elseif speed < 1 and now - lastActivity > 25 and math.random() < 0.55 then
			say("idle")
		elseif speed > 45 and now - lastSpeedNote > 10 then
			lastSpeedNote = now
			say("rapido", math.random(1, 2))
		elseif hype > 60 and math.random() < 0.5 then
			say("hype", math.random(1, 3))
		elseif math.random() < 0.12 then
			-- a few people just spam
			local piece = LINES.spam[math.random(1, #LINES.spam)]
			for i = 1, math.random(2, 4) do
				task.delay(i * (0.2 + math.random() * 0.3), function() viewerSays(piece) end)
			end
		else
			say("general")
		end
		lastPlace = place
		lastRide = seat

		-- the chat never stops: a new message every ~1-3.5 s, faster with more viewers and hype
		local interval = math.clamp(3.5 - math.log(v + 1) * 0.35 - hype / 60, 0.9, 3.5)
		nextChat = os.clock() + interval * (0.6 + math.random() * 0.8)
	end
end