--!strict
-- Poorten naar eilanden: zolang je het eiland niet hebt, staat er een gloeiende muur met een slotbord.
-- Heb je het (attribuut Zone_<id>), dan gaat de muur voor jou open (alleen lokaal: je eigen karakter
-- botst dan niet meer) en verdwijnt het slot. Anderen zien hun eigen stand.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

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

function ZoneGateController.init()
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
