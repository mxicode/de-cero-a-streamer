-- Fingers on a phone: every button and the one that slides to steer, nitro and Chuy's extras, and the window CONTROLES from the
-- buttons to what the server keeps.      pack.py phone.luau TOUCH=1 CAR=Pony
local client = World.client()
local function f(x, d) return string.format("%." .. (d or 2) .. "f", x) end
local bad = 0
local function check(ok, text) print((ok and "ok   " or "!!!  ") .. text) if not ok then bad += 1 end end
local function run(seconds) for _ = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) end end
World.slab()
local model = World.make(OPT.CAR or "Pony", 60, -8, -math.pi / 2)
World.sit(model) run(1)
local car, controls = client.car(), client.controls
local sim, chassis = car.sim, model.Chassis
print("screen", client.screen.AbsoluteSize, "touch controls shown", controls.pad.Visible, "roblox's own touch controls on", MOCK.Gui.TouchControlsEnabled)
check(controls.pad.Visible and not MOCK.Gui.TouchControlsEnabled, "driving buttons on, Roblox's own off")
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
local function finger(at) local t = { Position = at, UserInputState = Enum.UserInputState.Begin } fingers += 1 MOCK.UIS.TouchStarted:Fire(t, true) return t end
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
check(math.abs(sim.beta) > (sim.spec.bike and 0.15 or 0.25), "it drifts") check(client.fx().squeal.level > 0.25 and client.fx().wheels[#sim.wheels].trail.Enabled, "tires scream (" .. f(client.fx().squeal.level) .. ") and leave marks")
lift(s2) gas.Position = middle("Brake") run(0.5)
check(client.fx().braking == true, "brake lights on")
check(sim.brake > 0.9 and sim.throttle < 0.05, "slides onto FRENO: brake " .. f(sim.brake) .. ", gas " .. f(sim.throttle) .. ", speed " .. f(sim.forward, 0))
run(1.6) check(client.fx().braking == false and client.fx().backing == true, "in reverse: brake lights off, white lamps on") lift(gas) run(1)
-- look around with a finger on an empty spot, zoom with two
local yaw0 = client.cam.freeYaw
local look = empty() run(0.05) look.Position += Vector3.new(120, 0, 0) run(0.05)
check(math.abs(client.cam.freeYaw - yaw0) > 0.5, "dragging looks around: " .. f(math.deg(client.cam.freeYaw), 0) .. " degrees")
local zoom0 = client.cam.zoom
local look2 = empty() run(0.05) look2.Position += Vector3.new(0, 200, 0) run(0.05)
check(client.cam.zoom ~= zoom0, "two fingers zoom: " .. f(zoom0) .. " to " .. f(client.cam.zoom))
lift(look) lift(look2) run(0.1)
-- nitro
check(not controls.buttons.Nitro.button.Visible, "no nitro button without nitro")
model:SetAttribute("NitroPower", 1.35) model:SetAttribute("NitroAccel", 2) model:SetAttribute("NitroTime", 3) model:SetAttribute("NitroRecharge", 20)
model:SetAttribute("Corneta", true) model:SetAttribute("Bocinas", true)
run(0.1)
check(controls.buttons.Nitro.button.Visible and nitroSays() == "NITRO", "nitro button: \"" .. nitroSays() .. "\"")
local shown = {} for _, m in controls.mods do if m.button.Visible then table.insert(shown, m.attribute .. " " .. tostring(m.button.Size)) end end
check(#shown == 2, "extras: " .. table.concat(shown, ", "))
local g2 = finger(middle("Gas")) run(1.6)
local v1 = sim.longAcc
g2.Position = middle("Nitro") run(0.4)
check(sim.nitro > 0.9 and sim.throttle > 0.95, "thumb slides from gas to NITRO: \"" .. nitroSays() .. "\", push " .. f(v1, 0) .. " to " .. f(sim.longAcc, 0) .. ", fov " .. f(World.camera.FieldOfView, 0))
g2.Position = middle("Gas") run(3)
check(sim.nitro < 0.05, "it runs out: \"" .. nitroSays() .. "\"")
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

-- the window CONTROLES, all the way to the server and back
local options = client.options
local function kept() return me:GetAttribute("Controles") end
check(kept() == nil, "nothing kept for a new player")
local high = controls.rects.Steer.h
options:pick("direccion", "inclinar") run(0.1)
check(controls.rects.Steer.h < 15 and high > 20 and controls.choice.direccion == "inclinar", "INCLINAR: only a small mark is left of the button")
run(0.3) local level = controls.steer
MOCK.gravity = Vector3.new(-9.3 * math.cos(0.3), -3, 9.3 * math.sin(0.3)) run(0.5)
local turned = controls.steer
MOCK.gravity = nil run(0.5)
check(math.abs(level) < 0.02 and turned > 0.4 and math.abs(controls.steer) < 0.02, "turning the phone like a wheel, 17 degrees to the right: " .. f(level) .. ", " .. f(turned) .. " and back to " .. f(controls.steer))
check(kept() == "direccion=inclinar;sensibilidad=normal;tamano=normal;lado=izquierda;vibracion=si", "the server keeps: " .. tostring(kept()))
options:pick("lado", "derecha") options:pick("vibracion", "no") run(0.1)
check(controls.rects.Gas.x < controls.rects.Steer.x and client.haptics.on == false, "steering on the right, no vibration")
local good = kept()
for _, wrong in { string.rep("a", 121), "direccion=<b>", "", 5, { 1 } } do MOCK.event:FireServer("controles", wrong) end
MOCK.event:FireServer("controles")
check(kept() == good, "the server refuses anything that is not a short plain text")
options:pick("direccion", "boton") options:pick("lado", "izquierda") run(0.1)
check(controls.rects.Steer.h == high, "back to the button")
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
