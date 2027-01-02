--[[
  DE CERO A STREAMER - Michelabs, Clamatos & Wings and the carts of the plaza (server): eat and drink on stream
  At the tills (tag "Comida", attribute Menu) one orders from the menu in Shared/Stores/Goods. It is in the hand for a while,
  and for some minutes more people watch (Streaming, action "antojo"). The window is Comida in src/client.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Goods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores"):WaitForChild("Goods"))

local TAG = "Comida"
local REACH = 24
local SIPS, EVERY = 5, 4.5 -- so many times to the mouth, so many seconds apart

local remote = Instance.new("RemoteFunction")
remote.Name = "ComidaRemote"
remote.Parent = ReplicatedStorage

local function call(name, ...)
	local f = ServerStorage:FindFirstChild(name)
	if not f then return nil end
	local args = table.pack(...)
	local ok, r = pcall(function() return f:Invoke(table.unpack(args, 1, args.n)) end)
	if ok then return r end
	return nil
end

local function hook(part)
	if not part:IsA("BasePart") or part:FindFirstChild("PromptComida") then return end
	local menu = Goods.MENUS[part:GetAttribute("Menu")]
	if not menu then return end
	local p = Instance.new("ProximityPrompt")
	p.Name = "PromptComida"
	p.ObjectText = menu.name
	p.ActionText = "Pedir algo"
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 11
	p.RequiresLineOfSight = false
	p.Parent = part
end
for _, p in ipairs(CollectionService:GetTagged(TAG)) do hook(p) end
CollectionService:GetInstanceAddedSignal(TAG):Connect(hook)

local function near(player, menu)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	for _, p in ipairs(CollectionService:GetTagged(TAG)) do
		if p:IsA("BasePart") and p:GetAttribute("Menu") == menu and (p.Position - root.Position).Magnitude < REACH then return true end
	end
	return false
end

---------------------------------------------------------------------
-- What one holds in the hand: a glass that gets empty, a plate with less and less on it, corn on a stick, a bag of churros
---------------------------------------------------------------------
local function piece(model, name, shape, size, color, material, at, base)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size, p.Color, p.Material = name, shape, size, color, material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow, p.Anchored = false, false, false, true, false, false
	p.Parent = model
	if base then
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = base, p, at
		w.Parent = p
	end
	return p
end
local STAND = CFrame.Angles(0, 0, math.pi / 2) -- (a cylinder lies along x)
local CYL, BALL, BLOCK = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
local function glass(model, item)
	local base = piece(model, "Vaso", CYL, Vector3.new(1.15, 0.66, 0.66), Color3.fromRGB(226, 240, 248), Enum.Material.Glass)
	base.Transparency = 0.55
	local drink = piece(model, "Bebida", CYL, Vector3.new(0.95, 0.56, 0.56), item.color, nil, CFrame.new(-0.05, 0, 0), base)
	piece(model, "Escarchado", CYL, Vector3.new(0.1, 0.72, 0.72), Color3.fromRGB(176, 40, 26), nil, CFrame.new(0.55, 0, 0), base)
	piece(model, "Popote", CYL, Vector3.new(0.9, 0.09, 0.09), Color3.fromRGB(250, 250, 250), nil, CFrame.new(0.62, 0.1, 0.12) * CFrame.Angles(0, 0.2, 0.16), base)
	piece(model, "Limon", BALL, Vector3.new(0.26, 0.26, 0.26), Color3.fromRGB(150, 210, 60), nil, CFrame.new(0.58, -0.28, 0.12), base)
	return base, STAND * CFrame.new(0.25, 0, 0), function(left)
		local high = 0.95 * left
		drink.Size = Vector3.new(math.max(high, 0.05), 0.56, 0.56)
		local w = drink:FindFirstChildOfClass("Weld")
		if w then w.C0 = CFrame.new(-0.525 + math.max(high, 0.05) / 2, 0, 0) end
	end
end
local function plate(model, item)
	local base = piece(model, "Plato", CYL, Vector3.new(0.12, 1.7, 1.7), Color3.fromRGB(244, 244, 240))
	local food = {}
	for i = 1, SIPS do
		local a = i * math.pi * 2 / SIPS
		food[i] = piece(model, "Bocado", i % 2 == 0 and BALL or BLOCK, Vector3.new(0.4, 0.42, 0.42), item.color:Lerp(Color3.new(1, 1, 1), (i % 3) * 0.08), nil,
			CFrame.new(0.22, math.cos(a) * 0.42, math.sin(a) * 0.42) * CFrame.Angles(a, 0.4, 0), base)
	end
	piece(model, "Salsa", CYL, Vector3.new(0.2, 0.36, 0.36), Color3.fromRGB(190, 40, 24), nil, CFrame.new(0.14, 0, 0), base)
	return base, STAND * CFrame.new(0.1, -0.25, 0), function(left)
		for i, p in ipairs(food) do if i > math.ceil(left * SIPS - 0.01) and p.Parent then p:Destroy() end end
	end
end

local function corn(model, item)
	local base = piece(model, "Palito", CYL, Vector3.new(1, 0.13, 0.13), Color3.fromRGB(214, 178, 122), Enum.Material.Wood)
	piece(model, "Olote", CYL, Vector3.new(1.3, 0.28, 0.28), Color3.fromRGB(246, 232, 178), nil, CFrame.new(1, 0, 0), base)
	local grains = piece(model, "Granos", CYL, Vector3.new(1.24, 0.52, 0.52), item.color, nil, CFrame.new(1, 0, 0), base)
	local cream = piece(model, "Crema", CYL, Vector3.new(0.8, 0.56, 0.56), Color3.fromRGB(252, 250, 240), nil, CFrame.new(1, 0, 0), base)
	local chili = piece(model, "Chilito", CYL, Vector3.new(0.3, 0.58, 0.58), Color3.fromRGB(198, 50, 26), nil, CFrame.new(1, 0, 0), base)
	local function high(p, from, to) -- (eaten from the top)
		p.Size = Vector3.new(math.max(to - from, 0.05), p.Size.Y, p.Size.Z)
		p.Transparency = to > from and 0 or 1
		local w = p:FindFirstChildOfClass("Weld")
		if w then w.C0 = CFrame.new((from + math.max(to, from + 0.05)) / 2, 0, 0) end
	end
	local function eat(left)
		local top = 0.38 + 1.24 * left
		high(grains, 0.38, top) high(cream, 0.58, math.min(1.4, top)) high(chili, 0.86, math.min(1.16, top))
	end
	eat(1)
	return base, STAND * CFrame.new(0.1, 0, 0), eat
end
local function churros(model, item)
	local base = piece(model, "Bolsita", CYL, Vector3.new(0.9, 0.62, 0.62), Color3.fromRGB(240, 226, 196))
	local sticks = {}
	for i = 1, 3 do
		local a = i * math.pi * 2 / 3
		local way = CFrame.new(0.55, math.cos(a) * 0.15, math.sin(a) * 0.15) * CFrame.Angles(0, -math.sin(a) * 0.12, math.cos(a) * 0.12)
		sticks[i] = { p = piece(model, "Churro", CYL, Vector3.new(1.3, 0.2, 0.2), item.color, nil, way, base), way = way }
	end
	return base, STAND * CFrame.new(0.2, 0, 0), function(left) -- (one after the other)
		for i, s in ipairs(sticks) do
			local rest = math.clamp(left * 3 - (i - 1), 0, 1)
			if rest < 0.05 then s.p:Destroy() elseif s.p.Parent then
				s.p.Size = Vector3.new(0.5 + 0.8 * rest, 0.2, 0.2)
				local w = s.p:FindFirstChildOfClass("Weld")
				if w then w.C0 = s.way * CFrame.new(-0.4 * (1 - rest), 0, 0) end
			end
		end
	end
end
local PROPS = { vaso = glass, plato = plate, elote = corn, churros = churros }

local holding = {} -- [player] = function that takes it away
local function hold(player, item)
	if holding[player] then holding[player]() end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	if not hum or not hand or hum.Health <= 0 or hum.SeatPart then return end
	local model = Instance.new("Model")
	model.Name = "Antojo"
	local base, turn, eat = (PROPS[item.prop] or plate)(model, item)
	local grip = hand:FindFirstChild("RightGripAttachment")
	local w = Instance.new("Weld")
	w.Name = "EnLaMano"
	w.Part0, w.Part1 = hand, base
	w.C0 = (grip and grip.CFrame or CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0)) * turn
	w.Parent = base
	model.Parent = char

	-- the arm: the avatar's own way of holding a tool, and up to the mouth now and then
	local track, reach
	pcall(function()
		local animate = char:FindFirstChild("Animate")
		local set = animate and animate:FindFirstChild("toolnone")
		local anim = set and set:FindFirstChildOfClass("Animation")
		if not anim then
			anim = Instance.new("Animation")
			anim.AnimationId = hum.RigType == Enum.HumanoidRigType.R15 and "rbxassetid://507768375" or "rbxassetid://182393478"
		end
		track = hum:FindFirstChildOfClass("Animator"):LoadAnimation(anim)
		track.Priority, track.Looped = Enum.AnimationPriority.Action, true
		track:Play(0.25)
	end)
	pcall(function()
		local head, arm = char:FindFirstChild("Head"), char:FindFirstChild("RightUpperArm")
		if not head or not arm then return end
		local mouth = Instance.new("Attachment")
		mouth.Name, mouth.CFrame = "Boca", CFrame.new(0.2 * head.Size.X, -0.45 * head.Size.Y, -0.5 * head.Size.Z - 0.75)
		mouth.Parent = head
		reach = Instance.new("IKControl")
		reach.Name, reach.Type, reach.Weight, reach.SmoothTime = "Trago", Enum.IKControlType.Position, 0, 0.12
		reach.ChainRoot, reach.EndEffector, reach.Target = arm, hand, mouth
		reach.Parent = hum
	end)
	local gone, seat = false, nil
	local function away()
		if gone then return end
		gone = true
		if holding[player] == away then holding[player] = nil end
		if seat then seat:Disconnect() end
		pcall(function() if track then track:Stop(0.2) track:Destroy() end end)
		pcall(function() if reach then reach.Target:Destroy() reach:Destroy() end end)
		model:Destroy()
	end
	holding[player] = away
	seat = hum:GetPropertyChangedSignal("SeatPart"):Connect(function() if hum.SeatPart then away() end end)
	task.spawn(function()
		for i = 1, SIPS do
			task.wait(i == 1 and 1.5 or EVERY - 1.4)
			if gone or not model.Parent then return away() end
			if reach then TweenService:Create(reach, TweenInfo.new(0.35), { Weight = 1 }):Play() end
			task.wait(0.8)
			if gone then return end
			eat(1 - i / SIPS)
			task.wait(0.25)
			if gone then return end
			if reach then TweenService:Create(reach, TweenInfo.new(0.35), { Weight = 0 }):Play() end
		end
		task.wait(1.2)
		away()
	end)
end

---------------------------------------------------------------------
-- Ordering
---------------------------------------------------------------------
local busy = {}
local function order(player, menuId, itemId)
	local menu = type(menuId) == "string" and Goods.MENUS[menuId]
	local item
	for _, i in ipairs(menu and menu.items or {}) do if i.id == itemId then item = i end end
	if not item then return { ok = false, msg = "Eso no está en el menú" } end
	if not near(player, menuId) then return { ok = false, msg = "Acércate a la caja" } end
	local cash = call("Economia", "get", player)
	if not cash then return { ok = false, msg = "Tu partida todavía se está cargando. Intenta en un momento." } end
	if cash < item.price then return { ok = false, msg = "Te faltan " .. Goods.money(item.price - cash), cash = cash } end
	if not call("Economia", "spend", player, item.price) then return { ok = false, msg = "No se pudo cobrar. Intenta otra vez.", cash = cash } end
	hold(player, item)
	local seen = call("Streaming", "antojo", player, { nombre = item.name, icono = item.icon, crowd = item.crowd, segundos = item.seconds })
	return { ok = true, cash = cash - item.price, msg = seen and "¡Provecho! El chat ya te está viendo comer." or "¡Provecho! (Sin celular nadie te ve: pasa por Cell Connect.)" }
end
remote.OnServerInvoke = function(player, action, menuId, itemId)
	if busy[player] then return nil end
	busy[player] = true
	local ok, r = pcall(function()
		if action == "ver" then return { cash = call("Economia", "get", player) or 0 }
		elseif action == "pedir" then return order(player, menuId, itemId) end
		return nil
	end)
	busy[player] = nil
	if not ok then warn("[Comida] " .. tostring(r)) return nil end
	return r
end
Players.PlayerRemoving:Connect(function(player)
	busy[player] = nil
	if holding[player] then holding[player]() end
end)
