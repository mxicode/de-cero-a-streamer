-- The drag races on made-up phones: the real `vehicle client` with a car in it, the real race client (src/client/Arrancones), its
-- screen with the time slip, and the real rival of the house (only its car has no body). Lights, people and sounds of the strip
-- have a stand-in: cloud/strip.luau has the real ones.
-- Part `arrancones` of check.luau; Strips.STATES also serve the pictures (STATE=arrlinea,arrambar,... of looks.luau).
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Stage = require("./stage")
local Races = require("./races")
local Gui = Stage.Gui
local Vector3 = roblox.Vector3
local Strips = {}
local EAST = Vector3.new(1, 0, 0)

local nothing = function() end
Stage.standIn.Car = function()
	return { Folder = "ArranconesCarrera", paint = nothing, new = function() return { data = { front = 7, back = 7 }, away = 10, move = nothing, fade = nothing, throw = nothing, destroy = nothing } end }
end
Stage.standIn.Strip = function(self)
	self.strip = { said = {} }
	local real = self.real(self.shared.Arranque.Strip)
	return { upper = real.upper, new = function()
		return {
			update = function(_, _, s) self.strip.last = s end, cheer = function() table.insert(self.strip.said, "cheer") end, click = function() table.insert(self.strip.said, "click") end,
			next = function(_, rival, won, star) self.strip.rival, self.strip.won, self.strip.star = rival, won, star end,
		}
	end }
end

-- s = a Stage with the stream panel; the car stands on the way in
function Strips.start(s, opt)
	opt = opt or {}
	local RS = s.services.ReplicatedStorage
	local remote = Gui.make("RemoteEvent", "ArranconesRemote")
	remote.OnClientEvent, remote.Parent = Gui.Signal(), RS
	s.race, s.told = remote, {}
	remote.FireServer = function(_, ...) table.insert(s.told, { ... }) end
	s.estado = Gui.make("Folder", "ArranconesEstado")
	s.estado.Parent = RS
	s.workspace.GetServerTimeNow = function() return Gui.clock end
	s.services.Players.GetPlayerByUserId = function(_, id) return id == s.player.UserId and s.player or nil end
	s.camera.CFrame, s.camera.FieldOfView, s.camera.CameraType = Gui.CFrame.new(425, 12, 465), 70, roblox.Enum.CameraType.Custom
	if not opt.same then s:drive({ ride = opt.ride or "Moto", mods = opt.mods or { NitroPower = 1.32, NitroTime = 3, NitroNivel = 1 }, state = { speed = 0, forward = 0, groundY = -1.6, shell = { front = -7 } } }) end
	s.car.place = function(c, cf) c.chassis.CFrame = cf end
	s.car.chassis.CFrame = Gui.CFrame.lookAlong(Vector3.new(opt.x or 425, 2, opt.z or 420), opt.look or Vector3.new(0, 0, 1))
	s.run, s.show, s.house = s.script("src/client/Arrancones.client.luau", "\nreturn run, screen, house")
	s.A = s.require(s.shared.Arrancones)
	Gui.run(0.3)
	return s
end
-- what the server says: c = who stands where, e = lanes with a red light
function Strips.say(s, state, t, rival, c, e)
	s.said = { s = state, t = t, n = 1, c = c or { 0, state ~= "libre" and 777 or 0, 0, 0 }, r = rival and { id = rival, lado = "McAllen", t = s.A.RIVALS[rival].time, c = 3 } or nil, e = e }
	s.estado:SetAttribute("Estado", serde.encode("json", s.said))
	Gui.run(0.05)
end
function Strips.count(s, what) local n = 0 for _, e in s.told do if e[1] == what then n += 1 end end return n end
function Strips.last(s, what) for i = #s.told, 1, -1 do if s.told[i][1] == what then return s.told[i] end end return nil end
-- drives up to the line in lane 2, the way a player does
function Strips.enter(s)
	s.car.chassis.CFrame = Gui.CFrame.lookAlong(Vector3.new(443, 2, 466), EAST)
	s.car.sim.forward = 12
	Gui.run(2)
	s.car.sim.forward = 0
end
function Strips.drive(s, seconds, speed)
	s.car.sim.forward, s.car.sim.speed = speed, speed
	for _ = 1, math.floor(seconds * 60 + 0.5) do
		s.car.chassis.CFrame += Vector3.new(speed / 60, 0, 0)
		Gui.run(1 / 60, 1 / 60)
	end
end
local ME = { nombre = "Tester77", react = 0.214, pies = 2.318, mitad = 5.904, t = 10.482, v = 82, roja = nil }
local function me(t, more)
	local out = table.clone(ME)
	local k = (t - ME.react) / (ME.t - ME.react)
	out.pies, out.mitad, out.t = ME.react + (ME.pies - ME.react) * k, ME.react + (ME.mitad - ME.react) * k, t
	for a, b in more or {} do out[a] = b end
	return out
end
Strips.RESULTS = {
	gana = { n = 1, lugar = 1, de = 2, gano = true, yo = me(12.38, { pies = 2.836, mitad = 6.942, v = 48 }), contra = { nombre = "La Pulga", react = 0.48, pies = 3.373, mitad = 7.7, t = 13.166, v = 48 }, rival = 1, carros = "3 carros", mejor = 12.38, premio = 150, primera = true, sigue = 2 },
	pierde = { n = 1, lugar = 2, de = 2, gano = false, yo = me(12.03), contra = { nombre = "La Cafetera", react = 0.4, pies = 3.17, mitad = 7.06, t = 11.8, v = 55 }, rival = 2, carros = "carro y medio", mejor = 11.604, sigue = 2 },
	roja = { n = 1, lugar = 2, de = 2, gano = false, yo = me(12.03, { roja = true, react = 0 }), contra = { nombre = "La Cafetera", react = 0.4, pies = 3.17, mitad = 7.06, t = 11.8, v = 55 }, rival = 2, carros = "carro y medio", mejor = 11.604, sigue = 2 },
	foto = { n = 1, lugar = 1, de = 2, gano = true, yo = me(9.281), contra = { nombre = "La Consentida", react = 0.22, pies = 2.27, mitad = 5.34, t = 9.288, v = 64 }, rival = 4, carros = "un pelito", foto = true, mejor = 9.281, record = true, premio = 400, primera = true, sigue = 5 },
	estrella = { n = 1, lugar = 1, de = 2, gano = true, yo = me(4.612, { v = 283, pies = 1.5, mitad = 2.9 }), contra = { nombre = "La Chuparrosa", react = 0.18, pies = 1.64, mitad = 3.34, t = 5.1, v = 155 }, rival = 7, carros = "un titipuchal de carros", mejor = 4.612, record = true, semana = true, premio = 1500, primera = true, sigue = 7, todos = true },
	varios = { n = 1, lugar = 4, de = 4, gano = false, yo = me(12.03), contra = { nombre = "Alejandro_el_mas_rapido", react = 0.18, pies = 1.72, mitad = 3.52, t = 5.4, v = 146 }, carros = "un titipuchal de carros", mejor = 11.604, sigue = 2 },
	nada = { n = 1, gano = false, de = 2, yo = { nombre = "Tester77" }, contra = { nombre = "La Pulga", react = 0.48, pies = 3.373, mitad = 7.7, t = 13.166, v = 48 }, rival = 1 },
	lleno = { n = 1, lugar = 1, de = 2, gano = true, yo = me(5.9), contra = { nombre = "El Alacrán", react = 0.2, pies = 2.04, mitad = 4.4, t = 6.9, v = 110 }, rival = 6, carros = "3 carros", mejor = 5.5, premio = 0, queda = 0, sigue = 6, todos = true },
}
local gas, off = Races.gas, Races.off
-- the whole way up to a moment: "entra", "linea", "listo", "ambar", "verde", "corre", "atras", "roja", "perfecta", "dormido", "meta" or
-- one of RESULTS
function Strips.till(s, moment)
	if moment == "libre" then return end
	Strips.enter(s)
	if moment == "entra" then return end
	Strips.say(s, "espera", Gui.clock + 3.6, 1)
	Gui.run(0.5)
	if moment == "linea" then return end
	if moment == "quema" then gas(s) Gui.run(0.9) return end
	Strips.say(s, "listos", Gui.clock + 3.4, 1)
	Gui.run(1)
	if moment == "listo" then return end
	while s.said.t - Gui.clock > 0.85 do Gui.run(1 / 60, 1 / 60) end
	if moment == "roja" then gas(s) end
	Gui.run(0.1)
	if moment == "ambar" or moment == "roja" then return end
	while s.said.t - Gui.clock > 0 do Gui.run(1 / 60, 1 / 60) end
	Strips.say(s, "corre", s.said.t, 1)
	if moment == "verde" then return end
	if moment == "dormido" then Gui.run(0.95) end
	gas(s)
	Strips.drive(s, 0.3, 14)
	if moment == "perfecta" or moment == "dormido" then return end
	if moment == "atras" then Strips.drive(s, 3, 9) return end -- (La Pulga is ahead)
	Strips.drive(s, 1.5, 24)
	Strips.drive(s, 5, 62)
	if moment == "corre" then return end
	while s.run.mode == "corre" do Strips.drive(s, 0.1, 76) end
	off(s)
	Gui.run(0.3)
	if moment == "meta" then return end
	Strips.say(s, "foto", Gui.clock + 4, 1)
	local r = Strips.RESULTS[moment]
	s.race.OnClientEvent:Fire("resultado", r)
	if r.yo.t then s.streamRemote.OnClientEvent:Fire({ tipo = "juego", juego = "arrancon", gano = r.gano, record = r.record, seguidores = r.gano and 4 or 2 }) end
	s.car.sim.forward, s.car.sim.speed = 0, 0
	Gui.run(moment == "foto" and 2.9 or 1.3)
end
-- pictures: arrlinea, arrquema, arrlisto, arrambar, arrverde, arrcorre, arratras, arrroja, arrperfecta, arrdormido, arrmeta, arrgana, arrpierde, ...
function Strips.look(s, state)
	s.player:SetAttribute("ArranconesVencidos", "")
	Strips.start(s)
	Strips.till(s, string.sub(state, 4))
	if state == "arrtelon" then s.race.OnClientEvent:Fire("telon", true) Gui.run(0.4) end
end

---------------------------------------------------------------------
-- The checks: t = { root, ok, where, errors, mine, chat = the chat of the stream panel, rect, overlap }
---------------------------------------------------------------------
function Strips.check(t)
	local ok, rect, overlap = t.ok, t.rect, t.overlap
	local NAMES = { "Barra", "Luces", "Aviso", "Tarjeta" }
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
		for _, n in NAMES do local o = s.playerGui.ArranconesHUD[n] if o.Visible then mine[n] = rect(o) end end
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
	-- which lamps on the screen are on: "A1 A2 A3 V R"
	local function lamps(s, moment)
		local box, l = rect(s.playerGui.ArranconesHUD.Luces), {}
		for i, name in { "A1", "A2", "A3", "V", "R" } do
			if s.show.lamps[i].on then table.insert(l, name) end
			local r = rect(s.show.lamps[i].frame)
			ok(r.x >= box.x and r.y >= box.y and r.x + r.w <= box.x + box.w and r.y + r.h <= box.y + box.h and math.abs(r.w - r.h) < 1 and r.w >= 20, string.format("%s: lamp %d: %.0f x %.0f, or not in its box", moment, i, r.w, r.h))
		end
		return table.concat(l, " ")
	end

	for _, d in Stage.DEVICES do
		for i, choice in { "tamano=normal;lado=izquierda", "tamano=grande;lado=derecha", "tamano=chico;lado=izquierda" } do
			if d.mouse and i > 1 or not t.mine() then continue end
			t.where("arrancones " .. d.name .. " " .. choice)
			local s = Stage.new(t.root, d)
			s.player:SetAttribute("Controles", choice)
			s.player:SetAttribute("ArranconesVencidos", "pulga")
			s:hud("StreamHUDv2", "HUD menu", "mission hud")
			Strips.start(s)
			Gui.run(0.5)
			clean(s, "outside", "")
			ok(s.strip.rival and s.strip.rival.id == "cafetera" and s.strip.won.pulga == true and s.strip.star.name == "La Chuparrosa", "the boards do not know whom I run against")
			Strips.enter(s)
			Strips.say(s, "espera", Gui.clock + 3.6, 2)
			Gui.run(0.5)
			clean(s, "waiting", "Aviso")
			ok(s.show.big.Text == "SALIMOS EN 4", "waiting: says " .. s.show.big.Text)
			ok(s.run.mode == "linea" and Strips.count(s, "listo") >= 1 and Strips.last(s, "listo")[2] == 2, "the server did not hear that I stand in lane 2")
			ok(s.house.there and s.house.id == "cafetera" and s.house.lane == 3, "no rival comes")
			ok(s.strip.last.up[2] == true, "my lane is not taken on the lights")
			Strips.say(s, "listos", Gui.clock + 3, 2)
			Gui.run(1)
			clean(s, "ready", "Luces+Aviso")
			ok(lamps(s, "ready") == "" and s.show.big.Text == "SUELTA EL GAS", "ready: " .. lamps(s, "ready") .. " " .. s.show.big.Text)
			while s.said.t - Gui.clock > 0.9 do Gui.run(1 / 60, 1 / 60) end
			clean(s, "ambers", "Luces+Aviso")
			ok(lamps(s, "ambers") == "A1 A2" and s.show.big.Text == "ESPERA LA VERDE…", "ambers: " .. lamps(s, "ambers") .. " " .. s.show.big.Text)
			while s.said.t - Gui.clock > 0 do Gui.run(1 / 60, 1 / 60) end
			Strips.say(s, "corre", s.said.t, 2)
			Races.gas(s)
			Strips.drive(s, 0.3, 14)
			clean(s, "off", "Luces+Aviso")
			ok(lamps(s, "off") == "V", "green: " .. lamps(s, "off"))
			ok(s.run.mode == "corre" and s.run.react and s.run.react < 0.15 and s.show.big.Text == "¡SALIDA PERFECTA!", string.format("gas at once: %s, %s", tostring(s.run.react), s.show.big.Text))
			Strips.drive(s, 2, 40)
			local mine = clean(s, "racing", "Barra")
			local was = mine.Barra and mine.Barra.y
			-- it counts everybody, with a circle for each that stays inside the bar
			local function bar(n, moment)
				local b, seen = rect(s.playerGui.ArranconesHUD.Barra), 0
				for _, m in s.show.marks do
					if m.frame.Visible then
						seen += 1
						local r = rect(m.frame)
						ok(r.x >= b.x and r.y >= b.y and r.x + r.w <= b.x + b.w and r.y + r.h <= b.y + b.h, string.format("%s: the circle of lane %d leaves the bar", moment, m.lane))
					end
				end
				ok(seen == n and string.match(s.show.place.Text, "^%d° de (%d)$") == tostring(n), string.format("%s: %d circles and \"%s\" for %d cars", moment, seen, s.show.place.Text, n))
				return tonumber(string.match(s.show.place.Text, "^%d"))
			end
			ok(bar(2, "racing") == 1, "ahead of La Cafetera: " .. s.show.place.Text)
			-- four drivers, two of them ahead
			local here, where = s.car.chassis.CFrame.Position, { [801] = 30, [803] = -22, [804] = 55 }
			s.services.Players.GetPlayerByUserId = function(_, id)
				if not where[id] then return id == s.player.UserId and s.player or nil end
				return { Character = { FindFirstChildOfClass = function() return { SeatPart = { Position = here + Vector3.new(where[id], 0, 0) } } end } }
			end
			Strips.say(s, "corre", s.said.t, nil, { 801, 777, 803, 804 })
			ok(bar(4, "four drivers") == 3, "four drivers, two ahead: " .. s.show.place.Text)
			Strips.say(s, "corre", s.said.t, 2)
			-- a mission says something at the same time: the race goes underneath
			s.missionEvent.OnClientEvent:Fire("status", "Lleva la mercancía al Auto Center del Valle (2/3)") s.missionEvent.OnClientEvent:Fire("timer", 95)
			Gui.run(0.1)
			mine = clean(s, "racing in a mission", "Barra")
			ok(mine.Barra and mine.Barra.y > was, "the clock of the race did not make room for the mission")
			-- (the rest of the way in one jump)
			s.car.chassis.CFrame += Vector3.new(s.run.far < 440 and 470 - s.run.far or 0, 0, 0)
			for _ = 1, 40 do if s.run.mode == "corre" then Strips.drive(s, 0.1, 76) end end
			Races.off(s)
			Gui.run(0.3)
			clean(s, "over the line", "Aviso")
			ok(Strips.count(s, "meta") == 1, "the server heard of the line " .. Strips.count(s, "meta") .. " times")
			local sent = Strips.last(s, "meta") or {}
			ok(type(sent[4]) == "table" and sent[4][1] and sent[4][2] and sent[4][3] and sent[4][1] < sent[4][2] and sent[4][2] < sent[4][3] and sent[4][3] < sent[2], "the numbers of the slip are not in order")
			s.playerGui.MissionHUD.Status.Visible, s.playerGui.MissionHUD.Timer.Visible = false, false
			s.car.sim.forward, s.car.sim.speed = 0, 0
			for _, name in { "gana", "pierde", "roja", "foto", "estrella", "varios", "nada", "lleno" } do
				Strips.say(s, "foto", Gui.clock + 4, 2)
				s.race.OnClientEvent:Fire("resultado", Strips.RESULTS[name])
				Gui.run(name == "foto" and 2.7 or 1.2)
				mine = clean(s, name, "Tarjeta")
				-- the slip: five lines, two columns, nothing sticks out of the paper, the numbers are wide enough to be read
				local card = s.show.tarjeta
				local paper, r = rect(card.Boleto), Strips.RESULTS[name]
				ok(mine.Tarjeta and paper.x >= mine.Tarjeta.x and paper.y + paper.h <= mine.Tarjeta.y + mine.Tarjeta.h, name .. ": the slip is not on the card")
				local lines = 0
				for line = 1, 5 do
					if card.Boleto["Dato" .. line .. "_1"].Visible then lines += 1 else continue end
					for k = 1, 2 do
						local c = rect(card.Boleto["Dato" .. line .. "_" .. k])
						ok(c.x >= paper.x and c.x + c.w <= paper.x + paper.w + 0.5 and c.y >= paper.y and c.y + c.h <= paper.y + paper.h + 0.5 and c.w >= 44 and c.h >= 12, string.format("%s: number %d of line %d: %.0f x %.0f", name, k, line, c.w, c.h))
					end
				end
				ok(lines == 5 or lines == 4 and d.H > 600, name .. ": only " .. lines .. " lines on the slip")
				local function cell(line, k) return card.Boleto["Dato" .. line .. "_" .. k].Text end
				ok(cell(1, 1) == "TÚ" and #cell(1, 2) > 3, name .. ": names " .. cell(1, 1) .. " | " .. cell(1, 2))
				ok(string.find(cell(5, 1), r.yo.t and s.A.clock(r.yo.t) or "—", 1, true) == 1 and string.find(cell(5, 2), s.A.clock(r.contra.t), 1, true) == 1, name .. ": times " .. cell(5, 1) .. " | " .. cell(5, 2))
				if name == "roja" then ok(cell(2, 1) == "LUZ ROJA", "red light: the slip says " .. cell(2, 1)) end
				if r.yo.t then ok(card.Boleto.Marca5_1.Visible == r.gano and card.Boleto.Marca5_2.Visible == not r.gano, name .. ": the marker is not at the winner's time") end
				if name == "gana" then
					s.missionEvent.OnClientEvent:Fire("status", "Lleva la mercancía al Auto Center del Valle (2/3)") s.missionEvent.OnClientEvent:Fire("timer", 95)
					Gui.run(0.1)
					local big = clean(s, "gana in a mission", "Tarjeta").Tarjeta
					for _, n in { "Status", "Timer" } do -- (there is no room for both: the card hides it)
						local o = rect(s.playerGui.MissionHUD[n])
						ok(o.x >= big.x - 1 and o.y >= big.y and o.x + o.w <= big.x + big.w + 1 and o.y + o.h <= big.y + big.h, "the " .. n .. " of a mission sticks out behind the card")
					end
					s.playerGui.MissionHUD.Status.Visible, s.playerGui.MissionHUD.Timer.Visible = false, false
					mine = clean(s, name, "Tarjeta")
				end
				for _, b in { "Revancha", "Cerrar" } do
					local q = rect(card[b])
					ok(q.w >= 40 and q.h >= 40, string.format("%s: %s is only %.0f x %.0f", name, b, q.w, q.h))
					ok(mine.Tarjeta and q.x >= mine.Tarjeta.x and q.x + q.w <= mine.Tarjeta.x + mine.Tarjeta.w and q.y + q.h <= mine.Tarjeta.y + mine.Tarjeta.h, name .. ": " .. b .. " is not on the card")
				end
			end
			t.errors()
		end
	end

	if not t.mine() then return end
	local function fresh(origin, opt)
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		s.player:SetAttribute("Origin", origin or "McAllen")
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		return Strips.start(s, opt)
	end
	t.where("arrancones, hints and banners")
	local s = fresh()
	local hint = toastOf(s)
	ok(hint.Visible, "on the motorcycle: no hint")
	Strips.enter(s)
	ok(not hint.Visible, "the hint is still there on the line")
	s.vehicleEvent.OnClientEvent:Fire("toast", "Mensaje del servidor")
	Gui.run(0.1)
	hint = toastOf(s)
	ok(hint.Visible and hint.Text == "Mensaje del servidor", "a message of the server does not show on the line")
	for _, n in { "Barra", "Luces", "Aviso" } do
		local o = s.playerGui.ArranconesHUD[n]
		if o.Visible then local x, y = overlap(rect(o), rect(hint)) ok(x <= 0 or y <= 0, "the message is on top of " .. n) end
	end
	Gui.run(4.2)
	ok(not hint.Visible, "the message does not go away")
	Strips.say(s, "listos", Gui.clock + 3, 1) Gui.run(1)
	s.streamRemote.OnClientEvent:Fire({ tipo = "donacion", monto = 25 })
	Gui.run(0.4)
	local don
	for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "donó") then don = o end end
	if ok(don ~= nil and don.Visible, "a donation does not show under the lights") then
		for _, n in { "Luces", "Aviso" } do local x, y = overlap(rect(s.playerGui.ArranconesHUD[n]), rect(don)) ok(x <= 0 or y <= 0, "the donation is on top of " .. n) end
	end
	while s.said.t - Gui.clock > 0 do Gui.run(1 / 60, 1 / 60) end
	Strips.say(s, "corre", s.said.t, 1) Races.gas(s)
	while s.run.mode == "corre" do Strips.drive(s, 0.1, 76) end
	Races.off(s)
	ok(not toastOf(s).Visible, "a hint during the race")
	Strips.say(s, "foto", Gui.clock + 4, 1)
	s.race.OnClientEvent:Fire("resultado", Strips.RESULTS.gana)
	s.car.sim.forward, s.car.sim.speed = 0, 0
	s.streamRemote.OnClientEvent:Fire({ tipo = "nivel", nivel = 2, titulo = "Conocido" })
	s.vehicleEvent.OnClientEvent:Fire("toast", "Otro mensaje")
	Gui.run(1.3)
	local card, level = s.show.tarjeta, nil
	for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "SUBISTE") then level = o end end
	ok(card.Visible and not level.Visible and not toastOf(s).Visible, "something shows behind the card")
	ok(s.show.tip.Text == "Doña Chelo: «¡Ay, mijo! Mi vochito ya está viejito.» Sigue La Cafetera ($200)." or string.find(s.show.tip.Text, "Sigue La Cafetera ($200).", 1, true) ~= nil, "the card: " .. s.show.tip.Text)
	-- a finger on the card does not press what is below, one on the gas does
	local r = rect(card)
	local f = s:finger(r.x + r.w / 2, r.y + 20) Gui.run(0.1)
	ok((s.car.input.gas or 0) == 0 and math.abs(s.car.input.steer or 0) < 0.01, "a finger on the card drives")
	s:lift(f)
	Races.gas(s) Gui.run(0.2)
	ok((s.car.input.gas or 0) > 0.9, "the gas does not work while the card is there")
	Races.off(s) Gui.run(0.1)
	s:tapOn(card.Cerrar) Gui.run(0.1)
	ok(not card.Visible and Strips.count(s, "otra") == 0, "closing the card: " .. (card.Visible and "it is still there" or "it asked for another race"))
	Gui.run(0.5)
	ok(level.Visible, "the new level never shows")
	local said = {}
	for _ = 1, 200 do Gui.run(0.1) hint = toastOf(s) if hint.Visible and not table.find(said, hint.Text) then table.insert(said, hint.Text) end end
	ok(table.find(said, "Otro mensaje") ~= nil, "what had to wait: " .. table.concat(said, " | "))
	t.errors()

	t.where("arrancones, smoke, red light, REVANCHA")
	s = fresh("Mochis")
	Strips.till(s, "quema")
	ok(s.run.burn > 0.9 and s.strip.last.smoke > 0.9 and (s.car.input.gas or 0) == 0, string.format("gas on the line: smoke %.2f, and the car stays", s.run.burn))
	Races.off(s)
	Strips.say(s, "libre", 0) Gui.run(3)
	s = fresh("Mochis")
	Strips.till(s, "roja")
	ok(s.show.big.Text == "¡LUZ ROJA!" and Strips.count(s, "rojo") == 1 and lamps(s, "red light") == "R" and s.strip.last.red == 2, "red light: says " .. s.show.big.Text .. ", lamps " .. lamps(s, "red light"))
	Races.off(s)
	s.race.OnClientEvent:Fire("resultado", Strips.RESULTS.pierde)
	for _ = 1, 100 do if not s.show.tarjeta.Visible then Gui.run(0.05) end end
	s:tapOn(s.show.tarjeta.Revancha)
	ok(s.show.tarjeta.Visible and Strips.count(s, "otra") == 0, "a tap in the moment the card comes up counts")
	Gui.run(0.6)
	s:tapOn(s.show.tarjeta.Revancha) Gui.run(0.1)
	ok(not s.show.tarjeta.Visible and Strips.count(s, "otra") == 1, "REVANCHA: asked " .. Strips.count(s, "otra") .. " times")
	Strips.say(s, "libre", 0)
	s.race.OnClientEvent:Fire("alCarril", 3)
	Gui.run(0.5)
	ok(s.playerGui.ArranconesTelon.Enabled, "no curtain on the way back to the line")
	Gui.run(1.5)
	ok(not s.playerGui.ArranconesTelon.Enabled and s.run.lane == 3 and s.run.mode == "linea", "not back on the line: " .. s.run.mode)
	local x = s.car.chassis.CFrame.Position
	ok(math.abs(x.Z - s.A.LANES[3]) < 0.1 and math.abs(x.X + 7 + s.A.NOSE - s.A.START) < 0.1, string.format("not in the middle of lane 3, bumper at the line: %.2f %.2f", x.X, x.Z))
	-- it closes by itself
	s.race.OnClientEvent:Fire("resultado", Strips.RESULTS.pierde)
	Gui.run(3)
	ok(s.show.tarjeta.Visible, "no card")
	Gui.run(s.A.REVENGE)
	ok(not s.show.tarjeta.Visible and Strips.count(s, "otra") == 1, "the card does not close by itself")
	t.errors()

	t.where("arrancones, slow at the light")
	s = fresh()
	Strips.till(s, "dormido")
	ok(s.show.big.Text == "¡TE DORMISTE!" and s.run.react > 0.8, "late: says " .. s.show.big.Text)
	Races.off(s)
	t.errors()

	-- getting out; on foot to El Bujías
	t.where("arrancones, getting out")
	s = fresh()
	Strips.enter(s)
	s:getOff()
	Gui.run(1)
	ok(Strips.count(s, "fuera") + Strips.count(s, "sale") == 1, "getting out on the line: the server does not know")
	s.race.OnClientEvent:Fire("aviso", "Ya no hay carriles. Entras en la que sigue.")
	Gui.run(0.2)
	ok(s.show.big.Text == "EL BUJÍAS" and s.show.aviso.Visible, "the message of El Bujías does not show")
	Gui.run(5)
	ok(not s.show.aviso.Visible, "it stays")
	s.race.OnClientEvent:Fire("telon", true)
	Gui.run(0.5)
	ok(s.playerGui.ArranconesTelon.Enabled, "no curtain while the motorcycle comes")
	s.race.OnClientEvent:Fire("no", "Tu moto no quiso prender. Inténtalo otra vez.") s.race.OnClientEvent:Fire("telon", false)
	Gui.run(0.6)
	ok(not s.playerGui.ArranconesTelon.Enabled, "the curtain stays closed")
	t.errors()

	-- who stands in the stands sees the race of the others
	t.where("arrancones, watching")
	s = fresh("McAllen", { x = 620, z = 530 })
	s.camera.CFrame = Gui.CFrame.new(700, 14, 530)
	s.services.Players.GetPlayerByUserId = function(_, id) return id == 801 and { Character = { FindFirstChildOfClass = function() return { SeatPart = { Position = Vector3.new(600, 3, 465) } } end } } or nil end
	Strips.say(s, "corre", Gui.clock - 3, 2, { 0, 801, 0, 0 })
	Gui.run(0.5)
	ok(s.playerGui.ArranconesHUD.Barra.Visible and s.show.place.Text == "" and s.house.there, "the race of somebody else does not show from the stands")
	s.camera.CFrame = Gui.CFrame.new(100, 14, -300)
	Gui.run(0.2)
	ok(not s.playerGui.ArranconesHUD.Barra.Visible, "it shows in the city too")
	t.errors()

	-- the horse may race here too, and both race scripts get along with each other
	t.where("arrancones, on the horse, with the horse races' script")
	s = Stage.new(t.root, Stage.device("iphone16pro"))
	s:hud("StreamHUDv2", "HUD menu", "mission hud")
	Races.start(s, { ride = "Caballo", x = 860 })
	local carril, track = s.run, s.race
	Strips.start(s, { same = true })
	Strips.till(s, "corre")
	ok(s.run.mode == "corre" and carril.mode == "libre" and s.playerGui.ArranconesHUD.Barra.Visible and not s.playerGui.CarrilHUD.Barra.Visible, "on the horse on the drag strip: " .. s.run.mode .. ", at the horse track " .. carril.mode)
	t.errors()
end

return Strips
