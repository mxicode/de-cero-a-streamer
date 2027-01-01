-- The drag races in Roblox's own engine, on the real strip, with the complete client and the race's own server and client scripts:
-- down the way in and onto the line, the lights, the rival of the house in the lane next to it, 524 studs, slowing down, the slip,
-- El Bujías, REVANCHA. (The server alone, with many drivers, runs without the game: ../strip_server.luau.)
--   pack.py strip.luau [WHAT=ride,enter,bujias,horse,walls,people,times,fast,pose] [KIND=Moto,Toro,...] [LANE=2] [AT=line,3 for pose]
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
MOCK.functions = {
	Economia = { Invoke = function(_, _, _, n) feria += n table.insert(paid, n) return true end },
	Streaming = { Invoke = function(_, what, _, a) if what == "grabar" then clips += 1 return true end if what == "juego" then feria += a return { pagado = a, queda = 600 } end return true end },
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
swap(CLIENT, "task%.delay%(", "MOCK.delay(")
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
World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { numbers = numbers, vehicles = VEH, items = ITEM }")
local client = World.client()
World.run(SERVER, game:GetService("ServerScriptService"), {}, "MOCK.races = { enter = enter, state = function() return race end, data = data, load = load }")
World.run(CLIENT, RS, {}, "MOCK.mine = { run = run, house = house, strip = strip, screen = screen, gate = function() return gate end, black = function() return curtain ~= nil end }")
local A = require(RS.Shared.Arrancones)
local House = require(RS.Shared.Arranque.House)
local races, mine = MOCK.races, MOCK.mine
local run, screen, house = mine.run, mine.screen, mine.house
races.load(me)
task.wait(0.2)

local spent, worst = 0, 0
local cam = workspace.CurrentCamera
local plainStep = World.step
function World.step(dt) -- (World.follow steps with it too)
	plainStep(dt)
	MOCK.Run.Heartbeat:Fire(dt)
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
	local sheet = MOCK.garage.vehicles[kind]
	if parts and sheet then MOCK.garage.numbers(model, sheet, parts, kind) end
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
local function chispa()
	local f2 = workspace:FindFirstChild("ArranconesCarros")
	local out = {}
	for i = 1, 5 do
		local m = f2 and f2:FindFirstChild("Chispa" .. i)
		local p = m and m:FindFirstChildWhichIsA("BasePart")
		if p and p.LocalTransparencyModifier < 0.5 then table.insert(out, i) end
	end
	return table.concat(out, "+")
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
		end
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
	print(string.format("%-34s %s (really %s) at %s | slip %s %s %s, %s: %s %s %s %s | %s beside its lane, free at x = %s | %s%s %s | $%s | bumped into %s",
		name, n(y.t), n(r.took), r.fast and f(r.fast, 0) or "-", n(y.react), n(y.pies), n(y.mitad), tostring(c.nombre), n(c.react), n(c.pies), n(c.mitad), n(c.t), f(r.side), r.x and f(r.x, 0) or "-",
		q.gano and "won by " or "lost by ", tostring(q.carros), q.foto and "(photo)" or "", tostring(q.premio), hits()))
end
-- onto the line from a little behind it
local function line(kind, lane, parts) ride(kind, 434, A.LANES[lane], nil, parts) end
local function roll(t) return t and (t > 0.2 and 1 or 0) or run.mode == "libre" and run.cool <= 0 and 0.35 or 0 end

if on("ride") then
	local kind, lane = OPT.KIND or "Moto", tonumber(OPT.LANE) or 2
	print("== " .. kind .. " onto the line of lane " .. lane)
	line(kind, lane)
	local said, lamps, poses, wrong, places, chute = {}, {}, {}, 0, {}, false
	local r = one(lane, function(t) return roll(t), t and t > 1.6 end, function()
		local text = screen.aviso.Visible and screen.big.Text .. " / " .. screen.small.Text or "-"
		if said[#said] ~= text then table.insert(said, text) end
		local now = lit(lane)
		if lamps[#lamps] ~= now then table.insert(lamps, now) end
		local p = chispa()
		if poses[#poses] ~= p then table.insert(poses, p) end
		if run.mode == "corre" and run.time > 1 and house.far then
			local place = screen.place.Text
			if place ~= "" and place ~= (run.far >= house.far and "1° de 2" or "2° de 2") and math.abs(run.far - house.far) > 1.5 then wrong += 1 end
			if place ~= "" and places[#places] ~= place then table.insert(places, place) end
		end
	end)
	report("gas after 0.2 s, its own nitro", r)
	check(r.result and near(r.result.yo.t, r.took or 0, 0.02), "the time is the real one")
	check(r.held < 0.25, "stands still on the line (" .. f(r.held, 3) .. ")")
	check(table.concat(lamps, " | ") == " | PreStage Stage | PreStage Stage Amber1 | PreStage Stage Amber1 Amber2 | PreStage Stage Amber1 Amber2 Amber3 | PreStage Stage Green | PreStage Stage | "
		or string.find(table.concat(lamps, " | "), "PreStage Stage | PreStage Stage Amber1 | PreStage Stage Amber1 Amber2 | PreStage Stage Amber1 Amber2 Amber3 | PreStage Stage Green", 1, true) ~= nil, "the lights of my lane: " .. table.concat(lamps, " | "))
	check(table.concat(poses, " ") == "1 2 3 4 5 1" or string.find(table.concat(poses, " "), "1 2 3 4 5", 1, true) ~= nil, "La Chispa: " .. table.concat(poses, " "))
	check(wrong == 0 and #places > 0, "the bar says who is ahead: " .. table.concat(places, ", ") .. (wrong > 0 and " (wrong in " .. wrong .. " pictures)" or ""))
	local q = r.result or {}
	check(q.contra and q.contra.nombre == (OPT.WON and A.rival(#string.split(OPT.WON, "+") + 1, "Mochis").name or "La Pulga"), "against " .. tostring(q.contra and q.contra.nombre))
	if r.rival then
		local ahead = A.LONG - r.rival -- studs the rival's nose has to go when mine is at the line (below 0: it was first)
		check((ahead > 0) == (q.gano == true), string.format("what one sees is what counts: its nose %s studs from the line when mine is there, the server says %s by %s", f(ahead, 1), q.gano and "won" or "lost", tostring(q.carros)))
	end
	check((r.x or 9999) < 1118, "free again at x = " .. f(r.x or 0, 0) .. ", " .. f(r.slow or 0, 0) .. " studs/s: room for the turn")
	check(clips == 1, clips .. " clip")
	for _ = 1, 110 do World.pad(0, 0, 1) step(1 / 60) end
	check(screen.tarjeta.Visible, "the card is up: " .. screen.title.Text .. " | " .. screen.pay.Text .. " | " .. screen.again.Text .. " | " .. screen.tip.Text)
	print("   what stood on the screen: " .. table.concat(said, "  >  "))
	print("   the boards: " .. board(0) .. " || " .. board(lane) .. " || " .. board(A.beside(lane)))
	check(string.find(board(0), "ÚLTIMA CARRERA", 1, true) ~= nil and string.find(board(lane), "km/h", 1, true) ~= nil, "the boards show the result")
	print(string.format("   the races' own part of a frame: %.2f ms on average, %.1f at worst", spent / World.frames * 1000, worst * 1000))

	print("== REVANCHA")
	screen.on.again()
	local at = World.clock
	while World.clock - at < 8 and run.mode ~= "linea" do World.pad(0, 0, 0) step(1 / 60) end
	check(run.mode == "linea" and World.clock - at < 1.5, "back on the line after " .. f(World.clock - at, 1) .. " s")
	for _ = 1, 90 do World.pad(0, 0, 0) step(1 / 60) end
	check(not mine.black() and not screen.tarjeta.Visible, "the curtain is open again, the card gone")
	-- gas all the time: smoke, then the red light
	local smoke, tires = 0, 0
	local r2 = one(run.lane, function() return 1, false end, function()
		smoke = math.max(smoke, run.burn)
		if run.mode == "linea" then tires = math.max(tires, client.fx() and 1 or 0) end
	end)
	report("gas all the time", r2)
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
	local r = one(run.lane or 2, function(t) return t and (t > 0.2 and 1 or 0) or 0, t and t > 1.6 end)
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
	local r = one(3, function(t) return t and (t > 0.2 and 1 or 0) or run.mode == "libre" and run.cool <= 0 and 0.5 or mine.gate().s == "espera" and 1 or 0, t and t > 1 end, function() burnt = math.max(burnt, run.burn) end)
	report("on the horse", r)
	check(r.result and r.result.yo.t ~= nil and burnt == 0, "it runs, and burns no rubber")
end

-- how fast everything is over the strip with what the garage sells
if on("times") then
	print("== times: gas 0.2 s after green, the nitro 40 studs on")
	local items = MOCK.garage.items
	local SETS = { { "nothing bought, no nitro", {}, false }, { "nothing bought", {}, true }, { "motor 1 turbo 1 nitro 2", { Motor = 1, Turbo = 1, Nitro = 1 }, true }, { "everything", { Motor = #items.Motor.speed, Turbo = #items.Turbo.accel, Nitro = 2, NitroCasero = 1 }, true } }
	for _, kind in string.split(OPT.KIND or "Moto", "+") do
		for i, s in SETS do
			if OPT.SET and not table.find(string.split(OPT.SET, "+"), tostring(i)) then continue end
			while races.state().s ~= "libre" do step(1 / 30) end
			line(kind, 2, s[2])
			run.cool = 0
			local top, up = 0, 0
			local r = one(2, function(t) return roll(t), s[3] and run.mode == "corre" and run.far > 40 end, function()
				local _, pitch = chassis.CFrame:ToOrientation()
				top = math.max(top, chassis.Position.Y)
			end)
			report(kind .. ", " .. s[1], r)
			check(r.took ~= nil and (r.x or 0) < 1150 and r.side < 3, "over the line in its lane, slow again before the turn")
			for _ = 1, 60 * 2 do World.pad(0, 0, 1) step(1 / 60) end
			check(chassis.Position.X < 1196 and chassis.Position.Y < 8, "stands at x = " .. f(chassis.Position.X, 0))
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
	check(folder ~= nil and #folder:GetChildren() == 12, "the cars and the poses wait in ReplicatedStorage: " .. (folder and #folder:GetChildren() or 0))
	local tags = { ArranconesPublico = 60, ArranconesLuz = 28, ArranconesChispa = 1, ArranconesPizarra = 3, ArranconesBujias = 1, ArranconesCoche = 7, ArranconesSonido = 1, ArranconesCuadros = 1, ArranconesTablero = 5, ArranconesGanador = 1, CarrilLumbre = 1 }
	for tag, least in tags do local n = #Tags:GetTagged(tag) check(n >= least, tag .. ": " .. n) end
	-- on the strip's side of the city, among the people
	ride("Moto", 560, 500, 0)
	local places = {}
	for _, p in Tags:GetTagged("ArranconesPublico") do places[p] = p:IsA("BasePart") and p.CFrame or nil end
	local who = 0
	mine.strip.heat = 1
	local high, low = {}, 0
	local t = 0
	for _ = 1, 60 * 6 do
		World.pad(0, 0, 1) step(1 / 60)
		mine.strip.heat = 1
		for p, cf in mine.strip.homes do if p.Parent then local dy = p.Position.Y - cf.Position.Y high[p] = math.max(high[p] or 0, dy) low = math.min(low, dy) end end
	end
	local n, jump, top = 0, 0, 0
	for _, dy in high do n += 1 if dy > 0.2 then jump += 1 end top = math.max(top, dy) end
	check(jump > 20 and low > -0.05 and top < 3, string.format("%d parts of people near me, %d of them jump, up to %.1f studs", n, jump, top))
	for _, p in Tags:GetTagged("ArranconesPizarra") do
		local l = {}
		for _, d in p:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" then table.insert(l, d.Name .. ": " .. d.Text) end end
		print("   " .. tostring(p:GetAttribute("Que")) .. ": " .. table.concat(l, " | "))
	end
	print("   the boards of the races: " .. board(0) .. " || " .. board(1) .. " | " .. board(2) .. " | " .. board(3) .. " | " .. board(4))
	-- away again: everybody is back where they stood
	model:PivotTo(CFrame.new(-800, 30, 0))
	chassis.CFrame = CFrame.new(-800, 30, 0)
	cam.CFrame = CFrame.new(-800, 40, 0)
	for _ = 1, 30 do step(1 / 60) cam.CFrame = CFrame.new(-800, 40, 0) end
	mine.strip:far()
	local off = 0
	for p, cf in places do if p.Parent and (p.Position - cf.Position).Magnitude > 0.01 then off += 1 end end
	check(off == 0, "far away everybody stands where they stood (" .. off .. " do not)")
	check(workspace.ArranconesCarros:FindFirstChild("Chispa1") == nil, "and nothing of La Chispa is left over")
	-- cars of the pits: who is on the strip is not in its pit
	local ids = {}
	for _, m in Tags:GetTagged("ArranconesCoche") do table.insert(ids, tostring(m:GetAttribute("Id"))) end
	table.sort(ids)
	check(table.concat(ids, " ") == "alacran bala cafetera caprichito consentida estrella pulga", "in the pits: " .. table.concat(ids, " "))
end

if on("fast") then
	-- the fastest there is, next to the star: the parachutes, and the end of the strip
	print("== Toro with everything against the star")
	local items = MOCK.garage.items
	line("Toro", 3, { Motor = #items.Motor.speed, Turbo = #items.Turbo.accel, Nitro = 2, NitroCasero = 1 })
	local opened, theirs, top = nil, nil, 0
	local r = one(3, function(t) return roll(t), t and run.far > 40 end, function()
		top = math.max(top, chassis.AssemblyLinearVelocity.Magnitude)
		if client.chute() and client.chute().open and not opened then opened = chassis.Position.X end
		if house.car and house.car.chute and not theirs then theirs = house.far end
	end)
	report("Toro, everything", r)
	check(opened ~= nil, "my parachute opens at x = " .. tostring(opened and math.floor(opened)) .. ", " .. f(top, 0) .. " studs/s before")
	check(theirs ~= nil or not (r.result and r.result.rival == 7), "the star's opens " .. tostring(theirs and math.floor(theirs - A.LONG)) .. " studs behind the line")
	for _ = 1, 60 * 3 do World.pad(0, 0, 1) step(1 / 60) end
	check(chassis.Position.X < 1160, "stands at x = " .. f(chassis.Position.X, 0))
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
	one(lane, function(t) return roll(t), t and t > 1.6 end, function()
		for _, m in string.split(OPT.AT or "line,1,4", ",") do
			if not done[m] and (m == "line" and run.mode == "linea" and mine.gate().s == "listos" and mine.gate().t - World.clock < 1 or tonumber(m) and run.mode == "corre" and run.time >= tonumber(m)) then
				done[m] = true
				local c = house.car
				print("POSE " .. m .. " camera " .. table.concat({ cam.CFrame:GetComponents() }, ",") .. " fov " .. cam.FieldOfView)
				print("POSE " .. m .. " me " .. table.concat({ chassis.CFrame:GetComponents() }, ",") .. " half " .. tostring(model:GetAttribute("HalfLength")))
				rider(m)
				if c then print("POSE " .. m .. " rival " .. c.rival.car .. " " .. table.concat({ c.chassis.CFrame:GetComponents() }, ",")) end
				print("POSE " .. m .. " chispa " .. chispa() .. " lights " .. lit(lane) .. " || " .. lit(A.beside(lane)))
			end
		end
	end)
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
