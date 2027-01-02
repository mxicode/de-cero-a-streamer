--[[
  The shapes of the plaza (forja/build.sh made them) and how one puts them down.
  X.put(parent, name, place, options) -> model. Things that stand in one place only are made around the middle of the plaza (X.HERE),
  the others around their own foot and looking north.
]]
return function(X)
	local K, roblox = X.K, X.roblox
	local fs = require("@lune/fs")
	local V3 = roblox.Vector3.new
	local made, n = {}, 0
	for i = 0, 5 do
		local path = "map-edits/022_plaza/forja/build/plaza_" .. i .. ".rbxm"
		assert(fs.isFile(path), "first run map-edits/022_plaza/forja/build.sh")
		for _, m in roblox.deserializeModel(fs.readFile(path))[1]:GetChildren() do made[m.Name] = m n += 1 end
	end
	assert(n == 75, "shapes: " .. n)
	X.made = made
	X.HERE = roblox.CFrame.new(670, 0, 200)
	X.count = {}
	-- scale = all of it bigger, colors = { part = color }, group = collision group, into = true: the parts go straight into the parent
	function X.put(parent, name, T, o)
		o = o or {}
		local from = assert(made[name], "build.sh did not make " .. name)
		X.count[name] = (X.count[name] or 0) + 1
		local s = o.scale or 1
		local m = o.into and parent or K.model(parent, o.name or name)
		for _, p in from:GetChildren() do
			local q = p:Clone()
			if s ~= 1 then
				q.Size = p.Size * s
				q.CFrame = T * (p.CFrame - p.CFrame.Position + p.CFrame.Position * s)
			else
				q.CFrame = T * p.CFrame
			end
			if o.colors and o.colors[p.Name] then q.Color = o.colors[p.Name] end
			if o.group then q.CollisionGroup = o.group end
			if o.loose then q.CanCollide = false q.CanQuery = false end
			q.CanTouch = false
			q.Parent = m
			K.touch(q, "new")
		end
		return m
	end
end
