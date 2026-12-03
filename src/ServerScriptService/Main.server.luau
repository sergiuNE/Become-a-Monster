-- Start alle services in de juiste volgorde.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Shared.Net) -- maakt de RemoteEvents

local Services = script.Parent.Services
local order = { "DataService", "MonsterService", "CandyService", "PotionService" }
for _, name in order do
	local ok, err = pcall(function()
		require(Services[name]).init()
	end)
	if not ok then
		warn(("[Main] %s.init faalde: %s"):format(name, tostring(err)))
	end
end
-- Alleen in Studio: debug-haak voor tests via de MCP (ServerStorage.Debug:Invoke(cmd, ...)).
if game:GetService("RunService"):IsStudio() then
	local bf = Instance.new("BindableFunction")
	bf.Name = "Debug"
	bf.OnInvoke = function(cmd: string, ...)
		local Players = game:GetService("Players")
		local p = Players:GetPlayers()[1]
		local DataService = require(Services.DataService)
		if not p then
			return "geen speler"
		end
		if cmd == "candy" then
			DataService.addCandy(p, (...) or 100)
			return p:GetAttribute("Candy")
		elseif cmd == "brew" then
			return require(Services.PotionService).brew(p, (...) or "PumpkinTown")
		elseif cmd == "equip" then
			return require(Services.MonsterService).equip(p, ...)
		elseif cmd == "state" then
			local d = DataService.get(p)
			return game:GetService("HttpService"):JSONEncode(d or {})
		end
		return "onbekend commando"
	end
	bf.Parent = game:GetService("ServerStorage")
end
print("[BecomeAMonster] server build 2026-12-03 kernlus v1")
