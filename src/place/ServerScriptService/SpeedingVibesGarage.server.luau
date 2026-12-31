--[[
  DE CERO A STREAMER - Speeding Vibes Garage (server) v7
  v7: the horse runs with whatever the player's motorcycle has installed (Motor, Turbo, nitro level): the same numbers, so it
      is always exactly as fast and as strong. Nothing is sold for the horse itself, and nothing is bolted on it.
  v6: every vehicle comes with nitro, the motorcycle too, and the nitro has levels: 1 is the one it comes with, 2 and 3 are
      sold here, and Chuy's is the strongest. What each level does to each kind of vehicle is in Specs (NITRO), and so are
      the top speeds and launches they come with (STOCK).
  v5: every car comes with nitro. The flames come out of each car's own exhaust (EXHAUSTS); drawing them, and everything
      else about the nitro, happens on the players' devices (Nitro, Physics and Effects in Vehicle).
      The pipes sold here sit on that exhaust (they used to float behind the car).
  v4: new cars: Toro V12, Pony GT3, Resortera, Razer XP, and La Mamalona (was "Raptor") + Mamalona Usada.
      Expensive cars pay more for upgrades (Toro 1.6x, Pony 1.4x, Resortera 0.8x, Razer XP 0.6x).
  v3: CHUY'S MODS (only sold at the Los Mochis taller, marked "ilegal" for future missions):
      Nitro casero, Escape directo (petardea y echa flama), Polarizado, Estrobos, Corneta musical, Bocinas.
      Each vehicle carries an "Ilegal" attribute = how many of these it has installed.
  v2: also runs the Los Mochis Speeding Vibes TALLER (Chuy): counter = talk to Chuy, install spots with
      no lift (the pit + the jack bay, Chuy works on it), half the McAllen prices.
  Made by DeCeroAStreamer_GarageSetup (it puts this Script in ServerScriptService for you).

  HOW IT WORKS
  - Walk up to the CAJA counter in the garage shop -> the shop opens (GarageUI LocalScript).
  - Buy upgrades for any vehicle (Raptor, Moto, Razer, Canam, Cuatrimoto, Arenero). Paid with feria.
  - What you buy waits as "pendiente" until you drive THAT vehicle onto a BAHÍA lift and stop:
    the lift goes up, 3 seconds of work, and it comes down upgraded.
  - Upgrades are saved per vehicle and come back every time you take that vehicle out.
  - Feria comes from the Mission System (v4.3+) through ServerStorage > Economia.

  ADDING A NEW CAR LATER: add it to VEHICLES below (key = its VehicleName / RentalKind attribute) with a price
  multiplier and the upgrades it can take, to EXHAUSTS, and to STOCK in Specs (top speed, launch, kind of nitro).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Specs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Vehicle"):WaitForChild("Specs"))

---------------------------------------------------------------------
-- CATALOG (prices are for the Raptor; other vehicles use their multiplier)
---------------------------------------------------------------------
local ITEMS = {
	-- performance
	{ id = "Motor", tab = "perf", name = "Motor", desc = "Más velocidad máxima", levels = { 1500, 4000, 9000 }, speed = { 0.10, 0.20, 0.33 } },
	{ id = "Turbo", tab = "perf", name = "Turbo", desc = "Arranque más rápido", levels = { 2000, 5000 }, accel = { 0.25, 0.55 } },
	-- (comes = the levels every vehicle comes with: what is sold here are levels 2 and 3)
	{ id = "Nitro", tab = "perf", name = "Nitro", desc = "Más velocidad y más tiempo, y se llena más rápido", comes = 1, levels = { 6000, 10000 } },
	{ id = "Llantas", tab = "perf", name = "Llantas todo terreno", desc = "Más agarre en arena y dunas, gira mejor", levels = { 1500 } },
	{ id = "Suspension", tab = "perf", name = "Suspensión / lift kit", desc = "Más alta, pasa mejor los brincos", levels = { 2500 } },
	-- style
	{ id = "Wrap", tab = "style", name = "Wrap", desc = "Color nuevo para la carrocería", choice = true, price = 750,
		options = {
			{ id = "Rojo", color = { 196, 48, 44 } }, { id = "Negro", color = { 22, 22, 24 } }, { id = "Blanco", color = { 240, 240, 236 } },
			{ id = "Gris", color = { 128, 132, 140 } }, { id = "Azul", color = { 30, 90, 220 } }, { id = "Verde", color = { 40, 150, 70 } },
			{ id = "Naranja", color = { 240, 120, 30 } }, { id = "Morado", color = { 120, 60, 170 } },
		} },
	{ id = "Rines", tab = "style", name = "Rines", desc = "Rines nuevos", choice = true, price = 1000,
		options = {
			{ id = "Cromo", color = { 205, 205, 212 }, metal = true }, { id = "Negro", color = { 25, 25, 28 } },
			{ id = "Dorado", color = { 220, 180, 60 }, metal = true }, { id = "Rojo", color = { 196, 48, 44 } },
		} },
	{ id = "Neon", tab = "style", name = "Neon", desc = "Luz neón debajo del vehículo (underglow)", choice = true, price = 1250,
		options = {
			{ id = "Azul", color = { 40, 120, 255 } }, { id = "Rosa", color = { 255, 60, 200 } }, { id = "Verde", color = { 50, 255, 120 } },
			{ id = "Rojo", color = { 255, 40, 40 } }, { id = "Morado", color = { 160, 70, 255 } },
		} },
	{ id = "Aleron", tab = "style", name = "Alerón", desc = "Alerón negro atrás", levels = { 1000 } },
	{ id = "Escape", tab = "style", name = "Escape deportivo", desc = "Puntas cromadas y más flama con el nitro", levels = { 1000 } },
	-- Chuy's mods: only at the Los Mochis taller ("only"), marked illegal
	{ id = "NitroCasero", tab = "chuy", only = "Mochis", ilegal = true, name = "Nitro casero", desc = "El más fuerte y el que más rápido se llena... pero a veces se calienta el motor", levels = { 7000 } },
	{ id = "EscapeDirecto", tab = "chuy", only = "Mochis", ilegal = true, name = "Escape directo", desc = "Petardea y echa flamazos cuando sueltas el acelerador", levels = { 2000 } },
	{ id = "Polarizado", tab = "chuy", only = "Mochis", ilegal = true, name = "Polarizado 100%", desc = "Vidrios negros, nadie ve quién maneja", levels = { 1500 } },
	{ id = "Estrobos", tab = "chuy", only = "Mochis", ilegal = true, name = "Estrobos", desc = "Luces roja, azul y blanca (botón LUCES / L)", levels = { 2000 } },
	{ id = "Corneta", tab = "chuy", only = "Mochis", ilegal = true, name = "Corneta musical", desc = "Toca La Cucaracha (botón CORNETA / tecla H)", levels = { 1500 } },
	{ id = "Bocinas", tab = "chuy", only = "Mochis", ilegal = true, name = "Bocinas en la caja", desc = "Sonido y luces en la caja (botón MÚSICA / M)", levels = { 4000 } },
}
-- the songs / sounds (change these IDs to any sound you own or got from the Creator Store)
local CORNETA_SOUND = "rbxasset://sounds/electronicpingshort.wav" -- one tone, the script plays the melody with it
local BOCINAS_MUSIC_ID = "" -- e.g. "rbxassetid://1234567890" (a song you have the rights to); empty = lights + bass only
local PETARDO_SOUND = "" -- optional pop sound for the straight pipes
local ITEM = {}
for _, it in ipairs(ITEMS) do ITEM[it.id] = it end

local ALL = { "Motor", "Turbo", "Nitro", "Llantas", "Suspension", "Wrap", "Rines", "Neon", "Aleron", "Escape",
	"NitroCasero", "EscapeDirecto", "Polarizado", "Estrobos", "Corneta", "Bocinas" }
local NOBED = {}
for _, id in ipairs(ALL) do if id ~= "Bocinas" then table.insert(NOBED, id) end end
-- (their top speed, launch and nitro: Specs)
local VEHICLES = {
	{ key = "Raptor", name = "Mamalona", mult = 1.0, lift = 1.0, items = ALL },
	{ key = "MamalonaUsada", name = "Mamalona Usada", mult = 1.0, lift = 1.0, items = ALL },
	{ key = "Toro", name = "Toro V12", mult = 1.6, lift = 0.4, items = NOBED },
	{ key = "Pony", name = "Pony GT3", mult = 1.4, lift = 0.4, items = NOBED },
	{ key = "Resortera", name = "Resortera", mult = 0.8, lift = 0.5, items = NOBED },
	{ key = "RazerXP", name = "Razer XP", mult = 0.6, lift = 0.6, items = NOBED },
	{ key = "Moto", name = "Moto", mult = 0.4, lift = 0, items = { "Motor", "Turbo", "Nitro", "Wrap", "Rines", "Neon", "Escape", "NitroCasero", "EscapeDirecto", "Estrobos", "Corneta" } },
	{ key = "Razer", name = "Razer", mult = 0.6, lift = 0.6, items = NOBED },
	{ key = "Canam", name = "Canam", mult = 0.6, lift = 0.6, items = NOBED },
	{ key = "Cuatrimoto", name = "Cuatrimoto", mult = 0.6, lift = 0.5, items = NOBED },
	{ key = "Arenero", name = "Arenero", mult = 0.6, lift = 0.6, items = NOBED },
}
local VEH = {}
for _, v in ipairs(VEHICLES) do
	VEH[v.key] = v
	v.speed, v.accel = Specs.Stock[v.key].speed, Specs.Stock[v.key].accel
	v.allowed = {}
	for _, id in ipairs(v.items) do v.allowed[id] = true end
end
local SHOPS = { McAllen = { name = "Speeding Vibes · Garage", mult = 1.0 }, Mochis = { name = "Speeding Vibes · Taller", mult = 0.5 } }

-- The nitro it drives with: Chuy's (level 4; now and then it overheats the engine, see the vehicle client), or level 1 and
-- the ones the shop put on top of it
local CHUY = 4
local function nitroLevel(inst) return (inst.NitroCasero or 0) > 0 and CHUY or ITEM.Nitro.comes + (inst.Nitro or 0) end
-- Where the exhaust of each vehicle ends, seen from its Chassis (x right, y up, z back): the flames come out there, and the
-- pipes sold here go on it.
--   wide = how thick it is;  aim = where it points, if not straight back;  pipe = its model shows none, so it gets a short one
local EXHAUSTS = {
	Toro = {
		{ at = Vector3.new(-0.165, -0.39, 8.4), wide = 0.32 }, { at = Vector3.new(0.165, -0.39, 8.4), wide = 0.32 },
		{ at = Vector3.new(-0.165, -0.81, 8.3), wide = 0.32 }, { at = Vector3.new(0.165, -0.81, 8.3), wide = 0.32 },
	},
	Pony = { { at = Vector3.new(-2.39, -0.97, 7.95), wide = 0.5 }, { at = Vector3.new(2.39, -0.97, 7.95), wide = 0.5 } },
	Raptor = {
		{ at = Vector3.new(-2.68, -0.52, 10.05), wide = 0.45, aim = Vector3.new(-0.3, 0, 1) },
		{ at = Vector3.new(2.78, -0.52, 10.05), wide = 0.45, aim = Vector3.new(0.3, 0, 1) },
	},
	RazerXP = { { at = Vector3.new(-1.43, 0.06, 4.85), wide = 0.36, aim = Vector3.new(0, -0.6, 1) } },
	Arenero = { { at = Vector3.new(0.8, 2.1, 4.85), wide = 0.4 } },
	Resortera = { { at = Vector3.new(1.65, -0.85, 3.5), wide = 0.4, pipe = true } },
	Razer = { { at = Vector3.new(0, 0.35, 4.75), wide = 0.4, pipe = true } },
	Canam = { { at = Vector3.new(-0.7, 0.35, 5.25), wide = 0.36, pipe = true }, { at = Vector3.new(0.7, 0.35, 5.25), wide = 0.36, pipe = true } },
	Cuatrimoto = { { at = Vector3.new(0.3, 0.5, 3.15), wide = 0.34, pipe = true } },
}
EXHAUSTS.MamalonaUsada = EXHAUSTS.Raptor
local GRIP = 1.22
local INSTALL_TIME = 3
local LIFT_HEIGHT = 5
local SAVE_KEY = "DeCeroAStreamer_Garage_v1"

local function price(vkey, itemId, level, shop)
	local v, it = VEH[vkey], ITEM[itemId]
	local base = it.choice and it.price or it.levels[level]
	if not base then return nil end
	local m = v.mult * ((SHOPS[shop] and SHOPS[shop].mult) or 1)
	return math.max(50, math.floor(base * m / 50 + 0.5) * 50)
end

---------------------------------------------------------------------
-- Remotes
---------------------------------------------------------------------
local remote = ReplicatedStorage:FindFirstChild("GarageRemote")
if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "GarageRemote"
	remote.Parent = ReplicatedStorage
end
local gEvent = ReplicatedStorage:FindFirstChild("GarageEvent")
if not gEvent then
	gEvent = Instance.new("RemoteEvent")
	gEvent.Name = "GarageEvent"
	gEvent.Parent = ReplicatedStorage
end
local vEvent = ReplicatedStorage:FindFirstChild("VehicleEvent")
if not vEvent then
	vEvent = Instance.new("RemoteEvent")
	vEvent.Name = "VehicleEvent"
	vEvent.Parent = ReplicatedStorage
end
local function toast(player, text) if player and player.Parent then vEvent:FireClient(player, "toast", text) end end

---------------------------------------------------------------------
-- Feria (Mission System v4.3 hook)
---------------------------------------------------------------------
local function econ(action, player, amount)
	local f = ServerStorage:FindFirstChild("Economia")
	if not f then return nil end
	local ok, res = pcall(function() return f:Invoke(action, player, amount) end)
	if ok then return res end
	return nil
end

---------------------------------------------------------------------
-- Saving
---------------------------------------------------------------------
local store = DataStoreService:GetDataStore(SAVE_KEY)
local gdata = {}     -- [player] = { vehicles = { [key] = { lv = {}, ilv = {}, own = {}, sel = {}, isel = {} } } }
local loadFailed = {}
local dirty = {}

local function vdata(player, vkey)
	local d = gdata[player]
	if not d then return nil end
	d.vehicles[vkey] = d.vehicles[vkey] or { lv = {}, ilv = {}, own = {}, sel = {}, isel = {} }
	local v = d.vehicles[vkey]
	v.lv = v.lv or {}; v.ilv = v.ilv or {}; v.own = v.own or {}; v.sel = v.sel or {}; v.isel = v.isel or {}
	return v
end
local function load(player)
	local ok, saved = pcall(function() return store:GetAsync("p_" .. player.UserId) end)
	if not ok then
		loadFailed[player] = true
		warn("[Garage] load failed for " .. player.Name .. ": " .. tostring(saved))
	end
	gdata[player] = (ok and type(saved) == "table" and type(saved.vehicles) == "table") and saved or { vehicles = {} }
end
local function save(player)
	if loadFailed[player] or not gdata[player] then return end
	dirty[player] = nil
	local data = gdata[player]
	local ok, err = pcall(function() store:SetAsync("p_" .. player.UserId, data) end)
	if not ok then warn("[Garage] save failed for " .. player.Name .. ": " .. tostring(err)) end
end

---------------------------------------------------------------------
-- What a vehicle is
---------------------------------------------------------------------
local function vehicleKey(model)
	local k = model:GetAttribute("VehicleKey") or model:GetAttribute("RentalKind")
	if k and VEH[k] then return k end
	local n = model:GetAttribute("VehicleName")
	if n and VEH[n] then return n end
	if n == nil and model:GetAttribute("IsMoped") and (model.Name == "Motoneta" or model:FindFirstChild("Handlebar")) then return "Moto" end
	return nil
end
local function pending(v)
	for id, l in pairs(v.lv) do if (v.ilv[id] or 0) ~= l then return true end end
	for id, s in pairs(v.sel) do if v.isel[id] ~= s then return true end end
	for id in pairs(v.isel) do if v.sel[id] == nil then return true end end
	return false
end

---------------------------------------------------------------------
-- Putting the installed upgrades on a vehicle model
---------------------------------------------------------------------
local WRAP_NAMES = { Cuerpo = true, Salpicadera = true, Cofre = true, Caja = true, Carroceria = true,
	FrontFender = true, FrontShield = true, RearBody = true, RearFender = true }
local function isWrapPart(p) return WRAP_NAMES[p.Name] or p.Name:match("^Paint") ~= nil end
local GLASS_NAMES = { Parabrisas = true, Ventanas = true, Ventana = true, Vidrio = true, Windshield = true, Window = true, Parabrisa = true }
local function isGlassPart(p) return GLASS_NAMES[p.Name] or p.Name:match("^Glass") ~= nil end
local function isRimPart(p) return p.Name == "Rin" or p.Name == "Rim" or p.Name:match("_Rim$") ~= nil end
local function c3(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local function mat(name, fallback)
	local ok, m = pcall(function() return Enum.Material[name] end)
	if ok and m then return m end
	return fallback
end
local function option(itemId, optId)
	for _, o in ipairs(ITEM[itemId].options) do if o.id == optId then return o end end
	return nil
end

local function remember(p)
	if p:GetAttribute("GOrigColor") == nil then
		p:SetAttribute("GOrigColor", p.Color)
		p:SetAttribute("GOrigMat", p.Material.Name)
		if p:IsA("MeshPart") then p:SetAttribute("GOrigTex", p.TextureID) end
	end
end
local function restore(p, keep)
	local c = p:GetAttribute("GOrigColor")
	if c then
		p.Color = c
		local ok, m = pcall(function() return Enum.Material[p:GetAttribute("GOrigMat")] end)
		if ok and m then p.Material = m end
		if p:IsA("MeshPart") and p:GetAttribute("GOrigTex") then p.TextureID = p:GetAttribute("GOrigTex") end
		if keep then
			local sa = keep:FindFirstChild(p:GetFullName())
			if sa then sa.Parent = p end
		end
	end
end
local function paint(p, col, metal, keep)
	remember(p)
	p.Color = col
	p.Material = metal and Enum.Material.Metal or Enum.Material.SmoothPlastic
	if p:IsA("MeshPart") then
		p.TextureID = ""
		local sa = p:FindFirstChildOfClass("SurfaceAppearance")
		if sa and keep then sa.Name = p:GetFullName(); sa.Parent = keep end
	end
end

local function extras(model)
	local f = model:FindFirstChild("GarageExtras")
	if not f then
		f = Instance.new("Folder")
		f.Name = "GarageExtras"
		f.Parent = model
	end
	return f
end
local function weldPart(model, chassis, name, size, cf, col, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	if shape then p.Shape = shape end
	p.CFrame = cf
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local w = Instance.new("WeldConstraint")
	w.Part0 = chassis
	w.Part1 = p
	w.Parent = p
	p.Parent = extras(model)
	return p
end
-- size of the vehicle in the chassis frame (width, top, rear)
local function shape(model, chassis)
	local cfc = chassis.CFrame
	local minX, maxX, maxY, maxZ, minY = 0, 0, 0, 0, 0
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 and not p:IsDescendantOf(extras(model)) then
			local lp = cfc:PointToObjectSpace(p.Position)
			local h = p.Size / 2
			minX = math.min(minX, lp.X - h.X); maxX = math.max(maxX, lp.X + h.X)
			maxY = math.max(maxY, lp.Y + h.Y); minY = math.min(minY, lp.Y - h.Y)
			maxZ = math.max(maxZ, lp.Z + h.Z)
		end
	end
	return { w = maxX - minX, top = maxY, bottom = minY, rear = maxZ }
end

-- how fast, how strong, how high, what nitro: from what is installed
local function numbers(model, spec, inst, vkey)
	-- base numbers (kept the first time)
	if model:GetAttribute("BaseMaxSpeed") == nil then
		model:SetAttribute("BaseMaxSpeed", spec.speed)
		model:SetAttribute("BaseAccel", spec.accel)
		model:SetAttribute("BaseRideHeight", model:GetAttribute("RideHeight") or 1.4)
	end
	local m = ITEM.Motor.speed[inst.Motor or 0] or 0
	local t = ITEM.Turbo.accel[inst.Turbo or 0] or 0
	model:SetAttribute("MaxSpeed", math.floor(model:GetAttribute("BaseMaxSpeed") * (1 + m) + 0.5))
	model:SetAttribute("Accel", model:GetAttribute("BaseAccel") * (1 + t))
	local lift = (inst.Suspension or 0) > 0 and spec.lift or 0
	model:SetAttribute("RideHeight", model:GetAttribute("BaseRideHeight") + lift)
	model:SetAttribute("Grip", (inst.Llantas or 0) > 0 and GRIP or 1)
	local nitro = Specs.bottle(vkey, nitroLevel(inst))
	model:SetAttribute("NitroCasero", nitro.level == CHUY and vkey ~= "Caballo" or nil) -- (Chuy's overheats an engine: a horse has none)
	model:SetAttribute("NitroNivel", nitro.level)
	model:SetAttribute("NitroAccel", nitro.accel)
	model:SetAttribute("NitroPush", nitro.push)
	model:SetAttribute("NitroTime", nitro.time)
	model:SetAttribute("NitroRecharge", nitro.recharge)
	model:SetAttribute("NitroPower", nitro.power)
end

local function apply(model, v, vkey)
	local spec = VEH[vkey]
	local chassis = model:FindFirstChild("Chassis")
	if not (spec and chassis) then return end
	local inst = v.ilv
	numbers(model, spec, inst, vkey)
	-- looks
	local keep = model:FindFirstChild("GarageGuardado")
	if not keep then
		keep = Instance.new("Folder")
		keep.Name = "GarageGuardado"
		keep.Parent = model
	end
	local wrap = v.isel.Wrap and option("Wrap", v.isel.Wrap)
	local rim = v.isel.Rines and option("Rines", v.isel.Rines)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and not p:IsDescendantOf(keep) then
			if isWrapPart(p) then
				if wrap then paint(p, c3(wrap.color), false, keep) else restore(p, keep) end
			elseif isRimPart(p) then
				if rim then paint(p, c3(rim.color), rim.metal, keep) else restore(p, keep) end
			elseif isGlassPart(p) then
				if (inst.Polarizado or 0) > 0 then
					if p:GetAttribute("GOrigTr") == nil then p:SetAttribute("GOrigTr", p.Transparency) end
					paint(p, Color3.fromRGB(8, 8, 10), false, keep)
					p.Material = Enum.Material.Glass
					p.Transparency = 0.12
				else
					restore(p, keep)
					if p:GetAttribute("GOrigTr") ~= nil then p.Transparency = p:GetAttribute("GOrigTr") end
				end
			end
		end
	end
	-- welded extras (rebuilt every time)
	local ex = extras(model)
	ex:ClearAllChildren()
	local sh = shape(model, chassis)
	local cf = chassis.CFrame
	-- the real motorcycle says where its exhaust ends (pointing back) and where lamps and the glow fit
	local pipe, belly, lampSpots = model:GetAttribute("PipeAt"), model:GetAttribute("GlowAt"), nil
	if pipe then lampSpots = { model:GetAttribute("StrobeRear"), model:GetAttribute("StrobeFront") } end
	local LYING = CFrame.Angles(0, math.rad(90), 0)
	local neon = v.isel.Neon and option("Neon", v.isel.Neon)
	if neon then
		local col = c3(neon.color)
		local bar = belly and weldPart(model, chassis, "Neon", Vector3.new(0.34, 0.08, 1.1), cf * CFrame.new(belly), col, Enum.Material.Neon)
			or weldPart(model, chassis, "Neon", Vector3.new(math.max(1, sh.w * 0.7), 0.15, math.max(2, sh.rear * 1.5)), cf * CFrame.new(0, sh.bottom + 0.35, 0), col, Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = math.max(8, sh.w * 1.6)
		l.Brightness = 2.2
		l.Parent = bar
	end
	if (inst.Aleron or 0) > 0 and vkey ~= "Moto" then
		local w = sh.w * 0.9
		weldPart(model, chassis, "Aleron", Vector3.new(w, 0.25, 1.6), cf * CFrame.new(0, sh.top + 0.9, sh.rear - 1.2), Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic)
		for _, sx in ipairs({ -0.35, 0.35 }) do
			weldPart(model, chassis, "PataAleron", Vector3.new(0.25, 1, 0.5), cf * CFrame.new(sx * w, sh.top + 0.35, sh.rear - 1.2), Color3.fromRGB(20, 20, 22), Enum.Material.SmoothPlastic)
		end
	end
	-- the exhaust: the car's own ends, longer and thicker with what the shop sells. A flame at each (Effects draws it)
	local own = pipe and { { cf = pipe, wide = 0.3 } } or EXHAUSTS[vkey] or { { at = Vector3.new(0.25 * sh.w, sh.bottom + 0.9, sh.rear), wide = 0.5, pipe = true } }
	local polished, open = (inst.Escape or 0) > 0, (inst.EscapeDirecto or 0) > 0
	local room = math.huge -- they are as thick as fits next to each other
	for i, e in ipairs(own) do
		for k = i + 1, #own do room = math.min(room, (e.at - own[k].at).Magnitude) end
	end
	for _, e in ipairs(own) do
		local at = cf * (e.cf or CFrame.lookAlong(e.at, -(e.aim or Vector3.zAxis))) -- its back is where the gas goes
		local function tube(name, from, to, wide, color, material)
			return weldPart(model, chassis, name, Vector3.new(to - from, wide, wide), at * CFrame.new(0, 0, (from + to) / 2) * LYING, color, material, Enum.PartType.Cylinder)
		end
		local inside, out, wide, last = e.pipe and -1.05 or -0.55, 0, e.wide, nil
		if open then
			-- an open pipe (on the motorcycle: over the whole muffler)
			out, wide = pipe and 0.4 or 0.9, pipe and 0.44 or math.min(wide + 0.25, room)
			last = tube("EscapeDirecto", pipe and -1.3 or inside, out, wide, Color3.fromRGB(58, 50, 46), mat("CorrodedMetal", Enum.Material.Metal))
		end
		if polished then
			-- a polished end, on that pipe or on its own
			local from = open and out - 0.35 or pipe and -0.15 or inside
			out, wide = open and out + 0.1 or 0.35, open and wide + 0.06 or pipe and 0.3 or math.min(wide + 0.14, room)
			last = tube("Escape", from, out, wide, Color3.fromRGB(225, 225, 232), Enum.Material.Metal)
		end
		if not last and e.pipe then last = tube("PuntoNitro", inside, 0, wide, Color3.fromRGB(96, 94, 92), Enum.Material.Metal) end
		if last then -- it looks hollow from behind
			tube("BocaEscape", out - 0.03, out + 0.02, wide * 0.78, Color3.fromRGB(9, 9, 10), Enum.Material.SmoothPlastic)
		else
			last = weldPart(model, chassis, "PuntoNitro", Vector3.new(0.2, 0.2, 0.2), at, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
			last.Transparency = 1
		end
		local tip = Instance.new("Attachment")
		tip.Name = "Flama"
		tip:SetAttribute("Ancho", wide)
		tip.Parent = last
		tip.WorldCFrame = at * CFrame.new(0, 0, out)
		if open then
			local pop = Instance.new("ParticleEmitter")
			pop.Name = "LlamaPetardo"
			pop.Enabled = false
			pop.Lifetime = NumberRange.new(0.15, 0.3)
			pop.Speed = NumberRange.new(12, 18)
			pop.SpreadAngle = Vector2.new(8, 8)
			pop.EmissionDirection = Enum.NormalId.Back
			pop.LightEmission = 1
			pop.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0.3) })
			pop.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 80, 20))
			pop.Texture = "rbxasset://textures/particles/fire_main.dds"
			pop.Parent = tip
			if PETARDO_SOUND ~= "" then
				local ps = Instance.new("Sound")
				ps.Name = "SonidoPetardo"
				ps.SoundId = PETARDO_SOUND
				ps.Volume = 1
				ps.Parent = last
			end
		end
	end
	if (inst.Estrobos or 0) > 0 then
		local cols = { Color3.fromRGB(255, 30, 30), Color3.fromRGB(40, 90, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(40, 90, 255) }
		local spots = { { -0.3, sh.top + 0.25, -sh.rear * 0.25 }, { 0.3, sh.top + 0.25, -sh.rear * 0.25 }, { -0.3, sh.top + 0.25, sh.rear * 0.6 }, { 0.3, sh.top + 0.25, sh.rear * 0.6 } }
		if vkey == "Moto" then spots = { { 0, sh.top + 0.2, 0 } } end
		local lampSize = Vector3.new(0.9, 0.35, 0.9)
		if lampSpots then
			spots, lampSize = {}, Vector3.new(0.34, 0.16, 0.2)
			for _, at in ipairs(lampSpots) do table.insert(spots, { at.X / sh.w, at.Y, at.Z }) end
		end
		for i, sp in ipairs(spots) do
			local st = weldPart(model, chassis, "Estrobo", lampSize, cf * CFrame.new(sp[1] * sh.w, sp[2], sp[3]), Color3.fromRGB(30, 30, 34), Enum.Material.SmoothPlastic)
			st:SetAttribute("OnColor", cols[i])
			local l = Instance.new("PointLight")
			l.Name = "LuzEstrobo"
			l.Color = cols[i]
			l.Range = 16
			l.Brightness = 4
			l.Enabled = false
			l.Parent = st
		end
	end
	if (inst.Corneta or 0) > 0 then
		local hp = weldPart(model, chassis, "Corneta", Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new(0, sh.bottom + 1.5, -sh.rear * 0.8), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
		hp.Transparency = 1
		local snd = Instance.new("Sound")
		snd.Name = "SonidoCorneta"
		snd.SoundId = CORNETA_SOUND
		snd.Volume = 1.2
		snd.RollOffMaxDistance = 160
		snd.Parent = hp
	end
	if (inst.Bocinas or 0) > 0 then
		local zb = sh.rear * 0.45
		for _, sx in ipairs({ -0.22, 0.22 }) do
			local box = weldPart(model, chassis, "Bocina", Vector3.new(sh.w * 0.32, 2.2, 1.6), cf * CFrame.new(sx * sh.w, sh.top * 0.55 + 1.1, zb), Color3.fromRGB(18, 18, 20), Enum.Material.SmoothPlastic)
			box.CanCollide = false
			local cone = weldPart(model, chassis, "ConoBocina", Vector3.new(0.1, 1.5, 1.5), cf * CFrame.new(sx * sh.w, sh.top * 0.55 + 1.1, zb + 0.82) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(60, 60, 66), Enum.Material.Metal, Enum.PartType.Cylinder)
			cone:SetAttribute("Pulso", true)
		end
		local glow = weldPart(model, chassis, "LuzCaja", Vector3.new(sh.w * 0.7, 0.12, 0.3), cf * CFrame.new(0, sh.top * 0.55, zb + 1), Color3.fromRGB(255, 40, 200), Enum.Material.Neon)
		glow:SetAttribute("Pulso", true)
		local music = Instance.new("Sound")
		music.Name = "Musica"
		music.SoundId = BOCINAS_MUSIC_ID
		music.Looped = true
		music.Volume = 0.8
		music.RollOffMaxDistance = 140
		music.Parent = glow
	end
	local ilegal = 0
	for _, it in ipairs(ITEMS) do if it.ilegal and (inst[it.id] or 0) > 0 then ilegal = ilegal + 1 end end
	model:SetAttribute("Ilegal", ilegal)
	model:SetAttribute("EscapeDirecto", (inst.EscapeDirecto or 0) > 0 or nil)
	model:SetAttribute("Estrobos", (inst.Estrobos or 0) > 0 or nil)
	model:SetAttribute("Corneta", (inst.Corneta or 0) > 0 or nil)
	model:SetAttribute("Bocinas", (inst.Bocinas or 0) > 0 or nil)
	model:SetAttribute("EstrobosOn", nil)
	model:SetAttribute("MusicaOn", nil)
end

local function signature(v)
	local parts = {}
	for _, id in ipairs(ALL) do
		table.insert(parts, id .. "=" .. tostring(v.ilv[id] or 0) .. ":" .. tostring(v.isel[id] or ""))
	end
	return table.concat(parts, ",")
end

-- keep every player's vehicles in sync with what they installed
task.spawn(function()
	while true do
		for _, m in ipairs(workspace:GetChildren()) do
			if m:IsA("Model") then
				local uid = m:GetAttribute("OwnerUserId")
				local pl = uid and Players:GetPlayerByUserId(uid)
				if pl and gdata[pl] then
					local key = vehicleKey(m)
					local horse = m:GetAttribute("VehicleKey") == "Caballo"
					if key or horse then
						local v = vdata(pl, key or "Moto")
						local sig = signature(v)
						if m:GetAttribute("GarageSig") ~= sig then
							local ok, err
							if horse then ok, err = pcall(numbers, m, VEH.Moto, v.ilv, "Caballo") else ok, err = pcall(apply, m, v, key) end
							if not ok then warn("[Garage] apply failed on " .. m.Name .. ": " .. tostring(err)) end
							m:SetAttribute("GarageSig", sig)
						end
					end
				end
			end
		end
		task.wait(1)
	end
end)

---------------------------------------------------------------------
-- Shop counters
---------------------------------------------------------------------
local openShop = {} -- [player] = { shop = "McAllen", pos = Vector3 }
local function hookCounter(part)
	if part:FindFirstChild("PromptGarage") then return end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PromptGarage"
	prompt.ActionText = part:GetAttribute("PromptAction") or "Abrir tienda"
	prompt.ObjectText = part:GetAttribute("PromptName") or (SHOPS[part:GetAttribute("Shop")] or SHOPS.McAllen).name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local shop = part:GetAttribute("Shop") or "McAllen"
		openShop[player] = { shop = shop, pos = part.Position }
		gEvent:FireClient(player, "open", shop)
	end)
end
for _, p in ipairs(CollectionService:GetTagged("GarageCounter")) do hookCounter(p) end
CollectionService:GetInstanceAddedSignal("GarageCounter"):Connect(hookCounter)

local function nearShop(player)
	local o = openShop[player]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (o and root) then return nil end
	if (root.Position - o.pos).Magnitude > 40 then return nil end
	return o.shop
end

---------------------------------------------------------------------
-- What the shop screen asks for
---------------------------------------------------------------------
local function stateFor(player, shop)
	local out = { cash = econ("get", player), shop = shop, shopName = (SHOPS[shop] or SHOPS.McAllen).name, vehicles = {}, items = {}, grip = GRIP }
	for _, it in ipairs(ITEMS) do
		local opts = nil
		if it.options then
			opts = {}
			for _, o in ipairs(it.options) do table.insert(opts, { id = o.id, color = o.color }) end
		end
		table.insert(out.items, { id = it.id, tab = it.tab, name = it.name, desc = it.desc, choice = it.choice, maxLevel = it.levels and #it.levels or 1, comes = it.comes,
			options = opts, speed = it.speed, accel = it.accel, only = it.only, ilegal = it.ilegal })
	end
	for _, spec in ipairs(VEHICLES) do
		local v = vdata(player, spec.key)
		local prices = {}
		for _, id in ipairs(spec.items) do
			local it = ITEM[id]
			if it.choice then prices[id] = { price(spec.key, id, 1, shop) }
			else
				prices[id] = {}
				for l = 1, #it.levels do prices[id][l] = price(spec.key, id, l, shop) end
			end
		end
		local nitro = {}
		for l = 1, CHUY do nitro[l] = Specs.bottle(spec.key, l) end
		table.insert(out.vehicles, { key = spec.key, name = spec.name, speed = spec.speed, accel = spec.accel, lift = spec.lift, nitro = nitro, items = spec.items,
			prices = prices, lv = v.lv, ilv = v.ilv, own = v.own, sel = v.sel, isel = v.isel, pending = pending(v) })
	end
	return out
end

local busy = {}
remote.OnServerInvoke = function(player, action, vkey, itemId, opt)
	if busy[player] then return { ok = false, msg = "Espera..." } end
	if not gdata[player] then return { ok = false, msg = "Cargando tu garage..." } end
	if action == "state" then
		return stateFor(player, nearShop(player) or "McAllen")
	end
	local shop = nearShop(player)
	if not shop then return { ok = false, msg = "Acércate a la CAJA del taller." } end
	if loadFailed[player] then return { ok = false, msg = "No se pudo cargar tu garage. Sal y vuelve a entrar." } end
	if not ServerStorage:FindFirstChild("Economia") then return { ok = false, msg = "Falta el Mission System v4.3 (feria)." } end
	local spec, it = VEH[vkey], ITEM[itemId]
	if not (spec and it and spec.allowed[itemId]) then return { ok = false, msg = "Ese vehículo no acepta eso." } end
	if it.only and it.only ~= shop and action == "buy" then
		return { ok = false, msg = "Eso solo lo vende Chuy en el taller de Los Mochis.", state = stateFor(player, shop) }
	end
	local v = vdata(player, vkey)
	busy[player] = true
	local result
	if action == "buy" then
		if it.choice then
			if not option(itemId, opt) then result = { ok = false, msg = "Opción inválida." }
			elseif v.own[itemId] and v.own[itemId][opt] then
				v.sel[itemId] = opt
				result = { ok = true, msg = "Seleccionado. Llévalo a una BAHÍA para instalar." }
			else
				local cost = price(vkey, itemId, 1, shop)
				if econ("spend", player, cost) then
					v.own[itemId] = v.own[itemId] or {}
					v.own[itemId][opt] = true
					v.sel[itemId] = opt
					result = { ok = true, msg = "¡Comprado! Maneja tu " .. spec.name .. " a una BAHÍA para instalarlo." }
				else
					result = { ok = false, msg = "No te alcanza la feria ($" .. cost .. ")." }
				end
			end
		else
			local nextL = (v.lv[itemId] or 0) + 1
			if nextL > #it.levels then result = { ok = false, msg = "Ya está al máximo." }
			else
				local cost = price(vkey, itemId, nextL, shop)
				if econ("spend", player, cost) then
					v.lv[itemId] = nextL
					result = { ok = true, msg = "¡Comprado! Maneja tu " .. spec.name .. " a una BAHÍA para instalarlo." }
				else
					result = { ok = false, msg = "No te alcanza la feria ($" .. cost .. ")." }
				end
			end
		end
	elseif action == "select" then
		-- switch between looks you already own (or take it off with opt = "")
		if it.choice and (opt == "" or (v.own[itemId] and v.own[itemId][opt])) then
			v.sel[itemId] = (opt ~= "" and opt) or nil
			result = { ok = true, msg = "Listo. Llévalo a una BAHÍA para cambiarlo." }
		else
			result = { ok = false, msg = "No tienes eso." }
		end
	else
		result = { ok = false, msg = "?" }
	end
	busy[player] = nil
	if result.ok then
		dirty[player] = true
		task.spawn(save, player)
	end
	result.state = stateFor(player, shop)
	return result
end

---------------------------------------------------------------------
-- Bays: drive on, stop, the lift goes up and installs everything pending
---------------------------------------------------------------------
local bayBusy = {}
local nagged = {}
local function driverOf(model)
	local seat = model:FindFirstChild("Seat")
	local hum = seat and seat:IsA("VehicleSeat") and seat.Occupant
	return hum and Players:GetPlayerFromCharacter(hum.Parent)
end
local function sparks(bay, on)
	for _, d in ipairs(bay:GetDescendants()) do
		if d:IsA("ParticleEmitter") and d.Name == "Chispas" then d.Enabled = on end
		if d:IsA("PointLight") and d.Name == "LuzSoldadura" then d.Enabled = on end
	end
end
local function runBay(bay, model, player, key)
	bayBusy[bay] = true
	local v = vdata(player, key)
	local base = bay.CFrame
	local lift = not bay:GetAttribute("NoLift")
	local mech = bay:GetAttribute("Mecanico")
	toast(player, mech and (mech .. " le está metiendo mano a tu " .. VEH[key].name .. "... no te muevas") or ("Instalando en la " .. (bay:GetAttribute("Label") or "bahía") .. "... no te muevas"))
	if lift then
		local up = TweenService:Create(bay, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { CFrame = base + Vector3.new(0, LIFT_HEIGHT, 0) })
		up:Play(); up.Completed:Wait()
	end
	sparks(bay, true)
	task.wait(INSTALL_TIME)
	sparks(bay, false)
	local names = {}
	for id, l in pairs(v.lv) do if (v.ilv[id] or 0) ~= l then v.ilv[id] = l; table.insert(names, ITEM[id].name .. ((#(ITEM[id].levels or {}) > 1) and (" " .. l + (ITEM[id].comes or 0)) or "")) end end
	for id, s in pairs(v.sel) do if v.isel[id] ~= s then v.isel[id] = s; table.insert(names, ITEM[id].name .. " " .. s) end end
	for id, s in pairs(v.isel) do if v.sel[id] == nil then v.isel[id] = nil; table.insert(names, "sin " .. ITEM[id].name) end end
	dirty[player] = true
	task.spawn(save, player)
	if lift then
		local down = TweenService:Create(bay, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { CFrame = base })
		down:Play(); down.Completed:Wait()
	end
	toast(player, (mech and "¡Quedó bien perrón! " or "¡Listo! ") .. table.concat(names, ", "))
	nagged[player.UserId .. ":" .. bay:GetFullName()] = os.clock()
	bayBusy[bay] = nil
end

local stillTime = {}
local function checkBays(dt)
	local bays = CollectionService:GetTagged("GarageBay")
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("OwnerUserId") then
			local chassis = m:FindFirstChild("Chassis")
			local key = chassis and vehicleKey(m)
			local player = key and driverOf(m)
			if player and player.UserId == m:GetAttribute("OwnerUserId") and gdata[player] then
				for _, bay in ipairs(bays) do
					if not bayBusy[bay] then
						local lp = bay.CFrame:PointToObjectSpace(chassis.Position)
						local inside = math.abs(lp.X) < bay.Size.X / 2 and math.abs(lp.Z) < bay.Size.Z / 2 and lp.Y > -2 and lp.Y < 8
						if inside then
							local speed = (chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
							local k = player.UserId .. ":" .. bay:GetFullName()
							if speed < 2.5 then stillTime[k] = (stillTime[k] or 0) + dt else stillTime[k] = 0 end
							if stillTime[k] > 1 then
								stillTime[k] = 0
								if pending(vdata(player, key)) then
									task.spawn(runBay, bay, m, player, key)
								elseif not nagged[k] or os.clock() - nagged[k] > 15 then
									nagged[k] = os.clock()
									toast(player, "Nada que instalar en tu " .. VEH[key].name .. (bay:GetAttribute("Mecanico") and (". Habla con " .. bay:GetAttribute("Mecanico") .. " para comprar.") or ". Compra en la CAJA de la tienda."))
								end
							end
						end
					end
				end
			end
		end
	end
end
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc = acc + dt
	if acc >= 0.25 then
		local step = acc
		acc = 0
		checkBays(step)
	end
end)

---------------------------------------------------------------------
-- Chuy's extras while driving: pops, a hot engine, strobes, music, horn (vehicle client asks for them)
---------------------------------------------------------------------
local function drivenModel(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local seat = hum and hum.SeatPart
	local model = seat and seat.Parent
	if model and model:GetAttribute("OwnerUserId") == player.UserId then return model end
	return nil
end
local function eachEx(model, name, fn)
	local ex = model:FindFirstChild("GarageExtras")
	if not ex then return end
	for _, d in ipairs(ex:GetDescendants()) do if d.Name == name then fn(d) end end
end

-- La Cucaracha (semitones from G): G G G C E . G G G C E . C C B B A A G
local MELODY = { { 0, 0.16 }, { 0, 0.16 }, { 0, 0.16 }, { 5, 0.32 }, { 9, 0.42 }, { 0, 0.16 }, { 0, 0.16 }, { 0, 0.16 }, { 5, 0.32 }, { 9, 0.5 },
	{ 5, 0.2 }, { 5, 0.2 }, { 4, 0.2 }, { 4, 0.2 }, { 2, 0.2 }, { 2, 0.2 }, { 0, 0.5 } }
local hornBusy = {}
local smokeUntil = {}
local lastPop = {}
vEvent.OnServerEvent:Connect(function(player, action)
	local model = drivenModel(player)
	if not model then return end
	if action == "petardeo" then
		if not model:GetAttribute("EscapeDirecto") then return end
		if lastPop[player] and os.clock() - lastPop[player] < 0.6 then return end
		lastPop[player] = os.clock()
		eachEx(model, "LlamaPetardo", function(d) d:Emit(14) end)
		eachEx(model, "SonidoPetardo", function(d) d:Play() end)
	elseif action == "sobrecalentado" then
		if not model:GetAttribute("NitroCasero") then return end
		if smokeUntil[model] and os.clock() < smokeUntil[model] then return end
		smokeUntil[model] = os.clock() + 8
		local chassis = model:FindFirstChild("Chassis")
		if not chassis then return end
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(0, 2, -(model:GetAttribute("HalfLength") or 2))
		att.Parent = chassis
		local pe = Instance.new("ParticleEmitter")
		pe.Rate = 30
		pe.Lifetime = NumberRange.new(1.5, 3)
		pe.Speed = NumberRange.new(2, 5)
		pe.Acceleration = Vector3.new(0, 4, 0)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 7) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Color = ColorSequence.new(Color3.fromRGB(70, 70, 74))
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Parent = att
		toast(player, "¡Se calentó el motor! Espérate tantito...")
		task.delay(8, function() if att.Parent then att:Destroy() end end)
	elseif action == "estrobos" then
		if not model:GetAttribute("Estrobos") then return end
		model:SetAttribute("EstrobosOn", not model:GetAttribute("EstrobosOn") or nil)
		if not model:GetAttribute("EstrobosOn") then
			eachEx(model, "Estrobo", function(d) d.Color = Color3.fromRGB(30, 30, 34); d.Material = Enum.Material.SmoothPlastic end)
			eachEx(model, "LuzEstrobo", function(d) d.Enabled = false end)
		end
	elseif action == "bocinas" then
		if not model:GetAttribute("Bocinas") then return end
		local nowOn = not model:GetAttribute("MusicaOn")
		model:SetAttribute("MusicaOn", nowOn or nil)
		eachEx(model, "Musica", function(d)
			if nowOn and d.SoundId ~= "" then d:Play() else d:Stop() end
		end)
	elseif action == "corneta" then
		if not model:GetAttribute("Corneta") or hornBusy[player] then return end
		hornBusy[player] = true
		task.spawn(function()
			local snd
			eachEx(model, "SonidoCorneta", function(d) snd = d end)
			if snd then
				for _, n in ipairs(MELODY) do
					if not snd.Parent then break end
					snd.PlaybackSpeed = 2 ^ (n[1] / 12)
					snd.TimePosition = 0
					snd:Play()
					task.wait(n[2])
				end
				snd:Stop()
			end
			task.wait(0.8)
			hornBusy[player] = nil
		end)
	end
end)

-- strobes flash + bed speakers pulse (server side, so everyone sees it)
local flash = 0
task.spawn(function()
	while true do
		flash = flash + 1
		for _, m in ipairs(workspace:GetChildren()) do
			if m:IsA("Model") and (m:GetAttribute("EstrobosOn") or m:GetAttribute("MusicaOn")) then
				local ex = m:FindFirstChild("GarageExtras")
				if ex then
					for i, d in ipairs(ex:GetChildren()) do
						if d.Name == "Estrobo" and m:GetAttribute("EstrobosOn") then
							local on = ((flash + i) % 2) == 0
							d.Color = on and (d:GetAttribute("OnColor") or Color3.new(1, 1, 1)) or Color3.fromRGB(30, 30, 34)
							d.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
							local l = d:FindFirstChild("LuzEstrobo")
							if l then l.Enabled = on end
						elseif d:GetAttribute("Pulso") and m:GetAttribute("MusicaOn") then
							local base = d:GetAttribute("BaseSize") or d.Size
							d:SetAttribute("BaseSize", base)
							d.Size = (flash % 2 == 0) and base * 1.12 or base
						end
					end
				end
			end
		end
		task.wait(0.14)
	end
end)

---------------------------------------------------------------------
-- Players
---------------------------------------------------------------------
Players.PlayerAdded:Connect(load)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	gdata[p] = nil; loadFailed[p] = nil; openShop[p] = nil; dirty[p] = nil; busy[p] = nil
end)
game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do save(p) end
end)
task.spawn(function()
	while true do
		task.wait(90)
		for p in pairs(dirty) do if p.Parent then save(p) end end
	end
end)

print("[Garage] Speeding Vibes garage ready: " .. #CollectionService:GetTagged("GarageBay") .. " bays, " .. #CollectionService:GetTagged("GarageCounter") .. " counters")
