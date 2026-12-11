-- Lava Land props: gloeiende lavapoel in de krater, gloeiende lavastromen (neon + licht, geen schade),
-- vuurbomen, magmarotsen, obsidiaan, vuurschalen langs het pad, ketel (tag ZoneCauldron), poort met slot
-- aan de noordoostrand van de hub (tag ZoneGate), borden, brugleuning en Entrance.
-- Gebruikt ServerStorage.PropMeshes (EmberTree, MagmaRock, ObsidianSpire, FireBrazier).
-- Maakt workspace.LavaLand opnieuw. Draai eerst lava_land_terrain.luau.
local CS = game:GetService("CollectionService")
local PM = game:GetService("ServerStorage").PropMeshes
local M = Enum.Material
local WATER = 48
local ISL = { cx = 490, cz = -480, rx = 185, rz = 155 }
local VOLCANO = { x = 530, z = -520, r = 105, crater = 22 }
local A, B = Vector3.new(160, 0, -160), Vector3.new(385, 0, -380)
local DIR = (B - A).Unit
local SIDE = Vector3.new(-DIR.Z, 0, DIR.X)
local LAVA = Color3.fromRGB(255, 110, 20)
local rng = Random.new(55)

local old = workspace:FindFirstChild("LavaLand")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "LavaLand"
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
local function light(parent, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 140, 50)
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	return math.sqrt(dx * dx + dz * dz)
end

-- lavapoel in de krater
local crater = ground(VOLCANO.x, VOLCANO.z)
if crater then
	local pool = part({ Name = "LavaPool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, VOLCANO.crater * 2 - 4, VOLCANO.crater * 2 - 4), CFrame = CFrame.new(crater + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = LAVA, Material = M.Neon })
	light(pool, 60, 3)
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(200, 190, 185)
	smoke.Opacity = 0.08
	smoke.RiseVelocity = 6
	smoke.Size = 14
	smoke.Parent = pool
	local sparks = Instance.new("Sparkles")
	sparks.SparkleColor = Color3.fromRGB(255, 200, 60)
	sparks.Parent = pool
end
-- gloeiende lavastromen: twee langs de geulen van het terrein, een op de zuidflank (zichtbaar vanaf de brug)
local flowPoints: { Vector3 } = {}
for _, a in { math.rad(200), math.rad(330), math.rad(100) } do
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local side = Vector3.new(-math.sin(a), 0, math.cos(a))
	local prev
	local n = 0
	for along = VOLCANO.crater + 4, 172, 6 do
		local c = Vector3.new(VOLCANO.x, 0, VOLCANO.z) + dir * along - side * (math.sin(along / 25) * 9)
		local g = ground(c.X, c.Z)
		if g and g.Y > WATER then
			local here = g + Vector3.new(0, 0.35, 0)
			table.insert(flowPoints, here)
			if prev then
				local mid = (prev + here) / 2
				local seg = part({ Name = "LavaFlow", Size = Vector3.new(7, 0.6, (here - prev).Magnitude + 1), CFrame = CFrame.lookAt(mid, here), Color = LAVA:Lerp(Color3.fromRGB(255, 60, 20), n % 3 / 3), Material = M.Neon })
				n += 1
				if n % 4 == 0 then
					light(seg, 26, 1.6)
				end
			end
			prev = here
		end
	end
end

-- vuurbomen, magmarotsen en obsidiaan op de vlakke delen
local function nearFlow(p: Vector3): boolean
	for _, f in flowPoints do
		if (Vector3.new(f.X, 0, f.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude < 9 then
			return true
		end
	end
	return false
end
local counts = { EmberTree = 0, MagmaRock = 0, ObsidianSpire = 0 }
local want = { EmberTree = 32, MagmaRock = 18, ObsidianSpire = 10 }
for _ = 1, 3000 do
	local x = rng:NextNumber(ISL.cx - ISL.rx, ISL.cx + ISL.rx)
	local z = rng:NextNumber(ISL.cz - ISL.rz, ISL.cz + ISL.rz)
	local vd = math.sqrt((x - VOLCANO.x) ^ 2 + (z - VOLCANO.z) ^ 2)
	local p = Vector3.new(x, 0, z) - A
	local onPath = math.abs(p:Dot(SIDE)) < 18 and p:Dot(DIR) < (B - A).Magnitude + 60
	if ell(x, z) < 0.88 and vd > VOLCANO.r * 0.55 and not onPath then
		local g, mat = ground(x, z)
		if g and g.Y > WATER + 3 and mat ~= M.CrackedLava and not nearFlow(g) then
			local r = rng:NextNumber()
			if counts.EmberTree < want.EmberTree and r < 0.55 then
				counts.EmberTree += 1
				prop("EmberTree", g, rng:NextNumber(1.3, 2), rng:NextNumber(0, 6.28), true)
			elseif counts.MagmaRock < want.MagmaRock and r < 0.85 then
				counts.MagmaRock += 1
				prop("MagmaRock", g - Vector3.new(0, 1, 0), rng:NextNumber(1, 2), rng:NextNumber(0, 6.28), false)
			elseif counts.ObsidianSpire < want.ObsidianSpire then
				counts.ObsidianSpire += 1
				prop("ObsidianSpire", g, rng:NextNumber(1.1, 1.8), rng:NextNumber(0, 6.28), false)
			end
		end
	end
	if counts.EmberTree >= want.EmberTree and counts.MagmaRock >= want.MagmaRock and counts.ObsidianSpire >= want.ObsidianSpire then
		break
	end
end

local function sign(pos, yaw, text, color, w, h)
	part({ Size = Vector3.new(1.2, h + 6, 1.2), Position = pos + Vector3.new(0, (h + 6) / 2, 0), Color = Color3.fromRGB(60, 50, 50), Material = M.Basalt }, true)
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
local yaw = math.atan2(-DIR.X, -DIR.Z) -- bord kijkt naar wie aankomt

-- ketel met rood drankje bij de aankomst
local cxz = B + DIR * 30 - SIDE * 24 -- vlakke plek (gemeten), niet aan de rand van de helling
local cpos = ground(cxz.X, cxz.Z) or Vector3.new(cxz.X, 58, cxz.Z)
local caul = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 12, 12), CFrame = CFrame.new(cpos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(45, 35, 35), Material = M.Metal }, true)
caul.Name = "LavaCauldron"
caul:SetAttribute("Zone", "LavaLand")
CS:AddTag(caul, "ZoneCauldron")
local brew = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(cpos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 50, 40), Material = M.Neon })
light(brew, 18, 1.2)
local s1 = cpos + SIDE * 12
sign(s1, yaw, "RED POTION", Color3.fromRGB(220, 50, 40), 18, 5)
local s2xz = B + DIR * 10 - SIDE * 20
sign(ground(s2xz.X, s2xz.Z) or cpos, yaw, "LAVA LAND", Color3.fromRGB(240, 90, 30), 24, 6)

-- vuurschalen langs het pad naar de vulkaan
for i = 1, 6 do
	local c = B + DIR * (10 + i * 22)
	for _, s in { -1, 1 } do
		local p = c + SIDE * 10 * s
		local g = ground(p.X, p.Z)
		if g and g.Y > WATER then
			local f = prop("FireBrazier", g, 1.4, yaw, false)
			local fire = Instance.new("Fire")
			fire.Size = 4
			fire.Heat = 5
			fire.Color = Color3.fromRGB(255, 140, 40)
			fire.SecondaryColor = Color3.fromRGB(255, 220, 80)
			fire.Parent = f
			if i % 2 == 0 then
				light(f, 22, 1.4)
			end
		end
	end
end

-- brugleuning van basalt met gloeiende knoppen
for _, s in { -12.5, 12.5 } do
	local prev
	for d = 24, (B - A).Magnitude + 8, 11 do
		local p = A + DIR * d + SIDE * s
		local g = ground((A + DIR * d + SIDE * s * 0.85).X, (A + DIR * d + SIDE * s * 0.85).Z)
		if g then
			local here = Vector3.new(p.X, g.Y + 4.5, p.Z)
			part({ Size = Vector3.new(1.4, 5, 1.4), Position = Vector3.new(p.X, g.Y + 2.5, p.Z), Color = Color3.fromRGB(55, 45, 45), Material = M.Basalt }, true)
			part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), Position = Vector3.new(p.X, g.Y + 5.3, p.Z), Color = LAVA, Material = M.Neon })
			if prev then
				local mid = (prev + here) / 2
				part({ Size = Vector3.new(0.5, 0.5, (here - prev).Magnitude), CFrame = CFrame.lookAt(mid, here), Color = Color3.fromRGB(80, 60, 55), Material = M.Metal }, true)
			end
			prev = here
		end
	end
end

-- poort met slot aan de noordoostrand van de hub (dwars op de brug)
local gxz = A + DIR * 12
local gy = (ground(gxz.X, gxz.Z) or Vector3.new(0, 58, 0)).Y
local gateBase = Vector3.new(gxz.X, gy, gxz.Z)
local gcf = CFrame.lookAt(gateBase, gateBase + DIR)
local gate = part({ Size = Vector3.new(26, 24, 1.5), CFrame = gcf * CFrame.new(0, 12, 0), Color = Color3.fromRGB(255, 120, 40), Material = M.ForceField, Transparency = 0.45 }, true)
gate.Name = "Gate"
gate:SetAttribute("Zone", "LavaLand")
CS:AddTag(gate, "ZoneGate")
for _, sx in { -14, 14 } do
	part({ Size = Vector3.new(4, 28, 4), CFrame = gcf * CFrame.new(sx, 14, 0), Color = Color3.fromRGB(55, 45, 45), Material = M.Basalt }, true)
	local orb = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), CFrame = gcf * CFrame.new(sx, 30, 0), Color = LAVA, Material = M.Neon })
	light(orb, 16, 1)
end
local lockPos = (gcf * CFrame.new(-22, -1, 6)).Position
local lock = sign(lockPos, yaw, "LOCKED: 400000 CANDY\nPRESS E TO UNLOCK", Color3.fromRGB(230, 50, 90), 20, 6)
lock:SetAttribute("LockFor", "LavaLand")
CS:AddTag(lock, "ZoneLockVisual")
local entrance = part({ Size = Vector3.new(4, 1, 4), CFrame = gcf * CFrame.new(0, 1, 10), Transparency = 1 })
entrance.Name = "Entrance"
root.PrimaryPart = entrance
root.Parent = workspace
return ("lava land: %d onderdelen, bomen %d, rotsen %d, obsidiaan %d"):format(#root:GetDescendants(), counts.EmberTree, counts.MagmaRock, counts.ObsidianSpire)
