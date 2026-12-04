--[[
  DE CERO A STREAMER - Fuentes Danzantes (client)
  Runs the water show in the Los Mochis park on every player's device, in sync (server clock).
  Made by DeCeroAStreamer_FuentesDanzantes. Tune it here:
]]
local CONFIG = {
	Period = 240,        -- a show starts every 4 minutes (seconds)
	ShowLength = 100,    -- each show lasts 100 seconds
	MusicId = "",        -- paste an audio id here (e.g. "rbxassetid://123456") to play music with the show
	ViewDistance = 500,  -- only animates when you are this close (saves battery on phones)
}

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local map = workspace:WaitForChild("Map")
local mochis = map:WaitForChild("LosMochis_v4")
local park = mochis:WaitForChild("5_Parque")
local root = park:WaitForChild("FuenteShow")

local jets, mists, signs = {}, {}, {}
local function scan()
	table.clear(jets); table.clear(mists); table.clear(signs)
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") and p.Name == "Chorro" then
			table.insert(jets, {
				part = p,
				kind = p:GetAttribute("Kind") or "Oar",
				side = p:GetAttribute("Side") or 1,
				line = p:GetAttribute("Line") or 1,
				u = p:GetAttribute("U") or 0,
				base = p:GetAttribute("Base") or p.Position,
				w = p:GetAttribute("W") or 0.8,
				max = p:GetAttribute("MaxH") or 10,
			})
			local pe = p:FindFirstChildOfClass("ParticleEmitter")
			if pe then mists[p] = pe end
		elseif p:IsA("TextLabel") and p.Name == "Cuenta" then
			table.insert(signs, p)
		end
	end
end
scan()

local music = root:FindFirstChild("Musica")
if music and CONFIG.MusicId ~= "" then music.SoundId = CONFIG.MusicId end

local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
local function smooth(x) x = clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function burst(x)
	if x < 0 then return 0 end
	if x < 0.35 then return x / 0.35 end
	return math.max(0, 1 - (x - 0.35) / 1.4)
end

-- the choreography: returns height (0..1 of max) and lean angle for one jet at show time s
local function choreo(j, s, t)
	local u, side, line, kind = j.u, j.side, j.line, j.kind
	local inner = (line == 2) and 1 or -1 -- which oarsman line in this half
	if s == nil then
		-- idle: gentle bubbling between shows
		if kind == "Oar" then return 0.08 + 0.04 * math.sin(t * 2 + u * 8 + side), 0 end
		return 0, 0
	end
	if s < 10 then -- intro: oarsmen rise in a ripple from the bridge outwards
		if kind == "Oar" then return 0.5 * smooth((s - u * 6) / 1.5), 0 end
		return 0, 0
	elseif s < 28 then -- sweep: the lines bow left and right together, mirrored on both halves
		local k = s - 10
		if kind == "Oar" then return 0.7 + 0.2 * math.sin(k * 3 + u * 2), side * 0.5 * math.sin(k * 1.4) end
		if kind == "Shooter" then return (k > 12) and 0.35 * smooth((k - 12) / 2) or 0, side * 0.2 * math.sin(k * 1.4) end
		return 0, 0
	elseif s < 44 then -- chase: shooters fire one after another down the lake
		local k = s - 28
		if kind == "Oar" then return 0.3 + 0.1 * math.sin(k * 4 + u * 10), 0 end
		if kind == "Shooter" then
			local ph = (k * 0.9 - u) % 1
			return (ph < 0.18) and (0.9 * math.sin(ph / 0.18 * math.pi)) or 0.05, 0
		end
		return 0, 0
	elseif s < 60 then -- wave: a sine wave runs along every line
		local k = s - 44
		local wv = math.sin(k * 2.6 - u * 10 + (side > 0 and 1.2 or 0))
		if kind == "Oar" then return 0.5 + 0.4 * wv, 0.15 * wv * side end
		if kind == "Shooter" then return 0.45 + 0.4 * wv, 0 end
		return 0, 0
	elseif s < 74 then -- crossfire: neighbouring lines lean into each other and cross
		local k = s - 60
		if kind == "Oar" then return 0.85, inner * 0.6 * math.sin(k * 1.8 + u * 3) end
		if kind == "Shooter" then return 0.5 + 0.3 * math.sin(k * 3), 0 end
		return 0, 0
	elseif s < 86 then -- build up: everything climbs to full height
		local k = (s - 74) / 12
		if kind == "Oar" then return 0.6 + 0.4 * smooth(k), side * 0.25 * (1 - k) * math.sin(s * 3) end
		if kind == "Shooter" then return 0.3 + 0.7 * smooth(k), 0 end
		return 0.15 * smooth(k), 0
	elseif s < 96 then -- finale: super shooters blast 4 times, everything at full
		local k = s - 86
		if kind == "Super" then
			local b = math.max(burst(k), burst(k - 2), burst(k - 4.2), burst(k - 6.5), burst(k - 7.2))
			return 0.1 + 0.9 * b, 0
		end
		return 1, 0
	else -- decay back to idle
		local k = 1 - (s - 96) / 4
		if kind == "Oar" then return math.max(0.08, k), 0 end
		return math.max(0, k * 0.6), 0
	end
end

local wasNight = nil
local function setLook(night)
	for _, j in ipairs(jets) do
		j.part.Material = night and Enum.Material.Neon or Enum.Material.SmoothPlastic
		j.part.Color = night and Color3.fromRGB(235, 245, 255) or Color3.fromRGB(215, 235, 250)
	end
end

local lastSign = 0
local playing = false
RunService.Heartbeat:Connect(function()
	local t = workspace:GetServerTimeNow()
	local cyc = t % CONFIG.Period
	local s = (cyc < CONFIG.ShowLength) and cyc or nil

	-- countdown signs
	if t - lastSign > 0.5 then
		lastSign = t
		local text
		if s then text = "¡SHOW EN CURSO!" else
			local left = math.floor(CONFIG.Period - cyc)
			text = string.format("PRÓXIMO SHOW  %d:%02d", math.floor(left / 60), left % 60)
		end
		for _, l in ipairs(signs) do l.Text = text end
	end

	-- music
	if music and music.SoundId ~= "" then
		if s and not playing then playing = true; music.TimePosition = s; music:Play()
		elseif not s and playing then playing = false; music:Stop() end
	end

	local cam = workspace.CurrentCamera
	local root0 = jets[1] and jets[1].base
	if cam and root0 and (cam.CFrame.Position - root0).Magnitude > CONFIG.ViewDistance then return end

	local night = Lighting.ClockTime >= 18.5 or Lighting.ClockTime < 6
	if night ~= wasNight then wasNight = night; setLook(night) end

	for _, j in ipairs(jets) do
		local f, lean = choreo(j, s, t)
		local h = math.max(0.05, f * j.max)
		local p = j.part
		if h < 0.2 then
			p.Transparency = 1
		else
			p.Transparency = night and 0.15 or 0.3
		end
		p.Size = Vector3.new(h, j.w, j.w)
		p.CFrame = CFrame.new(j.base) * CFrame.Angles(0, 0, lean) * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
		local pe = mists[p]
		if pe then pe.Rate = (h > j.max * 0.3) and 60 or 0 end
	end
end)
