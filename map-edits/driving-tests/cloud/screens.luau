-- The rest of the screen, built by the real engine: the stream panel with its clips, MENÚ, the vehicle picker and the
-- missions (what the fingers do with them, and where things are: screen/check.luau).      pack.py screens.luau TOUCH=1
local client = World.client()
local DIR = "src/place/StarterPlayer/StarterPlayerScripts/"
local bad = 0
local function check(ok, text) print((ok and "ok   " or "!!!  ") .. text) if not ok then bad += 1 end end
local gui = me:WaitForChild("PlayerGui")
local function remote()
	local values, signals = {}, {}
	local r = { OnClientEvent = World.Signal(), sent = {} }
	function r:FireServer(...) table.insert(self.sent, { ... }) end
	function r:GetAttribute(n) return values[n] end
	function r:SetAttribute(n, v) values[n] = v if signals[n] then signals[n]:Fire() end end
	function r:GetAttributeChangedSignal(n) signals[n] = signals[n] or World.Signal() return signals[n] end
	return r
end
MOCK.streamRemote, MOCK.missionEvent = remote(), remote()

-- phones record with this. A picture stands in for the video
local film = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(4, 4) })
local asked = {}
MOCK.capture = {
	StartVideoCaptureAsync = function(_, ready, options) assert(type(ready) == "function" and type(options) == "table") MOCK.ready = ready return Enum.VideoCaptureStartedResult.Success end,
	StopVideoCapture = function() MOCK.ready(Enum.VideoCaptureResult.Success, film) end,
	PromptShareCapture = function(_, content, launch, yes, no)
		assert(typeof(content) == "Content" and content.Object == film and type(launch) == "string" and type(yes) == "function" and type(no) == "function")
		table.insert(asked, { kind = "share", launch = launch, yes = yes, no = no })
	end,
	PromptSaveCapturesToGallery = function(_, list, done) assert(list[1] == film and type(done) == "function") table.insert(asked, { kind = "save", done = done }) end,
}

-- some of these scripts end with a loop that never stops: no error in 3 seconds is what counts
local function run(name, extra)
	local ok, err
	task.spawn(function() ok, err = pcall(World.run, DIR .. name, RS, extra or {}) end)
	for _ = 1, 30 do if ok == nil then task.wait(0.1) end end
	check(ok ~= false, name .. (ok == false and ": " .. tostring(err) or ok and " starts" or " starts and keeps running"))
	return ok ~= false
end
run("HUD menu.client.luau")
run("CarPicker.client.luau", { ['ReplicatedStorage:WaitForChild("VehicleEvent")'] = "MOCK.event" })
run("mission hud.client.luau", { ['ReplicatedStorage:WaitForChild("MissionEvent")'] = "MOCK.missionEvent" })
do -- a mission starts, talks and ends; the store gets its list
	local fire = MOCK.missionEvent.OnClientEvent
	fire:Fire("status", "Lleva la mercancía") fire:Fire("timer", 95) fire:Fire("toast", "¡Buen trabajo!")
	MOCK.Run.Heartbeat:Fire(0.1)
	task.wait(0.1)
	local hud, talk = gui.MissionHUD, gui.MissionMessages.Toasts
	print("mission: \"" .. hud.Status.Text .. "\" showing " .. tostring(hud.Status.Visible) .. ", clock " .. hud.Timer.Text .. ", messages " .. #talk:GetChildren() - 1)
	MOCK.missionEvent:SetAttribute("Shop", game:GetService("HttpService"):JSONEncode({}))
end
local LOOP = "while true do\n\ttask.wait(0.25)"
local good = run("StreamHUDv2.client.luau", {
	['ReplicatedStorage:WaitForChild("StreamRemote")'] = "MOCK.streamRemote",
	['ReplicatedStorage:WaitForChild("FutbolRemote", 40)'] = "nil",
	['pcall(function() CaptureService = game:GetService("CaptureService") end)'] = "CaptureService = MOCK.capture",
	[LOOP] = "MOCK.hud = { clip = toggleClip, close = closeCard, card = offer, clips = clips, share = shareClip, save = saveClip, tick = clipTimer, list = clipsPanel, panel = panel, draw = drawClips, donation = showDonation }\ndo return true end\n" .. LOOP,
})
for _, name in { "HudMenu", "CarPicker", "MissionHUD", "MissionWindows", "MissionMessages", "StreamHUD", "StreamHUDClips", "DriveControls", "ControlesOpciones", "VehicleHUD" } do
	local g = gui:FindFirstChild(name)
	check(g ~= nil and g:IsA("ScreenGui"), name .. ": " .. (g and #g:GetDescendants() .. " objects, order " .. g.DisplayOrder or "missing"))
end

if good then
	local h = MOCK.hud
	local function wait(seconds) World.clock += seconds h.tick(seconds) task.wait(0.05) end
	h.clip() task.wait(0.05) wait(6) h.clip() task.wait(0.05)
	check(h.card.Visible and #h.clips == 1 and math.abs(h.clips[1].long - 6) < 0.1, "a clip of 6 seconds shows in the panel")
	h.close() check(not h.card.Visible and #h.clips == 1, "the X closes it and the clip stays")
	h.draw() check(h.list.List:FindFirstChild("Clip1") ~= nil, "it waits in the list")
	h.share(h.clips[1]) check(asked[1] and asked[1].kind == "share" and string.find(asked[1].launch, "777") ~= nil, "share: Roblox's window gets the clip and " .. tostring(asked[1] and asked[1].launch))
	asked[1].yes() check(h.clips[1].shared == true, "shared")
	h.save(h.clips[1]) check(asked[2] and asked[2].kind == "save", "save: Roblox's window gets the clip")
	asked[2].done({ [film] = true }) check(h.clips[1].saved == true, "saved")
	-- by itself at a hype spot, stopped by the time limit, and it goes away on its own
	wait(100) MOCK.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "arrancones" }) task.wait(0.05)
	MOCK.ready(Enum.VideoCaptureResult.TimeLimitReached, film)
	check(h.card.Visible and #h.clips == 2, "a clip that started by itself shows in the panel")
	wait(11) check(h.card.Visible, "still there after 11 seconds") wait(2) check(not h.card.Visible and #h.clips == 2, "gone after 13, the clip stays")
	h.clip() task.wait(0.05) MOCK.ready(Enum.VideoCaptureResult.ScreenSizeChanged, nil) check(#h.clips == 2 and not h.card.Visible, "a recording that failed changes nothing")
	for _, kind in { "salto", "choque", "tope", "victoria", "derrota" } do MOCK.streamRemote.OnClientEvent:Fire({ tipo = kind, seguidores = 5, aire = 1 }) end
	MOCK.streamRemote.OnClientEvent:Fire({ tipo = "donacion", monto = 25 }) MOCK.streamRemote.OnClientEvent:Fire({ tipo = "nivel", nivel = 2, titulo = "Nuevo" })
	MOCK.streamRemote.OnClientEvent:Fire({ tipo = "mision", exito = true, bono = 50 })
	task.wait(0.3) print("the chat and the banners took every message")
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
