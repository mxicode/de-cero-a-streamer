-- The horse races on made-up phones: the real `vehicle client` with a horse in it, the real race client (src/client/Carril) and
-- its screen. The track itself (doors, people, the horse of the house) has stand-ins: cloud/races.luau has the real ones.
-- Part `carril` of check.luau; Races.STATES also serve the pictures (STATE=carrilcajon,carrillisto,... of looks.luau).
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Stage = require("./stage")
local Gui = Stage.Gui
local Vector3 = roblox.Vector3
local Races = {}

local nothing = function() end
Stage.standIn.Grounds = function(self)
	self.grounds = {}
	return { new = function() return setmetatable({}, { __index = function(_, k) return function(_, ...) table.insert(self.grounds, k) end end }) end }
end
Stage.standIn.Rival = function() return { new = function() return { move = nothing, destroy = nothing } end } end -- (no body, but the bar has to count it)

-- s = a Stage with the stream panel; the horse stands behind the gate
function Races.start(s, opt)
	opt = opt or {}
	local RS = s.services.ReplicatedStorage
	local remote = Gui.make("RemoteEvent", "CarrilRemote")
	remote.OnClientEvent, remote.Parent = Gui.Signal(), RS
	s.race, s.told = remote, {}
	remote.FireServer = function(_, ...) table.insert(s.told, { ... }) end
	s.estado = Gui.make("Folder", "CarrilEstado")
	s.estado.Parent = RS
	s.workspace.GetServerTimeNow = function() return Gui.clock end
	s.services.Players.GetPlayerByUserId = function(_, id) return id == s.player.UserId and s.player or nil end
	s.camera.CFrame, s.camera.FieldOfView, s.camera.CameraType = Gui.CFrame.new(880, 12, 663), 70, roblox.Enum.CameraType.Custom
	s:drive({ ride = opt.ride or "Caballo", mods = opt.mods or { NitroPower = 1.32, NitroTime = 3, NitroNivel = 1 }, state = { speed = 0, forward = 0 } })
	s.car.place = function(c, cf) c.chassis.CFrame = cf end
	s.car.chassis.CFrame = Gui.CFrame.lookAlong(Vector3.new(opt.x or 860, 1.65, 663), Vector3.new(-1, 0, 0))
	s.run, s.show = s.script("src/client/Carril.client.luau", "\nreturn race, screen")
	s.Carril = s.require(s.shared.Carril)
	Gui.run(0.3)
	return s
end
-- what the server says: c = who stands where
function Races.say(s, state, t, rival, c)
	s.said = { s = state, t = t, n = 1, c = c or { 0, 0, state ~= "libre" and 777 or 0, 0, 0, 0 }, r = rival and { id = rival, lado = "McAllen", t = s.Carril.RIVALS[rival].time, c = 4 } or nil }
	s.estado:SetAttribute("Estado", serde.encode("json", s.said))
	Gui.run(0.05)
end
function Races.count(s, what) local n = 0 for _, e in s.told do if e[1] == what then n += 1 end end return n end
function Races.last(s, what) for i = #s.told, 1, -1 do if s.told[i][1] == what then return s.told[i] end end return nil end
-- rides into the gate, the way a player does
function Races.enter(s)
	s.car.chassis.CFrame = Gui.CFrame.lookAlong(Vector3.new(838, 1.65, 663), Vector3.new(-1, 0, 0))
	s.car.sim.forward = 12
	Gui.run(2)
end
-- runs for so many seconds, `speed` studs per second
function Races.gallop(s, seconds, speed)
	s.car.sim.forward, s.car.sim.speed = speed, speed
	for _ = 1, math.floor(seconds * 60 + 0.5) do
		s.car.chassis.CFrame += Vector3.new(-speed / 60, 0, 0)
		Gui.run(1 / 60, 1 / 60)
	end
end
Races.RESULTS = {
	gana = { n = 1, lugar = 1, de = 2, tiempo = 14.18, gano = true, filas = { { "Tester77", 14.18, 3 }, { "La Chancla", 15.33, 4 } }, contra = "La Chancla", cuerpos = "7 cuerpos", largo = 7.31, foto = false, mejor = 14.18, premio = 100, primera = true, sigue = 2 },
	pierde = { n = 1, lugar = 2, de = 2, tiempo = 14.61, gano = false, filas = { { "El Churro", 14.35, 4 }, { "Tester77", 14.61, 3 } }, contra = "El Churro", cuerpos = "un cuerpo y medio", largo = -1.62, foto = false, mejor = 14.18, sigue = 2 },
	nariz = { n = 1, lugar = 1, de = 2, tiempo = 12.94, gano = true, filas = { { "Tester77", 12.94, 3 }, { "El Tamarindo", 12.95, 4 } }, contra = "El Tamarindo", cuerpos = "una nariz", largo = 0.04, foto = true, mejor = 12.94, record = true, premio = 300, primera = true, sigue = 5 },
	estrella = { n = 1, lugar = 1, de = 2, tiempo = 8.47, gano = true, filas = { { "Tester77", 8.47, 3 }, { "El Consentido", 10.02, 4 } }, contra = "El Consentido", cuerpos = "un titipuchal de cuerpos", largo = 9.9, mejor = 8.47, record = true, semana = true, premio = 1200, primera = true, sigue = 7, todos = true },
	varios = { n = 1, lugar = 5, de = 6, tiempo = 14.61, gano = false, filas = {}, contra = "Alejandro_el_mas_rapido", cuerpos = "9 cuerpos", largo = -8.62, mejor = 14.18, sigue = 2 },
	nada = { n = 1, gano = false, de = 2, filas = { { "La Chancla", 15.3, 4 } } },
}
-- the thumb on ARRE (a computer has keys)
local function gas(s)
	local r = s.controls.rects.Gas
	if s.device.mouse then s.keys[roblox.Enum.KeyCode.W] = true else s.thumb = s:finger(r.x + r.w / 2, r.y + r.h / 2) end
end
local function off(s)
	if s.device.mouse then s.keys[roblox.Enum.KeyCode.W] = nil else s:lift(s.thumb) end
end
Races.gas, Races.off = gas, off
-- the whole way up to a moment: "cajon", "listo", "sale", "corre", "falso", "meta" or one of RESULTS
function Races.till(s, moment)
	if moment == "libre" then return end
	Races.enter(s)
	if moment == "entra" then return end
	Races.say(s, "espera", Gui.clock + 3.6, 1)
	Gui.run(0.5)
	if moment == "cajon" then return end
	Races.say(s, "listos", Gui.clock + 1, 1)
	Gui.run(0.4)
	if moment == "listo" then return end
	if moment == "falso" then gas(s) end
	Gui.run(0.65)
	Races.say(s, "corre", s.said.t, 1)
	if moment == "falso" then return end
	gas(s)
	Races.gallop(s, 0.5, 20)
	if moment == "sale" then return end
	if moment == "atras" then Races.gallop(s, 1, 24) Races.gallop(s, 1.5, 36) return end -- (three seconds gone, La Chancla is ahead)
	Races.gallop(s, 7, 46)
	if moment == "corre" then return end
	while s.run.mode == "corre" do Races.gallop(s, 0.1, 47) end
	off(s)
	Gui.run(0.3)
	if moment == "meta" then return end
	Races.say(s, "foto", Gui.clock + 4, 1)
	local r = Races.RESULTS[moment]
	s.race.OnClientEvent:Fire("resultado", r)
	if r.tiempo then s.streamRemote.OnClientEvent:Fire({ tipo = "juego", juego = "carrera", gano = r.gano, record = r.record, seguidores = r.gano and 4 or 2 }) end
	s.car.sim.forward, s.car.sim.speed = 0, 0
	Gui.run(moment == "nariz" and 2.9 or 1.3)
end
-- pictures: carril = racing, carrilcajon, carrillisto, carrilsale, carrilfalso, carrilmeta, carrilgana, carrilpierde, ...
function Races.look(s, state)
	s.player:SetAttribute("CarrilVencidos", "")
	Races.start(s)
	Races.till(s, state == "carril" and "corre" or string.sub(state, 7))
	if state == "carriltelon" then s.race.OnClientEvent:Fire("telon", true) Gui.run(0.4) end
end

---------------------------------------------------------------------
-- The checks: t = { root, ok, where, errors, mine, chat = the chat of the stream panel, rect, overlap }
---------------------------------------------------------------------
function Races.check(t)
	local ok, rect, overlap = t.ok, t.rect, t.overlap
	local NAMES = { "Barra", "Aviso", "Tarjeta" }
	local function toastOf(s)
		for _, root in { s.playerGui.VehicleHUD, s.playerGui.MissionMessages } do
			for _, o in root:GetDescendants() do if o.Name == "Toast" and o:IsA("TextLabel") then return o end end
		end
		return nil
	end
	-- nothing of the race on top of anything else, at any moment
	local function clean(s, moment, want)
		local d, hud, c = s.device, s.playerGui.StreamHUD, s.controls
		local mine = {}
		for _, n in NAMES do local o = s.playerGui.CarrilHUD[n] if o.Visible then mine[n] = rect(o) end end
		for _, n in string.split(want, "+") do if n ~= "" then ok(mine[n] ~= nil, moment .. ": " .. n .. " does not show") end end
		for n in mine do ok(string.find(want, n, 1, true) ~= nil, moment .. ": " .. n .. " shows too") end
		local things = { ["the chat"] = rect(t.chat(hud)), ["the panel"] = rect(hud:GetChildren()[2]), ["MENÚ"] = rect(s.playerGui.HudMenu.MenuTienda) }
		if not d.mouse then
			for name, b in c.buttons do if b.button.Visible then things[name] = rect(b.button) end end
			for name, b in c.small do things[name] = rect(b.button) end
			things.BAJAR, things.steering = rect(c.exitButton), rect(c.steerPad)
		end
		things["the name of the game"] = rect(hud:GetChildren()[1])
		local mission = s.playerGui:FindFirstChild("MissionHUD")
		if mission and mission.Status.Visible and not mine.Tarjeta then things["the mission"], things["the clock of the mission"] = rect(mission.Status), rect(mission.Timer) end
		for n, r in mine do
			ok(r.x >= 0 and r.y >= 0 and r.x + r.w <= Gui.W + 0.5 and r.y + r.h <= Gui.H + 0.5, string.format("%s: %s leaves the screen (%.0f %.0f %.0f %.0f)", moment, n, r.x, r.y, r.w, r.h))
			for other, q in things do
				local x, y = overlap(r, q)
				-- (the lines of a mission touch the name of the game as well: there the card may too)
				local room = string.find(moment, "mission") and other == "the name of the game" and 6 or 0.5
				ok(x <= 0.5 or y <= room, string.format("%s: %s is on top of %s (%.0f x %.0f)", moment, n, other, x, y))
			end
			for other, q in mine do
				if n < other then local x, y = overlap(r, q) ok(x <= 0 or y <= 0, moment .. ": " .. n .. " is on top of " .. other) end
			end
			-- the gauges: only the card on the smallest phones may reach them
			local x, y = overlap(r, rect(s.dash.frame))
			ok(x <= 0 or y <= (n == "Tarjeta" and Gui.H < 330 and 50 or 0), string.format("%s: %s is on top of the gauges (%.0f)", moment, n, y))
		end
		return mine
	end

	for _, d in Stage.DEVICES do
		for i, choice in { "tamano=normal;lado=izquierda", "tamano=grande;lado=derecha", "tamano=chico;lado=izquierda" } do
			if d.mouse and i > 1 or not t.mine() then continue end
			t.where("carril " .. d.name .. " " .. choice)
			local s = Stage.new(t.root, d)
			s.player:SetAttribute("Controles", choice)
			s.player:SetAttribute("CarrilVencidos", "chancla")
			s:hud("StreamHUDv2", "HUD menu", "mission hud")
			Races.start(s)
			Gui.run(0.5)
			clean(s, "outside", "")
			Races.enter(s)
			Races.say(s, "espera", Gui.clock + 3.6, 1)
			Gui.run(0.5)
			local mine = clean(s, "waiting", "Aviso")
			ok(s.show.big.Text == "SALIMOS EN 4", "waiting: says " .. s.show.big.Text)
			ok(Races.count(s, "listo") >= 1 and Races.last(s, "listo")[2] == 3, "the server did not hear that I stand in stall 3")
			Races.say(s, "listos", Gui.clock + 1, 1)
			Gui.run(0.5)
			clean(s, "ready", "Aviso")
			Gui.run(0.55)
			Races.say(s, "corre", s.said.t, 1)
			Races.gas(s)
			Races.gallop(s, 0.5, 20)
			clean(s, "off", "Barra+Aviso")
			Races.gallop(s, 1, 40)
			mine = clean(s, "racing", "Barra")
			local was = mine.Barra and mine.Barra.y
			-- it counts everybody, with a circle for each that stays inside the bar
			local function bar(n, moment)
				local b, seen = rect(s.playerGui.CarrilHUD.Barra), 0
				for _, m in s.show.marks do
					if m.frame.Visible then
						seen += 1
						local r = rect(m.frame)
						ok(r.x >= b.x and r.y >= b.y and r.x + r.w <= b.x + b.w and r.y + r.h <= b.y + b.h, string.format("%s: the circle of stall %d leaves the bar", moment, m.lane))
					end
				end
				ok(seen == n and string.match(s.show.place.Text, "^%d° de (%d)$") == tostring(n), string.format("%s: %d circles and \"%s\" for %d horses", moment, seen, s.show.place.Text, n))
				return tonumber(string.match(s.show.place.Text, "^%d"))
			end
			bar(2, "racing")
			-- six riders, two of them ahead
			local here, where = s.car.chassis.CFrame.Position, { [801] = 9, [802] = -4, [803] = 30, [804] = -12, [805] = 55 }
			s.services.Players.GetPlayerByUserId = function(_, id)
				if not where[id] then return id == s.player.UserId and s.player or nil end
				return { Character = { FindFirstChildOfClass = function() return { SeatPart = { Position = here + Vector3.new(where[id], 0, 0) } } end } }
			end
			Races.say(s, "corre", s.said.t, nil, { 801, 802, 777, 803, 804, 805 })
			ok(bar(6, "six riders") == 3, "six riders, two ahead: " .. s.show.place.Text)
			Races.say(s, "corre", s.said.t, 1)
			-- a mission says something at the same time: the race goes underneath
			s.missionEvent.OnClientEvent:Fire("status", "Lleva la mercancía al Auto Center del Valle (2/3)") s.missionEvent.OnClientEvent:Fire("timer", 95)
			Gui.run(0.1)
			mine = clean(s, "racing in a mission", "Barra")
			ok(mine.Barra and mine.Barra.y > was, "the clock of the race did not make room for the mission")
			-- (the rest of the way in one jump)
			s.car.chassis.CFrame += Vector3.new(-(s.run.far < 500 and 540 - s.run.far or 0), 0, 0)
			for _ = 1, 40 do if s.run.mode == "corre" then Races.gallop(s, 0.1, 47) end end
			Races.off(s)
			Gui.run(0.3)
			clean(s, "over the line", "Aviso")
			ok(Races.count(s, "meta") == 1, "the server heard of the line " .. Races.count(s, "meta") .. " times")
			s.playerGui.MissionHUD.Status.Visible, s.playerGui.MissionHUD.Timer.Visible = false, false
			s.car.sim.forward, s.car.sim.speed = 0, 0
			for _, name in { "gana", "pierde", "nariz", "estrella", "varios", "nada" } do
				Races.say(s, "foto", Gui.clock + 4, 1)
				s.race.OnClientEvent:Fire("resultado", Races.RESULTS[name])
				Gui.run(name == "nariz" and 2.7 or 1.2)
				mine = clean(s, name, "Tarjeta")
				if name == "gana" then
					s.missionEvent.OnClientEvent:Fire("status", "Lleva la mercancía al Auto Center del Valle (2/3)") s.missionEvent.OnClientEvent:Fire("timer", 95)
					Gui.run(0.1)
					local card = clean(s, "gana in a mission", "Tarjeta").Tarjeta
					for _, n in { "Status", "Timer" } do -- (there is no room for both: the card hides it)
						local o = rect(s.playerGui.MissionHUD[n])
						ok(o.x >= card.x - 1 and o.y >= card.y and o.x + o.w <= card.x + card.w + 1 and o.y + o.h <= card.y + card.h, "the " .. n .. " of a mission sticks out behind the card")
					end
					s.playerGui.MissionHUD.Status.Visible, s.playerGui.MissionHUD.Timer.Visible = false, false
					mine = clean(s, name, "Tarjeta")
				end
				for _, b in { "Revancha", "Cerrar" } do
					local r = rect(s.show.tarjeta[b])
					ok(r.w >= 40 and r.h >= 40, string.format("%s: %s is only %.0f x %.0f", name, b, r.w, r.h))
					ok(mine.Tarjeta and r.x >= mine.Tarjeta.x and r.x + r.w <= mine.Tarjeta.x + mine.Tarjeta.w and r.y + r.h <= mine.Tarjeta.y + mine.Tarjeta.h, name .. ": " .. b .. " is not on the card")
				end
			end
			t.errors()
		end
	end

	-- the buttons of the card, hints and banners that wait, the pedals under it
	if not t.mine() then return end
	local function fresh(origin)
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		s.player:SetAttribute("Origin", origin or "McAllen")
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		return Races.start(s)
	end
	t.where("carril, hints")
	local s = fresh()
	local hint = toastOf(s)
	ok(hint.Visible and string.find(hint.Text, "Desliza") ~= nil, "on the horse: no hint how to steer")
	Races.enter(s)
	ok(not hint.Visible, "the hint is still there in the gate")
	s.vehicleEvent.OnClientEvent:Fire("toast", "Mensaje del servidor")
	Gui.run(0.1)
	hint = toastOf(s)
	ok(hint.Visible and hint.Text == "Mensaje del servidor", "a message of the server does not show during a race")
	for _, n in { "Barra", "Aviso" } do
		local o = s.playerGui.CarrilHUD[n]
		if o.Visible then local x, y = overlap(rect(o), rect(hint)) ok(x <= 0 or y <= 0, "the message is on top of " .. n) end
	end
	Gui.run(4.2)
	ok(not hint.Visible, "the message does not go away")
	Races.say(s, "listos", Gui.clock + 1, 1) Gui.run(1.05) Races.say(s, "corre", s.said.t, 1) Races.gas(s)
	Races.gallop(s, 1, 20)
	s.streamRemote.OnClientEvent:Fire({ tipo = "donacion", monto = 25 })
	Gui.run(0.4)
	local don
	for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "donó") then don = o end end
	if ok(don ~= nil and don.Visible, "a donation does not show during a race") then
		for _, n in { "Barra", "Aviso" } do local x, y = overlap(rect(s.playerGui.CarrilHUD[n]), rect(don)) ok(x <= 0 or y <= 0, "the donation is on top of " .. n) end
	end
	while s.run.mode == "corre" do Races.gallop(s, 0.1, 47) end
	Races.off(s)
	ok(not toastOf(s).Visible, "a hint during the race")
	Races.say(s, "foto", Gui.clock + 4, 1)
	s.race.OnClientEvent:Fire("resultado", Races.RESULTS.gana)
	s.car.sim.forward, s.car.sim.speed = 0, 0
	s.streamRemote.OnClientEvent:Fire({ tipo = "nivel", nivel = 2, titulo = "Conocido" })
	s.vehicleEvent.OnClientEvent:Fire("toast", "Otro mensaje")
	Gui.run(1.3)
	local card, level = s.show.tarjeta, nil
	for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "SUBISTE") then level = o end end
	ok(card.Visible and not level.Visible and not toastOf(s).Visible, "something shows behind the card")
	-- a finger on the card does not press what is below, one on ARRE does
	local r = rect(card)
	local f = s:finger(r.x + r.w / 2, r.y + 20) Gui.run(0.1)
	ok((s.car.input.gas or 0) == 0 and math.abs(s.car.input.steer or 0) < 0.01, "a finger on the card drives")
	s:lift(f)
	Races.gas(s) Gui.run(0.2)
	ok((s.car.input.gas or 0) > 0.9, "ARRE does not work while the card is there")
	Races.off(s) Gui.run(0.1)
	-- closing it sends nothing; then what had to wait comes
	s:tapOn(card.Cerrar) Gui.run(0.1)
	ok(not card.Visible and Races.count(s, "otra") == 0, "closing the card: " .. (card.Visible and "it is still there" or "it asked for another race"))
	Gui.run(0.5)
	ok(level.Visible, "the new level never shows")
	Gui.run(1.4)
	hint = toastOf(s)
	ok(hint.Visible, "what had to wait never comes")
	local said = {}
	for _ = 1, 200 do Gui.run(0.1) if hint.Visible and not table.find(said, hint.Text) then table.insert(said, hint.Text) end end
	ok(#said >= 2 and string.find(table.concat(said, "|"), "Desliza") ~= nil and table.find(said, "Otro mensaje") ~= nil, "what had to wait: " .. table.concat(said, " | "))
	ok(not level.Visible, "the new level does not go away")
	t.errors()

	t.where("carril, REVANCHA")
	s = fresh("Mochis")
	Races.till(s, "falso")
	ok(s.show.big.Text == "¡SALIDA EN FALSO!", "false start: says " .. s.show.big.Text)
	Races.off(s)
	s.race.OnClientEvent:Fire("resultado", Races.RESULTS.pierde)
	for _ = 1, 100 do if not s.show.tarjeta.Visible then Gui.run(0.05) end end
	s:tapOn(s.show.tarjeta.Revancha)
	ok(s.show.tarjeta.Visible and Races.count(s, "otra") == 0, "a tap in the moment the card comes up counts")
	Gui.run(0.6)
	s:tapOn(s.show.tarjeta.Revancha) Gui.run(0.1)
	ok(not s.show.tarjeta.Visible and Races.count(s, "otra") == 1, "REVANCHA: asked " .. Races.count(s, "otra") .. " times")
	s.race.OnClientEvent:Fire("alCajon", 2)
	Gui.run(0.5)
	ok(s.playerGui.CarrilTelon.Enabled, "no curtain on the way back to the gate")
	Gui.run(1.5)
	ok(not s.playerGui.CarrilTelon.Enabled and s.run.lane == 2 and s.run.mode == "cajon", "not back in the gate: " .. s.run.mode)
	local x = s.car.chassis.CFrame.Position
	ok(math.abs(x.Z - s.Carril.LANES[2]) < 0.1, "not in the middle of stall 2")
	-- it closes by itself
	s.race.OnClientEvent:Fire("resultado", Races.RESULTS.pierde)
	Gui.run(3)
	ok(s.show.tarjeta.Visible, "no card")
	Gui.run(s.Carril.REVENGE)
	ok(not s.show.tarjeta.Visible and Races.count(s, "otra") == 1, "the card does not close by itself")
	t.errors()

	-- getting off: hints for the horse are no longer of use
	t.where("carril, getting off")
	s = fresh()
	Races.enter(s)
	s:getOff()
	Gui.run(1)
	ok(Races.count(s, "fuera") + Races.count(s, "sale") == 1, "getting off in the gate: the server does not know")
	s.show:say(nil)
	Gui.run(4)
	ok(not (toastOf(s) and toastOf(s).Visible), "on foot a hint how to ride")
	t.errors()

	-- wheels have no business here
	t.where("carril, on the motorcycle")
	s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "HUD menu", "mission hud")
	Races.start(s, { ride = "Moto", x = 826 })
	s.model.Seat.Position = Vector3.new(826, 3, 663)
	Gui.run(1)
	ok(s.show.aviso.Visible and s.show.big.Text == "AQUÍ CORREN CABALLOS", "on the motorcycle in the gate: " .. s.show.big.Text)
	ok(s.run.mode == "libre", "the motorcycle may race")
	t.errors()
end

return Races
