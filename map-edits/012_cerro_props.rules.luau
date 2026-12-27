-- Edit 012: the cactuses, lamp posts and benches on the Cerro de la Memoria join the collision group "PropsCalle", like
-- the lamp posts, benches and trees of the streets: vehicles pass through them, people on foot still bump into them
-- (see ColisionVehiculos). Before, a Razer climbing the hill stopped dead at a cactus or tipped over at a lamp post.
-- Nothing is moved. To undo: put the same parts back in the group "Default".
return function(map)
	local hill = map:FindFirstChild("LosMochis_v4"):FindFirstChild("9_Cerro")
	local kinds = { Cactus = { models = 8, parts = 24 }, Farol = { models = 5, parts = 10 }, Banca = { models = 4, parts = 16 } }
	local parts, found = {}, {}
	for _, m in hill:GetChildren() do
		if kinds[m.Name] then
			local f = found[m.Name] or { models = 0, parts = 0 }
			found[m.Name] = f
			f.models += 1
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then f.parts += 1 table.insert(parts, d) end
			end
		end
	end
	for name, want in kinds do
		local f = found[name]
		assert(f and f.models == want.models and f.parts == want.parts, `{name}: expected {want.models} with {want.parts} parts, found {f and f.models} with {f and f.parts}`)
	end
	return parts
end
