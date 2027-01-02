-- A stand-in for a player's screen, so the interface scripts of the game can run on this computer: the objects (with the
-- same rules about which settings exist), where everything lands, time, fingers, and a file for draw.js to turn into a
-- picture. Used by the tests in this folder. Not part of the game.
local fs, serde, luau, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/luau"), require("@lune/roblox")
local UDim2, UDim, Vector2, Vector3, Color3, Enum = roblox.UDim2, roblox.UDim, roblox.Vector2, roblox.Vector3, roblox.Color3, roblox.Enum

local Gui = { clock = 100, errors = {} }

---------------------------------------------------------------------
-- signals
---------------------------------------------------------------------
local function Signal()
	local s = { list = {} }
	function s:Connect(f)
		assert(type(f) == "function", "Connect needs a function")
		table.insert(s.list, f)
		return { Connected = true, Disconnect = function() local i = table.find(s.list, f) if i then table.remove(s.list, i) end end }
	end
	function s:Once(f) local c c = s:Connect(function(...) c.Disconnect() f(...) end) return c end
	function s:Fire(...) for _, f in ipairs(table.clone(s.list)) do Gui.spawn(f, ...) end end
	return s
end
Gui.Signal = Signal

---------------------------------------------------------------------
-- time: scripts wait on this clock, `Gui.run(seconds)` moves it
---------------------------------------------------------------------
local waiting = {}
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then
		local text = tostring(err) .. "\n" .. debug.traceback(co)
		table.insert(Gui.errors, text)
		print("!!! script error: " .. text)
	end
end
function Gui.spawn(f, ...)
	local co = type(f) == "thread" and f or coroutine.create(f)
	resume(co, ...)
	return co
end
local function at(t, f, ...) table.insert(waiting, { t = t, f = f, args = { ... }, n = #waiting }) end
Gui.task = {
	spawn = Gui.spawn,
	defer = function(f, ...) at(Gui.clock, f, ...) end,
	delay = function(t, f, ...) at(Gui.clock + (t or 0), f, ...) end,
	wait = function(t)
		local co, from = coroutine.running(), Gui.clock
		at(from + math.max(t or 0, 1 / 60), function() resume(co, Gui.clock - from) end)
		return coroutine.yield()
	end,
	cancel = function() end,
}
Gui.frame = Signal() -- every frame, for whoever draws or drives
function Gui.run(seconds, dt)
	dt = dt or 1 / 60
	local stop = Gui.clock + seconds - 1e-6
	while Gui.clock < stop do
		Gui.clock += dt
		local due = {}
		for i = #waiting, 1, -1 do if waiting[i].t <= Gui.clock then table.insert(due, 1, table.remove(waiting, i)) end end
		table.sort(due, function(a, b) return a.t == b.t and a.n < b.n or a.t < b.t end)
		for _, w in ipairs(due) do Gui.spawn(w.f, table.unpack(w.args)) end
		Gui.frame:Fire(dt)
	end
end

---------------------------------------------------------------------
-- objects
---------------------------------------------------------------------
local HERE = "map-edits/driving-tests/screen/"
-- (a new screen starts from nothing: what the scripts of the last one were waiting for is over)
function Gui.start(root) table.clear(waiting) table.clear(Gui.frame.list) HERE = root .. "/map-edits/driving-tests/screen/" Gui.root = root Gui.load() end
local CLASS, LETTERS = {}, nil
function Gui.load()
	LETTERS = serde.decode("json", fs.readFile(HERE .. "letters.json"))
	local raw = serde.decode("json", fs.readFile(HERE .. "classes.json"))
	local function build(n)
		if CLASS[n] then return CLASS[n] end
		local r = raw[n]
		local c = { set = {}, read = {}, events = {}, isa = { [n] = true } }
		if r.base and raw[r.base] then
			local b = build(r.base)
			for _, k in { "set", "read", "events", "isa" } do for x in b[k] do c[k][x] = true end end
		end
		for _, k in { "set", "read", "events" } do for x in string.gmatch(r[k], "%S+") do c[k][x] = true end end
		CLASS[n] = c
		return c
	end
	for n in raw do build(n) end
	for _, n in { "RemoteEvent", "RemoteFunction", "BindableEvent", "BindableFunction", "Configuration", "Part", "Camera", "Model", "Humanoid", "Seat", "Attachment", "Beam", "ProximityPrompt", "IntValue", "Weld", "Animation", "Team", "SpotLight" } do
		CLASS[n] = { any = true, set = {}, read = {}, events = {}, isa = { [n] = true, Instance = true, BasePart = n == "Part" or n == "Seat" or nil } }
	end
end

local GREY = Color3.fromRGB(163, 162, 165)
local BASE = { Name = "", Archivable = true }
local OBJECT = { AnchorPoint = Vector2.new(0, 0), AutomaticSize = Enum.AutomaticSize.None, BackgroundColor3 = GREY, BackgroundTransparency = 0, BorderColor3 = Color3.fromRGB(27, 42, 53),
	BorderSizePixel = 1, ClipsDescendants = false, Interactable = true, LayoutOrder = 0, Position = UDim2.new(), Rotation = 0, Size = UDim2.new(), SizeConstraint = Enum.SizeConstraint.RelativeXY,
	Visible = true, ZIndex = 1, Active = false, Selectable = false }
local TEXT = { Text = "Label", TextColor3 = Color3.new(), TextSize = 14, TextScaled = false, TextWrapped = false, TextTransparency = 0, TextStrokeTransparency = 1, TextStrokeColor3 = Color3.new(), RichText = false,
	TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Font = Enum.Font.SourceSans, LineHeight = 1, MaxVisibleGraphemes = -1, TextTruncate = Enum.TextTruncate.None }
local DEFAULTS = {
	Frame = OBJECT, CanvasGroup = { GroupTransparency = 0, GroupColor3 = Color3.new(1, 1, 1) }, TextLabel = TEXT, TextButton = TEXT,
	ImageLabel = { Image = "", ImageColor3 = Color3.new(1, 1, 1), ImageTransparency = 0 },
	ScrollingFrame = { ClipsDescendants = true, ScrollBarThickness = 12, CanvasSize = UDim2.new(0, 0, 2, 0), CanvasPosition = Vector2.new(), ScrollBarImageColor3 = Color3.new() },
	ScreenGui = { DisplayOrder = 0, Enabled = true, IgnoreGuiInset = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ResetOnSpawn = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ClipToDeviceSafeArea = true },
	UICorner = { CornerRadius = UDim.new(0, 8) },
	UIStroke = { ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = Color3.new(), Enabled = true, LineJoinMode = Enum.LineJoinMode.Round, Thickness = 1, Transparency = 0, ZIndex = 1 },
	UIGradient = { Color = roblox.ColorSequence.new(Color3.new(1, 1, 1)), Enabled = true, Offset = Vector2.new(), Rotation = 0, Transparency = roblox.NumberSequence.new(0) },
	UIScale = { Scale = 1 },
	UIPadding = { PaddingTop = UDim.new(), PaddingBottom = UDim.new(), PaddingLeft = UDim.new(), PaddingRight = UDim.new() },
	UIListLayout = { Padding = UDim.new(), FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.Name, HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Top },
	UIGridLayout = { CellSize = UDim2.fromOffset(100, 100), CellPadding = UDim2.fromOffset(5, 5), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.Name, HorizontalAlignment = Enum.HorizontalAlignment.Left, VerticalAlignment = Enum.VerticalAlignment.Top },
	UIAspectRatioConstraint = { AspectRatio = 1, AspectType = Enum.AspectType.FitWithinMaxSize, DominantAxis = Enum.DominantAxis.Width },
	UITextSizeConstraint = { MaxTextSize = 100, MinTextSize = 1 },
	Sound = { SoundId = "", Volume = 0.5, PlaybackSpeed = 1 },
	HapticEffect = { Looped = false, Type = Enum.HapticEffectType and Enum.HapticEffectType.UIClick or 0, Radius = 3, Position = Vector3.new() },
	VideoFrame = { Playing = false, Looped = false, Volume = 1 },
}
DEFAULTS.TextBox = TEXT

local STATE = setmetatable({}, { __mode = "k" })
local methods = {}
local meta = {}
local version = 0 -- grows with every change, so positions are only worked out again when something moved
local function default(class, k)
	local d = DEFAULTS[class]
	if d and d[k] ~= nil then return d[k] end
	if CLASS[class].isa.GuiObject and OBJECT[k] ~= nil then return OBJECT[k] end
	return BASE[k]
end
function meta.__index(self, k)
	local st = STATE[self]
	if k == "Parent" then return st.parent elseif k == "ClassName" then return st.class elseif k == "Name" then return st.name end
	if methods[k] then return methods[k] end
	local c = CLASS[st.class]
	if k == "AbsolutePosition" then local r = Gui.rect(self) return Vector2.new(r.x, r.y) end
	if k == "AbsoluteSize" then
		if CLASS[STATE[self].class].isa.GuiObject and not self.Visible then return Vector2.zero end -- (a game must not count on it)
		local r = Gui.rect(self)
		return Vector2.new(r.w, r.h)
	end
	if st.p[k] ~= nil then return st.p[k] end
	if c.events[k] then st.p[k] = Signal() return st.p[k] end
	if c.set[k] or c.read[k] then return default(st.class, k) end
	for _, o in ipairs(st.kids) do if STATE[o].name == k then return o end end
	if k == "Triggered" and st.class == "ProximityPrompt" then st.p[k] = Signal() return st.p[k] end
	if k == "Event" and st.class == "BindableEvent" then st.p[k] = Signal() return st.p[k] end
	if k == "Fire" and st.class == "BindableEvent" then return function(o, ...) o.Event:Fire(...) end end
	if c.any then return nil end
	error(tostring(k) .. " is not a valid member of " .. st.class .. " \"" .. st.name .. "\"", 2)
end
local function changed(self, k)
	version += 1
	if k == "Text" then STATE[self].written = Gui.clock end
	local s = STATE[self].signals[k]
	if s then s:Fire() end
end
function meta.__newindex(self, k, v)
	local st = STATE[self]
	if k == "Parent" then
		if st.gone and v ~= nil then error("the Parent of " .. st.name .. " is locked (destroyed)", 2) end
		if st.parent == v then return end
		if st.parent then local l = STATE[st.parent].kids table.remove(l, table.find(l, self)) end
		st.parent = v
		if v then table.insert(STATE[v].kids, self) end
		changed(self, "Parent")
		return
	elseif k == "Name" then st.name = v return end
	local c = CLASS[st.class]
	if not (c.set[k] or c.any) then error(tostring(k) .. " is not a valid setting of " .. st.class .. " \"" .. st.name .. "\"", 2) end
	local old = self[k]
	if k == "Text" and type(v) == "number" then v = tostring(v) end
	if old ~= nil and not c.any and typeof(old) ~= typeof(v) then error(string.format("%s.%s wants %s, got %s", st.class, k, typeof(old), typeof(v)), 2) end
	if type(v) == "number" and v ~= v then error(st.class .. "." .. k .. " got a broken number (nan)", 2) end
	if old == v then return end
	st.p[k] = v
	changed(self, k)
end
function meta.__tostring(self) return STATE[self].name end
local function make(class, name)
	assert(CLASS[class], "Unable to create an Instance of type \"" .. tostring(class) .. "\"")
	local self = setmetatable({}, meta)
	STATE[self] = { class = class, name = name or class, p = {}, kids = {}, signals = {}, attributes = {} }
	return self
end
Gui.make = make

function methods:IsA(c) return CLASS[STATE[self].class].isa[c] == true end
function methods:GetChildren() return table.clone(STATE[self].kids) end
function methods:GetDescendants()
	local out = {}
	local function walk(o) for _, c in ipairs(STATE[o].kids) do table.insert(out, c) walk(c) end end
	walk(self)
	return out
end
function methods:FindFirstChild(n, deep)
	for _, o in ipairs(deep and self:GetDescendants() or STATE[self].kids) do if STATE[o].name == n then return o end end
	return nil
end
function methods:WaitForChild(n, limit)
	local t = 0
	while true do
		local o = self:FindFirstChild(n)
		if o then return o end
		if limit and t >= limit then return nil end
		Gui.task.wait(0.1) t += 0.1
	end
end
function methods:FindFirstChildOfClass(c) for _, o in ipairs(STATE[self].kids) do if STATE[o].class == c then return o end end return nil end
function methods:FindFirstChildWhichIsA(c, deep) for _, o in ipairs(deep and self:GetDescendants() or STATE[self].kids) do if o:IsA(c) then return o end end return nil end
function methods:IsDescendantOf(other) local p = STATE[self].parent while p do if p == other then return true end p = STATE[p].parent end return false end
function methods:GetAttribute(n) return STATE[self].attributes[n] end
function methods:GetAttributes() return table.clone(STATE[self].attributes) end
function methods:SetAttribute(n, v) local st = STATE[self] if st.attributes[n] ~= v then st.attributes[n] = v local s = st.signals["@" .. n] if s then s:Fire() end end end
local function signalOf(self, key) local st = STATE[self] st.signals[key] = st.signals[key] or Signal() return st.signals[key] end
function methods:GetPropertyChangedSignal(n) return signalOf(self, n) end
function methods:GetAttributeChangedSignal(n) return signalOf(self, "@" .. n) end
function methods:Destroy()
	for _, c in ipairs(self:GetChildren()) do c:Destroy() end
	self.Parent = nil
	STATE[self].gone = true
end
function methods:Clone()
	local st = STATE[self]
	local o = make(st.class, st.name)
	local copy = STATE[o]
	for k, v in st.p do if not CLASS[st.class].events[k] then copy.p[k] = v end end
	copy.attributes, copy.written = table.clone(st.attributes), st.written
	for _, c in ipairs(st.kids) do c:Clone().Parent = o end
	return o
end
-- when the text of a label was last changed (a phone needs a moment to draw new letters, until then it is empty)
function Gui.written(label) return STATE[label].written or 0 end
function methods:GetFullName() local st = STATE[self] return (st.parent and st.parent:GetFullName() .. "." or "") .. st.name end
function methods:Play() local st = STATE[self] st.played = (st.played or 0) + 1 table.insert(Gui.played, { what = st.name, t = Gui.clock }) end
function methods:Stop() STATE[self].stopped = true table.insert(Gui.played, { what = "stop " .. STATE[self].name, t = Gui.clock }) end
function methods:SetWaveformKeys(keys) assert(#keys >= 2) STATE[self].keys = keys end
Gui.played = {}
Gui.Instance = { new = function(class, parent) local o = make(class) if parent then o.Parent = parent end return o end }

---------------------------------------------------------------------
-- where everything lands (points on the screen)
---------------------------------------------------------------------
Gui.W, Gui.H, Gui.TOP = 750, 344, 58 -- (TOP = Roblox's own bar: a ScreenGui with IgnoreGuiInset reaches under it)
Gui.LEFT, Gui.RIGHT = 0, 0 -- (the notch: only a ScreenGui with ScreenInsets None reaches into it)
function Gui.width(text, font, size)
	local t = LETTERS[(string.find(tostring(font), "Black") and "900") or (string.find(tostring(font), "Bold") and "700") or "500"]
	local w = 0
	for _, c in utf8.codes(text) do w += t[utf8.char(c)] or (c > 0x2000 and 1.05 or 0.55) end
	return w * size
end
local function lines(text, font, size, room)
	text = string.gsub(text, "<[^>]->", "")
	local n = 0
	for line in string.gmatch(text .. "\n", "(.-)\n") do
		local x = 0
		n += 1
		for word in string.gmatch(line, "%S+") do
			local w = Gui.width(word, font, size)
			if x > 0 and x + size * 0.22 + w > room then n += 1 x = w else x += (x > 0 and size * 0.22 or 0) + w end
		end
	end
	return n
end
-- does all of its text show? (a word that has no room is cut off on the phone)
function Gui.fits(o)
	local r, room = Gui.rect(o), 0
	local pad = o:FindFirstChildOfClass("UIPadding")
	if pad then room = (pad.PaddingLeft.Offset + pad.PaddingRight.Offset) * r.s end
	if o.TextScaled then -- (Roblox makes it smaller until it fits: it must not get too small to read)
		local most = o:FindFirstChildOfClass("UITextSizeConstraint")
		return math.min((most and most.MaxTextSize or 100) * r.s, r.h, (r.w - room) / math.max(0.01, Gui.width(o.Text, o.Font, 100) / 100)) >= 5.5
	end
	if o.TextWrapped then return lines(o.Text, o.Font, o.TextSize * r.s, r.w - room) * o.TextSize * r.s <= r.h + 0.5 end
	return Gui.width(o.Text, o.Font, o.TextSize * r.s) <= r.w - room + 0.5
end
local cache, cacheVersion = {}, -1
local function child(o, class) return o:FindFirstChildOfClass(class) end
function Gui.rect(o)
	if cacheVersion ~= version then cache, cacheVersion = {}, version end
	local r = cache[o]
	if r then return r end
	local st = STATE[o]
	local p = st.parent
	if CLASS[st.class].isa.LayerCollector then
		local over = st.class == "ScreenGui" and o.IgnoreGuiInset and Gui.TOP or 0
		r = { x = 0, y = -over, w = Gui.W, h = Gui.H + over, s = 1 }
		if st.class == "ScreenGui" and o.ScreenInsets == Enum.ScreenInsets.None then r = { x = -Gui.LEFT, y = -Gui.TOP, w = Gui.LEFT + Gui.W + Gui.RIGHT, h = Gui.H + Gui.TOP, s = 1 } end
	elseif not p or not CLASS[st.class].isa.GuiObject then
		r = { x = 0, y = 0, w = 0, h = 0, s = 1 }
	else
		local q = Gui.rect(p)
		local px, py, pw, ph = q.x, q.y, q.w, q.h
		local pad = child(p, "UIPadding")
		if pad then
			local function side(u, len) return u.Scale * len + u.Offset * q.s end
			local l, rr, t, b = side(pad.PaddingLeft, q.w), side(pad.PaddingRight, q.w), side(pad.PaddingTop, q.h), side(pad.PaddingBottom, q.h)
			px += l py += t pw -= l + rr ph -= t + b
		end
		local us = child(o, "UIScale")
		local own = us and us.Scale or 1
		local size, pos, anchor = o.Size, o.Position, o.AnchorPoint
		local bx, by = pw, ph
		if o.SizeConstraint == Enum.SizeConstraint.RelativeYY then bx = ph elseif o.SizeConstraint == Enum.SizeConstraint.RelativeXX then by = pw end
		local w, h = (bx * size.X.Scale + size.X.Offset * q.s) * own, (by * size.Y.Scale + size.Y.Offset * q.s) * own
		local s = q.s * own
		local auto = o.AutomaticSize
		if auto == Enum.AutomaticSize.Y and CLASS[st.class].isa.GuiLabel then
			local ip = child(o, "UIPadding")
			local side = ip and (ip.PaddingLeft.Offset + ip.PaddingRight.Offset) * s or 0
			local high = ip and (ip.PaddingTop.Offset + ip.PaddingBottom.Offset) * s or 0
			h = math.max(h, lines(o.Text, o.Font, o.TextSize * s, w - side) * o.TextSize * s + high)
		elseif auto == Enum.AutomaticSize.Y then
			local list, ip, sum, n = child(o, "UIListLayout"), child(o, "UIPadding"), 0, 0
			for _, c in ipairs(st.kids) do if CLASS[STATE[c].class].isa.GuiObject and c.Visible then sum += c.Size.Y.Offset * s n += 1 end end
			h = math.max(h, sum + math.max(0, n - 1) * (list and list.Padding.Offset * s or 0) + (ip and (ip.PaddingTop.Offset + ip.PaddingBottom.Offset) * s or 0))
		end
		local ar = child(o, "UIAspectRatioConstraint")
		if ar then
			if w / math.max(h, 1e-6) > ar.AspectRatio then w = h * ar.AspectRatio else h = w / ar.AspectRatio end
		end
		local x, y = px + pw * pos.X.Scale + pos.X.Offset * q.s - w * anchor.X, py + ph * pos.Y.Scale + pos.Y.Offset * q.s - h * anchor.Y
		local list, grid = child(p, "UIListLayout"), child(p, "UIGridLayout")
		if grid then
			local size, gap = grid.CellSize, grid.CellPadding
			w, h = pw * size.X.Scale + size.X.Offset * q.s, ph * size.Y.Scale + size.Y.Offset * q.s
			local gx, gy = pw * gap.X.Scale + gap.X.Offset * q.s, ph * gap.Y.Scale + gap.Y.Offset * q.s
			local across, n = math.max(1, math.floor((pw + gx) / (w + gx) + 1e-3)), 0 -- (how many are before it)
			for i, c in ipairs(st.parent and STATE[p].kids or {}) do
				if c ~= o and CLASS[STATE[c].class].isa.GuiObject and c.Visible then
					local before = c.LayoutOrder < o.LayoutOrder or c.LayoutOrder == o.LayoutOrder and i < table.find(STATE[p].kids, o)
					if grid.SortOrder == Enum.SortOrder.Name and c.Name ~= o.Name then before = c.Name < o.Name end
					if before then n += 1 end
				end
			end
			x, y = px + n % across * (w + gx), py + n // across * (h + gy)
		elseif list then
			local rowwise = list.FillDirection == Enum.FillDirection.Horizontal
			local gap = (list.Padding.Offset * q.s) + list.Padding.Scale * (rowwise and pw or ph)
			local order = {}
			for i, c in ipairs(STATE[p].kids) do if CLASS[STATE[c].class].isa.GuiObject and c.Visible then table.insert(order, { o = c, i = i }) end end
			table.sort(order, function(a, b)
				if list.SortOrder == Enum.SortOrder.LayoutOrder then if a.o.LayoutOrder ~= b.o.LayoutOrder then return a.o.LayoutOrder < b.o.LayoutOrder end
				elseif a.o.Name ~= b.o.Name then return a.o.Name < b.o.Name end
				return a.i < b.i
			end)
			cache[o] = { x = 0, y = 0, w = w, h = h, s = s } -- (its own size is known; the others need it)
			local before, total, seen = 0, 0, false
			for i, e in ipairs(order) do
				if e.o == o then seen = true end
				local z
				if e.o == o then z = rowwise and w or h else
					local es = child(e.o, "UIScale")
					local k = q.s * (es and es.Scale or 1)
					if e.o.AutomaticSize ~= Enum.AutomaticSize.None then local rr = Gui.sizeOnly(e.o, pw, ph, q.s) z = rowwise and rr.w or rr.h
					else z = rowwise and (pw * e.o.Size.X.Scale + e.o.Size.X.Offset * k) or (ph * e.o.Size.Y.Scale + e.o.Size.Y.Offset * k) end
				end
				if not seen then before += z + gap end
				total += z + (i > 1 and gap or 0)
			end
			local hx, hy = tostring(list.HorizontalAlignment), tostring(list.VerticalAlignment)
			local function place(name, from, room, len) return from + (string.find(name, "Center") and (room - len) / 2 or ((string.find(name, "Right") or string.find(name, "Bottom")) and room - len or 0)) end
			if rowwise then x, y = place(hx, px, pw, total) + before, place(hy, py, ph, h) else x, y = place(hx, px, pw, w), place(hy, py, ph, total) + before end
		end
		r = { x = x, y = y, w = w, h = h, s = s }
	end
	cache[o] = r
	return r
end
-- the height of a line of the chat, without its place
function Gui.sizeOnly(o, pw, ph, ps)
	local own = child(o, "UIScale")
	local s = ps * (own and own.Scale or 1)
	local w, h = pw * o.Size.X.Scale + o.Size.X.Offset * s, ph * o.Size.Y.Scale + o.Size.Y.Offset * s
	if o:IsA("GuiLabel") then
		local ip = child(o, "UIPadding")
		local side, high = ip and (ip.PaddingLeft.Offset + ip.PaddingRight.Offset) * s or 0, ip and (ip.PaddingTop.Offset + ip.PaddingBottom.Offset) * s or 0
		h = math.max(h, lines(o.Text, o.Font, o.TextSize * s, w - side) * o.TextSize * s + high)
	end
	return { w = w, h = h }
end
-- is it on the screen (it and everything it is in)?
function Gui.shown(o)
	while o do
		local st = STATE[o]
		if CLASS[st.class].isa.GuiObject and not o.Visible then return false end
		if CLASS[st.class].isa.LayerCollector then return o.Enabled end
		o = st.parent
	end
	return false
end
-- the button a finger at this point would press: the front one
function Gui.buttonAt(playerGui, x, y)
	local best, key
	for _, d in ipairs(playerGui:GetDescendants()) do
		if d:IsA("GuiObject") and (d:IsA("GuiButton") or d.Active) and Gui.shown(d) and d.Interactable then
			local r = Gui.rect(d)
			if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
				local depth, o, screen = 0, d, nil
				while o do if o:IsA("LayerCollector") then screen = o break end depth += 1 o = o.Parent end
				local k = (screen and screen.DisplayOrder or 0) * 1000 + depth
				if not key or k >= key then best, key = d, k end
			end
		end
	end
	return best
end

---------------------------------------------------------------------
-- a file for draw.js
---------------------------------------------------------------------
local function color(c) return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) } end
local function enum(e) return (string.match(tostring(e), "(%w+)%)?>?$")) end
function Gui.dump(o, px, py)
	local st = STATE[o]
	local isa = CLASS[st.class].isa
	local r = Gui.rect(o)
	local n = { name = st.name, class = st.class, x = r.x - (px or 0), y = r.y - (py or 0), w = r.w, h = r.h, s = r.s, kids = {} }
	if isa.GuiObject then
		n.bg, n.bgT, n.rot, n.z, n.clip = color(o.BackgroundColor3), o.BackgroundTransparency, o.Rotation, o.ZIndex, o.ClipsDescendants
		if isa.GuiLabel or isa.GuiButton then
			if st.class ~= "ImageLabel" and o.Text ~= "" then
				local tc = child(o, "UITextSizeConstraint")
				local pad = child(o, "UIPadding")
				n.text = { t = o.Text, color = color(o.TextColor3), T = o.TextTransparency, size = o.TextSize * r.s, scaled = o.TextScaled, max = (tc and tc.MaxTextSize or 100) * r.s, wrap = o.TextWrapped, rich = o.RichText,
					font = enum(o.Font), ax = enum(o.TextXAlignment), ay = enum(o.TextYAlignment), stroke = o.TextStrokeTransparency, strokeColor = color(o.TextStrokeColor3) }
				if pad then
					n.text.pad = { pad.PaddingTop.Scale * r.h + pad.PaddingTop.Offset * r.s, pad.PaddingRight.Scale * r.w + pad.PaddingRight.Offset * r.s, pad.PaddingBottom.Scale * r.h + pad.PaddingBottom.Offset * r.s, pad.PaddingLeft.Scale * r.w + pad.PaddingLeft.Offset * r.s }
				end
			end
		end
	end
	local function gradient(g)
		if not (g and g.Enabled) then return nil end
		local cs, ts = {}, {}
		for _, k in g.Color.Keypoints do table.insert(cs, { k.Time, color(k.Value) }) end
		for _, k in g.Transparency.Keypoints do table.insert(ts, { k.Time, k.Value }) end
		return { rot = g.Rotation, color = cs, T = ts, ox = g.Offset.X, oy = g.Offset.Y }
	end
	n.gradient = gradient(child(o, "UIGradient"))
	n.strokes = {}
	for _, c in ipairs(st.kids) do
		local cs = STATE[c]
		if cs.class == "UICorner" then n.radius = c.CornerRadius.Scale * math.min(r.w, r.h) + c.CornerRadius.Offset * r.s
		elseif cs.class == "UIStroke" and c.Enabled then
			table.insert(n.strokes, { t = c.Thickness * r.s, color = color(c.Color), T = c.Transparency, text = n.text ~= nil and enum(c.ApplyStrokeMode) == "Contextual", gradient = gradient(child(c, "UIGradient")) })
		elseif CLASS[cs.class].isa.GuiObject and c.Visible then table.insert(n.kids, Gui.dump(c, r.x, r.y)) end
	end
	if not n.radius and isa.GuiObject and n.bgT < 1 and o.BorderSizePixel > 0 then n.border = { o.BorderSizePixel, color(o.BorderColor3) } end
	return n
end
-- the whole screen as a table: every layer, back to front
function Gui.screen(playerGui)
	local layers = {}
	for i, g in ipairs(playerGui:GetChildren()) do if g:IsA("LayerCollector") and g.Enabled then table.insert(layers, { g = g, i = i }) end end
	table.sort(layers, function(a, b) if a.g.DisplayOrder ~= b.g.DisplayOrder then return a.g.DisplayOrder < b.g.DisplayOrder end return a.i < b.i end)
	local out = {}
	for _, l in ipairs(layers) do table.insert(out, Gui.dump(l.g)) end
	return out
end
function Gui.write(path, value) fs.writeFile(path, serde.encode("json", value)) end

---------------------------------------------------------------------
-- running a script of the game
---------------------------------------------------------------------
-- (Lune's CFrame does not know lookAlong)
Gui.CFrame = setmetatable({ lookAlong = function(at, way) return roblox.CFrame.lookAt(at, at + way) end }, { __index = roblox.CFrame })
function Gui.env(extra)
	local env = { Instance = Gui.Instance, task = Gui.task, os = setmetatable({ clock = function() return Gui.clock end }, { __index = os }), UDim2 = UDim2, UDim = UDim, Vector2 = Vector2, Vector3 = Vector3,
		Color3 = Color3, Enum = Enum, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, CFrame = Gui.CFrame, Rect = roblox.Rect, NumberRange = roblox.NumberRange, BrickColor = roblox.BrickColor,
		Random = Random, PhysicalProperties = roblox.PhysicalProperties, typeof = function(v) return type(v) == "table" and STATE[v] and "Instance" or typeof(v) end,
		RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end },
		TweenInfo = { new = function(...) return { ... } end }, FloatCurveKey = { new = function(t, v) return { t = t, v = v } end }, Content = { fromObject = function(o) return { object = o } end } }
	for k, v in extra or {} do env[k] = v end
	return env
end
-- (files are read ahead of time: reading waits, and a script that waits there would look like it stopped)
local texts = {}
function Gui.read(path) texts[path] = texts[path] or fs.readFile(Gui.root .. "/" .. path) return texts[path] end
function Gui.source(path, env, tail)
	return luau.load(Gui.read(path) .. (tail or ""), { debugName = path, environment = env, codegenEnabled = false })
end

return Gui
