-- Lava Land: eiland 5, noordoost van de hub, schuine brug vanaf de noordoostrand. Draait in Studio (Edit).
-- Alleen het terrein: basalt met asvlakken, een vulkaan met krater vol lava (CrackedLava) en twee
-- lavastromen langs de helling. Spannend, niet donker: de grond blijft licht genoeg (harde regel).
-- Props en poort: lava_land_props.luau.
local T = workspace.Terrain
local M = Enum.Material
local WATER, RES = 48, 4
local ISL = { cx = 490, cz = -480, rx = 185, rz = 155 }
local VOLCANO = { x = 530, z = -520, r = 105, h = 105, crater = 22 }
local BRIDGE = { ax = 160, az = -160, bx = 385, bz = -380, w = 13 }

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function fbm(x, z, s)
	local v, amp, f = 0, 1, 1 / s
	for o = 1, 4 do
		v += math.noise(x * f, z * f, 9.1 * o) * amp
		amp *= 0.5
		f *= 2
	end
	return v
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	local a = math.atan2(dz, dx)
	return math.sqrt(dx * dx + dz * dz) / (1 + 0.1 * math.sin(a * 7 + 1) + 0.05 * math.sin(a * 13))
end
-- afstand tot de brug (lijnstuk) en positie erlangs (0..1)
local function bridgeDist(x, z)
	local abx, abz = BRIDGE.bx - BRIDGE.ax, BRIDGE.bz - BRIDGE.az
	local t = ((x - BRIDGE.ax) * abx + (z - BRIDGE.az) * abz) / (abx * abx + abz * abz)
	local cx, cz = BRIDGE.ax + abx * math.clamp(t, 0, 1), BRIDGE.az + abz * math.clamp(t, 0, 1)
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2), t
end
-- lavastroom: kronkelende geul van de krater naar zee (hoek a)
local function river(x, z, a)
	local dx, dz = x - VOLCANO.x, z - VOLCANO.z
	local along = dx * math.cos(a) + dz * math.sin(a)
	local side = -dx * math.sin(a) + dz * math.cos(a)
	side += math.sin(along / 25) * 9
	if along < VOLCANO.crater or along > 175 then
		return 99
	end
	return math.abs(side)
end

local function heightAt(x, z)
	local best, mat = 18, M.Basalt
	local d = ell(x, z)
	if d < 1.3 then
		local inner = smooth((1.05 - d) / 0.3)
		local h = 22 + inner * (32 + fbm(x, z, 70) * 6)
		mat = if fbm(x + 33, z, 40) > 0.2 then M.Ground else M.Basalt
		-- vulkaan: kegel met ruwe flanken en een krater
		local vd = math.sqrt((x - VOLCANO.x) ^ 2 + (z - VOLCANO.z) ^ 2)
		local k = math.clamp(1 - vd / VOLCANO.r, 0, 1)
		local cone = VOLCANO.h * (k ^ 1.3) * (1 + fbm(x, z + 90, 26) * 0.15)
		if vd < VOLCANO.crater then
			-- krater: kom met lava op 80% van de hoogte
			cone = VOLCANO.h * 0.78
			mat = M.CrackedLava
		elseif cone > 10 then
			mat = if fbm(x - 20, z, 20) > 0.25 then M.Rock else M.Basalt
		end
		h += cone * inner
		-- twee lavastromen (alleen een ondiepe geul, geen schade)
		for _, a in { math.rad(200), math.rad(330) } do
			local s = river(x, z, a)
			if s < 7 and vd > VOLCANO.crater then
				h -= (7 - s) * 0.35
				mat = M.CrackedLava
			end
		end
		if h > best then
			best = h
		end
	end
	-- brug vanaf de hub
	local bd, t = bridgeDist(x, z)
	if t > -0.02 and t < 1.04 then
		local hb = 58 - smooth((bd - BRIDGE.w) / 20) * 36
		if hb > best then
			best, mat = hb, M.Cobblestone
		end
	end
	return best, mat
end

local X0, X1, Z0, Z1 = 140, 716, -684, -140
for ci = X0, X1 - 1, 128 do
	for cj = Z0, Z1 - 1, 128 do
		local region = Region3.new(Vector3.new(ci, -40, cj), Vector3.new(ci + 128, 196, cj + 128)):ExpandToGrid(RES)
		local mats, occs = T:ReadVoxels(region, RES)
		local size = mats.Size
		local minp = region.CFrame.Position - region.Size / 2
		for i = 1, size.X do
			local wx = minp.X + (i - 0.5) * RES
			for k = 1, size.Z do
				local wz = minp.Z + (k - 0.5) * RES
				local bd, t = bridgeDist(wx, wz)
				local onBridge = bd < 16 and t > 0
				-- de hub, Crystal Caves (x < 262) en Sunny Dunes (z > -215) niet aanraken
				local other = (wx < 262 and wz < -200) or wz > -215
				if (math.sqrt(wx * wx + wz * wz) >= 245 and not other) or onBridge then
					local h, mat = heightAt(wx, wz)
					for j = 1, size.Y do
						local yb = minp.Y + (j - 1) * RES
						local occ = math.clamp((h - yb) / RES, 0, 1)
						local depth = h - (yb + RES)
						if occ > 0 then
							mats[i][j][k] = if depth > 4 and mat ~= M.Cobblestone then M.Basalt else mat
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
return "lava land terrein klaar"
