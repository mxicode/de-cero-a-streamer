-- Write test: adds a harmless, invisible marker part to check whether
-- Luau Execution edits persist. Reversible: map-edits/001_remove_zz_claudetest.luau
local existing = workspace:FindFirstChild("ZZ_ClaudeTest")
if existing then
	print("already exists", existing:GetFullName())
else
	local p = Instance.new("Part")
	p.Name = "ZZ_ClaudeTest"
	p.Anchored = true
	p.Transparency = 1
	p.CanCollide = false
	p.Position = Vector3.new(0, 500, 0)
	p.Parent = workspace
	print("created", p:GetFullName(), tostring(p.Position))
end
print("PlaceVersion", game.PlaceVersion)
