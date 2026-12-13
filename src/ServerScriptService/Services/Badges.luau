--!strict
-- Badges (Creator Hub > Badges). Ids staan in Config.Badges; 0 = nog niet aangemaakt, dan gebeurt er niets.
-- Elke badge wordt per sessie hooguit één keer geprobeerd. Geen requires van andere services.

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Badges = {}

local tried: { [Player]: { [string]: boolean } } = {}

function Badges.award(player: Player, key: string)
	local id = Config.Badges[key]
	if not id or id == 0 then
		return
	end
	tried[player] = tried[player] or {}
	if tried[player][key] then
		return
	end
	tried[player][key] = true
	task.spawn(function()
		local ok, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, id)
		if ok and not has then
			local okAward, err = pcall(BadgeService.AwardBadge, BadgeService, player.UserId, id)
			if not okAward then
				warn("[Badges] " .. key .. ": " .. tostring(err))
			end
		end
	end)
end

function Badges.forget(player: Player)
	tried[player] = nil
end

return Badges
