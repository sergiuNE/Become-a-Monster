--!strict
-- HUD in Folk Stud-stijl: snoepteller bovenaan (wit noppenvlak, dikke zwarte rand) en monsterbadge.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local STUD = "rbxassetid://3014551673"
local HudController = {}

local function stroke(parent: Instance, t: number)
	local s = Instance.new("UIStroke")
	s.Thickness = t
	s.LineJoinMode = Enum.LineJoinMode.Bevel
	s.Name = "UIStroke"
	s.Parent = parent
	return s
end

local function fmt(n: number): string
	if n >= 1e6 then
		return ("%.1fM"):format(n / 1e6)
	elseif n >= 1e4 then
		return ("%.1fK"):format(n / 1e3)
	end
	return tostring(math.floor(n))
end

function HudController.init()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local pill = Instance.new("Frame")
	pill.Name = "CandyPill"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 10)
	pill.Size = UDim2.fromOffset(190, 52)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.Parent = gui
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Image = STUD
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(50, 46)
	studs.ImageTransparency = 0.8
	studs.Size = UDim2.fromScale(1, 1)
	studs.Parent = pill
	Instance.new("UICorner", studs).CornerRadius = UDim.new(1, 0)
	local ps = stroke(pill, 4)
	ps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local scale = Instance.new("UIScale")
	scale.Parent = pill

	local icon = Instance.new("Frame")
	icon.Size = UDim2.fromOffset(38, 38)
	icon.Position = UDim2.fromOffset(8, 7)
	icon.BackgroundColor3 = Color3.fromRGB(255, 95, 168)
	icon.Parent = pill
	Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)
	stroke(icon, 3).ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(54, 4)
	label.Size = UDim2.new(1, -62, 1, -8)
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = "0"
	label.Parent = pill
	stroke(label, 3.7)

	local badge = Instance.new("TextLabel")
	badge.Name = "MonsterBadge"
	badge.AnchorPoint = Vector2.new(0, 1)
	badge.Position = UDim2.new(0, 14, 1, -14)
	badge.Size = UDim2.fromOffset(220, 40)
	badge.BackgroundTransparency = 1
	badge.FontFace = FONT
	badge.TextScaled = true
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.TextXAlignment = Enum.TextXAlignment.Left
	badge.Text = "No monster yet"
	badge.Parent = gui
	stroke(badge, 3.7)

	local shown = 0
	local function refresh()
		local target = (player:GetAttribute("Candy") :: number?) or 0
		local from = shown
		shown = target
		if target > from then
			scale.Scale = 1.12
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		label.Text = fmt(target)
	end
	player:GetAttributeChangedSignal("Candy"):Connect(refresh)
	refresh()

	local function refreshBadge()
		local m = player:GetAttribute("Monster") :: string?
		local p = player:GetAttribute("Power") :: string?
		badge.Text = m and (m .. "  |  " .. string.upper(p or "")) or "Collect candy, brew a potion!"
	end
	player:GetAttributeChangedSignal("Monster"):Connect(refreshBadge)
	refreshBadge()
end

return HudController
