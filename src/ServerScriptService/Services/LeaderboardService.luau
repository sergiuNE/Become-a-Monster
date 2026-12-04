--!strict
-- Ranglijsten met OrderedDataStores (overgenomen van Prison Overdrive). De server schrijft, de client vraagt alleen.
--   candy    = al het snoep dat je ooit verzamelde (stats.candy)
--   monsters = hoeveel verschillende monsters je hebt
-- In Studio werkt dit alleen met "Studio-toegang tot API-services" aan.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

local LeaderboardService = {}
local stores: { [string]: OrderedDataStore } = {}
local cache: { [string]: { { name: string, value: number } } } = {}
local names: { [number]: string } = {}
local lastWritten: { [Player]: { [string]: number } } = {}
local lastRequest: { [Player]: number } = {}
local warned = false

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		names[userId] = if ok and n then n else ("Player" .. userId)
	end
	return names[userId]
end

local function valueOf(player: Player, id: string): number?
	local d = DataService.get(player)
	if not d then
		return nil
	end
	if id == "candy" then
		return math.floor(d.stats.candy or 0)
	end
	local n = 0
	for _, c in d.owned do
		if c > 0 then
			n += 1
		end
	end
	return n
end

local function writeOne(player: Player, id: string)
	local v = valueOf(player, id)
	if not v then
		return
	end
	lastWritten[player] = lastWritten[player] or {}
	if lastWritten[player][id] == v then
		return
	end
	local ok, err = pcall(function()
		stores[id]:SetAsync(tostring(player.UserId), v)
	end)
	if ok then
		lastWritten[player][id] = v
	elseif not warned then
		warned = true
		warn("[Leaderboard] schrijven mislukt: " .. tostring(err))
	end
end

local function refresh()
	for _, b in Config.Leaderboards do
		local ok, pages = pcall(function()
			return stores[b.id]:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			local list = {}
			for _, e in pages:GetCurrentPage() do
				local uid = tonumber(e.key)
				if uid then
					table.insert(list, { name = nameOf(uid), value = e.value })
				end
			end
			cache[b.id] = list
		end
		task.wait(1)
	end
end

function LeaderboardService.init()
	for _, b in Config.Leaderboards do
		stores[b.id] = DataStoreService:GetOrderedDataStore(b.store)
	end
	Net.get("RequestLeaderboard").OnServerEvent:Connect(function(player)
		if os.clock() - (lastRequest[player] or 0) < 2 then
			return
		end
		lastRequest[player] = os.clock()
		-- eigen waarde meteen meesturen, ook als de lijst nog leeg is
		local mine = {}
		for _, b in Config.Leaderboards do
			mine[b.id] = valueOf(player, b.id)
		end
		Net.get("LeaderboardData"):FireClient(player, cache, mine)
	end)
	Players.PlayerRemoving:Connect(function(p)
		for _, b in Config.Leaderboards do
			writeOne(p, b.id)
		end
		lastWritten[p] = nil
		lastRequest[p] = nil
	end)
	task.spawn(function()
		task.wait(8)
		while true do
			for _, p in Players:GetPlayers() do
				for _, b in Config.Leaderboards do
					writeOne(p, b.id)
					task.wait(0.2)
				end
			end
			refresh()
			task.wait(75)
		end
	end)
end

return LeaderboardService
