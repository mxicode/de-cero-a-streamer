-- Into things at full speed: a wall, low walls, a slanted wall and a pole. How the nose goes, how far it is thrown back and
-- how soon it stands on its wheels again. Roblox's own physics does not run here: World.move works with the real mass, the
-- real center of mass and the real inertia of the model, so a model with its weight too high shows here (the horse's rider
-- sits high: before its weight went down into its feet a wall threw it back 20 studs).
--   pack.py walls.luau [CARS=Caballo,Moto]
local client = World.client()
local SX, LANE = World.at("strip", 0, 389)
local bad = 0
local function run(seconds, each) for i = 1, math.floor(seconds * 60 + 0.5) do World.step(1 / 60) if each and each(i / 60) then return i / 60 end end end
local function part(size, cf) local p = Instance.new("Part") p.Name, p.Anchored, p.Size, p.CFrame, p.Parent = "Pared", true, size, cf, workspace return p end
local function straight(wide, high, turn) return function(x) return part(Vector3.new(4, high, wide), CFrame.new(x + 2, high / 2, LANE) * CFrame.Angles(0, math.rad(turn or 0), 0)) end end
local THINGS = {
	{ "wall", straight(40, 14), 48 },
	{ "wall", straight(40, 14), 25 },
	{ "wall 2.4 high", straight(40, 2.4), 48 },
	{ "wall 3.6 high", straight(40, 3.6), 48 },
	{ "slanted wall", straight(60, 14, 45), 48 },
	{ "pole", function(x) return part(Vector3.new(2, 14, 2), CFrame.new(x + 1, 7, LANE + 0.3)) end, 48 },
}
for _, kind in string.split(OPT.CARS or "Caballo,Moto", ",") do
	print("==", kind)
	for _, thing in THINGS do
		local model = World.make(kind, 330 + SX, LANE, -math.pi / 2)
		local chassis = model.Chassis
		World.sit(model) run(1.2)
		local car = client.car()
		local sim = car.sim
		local x = chassis.Position.X + 130
		local wall = thing[2](x)
		World.key("W", true)
		local hit
		local low, high, rise, back, roll, upright, fast, first = 0, 0, 0, 0, 0, nil, 0, chassis.Position.Y
		run(9, function(t)
			-- (after the crash the thumb stays on the gas for another half second)
			World.key("W", if hit then t - hit < 0.5 else sim.forward <= thing[3] + 1)
			fast = math.max(fast, sim.forward)
			if not hit and car.crash > 8 then hit = t end
			if hit then
				local nose = math.deg(math.asin(chassis.CFrame.LookVector.Y))
				low, high = math.min(low, nose), math.max(high, nose)
				rise = math.max(rise, chassis.Position.Y - first)
				roll = math.max(roll, math.abs(math.deg(math.asin(math.clamp(chassis.CFrame.RightVector.Y, -1, 1)))))
				back = math.max(back, x - chassis.Position.X)
				if sim.grounded == #sim.wheels and math.abs(nose) < 8 then upright = upright or t - hit elseif math.abs(nose) > 15 then upright = nil end
				return t - hit > 2.5
			end
		end)
		World.release()
		if hit == nil then
			bad += 1
			print(string.format("   !!! %-13s at %.0f: never hit it (%.0f from it)", thing[1], fast, x - chassis.Position.X))
		else
			local ok = upright ~= nil and back < 12 and math.max(high, -low) < 60
			if not ok then bad += 1 end
			print(string.format("   %s%-13s at %.0f: nose %3.0f to %3.0f, leans %2.0f, goes up %.1f, thrown back %4.1f, on its feet after %s s", ok and "" or "!!! ", thing[1], fast, low, high, roll, rise, back, upright and string.format("%.1f", upright) or "-"))
		end
		wall:Destroy() World.release() World.bodies[model] = nil model:Destroy() run(0.8)
	end
end
print(bad == 0 and "ALL FINE" or (bad .. " PROBLEMS"))
