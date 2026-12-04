-- Torre San Bernardo elevator: lobby <-> rooftop
local model = script.Parent
local lobby = model:WaitForChild("ElevadorLobby")
local roof = model:WaitForChild("ElevadorRoof")
local function hook(part, target, text)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = text
	pp.ObjectText = "Elevador"
	pp.HoldDuration = 0.4
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Parent = part
	pp.Triggered:Connect(function(player)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Sit or hum.Health <= 0 then return end
		char:PivotTo(CFrame.new(target.Position + Vector3.new(0, 4, 0)))
	end)
end
hook(lobby, roof, "Subir a la azotea")
hook(roof, lobby, "Bajar al lobby")
