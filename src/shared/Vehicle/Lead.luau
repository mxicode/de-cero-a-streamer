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
]]
local Lead = { walk = nil, holds = false, burn = 0 }
local takers = {}

function Lead.take(f, any)
	table.insert(takers, { f = f, any = any == true })
end

function Lead.off() Lead.walk, Lead.holds, Lead.burn = nil, false, 0 end -- got off

function Lead.hand(dt, car, input, bottle, animal)
	local walk, holds, burn = nil, false, 0
	for _, t in ipairs(takers) do
		if animal or t.any then
			Lead.off()
			t.f(dt, car, input, bottle)
			walk, holds, burn = walk or Lead.walk, holds or Lead.holds, math.max(burn, Lead.burn)
		end
	end
	Lead.walk, Lead.holds, Lead.burn = walk, holds, burn
end

return Lead
