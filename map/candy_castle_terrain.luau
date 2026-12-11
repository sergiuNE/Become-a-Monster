-- Candy Castle: eiland 6, zuidoost van de hub, schuine brug vanaf het kasseienpad (45 graden). Draait in Studio (Edit).
-- Alleen het terrein: mintgroene vlaktes (Limestone) met roze glazuurvlekken (Pavement), een kasteelheuvel als
-- taart met drie lagen (glazuur en suiker), een chocolademeer (Mud) en een stenen brug.
-- Kleuren: Pavement = roze, Limestone = mint (die twee materialen worden nergens anders gebruikt).
-- Props, kasteel en poort: candy_castle_props.luau.
local T = workspace.Terrain
local M = Enum.Material
local WATER, RES = 48, 4
local ISL = { cx = 530, cz = 430, rx = 175, rz = 150 }
local CAKE = { x = 575, z = 470, tiers = { { 62, 10 }, { 46, 10 }, { 30, 10 } } } -- straal, hoogte per laag
local CHOCO = { x = 455, z = 470, r = 26 }
local BRIDGE = { ax = 150, az = 150, bx = 395, bz = 330, w = 13 }

T:SetMaterialColor(M.Pavement, Color3.fromRGB(255, 160, 205))
T:SetMaterialColor(M.Limestone, Color3.fromRGB(150, 235, 190))

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function fbm(x, z, s)
	local v, amp, f = 0, 1, 1 / s
	for o = 1, 4 do
		v += math.noise(x * f, z * f, 11.3 * o) * amp
		amp *= 0.5
		f *= 2
	end
	return v
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	local a = math.atan2(dz, dx)
	return math.sqrt(dx * dx + dz * dz) / (1 + 0.07 * math.sin(a * 8) + 0.04 * math.sin(a * 13 + 2))
end
local function bridgeDist(x, z)
	local abx, abz = BRIDGE.bx - BRIDGE.ax, BRIDGE.bz - BRIDGE.az
	local t = ((x - BRIDGE.ax) * abx + (z - BRIDGE.az) * abz) / (abx * abx + abz * abz)
	local cx, cz = BRIDGE.ax + abx * math.clamp(t, 0, 1), BRIDGE.az + abz * math.clamp(t, 0, 1)
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2), t
end

local function heightAt(x, z)
	local best, mat = 18, M.Limestone
	local d = ell(x, z)
	if d < 1.3 then
		local inner = smooth((1.05 - d) / 0.3)
		-- zachte glooiende heuveltjes (zoals marshmallows)
		local h = 22 + inner * (32 + math.max(0, fbm(x, z, 55)) * 9)
		mat = if fbm(x + 77, z, 45) > 0.3 then M.Pavement else M.Limestone
		-- taart: drie lagen, elke rand een witte suikerrand
		local cd = math.sqrt((x - CAKE.x) ^ 2 + (z - CAKE.z) ^ 2)
		local top = 0
		for i, t in CAKE.tiers do
			if cd < t[1] then
				top += t[2]
				mat = if cd > t[1] - 4 then M.Snow elseif i % 2 == 1 then M.Pavement else M.Limestone
			end
		end
		if top > 0 then
			h = 22 + 32 + top
		end
		-- chocolademeer
		local od = math.sqrt((x - CHOCO.x) ^ 2 + (z - CHOCO.z) ^ 2)
		if od < CHOCO.r + 16 then
			local bowl = smooth((CHOCO.r + 16 - od) / 16)
			h = h + ((WATER + 2) - h) * bowl
			if od < CHOCO.r then
				mat = M.Mud
			end
		end
		if h > best then
			best = h
		end
	end
	local bd, t = bridgeDist(x, z)
	if t > -0.02 and t < 1.04 then
		local hb = 58 - smooth((bd - BRIDGE.w) / 20) * 36
		if hb > best then
			best, mat = hb, M.Cobblestone
		end
	end
	return best, mat
end

local X0, X1, Z0, Z1 = 132, 708, 132, 612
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
				local bd, t = bridgeDist(wx, wz)
				local onBridge = bd < 16 and t > 0
				-- de hub, Sunny Dunes (z < 215) en Frosty Peaks (x < 300) niet aanraken
				local other = wz < 215 or wx < 300
				if (math.sqrt(wx * wx + wz * wz) >= 245 and not other) or onBridge then
					local h, mat = heightAt(wx, wz)
					for j = 1, size.Y do
						local yb = minp.Y + (j - 1) * RES
						local occ = math.clamp((h - yb) / RES, 0, 1)
						local depth = h - (yb + RES)
						if occ > 0 then
							mats[i][j][k] = if depth > 4 and mat ~= M.Cobblestone then M.Mud else mat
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
return "candy castle terrein klaar"
