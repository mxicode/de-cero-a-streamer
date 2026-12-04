-- DE CERO A STREAMER - TrafficSignals (server). Made by Quality Pass 2.
local CollectionService = game:GetService("CollectionService")
local GREEN, YELLOW, ALLRED = 14, 3, 1.5
local OFF = Color3.fromRGB(40, 40, 40)
local function set(axis, light)
	for _, lamp in ipairs(CollectionService:GetTagged("SignalLamp")) do
		if lamp:GetAttribute("Axis") == axis then
			local on = lamp:GetAttribute("Light") == light
			lamp.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
			lamp.Color = on and lamp:GetAttribute("OnColor") or OFF
		end
	end
end
set("x", "R"); set("z", "R")
while true do
	set("x", "G"); set("z", "R"); task.wait(GREEN)
	set("x", "Y"); task.wait(YELLOW)
	set("x", "R"); task.wait(ALLRED)
	set("z", "G"); task.wait(GREEN)
	set("z", "Y"); task.wait(YELLOW)
	set("z", "R"); task.wait(ALLRED)
end
