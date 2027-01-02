-- Real hair and hats in every car with a roof: does everything one wears on the head stay on, and does it fit under the roof?
-- The most liked ones of Roblox's own catalog, each on a real avatar, seated by the game's own `Cabin`.
--   pack.py hair.luau [MANY=30] [CARS=Toro,Pony]        MANY = how many of each kind
local Cabin = require(RS.Shared.Vehicle.Cabin)
local Avatar = game:GetService("AvatarEditorService")
local many = tonumber(OPT.MANY or "30")
local bad = 0
local function check(ok, text) if not ok then bad += 1 print("   !!! " .. text) end end

local items = { { 0, "(bald)", "none" } }
for _, kind in { "HairAccessory", "Hat" } do
	local p = CatalogSearchParams.new()
	p.AssetTypes = { Enum.AvatarAssetType[kind] }
	p.SortType = Enum.CatalogSortType.MostFavorited
	local ok, pages = pcall(function() return Avatar:SearchCatalog(p) end)
	if not ok then print("no catalog: " .. tostring(pages)) continue end
	for i, it in pages:GetCurrentPage() do if i <= many then table.insert(items, { it.Id, it.Name, kind }) end end
end

-- the people, standing in the world with what they wear in its place
local people = {}
for i, it in items do
	local d = Instance.new("HumanoidDescription")
	if it[3] == "HairAccessory" then d.HairAccessory = tostring(it[1]) elseif it[3] == "Hat" then d.HatAccessory = tostring(it[1]) end
	local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) end)
	if not ok then print("not loaded: " .. it[2]) continue end
	m.Name = "P" .. i
	for _, s in m:GetDescendants() do if s:IsA("LuaSourceContainer") then s:Destroy() end end
	m:PivotTo(CFrame.new(i * 8, 300, 0))
	m.Parent = workspace
	local head, a = m.Head, m:FindFirstChildOfClass("Accessory")
	local h = a and a:FindFirstChild("Handle")
	local at = h and head.CFrame:ToObjectSpace(h.CFrame)
	local function reach(v) return math.abs(at.RightVector[v]) * h.Size.X / 2 + math.abs(at.UpVector[v]) * h.Size.Y / 2 + math.abs(at.LookVector[v]) * h.Size.Z / 2 end
	table.insert(people, { m = m, name = it[2], kind = it[3], handle = h, top = at and at.Y + reach("Y") or head.Size.Y / 2, over = at and at.Y + reach("Y") - head.Size.Y / 2 or 0, head = head })
end
print(#people - 1 .. " kinds of hair and hats")

local function joint(m, name)
	for _, d in m:GetDescendants() do if d.Name == name and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then return d end end
end
local KINDS = string.split(OPT.CARS or "Toro,Pony,Resortera,RazerXP,OldPickup,MamalonaUsada,Renta_Razer,Renta_Canam,Renta_Arenero", ",") -- (OldPickup = the Raptor, as its model is called)
local SX, LANE = World.at("strip", 0, 389)
local shows, rows, hidden = {}, {}, 0
for k, kind in KINDS do
	local model = World.make(kind, 330 + SX, LANE, -math.pi / 2)
	local chassis = model.Chassis
	local room = Cabin.Rooms[model:GetAttribute("VehicleKey") or model:GetAttribute("RentalKind")]
	if not room then check(false, kind .. " has no room") continue end
	local first = model.Seat
	first.Name = "SeatOfTheCar"
	for p, who in people do
		-- (a copy sits down, on a copy of the seat: in here a seat stays taken for good)
		local m = who.m:Clone()
		m.Parent = workspace
		local hum = m:FindFirstChildOfClass("Humanoid")
		local handle = who.handle and m:FindFirstChildOfClass("Accessory").Handle
		local seat = first:Clone()
		seat.Anchored, seat.Name, seat.CFrame, seat.Parent = true, "Seat", first.CFrame, model
		local crew = Cabin.new(model, { chassis = chassis })
		seat:Sit(hum)
		if hum.SeatPart ~= seat then check(false, who.name .. " could not sit in the " .. kind) m:Destroy() seat:Destroy() continue end
		for _ = 1, 40 do crew:pose(1 / 30, { steer = 0, side = 0, push = 0 }) end
		local at = chassis.CFrame:ToObjectSpace(m.HumanoidRootPart.CFrame)
		for _, n in { "Root", "Waist", "Neck" } do local j = joint(m, n) at = at * j.C0 * j.Transform * j.C1:Inverse() end
		local out = (at * Vector3.new(0, who.top, 0)).Y - room.roof
		local bare = (at * Vector3.new(0, who.head.Size.Y / 2, 0)).Y - room.roof
		if handle and handle.LocalTransparencyModifier > 0 then hidden += 1 end
		check(bare < 0, string.format("%s: the head itself is %.2f over the roof of the %s", who.name, bare, kind))
		rows[p] = rows[p] or {}
		rows[p][k] = { out, bare }
		if out > 0 then shows[p] = math.max(shows[p] or 0, out) end
		crew:free()
		m:Destroy()
		seat:Destroy()
	end
	model:Destroy()
end
print("how far the top of it is from the roof (- = under it): " .. table.concat(KINDS, " "))
for p, who in people do
	local t = {}
	for k in KINDS do t[k] = rows[p] and rows[p][k] and string.format("%5.2f", rows[p][k][1]) or "  -  " end
	print(string.format("%-34s %s over the head %4.2f | %s%s", string.sub(who.name, 1, 34), who.kind == "Hat" and "hat " or "hair", who.over, table.concat(t, " "), shows[p] and "   <- comes through" or ""))
end
local n = 0 for _ in shows do n += 1 end
print(string.format("%d of %d come through a roof somewhere; not drawn: %d times", n, #people - 1, hidden))
check(hidden == 0, "somebody sits there without their hair or hat")
print(bad == 0 and "RESULT: OK" or "RESULT: " .. bad .. " PROBLEMS")
