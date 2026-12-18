--!strict
-- Robux-passes (Config.Passes) en het Lucky Potion-product.
-- Bezit wordt bij het joinen en na elke aankoop gecontroleerd; het effect staat als attribuut op de speler
-- (PassCandyMult, SpeedMult, DamageMult, MagnetMult) en wordt gebruikt door Candy/Creature/MonsterService.
-- Gemak, geen pay-to-win: geen exclusieve monsters, kansen blijven dezelfde.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local MonsterService = require(script.Parent.MonsterService)
local MonetizationService = require(script.Parent.MonetizationService)

local PassService = {}

local function owns(player: Player, id: number): boolean
	if id <= 0 then
		return false
	end
	local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
	return ok and has == true
end

function PassService.apply(player: Player)
	for _, p in Config.Passes do
		local has = owns(player, p.gamePassId)
		player:SetAttribute(p.attr, if has then p.mult else nil)
		player:SetAttribute("Pass_" .. p.id, has or nil)
	end
	MonsterService.refreshPower(player)
end

function PassService.init()
	Players.PlayerAdded:Connect(function(p)
		task.spawn(PassService.apply, p)
		p.CharacterAdded:Connect(function()
			task.wait(0.5)
			MonsterService.refreshPower(p)
		end)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(PassService.apply, p)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _id, bought)
		if bought then
			PassService.apply(player)
			Net.get("Notify"):FireClient(player, "Thank you! Your boost is on.", "good")
		end
	end)
	-- Lucky Potion (developer product): veilig via MonetizationService (receipts + saveNow)
	MonetizationService.register(Config.LuckyPotion.productId, function(player)
		local d = DataService.get(player)
		if d then
			d.luckyBrews += 1
			player:SetAttribute("LuckyBrews", d.luckyBrews)
			Net.get("Notify"):FireClient(player, "Lucky Boost ready! Your next brew rolls 3 times.", "good")
		end
	end)
	Net.get("BuyLuckyPotion").OnServerEvent:Connect(function(player)
		-- betaalde kans (3 keer rollen): net als de Lucky Spin geblokkeerd waar dat niet mag (bv. jonge spelers, BE/NL)
		if player:GetAttribute("PaidSpinsBlocked") ~= false then
			Net.get("Notify"):FireClient(player, "Lucky Boost is not available for your account.", "warn")
			return
		end
		local id = Config.LuckyPotion.productId
		if id <= 0 then
			Net.get("Notify"):FireClient(player, "Lucky Boost is coming soon!", "warn")
			return
		end
		MarketplaceService:PromptProductPurchase(player, id)
	end)
	DataService.loaded.Event:Connect(function(player: Player)
		local d = DataService.get(player)
		player:SetAttribute("LuckyBrews", d and d.luckyBrews or 0)
	end)
end

return PassService
