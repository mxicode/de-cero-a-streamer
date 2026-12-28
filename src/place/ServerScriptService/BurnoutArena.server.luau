--[[
  DE CERO A STREAMER - BurnoutArena (server) - made by DeCeroAStreamer_BurnoutArena
  Speeding Vibes Burnout Arena: drive in and do donuts. While you spin, your tires smoke and
  leave black marks on the floor. Hold a donut 2+ seconds and you get your time on screen;
  the best donuts of the server show on the board by the DJ tower.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local X1, X2, Z1, Z2 = -1092, -892, -29, 93 -- arena floor
local FLOOR_Y = 0.62
local SPIN = 1.0      -- radians/second of turning that counts as a donut
local MIN_SPEED = 6
local MIN_DONA = 2    -- seconds for a donut to count
local MAX_MARKS = 320

local event = ReplicatedStorage:FindFirstChild("VehicleEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "VehicleEvent"
	event.Parent = ReplicatedStorage
end
local function toast(pl, text)
	if pl and pl.Parent then event:FireClient(pl, "toast", text) end
end

local boards = {}
for _, p in ipairs(CollectionService:GetTagged("BurnoutTablero")) do
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "Texto" then table.insert(boards, d) end
	end
end
local top = {} -- { name, t }
local function showBoard()
	local lines = { "MEJORES DONAS" }
	for i = 1, 3 do
		local r = top[i]
		table.insert(lines, i .. ".  " .. (r and (r.name .. "   " .. string.format("%.1f s", r.t)) or "--"))
	end
	local text = table.concat(lines, "\n")
	for _, l in ipairs(boards) do l.Text = text end
end
local function addScore(name, t)
	local found = false
	for _, r in ipairs(top) do
		if r.name == name then
			found = true
			if t > r.t then r.t = t end
		end
	end
	if not found then table.insert(top, { name = name, t = t }) end
	table.sort(top, function(a, b) return a.t > b.t end)
	while #top > 3 do table.remove(top) end
	showBoard()
	return top[1] and top[1].name == name and math.abs(top[1].t - t) < 1e-6
end

local marks = Instance.new("Folder")
marks.Name = "MarcasLlantaArena"
marks.Parent = workspace
local markList = {}
local function skid(pos, cf)
	local p = Instance.new("Part")
	p.Name = "MarcaLlanta"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.fromRGB(20, 20, 22)
	p.Transparency = 0.2
	p.Size = Vector3.new(1.3, 0.05, 2.6)
	p.CFrame = CFrame.new(pos.X, FLOOR_Y + 0.03 + math.random() * 0.01, pos.Z) * (cf - cf.Position)
	p.Parent = marks
	table.insert(markList, p)
	Debris:AddItem(p, 40)
	while #markList > MAX_MARKS do
		local old = table.remove(markList, 1)
		if old.Parent then old:Destroy() end
	end
end

local function smokeFor(chassis, rideH, halfLen)
	local att = chassis:FindFirstChild("HumoArenaAtt")
	if not att then
		att = Instance.new("Attachment")
		att.Name = "HumoArenaAtt"
		att.Position = Vector3.new(0, -rideH + 0.6, halfLen)
		att.Parent = chassis
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "HumoLlantas"
		pe.Enabled = false
		pe.Rate = 45
		pe.Lifetime = NumberRange.new(2.5, 4.5)
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(70, 70)
		pe.Acceleration = Vector3.new(0, 2.5, 0)
		pe.Drag = 1.2
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 14) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		pe.Color = ColorSequence.new(Color3.fromRGB(225, 225, 228))
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Parent = att
	end
	return att:FindFirstChild("HumoLlantas")
end

local state = {} -- [player] = { t = seconds spinning, quiet = seconds not spinning, lastMark }
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc = acc + dt
	if acc < 0.1 then return end
	local step = acc
	acc = 0
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		local m = seat and seat:GetAttribute("IsMoped") and seat.Parent
		local chassis = m and m:FindFirstChild("Chassis")
		local st = state[pl]
		if chassis then
			local pos = chassis.Position
			local inside = pos.X > X1 and pos.X < X2 and pos.Z > Z1 and pos.Z < Z2
			local v = chassis.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local spin = math.abs(chassis.AssemblyAngularVelocity.Y)
			local rideH = m:GetAttribute("RideHeight") or 1.4
			local halfLen = m:GetAttribute("HalfLength") or 2.1
			local pe = smokeFor(chassis, rideH, halfLen)
			local donut = inside and spin > SPIN and speed > MIN_SPEED and math.abs(pos.Y - rideH - FLOOR_Y) < 3
			if pe then pe.Enabled = donut end
			if not st then st = { t = 0, quiet = 0 }; state[pl] = st end
			if st.pe and st.pe ~= pe and st.pe.Parent then st.pe.Enabled = false end
			st.pe = pe
			if donut then
				st.t = st.t + step
				st.quiet = 0
				local cf = chassis.CFrame
				local flat = CFrame.new(pos) * CFrame.Angles(0, math.atan2(-cf.LookVector.X, -cf.LookVector.Z), 0)
				local halfW = m:GetAttribute("HalfWidth") or math.clamp(halfLen * 0.55, 1.1, 4)
				for _, sx in ipairs({ -halfW, halfW }) do
					skid((flat * CFrame.new(sx, 0, halfLen)).Position, flat)
				end
			else
				st.quiet = st.quiet + step
				if st.quiet > 0.4 then
					if st.t >= MIN_DONA then
						local best = addScore(pl.Name, st.t)
						toast(pl, string.format("¡Dona de %.1f s!", st.t) .. (best and " · ¡MEJOR DEL SERVER!" or ""))
					end
					st.t = 0
				end
			end
		elseif st then
			if st.pe and st.pe.Parent then st.pe.Enabled = false end
			state[pl] = nil
		end
	end
end)
Players.PlayerRemoving:Connect(function(pl) state[pl] = nil end)
showBoard()
print("[BurnoutArena] lista")
