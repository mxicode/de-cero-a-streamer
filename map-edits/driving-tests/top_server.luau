-- The boards of the plaza (src/server/TopSemana): races, clips and hours of the week, prizes, titles, donors. Run without the game:
-- a clock of its own (a week passes in a moment), several servers on the same saved data, a store that is down for a while, people who
-- leave and come back.
--   lune run top_server.luau          -> what happened and "RESULT: OK"
local fs, luau, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/serde")
local V3 = require("@lune/roblox").Vector3
local root = fs.isFile("src/shared/Plaza.luau") and "" or "../../"
local Plaza = luau.load(fs.readFile(root .. "src/shared/Plaza.luau"), { debugName = "Plaza" })()
local CODE = fs.readFile(root .. "src/server/TopSemana.server.luau")

local bad = 0
local function check(ok, what)
	if not ok then bad += 1 end
	print((ok and "  ok   " or "  !!!  ") .. what)
	return ok
end

---------------------------------------------------------------------
-- a world: one clock and one store for all its servers
---------------------------------------------------------------------
local MONDAY = Plaza.ends(2980) -- (a new week begins)
local function newWorld(start)
	local W = { now = start or MONDAY + 3600, later = {}, warns = {}, saved = {}, ordered = {}, down = false, paid = {}, servers = {}, reads = 0, writes = 0 }
	local n = 0
	local function at(t, f) n += 1 table.insert(W.later, { t = t, f = f, n = n }) end
	local function resume(co, ...)
		local ok, err = coroutine.resume(co, ...)
		if not ok then table.insert(W.warns, tostring(err)) end
	end
	local task = {}
	function task.spawn(f, ...) local co = coroutine.create(f) resume(co, ...) return co end
	function task.delay(s, f, ...) local a = table.pack(...) at(W.now + s, function() task.spawn(f, table.unpack(a, 1, a.n)) end) end
	function task.wait(s) local co = coroutine.running() at(W.now + math.max(s or 0, 0.02), function() resume(co) end) return coroutine.yield() end
	W.at, W.task = at, task
	function W:run(seconds) -- the time goes on
		local till = W.now + seconds
		while true do
			local first
			for i, e in W.later do if e.t <= till and (not first or e.t < W.later[first].t or (e.t == W.later[first].t and e.n < W.later[first].n)) then first = i end end
			if not first then break end
			local e = W.later[first]
			W.later[first] = W.later[#W.later]
			W.later[#W.later] = nil
			W.now = math.max(W.now, e.t)
			e.f()
		end
		W.now = till
	end
	local function Signal()
		local s = { list = {} }
		function s:Connect(f) table.insert(s.list, f) end
		function s:Fire(...) for _, f in s.list do task.spawn(f, ...) end end
		return s
	end
	local function slow() task.wait(0.15) if W.down then error("the store is down") end end
	local function store(name)
		W.saved[name] = W.saved[name] or {}
		return { UpdateAsync = function(_, k, f)
			slow()
			W.writes += 1
			local v = W.saved[name][k]
			local new = f(v and serde.decode("json", v) or nil)
			if new ~= nil then W.saved[name][k] = serde.encode("json", new) end
		end }
	end
	local function ordered(_, name, scope)
		W.ordered[scope] = W.ordered[scope] or {}
		local list = W.ordered[scope]
		return {
			UpdateAsync = function(_, k, f) slow() list[k] = f(list[k]) end,
			GetSortedAsync = function(_, up, top)
				slow()
				W.reads += 1
				local l = {}
				for k, v in list do table.insert(l, { key = k, value = v }) end
				table.sort(l, function(a, b) return a.value > b.value or (a.value == b.value and a.key < b.key) end)
				for i = #l, top + 1, -1 do l[i] = nil end
				return { GetCurrentPage = function() return l end }
			end,
		}
	end

	function W:server()
		local V = { players = {}, sent = {}, told = {}, closing = {} }
		local Players = { PlayerAdded = Signal(), PlayerRemoving = Signal() }
		function Players:GetPlayers() return table.clone(V.players) end
		function Players:GetPlayerByUserId(id) for _, p in V.players do if p.UserId == id then return p end end return nil end
		function Players:GetNameFromUserIdAsync(id) return "Web" .. id end
		local remote = { OnServerEvent = Signal() }
		function remote:FireClient(p, ...) table.insert(V.sent, { p = p, t = W.now, ... }) table.insert(p.heard, { ... }) end
		function remote:FireAllClients(...) for _, p in V.players do self:FireClient(p, ...) end end
		local told = { SetAttribute = function(_, k, v) V.told[k] = v end }
		-- MissionSystem's part: the prize of a week is paid once (its own save knows the week)
		local function Economia(_, what, p, amount, week)
			assert(what == "premio", what)
			if p.loading then return false end
			p.save.PrizeWeek = p.save.PrizeWeek or {}
			if p.save.PrizeWeek[week] then return "ya" end
			if W.moneyDown then return false end
			p.save.PrizeWeek[week] = true
			p.save.money = (p.save.money or 0) + amount
			table.insert(W.paid, { who = p.UserId, n = amount, week = week })
			return "pagado"
		end
		local hook
		local Server = { FindFirstChild = function(_, n) return n == "Economia" and { Invoke = Economia } or nil end }
		local services = {
			Players = Players, ReplicatedStorage = { WaitForChild = function() return { WaitForChild = function() return Plaza end } end }, ServerStorage = Server,
			HttpService = { JSONEncode = function(_, t) return serde.encode("json", t) end },
			DataStoreService = { GetDataStore = function(_, n) return store(n) end, GetOrderedDataStore = ordered },
			UserService = { GetUserInfosByUserIdsAsync = function(_, ids) local l = {} for _, id in ids do table.insert(l, { Id = id, DisplayName = "Fuera" .. id, Username = "u" .. id }) end return l end },
		}
		local env = {
			game = { GetService = function(_, n) return assert(services[n], n) end, BindToClose = function(_, f) table.insert(V.closing, f) end },
			require = function(x) return x end, task = task, Vector3 = V3, warn = function(...) table.insert(W.warns, table.concat({ ... }, " ")) end, print = function() end,
			os = { time = function() return math.floor(W.now) end },
			Instance = { new = function(c)
				if c == "Configuration" then return told elseif c == "RemoteEvent" then return remote end
				assert(c == "BindableFunction", c)
				hook = {}
				return hook
			end },
		}
		env.os.clock = function() return W.now - 1.7e9 end
		task.spawn(luau.load(CODE, { debugName = "TopSemana", environment = env }))
		function V:tell(...) return hook.OnInvoke(...) end
		function V:say(p, ...) remote.OnServerEvent:Fire(p, ...) end
		-- somebody comes in. save = what MissionSystem keeps of them (the same table on every server)
		function V:join(id, save, o)
			o = o or {}
			local p = { UserId = id, Name = "Jugador" .. id, DisplayName = o.name or "", heard = {}, save = save or {}, attributes = { StreamTel = o.tel or 1, Donado = o.donado or 0, DonadoSemana = o.semana or 0 }, loading = o.loading, place = V3.new(0, 3, 0), walks = o.walks ~= false }
			function p:GetAttribute(k) return p.attributes[k] end
			function p:SetAttribute(k, v) p.attributes[k] = v end
			local body = setmetatable({}, { __index = function(_, k)
				if k == "Position" then return p.walks and V3.new((W.now * 12) % 400, 3, 0) or p.place end
				return nil
			end })
			p.Character = { FindFirstChild = function() return body end }
			p.V = V
			table.insert(V.players, p)
			Players.PlayerAdded:Fire(p)
			return p
		end
		function V:leave(p)
			Players.PlayerRemoving:Fire(p)
			table.remove(V.players, table.find(V.players, p))
		end
		function V:close()
			for _, f in V.closing do task.spawn(f) end
		end
		function V:list(what) return serde.decode("json", V.told[what] or "[]") end
		table.insert(W.servers, V)
		return V
	end
	return W
end
-- what the store has for somebody
local function record(W, id) local v = W.saved.DeCeroAStreamer_Plaza_v1["u_" .. id] return v and serde.decode("json", v) or nil end
local function names(rows) local l = {} for _, r in rows do table.insert(l, r.n .. "=" .. r.v) end return table.concat(l, " ") end

---------------------------------------------------------------------
print("THE HOURS")
do
	local W = newWorld()
	local V = W:server()
	local a, b, c, d = V:join(1, {}, { name = "Ana" }), V:join(2, {}, { walks = false }), V:join(3, {}, { tel = 0 }), V:join(4, {}, { walks = false })
	d.attributes.Jugando = "pool"
	W:run(600)
	check(a.attributes.Semana_horas > 560 and a.attributes.Semana_horas <= 605, "who walks around for ten minutes has ten minutes (" .. a.attributes.Semana_horas .. " s)")
	check(b.attributes.Semana_horas == 0, "who never moves has none")
	check(c.attributes.Semana_horas == 0, "who has no phone yet is not EN VIVO: none")
	check(d.attributes.Semana_horas > 560, "who stands at a game and plays it has them")
	a.walks = false
	local before = a.attributes.Semana_horas
	W:run(600)
	check(a.attributes.Semana_horas - before <= 70, "who stops moving gets one more minute at most (+" .. a.attributes.Semana_horas - before .. " s)")
	check(names(V:list("horas")):find("Ana=") ~= nil, "the board: " .. names(V:list("horas")))
	check(Plaza.show("horas", 7325) == "2 h 02 min", "two hours and two minutes are written \"" .. Plaza.show("horas", 7325) .. "\"")
	check(#W.warns == 0, "no errors " .. (W.warns[1] or ""))
end

print("CLIPS")
do
	local W = newWorld()
	local V = W:server()
	local a = V:join(1)
	W:run(30)
	for _ = 1, 5 do V:say(a, "clip") W:run(0.5) end
	check(a.attributes.Semana_clips == 1, "five at once count as one")
	for _ = 1, 30 do W:run(9) V:say(a, "clip") end
	W:run(1)
	check(a.attributes.Semana_clips == 20, "not more than 20 on one day (" .. a.attributes.Semana_clips .. ")")
	V:leave(a)
	W:run(5)
	a = V:join(1)
	W:run(30)
	V:say(a, "clip")
	W:run(1)
	check(a.attributes.Semana_clips == 20, "leaving and coming back does not give 20 more (" .. a.attributes.Semana_clips .. ")")
	W:run(86400)
	V:say(a, "clip")
	W:run(1)
	check(a.attributes.Semana_clips == 21, "the next day they count again")
	V:say(a, "carreras") V:say(a, "gano", a) V:say(a, nil) V:say(a, { 1 })
	W:run(1)
	check(a.attributes.Semana_carreras == 0, "a phone can say nothing but \"clip\"")
	check(#W.warns == 0, "no errors " .. (W.warns[1] or ""))
end

print("RACES")
do
	local W = newWorld()
	local V = W:server()
	local a = V:join(1, {}, { name = "Ana" })
	W:run(10)
	for _ = 1, 4 do V:tell("gano", a) end
	check(a.attributes.Semana_carreras == 4, "four wins against the house are four")
	for _ = 1, 9 do V:tell("gano", a, 77) end
	check(a.attributes.Semana_carreras == 9, "nine over the same friend count as five")
	for _ = 1, 2 do V:tell("gano", a, 78) end
	check(a.attributes.Semana_carreras == 11, "over somebody else they count")
	W:run(3)
	check(names(V:list("carreras")) == "", "nothing on the board yet: the photo finish comes first")
	W:run(15)
	check(names(V:list("carreras")) == "Ana=11", "then it is there: " .. names(V:list("carreras")))
end

print("TWO SERVERS")
do
	local W = newWorld()
	local V1, V2 = W:server(), W:server()
	local save = {}
	local a, b = V1:join(1, save, { name = "Ana" }), V2:join(2, {}, { name = "Beto" })
	W:run(10)
	for _ = 1, 6 do V1:tell("gano", a) end
	for _ = 1, 3 do V2:tell("gano", b) end
	V1:leave(a)
	W:run(2)
	a = V2:join(1, save, { name = "Ana" })
	W:run(2)
	check(a.attributes.Semana_carreras == 6, "what one did on the other server is there (" .. a.attributes.Semana_carreras .. ")")
	for _ = 1, 2 do V2:tell("gano", a) end
	W:run(400)
	check(record(W, 1).carreras == 8 and a.attributes.Semana_carreras == 8, "six there and two here are eight")
	check(names(V1:list("carreras")) == "Ana=8 Beto=3" or names(V1:list("carreras")) == "Fuera1=8 Fuera2=3" or names(V1:list("carreras")) == "Ana=8 Fuera2=3", "the other server's board: " .. names(V1:list("carreras")))
	check(names(V2:list("carreras")) == "Ana=8 Beto=3", "this one's: " .. names(V2:list("carreras")))
	-- both at once (Roblox lets somebody in again before the old server has written everything)
	local a1 = V1:join(1, save, { name = "Ana" })
	W:run(5)
	V1:tell("gano", a1) V2:tell("gano", a)
	W:run(300)
	check(record(W, 1).carreras == 10, "on two servers for a moment: nothing is lost (" .. record(W, 1).carreras .. ")")
	check(#W.warns == 0, "no errors " .. (W.warns[1] or ""))
end

print("MONDAY")
do
	local W = newWorld(MONDAY + 7 * 86400 - 1800) -- half an hour before the week ends
	local V = W:server()
	local saves, all = {}, {}
	for i = 1, 13 do
		saves[i] = {}
		all[i] = V:join(i, saves[i], { name = "J" .. i, walks = false })
	end
	W:run(20)
	for i = 1, 13 do for _ = 1, 20 - i do V:tell("gano", all[i]) end end -- 1st J1 (19), 2nd J2, ... 13th J13
	all[3].walks, all[12].walks = true, true                            -- J3 and J12 play
	W:run(900)
	local away = all[2]
	V:leave(away)                                                       -- the 2nd is not there when it ends
	W:run(890 - 20)
	local week = Plaza.week(W.now)
	W:run(60)                                                           -- midnight
	check(Plaza.week(W.now) == week + 1, "a new week has begun")
	check(all[1].attributes.Semana_carreras == 0, "everybody begins at 0 again")
	check(#V:list("carreras") == 0, "the board is empty")
	check(V.told.Acaba == Plaza.ends(week + 1), "and says when this week ends: in " .. Plaza.left(V.told.Acaba - W.now))
	check(#W.paid == 0, "no prize before the lists are final")
	W:run(800)
	local got = {}
	for _, p in W.paid do got[p.who] = (got[p.who] or 0) + p.n end
	check(got[1] == 2500, "the first has $2,500 (" .. tostring(got[1]) .. ")")
	check(got[3] == 1500 or got[3] == 2500, "who is 3rd with races and best with hours gets one prize: the better one (" .. tostring(got[3]) .. ")")
	check(got[4] == 300 and got[10] == 300, "4th to 10th: $300")
	check(got[11] == nil and got[13] == nil, "11th and later: nothing")
	check(got[12] ~= nil, "who is 12th with races but plays the longest gets that prize (" .. tostring(got[12]) .. ")")
	check(all[1].attributes.TituloSemana == "LEYENDA DE LA PISTA", "title of the first: " .. tostring(all[1].attributes.TituloSemana))
	check(all[4].attributes.TituloSemana == "TOP 10 DE LA SEMANA", "title of the 4th: " .. tostring(all[4].attributes.TituloSemana))
	local told = 0
	for _, h in all[1].heard do if h[1] == "premio" then told += 1 end end
	check(told == 1, "the phone hears it once")
	check(got[2] == nil, "who is away has not got theirs yet")
	W:run(2 * 86400)
	local late = V:join(2, saves[2], { name = "J2" })
	W:run(20)
	check(saves[2].money == 1500, "they come back on Wednesday: $1,500 (" .. tostring(saves[2].money) .. ")")
	check(late.attributes.TituloSemana == "ESTRELLA DE LA PISTA", "and the title until Sunday: " .. tostring(late.attributes.TituloSemana))
	V:leave(late)
	W:run(5)
	late = V:join(2, saves[2], { name = "J2" })
	W:run(200)
	check(saves[2].money == 1500, "coming back again pays nothing more")
	check(late.attributes.TituloSemana == "ESTRELLA DE LA PISTA", "the title is still there")
	W:run(5 * 86400)
	check(all[1].attributes.TituloSemana == nil, "the week after that the title of who has not played is gone")
	check(late.attributes.TituloSemana == "ESTRELLA DEL EN VIVO", "who has played on has the new week's: " .. tostring(late.attributes.TituloSemana))
	check(saves[1].money == 2500 or saves[1].money > 2500, "and nobody has lost anything")
	check(#W.warns == 0, "no errors " .. (W.warns[1] or ""))
end

print("AWAY FOR TWO WEEKS, AND MONEY THAT CAN'T BE WRITTEN DOWN")
do
	local W = newWorld(MONDAY + 7 * 86400 - 1800)
	local V = W:server()
	local s1, s2 = {}, {}
	local a, b = V:join(1, s1), V:join(2, s2)
	W:run(20)
	V:tell("gano", a) V:tell("gano", a) V:tell("gano", b)
	W:run(5)
	V:leave(a)
	W.moneyDown = true
	W:run(1800 + 1200)
	check(s2.money == nil, "the save is down: nothing paid")
	check(record(W, 2).debe[1] ~= nil, "but the week is still open")
	W.moneyDown = false
	W:run(300)
	check(s2.money == 1500 or s2.money == 2500, "when it is back the prize comes by itself (" .. tostring(s2.money) .. ")")
	check(#record(W, 2).debe == 0, "and the week is settled")
	W:run(15 * 86400)
	a = V:join(1, s1, { loading = true })
	W:run(60)
	check(s1.money == nil, "back after two weeks, the save is still loading: not yet")
	a.loading = false
	W:run(260)
	check(s1.money == 2500, "then the prize is there (" .. tostring(s1.money) .. ")")
	check(a.attributes.TituloSemana == nil, "without a title: that was another week's")
end

print("THE STORE IS DOWN")
do
	local W = newWorld()
	local V = W:server()
	W.down = true
	local a = V:join(1, {}, { name = "Ana" })
	W:run(20)
	for _ = 1, 3 do V:tell("gano", a) end
	W:run(400)
	check(a.attributes.Semana_carreras == 3, "one plays on, the phone shows three")
	check(record(W, 1) == nil, "nothing could be written")
	W.down = false
	W:run(300)
	check(record(W, 1) ~= nil and record(W, 1).carreras == 3, "afterwards it is all there")
	check(W.ordered["carreras_s" .. Plaza.week(W.now)].u_1 == 3, "also in the list")
	W.down = true
	V:tell("gano", a)
	W:run(200)
	W.down = false
	V:close()
	W:run(10)
	check(record(W, 1).carreras == 4, "the server closes: the last one is saved too")
	check(#W.warns > 0, #W.warns .. " warnings in the log while it was down")
end

print("WHO COOPERATES")
do
	local W = newWorld()
	local V, V2 = W:server(), W:server()
	local a, b = V:join(1, {}, { name = "Ana" }), V:join(2, {}, { name = "Beto", donado = 150, semana = 0 })
	local c = V2:join(3)
	W:run(20)
	a.attributes.Donado, a.attributes.DonadoSemana = 50, 50
	V:tell("dono", a, 50)
	W:run(1)
	check(names(V:list("siempre")) == "Beto=150 Ana=50", "the wall of all time: " .. names(V:list("siempre")))
	check(names(V:list("semana")) == "Ana=50", "this week's: " .. names(V:list("semana")))
	local heard = false
	for _, h in b.heard do if h[1] == "dono" and h[2].n == "Ana" and h[2].r == 50 and h[2].t == 50 then heard = true end end
	check(heard, "everybody on the server hears it")
	a.attributes.Donado, a.attributes.DonadoSemana = 550, 550
	V:tell("dono", a, 500)
	W:run(200)
	check(names(V:list("siempre")) == "Ana=550 Beto=150", "now Ana is first")
	check(names(V2:list("siempre")) == "Fuera1=550 Fuera2=150", "and on the other server: " .. names(V2:list("siempre")))
	check(#W.warns == 0, "no errors " .. (W.warns[1] or ""))
end

print("HOW OFTEN THE STORE IS ASKED")
do
	local W = newWorld()
	local V = W:server()
	for i = 1, 20 do V:join(i) end
	W:run(300)
	local reads, writes = W.reads, W.writes
	W:run(600)
	check((W.reads - reads) / 10 <= 2.5, string.format("%.1f lists a minute (Roblox lets a server with 20 players read 45)", (W.reads - reads) / 10))
	check((W.writes - writes) / 10 <= 12, string.format("%.1f saves a minute with 20 players (allowed: 260)", (W.writes - writes) / 10))
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
