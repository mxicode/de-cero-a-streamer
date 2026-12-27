-- Edit 011: takes the rock ridge off the drag strip's return lane. It was a leftover slab of an old mountain (rock and
-- ground, 356 x 44 studs, 33 to 66 studs tall, cliffs on all sides) standing on the first 350 studs of the lane, on the
-- results board and on the concrete walls between the lane and the strip. Only rock and ground inside this box go; the
-- sand of the dunes next to it stays. The flat ground part (Map.Ground.Ground_LosMochis, top at y 0) lies underneath.
return {
	box = { 312, 676, 0, 80, 308, 360 },          -- x from, to; y from, to; z from, to (studs)
	clear = { Rock = true, Ground = true },
	expected = { Rock = 9598, Ground = 2666 },    -- voxels

	-- The "ENTRADA" sign at the end of the lane was held up by the cliff alone, 4.4 studs over the lane, and its arrow
	-- pointed away from the entrance (left, for who comes back along the lane). It gets a post like the other sign's and
	-- stands beside the lane.
	sign = function(map, CFrame, Vector3)
		local lane = map:FindFirstChild("LosMochis_v4"):FindFirstChild("10_Arrancones"):FindFirstChild("ArranconesPro"):FindFirstChild("Regreso")
		local sign, post = lane:FindFirstChild("LetreroRegreso2"), lane:FindFirstChild("PosteLetreroRegreso")
		local label = sign:FindFirstChildOfClass("SurfaceGui"):FindFirstChildOfClass("TextLabel")
		assert(label.Text == "ENTRADA →" and not lane:FindFirstChild("PosteLetreroRegreso2"), "the sign is not as expected (already done?)")
		assert((sign.CFrame.Position - Vector3.new(318, 6, 336.6)).Magnitude < 0.01, "the sign is not where expected")
		local at = Vector3.new(326, 6, 342)
		sign.CFrame = sign.CFrame - sign.CFrame.Position + at
		label.Text = "← ENTRADA"
		local new = post:Clone()
		new.Name = "PosteLetreroRegreso2"
		new.Size = Vector3.new(0.5, 5, 1)
		new.CFrame = post.CFrame - post.CFrame.Position + Vector3.new(at.X, 2.5, at.Z)
		new.Parent = lane
		return sign:GetFullName(), new:GetFullName()
	end,
}
