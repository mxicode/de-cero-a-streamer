-- The server of the drag races (src/place/ServerScriptService/ArranconesCarrera), run without the game: made-up drivers with phones of
-- their own (the real Shared/Arranque/Run on a dot that runs as well as we want), slow connections, people who leave, people who cheat.
-- How good a driver is stands in `behind`: so many seconds slower than a perfect run of what it drives.
--   lune run strip_server.luau                  -> what happened and "RESULT: OK"
--   lune run strip_server.luau crowd [minutes] [seed]   -> only the long one: drivers who do anything at any time
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local roblox = require("@lune/roblox")
local root = fs.isFile("src/shared/Arrancones.luau") and "" or "../../"
local V3, CF = roblox.Vector3, roblox.CFrame
local CFrameX = setmetatable({ lookAlong = function(p, d) return CF.lookAt(p, p + d) end }, { __index = CF })
local EAST, FRONT = V3.new(1, 0, 0), 7
local A = luau.load(fs.readFile(root .. "src/shared/Arrancones.luau"), { debugName = "Arrancones" })()
local Pace, Mine = require("../../src/shared/Carrera/Pace"), require("./racing").Mine
local Photo = require("../../src/shared/Carrera/Photo")
local Shared = { Arrancones = A, Carrera = { Pace = Pace, Mine = Mine, Photo = Photo }, Upper = require("../../src/shared/Upper") }
local Run = luau.load(fs.readFile(root .. "src/shared/Arranque/Run.luau"), {
	debugName = "Run", environment = { Vector3 = V3, CFrame = CFrameX, script = { Parent = { Parent = Shared } }, require = function(what) return what end },
})()
-- how the made-up drivers run: a perfect run, stretched to the time they need
local PLAIN = { react = 0.25, off = 0, early = 0, nitro = { 0, 1 } }
local plans = {}
local function plan(top)
	plans[top] = plans[top] or Pace.plan(Pace.CARS, Pace.strength({ MaxSpeed = top, Accel = 28 }), A.LONG, PLAIN, 1)
	return plans[top]
end
local function best(top) return Pace.best(Pace.CARS, Pace.strength({ MaxSpeed = top, Accel = 28 }), A.LONG) end
local BEST = best(60) -- (what they drive when nothing else is said)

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
	local W = { clock = 1000, later = {}, warns = {}, paid = {}, sent = {}, boards = {}, saved = o.saved or {}, ordered = o.ordered or {}, random = math.random, given = {}, clips = {}, began = {} }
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
	W.board = {}
	for lane = 0, 4 do W.board[lane] = thing({ Lane = lane }, { "Texto" }) end
	function W.says(lane) return W.board[lane].labels.Texto.Text end
	W.wall = thing({}, { "Arriba", "Nombre", "Raya2", "Marcas" })
	local bujias = { IsA = function(_, c) return c == "BasePart" end, FindFirstChild = function() return nil end }
	local tags = { ArranconesTablero = { W.board[0], W.board[1], W.board[2], W.board[3], W.board[4] }, ArranconesGanador = { W.wall }, ArranconesBujias = { bujias } }
	W.models = {}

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
			if what == "grabar" then table.insert(W.clips, p) W.began[p] = W.clock return true end
			if what == "evento" then return true end
			assert(what == "juego", what)
			W.left[p] = W.left[p] or 600
			local pays = math.min(a, W.left[p])
			W.left[p] -= pays
			p.feria += pays
			table.insert(W.paid, { p = p, n = pays, why = "juego", d = b })
			return { pagado = pays, queda = W.left[p] }
		end,
		Motos = function(p, cf)
			if W.noMotos then return false end
			table.insert(W.given, { p = p, cf = cf })
			at(W.clock + 0.35, function() if p.Parent then p:mount(cf, "Motoneta") end end)
			return true
		end,
	}
	local services = {
		Players = W.Players, RunService = { Heartbeat = W.Heartbeat }, ReplicatedStorage = { WaitForChild = function()
			return { WaitForChild = function(_, n) return n == "Carrera" and { WaitForChild = function(_, x) return Shared.Carrera[x] end } or Shared[n] end }
		end, FindFirstChild = function() return {} end }, HttpService = { JSONEncode = function(_, t) return serde.encode("json", t) end },
		ServerStorage = { FindFirstChild = function(_, n) return functions[n] and { Invoke = function(_, ...) return functions[n](...) end } or nil end },
		CollectionService = { GetTagged = function(_, t) return tags[t] or {} end, GetInstanceAddedSignal = function() return Signal() end },
		DataStoreService = { GetDataStore = function(_, n) return store(n) end, GetOrderedDataStore = ordered },
	}
	local env = {
		game = { GetService = function(_, n) return assert(services[n], n) end }, workspace = {
			GetServerTimeNow = function() return W.clock end, GetChildren = function() return table.clone(W.models) end,
			FindFirstChild = function(_, n)
				if n == "Pista_Extension" then return { FindFirstChild = function() return { Size = V3.new(1, 14, 90), Position = V3.new(1197, 7, 472) } end } end
				return n == "Map" and { GetAttribute = function(_, a) return a == "ArranconesVivos" and not o.oldMap and 1 or a == "ArranconesLargo" and (o.long or A.LONG) or nil end } or nil
			end,
			Terrain = { ReadVoxels = function() return { Size = V3.zero }, {} end, WriteVoxels = function() end },
		}, task = task, Vector3 = V3, CFrame = CFrameX, Region3 = { new = function() return { ExpandToGrid = function(s) return s end } end }, Enum = roblox.Enum,
		require = function(what) return what end, warn = function(...) table.insert(W.warns, table.concat({ ... }, " ")) end, print = function() end,
		os = { clock = function() return W.clock end, time = function() return 1798761600 + math.floor(W.clock) end },
		Random = { new = function() return { NextNumber = function(_, a, b) return (a or 0) + ((b or 1) - (a or 0)) * W.random() end, NextInteger = function(_, a, b) return a + math.floor(W.random() * (b - a + 0.999999)) end } end },
		Instance = { new = function(c)
			if c == "RemoteEvent" then return remote elseif c == "Configuration" then return estado end
			if c == "Part" then return {} end
			assert(c == "ProximityPrompt", c)
			W.bujias = { Triggered = Signal() }
			return W.bujias
		end },
	}
	local code = fs.readFile(root .. "src/place/ServerScriptService/ArranconesCarrera.server.luau")
	local co = coroutine.create(luau.load(code, { debugName = "ArranconesCarrera", environment = env }))
	resume(co)

	---------------------------------------------------------------- a player
	local id = o.first or 100
	function W.player(p)
		p = p or {}
		id += 1
		p.UserId = p.UserId or id
		p.Name, p.DisplayName = "Piloto" .. id, p.name or "Piloto" .. id
		p.Parent, p.feria, p.results, p.heard, p.lag = W.Players, 0, {}, {}, p.lag or 0.06
		p.attributes = { Origin = p.origin or "Mochis" }
		function p:GetAttribute(n) return p.attributes[n] end
		function p:SetAttribute(n, v) p.attributes[n] = v end
		local hum = { Health = 100 }
		local rootPart = { Position = V3.new(430, 3, 510), AssemblyLinearVelocity = V3.zero }
		p.hum, p.root = hum, rootPart
		p.Character = { FindFirstChildOfClass = function() return hum end, FindFirstChild = function(_, n) return n == "HumanoidRootPart" and rootPart or nil end }
		-- what it drives: a dot with a seat
		local function build(key)
			local m = { Name = key == "Motoneta" and key or "Carro", attributes = { VehicleKey = key ~= "Motoneta" and key or nil, OwnerUserId = p.UserId, IsMoped = true, MaxSpeed = p.top or 60, Accel = 28, HalfLength = FRONT } }
			function m:GetAttribute(n) return m.attributes[n] end
			function m:GetAttributes() return table.clone(m.attributes) end
			function m:IsA(c) return c == "Model" end
			m.chassis = { Position = V3.zero, CFrame = CF.new(), AssemblyLinearVelocity = V3.zero }
			m.Seat = { Parent = m, CFrame = CF.new(), GetAttribute = function(_, n) return m.attributes[n] end }
			function m:FindFirstChild(n) return n == "Chassis" and m.chassis or n == "Seat" and m.Seat or nil end
			function m.Seat:Sit(h) at(W.clock + 0.1, function() if p.Parent then h.SeatPart, m.Seat.Occupant = m.Seat, h p.drives(m) end end) end
			table.insert(W.models, m)
			return m
		end
		local car = { sim = { forward = 0, groundY = -1.6, shell = { front = -FRONT }, wheels = {} }, spec = {} }
		local function go(cf) car.chassis.CFrame, car.chassis.Position, rootPart.Position = cf, cf.Position, cf.Position end
		function car:go(v) car.sim.forward, car.chassis.AssemblyLinearVelocity = v, car.chassis.CFrame.LookVector * v end
		function car:place(cf) go(cf) car:go(0) end
		function p.drives(m) p.model, car.chassis = m, m.chassis end
		p.car = car
		function p:mount(cf, key)
			if not p.model or (key and p.model.Name ~= key) then p.drives(build(key or p.key or "RazerXP")) end
			go(cf)
			hum.SeatPart, p.model.Seat.Occupant = p.model.Seat, hum
		end
		function p:off()
			hum.SeatPart = nil
			if p.model then p.model.Seat.Occupant = nil end
			if p.run.mode ~= "libre" then p.run:lost() end
			p:tellAll()
		end
		-- drives up to the line in that lane
		function p:ride(lane) p:mount(CFrameX.lookAlong(V3.new(438, 2, A.LANES[lane] + 1), EAST)) car:go(10) end
		p.run = Run.new()
		p.gate = { s = "libre", t = 0, c = { 0, 0, 0, 0 } }
		function p:say(...) local a = table.pack(...) at(W.clock + p.lag, function() if p.Parent then remote.OnServerEvent:Fire(p, table.unpack(a, 1, a.n)) end end) end
		p.phone = function(...)
			local a = table.pack(...)
			at(W.clock + p.lag, function()
				table.insert(p.heard, a[1] .. (type(a[2]) == "string" and ": " .. a[2] or ""))
				if a[1] == "alCarril" then at(W.clock + 0.3, function() if hum.SeatPart then p.run:put(a[2]) end end)
				elseif a[1] == "telon" and a[2] then p.run.mode, p.run.cool = "libre", 0
				elseif a[1] == "no" then if p.run.mode == "linea" or p.run.mode == "guia" then p.run:out() end
				elseif a[1] == "resultado" then table.insert(p.results, a[2]) if p.onResult then p.onResult(a[2]) end end
			end)
		end
		function p:tellAll()
			for _, e in p.run:take() do
				local what = e[1]
				p.last = what
				if what == "listo" then p:say("listo", e[2])
				elseif what == "rojo" then p:say("rojo")
				elseif what == "meta" then p.real = e[2] p:say("meta", e[2], e[3], { p.run.react, e[4][1], e[4][2], p.azul })
				elseif what == "fuera" then p:say("fuera")
				elseif what == "sale" or (what == "suelto" and e[2]) then p:say("sale")
				elseif what == "verde" then p.opened = W.clock end
			end
		end
		-- to the other line it takes that much longer than a perfect run
		function p:takes(behind) p.behind = behind end
		function p:frame(dt)
			if not hum.SeatPart then return end
			local input = { gas = p.run.mode == "corre" and p.run.time > 0.25 and 1 or 0, brake = p.braking and 1 or 0, hand = 0, steer = 0, nitro = false, trick = false }
			if p.pressing then input.gas = 1 end
			p.run:frame(dt, car, input, W.clock, p.gate, p.UserId)
			if p.run.mode == "corre" then
				local top = p.model.attributes.MaxSpeed
				local far, speed = Pace.where(plan(top), p.run.time * plan(top).time / (best(top) + p.behind))
				if p.slowdown then far, speed = far * p.slowdown, speed * p.slowdown end
				go(CFrameX.lookAlong(V3.new(A.START - FRONT + far, 2, A.LANES[p.run.lane or 2]), EAST))
				car:go(speed)
			elseif p.run.mode == "frena" then
				car:go(math.max(0, car.sim.forward - 70 * dt))
				go(car.chassis.CFrame + EAST * car.sim.forward * dt)
			end
			p:tellAll()
		end
		table.insert(W.Players.list, p)
		W.Players.PlayerAdded:Fire(p)
		p:takes(p.behind or 1)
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
	print("alone: a rival of the house comes")
	do
		local W = newWorld()
		local p = W.player({ name = "Eze", behind = 1 })
		check(W.state.s == "libre" and W.bujias ~= nil and string.find(W.says(0), "QUIÉN SE AVIENTA", 1, true) ~= nil and W.says(2) == "CARRIL 2", "nobody there: the boards invite")
		p:ride(2)
		check(W.till(function() return W.state.s == "espera" end, 3) ~= nil, "somebody drives up to the line in lane 2")
		check(W.state.c[2] == p.UserId, "the lane is theirs")
		W.step(0.1) W.step(0.1)
		local r = W.state.r
		check(r and r.id == 1 and r.c == 3 and r.t > BEST + 1.2 and r.t < BEST + 2.7, string.format("Doña Chelo comes into lane 3 and needs %.3f s today; a perfect run: %.3f", r and r.t or 0, BEST))
		check(table.concat(r.k, " ") == table.concat(W.state.k[2], " ") and r.k[1] == 60 and r.k[2] == 28 and W.state.k[1] == 0 and W.state.h == nil, "as strong as my car: " .. table.concat(r.k, " "))
		check(near(Pace.rival(A, A.rival(1, "Mochis"), r.k, r.q).time, r.t, 0.001), "every phone works out the same run from that")
		-- the garage is late with the upgrades
		p.model.attributes.MaxSpeed = 72
		W.pass(0.3)
		check(W.state.r.k[1] == 72 and W.state.k[2][1] == 72 and W.state.r.t < r.t - 1, "a better engine a moment later: the rival has it too")
		p.model.attributes.MaxSpeed = 60
		W.pass(0.3)
		local waited = W.till(function() return W.state.s == "listos" end, 20)
		check(near(waited, 3.4, 0.4), string.format("the lights wait %.1f s for others", waited or -1))
		W.pass(0.1)
		check(#W.clips == 1 and W.clips[1] == p, "the clip starts with the lights")
		local hold = W.state.t - W.clock + 0.1
		check(hold > A.HOLD[1] + 0.3 and hold < A.HOLD[2] + 0.7, string.format("green comes %.2f s later", hold))
		check(string.find(W.says(0), "CARRIL 2 · Eze\nCARRIL 3 · La Pulga", 1, true) ~= nil and W.says(2) == "CARRIL 2\nEze" and W.says(3) == "CARRIL 3\nLa Pulga" and W.says(1) == "CARRIL 1", "the boards say who stands where")
		local green = W.state.t
		check(W.till(function() return p.run.mode == "corre" end, 6) ~= nil and near(p.opened, green, 0.05), "green for me when it is green")
		check(W.till(function() return p.run.mode == "frena" end, 30) ~= nil, "over the line")
		W.pass(0.3)
		check(near(tonumber(string.match(W.says(2), "^CARRIL 2\n(%d+%.%d%d%d)  %d+ km/h$")), BEST + 1, 0.03), "its time over its lane at once: " .. (string.gsub(W.says(2), "\n", " / ")))
		check(W.till(function() return #p.results == 1 end, 30) ~= nil, "a result arrives")
		r = p.results[1]
		check(r.gano and r.lugar == 1 and r.de == 2 and near(r.yo.t, BEST + 1, 0.03), string.format("won in %.3f s", r.yo.t or 0))
		check(r.contra.nombre == "La Pulga" and r.carros ~= nil and not r.foto and r.rival == 1, "by " .. tostring(r.carros) .. " over " .. tostring(r.contra.nombre))
		check(near(r.yo.react, 0.26, 0.05) and near(r.yo.react + r.yo.cambios + r.yo.nitro, r.yo.t - BEST, 0.01) and r.contra.react == A.RIVALS[1].drive.react and near(r.contra.react + r.contra.cambios + r.contra.nitro, r.contra.t - BEST, 0.01) and r.contra.v > 30,
			string.format("the slip: start %.3f, changes %.3f, nitro %.3f = %.3f at %.0f, the other one %.3f %.3f %.3f = %.3f at %.0f", r.yo.react or -1, r.yo.cambios or -1, r.yo.nitro or -1, r.yo.t, r.yo.v, r.contra.react, r.contra.cambios, r.contra.nitro, r.contra.t, r.contra.v))
		check(r.premio == 150 and r.primera and p.feria == 150, "$150, once")
		check(p.attributes.ArranconesVencidos == "pulga" and near(p.attributes.ArranconesMejor, BEST + 1, 0.03) and r.sigue == 2 and not r.todos, "Don Toño is next")
		check(W.paid[#W.paid].d.gano and W.paid[#W.paid].d.juego == "arrancon" and W.paid[#W.paid].n == 0, "the chat hears about it, and no money twice")
		check(string.find(W.says(0), "ÚLTIMA CARRERA\n1°  Eze  1", 1, true) ~= nil and string.find(W.says(0), "2°  La Pulga  1", 1, true) ~= nil and string.find(W.says(3), "km/h", 1, true) ~= nil, "the big board: " .. (string.gsub(W.says(0), "\n", " / ")))
		W.pass(0.3)
		check(string.find(W.says(0), "RÉCORD DE LA SEMANA: Eze · 1", 1, true) ~= nil, "and who has the record of the week now: " .. (string.match(W.says(0), "RÉCORD.*") or "-"))
		check(W.saved.DeCeroAStreamer_Arrancones_v1["u_" .. p.UserId] ~= nil, "it is kept")
		check(p.attributes.ArranconesAzul == nil, "has not used the nitro on a blue mark yet: its phone goes on explaining them")
		check(W.till(W.free, 8) ~= nil, "and the line is free again")
		check(W.state.r == nil and W.state.c[2] == 0, "nobody on it")
		-- the winner's photo
		p:mount(CF.new(422, 1.65, 464))
		W.pass(0.5)
		check(W.wall.labels.Nombre.Text == "¡GANÓ EZE!" and string.find(W.wall.labels.Raya2.Text, "LE GANÓ A LA PULGA", 1, true) ~= nil and table.find(p.heard, "foto") ~= nil, "the photo: " .. W.wall.labels.Nombre.Text .. " " .. W.wall.labels.Raya2.Text)
		W.pass(40)
		check(string.find(W.says(0), "LOS MÁS RÁPIDOS DE LA SEMANA\n1°  Eze  1", 1, true) ~= nil, "after a while the best of the week: " .. (string.gsub(W.says(0), "\n", " / ")))

		-- loses against the next one
		p:takes(3)
		p.run.cool = 0
		p:ride(1)
		W.pass(3)
		check(W.state.r and W.state.r.c == 2, "the rival of somebody in lane 1 stands in lane 2")
		check(W.till(function() return #p.results == 2 end, 40) ~= nil, "again")
		r = p.results[2]
		check(not r.gano and r.lugar == 2 and r.contra.nombre == "La Cafetera" and not r.premio and p.feria == 150 and r.sigue == 2, "La Cafetera wins: no money, the same one again")
		check(r.mejor and near(r.mejor, BEST + 1, 0.03) and not r.record, "the best time stays")

		-- REVANCHA
		local from = W.clock
		p:takes(0.5) -- (on its best day La Cafetera is 0.88 s slower than a perfect run)
		p:say("otra")
		check(W.till(function() return p.run.mode == "linea" end, 6) ~= nil and W.clock - from < 1.5, string.format("REVANCHA: back on the line after %.1f s", W.clock - from))
		check(W.till(function() return #p.results == 3 end, 40) ~= nil and p.results[3].gano and p.results[3].premio == 200 and p.feria == 350, "and this time it pays $200")
		-- all the others
		p:takes(0.12)
		for i, prize in { 250, 400, 600, 900, 1500 } do
			W.pass(0.5)
			p:say("otra")
			W.till(function() return #p.results == 3 + i end, 50)
			r = p.results[3 + i]
			check(r and r.gano and r.premio == prize and r.primera and (r.todos == true) == (i == 5), r and r.contra.nombre .. ": $" .. tostring(r.premio) or "no result")
		end
		check(r.contra.nombre == "Texas Tornado", "the star for somebody from Los Mochis")
		check(p.feria == 4000, "altogether $" .. p.feria)
		-- and now it is a game like the others, against one of the last three
		for i = 1, 10 do
			W.pass(0.5)
			p:say("otra")
			W.till(function() return #p.results == 8 + i end, 50)
		end
		r = p.results[18]
		check(r ~= nil and r.todos and p.feria == 4600 and r.premio == 0 and r.queda == 0, "beaten them all: $" .. p.feria - 4000 .. " more today, then nothing")
		local seen, least = {}, 99
		for i = 9, 18 do seen[p.results[i].contra.nombre] = true least = math.min(least, p.results[i].rival) end
		check(least >= #A.RIVALS - 2, "only the hard ones come")
		-- the same driver on a slow motorcycle: the rival gets one like that
		p:off()
		p.top = 48
		p.run.cool = 0
		p:mount(CFrameX.lookAlong(V3.new(438, 2, A.LANES[2]), EAST), "Motoneta")
		p.car:go(10)
		W.till(W.free, 10)
		W.till(function() return #p.results == 19 end, 50)
		r = p.results[19]
		check(r and r.contra.t > best(48) and r.contra.t < best(48) + 1.2 and near(r.yo.t, best(48) + 0.12, 0.03), string.format("on a motorcycle the other one is as slow: %.2f against %.2f", r and r.yo.t or 0, r and r.contra.t or 0))
		check(#W.warns == 0, "no warnings " .. table.concat(W.warns, " | "))
	end

	print("somebody from McAllen meets the other star")
	do
		local W = newWorld({ saved = { DeCeroAStreamer_Arrancones_v1 = { u_500 = serde.encode("json", { won = { pulga = true }, duelo = { pulga = true, cafetera = true, bala = true, consentida = true, caprichito = true, alacran = true }, times = { ["800"] = 50 }, races = 9, wins = 6 }) } }, slow = 2, first = 499 })
		local p = W.player({ origin = "McAllen", behind = 0.12 })
		W.pass(3)
		p:ride(4)
		W.till(function() return #p.results == 1 end, 40)
		local r = p.results[1]
		check(r and r.contra.nombre == "La Chuparrosa" and r.premio == 1500 and r.todos and r.record, "La Chuparrosa, $1500, what was beaten before counts")
		W.pass(3)
		local s = serde.decode("json", W.saved.DeCeroAStreamer_Arrancones_v1.u_500)
		check(s.duelo.estrella and s.duelo.pulga and s.won.pulga and not s.won.estrella and s.races == 10 and s.wins == 7, "kept: everything that was won")
	end

	print("somebody who had beaten them all before the races were fair")
	do
		local W = newWorld({ saved = { DeCeroAStreamer_Arrancones_v1 = { u_600 = serde.encode("json", { won = { pulga = true, cafetera = true, bala = true, consentida = true, caprichito = true, alacran = true, estrella = true }, best = 4.1, races = 30, wins = 20 }) } }, first = 599, ordered = {
			-- (this week's list of the shorter strip: times nobody can drive on this one)
			["DeCeroAStreamer_Arrancones_v1/s" .. (1798761600 + 1000 + 3 * 86400) // (7 * 86400)] = { u_77 = 3800, u_78 = 4100 },
		} })
		local p = W.player({ behind = 1 })
		W.pass(0.5)
		check(string.find(W.says(0), "¿QUIÉN SE AVIENTA?", 1, true) ~= nil and string.find(W.says(0), "3.8", 1, true) == nil, "the times of the shorter strip are not on the board: " .. (string.gsub(W.says(0), "\n", " / ")))
		check(p.attributes.ArranconesVencidos == "" and p.attributes.ArranconesMejor == nil, "starts the list again; 4.1 s on the shorter strip is no time for this one")
		p.azul = true
		p:ride(2)
		W.till(function() return #p.results == 1 end, 40)
		check(p.results[1].contra.nombre == "La Pulga" and p.results[1].premio == 150, "La Pulga pays again")
		check(p.attributes.ArranconesAzul == true, "has hit a blue mark with the nitro: no more explaining")
		check(p.results[1].mejor == p.results[1].yo.t and not p.results[1].record and p.attributes.ArranconesMejor == p.results[1].yo.t, "the first time on the long strip is the best one there, and no record yet")
		W.pass(1)
		local s = serde.decode("json", W.saved.DeCeroAStreamer_Arrancones_v1.u_600)
		check(s.won.estrella and s.won.alacran and s.duelo.pulga and not s.duelo.estrella and s.races == 31 and s.best == 4.1 and s.times["800"] == p.results[1].yo.t and s.azul == true, "nothing is lost of what was there, the time on the shorter strip neither")
	end

	print("the store answers late, or not at all")
	do
		local W = newWorld({ saved = { DeCeroAStreamer_Arrancones_v1 = { u_501 = serde.encode("json", { duelo = { pulga = true }, times = { ["800"] = 9 }, races = 4, wins = 1, azul = true }) } }, slow = 60, first = 500 })
		local p = W.player({ behind = 1 })
		p:ride(2)
		W.till(function() return #p.results == 1 end, 40)
		check(p.results[1].contra.nombre == "La Pulga" and p.results[1].premio == 150, "nobody knows yet what was beaten")
		W.pass(200)
		check(p.attributes.ArranconesVencidos == "pulga" and p.attributes.ArranconesMejor == 9, "the old best time is back: " .. tostring(p.attributes.ArranconesMejor))
		check(p.attributes.ArranconesAzul == true and serde.decode("json", W.saved.DeCeroAStreamer_Arrancones_v1.u_501).azul == true, "and that it knows the blue marks")
		local down = newWorld()
		down.storeDown = true
		local q = down.player({ behind = 1 })
		q:ride(2)
		check(down.till(function() return #q.results == 1 end, 40) ~= nil and q.results[1].gano, "without any store one can race as well")
	end

	print("two drivers, a red light")
	do
		local W = newWorld()
		local a, b = W.player({ name = "Ana", behind = 0.5 }), W.player({ name = "Beto", behind = 0.52, lag = 0.3 })
		a:ride(2)
		W.pass(2)
		check(W.state.r ~= nil, "a rival of the house is ready")
		b:ride(3)
		W.pass(2)
		check(W.state.r == nil and W.state.c[2] == a.UserId and W.state.c[3] == b.UserId, "it leaves when the second driver comes")
		W.till(function() return W.state.s == "listos" end, 20)
		check(W.state.h == nil and W.state.m == nil, "the same car: the same green light")
		W.till(function() return W.state.m ~= nil end, 40)
		check(W.state.m[2] > 0 and W.state.m[3] == 0 and #b.results == 0, string.format("Ana is there: everybody's phone hears her time (%.3f), before there is a result", W.state.m[2]))
		W.till(function() return #a.results == 1 and #b.results == 1 end, 40)
		local x, y = a.results[1], b.results[1]
		check(near(W.state.m[2], x.yo.t, 1e-6) and near(W.state.m[3], y.yo.t, 1e-6), string.format("the times of the photo are those of the result (%s %s, %s %s)", tostring(W.state.m[2]), tostring(x.yo.t), tostring(W.state.m[3]), tostring(y.yo.t)))
		check(x.gano and not y.gano and x.contra.nombre == "Beto" and y.contra.nombre == "Ana" and x.lugar == 1 and y.lugar == 2 and x.rival == nil, "Ana beats Beto")
		check(x.foto and y.foto, string.format("by %s: a photo", x.carros))
		check(a.feria == 45 and b.feria == 0, "$" .. a.feria .. " for beating somebody real")
		a:say("otra")
		W.pass(0.5)
		check(W.state.s == "foto", "one wants to go again: the result stays")
		b:say("otra")
		W.pass(1.6)
		check(W.state.s == "espera" and a.run.mode == "linea" and b.run.mode == "linea", "both do: straight back onto the line")
		W.till(function() return W.state.s == "listos" and W.state.t - W.clock < 1 end, 20)
		b.pressing = true
		W.pass(0.9)
		check(W.state.e and #W.state.e == 1 and W.state.c[W.state.e[1]] == b.UserId, "Beto presses too early: everybody sees the red light in that lane")
		b.pressing = false
		W.till(function() return #a.results == 2 and #b.results == 2 end, 40)
		check(a.results[2].gano and b.results[2].yo.roja == true and a.results[2].contra.roja == true, "and it stands on both slips")
		W.till(W.free, 10)
		check(W.state.e == nil and W.state.m == nil, "the next race starts without it, and without times")
	end

	print("a motorcycle against the fastest car there is")
	do
		local W = newWorld()
		local a, b = W.player({ name = "Ana", behind = 0.4, top = 48 }), W.player({ name = "Beto", behind = 0.6, top = 145 })
		a:ride(2) b:ride(3)
		W.till(function() return W.state.s == "listos" end, 20)
		local first = best(48) - best(145)
		check(W.state.h and W.state.h[2] == 0 and near(W.state.h[3], first, 0.002), string.format("the car gets its green light %.3f s later", W.state.h and W.state.h[3] or -1))
		local green = W.state.t
		W.till(function() return a.run.mode == "corre" end, 10)
		check(near(a.opened, green, 0.05) and b.run.mode == "linea", "the motorcycle goes")
		W.till(function() return b.run.mode == "corre" end, 10)
		check(near(b.opened, green + first, 0.05), "and the car after it")
		local function before(top) return Photo.before(Pace.lazy(Pace.CARS, Pace.strength({ MaxSpeed = top, Accel = 28 }), A.LONG)) end
		check(#W.clips == 2 and near(green - W.began[a], before(48), 0.1) and near(b.opened - W.began[b], before(145), 0.1),
			string.format("both clips have the finish in them: they begin %.1f and %.1f s before the own green light", green - (W.began[a] or 0), b.opened - (W.began[b] or 0)))
		W.till(function() return #a.results == 1 and #b.results == 1 end, 40)
		local x, y = a.results[1], b.results[1]
		check(x.gano and x.lugar == 1 and y.lugar == 2 and y.yo.t < x.yo.t - 3, string.format("who drove better wins: %.2f s against %.2f", x.yo.t, y.yo.t))
		check(string.find(W.says(0), "1°  Ana", 1, true) ~= nil and x.contra.nombre == "Beto" and x.carros ~= nil, "Ana by " .. tostring(x.carros))
		-- the other way around
		b:takes(0.1)
		W.till(W.free, 10)
		a.run.cool, b.run.cool = 0, 0
		a:ride(2) b:ride(3)
		W.till(function() return #a.results == 2 and #b.results == 2 end, 60)
		check(b.results[2].gano and not a.results[2].gano, "and when the car is driven better, the car")
		check(#W.warns == 0, "no warnings " .. table.concat(W.warns, " | "))
	end

	print("all four lanes, and one too many")
	do
		local W = newWorld()
		local drivers = {}
		for i = 1, 4 do
			drivers[i] = W.player({ behind = i * 0.5, lag = 0.03 * i })
			drivers[i]:ride(i)
			W.pass(0.3)
		end
		W.pass(1.6)
		local late = W.player({ behind = 0.5 })
		late:mount(CF.new(426, 1.65, 510))
		W.bujias.Triggered:Fire(late)
		W.pass(0.3)
		check(late.heard[1] == "aviso: Ya no hay carriles. Entras en la que sigue.", "the fifth hears: " .. tostring(late.heard[1]))
		W.till(function() return #drivers[4].results == 1 end, 40)
		local places = {}
		for i, p in drivers do places[i] = p.results[1] and p.results[1].lugar or "-" end
		check(table.concat(places, " ") == "1 2 3 4", "places " .. table.concat(places, " "))
		check(drivers[1].feria == 30 + 15 * 3, "$" .. drivers[1].feria .. " for the first of four")
		check(W.till(function() return late.run.mode == "linea" end, 8) ~= nil, "the fifth is brought onto the line")
		W.till(function() return #late.results == 1 end, 40)
		check(late.results[1] and late.results[1].gano and late.results[1].contra.nombre == "La Pulga", "and runs")
	end

	print("on foot, to El Bujías")
	do
		local W = newWorld()
		local p = W.player({ behind = 1 })
		W.bujias.Triggered:Fire(p)
		W.pass(1.2)
		check(#W.given == 1 and near(W.given[1].cf.Position.X, 451, 0.01) and near(W.given[1].cf.Position.Z, 465, 0.01) and W.given[1].cf.LookVector.X > 0.99, "gets the motorcycle on the line in lane 2, looking down the strip")
		check(table.find(p.heard, "telon") ~= nil, "behind a curtain")
		-- (the phone notices by itself that it stands at the line)
		check(W.till(function() return #p.results == 1 end, 40) ~= nil and p.results[1].gano, "and runs")
		W.till(W.free, 10)
		-- with one's own car nearby: that one
		p:off()
		p.car:place(CF.new(400, 2, 540))
		p.root.Position = V3.new(430, 3, 510)
		p.run.cool = 0
		W.bujias.Triggered:Fire(p)
		check(W.till(function() return W.state.s == "espera" and p.run.mode == "linea" end, 6) ~= nil and #W.given == 1, "the own one stands nearby: it is put on the line, no other one comes")
		W.till(function() return #p.results == 2 end, 40)
		W.till(W.free, 10)
		-- it stands on the other side of the city
		p:off()
		p.car:place(CF.new(-400, 2, 100))
		p.root.Position = V3.new(430, 3, 510)
		W.noMotos = true
		W.bujias.Triggered:Fire(p)
		W.pass(0.6)
		check(table.find(p.heard, "no: Tu moto no quiso prender. Inténtalo otra vez.") ~= nil and W.state.s == "libre", "nothing there: says so, and the line stays free")
		p.hum.Health = 0
		W.noMotos = false
		W.bujias.Triggered:Fire(p)
		W.pass(0.5)
		check(W.state.s == "libre" and #W.given == 1, "nobody puts a dead driver on a motorcycle")
	end

	print("changing one's mind, getting out, leaving the game")
	do
		local W = newWorld()
		local p = W.player({ behind = 1 })
		p:ride(2)
		W.pass(2.5)
		p.braking = true
		W.pass(3)
		check(W.state.s == "libre" and p.run.mode == "libre" and W.state.c[2] == 0, "the brake rolls it back, the line is free")
		p.braking = false
		p:off()
		W.pass(3)
		p.run.cool = 0
		p:ride(2)
		W.pass(2.5)
		p:off()
		W.pass(0.5)
		check(W.state.s == "libre", "out of the car on the line: free")
		p.run.cool = 0
		p:ride(2)
		W.till(function() return p.run.mode == "corre" end, 20)
		W.pass(4)
		p:off()
		check(W.till(function() return #p.results == 1 end, 3) ~= nil and not p.results[1].gano and p.results[1].yo.t == nil and p.results[1].contra.nombre == "La Pulga", "out during the race: NO LLEGASTE, at once")
		W.till(W.free, 10)
		p.run.cool = 0
		p:ride(2)
		W.till(function() return p.run.mode == "corre" end, 20)
		W.pass(3)
		W.gone(p)
		check(W.till(W.free, 8) ~= nil, "gone in the middle of the race: the line is free again")
		local a, b = W.player({ behind = 0.5 }), W.player({ behind = 1.5 })
		a:ride(2) b:ride(3)
		W.till(function() return a.run.mode == "corre" end, 20)
		W.till(function() return a.run.mode == "frena" end, 20)
		W.pass(0.1)
		W.gone(a)
		W.till(function() return #b.results == 1 end, 20)
		check(b.results[1].lugar == 2 and b.results[1].contra.nombre == a.DisplayName, "the winner left right after the line: still the winner")
		check(#W.warns == 0, "no warnings " .. table.concat(W.warns, " | "))
	end

	print("somebody who never arrives, somebody slow")
	do
		local W = newWorld()
		local a, b = W.player({ behind = 0.5 }), W.player({ behind = 1.5 })
		b.slowdown = 0.3
		a:ride(2) b:ride(3)
		W.till(function() return a.run.mode == "frena" end, 30)
		local t = W.till(function() return #a.results == 1 end, 30)
		W.pass(0.2)
		check(near(t, 9, 0.5), string.format("the first one waits %.1f s for the others", t or -1))
		check(a.results[1].gano and a.results[1].contra == nil and a.results[1].de == 2 and b.results[1] and b.results[1].yo.t == nil, "won, the other one did not arrive")
		W.pass(40)
		local c = newWorld()
		local d = c.player({ behind = 1 })
		d.slowdown = 0.1
		d:ride(2)
		check(c.till(function() return #d.results == 1 end, 60) ~= nil and d.results[1].yo.t == nil, "alone and asleep: over after the limit")
		check(c.till(c.free, 8) ~= nil, "and the line is free")
	end

	print("a map from before the new strip")
	do
		local W = newWorld({ oldMap = true })
		W.pass(3)
		check(W.state == nil and W.bujias == nil and #W.sent == 0 and #W.warns == 0, "no lights, no races, no warnings " .. table.concat(W.warns, " | "))
		W = newWorld({ long = 524 })
		W.pass(3)
		check(W.state == nil and W.bujias == nil and #W.sent == 0 and #W.warns == 1, "the strip of 524 studs: no races either, and it says so: " .. table.concat(W.warns, " | "))
	end

	print("people who cheat")
	do
		local W = newWorld()
		local p = W.player({ behind = 1 })
		p:mount(CF.new(500, 1.65, 700))
		p:say("listo", 2)
		W.pass(0.5)
		check(W.state.s == "libre", "not onto the line from somewhere else")
		for _, x in { "3", -1, 7, 0 / 0, 1e9 } do p:say("listo", x) p:say("meta", x, x, x) p:say("meta", x, x, { x, x, x }) end
		p:say("meta") p:say() p:say("otra", 1, 2, 3) p:say({}) p:say("sale") p:say("fuera") p:say("rojo")
		W.pass(0.5)
		check(#W.warns == 0, "nonsense does nothing " .. table.concat(W.warns, " | "))
		W.pass(8) W.till(W.free, 60)
		p.feria = 0
		local n = #p.results
		p.run.mode, p.run.cool = "libre", 0
		p:ride(2)
		W.till(function() return W.state.s == "espera" end, 5)
		p:say("meta", 6, 60)
		W.till(function() return p.run.mode == "corre" end, 20)
		p:say("meta", 6, 60)
		W.till(function() return #p.results == n + 1 end, 50)
		check(p.results[n + 1].yo.t == nil and p.feria == 0 or near(p.results[n + 1].yo.t, BEST + 1, 0.05), "a time that can't be true: not arrived, or only the real one counts")
		W.till(W.free, 10)
		-- at the line, and a little faster than anybody can be with that car
		p.run.mode, p.run.cool = "libre", 0
		p:ride(2)
		W.till(function() return p.run.mode == "corre" and p.run.time > BEST + 0.8 end, 40)
		p:say("meta", BEST - 0.15, 60)
		n = #p.results
		W.till(function() return #p.results == n + 1 end, 20)
		check(p.results[n + 1].yo.t == nil, "faster than a perfect run: does not count")
		W.till(W.free, 10)
		-- at the line, with a time shorter than it was
		p.run.mode, p.run.cool = "libre", 0
		p:takes(8)
		p:ride(2)
		W.till(function() return p.run.mode == "corre" and p.run.time > BEST + 7.6 end, 40)
		p:say("meta", BEST + 0.1, 60)
		n = #p.results
		W.till(function() return #p.results == n + 1 end, 20)
		check(p.results[n + 1].yo.t and p.results[n + 1].yo.t > BEST + 3.4, "eight seconds too fast counts at most four: " .. tostring(p.results[n + 1].yo.t))
		W.till(W.free, 10)
		-- two in the same lane
		local a, b = W.player({ lag = 0.05 }), W.player({ lag = 0.2 })
		a:ride(2) b:ride(2)
		W.pass(3)
		local c = 0
		for _, id in W.state.c do if id ~= 0 then c += 1 end end
		check(c == 1 and W.state.c[2] == a.UserId and b.run.mode ~= "linea", "two at the same moment into the same lane: the second one is sent back (" .. table.concat(b.heard, " ") .. ")")
	end

	print("slow phones, far away")
	do
		local W = newWorld()
		local p = W.player({ behind = 1.2, lag = 0.9 })
		p:ride(2)
		check(W.till(function() return #p.results == 1 end, 60) ~= nil and near(p.results[1].yo.t, BEST + 1.2, 0.05), "0.9 s each way: the time is right " .. tostring(p.results[1] and p.results[1].yo.t))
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
				check2(not seen[id], "somebody stands in two lanes")
				seen[id] = true
				n += 1
				check2(not (s.r and s.r.c == lane), "a driver and the rival of the house in one lane")
			end
		end
		check2(s.r == nil or n <= 1, "the rival of the house runs against several")
		check2(s.r == nil or (s.r.c >= 1 and s.r.c <= 4), "a lane that does not exist")
		if s.r then for lane, id in s.c do if id ~= 0 then check2(type(s.k[lane]) == "table" and table.concat(s.k[lane], " ") == table.concat(s.r.k, " "), "the rival is not as strong") end end end
		if s.h and (s.s == "listos" or s.s == "corre") then
			local least = math.huge
			for lane, id in s.c do if id ~= 0 then least = math.min(least, s.h[lane]) check2(s.h[lane] >= 0 and s.h[lane] < 12, "a green light after " .. s.h[lane]) end end
			check2(least == 0 and n > 1, "nobody gets the first green light")
		end
		check2(s.s == "libre" or s.s == "espera" or s.s == "foto" or n > 0, "a race without drivers: " .. s.s)
		lastN = s.n
	end
	local function onResult(p)
		return function(r)
			results += 1
			check2(p.seen[r.n] == nil, "two results for one race")
			p.seen[r.n] = true
			if r.primera then
				firsts[p.UserId] = firsts[p.UserId] or {}
				check2(not firsts[p.UserId][r.contra.nombre], "a prize paid twice: " .. tostring(r.contra.nombre))
				firsts[p.UserId][r.contra.nombre] = true
			end
			check2(r.lugar == nil or (r.lugar >= 1 and r.lugar <= r.de), "place " .. tostring(r.lugar) .. " of " .. tostring(r.de))
			check2(not r.gano or r.yo.t ~= nil, "won without arriving")
		end
	end
	local function new()
		local p = W.player({ behind = 0.1 + 3 * math.random() ^ 2, top = ({ 48, 62, 78, 122, 145 })[math.random(1, 5)], lag = 0.02 + 0.4 * math.random() ^ 3, origin = math.random() < 0.5 and "McAllen" or "Mochis" })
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
				if x < 0.28 then if p.run.mode == "libre" then p.run.cool = 0 p:ride(math.random(1, 4)) end
				elseif x < 0.42 then W.bujias.Triggered:Fire(p)
				elseif x < 0.62 then p:say("otra")
				elseif x < 0.66 then p:off()
				elseif x < 0.70 then p.braking = not p.braking
				elseif x < 0.73 then p.slowdown = math.random() < 0.5 and 0.2 or nil
				elseif x < 0.76 then p:say("meta", math.random() * 30, 50, { math.random(), 1, 2 })
				elseif x < 0.79 then p:say("listo", math.random(1, 4))
				elseif x < 0.81 then p:say("sale")
				elseif x < 0.83 then p:say("fuera")
				elseif x < 0.85 then if p.hum.SeatPart then p.car:place(CFrameX.lookAlong(V3.new(400 + 700 * math.random(), 2, 380 + 200 * math.random()), EAST)) end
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
