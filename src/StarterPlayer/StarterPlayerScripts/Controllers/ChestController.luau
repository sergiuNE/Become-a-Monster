--!strict
-- Schatkist in de stad: bordje erboven ("OPEN ME!" of de aftelklok), gloed alleen als hij open mag,
-- en bij het openen schudt hij en vliegt er snoep uit naar jou. Puur beeld; ChestService beslist.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local ChestController = {}

local GOLD = Color3.fromRGB(255, 225, 74)
local tags: { [BasePart]: TextLabel } = {}
local rest: { [BasePart]: CFrame } = {}

local function hook(chest: Instance)
	if not chest:IsA("BasePart") or chest.Name ~= "DailyChest" or tags[chest] then
		return
	end
	rest[chest] = chest.CFrame
	local bb = Instance.new("BillboardGui")
	bb.Name = "ChestTag"
	bb.Size = UDim2.fromOffset(200, 44)
	bb.StudsOffsetWorldSpace = Vector3.new(0, chest.Size.Y / 2 + 2.2, 0)
	bb.MaxDistance = 110
	bb.Parent = chest
	tags[chest] = UiBits.label(bb, "", 28, UDim2.fromScale(0.5, 0.5), 5, GOLD)
	chest.Destroying:Once(function()
		tags[chest] = nil
		rest[chest] = nil
	end)
end

local function refresh()
	local ready = player:GetAttribute("ChestReady") :: number?
	local left = if ready then math.ceil(ready - workspace:GetServerTimeNow()) else 1
	local can = ready ~= nil and left <= 0
	for chest, label in tags do
		label.Text = if can then "OPEN ME!" elseif ready then ("%d:%02d"):format(left // 60, left % 60) else ""
		label.TextColor3 = if can then GOLD else Color3.new(1, 1, 1)
		local prompt = chest:FindFirstChild("ChestPrompt")
		if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled ~= can then
			prompt.Enabled = can
		end
		-- gloed van StatusController
		for _, d in chest:GetDescendants() do
			if (d:IsA("Highlight") or d:IsA("PointLight") or d:IsA("ParticleEmitter")) and d.Enabled ~= can then
				d.Enabled = can
			end
		end
	end
end

local function shake(chest: BasePart)
	local base = rest[chest]
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 0.7 or not chest.Parent then
			conn:Disconnect()
			chest.CFrame = base
			return
		end
		local k = 1 - t / 0.7
		chest.CFrame = base
			* CFrame.new(0, math.abs(math.sin(t * 18)) * 0.9 * k, 0)
			* CFrame.Angles(0, 0, math.sin(t * 40) * 0.12 * k)
	end)
end

-- snoepjes springen uit de kist en vliegen daarna naar de speler
local function candyBurst(from: Vector3, count: number)
	for i = 1, count do
		local c = Instance.new("Part")
		c.Shape = Enum.PartType.Ball
		c.Size = Vector3.one * 0.9
		c.Material = Enum.Material.SmoothPlastic
		c.Color = Config.Candy.colors[(i - 1) % #Config.Candy.colors + 1]
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
		c.Position = from
		c.Parent = workspace
		task.spawn(function()
			local a = i / count * math.pi * 2
			local side = Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + math.random() * 3)
			local up = 6 + math.random() * 4
			local t0 = os.clock()
			while os.clock() - t0 < 0.55 do
				local t = (os.clock() - t0) / 0.55
				c.Position = from + side * t + Vector3.new(0, up * math.sin(t * math.pi * 0.75), 0)
				RunService.RenderStepped:Wait()
			end
			local start = c.Position
			task.wait(i * 0.02)
			t0 = os.clock()
			while os.clock() - t0 < 0.3 do
				local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp then
					c.Position = start:Lerp(hrp.Position, ((os.clock() - t0) / 0.3) ^ 2)
				end
				RunService.RenderStepped:Wait()
			end
			TweenService:Create(c, TweenInfo.new(0.08), { Size = Vector3.one * 0.05 }):Play()
			task.wait(0.09)
			c:Destroy()
		end)
	end
end

function ChestController.init()
	for _, c in CollectionService:GetTagged("Glowing") do
		hook(c)
	end
	CollectionService:GetInstanceAddedSignal("Glowing"):Connect(hook)
	Net.get("ChestOpened").OnClientEvent:Connect(function(pos: Vector3, _amount: number, jackpot: boolean)
		for chest in tags do
			if (chest.Position - pos).Magnitude < 5 then
				shake(chest)
			end
		end
		candyBurst(pos + Vector3.new(0, 3, 0), if jackpot then 30 else 14)
	end)
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.25)
		end
	end)
end

return ChestController
