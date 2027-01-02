-- The horse races on made-up phones: the real `vehicle client` with a horse in it, the real race client (src/client/Carril) and
-- its screen. The track itself (doors, people, the horse of the house) has stand-ins: cloud/races.luau has the real ones.
-- Part `carril` of check.luau; Races.STATES also serve the pictures (STATE=carrilcajon,carrillisto,... of looks.luau).
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Stage = require("./stage")
local Upper = require("../../../src/shared/Upper")
local Gui = Stage.Gui
local Vector3 = roblox.Vector3
local Races = {}

local nothing = function() end
Stage.standIn.Grounds = function(self)
	self.grounds = {}
	return { new = function() return setmetatable({}, { __index = function(_, k) return function(_, ...) table.insert(self.grounds, k) end end }) end }
end
Stage.standIn.Rival = function(self) -- (no body, but the bar has to count it)
	return { new = function()
		local model, go = Stage.body(self)
		return { model = model, move = function(_, _, x, z, look) go(x, z, look) end, destroy = nothing }
	end }
end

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
	s:drive({ ride = opt.ride or "Caballo", mods = opt.mods or { MaxSpeed = 48, Accel = 26, NitroPower = 1.32, NitroTime = 3, NitroNivel = 1 }, state = { speed = 0, forward = 0 } })
	s.car.place = function(c, cf) c.chassis.CFrame = cf end
	s.car.chassis.CFrame = Gui.CFrame.lookAlong(Vector3.new(opt.x or 860, 1.65, 663), Vector3.new(-1, 0, 0))
	s.run, s.show, s.finish = s.script("src/client/Carril.client.luau", "\nreturn race, screen, finish")
	s.Carril = s.require(s.shared.Carril)
	Gui.run(0.3)
	return s
end
-- the horse or the car of the house, as the server sends it: as strong as mine, always with the same luck
function Races.rival(s, track, id, lane)
	local Pace = s.require(s.shared.Carrera.Pace)
	local k = Pace.strength(s.model:GetAttributes())
	local time = Pace.rival(track, track.rival(id, "McAllen"), k, 4711).time
	return { id = id, lado = "McAllen", t = math.floor(time * 1000 + 0.5) / 1000, c = lane, k = k, q = 4711 }, k
end
-- what the server says: c = who stands where, m = everybody's time at the line
function Races.say(s, state, t, rival, c, m)
	local r, k
	if rival then r, k = Races.rival(s, s.Carril, rival, 4) end
	s.said = { s = state, t = t, n = s.number or 1, c = c or { 0, 0, state ~= "libre" and 777 or 0, 0, 0, 0 }, k = { 0, 0, k or 0, 0, 0, 0 }, r = r, m = m }
	s.estado:SetAttribute("Estado", serde.encode("json", s.said))
	Gui.run(0.05)
end
function Races.count(s, what) local n = 0 for _, e in s.told do if e[1] == what then n += 1 end end return n end
function Races.last(s, what) for i = #s.told, 1, -1 do if s.told[i][1] == what then return s.told[i] end end return nil end
function Races.speed(s, v)
	s.car.sim.forward, s.car.sim.speed = v, v
	s.car.chassis.AssemblyLinearVelocity = s.car.chassis.CFrame.LookVector * v
end
-- rides into the gate, the way a player does
function Races.enter(s)
	s.car.chassis.CFrame = Gui.CFrame.lookAlong(Vector3.new(838, 1.65, 663), Vector3.new(-1, 0, 0))
	Races.speed(s, 12)
	Gui.run(2)
end
-- runs for so many seconds, `speed` studs per second
function Races.gallop(s, seconds, speed)
	Races.speed(s, speed)
	for _ = 1, math.floor(seconds * 60 + 0.5) do
		s.car.chassis.CFrame += Vector3.new(-speed / 60, 0, 0)
		Gui.run(1 / 60, 1 / 60)
	end
end
-- somebody's numbers: the perfect ride and what was lost on top of it
local function slip(name, best, react, missed, spurs) return { nombre = name, react = react, ritmo = missed, espuelas = spurs, t = best + react + missed + spurs } end
Races.RESULTS = {
	gana = { n = 1, lugar = 1, de = 2, gano = true, yo = slip("Tester77", 12.412, 0.214, 0.38, 0.06), el = slip("La Chancla", 12.412, 0.62, 1.31, 0.44), cuerpos = "9 cuerpos", mejor = 13.066, premio = 100, primera = true, sigue = 2 },
	pierde = { n = 1, lugar = 2, de = 2, gano = false, yo = slip("Tester77", 12.412, 0.214, 1.42, 0.3), el = slip("El Churro", 12.412, 0.41, 0.8, 0.31), cuerpos = "3 cuerpos", mejor = 13.066, sigue = 2 },
	falso = { n = 1, lugar = 2, de = 2, gano = false, falso = true, yo = slip("Tester77", 12.412, 1.31, 0.42, 0.1), el = slip("El Churro", 12.412, 0.41, 0.8, 0.31), cuerpos = "2 cuerpos", mejor = 13.066, sigue = 2 },
	nariz = { n = 1, lugar = 1, de = 2, gano = true, yo = slip("Tester77", 12.412, 0.11, 0.18, 0.02), el = slip("El Tamarindo", 12.412, 0.13, 0.17, 0.03), cuerpos = "una nariz", foto = true, mejor = 12.722, record = true, premio = 300, primera = true, sigue = 5 },
	estrella = { n = 1, lugar = 1, de = 2, gano = true, yo = slip("Tester77", 7.826, 0.06, 0.05, 0), el = slip("El Consentido", 7.826, 0.13, 0.11, 0.02), cuerpos = "un cuerpo", mejor = 7.936, record = true, semana = true, premio = 1200, primera = true, sigue = 7, todos = true },
	varios = { n = 1, lugar = 5, de = 6, gano = false, yo = slip("Tester77", 12.412, 0.214, 1.42, 0.3), el = slip("Alejandro_el_mas_rapido", 12.412, 0.09, 0.12, 0), cuerpos = "un titipuchal de cuerpos", mejor = 13.066, sigue = 2 },
	nada = { n = 1, gano = false, de = 2, el = slip("La Chancla", 12.412, 0.62, 1.31, 0.44) },
}
for _, r in Races.RESULTS do r.tiempo = r.yo and r.yo.t end
-- until the picture from the sky is over (or `state`: "lenta", "quieta", "dicho")
function Races.sky(s, state)
	for _ = 1, 60 * 8 do
		if state and s.finish.phase == state or not state and not s.finish.busy then return true end
		Gui.run(1 / 60, 1 / 60)
	end
	return false
end
-- the slip on the card: five lines, two columns, nothing sticks out of the paper, the numbers are wide enough to be read, and they
-- are the right ones. me, other = { name, react, missed, nitro, time } as they have to stand there
function Races.slip(t, card, name, me, other, won)
	local ok, paper, box = t.ok, t.rect(card.Boleto), t.rect(card)
	ok(paper.x >= box.x and paper.y + paper.h <= box.y + box.h, name .. ": the slip is not on the card")
	for line = 1, 5 do
		for k, one in { me, other or {} } do
			local o = card.Boleto["Dato" .. line .. "_" .. k]
			local c = t.rect(o)
			ok(o.Visible and c.x >= paper.x and c.x + c.w <= paper.x + paper.w + 0.5 and c.y >= paper.y and c.y + c.h <= paper.y + paper.h + 0.5 and c.w >= 44 and c.h >= 12, string.format("%s: number %d of line %d: %.0f x %.0f", name, k, line, c.w, c.h))
			ok(string.find(o.Text, one[line] or (line == 1 and "" or "—"), 1, true) == 1, string.format("%s: line %d says %s, it has to be %s", name, line, o.Text, tostring(one[line])))
		end
	end
	if me[5] and other then ok(card.Boleto.Marca5_1.Visible == won and card.Boleto.Marca5_2.Visible == not won, name .. ": the marker is not at the winner's time") end
end
-- the thumb on ARRE (a computer has keys)
local function gas(s)
	local r = s.controls.rects.Gas
	if not s.device.mouse then s.thumb = s:finger(r.x + r.w / 2, r.y + r.h / 2) return end
	s.keys[roblox.Enum.KeyCode.W] = true
	s.UIS.InputBegan:Fire({ KeyCode = roblox.Enum.KeyCode.W, UserInputType = roblox.Enum.UserInputType.Keyboard }, false)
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
	if moment == "azul" then Races.blue(s, Races.gallop) return end
	if moment == "atras" then Races.gallop(s, 1, 10) Races.gallop(s, 2.5, 14) return end -- (four seconds gone, La Chancla is ahead)
	Races.gallop(s, 7, 46)
	if moment == "corre" then return end
	while s.run.mode == "corre" do Races.gallop(s, 0.1, 47) end
	off(s)
	Gui.run(0.3)
	if moment == "meta" then return end
	Races.say(s, "foto", Gui.clock + 4, 1)
	if moment == "cielo" then Races.sky(s, "lenta") Gui.run(0.8) return end
	local r = Races.RESULTS[moment == "dicho" and "gana" or moment]
	s.race.OnClientEvent:Fire("resultado", r)
	if r.tiempo then s.streamRemote.OnClientEvent:Fire({ tipo = "juego", juego = "carrera", gano = r.gano, record = r.record, seguidores = r.gano and 4 or 2 }) end
	s.car.sim.forward, s.car.sim.speed = 0, 0
	if moment == "dicho" then Races.sky(s, "dicho") Gui.run(0.5) return end
	Races.sky(s)
	Gui.run(1.3)
end
-- AUTO-GUARDAR and a race: the phone's window comes by itself when its clip is ready, never before the card with the result is there.
-- And whoever looks at that window for a while still finds the card. till = Races.till or Strips.till, why = what the server calls the race
function Races.saved(t, s, till, why, revenge)
	local ok, card = t.ok, s.show.tarjeta
	s.player:SetAttribute("StreamClips", "solo") s.player:SetAttribute("StreamFotos", true)
	s:moves(0) -- (standing all the time: then only the race itself can hold it back)
	local Capture, after = s.services.CaptureService, nil -- (how long the card had been there when the window came)
	local real = Capture.PromptShareCapture
	Capture.PromptShareCapture = function(...) after = after or card.Visible and Gui.clock - s.show.shown or -1 return real(...) end
	s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = why })
	Gui.run(0.1)
	ok(s.capture ~= nil, "no clip of the race")
	till(s, "pierde")
	for _ = 1, 80 do if #s.prompts > 0 then break end Gui.run(0.05) end
	ok(#s.prompts == 1 and s.prompts[1].kind == "share", "the clip of the race does not open it")
	if #s.prompts ~= 1 then return end
	ok(after > 2.3 and after < 3.5, string.format("the phone's window came when the result had been there for %.1f s", after))
	Gui.run(0.3) ok(s.playerGui.StreamHUD:GetAttribute("Guardando") == true, "the card does not know about it")
	Gui.run(revenge) ok(card.Visible, "the card went by behind the phone's window")
	s.prompts[1].yes()
	Gui.run(revenge - 5) ok(card.Visible, "after the phone's window one hardly sees the card")
	Gui.run(5) ok(not card.Visible and #s.prompts == 1, "the card stays for good")
	t.errors()
end
-- pictures: carril = racing, carrilcajon, carrillisto, carrilsale, carrilfalso, carrilmeta, carrilgana, carrilpierde, ...
-- hits every mark up to the first blue one (the one where NITRO or ESPUELAS counts for both), and stops a moment before it
function Races.blue(s, drive, before)
	for _ = 1, 60 * 20 do
		local mine = s.run.mine
		local call = mine and mine.call
		if not call then drive(s, 1 / 60, 14) continue end
		if call.blue and call.due and call.due < (before or 0.28) then return true end
		if call.due and call.due <= 0 and not call.blue then Races.off(s) drive(s, 1 / 60, mine.pace.speed) Races.gas(s) end
		drive(s, 1 / 60, mine.pace.speed)
	end
	return false
end
-- who can be there: somebody new, somebody who raced here before there were blue marks, somebody who has used one
Races.WHO = { new = {}, raced = { true }, knows = { true, true } }
function Races.who(s, what, who, first)
	s.player:SetAttribute(what .. "Vencidos", Races.WHO[who][1] and first or "")
	s.player:SetAttribute(what .. "Azul", Races.WHO[who][2])
end
-- somebody opens it out of habit before any mark is blue: that is not what the blue marks are for. The server hears nothing of it, and
-- in the next race the big letters explain them
function Races.early(t, s, drive, word, hud, till)
	local ok, r = t.ok, s.controls.rects.Nitro
	local hint = s.playerGui[hud].Aviso
	for _ = 1, 30 do drive(s, 1 / 60, s.run.mine and s.run.mine.pace.speed or 5) end
	ok(s.run.mine ~= nil and not s.run.mine.call.blue, "the first mark is blue: too early for this test")
	local thumb = s:finger(r.x + r.w / 2, r.y + r.h / 2)
	for _ = 1, 8 do drive(s, 1 / 60, s.run.mine.pace.speed) end
	s:lift(thumb)
	ok(s.show.word2.Visible and s.show.word2.Text == "¡" .. word .. "!", "right after the start it does not open: " .. s.show.word2.Text)
	local told = false
	for _ = 1, 60 * 40 do
		if s.run.mode ~= "corre" then break end
		told = told or hint.Visible and hint.Grande.Text == "¡MARCAS AZULES!"
		drive(s, 1 / 60, 60)
	end
	local m = Races.last(s, "meta")
	ok(m ~= nil and type(m[#m]) == "table" and m[#m][4] ~= true, "NITRO right after the start counts as a blue mark")
	ok(not told, "blue marks are explained where there are none any more")
	Races.off(s)
	Races.sky(s)
	Races.say(s, "libre", 0)
	Races.speed(s, 0)
	Gui.run(3)
	s.number = 2
	till(s)
	told = false
	for _ = 1, 60 * 20 do
		if s.run.mode ~= "corre" or told then break end
		told = hint.Visible and hint.Grande.Text == "¡MARCAS AZULES!"
		local mine = s.run.mine
		if mine and mine.call.due and mine.call.due <= 0 and not mine.call.blue then Races.off(s) drive(s, 1 / 60, mine.pace.speed) Races.gas(s) end
		drive(s, 1 / 60, mine and mine.pace.speed or 5)
	end
	ok(told, "in the next race nobody explains the blue marks")
	t.errors()
end
-- a blue mark: under it stands which button, that one lights up and the gas does not, and one tap there is good for both.
-- told = whether big letters have to explain it by then
function Races.azul(t, s, drive, word, hud, told)
	local ok, rect, show, mine = t.ok, t.rect, s.show, nil
	if not ok(Races.blue(s, drive, 99), "no mark is blue") then return end
	mine = s.run.mine
	-- the press before it was right on the beat and gets its verdict in the same place: the word of the blue mark has to be there long enough
	local read = 0
	while mine.call and mine.call.due and mine.call.due > 0.05 do
		if show.word2.Visible and show.word2.Text == word then read += 1 / 60 end
		drive(s, 1 / 60, mine.pace.speed)
	end
	ok(read >= 0.3, string.format("one can read %s for %.2f s before the mark is there", word, read))
	ok(show.word2.Visible and show.word2.Text == word and show.hands[1].BackgroundColor3 == show.word2.TextColor3, "a blue mark says " .. show.word2.Text)
	local hint = s.playerGui[hud].Aviso
	if told ~= nil then ok((hint.Visible and hint.Grande.Text == "¡MARCAS AZULES!") == told, string.format("the big letters say %s (%s)", hint.Visible and hint.Grande.Text or "nothing", told and "they have to explain the blue marks" or "nothing to explain")) end
	local a, b = rect(show.word2), rect(hint)
	local x, y = t.overlap(a, b)
	ok(not hint.Visible or x <= 0 or y <= 0, "the word of a blue mark is on top of the big letters")
	local function light(name) local g = s.controls.buttons[name].button:FindFirstChild("Glow", true) return g and 1 - g.BackgroundTransparency or 0 end
	if not s.device.mouse then ok(light("Nitro") > 0.3 and light("Gas") == 0, string.format("at a blue mark the gas shines %.2f, the other button %.2f", light("Gas"), light("Nitro"))) end
	local before, r = mine.pace.shifts, s.controls.rects.Nitro
	local thumb
	if s.device.mouse then s.keys[roblox.Enum.KeyCode.LeftShift] = true else Races.off(s) thumb = s:finger(r.x + r.w / 2, r.y + r.h / 2) end
	for _ = 1, 12 do drive(s, 1 / 60, mine.pace.speed) end
	ok(mine.pace.shifts == before + 1 and mine.pace.streak == mine.pace.shifts, string.format("the button of a blue mark: %d marks hit (before %d), %d in a row", mine.pace.shifts, before, mine.pace.streak))
	ok(show.word2.Text == "¡" .. word .. "!", "after it: " .. show.word2.Text)
	ok(not mine.call.blue, "the next mark is blue again")
	if s.device.mouse then s.keys[roblox.Enum.KeyCode.LeftShift] = nil else s:lift(thumb) Races.gas(s) end
	drive(s, 0.1, mine.pace.speed)
	-- over the line the phone tells the server: this one needs no explanation any more
	for _ = 1, 400 do if s.run.mode == "corre" then drive(s, 0.1, 60) end end
	local m = Races.last(s, "meta")
	ok(m ~= nil and type(m[#m]) == "table" and m[#m][4] == true, "the server does not hear that one has used a blue mark")
	t.errors()
end
-- while one waits: whoever races alone has 4 seconds and reads two lines, so what one still has to learn comes right after the rival's name
function Races.waits(t, s, hud, who, button)
	local small, said, after, blue = s.playerGui[hud].Aviso.Chico, {}, nil, 0
	for _ = 1, 160 do
		if said[#said] ~= small.Text then table.insert(said, small.Text) end
		Gui.run(0.1)
	end
	for i, l in said do
		if string.find(l, "Contra ", 1, true) == 1 and said[i + 1] then after = said[i + 1] end
		if string.find(l, "azules", 1, true) then blue += 1 end
	end
	if not t.ok(after ~= nil, "nobody says against whom") then return end
	if who == "knows" then t.ok(blue == 0, "blue marks are explained to somebody who knows them")
	else
		t.ok(string.find(after, "azules", 1, true) ~= nil, "after the rival's name: " .. after)
		t.ok((string.find(after, "→ " .. button, 1, true) ~= nil) == (who == "new"), "what it explains: " .. after)
	end
	t.errors()
end
function Races.look(s, state)
	s.player:SetAttribute("CarrilVencidos", "")
	Races.start(s)
	Races.till(s, state == "carril" and "corre" or string.sub(state, 7))
	if state == "carriltelon" then s.race.OnClientEvent:Fire("telon", true) Gui.run(0.4) end
end

-- the two marks run to the middle and meet there when it is time to press; the blue part of the way is inside the bar
function Races.beat(t, s, moment)
	local ok, rect, show = t.ok, t.rect, s.show
	local box, meets, seen, wrong = rect(show.pulso), 99, 0, 0
	for _ = 1, 90 do
		Gui.run(1 / 60, 1 / 60)
		local call = s.run.race
		if not call then continue end
		if call.due and math.abs(call.due) < 0.9 then
			local a, b = rect(show.hands[1]), rect(show.hands[2])
			seen += 1
			if not (show.hands[1].Visible and a.x >= box.x - 0.5 and b.x + b.w <= box.x + box.w + 0.5 and math.abs((a.x + b.x + b.w) / 2 - box.x - box.w / 2) < 1.5) then wrong += 1 end
			if math.abs(call.due) < 0.012 then meets = math.min(meets, b.x - a.x) end
		end
	end
	ok(seen > 20 and wrong == 0, string.format("%s: the marks of the beat are wrong in %d of %d pictures", moment, wrong, seen))
	ok(meets < 6 or meets == 99, string.format("%s: when it is time to press they are %.0f apart", moment, meets))
	local good, perfect = rect(show.good), rect(show.perfect)
	ok(good.w > perfect.w + 6 and perfect.w >= 10 and good.x >= box.x and good.x + good.w <= box.x + box.w, string.format("%s: the marks for good and perfect: %.0f and %.0f wide", moment, good.w, perfect.w))
	local way, zone = rect(show.way), rect(show.zona)
	ok(show.zona.Visible and zone.x >= way.x and zone.x + zone.w <= way.x + way.w + 0.5 and zone.w > 8, string.format("%s: no blue part for the nitro (%.0f wide)", moment, zone.w))
	-- what the last press was worth stands right under it and above the big letters
	show:verdict("¡PERFECTO! ×12") Gui.run(0.05)
	local w = rect(show.word2)
	ok(show.word2.Visible and w.y >= box.y + box.h - 0.5 and w.y + w.h <= rect(show.aviso).y + 2 and Gui.fits(show.word2), string.format("%s: the verdict does not fit (%.0f to %.0f, the letters begin at %.0f)", moment, w.y, w.y + w.h, rect(show.aviso).y))
	Gui.run(0.6)
	ok(not show.word2.Visible or show.word2.Text ~= "¡PERFECTO! ×12", moment .. ": the verdict stays")
end
-- the photo finish from the sky, from the line to the card: what shows, what does not, and who keeps quiet about it
function Races.fromSky(t, s, hud, clean)
	local ok, fov = t.ok, 70
	ok(s.finish.busy and s.playerGui[hud]:GetAttribute("Foto") == true, "over the line: no photo finish")
	if not s.finish.busy then return end
	ok(Races.sky(s, "lenta"), "one never sees it from the sky")
	Gui.run(0.1)
	local mine = clean(s, "from the sky", "Aviso")
	ok(s.show.big.Text == "FOTO FINISH" and not s.dash.frame.Visible and s.camera.CFrame.LookVector.Y < -0.8 and s.camera.FieldOfView == 50, "from the sky: " .. s.show.big.Text .. (s.dash.frame.Visible and ", the gauges are in the way" or ""))
	-- the pedals make room for the picture; the steering never does
	local function drawn(b) for _, o in b:GetChildren() do if o:IsA("GuiObject") and o.Visible then return true end end return false end
	local c = s.controls
	local round = not s.device.mouse and s.screen:GetAttribute("Clip") ~= nil -- (the big CLIP next to the gas goes as well)
	ok(not round or not s.playerGui.StreamHUDClip.Enabled and not s.playerGui.StreamHUD:FindFirstChild("Clip", true).Visible, "from the sky: CLIP is in the picture")
	if not s.device.mouse then ok(not drawn(c.buttons.Gas.button) and not drawn(c.buttons.Nitro.button) and not drawn(c.small.Camera.button) and c.steerPad.Visible and drawn(c.steerPad) and drawn(c.exitButton), "from the sky: the pedals are in the picture, or the steering is gone") end
	local box = s.show:free()
	-- (on the smallest phone with a mission's lines on top of it all it is a little less)
	local least = Gui.H < 330 and s.playerGui.MissionHUD.Timer.Visible and 100 or 120
	ok(box.top >= mine.Aviso.y + mine.Aviso.h + Gui.TOP and box.bottom - box.top > least, string.format("the free part for the picture: %.0f to %.0f, the letters end at %.0f", box.top, box.bottom, mine.Aviso.y + mine.Aviso.h + Gui.TOP))
	ok(#s.finish.plan.order >= 1 and s.finish.plan.mine.me and s.playerGui[hud]:GetAttribute("Foto") == true, "nobody in the picture")
	Races.sky(s, "dicho") Gui.run(0.1)
	clean(s, "the photo", "Aviso")
	ok(s.playerGui[hud]:GetAttribute("Foto") == nil and string.find(s.show.big.Text, "LLEGASTE") ~= nil or string.find(s.show.big.Text, "PRIMERO") ~= nil, "the photo says " .. s.show.big.Text)
	ok(Races.sky(s), "the picture never ends")
	Gui.run(0.1)
	ok(s.dash.frame.Visible and s.camera.FieldOfView == fov and #s.workspace.FotoFinish:GetChildren() == 0, "after the picture: " .. #s.workspace.FotoFinish:GetChildren() .. " things are left, the view is " .. s.camera.FieldOfView)
	if not s.device.mouse then ok(drawn(c.buttons.Gas.button) and drawn(c.buttons.Nitro.button) and drawn(c.small.Camera.button) and drawn(c.steerPad), "after the picture: the pedals do not come back") end
	ok(not round or Gui.shown(s.playerGui.StreamHUDClip.ClipGrande), "after the picture: CLIP does not come back")
	clean(s, "waiting for the others", "Aviso+Barra?") -- (the others still run: their bar may show)
	ok(string.find(s.show.big.Text, "¡META!", 1, true) == 1, "after the picture: " .. s.show.big.Text)
end

---------------------------------------------------------------------
-- The checks: t = { root, ok, where, errors, mine, chat = the chat of the stream panel, rect, overlap }
---------------------------------------------------------------------
function Races.check(t)
	local ok, rect, overlap = t.ok, t.rect, t.overlap
	local NAMES = { "Barra", "Pulso", "Aviso", "Tarjeta" }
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
		for _, n in string.split(want, "+") do if n ~= "" and not string.find(n, "?", 1, true) then ok(mine[n] ~= nil, moment .. ": " .. n .. " does not show") end end
		for n in mine do ok(string.find(want, n, 1, true) ~= nil, moment .. ": " .. n .. " shows too") end
		local things = { ["the chat"] = rect(t.chat(hud)), ["the panel"] = rect(hud:GetChildren()[2]), ["MENÚ"] = rect(s.playerGui.HudMenu.MenuTienda) }
		if not d.mouse then
			for name, b in c.buttons do if b.button.Visible then things[name] = rect(b.button) end end
			for name, b in c.small do things[name] = rect(b.button) end
			local clip, round = s:clipButton()
			if round then things.CLIP = rect(clip) end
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
			ok(x <= 0 or y <= (n == "Tarjeta" and (Gui.H < 330 and 50 or Gui.W < 380 and 24) or 0), string.format("%s: %s is on top of the gauges (%.0f)", moment, n, y))
		end
		return mine
	end

	for _, d in Stage.DEVICES do
		for i, choice in { "tamano=normal;lado=izquierda", "tamano=grande;lado=derecha", "tamano=chico;lado=izquierda" } do
			if d.mouse and i > 1 or not t.mine() then continue end
			t.where("carril " .. d.name .. " " .. choice)
			local s = Stage.new(t.root, d)
			s.player:SetAttribute("Controles", choice)
			Races.who(s, "Carril", "knows", "chancla")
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
			clean(s, "off", "Barra+Pulso+Aviso")
			Races.gallop(s, 1, 40)
			mine = clean(s, "racing", "Barra+Pulso")
			Races.beat(t, s, "racing")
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
			mine = clean(s, "racing in a mission", "Barra+Pulso")
			ok(mine.Barra and mine.Barra.y > was, "the clock of the race did not make room for the mission")
			s.playerGui.MissionHUD.Status.Visible, s.playerGui.MissionHUD.Timer.Visible = false, false
			-- (the rest of the way in one jump)
			s.car.chassis.CFrame += Vector3.new(-(s.run.far < 500 and 540 - s.run.far or 0), 0, 0)
			for _ = 1, 40 do if s.run.mode == "corre" then Races.gallop(s, 0.1, 47) end end
			Races.off(s)
			Gui.run(0.3)
			clean(s, "over the line", "Aviso")
			ok(Races.count(s, "meta") == 1, "the server heard of the line " .. Races.count(s, "meta") .. " times")
			local sent = Races.last(s, "meta") or {}
			ok(type(sent[5]) == "table" and sent[5][1] >= 0 and sent[5][2] >= 0 and sent[5][3] >= 0 and sent[5][1] + sent[5][2] + sent[5][3] < sent[2], "the numbers of the slip can't be true")
			s.car.sim.forward, s.car.sim.speed = 0, 0
			Races.fromSky(t, s, "CarrilHUD", clean)
			for _, name in { "gana", "pierde", "falso", "nariz", "estrella", "varios", "nada" } do
				Races.say(s, "foto", Gui.clock + 4, 1)
				local r = Races.RESULTS[name]
				s.race.OnClientEvent:Fire("resultado", r)
				Gui.run(1.2)
				mine = clean(s, name, "Tarjeta")
				local function column(q, who, early)
					if not (q and q.t) then return { who } end
					return { who, early and "EN FALSO" or s.Carril.clock(q.react), string.format("+%.2f", q.ritmo), string.format("+%.2f", q.espuelas), s.Carril.clock(q.t) }
				end
				Races.slip(t, s.show.tarjeta, name, column(r.yo, "TÚ", r.falso), column(r.el, Upper(r.el.nombre)), r.gano)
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
	if t.mine() then
		t.where("carril, the spurs too early")
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		Races.who(s, "Carril", "raced", "chancla")
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		Races.start(s)
		Races.till(s, "sale")
		Races.early(t, s, Races.gallop, "ESPUELAS", "CarrilHUD", function() Races.till(s, "sale") end)
	end
	for name, who in { iphone16pro = "new", ["android-small"] = "raced", ipad = "knows", pc = "raced" } do
		if not t.mine() then continue end
		t.where("carril, blue mark, " .. name .. " " .. who)
		local s = Stage.new(t.root, Stage.device(name))
		Races.who(s, "Carril", who, "chancla")
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		Races.start(s)
		Races.till(s, "sale")
		Races.azul(t, s, Races.gallop, "ESPUELAS", "CarrilHUD", who ~= "knows")
	end
	for who in Races.WHO do
		if not t.mine() then continue end
		t.where("carril, the lines while one waits, " .. who)
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		Races.who(s, "Carril", who, "chancla")
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		Races.start(s)
		Races.enter(s)
		Races.say(s, "espera", Gui.clock + 12, 1)
		Races.waits(t, s, "CarrilHUD", who, "ARRE")
	end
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
	local function gift()
		s.streamRemote.OnClientEvent:Fire({ tipo = "donacion", monto = 25 })
		Gui.run(0.4)
		for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "donó") then return o end end
		return nil
	end
	Races.say(s, "espera", Gui.clock + 5, 1)
	local don = gift()
	if ok(don ~= nil and don.Visible, "a donation does not show in the gate") then
		local x, y = overlap(rect(s.playerGui.CarrilHUD.Aviso), rect(don)) ok(x <= 0 or y <= 0, "the donation is on top of the letters")
	end
	Gui.run(3.6)
	Races.say(s, "listos", Gui.clock + 1, 1) Gui.run(1.05) Races.say(s, "corre", s.said.t, 1) Races.gas(s)
	Races.gallop(s, 1, 20)
	don = gift()
	ok(don and not don.Visible, "a donation covers the track during the race")
	Gui.run(3.6)
	while s.run.mode == "corre" do Races.gallop(s, 0.1, 47) end
	Races.off(s)
	ok(not toastOf(s).Visible, "a hint during the race")
	-- who won is a secret until one sees it
	local function gossip()
		for _, o in t.chat(s.playerGui.StreamHUD):GetDescendants() do if o:IsA("TextLabel") and string.find(o.Text, "en las carreras", 1, true) then return true end end
		return false
	end
	s.streamRemote.OnClientEvent:Fire({ tipo = "juego", juego = "carrera", gano = true, seguidores = 4 })
	Races.sky(s, "lenta") Gui.run(0.6)
	ok(s.finish.busy and not gossip(), "the chat knows who won before the picture shows it")
	Races.sky(s, "dicho") Gui.run(0.6)
	ok(gossip(), "the chat never says how it went")
	Races.sky(s)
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

	t.where("carril, the clip opens the phone's window")
	Races.saved(t, fresh("Mochis"), Races.till, "carrera", s.Carril.REVENGE)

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
