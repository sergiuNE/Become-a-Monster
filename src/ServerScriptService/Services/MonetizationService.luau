--!strict
-- Robux-aankopen (overgenomen van Prison Overdrive): één ProcessReceipt voor de hele game.
-- Veilig bij wegvallen (TikTok-tip "leave halfway through a purchase"):
--   * elke PurchaseId wordt maar één keer gegeven (data.receipts)
--   * pas "PurchaseGranted" na een geslaagde opslag; lukt dat niet of is de speler weg,
--     dan "NotProcessedYet" en Roblox probeert het opnieuw bij de volgende join.
-- Betaald geluk (Super Spin) alleen als PolicyService het toestaat; de kansen staan op het scherm.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(script.Parent.DataService)
local RewardsService = require(script.Parent.RewardsService)
local Funnels = require(script.Parent.Funnels)

local MonetizationService = {}
local handlers: { [number]: (Player) -> () } = {}
local lastPrompt: { [Player]: number } = {}

function MonetizationService.register(productId: number, fn: (Player) -> ())
	if productId and productId > 0 then
		handlers[productId] = fn
	end
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local d = player and DataService.get(player)
	if not player or not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local key = tostring(info.PurchaseId)
	if d.receipts[key] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- al gegeven
	end
	local fn = handlers[info.ProductId]
	if not fn then
		warn("[Monetization] onbekend product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, err = pcall(fn, player)
	if not ok then
		warn("[Monetization] geven mislukt: " .. tostring(err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	d.receipts[key] = true
	if not DataService.saveNow(player) then
		-- niet bewaard: niet bevestigen, Roblox probeert opnieuw (receipt staat al in het geheugen)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function checkPolicy(player: Player)
	if game:GetService("RunService"):IsStudio() then
		player:SetAttribute("PaidSpinsBlocked", false) -- Studio geeft geen policy; testen moet kunnen
		return
	end
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	-- bij twijfel geblokkeerd
	player:SetAttribute("PaidSpinsBlocked", not (ok and info and info.ArePaidRandomItemsRestricted == false))
end

function MonetizationService.init()
	MarketplaceService.ProcessReceipt = processReceipt
	-- funnels: koopvenster gezien -> gekocht, per product en per pass (namen uit Config)
	local names: { [number]: string } = {
		[Config.SuperSpin.productId] = "LuckySpin",
		[Config.LuckyPotion.productId] = "LuckyBoost",
		[Config.Farm.nameTag.productId] = "NameTag",
	}
	for _, sw in Config.Swords do
		if sw.productId and sw.productId > 0 then
			names[sw.productId] = sw.id
		end
	end
	local passNames: { [number]: string } = {}
	for _, ps in Config.Passes do
		passNames[ps.gamePassId] = ps.id
	end
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
		local p = Players:GetPlayerByUserId(userId)
		if p and names[productId] then
			Funnels.purchase(p, names[productId], bought)
		end
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(p, passId, bought)
		if passNames[passId] then
			Funnels.purchase(p, passNames[passId], bought)
		end
	end)
	-- Super Spin: draai het superwiel en toon het resultaat op de client
	MonetizationService.register(Config.SuperSpin.productId, function(player)
		local index, text = RewardsService.superSpin(player)
		if index then
			Net.get("SpinResult"):FireClient(player, index, text, "super")
		end
	end)
	Net.get("BuySuperSpin").OnServerEvent:Connect(function(player)
		if os.clock() - (lastPrompt[player] or 0) < 1 then
			return
		end
		lastPrompt[player] = os.clock()
		if player:GetAttribute("PaidSpinsBlocked") ~= false then
			Net.get("Notify"):FireClient(player, "Lucky Spin is not available for your account.", "warn")
			return
		end
		local id = Config.SuperSpin.productId
		if not id or id <= 0 then
			Net.get("Notify"):FireClient(player, "Lucky Spin is coming soon!", "warn")
			return
		end
		MarketplaceService:PromptProductPurchase(player, id)
	end)
	-- Premium zwaarden (Robux): na de aankoop krijg je het zwaard en trek je het meteen aan
	local SwordService = require(script.Parent.SwordService)
	for _, sw in Config.Swords do
		if sw.robux then
			MonetizationService.register(sw.productId or 0, function(player)
				SwordService.grant(player, sw.id)
				Net.get("ShopResult"):FireClient(player, true, sw.name, nil)
			end)
		end
	end
	Net.get("BuyRobuxSword").OnServerEvent:Connect(function(player, id)
		if typeof(id) ~= "string" or os.clock() - (lastPrompt[player] or 0) < 1 then
			return
		end
		lastPrompt[player] = os.clock()
		for _, sw in Config.Swords do
			if sw.id == id and sw.robux then
				if not sw.productId or sw.productId <= 0 then
					Net.get("Notify"):FireClient(player, sw.name .. " is coming soon!", "warn")
					return
				end
				MarketplaceService:PromptProductPurchase(player, sw.productId)
				return
			end
		end
	end)
	Players.PlayerAdded:Connect(function(p)
		task.spawn(checkPolicy, p)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(checkPolicy, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastPrompt[p] = nil
	end)
end

return MonetizationService
