-- The horse races in Roblox's own engine, on the real track, with the real gate, the real horse, the complete client and the
-- race's own server and client scripts: into the gate, the bell, 200 varas, slowing down, the horse of the house next to one,
-- Don Nacho, REVANCHA, the walk back. (The server alone, with many riders, runs without the game: ../race_server.luau.)
--   pack.py races.luau [WHAT=ride,times,spurs,nacho,wheels,walls,pose] [KIND=1..5 for times] [AT=stall,0.3,3 or corral1,corral15 for pose]
local WHAT = string.split(OPT.WHAT or "ride,nacho,wheels,walls", ",")
local function on(name) return table.find(WHAT, name) ~= nil end
local me, MOCK = World.me, World.mock
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) else print("   ok  " .. text) end return ok end
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local function near(a, b, by) return type(a) == "number" and math.abs(a - b) <= by end
me.Parent = MOCK.Players
if OPT.FROM then me:SetAttribute("Origin", OPT.FROM) end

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
MOCK.carril = remote
local paid, clips, feria = {}, 0, 0
MOCK.functions = {
	Economia = { Invoke = function(_, _, _, n) feria += n table.insert(paid, n) return true end },
	Streaming = { Invoke = function(_, what, _, a) if what == "grabar" then clips += 1 return true end if what == "juego" then feria += a return { pagado = a, queda = 600 } end return true end },
	Caballos = { Invoke = function(_, p, at) return MOCK.server.give(p, at) end },
}
-- the boards of the week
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
local SERVER, CLIENT = "src/server/Carril.server.luau", "src/client/Carril.client.luau"
for _, path in { SERVER, CLIENT } do swap(path, "workspace:GetServerTimeNow%(%)", "MOCK.now()") end
swap(CLIENT, "task%.delay%(", "MOCK.delay(")
swap(SERVER, 'Instance%.new%("RemoteEvent"%)\nremote%.Name = "CarrilRemote"\nremote%.Parent = ReplicatedStorage', "MOCK.carril")
swap(SERVER, "ServerStorage:FindFirstChild%(name%)", "MOCK.functions[name]")
swap(SERVER, 'told:SetAttribute%("Estado", text%)', 'told:SetAttribute("Estado", text) MOCK.delay(0, function() if MOCK.readState then MOCK.readState() end end)')
swap(CLIENT, 'ReplicatedStorage:WaitForChild%("CarrilRemote", 60%)', "MOCK.carril")
swap(CLIENT, 'told:GetAttributeChangedSignal%("Estado"%):Connect%(read%)', "MOCK.readState = read")

World.server()
if on("times") then World.run("src/place/ServerScriptService/SpeedingVibesGarage.server.luau", game:GetService("ServerScriptService"), {}, "MOCK.garage = { numbers = numbers, vehicles = VEH, items = ITEM }") end
local client = World.client()
World.run(SERVER, game:GetService("ServerScriptService"), {}, "MOCK.races = { enter = enter, state = function() return race end, data = data }")
World.run(CLIENT, RS, {}, "MOCK.mine = { race = race, grounds = grounds, screen = screen, house = function() return house end, gate = function() return gate end, black = function() return curtain ~= nil end }")
local Carril = require(RS.Shared.Carril)
local races, mine = MOCK.races, MOCK.mine
local race, screen = mine.race, mine.screen

local spent, worst = 0, 0
local cam = workspace.CurrentCamera
local function step(dt)
	World.step(dt)
	MOCK.Run.Heartbeat:Fire(dt)
	local due = {}
	for i = #later, 1, -1 do if later[i].at <= World.clock then table.insert(due, 1, table.remove(later, i)) end end
	for _, q in due do q.fn(table.unpack(q.a, 1, q.a.n)) end
end
-- how long the races' own part of a frame takes
do
	local list = MOCK.Run.PreSimulation.list
	local own = list[#list]
	list[#list] = function(dt) local t = os.clock() own(dt) local x = os.clock() - t spent += x worst = math.max(worst, x) end
end
local model, chassis
local function ride(x, z, yaw, parts)
	if model then World.release() World.bodies[model] = nil model:Destroy() for _ = 1, 30 do step(1 / 60) end end
	model = World.make("Caballo", x, z, yaw or math.pi / 2)
	chassis = model.Chassis
	if parts then MOCK.garage.numbers(model, MOCK.garage.vehicles.Moto, parts, "Caballo") end
	assert(World.sit(model), "does not sit")
	step(1 / 60)
end
-- keeps to the middle of a lane, looking west
local function steer(z)
	local cf = chassis.CFrame
	local way = Vector3.new(-1, 0, math.clamp((z - cf.Z) * 0.06, -0.5, 0.5))
	return math.clamp(math.atan2(way:Dot(cf.RightVector), way:Dot(cf.LookVector)) * 2.5, -1, 1)
end
-- what stands where the picture is taken from
local function doors()
	local out = {}
	for _, m in game:GetService("CollectionService"):GetTagged("CarrilPuerta") do
		local lane, side = m:GetAttribute("Cajon"), m:GetAttribute("Lado")
		local p = m.PrimaryPart
		out[lane .. (side == 0 and "atras" or side < 0 and "izq" or "der")] = p and p.CanCollide
	end
	return out
end

-- one race from behind the gate. how(t, race) -> gas, nitro
local function one(lane, how, each)
	local r = { held = 0, x = nil, far = 0, side = 0 }
	local opened, before, got = nil, nil, #results
	local t = 0
	while t < 75 do
		local gas, nitro, brake = how(race.mode == "corre" and race.time or nil, race)
		World.pad(steer(Carril.LANES[lane]), gas, brake or 0, nitro and { "ButtonX" } or nil)
		local nose = chassis.Position.X - Carril.NOSE
		local was = race.mode
		step(1 / 60)
		t += 1 / 60
		local now = chassis.Position.X - Carril.NOSE
		if race.mode == "cajon" and was == "cajon" then r.held = math.max(r.held, (chassis.Position - Race_stall(lane)).Magnitude) end
		if was == "cajon" and race.mode == "corre" then opened = World.clock - 1 / 60 r.speed0 = chassis.AssemblyLinearVelocity.Magnitude end
		if opened and not r.took and now <= Carril.FINISH then r.took = World.clock - opened - 1 / 60 * (Carril.FINISH - now) / (nose - now) r.fast = chassis.AssemblyLinearVelocity.Magnitude r.side = math.abs(chassis.Position.Z - Carril.LANES[lane]) end
		if each then each(t, race) end
		if r.took and race.mode == "libre" and #results > got and not r.x then r.x = chassis.Position.X end
		if r.x then break end
	end
	r.result = results[got + 1]
	r.t = t
	return r
end
function Race_stall(lane) local x, y, z = Carril.stall(lane) return Vector3.new(x, y, z) end
local function hits()
	local b = World.bodies[model]
	local out = {}
	for name, n in b and b.hits or {} do if name ~= "Terrain" then table.insert(out, name .. " " .. n) end end
	table.sort(out)
	if b then b.hits = {} end
	return #out > 0 and table.concat(out, ", ") or "nothing"
end
local function report(name, r)
	local q = r.result or {}
	print(string.format("%-26s time %s (really %s) at %s km/h, %s beside its lane, free again at x = %s | %s%s %s | $%s | bumped into %s",
		name, q.tiempo and f(q.tiempo, 3) or "-", r.took and f(r.took, 3) or "-", r.fast and f(r.fast, 0) or "-", f(r.side), r.x and f(r.x, 0) or "-", q.gano and "won by " or "lost by ", tostring(q.cuerpos), tostring(q.contra), tostring(q.premio), hits()))
end

if on("ride") then
	print("== rides into stall 3 from behind")
	local D = doors()
	check(D["3atras"] ~= nil, "the doors are there")
	ride(850, 663)
	for _ = 1, 6 do step(1 / 60) end
	-- the camera in the stall, to draw what one sees
	local said, places, wrong = {}, {}, 0
	local seen
	local r = one(3, function(t) return t and (t > 0.25 and 1 or 0) or race.mode == "libre" and race.cool <= 0 and not results[1] and 0.5 or 0, t and t > 0.25 end, function(t)
		local text = screen.aviso.Visible and screen.big.Text .. " / " .. screen.small.Text or "-"
		if said[#said] ~= text then table.insert(said, text) end
		if race.mode == "cajon" and mine.gate().s == "listos" and not seen then
			seen = true
			local c = cam.CFrame
			local d = doors()
			print("   camera in the stall: " .. table.concat({ c:GetComponents() }, ","))
			print("   fov", cam.FieldOfView)
			check(d["3atras"] and d["3izq"] and d["3der"], "all three doors around the horse are closed")
			local h = mine.house()
			check(h ~= nil and h.horse ~= nil and h.lane == 4 and near(h.x, Carril.stall(4), 0.01), "the horse of the house stands in stall 4")
			local lit = {}
			for _, l in game:GetService("CollectionService"):GetTagged("CarrilLuz") do lit[l:GetAttribute("Cajon")] = l.Color:ToHex() end
			print("   lights " .. table.concat(lit, " "))
		end
		if race.mode == "corre" and race.time > 0.2 and seen == true then
			seen = 1
			local d = doors()
			check(not d["3izq"] and not d["3der"] and not d["5izq"], "after 0.2 s the front doors don't stop anybody")
		end
		-- who is ahead says the bar too
		if race.mode == "corre" and race.time > 2 and race.time < 13 then
			local h, place = mine.house(), screen.place.Text
			local far = Carril.START - (h.x - Carril.NOSE)
			if place ~= (race.far >= far and "1° de 2" or "2° de 2") and math.abs(race.far - far) > 1.5 then wrong += 1 end
			if places[#places] ~= place then table.insert(places, place) end
		end
	end)
	report("no upgrades, spurs held", r)
	check(r.result and r.result.tiempo and near(r.result.tiempo, r.took or 0, 0.02), "the time is the real one")
	check(wrong == 0 and #places > 0, "the bar says who is ahead: " .. table.concat(places, ", ") .. (wrong > 0 and " (wrong in " .. wrong .. " pictures)" or ""))
	check(r.held < 0.25, "stands still in the stall (" .. f(r.held, 3) .. ")")
	check(r.result and r.result.gano and r.result.contra == "La Chancla" and feria == 100 and clips == 1, "beats La Chancla, $100, one clip")
	check((r.x or 0) > Carril.WEST + 20, "slow again with " .. f((r.x or 0) - Carril.WEST, 0) .. " studs of dirt left")
	for _ = 1, 110 do step(1 / 60) end
	check(screen.tarjeta.Visible, "the card is up: " .. screen.title.Text .. " | " .. screen.body.times.Text .. " | " .. screen.pay.Text .. " | " .. screen.again.Text .. " | " .. screen.tip.Text)
	print("   what stood on the screen: " .. table.concat(said, "  >  "))
	local h = mine.house()
	check(h ~= nil and (h.gone or h.x and h.x < Carril.FINISH), "La Chancla trots off at x = " .. tostring(h and h.x and math.floor(h.x)))

	print("== REVANCHA")
	local n = #heard
	screen.again:FindFirstChild("x") -- (a button can't be pressed in here: the same that it does)
	screen.on.again()
	local at = World.clock
	while World.clock - at < 8 and race.mode ~= "cajon" do World.pad(0, 0, 0) step(1 / 60) end
	check(race.mode == "cajon" and World.clock - at < 1.5, "back in the gate after " .. f(World.clock - at, 1) .. " s")
	for _ = 1, 90 do World.pad(0, 0, 0) step(1 / 60) end
	check(not mine.black(), "the curtain is open again")
	check(not screen.tarjeta.Visible, "the card is gone")
	local lane = race.lane
	local r2 = one(lane, function(t) return t and (t > 0.25 and 1 or 0) or 0, false end)
	report("no upgrades, no spurs", r2)
	check(r2.result and r2.result.contra == "El Churro", "against El Churro")
	print(string.format("   the races' own part of a frame: %.2f ms on average, %.1f at worst", spent / World.frames * 1000, worst * 1000))
end

-- how fast one is over the 200 varas with what the garage sells, next to the horses of the house: gas a quarter of a second after
-- the bell, and the spurs never, at once, or later
if on("times") then
	print("== times")
	local most = MOCK.garage.items
	local KINDS = {
		{ "nothing bought", {} }, { "spurs 2", { Nitro = 1 } }, { "spurs 3", { Nitro = 2 } }, { "half the garage", { Motor = 1, Turbo = 1, Nitro = 1 } },
		{ "everything", { Motor = #most.Motor.speed, Turbo = #most.Turbo.accel, Nitro = 2, NitroCasero = 1 } },
	}
	local WHEN = { { "no spurs", 99 }, { "at once", 0.25 }, { "after 3 s", 3 }, { "after 6 s", 6 } }
	for i, k in KINDS do
		if OPT.KIND and tonumber(OPT.KIND) ~= i then continue end
		for _, w in WHEN do
			ride(850, 663, nil, k[2])
			local r = one(3, function(t) return t and (t > 0.25 and 1 or 0) or race.mode == "libre" and race.cool <= 0 and 0.5 or 0, t and t > w[2] end)
			report(k[1] .. ", " .. w[1], r)
			for _ = 1, 60 * 5 do World.pad(0, 0, 0) step(1 / 60) end
		end
	end
end

if on("nacho") then
	print("== on foot, to Don Nacho")
	if model then World.release() World.stand(me) World.bodies[model] = nil model:Destroy() model = nil end
	me.Character:PivotTo(CFrame.new(Carril.NACHO[1], 4, Carril.NACHO[2] + 6))
	for _ = 1, 60 * 6 do step(1 / 60) end
	check(races.state().s == "libre", "the gate is free")
	local prompts = 0
	for _, p in game:GetService("CollectionService"):GetTagged("CarrilNacho") do
		local q = p:FindFirstChild("PromptCarril")
		if q then prompts += 1 print("   " .. p:GetFullName() .. ": " .. q.ActionText .. " / " .. q.ObjectText .. " at " .. tostring(p.Position)) end
	end
	check(prompts == 1, "one prompt on Don Nacho")
	MOCK.spawned = nil
	races.enter(me)
	check(MOCK.spawned ~= nil, "the horse is handed out")
	for _ = 1, 12 do step(1 / 60) end
	check(mine.black(), "behind the curtain")
	task.wait(0.4) -- (the server puts the rider on it)
	model, chassis = MOCK.spawned, MOCK.spawned.Chassis
	World.track(model)
	check(me.Character:FindFirstChildOfClass("Humanoid").SeatPart == model.Seat, "sits on it")
	local at = World.clock
	while World.clock - at < 8 and race.mode ~= "cajon" do World.pad(0, 0, 0) step(1 / 60) end
	check(race.mode == "cajon", "taken into stall " .. tostring(race.lane) .. " after " .. f(World.clock - at, 1) .. " s")
	for _ = 1, 90 do World.pad(0, 0, 0) step(1 / 60) end
	check(not mine.black(), "the curtain opens")
	local r = one(race.lane or 3, function(t) return t and (t > 0.25 and 1 or 0) or 0, t and t > 0.25 end)
	report("from Don Nacho", r)
	check(r.result and r.result.tiempo ~= nil, "and runs")
end

if on("spurs") then
	-- gas before the bell
	print("== a false start")
	ride(850, 663)
	local r = one(3, function() return 1, true end)
	report("gas all the time", r)
	check(r.result and r.result.falso == true, "counts as one")
end

if on("wheels") then
	print("== a motorcycle at the gate")
	if model then World.release() World.bodies[model] = nil model:Destroy() model = nil end
	for _ = 1, 60 * 8 do step(1 / 60) end
	local moto = World.make("Moto", 850, 663, math.pi / 2)
	model, chassis = moto, moto.Chassis
	World.sit(moto)
	local low = 1e9
	for _ = 1, 60 * 4 do
		World.pad(steer(662), 0.6, 0)
		step(1 / 60)
		low = math.min(low, chassis.Position.X)
	end
	check(race.mode == "libre" and low > Carril.START - 2, "the doors stop it at x = " .. f(low, 1) .. ": " .. screen.big.Text .. " / " .. screen.small.Text)
	print("   bumped into " .. hits())
	local back = chassis.Position.X
	for _ = 1, 60 * 3 do World.pad(0, 0, 1) step(1 / 60) end
	check(chassis.Position.X > back + 8, "and it can back out again: x = " .. f(chassis.Position.X, 1))
end

if on("walls") then
	-- nothing in the way: a horse runs down every lane, and around the whole place
	print("== every lane, nothing in the way")
	local box = Vector3.new(3, 5, 7.8)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local skip = { workspace:FindFirstChild("CarrilCaballos"), me.Character }
	for m in World.bodies do table.insert(skip, m) end
	params.FilterDescendantsInstances = skip
	for lane, z in Carril.LANES do
		local hit = workspace:Blockcast(CFrame.lookAlong(Vector3.new(Carril.START - 6, 3.9, z), Vector3.new(-1, 0, 0)), box, Vector3.new(Carril.WEST + 8 - Carril.START + 6, 0, 0), params)
		check(hit == nil, "lane " .. lane .. (hit and ": " .. hit.Instance:GetFullName() .. " at " .. tostring(hit.Position) or ""))
	end
end

if on("pose") then
	-- where every piece of the two horses is at some moments of a race, to draw it: POSE <name> <json>
	local Http = game:GetService("HttpService")
	local moments = string.split(OPT.AT or "stall,2.5,8", ",")
	local function joints(out, m, kind) -- (nothing steps the joints in here: a piece is where its chain of joints puts it)
		local at = { [m.Chassis] = m.Chassis.CFrame }
		local list = {}
		for _, j in m:GetDescendants() do if (j:IsA("Motor6D") or j:IsA("Weld") or j:IsA("WeldConstraint")) and j.Part0 and j.Part1 then table.insert(list, j) end end
		for _ = 1, 8 do
			for _, j in list do
				if j:IsA("WeldConstraint") then
					if at[j.Part0] and not at[j.Part1] then at[j.Part1] = at[j.Part0] * j.Part0.CFrame:ToObjectSpace(j.Part1.CFrame) elseif at[j.Part1] and not at[j.Part0] then at[j.Part0] = at[j.Part1] * j.Part1.CFrame:ToObjectSpace(j.Part0.CFrame) end
				elseif at[j.Part0] and not at[j.Part1] then
					at[j.Part1] = at[j.Part0] * j.C0 * (j:IsA("Motor6D") and j.Transform or CFrame.identity) * j.C1:Inverse()
				end
			end
		end
		for p, cf in at do if p.Transparency < 1 then table.insert(out, { kind = kind, name = p.Name, cf = { cf:GetComponents() }, color = p.Color:ToHex(), within = p.Parent.Name }) end end
	end
	local function write(name, out)
		print("POSE " .. name .. " " .. Http:JSONEncode({ camera = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, parts = out }))
	end
	-- whoever sits on it, part by part through the joints that Rider moves
	local BODY = { { "Root", "HumanoidRootPart", "LowerTorso" }, { "Waist", "LowerTorso", "UpperTorso" }, { "Neck", "UpperTorso", "Head" } }
	for _, side in { "Left", "Right" } do
		for _, j in { { "Shoulder", "UpperTorso", "UpperArm" }, { "Elbow", "UpperArm", "LowerArm" }, { "Wrist", "LowerArm", "Hand" }, { "Hip", "LowerTorso", "UpperLeg" }, { "Knee", "UpperLeg", "LowerLeg" }, { "Ankle", "LowerLeg", "Foot" } } do
			table.insert(BODY, { side .. j[1], (string.find(j[2], "Torso") and "" or side) .. j[2], side .. j[3] })
		end
	end
	local function rider(out)
		local char = me.Character
		local list, at = {}, { HumanoidRootPart = char.HumanoidRootPart.CFrame }
		for _, d in char:GetDescendants() do if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then list[d.Name] = d end end
		for _, j in BODY do
			local k = list[j[1]]
			at[j[3]] = at[j[2]] * k.C0 * k.Transform * k.C1:Inverse()
			local s = char[j[3]].Size
			table.insert(out, { kind = "rider", name = j[3], cf = { at[j[3]]:GetComponents() }, color = "ffffff", size = { s.X, s.Y, s.Z } })
		end
	end
	local function everything()
		local out = {}
		joints(out, model, "own")
		rider(out)
		local h = mine.house()
		if h and h.horse then joints(out, h.horse.model, "rival") end
		for _, m in game:GetService("CollectionService"):GetTagged("CarrilPuerta") do
			for _, p in m:GetChildren() do if p:IsA("BasePart") then table.insert(out, { kind = "door", name = p.Name, cf = { p.CFrame:GetComponents() }, color = p.Color:ToHex(), lane = m:GetAttribute("Cajon"), side = m:GetAttribute("Lado") }) end end
		end
		return out
	end
	local done = {}
	-- corral<seconds>: the next rival in the paddock, seen from the fence
	for _, m in moments do
		local after = tonumber(string.match(m, "^corral([%d%.]+)$"))
		if after then
			if not done.corral then ride(144, 484) done.corral = 0 end
			while done.corral < after do step(1 / 60) done.corral += 1 / 60 end
			local walker = mine.grounds.walker
			if check(walker ~= nil, "nobody walks in the paddock") then
				local out = {}
				joints(out, walker.model, "rival")
				write(m, out)
			end
		end
	end
	if done.corral then print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS") return end
	ride(850, 663)
	one(3, function(t) return t and (t > 0.25 and 1 or 0) or race.mode == "libre" and race.cool <= 0 and 0.5 or 0, t and t > 0.25 end, function()
		for _, m in moments do
			if not done[m] and (m == "stall" and race.mode == "cajon" and mine.gate().s == "listos" or tonumber(m) and race.mode == "corre" and race.time >= tonumber(m)) then
				done[m] = true
				write(m, everything())
			end
		end
	end)
end

print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
