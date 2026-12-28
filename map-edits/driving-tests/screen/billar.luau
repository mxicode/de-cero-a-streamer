-- The billar on made-up phones, with its own server: whole games by touch, two players, leaving, cheating, every screen.
-- Part `billar` of check.luau; Billar.shot and Billar.game also serve the pictures (looks.luau).
local roblox = require("@lune/roblox")
local Vector2, Vector3 = roblox.Vector2, roblox.Vector3
local Stores = require("./stores")
local Billar = {}
local WHITE = 10

local function find(root, name) return root:FindFirstChild(name, true) or error("no " .. name) end
-- where a point of the table (studs from its middle) is on the glass, by the camera: the same way Roblox draws it
function Billar.seen(s, x, y)
	local cam, cloth = s.camera, s.table_
	local p = cam.CFrame:PointToObjectSpace((cloth.CFrame * roblox.CFrame.new(x, cloth.Size.Y / 2 + 0.19, y)).Position)
	local V = cam.ViewportSize
	local f = V.Y / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
	return V.X / 2 + p.X / -p.Z * f - s.device.left, V.Y / 2 - p.Y / -p.Z * f - s.device.top
end
-- the balls as they lie on this phone: { x, y } or false (in a pocket: on the wood)
function Billar.balls(s)
	local cloth, list = s.table_, {}
	for i = 1, WHITE do
		local p = cloth.CFrame:PointToObjectSpace(cloth.Parent:FindFirstChild(i == WHITE and "BolaBlanca" or "Bola" .. i).CFrame.Position)
		list[i] = math.abs(p.Z) < 2.9 and { p.X, p.Z } or false
	end
	return list
end
-- plays one shot with the fingers: a tap or a drag to aim, then the bar
function Billar.shot(s, angle, power, drag, hold)
	local Gui = s.Gui
	local gui = s.playerGui.BillarJuego
	local w = Billar.balls(s)[WHITE]
	local far = math.min(math.cos(angle) ~= 0 and (5 - w[1] * math.sign(math.cos(angle))) / math.abs(math.cos(angle)) or 1e9, math.sin(angle) ~= 0 and (2.5 - w[2] * math.sign(math.sin(angle))) / math.abs(math.sin(angle)) or 1e9)
	local px, py = Billar.seen(s, w[1] + math.cos(angle) * far * 0.9, w[2] + math.sin(angle) * far * 0.9)
	if drag then
		-- from somewhere else around to there
		s:tap(px, py)
		local cx, cy = Billar.seen(s, w[1], w[2])
		local f = s:finger(cx + 60 * math.cos(angle + 1), cy + 60 * math.sin(angle + 1))
		for k = 1, 6 do s:move(f, cx + 60 * math.cos(angle + 1 + k / 10), cy + 60 * math.sin(angle + 1 + k / 10)) Gui.run(1 / 60) end
		for k = 6, 0, -1 do s:move(f, cx + 60 * math.cos(angle + 1 + k / 10), cy + 60 * math.sin(angle + 1 + k / 10)) Gui.run(1 / 60) end
		s:lift(f) Gui.run(1 / 60)
	else s:tap(px, py) end
	local bar = Gui.rect(gui.Abajo.Jala)
	local f = s:finger(bar.x + bar.w * 0.1, bar.y + bar.h / 2)
	for k = 1, 5 do s:move(f, bar.x + bar.w * (0.1 + 0.72 * power * k / 5), bar.y + bar.h / 2) Gui.run(1 / 60) end
	if hold then return f end
	s:lift(f)
	Gui.run(0.05)
end
function Billar.start(s, opt)
	s:hud("StreamHUDv2", "mission hud")
	opt = opt or {}
	opt.saved = opt.saved or { DeCeroAStreamer_Stream_v1 = { u_777 = { seguidores = 960, tel = 1 } }, DeCeroAStreamer_v2 = { p_777 = { Origin = "McAllen", Cash = 0, Followers = 960, XP = 0 } } }
	local shop = Stores.start(s, opt)
	s.table_ = shop.parts.billar
	s.Gui.run(1)
	return shop
end
function Billar.choose(shop, s, id)
	shop:use("billar")
	s:tapOn(s.playerGui.BillarVentana.Panel.Cuerpo[id].Jugar)
	s.Gui.run(1)
end
-- plays until it is over (or `most` shots of mine). Returns how many shots, and what the end says
function Billar.game(s, Pool, level, most, each)
	local Gui = s.Gui
	local gui, win = s.playerGui.BillarJuego, s.playerGui.BillarVentana
	local n = 0
	for _ = 1, 20000 do
		if win.Enabled and win.Panel.Visible and win.Panel.Cuerpo:FindFirstChild("Titulo") then return n, win.Panel.Cuerpo.Titulo.Text end
		if gui.Enabled and gui.Abajo.Visible then
			if n == most then return n end
			local balls = Billar.balls(s)
			local angle, speed = Pool.think(balls, level, nil, nil, n == 0 and balls[1] ~= false and balls[9] ~= false)
			local power = ((speed - Pool.SOFT) / (Pool.HARD - Pool.SOFT)) ^ (1 / 1.7)
			if each then each(n, angle, power) end
			n += 1
			Billar.shot(s, angle, math.max(0.05, power), n % 3 == 0)
		end
		Gui.run(1 / 20)
	end
	return n, "never"
end

---------------------------------------------------------------------
-- Pictures (STATE= of looks.luau). The table itself is no part of the interface: Billar.world tells where the camera and the
-- pieces on the table are, for a 3D view to put behind it.
---------------------------------------------------------------------
Stores.STATES.billar0 = function(shop) shop:use("billar") end
Stores.STATES.billarw = function(shop, s) Billar.choose(shop, s, "amigo") end
-- in the middle of a game, aiming at a ball that goes in / pulling the bar / the first shot
local function some(shop, s, shots, pull)
	Billar.choose(shop, s, "facil")
	local Pool = s.require(s.shared.Stores.Pool)
	math.randomseed(5)
	Billar.game(s, Pool, { off = 1.2 }, shots)
	local w = Billar.balls(s)[WHITE]
	local angle = Pool.think(Billar.balls(s), { off = 0 }, nil, nil, shots == 0)
	if pull then Billar.shot(s, angle, 0.62, false, true) else s:tap(Billar.seen(s, w[1] + math.cos(angle) * 1.6, w[2] + math.sin(angle) * 1.6)) end
end
Stores.STATES.billar1 = function(shop, s) some(shop, s, 0) end
Stores.STATES.billar = function(shop, s) some(shop, s, 3) end
Stores.STATES.billarp = function(shop, s) some(shop, s, 4, true) end
Stores.STATES.billar9 = function(shop, s) Billar.choose(shop, s, "facil") Billar.game(s, s.require(s.shared.Stores.Pool), { off = 0.3 }) s.Gui.run(0.5) end
function Billar.world(s)
	if not (s.playerGui:FindFirstChild("BillarJuego") and s.camera.CameraType == roblox.Enum.CameraType.Scriptable) then return nil end
	local w = { camera = { s.camera.CFrame:GetComponents() }, fov = s.camera.FieldOfView, parts = {} }
	local function add(p)
		if (p.LocalTransparencyModifier or 0) >= 1 then return end
		table.insert(w.parts, { name = p.Name, cf = { p.CFrame:GetComponents() }, size = { p.Size.X, p.Size.Y, p.Size.Z }, color = { p.Color.R, p.Color.G, p.Color.B }, transparency = p.Transparency, material = p.Material.Name,
			ball = p.Shape == roblox.Enum.PartType.Ball, round = p.Shape == roblox.Enum.PartType.Cylinder })
	end
	for _, name in { "Taco", "BillarLineas" } do
		local f = s.workspace:FindFirstChild(name)
		if f then for _, p in f:GetChildren() do add(p) end end
	end
	w.balls = {}
	for i = 1, WHITE do local p = s.table_.Parent:FindFirstChild(i == WHITE and "BolaBlanca" or "Bola" .. i) w.balls[i] = { p.CFrame:GetComponents() } end
	return w
end

function Billar.check(t)
	local Stage, ok = t.Stage, t.ok
	local Gui = Stage.Gui

	-- against the house, all three, to the end: what I shoot is what happens, everybody sees the same, it pays
	for _, id in { "facil", "normal", "dificil" } do
		t.where("billar " .. id)
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		local shop = Billar.start(s)
		local Pool, Goods = s.require(s.shared.Stores.Pool), s.require(s.shared.Stores.Goods)
		local info
		for _, l in Goods.POOL do if l.id == id then info = l end end
		local mark = s.playerGui.StreamHUD.Marca.Position
		local menu = s.playerGui:FindFirstChild("HudMenu") or Gui.make("ScreenGui", "HudMenu")
		menu.Parent, menu.Enabled = s.playerGui, true
		shop:use("billar")
		local win = s.playerGui.BillarVentana
		Stores.tidy(t, win, "choosing")
		ok(s.services.ProximityPromptService.Enabled == false and s.walking ~= true, "no prompts and no walking while it is open")
		s:tapOn(win.Panel.Cuerpo[id].Jugar)
		Gui.run(1)
		local gui = s.playerGui.BillarJuego
		ok(gui.Enabled and not win.Panel.Visible and gui.Abajo.Visible and string.find(gui.Arriba.Estado.Text, "TU TURNO", 1, true) ~= nil, "it starts with my turn")
		ok(s.player:GetAttribute("Jugando") == "billar" and not menu.Enabled and s.playerGui.StreamHUD.Enabled, "the menu is away, the chat is not")
		ok(s.table_.Parent.Lampara.Pantalla.LocalTransparencyModifier == 1, "the lamp is not in the way")
		local seen = {}
		local real = Pool.shoot
		Pool.shoot = function(balls, angle, speed, quick)
			local r = real(balls, angle, speed, quick)
			if not quick then table.insert(seen, { angle = angle, speed = speed, r = r }) end
			return r
		end
		local last
		local n, says = Billar.game(s, Pool, { off = 0.8 }, nil, function(n, angle, power)
			-- the shot before this one ended for the phone as it did for the server
			local e = seen[#seen]
			if e then
				local balls = Billar.balls(s)
				local same = true
				for i = 1, WHITE do
					local a, b = balls[i], e.r.balls[i]
					if b and not e.r.scratch and not (a and math.abs(a[1] - b[1]) < 1e-3 and math.abs(a[2] - b[2]) < 1e-3) then same = false end
				end
				ok(same, "the balls lie where the server says")
			end
			if last then
				local mine = seen[last.at]
				ok(mine ~= nil and math.abs((mine.angle - last.angle + math.pi) % (2 * math.pi) - math.pi) < 0.004, string.format("aimed at %.2f, it goes %.2f degrees", math.deg(last.angle), mine and math.deg(mine.angle) or 999))
				ok(mine ~= nil and math.abs(mine.speed - Pool.speed(math.max(0.05, last.power))) < 0.02, "with the strength of the bar")
			end
			last = { angle = angle, power = power, at = #seen + 1 }
			for _, o in { gui.Arriba.Yo, gui.Arriba.Estado, gui.Abajo.Jala.Texto } do ok(Gui.fits(o), "no room for \"" .. o.Text .. "\"") end
		end)
		Pool.shoot = real
		Gui.run(0.5)
		local mine, theirs = string.match(win.Panel.Cuerpo.Marcador.Text, "^(%d+) %- (%d+)$")
		mine, theirs = tonumber(mine), tonumber(theirs)
		local won = says == "¡GANASTE!"
		ok(says ~= "never" and (won and mine >= 5 and theirs < 5 or not won and theirs >= 5 and mine < 5), string.format("a whole game: %s %s - %s after %d shots", says, mine, theirs, n))
		local due = won and info.pay or mine * Goods.POOL_BALL
		ok(s.player.leaderstats.Feria.Value == due, string.format("it pays %d (got %d)", due, s.player.leaderstats.Feria.Value))
		Stores.tidy(t, win, "how it ended")
		ok(s.player:GetAttribute("Jugando") == nil and not gui.Enabled, "over")
		ok(s.table_.PromptBillar.Enabled == true, "and the table is free for others")
		-- once more, and out in the middle of it
		s:tapOn(win.Panel.Cuerpo.Otra)
		Gui.run(1)
		ok(gui.Enabled and gui.Abajo.Visible and s.player:GetAttribute("Jugando") == "billar", "another one")
		local rack = Billar.balls(s)
		ok(rack[1] and math.abs(rack[1][1] - 2.5) < 0.01 and rack[WHITE] and math.abs(rack[WHITE][1] + 2.5) < 0.01, "with all the balls back")
		s:tapOn(gui.Arriba.Salir)
		Gui.run(0.3)
		ok(not gui.Enabled and not win.Enabled and s.player:GetAttribute("Jugando") == nil, "the X ends it")
		ok(s.camera.CameraType == roblox.Enum.CameraType.Custom and s.camera.FieldOfView == 70 and menu.Enabled and s.walking == true and s.services.ProximityPromptService.Enabled == true, "camera, menu, walking and prompts are back")
		ok(s.table_.Parent.Lampara.Pantalla.LocalTransparencyModifier == 0, "and the lamp")
		ok(s.playerGui.StreamHUD:GetAttribute("Piso") == nil, "and the chat")
		ok(s.playerGui.StreamHUD.Marca.Position == mark, "and the watermark")
		ok(s.table_.PromptBillar.Enabled == true, "the table is free")
		t.errors()
	end

	-- two at one table. The other one plays through the server only
	t.where("billar with a friend")
	do
		local s = Stage.new(t.root, Stage.device("iphone16pro"))
		local shop = Billar.start(s)
		local Pool = s.require(s.shared.Stores.Pool)
		local remote = s.services.ReplicatedStorage.BillarRemote
		local friend = Gui.make("Model", "Rival")
		friend.UserId, friend.DisplayName = 778, "ElRival"
		local char, hum, root = Gui.make("Model", "Rival"), Gui.make("Humanoid", "Humanoid"), Gui.make("Part", "HumanoidRootPart")
		hum.Health, hum.Parent, root.Position, root.Parent = 100, char, s.table_.Position + Vector3.new(0, 0, 5), char
		friend.Character, friend.Parent = char, s.services.Players
		Billar.choose(shop, s, "amigo")
		local win, gui = s.playerGui.BillarVentana, s.playerGui.BillarJuego
		ok(win.Panel.Visible and find(win, "Pregunta").Text == "Esperando a tu rival..." and not gui.Enabled, "it waits")
		Stores.tidy(t, win, "waiting")
		ok(s.table_.PromptBillar.Enabled and s.table_.PromptBillar.ActionText == "Retar a Tester77", "others can see that")
		s:tapOn(find(win, "Cancelar"))
		Gui.run(0.2)
		ok(s.table_.PromptBillar.ActionText == "Jugar" and s.player:GetAttribute("Jugando") == nil, "and it can be called off")
		Billar.choose(shop, s, "amigo")
		ok(remote.OnServerInvoke(friend, "mesa", s.table_).reta == "Tester77", "the friend sees who waits")
		ok(remote.OnServerInvoke(friend, "jugar", s.table_).ok, "the friend joins")
		Gui.run(0.6)
		ok(gui.Enabled and gui.Abajo.Visible and gui.Arriba.Otro.Text == "ELRIVAL  0", "and it starts: " .. gui.Arriba.Otro.Text)
		ok(not s.table_.PromptBillar.Enabled, "nobody else can come in")
		ok(remote.OnServerInvoke(friend, "tirar", 0, 0.5) == false, "not the friend's turn")
		local turns, theirs = 0, 0
		for _ = 1, 4000 do
			if gui.Enabled and gui.Abajo.Visible then
				turns += 1
				if turns > 5 then break end
				Billar.shot(s, math.random() * 6.28, 0.4 + 0.3 * math.random())
			elseif remote.OnServerInvoke(friend, "tirar", math.random() * 6.28, 0.5) then theirs += 1 end
			Gui.run(1 / 10)
			if win.Panel.Visible and win.Enabled then break end
		end
		ok(theirs >= 1 and turns >= 3, "both have their turns: " .. turns .. " and " .. theirs)
		remote.OnServerInvoke(friend, "salir")
		Gui.run(12)
		ok(win.Panel.Visible and find(win, "Titulo").Text == "TU RIVAL SE FUE", "the friend left: " .. (win.Panel.Cuerpo:FindFirstChild("Titulo") and find(win, "Titulo").Text or "nothing"))
		Stores.tidy(t, win, "the friend left")
		t.errors()

		-- nonsense from a phone
		t.where("billar, cheating")
		s:tapOn(find(win, "Salir"))
		Gui.run(6)
		ok(remote:InvokeServer("tirar", 1, 1) == false, "no shot without a game")
		shop:at(0, 3, 0)
		ok(not remote:InvokeServer("jugar", s.table_, "facil").ok, "not from far away")
		shop:use("billar")
		ok(not remote:InvokeServer("jugar", s.table_, "gratis").ok and not remote:InvokeServer("jugar", "mesa", "facil").ok and remote:InvokeServer("mesa", 7) == nil, "nonsense")
		s:tapOn(find(win.Panel.Cuerpo.facil, "Jugar"))
		Gui.run(1)
		for _, bad in { { 0 / 0, 0.5 }, { 1, 0 / 0 }, { "a", 1 }, { 1 }, { 1e9, 1 }, {} } do ok(remote:InvokeServer("tirar", bad[1], bad[2]) == false, "a shot that is none") end
		ok(remote:InvokeServer("jugar", s.table_, "facil").ok == false, "not twice")
		ok(remote:InvokeServer("tirar", 0, 900) == true, "the strongest is the strongest")
		Gui.run(0.1)
		ok(remote:InvokeServer("tirar", 0, 1) == false, "one shot per turn")
		t.errors()

		-- somebody who fell asleep
		t.where("billar, asleep")
		s = Stage.new(t.root, Stage.device("iphone16pro"))
		shop = Billar.start(s)
		Billar.choose(shop, s, "facil")
		gui, win = s.playerGui.BillarJuego, s.playerGui.BillarVentana
		Gui.run(33)
		ok(string.find(gui.Arriba.Estado.Text, "TU TURNO · [5678]$") ~= nil, "the clock: " .. gui.Arriba.Estado.Text)
		Gui.run(240)
		ok(not win.Enabled and s.table_.PromptBillar.Enabled and s.player:GetAttribute("Jugando") == nil and s.camera.CameraType == roblox.Enum.CameraType.Custom, "the table is free again")
		-- getting on something in the middle of it
		Billar.choose(shop, s, "normal")
		ok(gui.Enabled, "again")
		local seat = Gui.make("Seat", "Seat")
		seat:SetAttribute("IsMoped", true)
		seat.AssemblyLinearVelocity = Vector3.zero
		s.camera.CameraType = roblox.Enum.CameraType.Scriptable -- (the camera of the vehicle has it then)
		s.player.Character:FindFirstChildOfClass("Humanoid").SeatPart = seat
		Gui.run(1.5)
		ok(s.camera.CameraType == roblox.Enum.CameraType.Scriptable, "and the camera is the vehicle's")
		s.player.Character:FindFirstChildOfClass("Humanoid").SeatPart = nil
		ok(not gui.Enabled and not win.Enabled and s.table_.PromptBillar.Enabled, "on a vehicle it is over")
		t.errors()
		-- a shot of others, with nobody here at the table: the balls roll all the same
		t.where("billar, watching")
		s = Stage.new(t.root, Stage.device("iphone16pro"))
		shop = Billar.start(s)
		local balls = Pool.rack()
		local r = Pool.shoot(balls, 0.01, 25)
		local after = {}
		for i = 1, WHITE do after[i] = r.balls[i] and Vector3.new(r.balls[i][1], 0.19, r.balls[i][2]) or Vector3.new(0, 0.6, 3.17) end
		s.services.ReplicatedStorage.BillarEvento.OnClientEvent:Fire("tiro", s.table_, Pool.pack(r.track), { angle = 0.01, speed = 25, x = -2.5, y = 0, look = 0.9, time = r.time, after = after, cayeron = #r.potted, blanca = r.scratch, lado = 1 })
		Gui.run(1.6)
		local mid = Billar.balls(s)
		Gui.run(r.time + 1)
		local last = Billar.balls(s)
		local moved, still = 0, true
		for i = 1, WHITE do
			if mid[i] and last[i] and (mid[i][1] ~= last[i][1] or mid[i][2] ~= last[i][2]) then moved += 1 end
			if r.balls[i] and not (last[i] and math.abs(last[i][1] - r.balls[i][1]) < 1e-3) then still = false end
		end
		ok(moved >= 3 and still, "they roll (" .. moved .. ") and lie where they should")
		local clicks = 0
		for _, p in Gui.played do if p.what == "Bolas" then clicks += 1 end end
		ok(clicks >= 5 and not s.playerGui.BillarJuego.Enabled, "one hears them (" .. clicks .. " times), and nothing else happens")
		t.errors()
	end

	-- every screen: the table is where the fingers are, clear of the chat, everything fits
	for _, d in Stage.DEVICES do
		t.where("billar " .. d.name)
		local s = Stage.new(t.root, d)
		local shop = Billar.start(s)
		shop:use("billar")
		Stores.tidy(t, s.playerGui.BillarVentana, "choosing")
		s:tapOn(s.playerGui.BillarVentana.Panel.Cuerpo.normal.Jugar)
		Gui.run(1.2)
		local gui = s.playerGui.BillarJuego
		local mesa = Gui.rect(gui.Mesa)
		local x1, y1 = Billar.seen(s, -5.9, -3.4)
		local x2, y2 = Billar.seen(s, 5.9, 3.4)
		ok(x1 >= mesa.x - 2 and y1 >= mesa.y - 2 and x2 <= mesa.x + mesa.w + 2 and y2 <= mesa.y + mesa.h + 2, string.format("the table is not where one aims: %.0f %.0f %.0f %.0f in %.0f %.0f %.0f %.0f", x1, y1, x2, y2, mesa.x, mesa.y, mesa.x + mesa.w, mesa.y + mesa.h))
		ok(math.abs((x1 + x2) / 2 - mesa.x - mesa.w / 2) < 1 and math.abs((y1 + y2) / 2 - mesa.y - mesa.h / 2) < 1, "the table is not in the middle of it")
		-- the balls that went in lie on the wood, a bit nearer to the camera: none of them under a button
		for _, side in { -1, 1 } do
			local up = 9.2 / (9.2 - 0.41)
			local _, edge = Billar.seen(s, 0, side * (3.17 * up + 0.19 * up))
			ok(side < 0 and edge >= mesa.y - 0.5 or side > 0 and edge <= mesa.y + mesa.h + 0.5, string.format("the balls on the wood are under a button: %.0f, %.0f to %.0f", edge, mesa.y, mesa.y + mesa.h))
		end
		local ball = (x2 - x1) / 11.8 * 0.38
		ok(ball >= 9.5, string.format("a ball is only %.1f points big", ball))
		local chat
		for _, o in s.playerGui.StreamHUD:GetChildren() do if o:IsA("Frame") and o.ClipsDescendants then chat = Gui.rect(o) end end
		local function apart(a, b) return a.x + a.w <= b.x + 0.5 or b.x + b.w <= a.x + 0.5 or a.y + a.h <= b.y + 0.5 or b.y + b.h <= a.y + 0.5 end
		ok(chat.h > 90, string.format("the chat has only %.0f points", chat.h))
		for _, o in { gui.Mesa, gui.Arriba, gui.Abajo } do
			local r = Gui.rect(o)
			ok(apart(r, chat), o.Name .. " is on the chat")
			ok(r.x >= -0.5 and r.x + r.w <= Gui.W + 0.5 and r.y >= -Gui.TOP and r.y + r.h <= Gui.H - (d.W > d.H and 20 or 30), o.Name .. " is not on the screen")
			-- Roblox's own buttons, top left
			ok(r.y > 0 or r.x > 210, o.Name .. " is under Roblox's buttons")
		end
		for _, o in gui:GetDescendants() do
			if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.Name ~= "Otro" and Gui.shown(o) then ok(Gui.fits(o), "no room for \"" .. o.Text .. "\"") end
		end
		for _, n in { "Izquierda", "Derecha", "Jala" } do local r = Gui.rect(gui.Abajo[n]) ok(r.w >= 40 and r.h >= 40, n .. " is too small for a thumb") end
		if d.W > d.H then
			-- the watermark on the wood of the far side: off the cushion, off the buttons
			local m, x, y1, _, y2 = Gui.rect(s.playerGui.StreamHUD.Marca), 0, 0, 0, 0
			x, y1 = Billar.seen(s, 0, -3.4)
			_, y2 = Billar.seen(s, 0, -2.6)
			local size = s.playerGui.StreamHUD.Marca.TextSize * m.s
			ok(size >= 9, string.format("the watermark has letters of only %.1f points", size))
			ok(math.abs(m.x + m.w / 2 - x) < 2 and m.y + m.h / 2 - size / 2 > y1 - 2 and m.y + m.h / 2 + size / 2 < y2, string.format("the watermark is not on the wood: %.0f in %.0f to %.0f", m.y + m.h / 2, y1, y2))
		end
		-- the hair buttons: a tap a hair, holding goes on
		local stick = s.workspace:FindFirstChild("Taco") or error("no cue on the table")
		local function turned() local c = stick.Flecha.CFrame.RightVector return math.atan2(c.Z, c.X) end
		local from = turned()
		s:tapOn(gui.Abajo.Derecha)
		local one = math.deg(turned() - from)
		ok(one > 0.05 and one < 0.3, string.format("a tap on > turns %.2f degrees", one))
		local r = Gui.rect(gui.Abajo.Izquierda)
		local f = s:finger(r.x + 5, r.y + 5) Gui.run(1.3) s:lift(f) Gui.run(0.1)
		ok(math.deg(turned() - from) < -3, string.format("holding < turns %.2f degrees", math.deg(turned() - from)))
		-- pulling and thinking better of it
		local p = Billar.shot(s, 0.2, 0.6, false, true)
		ok(string.find(gui.Abajo.Jala.Texto.Text, "FUERZA [56]") ~= nil, "the strength: " .. gui.Abajo.Jala.Texto.Text)
		local bar = Gui.rect(gui.Abajo.Jala)
		s:move(p, bar.x + bar.w * 0.05, bar.y + 5) Gui.run(0.1) s:lift(p) Gui.run(0.5)
		ok(gui.Abajo.Visible and string.find(gui.Arriba.Estado.Text, "TU TURNO", 1, true) ~= nil, "back to nothing: no shot")
		s:tapOn(gui.Arriba.Salir) Gui.run(0.2)
		ok(s.playerGui.StreamHUD:GetAttribute("Piso") == nil, "the chat has its place back")
		t.errors()
	end
end

return Billar
