--!strict
-- Bouwt een map uit ServerStorage.MapData in edit mode (via de Studio MCP).
-- Gebruik: require(game.ServerStorage.MapBuilder).Build("PumpkinTown")
-- Het terrein bouwt in de achtergrond; volg workspace.Terrain:GetAttribute("BuildProgress").

local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local MapBuilder = {}

local V = 4
local CH = 32 -- kolommen per WriteVoxels-blok

local function hexByte(s: string, i: number): number
	return tonumber(string.sub(s, i, i + 1), 16) :: number
end

function MapBuilder.BuildTerrain(t: any)
	local T = workspace.Terrain
	T:Clear()
	local mats = {}
	for i, n in ipairs(t.materials) do
		mats[i - 1] = (Enum.Material :: any)[n]
	end
	local deep = (Enum.Material :: any)[t.deep]
	local lift = t.lift
	local floorY = math.floor((t.seaFloor + lift - 8) / V) * V
	local data: string = t.data
	local nx, nz = t.nx, t.nz
	local function cell(ix: number, iz: number): (number, number)
		local o = ((iz * nx) + ix) * 6 + 1
		local lo, hi, m = hexByte(data, o), hexByte(data, o + 2), hexByte(data, o + 4)
		return (lo + hi * 256) / 8 - 512 + lift, m
	end
	local chunksX, chunksZ = math.ceil(nx / CH), math.ceil(nz / CH)
	local done, total = 0, chunksX * chunksZ
	for cz = 0, chunksZ - 1 do
		for cx = 0, chunksX - 1 do
			local cnx = math.min(CH, nx - cx * CH)
			local cnz = math.min(CH, nz - cz * CH)
			local hs, ms = table.create(cnx * cnz), table.create(cnx * cnz)
			local top = floorY
			for iz = 0, cnz - 1 do
				for ix = 0, cnx - 1 do
					local h, m = cell(cx * CH + ix, cz * CH + iz)
					local k = iz * cnx + ix + 1
					hs[k], ms[k] = h, m
					if h > top then
						top = h
					end
				end
			end
			local ny = math.ceil((top - floorY) / V) + 1
			local occ, mat = table.create(cnx), table.create(cnx)
			for ix = 1, cnx do
				local ocol, mcol = table.create(ny), table.create(ny)
				for iy = 1, ny do
					ocol[iy] = table.create(cnz, 0)
					mcol[iy] = table.create(cnz, Enum.Material.Air)
				end
				for iz = 1, cnz do
					local k = (iz - 1) * cnx + ix
					local h = hs[k]
					local surface = mats[ms[k]] or Enum.Material.Grass
					for iy = 1, ny do
						local y0 = floorY + (iy - 1) * V
						local o = (h - y0) / V
						if o > 0 then
							ocol[iy][iz] = math.min(o, 1)
							mcol[iy][iz] = (h - y0 <= V * 2) and surface or deep
						end
					end
				end
				occ[ix], mat[ix] = ocol, mcol
			end
			local x0 = t.x0 + cx * CH * V
			local z0 = t.z0 + cz * CH * V
			T:WriteVoxels(
				Region3.new(Vector3.new(x0, floorY, z0), Vector3.new(x0 + cnx * V, floorY + ny * V, z0 + cnz * V)),
				V,
				mat,
				occ
			)
			done += 1
			T:SetAttribute("BuildProgress", math.floor(done / total * 85))
			task.wait()
		end
	end
	-- water tot het waterniveau
	local level = t.water + lift
	local span = CH * V
	for z = t.z0, t.z0 + nz * V - 1, span do
		for x = t.x0, t.x0 + nx * V - 1, span do
			local r = Region3.new(Vector3.new(x, floorY, z), Vector3.new(x + span, level, z + span))
			T:ReplaceMaterial(r:ExpandToGrid(V), V, Enum.Material.Air, Enum.Material.Water)
		end
		task.wait()
	end
	-- zee rondom tot de horizon (anders eindigt het water in een harde rechthoek)
	local R, TILE = 1400, 256
	local gx0, gx1 = t.x0, t.x0 + nx * V
	local gz0, gz1 = t.z0, t.z0 + nz * V
	for z = -R, R - 1, TILE do
		for x = -R, R - 1, TILE do
			if x + TILE <= gx0 or x >= gx1 or z + TILE <= gz0 or z >= gz1 then
				local h = level - floorY
				T:FillBlock(
					CFrame.new(x + TILE / 2, floorY + 4, z + TILE / 2),
					Vector3.new(TILE, 8, TILE),
					Enum.Material.Sand
				)
				T:FillBlock(
					CFrame.new(x + TILE / 2, floorY + 8 + (h - 8) / 2, z + TILE / 2),
					Vector3.new(TILE, h - 8, TILE),
					Enum.Material.Water
				)
			end
		end
		task.wait()
	end
	T.WaterColor = Color3.fromRGB(40, 150, 200)
	T.WaterTransparency = 0.6
	T.WaterWaveSize = 0.12
	T.WaterReflectance = 0.6
	T:SetAttribute("BuildProgress", 100)
end

-- Sfeer van Become a Monster: warme snoep-schemer, nooit donker (zie vault/05 Art/Art Style.md)
function MapBuilder.Mood()
	Lighting.ClockTime = 17.2
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 3
	Lighting.ExposureCompensation = 0.1
	Lighting.Ambient = Color3.fromRGB(70, 55, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 120, 140)
	Lighting.ColorShift_Top = Color3.fromRGB(18, 10, 4)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density, atm.Offset, atm.Haze, atm.Glare = 0.26, 0.15, 1.4, 0.4
	atm.Color = Color3.fromRGB(255, 180, 150)
	atm.Decay = Color3.fromRGB(170, 110, 200)
	atm.Parent = Lighting
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.6, 28, 1.6
	bloom.Parent = Lighting
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Saturation, cc.Contrast, cc.Brightness = 0.15, 0.08, 0.02
	cc.TintColor = Color3.fromRGB(255, 248, 240)
	cc.Parent = Lighting
	local T = workspace.Terrain
	T:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(120, 205, 60))
	T:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(205, 140, 95))
	T:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(220, 175, 115))
	T:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(215, 185, 150))
	T:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(245, 215, 150))
end

function MapBuilder.Build(name: string)
	local folder = ServerStorage:WaitForChild("MapData")
	for _, n in ipairs({ "Baseplate", "SpawnLocation" }) do
		local o = workspace:FindFirstChild(n)
		if o then
			o:Destroy()
		end
	end
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Sky") or c:IsA("Atmosphere") or c:IsA("PostEffect") then
			c:Destroy()
		end
	end
	local partsMsg = (require(folder:WaitForChild(name .. "Parts"):Clone()) :: any)()
	local lightMsg = (require(folder:WaitForChild(name .. "Lighting"):Clone()) :: any)()
	MapBuilder.Mood()
	local T = workspace.Terrain
	T:SetAttribute("BuildProgress", 0)
	T:SetAttribute("BuildError", "")
	task.spawn(function()
		local ok, err = pcall(MapBuilder.BuildTerrain, require(folder:WaitForChild(name .. "Terrain"):Clone()))
		if not ok then
			T:SetAttribute("BuildError", tostring(err))
		end
	end)
	return tostring(partsMsg) .. " | " .. tostring(lightMsg) .. " | terrein bouwt in de achtergrond"
end

-- ---------------- dressing: placeholders vervangen door brick-meshes ----------------
-- Verwacht de geimporteerde props (pumpkin_town_props.glb) als Model in Workspace of ServerStorage.PropMeshes.

local MAP: { [string]: { string } } = {
	FountainBase = { "Fountain" },
	DailyChest = { "Chest" },
	Leaderboard = { "Leaderboard" },
	PotionLabHouse = { "PotionLab" },
	BigGreenCauldron = { "LabCauldron" },
	GalleryHall = { "Gallery" },
	BigCauldron = { "BigCauldron" },
	ShopStall = { "ShopStall" },
	Gate = { "GateArch" },
	Pumpkin = { "Pumpkin" },
	Statue = { "Pedestal" },
	House = { "HousePurple", "HouseOrange", "HouseTeal" },
	Tree = { "TreeAutumn1", "TreeAutumn2" },
	Lantern = { "Lantern" },
}
local REMOVE = { FountainPumpkin = true }
local REMOVE_PREFIX = { "BottlePotionLab" } -- TODO: echt brick-flesje als prop
local SCALE: { [string]: number } = { Fountain = 1.5, Leaderboard = 1.0, LabCauldron = 0.7 }
-- voorkant van het gebouw kijkt naar het plein (0,0), behalve deze vaste richtingen (graden)
local FIXED_YAW: { [string]: number } = { PotionLabHouse = 180, GalleryHall = 90, BigCauldron = -90, ShopStall = 0 }

local LIGHTS: { [string]: { Color3 | number } } = {
	Lantern = { Color3.fromRGB(255, 200, 120), 18, 1.6 },
	PotionLab = { Color3.fromRGB(120, 255, 90), 30, 2 },
	LabCauldron = { Color3.fromRGB(120, 255, 90), 16, 2 },
	BigCauldron = { Color3.fromRGB(120, 255, 90), 24, 2.5 },
	Fountain = { Color3.fromRGB(255, 190, 80), 26, 1.5 },
}

local function propLibrary(): Folder
	local lib = ServerStorage:FindFirstChild("PropMeshes") :: Folder?
	if not lib then
		lib = Instance.new("Folder")
		lib.Name = "PropMeshes"
		lib.Parent = ServerStorage
	end
	-- geimporteerd model opruimen naar de bibliotheek, namen zonder ".001"
	for _, m in ipairs(workspace:GetChildren()) do
		local lower = string.lower(m.Name)
		if m:IsA("Model") and (string.find(lower, "pumpkin_town_props") or lower == "scene") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("MeshPart") then
					local base = string.match(d.Name, "^([%w_]+)") or d.Name
					local old = (lib :: Folder):FindFirstChild(base)
					if old then
						old:Destroy()
					end
					d.Name = base
					d.Anchored = true
					d.Parent = lib
				end
			end
			m:Destroy()
		end
	end
	return lib :: Folder
end

local function placeOnBase(part: BasePart, target: Vector3, yaw: number)
	part.CFrame = CFrame.Angles(0, math.rad(yaw), 0)
	-- MeshPart: CFrame is het midden van de bounding box
	part.CFrame = CFrame.new(target + Vector3.new(0, part.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
end

function MapBuilder.Dress(name: string)
	local lib = propLibrary()
	local root = workspace:FindFirstChild(name) :: Model?
	assert(root, "map " .. name .. " niet gevonden, eerst Build")
	local props = root:FindFirstChild("Props") or Instance.new("Folder")
	props.Name = "Props"
	props.Parent = root
	local rng = Random.new(7)
	local placed, missing = 0, {}
	for _, p in ipairs(root:GetDescendants()) do
		if not p:IsA("BasePart") or p:IsDescendantOf(props) then
			continue
		end
		local drop = REMOVE[p.Name]
		for _, pre in ipairs(REMOVE_PREFIX) do
			if string.sub(p.Name, 1, #pre) == pre then
				drop = true
			end
		end
		if drop then
			p:Destroy()
			continue
		end
		local key
		for k in pairs(MAP) do
			if string.sub(p.Name, 1, #k) == k then
				key = k
				break
			end
		end
		if not key then
			continue
		end
		local choices = MAP[key]
		local meshName = choices[rng:NextInteger(1, #choices)]
		local src = lib:FindFirstChild(meshName) :: MeshPart?
		if not src then
			missing[meshName] = true
			continue
		end
		local m = src:Clone()
		m.Name = p.Name
		local base = Vector3.new(p.Position.X, p.Position.Y - p.Size.Y / 2 - 0.6, p.Position.Z)
		local yaw = FIXED_YAW[p.Name]
		if yaw == nil then
			yaw = math.deg(math.atan2(p.Position.X, p.Position.Z))
			if key == "Tree" or key == "Pumpkin" or key == "Statue" then
				yaw = rng:NextNumber(0, 360)
			end
		end
		local s = SCALE[meshName]
		if s then
			m.Size *= s
		end
		placeOnBase(m, base, yaw)
		-- Hull volgt de vorm (geen onzichtbare doos rond een boomkruin); alles is massief.
		m.CollisionFidelity = Enum.CollisionFidelity.Hull
		m.CanCollide = true
		m.CastShadow = m.Size.Magnitude > 8
		local l = LIGHTS[meshName]
		if l then
			local pl = Instance.new("PointLight")
			pl.Color, pl.Range, pl.Brightness = l[1] :: Color3, l[2] :: number, l[3] :: number
			pl.Shadows = false
			pl.Parent = m
		end
		m.Parent = props
		p:Destroy()
		placed += 1
	end
	local miss = {}
	for k in pairs(missing) do
		table.insert(miss, k)
	end
	return ("%d props geplaatst%s"):format(placed, #miss > 0 and (", ontbreekt: " .. table.concat(miss, ", ")) or "")
end

return MapBuilder
