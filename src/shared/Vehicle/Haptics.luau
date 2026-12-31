--[[
  DE CERO A STREAMER - Haptics: what the driver feels in the hands (client; phones and gamepads that can vibrate)

    local h = Haptics.new(parent)
    h:play("tap")      a small button           h:play("press")   a pedal
    h:play("gear")     a gear change            h:play("abs")     one beat of the ABS (call it while it works)
    h:play("nitro")    the bottle opens         h:play("hit")     a crash or a hard landing
    h:play("trick")    a trick worked: two beats
    h:play("hoof")     one light beat per stride of a horse that gallops
    h.on = false       this player does not want any (Options)

  Each effect is a short curve of { milliseconds, strength 0..1 }. A device that cannot vibrate just does nothing.
]]

local Haptics = {}
Haptics.__index = Haptics

local CURVES = {
	tap = { { 0, 0.4 }, { 10, 0.4 }, { 20, 0 } },
	press = { { 0, 0.6 }, { 14, 0.6 }, { 28, 0 } },
	gear = { { 0, 0.2 }, { 10, 0.75 }, { 32, 0.45 }, { 50, 0 } },
	abs = { { 0, 0.5 }, { 22, 0.5 }, { 36, 0 } },
	nitro = { { 0, 0.3 }, { 90, 1 }, { 320, 0.55 }, { 520, 0 } },
	trick = { { 0, 0.8 }, { 45, 0.8 }, { 60, 0 }, { 120, 0 }, { 130, 1 }, { 210, 1 }, { 260, 0 } },
	hoof = { { 0, 0.3 }, { 9, 0.3 }, { 18, 0 } },
}
local GAP = { tap = 0.05, press = 0.05, gear = 0.12, abs = 0.09, nitro = 0.5, hit = 0.12, trick = 0.5, hoof = 0.2 } -- seconds between two of the same

function Haptics.new(parent)
	local self = setmetatable({ on = true, effects = {}, last = {} }, Haptics)
	local function make(name, set)
		pcall(function()
			local e = Instance.new("HapticEffect")
			set(e)
			e.Name = "Vibra_" .. name
			e.Parent = parent
			self.effects[name] = e
		end)
	end
	make("hit", function(e) e.Type = Enum.HapticEffectType.GameplayCollision end)
	for name, curve in pairs(CURVES) do
		make(name, function(e)
			local keys = {}
			for i, k in ipairs(curve) do keys[i] = FloatCurveKey.new(k[1], k[2], Enum.KeyInterpolationMode.Linear) end
			e.Type = Enum.HapticEffectType.Custom
			e:SetWaveformKeys(keys)
		end)
	end
	return self
end

function Haptics:play(name)
	local e = self.on and self.effects[name]
	if not e then return end
	local now = os.clock()
	if now - (self.last[name] or -1) < (GAP[name] or 0.1) then return end
	self.last[name] = now
	pcall(function() e:Play() end)
end

return Haptics
