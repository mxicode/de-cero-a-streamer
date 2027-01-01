-- Fingers on a phone: every button and the one that slides to steer, nitro and Chuy's extras, and the window CONTROLES from the
-- buttons to what the server keeps.      pack.py phone.luau TOUCH=1 CAR=Pony
local client = World.client()
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local bad = 0
local function check(ok, text) print((ok and "ok   " or "!!!  ") .. text) if not ok then bad += 1 end end
local function run(seconds) for _ = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) end end
World.slab()
local model = World.make(OPT.CAR or "Pony", 60, World.WIDE and -24 or -8, -math.pi / 2)
World.sit(model) run(1)
local car, controls = client.car(), client.controls
local sim, chassis = car.sim, model.Chassis
local animal = sim.spec.animal ~= nil -- a horse: no tires, no lamps, and spurs instead of nitro
print("screen", client.screen.AbsoluteSize, "touch controls shown", controls.pad.Visible, "roblox's own touch controls on", MOCK.Gui.TouchControlsEnabled)
check(controls.pad.Visible and not MOCK.Gui.TouchControlsEnabled, "driving buttons on, Roblox's own off")
local round, gas = client.screen:GetAttribute("Clip"), controls.rects.Gas -- (StreamHUDv2 puts the big CLIP there: screens.luau)
check(typeof(round) == "Vector3" and round.Z >= 46 and round.Y + round.Z < gas.y and round.X < gas.x + gas.w and round.X + round.Z > gas.x, "CLIP goes above the gas: " .. tostring(round) .. ", the gas at " .. gas.x .. ", " .. gas.y)
-- every button got the place the plan gives it (where that really is on the screen: screen/check.luau)
for name, b in controls.buttons do
	local r, p, s = controls.rects[name], b.button.Position, b.button.Size
	check(p.X.Offset == r.x and p.Y.Offset == r.y and s.X.Offset == r.w and s.Y.Offset == r.h, name .. string.format(" at %d, %d, %d x %d", r.x, r.y, r.w, r.h))
	check(b.look ~= nil and #b.button:GetChildren() > 0, name .. " is drawn")
end
local knob = controls.steerPad:FindFirstChild("Knob")
check(knob ~= nil and controls.slider.knob == knob and controls.steerPad:FindFirstChild("Turn") == nil, "steering is the button that slides from side to side, " .. controls.rects.Steer.w .. " x " .. controls.rects.Steer.h)
local function nitroSays() return controls.buttons.Nitro.look.label.Text end
local function middle(name, fx, fy)
	local r = controls.rects[name]
	-- steering: across the place that answers to the thumb, at the height of what is drawn
	if name == "Steer" then r = { x = controls.rects.Thumb.x, w = controls.rects.Thumb.w, y = r.y, h = r.h } end
	return Vector3.new(r.x + r.w * (fx or 0.5), r.y + r.h * (fy or 0.5), 0)
end
local fingers = 0
-- (`free` = not on a button: Roblox says of a finger on one that it is taken already)
local function finger(at, free) local t = { Position = at, UserInputState = Enum.UserInputState.Begin } fingers += 1 MOCK.UIS.TouchStarted:Fire(t, not free) return t end
local function lift(t) t.UserInputState = Enum.UserInputState.End MOCK.UIS.TouchEnded:Fire(t) end
local function empty() local t = { Position = Vector3.new(controls.rects.Steer.x + 200, 120, 0), UserInputState = Enum.UserInputState.Begin } MOCK.UIS.TouchStarted:Fire(t, false) return t end

local gas = finger(middle("Gas")) run(1.5)
check(sim.throttle > 0.95 and sim.forward > (sim.spec.bike and 24 or 30), "gas: throttle " .. f(sim.throttle) .. ", speed " .. f(sim.forward, 0))
local rest = knob.Position.X.Offset
local right = finger(middle("Steer", 0.83)) run(0.35)
check(controls.steer > 0.9, "thumb on the right arrow: steering " .. f(controls.steer))
check(knob.Position.X.Offset > rest + 15, "the button slides there: " .. f(knob.Position.X.Offset - rest, 0) .. " points")
right.Position = middle("Steer", 0.5) run(0.3)
check(math.abs(controls.steer) < 0.02, "thumb slides to the middle: " .. f(controls.steer))
right.Position = middle("Steer", 0.38) run(0.3)
check(controls.steer < -0.05 and controls.steer > -0.5, "a little to the left: " .. f(controls.steer))
right.Position = middle("Steer", 0.05) run(0.35)
check(controls.steer < -0.95, "all the way left: " .. f(controls.steer))
lift(right) run(0.3)
check(math.abs(controls.steer) < 0.02 and math.abs(knob.Position.X.Offset - rest) < 1, "thumb lifted: " .. f(controls.steer) .. ", the button is back in the middle")
-- slide from the gas onto DERRAPE while steering: a drift
run(0.4)
local s2 = finger(middle("Steer", 0.83)) gas.Position = middle("Hand") run(0.9)
check(sim.hand > 0.9 and sim.throttle > 0.9, "gas thumb slides onto DERRAPE: handbrake " .. f(sim.hand) .. " and gas " .. f(sim.throttle) .. ", sliding at " .. f(math.deg(math.abs(sim.beta)), 0) .. " degrees")
check(math.abs(sim.beta) > (sim.spec.bike and 0.15 or 0.25), "it drifts") check(animal or client.fx().squeal.level > 0.25 and client.fx().wheels[#sim.wheels].trail.Enabled, animal and "no tires" or "tires scream (" .. f(client.fx().squeal.level) .. ") and leave marks")
lift(s2) gas.Position = middle("Brake") run(0.5)
check(animal or client.fx().braking == true, "brake lights on")
check(sim.brake > 0.9 and sim.throttle < 0.05, "slides onto FRENO: brake " .. f(sim.brake) .. ", gas " .. f(sim.throttle) .. ", speed " .. f(sim.forward, 0))
run(1.6) check(animal or client.fx().braking == false and client.fx().backing == true, "in reverse: brake lights off, white lamps on") lift(gas) run(1)
-- look around with a finger on an empty spot, zoom with two
local yaw0 = client.cam.freeYaw
local look = empty() run(0.05) look.Position += Vector3.new(120, 0, 0) run(0.05)
check(math.abs(client.cam.freeYaw - yaw0) > 0.5, "dragging looks around: " .. f(math.deg(client.cam.freeYaw), 0) .. " degrees")
local zoom0 = client.cam.zoom
local look2 = empty() run(0.05) look2.Position += Vector3.new(0, 200, 0) run(0.05)
check(client.cam.zoom ~= zoom0, "two fingers zoom: " .. f(zoom0) .. " to " .. f(client.cam.zoom))
lift(look) lift(look2) run(0.1)
-- nitro: what the garage puts on the vehicle, level by level
check(not controls.buttons.Nitro.button.Visible, "no nitro button without nitro")
local Specs, Ui = require(World.Vehicle.Specs), require(World.Vehicle.Ui)
local function level(n)
	local b = Specs.bottle(sim.spec.key, n)
	for name, v in { NitroPower = b.power, NitroAccel = b.accel, NitroTime = b.time, NitroRecharge = b.recharge, NitroPush = b.push, NitroNivel = n } do model:SetAttribute(name, v) end
	model:SetAttribute("NitroCasero", n == 4 and not animal or nil)
	run(0.1)
	-- the small lights under the word: one for each level, all of them in Chuy's color for his
	local lit, his = 0, 0
	for _, d in controls.buttons.Nitro.button:GetDescendants() do
		if d.Name == "Light" and d.BackgroundTransparency < 0.5 then lit += 1 if d.BackgroundColor3 == Ui.CHUY then his += 1 end end
	end
	check(lit == n and his == (n == 4 and 4 or 0), "level " .. n .. ": " .. lit .. " lights on" .. (his > 0 and ", in Chuy's color" or ""))
	return b
end
for n = 4, 1, -1 do level(n) end
model:SetAttribute("Corneta", true) model:SetAttribute("Bocinas", true)
run(0.1)
check(controls.buttons.Nitro.button.Visible and nitroSays() == (animal and "ESPUELAS" or "NITRO"), "nitro button: \"" .. nitroSays() .. "\"")
local shown = {} for _, m in controls.mods do if m.button.Visible then table.insert(shown, m.attribute .. " " .. tostring(m.button.Size)) end end
check(#shown == 2, "extras: " .. table.concat(shown, ", "))
local g2 = finger(middle("Gas")) run(1.6)
local v1 = sim.longAcc
g2.Position = middle("Nitro") run(0.4)
check(sim.nitro > 0.9 and sim.throttle > 0.95, "thumb slides from gas to NITRO: \"" .. nitroSays() .. "\", push " .. f(v1, 0) .. " to " .. f(sim.longAcc, 0) .. ", fov " .. f(World.camera.FieldOfView, 0))
g2.Position = middle("Gas") run(0.5)
check(sim.nitro < 0.05 and client.bottle().charge > 0.5, "the thumb goes back to the gas: it closes, " .. f(client.bottle().charge) .. " of the bottle is left")
g2.Position = middle("Nitro") run(0.2) g2.Position = middle("Gas") run(1)
check(sim.nitro > 0.9 and sim.throttle > 0.95, "a tap: it burns by itself, \"" .. nitroSays() .. "\"")
run(model:GetAttribute("NitroTime"))
check(sim.nitro < 0.05 and client.bottle().charge < 0.2, "until it runs out: \"" .. nitroSays() .. "\"")
lift(g2)
local events = {} for _, e in MOCK.sent do table.insert(events, tostring(e[1]) .. "=" .. tostring(e[2])) end
print("sent to the server: " .. table.concat(events, " "))
-- the line for finding problems (three taps on the gauges)
check(client.dash.line.Visible == false, "checkup line hidden at first")
client.dash.checkup = true run(1.2)
print("checkup line: " .. client.dash.line.Text)
check(string.find(client.dash.line.Text, "error 0%.0") ~= nil and string.find(client.dash.line.Text, "propio") ~= nil, "checkup line has its numbers")
local version = string.match(SRC["src/place/StarterPlayer/StarterPlayerScripts/vehicle client.client.luau"], "Vehicle client (v%d+)")
check(version ~= nil and string.find(client.dash.line.Text, "^" .. version .. " ") ~= nil, "it says which version of the driving this is")
-- it ends with what became of the phone's window for saving a clip, and all of it shows, the longest one too
do
	local saver = Instance.new("ScreenGui") saver.Name = "StreamHUDGuardar" saver:SetAttribute("Nota", "sola error 12.3") saver.Parent = me.PlayerGui
	run(1) local line = client.dash.line
	check(string.find(line.Text, " · clip sola error 12.3", 1, true) ~= nil, "it ends with the clip: " .. string.sub(line.Text, -32))
	client.dash:report(string.format("%s Mamalona Jalisco · 120 fps · física 16.7 ms · error 10.25 10.25 máx 10.5 · llantas 100 100 100 100 · CrackedLava · propio · sonidos 14/14 · clip sola error 12.3", version))
	check(line.TextFits, string.format("all of it shows: %s, has %s", tostring(line.TextBounds), tostring(line.AbsoluteSize)))
	saver:Destroy()
end

-- the window CONTROLES, all the way to the server and back
local options = client.options
local function kept() return me:GetAttribute("Controles") end
check(kept() == nil, "nothing kept for a new player")
local high, wide = controls.rects.Steer.h, controls.rects.Thumb.w
-- what Eze had saved in version 185: tilting the phone, which hid the button, and CHICO. The button is there and it steers
MOCK.gravity = Vector3.new(-9.3 * math.cos(0.3), -3, 9.3 * math.sin(0.3)) -- (how the phone is held does nothing)
me:SetAttribute("Controles", "direccion=inclinar;sensibilidad=normal;tamano=chico;lado=izquierda;vibracion=si") run(0.4)
knob = controls.steerPad:FindFirstChild("Knob")
check(options.choice.tamano == "chico" and controls.rects.Steer.h == high and high >= 24 and controls.rects.Thumb.w == wide and controls.steerPad.Visible and knob ~= nil and controls.slider.knob == knob,
	"the choices of version 185: the button is as big as ever, " .. controls.rects.Steer.w .. " x " .. controls.rects.Steer.h)
check(math.abs(controls.steer) < 0.02, "nobody steers: " .. f(controls.steer))
for _, x in { 0.2, 0.8, 0.04, 0.96 } do -- on the button, and on the place around it
	local around = math.abs(x - 0.5) > 0.4
	local thumb = finger(middle("Steer", x), around) run(0.4)
	local turn, at, side = controls.steer, knob.Position.X.Offset - controls.rects.Steer.w / 2, math.sign(x - 0.5)
	check(turn * side > 0.9 and at * side > 20, "the thumb " .. (around and "next to" or "on") .. " the button steers: " .. f(turn) .. ", the button is " .. f(at, 0) .. " points from the middle")
	lift(thumb) run(0.3)
end
MOCK.gravity = nil
me:SetAttribute("Controles", "") run(0.1)
options:pick("sensibilidad", "rapida") run(0.1)
check(kept() == "sensibilidad=rapida;tamano=normal;lado=izquierda;vibracion=si", "the server keeps: " .. tostring(kept()))
options:pick("lado", "derecha") options:pick("vibracion", "no") run(0.1)
check(controls.rects.Gas.x < controls.rects.Steer.x and client.haptics.on == false, "steering on the right, no vibration")
local good = kept()
for _, wrong in { string.rep("a", 121), "lado=<b>", "", 5, { 1 } } do MOCK.event:FireServer("controles", wrong) end
MOCK.event:FireServer("controles")
check(kept() == good, "the server refuses anything that is not a short plain text")
options:pick("sensibilidad", "normal") options:pick("lado", "izquierda") run(0.1)
check(controls.rects.Steer.h == high and controls.rects.Gas.x > controls.rects.Steer.x, "back to normal")
good = kept()
check(MOCK.writes == 0, "nothing is written while the player is still choosing")

controls.actions.exit() -- BAJAR
local hum = me.Character:FindFirstChildOfClass("Humanoid")
check(hum.Sit == false, "BAJAR lets go of the seat")
print("dash shows:", client.dash.speed.Text, client.dash.unit.Text, client.dash.gear.Text)
-- the player leaves the game
for _, handler in table.clone(MOCK.Players.PlayerRemoving.list) do handler(me) end
local stored, count = nil, 0
for k, v in MOCK.saved do stored, count = k .. " = " .. v, count + 1 end
check(MOCK.writes == 1 and count == 1 and stored == "DeCeroAStreamer_Controles_v1/p_777 = " .. good, "written once when the player leaves: " .. tostring(stored))
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
