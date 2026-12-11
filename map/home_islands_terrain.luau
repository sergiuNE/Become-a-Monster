-- Huis-eilanden: 12 zwevende eilanden van echt terrein op de plots van Config.Home (2 rijen van 6, y 300).
-- Bovenkant vlak (huis, wei, aquarium), een afgeronde graslip aan de rand, de onderkant loopt in rotslagen
-- spits toe, en een vijver met echt water. Draait in Studio (Edit). HomeTemplate zet alleen de props erop.
-- Waarom terrein: de oude cilinders zagen eruit als "een rond ding met blokken" (feedback 11 dec).
local T = workspace.Terrain
local M = Enum.Material
local RES = 4
local ORIGIN = Vector3.new(0, 300, 850)
local SPACING, COLUMNS, SLOTS = 250, 6, 12
local TOP = 298 -- terreinoppervlak ligt ~2 studs boven de hoogtelijn: zo valt het op y 300 (plot)
local POND = Vector3.new(-62, 0, 72) -- lokaal, zelfde plek als in de oude template

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

for slot = 1, SLOTS do
	local col = (slot - 1) % COLUMNS
	local row = (slot - 1) // COLUMNS
	local c = ORIGIN + Vector3.new((col - (COLUMNS - 1) / 2) * SPACING, 0, row * SPACING)
	local seed = slot * 1.7
	local region = Region3.new(c + Vector3.new(-116, -84, -116), c + Vector3.new(116, 8, 116)):ExpandToGrid(RES)
	local mats, occs = T:ReadVoxels(region, RES)
	local size = mats.Size
	local minp = region.CFrame.Position - region.Size / 2
	for i = 1, size.X do
		local lx = minp.X + (i - 0.5) * RES - c.X
		for k = 1, size.Z do
			local lz = minp.Z + (k - 0.5) * RES - c.Z
			local r = math.sqrt(lx * lx + lz * lz)
			local a = math.atan2(lz, lx)
			local R = 98 * (1 + 0.06 * math.sin(a * 5 + seed) + 0.035 * math.sin(a * 11 + seed * 2))
			local d = r / R
			if d < 1 then
				-- bovenkant: vlak, met een afgeronde lip aan de rand
				local top = TOP - smooth((d - 0.84) / 0.16) * 5
				-- onderkant: spits naar beneden, ruw
				local n = math.noise(lx / 24, lz / 24, seed)
				local bottom = TOP - (7 + 62 * (1 - d) ^ 0.75 * (1 + 0.25 * n))
				local pd = (Vector3.new(lx, 0, lz) - POND).Magnitude
				local pond = pd < 12
				if pond then
					top = TOP - 4
				end
				for j = 1, size.Y do
					local yb = minp.Y + (j - 1) * RES
					local yc = yb + RES / 2
					if yc >= bottom and yb < top then
						local depth = top - yc
						occs[i][j][k] = math.clamp((top - yb) / RES, 0, 1)
						mats[i][j][k] = if depth < 3
							then (if d > 0.86 then M.LeafyGrass else M.Grass)
							elseif depth < 9 then M.Ground
							elseif math.noise(lx / 14, yc / 10, lz / 14) > 0.2 then M.Slate
							else M.Rock
					elseif pond and yb >= top and yb < TOP then
						mats[i][j][k], occs[i][j][k] = M.Water, 1
					else
						mats[i][j][k], occs[i][j][k] = M.Air, 0
					end
				end
			end
		end
	end
	T:WriteVoxels(region, RES, mats, occs)
	task.wait()
end
return "huis-eilanden: " .. SLOTS .. " stuks"
