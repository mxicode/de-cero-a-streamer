--[[
  DE CERO A STREAMER - everybody who stands around in the game moves: src/shared/Gente/Gente.luau says how.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Gente = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Gente"):WaitForChild("Gente"))
local gente = Gente.new()
local player = Players.LocalPlayer

RunService.Heartbeat:Connect(function(dt)
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- (whoever races past is not greeted)
	local me = root and root.AssemblyLinearVelocity.Magnitude < 22 and root.Position or nil
	gente:update(dt, Workspace:GetServerTimeNow(), camera.CFrame.Position, camera.CFrame.LookVector, me)
end)
