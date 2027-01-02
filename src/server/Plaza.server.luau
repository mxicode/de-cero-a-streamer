--[[
  DE CERO A STREAMER - The plaza of Los Mochis (server; where everything is: Shared/Plaza, the map: map-edits/022_plaza)

  NO MOTORS, ONLY FEET AND HOOVES. Walls nobody sees stop what has a motor at the line of the posts (Plaza.WALLS, collision group
  "SoloMotor"); who walks or rides a horse doesn't notice them. Whoever calls a motorcycle or a car inside finds it on the street
  (vehicleServer, RaptorGratis). If one ever gets in all the same, it is put back there. Into the church and up to the banda one
  goes on foot ("SoloCaballo").

  THE COOPERACHA. Four piggy banks (tag PlazaCochinito, attribute Robux): Roblox asks, MissionSystem writes it down, TopSemana puts
  the name on the wall.

  SMALL THINGS TO DO. A candle in the church, a coin into the fountain. They cost (almost) nothing, win nothing, and the chat sees it.

  THE PODIUM. The three best of this week as they look in Roblox (PlazaEstado.podio, from TopSemana), dancing.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")
local Plaza = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Plaza"))

local map = Workspace:WaitForChild("Map", 60)
if not (map and map:GetAttribute("PlazaMochis") == true) then return end -- (a map without the plaza)

local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	return ok and r or nil
end
local function toast(player, text)
	local e = ReplicatedStorage:FindFirstChild("MissionEvent")
	if e then e:FireClient(player, "toast", text) end
end

local home = Instance.new("Model")
home.Name = "PlazaCosas"
home.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- (the walls have to be there before a fast car is)
home.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled

---------------------------------------------------------------------
-- No motors
---------------------------------------------------------------------
for _, g in ipairs({ "SoloMotor", "SoloCaballo" }) do pcall(function() PhysicsService:RegisterCollisionGroup(g) end) end -- (who meets whom: ColisionVehiculos)
local function wall(b, group)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch = group, true, 1, false, false
	p.Size = Vector3.new(b[2] - b[1], Plaza.WALLS.high, b[4] - b[3])
	p.CFrame = CFrame.new((b[1] + b[2]) / 2, Plaza.WALLS.high / 2 - 10, (b[3] + b[4]) / 2)
	p.CollisionGroup = group
	p.Parent = home
end
for _, b in ipairs(Plaza.WALLS.motors) do wall(b, "SoloMotor") end
for _, b in ipairs(Plaza.WALLS.horses) do wall(b, "SoloCaballo") end
home.Parent = Workspace

local function isVehicle(m) return m:IsA("Model") and m:FindFirstChild("Chassis") ~= nil and (m:GetAttribute("IsMoped") or m:GetAttribute("OwnerUserId") or m:GetAttribute("RentalKind")) ~= nil end
local function driverOf(m)
	local seat = m:FindFirstChild("Seat") -- (the other one, "Pasajero", is for whoever rides along)
	return seat and seat.Occupant and Players:GetPlayerFromCharacter(seat.Occupant.Parent) or nil
end
-- back onto the nearest free place on a street
local function out(m)
	local chassis = m.Chassis
	local look = OverlapParams.new()
	look.FilterType = Enum.RaycastFilterType.Exclude
	look.FilterDescendantsInstances = { m }
	look.RespectCanCollide = true
	for _, s in ipairs(Plaza.streets(chassis.Position.X, chassis.Position.Z)) do
		local at = CFrame.new(s[1], s[2], s[3]) * CFrame.Angles(0, s[4], 0)
		if #Workspace:GetPartBoundsInBox(at + Vector3.new(0, 3.5, 0), Vector3.new(8, 5, 17), look) == 0 then
			local rest = chassis.CFrame:ToObjectSpace(m:GetPivot())
			m:PivotTo(at * CFrame.new(0, (tonumber(m:GetAttribute("RideHeight")) or 2.5) + 0.3, 0) * rest)
			chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
			return true
		end
	end
	return false
end
local remote = ReplicatedStorage:WaitForChild("PlazaRemote", 60)
local hinted = setmetatable({}, { __mode = "k" })
local function hint(player, text)
	if player and os.clock() - (hinted[player] or -100) > 60 then
		hinted[player] = os.clock()
		toast(player, text)
	end
end
task.spawn(function()
	while true do
		task.wait(1)
		for _, m in ipairs(Workspace:GetChildren()) do
			if isVehicle(m) then
				local at, slow = m.Chassis.Position, m.Chassis.AssemblyLinearVelocity.Magnitude < 9
				if m:GetAttribute("VehicleKey") == "Caballo" then
					if slow and math.abs(at.X - Plaza.CHURCH.x) < 12 and math.abs(at.Z - Plaza.CHURCH.z) < 12 then hint(driverOf(m), "A la iglesia se entra a pie. Deja tu caballo aquí afuera.") end
				elseif Plaza.inside(at.X, at.Z, -7) and at.Y < 100 then
					local who = driverOf(m)
					if out(m) then
						hint(who, "En la plaza no entran motores.")
						if who and remote then remote:FireClient(who, "fuera", { i = who.UserId }) end
					end
				elseif slow and Plaza.inside(at.X, at.Z, 12) then
					hint(driverOf(m), "La plaza es para caminar y para los caballos. Estaciónate y entra a pie.")
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- A place where one can do something
---------------------------------------------------------------------
local function prompt(at, name, object, action, far, hold)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = name, true, 1, false, false, false, false
	p.Size, p.CFrame = Vector3.new(0.5, 0.5, 0.5), CFrame.new(at)
	local q = Instance.new("ProximityPrompt")
	q.Name, q.ObjectText, q.ActionText = "Prompt" .. name, object, action
	q.HoldDuration, q.MaxActivationDistance, q.RequiresLineOfSight = hold or 0.2, far, false
	q.Parent = p
	p.Parent = home
	return q, p
end
-- big letters over something (studs wide and high); they stay as big as they are, like a sign
local function over(part, at, w, h, text, color)
	local b = Instance.new("BillboardGui")
	b.Name, b.Size, b.StudsOffsetWorldSpace, b.MaxDistance, b.LightInfluence = "Letrero", UDim2.fromScale(w, h), at, 130, 0
	local l = Instance.new("TextLabel")
	l.Name, l.Size, l.BackgroundTransparency, l.Text, l.TextColor3 = "Texto", UDim2.fromScale(1, 1), 1, text, color or Color3.new(1, 1, 1)
	l.Font, l.TextScaled, l.TextStrokeTransparency = Enum.Font.GothamBlack, true, 0.15
	l.Parent = b
	b.Parent = part
	return l
end

---------------------------------------------------------------------
-- The four piggy banks
---------------------------------------------------------------------
local ROBUX = utf8.char(0xE002) -- (Roblox's own letter for it)
local asked = setmetatable({}, { __mode = "k" })
for _, c in ipairs(Plaza.DONORS.pigs) do
	local nose = Vector3.new(-math.sin(c.turn), 0, -math.cos(c.turn)) * 0.62 * c.size -- (the button is in front of its nose)
	local q, p = prompt(Vector3.new(c.x, Plaza.FLOOR + 3.2, c.z) + nose, "Cochinito" .. c.robux, "Cochinito de " .. c.robux, "Cooperar con " .. c.robux .. " Robux", 7 + 0.5 * c.size, 0.25)
	over(p, Vector3.new(0, c.size * 1.36 - 1.8, 0) - nose, 1.9 + 0.5 * c.size, 0.9 + 0.2 * c.size, ROBUX .. " " .. c.robux, Color3.fromRGB(255, 224, 120))
	q.Triggered:Connect(function(player)
		if os.clock() - (asked[player] or -10) < 1.5 then return end
		asked[player] = os.clock()
		local r = call("Economia", "cooperar", player, c.robux)
		if r == nil then toast(player, "Tu partida todavía se está cargando. Intenta en un momento.")
		elseif r == false then toast(player, "Este cochinito abre muy pronto. ¡Gracias por querer cooperar!") end
	end)
end

---------------------------------------------------------------------
-- A candle, a coin. (Every phone draws them itself: src/client/Plaza)
---------------------------------------------------------------------
local rest = { vela = setmetatable({}, { __mode = "k" }), moneda = setmetatable({}, { __mode = "k" }) }
local function act(what, every, player, cost)
	local last = rest[what]
	if os.clock() - (last[player] or -1000) < every then return false end
	if cost and not call("Economia", "spend", player, cost) then
		toast(player, "No traes ni para la moneda.")
		return false
	end
	last[player] = os.clock()
	if remote then remote:FireAllClients(what, { i = player.UserId }) end
	return true
end
local CANDLES = Plaza.CHURCH.candles
prompt(Vector3.new(CANDLES[1], Plaza.CHURCH.floor + 3, CANDLES[2] - 0.6), "Veladoras", "Veladoras", "Prender una", 9).Triggered:Connect(function(player) act("vela", 20, player) end)
prompt(Vector3.new(Plaza.FOUNTAIN.x, Plaza.FLOOR + 4, Plaza.FOUNTAIN.z), "Fuente", "Fuente", "Echar una moneda ($5)", 20).Triggered:Connect(function(player) act("moneda", 4, player, 5) end)

---------------------------------------------------------------------
-- The podium
---------------------------------------------------------------------
local told = ReplicatedStorage:WaitForChild("PlazaEstado", 60)
local EVERY, BIG = 300, 1.2 -- seconds between two changes; they are a bit bigger than somebody next to them
local DANCES = {
	R15 = { "rbxassetid://507771019", "rbxassetid://507776043", "rbxassetid://507777268" },
	R6 = { "rbxassetid://182435998", "rbxassetid://182436842", "rbxassetid://182436935" },
}
local stands = {} -- [place] = { user = id or 0, model, label }
local function topOf(place)
	local folder = map:FindFirstChild("TopSemana", true)
	local m = folder and folder:FindFirstChild("Podio" .. place)
	local p = m and m:FindFirstChildWhichIsA("BasePart", true)
	return p and p.Position.Y + p.Size.Y / 2
end
for _, c in ipairs(Plaza.TOP.podium) do
	local y = topOf(c.place) or Plaza.FLOOR
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = "Lugar" .. c.place, true, 1, false, false, false, false
	p.Size, p.CFrame = Vector3.new(0.5, 0.5, 0.5), CFrame.new(c.x, y, c.z) * CFrame.Angles(0, Plaza.TOP.yaw, 0)
	p.Parent = home
	stands[c.place] = { user = 0, at = p.CFrame, label = over(p, Vector3.new(0, 2.5, 0), 8, 1.6, "LUGAR LIBRE") }
end
local function figure(user, at)
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromUserIdAsync(user) end)
	if not ok or not m then return nil end
	m.Name = "Campeon"
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") then d:Destroy()
		elseif d:IsA("BasePart") then d.CanCollide, d.CanTouch, d.CanQuery = false, false, false end
	end
	local hum, root = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart")
	if not hum or not root then m:Destroy() return nil end
	hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.EvaluateStateMachine, hum.BreakJointsOnDeath = false, false
	root.Anchored = true
	m.Parent = home
	pcall(function() m:ScaleTo(BIG) end)
	-- with the feet on the podium: legs are not all as long as the Humanoid says
	m:PivotTo(at * CFrame.new(0, 4, 0) * root.CFrame:ToObjectSpace(m:GetPivot()))
	local low = math.huge
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 and not d:FindFirstAncestorOfClass("Accessory") then
			local r, u, l = d.CFrame.RightVector.Y, d.CFrame.UpVector.Y, d.CFrame.LookVector.Y
			low = math.min(low, d.Position.Y - (math.abs(r) * d.Size.X + math.abs(u) * d.Size.Y + math.abs(l) * d.Size.Z) / 2)
		end
	end
	if low < math.huge then m:PivotTo(m:GetPivot() + Vector3.new(0, at.Position.Y - low, 0)) end
	return m, hum
end
local function dance(hum, place)
	pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = DANCES[hum.RigType.Name][place]
		local t = (hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)):LoadAnimation(a)
		t.Looped = true
		t:Play()
	end)
end
local function podium()
	local ok, best = pcall(function() return HttpService:JSONDecode(told:GetAttribute("podio") or "[]") end)
	best = ok and type(best) == "table" and best or {}
	for place, s in ipairs(stands) do
		local b = best[place]
		local user = b and tonumber(b.i) or 0
		if user ~= s.user then
			if s.model then s.model:Destroy() s.model = nil end
			s.user = user
			s.label.Text = b and place .. " · " .. tostring(b.n) or "LUGAR LIBRE"
			s.label.Parent.StudsOffsetWorldSpace = Vector3.new(0, b and 8 or 2.5, 0)
			if user > 0 then
				local m, hum = figure(user, s.at)
				s.model = m
				if m then dance(hum, place) end
			end
		end
	end
end
if told then
	local changed = true
	told:GetAttributeChangedSignal("podio"):Connect(function() changed = true end)
	task.spawn(function()
		task.wait(8) -- (the three lists come one after the other)
		while true do
			if changed then
				changed = false
				podium()
				task.wait(EVERY - 2)
			end
			task.wait(2)
		end
	end)
end
