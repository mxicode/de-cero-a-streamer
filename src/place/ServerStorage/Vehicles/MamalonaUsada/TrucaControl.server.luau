--[[
  DE CERO A STREAMER - TrucaControl: makes this vehicle ready to drive when it is brought out.
  Everything is in ReplicatedStorage > Shared > Vehicle: Setup (this part), Specs (how it drives), Drive (the driving).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Setup = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Vehicle"):WaitForChild("Setup"))

local model = script.Parent
model:WaitForChild("Seat")
model:WaitForChild("Chassis")
Setup.prepare(model)
