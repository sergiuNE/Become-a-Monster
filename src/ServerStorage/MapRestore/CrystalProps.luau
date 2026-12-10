-- Herstel-script (uit Studio-sessie 6 dec 2026). Gebruik: require(game.ServerStorage.MapRestore.CrystalProps)()
return function()
	local CS = game:GetService("CollectionService")
	local T = workspace.Terrain
	local M = Enum.Material
	local WATER = 48
	local ISL = { cx = 0, cz = -540, rx = 225, rz = 185 }
	local rng = Random.new(21)
	local function ell(x, z)
		local dx, dz = (x - ISL.cx) / ISL.rx, (z - ISL.cz) / ISL.rz
		local a = math.atan2(dz, dx)
		return math.sqrt(dx * dx + dz * dz) / (1 + 0.09 * math.sin(a * 6) + 0.05 * math.sin(a * 11))
	end
	local old = workspace:FindFirstChild("CrystalCaves")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "CrystalCaves"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { T }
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
		local parent = props.Parent
		props.Parent = nil
		if props.Shape then
			p.Shape = props.Shape
			props.Shape = nil
		end
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = parent or root
		return p
	end
	local CRY = {
		Color3.fromRGB(176, 90, 255),
		Color3.fromRGB(92, 232, 255),
		Color3.fromRGB(255, 110, 220),
		Color3.fromRGB(130, 120, 255),
	}
	local function crystal(base, h, col, lean)
		local cf = CFrame.new(base) * CFrame.Angles(lean.X, 0, lean.Z) * CFrame.new(0, h / 2, 0)
		local p = part({
			Size = Vector3.new(h * 0.32, h, h * 0.32),
			CFrame = cf * CFrame.Angles(0, math.rad(45), 0),
			Color = col,
			Material = M.Glass,
			Transparency = 0.15,
		}, true)
		part({
			Size = Vector3.new(h * 0.23, h * 0.32, h * 0.23),
			CFrame = cf * CFrame.new(0, h * 0.62, 0) * CFrame.Angles(0, math.rad(45), math.rad(45)),
			Color = col,
			Material = M.Neon,
		})
		return p
	end
	local function cluster(base, s)
		local col = CRY[rng:NextInteger(1, #CRY)]
		local last
		for i = 1, rng:NextInteger(3, 5) do
			local o = Vector3.new(rng:NextNumber(-1, 1) * s, 0, rng:NextNumber(-1, 1) * s)
			last = crystal(
				base + o - Vector3.new(0, 1, 0),
				rng:NextNumber(4, 10) * s / 3,
				col,
				Vector3.new(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35))
			)
		end
		if rng:NextNumber() < 0.3 then
			local l = Instance.new("PointLight")
			l.Color = col
			l.Range = 18
			l.Brightness = 1
			l.Shadows = false
			l.Parent = last
		end
	end
	local function mushroom(base, s)
		local col = if rng:NextNumber() < 0.5 then Color3.fromRGB(150, 80, 255) else Color3.fromRGB(70, 220, 255)
		part({
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(4 * s, 1.2 * s, 1.2 * s),
			CFrame = CFrame.new(base + Vector3.new(0, 2 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Color3.fromRGB(235, 230, 245),
			Material = M.SmoothPlastic,
		}, true)
		part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(5 * s, 5 * s, 5 * s),
			Position = base + Vector3.new(0, 4.2 * s, 0),
			Color = col,
			Material = M.Neon,
		})
	end
	local placed = 0
	for _ = 1, 1500 do
		local x = rng:NextNumber(ISL.cx - ISL.rx, ISL.cx + ISL.rx)
		local z = rng:NextNumber(ISL.cz - ISL.rz, ISL.cz + ISL.rz)
		if ell(x, z) < 0.9 and math.abs(x) > 18 then
			local g, mat = ground(x, z)
			if g and mat ~= M.Water and g.Y > WATER + 3 then
				if placed < 46 then
					cluster(g, rng:NextNumber(2.5, 5))
				elseif placed < 76 then
					mushroom(g, rng:NextNumber(0.8, 1.6))
				else
					break
				end
				placed += 1
			end
		end
	end
	local cG = ground(0, -520) or Vector3.new(0, 64, -520)
	for _, sx in { -1, 1 } do
		crystal(cG + Vector3.new(sx * 16, 0, 0), 34, CRY[1], Vector3.new(0, 0, -sx * 0.25))
	end
	local cauldronPos = ground(26, -470) or cG
	local caul = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(8, 12, 12),
		CFrame = CFrame.new(cauldronPos + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(45, 35, 60),
		Material = M.Metal,
	}, true)
	caul.Name = "CrystalCauldron"
	caul:SetAttribute("Zone", "CrystalCaves")
	CS:AddTag(caul, "ZoneCauldron")
	part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 11, 11),
		CFrame = CFrame.new(cauldronPos + Vector3.new(0, 8.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(176, 90, 255),
		Material = M.Neon,
	})
	local function sign(pos, yaw, text, color, w, h)
		part({
			Size = Vector3.new(1.2, h + 6, 1.2),
			Position = pos + Vector3.new(0, (h + 6) / 2, 0),
			Color = Color3.fromRGB(110, 80, 60),
			Material = M.Wood,
		}, true)
		local b = part({
			Size = Vector3.new(w, h, 0.8),
			CFrame = CFrame.new(pos + Vector3.new(0, h / 2 + 5, 0)) * CFrame.Angles(0, yaw, 0),
			Color = color,
			Material = M.SmoothPlastic,
		}, true)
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
	sign(cauldronPos + Vector3.new(-12, 0, 6), 0, "PURPLE POTION", Color3.fromRGB(150, 70, 230), 18, 5)
	sign((ground(0, -380) or cG) + Vector3.new(14, 0, 0), 0, "CRYSTAL CAVES", Color3.fromRGB(120, 60, 210), 22, 6)
	local gateBase = Vector3.new(0, 57.5, -212)
	local gate = part({
		Size = Vector3.new(24, 24, 1.5),
		Position = gateBase + Vector3.new(0, 12, 0),
		Color = Color3.fromRGB(176, 90, 255),
		Material = M.ForceField,
		Transparency = 0.45,
	}, true)
	gate.Name = "Gate"
	gate:SetAttribute("Zone", "CrystalCaves")
	CS:AddTag(gate, "ZoneGate")
	local lockSign = sign(
		gateBase + Vector3.new(-22, 0, 6),
		0,
		"LOCKED: 500 CANDY\nPRESS E TO UNLOCK",
		Color3.fromRGB(230, 50, 90),
		20,
		6
	)
	lockSign:SetAttribute("LockFor", "CrystalCaves")
	CS:AddTag(lockSign, "ZoneLockVisual")
	local entrance = part({ Size = Vector3.new(4, 1, 4), Position = gateBase + Vector3.new(0, 1, 8), Transparency = 1 })
	entrance.Name = "Entrance"
	root.PrimaryPart = entrance
	root.Parent = workspace
	return "crystal caves: "
		.. #root:GetDescendants()
		.. " onderdelen, props "
		.. placed
		.. " gate y "
		.. tostring((ground(0, -200)))
end
