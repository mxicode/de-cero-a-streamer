--[[
  The stores of map edit 016, inside Roblox: is everything there, does every counter, machine and table get its button, and can
  one walk up to it from the street? Runs the server scripts that are in the version of the place (made-up store, nothing saved)
  and lets Roblox's own path finder walk there.
    ../../pipeline/luau_run.sh <place> <version|latest> stores.luau        (on its own, without pack.py)
]]
local C, Path = game:GetService("CollectionService"), game:GetService("PathfindingService")
local STORE = "({ GetDataStore = function() return setmetatable({}, { __index = function() return function() return nil end end }) end, GetOrderedDataStore = function() return setmetatable({}, { __index = function() return function() return nil end end }) end })"
local bad = 0
local function check(good, text) if not good then bad += 1 print("PROBLEM  " .. text) end end

-- what the scripts look for: tag, attribute = { value = how many }
local WANT = {
	CellConnect = { "Ver", { celulares = 6, equipo = 2 } }, Comida = { "Menu", { michelabs = 3, clamatos = 3, elotes = 1, raspados = 1, churros = 1 } }, MesaBillar = { nil, 4 }, ArcadeRecords = { "Juego", { trafico = 1, tacos = 1, topos = 1 } },
	ArcadeCabinet = { "Juego", { hockey = 2, preparado = 1, alitas = 1, machines = 18 } },
}
for tag, w in WANT do
	local count = {}
	for _, p in C:GetTagged(tag) do
		local k = w[1] and p:GetAttribute(w[1]) or 1
		if tag == "ArcadeCabinet" and (k == "trafico" or k == "tacos" or k == "topos") then k = "machines" end
		count[k] = (count[k] or 0) + 1
		check(p:IsA("BasePart") and p:IsDescendantOf(workspace), tag .. " is no part of the map: " .. p:GetFullName())
	end
	if type(w[2]) == "number" then check(count[1] == w[2], string.format("%s: %s instead of %d", tag, tostring(count[1]), w[2]))
	else for k, n in w[2] do check(count[k] == n, string.format("%s %s: %s instead of %d", tag, k, tostring(count[k]), n)) end end
end

-- the servers, as they are in this version
for _, name in { "CellConnect", "Comida", "Juegos", "Billar" } do
	local s = game:GetService("ServerScriptService").Server:FindFirstChild(name)
	check(s ~= nil, "no server script " .. name)
	if s then
		local m = Instance.new("ModuleScript")
		m.Name, m.Source, m.Parent = name, string.gsub(s.Source, 'game:GetService%("DataStoreService"%)', function() return STORE end) .. "\nreturn true", s.Parent
		task.spawn(function() local ok, err = pcall(require, m) check(ok, name .. " fails: " .. tostring(err)) end)
	end
end
task.wait(3)

-- walking there. The ground floor of a store is 0.6 high: one step
local walk = Path:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = false })
local STREETS = { Vector3.new(-172, 1, -470), Vector3.new(-290, 1, 280), Vector3.new(400, 1, 0) } -- where one gets off the car: Texas, the street of the arena, Sinaloa
local params = RaycastParams.new() params.RespectCanCollide = true
local over = OverlapParams.new() over.RespectCanCollide = true
local walks, stands = 0, 0
-- where one can stand around a part, so near that its button shows; nearest first
local function around(part, reach)
	local list = {}
	for _, d in { 2, 3, 4, 5, 6, 8, 10, 12 } do
		for a = 0, 330, 30 do
			local at = part.Position + Vector3.new(math.cos(math.rad(a)) * d, 0, math.sin(math.rad(a)) * d)
			local r = workspace:Raycast(Vector3.new(at.X, part.Position.Y + 3, at.Z), Vector3.new(0, -12, 0), params)
			if r and r.Position.Y < (part.Name == "Pad_arena_fight" and part.Position.Y + 0.5 or 2.5) then -- (on the floor, not on a counter; that one is up at the ring)
				local root = r.Position + Vector3.new(0, 3, 0)
				-- (the button counts from the part's middle to the body)
				if (root - part.Position).Magnitude < reach and #workspace:GetPartBoundsInBox(CFrame.new(root), Vector3.new(2, 4.6, 2), over) == 0 then table.insert(list, r.Position) end
			end
		end
	end
	return list
end
local function visit(part, prompt, what, start)
	check(prompt ~= nil and prompt.Enabled, what .. " has no button")
	if not prompt then return end
	local places = around(part, prompt.MaxActivationDistance)
	check(#places >= 2, string.format("%s: only %d places to stand near it", what, #places))
	local good, last
	for i, p in places do
		if i > 8 then break end
		walks += 1
		local ok = pcall(function() walk:ComputeAsync(start, p) end)
		if ok and walk.Status == Enum.PathStatus.Success then
			-- (a path can end in front of a wall: it has to come close)
			local points = walk:GetWaypoints()
			last = points[#points].Position
			if (Vector3.new(last.X, 0, last.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude < 2 then good = p break end
		end
	end
	check(good ~= nil, what .. ": nobody can walk there from the street")
	if good then
		stands += 1
		if prompt.RequiresLineOfSight then
			local see = RaycastParams.new()
			see.FilterDescendantsInstances = { part }
			local eye = good + Vector3.new(0, 4.5, 0)
			local r = workspace:Raycast(eye, part.Position - eye, see)
			check(not r or r.Instance.Transparency >= 1, what .. ": " .. (r and r.Instance:GetFullName() or "") .. " is in between, the button does not show")
		end
	end
end
local function side(p) -- the nearest of the streets
	local best = STREETS[1]
	for _, s in STREETS do if (s - p.Position).Magnitude < (best - p.Position).Magnitude then best = s end end
	return best
end
for _, tag in { "CellConnect", "Comida", "ArcadeCabinet", "MesaBillar" } do
	for _, p in C:GetTagged(tag) do
		local prompt
		for _, d in p:GetDescendants() do if d:IsA("ProximityPrompt") then prompt = d end end
		visit(p, prompt, string.format("%s %s (%.0f, %.0f)", tag, p:GetAttribute("Ver") or p:GetAttribute("Menu") or p:GetAttribute("Juego") or "", p.Position.X, p.Position.Z), side(p))
	end
end
for _, p in C:GetTagged("MissionPad") do
	visit(p, p:FindFirstChildOfClass("ProximityPrompt"), "job " .. tostring(p:GetAttribute("MissionId")), side(p))
end
-- and into both stream studios (nothing to press in there yet)
for name, to in { Texas = Vector3.new(-260, 1.6, 282), Sinaloa = Vector3.new(400, 1.6, 66) } do
	local part = { Position = to }
	walk:ComputeAsync(side(part), to)
	local points = walk:GetWaypoints()
	check(walk.Status == Enum.PathStatus.Success and (points[#points].Position - to).Magnitude < 3, "the stream studio in " .. name .. " is closed")
end
print(string.format("%d buttons, reached %d of them on foot (%d ways tried)", #C:GetTagged("CellConnect") + #C:GetTagged("Comida") + #C:GetTagged("ArcadeCabinet") + #C:GetTagged("MesaBillar") + #C:GetTagged("MissionPad"), stands, walks))

-- the billar: from the camera over each table nothing is in the way but the lamp, which goes away; the balls lie right
local Pool = require(game:GetService("ReplicatedStorage").Shared.Stores.Pool)
for _, cloth in C:GetTagged("MesaBillar") do
	local t = cloth.Parent
	local top = cloth.CFrame * CFrame.new(0, cloth.Size.Y / 2, 0)
	check(math.abs(cloth.Size.X - 2 * Pool.L) < 0.01 and math.abs(cloth.Size.Z - 2 * Pool.W) < 0.01, "a table of another size")
	local see = RaycastParams.new()
	see.FilterDescendantsInstances = { t }
	local eye = (top * CFrame.new(0, Pool.R + 9.2, 0)).Position
	for _, x in { -5.8, -2.9, 0, 2.9, 5.8 } do
		for _, z in { -3.3, 0, 3.3 } do
			local r = workspace:Raycast(eye, (top * CFrame.new(x, 0.4, z)).Position - eye, see)
			check(not r, "in the view of the table: " .. (r and r.Instance:GetFullName() or ""))
		end
	end
	local rack = Pool.rack()
	for i = 1, 10 do
		local ball = t:FindFirstChild(i == Pool.WHITE and "BolaBlanca" or "Bola" .. i)
		check(ball ~= nil, "no ball " .. i)
		if ball then
			local p = top:PointToObjectSpace(ball.Position)
			check(math.abs(p.Y - Pool.R) < 0.02 and math.abs(p.X - rack[i][1]) < 0.02 and math.abs(p.Z - rack[i][2]) < 0.02, string.format("ball %d lies at %.2f %.2f instead of %.2f %.2f", i, p.X, p.Z, rack[i][1], rack[i][2]))
		end
	end
end
-- how long the server works on it
local most, all, n = 0, 0, 0
for k = 1, 12 do
	local t = os.clock()
	Pool.shoot(Pool.rack(), 0.002 * k, 28)
	t = os.clock() - t
	most, all, n = math.max(most, t), all + t, n + 1
end
local t = os.clock()
Pool.think(Pool.shoot(Pool.rack(), 0.01, 28).balls, { miss = 0.24, plan = 6 })
print(string.format("a break takes the server %.1f ms (at most %.1f), DIFICIL thinks %.0f ms", all / n * 1000, most * 1000, (os.clock() - t) * 1000))
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
