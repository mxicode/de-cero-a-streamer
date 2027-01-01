--[[
  DE CERO A STREAMER - Noise: what a day at the races sounds like (client; the horse track and the drag strip)
  The bell, the doors, the bugle, the start lights, the people, the band, the sonidero. Recordings from Roblox's licensed library:
  Pro Sound Effects, and for the music and the bugle APM. How they were chosen: "Sounds" in the README of the tests
  (map-edits/driving-tests).

    Noise.fetch()                          loads what has to be there when the bell rings; Noise.fetch(Noise.STRIP) = at the drag strip
    local s = Noise.at(parent, "bell")     a sound that sits on `parent` (a part or an attachment); s:play(volume, speed)
    local s = Noise.at(parent, "roar")     one that goes on and on: s:set(volume) in every frame, 0 = silent
    s:stop(seconds)                        fades out
]]
local TweenService = game:GetService("TweenService")

local Noise = {}
Noise.__index = Noise

local function id(n) return "rbxassetid://" .. n end
-- { recording, from, to (seconds), volume that makes it as loud as it should be next to a horse, heard fully up to, heard at all up to }
Noise.LIST = {
	bell = { id(9113084849), 0.78, 3.6, 1.0, 80, 950 },           -- an electric bell like the one of a starting gate
	open = { id(9116632786), 0.02, 1.5, 0.55, 26, 420 },          -- steel doors fly open
	shut = { id(9116875342), 0.25, 1.35, 1.7, 14, 130 },          -- the door behind the horse
	bugle = { id(1842306536), 0.26, 5.7, 0.42, 70, 460 },
	camera = { id(9113678227), 0.3, 0.72, 6, 30, 190 },
	cheer = { id(9119562527), 0.9, 15, 1.15, 70, 620 },           -- the line: everybody shouts
	murmur = { id(9112780027), 1, 54, 0.9, 42, 300, loop = true },
	roar = { id(9119562234), 1, 57, 0.8, 60, 560, loop = true },  -- while they run
	lamp = { id(9118145145), 0, 0.16, 1.1, 26, 150 },             -- a relay: one more lamp of the start lights
	green = { id(9120098454), 0, 0.3, 3.2, 30, 190 },             -- the big switch: the green one
}
-- shouts of somebody who is having a good time, all made equally loud
Noise.YELLS = {
	{ id(9116915273), 0, 1.45, 6.2 }, { id(9116915304), 1.38, 2.05, 2.1 }, { id(9116915304), 0.06, 1.02, 4.4 }, { id(9116915365), 0, 1.15, 7 }, { id(9116915547), 1.66, 3.6, 1.9 },
	{ id(9116915547), 0.05, 1.6, 4 }, { id(9116915548), 0, 1.5, 3.2 }, { id(9116915570), 0.05, 1.85, 2.2 }, { id(9116915685), 0, 1.05, 3.6 }, { id(9116915694), 0, 1.65, 4.2 },
}
-- the drag strip is louder: who whistles through their fingers, and who leans on the horn of a pickup
Noise.WHISTLES = { { id(9125998084), 0.06, 1.98, 1.33 }, { id(9119564320), 0.12, 1.9, 1.57 }, { id(9125997043), 0.02, 1.42, 1.39 } }
Noise.HORNS = { { id(9114075649), 0.46, 1.9, 0.4 }, { id(9114075665), 0.54, 1.74, 0.5 }, { id(9114075678), 0.98, 2.3, 0.65 } }
-- what the sonidero plays, { recording, seconds, volume }: everybody hears the same song at the same moment (server time)
Noise.SONIDERO = { { id(9048583138), 152, 0.25 }, { id(9048583816), 188, 0.25 }, { id(9048582071), 195, 0.32 }, { id(9048584259), 194, 0.26 } }
-- what the band plays, one after the other, with a pause
Noise.SONGS = { { id(1836888993), 0, 85, 0.36 }, { id(1840864850), 0, 42, 0.5 } }
Noise.PAUSE = 7

local function make(parent, what, name)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = what[1]
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(what[2], what[3])
	if what.loop then s.Looped, s.LoopRegion = true, NumberRange.new(what[2], what[3]) end
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = what[5] or 30, what[6] or 260
	s.Volume = 0
	s.Parent = parent
	return s
end

function Noise.at(parent, name)
	local what = type(name) == "table" and name or Noise.LIST[name]
	return setmetatable({ sound = make(parent, what, type(name) == "string" and name or "Grito"), what = what, turn = 0 }, Noise)
end
function Noise:play(volume, speed)
	self.turn += 1
	local s = self.sound
	s.Volume = self.what[4] * (volume or 1)
	s.PlaybackSpeed = speed or 1
	s:Play()
end
function Noise:set(volume)
	local s = self.sound
	local v = self.what[4] * volume
	if v < 0.01 then
		if s.Playing then s:Stop() end
		return
	end
	s.Volume = v
	if not s.Playing then
		s.TimePosition = self.what[2] + math.random() * (self.what[3] - self.what[2]) * 0.8
		s:Play()
	end
end
function Noise:stop(seconds)
	local s = self.sound
	if not s.Playing then return end
	self.turn += 1
	local my = self.turn
	TweenService:Create(s, TweenInfo.new(seconds or 0.4, Enum.EasingStyle.Linear), { Volume = 0 }):Play()
	task.delay(seconds or 0.4, function() if self.turn == my then s:Stop() end end)
end
function Noise:destroy() self.sound:Destroy() end

Noise.TRACK = { "bell", "open", "shut", "camera", "cheer", "roar", "murmur", "bugle" }
Noise.STRIP = { "lamp", "green", "camera", "cheer", "roar", "murmur" }
local fetched = {}
function Noise.fetch(names)
	names = names or Noise.TRACK
	if fetched[names] then return end
	local list, seen = {}, {}
	fetched[names] = list
	local function add(what)
		if seen[what[1]] then return end
		seen[what[1]] = true
		local s = Instance.new("Sound")
		s.SoundId = what[1]
		table.insert(list, s)
	end
	for _, name in ipairs(names) do add(Noise.LIST[name]) end
	for _, y in ipairs(Noise.YELLS) do add(y) end
	if names == Noise.STRIP then
		for _, group in ipairs({ Noise.WHISTLES, Noise.HORNS }) do for _, y in ipairs(group) do add(y) end end
	end
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end) end)
end

return Noise
