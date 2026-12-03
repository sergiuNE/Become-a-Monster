--!strict
-- Reveal van een drankje (tijdelijke versie, deel UI maakt de volledige animatie)
-- en een poef-effect als je transformeert.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

local player = Players.LocalPlayer
local BrewController = {}

local function rarityColor(id: string): Color3
	for _, r in Config.Rarities do
		if r.id == id then
			return r.color
		end
	end
	return Color3.new(1, 1, 1)
end

local function spaced(name: string): string
	return string.upper((name:gsub("(%l)(%u)", "%1 %2")))
end

local gui: ScreenGui

local function label(text: string, size: UDim2, pos: UDim2, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = size
	t.Position = pos
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = text
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Parent = t
	t.Parent = gui
	return t
end

local function reveal(name: string?, rarity: string, isNew: boolean)
	if not name then
		local t = label(
			"Not enough candy!",
			UDim2.fromScale(0.5, 0.08),
			UDim2.fromScale(0.5, 0.3),
			Color3.fromRGB(255, 90, 80)
		)
		task.delay(1.4, function()
			t:Destroy()
		end)
		return
	end
	local col = rarityColor(rarity)
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 1
	dim.Parent = gui
	TweenService:Create(dim, TweenInfo.new(0.25), { BackgroundTransparency = 0.45 }):Play()

	local rays = Instance.new("Frame")
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.45)
	rays.Size = UDim2.fromScale(0.5, 0.5)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeYY
	rays.BackgroundColor3 = col
	rays.BackgroundTransparency = 0.35
	rays.Rotation = 45
	rays.Parent = gui
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = rays
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(rays, TweenInfo.new(2.4, Enum.EasingStyle.Linear), { Rotation = 405 }):Play()

	local title = label(spaced(name), UDim2.fromScale(0.6, 0.12), UDim2.fromScale(0.5, 0.45), Color3.new(1, 1, 1))
	local tsc = Instance.new("UIScale")
	tsc.Scale = 2.2
	tsc.Parent = title
	TweenService:Create(tsc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local rl = label(string.upper(rarity), UDim2.fromScale(0.3, 0.06), UDim2.fromScale(0.5, 0.56), col)
	local newl = isNew
			and label("NEW!", UDim2.fromScale(0.12, 0.06), UDim2.fromScale(0.68, 0.37), Color3.fromRGB(255, 220, 40))
		or nil
	if newl then
		newl.Rotation = 12
	end
	task.delay(2.2, function()
		for _, o in { dim, rays, title, rl, newl } do
			if o then
				o:Destroy()
			end
		end
	end)
end

local function poof()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local a = Instance.new("Attachment")
	a.Parent = hrp
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(200, 120, 255), Color3.fromRGB(120, 255, 120))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(8, 16)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Enabled = false
	e.Parent = a
	e:Emit(40)
	task.delay(1.5, function()
		a:Destroy()
	end)
end

function BrewController.init()
	gui = Instance.new("ScreenGui")
	gui.Name = "BrewReveal"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")
	Net.get("BrewResult").OnClientEvent:Connect(function(name, rarity, isNew)
		local ok, err = pcall(reveal, name, rarity, isNew)
		if not ok then
			warn("[BrewController] " .. tostring(err))
		end
	end)
	player:GetAttributeChangedSignal("Monster"):Connect(function()
		pcall(poof)
	end)
end

return BrewController
