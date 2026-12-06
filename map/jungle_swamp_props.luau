-- Decor voor de jungle en het moeras (draait in Studio, Edit). Maakt workspace.JungleSwamp opnieuw.
-- Alles verankerd; klein decor zonder botsing, zonder schaduw en zonder raycast (CanQuery uit).
local WATER = 48
local JUNGLE = { cx = -455, cz = -110, rx = 200, rz = 185 }
local SWAMP = { cx = -400, cz = 255, rx = 175, rz = 130 }
local ARENA = { x = -470, z = -120, r = 42 }
local DEN = { x = -420, z = 270, r = 34 }
local rng = Random.new(77)

local old = workspace:FindFirstChild("JungleSwamp")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "JungleSwamp"
local jungle = Instance.new("Folder", root)
jungle.Name = "Jungle"
local swamp = Instance.new("Folder", root)
swamp.Name = "Swamp"

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }

local function ground(x: number, z: number): (Vector3?, Enum.Material?)
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), rp)
	if not hit then
		return nil, nil
	end
	return hit.Position, hit.Material
end

local function inEll(r, x, z, s)
	local dx, dz = (x - r.cx) / (r.rx * s), (z - r.cz) / (r.rz * s)
	return dx * dx + dz * dz < 1
end

local function part(parent: Instance, props: { [string]: any }, solid: boolean?): BasePart
	local p = Instance.new(props.Shape and "Part" or (props.Class or "Part"))
	props.Class = nil
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = solid == true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then -- vorm eerst, anders zet een bol de maat terug
		p.Shape = props.Shape
		props.Shape = nil
	end
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function cyl(parent, a: Vector3, b: Vector3, d: number, color: Color3, mat: Enum.Material, solid: boolean?)
	local len = (b - a).Magnitude
	return part(parent, {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(len, d, d),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0),
		Color = color,
		Material = mat,
	}, solid)
end

local function ball(parent, pos: Vector3, d: number, color: Color3, mat: Enum.Material)
	return part(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * d, Position = pos, Color = color, Material = mat })
end

local GREENS = { Color3.fromRGB(46, 142, 52), Color3.fromRGB(70, 172, 58), Color3.fromRGB(34, 112, 44), Color3.fromRGB(96, 190, 70) }
local BARK = { Color3.fromRGB(104, 70, 44), Color3.fromRGB(86, 56, 36), Color3.fromRGB(122, 84, 52) }

-- ---------- jungle: dikke bomen met wortels, kruin en lianen ----------
local function jungleTree(base: Vector3)
	local m = Instance.new("Model")
	m.Name = "JungleTree"
	local h = rng:NextNumber(38, 60)
	local d = rng:NextNumber(7, 11)
	local lean = Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
	local top = base + Vector3.new(0, h, 0) + lean
	local bark = BARK[rng:NextInteger(1, #BARK)]
	cyl(m, base - Vector3.new(0, 3, 0), top, d, bark, Enum.Material.Wood, true)
	for i = 1, 5 do -- plankwortels
		local a = i / 5 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		cyl(m, base + Vector3.new(0, 7, 0) + out * d * 0.3, base + out * (d * 1.2) - Vector3.new(0, 1, 0), d * 0.38, bark, Enum.Material.Wood)
	end
	for i = 1, rng:NextInteger(4, 6) do -- kruin
		local off = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-3, 6), rng:NextNumber(-12, 12))
		ball(m, top + off, rng:NextNumber(18, 28), GREENS[rng:NextInteger(1, #GREENS)], Enum.Material.LeafyGrass)
	end
	for i = 1, rng:NextInteger(3, 6) do -- lianen
		local a = rng:NextNumber(0, math.pi * 2)
		local s = top + Vector3.new(math.cos(a) * 11, -4, math.sin(a) * 11)
		local len = rng:NextNumber(12, 28)
		cyl(m, s, s - Vector3.new(0, len, 0), 0.7, Color3.fromRGB(58, 128, 46), Enum.Material.Grass)
		ball(m, s - Vector3.new(0, len, 0), 1.6, Color3.fromRGB(70, 150, 52), Enum.Material.LeafyGrass)
	end
	m.Parent = jungle
end

local function bush(parent, pos: Vector3, big: boolean)
	local s = if big then rng:NextNumber(7, 11) else rng:NextNumber(4, 7)
	for i = 1, 3 do
		ball(parent, pos + Vector3.new(rng:NextNumber(-s / 2, s / 2), s * 0.25, rng:NextNumber(-s / 2, s / 2)), s, GREENS[rng:NextInteger(1, #GREENS)], Enum.Material.LeafyGrass)
	end
	if rng:NextNumber() < 0.35 then -- tropische bloem
		local c = ({ Color3.fromRGB(255, 70, 150), Color3.fromRGB(255, 200, 40), Color3.fromRGB(255, 110, 40) })[rng:NextInteger(1, 3)]
		ball(parent, pos + Vector3.new(0, s * 0.75, 0), 2.2, c, Enum.Material.SmoothPlastic)
	end
end

local trees, bushes = 0, 0
for _ = 1, 3000 do
	local x = rng:NextNumber(JUNGLE.cx - JUNGLE.rx, JUNGLE.cx + JUNGLE.rx)
	local z = rng:NextNumber(JUNGLE.cz - JUNGLE.rz, JUNGLE.cz + JUNGLE.rz)
	if inEll(JUNGLE, x, z, 0.92) and math.sqrt((x - ARENA.x) ^ 2 + (z - ARENA.z) ^ 2) > ARENA.r + 14 then
		local g, mat = ground(x, z)
		if g and g.Y > WATER + 3 and mat ~= Enum.Material.Water then
			if trees < 70 then
				local ok = true
				for _, t in jungle:GetChildren() do
					if t:IsA("Model") and t.Name == "JungleTree" and (t:GetPivot().Position * Vector3.new(1, 0, 1) - g * Vector3.new(1, 0, 1)).Magnitude < 26 then
						ok = false
						break
					end
				end
				if ok then
					jungleTree(g)
					trees += 1
				end
			elseif bushes < 160 then
				bush(jungle, g, rng:NextNumber() < 0.4)
				bushes += 1
			end
		end
	end
	if trees >= 70 and bushes >= 160 then
		break
	end
end

-- ---------- open plek van de Jungle King: ruïnes, fakkels, treden ----------
local STONE = { Color3.fromRGB(128, 128, 120), Color3.fromRGB(104, 106, 100), Color3.fromRGB(150, 148, 138) }
local arenaG = ground(ARENA.x, ARENA.z) or Vector3.new(ARENA.x, 62, ARENA.z)
local ruins = Instance.new("Model", jungle)
ruins.Name = "KingRuins"
for i = 1, 10 do
	local a = i / 10 * math.pi * 2
	local p = Vector3.new(ARENA.x + math.cos(a) * (ARENA.r - 4), 0, ARENA.z + math.sin(a) * (ARENA.r - 4))
	local g = ground(p.X, p.Z) or arenaG
	local h = if i % 3 == 0 then rng:NextNumber(6, 10) else rng:NextNumber(14, 22) -- sommige zijn afgebroken
	part(ruins, { Size = Vector3.new(5, h, 5), CFrame = CFrame.new(g + Vector3.new(0, h / 2 - 1, 0)) * CFrame.Angles(0, a, math.rad(rng:NextNumber(-4, 4))), Color = STONE[rng:NextInteger(1, 3)], Material = Enum.Material.Slate }, true)
	part(ruins, { Size = Vector3.new(5.6, 1.2, 5.6), CFrame = CFrame.new(g + Vector3.new(0, h - 0.6, 0)) * CFrame.Angles(0, a, 0), Color = Color3.fromRGB(70, 160, 58), Material = Enum.Material.LeafyGrass })
	if i % 2 == 1 then -- fakkel
		local t = g + Vector3.new(0, h + 1, 0)
		local f = part(ruins, { Size = Vector3.new(1.4, 1.4, 1.4), Position = t, Color = Color3.fromRGB(255, 150, 40), Material = Enum.Material.Neon })
		local fire = Instance.new("Fire")
		fire.Size = 4
		fire.Heat = 6
		fire.Parent = f
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 170, 80)
		l.Range = 18
		l.Brightness = 1.4
		l.Shadows = false
		l.Parent = f
	end
end
-- grote stenen poort met kroon (de troon van de koning)
local gate = arenaG + Vector3.new(0, 0, ARENA.r - 6)
part(ruins, { Size = Vector3.new(6, 26, 6), Position = gate + Vector3.new(-12, 12, 0), Color = STONE[1], Material = Enum.Material.Slate }, true)
part(ruins, { Size = Vector3.new(6, 26, 6), Position = gate + Vector3.new(12, 12, 0), Color = STONE[1], Material = Enum.Material.Slate }, true)
part(ruins, { Size = Vector3.new(32, 6, 7), Position = gate + Vector3.new(0, 27, 0), Color = STONE[3], Material = Enum.Material.Slate }, true)
part(ruins, { Size = Vector3.new(10, 4, 2), Position = gate + Vector3.new(0, 32, 0), Color = Color3.fromRGB(242, 194, 48), Material = Enum.Material.Foil })
for i = -1, 1 do
	part(ruins, { Size = Vector3.new(2, 3, 2), Position = gate + Vector3.new(i * 3.5, 35, 0), Color = Color3.fromRGB(242, 194, 48), Material = Enum.Material.Foil })
end
part(ruins, { Size = Vector3.new(26, 1.4, 26), Position = arenaG + Vector3.new(0, 0.2, 0), Color = Color3.fromRGB(120, 118, 108), Material = Enum.Material.Cobblestone }, true)

-- ---------- moeras: mangroves op wortels, waterlelies, riet, lichtgevende paddenstoelen, mist ----------
local SWAMPG = { Color3.fromRGB(56, 106, 48), Color3.fromRGB(74, 120, 56), Color3.fromRGB(44, 88, 44) }
local function mangrove(base: Vector3)
	local m = Instance.new("Model")
	m.Name = "Mangrove"
	local lift = rng:NextNumber(5, 8)
	local trunkBase = base + Vector3.new(0, lift, 0)
	local top = trunkBase + Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(16, 24), rng:NextNumber(-2, 2))
	local bark = Color3.fromRGB(92, 72, 52)
	cyl(m, trunkBase, top, rng:NextNumber(3.5, 5), bark, Enum.Material.Wood, true)
	for i = 1, 6 do -- wortelbogen
		local a = i / 6 * math.pi * 2
		local foot = base + Vector3.new(math.cos(a) * 7, -1, math.sin(a) * 7)
		cyl(m, trunkBase + Vector3.new(0, 2, 0), foot, 1.2, bark, Enum.Material.Wood)
	end
	for i = 1, 4 do
		ball(m, top + Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-2, 3), rng:NextNumber(-8, 8)), rng:NextNumber(12, 18), SWAMPG[rng:NextInteger(1, 3)], Enum.Material.LeafyGrass)
	end
	for i = 1, 5 do -- hangend mos
		local s = top + Vector3.new(rng:NextNumber(-8, 8), -4, rng:NextNumber(-8, 8))
		part(m, { Size = Vector3.new(0.6, rng:NextNumber(5, 11), 2.2), CFrame = CFrame.new(s - Vector3.new(0, 4, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = Color3.fromRGB(150, 170, 90), Material = Enum.Material.Fabric })
	end
	m.Parent = swamp
end

local man, lily, reed, shroom = 0, 0, 0, 0
for _ = 1, 4000 do
	local x = rng:NextNumber(SWAMP.cx - SWAMP.rx, SWAMP.cx + SWAMP.rx)
	local z = rng:NextNumber(SWAMP.cz - SWAMP.rz, SWAMP.cz + SWAMP.rz)
	if inEll(SWAMP, x, z, 0.95) and math.sqrt((x - DEN.x) ^ 2 + (z - DEN.z) ^ 2) > DEN.r + 8 then
		local g, mat = ground(x, z)
		if g then
			if mat == Enum.Material.Water then
				if lily < 140 then
					local d = rng:NextNumber(3, 6.5)
					part(swamp, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, d, d), CFrame = CFrame.new(x, WATER + 0.1, z) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(70, 160, 60), Material = Enum.Material.SmoothPlastic })
					if rng:NextNumber() < 0.25 then
						ball(swamp, Vector3.new(x, WATER + 0.9, z), 1.6, Color3.fromRGB(255, 150, 200), Enum.Material.SmoothPlastic)
					end
					lily += 1
				end
			elseif man < 34 and rng:NextNumber() < 0.5 then
				local ok = true
				for _, t in swamp:GetChildren() do
					if t:IsA("Model") and (t:GetPivot().Position * Vector3.new(1, 0, 1) - g * Vector3.new(1, 0, 1)).Magnitude < 24 then
						ok = false
						break
					end
				end
				if ok then
					mangrove(g)
					man += 1
				end
			elseif reed < 70 and g.Y < WATER + 2.5 then
				for i = 1, 4 do
					local o = Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
					local hh = rng:NextNumber(4, 8)
					cyl(swamp, g + o, g + o + Vector3.new(rng:NextNumber(-0.6, 0.6), hh, rng:NextNumber(-0.6, 0.6)), 0.4, Color3.fromRGB(120, 140, 60), Enum.Material.Grass)
					if i == 1 then
						cyl(swamp, g + o + Vector3.new(0, hh - 1.6, 0), g + o + Vector3.new(0, hh + 0.4, 0), 0.9, Color3.fromRGB(110, 70, 40), Enum.Material.Fabric)
					end
				end
				reed += 1
			elseif shroom < 40 then
				local c = if rng:NextNumber() < 0.5 then Color3.fromRGB(60, 240, 255) else Color3.fromRGB(190, 90, 255)
				cyl(swamp, g, g + Vector3.new(0, 2.2, 0), 0.8, Color3.fromRGB(230, 225, 210), Enum.Material.SmoothPlastic)
				local cap = part(swamp, { Shape = Enum.PartType.Ball, Size = Vector3.new(3.2, 1.6, 3.2), Position = g + Vector3.new(0, 2.6, 0), Color = c, Material = Enum.Material.Neon })
				if shroom % 4 == 0 then
					local l = Instance.new("PointLight")
					l.Color = c
					l.Range = 12
					l.Brightness = 0.8
					l.Shadows = false
					l.Parent = cap
				end
				shroom += 1
			end
		end
	end
end

-- hol van de krokodil: modderkuil met grote stenen en een omgevallen boomstam
local denG = ground(DEN.x, DEN.z) or Vector3.new(DEN.x, 50, DEN.z)
for i = 1, 7 do
	local a = i / 7 * math.pi * 2
	local p = denG + Vector3.new(math.cos(a) * (DEN.r - 2), 0, math.sin(a) * (DEN.r - 2))
	local s = rng:NextNumber(6, 11)
	part(swamp, { Size = Vector3.new(s, s * 0.7, s * 0.9), CFrame = CFrame.new(p) * CFrame.Angles(0, a, math.rad(10)), Color = Color3.fromRGB(90, 96, 80), Material = Enum.Material.Slate }, true)
end
cyl(swamp, denG + Vector3.new(-14, 1.5, -6), denG + Vector3.new(12, 2.5, 8), 4, Color3.fromRGB(88, 66, 46), Enum.Material.Wood, true)

-- mist boven het moeras
for i = 1, 8 do
	local a = i / 8 * math.pi * 2
	local p = part(swamp, { Size = Vector3.new(1, 1, 1), Position = Vector3.new(SWAMP.cx + math.cos(a) * 90, WATER + 3, SWAMP.cz + math.sin(a) * 70), Transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(190, 215, 180))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 18), NumberSequenceKeypoint.new(1, 30) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.82), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(10, 14)
	e.Rate = 1.2
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 10)
	e.LightEmission = 0.1
	e.Parent = p
end

root.Parent = workspace
return string.format("bomen %d, struiken %d, mangroves %d, lelies %d, riet %d, paddenstoelen %d, parts %d",
	trees, bushes, man, lily, reed, shroom, #root:GetDescendants())
