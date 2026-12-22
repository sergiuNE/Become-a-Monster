--!strict
-- Spelerdata: laden bij join, opslaan bij leave, autosave en bij afsluiten.
-- Valt terug op geheugen (zonder opslaan) als DataStore niet bereikbaar is, bv. in Studio zonder API-toegang.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Funnels = require(script.Parent.Funnels)
local Badges = require(script.Parent.Badges)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Levels = require(ReplicatedStorage.Shared.Levels)

export type Data = {
	candy: number,
	owned: { [string]: number }, -- monster -> aantal keer gekregen
	equipped: string?,
	zones: { [string]: boolean },
	swords: { [string]: boolean }, -- zwaarden die je hebt
	sword: string, -- zwaard in je hand
	pets: { [string]: number }, -- getemde wezens -> aantal
	pet: string?, -- huisdier dat meeloopt
	stats: { [string]: number }, -- totalen: candy, defeated, brewed, tamed, spins
	today: { [string]: number }, -- dagtellers voor quests (day = dagnummer)
	claimedQuests: { [string]: boolean }, -- vandaag geclaimd
	lastDaily: number,
	dailyStreak: number,
	lastFreeSpin: number,
	freeUsed: number, -- gratis spins gebruikt in de huidige periode (Config.Spin.freePerCycle)
	extraSpins: number,
	boostUntil: number, -- 2x snoep tot (os.time)
	codes: { [string]: boolean },
	inviteBonus: boolean,
	invitesRewarded: number,
	receipts: { [string]: boolean }, -- verwerkte Robux-aankopen (PurchaseId), nooit dubbel geven
	goal: number, -- index in Config.Goals (volgend doel)
	starter: boolean, -- Starter Pack al gekregen
	luckyBrews: number, -- Lucky Potions nog te gebruiken
	xp: number, -- ervaring (zeemonsters verslaan)
	skins: { [string]: boolean }, -- verdiende skins (bv. haaien)
	home: boolean, -- eigen huis vrijgespeeld
	goalV: number, -- 2 = doelenlijst van 22 dec 2026 (twee doelen korter)
	lastChest: number, -- schatkist in de stad: laatst geopend (os.time)
	homeLast: number, -- laatste farm-opbrengst (os.time), voor snoep terwijl je weg was
	bosses: { [string]: boolean }, -- verslagen bazen (poortbazen openen het volgende eiland)
	farm: { [string]: any }, -- happyUntil = { [kind] = os.time }, levels = { [shopId] = niveau }
}

-- velden die gewoon 1-op-1 bewaard worden (naast candy/owned/... hieronder)
local EXTRA = {
	bosses = {},
	farm = {},
	home = false,
	homeLast = 0,
	xp = 0,
	skins = {},
	goal = 1,
	starter = false,
	luckyBrews = 0,
	stats = {},
	today = {},
	claimedQuests = {},
	lastDaily = 0,
	dailyStreak = 0,
	lastFreeSpin = 0,
	freeUsed = 0,
	extraSpins = 0,
	boostUntil = 0,
	codes = {},
	inviteBonus = false,
	invitesRewarded = 0,
	receipts = {},
	lastChest = 0,
	goalV = 1, -- versie van de doelenlijst (Config.Goals)
}

local DataService = {}
local profiles: { [Player]: Data } = {}
local store: DataStore? = nil

local function default(): Data
	return {
		candy = 0,
		owned = {},
		equipped = nil,
		zones = { PumpkinTown = true },
		swords = { WoodenSword = true },
		sword = "WoodenSword",
		pets = {},
		pet = nil,
		stats = {},
		today = {},
		claimedQuests = {},
		lastDaily = 0,
		dailyStreak = 0,
		lastFreeSpin = 0,
		freeUsed = 0,
		extraSpins = 0,
		boostUntil = 0,
		codes = {},
		inviteBonus = false,
		invitesRewarded = 0,
		goalV = 2,
		lastChest = 0,
		receipts = {},
		goal = 1,
		starter = false,
		luckyBrews = 0,
		xp = 0,
		skins = {},
		home = false,
		homeLast = 0,
		farm = {},
		bosses = {},
	}
end

local function key(player: Player): string
	return "p_" .. player.UserId
end

local function load(player: Player): Data
	if not store then
		return default()
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return (store :: DataStore):GetAsync(key(player))
		end)
		if ok then
			local d = default()
			if type(result) == "table" then
				d.candy = tonumber(result.candy) or 0
				d.owned = type(result.owned) == "table" and result.owned or {}
				d.equipped = type(result.equipped) == "string" and result.equipped or nil
				d.zones = type(result.zones) == "table" and result.zones or d.zones
				d.swords = type(result.swords) == "table" and result.swords or d.swords
				d.sword = type(result.sword) == "string" and result.sword or d.sword
				d.pets = type(result.pets) == "table" and result.pets or d.pets
				d.pet = type(result.pet) == "string" and result.pet or nil
				for k, v in EXTRA do
					if type(result[k]) == type(v) then
						(d :: any)[k] = result[k]
					end
				end
				-- oude doelenlijst: "Grab 100 candy" en "Bonk 7" zijn weg, dus alles erna schuift op
				if result.goalV ~= 2 then
					d.goalV = 2
					d.goal = if d.goal >= 7 then d.goal - 2 elseif d.goal >= 4 then 4 else d.goal
				end
			end
			return d
		end
		warn(("[DataService] laden mislukt (%d/3) voor %s: %s"):format(attempt, player.Name, tostring(result)))
		task.wait(1)
	end
	player:Kick("Je data kon niet geladen worden. Probeer het zo opnieuw.")
	return default()
end

local function save(player: Player): boolean
	if DataService.noSave then
		return true -- Studio-test (Debug "rookie"): niets van deze sessie bewaren
	end
	local d = profiles[player]
	if not d or not store then
		return store == nil -- zonder DataStore (Studio zonder API) is er niets te bewaren
	end
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(key(player), function()
			return {
				candy = d.candy,
				owned = d.owned,
				equipped = d.equipped,
				zones = d.zones,
				swords = d.swords,
				sword = d.sword,
				pets = d.pets,
				pet = d.pet,
				stats = d.stats,
				today = d.today,
				claimedQuests = d.claimedQuests,
				lastDaily = d.lastDaily,
				dailyStreak = d.dailyStreak,
				lastFreeSpin = d.lastFreeSpin,
				freeUsed = d.freeUsed,
				extraSpins = d.extraSpins,
				boostUntil = d.boostUntil,
				codes = d.codes,
				inviteBonus = d.inviteBonus,
				invitesRewarded = d.invitesRewarded,
				receipts = d.receipts,
				goal = d.goal,
				starter = d.starter,
				luckyBrews = d.luckyBrews,
				xp = d.xp,
				skins = d.skins,
				home = d.home,
				homeLast = d.homeLast,
				farm = d.farm,
				bosses = d.bosses,
				lastChest = d.lastChest,
				goalV = d.goalV,
			}
		end)
	end)
	if not ok then
		warn("[DataService] opslaan mislukt voor " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

-- Alleen voor Studio-tests: begin als nieuwe speler. Vanaf nu wordt deze sessie niets meer opgeslagen.
DataService.noSave = false
function DataService.testRookie(player: Player)
	DataService.noSave = true
	profiles[player] = default()
end

function DataService.get(player: Player): Data?
	return profiles[player]
end

function DataService.sync(player: Player)
	local d = profiles[player]
	if d then
		Net.get("StateSync"):FireClient(player, {
			candy = d.candy,
			owned = d.owned,
			equipped = d.equipped,
			sword = d.sword,
			swords = d.swords,
			pets = d.pets,
			pet = d.pet,
			extraSpins = d.extraSpins,
			lastFreeSpin = d.lastFreeSpin,
			freeUsed = d.freeUsed,
			lastDaily = d.lastDaily,
			dailyStreak = d.dailyStreak,
			boostUntil = d.boostUntil,
			today = d.today,
			claimedQuests = d.claimedQuests,
			stats = d.stats,
			goal = d.goal,
			serverTime = os.time(),
		})
		player:SetAttribute("Candy", d.candy)
		player:SetAttribute("HasHome", d.home == true) -- tutorial-hint naar Home pas als je er nog geen hebt
		player:SetAttribute("SwordId", d.sword)
		player:SetAttribute("XP", d.xp)
		player:SetAttribute("Level", Levels.levelFor(d.xp))
	end
end

-- Tel een statistiek op (totaal + vandaag). Dagtellers beginnen elke dag (UTC) op 0.
function DataService.bump(player: Player, stat: string, n: number?)
	local d = profiles[player]
	if not d then
		return
	end
	local day = os.time() // 86400
	if d.today.day ~= day then
		d.today = { day = day }
		d.claimedQuests = {}
	end
	d.stats[stat] = (d.stats[stat] or 0) + (n or 1)
	Funnels.stat(player, stat, d.stats[stat], n or 1)
	d.today[stat] = (d.today[stat] or 0) + (n or 1)
end

-- Ervaring erbij; zet XP en Level als attribuut (HUD leest ze). Geeft true terug bij een level-up.
function DataService.addXp(player: Player, amount: number): boolean
	local d = profiles[player]
	if not d then
		return false
	end
	local before = Levels.levelFor(d.xp)
	d.xp += math.max(0, math.floor(amount))
	local after = Levels.levelFor(d.xp)
	player:SetAttribute("XP", d.xp)
	player:SetAttribute("Level", after)
	return after > before
end

-- txType/sku voor Analytics (Economy): waar het snoep vandaan komt. Standaard "Gameplay".
-- snoep dat je zelf verdient (hier telt de eventbonus)
local EVENT_SKUS = { Pickup = true, Defeat = true, SeaMonster = true, AfkZone = true, Farm = true }
local eventRest: { [Player]: number } = {}

function DataService.addCandy(player: Player, amount: number, txType: string?, sku: string?)
	local d = profiles[player]
	if not d then
		return
	end
	-- Power Event: extra snoep op wat je zelf verdient. Met rest, anders levert 1 snoepje nooit iets extra op.
	if amount > 0 and sku and EVENT_SKUS[sku] and Config.eventActive(workspace:GetServerTimeNow()) then
		local extra = (eventRest[player] or 0) + amount * Config.Event.candyBonus
		local whole = math.floor(extra + 1e-6)
		eventRest[player] = extra - whole
		amount += whole
	end
	if amount > 0 then
		DataService.bump(player, "candy", amount)
	end
	d.candy += amount
	player:SetAttribute("Candy", d.candy)
	Funnels.candySource(player, amount, d.candy, txType or "Gameplay", sku)
end

-- Betaal snoep; false als je te weinig hebt (er verandert dan niets).
-- sku = waar het snoep aan opging (Analytics Economy); txType standaard "Shop".
function DataService.spendCandy(player: Player, amount: number, sku: string?, txType: string?): boolean
	local d = profiles[player]
	if not d or d.candy < amount then
		return false
	end
	d.candy -= amount
	player:SetAttribute("Candy", d.candy)
	Funnels.candySink(player, amount, d.candy, txType or "Shop", sku)
	return true
end

DataService.save = function(player: Player)
	task.spawn(save, player)
end

-- Wacht tot het echt bewaard is (voor Robux-aankopen: pas "granted" na een geslaagde opslag).
DataService.saveNow = function(player: Player): boolean
	return save(player)
end

DataService.loaded = Instance.new("BindableEvent") -- (player)

function DataService.init()
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(Config.Save.storeName)
	end)
	if ok then
		store = s
	else
		warn("[DataService] geen DataStore (" .. tostring(s) .. "), spelen zonder opslaan")
	end

	Net.get("StateRequest").OnServerEvent:Connect(function(player)
		DataService.sync(player)
	end)
	local function onJoin(player: Player)
		local d = load(player)
		if player.Parent then
			profiles[player] = d
			Funnels.onboarding(player, "Joined")
			Badges.award(player, "Welcome")
			DataService.sync(player)
			DataService.loaded:Fire(player)
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		Funnels.forget(player)
		Badges.forget(player)
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			task.spawn(save, p)
		end
		task.wait(2)
	end)
	task.spawn(function()
		while true do
			task.wait(Config.Save.autosaveSeconds)
			for _, p in Players:GetPlayers() do
				task.spawn(save, p)
			end
		end
	end)
end

return DataService
