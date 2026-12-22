--!strict
-- Alle RemoteEvents van de game, op een plek. De server maakt ze, de client wacht erop.
-- Richting staat erbij: S->C = server naar client, C->S = client naar server (altijd valideren).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"StateSync", -- S->C (state) volledige spelerstaat: candy, owned, equipped
	"CandyPop", -- S->C (position, amount) snoep opgepakt, voor het effect
	"BrewResult", -- S->C (monsterName, rarity, isNew) uitkomst van een drankje
	"BuyLuckyPotion", -- C->S () vraag de Robux-aankoop van een Lucky Potion
	"TutorialDone", -- C->S () tutorial klaar: eenmalig Starter Pack (server checkt)
	"ZoneUnlocked", -- S->C (zoneId) nieuwe zone vrij: groot scherm + pijlen
	"EquipRequest", -- C->S (monsterName) wissel naar een monster dat je hebt
	"BackToMe", -- C->S () geen monster meer: terug naar je eigen avatar
	"AfkPaid", -- S->C (amount) snoep van de AFK-zone
	"SwingRequest", -- C->S () ik zwaai mijn zwaard; de server zoekt zelf wat raak is
	"Swing", -- S->C (player) iemand zwaaide, voor de animatie bij anderen
	"CreatureHit", -- S->C (model, damage, hpFraction, attacker) voor flits, cijfer en schok
	"CreatureDefeated", -- S->C (position, kind, color, attacker) poef, sterren, confetti
	"PowerBoost", -- S->C (power, seconds) je kreeg een kracht van een krachtbol
	"Tamed", -- S->C (kind) je hebt een wezen getemd
	"ShopResult", -- S->C (ok, swordName, price) uitkomst van een zwaard-upgrade of -aankoop
	"StateRequest", -- C->S () stuur mijn staat opnieuw (UI die later laadt)
	"ClaimDaily", -- C->S () dagelijkse beloning
	"ClaimPlaytime", -- C->S (index) playtime-cadeau (server checkt de speeltijd)
	"Spin", -- C->S () draai het rad
	"BuySuperSpin", -- C->S () vraag de Robux-aankoop van een Super Spin
	"SpinResult", -- S->C (index, text) welk vak; de prijs is al opgeslagen
	"RedeemCode", -- C->S (code)
	"CodeResult", -- S->C (ok, text)
	"ClaimQuest", -- C->S (questId)
	"RequestLeaderboard", -- C->S ()
	"LeaderboardData", -- S->C ({ [boardId] = { {name, value} } })
	"Notify", -- S->C (text, kind) korte melding
	"RewardBurst", -- S->C ({ title, items }) groot beloningsscherm
	"BuySword", -- C->S (swordId) koop dit zwaard met snoep, of trek het aan als je het al hebt
	"BuyRobuxSword", -- C->S (swordId) vraag de Robux-aankoop van een premium zwaard
	"HomeRequest", -- C->S (action) "go" = naar mijn huis, "buy" = huis kopen, "back" = terug naar de stad
	"HomeState", -- S->C (info) { unlocked, price, have, need } voor het koopscherm
	"FarmAction", -- C->S (action, arg) "feed"/"pet" (kind) of "buy" (shopId); server checkt alles
	"FarmName", -- C->S (kind, name) name tag voor een farmdier; server filtert en laat betalen
	"FarmState", -- S->C ({ levels }) niveaus van de Farm Shop-upgrades
	"Travel", -- C->S (zoneId) snel reizen naar een eiland dat je hebt (server checkt)
	"BossSlam", -- S->C (groundPos) baas stampt: sta je in de cirkel, dan duw je jezelf weg
	"GoTo", -- C->S (kind, id) GO-knop van de doelbalk: naar baas/poort/ketel (server checkt eilanden)
	"FreePotion", -- C->S () gratis eerste drankje (server checkt: alleen zonder monsters)
	"ChestOpened", -- S->C (position, amount, jackpot) kist open: snoep vliegt eruit
	"BuyZone", -- C->S (zoneId, go) eiland openen met snoep (server checkt alles); go = meteen erheen
}

local Net = {}
local folder: Folder

if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, n in NAMES do
		if not folder:FindFirstChild(n) then
			local e = Instance.new("RemoteEvent")
			e.Name = n
			e.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Net.get(name: string): RemoteEvent
	assert(table.find(NAMES, name), "onbekende remote: " .. name)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Net
