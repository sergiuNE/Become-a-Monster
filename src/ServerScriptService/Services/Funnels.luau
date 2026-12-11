--!strict
-- Funnels voor Roblox Analytics (Creator Hub > Analytics > Funnels). Alleen loggen, nooit gameplay.
--   Onboarding (eerste sessie, Roblox telt elke stap één keer per speler):
--     1 Joined  2 FirstCandy  3 FirstBonk  4 FirstPotion  5 TutorialDone
--     6 FirstSword  7 FirstBoss  8 SecondIsland
--   "Goals": elk doel uit Config.Goals als stap (waar haken spelers af?).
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

function Funnels.forget(player: Player)
	sent[player] = nil
end

return Funnels
