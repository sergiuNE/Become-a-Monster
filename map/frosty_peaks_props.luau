-- Frosty Peaks props: iglodorp met kampvuur, sneeuwpoppen, dennenbossen, ijsrotsen, ijskristal op de top,
-- ketel (tag ZoneCauldron), poort met slot aan het zuidstrand van de hub (tag ZoneGate), borden,
-- brugleuning en Entrance. Gebruikt ServerStorage.PropMeshes (SnowPine, IceRock, Igloo, Snowman).
-- Maakt workspace.FrostyPeaks opnieuw. Draai eerst frosty_peaks_terrain.luau.
local CS = game:GetService("CollectionService")
local PM = game:GetService("ServerStorage").PropMeshes
local M = Enum.Material
local WATER = 48
local ISL = { cx = 60, cz = 590, rx = 230, rz = 185 }
local LAKE = { x = -45, z = 535, r = 38 }
local PEAKS = { { 115, 660, 105 }, { -75, 690, 70 } }
local VILLAGE = { x = 150, z = 505 }
local rng = Random.new(44)
local old = workspace:FindFirstChild("FrostyPeaks")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "FrostyPeaks"
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), rp)
	return hit and hit.Position, hit and hit.Material
end
local function part(props, solid)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = solid == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		p.Shape = props.Shape
		props.Shape = nil
	end
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = props.Parent or root
	return p
end
local function prop(name, pos, scale, yaw, trunk)
	local m = PM[name]:Clone()
	m.Size = m.Size * scale
	m.Anchored = true
	m.CFrame = CFrame.new(pos + Vector3.new(0, m.Size.Y / 2 - 0.6, 0)) * CFrame.Angles(0, yaw, 0)
	m.CanCollide = not trunk
	m.Parent = root
	if trunk then
		local t = part({ Name = m.Name .. "Trunk", Size = Vector3.new(1.6 * scale, m.Size.Y * 0.6, 1.6 * scale), Transparency = 1 }, true)
		t.Position = pos + Vector3.new(0, m.Size.Y * 0.3, 0)
		t.CastShadow = false
	end
	return m
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	return math.sqrt(dx * dx + dz * dz)
end
local function free(x, z)
	if math.abs(x) < 18 and z < 470 then
		return false
	end
	if math.sqrt((x - LAKE.x) ^ 2 + (z - LAKE.z) ^ 2) < LAKE.r + 6 then
		return false
	end
	if math.sqrt((x - VILLAGE.x) ^ 2 + (z - VILLAGE.z) ^ 2) < 40 then
		return false
	end
	for _, p in PEAKS do
		if math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) < p[3] * 0.45 then
			return false
		end
	end
	return true
end

-- iglodorp met kampvuur
for i = 1, 4 do
	local a = i / 4 * math.pi * 2 + 0.4
	local g = ground(VILLAGE.x + math.cos(a) * 22, VILLAGE.z + math.sin(a) * 22)
	if g then
		prop("Igloo", g - Vector3.new(0, 1, 0), 2.1, -a - math.pi / 2, false)
	end
end
local fire = ground(VILLAGE.x, VILLAGE.z)
if fire then
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 8, 8), CFrame = CFrame.new(fire + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(110, 110, 120), Material = M.Slate }, true)
	local f = part({ Size = Vector3.new(2, 2, 2), Position = fire + Vector3.new(0, 1.5, 0), Transparency = 1 })
	local fl = Instance.new("Fire")
	fl.Size = 5
	fl.Heat = 6
	fl.Parent = f
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 170, 80)
	l.Range = 24
	l.Brightness = 1.5
	l.Parent = f
end
-- sneeuwpoppen rond het meer en het dorp
for i = 1, 7 do
	local cx = if i <= 4 then LAKE.x else VILLAGE.x
	local cz = if i <= 4 then LAKE.z else VILLAGE.z
	local r = if i <= 4 then LAKE.r + 9 else 34
	local a = i * 1.7
	local g = ground(cx + math.cos(a) * r, cz + math.sin(a) * r)
	if g then
		prop("Snowman", g, rng:NextNumber(1.2, 1.6), math.atan2(cx - g.X, cz - g.Z) + math.pi, false)
	end
end
-- dennenbossen (in groepjes) en ijsrotsen
local counts = { SnowPine = 0, IceRock = 0 }
for _ = 1, 3000 do
	local x = rng:NextNumber(ISL.cx - ISL.rx, ISL.cx + ISL.rx)
	local z = rng:NextNumber(ISL.cz - ISL.rz, ISL.cz + ISL.rz)
	if ell(x, z) < 0.88 and free(x, z) then
		local g, mat = ground(x, z)
		if g and g.Y > WATER + 3 and (mat == M.Snow or mat == M.Glacier) then
			local clump = math.noise(x / 60, z / 60, 3) > -0.05
			if counts.SnowPine < 55 and clump then
				counts.SnowPine += 1
				prop("SnowPine", g, rng:NextNumber(1.3, 2.3), rng:NextNumber(0, 6.28), true)
			elseif counts.IceRock < 9 and rng:NextNumber() < 0.05 then
				counts.IceRock += 1
				prop("IceRock", g, rng:NextNumber(1.3, 1.9), rng:NextNumber(0, 6.28), false)
			end
		end
	end
	if counts.SnowPine >= 55 and counts.IceRock >= 9 then
		break
	end
end
-- gloeiend ijskristal op de grote berg (landmark)
local top = ground(PEAKS[1][1], PEAKS[1][2])
if top then
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local h = 14 + i * 2
		local base = top + Vector3.new(math.cos(a) * 5, -3, math.sin(a) * 5)
		local cf = CFrame.new(base) * CFrame.Angles(math.sin(a) * 0.3, 0, math.cos(a) * 0.3) * CFrame.new(0, h / 2, 0)
		part({ Size = Vector3.new(h * 0.3, h, h * 0.3), CFrame = cf * CFrame.Angles(0, math.rad(45), 0), Color = Color3.fromRGB(150, 230, 255), Material = M.Glass, Transparency = 0.1 }, true)
		part({ Size = Vector3.new(h * 0.2, h * 0.3, h * 0.2), CFrame = cf * CFrame.new(0, h * 0.6, 0) * CFrame.Angles(0, math.rad(45), math.rad(45)), Color = Color3.fromRGB(120, 220, 255), Material = M.Neon })
	end
end
local function sign(pos, yaw, text, color, w, h)
	part({ Size = Vector3.new(1.2, h + 6, 1.2), Position = pos + Vector3.new(0, (h + 6) / 2, 0), Color = Color3.fromRGB(110, 80, 60), Material = M.Wood }, true)
	local b = part({ Size = Vector3.new(w, h, 0.8), CFrame = CFrame.new(pos + Vector3.new(0, h / 2 + 5, 0)) * CFrame.Angles(0, yaw, 0), Color = color, Material = M.SmoothPlastic }, true)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = Color3.new(1, 1, 1)
		local s = Instance.new("UIStroke")
		s.Thickness = 6
		s.Parent = t
		t.Parent = g
		g.Parent = b
	end
	return b
end
-- ketel met blauw drankje bij de aankomst
local cpos = ground(34, 452) or Vector3.new(34, 56, 452)
local caul = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 12, 12), CFrame = CFrame.new(cpos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(40, 55, 80), Material = M.Metal }, true)
caul.Name = "FrostCauldron"
caul:SetAttribute("Zone", "FrostyPeaks")
CS:AddTag(caul, "ZoneCauldron")
part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(cpos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(60, 170, 255), Material = M.Neon })
sign(cpos + Vector3.new(8, 0, -12), 0, "BLUE POTION", Color3.fromRGB(50, 130, 230), 18, 5)
sign((ground(-28, 440) or cpos), 0, "FROSTY PEAKS", Color3.fromRGB(70, 160, 240), 24, 6)
-- brugleuning met sneeuwballen op de palen
local wood = Color3.fromRGB(150, 110, 80)
for _, sx in { -12.5, 12.5 } do
	local prev
	for z = 222, 418, 10 do
		local g = ground(sx * 0.85, z)
		if g then
			local here = Vector3.new(sx, g.Y + 4.5, z)
			part({ Size = Vector3.new(1.2, 5, 1.2), Position = Vector3.new(sx, g.Y + 2.5, z), Color = wood, Material = M.Wood }, true)
			part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 1.6, 1.6), Position = Vector3.new(sx, g.Y + 5.2, z), Color = Color3.new(1, 1, 1), Material = M.Snow })
			if prev then
				local mid = (prev + here) / 2
				part({ Size = Vector3.new(0.5, 0.5, (here - prev).Magnitude), CFrame = CFrame.lookAt(mid, here), Color = Color3.fromRGB(235, 225, 205), Material = M.Fabric }, true)
			end
			prev = here
		end
	end
end
-- poort met slot aan het zuidstrand van de hub
local gateBase = Vector3.new(0, 57.8, 214)
local gate = part({ Size = Vector3.new(26, 24, 1.5), Position = gateBase + Vector3.new(0, 12, 0), Color = Color3.fromRGB(120, 210, 255), Material = M.ForceField, Transparency = 0.45 }, true)
gate.Name = "Gate"
gate:SetAttribute("Zone", "FrostyPeaks")
CS:AddTag(gate, "ZoneGate")
for _, sx in { -14, 14 } do
	part({ Size = Vector3.new(4, 28, 4), Position = gateBase + Vector3.new(sx, 14, 0), Color = Color3.fromRGB(200, 235, 255), Material = M.Glacier }, true)
	part({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), Position = gateBase + Vector3.new(sx, 30, 0), Color = Color3.fromRGB(90, 200, 255), Material = M.Neon })
end
local lock = sign(gateBase + Vector3.new(-22, -1, -6), 0, "LOCKED: 50000 CANDY\nPRESS E TO UNLOCK", Color3.fromRGB(230, 50, 90), 20, 6)
lock:SetAttribute("LockFor", "FrostyPeaks")
CS:AddTag(lock, "ZoneLockVisual")
local entrance = part({ Size = Vector3.new(4, 1, 4), Position = gateBase + Vector3.new(0, 1, -10), Transparency = 1 })
entrance.Name = "Entrance"
root.PrimaryPart = entrance
root.Parent = workspace
return ("frosty peaks: %d onderdelen, dennen %d, ijsrotsen %d"):format(#root:GetDescendants(), counts.SnowPine, counts.IceRock)
