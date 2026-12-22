-- Start alle services in de juiste volgorde.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Shared.Net) -- maakt de RemoteEvents

local Services = script.Parent.Services
local order = {
	"DataService",
	"MonsterService",
	"CandyService",
	"PotionService",
	"CreatureService",
	"PetService",
	"SwordService",
	"RewardsService",
	"LeaderboardService",
	"MonetizationService",
	"ZoneService",
	"WeatherService",
	"GoalService",
	"PassService",
	"SeaMonsterService",
	"HomeService",
	"AfkService",
	"ChestService",
}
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
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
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
		elseif cmd == "give" then
			-- Studio-test: geef een monster en trek het aan.
			local name = ...
			local d = DataService.get(p)
			if not d or not require(game:GetService("ReplicatedStorage").Shared.Config).Monsters[name] then
				return "onbekend monster"
			end
			d.owned[name] = (d.owned[name] or 0) + 1
			return require(Services.MonsterService).equip(p, name)
		elseif cmd == "resetrewards" then
			-- Studio-test: daily en gratis spin weer beschikbaar
			local d = DataService.get(p)
			if d then
				d.lastDaily = 0
				d.lastFreeSpin = 0
				DataService.sync(p)
			end
			return "ok"
		elseif cmd == "weather" then
			-- Studio-test: zet het weer meteen (Clear, Rain, Storm, Fog)
			require(Services.WeatherService).set((...) or "Rain")
			return workspace:GetAttribute("Weather")
		elseif cmd == "lightning" then
			workspace:SetAttribute("Lightning", ((workspace:GetAttribute("Lightning") :: number?) or 0) + 1)
			return "flash"
		elseif cmd == "newplayer" then
			-- Studio-test: data terug naar een nieuwe speler (houdt het huis), om de hele game uit te spelen
			local d = DataService.get(p)
			if d then
				d.candy, d.owned, d.stats, d.goal = 0, {}, {}, 1
				d.zones, d.bosses = { PumpkinTown = true }, {}
				d.swords, d.sword = { WoodenSword = true }, "WoodenSword"
				p:SetAttribute("Candy", 0)
				for k in p:GetAttributes() do
					if
						(string.sub(k, 1, 5) == "Zone_" and k ~= "Zone_PumpkinTown")
						or string.sub(k, 1, 5) == "Boss_"
					then
						p:SetAttribute(k, nil)
					end
				end
				DataService.sync(p)
			end
			return "new"
		elseif cmd == "rookie" then
			-- Studio-test: speel als echte nieuwe speler, zonder je eigen data te raken (er wordt niets bewaard)
			DataService.testRookie(p)
			for k in p:GetAttributes() do
				p:SetAttribute(k, nil)
			end
			p:SetAttribute("Zone_PumpkinTown", true)
			p:LoadCharacter()
			task.wait(1)
			DataService.sync(p)
			p:SetAttribute("TutorialStep", nil)
			p:SetAttribute("RookieTest", os.clock())
			return "rookie"
		elseif cmd == "unlockall" then
			-- Studio: alles vrij voor de eigenaar (alle monsters, eilanden, bazen, zwaarden, huis)
			local d = DataService.get(p)
			if not d then
				return "geen data"
			end
			for name in Config.Monsters do
				d.owned[name] = math.max(d.owned[name] or 0, 1)
			end
			d.bosses = d.bosses or {}
			for _, z in Config.Zones do
				d.zones[z.id] = true
				p:SetAttribute("Zone_" .. z.id, true)
				if z.boss then
					d.bosses[z.boss] = true
					p:SetAttribute("Boss_" .. z.boss, true)
				end
			end
			for _, sw in Config.Swords do
				d.swords[sw.id] = true
			end
			d.home = true
			DataService.sync(p)
			DataService.save(p)
			return "unlocked"
		elseif cmd == "buysword" then
			return tostring((require(Services.SwordService).buy(p, (...) or "CandyCane")))
		elseif cmd == "goal" then
			-- Studio-test: zet het volgende doel (index in Config.Goals); "lockzones" zet eilanden en bazen terug
			local d = DataService.get(p)
			local n, extra = ...
			if d then
				d.goal = tonumber(n) or d.goal
				if extra == "lockzones" then
					d.zones = { PumpkinTown = true }
					d.bosses = {}
				end
			end
			return "goal " .. tostring(d and d.goal)
		elseif cmd == "buyzone" then
			-- Studio-test: echte koopregels van een eiland (prijs, vorige zone, poortbaas)
			require(Services.ZoneService).buy(p, (...) or "CrystalCaves")
			local d = DataService.get(p)
			return tostring(d and d.zones[(...) or "CrystalCaves"])
		elseif cmd == "zone" then
			-- Studio-test: toon het unlock-scherm van een zone (geeft de zone niet echt vrij)
			require(game:GetService("ReplicatedStorage").Shared.Net)
				.get("ZoneUnlocked")
				:FireClient(p, (...) or "CrystalCaves")
			return "ok"
		elseif cmd == "superspin" then
			-- Studio-test zonder Robux: wat een gekochte Super Spin doet
			local i, text = require(Services.RewardsService).superSpin(p)
			if i then
				require(game:GetService("ReplicatedStorage").Shared.Net)
					.get("SpinResult")
					:FireClient(p, i, text, "super")
			end
			return tostring(text)
		elseif cmd == "swing" then
			return require(Services.CreatureService).swing(p)
		elseif cmd == "upgrade" then
			return require(Services.SwordService).upgrade(p)
		elseif cmd == "face" then
			-- Zet de speler vlak voor het dichtstbijzijnde wezen, ernaar kijkend.
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local m = hrp and require(Services.CreatureService).nearest(hrp.Position)
			if not (hrp and m and m.PrimaryPart) then
				return "geen wezen"
			end
			local t = m.PrimaryPart.Position
			local from = t + Vector3.new(0, 1, 6)
			hrp.CFrame = CFrame.lookAt(from, Vector3.new(t.X, from.Y, t.Z))
			return m.Name
		elseif cmd == "lockhome" then
			-- Studio-test: huis weer op slot (koopscherm testen)
			local d = DataService.get(p)
			if d then
				d.home = false
			end
			return "locked"
		elseif cmd == "farm" then
			-- Studio-test: ("farm", action, arg) zoals de client het vraagt
			local a, b = ...
			return require(Services.HomeService).farmAction(p, a, b)
		elseif cmd == "bosses" then
			-- Studio-test: alle bazen op 1 leven, elk een keer bonken
			local CS = require(Services.CreatureService)
			local list = CS.debugBosses()
			local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local tool = p.Backpack:FindFirstChild("Sword")
			if tool and p.Character then
				(p.Character:FindFirstChildOfClass("Humanoid") :: Humanoid):EquipTool(tool)
			end
			local done = {}
			for _, b in list do
				local root = b.model.PrimaryPart
				if hrp and root then
					pcall(p.RequestStreamAroundAsync, p, root.Position, 3)
					local size = (Config.Creatures[b.kind] and Config.Creatures[b.kind].size) or 10
					local from = root.Position + Vector3.new(0, 2, size * 0.5 + 4)
					hrp.CFrame = CFrame.lookAt(from, Vector3.new(root.Position.X, from.Y, root.Position.Z))
					task.wait(0.7)
					local hits = CS.swing(p)
					task.wait(0.3)
					table.insert(
						done,
						b.kind
							.. (
								if b.model.Parent and hits > 0 then "=raak" elseif hits > 0 then "=VERSLAGEN" else "=mis"
							)
					)
				end
			end
			return table.concat(done, ", ")
		elseif cmd == "resetfarm" then
			-- Studio-test: Farm Shop-upgrades en dierkeuze terug naar nul
			local d = DataService.get(p)
			if d then
				d.farm.levels = {}
				d.farm.animals = nil
				d.farm.custom = nil
			end
			return "reset"
		elseif cmd == "sad" then
			-- Studio-test: alle farmdieren meteen verdrietig
			local d = DataService.get(p)
			if d and d.farm.happy then
				for k in d.farm.happy do
					d.farm.happy[k] = os.time()
				end
			end
			return "sad"
		elseif cmd == "home" then
			return require(Services.HomeService).request(p, (...) or "go")
		elseif cmd == "state" then
			local d = DataService.get(p)
			return game:GetService("HttpService"):JSONEncode(d or {})
		end
		return "onbekend commando"
	end
	bf.Parent = game:GetService("ServerStorage")
end
print("[BecomeAMonster] server build 2026-12-03 rewards v1")
