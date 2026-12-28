--[[
  DE CERO A STREAMER - What the billar sounds like (client)
  Real tables, from Roblox's licensed library (Pro Sound Effects, in the Creator Store): one knock is cut out of each recording.
    Sounds.ready(cloth)                 so that they are there when the first ball is hit
    Sounds.knock(cloth, kind, force)    kind = Pool.HIT, Pool.WALL, Pool.HOLE or "cue"; force = studs/s
  They sit on the table, so whoever walks by hears them from there. How they were chosen: "Sounds" in the README of the tests.
]]
local Pool = require(script.Parent:WaitForChild("Pool"))
local Sounds = {}

-- { recording, from, to (seconds: where the knock is), volume that makes them as loud as each other }
Sounds.LIST = {
	cue = { { "rbxassetid://9113440635", 0.128, 0.25, 1.4 } },
	[Pool.HIT] = { { "rbxassetid://9113442386", 0.472, 0.8, 1 }, { "rbxassetid://9113442292", 0.54, 0.85, 1.4 }, { "rbxassetid://9113442172", 0.07, 0.19, 0.75 } },
	hard = { { "rbxassetid://9113441984", 0.9, 1.6, 0.8 } }, -- the crack of a hard break
	[Pool.WALL] = { { "rbxassetid://9113440927", 0.185, 0.55, 1.3 } },
	[Pool.HOLE] = { { "rbxassetid://9113442163", 0.222, 0.85, 1.6 } },
}
Sounds.HARD = 13 -- a hit from here on is `hard`
local FULL, LEAST = 9, 0.25 -- as loud as it gets; softer than this nobody hears
local TWICE = 3 -- how often the same knock can sound at the same time

local tables = {} -- [cloth] = { [kind] = { list, next }, first = one of them }
function Sounds.ready(cloth)
	local voices = tables[cloth]
	if voices and voices.first.Parent == cloth then return voices end -- (a table far away can go and come back without them)
	voices = {}
	for kind, list in pairs(Sounds.LIST) do
		local all = {}
		for turn = 1, TWICE do
			for _, k in ipairs(list) do
				local s = Instance.new("Sound")
				s.Name = "Bolas"
				s.SoundId = k[1]
				s.PlaybackRegionsEnabled = true
				s.PlaybackRegion = NumberRange.new(k[2], k[3])
				s.RollOffMode = Enum.RollOffMode.InverseTapered
				s.RollOffMinDistance, s.RollOffMaxDistance = 12, 70
				s.Parent = cloth
				voices.first = s
				table.insert(all, { sound = s, volume = k[4] })
			end
			if kind == "hard" and turn == 1 then break end
		end
		voices[kind] = { list = all, next = 1 }
	end
	tables[cloth] = voices
	return voices
end
function Sounds.knock(cloth, kind, force)
	if force < LEAST then return end
	if kind == Pool.HIT and force > Sounds.HARD then kind = "hard" end
	local v = Sounds.ready(cloth)[kind]
	if not v then return end
	local one = v.list[v.next]
	v.next = v.next % #v.list + 1
	one.sound.Volume = one.volume * math.clamp(force / FULL, 0.06, 1)
	one.sound.PlaybackSpeed = 0.94 + 0.12 * math.random()
	one.sound:Play()
end

return Sounds
