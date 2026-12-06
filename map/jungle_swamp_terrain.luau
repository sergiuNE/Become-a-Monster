-- Jungle (west, achter de westpoort) en moeras (zuidwest) als nieuw land aan Pumpkin Town.
-- Draait in Studio (execute_luau, Edit). LET OP: dit is v1 (union). De gebouwde versie herschreef het gebied buiten r=252
-- volledig (grond op diepte: Rock > 9, Ground > 4, anders oppervlak; water tot Y 48; zeebodem 18; X0 = -800) en legde
-- daarna een tweede landbrug (-450, 50) -> (-430, 150) met top 53. Zie het transcript van 6 dec 2026.
-- Voortgang: workspace.Terrain attribuut "JSBuild" ("x/y" of "done").
-- Water staat op Y = 48. Hoogtes hieronder zijn wereld-Y.

local T = workspace.Terrain
local WATER = 48
local RES = 4

local JUNGLE = { cx = -455, cz = -110, rx = 215, rz = 200 }
local SWAMP = { cx = -400, cz = 255, rx = 190, rz = 145 }
local ARENA = { x = -470, z = -120, r = 42, h = 62 } -- open plek van de Jungle King, met ruïnes
local DEN = { x = -420, z = 270, r = 34, h = 50 } -- hol van de Swamp Croc

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function fbm(x: number, z: number, s: number): number
	local v, amp, f = 0, 1, 1 / s
	for o = 1, 4 do
		v += math.noise(x * f, z * f, 3.7 * o) * amp
		amp *= 0.5
		f *= 2
	end
	return v
end

local function ell(r, x, z): number
	local dx, dz = (x - r.cx) / r.rx, (z - r.cz) / r.rz
	-- lobben langs de kust, zodat het geen ovaal is
	local a = math.atan2(dz, dx)
	local wob = 1 + 0.1 * math.sin(a * 5 + r.cx * 0.01) + 0.06 * math.sin(a * 9)
	return math.sqrt(dx * dx + dz * dz) / wob
end

-- brug van de westpoort (-205, 0) naar de jungle
local function bridge(x: number, z: number): number
	local ax, az, bx, bz = -200, 0, -305, -35
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
	local d = math.sqrt((x - ax - t * dx) ^ 2 + (z - az - t * dz) ^ 2)
	return 56 - smooth((d - 16) / 22) * 30
end

-- geeft (hoogte, materiaal) of nil als hier niets komt
local function heightAt(x: number, z: number): (number?, Enum.Material?)
	local best, mat = -999, Enum.Material.Ground
	local dj = ell(JUNGLE, x, z)
	if dj < 1.25 then
		local inner = smooth((1.08 - dj) / 0.3)
		local hills = fbm(x, z, 110) * 11 + math.max(0, fbm(x + 500, z, 60)) * 9
		local h = 26 + inner * (32 + hills)
		local da = math.sqrt((x - ARENA.x) ^ 2 + (z - ARENA.z) ^ 2)
		local fa = smooth((ARENA.r + 30 - da) / 30)
		h = h * (1 - fa) + ARENA.h * fa
		if h > best then
			best = h
			mat = if h < WATER + 1.5 then Enum.Material.Sand elseif da < ARENA.r then Enum.Material.Ground else Enum.Material.LeafyGrass
		end
	end
	local ds = ell(SWAMP, x, z)
	if ds < 1.25 then
		local inner = smooth((1.08 - ds) / 0.3)
		local h = 26 + inner * (21.5 + fbm(x - 300, z, 45) * 5.5)
		local dd = math.sqrt((x - DEN.x) ^ 2 + (z - DEN.z) ^ 2)
		local fd = smooth((DEN.r + 18 - dd) / 18)
		h = h * (1 - fd) + DEN.h * fd
		if h > best then
			best = h
			mat = if h < WATER + 1.2 then Enum.Material.Mud else Enum.Material.Grass
		end
	end
	local hb = bridge(x, z)
	if hb > best then
		best, mat = hb, Enum.Material.LeafyGrass
	end
	if best < 0 then
		return nil, nil
	end
	return best, mat
end

local X0, X1, Z0, Z1 = -740, -196, -340, 440
local Y0, Y1 = -40, 84
local CH = 32 -- kolommen per chunk

local nxc = math.ceil((X1 - X0) / RES / CH)
local nzc = math.ceil((Z1 - Z0) / RES / CH)
T:SetAttribute("JSBuild", "0/" .. nxc * nzc)

task.spawn(function()
	local done = 0
	for ci = 0, nxc - 1 do
		for cj = 0, nzc - 1 do
			local x0 = X0 + ci * CH * RES
			local z0 = Z0 + cj * CH * RES
			local region = Region3.new(Vector3.new(x0, Y0, z0), Vector3.new(x0 + CH * RES, Y1, z0 + CH * RES)):ExpandToGrid(RES)
			local mats, occs = T:ReadVoxels(region, RES)
			local size = mats.Size
			local changed = false
			for i = 1, size.X do
				local wx = region.CFrame.Position.X - region.Size.X / 2 + (i - 0.5) * RES
				for k = 1, size.Z do
					local wz = region.CFrame.Position.Z - region.Size.Z / 2 + (k - 0.5) * RES
					local h, mat = heightAt(wx, wz)
					if h then
						for j = 1, size.Y do
							local yb = region.CFrame.Position.Y - region.Size.Y / 2 + (j - 1) * RES
							local occ = math.clamp((h - yb) / RES, 0, 1)
							if occ > 0 then
								local em = mats[i][j][k]
								if em == Enum.Material.Air or em == Enum.Material.Water then
									mats[i][j][k] = if h - yb > 7 then Enum.Material.Rock elseif h - yb > 3 then Enum.Material.Ground else mat :: Enum.Material
									occs[i][j][k] = occ
									changed = true
								elseif occ > occs[i][j][k] then
									occs[i][j][k] = occ
									changed = true
								end
							end
						end
					end
				end
			end
			if changed then
				T:WriteVoxels(region, RES, mats, occs)
			end
			done += 1
			T:SetAttribute("JSBuild", done .. "/" .. nxc * nzc)
			task.wait()
		end
	end
	T:SetAttribute("JSBuild", "done")
end)

return "gestart: " .. nxc * nzc .. " chunks"
