--[[
  DE CERO A STREAMER - ClipSaver: how a clip gets from the game onto the player's phone (client; StreamHUDv2 uses it)

  Roblox lets no game write into the photos of a phone, not even when the player says yes: the only permission it knows
  (PromptCaptureGalleryPermissionAsync) is for Roblox's own gallery, and a script cannot reach the file of a recording either
  (VideoCapture.FilePath). The shortest way is the phone's own window for sharing (PromptShareCapture): "Guardar video" in it puts the
  clip into the photos. On Eze's iPhone that works (2027-01-01), with exactly the call COMPARTIR makes. So:
      GUARDAR        opens that window at the tap, with the same call. It never goes to Roblox's gallery by itself: until version 203 it
                     did when Roblox answered "no" within a moment, and for the whole visit after one tap on NO, DE OTRA FORMA
      AUTO-GUARDAR   whoever says yes once (page Permiso, or the switch in 🎬) gets the window by itself after every clip, as soon as one
                     stands still and nothing else is going on: one tap per clip
      the other way  Roblox's gallery, and from there with its save button to the photos (https://en.help.roblox.com/hc/en-us/articles/203314190):
                     for phones whose window has no such line. Only when the player asks for it, or when Roblox refuses to open the
                     window at all (an error)
  Nothing tells a game whether the video really is in the photos. So the first time the player is asked when the phone's window has been
  there ("¿Ya está en tus fotos?"), and once more when somebody saves the same clip again.

    local saver = ClipSaver.new(playerGui, { capture = CaptureService, opens = f(), closed = f(), saved = f(clip), gone = f(clip), missed = f(), choose = f(how, sure) })
    saver:window(clip, launch, yes, no)  only the phone's window (COMPARTIR). -> false: Roblox refuses
    saver:save(clip, launch)             GUARDAR. clip.capture = what StartVideoCaptureAsync gave; launch = text for who comes with the link
    saver:ready(clip, launch)            a new clip (clip.at = since when): once it is quiet the window opens by itself, or the question
                                         whether it may. saver:skip(clip) = not for this one
    saver:tick(dt, need, going)          now and then. need = seconds it has to be quiet, nil = not now (somebody races, plays, reads...);
                                         going = somebody is driving
    saver:pick(how)                      the player's choice. saver.how = "nada" (never asked), "yo" (only with GUARDAR), "solo" (by itself),
                                         nil = not known yet (then nobody is asked). saver:auto() = it comes by itself here
    saver:close()   saver:isOpen()   saver:fit(width, height)       saver.sure = it has worked on this phone     saver.word = "Guardar video"
  opens: the phone's window is there now. closed: as far as Roblox says it is gone again. saved: the clip is on the phone, as far as anybody
  knows. gone: neither way knows this clip any more. missed: it should have come by itself and maybe did not. choose: to be remembered for
  the next visits. The attribute Nota of the gui says what became of the last window, for the line with the numbers (`vehicle client`).
]]
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Parent.Vehicle.Ui)
local Icons = require(script.Parent.Parent.Icons)

local ClipSaver = {}
ClipSaver.__index = ClipSaver

local W, H = 470, 286
local BLACK, BOLD = Enum.Font.GothamBlack, Enum.Font.GothamBold
local GREY, GREEN = Color3.fromRGB(74, 78, 92), Color3.fromRGB(34, 176, 98)
local FRESH = 90 -- seconds: an older clip does not open anything by itself any more, it waits in 🎬
local ASK = 2    -- how often a visit asks for AUTO-GUARDAR when nobody answers
local STOP = 2   -- so many times in a row Roblox refuses to open the window: then it does not come by itself any more
local FAST = 0.7 -- seconds: no finger says no that quickly

-- what the two windows that are not ours call things, in the language of the phone and of Roblox
local function spanish(what)
	local ok, id = pcall(function() return game:GetService("LocalizationService")[what] end)
	return not ok or type(id) ~= "string" or id == "" or string.sub(string.lower(id), 1, 2) == "es"
end

local function label(parent, name, text, x, y, w, h, size, font, left)
	local l = Ui.label(parent, text, font or BOLD, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), size)
	l.Name, l.TextWrapped = name, true
	if left then l.TextXAlignment = Enum.TextXAlignment.Left end
	return l
end

function ClipSaver.new(playerGui, on)
	local computer = not UserInputService.TouchEnabled -- (there Roblox's documentation promises a download instead)
	local self = setmetatable({ on = on, turn = 0, how = nil, sure = false, calm = 0, asked = 0, refused = 0, computer = computer }, ClipSaver)
	self.word = spanish("SystemLocaleId") and "Guardar video" or "Save Video"
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.DisplayOrder = "StreamHUDGuardar", false, 30 -- (over MIS CLIPS)
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	self.gui = g
	local f = Ui.frame(g, "GuardarClip", Ui.WHITE, 0.02)
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(W, H)
	f.Visible, f.Active = false, true
	Ui.corner(f, 16)
	Ui.fade(f, 90, Color3.fromRGB(42, 46, 57), Color3.fromRGB(18, 20, 26), Color3.fromRGB(13, 15, 19))
	Ui.fade(Ui.stroke(f, Ui.WHITE, 0.4, 1.5), 90, 0, 0.7)
	CollectionService:AddTag(f, "SobreManejo") -- (fingers on it do not drive)
	self.frame = f
	self.scale = Instance.new("UIScale")
	self.scale.Parent = f

	Icons.new(f, "save", 22, Ui.YELLOW).Position = UDim2.fromOffset(30, 25)
	self.title = label(f, "Titulo", "", 50, 11, W - 110, 28, 19, BLACK, true)
	local function button(parent, name, x, y, w, h, color, icon, text, action)
		local b = Instance.new("TextButton")
		b.Name, b.Text, b.AutoButtonColor, b.BackgroundTransparency, b.BorderSizePixel = name, "", false, 1, 0
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		b.Parent = parent
		local look = Ui.frame(b, "Look", color, 0)
		look.AnchorPoint, look.Position, look.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -4, 1, -8)
		Ui.corner(look, 11)
		Ui.fade(look, 90, Ui.WHITE, Color3.fromRGB(190, 190, 196))
		if icon then Icons.new(look, icon, 17, Ui.WHITE).Position = UDim2.new(0, 24, 0.5, 0) end
		label(look, "Texto", text, icon and 42 or 8, 4, w - (icon and 54 or 20), h - 16, 17, BLACK)
		b.Activated:Connect(action)
		return b
	end
	-- two big ones along the bottom of a page: yes, and the other one
	local function two(page, yes, yesText, yesAction, no, noText, noAction)
		button(page, yes, 16, 210, 216, 62, GREEN, "check", yesText, yesAction)
		button(page, no, 238, 210, 216, 62, GREY, nil, noText, noAction)
	end
	-- what to tap in the phone's window, as it looks there. Who taps it here means the same
	local function line(page, y, action)
		local row = Instance.new("TextButton")
		row.Name, row.Text, row.AutoButtonColor, row.BorderSizePixel, row.Visible = "Renglon", "", false, 0, not computer
		row.BackgroundColor3 = Color3.fromRGB(240, 241, 245)
		row.Position, row.Size = UDim2.fromOffset((W - 250) / 2, y), UDim2.fromOffset(250, 42)
		row.Parent = page
		Ui.corner(row, 11)
		label(row, "Texto", self.word, 16, 9, 180, 24, 18, BOLD, true).TextColor3 = Color3.fromRGB(20, 20, 24)
		Icons.new(row, "save", 21, Color3.fromRGB(20, 20, 24), Color3.fromRGB(240, 241, 245)).Position = UDim2.new(1, -25, 0.5, 0)
		row.Activated:Connect(action)
	end
	local function page(name)
		local p = Ui.frame(f, name, Ui.INK, 1)
		p.Size, p.Visible = UDim2.fromScale(1, 1), false
		return p
	end
	-- the X reaches past the corner, so a thumb finds it
	local close = button(f, "Cerrar", W - 54, -10, 62, 60, GREY, nil, "", function()
		if self.permit.Visible then self:pick("yo") end -- (asked once is enough; the switch stays in 🎬)
		self:close()
	end)
	close.Look.Size, close.Look.Position = UDim2.fromOffset(34, 34), UDim2.fromScale(0.5, 0.55)
	close.Look:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 17)
	Icons.new(close.Look, "close", 15, Ui.WHITE)

	---------------------------------------------------------------- may it open by itself with every clip?
	local permit = page("Permiso")
	self.permit = permit
	label(permit, "Pregunta", "¿Guardamos todos tus clips?", 22, 44, W - 44, 30, 21, BLACK)
	label(permit, "Busca", "Al terminar cada clip se abre la ventana\nde tu teléfono. Tú solo tocas:", 22, 76, W - 44, 40, 16, BOLD)
	line(permit, 120, function() self:pick("solo") end)
	label(permit, "Ayuda", "Nunca se abre mientras manejas. Lo cambias en 🎬.", 22, 170, W - 44, 32, 14, BOLD).TextTransparency = 0.25
	two(permit, "Solo", "SÍ, CADA CLIP", function() self:pick("solo") end, "Yo", "NO, YO DECIDO", function() self:pick("yo") end)

	---------------------------------------------------------------- with the phone's own window
	local phone = page("Telefono")
	self.phone = phone
	label(phone, "Busca", computer and "En la ventana que se abre, guarda el video." or "En la ventana de tu teléfono toca:", 22, computer and 82 or 50, W - 44, 20, 16, BOLD)
	line(phone, 76, function() self:open() end) -- (closed by mistake: once more)
	label(phone, "Ayuda", computer and "¿No se abrió nada? Toca NO, DE OTRA FORMA." or "¿No lo ves? Sube la lista con el dedo.\nSi pide permiso para tus fotos, di que sí.", 22, 124, W - 44, 34, 14, BOLD).TextTransparency = 0.25
	label(phone, "Pregunta", computer and "¿Ya tienes el video?" or "¿Ya está en tus fotos?", 22, 170, W - 44, 30, 21, BLACK)
	two(phone, "Si", "SÍ, YA QUEDÓ", function() self:yes() end, "No", "NO, DE OTRA FORMA", function() self:gallery() end)

	---------------------------------------------------------------- through Roblox's gallery
	local roblox = page("Roblox")
	self.roblox = roblox
	local tab = spanish("RobloxLocaleId") and "Capturas" or "Captures"
	self.steps = {}
	for i, text in ipairs({ "Di que sí en la ventana de Roblox", "Toca el botón de Roblox, arriba a la izquierda", "Entra a «" .. tab .. "» y toca tu clip", "Toca el botón de guardar: queda en tus fotos" }) do
		local y = 46 + (i - 1) * 35
		local n = Ui.frame(roblox, "Numero" .. i, GREY, 0)
		n.Position, n.Size = UDim2.fromOffset(22, y + 2), UDim2.fromOffset(28, 28)
		Ui.corner(n, 14)
		label(n, "Texto", tostring(i), 0, 4, 28, 20, 16, BLACK)
		label(roblox, "Paso" .. i, text, 60, y, W - 60 - (i == 4 and 62 or 20), 32, 16, BOLD, true)
		self.steps[i] = n
	end
	Icons.new(roblox, "save", 20, Ui.WHITE).Position = UDim2.fromOffset(W - 36, 46 + 3 * 35 + 15)
	label(roblox, "Ayuda", computer and "" or "¿No te deja? En los ajustes de tu teléfono: Roblox > Fotos > Permitir.", 22, 188, W - 44, 17, 13, BOLD).TextTransparency = 0.25
	two(roblox, "Listo", "LISTO", function() self:yes() end, "Volver", "LA OTRA FORMA", function()
		self:show(self.phone)
		self:open()
	end)
	self.names = { [permit] = "TUS CLIPS EN TU TELÉFONO", [phone] = computer and "GUARDAR EN TU COMPU" or "GUARDAR EN TU TELÉFONO", [roblox] = "DESDE LA GALERÍA DE ROBLOX" }

	g.Parent = playerGui
	return self
end

function ClipSaver:isOpen() return self.frame.Visible end
function ClipSaver:auto() return self.how == "solo" and not self.computer and self.refused < STOP end -- the phone's window comes by itself here
function ClipSaver:fit(width, height)
	self.scale.Scale = math.clamp(math.min((width - 16) / W, (height - 34) / H), 0.5, 1.2)
	self.frame.Position = UDim2.new(0.5, 0, 0, math.floor((height - 16) / 2)) -- (clear of the bar iPhones draw along the bottom edge)
end
function ClipSaver:show(page)
	self.title.Text = self.names[page]
	for _, p in ipairs({ self.permit, self.phone, self.roblox }) do p.Visible = p == page end
	self.frame.Visible = true
end
function ClipSaver:close()
	self.turn += 1 -- (what Roblox still answers is for nobody)
	local was = self.frame.Visible
	self.frame.Visible, self.clip, self.byItself = false, nil, nil
	if was and self.on.closed then self.on.closed() end
end

---------------------------------------------------------------------
-- The phone's own window. Only this opens it, so COMPARTIR and GUARDAR cannot differ
---------------------------------------------------------------------
function ClipSaver:window(clip, launch, yes, no)
	return (pcall(function() self.on.capture:PromptShareCapture(Content.fromObject(clip.capture), launch or "", yes, no) end))
end
-- byItself = nobody tapped anything: then nothing of ours shows, and nothing happens when Roblox refuses
function ClipSaver:save(clip, launch, byItself)
	local again = clip.tried -- (the same clip once more: it did not get there. The question comes back, and with it the other way)
	clip.tried = true
	self.clip, self.launch, self.failed, self.kept = clip, launch, {}, false
	if (self.sure and not again) or byItself then self.frame.Visible = false else self:show(self.phone) end
	self:open(byItself)
end
function ClipSaver:open(byItself)
	local clip = self.clip
	if not clip then return end
	self.turn += 1
	local turn, from = self.turn, os.clock()
	local function note(what) self.gui:SetAttribute("Nota", string.format("%s %s %.1f", byItself and "sola" or "toque", what, os.clock() - from)) end
	note("abre")
	self.on.opens()
	local ok = self:window(clip, self.launch, function()
		note("sí")
		-- (with the question on the screen, the player's answer counts and not Roblox's)
		if turn ~= self.turn or self.frame.Visible then return end
		self.clip = nil
		self.on.saved(clip)
	end, function()
		note("no")
		if turn ~= self.turn or self.frame.Visible then return end
		self.clip = nil
		self.on.closed()
		if byItself and os.clock() - from < FAST then self.on.missed() end
	end)
	if ok then self.refused = 0 return end
	self.refused += 1
	note("error")
	if turn ~= self.turn then return end
	if byItself then
		self.clip = nil
		self.on.closed()
		self.on.missed()
	else self:fail("phone") end
end
-- Roblox refuses one of the two ways: the other one. Both: it has thrown this clip away
function ClipSaver:fail(way)
	self.failed[way] = true
	local clip = self.clip
	if self.failed.phone and self.failed.gallery then
		self.refused = 0 -- (it was the clip, not the account)
		self:close()
		if clip then self.on.gone(clip) end
	elseif way == "phone" then self:gallery()
	else
		self:show(self.phone)
		self:open()
	end
end

---------------------------------------------------------------------
-- What the player says
---------------------------------------------------------------------
-- SÍ, YA QUEDÓ, or LISTO after the steps through Roblox's gallery
function ClipSaver:yes()
	local clip, steps = self.clip, self.roblox.Visible
	if clip and not self.kept then self.on.saved(clip) end
	if steps then
		if self.how == "solo" then self:set("yo") end -- (this phone's window has no such line: it need not come by itself)
		return self:close()
	end
	self.sure = true
	self:set(self.how)
	if self.how ~= "nada" or self.computer then return self:close() end
	self.kept = true -- (and the next ones?)
	self:show(self.permit)
end
function ClipSaver:set(how)
	self.how = how
	if not self.computer then self.on.choose(how, self.sure) end -- (what a computer does says nothing about the phone)
end
-- the buttons of the question, and the switch in 🎬
function ClipSaver:pick(how)
	local asked = self.frame.Visible and self.permit.Visible
	local clip, launch = self.clip, self.launch
	self.refused = 0
	self:set(how)
	if not asked then return end
	if how == "solo" and clip and not self.kept then return self:save(clip, launch) end
	self:close()
end

---------------------------------------------------------------------
-- By itself
---------------------------------------------------------------------
function ClipSaver:ready(clip, launch)
	self.next, self.nextLaunch, self.calm = clip, launch, 0
end
function ClipSaver:skip(clip) if self.next == clip then self.next = nil end end
function ClipSaver:tick(dt, need, going)
	-- whoever drives off has no time for the question: it comes back with another clip
	if self.byItself and self.frame.Visible and self.permit.Visible then
		self.away = going and (self.away or 0) + dt or 0
		if self.away >= 1 then self:close() end
		return
	end
	local clip = self.next
	if not clip then return end
	if not (self:auto() or (self.how == "nada" and not self.computer and self.refused < STOP and self.asked < ASK)) or clip.tried or clip.saved or clip.shared or os.clock() - clip.at > FRESH then self.next = nil return end
	self.calm = need and self.calm + dt or 0
	if not need or self.calm < need then return end
	self.next = nil
	if self.how == "solo" then return self:save(clip, self.nextLaunch, true) end
	self.asked += 1
	self.clip, self.launch, self.failed, self.kept, self.byItself, self.away = clip, self.nextLaunch, {}, false, true, 0
	self:show(self.permit)
end

---------------------------------------------------------------------
-- Through Roblox's gallery
---------------------------------------------------------------------
function ClipSaver:gallery()
	local clip = self.clip
	if not clip then return end
	self.turn += 1
	local turn = self.turn
	for i, n in ipairs(self.steps) do n.BackgroundColor3, n.Texto.Text = GREY, tostring(i) end
	self:show(self.roblox)
	local ok = pcall(function()
		self.on.capture:PromptSaveCapturesToGallery({ clip.capture }, function(results)
			local yes = false
			for _, v in pairs(type(results) == "table" and results or {}) do yes = yes or v == true end
			if yes and turn == self.turn then
				self.steps[1].BackgroundColor3, self.steps[1].Texto.Text = GREEN, "✓"
			end
		end)
	end)
	if not ok and turn == self.turn then self:fail("gallery") end
end

return ClipSaver
