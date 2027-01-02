-- TOP in the MENÚ and the boards of the plaza, with the game's own servers (MissionSystem, TopSemana) on a made-up phone. For the
-- tests (check.luau) and the pictures (looks.luau).
local roblox = require("@lune/roblox")
local Stores = require("./stores")
local UDim2, Color3 = roblox.UDim2, roblox.Color3
local PlazaTest = {}
local STORE = "DeCeroAStreamer_Plaza_v1"
local NAMES = { "ElPlebe_Sinaloa", "xX_Kevin_Xx", "La Güera 🔥", "SebastianRamirez2012", "Ana", "MochisGamer", "TheRealChuy", "PrincesaValeria", "Don_Ramon", "MMMMMMMMMMMMMMMMMMMM", "Lalo", "ElCompaJuan", "Sofi", "Beto77", "Karlita" }

-- lists = { carreras = { 31, 22, ... }, dona_siempre = ... }: what the store has; user ids 101, 102, ...
local function saved(week, lists, mine)
	local t = {
		DeCeroAStreamer_Stream_v1 = { u_777 = { seguidores = 960, tel = 2 } }, [STORE] = { u_777 = mine },
		DeCeroAStreamer_v2 = { p_777 = { Origin = "McAllen", Cash = 500, Followers = 960, XP = 0, Donated = lists.mine, DonWeek = week, DonWeekSum = lists.mine } },
	}
	for name, values in lists do
		if type(values) == "table" then
			local scope = name == "dona_siempre" and name or name .. "_s" .. week
			local l = {}
			for i = 1, #values do l["u_" .. (values.me == i and 777 or 100 + i)] = values[i] end
			t[STORE .. "/" .. scope] = l
		end
	end
	return t
end
PlazaTest.FULL = {
	carreras = { 128, 96, 71, 40, 33, 21, 14, 9, 6, 2 }, clips = { 140, 133, 120, 88, 61, 47, 30, 12, 5, 1, me = 4 }, horas = { 151200, 99000, 54000, 30600, 21000, 9000, 7400, 3600, 1500, 300 },
	dona = { 1500, 500, 210, 100, 50, 10 }, dona_siempre = { 12500, 4200, 1500, 1160, 1000, 610, 500, 500, 210, 150, 100, 60, 50, 10 }, mine = 60,
}
-- the week of the made-up phone's clock
local function week(s) return s.require(s.shared.Plaza).week(s.Gui.env().os.time()) end

function PlazaTest.start(s, lists, mine, o)
	o = o or {}
	s.workspace.GetServerTimeNow = function() return s.Gui.env().os.time() end
	local names = {}
	for i, n in NAMES do names[100 + i] = n end
	local shop = Stores.start(s, { saved = saved(week(s), lists, mine), servers = { "TopSemana" }, clients = { "TopSemana" }, map = false, names = names, gifts = o.gifts })
	return shop
end
-- MENÚ, TOP
function PlazaTest.open(s)
	local Gui = s.Gui
	Gui.run(1.2)
	s:tapOn(s.playerGui.HudMenu.MenuTienda)
	Gui.run(0.1)
	s:tapOn(s.playerGui.HudMenu.Menu.TopButton)
	Gui.run(0.2)
	return s.playerGui.TopSemanaVentana
end
-- one of the boards, as it hangs in the plaza (pixels), on a screen
function PlazaTest.board(s, what, w, h)
	local Tablero = s.require(s.shared.Plazuela.Tablero)
	local gui = s.Gui.make("ScreenGui", "Pared")
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90
	gui.Parent = s.playerGui
	local f = s.Gui.make("Frame", "Panel")
	f.Size, f.BackgroundColor3, f.BorderSizePixel = UDim2.fromOffset(w, h), Color3.fromRGB(20, 18, 28), 0
	f.Parent = gui
	local b = (what == "siempre" or what == "semana") and Tablero.donors(f, w, h, what) or Tablero.top(f, w, h, what)
	b:update(777)
	return gui, b
end

PlazaTest.STATES = { top = "carreras", topclips = "clips", tophoras = "horas", topdona = "dona", topnada = "carreras", tablero = "carreras", tableroclips = "clips", tablerohoras = "horas", tableronada = "carreras", muro = "siempre", murosemana = "semana", muronada = "siempre" }
function PlazaTest.look(s, state)
	local empty = string.sub(state, -4) == "nada"
	PlazaTest.start(s, empty and {} or PlazaTest.FULL, not empty and { semana = week(s), carreras = 1, clips = 88, horas = 5400 } or nil)
	s.Gui.run(140)
	if string.sub(state, 1, 3) == "top" then
		local w = PlazaTest.open(s)
		s:tapOn(w.Panel.Cuerpo["Pestana_" .. PlazaTest.STATES[state]])
	elseif string.sub(state, 1, 7) == "tablero" then PlazaTest.board(s, PlazaTest.STATES[state], 770, 590)
	else PlazaTest.board(s, PlazaTest.STATES[state], 1005, 560) end
	s.Gui.run(0.3)
end

---------------------------------------------------------------------
function PlazaTest.check(t)
	local Stage, ok = t.Stage, t.ok
	local Gui = Stage.Gui
	for _, d in Stage.DEVICES do
		for _, how in { "full", "empty" } do
			if not t.mine() then continue end
			t.where("TOP on " .. d.name .. ", " .. how)
			local s = Stage.new(t.root, d)
			s:hud("StreamHUDv2", "HUD menu", "mission hud")
			PlazaTest.start(s, how == "full" and PlazaTest.FULL or {}, how == "full" and { semana = week(s), carreras = 1, clips = 88, horas = 5400 } or nil)
			Gui.run(140)
			local w = PlazaTest.open(s)
			ok(w.Enabled, "the window opens from the MENÚ")
			ok(not s.playerGui.HudMenu.Menu.Visible, "and the MENÚ closes")
			for _, tab in { "carreras", "clips", "horas", "dona" } do
				s:tapOn(w.Panel.Cuerpo["Pestana_" .. tab])
				Gui.run(0.1)
				ok(w.Panel.Cuerpo["Hoja_" .. tab].Visible, "the tab " .. tab)
				Stores.tidy(t, w, tab)
			end
			s:tapOn(w.Panel.Cerrar)
			Gui.run(0.1)
			ok(not w.Enabled, "the X closes it")
			t.errors()
		end
	end

	if t.mine() then
	t.where("what it says")
	local s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "HUD menu", "mission hud")
	PlazaTest.start(s, PlazaTest.FULL, { semana = week(s), carreras = 1, clips = 88, horas = 5400 })
	Gui.run(140)
	local w = PlazaTest.open(s)
	local function says() return w.Panel.Pie.Mensaje.Text end
	local rows = {}
	for _, f in w.Panel.Cuerpo.Hoja_carreras:GetDescendants() do if f.Name == "Fila" then table.insert(rows, f) end end
	ok(#rows == 10, "ten rows")
	ok(rows[1].Nombre.Text == "ElPlebe_Sinaloa" and rows[1].Valor.Text == "128", "the first: " .. rows[1].Nombre.Text .. " " .. rows[1].Valor.Text)
	ok(string.find(says(), "Tú: 1 carrera ganada · te faltan 2 carreras ganadas para el top 10", 1, true), "what is missing: " .. says())
	s:tapOn(w.Panel.Cuerpo.Pestana_clips) Gui.run(0.1)
	ok(string.find(says(), "Tú: 88 clips · vas en el lugar 4 · $300", 1, true), "my place: " .. says())
	s:tapOn(w.Panel.Cuerpo.Pestana_horas) Gui.run(0.1)
	ok(string.find(says(), "Tú: 1 h 3", 1, true), "the hours: " .. says())
	s:tapOn(w.Panel.Cuerpo.Pestana_dona) Gui.run(0.1)
	ok(string.find(says(), "Tú has dado 60 Robux", 1, true), "what I gave: " .. says())
	t.errors()
	end

	-- what the chat and the banners say: a donation, a prize, a coin, a car that was sent away
	for _, name in { "iphone16pro", "iphone16pro-portrait", "android-small", "android-small-portrait", "pc" } do
		if not t.mine() then continue end
		t.where("what the chat says on " .. name)
		local s = Stage.new(t.root, Stage.device(name))
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		PlazaTest.start(s, PlazaTest.FULL)
		Gui.run(20)
		local hud = s.playerGui.StreamHUD
		local function banner(text) -- on the screen now, all of it
			for _, o in hud:GetDescendants() do
				if o:IsA("TextLabel") and string.find(o.Text, text, 1, true) and Gui.shown(o) and o.Parent == hud then
					ok(Gui.fits(o), "no room for the banner \"" .. o.Text .. "\"")
					return true
				end
			end
			return false
		end
		local function said(text) for _, o in t.chat(hud):GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, text, 1, true) then return true end end return false end
		local function quiet() Gui.run(6) end
		local remote = s.game:GetService("ReplicatedStorage").PlazaRemote
		remote:FireAllClients("dono", { i = 4, n = NAMES[#NAMES], r = 500, t = 500 }) Gui.run(0.6)
		ok(banner("cooperó con"), "no banner when somebody gives") ok(said("cooperó con 500 Robux"), "the chat does not say it")
		quiet()
		-- (the whole way, as if Roblox had just been paid)
		local buy = s.services.MarketplaceService.ProcessReceipt
		local answer
		Gui.task.spawn(function() answer = buy({ PlayerId = s.player.UserId, ProductId = 503, PurchaseId = "compra-1" }) end) Gui.run(0.6)
		ok(tostring(answer) == "Enum.ProductPurchaseDecision.PurchaseGranted", "the purchase is not confirmed: " .. tostring(answer))
		ok(banner("GRACIAS POR COOPERAR") and banner("Ya eres PILAR DE ORO"), "no thanks for what I gave")
		ok(said("Tester77 cooperó con 100 Robux"), "the chat does not say what I gave")
		ok(s.player:GetAttribute("Donado") == 160, "what I gave in all: " .. tostring(s.player:GetAttribute("Donado")))
		Gui.task.spawn(function() answer = buy({ PlayerId = s.player.UserId, ProductId = 503, PurchaseId = "compra-1" }) end) Gui.run(0.6)
		ok(s.player:GetAttribute("Donado") == 160, "the same purchase counted twice")
		quiet()
		for _, l in { "carreras", "clips", "horas" } do
			remote:FireClient(s.player, "premio", { lista = l, lugar = 10, feria = 2500, titulo = "ESTRELLA DEL EN VIVO" }) Gui.run(0.6)
			ok(banner("TOP DE LA SEMANA"), "no banner for the prize") ok(said("Lugar 10 en") and said("ESTRELLA DEL EN VIVO"), "the chat does not say what I won")
			quiet()
		end
		for _, kind in { "moneda", "vela", "fuera" } do remote:FireAllClients(kind, { i = 777 }) remote:FireAllClients(kind, { i = 5 }) quiet() end
		remote:FireAllClients("premio", { lista = "nada", lugar = 1 }) remote:FireAllClients("dono") remote:FireAllClients("nada", {}) Gui.run(1)
		t.errors()
	end

	-- whoever drives goes on steering, whatever the phone and whichever hand steers
	for _, d in Stage.DEVICES do
		if d.mouse then continue end
		for _, side in { "izquierda", "derecha" } do
			if not t.mine() then continue end
			t.where("driving on " .. d.name .. ", steering with the " .. side)
			local s = Stage.new(t.root, d)
			s:hud("StreamHUDv2", "HUD menu", "mission hud")
			PlazaTest.start(s, PlazaTest.FULL)
			s:drive({ ride = "Raptor", state = { speed = 30, forward = 30 } })
			s.player:SetAttribute("Controles", "lado=" .. side)
			Gui.run(140)
			local w = PlazaTest.open(s)
			ok(w.Enabled, "it opens while one drives")
			local p, q = Gui.rect(w.Panel), s.controls.rects
			local function over(r) return p.x < r.x + r.w and r.x < p.x + p.w and p.y < r.y + r.h and r.y < p.y + p.h end
			local pad = Gui.rect(s.controls.steerPad)
			ok(not over(pad), string.format("the window lies on the steering button (%.0f..%.0f and %.0f..%.0f)", p.x, p.x + p.w, pad.x, pad.x + pad.w))
			local thumb = s:finger(pad.x + pad.w * 0.95, pad.y + pad.h / 2)
			Gui.run(0.4)
			ok(s.car.input.steer > 0.5, "the steering does not answer: " .. s.car.input.steer)
			s:lift(thumb)
			local on = s:finger(p.x + p.w * 0.5, p.y + p.h - 4)
			Gui.run(0.4)
			ok(s.car.input.gas == 0 and s.car.input.brake == 0 and s.car.input.steer == 0, "a finger on the window drives: " .. s.car.input.gas .. " " .. s.car.input.brake .. " " .. s.car.input.steer)
			s:lift(on)
			Stores.tidy(t, w, "while driving")
			s:tapOn(w.Panel.Cerrar)
			Gui.run(0.2)
			ok(not w.Enabled, "and closes")
			local g = Gui.rect(s.controls.pad)
			local finger = s:finger(g.x + q.Gas.x + q.Gas.w / 2, g.y + q.Gas.y + q.Gas.h * 0.4)
			Gui.run(0.4)
			ok(s.car.input.gas == 1, "the gas answers again: " .. tostring(s.car.input.gas))
			s:lift(finger)
			t.errors()
		end
	end

	for _, q in { { "carreras", 770, 590 }, { "clips", 770, 590 }, { "horas", 770, 590 }, { "siempre", 1005, 560 }, { "semana", 1005, 560 } } do
		for _, how in { "full", "empty" } do
			if not t.mine() then continue end
			t.where("board " .. q[1] .. " " .. how)
			local s = Stage.new(t.root, Stage.device("pc"))
			s:hud("StreamHUDv2")
			PlazaTest.start(s, how == "full" and PlazaTest.FULL or {})
			Gui.run(140)
			local gui = PlazaTest.board(s, table.unpack(q))
			for _, o in gui:GetDescendants() do
				if (o:IsA("TextLabel")) and o.Text ~= "" and Gui.shown(o) then ok(Gui.fits(o), "no room for \"" .. o.Text .. "\"") end
			end
			t.errors()
		end
	end
end

return PlazaTest
