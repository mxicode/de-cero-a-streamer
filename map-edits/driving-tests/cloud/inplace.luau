-- The scripts as they are inside an uploaded place (not the repo's): do all modules load, and do they prepare every vehicle?
--   ../../pipeline/luau_run.sh <place> <version|latest> inplace.luau        (on its own, without pack.py)
local shared = game:GetService("ReplicatedStorage").Shared
local folder = shared.Vehicle
local good, all = 0, 0
for _, m in shared:GetDescendants() do
	if m:IsA("ModuleScript") then
		all += 1
		local ok, err = pcall(require, m)
		if ok then good += 1 else print("FAILS: " .. m.Name .. ": " .. tostring(err)) end
	end
end
print(good .. " of " .. all .. " modules load")
local Setup, Rig = require(folder.Setup), require(folder.Rig)
local list = {}
for _, m in game:GetService("ServerStorage").Vehicles:GetChildren() do table.insert(list, m) end
for _, m in workspace:GetDescendants() do if m:IsA("Model") and m:GetAttribute("IsRentalDisplay") then table.insert(list, m) end end
for i, src in list do
	local car = src:Clone()
	for _, d in car:GetDescendants() do if d:IsA("BaseScript") then d:Destroy() end end
	car:SetAttribute("OwnerUserId", 1) car.Parent = workspace
	car:PivotTo(CFrame.new(i * 40, 500, 0))
	local t = os.clock()
	local ok, res = pcall(Setup.prepare, car)
	local ms = (os.clock() - t) * 1000
	local rig = Rig.open(car)
	local loose = 0 for _, d in car:GetDescendants() do if d:IsA("BasePart") and d.AssemblyRootPart ~= car.Chassis then loose += 1 end end
	print(string.format("%-22s prepared %s %s in %.0f ms, %d wheels, %d joints, %d loose parts", car.Name, tostring(ok), tostring(res), ms, rig and #rig.wheels or 0, car.Suspension:GetAttribute("Joints"), loose))
end
