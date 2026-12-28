--[[
  DE CERO A STREAMER - What the little games are drawn with (client). The screen of every game is 736 x 412, x and y are the
  middle of a thing.
  A game is a module { how = "one line", new = function(g) ... end }. `g` is the screen: g.canvas, g.W, g.H, g:pop(text, x, y,
  color), g:cheer(kind, n) (the chat says something), g:beep(pitch). `new` returns the running game:
    update(dt) -> true when it is over      press(x, y)  move(x, y)  release()  key(name, down)       score, won, right (text at the top)
]]
local Kit = {}
Kit.W, Kit.H = 736, 412
local rgb = Color3.fromRGB
Kit.WHITE, Kit.GOLD, Kit.RED, Kit.GREEN = Color3.new(1, 1, 1), rgb(255, 200, 50), rgb(236, 64, 60), rgb(70, 214, 120)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
Kit.make = make
local MIDDLE = Vector2.new(0.5, 0.5)
function Kit.box(parent, name, x, y, w, h, color, round, z)
	local f = make("Frame", { Name = name, AnchorPoint = MIDDLE, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1 }, parent)
	if round then make("UICorner", { CornerRadius = UDim.new(0, round) }, f) end
	return f
end
function Kit.text(parent, name, t, x, y, w, h, size, color, z)
	return make("TextLabel", { Name = name, AnchorPoint = MIDDLE, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = t,
		Font = Enum.Font.GothamBlack, TextSize = size, TextColor3 = color or Kit.WHITE, ZIndex = z or 5 }, parent)
end
-- a picture letter. (Letters are never drawn bigger than 100, so a bigger one is scaled up)
function Kit.icon(parent, name, t, x, y, size, z)
	local l = Kit.text(parent, name, t, x, y, math.min(size, 90) * 1.35, math.min(size, 90) * 1.35, math.min(size, 90), Kit.WHITE, z)
	if size > 90 then make("UIScale", { Scale = size / 90 }, l) end
	return l
end
function Kit.at(o, x, y) o.Position = UDim2.fromOffset(x, y) end

-- a vehicle from above, driving to the right. kind: "troca" (the player's), "carro", "van", "taxi"
function Kit.car(parent, name, color, kind, z)
	local w, h = kind == "van" and 116 or (kind == "troca" and 108 or 92), kind == "van" and 50 or 46
	local dark, glass = color:Lerp(Color3.new(), 0.28), rgb(24, 32, 44)
	local m = make("Frame", { Name = name, AnchorPoint = MIDDLE, Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, ZIndex = z }, parent)
	for _, dx in ipairs({ 0.2, 0.8 }) do for _, dy in ipairs({ 1, h - 1 }) do Kit.box(m, "Llanta", w * dx, dy, 20, 8, rgb(16, 16, 18), 3, z) end end
	Kit.box(m, "Cuerpo", w / 2, h / 2, w, h - 4, color, 12, z)
	if kind == "troca" then
		Kit.box(m, "Caja", w * 0.25, h / 2, w * 0.4, h - 14, dark, 4, z)
		Kit.box(m, "Fondo", w * 0.25, h / 2, w * 0.36, h - 20, rgb(40, 40, 46), 3, z)
		Kit.box(m, "Cabina", w * 0.59, h / 2, w * 0.27, h - 10, color:Lerp(Kit.WHITE, 0.14), 6, z)
		Kit.box(m, "Vidrio", w * 0.71, h / 2, w * 0.07, h - 14, glass, 3, z)
	else
		Kit.box(m, "Techo", w * 0.45, h / 2, w * (kind == "van" and 0.62 or 0.4), h - 14, color:Lerp(Kit.WHITE, 0.16), 6, z)
		Kit.box(m, "Vidrio", w * (kind == "van" and 0.82 or 0.7), h / 2, w * 0.09, h - 14, glass, 3, z)
		if kind ~= "van" then Kit.box(m, "Medallon", w * 0.21, h / 2, w * 0.07, h - 14, glass, 3, z) end
		if kind == "taxi" then Kit.text(m, "Taxi", "TAXI", w * 0.45, h / 2, 40, 16, 12, rgb(20, 20, 20), z) end
	end
	for _, dy in ipairs({ 10, h - 10 }) do
		Kit.box(m, "Faro", w - 3, dy, 5, 9, rgb(255, 246, 200), 2, z)
		Kit.box(m, "Calavera", 3, dy, 5, 9, rgb(236, 40, 40), 2, z)
	end
	return m, w, h
end

-- hearts at the top right: 3 lives
function Kit.lives(n) return string.rep("❤️", math.max(n, 0)) end
return Kit
