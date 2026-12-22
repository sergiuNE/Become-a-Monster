--!strict
-- Transformatie: het gekozen monster komt op het character, de avatar wordt onzichtbaar,
-- en de kracht zet loopsnelheid, sprong, zweven en bereik (attributen voor de client).
-- Monsters zonder model (nog niet gebouwd) houden de avatar met een gloed in de rarity-kleur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Aura = require(ReplicatedStorage.Shared.Aura)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local LimbRig = require(ReplicatedStorage.Shared.LimbRig)
local DataService = require(script.Parent.DataService)
local Funnels = require(script.Parent.Funnels)

local MonsterService = {}
local MORPH = "MonsterMorph"
local MORPH_MAX = 22 -- hoogte van een Mythic-monster; bazen als monster worden hierop begrensd
local setPower: (Player, Humanoid, string?) -> ()

local function rarityDef(id: string)
	for _, r in Config.Rarities do
		if r.id == id then
			return r
		end
	end
	return Config.Rarities[1]
end

local function zoneBonus(id: string): number
	for _, z in Config.Zones do
		if z.id == id then
			return z.bonus
		end
	end
	return 1
end

local function setAvatarVisible(char: Model, visible: boolean)
	local morph = char:FindFirstChild(MORPH)
	for _, d in char:GetDescendants() do
		-- het zwaard (Tool) blijft zichtbaar, ook als je een monster bent
		local inTool = d:FindFirstAncestorWhichIsA("Tool") ~= nil
		if
			d:IsA("BasePart")
			and d.Name ~= "HumanoidRootPart"
			and not inTool
			and not (morph and d:IsDescendantOf(morph))
		then
			if d:GetAttribute("OrigT") == nil then
				d:SetAttribute("OrigT", d.Transparency)
			end
			d.Transparency = visible and (d:GetAttribute("OrigT") :: number) or 1
		elseif d:IsA("Decal") and d.Name == "face" then
			d.Transparency = visible and 0 or 1
		end
	end
end

local function clearMorph(char: Model)
	local old = char:FindFirstChild(MORPH)
	if old then
		old:Destroy()
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hl = hrp and hrp:FindFirstChild("MonsterGlow")
	if hl then
		hl:Destroy()
	end
	setAvatarVisible(char, true)
	local owner = Players:GetPlayerFromCharacter(char)
	if owner then
		owner:SetAttribute("MonsterHeight", nil)
	end
end

local function nameTag(char: Model, name: string, color: Color3)
	local head = char:FindFirstChild("Head") :: BasePart?
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local anchor = hrp or head
	if not anchor then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "MonsterTag"
	bb.Size = UDim2.fromOffset(160, 34)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 80
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = name
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = t
	t.Parent = bb
	bb.Parent = anchor
	return bb
end

-- Zet de kracht op de speler. Een actieve krachtbol (Boost) wint van de kracht van je monster.
local boostEnds: { [Player]: number } = {}

setPower = function(player: Player, hum: Humanoid, monsterPower: string?)
	local power = monsterPower
	if boostEnds[player] and os.clock() < boostEnds[player] then
		power = player:GetAttribute("BoostPower") :: string?
	end
	local stats = power and Config.PowerStats[power] or {}
	hum.UseJumpPower = false
	-- Robux-pass 2x Speed / Candy Magnet (attributen van PassService)
	hum.WalkSpeed = (stats.walkSpeed or Config.Default.walkSpeed) * ((player:GetAttribute("SpeedMult") :: number?) or 1)
	hum.JumpHeight = stats.jumpHeight or Config.Default.jumpHeight
	player:SetAttribute("Power", power)
	player:SetAttribute(
		"PickupRadius",
		(stats.pickupRadius or Config.Candy.pickupRadius) * ((player:GetAttribute("MagnetMult") :: number?) or 1)
	)
	player:SetAttribute("FallSpeed", stats.fallSpeed)
	player:SetAttribute("FlyUp", stats.flyUp)
	player:SetAttribute("ExtraJumps", stats.extraJumps or 0)
end

local function monsterPower(player: Player): string?
	local d = DataService.get(player)
	local def = d and d.equipped and Config.Monsters[d.equipped :: string]
	return def and def.power or nil
end

-- zichtbaar bij een gestolen kracht: vleugels (vliegen/zweven) en een gekleurd spoor, voor iedereen
local function clearPowerFx(char: Model)
	local old = char:FindFirstChild("PowerFx")
	if old then
		old:Destroy()
	end
end

local function powerFx(player: Player, char: Model, power: string)
	clearPowerFx(char)
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return
	end
	local color = Color3.fromRGB(255, 140, 40)
	for _, p in Config.PowerOrb.powers do
		if p.power == power then
			color = p.color
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "PowerFx"
	folder.Parent = char
	local h = math.max((player:GetAttribute("MonsterHeight") :: number?) or 5, 4)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, h * 0.12, 0)
	a0.Parent = hrp
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -h * 0.12, 0)
	a1.Parent = hrp
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.LightEmission = 0.8
	trail.Lifetime = 0.45
	trail.FaceCamera = true
	trail.Parent = folder
	folder.Destroying:Connect(function()
		a0:Destroy()
		a1:Destroy()
	end)
	if power ~= "Fly" and power ~= "Glide" then
		return
	end
	local size = math.clamp(h / 5, 1, 3)
	for _, side in { -1, 1 } do
		local root = Instance.new("Part")
		root.Name = "Wing"
		root.Size = Vector3.new(0.3, 0.3, 0.3)
		root.Transparency = 1
		root.CanCollide, root.CanQuery, root.CanTouch, root.Massless = false, false, false, true
		root.CFrame = hrp.CFrame * CFrame.new(side * 0.7 * size, 0.6 * size, 0.7 * size)
		local motor = Instance.new("Motor6D")
		motor.Name = "WingMotor"
		motor.Part0, motor.Part1 = hrp, root
		motor.C0 = hrp.CFrame:ToObjectSpace(root.CFrame)
		motor:SetAttribute("Side", side)
		motor.Parent = root
		-- drie veren als blokjes, van boven lang naar onder kort
		for i, f in { { 3.2, 0.55, 0.45 }, { 2.5, 0.55, -0.15 }, { 1.6, 0.55, -0.7 } } do
			local feather = Instance.new("Part")
			feather.Size = Vector3.new(f[1], f[2] * 1.25, 0.35) * size
			feather.Material = Enum.Material.Neon
			feather.Color = color:Lerp(Color3.new(1, 1, 1), (i - 1) * 0.3)
			feather.CanCollide, feather.CanQuery, feather.CanTouch, feather.Massless = false, false, false, true
			feather.CastShadow = false
			-- ronde veer (ellips) in plaats van een platte balk
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = feather
			feather.CFrame = root.CFrame
				* CFrame.new(side * f[1] * size / 2, f[3] * size, 0)
				* CFrame.Angles(0, 0, side * math.rad(14 - (i - 1) * 10))
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, feather
			weld.Parent = feather
			feather.Parent = root
		end
		root.Parent = folder
	end
end

-- Krachtbol: geef even de kracht van een verslagen wezen, daarna terug naar je monster.
function MonsterService.boost(player: Player, power: string, seconds: number, from: string?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not Config.PowerStats[power] then
		return
	end
	local ends = os.clock() + seconds
	boostEnds[player] = ends
	player:SetAttribute("BoostPower", power)
	player:SetAttribute("BoostFrom", from) -- welk wezen: de HUD toont zijn plaatje
	player:SetAttribute("BoostEnds", workspace:GetServerTimeNow() + seconds)
	setPower(player, hum, monsterPower(player))
	powerFx(player, char :: Model, power)
	task.delay(seconds, function()
		if boostEnds[player] ~= ends then
			return -- intussen een nieuwe bol gepakt
		end
		boostEnds[player] = nil
		player:SetAttribute("BoostPower", nil)
		player:SetAttribute("BoostFrom", nil)
		player:SetAttribute("BoostEnds", nil)
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			setPower(player, h, monsterPower(player))
		end
		if c then
			clearPowerFx(c)
		end
	end)
end

-- ---------- mensachtige monsters: een echt geriggede R15-avatar (ServerStorage.Avatars[naam]) ----------
-- Die wordt je karakter: de Roblox-loopanimaties laten armen en benen natuurlijk bewegen en je zwaard zit
-- gewoon in de hand. Andere monsters (dieren) blijven het model-op-je-avatar (Monsters-map, LimbRig).
local function avatarFor(name: string): Model?
	local lib = ServerStorage:FindFirstChild("Avatars")
	local av = lib and lib:FindFirstChild(name)
	return if av and av:IsA("Model") and av:FindFirstChildOfClass("Humanoid") then av else nil
end

local function swapToAvatar(player: Player, char: Model, av: Model, name: string)
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local new = av:Clone()
	new.Name = player.Name
	new:SetAttribute("AvatarMorph", name)
	local hum = new:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayName = player.DisplayName
	if not hum:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = hum
	end
	local animate = char:FindFirstChild("Animate")
	if animate and not new:FindFirstChild("Animate") then
		animate:Clone().Parent = new
	end
	-- grote avatars: de pas moet volledig meeschalen met de grootte. Standaard dempt Animate dat
	-- (ScaleDampeningPercent 0.4), dan trappelen de benen van een Pumpkin King 2x te snel ("raar lopen").
	hum.AutomaticScalingEnabled = true
	local anim = new:FindFirstChild("Animate")
	local damp = anim and anim:FindFirstChild("ScaleDampeningPercent")
	if damp and damp:IsA("NumberValue") then
		damp.Value = 1
	end
	for _, d in new:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	if hrp then
		new:PivotTo(hrp.CFrame + Vector3.new(0, 1, 0))
	end
	player.Character = new
	new.Parent = workspace
	char:Destroy()
end

local function applyMorph(player: Player, char: Model, name: string)
	local def = Config.Monsters[name]
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not def or not hum or not hrp then
		return
	end
	local current = char:GetAttribute("AvatarMorph") :: string?
	local av = avatarFor(name)
	if av and current ~= name then
		-- wordt je echte karakter; CharacterAdded komt terug hier met AvatarMorph = name
		swapToAvatar(player, char, av, name)
		return
	elseif current and current ~= name then
		-- van een avatar-monster naar iets anders: eerst je gewone avatar terug, op dezelfde plek
		local cf = hrp.CFrame
		player:LoadCharacter()
		local newChar = player.Character
		if newChar then
			newChar:PivotTo(cf + Vector3.new(0, 2, 0))
		end
		return
	end
	clearMorph(char)
	local rarity = rarityDef(def.rarity)
	local folder = Instance.new("Folder")
	folder.Name = MORPH
	folder.Parent = char

	local lib = ServerStorage:FindFirstChild("Monsters")
	local model = if current == name then nil else lib and lib:FindFirstChild(name)
	-- verslagen baas: hij gebruikt het wereldmodel (ServerStorage.Creatures), niet hoger dan MORPH_MAX studs
	if not model and def.boss and current ~= name then
		local cl = ServerStorage:FindFirstChild("Creatures")
		local src = cl and cl:FindFirstChild(name)
		if src and src:IsA("Model") then
			model = src:Clone()
			local _, sz = (model :: Model):GetBoundingBox()
			if sz.Y > MORPH_MAX then
				(model :: Model):ScaleTo((model :: Model):GetScale() * MORPH_MAX / sz.Y)
			end
		end
	end
	local meshes = {}
	local height = 0
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("MeshPart") then
				table.insert(meshes, d)
			end
		end
		if model:IsA("MeshPart") then
			table.insert(meshes, model)
		end
	end
	if #meshes > 0 then
		setAvatarVisible(char, false)
		local feetY = -(hum.HipHeight + hrp.Size.Y / 2)
		-- v3: losse delen (Body + ledematen) houden hun plek t.o.v. elkaar
		local multi = false
		for _, src in meshes do
			if LimbRig.isBody(src.Name) then
				multi = true
			end
		end
		local bottom = CFrame.new()
		if multi and model and model:IsA("Model") then
			local bb, bs = model:GetBoundingBox()
			bottom = CFrame.new(bb.Position - Vector3.new(0, bs.Y / 2, 0))
			height = bs.Y
		end
		local bodyClone: BasePart? = nil
		for _, src in meshes do
			local m = src:Clone()
			m.Anchored = false
			m.CanCollide = false
			m.CanQuery = false
			m.CanTouch = false
			m.Massless = true
			-- vastgelaste versiering (Deco) mag nooit vaststaan: dat zou de speler meetrekken
			for _, x in m:GetDescendants() do
				if x:IsA("BasePart") then
					x.Anchored = false
					x.CanCollide = false
					x.Massless = true
				end
			end
			if multi then
				m.CFrame = hrp.CFrame * CFrame.new(0, feetY, 0) * bottom:ToObjectSpace(src.CFrame)
				if not LimbRig.isBody(src.Name) then
					m.Parent = folder -- ledemaat: scharnier volgt hieronder via LimbRig
					continue
				end
				bodyClone = m
			else
				m.CFrame = hrp.CFrame * CFrame.new(0, feetY + m.Size.Y / 2, 0)
			end
			-- Motor6D i.p.v. weld: de client laat het monster huppen, waggelen en leunen (Transform)
			local motor = Instance.new("Motor6D")
			motor.Name = "MorphMotor"
			motor.Part0 = hrp
			motor.Part1 = m
			-- scharnier op de voeten: waggelen en leunen draaien rond de onderkant (stappen, niet tollen)
			-- in de kijkrichting van de speler: zo kantelt ook een gedraaide mesh de juiste kant op
			local feet = hrp.CFrame * CFrame.new(0, feetY, 0)
			motor.C0 = hrp.CFrame:ToObjectSpace(feet)
			motor.C1 = m.CFrame:ToObjectSpace(feet)
			motor.Parent = m
			m.Parent = folder
		end
		if bodyClone then
			LimbRig.rig(folder, bodyClone, hrp.CFrame)
		end
	elseif current ~= name then
		local hl = Instance.new("Highlight")
		hl.Name = "MonsterGlow"
		hl.FillColor = rarity.color
		hl.FillTransparency = 0.55
		hl.OutlineColor = rarity.color
		hl.Parent = hrp
	end
	-- Hoogte van het monster: naam erboven, camera schaalt mee (client leest MonsterHeight).
	if height == 0 then
		for _, m in folder:GetChildren() do
			if m:IsA("BasePart") then
				height = math.max(height, m.Size.Y)
			end
		end
	end
	player:SetAttribute("MonsterHeight", height > 0 and height or nil)
	local tag = nameTag(char, name, rarity.color)
	if tag then
		tag.Parent = folder
		tag.Adornee = hrp
		if height > 0 then
			tag.StudsOffset = Vector3.new(0, -(hum.HipHeight + hrp.Size.Y / 2) + height + 1.5, 0)
		end
	end

	-- zeldzame monsters: fonkels en gloed rond je personage (Epic, Legendary, Mythic)
	if def.rarity == "Epic" or def.rarity == "Legendary" or def.rarity == "Mythic" then
		Aura.apply(hrp, def.rarity, rarity.color, height)
	else
		Aura.clear(hrp)
	end
	player:SetAttribute("Monster", name)
	player:SetAttribute("CandyBonus", rarity.bonus * zoneBonus(def.zone))
	setPower(player, hum, def.power)
	pcall(MonsterService.refreshSword, char)
end

-- ---------- zwaard in de hand van het monster ----------
-- Het echte Tool-zwaard hangt aan de (onzichtbare) avatarhand. Ben je een monster met een rechterarm (of een lijf),
-- dan verbergen we het Tool-zwaard en zetten een kopie op maat in de hand van het monster.
local function setToolHidden(tool: Tool, hidden: boolean)
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then
			if d:GetAttribute("OrigT") == nil then
				d:SetAttribute("OrigT", d.Transparency)
			end
			d.Transparency = if hidden then 1 else d:GetAttribute("OrigT") :: number
		elseif d:IsA("Trail") then
			d.Enabled = not hidden
		end
	end
end

function MonsterService.refreshSword(char: Model)
	local morph = char:FindFirstChild(MORPH)
	local old = (morph or char):FindFirstChild("MorphSword")
	if old then
		old:Destroy()
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then
		return
	end
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	-- geriggede avatar (bv. Little Witch): kopie op schaal in de echte RightHand, zelfde greep als RightGrip
	if char:GetAttribute("AvatarMorph") ~= nil then
		local hand = char:FindFirstChild("RightHand") :: BasePart?
		local head = char:FindFirstChild("Head") :: BasePart?
		local foot = char:FindFirstChild("RightFoot") :: BasePart?
		local grip = hand and hand:FindFirstChild("RightGrip") :: Motor6D?
		if not (hand and head and foot and grip and handle) then
			setToolHidden(tool, false)
			return
		end
		local h = (head.Position.Y + head.Size.Y / 2) - (foot.Position.Y - foot.Size.Y / 2)
		local C = Config.MonsterSword
		local scale = math.clamp(h / C.baseHeight, C.minScale, C.maxScale)
		local m = Instance.new("Model")
		m.Name = "MorphSword"
		for _, d in tool:GetDescendants() do
			if d:IsA("BasePart") then
				local c = d:Clone()
				c:ClearAllChildren()
				for _, k in d:GetChildren() do
					if k:IsA("DataModelMesh") or k:IsA("SurfaceAppearance") or k:IsA("Decal") or k:IsA("Texture") then
						k:Clone().Parent = c
					end
				end
				c.Transparency = (d:GetAttribute("OrigT") :: number?) or d.Transparency
				c.Anchored = false
				c.CanCollide = false
				c.CanQuery = false
				c.CanTouch = false
				c.Massless = true
				c.Parent = m
				if d == handle then
					m.PrimaryPart = c
				end
			end
		end
		if not m.PrimaryPart then
			m:Destroy()
			return
		end
		m:ScaleTo(scale)
		local c1 = grip.C1
		c1 = (c1 - c1.Position) + c1.Position * scale
		local primary = m.PrimaryPart :: BasePart
		m:PivotTo(hand.CFrame * grip.C0 * c1:Inverse() * primary.CFrame:ToObjectSpace(m:GetPivot()))
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				local w = Instance.new("WeldConstraint")
				w.Part0 = hand
				w.Part1 = d
				w.Parent = d
			end
		end
		m.Parent = char
		setToolHidden(tool, true)
		return
	end
	local arm, body = nil, nil
	if morph then
		for _, d in morph:GetChildren() do
			if d:IsA("BasePart") then
				local n = string.match(d.Name, "_(%w+)$")
				if n == "ArmR" then
					arm = d
				elseif n == "Body" then
					body = d
				end
			end
		end
	end
	local hold = arm or body
	if not morph or not handle or not hold then
		setToolHidden(tool, false)
		return
	end
	local owner = Players:GetPlayerFromCharacter(char)
	local h = (owner and owner:GetAttribute("MonsterHeight") :: number?) or Config.MonsterSword.baseHeight
	local C = Config.MonsterSword
	local scale = math.clamp(h / C.baseHeight, C.minScale, C.maxScale)
	-- kopie van alle zwaardonderdelen als model
	local m = Instance.new("Model")
	m.Name = "MorphSword"
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then
			local c = d:Clone()
			c:ClearAllChildren()
			for _, k in d:GetChildren() do
				if k:IsA("DataModelMesh") or k:IsA("SurfaceAppearance") or k:IsA("Decal") or k:IsA("Texture") then
					k:Clone().Parent = c
				end
			end
			c.Transparency = (d:GetAttribute("OrigT") :: number?) or d.Transparency
			c.Anchored = false
			c.CanCollide = false
			c.CanQuery = false
			c.CanTouch = false
			c.Massless = true
			c.Parent = m
			if d == handle then
				m.PrimaryPart = c
			end
		end
	end
	if not m.PrimaryPart then
		m:Destroy()
		return
	end
	m:ScaleTo(scale)
	-- greep in de vuist: onderkant van de arm (of zijkant van het lijf), lemmet omhoog en iets naar voren
	local gripCF
	if arm then
		-- richting van het lichaam, niet van de arm: sommige armmodellen liggen gedraaid (Ghosty),
		-- dan stond het zwaard horizontaal. Positie: onderkant van de arm in de wereld.
		-- lihfolk-ignore: findfirstchild-chain (root wordt op de volgende regel op nil gecontroleerd)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local rot = if root then root.CFrame.Rotation else CFrame.identity
		local cf = arm.CFrame
		local halfY = 0.5
			* (
				math.abs(cf.RightVector.Y) * arm.Size.X
				+ math.abs(cf.UpVector.Y) * arm.Size.Y
				+ math.abs(cf.LookVector.Y) * arm.Size.Z
			)
		gripCF = CFrame.new(arm.Position - Vector3.new(0, halfY * 0.76, 0)) * rot * CFrame.new(0, 0, -0.15)
	else
		local b = hold :: BasePart
		gripCF = b.CFrame * CFrame.new(b.Size.X * 0.5, 0, -b.Size.Z * 0.2)
	end
	-- zwaard rechtop in de vuist, lemmet iets naar voren (het lemmet ligt op +Z van de Handle).
	-- Niet de RightGrip van de avatar: die gaat uit van een opgeheven arm, zonder die arm stak het
	-- zwaard horizontaal naar voren (Ghosty).
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rot = if root then root.CFrame.Rotation else gripCF.Rotation
	local primary = m.PrimaryPart :: BasePart
	local target = CFrame.new(gripCF.Position) * rot * CFrame.Angles(math.rad(-110), 0, 0)
	m:PivotTo(target * primary.CFrame:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0 = hold
			w.Part1 = d
			w.Parent = d
		end
	end
	m.Parent = morph
	setToolHidden(tool, true)
end

local function hookSword(char: Model)
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			-- laat RightGrip eerst ontstaan (bij een avatar-morph duurt dat soms een paar frames)
			local hand = char:FindFirstChild("RightHand")
			local t0 = os.clock()
			repeat
				task.wait()
			until not hand or hand:FindFirstChild("RightGrip") or os.clock() - t0 > 1
			pcall(MonsterService.refreshSword, char)
		end
	end)
	char.ChildRemoved:Connect(function(c)
		if c:IsA("Tool") then
			setToolHidden(c, false)
			local morph = char:FindFirstChild(MORPH)
			local old = (morph or char):FindFirstChild("MorphSword")
			if old then
				old:Destroy()
			end
		end
	end)
end

function MonsterService.equip(player: Player, name: string): boolean
	local d = DataService.get(player)
	if not d or not Config.Monsters[name] or (d.owned[name] or 0) <= 0 then
		return false
	end
	d.equipped = name
	local char = player.Character
	if char then
		local ok, err = pcall(applyMorph, player, char, name)
		if not ok then
			warn("[MonsterService] morph mislukt: " .. tostring(err))
		end
	end
	DataService.sync(player)
	return true
end

-- Geen monster meer: je eigen avatar terug, op dezelfde plek. Je monsters blijven van jou.
local lastBack: { [Player]: number } = {}
function MonsterService.backToMe(player: Player)
	local d = DataService.get(player)
	if not d or not d.equipped or os.clock() - (lastBack[player] or 0) < 2 then
		return
	end
	lastBack[player] = os.clock()
	Funnels.event(player, "BackToMe")
	-- lihfolk-ignore: findfirstchild-chain (Character gecontroleerd met and)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cf = hrp and hrp.CFrame
	d.equipped = nil
	player:SetAttribute("Monster", nil)
	player:SetAttribute("MonsterHeight", nil)
	player:SetAttribute("CandyBonus", 1)
	player:LoadCharacter()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if char and cf then
		char:PivotTo(cf + Vector3.new(0, 2, 0))
	end
	if hum then
		setPower(player, hum, nil)
	end
	DataService.sync(player)
end

-- Opnieuw snelheid/bereik zetten (bv. na een Robux-pass), met de kracht van je huidige monster.
function MonsterService.refreshPower(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local d = DataService.get(player)
	if not hum then
		return
	end
	local def = d and d.equipped and Config.Monsters[d.equipped :: string]
	setPower(player, hum, def and def.power or nil)
end

function MonsterService.init()
	Net.get("EquipRequest").OnServerEvent:Connect(function(player, name)
		if typeof(name) ~= "string" then
			return
		end
		MonsterService.equip(player, name)
	end)
	Net.get("BackToMe").OnServerEvent:Connect(MonsterService.backToMe)
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			hookSword(char)
			char:WaitForChild("HumanoidRootPart", 10)
			local d = DataService.get(player)
			if d and d.equipped then
				task.wait() -- laat accessoires eerst laden
				pcall(applyMorph, player, char, d.equipped :: string)
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(p)
		boostEnds[p] = nil
		lastBack[p] = nil
	end)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	DataService.loaded.Event:Connect(function(player: Player)
		local d = DataService.get(player)
		-- bazen die je al eerder versloeg: die kun je nu ook worden
		if d and d.bosses then
			for kind in d.bosses do
				if Config.Monsters[kind] and (d.owned[kind] or 0) <= 0 then
					d.owned[kind] = 1
				end
			end
		end
		if d and d.equipped and player.Character then
			pcall(applyMorph, player, player.Character, d.equipped :: string)
		end
		player:SetAttribute("CandyBonus", player:GetAttribute("CandyBonus") or 1)
	end)
end

return MonsterService
