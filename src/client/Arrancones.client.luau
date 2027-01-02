--[[
  DE CERO A STREAMER - Arrancones Los Mochis (client): the drag races on this phone
  Puts together what stands in Shared/Arranque: Run (my vehicle on the line, off and over the other line), House (the rival of the
  house), Strip (start lights, La Chispa, people, sonidero, boards, sounds), Shared/Carrera/Screen with the Slip (the race on top,
  the lights, big letters, the time slip with the result) and Shared/Carrera/Finish (the photo finish from the sky, which ends the clip).
  What the server decides and how a race goes: src/place/ServerScriptService/ArranconesCarrera. Measures and rivals:
  Shared/Arrancones.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Arrancones = require(Shared:WaitForChild("Arrancones"))
local Upper = require(Shared:WaitForChild("Upper"))
local Lead = require(Shared:WaitForChild("Vehicle"):WaitForChild("Lead"))
local Arranque = Shared:WaitForChild("Arranque")
local Run = require(Arranque:WaitForChild("Run"))
local House = require(Arranque:WaitForChild("House"))
local Strip = require(Arranque:WaitForChild("Strip"))
local Slip = require(Arranque:WaitForChild("Slip"))
local Screen = require(Shared:WaitForChild("Carrera"):WaitForChild("Screen"))
local Finish = require(Shared.Carrera:WaitForChild("Finish"))
local remote = ReplicatedStorage:WaitForChild("ArranconesRemote", 60)
local told = ReplicatedStorage:WaitForChild("ArranconesEstado", 60)
if not (remote and told) then return end

local A = Arrancones
local me = player.UserId
local function now() return workspace:GetServerTimeNow() end
local function origin() return player:GetAttribute("Origin") == "McAllen" and "McAllen" or "Mochis" end
-- miles in Texas, kilometers in Sinaloa, like the gauges
local function units() if origin() == "McAllen" then return 0.621, "mph" end return 1, "km/h" end
local function fast(speed)
	local k, unit = units()
	return math.floor(speed * k + 0.5) .. " " .. unit
end

---------------------------------------------------------------------
-- What the server says
---------------------------------------------------------------------
local gate = { s = "libre", t = 0, n = 0, c = { 0, 0, 0, 0 } }
local function read()
	local ok, s = pcall(function() return HttpService:JSONDecode(told:GetAttribute("Estado") or "") end)
	if ok and type(s) == "table" and type(s.c) == "table" then gate = s end
end
told:GetAttributeChangedSignal("Estado"):Connect(read)
read()

local run, house, strip = Run.new(), House.new(), Strip.new()
local result, resultAt = nil, 0 -- what the server sent, until the card shows it; since when
local pictured = false          -- this race ended with the picture from the sky: nobody has to look at it twice
local curtain                   -- since when it is black
local driven, mounted = 0, false -- when I last sat in something; it is a horse
local car                       -- what I drive (Vehicle/Drive)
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
end }, Slip.STYLE)

---------------------------------------------------------------------
-- Whom I run against next (what I have beaten is kept by the server)
---------------------------------------------------------------------
local function beaten()
	local won = {}
	for id in string.gmatch(player:GetAttribute("ArranconesVencidos") or "", "[^,]+") do won[id] = true end
	return won
end
local function nextRival()
	local won = beaten()
	for n, r in ipairs(A.RIVALS) do if not won[r.id] then return A.rival(n, origin()), won end end
	return A.rival(#A.RIVALS, origin()), won
end
local function announce()
	local rival, won = nextRival()
	strip:next(rival, won, A.rival(#A.RIVALS, origin()))
end
player:GetAttributeChangedSignal("ArranconesVencidos"):Connect(announce)
player:GetAttributeChangedSignal("Origin"):Connect(announce)
announce()

---------------------------------------------------------------------
-- Everybody's place on the strip
---------------------------------------------------------------------
-- what somebody drives: the model, the seat
local function rideOf(p)
	local hum = p and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	return seat and seat.Parent, seat
end
-- studs from the line to somebody's front bumper (nil = drives nothing)
local function farOf(userId)
	local m, seat = rideOf(Players:GetPlayerByUserId(userId))
	local chassis = m and m:FindFirstChild("Chassis") or seat
	return chassis and chassis.Position.X + (m and m:GetAttribute("HalfLength") or 6) - A.START or nil
end
local function standing()
	local marks, mine, up = {}, nil, {}
	for lane, id in ipairs(gate.c) do
		if id ~= 0 then
			local own = id == me
			local m = { lane = lane, me = own, far = own and run.mode ~= "libre" and run.far or farOf(id) }
			if m.far then -- (somebody who is still on the way to the line has nothing to drive yet)
				table.insert(marks, m)
				if own then mine = m end
				up[lane] = gate.s ~= "libre" and gate.s ~= "espera" or math.abs(m.far) < 3
			end
		end
	end
	if house.there and house.far and gate.r then
		table.insert(marks, { lane = house.lane, far = house.far })
		up[house.lane] = house.staged
	end
	local lead, place = nil, 1
	for _, m in ipairs(marks) do
		m.part = m.far / A.LONG
		if not lead or m.far > lead then lead = m.far end
		if mine and m ~= mine and m.far > mine.far then place += 1 end
	end
	return marks, mine and place or nil, lead, up
end

---------------------------------------------------------------------
-- The card with the slip
---------------------------------------------------------------------
local function numbers(q, name)
	return q and { name = name, react = q.react, missed = q.cambios, nitro = q.nitro, time = q.t, speed = q.v, red = q.roja } or nil
end
-- where the race was lost: the biggest difference between the two slips (against nobody: the biggest loss), and what helps
local function advice(mine, other)
	if mine.roja then return string.format("LUZ ROJA: PERDISTE %.2f", A.EARLY), "Suelta el gas en los ámbar" end
	local worst, most = nil, 0.03
	for _, what in ipairs({ "react", "cambios", "nitro" }) do
		local d = (mine[what] or 0) - (other and other[what] or 0)
		if d > most then worst, most = what, d end
	end
	local much = string.format("PERDISTE %.2f EN ", most)
	if worst == "react" then return much .. "REACCIÓN", "Gas en cuanto prenda la verde" end
	if worst == "cambios" then return much .. "CAMBIOS", "Pisa cuando se junten las marcas" end
	if worst == "nitro" then return much .. "NITRO", "Tócalo cuando las marcas salgan azules" end
	return "¡POR NADA!", "Traían lo mismo: es cosa de manejar"
end
local function headline(r)
	local by = r.carros and Upper(r.carros)
	return by and (r.gano and "¡GANASTE POR " .. by .. "!" or "TE GANARON POR " .. by) or r.gano and "¡GANASTE!" or "LLEGASTE " .. (r.lugar or "?") .. "° DE " .. (r.de or "?")
end
local function showCard(r)
	local k, unit = units()
	local other = r.contra and numbers(r.contra, Upper(r.contra.nombre))
	local out = { slip = { me = numbers(r.yo or {}, "TÚ"), other = other, k = k, unit = unit } }
	if not r.yo or not r.yo.t then
		out.title, out.color = "NO LLEGASTE A LA META", Screen.RED
		out.pay, out.payColor, out.again = "Hay que cruzar la meta manejando", Screen.GREY, "REVANCHA"
		return screen:card(out)
	end
	local mine = r.yo
	out.color, out.title = r.gano and Screen.GOLD or Screen.RED, headline(r)
	local after = r.sigue and A.rival(r.sigue, origin())
	local rival = r.rival and A.rival(r.rival, origin())
	if r.premio and r.premio > 0 then
		out.pay = "+$" .. r.premio .. (r.primera and " · PREMIO POR GANARLE" or "") .. (r.record and " · TU MEJOR TIEMPO" or "")
	elseif r.gano then
		out.pay, out.payColor = r.queda == 0 and "Ya ganaste lo de hoy en los juegos" or "¡Limpio!", Screen.GREY
	end
	if r.gano then
		out.again = after and not r.todos and "CONTRA " .. Upper(after.name) or "OTRA CARRERA"
		-- who leaves later and is faster all the same gets beaten at the start
		local c = r.contra
		if c and c.t and mine.react and c.react and (mine.t - mine.react) > (c.t - c.react) then out.tip = "¡Le ganaste en la salida! " .. (rival and rival.rider .. ": «" .. rival.lost .. "»" or "")
		elseif rival then out.tip = rival.rider .. ": «" .. rival.lost .. "»"
		else out.tip = "¿Otra? La raya no miente." end
		if after and not r.todos then out.tip ..= " Sigue " .. after.name .. " ($" .. after.prize .. ")." end
	else
		out.again = "REVANCHA"
		out.pay, out.tip = advice(mine, r.contra)
		out.payColor = Screen.AMBER
		out.tip ..= r.record and " · ¡Tu mejor tiempo!" or ""
	end
	screen:card(out)
end
local function settled()
	local r = result
	result = nil
	if r.foto and not pictured then
		-- too close to call: somebody has to look at the photo
		screen:say("FOTO FINISH…", "El Flash revisa la foto", Screen.GOLD, 1.5)
		chat("arranquefoto", 3)
		strip:click()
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
	local pro = workspace:FindFirstChild("Map")
	for _, name in ipairs({ "LosMochis_v4", "10_Arrancones", "ArranconesPro" }) do pro = pro and pro:FindFirstChild(name) end
	local list = {}
	for _, name in ipairs({ "Portico_Meta", "Puente_OffRoad" }) do
		local m = pro and pro:FindFirstChild(name)
		if m then table.insert(list, m) end
	end
	return list
end
local finish = Finish.new({ start = A.START, line = A.FINISH, way = 1, long = A.LONG, floor = A.FLOOR, lanes = A.LANES, side = 4.5, look = 1, over = over }, {
	box = function() return screen:free() end, clock = A.clock, cut = cut,
	close = function(plan)
		if result then return result.foto == true end
		local second = plan.order[2]
		return second ~= nil and A.close(second.gap / A.CAR)
	end,
	open = function()
		pictured = true
		screen:say("FOTO FINISH", "La raya, desde el cielo", Screen.GOLD)
	end,
	freeze = function(_, close)
		strip:click()
		if not close then return end
		-- nobody could see who was first
		screen:say("FOTO FINISH…", "El Flash revisa la foto", Screen.GOLD)
		chat("arranquefoto", 3)
	end,
	tell = function(plan)
		screen:photo(false) -- (now the chat may say it, too)
		local r, place = result, plan.mine.place
		if not (r and r.yo and r.yo.t) then return screen:say(place == 1 and "¡PRIMERO EN LA RAYA!" or "LLEGASTE " .. place .. "°", "Tu tiempo: " .. A.clock(took), place == 1 and Screen.GOLD or Screen.RED) end
		local other = r.contra and r.contra.t and not gate.h and " · " .. Upper(r.contra.nombre) .. " " .. A.clock(r.contra.t) or ""
		screen:say(headline(r), "TÚ " .. A.clock(r.yo.t) .. other, r.gano and Screen.GOLD or Screen.RED)
	end,
	stop = function()
		screen:photo(false)
		if result then screen:say(nil) else screen:say("¡META!  " .. A.clock(took), "Faltan los demás…", Screen.GOLD, 9) end
	end,
})
-- everybody who runs in this race
local function racers()
	local list, late = {}, gate.h or {}
	for lane, id in ipairs(gate.c) do
		local p = id ~= 0 and Players:GetPlayerByUserId(id)
		if p then
			local own = id == me
			table.insert(list, {
				lane = lane, me = own, player = not own, name = own and "TÚ" or Upper(p.DisplayName), later = (late[lane] or 0) - (late[run.lane] or 0),
				find = function() return (rideOf(p)) end, reach = own and car and Run.reach(car) or nil,
			})
		end
	end
	if house.there and gate.r then
		table.insert(list, { lane = house.lane, name = Upper(house.who.name), find = function() return house.car and house.car.model end, reach = house.data.front, tail = house.data.back })
	end
	return list
end
-- copies of them while everybody waits for the lights; their times as soon as the server has them
local function pose()
	if run.mode == "linea" and gate.s == "listos" and gate.n ~= posed then
		posed, pictured = gate.n, false
		finish:ready(racers())
	end
	if gate.n ~= posed or not finish.racers[1] then return end
	for lane, t in ipairs(gate.m or {}) do if t > 0 then finish:official(lane, t) end end
	if gate.r and gate.r.t then finish:official(gate.r.c, gate.r.t) end
end

---------------------------------------------------------------------
-- What happened to me since the last frame
---------------------------------------------------------------------
local mid = false
local lastTalk = -99
local greenAt                   -- when the green light came on for me (for the lights on the screen)
local touch = UserInputService.TouchEnabled
local CHANGE = touch and "Pisa CAMBIO cuando se junten las marcas" or "W o R cuando se junten las marcas"
local BLUE = touch and "Toca NITRO en vez de CAMBIO: vale por los dos" or "Shift o N en vez de W: vale por los dos"
-- the same while one waits for the lights, short enough for one line: for somebody new, for whoever raced before there were blue marks
local HOW = touch and "Marcas → CAMBIO · marcas azules → NITRO" or "Marcas → W o R · marcas azules → Shift o N"
local TIP = touch and "Marcas azules → NITRO en vez de CAMBIO" or "Marcas azules → Shift o N en vez de W"
local blueNow, blueBefore, learnt = false, 0, false -- the hint for the blue marks: in this race, in how many races, and whether the nitro hit one of them
-- who has done it once knows it for good (the server keeps it), whoever raced here before there were any has to hear of them too
local function knows() return learnt or player:GetAttribute("ArranconesAzul") == true end
local hinted = -99              -- when the first hint of this race came: the next one waits until one could read it
local raced, fresh = 0, 0       -- races since I came here; how often the bottle had been opened when I stood on the line
local WORDS = {                 -- what the last change was worth
	perfecto = { "¡PERFECTO!", Screen.GOLD }, bien = { "BIEN", Screen.GREEN }, temprano = { "TEMPRANO", Screen.RED }, tarde = { "TARDE", Screen.RED }, nada = { "¡CAMBIO!", Screen.RED },
	nitro = { "¡NITRO!", Screen.BLUE },
}
local function happened()
	for _, e in ipairs(run:take()) do
		local what = e[1]
		if what == "entra" then
			screen:card(nil)
			screen:say("CARRIL " .. e[2], "Tranquilo, te acomodan en la raya…", Screen.GOLD)
		elseif what == "listo" then
			remote:FireServer("listo", e[2])
			mid, greenAt = false, nil
			if not e[3] and os.clock() - lastTalk > 20 then -- (the second time it only asks again)
				lastTalk = os.clock()
				chat(mounted and "arranquecaballo" or "arranquelinea", 3)
			end
		elseif what == "quema" then
			chat("arranquequema", 2)
		elseif what == "rojo" then
			remote:FireServer("rojo")
			screen:say("¡LUZ ROJA!", "Le pisaste antes: pierdes medio segundo", Screen.RED, 1.8)
			chat("arranqueroja", 2)
		elseif what == "verde" then
			greenAt = os.clock()
			if not run.red then screen:say("¡¡PÍSALE!!", "", Screen.GREEN, 1) end
		elseif what == "arranca" then
			if run.red then continue end
			if e[2] < A.PERFECT then
				screen:say("¡SALIDA PERFECTA!", "Reacción " .. A.clock(e[2]), Screen.GOLD, 1.3)
				chat("arranqueperfecta", 2)
			elseif e[2] > 0.8 then
				screen:say("¡TE DORMISTE!", "Reacción " .. A.clock(e[2]), Screen.RED, 1.3)
				chat("arranquedormido", 2)
			else screen:say("¡¡PÍSALE!!", "Reacción " .. A.clock(e[2]), Screen.GREEN, 1) end
			raced += 1
			blueNow = false
			if raced <= 3 and next(beaten()) == nil and (raced == 1 or blueBefore > 0) then
				-- somebody who is new here: how it goes (in a fast car there is time for one hint only: the blue marks come next time)
				hinted = os.clock() + 0.9
				task.delay(0.9, function() if run.mode == "corre" then screen:say("CAMBIOS", CHANGE, Screen.GOLD, 2.4) end end)
			end
		elseif what == "cambio" then
			local w = WORDS[e[2]] or WORDS.bien
			local many = e[4] or 0
			if e[2] == "nitro" and e[5] then learnt = true end -- (opened anywhere else: the explanation comes again in the next race)
			screen:verdict(many >= 3 and e[2] ~= "nitro" and w[1] .. " ×" .. many or w[1], w[2])
			if many == 3 and e[2] ~= "nitro" then chat("arranqueritmo", 2) elseif e[2] == "nada" and math.random() < 0.5 then chat("arranquetarde", 1) end
		elseif what == "meta" then
			took = e[2]
			remote:FireServer("meta", took, e[3], { run.react, e[4][1], e[4][2], learnt })
			strip:cheer()
			screen:bar(nil)
			screen:say("¡META!  " .. A.clock(took), "a " .. fast(e[3]), Screen.GOLD, 6)
			finish:cross(took)
			if finish.busy then screen:photo(true) else
				strip:click()
				task.delay(1, cut)
			end
		elseif what == "fuera" then
			remote:FireServer("fuera")
			finish:drop()
			task.delay(1.2, cut)
			screen:bar(nil)
			screen:say("QUEDASTE FUERA", e[2] == "salio" and "Te saliste de la pista" or e[2] == "bajo" and "Te bajaste a media carrera" or "Se acabó el tiempo", Screen.RED, 3)
		elseif what == "sale" or (what == "suelto" and e[2]) then
			remote:FireServer("sale")
			screen:say(nil)
			finish:drop()
			if gate.s == "listos" or gate.s == "corre" then cut() end
		elseif what == "ocupado" then
			screen:say(e[2] == "carril" and "CARRIL OCUPADO" or "HAY CARRERA", e[2] == "carril" and "Métete al de al lado" or "En cuanto acabe, entras", Screen.GREY, 2.5)
		end
	end
end

-- the letters while one waits for the lights: who runs, what that one has to say, and how it goes for somebody who is new here
local shownAt, stood = 0, 0
local function waiting(dt)
	if run.mode ~= "linea" then stood = 0 return end
	stood += dt
	shownAt -= dt
	if shownAt > 0 then return end
	shownAt = 0.1
	if run.red then return end -- (what it says about the red light stays)
	local against = gate.r and A.rival(gate.r.id, gate.r.lado)
	if gate.s == "listos" or gate.s == "corre" then
		-- (who drives something faster lets the others go first: its own light comes later)
		local later = gate.h and gate.h[run.lane] or 0
		local ambers = A.lamps(gate.t + later - now())
		if later > 0.3 and ambers == 0 then
			screen:say("TÚ SALES DESPUÉS", string.format("Traes más carro: les das %.1f s de ventaja", later), Screen.GOLD)
		elseif ambers > 0 then screen:say("ESPERA LA VERDE…", "", Screen.GOLD)
		else screen:say("SUELTA EL GAS", "Tres ámbar, verde… ¡y písale!", Screen.RED) end
		return
	end
	local others = 0
	for _, id in ipairs(gate.c) do if id ~= 0 and id ~= me then others += 1 end end
	-- whoever races alone waits 4 seconds here and reads two of these lines: what one still has to learn is the second
	local learn = next(beaten()) == nil and HOW or not knows() and TIP or nil
	local lines = {}
	if against then
		table.insert(lines, "Contra " .. against.name .. " · maneja " .. against.rider)
		table.insert(lines, "«" .. against.says .. "»")
		table.insert(lines, "TIRO PAREJO: trae la misma fuerza que tú")
		table.insert(lines, "👀 " .. against.weak)
	elseif others > 0 then
		table.insert(lines, "Corren " .. others + 1 .. " carros")
		table.insert(lines, "TIRO PAREJO: el más rápido sale después")
	else table.insert(lines, "Carril " .. (run.lane or "")) end
	if learn then table.insert(lines, 2, learn) end
	table.insert(lines, "GAS = quemar llanta · FRENO = salirte")
	local left = math.ceil(gate.t - now())
	screen:say(gate.s == "espera" and left > 0 and left < 20 and "SALIMOS EN " .. left or "CARRIL " .. (run.lane or ""), lines[math.floor(stood / 2) % #lines + 1], Screen.GOLD)
end

---------------------------------------------------------------------
-- `vehicle client` asks here before my vehicle moves
---------------------------------------------------------------------
local spent = false             -- the nitro of this race is open or gone
Lead.take(function(dt, mine, input, bottle)
	car, driven, mounted = mine, os.clock(), mine.spec ~= nil and mine.spec.animal == true
	run.sky = finish.busy
	run:frame(dt, mine, input, now(), gate, me, bottle)
	Lead.walk, Lead.holds, Lead.burn, Lead.race, Lead.sky = run.walk, run.holds, run.burn, run.race, finish.showing
	if run.mode == "linea" or run.mode == "guia" then
		bottle:rest(60, 1) -- with a full bottle and a cool engine
		bottle.hot, fresh = nil, bottle.opened
	end
	spent = bottle.opened ~= fresh
end, true)

---------------------------------------------------------------------
-- The curtain, messages of the server
---------------------------------------------------------------------
local function close(word)
	curtain = os.clock()
	screen:curtain(word)
end
remote.OnClientEvent:Connect(function(what, a)
	if what == "alCarril" then
		screen:card(nil)
		close("A LA LÍNEA…")
		task.delay(0.2, function()
			task.spawn(function() pcall(function() player:RequestStreamAroundAsync(Vector3.new(A.START, 4, A.LANES[a]), 4) end) end)
			-- (on foot one is still getting in)
			local since = os.clock()
			while os.clock() - driven > 0.2 and os.clock() - since < 5 do task.wait(0.05) end
			if os.clock() - driven <= 0.2 then run:put(a) end
		end)
	elseif what == "telon" then
		if a then
			run.mode, run.cool = "libre", 0
			screen:card(nil)
			close("CALENTANDO MOTORES…")
		elseif curtain then
			curtain = nil
			screen:curtain(nil)
		end
	elseif what == "no" then
		screen:say("ESPÉRATE TANTITO", tostring(a), Screen.GREY, 3)
		if run.mode == "linea" or run.mode == "guia" then run:out() end
	elseif what == "aviso" then
		screen:say("EL BUJÍAS", tostring(a), Screen.GOLD, 3.5)
	elseif what == "resultado" and type(a) == "table" then
		result, resultAt = a, os.clock()
	elseif what == "foto" then
		strip:click()
		strip:cheer()
		if a == me then
			screen:say("FOTO DEL GANADOR 📸", "Tu nombre ya está en la pared", Screen.GOLD, 4)
			chat("arranquegana", 3)
		end
	end
end)

---------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------
RunService.PostSimulation:Connect(function(dt) finish:watch(dt, run.mode == "corre" and run.time or nil) end)
RunService.PreSimulation:Connect(function(dt)
	if os.clock() - driven > 0.4 then -- got out
		if run.mode ~= "libre" then run:lost() end
		if finish.busy then finish:drop() end
	end
	happened()
	pose()
	finish:frame(dt)
	if result and not finish.busy and os.clock() - resultAt > 0.9 then settled() end
	waiting(dt)
	house:update(dt, { gate = gate, now = now(), lane = run.lane, mode = run.mode, mine = run.mode == "corre" and run.time or nil })

	-- the lights, also on the screen: big, where the race will be in a moment
	local racing = run.mode == "corre"
	local left = racing and -run.time or gate.t + (run.lane and gate.h and gate.h[run.lane] or 0) - now()
	if run.mode == "linea" and (gate.s == "listos" or gate.s == "corre") or racing and greenAt and os.clock() - greenAt < 0.8 then
		local ambers, green = A.lamps(left)
		screen:lights({ ambers = ambers, green = racing and not run.red, red = run.red == true })
	else screen:lights(nil) end

	local marks, place, lead, up = standing()
	local running = gate.s == "corre" or racing
	local shown = racing and not (greenAt and os.clock() - greenAt < 0.8)
	if shown then
		screen:bar({ time = run.time, place = place, of = #marks, marks = marks, zone = run.mine and not spent and run.mine.zone or nil })
		if not mid and run.far > A.LONG * 0.55 then
			mid = true
			if #marks > 1 then chat(place == 1 and "arranqueva" or "arranqueatras", 2) end
		end
	elseif running and not racing and not result then
		-- who watches from the stands sees it too
		local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position
		local near = eye and A.inside(A.AREA, eye.X, eye.Z) and eye.Y < 90
		screen:bar(near and run.mode == "libre" and left < 0 and { time = -left, marks = marks, of = #marks } or nil)
	else screen:bar(nil) end
	screen:pulse(racing and run.race or nil)
	if racing and run.race and run.race.blue and run.race.shifts > 0 and not (blueNow or knows()) and os.clock() - hinted > 1.6 and blueBefore < 3 then
		blueNow, blueBefore = true, blueBefore + 1
		screen:say("¡MARCAS AZULES!", BLUE, Screen.BLUE, 2)
	end
	if running and lead and lead >= A.LONG and not strip.cheered then strip:cheer() end
	if running and lead and lead < 60 then strip.cheered = nil end
	strip:update(dt, {
		now = now(), gate = gate, left = left, up = up, red = run.red and run.lane or nil, lead = lead and A.START + lead or nil,
		smoke = math.max(run.burn, house.burn), away = house.id,
	})

	-- it opens again when the strip is there and I stand on the line
	if curtain then
		local gone = os.clock() - curtain
		local there = run.mode == "linea" and not run.fresh
		if (there and gone > 0.8) or gone > 9 then
			curtain = nil
			screen:curtain(nil)
		end
	end
end)
