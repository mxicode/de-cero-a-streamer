-- Pictures of the driving screen on many devices:   lune run looks.luau <repo> <out.json> [KEY=VALUE ...]
--   DEVICES=iphone16pro,ipad   STATE=drive,rest,nitro,burn,chute,bike,wheelie,bikenitro,horse,horsestand,horsespurs,left,big,small,pill,options,clip,clips,hot,graba,hecho,guardar,guardar2,permiso,autoclips,autoclip,menu,mission,walk,store,first,garage,chuy,cars,nocel,cel,equipo,envivo,michelabs,clamatos   BACK=<picture behind>
--   (the games: trafico,tacos,topos,hockey,alitas,preparado; with 0 at the end = before it starts, with 9 = how it went)
--   (the billar: billar0 = choosing, billarw = waiting for a friend, billar1 = the first shot, billar = aiming, billarp = pulling, billar9 = how it went)
--   (the horse races: carrilcajon = waiting in the gate, carrillisto, carrilsale, carrilfalso, carril = racing, carrilatras = the rival is ahead, carrilmeta, carrilazul = a mark that belongs to the espuelas, carrilcielo = the photo finish from the sky, carrildicho = with who won, carrilgana, carrilpierde, carrilnariz, carrilestrella, carrilvarios, carrilnada, carriltelon)
--   (the drag races: arrlinea = on the line, arrquema = smoke, arrlisto, arrambar, arrroja, arrverde, arrperfecta, arrdormido, arrcorre = racing, arratras, arrmeta, arrazul = a mark that belongs to the nitro, arrcielo = the photo finish from the sky, arrdicho = with who won, arrgana, arrpierde, arrfoto, arrestrella, arrvarios, arrnada, arrtelon)
--   (the plaza: top, topclips, tophoras, topdona, topnada = TOP in the MENÚ; tablero, tableroclips, tablerohoras, tableronada, muro, murosemana, muronada = the boards, DEVICES=pc)
--   CHOICE="tamano=chico;lado=derecha"      what the player picked in the window CONTROLES
--   NITRO=1..4   the level of the nitro    CAR=Toro   the car in the garage    ORIGIN=Mochis    RIDE=Toro   the vehicle of a drag race    MORE=2   seconds later (races)
-- then:   node draw.js <out.json> <folder> [scale] [font folder]
local process = require("@lune/process")
local Stage, Stores, Billar, Races, Strips, Plaza = require("./stage"), require("./stores"), require("./billar"), require("./races"), require("./strip"), require("./plaza")
local Gui = Stage.Gui
local OPT = {}
for i = 3, #process.args do local k, v = string.match(process.args[i], "^(%w+)=(.*)$") OPT[k] = v end
local CHOICE = { left = "lado=derecha", leftclip = "lado=derecha", big = "tamano=grande", small = "tamano=chico" }
local out, errors = {}, 0
for name in string.gmatch(OPT.DEVICES or "iphone16pro", "[^,]+") do
	for state in string.gmatch(OPT.STATE or "drive", "[^,]+") do
		local s = Stage.new(process.args[1], Stage.device(name))
		s.player:SetAttribute("StreamViewers", 7)
		s.player:SetAttribute("StreamSeguidores", 96)
		local choice = OPT.CHOICE or CHOICE[state] -- what the player picked in the window CONTROLES, as the server keeps it
		if choice then s.player:SetAttribute("Controles", choice) end
		if OPT.ORIGIN then s.player:SetAttribute("Origin", OPT.ORIGIN) end
		if state == "first" then s.player:SetAttribute("Origin", "") s.player:SetAttribute("Loaded", true) end
		s:hud("StreamHUDv2", "HUD menu", "CarPicker", "mission hud")
		if Stores.STATES[state] then -- the stores, with their own servers
			Stores.look(s, state)
			table.insert(out, s:picture(name .. "-" .. state, OPT.BACK))
			if string.find(state, "^billar") then out[#out].world = Billar.world(s) end
			errors += #Gui.errors
			continue
		end
		if Plaza.STATES[state] then -- TOP in the MENÚ, the boards of the plaza
			Plaza.look(s, state)
			table.insert(out, s:picture(name .. "-" .. state, OPT.BACK))
			for _, e in Gui.errors do print(e) end
			errors += #Gui.errors
			continue
		end
		if string.sub(state, 1, 6) == "carril" or string.sub(state, 1, 3) == "arr" then -- the horse races, the drag races
			if string.sub(state, 1, 3) == "arr" then Strips.look(s, state, OPT.RIDE) else Races.look(s, state) end
			if string.find(" arrverde arrcorre arrazul arratras arrmeta carrilsale carril carrilazul carrilatras carrilmeta ", " " .. state .. " ", 1, true) then -- (every race records itself)
				s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = if string.sub(state, 1, 3) == "arr" then "arrancon" else "carrera" }) Gui.run(0.05)
			end
			if OPT.MORE then Gui.run(tonumber(OPT.MORE)) end
			table.insert(out, s:picture(name .. "-" .. state, OPT.BACK))
			for _, e in Gui.errors do print(e) end
			errors += #Gui.errors
			continue
		end
		local level = tonumber(OPT.NITRO or "1")
		if state == "garage" or state == "chuy" or state == "cars" then
			local car = OPT.CAR or "Toro"
			local lv = { Nitro = level > 1 and math.min(level, 3) - 1 or nil, NitroCasero = level == 4 and 1 or nil }
			s:shops({ shop = state == "chuy" and "Mochis" or "McAllen", saved = { [car] = { lv = lv, ilv = state == "chuy" and lv or {} } } })
			if state == "cars" then s.openCars() else
				local shop = s.openGarage()
				for _, word in { s.garage.names[car], state == "chuy" and "DE CHUY" or "RENDIMIENTO" } do
					for _, o in shop:GetDescendants() do if o:IsA("TextButton") and string.sub(o.Text, 1, #word) == word then s:tapOn(o) break end end
				end
			end
			table.insert(out, s:picture(name .. "-" .. state, OPT.BACK))
			errors += #Gui.errors
			continue
		end
		local bike = state == "bike" or state == "wheelie" or state == "bikenitro"
		local mods = (state == "nitro" or state == "bikenitro") and { NitroPower = 1.4, NitroTime = 3, NitroNivel = level, Corneta = true, Estrobos = true, Bocinas = true } or {}
		if state == "burn" or state == "chute" then mods = { NitroPower = 1.35, NitroTime = 3.5, NitroNivel = level } end -- the thumb on NITRO; behind the drag strip
		local horse = string.sub(state, 1, 5) == "horse" -- galloping, up on its hind legs, with the spurs
		if horse then mods = { NitroPower = 1.32, NitroTime = 3, NitroNivel = level } end
		local foot = state == "walk" or state == "store" or state == "first"
		s:drive({ ride = not foot and (bike and "Moto" or horse and "Caballo" or "Raptor"), mods = mods,
			state = horse and (state == "horsestand" and { speed = 0, forward = 0 } or { speed = 47, forward = 47, throttle = 1, nitro = state == "horsespurs" and 1 or 0 }) or state == "burn" and { speed = 137, forward = 137, gear = 6, engine = 6000, throttle = 1, nitro = 1, extra = 1.35 } or state == "chute" and { speed = 171, forward = 171, gear = 5, engine = 3900 } or state ~= "rest" and state ~= "permiso" and state ~= "autoclips" and { speed = 68, forward = 68, gear = 3, engine = 5200, throttle = 1, tcs = true } or nil })
		Gui.run(30)
		if state == "hot" then s.streamRemote.OnClientEvent:Fire({ tipo = "nitro", seguidores = 2, nivel = level }) Gui.run(0.6) end -- CLIP: now!
		if state == "graba" or state == "hecho" then s:tapClip() Gui.run(9) end -- recording, done
		if state == "hecho" then s:tapClip() Gui.run(0.7) end
		-- permiso: the first clip asks. guardar: GUARDAR, what stands behind the phone's window. guardar2: through Roblox's gallery
		local saving = string.sub(state, 1, 7) == "guardar" or state == "permiso"
		if state == "permiso" or state == "autoclips" or state == "autoclip" then s.player:SetAttribute("StreamClips", state == "permiso" and "nada" or "solo") s:moves(0) end
		if state == "clip" or state == "clips" or state == "leftclip" or state == "autoclips" or state == "autoclip" or saving then
			if state == "autoclip" then s:moves(40) end
			s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "arrancones" })
			Gui.run(12)
			s.capture.ready(s.success, { TimeLength = 12.4 })
			Gui.run(2)
			if state == "clips" or state == "autoclips" then s:tapOn(s.playerGui.StreamHUD.Frame.ClipListo.Row.Cerrar) s:tapOn(s.playerGui.StreamHUD:FindFirstChild("Clips", true)) end
			if saving and state ~= "permiso" then s:tapOn(s.playerGui.StreamHUD.Frame.ClipListo.Row.Guardar) end -- onto the phone
			if state == "guardar2" then s:tapOn(s.playerGui.StreamHUDGuardar.GuardarClip.Telefono.No) s.prompts[2].done({ true }) Gui.run(0.1) end
		end
		if state == "pill" then s:tapOn(s.playerGui.StreamHUD:FindFirstChild("Mini", true)) end
		local r = s.controls.rects
		if r.Steer and state ~= "rest" and state ~= "options" and state ~= "clips" and state ~= "autoclips" and state ~= "menu" and not saving then
			local press = (state == "wheelie" or state == "horsestand") and r.Trick or (state == "burn" or state == "horsespurs") and r.Nitro or r.Gas
			s:finger(press.x + press.w / 2, press.y + press.h * 0.4)
			if state == "wheelie" then
				s.car.sim.trick.mode, s.car.sim.wheels[1].contact = "caballito", false
				Gui.run(3.2)
				s.streamRemote.OnClientEvent:Fire({ tipo = "aguanta" })
				Gui.run(1.5)
			end
			if state == "burn" then
				Gui.run(0.7)
				s.streamRemote.OnClientEvent:Fire({ tipo = "nitro", seguidores = 2, nivel = level })
				Gui.run(0.6)
			end
			if state == "chute" then s.player:SetAttribute("Paracaidas", 1) Gui.run(1.2) end
			s:finger(r.Thumb.x + r.Thumb.w * (state == "chute" and 0.5 or 0.68), r.Steer.y + r.Steer.h / 2)
			Gui.run(0.4)
		end
		if state == "mission" then
			s.missionEvent.OnClientEvent:Fire("status", "Lleva la mercancía al Auto Center del Valle (2/3)")
			s.missionEvent.OnClientEvent:Fire("timer", 95)
			s.missionEvent.OnClientEvent:Fire("toast", "¡Buen trabajo! Ahora ve al siguiente punto")
			s.vehicleEvent.OnClientEvent:Fire("toast", "Del ACELERADOR a DERRAPE para derrapar", 9)
			Gui.run(0.3)
		elseif state == "store" then s.playerGui.MissionWindows.Shop.Visible = true end
		if state == "options" then s:tapOn(s.controls.small.Options.button) end
		if state == "menu" then s:tapOn(s.playerGui.HudMenu.MenuTienda) end
		table.insert(out, s:picture(name .. (state == "drive" and "" or "-" .. state), OPT.BACK))
		errors += #Gui.errors
	end
end
Gui.write(process.args[2], out)
print(#out .. " screens, " .. errors .. " script errors")
if errors > 0 then process.exit(1) end
