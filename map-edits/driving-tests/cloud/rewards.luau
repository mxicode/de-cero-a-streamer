-- Does the stream pay for what the player does with a car? The streaming script's own code watches the drives.
--   pack.py rewards.luau CARS=Toro,Moto
local client = World.client()
local text = SRC["src/place/ServerScriptService/Streaming.server.luau"]
local function cut(from, to)
	local a = assert(string.find(text, from, 1, true), from)
	local b = assert(string.find(text, to, a, true), to)
	return string.sub(text, a, b - 1)
end
MOCK.log = {}
SRC.watcher = table.concat({
	"local CollectionService = game:GetService('CollectionService') local NOW = 0 local L = MOCK.log",
	cut("local CONFIG = {", "\n}\n") .. "\n}",
	"local function hype(p, n, share, rep) table.insert(L, { 'hype', n * (rep or 1) }) return 1 end",
	"local function send(p, kind, d) table.insert(L, { kind, d and d.aire }) end",
	"local function donate(p, n, why) table.insert(L, { 'pays', math.floor(n), why }) return n end",
	cut("local function zoneFactor", "\n-----"), cut("local function zoneAt", "\n-----"), cut("local rayParams = RaycastParams.new()", "\n-----"),
	"MOCK.watch = { jumps = watchJumps, rest = watch, tick = function(t) NOW = t end }",
}, "\n")
World.run("watcher", RS)
local W = MOCK.watch
local s
local function fresh()
	s = { viewers = 10, hype = 0, enMision = false, zonas = {}, air = nil, idle = 0, lastSpeed = 0, donut = 0, topSpeedPaid = {}, seguidores = 100 }
	table.clear(MOCK.log)
end
local n = 0
local function eyes()
	n += 1
	if n % 3 == 0 then W.jumps(me, s) end
	if n % 15 == 0 then W.tick(World.clock) W.rest(me, s, 0.25) end
end
local function events()
	local out = {}
	for _, e in MOCK.log do
		if e[1] == "salto" then table.insert(out, "JUMP " .. tostring(e[2]) .. " s")
		elseif e[1] == "pays" then table.insert(out, "$" .. e[2] .. " (" .. e[3] .. ")")
		elseif e[1] ~= "hype" and e[1] ~= "grabar" then table.insert(out, e[1]) end
	end
	return #out > 0 and table.concat(out, ", ") or "nothing"
end
for _, kind in string.split(OPT.CARS or "Toro", ",") do
	local line = { "== " .. kind }
	for _, name in { "McAllen", "Mochis", "Jump", "BigRamp", "Motocross" } do
		local route = World.ROUTES[name]
		local a, b = route.pts[1], route.pts[2]
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
		local model = World.make(kind, a[1], a[2], math.atan2(-d.X, -d.Z))
		World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
		fresh()
		World.follow(client, route, 1 / 60, eyes, 32)
		table.insert(line, "   " .. name .. ": " .. events())
		World.stand(me) for _ = 1, 20 do World.step(1 / 60) end
		World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
	end
	-- donuts on the arena floor: 10 seconds of gas + DERRAPE + full steering
	local model = World.make(kind, -872, 32, 0)
	World.sit(model) for _ = 1, 60 do World.step(1 / 60) end
	fresh()
	local spin, slow, count, c0, far = 0, 0, 0, model.Chassis.Position, 0
	for i = 1, 600 do
		World.pad(1, 1, 0, { "ButtonA" })
		World.step(1 / 60) eyes()
		if i > 90 then
			local w, v = math.abs(model.Chassis.AssemblyAngularVelocity.Y), (model.Chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			spin += w count += 1
			if not (w > 1.0 and v > 6) then slow += 1 end
			far = math.max(far, (model.Chassis.Position - c0).Magnitude)
		end
	end
	table.insert(line, string.format("   donuts: %s | turning %.1f rad/s, counts as a donut for the arena %.0f%% of the time, stays within %.0f studs", events(), spin / count, 100 - slow / count * 100, far))
	World.pad(0, 0, 0)
	World.stand(me) for _ = 1, 30 do World.step(1 / 60) end
	World.bodies[model] = nil model:Destroy() for _ = 1, 10 do World.step(1 / 60) end
	print(table.concat(line, "\n"))
end
