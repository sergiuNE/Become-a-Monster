-- Sunny Dunes props: palmen rond de oase, cactussen, ruïnes, piramide, ketel (tag ZoneCauldron),
-- poort met slot aan de oostrand van de hub (tag ZoneGate), borden, brugleuning en Entrance.
-- Gebruikt ServerStorage.PropMeshes (DunePalm, DuneCactus, DuneRuin, DunePyramid). Maakt workspace.SunnyDunes opnieuw.
-- Draai eerst sunny_dunes_terrain.luau.
local CS = game:GetService("CollectionService")
local PM = game:GetService("ServerStorage").PropMeshes
local M = Enum.Material
local WATER = 48
local ISL = { cx = 580, cz = 0, rx = 235, rz = 205 }
local OASIS = { x = 540, z = 80, r = 34 }
local MESA = { x = 650, z = -100, r = 58 }
local rng = Random.new(33)

local old = workspace:FindFirstChild("SunnyDunes")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "SunnyDunes"
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), rp)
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
-- mesh-prop op de grond; trunk = onzichtbare botsende stam (voor bomen), anders botst de mesh zelf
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
local function clear(x, z)
	-- niet op de brug/het pad, niet op de tafelberg, niet in de oase
	if math.abs(z) < 16 and x < 420 then
		return false
	end
	if math.sqrt((x - MESA.x) ^ 2 + (z - MESA.z) ^ 2) < MESA.r + 14 then
		return false
	end
	if math.sqrt((x - 520) ^ 2 + (z + 150) ^ 2) < 45 then -- piramide
		return false
	end
	return true
end

-- palmen rond de oase
for i = 1, 12 do
	local a = i / 12 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
	local r = OASIS.r + rng:NextNumber(3, 12)
	local g = ground(OASIS.x + math.cos(a) * r, OASIS.z + math.sin(a) * r)
	if g and g.Y > WATER then
		prop("DunePalm", g, rng:NextNumber(1.2, 1.7), rng:NextNumber(0, 6.28), true)
	end
end
-- verspreid: palmen, cactussen, ruïnes
local counts = { DunePalm = 0, DuneCactus = 0, DuneRuin = 0 }
local want = { DunePalm = 10, DuneCactus = 34, DuneRuin = 5 }
for _ = 1, 2000 do
	local x = rng:NextNumber(ISL.cx - ISL.rx, ISL.cx + ISL.rx)
	local z = rng:NextNumber(ISL.cz - ISL.rz, ISL.cz + ISL.rz)
	if ell(x, z) < 0.86 and clear(x, z) then
		local g, mat = ground(x, z)
		if g and mat == M.Sand and g.Y > WATER + 3 then
			local od = math.sqrt((x - OASIS.x) ^ 2 + (z - OASIS.z) ^ 2)
			local kind = if counts.DuneRuin < want.DuneRuin and rng:NextNumber() < 0.08
				then "DuneRuin"
				elseif counts.DunePalm < want.DunePalm and rng:NextNumber() < 0.25 then "DunePalm"
				elseif counts.DuneCactus < want.DuneCactus then "DuneCactus"
				else nil
			if kind and od > OASIS.r + 14 then
				counts[kind] += 1
				if kind == "DuneRuin" then
					prop(kind, g, rng:NextNumber(1.4, 1.9), rng:NextNumber(0, 6.28), false)
				elseif kind == "DunePalm" then
					prop(kind, g, rng:NextNumber(1.1, 1.5), rng:NextNumber(0, 6.28), true)
				else
					prop(kind, g, rng:NextNumber(0.8, 1.5), rng:NextNumber(0, 6.28), false)
				end
			end
		end
	end
	if counts.DunePalm >= want.DunePalm and counts.DuneCactus >= want.DuneCactus and counts.DuneRuin >= want.DuneRuin then
		break
	end
end

-- piramide als landmark (deur naar het westen, naar de brug)
local pg = ground(520, -150) or Vector3.new(520, 60, -150)
prop("DunePyramid", pg - Vector3.new(0, 2, 0), 2.1, math.rad(-90), false)
-- tafelberg: een paar palmen en een ruïne bovenop
local mg = ground(MESA.x, MESA.z)
if mg then
	prop("DuneRuin", mg, 2.2, 0.4, false)
	for i = 1, 3 do
		local a = i * 2.1
		local g = ground(MESA.x + math.cos(a) * 28, MESA.z + math.sin(a) * 28)
		if g then
			prop("DunePalm", g, 1.3, a, true)
		end
	end
end

-- borden
local function sign(pos: Vector3, yaw: number, text: string, color: Color3, w: number, h: number)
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

-- ketel met gouddrankje bij de aankomst
local cpos = ground(410, -34) or Vector3.new(410, 56, -34)
local caul = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(8, 12, 12), CFrame = CFrame.new(cpos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 45, 30), Material = M.Metal }, true)
caul.Name = "DuneCauldron"
caul:SetAttribute("Zone", "SunnyDunes")
CS:AddTag(caul, "ZoneCauldron")
part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 11, 11), CFrame = CFrame.new(cpos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 200, 30), Material = M.Neon })
sign(cpos + Vector3.new(-12, 0, -8), math.rad(90), "GOLD POTION", Color3.fromRGB(230, 160, 20), 18, 5)
sign((ground(388, 24) or cpos) + Vector3.new(0, 0, 0), math.rad(90), "SUNNY DUNES", Color3.fromRGB(240, 150, 40), 24, 6)

-- brugleuning: houten palen met touw, volgt de hoogte van de brug
local wood = Color3.fromRGB(160, 105, 60)
for _, sz in { -12.5, 12.5 } do
	local prev
	for x = 232, 372, 10 do
		local g = ground(x, sz * 0.85)
		if g then
			local top = g + Vector3.new(0, 4.5, 0)
			part({ Size = Vector3.new(1.2, 5, 1.2), Position = Vector3.new(x, g.Y + 2.5, sz), Color = wood, Material = M.Wood }, true)
			local here = Vector3.new(x, top.Y, sz)
			if prev then
				local mid = (prev + here) / 2
				part({ Size = Vector3.new(0.5, 0.5, (here - prev).Magnitude), CFrame = CFrame.lookAt(mid, here), Color = Color3.fromRGB(235, 215, 170), Material = M.Fabric }, true)
			end
			prev = here
		end
	end
end

-- poort met slot aan de oostrand van de hub
local gateBase = Vector3.new(226, 57.5, 0)
local gate = part({ Size = Vector3.new(1.5, 24, 26), Position = gateBase + Vector3.new(0, 12, 0), Color = Color3.fromRGB(255, 190, 40), Material = M.ForceField, Transparency = 0.45 }, true)
gate.Name = "Gate"
gate:SetAttribute("Zone", "SunnyDunes")
CS:AddTag(gate, "ZoneGate")
for _, sz in { -14, 14 } do
	part({ Size = Vector3.new(4, 28, 4), Position = gateBase + Vector3.new(0, 14, sz), Color = Color3.fromRGB(230, 170, 90), Material = M.Sandstone }, true)
	part({ Shape = Enum.PartType.Ball, Size = Vector3.new(5, 5, 5), Position = gateBase + Vector3.new(0, 30, sz), Color = Color3.fromRGB(255, 200, 30), Material = M.Neon })
end
local lock = sign(gateBase + Vector3.new(-6, 0, -22), math.rad(90), "LOCKED: 5000 CANDY\nPRESS E TO UNLOCK", Color3.fromRGB(230, 50, 90), 20, 6)
lock:SetAttribute("LockFor", "SunnyDunes")
CS:AddTag(lock, "ZoneLockVisual")
local entrance = part({ Size = Vector3.new(4, 1, 4), Position = gateBase + Vector3.new(-8, 1, 0), Transparency = 1 })
entrance.Name = "Entrance"
root.PrimaryPart = entrance
root.Parent = workspace
return ("sunny dunes: %d onderdelen, palmen %d, cactussen %d, ruïnes %d"):format(#root:GetDescendants(), counts.DunePalm, counts.DuneCactus, counts.DuneRuin)
