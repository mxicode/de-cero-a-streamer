-- Pictures of the driving screen on many devices:   lune run looks.luau <repo> <out.json> [KEY=VALUE ...]
--   DEVICES=iphone16pro,ipad   STATE=drive,rest,nitro,burn,bike,wheelie,bikenitro,tilt,left,big,small,pill,options,clip,clips,menu,mission,walk,store,first   BACK=<picture behind>
-- then:   node draw.js <out.json> <folder> [scale] [font folder]
local process = require("@lune/process")
local Stage = require("./stage")
local Vector3 = require("@lune/roblox").Vector3
local Gui = Stage.Gui
local OPT = {}
for i = 3, #process.args do local k, v = string.match(process.args[i], "^(%w+)=(.*)$") OPT[k] = v end
local CHOICE = { tilt = "direccion=inclinar", left = "lado=derecha", leftclip = "lado=derecha", big = "tamano=grande", small = "tamano=chico" }
local out, errors = {}, 0
for name in string.gmatch(OPT.DEVICES or "iphone16pro", "[^,]+") do
	for state in string.gmatch(OPT.STATE or "drive", "[^,]+") do
		local s = Stage.new(process.args[1], Stage.device(name))
		s.player:SetAttribute("StreamViewers", 7)
		s.player:SetAttribute("StreamSeguidores", 96)
		if CHOICE[state] then s.player:SetAttribute("Controles", CHOICE[state]) end
		if state == "first" then s.player:SetAttribute("Origin", "") s.player:SetAttribute("Loaded", true) end
		s:hud("StreamHUDv2", "HUD menu", "CarPicker", "mission hud")
		local bike = state == "bike" or state == "wheelie" or state == "bikenitro"
		local mods = (state == "nitro" or state == "bikenitro") and { NitroPower = 1.4, NitroTime = 3, Corneta = true, Estrobos = true, Bocinas = true } or {}
		if state == "burn" then mods = { NitroPower = 1.35, NitroTime = 3.5 } end -- the thumb on NITRO
		local foot = state == "walk" or state == "store" or state == "first"
		s:drive({ ride = not foot and (bike and "Moto" or "Raptor"), mods = mods,
			state = state == "burn" and { speed = 137, forward = 137, gear = 6, engine = 6000, throttle = 1, nitro = 1, extra = 1.35 } or state ~= "rest" and { speed = 68, forward = 68, gear = 3, engine = 5200, throttle = 1, tcs = true } or nil })
		Gui.run(30)
		if state == "clip" or state == "clips" or state == "leftclip" then
			s.streamRemote.OnClientEvent:Fire({ tipo = "grabar", motivo = "arrancones" })
			Gui.run(12)
			s.capture.ready(s.success, { TimeLength = 12.4 })
			Gui.run(2)
			if state == "clips" then s:tapOn(s.playerGui.StreamHUD:FindFirstChild("Clips", true)) end
		end
		if state == "pill" then s:tapOn(s.playerGui.StreamHUD:FindFirstChild("Mini", true)) end
		local r = s.controls.rects
		if r.Steer and state ~= "rest" and state ~= "options" and state ~= "clips" and state ~= "menu" then
			local press = state == "wheelie" and r.Trick or state == "burn" and r.Nitro or r.Gas
			s:finger(press.x + press.w / 2, press.y + press.h * 0.4)
			if state == "wheelie" then
				s.car.sim.trick.mode, s.car.sim.wheels[1].contact = "caballito", false
				Gui.run(3.2)
				s.streamRemote.OnClientEvent:Fire({ tipo = "aguanta" })
				Gui.run(1.5)
			end
			if state == "burn" then
				Gui.run(0.7)
				s.streamRemote.OnClientEvent:Fire({ tipo = "nitro", seguidores = 2 })
				Gui.run(0.6)
			end
			if state == "tilt" then local a = math.rad(14) s.gravity = Vector3.new(-math.cos(a) * 9.3, -3, math.sin(a) * 9.3)
			else s:finger(r.Thumb.x + r.Thumb.w * 0.68, r.Steer.y + r.Steer.h / 2) end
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
