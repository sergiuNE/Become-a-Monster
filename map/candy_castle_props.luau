-- Candy Castle props: het snoepkasteel bovenop de taartheuvel (voorkant naar de brug), lollipopbomen,
-- gumdropstruiken, reuzenzuurstokken, een cupcakedorpje, ketel (tag ZoneCauldron), poort met slot aan het
-- kasseienpad zuidoost van de hub (tag ZoneGate), borden, brugleuning en Entrance.
-- Gebruikt ServerStorage.PropMeshes (CandyCastleKeep, LollipopTree, GumdropBush, GiantCandyCane, CupcakeHouse).
-- Maakt workspace.CandyCastle opnieuw. Draai eerst candy_castle_terrain.luau.
local CS = game:GetService("CollectionService")
local PM = game:GetService("ServerStorage").PropMeshes
local M = Enum.Material
local WATER = 48
local ISL = { cx = 530, cz = 430, rx = 175, rz = 150 }
local CAKE = { x = 575, z = 470, r = 62 }
local CHOCO = { x = 455, z = 470, r = 26 }
local VILLAGE = { x = 640, z = 350 }
local A, B = Vector3.new(150, 0, 150), Vector3.new(395, 0, 330)
local DIR = (B - A).Unit
local SIDE = Vector3.new(-DIR.Z, 0, DIR.X)
local PINK = Color3.fromRGB(255, 120, 190)
local rng = Random.new(66)

local old = workspace:FindFirstChild("CandyCastle")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "CandyCastle"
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
		local t = part({ Name = m.Name .. "Trunk", Size = Vector3.new(1.2 * scale, m.Size.Y * 0.6, 1.2 * scale), Transparency = 1 }, true)
		t.Position = pos + Vector3.new(0, m.Size.Y * 0.3, 0)
		t.CastShadow = false
	end
	return m
end
local function ell(x, z)
	local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
	return math.sqrt(dx * dx + dz * dz)
end
local yaw = math.atan2(-DIR.X, -DIR.Z) -- kijkt naar wie over de brug aankomt

-- kasteel bovenop de taart, voorkant naar de brug
local top = ground(CAKE.x, CAKE.z)
if top then
	local castle = prop("CandyCastleKeep", top - Vector3.new(0, 1, 0), 1.25, yaw + math.pi, false)
	castle.Name = "Castle"
end

-- cupcakedorpje
for i = 1, 5 do
	local a = i / 5 * math.pi * 2
	local g = ground(VILLAGE.x + math.cos(a) * 26, VILLAGE.z + math.sin(a) * 26)
	if g and g.Y > WATER + 2 then
		prop("CupcakeHouse", g - Vector3.new(0, 0.5, 0), rng:NextNumber(1.4, 1.8), math.atan2(VILLAGE.x - g.X, VILLAGE.z - g.Z) + math.pi, false)
	end
end
-- zuurstokken rond het chocolademeer
for i = 1, 8 do
	local a = i / 8 * math.pi * 2
	local g = ground(CHOCO.x + math.cos(a) * (CHOCO.r + 9), CHOCO.z + math.sin(a) * (CHOCO.r + 9))
	if g and g.Y > WATER then
		prop("GiantCandyCane", g, rng:NextNumber(5, 6.5), a, false)
	end
end

-- lollipopbomen en gumdropstruiken
local function free(x, z)
	if math.sqrt((x - CAKE.x) ^ 2 + (z - CAKE.z) ^ 2) < CAKE.r + 6 then
		return false
	end
	if math.sqrt((x - CHOCO.x) ^ 2 + (z - CHOCO.z) ^ 2) < CHOCO.r + 14 then
		return false
	end
	if math.sqrt((x - VILLAGE.x) ^ 2 + (z - VILLAGE.z) ^ 2) < 36 then
		return false
	end
	local p = Vector3.new(x, 0, z) - A
	return not (math.abs(p:Dot(SIDE)) < 18 and p:Dot(DIR) < (B - A).Magnitude + 40)
end
local counts = { LollipopTree = 0, GumdropBush = 0 }
for _ = 1, 3000 do
	local x = rng:NextNumber(ISL.cx - ISL.rx, ISL.cx + ISL.rx)
	local z = rng:NextNumber(ISL.cz - ISL.rz, ISL.cz + ISL.rz)
	if ell(x, z) < 0.88 and free(x, z) then
		local g = ground(x, z)
		if g and g.Y > WATER + 3 then
			if counts.LollipopTree < 30 and rng:NextNumber() < 0.6 then
				counts.LollipopTree += 1
				prop("LollipopTree", g, rng:NextNumber(1.4, 2.2), rng:NextNumber(0, 6.28), true)
			elseif counts.GumdropBush < 22 then
				counts.GumdropBush += 1
				prop("GumdropBush", g - Vector3.new(0, 0.5, 0), rng:NextNumber(1.3, 2), rng:NextNumber(0, 6.28), false)
			end
		end
	end
	if counts.LollipopTree >= 30 and counts.GumdropBush >= 22 then
		break
	end
end

local function sign(pos, yawA, text, color, w, h)
	part({ Size = Vector3.new(1.2, h + 6, 1.2), Position = pos + Vector3.new(0, (h + 6) / 2, 0), Color = Color3.fromRGB(255, 255, 255), Material = M.SmoothPlastic }, true)
	local b = part({ Size = Vector3.new(w, h, 0.8), CFrame = CFrame.new(pos + Vector3.new(0, h / 2 + 5, 0)) * CFrame.Angles(0, yawA, 0), Color = color, Material = M.SmoothPlastic }, true)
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

-- ketel met regenboogdrankje bij de aankomst (vlakke plek zoeken)
local function flatSpot(minAlong, maxAlong)
	local best, bs = nil, math.huge
	for along = minAlong, maxAlong, 5 do
		for _, s in { -26, -22, -18, 18, 22, 26 } do
			local c = B + DIR * along + SIDE * s
			local g = ground(c.X, c.Z)
			if g and g.Y > WATER + 3 then
				local lo, hi = g.Y, g.Y
				for _, o in { { -9, 0 }, { 9, 0 }, { 0, -9 }, { 0, 9 }, { -7, -7 }, { 7, 7 }, { -7, 7 }, { 7, -7 } } do
					local y = (ground(c.X + o[1], c.Z + o[2]) or g).Y
					lo, hi = math.min(lo, y), math.max(hi, y)
				end
				if hi - lo < bs then
					best, bs = g, hi - lo
				end
			end
		end
	end
	return best
end
local cpos = flatSpot(15, 50) or (B + DIR * 25 + Vector3.new(0, 56, 0))
local caul = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 12, 12), CFrame = CFrame.new(cpos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 255, 255), Material = M.SmoothPlastic }, true)
caul.Name = "CandyCauldron"
caul:SetAttribute("Zone", "CandyCastle")
CS:AddTag(caul, "ZoneCauldron")
local brew = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(cpos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = PINK, Material = M.Neon })
local sp = Instance.new("Sparkles")
sp.SparkleColor = Color3.fromRGB(255, 200, 240)
sp.Parent = brew
local toPath = (Vector3.new(B.X, cpos.Y, B.Z) + DIR * ((cpos - B):Dot(DIR)) - cpos).Unit
sign(cpos + toPath * 10, yaw, "RAINBOW POTION", Color3.fromRGB(200, 90, 230), 20, 5)
local s2 = B + DIR * 8 - SIDE * 20
sign(ground(s2.X, s2.Z) or cpos, yaw, "CANDY CASTLE", PINK, 24, 6)

-- brugleuning: witte palen met gumdrop-bolletjes in alle kleuren
local GUM = { Color3.fromRGB(255, 90, 160), Color3.fromRGB(255, 220, 60), Color3.fromRGB(120, 220, 255), Color3.fromRGB(150, 255, 140), Color3.fromRGB(200, 130, 255) }
for _, s in { -12.5, 12.5 } do
	local prev
	local i = 0
	for d = 24, (B - A).Magnitude + 8, 11 do
		local p = A + DIR * d + SIDE * s
		local q = A + DIR * d + SIDE * s * 0.85
		local g = ground(q.X, q.Z)
		if g then
			i += 1
			local here = Vector3.new(p.X, g.Y + 4.5, p.Z)
			part({ Size = Vector3.new(1.3, 5, 1.3), Position = Vector3.new(p.X, g.Y + 2.5, p.Z), Color = Color3.new(1, 1, 1), Material = M.SmoothPlastic }, true)
			part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.8, 1.8, 1.8), Position = Vector3.new(p.X, g.Y + 5.4, p.Z), Color = GUM[i % #GUM + 1], Material = M.SmoothPlastic })
			if prev then
				local mid = (prev + here) / 2
				part({ Size = Vector3.new(0.6, 0.6, (here - prev).Magnitude), CFrame = CFrame.lookAt(mid, here), Color = PINK, Material = M.SmoothPlastic }, true)
			end
			prev = here
		end
	end
end

-- poort met slot aan het kasseienpad zuidoost van de hub (dwars op de brug)
local gxz = A + DIR * 14
local gy = (ground(gxz.X, gxz.Z) or Vector3.new(0, 58, 0)).Y
local gateBase = Vector3.new(gxz.X, gy, gxz.Z)
local gcf = CFrame.lookAt(gateBase, gateBase + DIR)
local gate = part({ Size = Vector3.new(26, 24, 1.5), CFrame = gcf * CFrame.new(0, 12, 0), Color = PINK, Material = M.ForceField, Transparency = 0.45 }, true)
gate.Name = "Gate"
gate:SetAttribute("Zone", "CandyCastle")
CS:AddTag(gate, "ZoneGate")
for _, sx in { -14, 14 } do
	for k = 0, 6 do
		-- zuurstokpaal: rood-witte ringen
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 4, 4), CFrame = gcf * CFrame.new(sx, 2 + k * 4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = if k % 2 == 0 then Color3.fromRGB(235, 40, 60) else Color3.new(1, 1, 1), Material = M.SmoothPlastic }, true)
	end
	part({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), CFrame = gcf * CFrame.new(sx, 30, 0), Color = PINK, Material = M.Neon })
end
local lock = sign((gcf * CFrame.new(-22, -1, 6)).Position, yaw, "LOCKED: 3000000 CANDY\nPRESS E TO UNLOCK", Color3.fromRGB(230, 50, 90), 22, 6)
lock:SetAttribute("LockFor", "CandyCastle")
CS:AddTag(lock, "ZoneLockVisual")
local entrance = part({ Size = Vector3.new(4, 1, 4), CFrame = gcf * CFrame.new(0, 1, 10), Transparency = 1 })
entrance.Name = "Entrance"
root.PrimaryPart = entrance
root.Parent = workspace
return ("candy castle: %d onderdelen, lollipops %d, gumdrops %d, gate y %.1f"):format(#root:GetDescendants(), counts.LollipopTree, counts.GumdropBush, gy)
