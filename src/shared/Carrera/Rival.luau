--[[
  DE CERO A STREAMER - Rival: a horse of the house with its jockey (client)
  A copy of ReplicatedStorage.CaballoCarrera (map-edits/018_horse_track/rival.luau) in the colors of one of Carril.RIVALS. Every
  phone moves its own: nothing of it is on the server, one can't bump into it, and it costs nothing while nobody is near.

    local horse = Rival.new(rival, lane)       lane = the number on its cloth; nil = without number (in the paddock)
    horse:move(dt, x, z, look, how)            its middle and the way it looks (Vector3). how = { speed, spur = 0..1, steer, rear }
    horse:destroy()

  The legs are the ones of every horse (Vehicle/Horse), the hoofbeats too (Vehicle/Hooves). The jockey stays level while the back
  under him goes up and down.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent
local Carril = require(Shared.Carril)
local Horse = require(Shared.Vehicle.Horse)
local Effects = require(Shared.Vehicle.Effects)
local Specs = require(Shared.Vehicle.Specs)

local Rival = {}
Rival.__index = Rival
Rival.Template = "CaballoCarrera"

local HEAR, ALL, FAR = 190, 90, 420      -- studs: heard; every frame; not moved at all from here on
local FLAT = { front = -Carril.HIGH, hind = -Carril.HIGH }
local RIG = {}                           -- (Horse only asks it for the wheels of a vehicle, and this one has none)

local function rgb(c) return Color3.fromRGB(c[1], c[2], c[3]) end
local function darker(c, k) return Color3.fromRGB(c[1] * k, c[2] * k, c[3] * k) end

-- which color every piece gets: the first name that fits
local PIECES = {
	{ "Crin", "mane" }, { "Copete", "mane" }, { "Cola", "mane" }, { "Cana", "legs" }, { "Casco", "hoof" }, { "Sudadero", "cloth" }, { "Brida", "strap" },
	{ "Torso", "body" }, { "Cuello", "body" }, { "Cabeza", "body" }, { "Oreja", "body" }, { "Hombro", "body" }, { "Antebrazo", "body" }, { "Muslo", "body" }, { "Pierna", "body" },
}
function Rival.paint(model, rival, lane)
	local coat, silk, cloth = rival.coat, rival.silk, lane and Carril.CLOTH[lane]
	local colors = {
		body = rgb(coat.body), legs = rgb(coat.legs), mane = rgb(coat.mane), hoof = darker(coat.legs, 0.8), strap = Color3.fromRGB(38, 28, 24),
		cloth = cloth and rgb(cloth[1]) or rgb(silk[1]),
	}
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			for _, q in ipairs(PIECES) do
				if string.find(p.Name, q[1], 1, true) == 1 then p.Color = colors[q[2]] break end
			end
			if p.Name == "Numero" then
				local t = p:FindFirstChild("Texto", true)
				if t then t.Text, t.TextColor3 = lane and tostring(lane) or "", cloth and rgb(cloth[2]) or Color3.new(1, 1, 1) end
			end
		end
	end
	local rider = model:FindFirstChild("Jinete")
	if rider then
		if rider:FindFirstChild("Camisa") then rider.Camisa.Color = rgb(silk[1]) end
		if rider:FindFirstChild("Gorra") then rider.Gorra.Color = rgb(silk[2]) end
	end
end

local function home()
	local f = Workspace:FindFirstChild("CarrilCaballos")
	if not f then
		f = Instance.new("Folder")
		f.Name = "CarrilCaballos"
		f.Parent = Workspace
	end
	return f
end

function Rival.new(rival, lane)
	local template = ReplicatedStorage:FindFirstChild(Rival.Template)
	if not (template and template:FindFirstChild("Chassis")) then return nil end
	local m = template:Clone()
	m.Name = rival.id or "Rival"
	Rival.paint(m, rival, lane)
	local self = setmetatable({ model = m, chassis = m.Chassis, rival = rival, lane = lane, late = 1, how = {}, wheels = {} }, Rival)
	m.Chassis.CFrame = CFrame.new(Carril.START, -60, Carril.LANES[3])
	m.Parent = home()
	self.horse = Horse.new(m, RIG)
	local rider = m:FindFirstChild("Jinete")
	local joint = rider and rider:FindFirstChild("Jinete")
	if joint then self.joint, self.seat, self.unseat = joint, joint.C0, joint.C0:Inverse() end
	for i = 1, 2 do self.wheels[i] = { contact = true, surface = "dirt", slide = 0, width = 0.5, right = Vector3.zAxis, normal = Vector3.yAxis } end
	return self
end

-- the jockey stands in the stirrups (they move with the back) and takes the rest with his knees
local STIRRUP = Vector3.new(0, 2.1, 0.1)
function Rival.sit(base, phase, run)
	local at = base * STIRRUP
	local pitch = math.asin(math.clamp(base.LookVector.Y, -1, 1))
	local down = Vector3.new(at.X, STIRRUP.Y + (at.Y - STIRRUP.Y) * 0.55, at.Z)
	return CFrame.new(down) * CFrame.Angles(pitch * 0.45 + 0.05 * run * math.cos(2 * math.pi * (phase + 0.1)), 0, 0) * CFrame.new(-STIRRUP)
end

function Rival:move(dt, x, z, look, how)
	local cf = CFrame.lookAlong(Vector3.new(x, (how.floor or Carril.FLOOR) + Carril.HIGH, z), look)
	self.chassis.CFrame = cf
	local camera = Workspace.CurrentCamera
	local away = camera and (camera.CFrame.Position - cf.Position).Magnitude or 0
	self.away = away
	self.late += dt
	if away > FAR or self.late < (away < ALL and 0 or 0.04) then
		if self.fx and away > HEAR then self.fx:sleep() end
		return
	end
	local step = math.min(self.late, 0.1)
	self.late = 0
	local h, p = self.horse, self.how
	if not h then return end
	p.speed, p.steer, p.vy, p.front, p.hind, p.side = how.speed or 0, how.steer or 0, 0, FLAT.front, FLAT.hind, 0
	p.hand, p.nitro, p.ridden, p.rear = 0, how.spur or 0, true, how.rear == true
	h:pose(step, p)
	if self.joint then self.joint.Transform = self.unseat * Rival.sit(h.base, h.s.phase, math.clamp((p.speed - 16) / 20, 0, 1)) * self.seat end
	if away < HEAR then
		if not self.fx then
			self.sheet = self.sheet or Specs.forVehicle({ VehicleKey = "Caballo" })
			self.fx = Effects.new(self.model, self.sheet, false)
		end
		for _, w in ipairs(self.wheels) do w.point, w.right = cf.Position - Vector3.new(0, Carril.HIGH, 0), cf.RightVector end
		self.fx:update(step, {
			speed = p.speed, on = true, rolling = true, nitro = p.nitro, wheels = self.wheels, hooves = h.landed, steps = h.steps, breath = h.breath, rear = p.rear, jumps = 0,
			brake = false, reverse = false, air = false, shifted = 0, rpm = 0, throttle = 0,
		})
	elseif self.fx then self.fx:sleep() end
end

function Rival:destroy()
	if self.fx then self.fx:destroy() end
	self.fx, self.horse = nil, nil
	self.model:Destroy()
end

return Rival
