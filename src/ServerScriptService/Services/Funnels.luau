--!strict
-- Funnels voor Roblox Analytics (Creator Hub > Analytics > Funnels). Alleen loggen, nooit gameplay.
--   Onboarding (eerste sessie, Roblox telt elke stap één keer per speler):
--     1 Joined  2 FirstCandy  3 FirstBonk  4 FirstPotion  5 TutorialDone
--     6 FirstSword  7 FirstBoss  8 SecondIsland
--   "Goals": elk doel uit Config.Goals als stap (waar haken spelers af?).
--   "Islands": welk eiland je opent (stap = volgorde in Config.Zones).
--   "Bosses": welke poortbaas je verslaat (stap = eiland van die baas).
--   "Collection": hoeveel verschillende monsters je hebt (1, 3, 5, 10, 20, 30, 40, 54).
--   "Session": hoe lang een sessie duurt (1, 3, 5, 10, 15, 20, 30, 45, 60 minuten).
--   "Home": huis gekocht, eerste keer voeren, name tag.
--   "Purchase_<product>": koopvenster gezien -> echt gekocht (per developer product en pass).
--   Losse events: AfkPayout, BackToMe (Custom Events in Analytics).
-- Geen requires van andere services, zodat iedereen dit mag requiren zonder kringverwijzing.

local AnalyticsService = game:GetService("AnalyticsService")

local Funnels = {}

local ONBOARDING = {
	Joined = 1,
	FirstCandy = 2,
	FirstBonk = 3,
	FirstPotion = 4,
	TutorialDone = 5,
	FirstSword = 6,
	FirstBoss = 7,
	SecondIsland = 8,
}

local COLLECTION = { 1, 3, 5, 10, 20, 30, 40, 54 }
local SESSION_MINUTES = { 1, 3, 5, 10, 15, 20, 30, 45, 60 }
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
		AnalyticsService:LogFunnelStepEvent(player, funnel, nil, step, name)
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

-- Koopvenster: stap 1 gezien, stap 2 gekocht, met een eigen sessie-id per venster.
function Funnels.purchase(player: Player, product: string, bought: boolean)
	local id = player.UserId .. "-" .. product .. "-" .. os.time()
	safe(function()
		AnalyticsService:LogFunnelStepEvent(player, "Purchase_" .. product, id, 1, "Prompted")
		if bought then
			AnalyticsService:LogFunnelStepEvent(player, "Purchase_" .. product, id, 2, "Bought")
		end
	end)
end

function Funnels.event(player: Player, name: string, value: number?)
	safe(function()
		AnalyticsService:LogCustomEvent(player, name, value or 1)
	end)
end

-- Speeltijd: stappen op vaste minuten zolang de speler blijft.
function Funnels.session(player: Player)
	task.spawn(function()
		local start = os.clock()
		for i, m in SESSION_MINUTES do
			while player.Parent and os.clock() - start < m * 60 do
				task.wait(5)
			end
			if not player.Parent then
				return
			end
			once(player, "Session", i, m .. " min")
		end
	end)
end

function Funnels.forget(player: Player)
	sent[player] = nil
end

return Funnels
