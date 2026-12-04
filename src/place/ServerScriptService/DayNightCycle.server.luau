-- DE CERO A STREAMER - DayNightCycle (server). Made by Quality Pass 1.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DAY_MINUTES, NIGHT_MINUTES = 14, 6   -- real minutes for 06:00-18:00 and 18:00-06:00
local NIGHT_START, NIGHT_END = 18.4, 6.1
local WINDOW_LIT_CHANCE = 0.65

local function c3(r, g, b) return Color3.fromRGB(r, g, b) end
Lighting.ClockTime = script:GetAttribute("StartClock") or 15.5

-- keyframes: clock, ambient, outdoorAmbient, brightness, atmColor, atmDecay, atmDensity, tint, exposure
local K = {
	{ 0,    c3(30, 34, 52),  c3(52, 58, 84),   0.6, c3(70, 80, 110),  c3(40, 46, 70),   0.36, c3(200, 214, 255), 0.0 },
	{ 5.2,  c3(34, 36, 54),  c3(60, 62, 90),   0.7, c3(90, 90, 120),  c3(50, 54, 80),   0.36, c3(210, 214, 255), 0.0 },
	{ 6.3,  c3(90, 66, 58),  c3(170, 120, 100), 1.6, c3(240, 170, 130), c3(150, 110, 120), 0.38, c3(255, 226, 205), 0.1 },
	{ 8,    c3(76, 66, 60),  c3(146, 128, 112), 2.5, c3(214, 190, 162), c3(118, 122, 136), 0.32, c3(255, 246, 236), 0.05 },
	{ 12,   c3(72, 64, 60),  c3(138, 124, 112), 2.9, c3(206, 186, 160), c3(110, 118, 132), 0.3,  c3(255, 250, 242), 0.0 },
	{ 16.5, c3(80, 66, 58),  c3(150, 126, 106), 2.7, c3(222, 188, 150), c3(122, 116, 126), 0.31, c3(255, 244, 228), 0.05 },
	{ 18,   c3(100, 64, 54), c3(186, 118, 92),  1.8, c3(250, 160, 110), c3(160, 96, 104),  0.38, c3(255, 214, 186), 0.15 },
	{ 19.2, c3(46, 40, 62),  c3(84, 70, 104),   0.9, c3(130, 100, 140), c3(70, 60, 96),    0.37, c3(226, 214, 255), 0.05 },
	{ 24,   c3(30, 34, 52),  c3(52, 58, 84),   0.6, c3(70, 80, 110),  c3(40, 46, 70),   0.36, c3(200, 214, 255), 0.0 },
}
local function lerpKey(t)
	for i = 1, #K - 1 do
		local a, b = K[i], K[i + 1]
		if t >= a[1] and t <= b[1] then
			local f = (t - a[1]) / (b[1] - a[1])
			local out = {}
			for j = 2, 9 do
				if typeof(a[j]) == "Color3" then out[j] = a[j]:Lerp(b[j], f) else out[j] = a[j] + (b[j] - a[j]) * f end
			end
			return out
		end
	end
	return { nil, K[1][2], K[1][3], K[1][4], K[1][5], K[1][6], K[1][7], K[1][8], K[1][9] }
end

-- collect things that react to night
local LAMP_NAMES = { Lamp = true, Lampara = true, Globe = true, Foco = true, Farolito = true, FarolReja = true,
	Reflector = true, Reflectores = true, LuzCalida = true, LuzLinea = true, NeonEntrada = true, Luz = true,
	Lampara1 = true, Bulb = true, LampHead = true, StreetLamp = true }
local WINDOW_NAMES = { Ventana = true, Ventana2 = true, VentanaAlta = true, VentanaBaja = true, Vitrina = true,
	Vidrio = true, Vidrio1 = true, Vidrio2 = true, Escaparate = true, AltoVidrio = true, Ventanal = true,
	MuroCortina = true, TiendaVidrio = true, OfficeWindows = true, Windows = true, Window = true, Glass = true }
local lamps, windows, lights = {}, {}, {}
local map = Workspace:WaitForChild("Map", 30)
if map then
	local rng = Random.new(77)
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("Light") then
			if d.Enabled and not d:GetAttribute("AlwaysOn") then table.insert(lights, d) end
		elseif d:IsA("BasePart") then
			if LAMP_NAMES[d.Name] and d.Material == Enum.Material.Neon then
				table.insert(lamps, { part = d, color = d.Color })
			elseif WINDOW_NAMES[d.Name] and not d:GetAttribute("SeeThrough") and rng:NextNumber() < WINDOW_LIT_CHANCE then
				table.insert(windows, { part = d, color = d.Color, material = d.Material, transparency = d.Transparency })
			end
		end
	end
end
local WARM = { c3(255, 196, 120), c3(255, 214, 160), c3(255, 180, 110), c3(220, 230, 255) }

local isNight = nil
local function setNight(night)
	if night == isNight then return end
	isNight = night
	Lighting:SetAttribute("IsNight", night)
	for _, l in ipairs(lights) do if l.Parent then l.Enabled = night end end
	for _, e in ipairs(lamps) do
		local p = e.part
		if p.Parent then
			if night then p.Material = Enum.Material.Neon; p.Color = e.color
			else p.Material = Enum.Material.SmoothPlastic; p.Color = e.color:Lerp(Color3.new(0.85, 0.85, 0.85), 0.6) end
		end
	end
	for i, e in ipairs(windows) do
		local p = e.part
		if p.Parent then
			if night then
				p.Material = Enum.Material.Neon
				p.Color = WARM[(i % #WARM) + 1]:Lerp(Color3.new(0, 0, 0), 0.35)
				p.Transparency = 0
			else
				p.Material = e.material; p.Color = e.color; p.Transparency = e.transparency
			end
		end
	end
end

local atm = Lighting:FindFirstChildOfClass("Atmosphere")
local cc = Lighting:FindFirstChild("DCS_ColorCorrection")
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	local t = Lighting.ClockTime
	local day = t >= 6 and t < 18
	local rate = day and (12 / (DAY_MINUTES * 60)) or (12 / (NIGHT_MINUTES * 60))
	Lighting.ClockTime = (t + rate * dt) % 24
	acc = acc + dt
	if acc < 0.5 then return end
	acc = 0
	t = Lighting.ClockTime
	local v = lerpKey(t)
	Lighting.Ambient = v[2]
	Lighting.OutdoorAmbient = v[3]
	Lighting.Brightness = v[4]
	Lighting.ExposureCompensation = v[9]
	if atm then atm.Color = v[5]; atm.Decay = v[6]; atm.Density = v[7] end
	if cc then cc.TintColor = v[8] end
	setNight(t >= NIGHT_START or t < NIGHT_END)
end)
print("[DeCero] Day/night cycle running: " .. #lights .. " lights, " .. #lamps .. " lamps, " .. #windows .. " windows")
