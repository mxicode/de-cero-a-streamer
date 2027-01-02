--[[
  DE CERO A STREAMER - Stream HUD (LocalScript) v2.14  -  LIVE CHAT THAT FEELS REAL
  WHERE IT GOES: StarterPlayer > StarterPlayerScripts, replace the "StreamHUD" LocalScript with this.
  Talks to the Streaming server Script (ReplicatedStorage > StreamRemote).

  ON SCREEN (top-left): ● EN VIVO + viewers, level + followers bar, live chat, donations,
  and the "De Cero a Streamer · @you" watermark, so every clip people post advertises the game.

  CONTROLS
   📹 CLIP  (or key C)  record up to 30 s, tap again to stop. Then the panel is the clip: COMPARTIR, GUARDAR and an X.
                        Nobody has to do either: the X or CARD_SECONDS bring the usual panel back.
                        While one drives on a phone it is the big round button above the gas instead (Shared/Stream/ClipButton).
   GUARDAR              onto the phone, into its photos: the phone's own window opens, one taps "Guardar video" (Shared/Stream/ClipSaver).
   🎬                   the last clips of this visit, to share or save them later (it appears with the first clip).
   AUTO-GUARDAR (in 🎬) the phone's window opens by itself after every clip, as soon as one stands still. The first clip asks for it.
   AUTO                 starts a clip by itself at hype spots (ramps, burnout pit, missions), at most one every 90 seconds, and in
                        every race: from the start lights to the photo finish.
   💬                   chat on/off
   —                    shrink the stream panel to a small pill

  v2.14: the plaza of Los Mochis (src/server/Plaza, src/server/TopSemana): the chat knows its places and has something to say while
        one stays there, sees a coin, a candle, a donation (Cooperacha) and the prize of the week, and every clip counts for the
        TOP of the week.
  v2.13: the chat knows how long the drag strip is now.
  v2.12: GUARDAR opens the phone's own window at the tap, exactly like COMPARTIR, and never turns to Roblox's gallery by
        itself any more. AUTO-GUARDAR: who says yes once gets that window by itself after every clip, never while driving,
        in a race, a mission or a game. The server remembers the choice (attributes StreamClips, StreamFotos). The card with
        the result of a race waits meanwhile (attribute Guardando).
  v2.11: GUARDAR brings the clip into the photos of the phone. (Until now it put it in Roblox's own gallery, where nobody
        found it.) CLIP is a big button next to the thumb while one drives: it beats when something is going on and is hardly
        there while it records. A race's clip can't be cut short by a tap, an error while sharing does not throw the clip
        away any more, and a recording Roblox never gives back does not block the next one.
  v2.10: every race has its clip, cars and horses, one after the other: it begins when the lights come on and ends with the
        photo finish from the sky (the races say when: BindableEvent Corta). The chat does not say who won before one sees it.
  v2.9: the drag races (src/client/Arrancones): what the chat shouts on the start line, at a burnout, a red light, a perfect
        start, on the strip and behind it, also when somebody comes with a horse. It knows who races there, and whoever has
        never been there hears about it.
  v2.8: the horse races at Carril Los Mochis (src/client/Carril): what the chat shouts in the gate, on the track and at the
        line, and a clip that starts by itself when the gate closes.
  v2.7: the horse. The chat has its own words for somebody who shows up on one: getting on, running, jumping, standing up
        on its hind legs, falling. It asks about the truck only while you sit in one, and takes no chair for a motorcycle.
        One new follower is "1 seguidor".
  v2.6: the first phone. Somebody new is not live yet (attribute StreamTel = 0): the panel says SIN SEÑAL and the three steps
        to go live stand where the chat comes. The chat talks about new phones and gear, what one eats, the arcade and the
        billar, and knows where the new stores are. Nobody in the chat drinks beer or bets.
  v2.5: the chat watches the motorcycle's tricks: it cheers while the front wheel is up, and goes crazy with a backflip.
  v2.4: THE CHAT IS THE GAME: it gets all the room on the left. It is as wide as the panel and goes down to the small
        steering button, the panel is lower, a finished clip shows inside the panel
        instead of in a box over the chat, and no message is cut in half at the bottom.
  v2.3: the clip box can be closed and no longer sits on the road, closed clips wait in 🎬, saving and sharing the same
        clip both work, bigger buttons, icons drawn with shapes (the X showed up as an empty box on phones), and the
        chat ends above the driving controls.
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
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local CaptureService = nil
pcall(function() CaptureService = game:GetService("CaptureService") end)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("StreamRemote")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Icons = require(Shared:WaitForChild("Icons"))
local Ui = require(Shared:WaitForChild("Vehicle"):WaitForChild("Ui")) -- (sizes and places at the top of the screen)
local Stream = Shared:WaitForChild("Stream")
local ClipButton = require(Stream:WaitForChild("ClipButton")) -- (CLIP while one drives on a phone)
local ClipSaver = require(Stream:WaitForChild("ClipSaver")) -- (how a clip gets onto the phone)

local CARD_SECONDS = 12 -- the clip box goes away by itself after this long
local KEEP_CLIPS = 5    -- how many clips wait in 🎬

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

-- watermark (shows in every clip; at the billar it goes on the wood of the table: Shared/Stores/PoolScreen)
local mark = new("TextLabel", {
	Name = "Marca", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(360, 22),
	BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = WHITE,
	TextTransparency = 0.25, TextStrokeTransparency = 0.5, Text = "DE CERO A STREAMER · @" .. player.Name,
}, gui)

-- main panel
local PANEL_W, PANEL_H = Ui.STREAM_W, Ui.STREAM_H
local panel = new("Frame", { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(PANEL_W, PANEL_H), BackgroundColor3 = BG, BackgroundTransparency = 0.3 }, gui)
corner(panel, 10)
-- what it always shows, or for a few seconds the clip that is ready
local usual = new("Frame", { Name = "Usual", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, panel)
local offer = new("Frame", { Name = "ClipListo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, panel)
local live = new("TextLabel", { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(84, 20), BackgroundColor3 = RED, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE, Text = "● EN VIVO" }, usual)
corner(live, 6)
local viewersLbl = new("TextLabel", { Position = UDim2.fromOffset(98, 6), Size = UDim2.fromOffset(80, 20), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "👁 0" }, usual)
local hypeBg = new("Frame", { Position = UDim2.fromOffset(200, 14), Size = UDim2.fromOffset(48, 6), BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0 }, usual)
corner(hypeBg, 3)
local hypeFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 120, 40), BorderSizePixel = 0 }, hypeBg)
corner(hypeFill, 3)
local hypeLbl = new("TextLabel", { Position = UDim2.fromOffset(200, 2), Size = UDim2.fromOffset(48, 11), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = GREY, Text = "HYPE" }, usual)
-- what one is eating, as long as it brings people
local antojoLbl = new("TextLabel", { Name = "Antojo", Position = UDim2.fromOffset(174, 5), Size = UDim2.fromOffset(24, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = WHITE, Text = "" }, usual)
local levelLbl = new("TextLabel", { Position = UDim2.fromOffset(8, 27), Size = UDim2.fromOffset(150, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "Nivel 1 · Cero" }, usual)
local folLbl = new("TextLabel", { Position = UDim2.fromOffset(150, 27), Size = UDim2.fromOffset(98, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right, Text = "0 seg." }, usual)
local barBg = new("Frame", { Position = UDim2.fromOffset(8, 44), Size = UDim2.fromOffset(240, 5), BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0 }, usual)
corner(barBg, 3)
local barFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, barBg)
corner(barFill, 3)

-- a row of buttons, `high` pixels high. Each one reaches a little past what is drawn, so a thumb does not miss it
local DARK, DARKER = Color3.fromRGB(40, 40, 50), Color3.fromRGB(25, 25, 30)
local function buttonRow(parent, high)
	local row = new("Frame", { Name = "Row", Position = UDim2.fromOffset(8, PANEL_H - 9 - high), Size = UDim2.new(1, -8, 0, high + 16), BackgroundTransparency = 1 }, parent)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, row)
	return row
end
local function button(row, name, order, w, col)
	local b = new("TextButton", { Name = name, LayoutOrder = order, Size = UDim2.new(0, w, 1, 0), BackgroundTransparency = 1, Text = "" }, row)
	local look = new("TextLabel", { Name = "Look", Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 1, -16), BackgroundColor3 = col or DARK, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = WHITE, Text = "" }, b)
	corner(look, 7)
	return b, look
end
local row = buttonRow(usual, 30)
local clipBtn, clipLook = button(row, "Clip", 1, 112, RED)
clipLook.Text = "📹 CLIP"
local stopIcon = Icons.new(clipLook, "stop", 12, WHITE)
stopIcon.Position = UDim2.new(0.5, -18, 0.5, 0)
stopIcon.Visible = false
local clipsBtn, clipsLook = button(row, "Clips", 2, 40)
clipsBtn.Visible = false
local autoBtn, autoLook = button(row, "Auto", 3, 54)
autoLook.Text = "AUTO"
autoLook.TextXAlignment = Enum.TextXAlignment.Left
new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, autoLook)
local lamp = new("Frame", { Name = "Lamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, autoLook)
corner(lamp, 4)
local chatBtn, chatLook = button(row, "Chat", 4, 30)
chatLook.Text = "💬"
local miniBtn, miniLook = button(row, "Mini", 5, 30)
Icons.new(miniLook, "minus", 14, WHITE)

-- CLIP makes room for 🎬, and while it is the big button next to the gas, the others get its place
local function fillRow(big, some)
	local wide = big and (some and { 0, 66, 78, 44, 44 } or { 0, 0, 96, 68, 68 }) or some and { 68, 40, 54, 30, 30 } or { 112, 0, 54, 30, 30 }
	for i, b in ipairs({ clipBtn, clipsBtn, autoBtn, chatBtn, miniBtn }) do
		b.Visible, b.Size = wide[i] > 0, UDim2.new(0, wide[i], 1, 0)
	end
end

-- the clip that is ready has the whole panel, so its buttons are as big as a thumb: how long it is, how long until the usual
-- panel comes back, and what to do with it
local offerTitle = new("TextLabel", { Name = "Title", Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(240, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 15, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "🎬 ¡Clip listo!" }, offer)
local timerBg = new("Frame", { Position = UDim2.fromOffset(8, 25), Size = UDim2.fromOffset(240, 5), BackgroundColor3 = Color3.fromRGB(50, 50, 58), BorderSizePixel = 0 }, offer)
corner(timerBg, 3)
local timerFill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, timerBg)
corner(timerFill, 3)
local offerRow = buttonRow(offer, 45)
local function withIcon(look, name) -- the picture above the word
	look.TextYAlignment = Enum.TextYAlignment.Bottom
	new("UIPadding", { PaddingBottom = UDim.new(0, 6) }, look)
	local icon = Icons.new(look, name, 17, WHITE)
	icon.Position = UDim2.new(0.5, 0, 0, 15)
	return icon
end
local BLUE = Color3.fromRGB(38, 104, 214)
local shareBtn, shareLook = button(offerRow, "Compartir", 1, 96, RED)
shareLook.Text = "COMPARTIR"
withIcon(shareLook, "share")
local saveBtn, saveLook = button(offerRow, "Guardar", 2, 96, BLUE)
withIcon(saveLook, "save")
local closeBtn, closeLook = button(offerRow, "Cerrar", 3, 48, Color3.fromRGB(78, 80, 94)) -- (wider than its look: easy to hit)
closeLook.Size = UDim2.new(0, 40, 1, -16)
Icons.new(closeLook, "close", 14, WHITE)
-- without a phone: what to do to go live, in the place of the chat
local steps = new("Frame", { Name = "PrimerosPasos", Position = UDim2.fromOffset(10, 106), Size = UDim2.fromOffset(340, 190), BackgroundColor3 = BG, BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false }, gui)
corner(steps, 10)
new("TextLabel", { Name = "Titulo", Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 26), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 19, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "SAL EN VIVO" }, steps)
local stepRows = {}
for i = 1, 3 do
	local r = new("Frame", { Name = "Paso" .. i, Position = UDim2.fromOffset(12, 38 + (i - 1) * 49), Size = UDim2.new(1, -24, 0, 45), BackgroundTransparency = 1 }, steps)
	local n = new("TextLabel", { Name = "Numero", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = DARK, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = WHITE, Text = tostring(i) }, r)
	corner(n, 16)
	local l = new("TextLabel", { Name = "Texto", Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Text = "" }, r)
	stepRows[i] = { n = n, l = l }
end
local offerEdge = new("UIStroke", { Color = GOLD, Thickness = 1.5, Enabled = false }, panel)

-- mini pill (when the panel is shrunk)
local pill = new("TextButton", { Name = "Pill", Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(110, 26), BackgroundColor3 = RED, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE, Text = "● 0", Visible = false }, gui)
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

-- the clips of this visit (button 🎬), on top of the driving screen. (The soccer game hides every screen whose name does
-- not start with "StreamHUD")
local clipsGui = new("ScreenGui", { Name = "StreamHUDClips", ResetOnSpawn = false, DisplayOrder = 29, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
local ROW_H = 54
local clipsPanel = new("Frame", { Name = "MisClips", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(410, 100), BackgroundColor3 = BG, BackgroundTransparency = 0.06, Visible = false, Active = true }, clipsGui)
corner(clipsPanel, 12)
CollectionService:AddTag(clipsPanel, "SobreManejo") -- fingers on it do not steer (see Controls)
new("UIStroke", { Color = WHITE, Transparency = 0.75, Thickness = 1 }, clipsPanel)
new("TextLabel", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(280, 26), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "🎬 MIS CLIPS" }, clipsPanel)
local clipsClose = new("TextButton", { Name = "Cerrar", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -6), Size = UDim2.fromOffset(60, 56), BackgroundTransparency = 1, Text = "" }, clipsPanel)
local clipsCloseLook = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = Color3.fromRGB(70, 72, 84), BorderSizePixel = 0 }, clipsClose)
corner(clipsCloseLook, 17)
Icons.new(clipsCloseLook, "close", 15, WHITE)
-- AUTO-GUARDAR, for phones: the lamp says whether their window comes by itself after every clip
local keep = { button = new("TextButton", { Name = "AutoGuardar", Position = UDim2.fromOffset(154, 0), Size = UDim2.fromOffset(192, 47), BackgroundTransparency = 1, Text = "", Visible = UserInputService.TouchEnabled }, clipsPanel) }
keep.look = new("TextLabel", { Name = "Look", Position = UDim2.fromOffset(4, 7), Size = UDim2.new(1, -8, 0, 33), BackgroundColor3 = DARK, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, Text = "AUTO-GUARDAR" }, keep.button)
corner(keep.look, 8)
new("UIPadding", { PaddingLeft = UDim.new(0, 12) }, keep.look)
keep.lamp = new("Frame", { Name = "Lamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = GREY, BorderSizePixel = 0 }, keep.look)
corner(keep.lamp, 6)
local clipsList = new("Frame", { Name = "List", Position = UDim2.fromOffset(12, 46), Size = UDim2.new(1, -24, 1, -72), BackgroundTransparency = 1 }, clipsPanel)
keep.note = new("TextLabel", { Name = "Nota", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -7), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left, Text = "" }, clipsPanel)

-- smaller on phones (the EN VIVO panel stays bigger: see Ui.stream)
local scaled = { mark, panel, pill, chat, don, big, clipsPanel, steps }
local scales = {}
for _, o in ipairs(scaled) do scales[o] = new("UIScale", { Scale = 1 }, o) end
local K, BIG = 1, 1.35
local donAt = don.Position
local mini = false -- the player shrunk the panel
local isLive = true -- has a phone (see `signal`)
-- the oldest messages, at the bottom, hide when they do not fit completely: no line is cut in half
local fitting = false
local function fitChat()
	if fitting then return end
	fitting = true
	task.delay(0.05, function() -- (how high they are is known a moment later)
		fitting = false
		local list = {}
		for _, c in ipairs(chat:GetChildren()) do if c:IsA("TextLabel") then table.insert(list, c) end end
		table.sort(list, function(a, b) return a.LayoutOrder < b.LayoutOrder end) -- newest first
		local room, used = chat.Size.Y.Offset + 1, 0
		for _, l in ipairs(list) do
			-- (a hidden one may not know its height: the last one it had counts)
			local high = l.Visible and l.AbsoluteSize.Y / K or 0
			if high > 0 then l:SetAttribute("High", high) end
			used += l:GetAttribute("High") or 0
			l.Visible = used <= room
			used += 2
		end
	end)
end
-- the big CLIP while one drives on a phone: where the driving screen says (see `layout` in `vehicle client`)
local bigClip, saver -- (saver = the window that gets a clip onto the phone)
local function placeClip()
	local drive = playerGui:FindFirstChild("DriveControls")
	if bigClip then bigClip:place(drive and drive.Enabled and drive:GetAttribute("Clip") or nil, drive and drive:GetAttribute("Cielo") == true) end
	fillRow(bigClip ~= nil and bigClip.there, clipsLook.Text ~= "")
end
-- one under the other on the left: the panel (or its pill) and the chat, down to the driving controls
local function arrange()
	local cam = workspace.CurrentCamera
	if not cam then return end
	placeClip()
	panel.Visible = offer.Visible or not mini
	pill.Visible = not panel.Visible
	offerEdge.Enabled = offer.Visible
	local y = math.floor(8 + (panel.Visible and PANEL_H or 26) * BIG + 5)
	-- on foot the chat stops where the thumb of the walking stick goes, about 70% of the screen
	local floor = cam.ViewportSize.Y * 0.70 - 36
	local drive = playerGui:FindFirstChild("DriveControls")
	if drive and drive.Enabled then floor = (drive:GetAttribute("Left") or floor) - 5 end
	local cut = gui:GetAttribute("Piso") -- upright, a game of the arcade or the billar is under it (Shared/Stores)
	if cut then floor = math.min(floor, cut - 6) end
	local wide = math.floor((Ui.chat(cam.ViewportSize) - 10) / K)
	if chat.Size.X.Offset ~= wide then -- other widths, other heights: all of them are measured again
		for _, c in ipairs(chat:GetChildren()) do if c:IsA("TextLabel") then c.Visible = true end end
	end
	chat.Position = UDim2.fromOffset(10, y)
	chat.Size = UDim2.fromOffset(wide, math.max(0, math.floor((floor - y) / K)))
	-- (where there is less room for them than they need, the steps get smaller)
	steps.Position = chat.Position
	steps.Visible = not isLive
	scales[steps].Scale = math.min(K, wide * K / 340, math.max(floor - y, 60) / 190)
	fitChat()
end
local function rescale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local W, H = cam.ViewportSize.X, cam.ViewportSize.Y
	K, BIG = Ui.stream(cam.ViewportSize)
	for _, sc in pairs(scales) do sc.Scale = K end
	for _, o in ipairs({ panel, pill }) do scales[o].Scale = BIG end
	-- with all its rows it has to fit under Roblox's top bar and above the iPhone's bottom bar
	scales[clipsPanel].Scale = math.clamp(math.min((W - 24) / 410, (H - 58 - 30) / (74 + KEEP_CLIPS * 54)), 0.6, 1.2)
	if saver then saver:fit(gui.AbsoluteSize.X > 50 and gui.AbsoluteSize.X or W, gui.AbsoluteSize.Y > 50 and gui.AbsoluteSize.Y or H - 58) end
	-- the watermark and the banners go in the free sky next to the panel
	local wide = gui.AbsoluteSize.X > 50 and gui.AbsoluteSize.X or W
	local sky = Ui.sky(wide, cam.ViewportSize)
	mark.Position = UDim2.fromOffset(sky.x, sky.y + 4)
	scales[mark].Scale = math.min(K, sky.w / 300)
	local at = gui:GetAttribute("MarcaEn") -- at the billar it goes on the wood of the table: its middle, and how high the letters may be
	if at then
		scales[mark].Scale = math.min(scales[mark].Scale, at.Z / mark.TextSize)
		mark.Position = UDim2.fromOffset(math.floor(at.X), math.floor(at.Y - mark.Size.Y.Offset / 2 * scales[mark].Scale))
	end
	don.Position = UDim2.fromOffset(sky.x, sky.y + 98)
	donAt = don.Position
	big.Position = UDim2.new(0, W > H and math.max(wide / 2, Ui.chat(cam.ViewportSize) + 8 + 210 * K) or wide / 2, 0.36, 0)
	arrange()
end
rescale()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
gui:GetAttributeChangedSignal("Piso"):Connect(arrange)
gui:GetAttributeChangedSignal("MarcaEn"):Connect(rescale)
task.spawn(function()
	local drive = playerGui:WaitForChild("DriveControls", 120)
	if not drive then return end
	drive:GetPropertyChangedSignal("Enabled"):Connect(arrange)
	drive:GetAttributeChangedSignal("Left"):Connect(arrange)
	drive:GetAttributeChangedSignal("Clip"):Connect(placeClip)
	drive:GetAttributeChangedSignal("Cielo"):Connect(placeClip) -- (the photo finish from the sky: nothing is in the picture)
	arrange()
end)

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
	caballito = { "¡QUÉ CABALLITO! 🔥", "en una sola llanta 😮", "W wheelie", "{me} eres un loco", "así se maneja una moto", "relinchó y todo jajaja", "enséñame compa", "one wheel king 👑", "ni en las motos de reparto jaja", "clip it!!", "se le subió la moto 😂" },
	aguanta = { "NO LA BAJES NO LA BAJES", "AGUANTAAAA", "one wheel!! 😮", "keep it up keep it up", "sigue sigue sigue 🔥", "míralo nomás 👀", "ya se va a caer jaja", "{me} no la sueltes", "cuántos segundos lleva??" },
	mortal = { "¡¡DIO LA VUELTA!! 🤯", "BACKFLIP 🤯🤯", "NO MAMES 😱", "{me} ESTÁS LOCO", "eso fue de película 🎬", "W BACKFLIP", "¿¿VIERON ESO??", "CLIP CLIP CLIP", "se me cayó el taco 🌮", "WHAT WAS THAT 💀", "ese vato no le tiene miedo a nada", "OTRA VEZ OTRA VEZ 🔥" },
	nitro = { "¡¡NITROOOO!! 🔥", "le picó al botón azul 😮", "ZOOOOOM 🚀", "¡VUELA COMPA VUELA!", "eso no es legal jaja", "ya ni se ve 💨", "{me} se te van a caer las placas", "W NITRO", "¿¿a cuánto va??", "saca lumbre por el escape 🔥", "clip it!!", "OTRA VEZ EL NITRO", "bro hit the nitro 💀", "puro modo película 🎬" },
	-- blue flames (level 3), Chuy's purple ones, and the motorcycle with nitro
	nitroazul = { "¡¡LUMBRE AZUL!! 🔥", "ese ya trae nitro del bueno 😮", "esa flama azul está bien chida", "blue flames!! 😱", "{me} se te va a derretir el escape", "nivel 3, se nota compa 👀", "ese no es el nitro de a gratis jaja" },
	nitrochuy = { "¡ES EL DE CHUY! 💜🔥", "lumbre MORADA 😱", "ese lo hizo Chuy en el patio jaja", "{me} se te va a calentar ese nitro", "eso SÍ que no es legal 😂", "purple flames!! 💜", "el casero nunca falla... casi nunca 💀", "que no te vea la policía con ese" },
	nitromoto = { "¡¡NITRO EN LA MOTO!! 🤯", "¿¿a una moto le puso nitro??", "AGÁRRATE COMPA", "{me} no te vayas a caer 😭", "esa moto parece cohete 🚀", "who puts nitro on a motorcycle 💀", "mi abuelita decía que no, pero dale", "W moto" },
	paracaidas = { "¡¡TRAE PARACAÍDAS!! 😱", "jajaja le salió paracaídas como a los dragsters", "a esa velocidad ya no frena, vuela 🚀", "PARACAÍDAS EN LOS MOCHIS jaja", "{me} eso ya es de profesionales 👏", "he has a PARACHUTE?? 💀", "mi carro no trae de eso 😭", "W paracaídas", "¿eso viene en el paquete? jaja" },
	choque = { "jajaja F", "se le olvidó el freno 💀", "RIP troca", "L", "eso dolió 😭", "¿quién te enseñó a manejar?", "{me} el seguro no cubre eso", "bro no tiene licencia", "pagas tú eso 💀", "F en el chat", "ayyy cabrón", "that was ROUGH" },
	rapido = { "va volando 🚀", "pisale pisale", "speed!!", "que no te agarren jaja", "esa troca corre 🔥", "{me} no te mates plebe", "se va a cansar el motor", "ZOOOOM", "así se maneja compa", "dale gas!!" },
	idle = { "¿y luego?", "haz algo jaja", "aburrido 😴", "¿sigues ahí?", "me voy a otro stream...", "{me} hay que hacer algo mijo", "lag?", "¿se durmió?", "wake up streamer", "😴😴😴", "vamos a la arena!!" },
	general = { "saludos desde Los Mochis 👋", "hello from McAllen!", "first", "¿dónde es eso?", "puro Speeding Vibes", "jaja este vato", "sígueme pa' que me sigas", "¿cuándo la pelea?", "eres mi streamer favorito", "¿ya fuiste con Chuy?", "plebe o pocho? 👀", "gg", "😂😂", "🔥🔥🔥", "{me} saluda a mi mamá", "alguien sabe cuánto cuesta el Pony?", "este juego está bien chido", "quién más viene del tiktok?", "pocho o plebe, no hay de otra", "el chat está vivo hoy", "ya merito llegas a LA", "dale follow al compa", "yo llegué hace 5 min y ya soy fan", "música!! pon música", "¿en qué lugar vas en el TOP? 🏆", "{me} date una vuelta por la plaza de Los Mochis 🌳" },
	hype = { "ESTÁ ON FIRE 🔥🔥", "CLIP CLIP CLIP", "esto está LOCO", "W streamer W", "no me lo pierdo por nada", "HYPE HYPE HYPE", "cómo es que nadie lo conoce aún", "{me} te van a hacer famoso" },
	mision = { "¡GG!", "¡LO LOGRÓ! 🙌", "eres el mejor", "W streamer", "eso merece un follow", "{me} PAGA PAGA", "limpio limpio", "ese es mi compa", "lo sabía 🔥" },
	fallo = { "nooo 😭", "a la otra compa", "L", "F en el chat", "casi casi", "{me} tú puedes, otra vez", "eso era fácil jaja", "ánimo plebe" },
	donacion = { "pa' la gasolina ⛽", "pa' las llantas", "ten pa' unos tacos", "por ese salto", "sigue así!!", "pa' Chuy 🔧", "pa' que no andes de a pie", "pa' un clamato bien frío 🍅" },
	nivel = { "SUBIÓ DE NIVEL 🎉", "LEVEL UP!!", "ya crece el canal 📈", "{me} FELICIDADES", "vas pa' arriba compa", "🔥🔥🔥 nivel nuevo" },
	gol = { "GOOOOOL 🔥", "GOLAZO", "qué golazo compa", "{me} eso fue de crack", "ese gol vale oro", "SIUUUU", "¡GOOOOL!", "nadie lo paraba", "el portero ni lo vio 😭" },
	partido = { "va a haber fut!!", "{me} gánale al compa", "yo le voy al streamer ⚽", "yo digo que gana el compa", "vamos a ver qué tal juega", "tres goles gana, ¿no?" },
	-- the first phone, the next ones, and what Cell Connect sells to stream with
	primero = { "first!! 🥇", "hola hola 👋", "¿quién es este vato?", "acabo de caer aquí", "¿es tu primer stream?", "se ve bien la cámara 📱", "{me} saludaaa", "¡bienvenido al stream compa!", "ya te seguí, a ver qué haces", "de cero a streamer 🔥", "yo estuve desde el principio eh", "new streamer?? let's go" },
	celnuevo = { "¿¿CEL NUEVO?? 😮", "uy ahora sí se ve en 4K", "{me} presume ese cel", "la cámara está bien nítida", "ese cel cuesta más que mi troca jaja", "W phone", "ya no se ve pixeleado jaja", "se nota la diferencia compa 📱", "puro Cell Connect 🔥" },
	aro = { "qué bonita luz 💡", "ahora sí se te ve la cara jaja", "te ves bien iluminado compa", "se ve profesional esto", "W lighting" },
	mic = { "ahora sí se escucha 🎤", "uy qué clarito", "ese micrófono se oye bien", "{me} canta una jaja", "clean audio!!" },
	estab = { "ya no se mueve la cámara 🙌", "antes me mareaba jaja", "parece película 🎬", "smooth!!", "ahora sí se ve quietecito" },
	bateria = { "ya no se te va a apagar 🔋", "stream de 10 horas??", "{me} ahora sí hasta la madrugada", "batería infinita jaja" },
	-- eating and drinking on stream
	antojo = { "PROVECHO 😋", "ya me dio hambre", "{me} invita", "¿a qué sabe?", "yo también quiero", "se me antojó 🤤", "comiendo en vivo jaja", "eso se ve bien bueno", "MUKBANG!! 🔥", "¿cuánto cuesta eso?", "pásame la dirección compa", "yo aquí con un sándwich 😭", "that looks SO good" },
	picante = { "se va a enchilar jaja", "NO TE LO ACABAS 🔥", "😭🔥😭🔥", "{me} ya estás sudando 😂", "pide agua compa", "eso pica nomás de verlo", "ESTÁ LLORANDO jajaja" },
	-- games
	juego = { "buena partida 🎮", "GG", "OTRA OTRA", "yo te gano fácil jaja", "{me} te reto", "qué viciado estás jaja", "W gamer", "ese juego está bien bueno" },
	juegorecord = { "¡¡RÉCORD!! 🏆", "NO MAMES QUÉ PUNTAJE", "W W W", "{me} eres una máquina", "eso va pa'l pizarrón", "nuevo récord 😱", "nadie te gana compa" },
	juegomal = { "jajaja qué malo", "F", "ni mi abuelita juega así 😂", "{me} otra vez, tú puedes", "se te durmió el dedo jaja", "GAME OVER 💀" },
	billar = { "QUÉ TIRO 🎱", "limpio limpio", "la tenías bien medida", "{me} eres un tiburón 🦈", "ese es de los que saben", "GG 🎱", "W shot" },
	billarmal = { "se le fue la blanca jaja", "F", "la mesa está chueca compa jaja", "{me} la revancha!!", "casi casi" },
	-- places
	cellconnect = { "¿vas a cambiar de cel? 📱", "Cell Connect 👀", "{me} pregunta por el Ultra", "ahí compré el mío", "ya cómprate el micrófono compa" },
	arcade = { "EL ARCADE 🎮🔥", "{me} juega al topo", "yo me la vivía en las maquinitas", "a ver ese récord", "hockey hockey hockey!!" },
	antojeria = { "huele a alitas hasta acá 🍗", "{me} pide un clamato 🍅", "échate algo compa", "ya es hora de comer", "el reto el reto el reto" },
	billares = { "¿una mesita? 🎱", "{me} échate un partido", "cuidado, ahí juegan bien", "a ver si es cierto que sabes" },
	studio = { "uuh el estudio 🎥", "aquí se hacen los famosos", "{me} pon atención a la clase jaja" },
	aduana = { "ay la aduana 👀", "cuidado con el semáforo fiscal jaja", "{me} no lleves nada raro", "la migra anda cerca 😬", "saludos a los de la garita", "se me hace que hay revisión", "no corras en la aduana plebe" },
	arrancones = { "ARRANCONES 🏁", "{me} pícale al gas", "a ver quién gana", "{me} quiero ver ese tiempo", "los arrancones de Los Mochis, qué bueno 🔥", "qué ambientazo 🔥", "{me} habla con El Bujías", "se oye el sonidero hasta acá 🔊", "huele a llanta quemada 😍", "¿ya viste La Consentida? 😮", "dicen que nadie le gana a El Alacrán 🦂", "{me} arrímate a la línea", "yo le voy a Doña Chelo jaja", "this place is INSANE 🔥" },
	taller = { "ya fue con Chuy 🔧", "uuuh el taller, aquí se gasta", "{me} no gastes todo en rines jaja", "Speeding Vibes pa' todo", "a meterle upgrades!!" },
	autocenter = { "Auto Center del Valle 🚗", "ahí venden buenas trocas", "{me} ahorra primero", "puro troca nueva ahí", "el lote de trocas se ve bien" },
	cancha = { "la cancha ⚽", "{me} a jugar el 1v1", "hay que meterle goles", "yo juego de portero jaja", "ya hay que echar cascarita" },
	-- the plaza of Los Mochis
	plaza = { "¡la plazuela! 🌳", "qué bonita quedó la plaza 😍", "{me} siéntate en una banca y platica con nosotros", "ahí me llevaba mi abuelita 🥹", "dando la vuelta como los de antes jaja", "ese papel picado 😍", "{me} saluda a los del dominó", "an actual plaza, so pretty 😍", "yo nomás vengo por el raspado 🍧", "quién pa' una vuelta a la plaza" },
	kiosko = { "¡LA BANDA! 🎺", "{me} échate un bailecito 💃", "esa tambora se siente en el pecho 🥁", "súbele a esa música!!", "{me} pídeles una rolita", "puro Sinaloa 🎶", "qué bonito suena el kiosko", "ya me puse a bailar en mi cuarto jaja", "W banda 🎺", "esa tuba está más grande que yo 😂" },
	iglesia = { "la parroquia 🙏", "bendición pa' todos", "{me} échate la señal de la cruz 🙏", "se ve bonita la iglesia ⛪", "{me} prende una veladora 🕯️", "qué bonitos vitrales 😍", "ahí se casaron mis papás 🥹", "esa torre se ve desde mi casa jaja", "sshhh, aquí se habla quedito" },
	cooperacha = { "la cooperacha 🐷", "esos cochinitos están bien curiosos jaja", "{me} a ver qué nombres salen en el tablero", "esa raza sí apoya 👏", "los pilares de la plaza 💛" },
	podio = { "el TOP de la semana 🏆", "{me} ¿y tú en qué lugar vas?", "esos son los meros meros 👑", "{me} te quiero ver en ese podio 🔥", "¿cuántas carreras llevan esos? 😱", "cada lunes se empieza de cero, hay chanza 👀" },
	mercadito = { "el mercadito 🧺", "{me} llévame unos coricos", "ahí venden de todo compa", "huele a fruta hasta acá 🥭", "pásele pásele, ¿qué va a llevar?", "{me} no regatees jaja" },
	malecon = { "qué rico airecito en el malecón 🌊", "{me} una foto con el mar atrás 📸", "se ve bien bonito el mar", "yo me quedaría a vivir ahí 🌴", "sunset vibes 🌅" },
	moneda = { "pide un deseo ✨", "{me} ¿qué pediste?", "pidió seguidores jaja", "make a wish ✨", "yo hubiera pedido un Toro 😂", "si lo cuentas no se cumple eh", "cinco pesos bien gastados 🪙" },
	vela = { "qué bonito detalle 🕯️", "una por mi abuelita 🥹", "{me} pide por mis exámenes 😭", "bendiciones compa 🙏", "respeto 🕯️🙏" },
	dono = { "¡¡QUÉ DETALLAZO!! 🐷💛", "gracias por apoyar 👏👏", "¡¡ya suenan las campanas!! 🔔", "W W W 💛", "respeto total 🙌", "eso es ser raza 🫡", "ya sale en el tablero!!", "what a legend 👑" },
	topgana = { "¡¡TOP DE LA SEMANA!! 🏆", "{me} CAMPEÓN CAMPEÓN 👑", "yo lo vi desde cero 🥹", "te lo ganaste compa 👏", "invita los tacos jaja 🌮", "HISTÓRICO", "W STREAMER 🏆", "ese título está bien perrón 😎" },
	sinmotor = { "en la plaza no se maneja compa 😂", "te mandaron pa' afuera jaja", "{me} bájate y camina, te hace bien 🚶", "con caballo sí te dejan 🐴", "no cars in the plaza 💀" },
	moto = { "esa moto está perrona 🔥", "{me} échate un caballito", "a ver esos caballitos", "¿y el casco plebe? jaja", "qué bonito suena esa moto", "do a wheelie!!", "{me} aviéntate un mortal en la rampa" },
	tutroca = { "¿qué troca es esa?", "ese wrap está chido" }, -- (now and then among the general ones, while you sit in a car)
	troca = { "esa troca está pesada", "{me} qué rifada de troca", "troca grande, billetera chica jaja", "se ve bien esa troca" },
	-- on the horse
	caballo = { "¡¡UN CABALLO!! 🐴", "¿¿de dónde sacó el caballo?? jaja", "qué bonito caballo 😍", "{me} échate una carrera", "puro charro 🤠", "ese sí trae un caballo de fuerza jaja", "no gasta gasolina, puro zacate 😂", "¿cómo se llama tu caballo?", "YEEHAW 🤠", "1 horsepower literally 💀", "saluda al caballo de mi parte 🐎", "{me} hazlo que se pare de manos" },
	galope = { "¡¡ARRE ARRE!! 🐎", "va hecho la raya", "ese caballo corre más que mi carro 😭", "a todo galopeee", "{me} agárrate de la crin", "agárrate el sombrero compa 🤠", "run horsey run!! 🐎", "en la recta nadie lo alcanza", "se oye bien bonito cómo galopa", "ni frenos trae jaja" },
	espuelas = { "¡¡LE METIÓ ESPUELAS!! 🔥", "¡¡CÓRRELE CABALLO!! 🐎💨", "ese caballo trae nitro o qué 😮", "parece carrera de caballos jaja", "GO GO GO 🐎", "{me} vas a despeinar al caballo", "W caballo", "llegó tarde a su boda o qué jaja" },
	brinco = { "¡¡BRINCÓ!! 🐎", "qué salto tan limpio", "ese caballo tiene alas 😮", "OTRA OTRA", "W jump", "como en las olimpiadas jaja", "{me} brinca una patrulla", "horse go brrr 💀", "ni la tocó 👏" },
	demanos = { "¡¡SE PARÓ DE MANOS!! 😱", "ESE SÍ es un caballito de verdad 😂", "puro charro 🤠🔥", "clip it!!", "{me} pareces estatua de general jaja", "qué chulada de caballo 😍", "relinchó y todo 🐴", "like in the movies 🎬", "foto foto foto 📸" },
	tropezon = { "pobre caballo 😭", "el caballo: ¿y este quién es? 💀", "jajaja lo quiso tumbar", "F por el caballo", "{me} no le eches la culpa al caballo", "así no se frena compa", "ni el caballo te hace caso jaja", "is the horse ok?? 😭" },
	-- the horse races: no sign in the city shows the way, people only talk about it
	rumor = { "dicen que en Los Mochis corren parejeras 👀", "{me} llévalo al carril de Los Mochis 🐎", "mi primo ganó una carrera allá por las caballerizas 🤫", "andan buscando quién le corra a La Chancla", "yo no dije nada, pero hay carreras en Los Mochis 🤐", "ese caballo es pa' las 200 varas 🔥", "there's a secret horse track in Los Mochis 👀" },
	carrilcajon = { "¿¿VAS A CORRER?? 🐎🔥", "ya lo metieron al partidero 👀", "{me} agárrate bien", "shhh ya mero suena la campana 🔔", "qué nervios compa 😬", "doscientas varas y a volar", "{me} suelta el gas hasta que suene", "esto está mejor que la tele jaja", "LET'S GOOO 🐎", "ese caballo ya quiere salir" },
	carrilva = { "¡¡VAS GANANDO!! 🔥", "NO LO SUELTES", "¡ARRE ARRE ARRE! 🐎💨", "ya casi la raya!!", "{me} VAMOS VAMOS VAMOS", "lo lleva atrás 😱", "GO GO GO", "métele todo compa!!" },
	carrilatras = { "¡¡ALCÁNZALO!! 😱", "MÉTELE ESPUELAS COMPA", "se te está yendo 😭", "{me} todavía alcanzas!!", "¡ARRE ARRE ARRE! 🐎💨", "remátalo en la raya!!", "NOOO se nos va", "come on come on come on" },
	carrilgana = { "¡¡GANÓ GANÓ GANÓ!! 🏆", "¡¡AJÚUUUA!! 🤠", "QUÉ CABALLAZO 🐎🔥", "{me} eres el rey del carril 👑", "ni lo vio pasar jaja", "W HORSE", "que toque la banda!! 🎺", "así se corre una parejera", "clip it!!", "eso fue HISTÓRICO" },
	carrilpierde = { "casi casi 😭", "{me} LA REVANCHA!!", "ese caballo quería su siesta jaja", "le faltaron espuelas", "F por el caballo 🐴", "por poquito compa", "otra otra otra", "next time 💪", "dale una zanahoria y otra vez 🥕" },
	carrilfoto = { "¿¿QUIÉN GANÓ?? 😱", "FOTO FOTO FOTO 📸", "yo vi que ganó {me}", "por una NARIZ 😭😭", "PHOTO FINISH!!", "no respiro compa", "los jueces andan sudando jaja" },
	carrilfalso = { "jajaja se adelantó", "todavía no sonaba compa 😂", "SALIDA EN FALSO 🚩", "{me} espérate a la campana jaja", "se emocionó el caballo 😂" },
	carrilritmo = { "¡¡QUÉ RITMO!! 🐎🔥", "ya agarró el paso 👏", "{me} va pegado al caballo", "PARECEN UNO SOLO 😱", "so smooth 🔥", "así se monta compa 🤠" },
	carriltropiezo = { "se le fue el paso 😭", "¡AGARRA EL RITMO!", "{me} con el caballo, no contra el caballo 😂", "ARRE… ARRE… ARRE 🎵", "find the rhythm!!" },
	carrilrecord = { "¡¡TIEMPAZO!! 🔥", "RÉCORD RÉCORD RÉCORD", "NEW RECORD 🏆", "{me} ese caballo vuela", "ni El Fantasma corre así 👻", "apúntenlo en la pizarra!!" },
	-- the drag races: nobody puts up a sign for them either
	rumorpista = { "dicen que en Los Mochis hay arrancones 👀", "{me} ¿ya corriste en la pista escondida? 🏁", "detrás de la Arena, entre el cerro... yo no dije nada 🤫", "Doña Chelo anda buscando quién le corra jaja", "a ver ese motor en los arrancones 🔥", "there's a hidden drag strip in Los Mochis 👀" },
	arranquelinea = { "¿¿TE VAS A AVENTAR?? 🏁🔥", "caliéntale las llantas!!", "{me} suelta el gas en los ámbar", "shhh ya mero prenden las luces 🚦", "qué nervios compa 😬", "ojo con la verde 👀", "esto está mejor que la tele jaja", "LET'S GOOO 🏁", "La Chispa ya agarró las banderas 🏁", "a ver de qué está hecho ese motor" },
	arranquequema = { "¡¡QUEMA LLANTA!! 🔥", "PURO HUMO 💨💨", "huele hasta acá jaja", "pobres llantas 😭", "BURNOUUUT 🔥", "ya no se ve nada jaja", "la de la llantera ya está feliz 😂", "SMOKE SHOW 💨" },
	arranqueroja = { "LUZ ROJA 🔴 jajaja", "se le fue el pie 😂", "{me} espérate a la verde compa", "los nervios, los nervios 😬", "RED LIGHT 💀", "traía prisa el compa jaja" },
	arranqueperfecta = { "¡¡QUÉ SALIDA!! ⚡", "REFLEJOS DE GATO 🐱", "SALIDA PERFECTA 🔥", "perfect launch!! ⚡", "{me} salió volando", "ni La Chispa lo vio jaja" },
	arranquedormido = { "¿¿se durmió?? 😴", "VERDE ES VERDE COMPA jaja", "despierten a {me} 😂", "buenos días jaja", "HELLO?? GREEN LIGHT 💀", "ya se fue el otro compa" },
	arranqueva = { "¡¡VAS GANANDO!! 🔥", "NO LO SUELTES", "¡PÍSALE PÍSALE PÍSALE! 💨", "ya casi la meta!!", "{me} VAMOS VAMOS VAMOS", "lo llevas atrás 😱", "GO GO GO", "échale el nitro!!" },
	arranqueatras = { "¡¡ALCÁNZALO!! 😱", "MÉTELE NITRO COMPA", "se te está yendo 😭", "{me} todavía alcanzas!!", "¡A FONDO A FONDO! 💨", "NOOO se nos va", "come on come on come on", "hasta la tabla!!" },
	arranquegana = { "¡¡GANÓ GANÓ GANÓ!! 🏆", "¡¡AJÚUUUA!! 🏁", "QUÉ CARRERÓN 🔥", "{me} eres el rey de la pista 👑", "ni las luces le vio jaja", "W RACE", "que le suba el sonidero!! 🔊", "así se corre compa", "clip it!!", "eso fue HISTÓRICO" },
	arranquepierde = { "casi casi 😭", "{me} LA REVANCHA!!", "los cambios compa, los cambios 😭", "F", "por poquito compa", "otra otra otra", "next time 💪", "traían lo mismo, fue pura mano 👀", "no pasa nada, así se aprende" },
	arranqueritmo = { "¡¡QUÉ CAMBIOS!! 🔥", "PURO PERFECTO ⚡", "{me} trae manos de piloto 🏎️", "CLEAN SHIFTS 🔥", "así se maneja compa", "ni una le falla 😱" },
	arranquetarde = { "¡¡CAMBIO CAMBIO CAMBIO!!", "se oye que llora ese motor 😭", "ese cambio llegó mañana 😂", "{me} mete el cambio compa", "SHIFT!! 💀" },
	arranquefoto = { "¿¿QUIÉN GANÓ?? 😱", "FOTO FOTO FOTO 📸", "yo vi que ganó {me}", "por una DEFENSA 😭😭", "PHOTO FINISH!!", "no respiro compa", "que El Flash enseñe la foto!!" },
	arranquerecord = { "¡¡TIEMPAZO!! 🔥", "RÉCORD RÉCORD RÉCORD", "NEW RECORD 🏆", "{me} eso no es carro, es cohete 🚀", "apúntenlo en la pizarra!!", "¿¿viste ese tiempo?? 😱" },
	arranquecaballo = { "¿¿A CABALLO EN LOS ARRANCONES?? 😂🐎", "un caballo de fuerza, literal 💀", "si gana el caballo me rapo jaja", "ese no quema llanta, quema herradura 🔥", "the horse is on the drag strip 💀💀" },
	carril = { "¡las parejeras! 🐎🔥", "¿hoy hay carreras?", "{me} habla con Don Nacho", "qué ambientazo 🤠", "se oye la banda hasta acá 🎺", "yo quiero ver correr a La Chancla jaja", "saca tu caballo compa", "huele a elote 🌽" },
	spam = { "W", "F", "L", "🔥", "🔥🔥🔥", "jajajaja", "xd", "KEKW", "gg", "😂😂😂", "💀", "o sea???", "uffff" },
}
-- where things are (rough boxes: x1, x2, z1, z2 in studs). Tune these if a comment fires in the wrong place.
local PLACES = {
	{ "aduana", 70, 170, -74, 74 },
	{ "arrancones", 410, 1486, 428, 526 }, { "arrancones", 326, 470, 526, 580 }, -- (the strip, and where the cars of the house stand)
	{ "carril", 80, 290, 440, 590 }, { "carril", 52, 902, 590, 760 },
	{ "cancha", 300, 470, 253, 348 },
	-- (the plaza of Los Mochis, see Shared/Plaza: its own places first)
	{ "iglesia", 618, 722, 219, 352 }, { "kiosko", 630, 710, 132, 212 }, { "cooperacha", 548, 612, 74, 128 }, { "podio", 742, 800, 70, 130 },
	{ "mercadito", 548, 619, 212, 352 }, { "malecon", 800, 875, 60, 353 }, { "plaza", 548, 800, 50, 352 },
	{ "taller", 705, 790, -164, -49 },
	{ "autocenter", -840, -705, -135, 108 },
	{ "cellconnect", -198, -146, -442, -412 }, { "cellconnect", 448, 483, 44, 84 },
	{ "arcade", -472, -429, -392, -346 },
	{ "antojeria", -404, -366, -362, -320 }, { "antojeria", 329, 361, -84, -47 },
	{ "billares", 419, 481, -84, -47 },
	{ "studio", -275, -240, 268, 297 }, { "studio", 384, 417, 47, 84 },
}
-- where one stays and has company: the chat goes on about it
local STAY = { plaza = true, kiosko = true, iglesia = true, cooperacha = true, podio = true, mercadito = true, malecon = true }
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
local SMALL = { ["Á"] = "á", ["É"] = "é", ["Í"] = "í", ["Ó"] = "ó", ["Ú"] = "ú", ["Ü"] = "ü", ["Ñ"] = "ñ" } -- (lower() leaves these big)
local function messy(t)
	local r = math.random()
	if r < 0.10 and #t > 4 then
		t = t:lower():gsub("\195[\129-\156]", SMALL):gsub("¿", ""):gsub("¡", "")
	elseif r < 0.16 then
		t = t:gsub("%.$", "")
	elseif r < 0.22 and t:lower():find("jaja") then
		t = t:gsub("[jJ][aA][jJ][aA]+", "jajajaja" .. string.rep("ja", math.random(0, 2)))
	elseif r < 0.27 and #t < 8 and t:find("%a$") then -- (a plain letter: half an emoji is no letter at all)
		t = t .. t:sub(-1) .. t:sub(-1)
	end
	return t
end

local chatOn = true
local order = 0
local MAX_LINES = 45 -- how many messages are kept (a phone held upright shows 40); as many as fit are showing: fitChat
local function addChat(name, text, nameColor, special, role)
	if not chatOn or not isLive then return end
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
	fitChat()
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
-- the races (src/client/Carril, src/client/Arrancones) write in the sky too: "letras" = their clock and big letters, "pulso" = one is
-- racing and has to see the road, "tarjeta" = the card with the result, which stands where the banners are
local function racing()
	for _, name in ipairs({ "CarrilHUD", "ArranconesHUD" }) do
		local g = playerGui:FindFirstChild(name)
		local full = g and g:GetAttribute("Ocupado")
		if full then return full end
	end
	return nil
end
-- the photo finish of a race begins (attribute Foto): who won is a secret until the picture stands still
local function secret()
	for _, name in ipairs({ "CarrilHUD", "ArranconesHUD" }) do
		local g = playerGui:FindFirstChild(name)
		if g and g:GetAttribute("Foto") then return true end
	end
	return false
end
local function room() -- for a banner (the chat tells all of it as well)
	local full = racing()
	return (full == nil or full == "letras") and not secret()
end
local donToken = 0
local function showDonation(text)
	donToken = donToken + 1
	local my = donToken
	don.Text = text
	don.Position = donAt + UDim2.fromOffset(0, racing() and 48 or 0)
	don.Visible = room()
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
	task.spawn(function() -- for 4 seconds; it waits for the end of a race and its card
		local left = 4
		while bigToken == my and left > 0 do
			big.Visible = room()
			if big.Visible then left -= 0.25 end
			task.wait(0.25)
		end
		if bigToken == my then big.Visible = false end
	end)
end

---------------------------------------------------------------------
-- Clips
---------------------------------------------------------------------
local recording, recStart, recWhy = false, 0, nil
local take = 0       -- which recording it is: Roblox may answer late, or never
local auto = true
local lastAuto = -999
local clips = {}     -- newest first: { capture, why, at, long, saved, shared }
local current        -- the one in the panel
local cardLeft = 0   -- seconds until the usual buttons come back
local opened = 0     -- when they started showing: a second tap meant for CLIP must not land on COMPARTIR
local asking         -- when a window for sharing or saving was opened (nil = closed): the clip waits for the answer...
local function asked(seconds) return asking ~= nil and os.clock() - asking < seconds end -- ...but not forever
local RACES = { ["carrera de caballos"] = true, ["carrera de arrancones"] = true } -- each of them gets its clip, and says itself when it is over

local function setClipButton()
	local left = 30 - (os.clock() - recStart)
	stopIcon.Visible = recording
	clipLook.Text = recording and string.format("     0:%02d", math.max(0, math.ceil(left))) or "📹 CLIP"
	clipLook.BackgroundColor3 = recording and Color3.fromRGB(120, 20, 30) or RED
	bigClip:show(recording and (RACES[recWhy] and "carrera" or "graba") or "listo", left)
end
local function clock(seconds) return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60)) end
local drawClips -- (below)
local WHY = { ["carrera de caballos"] = "CARRERA", ["rampa"] = "RAMPA", ["burnout pit"] = "BURNOUT", ["arrancones"] = "ARRANCONES", ["carrera de arrancones"] = "ARRANCONES", ["misión"] = "MISIÓN" }
local wanted            -- a race begins while something else is still being recorded: that one ends, and then the race's clip begins
local startClip
local told = false      -- it said already that this phone can't record by itself

local function markSaved(b, clip) -- (it can be saved again: nobody knows for sure that it got there)
	b.Text = clip.saved and "✓ GUARDADO" or "GUARDAR"
	b.BackgroundColor3 = clip.saved and Color3.fromRGB(30, 130, 75) or BLUE
end
local function drawCard()
	if not current then return end
	offerTitle.Text = "🎬 ¡Clip listo!  " .. clock(current.long)
	markSaved(saveLook, current)
end
local function closeCard()
	if not offer.Visible then return end
	usual.Visible, offer.Visible = true, false
	arrange()
	-- show where it went
	clipsLook.BackgroundColor3 = DARK
	TweenService:Create(clipsLook, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 2, true), { BackgroundColor3 = GOLD }):Play()
end
local function openCard(clip)
	current, cardLeft, asking, opened = clip, CARD_SECONDS, nil, os.clock()
	drawCard()
	timerFill.Size = UDim2.new(1, 0, 1, 0)
	usual.Visible, offer.Visible = false, true
	arrange()
	addChat("SISTEMA", saver:auto() and "¡Clip listo! En cuanto estés parado se abre la ventana: toca «" .. saver.word .. "»." or "¡Clip listo! Quien entre con tu link es TU referido.", GOLD, true)
end

local function lost(clip)
	local i = table.find(clips, clip)
	if i then table.remove(clips, i) end
	addChat("SISTEMA", "Ese clip ya no está disponible.", GREY, true)
	if current == clip then closeCard() end
	drawClips()
end
local LAUNCH = HttpService:JSONEncode({ ref = player.UserId }) -- (whoever comes with the link is this player's referral)
local mayShare -- what Roblox says about this account (its age, its country). nil = nothing yet
task.spawn(function() pcall(function() mayShare = game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(player).IsContentSharingAllowed end) end)
local function shareClip(clip)
	if asked(2) or not CaptureService then return end
	asking = os.clock()
	-- (who may not share gets a "no" from Roblox that no finger gave. The clip is still there)
	local from, heardNo = os.clock(), false
	local function cannot()
		asking = nil
		if heardNo then return end
		heardNo = true
		addChat("SISTEMA", "Aquí Roblox no deja compartir. Toca GUARDAR y compártelo desde tus fotos.", GREY, true)
	end
	local ok = saver:window(clip, LAUNCH, function()
		asking, clip.shared = nil, true
		cardLeft = math.min(cardLeft, 4)
		drawClips()
		addChat("SISTEMA", "¡Gracias por compartir! Cada jugador nuevo que entre con tu link es tu referido.", GREEN, true)
	end, function()
		-- (a phone may say it although its window is open)
		if os.clock() - from < 0.7 and mayShare == false then cannot() else asking = nil end
	end)
	if not ok then cannot() end
end
function keep.draw()
	local on = saver:auto()
	keep.lamp.BackgroundColor3 = on and GREEN or Color3.fromRGB(95, 97, 106)
	keep.look.BackgroundColor3, keep.look.TextColor3 = on and Color3.fromRGB(30, 92, 60) or DARK, on and WHITE or GREY
	keep.note.Text = on and "Al terminar cada clip se abre la ventana de tu teléfono." or "Guarda los que te gusten antes de salir del juego."
end
saver = ClipSaver.new(playerGui, {
	capture = CaptureService,
	opens = function() asking = os.clock() end,
	closed = function() asking = nil end,
	choose = function(how, sure)
		remote:FireServer("clips", how, sure)
		keep.draw()
		if how == keep.told then return end
		keep.told = how
		if how == "solo" then addChat("SISTEMA", "Listo: al terminar cada clip se abre la ventana de tu teléfono. Lo apagas en 🎬.", GREEN, true)
		elseif how == "yo" then addChat("SISTEMA", "Va, tú decides cuáles guardar. Si cambias de idea: AUTO-GUARDAR en 🎬.", GREY, true) end
	end,
	saved = function(clip)
		asking, clip.saved = nil, true
		cardLeft = math.min(cardLeft, 6) -- a moment to share it too
		drawCard()
		drawClips()
	end,
	gone = lost,
	missed = function() -- (nobody knows for sure: some phones may say no although their window is there)
		keep.draw()
		if keep.missed then return end
		keep.missed = true
		addChat("SISTEMA", "¿No se abrió la ventana de tu teléfono? Tu clip está en 🎬: toca GUARDAR.", GREY, true)
	end,
})
rescale()
-- what the player chose on an earlier visit (the server keeps it; nil = it has not said anything yet, then nobody is asked)
do
	local function recall()
		saver.how, saver.sure = player:GetAttribute("StreamClips"), saver.sure or player:GetAttribute("StreamFotos") == true
		keep.told = saver.how
		keep.draw()
	end
	for _, a in ipairs({ "StreamClips", "StreamFotos" }) do player:GetAttributeChangedSignal(a):Connect(recall) end
	recall()
	keep.button.Activated:Connect(function() saver:pick(saver:auto() and "yo" or "solo") end)
end
local function saveClip(clip)
	if asked(1) or not CaptureService then return end
	saver:save(clip, LAUNCH)
end

drawClips = function()
	clipsLook.Text = #clips > 0 and "🎬 " .. #clips or ""
	placeClip()
	for _, c in ipairs(clipsList:GetChildren()) do c:Destroy() end
	if #clips == 0 then clipsPanel.Visible = false end
	clipsPanel.Size = UDim2.fromOffset(410, 74 + math.max(1, #clips) * ROW_H)
	for i, clip in ipairs(clips) do
		local r = new("Frame", { Name = "Clip" .. i, Position = UDim2.fromOffset(0, (i - 1) * ROW_H), Size = UDim2.new(1, 0, 0, ROW_H - 6), BackgroundColor3 = Color3.fromRGB(28, 29, 36), BorderSizePixel = 0 }, clipsList)
		corner(r, 8)
		local ago = math.floor((os.clock() - clip.at) / 60)
		new("TextLabel", { Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(130, 18), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
			Text = (WHY[clip.why] or "CLIP") .. " · " .. clock(clip.long) }, r)
		new("TextLabel", { Position = UDim2.fromOffset(10, 25), Size = UDim2.fromOffset(130, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left,
			Text = (ago < 1 and "hace un momento" or "hace " .. ago .. " min") .. (clip.shared and " · compartido" or "") }, r)
		local share = new("TextButton", { Name = "Compartir", Position = UDim2.fromOffset(150, 4), Size = UDim2.fromOffset(120, 40), BackgroundColor3 = RED, BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE, Text = "COMPARTIR" }, r)
		corner(share, 7)
		local save = new("TextButton", { Name = "Guardar", Position = UDim2.fromOffset(275, 4), Size = UDim2.fromOffset(107, 40), BorderSizePixel = 0, Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = WHITE }, r)
		corner(save, 7)
		markSaved(save, clip)
		for _, q in ipairs({ { share, "share" }, not clip.saved and { save, "save" } or nil }) do -- the picture in front of the word
			new("UIPadding", { PaddingLeft = UDim.new(0, 24) }, q[1])
			Icons.new(q[1], q[2], 15, WHITE).Position = UDim2.new(0, -5, 0.5, 0)
		end
		share.Activated:Connect(function() shareClip(clip) end)
		save.Activated:Connect(function() saveClip(clip) end)
	end
end

-- a recording is over. mine = which one, from = when it began, why = what started it
local function onCaptureReady(mine, from, why, result, capture)
	if mine == take then -- (the answer to an older one changes nothing about the one that is running)
		take += 1
		recording = false
		setClipButton()
		if wanted then
			task.delay(0.2, startClip, wanted)
			wanted = nil
			if why then return end -- (one that had begun by itself on the way to the race: nobody needs it)
		end
	elseif not capture then return end
	if not capture then
		addChat("SISTEMA", result == Enum.VideoCaptureResult.ScreenSizeChanged and "El clip se cortó porque giraste la pantalla." or "Ese clip no se pudo guardar.", GREY, true)
		return
	end
	local long = os.clock() - from
	pcall(function() if capture.TimeLength > 0 then long = capture.TimeLength end end)
	local clip = { capture = capture, why = why, at = os.clock(), long = math.min(long, 30) }
	table.insert(clips, 1, clip)
	while #clips > KEEP_CLIPS do table.remove(clips) end
	local top = ReplicatedStorage:FindFirstChild("PlazaRemote")
	if top then top:FireServer("clip") end -- (it counts for the TOP of the week: src/server/TopSemana)
	if not recording then bigClip:show("hecho") end
	drawClips()
	openCard(clip)
	saver:ready(clip, LAUNCH)
end
-- Roblox sometimes never says that a recording is over (it happens to others too: https://devforum.roblox.com/t/4978781).
-- Then CLIP would be stuck for the rest of the visit
local function giveUp(mine, seconds)
	task.delay(seconds, function()
		if mine ~= take or not recording then return end
		take += 1
		recording = false
		setClipButton()
		addChat("SISTEMA", "Roblox no entregó ese clip. Ya puedes grabar otro.", GREY, true)
		if wanted then startClip(wanted) wanted = nil end
	end)
end
startClip = function(why, tries)
	if recording or not CaptureService then
		if not CaptureService and not (why and told) then
			told = told or why ~= nil
			addChat("SISTEMA", "Los clips no funcionan en este dispositivo.", GREY, true)
		end
		return
	end
	recording = true
	recStart, recWhy = os.clock(), why
	take += 1
	saver:close() -- (its window would be in the picture)
	setClipButton()
	local mine, from = take, recStart
	task.spawn(function()
		local ok, res = pcall(function()
			return CaptureService:StartVideoCaptureAsync(function(result, capture) onCaptureReady(mine, from, why, result, capture) end, {})
		end)
		if mine ~= take then return end
		if not ok or res ~= Enum.VideoCaptureStartedResult.Success then
			take += 1
			recording = false
			setClipButton()
			if ok and res == Enum.VideoCaptureStartedResult.CapturingAlready and RACES[why] and (tries or 0) < 5 then
				task.delay(0.5, startClip, why, (tries or 0) + 1) -- (the last one is still being put away)
			elseif not (why and told) then
				told = told or why ~= nil
				addChat("SISTEMA", "No se pudo grabar el clip aquí (" .. tostring(ok and res or "error") .. ").", GREY, true)
			end
		else
			giveUp(mine, 42)
			if why then addChat("SISTEMA", "🎬 Grabando clip: " .. why, GREY, true) end
		end
	end)
end
local function stopClip()
	if not (recording and CaptureService) then return end
	pcall(function() CaptureService:StopVideoCapture() end)
	giveUp(take, 8)
end
local toldRace = -99
local function toggleClip()
	if recording and RACES[recWhy] then -- (a thumb that misses the NITRO must not cost the photo finish)
		if os.clock() - toldRace > 20 then
			toldRace = os.clock()
			addChat("SISTEMA", "La carrera se graba sola, hasta la foto de la meta.", GREY, true)
		end
		return
	end
	if recording then return stopClip() end
	closeCard()
	startClip(nil)
end
bigClip = ClipButton.new(playerGui, toggleClip)
placeClip()
-- something worth a clip is going on: the big button says so. (Not in a race, that one records itself)
local SPARKS = { aguanta = true, caballito = true, mortal = true, nitro = true } -- (and a jump that is no hop: see `heard`)
local function spark() if not recording and racing() == nil then bigClip:hot() end end
-- May a window come up by itself now? Never over driving, a race, a mission, a game or something one reads.
-- -> for how many seconds it has to be this quiet before (nil = not now), and whether somebody is driving off
function keep.quiet()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local speed = root and root.AssemblyLinearVelocity.Magnitude or 3
	local full, garage, wheel = racing(), playerGui:FindFirstChild("GarageShop"), playerGui:FindFirstChild("DriveControls")
	local hands = wheel and wheel:GetAttribute("Manos") -- (a burnout hardly moves)
	if speed > 2 or hands == "pedal" or recording or asked(30) or secret() or (full and full ~= "tarjeta") or (hands and not full) or (garage and garage.Enabled)
		or player:GetAttribute("Jugando") or player:GetAttribute("StreamEnMision") or game:GetService("GuiService").MenuIsOpen or UserInputService:GetFocusedTextBox() then return nil, speed > 12 end
	for _, o in ipairs(CollectionService:GetTagged("SobreManejo")) do -- the windows and menus of the game. (The buttons are smaller)
		if o.Name ~= "Tarjeta" and o.AbsoluteSize.X > 150 then
			local up = o
			while up and up:IsA("GuiObject") and up.Visible do up = up.Parent end
			if up and up:IsA("LayerCollector") and up.Enabled then return nil, false end
		end
	end
	return full and 2.5 or 1, false -- (the result of a race: one wants to see it first)
end
-- every quarter of a second, from the loop at the end
local function clipTimer(dt)
	if recording then setClipButton() end
	bigClip:tick()
	if saver.next or saver.byItself then saver:tick(dt, keep.quiet()) end
	-- (as long as one is busy with a clip the card with the result of a race waits: Shared/Carrera/Screen)
	local busy = saver:isOpen() or clipsPanel.Visible or asked(20)
	if (gui:GetAttribute("Guardando") == true) ~= busy then gui:SetAttribute("Guardando", busy or nil) end
	if not offer.Visible or asked(30) or saver:isOpen() then return end
	cardLeft -= dt
	TweenService:Create(timerFill, TweenInfo.new(dt, Enum.EasingStyle.Linear), { Size = UDim2.new(math.clamp(cardLeft / CARD_SECONDS, 0, 1), 0, 1, 0) }):Play()
	if cardLeft <= 0 then closeCard() end
end

clipBtn.Activated:Connect(toggleClip)
clipsBtn.Activated:Connect(function()
	local on = not clipsPanel.Visible
	if on then drawClips() end
	clipsPanel.Visible = on
end)
clipsClose.Activated:Connect(function() clipsPanel.Visible = false end)
autoBtn.Activated:Connect(function()
	auto = not auto
	lamp.BackgroundColor3 = auto and GREEN or Color3.fromRGB(95, 97, 106)
	autoLook.BackgroundColor3 = auto and DARK or DARKER
	autoLook.TextColor3 = auto and WHITE or GREY
end)
chatBtn.Activated:Connect(function()
	chatOn = not chatOn
	chat.Visible = chatOn
	chatLook.BackgroundColor3 = chatOn and DARK or DARKER
	chatLook.TextTransparency = chatOn and 0 or 0.5
end)
miniBtn.Activated:Connect(function() mini = true arrange() end)
pill.Activated:Connect(function() mini = false arrange() end)
local function onOffer(b, action)
	b.Activated:Connect(function() if offer.Visible and os.clock() - opened > 0.4 then action(current) end end)
end
onOffer(shareBtn, shareClip)
onOffer(saveBtn, saveClip)
onOffer(closeBtn, function(clip)
	saver:skip(clip) -- (not this one: then its window does not come by itself either)
	closeCard()
end)
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.C then toggleClip() end
end)

---------------------------------------------------------------------
-- Live numbers from the server (and the chat noticing them)
---------------------------------------------------------------------
local lastViewers, lastFollowers = nil, nil
local lastActivity = os.clock() -- anything the chat can react to resets this
local known = false -- whether there is a phone (the server says so a moment after joining; until then the chat waits)
local PHONE = 300
pcall(function() PHONE = require(Shared.Stores.Goods).PHONES[1].price end)
local function refreshSteps()
	local ls = player:FindFirstChild("leaderstats")
	local rich = ls ~= nil and ls:FindFirstChild("Feria") ~= nil and ls.Feria.Value >= PHONE
	for i, text in ipairs({ "Gana $" .. PHONE .. ": haz una chamba en la luz verde", "Compra tu celular en Cell Connect", "¡Sales EN VIVO y llega la gente!" }) do
		local now = i == (rich and 2 or 1)
		stepRows[i].l.Text, stepRows[i].l.TextColor3 = text, now and WHITE or GREY
		stepRows[i].n.Text = i == 1 and rich and "✓" or tostring(i)
		stepRows[i].n.BackgroundColor3 = i == 1 and rich and Color3.fromRGB(30, 130, 75) or (now and RED or DARK)
	end
end
-- EN VIVO, or SIN SEÑAL while there is no phone
local function signal()
	local tel = player:GetAttribute("StreamTel")
	known = known or tel ~= nil
	isLive = tel ~= 0
	live.Text = isLive and "● EN VIVO" or "SIN SEÑAL"
	live.BackgroundColor3 = isLive and RED or Color3.fromRGB(84, 86, 98)
	pill.BackgroundColor3 = live.BackgroundColor3
	viewersLbl.Visible, hypeBg.Visible, hypeLbl.Visible = isLive, isLive, isLive
	refreshSteps()
	arrange()
end
player:GetAttributeChangedSignal("StreamTel"):Connect(signal)
player:GetAttributeChangedSignal("StreamAntojo"):Connect(function() antojoLbl.Text = player:GetAttribute("StreamAntojo") or "" end)
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 60)
	local feria = ls and ls:WaitForChild("Feria", 10)
	if feria then
		feria:GetPropertyChangedSignal("Value"):Connect(refreshSteps)
		refreshSteps()
	end
end)
signal()
task.delay(20, function() known = true end) -- (a server that says nothing about phones: live as always)
local function refresh()
	local v = player:GetAttribute("StreamViewers") or 0
	local f = player:GetAttribute("StreamSeguidores") or 0
	local lv = player:GetAttribute("StreamNivel") or 1
	local title = player:GetAttribute("StreamTitulo") or "Cero"
	local hype = player:GetAttribute("StreamHype") or 0
	viewersLbl.Text = "👁 " .. short(v)
	pill.Text = isLive and "● " .. short(v) or "SIN SEÑAL"
	levelLbl.Text = isLive and "Nivel " .. lv .. " · " .. title or "Todavía no tienes celular"
	levelLbl.Size = UDim2.fromOffset(isLive and 150 or 240, 16)
	folLbl.Text = isLive and short(f) .. " seg." or ""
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
for _, a in ipairs({ "StreamViewers", "StreamSeguidores", "StreamNivel", "StreamHype", "StreamTel" }) do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

local function bump() lastActivity = os.clock() end
local nextChat = os.clock() + 3 -- when the next viewer says something

-- "+3 seguidores (0.8 s en el aire)"
local function more(n, why)
	if n and n > 0 then addChat("⭐", "+" .. n .. (n == 1 and " seguidor (" or " seguidores (") .. why .. ")", GOLD, true) end
end

local function heard(d)
	local k = d.tipo
	bump()
	if SPARKS[k] or k == "salto" and not d.poco then spark() end
	if k == "salto" then
		say(d.caballo and "brinco" or "salto", d.poco and math.random(1, 2) or math.random(2, 4))
		more(d.seguidores, d.aire .. " s en el aire")
	elseif k == "aguanta" then
		say("aguanta", math.random(1, 3))
	elseif k == "caballito" then
		say("caballito", math.random(2, 3))
		if d.record then addChat("SISTEMA", "🏆 Récord de caballito: " .. d.tiempo .. " s", GOLD, true) end
		more(d.seguidores, "caballito de " .. d.tiempo .. " s")
	elseif k == "mortal" then
		say("mortal", math.random(4, 6))
		more(d.seguidores, (d.vueltas or 1) > 1 and d.vueltas .. " vueltas en el aire" or "mortal")
	elseif k == "nitro" and d.caballo then
		say("espuelas", math.random(2, 3))
		more(d.seguidores, "a todo galope")
	elseif k == "nitro" then
		local own = {} -- what is special about this one
		if d.moto then table.insert(own, "nitromoto") end
		if d.nivel == 4 then table.insert(own, "nitrochuy") elseif d.nivel == 3 then table.insert(own, "nitroazul") end
		say("nitro", #own > 0 and 1 or math.random(2, 3))
		if #own > 0 then say(own[math.random(1, #own)], math.random(1, 2)) end
		more(d.seguidores, d.nivel == 4 and "nitro de Chuy" or "nitro nivel " .. (d.nivel or 1))
	elseif k == "choque" then
		say(d.caballo and "tropezon" or "choque", math.random(2, 4))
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
	elseif k == "telefono" then
		if d.primero then
			showBig("🔴 ¡ESTÁS EN VIVO!\nYa te están viendo. ¡Haz algo chido!", WHITE)
			nextChat = os.clock() + 9
			for i = 1, 7 do task.delay(0.8 + i * 1.1, function() say("primero") end) end
		else
			say("celnuevo", math.random(3, 4))
		end
	elseif k == "equipo" then
		if LINES[d.pieza] then say(d.pieza, math.random(3, 4)) end
	elseif k == "antojo" then
		say("antojo", math.random(3, 4))
		more(d.seguidores, tostring(d.icono or "") .. " " .. tostring(d.nombre or ""))
	elseif k == "juego" then
		if d.juego == "carrera" then
			if d.record then say("carrilrecord", 2) end
			say(d.gano and "carrilgana" or "carrilpierde", d.gano and math.random(3, 5) or math.random(2, 3))
		elseif d.juego == "arrancon" then
			if d.record then say("arranquerecord", 2) end
			say(d.gano and "arranquegana" or "arranquepierde", d.gano and math.random(3, 5) or math.random(2, 3))
		elseif d.juego == "billar" then say(d.gano and "billar" or "billarmal", 3)
		elseif d.record then say("juegorecord", 4)
		elseif d.gano == false then say("juegomal", 2)
		else say(d.juego == "alitas" and "picante" or "juego", math.random(2, 3)) end
		if d.record and d.puntos then addChat("SISTEMA", "🏆 Tu récord de la semana: " .. comma(d.puntos) .. " puntos", GOLD, true) end
		more(d.seguidores, d.juego == "carrera" and "en las carreras" or d.juego == "arrancon" and "en los arrancones" or "en vivo jugando")
	elseif k == "prueba" then
		for _, c in ipairs(chat:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
	elseif k == "referido" then
		local txt = d.nombre and (d.nombre .. " entró al juego con tu clip!") or ((d.nuevos or 1) .. " jugadores nuevos entraron con tus clips!")
		showBig("🔗 " .. txt .. "\nReferidos: " .. (d.total or 0), GREEN)
	elseif k == "premio" then
		showBig("🏆 ¡" .. d.referidos .. " REFERIDOS! Desbloqueaste un premio", GOLD)
	elseif k == "grabar" then
		local why = ({ rampa = "rampa", burnout = "burnout pit", arrancones = "arrancones", mision = "misión", carrera = "carrera de caballos", arrancon = "carrera de arrancones" })[d.motivo or ""]
		if not auto then return spark() end
		if RACES[why] then
			lastAuto = os.clock()
			if recording then
				wanted = why
				stopClip()
			else startClip(why) end
		elseif not recording and os.clock() - lastAuto > 90 then
			lastAuto = os.clock()
			startClip(why)
		else spark() end
	end
end
remote.OnClientEvent:Connect(function(d)
	local since = os.clock()
	while secret() and os.clock() - since < 6 do task.wait(0.05) end
	heard(d)
end)

-- the race is over, photo finish and all (src/client/Carril, src/client/Arrancones): so is its clip
local ends = new("BindableEvent", { Name = "Corta" }, gui)
ends.Event:Connect(function()
	wanted = nil
	if RACES[recWhy] then stopClip() end
end)

-- the games of the arcade and the billar (src/client) tell the chat what is going on: Dice:Fire("juegorecord", 3)
local voice = new("BindableEvent", { Name = "Dice" }, gui)
voice.Event:Connect(function(kind, n)
	if not LINES[kind] then return end
	bump()
	nextChat = math.max(nextChat, os.clock() + 1.5)
	say(kind, n)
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
local lastSpeedNote, lastPlace, lastPlaceAt, lastRide = 0, nil, 0, nil
local lastKindAt = {}
local function cooled(kind, secs)
	local t = os.clock()
	if t - (lastKindAt[kind] or -999) < secs then return false end
	lastKindAt[kind] = t
	return true
end
-- the parachute behind the finish line of the drag strip opened (`vehicle client` counts them)
player:GetAttributeChangedSignal("Paracaidas"):Connect(function()
	if cooled("paracaidas", 20) then
		bump()
		spark()
		say("paracaidas", math.random(2, 3), 1)
	end
end)

-- a horse stood up on its hind legs (`vehicle client` counts them)
player:GetAttributeChangedSignal("DeManos"):Connect(function()
	if cooled("demanos", 15) then
		bump()
		spark()
		say("demanos", math.random(2, 3), 1)
	end
end)
-- the plaza of Los Mochis (src/server/Plaza, src/server/TopSemana)
task.spawn(function()
	local plaza = ReplicatedStorage:WaitForChild("PlazaRemote", 120)
	if not plaza then return end
	local Plaza = require(ReplicatedStorage.Shared.Plaza)
	plaza.OnClientEvent:Connect(function(kind, a)
		if type(a) ~= "table" then return end
		local me = a.i == player.UserId
		if kind == "dono" then -- somebody gave Robux: everybody sees it, and it makes nobody stronger
			local pillar = Plaza.pillar(a.t)
			addChat("COOPERACHA", tostring(a.n) .. " cooperó con " .. tostring(a.r) .. " Robux 🐷💛", GOLD, true)
			if me then showBig("💛 ¡GRACIAS POR COOPERAR! 💛\n" .. (pillar and "Ya eres " .. pillar.name or "Tu nombre ya está en la plaza"), GOLD)
			else showDonation("🐷 " .. tostring(a.n) .. " cooperó con\n" .. tostring(a.r) .. " Robux. ¡Gracias!") end
			bump()
			say("dono", me and 5 or 3, 1)
		elseif kind == "premio" then -- last week's place, and what it pays
			local list = Plaza.LIST[a.lista]
			if not list then return end
			local where = "Lugar " .. tostring(a.lugar) .. " en " .. string.lower(list.name)
			showBig("🏆 ¡TOP DE LA SEMANA! 🏆\n" .. where .. ": +$" .. comma(a.feria or 0), GOLD)
			addChat("SISTEMA", where .. " la semana pasada: +$" .. comma(a.feria or 0) .. (a.titulo and " y una semana con el título " .. tostring(a.titulo) or "") .. ".", GREEN, true)
			bump()
			spark()
			say("topgana", 5, 1)
		elseif me and (kind == "vela" or kind == "moneda") and cooled(kind, 12) then
			bump()
			say(kind, math.random(1, 2), 1)
		elseif me and kind == "fuera" and cooled("sinmotor", 20) then
			bump()
			say("sinmotor", 2, 1)
		end
	end)
end)
-- what you ride: "caballo", "moto", "troca" or nothing (every vehicle is "IsMoped", a chair is not; only the motorcycle has
-- neither a VehicleKey nor a RentalKind)
local function rides(seat)
	local m = seat and seat.Parent
	if not (m and (seat:GetAttribute("IsMoped") or m:GetAttribute("IsMoped"))) then return nil end
	if m:GetAttribute("VehicleKey") == "Caballo" then return "caballo" end
	return m:GetAttribute("VehicleKey") == nil and m:GetAttribute("RentalKind") == nil and "moto" or "troca"
end

while true do
	task.wait(0.25)
	live.BackgroundTransparency = (math.floor(os.clock() * 1.2) % 2 == 0) and 0 or 0.35
	clipTimer(0.25)
	if os.clock() >= nextChat and known and isLive then
		local v = player:GetAttribute("StreamViewers") or 1
		local hype = player:GetAttribute("StreamHype") or 0
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local seat = hum and hum.SeatPart
		local speed = seat and seat.AssemblyLinearVelocity.Magnitude or 0
		local ride = rides(seat)
		local place = root and placeAt(root.Position) or nil
		local playing = player:GetAttribute("Jugando") -- which game, at a machine or at the billar
		local now = os.clock()

		-- noticed a new place
		if place and place ~= lastPlace and now - lastPlaceAt > 25 then
			lastPlaceAt = now
			say(place, math.random(1, 3))
			-- just got on something
		elseif ride and lastRide == nil and cooled("ride", 40) then
			say(ride, ride == "caballo" and 3 or 1)
		elseif playing and math.random() < 0.3 then
			say(playing == "billar" and "billares" or (playing == "alitas" and "picante" or "juego"))
		elseif speed < 1 and not playing and now - lastActivity > 25 and math.random() < 0.55 then
			say(STAY[place] and math.random() < 0.75 and place or "idle") -- (on a bench of the plaza nobody is asleep)
		elseif speed > (ride == "caballo" and 38 or 45) and now - lastSpeedNote > 10 then
			lastSpeedNote = now
			say(ride == "caballo" and "galope" or "rapido", math.random(1, 2))
		elseif hype > 60 and math.random() < 0.5 then
			if cooled("chispa", 45) then spark() end
			say("hype", math.random(1, 3))
		elseif math.random() < 0.12 then
			-- a few people just spam
			local piece = LINES.spam[math.random(1, #LINES.spam)]
			for i = 1, math.random(2, 4) do
				task.delay(i * (0.2 + math.random() * 0.3), function() viewerSays(piece) end)
			end
		else
			-- (whoever has never raced hears where it goes on)
			local horses = player:GetAttribute("CarrilMejor") == nil
			local cars = player:GetAttribute("ArranconesMejor") == nil and (player:GetAttribute("ArranconesVencidos") or "") == ""
			say(STAY[place] and math.random() < 0.3 and place or ride == "troca" and math.random() < 0.08 and "tutroca" or ride == "caballo" and horses and place ~= "carril" and math.random() < 0.1 and "rumor"
				or (ride == "troca" or ride == "moto") and cars and place ~= "arrancones" and math.random() < 0.06 and "rumorpista" or "general")
		end
		lastPlace = place
		lastRide = seat

		-- the chat never stops: a new message every ~1-3.5 s, faster with more viewers and hype
		local interval = math.clamp(3.5 - math.log(v + 1) * 0.35 - hype / 60, 0.9, 3.5)
		nextChat = os.clock() + interval * (0.6 + math.random() * 0.8)
	end
end