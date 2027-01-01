-- May the game play the recordings it uses (vehicles, billar, both race tracks)? Every sound named in the shared modules inside a saved version of the place is
-- loaded by Roblox's engine; the ones it refuses come with the reason. Three made-up ones have to be refused, or the test
-- itself proves nothing.
--   ../../pipeline/luau_run.sh <place> <version|latest> recordings.luau        (on its own, without pack.py)
local folder = game:GetService("ReplicatedStorage").Shared
local MADE_UP = { ["999999999999123"] = true, ["123456789012"] = true, ["9114819130777"] = true }
-- (long numbers that are no sounds: those of the dice in Carrera/Pace and Gente/Gestos)
local DICE = { ["2147483646"] = true, ["2147483647"] = true }
local ids, from = {}, {}
for id in MADE_UP do table.insert(ids, id) from[id] = "made up" end
for _, m in folder:GetDescendants() do
	if m:IsA("ModuleScript") then
		for id in string.gmatch(m.Source, "rbxassetid://(%d+)") do
			if not from[id] then from[id] = m.Name table.insert(ids, id) end
		end
		for id in string.gmatch(m.Source, "[^%d%.]([1-9]%d%d%d%d%d%d%d%d%d+)[^%d%.]") do -- (no number of a sound starts with 0)
			if not from[id] and not DICE[id] then from[id] = m.Name table.insert(ids, id) end
		end
	end
end
local why = {}
game:GetService("LogService").MessageOut:Connect(function(text)
	local id = string.match(text, "rbxassetid://(%d+)")
	if id then why[id] = string.match(text, "%d: (.+)$") or text end
end)
local sounds = {}
for _, id in ids do
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Parent = workspace
	s:Play()
	sounds[id] = s
end
local t = os.clock()
repeat
	task.wait(0.5)
	local open = 0
	for _, id in ids do if not why[id] and not sounds[id].IsLoaded then open += 1 end end
until open == 0 or os.clock() - t > 25
local good, bad, wrong = 0, 0, 0
for _, id in ids do
	local s = sounds[id]
	local ok = s.IsLoaded and s.TimeLength > 0
	if MADE_UP[id] then
		if ok or not why[id] then wrong += 1 end
	elseif ok then good += 1
	else bad += 1 end
	print(string.format("%-16s %-8s %s", id, from[id], ok and string.format("loaded, %.1f s", s.TimeLength) or "NOT LOADED: " .. (why[id] or "no answer")))
end
print(string.format("%d of %d recordings loaded; made-up ones refused: %s", good, good + bad, wrong == 0 and "yes" or "NO, so this proves nothing"))
print((bad == 0 and wrong == 0) and "ALL FINE" or "PROBLEMS")
