--!strict
-- Tutorial voor de eerste 5 minuten, zonder tekst: gele pijlen OP DE GROND van jou naar het doel
-- (een lichtgolf loopt erdoorheen), een springende pijl boven het doel, en voor UI-stappen een
-- springende pijl naast de knop.
--   1 snoep  ->  2 een wezen bonken  ->  3 krachtbol pakken (kracht stelen)  ->  4 brouwen (monster worden)
--   ->  5 temmen (huisdier)  ->  6 de Shop openen  ->  Starter Pack van de server  ->  7 je huis (Home-knop)
-- Ook de doelbalk toont tijdens de tutorial geen woorden, alleen een icoon en een teller.
-- Start vanzelf als je nog geen monster hebt; opnieuw via Settings (attribuut TutorialStep).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local player = Players.LocalPlayer
local TutorialController = {}

local ARROW_IMG = "rbxassetid://133041450497410" -- pijl uit de Folk Stud-kit (wijst naar rechts)
local YELLOW = Color3.fromRGB(255, 230, 0)
local CANDY_GOAL = 10
local PATH_COUNT = 14
local PATH_STEP = 6 -- studs tussen pijlen

local gui: ScreenGui
local marker: BillboardGui
local uiArrow: ImageLabel
local path: { Part } = {}
local pathFolder: Folder
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function nearestTagged(tag: string, from: Vector3, filter: ((Instance) -> boolean)?): BasePart?
	local best, bestD = nil, math.huge
	for _, inst in CollectionService:GetTagged(tag) do
		local part = if inst:IsA("Model") then inst.PrimaryPart else inst
		if part and part:IsA("BasePart") and (not filter or filter(inst)) then
			local d = (part.Position - from).Magnitude
			if d < bestD then
				best, bestD = part, d
			end
		end
	end
	return best
end

local function cauldron(): BasePart?
	local map = workspace:FindFirstChild("PumpkinTown")
	local props = map and map:FindFirstChild("Props")
	return props and props:FindFirstChild("BigGreenCauldron") :: BasePart?
end

local function makePath()
	pathFolder = Instance.new("Folder")
	pathFolder.Name = "TutorialPath"
	pathFolder.Parent = workspace
	for i = 1, PATH_COUNT do
		local p = Instance.new("Part")
		p.Name = "Arrow" .. i
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(5, 0.1, 5)
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.Texture = ARROW_IMG
		d.Color3 = YELLOW
		d.Parent = p
		p.Parent = pathFolder
		path[i] = p
	end
end

-- Pijlen over de grond van speler naar doel; ongebruikte pijlen verdwijnen onder de grond.
local function layPath(from: Vector3, to: Vector3?)
	local list: { Instance } = { pathFolder }
	if player.Character then
		table.insert(list, player.Character)
	end
	for _, n in { "Creatures", "Pets", "CandyDrops", "PowerOrbs" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	rayParams.FilterDescendantsInstances = list
	local flat = to and Vector3.new(to.X - from.X, 0, to.Z - from.Z) or Vector3.zero
	local dist = flat.Magnitude
	local dir = dist > 0.1 and flat.Unit or Vector3.zAxis
	local used = 0
	if to then
		for i = 1, PATH_COUNT do
			local along = 5 + (i - 1) * PATH_STEP
			if along > dist - 3 then
				break
			end
			local p = from + dir * along
			-- vanaf heuphoogte zoeken, anders landt de pijl bovenop pilaren en daken
			local hit = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), rayParams)
			if hit then
				used = i
				-- Part -Z wijst vooruit; de afbeelding wijst naar rechts, dus 90 graden draaien
				-- boven het gras uit (terreingras is ruim een stud hoog)
				local lift = if hit.Material == Enum.Material.Grass then 1.6 else 0.2
				path[i].CFrame = CFrame.lookAt(
					hit.Position + Vector3.new(0, lift, 0),
					hit.Position + Vector3.new(0, lift, 0) + dir
				) * CFrame.Angles(0, math.rad(-90), 0)
			end
		end
	end
	for i = used + 1, PATH_COUNT do
		path[i].CFrame = CFrame.new(0, -500, 0)
	end
end

-- Baas: het model als het geladen is, anders een vast punt in zijn gebied (Config.Creatures[..].area).
local bossMarker: BasePart? = nil
local function bossTarget(kind: string?): BasePart?
	if not kind then
		return nil
	end
	local folder = workspace:FindFirstChild("Creatures")
	local m = folder and folder:FindFirstChild(kind)
	if m and m:IsA("Model") and m.PrimaryPart then
		return m.PrimaryPart
	end
	local def = Config.Creatures[kind]
	local area = def and (def :: any).area
	if not area then
		return nil
	end
	if not bossMarker then
		local p = Instance.new("Part")
		p.Name = "BossMarker"
		p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = true, false, false, 1
		p.Size = Vector3.one
		p.Parent = workspace
		bossMarker = p
	end
	local mk = bossMarker :: BasePart
	mk.Position = Vector3.new(area.x, 60, area.z)
	return mk
end

-- Nieuw eiland: de ingang (Entrance) van dat eiland, net als GuideZone.
local function gateTarget(zoneId: string?): BasePart?
	local zone = zoneId and workspace:FindFirstChild(zoneId)
	return zone and zone:FindFirstChild("Entrance", true) :: BasePart?
end

local function pointAt(target: BasePart?)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not target or not hrp then
		layPath(Vector3.zero, nil)
		marker.Enabled = false
		return
	end
	layPath(hrp.Position, target.Position)
	marker.Adornee = target
	marker.Enabled = true
end

-- Springende pijl naast een UI-knop (of verborgen met nil).
local function pointAtUi(guiObject: GuiObject?)
	if not guiObject then
		uiArrow.Visible = false
		return
	end
	local p = guiObject.AbsolutePosition + guiObject.AbsoluteSize / 2
	local half = guiObject.AbsoluteSize.X / 2 + 50
	-- knop rechts in beeld: pijl links ervan (wijst naar rechts); anders rechts ervan (wijst naar links)
	local right = p.X > gui.AbsoluteSize.X / 2
	uiArrow.Position = UDim2.fromOffset(if right then p.X - half else p.X + half, p.Y)
	uiArrow.Rotation = if right then 0 else 180
	uiArrow.Visible = true
end

function TutorialController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.Parent = player:WaitForChild("PlayerGui")

	makePath()

	-- springende pijl boven het doel
	marker = Instance.new("BillboardGui")
	marker.Size = UDim2.fromOffset(100, 100)
	marker.StudsOffset = Vector3.new(0, 5, 0)
	marker.AlwaysOnTop = true
	marker.Enabled = false
	marker.ResetOnSpawn = false
	marker.Parent = gui.Parent -- een BillboardGui in een ScreenGui wordt niet getekend
	local arrow = Instance.new("ImageLabel")
	arrow.BackgroundTransparency = 1
	arrow.Size = UDim2.fromScale(1, 1)
	arrow.Image = ARROW_IMG
	arrow.Rotation = 90
	arrow.ImageColor3 = YELLOW
	arrow.Parent = marker
	TweenService:Create(arrow, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Position = UDim2.fromOffset(0, -20),
	}):Play()

	-- pijl voor UI-knoppen (wijst naar links, naar de knop)
	uiArrow = Instance.new("ImageLabel")
	uiArrow.AnchorPoint = Vector2.new(0.5, 0.5)
	uiArrow.Size = UDim2.fromOffset(84, 84)
	uiArrow.BackgroundTransparency = 1
	uiArrow.Image = ARROW_IMG
	uiArrow.Rotation = 180
	uiArrow.ImageColor3 = YELLOW
	uiArrow.Visible = false
	uiArrow.Parent = gui
	local bounce = Instance.new("UIScale")
	bounce.Parent = uiArrow
	TweenService:Create(bounce, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Scale = 1.2,
	}):Play()

	local candyStart = 0
	local function setStep(n: number?)
		player:SetAttribute("TutorialStep", n)
		if not n then
			player:SetAttribute("TutorialText", nil)
		end
	end
	-- korte opdracht in de doel-tracker van de HUD (GoalController): 2-3 woorden, icoon, teller
	local function say(text: string, icon: string, have: number?, need: number?)
		player:SetAttribute("TutorialText", text)
		player:SetAttribute("TutorialIcon", icon)
		player:SetAttribute("TutorialHave", have or 0)
		player:SetAttribute("TutorialNeed", need or 1)
	end
	local function bonkButton(): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild("BtnBonk", true) :: GuiObject?
	end
	player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
		if player:GetAttribute("TutorialStep") == 1 then
			candyStart = (player:GetAttribute("Candy") :: number?) or 0
		end
	end)

	-- Start: alleen voor nieuwe spelers (nog geen monster)
	local decided = false
	Net.get("StateSync").OnClientEvent:Connect(function(s: any)
		if decided then
			return
		end
		decided = true
		if next(s.owned or {}) == nil then
			setStep(1)
		end
	end)
	-- 1 snoep -> 2 bonken -> 3 krachtbol pakken (kracht stelen) -> 4 brouwen (monster worden)
	-- -> 5 een wezen temmen (huisdier) -> 6 de Shop -> Starter Pack
	local stepStart = os.clock()
	player:GetAttributeChangedSignal("TutorialStep"):Connect(function()
		stepStart = os.clock()
	end)
	Net.get("CreatureDefeated").OnClientEvent:Connect(function(_pos, _kind, _color, attacker: Player)
		if attacker == player and player:GetAttribute("TutorialStep") == 2 then
			setStep(3)
		end
	end)
	Net.get("PowerBoost").OnClientEvent:Connect(function()
		if player:GetAttribute("TutorialStep") == 3 then
			setStep(4)
		end
	end)
	Net.get("BrewResult").OnClientEvent:Connect(function(name: string?)
		if name and player:GetAttribute("TutorialStep") == 4 then
			setStep(5)
		end
	end)
	Net.get("Tamed").OnClientEvent:Connect(function()
		if player:GetAttribute("TutorialStep") == 5 then
			setStep(6)
		end
	end)

	local function homeTile(): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild("BtnHome", true) :: GuiObject?
	end
	local function shopTile(): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild("BtnShop", true) :: GuiObject?
	end

	-- lichtgolf door de grondpijlen
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for i, p in path do
			local d = p:FindFirstChildOfClass("Decal")
			if d then
				d.Transparency = 0.05 + 0.55 * (0.5 + 0.5 * math.sin(t * 7 - i * 0.9))
			end
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		local step = player:GetAttribute("TutorialStep") :: number?
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- na "GO NOW" bij een nieuwe zone: pijlen naar de ingang van die zone tot je er bent
		local guide = player:GetAttribute("GuideZone") :: string?
		if not step and guide and hrp then
			local zone = workspace:FindFirstChild(guide)
			local target = zone
				and (
					zone:FindFirstChild("Entrance", true)
					or (zone:IsA("Model") and zone.PrimaryPart)
					or nil
				) :: BasePart?
			if not target or (target.Position - hrp.Position).Magnitude < 25 then
				player:SetAttribute("GuideZone", nil)
				pointAt(nil)
			else
				pointAt(target)
			end
			return
		end
		if not step and hrp then
			-- getikt op het doel in de HUD: 20 seconden pijlen naar waar je het haalt
			local hint = player:GetAttribute("GoalHint") :: string?
			local untilT = (player:GetAttribute("GoalHintUntil") :: number?) or 0
			if hint and os.clock() < untilT then
				pointAtUi(nil)
				if hint == "candy" then
					pointAt(nearestTagged("Candy", hrp.Position))
				elseif hint == "creature" then
					pointAt(nearestTagged("Creature", hrp.Position, function(m)
						local def = Config.Creatures[m.Name]
						return def ~= nil and not def.boss
					end))
				elseif hint == "cauldron" then
					pointAt(cauldron())
				elseif hint == "shop" then
					pointAt(nil)
					pointAtUi(shopTile())
				elseif hint == "boss" then
					pointAt(bossTarget(player:GetAttribute("GoalHintId") :: string?))
				elseif hint == "gate" then
					pointAt(gateTarget(player:GetAttribute("GoalHintId") :: string?))
				end
				return
			elseif hint then
				player:SetAttribute("GoalHint", nil)
			end
		end
		if not step or not hrp then
			pointAt(nil)
			pointAtUi(nil)
			return
		end
		local candy = (player:GetAttribute("Candy") :: number?) or 0
		pointAtUi(nil)
		if step == 1 then
			if candy - candyStart >= CANDY_GOAL then
				setStep(2)
				return
			end
			say("GRAB CANDY!", Config.Icons.candy, math.max(candy - candyStart, 0), CANDY_GOAL)
			pointAt(nearestTagged("Candy", hrp.Position))
		elseif step == 2 then
			say("BONK A CREATURE!", Config.SwordModels.icon.WoodenSword)
			local target = nearestTagged("Creature", hrp.Position, function(m)
				local def = Config.Creatures[m.Name]
				return def ~= nil and not def.boss and not m:GetAttribute("Dizzy")
			end)
			pointAt(target)
			-- dichtbij: wijs ook naar de BONK-knop (telefoon/tablet)
			if target and (target.Position - hrp.Position).Magnitude < 14 then
				local UIS = game:GetService("UserInputService")
				if UIS.TouchEnabled then
					pointAtUi(bonkButton())
				end
			end
		elseif step == 3 then
			-- krachtbol: zo steel je de kracht van het wezen. Geen bol meer in de buurt = verder.
			say("GRAB THE ORB: STEAL A POWER!", Config.Icons.potion)
			local orb = nearestTagged("PowerOrb", hrp.Position)
			if not orb or (orb.Position - hrp.Position).Magnitude > 80 or os.clock() - stepStart > 25 then
				setStep(4)
				return
			end
			pointAt(orb)
		elseif step == 4 then
			local price = Config.Zones[1].potionPrice
			if candy >= price then
				say("BREW: BECOME A MONSTER!", Config.Icons.potion)
			else
				say("GET CANDY FOR A POTION", Config.Icons.candy, candy, price)
			end
			pointAt(if candy >= price then cauldron() else nearestTagged("Candy", hrp.Position))
		elseif step == 5 then
			-- temmen: een Jelly of Pumpkin Pup bonken, dan "Tame" drukken terwijl hij duizelig is
			say("BONK + TAME A PET!", Config.Icons.pets)
			local dizzy = nearestTagged("Creature", hrp.Position, function(m)
				return m:GetAttribute("Dizzy") == true
			end)
			local target = dizzy
				or nearestTagged("Creature", hrp.Position, function(m)
					local def = Config.Creatures[m.Name]
					return def ~= nil and def.tameable == true
				end)
			pointAt(target)
			if os.clock() - stepStart > 120 then
				setStep(6) -- niet blijven hangen als het niet lukt
			end
		elseif step == 6 then
			say("OPEN THE SHOP!", Config.Icons.shop)
			pointAt(nil)
			local shop = player.PlayerGui:FindFirstChild("FolkShop") :: ScreenGui?
			if shop and shop.Enabled then
				setStep(7)
				Net.get("TutorialDone"):FireServer() -- de server geeft (één keer) het Starter Pack
			else
				pointAtUi(shopTile())
			end
		elseif step == 7 then
			-- je huis: pijl naar de Home-knop; klaar als het huis-scherm open is of je er bent
			say("HOME", Config.Icons.home)
			pointAt(nil)
			local shop = player.PlayerGui:FindFirstChild("FolkShop") :: ScreenGui?
			local homeGui = player.PlayerGui:FindFirstChild("FolkHome") :: ScreenGui?
			if (homeGui and homeGui.Enabled) or player:GetAttribute("AtHome") or os.clock() - stepStart > 60 then
				setStep(nil)
			elseif not (shop and shop.Enabled) then
				pointAtUi(homeTile()) -- eerst de Shop dicht, dan wijzen
			end
		end
	end)
end

return TutorialController
