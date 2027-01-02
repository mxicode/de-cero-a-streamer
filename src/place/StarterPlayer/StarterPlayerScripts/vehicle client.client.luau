--[[
  DE CERO A STREAMER - Vehicle client v28 - real driving

  WHERE IT GOES: StarterPlayer > StarterPlayerScripts > "vehicle client" (LocalScript).
  The driving itself is in ReplicatedStorage > Shared > Vehicle:
      Physics   suspension, tires, engine, gearbox, brakes (the simulation)   Specs    the design sheet of each vehicle
      Rig       joints of the wheels and suspension arms                      Drive    moves your vehicle
      Controls  phone, keyboard, gamepad                                      Camera   chase camera
      Cockpit   how the pedals and buttons look          Ui  colors, layout   Options  the window CONTROLES
      Dash      gauges                                   Haptics  vibration   Effects  engine, tires, smoke, skid marks
      Engines   how each engine sounds                   Rider    how somebody sits on the motorcycle
      Cabin     how somebody sits in a car, under its roof
      Horse     how a horse moves                        Hooves   how it sounds, its dust
      Nitro     the bottle and its button                Chute    the parachute behind the finish line of the drag strip
      Lead      somebody holds what I ride or drive (the starting gate of the horse races, the start line of the drag strip)
      Others    everybody else's vehicles                                     Setup    server side
  This script puts them together: getting on and off, nitro, garage extras, messages, MOTO / CABALLO / TROCA buttons.

  CONTROLS
  - Phone (appear only while driving)
      bottom left  = a small button that slides from side to side: further turns harder. A thumb around it works too
      bottom right = ACELERAR and FRENO (hold FRENO when stopped to go in reverse; slide down on a pedal to ease it),
                     DERRAPE = handbrake for drifting (slide the thumb from the gas onto it), NITRO,
                     CABALLITO (motorcycle, above the gas) = front wheel up while it is held; off a ramp it is a backflip.
                     On the horse: ARRE, FRENO, RAYAR (slides to a stop), ESPUELAS (a sprint) and SALTAR (jumps; while it
                     stands still, CABALLITO: up on its hind legs)
      above them   = CLIP, big and round (the stream panel draws it: Shared/Stream/ClipButton), and next to it camera, back on
                     the road, and the gear: how fast it turns, size of the pedals, steering on the right, vibration.
                     vehicleServer keeps it for the next visit
      drag anywhere else = look around     BAJAR = get off
  - PC: W S A D or arrows, Space handbrake, F get off, Shift or N nitro, V camera, B look back, R / Q shift by hand,
        T back on the road, X tricks on the motorcycle and jumps on the horse, H L M garage extras, right mouse button looks
  - Gamepad: triggers and left stick, A handbrake, X nitro, Y get off, RB / LB shift (motorcycle and horse: LB = tricks),
        right stick look, R3 camera

  v28: the drag strip is 800 studs long. In a race NITRO (on the horse ESPUELAS) lights up when the next mark is blue: pressed
       there it opens the bottle and changes gear at once, so one thumb is enough for both (Carrera/Mine).
  v27: it says when hands are busy with the vehicle (attribute Manos of DriveControls), so the phone's window for saving a clip
       does not come up over a burnout or in the starting gate. The line of numbers ends with what became of that window.
  v26: a big CLIP button above the gas, one push of the thumb away.
  v25: nobody's head comes through the roof any more (Cabin). In a race one shifts by oneself: the pedal says CAMBIO or ARRE and
       lights up when it is time (Carrera/Mine), and behind the line the pedals make room for the photo finish from the sky.
  v24: the races on the drag strip (src/client/Arrancones): on the start line somebody else holds the vehicle until the green
       light, and gas spins the back tires on the spot until then.
  v23: the horse races (src/client/Carril): in the starting gate somebody else holds the horse until the bell rings (Lead).
  v22: the horse: as fast and as strong as the motorcycle, with everything that one has got in the garage. It walks, trots
       and gallops, jumps, slides to a stop and stands up. One look for each side of the map. And when Chuy's nitro
       overheats an engine, only that vehicle is slow for a while, not the next one you get on.
  v21: every vehicle has nitro, the motorcycle too, in four levels that fit what it is: 1 comes with it, 2 and 3 are sold in
       the garage, 4 is Chuy's. Small lights on the button and the color of the flames show the level. Three cars are
       faster, and behind the finish line of the drag strip a parachute opens for anybody over 150 km/h.
  v20: the steering button is always there. (Tilting the phone was a choice in the window CONTROLES. It hid the button, was
       kept for the next visits, and nothing on the screen said why the car would not turn.) The speed does not blink.
  v19: every car has nitro. Hold NITRO and it burns until you let go; a tap burns all of it. It fills up by itself, four
       times faster while drifting or flying. Flames out of the car's own exhaust, its own sound (Effects, Engines).
  v18: every engine sounds like what it is (Engines); a real motorcycle with a rider who holds on to it (Rider) and does
       tricks: wheelies and backflips (TRICKS in Physics).
  v17: every vehicle slides accurately and climbs any natural ground.
  v16: the steering is the sliding button again, much smaller, and the stream chat gets the room.
  v15: new driving screen: pedals, drawn icons (the phone has no letters for some of the old ones),
       better gauges, vibration, and the window CONTROLES.
  v14: the motorcycle slides and climbs like the Razers.
  v13: the Razers climb any natural ground (see CLIMBING in Physics); the camera looks along the slope.
  v12: the slingshot and the Razers slide the way the stick asks (see SLIDING in Physics).
  v11: the hover box is gone. Every vehicle is a real simulation now (weight, springs, tires, engine, gears), the
       wheels, hubs, arms and shocks of the models finally move, with engine and tire sound, smoke, skid marks,
       brake lights, a chase camera, handbrake and drifting. Fixes: CORNETA / LUCES / MÚSICA buttons had no size on
       phones and their keys H / L / M never worked.
  v10: Chuy's mods (CORNETA, LUCES, MÚSICA, straight pipes, nitro casero).  v8: garage upgrades and nitro.
  v6: TROCA button.  v5-v3: trucks and rentals.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local event = ReplicatedStorage:WaitForChild("VehicleEvent")

local Vehicle = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Vehicle")
local Drive = require(Vehicle:WaitForChild("Drive"))
local Controls = require(Vehicle:WaitForChild("Controls"))
local Camera = require(Vehicle:WaitForChild("Camera"))
local Dash = require(Vehicle:WaitForChild("Dash"))
local Options = require(Vehicle:WaitForChild("Options"))
local Haptics = require(Vehicle:WaitForChild("Haptics"))
local Ui = require(Vehicle:WaitForChild("Ui"))
local Effects = require(Vehicle:WaitForChild("Effects"))
local Engines = require(Vehicle:WaitForChild("Engines"))
local Rider = require(Vehicle:WaitForChild("Rider"))
local Cabin = require(Vehicle:WaitForChild("Cabin"))
local Horse = require(Vehicle:WaitForChild("Horse"))
local Nitro = require(Vehicle:WaitForChild("Nitro"))
local Chute = require(Vehicle:WaitForChild("Chute"))
local Lead = require(Vehicle:WaitForChild("Lead"))
local Others = require(Vehicle:WaitForChild("Others"))
local Ground = require(Vehicle:WaitForChild("Ground"))

local function corner(parent, px)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end

---------------------------------------------------------------------
-- MOTO / CABALLO / TROCA buttons (the HUD menu puts them in its list)
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "VehicleHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 22 -- messages are on top of the chat and the driving screen
gui.Parent = playerGui

local function vehicleButton(name, y, text, color, attribute, take, store)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Position = UDim2.new(0, 12, 0.5, y)
	b.Size = UDim2.new(0, 96, 0, 44)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 17
	corner(b, 10)
	local function refresh()
		b.Visible = (player:GetAttribute("Origin") or "") ~= ""
		local out = player:GetAttribute(attribute)
		b.Text = out and "GUARDAR" or text
		b.BackgroundColor3 = out and Color3.fromRGB(70, 70, 80) or color
	end
	player:GetAttributeChangedSignal("Origin"):Connect(refresh)
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
	refresh()
	b.Activated:Connect(function() event:FireServer(player:GetAttribute(attribute) and store or take) end)
	b.Parent = gui
end
vehicleButton("MotoButton", 54, "🛵 MOTO", Color3.fromRGB(40, 170, 200), "HasMoped", "spawn", "despawn")
vehicleButton("CaballoButton", 158, "🐴 CABALLO", Color3.fromRGB(150, 92, 48), "HasHorse", "horse", "horseAway")
vehicleButton("TrocaButton", 106, "🛻 TROCA", Color3.fromRGB(235, 110, 30), "HasTruck", "truck", "truckAway")

-- on-screen message (the Roblox corner notification is easy to miss on phones)
local toastLabel = Instance.new("TextLabel")
toastLabel.Name = "Toast"
toastLabel.AnchorPoint = Vector2.new(0.5, 0)
toastLabel.Position = UDim2.new(0.5, 0, 0, 70)
toastLabel.Size = UDim2.new(0.6, 0, 0, 44)
toastLabel.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
toastLabel.BackgroundTransparency = 0.15
toastLabel.TextColor3 = Color3.new(1, 1, 1)
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextScaled = true
toastLabel.Visible = false
corner(toastLabel, 10)
local tsc = Instance.new("UITextSizeConstraint")
tsc.MaxTextSize = 18
tsc.Parent = toastLabel
local tpad = Instance.new("UIPadding")
tpad.PaddingLeft, tpad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
tpad.PaddingTop, tpad.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
tpad.Parent = toastLabel
toastLabel.Parent = gui
-- the races (src/client/Carril, src/client/Arrancones) write in the same place: "letras" = their clock and big letters, "pulso" = one is
-- racing, with the marks for the next change or ARRE, "tarjeta" = the card with the result, which reaches down to the gauges; nil =
-- the place is free
local RACES = { "CarrilHUD", "ArranconesHUD" }
local function race()
	for _, name in ipairs(RACES) do
		local g = playerGui:FindFirstChild(name)
		local full = g and g:GetAttribute("Ocupado")
		if full then return full end
	end
	return nil
end
-- up in the sky, where it covers nothing. During a mission its text and clock are there: then with the mission's messages
local function placeToast()
	local c = workspace.CurrentCamera
	if not c then return end
	local sky = Ui.sky(gui.AbsoluteSize.X > 50 and gui.AbsoluteSize.X or c.ViewportSize.X, c.ViewportSize)
	local mission = playerGui:FindFirstChild("MissionHUD")
	local status = mission and mission:FindFirstChild("Status")
	local stack = playerGui:FindFirstChild("MissionMessages") and playerGui.MissionMessages:FindFirstChild("Toasts")
	if (status and status.Visible or race()) and stack then
		toastLabel.AnchorPoint, toastLabel.Size = Vector2.zero, UDim2.new(1, 0, 0, 40)
		toastLabel.LayoutOrder, toastLabel.Parent = -1, stack
	else
		toastLabel.AnchorPoint, toastLabel.Size = Vector2.new(0.5, 0), UDim2.fromOffset(sky.w, 46 * sky.k)
		toastLabel.Position, toastLabel.Parent = UDim2.fromOffset(sky.x, sky.y + 26), gui
	end
end
-- a hint (how to drive) waits until a race is over, one after the other; everything else only waits for the card
local toastId, showing, waiting = 0, nil, {}
local toast
local function nextToast()
	if #waiting == 0 or toastLabel.Visible or race() then return end
	local w = table.remove(waiting, 1)
	toast(w[1], w[2], w[3])
end
function toast(text, seconds, hint)
	local busy = race()
	if busy and (hint or busy == "tarjeta") then
		if hint or (seconds or 4) > 2 then table.insert(waiting, { text, seconds, hint }) end
		return
	end
	toastId += 1
	local my = toastId
	placeToast()
	showing = { text, seconds, hint }
	toastLabel.Text = text
	toastLabel.Visible = true
	task.delay(seconds or 4, function()
		if toastId ~= my then return end
		toastLabel.Visible = false
		nextToast()
	end)
end
local function hint(text, seconds) toast(text, seconds, true) end
event.OnClientEvent:Connect(function(kind, text)
	if kind == "toast" then toast(text) end
end)
for _, name in ipairs(RACES) do
	task.spawn(function()
		local g = playerGui:WaitForChild(name, 120)
		if not g then return end
		g:GetAttributeChangedSignal("Ocupado"):Connect(function()
			if not race() then
				task.delay(1.5, nextToast)
			elseif toastLabel.Visible then -- what is showing makes room
				if showing[3] or race() == "tarjeta" then
					table.insert(waiting, 1, showing)
					toastId += 1
					toastLabel.Visible = false
				else placeToast() end
			end
		end)
	end)
end

---------------------------------------------------------------------
-- Driving screen
---------------------------------------------------------------------
local screen = Instance.new("ScreenGui")
screen.Name = "DriveControls"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = false
screen.DisplayOrder = 20
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Enabled = false
screen.Parent = playerGui

local cam = Camera.new()
local car, fx, driving -- car = the vehicle this device is moving; driving = its model while you are at the wheel
local box -- the gears you hear and see on a motorcycle (Engines.box); nil on everything else
local rider -- how you sit on the motorcycle or the horse; nil on everything else
local crew -- how you and your passengers sit in a car; nil on everything else
local horse -- the horse you are on; nil on everything else
local chute -- the parachute of the car you are moving
local others = Others.new(nil)
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("VehicleState", 60)
	if remote then others:listen(remote) end
end)
Effects.fetch("MOTO") -- everybody's first vehicle: its sound is here before they get on
gui.CaballoButton.Activated:Connect(function() Effects.fetch("CABALLO") end) -- (the horse's, while it is on its way)

local lastReset = -10
local function getOff()
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid then humanoid.Sit = false end
end
local haptics = Haptics.new(workspace) -- vibration of phones and gamepads
local function feel(kind) haptics:play(kind) end
local options
local controls = Controls.new(screen, {
	exit = getOff,
	camera = function() if not Lead.sky then toast("Cámara: " .. cam:next(), 1.2) end end,
	reset = function()
		if car and driving and os.clock() - lastReset > 3 then
			lastReset = os.clock()
			car:rescue("volver")
		end
	end,
	mod = function(name) if driving then event:FireServer(name) end end,
	options = function() options:toggle() end,
	feel = feel,
})
local dash = Dash.new(screen)

local has = { nitro = false, mods = false, trick = false, animal = false } -- which buttons this vehicle needs; the chat and the messages use the room of the others
local function needs(model)
	local nitro = model:GetAttribute("NitroPower") ~= nil
	local mods = model:GetAttribute("Corneta") == true or model:GetAttribute("Estrobos") == true or model:GetAttribute("Bocinas") == true
	local trick = car ~= nil and (car.spec.trick or car.spec.jump) ~= nil
	local animal = car ~= nil and car.spec.animal == true
	local new = nitro ~= has.nitro or mods ~= has.mods or trick ~= has.trick or animal ~= has.animal
	if nitro and not animal then Effects.fetch("NITRO") end
	has.nitro, has.mods, has.trick, has.animal = nitro, mods, trick, animal
	return new
end
local function layout()
	local size, c = screen.AbsoluteSize, workspace.CurrentCamera
	local W, H = size.X, size.Y
	if W < 50 or H < 50 then
		if not c then return end
		W, H = c.ViewportSize.X, c.ViewportSize.Y - GuiService:GetGuiInset().Y
	end
	local plan = controls:layout(W, H, c and Ui.chat(c.ViewportSize), has)
	dash:place(plan.Dash)
	options:fit(W, H)
	placeToast()
	screen:SetAttribute("Left", plan.left) -- the stream chat ends there
	screen:SetAttribute("Talk", plan.talk) -- and the mission messages go there
	local clip = plan.Clip
	screen:SetAttribute("Clip", clip and Vector3.new(clip.x, clip.y, clip.w) or nil) -- and the big CLIP button (StreamHUDv2)
end

-- the player's own way to drive (the window CONTROLES). vehicleServer keeps it and gives it back in the attribute
options = Options.new(playerGui, {
	feel = feel,
	change = function(choice, text)
		haptics.on = choice.vibracion ~= "no"
		controls:choose(choice)
		layout()
		if text then event:FireServer("controles", text) end
	end,
})
local function recall()
	local text = player:GetAttribute("Controles")
	if text then options:load(text) end
end
player:GetAttributeChangedSignal("Controles"):Connect(recall)
recall()
layout()
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end

---------------------------------------------------------------------
-- Nitro and Chuy's extras
---------------------------------------------------------------------
local bottles = setmetatable({}, { __mode = "k" }) -- [vehicle] = its nitro (Nitro), with `left` = when you got off, `hot` = until when its engine is too hot
local bottle = Nitro.new() -- the one of the vehicle you are on
local function overheated() return (bottle.hot or 0) > os.clock() end -- (this vehicle, not the next one you get on)
local lastGas, lastPop = 0, 0

-- drifting, flying, on the back wheel: something worth watching fills the bottle up faster
local function showing(sim)
	if sim.trick.mode ~= nil or (sim.airTime or 0) > 0.25 then return 1 end
	return math.abs(sim.forward or 0) > 8 and sim.pilot.mix or 0
end

local function extras(model, input, dt)
	local maxSpeed = car.spec.maxSpeed
	input.limp = overheated() and not Lead.race
	-- straight pipes: pop when you lift off the gas going fast
	if model:GetAttribute("EscapeDirecto") and lastGas > 0.5 and input.gas < 0.1 and car.sim.forward > maxSpeed * 0.55 and os.clock() - lastPop > 0.7 then
		lastPop = os.clock()
		event:FireServer("petardeo")
	end
	lastGas = input.gas

	local power = model:GetAttribute("NitroPower")
	if power then
		local opened, closed = bottle.opened, bottle.closed
		input.nitro = bottle:update(dt, {
			time = model:GetAttribute("NitroTime") or 3, recharge = model:GetAttribute("NitroRecharge") or 20,
			held = input.nitro and not overheated(), gas = input.gas, brake = (chute.open or Lead.holds) and 1 or input.brake, fun = showing(car.sim), dry = Lead.race ~= nil,
		})
		if input.nitro and input.gas < 0.05 then input.gas = 1 end -- after a tap the thumb is on its way back to the gas
		if bottle.opened ~= opened then
			feel("nitro")
			cam:hit(0.2)
		end
		-- Chuy's is not made for this engine: the more of it at once, the easier it overheats
		if bottle.closed ~= closed and model:GetAttribute("NitroCasero") and not Lead.race and math.random() < 0.25 * bottle.burnt then
			bottle.hot = os.clock() + 8
			event:FireServer("sobrecalentado")
		end
	else input.nitro = false end
	input.nitroPower, input.nitroAccel, input.nitroPush = power or 1, model:GetAttribute("NitroAccel") or 2, model:GetAttribute("NitroPush")
end
local function nitroText(model)
	if model:GetAttribute("NitroPower") == nil then return nil end
	local go, name = "¡NITRO!", "NITRO"
	if has.animal then go, name = "¡CÓRRELE!", "ESPUELAS" end
	return bottle.on and go or bottle:ready() and name or math.floor(bottle.charge * 100) .. "%"
end
-- 1 = the one it came with, 2 and 3 from the garage, 4 = Chuy's
local function nitroLevel(model) return model:GetAttribute("NitroNivel") or 1 end

---------------------------------------------------------------------
-- The motorcycle's tricks: what the button says, how long the front wheel has been up, and what was done in the air
-- (how it does them is in Physics; the server measures them by itself for the stream, see Streaming)
---------------------------------------------------------------------
local stunt = { up = 0, gap = 0, shown = 0, flips = 0, landed = 0 }
local FLIPS = { "¡MORTAL!", "¡DOBLE MORTAL!", "¡TRIPLE MORTAL!" }
local calm = false -- a horse that stands still: the same button makes it stand up on its hind legs
local function trickText()
	if not (car and has.trick) then return nil end
	local sim = car.sim
	if has.animal then
		calm = math.abs(sim.forward or 0) < (calm and 4.5 or 3) and (sim.airTime or 0) < 0.12
		return calm and "CABALLITO" or "SALTAR"
	end
	calm = false
	return (sim.trick.mode == "mortal" or (sim.airTime or 0) > 0.12) and "MORTAL" or "CABALLITO"
end
local function tricks(dt)
	local sim, t = car.sim, car.sim.trick
	-- on the back wheel: the seconds count up while it lasts (a bump that lets go of the ground for a moment is fine)
	local on = t.mode == "caballito" and not sim.wheels[1].contact and math.abs(sim.forward or 0) > 3
	if on then
		stunt.up += dt + stunt.gap
		stunt.gap = 0
		if stunt.up > 0.8 and stunt.up - stunt.shown >= 0.1 then
			stunt.shown = stunt.up
			toast(string.format("CABALLITO  %.1f s", stunt.up), 1.6)
		end
	elseif stunt.up > 0 then
		stunt.gap += dt
		if stunt.gap > 0.35 then stunt.up, stunt.gap, stunt.shown = 0, 0, 0 end
	end
	-- turned over and back on its wheels
	if t.flips ~= stunt.flips and sim.grounded and sim.grounded > 0 then
		stunt.landed += dt
		if stunt.landed > 0.15 then
			local n = t.flips - stunt.flips
			stunt.flips, stunt.landed = t.flips, 0
			if n > 0 and sim.up.y > 0.5 then
				toast(FLIPS[math.min(n, #FLIPS)], 2)
				feel("trick")
			end
		end
	end
end

---------------------------------------------------------------------
-- Getting on and off
---------------------------------------------------------------------
local hinted = {}
local function hints(model)
	local touch = UserInputService.TouchEnabled
	if has.animal then
		if not hinted.horse then
			hinted.horse = true
			hint(touch and "Desliza el botón para dar vuelta · SALTAR para brincar · RAYAR para frenar derrapando" or "X: saltar · ESPACIO: rayar (frena derrapando) · V: cámara · F: bajarte", 7)
		elseif not hinted.rear then
			hinted.rear = true
			hint("Parado, mantén " .. (touch and "CABALLITO" or "X") .. ": ¡tu caballo se para de manos!", 6)
		end
		return
	end
	if car.spec.trick and not hinted.trick then
		hinted.trick = true
		if UserInputService.TouchEnabled then
			hint("Desliza el botón para dar vuelta · Sube el dedo a CABALLITO para levantar la moto", 7)
		else
			hint("X: caballito, y mortal en las rampas · ESPACIO: derrape · V: cámara · F: bajarte", 7)
		end
		return
	elseif car.spec.trick and not hinted.flip then
		hinted.flip = true
		hint("En una rampa, mantén " .. (UserInputService.TouchEnabled and "CABALLITO" or "X") .. " al salir volando: ¡MORTAL!", 6)
		return
	end
	if UserInputService.TouchEnabled then
		if not hinted.phone then
			hinted.phone = true
			hint("Desliza el botón para dar vuelta · Del ACELERADOR a DERRAPE para derrapar", 6)
		end
		return
	end
	local keys = {}
	if not hinted.pc then
		hinted.pc = true
		table.insert(keys, "ESPACIO: derrape · V: cámara · F: bajarte")
	end
	if model:GetAttribute("Corneta") then table.insert(keys, "CORNETA: H") end
	if model:GetAttribute("Estrobos") then table.insert(keys, "LUCES: L") end
	if model:GetAttribute("Bocinas") then table.insert(keys, "MÚSICA: M") end
	if #keys > 0 then hint(table.concat(keys, " · "), 6) end
end

-- the nitro gets its own message, once, when the first ones are gone and there is road ahead; and another one that there
-- are stronger ones, when the whole bottle it came with has burned for the first time
local sinceOn = 0
local function nitroHint(dt)
	if Lead.race or Lead.holds then return end -- (a race says what it needs by itself)
	sinceOn += dt
	if has.animal then
		if hinted.spurs or not has.nitro or sinceOn < 9 or not bottle:ready() or (car.sim.forward or 0) < 15 then return end
		hinted.spurs = true
		hint((UserInputService.TouchEnabled and "Pisa el botón azul: ¡ESPUELAS!" or "ESPUELAS: Shift o N (control: X)") .. " · Tu caballo descansa solo y las recupera", 7)
		return
	end
	if not hinted.nitro then
		if not has.nitro or sinceOn < 9 or not bottle:ready() or (car.sim.forward or 0) < 15 then return end
		hinted.nitro = true
		local how = UserInputService.TouchEnabled and "Pisa el botón azul para el NITRO" or "NITRO: Shift o N (control: X)"
		hint(how .. " · Se llena solo, y más rápido " .. (car.spec.trick and "en caballito o volando" or "si derrapas o vuelas"), 7)
	elseif not hinted.levels and has.nitro and nitroLevel(driving) == 1 and bottle.closed > 0 and not bottle.on and bottle.burnt > 0.95 then
		hinted.levels = true
		hint("Traes nitro nivel 1 de 4 · En Speeding Vibes hay más fuertes", 5)
	end
end

local function driverSeat()
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.Health > 0 and humanoid.SeatPart
	if seat and seat:GetAttribute("IsMoped") and seat:GetAttribute("OwnerUserId") == player.UserId then return seat end
	return nil
end

-- the car has stopped (or is gone): it stands on its own from here on
local function park()
	if not car then return end
	local spins = {}
	for i, w in ipairs(car.sim.wheels) do spins[i] = w.spin end
	others:adopt(car.model, spins, horse)
	car:close()
	fx:destroy()
	chute:destroy()
	if rider then rider:free() end
	if crew then crew:free() end
	car, fx, rider, crew, chute, horse = nil, nil, nil, nil, nil, nil
end

local lastSeat
-- how many gear changes so far, for the sounds, the gauges and the hands. A race counts its own (Lead.race): then only those
local gears = { off = 0, last = 0 }
local function changes(n)
	local r = Lead.race
	if r and r.gear then
		if not gears.at then gears.at, gears.from = n + gears.off, r.shifts end
		gears.last = gears.at + r.shifts - gears.from
		return gears.last
	elseif gears.at then gears.off, gears.at = gears.last - n, nil end
	return n + gears.off
end

local function getOn(seat)
	local model = seat.Parent
	Ground.riding(model:GetAttribute("VehicleKey") == "Caballo") -- (no motors in the plaza, but horses: ColisionVehiculos)
	if car and car.model == model and car.rig:alive() then
		car:resume() -- it was still rolling
	else
		park()
		car = Drive.new(model)
		if not car then return end -- part of it is still arriving; tries again next frame
		fx = Effects.new(model, car.spec, true)
		chute = Chute.new(model, car.chassis)
		box = Engines.box(car.spec.engine.sound, car.spec)
		rider = Rider.new(model, car.rig)
		crew = Cabin.new(model, car.rig)
		horse = car.spec.animal and (others:horseOf(model) or Horse.new(model, car.rig)) or nil
		gears.off, gears.at = 0, nil
	end
	driving, lastSeat = model, seat
	lastGas, sinceOn = 0, 0
	bottle = bottles[model] or Nitro.new()
	bottles[model] = bottle
	if bottle.left then bottle:rest(os.clock() - bottle.left, model:GetAttribute("NitroRecharge") or 20) end
	stunt.up, stunt.gap, stunt.shown, stunt.flips, stunt.landed = 0, 0, 0, car.sim.trick.flips, 0
	needs(model)
	screen.Enabled = true
	controls:show(true)
	layout()
	cam:start(model, car.chassis)
	hints(model)
end

-- stand next to the driver's door (or the other side, or behind), never inside the car
local function stepOut(model, seat)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local chassis = model:FindFirstChild("Chassis")
	if not (root and chassis and seat and seat.Parent) then return end
	local cf = chassis.CFrame
	if cf.UpVector.Y < 0.3 then return end
	local z = cf:PointToObjectSpace(seat.Position).Z
	local wide = (model:GetAttribute("HalfWidth") or chassis.Size.X / 2) + 2.4
	local long = (model:GetAttribute("HalfLength") or 4) + 2.6
	for _, at in ipairs({ Vector3.new(-wide, 0, z), Vector3.new(wide, 0, z), Vector3.new(0, 0, long), Vector3.new(0, 0, -long) }) do
		local flat = cf:VectorToWorldSpace(at)
		local from = cf.Position + Vector3.new(0, 2.5, 0)
		if not Ground.ray(from, flat) then
			local floor = Ground.ray(from + flat, Vector3.new(0, -12, 0))
			if floor then
				local look = cf.LookVector * Vector3.new(1, 0, 1)
				local stand = floor.Position + Vector3.new(0, 3.1, 0)
				task.delay(0.06, function()
					if root.Parent and not driverSeat() then
						char:PivotTo(CFrame.lookAlong(stand, look.Magnitude > 0.1 and look or Vector3.zAxis))
						root.AssemblyLinearVelocity = Vector3.zero
					end
				end)
				return
			end
		end
	end
end

-- "pedal" = a finger is on the gas, the brake or one of the others; "otro" = a starting gate or a start line holds the vehicle
local hands
local function busy(what)
	if what == hands then return end
	hands = what
	screen:SetAttribute("Manos", what)
end

local function getDown()
	local model = driving
	driving = nil
	busy(nil)
	for i = #waiting, 1, -1 do if waiting[i][3] then table.remove(waiting, i) end end
	Lead.off()
	bottle:close()
	bottle.left = os.clock()
	controls:show(false)
	options:close()
	screen.Enabled = false
	cam:stop()
	if rider then rider:hide(false) end
	if car and car.rig:alive() then
		car:leave()
		stepOut(model, lastSeat)
	else
		park()
	end
end

---------------------------------------------------------------------
-- Every frame, right before the physics
---------------------------------------------------------------------
local ground = {} -- one entry per wheel for the effects
local helpClock, lastCrash, falling, wasAir, shifts = 0, 0, 0, 0, 0
local MESSAGES = {
	agua = "¡Al agua! Te regresamos a la calle",
	fuera = "Te saliste del mapa, te regresamos a la calle",
	volcado = "¡Te volteaste! Ahí va otra vez",
	atorado = "Te atoraste, te regresamos a la calle",
}
local lastInput = { gas = 0, brake = 0, hand = 0, steer = 0 }

local function happenings()
	local sim = car.sim
	local now = os.clock()
	if car.crash > 6 and now - lastCrash > 0.25 then
		lastCrash = now
		local size = math.clamp((car.crash - 4) / 44, 0, 1)
		fx:crash(size)
		cam:hit(0.25 + 0.75 * size)
		feel("hit")
	end
	if has.animal then -- no gears and no ABS, but a beat for every stride of a gallop
		if horse and horse.gait > 2 then
			for _, h in ipairs(horse.landed) do if h.front and h.side == "D" then feel("hoof") end end
		end
	else
		local changed = changes(box and box.shifted or sim.shifted or 0)
		if changed ~= shifts then
			shifts = changed
			if math.abs(sim.forward or 0) > 6 then feel("gear") end
		end
		if sim.abs then feel("abs") end
	end
	-- landing after a jump
	if sim.grounded == 0 then
		falling, wasAir = -car.chassis.AssemblyLinearVelocity.Y, sim.airTime
	elseif wasAir > 0 then
		if wasAir > 0.22 and falling > 12 then
			local size = math.clamp((falling - 10) / 55, 0, 1)
			fx:land(size)
			cam:hit(0.15 + 0.5 * size)
			feel("hit")
		end
		wasAir = 0
	end
end

-- a horse: what its legs do, from what the simulation says (Horse)
local gallop = {}
local function run(dt, input)
	local sim, rig = car.sim, car.rig
	horse = horse or Horse.new(car.model, rig) -- (while parts of it are still arriving)
	if not horse then return end
	local how = gallop
	how.front, how.hind, how.side = nil, nil, 0
	for i, w in ipairs(sim.wheels) do
		if w.contact then
			how[w.front and "front" or "hind"] = horse:ground(i, w.y + w.bump - w.s - rig.wheels[i].modelY)
			how.side -= vector.dot(w.contactNormal, sim.right) / math.max(vector.dot(w.contactNormal, sim.up), 0.3) / 2
		end
	end
	how.speed, how.steer, how.vy = driving and Lead.walk or sim.forward or 0, sim.wheels[1].angle, car.chassis.AssemblyLinearVelocity.Y
	how.hand, how.nitro, how.ridden = input.hand or 0, sim.nitro, driving ~= nil
	local rear = driving ~= nil and calm and input.trick == true and input.gas < 0.05 and input.brake < 0.05
	if rear and not how.rear then player:SetAttribute("DeManos", (player:GetAttribute("DeManos") or 0) + 1) end -- (for the stream chat)
	how.rear = rear
	how.tact = Lead.race and Lead.race.tact or nil
	horse:pose(dt, how)
end

local loose = 0
local function show(dt)
	local sim = car.sim
	local front, rear, nf, nr, soft, rim = 0, 0, 0, 0, 0, 0
	local burn = driving and Lead.burn or 0 -- a burnout on the start line: it stands still, its back tires don't
	for i, w in ipairs(sim.wheels) do
		local g = ground[i] or {}
		ground[i] = g
		g.contact, g.point, g.normal, g.right = w.contact, w.contactPos, w.contactNormal, sim.right
		g.surface, g.slide, g.width = w.surfaceName, w.contact and w.slipSpeed or 0, w.width
		if burn > 0 and not w.front then g.slide = math.max(g.slide, 34 * burn) end
		if w.front then front += g.slide nf += 1 else rear += g.slide rim += w.omega * w.radius nr += 1 end
		if w.contact and (g.surface == "dirt" or g.surface == "sand" or g.surface == "grass") then soft += 1 end
	end
	for i = #sim.wheels + 1, #ground do ground[i] = nil end
	loose = soft / #sim.wheels
	local rpm, shifted, throttle = math.max(sim:revs(), 0.86 * burn), sim.shifted or 0, math.max(sim.throttle, burn)
	if box then
		rpm = box:update(dt, { rim = rim / math.max(1, nr) + 44 * burn, road = sim.forward or 0, throttle = throttle, air = sim.grounded == 0, reverse = sim.gear == -1, top = car.spec.maxSpeed * sim.extra })
		shifted = box.shifted
	end
	shifted = changes(shifted)
	if driving and Lead.race and Lead.race.rpm then rpm = Lead.race.rpm end
	local state = {
		speed = sim.speed or 0, rpm = rpm, throttle = throttle, on = driving ~= nil, shifted = shifted,
		brake = sim.brake > 0.08, reverse = sim.gear == -1, nitro = sim.nitro, air = sim.grounded == 0,
		wheels = ground, steer = sim.wheels[1].angle, slideF = front / math.max(1, nf), slideR = rear / math.max(1, nr), wheel = rim / math.max(1, nr),
	}
	if horse then
		state.hooves, state.steps, state.breath, state.rear, state.hand = horse.landed, horse.steps, horse.breath, gallop.rear, gallop.hand
		state.jumps, state.shifted = sim.leap.count, sim.leap.count -- (it has no gears: the others get its jumps in their place)
	end
	fx:update(dt, state)
	if driving then others:send(dt, state) end
end

-- how the rider sits, from what the motorcycle (or the horse) is doing: see Rider
local function ride(dt)
	local sim, t = car.sim, car.sim.trick
	local flip = t.mode == "mortal"
	local nose = math.asin(math.clamp(-sim.back.y, -1, 1))          -- + = the front is higher
	local wheelie = flip and 0 or t.mix
	local rough = loose > 0.4 and not horse and math.clamp((math.abs(sim.forward or 0) - 14) / 16, 0, 0.6) or 0
	local how = {
		steer = sim.wheels[1].angle, gas = sim.throttle, brake = sim.brake, speed = sim.forward,
		lean = math.asin(math.clamp(-sim.right.y, -1, 1)),
		air = (sim.airTime or 0) > 0.12 and not flip,
		up = flip and 0.45 or math.max(rough, math.clamp((nose - 0.3) * 2, 0, 0.8)) * (1 - wheelie),       -- on the pegs over rough or steep ground
		back = flip and 0.9 or wheelie,
		nod = flip and 0.4 or -nose * 0.75 * math.max(wheelie, sim.climb.steep),       -- eyes on the road
	}
	rider:pose(dt, horse and horse:rider(how) or how)
end

-- the line for finding problems (three taps on the gauges): how fast this device runs, how far the real car is from the
-- simulated one, how squeezed each wheel is (a dash = in the air), what it stands on, and which sounds have arrived
local check = { fps = 60, step = 0, off = 0, twist = 0, worst = 0, clock = 0 }
local function checkup(dt)
	check.fps += (1 / math.max(dt, 0.001) - check.fps) * math.min(1, dt * 2)
	check.clock += dt
	if not dash.checkup or check.clock < 0.4 then return end
	check.clock = 0
	local sim, wheels = car.sim, {}
	for i, w in ipairs(sim.wheels) do wheels[i] = w.contact and tostring(math.floor(w.s / w.travel * 100 + 0.5)) or "-" end
	local heard, sounds = fx:loaded()
	local saver = player.PlayerGui:FindFirstChild("StreamHUDGuardar") -- (the window for saving a clip: Shared/Stream/ClipSaver)
	local clip = saver and saver:GetAttribute("Nota")
	dash:report(string.format("v28 %s · %d fps · física %.1f ms · error %.2f %.2f máx %.1f · llantas %s · %s · %s · sonidos %d/%d%s",
		car.spec.name, math.floor(check.fps + 0.5), check.step * 1000, check.off, check.twist, check.worst, table.concat(wheels, " "),
		sim.wheels[#sim.wheels].surfaceName, car.chassis.ReceiveAge == 0 and "propio" or "ajeno", heard, sounds, clip and " · clip " .. clip or ""))
	check.worst = 0
end

RunService.PreSimulation:Connect(function(dt)
	local seat = driverSeat()
	local model = seat and seat.Parent
	if driving and driving ~= model then getDown() end
	if model and not driving then getOn(seat) end

	if car then
		if not car.rig:alive() then
			if driving then getDown() else park() end
		else
			local input = {}
			local opened = chute.opened
			local pull = chute:update(dt)
			if driving then
				if needs(model) then layout() end
				local does = trickText()
				input = controls:read(dt, { speed = car.sim.forward or 0, nitro = nitroText(model), charge = bottle.charge, level = nitroLevel(model), trick = does, calm = calm, race = Lead.race, mods = {
					Corneta = model:GetAttribute("Corneta") == true, Estrobos = model:GetAttribute("Estrobos") == true, Bocinas = model:GetAttribute("Bocinas") == true,
				} })
				local pedal = input.gas > 0.05 or input.brake > 0.05 or (input.hand or 0) > 0.05 or input.nitro or input.trick
				if chute.open then input.gas = 0 end -- the engine rests until the parachute lets go
				Lead.hand(dt, car, input, bottle, has.animal) -- a starting gate or a start line holds it
				busy(pedal and "pedal" or (Lead.holds or Lead.race) and "otro" or nil)
				extras(model, input, dt)
				lastInput = input
				if chute.opened ~= opened then
					cam:hit(0.35)
					feel("hit")
					fx:chute()
					player:SetAttribute("Paracaidas", (player:GetAttribute("Paracaidas") or 0) + 1) -- (for the stream chat)
				end
			end
			input.chute = pull
			if crew then crew:pose(dt, { steer = car.sim.wheels[1].angle, side = car.sim.latAcc, push = car.sim.longAcc }) end
			if car:frame(dt, input) then
				local k = math.min(1, dt * 3)
				check.step += (dt - check.step) * k
				check.off += (car.crash - check.off) * k
				check.twist += (car.twisted - check.twist) * k
				check.worst = math.max(check.worst, car.crash)
				if car.spec.animal then run(dt, input) end
				if driving then
					happenings()
					if car.spec.trick then tricks(dt) end
					nitroHint(dt)
					if rider then
						ride(dt)
						rider:hide(cam:inside())
					end
					helpClock += dt
					if Lead.holds then helpClock = 0 elseif helpClock > 0.12 then
						local what = car:help(helpClock, input)
						helpClock = 0
						if what then toast(MESSAGES[what], 2.5) end
					end
				end
				show(dt)
			end
			if not driving and car:done() then park() end
		end
	end
	others:update(dt, car and car.model)
end)

-- the camera and the gauges, right before drawing
RunService:BindToRenderStep("ManejoCamara", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not (driving and car) then return end
	local sim, spec = car.sim, car.spec
	cam:update(dt, {
		vel = car.chassis.AssemblyLinearVelocity, forward = sim.forward or 0, latAcc = sim.latAcc, longAcc = sim.longAcc,
		airTime = sim.airTime, nitro = sim.nitro, level = nitroLevel(driving), offroad = loose, hood = spec.hood, hoodDown = spec.hoodDown, bike = spec.bike ~= nil, animal = spec.animal,
		steep = sim.climb.steep, ground = sim.climb.n, tail = fx and fx.tail, chute = chute and chute.tail, low = dash:top(),
	}, controls:takeLook())
	dash:show(not Lead.sky)
	if controls:aside(Lead.sky) then screen:SetAttribute("Cielo", Lead.sky == true) end -- (the CLIP button goes, too)
	-- a horse: its gait, and the lights show how hard it runs
	local gait = spec.animal and (math.abs(sim.forward or 0) < 0.8 and "PARADO" or Horse.Names[horse and horse.gait or 1]) or nil
	local race = not gait and Lead.race or nil
	dash:update({
		-- 1 stud/second is about 1 km/h with Roblox's standard character scale
		speed = sim.forward or 0, mph = (player:GetAttribute("Origin") or "") == "McAllen", gait = gait,
		gear = race and race.gear or (box and sim.gear > 0) and box.gear or sim.gear, throttle = lastInput.gas,
		rpm = race and race.rpm or gait and 0.3 + 0.68 * math.abs(sim.forward or 0) / (spec.maxSpeed * sim.extra) or box and box.rpm or math.max(sim:revs(), 0.86 * Lead.burn),
		cvt = spec.gearbox == "CVT" and not box and not race, last = gait ~= nil or race ~= nil and race.last or not race and box ~= nil and box.gear == #box.list, manual = lastInput.manual,
		abs = sim.abs, tcs = sim.tcs, esc = sim.esc, nitro = has.nitro and bottle.charge or nil, nitroOn = bottle.on, level = nitroLevel(driving), hot = overheated(),
	})
	checkup(dt)
end)

-- if the character resets while driving, give everything back
player.CharacterAdded:Connect(function()
	if driving then getDown() end
end)
