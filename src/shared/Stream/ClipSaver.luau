--[[
  DE CERO A STREAMER - ClipSaver: how a clip gets from the game onto the player's phone (client; StreamHUDv2 uses it)

  Roblox lets no game write into the photos of a phone. What GUARDAR called until version 202 (PromptSaveCapturesToGallery) saves
  the clip in Roblox's own gallery, inside the game's menu: it said "saved" and nobody found it on the phone. There are two ways out:
      phone     the phone's own window for sharing (PromptShareCapture): one picks "Guardar video" there. One tap, but not every
                phone offers it, and not every account may share
      gallery   Roblox's gallery, and from there with its save button to the photos (this is how Roblox's help explains it):
                https://en.help.roblox.com/hc/en-us/articles/203314190
  The phone's window covers ours. So ours comes first and says what to tap there ("Guardar video"), and two seconds later the phone's
  opens. Nothing tells a game whether the video really is in the photos, so the player is asked when it closes: "¿Ya está en tus
  fotos?". SÍ = that way works here, from then on GUARDAR opens only the phone's window. NO = the other way, step by step, and from
  then on that one right away. Whoever saves the same clip twice gets the question again.

    local saver = ClipSaver.new(playerGui, { capture = CaptureService, saved = f(clip), gone = f(clip), closed = f() })
    saver:save(clip, launch)     clip.capture = what StartVideoCaptureAsync gave; launch = text for who comes with the link
    saver:close()   saver:isOpen()   saver:fit(width, height)
  saved: the clip is on the phone, as far as anybody knows. gone: neither way knows this clip any more.
]]
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Parent.Vehicle.Ui)
local Icons = require(script.Parent.Parent.Icons)

local ClipSaver = {}
ClipSaver.__index = ClipSaver

local W, H = 470, 286
local BLACK, BOLD = Enum.Font.GothamBlack, Enum.Font.GothamBold
local GREY = Color3.fromRGB(74, 78, 92)
local AT_ONCE = 0.7 -- a "no" that comes back faster than this was no finger: this account or this phone cannot share
local READ = 2.2 -- seconds to read what to tap, before the phone's window covers it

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
	local self = setmetatable({ on = on, way = nil, turn = 0 }, ClipSaver)
	local computer = not UserInputService.TouchEnabled -- (there Roblox's documentation promises a download instead)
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
	local function button(parent, name, x, y, w, h, color, icon, action)
		local b = Instance.new("TextButton")
		b.Name, b.Text, b.AutoButtonColor, b.BackgroundTransparency, b.BorderSizePixel = name, "", false, 1, 0
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		b.Parent = parent
		local look = Ui.frame(b, "Look", color, 0)
		look.AnchorPoint, look.Position, look.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -4, 1, -8)
		Ui.corner(look, 11)
		Ui.fade(look, 90, Ui.WHITE, Color3.fromRGB(190, 190, 196))
		if icon then Icons.new(look, icon, 17, Ui.WHITE).Position = UDim2.new(0, 24, 0.5, 0) end
		local l = label(look, "Texto", "", icon and 42 or 8, 4, w - (icon and 54 or 20), h - 16, 17, BLACK)
		b.Activated:Connect(action)
		return b, l
	end
	-- the X reaches past the corner, so a thumb finds it
	local close = button(f, "Cerrar", W - 54, -10, 62, 60, GREY, nil, function() self:close() end)
	close.Look.Size, close.Look.Position = UDim2.fromOffset(34, 34), UDim2.fromScale(0.5, 0.55)
	close.Look:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 17)
	Icons.new(close.Look, "close", 15, Ui.WHITE)

	---------------------------------------------------------------- with the phone's own window
	local phone = Ui.frame(f, "Telefono", Ui.INK, 1)
	phone.Size = UDim2.fromScale(1, 1)
	self.phone = phone
	label(phone, "Busca", computer and "En la ventana que se abre, guarda el video." or "En la ventana de tu teléfono toca:", 22, computer and 82 or 50, W - 44, 20, 16, BOLD)
	-- (as it looks there. Who taps it here means the same: it opens the phone's window, also once more)
	local row = Instance.new("TextButton")
	row.Name, row.Text, row.AutoButtonColor, row.BorderSizePixel, row.Visible = "Renglon", "", false, 0, not computer
	row.BackgroundColor3 = Color3.fromRGB(240, 241, 245)
	row.Position, row.Size = UDim2.fromOffset((W - 250) / 2, 76), UDim2.fromOffset(250, 42)
	row.Parent = phone
	Ui.corner(row, 11)
	local words = label(row, "Texto", spanish("SystemLocaleId") and "Guardar video" or "Save Video", 16, 9, 180, 24, 18, BOLD, true)
	words.TextColor3 = Color3.fromRGB(20, 20, 24)
	Icons.new(row, "save", 21, Color3.fromRGB(20, 20, 24), Color3.fromRGB(240, 241, 245)).Position = UDim2.new(1, -25, 0.5, 0)
	row.Activated:Connect(function() self:open() end)
	label(phone, "Ayuda", computer and "¿No se abrió nada? Toca NO, DE OTRA FORMA." or "¿No lo ves? Sube la lista con el dedo.\nSi pide permiso para tus fotos, di que sí.", 22, 124, W - 44, 34, 14, BOLD).TextTransparency = 0.25
	self.ask = { says = label(phone, "Pregunta", "", 22, 170, W - 44, 30, 21, BLACK), text = computer and "¿Ya tienes el video?" or "¿Ya está en tus fotos?" }
	local yes, yesText = button(phone, "Si", 16, 210, 216, 62, Color3.fromRGB(34, 176, 98), "check", function() self:yes() end)
	yesText.Text = "SÍ, YA QUEDÓ"
	local no, noText = button(phone, "No", 238, 210, 216, 62, GREY, nil, function() self:gallery() end)
	noText.Text = "NO, DE OTRA FORMA"
	self.ask.yes, self.ask.no = yes, no

	---------------------------------------------------------------- through Roblox's gallery
	local roblox = Ui.frame(f, "Roblox", Ui.INK, 1)
	roblox.Size, roblox.Visible = UDim2.fromScale(1, 1), false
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
	self.names = { [phone] = computer and "GUARDAR EN TU COMPU" or "GUARDAR EN TU TELÉFONO", [roblox] = "DESDE LA GALERÍA DE ROBLOX" }
	local _, done = button(roblox, "Listo", 16, 210, 216, 62, Color3.fromRGB(34, 176, 98), "check", function() self:yes() end)
	done.Text = "LISTO"
	local _, back = button(roblox, "Volver", 238, 210, 216, 62, GREY, nil, function() self:share() end)
	back.Text = "LA OTRA FORMA"

	g.Parent = playerGui
	return self
end

function ClipSaver:isOpen() return self.frame.Visible end
function ClipSaver:fit(width, height)
	self.scale.Scale = math.clamp(math.min((width - 16) / W, (height - 34) / H), 0.5, 1.2)
	self.frame.Position = UDim2.new(0.5, 0, 0, math.floor((height - 16) / 2)) -- (clear of the bar iPhones draw along the bottom edge)
end
function ClipSaver:show(page)
	self.title.Text = self.names[page]
	self.phone.Visible, self.roblox.Visible = page == self.phone, page == self.roblox
	self.frame.Visible = true
end
function ClipSaver:close()
	self.turn += 1 -- (what Roblox still answers is for nobody)
	local was = self.frame.Visible
	self.frame.Visible, self.clip = false, nil
	if was and self.on.closed then self.on.closed() end
end

function ClipSaver:save(clip, launch)
	-- (the same clip once more: it did not get there. The question comes back, and with it the other way)
	if clip.tried and self.way == "phone" then self.way = nil end
	clip.tried = true
	self.clip, self.launch, self.tried = clip, launch, {}
	if self.way == "gallery" then self:gallery() else self:share() end
end
-- the player says it is there
function ClipSaver:yes()
	local clip = self.clip
	self.way = self.roblox.Visible and "gallery" or "phone"
	self:close()
	if clip then self.on.saved(clip) end
end

-- neither way knows it: Roblox has thrown it away
function ClipSaver:failed(way)
	self.tried[way] = true
	local clip = self.clip
	if self.tried.phone and self.tried.gallery then
		self:close()
		if clip then self.on.gone(clip) end
	elseif way == "phone" then self:gallery() else self:share() end
end

-- the question comes when the phone's window has been there
function ClipSaver:question(on)
	self.ask.says.Text = on and self.ask.text or "Se abre en un momento…"
	self.ask.yes.Visible, self.ask.no.Visible = on, on
end
function ClipSaver:share()
	if not self.clip then return end
	self.turn += 1
	if self.way == "phone" then return self:open() end
	self:question(false)
	self:show(self.phone)
	local turn = self.turn
	task.delay(READ, function() if turn == self.turn then self:open() end end)
end
function ClipSaver:open()
	local clip = self.clip
	if not clip then return end
	self.turn += 1
	local turn, from = self.turn, os.clock()
	self:question(true)
	local ok = pcall(function()
		self.on.capture:PromptShareCapture(Content.fromObject(clip.capture), self.launch or "", function()
			-- (it works here, the player said so before: nobody has to be asked again)
			if turn == self.turn and not self.frame.Visible then
				self.clip = nil
				self.on.saved(clip)
			end
		end, function()
			if turn ~= self.turn then return end
			if os.clock() - from < AT_ONCE then self:failed("phone")
			elseif not self.frame.Visible then
				self.clip = nil
				self.on.closed()
			end
		end)
	end)
	if not ok and turn == self.turn then self:failed("phone") end
end

function ClipSaver:gallery()
	local clip = self.clip
	if not clip then return end
	self.way = "gallery"
	self.turn += 1
	local turn = self.turn
	for i, n in ipairs(self.steps) do n.BackgroundColor3, n.Texto.Text = GREY, tostring(i) end
	self:show(self.roblox)
	local ok = pcall(function()
		self.on.capture:PromptSaveCapturesToGallery({ clip.capture }, function(results)
			local yes = false
			for _, v in pairs(type(results) == "table" and results or {}) do yes = yes or v == true end
			if yes and turn == self.turn then
				self.steps[1].BackgroundColor3, self.steps[1].Texto.Text = Color3.fromRGB(34, 176, 98), "✓"
			end
		end)
	end)
	if not ok and turn == self.turn then self:failed("gallery") end
end

return ClipSaver
