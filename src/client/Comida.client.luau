--[[
  DE CERO A STREAMER - The menus of Michelabs, Clamatos & Wings and the carts of the plaza (client)
  It opens at the tills (tag "Comida", attribute Menu). Prices and what each thing does: Shared/Stores/Goods; paying and
  what one holds in the hand: src/server/Comida.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Stores = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stores")
local Goods, W = require(Stores:WaitForChild("Goods")), require(Stores:WaitForChild("Window"))
local remote = ReplicatedStorage:WaitForChild("ComidaRemote", 60)
if not remote then return end

local windows, waiting = {}, false
local function build(id)
	local menu = Goods.MENUS[id]
	local w = W.new({ name = "Menu_" .. id, title = menu.name, color = menu.color, w = 760, h = 112 + 184 * math.ceil(#menu.items / 3), logo = 280, feria = true, foot = true })
	local cash, buttons = 0, {}
	local function draw()
		w:cash(cash)
		for i, b in ipairs(buttons) do b.BackgroundColor3 = cash >= menu.items[i].price and W.GREEN or Color3.fromRGB(70, 74, 86) end
	end
	for i, item in ipairs(menu.items) do
		local card = W.box(w.body, item.id, 12 + ((i - 1) % 3) * 248, 4 + math.floor((i - 1) / 3) * 184, 240, 176, W.CARD, 12)
		W.text(card, "Icono", item.icon, 10, 8, 66, 66, 48, W.WHITE, "c")
		W.text(card, "Nombre", item.name, 82, 10, 150, 46, 18, W.WHITE, "l", Enum.Font.GothamBlack)
		W.text(card, "Efecto", string.format("+%d%% de gente · %d min", math.floor(item.crowd * 100 - 99.5), item.seconds / 60), 12, 84, 216, 24, 14, W.AMBER, "c")
		buttons[i] = W.button(card, "Pedir", Goods.money(item.price), 12, 116, 216, 48, W.GREEN, nil, 19)
		W.twoTaps(buttons[i], "¿SÍ? " .. Goods.money(item.price), function()
			if waiting then return end
			waiting = true
			local ok, r = pcall(function() return remote:InvokeServer("pedir", id, item.id) end)
			waiting = false
			if not ok or type(r) ~= "table" then w:say("No hay señal con la caja. Intenta otra vez.", W.AMBER) return end
			cash = r.cash or cash
			w:say(r.msg, r.ok and W.GREEN or W.AMBER)
			draw()
			if r.ok then task.delay(0.8, function() w:close() end) end
		end)
	end
	windows[id] = w
	function w.show()
		w:say("Comer en vivo trae más gente a tu stream.")
		draw()
		task.spawn(function()
			local ok, r = pcall(function() return remote:InvokeServer("ver") end)
			if ok and type(r) == "table" then cash = r.cash draw() end
		end)
	end
	return w
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local part = prompt.Parent
	if prompt.Name ~= "PromptComida" or not part or not CollectionService:HasTag(part, "Comida") then return end
	local id = part:GetAttribute("Menu")
	if not Goods.MENUS[id] then return end
	local w = windows[id] or build(id)
	if w:open() then w.show() elseif W.seated() then W.hint("Bájate para pedir") end
end)
