-- Mooiere spawn (draait in Studio, Edit): welkomstpoort met snoepstok-pilaren boven de spawn-pad,
-- wegwijzer naar de gebieden, bloemenperkjes. Maakt workspace.PumpkinTown.SpawnDecor opnieuw.
local pt = workspace.PumpkinTown
local old = pt:FindFirstChild("SpawnDecor")
if old then
	old:Destroy()
end
local m = Instance.new("Model")
m.Name = "SpawnDecor"
local C = Vector3.new(0, 78.8, 32) -- bovenkant van de spawn-pad
local rng = Random.new(9)

local function part(props: { [string]: any }, solid: boolean?): BasePart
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
	p.Parent = m
	return p
end

local function label(p: BasePart, face: Enum.NormalId, text: string, color: Color3?)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Thickness = 5
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = t
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.PaddingTop = UDim.new(0.08, 0)
	pad.PaddingBottom = UDim.new(0.08, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = p
end

local RED, WHITE, ORANGE, PURPLE, GOLD =
	Color3.fromRGB(255, 50, 70), Color3.fromRGB(255, 250, 245), Color3.fromRGB(255, 140, 20), Color3.fromRGB(120, 50, 210), Color3.fromRGB(255, 205, 40)

-- ---------- welkomstpoort ----------
local H = 20
for _, sx in { -13, 13 } do
	for i = 0, H - 1 do -- snoepstok: rood-wit gestreept
		part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3, 3), CFrame = CFrame.new(C + Vector3.new(sx, i + 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = if i % 2 == 0 then RED else WHITE, Material = Enum.Material.SmoothPlastic }, true)
	end
	part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 4.2, Position = C + Vector3.new(sx, H + 1.2, 0), Color = GOLD, Material = Enum.Material.SmoothPlastic })
	part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 5, 5), CFrame = CFrame.new(C + Vector3.new(sx, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = PURPLE, Material = Enum.Material.SmoothPlastic }, true)
end
local beam = part({ Size = Vector3.new(30, 3, 3.2), Position = C + Vector3.new(0, H - 1, 0), Color = PURPLE, Material = Enum.Material.SmoothPlastic }, true)
local sign = part({ Size = Vector3.new(22, 5.5, 1), Position = C + Vector3.new(0, H + 2.6, 0), Color = ORANGE, Material = Enum.Material.SmoothPlastic }, true)
label(sign, Enum.NormalId.Front, "PUMPKIN TOWN")
label(sign, Enum.NormalId.Back, "PUMPKIN TOWN")
part({ Size = Vector3.new(23, 6.5, 0.6), Position = C + Vector3.new(0, H + 2.6, 0), Color = GOLD, Material = Enum.Material.SmoothPlastic })
-- lachende pompoen bovenop
part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 6, Position = C + Vector3.new(0, H + 8, 0), Color = ORANGE, Material = Enum.Material.SmoothPlastic })
part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 0.9, 0.9), CFrame = CFrame.new(C + Vector3.new(0, H + 11.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(90, 160, 40), Material = Enum.Material.SmoothPlastic })
for _, sx in { -1.2, 1.2 } do
	part({ Size = Vector3.new(0.9, 0.9, 0.3), Position = C + Vector3.new(sx, H + 8.6, -3), Color = Color3.fromRGB(60, 30, 20), Material = Enum.Material.SmoothPlastic })
end
part({ Size = Vector3.new(3, 0.6, 0.3), Position = C + Vector3.new(0, H + 7, -3), Color = Color3.fromRGB(60, 30, 20), Material = Enum.Material.SmoothPlastic })
-- hangende lantaarns aan de balk
for _, sx in { -8, 8 } do
	part({ Size = Vector3.new(0.3, 2.5, 0.3), Position = C + Vector3.new(sx, H - 3.7, 0), Color = Color3.fromRGB(60, 40, 30), Material = Enum.Material.SmoothPlastic })
	local l = part({ Size = Vector3.new(1.8, 2.2, 1.8), Position = C + Vector3.new(sx, H - 6, 0), Color = Color3.fromRGB(255, 210, 90), Material = Enum.Material.Neon })
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(255, 200, 110)
	pl.Range = 16
	pl.Brightness = 1.2
	pl.Shadows = false
	pl.Parent = l
end
-- vlaggetjes tussen de pilaren
for i = 0, 10 do
	local x = -11 + i * 2.2
	local y = H - 3.2 - math.sin(i / 10 * math.pi) * 2
	local cols = { RED, GOLD, Color3.fromRGB(70, 200, 255), Color3.fromRGB(110, 220, 60), Color3.fromRGB(255, 110, 200) }
	part({ Size = Vector3.new(1.4, 1.8, 0.2), CFrame = CFrame.new(C + Vector3.new(x, y, 1.8)) * CFrame.Angles(0, 0, math.rad(45)), Color = cols[i % #cols + 1], Material = Enum.Material.SmoothPlastic })
end

-- ---------- wegwijzer ----------
local postPos = C + Vector3.new(-16, 0, -8)
part({ Size = Vector3.new(1.4, 14, 1.4), Position = postPos + Vector3.new(0, 7, 0), Color = Color3.fromRGB(120, 80, 45), Material = Enum.Material.Wood }, true)
local arrows = {
	-- hoek: de pijl wijst naar lokaal -X; 0 = west, -90 = noord, 180 = oost, 90 = zuid
	{ "JUNGLE", math.rad(0), Color3.fromRGB(80, 190, 60) },
	{ "SWAMP", math.rad(45), Color3.fromRGB(110, 140, 70) },
	{ "POTION LAB", math.rad(-90), Color3.fromRGB(150, 80, 230) },
	{ "GALLERY", math.rad(180), Color3.fromRGB(70, 170, 255) },
	{ "SHOP", math.rad(90), Color3.fromRGB(255, 80, 70) },
}
for i, a in arrows do
	local y = 13 - i * 2.1
	local cf = CFrame.new(postPos + Vector3.new(0, y, 0)) * CFrame.Angles(0, a[2], 0) * CFrame.new(-4.2, 0, 0)
	local b = part({ Size = Vector3.new(7.5, 1.7, 0.5), CFrame = cf, Color = a[3], Material = Enum.Material.SmoothPlastic })
	part({ Size = Vector3.new(1.2, 1.2, 0.5), CFrame = cf * CFrame.new(-4.2, 0, 0) * CFrame.Angles(0, 0, math.rad(45)), Color = a[3], Material = Enum.Material.SmoothPlastic })
	label(b, Enum.NormalId.Front, a[1])
	label(b, Enum.NormalId.Back, a[1])
end

-- ---------- bloemenperkjes rond de spawn ----------
local FLOWERS = { Color3.fromRGB(255, 90, 160), Color3.fromRGB(255, 210, 40), Color3.fromRGB(160, 90, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 120, 40) }
for i = 1, 26 do
	local a = i / 26 * math.pi * 2
	if math.abs(math.sin(a)) > 0.35 then -- open aan voor- en achterkant (looproute)
		local p = C + Vector3.new(math.cos(a) * 14.5, -0.6, math.sin(a) * 14.5)
		part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.6, Position = p, Color = Color3.fromRGB(60, 160, 60), Material = Enum.Material.LeafyGrass })
		part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.1, Position = p + Vector3.new(rng:NextNumber(-0.5, 0.5), 1.4, rng:NextNumber(-0.5, 0.5)), Color = FLOWERS[rng:NextInteger(1, #FLOWERS)], Material = Enum.Material.SmoothPlastic })
	end
end

m.Parent = pt
return "spawn decor: " .. #m:GetDescendants() .. " onderdelen"
