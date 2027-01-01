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
	[LOOP] = "MOCK.hud = { clip = toggleClip, close = closeCard, card = offer, clips = clips, share = shareClip, save = saveClip, tick = clipTimer, list = clipsPanel, panel = panel, draw = drawClips, donation = showDonation, saver = saver, big = bigClip, say = addChat }\ndo return true end\n" .. LOOP,
})
for _, name in { "HudMenu", "CarPicker", "MissionHUD", "MissionWindows", "MissionMessages", "StreamHUD", "StreamHUDClips", "StreamHUDClip", "StreamHUDGuardar", "DriveControls", "ControlesOpciones", "VehicleHUD" } do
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
	-- onto the phone: at the tap the phone's own window, behind it the question; and the other way, through Roblox's gallery
	local win = h.saver.frame
	h.save(h.clips[1]) check(asked[2] and asked[2].kind == "share" and asked[2].launch == asked[1].launch and win.Visible and win.Telefono.Visible, "save: at the tap the phone's window gets the clip, and it asks: " .. win.Telefono.Pregunta.Text .. " (" .. win.Telefono.Renglon.Texto.Text .. ")")
	h.saver:gallery() check(asked[3] and asked[3].kind == "save" and win.Roblox.Visible and not win.Telefono.Visible, "the other way: Roblox's gallery gets it")
	asked[3].done({ [film] = true }) check(win.Roblox.Numero1.Texto.Text == "✓" and not h.clips[1].saved, "the first step is ticked off")
	h.saver:yes() check(h.clips[1].saved == true and not win.Visible and not h.saver.sure, "saved")
	h.save(h.clips[1]) check(asked[4] and asked[4].kind == "share" and win.Telefono.Visible, "once more: the phone's window again, not the gallery") h.saver:yes() check(h.saver.sure and not win.Visible, "that one works")
	-- AUTO-GUARDAR, with every window of the game around it: the first clip asks, after a yes the phone's window comes by itself
	if OPT.TOUCH == "1" then
		local function clip() wait(20) h.clip() task.wait(0.05) wait(6) h.clip() task.wait(0.05) end
		local function still(seconds) for _ = 1, seconds * 4 do wait(0.25) end end
		local function told() for i = #MOCK.streamRemote.sent, 1, -1 do local m = MOCK.streamRemote.sent[i] if m[1] == "clips" then return tostring(m[2]) .. " " .. tostring(m[3]) end end return "nothing" end
		me:SetAttribute("StreamClips", "nada") me:SetAttribute("StreamFotos", true)
		clip() check(not win.Visible, "it does not ask at once") still(1.25) check(win.Visible and win.Permiso.Visible and #asked == 4, "standing still, the first clip asks: " .. win.Permiso.Pregunta.Text)
		h.saver:pick("solo") check(#asked == 5 and asked[5].kind == "share" and told() == "solo true", "yes: the phone's window, and the server hears " .. told())
		me:SetAttribute("StreamClips", "solo") asked[5].yes() still(1)
		clip() check(#asked == 5, "it does not come at once") still(1.25) check(#asked == 6 and asked[6].kind == "share" and not win.Visible and gui.StreamHUD:GetAttribute("Guardando") == true, "standing still, the phone's window comes by itself")
		asked[6].yes() still(0.5) check(h.clips[1].saved == true and gui.StreamHUD:GetAttribute("Guardando") == nil, "saved with one tap")
		me:SetAttribute("StreamEnMision", true) clip() still(3) check(#asked == 6, "not during a mission") me:SetAttribute("StreamEnMision", nil) still(1.25) check(#asked == 7, "but after it") asked[7].no()
		h.list.Visible = true clip() still(3) check(#asked == 7, "not over a window") h.list.Visible = false still(1.25) check(#asked == 8, "but when that is closed") asked[8].no()
		local sw = h.list.AutoGuardar
		check(sw.Visible and sw.Look.TextFits and sw.AbsolutePosition.X + sw.AbsoluteSize.X <= h.list.Cerrar.AbsolutePosition.X + 1, "the switch: " .. tostring(sw.AbsoluteSize))
		h.saver:pick("yo") me:SetAttribute("StreamClips", "yo") clip() still(3) check(#asked == 8 and told() == "yo true", "switched off, and the server hears " .. told())
	end
	while #h.clips > 1 do table.remove(h.clips) end
	if h.card.Visible then h.close() end
	-- the big CLIP next to the gas, with everything it can look like
	local b = h.big
	b:place(Vector3.new(640, 62, 68), false)
	local look = b.look
	check(gui.StreamHUDClip.Enabled and look.AbsoluteSize == Vector2.new(68, 68) and look.AbsolutePosition.X == 640 and b.button.AbsoluteSize.X >= 90, "the big CLIP: " .. tostring(look.AbsoluteSize) .. ", a thumb has " .. tostring(b.button.AbsoluteSize))
	World.clock += 20 -- (after a clip it rests for a while)
	b:hot() check(b.word.Text == "¡CLIP!" and b.beating, "it beats") task.wait(0.25) check(b.scale.Scale > 1 and b.wave.AbsoluteSize.X > 70, string.format("bigger: %.2f, the wave %.0f", b.scale.Scale, b.wave.AbsoluteSize.X))
	b:show("graba", 21) check(b.rec.Visible and not b.ready.Visible and not b.beating and b.scale.Scale == 1, "it records")
	b:show("carrera", 9) check(b.race.Visible and not b.rec.Visible, "a race") b:show("hecho") check(b.done.Visible and not b.race.Visible, "done")
	b:place(Vector3.new(640, 62, 68), true) check(not gui.StreamHUDClip.Enabled and b.there, "the photo finish takes it away") b:place(nil) check(not b.there, "not driving")
	-- the letters as Roblox measures them: nothing has to shrink much to fit
	local text, small = game:GetService("TextService"), {}
	local n = 0
	for _, root in { win, gui.StreamHUDClip, h.card } do
		for _, l in root:GetDescendants() do
			if l:IsA("TextLabel") and l.Text ~= "" and not l:IsDescendantOf(b.rec) then
				local most = l:FindFirstChildOfClass("UITextSizeConstraint")
				local size, room = most and most.MaxTextSize or l.TextSize, l.AbsoluteSize / (root == win and h.saver.scale.Scale or root == h.card and h.panel:FindFirstChildOfClass("UIScale").Scale or 1)
				local pad = l:FindFirstChildOfClass("UIPadding")
				if pad then room -= Vector2.new(pad.PaddingLeft.Offset + pad.PaddingRight.Offset, 0) end
				n += 1
				while size > 5 do
					local got = text:GetTextSize(l.Text, size, l.Font, Vector2.new(l.TextWrapped and room.X + 0.5 or 10000, 10000))
					if got.X <= room.X + 1 and got.Y <= room.Y + 2 then break end
					size -= 0.5
				end
				local wanted = most and most.MaxTextSize or l.TextSize
				if size < wanted * 0.85 then table.insert(small, string.format("%s %.1f of %d in %.0f x %.0f", l.Text, size, wanted, room.X, room.Y)) end
			end
		end
	end
	check(#small == 0, n .. " texts of the clips fit" .. (#small > 0 and ", not: " .. table.concat(small, " | ") or ""))
	-- by itself at a hype spot, stopped by the time limit, and it goes away on its own
	wait(100) MOCK.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "arrancones" }) task.wait(0.05) -- (the last one is long ago)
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
