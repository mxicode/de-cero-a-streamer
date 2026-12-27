-- Builds the rig on every vehicle (dealer cars, rentals, moto) in a throwaway copy of the place, checks that nothing
-- shifts, and prints where every moving part goes in a few poses (to draw them outside Roblox).
local Rig = --[[module]] "src/shared/Vehicle/Rig.luau"
local PRINT_POSES = true --[[POSES]]
local vehicles = {}
for _, m in game:GetService("ServerStorage").Vehicles:GetChildren() do table.insert(vehicles, { m.Name, m }) end
for _, m in workspace:GetDescendants() do
	if m:IsA("Model") and m:GetAttribute("IsRentalDisplay") then table.insert(vehicles, { "Renta_" .. m:GetAttribute("RentalKind"), m }) end
end
local POSES = { { "rest", 0, 0, 0 }, { "bumpL", 0.5, 0.5, 0.6 }, { "droopR", -0.4, -0.5, 1.2 } }
local function num(x) return (string.format("%.4f", x):gsub("%.?0+$", "")) end
for _, e in vehicles do
	local car = e[2]:Clone()
	for _, d in car:GetDescendants() do if d:IsA("BaseScript") then d:Destroy() end end
	car.Parent = workspace
	local ch = car.Chassis
	local before = {}
	for _, d in car:GetDescendants() do if d:IsA("BasePart") then before[d] = ch.CFrame:ToObjectSpace(d.CFrame) end end
	local welds = 0 for _, d in car:GetDescendants() do if d:IsA("WeldConstraint") then welds += 1 end end
	Rig.build(car)
	local left = 0 for _, d in car:GetDescendants() do if d:IsA("WeldConstraint") then left += 1 end end
	local rig = Rig.open(car)
	if not rig then print("RIG FAILED", e[1]) continue end
	-- where does each joint hold its part, compared with where it was modelled?
	local worst, name, held = 0, "", {}
	local function place(j) return j.Part0 == ch and j.C0 * (j:IsA("Motor6D") and j.Transform or CFrame.identity) * j.C1:Inverse() end
	local folder = car[Rig.FolderName]
	for _, j in folder:GetChildren() do
		local at
		if j:IsA("Motor6D") then at = place(j) held[j.Part1] = at end
	end
	for _, j in folder:GetChildren() do if j:IsA("Weld") then held[j.Part1] = held[j.Part0] * j.C0 end end
	for part, at in held do
		if not before[part] then continue end -- (the rig adds balls of its own to some)
		local d = (at.Position - before[part].Position).Magnitude
		if d > worst then worst, name = d, part.Name end
	end
	local n, arms = 0, 0
	for _ in held do n += 1 end
	for _, w in rig.wheels do arms += #w.arms end
	local lay = {}
	for i, l in rig.layout do lay[i] = string.format("(%.3f %.3f %.3f r%.3f w%.2f %s)", l.x, l.y, l.z, l.radius, l.width, l.front and "F" or "R") end
	print(string.format("%-18s moving parts %d, motors %d, arms %d, welds %d -> %d, shifted by at most %.4f (%s), yaw %.2f deg", e[1], n, folder:GetAttribute("Joints"), arms, welds, left, worst, name, math.deg(car[Rig.FolderName]:GetAttribute("Yaw"))))
	print("   " .. table.concat(lay, " "))
	if PRINT_POSES then
		-- index parts like the exporter does (name + rest position)
		for _, pose in POSES do
			for i, w in rig.wheels do
				local sign = (w.center.X < 0) and 1 or -1
				if #rig.wheels == 2 then sign = 1 end
				w.lastRise = nil
				rig:pose(i, pose[2] * sign, w.front and pose[3] or 0, pose[4])
			end
			local out = {}
			local now = {}
			for _, j in folder:GetChildren() do if j:IsA("Motor6D") then now[j.Part1] = place(j) end end
			for _, j in folder:GetChildren() do if j:IsA("Weld") then now[j.Part1] = now[j.Part0] * j.C0 end end
			for part, at in now do
				if not before[part] then continue end
				local b = before[part].Position
				local c = { at:GetComponents() }
				for k, x in c do c[k] = num(x) end
				table.insert(out, part.Name .. "|" .. num(b.X) .. "," .. num(b.Y) .. "," .. num(b.Z) .. "|" .. table.concat(c, ","))
			end
			for k = 1, #out, 12 do print("POSE " .. e[1] .. " " .. pose[1] .. " " .. table.concat(out, ";", k, math.min(k + 11, #out))) end
		end
	end
	car:Destroy()
end
