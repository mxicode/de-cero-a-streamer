-- Read-only: reports whether ZZ_ClaudeTest exists and the place version.
local p = workspace:FindFirstChild("ZZ_ClaudeTest")
print("PlaceVersion", game.PlaceVersion)
if p then
	print("found", p:GetFullName(), tostring(p.Position), p.Anchored, p.Transparency, p.CanCollide)
else
	print("ZZ_ClaudeTest not found")
end
