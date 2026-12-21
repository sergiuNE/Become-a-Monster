--!strict
-- Snoep laten draaien en dobberen (alleen lokaal) en een "+1" bij oppakken.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)

local CandyController = {}
local base: { [BasePart]: Vector3 } = {}

local function popText(pos: Vector3, amount: number, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos
	anchor.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 40)
	bb.AlwaysOnTop = true
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "+" .. Format.short(amount)
	t.TextColor3 = color
	t.Parent = bb
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = t
	TweenService:Create(anchor, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Position = pos + Vector3.new(0, 4, 0) })
		:Play()
	TweenService:Create(t, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
	TweenService:Create(s, TweenInfo.new(0.7), { Transparency = 1 }):Play()
	task.delay(0.75, function()
		anchor:Destroy()
	end)
end

function CandyController.init()
	local function add(p: Instance)
		if p:IsA("BasePart") then
			base[p] = p.Position
		end
	end
	for _, p in CollectionService:GetTagged("Candy") do
		add(p)
	end
	CollectionService:GetInstanceAddedSignal("Candy"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("Candy"):Connect(function(p)
		base[p :: BasePart] = nil
	end)
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for p, pos in base do
			local phase = pos.X * 0.13 + pos.Z * 0.07
			p.CFrame = CFrame.new(pos + Vector3.new(0, math.sin(t * 2.2 + phase) * 0.35, 0))
				* CFrame.Angles(0, t * 1.6 + phase, 0)
		end
	end)
	Net.get("CandyPop").OnClientEvent:Connect(function(pos: Vector3, amount: number, color: Color3)
		pcall(popText, pos, amount, color)
	end)
end

return CandyController
