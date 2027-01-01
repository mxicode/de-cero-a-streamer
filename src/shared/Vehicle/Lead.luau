--[[
  DE CERO A STREAMER - Lead: somebody else takes the horse by its halter for a moment (client)
  The starting gate of the horse track leads it into a stall, holds it until the bell rings and slows it down behind the line
  (Shared/Carrera/Race, src/client/Carril). `vehicle client` asks in every frame, before anything else happens with what the
  fingers want. Nobody there = nothing changes.

    Lead.take(f)                  f(dt, car, input, bottle) from now on, for the horse one rides. nil = nobody any more
    Lead.hand(dt, car, input, bottle)   calls it (only `vehicle client` does this). It may change `input` (as in Physics:step),
                                  move the horse with car:place and fill up the sprint
    Lead.walk                     how fast its legs go while it is led (studs/s); nil = as fast as it really moves
    Lead.holds                    true = it is where somebody wants it: nobody has to rescue it, and it does not sprint
]]
local Lead = { walk = nil, holds = false }
local taker

function Lead.take(f)
	taker = f
	if not f then Lead.walk, Lead.holds = nil, false end
end

function Lead.hand(dt, car, input, bottle)
	Lead.walk, Lead.holds = nil, false
	if taker then taker(dt, car, input, bottle) end
end

function Lead.off() Lead.walk, Lead.holds = nil, false end -- got off

return Lead
