-- Zone-eilanden groter: elk eiland groeit ~40 studs aan alle kanten de zee in.
-- Binnenste ring: zelfde grond als de kust ernaast (gras, sneeuw, basalt, ...), buitenste ring zandstrand
-- dat onder water afloopt. De stad (PumpkinTown) groeit niet mee en zee dicht bij andere eilanden blijft open.
-- Draai in Studio (Edit) via execute_luau, één zone per keer: ZONE = "SunnyDunes" enz.
local ZONE = ... or "SunnyDunes"
local CELL = 4
local GROW = 10 -- cellen (= 40 studs)
local WATER = 48
local T = workspace.Terrain

local caul = {}
for _, c in game:GetService("CollectionService"):GetTagged("ZoneCauldron") do
	caul[c:GetAttribute("Zone") or c.Name] = c:IsA("Model") and c:GetPivot().Position or c.Position
end
local center = caul[ZONE]
assert(center, "geen ketel voor " .. tostring(ZONE))

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { T }

-- 1) hoogtekaart rond het eiland
local R = 460
local n = math.floor(R * 2 / CELL)
local x0, z0 = center.X - R, center.Z - R
local top, mat = {}, {}
for i = 0, n do
	top[i], mat[i] = {}, {}
	for j = 0, n do
		local x, z = x0 + i * CELL, z0 + j * CELL
		local h = workspace:Raycast(Vector3.new(x, 220, z), Vector3.new(0, -220, 0), rp)
		if h and h.Material ~= Enum.Material.Water and h.Position.Y > WATER + 0.5 then
			top[i][j], mat[i][j] = h.Position.Y, h.Material
		end
	end
	if i % 20 == 0 then
		task.wait()
	end
end

-- 2) welk land hoort bij dit eiland: dichter bij deze ketel dan bij elke andere ketel of de stad
local others = { Vector3.new(0, 0, 0) }
for id, p in caul do
	if id ~= ZONE and id ~= "PumpkinTown" then
		table.insert(others, p)
	end
end
local function mine(x: number, z: number): boolean
	local d = (Vector3.new(x, 0, z) - Vector3.new(center.X, 0, center.Z)).Magnitude
	for _, o in others do
		if (Vector3.new(x, 0, z) - Vector3.new(o.X, 0, o.Z)).Magnitude < d then
			return false
		end
	end
	return true
end

-- 3) afstand vanaf de kust (BFS), alleen vanaf eigen land; vreemd land blokkeert
local dist, src = {}, {}
local queue = {}
for i = 0, n do
	dist[i], src[i] = {}, {}
	for j = 0, n do
		if top[i][j] then
			if mine(x0 + i * CELL, z0 + j * CELL) then
				dist[i][j] = 0
				src[i][j] = { i, j }
				table.insert(queue, { i, j })
			else
				dist[i][j] = -1 -- ander land: niet aangroeien
			end
		end
	end
end
-- zee dicht bij ander land blijft zee (vaarwegen, bruggen)
local KEEP = 14 -- cellen (56 studs)
local blocked = {}
local bq, bd = {}, {}
for i = 0, n do
	blocked[i], bd[i] = {}, {}
	for j = 0, n do
		if dist[i][j] == -1 then
			bd[i][j] = 0
			table.insert(bq, { i, j })
		end
	end
end
local bh = 1
while bh <= #bq do
	local c = bq[bh]
	bh += 1
	local i, j = c[1], c[2]
	blocked[i][j] = true
	local d = bd[i][j]
	if d < KEEP then
		for _, o in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local a, b = i + o[1], j + o[2]
			if a >= 0 and b >= 0 and a <= n and b <= n and bd[a][b] == nil then
				bd[a][b] = d + 1
				table.insert(bq, { a, b })
			end
		end
	end
end
local head = 1
while head <= #queue do
	local c = queue[head]
	head += 1
	local i, j = c[1], c[2]
	local d = dist[i][j]
	if d < GROW then
		for _, o in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } } do
			local a, b = i + o[1], j + o[2]
			if a >= 0 and b >= 0 and a <= n and b <= n and dist[a][b] == nil and not blocked[a][b] then
				dist[a][b] = d + 1
				src[a][b] = src[i][j]
				table.insert(queue, { a, b })
			end
		end
	end
end

-- 4) vullen: hoogte zakt van de kust naar net onder water; buiten = zand
local filled = 0
for i = 0, n do
	for j = 0, n do
		local d = dist[i][j]
		if d and d > 0 then
			local s = src[i][j]
			local coastY = math.min(top[s[1]][s[2]], WATER + 8)
			local t = d / GROW
			-- zachte S-curve: eerst vlak, dan aflopen naar 3 studs onder water
			local k = t * t * (3 - 2 * t)
			local y = coastY + (WATER - 3 - coastY) * k - 2 -- -2: oppervlak ligt ~2 boven de vulhoogte
			local m = if t > 0.55 then Enum.Material.Sand else mat[s[1]][s[2]]
			if m == Enum.Material.Rock or m == Enum.Material.Slate or m == Enum.Material.Cobblestone then
				m = Enum.Material.Ground
			end
			local bottom = 20
			T:FillBlock(
				CFrame.new(x0 + i * CELL, (bottom + y) / 2, z0 + j * CELL),
				Vector3.new(CELL, y - bottom, CELL),
				m
			)
			filled += 1
		end
	end
	if i % 10 == 0 then
		task.wait()
	end
end
return ZONE .. ": " .. filled .. " cellen aangegroeid"
