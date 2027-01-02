-- The server of the horse races (src/server/Carril.server.luau), run without the game: made-up riders with phones of their own
-- (the real Shared/Carrera/Race on a dot that runs as well as we want), slow connections, people who leave, people who cheat.
-- How good a rider is stands in `behind`: so many seconds slower than a perfect run of that horse.
--   lune run race_server.luau                  -> what happened and "RESULT: OK"
--   lune run race_server.luau crowd [minutes] [seed]   -> only the long one: riders who do anything at any time
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Carril.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local CFrameX = setmetatable({ lookAlong = function(p, d) return CF.lookAt(p, p + d) end }, { __index = CF })
local WEST = V3.new(-1, 0, 0)
local Carril = luau.load(fs.readFile(root .. "src/shared/Carril.luau"), { debugName = "Carril" })()
local Pace, Mine = require("../../src/shared/Carrera/Pace"), require("./racing").Mine
local Shared = { Carril = Carril, Carrera = { Pace = Pace, Mine = Mine }, Upper = require("../../src/shared/Upper") }
local Race = luau.load(fs.readFile(root .. "src/shared/Carrera/Race.luau"), {
	debugName = "Race", environment = { Vector3 = V3, CFrame = CFrameX, script = { Parent = { Pace = Pace, Mine = Mine, Parent = Shared } }, require = function(what) return what end },
})()
-- how the made-up riders run: a perfect run, stretched to the time they need
local PLAIN = { react = 0.25, off = 0, early = 0, nitro = { 0, 1 } }
local plans = {}
local function plan(top)
	plans[top] = plans[top] or Pace.plan(Pace.HORSES, Pace.strength({ MaxSpeed = top, Accel = 26 }), Carril.LONG, PLAIN, 1)
	return plans[top]
end
local function best(top) return Pace.best(Pace.HORSES, Pace.strength({ MaxSpeed = top, Accel = 26 }), Carril.LONG) end
local BEST = best(48) -- (a horse nothing was bought for)

local bad, quiet = 0, false
local function check(ok, what)
	if not ok then bad += 1 end
	if not ok or not quiet then print((ok and "  ok   " or "  !!!  ") .. what) end
	return ok
end
local function near(a, b, by) return type(a) == "number" and math.abs(a - b) <= by end

---------------------------------------------------------------------
-- a world with a clock of its own
---------------------------------------------------------------------
local spawn -- (as in Roblox every listener runs in a thread of its own)
local function Signal()
	local s = { list = {} }
	function s:Connect(f) table.insert(s.list, f) return { Disconnect = function() table.remove(s.list, table.find(s.list, f) or 0) end } end
	function s:Fire(...) for _, f in table.clone(s.list) do spawn(f, ...) end end
	return s
end
local function newWorld(o)
	o = o or {}
	local W = { clock = 1000, later = {}, warns = {}, paid = {}, sent = {}, boards = {}, saved = o.saved or {}, ordered = o.ordered or {}, random = math.random, given = {}, clips = {} }
	local function at(t, f, ...) table.insert(W.later, { t = t, f = f, n = #W.later, a = table.pack(...) }) end
	W.at = at
	local task = {}
	local function resume(co, ...)
		local ok, err = coroutine.resume(co, ...)
		if not ok then table.insert(W.warns, tostring(err)) end
	end
	function task.spawn(f, ...) local co = coroutine.create(f) resume(co, ...) return co end
	spawn = task.spawn
	function task.delay(s, f, ...) at(W.clock + s, function(...) task.spawn(f, ...) end, ...) end
	function task.wait(s) local co = coroutine.running() at(W.clock + (s or 0), function() resume(co) end) return coroutine.yield() end
	local function label(name) return { Name = name, Text = "", IsA = function(_, c) return c == "TextLabel" end } end
	local function thing(attributes, labels)
		local t = { attributes = attributes, labels = {} }
		for _, n in labels do t.labels[n] = label(n) end
		function t:GetAttribute(n) return attributes[n] end
		function t:GetDescendants() local l = {} for _, x in t.labels do table.insert(l, x) end return l end
		return t
	end
	W.all, W.clockBoard = thing({ Que = "todo" }, { "Titulo", "Reloj", "Lista", "Record" }), thing({ Que = "reloj" }, { "Reloj" })
	W.wall = thing({ Centro = V3.new(143, 0.5, 616) }, { "Nombre", "Raya", "Raya2", "Raya3" })
	local nacho = { IsA = function(_, c) return c == "BasePart" end, FindFirstChild = function() return nil end }
	local tags = { CarrilTablero = { W.all, W.clockBoard }, CarrilGanador = { W.wall }, CarrilNacho = { nacho } }

	W.Players = { list = {}, PlayerAdded = Signal(), PlayerRemoving = Signal() }
	function W.Players:GetPlayers() return table.clone(self.list) end
	function W.Players:GetNameFromUserIdAsync(id) return "Web" .. id end
	W.Heartbeat = Signal()
	local remote = { OnServerEvent = Signal() }
	function remote:FireClient(p, ...) table.insert(W.sent, { p = p, t = W.clock, ... }) if p.phone then p.phone(...) end end
	function remote:FireAllClients(...) for _, p in W.Players:GetPlayers() do self:FireClient(p, ...) end end
	W.remote = remote
	local estado = { Parent = nil }
	function estado:SetAttribute(_, text)
		W.text = text
		W.state = serde.decode("json", text)
		if W.onState then W.onState(W.state, text) end
	end
	local function store(name)
		local s = {}
		W.saved[name] = W.saved[name] or {}
		local function slow() if o.slow then task.wait(o.slow) end if W.storeDown then error("the store is down") end end
		function s:GetAsync(k) slow() local v = W.saved[name][k] return v and serde.decode("json", v) or nil end
		function s:UpdateAsync(k, f)
			slow()
			local v = W.saved[name][k]
			local new = f(v and serde.decode("json", v) or nil)
			if new ~= nil then W.saved[name][k] = serde.encode("json", new) end
		end
		return s
	end
	local function ordered(_, name, scope)
		local key = name .. "/" .. scope
		W.ordered[key] = W.ordered[key] or {}
		local s = {}
		function s:UpdateAsync(k, f) if W.storeDown then error("the store is down") end W.ordered[key][k] = f(W.ordered[key][k]) end
		function s:GetSortedAsync(up, n)
			if W.storeDown then error("the store is down") end
			local l = {}
			for k, v in W.ordered[key] do table.insert(l, { key = k, value = v }) end
			table.sort(l, function(a, b) return up == (a.value < b.value) and a.value ~= b.value end)
			for i = #l, n + 1, -1 do l[i] = nil end
			return { GetCurrentPage = function() return l end }
		end
		return s
	end
	-- the other scripts of the game, as far as this one needs them
	W.left = {} -- what is left today of the limit of the games
	local functions = {
		Economia = function(what, p, n) table.insert(W.paid, { p = p, n = n, why = "premio" }) p.feria += n return true end,
		Streaming = function(what, p, a, b)
			if what == "grabar" then table.insert(W.clips, p) return true end
			if what == "evento" then return true end
			assert(what == "juego", what)
			W.left[p] = W.left[p] or 600
			local pays = math.min(a, W.left[p])
			W.left[p] -= pays
			p.feria += pays
			table.insert(W.paid, { p = p, n = pays, why = "juego", d = b })
			return { pagado = pays, queda = W.left[p] }
		end,
		Caballos = function(p, cf)
			if W.noHorses then return false end
			table.insert(W.given, { p = p, cf = cf })
			at(W.clock + 0.35, function() if p.Parent then p:mount(cf) end end)
			return true
		end,
	}
	local services = {
		Players = W.Players, RunService = { Heartbeat = W.Heartbeat }, ReplicatedStorage = { WaitForChild = function()
			return { WaitForChild = function(_, n) return n == "Carrera" and { WaitForChild = function(_, x) return Shared.Carrera[x] end } or Shared[n] end }
		end }, HttpService = { JSONEncode = function(_, t) return serde.encode("json", t) end },
		ServerStorage = { FindFirstChild = function(_, n) return functions[n] and { Invoke = function(_, ...) return functions[n](...) end } or nil end },
		CollectionService = { GetTagged = function(_, t) return tags[t] or {} end, GetInstanceAddedSignal = function() return Signal() end },
		DataStoreService = { GetDataStore = function(_, n) return store(n) end, GetOrderedDataStore = ordered },
	}
	local env = {
		game = { GetService = function(_, n) return assert(services[n], n) end }, workspace = { GetServerTimeNow = function() return W.clock end, FindFirstChild = function(_, n) return n == "Map" and { GetAttribute = function(_, a) return a == "CarrilLargo" and not o.oldMap and 1 or nil end } or nil end }, task = task, Vector3 = V3, CFrame = CFrameX,
		require = function(what) return what end, warn = function(...) table.insert(W.warns, table.concat({ ... }, " ")) end, print = function() end,
		os = { clock = function() return W.clock end, time = function() return 1798761600 + math.floor(W.clock) end },
		Random = { new = function() return { NextNumber = function(_, a, b) return (a or 0) + ((b or 1) - (a or 0)) * W.random() end, NextInteger = function(_, a, b) return a + math.floor(W.random() * (b - a + 0.999999)) end } end },
		Instance = { new = function(c)
			if c == "RemoteEvent" then return remote elseif c == "Configuration" then return estado end
			assert(c == "ProximityPrompt", c)
			W.nacho = { Triggered = Signal() }
			return W.nacho
		end },
	}
	local code = fs.readFile(root .. "src/server/Carril.server.luau")
	local co = coroutine.create(luau.load(code, { debugName = "Carril.server", environment = env }))
	resume(co)

	---------------------------------------------------------------- a player
	local id = o.first or 100
	function W.player(p)
		p = p or {}
		id += 1
		p.UserId = p.UserId or id
		p.Name, p.DisplayName = "Jinete" .. id, p.name or "Jinete" .. id
		p.Parent, p.feria, p.results, p.heard, p.lag = W.Players, 0, {}, {}, p.lag or 0.06
		p.attributes = { Origin = p.origin or "Mochis" }
		function p:GetAttribute(n) return p.attributes[n] end
		function p:SetAttribute(n, v) p.attributes[n] = v end
		local hum = { Health = 100 }
		local rootPart = { Position = V3.new(200, 3, 560), AssemblyLinearVelocity = V3.zero }
		p.hum, p.root = hum, rootPart
		p.Character = { FindFirstChildOfClass = function() return hum end, FindFirstChild = function(_, n) return n == "HumanoidRootPart" and rootPart or nil end }
		local horse = { attributes = { VehicleKey = "Caballo", OwnerUserId = p.UserId, MaxSpeed = p.top or 48, Accel = 26 } }
		function horse:GetAttribute(n) return horse.attributes[n] end
		function horse:GetAttributes() return table.clone(horse.attributes) end
		p.horse = horse
		function horse:FindFirstChild(n) return n == "Chassis" and horse.chassis or nil end
		horse.chassis = { Position = V3.zero, CFrame = CF.new(), AssemblyLinearVelocity = V3.zero }
		local seat = { Parent = horse }
		-- its own horse: a dot
		local car = { chassis = horse.chassis, sim = { forward = 0 } }
		local function go(cf) horse.chassis.CFrame, horse.chassis.Position, rootPart.Position = cf, cf.Position, cf.Position end
		function car:go(v) car.sim.forward, horse.chassis.AssemblyLinearVelocity = v, horse.chassis.CFrame.LookVector * v end
		function car:place(cf) go(cf) car:go(0) end
		p.car = car
		function p:mount(cf) go(cf) hum.SeatPart = seat end
		function p:off() hum.SeatPart = nil if p.race.mode ~= "libre" then p.race:lost() end p:tellAll() end
		-- rides in from behind into that stall
		function p:ride(lane) p:mount(CFrameX.lookAlong(V3.new(838, 1.65, Carril.LANES[lane] + 1), WEST)) car:go(10) end
		p.race = Race.new()
		p.gate = { s = "libre", t = 0, c = { 0, 0, 0, 0, 0, 0 } }
		function p:say(...) local a = table.pack(...) at(W.clock + p.lag, function() if p.Parent then remote.OnServerEvent:Fire(p, table.unpack(a, 1, a.n)) end end) end
		p.phone = function(...)
			local a = table.pack(...)
			at(W.clock + p.lag, function()
				table.insert(p.heard, a[1] .. (type(a[2]) == "string" and ": " .. a[2] or ""))
				if a[1] == "alCajon" then p.race:put(a[2])
				elseif a[1] == "telon" and a[2] then p.race.mode, p.race.cool = "libre", 0
				elseif a[1] == "no" then if p.race.mode == "cajon" or p.race.mode == "guia" then p.race:out() end
				elseif a[1] == "resultado" then table.insert(p.results, a[2]) if p.onResult then p.onResult(a[2]) end end
			end)
		end
		function p:tellAll()
			for _, e in p.race:take() do
				local what = e[1]
				p.last = what
				if what == "listo" then p:say("listo", e[2]) p.early = false
				elseif what == "falso" then p.early = true
				elseif what == "meta" then p.real = e[2] p:say("meta", e[2], e[3], p.early, { p.race.react, e[4][1], e[4][2], p.azul })
				elseif what == "fuera" then p:say("fuera")
				elseif what == "sale" or (what == "suelto" and e[2]) then p:say("sale")
				elseif what == "abre" then p.opened = W.clock end
			end
		end
		-- to the line it takes that much longer than a perfect run
		function p:takes(behind) p.behind = behind end
		function p:frame(dt)
			if not hum.SeatPart then return end
			local input = { gas = p.race.mode == "corre" and p.race.time > 0.25 and 1 or 0, brake = p.braking and 1 or 0, hand = 0, steer = 0, nitro = false, trick = false }
			if p.pressing then input.gas = 1 end
			p.race:frame(dt, car, input, W.clock, p.gate, p.UserId)
			if p.race.mode == "corre" then
				-- (with several players all horses get the strength of the best one: the race says so)
				local k = p.gate.k and p.gate.k[p.race.lane]
				local top = type(k) == "table" and k[1] or horse.attributes.MaxSpeed
				local far, speed = Pace.where(plan(top), p.race.time * plan(top).time / (best(top) + p.behind))
				if p.slowdown then far, speed = far * p.slowdown, speed * p.slowdown end
				go(CFrameX.lookAlong(V3.new(Carril.stall(1) - far, 1.65, Carril.LANES[p.race.lane or 3]), WEST))
				car:go(speed)
			elseif p.race.mode == "frena" then
				car:go(math.max(0, car.sim.forward - 45 * dt))
				go(horse.chassis.CFrame + WEST * car.sim.forward * dt)
			end
			p:tellAll()
		end
		table.insert(W.Players.list, p)
		W.Players.PlayerAdded:Fire(p)
		p:takes(p.behind or 0.6)
		return p
	end
	function W.gone(p)
		W.Players.PlayerRemoving:Fire(p)
		table.remove(W.Players.list, table.find(W.Players.list, p))
		p.Parent = nil
	end
	W.onState = function(s) for _, p in W.Players.list do at(W.clock + p.lag, function() p.gate = s end) end end
	function W.step(dt)
		W.clock += dt
		table.sort(W.later, function(a, b) return a.t < b.t or (a.t == b.t and a.n < b.n) end)
		local due = {}
		while W.later[1] and W.later[1].t <= W.clock do table.insert(due, table.remove(W.later, 1)) end
		for _, q in due do q.f(table.unpack(q.a, 1, q.a.n)) end
		for _, p in W.Players:GetPlayers() do p:frame(dt) end
		W.Heartbeat:Fire(dt)
	end
	-- until f() says so; returns how long it took, or nil
	function W.till(f, limit)
		local from = W.clock
		while W.clock - from < (limit or 60) do
			W.step(1 / 30)
			if f() then return W.clock - from end
		end
		return nil
	end
	function W.pass(s) local till = W.clock + s while W.clock < till do W.step(1 / 30) end end
	function W.free() return W.state.s == "libre" end
	W.step(1 / 30)
	return W
end

---------------------------------------------------------------------
local only, minutes, seed = process.args[1], tonumber(process.args[2]) or 30, tonumber(process.args[3]) or 1
if only ~= "crowd" then
	print("alone: a horse of the house comes")
	do
		local W = newWorld()
		local p = W.player({ name = "Eze", behind = 0.6 })
		check(W.state.s == "libre" and W.nacho ~= nil and string.find(W.all.labels.Lista.Text, "QUIÉN SE AVIENTA", 1, true) ~= nil, "nobody there: the board invites")
		p:ride(3)
		check(W.till(function() return W.state.s == "espera" end, 3) ~= nil, "somebody rides into stall 3")
		check(W.state.c[3] == p.UserId, "the stall is theirs")
		W.step(0.1) W.step(0.1)
		local r = W.state.r
		check(r and r.id == 1 and r.c == 4 and r.t > BEST + 1.2 and r.t < BEST + 3.2, string.format("La Chancla comes into stall 4 and needs %.3f s today; a perfect run: %.3f", r and r.t or 0, BEST))
		check(table.concat(r.k, " ") == table.concat(W.state.k[3], " ") and r.k[1] == 48 and W.state.k[1] == 0, "as strong as my horse: " .. table.concat(r.k, " "))
		check(near(Pace.rival(Carril, Carril.rival(1, "Mochis"), r.k, r.q).time, r.t, 0.001), "every phone works out the same run from that")
		-- the garage is late with the upgrades
		p.horse.attributes.MaxSpeed = 58
		W.pass(0.3)
		check(W.state.r.k[1] == 58 and W.state.k[3][1] == 58 and W.state.r.t < r.t - 1, "better feed a moment later: the rival has it too")
		p.horse.attributes.MaxSpeed = 48
		W.pass(0.3)
		local waited = W.till(function() return W.state.s == "listos" end, 20)
		check(near(waited, 3.4, 0.4), string.format("the gate waits %.1f s for others", waited or -1))
		check(#W.clips == 1 and W.clips[1] == p, "the clip starts")
		local hold = W.state.t - W.clock
		check(hold > 1.8 and hold < 3.7, string.format("the bell rings %.2f s later", hold))
		check(string.find(W.all.labels.Lista.Text, "3 · Eze\n4 · La Chancla", 1, true) ~= nil, "the board says who stands where")
		local bell = W.state.t
		check(W.till(function() return p.race.mode == "corre" end, 5) ~= nil and near(p.opened, bell, 0.05), "the doors open when the bell rings")
		check(W.till(function() return #p.results == 1 end, 30) ~= nil, "a result arrives")
		r = p.results[1]
		check(r.gano and r.lugar == 1 and r.de == 2 and near(r.tiempo, BEST + 0.6, 0.03), string.format("won in %.2f s", r.tiempo or 0))
		check(near(r.yo.react + r.yo.ritmo + r.yo.espuelas, r.yo.t - BEST, 0.01) and near(r.el.react + r.el.ritmo + r.el.espuelas, r.el.t - BEST, 0.01) and r.el.nombre == "La Chancla",
			string.format("where the time went: start %.3f, out of step %.3f, spurs %.3f; La Chancla %.3f %.3f %.3f", r.yo.react or -1, r.yo.ritmo or -1, r.yo.espuelas or -1, r.el.react, r.el.ritmo, r.el.espuelas))
		check(r.cuerpos == "un titipuchal de cuerpos" or tonumber(string.match(r.cuerpos or "", "^%d+") or 0) > 4 and not r.foto, "by " .. tostring(r.cuerpos) .. " over " .. tostring(r.el.nombre))
		check(r.premio == 100 and r.primera and p.feria == 100, "$100, once")
		check(p.attributes.CarrilVencidos == "chancla" and near(p.attributes.CarrilMejor, BEST + 0.6, 0.03) and r.sigue == 2 and not r.todos, "El Churro is next")
		check(W.paid[#W.paid].d.gano and W.paid[#W.paid].n == 0, "the chat hears about it, and no money twice")
		W.pass(1)
		check(string.find(W.all.labels.Record.Text, "Eze · 1", 1, true) ~= nil, "record of the week: " .. W.all.labels.Record.Text)
		check(W.saved.DeCeroAStreamer_Carril_v1["u_" .. p.UserId] ~= nil, "it is kept")
		check(p.attributes.CarrilAzul == nil, "has not used the spurs on a blue mark yet: its phone goes on explaining them")
		check(W.till(W.free, 8) ~= nil, "and the gate is free again")
		check(W.state.r == nil and W.state.c[3] == 0, "nobody in it")
		-- the winner's circle
		p:mount(CF.new(143, 1.65, 616))
		W.pass(0.5)
		check(W.wall.labels.Nombre.Text == "¡GANÓ EZE!" and string.find(W.wall.labels.Raya2.Text, "LE GANÓ A LA CHANCLA", 1, true) ~= nil, "the photo in the circle: " .. W.wall.labels.Nombre.Text .. " " .. W.wall.labels.Raya2.Text)

		-- loses against the next one
		p:takes(3)
		p.race.cool = 0
		p:ride(1)
		check(W.till(function() return #p.results == 2 end, 40) ~= nil, "again")
		r = p.results[2]
		check(not r.gano and r.lugar == 2 and r.el.nombre == "El Churro" and not r.premio and p.feria == 100 and r.el.t < r.yo.t and r.sigue == 2, "El Churro wins: no money, the same one again")
		check(r.mejor and near(r.mejor, BEST + 0.6, 0.03) and not r.record, "the best time stays")

		-- REVANCHA
		local from = W.clock
		p:takes(0.6)
		p:say("otra")
		check(W.till(function() return p.race.mode == "cajon" end, 6) ~= nil and W.clock - from < 1.2, string.format("REVANCHA: back in the gate after %.1f s", W.clock - from))
		check(W.till(function() return #p.results == 3 end, 40) ~= nil and p.results[3].gano and p.results[3].premio == 150 and p.feria == 250, "and this time it pays $150")
		-- all the others
		p:takes(0.12)
		local expected = { 200, 300, 450, 700, 1200 }
		for i, prize in expected do
			W.pass(0.5)
			p:say("otra")
			W.till(function() return #p.results == 3 + i end, 50)
			r = p.results[3 + i]
			check(r and r.gano and r.premio == prize and r.primera and (r.todos == true) == (i == 5), r and r.el.nombre .. ": $" .. tostring(r.premio) or "no result")
		end
		check(r.el.nombre == "Texas Thunder", "the star for somebody from Los Mochis")
		check(p.feria == 3100, "altogether $" .. p.feria)
		-- and now it is a game like the others
		for i = 1, 9 do
			W.pass(0.5)
			p:say("otra")
			W.till(function() return #p.results == 8 + i end, 50)
		end
		r = p.results[17]
		check(r ~= nil and r.todos and p.feria == 3700 and r.premio == 0 and r.queda == 0, "beaten them all: $" .. p.feria - 3100 .. " more today, then nothing")
		local last = {}
		for i = #Carril.RIVALS - 2, #Carril.RIVALS do last[Carril.rival(i, "Mochis").name] = true end
		for i = 9, 17 do if not last[p.results[i].el.nombre] then check(false, p.results[i].el.nombre .. " comes again, and is easy") end end
		check(#W.warns == 0, "no warnings " .. table.concat(W.warns, " | "))
	end

	print("somebody from McAllen meets the other star")
	do
		local W = newWorld({ saved = { DeCeroAStreamer_Carril_v1 = { u_500 = serde.encode("json", { won = { chancla = true }, duelo = { chancla = true, churro = true, comadre = true, tamarindo = true, chamuco = true, fantasma = true }, best = 50, races = 9, wins = 6 }) } }, slow = 2, first = 499 })
		local p = W.player({ origin = "McAllen", behind = 0.12 })
		W.pass(3)
		p:ride(6)
		W.till(function() return #p.results == 1 end, 40)
		local r = p.results[1]
		check(r and r.el.nombre == "El Consentido" and r.premio == 1200 and r.todos and r.record, "El Consentido, $1200, what was beaten before counts")
		W.pass(3)
		local s = serde.decode("json", W.saved.DeCeroAStreamer_Carril_v1.u_500)
		check(s.duelo.estrella and s.duelo.chancla and s.won.chancla and not s.won.estrella and s.races == 10 and s.wins == 7, "kept: everything that was won")
	end

	print("somebody who had beaten them all before the races were fair")
	do
		local W = newWorld({ saved = { DeCeroAStreamer_Carril_v1 = { u_600 = serde.encode("json", { won = { chancla = true, churro = true, comadre = true, tamarindo = true, chamuco = true, fantasma = true, estrella = true }, best = 8.1, races = 30, wins = 20 }) } }, first = 599 })
		local p = W.player()
		W.pass(0.5)
		check(p.attributes.CarrilVencidos == "" and p.attributes.CarrilMejor == 8.1, "starts the list again, the best time stays")
		p.azul = true
		p:ride(2)
		W.till(function() return #p.results == 1 end, 40)
		check(p.results[1].el.nombre == "La Chancla" and p.results[1].premio == 100, "La Chancla pays again")
		check(p.attributes.CarrilAzul == true, "has hit a blue mark with the spurs: no more explaining")
		W.pass(1)
		local s = serde.decode("json", W.saved.DeCeroAStreamer_Carril_v1.u_600)
		check(s.won.estrella and s.won.fantasma and s.duelo.chancla and not s.duelo.estrella and s.races == 31 and s.best == 8.1 and s.azul == true, "nothing is lost of what was there")
	end

	print("the store answers late, or not at all")
	do
		local W = newWorld({ saved = { DeCeroAStreamer_Carril_v1 = { u_501 = serde.encode("json", { duelo = { chancla = true }, best = 11, races = 4, wins = 1, azul = true }) } }, slow = 60, first = 500 })
		local p = W.player()
		p:ride(2)
		W.till(function() return #p.results == 1 end, 40)
		check(p.results[1].el.nombre == "La Chancla" and p.results[1].premio == 100, "nobody knows yet what was beaten")
		W.pass(200)
		check(p.attributes.CarrilVencidos == "chancla" and p.attributes.CarrilMejor == 11, "the old best time is back: " .. tostring(p.attributes.CarrilMejor))
		check(p.attributes.CarrilAzul == true and serde.decode("json", W.saved.DeCeroAStreamer_Carril_v1.u_501).azul == true, "and that it knows the blue marks")
		local down = newWorld()
		down.storeDown = true
		local q = down.player()
		q:ride(2)
		check(down.till(function() return #q.results == 1 end, 40) ~= nil and q.results[1].gano, "without any store one can race as well")
	end

	print("two riders")
	do
		local W = newWorld()
		local a, b = W.player({ name = "Ana", behind = 0.5 }), W.player({ name = "Beto", behind = 0.52, lag = 0.3, top = 64 })
		a:ride(3)
		W.pass(2)
		check(W.state.r ~= nil, "a horse of the house is ready")
		b:ride(5)
		W.pass(2)
		check(W.state.r == nil and W.state.c[3] == a.UserId and W.state.c[5] == b.UserId, "it leaves when the second rider comes")
		W.till(function() return W.state.s == "listos" end, 20)
		check(W.state.k[3][1] == 64 and W.state.k[5][1] == 64, "Beto bought a lot for the horse: now Ana's is as strong")
		check(W.state.m == nil, "nobody has a time yet")
		W.till(function() return W.state.m ~= nil end, 40)
		check(W.state.m[3] > 0 and W.state.m[5] == 0 and #b.results == 0, string.format("Ana is there: everybody's phone hears her time (%.3f), before there is a result", W.state.m[3]))
		W.till(function() return #a.results == 1 and #b.results == 1 end, 40)
		local x, y = a.results[1], b.results[1]
		check(x.gano and not y.gano and x.el.nombre == "Beto" and y.el.nombre == "Ana" and x.lugar == 1 and y.lugar == 2, "Ana beats Beto")
		check(x.foto and y.foto and x.cuerpos == y.cuerpos, string.format("by %s: a photo", x.cuerpos))
		check(W.state.m[3] == x.tiempo and W.state.m[5] == y.tiempo, "the times of the photo are those of the result")
		check(a.feria == 45 and b.feria == 0, "$" .. a.feria .. " for beating somebody real")
		check(string.find(W.all.labels.Lista.Text, "1°  Ana  %d+%.%d+ s\n2°  Beto") ~= nil, "both on the board")
		-- both want to go again
		a:say("otra")
		W.pass(0.5)
		check(W.state.s == "foto", "one wants to go again: the result stays")
		b:say("otra")
		W.pass(1.4)
		check(W.state.s == "espera" and a.race.mode == "cajon" and b.race.mode == "cajon", "both do: straight back into the gate")
		W.till(function() return #a.results == 2 and #b.results == 2 end, 40)
		check(a.results[2].gano, "and again")
	end

	print("a full gate, and one too many")
	do
		local W = newWorld()
		local riders = {}
		for i = 1, 6 do
			riders[i] = W.player({ behind = i * 0.2, lag = 0.03 * i, top = 48 + 3 * i })
			riders[i]:ride(i)
			W.pass(0.3)
		end
		W.pass(1.6)
		local late = W.player()
		late:mount(CF.new(210, 1.65, 560))
		W.nacho.Triggered:Fire(late)
		W.pass(0.3)
		check(late.heard[1] == "aviso: Ya no hay cajones. Entras en la que sigue.", "the seventh hears: " .. tostring(late.heard[1]))
		W.till(function() return #riders[6].results == 1 end, 40)
		local places = {}
		for i, p in riders do places[i] = p.results[1] and p.results[1].lugar or "-" end
		check(table.concat(places, " ") == "1 2 3 4 5 6", "places " .. table.concat(places, " "))
		check(riders[1].feria == 30 + 15 * 5, "$" .. riders[1].feria .. " for the first of six")
		check(W.till(function() return late.race.mode == "cajon" end, 8) ~= nil, "the seventh is brought into the gate")
		W.till(function() return #late.results == 1 end, 40)
		check(late.results[1] and late.results[1].gano and late.results[1].el.nombre == "La Chancla", "and runs")
	end

	print("on foot, to Don Nacho")
	do
		local W = newWorld()
		local p = W.player()
		W.nacho.Triggered:Fire(p)
		W.pass(1.2)
		check(#W.given == 1 and near(W.given[1].cf.Position.X, 821.4, 0.01) and near(W.given[1].cf.Position.Z, 662, 0.01) and W.given[1].cf.LookVector.X < -0.99, "gets a horse in stall 3, looking down the track")
		check(table.find(p.heard, "telon") ~= nil, "behind a curtain")
		-- (the phone notices by itself that it stands in a stall)
		check(W.till(function() return #p.results == 1 end, 40) ~= nil and p.results[1].gano, "and runs")
		W.till(W.free, 10)
		p.hum.SeatPart = nil
		W.noHorses = true
		W.nacho.Triggered:Fire(p)
		W.pass(0.6)
		check(table.find(p.heard, "no: Tu caballo anda en el potrero. Inténtalo otra vez.") ~= nil and W.state.s == "libre", "no horse there: says so, and the gate stays free")
		p.hum.Health = 0
		W.noHorses = false
		W.nacho.Triggered:Fire(p)
		W.pass(0.5)
		check(W.state.s == "libre" and #W.given == 1, "nobody puts a dead rider on a horse")
	end

	print("changing one's mind, getting off, leaving the game")
	do
		local W = newWorld()
		local p = W.player()
		p:ride(3)
		W.pass(2.5)
		p.braking = true
		W.pass(3)
		check(W.state.s == "libre" and p.race.mode == "libre" and p.last == "suelto" or W.state.c[3] == 0, "the brake leads it out, the gate is free")
		p.braking = false
		p:off()
		W.pass(3)
		p.race.cool = 0
		p:ride(3)
		W.pass(2.5)
		p:off()
		W.pass(0.5)
		check(W.state.s == "libre", "off the horse in the stall: free")
		p.race.cool = 0
		p:ride(3)
		W.till(function() return p.race.mode == "corre" end, 20)
		W.pass(4)
		p:off()
		check(W.till(function() return #p.results == 1 end, 3) ~= nil and not p.results[1].gano and p.results[1].tiempo == nil, "off during the race: NO LLEGASTE, at once")
		W.till(W.free, 10)
		p.race.cool = 0
		p:ride(3)
		W.till(function() return p.race.mode == "corre" end, 20)
		W.pass(3)
		W.gone(p)
		check(W.till(W.free, 8) ~= nil, "gone in the middle of the race: the gate is free again")
		local a, b = W.player({ behind = 0.3 }), W.player({ behind = 1.3 })
		a:ride(3) b:ride(4)
		W.till(function() return a.race.mode == "corre" end, 20)
		W.till(function() return a.race.mode == "frena" end, 20)
		W.pass(0.1)
		W.gone(a)
		W.till(function() return #b.results == 1 end, 20)
		check(b.results[1].lugar == 2 and b.results[1].el.nombre == a.DisplayName, "the winner left right after the line: still the winner")
		check(#W.warns == 0, "no warnings " .. table.concat(W.warns, " | "))
	end

	print("somebody who never arrives, somebody slow")
	do
		local W = newWorld()
		local a, b = W.player({ behind = 0.3 }), W.player({ behind = 1.3 })
		b.slowdown = 0.3
		a:ride(3) b:ride(4)
		W.till(function() return a.race.mode == "frena" end, 30)
		local t = W.till(function() return #a.results == 1 end, 30)
		W.pass(0.2)
		check(near(t, 9, 0.5), string.format("the first one waits %.1f s for the others", t or -1))
		check(a.results[1].gano and a.results[1].el == nil and a.results[1].de == 2 and b.results[1] and b.results[1].tiempo == nil and b.results[1].el.nombre == a.DisplayName, "won, the other one did not arrive and hears who did")
		W.pass(40)
		local c = newWorld()
		local d = c.player()
		d.slowdown = 0.1
		d:ride(3)
		check(c.till(function() return #d.results == 1 end, 60) ~= nil and d.results[1].tiempo == nil, "alone and asleep: over after the limit")
		check(c.till(c.free, 8) ~= nil, "and the gate is free")
	end

	print("a map from before the long track")
	do
		local W = newWorld({ oldMap = true })
		W.pass(3)
		check(W.state == nil and W.nacho == nil and #W.sent == 0 and #W.warns == 0, "no gate, no races, no warnings")
	end

	print("people who cheat")
	do
		local W = newWorld()
		local p = W.player()
		p:mount(CF.new(210, 1.65, 560))
		p:say("listo", 3)
		W.pass(0.5)
		check(W.state.s == "libre", "not into the gate from the plaza")
		for _, x in { "3", -1, 7, 0 / 0, 1e9 } do p:say("listo", x) p:say("meta", x, x, x) p:say("meta", x, x, x, { x, x, x }) p:say("meta", x, x, x, x) end
		p:say("meta") p:say() p:say("otra", 1, 2, 3) p:say({}) p:say("sale") p:say("fuera")
		W.pass(0.5)
		check(#W.warns == 0, "nonsense does nothing " .. table.concat(W.warns, " | "))
		W.pass(8) W.till(W.free, 60)
		p.feria = 0
		local n = #p.results
		p.race.mode, p.race.cool = "libre", 0
		p:ride(3)
		W.till(function() return W.state.s == "espera" end, 5)
		p:say("meta", 8, 60)
		W.till(function() return p.race.mode == "corre" end, 20)
		p:say("meta", 8, 60)
		W.till(function() return #p.results == n + 1 end, 50)
		check(p.results[n + 1].tiempo == nil and p.feria == 0 or near(p.results[n + 1].tiempo, BEST + 0.6, 0.05), "a time that can't be true: not arrived, or only the real one counts")
		W.till(W.free, 10)
		-- at the line, and a little faster than anybody can be with that horse
		p.race.mode, p.race.cool = "libre", 0
		p:ride(3)
		W.till(function() return p.race.mode == "corre" and p.race.time > BEST + 0.4 end, 40)
		p:say("meta", BEST - 0.15, 60)
		n = #p.results
		W.till(function() return #p.results == n + 1 end, 20)
		check(p.results[n + 1].tiempo == nil, "faster than a perfect run: does not count")
		W.till(W.free, 10)
		-- at the line, with a time shorter than it was
		p.race.mode, p.race.cool = "libre", 0
		p:takes(8)
		p:ride(3)
		W.till(function() return p.race.mode == "corre" and p.race.time > BEST + 7.6 end, 40)
		p:say("meta", BEST + 0.1, 60)
		n = #p.results
		W.till(function() return #p.results == n + 1 end, 20)
		check(p.results[n + 1].tiempo and p.results[n + 1].tiempo > BEST + 3.4, "eight seconds too fast counts at most four: " .. tostring(p.results[n + 1].tiempo))
		W.till(W.free, 10)
		-- two in the same stall
		local a, b = W.player({ lag = 0.05 }), W.player({ lag = 0.2 })
		a:ride(2) b:ride(2)
		W.pass(3)
		local c = 0
		for _, id in W.state.c do if id ~= 0 then c += 1 end end
		check(c == 1 and W.state.c[2] == a.UserId and b.race.mode ~= "cajon", "two at the same moment into the same stall: the second one is led out again (" .. table.concat(b.heard, " ") .. ")")
	end

	print("slow phones, far away")
	do
		local W = newWorld()
		local p = W.player({ behind = 1.2, lag = 0.9 })
		p:ride(3)
		check(W.till(function() return #p.results == 1 end, 60) ~= nil and near(p.results[1].tiempo, BEST + 1.2, 0.05), "0.9 s each way: the time is right " .. tostring(p.results[1] and p.results[1].tiempo))
	end
end

---------------------------------------------------------------------
-- everybody does anything
---------------------------------------------------------------------
print("a wild crowd, " .. minutes .. " minutes")
do
	math.randomseed(seed)
	local W = newWorld({ slow = 0.4 })
	local since, state, longest = W.clock, "libre", {}
	local results, races, firsts = 0, 0, {}
	local function check2(ok, what) if not ok then check(false, string.format("t = %.1f: %s", W.clock - 1000, what)) end end
	local lastN = -1
	local stateWas = W.onState
	W.onState = function(s, text)
		stateWas(s, text)
		if s.s ~= state then
			longest[state] = math.max(longest[state] or 0, W.clock - since)
			since, state = W.clock, s.s
			if s.s == "listos" then races += 1 end
		end
		local seen, n = {}, 0
		for lane, id in s.c do
			if id ~= 0 then
				check2(not seen[id], "somebody stands in two stalls")
				seen[id] = true
				n += 1
				check2(not (s.r and s.r.c == lane), "a rider and the horse of the house in one stall")
			end
		end
		check2(s.r == nil or n <= 1, "the horse of the house runs against several")
		check2(s.r == nil or (s.r.c >= 1 and s.r.c <= 6), "a stall that does not exist")
		if s.s == "listos" or s.s == "corre" then
			local all
			for lane, id in s.c do
				if id ~= 0 then
					local k = type(s.k[lane]) == "table" and table.concat(s.k[lane], " ") or "nothing"
					check2(k ~= "nothing" and (all == nil or all == k), "the horses are not equally strong: " .. k)
					all = k
				end
			end
			check2(s.r == nil or all == nil or table.concat(s.r.k, " ") == all, "the horse of the house is not as strong")
		end
		check2(s.s == "libre" or s.s == "espera" or s.s == "foto" or n > 0, "a race without riders: " .. s.s)
		lastN = s.n
	end
	local function onResult(p)
		return function(r)
			results += 1
			check2(p.seen[r.n] == nil, "two results for one race")
			p.seen[r.n] = true
			if r.primera then
				firsts[p.UserId] = firsts[p.UserId] or {}
				check2(not firsts[p.UserId][r.el.nombre], "a prize paid twice: " .. tostring(r.el.nombre))
				firsts[p.UserId][r.el.nombre] = true
			end
			check2(r.lugar == nil or (r.lugar >= 1 and r.lugar <= r.de), "place " .. tostring(r.lugar) .. " of " .. tostring(r.de))
			check2(not r.gano or r.tiempo ~= nil, "won without arriving")
		end
	end
	local function new()
		local p = W.player({ behind = 0.1 + 4 * math.random() ^ 2, top = ({ 48, 53, 58, 64 })[math.random(1, 4)], lag = 0.02 + 0.4 * math.random() ^ 3, origin = math.random() < 0.5 and "McAllen" or "Mochis" })
		p.seen = {}
		p.onResult = onResult(p)
		return p
	end
	for _ = 1, 5 do new() end
	local till = W.clock + minutes * 60
	while W.clock < till do
		W.step(1 / 20)
		for _, p in W.Players:GetPlayers() do
			if math.random() < 1 / 20 / 6 then -- about every six seconds
				local x = math.random()
				if x < 0.28 then if p.race.mode == "libre" then p.race.cool = 0 p:ride(math.random(1, 6)) end
				elseif x < 0.42 then W.nacho.Triggered:Fire(p)
				elseif x < 0.62 then p:say("otra")
				elseif x < 0.66 then p:off()
				elseif x < 0.70 then p.braking = not p.braking
				elseif x < 0.73 then p.slowdown = math.random() < 0.5 and 0.2 or nil
				elseif x < 0.76 then p:say("meta", math.random() * 30, 50)
				elseif x < 0.79 then p:say("listo", math.random(1, 6))
				elseif x < 0.81 then p:say("sale")
				elseif x < 0.83 then p:say("fuera")
				elseif x < 0.85 then if p.hum.SeatPart then p.car:place(CFrameX.lookAlong(V3.new(200 + 600 * math.random(), 1.65, 400 + 200 * math.random()), WEST)) end
				elseif x < 0.87 then W.gone(p) new()
				elseif x < 0.89 and #W.Players.list < 12 then new()
				elseif x < 0.91 and #W.Players.list > 3 then W.gone(p) end
			end
		end
		if W.clock - since > 75 and state ~= "libre" then
			check2(false, "stuck in " .. state)
			break
		end
	end
	local l = {}
	for s, t in longest do table.insert(l, string.format("%s %.0f s", s, t)) end
	table.sort(l)
	check(races > minutes and results >= races * 0.9, races .. " races, " .. results .. " results, longest: " .. table.concat(l, ", "))
	check(#W.warns == 0, #W.warns .. " warnings " .. tostring(W.warns[1]))
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
if bad > 0 then process.exit(1) end
