--!strict
-- Drankjes brouwen: ProximityPrompt bij de ketel van de Potion Lab (server-side, geen remote nodig).
-- Server controleert zone en snoep, rolt het monster en zet het in de collectie.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Roll = require(ReplicatedStorage.Shared.Core.Roll)
local DataService = require(script.Parent.DataService)
local MonsterService = require(script.Parent.MonsterService)
local Funnels = require(script.Parent.Funnels)
local Badges = require(script.Parent.Badges)

local PotionService = {}
local rng = Random.new()
local busy: { [Player]: boolean } = {}

local function zoneDef(zoneId: string)
	for _, z in Config.Zones do
		if z.id == zoneId then
			return z
		end
	end
	return nil
end

function PotionService.brew(player: Player, zoneId: string, first: boolean?): (boolean, string)
	if busy[player] then
		return false, "busy"
	end
	local d = DataService.get(player)
	local z = zoneDef(zoneId)
	if not d or not z then
		return false, "nodata"
	end
	if not d.zones[zoneId] then
		return false, "locked"
	end
	local price = if first then 0 else z.potionPrice
	if d.candy < price then
		return false, "candy"
	end
	busy[player] = true
	if price > 0 then
		d.candy -= price
		player:SetAttribute("Candy", d.candy)
		Funnels.candySink(player, price, d.candy, "Shop", z.potion)
	end
	local name = Roll.potion(Config.Rarities, Config.Monsters, zoneId, rng:NextNumber(), rng:NextNumber())
	if first then
		name = Config.Brew.firstMonsters[rng:NextInteger(1, #Config.Brew.firstMonsters)]
	elseif (d.luckyBrews or 0) > 0 then
		-- Lucky Potion: een paar keer rollen, de zeldzaamste telt
		d.luckyBrews -= 1
		local names = { name }
		for _ = 2, Config.LuckyPotion.rolls do
			table.insert(
				names,
				Roll.potion(Config.Rarities, Config.Monsters, zoneId, rng:NextNumber(), rng:NextNumber())
			)
		end
		name = Roll.bestOf(Config.Rarities, Config.Monsters, names)
		player:SetAttribute("LuckyBrews", d.luckyBrews)
	end
	-- eerst nieuwe monsters: heb je deze al, dan een ander monster van dezelfde rarity en zone dat je nog
	-- niet hebt (kansen per rarity blijven gelijk). Dubbels pas als die rarity in deze zone compleet is.
	if (d.owned[name] or 0) > 0 then
		local rarity = Config.Monsters[name].rarity
		local fresh = {}
		for other, def in Config.Monsters do
			if def.zone == zoneId and def.rarity == rarity and not def.boss and (d.owned[other] or 0) == 0 then
				table.insert(fresh, other)
			end
		end
		if #fresh > 0 then
			table.sort(fresh)
			name = fresh[rng:NextInteger(1, #fresh)]
		end
	end
	local isNew = (d.owned[name] or 0) == 0
	d.owned[name] = (d.owned[name] or 0) + 1
	DataService.bump(player, "brewed")
	Badges.award(player, "FirstMonster")
	if isNew then
		local n = 0
		for _, c in d.owned do
			if c > 0 then
				n += 1
			end
		end
		Funnels.collection(player, n)
		if n >= 10 then
			Badges.award(player, "Collector")
		end
	end
	Net.get("BrewResult"):FireClient(player, name, Config.Monsters[name].rarity, isNew)
	DataService.sync(player)
	-- de reveal op de client duurt even; daarna transformeren
	task.delay(Config.Brew.revealSeconds, function()
		if player.Parent then
			MonsterService.equip(player, name)
		end
		busy[player] = nil
	end)
	return true, name
end

local function addPrompt(parent: Instance, zoneId: string)
	local z = zoneDef(zoneId)
	if not z then
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "BrewPrompt"
	p.ActionText = "Brew potion"
	p.ObjectText = Format.short(z.potionPrice) .. " Candy"
	p.HoldDuration = 0 -- één keer drukken
	p.MaxActivationDistance = 16
	p.RequiresLineOfSight = false
	p.Parent = parent
	p.Triggered:Connect(function(player)
		local ok, why = PotionService.brew(player, zoneId)
		if not ok and why == "candy" then
			Net.get("BrewResult"):FireClient(player, nil, "NotEnough", false)
		end
	end)
end

function PotionService.init()
	Net.get("FreePotion").OnServerEvent:Connect(function(player)
		local d = DataService.get(player)
		if d and next(d.owned) == nil then
			PotionService.brew(player, "PumpkinTown", true)
		end
	end)
	-- ketels op andere eilanden: part met tag "ZoneCauldron" en attribuut Zone
	local CollectionService = game:GetService("CollectionService")
	local function hook(c: Instance)
		local zid = c:GetAttribute("Zone") :: string?
		if zid and not c:FindFirstChild("BrewPrompt") then
			addPrompt(c, zid)
		end
	end
	for _, c in CollectionService:GetTagged("ZoneCauldron") do
		hook(c)
	end
	CollectionService:GetInstanceAddedSignal("ZoneCauldron"):Connect(hook)
	task.spawn(function()
		local map = workspace:WaitForChild("PumpkinTown", 30)
		local props = map and map:WaitForChild("Props", 30)
		local cauldron = props and props:WaitForChild("BigGreenCauldron", 30)
		if cauldron then
			addPrompt(cauldron, "PumpkinTown")
		else
			warn("[PotionService] geen BigGreenCauldron in PumpkinTown.Props, geen brouwplek")
		end
	end)
end

return PotionService
