--[[
  DE CERO A STREAMER - Carril Los Mochis (client): the horse races on this phone
  Puts together what stands in Shared/Carrera: Race (my horse in the gate, off and over the line), Rival (the horse of the
  house), Grounds (doors, people, band, boards, sounds), Screen (the track on top, big letters, the card with the result) and
  Finish (the photo finish from the sky, which ends the clip).
  What the server decides and how a race goes: src/server/Carril. Measures and rivals: Shared/Carril.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Carril = require(Shared:WaitForChild("Carril"))
local Upper = require(Shared:WaitForChild("Upper"))
local Lead = require(Shared:WaitForChild("Vehicle"):WaitForChild("Lead"))
local Carrera = Shared:WaitForChild("Carrera")
local Race = require(Carrera:WaitForChild("Race"))
local Rival = require(Carrera:WaitForChild("Rival"))
local Pace = require(Carrera:WaitForChild("Pace"))
local Grounds = require(Carrera:WaitForChild("Grounds"))
local Screen = require(Carrera:WaitForChild("Screen"))
local Finish = require(Carrera:WaitForChild("Finish"))
local Slip = require(Shared:WaitForChild("Arranque"):WaitForChild("Slip"))
local remote = ReplicatedStorage:WaitForChild("CarrilRemote", 60)
local told = ReplicatedStorage:WaitForChild("CarrilEstado", 60)
if not (remote and told) then return end

local me = player.UserId
local function now() return workspace:GetServerTimeNow() end
local function origin() return player:GetAttribute("Origin") == "McAllen" and "McAllen" or "Mochis" end

---------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------
local gate = { s = "libre", t = 0, n = 0, c = { 0, 0, 0, 0, 0, 0 } }
local function read()
	local ok, s = pcall(function() return HttpService:JSONDecode(told:GetAttribute("Estado") or "") end)
	if ok and type(s) == "table" and type(s.c) == "table" then gate = s end
end
told:GetAttributeChangedSignal("Estado"):Connect(read)
read()

local race, grounds = Race.new(), Grounds.new()
local result, resultAt = nil, 0 -- what the server sent, until the card shows it; since when
local pictured = false          -- this race ended with the picture from the sky: nobody has to look at it twice
local curtain                   -- since when it is black
local ridden = 0                -- when I last sat on a horse
local function chat(kind, n)    -- the stream says something about it (StreamHUDv2)
	local hud = playerGui:FindFirstChild("StreamHUD")
	local voice = hud and hud:FindFirstChild("Dice")
	if voice then voice:Fire(kind, n) end
end
local function cut()            -- the clip of this race ends here (StreamHUDv2)
	local hud = playerGui:FindFirstChild("StreamHUD")
	local stop = hud and hud:FindFirstChild("Corta")
	if stop then stop:Fire() end
end

local screen
screen = Screen.new(playerGui, { again = function()
	screen:card(nil)
	remote:FireServer("otra")
end }, Slip.CABALLOS)

---------------------------------------------------------------------
-- Whom I run against next (what I have beaten is kept by the server)
---------------------------------------------------------------------
local function beaten()
	local won = {}
	for id in string.gmatch(player:GetAttribute("CarrilVencidos") or "", "[^,]+") do won[id] = true end
	return won
end
local function nextRival()
	local won = beaten()
	for n, r in ipairs(Carril.RIVALS) do if not won[r.id] then return Carril.rival(n, origin()), won end end
	return Carril.rival(#Carril.RIVALS, origin()), won
end
local function announce() grounds:next(nextRival()) end
player:GetAttributeChangedSignal("CarrilVencidos"):Connect(announce)
player:GetAttributeChangedSignal("Origin"):Connect(announce)
announce()

---------------------------------------------------------------------
-- The horse of the house
---------------------------------------------------------------------
local house                     -- { rival, n, lane, plan, horse, since, side, z }
local COME = 1.7                -- seconds it takes to walk in from behind
local function dismiss()
	if house and house.horse then house.horse:destroy() end
	house = nil
end
-- it makes room for somebody who rides into it
local function aside(dt, x)
	local push = 0
	for _, p in ipairs(Players:GetPlayers()) do
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if seat then
			local d = seat.Position - Vector3.new(x, seat.Position.Y, house.z)
			if math.abs(d.X) < 9 and math.abs(d.Z) < 4.4 then push = (d.Z > 0 and -1 or 1) * (4.4 - math.abs(d.Z)) end
		end
	end
	local home = Carril.LANES[house.lane]
	local goal = math.clamp(home + (house.off or 0) + push, Carril.RAIL[1] + 3, Carril.RAIL[2] - 3)
	house.off = (goal - home) * math.exp(-0.25 * dt)
	house.z += ((home + house.off) - house.z) * (1 - math.exp(-5 * dt))
end
-- seconds since the doors opened: mine if I run, or else the server's
local function clock()
	if race.mode == "corre" then return race.time end
	if house.mine then return house.mine + (os.clock() - house.at) end
	return house.t and now() - house.t or -1
end
local WEST = Vector3.new(-1, 0, 0)
local TAIL = 5                  -- studs from the middle of a horse to the end of its tail
local function runHouse(dt)
	local r = gate.r
	if r and race.lane == r.c and race.mode ~= "libre" then return dismiss() end -- somebody rides into its stall (the server hears of it in a moment)
	local new = r and (not house or house.n ~= r.id or house.side ~= r.lado or house.gone or (house.ran and gate.s == "espera"))
	if new and (gate.s == "espera" or gate.s == "listos" or gate.s == "corre") then
		dismiss()
		local who = Carril.rival(r.id, r.lado)
		if who then
			house = { n = r.id, side = r.lado, lane = r.c, who = who, since = os.clock(), z = Carril.LANES[r.c] }
			house.horse = Rival.new(who, r.c)
		end
	elseif not r and house and not house.ran then return dismiss() end -- somebody else came: it is not needed
	if not house then return end
	-- as strong as the horse it runs against (r.k), and its luck of today (r.q). It crosses the line exactly when the server says (r.t)
	if r and r.k and (r.t ~= house.time or r.q ~= house.luck) then
		house.time, house.luck, house.plan = r.t, r.q, Pace.rival(Carril, house.who, r.k, r.q)
		house.quick = r.t and r.t > 0 and house.plan.time / r.t or 1
	end
	if gate.s == "corre" or gate.s == "listos" then house.t = gate.t end
	local horse = house.horse
	if not horse then return end
	local stall = Carril.stall(house.lane)
	local t = clock()
	if house.plan and t > 0 then
		house.ran = true
		local far, speed, spur = Pace.where(house.plan, t * house.quick)
		local x = stall - far
		-- behind the line it goes on at a trot and leaves
		if far > Carril.LONG and speed < 12 then
			house.trot = (house.trot or 0) + dt
			house.extra = (house.extra or 0) + 11 * dt
			speed = math.max(speed, 11)
		end
		x -= house.extra or 0
		house.x = x
		aside(dt, x)
		if x < Carril.WEST + 14 then
			horse:destroy()
			house.horse, house.gone = nil, true
			return
		end
		horse:move(dt, x, house.z, WEST, { speed = speed, spur = spur })
	else
		-- it is led in from behind, then it waits and stamps
		local u = math.min(1, (os.clock() - house.since) / COME)
		local left = (1 - u * (2 - u)) * 15
		house.x = stall + left
		horse:move(dt, stall + left, house.z, WEST, { speed = u < 1 and 30 * (1 - u) / COME or 0, spur = 0 })
	end
end

---------------------------------------------------------------------
-- Everybody's place on the track
---------------------------------------------------------------------
local function seatOf(p)
	local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	return hum and hum.SeatPart
end
local function farOf(userId)
	local seat = seatOf(Players:GetPlayerByUserId(userId))
	return seat and Carril.START - (seat.Position.X - Carril.NOSE) or nil
end
local function standing()
	local marks, mine = {}, nil
	for lane, id in ipairs(gate.c) do
		if id ~= 0 then
			local m = { lane = lane, me = id == me, far = id == me and (race.mode == "corre" or race.mode == "frena") and race.far or farOf(id) }
			if m.far then -- (somebody who is still on the way to the gate has no horse yet)
				table.insert(marks, m)
				if m.me then mine = m end
			end
		end
	end
	if house and house.x and gate.r then table.insert(marks, { lane = house.lane, far = Carril.START - (house.x - Carril.NOSE) }) end
	local lead, place = nil, 1
	for _, m in ipairs(marks) do
		m.part = m.far / Carril.LONG
		if not lead or m.far > lead then lead = m.far end
		if mine and m ~= mine and m.far > mine.far then place += 1 end
	end
	return marks, mine and place or nil, lead
end

---------------------------------------------------------------------
-- The card with the slip
---------------------------------------------------------------------
local function numbers(q, name, early)
	return q and { name = name, react = q.react, missed = q.ritmo, nitro = q.espuelas, time = q.t, red = early or nil } or nil
end
-- where the race was lost: the biggest difference between my numbers and the other one's (against nobody: the biggest loss), and what
-- helps
local function advice(r)
	if r.falso then return string.format("SALIDA EN FALSO: PERDISTE %.2f", Carril.EARLY), "Suelta ARRE y espera la campana" end
	local mine, other = r.yo or {}, r.el
	local worst, most = nil, 0.03
	for _, what in ipairs({ "react", "ritmo", "espuelas" }) do
		local d = (mine[what] or 0) - (other and other[what] or 0)
		if d > most then worst, most = what, d end
	end
	local much = string.format("PERDISTE %.2f EN ", most)
	if worst == "react" then return much .. "LA SALIDA", "ARRE en cuanto suene la campana" end
	if worst == "ritmo" then return much .. "EL PASO", "ARRE cada que se junten las marcas" end
	if worst == "espuelas" then return much .. "ESPUELAS", "Tócalas cuando las marcas salgan azules" end
	return "¡POR NADA!", "Traían lo mismo: es cosa de montar"
end
local function headline(r)
	local by = r.cuerpos and Upper(r.cuerpos)
	return by and (r.gano and "¡GANASTE POR " .. by .. "!" or "TE GANARON POR " .. by) or r.gano and "¡GANASTE!" or "LLEGASTE " .. (r.lugar or "?") .. "° DE " .. (r.de or "?")
end
local function showCard(r)
	local out = { slip = { me = numbers(r.yo or {}, "TÚ", r.falso), other = r.el and numbers(r.el, Upper(r.el.nombre)) } }
	if not r.tiempo then
		out.title, out.color = "NO LLEGASTE A LA RAYA", Screen.RED
		out.pay, out.payColor, out.again = "Hay que cruzar la meta a caballo", Screen.GREY, "REVANCHA"
		return screen:card(out)
	end
	out.color, out.title = r.gano and Screen.GOLD or Screen.RED, headline(r)
	local nextOne = r.sigue and Carril.rival(r.sigue, origin())
	if r.premio and r.premio > 0 then
		out.pay = "+$" .. r.premio .. (r.primera and " · PREMIO POR GANARLE" or "") .. (r.record and " · TU MEJOR TIEMPO" or "")
	elseif r.gano then
		out.pay, out.payColor = r.queda == 0 and "Ya ganaste lo de hoy en los juegos" or "¡Limpio!", Screen.GREY
	end
	if r.gano then
		out.again = nextOne and not r.todos and "CONTRA " .. Upper(nextOne.name) or "OTRA CARRERA"
		out.tip = nextOne and not r.todos and "Sigue " .. nextOne.name .. " ($" .. nextOne.prize .. "). " .. nextOne.weak or "¡Ya les ganaste a todos! Ahora a bajar tu tiempo."
	else
		out.again = "REVANCHA"
		out.pay, out.tip = advice(r)
		out.payColor = Screen.AMBER
		out.tip ..= r.record and " · ¡Tu mejor tiempo!" or ""
	end
	screen:card(out)
end
local function settled()
	local r = result
	result = nil
	if r.foto and not pictured then
		-- too close to call: the judges have to look at the photo
		screen:say("FOTO FINISH…", "Los jueces revisan la foto", Screen.GOLD, 1.5)
		chat("carrilfoto", 3)
		grounds:click()
		task.delay(1.6, showCard, r)
	else
		screen:say(nil)
		showCard(r)
	end
end

---------------------------------------------------------------------
-- The photo finish from the sky
---------------------------------------------------------------------
local posed                     -- of which race there are copies for it
local took = 0                  -- my time
-- what hangs over the finish line
local function over()
	local gate = workspace:FindFirstChild("Map")
	for _, name in ipairs({ "LosMochis_v4", "15_Carril_Caballos", "Carril_Largo", "Meta" }) do gate = gate and gate:FindFirstChild(name) end
	return { gate }
end
local finish = Finish.new({ start = Carril.START, line = Carril.FINISH, way = -1, long = Carril.LONG, floor = Carril.FLOOR, lanes = Carril.LANES, side = 3, look = -1, over = over }, {
	box = function() return screen:free() end, clock = Carril.clock, cut = cut,
	close = function(plan)
		if result then return result.foto == true end
		local second = plan.order[2]
		return second ~= nil and Carril.photo(second.gap / Carril.LENGTH)
	end,
	open = function()
		pictured = true
		screen:say("FOTO FINISH", "La raya, desde el cielo", Screen.GOLD)
	end,
	freeze = function(_, close)
		grounds:click()
		if not close then return end
		-- nobody could see who was first
		screen:say("FOTO FINISH…", "Los jueces revisan la foto", Screen.GOLD)
		chat("carrilfoto", 3)
	end,
	tell = function(plan)
		screen:photo(false) -- (now the chat may say it, too)
		local r, place = result, plan.mine.place
		if not (r and r.tiempo) then return screen:say(place == 1 and "¡PRIMERO EN LA RAYA!" or "LLEGASTE " .. place .. "°", "Tu tiempo: " .. Carril.clock(took), place == 1 and Screen.GOLD or Screen.RED) end
		local other = r.el and r.el.t and " · " .. Upper(r.el.nombre) .. " " .. Carril.clock(r.el.t) or ""
		screen:say(headline(r), "TÚ " .. Carril.clock(r.tiempo) .. other, r.gano and Screen.GOLD or Screen.RED)
	end,
	stop = function()
		screen:photo(false)
		if result then screen:say(nil) else screen:say("¡META!  " .. Carril.clock(took), "Faltan los demás…", Screen.GOLD, 9) end
	end,
})
-- everybody who runs in this race
local function racers()
	local list = {}
	for lane, id in ipairs(gate.c) do
		local p = id ~= 0 and Players:GetPlayerByUserId(id)
		if p then
			local own = id == me
			table.insert(list, { lane = lane, me = own, player = not own, name = own and "TÚ" or Upper(p.DisplayName), reach = Carril.NOSE, tail = TAIL, find = function()
				local seat = seatOf(p)
				return seat and seat.Parent
			end })
		end
	end
	if house and house.horse and gate.r then
		local mine = house
		table.insert(list, { lane = house.lane, name = Upper(house.who.name), reach = Carril.NOSE, tail = TAIL, find = function() return mine.horse and mine.horse.model end })
	end
	return list
end
-- copies of them while everybody waits for the bell; their times as soon as the server has them
local function pose()
	if race.mode == "cajon" and gate.s == "listos" and gate.n ~= posed then
		posed, pictured = gate.n, false
		finish:ready(racers())
	end
	if gate.n ~= posed or not finish.racers[1] then return end
	for lane, t in ipairs(gate.m or {}) do if t > 0 then finish:official(lane, t) end end
	if gate.r and gate.r.t then finish:official(gate.r.c, gate.r.t) end
end

---------------------------------------------------------------------
-- What happened to my horse since the last frame
---------------------------------------------------------------------
local early, mid, lame = false, false, 0
local lastTalk = -99
local touch = UserInputService.TouchEnabled
local BEAT = touch and "ARRE cada que se junten las marcas" or "W cada que se junten las marcas"
local BLUE = touch and "Toca ESPUELAS en vez de ARRE: vale por los dos" or "Shift o N en vez de W: vale por los dos"
-- the same while one waits for the bell, short enough for one line: for somebody new, for whoever raced before there were blue marks
local HOW = touch and "Marcas → ARRE · marcas azules → ESPUELAS" or "Marcas → W · marcas azules → Shift o N"
local TIP = touch and "Marcas azules → ESPUELAS en vez de ARRE" or "Marcas azules → Shift o N en vez de W"
local raced, fresh = 0, 0 -- races since I came here; how often the spurs had been used when I stood in the gate
local blueNow, blueBefore, learnt = false, 0, false -- the hint for the blue marks: in this race, in how many races, and whether the spurs hit one of them
-- who has done it once knows it for good (the server keeps it), whoever raced here before there were any has to hear of them too
local function knows() return learnt or player:GetAttribute("CarrilAzul") == true end
local hinted = -99 -- when the first hint of this race came: the next one waits until one could read it
local WORDS = {                 -- what the last ARRE was worth
	perfecto = { "¡PERFECTO!", Screen.GOLD }, bien = { "BIEN", Screen.GREEN }, temprano = { "TEMPRANO", Screen.RED }, tarde = { "TARDE", Screen.RED }, nada = { "¡ARRE!", Screen.RED },
	nitro = { "¡ESPUELAS!", Screen.BLUE },
}
local function happened()
	for _, e in ipairs(race:take()) do
		local what = e[1]
		if what == "entra" then
			screen:card(nil)
			screen:say("CAJÓN " .. e[2], "Tranquilo, te meten al partidero…", Screen.GOLD)
		elseif what == "listo" then
			remote:FireServer("listo", e[2])
			if not e[3] then -- (the second time it only asks again)
				grounds:shut()
				if os.clock() - lastTalk > 20 then
					lastTalk = os.clock()
					chat("carrilcajon", 3)
				end
			end
			early, mid, blueNow = false, false, false
		elseif what == "abre" then
			grounds:bell()
			if house then house.mine = nil end
			screen:say("¡¡ARRANCAN!!", "", Screen.GREEN, 1.1)
		elseif what == "arranca" then
			if not early then
				if e[2] < 0.15 then screen:say("¡QUÉ SALIDA!", "Salió pegado a la campana", Screen.GOLD, 1.1)
				elseif e[2] > 0.8 then screen:say("¡TE DORMISTE!", "ARRE en cuanto suene la campana", Screen.RED, 1.1) end
			end
			raced += 1
			if raced <= 3 and next(beaten()) == nil then
				-- somebody who is new here: how it goes
				hinted = os.clock() + 0.8
				task.delay(0.8, function() if race.mode == "corre" then screen:say("AGARRA EL PASO", BEAT, Screen.GOLD, 2.6) end end)
			end
		elseif what == "arre" then
			local w = WORDS[e[2]] or WORDS.bien
			local many = e[4] or 0
			if e[2] == "nitro" and e[5] then learnt = true end -- (used anywhere else: the explanation comes again in the next race)
			screen:verdict(many >= 3 and e[2] ~= "nitro" and w[1] .. " ×" .. many or w[1], w[2])
			if many == 5 and e[2] ~= "nitro" then chat("carrilritmo", 2) end
			lame = (e[2] == "perfecto" or e[2] == "bien" or e[2] == "nitro") and 0 or lame + 1
			if lame == 3 then chat("carriltropiezo", 2) end
		elseif what == "falso" then
			early = true
			screen:say("¡SALIDA EN FALSO!", "Se paró de manos: espera la campana", Screen.RED, 1.8)
			chat("carrilfalso", 2)
		elseif what == "meta" then
			took = e[2]
			if house then house.mine, house.at = took, os.clock() end -- (its clock goes on from mine)
			remote:FireServer("meta", took, e[3], early, { race.react, e[4][1], e[4][2], learnt })
			grounds:cheer()
			screen:bar(nil)
			screen:say("¡META!  " .. Carril.clock(took), "", Screen.GOLD, 6)
			finish:cross(took)
			if finish.busy then screen:photo(true) else
				grounds:click()
				task.delay(1, cut)
			end
		elseif what == "fuera" then
			remote:FireServer("fuera")
			finish:drop()
			task.delay(1.2, cut)
			screen:bar(nil)
			screen:say("QUEDASTE FUERA", e[2] == "salio" and "Te saliste del carril" or e[2] == "bajo" and "Te bajaste del caballo" or "Se acabó el tiempo", Screen.RED, 3)
		elseif what == "sale" or (what == "suelto" and e[2]) then
			remote:FireServer("sale")
			screen:say(nil)
			finish:drop()
			if gate.s == "listos" or gate.s == "corre" then cut() end
		elseif what == "ocupado" then
			screen:say(e[2] == "cajon" and "CAJÓN OCUPADO" or "HAY CARRERA", e[2] == "cajon" and "Métete a uno con luz verde" or "En cuanto acabe, entras", Screen.GREY, 2.5)
		end
	end
end

-- the letters while one waits for the bell: who runs, and how it goes for somebody who has beaten nobody yet
local shownAt, stood = 0, 0
local function waiting(dt)
	if race.mode ~= "cajon" then stood = 0 return end
	stood += dt
	shownAt -= dt
	if shownAt > 0 then return end
	shownAt = 0.2
	local against = gate.r and Carril.rival(gate.r.id, gate.r.lado)
	local others = 0
	for _, id in ipairs(gate.c) do if id ~= 0 and id ~= me then others += 1 end end
	local who = against and "Contra " .. against.name .. " · monta " .. against.rider or others > 0 and "Corren " .. others + 1 .. " caballos" or "Cajón " .. (race.lane or "")
	if gate.s == "listos" then
		screen:say("¡LISTOS!", touch and "Suelta ARRE… y písale cuando suene la campana" or "Espera la campana… ¡y dale gas!", Screen.RED)
	else
		local left = math.ceil(gate.t - now())
		-- whoever races alone waits 4 seconds here and reads two of these lines: what one still has to learn is the second
		local lines = { who }
		if next(beaten()) == nil then table.insert(lines, HOW) elseif not knows() then table.insert(lines, TIP) end
		table.insert(lines, "CARRERA PAREJA: todos los caballos con la misma fuerza")
		if against then table.insert(lines, "👀 " .. against.weak) end
		table.insert(lines, "FRENO = salirte")
		screen:say(gate.s == "espera" and left > 0 and left < 20 and "SALIMOS EN " .. left or "CAJÓN " .. (race.lane or ""), lines[math.floor(stood / 2.2) % #lines + 1], Screen.GOLD)
	end
end

---------------------------------------------------------------------
-- `vehicle client` asks here before my horse moves
---------------------------------------------------------------------
local spent = false             -- the spurs of this race are in use or used up
Lead.take(function(dt, car, input, bottle)
	ridden = os.clock()
	race.sky = finish.busy
	race:frame(dt, car, input, now(), gate, me, bottle)
	Lead.walk, Lead.holds, Lead.race, Lead.sky = race.walk, race.holds, race.race, finish.showing
	if race.mode == "cajon" or race.mode == "guia" then
		bottle:rest(60, 1) -- it comes out of the gate rested
		fresh = bottle.opened
	end
	spent = bottle.opened ~= fresh
end)

---------------------------------------------------------------------
-- The curtain, messages of the server
---------------------------------------------------------------------
local function close(word)
	curtain = os.clock()
	screen:curtain(word)
end
remote.OnClientEvent:Connect(function(what, a)
	if what == "alCajon" then
		screen:card(nil)
		close("AL PARTIDERO…")
		local x, y, z = Carril.stall(a)
		task.delay(0.2, function()
			task.spawn(function() pcall(function() player:RequestStreamAroundAsync(Vector3.new(x, y, z), 4) end) end)
			race:put(a)
		end)
	elseif what == "telon" then
		if a then
			race.mode, race.cool = "libre", 0
			screen:card(nil)
			close("ENSILLANDO TU CABALLO…")
		elseif curtain then
			curtain = nil
			screen:curtain(nil)
		end
	elseif what == "no" then
		screen:say("ESPÉRATE TANTITO", tostring(a), Screen.GREY, 3)
		if race.mode == "cajon" or race.mode == "guia" then race:out() end
	elseif what == "aviso" then
		screen:say("DON NACHO", tostring(a), Screen.GOLD, 3.5)
	elseif what == "resultado" and type(a) == "table" then
		result, resultAt = a, os.clock()
	elseif what == "circulo" then
		grounds:click()
		grounds:cheer()
		if a == me then
			screen:say("FOTO DEL GANADOR 📸", "Tu nombre ya está en la pared", Screen.GOLD, 4)
			chat("carrilgana", 3)
		end
	end
end)

---------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------
-- in something with wheels one can't race here
local toldOff = 0
local function wrongRide()
	if os.clock() - toldOff < 12 then return end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local m = seat and seat.Parent
	if not m or m:GetAttribute("VehicleKey") == "Caballo" or not (seat:GetAttribute("IsMoped") or m:GetAttribute("IsMoped")) then return end
	local p = seat.Position
	if p.Y < 9 and p.X > Carril.START and p.X < Carril.START + Carril.STALL + 4 and Carril.laneOf(p.Z) then
		toldOff = os.clock()
		screen:say("AQUÍ CORREN CABALLOS", "Saca el tuyo: MENÚ → CABALLO", Screen.GOLD, 4)
	end
end

local state, slow = "libre", 0
RunService.PostSimulation:Connect(function(dt) finish:watch(dt, race.mode == "corre" and race.time or nil) end)
RunService.PreSimulation:Connect(function(dt)
	if os.clock() - ridden > 0.4 then -- got off
		if race.mode ~= "libre" then race:lost() end
		if finish.busy then finish:drop() end
	end
	happened()
	pose()
	finish:frame(dt)
	if result and not finish.busy and os.clock() - resultAt > 0.9 then settled() end
	waiting(dt)
	runHouse(dt)

	-- a race begins or ends, seen from wherever I am
	if gate.s ~= state then
		local before = state
		state = gate.s
		if state == "espera" and before == "libre" then grounds:bugle() end
		if state == "corre" and race.mode ~= "corre" and now() - gate.t < 2 then grounds:bell() end
	end
	local marks, place, lead = standing()
	local running = gate.s == "corre" or race.mode == "corre"
	local t = running and (race.mode == "corre" and race.time or now() - gate.t) or nil
	if race.mode == "corre" then
		screen:bar({ time = race.time, place = place, of = #marks, marks = marks, zone = race.mine and not spent and race.mine.zone or nil })
		if not mid and race.far > Carril.LONG * 0.5 then
			mid = true
			chat(place == 1 and "carrilva" or "carrilatras", 2)
		end
	elseif running and not result then
		-- who watches from the stands sees it too
		local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
		local near = eye and Carril.inside(Carril.AREA, eye.X, eye.Z) and eye.Y < 90
		screen:bar(near and race.mode == "libre" and t > 0 and { time = t, marks = marks, of = #marks } or nil)
	else screen:bar(nil) end
	screen:pulse(race.mode == "corre" and race.race or nil)
	if race.mode == "corre" and race.race and race.race.blue and not (blueNow or knows()) and os.clock() - hinted > 1.6 and blueBefore < 3 then
		blueNow, blueBefore = true, blueBefore + 1
		screen:say("¡MARCAS AZULES!", BLUE, Screen.BLUE, 2)
	end
	if running and lead and lead >= Carril.LONG and not grounds.cheered then grounds:cheer() end
	if running and lead and lead < 60 then grounds.cheered = nil end
	grounds:update(dt, {
		now = now(), gate = gate, lane = race.lane, mode = race.mode, lead = lead and Carril.START - lead or nil, clock = t,
		coming = house and not house.ran and os.clock() - house.since < COME * 0.8 and house.lane or nil,
	})

	-- it opens again when the gate is there and my horse stands in it
	if curtain then
		local gone = os.clock() - curtain
		local there = race.mode == "cajon" and not race.fresh
		if (there and gone > 0.8) or gone > 9 then
			curtain = nil
			screen:curtain(nil)
		end
	end
	slow += dt
	if slow > 0.5 then
		slow = 0
		wrongRide()
	end
end)
