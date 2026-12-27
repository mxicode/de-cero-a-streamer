-- Tests of the driving screen and the clips, on made-up phones:   lune run check.luau <repo> [places|fingers|clips|letters] [1/4]
-- Runs the game's real scripts (see stage.luau). Prints every problem; the last line says how many. `places` and `fingers`
-- are slow: "1/4" does only the first of four parts, so they can run side by side.
local process, fs, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Stage = require("./stage")
local Gui = Stage.Gui
local Vector2, Vector3, Enum = roblox.Vector2, roblox.Vector3, roblox.Enum
local ROOT, ONLY = process.args[1], process.args[2]
local PART, OF = string.match(process.args[3] or "1/1", "(%d+)/(%d+)")
local turn = 0
local function mine() turn += 1 return turn % tonumber(OF) == tonumber(PART) % tonumber(OF) end

local done, bad = 0, 0
local where = ""
local function ok(good, text)
	done += 1
	if not good then bad += 1 print("PROBLEM  " .. where .. ": " .. text) end
	return good
end
local function near(a, b, room) return math.abs(a - b) <= (room or 0.02) end
local function scriptErrors() ok(#Gui.errors == 0, #Gui.errors .. " script errors") Gui.errors = {} end

---------------------------------------------------------------------
-- letters: phones show an empty box for these, in any text the scripts write (comments do not count)
---------------------------------------------------------------------
local function letters()
	where = "letters"
	local MISSING = {}
	for _, c in utf8.codes("✕☰▾▴↺✔✖▸◂⟲⟳↻⌂⚙‿⏹") do MISSING[c] = true end
	local function walk(dir)
		for _, name in fs.readDir(dir) do
			local full = dir .. "/" .. name
			if fs.isDir(full) then
				if name ~= "_backups" then walk(full) end
			elseif string.find(name, "%.luau$") then
				local text = fs.readFile(full)
				text = string.gsub(text, "%-%-%[%[.-%]%]", "")
				local n = 0
				for line in string.gmatch(text .. "\n", "(.-)\n") do
					n += 1
					line = string.gsub(line, "%-%-.*$", "")
					local good, _ = pcall(function() for _, c in utf8.codes(line) do if MISSING[c] then ok(false, full .. ": " .. utf8.char(c) .. " in " .. line) end end end)
					if not good then ok(false, full .. " is not clean text") end
				end
				done += 1
			end
		end
	end
	walk(ROOT .. "/src")
end

---------------------------------------------------------------------
-- places: nothing on top of anything else, nothing off the screen, everything big enough for a thumb
---------------------------------------------------------------------
local function rectOf(o) local r = Gui.rect(o) return { x = r.x, y = r.y, w = r.w, h = r.h } end
local function overlap(a, b) return math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x), math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y) end
local ALL = { NitroPower = 1.4, NitroTime = 3, Corneta = true, Estrobos = true, Bocinas = true }
local function places()
	for _, d in Stage.DEVICES do
		for _, direccion in { "volante", "flechas" } do
			for _, tamano in { "chico", "normal", "grande" } do
				for _, lado in { "izquierda", "derecha" } do
					if d.mouse and (direccion ~= "volante" or tamano ~= "normal" or lado ~= "izquierda") then continue end
					if not mine() then continue end
					where = d.name .. " " .. direccion .. " " .. tamano .. " " .. lado
					local s = Stage.new(ROOT, d)
					s.player:SetAttribute("Controles", string.format("direccion=%s;tamano=%s;lado=%s", direccion, tamano, lado))
					s:hud("StreamHUDv2", "HUD menu", "mission hud")
					s:drive({ mods = ALL })
					Gui.run(1.2, 0.1)
					local c = s.controls
					local hud = s.playerGui.StreamHUD
					local things = { Dash = rectOf(s.dash.frame), Menu = rectOf(s.playerGui.HudMenu.MenuTienda), Live = rectOf(hud:GetChildren()[2]) }
					if not d.mouse then
						for name, b in c.buttons do ok(b.button.Visible, name .. " is not showing") things[name] = rectOf(b.button) end
						for name, b in c.small do things[name] = rectOf(b.button) end
						for _, m in c.mods do ok(m.button.Visible, m.attribute .. " is not showing") things[m.attribute] = rectOf(m.button) end
						things.Exit, things.Steer = rectOf(c.exitButton), rectOf(c.steerPad)
					end
					-- the stream panel must be the second object of StreamHUD (after the watermark)
					ok(near(things.Live.x, 10, 0.1) and things.Live.w > 150, "the EN VIVO panel is not where this test looks")
					for a, ra in things do
						ok(ra.x >= 0 and ra.y >= 0 and ra.x + ra.w <= Gui.W + 0.5 and ra.y + ra.h <= Gui.H + 0.5, a .. " leaves the screen")
						for b, rb in things do
							if a < b then
								local x, y = overlap(ra, rb)
								ok(x <= 0 or y <= 0, string.format("%s is on top of %s (%.0f x %.0f)", a, b, x, y))
							end
						end
					end
					if not d.mouse then
						for name, r in things do
							local least = (name == "Gas" or name == "Brake" or name == "Steer") and 48 or 34
							ok(math.min(r.w, r.h) >= least, string.format("%s is only %.0f x %.0f", name, r.w, r.h))
						end
						if d.W > d.H then ok(things.Dash.y + things.Dash.h <= Gui.H - 18, "the gauges touch the bar at the bottom") end
						-- the chat ends above the controls
						local chat
						for _, o in hud:GetChildren() do if o:IsA("Frame") and o.ClipsDescendants then chat = rectOf(o) end end
						for name, r in things do
							if name ~= "Live" and name ~= "Dash" then local x, y = overlap(chat, r) ok(x <= 0 or y <= 1, string.format("the chat is on top of %s (%.0f x %.0f)", name, x, y)) end
						end
						-- the clip box too
						s:tapOn(hud:FindFirstChild("Clip", true)) Gui.run(2, 0.1) s:tapOn(hud:FindFirstChild("Clip", true)) Gui.run(1, 0.1)
						local card = hud.ClipListo
						if ok(card.Visible, "the clip box did not open") then
							for name, r in things do local x, y = overlap(rectOf(card), r) ok(x <= 0 or y <= 1, string.format("the clip box is on top of %s (%.0f x %.0f)", name, x, y)) end
							local r = rectOf(card)
							ok(r.x >= 0 and r.y + r.h <= Gui.H, "the clip box leaves the screen")
							for _, n in { "Compartir", "Guardar", "Cerrar" } do local b = rectOf(card[n]) ok(math.min(b.w, b.h) >= 34, string.format("%s of the clip box is only %.0f x %.0f", n, b.w, b.h)) end
						end
						-- and the windows fit
						s.options:toggle()
						local o = rectOf(s.options.frame)
						ok(o.x >= 0 and o.y >= 0 and o.x + o.w <= Gui.W and o.y + o.h <= Gui.H, string.format("the window CONTROLES leaves the screen (%.0f %.0f %.0f %.0f)", o.x, o.y, o.w, o.h))
						local clips = s.playerGui.StreamHUDClips.MisClips
						clips.Size = roblox.UDim2.fromOffset(410, 74 + 5 * 54)
						o = rectOf(clips)
						ok(o.x >= 0 and o.y >= 0 and o.x + o.w <= Gui.W and o.y + o.h <= Gui.H, string.format("the window MIS CLIPS leaves the screen (%.0f %.0f %.0f %.0f)", o.x, o.y, o.w, o.h))
					end
					scriptErrors()
				end
			end
		end
	end
end

---------------------------------------------------------------------
-- fingers
---------------------------------------------------------------------
local function fingers()
	for _, name in { "iphone16pro", "android-small", "iphone16pro-portrait", "ipad" } do
		if not mine() then continue end
		where = name
		local d = Stage.device(name)
		local s = Stage.new(ROOT, d)
		s:hud("StreamHUDv2", "HUD menu", "CarPicker", "mission hud")
		s:drive({ mods = ALL })
		Gui.run(1.2)
		local c = s.controls
		local function input() Gui.run(0.4) return s.car.input end
		local function r(n) return c.rects[n] end
		local function mid(n, fx, fy) local q = r(n) return q.x + q.w * (fx or 0.5), q.y + q.h * (fy or 0.5) end
		local i = input()
		ok(i.steer == 0 and i.gas == 0 and i.brake == 0 and i.hand == 0 and not i.nitro, "something is pressed without fingers")

		-- the wheel follows the thumb from where it landed
		local w = r("Wheel")
		local t = s:finger(w.x + w.r * 0.1, w.y - w.r * 0.5)
		i = input() ok(i.steer == 0, "a thumb landing on the wheel already turns it: " .. i.steer)
		s:move(t, w.x + w.r * 0.4, w.y - w.r * 0.5) i = input() ok(i.steer > 0.15 and i.steer < 0.6, "a short slide should turn a little: " .. i.steer)
		local turn = c.steerPad.Turn.Rotation
		ok(turn > 5, "the drawn wheel does not turn with the thumb")
		s:move(t, w.x + w.r * 0.8, w.y - w.r * 0.5) i = input() ok(i.steer > 0.98, "a long slide should be full lock: " .. i.steer)
		s:move(t, w.x - w.r * 0.6, w.y - w.r * 0.5) i = input() ok(i.steer < -0.9, "sliding to the left: " .. i.steer)
		-- the thumb may leave the wheel without letting go
		s:move(t, w.x + w.r * 1.6, w.y - w.r * 1.3) i = input() ok(i.steer == 1, "a thumb that slides off the wheel keeps steering: " .. i.steer)
		s:lift(t) i = input() ok(i.steer == 0, "the wheel does not come back: " .. i.steer)
		ok(math.abs(c.steerPad.Turn.Rotation) < 0.5, "the drawn wheel does not come back")
		-- a touch at the side works like a key
		t = s:finger(w.x + w.r * 0.85, w.y - w.r * 0.3) i = input() ok(i.steer == 1, "a tap at the right side: " .. i.steer) s:lift(t)
		t = s:finger(w.x - w.r * 0.85, w.y - w.r * 0.3) i = input() ok(i.steer == -1, "a tap at the left side: " .. i.steer) s:lift(t)
		i = input()
		-- between the wheel and the edge of the glass
		t = s:finger(3, w.y - w.r * 0.3) i = input() ok(i.steer == -1, "at the edge of the glass, left of the wheel: " .. i.steer) s:lift(t)
		i = input()

		-- pedals
		t = s:finger(mid("Gas", 0.5, 0.4)) i = input() ok(i.gas == 1 and i.brake == 0, "the gas: " .. i.gas)
		ok(near(c.buttons.Gas.level, 1), "the pedal does not look pressed")
		s:move(t, mid("Gas", 0.5, 0.97)) i = input() ok(i.gas > 0.2 and i.gas < 0.45, "sliding down on the gas eases it: " .. i.gas)
		s:move(t, mid("Gas", 0.5, 0.3)) i = input() ok(i.gas == 1, "and back up: " .. i.gas)
		s:move(t, mid("Hand")) i = input() ok(i.gas == 1 and i.hand == 1, "from the gas to DERRAPE keeps the power on")
		s:move(t, mid("Brake")) i = input() ok(i.gas == 0 and i.hand == 0 and i.brake == 1, "from there to the brake")
		s:move(t, mid("Hand")) i = input() ok(i.gas == 0 and i.hand == 1, "from the brake to DERRAPE without gas")
		s:move(t, mid("Gas")) i = input() s:move(t, mid("Nitro")) i = input() ok(i.gas == 1, "from the gas to NITRO keeps the power on")
		s:lift(t) i = input() ok(i.gas == 0 and i.hand == 0, "letting go")
		ok(c.buttons.Gas.level == 0, "the pedal still looks pressed")
		t = s:finger(mid("Gas", 0.5, 0.9)) i = input() ok(i.gas == 1, "a first touch at the bottom of the gas is full power: " .. i.gas) s:lift(t)
		local a, b = s:finger(mid("Gas")), s:finger(mid("Brake"))
		i = input() ok(i.gas == 1 and i.brake == 1, "both pedals at once") s:lift(a) s:lift(b)
		-- wheel and gas together, lifted one after the other
		a, b = s:finger(w.x + w.r * 0.9, w.y - 10), s:finger(mid("Gas"))
		i = input() ok(i.gas == 1 and i.steer == 1, "wheel and gas together")
		s:lift(b) i = input() ok(i.gas == 0 and i.steer == 1, "lifting only the gas") s:lift(a) i = input()

		-- looking around
		s.look = { yaw = 0, pitch = 0, zoom = 0 }
		local fx, fy = Gui.W * 0.5, Gui.H * (d.W > d.H and 0.45 or 0.55)
		t = s:finger(fx, fy) Gui.run(0.05) s:move(t, fx + 60, fy) i = input()
		ok(s.look.yaw < -0.2, "dragging does not look around") ok(i.steer == 0 and i.gas == 0, "looking around drives the car") s:lift(t)
		a, b = s:finger(fx - 20, fy), s:finger(fx + 20, fy) Gui.run(0.05) s:move(b, fx + 70, fy) i = input() ok(s.look.zoom < -0.3, "two fingers do not zoom: " .. s.look.zoom) s:lift(a) s:lift(b)

		-- small buttons
		s.did = {}
		s:tapOn(c.small.Camera.button) ok(s.did[1] == "camera", "the camera button")
		s:tapOn(c.small.Reset.button) ok(s.did[2] == "rescue volver", "the button back to the road")
		i = input() ok(i.gas == 0 and i.steer == 0, "small buttons drive the car")
		s.sent = {}
		for k, m in { "corneta", "estrobos", "bocinas" } do s:tapOn(c.mods[k].button) ok(s.sent[k] and s.sent[k][1] == m, "the button " .. m) end

		-- a menu on top of the pedals keeps its own fingers
		s:tapOn(s.playerGui.HudMenu.MenuTienda)
		local troca
		for _, o in s.playerGui.HudMenu.Menu:GetChildren() do if o.Name == "TrocaButton" then troca = o end end
		if ok(troca ~= nil, "TROCA is not in the menu") then
			local q = rectOf(troca)
			t = s:finger(q.x + q.w / 2, q.y + q.h / 2) i = input() ok(not (i.nitro or i.gas > 0 or i.hand > 0), "a finger on the menu presses a pedal") s:move(t, 1, 1) s:lift(t)
		end
		s:tapOn(s.playerGui.HudMenu.MenuTienda)

		-- the window CONTROLES
		s.sent = {}
		s:tapOn(c.small.Options.button)
		local win = s.options.frame
		ok(win.Visible, "the gear does not open the window")
		local q = rectOf(win)
		t = s:finger(q.x + 40, q.y + q.h - 60) i = input() ok(i.steer == 0 and i.gas == 0, "a finger on the window drives the car") s:lift(t)
		s:tapOn(s.options.buttons.direccion.flechas.button)
		ok(c.rects.Wheel == nil and s.options.choice.direccion == "flechas", "FLECHAS does not change the wheel")
		local last = s.sent[#s.sent]
		ok(last and last[1] == "controles" and last[2] == "direccion=flechas;sensibilidad=normal;tamano=normal;lado=izquierda;vibracion=si", "what goes to the server: " .. tostring(last and last[2]))
		ok(last and #last[2] <= 120 and string.match(last[2], "^[%w=;]+$") ~= nil, "the server would refuse it")
		s:tapOn(s.options.buttons.lado.derecha.button) ok(r("Gas").x < Gui.W / 2 and r("Steer").x > Gui.W / 2, "DERECHA does not move the wheel to the right")
		local big = r("Gas").h
		s:tapOn(s.options.buttons.tamano.chico.button) ok(r("Gas").h < big, "CHICO is not smaller")
		s:tapOn(s.options.buttons.vibracion.no.button) ok(s.haptics.on == false, "vibration is still on")
		s:tapOn(win.Normal) ok(r("Wheel") ~= nil and r("Gas").x > Gui.W / 2 and near(r("Gas").h, big, 0.1) and s.haptics.on, "RESTABLECER")
		ok(s.sent[#s.sent][2] == "direccion=volante;sensibilidad=normal;tamano=normal;lado=izquierda;vibracion=si", "RESTABLECER is not saved")
		s:tapOn(win.Cerrar) ok(not win.Visible, "the X does not close the window")
		s:tapOn(c.small.Options.button) s:tapOn(win.Listo) ok(not win.Visible, "LISTO does not close the window")

		-- what the server had kept
		local count = #s.sent
		s.player:SetAttribute("Controles", "direccion=flechas;lado=derecha;tamano=grande;nada=1;sensibilidad=loca")
		ok(s.options.choice.direccion == "flechas" and s.options.choice.lado == "derecha" and s.options.choice.sensibilidad == "normal", "what the server kept does not come back")
		ok(#s.sent == count, "loading sends it back to the server")
		q = r("Steer")
		t = s:finger(q.x + q.w * 0.2, q.y + q.h / 2) i = input() ok(i.steer == -1, "left arrow: " .. i.steer) s:move(t, q.x + q.w * 0.8, q.y + q.h / 2) i = input() ok(i.steer == 1, "sliding to the right arrow: " .. i.steer) s:lift(t) i = input()
		t = s:finger(mid("Gas")) i = input() ok(i.gas == 1, "the gas on the other side") s:lift(t)

		-- tilting: gravity on the glass is (-9.81, 0, 0) when it lies on its left side... (see Controls.roll)
		s.player:SetAttribute("Controles", "direccion=inclinar")
		local function tilt(deg, level) local g = math.rad(level + deg) s.gravity = Vector3.new(-math.cos(g) * 9.3, -3, math.sin(g) * 9.3) end
		for _, level in { 0, 90, 180, -90 } do
			s.controls.level = nil
			tilt(0, level) i = input() ok(math.abs(i.steer) < 0.03, "level phone " .. level .. ": " .. i.steer)
			tilt(12, level) i = input() ok(i.steer > 0.15 and i.steer < 0.6, "leaning 12 degrees to the right: " .. i.steer)
			tilt(30, level) i = input() ok(i.steer > 0.95, "leaning 30 degrees to the right: " .. i.steer)
			tilt(-30, level) i = input() ok(i.steer < -0.95, "leaning 30 degrees to the left: " .. i.steer)
		end
		tilt(0, 0) i = input()
		t = s:finger(w.x + w.r * 0.9, w.y - 10) i = input() ok(i.steer == 1, "the thumb still works with tilting: " .. i.steer) s:lift(t) i = input()
		s.gravity = Vector3.new(0, -9.81, 0) i = input() ok(math.abs(i.steer) < 0.03, "a phone flat on the table: " .. i.steer)

		-- the motorcycle has a handlebar
		s.player:SetAttribute("Controles", "direccion=volante")
		s:getOff()
		ok(not s.screen.Enabled and not win.Visible, "the driving screen stays after getting off")
		s:getOn("Moto") ok(s.screen.Enabled and c.steerPad.Turn:FindFirstChild("Grip") ~= nil, "the motorcycle has no handlebar")
		ok(not c.buttons.Nitro.button.Visible, "NITRO shows on a motorcycle without it")
		s:getOff() s:getOn("Cuatrimoto") ok(c.steerPad.Turn:FindFirstChild("Grip") ~= nil, "the quad has no handlebar")
		s:getOff() s:getOn("Raptor") ok(c.steerPad.Turn:FindFirstChild("Grip") == nil, "the truck has a handlebar")

		-- a finger that is down while getting off does not stay
		t = s:finger(mid("Gas")) i = input() s:getOff() s:getOn("Raptor") i = input() ok(i.gas == 0, "the gas stays pressed after getting off and on")
		s:lift(t)
		-- getting off with the button
		s:tapOn(c.exitButton) ok(s.humanoid.Sit == false, "BAJAR")

		-- vibration
		Gui.played = {}
		t = s:finger(mid("Gas")) input() s:lift(t)
		local felt = 0
		for _, p in Gui.played do if p.what == "Vibra_press" then felt += 1 end end
		ok(felt == 1, "pressing the gas vibrates " .. felt .. " times")
		s.player:SetAttribute("Controles", "vibracion=no")
		Gui.played = {}
		t = s:finger(mid("Gas")) input() s:lift(t)
		felt = 0
		for _, p in Gui.played do if string.find(p.what, "Vibra") then felt += 1 end end
		ok(felt == 0, "it vibrates with vibration off")
		scriptErrors()
	end

	-- PC and gamepad, as before
	if not mine() then return end
	where = "pc"
	local s = Stage.new(ROOT, Stage.device("pc"))
	s:drive({ mods = ALL })
	local Key = Enum.KeyCode
	local function input() Gui.run(0.5) return s.car.input end
	ok(not s.controls.pad.Visible, "touch controls show on a PC")
	s.keys = { [Key.W] = true, [Key.D] = true } local i = input() ok(i.gas == 1 and i.steer == 1, "W and D")
	s.keys = { [Key.S] = true, [Key.A] = true, [Key.Space] = true } i = input() ok(i.brake == 1 and i.steer == -1 and i.hand == 1, "S, A and Space")
	s.keys = {} i = input() ok(i.gas == 0 and i.steer == 0, "no keys")
	s.UIS.GamepadEnabled = true
	s.pad = { { KeyCode = Key.ButtonR2, Position = Vector3.new(0, 0, 0.5) }, { KeyCode = Key.Thumbstick1, Position = Vector3.new(-1, 0, 0) }, { KeyCode = Key.ButtonA, Position = Vector3.zero, UserInputState = Enum.UserInputState.Begin } }
	i = input() ok(near(i.gas, 0.5) and i.steer < -0.99 and i.hand == 1, "gamepad")
	scriptErrors()
end

---------------------------------------------------------------------
-- clips
---------------------------------------------------------------------
local function clips()
	for _, name in { "iphone16pro", "iphone16pro-portrait" } do
		where = "clips " .. name
		local s = Stage.new(ROOT, Stage.device(name))
		s:hud("StreamHUDv2")
		s:drive()
		Gui.run(1)
		local hud = s.playerGui.StreamHUD
		local function get(n) return hud:FindFirstChild(n, true) end
		local card, list = hud.ClipListo, s.playerGui.StreamHUDClips.MisClips
		local function record(seconds) s:tapOn(get("Clip")) Gui.run(seconds) s:tapOn(get("Clip")) Gui.run(0.6) end
		ok(not card.Visible and not get("Clips").Visible, "the box or the list shows before any clip")
		ok(string.find(list.Parent.Name, "^StreamHUD") ~= nil, "the soccer game would hide the list (see hideOthers in futbol controls)")
		local wide = rectOf(get("Clip")).w

		s:tapOn(get("Clip")) Gui.run(5)
		ok(s.capture ~= nil, "CLIP does not record")
		ok(string.find(get("Clip").Look.Text, "0:2[45]") ~= nil and get("Clip").Look.Icon.Visible, "no countdown: " .. get("Clip").Look.Text)
		s:tapOn(get("Clip")) Gui.run(0.6)
		ok(card.Visible, "the box does not open") ok(get("Clip").Look.Text == "📹 CLIP" and not get("Clip").Look.Icon.Visible, "the button does not go back")
		ok(get("Clips").Visible and get("Clips").Look.Text == "🎬 1", "🎬 does not count the clip")
		ok(rectOf(get("Clip")).w < wide, "CLIP does not make room")
		local title = card:GetChildren()[1]
		for _, o in card:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "listo") then title = o end end
		ok(string.find(title.Text, "0:05") ~= nil, "the length: " .. title.Text)

		-- the X closes it, the clip stays
		s:tapOn(card.Cerrar) ok(not card.Visible, "the X does not close the box") ok(get("Clips").Look.Text == "🎬 1", "closing loses the clip")
		ok(#s.prompts == 0, "closing asks something")
		s:tapOn(get("Clips")) ok(list.Visible, "🎬 does not open the list")
		s:tapOn(list.List.Clip1.Compartir)
		local p = s.prompts[1]
		ok(p and p.kind == "share" and string.find(p.launch, "777") ~= nil and p.content.object ~= nil, "sharing from the list")
		p.yes() Gui.run(0.1)
		local note = false
		for _, o in list.List.Clip1:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "compartido") then note = true end end
		ok(note, "a shared clip does not say so")
		s:tapOn(list.List.Clip1.Guardar)
		p = s.prompts[2]
		ok(p and p.kind == "save" and #p.list == 1, "saving from the list")
		p.done({ [p.list[1]] = true }) Gui.run(0.1)
		ok(list.List.Clip1.Guardar.Text == "✓ GUARDADO", "a saved clip does not say so")
		s:tapOn(list.List.Clip1.Guardar) ok(#s.prompts == 2, "it can be saved twice")
		s:tapOn(list.Cerrar) ok(not list.Visible, "the X of the list")

		-- it closes by itself, not while Roblox's own window is open
		record(3) ok(card.Visible, "the second box") Gui.run(9) ok(card.Visible, "it closes too early") Gui.run(4) ok(not card.Visible, "it does not close by itself")
		ok(get("Clips").Look.Text == "🎬 2", "the clip is lost when the box closes by itself")
		record(3) s:tapOn(card.Compartir) Gui.run(25) ok(card.Visible, "it closes while sharing")
		s.prompts[#s.prompts].no() Gui.run(6) ok(card.Visible, "it closes too early after not sharing") Gui.run(7) ok(not card.Visible, "it stays open after not sharing")
		-- share and save the same clip
		record(3) local n = #s.prompts
		s:tapOn(card.Guardar) p = s.prompts[#s.prompts] ok(#s.prompts == n + 1 and p.kind == "save", "GUARDAR") p.done({ [p.list[1]] = true }) Gui.run(0.1)
		ok(card.Visible and card.Guardar.Text == "✓ GUARDADO", "after saving")
		s:tapOn(card.Compartir) ok(s.prompts[#s.prompts].kind == "share", "sharing after saving") s.prompts[#s.prompts].yes() Gui.run(5) ok(not card.Visible, "it stays after sharing")
		-- not saved: nothing changes. No answer at all: the buttons still work
		record(3) s:tapOn(card.Guardar) p = s.prompts[#s.prompts] p.done({ [p.list[1]] = false }) Gui.run(0.1) ok(card.Guardar.Text == "💾 GUARDAR", "it says saved when it is not")
		s:tapOn(card.Guardar) n = #s.prompts Gui.run(3) s:tapOn(card.Compartir) ok(#s.prompts == n + 1, "without an answer from Roblox the buttons are dead")
		s:tapOn(card.Cerrar) ok(not card.Visible, "the X while Roblox does not answer")
		-- only the last ones are kept
		record(2) record(2) Gui.run(14) ok(get("Clips").Look.Text == "🎬 5", "how many are kept: " .. get("Clips").Look.Text)
		s:tapOn(get("Clips")) ok(#list.List:GetChildren() == 5, "the list has " .. #list.List:GetChildren()) s:tapOn(list.Cerrar)
		-- a clip that is gone
		s.capture = nil
		record(2)
		local real = s.services.CaptureService.PromptShareCapture
		s.services.CaptureService.PromptShareCapture = function() error("capture not found") end
		s:tapOn(card.Compartir) ok(not card.Visible and get("Clips").Look.Text == "🎬 4", "a clip that is gone stays in the list: " .. get("Clips").Look.Text)
		s.services.CaptureService.PromptShareCapture = real

		-- by itself at the hype spots
		s.capture = nil
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "mision" }) Gui.run(1) ok(s.capture ~= nil, "AUTO does not record")
		s.capture.ready(Enum.VideoCaptureResult.TimeLimitReached, { TimeLength = 30 }) s.capture = nil Gui.run(0.3) ok(card.Visible, "the box after 30 seconds")
		s:tapOn(card.Cerrar) s:tapOn(get("Clips"))
		local named = false
		for _, o in list.List.Clip1:GetChildren() do if o:IsA("TextLabel") and o.Text == "MISIÓN · 0:30" then named = true end end
		ok(named, "the name of an automatic clip") s:tapOn(list.Cerrar)
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1) ok(s.capture == nil, "AUTO records again too soon")
		Gui.run(90) s:tapOn(get("Auto")) s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1) ok(s.capture == nil, "AUTO off still records")
		s:tapOn(get("Auto")) s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1) ok(s.capture ~= nil, "AUTO back on")
		-- the phone turned while recording: no clip
		s.capture.ready(Enum.VideoCaptureResult.ScreenSizeChanged, nil) s.capture = nil Gui.run(0.3)
		ok(not card.Visible and get("Clip").Look.Text == "📹 CLIP", "after a recording that failed")
		-- a device that cannot
		s.noCapture = Enum.VideoCaptureStartedResult.NoDeviceSupport
		s:tapOn(get("Clip")) Gui.run(0.5) ok(get("Clip").Look.Text == "📹 CLIP" and not card.Visible, "on a device that cannot record")
		s.noCapture = nil

		-- the small panel and the chat button
		s:tapOn(get("Mini")) ok(not hud:GetChildren()[2].Visible, "— does not shrink the panel")
		record = nil
		Gui.run(1)
		scriptErrors()
	end
end

local PARTS = { letters = letters, places = places, fingers = fingers, clips = clips }
for _, name in { "letters", "places", "fingers", "clips" } do if not ONLY or ONLY == name then PARTS[name]() end end
print(string.format("%d checks, %d problems", done, bad))
if bad > 0 then process.exit(1) end
