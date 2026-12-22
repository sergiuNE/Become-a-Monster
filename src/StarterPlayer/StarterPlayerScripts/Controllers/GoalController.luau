--!strict
-- Doel-tracker onder de snoepteller: er staat altijd iets om naar toe te werken.
--   tutorial bezig -> de tutorialstap (TutorialText/TutorialIcon/TutorialHave/TutorialNeed van TutorialController)
--   anders         -> het volgende doel uit Config.Goals (GoalIndex/GoalHave/GoalNeed van GoalService)
-- Tikken op de tracker = 20 seconden gele grondpijlen naar waar je het doel haalt (attribuut GoalHint).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local GoalController = {}

local hex = Color3.fromHex
local HINT_ICON = {
	candy = Config.Icons.candy,
	creature = Config.SwordModels.icon.WoodenSword,
	cauldron = Config.Icons.potion,
	shop = Config.Icons.shop,
}

function GoalController.init()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("Hud", 30)
	local root = hud and hud:WaitForChild("Root", 10)
	if not root then
		return
	end

	local W, H = 470, 70
	local holder = UiBits.new("TextButton", {
		Name = "GoalTracker",
		Text = "",
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 160),
		Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = UiBits.DARK,
		BackgroundTransparency = 0.15,
		ZIndex = 3,
	}, root)
	UiBits.corner(holder, 20)
	local stroke = UiBits.new("UIStroke", {
		Thickness = 3.5,
		Color = hex("120C1E"),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, holder)
	local pop = UiBits.new("UIScale", {}, holder)
	local icon = UiBits.sticker(holder, Config.Icons.trophy, 64, UDim2.fromOffset(34, H / 2), 6)
	local title = UiBits.label(holder, "", 24, UDim2.fromOffset(72, 20), 6)
	title.AnchorPoint = Vector2.new(0, 0.5)
	local track = UiBits.new("Frame", {
		Position = UDim2.fromOffset(72, 38),
		Size = UDim2.fromOffset(270, 20),
		BackgroundColor3 = hex("120C1E"),
		ZIndex = 4,
	}, holder)
	UiBits.corner(track, 10)
	local fill = UiBits.new(
		"Frame",
		{ Size = UDim2.fromScale(0.05, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 5 },
		track
	)
	UiBits.corner(fill, 10)
	local grad = UiBits.new("UIGradient", { Color = ColorSequence.new(hex("7DFF6A"), hex("19C93A")) }, fill)
	local count = UiBits.label(track, "", 16, UDim2.fromScale(0.5, 0.5), 6)
	local reward = UiBits.label(holder, "", 24, UDim2.fromOffset(W - 58, H / 2), 6, hex("FFE14A"))
	reward.AnchorPoint = Vector2.new(1, 0.5)
	local rewardIcon = UiBits.sticker(holder, Config.Icons.candy, 40, UDim2.fromOffset(W - 30, H / 2), 6)
	rewardIcon.Name = "RewardIcon"
	-- waarom: één kort zinnetje onder de balk (tutorial: wat het je oplevert)
	local why = UiBits.label(holder, "", 20, UDim2.new(0.5, 0, 1, 14), 6, hex("FFE14A"))
	why.Name = "Why"
	UiBits.fit(why, function()
		return W + 60
	end)
	-- titel mag de beloning rechts niet raken
	UiBits.fit(title, function()
		return W
			- 76
			- (if reward.Text ~= "" then reward.TextBounds.X / math.max(holder.AbsoluteSize.X / W, 0.01) + 48 else 12)
	end)
	-- GO: snel naar de baas / poort / ketel van dit doel (geen lange wandeling)
	local go = UiBits.gloss(holder, "Go", UDim2.new(1, 48, 0.5, 0), 84, 56, UiBits.PAL.lime, 18, "GO!", 26)
	go.Visible = false
	-- wiebelt zachtjes: dit is de snelste weg naar de baas (funnel: 75% haakte daar af)
	go.Rotation = -4
	TweenService
		:Create(go, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 4 })
		:Play()
	go.Activated:Connect(function()
		local i = player:GetAttribute("GoalIndex") :: number?
		local goal = i and Config.Goals[i]
		if goal then
			Net.get("GoTo"):FireServer(goal.hint, goal.id)
			player:SetAttribute("GoalHintId", goal.id)
			player:SetAttribute("GoalHint", goal.hint)
			player:SetAttribute("GoalHintUntil", os.clock() + 20)
		end
	end)
	-- "tik hier": een gele pijl die naar de tracker wijst (geen tekst, ook voor kinderen die nog niet lezen)
	local tap = UiBits.new("ImageLabel", {
		Name = "TapHint",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(W / 2, H + 2),
		Size = UDim2.fromOffset(44, 44),
		Image = "rbxassetid://133041450497410",
		ImageColor3 = hex("FFE600"),
		Rotation = -90,
		ZIndex = 6,
	}, holder)
	TweenService:Create(tap, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Position = UDim2.fromOffset(W / 2, H + 12),
	}):Play()

	local function setIcon(img: string)
		for _, c in icon:GetChildren() do
			(c :: ImageLabel).Image = img
		end
	end

	local lastKey = ""
	local tapWindow = true -- "TAP FOR ARROWS" alleen de eerste 90 seconden
	local function refresh()
		local tText = player:GetAttribute("TutorialText") :: string?
		local key, text, img, have, need, rw, color
		if tText then
			key = "t" .. tText
			text = tText
			img = (player:GetAttribute("TutorialIcon") :: string?) or Config.Icons.candy
			have = (player:GetAttribute("TutorialHave") :: number?) or 0
			need = (player:GetAttribute("TutorialNeed") :: number?) or 1
			rw = ""
			color = hex("FFC800") -- tutorial = goud
		else
			local i = player:GetAttribute("GoalIndex") :: number?
			local goal = i and Config.Goals[i]
			if not goal then
				holder.Visible = false
				return
			end
			key = "g" .. tostring(i)
			text = string.upper(goal.text)
			img = if goal.kind == "boss"
				then (Config.Icons.portraits[goal.id] or Config.Icons.trophy)
				elseif goal.kind == "zone" then Config.Icons.islands
				else HINT_ICON[goal.hint] or Config.Icons.trophy
			have = (player:GetAttribute("GoalHave") :: number?) or 0
			need = (player:GetAttribute("GoalNeed") :: number?) or goal.need
			rw = "+" .. Format.short(goal.candy)
			color = hex("120C1E")
		end
		holder.Visible = true
		tap.Visible = tapWindow and not tText
		-- tutorial: korte opdracht in woorden + waarom eronder (vriend-feedback: alleen pijlen was onduidelijk)
		local tut = tText ~= nil
		local counted = need > 1
		title.Visible = true
		track.Visible = not tut or counted
		holder.Size = UDim2.fromOffset(W, H)
		icon.Position = UDim2.fromOffset(34, H / 2)
		title.Position = UDim2.fromOffset(72, if tut and not counted then H / 2 else 20)
		track.Position = UDim2.fromOffset(72, 38)
		track.Size = UDim2.fromOffset(270, 20)
		why.Text = if tut then ((player:GetAttribute("TutorialWhy") :: string?) or "") else ""
		local gi = player:GetAttribute("GoalIndex") :: number?
		local g = gi and Config.Goals[gi]
		go.Visible = not tut and g ~= nil and (g.hint == "boss" or g.hint == "gate" or g.hint == "cauldron")
		title.Text = text
		count.Text = if need > 1 then (Format.short(have) .. "/" .. Format.short(need)) else ""
		reward.Text = rw
		rewardIcon.Visible = rw ~= ""
		stroke.Color = color
		setIcon(img)
		local frac = math.clamp(have / math.max(need, 1), 0.05, 1)
		TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(frac, 1) }):Play()
		grad.Color = if have >= need
			then ColorSequence.new(hex("FFE14A"), hex("FFB000"))
			else ColorSequence.new(hex("7DFF6A"), hex("19C93A"))
		-- nieuw doel: plop
		if key ~= lastKey then
			lastKey = key
			pop.Scale = 1.25
			TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end

	for _, a in { "TutorialText", "TutorialWhy", "TutorialHave", "TutorialNeed", "GoalIndex", "GoalHave", "GoalNeed" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	refresh()

	-- tikken: pijlen naar het doel
	holder.Activated:Connect(function()
		local i = player:GetAttribute("GoalIndex") :: number?
		local goal = i and Config.Goals[i]
		if goal and not player:GetAttribute("TutorialText") then
			player:SetAttribute("GoalHintId", goal.id)
			player:SetAttribute("GoalHint", goal.hint)
			player:SetAttribute("GoalHintUntil", os.clock() + 20)
		end
		pop.Scale = 0.92
		TweenService:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	-- "tik voor pijlen" alleen in het begin tonen
	task.delay(90, function()
		tapWindow = false
		tap.Visible = false
	end)
end

return GoalController
