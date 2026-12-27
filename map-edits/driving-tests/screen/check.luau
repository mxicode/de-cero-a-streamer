-- Tests of the driving screen and the clips, on made-up phones:   lune run check.luau <repo> [places|fingers|clips|sizes|letters] [1/4]
-- Runs the game's real scripts (see stage.luau). Prints every problem; the last line says how many. `places` and `fingers`
-- are slow: "1/4" does only the first of four parts, so they can run side by side.
local process, fs, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Stage = require("./stage")
local Gui = Stage.Gui
local Vector2, Vector3, CFrame, Enum = roblox.Vector2, roblox.Vector3, roblox.CFrame, roblox.Enum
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
local function chatOf(hud) for _, o in hud:GetChildren() do if o:IsA("Frame") and o.ClipsDescendants then return o end end error("no chat") end
local function places()
	for _, d in Stage.DEVICES do
		for _, direccion in { "boton", "inclinar" } do
			for _, tamano in { "chico", "normal", "grande" } do
				for _, lado in { "izquierda", "derecha" } do
					for _, ride in { "Raptor", "Moto" } do
					if d.mouse and (direccion ~= "boton" or tamano ~= "normal" or lado ~= "izquierda") then continue end
					if not mine() then continue end
					where = d.name .. " " .. direccion .. " " .. tamano .. " " .. lado .. " " .. ride
					local wide = d.W > d.H
					local s = Stage.new(ROOT, d)
					s.player:SetAttribute("Controles", string.format("direccion=%s;tamano=%s;lado=%s", direccion, tamano, lado))
					s:hud("StreamHUDv2", "HUD menu", "mission hud")
					s:drive({ ride = ride, mods = ALL })
					Gui.run(1.2, 0.1)
					local c = s.controls
					local hud = s.playerGui.StreamHUD
					local panel = hud:GetChildren()[2]
					local things = { Dash = rectOf(s.dash.frame), Menu = rectOf(s.playerGui.HudMenu.MenuTienda), Live = rectOf(panel) }
					if not d.mouse then
						for name, b in c.buttons do
							local needed = name ~= "Trick" or ride == "Moto"
							ok(b.button.Visible == needed, name .. (needed and " is not showing" or " shows on a car"))
							if needed then things[name] = rectOf(b.button) end
						end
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
					-- THE CHAT: as wide as the panel, from the panel down to the first control, and nothing on top of it
					local chat = rectOf(chatOf(hud))
					ok(not wide or near(chat.w, things.Live.w, 2), string.format("the chat is %.0f wide, the panel %.0f", chat.w, things.Live.w))
					ok(chat.y - things.Live.y - things.Live.h <= 7, "there is room between the panel and the chat")
					local below = Gui.H
					for name, r in things do
						if name ~= "Live" then
							local x, y = overlap(chat, r)
							ok(x <= 0 or y <= 0, string.format("the chat is on top of %s (%.0f x %.0f)", name, x, y))
							if x > 0 and r.y > chat.y then below = math.min(below, r.y) end
						end
					end
					ok(below - chat.y - chat.h <= 8, string.format("the chat could go down %.0f more", below - chat.y - chat.h))
					if wide and lado == "izquierda" and tamano == "normal" then
						local most = Gui.H - things.Live.y - things.Live.h
						ok(chat.h > (d.H > 500 and 0.7 or direccion == "inclinar" and 0.8 or 0.73) * most, string.format("the chat has only %.0f of the %.0f under the panel", chat.h, most))
					end
					if not d.mouse then
						-- messages stay off the chat, the gauges and the buttons
						local talk = s.screen:GetAttribute("Talk")
						local t = { x = talk.X - talk.Y / 2, y = talk.Z - 40, w = talk.Y, h = 40 }
						ok(talk.Y >= 140, "messages have only " .. talk.Y)
						for name, r in things do local x, y = overlap(t, r) ok(x <= 0 or y <= 0, "messages are on top of " .. name) end
						local x, y = overlap(t, chat) ok(x <= 0 or y <= 0, "messages are on top of the chat")
						for name, r in things do
							local least = (name == "Gas" or name == "Brake") and 48 or (name == "Nitro" and ride == "Moto") and 24 or 34
							if name ~= "Steer" then ok(math.min(r.w, r.h) >= least, string.format("%s is only %.0f x %.0f", name, r.w, r.h)) end
						end
						-- the steering is small, its place for the thumb is not, and it stays off the edge where iPhones listen for swipes
						local thumb, steer = c.rects.Thumb, things.Steer
						ok(math.min(thumb.w, thumb.h) >= 48, string.format("the thumb has only %.0f x %.0f", thumb.w, thumb.h))
						ok(steer.x >= thumb.x and steer.x + steer.w <= thumb.x + thumb.w and near(steer.x + steer.w / 2, thumb.x + thumb.w / 2, 1), "the button is not in the middle of its place")
						ok(steer.h <= (direccion == "inclinar" and 14 or 0.4 * c.rects.unit + 1) and steer.h >= (direccion == "inclinar" and 8 or 24), string.format("the steering is %.0f high", steer.h))
						if wide then ok(steer.y + steer.h <= Gui.H - 20 and things.Dash.y + things.Dash.h <= Gui.H - 18, "something touches the edge at the bottom") end
						-- everything a mission can say at once, with a hint of the driving on top of that
						s.missionEvent.OnClientEvent:Fire("status", "Lleva la mercancía al Auto Center del Valle (2/3)") s.missionEvent.OnClientEvent:Fire("timer", 95)
						s.missionEvent.OnClientEvent:Fire("toast", "¡Buen trabajo! Ahora ve al siguiente punto")
						s.vehicleEvent.OnClientEvent:Fire("toast", "Del ACELERADOR a DERRAPE para derrapar", 9) Gui.run(0.2, 0.1)
						local mission, said = s.playerGui.MissionHUD, nil
						for _, l in s.playerGui.MissionMessages.Toasts:GetChildren() do if l:IsA("TextLabel") and l.Name ~= "Toast" then said = l end end
						local texts = { status = mission.Status, clock = mission.Timer, message = said, hint = s.playerGui.MissionMessages.Toasts:FindFirstChild("Toast") or s.playerGui.VehicleHUD.Toast }
						for name, o in texts do
							local q = rectOf(o)
							ok(o.Visible and q.x >= 0 and q.y >= 0 and q.x + q.w <= Gui.W and q.y + q.h <= Gui.H, "the " .. name .. " of a mission does not show")
							for other, o2 in texts do if name < other then local x, y = overlap(q, rectOf(o2)) ok(x <= 0 or y <= 0, string.format("the %s of a mission is on top of its %s (%.0f)", name, other, y)) end end
							for other, q2 in things do local x, y = overlap(q, q2) ok(x <= 0 or y <= 0, string.format("the %s of a mission is on top of %s (%.0f x %.0f)", name, other, x, y)) end
							local x, y = overlap(q, chat) ok(x <= 0 or y <= 0, string.format("the %s of a mission is on top of the chat (%.0f x %.0f)", name, x, y))
						end
						-- a clip that is ready changes nothing around the panel
						s:tapOn(hud:FindFirstChild("Clip", true)) Gui.run(2, 0.1) s:tapOn(hud:FindFirstChild("Clip", true)) Gui.run(1, 0.1)
						local offer = hud:FindFirstChild("ClipListo", true)
						if ok(offer.Visible, "the clip does not show") then
							local p, q = rectOf(panel), rectOf(chatOf(hud))
							ok(near(p.h, things.Live.h, 0.1) and near(q.y, chat.y, 0.1) and near(q.h, chat.h, 0.1), "a clip takes room from the chat")
							local right = 0
							for _, n in { "Compartir", "Guardar", "Cerrar" } do
								local b = rectOf(offer:FindFirstChild(n, true))
								ok(b.w >= 34 and b.h >= 34, string.format("%s of the clip is only %.0f x %.0f", n, b.w, b.h))
								ok(b.x >= right and b.x + b.w <= p.x + p.w + 1, n .. " is not in the panel")
								right = b.x + b.w
							end
						end
						-- and the windows fit
						s.options:toggle()
						local o = rectOf(s.options.frame)
						ok(o.x >= 0 and o.y >= 0 and o.x + o.w <= Gui.W and o.y + o.h <= Gui.H, string.format("the window CONTROLES leaves the screen (%.0f %.0f %.0f %.0f)", o.x, o.y, o.w, o.h))
						local clips = s.playerGui.StreamHUDClips.MisClips
						clips.Size = roblox.UDim2.fromOffset(410, 74 + 5 * 54)
						o = rectOf(clips)
						ok(o.x >= 0 and o.y >= 0 and o.x + o.w <= Gui.W and o.y + o.h <= Gui.H, string.format("the window MIS CLIPS leaves the screen (%.0f %.0f %.0f %.0f)", o.x, o.y, o.w, o.h))
						-- on foot: messages next to the chat
						s:getOff()
						s.missionEvent.OnClientEvent:Fire("toast", "¡Buen trabajo! Ahora ve al siguiente punto") Gui.run(0.2, 0.1)
						if wide then
							local x, y = overlap(rectOf(s.playerGui.MissionMessages.Toasts), rectOf(chatOf(hud)))
							ok(x <= 0 or y <= 0, "on foot messages are on top of the chat")
						end
					end
					scriptErrors()
					end
				end
			end
		end
	end
end

---------------------------------------------------------------------
-- sizes: the plan alone (Ui.plan), on thousands of screens: phones, folding phones and tablets, held either way, with every
-- option, with and without NITRO, extras and the motorcycle's button
---------------------------------------------------------------------
local function sizes()
	where = "sizes"
	local s = Stage.new(ROOT, Stage.device("iphone16pro"))
	local Ui = s.require(s.shared.Vehicle.Ui)
	local found = {}
	local function note(what, at) found[what] = found[what] or { n = 0, at = at } found[what].n += 1 end
	for w = 340, 1400, 17.37 do
		for h = 340, 1400, 15.31 do
			local short, ratio = math.min(w, h), math.max(w, h) / math.min(w, h)
			if not ((short <= 500 and ratio >= 1.6 and ratio <= 2.35) or (short >= 600 and ratio <= 1.75)) then continue end
			local view = Vector2.new(w, h)
			for _, side in (short >= 380 and short <= 500 and w / h > 1.9) and { 0, 62 } or { 0 } do
				local W, H = w - 2 * side, h - 58
				local chat, sky, _, big = Ui.chat(view), Ui.sky(W, view), Ui.stream(view)
				local under = 8 + Ui.STREAM_H * big + 5
				if sky.w < 125 or sky.x - sky.w / 2 < 0 or sky.x + sky.w / 2 > W then note("no sky for the banners", string.format("%.0f x %.0f", w, h)) end
				for _, tamano in { "chico", "normal", "grande" } do for _, lado in { "izquierda", "derecha" } do for kind = 1, 4 do for _, direccion in { "boton", "inclinar" } do
					local all, trick = kind % 2 == 1, kind > 2
					local at = string.format("%.0f x %.0f, %d at the sides, %s %s %s, %s", w, h, side, direccion, tamano, lado, (trick and "motorcycle, " or "") .. (all and "with everything" or "no extras"))
					done += 1
					local good, r = pcall(Ui.plan, W, H, true, { tamano = tamano, lado = lado, direccion = direccion }, chat, { nitro = all, mods = all, trick = trick })
					if not good then note("error: " .. tostring(r), at) continue end
					local things = { Steer = r.Steer, Gas = r.Gas, Brake = r.Brake, Hand = r.Hand, Camera = r.Camera, Reset = r.Reset, Options = r.Options, Exit = r.Exit, Dash = r.Dash }
					if all then things.Nitro, things.Mod1, things.Mod2, things.Mod3 = r.Nitro, r.Mod1, r.Mod2, r.Mod3 end
					if trick then
						things.Trick = r.Trick
						if r.Trick.h < 26 or r.Trick.w < 44 then note("the button for tricks is tiny", at) end
						if all and r.Nitro.h < 18 then note("NITRO of the motorcycle is tiny", at .. string.format(": %d x %d", r.Nitro.w, r.Nitro.h)) end
					end
					things.Chat = { x = 10, y = under, w = chat - 10, h = r.left - 5 - under }
					things.Messages = { x = r.talk.X - r.talk.Y / 2, y = r.talk.Z - 40, w = r.talk.Y, h = 40 }
					if r.Gas.w < (tamano == "chico" and 44 or 48) then note("the pedals are tiny", at) end
					if r.Dash.w < 1.85 * r.unit then note("the gauges are squeezed", at) end
					if things.Chat.h < (lado == "izquierda" and 90 or 20) then note("the chat is tiny, pedals on the " .. (lado == "izquierda" and "right" or "left"), at) end
					if things.Messages.w < 100 then note("messages are squeezed", at) end
					for a, p in things do
						if p.x < -0.5 or p.y < -0.5 or p.x + p.w > W + 0.5 or p.y + p.h > H + 0.5 then note(a .. " leaves the screen", at) end
						for b, q in things do
							if a < b then
								local x, y = overlap(p, q)
								if x > 0.5 and y > 0.5 then note(a .. " is on top of " .. b, at) end
							end
						end
					end
				end end end end
			end
		end
	end
	for what, f in found do ok(false, string.format("%s, %d times, e.g. %s", what, f.n, f.at)) end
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

		-- the sliding button: where the thumb is, is how hard it turns, exactly as in version 179 (the pad of 192 x 86)
		local w, strip = r("Thumb"), r("Steer")
		local cx, cy = w.x + w.w / 2, strip.y + strip.h / 2
		local function at(x) return cx + x * w.w / 2 end
		local function old(x) return math.sign(x) * math.clamp((math.abs(x) - 0.06) / 0.56, 0, 1) ^ 1.25 end
		local home = c.slider.knob.Position.X.Offset
		local t = s:finger(cx, cy)
		i = input() ok(i.steer == 0, "a thumb on the middle turns: " .. i.steer)
		for _, x in { 0.04, 0.15, 0.3, 0.45, 0.62, 0.9, -0.2, -0.4, -0.7 } do
			s:move(t, at(x), cy) i = input() ok(near(i.steer, old(x), 0.001), string.format("thumb at %.2f turns %.3f, before it was %.3f", x, i.steer, old(x)))
		end
		s:move(t, at(0.3), cy) i = input()
		ok(c.slider.knob.Position.X.Offset > home + 5, "the button does not slide with the thumb")
		-- the thumb may leave it without letting go
		s:move(t, at(1.6), w.y - 60) i = input() ok(i.steer == 1, "a thumb that slides off keeps steering: " .. i.steer)
		s:lift(t) i = input() ok(i.steer == 0, "it does not come back: " .. i.steer)
		ok(near(c.slider.knob.Position.X.Offset, home, 0.5), "the button does not come back to the middle")
		-- a tap on an arrow turns all the way
		t = s:finger(strip.x + strip.w - 6, cy) i = input() ok(i.steer > 0.95, "a tap on the right arrow: " .. i.steer) s:lift(t)
		t = s:finger(strip.x + 6, cy) i = input() ok(i.steer < -0.95, "a tap on the left arrow: " .. i.steer) s:lift(t)
		i = input()
		-- the thumb does not have to hit what is drawn: all of the old, bigger place answers, and down to the edges of the glass
		for _, p in { { at(0.95), w.y + 3, 1, "above it" }, { at(0.95), Gui.H - 2, 1, "under it" }, { 3, cy, -1, "at the left edge" }, { at(-0.95), w.y - 20, -1, "well above it" }, { at(1.1), cy, 1, "right of it" } } do
			if Gui.buttonAt(s.playerGui, p[1], p[2]) == nil then
				t = s:finger(p[1], p[2]) i = input() ok(i.steer == p[3], string.format("a thumb %s (%.0f, %.0f): %.2f", p[4], p[1], p[2], i.steer)) s:lift(t) i = input()
			end
		end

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

		-- NITRO: full gas while it is held; what is left stays in the bottle; a tap burns all of it, with the thumb back on the gas
		local nitro = c.buttons.Nitro
		local function says() return nitro.look.label.Text end
		Gui.run(6) ok(says() == "NITRO", "a full bottle says " .. says())
		t = s:finger(mid("Nitro")) i = input() ok(i.nitro == true and i.gas == 1 and i.nitroPower == 1.4 and says() == "¡NITRO!", "a finger on NITRO")
		Gui.run(0.6) s:lift(t) i = input() ok(not i.nitro and i.gas == 0, "letting go of NITRO after holding it") ok(says() == "NITRO", "with two thirds left it says " .. says())
		t = s:finger(mid("Gas")) input() s:move(t, mid("Nitro")) Gui.run(0.15) s:move(t, mid("Gas")) i = input() ok(i.nitro and i.gas == 1, "a tap on NITRO and back to the gas")
		Gui.run(2.2) i = s.car.input ok(not i.nitro and i.gas == 1, "an empty bottle still burns") ok(string.match(says(), "^%d+%%$") ~= nil, "an empty bottle says " .. says())
		s:move(t, mid("Nitro")) i = input() ok(not i.nitro and i.gas == 1, "an empty bottle opens")
		s:lift(t) Gui.run(1) local slow = tonumber(string.match(says(), "%d+"))
		s.car.sim.pilot.mix, s.car.sim.forward = 1, 40 Gui.run(2) local fast = tonumber(string.match(says(), "%d+"))
		ok(says() == "NITRO" or (slow and fast and fast - slow > 25), "drifting does not fill it faster: " .. tostring(slow) .. " to " .. says())
		s.car.sim.pilot.mix, s.car.sim.forward = 0, 0 Gui.run(8)
		t = s:finger(mid("Nitro")) i = input() ok(i.nitro == true, "a third of a bottle does not open") b = nil
		local foot = s:finger(mid("Brake")) i = input() ok(not i.nitro and i.brake == 1 and i.gas == 0, "the brake does not close it") s:lift(foot) s:lift(t) i = input()
		Gui.run(20) ok(says() == "NITRO", "after 20 seconds it says " .. says())
		-- a tap with the thumb nowhere near the gas: the power stays on for a moment, then it closes
		t = s:finger(mid("Nitro")) Gui.run(0.1) s:lift(t) Gui.run(0.1) i = s.car.input ok(i.nitro and i.gas == 1, "right after a tap the power is off") Gui.run(0.6) i = s.car.input ok(not i.nitro and i.gas == 0, "a tap alone keeps driving")
		t = s:finger(mid("Gas", 0.5, 0.9)) i = input() ok(i.gas == 1, "a first touch at the bottom of the gas is full power: " .. i.gas) s:lift(t)
		local a, b = s:finger(mid("Gas")), s:finger(mid("Brake"))
		i = input() ok(i.gas == 1 and i.brake == 1, "both pedals at once") s:lift(a) s:lift(b)
		-- steering and gas together, lifted one after the other
		a, b = s:finger(at(0.9), cy), s:finger(mid("Gas"))
		i = input() ok(i.gas == 1 and i.steer == 1, "steering and gas together")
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
		ok(s.options.choice.direccion == "boton" and s.options.buttons.direccion.volante == nil and s.options.buttons.direccion.flechas == nil, "what a new player gets")
		local chat = rectOf(chatOf(s.playerGui.StreamHUD))
		s:tapOn(s.options.buttons.direccion.inclinar.button)
		ok(r("Steer").h < 15 and s.options.choice.direccion == "inclinar", "INCLINAR does not make the button a small mark")
		ok(rectOf(chatOf(s.playerGui.StreamHUD)).h > chat.h + 5, "INCLINAR does not give the chat more room")
		local last = s.sent[#s.sent]
		ok(last and last[1] == "controles" and last[2] == "direccion=inclinar;sensibilidad=normal;tamano=normal;lado=izquierda;vibracion=si", "what goes to the server: " .. tostring(last and last[2]))
		ok(last and #last[2] <= 120 and string.match(last[2], "^[%w=;]+$") ~= nil, "the server would refuse it")
		s:tapOn(s.options.buttons.lado.derecha.button) ok(r("Gas").x < Gui.W / 2 and r("Steer").x > Gui.W / 2, "DERECHA does not move the steering to the right")
		local big = r("Gas").h
		s:tapOn(s.options.buttons.tamano.chico.button) ok(r("Gas").h < big, "CHICO is not smaller")
		s:tapOn(s.options.buttons.vibracion.no.button) ok(s.haptics.on == false, "vibration is still on")
		s:tapOn(win.Normal) ok(r("Steer").h > 20 and r("Gas").x > Gui.W / 2 and near(r("Gas").h, big, 0.1) and s.haptics.on, "RESTABLECER")
		ok(s.sent[#s.sent][2] == "direccion=boton;sensibilidad=normal;tamano=normal;lado=izquierda;vibracion=si", "RESTABLECER is not saved")
		s:tapOn(win.Cerrar) ok(not win.Visible, "the X does not close the window")
		s:tapOn(c.small.Options.button) s:tapOn(win.Listo) ok(not win.Visible, "LISTO does not close the window")

		-- what the server had kept
		local count = #s.sent
		s.player:SetAttribute("Controles", "direccion=flechas;lado=derecha;tamano=grande;nada=1;sensibilidad=loca")
		ok(s.options.choice.direccion == "boton", "the arrows of version 180 do not become the button")
		ok(s.options.choice.lado == "derecha" and s.options.choice.sensibilidad == "normal", "what the server kept does not come back")
		ok(#s.sent == count, "loading sends it back to the server")
		q = r("Steer")
		t = s:finger(q.x + 5, q.y + q.h / 2) i = input() ok(i.steer < -0.95, "left arrow: " .. i.steer) s:move(t, q.x + q.w - 5, q.y + q.h / 2) i = input() ok(i.steer > 0.95, "sliding to the right arrow: " .. i.steer) s:lift(t) i = input()
		t = s:finger(Gui.W - 3, q.y + q.h / 2) i = input() ok(i.steer == 1, "at the right edge of the glass: " .. i.steer) s:lift(t) i = input()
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
		t = s:finger(at(0.9), w.y + 5) i = input() ok(math.abs(i.steer) < 0.01, "with tilting a thumb on the left still steers: " .. i.steer) s:lift(t) i = input()
		s.gravity = Vector3.new(0, -9.81, 0) i = input() ok(math.abs(i.steer) < 0.03, "a phone flat on the table: " .. i.steer)

		-- the wheel of version 180 becomes the button too; the same button on every vehicle
		s.player:SetAttribute("Controles", "direccion=volante")
		ok(s.options.choice.direccion == "boton" and near(r("Steer").h, strip.h, 0.1), "the wheel of version 180 does not become the button")
		s:getOff()
		ok(not s.screen.Enabled and not win.Visible, "the driving screen stays after getting off")
		s:getOn("Moto") ok(s.screen.Enabled and c.slider.knob.Parent ~= nil, "the motorcycle has no steering")
		ok(not c.buttons.Nitro.button.Visible, "NITRO shows on a motorcycle without it")
		-- CABALLITO: right above the gas, keeps the power on, and only on the motorcycle
		local trick = c.buttons.Trick
		i = input() ok(trick.button.Visible and not i.trick, "CABALLITO is not showing, or is pressed by itself")
		t = s:finger(mid("Gas", 0.5, 0.4)) i = input() ok(i.gas == 1 and not i.trick, "the gas of the motorcycle")
		s:move(t, mid("Trick")) i = input() ok(i.gas == 1 and i.trick == true, "sliding up from the gas to CABALLITO")
		ok(near(trick.level, 1), "CABALLITO does not look pressed")
		s:move(t, mid("Gas", 0.5, 0.3)) i = input() ok(i.gas == 1 and not i.trick, "and back down to the gas")
		s:move(t, mid("Trick")) i = input() s:move(t, mid("Hand")) i = input() ok(i.gas == 1 and i.hand == 1 and not i.trick, "from CABALLITO to DERRAPE")
		s:lift(t) i = input() ok(i.gas == 0 and not i.trick, "letting go of CABALLITO")
		t = s:finger(mid("Trick")) i = input() ok(i.gas == 1 and i.trick == true, "a finger straight on CABALLITO") s:lift(t)
		a, b = s:finger(mid("Trick")), s:finger(mid("Brake")) i = input() ok(i.brake == 1 and i.gas == 0, "the brake wins over CABALLITO") s:lift(a) s:lift(b)
		ok(trick.look.label.Text == "CABALLITO", "the button says " .. trick.look.label.Text)
		s.car.sim.airTime = 0.4 input() ok(trick.look.label.Text == "MORTAL", "in the air the button says " .. trick.look.label.Text)
		s.car.sim.airTime = 0 input()
		-- the seconds of a wheelie on the screen, and a flip
		s.car.sim.trick.mode, s.car.sim.wheels[1].contact, s.car.sim.forward = "caballito", false, 30
		Gui.run(2.2) local label = s.playerGui.VehicleHUD.Toast
		local shown = tonumber(string.match(label.Text, "^CABALLITO%s+([%d%.]+) s$"))
		ok(label.Visible and shown and near(shown, 2.1, 0.25), "after 2.2 seconds on the back wheel it says: " .. label.Text)
		s.car.sim.trick.mode, s.car.sim.wheels[1].contact, s.car.sim.forward = nil, true, 0
		Gui.run(2.5) ok(not label.Visible, "the seconds stay on the screen")
		s.car.sim.trick.flips = 1 Gui.run(0.4) ok(label.Visible and label.Text == "¡MORTAL!", "after a flip it says: " .. label.Text)
		s.car.sim.trick.flips = 3 Gui.run(0.4) ok(label.Text == "¡DOBLE MORTAL!", "after two it says: " .. label.Text)
		Gui.run(2.5)
		-- pedals on the left: the chat goes down to CABALLITO; NITRO lies above DERRAPE then, not under the chat
		if d.W > d.H then
			s.player:SetAttribute("Controles", "lado=derecha") Gui.run(0.1)
			local hud = s.playerGui.StreamHUD
			local free = rectOf(chatOf(hud))
			ok(near(free.y + free.h, r("Trick").y - 5, 2), "there is room left over CABALLITO")
			s.model:SetAttribute("NitroPower", 1.4) Gui.run(0.1)
			local less = rectOf(chatOf(hud))
			ok(c.buttons.Nitro.button.Visible and less.y + less.h <= math.min(r("Nitro").y, r("Trick").y), "the chat is on top of NITRO")
			-- a car: without NITRO the chat goes down to DERRAPE; with it, not on top of it
			s:getOff() s:getOn("Raptor") Gui.run(0.1)
			free = rectOf(chatOf(hud))
			ok(not trick.button.Visible, "CABALLITO shows on a car")
			ok(near(free.y + free.h, r("Hand").y - 5, 2), "without NITRO there is room left over the pedals")
			s.model:SetAttribute("NitroPower", 1.4) Gui.run(0.1)
			less = rectOf(chatOf(hud))
			ok(c.buttons.Nitro.button.Visible and less.y + less.h <= r("Nitro").y, "the chat is on top of NITRO")
			s.player:SetAttribute("Controles", "") Gui.run(0.1)
		end
		s:getOff() s:getOn("Raptor")
		i = input() ok(not trick.button.Visible, "CABALLITO shows on a car")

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
	-- tricks: X, and LB on a gamepad. On a car LB shifts down and X does nothing
	s.pad = {} s.UIS.GamepadEnabled = false
	s.keys = { [Key.X] = true } i = input() ok(not i.trick and i.gas == 0, "X does something in a car")
	s:getOff() s:getOn("Moto")
	i = input() ok(i.trick == true and i.gas == 1, "X on the motorcycle")
	s.keys = { [Key.X] = true, [Key.S] = true } i = input() ok(i.gas == 0 and i.brake == 1, "the brake wins over X")
	s.keys = {} i = input() ok(not i.trick and i.gas == 0, "letting go of X")
	s.UIS.GamepadEnabled = true
	local LB = { KeyCode = Key.ButtonL1, Position = Vector3.zero, UserInputType = Enum.UserInputType.Gamepad1, UserInputState = Enum.UserInputState.Begin }
	s.UIS.InputBegan:Fire(LB, true) s.pad = { LB } Gui.run(0.05)
	ok(s.car.input.trick == true and not s.car.input.shiftDown and not s.car.input.manual, "LB on the motorcycle")
	s.pad = {} s:getOff() s:getOn("Raptor") s.car.sim.forward = 30 Gui.run(0.05) s.UIS.InputBegan:Fire(LB, true) Gui.run(0.02)
	ok(s.car.input.manual and not s.car.input.trick, "LB does not shift in a car")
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
		local card, list, panel = get("ClipListo"), s.playerGui.StreamHUDClips.MisClips, hud:GetChildren()[2]
		local function record(seconds) s:tapOn(get("Clip")) Gui.run(seconds) s:tapOn(get("Clip")) Gui.run(0.8) end
		local chat = rectOf(chatOf(hud))
		local function same() local q = rectOf(chatOf(hud)) return near(q.y, chat.y, 0.1) and near(q.h, chat.h, 0.1) and near(q.w, chat.w, 0.1) end
		ok(not card.Visible and not get("Clips").Visible, "the box or the list shows before any clip")
		ok(string.find(list.Parent.Name, "^StreamHUD") ~= nil, "the soccer game would hide the list (see hideOthers in futbol controls)")
		local wide = rectOf(get("Clip")).w

		s:tapOn(get("Clip")) Gui.run(5)
		ok(s.capture ~= nil, "CLIP does not record")
		ok(string.find(get("Clip").Look.Text, "0:2[45]") ~= nil and get("Clip").Look.Icon.Visible, "no countdown: " .. get("Clip").Look.Text)
		s:tapOn(get("Clip")) Gui.run(0.32)
		ok(card.Visible and panel.Visible and not get("Usual").Visible, "the clip does not show in the panel") ok(get("Clip").Look.Text == "📹 CLIP" and not get("Clip").Look.Icon.Visible, "the button does not go back")
		ok(same(), "the clip takes room from the chat")
		ok(string.find(get("Title").Text, "0:05") ~= nil, "the length: " .. get("Title").Text)
		-- a second tap meant for CLIP does nothing
		s:tapOn(get("Compartir")) ok(#s.prompts == 0 and card.Visible, "a double tap on CLIP shares it") Gui.run(0.5)

		-- the X brings the usual buttons back, the clip stays
		s:tapOn(get("Cerrar")) ok(not card.Visible and get("Usual").Visible, "the X does not close it") ok(get("Clips").Visible and get("Clips").Look.Text == "🎬 1", "closing loses the clip: " .. get("Clips").Look.Text)
		ok(rectOf(get("Clip")).w < wide, "CLIP does not make room") ok(same(), "the chat changed")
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
		record(3) ok(card.Visible, "the second clip") Gui.run(9) ok(card.Visible, "it closes too early") Gui.run(4) ok(not card.Visible, "it does not close by itself")
		ok(get("Clips").Look.Text == "🎬 2", "the clip is lost when the box closes by itself")
		record(3) s:tapOn(get("Compartir")) Gui.run(25) ok(card.Visible, "it closes while sharing")
		s.prompts[#s.prompts].no() Gui.run(6) ok(card.Visible, "it closes too early after not sharing") Gui.run(7) ok(not card.Visible, "it stays open after not sharing")
		-- share and save the same clip
		record(3) local n = #s.prompts
		s:tapOn(get("Guardar")) p = s.prompts[#s.prompts] ok(#s.prompts == n + 1 and p.kind == "save", "GUARDAR") p.done({ [p.list[1]] = true }) Gui.run(0.1)
		ok(card.Visible and get("Guardar").Look.Text == "✓ GUARDADO", "after saving")
		s:tapOn(get("Compartir")) ok(s.prompts[#s.prompts].kind == "share", "sharing after saving") s.prompts[#s.prompts].yes() Gui.run(5) ok(not card.Visible, "it stays after sharing")
		-- not saved: nothing changes. No answer at all: the buttons still work
		record(3) s:tapOn(get("Guardar")) p = s.prompts[#s.prompts] p.done({ [p.list[1]] = false }) Gui.run(0.1) ok(get("Guardar").Look.Text == "💾 GUARDAR", "it says saved when it is not")
		s:tapOn(get("Guardar")) n = #s.prompts Gui.run(3) s:tapOn(get("Compartir")) ok(#s.prompts == n + 1, "without an answer from Roblox the buttons are dead")
		s:tapOn(get("Cerrar")) ok(not card.Visible, "the X while Roblox does not answer")
		-- only the last ones are kept
		record(2) Gui.run(14) record(2) Gui.run(14) ok(get("Clips").Look.Text == "🎬 5", "how many are kept: " .. get("Clips").Look.Text)
		s:tapOn(get("Clips")) ok(#list.List:GetChildren() == 5, "the list has " .. #list.List:GetChildren()) s:tapOn(list.Cerrar)
		-- a clip that is gone
		s.capture = nil
		record(2)
		local real = s.services.CaptureService.PromptShareCapture
		s.services.CaptureService.PromptShareCapture = function() error("capture not found") end
		s:tapOn(get("Compartir")) ok(not card.Visible and get("Clips").Look.Text == "🎬 4", "a clip that is gone stays in the list: " .. get("Clips").Look.Text)
		s.services.CaptureService.PromptShareCapture = real

		-- by itself at the hype spots
		s.capture = nil
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "mision" }) Gui.run(1) ok(s.capture ~= nil, "AUTO does not record")
		s.capture.ready(Enum.VideoCaptureResult.TimeLimitReached, { TimeLength = 30 }) s.capture = nil Gui.run(0.3) Gui.run(0.5) ok(card.Visible, "a clip of 30 seconds does not show")
		s:tapOn(get("Cerrar")) s:tapOn(get("Clips"))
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

		-- the small panel: the chat grows. A clip opens the panel, and then it is small again
		s:tapOn(get("Mini")) Gui.run(0.1) ok(not panel.Visible and rectOf(chatOf(hud)).h > chat.h + 30, "— does not shrink the panel")
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1)
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" })
		if not s.capture then Gui.run(90) s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1) end
		s.capture.ready(Enum.VideoCaptureResult.TimeLimitReached, { TimeLength = 30 }) s.capture = nil Gui.run(0.6)
		ok(panel.Visible and card.Visible, "a clip does not show with the small panel") s:tapOn(get("Cerrar")) Gui.run(0.1) ok(not panel.Visible, "the panel stays big after the clip")
		s:tapOn(hud:GetChildren()[3]) Gui.run(0.1) ok(panel.Visible and same(), "the panel does not come back")
		record = nil

		-- the chat fills its place, newest on top, and no message is cut in half; also after it grew and got small again
		Gui.run(90)
		local function newest() local n = 0 for _, l in chatOf(hud):GetChildren() do if l:IsA("TextLabel") then n = math.min(n, l.LayoutOrder) end end return n end
		local function full(when, atLeast)
			local before repeat before = newest() Gui.run(0.15) until newest() == before -- (not in the moment a message comes in)
			local q, seen, last, hidden = rectOf(chatOf(hud)), 0, 0, 0
			local top, next = -1e9, 0 -- the newest hidden one and the oldest showing one
			for _, l in chatOf(hud):GetChildren() do
				if l:IsA("TextLabel") then
					if l.Visible then
						local m = rectOf(l)
						seen += 1
						ok(m.y >= q.y - 1 and m.y + m.h <= q.y + q.h + 1, when .. " a message is cut: " .. l.Text)
						last = math.max(last, m.y + m.h) top = math.max(top, l.LayoutOrder)
					else hidden += 1 next = math.min(next, l.LayoutOrder) end
				end
			end
			ok(seen >= atLeast, when .. " only " .. seen .. " messages are showing")
			ok(hidden == 0 or next > top, when .. " an old message shows and a newer one does not")
			ok(q.y + q.h - last < 32, string.format("%s %.0f empty under the last message", when, q.y + q.h - last))
			return seen
		end
		local wide = Stage.device(name).W > 500
		local n1 = full("with the panel", wide and 10 or 25)
		s:tapOn(get("Mini")) local n2 = full("with the small panel", n1 + 1)
		s:tapOn(hud:GetChildren()[3]) full("with the panel again", wide and 10 or 25)
		s:getOff() local n3 = full("on foot", wide and 7 or 20)
		if wide then s:getOn("Raptor") ok(full("driving again", 10) > n3, "driving does not show more messages than on foot") end
		Gui.run(1)
		scriptErrors()
	end
end

---------------------------------------------------------------------
-- flames: with the nitro on, the camera shows the fire at the exhaust above the gauges and not behind them
---------------------------------------------------------------------
local function flames()
	-- (attribute HalfLength of each model, and the exhausts from the garage's script)
	local HALF = { Toro = 5.03, Pony = 5.07, Resortera = 4.97, Raptor = 6.69, RazerXP = 4.25, Razer = 3.5, Canam = 3.9, Arenero = 3.7, Cuatrimoto = 2.1 }
	local garage = fs.readFile(ROOT .. "/src/place/ServerScriptService/SpeedingVibesGarage.server.luau")
	local list = assert(string.match(garage, "\nlocal EXHAUSTS = {(.-)\n}\n"), "no EXHAUSTS in the garage")
	local function vec(text) local x, y, z = string.match(text, "([%-%d%.]+), ([%-%d%.]+), ([%-%d%.]+)") return Vector3.new(tonumber(x), tonumber(y), tonumber(z)) end
	local ends = {}
	for car, body in string.gmatch(list, "\n\t(%w+) = (%b{})") do
		ends[car] = {}
		for e in string.gmatch(string.sub(body, 2, -2), "%b{}") do
			local aim = string.match(e, "aim = Vector3%.new%((.-)%)")
			table.insert(ends[car], { at = vec(string.match(e, "at = Vector3%.new%((.-)%)")), wide = tonumber(string.match(e, "wide = ([%d%.]+)")), aim = aim and vec(aim).Unit or Vector3.new(0, 0, 1) })
		end
	end
	local tops = {}
	for car, speed in string.gmatch(garage, 'key = "(%w+)"[^\n]- speed = (%d+)') do tops[car] = tonumber(speed) end
	for car in HALF do ok(ends[car] ~= nil and #ends[car] > 0, "no exhaust for " .. car) end
	for _, device in Stage.DEVICES do
		local s = Stage.new(ROOT, device)
		s:hud("StreamHUDv2", "HUD menu", "CarPicker", "mission hud")
		s:drive({ ride = "Raptor", mods = { NitroPower = 1.35, NitroTime = 3 } })
		Gui.run(0.5)
		local dash = rectOf(s.dash.frame)
		local low = dash.y + device.top
		dash = { x = dash.x + device.left - 3, y = low - 3, w = dash.w + 6, h = dash.h + 6 }
		ok(near(s.dash:top(), low, 1.5), device.name .. ": the gauges are not where the camera thinks")
		local Camera = s.real(s.shared.Vehicle.Camera)
		for car, half in HALF do
			local e, tail = ends[car], Vector3.new(0, 1e9, 0)
			local alone = #e == 1 and 1.25 or 1
			local function long(x) return (2.2 + 3 * x.wide * alone) * alone end -- (as in Effects)
			for _, x in e do
				local tip = x.at + x.aim * long(x) * 0.9
				tail = Vector3.new(0, math.min(tail.Y, tip.Y), math.max(tail.Z, tip.Z))
			end
			for view = 1, 2 do
				for _, speed in { 45, 80, tops[car] * 1.35 } do
					local model = { GetAttribute = function(_, n) return n == "HalfLength" and half or nil end }
					local chassis = { CFrame = CFrame.new(0, 3, 0), Parent = model }
					local cam = Camera.new()
					cam:start(model, chassis)
					if view == 2 then cam:next() end
					local function run(seconds, nitro)
						for _ = 1, seconds * 60 do
							cam:update(1 / 60, { vel = Vector3.new(0, 0, -speed), up = Vector3.new(0, 1, 0), forward = speed, latAcc = 0, longAcc = speed <= 80 and 35 * nitro or 0, airTime = 0, nitro = nitro, offroad = 0, steep = 0, ground = Vector3.new(0, 1, 0), tail = tail, low = low },
								{ yaw = 0, pitch = 0, zoom = 0 })
						end
					end
					run(2, 0) run(0.8, 1)
					local eye, scale = s.camera.CFrame, device.H / 2 / math.tan(math.rad(s.camera.FieldOfView) / 2)
					local all, seen = 0, 0
					for _, x in e do
						for i = 0, 17 do
							local p = eye:PointToObjectSpace(chassis.CFrame.Position + x.at + x.aim * long(x) * i / 20)
							local px, py = device.W / 2 - p.X / p.Z * scale, device.H / 2 + p.Y / p.Z * scale
							all += 1
							if p.Z < -0.5 and px > 0 and px < device.W and py > 0 and py < device.H and not (px > dash.x and px < dash.x + dash.w and py > dash.y and py < dash.y + dash.h) then seen += 1 end
						end
					end
					ok(seen / all >= 0.9, string.format("%s, %s, view %d at %.0f: only %.0f%% of the flames shows", device.name, car, view, speed, seen / all * 100))
				end
			end
		end
	end
end

local PARTS = { letters = letters, places = places, sizes = sizes, fingers = fingers, clips = clips, flames = flames }
for _, name in { "letters", "places", "sizes", "fingers", "clips", "flames" } do if not ONLY or ONLY == name then PARTS[name]() end end
print(string.format("%d checks, %d problems", done, bad))
if bad > 0 then process.exit(1) end
