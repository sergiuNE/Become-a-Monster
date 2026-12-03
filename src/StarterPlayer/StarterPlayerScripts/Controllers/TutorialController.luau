--!strict
-- Tutorial voor de eerste 5 minuten (TikTok-tip): de speler weet altijd wat te doen en waarom.
-- Een gele pijl (Beam + springende pijl boven het doel) wijst de weg, een balk bovenaan zegt wat.
--   1 snoep verzamelen  ->  2 een wezen bonken met je zwaard  ->  3 brouwen bij de groene ketel
--   ->  4 de Shop openen voor een beter zwaard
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

local ARROW_IMG = "rbxassetid://133041450497410" -- pijl uit de Folk Stud-kit
local YELLOW = Color3.fromRGB(255, 230, 0)
local CANDY_GOAL = 10

local STEPS = {
	"Collect %d candy!",
	"Hold your sword and bonk a creature!",
	"Brew a potion at the green cauldron!",
	"Open the Shop for a better sword!",
}

local gui: ScreenGui
local banner: TextLabel
local beam: Beam
local a0: Attachment
local a1: Attachment
local marker: BillboardGui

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

local function setBanner(text: string?)
	banner.Visible = text ~= nil
	if text and banner.Text ~= text then
		banner.Text = text
		local sc = banner:FindFirstChildOfClass("UIScale") :: UIScale
		sc.Scale = 0.6
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

local function pointAt(target: BasePart?)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not target or not hrp then
		beam.Enabled = false
		marker.Enabled = false
		return
	end
	a0.Parent = hrp
	a1.Parent = target
	a1.WorldPosition = target.Position + Vector3.new(0, target.Size.Y / 2 + 2, 0)
	beam.Enabled = true
	marker.Adornee = target
	marker.Enabled = true
end

function TutorialController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Tutorial"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")

	banner = Instance.new("TextLabel")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 74)
	banner.Size = UDim2.fromOffset(0, 46)
	banner.AutomaticSize = Enum.AutomaticSize.X
	banner.BackgroundTransparency = 1
	banner.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	banner.TextSize = 34
	banner.TextColor3 = YELLOW
	banner.Visible = false
	banner.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3.7
	stroke.LineJoinMode = Enum.LineJoinMode.Bevel
	stroke.Parent = banner
	Instance.new("UIScale").Parent = banner

	-- 3D-pijl: lichtgevende band van jou naar het doel, met lopende pijltjes
	a0 = Instance.new("Attachment")
	a1 = Instance.new("Attachment")
	beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Texture = ARROW_IMG
	beam.TextureMode = Enum.TextureMode.Static
	beam.TextureLength = 4
	beam.TextureSpeed = 1.6
	beam.Width0 = 2.2
	beam.Width1 = 2.2
	beam.FaceCamera = true
	beam.LightEmission = 0.6
	beam.Color = ColorSequence.new(YELLOW)
	beam.Enabled = false
	beam.Parent = workspace.Terrain
	a0.Parent = workspace.Terrain
	a1.Parent = workspace.Terrain

	-- springende pijl boven het doel
	marker = Instance.new("BillboardGui")
	marker.Size = UDim2.fromOffset(90, 90)
	marker.StudsOffset = Vector3.new(0, 5, 0)
	marker.AlwaysOnTop = true
	marker.Enabled = false
	marker.Parent = gui
	local arrow = Instance.new("ImageLabel")
	arrow.BackgroundTransparency = 1
	arrow.Size = UDim2.fromScale(1, 1)
	arrow.Image = ARROW_IMG
	arrow.Rotation = 90
	arrow.ImageColor3 = YELLOW
	arrow.Parent = marker
	TweenService:Create(arrow, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Position = UDim2.fromOffset(0, -18),
	}):Play()

	local candyStart = 0
	local function setStep(n: number?)
		player:SetAttribute("TutorialStep", n)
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

	-- Stap 2 klaar: zelf iets verslaan
	Net.get("CreatureDefeated").OnClientEvent:Connect(function(_pos, _kind, _color, attacker: Player)
		if attacker == player and player:GetAttribute("TutorialStep") == 2 then
			setStep(3)
		end
	end)
	-- Stap 3 klaar: je hebt gebrouwen (ook als je hetzelfde monster nog eens krijgt)
	Net.get("BrewResult").OnClientEvent:Connect(function(name: string?)
		if name and player:GetAttribute("TutorialStep") == 3 then
			setStep(4)
			task.delay(8, function()
				if player:GetAttribute("TutorialStep") == 4 then
					setStep(nil)
				end
			end)
		end
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.2 then
			return
		end
		acc = 0
		local step = player:GetAttribute("TutorialStep") :: number?
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not step or not hrp then
			setBanner(nil)
			pointAt(nil)
			return
		end
		local candy = (player:GetAttribute("Candy") :: number?) or 0
		if step == 1 then
			local got = candy - candyStart
			if got >= CANDY_GOAL then
				setStep(2)
				return
			end
			setBanner(STEPS[1]:format(CANDY_GOAL) .. ("  %d/%d"):format(math.max(0, got), CANDY_GOAL))
			pointAt(nearestTagged("Candy", hrp.Position))
		elseif step == 2 then
			local holding = player.Character and player.Character:FindFirstChild("Sword")
			setBanner(if holding then STEPS[2] else "Press 1 (or tap the sword) to hold it!")
			pointAt(nearestTagged("Creature", hrp.Position, function(m)
				local def = Config.Creatures[m.Name]
				return def ~= nil and not def.boss and not m:GetAttribute("Dizzy")
			end))
		elseif step == 3 then
			local price = Config.Zones[1].potionPrice
			setBanner(if candy >= price then STEPS[3] else ("Get %d candy, then brew a potion!"):format(price))
			pointAt(if candy >= price then cauldron() else nearestTagged("Candy", hrp.Position))
		elseif step == 4 then
			setBanner(STEPS[4])
			pointAt(nil)
		end
	end)
end

return TutorialController
