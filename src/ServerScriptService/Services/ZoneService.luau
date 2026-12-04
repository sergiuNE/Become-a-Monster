--!strict
-- Zones vrijgeven: zodra je snoep de unlockPrice van de volgende zone haalt (en die map bestaat),
-- komt de zone vrij. De server zet het in de data, bewaart meteen en stuurt ZoneUnlocked
-- (groot scherm + pijlen op de grond naar de nieuwe zone).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)

local ZoneService = {}

function ZoneService.check(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	for _, z in Config.Zones do
		if z.mapReady and not d.zones[z.id] and d.candy >= z.unlockPrice then
			d.zones[z.id] = true
			DataService.sync(player)
			DataService.save(player)
			Net.get("ZoneUnlocked"):FireClient(player, z.id)
		end
	end
end

function ZoneService.init()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in Players:GetPlayers() do
				ZoneService.check(p)
			end
		end
	end)
end

return ZoneService
