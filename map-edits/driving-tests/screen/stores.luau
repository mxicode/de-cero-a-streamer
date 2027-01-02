-- The stores with the game's own servers (Streaming, MissionSystem and src/server) on a made-up phone: a player, the parts of
-- the map that count, a save that remembers. For the tests (check.luau) and the pictures (looks.luau).
local roblox = require("@lune/roblox")
local Vector3, CFrame, Color3 = roblox.Vector3, roblox.CFrame, roblox.Color3
local Stores = {}
local PLACE, SERVER = "src/place/ServerScriptService/", "src/server/"
local CLIENT, NEW = "src/place/StarterPlayer/StarterPlayerScripts/", "src/client/"

-- the parts of the map the scripts look for, where they are (map edit 016)
local PARTS = {
	{ "CellConnect", "Mostrador", Vector3.new(-172, 3, -426), { Ver = "celulares" } }, { "CellConnect", "ParedEquipo", Vector3.new(-160, 5, -416), { Ver = "equipo" } },
	{ "CellConnect", "Mostrador", Vector3.new(464, 3, 66), { Ver = "celulares" } },
	{ "MissionPad", "Pad_a_cell", Vector3.new(-184, 0.7, -439.6), { MissionId = "a_cell" } }, { "MissionPad", "Pad_b_cell", Vector3.new(459, 0.8, 48), { MissionId = "b_cell" } },
	{ "MissionPad", "Pad_a_mentor", Vector3.new(-276.4, 0.8, 279.6), { MissionId = "a_mentor" } },
	{ "Comida", "Caja", Vector3.new(-374.6, 5, -341), { Menu = "michelabs" } }, { "Comida", "Caja", Vector3.new(345, 5, -72.4), { Menu = "clamatos" } },
	{ "Comida", "Caja", Vector3.new(601, 3, 155), { Menu = "elotes" } }, { "Comida", "Caja", Vector3.new(602, 3, 189), { Menu = "raspados" } }, { "Comida", "Caja", Vector3.new(581, 3, 189), { Menu = "churros" } },
	{ "ArcadeCabinet", "Mueble", Vector3.new(-430, 4, -350), { Juego = "trafico" } }, { "ArcadeCabinet", "Mueble", Vector3.new(-436, 4, -350), { Juego = "tacos" } },
	{ "ArcadeCabinet", "Mueble", Vector3.new(-442, 4, -350), { Juego = "topos" } }, { "ArcadeCabinet", "Cancha", Vector3.new(-448, 4, -363), { Juego = "hockey" } },
	{ "ArcadeCabinet", "MesaReto", Vector3.new(355.8, 2, -59), { Juego = "alitas" } }, { "ArcadeCabinet", "MesaLab", Vector3.new(-388.6, 2, -341), { Juego = "preparado" } },
}

-- opt: saved = { [store name] = { [key] = data } } what the player had, servers = which of src/server run (all of them),
--      owner = the player made the game, origin = "" for somebody who has not picked a side
function Stores.start(s, opt)
	opt = opt or {}
	local Gui, player, services = s.Gui, s.player, s.services
	local Signal = Gui.Signal
	local shop = setmetatable({ saved = opt.saved or {}, sounds = {}, s = s, heard = {} }, { __index = Stores }) -- (heard = what the servers tell other players)
	if not s.camera.CFrame then s.camera.CFrame, s.camera.FieldOfView, s.camera.CameraType = CFrame.new(0, 12, 0), 70, roblox.Enum.CameraType.Custom end
	local nothing = function() end

	local storage = Gui.make("Folder", "ServerStorage")
	services.ServerStorage = storage
	services.ProximityPromptService = { PromptTriggered = Signal(), PromptShown = Signal(), PromptHidden = Signal() }
	services.Teams = Gui.make("Model", "Teams")
	services.ServerScriptService = Gui.make("Folder", "ServerScriptService")
	services.MarketplaceService.PromptGamePassPurchaseFinished = Signal()
	services.MarketplaceService.UserOwnsGamePassAsync = function() return false end
	-- the four products of the cooperacha (opt.gifts = false: nobody has made them yet)
	services.MarketplaceService.GetDeveloperProductsAsync = function()
		local list = {}
		for i, n in opt.gifts == false and {} or { 10, 50, 100, 500 } do list[i] = { Name = "Cooperacha " .. n, ProductId = 500 + i, DeveloperProductId = 9000 + i, PriceInRobux = n } end
		return { IsFinished = true, GetCurrentPage = function() return list end }
	end
	services.UserService = { GetUserInfosByUserIdsAsync = function(_, ids)
		local list = {}
		for _, id in ids do table.insert(list, { Id = id, DisplayName = opt.names and opt.names[id] or "Jugador" .. id, Username = "u" .. id }) end
		return list
	end }
	services.DataStoreService = {
		GetDataStore = function(_, name)
			shop.saved[name] = shop.saved[name] or {}
			local t = shop.saved[name]
			local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = copy(x) end return o end
			return {
				GetAsync = function(_, k) if opt.broken then error("no data store") end return copy(t[k]) end,
				SetAsync = function(_, k, v) if opt.broken then error("no data store") end t[k] = copy(v) end,
				UpdateAsync = function(_, k, f) if opt.broken then error("no data store") end t[k] = copy(f(copy(t[k]))) return copy(t[k]) end,
			}
		end,
		GetOrderedDataStore = function(_, name, scope)
			local id = name .. "/" .. (scope or "")
			shop.saved[id] = shop.saved[id] or {}
			local t = shop.saved[id]
			return {
				GetAsync = function(_, k) return t[k] end, SetAsync = function(_, k, v) t[k] = v end,
				UpdateAsync = function(_, k, f) t[k] = f(t[k]) return t[k] end,
				GetSortedAsync = function(_, up, n) local list = {} for k, v in t do table.insert(list, { key = k, value = v }) end
					table.sort(list, function(a, b) return a.value > b.value end)
					return { GetCurrentPage = function() return table.move(list, 1, math.min(n, #list), 1, {}) end } end,
			}
		end,
	}
	s.game.CreatorType, s.game.CreatorId, s.game.BindToClose = roblox.Enum.CreatorType.User, opt.owner and player.UserId or 1, nothing
	s.game.JobId, s.game.PlaceId = "test", 1
	local players = Gui.make("Model", "Players") -- (an object, so the player can be in it)
	for _, k in { "LocalPlayer", "PlayerAdded", "PlayerRemoving", "GetPlayers" } do players[k] = services.Players[k] end
	services.Players = players
	services.Players.GetPlayerByUserId = function(_, id) return id == player.UserId and player or nil end
	services.Players.GetPlayerFromCharacter = function(_, c) return c == player.Character and player or nil end
	services.Players.GetNameFromUserIdAsync = function(_, id) return "Jugador" .. id end
	player.GetJoinData = function() return {} end
	player.LoadCharacter = nothing
	player.Chatted = Signal()
	player.CharacterAdded = player.CharacterAdded or Signal()
	player.CharacterAppearanceLoaded = Signal()
	player:SetAttribute("Origin", nil)
	player.Parent = services.Players

	-- the body
	if not player.Character then
		local char = Gui.make("Model", player.Name)
		local hum = Gui.make("Humanoid", "Humanoid")
		hum.Health, hum.Died, hum.Parent = 100, Signal(), char
		player.Character = char
	end
	shop.root = player.Character:FindFirstChild("HumanoidRootPart") or Gui.make("Part", "HumanoidRootPart")
	shop.root.Position, shop.root.CFrame, shop.root.AssemblyLinearVelocity, shop.root.Parent = Vector3.zero, CFrame.new(), Vector3.zero, player.Character
	local head = Gui.make("Part", "Head") head.Parent = player.Character

	-- the map
	local Collection = services.CollectionService
	shop.parts = {}
	if opt.map ~= false then
		for _, p in PARTS do
			local part = Gui.make("Part", p[2])
			part.Position, part.Size, part.CFrame = p[3], Vector3.new(4, 3, 2), CFrame.new(p[3].X, p[3].Y, p[3].Z)
			for k, v in p[4] do part:SetAttribute(k, v) end
			Collection:AddTag(part, p[1])
			if p[1] == "MissionPad" then Gui.make("ProximityPrompt", "Prompt").Parent = part end -- (the pads of the map have theirs)
			local _, v = next(p[4])
			shop.parts[v .. (shop.parts[v] and "2" or "")] = part
		end
		-- a table of the billar: the cloth, its balls, the lamp
		local mesa, x, z = Gui.make("Model", "Mesa"), 434.5, -61.4
		local function piece(name, where, size, parent)
			local p = Gui.make("Part", name)
			p.CFrame, p.Position, p.Size, p.Parent = CFrame.new(where.X, where.Y, where.Z), where, size, parent or mesa
			return p
		end
		shop.parts.billar = piece("Pano", Vector3.new(x, 3.2, z), Vector3.new(10, 0.2, 5))
		for i = 1, 10 do piece(i == 10 and "BolaBlanca" or "Bola" .. i, Vector3.new(x - 2.5, 3.49, z), Vector3.one * 0.38) end
		local lamp = Gui.make("Model", "Lampara") lamp.Parent = mesa
		piece("Pantalla", Vector3.new(x, 9, z), Vector3.new(6.8, 0.6, 1.5), lamp)
		Collection:AddTag(shop.parts.billar, "MesaBillar")
		if opt.more then opt.more(shop, Collection) end
	end

	-- remotes: what one side sends, the other gets. Folders of the servers find them by name in ReplicatedStorage
	local RS = services.ReplicatedStorage
	local function wire(o)
		if o.ClassName == "RemoteEvent" then
			o.OnClientEvent, o.OnServerEvent = rawget(o, "x") or o.OnClientEvent or Signal(), o.OnServerEvent or Signal()
			o.FireClient = function(_, p, ...) if p == player then o.OnClientEvent:Fire(...) else table.insert(shop.heard, { p, ... }) end end
			o.FireAllClients = function(_, ...) o.OnClientEvent:Fire(...) end
			o.FireServer = function(_, ...) o.OnServerEvent:Fire(player, ...) end
		elseif o.ClassName == "RemoteFunction" then
			o.InvokeServer = function(_, ...) return o.OnServerInvoke(player, ...) end
		elseif o.ClassName == "BindableFunction" then
			o.Invoke = function(_, ...) return o.OnInvoke(...) end
		end
	end
	local make = Gui.Instance.new
	Gui.Instance.new = function(class, parent) local o = make(class, parent) wire(o) return o end
	for _, o in RS:GetChildren() do if o.ClassName ~= "Folder" then wire(o) end end

	local function server(path)
		Gui.read(path)
		s.script(path)
		Gui.run(0.1)
	end
	player:SetAttribute("Loaded", nil)
	server(PLACE .. "Streaming.server.luau")
	server(PLACE .. "MissionSystem.server.luau")
	for _, name in opt.servers or { "CellConnect", "Comida", "Juegos", "Billar" } do
		if pcall(Gui.read, SERVER .. name .. ".server.luau") then server(SERVER .. name .. ".server.luau") end
	end
	for _, name in opt.clients or { "CellConnect", "Comida", "Juegos", "Billar" } do
		if pcall(Gui.read, NEW .. name .. ".client.luau") then Gui.read(NEW .. name .. ".client.luau") s.script(NEW .. name .. ".client.luau") end
	end
	Gui.Instance.new = make
	-- (the bots need to see the game that is running)
	for _, m in s.shared.Stores.Games:GetChildren() do
		if m.Name ~= "Kit" then
			local module = s.require(m)
			local new = module.new
			module.new = function(...) s.playing = new(...) return s.playing end
		end
	end
	Gui.run(1.5)
	return shop
end

function Stores:api(...) return self.s.services.ServerStorage.Streaming:Invoke(...) end
function Stores:econ(...) return self.s.services.ServerStorage.Economia:Invoke(...) end
function Stores:at(x, y, z)
	self.root.Position, self.root.CFrame = Vector3.new(x, y, z), CFrame.new(x, y, z)
end
-- walks up to a part and holds its button
function Stores:use(name)
	local part = assert(self.parts[name], "no part " .. name)
	self:at(part.Position.X + 2, part.Position.Y, part.Position.Z + 2)
	local prompt = part:FindFirstChildOfClass("ProximityPrompt") or error("no prompt on " .. name)
	if prompt.Triggered then prompt.Triggered:Fire(self.s.player) end
	self.s.services.ProximityPromptService.PromptTriggered:Fire(prompt, self.s.player)
	self.s.Gui.run(0.2)
	return prompt
end

-- what somebody who played before has saved: the stream's part, and the missions' part that belongs to it
local function had(stream)
	return { DeCeroAStreamer_Stream_v1 = { u_777 = stream }, DeCeroAStreamer_v2 = { p_777 = { Origin = "McAllen", Cash = 0, Followers = stream.seguidores or 0, XP = 0 } } }
end

---------------------------------------------------------------------
-- Pictures (STATE= of looks.luau)
---------------------------------------------------------------------
Stores.STATES = {
	nocel = function() end, -- somebody new, without a phone
	cel = function(shop) shop:use("celulares") end,
	equipo = function(shop) shop:use("equipo") end,
	envivo = function(shop, s) -- a moment after buying the first one
		shop:econ("add", s.player, 300)
		s.services.ReplicatedStorage.CellConnectRemote:InvokeServer("comprar", "tel", 1)
	end,
}
-- the games: standing still at the start, a while into it, and how it went
local BY = { trafico = "Trafico", tacos = "Tacos", topos = "Topos", hockey = "Hockey", alitas = "Alitas", preparado = "Preparado" }
-- lets a bot play on the open window until `till` seconds or the end
function Stores.playOn(shop, s, id, till, skill)
	local Gui = s.Gui
	local Games = require("./games")
	local gui = s.playerGui.JuegosVentana
	local canvas = gui.Panel.Cuerpo.Juego
	s:tapOn(gui.Panel.Cuerpo.Juego:FindFirstChild("Jugar", true))
	local held
	local function px(x, y) local r = Gui.rect(canvas) return r.x + x / 736 * r.w, r.y + y / 412 * r.h end
	local running = s.playing -- (what the window plays: see Stores.start)
	local bot = Games.BOTS[BY[id]](running, function(x, y)
		local X, Y = px(x, y)
		local t = s:finger(X, Y)
		s:lift(t)
	end, skill or 0.8, function(x, y)
		local X, Y = px(math.clamp(x, 2, 734), math.clamp(y, 2, 410))
		if held then s:move(held, X, Y) else held = s:finger(X, Y) end
	end)
	local t = 0
	while t < till and not canvas:FindFirstChild("Fin") do
		bot(1 / 60)
		Gui.run(1 / 60)
		t += 1 / 60
	end
	if held then s:lift(held) end
	return t
end
for id in BY do
	Stores.STATES[id .. "0"] = function(shop) shop:use(id) end
	Stores.STATES[id] = function(shop, s) shop:use(id) Stores.playOn(shop, s, id, ({ trafico = 13, tacos = 9.5, topos = 11.2, hockey = 6.4, alitas = 7.7, preparado = 9.2 })[id]) end
	Stores.STATES[id .. "9"] = function(shop, s) shop:use(id) Stores.playOn(shop, s, id, 300, 0.4) s.Gui.run(0.5) end
end
Stores.STATES.michelabs = function(shop, s) shop:use("michelabs") end
Stores.STATES.clamatos = function(shop, s) shop:use("clamatos") end
local HAS = { equipo = { seguidores = 960, tel = 2, equipo = { mic = 1, aro = 3 } }, cel = { seguidores = 960, tel = 1 }, nocel = false, envivo = false }
function Stores.look(s, state)
	if HAS[state] == nil then HAS[state] = { seguidores = 960, tel = 2 } end
	local shop = Stores.start(s, { owner = state == "cel", saved = HAS[state] and had(HAS[state]) or nil })
	s.table_ = shop.parts.billar
	if HAS[state] then shop:econ("add", s.player, 2600) end
	s.missionEvent.OnServerEvent:Fire(s.player, "pickSide", "McAllen")
	s.Gui.run(2)
	if state == "envivo" then shop:at(-170, 3, -424) end
	Stores.STATES[state](shop, s)
	if state == "envivo" then s.Gui.run(5) elseif not BY[state] and state ~= "billarp" then s.Gui.run(1) end
	return shop
end

---------------------------------------------------------------------
-- The tests (part `stores` of check.luau). t = { root = , ok = function(good, text), where = function(name), Stage = , errors = }
---------------------------------------------------------------------
local function chatLines(s)
	for _, o in s.playerGui.StreamHUD:GetChildren() do
		if o:IsA("Frame") and o.ClipsDescendants then
			local n = 0
			for _, c in o:GetChildren() do if c:IsA("TextLabel") then n += 1 end end
			return n
		end
	end
	return 0
end
local function find(root, name) return root:FindFirstChild(name, true) or error("no " .. name) end
-- every text of a window has room, and nothing sticks out of it
local function tidy(t, gui, what)
	local Gui = t.Stage.Gui
	local panel = gui:FindFirstChild("Panel")
	local R = Gui.rect(panel)
	t.ok(R.x >= -1 and R.y >= -Gui.TOP - 1 and R.x + R.w <= Gui.W + 1 and R.y + R.h <= Gui.H + 1, what .. ": the window does not fit the screen")
	for _, o in panel:GetDescendants() do
		if o:IsA("GuiObject") and Gui.shown(o) then
			local r = Gui.rect(o)
			t.ok(r.x >= R.x - 1 and r.y >= R.y - 1 and r.x + r.w <= R.x + R.w + 1 and r.y + r.h <= R.y + R.h + 1, what .. ": " .. o.Name .. " sticks out of the window")
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and not o.TextScaled then t.ok(Gui.fits(o), what .. ": no room for \"" .. o.Text .. "\"") end
		end
	end
end
Stores.tidy = tidy

function Stores.check(t)
	local Stage, ok = t.Stage, t.ok
	local Gui = Stage.Gui
	local GOODS = "DeCeroAStreamer_Stream_v1"

	-- somebody new: no phone, the first job, the store, live
	for _, side in { "McAllen", "Mochis" } do
		t.where("new player " .. side)
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		s:hud("StreamHUDv2", "mission hud")
		local way
		s.missionEvent.OnClientEvent:Connect(function(kind, v) if kind == "waypoint" then way = v end end)
		local shop = Stores.start(s, {})
		local p, hud = s.player, s.playerGui.StreamHUD
		ok(p:GetAttribute("StreamTel") == 0, "starts without a phone (" .. tostring(p:GetAttribute("StreamTel")) .. ")")
		ok(hud.PrimerosPasos.Visible, "the three steps show")
		Gui.run(8)
		ok(chatLines(s) == 0 and p:GetAttribute("StreamViewers") == 0, "nobody watches yet")
		s.missionEvent.OnServerEvent:Fire(p, "pickSide", side)
		Gui.run(1.5)
		ok(p:GetAttribute("Origin") == side, "picked the side")
		local pad = shop.parts[side == "McAllen" and "a_cell" or "b_cell"]
		ok(way and (way - pad.Position).Magnitude < 1, "the light is at the first job (" .. tostring(way) .. ")")
		-- the job
		shop:use(side == "McAllen" and "a_cell" or "b_cell")
		local stops = side == "McAllen" and { { -416, -352 }, { -278, -364 }, { -184, -440 } } or { { 345, -36 }, { 390, 196 }, { 459, 38 } }
		for i, at in stops do
			Gui.run(0.6)
			ok(way and math.abs(way.X - at[1]) < 1 and math.abs(way.Z - at[2]) < 1, "stop " .. i .. " of the job (" .. tostring(way) .. ")")
			shop:at(at[1], 3, at[2])
			Gui.run(0.6)
		end
		Gui.run(1.5)
		ok(p.leaderstats.Feria.Value == 300, "the job paid 300 (" .. p.leaderstats.Feria.Value .. ")")
		ok(p.leaderstats.Seguidores.Value == 0, "nobody follows without a phone (" .. p.leaderstats.Seguidores.Value .. ")")
		local counter = shop.parts[side == "McAllen" and "celulares" or "celulares2"]
		ok(way and (way - counter.Position).Magnitude < 1, "now the light is in the store (" .. tostring(way) .. ")")
		ok(find(hud.PrimerosPasos.Paso1, "Numero").Text == "✓", "step 1 is done")
		-- the store
		shop:use(side == "McAllen" and "celulares" or "celulares2")
		local gui = s.playerGui.CellConnectVentana
		ok(gui.Enabled, "the window opens")
		ok(s.walking == false, "the walking stick is away while it is open")
		tidy(t, gui, "celulares")
		local buy = find(gui.Panel, "Cel1").Comprar
		s:tapOn(buy)
		ok(p:GetAttribute("StreamTel") == 0 and p.leaderstats.Feria.Value == 300, "one tap does not buy")
		s:tapOn(buy)
		Gui.run(1)
		ok(p:GetAttribute("StreamTel") == 1 and p.leaderstats.Feria.Value == 0, "the second one does (" .. tostring(p:GetAttribute("StreamTel")) .. ", " .. p.leaderstats.Feria.Value .. ")")
		ok(not gui.Enabled and s.walking == true, "the window closes, one can walk")
		ok(not hud.PrimerosPasos.Visible, "the steps are gone")
		ok(way == nil, "and the light too (" .. tostring(way) .. ")")
		Gui.run(12)
		ok(chatLines(s) > 5, "the chat is alive (" .. chatLines(s) .. " lines)")
		ok((p:GetAttribute("StreamViewers") or 0) >= 3, "people came (" .. tostring(p:GetAttribute("StreamViewers")) .. ")")
		ok(shop.saved[GOODS]["u_777"].tel == 1, "the phone is saved")
		t.errors()
	end

	-- how somebody wants clips saved (AUTO-GUARDAR): the phone asks, the real server keeps it for the next visit
	t.where("the choice about the clips")
	do
		local function visit(saved, opt)
			local s = Stage.new(t.root, Stage.device("iphone16pro"))
			s:hud("StreamHUDv2", "mission hud")
			opt = opt or {}
			opt.saved = saved
			return s, Stores.start(s, opt), s.player, s.playerGui.StreamHUDGuardar.GuardarClip
		end
		local function clip(s) s:tapClip() Gui.run(2) s:tapClip() Gui.run(2) end -- (and it is quiet for a second)
		local s, shop, p, win = visit(had({ seguidores = 960, tel = 2 }))
		local remote = s.streamRemote
		ok(p:GetAttribute("StreamClips") == "nada" and p:GetAttribute("StreamFotos") == false, "played before, was never asked: " .. tostring(p:GetAttribute("StreamClips")))
		for _, q in { { "clips", "todo" }, { "clips" }, { "feria", "solo" }, { "clips", { "solo" } }, {}, { "clips", 5, true }, { nil, "solo", true } } do remote:FireServer(table.unpack(q, 1, 3)) end
		ok(p:GetAttribute("StreamClips") == "nada" and p:GetAttribute("StreamFotos") == false and p.leaderstats.Feria.Value == 0, "the server believes nonsense")
		-- during a mission nothing comes up; when it is over (also when it went wrong) it does
		shop:api("enMision", p, true) ok(p:GetAttribute("StreamEnMision") == true, "a mission: the phone does not know")
		ok(s.capture ~= nil, "a mission does not begin a clip by itself") Gui.run(3) s:tapClip() Gui.run(4)
		ok(not win.Visible, "it asks during a mission")
		shop:api("mision", p, 0, false, "x") ok(p:GetAttribute("StreamEnMision") == nil, "after the mission") Gui.run(1.5)
		ok(win.Visible and win.Permiso.Visible, "the first clip does not ask when the mission is over")
		s:tapOn(win.Permiso.Solo) Gui.run(0.2) ok(#s.prompts == 1 and p:GetAttribute("StreamClips") == "solo" and p:GetAttribute("StreamFotos") == false, "yes: " .. tostring(p:GetAttribute("StreamClips")))
		s:tapOn(win.Telefono.Si) Gui.run(0.2) ok(p:GetAttribute("StreamFotos") == true and not win.Visible, "it got there, and the server does not know")
		Gui.run(125) -- (it saves every two minutes, and when somebody leaves)
		local keep = shop.saved[GOODS]["u_777"]
		ok(keep.clips == "solo" and keep.fotos == true and keep.tel == 2 and keep.seguidores >= 960, "saved: " .. tostring(keep.clips) .. " " .. tostring(keep.fotos))
		t.errors()
		-- the next visit: nobody asks, the phone's window comes by itself. Off is kept as well
		s, shop, p, win = visit(shop.saved)
		ok(p:GetAttribute("StreamClips") == "solo" and p:GetAttribute("StreamFotos") == true, "the next visit: " .. tostring(p:GetAttribute("StreamClips")))
		clip(s) ok(#s.prompts == 1 and s.prompts[1].kind == "share" and not win.Visible, "the next visit: it does not come by itself") s.prompts[1].yes() Gui.run(0.2)
		local hud, list = s.playerGui.StreamHUD, s.playerGui.StreamHUDClips.MisClips
		s:tapOn(hud:FindFirstChild("Cerrar", true)) s:tapOn(hud:FindFirstChild("Clips", true)) s:tapOn(list.AutoGuardar) Gui.run(125)
		ok(p:GetAttribute("StreamClips") == "yo" and shop.saved[GOODS]["u_777"].clips == "yo" and shop.saved[GOODS]["u_777"].fotos == true, "off: " .. tostring(shop.saved[GOODS]["u_777"].clips))
		t.errors()
		-- somebody new has nothing in the save about it; a save that does not load: nobody is asked, and nothing is written over what was there
		s, shop, p, win = visit(nil) ok(p:GetAttribute("StreamClips") == "nada", "somebody new: " .. tostring(p:GetAttribute("StreamClips")))
		s, shop, p, win = visit(nil, { broken = true }) ok(p:GetAttribute("StreamClips") == nil, "a save that does not load: " .. tostring(p:GetAttribute("StreamClips")))
		clip(s) Gui.run(3) ok(not win.Visible and #s.prompts == 0, "a save that does not load: it asks somebody who maybe chose long ago")
		t.errors()
	end

	-- somebody who played before, somebody with a phone already, a save that does not load, a map without the store
	local old = had({ seguidores = 960, referidos = 0 })
	for _, case in {
		{ "played before", { saved = old }, 1 }, { "has the third phone", { saved = had({ seguidores = 10, tel = 3, equipo = { mic = 2 } }) }, 3 },
		{ "left without buying one", { saved = had({ seguidores = 0, tel = 0 }) }, 0 },
		{ "the save does not load", { broken = true }, 1 }, { "no store on the map", { map = false }, 1 },
	} do
		t.where(case[1])
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		s:hud("StreamHUDv2", "mission hud")
		local shop = Stores.start(s, case[2])
		ok(s.player:GetAttribute("StreamTel") == case[3], "phone " .. tostring(s.player:GetAttribute("StreamTel")) .. " instead of " .. case[3])
		ok(s.playerGui.StreamHUD.PrimerosPasos.Visible == (case[3] == 0), "the steps show only without a phone")
		Gui.run(10)
		ok((chatLines(s) > 0) == (case[3] > 0), "the chat (" .. chatLines(s) .. " lines)")
		t.errors()
	end

	-- buying: phones and gear, not enough money, far away, and what it does
	t.where("buying")
	local s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "mission hud")
	local shop = Stores.start(s, { saved = had({ seguidores = 960 }) })
	local remote = s.services.ReplicatedStorage.CellConnectRemote
	shop:econ("add", s.player, 12000)
	shop:at(0, 3, 0)
	local r = remote:InvokeServer("comprar", "tel", 2)
	ok(not r.ok and shop:econ("get", s.player) == 12000, "not from the other side of the city")
	shop:use("equipo")
	local gui = s.playerGui.CellConnectVentana
	ok(gui.Panel.Cuerpo.Hoja_equipo.Visible, "the wall of gear opens the page EQUIPO")
	tidy(t, gui, "equipo")
	r = remote:InvokeServer("comprar", "tel", 4)
	ok(not r.ok and shop:econ("get", s.player) == 12000, "no money, no phone")
	r = remote:InvokeServer("comprar", "mic", 2)
	ok(not r.ok, "no level 2 without level 1")
	r = remote:InvokeServer("comprar", "tel", 0 / 0)
	ok(not r or not r.ok, "nonsense does not buy")
	r = remote:InvokeServer("comprar", "sombrero", 1)
	ok(not r.ok, "what is not sold is not sold")
	local mic = find(gui.Panel.Cuerpo.Hoja_equipo, "mic").Comprar
	s:tapOn(mic) s:tapOn(mic)
	Gui.run(0.5)
	ok(shop:api("equipo", s.player).equipo.mic == 1 and shop:econ("get", s.player) == 11200, "the microphone, level 1, for 800 (" .. tostring(shop:econ("get", s.player)) .. ")")
	r = remote:InvokeServer("comprar", "tel", 3)
	ok(r.ok and r.state.tel == 3 and r.state.cash == 2200, "the third phone for 9000")
	r = remote:InvokeServer("comprar", "tel", 2)
	ok(not r.ok and r.state.cash == 2200, "a worse phone is not sold")
	ok(remote:InvokeServer("nuevo") == nil, "only the owner of the game can look at it as somebody new")
	t.errors()

	-- the owner looks at the game as somebody new: nothing is lost
	t.where("as somebody new")
	s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "mission hud")
	shop = Stores.start(s, { owner = true, saved = had({ seguidores = 960, tel = 4, equipo = { aro = 3 } }) })
	shop:econ("add", s.player, 500)
	shop:use("celulares")
	gui = s.playerGui.CellConnectVentana
	local test = find(gui.Panel, "ComoNuevo")
	ok(test.Visible, "the owner has the button")
	tidy(t, gui, "owner")
	s:tapOn(test) s:tapOn(test)
	Gui.run(2)
	ok(s.player:GetAttribute("StreamTel") == 0 and s.playerGui.StreamHUD.PrimerosPasos.Visible, "without a phone")
	ok(shop.saved[GOODS]["u_777"].tel == 4, "the save still has the real one")
	shop:use("celulares")
	local buy = find(gui.Panel, "Cel1").Comprar
	s:tapOn(buy) s:tapOn(buy)
	Gui.run(1.5)
	local has = shop:api("equipo", s.player)
	ok(has.tel == 4 and has.equipo.aro == 3 and not has.prueba and shop:econ("get", s.player) == 500, "buying the first one ends it: everything is back, nothing was charged")
	ok(s.player:GetAttribute("StreamTel") == 4, "live again")
	t.errors()

	-- in a vehicle no window opens
	t.where("in a vehicle")
	local seat = Gui.make("Seat", "Seat")
	seat:SetAttribute("IsMoped", true)
	seat.AssemblyLinearVelocity = Vector3.zero
	s.player.Character:FindFirstChildOfClass("Humanoid").SeatPart = seat
	shop:use("celulares")
	ok(not gui.Enabled and s.playerGui.AvisoTiendas.Enabled, "a hint instead of the window")
	s.player.Character:FindFirstChildOfClass("Humanoid").SeatPart = nil
	shop:use("celulares")
	ok(gui.Enabled, "on foot it opens")
	s.player.Character:FindFirstChildOfClass("Humanoid").SeatPart = seat
	Gui.run(0.1)
	ok(not gui.Enabled, "and getting on something closes it")
	t.errors()

	-- eating: what it costs, what it brings, and that it ends
	t.where("food")
	s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "mission hud")
	shop = Stores.start(s, { saved = had({ seguidores = 2000, tel = 1 }) })
	shop:econ("add", s.player, 200)
	Gui.run(120)
	local before = s.player:GetAttribute("StreamViewers")
	for _, menu in { "michelabs", "clamatos", "elotes", "raspados", "churros" } do
		shop:use(menu)
		tidy(t, s.playerGui["Menu_" .. menu], menu)
		s:tapOn(find(s.playerGui["Menu_" .. menu].Panel, "Cerrar"))
	end
	shop:use("michelabs")
	buy = s.playerGui.Menu_michelabs.Panel.Cuerpo.alitas.Pedir
	s:tapOn(buy) s:tapOn(buy)
	Gui.run(1)
	ok(shop:econ("get", s.player) == 80, "wings for 120 (" .. tostring(shop:econ("get", s.player)) .. " left of 200)")
	ok(s.player:GetAttribute("StreamAntojo") == "🍗" and not s.playerGui.Menu_michelabs.Enabled, "the stream shows them, the window is gone")
	Gui.run(150)
	local eating = s.player:GetAttribute("StreamViewers")
	ok(eating > before * 1.25, "more people watch while eating (" .. before .. " to " .. eating .. ")")
	Gui.run(300)
	ok(s.player:GetAttribute("StreamAntojo") == nil and s.player:GetAttribute("StreamViewers") < eating * 0.9, "until it is over")
	shop:use("michelabs")
	s:tapOn(buy) s:tapOn(buy)
	Gui.run(1)
	ok(shop:econ("get", s.player) == 80 and s.player:GetAttribute("StreamAntojo") == nil, "80 are not enough for a second round")
	local food = s.services.ReplicatedStorage.ComidaRemote
	ok(not food:InvokeServer("pedir", "clamatos", "limonada").ok, "nothing from the restaurant on the other side")
	ok(not food:InvokeServer("pedir", "michelabs", "cerveza").ok, "nothing that is not on the menu")
	t.errors()

	-- the games: from the machine to the money, on the window, played by the bots
	for id in BY do
		t.where("game " .. id)
		s = Stage.new(t.root, Stage.device("iphone16pro"))
		s:hud("StreamHUDv2", "mission hud")
		local list
		shop = Stores.start(s, { saved = had({ seguidores = 960, tel = 1 }), more = function(_, Collection)
			local board = Gui.make("Part", "Records")
			board:SetAttribute("Juego", id)
			list = Gui.make("TextLabel", "Lista")
			list.Parent = board
			Collection:AddTag(board, "ArcadeRecords")
		end })
		shop:use(id)
		gui = s.playerGui.JuegosVentana
		ok(gui.Enabled and gui.Panel.Cuerpo.Juego:FindFirstChild("Inicio") ~= nil, "it opens with its start")
		local function card(name)
			for _, o in gui.Panel.Cuerpo.Juego[name]:GetDescendants() do
				if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then ok(Gui.fits(o), name .. ": no room for \"" .. o.Text .. "\"") end
			end
			for _, n in { "Puntos", "Derecha", "Nombre" } do local o = gui.Panel:FindFirstChild(n, true) ok(o.Text == "" or Gui.fits(o), name .. ": no room for \"" .. o.Text .. "\" at the top") end
		end
		card("Inicio")
		local chat = nil
		for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("Frame") and o.ClipsDescendants then chat = Gui.rect(o) end end
		local win = Gui.rect(gui.Panel)
		ok(win.x >= chat.x + chat.w and win.x + win.w <= Gui.W and win.y >= -Gui.TOP and win.y + win.h <= Gui.H, "next to the chat, not on it")
		local lasted = Stores.playOn(shop, s, id, 400, id == "tacos" and 0 or 0.6)
		ok(gui.Panel.Cuerpo.Juego:FindFirstChild("Fin") ~= nil, string.format("the game ends (after %.0f s)", lasted))
		Gui.run(0.6)
		card("Fin")
		local info = s.require(s.shared.Stores.Goods).GAMES[id]
		local score = s.playing.score
		local due = math.min(info.most, math.floor(score * info.pay))
		-- (at air hockey the player of this test sometimes doesn't get a single one in: then it has to be nothing)
		ok((score > 0 or id == "hockey") and s.player.leaderstats.Feria.Value == due, string.format("%d points pay %d (got %d)", score, due, s.player.leaderstats.Feria.Value))
		ok(s.player:GetAttribute("Jugando") == nil, "and one is not playing any more")
		ok(score < 60 or string.find(list.Text, "1 · Tester77  " .. score, 1, true) ~= nil, "the board on the wall: " .. list.Text)
		-- again, and out in the middle of it
		s:tapOn(gui.Panel.Cuerpo.Juego:FindFirstChild("Otra", true))
		Gui.run(1)
		ok(s.player:GetAttribute("Jugando") == id and not gui.Panel.Cuerpo.Juego:FindFirstChild("Fin"), "OTRA VEZ starts another one")
		s:tapOn(find(gui.Panel, "Cerrar"))
		Gui.run(0.2)
		ok(not gui.Enabled and s.player:GetAttribute("Jugando") == nil and s.walking == true, "the X ends it")
		t.errors()
	end

	-- cheating at the games, and the limit per day
	t.where("cheating")
	s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "mission hud")
	shop = Stores.start(s, { saved = had({ seguidores = 960, tel = 1 }) })
	remote = s.services.ReplicatedStorage.JuegosRemote
	local feria = s.player.leaderstats.Feria
	shop:at(0, 3, 0)
	ok(remote:InvokeServer("empezar", "topos") == nil, "no game without a machine")
	ok(remote:InvokeServer("fin", 1, 400) == nil, "no money without a game")
	local machine = shop.parts.topos.Position
	shop:at(machine.X, machine.Y, machine.Z)
	local ticket = remote:InvokeServer("empezar", "topos").ticket
	Gui.run(1)
	ok(remote:InvokeServer("fin", ticket, 400).pagado == 0, "400 points in a second are not true")
	ok(remote:InvokeServer("fin", ticket, 40) == nil, "a ticket is good once")
	for _, bad in { 0 / 0, -5, "mucho", {} } do
		ticket = remote:InvokeServer("empezar", "topos").ticket
		Gui.run(46)
		ok(remote:InvokeServer("fin", ticket, bad) == nil, "nonsense for points")
	end
	ok(feria.Value == 0, "nothing was paid for any of it (" .. feria.Value .. ")")
	local last
	for _ = 1, 8 do
		ticket = remote:InvokeServer("empezar", "topos").ticket
		Gui.run(46)
		last = remote:InvokeServer("fin", ticket, 480)
	end
	ok(feria.Value == 600 and last.queda == 0, "at most 600 a day (" .. feria.Value .. ")")
	Gui.run(1)
	ok(shop.saved[GOODS]["u_777"] ~= nil, "saved")
	t.errors()

	-- the window fits everywhere
	for _, d in Stage.DEVICES do
		t.where("window on " .. d.name)
		s = Stage.new(t.root, d)
		s:hud("StreamHUDv2", "mission hud")
		shop = Stores.start(s, { owner = true, servers = { "CellConnect" }, clients = { "CellConnect" } })
		local steps = s.playerGui.StreamHUD.PrimerosPasos
		local r = Gui.rect(steps)
		ok(steps.Visible and r.y >= 0 and r.y + r.h <= Gui.H * 0.75 and r.x + r.w <= Gui.W, string.format("the steps have room (%.0f %.0f %.0f %.0f)", r.x, r.y, r.w, r.h))
		for _, o in steps:GetDescendants() do if o:IsA("TextLabel") then ok(Gui.fits(o), "no room for \"" .. o.Text .. "\"") end end
		for _, page in { "celulares", "equipo" } do
			shop:use(page)
			tidy(t, s.playerGui.CellConnectVentana, page)
			s:tapOn(find(s.playerGui.CellConnectVentana.Panel, "Cerrar"))
			ok(not s.playerGui.CellConnectVentana.Enabled, "the X closes it")
		end
		t.errors()
	end
end

return Stores
