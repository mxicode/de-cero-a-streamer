--[[
  Where the new jobs start: deliver phones for Cell Connect (the first job of a new player, on both sides) and classes at the
  Stream Studio. MissionSystem (src) knows what they are: a_cell, b_cell, a_mentor.
]]
return function(K, roblox)
	local pads = K.find("MissionPads")
	local like = pads:FindFirstChild("Pad_a_stream")
	for id, at in { a_cell = { -184, 0.7, -439.6 }, b_cell = { 459, 0.8, 48 }, a_mentor = { -276.4, 0.8, 279.6 } } do
		assert(not pads:FindFirstChild("Pad_" .. id), "there already")
		local p = like:Clone()
		p.Name = "Pad_" .. id
		p.CFrame = roblox.CFrame.new(at[1], at[2], at[3])
		p:SetAttribute("MissionId", id)
		p.Parent = pads
		K.touch(p, "new")
		assert(p:HasTag("MissionPad") and p:FindFirstChildWhichIsA("ProximityPrompt"), "pad without its tag")
	end
end
