--[[
  DE CERO A STREAMER - ArranconesCarrera (server) - made by DeCeroAStreamer_ArranconesPro
  Runs the drag races on the Arrancones Los Mochis strip: staging, start lights, false starts,
  timing at META, results on the boards and on screen, server record.
  It also takes the sand off the strip when the server starts (see below).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

---------------------------------------------------------------------
-- The dunes were 1.5 to 2 studs above the asphalt over the second half of the strip (x 792-1164), its return lane and
-- the turn between them. Real tires need the asphalt, so the sand there goes down to just below it. The sand next to
-- the strip stays and slopes down to it.
---------------------------------------------------------------------
do
	local terrain = workspace.Terrain
	local LEVEL = 0.4 -- how full the ground layer is left (its surface ends about half a stud under the asphalt)
	for _, a in ipairs({ { 792, 1164, 440, 504 }, { 792, 1164, 392, 416 }, { 1116, 1164, 416, 440 } }) do
		local ok, err = pcall(function()
			local region = Region3.new(Vector3.new(a[1], -4, a[3]), Vector3.new(a[2], 12, a[4])):ExpandToGrid(4)
			local material, fill = terrain:ReadVoxels(region, 4)
			for x = 1, material.Size.X do
				for y = 1, material.Size.Y do
					for z = 1, material.Size.Z do
						local m = material[x][y][z]
						if m ~= Enum.Material.Air and m ~= Enum.Material.Water then
							if y == 1 then
								fill[x][y][z] = math.min(fill[x][y][z], LEVEL)
							else
								material[x][y][z], fill[x][y][z] = Enum.Material.Air, 0
							end
						end
					end
				end
			end
			terrain:WriteVoxels(region, 4, material, fill)
		end)
		if not ok then warn("[Arrancones] arena en la pista: " .. tostring(err)) end
	end
end

---------------------------------------------------------------------
-- With nitro the fastest cars take off at the tire wall and fly over the net behind the finish line (14 studs high).
-- An invisible wall right behind that net, and higher, keeps them on the map.
---------------------------------------------------------------------
do
	local track = workspace:FindFirstChild("Pista_Extension", true)
	local net = track and track:FindFirstChild("Red")
	if net then
		local wall = Instance.new("Part")
		wall.Name = "RedInvisible"
		wall.Anchored, wall.CanTouch, wall.CastShadow, wall.Transparency = true, false, false, 1
		wall.Size = Vector3.new(6, 60, net.Size.Z)
		wall.Position = Vector3.new(net.Position.X + net.Size.X / 2 + 3, 30, net.Position.Z)
		wall.Parent = track
	else warn("[Arrancones] no encuentro la red del final") end
end

local START_X, FINISH_X = 456, 980
local LANES = { 451, 465, 479, 493 }
local HALF = 7
local STAGE_WAIT = 3     -- seconds the others get to line up
local AMBER_STEP = 0.5   -- seconds between ambers
local RACE_LIMIT = 35    -- seconds before a racer counts as not finished

local event = ReplicatedStorage:FindFirstChild("VehicleEvent")
if not event then
	event = Instance.new("RemoteEvent")
	event.Name = "VehicleEvent"
	event.Parent = ReplicatedStorage
end
local function toast(pl, text)
	if pl and pl.Parent then event:FireClient(pl, "toast", text) end
end

-- start lights (parts tagged ArranconesLuz with Lane + Kind)
local OFF = Color3.fromRGB(38, 38, 42)
local ON = {
	PreStage = Color3.fromRGB(255, 244, 214), Stage = Color3.fromRGB(255, 244, 214),
	Amber1 = Color3.fromRGB(255, 170, 0), Amber2 = Color3.fromRGB(255, 170, 0), Amber3 = Color3.fromRGB(255, 170, 0),
	Green = Color3.fromRGB(40, 255, 90), Red = Color3.fromRGB(255, 30, 30),
}
local lights = {}
local function addLight(p)
	local lane, kind = p:GetAttribute("Lane"), p:GetAttribute("Kind")
	if not (lane and kind) then return end
	lights[lane] = lights[lane] or {}
	lights[lane][kind] = lights[lane][kind] or {}
	table.insert(lights[lane][kind], p)
end
for _, p in ipairs(CollectionService:GetTagged("ArranconesLuz")) do addLight(p) end
local function setLight(lane, kind, on)
	local l = lights[lane]
	for _, p in ipairs((l and l[kind]) or {}) do
		p.Color = on and ON[kind] or OFF
		p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
	end
end
local function allOff()
	for lane = 1, #LANES do
		for kind in pairs(ON) do setLight(lane, kind, false) end
	end
end

-- boards (parts tagged ArranconesTablero, Lane 1-4 = lane timer at META, 0 = results board)
local boards = {}
for _, p in ipairs(CollectionService:GetTagged("ArranconesTablero")) do
	local lane = p:GetAttribute("Lane") or 0
	for _, d in ipairs(p:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "Texto" then
			boards[lane] = boards[lane] or {}
			table.insert(boards[lane], d)
		end
	end
end
local function board(lane, text)
	for _, l in ipairs(boards[lane] or {}) do l.Text = text end
end

local function fmt(t) return string.format("%.2f s", t) end
local function kmh(v) return tostring(math.floor(v + 0.5)) .. " km/h" end

-- where is this player's vehicle?
local sizeCache = setmetatable({}, { __mode = "k" })
local function racerInfo(pl)
	local ch = pl.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	if not (seat and seat:GetAttribute("IsMoped")) then return nil end
	local m = seat.Parent
	local chassis = m and (m:FindFirstChild("Chassis") or (m:IsA("Model") and m.PrimaryPart))
	if not chassis then return nil end
	local look = chassis.CFrame.LookVector
	local reach = sizeCache[m]
	if not reach then
		local cf, size = m:GetBoundingBox()
		reach = (cf.Position - chassis.Position):Dot(look) + size.Z / 2
		sizeCache[m] = reach
	end
	local v = chassis.AssemblyLinearVelocity
	return {
		model = m,
		front = chassis.Position.X + look.X * reach,
		z = chassis.Position.Z,
		lookX = look.X,
		speed = Vector3.new(v.X, 0, v.Z).Magnitude,
	}
end
local function laneOf(z)
	for i, lz in ipairs(LANES) do
		if math.abs(z - lz) <= HALF then return i end
	end
	return nil
end
local function stagedNow()
	local res = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local info = racerInfo(pl)
		if info and info.lookX > 0.8 and info.front >= START_X - 14 and info.front <= START_X + 1.5 and info.speed < 5 then
			local lane = laneOf(info.z)
			if lane and not res[lane] then res[lane] = { player = pl, model = info.model } end
		end
	end
	return res
end

local best = nil -- { name, et, spd }
local function recordText()
	if not best then return "RÉCORD: --" end
	return "RÉCORD: " .. best.name .. "  " .. fmt(best.et) .. "  " .. kmh(best.spd)
end

local state, t0 = "idle", 0
local racers = {}
local lastScan = 0

local function startIdle()
	state = "idle"
	racers = {}
	allOff()
end

local function finishRace()
	local done = {}
	for lane, r in pairs(racers) do
		if r.status == "done" then table.insert(done, r) end
	end
	table.sort(done, function(a, b) return a.et < b.et end)
	local newRecord = false
	if done[1] and (not best or done[1].et < best.et) then
		best = { name = done[1].player.Name, et = done[1].et, spd = done[1].spd }
		newRecord = true
	end
	local n = 0
	for _ in pairs(racers) do n = n + 1 end
	local lines = { "ÚLTIMA CARRERA" }
	for place, r in ipairs(done) do
		r.place = place
		table.insert(lines, place .. "°  " .. r.player.Name .. "   " .. fmt(r.et) .. "   " .. kmh(r.spd))
	end
	for lane, r in pairs(racers) do
		if r.status == "foul" then
			table.insert(lines, "SALIDA EN FALSO: " .. r.player.Name)
			board(lane, "CARRIL " .. lane .. "\nSALIDA EN FALSO")
		elseif r.status ~= "done" then
			table.insert(lines, "NO TERMINÓ: " .. r.player.Name)
			board(lane, "CARRIL " .. lane .. "\n--")
		end
	end
	table.insert(lines, recordText())
	board(0, table.concat(lines, "\n"))
	for lane, r in pairs(racers) do
		local msg
		if r.status == "done" then
			if n == 1 then
				msg = "Tu tiempo: " .. fmt(r.et) .. " · " .. kmh(r.spd)
			elseif r.place == 1 then
				msg = "¡GANASTE! " .. fmt(r.et) .. " · " .. kmh(r.spd)
			else
				msg = r.place .. "° lugar · " .. fmt(r.et) .. " (+" .. string.format("%.2f", r.et - done[1].et) .. ")"
			end
			if newRecord and r.place == 1 then msg = msg .. " · ¡NUEVO RÉCORD!" end
		elseif r.status == "foul" then
			msg = "Salida en falso: te adelantaste a la verde."
		else
			msg = "No terminaste la carrera."
		end
		toast(r.player, msg)
	end
	state, t0 = "results", os.clock()
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if state == "idle" or state == "staging" then
		if now - lastScan < 0.15 then return end
		lastScan = now
		local staged = stagedNow()
		if state == "idle" then
			for lane = 1, #LANES do setLight(lane, "Stage", staged[lane] ~= nil); setLight(lane, "PreStage", staged[lane] ~= nil) end
			if next(staged) then
				state, t0 = "staging", now
				racers = {}
				for lane, s in pairs(staged) do
					racers[lane] = { player = s.player, model = s.model, status = "staged" }
					toast(s.player, "¡En posición, carril " .. lane .. "! Espera la luz verde.")
				end
			end
		else
			-- new racers can still line up; racers that roll away are dropped
			for lane, s in pairs(staged) do
				if not racers[lane] then
					racers[lane] = { player = s.player, model = s.model, status = "staged" }
					toast(s.player, "¡En posición, carril " .. lane .. "! Espera la luz verde.")
					t0 = math.max(t0, now - (STAGE_WAIT - 1.5))
				end
			end
			for lane, r in pairs(racers) do
				if not staged[lane] or staged[lane].player ~= r.player then racers[lane] = nil end
			end
			for lane = 1, #LANES do setLight(lane, "Stage", racers[lane] ~= nil); setLight(lane, "PreStage", racers[lane] ~= nil) end
			if not next(racers) then startIdle() return end
			if now - t0 >= STAGE_WAIT then
				state, t0 = "tree", now
				for lane = 1, #LANES do board(lane, racers[lane] and ("CARRIL " .. lane .. "\n" .. racers[lane].player.Name) or ("CARRIL " .. lane)) end
			end
		end
	elseif state == "tree" then
		local t = now - t0
		for lane, r in pairs(racers) do
			if r.status == "staged" then
				local info = racerInfo(r.player)
				if not info or info.model ~= r.model then
					r.status = "dnf"
				elseif info.front > START_X + 2.5 then
					r.status = "foul"
					setLight(lane, "Red", true)
					setLight(lane, "Stage", false)
				end
			end
			if r.status == "staged" then
				setLight(lane, "Amber1", t >= 0)
				setLight(lane, "Amber2", t >= AMBER_STEP)
				setLight(lane, "Amber3", t >= AMBER_STEP * 2)
			end
		end
		if t >= AMBER_STEP * 3 then
			local any = false
			for lane, r in pairs(racers) do
				setLight(lane, "Amber1", false); setLight(lane, "Amber2", false); setLight(lane, "Amber3", false)
				if r.status == "staged" then
					r.status = "run"
					local info = racerInfo(r.player)
					r.lastX, r.lastT = info and info.front or START_X, now
					setLight(lane, "Green", true)
					any = true
				end
			end
			state, t0 = "race", now
			if not any then finishRace() end
		end
	elseif state == "race" then
		local running = false
		for lane, r in pairs(racers) do
			if r.status == "run" then
				local info = racerInfo(r.player)
				if not info or info.model ~= r.model or now - t0 > RACE_LIMIT then
					r.status = "dnf"
				elseif info.front >= FINISH_X then
					local f = 1
					if info.front > r.lastX then f = math.clamp((FINISH_X - r.lastX) / (info.front - r.lastX), 0, 1) end
					r.et = (r.lastT + (now - r.lastT) * f) - t0
					r.spd = info.speed
					r.status = "done"
					setLight(lane, "Green", false)
					board(lane, "CARRIL " .. lane .. "\n" .. fmt(r.et) .. "  " .. kmh(r.spd))
				else
					r.lastX, r.lastT = info.front, now
					running = true
				end
			end
		end
		if not running then finishRace() end
	elseif state == "results" then
		if now - t0 > 4 then startIdle() end
	end
end)

allOff()
for lane = 1, #LANES do board(lane, "CARRIL " .. lane) end
board(0, "ARRANCONES LOS MOCHIS\nPara correr: párate en la línea de SALIDA\ny espera la luz verde.\n" .. recordText())
print("[Arrancones] carreras listas")
