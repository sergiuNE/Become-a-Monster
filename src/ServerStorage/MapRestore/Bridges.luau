-- Mooie bruggen over de landtongen tussen de eilanden: planken-dek, leuning met palen en touw,
-- lantaarns om de 24 studs. Volgt de grond (raycast op Terrain), dus geen zwevende delen.
-- Gebruik: require(game.ServerStorage.MapRestore.Bridges)()
return function()
	local old = workspace:FindFirstChild("Bridges")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "Bridges"

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local function groundY(x: number, z: number): number
		local hit = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -300, 0), rp)
		return hit and hit.Position.Y or 50
	end

	local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, solid: boolean?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end

	local STYLES = {
		wood = {
			plank = { Color3.fromRGB(176, 118, 70), Color3.fromRGB(158, 102, 58), Color3.fromRGB(190, 132, 82) },
			beam = Color3.fromRGB(110, 70, 40),
			post = Color3.fromRGB(122, 78, 44),
			rope = Color3.fromRGB(222, 196, 140),
			lamp = Color3.fromRGB(255, 196, 110),
			plankMat = Enum.Material.WoodPlanks,
			postMat = Enum.Material.Wood,
		},
		moss = {
			plank = { Color3.fromRGB(132, 104, 72), Color3.fromRGB(118, 94, 64), Color3.fromRGB(140, 112, 78) },
			beam = Color3.fromRGB(84, 64, 44),
			post = Color3.fromRGB(96, 74, 50),
			rope = Color3.fromRGB(120, 160, 90),
			lamp = Color3.fromRGB(170, 255, 140),
			plankMat = Enum.Material.WoodPlanks,
			postMat = Enum.Material.Wood,
		},
		crystal = {
			plank = { Color3.fromRGB(150, 140, 176), Color3.fromRGB(136, 126, 164), Color3.fromRGB(160, 150, 186) },
			beam = Color3.fromRGB(92, 80, 120),
			post = Color3.fromRGB(110, 96, 140),
			rope = Color3.fromRGB(200, 160, 255),
			lamp = Color3.fromRGB(190, 130, 255),
			plankMat = Enum.Material.Slate,
			postMat = Enum.Material.Slate,
		},
	}

	local function lantern(parent: Instance, top: Vector3, st)
		local cap =
			part(parent, Vector3.new(1.8, 0.4, 1.8), CFrame.new(top + Vector3.new(0, 0.2, 0)), st.beam, st.postMat)
		cap.Name = "LampCap"
		local glow = part(
			parent,
			Vector3.new(1.2, 1.4, 1.2),
			CFrame.new(top + Vector3.new(0, 1.1, 0)),
			st.lamp,
			Enum.Material.Neon
		)
		glow.Name = "LampGlow"
		glow.CastShadow = false
		local roof =
			part(parent, Vector3.new(2, 0.5, 2), CFrame.new(top + Vector3.new(0, 2.05, 0)), st.beam, st.postMat)
		roof.Name = "LampRoof"
		local light = Instance.new("PointLight")
		light.Color = st.lamp
		light.Range = 14
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = glow
	end

	local function build(name: string, ax: number, az: number, bx: number, bz: number, width: number, styleName: string)
		local st = STYLES[styleName]
		local m = Instance.new("Model")
		m.Name = name
		local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
		local dir = (b - a).Unit
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local len = (b - a).Magnitude
		local STEP = 2.2
		local n = math.floor(len / STEP)
		local rng = Random.new(#name)
		local railL, railR = {}, {}
		for i = 0, n do
			local c = a + dir * (i * STEP)
			-- hoogte = hoogste grond onder het dek (midden en randen), zodat planken nooit in de grond zakken
			local y = math.max(
				groundY(c.X, c.Z),
				groundY((c + side * width / 2).X, (c + side * width / 2).Z),
				groundY((c - side * width / 2).X, (c - side * width / 2).Z)
			)
			local pos = Vector3.new(c.X, y + 0.35, c.Z)
			local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-0.6, 0.6)))
			local plank = part(
				m,
				Vector3.new(width, 0.5, STEP - 0.25),
				cf,
				st.plank[rng:NextInteger(1, #st.plank)],
				st.plankMat,
				true
			)
			plank.Name = "Plank"
			if i % 4 == 0 then
				for _, s in { -1, 1 } do
					local base = pos + side * s * (width / 2 + 0.4)
					local post = part(
						m,
						Vector3.new(0.9, 4, 0.9),
						CFrame.new(base + Vector3.new(0, 1.8, 0)),
						st.post,
						st.postMat,
						true
					)
					post.Name = "Post"
					table.insert(if s < 0 then railL else railR, base + Vector3.new(0, 3.4, 0))
					if i % 12 == 0 then
						lantern(m, base + Vector3.new(0, 3.8, 0), st)
					end
				end
			end
		end
		-- leuningbalk en touw tussen de palen
		for _, rail in { railL, railR } do
			for i = 1, #rail - 1 do
				local p, q = rail[i], rail[i + 1]
				local mid = (p + q) / 2
				local beam =
					part(m, Vector3.new(0.5, 0.5, (q - p).Magnitude), CFrame.lookAt(mid, q), st.beam, st.postMat, true)
				beam.Name = "Rail"
				local sag = mid - Vector3.new(0, 1.4, 0)
				for _, seg in { { p - Vector3.new(0, 0.9, 0), sag }, { sag, q - Vector3.new(0, 0.9, 0) } } do
					local r = part(
						m,
						Vector3.new(0.22, 0.22, (seg[2] - seg[1]).Magnitude),
						CFrame.lookAt((seg[1] + seg[2]) / 2, seg[2]),
						st.rope,
						Enum.Material.Fabric
					)
					r.Name = "Rope"
					r.CastShadow = false
				end
			end
		end
		m.Parent = root
		return m
	end

	build("HubJungle", -196, -1, -300, -34, 12, "wood")
	build("JungleSwamp", -450, 46, -430, 154, 12, "moss")
	build("HubCrystal", 0, -206, 0, -372, 14, "crystal")

	root.Parent = workspace
	local n = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return "bruggen klaar: " .. n .. " parts"
end
