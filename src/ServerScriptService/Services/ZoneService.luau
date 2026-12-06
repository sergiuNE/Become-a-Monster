--!strict
-- Eilanden (zones) vrijspelen bij de poort: elke poort is een part met tag "ZoneGate" en attribuut Zone.
-- De server zet er een knop (E) op: "Unlock <zone>" voor unlockPrice snoep. Alleen de volgende zone in de rij,
-- en alleen als die map gebouwd is (mapReady). De poort blijft dicht voor anderen; de client maakt hem open
-- voor wie het eiland heeft (attribuut Zone_<id> op de speler).
-- Na het kopen: groot UNLOCKED-scherm + pijlen naar de ingang (ZoneUnlocked).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

local ZoneService = {}

local function zoneIndex(id: string): number?
	for i, z in Config.Zones do
		if z.id == id then
			return i
		end
	end
	return nil
end

local function pretty(id: string): string
	return (id:gsub("(%l)(%u)", "%1 %2"))
end

local function notify(player: Player, text: string, kind: string?)
	Net.get("Notify"):FireClient(player, text, kind or "info")
end

local function setAttrs(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	for id in d.zones do
		player:SetAttribute("Zone_" .. id, true)
	end
end

function ZoneService.buy(player: Player, zoneId: string)
	local d = DataService.get(player)
	local i = zoneIndex(zoneId)
	if not d or not i then
		return
	end
	local z = Config.Zones[i]
	if d.zones[zoneId] then
		return
	end
	if not z.mapReady then
		return notify(player, pretty(zoneId) .. " is coming soon!", "warn")
	end
	local prev = Config.Zones[i - 1]
	if prev and not d.zones[prev.id] then
		return notify(player, "Unlock " .. pretty(prev.id) .. " first!", "warn")
	end
	if not DataService.spendCandy(player, z.unlockPrice) then
		return notify(player, ("You need %d candy!"):format(z.unlockPrice), "warn")
	end
	d.zones[zoneId] = true
	setAttrs(player)
	DataService.sync(player)
	DataService.save(player)
	Net.get("ZoneUnlocked"):FireClient(player, zoneId)
end

local function hookGate(gate: Instance)
	if not gate:IsA("BasePart") then
		return
	end
	local zoneId = gate:GetAttribute("Zone") :: string?
	local i = zoneId and zoneIndex(zoneId)
	if not zoneId or not i or gate:FindFirstChild("UnlockPrompt") then
		return
	end
	local z = Config.Zones[i]
	local p = Instance.new("ProximityPrompt")
	p.Name = "UnlockPrompt"
	p.ActionText = if z.mapReady then "Unlock " .. pretty(zoneId) else "Coming soon"
	p.ObjectText = if z.mapReady then ("%d Candy"):format(z.unlockPrice) else pretty(zoneId)
	p.HoldDuration = 0.4
	p.MaxActivationDistance = 22
	p.RequiresLineOfSight = false
	p.Parent = gate
	p.Triggered:Connect(function(player)
		ZoneService.buy(player, zoneId)
	end)
end

function ZoneService.init()
	for _, g in CollectionService:GetTagged("ZoneGate") do
		hookGate(g)
	end
	CollectionService:GetInstanceAddedSignal("ZoneGate"):Connect(hookGate)
	DataService.loaded.Event:Connect(setAttrs)
	for _, p in Players:GetPlayers() do
		setAttrs(p)
	end
end

return ZoneService
