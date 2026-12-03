--!strict
-- Spelerdata: laden bij join, opslaan bij leave, autosave en bij afsluiten.
-- Valt terug op geheugen (zonder opslaan) als DataStore niet bereikbaar is, bv. in Studio zonder API-toegang.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)

export type Data = {
	candy: number,
	owned: { [string]: number }, -- monster -> aantal keer gekregen
	equipped: string?,
	zones: { [string]: boolean },
	swords: { [string]: boolean }, -- zwaarden die je hebt
	sword: string, -- zwaard in je hand
	pets: { [string]: number }, -- getemde wezens -> aantal
	pet: string?, -- huisdier dat meeloopt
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
			end
			return d
		end
		warn(("[DataService] laden mislukt (%d/3) voor %s: %s"):format(attempt, player.Name, tostring(result)))
		task.wait(1)
	end
	player:Kick("Je data kon niet geladen worden. Probeer het zo opnieuw.")
	return default()
end

local function save(player: Player)
	local d = profiles[player]
	if not d or not store then
		return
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
			}
		end)
	end)
	if not ok then
		warn("[DataService] opslaan mislukt voor " .. player.Name .. ": " .. tostring(err))
	end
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
		})
		player:SetAttribute("Candy", d.candy)
	end
end

function DataService.addCandy(player: Player, amount: number)
	local d = profiles[player]
	if not d then
		return
	end
	d.candy += amount
	player:SetAttribute("Candy", d.candy)
end

-- Betaal snoep; false als je te weinig hebt (er verandert dan niets).
function DataService.spendCandy(player: Player, amount: number): boolean
	local d = profiles[player]
	if not d or d.candy < amount then
		return false
	end
	d.candy -= amount
	player:SetAttribute("Candy", d.candy)
	return true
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
