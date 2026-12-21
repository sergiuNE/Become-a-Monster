--!strict
-- Eigen knoppen voor alle ProximityPrompts (brouwen, temmen, zwaard, voeren...) in de Folk Stud-stijl
-- in plaats van de grijze standaard van Roblox. Eén tik op de knop (of de toets) is genoeg.
-- Alleen weergave: de prompt zelf (en wat de server ermee doet) blijft hetzelfde.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local PromptController = {}

local function custom(p: Instance)
	if p:IsA("ProximityPrompt") then
		p.Style = Enum.ProximityPromptStyle.Custom
	end
end

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): string
	if inputType == Enum.ProximityPromptInputType.Touch then
		return ""
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		return (string.gsub(prompt.GamepadKeyCode.Name, "Button", ""))
	end
	return prompt.KeyboardKeyCode.Name
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "FolkPrompt"
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(360, 96)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
	bb.Adornee = prompt.Parent :: Instance
	bb.ResetOnSpawn = false
	bb.Active = true
	bb.Parent = pg
	local scale = UiBits.new("UIScale", { Scale = 0.3 }, bb)
	local text = prompt.ActionText
	local key = keyText(prompt, inputType)
	-- met een toets schuift de knop naar rechts, zodat de toets ernaast staat en niet op de tekst
	local cx = if key ~= "" then 210 else 180
	local btn = UiBits.gloss(bb, "Button", UDim2.new(0, cx, 0.42, 0), 260, 64, UiBits.PAL.sun, 22, text, 28)
	local sub = UiBits.label(bb, prompt.ObjectText, 18, UDim2.new(0, cx, 1, -8), 12, Color3.new(1, 1, 1))
	sub.Visible = prompt.ObjectText ~= ""
	if key ~= "" then
		-- grote felle toets: wit lettertype met zwarte rand (donkere letter op de zwarte rand was onleesbaar)
		local k = UiBits.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 42, 0.42, -3),
			Size = UDim2.fromOffset(56, 56),
			BackgroundColor3 = Color3.fromRGB(46, 160, 255),
			ZIndex = 14,
		}, bb)
		UiBits.corner(k, 14)
		UiBits.outline(k, 4)
		local keyLabel = UiBits.label(k, key, 32, UDim2.fromScale(0.5, 0.5), 15, Color3.new(1, 1, 1))
		keyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		TweenService:Create(
			UiBits.new("UIScale", { Scale = 1 }, k),
			TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.12 }
		):Play()
	end
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	btn.Activated:Connect(function()
		prompt:InputHoldBegin()
		task.wait()
		prompt:InputHoldEnd()
	end)
	local conns = {}
	local function close()
		for _, c in conns do
			c:Disconnect()
		end
		bb:Destroy()
	end
	table.insert(conns, prompt.PromptHidden:Connect(close))
	table.insert(
		conns,
		prompt.AncestryChanged:Connect(function()
			if not prompt:IsDescendantOf(workspace) then
				close()
			end
		end)
	)
	table.insert(
		conns,
		prompt.Triggered:Connect(function()
			local pop = btn:FindFirstChild("Pop") :: UIScale?
			if pop then
				pop.Scale = 0.85
				TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			end
		end)
	)
end

function PromptController.init()
	for _, d in workspace:GetDescendants() do
		custom(d)
	end
	workspace.DescendantAdded:Connect(custom)
	ProximityPromptService.PromptShown:Connect(show)
end

return PromptController
