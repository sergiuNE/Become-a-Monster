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
		if p.Name == "UnlockPrompt" then
			p.Enabled = false -- de poort heeft een grote knop met de toets ernaast (ZoneGateController)
		end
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

-- Alle knoppen staan op een vaste plek onderaan in het midden (niet zwevend in de wereld): zo vallen ze nooit
-- over de menuknoppen, de doelbalk of elkaar.
local slot: Frame

local function keyBadge(parent: Instance, key: string, pos: UDim2): Frame
	local k = UiBits.new("Frame", {
		Name = "Key",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Color3.fromRGB(46, 160, 255),
		ZIndex = 14,
	}, parent)
	UiBits.corner(k, 14)
	UiBits.outline(k, 4)
	local l = UiBits.label(k, key, 32, UDim2.fromScale(0.5, 0.5), 15, Color3.new(1, 1, 1))
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	return k
end

PromptController.keyBadge = keyBadge

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	local key = keyText(prompt, inputType)
	local bb = UiBits.new("Frame", {
		Name = "Prompt",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(360, 96),
	}, slot)
	local scale = UiBits.new("UIScale", { Scale = 0.3 }, bb)
	local text = prompt.ActionText
	-- met een toets schuift de knop naar rechts, zodat de toets ernaast staat en niet op de tekst
	local cx = if key ~= "" then 210 else 180
	local btn = UiBits.gloss(bb, "Button", UDim2.new(0, cx, 0.42, 0), 260, 64, UiBits.PAL.sun, 22, text, 28)
	local sub = UiBits.label(bb, prompt.ObjectText, 18, UDim2.new(0, cx, 1, -8), 12, Color3.new(1, 1, 1))
	sub.Visible = prompt.ObjectText ~= ""
	if key ~= "" then
		keyBadge(bb, key, UDim2.new(0, 42, 0.42, -3))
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
	local pg = player:WaitForChild("PlayerGui")
	local gui = UiBits.new("ScreenGui", { Name = "PromptHud", ResetOnSpawn = false, DisplayOrder = 15 }, pg)
	slot = UiBits.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -74),
		Size = UDim2.fromOffset(360, 320),
	}, gui)
	UiBits.new("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
	}, slot)
	local fit = UiBits.new("UIScale", {}, slot)

	-- is er een venster open? Dan niets onderaan: anders schuift het door elkaar.
	task.spawn(function()
		while true do
			local open = false
			for _, g in pg:GetChildren() do
				if g:IsA("ScreenGui") and g.Enabled and string.sub(g.Name, 1, 4) == "Folk" then
					open = true
				end
			end
			player:SetAttribute("MenuOpen", open)
			local gate = pg:FindFirstChild("GateButton") :: ScreenGui?
			player:SetAttribute("PromptBusy", slot:FindFirstChild("Prompt") ~= nil or (gate ~= nil and gate.Enabled))
			gui.Enabled = not open
			local event = pg:FindFirstChild("EventHud") :: ScreenGui?
			if event then
				event.Enabled = not open
			end
			fit.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 900, 0.6, 1)
			task.wait(0.15)
		end
	end)

	for _, d in workspace:GetDescendants() do
		custom(d)
	end
	workspace.DescendantAdded:Connect(custom)
	ProximityPromptService.PromptShown:Connect(show)
end

return PromptController
