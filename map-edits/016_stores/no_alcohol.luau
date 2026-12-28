--[[
  No bottles, no beer, no bar and no betting on the signs of the rest of the map: with them Roblox lets nobody in who has not
  proven to be 18. The places stay what they are and where they are; on the shelves stand glasses with juice.
]]
return function(K, roblox)
	local V3, CF, rgb, M = roblox.Vector3.new, roblox.CFrame, roblox.Color3.fromRGB, roblox.Enum.Material
	local OFF = { CanCollide = false }
	local JUICE = { rgb(255, 120, 40), rgb(255, 60, 110), rgb(120, 210, 60), rgb(60, 170, 255), rgb(255, 205, 60), rgb(170, 70, 200) }
	local function glasses(room) -- every second bottle turns into a glass, the others go
		local n = 0
		for _, p in room:GetChildren() do
			if p.Name == "Botella" then
				n += 1
				if n % 2 == 0 then
					K.gone(p)
				else
					local lies = math.abs(p.CFrame.RightVector.Y) > 0.9 -- (round ones: their long side is x)
					local high = lies and p.Size.X or p.Size.Y
					local low = p.CFrame.Y - high / 2
					local wide = lies and 0.62 or 0.6
					K.paint(p, JUICE[(n // 2) % #JUICE + 1], M.SmoothPlastic)
					p.Name = "Vaso"
					p.Size = lies and V3(0.85, wide, wide) or V3(wide, 0.85, wide)
					p.CFrame = p.CFrame - V3(0, p.CFrame.Y - low - 0.425, 0)
					if p.CanQuery then p.CanQuery = false end
				end
			end
		end
		return n
	end
	local function drawn(tent) return K.goneAll(tent, { "Botella", "Cuello", "Tapa", "Etiqueta" }) end -- the bottles painted on the cloth

	-- McAllen
	local zone = K.find("McAllen_v4/14_ZonaRosa")
	local roof = zone:FindFirstChild("Rooftop956")
	assert(glasses(roof:FindFirstChild("Interior")) == 177, "rooftop")
	K.write(roof:FindFirstChild("Sub"), "LOUNGE · ANTOJITOS · DJ EN LA AZOTEA")
	roof:SetAttribute("BusinessType", "lounge")
	local gol = zone:FindFirstChild("SportsBarElGol")
	assert(glasses(gol:FindFirstChild("Interior")) == 123, "el gol")
	K.write(gol:FindFirstChild("Sub"), "FUTBOL · ALITAS")
	K.write(zone:FindFirstChild("LaHaciendaPrime"):FindFirstChild("Sub"), "STEAKHOUSE · CORTES PRIME · ASADOR")
	assert(glasses(K.find("McAllen_v4/7_LasPalmas/ClubHouse/Interior")) == 33, "las palmas")
	local n, signs = 0, 0
	for _, club in K.all(K.find("McAllen_v4/8_Suburbios"), "ClubMedianoche") do -- (it stands there in three pieces)
		n += glasses(club)
		local sub = club:FindFirstChild("Sub")
		if sub then K.write(sub, "CLUB · DJ · BAILE · VIP") signs += 1 end
		for _, up in K.all(club, "SegundoPisoVIP") do
			for _, p in up:GetChildren() do if p.Name == "Botella" and math.abs(p.CFrame.Y - 15.4) < 0.05 then K.gone(p) end end -- in the ice buckets
			n += glasses(up)
		end
	end
	assert(n == 100 and signs == 3, "medianoche " .. n .. " " .. signs)

	-- Los Mochis: the horse track
	local track = K.find("LosMochis_v4/15_Carril_Caballos")
	K.write(track:FindFirstChild("LonaSponsor"), "AGUAS FRESCAS · CARRIL LOS MOCHIS")
	K.write(track:FindFirstChild("LonaSponsor2"), "CARRERAS EN LA RAYA")
	assert(drawn(track:FindFirstChild("Carpa_TACOS")) == 12, "tacos")
	local tent = track:FindFirstChild("Carpa_BEER")
	assert(drawn(tent) == 12, "drinks")
	assert(K.goneAll(tent, { "Bote", "Cubeta" }) == 5, "the bucket")
	for _, p in K.all(tent, "Faldon") do K.write(p, "AGUAS FRESCAS") end
	for _, p in K.all(tent, "BannerLado") do K.write(p, "BIEN FRÍAS") end
	K.write(tent:FindFirstChild("BannerFondo"), "AGUAS\nFRESCAS")
	K.write(tent:FindFirstChild("Mostrador"), "AGUAS FRESCAS")
	for _, p in K.all(tent, "Cartones") do K.paint(p, rgb(182, 138, 90), M.WoodPlanks) end
	for i, z in { 440.4, 442.8, 445.2, 447.6 } do -- jars: jamaica, horchata, limón, tamarindo
		K.round(tent, "Vitrolero", 70.16, 4.1, z, 1.7, 1.4, ({ rgb(176, 24, 60), rgb(240, 230, 208), rgb(150, 205, 80), rgb(150, 84, 36) })[i], nil, OFF)
		K.round(tent, "VitroleroTapa", 70.16, 5.8, z, 0.2, 1.5, rgb(236, 238, 244), M.Metal, OFF)
	end
	K.rename(tent, "Carpa_AGUAS")

	-- the drinks store and the food truck at the strip
	local six = K.find("LosMochis_v4/18_Expendio_SIXSEVEN")
	for _, p in K.all(six, "Vinil") do if K.label(p).Text == "CERVEZA FRÍA" then K.write(p, "REFRESCOS FRÍOS") end end
	K.write(six:FindFirstChild("Promo"), "PROMO\n2 REFRESCOS\n$$")
	six:SetAttribute("BusinessType", "snacks")
	local truck = K.find("LosMochis_v4/10_Arrancones/FoodTruck_BIRRIA Y MICHELADAS")
	K.write(truck:FindFirstChild("Sign"), "BIRRIA Y AGUAS FRESCAS")
	K.rename(truck, "FoodTruck_BIRRIA Y AGUAS")
end
