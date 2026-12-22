-- Start de client-controllers. Elk faalt los (cosmetica breekt nooit gameplay).
local controllers = script.Parent:WaitForChild("Controllers")
for _, name in
	{
		"HudController",
		"CandyController",
		"BrewController",
		"PowerController",
		"CombatController",
		"SoundController",
		"UiController",
		"TutorialController",
		"CreatureAnimController",
		"RewardsController",
		"WeatherController",
		"GoalController",
		"ZoneGateController",
		"SeaLifeController",
		"HomeController",
		"FarmController",
		"IslandsController",
		"PowerHintController",
		"StatusController",
		"PromptController",
		"EventController",
		"ChestController",
	}
do
	task.spawn(function()
		local ok, err = pcall(function()
			require(controllers:WaitForChild(name)).init()
		end)
		if not ok then
			warn(("[Main.client] %s faalde: %s"):format(name, tostring(err)))
		end
	end)
end
print("[BecomeAMonster] client build 2026-12-03 rewards v1")
