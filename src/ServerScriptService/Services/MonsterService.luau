--!strict
-- Transformatie: het gekozen monster komt op het character, de avatar wordt onzichtbaar,
-- en de kracht zet loopsnelheid, sprong, zweven en bereik (attributen voor de client).
-- Monsters zonder model (nog niet gebouwd) houden de avatar met een gloed in de rarity-kleur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local LimbRig = require(ReplicatedStorage.Shared.LimbRig)
local DataService = require(script.Parent.DataService)

local MonsterService = {}
local MORPH = "MonsterMorph"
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
	player:SetAttribute("ExtraJumps", stats.extraJumps or 0)
end

local function monsterPower(player: Player): string?
	local d = DataService.get(player)
	local def = d and d.equipped and Config.Monsters[d.equipped :: string]
	return def and def.power or nil
end

-- Krachtbol: geef even de kracht van een verslagen wezen, daarna terug naar je monster.
function MonsterService.boost(player: Player, power: string, seconds: number)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or not Config.PowerStats[power] then
		return
	end
	local ends = os.clock() + seconds
	boostEnds[player] = ends
	player:SetAttribute("BoostPower", power)
	player:SetAttribute("BoostEnds", workspace:GetServerTimeNow() + seconds)
	setPower(player, hum, monsterPower(player))
	task.delay(seconds, function()
		if boostEnds[player] ~= ends then
			return -- intussen een nieuwe bol gepakt
		end
		boostEnds[player] = nil
		player:SetAttribute("BoostPower", nil)
		player:SetAttribute("BoostEnds", nil)
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			setPower(player, h, monsterPower(player))
		end
	end)
end

local function applyMorph(player: Player, char: Model, name: string)
	local def = Config.Monsters[name]
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not def or not hum or not hrp then
		return
	end
	clearMorph(char)
	local rarity = rarityDef(def.rarity)
	local folder = Instance.new("Folder")
	folder.Name = MORPH
	folder.Parent = char

	local lib = ServerStorage:FindFirstChild("Monsters")
	local model = lib and lib:FindFirstChild(name)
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
			local feet = if multi
				then CFrame.new(m.CFrame:PointToObjectSpace((hrp.CFrame * CFrame.new(0, feetY, 0)).Position))
				else CFrame.new(0, -m.Size.Y / 2, 0)
			motor.C0 = hrp.CFrame:ToObjectSpace(m.CFrame * feet)
			motor.C1 = feet
			motor.Parent = m
			m.Parent = folder
		end
		if bodyClone then
			LimbRig.rig(folder, bodyClone)
		end
	else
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

	player:SetAttribute("Monster", name)
	player:SetAttribute("CandyBonus", rarity.bonus * zoneBonus(def.zone))
	setPower(player, hum, def.power)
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
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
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
	end)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	DataService.loaded.Event:Connect(function(player: Player)
		local d = DataService.get(player)
		if d and d.equipped and player.Character then
			pcall(applyMorph, player, player.Character, d.equipped :: string)
		end
		player:SetAttribute("CandyBonus", player:GetAttribute("CandyBonus") or 1)
	end)
end

return MonsterService
