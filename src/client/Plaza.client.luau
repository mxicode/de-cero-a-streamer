--[[
  DE CERO A STREAMER - The plaza of Los Mochis on this phone: music, water, flag, horses, bell and what people do there
  (Shared/Plazuela/Ambiente), and the five boards (Shared/Plazuela/Tablero). Map: map-edits/022_plaza.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local map = Workspace:WaitForChild("Map", 60)
if not (map and map:GetAttribute("PlazaMochis") == true) then return end -- (a map without the plaza)
local Plazuela = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Plazuela")
local Ambiente, Tablero = require(Plazuela:WaitForChild("Ambiente")), require(Plazuela:WaitForChild("Tablero"))
local player = Players.LocalPlayer

local ambiente = Ambiente.new()
RunService.Heartbeat:Connect(function(dt)
	local camera = Workspace.CurrentCamera
	if camera then ambiente:update(math.min(dt, 0.1), Workspace:GetServerTimeNow(), camera.CFrame.Position) end
end)

-- the boards: written on while one is near enough to read them
local NEAR = 210
local gui = Instance.new("Folder")
gui.Name = "PlazaTableros"
gui.Parent = player:WaitForChild("PlayerGui")
local boards = {}
task.spawn(function()
	while true do
		local camera = Workspace.CurrentCamera
		local eye = camera and camera.CFrame.Position
		local there = {}
		for _, p in ipairs(CollectionService:GetTagged("PlazaViva")) do
			if eye and p:GetAttribute("Lista") and (p.Position - eye).Magnitude < NEAR then
				there[p] = true
				boards[p] = boards[p] or Tablero.wall(p, gui)
				if boards[p] then boards[p]:update(player.UserId) end
			end
		end
		for p, b in pairs(boards) do
			if not there[p] then
				b.gui:Destroy()
				boards[p] = nil
			end
		end
		task.wait(1)
	end
end)

-- what somebody does there
local remote = ReplicatedStorage:WaitForChild("PlazaRemote", 60)
if not remote then return end
remote.OnClientEvent:Connect(function(what, d)
	if type(d) ~= "table" then return end
	if what == "vela" then ambiente:candle()
	elseif what == "moneda" then
		local who = Players:GetPlayerByUserId(tonumber(d.i) or 0)
		local body = who and who.Character
		local hand = body and (body:FindFirstChild("RightHand") or body:FindFirstChild("Right Arm") or body:FindFirstChild("HumanoidRootPart"))
		if hand then ambiente:coin(hand.Position) end
	elseif what == "dono" then ambiente:given(tonumber(d.r) or 0) end
end)
