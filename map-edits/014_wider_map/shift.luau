--[[
  Moves what stands on the map: every part under Workspace.Map gets its new place (and size, for what reaches over a
  street) from moves.luau. Streets, sidewalks and paint are made again by streets.luau; the ground slabs are in land.luau.

    local shift = require("./shift")(roblox, map)     -- fills the plan, changes nothing
    shift.plan[part] = { cf = CFrame, size = Vector3? }
    shift.gone[part] = true                           -- replaced by something new
    shift.copies = { { from = part, x0, x1, z0, z1 } } -- more pieces like an old one (land.luau)
    shift.open = { { part, why } }                    -- parts without a place: must be empty
]]
local M = require("./moves")

return function(roblox, map)
	local V3, CF = roblox.Vector3, roblox.CFrame
	local A, B = M.A, M.B
	local plan, gone, open = {}, {}, {}
	local self = { plan = plan, gone = gone, open = open, copies = {} }

	-- the upright box around a part: x0, x1, y0, y1, z0, z1 and its middle
	local boxes = {}
	local function box(p)
		local b = boxes[p]
		if b then return b end
		local cf, s = p.CFrame, p.Size
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local ex = (math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2
		local ey = (math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2
		local ez = (math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
		b = { x = cf.X, y = cf.Y, z = cf.Z, x0 = cf.X - ex, x1 = cf.X + ex, y0 = cf.Y - ey, y1 = cf.Y + ey, z0 = cf.Z - ez, z1 = cf.Z + ez }
		boxes[p] = b
		return b
	end
	self.box = box

	local function parts(node)
		local out = {}
		if node:IsA("BasePart") then table.insert(out, node) end
		for _, d in node:GetDescendants() do if d:IsA("BasePart") then table.insert(out, d) end end
		return out
	end
	self.parts = parts
	local function around(list)
		local x0, x1, z0, z1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
		for _, p in list do
			local b = box(p)
			x0, x1, z0, z1 = math.min(x0, b.x0), math.max(x1, b.x1), math.min(z0, b.z0), math.max(z1, b.z1)
			y0, y1 = math.min(y0, b.y0), math.max(y1, b.y1)
		end
		return { x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = y0, y1 = y1, x = (x0 + x1) / 2, z = (z0 + z1) / 2 }
	end
	self.around = around

	-- one part or a whole piece, moved without turning or changing size
	local function by(node, dx, dz, dy)
		for _, p in parts(node) do plan[p] = { cf = p.CFrame + V3.new(dx, dy or 0, dz) } end
	end
	self.by = by
	-- an upright part that gets a new box on the ground; what is nil stays
	local function to(p, x0, x1, z0, z1, y0, y1)
		local b, cf, s = box(p), p.CFrame, p.Size
		x0, x1, z0, z1, y0, y1 = x0 or b.x0, x1 or b.x1, z0 or b.z0, z1 or b.z1, y0 or b.y0, y1 or b.y1
		local want = { X = x1 - x0, Y = y1 - y0, Z = z1 - z0 }
		local new = {}
		for name, v in { X = cf.RightVector, Y = cf.UpVector, Z = cf.LookVector } do
			for _, axis in { "X", "Y", "Z" } do if math.abs(v[axis]) > 0.9999 then new[name] = want[axis] end end
			assert(new[name], "not upright: " .. p:GetFullName())
		end
		local move = V3.new((x0 + x1) / 2 - b.x, (y0 + y1) / 2 - b.y, (z0 + z1) / 2 - b.z)
		plan[p] = { cf = cf + move, size = V3.new(new.X, new.Y, new.Z) }
		assert(s.X > 0)
	end
	self.to = to
	-- a long or turned part: both ends go where `where` puts them, along the local axis given ("X", "Y" or "Z")
	local function ends(p, axis, where, inset)
		local cf, s = p.CFrame, p.Size
		local v = axis == "X" and cf.RightVector or axis == "Y" and cf.UpVector or -cf.LookVector
		local h = s[axis] / 2 - (inset or 0)
		local a, b = cf.Position - v * h, cf.Position + v * h
		local ax, az = where(a.X, a.Z)
		local bx, bz = where(b.X, b.Z)
		local a2, b2 = V3.new(ax, a.Y, az), V3.new(bx, b.Y, bz)
		local w = (b2 - a2).Unit
		-- the smallest turn that takes the old direction to the new one
		local axisTurn, c = v:Cross(w), v:Dot(w)
		local rot = cf - cf.Position
		if axisTurn.Magnitude > 1e-6 and c > -0.99 then rot = CF.fromAxisAngle(axisTurn.Unit, math.atan2(axisTurn.Magnitude, c)) * rot end
		local size = { X = s.X, Y = s.Y, Z = s.Z }
		size[axis] = (b2 - a2).Magnitude + 2 * (inset or 0)
		plan[p] = { cf = rot + (a2 + b2) / 2, size = V3.new(size.X, size.Y, size.Z) }
	end
	self.ends = ends

	local function find(path)
		local at = map
		for _, name in string.split(path, "/") do
			at = at:FindFirstChild(name)
			assert(at, "missing: " .. path)
		end
		return at
	end
	self.find = find
	local function each(path, name, f)
		local n = 0
		for _, d in find(path):GetChildren() do if d.Name == name then f(d) n += 1 end end
		assert(n > 0, "nothing called " .. name .. " in " .. path)
	end

	-------------------------------------------------------------------------------------------------------------------
	-- what stands in one piece on a block: moves with it
	-------------------------------------------------------------------------------------------------------------------
	local T = 6 -- awnings, gates and trees may reach this far over the edge of their block
	local function same(b)
		local mx, mz = (b.x0 + b.x1) / 2, (b.z0 + b.z1) / 2
		local x0, x1 = math.min(b.x0 + T, mx), math.max(b.x1 - T, mx)
		local z0, z1 = math.min(b.z0 + T, mz), math.max(b.z1 - T, mz)
		local dx, dz = M.zone(x0, z0)
		for _, c in { { x0, z1 }, { x1, z0 }, { x1, z1 }, { mx, mz } } do
			local ex, ez = M.zone(c[1], c[2])
			if ex ~= dx or ez ~= dz then return nil end
		end
		return dx, dz
	end
	local function city(node)
		if gone[node] then return end
		if node:IsA("BasePart") then
			if plan[node] then return end
			local b = box(node)
			local dx, dz = same(b)
			if dx then by(node, dx, dz) return end
			if b.x1 - b.x0 < 40 and b.z1 - b.z0 < 40 then by(node, M.zone(b.x, b.z)) return end
			table.insert(open, { node, string.format("x %.0f..%.0f z %.0f..%.0f", b.x0, b.x1, b.z0, b.z1) })
			return
		end
		local list = parts(node)
		if #list == 0 then return end
		for _, p in list do if plan[p] or gone[p] then list = nil break end end
		if list and node:IsA("Model") then
			local b = around(list)
			local dx, dz = same(b)
			if not dx and b.x1 - b.x0 < 60 and b.z1 - b.z0 < 60 then dx, dz = M.zone(b.x, b.z) end
			if dx then by(node, dx, dz) return end
		end
		for _, c in node:GetChildren() do city(c) end
		if node:IsA("BasePart") then return end
	end
	self.city = city

	local WHOLE = {
		["McAllen_v4/12_AutoCenter"] = { M.W, 0 },
		["McAllen_v4/5_Mall"] = { 0, M.S },
		["McAllen_v4/15_BorderPatrol"] = { 0, -(B + A) },
		["McAllen_v4/10_Speedway/PlazaBoletos"] = { -2 * A, B },
		["LosMochis_v4/9_Cerro"] = { 0, B + 2 * M.C },
		["LosMochis_v4/10_Arrancones"] = { M.E, M.DRAG },
		["LosMochis_v4/11_Arena_Pro"] = { 0, M.ARENA },
		["LosMochis_v4/12_Dunas_ElIngenio"] = { M.E, M.DRAG },
		["LosMochis_v4/13_Renta_OffRoad"] = { M.E, M.DRAG },
		["LosMochis_v4/14_Dunas_DelRio"] = { 0, -B },
		["LosMochis_v4/15_Carril_Caballos"] = { 0, M.N },
		["LosMochis_v4/19_Estadio_Beisbol"] = { 5 * A, M.S },
		["LosMochis_v4/Letras_LosMochis"] = { M.E, M.S },
		["Arena"] = { 0, M.ARENA },
		["Visuals2"] = { 0, M.ARENA },
		["McAllen_v4/11_FoodPark"] = { 0, M.N },
		["McAllen_v4/6_Memorial"] = { 0, M.N },
		["Expansion_OffRoad/Laguna"] = { 0, M.S },
	}
	for path, d in WHOLE do by(find(path), d[1], d[2]) end
	-- both food stands keep clear of the light tower of the arena
	for _, name in { "Carpa_BEER", "Carpa_TACOS" } do by(find("LosMochis_v4/15_Carril_Caballos/" .. name), 0, M.N - 8) end
	-- the way from the horse track to the drag strip got longer: the floor reaches over, the gap in the fence is opposite the gate
	do
		local floor = find("LosMochis_v4/15_Carril_Caballos/Puerta_Carril_Arrancones/PisoPuerta")
		local b = box(floor)
		to(floor, b.x0, 312 + M.E, b.z0 + M.N, b.z1 + M.N)
		for _, p in find("LosMochis_v4/10_Arrancones/Cerca_Arrancones"):GetChildren() do
			local x, z = p.CFrame.X, p.CFrame.Z
			if math.abs(x - 291.4) < 0.3 then
				if (p.Name == "Malla" or p.Name == "Barra") and math.abs(z - 459) < 0.5 then by(p, M.E, M.DRAG - 20)
				elseif p.Name == "Poste" and math.abs(z - 454) < 0.5 then by(p, M.E, M.DRAG - 10) end
			end
		end
		-- the dirt in front of the entrance arch begins where the wide road ends
		local way = find("LosMochis_v4/10_Arrancones/Acceso")
		b = box(way)
		to(way, b.x0 + M.E, b.x1 + M.E, 426, b.z1 + M.DRAG)
		-- the wet sand on the far side lies as high as on the near side: over the beach, not in the same plane
		for _, p in find("LosMochis_v4/10_Arrancones/ArranconesPro/PlayaArrancones"):GetChildren() do
			if p.Name == "ArenaMojada" and p.CFrame.Z > 500 then by(p, M.E, M.DRAG, 0.03) end
		end
	end

	-------------------------------------------------------------------------------------------------------------------
	-- strings of lights over the streets
	-------------------------------------------------------------------------------------------------------------------
	for _, p in find("McAllen_v4/2_Downtown"):GetChildren() do -- over the boulevard, from shop to shop
		if p.Name == "Cable" then
			local b = box(p)
			to(p, b.x0 - 2 * A, b.x1 - 2 * A, b.z0 - B, b.z1 + B)
		elseif p.Name == "Foco" then
			by(p, -2 * A, p.CFrame.Z * (27 + B) / 27 - p.CFrame.Z)
		end
	end
	local HOLD = -344 -- where the strings of Calle Arena end now, on the other side of the wide street
	local function string2(x) return -272 + (x + 272) * (HOLD + 272) / (-304 + 272) end
	for _, p in find("McAllen_v4/13_CalleArenaShops"):GetChildren() do
		if p.Name == "Cable" then
			local b = box(p)
			to(p, string2(b.x0), string2(b.x1), b.z0 + 48, b.z1 + 48)
		elseif p.Name == "Foco" then
			by(p, string2(p.CFrame.X) - p.CFrame.X, 48)
		elseif p.Name == "PosteLuces" then
			by(p, p.CFrame.X < -290 and HOLD + 304 or 0, 48)
		end
	end

	-------------------------------------------------------------------------------------------------------------------
	-- border: fence, river, bridge and both customs
	-------------------------------------------------------------------------------------------------------------------
	local border = find("Border")
	local function lineZ(p, f, dx) -- along z: long parts stretch, short ones move
		local b = box(p)
		if b.z1 - b.z0 > 8 then to(p, b.x0 + (dx or 0), b.x1 + (dx or 0), f(b.z0), f(b.z1)) else by(p, dx or 0, f(b.z) - b.z) end
	end
	local function fence(p) lineZ(p, M.fence) end
	local function river(p) lineZ(p, M.river) end
	local poles = {}
	for _, p in border:GetChildren() do
		local n = p.Name
		if n == "Bollard" or n == "WallTopPlate" or n == "WallGatePost" or n == "PatrolRoad" or n == "WallSign" then fence(p)
		elseif n == "WallLightPole" or n == "CameraTower" then fence(p) table.insert(poles, p)
		elseif n == "RiverRail" or n == "Riverbank" then river(p)
		-- the deck was a step of 0.26 at both ends and left a gap of 1 over the water at one: now it is as high as the street
		elseif n == "Bridge_Deck" then local b = box(p) to(p, -51, 51, b.z0 - B, b.z1 + B, nil, 0.46)
		elseif n == "Bridge_Pillar" or n == "BoundaryLine" then local b = box(p) to(p, nil, nil, b.z0 - B, b.z1 + B)
		elseif n == "Bridge_Line" then gone[p] = true
		elseif n == "Bridge_Rail" or n == "BoundaryPlaque" or n == "PlaquePost" then by(p, 0, p.CFrame.Z < 0 and -B or B)
		elseif n == "MuroFrontera_Extension" then for _, q in parts(p) do fence(q) end
		elseif n == "PatrolVehicle_US" or n == "PatrolVehicle_MX" then by(p, 0, around(parts(p)).z < 0 and -B or B)
		end
	end
	for _, p in border:GetChildren() do -- lamps and cameras go with their pole
		if p.Name == "WallLight" or p.Name == "CameraBox" or p.Name == "CameraLens" then
			local best, far
			for _, q in poles do
				local d = math.abs(q.CFrame.Z - p.CFrame.Z) + math.abs(q.CFrame.X - p.CFrame.X)
				if not far or d < far then best, far = q, d end
			end
			assert(far < 6, "no pole next to " .. p.Name)
			by(p, 0, plan[best].cf.Z - best.CFrame.Z)
		end
	end
	for _, p in find("Visuals/RiverBanks"):GetDescendants() do if p:IsA("BasePart") then by(p, 0, M.river(p.CFrame.Z) - p.CFrame.Z) end end

	-- US customs: the rows of booths stand between the lanes of the boulevard (10, 24 and 37 from the middle), so every
	-- vehicle gets through in its lane; the last row makes one more lane beside the street
	local ROWS = { [0] = 0, [1] = -17, [2] = -44.5, [3] = -60 }
	local PLAZA = 72
	local function lane(z) local i = math.floor(-z / 11.25 + 0.5) return ROWS[i] + 11.25 * i, i end
	local LANE = { Island = 1, IslandStripe = 1, Booth = 1, BoothWindow = 1, BoothRoof = 1, LaneNumber = 1, BoomPost = 1, BoomArm = 1 }
	local columns = { [-45] = -24, [-22.5] = -22, [0] = 0, [22.5] = 21.5 }
	for _, p in find("Border/PortOfEntry_US"):GetChildren() do
		local n, z = p.Name, p:IsA("BasePart") and p.CFrame.Z or 0
		if LANE[n] then
			local dz, i = lane(z + 0.6)
			assert(i >= 0 and i <= 3, n)
			by(p, 0, dz)
		elseif n == "ExitDivider" then by(p, 0, 21.5)
		elseif n == "CanopyColumn" then by(p, 0, (assert(columns[z], "column at " .. z)))
		elseif n == "Plaza" then to(p, nil, nil, -PLAZA, PLAZA)
		elseif n == "Canopy" or n == "CanopyEdge" then local b = box(p) to(p, nil, nil, b.z0 - B, b.z1 + B)
		elseif n == "CanopySign" or n == "CanopySignBack" then by(p, 0, 0)
		elseif n == "CanopyCamera" then by(p, 0, z < 0 and -B or B)
		else by(p, 0, around(parts(p)).z < 0 and -B or B) end
	end
	local OFFICER = { [1] = 0, [2] = ROWS[1] + 11.25, [3] = ROWS[2] + 22.5, [4] = ROWS[3] + 33.75, [13] = 0, [14] = 24, [15] = 24 }
	for _, o in find("Officers"):GetChildren() do
		local i = tonumber(string.match(o.Name, "%d+$"))
		by(o, 0, OFFICER[i] or (around(parts(o)).z < 0 and -B or B))
	end

	-- Mexican customs: the lane into the country gets as wide as the boulevard, roof and signs with it
	local W = 24 -- how far the island with the booth moves
	local MX = {
		IslaDivisoria = 0, IslaDivisoriaRaya = 0, IslaCaseta = W, IslaCasetaRaya = W, Caseta = W, CasetaVidrio = W, CasetaFranja = W,
		CasetaTecho = W, LetreroCaseta = W, PosteSemaforo = W, SemaforoFiscal = W, Boton = W, BotonRojo = W, OprimaBoton = W,
		PosteBarrera = W, BrazoBarrera = W, CajaSemaforo = 12, LuzRoja = 12, LuzVerde = 12, Flecha = 12, Bienvenidos = W / 2,
		BienvenidosRaya = W / 2, AlturaMax = W / 2, LetreroAduana = 0, LetreroSalida = -12, SalidaCarril = -12,
	}
	local function sided(z, d) return math.abs(z) < 2 and 0 or z < 0 and -d or d end
	for _, p in find("Border/Aduana_MX"):GetChildren() do
		if p.Name == "Plaza" then to(p, nil, nil, -PLAZA, PLAZA)
		elseif p.Name ~= "Garita_v4_4" then by(p, 0, around(parts(p)).z < 0 and -B or B) end
	end
	for _, p in find("Border/Aduana_MX/Garita_v4_4"):GetChildren() do
		local n = p.Name
		if MX[n] then by(p, 0, MX[n])
		elseif n == "BrazoSemaforo" then local b = box(p) to(p, nil, nil, b.z0 + 12, b.z1 + W)
		elseif n == "LineaAlto" then to(p, nil, nil, 2, 19 + W)
		elseif n == "PosteBienvenida" then by(p, 0, p.CFrame.Z > 10 and W or 0)
		elseif n == "VigaBienvenida" then local b = box(p) to(p, nil, nil, b.z0, b.z1 + W)
		elseif n == "Columna" or n == "Camara" then by(p, 0, sided(p.CFrame.Z, W))
		elseif n == "LuzTecho" then by(p, 0, sided(p.CFrame.Z, W / 2))
		elseif n == "FasciaLado" then by(p, 0, sided(p.CFrame.Z, W))
		elseif n == "Techumbre" or string.match(n, "^Fascia") then local b = box(p) to(p, nil, nil, b.z0 - W, b.z1 + W)
		elseif n == "Jardinera" or n == "Tierra" or n == "Agave" then by(p, 0, B)
		elseif n == "PuestoMilitar" then
			local wide = 0
			for _, q in p:GetChildren() do
				local m = q.Name
				if m == "Tope" then to(q, nil, nil, 0, 20 + W)
				elseif m == "TopeRaya" then local z = q.CFrame.Z by(q, 0, z * (20 + W) / 20 - z)
				elseif m == "Muro_Jersey" or m == "Raya_Jersey" then by(q, 0, q.CFrame.X < 175 and 32.2 or -4.2) -- (beside the lanes, not in them)
				elseif m == "Soldado" then local z = around(parts(q)).z by(q, 0, z < 5 and 0 or B)
				else by(q, 0, B) end
				wide += 1
			end
		else table.insert(open, { p, "Mexican customs" }) end
	end

	-------------------------------------------------------------------------------------------------------------------
	-- beach promenade: gets longer with the city, everything on it keeps its shape
	-------------------------------------------------------------------------------------------------------------------
	local function beach(x, z)
		if z > -355 and x < 676 then local dx, dz = M.zone(x, z) return x + dx, z + dz end
		return M.beachX(x), M.beachZ(z)
	end
	self.beach = beach
	-- loose parts that touch each other are one thing (a bench and its legs, a cart and its sunshade)
	local function things(list)
		local up = {}
		local function top(i) while up[i] ~= i do up[i] = up[up[i]] i = up[i] end return i end
		for i in list do up[i] = i end
		for i, p in list do
			local b = box(p)
			for j = i + 1, #list do
				local c = box(list[j])
				if b.x0 < c.x1 + 0.1 and c.x0 < b.x1 + 0.1 and b.z0 < c.z1 + 0.1 and c.z0 < b.z1 + 0.1 and b.y0 < c.y1 + 0.1 and c.y0 < b.y1 + 0.1 then
					up[top(i)] = top(j)
				end
			end
		end
		local by2 = {}
		for i, p in list do local t = top(i) by2[t] = by2[t] or {} table.insert(by2[t], p) end
		local out = {}
		for _, g in by2 do table.insert(out, g) end
		return out
	end
	self.things = things
	local function goes(group, where) -- moves a thing by what `where` says about its foot
		local foot
		for _, p in group do if not foot or box(p).y0 < box(foot).y0 - 0.01 then foot = p end end
		local x, z = foot.CFrame.X, foot.CFrame.Z
		local nx, nz = where(x, z)
		for _, p in group do by(p, nx - x, nz - z) end
	end
	local LONG = { Malecon_Back = 1, Malecon_South = 1, MaleconRail = 1, Franja = 1 }
	local loose = {}
	local function small(m) local b = around(parts(m)) return b.x1 - b.x0 < 40 and b.z1 - b.z0 < 40 end
	local function promenade(node)
		for _, p in node:GetChildren() do
			local n = p.Name
			if LONG[n] then
				local b = box(p)
				local x0, z0 = beach(b.x0 + 0.01, b.z0 + 0.01)
				local x1, z1 = beach(b.x1 - 0.01, b.z1 - 0.01)
				local thinX, thinZ = b.x1 - b.x0 < 6, b.z1 - b.z0 < 6
				if thinX then local x = beach(b.x, b.z) x0, x1 = x - (b.x1 - b.x0) / 2, x + (b.x1 - b.x0) / 2 end
				if thinZ then local _, z = beach(b.x, b.z) z0, z1 = z - (b.z1 - b.z0) / 2, z + (b.z1 - b.z0) / 2 end
				to(p, x0, x1, z0, z1)
			elseif n == "ArchPillar" then by(p, M.E, p.CFrame.Z < 0 and -B or B)
			elseif n == "ArchBeam" then local b = box(p) to(p, b.x0 + M.E, b.x1 + M.E, b.z0 - B, b.z1 + B)
			elseif n == "ArchSign" then by(p, M.E, 0)
			elseif n == "Mirador_Dunas" then by(p, M.E, B)
			elseif p:IsA("Model") and small(p) then goes(parts(p), beach)
			elseif p:IsA("BasePart") then table.insert(loose, p)
			else promenade(p) end
		end
	end
	promenade(find("Beach"))
	for _, g in things(loose) do goes(g, beach) end
	for _, m in find("Props"):GetChildren() do
		local list = parts(m)
		local b = around(list)
		if math.abs(b.x) < 45 then by(m, 0, b.z < 0 and -B or B) else goes(list, beach) end
	end

	-------------------------------------------------------------------------------------------------------------------
	-- the dirt ring track, and what lies on the open land and the water around the city
	-------------------------------------------------------------------------------------------------------------------
	local ring = find("Expansion_OffRoad/PistaOffRoad")
	for _, p in ring:GetChildren() do
		local n = p.Name
		if n == "Meta" or n == "Camino_Oeste" then by(p, M.W, 0)
		elseif n == "Camino_Norte" or string.match(n, "^Puente") then by(p, 0, M.N)
		elseif n ~= "PistaOrganica" then table.insert(open, { p, "dirt track" }) end
	end
	local jumps = {} -- the pieces of a jump touch each other and keep their shape
	for _, p in find("Expansion_OffRoad/PistaOffRoad/PistaOrganica"):GetDescendants() do
		if p:IsA("BasePart") then
			local n = p.Name
			if n == "Pista" or n == "Orilla" or n == "Huella" then ends(p, "Z", M.outside, n == "Huella" and 0 or n == "Pista" and 0.5 or 1)
			elseif n == "Union" then local x, z = p.CFrame.X, p.CFrame.Z local nx, nz = M.outside(x, z) by(p, nx - x, nz - z)
			else table.insert(jumps, p) end
		end
	end
	self.jumps = things(jumps)
	for _, g in self.jumps do
		local b = around(g)
		local nx, nz = M.outside(b.x, b.z)
		for _, p in g do by(p, nx - b.x, nz - b.z) end
	end
	local function boats(node)
		for _, p in node:GetChildren() do
			if p.Name == "Muelle" then by(p, M.W, 0)
			elseif p:IsA("BasePart") then
				local b = box(p)
				-- ramps in the water: on the line of the dirt track beside them
				local nx = math.abs(b.x) < 60 and b.x or M.outside(b.x, b.z)
				local _, nz = M.outside(b.x, b.z)
				if b.z > 921 then nz = b.z + M.N elseif b.z < -881 then nz = b.z + M.S end
				by(p, (b.x < -1091 and M.W or b.x > 840 and M.E or nx - b.x), nz - b.z)
			else boats(p) end
		end
	end
	boats(find("Expansion_OffRoad/PistaLanchas"))
	-- bushes, rocks and cactus on the open land
	function self.land(x, z)
		if x > -720 and x < -50 and z < -440 and z > -690 then return x, z + M.S end -- the sierra
		local nx, nz = M.outside(x, z)
		if x > 50 and z > 524 then return nx, z + M.N end -- behind the drag strip and the horse track
		if x > -302 and x < 0 and z > 423 then return nx, z + M.N end -- behind the memorial
		if x > -1002 and x < -302 and z > 652 then return x - 60, z + 48 + (z - 652) / (921 - 652) * (M.N - 48) end -- behind the speedway
		if x < -720 and z > -690 then return x + M.W, nz end -- west of the city
		return nx, nz
	end
	local plants = {}
	for _, p in find("Expansion_OffRoad/Paisaje"):GetChildren() do
		if p:IsA("BasePart") then table.insert(plants, p) else goes(parts(p), self.land) end
	end
	for _, g in things(plants) do goes(g, self.land) end

	-------------------------------------------------------------------------------------------------------------------
	-- places the scripts look for
	-------------------------------------------------------------------------------------------------------------------
	for name, d in { Pad_arena_fight = { 0, M.ARENA }, Pad_b_vlog = { M.E, B }, Pad_a_carwash = { M.W, 0 }, Pad_a_trucks = { M.W, 0 } } do by(find("MissionPads/" .. name), d[1], d[2]) end
	for name, d in { Spawn_Lobby = { 0, M.ARENA }, Spawn_Lobby_Mochis = { 0, M.ARENA } } do by(find("Spawns/" .. name), d[1], d[2]) end

	-------------------------------------------------------------------------------------------------------------------
	-- made again from nothing: see streets.luau and land.luau
	-------------------------------------------------------------------------------------------------------------------
	local function remove(node) for _, p in parts(node) do gone[p] = true end end
	for _, path in { "Roads", "Visuals/Sidewalks", "Q2_Calles/Banquetas", "Q2_Calles/PasosPeatonales", "LosMochis_v4/Calles/CruceMalecon", "McAllen_v4/13_CalleArenaShops/Banqueta" } do remove(find(path)) end
	for _, p in find("Q2_Calles/Marcas"):GetChildren() do if p.Name == "Carril" then gone[p] = true end end
	for _, c in { "McAllen_v4/Calles", "LosMochis_v4/Calles" } do
		for _, p in find(c):GetChildren() do
			local n = p.Name
			if string.match(n, "^Calle_") or string.match(n, "^Av_") or string.match(n, "^Expressway_") or n == "EdgeLine" or string.match(n, "^Banqueta_") then
				gone[p] = true
			elseif n == "Camellon" or n == "CamellonPasto" then
				-- the medians end 24 before a crossing, so a fast car can cut across there
				local m = M.MEDIAN[p.CFrame.X < 0 and 1 or 2]
				local less = n == "CamellonPasto" and 1 or 0
				to(p, m[1] + less, m[2] - less)
			elseif n == "Palma" or n == "PalmaAlta" then
				-- six palms on each, a little closer together (in McAllen between the strings of lights that cross the street)
				local x = p:FindFirstChild("Trunk").CFrame.X
				by(p, (x < 0 and -452 + (x + 430) * 2 / 3 or 380 + (x - 337) * 26 / 30) - x, 0)
			elseif n == "ArcoBienvenida" then
				for _, q in p:GetChildren() do
					if q.Name == "Beam" then local b = box(q) to(q, nil, nil, b.z0 - B, b.z1 + B) else by(q, 0, q.CFrame.Z < 0 and -B or B) end
				end
			end
		end
	end
	-------------------------------------------------------------------------------------------------------------------
	-- what stands and lies on the streets
	-------------------------------------------------------------------------------------------------------------------
	local q2 = find("Q2_Calles")
	local corners = require("./streets").corners() -- the round corners: { x, z, sx, sz, r }
	-- where a thing at x, z (new) has to stand so that it is `off` behind the curb of a round corner
	local function clear(x, z, off)
		for _, c in corners do
			local u, w, r = (x - c[1]) * c[3], (z - c[2]) * c[4], c[5]
			if u > -1 and w > -1 and u < r and w < r then
				local du, dw = r - u, r - w
				local d = math.sqrt(du * du + dw * dw)
				if d > r - off then
					local k = (r - off) / d
					return c[1] + (r - du * k) * c[3], c[2] + (r - dw * k) * c[4]
				end
			end
		end
		return x, z
	end
	local function onCurb(node, off)
		local b = around(parts(node))
		local nx, nz = M.curb(b.x, b.z)
		nx, nz = clear(nx, nz, off)
		by(node, nx - b.x, nz - b.z)
	end
	for _, m in q2.Mobiliario:GetChildren() do onCurb(m, 2.6) end
	for _, m in q2.Letreros:GetChildren() do
		local b = around(parts(m))
		local x, z = b.x, b.z
		if math.abs(x - 215) < 1 and math.abs(z + 23) < 1 then z = 23 end -- stood in the mouth of Calle Sur
		local nx, nz = M.curb(x, z)
		nx, nz = clear(nx, nz, 2)
		if math.abs(nx - 476) < 1 and math.abs(nz + 50) < 1 then nx, nz = 472.8, -47 end -- its board hung in the furniture store
		by(m, nx - b.x, nz - b.z)
	end
	for _, p in q2.Marcas:GetChildren() do
		if not gone[p] then local x, z = p.CFrame.X, p.CFrame.Z local nx, nz = M.asphalt(x, z) by(p, nx - x, nz - z) end
	end
	for _, m in q2.Semaforos:GetChildren() do
		if m.Name ~= "PosteSemaforo" then onCurb(m, 2) continue end
		local pole, arm = m:FindFirstChild("Poste"), m:FindFirstChild("Brazo")
		local x, z = pole.CFrame.X, pole.CFrame.Z
		local nx, nz = M.curb(x, z, 11)
		local a = box(arm)
		-- the arm goes out over the middle of its half of the street, the head that hangs from it with it
		local long = math.max(a.x1 - a.x0, a.z1 - a.z0)
		local more = long > 14 and 10.8 or 9.2
		local ax, az = a.x - x, a.z - z
		local sx = math.abs(ax) > 2 and math.sign(ax) or 0
		local sz = math.abs(az) > 2 and math.sign(az) or 0
		assert(math.abs(sx) + math.abs(sz) == 1, "arm of a traffic light")
		-- beside a round corner it stands where the bend begins, still in front of the line where cars stop
		for _, c in corners do
			local u, w, r = (nx - c[1]) * c[3], (nz - c[2]) * c[4], c[5]
			if u > -1 and w > -1 and u < r and w < r then
				if sx ~= 0 then nz = c[2] + c[4] * math.max(w, r - 3.5) else nx = c[1] + c[3] * math.max(u, r - 3.5) end
			end
		end
		for _, p in parts(m) do
			if p == arm then
				to(p, a.x0 + math.min(sx, 0) * more, a.x1 + math.max(sx, 0) * more, a.z0 + math.min(sz, 0) * more, a.z1 + math.max(sz, 0) * more)
				plan[p].cf += V3.new(nx - x, 0, nz - z)
			else
				local b = box(p)
				local out = (math.abs(b.x - x) > 4 or math.abs(b.z - z) > 4) and more or 0
				by(p, nx - x + sx * out, nz - z + sz * out)
			end
		end
	end
	-- power poles, and the wires between them: each wire follows the poles at its two ends
	local posts = {}
	for _, m in q2.PostesLuz:GetChildren() do
		if m.Name == "PosteLuz" then
			onCurb(m, 2)
			local p = m:FindFirstChild("Poste")
			local move = plan[p].cf.Position - p.CFrame.Position
			table.insert(posts, { x = p.CFrame.X, z = p.CFrame.Z, dx = move.X, dz = move.Z, model = m })
			local b = box(p) -- the foot goes into the ground: it hung 0.3 over it where there is no sidewalk
			to(p, b.x0 + move.X, b.x1 + move.X, b.z0 + move.Z, b.z1 + move.Z, -0.1)
		end
	end
	self.posts = posts
	do
		for _, p in q2.PostesLuz:GetChildren() do
			if p.Name == "Cable" then
				ends(p, "Z", function(x, z)
					-- the line of poles this wire hangs on: the nearest pole on each side of it
					local a, b, da, db
					for _, q in posts do
						local ox, oz = math.abs(q.x - x), math.abs(q.z - z)
						local side = math.abs(p.CFrame.LookVector.X) > math.abs(p.CFrame.LookVector.Z) and "x" or "z"
						local off, along2 = side == "x" and oz or ox, side == "x" and q.x - x or q.z - z
						if off < 3.6 then
							if along2 <= 0.3 and (not da or -along2 < da) then a, da = q, -along2 end
							if along2 >= -0.3 and (not db or along2 < db) then b, db = q, along2 end
						end
					end
					assert(a or b, "a wire without a pole")
					if not a then return x + b.dx, z + b.dz elseif not b then return x + a.dx, z + a.dz end
					local t = da + db < 0.7 and 0 or da / (da + db)
					return x + a.dx + (b.dx - a.dx) * t, z + a.dz + (b.dz - a.dz) * t
				end, 0)
			end
		end
	end

	-------------------------------------------------------------------------------------------------------------------
	-- everything else stands on a block and goes with it
	-------------------------------------------------------------------------------------------------------------------
	local a = find("McAllen_v4/Calles")
	for _, p in a:GetChildren() do if p.Name == "SignSpeedway" or (p.Name == "SignPost" and p.CFrame.Z > 100) then by(p, 0, B) end end
	for _, p in find("McAllen_v4/MontanasSur"):GetChildren() do if not gone[p] and p.Name ~= "Ground_SurExt" then by(p, 0, M.S) end end
	for _, p in find("Q4_Naturaleza/Flores"):GetChildren() do -- a flower bed that would lie in the wide Arena road
		local x, z = p.CFrame.X, p.CFrame.Z
		if x > -68 and x < -62 and z > 350 and z < 355 then by(p, 0, M.N) end
	end
	require("./land").slabs(self)
	for _, node in map:GetChildren() do if node.Name ~= "StreamZonas" then city(node) end end
	-- the zones in which the stream reacts: with the place they belong to
	for _, p in find("StreamZonas"):GetChildren() do
		local b = box(p)
		if p.Name == "Zona_Burnout" then by(p, M.W, 0)
		elseif p.Name == "Zona_Arrancones" then by(p, M.E, M.DRAG)
		else -- over a jump: with the jump under it
			local best, far
			for _, root in { find("Expansion_OffRoad"), find("McAllen_v4/10_Speedway") } do
				for _, q in root:GetDescendants() do
					if q:IsA("BasePart") and plan[q] and (string.match(q.Name, "Ramp") or q.Name == "Mesa" or q.Name == "Relleno") then
						local c = box(q)
						local d = math.abs(c.x - b.x) + math.abs(c.z - b.z)
						if not far or d < far then best, far = q, d end
					end
				end
			end
			assert(best and far < 30, "no jump under " .. p.Name)
			by(p, plan[best].cf.X - best.CFrame.X, plan[best].cf.Z - best.CFrame.Z)
		end
	end
	return self
end
