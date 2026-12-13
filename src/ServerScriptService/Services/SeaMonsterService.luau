--!strict
-- Zeemonsters: haaien zwemmen rondjes in de zee rond de eilanden (vaste plekken uit SeaSpots).
-- Zwem ernaartoe en tik ze met je zwaard: snoep + XP, met een kans op hun skin. De server beslist alles.
-- Modellen: ServerStorage.SeaMonsters[naam] (rigs uit het LihFolk Fish Pack). De client animeert ze.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Combat = require(ReplicatedStorage.Shared.Core.Combat)
local SeaSpots = require(ReplicatedStorage.Shared.SeaSpots)
local DataService = require(script.Parent.DataService)

local SeaMonsterService = {}

type Shark = {
	kind: string,
	model: Model,
	root: BasePart,
	offset: CFrame,
	hp: number,
	center: Vector3,
	radius: number,
	angle: number,
	dirSign: number,
	fleeUntil: number,
	alive: boolean,
}

local C = Config.SeaMonsters
local rng = Random.new()
local sharks: { [Model]: Shark } = {}
local folder: Folder
local spots: { { number } } = {}

local function notify(player: Player, text: string, kind: string?)
	Net.get("Notify"):FireClient(player, text, kind or "info")
end

local function headDir(m: Model, root: BasePart): Vector3
	for _, n in { "Head", "Jaw", "Body1" } do
		local p = m:FindFirstChild(n, true)
		if p and p:IsA("BasePart") and p ~= root then
			local v = root.CFrame:VectorToObjectSpace(p.Position - root.Position)
			v = Vector3.new(v.X, 0, v.Z)
			if v.Magnitude > 0.05 then
				return v.Unit
			end
		end
	end
	return Vector3.new(0, 0, -1)
end

local function healthBar(model: Model, root: BasePart, def: any)
	local bb = Instance.new("BillboardGui")
	bb.Name = "HealthBar"
	bb.Size = UDim2.fromOffset(if def.boss then 160 else 90, 12)
	bb.StudsOffsetWorldSpace = Vector3.new(0, def.length * 0.35 + 3, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Enabled = false
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 40)
	back.BorderSizePixel = 0
	back.Parent = bb
	local c1 = Instance.new("UICorner")
	c1.CornerRadius = UDim.new(1, 0)
	c1.Parent = back
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 70, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(1, 0)
	c2.Parent = fill
	bb.Adornee = root
	bb.Parent = model
end

local function pickSpot(def: any): (Vector3, number)
	for _ = 1, 20 do
		local s = spots[rng:NextInteger(1, #spots)]
		if s[3] >= def.length * 0.9 then
			return Vector3.new(s[1], C.surfaceY, s[2]), s[3]
		end
	end
	local s = spots[rng:NextInteger(1, #spots)]
	return Vector3.new(s[1], C.surfaceY, s[2]), math.max(s[3], def.length)
end

local function spawnOne(kind: string)
	local def = C.kinds[kind]
	local lib = ServerStorage:FindFirstChild("SeaMonsters")
	local src = lib and lib:FindFirstChild(kind)
	if not (src and src:IsA("Model")) or #spots == 0 then
		return
	end
	local m = src:Clone()
	local root = (m:FindFirstChild("RootPart", true) or m.PrimaryPart) :: BasePart?
	if not root then
		m:Destroy()
		return
	end
	m.PrimaryPart = root
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	local _, size = m:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z)
	if longest > 0 then
		m:ScaleTo(m:GetScale() * def.length / longest)
	end
	local center, radius = pickSpot(def)
	m:SetAttribute("Kind", kind)
	m:SetAttribute("SeaMonster", true)
	m:SetAttribute("HpFraction", 1)
	healthBar(m, root, def)
	local s: Shark = {
		kind = kind,
		model = m,
		root = root,
		offset = CFrame.lookAt(Vector3.zero, headDir(m, root)):Inverse(),
		hp = def.hp,
		center = center,
		radius = radius * rng:NextNumber(0.7, 1),
		angle = rng:NextNumber(0, math.pi * 2),
		dirSign = if rng:NextNumber() < 0.5 then -1 else 1,
		fleeUntil = 0,
		alive = true,
	}
	m.Parent = folder
	sharks[m] = s
end

local function defeat(s: Shark, player: Player)
	local def = C.kinds[s.kind]
	s.alive = false
	sharks[s.model] = nil
	local pos = s.root.Position
	local bonus = ((player:GetAttribute("CandyBonus") :: number?) or 1)
		* ((player:GetAttribute("BoostMult") :: number?) or 1)
		* ((player:GetAttribute("PassCandyMult") :: number?) or 1)
	local candy = math.max(1, math.floor(def.candy * bonus + 0.5))
	DataService.addCandy(player, candy, "Gameplay", "SeaMonster")
	DataService.bump(player, "defeated")
	DataService.bump(player, "sharks")
	local levelUp = DataService.addXp(player, def.xp)
	Net.get("CandyPop"):FireClient(player, pos + Vector3.new(0, 3, 0), candy, def.color)
	Net.get("CreatureDefeated"):FireAllClients(pos, s.kind, def.color, player)
	notify(player, ("+%d XP"):format(def.xp), "info")
	if levelUp then
		notify(player, ("LEVEL UP! Level %d"):format((player:GetAttribute("Level") :: number?) or 1), "success")
	end
	local d = DataService.get(player)
	if d and not d.skins[s.kind] and rng:NextNumber() < def.skinChance then
		d.skins[s.kind] = true
		notify(player, ("NEW SKIN: %s!"):format(s.kind), "success")
	end
	DataService.sync(player)
	s.model:Destroy()
	task.delay(C.respawnSeconds, spawnOne, s.kind)
end

-- Aangeroepen vanuit CreatureService.swing: zelfde reikwijdte en schade als bij wezens op het land.
function SeaMonsterService.swingHits(player: Player, hrp: BasePart, look: Vector3, dmg: number): number
	local hits = 0
	for _, s in sharks do
		if not s.alive then
			continue
		end
		local def = C.kinds[s.kind]
		local off = s.root.Position - hrp.Position
		if math.abs(off.Y) > def.length * 0.4 + 6 then
			continue
		end
		if
			not Combat.inReach(
				off.X,
				off.Z,
				look.X,
				look.Z,
				Config.Combat.reach + def.length * 0.45,
				Config.Combat.arcDot
			)
		then
			continue
		end
		hits += 1
		local left, done = Combat.hit(s.hp, dmg)
		s.hp = left
		local frac = left / def.hp
		s.model:SetAttribute("HpFraction", frac)
		local bar = s.model:FindFirstChild("HealthBar") :: BillboardGui?
		if bar then
			bar.Enabled = true
			local fill = bar:FindFirstChild("Fill", true) :: Frame?
			if fill then
				fill.Size = UDim2.fromScale(math.max(frac, 0.02), 1)
			end
		end
		Net.get("CreatureHit"):FireAllClients(s.model, dmg, frac, player)
		if done then
			defeat(s, player)
		else
			s.fleeUntil = os.clock() + C.fleeSeconds
		end
	end
	return hits
end

function SeaMonsterService.init()
	table.insert(require(script.Parent.CreatureService).extraTargets, SeaMonsterService.swingHits)
	folder = Instance.new("Folder")
	folder.Name = "SeaMonsters"
	folder.Parent = workspace
	for _, s in SeaSpots do
		if math.sqrt(s[1] * s[1] + s[2] * s[2]) <= C.maxDistance then
			table.insert(spots, s)
		end
	end
	for kind, def in C.kinds do
		for _ = 1, def.count do
			spawnOne(kind)
		end
	end
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, s in sharks do
			local def = C.kinds[s.kind]
			local speed = def.speed * (if now < s.fleeUntil then C.fleeMult else 1)
			s.angle += s.dirSign * speed / s.radius * dt
			local a = s.angle
			local pos = s.center
				+ Vector3.new(math.cos(a) * s.radius, math.sin(now * 0.7 + a) * 0.5, math.sin(a) * s.radius)
			local dir = Vector3.new(-math.sin(a) * s.dirSign, 0, math.cos(a) * s.dirSign)
			s.root.CFrame = CFrame.lookAt(pos, pos + dir) * s.offset
		end
	end)
end

return SeaMonsterService
