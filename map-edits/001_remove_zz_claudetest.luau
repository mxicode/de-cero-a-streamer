-- Undo for 001: removes the ZZ_ClaudeTest marker part.
local p = workspace:FindFirstChild("ZZ_ClaudeTest")
if p then p:Destroy() print("removed ZZ_ClaudeTest") else print("nothing to remove") end
