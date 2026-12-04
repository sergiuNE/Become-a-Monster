--!strict
-- HUD volgens assets/ui/mockups/v2/hud.webp:
--   links : glanzende capsules met icoon dat uit de knop steekt (Shop, Monsters, Quests, Daily, Spin)
--   rechts: Invite, Codes, Top; rechtsboven een oranje tandwiel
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
	if n >= 1e6 then
		return (string.gsub(("%.1fM"):format(n / 1e6), "%.0M", "M"))
	elseif n >= 1e4 then
		return (string.gsub(("%.1fK"):format(n / 1e3), "%.0K", "K"))
	end
	return tostring(math.floor(n))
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

function HudController.init()
	local gui = new("ScreenGui", {
		Name = "Hud",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player:WaitForChild("PlayerGui"))
	-- ontworpen op 1000 hoog; nooit kleiner dan 0.55 (tikbaar op telefoon)
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local fit = new("UIScale", { Name = "Fit" }, root)
	local function refit()
		local v = gui.AbsoluteSize
		if v.Y < 10 then
			return
		end
		local s = math.clamp(v.Y / 1000, 0.55, 1)
		fit.Scale = s
		root.Size = UDim2.fromOffset(v.X / s, v.Y / s)
	end
	refit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

	-- ---------- links ----------
	local menu = {
		{ "Shop", Config.Icons.shop, PAL.red2, "FolkShop", nil },
		{ "Monsters", Config.Icons.book, PAL.violet, "FolkIndex", nil },
		{ "Quests", Config.Icons.quests, PAL.tangerine, "FolkQuests", "QuestReady" },
		{ "Daily", Config.Icons.gift, PAL.sky, "FolkDaily", "DailyReady" },
		{ "Spin", Config.Icons.spin, PAL.sun, "FolkSpin", "SpinReady" },
	}
	for i, m in menu do
		local b = UiBits.gloss(
			root,
			"Btn" .. m[1],
			UDim2.fromOffset(160, 175 + (i - 1) * 88),
			270,
			74,
			m[3],
			nil,
			m[1],
			36,
			m[2],
			96,
			true
		)
		b.Activated:Connect(function()
			openScreen(m[4])
		end)
		float(b)
		if m[5] then
			badge(b, m[5])
		end
	end

	-- ---------- rechts ----------
	local gear = UiBits.gloss(
		root,
		"BtnSettings",
		UDim2.new(1, -70, 0, 66),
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
	for i, m in right do
		local b = UiBits.gloss(
			root,
			"Btn" .. m[1],
			UDim2.new(1, -140, 0, 300 + (i - 1) * 84),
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
	local wrap = new("ImageLabel", {
		Name = "Wrapper",
		BackgroundTransparency = 1,
		Image = Config.Icons.candy,
		ImageColor3 = hex("FF5A4A"),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(290, 290),
		ZIndex = 3,
	}, bonkHolder)
	local bonkBtn = UiBits.gloss(bonkHolder, "BtnBonk", UDim2.fromScale(0.5, 0.5), 170, 170, PAL.red2, 85, "BONK", 44)
	bonkBtn.Activated:Connect(bonk)
	for _, p in { { -36, -40 }, { 36, -40 }, { -50, 6 }, { 50, 6 } } do
		local st = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, p[1], 0.5, p[2]),
			Size = UDim2.fromOffset(22, 22),
			BackgroundColor3 = hex("FF8A7A"),
			ZIndex = 6,
		}, bonkBtn)
		UiBits.corner(st, 11)
	end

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
		wrap.Rotation = math.sin(t * 1.4) * 4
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
		local nextZone = Config.Zones[2]
		if nextZone then
			local cur = math.min(target, nextZone.unlockPrice)
			zoneText.Text = ("NEXT ZONE: %s  %s/%s"):format(
				string.upper(pretty(nextZone.id)),
				fmt(cur),
				fmt(nextZone.unlockPrice)
			)
			local frac = math.clamp(target / nextZone.unlockPrice, 0, 1)
			TweenService:Create(fill, TweenInfo.new(0.3), { Size = UDim2.new(math.max(frac, 0.06), -8 * frac, 1, -8) })
				:Play()
		end
	end
	player:GetAttributeChangedSignal("Candy"):Connect(refreshCandy)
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
