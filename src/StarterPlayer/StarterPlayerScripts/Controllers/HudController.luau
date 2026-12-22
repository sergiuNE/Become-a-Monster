--!strict
-- HUD volgens assets/ui/mockups/v2/hud.webp:
--   links : glanzende capsules met icoon dat uit de knop steekt (Quests, Daily, Gifts, Home, Islands)
--   rechts: Shop, Monsters, Spin; rechtsboven Invite, Codes, Top naast het oranje tandwiel
--   boven : roze "NEXT ZONE"-balk + donkere snoepteller met groot snoepje en groene +
--   linksonder: monsterkaart (portret in rarity-kader, naam, rarity, kracht)
--   rechtsonder: grote BONK-knop (zwaard pakken + slaan; vooral voor telefoon)
-- Iconen zweven zachtjes, "!" wiebelt, "+N" snoep zweeft omhoog.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local HudController = {}
local new, label, sticker = UiBits.new, UiBits.label, UiBits.sticker
local PAL = UiBits.PAL
local hex = Color3.fromHex

local RARITY = {
	Common = PAL.mint,
	Uncommon = PAL.lime,
	Rare = PAL.sky,
	Epic = PAL.violet,
	Legendary = PAL.sun,
	Mythic = PAL.red2,
}

local floaters: { any } = {}

local function fmt(n: number): string
	return Format.short(n)
end

local function pretty(id: string): string
	return (string.gsub(id, "(%l)(%u)", "%1 %2"))
end

local function openScreen(name: string)
	local ui = require(script.Parent.UiController) :: any
	if ui.toggle then
		ui.toggle(name)
	end
end

local function invite()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		pcall(SocialService.PromptGameInvite, SocialService, player)
	end
end

local function float(b: Instance)
	local ic = b:FindFirstChild("Icon")
	if ic then
		table.insert(floaters, { ic, (ic :: any).Position, #floaters })
	end
end

local function badge(b: TextButton, key: string)
	local d = new("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(36, 36),
		BackgroundColor3 = hex("FF1F2A"),
		ZIndex = 12,
		Visible = false,
	}, b)
	UiBits.corner(d, 18)
	new("UIStroke", { Thickness = 3, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d)
	label(d, "!", 26, UDim2.fromScale(0.5, 0.5), 13)
	local function upd()
		d.Visible = player:GetAttribute(key) == true
	end
	player:GetAttributeChangedSignal(key):Connect(upd)
	upd()
	table.insert(floaters, { d, nil, #floaters, true })
end

-- Zwaard pakken en zwaaien (zelfde pad als klikken met de tool).
local function bonk()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then
		return
	end
	local tool = char:FindFirstChild("Sword") :: Tool?
	if not tool then
		local bp = player:FindFirstChild("Backpack")
		tool = bp and bp:FindFirstChild("Sword") :: Tool?
		if tool then
			hum:EquipTool(tool)
			task.wait(0.05)
		end
	end
	if tool then
		tool:Activate()
	end
end

HudController.bonk = bonk -- ook voor de tutorial (vanzelf zwaaien)

-- Menu open = achtergrond wazig (BlurEffect op de camera, alleen lokaal). Alle vensters heten Folk*.
local function watchBlur()
	local blur = Instance.new("BlurEffect")
	blur.Name = "MenuBlur"
	blur.Size = 0
	blur.Parent = workspace.CurrentCamera
	local open = false
	while true do
		local any = false
		local pg = player:FindFirstChild("PlayerGui")
		if pg then
			for _, g in pg:GetChildren() do
				if g:IsA("ScreenGui") and g.Enabled and string.sub(g.Name, 1, 4) == "Folk" then
					any = true
					break
				end
			end
		end
		if any ~= open then
			open = any
			if blur.Parent ~= workspace.CurrentCamera then
				blur.Parent = workspace.CurrentCamera
			end
			TweenService:Create(blur, TweenInfo.new(0.25), { Size = if any then 10 else 0 }):Play()
		end
		task.wait(0.15)
	end
end

function HudController.init()
	task.spawn(watchBlur)
	local gui = new("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	-- ontworpen op 1000 hoog; nooit kleiner dan 0.45: een knop van 104 blijft dan 47 px (min. 44 om te tikken).
	-- Lager dan 0.55 is nodig voor kleine telefoons (360 hoog), anders botsen BONK en de rechterkolom.
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local relayout: ((number) -> ())? = nil
	local fit = new("UIScale", { Name = "Fit" }, root)
	local function refit()
		local v = gui.AbsoluteSize
		if v.Y < 10 then
			return
		end
		-- console (tv): 5% marge rondom, want tv's snijden de rand van het beeld af (overscan)
		local m = if game:GetService("GuiService"):IsTenFootInterface() then 0.05 else 0
		local w, h = v.X * (1 - 2 * m), v.Y * (1 - 2 * m)
		-- ook op de breedte letten: op een tablet (4:3) liep de rij rechtsboven anders over de snoepteller
		local s = math.clamp(math.min(h / 1000, w / 1800), 0.45, 1)
		fit.Scale = s
		root.Position = UDim2.fromOffset(v.X * m, v.Y * m)
		root.Size = UDim2.fromOffset(w / s, h / s)
		if relayout then
			relayout(h / s)
		end
	end
	refit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

	-- ---------- links ----------
	local menu = {
		{ "Quests", Config.Icons.quests, PAL.tangerine, "FolkQuests", "QuestReady" },
		{ "Daily", Config.Icons.daily, PAL.sky, "FolkDaily", "DailyReady" },
		{ "Gifts", Config.Icons.playtime, PAL.mint, "FolkGifts", "GiftReady" },
		{ "Home", Config.Icons.home, PAL.lime, "Home", nil },
		{ "Islands", Config.Icons.islands, PAL.sky, "FolkIslands", nil },
	}
	-- rechts in het midden: de drie belangrijkste schermen
	local mainMenu = {
		{ "Shop", Config.Icons.shop, PAL.red2, "FolkShop", nil },
		{ "Monsters", Config.Icons.book, PAL.violet, "FolkIndex", nil },
		{ "Spin", Config.Icons.spin, PAL.sun, "FolkSpin", "SpinReady" },
		{
			-- Robux-winkel apart: "Shop" is de snoepwinkel (zwaarden, drankjes)
			"R$",
			Config.Icons.superSpin,
			PAL.mint,
			function()
				player:SetAttribute("ShopPage", "Passes")
				openScreen("FolkShop")
			end,
			nil,
		},
	}
	local leftBtns: { TextButton } = {}
	local mainBtns: { TextButton } = {}
	local function menuButton(m, pos: UDim2): TextButton
		local b = UiBits.gloss(root, "Btn" .. m[1], pos, 270, 74, m[3], nil, m[1], 36, m[2], 96, true)
		b.Activated:Connect(function()
			if type(m[4]) == "function" then
				m[4]()
			elseif m[4] == "Home" then
				-- bij je huis: terug naar de stad; anders naar je huis (of het koopscherm)
				Net.get("HomeRequest"):FireServer(if player:GetAttribute("AtHome") then "back" else "go")
			else
				openScreen(m[4])
			end
		end)
		if m[4] == "Home" then
			local lbl = b:FindFirstChild("Label", true) :: TextLabel?
			-- nog geen huis: de prijs staat op de knop (vriend-feedback: "wat kost een huis?")
			local function homeLabel()
				if not lbl then
					return
				end
				if player:GetAttribute("AtHome") then
					lbl.Text = "Town"
				elseif player:GetAttribute("HasHome") == false then
					lbl.Text = "Home " .. Format.short(Config.Home.price)
				else
					lbl.Text = "Home"
				end
			end
			player:GetAttributeChangedSignal("AtHome"):Connect(homeLabel)
			player:GetAttributeChangedSignal("HasHome"):Connect(homeLabel)
			homeLabel()
		end
		if m[1] == "Gifts" then
			-- toont de tijd tot het volgende playtime-cadeau (RewardsController zet GiftTimer)
			local lbl = b:FindFirstChild("Label", true) :: TextLabel?
			player:GetAttributeChangedSignal("GiftTimer"):Connect(function()
				if lbl then
					lbl.Text = (player:GetAttribute("GiftTimer") :: string?) or "Gifts"
				end
			end)
		end
		float(b)
		if m[5] then
			badge(b, m[5])
		end
		return b
	end
	for i, m in menu do
		leftBtns[i] = menuButton(m, UDim2.fromOffset(160, 175 + (i - 1) * 88))
	end
	for i, m in mainMenu do
		mainBtns[i] = menuButton(m, UDim2.new(1, -160, 0, 230 + (i - 1) * 88))
	end

	-- ---------- rechts ----------
	local gear = UiBits.gloss(
		root,
		"BtnSettings",
		UDim2.new(1, -70, 0, 34),
		92,
		92,
		PAL.tangerine,
		46,
		nil,
		nil,
		Config.Icons.settings,
		70,
		false
	)
	gear.Activated:Connect(function()
		openScreen("FolkSettings")
	end)
	local right = {
		{ "Invite", Config.Icons.invite, PAL.sky, invite },
		{
			"Codes",
			Config.Icons.codes,
			PAL.violet,
			function()
				openScreen("FolkCodes")
			end,
		},
		{
			"Top",
			Config.Icons.trophy,
			PAL.sun,
			function()
				openScreen("FolkTop")
			end,
		},
	}
	local rightBtns: { TextButton } = {}
	for i, m in right do
		local b = UiBits.gloss(
			root,
			"Btn" .. m[1],
			UDim2.new(1, -186 - (#right - i) * 116, 0, 34),
			230,
			70,
			m[3],
			nil,
			m[1],
			32,
			m[2],
			86,
			true
		)
		b.Activated:Connect(m[4])
		rightBtns[i] = b
		float(b)
	end

	-- ---------- boven: zonebalk + snoep ----------
	local top = new("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(520, 150),
	}, root)
	local zone = UiBits.dark(top, "NextZone", UDim2.fromOffset(20, 0), UDim2.fromOffset(480, 42), 3, 0.2)
	UiBits.corner(zone, 21)
	local fill = new("Frame", {
		Name = "Fill",
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(0, 40, 1, -8),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 3,
	}, zone)
	UiBits.corner(fill, 17)
	new("UIGradient", { Color = ColorSequence.new(hex("FF4FB8"), hex("B04BFF")) }, fill)
	local zoneText = label(zone, "NEXT ZONE", 20, UDim2.fromScale(0.5, 0.5), 5)
	zone.ZIndex = 12 -- boven het grote snoepje van de teller, anders valt de tekst erachter
	UiBits.fit(zoneText, function()
		return 456
	end)

	local pill = UiBits.dark(top, "CandyPill", UDim2.fromOffset(110, 54), UDim2.fromOffset(330, 84), 3, 0.25)
	UiBits.corner(pill, 22)
	local pillScale = new("UIScale", {}, pill)
	local candyIcon = sticker(pill, Config.Icons.candy, 150, UDim2.fromOffset(0, 40), 6)
	table.insert(floaters, { candyIcon, candyIcon.Position, 99 })
	local count = label(pill, "0", 58, UDim2.fromOffset(170, 40), 6)
	local plus = UiBits.gloss(pill, "BtnPlus", UDim2.new(1, -44, 0.5, -2), 70, 66, PAL.mint, 16, "+", 54)
	plus.Activated:Connect(function()
		openScreen("FolkShop")
	end)

	-- level-badge links naast het snoepje (eerder lag hij erover)
	local lvBadge =
		UiBits.gloss(top, "LevelBadge", UDim2.fromOffset(-20, 96), 92, 84, UiBits.PAL.purple, 24, "Lv 1", 38)
	local lvText = lvBadge:FindFirstChildWhichIsA("TextLabel", true)
	local function refreshLevel()
		local lv = (player:GetAttribute("Level") :: number?) or 1
		if lvText then
			lvText.Text = "Lv " .. lv
		end
	end
	refreshLevel()
	player:GetAttributeChangedSignal("Level"):Connect(refreshLevel)

	-- ---------- linksonder: monsterkaart ----------
	local card = UiBits.dark(root, "MonsterCard", UDim2.new(0, 22, 1, -170), UDim2.fromOffset(430, 150), 3, 0.2)
	local frame = new("Frame", {
		Name = "PortraitFrame",
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(126, 126),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ZIndex = 4,
	}, card)
	UiBits.corner(frame, 18)
	new("UIStroke", { Thickness = 4, Color = hex("120C1E"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
	local frameGrad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(PAL.sky[1], PAL.sky[2]) }, frame)
	local portrait = new("ImageLabel", {
		Name = "Portrait",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -10, 1, -10),
		Position = UDim2.fromOffset(5, 5),
		ZIndex = 5,
	}, frame)
	local cardName = label(card, "", 34, UDim2.fromOffset(160, 38), 6, hex("FFD23A"))
	cardName.AnchorPoint = Vector2.new(0, 0.5)
	local rarityPill = new("Frame", {
		Position = UDim2.fromOffset(160, 62),
		Size = UDim2.fromOffset(140, 28),
		BackgroundColor3 = PAL.mint[2],
		ZIndex = 5,
	}, card)
	UiBits.corner(rarityPill, 8)
	local rarityText = label(rarityPill, "", 18, UDim2.fromScale(0.5, 0.5), 6)
	local cardPower = label(card, "", 24, UDim2.fromOffset(160, 116), 6)
	cardPower.AnchorPoint = Vector2.new(0, 0.5)
	local cardScale = new("UIScale", {}, card)

	-- ---------- rechtsonder: BONK ----------
	local bonkHolder = new("Frame", {
		Name = "Bonk",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -30, 1, -30),
		Size = UDim2.fromOffset(250, 190),
	}, root)
	-- UI v3: ronde knop met het gloeiende Gemini-zwaard, tekst eronder (geen snoepwikkel meer)
	local bonkBtn = UiBits.gloss(
		bonkHolder,
		"BtnBonk",
		UDim2.fromScale(0.5, 0.5),
		176,
		176,
		PAL.red2,
		88,
		"BONK!",
		40,
		Config.Icons.boosts.DoublePower,
		118,
		false
	)
	bonkBtn.Activated:Connect(bonk)
	-- op pc (muis/toetsen) is de knop overbodig: daar sla je met een klik. Alleen op touch en console tonen.
	do
		local input = game:GetService("UserInputService")
		local function showBonk()
			bonkHolder.Visible = input.TouchEnabled or (input.GamepadEnabled and not input.KeyboardEnabled)
		end
		input.LastInputTypeChanged:Connect(showBonk)
		input:GetPropertyChangedSignal("TouchEnabled"):Connect(showBonk)
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(showBonk)
		showBonk()
	end
	-- console/controller: R2 = BONK (zwaard pakken + slaan), ook zonder eerst de werkbalk
	game:GetService("ContextActionService"):BindAction("Bonk", function(_, state)
		if state == Enum.UserInputState.Begin then
			task.spawn(bonk)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.ButtonR2)
	-- zwaard gecentreerd boven, BONK! onderaan
	for _, c in bonkBtn:GetChildren() do
		if c:IsA("Frame") and c.Name == "Icon" then
			c.Position = UDim2.fromScale(0.5, 0.4)
		end
	end
	local lbl = bonkBtn:FindFirstChild("Label", true) :: TextLabel?
	if lbl then
		lbl.Position = UDim2.new(0.5, 0, 1, -32)
	end

	-- ---------- telefoon: compacte layout als het scherm laag is ----------
	-- Gewone layout heeft ~760 eenheden hoogte nodig. Daaronder: icoonknoppen in 2 kolommen links,
	-- een kolom icoonknoppen rechts, en BONK links van de springknop van Roblox (touch).
	local UIS = game:GetService("UserInputService")
	local saved: { [Instance]: any } = {}
	local function remember(b: TextButton)
		if saved[b] then
			return
		end
		local lbl = b:FindFirstChild("Label") :: TextLabel?
		local icon = b:FindFirstChild("Icon") :: Frame?
		local face = b:FindFirstChild("Face") :: Frame?
		local sizes = {}
		if icon then
			for _, c in icon:GetChildren() do
				sizes[c] = (c :: ImageLabel).Size
			end
		end
		saved[b] = {
			pos = b.Position,
			size = b.Size,
			lblPos = lbl and lbl.Position,
			lblSize = lbl and lbl.TextSize,
			iconPos = icon and icon.Position,
			sizes = sizes,
			corner = face and face:FindFirstChildOfClass("UICorner") and (
				face:FindFirstChildOfClass("UICorner") :: UICorner
			).CornerRadius,
		}
	end
	local function square(b: TextButton, pos: UDim2, compact: boolean)
		remember(b)
		local sv = saved[b]
		local lbl = b:FindFirstChild("Label") :: TextLabel?
		local icon = b:FindFirstChild("Icon") :: Frame?
		if compact then
			b.Position = pos
			b.Size = UDim2.fromOffset(104, 104)
			if lbl then
				lbl.Position = UDim2.fromOffset(52, 84)
				lbl.TextSize = 22
			end
			if icon then
				icon.Position = UDim2.fromOffset(52, 42)
				for c in sv.sizes do
					(c :: ImageLabel).Size = UDim2.fromOffset(76, 76)
				end
			end
		else
			b.Position = sv.pos
			b.Size = sv.size
			if lbl then
				lbl.Position = sv.lblPos
				lbl.TextSize = sv.lblSize
			end
			if icon then
				icon.Position = sv.iconPos
				for c, sz in sv.sizes do
					(c :: ImageLabel).Size = sz
				end
			end
		end
		-- zweef-basis mee verplaatsen
		for _, f in floaters do
			if icon and f[1] == icon then
				f[2] = icon.Position
			end
		end
	end
	local bonkBase = bonkHolder.Position
	local bonkScale = new("UIScale", {}, bonkHolder)
	relayout = function(h: number)
		local compact = h < 760
		-- compact: links Quests/Daily/Gifts op een rij, rechts Shop/Monsters/Spin onder elkaar,
		-- zodat de hoek rechtsonder vrij is voor BONK en de springknop
		-- links een blok van 2 breed, zodat niets in het midden (snoepteller, doel) komt
		for i, b in leftBtns do
			local col, row = (i - 1) % 2, (i - 1) // 2
			square(b, UDim2.fromOffset(70 + col * 116, 126 + row * 112), compact)
		end
		-- rechts: Shop, Monsters, Spin en R$ (telefoon: blok van 2 x 2, boven BONK en de springknop)
		for i, b in mainBtns do
			local col, row = (i - 1) % 2, (i - 1) // 2
			square(b, UDim2.new(1, -186 + col * 116, 0, 172 + row * 112), compact)
		end
		-- rechtsboven op één rij: Invite, Codes, Top en het tandwiel (elk scherm)
		for i, b in rightBtns do
			square(b, UDim2.new(1, -186 - (#right - i) * 116, 0, if compact then 48 else 34), true)
		end
		gear.Position = UDim2.new(1, -70, 0, if compact then 48 else 34)
		-- het zwaard zit altijd in je hand en BONK zwaait: de Roblox-werkbalk is overal overbodig
		pcall(function()
			game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		bonkScale.Scale = if compact then 0.8 else 1
		-- touch: BONK links naast de echte springknop van Roblox (gemeten), nooit eroverheen
		local pg = player:FindFirstChild("PlayerGui")
		local jump = UIS.TouchEnabled and pg and pg:FindFirstChild("JumpButton", true) :: GuiObject?
		if jump and jump.AbsoluteSize.X > 0 and fit.Scale > 0 then
			local rightGap = (root.AbsolutePosition.X + root.AbsoluteSize.X - jump.AbsolutePosition.X) / fit.Scale
			-- midden van BONK op dezelfde hoogte als het midden van de springknop
			local centerGap = (
				root.AbsolutePosition.Y
				+ root.AbsoluteSize.Y
				- (jump.AbsolutePosition.Y + jump.AbsoluteSize.Y / 2)
			) / fit.Scale
			local half = bonkHolder.Size.Y.Offset / 2 * bonkScale.Scale
			bonkHolder.Position = UDim2.new(1, -(rightGap + 6), 1, -math.max(centerGap - half, 0))
		else
			bonkHolder.Position = bonkBase
		end
	end
	-- de springknop komt pas na het spawnen
	task.spawn(function()
		local pg = player:WaitForChild("PlayerGui")
		local jump = pg:FindFirstChild("JumpButton", true)
		local tries = 0
		while not jump and tries < 30 do
			tries += 1
			task.wait(1)
			jump = pg:FindFirstChild("JumpButton", true)
		end
		if jump then
			task.wait(0.2)
			refit()
			jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(refit)
		end
	end)
	refit()

	-- ---------- zweven en wiebelen ----------
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, f in floaters do
			local o, base, i, wiggle = f[1], f[2], f[3], f[4]
			if wiggle then
				o.Rotation = math.sin(t * 9 + i) * 12
			elseif base and o.Parent then
				o.Position = base + UDim2.fromOffset(0, math.sin(t * 2.2 + i * 0.9) * 4)
				o.Rotation = math.sin(t * 1.6 + i * 1.3) * 5
			end
		end
	end)

	-- ---------- gedrag ----------
	local shown = 0
	local function refreshCandy()
		local target = (player:GetAttribute("Candy") :: number?) or 0
		local from = shown
		shown = target
		if target > from and from > 0 then
			pillScale.Scale = 1.1
			TweenService:Create(pillScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			local gain = label(top, "+" .. fmt(target - from), 32, UDim2.fromOffset(470, 96), 8, hex("FFE14A"))
			TweenService:Create(gain, TweenInfo.new(0.9, Enum.EasingStyle.Quad), {
				Position = UDim2.fromOffset(490, 40),
				TextTransparency = 1,
			}):Play()
			TweenService
				:Create(gain:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.9), { Transparency = 1 })
				:Play()
			task.delay(0.95, function()
				gain:Destroy()
			end)
		end
		count.Text = fmt(target)
		-- volgende eiland dat je nog niet hebt
		local nextZone = nil
		local gateBoss: string? = nil -- baas van het vorige eiland, als die nog niet verslagen is
		for i, z in Config.Zones do
			if not player:GetAttribute("Zone_" .. z.id) and z.id ~= "PumpkinTown" then
				nextZone = z
				local prev = Config.Zones[i - 1]
				if prev and prev.boss and not player:GetAttribute("Boss_" .. prev.boss) then
					gateBoss = prev.boss
				end
				break
			end
		end
		if nextZone then
			local cur = math.min(target, nextZone.unlockPrice)
			local name = string.upper(pretty(nextZone.id))
			if not nextZone.mapReady then
				zoneText.Text = "MORE ISLANDS COMING SOON!"
			elseif gateBoss then
				zoneText.Text = ("DEFEAT THE %s TO OPEN %s!"):format(string.upper(pretty(gateBoss)), name)
			elseif target >= nextZone.unlockPrice then
				zoneText.Text = ("UNLOCK %s AT THE GATE!"):format(name)
				-- eerste keer genoeg snoep: pijlen naar de poort
				if not player:GetAttribute("GuideShown_" .. nextZone.id) then
					player:SetAttribute("GuideShown_" .. nextZone.id, true)
					player:SetAttribute("GuideZone", nextZone.id)
				end
			else
				zoneText.Text = ("NEXT ISLAND: %s  %s/%s"):format(name, fmt(cur), fmt(nextZone.unlockPrice))
			end
			local frac = math.clamp(target / nextZone.unlockPrice, 0, 1)
			TweenService:Create(fill, TweenInfo.new(0.3), { Size = UDim2.new(math.max(frac, 0.06), -8 * frac, 1, -8) })
				:Play()
		else
			-- alles vrij: volle balk
			zoneText.Text = "ALL ISLANDS UNLOCKED!"
			TweenService:Create(fill, TweenInfo.new(0.3), { Size = UDim2.new(1, -8, 1, -8) }):Play()
		end
	end
	player:GetAttributeChangedSignal("Candy"):Connect(refreshCandy)
	player.AttributeChanged:Connect(function(a)
		if string.sub(a, 1, 5) == "Zone_" or string.sub(a, 1, 5) == "Boss_" then
			refreshCandy()
		end
	end)
	refreshCandy()

	local function refreshCard()
		local m = player:GetAttribute("Monster") :: string?
		local def = m and Config.Monsters[m]
		card.Visible = def ~= nil
		if not def or not m then
			return
		end
		local pal = RARITY[def.rarity] or PAL.sky
		frameGrad.Color = ColorSequence.new(pal[1], pal[2])
		rarityPill.BackgroundColor3 = pal[2]
		portrait.Image = Config.Icons.portraits[m] or Config.Icons.book
		cardName.Text = string.upper(pretty(m))
		rarityText.Text = string.upper(def.rarity)
		cardPower.Text = "POWER: " .. string.upper(def.power)
		cardScale.Scale = 0.85
		TweenService:Create(cardScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	player:GetAttributeChangedSignal("Monster"):Connect(refreshCard)
	refreshCard()
end

return HudController
