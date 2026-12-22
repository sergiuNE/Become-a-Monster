--!strict
-- Funnels voor Roblox Analytics (Creator Hub > Analytics > Funnels). Alleen loggen, nooit gameplay.
--   Onboarding (eerste sessie, Roblox telt elke stap één keer per speler):
--     1 Joined  2 FirstPotion  3 FirstCandy  4 FirstBonk  5 TutorialDone
--     6 FirstSword  7 FirstBoss  8 SecondIsland
--   "Goals": elk doel uit Config.Goals als stap (waar haken spelers af?).
--   "Islands": welk eiland je opent (stap = volgorde in Config.Zones).
--   "Bosses": welke poortbaas je verslaat (stap = eiland van die baas).
--   "Collection": hoeveel verschillende monsters je hebt (1, 3, 5, 10, 20, 30, 40, 54).
--   "Home": huis gekocht, eerste keer voeren, name tag.
--   "Purchase": koopvenster gezien -> echt gekocht; welk product staat in CustomField01.
--   Economy: snoep als currency "Candy". Uitgaven meteen (sku = wat je kocht), inkomsten per soort
--   gebundeld en elke minuut verstuurd (snoep oprapen gebeurt te vaak voor de limiet van Roblox).
--   Max 10 funnels per game: Onboarding + Goals, Islands, Bosses, Collection, Home, Purchase = 7.
--   Sessieduur en joins meet Roblox zelf (Engagement), daar loggen we niets voor.
--   Losse events: AfkPayout, BackToMe (Custom Events in Analytics).
-- Geen requires van andere services, zodat iedereen dit mag requiren zonder kringverwijzing.

local AnalyticsService = game:GetService("AnalyticsService")

local Funnels = {}

local ONBOARDING = {
	Joined = 1,
	FirstPotion = 2, -- sinds 22 dec 2026: gratis drankje eerst
	FirstCandy = 3,
	FirstBonk = 4,
	TutorialDone = 5,
	FirstSword = 6,
	FirstBoss = 7,
	SecondIsland = 8,
}

local COLLECTION = { 1, 3, 5, 10, 20, 30, 40, 54 }
local HOME = { HomeBought = 1, FirstFeed = 2, NameTag = 3 }

local sent: { [Player]: { [string]: boolean } } = {}

local function safe(fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn("[Funnels] " .. tostring(err))
	end
end

-- Stap van de onboarding-funnel; per sessie maar één keer per stap verstuurd.
function Funnels.onboarding(player: Player, stepName: string)
	local step = ONBOARDING[stepName]
	if not step then
		return
	end
	sent[player] = sent[player] or {}
	if sent[player][stepName] then
		return
	end
	sent[player][stepName] = true
	safe(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, stepName)
	end)
end

-- Doel gehaald: stap in de "Goals"-funnel (index = volgorde in Config.Goals).
function Funnels.goal(player: Player, index: number, text: string)
	safe(function()
		AnalyticsService:LogFunnelStepEvent(player, "Goals", nil, index, text)
	end)
end

-- Eerste keer dat een teller boven nul komt (DataService.bump roept dit aan).
function Funnels.stat(player: Player, stat: string, value: number, added: number)
	if value - added > 0 then
		return -- niet de eerste keer
	end
	if stat == "candy" then
		Funnels.onboarding(player, "FirstCandy")
	elseif stat == "defeated" then
		Funnels.onboarding(player, "FirstBonk")
	elseif stat == "brewed" then
		Funnels.onboarding(player, "FirstPotion")
	end
end

-- Een stap van een gewone funnel, één keer per sessie.
local function once(player: Player, funnel: string, step: number, name: string)
	sent[player] = sent[player] or {}
	local key = funnel .. "#" .. step
	if sent[player][key] then
		return
	end
	sent[player][key] = true
	safe(function()
		-- deze funnels gebeuren één keer per speler: de speler is de sessie
		AnalyticsService:LogFunnelStepEvent(player, funnel, tostring(player.UserId), step, name)
	end)
end

function Funnels.island(player: Player, index: number, zoneId: string)
	once(player, "Islands", index, zoneId)
end

function Funnels.boss(player: Player, index: number, boss: string)
	once(player, "Bosses", index, boss)
end

-- aantal verschillende monsters: alle drempels tot en met dit aantal
function Funnels.collection(player: Player, count: number)
	for i, need in COLLECTION do
		if count >= need then
			once(player, "Collection", i, need .. " monsters")
		end
	end
end

function Funnels.home(player: Player, stepName: string)
	local step = HOME[stepName]
	if step then
		once(player, "Home", step, stepName)
	end
end

-- Koopvenster: stap 1 gezien, stap 2 gekocht. Eén funnel, het product als custom field.
local purchaseCount = 0
function Funnels.purchase(player: Player, product: string, bought: boolean)
	purchaseCount += 1
	local id = player.UserId .. "-" .. os.time() .. "-" .. purchaseCount
	local fields = { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "Product - " .. product }
	safe(function()
		AnalyticsService:LogFunnelStepEvent(player, "Purchase", id, 1, "Prompted", fields)
		if bought then
			AnalyticsService:LogFunnelStepEvent(player, "Purchase", id, 2, "Bought", fields)
		end
	end)
end

-- ---------- economy: snoep ----------
local CURRENCY = "Candy"
-- gebundelde inkomsten: player -> "type|sku" -> { amount, balance }
local pending: { [Player]: { [string]: { amount: number, balance: number } } } = {}

function Funnels.candySource(player: Player, amount: number, balance: number, txType: string, sku: string?)
	if amount <= 0 then
		return
	end
	pending[player] = pending[player] or {}
	local key = txType .. "|" .. (sku or "")
	local e = pending[player][key]
	if e then
		e.amount += amount
		e.balance = balance
	else
		pending[player][key] = { amount = amount, balance = balance }
	end
end

function Funnels.candySink(player: Player, amount: number, balance: number, txType: string, sku: string?)
	if amount <= 0 then
		return
	end
	safe(function()
		AnalyticsService:LogEconomyEvent(
			player,
			Enum.AnalyticsEconomyFlowType.Sink,
			CURRENCY,
			amount,
			balance,
			txType,
			sku
		)
	end)
end

local function flush(player: Player)
	local list = pending[player]
	pending[player] = nil
	if not list then
		return
	end
	for key, e in list do
		local txType, sku = string.match(key, "^(.-)|(.*)$")
		safe(function()
			AnalyticsService:LogEconomyEvent(
				player,
				Enum.AnalyticsEconomyFlowType.Source,
				CURRENCY,
				e.amount,
				e.balance,
				txType or "Gameplay",
				if sku and sku ~= "" then sku else nil
			)
		end)
	end
end

task.spawn(function()
	while true do
		task.wait(60)
		for player in pending do
			flush(player)
		end
	end
end)

function Funnels.event(player: Player, name: string, value: number?)
	safe(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

function Funnels.forget(player: Player)
	flush(player)
	sent[player] = nil
end

return Funnels
