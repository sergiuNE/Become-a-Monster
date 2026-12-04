--!strict
-- HUD volgens de mockup (assets/ui/mockups/gemini/hud.webp), in Folk Stud-stijl:
--   links: grote knoppen met echte iconen (Shop, Monsters, Invite)
--   boven: "NEXT ZONE"-balk + snoepteller met snoepje en groene +
--   rechtsboven: tandwiel (Settings)
--   linksonder: kaart van je monster (portret, naam, kracht) in de rarity-kleur
-- Felle kleuren, dikke zwarte randen, noppen op wat je kan indrukken, tekst met 3.7-rand.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer
local HudController = {}

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local STUD = "rbxassetid://3014551673"
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local hex = Color3.fromHex
local PAL = {
	gold = { hex("FFC800"), hex("FF8A00"), hex("A3530C") },
	pink = { hex("FF2BD6"), hex("A800FF"), hex("6A00B8") },
	green = { hex("A8FF00"), hex("2BE000"), hex("129E00") },
	blue = { hex("2FD0FF"), hex("0A9CF0"), hex("0564AF") },
	lime = { hex("8CFF00"), hex("12E600"), hex("00A81A") },
	purple = { hex("CC00FF"), hex("8A00F0"), hex("5E00B0") },
	orange = { hex("FFA200"), hex("D96A00"), hex("8F4600") },
}
local RARITY_PAL = {
	Common = PAL.green,
	Uncommon = PAL.lime,
	Rare = PAL.blue,
	Epic = { hex("CC00FF"), hex("8A00F0"), hex("5E00B0") },
	Legendary = PAL.gold,
	Mythic = { hex("FF2A1A"), hex("E00012"), hex("8F0010") },
}

-- iconen die zachtjes zweven en kantelen (elk een eigen fase)
local floaters: { any } = {}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

local function corner(o: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function outline(o: Instance, t: number?)
	new(
		"UIStroke",
		{ Name = "Outline", Thickness = t or 4, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		o
	)
end

local function studs(o: Instance, r: number, tr: number?)
	local s = new("ImageLabel", {
		Name = "Studs",
		BackgroundTransparency = 1,
		Image = STUD,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(48, 48),
		ImageTransparency = tr or 0.65,
		Size = UDim2.fromScale(1, 1),
		ZIndex = (o :: any).ZIndex,
	}, o)
	corner(s, r)
end

local function label(parent: Instance, text: string, size: number, pos: UDim2, z: number, color: Color3?): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = FONT,
		Text = text,
		TextSize = size,
		TextColor3 = color or WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(0, size * 1.3),
		AutomaticSize = Enum.AutomaticSize.X,
		ZIndex = z,
	}, parent)
	new("UIStroke", { Name = "UIStroke", Thickness = 3.7, Color = BLACK, LineJoinMode = Enum.LineJoinMode.Bevel }, l)
	return l
end

-- Icoon als sticker: zwarte kopieen eronder als rand + harde schaduw.
local function sticker(parent: Instance, image: string, size: number, pos: UDim2, z: number): Frame
	local h = new(
		"Frame",
		{ Name = "Icon", BackgroundTransparency = 1, Position = pos, Size = UDim2.fromOffset(0, 0), ZIndex = z },
		parent
	)
	for _, d in { { 0, 5, 0.5 }, { -3, 0, 0 }, { 3, 0, 0 }, { 0, -3, 0 }, { 0, 3, 0 } } do
		new("ImageLabel", {
			Name = "Ink",
			BackgroundTransparency = 1,
			Image = image,
			ImageColor3 = BLACK,
			ImageTransparency = d[3],
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(d[1], d[2]),
			Size = UDim2.fromOffset(size, size),
			ZIndex = z,
		}, h)
	end
	new("ImageLabel", {
		Name = "Art",
		BackgroundTransparency = 1,
		Image = image,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
	}, h)
	return h
end

-- Indrukbare knop: zwarte rand, donkere lip, verloop, noppen, icoon en woord. Schaalt vanuit het midden.
local function button(
	parent: Instance,
	name: string,
	w: number,
	h: number,
	pos: UDim2,
	pal: { Color3 },
	icon: string?,
	text: string?
): TextButton
	local b = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = pal[3],
		ZIndex = 3,
	}, parent)
	corner(b, 16)
	outline(b)
	local face = new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -6), BackgroundColor3 = WHITE, ZIndex = 3 }, b)
	corner(face, 15)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(pal[1], pal[2]) }, face)
	studs(face, 15)
	if icon then
		local ic =
			sticker(b, icon, text and h * 0.66 or h * 0.78, UDim2.fromOffset(w / 2, text and h * 0.4 or h * 0.47), 4)
		table.insert(floaters, { ic, ic.Position, #floaters })
	end
	if text then
		label(b, text, math.floor(h * 0.2), UDim2.fromOffset(w / 2, h * 0.8), 6)
	end
	local sc = new("UIScale", { Name = "Pop" }, b)
	local function to(v: number, t: number)
		TweenService:Create(sc, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.08, 0.2)
	end)
	b.MouseLeave:Connect(function()
		to(1, 0.2)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.92, 0.07)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.08, 0.2)
	end)
	return b
end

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

-- Open een Folk Stud-scherm (en sluit de andere). UiController bouwt ze.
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

function HudController.init()
	local gui = new(
		"ScreenGui",
		{ Name = "Hud", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
		player:WaitForChild("PlayerGui")
	)
	-- Eén schaal voor de hele HUD: ontworpen op 1080 hoog, nooit kleiner dan 0.6 (tikbaar op telefoon).
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
	local fit = new("UIScale", { Name = "Fit" }, root)
	-- De echte UI-ruimte (zonder Roblox-topbalk) komt van de ScreenGui zelf, niet van de camera.
	local function refit()
		local v = gui.AbsoluteSize
		if v.Y < 10 then
			return
		end
		local s = math.clamp(v.Y / 1000, 0.6, 1)
		fit.Scale = s
		root.Size = UDim2.fromOffset(v.X / s, v.Y / s)
	end
	refit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)

	-- ---------- links: menuknoppen ----------
	local left = new("Frame", {
		Name = "Left",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 24, 0.45, 0),
		Size = UDim2.fromOffset(112, 360),
	}, root)
	-- zelfde knoppen als Prison Overdrive, aangepast aan deze game
	local menu = {
		{ "Shop", Config.Icons.shop, PAL.gold, "FolkShop", nil },
		{ "Monsters", Config.Icons.book, PAL.pink, "FolkIndex", nil },
		{ "Quests", Config.Icons.quests, PAL.blue, "FolkQuests", "QuestReady" },
		{ "Daily", Config.Icons.gift, PAL.green, "FolkDaily", "DailyReady" },
		{ "Spin", Config.Icons.spin, PAL.lime, "FolkSpin", "SpinReady" },
	}
	left.Size = UDim2.fromOffset(112, #menu * 112)
	for i, m in menu do
		local b = button(left, "Btn" .. m[1], 100, 100, UDim2.fromOffset(56, 52 + (i - 1) * 112), m[3], m[2], m[1])
		b.Activated:Connect(function()
			openScreen(m[4])
		end)
		if m[5] then
			-- rood "!"-bolletje als er iets klaarstaat (wiebelt)
			local badge = new("Frame", {
				Name = "Badge",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, -4, 0, 4),
				Size = UDim2.fromOffset(34, 34),
				BackgroundColor3 = hex("FF1F2A"),
				ZIndex = 9,
				Visible = false,
			}, b)
			corner(badge, 17)
			outline(badge, 3)
			label(badge, "!", 24, UDim2.fromScale(0.5, 0.5), 10)
			local key = m[5]
			local function upd()
				badge.Visible = player:GetAttribute(key) == true
			end
			player:GetAttributeChangedSignal(key):Connect(upd)
			upd()
			task.spawn(function()
				while badge.Parent do
					if badge.Visible then
						TweenService:Create(badge, TweenInfo.new(0.25, Enum.EasingStyle.Sine), { Rotation = 14 }):Play()
						task.wait(0.25)
						TweenService:Create(badge, TweenInfo.new(0.25, Enum.EasingStyle.Sine), { Rotation = -14 })
							:Play()
						task.wait(0.25)
					else
						task.wait(0.5)
					end
				end
			end)
		end
	end

	-- rechts onder het tandwiel: Invite, Codes, Top
	local right = {
		{ "Invite", Config.Icons.invite, PAL.lime, invite },
		{
			"Codes",
			Config.Icons.codes,
			PAL.purple,
			function()
				openScreen("FolkCodes")
			end,
		},
		{
			"Top",
			Config.Icons.trophy,
			PAL.orange,
			function()
				openScreen("FolkTop")
			end,
		},
	}
	for i, m in right do
		local b = button(root, "Btn" .. m[1], 84, 84, UDim2.new(1, -64, 0, 150 + (i - 1) * 96), m[3], m[2], m[1])
		b.Activated:Connect(m[4])
	end

	-- ---------- rechtsboven: tandwiel ----------
	local gear = button(root, "BtnSettings", 78, 78, UDim2.new(1, -64, 0, 56), PAL.blue, Config.Icons.settings, nil)
	gear.Activated:Connect(function()
		openScreen("FolkSettings")
	end)

	-- ---------- boven: volgende zone + snoep ----------
	local top = new("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(340, 150),
	}, root)
	local zoneBox = new("Frame", {
		Name = "NextZone",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(170, 0),
		Size = UDim2.fromOffset(330, 58),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
	}, top)
	corner(zoneBox, 12)
	outline(zoneBox)
	studs(zoneBox, 12, 0.8)
	local zoneName = label(zoneBox, "NEXT ZONE", 20, UDim2.fromOffset(165, 15), 4)
	local track = new("Frame", {
		Name = "Track",
		Position = UDim2.fromOffset(10, 30),
		Size = UDim2.fromOffset(310, 20),
		BackgroundColor3 = WHITE,
		ZIndex = 3,
	}, zoneBox)
	corner(track, 10)
	outline(track, 3)
	local fill =
		new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = 3 }, track)
	corner(fill, 10)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(PAL.lime[1], PAL.lime[2]) }, fill)
	local zoneCount = label(track, "", 16, UDim2.fromScale(0.5, 0.5), 5)

	local pill = new("Frame", {
		Name = "CandyPill",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(170, 70),
		Size = UDim2.fromOffset(250, 62),
		BackgroundColor3 = WHITE,
		ZIndex = 2,
	}, top)
	corner(pill, 31)
	outline(pill)
	studs(pill, 31, 0.8)
	local pillScale = new("UIScale", {}, pill)
	sticker(pill, Config.Icons.candy, 92, UDim2.fromOffset(18, 30), 5)
	local count = label(pill, "0", 40, UDim2.fromOffset(122, 30), 5)
	local plus = button(pill, "BtnPlus", 50, 50, UDim2.new(1, -6, 0.5, 0), PAL.lime, Config.Icons.plus, nil)
	plus.Activated:Connect(function()
		openScreen("FolkShop")
	end)

	-- ---------- linksonder: monsterkaart ----------
	local card = new("Frame", {
		Name = "MonsterCard",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 150, 1, -18),
		Size = UDim2.fromOffset(176, 176),
		BackgroundColor3 = PAL.blue[3],
		ZIndex = 2,
	}, root)
	corner(card, 16)
	outline(card)
	local cardFace =
		new("Frame", { Name = "Face", Size = UDim2.new(1, 0, 1, -6), BackgroundColor3 = WHITE, ZIndex = 2 }, card)
	corner(cardFace, 15)
	local cardGrad = new("UIGradient", { Rotation = 90, Color = ColorSequence.new(PAL.blue[1], PAL.blue[2]) }, cardFace)
	studs(cardFace, 15, 0.72)
	local portrait = new("ImageLabel", {
		Name = "Portrait",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(88, 92),
		Size = UDim2.fromOffset(132, 132),
		ZIndex = 3,
	}, card)
	local cardName = label(card, "", 20, UDim2.fromOffset(88, 18), 5)
	local cardPower = label(card, "", 22, UDim2.fromOffset(88, 150), 5, hex("FFE600"))
	local cardRarity = label(card, "", 13, UDim2.fromOffset(88, 38), 5)

	-- ---------- zwevende iconen ----------
	game:GetService("RunService").RenderStepped:Connect(function()
		local t = os.clock()
		for _, f in floaters do
			local ic, base, i = f[1], f[2], f[3]
			if ic.Parent then
				ic.Position = base + UDim2.fromOffset(0, math.sin(t * 2.2 + i * 0.9) * 4)
				ic.Rotation = math.sin(t * 1.6 + i * 1.3) * 5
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
			pillScale.Scale = 1.12
			TweenService:Create(pillScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			-- "+N" zweeft omhoog naast de teller
			local gain = label(top, "+" .. fmt(target - from), 26, UDim2.fromOffset(300, 82), 8, hex("8CFF00"))
			TweenService:Create(gain, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
				Position = UDim2.fromOffset(310, 52),
				TextTransparency = 1,
			}):Play()
			TweenService
				:Create(gain:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.8), { Transparency = 1 })
				:Play()
			task.delay(0.85, function()
				gain:Destroy()
			end)
		end
		count.Text = fmt(target)
		-- volgende zone: eerste zone na Pumpkin Town (ontgrendelen komt in een later deel)
		local nextZone = Config.Zones[2]
		if nextZone then
			zoneName.Text = "NEXT ZONE: " .. string.upper(pretty(nextZone.id))
			local frac = math.clamp(target / nextZone.unlockPrice, 0, 1)
			TweenService:Create(fill, TweenInfo.new(0.3), { Size = UDim2.fromScale(math.max(frac, 0.04), 1) }):Play()
			zoneCount.Text = fmt(math.min(target, nextZone.unlockPrice))
				.. " / "
				.. fmt(nextZone.unlockPrice)
				.. " candy"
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
		local pal = RARITY_PAL[def.rarity] or PAL.blue
		card.BackgroundColor3 = pal[3]
		cardGrad.Color = ColorSequence.new(pal[1], pal[2])
		portrait.Image = Config.Icons.portraits[m] or Config.Icons.book
		cardName.Text = pretty(m)
		cardRarity.Text = string.upper(def.rarity)
		cardPower.Text = string.upper(def.power)
		card.Size = UDim2.fromOffset(150, 150)
		TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(176, 176) })
			:Play()
	end
	player:GetAttributeChangedSignal("Monster"):Connect(refreshCard)
	refreshCard()
end

return HudController
