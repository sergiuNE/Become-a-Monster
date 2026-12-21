--!strict
-- Poorten naar eilanden: zolang je het eiland niet hebt, staat er een gloeiende muur met een slotbord.
-- Heb je het (attribuut Zone_<id>), dan gaat de muur voor jou open (alleen lokaal: je eigen karakter
-- botst dan niet meer) en verdwijnt het slot. Anderen zien hun eigen stand.
-- Sta je dicht bij een dichte poort, dan staat onderaan een grote knop "UNLOCK <eiland>" (één keer
-- tikken, je hoeft niet naar de poort te kijken). Kan het nog niet, dan zegt de knop waarom.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local UiBits = require(ReplicatedStorage.Shared.UiBits)

local player = Players.LocalPlayer
local ZoneGateController = {}

local function apply(gate: Instance)
	if not gate:IsA("BasePart") then
		return
	end
	local zoneId = gate:GetAttribute("Zone") :: string?
	if not zoneId then
		return
	end
	local open = player:GetAttribute("Zone_" .. zoneId) == true
	gate.CanCollide = not open
	TweenService:Create(gate, TweenInfo.new(0.6), { Transparency = if open then 1 else 0.45 }):Play()
	local prompt = gate:FindFirstChild("UnlockPrompt") :: ProximityPrompt?
	if prompt then
		prompt.Enabled = not open
	end
	-- slotbordjes en kettingen bij deze poort (attribuut LockFor = zone)
	for _, d in CollectionService:GetTagged("ZoneLockVisual") do
		if d:GetAttribute("LockFor") == zoneId and d:IsA("BasePart") then
			d.LocalTransparencyModifier = if open then 1 else 0
			for _, g in d:GetDescendants() do
				if g:IsA("SurfaceGui") or g:IsA("BillboardGui") then
					g.Enabled = not open
				end
			end
		end
	end
end

local function applyAll()
	for _, g in CollectionService:GetTagged("ZoneGate") do
		apply(g)
	end
end

local function pretty(id: string): string
	return string.upper((id:gsub("(%l)(%u)", "%1 %2")))
end

local function fmt(n: number): string
	return Format.short(n)
end

-- Kan dit eiland nu open? Geeft ook de reden als het niet kan (voor de knop).
local function status(zoneId: string): (boolean, string)
	for i, z in Config.Zones do
		if z.id == zoneId then
			local prev = Config.Zones[i - 1]
			if not z.mapReady then
				return false, "COMING SOON"
			elseif prev and prev.id ~= "PumpkinTown" and not player:GetAttribute("Zone_" .. prev.id) then
				return false, "OPEN " .. pretty(prev.id) .. " FIRST"
			elseif prev and prev.boss and not player:GetAttribute("Boss_" .. prev.boss) then
				return false, "DEFEAT THE " .. pretty(prev.boss)
			elseif ((player:GetAttribute("Candy") :: number?) or 0) < z.unlockPrice then
				return false, "NEED " .. fmt(z.unlockPrice) .. " CANDY"
			end
			return true, "UNLOCK " .. pretty(zoneId)
		end
	end
	return false, ""
end
ZoneGateController.status = status

local function bigButton()
	local gui = Instance.new("ScreenGui")
	gui.Name = "GateButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")
	local holder = UiBits.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -82),
		Size = UDim2.fromOffset(460, 96),
	}, gui)
	local scale = UiBits.new("UIScale", {}, holder)
	local btn = UiBits.gloss(
		holder,
		"Unlock",
		UDim2.fromScale(0.5, 0.5),
		440,
		90,
		UiBits.PAL.sun,
		26,
		"UNLOCK",
		34,
		Config.Icons.candy,
		70
	)
	local price = UiBits.label(holder, "", 26, UDim2.new(0.5, 0, 0, -16), 12, Color3.fromHex("FFE14A"))
	gui.Enabled = false
	-- gsm: kleiner, net als de HUD
	local function fit()
		local h = gui.AbsoluteSize.Y
		scale.Scale = math.clamp(h / 1000, 0.55, 1)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return gui, btn, price
end

function ZoneGateController.init()
	local gui, btn, price = bigButton()
	local lbl = btn:FindFirstChild("Label", true) :: TextLabel?
	local current: string? = nil
	local function unlock()
		if current and (status(current)) then
			Net.get("BuyZone"):FireServer(current, false)
		end
	end
	btn.Activated:Connect(unlock)
	-- toets E (controller X) doet hetzelfde als de knop
	local input = game:GetService("UserInputService")
	input.InputBegan:Connect(function(i, processed)
		if not processed and gui.Enabled and (i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.ButtonX) then
			unlock()
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local best, bestD = nil, 40
		if hrp then
			for _, g in CollectionService:GetTagged("ZoneGate") do
				local z = g:GetAttribute("Zone") :: string?
				if g:IsA("BasePart") and z and not player:GetAttribute("Zone_" .. z) then
					local d = (g.Position - hrp.Position).Magnitude
					if d < bestD then
						best, bestD = z, d
					end
				end
			end
		end
		current = best
		gui.Enabled = best ~= nil and not player:GetAttribute("MenuOpen")
		-- toets naast de knop (nooit erop)
		local key: string? = nil
		if current and (status(current)) and not input.TouchEnabled then
			key = if input.GamepadEnabled and not input.KeyboardEnabled then "X" else "E"
		end
		local holder = gui:FindFirstChildOfClass("Frame") :: Frame
		local badge = holder:FindFirstChild("Key")
		if badge and badge:GetAttribute("Text") ~= key then
			badge:Destroy()
			badge = nil
		end
		if not badge and key and key ~= "" then
			local made = (require(script.Parent.PromptController) :: any).keyBadge(
				holder,
				key,
				UDim2.new(0, -30, 0.5, -3)
			)
			made:SetAttribute("Text", key)
		end
		if best and lbl then
			local ok, text = status(best)
			lbl.Text = text
			UiBits.setGloss(btn, if ok then UiBits.PAL.sun else UiBits.PAL.sky)
			for _, z in Config.Zones do
				if z.id == best then
					price.Text = if ok then fmt(z.unlockPrice) .. " CANDY" else ""
				end
			end
		end
	end)
	CollectionService:GetInstanceAddedSignal("ZoneGate"):Connect(function(g)
		task.defer(apply, g)
	end)
	player.AttributeChanged:Connect(function(a)
		if string.sub(a, 1, 5) == "Zone_" then
			applyAll()
		end
	end)
	-- de prompt komt van de server en kan later binnenkomen
	task.delay(3, applyAll)
	applyAll()
end

return ZoneGateController
