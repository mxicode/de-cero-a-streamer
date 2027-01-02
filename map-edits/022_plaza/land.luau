--[[
  The sand of the dunes El Ingenio goes down to the floor; the rock behind them (edit 015) stays as it is and stays closed down to the
  ground: where the sand lay under it or in it, there is rock now.
]]
local X0, X1, Z0, Z1 = 540, 896, 172, 384 -- from z 384 on it is the side of the return lane: untouched
return function(X)
	local t = X.ground
	local top = {}
	t:edit({ X0, X1, -24, 80, Z0, Z1 }, function(material, _, x, y, z)
		if material == "Rock" or material == "Ground" then
			local k = x * 4096 + z
			if not top[k] or y > top[k] then top[k] = y end
		end
	end)
	local sand, rock, deep = 0, 0, 0
	t:edit({ X0, X1, -24, 80, Z0, Z1 }, function(material, _, x, y, z)
		if material ~= "Sand" then return end
		local high = top[x * 4096 + z]
		if high and y < high and y >= -4 then rock += 1 return "Rock", 255 end
		if y < -4 then deep += 1 else sand += 1 end
		return "Air", 0
	end)
	assert(sand > 4000 and rock > 100, "this is not the sand of El Ingenio")
	print(string.format("sand gone: %d voxels (and %d under the ground), sand that is rock now: %d", sand, deep, rock))
end
