-- Tests of the driving screen, the clips and the shops, on made-up phones:   lune run check.luau <repo> [places|fingers|clips|guardar|sizes|letters|flames|numbers|shops|stores|plaza|billar|carril|arrancones] [1/4]
-- Runs the game's real scripts (see stage.luau). Prints every problem; the last line says how many. `places`, `fingers` and
-- `flames` are slow: "1/4" does only the first of four parts, so they can run side by side.
local process, fs, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local Stage = require("./stage")
local Gui = Stage.Gui
local Vector2, Vector3, CFrame, Color3, Enum = roblox.Vector2, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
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
		for _, tamano in { "chico", "normal", "grande" } do
			for _, lado in { "izquierda", "derecha" } do
				for _, ride in { "Raptor", "Moto", "Caballo" } do
				if d.mouse and (tamano ~= "normal" or lado ~= "izquierda") then continue end
				if not mine() then continue end
				where = d.name .. " " .. tamano .. " " .. lado .. " " .. ride
				local wide = d.W > d.H
				local s = Stage.new(ROOT, d)
				s.player:SetAttribute("Controles", string.format("tamano=%s;lado=%s", tamano, lado))
				s:hud("StreamHUDv2", "HUD menu", "mission hud")
				s:drive({ ride = ride, mods = ALL })
				Gui.run(1.2, 0.1)
				local c = s.controls
				local hud = s.playerGui.StreamHUD
				local panel = hud:GetChildren()[2]
				local things = { Dash = rectOf(s.dash.frame), Menu = rectOf(s.playerGui.HudMenu.MenuTienda), Live = rectOf(panel) }
				if not d.mouse then
					for name, b in c.buttons do
						local needed = name ~= "Trick" or ride ~= "Raptor"
						ok(b.button.Visible == needed, name .. (needed and " is not showing" or " shows on a car"))
						if needed then things[name] = rectOf(b.button) end
					end
					for name, b in c.small do things[name] = rectOf(b.button) end
					for _, m in c.mods do ok(m.button.Visible, m.attribute .. " is not showing") things[m.attribute] = rectOf(m.button) end
					things.Exit, things.Steer = rectOf(c.exitButton), rectOf(c.steerPad)
				end
				-- CLIP: big, next to the pedals, and then the panel does not have its own. (A small phone held upright has no room for it.
				-- On a PC there is no thumb to reach it: it is in the panel)
				local clip, round = s:clipButton()
				ok(round == (not d.mouse and (wide or d.H > 700)), "the big CLIP is " .. (round and "there" or "missing"))
				ok(hud:FindFirstChild("Clip", true).Visible == not round, "CLIP is there twice, or not at all")
				if round then
					local reach = rectOf(s.playerGui.StreamHUDClip.ClipGrande)
					things.Clip = rectOf(clip)
					ok(things.Clip.w >= 44 and things.Clip.w > 1.15 * things.Camera.w, string.format("CLIP is only %.0f, the camera %.0f", things.Clip.w, things.Camera.w))
					-- what a thumb can hit is bigger than what one sees, and takes nothing from the others
					ok(reach.x < things.Clip.x - 3 and reach.x + reach.w >= math.min(Gui.W, things.Clip.x + things.Clip.w + 12) and reach.y + reach.h > things.Clip.y + things.Clip.h + 3, "a thumb next to CLIP does not hit it")
					for name, r in things do if name ~= "Clip" then local x, y = overlap(reach, r) ok(x <= 0 or y <= 0, string.format("a thumb on %s hits CLIP (%.0f x %.0f)", name, x, y)) end end
					ok(Gui.buttonAt(s.playerGui, things.Clip.x + things.Clip.w / 2, things.Clip.y + things.Clip.h / 2) == s.playerGui.StreamHUDClip.ClipGrande, "something is in front of CLIP")
				end
				for _, n in { "Clip", "Clips", "Auto", "Chat", "Mini" } do -- the buttons of the panel stay in it
					local b = hud:FindFirstChild(n, true)
					local q = rectOf(b.Look)
					if b.Visible then ok(q.w >= 22 and q.x >= things.Live.x and q.x + q.w <= things.Live.x + things.Live.w, n .. " is not in the panel") end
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
					ok(chat.h > (d.H > 500 and 0.7 or 0.73) * most, string.format("the chat has only %.0f of the %.0f under the panel", chat.h, most))
				end
				if not d.mouse then
					-- messages stay off the chat, the gauges and the buttons
					local talk = s.screen:GetAttribute("Talk")
					local t = { x = talk.X - talk.Y / 2, y = talk.Z - 40, w = talk.Y, h = 40 }
					ok(talk.Y >= 140, "messages have only " .. talk.Y)
					for name, r in things do local x, y = overlap(t, r) ok(x <= 0 or y <= 0, "messages are on top of " .. name) end
					local x, y = overlap(t, chat) ok(x <= 0 or y <= 0, "messages are on top of the chat")
					for name, r in things do
						local least = (name == "Gas" or name == "Brake") and 48 or (name == "Nitro" and ride ~= "Raptor") and 24 or 34
						if name ~= "Steer" then ok(math.min(r.w, r.h) >= least, string.format("%s is only %.0f x %.0f", name, r.w, r.h)) end
					end
					-- the steering is small, its place for the thumb is not, and it stays off the edge where iPhones listen for swipes
					local thumb, steer = c.rects.Thumb, things.Steer
					ok(math.min(thumb.w, thumb.h) >= 48, string.format("the thumb has only %.0f x %.0f", thumb.w, thumb.h))
					ok(steer.x >= thumb.x and steer.x + steer.w <= thumb.x + thumb.w and near(steer.x + steer.w / 2, thumb.x + thumb.w / 2, 1), "the button is not in the middle of its place")
					ok(steer.h <= 0.4 * c.rects.unit + 1 and steer.h >= 24, string.format("the steering is %.0f high", steer.h))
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
					s:tapClip() Gui.run(2, 0.1) s:tapClip() Gui.run(1, 0.1)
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
						-- onto the phone: that window fits, all three pages of it, and everything on them
						s.player:SetAttribute("StreamClips", "nada")
						s:tapOn(offer:FindFirstChild("Guardar", true)) Gui.run(3, 0.1)
						local save = s.playerGui.StreamHUDGuardar.GuardarClip
						local function fits(page)
							local w = rectOf(save)
							ok(save.Visible and save[page].Visible, "the window " .. page .. " does not open")
							ok(w.x >= 0 and w.y >= 0 and w.x + w.w <= Gui.W and w.y + w.h <= Gui.H - (wide and 18 or 0), string.format("the window %s leaves the screen (%.0f %.0f %.0f %.0f)", page, w.x, w.y, w.w, w.h))
							for _, o in save[page]:GetDescendants() do
								if o:IsA("TextButton") and o.Visible then
									local q = rectOf(o)
									ok(q.w >= 44 and q.h >= 28 and q.x >= w.x and q.x + q.w <= w.x + w.w and q.y + q.h <= w.y + w.h, string.format("%s of the window %s is %.0f x %.0f", o.Name, page, q.w, q.h))
									ok(Gui.buttonAt(s.playerGui, q.x + q.w / 2, q.y + q.h / 2) == o, "something is in front of " .. o.Name)
								elseif o:IsA("TextLabel") and o.Text ~= "" and Gui.shown(o) then
									ok(o.TextSize * Gui.rect(o).s >= 8.5, string.format("%s of the window %s has letters of %.1f", o.Name, page, o.TextSize * Gui.rect(o).s))
									ok(Gui.fits(o), string.format("%s of the window %s does not fit", o.Name, page))
								end
							end
						end
						fits("Telefono") s:tapOn(save.Telefono.No) fits("Roblox") s:tapOn(save.Roblox.Volver) s:tapOn(save.Telefono.Si) fits("Permiso") s:tapOn(save.Cerrar) ok(not save.Visible, "the X of the window does not close it")
					end
					-- and the windows fit
					s.options:toggle()
					local o = rectOf(s.options.frame)
					ok(o.x >= 0 and o.y >= 0 and o.x + o.w <= Gui.W and o.y + o.h <= Gui.H, string.format("the window CONTROLES leaves the screen (%.0f %.0f %.0f %.0f)", o.x, o.y, o.w, o.h))
					local clips = s.playerGui.StreamHUDClips.MisClips
					clips.Size = roblox.UDim2.fromOffset(410, 74 + 5 * 54)
					o = rectOf(clips)
					ok(o.x >= 0 and o.y >= 0 and o.x + o.w <= Gui.W and o.y + o.h <= Gui.H, string.format("the window MIS CLIPS leaves the screen (%.0f %.0f %.0f %.0f)", o.x, o.y, o.w, o.h))
					-- AUTO-GUARDAR stands between the title and the X
					local lamp, shut = rectOf(clips.AutoGuardar), rectOf(clips.Cerrar)
					ok(lamp.x > o.x + 0.3 * o.w and lamp.x + lamp.w <= shut.x + 0.5 and lamp.y >= o.y and lamp.h >= 34 and lamp.w >= 120, string.format("AUTO-GUARDAR in MIS CLIPS: %.0f x %.0f at %.0f, the X is at %.0f", lamp.w, lamp.h, lamp.x - o.x, shut.x - o.x))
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
				local hands = {} -- how much room the thumb has to steer with the normal size
				for _, tamano in { "normal", "chico", "grande" } do for _, lado in { "izquierda", "derecha" } do for kind = 1, 4 do
					local all, trick = kind % 2 == 1, kind > 2
					local at = string.format("%.0f x %.0f, %d at the sides, %s %s, %s", w, h, side, tamano, lado, (trick and "motorcycle, " or "") .. (all and "with everything" or "no extras"))
					done += 1
					local good, r = pcall(Ui.plan, W, H, true, { tamano = tamano, lado = lado }, chat, { nitro = all, mods = all, trick = trick })
					if not good then note("error: " .. tostring(r), at) continue end
					local things = { Steer = r.Steer, Gas = r.Gas, Brake = r.Brake, Hand = r.Hand, Camera = r.Camera, Reset = r.Reset, Options = r.Options, Exit = r.Exit, Dash = r.Dash, Clip = r.Clip, Menu = { x = W - 136, y = 8, w = 124, h = 42 } }
					-- CLIP stands out (bigger than the small buttons), and with the pedals on the right it is one push of the thumb up from the gas
					if not r.Clip then if W > H or h > 700 then note("CLIP is missing", at) end
					elseif r.Clip.w < 44 or r.Clip.w < 1.15 * r.Camera.w then note("CLIP is tiny", at .. string.format(": %d, a small button %d", r.Clip.w, r.Camera.w)) end
					if W > H and lado == "izquierda" and r.Gas.y - r.Clip.y - r.Clip.h > 1.1 * r.unit then note("CLIP is far from the gas", at) end
					if all then things.Nitro, things.Mod1, things.Mod2, things.Mod3 = r.Nitro, r.Mod1, r.Mod2, r.Mod3 end
					if trick then
						things.Trick = r.Trick
						if r.Trick.h < 26 or r.Trick.w < 44 then note("the button for tricks is tiny", at) end
						if all and r.Nitro.h < 18 then note("NITRO of the motorcycle is tiny", at .. string.format(": %d x %d", r.Nitro.w, r.Nitro.h)) end
					end
					things.Chat = { x = 10, y = under, w = chat - 10, h = r.left - 5 - under }
					things.Messages = { x = r.talk.X - r.talk.Y / 2, y = r.talk.Z - 40, w = r.talk.Y, h = 40 }
					if w > h then things.Sky = { x = sky.x - sky.w / 2, y = sky.y + 2, w = sky.w, h = 44 } end
					hands[kind .. lado] = hands[kind .. lado] or r.Thumb.w
					if r.Thumb.w < hands[kind .. lado] or r.Steer.h < 24 then note("the steering shrinks", at) end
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
				end end end
			end
		end
	end
	for what, f in found do ok(false, string.format("%s, %d times, e.g. %s", what, f.n, f.at)) end
end

---------------------------------------------------------------------
-- numbers: the speed, the gear and what NITRO says change all the time. On a phone a label is empty for a moment after its
-- text changes (see Ui.steady): the one that shows must have been written a while ago, there is always one, and it is right
---------------------------------------------------------------------
local function numbers()
	for _, name in { "iphone16pro", "ipad", "pc" } do
		where = "numbers " .. name
		local s = Stage.new(ROOT, Stage.device(name))
		s:hud("StreamHUDv2", "HUD menu", "mission hud")
		s:drive({ mods = ALL })
		Gui.run(1)
		local d, sim = s.dash, s.car.sim
		local bottle = s.controls.buttons.Nitro.look -- (no buttons on a computer)
		local things = {
			speed = { parent = d.frame, name = "Speed", say = function() return tostring(math.floor(math.abs(sim.forward) * 0.621 + 0.5)) end },
			gear = { parent = d.gearBox, name = "Number", say = function() return sim.forward < 0.6 and "N" or tostring(sim.gear) end },
			nitro = bottle and { parent = bottle.label.Parent, name = bottle.label.Name },
		}
		s.player:SetAttribute("Origin", "McAllen")
		local wrong, changes = {}, {}
		local function bad(what) wrong[what] = (wrong[what] or 0) + 1 end
		local function look(settled)
			for what, t in things do
				local seen
				for _, l in t.parent:GetChildren() do
					if l:IsA("TextLabel") and string.sub(l.Name, 1, #t.name) == t.name and l.TextTransparency < 0.9 and l.Visible then
						if seen then bad(what .. ": two at once") end
						seen = l
					end
				end
				if not seen then bad(what .. ": nothing shows") continue end
				if Gui.clock - Gui.written(seen) < 0.06 then bad(what .. ": its letters had no time to be drawn") end
				if seen.Text ~= t.last then t.last, changes[what] = seen.Text, (changes[what] or 0) + 1 end
				if t.say then
					t.was = t.was or {}
					table.insert(t.was, t.say())
					if #t.was > 13 then table.remove(t.was, 1) end
					if not table.find(t.was, seen.Text) then bad(what .. ": it is more than 0.2 s behind") end
					if settled and seen.Text ~= t.say() then bad(what .. ": it says " .. seen.Text .. ", not " .. t.say()) end
				end
			end
		end
		sim.forward, sim.gear = 0, 1
		Gui.run(1)
		local thumb
		for frame = 1, 1200 do -- 20 seconds: up to 200 and down again, with NITRO on the way
			local t = frame / 60
			sim.forward = 100 - 100 * math.cos(t * math.pi / 5)
			sim.gear = 1 + math.floor(sim.forward / 34)
			if bottle and frame % 600 == 50 then
				local q = s.controls.rects.Nitro
				thumb = s:finger(q.x + q.w / 2, q.y + q.h / 2)
			elseif thumb and frame % 600 == 250 then thumb = s:lift(thumb) end
			Gui.run(1 / 60)
			look()
		end
		sim.forward, sim.gear = 88, 3
		Gui.run(0.3)
		for _ = 1, 30 do Gui.run(1 / 60) look(true) end
		for what, n in wrong do ok(false, what .. ", " .. n .. " times") end
		ok((changes.speed or 0) > 150 and (changes.gear or 0) >= 18 and (not bottle or (changes.nitro or 0) > 20), string.format("they do not change: speed %d, gear %d, nitro %d", changes.speed or 0, changes.gear or 0, changes.nitro or 0))
		scriptErrors()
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

		-- CLIP while one drives: a thumb on it records and drives nothing, and the other thumbs keep steering and holding the gas
		local clip, round = s:clipButton()
		if ok(round, "CLIP is not next to the gas") then
			local q = rectOf(clip)
			local yaw = s.look.yaw
			t = s:finger(q.x + q.w / 2, q.y + q.h / 2) i = input()
			s:move(t, q.x + q.w / 2 - 40, q.y + 30) Gui.run(0.1) s:move(t, q.x + q.w / 2, q.y + q.h / 2) i = input()
			ok(i.gas == 0 and i.steer == 0 and i.hand == 0 and i.brake == 0 and not i.nitro and s.look.yaw == yaw, "a finger on CLIP drives the car or looks around") s:lift(t) Gui.run(0.1)
			ok(s.capture ~= nil, "CLIP does not record")
			a, b = s:finger(at(0.9), cy), s:finger(mid("Gas")) i = input()
			t = s:finger(q.x + q.w / 2, q.y + q.h / 2) i = input() ok(i.gas == 1 and i.steer == 1, "a tap on CLIP lets go of the gas or the steering")
			s:lift(t) i = input() ok(i.gas == 1 and i.steer == 1 and s.capture == nil, "the second tap does not end the clip, or the car stops") s:lift(a) s:lift(b) Gui.run(1)
			-- from the gas up to it and back: it records nothing by accident, and the power stays on
			local n = #s.prompts
			t = s:finger(mid("Gas")) i = input() s:move(t, q.x + q.w / 2, q.y + q.h / 2) i = input() s:move(t, mid("Gas")) i = input() ok(i.gas == 1 and s.capture == nil and #s.prompts == n, "a thumb that slides over CLIP presses it") s:lift(t) i = input()
			if s.playerGui.StreamHUD:FindFirstChild("ClipListo", true).Visible then s:tapOn(s.playerGui.StreamHUD:FindFirstChild("ClipListo", true):FindFirstChild("Cerrar", true)) end
		end

		-- small buttons
		s.did = {}
		s:tapOn(c.small.Camera.button) ok(s.did[1] == "camera", "the camera button")
		s:tapOn(c.small.Reset.button) ok(s.did[2] == "rescue volver", "the button back to the road")
		i = input() ok(i.gas == 0 and i.steer == 0, "small buttons drive the car")
		s.sent = {}
		for k, m in { "corneta", "estrobos", "bocinas" } do s:tapOn(c.mods[k].button) ok(s.sent[k] and s.sent[k][1] == m, "the button " .. m) end

		-- a menu on top of the pedals keeps its own fingers
		s:tapOn(s.playerGui.HudMenu.MenuTienda)
		if round then -- (the list of the menu is in front of CLIP)
			local q = rectOf(clip)
			for _, o in s.playerGui.HudMenu.Menu:GetChildren() do
				if o:IsA("GuiButton") then local r = rectOf(o) local x, y = overlap(q, r) if x > 8 and y > 8 then ok(Gui.buttonAt(s.playerGui, math.max(q.x, r.x) + x / 2, math.max(q.y, r.y) + y / 2) == o, "CLIP is in front of " .. o.Name .. " of the menu") end end
			end
		end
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
		-- whatever is tapped in there, the steering stays: drawn, at least as big as for a new player, and a thumb turns it all the
		-- way (an option took the button away until version 185, and Eze could not drive any more)
		local function steers(after)
			i = input() -- (the screen is laid out again)
			local p, o = r("Thumb"), r("Steer")
			ok(o.h >= strip.h and p.w >= w.w and c.steerPad.Visible and c.slider.knob.Parent == c.steerPad, "the steering button shrinks or is gone after " .. after)
			local open = win.Visible
			win.Visible = false
			for _, x in { -0.8, 0.8 } do
				local thumb = s:finger(p.x + p.w / 2 + x * p.w / 2, o.y + o.h / 2) i = input()
				ok(i.steer * x > 0.6, string.format("the thumb does not steer after %s: %.2f", after, i.steer)) s:lift(thumb) i = input()
			end
			ok(i.steer == 0, "it steers by itself after " .. after)
			win.Visible = open
		end
		local rows = 0
		for key, set in s.options.buttons do
			for value, b in set do s:tapOn(b.button) ok(s.options.choice[key] == value, key .. " does not become " .. value) steers(key .. "=" .. value) rows += 1 end
		end
		ok(rows == 10, "the window has " .. rows .. " buttons")
		s:tapOn(win.Normal) steers("RESTABLECER")
		s:tapOn(s.options.buttons.sensibilidad.rapida.button)
		local last = s.sent[#s.sent]
		ok(last and last[1] == "controles" and last[2] == "sensibilidad=rapida;tamano=normal;lado=izquierda;vibracion=si", "what goes to the server: " .. tostring(last and last[2]))
		ok(last and #last[2] <= 120 and string.match(last[2], "^[%w=;]+$") ~= nil, "the server would refuse it")
		s:tapOn(s.options.buttons.lado.derecha.button) ok(r("Gas").x < Gui.W / 2 and r("Steer").x > Gui.W / 2, "DERECHA does not move the steering to the right")
		local big = r("Gas").h
		s:tapOn(s.options.buttons.tamano.chico.button) ok(r("Gas").h < big, "CHICO is not smaller")
		s:tapOn(s.options.buttons.vibracion.no.button) ok(s.haptics.on == false, "vibration is still on")
		s:tapOn(win.Normal) ok(r("Steer").h > 20 and r("Gas").x > Gui.W / 2 and near(r("Gas").h, big, 0.1) and s.haptics.on, "RESTABLECER")
		ok(s.sent[#s.sent][2] == "sensibilidad=normal;tamano=normal;lado=izquierda;vibracion=si", "RESTABLECER is not saved")
		s:tapOn(win.Cerrar) ok(not win.Visible, "the X does not close the window")
		s:tapOn(c.small.Options.button) s:tapOn(win.Listo) ok(not win.Visible, "LISTO does not close the window")

		-- what the server had kept
		local count = #s.sent
		s.player:SetAttribute("Controles", "direccion=flechas;lado=derecha;tamano=grande;nada=1;sensibilidad=loca")
		steers("the arrows of version 180")
		ok(s.options.choice.lado == "derecha" and s.options.choice.sensibilidad == "normal", "what the server kept does not come back")
		ok(#s.sent == count, "loading sends it back to the server")
		q = r("Steer")
		t = s:finger(q.x + 5, q.y + q.h / 2) i = input() ok(i.steer < -0.95, "left arrow: " .. i.steer) s:move(t, q.x + q.w - 5, q.y + q.h / 2) i = input() ok(i.steer > 0.95, "sliding to the right arrow: " .. i.steer) s:lift(t) i = input()
		t = s:finger(Gui.W - 3, q.y + q.h / 2) i = input() ok(i.steer == 1, "at the right edge of the glass: " .. i.steer) s:lift(t) i = input()
		t = s:finger(mid("Gas")) i = input() ok(i.gas == 1, "the gas on the other side") s:lift(t)

		-- what older versions kept: tilting the phone (Eze had it saved, with CHICO) and the wheel. Everybody gets the button
		s.player:SetAttribute("Controles", "direccion=inclinar;sensibilidad=normal;tamano=chico;lado=izquierda;vibracion=si")
		ok(s.options.choice.tamano == "chico" and r("Gas").h < big, "CHICO is forgotten") steers("INCLINAR from version 185")
		ok(near(r("Steer").h, strip.h, 0.1) and near(r("Thumb").w, w.w, 0.1), "CHICO makes the steering smaller")
		s.player:SetAttribute("Controles", "direccion=volante") steers("the wheel of version 180")

		-- the same button on every vehicle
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

		-- the horse: its own words, and the button above ARRE jumps (at full gas), or stands it up while it stands still (no gas)
		local function says(name) return c.buttons[name].look.label.Text end
		s:getOff() s:getOn("Caballo", { NitroPower = 1.32, NitroTime = 3 }) i = input()
		ok(says("Gas") == "ARRE" and says("Brake") == "FRENO" and says("Hand") == "RAYAR" and says("Nitro") == "ESPUELAS", string.format("the horse's buttons say %s, %s, %s, %s", says("Gas"), says("Brake"), says("Hand"), says("Nitro")))
		ok(says("Trick") == "CABALLITO", "standing still the button says " .. says("Trick"))
		t = s:finger(mid("Trick")) i = input() ok(i.trick == true and i.gas == 0, "CABALLITO on the horse gives gas: " .. i.gas)
		ok(s.posed and s.posed.rear == true and s.posed.ridden == true, "the horse does not stand up")
		ok(s.player:GetAttribute("DeManos") == 1, "the chat is not told that it stood up")
		i = input() ok(s.player:GetAttribute("DeManos") == 1, "standing up once is told several times")
		s:lift(t) input()
		s.car.sim.forward = 3.6 input() ok(says("Trick") == "CABALLITO", "at a slow walk the button already says " .. says("Trick")) -- (from 3 to 4.5 it stays what it was)
		s.car.sim.forward = 30 i = input() ok(says("Trick") == "SALTAR", "at a trot the button says " .. says("Trick"))
		t = s:finger(mid("Trick")) i = input() ok(i.trick == true and i.gas == 1, "SALTAR") ok(s.player:GetAttribute("DeManos") == 1, "a jump counts as standing up") s:lift(t)
		t = s:finger(mid("Nitro")) i = input() ok(i.gas == 1 and says("Nitro") == "¡CÓRRELE!", "ESPUELAS: " .. says("Nitro")) s:lift(t) input()
		ok(s.dash.gait.Visible and s.dash.gait.Text ~= "" and s.dash.shoe.Visible and not s.dash.gear.Visible and not s.dash.tell.ABS.Visible, "the gauges of the horse")
		s.car.sim.forward = 0
		s:getOff() s:getOn("Raptor") i = input()
		ok(says("Gas") == "ACELERAR" or says("Gas") == "ACELERADOR", "after the horse the car's pedal says " .. says("Gas"))
		ok(not s.dash.gait.Visible and not s.dash.shoe.Visible and s.dash.gear.Visible and s.dash.tell.ABS.Visible, "after the horse the gauges of a car")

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
	s:getOff() s:getOn("Caballo")
	s.keys = { [Key.X] = true } i = input() ok(i.trick == true and i.gas == 0, "X on a horse that stands still")
	s.car.sim.forward = 25 i = input() ok(i.trick == true and i.gas == 1, "X on a horse that runs")
	s.keys = {} s:getOff() s:getOn("Moto")
	s.UIS.GamepadEnabled = true
	local LB = { KeyCode = Key.ButtonL1, Position = Vector3.zero, UserInputType = Enum.UserInputType.Gamepad1, UserInputState = Enum.UserInputState.Begin }
	s.UIS.InputBegan:Fire(LB, true) s.pad = { LB } Gui.run(0.05)
	ok(s.car.input.trick == true and not s.car.input.shiftDown and not s.car.input.manual, "LB on the motorcycle")
	s.pad = {} s:getOff() s:getOn("Raptor") s.car.sim.forward = 30 Gui.run(0.05) s.UIS.InputBegan:Fire(LB, true) Gui.run(0.02)
	ok(s.car.input.manual and not s.car.input.trick, "LB does not shift in a car")
	scriptErrors()
end

---------------------------------------------------------------------
-- the chat knows what you ride: ten minutes of it on each thing
---------------------------------------------------------------------
local function chat()
	local source = fs.readFile(ROOT .. "/src/place/StarterPlayer/StarterPlayerScripts/StreamHUDv2.client.luau")
	-- (viewers type sloppily, see `messy` there: only the plain letters count, and no laughing)
	local function plain(t) return (string.gsub(string.gsub(string.gsub(string.lower(t), "<[^>]+>", ""), "[^%a]", ""), "jaja[ja]*", "")) end
	local LINES = {}
	for _, kind in { "caballo", "galope", "moto", "troca", "tutroca", "rapido", "carril", "carrilcajon", "rumor", "rumorpista", "arrancones", "arranquelinea",
		"plaza", "kiosko", "iglesia", "cooperacha", "podio", "mercadito", "malecon", "moneda", "vela", "sinmotor" } do
		LINES[kind] = {}
		for text in string.gmatch(string.match(source, "\n\t" .. kind .. " = (%b{})"), '"([^"]+)"') do
			local best = ""
			for _, piece in string.split(text, "{me}") do if #plain(piece) > #best then best = plain(piece) end end
			if #best > 7 and best ~= "arrancones" then table.insert(LINES[kind], best) end -- (a short one like "speed" is also in somebody's name)
		end
		ok(#LINES[kind] > 1, "no lines of " .. kind)
	end
	-- (what is said at both race tracks says nothing about where one is)
	local both = {}
	for _, line in LINES.carril do if table.find(LINES.arrancones, line) then table.insert(both, line) end end
	for _, line in both do for _, kind in { "carril", "arrancones" } do table.remove(LINES[kind], table.find(LINES[kind], line)) end end
	local WANT = { -- what the chat has to talk about and what never
		{ "Caballo", { VehicleKey = "Caballo" }, 44, { "caballo", "galope", "rumor" }, { "moto", "troca", "tutroca", "rapido", "rumorpista" } },
		{ "Caballo que ya corrió", { VehicleKey = "Caballo" }, 44, { "caballo", "galope" }, { "moto", "troca", "tutroca", "rapido", "rumor" }, nil, 14.2 },
		{ "Motoneta", {}, 47, { "moto", "rapido", "rumorpista" }, { "caballo", "galope", "troca", "tutroca", "rumor", "arrancones" } },
		{ "Raptor", { VehicleKey = "Raptor" }, 50, { "troca", "tutroca", "rapido", "rumorpista" }, { "caballo", "galope", "moto", "rumor", "arrancones" } },
		{ "Raptor que ya corrió", { VehicleKey = "Raptor" }, 50, { "troca", "tutroca", "rapido" }, { "caballo", "galope", "moto", "rumor", "rumorpista" }, nil, nil, 9.8 },
		{ "Renta", { RentalKind = "Razer" }, 50, { "troca", "tutroca", "rapido" }, { "caballo", "galope", "moto", "rumor" } },
		{ "silla", nil, 0, {}, { "caballo", "galope", "moto", "troca", "tutroca", "rapido", "rumor" } },
		{ "a pie", false, 0, {}, { "caballo", "galope", "moto", "troca", "tutroca", "rapido", "carril", "carrilcajon", "rumor", "rumorpista", "arrancones" } },
		{ "en los arrancones", false, 0, { "arrancones" }, { "moto", "troca", "tutroca", "rapido", "carril", "rumor", "rumorpista", "arranquelinea" }, Vector3.new(700, 3, 520) },
		{ "en los pits", false, 0, { "arrancones" }, { "moto", "troca", "tutroca", "rapido", "carril", "rumor", "rumorpista", "arranquelinea" }, Vector3.new(380, 3, 550) },
		{ "en troca en los pits", { VehicleKey = "Raptor" }, 0, { "arrancones" }, { "moto", "caballo", "carril", "rumor", "rumorpista" }, Vector3.new(380, 3, 550) },
		{ "en el carril", false, 0, { "carril" }, { "moto", "troca", "tutroca", "rapido", "carrilcajon", "rumor" }, Vector3.new(850, 3, 663) },
		{ "en el corral", false, 0, { "carril" }, { "moto", "troca", "tutroca", "rapido", "carrilcajon", "rumor" }, Vector3.new(150, 3, 520) },
		{ "a caballo en el corral", { VehicleKey = "Caballo" }, 0, { "carril" }, { "moto", "troca", "tutroca", "rapido", "rumor" }, Vector3.new(150, 3, 520) },
		-- the plaza of Los Mochis: its own words, also while one stays there
		{ "en la plaza", false, 0, { "plaza" }, { "moto", "troca", "carril", "arrancones", "kiosko", "iglesia", "cooperacha", "podio", "mercadito", "malecon", "moneda", "vela", "sinmotor" }, Vector3.new(625, 3, 75) },
		{ "a caballo en la plaza", { VehicleKey = "Caballo" }, 0, { "plaza" }, { "moto", "troca", "iglesia", "sinmotor" }, Vector3.new(700, 3, 120) },
		{ "junto al kiosko", false, 0, { "kiosko" }, { "plaza", "iglesia", "moneda", "vela", "sinmotor" }, Vector3.new(670, 3, 140) },
		{ "en la iglesia", false, 0, { "iglesia" }, { "plaza", "kiosko", "moneda", "vela", "sinmotor" }, Vector3.new(670, 6, 310) },
		{ "con los donadores", false, 0, { "cooperacha" }, { "plaza", "iglesia", "podio" }, Vector3.new(596, 3, 99) },
		{ "en el podio", false, 0, { "podio" }, { "plaza", "iglesia", "cooperacha" }, Vector3.new(752, 3, 99) },
		{ "en el mercadito", false, 0, { "mercadito" }, { "plaza", "iglesia", "kiosko" }, Vector3.new(590, 3, 280) },
		{ "en el malecón", false, 0, { "malecon" }, { "plaza", "iglesia", "kiosko" }, Vector3.new(840, 3, 250) },
	}
	for _, w in WANT do
		if not mine() then continue end
		where = "chat " .. w[1]
		local s = Stage.new(ROOT, Stage.device("iphone16pro"))
		s:hud("StreamHUDv2")
		s:drive({ ride = false })
		s.player:SetAttribute("CarrilMejor", w[7])
		s.player:SetAttribute("ArranconesMejor", w[8])
		local root
		if w[6] then
			root = Gui.make("Part", "HumanoidRootPart")
			root.Position, root.AssemblyLinearVelocity, root.Parent = w[6], Vector3.zero, s.player.Character
		end
		Gui.run(1)
		if w[2] ~= false then
			local model, seat = Gui.make("Model", w[1]), Gui.make("Seat", "Seat")
			for k, v in w[2] or {} do model:SetAttribute(k, v) end
			if w[2] then model:SetAttribute("IsMoped", true) seat:SetAttribute("IsMoped", true) end
			seat.Position, seat.AssemblyLinearVelocity, seat.Parent = Vector3.zero, Vector3.new(0, 0, -w[3]), model
			s.humanoid.SeatPart = seat
		end
		local seen, count, wrong, n = {}, {}, {}, 0
		for second = 1, 600 do
			-- of a place the chat speaks when one arrives there: one goes away and comes back six times (what it says on the way, and what it
			-- thought of on the way and says a moment later, says nothing about the place)
			local at = root and second % 100
			if at == 90 then root.Position = Vector3.new(0, 3, 0) elseif at == 0 then root.Position = w[6] end
			local here, sure = not at or at < 90, not at or at > 6 and at < 90
			Gui.run(1)
			for _, o in chatOf(s.playerGui.StreamHUD):GetDescendants() do
				if o:IsA("TextLabel") and not seen[o] and o.Text ~= "" then
					seen[o] = true n += 1
					ok(not string.find(o.Text, "%l\195[\129-\156]"), "a big letter in a small word: " .. o.Text)
					local text = plain(o.Text)
					for kind, list in LINES do for _, line in list do if string.find(text, line, 1, true) then
						if here then count[kind] = (count[kind] or 0) + 1 end
						if sure then wrong[kind] = text end
						break
					end end end
				end
			end
		end
		if process.env.SAY then print(where, n, count) end
		ok(n > 150, "the chat is quiet: " .. n .. " messages")
		for _, kind in w[4] do ok((count[kind] or 0) > 0, "nobody says anything of " .. kind) end
		for _, kind in w[5] do ok(wrong[kind] == nil, "somebody talks of " .. kind .. ": " .. (wrong[kind] or "")) end
	end
	scriptErrors()
end

---------------------------------------------------------------------
-- guardar: after a clip the phone's window comes by itself, for whoever said yes once, and only when nothing else is going on
---------------------------------------------------------------------
-- a phone whose player chose `how` on an earlier visit ("nada" = was never asked, nil = the server has not said it yet)
local function phone(name, how, sure)
	local s = Stage.new(ROOT, Stage.device((string.gsub(name, " on foot", ""))))
	if how then s.player:SetAttribute("StreamClips", how) s.player:SetAttribute("StreamFotos", sure == true) end
	s:hud("StreamHUDv2")
	s:drive({ ride = string.find(name, " on foot") == nil and "Raptor" })
	s:moves(0) Gui.run(1)
	s.stream, s.win, s.list = s.playerGui.StreamHUD, s.playerGui.StreamHUDGuardar.GuardarClip, s.playerGui.StreamHUDClips.MisClips
	s.offer = s.stream:FindFirstChild("ClipListo", true)
	function s.get(n) return s.stream:FindFirstChild(n, true) end
	function s.clip() -- taps CLIP. On foot it is in the panel, and there only after the card of the clip before is gone
		for _ = 1, 100 do if Gui.shown((s:clipButton())) then break end Gui.run(0.2) end
		s:tapClip()
	end
	function s.record() -- a clip of two seconds; it is ready half a second before this is over
		if name == "pc" then
			for _ = 1, 2 do s.UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode.C, UserInputType = Enum.UserInputType.Keyboard }, false) Gui.run(_ == 1 and 2 or 0.8) end
		else s.clip() Gui.run(2) s:tapClip() Gui.run(0.8) end
	end
	function s.said(text) for _, l in chatOf(s.stream):GetChildren() do if l:IsA("TextLabel") and string.find(l.Text, text, 1, true) then return true end end return false end
	function s.told() -- what the server heard: the last one, and how many
		local last, n = "", 0
		for _, m in s.sent do if m[1] == "clips" then last, n = tostring(m[2]) .. " " .. tostring(m[3]), n + 1 end end
		return last, n
	end
	function s.last() return s.prompts[#s.prompts] or {} end
	return s
end
local function saves()
	for _, name in { "iphone16pro", "iphone16pro-portrait", "iphone-se", "iphone16pro on foot" } do
		if not mine() then continue end
		where = "guardar " .. name
		-- never asked: the first clip asks, as soon as one stands still
		local s = phone(name, "nada")
		local win, list = s.win, s.list
		s:moves(40) s.record() ok(s.offer.Visible and s.said("Quien entre con tu link"), "the clip is not there") Gui.run(20)
		ok(not win.Visible and #s.prompts == 0, "it asks while one drives")
		s:moves(0) Gui.run(0.6) ok(not win.Visible, "it asks at the first moment of standing still") Gui.run(0.7)
		ok(win.Visible and win.Permiso.Visible and not win.Telefono.Visible and not win.Roblox.Visible and #s.prompts == 0, "the first clip does not ask") ok(win.Titulo.Text == "TUS CLIPS EN TU TELÉFONO" and win.Permiso.Renglon.Texto.Text == "Guardar video", "what it says")
		ok(s.services.CollectionService:HasTag(win, "SobreManejo"), "fingers on it press the pedals") Gui.run(0.3) ok(s.stream:GetAttribute("Guardando") == true, "the card of a race does not wait")
		-- whoever drives off has no time for it: it goes, and comes back with the next clip
		s:moves(30) Gui.run(0.6) ok(win.Visible, "it runs away at once") Gui.run(1) ok(not win.Visible and select(2, s.told()) == 0, "it stays over the driving") Gui.run(0.3) ok(s.stream:GetAttribute("Guardando") == nil, "the card of a race waits for nothing")
		s:moves(0) Gui.run(20) ok(not win.Visible and #s.prompts == 0, "the same clip asks twice")
		s.record() Gui.run(0.8) ok(win.Visible and win.Permiso.Visible, "the second clip does not ask")
		-- yes: this clip right away. The question whether it got there comes once
		s:tapOn(win.Permiso.Solo) ok(#s.prompts == 1 and s.last().kind == "share" and s.last().content.object ~= nil and string.find(s.last().launch, "777") ~= nil, "SÍ does not open the phone's window")
		ok(win.Visible and win.Telefono.Visible and not win.Permiso.Visible, "the question whether it got there") ok(s.told() == "solo false" and s.said("al terminar cada clip se abre la ventana"), "the server hears " .. s.told())
		s.player:SetAttribute("StreamClips", "solo") ok(win.Visible and win.Telefono.Visible, "the server's answer closes it")
		s:tapOn(win.Telefono.Si) ok(not win.Visible and s.told() == "solo true", "after SÍ, YA QUEDÓ the server hears " .. s.told()) s.player:SetAttribute("StreamFotos", true)
		-- from then on: one tap, in the phone's window
		s:moves(40) s.record() ok(s.said("En cuanto estés parado se abre la ventana: toca «Guardar video»"), "nobody says what comes") Gui.run(12) ok(#s.prompts == 1, "the phone's window comes up while one drives")
		s:moves(0) Gui.run(1.3) ok(#s.prompts == 2 and s.last().kind == "share" and not win.Visible, "the phone's window does not come by itself") Gui.run(0.3) ok(s.stream:GetAttribute("Guardando") == true, "the card of a race does not wait for the phone's window")
		s.last().yes() Gui.run(0.3) s:tapOn(s.get("Clips")) ok(list.List.Clip1.Guardar.Text == "✓ GUARDADO", "a clip saved that way does not say so") s:tapOn(list.Cerrar)
		Gui.run(40) ok(#s.prompts == 2, "it comes up twice for the same clip")

		-- not now: a game, a mission, Roblox's menu, the garage, a window of the game, the photo finish, and most of all a race
		local function gui(n, k, v) local g = s.playerGui:FindFirstChild(n) if not g then g = Gui.make("ScreenGui", n) g.Parent = s.playerGui end if k == "Enabled" then g.Enabled = v else g:SetAttribute(k, v) end end
		gui("GarageShop", "Enabled", false)
		for what, set in {
			["a game"] = function(on) s.player:SetAttribute("Jugando", on and "billar" or nil) end,
			["a mission"] = function(on) s.player:SetAttribute("StreamEnMision", on or nil) end,
			["Roblox's menu"] = function(on) s.services.GuiService.MenuIsOpen = on end,
			["the garage"] = function(on) gui("GarageShop", "Enabled", on) end,
			["the list of clips"] = function(on) list.Visible = on end,
			["the start of a race"] = function(on) gui("ArranconesHUD", "Ocupado", on and "letras" or nil) end,
			["a race"] = function(on) gui("CarrilHUD", "Ocupado", on and "pulso" or nil) end,
			["the photo finish"] = function(on) gui("ArranconesHUD", "Foto", on or nil) end,
			["driving slowly"] = function(on) s:moves(on and 4 or 0) end,
			["a finger on the gas"] = string.find(name, "on foot") == nil and function(on)
				if on then local r = Gui.rect(s.controls.buttons.Gas.button) s.thumb = s:finger(r.x + r.w / 2, r.y + r.h / 2) else s:lift(s.thumb) end
			end or nil,
			["a starting gate"] = function(on) s.screen:SetAttribute("Manos", on and "otro" or nil) s.held = on end,
			["typing"] = function(on) s.UIS.GetFocusedTextBox = function() return on and true or nil end end,
			["the black curtain"] = function(on) gui("ArranconesHUD", "Ocupado", on and "letras" or nil) end,
		} do
			local n = #s.prompts
			s:moves(40) s.record() set(true) if what ~= "driving slowly" then s:moves(0) end Gui.run(6) ok(#s.prompts == n and not win.Visible, "it comes up over " .. what)
			set(false) Gui.run(1.4) ok(#s.prompts == n + 1, "after " .. what .. " it does not come") s.last().no() Gui.run(0.3) ok(s.get("Guardar").Look.Text == "GUARDAR", "closed is not saved")
		end
		-- the result of a race: one sees it first, but the window does not wait until the card is gone
		local n = #s.prompts
		s:moves(40) s.record() gui("ArranconesHUD", "Ocupado", "tarjeta") s:moves(0) Gui.run(2.2) ok(#s.prompts == n, "it covers the result of the race at once") Gui.run(0.7) ok(#s.prompts == n + 1, "over the result of a race it does not come") s.last().no() gui("ArranconesHUD", "Ocupado", nil)
		-- while the next one is being recorded nothing comes up, and then only the new one
		s:moves(40) s.record() Gui.run(1) s.clip() s:moves(0) Gui.run(6) ok(#s.prompts == n + 1 and s.capture ~= nil, "it is in the picture of the next clip") s:tapClip() Gui.run(1.9) ok(#s.prompts == n + 2, "after that clip") s.last().no() Gui.run(5) ok(#s.prompts == n + 2, "one window after the other")
		-- not for this one: its X; what one has shared or saved by hand; what is too old
		s.record() s:tapOn(s.get("Cerrar")) Gui.run(5) ok(#s.prompts == n + 2, "the X of the clip, and its window comes all the same")
		s.record() s:tapOn(s.get("Compartir")) s.last().yes() Gui.run(5) ok(#s.prompts == n + 3, "shared by hand, and it comes once more")
		s.record() s:tapOn(s.get("Guardar")) s.last().no() Gui.run(5) ok(#s.prompts == n + 4 and not win.Visible, "saved by hand, and it comes once more")
		s:moves(40) s.record() Gui.run(91) s:moves(0) Gui.run(5) ok(#s.prompts == n + 4, "it comes long after the clip")

		-- the switch in 🎬
		s:tapOn(s.get("Clips")) ok(Gui.shown(list.AutoGuardar) and string.find(list.Nota.Text, "se abre la ventana") ~= nil, "the switch") local lamp = list.AutoGuardar.Look.Lamp.BackgroundColor3
		s:tapOn(list.AutoGuardar) ok(s.told() == "yo true" and list.AutoGuardar.Look.Lamp.BackgroundColor3 ~= lamp and string.find(list.Nota.Text, "se abre la ventana") == nil and not win.Visible, "switched off the server hears " .. s.told()) s.player:SetAttribute("StreamClips", "yo")
		s:tapOn(list.Cerrar) s.record() Gui.run(5) ok(#s.prompts == n + 4 and not win.Visible, "switched off it still comes") s:tapOn(s.get("Guardar")) ok(#s.prompts == n + 5 and not win.Visible, "switched off GUARDAR opens the phone's window") s.last().yes() Gui.run(0.2)
		s:tapOn(s.get("Cerrar")) s:tapOn(s.get("Clips")) s:tapOn(list.AutoGuardar) ok(s.told() == "solo true" and list.AutoGuardar.Look.Lamp.BackgroundColor3 == lamp, "switched on again the server hears " .. s.told()) s.player:SetAttribute("StreamClips", "solo") s:tapOn(list.Cerrar)
		s.record() Gui.run(0.8) ok(#s.prompts == n + 6, "switched on again it does not come") s.last().no()

		-- Roblox refuses to open it: nothing of ours comes up by itself, one line in the chat says where the clip is. After two times in a
		-- row it is not tried any more, and the lamp of the switch says so. GUARDAR finds the other way
		local Capture, note = s.services.CaptureService, s.playerGui.StreamHUDGuardar
		local real, calls = Capture.PromptShareCapture, 0
		ok(string.find(note:GetAttribute("Nota"), "^sola no %d") ~= nil, "what became of the last window: " .. tostring(note:GetAttribute("Nota")))
		Capture.PromptShareCapture = function() calls += 1 error("not allowed") end
		for i = 1, 3 do s.record() Gui.run(3) ok(calls == math.min(i, 2) and #s.prompts == n + 6 and not win.Visible, "refused " .. calls .. " times") end
		ok(list.AutoGuardar.Look.Lamp.BackgroundColor3 ~= lamp and string.find(note:GetAttribute("Nota"), "^sola error") ~= nil, "refused, and the lamp is still on: " .. tostring(note:GetAttribute("Nota")))
		s:tapOn(s.get("Guardar")) ok(calls == 3 and win.Roblox.Visible and s.last().kind == "save", "refused, and GUARDAR does not find the other way") s:tapOn(win.Roblox.Listo) Capture.PromptShareCapture = real
		ok(s.told() == "yo true", "this phone's window is of no use, and it still wants to come by itself: " .. s.told())
		-- once more on: then it is tried again
		s:tapOn(s.get("Cerrar")) s:tapOn(s.get("Clips")) s:tapOn(list.AutoGuardar) s:tapOn(list.Cerrar) ok(list.AutoGuardar.Look.Lamp.BackgroundColor3 == lamp and s.told() == "solo true", "the switch after that") n = #s.prompts s.record() Gui.run(1) ok(#s.prompts == n + 1, "switched on, and it is not tried again")
		scriptErrors()

		-- a "no" that no finger gave: maybe the window never opened. One line says where the clip is, once; nothing else changes
		s = phone(name, "solo", true) for i = 1, 2 do s.record() Gui.run(0.8) ok(#s.prompts == i, "by itself") s.last().no() Gui.run(0.3) ok(s.said("¿No se abrió la ventana de tu teléfono?"), "nobody says where the clip is") Gui.run(20) end
		local lines = 0 for _, l in chatOf(s.stream):GetChildren() do if l:IsA("TextLabel") and string.find(l.Text, "¿No se abrió", 1, true) then lines += 1 end end ok(lines == 1, lines .. " lines about it")
		s = phone(name, "solo", true) s.record() Gui.run(2.5) s.last().no() Gui.run(0.3) ok(#s.prompts == 1 and not s.said("¿No se abrió la ventana"), "closed by a finger, and it asks whether it opened")

		-- who chose on an earlier visit is not asked; and as long as the server has not said anything, nobody is
		for _, c in { { "solo", 1 }, { "yo", 0 }, { nil, 0 } } do
			s = phone(name, c[1], true) s.record() Gui.run(4) ok(#s.prompts == c[2] and not s.win.Visible, tostring(c[1]) .. " from an earlier visit: " .. #s.prompts .. " windows") ok(select(2, s.told()) == 0, "it tells the server what the server said")
		end
		-- no: the X and NO, YO DECIDO. Nobody is asked again, and the clip is still there
		for _, b in { "Cerrar", "Yo" } do
			s = phone(name, "nada") s.record() Gui.run(0.8) s:tapOn(b == "Yo" and s.win.Permiso.Yo or s.win.Cerrar) ok(not s.win.Visible and s.offer.Visible and #s.prompts == 0 and s.told() == "yo false", b .. " and the server hears " .. s.told())
			Gui.run(1) s.record() Gui.run(4) ok(not s.win.Visible and #s.prompts == 0, "after " .. b .. " it asks again")
		end
		-- the line that looks like the one in the phone's window means yes
		s = phone(name, "nada") s.record() Gui.run(0.8) s:tapOn(s.win.Permiso.Renglon) ok(#s.prompts == 1 and s.told() == "solo false", "a tap on the line")
		-- no answer: twice in one visit, not more. A race begins: the question is not in its clip
		s = phone(name, "nada") s.record() Gui.run(0.8) ok(s.win.Visible, "the question") s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "arrancon" }) Gui.run(0.3) ok(s.capture ~= nil and not s.win.Visible and select(2, s.told()) == 0, "the question is in the clip of the race")
		s.stream.Corta:Fire() Gui.run(2) ok(s.win.Visible and s.win.Permiso.Visible, "the clip of the race does not ask") s:moves(40) Gui.run(1.5) s:moves(0) s.record() Gui.run(4) ok(not s.win.Visible and #s.prompts == 0, "it asks a third time")
		-- GUARDAR by hand first: the phone's window, did it get there, and then the question for the next ones
		s = phone(name, "nada") s:moves(40) s.record() s:tapOn(s.get("Guardar")) ok(#s.prompts == 1 and s.win.Telefono.Visible, "GUARDAR while driving")
		s:tapOn(s.win.Telefono.Si) ok(s.win.Visible and s.win.Permiso.Visible and s.told() == "nada true" and s.get("Guardar").Look.Text == "✓ GUARDADO", "after the first one it does not ask for the next ones: " .. s.told())
		Gui.run(3) ok(s.win.Visible, "(one tapped it, so it does not go away by itself)") s:tapOn(s.win.Permiso.Solo) ok(not s.win.Visible and #s.prompts == 1 and s.told() == "solo true", "yes, and the same clip once more: " .. #s.prompts)
		scriptErrors()
	end
	if mine() then -- a computer has no photos: no question, no switch, nothing by itself, and its yes does not count for the phone
		for _, how in { "nada", "solo" } do
			where = "guardar pc " .. how
			local s = phone("pc", how) s.record() Gui.run(4) ok(#s.prompts == 0 and not s.win.Visible and s.said("Quien entre con tu link"), "something comes by itself") ok(not s.list.AutoGuardar.Visible, "the switch")
			s:tapOn(s.get("Guardar")) ok(#s.prompts == 1 and s.win.Telefono.Visible, "GUARDAR") s:tapOn(s.win.Telefono.Si) ok(not s.win.Visible and select(2, s.told()) == 0, "the server hears " .. s.told())
			scriptErrors()
		end
	end
end

---------------------------------------------------------------------
-- clips
---------------------------------------------------------------------
local function clips()
	-- what the window that saves says: a phone in English calls things differently, and a computer has no photos
	for _, q in PART == "1" and { { "iphone16pro", "en-us" }, { "pc", "es-mx" } } or {} do
		where = "saving on " .. q[1] .. " in " .. q[2]
		local s = Stage.new(ROOT, Stage.device(q[1]), { language = q[2] })
		s:hud("StreamHUDv2") s:drive() Gui.run(1)
		local hud, win = s.playerGui.StreamHUD, s.playerGui.StreamHUDGuardar.GuardarClip
		local function clip() if q[1] == "pc" then s.UIS.InputBegan:Fire({ KeyCode = Enum.KeyCode.C, UserInputType = Enum.UserInputType.Keyboard }, false) else s:tapClip() end end
		clip() Gui.run(2) clip() Gui.run(1)
		ok(s.playerGui.StreamHUDClips.MisClips.AutoGuardar.Visible == (q[1] ~= "pc"), "the switch AUTO-GUARDAR on " .. q[1])
		s:tapOn(hud:FindFirstChild("Guardar", true))
		ok(win.Visible and #s.prompts == 1 and s.prompts[1].kind == "share", "GUARDAR does not open the window")
		local words = {}
		for _, o in win:GetDescendants() do if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and Gui.shown(o) then table.insert(words, o.Text) end end
		s:tapOn(win.Telefono.No)
		for _, o in win:GetDescendants() do if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and Gui.shown(o) then table.insert(words, o.Text) end end
		local all = table.concat(words, " | ")
		if q[1] == "pc" then ok(string.find(all, "tel[eé]fono") == nil and string.find(all, "TELÉFONO") == nil and string.find(all, "fotos?") ~= nil and not win.Telefono.Renglon.Visible and string.find(all, "GUARDAR EN TU COMPU", 1, true) ~= nil, "on a computer it says: " .. all)
		else ok(string.find(all, "Save Video", 1, true) ~= nil and string.find(all, "«Captures»", 1, true) ~= nil and string.find(all, "Guardar video", 1, true) == nil, "in English it says: " .. all) end
		ok(win.Visible and s.capture == nil, "before the next clip") clip() Gui.run(0.5) ok(not win.Visible and s.capture ~= nil, "CLIP while the window is open: the window would be in the picture")
		scriptErrors()
	end
	-- driving with the big CLIP next to the gas (the phone held sideways, and upright), and with the one in the panel: a small phone
	-- held upright, and on foot
	for _, name in { "iphone16pro", "iphone16pro-portrait", "iphone-se-portrait", "iphone16pro on foot" } do
		if not mine() then continue end
		where = "clips " .. name
		local foot = string.find(name, " on foot") ~= nil
		name = string.gsub(name, " on foot", "")
		local s = Stage.new(ROOT, Stage.device(name))
		s:hud("StreamHUDv2")
		s:drive({ ride = not foot and "Raptor" })
		Gui.run(1)
		local hud = s.playerGui.StreamHUD
		local function get(n) return hud:FindFirstChild(n, true) end
		local card, list, panel = get("ClipListo"), s.playerGui.StreamHUDClips.MisClips, hud:GetChildren()[2]
		local function record(seconds) s:tapClip() Gui.run(seconds) s:tapClip() Gui.run(0.8) end
		local function said(text) for _, l in chatOf(hud):GetChildren() do if l:IsA("TextLabel") and string.find(l.Text, text, 1, true) then return true end end return false end
		-- what CLIP looks like: "listo", "caliente" (now!), "graba", "carrera", "hecho", and the seconds on it
		local _, big = s:clipButton()
		ok(big == (not foot and name ~= "iphone-se-portrait"), "the big CLIP is " .. (big and "there" or "missing"))
		local function state()
			local b, round = s:clipButton()
			if not round then return b.Look.Icon.Visible and "graba" or "listo" end
			local shown = {}
			for what, o in { listo = b.Listo, graba = b.Graba, carrera = b.Carrera, hecho = b.Hecho } do if o.Visible then table.insert(shown, what) end end
			ok(#shown == 1 and b.Texto.Visible == b.Listo.Visible, "CLIP shows " .. #shown .. " things at once")
			return shown[1] == "listo" and b.Texto.Text == "¡CLIP!" and "caliente" or shown[1]
		end
		local function seconds()
			local b, round = s:clipButton()
			if not round then return tonumber(string.match(b.Look.Text, "0:(%d+)")) end
			for _, l in b.Graba:GetChildren() do if l:IsA("TextLabel") and string.find(l.Name, "^Segundos") and l.TextTransparency < 0.9 then return tonumber(l.Text) end end
			return nil
		end
		local chat = rectOf(chatOf(hud))
		local function same() local q = rectOf(chatOf(hud)) return near(q.y, chat.y, 0.1) and near(q.h, chat.h, 0.1) and near(q.w, chat.w, 0.1) end
		ok(not card.Visible and not get("Clips").Visible, "the box or the list shows before any clip")
		for _, n in { "StreamHUDClips", "StreamHUDClip", "StreamHUDGuardar" } do ok(s.playerGui:FindFirstChild(n) ~= nil and string.find(n, "^StreamHUD") ~= nil, "the soccer game would hide " .. n .. " (see hideOthers in futbol controls)") end
		local wide = rectOf(get("Clip").Visible and get("Clip") or get("Auto")).w

		ok(state() == "listo", "at the start CLIP says " .. state())
		s:tapClip() Gui.run(5)
		ok(s.capture ~= nil and state() == "graba", "CLIP does not record")
		ok(seconds() ~= nil and seconds() >= 24 and seconds() <= 26, "no countdown: " .. tostring(seconds()))
		if big then -- the ring of dots runs out with the seconds
			local function dots() local n = 0 for _, o in s:clipButton().Graba:GetChildren() do if string.find(o.Name, "^Punto") and o.BackgroundTransparency < 0.5 then n += 1 end end return n end
			local before = dots() Gui.run(10) ok(before >= 12 and before <= 13 and dots() >= 7 and dots() <= 8, "the ring of dots: " .. before .. ", ten seconds later " .. dots())
		else Gui.run(10) end
		s:tapClip() Gui.run(0.32)
		ok(card.Visible and panel.Visible and not get("Usual").Visible, "the clip does not show in the panel") ok(state() == (big and "hecho" or "listo"), "after the clip CLIP says " .. state())
		ok(same(), "the clip takes room from the chat")
		ok(string.find(get("Title").Text, "0:15") ~= nil, "the length: " .. get("Title").Text)
		-- a second tap meant for CLIP does nothing
		s:tapOn(get("Compartir")) ok(#s.prompts == 0 and card.Visible, "a double tap on CLIP shares it") Gui.run(2.2) ok(state() == "listo", "two seconds after a clip CLIP says " .. state())

		-- the X brings the usual buttons back, the clip stays
		s:tapOn(get("Cerrar")) ok(not card.Visible and get("Usual").Visible, "the X does not close it") ok(get("Clips").Visible and get("Clips").Look.Text == "🎬 1", "closing loses the clip: " .. get("Clips").Look.Text)
		ok(rectOf(get("Clip").Visible and get("Clip") or get("Auto")).w < wide, "the panel's buttons do not make room for the list") ok(same(), "the chat changed")
		ok(#s.prompts == 0, "closing asks something")
		s:tapOn(get("Clips")) ok(list.Visible, "🎬 does not open the list")
		s:tapOn(list.List.Clip1.Compartir)
		local p = s.prompts[1]
		ok(p and p.kind == "share" and string.find(p.launch, "777") ~= nil and p.content.object ~= nil, "sharing from the list")
		Gui.run(1.5) p.yes() Gui.run(0.1)
		local note = false
		for _, o in list.List.Clip1:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, "compartido") then note = true end end
		ok(note, "a shared clip does not say so")

		-- GUARDAR does at the tap exactly what COMPARTIR does (that one put a clip into the photos of Eze's iPhone). Behind the phone's
		-- window, the first time, is the question whether it got there
		local win = s.playerGui.StreamHUDGuardar.GuardarClip
		local n = #s.prompts
		s:tapOn(list.List.Clip1.Guardar)
		local shared = p
		p = s.prompts[#s.prompts]
		ok(#s.prompts == n + 1 and p.kind == "share" and p.content.object == shared.content.object and p.launch == shared.launch, "GUARDAR does not open the phone's window at the tap, as COMPARTIR does")
		ok(win.Visible and win.Telefono.Visible and not win.Roblox.Visible and not win.Permiso.Visible and win.Telefono.Renglon.Texto.Text == "Guardar video", "it does not say what to tap on the phone")
		ok(win.Telefono.Si.Visible and win.Telefono.No.Visible and win.Telefono.Pregunta.Text == "¿Ya está en tus fotos?", "it does not ask whether the video got there")
		p.yes() Gui.run(1) ok(win.Visible and list.List.Clip1.Guardar.Text == "GUARDAR", "it believes Roblox and does not wait for the player")
		-- closed by mistake: the line opens it once more
		s:tapOn(win.Telefono.Renglon) ok(#s.prompts == n + 2 and s.prompts[#s.prompts].kind == "share", "the phone's window does not open once more")
		s:tapOn(win.Telefono.Si) Gui.run(0.1)
		ok(not win.Visible and list.List.Clip1.Guardar.Text == "✓ GUARDADO", "a saved clip does not say so") -- (nobody is asked about the next ones: the server has not said yet what this player chose)
		-- once more: it did not get there after all. The question comes back, and with it the other way
		s:tapOn(list.List.Clip1.Guardar) ok(win.Visible and win.Telefono.Visible and #s.prompts == n + 3 and s.prompts[#s.prompts].kind == "share", "saving it once more")
		s:tapOn(win.Telefono.No) p = s.prompts[#s.prompts]
		ok(win.Roblox.Visible and not win.Telefono.Visible and #s.prompts == n + 4 and p.kind == "save" and #p.list == 1 and p.list[1] ~= nil, "the other way does not open Roblox's gallery")
		ok(string.find(win.Roblox.Paso3.Text, "«Capturas»", 1, true) ~= nil and win.Roblox.Numero1.Texto.Text == "1", "the steps of the other way")
		p.done({ [p.list[1]] = true }) Gui.run(0.1) ok(win.Visible and win.Roblox.Numero1.Texto.Text == "✓", "the first step is not ticked off")
		s:tapOn(win.Roblox.Listo) ok(not win.Visible and list.List.Clip1.Guardar.Text == "✓ GUARDADO", "LISTO does not close it")
		s:tapOn(list.Cerrar) ok(not list.Visible, "the X of the list")

		-- it closes by itself, not while Roblox's own window is open
		record(3) ok(card.Visible, "the second clip") Gui.run(9) ok(card.Visible, "it closes too early") Gui.run(4) ok(not card.Visible, "it does not close by itself")
		ok(get("Clips").Look.Text == "🎬 2", "the clip is lost when the box closes by itself")
		record(3) s:tapOn(get("Compartir")) Gui.run(25) ok(card.Visible, "it closes while sharing")
		s.prompts[#s.prompts].no() Gui.run(6) ok(card.Visible, "it closes too early after not sharing") Gui.run(7) ok(not card.Visible, "it stays open after not sharing")
		-- the phone's window worked once: from then on nothing of ours in front of it, and no question. And whoever once went through
		-- Roblox's gallery does not end there again without asking for it
		record(3) n = #s.prompts
		s:tapOn(get("Guardar")) p = s.prompts[#s.prompts] ok(#s.prompts == n + 1 and p.kind == "share" and not win.Visible, "GUARDAR does not open just the phone's window")
		Gui.run(2) p.no() Gui.run(0.1) ok(get("Guardar").Look.Text == "GUARDAR" and card.Visible, "it says saved when the phone's window was closed")
		s:tapOn(get("Guardar")) ok(win.Visible and win.Telefono.Visible and #s.prompts == n + 2 and s.prompts[#s.prompts].kind == "share", "the same clip once more: no question, no other way")
		-- the other way, told no; and back
		s:tapOn(win.Telefono.No) p = s.prompts[#s.prompts] ok(win.Roblox.Visible and #s.prompts == n + 3 and p.kind == "save", "the other way")
		p.done({ [p.list[1]] = false }) Gui.run(20) ok(win.Visible and card.Visible and win.Roblox.Numero1.Texto.Text == "1", "it says saved when it is not, or the clip goes away while one reads") -- (Roblox was told no)
		s:tapOn(win.Roblox.Volver) ok(win.Telefono.Visible and not win.Roblox.Visible and #s.prompts == n + 4 and s.prompts[#s.prompts].kind == "share", "LA OTRA FORMA does not open the phone's window")
		s:tapOn(win.Telefono.Si) ok(not win.Visible and card.Visible and get("Guardar").Look.Text == "✓ GUARDADO", "after saving")
		s:tapOn(get("Compartir")) ok(s.prompts[#s.prompts].kind == "share" and not win.Visible, "sharing after saving") Gui.run(1) s.prompts[#s.prompts].yes() Gui.run(5) ok(not card.Visible, "it stays after sharing")
		-- a "no" that no finger gave (a phone may say it although its window is open): GUARDAR stays where it is, nobody hears that sharing is not allowed
		record(3) n = #s.prompts
		s:tapOn(get("Guardar")) s.prompts[#s.prompts].no() Gui.run(1) ok(#s.prompts == n + 1 and not win.Visible and card.Visible, "a quick no sends GUARDAR to Roblox's gallery")
		s:tapOn(get("Compartir")) s.prompts[#s.prompts].no() Gui.run(0.1) ok(#s.prompts == n + 2 and not said("Aquí Roblox no deja compartir"), "a quick no: it says that sharing is not allowed") s:tapOn(get("Cerrar"))
		record(3) s:tapOn(get("Guardar")) s:tapOn(get("Cerrar")) Gui.run(3) s.prompts[#s.prompts].yes() Gui.run(0.1) s:tapOn(get("Clips")) ok(list.List.Clip1.Guardar.Text == "✓ GUARDADO", "it does not say saved") s:tapOn(list.Cerrar)
		-- no answer at all: the buttons still work, and the X
		record(3) s:tapOn(get("Guardar")) n = #s.prompts Gui.run(3) s:tapOn(get("Compartir")) ok(#s.prompts == n + 1, "without an answer from Roblox the buttons are dead")
		s:tapOn(get("Cerrar")) ok(not card.Visible, "the X while Roblox does not answer")
		-- only the last ones are kept
		record(2) Gui.run(14) record(2) Gui.run(14) ok(get("Clips").Look.Text == "🎬 5", "how many are kept: " .. get("Clips").Look.Text)
		s:tapOn(get("Clips")) ok(#list.List:GetChildren() == 5, "the list has " .. #list.List:GetChildren()) s:tapOn(list.Cerrar)

		-- Roblox refuses to open the phone's window (an error): the clip stays, and only then GUARDAR goes the other way by itself
		local Capture = s.services.CaptureService
		local realShare, realSave, realStop = Capture.PromptShareCapture, Capture.PromptSaveCapturesToGallery, Capture.StopVideoCapture
		Gui.run(30)
		Capture.PromptShareCapture = function() error("sharing is not allowed") end
		record(2) s:tapOn(get("Compartir")) Gui.run(0.3)
		ok(card.Visible and get("Clips").Look.Text == "🎬 5", "a clip that may not be shared is thrown away") ok(said("Aquí Roblox no deja compartir"), "nobody says that sharing is not allowed")
		n = #s.prompts
		s:tapOn(get("Guardar")) Gui.run(0.3) ok(#s.prompts == n + 1 and s.prompts[#s.prompts].kind == "save" and win.Roblox.Visible, "GUARDAR does not find the other way by itself")
		s:tapOn(win.Roblox.Volver) Gui.run(0.3) ok(win.Roblox.Visible and #s.prompts == n + 2 and s.prompts[#s.prompts].kind == "save", "from the phone's window that does not open to the steps")
		s:tapOn(win.Roblox.Listo) ok(get("Guardar").Look.Text == "✓ GUARDADO", "LISTO after the steps") s:tapOn(get("Cerrar"))
		-- a clip that Roblox has thrown away: neither way knows it
		record(2)
		Capture.PromptSaveCapturesToGallery = function() error("capture not found") end
		s:tapOn(get("Guardar")) Gui.run(0.3) ok(not win.Visible and not card.Visible and get("Clips").Look.Text == "🎬 4" and said("Ese clip ya no está disponible"), "a clip that is gone stays in the list: " .. get("Clips").Look.Text)
		Capture.PromptShareCapture, Capture.PromptSaveCapturesToGallery = realShare, realSave
		-- the X of the window: what Roblox says afterwards changes nothing
		record(2) s:tapOn(get("Guardar")) Gui.run(1.2) s:tapOn(get("Guardar")) n = #s.prompts ok(win.Visible and win.Telefono.Visible, "the second time without the question") s:tapOn(win.Cerrar) ok(not win.Visible, "the X of the window")
		s.prompts[n].yes() Gui.run(3) ok(#s.prompts == n and not win.Visible and get("Guardar").Look.Text == "GUARDAR", "something happens after the X")
		Gui.run(13) ok(not card.Visible, "the box stays after the X of the window")

		-- Roblox never says that the recording is over (this happens): CLIP is not stuck. What comes late is kept, and stops nothing
		Capture.StopVideoCapture = function() end
		s:tapClip() Gui.run(3) local old = s.capture s.capture = nil
		s:tapClip() Gui.run(1) ok(state() == "graba", "it gives up at once") Gui.run(8) ok(state() == "listo" and said("Roblox no entregó ese clip"), "CLIP stays stuck: " .. state())
		Capture.StopVideoCapture = realStop
		s:tapClip() Gui.run(2) ok(s.capture ~= nil and state() == "graba", "after that it does not record any more")
		old.ready(Enum.VideoCaptureResult.Success, { TimeLength = 3 }) Gui.run(0.1) ok(state() == "graba" and s.capture ~= nil, "the late one stops the one that is running") ok(get("Clips").Look.Text == "🎬 5", "the late one is lost: " .. get("Clips").Look.Text)
		Gui.run(0.5) s:tapOn(get("Cerrar")) s:tapClip() Gui.run(0.8) ok(card.Visible and string.find(get("Title").Text, "0:0[234]") ~= nil, "the running one ends: " .. get("Title").Text) s:tapOn(get("Cerrar"))
		-- and with the time limit it never says so either
		s:tapClip() Gui.run(1) s.capture = nil Gui.run(39) ok(state() == "graba", "it gives up before Roblox is late") Gui.run(4) ok(state() == "listo", "CLIP stays stuck after the 30 seconds: " .. state())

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
		ok(state() == (big and "caliente" or "listo"), "AUTO is off and something happens: CLIP says " .. state())
		s:tapOn(get("Auto")) s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1) ok(s.capture ~= nil, "AUTO back on")
		-- the phone turned while recording: no clip
		s.capture.ready(Enum.VideoCaptureResult.ScreenSizeChanged, nil) s.capture = nil Gui.run(0.3)
		ok(not card.Visible and state() == "listo", "after a recording that failed")
		-- a device that cannot
		s.noCapture = Enum.VideoCaptureStartedResult.NoDeviceSupport
		s:tapClip() Gui.run(0.5) ok(state() == "listo" and not card.Visible, "on a device that cannot record")
		s.noCapture = nil

		-- something is worth a clip: the big button beats for a few seconds, and then it leaves one alone for a while
		if big then
			local function spark(what) s.streamRemote.OnClientEvent:Fire(what) Gui.run(0.3) end
			Gui.run(60) ok(state() == "listo", "CLIP beats without a reason")
			for _, what in { { tipo = "nitro", seguidores = 2, nivel = 1 }, { tipo = "salto", seguidores = 5, aire = 1.4 }, { tipo = "mortal", seguidores = 9, vueltas = 1 } } do
				spark(what) ok(state() == "caliente", what.tipo .. " does not make CLIP beat: " .. state())
				Gui.run(5.2) ok(state() == "listo", "it does not stop beating")
				spark(what) ok(state() == "listo", "it beats all the time") Gui.run(20)
			end
			spark({ tipo = "nitro", seguidores = 2, nivel = 1 }) ok(state() == "caliente", "it beats only once") s:tapClip() Gui.run(0.5) ok(s.capture ~= nil and state() == "graba", "a tap while it beats does not record") s:tapClip() Gui.run(0.8) s:tapOn(get("Cerrar"))
		end

		-- every race gets its clip, however soon after the last one. It ends when the race says so (Corta), with the picture from the sky
		if card.Visible then s:tapOn(get("Cerrar")) end
		local function ask(why) s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = why }) Gui.run(0.1) end
		local function first() -- what the newest clip in the list is called
			s:tapOn(get("Clips"))
			local text = list.List.Clip1:GetChildren()[2].Text
			for _, o in list.List.Clip1:GetChildren() do if o:IsA("TextLabel") and string.find(o.Text, " · 0:") then text = o.Text end end
			s:tapOn(list.Cerrar)
			return text
		end
		local racing = big and "carrera" or "graba"
		for i, race in { { "arrancon", "ARRANCONES" }, { "carrera", "CARRERA" }, { "arrancon", "ARRANCONES" } } do
			ask(race[1]) ok(s.capture ~= nil and state() == racing, "race " .. i .. " is not recorded")
			-- (a thumb that misses the NITRO must not cost the photo finish)
			Gui.run(4) s:tapClip() Gui.run(0.5) s:tapClip() Gui.run(5.3 + i) ok(s.capture ~= nil and state() == racing, "a tap on CLIP ends the clip of race " .. i) ok(i > 1 or said("La carrera se graba sola"), "nobody says why")
			hud.Corta:Fire() Gui.run(0.9)
			ok(s.capture == nil and card.Visible and string.find(get("Title").Text, "0:1" .. i, 1, true) ~= nil, "the clip of race " .. i .. " does not end with it: " .. get("Title").Text)
			s:tapOn(get("Cerrar")) ok(first() == race[2] .. " · 0:1" .. i, "race " .. i .. " is called " .. first())
		end
		ask("arrancones") ok(s.capture == nil, "driving onto the strip is no race: it records again too soon")
		hud.Corta:Fire() Gui.run(0.9) ok(not card.Visible, "the end of a race that was not recorded makes a clip")
		-- what is being recorded gives way to a race. Mine is kept, one that had begun by itself is not
		s:tapClip() Gui.run(4) ask("carrera") Gui.run(1)
		ok(s.capture ~= nil and Gui.clock - s.capture.from < 0.8 and first() == "CLIP · 0:04", "my own clip and then a race: " .. first())
		Gui.run(2) hud.Corta:Fire() Gui.run(0.9) ok(first() == "CARRERA · 0:02", "then the race's clip: " .. first()) if card.Visible then s:tapOn(get("Cerrar")) end
		Gui.run(90) ask("arrancones") ok(s.capture ~= nil, "driving onto the strip does not record any more") Gui.run(5) ask("arrancon") Gui.run(1)
		ok(s.capture ~= nil and Gui.clock - s.capture.from < 0.8 and first() == "CARRERA · 0:02" and not card.Visible, "what had begun by itself on the way to the race is kept: " .. first())
		-- getting out at the start: what was still waiting to be recorded is not needed any more; my own clip goes on without the race
		hud.Corta:Fire() Gui.run(0.9) if card.Visible then s:tapOn(get("Cerrar")) end
		s:tapClip() Gui.run(2) hud.Corta:Fire() Gui.run(0.9) ok(s.capture ~= nil, "the end of a race stops my own clip") s:tapClip() Gui.run(0.9) s:tapOn(get("Cerrar"))
		-- AUTO off: no clip of a race either
		s:tapOn(get("Auto")) ask("arrancon") ok(s.capture == nil, "AUTO off still records a race") s:tapOn(get("Auto"))
		-- getting on and off while it records: it goes on, and the button that is there shows it
		if big then
			s:tapClip() Gui.run(2) s:getOff() Gui.run(0.5) ok(select(2, s:clipButton()) == false and get("Clip").Visible and state() == "graba" and s.capture ~= nil, "on foot the recording goes on, and the panel has its CLIP: " .. state())
			s:tapClip() Gui.run(0.9) ok(card.Visible, "the clip ends on foot") s:tapOn(get("Cerrar")) s:getOn("Raptor") Gui.run(2) ok(select(2, s:clipButton()) == true and not get("Clip").Visible and state() == "listo", "driving again the big CLIP is missing")
		end

		-- the small panel: the chat grows. A clip opens the panel, and then it is small again
		s:tapOn(get("Mini")) Gui.run(0.1) ok(not panel.Visible and rectOf(chatOf(hud)).h > chat.h + 30, "— does not shrink the panel")
		if big then local b = s:clipButton() ok(Gui.shown(b), "— takes the big CLIP away") end
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1)
		s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" })
		if not s.capture then Gui.run(90) s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "rampa" }) Gui.run(1) end
		s.capture.ready(Enum.VideoCaptureResult.TimeLimitReached, { TimeLength = 30 }) s.capture = nil Gui.run(0.6)
		ok(panel.Visible and card.Visible, "a clip does not show with the small panel") s:tapOn(get("Cerrar")) Gui.run(0.1) ok(not panel.Visible, "the panel stays big after the clip")
		s:tapOn(get("Pill")) Gui.run(0.1) ok(panel.Visible and same(), "the panel does not come back")
		record = nil
		if foot or name == "iphone-se-portrait" then scriptErrors() continue end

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
		s:tapOn(get("Pill")) full("with the panel again", wide and 10 or 25)
		s:getOff() local n3 = full("on foot", wide and 7 or 20)
		if wide then s:getOn("Raptor") ok(full("driving again", 10) > n3, "driving does not show more messages than on foot") end
		Gui.run(1)
		scriptErrors()
	end
end

---------------------------------------------------------------------
-- flames: with the nitro on, the camera shows the fire at the exhaust above the gauges and not behind them; behind the
-- finish line of the drag strip it shows the parachute
---------------------------------------------------------------------
local function flames()
	-- (attributes HalfLength and RideHeight of each model, and the exhausts from the garage's script)
	local HALF = { Toro = 5.03, Pony = 5.07, Resortera = 4.97, Raptor = 6.69, RazerXP = 4.25, Razer = 3.5, Canam = 3.9, Arenero = 3.7, Cuatrimoto = 2.1, Moto = 2.1 }
	local HIGH = { Toro = 1.871, Pony = 1.89, Resortera = 1.905, Raptor = 2.473, RazerXP = 2.026, Razer = 2.3, Canam = 2.1, Arenero = 2.2, Cuatrimoto = 1.8, Moto = 1.35 }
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
	-- (the motorcycle's model says where its exhaust ends: PipeAt)
	local pipe = string.match(fs.readFile(ROOT .. "/map-edits/013_motorcycle/export.luau"), "PipeAt = CFrame%.lookAt(%b())")
	local from, to = string.match(assert(pipe, "no PipeAt in the motorcycle"), "V(%b()), V(%b())")
	ends.Moto = { { at = vec(from), wide = 0.3, aim = (vec(from) - vec(to)).Unit } }
	-- with both of the garage's exhausts, one on the other: longer and thicker (as in its script)
	local function longer(car)
		local own, room = ends[car], math.huge
		for i, e in own do for k = i + 1, #own do room = math.min(room, (e.at - own[k].at).Magnitude) end end
		local moto, out = car == "Moto", {}
		for i, e in own do out[i] = { at = e.at + e.aim * (moto and 0.5 or 1), wide = (moto and 0.44 or math.min(e.wide + 0.25, room)) + 0.06, aim = e.aim } end
		return out
	end
	-- how much longer the fire of each level is (LEVELS in Effects)
	local sizes = {}
	for size in string.gmatch(string.match(fs.readFile(ROOT .. "/src/shared/Vehicle/Effects.luau"), "\nlocal LEVELS = {(.-)\n}\n") or "", "size = ([%d%.]+)") do table.insert(sizes, tonumber(size)) end
	ok(#sizes == 4, "the flames have " .. #sizes .. " levels")
	for car in HALF do ok(ends[car] ~= nil and #ends[car] > 0, "no exhaust for " .. car) end
	for _, device in Stage.DEVICES do
		if not mine() then continue end
		local s = Stage.new(ROOT, device)
		s:hud("StreamHUDv2", "HUD menu", "CarPicker", "mission hud")
		s:drive({ ride = "Raptor", mods = { NitroPower = 1.35, NitroTime = 3 } })
		Gui.run(0.5)
		local dash = rectOf(s.dash.frame)
		local low = dash.y + device.top
		dash = { x = dash.x + device.left - 3, y = low - 3, w = dash.w + 6, h = dash.h + 6 }
		ok(near(s.dash:top(), low, 1.5), device.name .. ": the gauges are not where the camera thinks")
		local Camera, Effects, Specs = s.real(s.shared.Vehicle.Camera), s.real(s.shared.Vehicle.Effects), s.require(s.shared.Vehicle.Specs)
		for car, half in HALF do for level, size in sizes do for _, pipes in { "", " with the garage's pipes" } do
			if pipes ~= "" and level > 1 and level < 4 then continue end
			local e, tail, licks = pipes == "" and ends[car] or longer(car), Vector3.new(0, 1e9, 0), {}
			local top = Specs.Stock[car].speed * Specs.bottle(car, level).power
			for i, x in e do
				local long, back = Effects.lick(CFrame.lookAt(x.at, x.at - x.aim), x.wide, #e, size, -HIGH[car])
				local tip = x.at + back * long * 0.9
				tail = Vector3.new(0, math.min(tail.Y, tip.Y), math.max(tail.Z, tip.Z))
				licks[i] = { at = x.at, step = back * long / 20 }
				ok(x.at.Y + back.Y * long > -HIGH[car] + 0.3 and math.abs(back.Magnitude - 1) < 1e-3 and back.Z > 0.7, car .. pipes .. " level " .. level .. ": its flames run into the road")
			end
			for view = 1, 2 do
				for _, speed in { math.min(45, top), math.min(80, top), top } do
					local model = { GetAttribute = function(_, n) return n == "HalfLength" and half or nil end }
					local chassis = { CFrame = CFrame.new(0, 3, 0), Parent = model }
					local cam = Camera.new()
					cam:start(model, chassis)
					if view == 2 then cam:next() end
					local function run(seconds, nitro)
						for _ = 1, seconds * 60 do
							cam:update(1 / 60, { vel = Vector3.new(0, 0, -speed), up = Vector3.new(0, 1, 0), forward = speed, latAcc = 0, longAcc = speed <= 80 and 35 * nitro or 0, airTime = 0, nitro = nitro, level = level, bike = car == "Moto", offroad = 0, steep = 0, ground = Vector3.new(0, 1, 0), tail = tail, low = low },
								{ yaw = 0, pitch = 0, zoom = 0 })
						end
					end
					run(2, 0) run(0.8, 1)
					local eye, scale = s.camera.CFrame, device.H / 2 / math.tan(math.rad(s.camera.FieldOfView) / 2)
					local all, seen = 0, 0
					for _, x in licks do
						for i = 0, 17 do
							local p = eye:PointToObjectSpace(chassis.CFrame.Position + x.at + x.step * i)
							local px, py = device.W / 2 - p.X / p.Z * scale, device.H / 2 + p.Y / p.Z * scale
							all += 1
							if p.Z < -0.5 and px > 0 and px < device.W and py > 0 and py < device.H and not (px > dash.x and px < dash.x + dash.w and py > dash.y and py < dash.y + dash.h) then seen += 1 end
						end
					end
					ok(seen / all >= 0.9, string.format("%s, %s%s level %d, view %d at %.0f: only %.0f%% of the flames shows", device.name, car, pipes, level, view, speed, seen / all * 100))
				end
			end
		end end end
		-- the parachute: the real one, on a car that comes over the line and is slowed down by it
		local Chute = s.real(s.shared.Vehicle.Chute)
		for _, car in { "Toro", "Pony", "Resortera" } do for _, pipes in { "", " with the garage's pipes" } do for view = 1, 2 do for _, speed in { 155, 210, 285 } do
			local chassis, list = Gui.make("Part", "Chassis"), {}
			chassis.Parent = s.model -- (the camera lets go of a car that is gone)
			for _, e in pipes == "" and ends[car] or longer(car) do
				table.insert(list, setmetatable({ Name = "Flama", IsA = function() return true end }, { __index = function(_, k) return k == "WorldPosition" and chassis.CFrame:PointToWorldSpace(e.at) or nil end }))
			end
			local extras = { GetDescendants = function() return list end }
			local model = { GetAttribute = function(_, n) return n == "HalfLength" and HALF[car] or n == "RideHeight" and HIGH[car] or nil end, FindFirstChild = function(_, n) return n == "GarageExtras" and extras or nil end }
			local cam, chute = Camera.new(), Chute.new(model, chassis)
			local x, v, dt = Chute.To - 452, speed, 1 / 60 -- (the line is 152 before To, the second lane at z 465)
			local function put() local at = CFrame.lookAt(Vector3.new(x, 3, 465), Vector3.new(x + 10, 3, 465)) chassis.CFrame, chassis.Position, chassis.AssemblyLinearVelocity = at, at.Position, Vector3.new(v, 0, 0) end
			put() cam:start(model, chassis) if view == 2 then cam:next() end
			local frames, sum, least, open, near = 0, 0, 1, 0, 1e9
			while v > 40 and x < Chute.To + 8 do
				local pull = chute:update(dt)
				cam:update(dt, { vel = chassis.AssemblyLinearVelocity, up = Vector3.new(0, 1, 0), forward = v, latAcc = 0, longAcc = -pull, airTime = 0, nitro = 0, level = 1, bike = false, offroad = 0, steep = 0, ground = Vector3.new(0, 1, 0), chute = chute.tail, low = low },
					{ yaw = 0, pitch = 0, zoom = 0 })
				if chute.open and chute.age > 0.35 then
					local eye, scale = s.camera.CFrame, device.H / 2 / math.tan(math.rad(s.camera.FieldOfView) / 2)
					local function shows(at)
						local p = eye:PointToObjectSpace(at)
						local px, py = device.W / 2 - p.X / p.Z * scale, device.H / 2 + p.Y / p.Z * scale
						return p.Z < -0.5 and px > 0 and px < device.W and py > 0 and py < device.H and not (px > dash.x and px < dash.x + dash.w and py > dash.y and py < dash.y + dash.h)
					end
					local cloth = 0
					for _, p in chute.panels do if shows(p.CFrame.Position) then cloth += 1 / #chute.panels end end
					frames, sum, least = frames + 1, sum + cloth, math.min(least, cloth)
					if chute.age > 0.55 then near = math.min(near, -eye:PointToObjectSpace(chassis.CFrame:PointToWorldSpace(chute.tail)).Z) end
				end
				if chute.open then open += 1 end
				x, v = x + v * dt, v - pull * dt
				put()
			end
			local name = string.format("%s, %s%s view %d at %d", device.name, car, pipes, view, speed)
			ok(chute.opened == 1 and not chute.open and math.abs(v - 58) < 6, string.format("%s: the parachute opened %d times and left %.0f km/h", name, chute.opened, v))
			ok(frames > 15, name .. ": the parachute is out for " .. open .. " pictures only")
			ok(sum / frames >= 0.7 and least >= 0.6, string.format("%s: %.0f%% of the parachute shows, at the worst moment %.0f%%", name, sum / frames * 100, least * 100))
			ok(near > 7.5, string.format("%s: the parachute is only %.1f studs in front of the camera", name, near))
			chute:destroy()
		end end end end
		scriptErrors()
	end
end

---------------------------------------------------------------------
-- shops: the garage and the car menu say the right levels, speeds and prices, and all of their text shows
---------------------------------------------------------------------
local function shops()
	local Specs = Stage.new(ROOT, Stage.device("iphone16pro"))
	Specs = Specs.require(Specs.shared.Vehicle.Specs)
	local function labels(root)
		for _, o in root:GetDescendants() do
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and Gui.shown(o) and o.TextTruncate == Enum.TextTruncate.None then ok(Gui.fits(o), "no room for \"" .. o.Text .. "\"") end
		end
	end
	local function named(root, text) for _, o in root:GetDescendants() do if o:IsA("TextButton") and o.Text == text and Gui.shown(o) then return o end end return nil end
	local function card(root, name) for _, o in root:GetDescendants() do if o:IsA("TextLabel") and o.Text == name and o.Parent.Parent:IsA("ScrollingFrame") then return o.Parent end end error("no card " .. name) end
	local function button(c) return c:FindFirstChildOfClass("TextButton") end
	local function pips(c, color) local n = 0 for _, o in c:GetChildren() do if o.ClassName == "Frame" and o.Size.Y.Offset == 8 and o.BackgroundColor3 == color then n += 1 end end return n end
	local GREEN, AMBER = Color3.fromRGB(40, 190, 100), Color3.fromRGB(255, 190, 40)
	local FULL = { Motor = 3, Turbo = 2, Nitro = 2, Llantas = 1, Suspension = 1, Escape = 1 }
	local HAS = { -- what the player has bought, and what of it is on the vehicle
		nothing = {}, waiting = { lv = FULL, ilv = {} }, all = { lv = FULL, ilv = FULL },
		chuy = { lv = { Motor = 3, NitroCasero = 1 }, ilv = { Motor = 3, NitroCasero = 1 } }, ["chuy waiting"] = { lv = { Motor = 3, Nitro = 1, NitroCasero = 1 }, ilv = { Nitro = 1 } },
	}
	for _, name in { "iphone16pro", "iphone-se", "android-small", "ipad", "pc" } do
		for _, origin in { "McAllen", "Mochis" } do
			for has, saved in HAS do
				where = "shops, " .. name .. " " .. origin .. " " .. has
				local s = Stage.new(ROOT, Stage.device(name))
				s.player:SetAttribute("Origin", origin)
				local all = {}
				for key in Specs.Stock do all[key] = { lv = table.clone(saved.lv or {}), ilv = table.clone(saved.ilv or {}) } end
				s:shops({ saved = all, shop = origin })
				Gui.run(0.1)
				local gui = s.openGarage()
				ok(gui.Enabled, "the garage does not open")
				local k, per = origin == "McAllen" and 0.621 or 1, origin == "McAllen" and "mph" or "km/h"
				local function shown(v) return tostring(math.floor(v * k + 0.5)) end
				for _, v in s.garage.vehicles do
					s:tapOn(named(gui, v.name) or named(gui, v.name .. "  •"))
					for _, tab in { "ESTILO", "DE CHUY", "RENDIMIENTO" } do s:tapOn(named(gui, tab)) labels(gui) end
					-- the numbers on the left: what it does now
					local texts = {}
					for _, o in gui:GetDescendants() do if o:IsA("TextLabel") then texts[o.Text] = true end end
					local lv, ilv = saved.lv or {}, saved.ilv or {}
					local top = v.speed * (1 + (s.garage.item.Motor.speed[ilv.Motor or 0] or 0))
					local topThen = v.speed * (1 + (s.garage.item.Motor.speed[lv.Motor or 0] or 0))
					ok(texts[shown(top) .. (topThen > top and " → " .. shown(topThen) or "") .. " " .. per], v.name .. ": wrong top speed")
					local level, levelThen = ilv.NitroCasero and 4 or 1 + (ilv.Nitro or 0), lv.NitroCasero and 4 or 1 + (lv.Nitro or 0)
					local now = level == 4 and "De Chuy" or "Nivel " .. level
					local more = "+" .. shown(top * (Specs.bottle(v.key, level).power - 1)) .. " " .. per
					ok(texts[now .. (levelThen > level and " → " .. (levelThen == 4 and "de Chuy" or levelThen) or " · " .. more)], v.name .. ": wrong nitro, should be " .. now)
					-- the card: green = on the car (level 1 always is), yellow = bought
					local c = card(gui, "Nitro")
					ok(pips(c, GREEN) == 1 + (ilv.Nitro or 0) and pips(c, AMBER) == (lv.Nitro or 0) - (ilv.Nitro or 0), v.name .. ": wrong lights on the nitro's card")
					local text = button(c).Text
					local nextOne = (lv.Nitro or 0) + 1
					if nextOne > 2 then ok(text == (ilv.Nitro and "INSTALADO ✓" or "PENDIENTE"), v.name .. ": the button says " .. text)
					else ok(string.find(text, "Nivel " .. nextOne + 1 .. "  $", 1, true) == 1 and string.find((string.gsub(text, ",", "")), "$" .. s.garage.price(v.key, "Nitro", nextOne, origin), 1, true) ~= nil, v.name .. ": the button says " .. text) end
				end
				if has == "nothing" and name == "iphone16pro" then
					-- buying level 2 of the Toro: two taps, the money goes, it waits for the bay, and there it goes on
					s:tapOn(named(gui, "Toro V12"))
					local cash, cost = s.cash, s.garage.price("Toro", "Nitro", 1, origin)
					s:tapOn(button(card(gui, "Nitro"))) ok(s.cash == cash, "one tap already buys")
					s:tapOn(button(card(gui, "Nitro"))) ok(s.cash == cash - cost, "two taps do not buy")
					local toro = s.garage.data[s.player].vehicles.Toro
					ok(toro.lv.Nitro == 1 and s.garage.pending(toro), "the level that was bought is not waiting")
					ok(pips(card(gui, "Nitro"), AMBER) == 1 and string.find(button(card(gui, "Nitro")).Text, "Nivel 3", 1, true) == 1, "the card does not show what was bought")
					labels(gui)
				end
				ok(true, "")
				gui.Enabled = false
				-- the car menu
				local menu = s.openCars()
				ok(menu.Enabled, "the car menu does not open")
				labels(menu)
				for _, c in s.carMenu.choices(s.player) do
					local seen = false
					local want = shown(Specs.Stock[c.key].speed) .. " " .. per .. "  ·  nitro " .. shown(Specs.Stock[c.key].speed * Specs.bottle(c.key, 1).power)
					for _, o in menu:GetDescendants() do if o:IsA("TextLabel") and o.Text == want then seen = true end end
					ok(seen, "the car menu does not say " .. want .. " for the " .. c.name)
				end
				scriptErrors()
			end
		end
	end
end

-- stores: Cell Connect, the restaurants and the arcade, with their own servers (see stores.luau)
local function stores()
	require("./stores").check({ root = ROOT, Stage = Stage, ok = ok, where = function(name) where = name end, errors = scriptErrors })
end

-- billar: the pool tables (see billar.luau)
local function carril()
	require("./races").check({ root = ROOT, ok = ok, where = function(name) where = name end, errors = scriptErrors, mine = mine, chat = chatOf, rect = rectOf, overlap = overlap })
end
local function arrancones()
	require("./strip").check({ root = ROOT, ok = ok, where = function(name) where = name end, errors = scriptErrors, mine = mine, chat = chatOf, rect = rectOf, overlap = overlap })
end
-- plaza: TOP in the MENÚ and the boards of the plaza (see plaza.luau)
local function plaza()
	require("./plaza").check({ root = ROOT, Stage = Stage, ok = ok, where = function(name) where = name end, errors = scriptErrors, mine = mine, chat = chatOf })
end
local function billar()
	require("./billar").check({ root = ROOT, Stage = Stage, ok = ok, where = function(name) where = name end, errors = scriptErrors })
end

local PARTS = { guardar = saves, chat = chat, stores = stores, plaza = plaza, billar = billar, carril = carril, arrancones = arrancones, letters = letters, places = places, sizes = sizes, fingers = fingers, clips = clips, flames = flames, numbers = numbers, shops = shops }
for _, name in { "letters", "places", "sizes", "fingers", "clips", "guardar", "flames", "numbers", "shops", "stores", "plaza", "billar", "carril", "arrancones", "chat" } do if not ONLY or ONLY == name then PARTS[name]() end end
print(string.format("%d checks, %d problems", done, bad))
if bad > 0 then process.exit(1) end
