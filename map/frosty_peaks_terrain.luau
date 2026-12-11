-- Frosty Peaks: eiland 4, zuid van de hub, achter het zuidstrand (z 215). Draait in Studio (Edit).
-- Alleen het terrein: sneeuwvlaktes, een grote berg met tweede piek (rots en ijs op de flanken, sneeuw
-- op de top), een bevroren meer (Ice, glad) en een stenen brug. Props en poort: frosty_peaks_props.luau.
local T = workspace.Terrain
local M = Enum.Material
local WATER, RES = 48, 4
local ISL = { cx = 60, cz = 590, rx = 230, rz = 185 }
local LAKE = { x = -45, z = 535, r = 38 }
local PEAKS = { { 115, 660, 105, 95 }, { -75, 690, 70, 58 } } -- x, z, straal, hoogte

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function fbm(x, z, s)
	local v, amp, f = 0, 1, 1 / s
	for o = 1, 4 do
		v += math.noise(x * f, z * f, 5.7 * o) * amp
		amp *= 0.5
		f *= 2
	end
	return v
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	local a = math.atan2(dz, dx)
	return math.sqrt(dx * dx + dz * dz) / (1 + 0.09 * math.sin(a * 6 + 2) + 0.05 * math.sin(a * 11))
end

local function heightAt(x, z)
	local best, mat = 18, M.Snow
	local d = ell(x, z)
	if d < 1.3 then
		local inner = smooth((1.05 - d) / 0.3)
		local h = 22 + inner * (32 + fbm(x, z, 80) * 6)
		local peak = 0
		for _, p in PEAKS do
			local pd = math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) / p[3]
			-- scherpe top, brede voet, ruwe flanken
			local k = math.clamp(1 - pd, 0, 1)
			peak = math.max(peak, p[4] * (k ^ 1.6) * (1 + fbm(x + 50, z, 30) * 0.18))
		end
		h += peak * inner
		mat = M.Snow
		if peak > 70 then
			mat = M.Snow
		elseif peak > 18 then
			mat = if fbm(x - 70, z, 24) > 0.15 then M.Rock elseif fbm(x, z + 40, 30) > 0 then M.Glacier else M.Snow
		end
		-- bevroren meer: kom tot net boven het water, bovenop ijs
		local ld = math.sqrt((x - LAKE.x) ^ 2 + (z - LAKE.z) ^ 2)
		if ld < LAKE.r + 22 then
			local bowl = smooth((LAKE.r + 22 - ld) / 22)
			h = h + ((WATER + 3) - h) * bowl
			if ld < LAKE.r then
				mat = M.Ice
			end
		end
		if h > best then
			best = h
		end
	end
	-- brug vanaf het zuidstrand van de hub
	if z >= 205 and z <= 418 then
		local hb = 56 - smooth((math.abs(x) - 13) / 20) * 34
		if hb > best then
			best, mat = hb, M.Cobblestone
		end
	end
	return best, mat
end

local X0, X1, Z0, Z1 = -216, 344, 196, 804
for ci = X0, X1 - 1, 128 do
	for cj = Z0, Z1 - 1, 128 do
		local region = Region3.new(Vector3.new(ci, -40, cj), Vector3.new(ci + 128, 220, cj + 128)):ExpandToGrid(RES)
		local mats, occs = T:ReadVoxels(region, RES)
		local size = mats.Size
		local minp = region.CFrame.Position - region.Size / 2
		for i = 1, size.X do
			local wx = minp.X + (i - 0.5) * RES
			for k = 1, size.Z do
				local wz = minp.Z + (k - 0.5) * RES
				-- de hub en het moeras niet aanraken, behalve de brug
				local swamp = wx < -138 and wz < 360
				if not swamp and (math.sqrt(wx * wx + wz * wz) >= 245 or (math.abs(wx) < 16 and wz > 205)) then
					local h, mat = heightAt(wx, wz)
					for j = 1, size.Y do
						local yb = minp.Y + (j - 1) * RES
						local occ = math.clamp((h - yb) / RES, 0, 1)
						local depth = h - (yb + RES)
						if occ > 0 then
							mats[i][j][k] = if depth > 4 and mat ~= M.Cobblestone then M.Rock else mat
							occs[i][j][k] = occ
						elseif yb + RES <= WATER then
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
end
return "frosty peaks terrein klaar"
