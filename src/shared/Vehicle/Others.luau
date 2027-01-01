--[[
  DE CERO A STREAMER - Others: every vehicle you are not driving yourself (client)

    local others = Others.new(remote)          remote = ReplicatedStorage.VehicleState (from Setup.startRelay), or nil
    others:listen(remote)                      when the remote arrives later
    others:update(dt, mine)                    every frame before physics; `mine` = the vehicle Drive is moving, or nil
    others:adopt(model, spins, horse)          you parked it: keep its wheels turned the way they were (and the horse it is)
    others:horseOf(model)                      the horse it is, if there is one: it goes on moving where it was when you get on
    others:send(dt, state)                     tells the players nearby what your vehicle is doing (about 10 times a second)

  Roblox already sends where each vehicle is. From that, and the small message its driver sends (steering, engine,
  how much the tires slide), this turns the wheels, moves the suspension, seats the rider of a motorcycle (Rider) and
  everybody in a car (Cabin), and makes the engine and tires sound. Horses run, slide and jump the same way (Horse), and one that waits for its rider
  keeps breathing, looks around, swishes its tail and blows now and then.
  Vehicles far away or parked and untouched cost nothing.
]]

local Workspace = game:GetService("Workspace")

local Rig = require(script.Parent.Rig)
local Specs = require(script.Parent.Specs)
local Ground = require(script.Parent.Ground)
local Effects = require(script.Parent.Effects)
local Rider = require(script.Parent.Rider)
local Cabin = require(script.Parent.Cabin)
local Horse = require(script.Parent.Horse)
local Chute = require(script.Parent.Chute)

local Others = {}
Others.__index = Others

local FULL, WHEELS_ONLY, HEAR = 130, 360, 190   -- studs: moving arms and rays / just wheels / sound and smoke
local MOST_SOUNDS = 5
local SEEN = 220                                -- the people in a car sit as they should this close
local ALIVE = 90                                -- a horse nobody rides still moves this close; it is heard at two thirds of that

---------------------------------------------------------------------
-- The message: 10 bytes
---------------------------------------------------------------------
Others.StateBytes = 10
local function byte(x) return math.clamp(math.floor(x + 0.5), 0, 255) end
function Others.pack(s)
	local b = buffer.create(Others.StateBytes)
	local flags = (s.on and 1 or 0) + (s.brake and 2 or 0) + (s.reverse and 4 or 0) + ((s.nitro or 0) > 0.5 and 8 or 0) + (s.air and 16 or 0)
		+ (s.rear and 32 or 0) + ((s.hand or 0) > 0.5 and 64 or 0) -- (a horse: up on its hind legs, sliding to a stop)
	buffer.writeu8(b, 0, flags)
	buffer.writei8(b, 1, math.clamp(math.floor(s.steer / 0.75 * 127 + 0.5), -127, 127))
	buffer.writeu8(b, 2, byte(s.rpm / 1.1 * 255))
	buffer.writeu8(b, 3, byte(s.throttle * 255))
	buffer.writeu8(b, 4, byte(s.slideF * 4))
	buffer.writeu8(b, 5, byte(s.slideR * 4))
	buffer.writei16(b, 6, math.clamp(math.floor(s.wheel * 64 + 0.5), -32000, 32000))
	buffer.writeu8(b, 8, (s.shifted or 0) % 256)
	return b
end
function Others.unpack(b)
	if typeof(b) ~= "buffer" or buffer.len(b) ~= Others.StateBytes then return nil end
	local flags = buffer.readu8(b, 0)
	local function has(bit) return bit32.band(flags, bit) ~= 0 end
	return {
		on = has(1), brake = has(2), reverse = has(4), nitro = has(8) and 1 or 0, air = has(16), rear = has(32), hand = has(64) and 1 or 0,
		steer = buffer.readi8(b, 1) / 127 * 0.75,
		rpm = buffer.readu8(b, 2) / 255 * 1.1,
		throttle = buffer.readu8(b, 3) / 255,
		slideF = buffer.readu8(b, 4) / 4,
		slideR = buffer.readu8(b, 5) / 4,
		wheel = buffer.readi16(b, 6) / 64,
		shifted = buffer.readu8(b, 8),
	}
end

---------------------------------------------------------------------
function Others.new(remote)
	local self = setmetatable({ cars = {}, remote = remote, sinceList = 10, sinceSent = 0, spins = {} }, Others)
	self.spins = setmetatable({}, { __mode = "k" })
	self.horses = setmetatable({}, { __mode = "k" })
	self.heard = setmetatable({}, { __mode = "k" })
	if remote then self:listen(remote) end
	return self
end

function Others:listen(remote)
	self.remote = remote
	remote.OnClientEvent:Connect(function(model, state)
		local s = typeof(model) == "Instance" and Others.unpack(state)
		if s then
			s.at = os.clock()
			self.heard[model] = s
		end
	end)
end

function Others:adopt(model, spins, horse)
	self.spins[model], self.horses[model] = spins, horse
end
function Others:horseOf(model)
	local car = self.cars[model]
	return car and car.horse or self.horses[model]
end

function Others:send(dt, s)
	if not self.remote then return end
	self.sinceSent += dt
	if self.sinceSent < 0.1 then return end
	local b = Others.pack(s)
	local text = buffer.tostring(b)
	-- nothing new: once in a while is enough
	if text == self.lastSent and self.sinceSent < 0.6 then return end
	self.lastSent, self.sinceSent = text, 0
	pcall(function() self.remote:FireServer(b) end)
end

-- keeps the list of vehicles up to date, a few times per second
function Others:list(mine)
	local cam = Workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position or Vector3.zero
	local seen = {}
	for _, m in ipairs(Workspace:GetChildren()) do
		if m ~= mine and Ground.isVehicle(m) then
			local chassis = m:FindFirstChild("Chassis")
			local d = (chassis.Position - eye).Magnitude
			if d < WHEELS_ONLY then
				local car = self.cars[m]
				if not car then
					local rig = Rig.open(m)
					if rig then
						local sheet = Specs.forVehicle(m:GetAttributes())
						car = { model = m, chassis = chassis, rig = rig, sheet = sheet, spin = {}, rise = {}, steer = 0, rpm = 0, throttle = 0, slideF = 0, slideR = 0 }
						local old = self.spins[m]
						for i in ipairs(rig.wheels) do car.spin[i], car.rise[i] = old and old[i] or 0, 0 end
						if sheet.animal then
							car.horse, car.legs, self.horses[m] = self.horses[m], 0, nil
							car.how, car.waits = {}, { on = false, speed = 0, wheels = {} }
						end
						car.changed = m.AttributeChanged:Connect(function(n)
							if n == "RideHeight" or n == "BaseRideHeight" then car.sheet, car.rest = Specs.forVehicle(m:GetAttributes()), nil end
						end)
						self.cars[m] = car
					end
				end
				if car then
					car.distance = d
					seen[m] = car
				end
			end
		end
	end
	for m, car in pairs(self.cars) do
		if seen[m] ~= car then self:drop(m) end
	end
	-- only the closest few make noise and smoke
	local order = {}
	for m, car in pairs(self.cars) do
		local seat = m:FindFirstChild("Seat")
		car.driven = seat ~= nil and seat:IsA("VehicleSeat") and seat.Occupant ~= nil
		car.sounds = car.driven or (car.horse ~= nil and car.distance < ALIVE * 0.67)
		if car.distance < HEAR and (car.sounds or car.fx) then table.insert(order, car) end
	end
	table.sort(order, function(a, b) -- (a horse that only stands there comes last)
		if a.driven ~= b.driven then return a.driven end
		return a.distance < b.distance
	end)
	for i, car in ipairs(order) do
		if i <= MOST_SOUNDS and car.sounds then
			car.fx = car.fx or Effects.new(car.model, car.sheet, false)
		elseif car.fx and i > MOST_SOUNDS then
			car.fx:destroy()
			car.fx = nil
		end
	end
	for _, car in pairs(self.cars) do
		if car.fx and car.distance >= HEAR then
			car.fx:destroy()
			car.fx = nil
		end
	end
end

function Others:drop(m)
	local car = self.cars[m]
	if not car then return end
	self.spins[m], self.horses[m] = car.spin, car.horse
	car.changed:Disconnect()
	if car.fx then car.fx:destroy() end
	if car.rider then car.rider:free() end
	if car.cabin then car.cabin:free() end
	if car.chute then car.chute:destroy() end
	self.cars[m] = nil
end

local function toward(a, b, k) return a + (b - a) * k end

-- a horse: `how` as in Horse:pose. The further away, the fewer pictures per second it gets
local NONE = {}
local function legs(car, dt, how)
	car.legs += dt
	local every = car.distance < 60 and 0 or car.distance < FULL and 0.03 or 0.07
	if car.legs < every then return false end
	car.horse:pose(math.min(car.legs, 0.1), how)
	car.legs = 0
	return true
end
-- nobody on it, and it has not moved for a while
local function waiting(car, dt)
	if not car.horse and car.distance < ALIVE then car.horse = Horse.new(car.model, car.rig) end -- (parts of it arrived late)
	local h, s = car.horse, car.waits
	if not h or car.distance > ALIVE or not h:alive() then
		if car.fx then car.fx:sleep() end
		return
	end
	local how = car.how
	how.speed, how.steer, how.vy, how.hand, how.rear, how.nitro, how.ridden = 0, 0, 0, 0, false, 0, false
	local moved = legs(car, dt, how)
	if car.fx then
		s.hooves, s.steps, s.breath = moved and h.landed or NONE, h.steps, false
		car.fx:update(dt, s)
	end
end

function Others:car(car, dt)
	local rig, chassis = car.rig, car.chassis
	if not rig:alive() then return self:drop(car.model) end
	local vel = chassis.AssemblyLinearVelocity
	local speed = vel.Magnitude
	local cf = chassis.CFrame * rig.frame
	-- whoever sits in it, also while it is parked
	if car.cabin == nil then car.cabin = Cabin.new(car.model, rig) or false end
	if car.cabin and car.distance < SEEN then
		local ahead = vel:Dot(cf.LookVector)
		car.cabin:pose(dt, {
			steer = car.steer, side = -chassis.AssemblyAngularVelocity:Dot(cf.UpVector) * ahead,
			push = math.clamp((ahead - (car.ahead or ahead)) / math.max(dt, 0.001), -60, 60),
		})
		car.ahead = ahead
	end
	-- parked and untouched for a moment: leave it alone
	if speed > 0.15 or car.driven or not car.rest or (cf.Position - car.rest).Magnitude > 0.01 then
		car.rest, car.still = cf.Position, 0
	else
		car.still += dt
		if car.still > 0.6 then
			if car.sheet.animal then waiting(car, dt) elseif car.fx then car.fx:sleep() end
			return
		end
	end

	-- behind the finish line of the drag strip
	car.chute = car.chute or Chute.new(car.model, chassis)
	local opened = car.chute.opened
	car.chute:update(dt)
	if car.fx and car.chute.opened ~= opened then car.fx:chute() end

	local heard = self.heard[car.model]
	local now = os.clock()
	local state = car.driven and heard and now - heard.at < 2.5 and heard or nil
	local k = 1 - math.exp(-14 * dt)
	car.steer = toward(car.steer, state and state.steer or 0, k)
	car.rpm = toward(car.rpm, state and state.rpm or 0.12, k)
	car.throttle = toward(car.throttle, state and state.throttle or 0, k)
	car.slideF = toward(car.slideF, state and state.slideF or 0, k)
	car.slideR = toward(car.slideR, state and state.slideR or 0, k)

	local up, right, look = cf.UpVector, cf.RightVector, cf.LookVector
	local forward = vel:Dot(look)
	local full = car.distance < FULL
	local lift = car.sheet.lift or 0
	local wheels = {}
	local front, back = false, false -- is there ground under them?
	local how = car.how -- (a horse)
	if how then
		car.horse = car.horse or Horse.new(car.model, rig)
		how.front, how.hind, how.side = nil, nil, 0
	end
	for i, w in ipairs(rig.wheels) do
		local ends = w.front and car.sheet.front or car.sheet.rear
		local rise, hit = car.rise[i], nil
		if full then
			local center = chassis.CFrame:PointToWorldSpace(w.center)
			hit = Ground.ray(center + up * 1.6, up * -(1.6 + w.radius + lift + ends.droop + 0.3))
			local want = hit and (w.radius - ((center - hit.Position):Dot(up))) or -(lift + ends.droop)
			rise = toward(rise, math.clamp(want, -lift - ends.droop, -lift + ends.bump), 1 - math.exp(-30 * dt))
			if hit then if w.front then front = true else back = true end end
		else
			rise = -lift
		end
		if how and car.horse and (hit or not full) then
			how[w.front and "front" or "hind"] = car.horse:ground(i, rise)
			if hit then how.side -= hit.Normal:Dot(right) / math.max(hit.Normal:Dot(up), 0.3) / 2 end
		end
		car.rise[i] = rise
		-- driven wheels turn as fast as the driver says (burnouts); the rest roll with the road
		local rim = forward
		if not w.front and state then rim = state.wheel end
		car.spin[i] = (car.spin[i] + rim / w.radius * dt) % (2 * math.pi)
		rig:pose(i, rise, w.front and car.steer or 0, car.spin[i], not full)
		if full and car.fx then
			wheels[#wheels + 1] = {
				point = hit and hit.Position, normal = hit and hit.Normal, right = right, contact = hit ~= nil,
				surface = hit and Ground.surface(hit.Material) or "asphalt",
				slide = w.front and car.slideF or car.slideR, width = w.width,
			}
		end
	end
	local stepped = false
	if how and car.horse and car.horse:alive() then
		how.speed, how.steer, how.vy = forward, car.steer, vel.Y
		how.hand, how.rear, how.nitro, how.ridden = state and state.hand or 0, state ~= nil and state.rear, state and state.nitro or 0, car.driven
		stepped = legs(car, dt, how)
	end
	-- somebody on a motorcycle: how it leans and pitches says how they sit
	if full and car.driven then
		if car.rider == nil then car.rider = Rider.new(car.model, rig) or false end
		if car.rider then
			local nose = math.asin(math.clamp(look.Y, -1, 1))
			local flying = not front and not back
			local over = flying and up.Y < 0.3
			local wheelie = (back and not front) and math.clamp((nose - 0.15) / 0.4, 0, 1) or 0
			local sits = {
				steer = car.steer, gas = car.throttle, brake = state ~= nil and state.brake and 1 or 0, speed = forward,
				lean = math.asin(math.clamp(-right.Y, -1, 1)), air = flying and not over,
				up = over and 0.45 or 0, back = over and 0.9 or wheelie, nod = over and 0.4 or -nose * 0.75 * wheelie,
			}
			if car.horse then
				sits.up, sits.back, sits.nod = over and 0.45 or math.clamp((nose - 0.3) * 2, 0, 0.8), 0, 0
				sits = car.horse:rider(sits)
			end
			car.rider:pose(dt, sits)
		end
	end
	if car.fx then
		if car.driven then
			local h = car.horse
			car.fx:update(dt, {
				speed = speed, rpm = car.rpm, throttle = car.throttle, on = true, rolling = true, shifted = state and state.shifted or 0,
				brake = state ~= nil and state.brake, reverse = state ~= nil and state.reverse, nitro = state and state.nitro or 0, wheels = wheels,
				hooves = h and (stepped and h.landed or NONE), steps = h and h.steps, breath = stepped and h.breath, rear = how and how.rear,
				jumps = how and (state and state.shifted or 0), -- (a horse has no gears: that byte says how many times it has jumped)
				air = how and state ~= nil and state.air,
			})
		else
			car.fx:sleep()
		end
	end
end

function Others:update(dt, mine)
	self.sinceList += dt
	if mine and self.cars[mine] then self:drop(mine) end
	if self.sinceList > 0.35 then
		self.sinceList = 0
		self:list(mine)
	end
	Ground.refresh()
	for _, car in pairs(self.cars) do self:car(car, dt) end
end

return Others
