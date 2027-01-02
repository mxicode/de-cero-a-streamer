--[[
  DE CERO A STREAMER - Lead: somebody else takes what I ride or drive into their hands for a moment (client)
  The starting gate of the horse track leads the horse into a stall, holds it until the bell rings and slows it down behind the
  line (Shared/Carrera/Race, src/client/Carril). At the drag strip the same happens to every vehicle on the start line
  (Shared/Arranque/Run, src/client/Arrancones). `vehicle client` asks in every frame, before anything else happens with what the
  fingers want. Nobody there = nothing changes.

    Lead.take(f, any)             f(dt, car, input, bottle) from now on, for the horse one rides; any = true: for every vehicle.
                                  Several can ask for it, each one for its own place
    Lead.hand(dt, car, input, bottle, animal)   calls them (only `vehicle client` does this). They may change `input` (as in
                                  Physics:step), move the vehicle with car:place and fill up its nitro. Inside f they set:
    Lead.walk                     how fast a horse's legs go while it is led (studs/s); nil = as fast as it really moves
    Lead.holds                    true = it is where somebody wants it: nobody has to rescue it, and it does not burn nitro
    Lead.burn                     0..1 = the back tires spin on the spot and smoke: a burnout on the start line
    Lead.race                     a race is on (Carrera/Pace): { word = what the gas pedal says now ("CAMBIO", "ARRE"), glow = 0..1, 1 = press it
                                  now, nitro = the nitro belongs here, gear, rpm = 0..1, shifts = how many changes so far, last = no more of
                                  them: what one hears and sees on the gauges; tact = 0..1: where the legs of a horse should be;
                                  blue = the next mark is for the nitro and good for both }
    Lead.sky                      true = one sees the finish line from the sky (Carrera/Finish): no gauges, they would be in the picture
]]
local Lead = { walk = nil, holds = false, burn = 0, race = nil, sky = false }
local takers = {}

function Lead.take(f, any)
	table.insert(takers, { f = f, any = any == true })
end

function Lead.off() Lead.walk, Lead.holds, Lead.burn, Lead.race, Lead.sky = nil, false, 0, nil, false end -- got off

function Lead.hand(dt, car, input, bottle, animal)
	local walk, holds, burn, race, sky = nil, false, 0, nil, false
	for _, t in ipairs(takers) do
		if animal or t.any then
			Lead.off()
			t.f(dt, car, input, bottle)
			walk, holds, burn, race, sky = walk or Lead.walk, holds or Lead.holds, math.max(burn, Lead.burn), race or Lead.race, sky or Lead.sky
		end
	end
	Lead.walk, Lead.holds, Lead.burn, Lead.race, Lead.sky = walk, holds, burn, race, sky
end

return Lead
