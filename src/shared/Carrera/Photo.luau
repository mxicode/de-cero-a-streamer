--[[
  DE CERO A STREAMER - Photo: the numbers of the photo finish from the sky (Carrera/Finish takes the picture with them)
  A camera hangs right over the finish line, so the line is a straight line from the top to the bottom of the screen and nobody
  looks further ahead than they were, whatever lane they run in. The race comes in from the right and the first nose on the line stops the clock.
  No Roblox service in here, so the tests can check every number.

    Photo.find(list, t) -> i, part         where a moment is in the way of somebody: list = { { t, far, ... }, ... }, one after the other.
                                           Between i and i + 1, `part` of the way (more than 1 = a little after the last one)
    Photo.far(one, t)                      studs from the start to its nose at that moment. one = { list, shift }
    Photo.plan(racers, long, most)         which moment is the picture. racers = { { me, list, cross = its official time or nil }, ... },
                                           all in seconds since MY green light; most = studs that fit behind the line
        -> { moment, mine, order = { racers in the picture, the first one first }, speed = of the first one }, and in every racer:
           at = when it was at the line (nil = not yet), place (nil = not yet), shift, gap = studs from the line to its nose in the
           picture, there = it is in the picture
    Photo.lead(speed), Photo.slow(real, moment, lead) -> t, done       slow motion, slower and slower until it stands still
    Photo.room(box) -> studs               how much fits between the line and the last tail; box = { W, H = the whole screen, top, bottom,
                                           right = the free part of it }, pixels
    Photo.high(box, wide, behind)          studs over the ground, as close as it gets: wide = studs across the lanes in the picture, behind =
                                           from the line to the last tail
    Photo.away(box, wide, high)            studs in front of the middle of the lanes, so that they are in the middle of the free part
]]
local Photo = {}

local clamp, min, max, tan, cos, atan, rad = math.clamp, math.min, math.max, math.tan, math.cos, math.atan, math.rad

Photo.Keep = 3          -- seconds of everybody's way before the line that are remembered
Photo.Drive = 0.35      -- seconds one still sees the race from behind the wheel once one is over the line
Photo.Wait = 0.5        -- and this much more, if somebody else's official time is on its way
Photo.Slow = 1.5        -- seconds of slow motion
Photo.Close = 1.0       -- seconds nobody says who won, when it was so close that one has to look twice
Photo.Hold = 1.9        -- seconds the picture stands with the names and the times
Photo.Clip = 30         -- seconds: Roblox ends every clip there
Photo.FOV = 50          -- degrees, from the top to the bottom of the screen
Photo.Tilt = rad(25)    -- it looks this far to the side instead of straight down: one sees the cars, not only their roofs
local LEAST, MOST = 3.4, 12     -- pixels per stud
local NAME = 104        -- pixels: the name behind a tail
local LATE = 0.5        -- seconds it may guess ahead

-- The clip of a race has to hold all of it, the picture at the end too. How many seconds before somebody's own green light does it
-- begin? slowest = seconds from the gas to the line for somebody who only holds the gas (Pace.lazy). One second to get going, one to spare
function Photo.before(slowest)
	return clamp(Photo.Clip - 2 - slowest - (Photo.Drive + Photo.Wait + Photo.Slow + Photo.Close + Photo.Hold), 1.8, 5)
end

---------------------------------------------------------------------
-- Somebody's way
---------------------------------------------------------------------
function Photo.find(list, t)
	local n = #list
	if n == 0 then return nil end
	if n == 1 or t <= list[1].t then return 1, 0 end
	local lo, hi = 1, n - 1
	while lo < hi do
		local mid = (lo + hi + 1) // 2
		if list[mid].t <= t then lo = mid else hi = mid - 1 end
	end
	local a, b = list[lo], list[lo + 1]
	local step = max(b.t - a.t, 1e-6)
	return lo, min((t - a.t) / step, 1 + LATE / step)
end

function Photo.far(one, t)
	local i, part = Photo.find(one.list, t - (one.shift or 0))
	if not i then return nil end
	local a, b = one.list[i], one.list[i + 1] or one.list[i]
	return a.far + (b.far - a.far) * part
end

-- when its nose was at the line, as this phone saw it. Not there yet: nil, and when it will be if it goes on like that
function Photo.crossing(list, long)
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		if a.far < long and b.far >= long then return a.t + (b.t - a.t) * (long - a.far) / (b.far - a.far) end
	end
	local n = #list
	if n < 2 or list[n].far >= long then return nil end
	local a, b = list[max(1, n - 4)], list[n]
	local speed = (b.far - a.far) / max(b.t - a.t, 1e-6)
	return nil, speed > 5 and b.t + (long - b.far) / speed or nil
end

---------------------------------------------------------------------
-- Which moment
---------------------------------------------------------------------
function Photo.plan(racers, long, most)
	local mine
	for _, r in ipairs(racers) do
		local seen, soon = Photo.crossing(r.list, long)
		-- the official time is right; where I saw it may be a moment old (a frame, or the way through the internet)
		r.shift = r.cross and (seen or soon) and r.cross - (seen or soon) or 0
		r.at = r.cross or seen
		if r.me then mine = r end
	end
	if not (mine and mine.at and #mine.list > 1) then return nil end
	-- the first one over the line, if I am in that picture too; or else the next one; or else I am alone in mine
	local moment = mine.at
	for _, r in ipairs(racers) do
		if r ~= mine and r.at and r.at < moment and #r.list > 1 and long - Photo.far(mine, r.at) <= most then moment = r.at end
		r.place = r.at and 1 or nil
		for _, q in ipairs(racers) do if r.at and q.at and q.at < r.at then r.place += 1 end end
	end
	local order = {}
	for _, r in ipairs(racers) do
		local far = Photo.far(r, moment)
		r.gap = far and long - far or nil
		r.there = far ~= nil and #r.list > 1 and r.gap > -1.5 and r.gap <= most
		if r.there then table.insert(order, r) end
	end
	table.sort(order, function(a, b) return a.gap < b.gap or (a.gap == b.gap and (a.lane or 0) < (b.lane or 0)) end)
	local first = order[1] or mine
	return { moment = moment, mine = mine, order = order, speed = (Photo.far(first, moment) - Photo.far(first, moment - 0.1)) / 0.1 }
end

---------------------------------------------------------------------
-- Slow motion
---------------------------------------------------------------------
function Photo.lead(speed) return clamp(40 / max(speed, 1), 0.28, 0.45) end
function Photo.slow(real, moment, lead)
	local u = clamp(real / Photo.Slow, 0, 1)
	return moment - lead * (1 - u) ^ 1.7, u >= 1
end

---------------------------------------------------------------------
-- Where the camera hangs
---------------------------------------------------------------------
local K = tan(rad(Photo.FOV / 2))
-- what shows at this height of the screen: how far from straight down (radians)
local function angle(box, y) return Photo.Tilt + atan((1 - y / (box.H / 2)) * K) end
-- and back: where something shows that is this many studs in front of a camera this high
local function height(box, far, high) return box.H / 2 * (1 - tan(atan(far / high) - Photo.Tilt) / K) end
-- pixels per stud at that height, seen from one stud over the ground
local function size(box, y)
	local a = angle(box, y)
	return box.H / 2 / K * cos(a) / cos(a - Photo.Tilt)
end
-- (the closest lane looks the biggest)
function Photo.room(box) return (box.right - box.W / 2 - NAME) / (LEAST * size(box, box.bottom) / size(box, (box.top + box.bottom) / 2)) end
function Photo.high(box, wide, behind)
	local across = wide / (tan(angle(box, box.top)) - tan(angle(box, box.bottom)))
	local along = behind * size(box, box.bottom) / max(box.right - box.W / 2 - NAME, 1)
	local middle = size(box, (box.top + box.bottom) / 2)
	return clamp(max(across, along), middle / MOST, middle / LEAST)
end
function Photo.away(box, wide, high)
	local a, b = -high, high * 2
	for _ = 1, 24 do
		local away = (a + b) / 2
		if height(box, away - wide / 2, high) + height(box, away + wide / 2, high) > box.top + box.bottom then a = away else b = away end
	end
	return (a + b) / 2
end

return Photo
