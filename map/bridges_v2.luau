-- Bruggen v2 (11 dec): alle bruggen van de hub naar de eilanden gelijk en volledig.
-- Houten dek over de hele lengte (van de hubrand tot waar het eiland begint, automatisch gezocht),
-- leuning met lantaarnpalen om de 30 studs, en een groot welkomstbord hoog op twee palen aan het eiland.
-- Haalt eerst het oude halve dek (Bridges.HubCrystal) en de touwleuningen weg.
-- Draait in Studio (Edit). Gebruikt ServerStorage.PropMeshes.LampPost.
local PM = game:GetService("ServerStorage").PropMeshes
local M = Enum.Material

local BRIDGES = {
	{ name = "CrystalCaves", from = Vector3.new(0, 0, -212), to = Vector3.new(0, 0, -380), sign = "CRYSTAL CAVES", color = Color3.fromRGB(150, 70, 230) },
	{ name = "SunnyDunes", from = Vector3.new(226, 0, 0), to = Vector3.new(372, 0, 0), sign = "SUNNY DUNES", color = Color3.fromRGB(240, 150, 40) },
	{ name = "FrostyPeaks", from = Vector3.new(0, 0, 214), to = Vector3.new(0, 0, 418), sign = "FROSTY PEAKS", color = Color3.fromRGB(70, 160, 240) },
	{ name = "LavaLand", from = Vector3.new(168, 0, -168), to = Vector3.new(385, 0, -380), sign = "LAVA LAND", color = Color3.fromRGB(240, 90, 30) },
	{ name = "CandyCastle", from = Vector3.new(161, 0, 159), to = Vector3.new(395, 0, 330), sign = "CANDY CASTLE", color = Color3.fromRGB(255, 120, 190) },
}
local WIDTH, PLANK = 18, 3

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function ground(p: Vector3)
	local h = workspace:Raycast(Vector3.new(p.X, 300, p.Z), Vector3.new(0, -400, 0), rp)
	return h and h.Position, h and h.Material
end

-- oude halve dekken weg
local old = workspace:FindFirstChild("Bridges")
if old then
	for _, n in { "HubCrystal" } do -- HubJungle ligt over land en blijft
		local b = old:FindFirstChild(n)
		if b then
			b.Parent = game:GetService("ServerStorage"):FindFirstChild("RemovedProps")
		end
	end
end
local folder = workspace:FindFirstChild("BridgesV2")
if folder then
	folder:Destroy()
end
folder = Instance.new("Folder")
folder.Name = "BridgesV2"

local function part(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local report = {}
for _, b in BRIDGES do
	local model = Instance.new("Model")
	model.Name = b.name
	local dir = (b.to - b.from).Unit
	local side = Vector3.new(-dir.Z, 0, dir.X)
	-- touwleuningen en losse palen van de oude versie in deze strook weghalen (niet de poort of het slotbord)
	local zone = workspace:FindFirstChild(b.name)
	if zone then
		for _, p in zone:GetChildren() do
			if p:IsA("BasePart") and p.Name == "Part" and p.Transparency < 1 then
				local rel = Vector3.new(p.Position.X, 0, p.Position.Z) - b.from
				local along, across = rel:Dot(dir), math.abs(rel:Dot(side))
				if along > 18 and along < (b.to - b.from).Magnitude + 6 and across > 9 and across < 15 and p.Size.Y < 8 then
					p:Destroy()
				end
			end
		end
	end
	-- lengte: tot waar de kasseien ophouden (eiland begint), maar minstens tot `to`
	local len = (b.to - b.from).Magnitude
	for d = len, len + 60, 2 do
		local _, mat = ground(b.from + dir * d)
		if mat ~= M.Cobblestone then
			len = d + 4
			break
		end
	end
	-- dek: planken die de hoogte van de grond volgen
	local n = 0
	for d = 6, len, PLANK do
		local a = ground(b.from + dir * (d - PLANK / 2))
		local c = ground(b.from + dir * (d + PLANK / 2))
		if a and c then
			local mid = (a + c) / 2 + Vector3.new(0, 0.45, 0)
			local look = (c - a).Unit
			part(model, {
				Name = "Plank",
				Size = Vector3.new(WIDTH, 0.6, PLANK - 0.15),
				CFrame = CFrame.lookAt(mid, mid + look),
				Color = if n % 3 == 0 then Color3.fromRGB(176, 120, 72) elseif n % 3 == 1 then Color3.fromRGB(160, 108, 64) else Color3.fromRGB(186, 130, 80),
				Material = M.WoodPlanks,
			})
			n += 1
		end
	end
	-- leuning: palen met balk, lantaarns om de 30 studs
	for _, s in { -1, 1 } do
		local prev
		for d = 8, len, 10 do
			local g = ground(b.from + dir * d + side * s * (WIDTH / 2 - 0.6))
			if g then
				local base = g + Vector3.new(0, 0.6, 0)
				part(model, { Name = "Post", Size = Vector3.new(1.2, 4.2, 1.2), Position = base + Vector3.new(0, 2.1, 0), Color = Color3.fromRGB(120, 80, 50), Material = M.Wood })
				local top = base + Vector3.new(0, 4, 0)
				if prev then
					local mid = (prev + top) / 2
					part(model, { Name = "Rail", Size = Vector3.new(0.7, 0.7, (top - prev).Magnitude), CFrame = CFrame.lookAt(mid, top), Color = Color3.fromRGB(140, 95, 60), Material = M.Wood })
				end
				prev = top
				if d % 30 < 10 then
					local lamp = PM.LampPost:Clone()
					lamp.Size = lamp.Size * 2.4
					lamp.Anchored = true
					lamp.CanCollide = false
					lamp.CFrame = CFrame.new(base + side * s * 1.5 + Vector3.new(0, lamp.Size.Y / 2, 0)) * CFrame.Angles(0, math.atan2(-side.X * s, -side.Z * s), 0)
					lamp.Parent = model
					local l = Instance.new("PointLight")
					l.Color = Color3.fromRGB(255, 200, 120)
					l.Range = 18
					l.Brightness = 1.2
					l.Shadows = false
					l.Parent = lamp
				end
			end
		end
	end
	-- welkomstbord hoog op twee palen aan het eiland, leesbaar voor wie aankomt
	local endPos = ground(b.from + dir * (len + 6)) or ground(b.to)
	if endPos then
		local yaw = math.atan2(dir.X, dir.Z)
		local cf = CFrame.new(endPos) * CFrame.Angles(0, yaw, 0)
		for _, sx in { -13, 13 } do
			part(model, { Name = "SignPost", Size = Vector3.new(1.6, 32, 1.6), CFrame = cf * CFrame.new(sx, 16, 0), Color = Color3.fromRGB(110, 75, 50), Material = M.Wood })
		end
		-- hoog en zonder botsing: ook de Pumpkin King (22 hoog) loopt eronder door
		local board = part(model, { Name = "WelcomeSign", Size = Vector3.new(28, 7, 1), CFrame = cf * CFrame.new(0, 28, 0), Color = b.color, Material = M.SmoothPlastic, CanCollide = false })
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 30
			gui.LightInfluence = 0
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = b.sign
			t.TextColor3 = Color3.new(1, 1, 1)
			local st = Instance.new("UIStroke")
			st.Thickness = 7
			st.Parent = t
			t.Parent = gui
			gui.Parent = board
		end
	end
	model.Parent = folder
	table.insert(report, ("%s %d planken, lengte %d"):format(b.name, n, math.floor(len)))
end
folder.Parent = workspace
return table.concat(report, "; ")
