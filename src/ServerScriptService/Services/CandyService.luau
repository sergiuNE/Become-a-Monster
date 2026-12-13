--!strict
-- Snoep in de wereld: spawnt op het terrein, de server beslist wie het oppakt.
-- Bonus komt van het monster (attribuut CandyBonus), bereik van de kracht (attribuut PickupRadius).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

local C = Config.Candy
local CandyService = {}
local active: { BasePart } = {}
local folder: Folder
local rng = Random.new()
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

local function findSpot(): Vector3?
	-- soms in de jungle of het moeras i.p.v. de hub
	local area: any = nil
	local roll = rng:NextNumber()
	for _, ar in C.extraAreas do
		if roll < ar.chance then
			area = ar
			break
		end
		roll -= ar.chance
	end
	for _ = 1, 12 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = math.sqrt(rng:NextNumber()) * (if area then area.radius else C.spawnRadius)
		local x, z = math.cos(a) * d + (if area then area.x else 0), math.sin(a) * d + (if area then area.z else 0)
		local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), rayParams)
		if
			hit
			and hit.Material ~= Enum.Material.Water
			and hit.Position.Y > (if area and area.minY then area.minY else C.minGroundY)
		then
			-- niet in een gebouw: kijk of er geen part boven de grond hangt
			local above = workspace:Raycast(hit.Position + Vector3.new(0, 30, 0), Vector3.new(0, -29, 0))
			if not above or above.Instance == workspace.Terrain then
				return hit.Position + Vector3.new(0, 2, 0)
			end
		end
	end
	return nil
end

-- Een snoepje: een van de snoepmodellen (ServerStorage.CandyMeshes: ingepakt snoepje, lolly, gumdrop).
-- Geen modellen? Dan een gekleurde bal. Color blijft gezet: de client gebruikt die voor de +N-tekst.
local function newCandy(): BasePart
	local lib = ServerStorage:FindFirstChild("CandyMeshes")
	local list = lib and lib:GetChildren() or {}
	local p: BasePart
	if #list > 0 then
		p = (list[rng:NextInteger(1, #list)] :: BasePart):Clone()
	else
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(1.6, 1.6, 1.6)
		ball.Material = Enum.Material.SmoothPlastic
		p = ball
	end
	p.Name = "Candy"
	p.Color = C.colors[rng:NextInteger(1, #C.colors)]
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function spawnOne()
	local pos = findSpot()
	if not pos then
		return
	end
	local p = newCandy()
	p.Position = pos
	CollectionService:AddTag(p, "Candy")
	p.Parent = folder
	table.insert(active, p)
end

-- Candy Rain: een extra snoepje dat uit de lucht valt (WeatherService). Telt niet mee voor respawn.
function CandyService.rainDrop()
	if #active >= C.maxActive + Config.Weather.candyRain.extraMax then
		return
	end
	local pos = findSpot()
	if not pos then
		return
	end
	local p = newCandy()
	p.Position = pos + Vector3.new(0, Config.Weather.candyRain.fallHeight, 0)
	p:SetAttribute("Rain", true)
	p.Parent = folder
	TweenService:Create(p, TweenInfo.new(1.6, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = pos })
		:Play()
	task.delay(1.6, function()
		if p.Parent then
			CollectionService:AddTag(p, "Candy")
			table.insert(active, p)
		end
	end)
end

local function collect(player: Player, candy: BasePart, index: number)
	table.remove(active, index)
	local bonus = ((player:GetAttribute("CandyBonus") :: number?) or 1)
		* ((player:GetAttribute("BoostMult") :: number?) or 1)
		* ((player:GetAttribute("PetBonus") :: number?) or 1)
		* ((player:GetAttribute("PassCandyMult") :: number?) or 1) -- Robux-pass 2x Candy
	local amount = math.max(1, math.floor(C.value * bonus + 0.5))
	DataService.addCandy(player, amount, "Gameplay", "Pickup")
	Net.get("CandyPop"):FireClient(player, candy.Position, amount, candy.Color)
	local rain = candy:GetAttribute("Rain")
	candy:Destroy()
	if not rain then
		task.delay(C.respawnSeconds, spawnOne)
	end
end

-- Spawn-ring: zijn er te weinig snoepjes vlak bij de spawn, dan valt er nieuw snoep uit de lucht.
local function spawnPos(): Vector3?
	for _, d in workspace:GetDescendants() do
		if d:IsA("SpawnLocation") and d.Enabled then
			return d.Position
		end
	end
	return nil
end

local function dropAt(pos: Vector3)
	local p = newCandy()
	p.Position = pos + Vector3.new(0, 40, 0)
	p:SetAttribute("Rain", true) -- telt niet mee voor de gewone respawn
	p.Parent = folder
	TweenService:Create(p, TweenInfo.new(1.2, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = pos })
		:Play()
	task.delay(1.2, function()
		if p.Parent then
			CollectionService:AddTag(p, "Candy")
			table.insert(active, p)
		end
	end)
end

local function keepSpawnRing()
	local sp = spawnPos()
	if not sp then
		return
	end
	local R = C.spawnRing
	local n = 0
	for _, c in active do
		if (c.Position - sp).Magnitude <= R.radius then
			n += 1
		end
	end
	for _ = n + 1, R.min do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(R.dropRadius[1], R.dropRadius[2])
		local x, z = sp.X + math.cos(a) * d, sp.Z + math.sin(a) * d
		-- plein = parts, dus hier alles raken behalve snoep, wezens en spelers
		local ex = RaycastParams.new()
		ex.FilterType = Enum.RaycastFilterType.Exclude
		local list: { Instance } = { folder }
		for _, fname in { "Creatures", "Pets", "PowerOrbs", "TutorialPath" } do
			local f = workspace:FindFirstChild(fname)
			if f then
				table.insert(list, f)
			end
		end
		for _, pl in Players:GetPlayers() do
			if pl.Character then
				table.insert(list, pl.Character)
			end
		end
		ex.FilterDescendantsInstances = list
		local hit = workspace:Raycast(Vector3.new(x, sp.Y + 30, z), Vector3.new(0, -60, 0), ex)
		if hit and hit.Material ~= Enum.Material.Water then
			dropAt(hit.Position + Vector3.new(0, 2, 0))
		end
	end
end

function CandyService.init()
	folder = Instance.new("Folder")
	folder.Name = "CandyDrops"
	folder.Parent = workspace
	for _ = 1, C.maxActive do
		spawnOne()
	end
	task.spawn(function()
		while true do
			keepSpawnRing()
			task.wait(3)
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or not DataService.get(player) then
				continue
			end
			local r = (player:GetAttribute("PickupRadius") :: number?) or C.pickupRadius
			local pos = root.Position
			for i = #active, 1, -1 do
				local c = active[i]
				if (c.Position - pos).Magnitude <= r + 1.5 then
					collect(player, c, i)
				end
			end
		end
	end)
end

return CandyService
