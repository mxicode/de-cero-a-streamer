-- Edit 009: move the beer and taco stands (Carril_Caballos.Carpa_TACOS + Carpa_BEER) as one group from the south
-- fence of the horse track to the boxing arena's east wall. The group is turned 90 degrees so the stands' backs face
-- the arena wall (x = 56) and the counters face east into the horse track yard; taco stand north, beer stand south.
-- Old group footprint x 83..121, z 353..368; new footprint x 57..72, z 352..390 (1 stud off the arena wall).
return function(game, CFrame, Vector3)
	local cc
	for _, d in game:FindFirstChild("Workspace").Map:GetDescendants() do
		if d.Name == "15_Carril_Caballos" or d:GetFullName() == "Workspace.Map.LosMochis_v4.15_Carril_Caballos" then cc = d end
	end
	local tacos, beer = cc:FindFirstChild("Carpa_TACOS"), cc:FindFirstChild("Carpa_BEER")
	assert(tacos and beer, "stands not found")
	local parts = {}
	local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
	for _, m in { tacos, beer } do for _, d in m:GetDescendants() do if d:IsA("BasePart") then
		table.insert(parts, d)
		local p, s = d.CFrame.Position, d.Size
		x0 = math.min(x0, p.X - s.X / 2) x1 = math.max(x1, p.X + s.X / 2) z0 = math.min(z0, p.Z - s.Z / 2) z1 = math.max(z1, p.Z + s.Z / 2)
	end end end
	assert(#parts == 103, "expected 103 stand parts, found " .. #parts)
	assert(math.abs(x0 - 83) < 1 and math.abs(x1 - 121) < 1 and math.abs(z0 - 353) < 1 and math.abs(z1 - 368) < 1, "stands not where expected (already moved?)")
	local oldPivot = CFrame.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
	local newPivot = CFrame.new(57 + (z1 - z0) / 2, 0, 371) * CFrame.Angles(0, math.pi / 2, 0)
	local move = newPivot * oldPivot:Inverse()
	for _, d in parts do d.CFrame = move * d.CFrame end
	return { parts = #parts, oldBox = string.format("x %.1f..%.1f z %.1f..%.1f", x0, x1, z0, z1) }
end
