-- Home Run Derby (server). Builds the field automatically (see BaseballField.luau).
-- Missions can listen for results:
--   game.ServerStorage.HomeRunDerbyFinished.Event:Connect(function(player, result)
--       -- result = { homeRuns, longest, outs, pitches }
--   end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

---------------------------------------------------------------- tuning
local MAX_OUTS = 10
local MAX_PITCHES = 40
local PITCH_TIME = 1.0       -- seconds from mound to plate
local SWING_WINDOW = 0.35    -- seconds early/late that still makes contact
local BALL_SIZE = 1.5
local FOUL_ANGLE = math.rad(45)

---------------------------------------------------------------- field refs
local BaseballField = require(script.Parent:WaitForChild("BaseballField"))
local field = BaseballField.getOrBuild()
local origin = field:WaitForChild("FieldOrigin")
local release = field:WaitForChild("PitchRelease")
local batterSpawn = field:WaitForChild("BatterSpawn")
local prompt = field:WaitForChild("DerbyPad"):WaitForChild("ProximityPrompt")

local FOUL = field:GetAttribute("FoulDistance") or 330
local CENTER = field:GetAttribute("CenterDistance") or 400
local FENCE_H = field:GetAttribute("FenceHeight") or 10

local function fenceRadius(a)
	return FOUL + (CENTER - FOUL) * math.cos(2 * a)
end

---------------------------------------------------------------- remotes
local remotes = Instance.new("Folder")
remotes.Name = "HomeRunDerby"
local swingRemote = Instance.new("RemoteEvent")
swingRemote.Name = "Swing"
swingRemote.Parent = remotes
local stateRemote = Instance.new("RemoteEvent")
stateRemote.Name = "State"
stateRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

local finished = Instance.new("BindableEvent")
finished.Name = "HomeRunDerbyFinished"
finished.Parent = ServerStorage

local session = nil

swingRemote.OnServerEvent:Connect(function(player)
	if session and session.player == player and session.pitching and not session.swingAt then
		session.swingAt = os.clock()
	end
end)

local function push(s, msg)
	local camPos = origin.CFrame:PointToWorldSpace(Vector3.new(-3, 9, 24))
	local lookAt = origin.CFrame:PointToWorldSpace(Vector3.new(0, 10, -70))
	stateRemote:FireClient(s.player, {
		active = true,
		hr = s.hr,
		outs = s.outs,
		maxOuts = MAX_OUTS,
		longest = s.longest,
		msg = msg,
		cam = CFrame.lookAt(camPos, lookAt),
	})
end

---------------------------------------------------------------- ball
local function newBall(userId)
	local ball = Instance.new("Part")
	ball.Name = "DerbyBall_" .. userId
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * BALL_SIZE
	ball.Color = Color3.new(1, 1, 1)
	ball.Material = Enum.Material.SmoothPlastic
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.Parent = Workspace
	return ball
end

-- returns "hr" (+ distance) | "foul" | "wall" | "inplay" | "abort"
local function fly(s, ball, hAngle, speed)
	local fair = math.abs(hAngle) <= FOUL_ANGLE
	local vA = math.rad(math.random(180, 340) / 10)
	local dirLocal = Vector3.new(
		math.sin(hAngle) * math.cos(vA),
		math.sin(vA),
		-math.cos(hAngle) * math.cos(vA)
	)
	local vel = origin.CFrame:VectorToWorldSpace(dirLocal) * speed
	local pos = ball.Position
	local g = Workspace.Gravity
	local crossed, homeRun = false, false
	local t0 = os.clock()
	local last = t0

	while s.alive and os.clock() - t0 < 12 do
		RunService.Heartbeat:Wait()
		local now = os.clock()
		local dt = math.min(now - last, 0.05)
		last = now
		vel += Vector3.new(0, -g * dt, 0)
		pos += vel * dt
		ball.Position = pos

		local rel = origin.CFrame:PointToObjectSpace(pos)
		local d = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)

		if fair and not crossed then
			local a = math.atan2(rel.X, -rel.Z)
			if d >= fenceRadius(a) then
				crossed = true
				if rel.Y >= FENCE_H + 0.5 then
					homeRun = true
				else
					return "wall"
				end
			end
		end

		if rel.Y <= 0.7 and vel.Y < 0 then
			if not fair then return "foul" end
			if homeRun then return "hr", math.round(d) end
			return "inplay"
		end
	end
	if not s.alive then return "abort" end
	return fair and "inplay" or "foul"
end

---------------------------------------------------------------- one pitch
local function runPitch(s)
	local ball = newBall(s.player.UserId)
	local startPos = release.Position
	local platePos = origin.CFrame:PointToWorldSpace(Vector3.new(0, 2.5, 0))
	local start = os.clock()
	local arrival = start + PITCH_TIME

	s.swingAt = nil
	s.pitching = true
	ball.Position = startPos

	while s.alive do
		local now = os.clock()
		if now > arrival + SWING_WINDOW then break end
		if s.swingAt and now >= arrival then break end
		ball.Position = startPos:Lerp(platePos, (now - start) / PITCH_TIME)
		RunService.Heartbeat:Wait()
	end
	s.pitching = false

	if not s.alive then ball:Destroy() return "abort" end
	if not s.swingAt then ball:Destroy() return "take" end

	local off = s.swingAt - arrival -- negative = early (pull), positive = late (opposite field)
	if math.abs(off) > SWING_WINDOW then ball:Destroy() return "miss" end

	local quality = 1 - 0.5 * (math.abs(off) / SWING_WINDOW) ^ 2
	local speed = 170 + 170 * quality
	local hAngle = math.rad(off / SWING_WINDOW * 50)

	local result, dist = fly(s, ball, hAngle, speed)
	task.delay(1.5, function() ball:Destroy() end)
	return result, dist
end

---------------------------------------------------------------- full derby
local function runDerby(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.Health > 0) then return end

	local s = { player = player, alive = true, pitching = false, hr = 0, outs = 0, pitches = 0, longest = 0 }
	session = s

	local oldSpeed, oldJumpH, oldJumpP = hum.WalkSpeed, hum.JumpHeight, hum.JumpPower
	hum.WalkSpeed = 0
	hum.JumpHeight = 0
	hum.JumpPower = 0
	local diedConn = hum.Died:Connect(function() s.alive = false end)

	local spawnPos = batterSpawn.Position
	char:PivotTo(CFrame.lookAt(spawnPos, spawnPos + origin.CFrame:VectorToWorldSpace(Vector3.new(1, 0, 0))))

	push(s, "Get ready! Click / Space / tap SWING")
	task.wait(2.5)

	while s.alive and s.outs < MAX_OUTS and s.pitches < MAX_PITCHES do
		s.pitches += 1
		local res, dist = runPitch(s)
		if res == "abort" then break end

		if res == "hr" then
			s.hr += 1
			s.longest = math.max(s.longest, dist)
			push(s, ("HOME RUN!  %d ft"):format(dist))
		elseif res == "foul" then
			push(s, "Foul ball")
		elseif res == "take" then
			push(s, "Took it...")
		elseif res == "miss" then
			s.outs += 1
			push(s, "Swing and a miss! OUT")
		elseif res == "wall" then
			s.outs += 1
			push(s, "Off the wall! OUT")
		else
			s.outs += 1
			push(s, "In play. OUT")
		end
		task.wait(2)
	end

	s.alive = false
	session = nil
	diedConn:Disconnect()

	if hum.Parent then
		hum.WalkSpeed = oldSpeed
		hum.JumpHeight = oldJumpH
		hum.JumpPower = oldJumpP
	end
	if player.Parent then
		stateRemote:FireClient(player, { active = false, hr = s.hr, longest = s.longest })
		finished:Fire(player, { homeRuns = s.hr, longest = s.longest, outs = s.outs, pitches = s.pitches })
	end
end

prompt.Triggered:Connect(function(player)
	if session then
		stateRemote:FireClient(player, { busy = true, msg = "Derby in progress, wait your turn" })
		return
	end
	task.spawn(runDerby, player)
end)

Players.PlayerRemoving:Connect(function(player)
	if session and session.player == player then
		session.alive = false
	end
end)
