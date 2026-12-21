--!strict
-- Kleine HUD-stukken die tonen wat je NU hebt:
--   linksboven : je krachten als stickers. Je monster-kracht (blijft) en een krachtbol-kracht met
--                een teller die afloopt (plaatje van het wezen dat je versloeg, bv. een spin of vleermuis).
--   linksonder : naast je monsterkaart een rond knopje met je eigen gezicht: terug naar jezelf.
--   midden     : in de AFK-zone een teller tot je volgende snoep.
--   wereld     : alles met de tag "Glowing" (de kisten) gloeit: gouden rand, pulserend licht, sparkles.
-- Alles komt van attributen die de server zet (Power, Monster, BoostPower, BoostFrom, BoostEnds, AfkNext).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local StatusController = {}
local new = UiBits.new
local hex = Color3.fromHex

-- woord per kracht (kort, groot leesbaar)
local WORD: { [string]: string } = {
	Bounce = "BOUNCE",
	Roll = "ROLL",
	Magnet = "MAGNET",
	Float = "FLOAT",
	Glide = "GLIDE",
	Smash = "SMASH",
	Sprint = "SPEED",
	IceSlide = "ICE SLIDE",
	BroomHop = "DOUBLE JUMP",
	Swim = "SWIM",
	Fly = "FLY",
	MoonSprint = "SPEED",
	DragonFly = "FLY",
}

local function pop(o: GuiObject)
	local s = o:FindFirstChildOfClass("UIScale") or new("UIScale", {}, o)
	s.Scale = 0.6
	TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- een kracht-chip (naast de linker knoppenrij, zodat niets overlapt): sticker + woord (+ teller)
local function chip(
	parent: Instance,
	name: string,
	order: number,
	pal: { Color3 }
): (Frame, Frame, TextLabel, TextLabel)
	local f = UiBits.dark(parent, name, UDim2.new(), UDim2.fromOffset(0, 84), 3, 0.15)
	f.AutomaticSize = Enum.AutomaticSize.X
	f.LayoutOrder = order
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(pal[1], pal[2]) }, f)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BackgroundTransparency = 0
	new("UIPadding", { PaddingLeft = UDim.new(0, 92), PaddingRight = UDim.new(0, 20) }, f)
	local holder = new("Frame", {
		Name = "Art",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, -48, 0.5, 0),
		Size = UDim2.fromOffset(0, 0),
		ZIndex = 5,
	}, f)
	local word = UiBits.label(f, "", 34, UDim2.new(0, 0, 0.5, -13), 6)
	word.AnchorPoint = Vector2.new(0, 0.5)
	local sub = UiBits.label(f, "", 24, UDim2.new(0, 0, 0.5, 22), 6, hex("FFE14A"))
	sub.AnchorPoint = Vector2.new(0, 0.5)
	return f, holder, word, sub
end

local function setArt(holder: Frame, image: string)
	holder:ClearAllChildren()
	UiBits.sticker(holder, image, 78, UDim2.fromOffset(0, 0), 6)
end

-- Gloeiende kist (tag "Glowing"): alleen op de client, puur voor de sier.
local function glow(part: Instance)
	if not part:IsA("BasePart") or part:FindFirstChild("GlowFx") then
		return
	end
	local folder = new("Folder", { Name = "GlowFx" }, part)
	new("Highlight", {
		FillColor = hex("FFD23A"),
		FillTransparency = 0.85,
		OutlineColor = hex("FFE14A"),
		OutlineTransparency = 0.2,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Adornee = part,
	}, folder)
	local light = new("PointLight", { Color = hex("FFC83A"), Range = 14, Brightness = 1.5 }, part)
	light.Name = "GlowLight"
	local att = new("Attachment", { Name = "GlowAtt", Position = Vector3.new(0, part.Size.Y / 2, 0) }, part)
	new("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(hex("FFE14A")),
		LightEmission = 1,
		Rate = 6,
		Lifetime = NumberRange.new(1, 1.8),
		Speed = NumberRange.new(1.5, 3),
		SpreadAngle = Vector2.new(40, 40),
		Size = NumberSequence.new(0.6, 0),
	}, att)
	TweenService
		:Create(
			light,
			TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Brightness = 4 }
		)
		:Play()
end

function StatusController.init()
	for _, p in CollectionService:GetTagged("Glowing") do
		glow(p)
	end
	CollectionService:GetInstanceAddedSignal("Glowing"):Connect(glow)

	local pg = player:WaitForChild("PlayerGui")
	local hud = pg:WaitForChild("Hud")
	local root = hud:WaitForChild("Root") :: Frame

	-- ---------- linksboven: krachten ----------
	local strip = new("Frame", {
		Name = "Powers",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(330, 172),
		Size = UDim2.fromOffset(700, 84),
	}, root)
	local list = new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 56),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, strip)
	local stripScale = new("UIScale", {}, strip)
	-- gsm (HUD compact, zelfde grens als HudController): onder de knoppen links, onder elkaar en kleiner,
	-- want naast de knoppen botst het met "Lv" en de snoepteller
	local function place()
		local compact = root.Size.Y.Offset < 760
		if compact then
			-- naast de Islands-knop (rechts ervan is de rij leeg), onder elkaar
			strip.Position = UDim2.fromOffset(132, 310)
			strip.Size = UDim2.fromOffset(400, 200)
			list.FillDirection = Enum.FillDirection.Vertical
			list.VerticalAlignment = Enum.VerticalAlignment.Top
			list.Padding = UDim.new(0, 10)
			stripScale.Scale = 0.8
		else
			-- smal scherm (tablet): naast elkaar schuift het tweede kaartje achter de doelbalk, dus onder elkaar
			local narrow = root.Size.X.Offset < 2100
			strip.Position = UDim2.fromOffset(330, if narrow then 215 else 172)
			strip.Size = UDim2.fromOffset(700, if narrow then 200 else 84)
			list.FillDirection = if narrow then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
			list.VerticalAlignment = if narrow then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center
			list.Padding = UDim.new(0, if narrow then 12 else 56)
			stripScale.Scale = 1
		end
	end
	root:GetPropertyChangedSignal("Size"):Connect(place)
	place()
	local mine, mineArt, mineWord, mineSub = chip(strip, "MonsterPower", 1, UiBits.PAL.violet)
	local boost, boostArt, boostWord, boostSub = chip(strip, "BoostPower", 2, UiBits.PAL.sun)

	local function refreshMine()
		local m = player:GetAttribute("Monster") :: string?
		local def = m and Config.Monsters[m]
		mine.Visible = def ~= nil
		if def and m then
			setArt(mineArt, Config.Icons.portraits[m] or Config.Icons.book)
			mineWord.Text = WORD[def.power] or string.upper(def.power)
			mineSub.Text = "ALWAYS"
			pop(mine)
		end
	end
	player:GetAttributeChangedSignal("Monster"):Connect(refreshMine)
	refreshMine()

	local function refreshBoost()
		local p = player:GetAttribute("BoostPower") :: string?
		boost.Visible = p ~= nil
		if p then
			local from = player:GetAttribute("BoostFrom") :: string?
			setArt(boostArt, (from and Config.Icons.portraits[from]) or Config.Icons.potion)
			boostWord.Text = WORD[p] or string.upper(p)
			pop(boost)
		end
	end
	player:GetAttributeChangedSignal("BoostPower"):Connect(refreshBoost)
	player:GetAttributeChangedSignal("BoostFrom"):Connect(refreshBoost)
	refreshBoost()

	-- ---------- linksonder: terug naar jezelf ----------
	local card = root:WaitForChild("MonsterCard", 10) :: Frame?
	local me = UiBits.gloss(root, "BtnMe", UDim2.new(0, 22 + 430 + 56, 1, -95), 96, 96, UiBits.PAL.sky, 48)
	-- je eigen gezicht (rond) als icoon
	local face = new("ImageLabel", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(78, 78),
		BackgroundTransparency = 1,
		ZIndex = 11,
	}, me)
	UiBits.corner(face, 39)
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size150x150
			)
		end)
		if ok then
			face.Image = img
		end
	end)
	local meWord = UiBits.label(me, "ME", 24, UDim2.new(0.5, 0, 1, 4), 12)
	meWord.Name = "MeLabel"
	me.Activated:Connect(function()
		Net.get("BackToMe"):FireServer()
	end)
	local function refreshMe()
		me.Visible = player:GetAttribute("Monster") ~= nil and (card == nil or card.Visible)
	end
	player:GetAttributeChangedSignal("Monster"):Connect(refreshMe)
	if card then
		card:GetPropertyChangedSignal("Visible"):Connect(refreshMe)
	end
	refreshMe()

	-- ---------- AFK-zone ----------
	local afk = UiBits.dark(root, "AfkTimer", UDim2.new(0.5, -170, 0, 215), UDim2.fromOffset(340, 70), 3, 0.15)
	afk.Visible = false
	UiBits.sticker(afk, Config.Icons.candy, 50, UDim2.fromOffset(40, 35), 5)
	local afkTop = UiBits.label(afk, "AFK ZONE", 24, UDim2.fromOffset(80, 20), 6, hex("7CFF6B"))
	afkTop.AnchorPoint = Vector2.new(0, 0.5)
	local afkBottom = UiBits.label(afk, "", 22, UDim2.fromOffset(80, 48), 6)
	afkBottom.AnchorPoint = Vector2.new(0, 0.5)
	Net.get("AfkPaid").OnClientEvent:Connect(function()
		pop(afk)
	end)

	-- baas-stamp: sta ik in de cirkel? dan word ik weggeduwd en schudt de camera even
	Net.get("BossSlam").OnClientEvent:Connect(function(ground: Vector3, radius: number?)
		local S = Config.BossSlam
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp then
			return
		end
		local off = hrp.Position - ground
		local flat = Vector3.new(off.X, 0, off.Z)
		if flat.Magnitude < (radius or S.radius) and off.Y < 35 then -- ook wie op of tegen de baas staat
			local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
			-- eerst in de lucht, anders remt een staande Humanoid de duw meteen af
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			-- middenin vol, aan de rand van de cirkel half: je belandt net buiten de cirkel, niet van het eiland af
			local fall = 1 - 0.5 * math.clamp(flat.Magnitude / (radius or S.radius), 0, 1)
			hrp.AssemblyLinearVelocity = dir * S.push * fall + Vector3.new(0, S.up, 0)
		end
		local cam = workspace.CurrentCamera
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if t > 0.35 then
				conn:Disconnect()
				return
			end
			local k = (1 - t / 0.35) * 0.6
			cam.CFrame *= CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
		end)
	end)

	-- tellers: elke frame bijwerken is goedkoop (twee labels)
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		local ends = player:GetAttribute("BoostEnds") :: number?
		if boost.Visible and ends then
			boostSub.Text = math.max(0, math.ceil(ends - now)) .. "s"
		end
		local nextPay = player:GetAttribute("AfkNext") :: number?
		afk.Visible = nextPay ~= nil
		if nextPay then
			local s = math.max(0, math.ceil(nextPay - now))
			afkBottom.Text = ("+%d CANDY IN %d:%02d"):format(Config.Afk.candyPerMinute, s // 60, s % 60)
		end
	end)
end

return StatusController
