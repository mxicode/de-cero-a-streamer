-- The plaza of Los Mochis (map edit 022) inside Roblox: motors stay out, feet and hooves come in, and what one can do there works.
--   pack.py plaza.luau WHAT=walls [CARS=Toro,Moto] [SIDE=norte,poniente,malecon,playa]   straight at it at full speed and at an angle
--   pack.py plaza.luau WHAT=horse      a horse goes everywhere, but not into the church nor up to the banda; its rider neither
--   pack.py plaza.luau WHAT=guard      what stands inside all the same is put on the street; MOTO, the free Raptor and the rentals
--   pack.py plaza.luau WHAT=walk       on foot to everything one can do there, and nobody walks into a wall they can't see
--   pack.py plaza.luau WHAT=do         piggy banks, candle, coin, podium
--   pack.py plaza.luau WHAT=phone      what every phone draws by itself (src/client/Plaza), and how long it takes
-- Needs the map with the plaza. The scripts are those of the repo ("src/server/Plaza.server.luau" and the others: pack.py)
assert(World.PLAZA, "this map has no plaza")
local Plaza = require(RS.Shared.Plaza)
local SSS = game:GetService("ServerScriptService")
local C = game:GetService("CollectionService")
local WHAT = OPT.WHAT or "walls"
local bad = 0
local function check(good, text, ...) if not good then bad += 1 print("!!! " .. string.format(text, ...)) end return good end
local function V(x, y, z) return Vector3.new(x, y, z) end

-- the servers
MOCK.told = {}
MOCK.mission = { FireClient = function(_, p, kind, text) table.insert(MOCK.told, tostring(text)) end }
MOCK.plaza = { OnClientEvent = World.Signal(), told = {} }
function MOCK.plaza:FireClient(p, what, d) table.insert(self.told, what) self.OnClientEvent:Fire(what, d) end
function MOCK.plaza:FireAllClients(what, d) table.insert(self.told, what) self.OnClientEvent:Fire(what, d) end
MOCK.calls = {}
MOCK.estado = Instance.new("Configuration")
MOCK.estado.Name = "PlazaEstado"
function MOCK.Players:CreateHumanoidModelFromUserIdAsync(id) return Players:CreateHumanoidModelFromUserIdAsync(id) end
local function servers()
	World.run("src/place/ServerScriptService/ColisionVehiculos.server.luau", SSS)
	World.groups = true
	World.run("src/server/Plaza.server.luau", SSS, {
		["local f = ServerStorage:FindFirstChild(name)"] = "local f = MOCK.calls[name]",
		['local e = ReplicatedStorage:FindFirstChild("MissionEvent")'] = "local e = MOCK.mission",
		['ReplicatedStorage:WaitForChild("PlazaRemote", 60)'] = "MOCK.plaza",
		['ReplicatedStorage:WaitForChild("PlazaEstado", 60)'] = "MOCK.estado",
	}, "MOCK.P = { out = out, home = home, stands = stands, figure = figure, podium = podium, big = BIG }")
end
local function put(model, x, y, z, yaw)
	model.Chassis.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	model.Chassis.AssemblyLinearVelocity, model.Chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end
local function gone(model)
	World.pad(0, 0, 0)
	World.stand(me)
	for _ = 1, 20 do World.step(1 / 60) end
	World.bodies[model] = nil
	model:Destroy()
	for _ = 1, 10 do World.step(1 / 60) end
end
-- what is in this box? (The real shapes: GetPartBoundsInBox would only look at the box around a bench or a tree)
local probe = Instance.new("Part")
probe.Anchored, probe.CanCollide, probe.CanTouch, probe.Transparency = true, true, false, 1
local function within(cf, size, skip, group)
	probe.Size, probe.CFrame, probe.Parent = size, cf, workspace
	local look = OverlapParams.new()
	look.FilterDescendantsInstances = skip
	look.RespectCanCollide = true
	look.CollisionGroup = group or "Default"
	local found
	for _, p in workspace:GetPartsInPart(probe, look) do if not p:IsA("Terrain") then found = p:GetFullName() break end end
	probe.Parent = nil
	return found
end
-- what a model touches (its body, a hand's width smaller)
local function inThings(model, more)
	local box = model:FindFirstChild("CuerpoColision") or model.Chassis
	return within(box.CFrame, box.Size - V(0.4, 0.4, 0.4), { model, me.Character, more }, model:GetAttribute("VehicleKey") == "Caballo" and "Caballos" or "Vehiculos")
end

---------------------------------------------------------------------
if WHAT == "walls" then
	servers()
	local client = World.client()
	-- where it hits the line, from where it comes, and which way
	local SIDES = {
		norte = { at = { 552, 580, 610, 640, 651, 661, 670, 680, 700, 730, 760, 785, 798 }, run = function(v) return v, -34, 0, 1 end },       -- from the boulevard
		poniente = { at = { 54, 75, 100, 130, 160, 172, 185, 215, 245, 280, 315, 345 }, run = function(v) return 488, v, 1, 0 end },           -- from Av. G. Leyva
		malecon = { at = { 805, 815, 824, 834, 844 }, run = function(v) return v, 50, 0, 1 end },                                              -- from the parking
		playa = { at = { 80, 110, 150, 162, 172, 182, 200, 250, 300, 345 }, run = function(v) return 900, v, -1, 0 end },                      -- from the beach
	}
	for _, kind in string.split(OPT.CARS or "Toro", ",") do
		local model = World.make(kind, 400, 24, -math.pi / 2)
		World.sit(model)
		for _ = 1, 60 do World.step(1 / 60) end
		local chassis, car = model.Chassis, client.car()
		if not check(car ~= nil, "%s: nobody drives it", kind) then gone(model) continue end
		local ride = chassis.Position.Y - World.floor(chassis.Position.X, chassis.Position.Z)
		local top = (model:GetAttribute("MaxSpeed") or 48) * 1.3 -- (with its nitro)
		local long = model.CuerpoColision.Size.Z / 2
		local n, deepest, where, wall, high, others = 0, -99, "", 0, 0, {}
		for _, name in string.split(OPT.SIDE or "norte,poniente,malecon,playa", ",") do
			local side = SIDES[name]
			for _, v in side.at do
				for _, lean in { 0, 0.6, -0.6 } do
					local x, z, dx, dz = side.run(v)
					-- at an angle: from further to the side, so that it comes to the same place
					local away = name == "malecon" and 20 or 78
					if lean ~= 0 then x, z = x - dz * math.tan(lean) * away, z - dx * math.tan(lean) * away end
					local way = V(dx + dz * math.sin(lean), 0, dz + dx * math.sin(lean)).Unit
					local ground, hit = World.floor(x, z, 30)
					if not hit or hit.Material == Enum.Material.Water or ground < -1 or Plaza.inside(x, z, 6) then continue end
					World.pad(0, 0, 0)
					chassis.CFrame = CFrame.lookAt(V(x, ground + ride + 0.1, z), V(x, ground + ride + 0.1, z) + way)
					chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = way * top, Vector3.zero
					for _, w in car.sim.wheels do w.omega = top / w.radius end
					World.bodies[model].hits = {}
					n += 1
					for _ = 1, 100 do
						World.pad(0, 1, 0)
						World.step(1 / 60)
						local p = chassis.Position
						-- how far its middle is beyond the line (the nose stops at it)
						for _, b in Plaza.QUIET do
							local deep = math.min(p.X - b[1], b[2] - p.X, p.Z - b[3], b[4] - p.Z)
							if deep > deepest then deepest, where = deep, string.format("%s %d at %.0f, %.0f, %.0f", name, v, p.X, p.Y, p.Z) end
						end
						high = math.max(high, p.Y)
					end
					for what, k in World.bodies[model].hits do
						if what == "SoloMotor" or what == "ball:SoloMotor" then wall += 1 else others[what] = (others[what] or 0) + 1 end
					end
				end
				task.wait()
			end
		end
		local t = {}
		for k, c in others do table.insert(t, k .. " " .. c) end
		print(string.format("%-14s %3d times at it, at up to %3.0f: %3d ended at the wall; its middle at most %.1f beyond the line (half its length: %.1f; %s); never higher than %.1f; also touched: %s", kind, n, top, wall, deepest, long, where, high, table.concat(t, ", ")))
		check(deepest < -0.5, "%s got in: %s", kind, where)
		gone(model)
	end
	-- who drives past doesn't notice anything: the lane next to the plaza on both streets
	local model = World.make("Toro", 560, 37, -math.pi / 2)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	for name, pts in { ["the boulevard"] = { { 560, 37 }, { 780, 37 } }, ["Av. G. Leyva"] = { { 531, 60 }, { 531, 330 } } } do
		local d = V(pts[2][1] - pts[1][1], 0, pts[2][2] - pts[1][2]).Unit
		model.Chassis.CFrame = CFrame.lookAt(V(pts[1][1], model.Chassis.Position.Y, pts[1][2]), V(pts[1][1], model.Chassis.Position.Y, pts[1][2]) + d)
		model.Chassis.AssemblyLinearVelocity = d * 60
		World.bodies[model].hits = {}
		local how, _, off = World.follow(client, { speed = 110, corner = 60, pts = pts }, 1 / 60, nil, 12)
		local hit = next(World.bodies[model].hits)
		check(how == "ok" and not hit and off < 1.5, "along %s: %s, %.1f off the line, touched %s", name, how, off, tostring(hit))
	end
	print("past it on both streets: nothing in the way")
	gone(model)

---------------------------------------------------------------------
elseif WHAT == "horse" then
	servers()
	local client = World.client()
	local K, F, T, CH = Plaza.KIOSKO, Plaza.FOUNTAIN, Plaza.TREE, Plaza.CHURCH
	local function ring(c, r, a0, a1) local t = {} for i = 0, 10 do local a = a0 + (a1 - a0) * i / 10 table.insert(t, { c.x + r * math.cos(a), c.z + r * math.sin(a) }) end return t end
	local function chain(...) local t = {} for _, l in { ... } do for _, p in l do table.insert(t, p) end end return t end
	local pi = math.pi
	local WAYS = {
		["in from the boulevard, past the kiosko, to the church"] = { stop = false, pts = chain({ { 670, 20 }, { 670, 60 }, { 670, 128 } }, ring(K, 28, -pi / 2 + 0.25, -0.1), ring(K, 28, 0.1, pi / 2 - 0.25), { { 670, 212 }, { 670, 232 }, { 670, 244 } }) },
		["across from the street to the malecon"] = { pts = chain({ { 530, 172 }, { 552, 172 }, { 569, 170 } }, ring(T, 23, pi + 0.1, 2 * pi - 0.1), { { 625, 172 } }, ring(K, 28, pi - 0.1, 0.1), { { 712, 172 } }, ring(F, 20, pi - 0.1, 0.15), { { 790, 172 }, { 830, 172 }, { 868, 172 } }) },
		["along the malecon"] = { pts = { { 841, 62 }, { 841, 90 }, { 841, 240 }, { 841, 330 } } },
		["around the church"] = { pts = { { 790, 172 }, { 800, 200 }, { 800, 330 } } },
	}
	local model = World.make("Caballo", 670, 20, pi)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	local chassis = model.Chassis
	check(World.bodies[model].group == "Caballos", "the horse has the group %s", tostring(World.bodies[model].group))
	local function at(p, q, speed)
		local ground = World.floor(p[1], p[2], 30)
		local d = V(q[1] - p[1], 0, q[2] - p[2]).Unit
		World.pad(0, 0, 0)
		chassis.CFrame = CFrame.lookAt(V(p[1], ground + 1.8, p[2]), V(p[1], ground + 1.8, p[2]) + d)
		chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = d * (speed or 0), Vector3.zero
		World.bodies[model].hits = {}
	end
	for name, w in WAYS do
		at(w.pts[1], w.pts[2], 10)
		local low = 1
		local how, t, off = World.follow(client, { speed = 24, corner = 15, pts = w.pts }, 1 / 60, function() low = math.min(low, chassis.CFrame.UpVector.Y) end, 60)
		local hits = {}
		for k, c in World.bodies[model].hits do table.insert(hits, k .. " " .. c) end
		local p = chassis.Position
		print(string.format("on the horse %s: %s in %.0f s, %.1f off the line at most, leans to %.2f, ends at %.0f, %.1f, %.0f; touched: %s", name, how, t, off, low, p.X, p.Y, p.Z, table.concat(hits, ", ")))
		check(how == "ok" and off < 6 and #hits == 0, "the horse does not come %s", name)
		task.wait()
	end
	-- at a gallop at the door of the church and at the stairs of the kiosko: there it ends
	for name, w in { ["the church"] = { { 670, 225 }, { 670, 300 }, CH.z + 1.5 }, ["the kiosko"] = { { 670, 120 }, { 670, 172 }, 161 } } do
		at(w[1], w[2], 45)
		local far = 0
		for _ = 1, 150 do
			World.pad(0, 1, 0)
			World.step(1 / 60)
			far = math.max(far, chassis.Position.Z)
		end
		print(string.format("at a gallop at %s: its middle gets to z %.1f (the wall: %.1f)", name, far, w[3]))
		check(far < w[3] and far > w[3] - 12, "the horse at %s gets to z %.1f", name, far)
	end
	gone(model)

---------------------------------------------------------------------
elseif WHAT == "guard" then
	servers()
	World.server()
	local home = MOCK.P.home
	local function street(model, what)
		local p = model.Chassis.Position
		local under = RaycastParams.new()
		under.RespectCanCollide, under.FilterDescendantsInstances = true, { model, me.Character }
		local r = workspace:Raycast(p + V(0, 3, 0), V(0, -20, 0), under)
		local ground = r and r.Position.Y or -99
		check(not Plaza.inside(p.X, p.Z, 0), "%s: still inside at %.0f, %.0f", what, p.X, p.Z)
		check(r and p.Y - ground < 5 and p.Y > ground, "%s: %.1f over the ground at %.0f, %.0f", what, p.Y - ground, p.X, p.Z)
		check(r and (r.Material == Enum.Material.Asphalt or ground < 0.5), "%s: on %s at %.0f, %.0f", what, r and r.Instance:GetFullName() or "nothing", p.X, p.Z)
		check(model.Chassis.CFrame.UpVector.Y > 0.98, "%s: it lies on its side", what)
		local thing = inThings(model, home)
		check(not thing, "%s: inside %s at %.0f, %.0f", what, tostring(thing), p.X, p.Z)
	end
	-- two cars anywhere inside: each one gets a place of its own
	local a, b = World.make("Toro", 400, 24, -math.pi / 2), World.make("MamalonaUsada", 420, 24, -math.pi / 2)
	local n, far = 0, 0
	for x = 556, 840, 24 do
		for z = 60, 345, 24 do
			if not Plaza.inside(x, z, -8) then continue end
			n += 1
			put(a, x, 4, z, 0.7) put(b, x + 3, 4, z, 2)
			MOCK.P.out(a) MOCK.P.out(b)
			street(a, string.format("Toro from %d, %d", x, z)) street(b, string.format("second car from %d, %d", x, z))
			check((a.Chassis.Position - b.Chassis.Position).Magnitude > 16, "two cars on one place, from %d, %d", x, z)
			far = math.max(far, (V(x, 0, z) - a.Chassis.Position * V(1, 0, 1)).Magnitude)
		end
		task.wait()
	end
	print(string.format("%d places inside: both cars end on the street, at most %.0f studs away", n, far))
	-- and by itself, within two seconds, with a word to whoever sits in it
	put(a, 670, 4, 110, 0)
	World.sit(a)
	table.clear(MOCK.told)
	task.wait(2.3)
	street(a, "the guard by itself")
	check(#MOCK.told == 1, "who sits in it hears %d things", #MOCK.told)
	print("the guard by itself: on the street, and says: " .. tostring(MOCK.told[1]))
	World.stand(me)
	World.bodies[a], World.bodies[b] = nil, nil
	a:Destroy() b:Destroy()

	-- MOTO inside: on the street. CABALLO inside: next to me
	local moto, horse, asked, worst = 0, 0, 0, 0
	for x = 556, 840, 26 do
		for z = 60, 345, 26 do
			if not Plaza.inside(x, z, -6) then continue end
			local ground, r = World.floor(x, z, 12)
			if not r or ground > 4.5 or ground < 0 then continue end
			asked += 1
			for _, what in { "moto", "caballo" } do
				me.Character:PivotTo(CFrame.new(x, ground + 3, z) * CFrame.Angles(0, x + z, 0))
				table.clear(MOCK.server.lastSpawn)
				MOCK.spawned = nil
				MOCK.server.spawnFor(me, what)
				local m = MOCK.spawned
				if what == "moto" then
					if m then moto += 1 street(m, string.format("motorcycle called at %d, %d", x, z)) end
				elseif m then
					horse += 1
					local d = ((m.Chassis.Position - V(x, 0, z)) * V(1, 0, 1)).Magnitude
					worst = math.max(worst, d)
					check(d < 12, "the horse comes %.0f studs away from %d, %d", d, x, z)
					local thing = inThings(m, home)
					check(not thing, "the horse called at %d, %d stands inside %s", x, z, tostring(thing))
				elseif OPT.SAY then print("   no horse at " .. x .. ", " .. z .. " on " .. r.Instance:GetFullName()) end
				if m then World.bodies[m] = nil m:Destroy() end
			end
		end
		task.wait()
	end
	print(string.format("called at %d places inside: the motorcycle came %d times, always on the street; the horse %d times, at most %.0f studs away", asked, moto, horse, worst))
	check(moto == asked, "the motorcycle did not come every time")
	check(horse > asked * 0.9, "the horse came only %d of %d times", horse, asked)

	-- the rentals by the river: each one comes out at each of the three exits (Roblox gives them in any order), free, and gets away over the sand
	local client = World.client()
	local kinds = {}
	for _, d in workspace.Map:GetDescendants() do if d:IsA("Model") and d:GetAttribute("RentalKind") and d:GetAttribute("IsRentalDisplay") then kinds[d:GetAttribute("RentalKind")] = d end end
	local k, exits = 0, C:GetTagged("RentalExit")
	check(#exits == 3, "%d exits", #exits)
	for kind, d in kinds do for _, exit in exits do
		k += 1
		for _, e in exits do if e == exit then e:AddTag("RentalExit") else e:RemoveTag("RentalExit") end end
		local p = d:GetPivot().Position
		check(p.X < 262 and p.Z < -250, "the rental of a %s stands at %.0f, %.0f", kind, p.X, p.Z) -- (in front of the river dunes)
		me.Character:PivotTo(CFrame.new(p + V(0, 3, 8)))
		table.clear(MOCK.server.lastSpawn)
		MOCK.spawned = nil
		MOCK.server.rentFor(me, kind)
		local m = MOCK.spawned
		if check(m ~= nil, "no %s came: %s", kind, tostring(World.log[#World.log])) then
			World.track(m)
			local at = m.Chassis.Position
			local thing = inThings(m, home)
			check(not thing, "the %s comes out inside %s", kind, tostring(thing))
			World.sit(m)
			for _ = 1, 40 do World.step(1 / 60) end
			World.bodies[m].hits = {}
			local took = 0
			while took < 6 and (m.Chassis.Position - at).Magnitude < 32 do World.pad(0, 0.8, 0) World.step(1 / 60) took += 1 / 60 end
			local hits = next(World.bodies[m].hits)
			local q = m.Chassis.Position
			print(string.format("rental %-10s comes out at %.0f, %.0f, is %.0f studs away after %.1f s, at %.0f, %.0f, %.0f high; touched: %s", kind, at.X, at.Z, (q - at).Magnitude, took, q.X, q.Z, q.Y, tostring(hits)))
			check(took < 6 and not (hits and string.find(hits, "ball:") == nil), "the %s can't drive off from %.0f, %.0f", kind, at.X, at.Z)
			check((at - exit.Position).Magnitude < 5, "the %s came out at %.0f, %.0f, not at the exit %.0f, %.0f", kind, at.X, at.Z, exit.Position.X, exit.Position.Z)
			gone(m)
		end
		task.wait()
	end end
	for _, e in exits do e:AddTag("RentalExit") end
	check(k >= 12, "only %d times a rental at an exit", k)

---------------------------------------------------------------------
elseif WHAT == "walk" then
	-- (without the walls for who rides: Roblox's path finder doesn't know groups. Who walks doesn't notice them: below)
	local Path = game:GetService("PathfindingService")
	local walk = Path:CreatePath({ AgentRadius = 1.8, AgentHeight = 5.2, AgentCanJump = false })
	local A = Plaza.ARRIVE
	local STARTS = { V(A.x, 1, A.z), V(400, 1, 0), V(600, 1, -52) } -- where one arrives; from the city; from the gym across the street
	local y = Plaza.FLOOR
	local GOALS = {
		{ "the fountain", V(Plaza.FOUNTAIN.x - Plaza.FOUNTAIN.r + 5, y, Plaza.FOUNTAIN.z) }, { "the banda on the kiosko", V(670, Plaza.KIOSKO.floor, 163.5) },
		{ "the door of the church", V(670, Plaza.CHURCH.floor, 262) }, { "the candles", V(Plaza.CHURCH.candles[1], Plaza.CHURCH.floor, Plaza.CHURCH.candles[2] - 5) },
		{ "the altar", V(670, Plaza.CHURCH.floor, 322) }, { "the market, lane 1", V(574.5, y, 300) }, { "the market, lane 2", V(604.5, y, 300) },
		{ "the flag", V(Plaza.FLAG.x, y, Plaza.FLAG.z - 6) }, { "the horses", V(770, y, 231) }, { "the malecon", V(832, 0.4, 200) }, { "the deck over the sand", V(870, 1, 172) },
		{ "the parking", V(824, 0.4, 60) }, { "the podium", V(757, y, 99) }, { "the gym", V(590, 0.6, -50) }, { "the street", V(545, 0.6, 172) },
	}
	for _, c in Plaza.DONORS.pigs do table.insert(GOALS, { "the piggy bank of " .. c.robux, V(c.x - math.sin(c.turn) * (0.62 * c.size + 3), y, c.z - math.cos(c.turn) * (0.62 * c.size + 3)) }) end
	for _, p in C:GetTagged("Comida") do
		if Plaza.inside(p.Position.X, p.Position.Z) then table.insert(GOALS, { "the cart " .. p:GetAttribute("Menu"), (p.CFrame * CFrame.new(0, 0, -3)).Position * V(1, 0, 1) + V(0, y, 0) }) end
	end
	local mine = {}
	for _, p in C:GetTagged("MissionPad") do
		if p.Position.X > 540 and p.Position.Z > -60 and p.Position.Z < 352 then table.insert(GOALS, { "the job " .. tostring(p:GetAttribute("MissionId")), p.Position }) mine[tostring(p:GetAttribute("MissionId"))] = true end
	end
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local n = 0
	for _, g in GOALS do
		-- a little around the goal there has to be room to stand
		for s, start in STARTS do
			if s > 1 and n % 4 ~= 0 then continue end
			local good, last
			for _, off in { V(0, 0, 0), V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2), V(3, 0, 3), V(-3, 0, -3) } do
				local p = g[2] + off
				local r = workspace:Raycast(p + V(0, 4, 0), V(0, -8, 0), params)
				if not r then continue end
				local ok = pcall(function() walk:ComputeAsync(start, r.Position) end)
				if ok and walk.Status == Enum.PathStatus.Success then
					local w = walk:GetWaypoints()
					last = w[#w].Position
					if (last - r.Position).Magnitude < 3.2 then good = #w break end
				end
			end
			check(good, "%s: nobody gets there from %.0f, %.0f (%s, last at %s)", g[1], start.X, start.Z, tostring(walk.Status), tostring(last))
		end
		n += 1
		if n % 6 == 0 then task.wait() end
	end
	print(string.format("%d places reached on foot", n))
	check(mine.b_mercado and mine.b_vlog and mine.b_gym, "a job is missing at the plaza")
	-- the benches: one can sit down on them
	local seats, blocked = 0, 0
	for _, s in workspace.Map.LosMochis_v4["2_Plazuela"]:GetDescendants() do
		if s:IsA("Seat") then
			seats += 1
			-- the body of somebody who sits there, without the legs
			local p = within(s.CFrame * CFrame.new(0, 2.5, -0.1), V(1.7, 3.6, 0.8), { s })
			if p then
				blocked += 1
				print(string.format("   over a seat at %.0f, %.0f: %s", s.Position.X, s.Position.Z, p))
			end
		end
	end
	print(string.format("%d seats, over %d of them is something", seats, blocked))
	check(seats > 60 and blocked == 0, "seats one can't sit on")
	-- and now with the walls: whoever walks goes through them, in and out, on every side
	servers()
	local cast = RaycastParams.new()
	cast.RespectCanCollide = true
	local through = 0
	for _, w in MOCK.P.home:GetChildren() do
		if w.Name == "SoloMotor" or w.Name == "SoloCaballo" then
			for _, d in { V(1, 0, 0), V(0, 0, 1) } do
				local half = w.Size * d / 2
				local from = w.Position * V(1, 0, 1) + V(0, 6, 0) - half - d * 3
				cast.CollisionGroup = "Default"
				local r = workspace:Raycast(from, (half * 2 + d * 6), cast)
				if not check(not r or r.Instance ~= w, "who walks runs into %s", w.Name) then continue end
				cast.CollisionGroup = w.Name == "SoloMotor" and "Vehiculos" or "Caballos"
				cast.FilterType, cast.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { MOCK.P.home }
				local q = workspace:Raycast(from, (half * 2 + d * 6), cast)
				check(q and q.Instance.Name == w.Name, "%s does not stop who it is for", w.Name)
				cast.CollisionGroup = w.Name == "SoloMotor" and "Caballos" or "Vehiculos"
				q = workspace:Raycast(from, (half * 2 + d * 6), cast)
				check(not q, "%s stops %s too", w.Name, cast.CollisionGroup)
				cast.FilterType, cast.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, {}
				through += 1
			end
		end
	end
	print(string.format("%d times through the walls for who rides", through))

---------------------------------------------------------------------
elseif WHAT == "do" then
	local asks, pays = {}, {}
	MOCK.calls.Economia = { Invoke = function(_, kind, p, v) if kind == "cooperar" then table.insert(asks, v) return MOCK.answer elseif kind == "spend" then table.insert(pays, v) return MOCK.rich ~= false end end }
	servers()
	local home = MOCK.P.home
	local prompts = {}
	for _, d in home:GetDescendants() do if d:IsA("ProximityPrompt") then prompts[d.Name] = d end end
	for _, c in Plaza.DONORS.pigs do
		local q = prompts["PromptCochinito" .. c.robux]
		if not check(q ~= nil, "no button at the piggy bank of %d", c.robux) then continue end
		local pig
		for _, m in C:GetTagged("PlazaCochinito") do if m:GetAttribute("Robux") == c.robux then pig = m end end
		if not check(pig ~= nil, "no piggy bank of %d", c.robux) then continue end
		local cf, size = pig:GetBoundingBox()
		local top = cf.Position.Y + size.Y / 2
		local sign = q.Parent:FindFirstChildOfClass("BillboardGui")
		local at = q.Parent.Position + sign.StudsOffsetWorldSpace
		local high = sign.Size.Y.Scale
		-- how near one has to come: from the edge of its pedestal the button has to show
		local front = (q.Parent.Position - cf.Position) * V(1, 0, 1)
		print(string.format("piggy bank %3d: its top at %.1f, the amount from %.1f to %.1f, %.1f off its middle; the button %.1f in front of its middle, %.1f high, shows from %.0f", c.robux, top, at.Y - high / 2, at.Y + high / 2, ((at - cf.Position) * V(1, 0, 1)).Magnitude, front.Magnitude, q.Parent.Position.Y, q.MaxActivationDistance))
		check(at.Y - high / 2 > top - 0.1 and at.Y - high / 2 < top + 2.5, "the amount of %d does not stand over its piggy bank", c.robux)
		check(((at - cf.Position) * V(1, 0, 1)).Magnitude < 1.5, "the amount of %d is not over the middle", c.robux)
	end
	check(#C:GetTagged("PlazaCochinito") == 4, "%d piggy banks", #C:GetTagged("PlazaCochinito"))
	local v, f = prompts.PromptVeladoras, prompts.PromptFuente
	check(v and f, "no button at the candles or the fountain")
	check(v.Parent.Position.Y > 4 and v.Parent.Position.Y < 8, "the candles' button is %.1f high", v.Parent.Position.Y)
	-- around the fountain one reaches the button from everywhere
	local least = math.huge
	for a = 0, 315, 45 do
		local r = math.rad(a)
		for d = 4, 30, 0.5 do -- as near as one can stand on the floor
			local p = V(Plaza.FOUNTAIN.x + d * math.cos(r), 3.7, Plaza.FOUNTAIN.z + d * math.sin(r))
			if math.abs(World.floor(p.X, p.Z, 12) - Plaza.FLOOR) < 0.3 and not within(CFrame.new(p), V(2, 5, 2), {}) then least = math.min(least, f.MaxActivationDistance - (p - f.Parent.Position).Magnitude) break end
		end
	end
	print(string.format("the button of the fountain shows %.1f before one touches its edge", least))
	check(least > 0.5 and least < 20, "the fountain is too wide for its button (%.1f)", least)

	-- the podium: three people of Roblox's own accounts
	local HttpService = game:GetService("HttpService")
	MOCK.estado:SetAttribute("podio", HttpService:JSONEncode({ { i = 1, n = "Roblox" }, { i = 156, n = "builderman" }, { i = 261, n = "Shedletsky" } }))
	local t = os.clock()
	MOCK.P.podium()
	print(string.format("the podium took %.1f s", os.clock() - t))
	for _, c in Plaza.TOP.podium do
		local s = MOCK.P.stands[c.place]
		if not check(s.model ~= nil, "nobody stands on place %d", c.place) then continue end
		local m = workspace.Map:FindFirstChild("TopSemana", true):FindFirstChild("Podio" .. c.place)
		local p = m:FindFirstChildWhichIsA("BasePart", true)
		local top = p.Position.Y + p.Size.Y / 2
		local low, high = math.huge, -math.huge
		for _, d in s.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 and not d:FindFirstAncestorOfClass("Accessory") then
				local e = d.ExtentsSize / 2
				low = math.min(low, d.Position.Y - e.Y)
				high = math.max(high, d.Position.Y + e.Y)
			end
		end
		local look = s.model.HumanoidRootPart.CFrame.LookVector
		local label = s.label.Parent
		local at = label.Parent.Position.Y + label.StudsOffsetWorldSpace.Y
		local hum = s.model:FindFirstChildOfClass("Humanoid")
		print(string.format("   %s, hips %.2f, root %.2f high", hum.RigType.Name, hum.HipHeight, s.model.HumanoidRootPart.Size.Y))
		print(string.format("place %d: %s, podium at %.2f, feet at %.2f, head at %.1f, the name at %.1f, looks to %.1f, %.1f", c.place, s.label.Text, top, low, high, at, look.X, look.Z))
		check(math.abs(low - top) < 0.35, "place %d: the feet are %.2f over the podium", c.place, low - top)
		check(look.X < -0.95, "place %d looks away", c.place)
		check(at - label.Size.Y.Scale / 2 > high, "place %d: the name is in the face", c.place)
		check(((s.model.HumanoidRootPart.Position - V(c.x, 0, c.z)) * V(1, 0, 1)).Magnitude < 1, "place %d stands beside its podium", c.place)
	end
	MOCK.estado:SetAttribute("podio", HttpService:JSONEncode({ { i = 156, n = "builderman" } }))
	MOCK.P.podium()
	check(MOCK.P.stands[1].user == 156 and not MOCK.P.stands[2].model and MOCK.P.stands[3].label.Text == "LUGAR LIBRE", "the podium does not change")
	local left = 0
	for _, d in home:GetChildren() do if d.Name == "Campeon" then left += 1 end end
	check(left == 1, "%d people on the podium instead of one", left)

---------------------------------------------------------------------
elseif WHAT == "phone" then
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 11.9
	Lighting:SetAttribute("IsNight", false)
	MOCK.estado.Parent = RS
	local Ambiente = require(RS.Shared.Plazuela.Ambiente)
	local live
	local new = Ambiente.new
	Ambiente.new = function() live = new() return live end
	World.run("src/client/Plaza.client.luau", me.PlayerScripts, {
		['ReplicatedStorage:WaitForChild("PlazaRemote", 60)'] = "MOCK.plaza",
		["Workspace:GetServerTimeNow()"] = "MOCK.now()",
	})
	local parts = {}
	for _, p in C:GetTagged("PlazaViva") do parts[p.Name] = p end
	for _, name in { "Tela1", "Tela9", "Campana", "Vitrales", "VitralesDentro", "Flama" } do check(parts[name] ~= nil, "nothing is called %s", name) end
	local lists = {}
	for _, p in C:GetTagged("PlazaViva") do local l = p:GetAttribute("Lista") if l then lists[l] = (lists[l] or 0) + 1 end end
	for _, l in { "carreras", "clips", "horas", "siempre", "semana" } do check(lists[l] == 1, "%s boards for %s", tostring(lists[l]), l) end
	local rest = {}
	for name, p in parts do rest[name] = p.CFrame end
	local eye = V(670, 9, 132)
	local most, sum, frames = 0, 0, 0
	local function run(seconds, watch)
		for _ = 1, math.floor(seconds * 30) do
			World.clock += 1 / 30
			workspace.CurrentCamera.CFrame = CFrame.new(eye)
			local t = os.clock()
			MOCK.Run.Heartbeat:Fire(1 / 30)
			t = os.clock() - t
			most, sum, frames = math.max(most, t), sum + t, frames + 1
			if watch then watch() end
			if frames % 60 == 0 then task.wait() end
		end
	end
	-- the flag: every strip starts where the one before ends, and the first one at the mast
	local gap, wave, mast = 0, 0, 0
	local function flag()
		for i = 1, 9 do
			local p = parts["Tela" .. i]
			local a = (p.CFrame * CFrame.new(-p.Size.X / 2, 0, 0)).Position
			if i == 1 then mast = math.max(mast, (a - (rest.Tela1 * CFrame.new(-p.Size.X / 2, 0, 0)).Position).Magnitude)
			else
				local b = parts["Tela" .. i - 1]
				gap = math.max(gap, (a - (b.CFrame * CFrame.new(b.Size.X / 2, 0, 0)).Position).Magnitude)
			end
			wave = math.max(wave, math.abs((rest["Tela" .. i]:PointToObjectSpace(p.Position)).Z))
		end
	end
	run(6, flag)
	print(string.format("the flag: waves up to %.1f to the side, %.2f between two strips, %.2f at the mast", wave, gap, mast))
	check(wave > 0.5 and wave < 9 and gap < 0.12 and mast < 0.05, "the flag falls apart")
	local box = workspace:FindFirstChild("PlazaViva")
	check(box and box:FindFirstChild("Chorro") ~= nil, "no water")
	-- the horses at the rail: on the ground, and not in anything
	eye = V(740, 8, 240)
	run(2)
	check(live.stable and #live.stable == 3, "no horses at the rail")
	for i, h in live.stable or {} do
		local low = math.huge
		for _, d in h.horse.model:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then low = math.min(low, d.Position.Y - d.ExtentsSize.Y / 2) end end
		local cf, size = h.horse.model:GetBoundingBox()
		local thing = within(cf * CFrame.new(0, 0.6, 0), size - V(0.6, 1.4, 0.6), { workspace:FindFirstChild("CarrilCaballos"), box })
		print(string.format("horse %d: at %.1f, %.1f, its lowest hoof at %.2f, in: %s", i, cf.Position.X, cf.Position.Z, low, tostring(thing)))
		check(math.abs(low - Plaza.FLOOR) < 0.25, "horse %d floats or sinks: %.2f", i, low)
		check(not h.horse.model:FindFirstChild("Jinete"), "horse %d has a jockey", i)
	end
	-- noon: the bell rings six times and hangs still again
	eye = V(690, 9, 205)
	local swung = 0
	local tolled = 0
	local v = live:voices()
	local play = v.campana.play
	v.campana.play = function(...) tolled += 1 return play(...) end
	Lighting.ClockTime = 12.02
	run(30, function() local p = parts.Campana swung = math.max(swung, math.deg(math.acos(math.clamp(p.CFrame.UpVector:Dot(rest.Campana.UpVector), -1, 1)))) end)
	local up = (parts.Campana.CFrame.Position - rest.Campana.Position).Magnitude
	print(string.format("the bell: rang %d times, swung up to %.0f degrees, hangs %.3f off its place afterwards", tolled, swung, up))
	check(tolled == 6 and swung > 12 and swung < 40 and up < 0.02, "the bell")
	-- the windows
	check(parts.Vitrales.Material == Enum.Material.Glass and parts.VitralesDentro.Material == Enum.Material.Neon, "the windows by day")
	Lighting:SetAttribute("IsNight", true)
	run(1)
	check(parts.Vitrales.Material == Enum.Material.Neon and parts.VitralesDentro.Material == Enum.Material.SmoothPlastic, "the windows at night")
	-- five candles: there is room for four, the oldest goes
	local stand = {}
	for _, d in workspace.Map.LosMochis_v4["2_Plazuela"].Iglesia:GetDescendants() do if d:IsA("BasePart") and (d.Name == "Velas" or d.Name == "Flama") then table.insert(stand, d) end end
	for i = 1, 5 do MOCK.plaza:FireAllClients("vela", { i = me.UserId }) run(0.5) end
	local lit = {}
	for _, d in box:GetChildren() do if d.Name == "Llama" then table.insert(lit, d.Position) end end
	check(#lit == 4, "%d candles burn", #lit)
	for _, p in lit do print(string.format("a candle burns at %.2f, %.2f, %.2f", p.X, p.Y, p.Z)) end
	for _, s in stand do print(string.format("   %s: %.2f to %.2f, %.2f to %.2f, %.2f to %.2f", s.Name, s.Position.X - s.Size.X / 2, s.Position.X + s.Size.X / 2, s.Position.Y - s.Size.Y / 2, s.Position.Y + s.Size.Y / 2, s.Position.Z - s.Size.Z / 2, s.Position.Z + s.Size.Z / 2)) end
	-- a coin: from the hand into the water
	eye = V(720, 9, 160)
	me.Character:PivotTo(CFrame.new(723, 3.6, 172) * CFrame.Angles(0, -math.pi / 2, 0))
	MOCK.plaza:FireAllClients("moneda", { i = me.UserId })
	local path, last = {}, nil
	run(1.2, function() for _, d in box:GetChildren() do if d.Name == "Moneda" then last = d.Position table.insert(path, last) end end end)
	local d = last and ((last - V(Plaza.FOUNTAIN.x, 0, Plaza.FOUNTAIN.z)) * V(1, 0, 1)).Magnitude or -1
	local top = -math.huge
	for _, p in path do top = math.max(top, p.Y) end
	print(string.format("the coin: flies %d frames, up to %.1f high, falls %.1f from the middle of the fountain at %.1f high", #path, top, d, last and last.Y or -1))
	check(#path > 20 and d > 4 and d < 10 and top < 14, "the coin misses the water")
	-- somebody cooperates, with each amount
	eye = V(615, 9, 99)
	for _, g in Plaza.GIFTS do
		local pig
		for _, m in C:GetTagged("PlazaCochinito") do if m:GetAttribute("Robux") == g then pig = m end end
		local before, hop, paper, rang = pig:GetPivot(), 0, 0, tolled
		MOCK.plaza:FireAllClients("dono", { i = me.UserId, n = "Tester", r = g, t = g })
		run(14, function()
			hop = math.max(hop, (pig:GetPivot().Position - before.Position).Y)
			local n = 0
			for _, q in box:GetChildren() do if q.Name == "Papel" then n += 1 end end
			paper = math.max(paper, n)
		end)
		local off = (pig:GetPivot().Position - before.Position).Magnitude
		print(string.format("cooperates with %3d: the piggy bank hops %.1f high and is back (%.3f off), %d papers, the bell rings %d times", g, hop, off, paper, tolled - rang))
		check(hop > 0.5 and off < 0.01 and paper > 30, "the party for %d", g)
		check(#live.flying == 0, "%d things still fly", #live.flying)
	end
	-- far away: everything is put away
	eye = V(-400, 9, 24)
	run(1)
	local left = {}
	for _, q in box:GetChildren() do if q.Name ~= "Llama" and not q:FindFirstChildWhichIsA("Sound", true) and q.Name ~= "Banda" then table.insert(left, q.Name) end end
	print("far away there is still: " .. table.concat(left, ", "))
	check(not live.stable and not live.jet and not live.sound, "far away something goes on")
	for name, p in parts do check((p.CFrame.Position - rest[name].Position).Magnitude < 0.01, "%s is not back where it was", name) end
	print(string.format("%d frames, %.2f ms each, the slowest %.1f ms", frames, sum / frames * 1000, most * 1000))
	check(sum / frames < 0.002, "too slow")
	-- the boards are written
	eye = V(740, 9, 99)
	workspace.CurrentCamera.CFrame = CFrame.new(eye)
	task.wait(2.5)
	local walls = me.PlayerGui:FindFirstChild("PlazaTableros")
	check(walls and #walls:GetChildren() == 5, "%d boards are written on", walls and #walls:GetChildren() or 0)
end
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
