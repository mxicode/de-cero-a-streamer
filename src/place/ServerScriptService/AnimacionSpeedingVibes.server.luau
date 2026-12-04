--[[
  DE CERO A STREAMER - AnimacionSpeedingVibes (server) v1
  Made by DeCeroAStreamer_SpeedingVibesPlus (it puts this Script in ServerScriptService for you).
  - Showroom turntables turn the trucks slowly (models tagged SV_Gira).
  - The inflatable tube men at the dealer lot dance (models tagged SV_Bailarin).
]]
local CollectionService = game:GetService("CollectionService")

local RATE = math.rad(8) -- turntable degrees per second
local STEP = 0.05

-- tube men: remember each segment's size once, then rebuild the wavy chain every step
local dancers = {}
local function setupDancer(m)
	if dancers[m] then return end
	local segs, arms = {}, {}
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local i = p:GetAttribute("Seg")
			if i then segs[i] = p end
			local a = p:GetAttribute("Brazo")
			if a then table.insert(arms, p) end
		end
	end
	local base = m:GetAttribute("Base")
	if not base or #segs == 0 then return end
	dancers[m] = { segs = segs, arms = arms, base = CFrame.new(base) * CFrame.Angles(0, math.rad(m:GetAttribute("Yaw") or 0), 0), seed = math.random() * 10 }
end

local t = 0
while true do
	t = t + STEP
	for _, m in ipairs(CollectionService:GetTagged("SV_Gira")) do
		if m:IsA("Model") and m.Parent then
			m:PivotTo(m:GetPivot() * CFrame.Angles(0, RATE * STEP, 0))
		end
	end
	for _, m in ipairs(CollectionService:GetTagged("SV_Bailarin")) do
		if m.Parent then setupDancer(m) end
		local d = dancers[m]
		if d then
			local cf = d.base
			for i, p in ipairs(d.segs) do
				local a = math.sin(t * 4.2 + d.seed + i * 0.9) * (0.12 + i * 0.05)
				local b = math.cos(t * 3.1 + d.seed + i * 0.7) * (0.06 + i * 0.03)
				cf = cf * CFrame.Angles(b, 0, a)
				p.CFrame = cf * CFrame.new(0, p.Size.Y / 2, 0)
				cf = cf * CFrame.new(0, p.Size.Y, 0)
				if i == 2 then
					for k, arm in ipairs(d.arms) do
						local side = (k == 1) and -1 or 1
						local swing = math.sin(t * 6 + d.seed + k) * 0.9
						arm.CFrame = cf * CFrame.new(side * 0.9, -0.5, 0) * CFrame.Angles(0, 0, side * (1.2 + swing)) * CFrame.new(0, arm.Size.Y / 2, 0)
					end
				end
			end
		end
	end
	task.wait(STEP)
end
