--!strict
-- Eilanden (zones) vrijspelen bij de poort: elke poort is een part met tag "ZoneGate" en attribuut Zone.
-- De server zet er een knop (E) op: "Unlock <zone>" voor unlockPrice snoep. Alleen de volgende zone in de rij,
-- en alleen als die map gebouwd is (mapReady). De poort blijft dicht voor anderen; de client maakt hem open
-- voor wie het eiland heeft (attribuut Zone_<id> op de speler).
-- Na het kopen: groot UNLOCKED-scherm + pijlen naar de ingang (ZoneUnlocked).
-- Snel reizen (Islands-knop): naar elk eiland dat je hebt, naast de ketel van dat eiland (vlakke grond gezocht).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Funnels = require(script.Parent.Funnels)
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
	-- verslagen bazen: de HUD toont dan "versla de baas" of "open het eiland"
	for kind in d.bosses or {} do
		player:SetAttribute("Boss_" .. kind, true)
	end
end

function ZoneService.buy(player: Player, zoneId: string): boolean?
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
	-- baas als poort: eerst de baas van het vorige eiland verslaan
	if prev and prev.boss and not (d.bosses and d.bosses[prev.boss]) then
		return notify(player, "Defeat the " .. pretty(prev.boss) .. " first!", "warn")
	end
	if not DataService.spendCandy(player, z.unlockPrice, "Unlock_" .. zoneId, "Gameplay") then
		return notify(player, "You need " .. Format.short(z.unlockPrice) .. " candy!", "warn")
	end
	d.zones[zoneId] = true
	Funnels.onboarding(player, "SecondIsland")
	Funnels.island(player, i, zoneId)
	setAttrs(player)
	DataService.sync(player)
	DataService.save(player)
	Net.get("ZoneUnlocked"):FireClient(player, zoneId)
	return true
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
	p.ObjectText = if z.mapReady then Format.short(z.unlockPrice) .. " Candy" else pretty(zoneId)
	p.HoldDuration = 0 -- één keer drukken
	p.MaxActivationDistance = 22
	p.RequiresLineOfSight = false
	p.Parent = gate
	p.Triggered:Connect(function(player)
		ZoneService.buy(player, zoneId)
	end)
end

-- ---------- snel reizen ----------
local lastTravel: { [Player]: number } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

-- plek om aan te komen: naast de ketel van het eiland, waar de grond het vlakst is
local function arrival(zoneId: string): CFrame?
	if zoneId == "PumpkinTown" then
		local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
		return if sp then sp.CFrame + Vector3.new(0, 4, 0) else nil
	end
	for _, c in CollectionService:GetTagged("ZoneCauldron") do
		if c:GetAttribute("Zone") == zoneId and c:IsA("BasePart") then
			local best, bestScore = nil, math.huge
			for i = 0, 7 do
				local a = i / 8 * math.pi * 2
				local p = c.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * 12
				local hit = workspace:Raycast(p + Vector3.new(0, 40, 0), Vector3.new(0, -100, 0), rayParams)
				if hit and hit.Material ~= Enum.Material.Water then
					local score = math.abs(hit.Position.Y - (c.Position.Y - 4))
					if score < bestScore then
						best, bestScore = hit.Position, score
					end
				end
			end
			if best then
				return CFrame.lookAt(best + Vector3.new(0, 4, 0), Vector3.new(c.Position.X, best.Y + 4, c.Position.Z))
			end
		end
	end
	return nil
end

function ZoneService.travel(player: Player, zoneId: unknown): boolean
	local d = DataService.get(player)
	if not d or typeof(zoneId) ~= "string" or not zoneIndex(zoneId) then
		return false
	end
	if zoneId ~= "PumpkinTown" and not d.zones[zoneId] then
		notify(player, "Unlock " .. pretty(zoneId) .. " first!", "warn")
		return false
	end
	if os.clock() - (lastTravel[player] or 0) < Config.Travel.cooldown then
		return false
	end
	local cf = arrival(zoneId)
	local char = player.Character
	if not cf or not (char and char.PrimaryPart) then
		return false
	end
	lastTravel[player] = os.clock()
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 5)
	char:PivotTo(cf)
	return true
end

-- GO-knop van de doelbalk: snel naar de baas, de poort of de ketel van je doel (kort lopen i.p.v. heel ver).
-- Alleen naar plekken op eilanden die je al hebt.
local function groundNear(x: number, z: number, radius: number): CFrame?
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local p = Vector3.new(x + math.cos(a) * radius, 0, z + math.sin(a) * radius)
		local hit = workspace:Raycast(p + Vector3.new(0, 300, 0), Vector3.new(0, -400, 0), rayParams)
		if hit and hit.Material ~= Enum.Material.Water then
			return CFrame.lookAt(hit.Position + Vector3.new(0, 4, 0), Vector3.new(x, hit.Position.Y + 4, z))
		end
	end
	return nil
end

function ZoneService.goTo(player: Player, kind: unknown, id: unknown)
	local d = DataService.get(player)
	local char = player.Character
	if not d or not (char and char.PrimaryPart) or typeof(kind) ~= "string" then
		return
	end
	if os.clock() - (lastTravel[player] or 0) < Config.Travel.cooldown then
		return
	end
	local cf: CFrame? = nil
	if kind == "boss" and typeof(id) == "string" then
		-- de baas staat op het eiland waarvan hij de poortbaas is
		for _, z in Config.Zones do
			if z.boss == id and (z.id == "PumpkinTown" or d.zones[z.id]) then
				local def = Config.Creatures[id]
				local area = def and (def :: any).area
				if area then
					cf = groundNear(area.x, area.z, area.radius + 10)
				end
			end
		end
	elseif kind == "gate" and typeof(id) == "string" then
		for _, g in CollectionService:GetTagged("ZoneGate") do
			if g:GetAttribute("Zone") == id and g:IsA("BasePart") then
				-- voor de poort, aan de kant van het vorige eiland (richting het midden van de map)
				local back = Vector3.new(-g.Position.X, 0, -g.Position.Z)
				back = if back.Magnitude > 0 then back.Unit else Vector3.zAxis
				local p = g.Position + back * 14
				cf = groundNear(p.X, p.Z, 0.1)
			end
		end
	elseif kind == "cauldron" and typeof(id) == "string" and (id == "PumpkinTown" or d.zones[id]) then
		-- een bepaald eiland (Potions-pagina in de shop)
		cf = if id == "PumpkinTown" then nil else arrival(id)
		if not cf then
			-- Pumpkin Town: de grote groene ketel in de Potion Lab
			local map = workspace:FindFirstChild("PumpkinTown")
			local props = map and map:FindFirstChild("Props")
			local c = props and props:FindFirstChild("BigGreenCauldron")
			if c and c:IsA("BasePart") then
				cf = groundNear(c.Position.X, c.Position.Z, 12)
			end
		end
		cf = cf or arrival("PumpkinTown")
	elseif kind == "cauldron" then
		local hrp = char.PrimaryPart :: BasePart
		local best, bestD = nil, math.huge
		for _, c in CollectionService:GetTagged("ZoneCauldron") do
			local zid = c:GetAttribute("Zone") :: string?
			if c:IsA("BasePart") and zid and (zid == "PumpkinTown" or d.zones[zid]) then
				local dist = (c.Position - hrp.Position).Magnitude
				if dist < bestD then
					best, bestD = zid, dist
				end
			end
		end
		cf = arrival(best or "PumpkinTown")
	end
	if not cf then
		return
	end
	lastTravel[player] = os.clock()
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 5)
	char:PivotTo(cf)
end

-- Met vliegen kun je over de poort en het water: wie zo op een gesloten eiland komt, gaat terug naar de poort.
local function guardLockedIslands()
	for _, c in CollectionService:GetTagged("ZoneCauldron") do
		local zid = c:GetAttribute("Zone") :: string?
		if not (zid and c:IsA("BasePart")) or zid == "PumpkinTown" then
			continue
		end
		local gate: BasePart? = nil
		for _, g in CollectionService:GetTagged("ZoneGate") do
			if g:GetAttribute("Zone") == zid and g:IsA("BasePart") then
				gate = g
			end
		end
		if not gate then
			continue
		end
		local flat = Vector3.new(1, 0, 1)
		local radius = math.min(((gate.Position - c.Position) * flat).Magnitude - 8, 170)
		for _, player in Players:GetPlayers() do
			local d = DataService.get(player)
			local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not d or d.zones[zid] or not hrp or hrp.Position.Y > 220 then
				continue
			end
			if ((hrp.Position - c.Position) * flat).Magnitude < radius then
				lastTravel[player] = nil
				ZoneService.goTo(player, "gate", zid)
				notify(player, "Unlock " .. pretty(zid) .. " first!", "warn")
			end
		end
	end
end

function ZoneService.init()
	task.spawn(function()
		while true do
			task.wait(0.5)
			pcall(guardLockedIslands)
		end
	end)
	Net.get("GoTo").OnServerEvent:Connect(ZoneService.goTo)
	Net.get("Travel").OnServerEvent:Connect(function(player, zoneId)
		ZoneService.travel(player, zoneId)
	end)
	-- openen vanaf de grote knop bij de poort of uit het Islands-menu; uit het menu meteen erheen
	local lastBuy: { [Player]: number } = {}
	Net.get("BuyZone").OnServerEvent:Connect(function(player, zoneId, go)
		if typeof(zoneId) ~= "string" or os.clock() - (lastBuy[player] or 0) < 1 then
			return
		end
		lastBuy[player] = os.clock()
		if ZoneService.buy(player, zoneId) and go == true then
			lastTravel[player] = nil
			ZoneService.travel(player, zoneId)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastTravel[p] = nil
	end)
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
