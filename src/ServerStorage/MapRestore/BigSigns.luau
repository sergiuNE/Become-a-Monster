-- Herstel-script (uit Studio-sessie 6 dec 2026). Gebruik: require(game.ServerStorage.MapRestore.BigSigns)()
return function()
	local PT = workspace.PumpkinTown
	local old = PT:FindFirstChild("BigSigns")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "BigSigns"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local function ground(x, z)
		local h = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), rp)
		return h and h.Position or Vector3.new(x, 70, z)
	end
	local function part(props, solid)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = m
		return p
	end
	local function bigSign(x, z, faceDir, title, sub, color)
		local g = ground(x, z)
		local cf = CFrame.lookAt(g, g + faceDir)
		local W, H = 20, 8
		for _, sx in { -1, 1 } do
			part({
				Size = Vector3.new(1.6, H + 8, 1.6),
				CFrame = cf * CFrame.new(sx * (W / 2 - 1.5), (H + 8) / 2 - 1, 0.6),
				Color = Color3.fromRGB(110, 74, 46),
				Material = Enum.Material.Wood,
			}, true)
		end
		part({
			Size = Vector3.new(W + 1.2, H + 1.2, 0.6),
			CFrame = cf * CFrame.new(0, 6 + H / 2, 0.2),
			Color = Color3.fromRGB(255, 205, 40),
			Material = Enum.Material.SmoothPlastic,
		})
		local b = part({
			Size = Vector3.new(W, H, 0.8),
			CFrame = cf * CFrame.new(0, 6 + H / 2, 0),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
		}, true)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 32
			sg.LightInfluence = 0
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 0.62)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = title
			t.TextColor3 = Color3.new(1, 1, 1)
			local s = Instance.new("UIStroke")
			s.Thickness = 7
			s.Parent = t
			t.Parent = sg
			local t2 = t:Clone()
			t2.Position = UDim2.fromScale(0, 0.6)
			t2.Size = UDim2.fromScale(1, 0.36)
			t2.Text = sub
			t2.TextColor3 = Color3.fromRGB(255, 230, 90)
			t2.Parent = sg
			sg.Parent = b
		end
	end
	bigSign(
		16,
		-96,
		Vector3.new(0, 0, 1),
		"POTION LAB",
		"Brew a potion = become a monster!",
		Color3.fromRGB(140, 60, 220)
	)
	bigSign(-18, 112, Vector3.new(0, 0, -1), "SWORD SHOP", "Better swords bonk harder", Color3.fromRGB(230, 60, 60))
	bigSign(108, 16, Vector3.new(-1, 0, 0), "MONSTER GALLERY", "See all monsters", Color3.fromRGB(40, 150, 240))
	bigSign(-186, 22, Vector3.new(1, 0, 0), "JUNGLE & SWAMP", "Free! Boss: Jungle King", Color3.fromRGB(60, 160, 60))
	bigSign(
		20,
		-196,
		Vector3.new(0, 0, 1),
		"CRYSTAL CAVES",
		"Island 2: unlock at the gate",
		Color3.fromRGB(120, 60, 210)
	)
	m.Parent = PT
	-- wegwijzer bij de spawn groter maken
	local sd = PT.SpawnDecor
	local n = 0
	for _, p in sd:GetDescendants() do
		if
			p:IsA("SurfaceGui")
			and p.Parent
			and p.Parent:IsA("BasePart")
			and p.Parent.Size.X < 8
			and p.Parent.Size.Y < 2
		then
			local b = p.Parent
			if not b:GetAttribute("Grown") then
				b:SetAttribute("Grown", true)
				b.Size = Vector3.new(b.Size.X * 1.6, b.Size.Y * 1.6, b.Size.Z)
				b.CFrame = b.CFrame * CFrame.new(-b.Size.X * 0.19, 0, 0)
				n += 1
			end
		end
	end
	return "borden klaar, wegwijzerborden " .. n
end
