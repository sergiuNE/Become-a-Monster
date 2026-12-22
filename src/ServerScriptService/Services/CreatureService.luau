--!strict
-- Wilde wezens in Pumpkin Town: rondlopen, tikken, verslaan (poef, geen bloed), krachtbol, temmen.
-- Ligt er een model in ServerStorage.Creatures[naam], dan wordt dat gebruikt; anders een schattig
-- blokjes-model (grote ogen, ronde vormen) tot de Blender-versie klaar is.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ServerStorage = game:GetService("ServerStorage")

local Aura = require(ReplicatedStorage.Shared.Aura)
local Config = require(ReplicatedStorage.Shared.Config)
local LimbRig = require(ReplicatedStorage.Shared.LimbRig)
local Net = require(ReplicatedStorage.Shared.Net)
local Combat = require(ReplicatedStorage.Shared.Core.Combat)
local Funnels = require(script.Parent.Funnels)
local Badges = require(script.Parent.Badges)
local DataService = require(script.Parent.DataService)
local MonsterService = require(script.Parent.MonsterService)

local CreatureService = {}

type Creature = {
	kind: string,
	model: Model,
	root: BasePart,
	hum: Humanoid?,
	hp: number,
	state: string, -- "alive" | "dizzy" | "gone"
	home: Vector3,
	nextWander: number,
	asleep: boolean?, -- geen speler in de buurt: verankerd, loopt niet (performance)
}

local creatures: { [Model]: Creature } = {}
local lastSwing: { [Player]: number } = {}
local folder: Folder
local orbFolder: Folder
local rng = Random.new()
local W = Config.CreatureWorld

local WHITE = Color3.fromRGB(255, 255, 255)
local INK = Color3.fromRGB(35, 25, 45)

local function part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, shape: string?): BasePart
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "egg" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end

-- Blokjes-placeholder. Alles relatief aan de romp; vooruit = -Z.
local function buildPlaceholder(kind: string, s: number, color: Color3, root: BasePart, model: Model)
	local c = root.CFrame
	local function add(size: Vector3, offset: CFrame, col: Color3, shape: string?)
		local p = part(model, size, c * offset, col, shape)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root -- root = het Visual-deel (zie build)
		w.Part1 = p
		w.Parent = p
		return p
	end
	if kind == "CandyGolem" then
		add(Vector3.new(s * 0.8, s * 0.8, s * 0.7), CFrame.new(), color)
		add(Vector3.new(s * 0.82, s * 0.12, s * 0.72), CFrame.new(0, s * 0.15, 0), WHITE) -- streep
		add(Vector3.new(s * 0.22, s * 0.5, s * 0.25), CFrame.new(-s * 0.52, -s * 0.05, 0), color)
		add(Vector3.new(s * 0.22, s * 0.5, s * 0.25), CFrame.new(s * 0.52, -s * 0.05, 0), color)
	elseif kind == "Jelly" then
		local body = add(Vector3.new(s, s * 0.8, s), CFrame.new(0, -s * 0.05, 0), color, "egg")
		body.Transparency = 0.12
		body.Material = Enum.Material.Glass
	else
		add(Vector3.new(s, s * 0.9, s), CFrame.new(), color, "egg")
	end
	if kind == "PumpkinPup" then
		add(Vector3.new(s * 0.12, s * 0.3, s * 0.12), CFrame.new(0, s * 0.5, 0), Color3.fromRGB(80, 160, 40))
		add(
			Vector3.new(s * 0.22, s * 0.32, s * 0.12),
			CFrame.new(-s * 0.3, s * 0.42, 0) * CFrame.Angles(0, 0, 0.4),
			color
		)
		add(
			Vector3.new(s * 0.22, s * 0.32, s * 0.12),
			CFrame.new(s * 0.3, s * 0.42, 0) * CFrame.Angles(0, 0, -0.4),
			color
		)
	elseif kind == "BatBuddy" then
		local wing = Color3.fromRGB(110, 60, 200)
		add(
			Vector3.new(s * 0.9, s * 0.08, s * 0.5),
			CFrame.new(-s * 0.75, s * 0.1, 0.1) * CFrame.Angles(0, 0, 0.35),
			wing
		)
		add(
			Vector3.new(s * 0.9, s * 0.08, s * 0.5),
			CFrame.new(s * 0.75, s * 0.1, 0.1) * CFrame.Angles(0, 0, -0.35),
			wing
		)
	end
	-- Grote, vriendelijke ogen met een lichtpuntje.
	local eye = s * (kind == "CandyGolem" and 0.18 or 0.3)
	local ez = -s * (kind == "CandyGolem" and 0.36 or 0.4)
	local ey = s * (kind == "CandyGolem" and 0.12 or 0.08)
	for _, side in { -1, 1 } do
		local ex = side * s * 0.2
		add(Vector3.one * eye, CFrame.new(ex, ey, ez), WHITE, "ball")
		add(Vector3.one * eye * 0.55, CFrame.new(ex, ey - eye * 0.05, ez - eye * 0.3), INK, "ball")
		add(Vector3.one * eye * 0.18, CFrame.new(ex + eye * 0.1, ey + eye * 0.08, ez - eye * 0.5), WHITE, "ball")
	end
end

-- Bouwt een wezen. withHumanoid = false voor huisdieren.
function CreatureService.build(kind: string, scale: number, withHumanoid: boolean): Model
	local def = Config.Creatures[kind]
	local s = def.size * scale
	local model = Instance.new("Model")
	model.Name = kind
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(s * 0.8, s * 0.5, s * 0.8)
	root.Transparency = 1
	root.CanCollide = true
	root.CanTouch = false
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root
	-- Alles wat je ziet hangt aan "Visual", dat met een Motor6D aan de romp zit.
	-- De client zet Motor6D.Transform voor waggelen en dobberen (lokaal, kost de server niets).
	local visual = Instance.new("Part")
	visual.Name = "Visual"
	visual.Size = Vector3.one * 0.2
	visual.Transparency = 1
	visual.CanCollide = false
	visual.CanQuery = false
	visual.CanTouch = false
	visual.Massless = true
	visual.CFrame = root.CFrame
	visual.Parent = model
	local motor = Instance.new("Motor6D")
	motor.Name = "VisualMotor"
	motor.Part0 = root
	motor.Part1 = visual
	motor.Parent = root
	local footprint = Vector3.new(s, 0, s)

	local lib = ServerStorage:FindFirstChild("Creatures")
	local custom = lib and lib:FindFirstChild(kind)
	if custom and custom:IsA("Model") then
		local c = custom:Clone()
		c:ScaleTo(c:GetScale() * scale * (def.modelScale or 1)) -- relatief: de bibliotheek is al op maat geschaald
		-- Onderkant van het model op de grond onder de romp (grond = romp - s/2 door HipHeight).
		local bb, bsize = c:GetBoundingBox()
		local want = root.Position - Vector3.new(0, s * 0.5, 0)
		local have = bb.Position - Vector3.new(0, bsize.Y / 2, 0)
		c:PivotTo(c:GetPivot() + (want - have))
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0 = visual
				w.Part1 = d
				w.Parent = d
			end
		end
		-- v3-monsters met losse ledematen: armen/benen/staart/vleugels krijgen een scharnier aan het lijf
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") and LimbRig.isBody(d.Name) then
				LimbRig.rig(c, d, root.CFrame)
				break
			end
		end
		c.Parent = model
		footprint = Vector3.new(bsize.X, 0, bsize.Z)
	else
		buildPlaceholder(kind, s, def.color, visual, model)
	end
	-- Botsing: een onzichtbare doos zo breed en hoog als het dier, zodat spelers er niet door of over lopen.
	-- Grond ligt op romp - s/2 (HipHeight); de doos begint net boven de grond.
	local height = math.max(s * 0.85, 4.5) -- hoger dan een speler kan opstappen
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Size = Vector3.new(math.max(footprint.X * 0.85, 1), height, math.max(footprint.Z * 0.85, 1))
	hitbox.CFrame = root.CFrame * CFrame.new(0, -s * 0.5 + 0.4 + height / 2, 0)
	hitbox.Transparency = 1
	hitbox.CanCollide = withHumanoid
	hitbox.CanQuery = false
	hitbox.CanTouch = false
	hitbox.Massless = true
	local hw = Instance.new("WeldConstraint")
	hw.Part0 = root
	hw.Part1 = hitbox
	hw.Parent = hitbox
	hitbox.Parent = model
	model:SetAttribute("AnimScale", s)

	if withHumanoid then
		local hum = Instance.new("Humanoid")
		hum.HipHeight = s * 0.25
		hum.WalkSpeed = def.speed
		hum.MaxHealth = math.huge
		hum.Health = math.huge
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.Parent = model
	end
	return model
end

local function healthBar(model: Model, def: any): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "HealthBar"
	bb.Size = UDim2.fromOffset(90, 14)
	bb.StudsOffsetWorldSpace = Vector3.new(0, def.size * 0.75 + 1, 0)
	bb.MaxDistance = if def.boss then 120 else 90
	bb.Enabled = def.boss == true -- bazen tonen hun balk altijd
	if def.boss then
		bb.Size = UDim2.fromOffset(220, 22)
	end
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = INK
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(91, 227, 26)
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Parent = back
	bb.Adornee = model.PrimaryPart
	bb.Parent = model
	return bb
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function groundAt(x: number, z: number, minY: number?): Vector3?
	local list: { Instance } = { folder, orbFolder }
	local candy = workspace:FindFirstChild("CandyDrops")
	if candy then
		table.insert(list, candy)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -500, 0), rayParams)
	-- alleen op terrein (niet op daken, boomkruinen of ruïnes) en niet in het water
	if
		not hit
		or hit.Instance ~= workspace.Terrain
		or hit.Material == Enum.Material.Water
		or hit.Position.Y < (minY or W.minGroundY)
	then
		return nil
	end
	return hit.Position
end

local function randomSpot(def: any?): Vector3?
	local area = def and def.area
	if area then
		-- bazen met een eigen gebied (jungle, moeras) spawnen daar
		for _ = 1, 30 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = math.sqrt(rng:NextNumber()) * area.radius
			local pos = groundAt(area.x + math.cos(a) * r, area.z + math.sin(a) * r, area.minY)
			if pos then
				return pos
			end
		end
		return nil
	end
	for _ = 1, 30 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = if rng:NextNumber() < W.nearSpawnChance
			then rng:NextNumber(W.avoidRadius, W.avoidRadius + W.nearSpawnBand)
			else rng:NextNumber(W.avoidRadius, W.spawnRadius)
		local pos = groundAt(math.cos(a) * r, math.sin(a) * r)
		if pos then
			return pos
		end
	end
	return nil
end

local function spawnOne(kind: string)
	local def = Config.Creatures[kind]
	local pos = randomSpot(def)
	if not pos then
		task.delay(W.respawnSeconds, spawnOne, kind)
		return
	end
	local model = CreatureService.build(kind, 1, true)
	local s = def.size
	model:PivotTo(CFrame.new(pos + Vector3.new(0, s * 0.5 + 0.5, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
	healthBar(model, def)
	model:SetAttribute("Kind", kind)
	model:SetAttribute("HpFraction", 1)
	-- bazen: gouden fonkels en gloed (reel-look), zodat je ze van ver ziet
	if def.boss then
		local hb = model:FindFirstChild("Hitbox")
		if hb and hb:IsA("BasePart") then
			Aura.apply(hb, "boss", def.color, s)
		end
	end
	CollectionService:AddTag(model, "Creature")
	if
		workspace:GetAttribute("Weather") == "Fog"
		and not def.boss
		and rng:NextNumber() < Config.Weather.golden.chance
	then
		CreatureService.goldify(model)
	end
	model.Parent = folder
	local root = model.PrimaryPart :: BasePart
	root:SetNetworkOwner(nil)
	creatures[model] = {
		kind = kind,
		model = model,
		root = root,
		hum = model:FindFirstChildOfClass("Humanoid"),
		hp = def.hp,
		state = "alive",
		home = pos,
		nextWander = os.clock() + rng:NextNumber(0, 2),
	}
end

-- Gouden wezen (mist): goud randje en glitters, en meer snoep.
function CreatureService.goldify(model: Model)
	if model:GetAttribute("Golden") then
		return
	end
	model:SetAttribute("Golden", true)
	local h = Instance.new("Highlight")
	h.Name = "Golden"
	h.FillColor = Color3.fromRGB(255, 210, 40)
	h.FillTransparency = 0.55
	h.OutlineColor = Color3.fromRGB(255, 240, 150)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	local root = model.PrimaryPart
	if root then
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Color3.fromRGB(255, 220, 80)
		sp.Parent = root
	end
end

-- bij het begin van de mist: een deel van de wezens die er al zijn wordt goud
function CreatureService.goldenWave()
	for model, c in creatures do
		local def = Config.Creatures[c.kind]
		if c.state == "alive" and not def.boss and rng:NextNumber() < Config.Weather.golden.chance then
			CreatureService.goldify(model)
		end
	end
end

local function despawn(c: Creature)
	c.state = "gone"
	creatures[c.model] = nil
	c.model:Destroy()
	task.delay(W.respawnSeconds, spawnOne, c.kind)
end

local function dropOrb(pos: Vector3, kind: string)
	local def = Config.Creatures[kind]
	local orb = Instance.new("Part")
	orb.Name = "PowerOrb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.one * Config.PowerOrb.size
	orb.Material = Enum.Material.Neon
	orb.Color = def.color
	orb.Anchored = true
	orb.CanCollide = false
	orb.CanQuery = false
	orb.CastShadow = false
	orb.Position = pos + Vector3.new(0, 1.5, 0)
	orb:SetAttribute("Power", def.power)
	orb:SetAttribute("From", kind)
	-- grote bol met glitters en een naambordje, vaak een gave kracht
	local lifetime = Config.PowerOrb.lifetime
	local E = Config.PowerOrb
	orb:SetAttribute("Seconds", E.seconds)
	local label = string.upper(def.power) .. "!"
	local tint = def.color
	if math.random() < E.specialChance then
		local pick = E.powers[math.random(1, #E.powers)]
		label, tint = pick.label, pick.color
		orb.Color = tint
		orb:SetAttribute("Power", pick.power)
	end
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(tint, Color3.new(1, 1, 1))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new(0.6, 0)
	sparkle.Lifetime = NumberRange.new(0.6, 1)
	sparkle.Rate = 12
	sparkle.Speed = NumberRange.new(1, 3)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Parent = orb
	local tag = Instance.new("BillboardGui")
	tag.Name = "EventTag"
	tag.Size = UDim2.fromOffset(110, 34)
	tag.StudsOffsetWorldSpace = Vector3.new(0, E.size, 0)
	tag.AlwaysOnTop = true
	tag.MaxDistance = 90
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = label
	t.TextColor3 = tint
	t.Parent = tag
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = t
	tag.Parent = orb
	local light = Instance.new("PointLight")
	light.Color = orb.Color
	light.Range = 10
	light.Brightness = 2
	light.Parent = orb
	CollectionService:AddTag(orb, "PowerOrb")
	orb.Parent = orbFolder
	task.delay(lifetime, function()
		if orb.Parent then
			orb:Destroy()
		end
	end)
end

CreatureService.dropOrb = dropOrb -- ook de schatkist laat een krachtbol vallen

-- Verslagen: altijd snoep voor wie tikte. Tembaar = eerst duizelig met een Tame-prompt.
local function defeat(c: Creature, attacker: Player)
	local def = Config.Creatures[c.kind]
	local pos = c.root.Position
	local bonus = ((attacker:GetAttribute("CandyBonus") :: number?) or 1)
		* ((attacker:GetAttribute("BoostMult") :: number?) or 1)
		* ((attacker:GetAttribute("PetBonus") :: number?) or 1)
	if c.model:GetAttribute("Golden") then
		bonus *= Config.Weather.golden.candyMult
	end
	bonus *= (attacker:GetAttribute("PassCandyMult") :: number?) or 1 -- Robux-pass 2x Candy
	local amount = math.max(1, math.floor(def.candy * bonus + 0.5))
	DataService.addCandy(attacker, amount, "Gameplay", "Defeat")
	DataService.bump(attacker, "defeated")
	-- per soort tellen (Farm: na Config.Farm.defeatsToAdd keer mag dit dier op je farm). Bazen niet.
	local ad = DataService.get(attacker)
	if ad and def.boss then
		ad.bosses = ad.bosses or {}
		if not ad.bosses[c.kind] then
			ad.bosses[c.kind] = true
			attacker:SetAttribute("Boss_" .. c.kind, true)
			Funnels.onboarding(attacker, "FirstBoss")
			-- verslagen baas: je kunt hem nu worden (Monsters-boek > EQUIP)
			if Config.Monsters[c.kind] then
				ad.owned[c.kind] = math.max(ad.owned[c.kind] or 0, 1)
				Net.get("RewardBurst"):FireClient(attacker, {
					title = "NEW MONSTER!",
					items = { (c.kind:gsub("(%l)(%u)", "%1 %2")) .. " unlocked!", "Equip it in Monsters" },
				})
			end
			for bi, bz in Config.Zones do
				if bz.boss == c.kind then
					Funnels.boss(attacker, bi, c.kind)
					Badges.award(attacker, "BossBonker")
					if c.kind == "KingSlime" then
						Badges.award(attacker, "SlimeKing")
					end
				end
			end
			-- poortbaas? dan meteen melden welk eiland nu open kan
			for i, z in Config.Zones do
				local nextZone = Config.Zones[i + 1]
				if z.boss == c.kind and nextZone then
					Net.get("RewardBurst"):FireClient(attacker, {
						title = "BOSS DEFEATED!",
						items = { "Bridge to " .. (nextZone.id:gsub("(%l)(%u)", "%1 %2")) .. " is open!" },
					})
				end
			end
		end
	end
	if ad and not def.boss then
		ad.farm.defeated = ad.farm.defeated or {}
		ad.farm.defeated[c.kind] = (ad.farm.defeated[c.kind] or 0) + 1
	end
	Net.get("CandyPop"):FireClient(attacker, pos + Vector3.new(0, def.size * 0.6, 0), amount, def.color)

	if not def.tameable then
		Net.get("CreatureDefeated"):FireAllClients(pos, c.kind, def.color, attacker)
		dropOrb(pos, c.kind)
		despawn(c)
		return
	end

	c.state = "dizzy"
	c.model:SetAttribute("Dizzy", true)
	if c.hum then
		c.hum.WalkSpeed = 0
		c.hum:Move(Vector3.zero)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Tame"
	prompt.ObjectText = c.kind
	prompt.HoldDuration = 0 -- één keer drukken, niet vasthouden
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = c.root
	local done = false
	prompt.Triggered:Connect(function(player)
		if done or c.state ~= "dizzy" then
			return
		end
		done = true
		dropOrb(c.root.Position, c.kind) -- ook een getemd wezen laat een bol vallen
		local d = DataService.get(player)
		if d then
			d.pets[c.kind] = (d.pets[c.kind] or 0) + 1
			DataService.bump(player, "tamed")
			d.pet = c.kind
			DataService.sync(player)
			Net.get("Tamed"):FireClient(player, c.kind)
			CreatureService.petChanged:Fire(player)
		end
		Net.get("CreatureDefeated"):FireAllClients(c.root.Position, c.kind, def.color, player)
		despawn(c)
	end)
	task.delay(Config.Tame.windowSeconds, function()
		if done or c.state ~= "dizzy" then
			return
		end
		done = true
		Net.get("CreatureDefeated"):FireAllClients(c.root.Position, c.kind, def.color, attacker)
		dropOrb(c.root.Position, c.kind)
		despawn(c)
	end)
end

-- Een zwaai: de server beslist wat raak is (afstand, richting, cooldown).
function CreatureService.swing(player: Player): number
	local now = os.clock()
	if not Combat.cooldownOk(lastSwing[player], now, Config.Combat.cooldown) then
		return 0
	end
	lastSwing[player] = now
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum or hum.Health <= 0 then
		return 0
	end
	local tool = char:FindFirstChild("Sword")
	if not tool then
		return 0 -- zwaard moet in je hand zijn
	end
	Net.get("Swing"):FireAllClients(player)
	local d = DataService.get(player)
	local swordDamage = 1
	for _, s in Config.Swords do
		if d and s.id == d.sword then
			swordDamage = s.damage
		end
	end
	local dmg = Combat.damage(swordDamage, (player:GetAttribute("CandyBonus") :: number?) or 1)
		* ((player:GetAttribute("DamageMult") :: number?) or 1) -- Robux-pass 2x Power
	if d and (d.stats.defeated or 0) < Config.Rookie.defeats then
		dmg *= Config.Rookie.damageMult -- de eerste paar wezens gaan snel neer
	end
	local look = hrp.CFrame.LookVector
	local hits = 0
	for _, c in creatures do
		if c.state ~= "alive" then
			continue
		end
		local def = Config.Creatures[c.kind]
		local off = c.root.Position - hrp.Position
		if math.abs(off.Y) > def.size + 6 then
			continue
		end
		if
			not Combat.inReach(off.X, off.Z, look.X, look.Z, Config.Combat.reach + def.size * 0.5, Config.Combat.arcDot)
		then
			continue
		end
		hits += 1
		local left, done = Combat.hit(c.hp, dmg)
		c.hp = left
		local frac = left / def.hp
		c.model:SetAttribute("HpFraction", frac)
		local bar = c.model:FindFirstChild("HealthBar") :: BillboardGui?
		if bar then
			bar.Enabled = true
			local fill = bar:FindFirstChild("Fill", true) :: Frame?
			if fill then
				fill.Size = UDim2.fromScale(math.max(frac, 0.02), 1)
			end
		end
		-- Wegduwen, weg van de speler (bazen schuiven minder).
		local flat = Vector3.new(off.X, 0, off.Z)
		local dir = flat.Magnitude > 0.01 and flat.Unit or look
		local push = Config.Combat.knockback / math.max(1, def.size / 3)
		c.root.AssemblyLinearVelocity = dir * push + Vector3.new(0, push * 0.5, 0)
		Net.get("CreatureHit"):FireAllClients(c.model, dmg, frac, player)
		if done then
			defeat(c, player)
		else
			-- Even weglopen van de speler: voelt levend.
			if c.hum then
				c.hum:MoveTo(c.root.Position + dir * 14)
			end
			c.nextWander = now + 1.5
		end
	end
	-- andere doelen (zeemonsters) delen dezelfde zwaai, cooldown en schade
	for _, fn in CreatureService.extraTargets do
		local ok, n = pcall(fn, player, hrp, look, dmg)
		if ok and type(n) == "number" then
			hits += n
		end
	end
	return hits
end

CreatureService.extraTargets = {} :: { (Player, BasePart, Vector3, number) -> number }

-- Dichtstbijzijnde levende wezen (voor de tutorialpijl en tests).
-- Alleen voor Studio-tests (Main.server Debug): bazen op 1 leven, en een lijst met waar ze staan.
function CreatureService.debugBosses(): { { kind: string, model: Model } }
	local out = {}
	for _, c in creatures do
		local def = Config.Creatures[c.kind]
		if def and def.boss and c.state == "alive" then
			c.hp = 1
			table.insert(out, { kind = c.kind, model = c.model })
		end
	end
	return out
end

function CreatureService.nearest(pos: Vector3): Model?
	local best, bestD = nil, math.huge
	for m, c in creatures do
		if c.state == "alive" then
			local dist = (c.root.Position - pos).Magnitude
			if dist < bestD then
				best, bestD = m, dist
			end
		end
	end
	return best
end

CreatureService.petChanged = Instance.new("BindableEvent") -- (player)

function CreatureService.init()
	folder = Instance.new("Folder")
	folder.Name = "Creatures"
	folder.Parent = workspace
	orbFolder = Instance.new("Folder")
	orbFolder.Name = "PowerOrbs"
	orbFolder.Parent = workspace

	Net.get("SwingRequest").OnServerEvent:Connect(function(player)
		CreatureService.swing(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastSwing[p] = nil
	end)

	-- Wacht kort op de map (terrein en props) voor de eerste spawn.
	task.spawn(function()
		local map = workspace:WaitForChild("PumpkinTown", 30)
		if map then
			map:WaitForChild("Props", 10)
		end
		for kind, def in Config.Creatures do
			for _ = 1, def.count do
				spawnOne(kind)
			end
		end
	end)

	-- Slapen: wezens ver van alle spelers worden verankerd (geen physics, geen rondlopen).
	-- 147 wezens op 6 eilanden kostten anders ~15 server-fps; je ziet ze van ver toch niet bewegen.
	local sleepAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		sleepAcc += dt
		if sleepAcc < 1 then
			return
		end
		sleepAcc = 0
		local spots = {}
		for _, p in Players:GetPlayers() do
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				table.insert(spots, hrp.Position)
			end
		end
		for _, c in creatures do
			if c.state ~= "alive" then
				continue
			end
			local near = false
			for _, pos in spots do
				if (pos - c.root.Position).Magnitude < W.sleepDistance then
					near = true
					break
				end
			end
			if near and c.asleep then
				c.asleep = false
				c.root.Anchored = false
			elseif not near and not c.asleep then
				c.asleep = true
				c.root.Anchored = true
			end
		end
	end)

	-- Baas-stamp (Config.BossSlam): rode cirkel, even wachten, dan een duw voor wie erin staat.
	local nextSlam: { [Model]: number } = {}
	local slamRay = RaycastParams.new()
	slamRay.FilterType = Enum.RaycastFilterType.Include
	slamRay.FilterDescendantsInstances = { workspace.Terrain }
	task.spawn(function()
		local S = Config.BossSlam
		while true do
			task.wait(0.5)
			local now = os.clock()
			for model, c in creatures do
				local def = Config.Creatures[c.kind]
				if not (def and def.boss and c.state == "alive" and c.root) then
					continue
				end
				local pos = c.root.Position
				local near = false
				for _, p in Players:GetPlayers() do
					local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if hrp and (hrp.Position - pos).Magnitude < S.range then
						near = true
					end
				end
				if not near then
					nextSlam[model] = nil
					continue
				end
				if not nextSlam[model] then
					nextSlam[model] = now + S.every
				elseif now >= nextSlam[model] then
					nextSlam[model] = now + S.every
					local hit = workspace:Raycast(pos, Vector3.new(0, -80, 0), slamRay)
					local ground = if hit then hit.Position else pos - Vector3.new(0, 4, 0)
					-- grote baas = grote cirkel (een T-Rex stampt verder dan een Jungle King)
					local radius = math.clamp(((def :: any).size or 10) * 1.4, S.radius, 45)
					local ring = Instance.new("Part")
					ring.Name = "SlamWarning"
					ring.Shape = Enum.PartType.Cylinder
					ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch = true, false, false, false
					ring.Material = Enum.Material.Neon
					ring.Color = Color3.fromRGB(255, 60, 60)
					ring.Transparency = 0.45
					ring.Size = Vector3.new(0.3, 4, 4)
					ring.CFrame = CFrame.new(ground + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
					ring.Parent = workspace
					TweenService:Create(
						ring,
						TweenInfo.new(S.warn, Enum.EasingStyle.Linear),
						{ Size = Vector3.new(0.3, radius * 2, radius * 2) }
					):Play()
					task.delay(S.warn, function()
						ring:Destroy()
						if c.state ~= "alive" then
							return
						end
						-- de client beweegt zijn eigen karakter: hij duwt zichzelf weg als hij in de cirkel staat
						for _, p in Players:GetPlayers() do
							local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
							if hrp and (hrp.Position - ground).Magnitude < S.range then
								Net.get("BossSlam"):FireClient(p, ground, radius)
							end
						end
					end)
				end
			end
		end
	end)

	-- Nieuwe speler zonder wezen in de buurt: zet er een (dat bij niemand anders staat) vlak voor hem neer.
	task.spawn(function()
		local R = Config.Rookie
		while true do
			task.wait(1.5)
			for _, player in Players:GetPlayers() do
				local d = DataService.get(player)
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not d or not hrp or (d.stats.defeated or 0) >= R.defeats or player:GetAttribute("AtHome") then
					continue
				end
				local near, free: Creature? = false, nil
				for _, c in creatures do
					local def = Config.Creatures[c.kind]
					if c.state ~= "alive" or def.boss or not c.root.Parent then
						continue
					end
					if (c.root.Position - hrp.Position).Magnitude < R.near then
						near = true
						break
					end
					if c.kind == R.kind and not free then
						local alone = true
						for _, o in Players:GetPlayers() do
							local h = o.Character and o.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
							if h and (h.Position - c.root.Position).Magnitude < 60 then
								alone = false
							end
						end
						free = if alone then c else nil
					end
				end
				if near or not free then
					continue
				end
				local c = free :: Creature
				for _, turn in { 0, 0.6, -0.6, 1.3, -1.3, 3.1 } do
					local dir = (hrp.CFrame * CFrame.Angles(0, turn, 0)).LookVector
					local g = groundAt(hrp.Position.X + dir.X * R.spawnAhead, hrp.Position.Z + dir.Z * R.spawnAhead)
					if g and math.abs(g.Y - hrp.Position.Y) < 10 then
						c.model:PivotTo(CFrame.new(g + Vector3.new(0, Config.Creatures[c.kind].size * 0.5 + 0.5, 0)))
						c.home = g
						c.nextWander = os.clock() + 6
						break
					end
				end
			end
		end
	end)

	-- Rondlopen en krachtbollen oppakken, 10 keer per seconde.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local now = os.clock()
		-- kapot wezen (romp weggeslingerd of in de leegte gevallen): opruimen en opnieuw laten spawnen,
		-- anders blijft er een baas achter die je nooit meer kunt verslaan
		local broken = {}
		for _, c in creatures do
			if
				c.state == "alive" and (not c.root or not c.root:IsDescendantOf(workspace) or c.root.Position.Y < -50)
			then
				table.insert(broken, c)
			end
		end
		for _, c in broken do
			despawn(c)
		end
		for _, c in creatures do
			if c.state ~= "alive" or not c.hum or now < c.nextWander or c.asleep then
				continue
			end
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(4, W.wanderDistance)
			local target = c.home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			c.hum:MoveTo(target)
			c.nextWander = now + rng:NextNumber(W.wanderEvery[1], W.wanderEvery[2])
		end
		for _, orb in orbFolder:GetChildren() do
			if not orb:IsA("BasePart") then
				continue
			end
			for _, p in Players:GetPlayers() do
				local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp and (hrp.Position - orb.Position).Magnitude <= Config.PowerOrb.pickupRadius then
					local power = orb:GetAttribute("Power") :: string
					local from = orb:GetAttribute("From") :: string?
					orb:Destroy()
					local secs = (orb:GetAttribute("Seconds") :: number?) or Config.PowerOrb.seconds
					MonsterService.boost(p, power, secs, from)
					Net.get("PowerBoost"):FireClient(p, power, secs)
					break
				end
			end
		end
	end)
end

return CreatureService
