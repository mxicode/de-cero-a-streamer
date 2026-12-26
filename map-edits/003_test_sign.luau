-- Edit 003: visible test sign next to the lobby spawn, to check the pipeline end to end.
-- Adds Workspace.ZZ_PruebaPipeline (Model) with one anchored, non-colliding neon Part and a text label on both sides.
-- Placed 12 studs east of Spawn_Lobby (0, 0.5, 306), facing the spawn. Remove with 004 when done.
-- Usage: lune run map-edits/003_test_sign.luau <in.rbxl> <out.rbxl>
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, UDim2, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.UDim2, roblox.Enum
local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local ws = game:GetService("Workspace")
assert(ws:FindFirstChild("ZZ_PruebaPipeline") == nil, "test sign already exists")
local model = Instance.new("Model") model.Name = "ZZ_PruebaPipeline"
local sign = Instance.new("Part")
sign.Name = "Letrero"
sign.Size = Vector3.new(8, 4, 0.6)
sign.CFrame = CFrame.new(12, 4.5, 306) * CFrame.Angles(0, math.rad(90), 0) -- front faces -X, toward the spawn
sign.Anchored = true sign.CanCollide = false sign.CanTouch = false sign.CastShadow = false
sign.Material = Enum.Material.Neon
sign.Color = Color3.fromRGB(0, 200, 90)
sign.Parent = model
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Texto_" .. face.Name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(10, 10, 10)
	label.Text = "PRUEBA OK\npipeline"
	label.Parent = gui
	gui.Parent = sign
end
model.PrimaryPart = sign
model.Parent = ws
fs.writeFile(process.args[2], roblox.serializePlace(game))
print("added", model:GetFullName(), "at (12, 4.5, 306); saved", process.args[2])
