--!strict
-- Volgend doel: de server kijkt elke seconde of je huidige doel (Config.Goals) klaar is,
-- geeft de snoepbeloning, schuift door naar het volgende en bewaart meteen.
-- De client toont het doel in de HUD (GoalController) en een groot beloningsscherm (RewardBurst).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(game:GetService("ReplicatedStorage").Shared.Format)
local Net = require(ReplicatedStorage.Shared.Net)
local Goals = require(ReplicatedStorage.Shared.Core.Goals)
local Funnels = require(script.Parent.Funnels)
local DataService = require(script.Parent.DataService)

local GoalService = {}

function GoalService.check(player: Player)
	local d = DataService.get(player)
	if not d then
		return
	end
	local goal = Config.Goals[d.goal]
	-- voortgang als attributen: de HUD toont ze live (snoep komt sneller binnen dan StateSync)
	player:SetAttribute("GoalIndex", if goal then d.goal else nil)
	if not goal then
		return
	end
	local have, need = Goals.progress(goal, d)
	player:SetAttribute("GoalHave", have)
	player:SetAttribute("GoalNeed", need)
	if have < need then
		return
	end
	-- eerst doorschuiven, dan belonen: zo kan een doel nooit twee keer betalen
	d.goal += 1
	Funnels.goal(player, d.goal - 1, goal.text)
	DataService.addCandy(player, goal.candy, "Gameplay", "Goal")
	DataService.sync(player)
	DataService.save(player)
	Net.get("RewardBurst")
		:FireClient(
			player,
			{ title = "GOAL DONE!", items = { goal.text, "+" .. Format.short(goal.candy) .. " candy" } }
		)
end

function GoalService.init()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in Players:GetPlayers() do
				GoalService.check(p)
			end
		end
	end)
end

return GoalService
