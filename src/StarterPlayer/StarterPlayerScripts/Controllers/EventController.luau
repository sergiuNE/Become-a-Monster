--!strict
-- Power Event: een knop onderaan in het midden met aftelklok. Tikken (of de eerste keer na het joinen)
-- toont hoe het werkt. Alleen weergave; de bollen en krachten regelt de server (CreatureService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local EventController = {}

local function timeLeft(s: number): string
	if s >= 86400 then
		return ("%dd %dh"):format(s // 86400, (s % 86400) // 3600)
	elseif s >= 3600 then
		return ("%dh %dm"):format(s // 3600, (s % 3600) // 60)
	end
	return ("%d:%02d"):format(s // 60, s % 60)
end

local function info()
	local rewards = require(script.Parent.RewardsController) :: any
	rewards.showCard({
		title = "POWER EVENT!",
		items = { "Grab power orbs!", "Code: RELEASE" },
	})
end

function EventController.init()
	if not Config.eventActive(workspace:GetServerTimeNow()) then
		return
	end
	local camera = workspace.CurrentCamera
	local gui = Instance.new("ScreenGui")
	gui.Name = "EventHud"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	local holder = UiBits.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(330, 62),
		BackgroundTransparency = 1,
	}, gui)
	local fit = UiBits.new("UIScale", { Scale = 1 }, holder)
	local btn = UiBits.gloss(holder, "Event", UDim2.fromScale(0.5, 0.5), 320, 54, UiBits.PAL.sun, 22, "POWER EVENT", 24)
	local label = btn:FindFirstChild("Label", true) :: TextLabel
	btn.Activated:Connect(info)

	local function refit()
		fit.Scale = math.clamp(camera.ViewportSize.Y / 800, 0.55, 1)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	refit()

	-- zacht pulseren zodat het opvalt zonder te storen
	local pulse = UiBits.new("UIScale", { Scale = 1 }, btn)
	pulse.Name = "Pulse"
	TweenService
		:Create(
			pulse,
			TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.05 }
		)
		:Play()

	task.spawn(function()
		while true do
			local left = math.floor(Config.Event.ends - workspace:GetServerTimeNow())
			if left <= 0 then
				gui:Destroy()
				return
			end
			label.Text = "⚡ POWER EVENT  " .. timeLeft(left)
			task.wait(1)
		end
	end)

	-- één keer uitleggen, na het laden en niet tijdens de eerste tutorialstappen
	task.spawn(function()
		task.wait(12)
		while player:GetAttribute("TutorialStep") do
			task.wait(5)
		end
		info()
	end)
end

return EventController
