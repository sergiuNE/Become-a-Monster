-- Sunny Dunes: eiland 3, oost van de hub, achter de oostklif (x 225). Draait in Studio (Edit).
-- Alleen het terrein: zandduinen met ribbels, een oase met water en gras, een zandsteen-tafelberg
-- en een stenen brug vanaf de oostrand van de hub. Props en poort: sunny_dunes_props.luau.
local T = workspace.Terrain
local M = Enum.Material
local WATER, RES = 48, 4
local ISL = { cx = 580, cz = 0, rx = 235, rz = 205 }
local OASIS = { x = 540, z = 80, r = 34 }
local MESA = { x = 650, z = -100, r = 58 }
local HILLS = { { 500, -70, 75, 16 }, { 705, 70, 70, 14 }, { 440, 120, 50, 9 } } -- x, z, straal, hoogte

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function fbm(x, z, s)
	local v, amp, f = 0, 1, 1 / s
	for o = 1, 4 do
		v += math.noise(x * f, z * f, 3.3 * o) * amp
		amp *= 0.5
		f *= 2
	end
	return v
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	local a = math.atan2(dz, dx)
	return math.sqrt(dx * dx + dz * dz) / (1 + 0.08 * math.sin(a * 5 + 1) + 0.05 * math.sin(a * 13))
end

local function heightAt(x, z)
	local best, mat = 18, M.Sand
	local d = ell(x, z)
	if d < 1.3 then
		local inner = smooth((1.05 - d) / 0.3)
		-- duinen: lange golven met een wiebel, plus grote zandheuvels
		local ridge = (math.sin((x * 0.8 + z * 0.45) / 15 + fbm(x, z, 120) * 2.2) + 1) * 4
		local hills = 0
		for _, hl in HILLS do
			local dd = math.sqrt((x - hl[1]) ^ 2 + (z - hl[2]) ^ 2)
			hills += hl[4] * smooth(1 - dd / hl[3])
		end
		local h = 22 + inner * (30 + ridge + hills + fbm(x, z, 70) * 5)
		mat = M.Sand
		-- oase: kom met water, gras eromheen
		local od = math.sqrt((x - OASIS.x) ^ 2 + (z - OASIS.z) ^ 2)
		if od < OASIS.r + 26 then
			local bowl = smooth((OASIS.r + 26 - od) / 26)
			h = h + ((WATER - 4) - h) * bowl
			if od > OASIS.r - 2 and h > WATER - 1 then
				mat = M.LeafyGrass
			end
		end
		-- tafelberg van zandsteen, randen in lagen van 6
		local ang = math.atan2(z - MESA.z, x - MESA.x)
		local md = math.sqrt((x - MESA.x) ^ 2 + (z - MESA.z) ^ 2) / (1 + 0.12 * math.sin(ang * 4) + 0.06 * math.sin(ang * 9))
		if md < MESA.r + 12 then
			local m = smooth((MESA.r + 12 - md) / 12)
			local layered = math.floor((96 * m + h * (1 - m)) / 6) * 6
			if layered > h then
				h = layered
				mat = if m < 0.97 then M.Sandstone else M.Sand
			end
		end
		if h > best then
			best = h
		end
	end
	-- brug vanaf de oostrand van de hub
	if x >= 214 and x <= 372 then
		local hb = 57 - smooth((math.abs(z) - 13) / 20) * 34
		if hb > best then
			best, mat = hb, M.Cobblestone
		end
	end
	return best, mat
end

local X0, X1, Z0, Z1 = 212, 836, -236, 236
for ci = X0, X1 - 1, 128 do
	for cj = Z0, Z1 - 1, 128 do
		local region = Region3.new(Vector3.new(ci, -40, cj), Vector3.new(ci + 128, 120, cj + 128)):ExpandToGrid(RES)
		local mats, occs = T:ReadVoxels(region, RES)
		local size = mats.Size
		local minp = region.CFrame.Position - region.Size / 2
		for i = 1, size.X do
			local wx = minp.X + (i - 0.5) * RES
			for k = 1, size.Z do
				local wz = minp.Z + (k - 0.5) * RES
				-- de hub zelf niet aanraken, behalve de brug
				if math.sqrt(wx * wx + wz * wz) >= 245 or (math.abs(wz) < 16 and wx > 214) then
					local h, mat = heightAt(wx, wz)
					for j = 1, size.Y do
						local yb = minp.Y + (j - 1) * RES
						local occ = math.clamp((h - yb) / RES, 0, 1)
						local depth = h - (yb + RES)
						if occ > 0 then
							mats[i][j][k] = if depth > 4 and mat ~= M.Cobblestone then M.Sandstone else mat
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
return "sunny dunes terrein klaar"
