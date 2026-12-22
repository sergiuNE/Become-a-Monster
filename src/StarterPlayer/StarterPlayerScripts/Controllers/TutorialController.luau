--!strict
-- Tutorial voor de eerste 5 minuten, zonder tekst: gele pijlen OP DE GROND van jou naar het doel
-- (een lichtgolf loopt erdoorheen), een springende pijl boven het doel, en voor UI-stappen een
-- springende pijl naast de knop.
--   1 snoep  ->  2 een wezen bonken  ->  3 krachtbol pakken (kracht stelen)  ->  4 brouwen (monster worden)
--   ->  5 temmen (huisdier)  ->  6 de Shop openen  ->  Starter Pack van de server  ->  7 Monsters-boek  ->  8 Spin
-- Na de tutorial, pas als het kan: zwaardwinkel (vanaf Config.Hints.swordCandy en het volgende zwaard betaalbaar),
-- Home (genoeg snoep voor een huis) en een nieuw eiland (GuideZone, gezet door de HUD).
-- Ook de doelbalk toont tijdens de tutorial geen woorden, alleen een icoon en een teller.
-- Start vanzelf als je nog geen monster hebt; opnieuw via Settings (attribuut TutorialStep).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local UiBits = require(game:GetService("ReplicatedStorage").Shared.UiBits)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)

local player = Players.LocalPlayer
local TutorialController = {}

local ARROW_IMG = "rbxassetid://133041450497410" -- pijl uit de Folk Stud-kit (wijst naar rechts)
local YELLOW = Color3.fromRGB(255, 230, 0)
-- minder en kleinere grondpijlen: met 14 grote pijlen voelde de kaart overvol (vriend-feedback)
local PATH_COUNT = 8
local PATH_STEP = 8 -- studs tussen pijlen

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
		p.Size = Vector3.new(3.5, 0.1, 3.5)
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

-- is er een venster open (Folk*)? Dan geen pijlen in de wereld: die liepen over het menu heen.
local function menuOpen(): boolean
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return false
	end
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and string.sub(g.Name, 1, 4) == "Folk" then
			return true
		end
	end
	return false
end

local function pointAt(target: BasePart?)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if menuOpen() then
		target = nil
	end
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

	local tip: string? = nil -- "sword" of "home" na de tutorial
	local tipUntil = 0
	local tipSword: any = nil
	local shown: { [string]: boolean } = {}
	local function nextCandySword(): any
		local cur = (player:GetAttribute("SwordId") :: string?) or Config.Swords[1].id
		local found = false
		for _, sw in Config.Swords do
			if found and sw.price then
				return sw
			end
			if sw.id == cur then
				found = true
			end
		end
		return nil
	end
	local function shopStall(): BasePart?
		local map = workspace:FindFirstChild("PumpkinTown")
		local props = map and map:FindFirstChild("Props")
		return props and props:FindFirstChild("ShopStall") :: BasePart?
	end
	local function setStep(n: number?)
		player:SetAttribute("TutorialStep", n)
		if not n then
			player:SetAttribute("TutorialText", nil)
			player:SetAttribute("TutorialWhy", nil)
		end
	end
	-- korte opdracht in de doel-tracker van de HUD (GoalController): 2-3 woorden, icoon, teller
	local function say(text: string, icon: string, have: number?, need: number?, why: string?)
		player:SetAttribute("TutorialWhy", why)
		player:SetAttribute("TutorialText", text)
		player:SetAttribute("TutorialIcon", icon)
		player:SetAttribute("TutorialHave", have or 0)
		player:SetAttribute("TutorialNeed", need or 1)
	end
	local function bonkButton(): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild("BtnBonk", true) :: GuiObject?
	end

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
	-- grote knop voor het gratis eerste drankje
	local drinkGui = UiBits.new(
		"ScreenGui",
		{ Name = "FreePotion", ResetOnSpawn = false, DisplayOrder = 30 },
		player:WaitForChild("PlayerGui")
	)
	local drinkHolder = UiBits.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.6),
		Size = UDim2.fromOffset(440, 104),
	}, drinkGui)
	local drinkFit = UiBits.new("UIScale", {}, drinkHolder)
	local function fitDrink()
		drinkFit.Scale = math.clamp(drinkGui.AbsoluteSize.Y / 800, 0.6, 1)
	end
	drinkGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDrink)
	fitDrink()
	local drink = UiBits.gloss(
		drinkHolder,
		"Drink",
		UDim2.fromScale(0.5, 0.5),
		440,
		104,
		UiBits.PAL.mint,
		30,
		"DRINK POTION!",
		40,
		Config.Icons.potion,
		92
	)
	drink.Visible = false
	drink.Rotation = -2
	TweenService
		:Create(
			drink,
			TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Rotation = 2 }
		)
		:Play()
	local drunk = false
	local function drinkNow()
		if drunk then
			return
		end
		drunk = true
		drink.Visible = false
		Net.get("FreePotion"):FireServer()
		task.delay(6, function()
			drunk = false -- niets gekregen (trage server)? dan mag het opnieuw
		end)
	end
	drink.Activated:Connect(drinkNow)
	Net.get("BrewResult").OnClientEvent:Connect(function(name: string?)
		local step = player:GetAttribute("TutorialStep")
		if name and step == 1 then
			drink.Visible = false
			task.delay(Config.Brew.revealSeconds + 0.6, setStep, 2)
		elseif name and step == 4 then
			setStep(6) -- temmen komt later als doel: zo is de uitleg korter
		end
	end)
	Net.get("Tamed").OnClientEvent:Connect(function()
		if player:GetAttribute("TutorialStep") == 5 then
			setStep(6)
		end
	end)
	Net.get("ShopResult").OnClientEvent:Connect(function(ok: boolean)
		if ok and player:GetAttribute("TutorialStep") == 7 then
			setStep(nil) -- eerste zwaard gekocht: klaar, nu de baas (doelbalk met GO)
		end
	end)

	local function tile(name: string): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild(name, true) :: GuiObject?
	end
	local function homeTile(): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild("BtnHome", true) :: GuiObject?
	end
	local function shopTile(): GuiObject?
		local hud = player.PlayerGui:FindFirstChild("Hud")
		return hud and hud:FindFirstChild("BtnShop", true) :: GuiObject?
	end

	-- nieuwe speler vlak bij een wezen: het zwaard zwaait vanzelf (eerste doelen)
	task.spawn(function()
		while true do
			task.wait(0.4)
			local goal = (player:GetAttribute("GoalIndex") :: number?) or 99
			local step = player:GetAttribute("TutorialStep")
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp and goal <= 2 and (step == nil or step == 2) then
				local t = nearestTagged("Creature", hrp.Position, function(m)
					local def = Config.Creatures[m.Name]
					return def ~= nil and not def.boss and not m:GetAttribute("Dizzy")
				end)
				if t and (t.Position - hrp.Position).Magnitude < Config.Rookie.autoBonkReach then
					local flat = Vector3.new(t.Position.X, hrp.Position.Y, t.Position.Z)
					if (flat - hrp.Position).Magnitude > 0.5 then
						hrp.CFrame = CFrame.lookAt(hrp.Position, flat)
					end
					(require(script.Parent.HudController) :: any).bonk()
				end
			end
		end
	end)

	if RunService:IsStudio() then
		player:GetAttributeChangedSignal("RookieTest"):Connect(function()
			setStep(1)
		end)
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
			-- hint al gehaald (eiland open, baas verslagen) of doel doorgeschoven: weg ermee, anders wijzen de pijlen
			-- naar een poort die al open is (bv. na UNLOCK + GO NOW)
			local hid = player:GetAttribute("GoalHintId") :: string?
			local gi = player:GetAttribute("GoalIndex") :: number?
			local cur = gi and Config.Goals[gi]
			if
				hint
				and (
					(hint == "gate" and hid and player:GetAttribute("Zone_" .. hid) == true)
					or (hint == "boss" and hid and player:GetAttribute("Boss_" .. hid) == true)
					or (cur and (cur.hint ~= hint or cur.id ~= hid))
				)
			then
				player:SetAttribute("GoalHint", nil)
				hint = nil
			end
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
		if not step and hrp then
			-- hints na de tutorial: één tegelijk, één keer per sessie, nooit langer dan Config.Hints.seconds
			local candy = (player:GetAttribute("Candy") :: number?) or 0
			if not tip then
				local nextSword = nextCandySword()
				if
					nextSword
					and candy >= Config.Hints.swordCandy
					and candy >= (nextSword.price :: number)
					and not shown["sword_" .. nextSword.id]
				then
					shown["sword_" .. nextSword.id] = true
					tip, tipUntil, tipSword = "sword", os.clock() + Config.Hints.seconds, player:GetAttribute("SwordId")
				elseif candy >= Config.Home.price and player:GetAttribute("HasHome") == false and not shown.home then
					shown.home = true
					tip, tipUntil = "home", os.clock() + Config.Hints.seconds
				end
			end
			if tip and menuOpen() then
				-- tips wachten tot het menu dicht is (anders liep de pijl over het venster)
				pointAt(nil)
				pointAtUi(nil)
				return
			end
			if tip == "sword" then
				local stall = shopStall()
				local done = player:GetAttribute("SwordId") ~= tipSword
				if done or not stall or os.clock() > tipUntil or (stall.Position - hrp.Position).Magnitude < 14 then
					tip = nil
				else
					say(
						"UPGRADE YOUR SWORD!",
						Config.SwordModels.icon.WoodenSword,
						nil,
						nil,
						"Hit harder, beat bosses faster"
					)
					pointAtUi(nil)
					pointAt(stall)
					return
				end
			elseif tip == "home" then
				if player:GetAttribute("AtHome") or player:GetAttribute("HasHome") or os.clock() > tipUntil then
					tip = nil
				else
					say(
						"BUY YOUR HOME!",
						Config.Icons.home,
						nil,
						nil,
						Format.short(Config.Home.price) .. " candy: your own farm"
					)
					pointAt(nil)
					pointAtUi(homeTile())
					return
				end
			end
			if player:GetAttribute("TutorialText") then
				player:SetAttribute("TutorialText", nil)
				player:SetAttribute("TutorialWhy", nil)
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
			-- meteen een monster worden: gratis drankje, één tik. Na 12 seconden vanzelf.
			if player:GetAttribute("Monster") then
				setStep(2)
				return
			end
			say("DRINK YOUR POTION!", Config.Icons.potion, nil, nil, "Turn into a monster!")
			pointAt(nil)
			drink.Visible = not drunk
			if os.clock() - stepStart > 12 then
				drinkNow()
			end
		elseif step == 2 then
			local touch = game:GetService("UserInputService").TouchEnabled
			say(
				"BONK A CREATURE!",
				Config.SwordModels.icon.WoodenSword,
				nil,
				nil,
				if touch then "Walk into it or tap BONK" else "Walk into it or click"
			)
			local target = nearestTagged("Creature", hrp.Position, function(m)
				local def = Config.Creatures[m.Name]
				return def ~= nil and not def.boss and not m:GetAttribute("Dizzy")
			end)
			pointAt(target)
			-- dichtbij: wijs ook naar de BONK-knop (telefoon/tablet)
			if target and (target.Position - hrp.Position).Magnitude < 30 then
				local UIS = game:GetService("UserInputService")
				if UIS.TouchEnabled then
					pointAtUi(bonkButton())
				end
			end
		elseif step == 3 then
			-- krachtbol: zo steel je de kracht van het wezen. Geen bol meer in de buurt = verder.
			say("GRAB THE ORB!", Config.Icons.potion, nil, nil, "Steal its power for 30 seconds")
			local orb = nearestTagged("PowerOrb", hrp.Position)
			if not orb or (orb.Position - hrp.Position).Magnitude > 80 or os.clock() - stepStart > 12 then
				setStep(4)
				return
			end
			pointAt(orb)
		elseif step == 4 then
			local price = Config.Zones[1].potionPrice
			if candy >= price then
				say("BREW ANOTHER!", Config.Icons.potion, nil, nil, "Get a second monster")
			else
				say(
					"GET CANDY FOR A POTION",
					Config.Icons.candy,
					candy,
					price,
					"A potion costs " .. Format.short(price) .. " candy"
				)
			end
			pointAt(if candy >= price then cauldron() else nearestTagged("Candy", hrp.Position))
		elseif step == 5 then
			-- temmen: een Jelly of Pumpkin Pup bonken, dan "Tame" drukken terwijl hij duizelig is
			say("TAME A PET!", Config.Icons.pets, nil, nil, "Bonk a Jelly or Pup, then tap Tame")
			local dizzy = nearestTagged("Creature", hrp.Position, function(m)
				return m:GetAttribute("Dizzy") == true
			end)
			local target = dizzy
				or nearestTagged("Creature", hrp.Position, function(m)
					local def = Config.Creatures[m.Name]
					return def ~= nil and def.tameable == true
				end)
			pointAt(target)
			if os.clock() - stepStart > 45 then
				setStep(6) -- niet blijven hangen als het niet lukt
			end
		elseif step == 6 then
			say("OPEN THE SHOP!", Config.Icons.shop, nil, nil, "A free starter gift is waiting")
			pointAt(nil)
			local shop = player.PlayerGui:FindFirstChild("FolkShop") :: ScreenGui?
			if shop and shop.Enabled then
				setStep(7)
				Net.get("TutorialDone"):FireServer() -- de server geeft (één keer) het Starter Pack
			else
				pointAtUi(shopTile())
			end
		elseif step == 7 then
			-- eerste aankoop: het Starter Pack geeft snoep, nu mag je er iets moois van kopen (Candy Cane, 250)
			local nxt = nextCandySword()
			if not nxt or os.clock() - stepStart > 60 then
				setStep(nil)
				return
			end
			say(
				"BUY A SWORD!",
				Config.SwordModels.icon[nxt.id] or Config.Icons.shop,
				nil,
				nil,
				"Hit harder, win faster"
			)
			pointAt(nil)
			local shop = player.PlayerGui:FindFirstChild("FolkShop") :: ScreenGui?
			if shop and shop.Enabled then
				local card = shop:FindFirstChild(nxt.id, true)
				pointAtUi(card and card:FindFirstChild("Buy", true) :: GuiObject?)
			else
				pointAtUi(shopTile())
			end
		elseif step == 8 then
			-- het monsterboek: hier zie je al je monsters (en kies je er een)
			say("SEE YOUR MONSTERS", Config.Icons.book, nil, nil, "Pick which monster you are")
			pointAt(nil)
			local shop = player.PlayerGui:FindFirstChild("FolkShop") :: ScreenGui?
			local book = player.PlayerGui:FindFirstChild("FolkIndex") :: ScreenGui?
			if (book and book.Enabled) or os.clock() - stepStart > 45 then
				setStep(9)
			elseif not (shop and shop.Enabled) then
				pointAtUi(tile("BtnMonsters")) -- eerst de Shop dicht, dan wijzen
			end
		elseif step == 9 then
			-- gratis draaien aan het rad
			say("SPIN THE WHEEL!", Config.Icons.spin, nil, nil, "One free spin every day")
			pointAt(nil)
			local book = player.PlayerGui:FindFirstChild("FolkIndex") :: ScreenGui?
			local spin = player.PlayerGui:FindFirstChild("FolkSpin") :: ScreenGui?
			if (spin and spin.Enabled) or os.clock() - stepStart > 45 then
				setStep(nil)
			elseif not (book and book.Enabled) then
				pointAtUi(tile("BtnSpin"))
			end
		end
	end)
end

return TutorialController
