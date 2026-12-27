--[[
  DE CERO A STREAMER - Options: the window CONTROLES (client, phones). Every player picks how to drive.

    local o = Options.new(playerGui, { tilt = true, change = f(choice, text), feel = f(kind) })
    o:toggle()  o:close()  o:fit(width, height)
    o:load(text)                what the server kept from the last visit (no `change` call when nothing differs)
    Options.write(choice)       "direccion=boton;lado=izquierda;..."        Options.read(text)  only known values pass

  A change is applied while the window is open: the steering and the pedals next to it move, and can be tried.
]]

local CollectionService = game:GetService("CollectionService")
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Parent.Icons)

local Options = {}
Options.__index = Options

-- the rows of the window, in this order. What a new player gets is in NORMAL
local ROWS = {
	{ key = "direccion", title = "DIRECCIÓN", { "boton", "BOTÓN" }, { "inclinar", "INCLINAR" } },
	{ key = "sensibilidad", title = "SENSIBILIDAD", { "suave", "SUAVE" }, { "normal", "NORMAL" }, { "rapida", "RÁPIDA" } },
	{ key = "tamano", title = "TAMAÑO", { "chico", "CHICO" }, { "normal", "NORMAL" }, { "grande", "GRANDE" } },
	{ key = "lado", title = "LADO DEL BOTÓN", { "izquierda", "IZQUIERDA" }, { "derecha", "DERECHA" } },
	{ key = "vibracion", title = "VIBRACIÓN", { "si", "SÍ" }, { "no", "NO" } },
}
local NORMAL = { direccion = "boton", sensibilidad = "normal", tamano = "normal", lado = "izquierda", vibracion = "si" }
local HELP = {
	boton = "Desliza el pulgar de lado a lado. Toca una flecha para girar a fondo.",
	inclinar = "Gira el celular como un volante. El chat queda más grande.",
	derecha = "Con los pedales a la izquierda, el chat queda más chico.",
}
local W, LABEL, ROW = 480, 142, 38 -- the window is 110 high plus its rows

function Options.write(choice)
	local out = {}
	for i, r in ipairs(ROWS) do out[i] = r.key .. "=" .. (choice[r.key] or NORMAL[r.key]) end
	return table.concat(out, ";")
end
function Options.read(text)
	local choice = table.clone(NORMAL)
	if type(text) ~= "string" then return choice end
	for k, v in string.gmatch(text, "(%w+)=(%w+)") do
		for _, r in ipairs(ROWS) do
			if r.key == k then for _, o in ipairs(r) do if o[1] == v then choice[k] = v end end end
		end
	end
	return choice
end

function Options.new(playerGui, actions)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ControlesOpciones"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 29 -- above the driving screen and the MENÚ button
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	-- (a phone that cannot feel how it is held has nothing to choose in the first row, so it is left out)
	local rows = {}
	for _, r in ipairs(ROWS) do
		local shown = {}
		for _, o in ipairs(r) do if o[1] ~= "inclinar" or actions.tilt then table.insert(shown, o) end end
		if #shown > 1 then table.insert(rows, { row = r, shown = shown }) end
	end
	local H = 110 + #rows * ROW
	local self = setmetatable({ choice = table.clone(NORMAL), actions = actions, buttons = {}, H = H }, Options)
	local f = Ui.frame(gui, "Opciones", Ui.WHITE, 0.04)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromOffset(W, H)
	f.Visible = false
	f.Active = true
	Ui.corner(f, 16)
	Ui.fade(f, 90, Color3.fromRGB(42, 46, 57), Color3.fromRGB(18, 20, 26), Color3.fromRGB(13, 15, 19))
	Ui.fade(Ui.stroke(f, Ui.WHITE, 0.4, 1.5), 90, 0, 0.7)
	CollectionService:AddTag(f, "SobreManejo") -- (Controls leaves the fingers on it alone)
	self.frame = f
	self.scale = Instance.new("UIScale")
	self.scale.Parent = f

	Icons.new(f, "gear", 22, Ui.YELLOW, Color3.fromRGB(38, 42, 52)).Position = UDim2.fromOffset(28, 23)
	local title = Ui.label(f, "CONTROLES", Enum.Font.GothamBlack, UDim2.fromOffset(47, 8), UDim2.fromOffset(200, 30), 20)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local function button(name, x, y, w, h, action)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Text = ""
		b.AutoButtonColor = false
		b.BackgroundTransparency = 1
		b.BorderSizePixel = 0
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		b.Activated:Connect(function() if actions.feel then actions.feel("tap") end action() end)
		b.Parent = f
		return b
	end

	-- the X reaches past the corner, so a thumb finds it
	local close = button("Cerrar", W - 54, -10, 62, 58, function() self:close() end)
	local disc = Ui.frame(close, "Look", Color3.fromRGB(74, 78, 92), 0)
	disc.AnchorPoint, disc.Position, disc.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.55), UDim2.fromOffset(34, 34)
	Ui.corner(disc, 17)
	Icons.new(disc, "close", 15, Ui.WHITE)

	local y = 45
	for _, item in ipairs(rows) do
		local r, shown = item.row, item.shown
		local label = Ui.label(f, r.title, Enum.Font.GothamBold, UDim2.fromOffset(18, y), UDim2.fromOffset(LABEL - 8, ROW - 4), 13)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTransparency = 0.15
		local track = Ui.frame(f, "Fondo", Ui.INK, 0.35)
		track.Position, track.Size = UDim2.fromOffset(18 + LABEL, y), UDim2.fromOffset(W - LABEL - 36, ROW - 4)
		Ui.corner(track, 10)
		Ui.stroke(track, Ui.WHITE, 0.86, 1)
		local set = {}
		local wide = (W - LABEL - 36) / #shown
		for i, o in ipairs(shown) do
			-- the touch area fills the row, the drawn button sits inside it
			local b = button(r.key .. "_" .. o[1], 18 + LABEL + (i - 1) * wide, y - 2, wide, ROW, function() self:pick(r.key, o[1]) end)
			local look = Ui.frame(b, "Look", Ui.WHITE, 1)
			look.Position, look.Size = UDim2.fromOffset(3, 5), UDim2.new(1, -6, 1, -10)
			Ui.corner(look, 8)
			Ui.fade(look, 90, Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 180, 20))
			local text = Ui.label(b, o[2], Enum.Font.GothamBlack, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 14)
			set[o[1]] = { button = b, look = look, text = text }
		end
		self.buttons[r.key] = set
		y += ROW
	end

	self.help = Ui.label(f, "", Enum.Font.GothamBold, UDim2.fromOffset(18, y), UDim2.fromOffset(W - 36, 15), 12)
	self.help.TextTransparency = 0.25
	self.help.TextXAlignment = Enum.TextXAlignment.Left

	local function wide(name, text, x, w, a, b, ink, action)
		local o = button(name, x, H - 46, w, 44, action)
		local look = Ui.frame(o, "Look", Ui.WHITE, 0)
		look.Position, look.Size = UDim2.fromOffset(0, 1), UDim2.new(1, 0, 1, -8)
		Ui.corner(look, 10)
		Ui.fade(look, 90, a, b)
		Ui.label(look, text, Enum.Font.GothamBlack, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), 15).TextColor3 = ink
	end
	wide("Normal", "RESTABLECER", 18, 150, Color3.fromRGB(70, 75, 90), Color3.fromRGB(44, 48, 58), Ui.WHITE, function() self:load(Options.write(NORMAL), true) end)
	wide("Listo", "LISTO", W - 18 - 170, 170, Color3.fromRGB(60, 215, 125), Color3.fromRGB(24, 150, 80), Ui.WHITE, function() self:close() end)
	self:draw()
	return self
end

function Options:draw()
	for _, r in ipairs(ROWS) do
		for value, b in pairs(self.buttons[r.key] or {}) do
			local on = self.choice[r.key] == value
			b.look.BackgroundTransparency = on and 0 or 1
			b.text.TextColor3 = on and Ui.INK or Ui.WHITE
			b.text.TextTransparency = on and 0 or 0.3
		end
	end
	self.help.Text = HELP[self.choice.lado] or HELP[self.choice.direccion] or ""
end
function Options:pick(key, value)
	if self.choice[key] == value then return end
	self.choice[key] = value
	self:draw()
	self.actions.change(self.choice, Options.write(self.choice))
end
-- `tell` = this is the player's own choice, so it has to be kept
function Options:load(text, tell)
	local before = Options.write(self.choice)
	self.choice = Options.read(text)
	if not self.actions.tilt and self.choice.direccion == "inclinar" then self.choice.direccion = NORMAL.direccion end
	self:draw()
	local now = Options.write(self.choice)
	if now ~= before then self.actions.change(self.choice, tell and now or nil) end
end
function Options:toggle() self.frame.Visible = not self.frame.Visible end
function Options:close() self.frame.Visible = false end
-- (clear of the bar that iPhones draw along the bottom edge)
function Options:fit(width, height)
	self.scale.Scale = math.clamp(math.min((width - 12) / W, (height - 28) / self.H), 0.5, 1.3)
	self.frame.Position = UDim2.new(0.5, 0, 0, math.floor((height - 18) / 2))
end

return Options
