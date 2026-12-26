-- Fingers on a phone: every button and the steering pad, then nitro and Chuy's extras.      pack.py phone.luau TOUCH=1 CAR=Pony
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
-- where things really are on the screen against the plan
local worst = 0
for name, b in controls.buttons do
	local r = controls.rects[name]
	worst = math.max(worst, (b.button.AbsolutePosition - Vector2.new(r.x, r.y)).Magnitude, (b.button.AbsoluteSize - Vector2.new(r.w, r.h)).Magnitude)
end
print("largest difference between plan and screen: " .. f(worst) .. " px")
local usable = worst < 40
local function middle(name, fx, fy)
	local r = name == "Steer" and controls.rects.Steer or controls.rects[name]
	return Vector3.new(r.x + r.w * (fx or 0.5), r.y + r.h * (fy or 0.5), 0)
end
if not usable then
	-- the cloud does not lay the buttons out: answer with the plan instead
	controls.over = function(self, object, at, margin)
		local r
		if object == self.steerPad then r = self.rects.Steer else for name, b in self.buttons do if b.button == object then r = self.rects[name] end end end
		local m = r.h * margin
		return at.X >= r.x - m and at.X <= r.x + r.w + m and at.Y >= r.y - m and at.Y <= r.y + r.h + m
	end
	print("(using the plan's rectangles)")
end
local fingers = 0
local function finger(at) local t = { Position = at, UserInputState = Enum.UserInputState.Begin } fingers += 1 MOCK.UIS.TouchStarted:Fire(t, true) return t end
local function lift(t) t.UserInputState = Enum.UserInputState.End MOCK.UIS.TouchEnded:Fire(t) end
local function empty() local t = { Position = Vector3.new(controls.rects.Steer.x + 200, 120, 0), UserInputState = Enum.UserInputState.Begin } MOCK.UIS.TouchStarted:Fire(t, false) return t end

local gas = finger(middle("Gas")) run(1.5)
check(sim.throttle > 0.95 and sim.forward > (sim.spec.bike and 24 or 30), "gas: throttle " .. f(sim.throttle) .. ", speed " .. f(sim.forward, 0))
local right = finger(middle("Steer", 0.88)) run(0.35)
check(controls.steer > 0.9, "thumb on the right arrow: steering " .. f(controls.steer))
right.Position = middle("Steer", 0.5) run(0.3)
check(math.abs(controls.steer) < 0.02, "thumb slides to the middle: " .. f(controls.steer))
right.Position = middle("Steer", 0.38) run(0.3)
check(controls.steer < -0.05 and controls.steer > -0.5, "a little to the left: " .. f(controls.steer))
right.Position = middle("Steer", 0.05) run(0.35)
check(controls.steer < -0.95, "all the way left: " .. f(controls.steer))
lift(right) run(0.3)
check(math.abs(controls.steer) < 0.02, "thumb lifted: " .. f(controls.steer))
-- slide from the gas onto DERRAPE while steering: a drift
run(0.4)
local s2 = finger(middle("Steer", 0.9)) gas.Position = middle("Hand") run(0.9)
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
check(controls.buttons.Nitro.button.Visible and controls.nitroText.Text == "NITRO", "nitro button: \"" .. controls.nitroText.Text .. "\"")
local shown = {} for _, m in controls.mods do if m.button.Visible then table.insert(shown, m.attribute .. " " .. tostring(m.button.Size)) end end
check(#shown == 2, "extras: " .. table.concat(shown, ", "))
local g2 = finger(middle("Gas")) run(1.6)
local v1 = sim.longAcc
g2.Position = middle("Nitro") run(0.4)
check(sim.nitro > 0.9 and sim.throttle > 0.95, "thumb slides from gas to NITRO: \"" .. controls.nitroText.Text .. "\", push " .. f(v1, 0) .. " to " .. f(sim.longAcc, 0) .. ", fov " .. f(World.camera.FieldOfView, 0))
g2.Position = middle("Gas") run(3)
check(sim.nitro < 0.05, "it runs out: \"" .. controls.nitroText.Text .. "\"")
lift(g2)
local events = {} for _, e in MOCK.sent do table.insert(events, tostring(e[1]) .. "=" .. tostring(e[2])) end
print("sent to the server: " .. table.concat(events, " "))
-- the line for finding problems (three taps on the gauges)
check(client.dash.line.Visible == false, "checkup line hidden at first")
client.dash.checkup = true run(1.2)
print("checkup line: " .. client.dash.line.Text)
check(string.find(client.dash.line.Text, "error 0%.0") ~= nil and string.find(client.dash.line.Text, "propio") ~= nil, "checkup line has its numbers")
controls.actions.exit() -- BAJAR
local hum = me.Character:FindFirstChildOfClass("Humanoid")
check(hum.Sit == false, "BAJAR lets go of the seat")
print("dash shows:", client.dash.speed.Text, client.dash.unit.Text, client.dash.gear.Text)
print(bad == 0 and "ALL FINE" or bad .. " PROBLEMS")
