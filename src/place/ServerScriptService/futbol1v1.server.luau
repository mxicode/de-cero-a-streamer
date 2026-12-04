--[[
  DE CERO A STREAMER - Futbol 1 vs 1 contra el NPC (primero a 3 goles)  -  v6 (cleaner screen + clearer goals)

  THIS IS THE SERVER HALF. It needs the second file too:
   1) ServerScriptService > Script (this file)
   2) StarterPlayer > StarterPlayerScripts > LocalScript "FutbolControls"  (DeCeroAStreamer_FutbolControls.client.lua)
  If the LocalScript is missing the stands will tell you and will NOT charge the entry fee.

  v6: smaller ball, a green/red light beam above each goal, an arrow on screen that points to the goal you
      attack, and the camera turns to face your goal at every kickoff.
  v5: cleaner player screen. During a match the client hides the game's other menus (TIENDA, MOTO, GUARDAR,
      stream HUD), shows one slim score bar, a small "who has the ball" chip, and one short message line.
      The floating 3D scoreboard is gone.

  WHAT CHANGED IN v4 (learned from other Roblox soccer games: Realistic Street Soccer, Soccer Zero, Azure Latch)
   - POSSESSION: touch the ball and it is yours. It stays in front of your feet while you run (no more falling
     behind). It stays yours until you shoot it or the opponent takes it. A loose ball (after a shot) rolls
     freely with gentle friction and whoever reaches it first picks it up.
   - ROBAR (tackle) button / E key: you lunge forward. If the opponent has the ball and is in front of you,
     you steal it and they are stunned for a moment. If you miss, you stumble (slower for a moment).
     Higher levels resist more. Cooldown 1.5 s.
   - The opponent also tackles you now (slower and less often on Novato, faster on Pro).
   - Normal Roblox camera, no jumping in the match, ball never trips you.
   - TIRAR button (phone) / F key or click (PC): tap = normal shot, hold = stronger shot, release to shoot.
     The shot goes where you are moving (or facing if you are standing still) and gently snaps to the
     goal when you are aiming roughly at it.
   - The goal you attack glows GREEN, the one you defend glows RED.
   - Hold-to-charge power uses your gym Strength too.

  TUNING: everything you will want to change is in CONFIG at the top.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local PhysicsService = game:GetService("PhysicsService")

local CONFIG = {
	-- used only if no part called "Cancha" is found
	FieldFallback = { minX = 270, maxX = 420, minZ = 214, maxZ = 290, topY = 0.3 },
	GoalLineInset = 3,       -- goal line is this far inside each end of the field
	GoalHalfWidth = 6.3,     -- half of the goal mouth (your posts are z 245.7 .. 258.3)
	GoalHeight = 7,
	GoalsToWin = 3,
	MatchSeconds = 240,      -- after this, whoever leads wins. Tied = next goal wins

	BallDrag = 0.25,         -- smooth slow-down (higher = stops sooner)
	BallFriction = 4,        -- constant slow-down in studs/s each second (higher = stops sooner)
	PickupRange = 4.4,       -- a loose ball closer than this to someone becomes theirs
	LoseRange = 7.5,         -- if the ball gets farther than this from its owner it is loose again
	DribbleLead = 3.0,       -- the ball is kept this far in front of your feet
	CarryGain = 7,           -- how tightly the ball follows your feet (lower = looser, higher = glued)
	TackleCooldown = 1.5,    -- seconds between your tackles
	TackleRange = 8,         -- how close the opponent must be for your tackle to reach
	TackleLunge = 38,        -- speed of the forward lunge
	StunTime = 0.9,          -- how long the opponent is frozen after you steal the ball
	WhiffSlow = 0.7,         -- how long you stumble (half speed) after a tackle that hits nothing
	NpcTackleRange = 5,      -- how close the NPC must be to tackle you
	AimAssist = 0.6,         -- 0 = off, 1 = full snap to goal when aiming near it

	ShotBase = 52,           -- shot power at 0 Strength (full charge)
	ShotPerStrength = 0.25,  -- extra power per Strength point
	ShotMax = 82,
	ShotCooldown = 0.5,
	StandOffsetZ = 6,        -- stands are this far outside the north sideline (min Z)

	-- The NPC is always slower than a normal player (16). Prizes are small on purpose.
	Tiers = {
		{ key = "Novato",  name = "Novato",  fee = 20,  prize = 50,  speed = 10,   reaction = 0.8, shootRange = 26, aimError = 14,  power = 38, strength = 1, stealChance = 0.95, tackleChance = 0.30, tackleCD = 5, color = Color3.fromRGB(90, 170, 90) },
		{ key = "Amateur", name = "Amateur", fee = 50,  prize = 130, speed = 12.5, reaction = 0.5, shootRange = 36, aimError = 8,   power = 48, strength = 2, stealChance = 0.80, tackleChance = 0.45, tackleCD = 3.5, color = Color3.fromRGB(230, 170, 50) },
		{ key = "Pro",     name = "Pro",     fee = 100, prize = 300, speed = 14.5, reaction = 0.3, shootRange = 46, aimError = 4.5, power = 58, strength = 3, stealChance = 0.65, tackleChance = 0.60, tackleCD = 2.5, color = Color3.fromRGB(210, 60, 60) },
	},
}

---------------------------------------------------------------------
-- Collision groups: the ball does not collide with people (script controls contact)
---------------------------------------------------------------------
pcall(function() PhysicsService:RegisterCollisionGroup("FutbolBall") end)
pcall(function() PhysicsService:RegisterCollisionGroup("FutbolPlayers") end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("FutbolBall", "FutbolPlayers", false) end)

local function setGroup(inst, group)
	if not inst then return end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then d.CollisionGroup = group end
	end
end

---------------------------------------------------------------------
-- Small helpers (feria, stream, toast, remote)
---------------------------------------------------------------------
local vEvent = ReplicatedStorage:FindFirstChild("VehicleEvent")
if not vEvent then
	vEvent = Instance.new("RemoteEvent")
	vEvent.Name = "VehicleEvent"
	vEvent.Parent = ReplicatedStorage
end
local function toast(player, text)
	if player and player.Parent then vEvent:FireClient(player, "toast", text) end
end

local fRemote = ReplicatedStorage:FindFirstChild("FutbolRemote")
if not fRemote then
	fRemote = Instance.new("RemoteEvent")
	fRemote.Name = "FutbolRemote"
	fRemote.Parent = ReplicatedStorage
end

-- messages during a match go to the small message line on the soccer screen
local function say(player, text)
	if player and player.Parent then fRemote:FireClient(player, "msg", text) end
end

local function econ(action, player, amount)
	local f = ServerStorage:FindFirstChild("Economia")
	if not f then return nil end
	local ok, res = pcall(function() return f:Invoke(action, player, amount) end)
	if ok then return res end
	return nil
end

local function stream(action, ...)
	local f = ServerStorage:FindFirstChild("Streaming")
	if not f then return nil end
	local args = { ... }
	local ok, res = pcall(function() return f:Invoke(action, table.unpack(args)) end)
	if ok then return res end
	return nil
end

---------------------------------------------------------------------
-- Field
---------------------------------------------------------------------
local function findField()
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Cancha" and d.Size.X > d.Size.Z then
			local p, s = d.Position, d.Size
			return { minX = p.X - s.X / 2, maxX = p.X + s.X / 2, minZ = p.Z - s.Z / 2, maxZ = p.Z + s.Z / 2, topY = p.Y + s.Y / 2 }
		end
	end
	warn("[Futbol1v1] no part named 'Cancha' found, using CONFIG.FieldFallback")
	return CONFIG.FieldFallback
end

local F = findField()
local cx = (F.minX + F.maxX) / 2
local cz = (F.minZ + F.maxZ) / 2
local top = F.topY
local goalL = F.minX + CONFIG.GoalLineInset -- NPC attacks this one
local goalR = F.maxX - CONFIG.GoalLineInset -- player attacks this one

local function groundAt(x, z)
	local params = RaycastParams.new()
	local res = Workspace:Raycast(Vector3.new(x, top + 25, z), Vector3.new(0, -60, 0), params)
	if res then return res.Position.Y end
	return top
end

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function hdist(a, b) return (flat(a) - flat(b)).Magnitude end

---------------------------------------------------------------------
-- Stands (one per NPC level)
---------------------------------------------------------------------
local old = Workspace:FindFirstChild("Futbol1v1")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "Futbol1v1"
folder.Parent = Workspace

local match = nil -- the match being played right now (only one field)
local startMatch -- defined below
local ready = {}  -- [player] = true once their FutbolControls LocalScript has loaded

for i, tier in ipairs(CONFIG.Tiers) do
	local x = cx + (i - 2) * 14
	local z = F.minZ - CONFIG.StandOffsetZ
	local gy = groundAt(x, z)

	local stand = Instance.new("Part")
	stand.Name = "Futbol_" .. tier.key
	stand.Anchored = true
	stand.Size = Vector3.new(4, 5, 4)
	stand.Position = Vector3.new(x, gy + 2.5, z)
	stand.Color = tier.color
	stand.Material = Enum.Material.SmoothPlastic
	stand.Parent = folder

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 70)
	bb.StudsOffset = Vector3.new(0, 4.2, 0)
	bb.MaxDistance = 70
	bb.Parent = stand
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 0.25
	lbl.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.Text = "FUTBOL 1v1  " .. tier.name .. "\nEntrada $" .. tier.fee .. "  Premio $" .. tier.prize
	lbl.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = lbl

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Jugar a 3 goles"
	prompt.ObjectText = "Futbol - " .. tier.name .. " ($" .. tier.fee .. ")"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = stand
	prompt.Triggered:Connect(function(player)
		startMatch(player, tier)
	end)
end

local exitPos = Vector3.new(cx, groundAt(cx, F.minZ - 10) + 3.5, F.minZ - 10)

---------------------------------------------------------------------
-- Match
---------------------------------------------------------------------
local function rootOf(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function updateBoard(m)
	local text
	if m.overtime then
		text = string.format("%s  %d - %d  %s   GOL DE ORO", m.player.DisplayName, m.pScore, m.nScore, m.tier.name)
	else
		local left = math.max(0, math.floor(m.endTime - os.clock()))
		text = string.format("%s  %d - %d  %s   %d:%02d", m.player.DisplayName, m.pScore, m.nScore, m.tier.name, math.floor(left / 60), left % 60)
	end
	if m.label then m.label.Text = text end
	if text ~= m.lastText then
		m.lastText = text
		fRemote:FireClient(m.player, "score", text)
	end
end

local function buildNpc(m, pos)
	local model = Instance.new("Model")
	model.Name = "Rival_" .. m.tier.key

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.Parent = model

	local function piece(name, size, offset, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Massless = true
		p.CFrame = hrp.CFrame * CFrame.new(offset)
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = hrp
		w.Part1 = p
		w.Parent = p
		return p
	end
	piece("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 0, 0), m.tier.color)
	piece("Head", Vector3.new(1.4, 1.4, 1.4), Vector3.new(0, 1.7, 0), Color3.fromRGB(235, 190, 150))
	piece("LeftLeg", Vector3.new(0.9, 2, 0.9), Vector3.new(-0.5, -2, 0), Color3.fromRGB(40, 40, 60))
	piece("RightLeg", Vector3.new(0.9, 2, 0.9), Vector3.new(0.5, -2, 0), Color3.fromRGB(40, 40, 60))

	local hum = Instance.new("Humanoid")
	hum.HipHeight = 2
	hum.WalkSpeed = m.tier.speed
	hum.RequiresNeck = false
	hum.DisplayName = "Rival " .. m.tier.name
	hum.Parent = model
	model.PrimaryPart = hrp
	model:PivotTo(CFrame.new(pos, pos - Vector3.new(1, 0, 0)))
	model.Parent = Workspace
	setGroup(model, "FutbolPlayers")
	pcall(function() hrp:SetNetworkOwner(nil) end)
	return model, hrp, hum
end

local function buildBall(pos)
	local b = Instance.new("Part")
	b.Name = "BalonFutbol"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(2.4, 2.4, 2.4)
	b.Color = Color3.fromRGB(245, 245, 245)
	b.Material = Enum.Material.SmoothPlastic
	b.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.1, 0.3, 1, 1)
	b.CollisionGroup = "FutbolBall"
	b.Position = pos
	b.Anchored = true
	b.Parent = Workspace
	return b
end

local function buildWalls(m)
	-- invisible fence so the ball and both players stay on the field
	local function wall(size, pos)
		local w = Instance.new("Part")
		w.Name = "ParedFutbol"
		w.Anchored = true
		w.Transparency = 1
		w.Size = size
		w.Position = pos
		w.CanQuery = false
		w.Parent = m.fence
	end
	local len, wid, h = F.maxX - F.minX, F.maxZ - F.minZ, 30
	wall(Vector3.new(len + 4, h, 2), Vector3.new(cx, top + h / 2, F.minZ - 1))
	wall(Vector3.new(len + 4, h, 2), Vector3.new(cx, top + h / 2, F.maxZ + 1))
	wall(Vector3.new(2, h, wid + 4), Vector3.new(F.minX - 1, top + h / 2, cz))
	wall(Vector3.new(2, h, wid + 4), Vector3.new(F.maxX + 1, top + h / 2, cz))
	wall(Vector3.new(len + 4, 2, wid + 4), Vector3.new(cx, top + h + 1, cz))
end

local function buildBoard(m)
	-- (no floating scoreboard anymore: the score is on the player's screen)
	-- colored goals so you always know where to shoot: GREEN = yours to attack, RED = yours to defend
	local function goalMark(x, color)
		local g = Instance.new("Part")
		g.Name = "MarcaPorteria"
		g.Anchored = true
		g.CanCollide = false
		g.CanQuery = false
		g.CanTouch = false
		g.Material = Enum.Material.Neon
		g.Color = color
		g.Transparency = 0.88
		g.Size = Vector3.new(CONFIG.GoalLineInset - 0.5, CONFIG.GoalHeight, CONFIG.GoalHalfWidth * 2)
		g.Position = Vector3.new(x, top + CONFIG.GoalHeight / 2, cz)
		g.Parent = m.fence
		-- tall thin beacon above the goal, visible from anywhere on the field
		local b = Instance.new("Part")
		b.Name = "FaroPorteria"
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.CanTouch = false
		b.Material = Enum.Material.Neon
		b.Color = color
		b.Transparency = 0.3
		b.Size = Vector3.new(1.2, 40, 1.2)
		b.Position = Vector3.new(x, top + CONFIG.GoalHeight + 20, cz)
		b.Parent = m.fence
	end
	goalMark(goalR + (CONFIG.GoalLineInset - 0.5) / 2, Color3.fromRGB(60, 255, 120))
	goalMark(goalL - (CONFIG.GoalLineInset - 0.5) / 2, Color3.fromRGB(255, 70, 70))
end

local function setBallFree(m, free)
	if free then
		m.ball.Anchored = false
		m.ball.AssemblyLinearVelocity = Vector3.zero
		m.ball.AssemblyAngularVelocity = Vector3.zero
		pcall(function() m.ball:SetNetworkOwner(nil) end)
	else
		m.ball.Anchored = true
	end
end

local function resetPositions(m)
	local root = rootOf(m.player)
	local gyP = top + 3.5
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(Vector3.new(cx - 25, gyP, cz), Vector3.new(cx + 25, gyP, cz))
	end
	m.npcRoot.AssemblyLinearVelocity = Vector3.zero
	m.npc:PivotTo(CFrame.new(Vector3.new(cx + 25, gyP, cz), Vector3.new(cx - 25, gyP, cz)))
	m.ball.Anchored = true
	m.ball.CFrame = CFrame.new(cx, top + 1.3, cz)
	m.owner = nil
	m.sentOwner = nil
	m.pStunUntil = 0
	m.npcStunUntil = 0
	m.slowUntil = 0
	fRemote:FireClient(m.player, "own", "none")
	fRemote:FireClient(m.player, "kickoff")
end

local function endMatch(m, result)
	if m.ended then return end
	m.ended = true
	for _, c in ipairs(m.conns) do c:Disconnect() end
	local player = m.player
	local tier = m.tier

	if result == "win" then
		local bonus = stream("mision", player, tier.prize, true, "Futbol")
		bonus = type(bonus) == "number" and bonus or 0
		econ("add", player, tier.prize + bonus)
		stream("evento", player, "victoria", tier.strength)
		toast(player, "¡GANASTE " .. m.pScore .. "-" .. m.nScore .. "! +$" .. (tier.prize + bonus))
	elseif result == "lose" then
		stream("mision", player, 0, false, "Futbol")
		stream("evento", player, "derrota", 1)
		toast(player, "Perdiste " .. m.pScore .. "-" .. m.nScore .. " contra " .. tier.name .. ". Perdiste la entrada.")
	elseif result == "cancel" then
		stream("mision", player, 0, false, "Futbol")
		toast(player, "Partido cancelado. Perdiste la entrada.")
	end
	stream("enMision", player, false)

	if player.Parent then fRemote:FireClient(player, "match", false) end

	-- give the player back normal jumping and collisions
	setGroup(player.Character, "Default")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.JumpPower = m.jumpPower or 50
		hum.JumpHeight = m.jumpHeight or 7.2
		hum.WalkSpeed = m.walkSpeed or 16
	end

	if m.npc then m.npc:Destroy() end
	if m.ball then m.ball:Destroy() end
	if m.fence then m.fence:Destroy() end

	if result ~= "left" then
		local root = rootOf(player)
		if root then root.CFrame = CFrame.new(exitPos) end
	end
	if match == m then match = nil end
end

local function onGoal(m, who)
	if m.paused or m.ended then return end
	m.paused = true
	m.ball.Anchored = true
	if who == "player" then m.pScore += 1 else m.nScore += 1 end
	updateBoard(m)
	say(m.player, who == "player" and "¡GOOOOL tuyo!" or ("Gol de " .. m.tier.name))

	if m.pScore >= CONFIG.GoalsToWin then task.delay(1.5, endMatch, m, "win") return end
	if m.nScore >= CONFIG.GoalsToWin then task.delay(1.5, endMatch, m, "lose") return end
	if m.overtime then
		task.delay(1.5, endMatch, m, who == "player" and "win" or "lose")
		return
	end

	task.delay(2.5, function()
		if m.ended then return end
		resetPositions(m)
		say(m.player, "Saque... ¡listo!")
		task.wait(1)
		if m.ended then return end
		setBallFree(m, true)
		m.lastNpcShot = os.clock()
		m.paused = false
	end)
end

-- the player's shot (charge 0..1 comes from the on-screen button / F key)
local function playerShoot(m, charge)
	if m.ended or m.paused then return end
	local now = os.clock()
	if now - m.lastShot < CONFIG.ShotCooldown then return end
	local root = rootOf(m.player)
	local hum = m.player.Character and m.player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	if hdist(m.ball.Position, root.Position) > 8 then return end

	charge = math.clamp(tonumber(charge) or 0, 0, 1)
	local dir = flat(hum.MoveDirection)
	if dir.Magnitude < 0.1 then dir = flat(root.CFrame.LookVector) end
	if dir.Magnitude < 0.01 then return end
	dir = dir.Unit

	-- aim assist: if you are aiming roughly at the goal, nudge toward it
	local toGoal = flat(Vector3.new(goalR, 0, cz) - m.ball.Position)
	if toGoal.Magnitude > 1 then
		local u = toGoal.Unit
		if dir:Dot(u) > 0.85 then
			dir = (dir * (1 - CONFIG.AimAssist) + u * CONFIG.AimAssist).Unit
		end
	end

	m.lastShot = now
	local strength = tonumber(m.player:GetAttribute("Strength")) or 0
	local maxPower = math.min(CONFIG.ShotMax, CONFIG.ShotBase + strength * CONFIG.ShotPerStrength)
	local power = maxPower * (0.5 + 0.5 * charge)
	m.ball.AssemblyLinearVelocity = dir * power + Vector3.new(0, 2 + 3 * charge, 0)
	m.owner = nil
	m.noPickupP = now + 0.35
end

---------------------------------------------------------------------
-- Possession + tackles (same idea as the Roblox soccer games: touch the ball and it is
-- yours until you shoot it or the other side takes it)
---------------------------------------------------------------------
local function updatePossession(m, now)
	local ball = m.ball
	local pr = rootOf(m.player)
	local pd = pr and hdist(ball.Position, pr.Position) or 99
	local nd = hdist(ball.Position, m.npcRoot.Position)
	if m.owner == "player" and pd > CONFIG.LoseRange then m.owner = nil end
	if m.owner == "npc" and nd > CONFIG.LoseRange then m.owner = nil end
	if m.owner == nil and ball.Position.Y < top + 4 then
		local pOK = pd <= CONFIG.PickupRange and now >= m.noPickupP
		local nOK = nd <= CONFIG.PickupRange and now >= m.noPickupN and now >= m.npcStunUntil
		if pOK and (not nOK or pd <= nd) then
			m.owner = "player"
		elseif nOK then
			m.owner = "npc"
			m.npcSince = now
		end
	end
end

-- keeps the ball in front of its owner's feet (and rolling)
local function carry(m, rootPos, vel, aim, maxSpd)
	local ball = m.ball
	local target = flat(rootPos) + aim * CONFIG.DribbleLead
	local want = vel + (target - flat(ball.Position)) * CONFIG.CarryGain
	if want.Magnitude > maxSpd then want = want.Unit * maxSpd end
	local cur = ball.AssemblyLinearVelocity
	ball.AssemblyLinearVelocity = Vector3.new(want.X, math.min(cur.Y, 2), want.Z)
	ball.AssemblyAngularVelocity = Vector3.yAxis:Cross(want) / 1.2
end

local function playerControl(m, now)
	if m.owner ~= "player" then return end
	local root = rootOf(m.player)
	local hum = m.player.Character and m.player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local vel = flat(root.AssemblyLinearVelocity)
	local aim = flat(hum.MoveDirection)
	if aim.Magnitude < 0.1 then aim = flat(root.CFrame.LookVector) end
	if aim.Magnitude < 0.01 then return end
	carry(m, root.Position, vel, aim.Unit, 50)
end

-- ROBAR: lunge forward and try to take the ball from the NPC
local function playerTackle(m)
	if m.ended or m.paused then return end
	local now = os.clock()
	if now < m.tackleReady or now < m.pStunUntil then return end
	local root = rootOf(m.player)
	local hum = m.player.Character and m.player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	m.tackleReady = now + CONFIG.TackleCooldown

	local dir = flat(hum.MoveDirection)
	if dir.Magnitude < 0.1 then dir = flat(root.CFrame.LookVector) end
	if dir.Magnitude < 0.01 then return end
	dir = dir.Unit
	-- the lunge itself is done on the player's own screen (they own their character)
	fRemote:FireClient(m.player, "lunge", dir * CONFIG.TackleLunge)

	local to = flat(m.npcRoot.Position - root.Position)
	local dist = to.Magnitude
	local inFront = dist <= CONFIG.TackleRange and (dist < 2.5 or dir:Dot(to.Unit) > 0.3)
	local ballNearNpc = hdist(m.ball.Position, m.npcRoot.Position) < 5

	if inFront and (m.owner == "npc" or (m.owner == nil and ballNearNpc)) then
		if math.random() < m.tier.stealChance then
			m.owner = "player"
			m.noPickupN = now + 1.2
			m.npcStunUntil = now + CONFIG.StunTime
			say(m.player, "¡Le quitaste el balón!")
		else
			m.slowUntil = now + 0.5
			say(m.player, m.tier.name .. " aguantó el balón.")
		end
	elseif m.owner ~= "player" then
		-- missed: you stumble for a moment
		m.slowUntil = now + CONFIG.WhiffSlow
	end
end

-- NPC: tackles you when you have the ball, shoots or dribbles when it has it (every frame)
local function npcControl(m, now)
	local t = m.tier
	local hrp, ball = m.npcRoot, m.ball
	local pr = rootOf(m.player)

	if m.owner == "player" and pr and now >= m.npcTackleReady and now >= m.npcStunUntil
		and hdist(hrp.Position, pr.Position) <= CONFIG.NpcTackleRange then
		m.npcTackleReady = now + t.tackleCD
		if math.random() < t.tackleChance then
			m.owner = "npc"
			m.npcSince = now
			m.noPickupP = now + 1.0
			m.pStunUntil = now + 0.6
			say(m.player, "¡" .. t.name .. " te quitó el balón!")
		end
		return
	end

	if m.owner ~= "npc" or now < m.npcStunUntil then return end

	local distGoal = math.abs(hrp.Position.X - goalL)
	if distGoal <= t.shootRange and now - m.npcSince >= t.reaction * 0.6 then
		m.owner = nil
		m.noPickupN = now + 0.5
		local aimZ = cz + (math.random() * 2 - 1) * t.aimError
		local dir = flat(Vector3.new(goalL, 0, aimZ) - ball.Position)
		if dir.Magnitude > 0.1 then
			ball.AssemblyLinearVelocity = dir.Unit * t.power + Vector3.new(0, 3, 0)
		end
		return
	end

	local vel = flat(hrp.AssemblyLinearVelocity)
	local dirG = flat(Vector3.new(goalL, 0, cz) - hrp.Position)
	if dirG.Magnitude < 0.1 then return end
	carry(m, hrp.Position, vel, dirG.Unit, 40)
end

-- where the NPC runs (10 times a second)
local function npcThink(m, now)
	local t = m.tier
	local hrp, hum, ball = m.npcRoot, m.npcHum, m.ball
	if now < m.npcStunUntil then
		hum.WalkSpeed = 0
		hum:MoveTo(hrp.Position)
		return
	end
	hum.WalkSpeed = t.speed
	if m.paused then hum:MoveTo(hrp.Position) return end

	-- the NPC only "sees" the ball every t.reaction seconds (slower = easier)
	if now - m.lastSee >= t.reaction then
		m.lastSee = now
		m.seenPos = ball.Position
		m.seenVel = flat(ball.AssemblyLinearVelocity)
	end
	local seen = m.seenPos or ball.Position

	local target
	if m.owner == "npc" then
		-- carry it toward the player's goal
		target = Vector3.new(goalL, hrp.Position.Y, cz)
	elseif m.owner == "player" then
		-- go after the ball carrier
		local pr = rootOf(m.player)
		target = pr and pr.Position or seen
	elseif t.key ~= "Novato" and seen.X < cx - 5 then
		-- ball on the player's half: wait near our goal, between the ball and the goal
		target = Vector3.new(goalR - 14, hrp.Position.Y, math.clamp(seen.Z, cz - 9, cz + 9))
	else
		-- loose ball: go behind it (the NPC attacks toward smaller X)
		local lead = (t.key == "Pro") and (m.seenVel or Vector3.zero) * 0.3 or Vector3.zero
		target = seen + lead
		if hdist(seen, hrp.Position) > 6 then target = target + Vector3.new(2.5, 0, 0) end
	end
	hum:MoveTo(Vector3.new(target.X, hrp.Position.Y, target.Z))
end

function startMatch(player, tier)
	if match then
		toast(player, "La cancha está ocupada, espera tu turno.")
		return
	end
	if not ready[player] then
		toast(player, "Faltan los controles de futbol (LocalScript FutbolControls). No se cobró nada.")
		return
	end
	local root = rootOf(player)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end

	local cash = econ("get", player)
	if cash == nil then
		toast(player, "Tu cuenta todavía está cargando, intenta otra vez.")
		return
	end
	if cash < tier.fee then
		toast(player, "Te faltan $" .. (tier.fee - cash) .. " para la entrada de " .. tier.name .. ".")
		return
	end
	if match then return end
	if econ("spend", player, tier.fee) ~= true then
		toast(player, "No se pudo cobrar la entrada.")
		return
	end

	local m = {
		player = player, tier = tier, pScore = 0, nScore = 0, paused = true, ended = false,
		conns = {}, lastShot = 0, lastPlayerTouch = 0, lastNpcShot = 0, lastSee = 0,
		owner = nil, npcSince = 0, noPickupP = 0, noPickupN = 0,
		tackleReady = 0, npcTackleReady = 0, pStunUntil = 0, npcStunUntil = 0, slowUntil = 0,
		walkSpeed = math.max(hum.WalkSpeed, 16), -- never start a match frozen
		endTime = os.clock() + CONFIG.MatchSeconds, overtime = false,
		jumpPower = hum.JumpPower, jumpHeight = hum.JumpHeight,
	}
	match = m
	m.fence = Instance.new("Folder")
	m.fence.Name = "PartidoFutbolActual"
	m.fence.Parent = Workspace
	buildWalls(m)
	buildBoard(m)
	m.ball = buildBall(Vector3.new(cx, top + 1.3, cz))
	m.npc, m.npcRoot, m.npcHum = buildNpc(m, Vector3.new(cx + 25, top + 3.5, cz))
	m.seenPos = m.ball.Position

	-- no jumping, and the ball does not collide with the player's body
	hum.JumpPower = 0
	hum.JumpHeight = 0
	setGroup(player.Character, "FutbolPlayers")

	stream("enMision", player, true)
	resetPositions(m)
	updateBoard(m)
	fRemote:FireClient(player, "match", true, {
		cx = cx, cz = cz, minX = F.minX, maxX = F.maxX, minZ = F.minZ, maxZ = F.maxZ, top = top, goalR = goalR, goalL = goalL,
	})

	table.insert(m.conns, hum.Died:Connect(function() endMatch(m, "cancel") end))
	table.insert(m.conns, Players.PlayerRemoving:Connect(function(p)
		if p == player then endMatch(m, "left") end
	end))

	local acc = 0
	table.insert(m.conns, RunService.Heartbeat:Connect(function(dt)
		if m.ended then return end
		local now = os.clock()
		local ball = m.ball
		local bp = ball.Position

		-- real friction on the grass so the ball slows down and stops
		if not ball.Anchored and m.owner == nil and bp.Y < top + 2.6 then
			local v = ball.AssemblyLinearVelocity
			local h = flat(v)
			local spd = h.Magnitude * math.exp(-CONFIG.BallDrag * dt) - CONFIG.BallFriction * dt
			if spd < 0.8 then
				h = Vector3.zero
			else
				h = h.Unit * spd
			end
			ball.AssemblyLinearVelocity = Vector3.new(h.X, v.Y, h.Z)
			-- spin matches the roll so the physics engine does not push it along by itself
			ball.AssemblyAngularVelocity = Vector3.yAxis:Cross(h) / 1.2
		end

		-- player wandered off the field (teleport, glitch)
		local pr = rootOf(player)
		if not pr then endMatch(m, "cancel") return end
		local pp = pr.Position
		if pp.X < F.minX - 10 or pp.X > F.maxX + 10 or pp.Z < F.minZ - 10 or pp.Z > F.maxZ + 10 or pp.Y > top + 40 then
			endMatch(m, "cancel")
			return
		end

		-- stun / stumble (the server owns WalkSpeed during the match)
		local pHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if pHum then
			local ws = m.walkSpeed
			if now < m.pStunUntil then ws = 0 elseif now < m.slowUntil then ws = m.walkSpeed * 0.5 end
			if pHum.WalkSpeed ~= ws then pHum.WalkSpeed = ws end
		end

		-- ball fell out of the world: back to the middle
		if bp.Y < top - 5 or bp.X < F.minX - 5 or bp.X > F.maxX + 5 then
			ball.CFrame = CFrame.new(cx, top + 1.3, cz)
			ball.AssemblyLinearVelocity = Vector3.zero
		end

		if not m.paused then
			-- goals: the ball is fully over the line, between the posts, under the bar
			if math.abs(bp.Z - cz) < CONFIG.GoalHalfWidth and bp.Y < top + CONFIG.GoalHeight then
				if bp.X > goalR + 1 then onGoal(m, "player") return end
				if bp.X < goalL - 1 then onGoal(m, "npc") return end
			end
			updatePossession(m, now)
			playerControl(m, now)
			npcControl(m, now)
			if m.owner ~= m.sentOwner then
				m.sentOwner = m.owner
				fRemote:FireClient(player, "own", m.owner or "none")
			end

			-- time is up
			if now >= m.endTime and not m.overtime then
				if m.pScore ~= m.nScore then
					task.spawn(endMatch, m, m.pScore > m.nScore and "win" or "lose")
					return
				end
				m.overtime = true
				say(player, "¡Empate! El próximo gol gana.")
			end
		end

		acc += dt
		if acc >= 0.1 then
			acc = 0
			npcThink(m, now)
			updateBoard(m)
		end
	end))

	-- 3, 2, 1
	task.spawn(function()
		for _, n in ipairs({ "3", "2", "1" }) do
			if m.ended then return end
			say(player, "Futbol vs " .. tier.name .. " - primero a " .. CONFIG.GoalsToWin .. ". Sale en " .. n .. "...")
			task.wait(1)
		end
		if m.ended then return end
		say(player, "¡YA! TIRAR (F) = tirar, ROBAR (E) = quitarle el balón.")
		setBallFree(m, true)
		m.lastNpcShot = os.clock()
		m.paused = false
	end)
end

---------------------------------------------------------------------
-- Messages from the player's FutbolControls LocalScript
---------------------------------------------------------------------
fRemote.OnServerEvent:Connect(function(player, kind, a)
	if kind == "ready" then
		ready[player] = true
	elseif kind == "shoot" then
		local m = match
		if m and m.player == player then playerShoot(m, a) end
	elseif kind == "tackle" then
		local m = match
		if m and m.player == player then playerTackle(m) end
	end
end)
Players.PlayerRemoving:Connect(function(p) ready[p] = nil end)

print("[Futbol1v1] v6.1 ready. Field X " .. math.floor(F.minX) .. ".." .. math.floor(F.maxX) .. "  Z " .. math.floor(F.minZ) .. ".." .. math.floor(F.maxZ))