-- The drag races in Roblox's own engine, on the real strip, with the complete client and the race's own server and client scripts:
-- down the way in and onto the line, the lights, the rival of the house in the lane next to it, 800 studs, the photo finish from the
-- sky, the slip, El Bujías, REVANCHA. (The server alone, with many drivers, runs without the game: ../strip_server.luau.)
--   pack.py strip.luau [WHAT=ride,photo,enter,bujias,horse,walls,people,times,fast,pose] [KIND=Moto+Toro+...] [LANE=2] [AT=line,3 for pose]
local WHAT = string.split(OPT.WHAT or "ride,bujias,walls,people", ",")
local function on(name) return table.find(WHAT, name) ~= nil end
local me, MOCK = World.me, World.mock
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) else print("   ok  " .. text) end return ok end
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local function near(a, b, by) return type(a) == "number" and math.abs(a - b) <= by end
me.Parent = MOCK.Players
if OPT.FROM then me:SetAttribute("Origin", OPT.FROM) end
local Tags = game:GetService("CollectionService")

---------------------------------------------------------------------
-- the two scripts of the races, with the clock of the test and a slow line between them
---------------------------------------------------------------------
local LAG = tonumber(OPT.LAG) or 0.08
local later = {}
function MOCK.delay(s, fn, ...) table.insert(later, { at = World.clock + s, fn = fn, a = table.pack(...) }) end
local remote = { OnClientEvent = World.Signal(), OnServerEvent = World.Signal() }
function remote:FireServer(...) local a = table.pack(...) MOCK.delay(LAG, function() remote.OnServerEvent:Fire(me, table.unpack(a, 1, a.n)) end) end
local results, heard = {}, {}
function remote:FireClient(p, ...)
	local a = table.pack(...)
	if p ~= me then return end
	table.insert(heard, a[1] .. (type(a[2]) == "string" and ": " .. a[2] or ""))
	if a[1] == "resultado" then table.insert(results, a[2]) end
	MOCK.delay(LAG, function() remote.OnClientEvent:Fire(table.unpack(a, 1, a.n)) end)
end
function remote:FireAllClients(...) self:FireClient(me, ...) end
MOCK.arrancones = remote
local paid, clips, feria = {}, 0, 0
local clipAt, skyAt = 0, 0 -- when the clip began, and when the picture from the sky was last there
MOCK.functions = {
	Economia = { Invoke = function(_, _, _, n) feria += n table.insert(paid, n) return true end },
	Streaming = { Invoke = function(_, what, _, a) if what == "grabar" then clips += 1 clipAt = World.clock return true end if what == "juego" then feria += a return { pagado = a, queda = 600 } end return true end },
	Motos = { Invoke = function(_, p, at) return MOCK.server.hand(p, at) end },
}
function MOCK.Store:GetOrderedDataStore() local t = { UpdateAsync = function() end, GetSortedAsync = function() return { GetCurrentPage = function() return {} end } end } return t end
local plain = MOCK.Store.GetDataStore
function MOCK.Store:GetDataStore(name)
	local s = plain(self, name)
	function s:UpdateAsync(k, fn) s:SetAsync(k, fn(s:GetAsync(k))) end
	return s
end
function MOCK.Players:GetNameFromUserIdAsync(id) return "Web" .. id end

local function swap(path, from, to)
	local n
	SRC[path], n = string.gsub(SRC[path], from, to)
	assert(n > 0, path .. ": " .. from)
end
local SERVER, CLIENT = "src/place/ServerScriptService/ArranconesCarrera.server.luau", "src/client/Arrancones.client.luau"
for _, path in { SERVER, CLIENT } do swap(path, "workspace:GetServerTimeNow%(%)", "MOCK.now()") end
for _, path in { SERVER, CLIENT } do swap(path, "task%.delay%(", "MOCK.delay(") end
swap(SERVER, 'Instance%.new%("RemoteEvent"%)\nremote%.Name = "ArranconesRemote"\nremote%.Parent = ReplicatedStorage', "MOCK.arrancones")
swap(SERVER, "ServerStorage:FindFirstChild%(name%)", "MOCK.functions[name]")
swap(SERVER, 'told:SetAttribute%("Estado", text%)', 'told:SetAttribute("Estado", text) MOCK.delay(0, function() if MOCK.readState then MOCK.readState() end end)')
swap(CLIENT, 'ReplicatedStorage:WaitForChild%("ArranconesRemote", 60%)', "MOCK.arrancones")
swap(CLIENT, 'told:GetAttributeChangedSignal%("Estado"%):Connect%(read%)', "MOCK.readState = read")
if OPT.WON then -- rivals beaten before: WON=pulga+cafetera
	MOCK.saved["DeCeroAStreamer_Arrancones_v1/u_777"] = { won = {}, races = 3, wins = 2, best = 12 }
	for _, id in string.split(OPT.WON, "+") do MOCK.saved["DeCeroAStreamer_Arrancones_v1/u_777"].won[id] = true end
end

World.server()
World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { numbers = numbers, key = vehicleKey, vehicles = VEH, items = ITEM }")
local client = World.client()
World.run(SERVER, game:GetService("ServerScriptService"), {}, "MOCK.races = { enter = enter, state = function() return race end, data = data, load = load }")
World.run(CLIENT, RS, {}, "MOCK.mine = { run = run, house = house, strip = strip, screen = screen, finish = finish, gate = function() return gate end, black = function() return curtain ~= nil end }")
local A = require(RS.Shared.Arrancones)
local House = require(RS.Shared.Arranque.House)
local races, mine = MOCK.races, MOCK.mine
local run, screen, house = mine.run, mine.screen, mine.house
local stream = World.stream()
local sky = World.sky(mine.finish, A.FINISH, 1)
races.load(me)
task.wait(0.2)

local spent, worst = 0, 0
local cam = workspace.CurrentCamera
local plainStep = World.step
function World.step(dt) -- (World.follow steps with it too)
	plainStep(dt)
	MOCK.Run.Heartbeat:Fire(dt)
	if MOCK.mine.finish.showing then skyAt = World.clock end
	local due = {}
	for i = #later, 1, -1 do if later[i].at <= World.clock then table.insert(due, 1, table.remove(later, i)) end end
	for _, q in due do task.spawn(q.fn, table.unpack(q.a, 1, q.a.n)) end
end
local step = World.step
-- how long the races' own part of a frame takes
do
	local list = MOCK.Run.PreSimulation.list
	local own = list[#list]
	list[#list] = function(dt) local t = os.clock() own(dt) local x = os.clock() - t spent += x worst = math.max(worst, x) end
end
local model, chassis
local function drop()
	if not model then return end
	World.release()
	World.bodies[model] = nil
	model:Destroy()
	model, chassis = nil, nil
	for _ = 1, 30 do step(1 / 60) end
end
-- sits in a vehicle at x, z looking along yaw (-90 degrees = east), with parts from the garage
local function ride(kind, x, z, yaw, parts)
	drop()
	model = World.make(kind, x, z, yaw or -math.pi / 2)
	chassis = model.Chassis
	local key = MOCK.garage.key(model) -- (the free Raptor's model is called OldPickup, a rented Canam Renta_Canam)
	assert(key or kind == "Caballo", "the garage does not know " .. kind)
	if parts and key then MOCK.garage.numbers(model, MOCK.garage.vehicles[key], parts, key) end
	assert(World.sit(model), "does not sit")
	step(1 / 60)
end
local function hits()
	local b = World.bodies[model]
	local out = {}
	for name, n in b and b.hits or {} do if name ~= "Terrain" then table.insert(out, name .. " " .. n) end end
	table.sort(out)
	if b then b.hits = {} end
	return #out > 0 and table.concat(out, ", ") or "nothing"
end
-- keeps to the middle of a lane, looking east
local function steer(z)
	local cf = chassis.CFrame
	local way = Vector3.new(1, 0, math.clamp((z - cf.Z) * 0.05, -0.5, 0.5))
	return math.clamp(math.atan2(way:Dot(cf.RightVector), way:Dot(cf.LookVector)) * 2.2, -1, 1)
end
local function reach() return require(RS.Shared.Arranque.Run).reach(client.car()) end
-- which lamps of a lane's start lights are on
local KINDS = { "PreStage", "Stage", "Amber1", "Amber2", "Amber3", "Green", "Red" }
local function lit(lane)
	local out, n = {}, 0
	for _, k in KINDS do
		for _, p in Tags:GetTagged("ArranconesLuz") do
			if p:GetAttribute("Lane") == lane and p:GetAttribute("Kind") == k and p.Material == Enum.Material.Neon then
				if not table.find(out, k) then table.insert(out, k) end
				n += 1
			end
		end
	end
	return table.concat(out, " "), n
end
local function board(lane)
	for _, p in Tags:GetTagged("ArranconesTablero") do
		if (p:GetAttribute("Lane") or 0) == lane then for _, l in p:GetDescendants() do if l:IsA("TextLabel") and l.Name == "Texto" then return (string.gsub(l.Text, "\n", " / ")) end end end
	end
	return "no board"
end

-- one run. how(t since green or nil) -> gas, nitro, brake
local function one(lane, how, each)
	local r = { held = 0, side = 0, seen = {} }
	local green, got, t = nil, #results, 0
	local stood
	local beat, news, gap = {}, nil, { 0, 0 } -- what every press was worth; the furthest it was behind where it should be, and at what time
	r.beat, r.gap = beat, gap
	sky.start()
	while t < 75 do
		local gas, nitro, brake = how(run.mode == "corre" and run.time or nil)
		World.pad(run.mode == "libre" and r.took and 0 or steer(A.LANES[lane]), gas, brake or 0, nitro and { "ButtonX" } or nil)
		local nose, was = chassis.Position.X + reach(), run.mode
		step(1 / 60)
		t += 1 / 60
		local now = chassis.Position.X + reach()
		if run.mode == "linea" and was == "linea" then
			stood = stood or chassis.Position
			r.held = math.max(r.held, (chassis.Position - stood).Magnitude)
		end
		if was == "linea" and run.mode == "corre" then green = World.clock - 1 / 60 end
		if green and not r.took and now >= A.FINISH then
			r.took = World.clock - green - 1 / 60 * (now - A.FINISH) / (now - nose)
			r.fast, r.side, r.rival = chassis.AssemblyLinearVelocity.Magnitude, math.abs(chassis.Position.Z - A.LANES[lane]), house.far
			r.lost = run.mine and run.mine.best
		end
		if run.mine and run.mode == "corre" then
			if run.mine.news and run.mine.news ~= news then
				news = run.mine.news
				table.insert(beat, string.format("%s %+.3f", news[1], news[2]))
			end
			local behind = run.mine.pace.far - run.far
			if behind > gap[1] then gap[1], gap[2] = behind, run.time end
			if OPT.TRACE and not run.mine.traced then
				local frame = run.mine.frame
				run.mine.traced = ""
				run.mine.frame = function(self, dt, far, speed, input, bottle)
					frame(self, dt, far, speed, input, bottle)
					self.traced = string.format("dt %.4f, %.2f -> %.2f", dt, speed, input.goal or -1)
				end
			end
			if OPT.TRACE and math.floor(run.time * 60) % tonumber(OPT.TRACE) == 0 then
				local sim, p, b = client.car().sim, run.mine.pace, client.bottle()
				print(string.format("   %.2f s: %.1f of %.1f studs, %.1f of %.1f studs/s, gear %d, nitro %s %.2f, pulls %.1f, asked %s", run.time, run.far, p.far, sim.forward, p.speed, p.gear, tostring(b.on), b.charge, sim.longAcc, run.mine.traced))
			end
		end
		sky.each()
		if each then each(t) end
		if r.took and run.mode == "libre" and #results > got and not r.x then r.x, r.slow = chassis.Position.X, chassis.AssemblyLinearVelocity.Magnitude break end
	end
	r.result, r.t = results[got + 1], t
	return r
end
local function report(name, r)
	local q = r.result or {}
	local y, c = q.yo or {}, q.contra or {}
	local function n(v) return v and f(v, 3) or "-" end
	print(string.format("%-34s %s (really %s) at %s | lost %s at the start, %s on the way, %s with the nitro; %s: %s %s %s = %s | %s beside its lane, free at x = %s | %s%s %s | $%s | bumped into %s",
		name, n(y.t), n(r.took), r.fast and f(r.fast, 0) or "-", n(y.react), n(y.cambios), n(y.nitro), tostring(c.nombre), n(c.react), n(c.cambios), n(c.nitro), n(c.t), f(r.side), r.x and f(r.x, 0) or "-",
		q.gano and "won by " or "lost by ", tostring(q.carros), q.foto and "(photo)" or "", tostring(q.premio), hits()))
	print("   presses: " .. table.concat(r.beat, ", ") .. string.format(" | at the most %.1f studs behind, after %.2f s", r.gap[1], r.gap[2]))
end
-- onto the line from a little behind it
local function line(kind, lane, parts) ride(kind, 434, A.LANES[lane], nil, parts) end
-- rolls onto it, and then runs like World.racer
local function racer(o)
	local play = World.racer(o or {})
	return function(t)
		local gas, nitro = play(t)
		if not t and run.mode == "libre" and run.cool <= 0 then gas = o and o.roll or 0.35 end
		return gas, nitro
	end
end
local ALL = function() local items = MOCK.garage.items return { Motor = #items.Motor.speed, Turbo = #items.Turbo.accel, Nitro = 2, NitroCasero = 1 } end

if on("ride") then
	local kind, lane = OPT.KIND or "Moto", tonumber(OPT.LANE) or 2
	print("== " .. kind .. " onto the line of lane " .. lane)
	line(kind, lane, {})
	local said, lamps, poses, wrong, places, glows, before, read = {}, {}, {}, 0, {}, 0, nil, 0
	local r = one(lane, racer({ react = 0.12, off = 0.03, blue = true }), function()
		local text = screen.aviso.Visible and screen.big.Text .. " / " .. screen.small.Text or "-"
		if said[#said] ~= text then table.insert(said, text) end
		local now = lit(lane)
		if lamps[#lamps] ~= now then table.insert(lamps, now) end
		local p = mine.strip.mood.pose
		if poses[#poses] ~= p then table.insert(poses, p) end
		if run.race and run.race.glow > 0.9 and before ~= run.race.shifts then before = run.race.shifts glows += 1 end
		if run.race and run.race.blue and screen.word2.Visible and screen.word2.Text == "NITRO" then read += 1 / 60 end
		if run.mode == "corre" and run.time > 1 and house.far then
			local place = screen.place.Text
			if place ~= "" and place ~= (run.far >= house.far and "1° de 2" or "2° de 2") and math.abs(run.far - house.far) > 1.5 then wrong += 1 end
			if place ~= "" and places[#places] ~= place then table.insert(places, place) end
		end
	end)
	report("presses 0.03 s late", r)
	check(r.result and near(r.result.yo.t, r.took or 0, 0.02), "the time is the real one")
	check(r.result and near(r.took, r.lost + r.result.yo.react + r.result.yo.cambios + r.result.yo.nitro, 0.03), string.format("and adds up: %s perfect + what was lost", f(r.lost or 0, 3)))
	check(r.held < 0.25, "stands still on the line (" .. f(r.held, 3) .. ")")
	check(string.find(table.concat(lamps, " | "), "PreStage Stage | PreStage Stage Amber1 | PreStage Stage Amber1 Amber2 | PreStage Stage Amber1 Amber2 Amber3 | PreStage Stage Green", 1, true) ~= nil, "the lights of my lane: " .. table.concat(lamps, " | "))
	check(string.find(table.concat(poses, " "), "1 2 3 4 5", 1, true) ~= nil, "La Chispa: " .. table.concat(poses, " "))
	check(glows >= 3, "the pedal lit up " .. glows .. " times")
	check(read > 0.3, string.format("one can read NITRO under the blue mark for %.2f s", read))
	check(me:GetAttribute("ArranconesAzul") == true, "the server knows now that it has used a blue mark: no more explaining")
	check(wrong == 0 and #places > 0, "the bar says who is ahead: " .. table.concat(places, ", ") .. (wrong > 0 and " (wrong in " .. wrong .. " pictures)" or ""))
	local q = r.result or {}
	check(q.contra and q.contra.nombre == (OPT.WON and A.rival(#string.split(OPT.WON, "+") + 1, "Mochis").name or "La Pulga"), "against " .. tostring(q.contra and q.contra.nombre))
	if r.rival then
		local ahead = A.LONG - r.rival -- studs the rival's nose has to go when mine is at the line (below 0: it was first)
		check((ahead > 0) == (q.gano == true), string.format("what one sees is what counts: its nose %s studs from the line when mine is there, the server says %s by %s", f(ahead, 1), q.gano and "won" or "lost", tostring(q.carros)))
	end
	check((r.x or 9999) < A.SAND and r.slow < 3, "stands at x = " .. f(r.x or 0, 0) .. " when it is mine again, before the sand")
	check(clips == 1 and skyAt > clipAt and skyAt - clipAt < 29.5, string.format("%d clip, %.1f s from its start to the end of the photo finish (Roblox stops at 30)", clips, skyAt - clipAt))
	for _ = 1, 110 do World.pad(0, 0, 1) step(1 / 60) end
	check(screen.tarjeta.Visible, "the card is up: " .. screen.title.Text .. " | " .. screen.pay.Text .. " | " .. screen.again.Text .. " | " .. screen.tip.Text)
	print("   what stood on the screen: " .. table.concat(said, "  >  "))
	print("   the boards: " .. board(0) .. " || " .. board(lane) .. " || " .. board(A.beside(lane)))
	check(string.find(board(0), "ÚLTIMA CARRERA", 1, true) ~= nil and string.find(board(lane), "km/h", 1, true) ~= nil, "the boards show the result")
	print(string.format("   the races' own part of a frame: %.2f ms on average, %.1f at worst", spent / World.frames * 1000, worst * 1000))
	task.wait(0.1)
	check(stream.cuts == 1, "the clip was told " .. stream.cuts .. " times to end")
	print("   the chat was told: " .. table.concat(stream.said, ", "))

	print("== REVANCHA")
	screen.on.again()
	local at = World.clock
	while World.clock - at < 8 and run.mode ~= "linea" do World.pad(0, 0, 0) step(1 / 60) end
	check(run.mode == "linea" and World.clock - at < 1.5, "back on the line after " .. f(World.clock - at, 1) .. " s")
	for _ = 1, 90 do World.pad(0, 0, 0) step(1 / 60) end
	check(not mine.black() and not screen.tarjeta.Visible, "the curtain is open again, the card gone")
	-- gas all the time: smoke, then the red light, and no gear changed in time
	local smoke, tires = 0, 0
	local r2 = one(run.lane, function() return 1, false end, function()
		smoke = math.max(smoke, run.burn)
		if run.mode == "linea" then tires = math.max(tires, client.fx() and 1 or 0) end
	end)
	report("gas all the time", r2)
	check(clips == 2 and skyAt - clipAt < 29.5, string.format("the longest clip there is: %.1f s", skyAt - clipAt))
	check(smoke > 0.99 and r2.result and r2.result.yo.roja == true and r2.held < 0.25, "the tires burn on the spot, then the red light")
end

if on("enter") then
	-- the way a player drives up: off the street, down the way in, left into a lane
	local list = OPT.KIND and string.split(OPT.KIND, "+") or { "Moto", "RazerXP", "Toro" }
	for _, kind in list do
		for lane = 1, 4 do
			if OPT.LANE and tonumber(OPT.LANE) ~= lane then continue end
			while races.state().s ~= "libre" do step(1 / 30) end
			ride(kind, 396, 384, math.pi + 0.9)
			run.cool = 0
			local z = A.LANES[lane]
			local path, seconds = {}, 0
			local pts = { { 394, 382 }, { 414, 398 }, { 424, 414 }, { 425, math.max(z - 16, 424) }, { 430, z - 5 }, { 442, z }, { 470, z } }
			local _, why = pcall(World.follow, client, { speed = 24, corner = 13, pts = pts }, 1 / 60, function(_, t)
				seconds = t
				if run.mode == "guia" and not path[1] then path = { chassis.Position.X, chassis.Position.Z, run.lane } end
				if run.mode == "linea" then error("ON THE LINE") end
			end, 25)
			local there = string.find(tostring(why), "ON THE LINE", 1, true) ~= nil
			local fine = there and run.lane == lane
			for _ = 1, 20 do World.pad(0, 0, 0) step(1 / 60) end
			check(fine and near(chassis.Position.X + reach(), A.START - A.NOSE, 0.05), string.format("%s, lane %d: %s after %.1f s, taken at %s, nose at %s | bumped into %s", kind, lane, there and "on the line of lane " .. tostring(run.lane) or tostring(why), seconds, path[1] and string.format("%.0f, %.0f", path[1], path[2]) or "-", f(chassis.Position.X + reach()), hits()))
			-- the brake = back again
			for _ = 1, 60 * 3 do World.pad(0, 0, run.mode == "linea" and 1 or 0) step(1 / 60) end
			check(run.mode == "libre" and chassis.Position.X < A.START - 12, "the brake takes it back to x = " .. f(chassis.Position.X, 0))
		end
	end
end

if on("bujias") then
	print("== on foot, to El Bujías")
	drop()
	World.stand(me)
	me.Character:PivotTo(CFrame.new(A.BUJIAS[1], 4, A.BUJIAS[2] + 5))
	while races.state().s ~= "libre" do step(1 / 30) end
	local prompts = 0
	for _, p in Tags:GetTagged("ArranconesBujias") do
		local q = p:FindFirstChild("PromptArrancones")
		if q then prompts += 1 print("   " .. p:GetFullName() .. ": " .. q.ActionText .. " / " .. q.ObjectText .. " at " .. tostring(p.Position)) end
	end
	check(prompts == 1, "one prompt on El Bujías")
	MOCK.spawned = nil
	races.enter(me)
	check(MOCK.spawned ~= nil, "the motorcycle is handed out")
	for _ = 1, 12 do step(1 / 60) end
	check(mine.black(), "behind the curtain")
	task.wait(0.4)
	model, chassis = MOCK.spawned, MOCK.spawned.Chassis
	World.track(model)
	check(me.Character:FindFirstChildOfClass("Humanoid").SeatPart == model.Seat, "sits on it")
	local at = World.clock
	while World.clock - at < 8 and run.mode ~= "linea" do World.pad(0, 0, 0) step(1 / 60) end
	check(run.mode == "linea", "taken onto the line of lane " .. tostring(run.lane) .. " after " .. f(World.clock - at, 1) .. " s")
	for _ = 1, 90 do World.pad(0, 0, 0) step(1 / 60) end
	check(not mine.black(), "the curtain opens")
	local r = one(run.lane or 2, World.racer({}))
	report("from El Bujías", r)
	check(r.result and r.result.yo.t ~= nil, "and runs")

	print("== on foot, the own car stands in the pits")
	ride("RazerXP", 390, 545, 0)
	World.stand(me)
	me.Character:PivotTo(CFrame.new(A.BUJIAS[1], 4, A.BUJIAS[2] + 5))
	while races.state().s ~= "libre" do step(1 / 30) end
	MOCK.spawned = nil
	races.enter(me)
	check(MOCK.spawned == nil and me.Character:FindFirstChildOfClass("Humanoid").SeatPart == model.Seat, "sits in the own car, no motorcycle comes")
	at = World.clock
	while World.clock - at < 8 and run.mode ~= "linea" do World.pad(0, 0, 0) step(1 / 60) if World.frames % 6 == 0 then task.wait() end end
	local took = World.clock - at
	for _ = 1, 60 do World.pad(0, 0, 0) step(1 / 60) end
	check(run.mode == "linea" and near(chassis.Position.X + reach(), A.START - A.NOSE, 0.1), "stands on the line of lane " .. tostring(run.lane) .. " after " .. f(took, 1) .. " s, nose at " .. f(chassis.Position.X + reach()))
end

if on("horse") then
	print("== a horse on the drag strip")
	line("Caballo", 3)
	local burnt = 0
	local play = racer({ roll = 0.5 })
	local r = one(3, function(t) if not t and run.mode == "linea" and mine.gate().s == "espera" then return 1 end return play(t) end, function() burnt = math.max(burnt, run.burn) end)
	report("on the horse", r)
	check(r.result and r.result.yo.t ~= nil and burnt == 0, "it runs, and burns no rubber")
end

-- the sky view at the end of a race, with the real vehicles and whoever sits in them
if on("photo") then
	for _, kind in string.split(OPT.KIND or "Moto+Toro", "+") do
		print("== the photo finish of " .. kind)
		while races.state().s ~= "libre" do step(1 / 30) end
		line(kind, tonumber(OPT.LANE) or 2, OPT.PARTS and ALL() or {})
		run.cool = 0
		local r = one(tonumber(OPT.LANE) or 2, racer({ off = tonumber(OPT.OFF) }))
		report(kind, r)
		sky.check(check)
		check((r.x or 9999) < A.SAND and r.slow < 3 and r.side < 3, "stands at x = " .. f(r.x or 0, 0))
		step(1 / 60) -- (one more picture: the camera is mine again)
		check((cam.CFrame.Position - chassis.Position).Magnitude < 45 and cam.CFrame.Position.Y < 30, "the camera is behind it again, " .. f((cam.CFrame.Position - chassis.Position).Magnitude, 0) .. " studs away")
		for _ = 1, 100 do World.pad(0, 0, 1) step(1 / 60) end
		check(screen.tarjeta.Visible, "and then the card: " .. screen.title.Text .. " | " .. screen.pay.Text .. " | " .. screen.tip.Text)
	end
	print("== gets out while the picture shows")
	while races.state().s ~= "libre" do step(1 / 30) end
	line("RazerXP", 3)
	run.cool = 0
	local play, out = racer({}), nil
	local t = 0
	while t < 60 and not out do
		World.pad(run.mode == "libre" and 0 or steer(A.LANES[3]), play(run.mode == "corre" and run.time or nil))
		step(1 / 60)
		t += 1 / 60
		if mine.finish.phase == "lenta" and mine.finish.real > 0.4 then out = World.clock end
	end
	check(out ~= nil and mine.finish.showing, "the picture shows")
	World.stand(me)
	for _ = 1, 50 do step(1 / 60) end
	local unseen = 0
	for _, d in me.Character:GetDescendants() do if d:IsA("BasePart") and d.LocalTransparencyModifier > 0.5 then unseen += 1 end end
	for _, d in model:GetDescendants() do if d:IsA("BasePart") and d.LocalTransparencyModifier > 0.5 then unseen += 1 end end
	check(not mine.finish.busy and not mine.finish.showing and unseen == 0, "it is over, and nobody stays out of sight (" .. unseen .. ")")
	check(#MOCK.drawing == 1, "nothing of it goes on drawing")
end

-- how fast everything is over the strip with what the garage sells: a perfect run, and one that only holds the gas
if on("times") then
	print("== times")
	local SETS = { { "nothing bought", {} }, { "motor 1 turbo 1 nitro 2", { Motor = 1, Turbo = 1, Nitro = 1 } }, { "motor 2 turbo 1 nitro 3", { Motor = 2, Turbo = 1, Nitro = 2 } }, { "everything", ALL() } }
	local HOW = { { "", { react = 0.1 } }, { ", only gas", { react = 0.1, press = false, nitro = false } } }
	for _, kind in string.split(OPT.KIND or "Moto", "+") do
		for i, s in SETS do
			if OPT.SET and not table.find(string.split(OPT.SET, "+"), tostring(i)) then continue end
			for h, how in HOW do
				if OPT.HOW and tonumber(OPT.HOW) ~= h then continue end
				while races.state().s ~= "libre" do step(1 / 30) end
				line(kind, 2, s[2])
				run.cool = 0
				local r = one(2, racer(how[2]))
				report(kind .. ", " .. s[1] .. how[1], r)
				local y = r.result and r.result.yo or {}
				check(r.took ~= nil and r.side < 3 and near(r.took, (r.lost or 0) + (y.react or 0) + (y.cambios or 9) + (y.nitro or 9), 0.03), string.format("perfect %s, lost %s", f(r.lost or 0, 3), f((r.took or 99) - (r.lost or 0), 3)))
				check(h == 2 and (y.cambios or 0) > 1 or h == 1 and (y.cambios or 9) + (y.nitro or 9) < 0.1, h == 2 and "only holding the gas costs a lot" or "everything on the beat costs nothing")
				check((r.x or 9999) < A.SAND and r.slow < 3, "stands at x = " .. f(r.x or 0, 0))
				for _ = 1, 30 do World.pad(0, 0, 1) step(1 / 60) end
			end
		end
	end
end

if on("walls") then
	print("== every lane, nothing in the way; the way in; the ways of the rivals")
	local solid = RaycastParams.new()
	solid.RespectCanCollide = true
	local skip = { workspace:FindFirstChild("ArranconesCarros"), me.Character }
	for m in World.bodies do table.insert(skip, m) end
	solid.FilterDescendantsInstances = skip
	for lane, z in A.LANES do
		local hit = workspace:Blockcast(CFrame.lookAlong(Vector3.new(A.START - 22, 3.3, z), Vector3.new(1, 0, 0)), Vector3.new(7.6, 4.8, 14), Vector3.new(1146 - A.START + 22, 0, 0), solid)
		check(hit == nil, "lane " .. lane .. (hit and ": " .. hit.Instance:GetFullName() .. " at " .. tostring(hit.Position) or ""))
	end
	-- whatever one sees, solid or not: nothing stands where the rivals drive
	local all = OverlapParams.new()
	all.FilterDescendantsInstances = skip
	local function inside(cf, size)
		local out = {}
		for _, p in workspace:GetPartBoundsInBox(cf, size, all) do
			if p.Transparency < 0.95 and p.Position.Y + p.Size.Y / 2 > 0.9 and not p:IsA("Terrain") then table.insert(out, p:GetFullName()) end
		end
		return out
	end
	for n, r in A.RIVALS do
		local data = A.CARS[r.car]
		local long = data.front + (data.back or data.front)
		local seen = {}
		for _, lane in { A.beside(1), A.beside(2) } do -- (the rival only ever stands in one of these two; people: ../clear_way.luau)
			for t = 0, House.READY, 0.05 do
				local x, z, look = House.come(data, r.star, r.go.smoke, lane, t)
				local cf = CFrame.lookAlong(Vector3.new(x, 3, z) + look * (data.front - long / 2), look)
				for _, name in inside(cf, Vector3.new(7, 4, long)) do seen[name] = (seen[name] or 0) + 1 end
			end
			for x = A.START, A.STOP, 6 do for _, name in inside(CFrame.new(x, 3, A.LANES[lane]), Vector3.new(6.2, 4, 7)) do seen[name] = (seen[name] or 0) + 1 end end
		end
		local l = {}
		for name, c in seen do table.insert(l, name .. " " .. c) end
		check(#l == 0, A.rival(n, "Mochis").name .. (#l > 0 and " drives through " .. table.concat(l, ", ", 1, math.min(#l, 8)) or ": its way is free"))
	end
end

if on("people") then
	print("== people, lights, boards")
	local folder = RS:FindFirstChild("ArranconesCarrera")
	check(folder ~= nil and #folder:GetChildren() == 7, "the cars of the rivals wait in ReplicatedStorage: " .. (folder and #folder:GetChildren() or 0))
	local tags = { Gente = 560, ArranconesLuz = 28, ArranconesChispa = 1, ArranconesPizarra = 3, ArranconesBujias = 1, ArranconesCoche = 7, ArranconesSonido = 1, ArranconesTablero = 5, ArranconesGanador = 1, CarrilLumbre = 1, CarrilNacho = 1 }
	for tag, least in tags do local n = #Tags:GetTagged(tag) check(n >= least, tag .. ": " .. n) end
	check(#Tags:GetTagged("ArranconesPublico") + #Tags:GetTagged("CarrilPublico") + #Tags:GetTagged("CarrilBanda") == 0, "nobody is left of the old frozen ones")
	World.run("src/client/Gente.client.luau", RS, { ["Workspace:GetServerTimeNow()"] = "MOCK.now()" }, "MOCK.gente = gente")
	local gente = MOCK.gente
	local cost, most = 0, 0
	local update = gente.update
	gente.update = function(...) local t = os.clock() update(...) t = os.clock() - t cost += t most = math.max(most, t) end
	ride("Moto", 560, 500, 0)
	-- looks somewhere for a while: does everybody there move, and what does that cost?
	local function look(name, from, to, heat)
		World.eye = CFrame.lookAt(from, to)
		cost, most = 0, 0
		for _ = 1, 60 * 2 do World.pad(0, 0, 1) step(1 / 60) end
		local came, slow = most * 1000, gente.most
		cost, most = 0, 0
		local was, still, n, jump, parts = {}, {}, 0, 0, 0
		for _, p in gente.near do
			local d = p.at - from
			if d.Magnitude < 95 and d.Unit:Dot(World.eye.LookVector) > 0.6 then
				was[p] = {}
				for i, q in p.body.list do was[p][i] = q.CFrame end
			end
		end
		local moved = {}
		for _ = 1, 60 * 6 do -- (somebody who sits may keep still for a while)
			if heat then mine.strip.heat = heat end
			World.pad(0, 0, 1) step(1 / 60)
			parts += gente.moved
			for p, list in was do
				if not moved[p] then for i, q in p.body.list do if (q.CFrame.Position - list[i].Position).Magnitude > 0.02 or q.CFrame.LookVector:Dot(list[i].LookVector) < 0.9995 then moved[p] = true break end end end
				if p.body.lift > 0.25 then jump += 1 was[p].up = true end
			end
		end
		local up, frozen = 0, {}
		for p, list in was do
			n += 1
			if list.up then up += 1 end
			if not moved[p] then table.insert(frozen, string.format("%s, %s at %.0f, %.0f, %.0f studs away", p.model.Name, tostring(p.model:GetAttribute("Papel")), p.at.X, p.at.Z, p.away or -1)) end
		end
		check(n > 0 and #frozen == 0, string.format("%s: %d people within 95 studs, %d of them frozen%s, %d jumped | %d near, %d parts a frame, %.2f ms a frame (worst %.1f, %.1f while they came)",
			name, n, #frozen, #frozen > 0 and " (" .. table.concat(frozen, ", ", 1, math.min(#frozen, 5)) .. ")" or "", up, #gente.near, parts / 360, cost / 360 * 1000, most * 1000, came))
		return up
	end
	look("the strip's crowd", Vector3.new(560, 7, 490), Vector3.new(620, 4, 520))
	local up = look("the same, somebody is over the line", Vector3.new(560, 7, 490), Vector3.new(620, 4, 520), 1)
	check(up > 10, up .. " of them jump for it")
	look("the start", Vector3.new(430, 8, 500), Vector3.new(470, 3, 470))
	look("the pits", Vector3.new(400, 9, 560), Vector3.new(340, 3, 560))
	look("the horse track", Vector3.new(320, 8, 672), Vector3.new(260, 4, 640))
	for _, w in string.split(OPT.PLACES or "-520,9,60,-520,3,20", "+") do
		local q = string.split(w, ",")
		look("the city at " .. w, Vector3.new(tonumber(q[1]), tonumber(q[2]), tonumber(q[3])), Vector3.new(tonumber(q[4]), tonumber(q[5]), tonumber(q[6])))
	end
	-- away from everybody: it costs nothing, and nobody hangs in the air
	World.eye = CFrame.new(-2600, 200, 2600)
	cost = 0
	for _ = 1, 60 do World.pad(0, 0, 1) step(1 / 60) end
	check(#gente.near == 0 and cost / 60 < 0.0006, string.format("far away: nobody moves, %.3f ms a frame", cost / 60 * 1000))
	World.eye = nil
	for _, p in Tags:GetTagged("ArranconesPizarra") do
		local l = {}
		for _, d in p:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" then table.insert(l, d.Name .. ": " .. d.Text) end end
		print("   " .. tostring(p:GetAttribute("Que")) .. ": " .. table.concat(l, " | "))
	end
	print("   the boards of the races: " .. board(0) .. " || " .. board(1) .. " | " .. board(2) .. " | " .. board(3) .. " | " .. board(4))
	-- cars of the pits: who is on the strip is not in its pit
	local ids = {}
	for _, m in Tags:GetTagged("ArranconesCoche") do table.insert(ids, tostring(m:GetAttribute("Id"))) end
	table.sort(ids)
	check(table.concat(ids, " ") == "alacran bala cafetera caprichito consentida estrella pulga", "in the pits: " .. table.concat(ids, " "))
end

if on("fast") then
	-- the fastest there is, next to the star: the parachutes, and the end of the strip
	print("== Toro with everything against the star")
	line("Toro", 3, ALL())
	local opened, theirs, top = nil, nil, 0
	local r = one(3, racer({ react = 0.03 }), function()
		top = math.max(top, chassis.AssemblyLinearVelocity.Magnitude)
		if client.chute() and client.chute().open and not opened then opened = chassis.Position.X end
		if house.car and house.car.chute and not theirs then theirs = house.far end
	end)
	report("Toro, everything", r)
	check(opened ~= nil, "my parachute opens at x = " .. tostring(opened and math.floor(opened)) .. ", " .. f(top, 0) .. " studs/s before")
	check(theirs ~= nil or not (r.result and r.result.rival == 7), "the star's opens " .. tostring(theirs and math.floor(theirs - A.LONG)) .. " studs behind the line")
	for _ = 1, 60 * 3 do World.pad(0, 0, 1) step(1 / 60) end
	check(chassis.Position.X < A.SAND, "stands at x = " .. f(chassis.Position.X, 0))
end

if on("pose") then
	-- where my camera, my vehicle, its rider, the rival and La Chispa are, to draw what one sees: POSE <moment> <what> ...
	local kind, lane = OPT.KIND or "Moto", tonumber(OPT.LANE) or 2
	local function rider(m) -- part by part through the joints that Rider moves
		local char = me.Character
		local list, at = {}, { HumanoidRootPart = char.HumanoidRootPart.CFrame }
		for _, d in char:GetDescendants() do if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then list[d.Name] = d end end
		local body = { { "Root", "HumanoidRootPart", "LowerTorso" }, { "Waist", "LowerTorso", "UpperTorso" }, { "Neck", "UpperTorso", "Head" } }
		for _, side in { "Left", "Right" } do
			for _, j in { { "Shoulder", "UpperTorso", "UpperArm" }, { "Elbow", "UpperArm", "LowerArm" }, { "Wrist", "LowerArm", "Hand" }, { "Hip", "LowerTorso", "UpperLeg" }, { "Knee", "UpperLeg", "LowerLeg" }, { "Ankle", "LowerLeg", "Foot" } } do
				table.insert(body, { side .. j[1], (string.find(j[2], "Torso") and "" or side) .. j[2], side .. j[3] })
			end
		end
		for _, j in body do
			local k = list[j[1]]
			at[j[3]] = at[j[2]] * k.C0 * k.Transform * k.C1:Inverse()
			local z = char[j[3]].Size
			print("POSE " .. m .. " rider " .. j[3] .. " " .. table.concat({ at[j[3]]:GetComponents() }, ",") .. " size " .. table.concat({ z.X, z.Y, z.Z }, ","))
		end
	end
	line(kind, lane)
	local done = {}
	one(lane, racer({}), function()
		for _, m in string.split(OPT.AT or "line,1,4", ",") do
			if not done[m] and (m == "line" and run.mode == "linea" and mine.gate().s == "listos" and mine.gate().t - World.clock < 1 or tonumber(m) and run.mode == "corre" and run.time >= tonumber(m)) then
				done[m] = true
				local c = house.car
				print("POSE " .. m .. " camera " .. table.concat({ cam.CFrame:GetComponents() }, ",") .. " fov " .. cam.FieldOfView)
				print("POSE " .. m .. " me " .. table.concat({ chassis.CFrame:GetComponents() }, ",") .. " half " .. tostring(model:GetAttribute("HalfLength")))
				rider(m)
				if c then print("POSE " .. m .. " rival " .. c.rival.car .. " " .. table.concat({ c.chassis.CFrame:GetComponents() }, ",")) end
				print("POSE " .. m .. " chispa " .. tostring(mine.strip.mood.pose) .. " lights " .. lit(lane) .. " || " .. lit(A.beside(lane)))
			end
		end
	end)
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
